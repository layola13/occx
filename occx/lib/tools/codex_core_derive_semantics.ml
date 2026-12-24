(* Completeness deepening round 22 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export layers are closed, so this round opens
   the derive layer -- every #[derive(...)] and
   #[cfg_attr(..., derive(...))] attribute, the
   trait surface each owning-crate type declares.
   Masked census over the 18 owning crates (upstream
   52baeae; string/comment/char-literal masked)
   finds 823 derive declarations (813 direct, 10
   cfg_attr(test, ...); 276 source files; 2,492
   trait slots over 19 distinct trait paths;
   owners 603 struct / 220 enum; Clone 526, Debug
   523, PartialEq 368, Eq 277, Deserialize 254,
   Serialize 203, Default 148, Copy 142), every one
   a single line at line start (after indent), so
   the denominator has no inline remainder.  This
   module bodies the core/tools + core/unified_exec share (165
   occurrences) semantic 1:1: each declaration is
   a real binding returning its source, attribute
   header verbatim, cfg condition ("" when direct),
   ordered trait paths, owner kind and owner
   declaration header verbatim (whitespace
   collapsed).  Nine identical (source, header,
   owner) triples in multi_agents_tests.rs are
   bodied as nine bindings.  Host effects stay
   with the caller via [run]'s check callback.
   ococ overlap: ococ has no derive surface;
   registered only, no replacement.  Private [use]
   imports and sibling attributes (serde/cfg) are
   later layers and are not claimed here. *)

type derive_decl = {
  source : string; header : string;
  condition : string; traits : string list;
  owner_kind : string; owner : string; }
let bodied_occurrences = 165
let run ~check decl = check decl
let count_kind kind decls =
  List.length (List.filter (fun d -> d.owner_kind = kind) decls)
let has_trait trait decl = List.mem trait decl.traits
let count_trait trait decls =
  List.length (List.filter (has_trait trait) decls)
let conditional decls =
  List.filter (fun d -> d.condition <> "") decls
let total_traits_of decls =
  List.fold_left (fun acc d -> acc + List.length d.traits) 0 decls
let owner_name decl =
  let o = decl.owner in
  let rec find kw i =
    let k = String.length kw in
    if i + k > String.length o then None
    else if String.sub o i k = kw then Some (i + k)
    else find kw (i + 1)
  in
  let start =
    match find "struct " 0 with
    | Some i -> i
    | None -> (match find "enum " 0 with Some i -> i | None -> 0)
  in
  let rec stop i =
    if i >= String.length o then i
    else
      match o.[i] with
      | ' ' | '<' | '(' | '{' | ';' -> i
      | _ -> stop (i + 1)
  in
  String.sub o start (stop start - start)
let find_owner name decls =
  List.filter (fun d -> owner_name d = name) decls


module CoreSrcToolsApprovals = struct
  let derive_approval_context () : derive_decl =
    { source = "core/src/tools/approvals.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct ApprovalContext {" }
  let derive_approval_action () : derive_decl =
    { source = "core/src/tools/approvals.rs";
      header = "#[derive(Clone, Debug, PartialEq, serde::Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "serde::Serialize"]; owner_kind = "enum";
      owner = "pub(crate) enum ApprovalAction {" }
  let derive_approval_cache_key () : derive_decl =
    { source = "core/src/tools/approvals.rs";
      header = "#[derive(Clone, Debug, Eq, Hash, PartialEq, serde::Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "Hash"; "PartialEq"; "serde::Serialize"]; owner_kind = "enum";
      owner = "pub(crate) enum ApprovalCacheKey {" }
  let derive_approval_resolution_source () : derive_decl =
    { source = "core/src/tools/approvals.rs";
      header = "#[derive(Clone, Copy, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub(crate) enum ApprovalResolutionSource {" }
  let derive_approval_resolution () : derive_decl =
    { source = "core/src/tools/approvals.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub(crate) struct ApprovalResolution {" }
  let all = [
    derive_approval_context (); derive_approval_action (); derive_approval_cache_key (); derive_approval_resolution_source ();
    derive_approval_resolution ();
  ]
end

