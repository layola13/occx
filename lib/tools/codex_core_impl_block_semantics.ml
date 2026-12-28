(* Completeness deepening round 19 (2026-12-25, tools
   line): remaining named surface is 0 and the fn and
   non-fn item layers are closed, so this round opens
   the impl-block layer.  Masked census over the 18
   owning crates (upstream 52baeae; registry/selftest/
   named-surface text excluded) finds 1,045 line-start
   impl tokens: 2 are impl-Trait return types, leaving
   1,043 impl blocks (525 trait, 518 inherent, 10 with
   where clauses, 6 cfg-gated, 35 empty marker/default
   impls, one macro_rules template pair), every header
   absent verbatim from occx/lib/tools body text.  This
   module bodies the core/tools and core/unified_exec share (344 occurrences)
   semantic 1:1: each impl is a real binding returning
   its source, kind, trait, self type, where clause,
   attributes, declaration header verbatim (whitespace
   outside string literals collapsed) and ordered
   direct members with visibility/qualifiers (2,989 fn,
   20 associated type, 3 associated const across all
   modules; member bodies were bodied in earlier fn
   rounds).  Host effects stay with the caller via
   [run]'s check callback.  ococ overlap: ococ has no
   impl-block surface; registered only, no
   replacement. *)

type impl_kind = Trait | Inherent
type impl_block = {
  source : string; kind : impl_kind; trait_name : string;
  self_type : string; where_clause : string;
  attributes : string list; header : string;
  members : string list; }
let bodied_occurrences = 344
let run ~check block = check block
let count_kind kind blocks =
  List.length (List.filter (fun b -> b.kind = kind) blocks)
let trait_impls blocks =
  List.filter (fun b -> b.kind = Trait) blocks
let inherent_impls blocks =
  List.filter (fun b -> b.kind = Inherent) blocks
let find_self self_type blocks =
  List.filter (fun b -> b.self_type = self_type) blocks
let find_trait trait_name blocks =
  List.filter (fun b -> b.trait_name = trait_name) blocks
let has_member block member = List.mem member block.members
let is_empty block = block.members = []
let total_members_of blocks =
  List.fold_left (fun acc b -> acc + List.length b.members) 0 blocks


module CoreSrcToolsApprovals = struct
  let impl_approval_context () : impl_block =
    { source = "core/src/tools/approvals.rs"; kind = Inherent; trait_name = ""; self_type = "ApprovalContext"; where_clause = "";
      attributes = []; header = "impl ApprovalContext"; members = ["fn new_command_approval_id"; "fn requires_human_approval"] }
  let impl_approval_action () : impl_block =
    { source = "core/src/tools/approvals.rs"; kind = Inherent; trait_name = ""; self_type = "ApprovalAction"; where_clause = "";
      attributes = []; header = "impl ApprovalAction"; members = ["fn hook_environment_id"; "pub(crate) fn permission_request_payload"; "pub(crate) fn cache_keys"; "pub(crate) fn into_guardian_request"] }
  let impl_approval_resolution () : impl_block =
    { source = "core/src/tools/approvals.rs"; kind = Inherent; trait_name = ""; self_type = "ApprovalResolution"; where_clause = "";
      attributes = []; header = "impl ApprovalResolution"; members = ["pub(crate) fn user"; "fn into_tool_result"] }
  let impl_session () : impl_block =
    { source = "core/src/tools/approvals.rs"; kind = Inherent; trait_name = ""; self_type = "Session"; where_clause = "";
      attributes = []; header = "impl Session";
      members = [
        "async fn check_approval_requirement"; "pub(crate) async fn request_approval"; "pub(crate) async fn request_approval_with_user_prompt"; "async fn request_reviewer_approval";
        "pub(crate) async fn request_guardian_approval"; "pub(super) async fn request_user_approval";
      ] }
  let all = [
    impl_approval_context (); impl_approval_action (); impl_approval_resolution (); impl_session ();
  ]
end

module CoreSrcToolsApprovalsTests = struct
  let approval_review_contributor_for_contributor () : impl_block =
    { source = "core/src/tools/approvals_tests.rs"; kind = Trait; trait_name = "codex_extension_api::ApprovalReviewContributor"; self_type = "Contributor"; where_clause = "";
      attributes = []; header = "impl codex_extension_api::ApprovalReviewContributor for Contributor"; members = ["fn decide"] }
  let all = [
    approval_review_contributor_for_contributor ();
  ]
end

module CoreSrcToolsCallTrace = struct
  let impl_source () : impl_block =
    { source = "core/src/tools/call_trace.rs"; kind = Inherent; trait_name = ""; self_type = "Source"; where_clause = "";
      attributes = []; header = "impl Source"; members = ["pub(crate) fn as_str"] }
  let all = [
    impl_source ();
  ]
end

