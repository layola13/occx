(* Completeness round 36 (2026-12-25), protocol line: manual
   impl registry (app-server-protocol).  Method: upstream codex 52baeae,
   owned crates protocol / history / rollout / state /
   app-server-protocol / prompts + the named utils subcrates;
   non-test .rs (not tests/, *_tests.rs, tests.rs; #[cfg(test)]
   items stripped, line numbers preserved; comments and string
   literals masked).  Every manual impl block is one entry:
   crate, file (under the crate), line, normalized header text
   (the text between [impl] and the opening brace, whitespace
   collapsed), kind (inherent/trait), trait head (last path
   segment, generics stripped; empty for inherent), self type
   text, and the depth-1 method names in declaration order.
   Macro templates appear once with their $ names (3 in
   app-server-protocol); macro expansions are registered in
   codex_manual_impl_census.ml, not expanded here.  Impl
   semantics live in codex_manual_impl_surface.ml; counts in
   codex_manual_impl_census.ml.  ococ overlap registered only;
   nothing reused. *)

(* crate, file, line, header, kind, trait head, self type,
   method names. *)
type manual_impl_entry =
  string * string * int * string * string * string * string
  * string list

let entries : manual_impl_entry list =
  [
    ("app-server-protocol", "src/experimental_api.rs", 34, "<T: ExperimentalApi> ExperimentalApi for Option<T>", "trait", "ExperimentalApi", "Option<T>", ["experimental_reason"]);
    ("app-server-protocol", "src/experimental_api.rs", 40, "<T: ExperimentalApi> ExperimentalApi for Vec<T>", "trait", "ExperimentalApi", "Vec<T>", ["experimental_reason"]);
    ("app-server-protocol", "src/experimental_api.rs", 46, "<K, V: ExperimentalApi, S> ExperimentalApi for HashMap<K, V, S>", "trait", "ExperimentalApi", "HashMap<K, V, S>", ["experimental_reason"]);
    ("app-server-protocol", "src/experimental_api.rs", 52, "<K: Ord, V: ExperimentalApi> ExperimentalApi for BTreeMap<K, V>", "trait", "ExperimentalApi", "BTreeMap<K, V>", ["experimental_reason"]);
    ("app-server-protocol", "src/export.rs", 94, "GeneratedSchema", "inherent", "", "GeneratedSchema", ["namespace"; "logical_name"; "value"]);
    ("app-server-protocol", "src/export.rs", 118, "Default for GenerateTsOptions", "trait", "Default", "GenerateTsOptions", ["default"]);
    ("app-server-protocol", "src/export.rs", 1034, "Depth", "inherent", "", "Depth", ["is_top_level"]);
    ("app-server-protocol", "src/precomputed_exports.rs", 28, "Default for GenerateTsOptions", "trait", "Default", "GenerateTsOptions", ["default"]);
    ("app-server-protocol", "src/protocol/common.rs", 67, "AuthMode", "inherent", "", "AuthMode", ["has_chatgpt_account"; "uses_codex_backend"]);
    ("app-server-protocol", "src/protocol/common.rs", 258, "ClientRequest", "inherent", "", "ClientRequest", ["id"; "serialization_scope"]);
    ("app-server-protocol", "src/protocol/common.rs", 285, "TryFrom<JSONRPCRequest> for ClientRequest", "trait", "TryFrom", "ClientRequest", ["try_from"]);
    ("app-server-protocol", "src/protocol/common.rs", 321, "ClientResponse", "inherent", "", "ClientResponse", ["id"; "method"; "into_jsonrpc_parts"]);
    ("app-server-protocol", "src/protocol/common.rs", 357, "ClientResponsePayload", "inherent", "", "ClientResponsePayload", ["into_client_response"; "into_jsonrpc_parts"; "to_jsonrpc_parts"]);
    ("app-server-protocol", "src/protocol/common.rs", 391, "From<v1::InterruptConversationResponse> for ClientResponsePayload", "trait", "From", "ClientResponsePayload", ["from"]);
    ("app-server-protocol", "src/protocol/common.rs", 405, "crate::experimental_api::ExperimentalApi for ClientRequest", "trait", "ExperimentalApi", "ClientRequest", ["experimental_reason"]);
    ("app-server-protocol", "src/protocol/common.rs", 502, "From<$response> for ClientResponsePayload", "trait", "From", "ClientResponsePayload", ["from"]);
    ("app-server-protocol", "src/protocol/common.rs", 1785, "ServerRequest", "inherent", "", "ServerRequest", ["id"; "response_from_result"]);
    ("app-server-protocol", "src/protocol/common.rs", 1825, "ServerResponse", "inherent", "", "ServerResponse", ["id"; "method"]);
    ("app-server-protocol", "src/protocol/common.rs", 1851, "ServerRequestPayload", "inherent", "", "ServerRequestPayload", ["request_with_id"]);
    ("app-server-protocol", "src/protocol/common.rs", 1958, "ServerNotification", "inherent", "", "ServerNotification", ["to_params"]);
    ("app-server-protocol", "src/protocol/common.rs", 1966, "TryFrom<JSONRPCNotification> for ServerNotification", "trait", "TryFrom", "ServerNotification", ["try_from"]);
    ("app-server-protocol", "src/protocol/common.rs", 2014, "TryFrom<JSONRPCRequest> for ServerRequest", "trait", "TryFrom", "ServerRequest", ["try_from"]);
    ("app-server-protocol", "src/protocol/item_builders.rs", 59, "CommandExecutionPresentation", "inherent", "", "CommandExecutionPresentation", ["from_raw"]);
    ("app-server-protocol", "src/protocol/item_builders.rs", 382, "FileUpdateChange", "inherent", "", "FileUpdateChange", ["move_path"; "move_path_uri"; "display_paths"]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 45, "LiveThreadProjection", "inherent", "", "LiveThreadProjection", ["all_items"; "in_progress_items_only"; "set_completed_agent_message_retention"; "reset"; "observe"; "start_turn"; "current_turn_id"; "current_turn_snapshot"; "evicted_agent_message_ids"; "in_progress_items"; "in_progress_started_at_ms"; "has_in_progress_item"; "release_saved_mcp_results"; "upsert_item"; "update_item"]);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 311, "LiveTurn", "inherent", "", "LiveTurn", ["new"; "item"; "item_mut"; "upsert_item"]);
    ("app-server-protocol", "src/protocol/mappers.rs", 3, "From<v1::ExecOneOffCommandParams> for v2::CommandExecParams", "trait", "From", "v2::CommandExecParams", ["from"]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 90, "ItemTimes", "inherent", "", "ItemTimes", ["legacy_start"; "legacy_completion"]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 154, "ThreadHistoryChangeSet", "inherent", "", "ThreadHistoryChangeSet", ["is_empty"]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 162, "From<ThreadHistoryTurnMetadata> for Turn", "trait", "From", "Turn", ["from"]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 180, "ThreadHistoryTurnMetadata", "inherent", "", "ThreadHistoryTurnMetadata", ["from_pending_turn"]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 208, "ThreadHistoryChangeAccumulator", "inherent", "", "ThreadHistoryChangeAccumulator", ["push"; "finish"; "push_item_change"; "push_turn_change"; "push_removed_turn_id"]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 288, "Default for ThreadHistoryBuilder", "trait", "Default", "ThreadHistoryBuilder", ["default"]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 294, "ThreadHistoryBuilder", "inherent", "", "ThreadHistoryBuilder", ["new"; "reset"; "finish"; "active_turn_metadata_snapshot"; "active_turn_id"; "turn_snapshot"; "active_turn_position"; "active_turn_id_if_explicit"; "active_turn_start_index"; "handle_event"; "handle_rollout_item"; "handle_event_with_changes"; "handle_rollout_item_with_changes"; "handle_rollout_items_with_changes"; "collect_changes"; "handle_response_item"; "handle_user_message"; "handle_agent_message"; "handle_agent_reasoning"; "handle_agent_reasoning_raw_content"; "handle_item_started"; "handle_item_completed"; "record_item_times"; "handle_materialized_item_lifecycle"; "handle_web_search_begin"; "handle_web_search_end"; "handle_exec_command_begin"; "handle_exec_command_end"; "handle_guardian_assessment"; "handle_apply_patch_approval_request"; "handle_patch_apply_begin"; "handle_patch_apply_end"; "handle_dynamic_tool_call_request"; "handle_dynamic_tool_call_response"; "handle_mcp_tool_call_begin"; "handle_mcp_tool_call_end"; "handle_view_image_tool_call"; "handle_image_generation_begin"; "handle_image_generation_end"; "handle_collab_agent_spawn_begin"; "handle_collab_agent_spawn_end"; "handle_collab_agent_interaction_begin"; "handle_collab_agent_interaction_end"; "handle_sub_agent_activity"; "handle_collab_waiting_begin"; "handle_collab_waiting_end"; "handle_collab_close_begin"; "handle_collab_close_end"; "handle_collab_resume_begin"; "handle_collab_resume_end"; "handle_context_compacted"; "handle_entered_review_mode"; "handle_exited_review_mode"; "upsert_review_mode_item"; "handle_error"; "handle_turn_aborted"; "handle_turn_started"; "handle_turn_complete"; "handle_compacted"; "handle_thread_rollback"; "finish_current_turn"; "new_turn"; "ensure_turn"; "push_item_in_current_turn"; "turn_mut"; "upsert_item_in_turn_id"; "upsert_item_in_current_turn"; "upsert_item"; "is_tracking_changes"; "record_changed_item"; "record_changed_pending_turn"; "record_changed_turn"; "record_removed_turn_ids"; "next_item_id"; "build_user_inputs"]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1829, "TurnItemIndex", "inherent", "", "TurnItemIndex", ["push"; "position"; "lookup"; "remove"; "upsert"]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1918, "PendingTurn", "inherent", "", "PendingTurn", ["record_item_times"; "opened_explicitly"; "with_status"; "with_started_at"]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1945, "From<PendingTurn> for Turn", "trait", "From", "Turn", ["from"]);
    ("app-server-protocol", "src/protocol/thread_history.rs", 1962, "From<&PendingTurn> for Turn", "trait", "From", "Turn", ["from"]);
    ("app-server-protocol", "src/protocol/turn_items_view.rs", 8, "TurnItemsView", "inherent", "", "TurnItemsView", ["project_items"; "is_delivered_prompt"]);
    ("app-server-protocol", "src/protocol/v2/account.rs", 55, "From<ProviderAccount> for Account", "trait", "From", "Account", ["from"]);
    ("app-server-protocol", "src/protocol/v2/account.rs", 359, "fmt::Debug for ChatgptAuthTokensRefreshResponse", "trait", "Debug", "ChatgptAuthTokensRefreshResponse", ["fmt"]);
    ("app-server-protocol", "src/protocol/v2/account.rs", 756, "std::fmt::Debug for GatewayOAuthChangedNotification", "trait", "Debug", "GatewayOAuthChangedNotification", ["fmt"]);
    ("app-server-protocol", "src/protocol/v2/account.rs", 797, "std::fmt::Debug for StartupGatewayOAuthChangedNotification", "trait", "Debug", "StartupGatewayOAuthChangedNotification", ["fmt"]);
    ("app-server-protocol", "src/protocol/v2/account.rs", 858, "std::fmt::Debug for GatewayOAuthPrompt", "trait", "Debug", "GatewayOAuthPrompt", ["fmt"]);
    ("app-server-protocol", "src/protocol/v2/account.rs", 901, "From<CoreRateLimitSnapshot> for RateLimitSnapshot", "trait", "From", "RateLimitSnapshot", ["from"]);
    ("app-server-protocol", "src/protocol/v2/account.rs", 931, "From<CoreRateLimitReachedType> for RateLimitReachedType", "trait", "From", "RateLimitReachedType", ["from"]);
    ("app-server-protocol", "src/protocol/v2/account.rs", 951, "From<RateLimitReachedType> for CoreRateLimitReachedType", "trait", "From", "CoreRateLimitReachedType", ["from"]);
    ("app-server-protocol", "src/protocol/v2/account.rs", 982, "From<CoreRateLimitWindow> for RateLimitWindow", "trait", "From", "RateLimitWindow", ["from"]);
    ("app-server-protocol", "src/protocol/v2/account.rs", 1001, "From<CoreCreditsSnapshot> for CreditsSnapshot", "trait", "From", "CreditsSnapshot", ["from"]);
    ("app-server-protocol", "src/protocol/v2/account.rs", 1027, "From<CoreSpendControlLimitSnapshot> for SpendControlLimitSnapshot", "trait", "From", "SpendControlLimitSnapshot", ["from"]);
    ("app-server-protocol", "src/protocol/v2/apps.rs", 145, "AppInfo", "inherent", "", "AppInfo", ["category"]);
    ("app-server-protocol", "src/protocol/v2/apps.rs", 241, "From<AppInfo> for AppSummary", "trait", "From", "AppSummary", ["from"]);
    ("app-server-protocol", "src/protocol/v2/collaboration_mode.rs", 28, "From<CoreCollaborationModeMask> for CollaborationModeMask", "trait", "From", "CollaborationModeMask", ["from"]);
    ("app-server-protocol", "src/protocol/v2/config.rs", 114, "ConfigLayerSource", "inherent", "", "ConfigLayerSource", ["precedence"]);
    ("app-server-protocol", "src/protocol/v2/config.rs", 140, "PartialOrd for ConfigLayerSource", "trait", "PartialOrd", "ConfigLayerSource", ["partial_cmp"]);
    ("app-server-protocol", "src/protocol/v2/config.rs", 272, "ForcedChatgptWorkspaceIds", "inherent", "", "ForcedChatgptWorkspaceIds", ["into_vec"]);
    ("app-server-protocol", "src/protocol/v2/config.rs", 639, "std::fmt::Debug for RequestHeader", "trait", "Debug", "RequestHeader", ["fmt"]);
    ("app-server-protocol", "src/protocol/v2/environment.rs", 20, "From<&TurnEnvironmentSelection> for ThreadEnvironment", "trait", "From", "ThreadEnvironment", ["from"]);
    ("app-server-protocol", "src/protocol/v2/fs.rs", 41, "From<FsReadFileBytes> for FsReadFileResponse", "trait", "From", "FsReadFileResponse", ["from"]);
    ("app-server-protocol", "src/protocol/v2/hook.rs", 91, "From<CoreHookOutputEntry> for HookOutputEntry", "trait", "From", "HookOutputEntry", ["from"]);
    ("app-server-protocol", "src/protocol/v2/hook.rs", 121, "From<CoreHookRunSummary> for HookRunSummary", "trait", "From", "HookRunSummary", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 97, "From<CoreReviewDecision> for CommandExecutionApprovalDecision", "trait", "From", "CommandExecutionApprovalDecision", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 170, "From<CoreAgentMessageModeration> for AgentMessageModeration", "trait", "From", "AgentMessageModeration", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 188, "From<CoreMemoryCitation> for MemoryCitation", "trait", "From", "MemoryCitation", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 207, "From<CoreMemoryCitationEntry> for MemoryCitationEntry", "trait", "From", "MemoryCitationEntry", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 218, "CommandAction", "inherent", "", "CommandAction", ["into_core"; "from_core_with_cwd"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 292, "ThreadItem", "inherent", "", "ThreadItem", ["new"; "untimed"; "completed"; "id"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 342, "From<&codex_protocol::protocol::ItemCompletedEvent> for ThreadItem", "trait", "From", "ThreadItem", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 352, "std::borrow::Borrow<ThreadItemPayload> for ThreadItem", "trait", "Borrow", "ThreadItem", ["borrow"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 602, "ThreadItemPayload", "inherent", "", "ThreadItemPayload", ["image_view"; "id"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 653, "From<CoreGuardianAssessmentDecisionSource> for AutoReviewDecisionSource", "trait", "From", "AutoReviewDecisionSource", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 672, "From<CoreGuardianRiskLevel> for GuardianRiskLevel", "trait", "From", "GuardianRiskLevel", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 694, "From<CoreGuardianUserAuthorization> for GuardianUserAuthorization", "trait", "From", "GuardianUserAuthorization", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 727, "From<CoreGuardianCommandSource> for GuardianCommandSource", "trait", "From", "GuardianCommandSource", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 736, "From<GuardianCommandSource> for CoreGuardianCommandSource", "trait", "From", "CoreGuardianCommandSource", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 861, "From<CoreGuardianAssessmentAction> for GuardianApprovalReviewAction", "trait", "From", "GuardianApprovalReviewAction", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 933, "TryFrom<GuardianApprovalReviewAction> for CoreGuardianAssessmentAction", "trait", "TryFrom", "CoreGuardianAssessmentAction", ["try_from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1026, "From<CoreTurnItem> for ThreadItemPayload", "trait", "From", "ThreadItemPayload", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1230, "From<codex_protocol::items::HookPromptFragment> for HookPromptFragment", "trait", "From", "HookPromptFragment", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1249, "From<CoreExecCommandStatus> for CommandExecutionStatus", "trait", "From", "CommandExecutionStatus", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1255, "From<CoreCommandExecutionStatus> for CommandExecutionStatus", "trait", "From", "CommandExecutionStatus", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1266, "From<&CoreExecCommandStatus> for CommandExecutionStatus", "trait", "From", "CommandExecutionStatus", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1343, "From<CorePatchApplyStatus> for PatchApplyStatus", "trait", "From", "PatchApplyStatus", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1349, "From<&CorePatchApplyStatus> for PatchApplyStatus", "trait", "From", "PatchApplyStatus", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1359, "From<CoreMcpToolCallStatus> for McpToolCallStatus", "trait", "From", "McpToolCallStatus", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1369, "From<CoreDynamicToolCallStatus> for DynamicToolCallStatus", "trait", "From", "DynamicToolCallStatus", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1407, "From<CoreCollabAgentTool> for CollabAgentTool", "trait", "From", "CollabAgentTool", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1423, "From<CoreCollabAgentToolCallStatus> for CollabAgentToolCallStatus", "trait", "From", "CollabAgentToolCallStatus", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1444, "From<CoreSubAgentActivityKind> for SubAgentActivityKind", "trait", "From", "SubAgentActivityKind", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1476, "From<CoreAgentStatus> for CollabAgentState", "trait", "From", "CollabAgentState", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1522, "ItemStartedNotification", "inherent", "", "ItemStartedNotification", ["new"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1621, "ItemCompletedNotification", "inherent", "", "ItemCompletedNotification", ["new"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1836, "CommandExecutionRequestApprovalParams", "inherent", "", "CommandExecutionRequestApprovalParams", ["strip_experimental_fields"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1923, "From<codex_protocol::dynamic_tools::DynamicToolCallOutputContentItem> for DynamicToolCallOutputContentItem", "trait", "From", "DynamicToolCallOutputContentItem", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1941, "From<DynamicToolCallOutputContentItem> for codex_protocol::dynamic_tools::DynamicToolCallOutputContentItem", "trait", "From", "codex_protocol::dynamic_tools::DynamicToolCallOutputContentItem", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1977, "From<DynamicToolCallResult> for codex_protocol::dynamic_tools::DynamicToolCallResult", "trait", "From", "codex_protocol::dynamic_tools::DynamicToolCallResult", ["from"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 1998, "<'de> Deserialize<'de> for DynamicToolCallResult", "trait", "Deserialize", "DynamicToolCallResult", ["deserialize"]);
    ("app-server-protocol", "src/protocol/v2/item.rs", 2093, "<'de> Deserialize<'de> for ToolRequestUserInputParams", "trait", "Deserialize", "ToolRequestUserInputParams", ["deserialize"]);
    ("app-server-protocol", "src/protocol/v2/mcp.rs", 281, "From<CoreMcpCallToolResult> for McpServerToolCallResponse", "trait", "From", "McpServerToolCallResponse", ["from"]);
    ("app-server-protocol", "src/protocol/v2/mcp.rs", 292, "From<CoreMcpCallToolResult> for McpToolCallResult", "trait", "From", "McpToolCallResult", ["from"]);
    ("app-server-protocol", "src/protocol/v2/mcp.rs", 302, "From<CoreMcpToolCallError> for McpToolCallError", "trait", "From", "McpToolCallError", ["from"]);
    ("app-server-protocol", "src/protocol/v2/mcp.rs", 423, "McpServerElicitationAction", "inherent", "", "McpServerElicitationAction", ["to_core"]);
    ("app-server-protocol", "src/protocol/v2/mcp.rs", 433, "From<McpServerElicitationAction> for rmcp::model::ElicitationAction", "trait", "From", "rmcp::model::ElicitationAction", ["from"]);
    ("app-server-protocol", "src/protocol/v2/mcp.rs", 443, "From<rmcp::model::ElicitationAction> for McpServerElicitationAction", "trait", "From", "McpServerElicitationAction", ["from"]);
    ("app-server-protocol", "src/protocol/v2/mcp.rs", 880, "TryFrom<CoreElicitationRequest> for McpServerElicitationRequest", "trait", "TryFrom", "McpServerElicitationRequest", ["try_from"]);
    ("app-server-protocol", "src/protocol/v2/mcp.rs", 953, "From<McpServerElicitationRequestResponse> for rmcp::model::ElicitResult", "trait", "From", "rmcp::model::ElicitResult", ["from"]);
    ("app-server-protocol", "src/protocol/v2/mcp.rs", 961, "From<rmcp::model::ElicitResult> for McpServerElicitationRequestResponse", "trait", "From", "McpServerElicitationRequestResponse", ["from"]);
    ("app-server-protocol", "src/protocol/v2/model.rs", 40, "From<CoreMultiAgentVersion> for MultiAgentVersion", "trait", "From", "MultiAgentVersion", ["from"]);
    ("app-server-protocol", "src/protocol/v2/model.rs", 51, "MultiAgentVersion", "inherent", "", "MultiAgentVersion", ["to_core"]);
    ("app-server-protocol", "src/protocol/v2/model.rs", 99, "From<CoreModelAvailabilityNux> for ModelAvailabilityNux", "trait", "From", "ModelAvailabilityNux", ["from"]);
    ("app-server-protocol", "src/protocol/v2/model.rs", 142, "From<CoreModelAccessPrograms> for ModelAccessPrograms", "trait", "From", "ModelAccessPrograms", ["from"]);
    ("app-server-protocol", "src/protocol/v2/model.rs", 151, "From<ModelAccessPrograms> for CoreModelAccessPrograms", "trait", "From", "CoreModelAccessPrograms", ["from"]);
    ("app-server-protocol", "src/protocol/v2/model_provider.rs", 35, "std::fmt::Debug for ModelProviderSummary", "trait", "Debug", "ModelProviderSummary", ["fmt"]);
    ("app-server-protocol", "src/protocol/v2/model_provider.rs", 227, "std::fmt::Debug for CustomGatewaySettingsParams", "trait", "Debug", "CustomGatewaySettingsParams", ["fmt"]);
    ("app-server-protocol", "src/protocol/v2/model_provider_error.rs", 40, "ModelProviderError", "inherent", "", "ModelProviderError", ["title"]);
    ("app-server-protocol", "src/protocol/v2/model_provider_error.rs", 50, "std::fmt::Display for ModelProviderError", "trait", "Display", "ModelProviderError", ["fmt"]);
    ("app-server-protocol", "src/protocol/v2/model_provider_error.rs", 66, "std::error::Error for ModelProviderError", "trait", "Error", "ModelProviderError", []);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 47, "From<CoreNetworkApprovalContext> for NetworkApprovalContext", "trait", "From", "NetworkApprovalContext", ["from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 80, "From<CoreFileSystemPermissions> for AdditionalFileSystemPermissions", "trait", "From", "AdditionalFileSystemPermissions", ["from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 154, "TryFrom<AdditionalFileSystemPermissions> for CoreFileSystemPermissions", "trait", "TryFrom", "CoreFileSystemPermissions", ["try_from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 199, "From<CoreNetworkPermissions> for AdditionalNetworkPermissions", "trait", "From", "AdditionalNetworkPermissions", ["from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 207, "From<AdditionalNetworkPermissions> for CoreNetworkPermissions", "trait", "From", "CoreNetworkPermissions", ["from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 225, "From<CoreRequestPermissionProfile> for RequestPermissionProfile", "trait", "From", "RequestPermissionProfile", ["from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 234, "TryFrom<RequestPermissionProfile> for CoreRequestPermissionProfile", "trait", "TryFrom", "CoreRequestPermissionProfile", ["try_from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 283, "From<CoreFileSystemSpecialPath> for FileSystemSpecialPath", "trait", "From", "FileSystemSpecialPath", ["from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 310, "From<FileSystemSpecialPath> for CoreFileSystemSpecialPath", "trait", "From", "CoreFileSystemSpecialPath", ["from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 343, "From<CoreFileSystemPath> for FileSystemPath", "trait", "From", "FileSystemPath", ["from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 356, "TryFrom<FileSystemPath> for CoreFileSystemPath", "trait", "TryFrom", "CoreFileSystemPath", ["try_from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 381, "From<CoreFileSystemSandboxEntry> for FileSystemSandboxEntry", "trait", "From", "FileSystemSandboxEntry", ["from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 390, "TryFrom<FileSystemSandboxEntry> for CoreFileSystemSandboxEntry", "trait", "TryFrom", "CoreFileSystemSandboxEntry", ["try_from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 452, "ActivePermissionProfile", "inherent", "", "ActivePermissionProfile", ["new"; "read_only"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 465, "From<CoreActivePermissionProfile> for ActivePermissionProfile", "trait", "From", "ActivePermissionProfile", ["from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 474, "From<ActivePermissionProfile> for CoreActivePermissionProfile", "trait", "From", "CoreActivePermissionProfile", ["from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 493, "From<CoreAdditionalPermissionProfile> for AdditionalPermissionProfile", "trait", "From", "AdditionalPermissionProfile", ["from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 502, "TryFrom<AdditionalPermissionProfile> for CoreAdditionalPermissionProfile", "trait", "TryFrom", "CoreAdditionalPermissionProfile", ["try_from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 528, "TryFrom<GrantedPermissionProfile> for CoreAdditionalPermissionProfile", "trait", "TryFrom", "CoreAdditionalPermissionProfile", ["try_from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 623, "<'de> Deserialize<'de> for SandboxPolicy", "trait", "Deserialize", "SandboxPolicy", ["deserialize"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 667, "SandboxPolicy", "inherent", "", "SandboxPolicy", ["permission_profile_template"; "permission_profile_for_cwd"; "permission_profile"; "try_to_core"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 772, "From<codex_protocol::protocol::SandboxPolicy> for SandboxPolicy", "trait", "From", "SandboxPolicy", ["from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 811, "ExecPolicyAmendment", "inherent", "", "ExecPolicyAmendment", ["into_core"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 817, "From<CoreExecPolicyAmendment> for ExecPolicyAmendment", "trait", "From", "ExecPolicyAmendment", ["from"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 839, "NetworkPolicyAmendment", "inherent", "", "NetworkPolicyAmendment", ["into_core"]);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 848, "From<CoreNetworkPolicyAmendment> for NetworkPolicyAmendment", "trait", "From", "NetworkPolicyAmendment", ["from"]);
    ("app-server-protocol", "src/protocol/v2/plugin.rs", 990, "From<CoreSkillMetadata> for SkillMetadata", "trait", "From", "SkillMetadata", ["from"]);
    ("app-server-protocol", "src/protocol/v2/plugin.rs", 1006, "From<CoreSkillInterface> for SkillInterface", "trait", "From", "SkillInterface", ["from"]);
    ("app-server-protocol", "src/protocol/v2/plugin.rs", 1021, "From<CoreSkillDependencies> for SkillDependencies", "trait", "From", "SkillDependencies", ["from"]);
    ("app-server-protocol", "src/protocol/v2/plugin.rs", 1033, "From<CoreSkillToolDependency> for SkillToolDependency", "trait", "From", "SkillToolDependency", ["from"]);
    ("app-server-protocol", "src/protocol/v2/plugin.rs", 1046, "From<CoreSkillScope> for SkillScope", "trait", "From", "SkillScope", ["from"]);
    ("app-server-protocol", "src/protocol/v2/realtime.rs", 138, "From<CoreRealtimeTranscriptRole> for ThreadRealtimeTranscriptRole", "trait", "From", "ThreadRealtimeTranscriptRole", ["from"]);
    ("app-server-protocol", "src/protocol/v2/realtime.rs", 148, "From<CoreRealtimeItem> for ThreadRealtimeItem", "trait", "From", "ThreadRealtimeItem", ["from"]);
    ("app-server-protocol", "src/protocol/v2/realtime.rs", 162, "ThreadRealtimeItem", "inherent", "", "ThreadRealtimeItem", ["from_persisted"]);
    ("app-server-protocol", "src/protocol/v2/realtime.rs", 275, "From<CoreRealtimeAudioFrame> for ThreadRealtimeAudioChunk", "trait", "From", "ThreadRealtimeAudioChunk", ["from"]);
    ("app-server-protocol", "src/protocol/v2/realtime.rs", 294, "From<ThreadRealtimeAudioChunk> for CoreRealtimeAudioFrame", "trait", "From", "CoreRealtimeAudioFrame", ["from"]);
    ("app-server-protocol", "src/protocol/v2/remote_control.rs", 168, "From<RemoteControlStatusChangedNotification> for RemoteControlEnableResponse", "trait", "From", "RemoteControlEnableResponse", ["from"]);
    ("app-server-protocol", "src/protocol/v2/remote_control.rs", 185, "From<RemoteControlStatusChangedNotification> for RemoteControlDisableResponse", "trait", "From", "RemoteControlDisableResponse", ["from"]);
    ("app-server-protocol", "src/protocol/v2/shared.rs", 41, "$Name", "inherent", "", "$Name", ["to_core"]);
    ("app-server-protocol", "src/protocol/v2/shared.rs", 47, "From<$Src> for $Name", "trait", "From", "$Name", ["from"]);
    ("app-server-protocol", "src/protocol/v2/shared.rs", 159, "From<CoreCodexErrorInfo> for CodexErrorInfo", "trait", "From", "CodexErrorInfo", ["from"]);
    ("app-server-protocol", "src/protocol/v2/shared.rs", 219, "From<CoreNonSteerableTurnKind> for NonSteerableTurnKind", "trait", "From", "NonSteerableTurnKind", ["from"]);
    ("app-server-protocol", "src/protocol/v2/shared.rs", 251, "AskForApproval", "inherent", "", "AskForApproval", ["to_core"]);
    ("app-server-protocol", "src/protocol/v2/shared.rs", 274, "From<CoreAskForApproval> for AskForApproval", "trait", "From", "AskForApproval", ["from"]);
    ("app-server-protocol", "src/protocol/v2/shared.rs", 342, "ApprovalsReviewer", "inherent", "", "ApprovalsReviewer", ["to_core"]);
    ("app-server-protocol", "src/protocol/v2/shared.rs", 351, "From<CoreApprovalsReviewer> for ApprovalsReviewer", "trait", "From", "ApprovalsReviewer", ["from"]);
    ("app-server-protocol", "src/protocol/v2/shared.rs", 369, "SandboxMode", "inherent", "", "SandboxMode", ["to_core"]);
    ("app-server-protocol", "src/protocol/v2/shared.rs", 379, "From<CoreSandboxMode> for SandboxMode", "trait", "From", "SandboxMode", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 257, "ThreadStartResponse", "inherent", "", "ThreadStartResponse", ["instruction_source_path_uris"]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 571, "ThreadResumeResponse", "inherent", "", "ThreadResumeResponse", ["instruction_source_path_uris"]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 602, "From<ThreadTurnsListResponse> for TurnsPage", "trait", "From", "TurnsPage", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 783, "ThreadForkResponse", "inherent", "", "ThreadForkResponse", ["instruction_source_path_uris"]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 948, "From<codex_protocol::protocol::ThreadGoal> for ThreadGoal", "trait", "From", "ThreadGoal", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 1261, "ThreadMemoryMode", "inherent", "", "ThreadMemoryMode", ["as_str"; "to_core"]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 1943, "std::fmt::Debug for GuardianRootEvidence", "trait", "Debug", "GuardianRootEvidence", ["fmt"]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 2010, "fmt::Debug for ThreadPrepareApprovedPlanParams", "trait", "Debug", "ThreadPrepareApprovedPlanParams", ["fmt"]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 2063, "From<Turn> for ThreadTurnsListTurn", "trait", "From", "ThreadTurnsListTurn", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 2198, "TryFrom<ThreadItemEntry> for ThreadItem", "trait", "TryFrom", "ThreadItem", ["try_from"]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 2385, "From<codex_protocol::ResponseUsageMetadata> for ResponseUsageMetadata", "trait", "From", "ResponseUsageMetadata", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 2405, "From<CoreTokenUsageInfo> for ThreadTokenUsage", "trait", "From", "ThreadTokenUsage", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread.rs", 2434, "From<CoreTokenUsage> for TokenUsageBreakdown", "trait", "From", "TokenUsageBreakdown", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 46, "From<CoreSessionSource> for SessionSource", "trait", "From", "SessionSource", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 62, "From<SessionSource> for CoreSessionSource", "trait", "From", "CoreSessionSource", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 85, "From<CoreThreadHistoryMode> for ThreadHistoryMode", "trait", "From", "ThreadHistoryMode", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 94, "From<ThreadHistoryMode> for CoreThreadHistoryMode", "trait", "From", "CoreThreadHistoryMode", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 126, "TryFrom<String> for ThreadSource", "trait", "TryFrom", "ThreadSource", ["try_from"]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 134, "From<ThreadSource> for String", "trait", "From", "String", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 140, "From<CoreThreadSource> for ThreadSource", "trait", "From", "ThreadSource", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 152, "From<ThreadSource> for CoreThreadSource", "trait", "From", "CoreThreadSource", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 353, "<'de> Deserialize<'de> for Thread", "trait", "Deserialize", "Thread", ["deserialize"]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 430, "Turn", "inherent", "", "Turn", ["item_payloads"]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 466, "From<codex_protocol::protocol::ErrorEvent> for TurnError", "trait", "From", "TurnError", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 493, "fmt::Debug for MisalignmentErrorDetails", "trait", "Debug", "MisalignmentErrorDetails", ["fmt"]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 508, "From<CoreMisalignmentErrorDetails> for MisalignmentErrorDetails", "trait", "From", "MisalignmentErrorDetails", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 526, "fmt::Debug for MisalignmentSteer", "trait", "Debug", "MisalignmentSteer", ["fmt"]);
    ("app-server-protocol", "src/protocol/v2/thread_data.rs", 535, "From<CoreMisalignmentSteer> for MisalignmentSteer", "trait", "From", "MisalignmentSteer", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread_list.rs", 144, "From<ThreadItemsListResponse> for ClientResponsePayload", "trait", "From", "ClientResponsePayload", ["from"]);
    ("app-server-protocol", "src/protocol/v2/thread_list.rs", 154, "From<ThreadTurnsListResponse> for ClientResponsePayload", "trait", "From", "ClientResponsePayload", ["from"]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 146, "From<CyberAccessProgram> for CoreCyberAccessProgram", "trait", "From", "CoreCyberAccessProgram", ["from"]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 156, "From<CoreCyberAccessProgram> for CyberAccessProgram", "trait", "From", "CyberAccessProgram", ["from"]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 403, "From<CoreByteRange> for ByteRange", "trait", "From", "ByteRange", ["from"]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 412, "From<ByteRange> for CoreByteRange", "trait", "From", "CoreByteRange", ["from"]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 431, "TextElement", "inherent", "", "TextElement", ["new"; "set_placeholder"; "placeholder"]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 448, "From<CoreTextElement> for TextElement", "trait", "From", "TextElement", ["from"]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 457, "From<TextElement> for CoreTextElement", "trait", "From", "CoreTextElement", ["from"]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 534, "UserInput", "inherent", "", "UserInput", ["into_core"]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 565, "From<CoreUserInput> for UserInput", "trait", "From", "UserInput", ["from"]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 601, "UserInput", "inherent", "", "UserInput", ["text_char_count"]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 677, "From<CorePlanItemArg> for TurnPlanStep", "trait", "From", "TurnPlanStep", ["from"]);
    ("app-server-protocol", "src/protocol/v2/turn.rs", 686, "From<CorePlanStepStatus> for TurnPlanStepStatus", "trait", "From", "TurnPlanStepStatus", ["from"]);
    ("app-server-protocol", "src/protocol/v2/user_verification.rs", 20, "std::fmt::Debug for UserVerificationProof", "trait", "Debug", "UserVerificationProof", ["fmt"]);
    ("app-server-protocol", "src/rpc.rs", 23, "fmt::Display for RequestId", "trait", "Display", "RequestId", ["fmt"]);
    ("app-server-protocol", "src/schema_fixtures.rs", 434, "TypeVisitor for TypeScriptFixtureCollector<'_>", "trait", "TypeVisitor", "TypeScriptFixtureCollector<'_>", ["visit"]);
    ("app-server-protocol", "src/turn_metadata_extractors/file_edits.rs", 21, "FilePatch", "inherent", "", "FilePatch", ["new"; "finish"]);
    ("app-server-protocol", "src/turn_metadata_extractors/mcp.rs", 27, "From<ThreadTurnToolCard> for CardExtraction", "trait", "From", "CardExtraction", ["from"]);
    ("app-server-protocol", "src/turn_metadata_extractors/mcp.rs", 167, "<'a> Receipt<'a>", "inherent", "", "Receipt<'a>", ["new"]);
  ]