module CoreSrcToolsCallTrace = struct
  let derive_source () : derive_decl =
    { source = "core/src/tools/call_trace.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "pub(crate) enum Source {" }
  let all = [
    derive_source ();
  ]
end

module CoreSrcToolsContext = struct
  let derive_tool_call_state () : derive_decl =
    { source = "core/src/tools/context.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(crate) struct ToolCallState {" }
  let derive_tool_call_source () : derive_decl =
    { source = "core/src/tools/context.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum ToolCallSource {" }
  let derive_tool_environments () : derive_decl =
    { source = "core/src/tools/context.rs";
      header = "#[derive(Clone, Default)]"; condition = "";
      traits = ["Clone"; "Default"]; owner_kind = "enum";
      owner = "pub(crate) enum ToolEnvironments {" }
  let derive_tool_invocation () : derive_decl =
    { source = "core/src/tools/context.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct ToolInvocation {" }
  let derive_tool_call_origin () : derive_decl =
    { source = "core/src/tools/context.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct ToolCallOrigin {" }
  let derive_mcp_tool_output () : derive_decl =
    { source = "core/src/tools/context.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "pub struct McpToolOutput {" }
  let derive_tool_search_output () : derive_decl =
    { source = "core/src/tools/context.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct ToolSearchOutput {" }
  let derive_exec_command_tool_output () : derive_decl =
    { source = "core/src/tools/context.rs";
      header = "#[derive(Debug, Clone, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ExecCommandToolOutput {" }
  let derive_unified_exec_code_mode_result () : derive_decl =
    { source = "core/src/tools/context.rs";
      header = "#[derive(Serialize)]"; condition = "";
      traits = ["Serialize"]; owner_kind = "struct";
      owner = "struct UnifiedExecCodeModeResult {" }
  let all = [
    derive_tool_call_state (); derive_tool_call_source (); derive_tool_environments (); derive_tool_invocation ();
    derive_tool_call_origin (); derive_mcp_tool_output (); derive_tool_search_output (); derive_exec_command_tool_output ();
    derive_unified_exec_code_mode_result ();
  ]
end

module CoreSrcToolsEvents = struct
  let derive_tool_event_ctx () : derive_decl =
    { source = "core/src/tools/events.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "struct";
      owner = "pub(crate) struct ToolEventCtx<'a> {" }
  let all = [
    derive_tool_event_ctx ();
  ]
end

module CoreSrcToolsExecutedToolCalls = struct
  let derive_executed_tool_calls () : derive_decl =
    { source = "core/src/tools/executed_tool_calls.rs";
      header = "#[derive(Clone, Default)]"; condition = "";
      traits = ["Clone"; "Default"]; owner_kind = "struct";
      owner = "pub(crate) struct ExecutedToolCalls {" }
  let derive_retained_result_bodies () : derive_decl =
    { source = "core/src/tools/executed_tool_calls.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct RetainedResultBodies {" }
  let derive_pending_result_body () : derive_decl =
    { source = "core/src/tools/executed_tool_calls.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "pub(crate) struct PendingResultBody {" }
  let derive_executed_tool_call_recorder_state () : derive_decl =
    { source = "core/src/tools/executed_tool_calls.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct ExecutedToolCallRecorderState {" }
  let derive_retained_tool_calls () : derive_decl =
    { source = "core/src/tools/executed_tool_calls.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct RetainedToolCalls {" }
  let derive_cell_completion () : derive_decl =
    { source = "core/src/tools/executed_tool_calls.rs";
      header = "#[derive(Default, PartialEq, Eq)]"; condition = "";
      traits = ["Default"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "enum CellCompletion {" }
  let derive_recorded_cell () : derive_decl =
    { source = "core/src/tools/executed_tool_calls.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct RecordedCell {" }
  let all = [
    derive_executed_tool_calls (); derive_retained_result_bodies (); derive_pending_result_body (); derive_executed_tool_call_recorder_state ();
    derive_retained_tool_calls (); derive_cell_completion (); derive_recorded_cell ();
  ]
end

module CoreSrcToolsHookNames = struct
  let derive_hook_tool_name () : derive_decl =
    { source = "core/src/tools/hook_names.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub(crate) struct HookToolName {" }
  let all = [
    derive_hook_tool_name ();
  ]
end

module CoreSrcToolsNetworkApproval = struct
  let derive_network_approval_spec () : derive_decl =
    { source = "core/src/tools/network_approval.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "pub(crate) struct NetworkApprovalSpec {" }
  let derive_network_approval_proxy () : derive_decl =
    { source = "core/src/tools/network_approval.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "struct NetworkApprovalProxy {" }
  let derive_network_approval_registration () : derive_decl =
    { source = "core/src/tools/network_approval.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "struct NetworkApprovalRegistration {" }
  let derive_deferred_network_approval () : derive_decl =
    { source = "core/src/tools/network_approval.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "pub(crate) struct DeferredNetworkApproval {" }
  let derive_active_network_approval () : derive_decl =
    { source = "core/src/tools/network_approval.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "pub(crate) struct ActiveNetworkApproval {" }
  let derive_host_approval_key () : derive_decl =
    { source = "core/src/tools/network_approval.rs";
      header = "#[derive(Clone, Debug, Eq, Hash, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "Hash"; "PartialEq"]; owner_kind = "struct";
      owner = "struct HostApprovalKey {" }
  let derive_pending_host_approval_key () : derive_decl =
    { source = "core/src/tools/network_approval.rs";
      header = "#[derive(Clone, Debug, Eq, Hash, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "Hash"; "PartialEq"]; owner_kind = "struct";
      owner = "struct PendingHostApprovalKey {" }
  let derive_pending_approval_decision () : derive_decl =
    { source = "core/src/tools/network_approval.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "enum PendingApprovalDecision {" }
  let derive_network_approval_call_state () : derive_decl =
    { source = "core/src/tools/network_approval.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct NetworkApprovalCallState {" }
  let derive_pending_network_approvals () : derive_decl =
    { source = "core/src/tools/network_approval.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct PendingNetworkApprovals {" }
  let all = [
    derive_network_approval_spec (); derive_network_approval_proxy (); derive_network_approval_registration (); derive_deferred_network_approval ();
    derive_active_network_approval (); derive_host_approval_key (); derive_pending_host_approval_key (); derive_pending_approval_decision ();
    derive_network_approval_call_state (); derive_pending_network_approvals ();
  ]
end

module CoreSrcToolsNetworkApprovalTests = struct
  let derive_wake_count () : derive_decl =
    { source = "core/src/tools/network_approval_tests.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct WakeCount(AtomicUsize);" }
  let all = [
    derive_wake_count ();
  ]
end

module CoreSrcToolsParallel = struct
  let derive_tool_call_runtime () : derive_decl =
    { source = "core/src/tools/parallel.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct ToolCallRuntime {" }
  let derive_direct_tool_timing () : derive_decl =
    { source = "core/src/tools/parallel.rs";
      header = "#[derive(Clone, Default)]"; condition = "";
      traits = ["Clone"; "Default"]; owner_kind = "struct";
      owner = "struct DirectToolTiming {" }
  let derive_tool_abort () : derive_decl =
    { source = "core/src/tools/parallel.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "enum ToolAbort {" }
  let derive_paused_tool_lifecycle () : derive_decl =
    { source = "core/src/tools/parallel.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct PausedToolLifecycle {" }
  let all = [
    derive_tool_call_runtime (); derive_direct_tool_timing (); derive_tool_abort (); derive_paused_tool_lifecycle ();
  ]
end

module CoreSrcToolsParallelObservationTests = struct
  let derive_observer () : derive_decl =
    { source = "core/src/tools/parallel_observation_tests.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct Observer(Mutex<Vec<(String, Duration)>>);" }
  let all = [
    derive_observer ();
  ]
end

module CoreSrcToolsParallelTraceTests = struct
  let derive_result_scopes () : derive_decl =
    { source = "core/src/tools/parallel_trace_tests.rs";
      header = "#[derive(Clone, Default)]"; condition = "";
      traits = ["Clone"; "Default"]; owner_kind = "struct";
      owner = "struct ResultScopes(Arc<Mutex<Vec<Vec<String>>>>);" }
  let all = [
    derive_result_scopes ();
  ]
end

module CoreSrcToolsRegistry = struct
  let derive_pre_tool_use_payload () : derive_decl =
    { source = "core/src/tools/registry.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub(crate) struct PreToolUsePayload {" }
  let derive_post_tool_use_payload () : derive_decl =
    { source = "core/src/tools/registry.rs";
      header = "#[derive(Debug, Clone, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"]; owner_kind = "struct";
      owner = "pub(crate) struct PostToolUsePayload {" }
  let derive_native_review () : derive_decl =
    { source = "core/src/tools/registry.rs";
      header = "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Default"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub(crate) enum NativeReview {" }
  let derive_tool_registry () : derive_decl =
    { source = "core/src/tools/registry.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub struct ToolRegistry {" }
  let all = [
    derive_pre_tool_use_payload (); derive_post_tool_use_payload (); derive_native_review (); derive_tool_registry ();
  ]
end

module CoreSrcToolsRegistryTests = struct
  let derive_lifecycle_test_result () : derive_decl =
    { source = "core/src/tools/registry_tests.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "enum";
      owner = "enum LifecycleTestResult {" }
  let derive_recorded_tool_lifecycle () : derive_decl =
    { source = "core/src/tools/registry_tests.rs";
      header = "#[derive(Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "enum RecordedToolLifecycle {" }
  let all = [
    derive_lifecycle_test_result (); derive_recorded_tool_lifecycle ();
  ]
end

module CoreSrcToolsRouter = struct
  let derive_tool_call () : derive_decl =
    { source = "core/src/tools/router.rs";
      header = "#[derive(Clone, PartialEq)]"; condition = "";
      traits = ["Clone"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ToolCall {" }
  let derive_tool_suggest_presentation () : derive_decl =
    { source = "core/src/tools/router.rs";
      header = "#[derive(Clone, Copy, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub(crate) enum ToolSuggestPresentation {" }
  let derive_tool_suggest_candidates () : derive_decl =
    { source = "core/src/tools/router.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "pub(crate) struct ToolSuggestCandidates {" }
  let all = [
    derive_tool_call (); derive_tool_suggest_presentation (); derive_tool_suggest_candidates ();
  ]
end

module CoreSrcToolsSandboxing = struct
  let derive_approval_store () : derive_decl =
    { source = "core/src/tools/sandboxing.rs";
      header = "#[derive(Clone, Default, Debug)]"; condition = "";
      traits = ["Clone"; "Default"; "Debug"]; owner_kind = "struct";
      owner = "pub(crate) struct ApprovalStore {" }
  let derive_approval_request_reasons () : derive_decl =
    { source = "core/src/tools/sandboxing.rs";
      header = "#[derive(Clone, Debug, Default)]"; condition = "";
      traits = ["Clone"; "Debug"; "Default"]; owner_kind = "struct";
      owner = "pub(crate) struct ApprovalRequestReasons {" }
  let derive_permission_request_payload () : derive_decl =
    { source = "core/src/tools/sandboxing.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub(crate) struct PermissionRequestPayload {" }
  let derive_exec_approval_requirement () : derive_decl =
    { source = "core/src/tools/sandboxing.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub(crate) enum ExecApprovalRequirement {" }
  let derive_tool_error () : derive_decl =
    { source = "core/src/tools/sandboxing.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "enum";
      owner = "pub(crate) enum ToolError {" }
  let all = [
    derive_approval_store (); derive_approval_request_reasons (); derive_permission_request_payload (); derive_exec_approval_requirement ();
    derive_tool_error ();
  ]
end

module CoreSrcToolsSpecPlan = struct
  let derive_core_tool_plan_context () : derive_decl =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "struct";
      owner = "struct CoreToolPlanContext<'a> {" }
  let all = [
    derive_core_tool_plan_context ();
  ]
end

module CoreSrcToolsSpecPlanTests = struct
  let derive_tool_plan_inputs () : derive_decl =
    { source = "core/src/tools/spec_plan_tests.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct ToolPlanInputs {" }
  let derive_tool_plan_probe () : derive_decl =
    { source = "core/src/tools/spec_plan_tests.rs";
      header = "#[derive(Debug, PartialEq)]"; condition = "";
      traits = ["Debug"; "PartialEq"]; owner_kind = "struct";
      owner = "struct ToolPlanProbe {" }
  let all = [
    derive_tool_plan_inputs (); derive_tool_plan_probe ();
  ]
end

module CoreSrcToolsCodeModeDelegateTests = struct
  let derive_dispatch_fields () : derive_decl =
    { source = "core/src/tools/code_mode/delegate_tests.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct DispatchFields(BTreeMap<String, String>);" }
  let derive_events () : derive_decl =
    { source = "core/src/tools/code_mode/delegate_tests.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct Events(Mutex<Vec<CodeModeCellTiming>>);" }
  let all = [
    derive_dispatch_fields (); derive_events ();
  ]
end

module CoreSrcToolsCodeModeMod = struct
  let derive_exec_context () : derive_decl =
    { source = "core/src/tools/code_mode/mod.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct ExecContext {" }
  let all = [
    derive_exec_context ();
  ]
end

module CoreSrcToolsCodeModeWaitHandler = struct
  let derive_exec_wait_args () : derive_decl =
    { source = "core/src/tools/code_mode/wait_handler.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct ExecWaitArgs {" }
  let all = [
    derive_exec_wait_args ();
  ]
end

module CoreSrcToolsExecutedToolCallsRequestMetadata = struct
  let derive_request_kind () : derive_decl =
    { source = "core/src/tools/executed_tool_calls/request_metadata.rs";
      header = "#[derive(Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "enum RequestKind {" }
  let all = [
    derive_request_kind ();
  ]
end

module CoreSrcToolsHandlersApplyPatch = struct
  let derive_apply_patch_handler () : derive_decl =
    { source = "core/src/tools/handlers/apply_patch.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub struct ApplyPatchHandler {" }
  let derive_apply_patch_argument_diff_consumer () : derive_decl =
    { source = "core/src/tools/handlers/apply_patch.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct ApplyPatchArgumentDiffConsumer {" }
  let all = [
    derive_apply_patch_handler (); derive_apply_patch_argument_diff_consumer ();
  ]
end

module CoreSrcToolsHandlersEnvironmentInfo = struct
  let derive_environment_info_args () : derive_decl =
    { source = "core/src/tools/handlers/environment_info.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct EnvironmentInfoArgs {" }
  let all = [
    derive_environment_info_args ();
  ]
end

module CoreSrcToolsHandlersGetAdditionalContext = struct
  let derive_read () : derive_decl =
    { source = "core/src/tools/handlers/get_additional_context.rs";
      header = "#[derive(serde::Deserialize)]"; condition = "";
      traits = ["serde::Deserialize"]; owner_kind = "struct";
      owner = "struct Read {" }
  let all = [
    derive_read ();
  ]
end

module CoreSrcToolsHandlersGetContextRemaining = struct
  let derive_get_context_remaining_output () : derive_decl =
    { source = "core/src/tools/handlers/get_context_remaining.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "struct";
      owner = "struct GetContextRemainingOutput {" }
  let all = [
    derive_get_context_remaining_output ();
  ]
end

module CoreSrcToolsHandlersListAgentModels = struct
  let derive_list_agent_models_args () : derive_decl =
    { source = "core/src/tools/handlers/list_agent_models.rs";
      header = "#[derive(serde::Deserialize)]"; condition = "";
      traits = ["serde::Deserialize"]; owner_kind = "struct";
      owner = "struct ListAgentModelsArgs {}" }
  let all = [
    derive_list_agent_models_args ();
  ]
end

module CoreSrcToolsHandlersMcpResource = struct
  let derive_list_resource_args () : derive_decl =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[derive(Debug, Deserialize, Default, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Deserialize"; "Default"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "struct ListResourceArgs {" }
  let derive_read_resource_args () : derive_decl =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct ReadResourceArgs {" }
  let derive_resource_with_server () : derive_decl =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[derive(Debug, Serialize)]"; condition = "";
      traits = ["Debug"; "Serialize"]; owner_kind = "struct";
      owner = "struct ResourceWithServer<T> {" }
  let derive_deferred_resource_server () : derive_decl =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[derive(Debug, Serialize)]"; condition = "";
      traits = ["Debug"; "Serialize"]; owner_kind = "enum";
      owner = "enum DeferredResourceServer {" }
  let derive_list_resources_payload () : derive_decl =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[derive(Debug, Serialize)]"; condition = "";
      traits = ["Debug"; "Serialize"]; owner_kind = "struct";
      owner = "struct ListResourcesPayload {" }
  let derive_list_resource_templates_payload () : derive_decl =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[derive(Debug, Serialize)]"; condition = "";
      traits = ["Debug"; "Serialize"]; owner_kind = "struct";
      owner = "struct ListResourceTemplatesPayload {" }
  let derive_read_resource_payload () : derive_decl =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[derive(Debug, Serialize)]"; condition = "";
      traits = ["Debug"; "Serialize"]; owner_kind = "struct";
      owner = "struct ReadResourcePayload {" }
  let all = [
    derive_list_resource_args (); derive_read_resource_args (); derive_resource_with_server (); derive_deferred_resource_server ();
    derive_list_resources_payload (); derive_list_resource_templates_payload (); derive_read_resource_payload ();
  ]
end

module CoreSrcToolsHandlersMcpResourceSpec = struct
  let derive_mcp_resource_tool_namespace () : derive_decl =
    { source = "core/src/tools/handlers/mcp_resource_spec.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "pub(crate) enum McpResourceToolNamespace {" }
  let all = [
    derive_mcp_resource_tool_namespace ();
  ]
end

module CoreSrcToolsHandlersMod = struct
  let derive_tool_environment_args () : derive_decl =
    { source = "core/src/tools/handlers/mod.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct ToolEnvironmentArgs {" }
  let derive_effective_additional_permissions () : derive_decl =
    { source = "core/src/tools/handlers/mod.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "pub(crate) struct EffectiveAdditionalPermissions {" }
  let all = [
    derive_tool_environment_args (); derive_effective_additional_permissions ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsSpec = struct
  let derive_spawn_agent_tool_options () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_spec.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "struct";
      owner = "pub struct SpawnAgentToolOptions {" }
  let derive_wait_agent_timeout_options () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_spec.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct WaitAgentTimeoutOptions {" }
  let all = [
    derive_spawn_agent_tool_options (); derive_wait_agent_timeout_options ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsTests = struct
  let derive_list_agents_result () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct ListAgentsResult {" }
  let derive_listed_agent_result () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct ListedAgentResult {" }
  let derive_interrupt_agent_result () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct InterruptAgentResult {" }
  let derive_spawn_agent_result () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SpawnAgentResult {" }
  let derive_spawn_agent_result_2 () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SpawnAgentResult {" }
  let derive_spawn_agent_result_3 () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SpawnAgentResult {" }
  let derive_spawn_agent_result_4 () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SpawnAgentResult {" }
  let derive_spawn_agent_result_5 () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SpawnAgentResult {" }
  let derive_spawn_agent_result_6 () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SpawnAgentResult {" }
  let derive_spawn_agent_result_7 () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SpawnAgentResult {" }
  let derive_spawn_agent_result_8 () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SpawnAgentResult {" }
  let derive_spawn_agent_result_9 () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SpawnAgentResult {" }
  let all = [
    derive_list_agents_result (); derive_listed_agent_result (); derive_interrupt_agent_result (); derive_spawn_agent_result ();
    derive_spawn_agent_result_2 (); derive_spawn_agent_result_3 (); derive_spawn_agent_result_4 (); derive_spawn_agent_result_5 ();
    derive_spawn_agent_result_6 (); derive_spawn_agent_result_7 (); derive_spawn_agent_result_8 (); derive_spawn_agent_result_9 ();
  ]
end

module CoreSrcToolsHandlersRequestPermissions = struct
  let derive_request_permissions_handler () : derive_decl =
    { source = "core/src/tools/handlers/request_permissions.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub struct RequestPermissionsHandler {" }
  let derive_request_permissions_environment_args () : derive_decl =
    { source = "core/src/tools/handlers/request_permissions.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct RequestPermissionsEnvironmentArgs {" }
  let all = [
    derive_request_permissions_handler (); derive_request_permissions_environment_args ();
  ]
end

module CoreSrcToolsHandlersRequestPluginInstall = struct
  let derive_recommended_plugin_install_args () : derive_decl =
    { source = "core/src/tools/handlers/request_plugin_install.rs";
      header = "#[derive(Debug, Deserialize, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Deserialize"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "struct RecommendedPluginInstallArgs {" }
  let all = [
    derive_recommended_plugin_install_args ();
  ]
end

module CoreSrcToolsHandlersRequestUserInputAsync = struct
  let derive_request_user_input_async_args () : derive_decl =
    { source = "core/src/tools/handlers/request_user_input_async.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct RequestUserInputAsyncArgs {" }
  let all = [
    derive_request_user_input_async_args ();
  ]
end

module CoreSrcToolsHandlersRequestUserInputSpec = struct
  let derive_async_user_tool_namespace () : derive_decl =
    { source = "core/src/tools/handlers/request_user_input_spec.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "pub(in crate::tools) enum AsyncUserToolNamespace {" }
  let derive_request_user_input_tool_args () : derive_decl =
    { source = "core/src/tools/handlers/request_user_input_spec.rs";
      header = "#[derive(Debug, Clone, Deserialize, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Deserialize"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub(crate) struct RequestUserInputToolArgs {" }
  let all = [
    derive_async_user_tool_namespace (); derive_request_user_input_tool_args ();
  ]
end

module CoreSrcToolsHandlersSendMessageToUserAsync = struct
  let derive_send_message_to_user_async_args () : derive_decl =
    { source = "core/src/tools/handlers/send_message_to_user_async.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SendMessageToUserAsyncArgs {" }
  let all = [
    derive_send_message_to_user_async_args ();
  ]
end

module CoreSrcToolsHandlersSleep = struct
  let derive_sleep_args () : derive_decl =
    { source = "core/src/tools/handlers/sleep.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SleepArgs {" }
  let all = [
    derive_sleep_args ();
  ]
end

module CoreSrcToolsHandlersTestSync = struct
  let derive_barrier_args () : derive_decl =
    { source = "core/src/tools/handlers/test_sync.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct BarrierArgs {" }
  let derive_test_sync_args () : derive_decl =
    { source = "core/src/tools/handlers/test_sync.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct TestSyncArgs {" }
  let all = [
    derive_barrier_args (); derive_test_sync_args ();
  ]
end

module CoreSrcToolsHandlersToolSearch = struct
  let derive_code_mode_search_result () : derive_decl =
    { source = "core/src/tools/handlers/tool_search.rs";
      header = "#[derive(Serialize)]"; condition = "";
      traits = ["Serialize"]; owner_kind = "struct";
      owner = "struct CodeModeSearchResult {" }
  let derive_tool_search_handler_cache () : derive_decl =
    { source = "core/src/tools/handlers/tool_search.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(crate) struct ToolSearchHandlerCache {" }
  let all = [
    derive_code_mode_search_result (); derive_tool_search_handler_cache ();
  ]
end

module CoreSrcToolsHandlersToolSearchSpec = struct
  let derive_tool_search_source_listing () : derive_decl =
    { source = "core/src/tools/handlers/tool_search_spec.rs";
      header = "#[derive(Clone, Copy, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub(crate) enum ToolSearchSourceListing {" }
  let all = [
    derive_tool_search_source_listing ();
  ]
end

module CoreSrcToolsHandlersUnifiedExec = struct
  let derive_terminal_session_args () : derive_decl =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct TerminalSessionArgs {" }
  let derive_exec_command_args () : derive_decl =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "pub(crate) struct ExecCommandArgs {" }
  let derive_exec_command_workdir_args () : derive_decl =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct ExecCommandWorkdirArgs {" }
  let derive_resolved_command () : derive_decl =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "pub(crate) struct ResolvedCommand {" }
  let all = [
    derive_terminal_session_args (); derive_exec_command_args (); derive_exec_command_workdir_args (); derive_resolved_command ();
  ]
end

module CoreSrcToolsHandlersViewImage = struct
  let derive_view_image_args () : derive_decl =
    { source = "core/src/tools/handlers/view_image.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct ViewImageArgs {" }
  let derive_view_image_detail () : derive_decl =
    { source = "core/src/tools/handlers/view_image.rs";
      header = "#[derive(Clone, Copy, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "enum ViewImageDetail {" }
  let all = [
    derive_view_image_args (); derive_view_image_detail ();
  ]
end

module CoreSrcToolsHandlersViewImageSpec = struct
  let derive_view_image_tool_options () : derive_decl =
    { source = "core/src/tools/handlers/view_image_spec.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct ViewImageToolOptions {" }
  let all = [
    derive_view_image_tool_options ();
  ]
end

module CoreSrcToolsHandlersWaitForEnvironment = struct
  let derive_wait_for_environment_tool_config () : derive_decl =
    { source = "core/src/tools/handlers/wait_for_environment.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct WaitForEnvironmentToolConfig {" }
  let derive_wait_for_environment_args () : derive_decl =
    { source = "core/src/tools/handlers/wait_for_environment.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct WaitForEnvironmentArgs {" }
  let all = [
    derive_wait_for_environment_tool_config (); derive_wait_for_environment_args ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsCloseAgent = struct
  let derive_close_agent_result () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents/close_agent.rs";
      header = "#[derive(Debug, Deserialize, Serialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"; "Serialize"]; owner_kind = "struct";
      owner = "pub(crate) struct CloseAgentResult {" }
  let derive_close_agent_args () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents/close_agent.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct CloseAgentArgs {" }
  let all = [
    derive_close_agent_result (); derive_close_agent_args ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsResumeAgent = struct
  let derive_resume_agent_args () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents/resume_agent.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct ResumeAgentArgs {" }
  let derive_resume_agent_result () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents/resume_agent.rs";
      header = "#[derive(Debug, Deserialize, Serialize, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Deserialize"; "Serialize"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub(crate) struct ResumeAgentResult {" }
  let all = [
    derive_resume_agent_args (); derive_resume_agent_result ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsSendInput = struct
  let derive_send_input_args () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents/send_input.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SendInputArgs {" }
  let derive_send_input_result () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents/send_input.rs";
      header = "#[derive(Debug, Serialize)]"; condition = "";
      traits = ["Debug"; "Serialize"]; owner_kind = "struct";
      owner = "pub(crate) struct SendInputResult {" }
  let all = [
    derive_send_input_args (); derive_send_input_result ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsSpawn = struct
  let derive_handler () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents/spawn.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(crate) struct Handler {" }
  let derive_spawn_agent_args () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents/spawn.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SpawnAgentArgs {" }
  let derive_spawn_agent_result () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents/spawn.rs";
      header = "#[derive(Debug, Serialize)]"; condition = "";
      traits = ["Debug"; "Serialize"]; owner_kind = "struct";
      owner = "pub(crate) struct SpawnAgentResult {" }
  let all = [
    derive_handler (); derive_spawn_agent_args (); derive_spawn_agent_result ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsWait = struct
  let derive_handler () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents/wait.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(crate) struct Handler {" }
  let derive_wait_args () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents/wait.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct WaitArgs {" }
  let derive_wait_agent_result () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents/wait.rs";
      header = "#[derive(Debug, Deserialize, Serialize, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Deserialize"; "Serialize"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub(crate) struct WaitAgentResult {" }
  let all = [
    derive_handler (); derive_wait_args (); derive_wait_agent_result ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2InterruptAgent = struct
  let derive_handler () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "pub(crate) enum Handler {" }
  let derive_interrupt_agent_args () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct InterruptAgentArgs {" }
  let derive_interrupt_agent_result () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs";
      header = "#[derive(Debug, Deserialize, Serialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"; "Serialize"]; owner_kind = "struct";
      owner = "pub(crate) struct InterruptAgentResult {" }
  let all = [
    derive_handler (); derive_interrupt_agent_args (); derive_interrupt_agent_result ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2ListAgents = struct
  let derive_list_agents_args () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_v2/list_agents.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct ListAgentsArgs {" }
  let derive_listed_agent () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_v2/list_agents.rs";
      header = "#[derive(Debug, Serialize)]"; condition = "";
      traits = ["Debug"; "Serialize"]; owner_kind = "struct";
      owner = "struct ListedAgent {" }
  let derive_list_agents_result () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_v2/list_agents.rs";
      header = "#[derive(Debug, Serialize)]"; condition = "";
      traits = ["Debug"; "Serialize"]; owner_kind = "struct";
      owner = "pub(crate) struct ListAgentsResult {" }
  let all = [
    derive_list_agents_args (); derive_listed_agent (); derive_list_agents_result ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2MessageTool = struct
  let derive_send_message_args () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_v2/message_tool.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "pub(crate) struct SendMessageArgs {" }
  let derive_followup_task_args () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_v2/message_tool.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "pub(crate) struct FollowupTaskArgs {" }
  let all = [
    derive_send_message_args (); derive_followup_task_args ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2Spawn = struct
  let derive_handler () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(crate) struct Handler {" }
  let derive_spawn_agent_args () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SpawnAgentArgs {" }
  let derive_spawn_agent_result () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs";
      header = "#[derive(Debug, Serialize)]"; condition = "";
      traits = ["Debug"; "Serialize"]; owner_kind = "enum";
      owner = "pub(crate) enum SpawnAgentResult {" }
  let all = [
    derive_handler (); derive_spawn_agent_args (); derive_spawn_agent_result ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2Wait = struct
  let derive_handler () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_v2/wait.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(crate) struct Handler {" }
  let derive_wait_args () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_v2/wait.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct WaitArgs {" }
  let derive_wait_agent_result () : derive_decl =
    { source = "core/src/tools/handlers/multi_agents_v2/wait.rs";
      header = "#[derive(Debug, Deserialize, Serialize, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Deserialize"; "Serialize"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub(crate) struct WaitAgentResult {" }
  let all = [
    derive_handler (); derive_wait_args (); derive_wait_agent_result ();
  ]
end

module CoreSrcToolsHandlersUnifiedExecExecCommand = struct
  let derive_exec_command_handler_options () : derive_decl =
    { source = "core/src/tools/handlers/unified_exec/exec_command.rs";
      header = "#[derive(Clone, Copy, Default)]"; condition = "";
      traits = ["Clone"; "Copy"; "Default"]; owner_kind = "struct";
      owner = "pub(crate) struct ExecCommandHandlerOptions {" }
  let all = [
    derive_exec_command_handler_options ();
  ]
end

module CoreSrcToolsHandlersUnifiedExecPreparation = struct
  let derive_exec_command_lifetime () : derive_decl =
    { source = "core/src/tools/handlers/unified_exec/preparation.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "pub(crate) enum ExecCommandLifetime {" }
  let derive_prepared_exec_command () : derive_decl =
    { source = "core/src/tools/handlers/unified_exec/preparation.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "pub(crate) struct PreparedExecCommand {" }
  let all = [
    derive_exec_command_lifetime (); derive_prepared_exec_command ();
  ]
end

module CoreSrcToolsHandlersUnifiedExecWriteStdin = struct
  let derive_write_stdin_args () : derive_decl =
    { source = "core/src/tools/handlers/unified_exec/write_stdin.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct WriteStdinArgs {" }
  let all = [
    derive_write_stdin_args ();
  ]
end

module CoreSrcToolsRuntimesApplyPatch = struct
  let derive_apply_patch_approval_key () : derive_decl =
    { source = "core/src/tools/runtimes/apply_patch.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq, Hash, serde::Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"; "Hash"; "serde::Serialize"]; owner_kind = "struct";
      owner = "pub(crate) struct ApplyPatchApprovalKey {" }
  let derive_apply_patch_request () : derive_decl =
    { source = "core/src/tools/runtimes/apply_patch.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "pub struct ApplyPatchRequest {" }
  let derive_apply_patch_runtime () : derive_decl =
    { source = "core/src/tools/runtimes/apply_patch.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub struct ApplyPatchRuntime {" }
  let derive_apply_patch_runtime_output () : derive_decl =
    { source = "core/src/tools/runtimes/apply_patch.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "pub struct ApplyPatchRuntimeOutput {" }
  let all = [
    derive_apply_patch_approval_key (); derive_apply_patch_request (); derive_apply_patch_runtime (); derive_apply_patch_runtime_output ();
  ]
end

module CoreSrcToolsRuntimesMod = struct
  let derive_runtime_path_prepends () : derive_decl =
    { source = "core/src/tools/runtimes/mod.rs";
      header = "#[derive(Debug, Default, Eq, PartialEq)]"; condition = "";
      traits = ["Debug"; "Default"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub(crate) struct RuntimePathPrepends {" }
  let all = [
    derive_runtime_path_prepends ();
  ]
end

module CoreSrcToolsRuntimesUnifiedExec = struct
  let derive_unified_exec_approval_key () : derive_decl =
    { source = "core/src/tools/runtimes/unified_exec.rs";
      header = "#[derive(serde::Serialize, Clone, Debug, Eq, PartialEq, Hash)]"; condition = "";
      traits = ["serde::Serialize"; "Clone"; "Debug"; "Eq"; "PartialEq"; "Hash"]; owner_kind = "struct";
      owner = "pub struct UnifiedExecApprovalKey {" }
  let all = [
    derive_unified_exec_approval_key ();
  ]
end

module CoreSrcUnifiedExecErrors = struct
  let derive_unified_exec_error () : derive_decl =
    { source = "core/src/unified_exec/errors.rs";
      header = "#[derive(Debug, Error)]"; condition = "";
      traits = ["Debug"; "Error"]; owner_kind = "enum";
      owner = "pub(crate) enum UnifiedExecError {" }
  let all = [
    derive_unified_exec_error ();
  ]
end

module CoreSrcUnifiedExecMod = struct
  let derive_unified_exec_context () : derive_decl =
    { source = "core/src/unified_exec/mod.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct UnifiedExecContext {" }
  let derive_terminal_session () : derive_decl =
    { source = "core/src/unified_exec/mod.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "pub(crate) struct TerminalSession {" }
  let derive_write_stdin_request () : derive_decl =
    { source = "core/src/unified_exec/mod.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "pub(crate) struct WriteStdinRequest<'a> {" }
  let derive_process_store () : derive_decl =
    { source = "core/src/unified_exec/mod.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct ProcessStore {" }
  let all = [
    derive_unified_exec_context (); derive_terminal_session (); derive_write_stdin_request (); derive_process_store ();
  ]
end

module CoreSrcUnifiedExecOutput = struct
  let derive_captured_stream () : derive_decl =
    { source = "core/src/unified_exec/output.rs";
      header = "#[derive(Clone, Debug, Default, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Default"; "PartialEq"]; owner_kind = "struct";
      owner = "pub(crate) struct CapturedStream {" }
  let all = [
    derive_captured_stream ();
  ]
end

module CoreSrcUnifiedExecProcess = struct
  let derive_output_buffers () : derive_decl =
    { source = "core/src/unified_exec/process.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(crate) struct OutputBuffers<const MAX_BYTES: usize = UNIFIED_EXEC_OUTPUT_MAX_BYTES> {" }
  let derive_output_handles () : derive_decl =
    { source = "core/src/unified_exec/process.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct OutputHandles<const MAX_BYTES: usize = UNIFIED_EXEC_OUTPUT_MAX_BYTES> {" }
  let derive_output_drain_policy () : derive_decl =
    { source = "core/src/unified_exec/process.rs";
      header = "#[derive(Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub(super) enum OutputDrainPolicy {" }
  let all = [
    derive_output_buffers (); derive_output_handles (); derive_output_drain_policy ();
  ]
end

module CoreSrcUnifiedExecProcessManager = struct
  let derive_output_retention () : derive_decl =
    { source = "core/src/unified_exec/process_manager.rs";
      header = "#[derive(PartialEq, Eq)]"; condition = "";
      traits = ["PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "enum OutputRetention {" }
  let all = [
    derive_output_retention ();
  ]
end

module CoreSrcUnifiedExecProcessState = struct
  let derive_process_state () : derive_decl =
    { source = "core/src/unified_exec/process_state.rs";
      header = "#[derive(Debug, Default, Eq, PartialEq)]"; condition = "";
      traits = ["Debug"; "Default"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub(crate) struct ProcessState {" }
  let all = [
    derive_process_state ();
  ]
end

module CoreSrcUnifiedExecProcessTests = struct
  let derive_cleanup () : derive_decl =
    { source = "core/src/unified_exec/process_tests.rs";
      header = "#[derive(Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub(super) enum Cleanup {" }
  let all = [
    derive_cleanup ();
  ]
end

module CoreSrcUnifiedExecStdinApproval = struct
  let derive_terminal_sandbox_source () : derive_decl =
    { source = "core/src/unified_exec/stdin_approval.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "pub(crate) enum TerminalSandboxSource {" }
  let derive_terminal_policy () : derive_decl =
    { source = "core/src/unified_exec/stdin_approval.rs";
      header = "#[derive(PartialEq, Eq)]"; condition = "";
      traits = ["PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "struct TerminalPolicy {" }
  let all = [
    derive_terminal_sandbox_source (); derive_terminal_policy ();
  ]
end

let all_decls =
  CoreSrcToolsApprovals.all @ CoreSrcToolsCallTrace.all @ CoreSrcToolsContext.all @ CoreSrcToolsEvents.all @ CoreSrcToolsExecutedToolCalls.all @ CoreSrcToolsHookNames.all @ CoreSrcToolsNetworkApproval.all @ CoreSrcToolsNetworkApprovalTests.all @ CoreSrcToolsParallel.all @ CoreSrcToolsParallelObservationTests.all @ CoreSrcToolsParallelTraceTests.all @ CoreSrcToolsRegistry.all @ CoreSrcToolsRegistryTests.all @ CoreSrcToolsRouter.all @ CoreSrcToolsSandboxing.all @ CoreSrcToolsSpecPlan.all @ CoreSrcToolsSpecPlanTests.all @ CoreSrcToolsCodeModeDelegateTests.all @ CoreSrcToolsCodeModeMod.all @ CoreSrcToolsCodeModeWaitHandler.all @ CoreSrcToolsExecutedToolCallsRequestMetadata.all @ CoreSrcToolsHandlersApplyPatch.all @ CoreSrcToolsHandlersEnvironmentInfo.all @ CoreSrcToolsHandlersGetAdditionalContext.all @ CoreSrcToolsHandlersGetContextRemaining.all @ CoreSrcToolsHandlersListAgentModels.all @ CoreSrcToolsHandlersMcpResource.all @ CoreSrcToolsHandlersMcpResourceSpec.all @ CoreSrcToolsHandlersMod.all @ CoreSrcToolsHandlersMultiAgentsSpec.all @ CoreSrcToolsHandlersMultiAgentsTests.all @ CoreSrcToolsHandlersRequestPermissions.all @ CoreSrcToolsHandlersRequestPluginInstall.all @ CoreSrcToolsHandlersRequestUserInputAsync.all @ CoreSrcToolsHandlersRequestUserInputSpec.all @ CoreSrcToolsHandlersSendMessageToUserAsync.all @ CoreSrcToolsHandlersSleep.all @ CoreSrcToolsHandlersTestSync.all @ CoreSrcToolsHandlersToolSearch.all @ CoreSrcToolsHandlersToolSearchSpec.all @ CoreSrcToolsHandlersUnifiedExec.all @ CoreSrcToolsHandlersViewImage.all @ CoreSrcToolsHandlersViewImageSpec.all @ CoreSrcToolsHandlersWaitForEnvironment.all @ CoreSrcToolsHandlersMultiAgentsCloseAgent.all @ CoreSrcToolsHandlersMultiAgentsResumeAgent.all @ CoreSrcToolsHandlersMultiAgentsSendInput.all @ CoreSrcToolsHandlersMultiAgentsSpawn.all @ CoreSrcToolsHandlersMultiAgentsWait.all @ CoreSrcToolsHandlersMultiAgentsV2InterruptAgent.all @ CoreSrcToolsHandlersMultiAgentsV2ListAgents.all @ CoreSrcToolsHandlersMultiAgentsV2MessageTool.all @ CoreSrcToolsHandlersMultiAgentsV2Spawn.all @ CoreSrcToolsHandlersMultiAgentsV2Wait.all @ CoreSrcToolsHandlersUnifiedExecExecCommand.all @ CoreSrcToolsHandlersUnifiedExecPreparation.all @ CoreSrcToolsHandlersUnifiedExecWriteStdin.all @ CoreSrcToolsRuntimesApplyPatch.all @ CoreSrcToolsRuntimesMod.all @ CoreSrcToolsRuntimesUnifiedExec.all @ CoreSrcUnifiedExecErrors.all @ CoreSrcUnifiedExecMod.all @ CoreSrcUnifiedExecOutput.all @ CoreSrcUnifiedExecProcess.all @ CoreSrcUnifiedExecProcessManager.all @ CoreSrcUnifiedExecProcessState.all @ CoreSrcUnifiedExecProcessTests.all @ CoreSrcUnifiedExecStdinApproval.all
let total_traits = total_traits_of all_decls