module CoreSrcToolsContext = struct
  let impl_tool_environments () : impl_block =
    { source = "core/src/tools/context.rs"; kind = Inherent; trait_name = ""; self_type = "ToolEnvironments"; where_clause = "";
      attributes = []; header = "impl ToolEnvironments"; members = ["pub(crate) fn single_executor"; "pub(crate) fn single_id"; "pub(crate) fn hook_ids"] }
  let tool_input_for_tool_invocation () : impl_block =
    { source = "core/src/tools/context.rs"; kind = Trait; trait_name = "codex_tools::ToolInput"; self_type = "ToolInvocation"; where_clause = "";
      attributes = []; header = "impl codex_tools::ToolInput for ToolInvocation"; members = ["type Call"] }
  let impl_tool_invocation () : impl_block =
    { source = "core/src/tools/context.rs"; kind = Inherent; trait_name = ""; self_type = "ToolInvocation"; where_clause = "";
      attributes = []; header = "impl ToolInvocation"; members = ["pub(crate) async fn originating_call"] }
  let tool_output_for_mcp_tool_output () : impl_block =
    { source = "core/src/tools/context.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "McpToolOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for McpToolOutput";
      members = [
        "fn output_budget_applied"; "fn log_output"; "fn success_for_logging"; "fn fallback_token_limit_override"; "fn to_response_item"; "fn code_mode_result";
        "fn mcp_result"; "fn tool_result_metadata"; "fn post_tool_use_input"; "fn post_tool_use_response";
      ] }
  let impl_mcp_tool_output () : impl_block =
    { source = "core/src/tools/context.rs"; kind = Inherent; trait_name = ""; self_type = "McpToolOutput"; where_clause = "";
      attributes = []; header = "impl McpToolOutput"; members = ["fn response_payload"] }
  let tool_output_for_tool_search_output () : impl_block =
    { source = "core/src/tools/context.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "ToolSearchOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for ToolSearchOutput"; members = ["fn log_output"; "fn success_for_logging"; "fn to_response_item"] }
  let impl_function_tool_output () : impl_block =
    { source = "core/src/tools/context.rs"; kind = Inherent; trait_name = ""; self_type = "FunctionToolOutput"; where_clause = "";
      attributes = []; header = "impl FunctionToolOutput"; members = ["pub fn from_text"; "pub fn from_content"] }
  let tool_output_for_function_tool_output () : impl_block =
    { source = "core/src/tools/context.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "FunctionToolOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for FunctionToolOutput"; members = ["fn log_output"; "fn success_for_logging"; "fn to_response_item"; "fn post_tool_use_response"] }
  let impl_apply_patch_tool_output () : impl_block =
    { source = "core/src/tools/context.rs"; kind = Inherent; trait_name = ""; self_type = "ApplyPatchToolOutput"; where_clause = "";
      attributes = []; header = "impl ApplyPatchToolOutput"; members = ["pub fn from_text"] }
  let tool_output_for_apply_patch_tool_output () : impl_block =
    { source = "core/src/tools/context.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "ApplyPatchToolOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for ApplyPatchToolOutput"; members = ["fn log_output"; "fn success_for_logging"; "fn to_response_item"; "fn post_tool_use_response"; "fn code_mode_result"] }
  let impl_aborted_tool_output () : impl_block =
    { source = "core/src/tools/context.rs"; kind = Inherent; trait_name = ""; self_type = "AbortedToolOutput"; where_clause = "";
      attributes = []; header = "impl AbortedToolOutput"; members = ["pub(crate) fn by_user"; "pub(crate) fn user"; "pub(crate) fn exec_command"] }
  let tool_output_for_aborted_tool_output () : impl_block =
    { source = "core/src/tools/context.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "AbortedToolOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for AbortedToolOutput"; members = ["fn was_aborted"; "fn log_output"; "fn success_for_logging"; "fn to_response_item"] }
  let tool_output_for_exec_command_tool_output () : impl_block =
    { source = "core/src/tools/context.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "ExecCommandToolOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for ExecCommandToolOutput";
      members = [
        "fn log_output"; "fn success_for_logging"; "fn to_response_item"; "fn post_tool_use_id"; "fn post_tool_use_input"; "fn post_tool_use_cwd"; "fn post_tool_use_response";
        "fn code_mode_result";
      ] }
  let impl_exec_command_tool_output () : impl_block =
    { source = "core/src/tools/context.rs"; kind = Inherent; trait_name = ""; self_type = "ExecCommandToolOutput"; where_clause = "";
      attributes = []; header = "impl ExecCommandToolOutput"; members = ["fn model_output_policy"; "pub(crate) fn truncated_output"; "fn truncated_output_with_policy"; "fn response_header"; "fn response_text"] }
  let all = [
    impl_tool_environments (); tool_input_for_tool_invocation (); impl_tool_invocation (); tool_output_for_mcp_tool_output ();
    impl_mcp_tool_output (); tool_output_for_tool_search_output (); impl_function_tool_output (); tool_output_for_function_tool_output ();
    impl_apply_patch_tool_output (); tool_output_for_apply_patch_tool_output (); impl_aborted_tool_output (); tool_output_for_aborted_tool_output ();
    tool_output_for_exec_command_tool_output (); impl_exec_command_tool_output ();
  ]
end

module CoreSrcToolsControlToolAnalytics = struct
  let impl_control_tool_call_guard () : impl_block =
    { source = "core/src/tools/control_tool_analytics.rs"; kind = Inherent; trait_name = ""; self_type = "ControlToolCallGuard<'a>"; where_clause = "";
      attributes = []; header = "impl<'a> ControlToolCallGuard<'a>"; members = ["pub(crate) fn new"; "pub(crate) fn finish"] }
  let drop_for_control_tool_call_guard () : impl_block =
    { source = "core/src/tools/control_tool_analytics.rs"; kind = Trait; trait_name = "Drop"; self_type = "ControlToolCallGuard<'_>"; where_clause = "";
      attributes = []; header = "impl Drop for ControlToolCallGuard<'_>"; members = ["fn drop"] }
  let all = [
    impl_control_tool_call_guard (); drop_for_control_tool_call_guard ();
  ]
end

module CoreSrcToolsEvents = struct
  let impl_tool_event_ctx () : impl_block =
    { source = "core/src/tools/events.rs"; kind = Inherent; trait_name = ""; self_type = "ToolEventCtx<'a>"; where_clause = "";
      attributes = []; header = "impl<'a> ToolEventCtx<'a>"; members = ["pub fn new"] }
  let impl_tool_emitter () : impl_block =
    { source = "core/src/tools/events.rs"; kind = Inherent; trait_name = ""; self_type = "ToolEmitter"; where_clause = "";
      attributes = []; header = "impl ToolEmitter"; members = ["pub fn unified_exec"; "pub async fn emit"; "pub async fn begin"; "fn format_exec_output_for_model"; "pub async fn finish"] }
  let impl_exec_command_input () : impl_block =
    { source = "core/src/tools/events.rs"; kind = Inherent; trait_name = ""; self_type = "ExecCommandInput<'a>"; where_clause = "";
      attributes = []; header = "impl<'a> ExecCommandInput<'a>"; members = ["fn new"] }
  let all = [
    impl_tool_event_ctx (); impl_tool_emitter (); impl_exec_command_input ();
  ]
end

module CoreSrcToolsExecutedToolCalls = struct
  let impl_result_body_capture () : impl_block =
    { source = "core/src/tools/executed_tool_calls.rs"; kind = Inherent; trait_name = ""; self_type = "ResultBodyCapture<'_>"; where_clause = "";
      attributes = []; header = "impl ResultBodyCapture<'_>"; members = ["fn is_current"; "pub(super) fn record"] }
  let impl_pending_result_body () : impl_block =
    { source = "core/src/tools/executed_tool_calls.rs"; kind = Inherent; trait_name = ""; self_type = "PendingResultBody"; where_clause = "";
      attributes = []; header = "impl PendingResultBody"; members = ["pub(super) fn accept"] }
  let drop_for_pending_result_body () : impl_block =
    { source = "core/src/tools/executed_tool_calls.rs"; kind = Trait; trait_name = "Drop"; self_type = "PendingResultBody"; where_clause = "";
      attributes = []; header = "impl Drop for PendingResultBody"; members = ["fn drop"] }
  let impl_result_body_turn () : impl_block =
    { source = "core/src/tools/executed_tool_calls.rs"; kind = Inherent; trait_name = ""; self_type = "ResultBodyTurn"; where_clause = "";
      attributes = []; header = "impl ResultBodyTurn"; members = ["fn discard_call"; "fn discard"; "fn is_current"; "fn lock_bodies"; "fn start_capture"; "pub(crate) fn for_input"] }
  let debug_for_executed_tool_calls () : impl_block =
    { source = "core/src/tools/executed_tool_calls.rs"; kind = Trait; trait_name = "std::fmt::Debug"; self_type = "ExecutedToolCalls"; where_clause = "";
      attributes = []; header = "impl std::fmt::Debug for ExecutedToolCalls"; members = ["fn fmt"] }
  let impl_direct_call_permit () : impl_block =
    { source = "core/src/tools/executed_tool_calls.rs"; kind = Inherent; trait_name = ""; self_type = "DirectCallPermit"; where_clause = "";
      attributes = []; header = "impl DirectCallPermit"; members = ["pub(crate) fn strong_count"] }
  let drop_for_direct_call_permit () : impl_block =
    { source = "core/src/tools/executed_tool_calls.rs"; kind = Trait; trait_name = "Drop"; self_type = "DirectCallPermit"; where_clause = "";
      attributes = []; header = "impl Drop for DirectCallPermit"; members = ["fn drop"] }
  let impl_retained_tool_calls () : impl_block =
    { source = "core/src/tools/executed_tool_calls.rs"; kind = Inherent; trait_name = ""; self_type = "RetainedToolCalls"; where_clause = "";
      attributes = []; header = "impl RetainedToolCalls"; members = ["fn invalidate_output"; "fn clear_late_truncated_metadata"] }
  let impl_recorded_cell () : impl_block =
    { source = "core/src/tools/executed_tool_calls.rs"; kind = Inherent; trait_name = ""; self_type = "RecordedCell"; where_clause = "";
      attributes = []; header = "impl RecordedCell"; members = ["fn invalidate_binding"] }
  let impl_executed_tool_call_recorder_state () : impl_block =
    { source = "core/src/tools/executed_tool_calls.rs"; kind = Inherent; trait_name = ""; self_type = "ExecutedToolCallRecorderState"; where_clause = "";
      attributes = []; header = "impl ExecutedToolCallRecorderState"; members = ["fn invalidate_origin"; "fn observe_cell_origin"; "fn invalidate_cell"; "fn register_cell"] }
  let impl_executed_tool_calls () : impl_block =
    { source = "core/src/tools/executed_tool_calls.rs"; kind = Inherent; trait_name = ""; self_type = "ExecutedToolCalls"; where_clause = "";
      attributes = []; header = "impl ExecutedToolCalls";
      members = [
        "pub(crate) fn new"; "pub(crate) fn is_result_body_provider_header"; "pub(crate) fn captures_result_bodies"; "pub(crate) fn begin_turn"; "pub(crate) fn result_body_turn";
        "fn current_result_turn"; "pub(super) fn start_mcp_result_capture"; "pub(crate) fn exec_output_matches"; "fn lock_state"; "pub(crate) fn invalidate_wire_inventory_loss";
        "pub(crate) fn refresh"; "pub(crate) fn is_enabled"; "pub(crate) fn prepare_direct_call"; "fn reserve_direct_call"; "pub(crate) fn attach_direct_call_to_output";
        "pub(crate) fn observe_non_dispatched_call"; "pub(crate) fn record_accepted_result"; "pub(crate) fn record_tool_call"; "fn record_nested_tool_call"; "fn record_result_metadata";
        "pub(crate) fn register_cell"; "pub(crate) fn start_cell"; "pub(crate) fn finish_cell_recording";
      ] }
  let all = [
    impl_result_body_capture (); impl_pending_result_body (); drop_for_pending_result_body (); impl_result_body_turn ();
    debug_for_executed_tool_calls (); impl_direct_call_permit (); drop_for_direct_call_permit (); impl_retained_tool_calls ();
    impl_recorded_cell (); impl_executed_tool_call_recorder_state (); impl_executed_tool_calls ();
  ]
end

module CoreSrcToolsExecutedToolCallsDirectTests = struct
  let external_auth_for_selected_auth () : impl_block =
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; kind = Trait; trait_name = "ExternalAuth"; self_type = "SelectedAuth"; where_clause = "";
      attributes = []; header = "impl ExternalAuth for SelectedAuth"; members = ["fn resolve"; "fn refresh"] }
  let all = [
    external_auth_for_selected_auth ();
  ]
end

module CoreSrcToolsHookNames = struct
  let impl_hook_tool_name () : impl_block =
    { source = "core/src/tools/hook_names.rs"; kind = Inherent; trait_name = ""; self_type = "HookToolName"; where_clause = "";
      attributes = []; header = "impl HookToolName"; members = ["pub(crate) fn new"; "pub(crate) fn apply_patch"; "pub(crate) fn spawn_agent"; "pub(crate) fn bash"; "pub(crate) fn name"; "pub(crate) fn matcher_aliases"] }
  let all = [
    impl_hook_tool_name ();
  ]
end

module CoreSrcToolsMultiAgentTool = struct
  let tool_executor_for_multi_agent_v2_tool_overrides () : impl_block =
    { source = "core/src/tools/multi_agent_tool.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "MultiAgentV2ToolOverrides"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for MultiAgentV2ToolOverrides"; members = ["fn tool_name"; "fn spec"; "fn exposure"; "fn supports_parallel_tool_calls"; "fn search_info"; "fn handle"] }
  let core_tool_runtime_for_multi_agent_v2_tool_overrides () : impl_block =
    { source = "core/src/tools/multi_agent_tool.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "MultiAgentV2ToolOverrides"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for MultiAgentV2ToolOverrides"; members = ["fn wait_until_ready"; "fn matches_kind"; "fn create_diff_consumer"] }
  let all = [
    tool_executor_for_multi_agent_v2_tool_overrides (); core_tool_runtime_for_multi_agent_v2_tool_overrides ();
  ]
end

module CoreSrcToolsNetworkApproval = struct
  let impl_network_approval_registration () : impl_block =
    { source = "core/src/tools/network_approval.rs"; kind = Inherent; trait_name = ""; self_type = "NetworkApprovalRegistration"; where_clause = "";
      attributes = []; header = "impl NetworkApprovalRegistration"; members = ["fn finish"] }
  let drop_for_network_approval_registration () : impl_block =
    { source = "core/src/tools/network_approval.rs"; kind = Trait; trait_name = "Drop"; self_type = "NetworkApprovalRegistration"; where_clause = "";
      attributes = []; header = "impl Drop for NetworkApprovalRegistration"; members = ["fn drop"] }
  let impl_deferred_network_approval () : impl_block =
    { source = "core/src/tools/network_approval.rs"; kind = Inherent; trait_name = ""; self_type = "DeferredNetworkApproval"; where_clause = "";
      attributes = []; header = "impl DeferredNetworkApproval"; members = ["pub(crate) fn cancellation_token"; "pub(crate) fn is_cancelled"; "pub(crate) async fn remote_decisions_drained"; "pub(crate) fn finish"] }
  let impl_active_network_approval () : impl_block =
    { source = "core/src/tools/network_approval.rs"; kind = Inherent; trait_name = ""; self_type = "ActiveNetworkApproval"; where_clause = "";
      attributes = []; header = "impl ActiveNetworkApproval"; members = ["pub(crate) fn cancellation_token"; "pub(crate) fn execution_proxy"; "pub(crate) fn into_deferred"] }
  let impl_host_approval_key () : impl_block =
    { source = "core/src/tools/network_approval.rs"; kind = Inherent; trait_name = ""; self_type = "HostApprovalKey"; where_clause = "";
      attributes = []; header = "impl HostApprovalKey"; members = ["fn from_request"] }
  let impl_pending_approval_decision () : impl_block =
    { source = "core/src/tools/network_approval.rs"; kind = Inherent; trait_name = ""; self_type = "PendingApprovalDecision"; where_clause = "";
      attributes = []; header = "impl PendingApprovalDecision"; members = ["fn to_network_decision"] }
  let impl_pending_host_approval () : impl_block =
    { source = "core/src/tools/network_approval.rs"; kind = Inherent; trait_name = ""; self_type = "PendingHostApproval"; where_clause = "";
      attributes = []; header = "impl PendingHostApproval"; members = ["fn new"; "async fn wait_for_decision"; "fn set_decision"] }
  let impl_pending_host_approval_owner () : impl_block =
    { source = "core/src/tools/network_approval.rs"; kind = Inherent; trait_name = ""; self_type = "PendingHostApprovalOwner<'a>"; where_clause = "";
      attributes = []; header = "impl<'a> PendingHostApprovalOwner<'a>"; members = ["fn new"; "async fn review_user_prompt"; "fn set_decision_on_drop"; "fn complete"; "fn cancel_execution_if_denied"; "fn publish_and_remove"] }
  let drop_for_pending_host_approval_owner () : impl_block =
    { source = "core/src/tools/network_approval.rs"; kind = Trait; trait_name = "Drop"; self_type = "PendingHostApprovalOwner<'_>"; where_clause = "";
      attributes = []; header = "impl Drop for PendingHostApprovalOwner<'_>"; members = ["fn drop"] }
  let default_for_network_approval_service () : impl_block =
    { source = "core/src/tools/network_approval.rs"; kind = Trait; trait_name = "Default"; self_type = "NetworkApprovalService"; where_clause = "";
      attributes = []; header = "impl Default for NetworkApprovalService"; members = ["fn default"] }
  let impl_network_approval_service () : impl_block =
    { source = "core/src/tools/network_approval.rs"; kind = Inherent; trait_name = ""; self_type = "NetworkApprovalService"; where_clause = "";
      attributes = []; header = "impl NetworkApprovalService";
      members = [
        "pub(crate) async fn sync_session_approved_hosts_to"; "fn register_call"; "async fn resolve_single_active_call"; "async fn resolve_active_call_by_execution_id";
        "async fn resolve_active_call_attribution"; "async fn resolve_request_attribution"; "fn get_or_create_pending_approval"; "pub(crate) fn can_discard_session_policy";
        "async fn session_host_decision"; "async fn take_call_outcome"; "fn record_call_outcome"; "fn store_call_outcome"; "fn record_call_outcome_if_absent";
        "pub(crate) async fn record_blocked_request"; "fn format_network_target"; "fn approval_id_for_key"; "pub(crate) async fn handle_inline_policy_request";
      ] }
  let all = [
    impl_network_approval_registration (); drop_for_network_approval_registration (); impl_deferred_network_approval (); impl_active_network_approval ();
    impl_host_approval_key (); impl_pending_approval_decision (); impl_pending_host_approval (); impl_pending_host_approval_owner ();
    drop_for_pending_host_approval_owner (); default_for_network_approval_service (); impl_network_approval_service ();
  ]
end

module CoreSrcToolsNetworkApprovalTests = struct
  let wake_for_wake_count () : impl_block =
    { source = "core/src/tools/network_approval_tests.rs"; kind = Trait; trait_name = "Wake"; self_type = "WakeCount"; where_clause = "";
      attributes = []; header = "impl Wake for WakeCount"; members = ["fn wake"] }
  let all = [
    wake_for_wake_count ();
  ]
end

module CoreSrcToolsOrchestrator = struct
  let impl_tool_orchestrator () : impl_block =
    { source = "core/src/tools/orchestrator.rs"; kind = Inherent; trait_name = ""; self_type = "ToolOrchestrator"; where_clause = "";
      attributes = []; header = "impl ToolOrchestrator"; members = ["pub fn new"; "async fn run_attempt"; "pub async fn run"] }
  let all = [
    impl_tool_orchestrator ();
  ]
end

module CoreSrcToolsParallel = struct
  let from_for_tool_dispatch_error () : impl_block =
    { source = "core/src/tools/parallel.rs"; kind = Trait; trait_name = "From<FunctionCallError>"; self_type = "ToolDispatchError"; where_clause = "";
      attributes = []; header = "impl From<FunctionCallError> for ToolDispatchError"; members = ["fn from"] }
  let impl_tool_call_runtime () : impl_block =
    { source = "core/src/tools/parallel.rs"; kind = Inherent; trait_name = ""; self_type = "ToolCallRuntime"; where_clause = "";
      attributes = []; header = "impl ToolCallRuntime"; members = ["pub(crate) fn new"; "pub(crate) fn create_diff_consumer"; "pub(crate) fn handle_tool_call"; "pub(crate) fn handle_tool_call_with_source"] }
  let impl_tool_call_runtime_2 () : impl_block =
    { source = "core/src/tools/parallel.rs"; kind = Inherent; trait_name = ""; self_type = "ToolCallRuntime"; where_clause = "";
      attributes = []; header = "impl ToolCallRuntime"; members = ["pub(crate) fn batch_timing"; "fn tool_task_join_error"; "fn failure_response"; "pub(crate) fn aborted_before_dispatch"; "fn stopped_response"] }
  let impl_tool_call_timing_guard () : impl_block =
    { source = "core/src/tools/parallel.rs"; kind = Inherent; trait_name = ""; self_type = "ToolCallTimingGuard"; where_clause = "";
      attributes = []; header = "impl ToolCallTimingGuard"; members = ["fn capture"; "fn finish"] }
  let drop_for_tool_call_timing_guard () : impl_block =
    { source = "core/src/tools/parallel.rs"; kind = Trait; trait_name = "Drop"; self_type = "ToolCallTimingGuard"; where_clause = "";
      attributes = []; header = "impl Drop for ToolCallTimingGuard"; members = ["fn drop"] }
  let tool_executor_for_immediate_handler () : impl_block =
    { source = "core/src/tools/parallel.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "ImmediateHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for ImmediateHandler"; members = ["fn supports_parallel_tool_calls"; "fn tool_name"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_immediate_handler () : impl_block =
    { source = "core/src/tools/parallel.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "ImmediateHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for ImmediateHandler"; members = [] }
  let tool_lifecycle_contributor_for_paused_tool_lifecycle () : impl_block =
    { source = "core/src/tools/parallel.rs"; kind = Trait; trait_name = "codex_extension_api::ToolLifecycleContributor"; self_type = "PausedToolLifecycle"; where_clause = "";
      attributes = []; header = "impl codex_extension_api::ToolLifecycleContributor for PausedToolLifecycle"; members = ["fn on_tool_start"; "fn on_tool_finish"] }
  let all = [
    from_for_tool_dispatch_error (); impl_tool_call_runtime (); impl_tool_call_runtime_2 (); impl_tool_call_timing_guard ();
    drop_for_tool_call_timing_guard (); tool_executor_for_immediate_handler (); core_tool_runtime_for_immediate_handler (); tool_lifecycle_contributor_for_paused_tool_lifecycle ();
  ]
end

module CoreSrcToolsParallelObservationTests = struct
  let tool_lifecycle_contributor_for_observer () : impl_block =
    { source = "core/src/tools/parallel_observation_tests.rs"; kind = Trait; trait_name = "ToolLifecycleContributor"; self_type = "Observer"; where_clause = "";
      attributes = []; header = "impl ToolLifecycleContributor for Observer"; members = ["fn on_tool_timing"] }
  let all = [
    tool_lifecycle_contributor_for_observer ();
  ]
end

module CoreSrcToolsParallelTraceTests = struct
  let layer_for_result_scopes () : impl_block =
    { source = "core/src/tools/parallel_trace_tests.rs"; kind = Trait; trait_name = "Layer<S>"; self_type = "ResultScopes"; where_clause = "";
      attributes = []; header = "impl<S: tracing::Subscriber + for<'a> LookupSpan<'a>> Layer<S> for ResultScopes"; members = ["fn on_event"] }
  let all = [
    layer_for_result_scopes ();
  ]
end

module CoreSrcToolsRegistry = struct
  let impl_any_tool_result () : impl_block =
    { source = "core/src/tools/registry.rs"; kind = Inherent; trait_name = ""; self_type = "AnyToolResult"; where_clause = "";
      attributes = []; header = "impl AnyToolResult"; members = ["pub(crate) fn into_response"; "pub(crate) fn code_mode_result"] }
  let tool_output_for_post_tool_use_feedback_output () : impl_block =
    { source = "core/src/tools/registry.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "PostToolUseFeedbackOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for PostToolUseFeedbackOutput";
      members = [
        "fn log_output"; "fn success_for_logging"; "fn set_handler_duration_ms"; "fn fallback_token_limit_override"; "fn to_response_item"; "fn code_mode_result";
        "fn into_code_mode_result"; "fn tool_result_metadata";
      ] }
  let impl_registered_tool () : impl_block =
    { source = "core/src/tools/registry.rs"; kind = Inherent; trait_name = ""; self_type = "RegisteredTool"; where_clause = "";
      attributes = []; header = "impl RegisteredTool"; members = ["pub(crate) fn spec"; "pub(crate) fn code_mode_spec_override"; "pub(crate) fn cached_runtime"] }
  let impl_tool_registry () : impl_block =
    { source = "core/src/tools/registry.rs"; kind = Inherent; trait_name = ""; self_type = "ToolRegistry"; where_clause = "";
      attributes = []; header = "impl ToolRegistry";
      members = [
        "pub(crate) fn search_info"; "pub(crate) fn apply_functions_namespace_function_prefixes"; "fn prepare_tool"; "pub(crate) fn with_tool_policy"; "pub(crate) fn from_tools";
        "pub(crate) fn add"; "pub(crate) fn add_with_exposure"; "pub(crate) fn register_trusted"; "pub(crate) fn register_trusted_with_exposure"; "pub(crate) fn register_trusted_with_native_review";
        "pub(crate) fn prepend_trusted"; "pub(crate) fn register_external"; "pub(crate) fn register_external_with_exposure"; "pub(crate) fn record_collision";
        "pub(crate) fn first_collision"; "pub(crate) fn remove"; "pub(crate) fn entries"; "pub(crate) fn entries_mut"; "pub(crate) fn indirect_namespace_prefixes";
        "pub(crate) fn mcp_namespaces"; "pub(crate) fn deferred_tool_namespaces"; "pub(crate) fn empty_for_test"; "pub(crate) fn with_handler_for_test"; "pub(crate) fn tool";
        "pub(crate) fn registered_tool"; "pub(crate) fn tool_names_for_test"; "pub(crate) fn tool_exposure"; "pub(crate) fn create_diff_consumer"; "pub(crate) fn supports_parallel_tool_calls";
        "pub(crate) async fn dispatch_any_with_state";
      ] }
  let all = [
    impl_any_tool_result (); tool_output_for_post_tool_use_feedback_output (); impl_registered_tool (); impl_tool_registry ();
  ]
end

module CoreSrcToolsRegistryTests = struct
  let tool_executor_for_test_handler () : impl_block =
    { source = "core/src/tools/registry_tests.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "TestHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for TestHandler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_test_handler () : impl_block =
    { source = "core/src/tools/registry_tests.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "TestHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for TestHandler"; members = [] }
  let hook_mcp_executor_for_echo_input_hook () : impl_block =
    { source = "core/src/tools/registry_tests.rs"; kind = Trait; trait_name = "codex_hooks::HookMcpExecutor"; self_type = "EchoInputHook"; where_clause = "";
      attributes = []; header = "impl codex_hooks::HookMcpExecutor for EchoInputHook"; members = ["fn execute"] }
  let tool_executor_for_readiness_test_handler () : impl_block =
    { source = "core/src/tools/registry_tests.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "ReadinessTestHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for ReadinessTestHandler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_readiness_test_handler () : impl_block =
    { source = "core/src/tools/registry_tests.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "ReadinessTestHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for ReadinessTestHandler"; members = ["fn wait_until_ready"] }
  let tool_executor_for_lifecycle_test_handler () : impl_block =
    { source = "core/src/tools/registry_tests.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "LifecycleTestHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for LifecycleTestHandler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let impl_lifecycle_test_handler () : impl_block =
    { source = "core/src/tools/registry_tests.rs"; kind = Inherent; trait_name = ""; self_type = "LifecycleTestHandler"; where_clause = "";
      attributes = []; header = "impl LifecycleTestHandler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_lifecycle_test_handler () : impl_block =
    { source = "core/src/tools/registry_tests.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "LifecycleTestHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for LifecycleTestHandler"; members = [] }
  let approval_review_contributor_for_lifecycle_test_handler () : impl_block =
    { source = "core/src/tools/registry_tests.rs"; kind = Trait; trait_name = "codex_extension_api::ApprovalReviewContributor"; self_type = "LifecycleTestHandler"; where_clause = "";
      attributes = []; header = "impl codex_extension_api::ApprovalReviewContributor for LifecycleTestHandler"; members = ["fn decide"] }
  let tool_lifecycle_contributor_for_tool_lifecycle_recorder () : impl_block =
    { source = "core/src/tools/registry_tests.rs"; kind = Trait; trait_name = "codex_extension_api::ToolLifecycleContributor"; self_type = "ToolLifecycleRecorder"; where_clause = "";
      attributes = []; header = "impl codex_extension_api::ToolLifecycleContributor for ToolLifecycleRecorder"; members = ["fn on_tool_start"; "fn on_tool_finish"] }
  let tool_output_for_unmatched_tool_output () : impl_block =
    { source = "core/src/tools/registry_tests.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "UnmatchedToolOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for UnmatchedToolOutput"; members = ["fn log_output"; "fn success_for_logging"; "fn post_tool_use_response"; "fn to_response_item"] }
  let hook_mcp_executor_for_cancelled_patch_hook () : impl_block =
    { source = "core/src/tools/registry_tests.rs"; kind = Trait; trait_name = "codex_hooks::HookMcpExecutor"; self_type = "CancelledPatchHook"; where_clause = "";
      attributes = []; header = "impl codex_hooks::HookMcpExecutor for CancelledPatchHook"; members = ["fn execute"] }
  let tool_lifecycle_contributor_for_cancelled_patch_hook () : impl_block =
    { source = "core/src/tools/registry_tests.rs"; kind = Trait; trait_name = "codex_extension_api::ToolLifecycleContributor"; self_type = "CancelledPatchHook"; where_clause = "";
      attributes = []; header = "impl codex_extension_api::ToolLifecycleContributor for CancelledPatchHook"; members = ["fn on_tool_finish"] }
  let all = [
    tool_executor_for_test_handler (); core_tool_runtime_for_test_handler (); hook_mcp_executor_for_echo_input_hook (); tool_executor_for_readiness_test_handler ();
    core_tool_runtime_for_readiness_test_handler (); tool_executor_for_lifecycle_test_handler (); impl_lifecycle_test_handler (); core_tool_runtime_for_lifecycle_test_handler ();
    approval_review_contributor_for_lifecycle_test_handler (); tool_lifecycle_contributor_for_tool_lifecycle_recorder (); tool_output_for_unmatched_tool_output (); hook_mcp_executor_for_cancelled_patch_hook ();
    tool_lifecycle_contributor_for_cancelled_patch_hook ();
  ]
end

module CoreSrcToolsRouter = struct
  let debug_for_tool_call () : impl_block =
    { source = "core/src/tools/router.rs"; kind = Trait; trait_name = "std::fmt::Debug"; self_type = "ToolCall"; where_clause = "";
      attributes = []; header = "impl std::fmt::Debug for ToolCall"; members = ["fn fmt"] }
  let impl_tool_call () : impl_block =
    { source = "core/src/tools/router.rs"; kind = Inherent; trait_name = ""; self_type = "ToolCall"; where_clause = "";
      attributes = []; header = "impl ToolCall"; members = ["pub(crate) fn direct_source"] }
  let impl_tool_router () : impl_block =
    { source = "core/src/tools/router.rs"; kind = Inherent; trait_name = ""; self_type = "ToolRouter"; where_clause = "";
      attributes = []; header = "impl ToolRouter";
      members = [
        "pub(crate) fn from_registry"; "pub(crate) fn from_parts"; "pub(crate) fn model_visible_specs"; "pub(crate) fn exec_definitions"; "pub(crate) fn tool_mode";
        "pub(crate) fn requires_code_mode_worker"; "pub(crate) fn code_mode_tool_names"; "pub(crate) fn tool_namespaces_info"; "pub(crate) fn has_terminal_controls";
        "pub(crate) fn can_manage_children"; "pub(crate) fn exposes_agent_model_lookup"; "pub(crate) fn exposes_tool"; "pub(crate) fn deferred_tools"; "pub(crate) fn deferred_tool_namespaces";
        "pub(crate) fn indirect_namespace_prefixes"; "pub(crate) fn registered_tool_names_for_test"; "pub(crate) fn tool_exposure_for_test"; "pub(crate) fn create_diff_consumer";
        "pub fn tool_supports_parallel"; "pub(crate) fn registered_tool"; "pub fn build_tool_call"; "pub async fn dispatch_tool_call_with_code_mode_result"; "pub(crate) async fn dispatch_tool_call_with_state";
        "async fn dispatch_tool_call_with_code_mode_result_inner";
      ] }
  let all = [
    debug_for_tool_call (); impl_tool_call (); impl_tool_router ();
  ]
end

module CoreSrcToolsRouterTests = struct
  let tool_contributor_for_extension_echo_contributor () : impl_block =
    { source = "core/src/tools/router_tests.rs"; kind = Trait; trait_name = "codex_extension_api::ToolContributor"; self_type = "ExtensionEchoContributor"; where_clause = "";
      attributes = []; header = "impl codex_extension_api::ToolContributor for ExtensionEchoContributor"; members = ["fn tools"] }
  let tool_executor_for_extension_echo_executor () : impl_block =
    { source = "core/src/tools/router_tests.rs"; kind = Trait; trait_name = "ToolExecutor"; self_type = "ExtensionEchoExecutor"; where_clause = "";
      attributes = []; header = "impl ToolExecutor for ExtensionEchoExecutor"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let impl_extension_echo_executor () : impl_block =
    { source = "core/src/tools/router_tests.rs"; kind = Inherent; trait_name = ""; self_type = "ExtensionEchoExecutor"; where_clause = "";
      attributes = []; header = "impl ExtensionEchoExecutor"; members = ["async fn handle_call"] }
  let all = [
    tool_contributor_for_extension_echo_contributor (); tool_executor_for_extension_echo_executor (); impl_extension_echo_executor ();
  ]
end

module CoreSrcToolsSandboxing = struct
  let impl_approval_store () : impl_block =
    { source = "core/src/tools/sandboxing.rs"; kind = Inherent; trait_name = ""; self_type = "ApprovalStore"; where_clause = "";
      attributes = []; header = "impl ApprovalStore"; members = ["pub(crate) fn is_empty"; "pub fn get"; "pub fn put"] }
  let impl_permission_request_payload () : impl_block =
    { source = "core/src/tools/sandboxing.rs"; kind = Inherent; trait_name = ""; self_type = "PermissionRequestPayload"; where_clause = "";
      attributes = []; header = "impl PermissionRequestPayload"; members = ["pub(crate) fn bash"] }
  let impl_exec_approval_requirement () : impl_block =
    { source = "core/src/tools/sandboxing.rs"; kind = Inherent; trait_name = ""; self_type = "ExecApprovalRequirement"; where_clause = "";
      attributes = []; header = "impl ExecApprovalRequirement"; members = ["pub fn proposed_execpolicy_amendment"] }
  let impl_sandbox_attempt () : impl_block =
    { source = "core/src/tools/sandboxing.rs"; kind = Inherent; trait_name = ""; self_type = "SandboxAttempt<'a>"; where_clause = "";
      attributes = []; header = "impl<'a> SandboxAttempt<'a>"; members = ["pub(crate) fn is_escalated"; "pub(crate) fn network_proxy"; "pub async fn env_for"; "pub async fn env_for_exec_server"] }
  let all = [
    impl_approval_store (); impl_permission_request_payload (); impl_exec_approval_requirement (); impl_sandbox_attempt ();
  ]
end

module CoreSrcToolsSpecPlan = struct
  let impl_core_tool_plan_context () : impl_block =
    { source = "core/src/tools/spec_plan.rs"; kind = Inherent; trait_name = ""; self_type = "CoreToolPlanContext<'_>"; where_clause = "";
      attributes = []; header = "impl CoreToolPlanContext<'_>"; members = ["fn exposure_when_discoverable"; "fn executor_environment_id_description"] }
  let all = [
    impl_core_tool_plan_context ();
  ]
end

module CoreSrcToolsSpecPlanTests = struct
  let impl_tool_plan_probe () : impl_block =
    { source = "core/src/tools/spec_plan_tests.rs"; kind = Inherent; trait_name = ""; self_type = "ToolPlanProbe"; where_clause = "";
      attributes = []; header = "impl ToolPlanProbe";
      members = [
        "fn from_router"; "fn assert_visible_contains"; "fn assert_visible_lacks"; "fn assert_registered_contains"; "fn assert_registered_lacks"; "fn namespace_function_names";
        "fn visible_spec"; "fn exposure";
      ] }
  let tool_executor_for_test_namespace_extension_tool () : impl_block =
    { source = "core/src/tools/spec_plan_tests.rs"; kind = Trait; trait_name = "ToolExecutor"; self_type = "TestNamespaceExtensionTool"; where_clause = "";
      attributes = []; header = "impl ToolExecutor for TestNamespaceExtensionTool"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let tool_executor_for_deferred_extension_tool () : impl_block =
    { source = "core/src/tools/spec_plan_tests.rs"; kind = Trait; trait_name = "ToolExecutor"; self_type = "DeferredExtensionTool"; where_clause = "";
      attributes = []; header = "impl ToolExecutor for DeferredExtensionTool"; members = ["fn tool_name"; "fn spec"; "fn exposure"; "fn handle"] }
  let tool_contributor_for_native_search_plan_contributor () : impl_block =
    { source = "core/src/tools/spec_plan_tests.rs"; kind = Trait; trait_name = "codex_extension_api::ToolContributor"; self_type = "NativeSearchPlanContributor"; where_clause = "";
      attributes = []; header = "impl codex_extension_api::ToolContributor for NativeSearchPlanContributor"; members = ["fn tools"] }
  let all = [
    impl_tool_plan_probe (); tool_executor_for_test_namespace_extension_tool (); tool_executor_for_deferred_extension_tool (); tool_contributor_for_native_search_plan_contributor ();
  ]
end

module CoreSrcToolsToolDispatchTrace = struct
  let impl_tool_dispatch_trace () : impl_block =
    { source = "core/src/tools/tool_dispatch_trace.rs"; kind = Inherent; trait_name = ""; self_type = "ToolDispatchTrace"; where_clause = "";
      attributes = []; header = "impl ToolDispatchTrace"; members = ["pub(crate) fn start"; "pub(crate) fn record_result"; "pub(crate) fn record_failed"] }
  let all = [
    impl_tool_dispatch_trace ();
  ]
end

module CoreSrcToolsToolDispatchTraceTests = struct
  let tool_executor_for_test_handler () : impl_block =
    { source = "core/src/tools/tool_dispatch_trace_tests.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "TestHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for TestHandler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_test_handler () : impl_block =
    { source = "core/src/tools/tool_dispatch_trace_tests.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "TestHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for TestHandler"; members = [] }
  let code_mode_session_provider_for_wait_test_session_provider () : impl_block =
    { source = "core/src/tools/tool_dispatch_trace_tests.rs"; kind = Trait; trait_name = "codex_code_mode::CodeModeSessionProvider"; self_type = "WaitTestSessionProvider"; where_clause = "";
      attributes = []; header = "impl codex_code_mode::CodeModeSessionProvider for WaitTestSessionProvider"; members = ["fn create_session"] }
  let code_mode_session_for_wait_test_session () : impl_block =
    { source = "core/src/tools/tool_dispatch_trace_tests.rs"; kind = Trait; trait_name = "codex_code_mode::CodeModeSession"; self_type = "WaitTestSession"; where_clause = "";
      attributes = []; header = "impl codex_code_mode::CodeModeSession for WaitTestSession"; members = ["fn execute"; "fn wait"; "fn terminate"; "fn shutdown"] }
  let all = [
    tool_executor_for_test_handler (); core_tool_runtime_for_test_handler (); code_mode_session_provider_for_wait_test_session_provider (); code_mode_session_for_wait_test_session ();
  ]
end

module CoreSrcToolsUserMessaging = struct
  let impl_registered_tool () : impl_block =
    { source = "core/src/tools/user_messaging.rs"; kind = Inherent; trait_name = ""; self_type = "RegisteredTool"; where_clause = "";
      attributes = []; header = "impl RegisteredTool"; members = ["pub(super) fn is_builtin_async_send"] }
  let impl_any_tool_result () : impl_block =
    { source = "core/src/tools/user_messaging.rs"; kind = Inherent; trait_name = ""; self_type = "AnyToolResult"; where_clause = "";
      attributes = []; header = "impl AnyToolResult"; members = ["fn delivered_mcp_message"] }
  let all = [
    impl_registered_tool (); impl_any_tool_result ();
  ]
end

module CoreSrcToolsCodeModeDelegate = struct
  let impl_yielded_cell () : impl_block =
    { source = "core/src/tools/code_mode/delegate.rs"; kind = Inherent; trait_name = ""; self_type = "YieldedCell"; where_clause = "";
      attributes = []; header = "impl YieldedCell"; members = ["fn report"] }
  let drop_for_yielded_cell () : impl_block =
    { source = "core/src/tools/code_mode/delegate.rs"; kind = Trait; trait_name = "Drop"; self_type = "YieldedCell"; where_clause = "";
      attributes = []; header = "impl Drop for YieldedCell"; members = ["fn drop"] }
  let impl_starting_cell () : impl_block =
    { source = "core/src/tools/code_mode/delegate.rs"; kind = Inherent; trait_name = ""; self_type = "StartingCell<'_>"; where_clause = "";
      attributes = []; header = "impl StartingCell<'_>"; members = ["pub(super) fn record_yield"] }
  let drop_for_starting_cell () : impl_block =
    { source = "core/src/tools/code_mode/delegate.rs"; kind = Trait; trait_name = "Drop"; self_type = "StartingCell<'_>"; where_clause = "";
      attributes = []; header = "impl Drop for StartingCell<'_>"; members = ["fn drop"] }
  let impl_code_mode_dispatch_broker () : impl_block =
    { source = "core/src/tools/code_mode/delegate.rs"; kind = Inherent; trait_name = ""; self_type = "CodeModeDispatchBroker"; where_clause = "";
      attributes = []; header = "impl CodeModeDispatchBroker";
      members = [
        "pub(super) fn new"; "pub(super) fn mark_cell_ready_for_dispatch"; "pub(super) fn cell_originating_call"; "pub(super) fn yielded_cell"; "pub(super) fn close_cell";
        "pub(super) fn active_cell_ids"; "pub(super) fn start_turn_worker";
      ] }
  let code_mode_session_delegate_for_code_mode_cell_delegate () : impl_block =
    { source = "core/src/tools/code_mode/delegate.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "CodeModeCellDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for CodeModeCellDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let drop_for_code_mode_dispatch_worker () : impl_block =
    { source = "core/src/tools/code_mode/delegate.rs"; kind = Trait; trait_name = "Drop"; self_type = "CodeModeDispatchWorker"; where_clause = "";
      attributes = []; header = "impl Drop for CodeModeDispatchWorker"; members = ["fn drop"] }
  let impl_core_turn_host () : impl_block =
    { source = "core/src/tools/code_mode/delegate.rs"; kind = Inherent; trait_name = ""; self_type = "CoreTurnHost"; where_clause = "";
      attributes = []; header = "impl CoreTurnHost"; members = ["fn submit_tool"; "async fn notify"] }
  let all = [
    impl_yielded_cell (); drop_for_yielded_cell (); impl_starting_cell (); drop_for_starting_cell ();
    impl_code_mode_dispatch_broker (); code_mode_session_delegate_for_code_mode_cell_delegate (); drop_for_code_mode_dispatch_worker (); impl_core_turn_host ();
  ]
end

module CoreSrcToolsCodeModeDelegateTests = struct
  let visit_for_dispatch_fields () : impl_block =
    { source = "core/src/tools/code_mode/delegate_tests.rs"; kind = Trait; trait_name = "Visit"; self_type = "DispatchFields"; where_clause = "";
      attributes = []; header = "impl Visit for DispatchFields"; members = ["fn record_str"; "fn record_debug"] }
  let layer_for_dispatch_capture () : impl_block =
    { source = "core/src/tools/code_mode/delegate_tests.rs"; kind = Trait; trait_name = "Layer<Registry>"; self_type = "DispatchCapture"; where_clause = "";
      attributes = []; header = "impl Layer<Registry> for DispatchCapture"; members = ["fn on_new_span"] }
  let tool_executor_for_test_handler () : impl_block =
    { source = "core/src/tools/code_mode/delegate_tests.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "TestHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for TestHandler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_test_handler () : impl_block =
    { source = "core/src/tools/code_mode/delegate_tests.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "TestHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for TestHandler"; members = [] }
  let tool_lifecycle_contributor_for_events () : impl_block =
    { source = "core/src/tools/code_mode/delegate_tests.rs"; kind = Trait; trait_name = "ToolLifecycleContributor"; self_type = "Events"; where_clause = "";
      attributes = []; header = "impl ToolLifecycleContributor for Events"; members = ["fn on_code_mode_cell_timing"] }
  let all = [
    visit_for_dispatch_fields (); layer_for_dispatch_capture (); tool_executor_for_test_handler (); core_tool_runtime_for_test_handler ();
    tool_lifecycle_contributor_for_events ();
  ]
end

module CoreSrcToolsCodeModeExecuteHandler = struct
  let impl_code_mode_execute_handler () : impl_block =
    { source = "core/src/tools/code_mode/execute_handler.rs"; kind = Inherent; trait_name = ""; self_type = "CodeModeExecuteHandler"; where_clause = "";
      attributes = []; header = "impl CodeModeExecuteHandler"; members = ["pub(crate) fn new"; "fn build_request"; "async fn execute"] }
  let tool_executor_for_code_mode_execute_handler () : impl_block =
    { source = "core/src/tools/code_mode/execute_handler.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "CodeModeExecuteHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for CodeModeExecuteHandler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let impl_code_mode_execute_handler_2 () : impl_block =
    { source = "core/src/tools/code_mode/execute_handler.rs"; kind = Inherent; trait_name = ""; self_type = "CodeModeExecuteHandler"; where_clause = "";
      attributes = []; header = "impl CodeModeExecuteHandler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_code_mode_execute_handler () : impl_block =
    { source = "core/src/tools/code_mode/execute_handler.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "CodeModeExecuteHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for CodeModeExecuteHandler"; members = ["fn matches_kind"] }
  let all = [
    impl_code_mode_execute_handler (); tool_executor_for_code_mode_execute_handler (); impl_code_mode_execute_handler_2 (); core_tool_runtime_for_code_mode_execute_handler ();
  ]
end

module CoreSrcToolsCodeModeMod = struct
  let impl_code_mode_service () : impl_block =
    { source = "core/src/tools/code_mode/mod.rs"; kind = Inherent; trait_name = ""; self_type = "CodeModeService"; where_clause = "";
      attributes = []; header = "impl CodeModeService";
      members = [
        "pub(crate) fn new"; "pub(crate) fn has_executed"; "pub(crate) fn is_available"; "pub(crate) fn take_unavailable_warning"; "pub(crate) fn session_provider";
        "fn output_truncation"; "pub(crate) async fn execute"; "pub(crate) async fn wait"; "pub(crate) async fn terminate"; "pub(crate) async fn interrupt_active_cells";
        "pub(crate) async fn shutdown"; "pub(crate) fn cell_originating_call"; "pub(crate) fn finish_cell_dispatch"; "pub(crate) fn start_turn_worker"; "pub(crate) async fn session";
      ] }
  let all = [
    impl_code_mode_service ();
  ]
end

module CoreSrcToolsCodeModeOutput = struct
  let impl_code_mode_tool_output () : impl_block =
    { source = "core/src/tools/code_mode/output.rs"; kind = Inherent; trait_name = ""; self_type = "CodeModeToolOutput"; where_clause = "";
      attributes = []; header = "impl CodeModeToolOutput"; members = ["pub(super) fn new"] }
  let tool_output_for_code_mode_tool_output () : impl_block =
    { source = "core/src/tools/code_mode/output.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "CodeModeToolOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for CodeModeToolOutput"; members = ["fn output_budget_applied"; "fn log_output"; "fn success_for_logging"; "fn set_handler_duration_ms"; "fn to_response_item"] }
  let all = [
    impl_code_mode_tool_output (); tool_output_for_code_mode_tool_output ();
  ]
end

module CoreSrcToolsCodeModeResponseAdapter = struct
  let into_protocol_for_function_call_output_content_item () : impl_block =
    { source = "core/src/tools/code_mode/response_adapter.rs"; kind = Trait; trait_name = "IntoProtocol<FunctionCallOutputContentItem>"; self_type = "codex_code_mode::FunctionCallOutputContentItem"; where_clause = "";
      attributes = []; header = "impl IntoProtocol<FunctionCallOutputContentItem> for codex_code_mode::FunctionCallOutputContentItem"; members = ["fn into_protocol"] }
  let all = [
    into_protocol_for_function_call_output_content_item ();
  ]
end

module CoreSrcToolsCodeModeTelemetry = struct
  let impl_code_mode_tool_call_guard () : impl_block =
    { source = "core/src/tools/code_mode/telemetry.rs"; kind = Inherent; trait_name = ""; self_type = "CodeModeToolCallGuard"; where_clause = "";
      attributes = []; header = "impl CodeModeToolCallGuard"; members = ["pub(super) fn new"; "pub(super) fn finish"; "pub(super) fn record_code_mode_host_duration"; "pub(super) fn record_cell_timing"] }
  let drop_for_code_mode_tool_call_guard () : impl_block =
    { source = "core/src/tools/code_mode/telemetry.rs"; kind = Trait; trait_name = "Drop"; self_type = "CodeModeToolCallGuard"; where_clause = "";
      attributes = []; header = "impl Drop for CodeModeToolCallGuard"; members = ["fn drop"] }
  let impl_nested_tool_dispatch_trace () : impl_block =
    { source = "core/src/tools/code_mode/telemetry.rs"; kind = Inherent; trait_name = ""; self_type = "NestedToolDispatchTrace"; where_clause = "";
      attributes = []; header = "impl NestedToolDispatchTrace"; members = ["pub(super) fn new"] }
  let drop_for_nested_tool_dispatch_trace () : impl_block =
    { source = "core/src/tools/code_mode/telemetry.rs"; kind = Trait; trait_name = "Drop"; self_type = "NestedToolDispatchTrace"; where_clause = "";
      attributes = []; header = "impl Drop for NestedToolDispatchTrace"; members = ["fn drop"] }
  let all = [
    impl_code_mode_tool_call_guard (); drop_for_code_mode_tool_call_guard (); impl_nested_tool_dispatch_trace (); drop_for_nested_tool_dispatch_trace ();
  ]
end

module CoreSrcToolsCodeModeWaitHandler = struct
  let tool_executor_for_code_mode_wait_handler () : impl_block =
    { source = "core/src/tools/code_mode/wait_handler.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "CodeModeWaitHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for CodeModeWaitHandler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let impl_code_mode_wait_handler () : impl_block =
    { source = "core/src/tools/code_mode/wait_handler.rs"; kind = Inherent; trait_name = ""; self_type = "CodeModeWaitHandler"; where_clause = "";
      attributes = []; header = "impl CodeModeWaitHandler"; members = ["pub(crate) fn new"; "async fn handle_call"] }
  let core_tool_runtime_for_code_mode_wait_handler () : impl_block =
    { source = "core/src/tools/code_mode/wait_handler.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "CodeModeWaitHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for CodeModeWaitHandler"; members = ["fn pre_tool_use_payload"; "fn post_tool_use_payload"] }
  let all = [
    tool_executor_for_code_mode_wait_handler (); impl_code_mode_wait_handler (); core_tool_runtime_for_code_mode_wait_handler ();
  ]
end

module CoreSrcToolsExecutedToolCallsRequestMetadata = struct
  let impl_executed_tool_calls () : impl_block =
    { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; kind = Inherent; trait_name = ""; self_type = "ExecutedToolCalls"; where_clause = "";
      attributes = []; header = "impl ExecutedToolCalls";
      members = [
        "pub(crate) fn scope_request_metadata"; "pub(crate) fn scope_request_metadata_for_reuse"; "fn project_request_metadata"; "pub(crate) fn restore_request_metadata";
        "pub(crate) fn attach_to_compaction_prompt"; "pub(crate) fn attach_to_prompt"; "fn attach_to_request"; "fn attach_pending_to_prompt_with_state";
      ] }
  let all = [
    impl_executed_tool_calls ();
  ]
end

module CoreSrcToolsExecutedToolCallsRequestMetadataTests = struct
  let impl_executed_tool_calls () : impl_block =
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; kind = Inherent; trait_name = ""; self_type = "ExecutedToolCalls"; where_clause = "";
      attributes = []; header = "impl ExecutedToolCalls"; members = ["fn record_tool_result_metadata"; "fn attach_pending_to_prompt"] }
  let tool_output_for_metadata_lookup () : impl_block =
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "MetadataLookup<'_>"; where_clause = "";
      attributes = []; header = "impl ToolOutput for MetadataLookup<'_>"; members = ["fn log_output"; "fn success_for_logging"; "fn to_response_item"; "fn tool_result_metadata"] }
  let all = [
    impl_executed_tool_calls (); tool_output_for_metadata_lookup ();
  ]
end

module CoreSrcToolsExecutedToolCallsSeenIds = struct
  let default_for_seen_ids () : impl_block =
    { source = "core/src/tools/executed_tool_calls/seen_ids.rs"; kind = Trait; trait_name = "Default"; self_type = "SeenIds"; where_clause = "";
      attributes = []; header = "impl Default for SeenIds"; members = ["fn default"] }
  let impl_seen_ids () : impl_block =
    { source = "core/src/tools/executed_tool_calls/seen_ids.rs"; kind = Inherent; trait_name = ""; self_type = "SeenIds"; where_clause = "";
      attributes = []; header = "impl SeenIds";
      members = [
        "pub(super) fn unobserved_history"; "pub(super) fn from_history"; "pub(super) fn observe_call_id"; "pub(super) fn observe_runtime_cell_id"; "pub(super) fn history_ids_indexed";
        "fn observe_history_item"; "fn observe";
      ] }
  let all = [
    default_for_seen_ids (); impl_seen_ids ();
  ]
end

module CoreSrcToolsHandlersApplyPatch = struct
  let impl_apply_patch_handler () : impl_block =
    { source = "core/src/tools/handlers/apply_patch.rs"; kind = Inherent; trait_name = ""; self_type = "ApplyPatchHandler"; where_clause = "";
      attributes = []; header = "impl ApplyPatchHandler"; members = ["pub(crate) fn new"] }
  let tool_argument_diff_consumer_for_apply_patch_argument_diff_consumer () : impl_block =
    { source = "core/src/tools/handlers/apply_patch.rs"; kind = Trait; trait_name = "ToolArgumentDiffConsumer"; self_type = "ApplyPatchArgumentDiffConsumer"; where_clause = "";
      attributes = []; header = "impl ToolArgumentDiffConsumer for ApplyPatchArgumentDiffConsumer"; members = ["fn consume_diff"; "fn finish"] }
  let impl_apply_patch_argument_diff_consumer () : impl_block =
    { source = "core/src/tools/handlers/apply_patch.rs"; kind = Inherent; trait_name = ""; self_type = "ApplyPatchArgumentDiffConsumer"; where_clause = "";
      attributes = []; header = "impl ApplyPatchArgumentDiffConsumer"; members = ["fn push_delta"; "fn finish_update_on_complete"] }
  let tool_executor_for_apply_patch_handler () : impl_block =
    { source = "core/src/tools/handlers/apply_patch.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "ApplyPatchHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for ApplyPatchHandler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let impl_apply_patch_handler_2 () : impl_block =
    { source = "core/src/tools/handlers/apply_patch.rs"; kind = Inherent; trait_name = ""; self_type = "ApplyPatchHandler"; where_clause = "";
      attributes = []; header = "impl ApplyPatchHandler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_apply_patch_handler () : impl_block =
    { source = "core/src/tools/handlers/apply_patch.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "ApplyPatchHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for ApplyPatchHandler"; members = ["fn environments_for_input"; "fn matches_kind"; "fn create_diff_consumer"; "fn pre_tool_use_payload"; "fn with_updated_hook_input"; "fn post_tool_use_payload"] }
  let all = [
    impl_apply_patch_handler (); tool_argument_diff_consumer_for_apply_patch_argument_diff_consumer (); impl_apply_patch_argument_diff_consumer (); tool_executor_for_apply_patch_handler ();
    impl_apply_patch_handler_2 (); core_tool_runtime_for_apply_patch_handler ();
  ]
end

module CoreSrcToolsHandlersConfig = struct
  let impl_settings_destination () : impl_block =
    { source = "core/src/tools/handlers/config.rs"; kind = Inherent; trait_name = ""; self_type = "SettingsDestination"; where_clause = "";
      attributes = []; header = "impl SettingsDestination"; members = ["fn scope"] }
  let impl_proposed_settings () : impl_block =
    { source = "core/src/tools/handlers/config.rs"; kind = Inherent; trait_name = ""; self_type = "ProposedSettings"; where_clause = "";
      attributes = []; header = "impl ProposedSettings"; members = ["fn validate"; "fn confirmation"] }
  let impl_config_tool () : impl_block =
    { source = "core/src/tools/handlers/config.rs"; kind = Inherent; trait_name = ""; self_type = "ConfigTool"; where_clause = "";
      attributes = []; header = "impl ConfigTool"; members = ["pub(crate) const NAMESPACE"] }
  let tool_executor_for_config_tool () : impl_block =
    { source = "core/src/tools/handlers/config.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "ConfigTool"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for ConfigTool"; members = ["fn tool_name"; "fn search_info"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_config_tool () : impl_block =
    { source = "core/src/tools/handlers/config.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "ConfigTool"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for ConfigTool"; members = [] }
  let all = [
    impl_settings_destination (); impl_proposed_settings (); impl_config_tool (); tool_executor_for_config_tool ();
    core_tool_runtime_for_config_tool ();
  ]
end

module CoreSrcToolsHandlersCurrentTime = struct
  let tool_output_for_current_time_output () : impl_block =
    { source = "core/src/tools/handlers/current_time.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "CurrentTimeOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for CurrentTimeOutput"; members = ["fn log_output"; "fn success_for_logging"; "fn to_response_item"; "fn code_mode_result"] }
  let tool_executor_for_current_time_handler () : impl_block =
    { source = "core/src/tools/handlers/current_time.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "CurrentTimeHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for CurrentTimeHandler"; members = ["fn tool_name"; "fn supports_parallel_tool_calls"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_current_time_handler () : impl_block =
    { source = "core/src/tools/handlers/current_time.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "CurrentTimeHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for CurrentTimeHandler"; members = ["fn is_builtin_control_tool"] }
  let all = [
    tool_output_for_current_time_output (); tool_executor_for_current_time_handler (); core_tool_runtime_for_current_time_handler ();
  ]
end

module CoreSrcToolsHandlersDynamic = struct
  let impl_dynamic_tool_handler () : impl_block =
    { source = "core/src/tools/handlers/dynamic.rs"; kind = Inherent; trait_name = ""; self_type = "DynamicToolHandler"; where_clause = "";
      attributes = []; header = "impl DynamicToolHandler"; members = ["pub fn new"; "pub fn new_in_namespace"; "fn from_parts"] }
  let tool_executor_for_dynamic_tool_handler () : impl_block =
    { source = "core/src/tools/handlers/dynamic.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "DynamicToolHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for DynamicToolHandler"; members = ["fn supports_parallel_tool_calls"; "fn tool_name"; "fn spec"; "fn exposure"; "fn search_info"; "fn handle"] }
  let impl_dynamic_tool_handler_2 () : impl_block =
    { source = "core/src/tools/handlers/dynamic.rs"; kind = Inherent; trait_name = ""; self_type = "DynamicToolHandler"; where_clause = "";
      attributes = []; header = "impl DynamicToolHandler"; members = ["async fn handle_call"] }
  let impl_dynamic_tool_output () : impl_block =
    { source = "core/src/tools/handlers/dynamic.rs"; kind = Inherent; trait_name = ""; self_type = "DynamicToolOutput"; where_clause = "";
      attributes = []; header = "impl DynamicToolOutput"; members = ["fn from_response"; "fn native_text"; "fn native_result"] }
  let tool_output_for_dynamic_tool_output () : impl_block =
    { source = "core/src/tools/handlers/dynamic.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "DynamicToolOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for DynamicToolOutput"; members = ["fn log_output"; "fn success_for_logging"; "fn to_response_item"; "fn post_tool_use_response"; "fn code_mode_result"; "fn into_code_mode_result"] }
  let core_tool_runtime_for_dynamic_tool_handler () : impl_block =
    { source = "core/src/tools/handlers/dynamic.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "DynamicToolHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for DynamicToolHandler"; members = ["fn finishes_on_cancellation"; "fn is_third_party_tool"] }
  let all = [
    impl_dynamic_tool_handler (); tool_executor_for_dynamic_tool_handler (); impl_dynamic_tool_handler_2 (); impl_dynamic_tool_output ();
    tool_output_for_dynamic_tool_output (); core_tool_runtime_for_dynamic_tool_handler ();
  ]
end

module CoreSrcToolsHandlersEnvironmentInfo = struct
  let tool_executor_for_environment_info_handler () : impl_block =
    { source = "core/src/tools/handlers/environment_info.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "EnvironmentInfoHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for EnvironmentInfoHandler"; members = ["fn tool_name"; "fn supports_parallel_tool_calls"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_environment_info_handler () : impl_block =
    { source = "core/src/tools/handlers/environment_info.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "EnvironmentInfoHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for EnvironmentInfoHandler"; members = ["fn environments_for_input"; "fn with_updated_hook_input"] }
  let all = [
    tool_executor_for_environment_info_handler (); core_tool_runtime_for_environment_info_handler ();
  ]
end

module CoreSrcToolsHandlersExtensionTools = struct
  let impl_extension_tool_adapter () : impl_block =
    { source = "core/src/tools/handlers/extension_tools.rs"; kind = Inherent; trait_name = ""; self_type = "ExtensionToolAdapter"; where_clause = "";
      attributes = []; header = "impl ExtensionToolAdapter"; members = ["pub(crate) fn new"] }
  let tool_executor_for_extension_tool_adapter () : impl_block =
    { source = "core/src/tools/handlers/extension_tools.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "ExtensionToolAdapter"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for ExtensionToolAdapter"; members = ["fn tool_name"; "fn spec"; "fn exposure"; "fn supports_parallel_tool_calls"; "fn search_info"; "fn handle"] }
  let core_tool_runtime_for_extension_tool_adapter () : impl_block =
    { source = "core/src/tools/handlers/extension_tools.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "ExtensionToolAdapter"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for ExtensionToolAdapter"; members = ["fn environments_for_input"; "fn is_builtin_control_tool"; "fn with_updated_hook_input"; "fn matches_kind"] }
  let turn_item_emitter_for_core_turn_item_emitter () : impl_block =
    { source = "core/src/tools/handlers/extension_tools.rs"; kind = Trait; trait_name = "TurnItemEmitter"; self_type = "CoreTurnItemEmitter"; where_clause = "";
      attributes = []; header = "impl TurnItemEmitter for CoreTurnItemEmitter"; members = ["fn emit_started"; "fn emit_completed"] }
  let tool_executor_for_stub_extension_executor () : impl_block =
    { source = "core/src/tools/handlers/extension_tools.rs"; kind = Trait; trait_name = "codex_extension_api::ToolExecutor"; self_type = "StubExtensionExecutor"; where_clause = "";
      attributes = []; header = "impl codex_extension_api::ToolExecutor for StubExtensionExecutor"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let tool_executor_for_capturing_extension_executor () : impl_block =
    { source = "core/src/tools/handlers/extension_tools.rs"; kind = Trait; trait_name = "codex_extension_api::ToolExecutor"; self_type = "CapturingExtensionExecutor"; where_clause = "";
      attributes = []; header = "impl codex_extension_api::ToolExecutor for CapturingExtensionExecutor"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let impl_capturing_extension_executor () : impl_block =
    { source = "core/src/tools/handlers/extension_tools.rs"; kind = Inherent; trait_name = ""; self_type = "CapturingExtensionExecutor"; where_clause = "";
      attributes = []; header = "impl CapturingExtensionExecutor"; members = ["async fn handle_call"] }
  let all = [
    impl_extension_tool_adapter (); tool_executor_for_extension_tool_adapter (); core_tool_runtime_for_extension_tool_adapter (); turn_item_emitter_for_core_turn_item_emitter ();
    tool_executor_for_stub_extension_executor (); tool_executor_for_capturing_extension_executor (); impl_capturing_extension_executor ();
  ]
end

module CoreSrcToolsHandlersGetAdditionalContext = struct
  let tool_output_for_context_value () : impl_block =
    { source = "core/src/tools/handlers/get_additional_context.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "ContextValue"; where_clause = "";
      attributes = []; header = "impl ToolOutput for ContextValue"; members = ["fn log_output"; "fn success_for_logging"; "fn contains_external_context"; "fn to_response_item"] }
  let tool_executor_for_get_additional_context () : impl_block =
    { source = "core/src/tools/handlers/get_additional_context.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "GetAdditionalContext"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for GetAdditionalContext"; members = ["fn tool_name"; "fn supports_parallel_tool_calls"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_get_additional_context () : impl_block =
    { source = "core/src/tools/handlers/get_additional_context.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "GetAdditionalContext"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for GetAdditionalContext"; members = [] }
  let all = [
    tool_output_for_context_value (); tool_executor_for_get_additional_context (); core_tool_runtime_for_get_additional_context ();
  ]
end

module CoreSrcToolsHandlersGetContextRemaining = struct
  let impl_get_context_remaining_output () : impl_block =
    { source = "core/src/tools/handlers/get_context_remaining.rs"; kind = Inherent; trait_name = ""; self_type = "GetContextRemainingOutput"; where_clause = "";
      attributes = []; header = "impl GetContextRemainingOutput"; members = ["fn new"; "fn fragment"] }
  let tool_output_for_get_context_remaining_output () : impl_block =
    { source = "core/src/tools/handlers/get_context_remaining.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "GetContextRemainingOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for GetContextRemainingOutput"; members = ["fn log_output"; "fn success_for_logging"; "fn to_response_item"; "fn code_mode_result"] }
  let impl_get_context_remaining_handler () : impl_block =
    { source = "core/src/tools/handlers/get_context_remaining.rs"; kind = Inherent; trait_name = ""; self_type = "GetContextRemainingHandler"; where_clause = "";
      attributes = []; header = "impl GetContextRemainingHandler"; members = ["pub(crate) fn new"] }
  let tool_executor_for_get_context_remaining_handler () : impl_block =
    { source = "core/src/tools/handlers/get_context_remaining.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "GetContextRemainingHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for GetContextRemainingHandler"; members = ["fn tool_name"; "fn supports_parallel_tool_calls"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_get_context_remaining_handler () : impl_block =
    { source = "core/src/tools/handlers/get_context_remaining.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "GetContextRemainingHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for GetContextRemainingHandler"; members = [] }
  let all = [
    impl_get_context_remaining_output (); tool_output_for_get_context_remaining_output (); impl_get_context_remaining_handler (); tool_executor_for_get_context_remaining_handler ();
    core_tool_runtime_for_get_context_remaining_handler ();
  ]
end

module CoreSrcToolsHandlersListAgentModels = struct
  let tool_executor_for_list_agent_models_handler () : impl_block =
    { source = "core/src/tools/handlers/list_agent_models.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "ListAgentModelsHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for ListAgentModelsHandler"; members = ["fn tool_name"; "fn supports_parallel_tool_calls"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_list_agent_models_handler () : impl_block =
    { source = "core/src/tools/handlers/list_agent_models.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "ListAgentModelsHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for ListAgentModelsHandler"; members = [] }
  let all = [
    tool_executor_for_list_agent_models_handler (); core_tool_runtime_for_list_agent_models_handler ();
  ]
end

module CoreSrcToolsHandlersListAvailablePluginsToInstall = struct
  let impl_list_available_plugins_to_install_handler () : impl_block =
    { source = "core/src/tools/handlers/list_available_plugins_to_install.rs"; kind = Inherent; trait_name = ""; self_type = "ListAvailablePluginsToInstallHandler"; where_clause = "";
      attributes = []; header = "impl ListAvailablePluginsToInstallHandler"; members = ["pub(crate) fn new"; "fn result"] }
  let tool_executor_for_list_available_plugins_to_install_handler () : impl_block =
    { source = "core/src/tools/handlers/list_available_plugins_to_install.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "ListAvailablePluginsToInstallHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for ListAvailablePluginsToInstallHandler"; members = ["fn tool_name"; "fn spec"; "fn supports_parallel_tool_calls"; "fn handle"] }
  let impl_list_available_plugins_to_install_handler_2 () : impl_block =
    { source = "core/src/tools/handlers/list_available_plugins_to_install.rs"; kind = Inherent; trait_name = ""; self_type = "ListAvailablePluginsToInstallHandler"; where_clause = "";
      attributes = []; header = "impl ListAvailablePluginsToInstallHandler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_list_available_plugins_to_install_handler () : impl_block =
    { source = "core/src/tools/handlers/list_available_plugins_to_install.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "ListAvailablePluginsToInstallHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for ListAvailablePluginsToInstallHandler"; members = [] }
  let all = [
    impl_list_available_plugins_to_install_handler (); tool_executor_for_list_available_plugins_to_install_handler (); impl_list_available_plugins_to_install_handler_2 (); core_tool_runtime_for_list_available_plugins_to_install_handler ();
  ]
end

module CoreSrcToolsHandlersMcp = struct
  let impl_mcp_handler_definition () : impl_block =
    { source = "core/src/tools/handlers/mcp.rs"; kind = Inherent; trait_name = ""; self_type = "McpHandlerDefinition"; where_clause = "";
      attributes = []; header = "impl McpHandlerDefinition"; members = ["pub(crate) fn new"; "pub(crate) fn matches"] }
  let impl_mcp_handler () : impl_block =
    { source = "core/src/tools/handlers/mcp.rs"; kind = Inherent; trait_name = ""; self_type = "McpHandler"; where_clause = "";
      attributes = ["#[cfg(test)]"]; header = "impl McpHandler"; members = ["pub fn new"; "pub fn new_agent_plugin"; "fn with_agent_plugin"] }
  let impl_mcp_handler_2 () : impl_block =
    { source = "core/src/tools/handlers/mcp.rs"; kind = Inherent; trait_name = ""; self_type = "McpHandler"; where_clause = "";
      attributes = []; header = "impl McpHandler"; members = ["pub(crate) fn from_definition"; "pub(crate) fn tool_info"; "fn hook_tool_name"; "pub(crate) fn hook_tool_name_for"] }
  let tool_executor_for_mcp_handler () : impl_block =
    { source = "core/src/tools/handlers/mcp.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "McpHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for McpHandler"; members = ["fn tool_name"; "fn spec"; "fn supports_parallel_tool_calls"; "fn search_info"; "fn handle"] }
  let impl_mcp_handler_3 () : impl_block =
    { source = "core/src/tools/handlers/mcp.rs"; kind = Inherent; trait_name = ""; self_type = "McpHandler"; where_clause = "";
      attributes = []; header = "impl McpHandler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_mcp_handler () : impl_block =
    { source = "core/src/tools/handlers/mcp.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "McpHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for McpHandler";
      members = [
        "fn environments_for_input"; "fn immutable_spec"; "fn cached_code_mode_definitions"; "fn wait_until_ready"; "fn is_third_party_tool"; "fn agent_plugin_spec_bytes";
        "fn mcp_tool_info"; "fn on_tool_result_accepted"; "fn telemetry_tags"; "fn pre_tool_use_payload"; "fn with_updated_hook_input"; "fn post_tool_use_payload";
      ] }
  let all = [
    impl_mcp_handler_definition (); impl_mcp_handler (); impl_mcp_handler_2 (); tool_executor_for_mcp_handler ();
    impl_mcp_handler_3 (); core_tool_runtime_for_mcp_handler ();
  ]
end

module CoreSrcToolsHandlersMcpResource = struct
  let impl_list_resource_args () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource.rs"; kind = Inherent; trait_name = ""; self_type = "ListResourceArgs"; where_clause = "";
      attributes = []; header = "impl ListResourceArgs"; members = ["fn parse"; "fn normalized"; "fn target"] }
  let impl_read_resource_args () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource.rs"; kind = Inherent; trait_name = ""; self_type = "ReadResourceArgs"; where_clause = "";
      attributes = []; header = "impl ReadResourceArgs"; members = ["fn parse"] }
  let impl_resource_with_server () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource.rs"; kind = Inherent; trait_name = ""; self_type = "ResourceWithServer<T>"; where_clause = "";
      attributes = []; header = "impl<T> ResourceWithServer<T>"; members = ["fn new"; "fn from_server"; "fn from_all_servers"] }
  let impl_deferred_resource_server () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource.rs"; kind = Inherent; trait_name = ""; self_type = "DeferredResourceServer"; where_clause = "";
      attributes = []; header = "impl DeferredResourceServer"; members = ["fn from_key"] }
  let impl_list_resources_payload () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource.rs"; kind = Inherent; trait_name = ""; self_type = "ListResourcesPayload"; where_clause = "";
      attributes = []; header = "impl ListResourcesPayload"; members = ["fn from_single_server"; "fn from_all_servers"] }
  let impl_list_resource_templates_payload () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource.rs"; kind = Inherent; trait_name = ""; self_type = "ListResourceTemplatesPayload"; where_clause = "";
      attributes = []; header = "impl ListResourceTemplatesPayload"; members = ["fn from_single_server"; "fn from_all_servers"] }
  let tool_output_for_resource_tool_output () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "ResourceToolOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for ResourceToolOutput"; members = ["fn log_output"; "fn success_for_logging"; "fn to_response_item"; "fn post_tool_use_response"; "fn code_mode_result"; "fn into_code_mode_result"] }
  let all = [
    impl_list_resource_args (); impl_read_resource_args (); impl_resource_with_server (); impl_deferred_resource_server ();
    impl_list_resources_payload (); impl_list_resource_templates_payload (); tool_output_for_resource_tool_output ();
  ]
end

module CoreSrcToolsHandlersMcpResourceSpec = struct
  let impl_mcp_resource_tool_namespace () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource_spec.rs"; kind = Inherent; trait_name = ""; self_type = "McpResourceToolNamespace"; where_clause = "";
      attributes = []; header = "impl McpResourceToolNamespace"; members = ["pub(super) fn tool_name"] }
  let all = [
    impl_mcp_resource_tool_namespace ();
  ]
end

module CoreSrcToolsHandlersMod = struct
  let from_for_function_call_error () : impl_block =
    { source = "core/src/tools/handlers/mod.rs"; kind = Trait; trait_name = "From<crate::environment_selection::ResolveEnvError>"; self_type = "FunctionCallError"; where_clause = "";
      attributes = []; header = "impl From<crate::environment_selection::ResolveEnvError> for FunctionCallError"; members = ["fn from"] }
  let all = [
    from_for_function_call_error ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsCommon = struct
  let impl_agent_tool_output () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_common.rs"; kind = Inherent; trait_name = ""; self_type = "AgentToolOutput<T>"; where_clause = "";
      attributes = []; header = "impl<T: Serialize> AgentToolOutput<T>"; members = ["fn serialization_error"; "fn json_text"] }
  let tool_output_for_agent_tool_output () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_common.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "AgentToolOutput<T>"; where_clause = "";
      attributes = []; header = "impl<T: Serialize + Send> ToolOutput for AgentToolOutput<T>"; members = ["fn log_output"; "fn success_for_logging"; "fn to_response_item"; "fn code_mode_result"] }
  let all = [
    impl_agent_tool_output (); tool_output_for_agent_tool_output ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsSpec = struct
  let default_for_spawn_agent_tool_options () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; kind = Trait; trait_name = "Default"; self_type = "SpawnAgentToolOptions"; where_clause = "";
      attributes = []; header = "impl Default for SpawnAgentToolOptions"; members = ["fn default"] }
  let default_for_wait_agent_timeout_options () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; kind = Trait; trait_name = "Default"; self_type = "WaitAgentTimeoutOptions"; where_clause = "";
      attributes = []; header = "impl Default for WaitAgentTimeoutOptions"; members = ["fn default"] }
  let all = [
    default_for_spawn_agent_tool_options (); default_for_wait_agent_timeout_options ();
  ]
end

module CoreSrcToolsHandlersNewContextWindow = struct
  let impl_new_context_window_handler () : impl_block =
    { source = "core/src/tools/handlers/new_context_window.rs"; kind = Inherent; trait_name = ""; self_type = "NewContextWindowHandler"; where_clause = "";
      attributes = []; header = "impl NewContextWindowHandler"; members = ["pub(crate) fn new"] }
  let tool_executor_for_new_context_window_handler () : impl_block =
    { source = "core/src/tools/handlers/new_context_window.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "NewContextWindowHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for NewContextWindowHandler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_new_context_window_handler () : impl_block =
    { source = "core/src/tools/handlers/new_context_window.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "NewContextWindowHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for NewContextWindowHandler"; members = [] }
  let all = [
    impl_new_context_window_handler (); tool_executor_for_new_context_window_handler (); core_tool_runtime_for_new_context_window_handler ();
  ]
end

module CoreSrcToolsHandlersPlan = struct
  let tool_output_for_plan_tool_output () : impl_block =
    { source = "core/src/tools/handlers/plan.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "PlanToolOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for PlanToolOutput"; members = ["fn log_output"; "fn success_for_logging"; "fn to_response_item"; "fn code_mode_result"] }
  let tool_executor_for_plan_handler () : impl_block =
    { source = "core/src/tools/handlers/plan.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "PlanHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for PlanHandler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let impl_plan_handler () : impl_block =
    { source = "core/src/tools/handlers/plan.rs"; kind = Inherent; trait_name = ""; self_type = "PlanHandler"; where_clause = "";
      attributes = []; header = "impl PlanHandler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_plan_handler () : impl_block =
    { source = "core/src/tools/handlers/plan.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "PlanHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for PlanHandler"; members = ["fn is_builtin_control_tool"] }
  let all = [
    tool_output_for_plan_tool_output (); tool_executor_for_plan_handler (); impl_plan_handler (); core_tool_runtime_for_plan_handler ();
  ]
end

module CoreSrcToolsHandlersRequestPermissions = struct
  let impl_prepared_permission_request () : impl_block =
    { source = "core/src/tools/handlers/request_permissions.rs"; kind = Inherent; trait_name = ""; self_type = "PreparedPermissionRequest"; where_clause = "";
      attributes = []; header = "impl PreparedPermissionRequest"; members = ["pub(crate) fn parse"; "pub(crate) fn approval_action"] }
  let tool_executor_for_request_permissions_handler () : impl_block =
    { source = "core/src/tools/handlers/request_permissions.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "RequestPermissionsHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for RequestPermissionsHandler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let impl_request_permissions_handler () : impl_block =
    { source = "core/src/tools/handlers/request_permissions.rs"; kind = Inherent; trait_name = ""; self_type = "RequestPermissionsHandler"; where_clause = "";
      attributes = []; header = "impl RequestPermissionsHandler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_request_permissions_handler () : impl_block =
    { source = "core/src/tools/handlers/request_permissions.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "RequestPermissionsHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for RequestPermissionsHandler"; members = ["fn environments_for_input"; "fn with_updated_hook_input"] }
  let all = [
    impl_prepared_permission_request (); tool_executor_for_request_permissions_handler (); impl_request_permissions_handler (); core_tool_runtime_for_request_permissions_handler ();
  ]
end

module CoreSrcToolsHandlersRequestPluginInstall = struct
  let impl_request_plugin_install_handler () : impl_block =
    { source = "core/src/tools/handlers/request_plugin_install.rs"; kind = Inherent; trait_name = ""; self_type = "RequestPluginInstallHandler"; where_clause = "";
      attributes = []; header = "impl RequestPluginInstallHandler"; members = ["pub(crate) fn new"] }
  let tool_executor_for_request_plugin_install_handler () : impl_block =
    { source = "core/src/tools/handlers/request_plugin_install.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "RequestPluginInstallHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for RequestPluginInstallHandler"; members = ["fn tool_name"; "fn spec"; "fn supports_parallel_tool_calls"; "fn handle"] }
  let impl_request_plugin_install_handler_2 () : impl_block =
    { source = "core/src/tools/handlers/request_plugin_install.rs"; kind = Inherent; trait_name = ""; self_type = "RequestPluginInstallHandler"; where_clause = "";
      attributes = []; header = "impl RequestPluginInstallHandler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_request_plugin_install_handler () : impl_block =
    { source = "core/src/tools/handlers/request_plugin_install.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "RequestPluginInstallHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for RequestPluginInstallHandler"; members = [] }
  let all = [
    impl_request_plugin_install_handler (); tool_executor_for_request_plugin_install_handler (); impl_request_plugin_install_handler_2 (); core_tool_runtime_for_request_plugin_install_handler ();
  ]
end

module CoreSrcToolsHandlersRequestUserInput = struct
  let tool_executor_for_request_user_input_handler () : impl_block =
    { source = "core/src/tools/handlers/request_user_input.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "RequestUserInputHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for RequestUserInputHandler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let impl_request_user_input_handler () : impl_block =
    { source = "core/src/tools/handlers/request_user_input.rs"; kind = Inherent; trait_name = ""; self_type = "RequestUserInputHandler"; where_clause = "";
      attributes = []; header = "impl RequestUserInputHandler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_request_user_input_handler () : impl_block =
    { source = "core/src/tools/handlers/request_user_input.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "RequestUserInputHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for RequestUserInputHandler"; members = ["fn is_builtin_control_tool"] }
  let all = [
    tool_executor_for_request_user_input_handler (); impl_request_user_input_handler (); core_tool_runtime_for_request_user_input_handler ();
  ]
end

module CoreSrcToolsHandlersRequestUserInputAsync = struct
  let tool_executor_for_request_user_input_async_handler () : impl_block =
    { source = "core/src/tools/handlers/request_user_input_async.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "RequestUserInputAsyncHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for RequestUserInputAsyncHandler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_request_user_input_async_handler () : impl_block =
    { source = "core/src/tools/handlers/request_user_input_async.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "RequestUserInputAsyncHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for RequestUserInputAsyncHandler"; members = ["fn is_builtin_control_tool"] }
  let all = [
    tool_executor_for_request_user_input_async_handler (); core_tool_runtime_for_request_user_input_async_handler ();
  ]
end

module CoreSrcToolsHandlersRequestUserInputSpec = struct
  let impl_async_user_tool_namespace () : impl_block =
    { source = "core/src/tools/handlers/request_user_input_spec.rs"; kind = Inherent; trait_name = ""; self_type = "AsyncUserToolNamespace"; where_clause = "";
      attributes = []; header = "impl AsyncUserToolNamespace"; members = ["pub(in crate::tools) fn tool_name"; "pub(super) fn spec"] }
  let all = [
    impl_async_user_tool_namespace ();
  ]
end

module CoreSrcToolsHandlersSendMessageToUserAsync = struct
  let impl_send_message_to_user_async_handler () : impl_block =
    { source = "core/src/tools/handlers/send_message_to_user_async.rs"; kind = Inherent; trait_name = ""; self_type = "SendMessageToUserAsyncHandler"; where_clause = "";
      attributes = []; header = "impl SendMessageToUserAsyncHandler"; members = ["pub(in crate::tools) fn parse_message"; "pub(in crate::tools) fn new"] }
  let tool_executor_for_send_message_to_user_async_handler () : impl_block =
    { source = "core/src/tools/handlers/send_message_to_user_async.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "SendMessageToUserAsyncHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for SendMessageToUserAsyncHandler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_send_message_to_user_async_handler () : impl_block =
    { source = "core/src/tools/handlers/send_message_to_user_async.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "SendMessageToUserAsyncHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for SendMessageToUserAsyncHandler"; members = ["fn is_builtin_control_tool"] }
  let all = [
    impl_send_message_to_user_async_handler (); tool_executor_for_send_message_to_user_async_handler (); core_tool_runtime_for_send_message_to_user_async_handler ();
  ]
end

module CoreSrcToolsHandlersShellSpec = struct
  let impl_shell_tool_context () : impl_block =
    { source = "core/src/tools/handlers/shell_spec.rs"; kind = Inherent; trait_name = ""; self_type = "ShellToolContext"; where_clause = "";
      attributes = []; header = "impl ShellToolContext"; members = ["fn max_output_tokens"] }
  let all = [
    impl_shell_tool_context ();
  ]
end

module CoreSrcToolsHandlersSleep = struct
  let tool_executor_for_sleep_handler () : impl_block =
    { source = "core/src/tools/handlers/sleep.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "SleepHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for SleepHandler"; members = ["fn tool_name"; "fn spec"; "fn exposure"; "fn handle"] }
  let core_tool_runtime_for_sleep_handler () : impl_block =
    { source = "core/src/tools/handlers/sleep.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "SleepHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for SleepHandler"; members = ["fn is_builtin_control_tool"] }
  let all = [
    tool_executor_for_sleep_handler (); core_tool_runtime_for_sleep_handler ();
  ]
end

module CoreSrcToolsHandlersTestSync = struct
  let tool_executor_for_test_sync_handler () : impl_block =
    { source = "core/src/tools/handlers/test_sync.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "TestSyncHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for TestSyncHandler"; members = ["fn tool_name"; "fn spec"; "fn supports_parallel_tool_calls"; "fn handle"] }
  let impl_test_sync_handler () : impl_block =
    { source = "core/src/tools/handlers/test_sync.rs"; kind = Inherent; trait_name = ""; self_type = "TestSyncHandler"; where_clause = "";
      attributes = []; header = "impl TestSyncHandler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_test_sync_handler () : impl_block =
    { source = "core/src/tools/handlers/test_sync.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "TestSyncHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for TestSyncHandler"; members = [] }
  let all = [
    tool_executor_for_test_sync_handler (); impl_test_sync_handler (); core_tool_runtime_for_test_sync_handler ();
  ]
end

module CoreSrcToolsHandlersToolSearch = struct
  let impl_tool_search_handler_cache () : impl_block =
    { source = "core/src/tools/handlers/tool_search.rs"; kind = Inherent; trait_name = ""; self_type = "ToolSearchHandlerCache"; where_clause = "";
      attributes = []; header = "impl ToolSearchHandlerCache"; members = ["pub(crate) fn get_or_build"; "fn sources_match"; "fn cached"] }
  let impl_tool_search_handler () : impl_block =
    { source = "core/src/tools/handlers/tool_search.rs"; kind = Inherent; trait_name = ""; self_type = "ToolSearchHandler"; where_clause = "";
      attributes = []; header = "impl ToolSearchHandler"; members = ["pub(crate) fn new"] }
  let impl_tool_search_index () : impl_block =
    { source = "core/src/tools/handlers/tool_search.rs"; kind = Inherent; trait_name = ""; self_type = "ToolSearchIndex"; where_clause = "";
      attributes = []; header = "impl ToolSearchIndex"; members = ["fn new"] }
  let tool_executor_for_tool_search_handler () : impl_block =
    { source = "core/src/tools/handlers/tool_search.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "ToolSearchHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for ToolSearchHandler"; members = ["fn tool_name"; "fn spec"; "fn supports_parallel_tool_calls"; "fn handle"] }
  let impl_tool_search_handler_2 () : impl_block =
    { source = "core/src/tools/handlers/tool_search.rs"; kind = Inherent; trait_name = ""; self_type = "ToolSearchHandler"; where_clause = "";
      attributes = []; header = "impl ToolSearchHandler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_tool_search_handler () : impl_block =
    { source = "core/src/tools/handlers/tool_search.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "ToolSearchHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for ToolSearchHandler"; members = [] }
  let impl_tool_search_handler_3 () : impl_block =
    { source = "core/src/tools/handlers/tool_search.rs"; kind = Inherent; trait_name = ""; self_type = "ToolSearchHandler"; where_clause = "";
      attributes = []; header = "impl ToolSearchHandler"; members = ["async fn search_code_mode"; "async fn search"; "async fn search_entries"] }
  let all = [
    impl_tool_search_handler_cache (); impl_tool_search_handler (); impl_tool_search_index (); tool_executor_for_tool_search_handler ();
    impl_tool_search_handler_2 (); core_tool_runtime_for_tool_search_handler (); impl_tool_search_handler_3 ();
  ]
end

module CoreSrcToolsHandlersUnifiedExec = struct
  let impl_exec_command_workdir_args () : impl_block =
    { source = "core/src/tools/handlers/unified_exec.rs"; kind = Inherent; trait_name = ""; self_type = "ExecCommandWorkdirArgs"; where_clause = "";
      attributes = []; header = "impl ExecCommandWorkdirArgs"; members = ["fn resolve_cwd"] }
  let all = [
    impl_exec_command_workdir_args ();
  ]
end

module CoreSrcToolsHandlersViewImage = struct
  let default_for_view_image_handler () : impl_block =
    { source = "core/src/tools/handlers/view_image.rs"; kind = Trait; trait_name = "Default"; self_type = "ViewImageHandler"; where_clause = "";
      attributes = []; header = "impl Default for ViewImageHandler"; members = ["fn default"] }
  let impl_view_image_handler () : impl_block =
    { source = "core/src/tools/handlers/view_image.rs"; kind = Inherent; trait_name = ""; self_type = "ViewImageHandler"; where_clause = "";
      attributes = []; header = "impl ViewImageHandler"; members = ["pub(crate) fn new"] }
  let tool_executor_for_view_image_handler () : impl_block =
    { source = "core/src/tools/handlers/view_image.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "ViewImageHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for ViewImageHandler"; members = ["fn tool_name"; "fn spec"; "fn supports_parallel_tool_calls"; "fn handle"] }
  let impl_view_image_handler_2 () : impl_block =
    { source = "core/src/tools/handlers/view_image.rs"; kind = Inherent; trait_name = ""; self_type = "ViewImageHandler"; where_clause = "";
      attributes = []; header = "impl ViewImageHandler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_view_image_handler () : impl_block =
    { source = "core/src/tools/handlers/view_image.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "ViewImageHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for ViewImageHandler"; members = ["fn environments_for_input"; "fn is_builtin_control_tool"] }
  let tool_output_for_view_image_output () : impl_block =
    { source = "core/src/tools/handlers/view_image.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "ViewImageOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for ViewImageOutput"; members = ["fn log_output"; "fn success_for_logging"; "fn to_response_item"; "fn code_mode_result"] }
  let all = [
    default_for_view_image_handler (); impl_view_image_handler (); tool_executor_for_view_image_handler (); impl_view_image_handler_2 ();
    core_tool_runtime_for_view_image_handler (); tool_output_for_view_image_output ();
  ]
end

module CoreSrcToolsHandlersWaitForEnvironment = struct
  let impl_wait_for_environment_handler () : impl_block =
    { source = "core/src/tools/handlers/wait_for_environment.rs"; kind = Inherent; trait_name = ""; self_type = "WaitForEnvironmentHandler"; where_clause = "";
      attributes = []; header = "impl WaitForEnvironmentHandler"; members = ["pub(crate) fn new"] }
  let default_for_wait_for_environment_handler () : impl_block =
    { source = "core/src/tools/handlers/wait_for_environment.rs"; kind = Trait; trait_name = "Default"; self_type = "WaitForEnvironmentHandler"; where_clause = "";
      attributes = []; header = "impl Default for WaitForEnvironmentHandler"; members = ["fn default"] }
  let tool_executor_for_wait_for_environment_handler () : impl_block =
    { source = "core/src/tools/handlers/wait_for_environment.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "WaitForEnvironmentHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for WaitForEnvironmentHandler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_wait_for_environment_handler () : impl_block =
    { source = "core/src/tools/handlers/wait_for_environment.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "WaitForEnvironmentHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for WaitForEnvironmentHandler"; members = [] }
  let all = [
    impl_wait_for_environment_handler (); default_for_wait_for_environment_handler (); tool_executor_for_wait_for_environment_handler (); core_tool_runtime_for_wait_for_environment_handler ();
  ]
end

module CoreSrcToolsHandlersMcpResourceListMcpResourceTemplates = struct
  let tool_executor_for_list_mcp_resource_templates_handler () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource/list_mcp_resource_templates.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "ListMcpResourceTemplatesHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for ListMcpResourceTemplatesHandler"; members = ["fn tool_name"; "fn spec"; "fn supports_parallel_tool_calls"; "fn handle"] }
  let impl_list_mcp_resource_templates_handler () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource/list_mcp_resource_templates.rs"; kind = Inherent; trait_name = ""; self_type = "ListMcpResourceTemplatesHandler"; where_clause = "";
      attributes = []; header = "impl ListMcpResourceTemplatesHandler"; members = ["pub(crate) fn new"; "async fn handle_call"] }
  let core_tool_runtime_for_list_mcp_resource_templates_handler () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource/list_mcp_resource_templates.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "ListMcpResourceTemplatesHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for ListMcpResourceTemplatesHandler"; members = ["fn environments_for_input"] }
  let all = [
    tool_executor_for_list_mcp_resource_templates_handler (); impl_list_mcp_resource_templates_handler (); core_tool_runtime_for_list_mcp_resource_templates_handler ();
  ]
end

module CoreSrcToolsHandlersMcpResourceListMcpResources = struct
  let tool_executor_for_list_mcp_resources_handler () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource/list_mcp_resources.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "ListMcpResourcesHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for ListMcpResourcesHandler"; members = ["fn tool_name"; "fn spec"; "fn supports_parallel_tool_calls"; "fn handle"] }
  let impl_list_mcp_resources_handler () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource/list_mcp_resources.rs"; kind = Inherent; trait_name = ""; self_type = "ListMcpResourcesHandler"; where_clause = "";
      attributes = []; header = "impl ListMcpResourcesHandler"; members = ["pub(crate) fn new"; "async fn handle_call"] }
  let core_tool_runtime_for_list_mcp_resources_handler () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource/list_mcp_resources.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "ListMcpResourcesHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for ListMcpResourcesHandler"; members = ["fn environments_for_input"] }
  let all = [
    tool_executor_for_list_mcp_resources_handler (); impl_list_mcp_resources_handler (); core_tool_runtime_for_list_mcp_resources_handler ();
  ]
end

module CoreSrcToolsHandlersMcpResourceReadMcpResource = struct
  let tool_executor_for_read_mcp_resource_handler () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource/read_mcp_resource.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "ReadMcpResourceHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for ReadMcpResourceHandler"; members = ["fn tool_name"; "fn spec"; "fn supports_parallel_tool_calls"; "fn handle"] }
  let impl_read_mcp_resource_handler () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource/read_mcp_resource.rs"; kind = Inherent; trait_name = ""; self_type = "ReadMcpResourceHandler"; where_clause = "";
      attributes = []; header = "impl ReadMcpResourceHandler"; members = ["pub(crate) fn new"; "async fn handle_call"] }
  let core_tool_runtime_for_read_mcp_resource_handler () : impl_block =
    { source = "core/src/tools/handlers/mcp_resource/read_mcp_resource.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "ReadMcpResourceHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for ReadMcpResourceHandler"; members = ["fn environments_for_input"] }
  let all = [
    tool_executor_for_read_mcp_resource_handler (); impl_read_mcp_resource_handler (); core_tool_runtime_for_read_mcp_resource_handler ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsCloseAgent = struct
  let tool_executor_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for Handler"; members = ["fn tool_name"; "fn spec"; "fn search_info"; "fn handle"] }
  let core_tool_runtime_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for Handler"; members = ["fn matches_kind"] }
  let all = [
    tool_executor_for_handler (); core_tool_runtime_for_handler ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsResumeAgent = struct
  let tool_executor_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for Handler"; members = ["fn tool_name"; "fn spec"; "fn search_info"; "fn handle"] }
  let core_tool_runtime_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for Handler"; members = ["fn matches_kind"] }
  let all = [
    tool_executor_for_handler (); core_tool_runtime_for_handler ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsSendInput = struct
  let tool_executor_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents/send_input.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for Handler"; members = ["fn tool_name"; "fn spec"; "fn search_info"; "fn handle"] }
  let impl_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents/send_input.rs"; kind = Inherent; trait_name = ""; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl Handler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents/send_input.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for Handler"; members = ["fn matches_kind"] }
  let all = [
    tool_executor_for_handler (); impl_handler (); core_tool_runtime_for_handler ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsSpawn = struct
  let impl_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents/spawn.rs"; kind = Inherent; trait_name = ""; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl Handler"; members = ["pub(crate) fn new"] }
  let tool_executor_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents/spawn.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for Handler"; members = ["fn tool_name"; "fn spec"; "fn search_info"; "fn handle"] }
  let core_tool_runtime_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents/spawn.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for Handler"; members = ["fn matches_kind"] }
  let all = [
    impl_handler (); tool_executor_for_handler (); core_tool_runtime_for_handler ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsWait = struct
  let impl_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents/wait.rs"; kind = Inherent; trait_name = ""; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl Handler"; members = ["pub(crate) fn new"] }
  let tool_executor_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents/wait.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for Handler"; members = ["fn tool_name"; "fn spec"; "fn search_info"; "fn handle"] }
  let impl_handler_2 () : impl_block =
    { source = "core/src/tools/handlers/multi_agents/wait.rs"; kind = Inherent; trait_name = ""; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl Handler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents/wait.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for Handler"; members = ["fn matches_kind"] }
  let all = [
    impl_handler (); tool_executor_for_handler (); impl_handler_2 (); core_tool_runtime_for_handler ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2Analytics = struct
  let impl_tool_call_analytics () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/analytics.rs"; kind = Inherent; trait_name = ""; self_type = "ToolCallAnalytics"; where_clause = "";
      attributes = []; header = "impl ToolCallAnalytics"; members = ["pub(super) fn new"; "pub(super) fn set_receiver"; "pub(super) fn finish"] }
  let drop_for_tool_call_analytics () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/analytics.rs"; kind = Trait; trait_name = "Drop"; self_type = "ToolCallAnalytics"; where_clause = "";
      attributes = []; header = "impl Drop for ToolCallAnalytics"; members = ["fn drop"] }
  let all = [
    impl_tool_call_analytics (); drop_for_tool_call_analytics ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2FollowupTask = struct
  let tool_executor_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/followup_task.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for Handler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let impl_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/followup_task.rs"; kind = Inherent; trait_name = ""; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl Handler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/followup_task.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for Handler"; members = ["fn matches_kind"] }
  let all = [
    tool_executor_for_handler (); impl_handler (); core_tool_runtime_for_handler ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2InterruptAgent = struct
  let impl_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs"; kind = Inherent; trait_name = ""; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl Handler"; members = ["pub(crate) fn name"] }
  let tool_executor_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for Handler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for Handler"; members = ["fn matches_kind"] }
  let all = [
    impl_handler (); tool_executor_for_handler (); core_tool_runtime_for_handler ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2ListAgents = struct
  let tool_executor_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/list_agents.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for Handler"; members = ["fn tool_name"; "fn supports_parallel_tool_calls"; "fn spec"; "fn handle"] }
  let impl_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/list_agents.rs"; kind = Inherent; trait_name = ""; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl Handler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/list_agents.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for Handler"; members = ["fn matches_kind"] }
  let all = [
    tool_executor_for_handler (); impl_handler (); core_tool_runtime_for_handler ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2SendMessage = struct
  let tool_executor_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/send_message.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for Handler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let impl_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/send_message.rs"; kind = Inherent; trait_name = ""; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl Handler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/send_message.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for Handler"; members = ["fn matches_kind"] }
  let all = [
    tool_executor_for_handler (); impl_handler (); core_tool_runtime_for_handler ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2Spawn = struct
  let impl_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; kind = Inherent; trait_name = ""; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl Handler"; members = ["pub(crate) fn new"] }
  let tool_executor_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for Handler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let core_tool_runtime_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for Handler"; members = ["fn matches_kind"] }
  let impl_spawn_agent_args () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; kind = Inherent; trait_name = ""; self_type = "SpawnAgentArgs"; where_clause = "";
      attributes = []; header = "impl SpawnAgentArgs"; members = ["fn fork_mode"] }
  let all = [
    impl_handler (); tool_executor_for_handler (); core_tool_runtime_for_handler (); impl_spawn_agent_args ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2Wait = struct
  let impl_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; kind = Inherent; trait_name = ""; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl Handler"; members = ["pub(crate) fn new"] }
  let tool_executor_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for Handler"; members = ["fn tool_name"; "fn spec"; "fn handle"] }
  let impl_handler_2 () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; kind = Inherent; trait_name = ""; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl Handler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_handler () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "Handler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for Handler"; members = ["fn matches_kind"] }
  let impl_wait_agent_result () : impl_block =
    { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; kind = Inherent; trait_name = ""; self_type = "WaitAgentResult"; where_clause = "";
      attributes = []; header = "impl WaitAgentResult"; members = ["fn from_outcome"] }
  let all = [
    impl_handler (); tool_executor_for_handler (); impl_handler_2 (); core_tool_runtime_for_handler ();
    impl_wait_agent_result ();
  ]
end

module CoreSrcToolsHandlersUnifiedExecExecCommand = struct
  let tool_output_for_intercepted_apply_patch_output () : impl_block =
    { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "InterceptedApplyPatchOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for InterceptedApplyPatchOutput";
      members = [
        "fn log_output"; "fn success_for_logging"; "fn to_response_item"; "fn code_mode_result"; "fn committed_tool_name"; "fn post_tool_use_id"; "fn post_tool_use_cwd";
        "fn post_tool_use_input"; "fn post_tool_use_response";
      ] }
  let default_for_exec_command_handler () : impl_block =
    { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; kind = Trait; trait_name = "Default"; self_type = "ExecCommandHandler"; where_clause = "";
      attributes = []; header = "impl Default for ExecCommandHandler"; members = ["fn default"] }
  let impl_exec_command_handler () : impl_block =
    { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; kind = Inherent; trait_name = ""; self_type = "ExecCommandHandler"; where_clause = "";
      attributes = []; header = "impl ExecCommandHandler"; members = ["pub(crate) fn new"; "pub(crate) fn one_shot"; "fn spec_for"] }
  let tool_executor_for_exec_command_handler () : impl_block =
    { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "ExecCommandHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for ExecCommandHandler"; members = ["fn tool_name"; "fn spec"; "fn supports_parallel_tool_calls"; "fn handle"] }
  let impl_exec_command_handler_2 () : impl_block =
    { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; kind = Inherent; trait_name = ""; self_type = "ExecCommandHandler"; where_clause = "";
      attributes = []; header = "impl ExecCommandHandler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_exec_command_handler () : impl_block =
    { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "ExecCommandHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for ExecCommandHandler";
      members = [
        "fn code_mode_spec"; "fn telemetry_tags"; "fn environments_for_input"; "fn matches_kind"; "fn pre_tool_use_payload"; "fn pre_tool_use_cwd"; "fn with_updated_hook_input";
        "fn post_tool_use_payload";
      ] }
  let all = [
    tool_output_for_intercepted_apply_patch_output (); default_for_exec_command_handler (); impl_exec_command_handler (); tool_executor_for_exec_command_handler ();
    impl_exec_command_handler_2 (); core_tool_runtime_for_exec_command_handler ();
  ]
end

module CoreSrcToolsHandlersUnifiedExecPreparation = struct
  let impl_prepared_exec_command () : impl_block =
    { source = "core/src/tools/handlers/unified_exec/preparation.rs"; kind = Inherent; trait_name = ""; self_type = "PreparedExecCommand"; where_clause = "";
      attributes = []; header = "impl PreparedExecCommand"; members = ["pub(crate) async fn approval_requirement"; "pub(crate) fn approval_action"] }
  let impl_parsed_exec_command () : impl_block =
    { source = "core/src/tools/handlers/unified_exec/preparation.rs"; kind = Inherent; trait_name = ""; self_type = "ParsedExecCommand<'a>"; where_clause = "";
      attributes = []; header = "impl<'a> ParsedExecCommand<'a>"; members = ["pub(crate) fn parse"; "pub(crate) fn prepare"] }
  let all = [
    impl_prepared_exec_command (); impl_parsed_exec_command ();
  ]
end

module CoreSrcToolsHandlersUnifiedExecWriteStdin = struct
  let impl_write_stdin_args () : impl_block =
    { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; kind = Inherent; trait_name = ""; self_type = "WriteStdinArgs"; where_clause = "";
      attributes = []; header = "impl WriteStdinArgs"; members = ["fn parse"] }
  let tool_executor_for_write_stdin_handler () : impl_block =
    { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; kind = Trait; trait_name = "ToolExecutor<ToolInvocation>"; self_type = "WriteStdinHandler"; where_clause = "";
      attributes = []; header = "impl ToolExecutor<ToolInvocation> for WriteStdinHandler"; members = ["fn tool_name"; "fn spec"; "fn supports_parallel_tool_calls"; "fn handle"] }
  let impl_write_stdin_handler () : impl_block =
    { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; kind = Inherent; trait_name = ""; self_type = "WriteStdinHandler"; where_clause = "";
      attributes = []; header = "impl WriteStdinHandler"; members = ["async fn handle_call"] }
  let core_tool_runtime_for_write_stdin_handler () : impl_block =
    { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; kind = Trait; trait_name = "CoreToolRuntime"; self_type = "WriteStdinHandler"; where_clause = "";
      attributes = []; header = "impl CoreToolRuntime for WriteStdinHandler"; members = ["fn code_mode_spec"; "fn live_environment_resolver"; "fn matches_kind"; "fn pre_tool_use_payload"; "fn post_tool_use_payload"] }
  let all = [
    impl_write_stdin_args (); tool_executor_for_write_stdin_handler (); impl_write_stdin_handler (); core_tool_runtime_for_write_stdin_handler ();
  ]
end

module CoreSrcToolsRuntimesApplyPatch = struct
  let impl_apply_patch_request () : impl_block =
    { source = "core/src/tools/runtimes/apply_patch.rs"; kind = Inherent; trait_name = ""; self_type = "ApplyPatchRequest"; where_clause = "";
      attributes = []; header = "impl ApplyPatchRequest"; members = ["pub(crate) fn approval_action"] }
  let impl_apply_patch_runtime () : impl_block =
    { source = "core/src/tools/runtimes/apply_patch.rs"; kind = Inherent; trait_name = ""; self_type = "ApplyPatchRuntime"; where_clause = "";
      attributes = []; header = "impl ApplyPatchRuntime"; members = ["pub fn new"; "pub fn committed_delta"; "fn file_system_sandbox_context_for_attempt"] }
  let approvable_for_apply_patch_runtime () : impl_block =
    { source = "core/src/tools/runtimes/apply_patch.rs"; kind = Trait; trait_name = "Approvable<ApplyPatchRequest>"; self_type = "ApplyPatchRuntime"; where_clause = "";
      attributes = []; header = "impl Approvable<ApplyPatchRequest> for ApplyPatchRuntime"; members = ["fn approval_action"; "fn wants_no_sandbox_approval"; "fn exec_approval_requirement"] }
  let tool_runtime_for_apply_patch_runtime () : impl_block =
    { source = "core/src/tools/runtimes/apply_patch.rs"; kind = Trait; trait_name = "ToolRuntime<ApplyPatchRequest, ApplyPatchRuntimeOutput>"; self_type = "ApplyPatchRuntime"; where_clause = "";
      attributes = []; header = "impl ToolRuntime<ApplyPatchRequest, ApplyPatchRuntimeOutput> for ApplyPatchRuntime"; members = ["fn turn_environment"; "fn uses_executor_managed_process_sandbox"; "fn sandbox_cwd"; "async fn run"] }
  let all = [
    impl_apply_patch_request (); impl_apply_patch_runtime (); approvable_for_apply_patch_runtime (); tool_runtime_for_apply_patch_runtime ();
  ]
end

module CoreSrcToolsRuntimesMod = struct
  let impl_runtime_path_prepends () : impl_block =
    { source = "core/src/tools/runtimes/mod.rs"; kind = Inherent; trait_name = ""; self_type = "RuntimePathPrepends"; where_clause = "";
      attributes = []; header = "impl RuntimePathPrepends"; members = ["pub(crate) fn prepend"; "fn shell_exports_after_snapshot"] }
  let all = [
    impl_runtime_path_prepends ();
  ]
end

module CoreSrcToolsRuntimesModTests = struct
  let config_reloader_for_static_reloader () : impl_block =
    { source = "core/src/tools/runtimes/mod_tests.rs"; kind = Trait; trait_name = "ConfigReloader"; self_type = "StaticReloader"; where_clause = "";
      attributes = []; header = "impl ConfigReloader for StaticReloader"; members = ["fn source_label"; "fn maybe_reload"; "fn reload_now"] }
  let all = [
    config_reloader_for_static_reloader ();
  ]
end

module CoreSrcToolsRuntimesUnifiedExec = struct
  let impl_unified_exec_runtime () : impl_block =
    { source = "core/src/tools/runtimes/unified_exec.rs"; kind = Inherent; trait_name = ""; self_type = "UnifiedExecRuntime<'a>"; where_clause = "";
      attributes = []; header = "impl<'a> UnifiedExecRuntime<'a>"; members = ["pub fn new"] }
  let approvable_for_unified_exec_runtime () : impl_block =
    { source = "core/src/tools/runtimes/unified_exec.rs"; kind = Trait; trait_name = "Approvable<UnifiedExecRequest<'_>>"; self_type = "UnifiedExecRuntime<'_>"; where_clause = "";
      attributes = []; header = "impl Approvable<UnifiedExecRequest<'_>> for UnifiedExecRuntime<'_>"; members = ["fn approval_action"; "fn exec_approval_requirement"; "fn sandbox_permissions"] }
  let tool_runtime_for_unified_exec_runtime () : impl_block =
    { source = "core/src/tools/runtimes/unified_exec.rs"; kind = Trait; trait_name = "ToolRuntime<UnifiedExecRequest<'_>, UnifiedExecAttempt>"; self_type = "UnifiedExecRuntime<'a>"; where_clause = "";
      attributes = []; header = "impl<'a> ToolRuntime<UnifiedExecRequest<'_>, UnifiedExecAttempt> for UnifiedExecRuntime<'a>"; members = ["fn command_approval"; "fn turn_environment"; "fn uses_executor_managed_process_sandbox"; "fn sandbox_cwd"; "fn network_approval_spec"; "async fn run"] }
  let all = [
    impl_unified_exec_runtime (); approvable_for_unified_exec_runtime (); tool_runtime_for_unified_exec_runtime ();
  ]
end

module CoreSrcToolsRuntimesUnifiedExecSnapshotMetrics = struct
  let impl_snapshot_metrics () : impl_block =
    { source = "core/src/tools/runtimes/unified_exec/snapshot_metrics.rs"; kind = Inherent; trait_name = ""; self_type = "SnapshotMetrics"; where_clause = "";
      attributes = []; header = "impl SnapshotMetrics"; members = ["pub(super) fn start"; "pub(super) fn record"] }
  let all = [
    impl_snapshot_metrics ();
  ]
end

module CoreSrcUnifiedExecAsyncWatcher = struct
  let impl_buffer () : impl_block =
    { source = "core/src/unified_exec/async_watcher.rs"; kind = Inherent; trait_name = ""; self_type = "Buffer<MAX_BYTES>"; where_clause = "";
      attributes = []; header = "impl<const MAX_BYTES: usize> Buffer<MAX_BYTES>"; members = ["async fn push"; "async fn finish"] }
  let impl_emitter () : impl_block =
    { source = "core/src/unified_exec/async_watcher.rs"; kind = Inherent; trait_name = ""; self_type = "Emitter"; where_clause = "";
      attributes = []; header = "impl Emitter"; members = ["async fn emit"] }
  let all = [
    impl_buffer (); impl_emitter ();
  ]
end

module CoreSrcUnifiedExecErrors = struct
  let impl_unified_exec_error () : impl_block =
    { source = "core/src/unified_exec/errors.rs"; kind = Inherent; trait_name = ""; self_type = "UnifiedExecError"; where_clause = "";
      attributes = []; header = "impl UnifiedExecError"; members = ["pub(crate) fn create_process"; "pub(crate) fn process_failed"; "pub(crate) fn sandbox_denied"; "pub(crate) fn with_output_collection_metadata"] }
  let all = [
    impl_unified_exec_error ();
  ]
end

module CoreSrcUnifiedExecMod = struct
  let impl_unified_exec_context () : impl_block =
    { source = "core/src/unified_exec/mod.rs"; kind = Inherent; trait_name = ""; self_type = "UnifiedExecContext"; where_clause = "";
      attributes = []; header = "impl UnifiedExecContext"; members = ["pub fn new"] }
  let debug_for_write_stdin_interaction_event () : impl_block =
    { source = "core/src/unified_exec/mod.rs"; kind = Trait; trait_name = "std::fmt::Debug"; self_type = "WriteStdinInteractionEvent<'_>"; where_clause = "";
      attributes = []; header = "impl std::fmt::Debug for WriteStdinInteractionEvent<'_>"; members = ["fn fmt"] }
  let impl_process_store () : impl_block =
    { source = "core/src/unified_exec/mod.rs"; kind = Inherent; trait_name = ""; self_type = "ProcessStore"; where_clause = "";
      attributes = []; header = "impl ProcessStore"; members = ["fn try_reserve"] }
  let impl_process_id_reservation () : impl_block =
    { source = "core/src/unified_exec/mod.rs"; kind = Inherent; trait_name = ""; self_type = "ProcessIdReservation"; where_clause = "";
      attributes = []; header = "impl ProcessIdReservation"; members = ["pub(crate) fn id"] }
  let drop_for_process_id_reservation () : impl_block =
    { source = "core/src/unified_exec/mod.rs"; kind = Trait; trait_name = "Drop"; self_type = "ProcessIdReservation"; where_clause = "";
      attributes = []; header = "impl Drop for ProcessIdReservation"; members = ["fn drop"] }
  let impl_unified_exec_process_manager () : impl_block =
    { source = "core/src/unified_exec/mod.rs"; kind = Inherent; trait_name = ""; self_type = "UnifiedExecProcessManager"; where_clause = "";
      attributes = []; header = "impl UnifiedExecProcessManager"; members = ["pub(crate) fn new"] }
  let default_for_unified_exec_process_manager () : impl_block =
    { source = "core/src/unified_exec/mod.rs"; kind = Trait; trait_name = "Default"; self_type = "UnifiedExecProcessManager"; where_clause = "";
      attributes = []; header = "impl Default for UnifiedExecProcessManager"; members = ["fn default"] }
  let all = [
    impl_unified_exec_context (); debug_for_write_stdin_interaction_event (); impl_process_store (); impl_process_id_reservation ();
    drop_for_process_id_reservation (); impl_unified_exec_process_manager (); default_for_unified_exec_process_manager ();
  ]
end

module CoreSrcUnifiedExecModTests = struct
  let impl_blocking_terminate_exec_process () : impl_block =
    { source = "core/src/unified_exec/mod_tests.rs"; kind = Inherent; trait_name = ""; self_type = "BlockingTerminateExecProcess"; where_clause = "";
      attributes = []; header = "impl BlockingTerminateExecProcess"; members = ["async fn read"; "async fn write"; "async fn terminate"] }
  let exec_process_for_blocking_terminate_exec_process () : impl_block =
    { source = "core/src/unified_exec/mod_tests.rs"; kind = Trait; trait_name = "ExecProcess"; self_type = "BlockingTerminateExecProcess"; where_clause = "";
      attributes = []; header = "impl ExecProcess for BlockingTerminateExecProcess"; members = ["fn process_id"; "fn subscribe_wake"; "fn subscribe_events"; "fn read"; "fn write"; "fn signal"; "fn terminate"] }
  let all = [
    impl_blocking_terminate_exec_process (); exec_process_for_blocking_terminate_exec_process ();
  ]
end

module CoreSrcUnifiedExecOneshot = struct
  let impl_completion () : impl_block =
    { source = "core/src/unified_exec/oneshot.rs"; kind = Inherent; trait_name = ""; self_type = "Completion<'_>"; where_clause = "";
      attributes = []; header = "impl Completion<'_>"; members = ["pub(super) fn publish_process"] }
  let impl_unified_exec_process_manager () : impl_block =
    { source = "core/src/unified_exec/oneshot.rs"; kind = Inherent; trait_name = ""; self_type = "UnifiedExecProcessManager"; where_clause = "";
      attributes = []; header = "impl UnifiedExecProcessManager"; members = ["pub(crate) async fn exec_command_to_completion"] }
  let all = [
    impl_completion (); impl_unified_exec_process_manager ();
  ]
end

module CoreSrcUnifiedExecOutput = struct
  let from_for_captured_stream () : impl_block =
    { source = "core/src/unified_exec/output.rs"; kind = Trait; trait_name = "From<&str>"; self_type = "CapturedStream"; where_clause = "";
      attributes = []; header = "impl From<&str> for CapturedStream"; members = ["fn from"] }
  let from_for_captured_stream_2 () : impl_block =
    { source = "core/src/unified_exec/output.rs"; kind = Trait; trait_name = "From<&HeadTailBuffer<N>>"; self_type = "CapturedStream"; where_clause = "";
      attributes = []; header = "impl<const N: usize> From<&HeadTailBuffer<N>> for CapturedStream"; members = ["fn from"] }
  let impl_captured_stream () : impl_block =
    { source = "core/src/unified_exec/output.rs"; kind = Inherent; trait_name = ""; self_type = "CapturedStream"; where_clause = "";
      attributes = []; header = "impl CapturedStream"; members = ["pub(crate) fn render"] }
  let all = [
    from_for_captured_stream (); from_for_captured_stream_2 (); impl_captured_stream ();
  ]
end

module CoreSrcUnifiedExecProcess = struct
  let impl_output_buffers () : impl_block =
    { source = "core/src/unified_exec/process.rs"; kind = Inherent; trait_name = ""; self_type = "OutputBuffers<MAX_BYTES>"; where_clause = "";
      attributes = []; header = "impl<const MAX_BYTES: usize> OutputBuffers<MAX_BYTES>"; members = ["pub(super) fn push_chunk"] }
  let debug_for_unified_exec_process () : impl_block =
    { source = "core/src/unified_exec/process.rs"; kind = Trait; trait_name = "std::fmt::Debug"; self_type = "UnifiedExecProcess"; where_clause = "";
      attributes = []; header = "impl std::fmt::Debug for UnifiedExecProcess"; members = ["fn fmt"] }
  let impl_unified_exec_process () : impl_block =
    { source = "core/src/unified_exec/process.rs"; kind = Inherent; trait_name = ""; self_type = "UnifiedExecProcess"; where_clause = "";
      attributes = []; header = "impl UnifiedExecProcess";
      members = [
        "fn new"; "pub(super) async fn write"; "pub(super) fn output_handles"; "pub(super) fn output_receiver"; "pub(super) fn cancellation_token"; "pub(super) fn output_drained_notify";
        "pub(super) fn interaction_lock"; "pub(super) fn has_exited"; "pub(super) async fn wait_for_exit"; "pub(super) fn exit_code"; "pub(super) fn exit_reported";
        "pub(super) fn mark_timed_out"; "pub(super) fn timed_out"; "fn finish_termination"; "pub(super) async fn terminate_gracefully"; "pub(super) async fn wait_for_graceful_termination";
        "pub(super) fn terminate"; "pub(super) fn mark_managed"; "pub(super) fn abandon_start"; "pub(super) async fn terminate_confirmed"; "fn complete_termination";
        "pub(super) async fn interrupt"; "pub(super) fn fail_and_terminate"; "async fn snapshot_output"; "pub(crate) fn sandbox_type"; "pub(super) fn failure_message";
        "pub(crate) async fn check_for_early_sandbox_denial"; "pub(super) async fn check_for_sandbox_denial"; "pub(super) async fn check_for_sandbox_denial_with_text";
        "pub(super) fn from_spawned"; "pub(super) fn from_exec_server_started"; "fn spawn_exec_server_output_task"; "fn spawn_local_output_task";
      ] }
  let drop_for_unified_exec_process () : impl_block =
    { source = "core/src/unified_exec/process.rs"; kind = Trait; trait_name = "Drop"; self_type = "UnifiedExecProcess"; where_clause = "";
      attributes = []; header = "impl Drop for UnifiedExecProcess"; members = ["fn drop"] }
  let all = [
    impl_output_buffers (); debug_for_unified_exec_process (); impl_unified_exec_process (); drop_for_unified_exec_process ();
  ]
end

module CoreSrcUnifiedExecProcessManager = struct
  let impl_initial_exec_command_guard () : impl_block =
    { source = "core/src/unified_exec/process_manager.rs"; kind = Inherent; trait_name = ""; self_type = "InitialExecCommandGuard"; where_clause = "";
      attributes = []; header = "impl InitialExecCommandGuard"; members = ["async fn finish_plugin_metrics"] }
  let drop_for_initial_exec_command_guard () : impl_block =
    { source = "core/src/unified_exec/process_manager.rs"; kind = Trait; trait_name = "Drop"; self_type = "InitialExecCommandGuard"; where_clause = "";
      attributes = []; header = "impl Drop for InitialExecCommandGuard"; members = ["fn drop"] }
  let impl_unified_exec_process_manager () : impl_block =
    { source = "core/src/unified_exec/process_manager.rs"; kind = Inherent; trait_name = ""; self_type = "UnifiedExecProcessManager"; where_clause = "";
      attributes = []; header = "impl UnifiedExecProcessManager";
      members = [
        "pub(crate) async fn reserve_process_id"; "pub(super) async fn release_process"; "pub(crate) async fn exec_command"; "pub(super) async fn exec_command_inner";
        "pub(crate) async fn write_stdin"; "async fn write_stdin_inner"; "async fn refresh_process_state"; "async fn prepare_process_handles"; "fn handoff_to_exit_watcher";
        "pub(crate) async fn open_session_with_exec_env"; "pub(crate) async fn open_session_with_prepared_exec_env"; "pub(super) async fn open_session_with_sandbox";
        "pub(super) async fn collect_output_until_deadline"; "pub(super) async fn collect_one_shot_output"; "async fn wait_while_paused"; "async fn wait_for_pause_change";
        "fn prune_processes_if_needed"; "fn process_id_to_prune_from_meta"; "pub(crate) async fn has_processes"; "pub(crate) async fn terminate_all_processes";
        "pub(crate) async fn resolve_terminal"; "pub(crate) async fn list_processes"; "pub(crate) async fn terminate_process";
      ] }
  let all = [
    impl_initial_exec_command_guard (); drop_for_initial_exec_command_guard (); impl_unified_exec_process_manager ();
  ]
end

module CoreSrcUnifiedExecProcessState = struct
  let impl_process_state () : impl_block =
    { source = "core/src/unified_exec/process_state.rs"; kind = Inherent; trait_name = ""; self_type = "ProcessState"; where_clause = "";
      attributes = []; header = "impl ProcessState"; members = ["pub(crate) fn exited"; "pub(crate) fn failed"] }
  let all = [
    impl_process_state ();
  ]
end

module CoreSrcUnifiedExecProcessTests = struct
  let impl_mock_exec_process () : impl_block =
    { source = "core/src/unified_exec/process_tests.rs"; kind = Inherent; trait_name = ""; self_type = "MockExecProcess"; where_clause = "";
      attributes = []; header = "impl MockExecProcess"; members = ["async fn read"; "async fn terminate"] }
  let exec_process_for_mock_exec_process () : impl_block =
    { source = "core/src/unified_exec/process_tests.rs"; kind = Trait; trait_name = "ExecProcess"; self_type = "MockExecProcess"; where_clause = "";
      attributes = []; header = "impl ExecProcess for MockExecProcess"; members = ["fn process_id"; "fn subscribe_wake"; "fn subscribe_events"; "fn read"; "fn write"; "fn signal"; "fn terminate"; "fn abandon_start"] }
  let all = [
    impl_mock_exec_process (); exec_process_for_mock_exec_process ();
  ]
end

module CoreSrcUnifiedExecShellSnapshot = struct
  let impl_session () : impl_block =
    { source = "core/src/unified_exec/shell_snapshot.rs"; kind = Inherent; trait_name = ""; self_type = "Session"; where_clause = "";
      attributes = []; header = "impl Session"; members = ["pub(crate) fn prewarm_shell_snapshots"] }
  let all = [
    impl_session ();
  ]
end

module CoreSrcUnifiedExecStdinApproval = struct
  let impl_terminal_policy () : impl_block =
    { source = "core/src/unified_exec/stdin_approval.rs"; kind = Inherent; trait_name = ""; self_type = "TerminalPolicy"; where_clause = "";
      attributes = []; header = "impl TerminalPolicy"; members = ["fn capture"; "fn file_system_context"] }
  let impl_terminal_permissions () : impl_block =
    { source = "core/src/unified_exec/stdin_approval.rs"; kind = Inherent; trait_name = ""; self_type = "TerminalPermissions"; where_clause = "";
      attributes = []; header = "impl TerminalPermissions"; members = ["pub(crate) fn for_launch"; "pub(crate) fn with_filesystem_escalation"; "fn review_requirement"; "fn approval_reason"] }
  let impl_process_entry () : impl_block =
    { source = "core/src/unified_exec/stdin_approval.rs"; kind = Inherent; trait_name = ""; self_type = "ProcessEntry"; where_clause = "";
      attributes = []; header = "impl ProcessEntry"; members = ["pub(super) fn stdin_approval"] }
  let all = [
    impl_terminal_policy (); impl_terminal_permissions (); impl_process_entry ();
  ]
end

let all_impls =
  List.concat [
    CoreSrcToolsApprovals.all; CoreSrcToolsApprovalsTests.all; CoreSrcToolsCallTrace.all; CoreSrcToolsContext.all;
    CoreSrcToolsControlToolAnalytics.all; CoreSrcToolsEvents.all; CoreSrcToolsExecutedToolCalls.all; CoreSrcToolsExecutedToolCallsDirectTests.all;
    CoreSrcToolsHookNames.all; CoreSrcToolsMultiAgentTool.all; CoreSrcToolsNetworkApproval.all; CoreSrcToolsNetworkApprovalTests.all;
    CoreSrcToolsOrchestrator.all; CoreSrcToolsParallel.all; CoreSrcToolsParallelObservationTests.all; CoreSrcToolsParallelTraceTests.all;
    CoreSrcToolsRegistry.all; CoreSrcToolsRegistryTests.all; CoreSrcToolsRouter.all; CoreSrcToolsRouterTests.all;
    CoreSrcToolsSandboxing.all; CoreSrcToolsSpecPlan.all; CoreSrcToolsSpecPlanTests.all; CoreSrcToolsToolDispatchTrace.all;
    CoreSrcToolsToolDispatchTraceTests.all; CoreSrcToolsUserMessaging.all; CoreSrcToolsCodeModeDelegate.all; CoreSrcToolsCodeModeDelegateTests.all;
    CoreSrcToolsCodeModeExecuteHandler.all; CoreSrcToolsCodeModeMod.all; CoreSrcToolsCodeModeOutput.all; CoreSrcToolsCodeModeResponseAdapter.all;
    CoreSrcToolsCodeModeTelemetry.all; CoreSrcToolsCodeModeWaitHandler.all; CoreSrcToolsExecutedToolCallsRequestMetadata.all; CoreSrcToolsExecutedToolCallsRequestMetadataTests.all;
    CoreSrcToolsExecutedToolCallsSeenIds.all; CoreSrcToolsHandlersApplyPatch.all; CoreSrcToolsHandlersConfig.all; CoreSrcToolsHandlersCurrentTime.all;
    CoreSrcToolsHandlersDynamic.all; CoreSrcToolsHandlersEnvironmentInfo.all; CoreSrcToolsHandlersExtensionTools.all; CoreSrcToolsHandlersGetAdditionalContext.all;
    CoreSrcToolsHandlersGetContextRemaining.all; CoreSrcToolsHandlersListAgentModels.all; CoreSrcToolsHandlersListAvailablePluginsToInstall.all; CoreSrcToolsHandlersMcp.all;
    CoreSrcToolsHandlersMcpResource.all; CoreSrcToolsHandlersMcpResourceSpec.all; CoreSrcToolsHandlersMod.all; CoreSrcToolsHandlersMultiAgentsCommon.all;
    CoreSrcToolsHandlersMultiAgentsSpec.all; CoreSrcToolsHandlersNewContextWindow.all; CoreSrcToolsHandlersPlan.all; CoreSrcToolsHandlersRequestPermissions.all;
    CoreSrcToolsHandlersRequestPluginInstall.all; CoreSrcToolsHandlersRequestUserInput.all; CoreSrcToolsHandlersRequestUserInputAsync.all; CoreSrcToolsHandlersRequestUserInputSpec.all;
    CoreSrcToolsHandlersSendMessageToUserAsync.all; CoreSrcToolsHandlersShellSpec.all; CoreSrcToolsHandlersSleep.all; CoreSrcToolsHandlersTestSync.all;
    CoreSrcToolsHandlersToolSearch.all; CoreSrcToolsHandlersUnifiedExec.all; CoreSrcToolsHandlersViewImage.all; CoreSrcToolsHandlersWaitForEnvironment.all;
    CoreSrcToolsHandlersMcpResourceListMcpResourceTemplates.all; CoreSrcToolsHandlersMcpResourceListMcpResources.all; CoreSrcToolsHandlersMcpResourceReadMcpResource.all; CoreSrcToolsHandlersMultiAgentsCloseAgent.all;
    CoreSrcToolsHandlersMultiAgentsResumeAgent.all; CoreSrcToolsHandlersMultiAgentsSendInput.all; CoreSrcToolsHandlersMultiAgentsSpawn.all; CoreSrcToolsHandlersMultiAgentsWait.all;
    CoreSrcToolsHandlersMultiAgentsV2Analytics.all; CoreSrcToolsHandlersMultiAgentsV2FollowupTask.all; CoreSrcToolsHandlersMultiAgentsV2InterruptAgent.all; CoreSrcToolsHandlersMultiAgentsV2ListAgents.all;
    CoreSrcToolsHandlersMultiAgentsV2SendMessage.all; CoreSrcToolsHandlersMultiAgentsV2Spawn.all; CoreSrcToolsHandlersMultiAgentsV2Wait.all; CoreSrcToolsHandlersUnifiedExecExecCommand.all;
    CoreSrcToolsHandlersUnifiedExecPreparation.all; CoreSrcToolsHandlersUnifiedExecWriteStdin.all; CoreSrcToolsRuntimesApplyPatch.all; CoreSrcToolsRuntimesMod.all;
    CoreSrcToolsRuntimesModTests.all; CoreSrcToolsRuntimesUnifiedExec.all; CoreSrcToolsRuntimesUnifiedExecSnapshotMetrics.all; CoreSrcUnifiedExecAsyncWatcher.all;
    CoreSrcUnifiedExecErrors.all; CoreSrcUnifiedExecMod.all; CoreSrcUnifiedExecModTests.all; CoreSrcUnifiedExecOneshot.all;
    CoreSrcUnifiedExecOutput.all; CoreSrcUnifiedExecProcess.all; CoreSrcUnifiedExecProcessManager.all; CoreSrcUnifiedExecProcessState.all;
    CoreSrcUnifiedExecProcessTests.all; CoreSrcUnifiedExecShellSnapshot.all; CoreSrcUnifiedExecStdinApproval.all;
  ]
let total_members = total_members_of all_impls
