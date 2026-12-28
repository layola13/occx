(* SDK hand-written type semantics (T2 protocol, round 8).
   Upstream (52baeae):
   - sdk/typescript/src/*.ts: 59 type aliases (exported and
     internal) across codexOptions/events/items/thread/
     threadOptions/turnOptions/functionTools plus internal
     appServer (Message, ThreadResponse, ToolCall =
     Extract<ServerRequest, {method:"item/tool/call"}>),
     appServerEvents (PendingCall, ExecItem with Omit status
     overrides), appServerOptions (TurnParams =
     Omit<TurnStartParams,"threadId"> & {...}, cyberAccessProgram
     via (typeof cyberPrograms)[keyof typeof cyberPrograms] =
     "standard"|"daybreakBlue"|"daybreakRed"), appServerResume
     (Request function type), cli (CodexPathResolution).
     index.ts re-exports 39 names (table below). The 6 classes
     (Codex, Thread, CodexCli, TurnTools, AppServerEvents,
     AppServerGoals) are behaviour handles, transcribed as
     opaque unit types with rows in type_mappings; their method
     surface is appserver/cli track territory, not type shape.
     events.ts/items.ts mirror codex-rs/exec/src/exec_events.rs
     (snake_case wire fields, type discriminants); threadOptions/
     turnOptions are camelCase host options with `?` optional
     (Absent) fields. AbortSignal is a host object: transcribed
     as a record with the aborted flag. AsyncGenerator<T> is
     T Seq.t; Promise<T> is T S.promise; FunctionTool.execute is
     a host callback function type. Omit<T,K> is transcribed by
     field subtraction; Extract by discriminant branch.
   - sdk/python/src/openai_codex/*.py (excluding generated/):
     51 classes + 15 aliases. Dataclasses (slots=True) and the
     models.py BaseModels are records; ApprovalMode/Sandbox are
     (str, Enum) with wire values (Sandbox.read_only =
     "read-only" etc., mapping to generated SandboxMode/
     SandboxPolicy in _sandbox.py; ApprovalMode.auto_review ->
     AskForApproval on-request + ApprovalsReviewer.auto_review,
     deny_all -> never + None, in _approval_mode.py -- behaviour
     recorded here, implemented by the appserver track).
     _inputs dataclasses + InputItem/Input/RunInput unions with
     wire tags text/image/localImage/skill/mention; _run
     TurnResult; _output ParsedTurnResult (Generic[OutputT],
     inherits TurnResult fields, adds parsed) and
     OutputParseError; models JsonScalar/JsonValue/JsonObject
     recursive aliases, UnknownNotification/Notification/
     NotificationPayload (KnownNotificationPayload from the
     registry, 86 payloads, plus RawResponseItemCompleted-
     Notification and UnknownNotification), ServerInfo/
     InitializeResponse (camelCase fields kept verbatim, no
     alias); types.py re-exports 37 generated names for
     annotations; __init__.py exports 39 names (tables below).
     errors.py hierarchy is the sdk_py_error variant +
     exception_hierarchy table, with map_jsonrpc_error code
     mapping (-32700 ParseError, -32600 InvalidRequestError,
     -32601 MethodNotFoundError, -32602 InvalidParamsError,
     -32603 InternalRpcError, -32099..-32000 ServerBusyError /
     RetryLimitExceededError by overload/retry-limit detection,
     else JsonRpcError) and is_retryable_error (ServerBusyError,
     or JsonRpcError whose data marks server_overloaded).
     Internal state dataclasses (_goal, _login handles,
     _message_router, client.CodexConfig, CheckoutCapabilities)
     are transcribed as records; host synchronisation fields
     (threading.Condition, queue.Queue, LockType) are opaque
     Codex_json.t. Client classes (Codex/AsyncCodex/Thread/
     AsyncThread/TurnHandle/AsyncTurnHandle/CodexClient/...)
     are opaque handles like the TS side.
   Naming: sdk_ts_<snake> / sdk_py_<snake> prefixes keep SDK
   names apart from schema names they shadow (Thread, Turn,
   Input, SandboxMode, MessagePhase...). Optional/nullable
   rules as in Codex_generated_schema.
   Reuse (iron rule): schema types via S, Python-only generated
   classes via P, Codex_json.t for unknown/Any. ococ has no
   codex SDK type layer (its lib/aisdk_*.ml is the opencode AI
   SDK surface, different wire), so this is new code; no dune
   dependency on ococ. *)

module S = Codex_generated_schema
module P = Codex_generated_python

type sdk_ts_abort_signal = { sdk_ts_abort_signal_aborted : bool }

type sdk_py_json_rpc_error_fields = {
  sdk_py_json_rpc_error_code : int64;
  sdk_py_json_rpc_error_message : string;
  sdk_py_json_rpc_error_data : Codex_json.t option;
}


(* ---------- transcribed SDK types (mutual group) ---------- *)

type sdk_ts_message =
| SdkTsMessage_ServerRequest of S.server_request
| SdkTsMessage_ServerNotification of S.server_notification
| SdkTsMessage_Variant3 of sdk_ts_message_variant3
| SdkTsMessage_Variant4 of sdk_ts_message_variant4

and sdk_ts_thread_response =
{
  sdk_ts_thread_response_thread : sdk_ts_thread_response_thread;
  sdk_ts_thread_response_sandbox : S.sandbox_policy;
  sdk_ts_thread_response_runtime_workspace_roots : string list S.optional;
  sdk_ts_thread_response_collaboration_mode : sdk_ts_thread_response_collaboration_mode option S.optional;
}

and sdk_ts_tool_call =
S.server_request_item_tool_call

and sdk_ts_pending_call =
{
  sdk_ts_pending_call_output : sdk_ts_pending_call_output;
  sdk_ts_pending_call_call_id : string;
  sdk_ts_pending_call_tool : string;
  sdk_ts_pending_call_started_id : string S.optional;
}

and sdk_ts_exec_item =
| SdkTsExecItem_ThreadItem of sdk_ts_thread_item
| SdkTsExecItem_Variant2 of sdk_ts_exec_item_variant2
| SdkTsExecItem_Variant3 of sdk_ts_exec_item_variant3

and sdk_ts_turn_params =
{
  sdk_ts_turn_params_disabled_plugin_ids : string list option S.optional;
  sdk_ts_turn_params_client_user_message_id : string option S.optional;
  sdk_ts_turn_params_input : S.user_input list;
  sdk_ts_turn_params_turn_trigger : string option S.optional;
  sdk_ts_turn_params_parent_turn_id : string option S.optional;
  sdk_ts_turn_params_root_turn_id : string option S.optional;
  sdk_ts_turn_params_tool_output : S.turn_tool_output option S.optional;
  sdk_ts_turn_params_cwd : string option S.optional;
  sdk_ts_turn_params_approval_policy : S.ask_for_approval option S.optional;
  sdk_ts_turn_params_approvals_reviewer : S.approvals_reviewer option S.optional;
  sdk_ts_turn_params_sandbox_policy : S.sandbox_policy option S.optional;
  sdk_ts_turn_params_model : string option S.optional;
  sdk_ts_turn_params_service_tier : string option S.optional;
  sdk_ts_turn_params_service_tier_for_turn : string option S.optional;
  sdk_ts_turn_params_effort : S.reasoning_effort option S.optional;
  sdk_ts_turn_params_summary : S.reasoning_summary option S.optional;
  sdk_ts_turn_params_personality : S.personality option S.optional;
  sdk_ts_turn_params_output_schema : S.json_value option S.optional;
  sdk_ts_turn_params_cyber_access_program : sdk_ts_turn_params_cyber_access_program S.optional;
  sdk_ts_turn_params_runtime_workspace_roots : string list S.optional;
}

and sdk_ts_request =
(string -> Codex_json.t -> Codex_json.t S.promise)

and sdk_ts_codex_path_resolution =
{
  sdk_ts_codex_path_resolution_executable_path : string;
  sdk_ts_codex_path_resolution_path_dirs : string list;
}

and sdk_ts_codex_config_value =
| SdkTsCodexConfigValue_String of string
| SdkTsCodexConfigValue_Number of S.ts_number
| SdkTsCodexConfigValue_Boolean of bool
| SdkTsCodexConfigValue_Variant4 of sdk_ts_codex_config_value list
| SdkTsCodexConfigValue_CodexConfigObject of sdk_ts_codex_config_object

and sdk_ts_codex_config_object =
(string * sdk_ts_codex_config_value) list

and sdk_ts_codex_options =
{
  sdk_ts_codex_options_codex_path_override : string S.optional;
  sdk_ts_codex_options_base_url : string S.optional;
  sdk_ts_codex_options_api_key : string S.optional;
  sdk_ts_codex_options_config : sdk_ts_codex_config_object S.optional;
  sdk_ts_codex_options_config_overrides : string list S.optional;
  sdk_ts_codex_options_env : ((string * string) list) S.optional;
}

and sdk_ts_thread_started_event =
{
  sdk_ts_thread_started_event_type_ : sdk_ts_thread_started_event_type;
  sdk_ts_thread_started_event_thread_id : string;
}

and sdk_ts_turn_started_event =
{
  sdk_ts_turn_started_event_type_ : sdk_ts_turn_started_event_type;
}

and sdk_ts_usage =
{
  sdk_ts_usage_input_tokens : S.ts_number;
  sdk_ts_usage_cached_input_tokens : S.ts_number;
  sdk_ts_usage_cache_write_input_tokens : S.ts_number;
  sdk_ts_usage_output_tokens : S.ts_number;
  sdk_ts_usage_reasoning_output_tokens : S.ts_number;
}

and sdk_ts_turn_completed_event =
{
  sdk_ts_turn_completed_event_type_ : sdk_ts_turn_completed_event_type;
  sdk_ts_turn_completed_event_usage : sdk_ts_usage;
}

and sdk_ts_turn_failed_event =
{
  sdk_ts_turn_failed_event_type_ : sdk_ts_turn_failed_event_type;
  sdk_ts_turn_failed_event_error : sdk_ts_thread_error;
}

and sdk_ts_item_started_event =
{
  sdk_ts_item_started_event_type_ : sdk_ts_item_started_event_type;
  sdk_ts_item_started_event_item : sdk_ts_thread_item;
}

and sdk_ts_item_updated_event =
{
  sdk_ts_item_updated_event_type_ : sdk_ts_item_updated_event_type;
  sdk_ts_item_updated_event_item : sdk_ts_thread_item;
}

and sdk_ts_item_completed_event =
{
  sdk_ts_item_completed_event_type_ : sdk_ts_item_completed_event_type;
  sdk_ts_item_completed_event_item : sdk_ts_thread_item;
}

and sdk_ts_thread_error =
{
  sdk_ts_thread_error_message : string;
}

and sdk_ts_thread_error_event =
{
  sdk_ts_thread_error_event_type_ : sdk_ts_thread_error_event_type;
  sdk_ts_thread_error_event_message : string;
}

and sdk_ts_thread_event =
| SdkTsThreadEvent_ThreadStartedEvent of sdk_ts_thread_started_event
| SdkTsThreadEvent_TurnStartedEvent of sdk_ts_turn_started_event
| SdkTsThreadEvent_TurnCompletedEvent of sdk_ts_turn_completed_event
| SdkTsThreadEvent_TurnFailedEvent of sdk_ts_turn_failed_event
| SdkTsThreadEvent_ItemStartedEvent of sdk_ts_item_started_event
| SdkTsThreadEvent_ItemUpdatedEvent of sdk_ts_item_updated_event
| SdkTsThreadEvent_ItemCompletedEvent of sdk_ts_item_completed_event
| SdkTsThreadEvent_ThreadErrorEvent of sdk_ts_thread_error_event

and sdk_ts_function_tool =
{
  sdk_ts_function_tool_name : string;
  sdk_ts_function_tool_description : string;
  sdk_ts_function_tool_input_schema : (string * Codex_json.t) list;
  sdk_ts_function_tool_execute : (Codex_json.t -> sdk_ts_function_tool_execute_context -> sdk_ts_function_tool_execute_return);
}

and sdk_ts_definition =
{
  sdk_ts_definition_name : string;
  sdk_ts_definition_description : string;
  sdk_ts_definition_input_schema : (string * Codex_json.t) list;
  sdk_ts_definition_type_ : sdk_ts_definition_type;
  sdk_ts_definition_defer_loading : sdk_ts_definition_defer_loading;
}

and sdk_ts_command_execution_status =
| SdkTsCommandExecutionStatus_InProgress
| SdkTsCommandExecutionStatus_Completed
| SdkTsCommandExecutionStatus_Failed

and sdk_ts_command_execution_item =
{
  sdk_ts_command_execution_item_id : string;
  sdk_ts_command_execution_item_type_ : sdk_ts_command_execution_item_type;
  sdk_ts_command_execution_item_command : string;
  sdk_ts_command_execution_item_aggregated_output : string;
  sdk_ts_command_execution_item_exit_code : S.ts_number S.optional;
  sdk_ts_command_execution_item_status : sdk_ts_command_execution_status;
}

and sdk_ts_patch_change_kind =
| SdkTsPatchChangeKind_Add
| SdkTsPatchChangeKind_Delete
| SdkTsPatchChangeKind_Update

and sdk_ts_file_update_change =
{
  sdk_ts_file_update_change_path : string;
  sdk_ts_file_update_change_path_uri : string S.optional;
  sdk_ts_file_update_change_move_path_uri : string S.optional;
  sdk_ts_file_update_change_kind : sdk_ts_patch_change_kind;
}

and sdk_ts_patch_apply_status =
| SdkTsPatchApplyStatus_Completed
| SdkTsPatchApplyStatus_Failed

and sdk_ts_file_change_item =
{
  sdk_ts_file_change_item_id : string;
  sdk_ts_file_change_item_type_ : sdk_ts_file_change_item_type;
  sdk_ts_file_change_item_changes : sdk_ts_file_update_change list;
  sdk_ts_file_change_item_status : sdk_ts_patch_apply_status;
}

and sdk_ts_mcp_tool_call_status =
| SdkTsMcpToolCallStatus_InProgress
| SdkTsMcpToolCallStatus_Completed
| SdkTsMcpToolCallStatus_Failed

and sdk_ts_mcp_annotations =
{
  sdk_ts_mcp_annotations_audience : sdk_ts_mcp_annotations_audience_item list S.optional S.optional;
  sdk_ts_mcp_annotations_priority : S.ts_number S.optional S.optional;
  sdk_ts_mcp_annotations_last_modified : string S.optional S.optional;
}

and sdk_ts_mcp_icon =
{
  sdk_ts_mcp_icon_src : string;
  sdk_ts_mcp_icon_mime_type : string S.optional S.optional;
  sdk_ts_mcp_icon_sizes : string list S.optional S.optional;
  sdk_ts_mcp_icon_theme : sdk_ts_mcp_icon_theme S.optional S.optional;
}

and sdk_ts_mcp_content_block =
| SdkTsMcpContentBlock_Variant1 of sdk_ts_mcp_content_block_variant1
| SdkTsMcpContentBlock_Variant2 of sdk_ts_mcp_content_block_variant2
| SdkTsMcpContentBlock_Variant3 of sdk_ts_mcp_content_block_variant3
| SdkTsMcpContentBlock_Variant4 of sdk_ts_mcp_content_block_variant4
| SdkTsMcpContentBlock_Variant5 of sdk_ts_mcp_content_block_variant5

and sdk_ts_mcp_tool_call_item =
{
  sdk_ts_mcp_tool_call_item_id : string;
  sdk_ts_mcp_tool_call_item_type_ : sdk_ts_mcp_tool_call_item_type;
  sdk_ts_mcp_tool_call_item_server : string;
  sdk_ts_mcp_tool_call_item_tool : string;
  sdk_ts_mcp_tool_call_item_arguments : Codex_json.t;
  sdk_ts_mcp_tool_call_item_progress : string S.optional;
  sdk_ts_mcp_tool_call_item_result : sdk_ts_mcp_tool_call_item_result S.optional;
  sdk_ts_mcp_tool_call_item_error : sdk_ts_mcp_tool_call_item_error S.optional;
  sdk_ts_mcp_tool_call_item_status : sdk_ts_mcp_tool_call_status;
}

and sdk_ts_tool_call_item =
{
  sdk_ts_tool_call_item_id : string;
  sdk_ts_tool_call_item_type_ : sdk_ts_tool_call_item_type;
  sdk_ts_tool_call_item_tool : string;
}

and sdk_ts_collab_tool_call_item =
{
  sdk_ts_collab_tool_call_item_id : string;
  sdk_ts_collab_tool_call_item_type_ : sdk_ts_collab_tool_call_item_type;
  sdk_ts_collab_tool_call_item_tool : sdk_ts_collab_tool_call_item_tool;
  sdk_ts_collab_tool_call_item_sender_thread_id : string;
  sdk_ts_collab_tool_call_item_receiver_thread_ids : string list;
  sdk_ts_collab_tool_call_item_prompt : string option;
  sdk_ts_collab_tool_call_item_agents_states : (string * sdk_ts_collab_tool_call_item_agents_states_value) list;
  sdk_ts_collab_tool_call_item_status : sdk_ts_collab_tool_call_item_status;
}

and sdk_ts_function_call_output_item =
{
  sdk_ts_function_call_output_item_id : string;
  sdk_ts_function_call_output_item_type_ : sdk_ts_function_call_output_item_type;
  sdk_ts_function_call_output_item_name : string;
}

and sdk_ts_message_phase =
| SdkTsMessagePhase_Commentary
| SdkTsMessagePhase_PartialAnswer
| SdkTsMessagePhase_FinalAnswer

and sdk_ts_agent_message_item =
{
  sdk_ts_agent_message_item_id : string;
  sdk_ts_agent_message_item_type_ : sdk_ts_agent_message_item_type;
  sdk_ts_agent_message_item_text : string;
  sdk_ts_agent_message_item_phase : sdk_ts_message_phase S.optional;
}

and sdk_ts_reasoning_item =
{
  sdk_ts_reasoning_item_id : string;
  sdk_ts_reasoning_item_type_ : sdk_ts_reasoning_item_type;
  sdk_ts_reasoning_item_text : string;
}

and sdk_ts_web_search_item =
{
  sdk_ts_web_search_item_id : string;
  sdk_ts_web_search_item_type_ : sdk_ts_web_search_item_type;
  sdk_ts_web_search_item_call_id : string S.optional;
  sdk_ts_web_search_item_query : string;
}

and sdk_ts_error_item =
{
  sdk_ts_error_item_id : string;
  sdk_ts_error_item_type_ : sdk_ts_error_item_type;
  sdk_ts_error_item_message : string;
  sdk_ts_error_item_severity : sdk_ts_error_item_severity S.optional;
}

and sdk_ts_todo_item =
{
  sdk_ts_todo_item_text : string;
  sdk_ts_todo_item_completed : bool;
}

and sdk_ts_todo_list_item =
{
  sdk_ts_todo_list_item_id : string;
  sdk_ts_todo_list_item_type_ : sdk_ts_todo_list_item_type;
  sdk_ts_todo_list_item_items : sdk_ts_todo_item list;
}

and sdk_ts_thread_item =
| SdkTsThreadItem_AgentMessageItem of sdk_ts_agent_message_item
| SdkTsThreadItem_ReasoningItem of sdk_ts_reasoning_item
| SdkTsThreadItem_CommandExecutionItem of sdk_ts_command_execution_item
| SdkTsThreadItem_FileChangeItem of sdk_ts_file_change_item
| SdkTsThreadItem_McpToolCallItem of sdk_ts_mcp_tool_call_item
| SdkTsThreadItem_ToolCallItem of sdk_ts_tool_call_item
| SdkTsThreadItem_CollabToolCallItem of sdk_ts_collab_tool_call_item
| SdkTsThreadItem_FunctionCallOutputItem of sdk_ts_function_call_output_item
| SdkTsThreadItem_HookPrompt of sdk_ts_thread_item_hook_prompt
| SdkTsThreadItem_SubAgentActivity of sdk_ts_thread_item_sub_agent_activity
| SdkTsThreadItem_WebSearchItem of sdk_ts_web_search_item
| SdkTsThreadItem_TodoListItem of sdk_ts_todo_list_item
| SdkTsThreadItem_ErrorItem of sdk_ts_error_item

and sdk_ts_turn =
{
  sdk_ts_turn_items : sdk_ts_thread_item list;
  sdk_ts_turn_final_response : string;
  sdk_ts_turn_usage : sdk_ts_usage option;
}

and sdk_ts_run_result =
sdk_ts_turn

and sdk_ts_streamed_turn =
{
  sdk_ts_streamed_turn_events : sdk_ts_thread_event Seq.t;
}

and sdk_ts_run_streamed_result =
sdk_ts_streamed_turn

and sdk_ts_user_input =
| SdkTsUserInput_Text of sdk_ts_user_input_text
| SdkTsUserInput_LocalImage of sdk_ts_user_input_local_image

and sdk_ts_input =
| SdkTsInput_String of string
| SdkTsInput_Variant2 of sdk_ts_user_input list

and sdk_ts_approval_mode =
| SdkTsApprovalMode_Never
| SdkTsApprovalMode_OnRequest
| SdkTsApprovalMode_OnFailure
| SdkTsApprovalMode_Untrusted

and sdk_ts_sandbox_mode =
| SdkTsSandboxMode_ReadOnly
| SdkTsSandboxMode_WorkspaceWrite
| SdkTsSandboxMode_DangerFullAccess

and sdk_ts_model_reasoning_effort =
| SdkTsModelReasoningEffort_Minimal
| SdkTsModelReasoningEffort_Low
| SdkTsModelReasoningEffort_Medium
| SdkTsModelReasoningEffort_High
| SdkTsModelReasoningEffort_Xhigh
| SdkTsModelReasoningEffort_Max
| SdkTsModelReasoningEffort_Ultra
| SdkTsModelReasoningEffort_Persistent

and sdk_ts_web_search_mode =
| SdkTsWebSearchMode_Disabled
| SdkTsWebSearchMode_Cached
| SdkTsWebSearchMode_Indexed
| SdkTsWebSearchMode_Live

and sdk_ts_thread_options =
{
  sdk_ts_thread_options_model : string S.optional;
  sdk_ts_thread_options_thread_source : string S.optional;
  sdk_ts_thread_options_sandbox_mode : sdk_ts_sandbox_mode S.optional;
  sdk_ts_thread_options_working_directory : string S.optional;
  sdk_ts_thread_options_skip_git_repo_check : bool S.optional;
  sdk_ts_thread_options_model_reasoning_effort : sdk_ts_model_reasoning_effort S.optional;
  sdk_ts_thread_options_network_access_enabled : bool S.optional;
  sdk_ts_thread_options_web_search_mode : sdk_ts_web_search_mode S.optional;
  sdk_ts_thread_options_web_search_enabled : bool S.optional;
  sdk_ts_thread_options_approval_policy : sdk_ts_approval_mode S.optional;
  sdk_ts_thread_options_additional_directories : string list S.optional;
}

and sdk_ts_cyber_access_program =
| SdkTsCyberAccessProgram_Standard
| SdkTsCyberAccessProgram_DaybreakBlue
| SdkTsCyberAccessProgram_DaybreakRed

and sdk_ts_turn_options =
{
  sdk_ts_turn_options_cyber_access_program : sdk_ts_cyber_access_program S.optional;
  sdk_ts_turn_options_output_schema : Codex_json.t S.optional;
  sdk_ts_turn_options_tools : sdk_ts_function_tool list S.optional;
  sdk_ts_turn_options_signal : sdk_ts_abort_signal S.optional;
}

and sdk_py_approval_mode =
| SdkPyApprovalMode_DenyAll
| SdkPyApprovalMode_AutoReview

and sdk_py_goal_stream_closed =
sdk_py_error

and sdk_py_goal_operation_state =
{
  sdk_py_goal_operation_state_thread_id : string;
  sdk_py_goal_operation_state_logical_turn_id : string option;
  sdk_py_goal_operation_state_current_turn_id : string option;
  sdk_py_goal_operation_state_status : S.thread_goal_status option;
  sdk_py_goal_operation_state_started_turn : S.turn option;
  sdk_py_goal_operation_state_completed_turn : S.turn option;
  sdk_py_goal_operation_state_interrupted : bool;
  sdk_py_goal_operation_state_interrupt_requested : bool;
  sdk_py_goal_operation_state_cleared : bool;
  sdk_py_goal_operation_state_condition_ : Codex_json.t;
  sdk_py_goal_operation_state_notifications_ : Codex_json.t;
  sdk_py_goal_operation_state_failure_ : sdk_py_error option;
  sdk_py_goal_operation_state_finished_ : bool;
  sdk_py_goal_operation_state_turn_routing_active_ : bool;
}

and sdk_py_goal_stream_cursor =
{
  sdk_py_goal_stream_cursor_state : sdk_py_goal_operation_state;
  sdk_py_goal_stream_cursor_started : S.turn option;
  sdk_py_goal_stream_cursor_last_completed : S.turn_completed_notification option;
  sdk_py_goal_stream_cursor_failed_completion : S.turn_completed_notification option;
  sdk_py_goal_stream_cursor_status : S.thread_goal_status option;
  sdk_py_goal_stream_cursor_active : bool;
  sdk_py_goal_stream_cursor_cleared : bool;
}

and sdk_py_goal_notification_stream =
{
  sdk_py_goal_notification_stream_state : sdk_py_goal_operation_state;
  sdk_py_goal_notification_stream_next_notification : (unit -> sdk_py_notification);
  sdk_py_goal_notification_stream_unregister : (unit -> unit);
  sdk_py_goal_notification_stream_cancel_goal : (unit -> unit);
  sdk_py_goal_notification_stream_cursor_ : sdk_py_goal_stream_cursor;
  sdk_py_goal_notification_stream_pending_ : sdk_py_notification list;
  sdk_py_goal_notification_stream_closed_ : bool;
}

and sdk_py_async_goal_notification_stream =
{
  sdk_py_async_goal_notification_stream_state : sdk_py_goal_operation_state;
  sdk_py_async_goal_notification_stream_next_notification : (unit -> sdk_py_notification S.promise);
  sdk_py_async_goal_notification_stream_unregister : (unit -> unit);
  sdk_py_async_goal_notification_stream_cancel_goal : (unit -> unit S.promise);
  sdk_py_async_goal_notification_stream_cursor_ : sdk_py_goal_stream_cursor;
  sdk_py_async_goal_notification_stream_pending_ : sdk_py_notification list;
  sdk_py_async_goal_notification_stream_closed_ : bool;
}

and sdk_py_text_input =
{
  sdk_py_text_input_text : string;
}

and sdk_py_image_input =
{
  sdk_py_image_input_url : string;
}

and sdk_py_local_image_input =
{
  sdk_py_local_image_input_path : string;
}

and sdk_py_skill_input =
{
  sdk_py_skill_input_name : string;
  sdk_py_skill_input_path : string;
}

and sdk_py_mention_input =
{
  sdk_py_mention_input_name : string;
  sdk_py_mention_input_path : string;
}

and sdk_py_external_message =
{
  sdk_py_external_message_tool_name : string;
  sdk_py_external_message_content : sdk_py_external_message_content;
  sdk_py_external_message_namespace : string option;
}

and sdk_py_async_login_owner =
unit

and sdk_py_chatgpt_login_handle =
{
  sdk_py_chatgpt_login_handle_client_ : sdk_py_codex_client;
  sdk_py_chatgpt_login_handle_login_id : string;
  sdk_py_chatgpt_login_handle_auth_url : string;
}

and sdk_py_device_code_login_handle =
{
  sdk_py_device_code_login_handle_client_ : sdk_py_codex_client;
  sdk_py_device_code_login_handle_login_id : string;
  sdk_py_device_code_login_handle_verification_url : string;
  sdk_py_device_code_login_handle_user_code : string;
}

and sdk_py_async_chatgpt_login_handle =
{
  sdk_py_async_chatgpt_login_handle_codex_ : sdk_py_async_login_owner;
  sdk_py_async_chatgpt_login_handle_login_id : string;
  sdk_py_async_chatgpt_login_handle_auth_url : string;
}

and sdk_py_async_device_code_login_handle =
{
  sdk_py_async_device_code_login_handle_codex_ : sdk_py_async_login_owner;
  sdk_py_async_device_code_login_handle_login_id : string;
  sdk_py_async_device_code_login_handle_verification_url : string;
  sdk_py_async_device_code_login_handle_user_code : string;
}

and sdk_py_turn_state =
{
  sdk_py_turn_state_id : string;
  sdk_py_turn_state_thread_id : string option;
  sdk_py_turn_state_events : (string * sdk_py_notification_queue_item) list;
  sdk_py_turn_state_first_event : int64;
  sdk_py_turn_state_next_event : int64;
  sdk_py_turn_state_subscribers : (string * int64) list;
  sdk_py_turn_state_completed : bool;
}

and sdk_py_turn_subscription =
unit

and sdk_py_message_router =
unit

and 'a sdk_py_parsed_turn_result =
{
  sdk_py_parsed_turn_result_id : string;
  sdk_py_parsed_turn_result_status : S.turn_status;
  sdk_py_parsed_turn_result_error : S.turn_error option;
  sdk_py_parsed_turn_result_started_at : int64 option;
  sdk_py_parsed_turn_result_completed_at : int64 option;
  sdk_py_parsed_turn_result_duration_ms : int64 option;
  sdk_py_parsed_turn_result_final_response : string option;
  sdk_py_parsed_turn_result_items : S.thread_item list;
  sdk_py_parsed_turn_result_usage : S.thread_token_usage option;
  sdk_py_parsed_turn_result_parsed : 'a;
}

and sdk_py_output_parse_error =
sdk_py_error

and sdk_py_turn_result =
{
  sdk_py_turn_result_id : string;
  sdk_py_turn_result_status : S.turn_status;
  sdk_py_turn_result_error : S.turn_error option;
  sdk_py_turn_result_started_at : int64 option;
  sdk_py_turn_result_completed_at : int64 option;
  sdk_py_turn_result_duration_ms : int64 option;
  sdk_py_turn_result_final_response : string option;
  sdk_py_turn_result_items : S.thread_item list;
  sdk_py_turn_result_usage : S.thread_token_usage option;
}

and sdk_py_checkout_capabilities =
{
  sdk_py_checkout_capabilities_command : string list;
  sdk_py_checkout_capabilities_cwd : string option;
  sdk_py_checkout_capabilities_env : (string * string) list;
}

and sdk_py_sandbox =
| SdkPySandbox_ReadOnly
| SdkPySandbox_WorkspaceWrite
| SdkPySandbox_FullAccess

and sdk_py_codex =
unit

and sdk_py_async_codex =
unit

and sdk_py_thread =
{
  sdk_py_thread_client_ : sdk_py_codex_client;
  sdk_py_thread_id : string;
}

and sdk_py_async_thread =
{
  sdk_py_async_thread_codex_ : sdk_py_async_codex;
  sdk_py_async_thread_id : string;
}

and sdk_py_turn_handle =
{
  sdk_py_turn_handle_client_ : sdk_py_codex_client;
  sdk_py_turn_handle_thread_id : string;
  sdk_py_turn_handle_id : string;
  sdk_py_turn_handle_subscription_ : sdk_py_turn_subscription;
}

and sdk_py_async_turn_handle =
{
  sdk_py_async_turn_handle_codex_ : sdk_py_async_codex;
  sdk_py_async_turn_handle_thread_id : string;
  sdk_py_async_turn_handle_id : string;
  sdk_py_async_turn_handle_subscription_ : sdk_py_turn_subscription;
}

and sdk_py_async_codex_client =
unit

and sdk_py_thread_start_lock =
{
  sdk_py_thread_start_lock_lock : Codex_json.t;
  sdk_py_thread_start_lock_users : int64;
}

and sdk_py_codex_bin_resolver_ops =
{
  sdk_py_codex_bin_resolver_ops_installed_codex_path : (unit -> string);
  sdk_py_codex_bin_resolver_ops_path_exists : (string -> bool);
}

and sdk_py_codex_config =
{
  sdk_py_codex_config_codex_bin : string option;
  sdk_py_codex_config_launch_args_override : string list option;
  sdk_py_codex_config_config_overrides : string list;
  sdk_py_codex_config_cwd : string option;
  sdk_py_codex_config_env : ((string * string) list) option;
  sdk_py_codex_config_client_name : string;
  sdk_py_codex_config_client_title : string;
  sdk_py_codex_config_client_version : string;
  sdk_py_codex_config_experimental_api : bool;
}

and sdk_py_codex_client =
unit

and sdk_py_codex_error =
sdk_py_error

and sdk_py_json_rpc_error =
sdk_py_error

and sdk_py_transport_closed_error =
sdk_py_error

and sdk_py_codex_rpc_error =
sdk_py_error

and sdk_py_parse_error =
sdk_py_error

and sdk_py_invalid_request_error =
sdk_py_error

and sdk_py_method_not_found_error =
sdk_py_error

and sdk_py_invalid_params_error =
sdk_py_error

and sdk_py_internal_rpc_error =
sdk_py_error

and sdk_py_server_busy_error =
sdk_py_error

and sdk_py_retry_limit_exceeded_error =
sdk_py_error

and sdk_py_unknown_notification =
{
  sdk_py_unknown_notification_params : sdk_py_json_object;
}

and sdk_py_notification =
{
  sdk_py_notification_method_ : string;
  sdk_py_notification_payload : sdk_py_notification_payload;
}

and sdk_py_server_info =
{
  sdk_py_server_info_name : string option;
  sdk_py_server_info_version : string option;
}

and sdk_py_initialize_response =
{
  sdk_py_initialize_response_server_info : sdk_py_server_info option;
  sdk_py_initialize_response_user_agent : string option;
  sdk_py_initialize_response_platform_family : string option;
  sdk_py_initialize_response_platform_os : string option;
}

and sdk_py_input_item =
| SdkPyInputItem_TextInput of sdk_py_text_input
| SdkPyInputItem_ImageInput of sdk_py_image_input
| SdkPyInputItem_LocalImageInput of sdk_py_local_image_input
| SdkPyInputItem_SkillInput of sdk_py_skill_input
| SdkPyInputItem_MentionInput of sdk_py_mention_input

and sdk_py_input =
| SdkPyInput_List of sdk_py_input_item list
| SdkPyInput_InputItem of sdk_py_input_item

and sdk_py_run_input =
| SdkPyRunInput_Input of sdk_py_input
| SdkPyRunInput_Str of string
| SdkPyRunInput_ExternalMessage of sdk_py_external_message

and sdk_py_response_queue_item =
| SdkPyResponseQueueItem_JsonValue of sdk_py_json_value
| SdkPyResponseQueueItem_BaseException of sdk_py_error

and sdk_py_notification_queue_item =
| SdkPyNotificationQueueItem_Notification of sdk_py_notification
| SdkPyNotificationQueueItem_BaseException of sdk_py_error

and sdk_py_approval_handler =
(string -> sdk_py_json_object option -> sdk_py_json_object)

and sdk_py_json_scalar =
| SdkPyJsonScalar_Str of string
| SdkPyJsonScalar_Int of int64
| SdkPyJsonScalar_Float of float
| SdkPyJsonScalar_Bool of bool
| SdkPyJsonScalar_None

and sdk_py_json_value =
| SdkPyJsonValue_JsonScalar of sdk_py_json_scalar
| SdkPyJsonValue_Dict of ((string * sdk_py_json_value) list)
| SdkPyJsonValue_List of sdk_py_json_value list

and sdk_py_json_object =
(string * sdk_py_json_value) list

and sdk_py_notification_payload =
| SdkPyNotificationPayload_KnownNotificationPayload of sdk_py_known_notification_payload
| SdkPyNotificationPayload_RawResponseItemCompletedNotification of S.raw_response_item_completed_notification
| SdkPyNotificationPayload_UnknownNotification of sdk_py_unknown_notification

and sdk_ts_message_variant3_error =
{
  sdk_ts_message_variant3_error_message : string;
}

and sdk_ts_message_variant3 =
{
  sdk_ts_message_variant3_id : string;
  sdk_ts_message_variant3_error : sdk_ts_message_variant3_error;
}

and sdk_ts_message_variant4 =
{
  sdk_ts_message_variant4_id : string;
  sdk_ts_message_variant4_result : Codex_json.t;
}

and sdk_ts_thread_response_thread =
{
  sdk_ts_thread_response_thread_id : string;
}

and sdk_ts_thread_response_collaboration_mode =
{
  sdk_ts_thread_response_collaboration_mode_mode : string;
}

and sdk_ts_pending_call_output =
| SdkTsPendingCallOutput_FunctionCallOutput
| SdkTsPendingCallOutput_CustomToolCallOutput
| SdkTsPendingCallOutput_ToolSearchOutput

and sdk_ts_exec_item_variant2_type =
| SdkTsExecItemVariant2Type_CommandExecution

and sdk_ts_exec_item_variant2_status =
| SdkTsExecItemVariant2Status_Declined

and sdk_ts_exec_item_variant2 =
{
  sdk_ts_exec_item_variant2_id : string;
  sdk_ts_exec_item_variant2_type_ : sdk_ts_exec_item_variant2_type;
  sdk_ts_exec_item_variant2_command : string;
  sdk_ts_exec_item_variant2_aggregated_output : string;
  sdk_ts_exec_item_variant2_exit_code : S.ts_number S.optional;
  sdk_ts_exec_item_variant2_status : sdk_ts_exec_item_variant2_status;
}

and sdk_ts_exec_item_variant3_type =
| SdkTsExecItemVariant3Type_FileChange

and sdk_ts_exec_item_variant3_status =
| SdkTsExecItemVariant3Status_InProgress

and sdk_ts_exec_item_variant3 =
{
  sdk_ts_exec_item_variant3_id : string;
  sdk_ts_exec_item_variant3_type_ : sdk_ts_exec_item_variant3_type;
  sdk_ts_exec_item_variant3_changes : sdk_ts_file_update_change list;
  sdk_ts_exec_item_variant3_status : sdk_ts_exec_item_variant3_status;
}

and sdk_ts_turn_params_cyber_access_program =
| SdkTsTurnParamsCyberAccessProgram_Standard
| SdkTsTurnParamsCyberAccessProgram_DaybreakBlue
| SdkTsTurnParamsCyberAccessProgram_DaybreakRed

and sdk_ts_thread_started_event_type =
| SdkTsThreadStartedEventType_ThreadStarted

and sdk_ts_turn_started_event_type =
| SdkTsTurnStartedEventType_TurnStarted

and sdk_ts_turn_completed_event_type =
| SdkTsTurnCompletedEventType_TurnCompleted

and sdk_ts_turn_failed_event_type =
| SdkTsTurnFailedEventType_TurnFailed

and sdk_ts_item_started_event_type =
| SdkTsItemStartedEventType_ItemStarted

and sdk_ts_item_updated_event_type =
| SdkTsItemUpdatedEventType_ItemUpdated

and sdk_ts_item_completed_event_type =
| SdkTsItemCompletedEventType_ItemCompleted

and sdk_ts_thread_error_event_type =
| SdkTsThreadErrorEventType_Error

and sdk_ts_function_tool_execute_context =
{
  sdk_ts_function_tool_execute_context_call_id : string;
  sdk_ts_function_tool_execute_context_signal : sdk_ts_abort_signal;
}

and sdk_ts_function_tool_execute_return =
| SdkTsFunctionToolExecuteReturn_String of string
| SdkTsFunctionToolExecuteReturn_Variant2 of string S.promise

and sdk_ts_definition_type =
| SdkTsDefinitionType_Function

and sdk_ts_definition_defer_loading =
| SdkTsDefinitionDeferLoading_False

and sdk_ts_command_execution_item_type =
| SdkTsCommandExecutionItemType_CommandExecution

and sdk_ts_file_change_item_type =
| SdkTsFileChangeItemType_FileChange

and sdk_ts_mcp_annotations_audience_item =
| SdkTsMcpAnnotationsAudienceItem_User
| SdkTsMcpAnnotationsAudienceItem_Assistant

and sdk_ts_mcp_icon_theme =
| SdkTsMcpIconTheme_Light
| SdkTsMcpIconTheme_Dark

and sdk_ts_mcp_content_block_variant1_type =
| SdkTsMcpContentBlockVariant1Type_Text

and sdk_ts_mcp_content_block_variant1 =
{
  sdk_ts_mcp_content_block_variant1_annotations : sdk_ts_mcp_annotations S.optional S.optional;
  sdk_ts_mcp_content_block_variant1_meta_ : (((string * Codex_json.t) list) S.optional) S.optional;
  sdk_ts_mcp_content_block_variant1_type_ : sdk_ts_mcp_content_block_variant1_type;
  sdk_ts_mcp_content_block_variant1_text : string;
}

and sdk_ts_mcp_content_block_variant2_type =
| SdkTsMcpContentBlockVariant2Type_Image

and sdk_ts_mcp_content_block_variant2 =
{
  sdk_ts_mcp_content_block_variant2_annotations : sdk_ts_mcp_annotations S.optional S.optional;
  sdk_ts_mcp_content_block_variant2_meta_ : (((string * Codex_json.t) list) S.optional) S.optional;
  sdk_ts_mcp_content_block_variant2_type_ : sdk_ts_mcp_content_block_variant2_type;
  sdk_ts_mcp_content_block_variant2_data : string;
  sdk_ts_mcp_content_block_variant2_mime_type : string;
}

and sdk_ts_mcp_content_block_variant3_type =
| SdkTsMcpContentBlockVariant3Type_Audio

and sdk_ts_mcp_content_block_variant3 =
{
  sdk_ts_mcp_content_block_variant3_annotations : sdk_ts_mcp_annotations S.optional S.optional;
  sdk_ts_mcp_content_block_variant3_meta_ : (((string * Codex_json.t) list) S.optional) S.optional;
  sdk_ts_mcp_content_block_variant3_type_ : sdk_ts_mcp_content_block_variant3_type;
  sdk_ts_mcp_content_block_variant3_data : string;
  sdk_ts_mcp_content_block_variant3_mime_type : string;
}

and sdk_ts_mcp_content_block_variant4_type =
| SdkTsMcpContentBlockVariant4Type_Resource

and sdk_ts_mcp_content_block_variant4_resource_variant1 =
{
  sdk_ts_mcp_content_block_variant4_resource_variant1_uri : string;
  sdk_ts_mcp_content_block_variant4_resource_variant1_mime_type : string S.optional S.optional;
  sdk_ts_mcp_content_block_variant4_resource_variant1_meta_ : (((string * Codex_json.t) list) S.optional) S.optional;
  sdk_ts_mcp_content_block_variant4_resource_variant1_text : string;
}

and sdk_ts_mcp_content_block_variant4_resource_variant2 =
{
  sdk_ts_mcp_content_block_variant4_resource_variant2_uri : string;
  sdk_ts_mcp_content_block_variant4_resource_variant2_mime_type : string S.optional S.optional;
  sdk_ts_mcp_content_block_variant4_resource_variant2_meta_ : (((string * Codex_json.t) list) S.optional) S.optional;
  sdk_ts_mcp_content_block_variant4_resource_variant2_blob : string;
}

and sdk_ts_mcp_content_block_variant4_resource =
| SdkTsMcpContentBlockVariant4Resource_Variant1 of sdk_ts_mcp_content_block_variant4_resource_variant1
| SdkTsMcpContentBlockVariant4Resource_Variant2 of sdk_ts_mcp_content_block_variant4_resource_variant2

and sdk_ts_mcp_content_block_variant4 =
{
  sdk_ts_mcp_content_block_variant4_annotations : sdk_ts_mcp_annotations S.optional S.optional;
  sdk_ts_mcp_content_block_variant4_meta_ : (((string * Codex_json.t) list) S.optional) S.optional;
  sdk_ts_mcp_content_block_variant4_type_ : sdk_ts_mcp_content_block_variant4_type;
  sdk_ts_mcp_content_block_variant4_resource : sdk_ts_mcp_content_block_variant4_resource;
}

and sdk_ts_mcp_content_block_variant5_type =
| SdkTsMcpContentBlockVariant5Type_ResourceLink

and sdk_ts_mcp_content_block_variant5 =
{
  sdk_ts_mcp_content_block_variant5_annotations : sdk_ts_mcp_annotations S.optional S.optional;
  sdk_ts_mcp_content_block_variant5_meta_ : (((string * Codex_json.t) list) S.optional) S.optional;
  sdk_ts_mcp_content_block_variant5_type_ : sdk_ts_mcp_content_block_variant5_type;
  sdk_ts_mcp_content_block_variant5_uri : string;
  sdk_ts_mcp_content_block_variant5_name : string;
  sdk_ts_mcp_content_block_variant5_title : string S.optional S.optional;
  sdk_ts_mcp_content_block_variant5_description : string S.optional S.optional;
  sdk_ts_mcp_content_block_variant5_mime_type : string S.optional S.optional;
  sdk_ts_mcp_content_block_variant5_size : S.ts_number S.optional S.optional;
  sdk_ts_mcp_content_block_variant5_icons : sdk_ts_mcp_icon list S.optional S.optional;
}

and sdk_ts_mcp_tool_call_item_type =
| SdkTsMcpToolCallItemType_McpToolCall

and sdk_ts_mcp_tool_call_item_result =
{
  sdk_ts_mcp_tool_call_item_result_content : sdk_ts_mcp_content_block list;
  sdk_ts_mcp_tool_call_item_result_meta_ : Codex_json.t S.optional;
  sdk_ts_mcp_tool_call_item_result_structured_content : Codex_json.t;
}

and sdk_ts_mcp_tool_call_item_error =
{
  sdk_ts_mcp_tool_call_item_error_message : string;
}

and sdk_ts_tool_call_item_type =
| SdkTsToolCallItemType_ToolCall

and sdk_ts_collab_tool_call_item_type =
| SdkTsCollabToolCallItemType_CollabToolCall

and sdk_ts_collab_tool_call_item_tool =
| SdkTsCollabToolCallItemTool_SpawnAgent
| SdkTsCollabToolCallItemTool_SendInput
| SdkTsCollabToolCallItemTool_Wait
| SdkTsCollabToolCallItemTool_CloseAgent
| SdkTsCollabToolCallItemTool_SendMessage
| SdkTsCollabToolCallItemTool_FollowupTask
| SdkTsCollabToolCallItemTool_InterruptAgent
| SdkTsCollabToolCallItemTool_ListAgents

and sdk_ts_collab_tool_call_item_agents_states_value_status =
| SdkTsCollabToolCallItemAgentsStatesValueStatus_PendingInit
| SdkTsCollabToolCallItemAgentsStatesValueStatus_Running
| SdkTsCollabToolCallItemAgentsStatesValueStatus_Interrupted
| SdkTsCollabToolCallItemAgentsStatesValueStatus_Completed
| SdkTsCollabToolCallItemAgentsStatesValueStatus_Errored
| SdkTsCollabToolCallItemAgentsStatesValueStatus_Shutdown
| SdkTsCollabToolCallItemAgentsStatesValueStatus_NotFound

and sdk_ts_collab_tool_call_item_agents_states_value =
{
  sdk_ts_collab_tool_call_item_agents_states_value_status : sdk_ts_collab_tool_call_item_agents_states_value_status;
  sdk_ts_collab_tool_call_item_agents_states_value_message : string option;
}

and sdk_ts_collab_tool_call_item_status =
| SdkTsCollabToolCallItemStatus_InProgress
| SdkTsCollabToolCallItemStatus_Completed
| SdkTsCollabToolCallItemStatus_Failed
| SdkTsCollabToolCallItemStatus_Interrupted

and sdk_ts_function_call_output_item_type =
| SdkTsFunctionCallOutputItemType_FunctionCallOutput

and sdk_ts_agent_message_item_type =
| SdkTsAgentMessageItemType_AgentMessage

and sdk_ts_reasoning_item_type =
| SdkTsReasoningItemType_Reasoning

and sdk_ts_web_search_item_type =
| SdkTsWebSearchItemType_WebSearch

and sdk_ts_error_item_type =
| SdkTsErrorItemType_Error

and sdk_ts_error_item_severity =
| SdkTsErrorItemSeverity_Warning

and sdk_ts_todo_list_item_type =
| SdkTsTodoListItemType_TodoList

and sdk_ts_thread_item_hook_prompt_type =
| SdkTsThreadItemHookPromptType_HookPrompt

and sdk_ts_thread_item_hook_prompt =
{
  sdk_ts_thread_item_hook_prompt_id : string;
  sdk_ts_thread_item_hook_prompt_type_ : sdk_ts_thread_item_hook_prompt_type;
}

and sdk_ts_thread_item_sub_agent_activity_type =
| SdkTsThreadItemSubAgentActivityType_SubAgentActivity

and sdk_ts_thread_item_sub_agent_activity_kind =
| SdkTsThreadItemSubAgentActivityKind_Interacted
| SdkTsThreadItemSubAgentActivityKind_Interrupted
| SdkTsThreadItemSubAgentActivityKind_Completed

and sdk_ts_thread_item_sub_agent_activity =
{
  sdk_ts_thread_item_sub_agent_activity_id : string;
  sdk_ts_thread_item_sub_agent_activity_type_ : sdk_ts_thread_item_sub_agent_activity_type;
  sdk_ts_thread_item_sub_agent_activity_kind : sdk_ts_thread_item_sub_agent_activity_kind;
}

and sdk_ts_user_input_text_type =
| SdkTsUserInputTextType_Text

and sdk_ts_user_input_text =
{
  sdk_ts_user_input_text_type_ : sdk_ts_user_input_text_type;
  sdk_ts_user_input_text_text : string;
}

and sdk_ts_user_input_local_image_type =
| SdkTsUserInputLocalImageType_LocalImage

and sdk_ts_user_input_local_image =
{
  sdk_ts_user_input_local_image_type_ : sdk_ts_user_input_local_image_type;
  sdk_ts_user_input_local_image_path : string;
}

and sdk_py_external_message_content_variant_item =
| SdkPyExternalMessageContentVariantItem_JsonObject of sdk_py_json_object
| SdkPyExternalMessageContentVariantItem_FunctionCallOutputContentItem of S.function_call_output_content_item

and sdk_py_external_message_content =
| SdkPyExternalMessageContent_Str of string
| SdkPyExternalMessageContent_Sequence of sdk_py_external_message_content_variant_item list

and sdk_py_error =
| SdkPyError_GoalStreamClosed of string
| SdkPyError_OutputParseError of string
| SdkPyError_CodexError of string
| SdkPyError_JsonRpcError of sdk_py_json_rpc_error_fields
| SdkPyError_TransportClosedError of string
| SdkPyError_CodexRpcError of sdk_py_json_rpc_error_fields
| SdkPyError_ParseError of sdk_py_json_rpc_error_fields
| SdkPyError_InvalidRequestError of sdk_py_json_rpc_error_fields
| SdkPyError_MethodNotFoundError of sdk_py_json_rpc_error_fields
| SdkPyError_InvalidParamsError of sdk_py_json_rpc_error_fields
| SdkPyError_InternalRpcError of sdk_py_json_rpc_error_fields
| SdkPyError_ServerBusyError of sdk_py_json_rpc_error_fields
| SdkPyError_RetryLimitExceededError of sdk_py_json_rpc_error_fields

and sdk_py_known_notification_payload =
| SdkPyKnownNotificationPayload_AccountLoginCompletedNotification of S.account_login_completed_notification
| SdkPyKnownNotificationPayload_AccountRateLimitsUpdatedNotification of S.account_rate_limits_updated_notification
| SdkPyKnownNotificationPayload_AccountUpdatedNotification of S.account_updated_notification
| SdkPyKnownNotificationPayload_AgentMessageDeltaNotification of S.agent_message_delta_notification
| SdkPyKnownNotificationPayload_AppListUpdatedNotification of S.app_list_updated_notification
| SdkPyKnownNotificationPayload_AuthRecoveryNotification of S.auth_recovery_notification
| SdkPyKnownNotificationPayload_CommandExecOutputDeltaNotification of S.command_exec_output_delta_notification
| SdkPyKnownNotificationPayload_CommandExecutionOutputDeltaNotification of S.command_execution_output_delta_notification
| SdkPyKnownNotificationPayload_ConfigWarningNotification of S.config_warning_notification
| SdkPyKnownNotificationPayload_ContextCompactedNotification of S.context_compacted_notification
| SdkPyKnownNotificationPayload_DeprecationNoticeNotification of S.deprecation_notice_notification
| SdkPyKnownNotificationPayload_EnvironmentConnectionNotification of S.environment_connection_notification
| SdkPyKnownNotificationPayload_ErrorNotification of S.error_notification
| SdkPyKnownNotificationPayload_ExternalAgentConfigImportCompletedNotification of S.external_agent_config_import_completed_notification
| SdkPyKnownNotificationPayload_ExternalAgentConfigImportProgressNotification of S.external_agent_config_import_progress_notification
| SdkPyKnownNotificationPayload_FileChangeOutputDeltaNotification of S.file_change_output_delta_notification
| SdkPyKnownNotificationPayload_FileChangePatchUpdatedNotification of S.file_change_patch_updated_notification
| SdkPyKnownNotificationPayload_FsChangedNotification of S.fs_changed_notification
| SdkPyKnownNotificationPayload_FuzzyFileSearchSessionCompletedNotification of S.fuzzy_file_search_session_completed_notification
| SdkPyKnownNotificationPayload_FuzzyFileSearchSessionUpdatedNotification of S.fuzzy_file_search_session_updated_notification
| SdkPyKnownNotificationPayload_GatewayOAuthChangedNotification of S.gateway_o_auth_changed_notification
| SdkPyKnownNotificationPayload_GuardianWarningNotification of S.guardian_warning_notification
| SdkPyKnownNotificationPayload_HookCompletedNotification of S.hook_completed_notification
| SdkPyKnownNotificationPayload_HookStartedNotification of S.hook_started_notification
| SdkPyKnownNotificationPayload_ItemCompletedNotification of S.item_completed_notification
| SdkPyKnownNotificationPayload_ItemGuardianApprovalReviewCompletedNotification of S.item_guardian_approval_review_completed_notification
| SdkPyKnownNotificationPayload_ItemGuardianApprovalReviewStartedNotification of S.item_guardian_approval_review_started_notification
| SdkPyKnownNotificationPayload_ItemStartedNotification of S.item_started_notification
| SdkPyKnownNotificationPayload_McpServerEventStreamNotification of S.mcp_server_event_stream_notification
| SdkPyKnownNotificationPayload_McpServerOauthLoginCompletedNotification of S.mcp_server_oauth_login_completed_notification
| SdkPyKnownNotificationPayload_McpServerStatusUpdatedNotification of S.mcp_server_status_updated_notification
| SdkPyKnownNotificationPayload_McpToolCallProgressNotification of S.mcp_tool_call_progress_notification
| SdkPyKnownNotificationPayload_ModelReroutedNotification of S.model_rerouted_notification
| SdkPyKnownNotificationPayload_ModelSafetyBufferingUpdatedNotification of S.model_safety_buffering_updated_notification
| SdkPyKnownNotificationPayload_ModelVerificationNotification of S.model_verification_notification
| SdkPyKnownNotificationPayload_PlanDeltaNotification of S.plan_delta_notification
| SdkPyKnownNotificationPayload_ProcessExitedNotification of S.process_exited_notification
| SdkPyKnownNotificationPayload_ProcessOutputDeltaNotification of S.process_output_delta_notification
| SdkPyKnownNotificationPayload_ProjectChangedNotification of S.project_changed_notification
| SdkPyKnownNotificationPayload_ReasoningSummaryPartAddedNotification of S.reasoning_summary_part_added_notification
| SdkPyKnownNotificationPayload_ReasoningSummaryTextDeltaNotification of S.reasoning_summary_text_delta_notification
| SdkPyKnownNotificationPayload_ReasoningTextDeltaNotification of S.reasoning_text_delta_notification
| SdkPyKnownNotificationPayload_RemoteControlStatusChangedNotification of S.remote_control_status_changed_notification
| SdkPyKnownNotificationPayload_ServerRequestResolvedNotification of S.server_request_resolved_notification
| SdkPyKnownNotificationPayload_SkillsChangedNotification of S.skills_changed_notification
| SdkPyKnownNotificationPayload_StrictReviewRequiredNotification of S.strict_review_required_notification
| SdkPyKnownNotificationPayload_TerminalInteractionNotification of S.terminal_interaction_notification
| SdkPyKnownNotificationPayload_ThreadArchivedNotification of S.thread_archived_notification
| SdkPyKnownNotificationPayload_ThreadAttachmentUpdatedNotification of S.thread_attachment_updated_notification
| SdkPyKnownNotificationPayload_ThreadClosedNotification of S.thread_closed_notification
| SdkPyKnownNotificationPayload_ThreadDeletedNotification of S.thread_deleted_notification
| SdkPyKnownNotificationPayload_ThreadGoalClearedNotification of S.thread_goal_cleared_notification
| SdkPyKnownNotificationPayload_ThreadGoalUpdatedNotification of S.thread_goal_updated_notification
| SdkPyKnownNotificationPayload_ThreadNameUpdatedNotification of S.thread_name_updated_notification
| SdkPyKnownNotificationPayload_ThreadPredictionUpdatedNotification of S.thread_prediction_updated_notification
| SdkPyKnownNotificationPayload_ThreadProjectUpdatedNotification of S.thread_project_updated_notification
| SdkPyKnownNotificationPayload_ThreadQueueChangedNotification of S.thread_queue_changed_notification
| SdkPyKnownNotificationPayload_ThreadReadStateChangedNotification of S.thread_read_state_changed_notification
| SdkPyKnownNotificationPayload_ThreadRealtimeClosedNotification of S.thread_realtime_closed_notification
| SdkPyKnownNotificationPayload_ThreadRealtimeErrorNotification of S.thread_realtime_error_notification
| SdkPyKnownNotificationPayload_ThreadRealtimeItemAddedNotification of S.thread_realtime_item_added_notification
| SdkPyKnownNotificationPayload_ThreadRealtimeItemCompletedNotification of S.thread_realtime_item_completed_notification
| SdkPyKnownNotificationPayload_ThreadRealtimeItemStartedNotification of S.thread_realtime_item_started_notification
| SdkPyKnownNotificationPayload_ThreadRealtimeItemTranscriptDeltaNotification of S.thread_realtime_item_transcript_delta_notification
| SdkPyKnownNotificationPayload_ThreadRealtimeOutputAudioDeltaNotification of S.thread_realtime_output_audio_delta_notification
| SdkPyKnownNotificationPayload_ThreadRealtimeSdpNotification of S.thread_realtime_sdp_notification
| SdkPyKnownNotificationPayload_ThreadRealtimeStartedNotification of S.thread_realtime_started_notification
| SdkPyKnownNotificationPayload_ThreadRealtimeTranscriptDeltaNotification of S.thread_realtime_transcript_delta_notification
| SdkPyKnownNotificationPayload_ThreadRealtimeTranscriptDoneNotification of S.thread_realtime_transcript_done_notification
| SdkPyKnownNotificationPayload_ThreadRevertedNotification of S.thread_reverted_notification
| SdkPyKnownNotificationPayload_ThreadSampleTextDeltaNotification of S.thread_sample_text_delta_notification
| SdkPyKnownNotificationPayload_ThreadSearchPartialNotification of S.thread_search_partial_notification
| SdkPyKnownNotificationPayload_ThreadSectionChangedNotification of S.thread_section_changed_notification
| SdkPyKnownNotificationPayload_ThreadSettingsUpdatedNotification of S.thread_settings_updated_notification
| SdkPyKnownNotificationPayload_ThreadStartedNotification of S.thread_started_notification
| SdkPyKnownNotificationPayload_ThreadStatusChangedNotification of S.thread_status_changed_notification
| SdkPyKnownNotificationPayload_ThreadTokenUsageUpdatedNotification of S.thread_token_usage_updated_notification
| SdkPyKnownNotificationPayload_ThreadUnarchivedNotification of S.thread_unarchived_notification
| SdkPyKnownNotificationPayload_TurnCompletedNotification of S.turn_completed_notification
| SdkPyKnownNotificationPayload_TurnDiffUpdatedNotification of S.turn_diff_updated_notification
| SdkPyKnownNotificationPayload_TurnModerationMetadataNotification of S.turn_moderation_metadata_notification
| SdkPyKnownNotificationPayload_TurnPlanUpdatedNotification of S.turn_plan_updated_notification
| SdkPyKnownNotificationPayload_TurnStartedNotification of S.turn_started_notification
| SdkPyKnownNotificationPayload_WarningNotification of S.warning_notification
| SdkPyKnownNotificationPayload_WindowsSandboxSetupCompletedNotification of S.windows_sandbox_setup_completed_notification
| SdkPyKnownNotificationPayload_WindowsWorldWritableWarningNotification of S.windows_world_writable_warning_notification


(* ---------- literal-union / enum wire mapping ---------- *)

let sdk_ts_pending_call_output_to_wire = function
  | SdkTsPendingCallOutput_FunctionCallOutput -> "function_call_output"
  | SdkTsPendingCallOutput_CustomToolCallOutput -> "custom_tool_call_output"
  | SdkTsPendingCallOutput_ToolSearchOutput -> "tool_search_output"
let sdk_ts_pending_call_output_of_wire = function
  | "function_call_output" -> Some SdkTsPendingCallOutput_FunctionCallOutput
  | "custom_tool_call_output" -> Some SdkTsPendingCallOutput_CustomToolCallOutput
  | "tool_search_output" -> Some SdkTsPendingCallOutput_ToolSearchOutput
  | _ -> None

let sdk_ts_turn_params_cyber_access_program_to_wire = function
  | SdkTsTurnParamsCyberAccessProgram_Standard -> "standard"
  | SdkTsTurnParamsCyberAccessProgram_DaybreakBlue -> "daybreakBlue"
  | SdkTsTurnParamsCyberAccessProgram_DaybreakRed -> "daybreakRed"
let sdk_ts_turn_params_cyber_access_program_of_wire = function
  | "standard" -> Some SdkTsTurnParamsCyberAccessProgram_Standard
  | "daybreakBlue" -> Some SdkTsTurnParamsCyberAccessProgram_DaybreakBlue
  | "daybreakRed" -> Some SdkTsTurnParamsCyberAccessProgram_DaybreakRed
  | _ -> None

let sdk_ts_command_execution_status_to_wire = function
  | SdkTsCommandExecutionStatus_InProgress -> "in_progress"
  | SdkTsCommandExecutionStatus_Completed -> "completed"
  | SdkTsCommandExecutionStatus_Failed -> "failed"
let sdk_ts_command_execution_status_of_wire = function
  | "in_progress" -> Some SdkTsCommandExecutionStatus_InProgress
  | "completed" -> Some SdkTsCommandExecutionStatus_Completed
  | "failed" -> Some SdkTsCommandExecutionStatus_Failed
  | _ -> None

let sdk_ts_patch_change_kind_to_wire = function
  | SdkTsPatchChangeKind_Add -> "add"
  | SdkTsPatchChangeKind_Delete -> "delete"
  | SdkTsPatchChangeKind_Update -> "update"
let sdk_ts_patch_change_kind_of_wire = function
  | "add" -> Some SdkTsPatchChangeKind_Add
  | "delete" -> Some SdkTsPatchChangeKind_Delete
  | "update" -> Some SdkTsPatchChangeKind_Update
  | _ -> None

let sdk_ts_patch_apply_status_to_wire = function
  | SdkTsPatchApplyStatus_Completed -> "completed"
  | SdkTsPatchApplyStatus_Failed -> "failed"
let sdk_ts_patch_apply_status_of_wire = function
  | "completed" -> Some SdkTsPatchApplyStatus_Completed
  | "failed" -> Some SdkTsPatchApplyStatus_Failed
  | _ -> None

let sdk_ts_mcp_tool_call_status_to_wire = function
  | SdkTsMcpToolCallStatus_InProgress -> "in_progress"
  | SdkTsMcpToolCallStatus_Completed -> "completed"
  | SdkTsMcpToolCallStatus_Failed -> "failed"
let sdk_ts_mcp_tool_call_status_of_wire = function
  | "in_progress" -> Some SdkTsMcpToolCallStatus_InProgress
  | "completed" -> Some SdkTsMcpToolCallStatus_Completed
  | "failed" -> Some SdkTsMcpToolCallStatus_Failed
  | _ -> None

let sdk_ts_mcp_annotations_audience_item_to_wire = function
  | SdkTsMcpAnnotationsAudienceItem_User -> "user"
  | SdkTsMcpAnnotationsAudienceItem_Assistant -> "assistant"
let sdk_ts_mcp_annotations_audience_item_of_wire = function
  | "user" -> Some SdkTsMcpAnnotationsAudienceItem_User
  | "assistant" -> Some SdkTsMcpAnnotationsAudienceItem_Assistant
  | _ -> None

let sdk_ts_mcp_icon_theme_to_wire = function
  | SdkTsMcpIconTheme_Light -> "light"
  | SdkTsMcpIconTheme_Dark -> "dark"
let sdk_ts_mcp_icon_theme_of_wire = function
  | "light" -> Some SdkTsMcpIconTheme_Light
  | "dark" -> Some SdkTsMcpIconTheme_Dark
  | _ -> None

let sdk_ts_collab_tool_call_item_tool_to_wire = function
  | SdkTsCollabToolCallItemTool_SpawnAgent -> "spawn_agent"
  | SdkTsCollabToolCallItemTool_SendInput -> "send_input"
  | SdkTsCollabToolCallItemTool_Wait -> "wait"
  | SdkTsCollabToolCallItemTool_CloseAgent -> "close_agent"
  | SdkTsCollabToolCallItemTool_SendMessage -> "send_message"
  | SdkTsCollabToolCallItemTool_FollowupTask -> "followup_task"
  | SdkTsCollabToolCallItemTool_InterruptAgent -> "interrupt_agent"
  | SdkTsCollabToolCallItemTool_ListAgents -> "list_agents"
let sdk_ts_collab_tool_call_item_tool_of_wire = function
  | "spawn_agent" -> Some SdkTsCollabToolCallItemTool_SpawnAgent
  | "send_input" -> Some SdkTsCollabToolCallItemTool_SendInput
  | "wait" -> Some SdkTsCollabToolCallItemTool_Wait
  | "close_agent" -> Some SdkTsCollabToolCallItemTool_CloseAgent
  | "send_message" -> Some SdkTsCollabToolCallItemTool_SendMessage
  | "followup_task" -> Some SdkTsCollabToolCallItemTool_FollowupTask
  | "interrupt_agent" -> Some SdkTsCollabToolCallItemTool_InterruptAgent
  | "list_agents" -> Some SdkTsCollabToolCallItemTool_ListAgents
  | _ -> None

let sdk_ts_collab_tool_call_item_agents_states_value_status_to_wire = function
  | SdkTsCollabToolCallItemAgentsStatesValueStatus_PendingInit -> "pending_init"
  | SdkTsCollabToolCallItemAgentsStatesValueStatus_Running -> "running"
  | SdkTsCollabToolCallItemAgentsStatesValueStatus_Interrupted -> "interrupted"
  | SdkTsCollabToolCallItemAgentsStatesValueStatus_Completed -> "completed"
  | SdkTsCollabToolCallItemAgentsStatesValueStatus_Errored -> "errored"
  | SdkTsCollabToolCallItemAgentsStatesValueStatus_Shutdown -> "shutdown"
  | SdkTsCollabToolCallItemAgentsStatesValueStatus_NotFound -> "not_found"
let sdk_ts_collab_tool_call_item_agents_states_value_status_of_wire = function
  | "pending_init" -> Some SdkTsCollabToolCallItemAgentsStatesValueStatus_PendingInit
  | "running" -> Some SdkTsCollabToolCallItemAgentsStatesValueStatus_Running
  | "interrupted" -> Some SdkTsCollabToolCallItemAgentsStatesValueStatus_Interrupted
  | "completed" -> Some SdkTsCollabToolCallItemAgentsStatesValueStatus_Completed
  | "errored" -> Some SdkTsCollabToolCallItemAgentsStatesValueStatus_Errored
  | "shutdown" -> Some SdkTsCollabToolCallItemAgentsStatesValueStatus_Shutdown
  | "not_found" -> Some SdkTsCollabToolCallItemAgentsStatesValueStatus_NotFound
  | _ -> None

let sdk_ts_collab_tool_call_item_status_to_wire = function
  | SdkTsCollabToolCallItemStatus_InProgress -> "in_progress"
  | SdkTsCollabToolCallItemStatus_Completed -> "completed"
  | SdkTsCollabToolCallItemStatus_Failed -> "failed"
  | SdkTsCollabToolCallItemStatus_Interrupted -> "interrupted"
let sdk_ts_collab_tool_call_item_status_of_wire = function
  | "in_progress" -> Some SdkTsCollabToolCallItemStatus_InProgress
  | "completed" -> Some SdkTsCollabToolCallItemStatus_Completed
  | "failed" -> Some SdkTsCollabToolCallItemStatus_Failed
  | "interrupted" -> Some SdkTsCollabToolCallItemStatus_Interrupted
  | _ -> None

let sdk_ts_message_phase_to_wire = function
  | SdkTsMessagePhase_Commentary -> "commentary"
  | SdkTsMessagePhase_PartialAnswer -> "partial_answer"
  | SdkTsMessagePhase_FinalAnswer -> "final_answer"
let sdk_ts_message_phase_of_wire = function
  | "commentary" -> Some SdkTsMessagePhase_Commentary
  | "partial_answer" -> Some SdkTsMessagePhase_PartialAnswer
  | "final_answer" -> Some SdkTsMessagePhase_FinalAnswer
  | _ -> None

let sdk_ts_thread_item_sub_agent_activity_kind_to_wire = function
  | SdkTsThreadItemSubAgentActivityKind_Interacted -> "interacted"
  | SdkTsThreadItemSubAgentActivityKind_Interrupted -> "interrupted"
  | SdkTsThreadItemSubAgentActivityKind_Completed -> "completed"
let sdk_ts_thread_item_sub_agent_activity_kind_of_wire = function
  | "interacted" -> Some SdkTsThreadItemSubAgentActivityKind_Interacted
  | "interrupted" -> Some SdkTsThreadItemSubAgentActivityKind_Interrupted
  | "completed" -> Some SdkTsThreadItemSubAgentActivityKind_Completed
  | _ -> None

let sdk_ts_approval_mode_to_wire = function
  | SdkTsApprovalMode_Never -> "never"
  | SdkTsApprovalMode_OnRequest -> "on-request"
  | SdkTsApprovalMode_OnFailure -> "on-failure"
  | SdkTsApprovalMode_Untrusted -> "untrusted"
let sdk_ts_approval_mode_of_wire = function
  | "never" -> Some SdkTsApprovalMode_Never
  | "on-request" -> Some SdkTsApprovalMode_OnRequest
  | "on-failure" -> Some SdkTsApprovalMode_OnFailure
  | "untrusted" -> Some SdkTsApprovalMode_Untrusted
  | _ -> None

let sdk_ts_sandbox_mode_to_wire = function
  | SdkTsSandboxMode_ReadOnly -> "read-only"
  | SdkTsSandboxMode_WorkspaceWrite -> "workspace-write"
  | SdkTsSandboxMode_DangerFullAccess -> "danger-full-access"
let sdk_ts_sandbox_mode_of_wire = function
  | "read-only" -> Some SdkTsSandboxMode_ReadOnly
  | "workspace-write" -> Some SdkTsSandboxMode_WorkspaceWrite
  | "danger-full-access" -> Some SdkTsSandboxMode_DangerFullAccess
  | _ -> None

let sdk_ts_model_reasoning_effort_to_wire = function
  | SdkTsModelReasoningEffort_Minimal -> "minimal"
  | SdkTsModelReasoningEffort_Low -> "low"
  | SdkTsModelReasoningEffort_Medium -> "medium"
  | SdkTsModelReasoningEffort_High -> "high"
  | SdkTsModelReasoningEffort_Xhigh -> "xhigh"
  | SdkTsModelReasoningEffort_Max -> "max"
  | SdkTsModelReasoningEffort_Ultra -> "ultra"
  | SdkTsModelReasoningEffort_Persistent -> "persistent"
let sdk_ts_model_reasoning_effort_of_wire = function
  | "minimal" -> Some SdkTsModelReasoningEffort_Minimal
  | "low" -> Some SdkTsModelReasoningEffort_Low
  | "medium" -> Some SdkTsModelReasoningEffort_Medium
  | "high" -> Some SdkTsModelReasoningEffort_High
  | "xhigh" -> Some SdkTsModelReasoningEffort_Xhigh
  | "max" -> Some SdkTsModelReasoningEffort_Max
  | "ultra" -> Some SdkTsModelReasoningEffort_Ultra
  | "persistent" -> Some SdkTsModelReasoningEffort_Persistent
  | _ -> None

let sdk_ts_web_search_mode_to_wire = function
  | SdkTsWebSearchMode_Disabled -> "disabled"
  | SdkTsWebSearchMode_Cached -> "cached"
  | SdkTsWebSearchMode_Indexed -> "indexed"
  | SdkTsWebSearchMode_Live -> "live"
let sdk_ts_web_search_mode_of_wire = function
  | "disabled" -> Some SdkTsWebSearchMode_Disabled
  | "cached" -> Some SdkTsWebSearchMode_Cached
  | "indexed" -> Some SdkTsWebSearchMode_Indexed
  | "live" -> Some SdkTsWebSearchMode_Live
  | _ -> None

let sdk_ts_cyber_access_program_to_wire = function
  | SdkTsCyberAccessProgram_Standard -> "standard"
  | SdkTsCyberAccessProgram_DaybreakBlue -> "daybreak_blue"
  | SdkTsCyberAccessProgram_DaybreakRed -> "daybreak_red"
let sdk_ts_cyber_access_program_of_wire = function
  | "standard" -> Some SdkTsCyberAccessProgram_Standard
  | "daybreak_blue" -> Some SdkTsCyberAccessProgram_DaybreakBlue
  | "daybreak_red" -> Some SdkTsCyberAccessProgram_DaybreakRed
  | _ -> None

let sdk_py_approval_mode_to_wire = function
  | SdkPyApprovalMode_DenyAll -> "deny_all"
  | SdkPyApprovalMode_AutoReview -> "auto_review"
let sdk_py_approval_mode_of_wire = function
  | "deny_all" -> Some SdkPyApprovalMode_DenyAll
  | "auto_review" -> Some SdkPyApprovalMode_AutoReview
  | _ -> None

let sdk_py_sandbox_to_wire = function
  | SdkPySandbox_ReadOnly -> "read-only"
  | SdkPySandbox_WorkspaceWrite -> "workspace-write"
  | SdkPySandbox_FullAccess -> "full-access"
let sdk_py_sandbox_of_wire = function
  | "read-only" -> Some SdkPySandbox_ReadOnly
  | "workspace-write" -> Some SdkPySandbox_WorkspaceWrite
  | "full-access" -> Some SdkPySandbox_FullAccess
  | _ -> None


(* ---------- mapping tables ---------- *)

type sdk_type_mapping = {
  side : string; (* "typescript" | "python" *)
  name : string;
  file : string;
  exported : bool;
  ocaml_name : string;
  kind : string;
  detail : string;
}

type sdk_field_mapping = {
  owner : string;
  field : string;
  ocaml_field : string;
  field_type : string;
  default : string option;
}

let type_mappings : sdk_type_mapping list = [
  { side = "typescript"; name = "Message"; file = "sdk/typescript/src/appServer.ts"; exported = false; ocaml_name = "sdk_ts_message"; kind = "type_alias"; detail = "ServerRequest | ServerNotification | { id: string, error: { message: string } } | { id: string, result: unknown }" };
  { side = "typescript"; name = "ThreadResponse"; file = "sdk/typescript/src/appServer.ts"; exported = false; ocaml_name = "sdk_ts_thread_response"; kind = "type_alias"; detail = "{ thread: { id: string }, sandbox: SandboxPolicy, runtimeWorkspaceRoots?: string[], collaborationMode?: { mode: string } | null }" };
  { side = "typescript"; name = "ToolCall"; file = "sdk/typescript/src/appServer.ts"; exported = false; ocaml_name = "sdk_ts_tool_call"; kind = "type_alias"; detail = "Extract<ServerRequest, { method: \"item/tool/call\" }>" };
  { side = "typescript"; name = "PendingCall"; file = "sdk/typescript/src/appServerEvents.ts"; exported = false; ocaml_name = "sdk_ts_pending_call"; kind = "type_alias"; detail = "{ output: \"function_call_output\" | \"custom_tool_call_output\" | \"tool_search_output\", callId: string, tool: string, startedId?: string }" };
  { side = "typescript"; name = "ExecItem"; file = "sdk/typescript/src/appServerEvents.ts"; exported = false; ocaml_name = "sdk_ts_exec_item"; kind = "type_alias"; detail = "ThreadItem | Omit<CommandExecutionItem, \"status\"> & { status: \"declined\" } | Omit<FileChangeItem, \"status\"> & { status: \"in_progress\" }" };
  { side = "typescript"; name = "TurnParams"; file = "sdk/typescript/src/appServerOptions.ts"; exported = false; ocaml_name = "sdk_ts_turn_params"; kind = "type_alias"; detail = "Omit<TurnStartParams, \"threadId\"> & { cyberAccessProgram?: ('index_access_keyof', ('typeof', 'cyberPrograms'), ('typeof', 'cyberPrograms')), runtimeWorkspaceRoots?: string[] }" };
  { side = "typescript"; name = "Request"; file = "sdk/typescript/src/appServerResume.ts"; exported = false; ocaml_name = "sdk_ts_request"; kind = "type_alias"; detail = "(method: string, params: unknown) => Promise<unknown>" };
  { side = "typescript"; name = "CodexPathResolution"; file = "sdk/typescript/src/cli.ts"; exported = false; ocaml_name = "sdk_ts_codex_path_resolution"; kind = "type_alias"; detail = "{ executablePath: string, pathDirs: string[] }" };
  { side = "typescript"; name = "CodexConfigValue"; file = "sdk/typescript/src/codexOptions.ts"; exported = true; ocaml_name = "sdk_ts_codex_config_value"; kind = "type_alias"; detail = "string | number | boolean | CodexConfigValue[] | CodexConfigObject" };
  { side = "typescript"; name = "CodexConfigObject"; file = "sdk/typescript/src/codexOptions.ts"; exported = true; ocaml_name = "sdk_ts_codex_config_object"; kind = "type_alias"; detail = "{ [key in string]: CodexConfigValue }" };
  { side = "typescript"; name = "CodexOptions"; file = "sdk/typescript/src/codexOptions.ts"; exported = true; ocaml_name = "sdk_ts_codex_options"; kind = "type_alias"; detail = "{ codexPathOverride?: string, baseUrl?: string, apiKey?: string, config?: CodexConfigObject, configOverrides?: string[], env?: Record<string, string> }" };
  { side = "typescript"; name = "ThreadStartedEvent"; file = "sdk/typescript/src/events.ts"; exported = true; ocaml_name = "sdk_ts_thread_started_event"; kind = "type_alias"; detail = "{ type: \"thread.started\", thread_id: string }" };
  { side = "typescript"; name = "TurnStartedEvent"; file = "sdk/typescript/src/events.ts"; exported = true; ocaml_name = "sdk_ts_turn_started_event"; kind = "type_alias"; detail = "{ type: \"turn.started\" }" };
  { side = "typescript"; name = "Usage"; file = "sdk/typescript/src/events.ts"; exported = true; ocaml_name = "sdk_ts_usage"; kind = "type_alias"; detail = "{ input_tokens: number, cached_input_tokens: number, cache_write_input_tokens: number, output_tokens: number, reasoning_output_tokens: number }" };
  { side = "typescript"; name = "TurnCompletedEvent"; file = "sdk/typescript/src/events.ts"; exported = true; ocaml_name = "sdk_ts_turn_completed_event"; kind = "type_alias"; detail = "{ type: \"turn.completed\", usage: Usage }" };
  { side = "typescript"; name = "TurnFailedEvent"; file = "sdk/typescript/src/events.ts"; exported = true; ocaml_name = "sdk_ts_turn_failed_event"; kind = "type_alias"; detail = "{ type: \"turn.failed\", error: ThreadError }" };
  { side = "typescript"; name = "ItemStartedEvent"; file = "sdk/typescript/src/events.ts"; exported = true; ocaml_name = "sdk_ts_item_started_event"; kind = "type_alias"; detail = "{ type: \"item.started\", item: ThreadItem }" };
  { side = "typescript"; name = "ItemUpdatedEvent"; file = "sdk/typescript/src/events.ts"; exported = true; ocaml_name = "sdk_ts_item_updated_event"; kind = "type_alias"; detail = "{ type: \"item.updated\", item: ThreadItem }" };
  { side = "typescript"; name = "ItemCompletedEvent"; file = "sdk/typescript/src/events.ts"; exported = true; ocaml_name = "sdk_ts_item_completed_event"; kind = "type_alias"; detail = "{ type: \"item.completed\", item: ThreadItem }" };
  { side = "typescript"; name = "ThreadError"; file = "sdk/typescript/src/events.ts"; exported = true; ocaml_name = "sdk_ts_thread_error"; kind = "type_alias"; detail = "{ message: string }" };
  { side = "typescript"; name = "ThreadErrorEvent"; file = "sdk/typescript/src/events.ts"; exported = true; ocaml_name = "sdk_ts_thread_error_event"; kind = "type_alias"; detail = "{ type: \"error\", message: string }" };
  { side = "typescript"; name = "ThreadEvent"; file = "sdk/typescript/src/events.ts"; exported = true; ocaml_name = "sdk_ts_thread_event"; kind = "type_alias"; detail = "ThreadStartedEvent | TurnStartedEvent | TurnCompletedEvent | TurnFailedEvent | ItemStartedEvent | ItemUpdatedEvent | ItemCompletedEvent | ThreadErrorEvent" };
  { side = "typescript"; name = "FunctionTool"; file = "sdk/typescript/src/functionTools.ts"; exported = true; ocaml_name = "sdk_ts_function_tool"; kind = "type_alias"; detail = "{ name: string, description: string, inputSchema: Record<string, unknown>, execute: (args: unknown, context: { callId: string, signal: AbortSignal }) => string | Promise<string> }" };
  { side = "typescript"; name = "Definition"; file = "sdk/typescript/src/functionTools.ts"; exported = false; ocaml_name = "sdk_ts_definition"; kind = "type_alias"; detail = "Omit<FunctionTool, \"execute\"> & { type: \"function\", deferLoading: false }" };
  { side = "typescript"; name = "CommandExecutionStatus"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_command_execution_status"; kind = "type_alias"; detail = "\"in_progress\" | \"completed\" | \"failed\"" };
  { side = "typescript"; name = "CommandExecutionItem"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_command_execution_item"; kind = "type_alias"; detail = "{ id: string, type: \"command_execution\", command: string, aggregated_output: string, exit_code?: number, status: CommandExecutionStatus }" };
  { side = "typescript"; name = "PatchChangeKind"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_patch_change_kind"; kind = "type_alias"; detail = "\"add\" | \"delete\" | \"update\"" };
  { side = "typescript"; name = "FileUpdateChange"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_file_update_change"; kind = "type_alias"; detail = "{ path: string, path_uri?: string, move_path_uri?: string, kind: PatchChangeKind }" };
  { side = "typescript"; name = "PatchApplyStatus"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_patch_apply_status"; kind = "type_alias"; detail = "\"completed\" | \"failed\"" };
  { side = "typescript"; name = "FileChangeItem"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_file_change_item"; kind = "type_alias"; detail = "{ id: string, type: \"file_change\", changes: FileUpdateChange[], status: PatchApplyStatus }" };
  { side = "typescript"; name = "McpToolCallStatus"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_mcp_tool_call_status"; kind = "type_alias"; detail = "\"in_progress\" | \"completed\" | \"failed\"" };
  { side = "typescript"; name = "McpAnnotations"; file = "sdk/typescript/src/items.ts"; exported = false; ocaml_name = "sdk_ts_mcp_annotations"; kind = "type_alias"; detail = "{ audience?: \"user\" | \"assistant\"[] | undefined, priority?: number | undefined, lastModified?: string | undefined }" };
  { side = "typescript"; name = "McpIcon"; file = "sdk/typescript/src/items.ts"; exported = false; ocaml_name = "sdk_ts_mcp_icon"; kind = "type_alias"; detail = "{ src: string, mimeType?: string | undefined, sizes?: string[] | undefined, theme?: \"light\" | \"dark\" | undefined }" };
  { side = "typescript"; name = "McpContentBlock"; file = "sdk/typescript/src/items.ts"; exported = false; ocaml_name = "sdk_ts_mcp_content_block"; kind = "type_alias"; detail = "{ annotations?: McpAnnotations | undefined, _meta?: Record<string, unknown> | undefined } & { type: \"text\", text: string } | { type: \"image\", data: string, mimeType: string } | { type: \"audio\", data: " };
  { side = "typescript"; name = "McpToolCallItem"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_mcp_tool_call_item"; kind = "type_alias"; detail = "{ id: string, type: \"mcp_tool_call\", server: string, tool: string, arguments: unknown, progress?: string, result?: { content: McpContentBlock[], _meta?: unknown, structured_content: unknown }, error?:" };
  { side = "typescript"; name = "ToolCallItem"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_tool_call_item"; kind = "type_alias"; detail = "{ id: string, type: \"tool_call\", tool: string }" };
  { side = "typescript"; name = "CollabToolCallItem"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_collab_tool_call_item"; kind = "type_alias"; detail = "{ id: string, type: \"collab_tool_call\", tool: \"spawn_agent\" | \"send_input\" | \"wait\" | \"close_agent\" | \"send_message\" | \"followup_task\" | \"interrupt_agent\" | \"list_agents\", sender_thread_id: string, re" };
  { side = "typescript"; name = "FunctionCallOutputItem"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_function_call_output_item"; kind = "type_alias"; detail = "{ id: string, type: \"function_call_output\", name: string }" };
  { side = "typescript"; name = "MessagePhase"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_message_phase"; kind = "type_alias"; detail = "\"commentary\" | \"partial_answer\" | \"final_answer\"" };
  { side = "typescript"; name = "AgentMessageItem"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_agent_message_item"; kind = "type_alias"; detail = "{ id: string, type: \"agent_message\", text: string, phase?: MessagePhase }" };
  { side = "typescript"; name = "ReasoningItem"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_reasoning_item"; kind = "type_alias"; detail = "{ id: string, type: \"reasoning\", text: string }" };
  { side = "typescript"; name = "WebSearchItem"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_web_search_item"; kind = "type_alias"; detail = "{ id: string, type: \"web_search\", call_id?: string, query: string }" };
  { side = "typescript"; name = "ErrorItem"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_error_item"; kind = "type_alias"; detail = "{ id: string, type: \"error\", message: string, severity?: \"warning\" }" };
  { side = "typescript"; name = "TodoItem"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_todo_item"; kind = "type_alias"; detail = "{ text: string, completed: boolean }" };
  { side = "typescript"; name = "TodoListItem"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_todo_list_item"; kind = "type_alias"; detail = "{ id: string, type: \"todo_list\", items: TodoItem[] }" };
  { side = "typescript"; name = "ThreadItem"; file = "sdk/typescript/src/items.ts"; exported = true; ocaml_name = "sdk_ts_thread_item"; kind = "type_alias"; detail = "AgentMessageItem | ReasoningItem | CommandExecutionItem | FileChangeItem | McpToolCallItem | ToolCallItem | CollabToolCallItem | FunctionCallOutputItem | { id: string, type: \"hook_prompt\" } | { id: st" };
  { side = "typescript"; name = "Turn"; file = "sdk/typescript/src/thread.ts"; exported = true; ocaml_name = "sdk_ts_turn"; kind = "type_alias"; detail = "{ items: ThreadItem[], finalResponse: string, usage: Usage | null }" };
  { side = "typescript"; name = "RunResult"; file = "sdk/typescript/src/thread.ts"; exported = true; ocaml_name = "sdk_ts_run_result"; kind = "type_alias"; detail = "Turn" };
  { side = "typescript"; name = "StreamedTurn"; file = "sdk/typescript/src/thread.ts"; exported = true; ocaml_name = "sdk_ts_streamed_turn"; kind = "type_alias"; detail = "{ events: AsyncGenerator<ThreadEvent> }" };
  { side = "typescript"; name = "RunStreamedResult"; file = "sdk/typescript/src/thread.ts"; exported = true; ocaml_name = "sdk_ts_run_streamed_result"; kind = "type_alias"; detail = "StreamedTurn" };
  { side = "typescript"; name = "UserInput"; file = "sdk/typescript/src/thread.ts"; exported = true; ocaml_name = "sdk_ts_user_input"; kind = "type_alias"; detail = "{ type: \"text\", text: string } | { type: \"local_image\", path: string }" };
  { side = "typescript"; name = "Input"; file = "sdk/typescript/src/thread.ts"; exported = true; ocaml_name = "sdk_ts_input"; kind = "type_alias"; detail = "string | UserInput[]" };
  { side = "typescript"; name = "ApprovalMode"; file = "sdk/typescript/src/threadOptions.ts"; exported = true; ocaml_name = "sdk_ts_approval_mode"; kind = "type_alias"; detail = "\"never\" | \"on-request\" | \"on-failure\" | \"untrusted\"" };
  { side = "typescript"; name = "SandboxMode"; file = "sdk/typescript/src/threadOptions.ts"; exported = true; ocaml_name = "sdk_ts_sandbox_mode"; kind = "type_alias"; detail = "\"read-only\" | \"workspace-write\" | \"danger-full-access\"" };
  { side = "typescript"; name = "ModelReasoningEffort"; file = "sdk/typescript/src/threadOptions.ts"; exported = true; ocaml_name = "sdk_ts_model_reasoning_effort"; kind = "type_alias"; detail = "\"minimal\" | \"low\" | \"medium\" | \"high\" | \"xhigh\" | \"max\" | \"ultra\" | \"persistent\"" };
  { side = "typescript"; name = "WebSearchMode"; file = "sdk/typescript/src/threadOptions.ts"; exported = true; ocaml_name = "sdk_ts_web_search_mode"; kind = "type_alias"; detail = "\"disabled\" | \"cached\" | \"indexed\" | \"live\"" };
  { side = "typescript"; name = "ThreadOptions"; file = "sdk/typescript/src/threadOptions.ts"; exported = true; ocaml_name = "sdk_ts_thread_options"; kind = "type_alias"; detail = "{ model?: string, threadSource?: string, sandboxMode?: SandboxMode, workingDirectory?: string, skipGitRepoCheck?: boolean, modelReasoningEffort?: ModelReasoningEffort, networkAccessEnabled?: boolean, " };
  { side = "typescript"; name = "CyberAccessProgram"; file = "sdk/typescript/src/turnOptions.ts"; exported = true; ocaml_name = "sdk_ts_cyber_access_program"; kind = "type_alias"; detail = "\"standard\" | \"daybreak_blue\" | \"daybreak_red\"" };
  { side = "typescript"; name = "TurnOptions"; file = "sdk/typescript/src/turnOptions.ts"; exported = true; ocaml_name = "sdk_ts_turn_options"; kind = "type_alias"; detail = "{ cyberAccessProgram?: CyberAccessProgram, outputSchema?: unknown, tools?: readonly FunctionTool[], signal?: AbortSignal }" };
  { side = "python"; name = "ApprovalMode"; file = "sdk/python/src/openai_codex/_approval_mode.py"; exported = true; ocaml_name = "sdk_py_approval_mode"; kind = "enum"; detail = "bases=str,Enum" };
  { side = "python"; name = "_GoalStreamClosed"; file = "sdk/python/src/openai_codex/_goal.py"; exported = false; ocaml_name = "sdk_py_goal_stream_closed"; kind = "exception"; detail = "bases=Exception" };
  { side = "python"; name = "_GoalOperationState"; file = "sdk/python/src/openai_codex/_goal.py"; exported = false; ocaml_name = "sdk_py_goal_operation_state"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "_GoalStreamCursor"; file = "sdk/python/src/openai_codex/_goal.py"; exported = false; ocaml_name = "sdk_py_goal_stream_cursor"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "_GoalNotificationStream"; file = "sdk/python/src/openai_codex/_goal.py"; exported = false; ocaml_name = "sdk_py_goal_notification_stream"; kind = "dataclass"; detail = "bases=Iterator[Notification]" };
  { side = "python"; name = "_AsyncGoalNotificationStream"; file = "sdk/python/src/openai_codex/_goal.py"; exported = false; ocaml_name = "sdk_py_async_goal_notification_stream"; kind = "dataclass"; detail = "bases=AsyncIterator[Notification]" };
  { side = "python"; name = "TextInput"; file = "sdk/python/src/openai_codex/_inputs.py"; exported = true; ocaml_name = "sdk_py_text_input"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "ImageInput"; file = "sdk/python/src/openai_codex/_inputs.py"; exported = true; ocaml_name = "sdk_py_image_input"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "LocalImageInput"; file = "sdk/python/src/openai_codex/_inputs.py"; exported = true; ocaml_name = "sdk_py_local_image_input"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "SkillInput"; file = "sdk/python/src/openai_codex/_inputs.py"; exported = true; ocaml_name = "sdk_py_skill_input"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "MentionInput"; file = "sdk/python/src/openai_codex/_inputs.py"; exported = true; ocaml_name = "sdk_py_mention_input"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "ExternalMessage"; file = "sdk/python/src/openai_codex/_inputs.py"; exported = true; ocaml_name = "sdk_py_external_message"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "_AsyncLoginOwner"; file = "sdk/python/src/openai_codex/_login.py"; exported = false; ocaml_name = "sdk_py_async_login_owner"; kind = "protocol"; detail = "bases=Protocol" };
  { side = "python"; name = "ChatgptLoginHandle"; file = "sdk/python/src/openai_codex/_login.py"; exported = true; ocaml_name = "sdk_py_chatgpt_login_handle"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "DeviceCodeLoginHandle"; file = "sdk/python/src/openai_codex/_login.py"; exported = true; ocaml_name = "sdk_py_device_code_login_handle"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "AsyncChatgptLoginHandle"; file = "sdk/python/src/openai_codex/_login.py"; exported = true; ocaml_name = "sdk_py_async_chatgpt_login_handle"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "AsyncDeviceCodeLoginHandle"; file = "sdk/python/src/openai_codex/_login.py"; exported = true; ocaml_name = "sdk_py_async_device_code_login_handle"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "_TurnState"; file = "sdk/python/src/openai_codex/_message_router.py"; exported = false; ocaml_name = "sdk_py_turn_state"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "_TurnSubscription"; file = "sdk/python/src/openai_codex/_message_router.py"; exported = false; ocaml_name = "sdk_py_turn_subscription"; kind = "class_handle"; detail = "bases=" };
  { side = "python"; name = "MessageRouter"; file = "sdk/python/src/openai_codex/_message_router.py"; exported = true; ocaml_name = "sdk_py_message_router"; kind = "class_handle"; detail = "bases=" };
  { side = "python"; name = "ParsedTurnResult"; file = "sdk/python/src/openai_codex/_output.py"; exported = true; ocaml_name = "sdk_py_parsed_turn_result"; kind = "dataclass"; detail = "bases=TurnResult,Generic[OutputT]" };
  { side = "python"; name = "OutputParseError"; file = "sdk/python/src/openai_codex/_output.py"; exported = true; ocaml_name = "sdk_py_output_parse_error"; kind = "exception"; detail = "bases=CodexError" };
  { side = "python"; name = "TurnResult"; file = "sdk/python/src/openai_codex/_run.py"; exported = true; ocaml_name = "sdk_py_turn_result"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "CheckoutCapabilities"; file = "sdk/python/src/openai_codex/_runtime_requirements.py"; exported = true; ocaml_name = "sdk_py_checkout_capabilities"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "Sandbox"; file = "sdk/python/src/openai_codex/_sandbox.py"; exported = true; ocaml_name = "sdk_py_sandbox"; kind = "enum"; detail = "bases=str,Enum" };
  { side = "python"; name = "Codex"; file = "sdk/python/src/openai_codex/api.py"; exported = true; ocaml_name = "sdk_py_codex"; kind = "class_handle"; detail = "bases=" };
  { side = "python"; name = "AsyncCodex"; file = "sdk/python/src/openai_codex/api.py"; exported = true; ocaml_name = "sdk_py_async_codex"; kind = "class_handle"; detail = "bases=" };
  { side = "python"; name = "Thread"; file = "sdk/python/src/openai_codex/api.py"; exported = true; ocaml_name = "sdk_py_thread"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "AsyncThread"; file = "sdk/python/src/openai_codex/api.py"; exported = true; ocaml_name = "sdk_py_async_thread"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "TurnHandle"; file = "sdk/python/src/openai_codex/api.py"; exported = true; ocaml_name = "sdk_py_turn_handle"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "AsyncTurnHandle"; file = "sdk/python/src/openai_codex/api.py"; exported = true; ocaml_name = "sdk_py_async_turn_handle"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "AsyncCodexClient"; file = "sdk/python/src/openai_codex/async_client.py"; exported = true; ocaml_name = "sdk_py_async_codex_client"; kind = "class_handle"; detail = "bases=" };
  { side = "python"; name = "_ThreadStartLock"; file = "sdk/python/src/openai_codex/client.py"; exported = false; ocaml_name = "sdk_py_thread_start_lock"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "CodexBinResolverOps"; file = "sdk/python/src/openai_codex/client.py"; exported = true; ocaml_name = "sdk_py_codex_bin_resolver_ops"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "CodexConfig"; file = "sdk/python/src/openai_codex/client.py"; exported = true; ocaml_name = "sdk_py_codex_config"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "CodexClient"; file = "sdk/python/src/openai_codex/client.py"; exported = true; ocaml_name = "sdk_py_codex_client"; kind = "class_handle"; detail = "bases=" };
  { side = "python"; name = "CodexError"; file = "sdk/python/src/openai_codex/errors.py"; exported = true; ocaml_name = "sdk_py_codex_error"; kind = "exception"; detail = "bases=Exception" };
  { side = "python"; name = "JsonRpcError"; file = "sdk/python/src/openai_codex/errors.py"; exported = true; ocaml_name = "sdk_py_json_rpc_error"; kind = "exception"; detail = "bases=CodexError" };
  { side = "python"; name = "TransportClosedError"; file = "sdk/python/src/openai_codex/errors.py"; exported = true; ocaml_name = "sdk_py_transport_closed_error"; kind = "exception"; detail = "bases=CodexError" };
  { side = "python"; name = "CodexRpcError"; file = "sdk/python/src/openai_codex/errors.py"; exported = true; ocaml_name = "sdk_py_codex_rpc_error"; kind = "exception"; detail = "bases=JsonRpcError" };
  { side = "python"; name = "ParseError"; file = "sdk/python/src/openai_codex/errors.py"; exported = true; ocaml_name = "sdk_py_parse_error"; kind = "exception"; detail = "bases=CodexRpcError" };
  { side = "python"; name = "InvalidRequestError"; file = "sdk/python/src/openai_codex/errors.py"; exported = true; ocaml_name = "sdk_py_invalid_request_error"; kind = "exception"; detail = "bases=CodexRpcError" };
  { side = "python"; name = "MethodNotFoundError"; file = "sdk/python/src/openai_codex/errors.py"; exported = true; ocaml_name = "sdk_py_method_not_found_error"; kind = "exception"; detail = "bases=CodexRpcError" };
  { side = "python"; name = "InvalidParamsError"; file = "sdk/python/src/openai_codex/errors.py"; exported = true; ocaml_name = "sdk_py_invalid_params_error"; kind = "exception"; detail = "bases=CodexRpcError" };
  { side = "python"; name = "InternalRpcError"; file = "sdk/python/src/openai_codex/errors.py"; exported = true; ocaml_name = "sdk_py_internal_rpc_error"; kind = "exception"; detail = "bases=CodexRpcError" };
  { side = "python"; name = "ServerBusyError"; file = "sdk/python/src/openai_codex/errors.py"; exported = true; ocaml_name = "sdk_py_server_busy_error"; kind = "exception"; detail = "bases=CodexRpcError" };
  { side = "python"; name = "RetryLimitExceededError"; file = "sdk/python/src/openai_codex/errors.py"; exported = true; ocaml_name = "sdk_py_retry_limit_exceeded_error"; kind = "exception"; detail = "bases=ServerBusyError" };
  { side = "python"; name = "UnknownNotification"; file = "sdk/python/src/openai_codex/models.py"; exported = true; ocaml_name = "sdk_py_unknown_notification"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "Notification"; file = "sdk/python/src/openai_codex/models.py"; exported = true; ocaml_name = "sdk_py_notification"; kind = "dataclass"; detail = "bases=" };
  { side = "python"; name = "ServerInfo"; file = "sdk/python/src/openai_codex/models.py"; exported = true; ocaml_name = "sdk_py_server_info"; kind = "base_model"; detail = "bases=BaseModel" };
  { side = "python"; name = "InitializeResponse"; file = "sdk/python/src/openai_codex/models.py"; exported = true; ocaml_name = "sdk_py_initialize_response"; kind = "base_model"; detail = "bases=BaseModel" };
  { side = "python"; name = "InputItem"; file = "sdk/python/src/openai_codex/_inputs.py"; exported = true; ocaml_name = "sdk_py_input_item"; kind = "type_alias"; detail = "TextInput | ImageInput | LocalImageInput | SkillInput | MentionInput" };
  { side = "python"; name = "Input"; file = "sdk/python/src/openai_codex/_inputs.py"; exported = true; ocaml_name = "sdk_py_input"; kind = "type_alias"; detail = "list[InputItem] | InputItem" };
  { side = "python"; name = "RunInput"; file = "sdk/python/src/openai_codex/_inputs.py"; exported = true; ocaml_name = "sdk_py_run_input"; kind = "type_alias"; detail = "Input | str | ExternalMessage" };
  { side = "python"; name = "ResponseQueueItem"; file = "sdk/python/src/openai_codex/_message_router.py"; exported = true; ocaml_name = "sdk_py_response_queue_item"; kind = "type_alias"; detail = "JsonValue | BaseException" };
  { side = "python"; name = "NotificationQueueItem"; file = "sdk/python/src/openai_codex/_message_router.py"; exported = true; ocaml_name = "sdk_py_notification_queue_item"; kind = "type_alias"; detail = "Notification | BaseException" };
  { side = "python"; name = "OutputT"; file = "sdk/python/src/openai_codex/_output.py"; exported = true; ocaml_name = "sdk_py_output_t"; kind = "type_var"; detail = "TypeVar('OutputT', bound=BaseModel)" };
  { side = "python"; name = "ModelT"; file = "sdk/python/src/openai_codex/client.py"; exported = true; ocaml_name = "sdk_py_model_t"; kind = "type_var"; detail = "TypeVar('ModelT', bound=BaseModel)" };
  { side = "python"; name = "ParamsT"; file = "sdk/python/src/openai_codex/async_client.py"; exported = true; ocaml_name = "sdk_py_params_t"; kind = "type_var"; detail = "ParamSpec('ParamsT')" };
  { side = "python"; name = "ReturnT"; file = "sdk/python/src/openai_codex/async_client.py"; exported = true; ocaml_name = "sdk_py_return_t"; kind = "type_var"; detail = "TypeVar('ReturnT')" };
  { side = "python"; name = "ApprovalHandler"; file = "sdk/python/src/openai_codex/client.py"; exported = true; ocaml_name = "sdk_py_approval_handler"; kind = "type_alias"; detail = "Callable[[str, JsonObject | None], JsonObject]" };
  { side = "python"; name = "JsonScalar"; file = "sdk/python/src/openai_codex/models.py"; exported = true; ocaml_name = "sdk_py_json_scalar"; kind = "type_alias"; detail = "str | int | float | bool | None" };
  { side = "python"; name = "JsonValue"; file = "sdk/python/src/openai_codex/models.py"; exported = true; ocaml_name = "sdk_py_json_value"; kind = "type_alias"; detail = "JsonScalar | dict[str, 'JsonValue'] | list['JsonValue']" };
  { side = "python"; name = "JsonObject"; file = "sdk/python/src/openai_codex/models.py"; exported = true; ocaml_name = "sdk_py_json_object"; kind = "type_alias"; detail = "dict[str, JsonValue]" };
  { side = "python"; name = "NotificationPayload"; file = "sdk/python/src/openai_codex/models.py"; exported = true; ocaml_name = "sdk_py_notification_payload"; kind = "type_alias"; detail = "_KnownNotificationPayload | RawResponseItemCompletedNotification | UnknownNotification" };
  { side = "python"; name = "T"; file = "sdk/python/src/openai_codex/retry.py"; exported = true; ocaml_name = "sdk_py_t"; kind = "type_var"; detail = "TypeVar('T')" };
  { side = "typescript"; name = "AppServerEvents"; file = "sdk/typescript/src/appServerEvents.ts"; exported = true; ocaml_name = "unit"; kind = "class_handle"; detail = "behaviour handle, opaque" };
  { side = "typescript"; name = "AppServerGoals"; file = "sdk/typescript/src/appServerGoals.ts"; exported = true; ocaml_name = "unit"; kind = "class_handle"; detail = "behaviour handle, opaque" };
  { side = "typescript"; name = "CodexCli"; file = "sdk/typescript/src/cli.ts"; exported = true; ocaml_name = "unit"; kind = "class_handle"; detail = "behaviour handle, opaque" };
  { side = "typescript"; name = "Codex"; file = "sdk/typescript/src/codex.ts"; exported = true; ocaml_name = "unit"; kind = "class_handle"; detail = "behaviour handle, opaque" };
  { side = "typescript"; name = "TurnTools"; file = "sdk/typescript/src/functionTools.ts"; exported = true; ocaml_name = "unit"; kind = "class_handle"; detail = "behaviour handle, opaque" };
  { side = "typescript"; name = "Thread"; file = "sdk/typescript/src/thread.ts"; exported = true; ocaml_name = "unit"; kind = "class_handle"; detail = "behaviour handle, opaque" };
]

let field_mappings : sdk_field_mapping list = [
  { owner = "sdk_ts_message_variant3"; field = "id"; ocaml_field = "sdk_ts_message_variant3_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_message_variant3_error"; field = "message"; ocaml_field = "sdk_ts_message_variant3_error_message"; field_type = "string"; default = None };
  { owner = "sdk_ts_message_variant3"; field = "error"; ocaml_field = "sdk_ts_message_variant3_error"; field_type = "{ message: string }"; default = None };
  { owner = "sdk_ts_message_variant4"; field = "id"; ocaml_field = "sdk_ts_message_variant4_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_message_variant4"; field = "result"; ocaml_field = "sdk_ts_message_variant4_result"; field_type = "unknown"; default = None };
  { owner = "sdk_ts_thread_response_thread"; field = "id"; ocaml_field = "sdk_ts_thread_response_thread_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_thread_response"; field = "thread"; ocaml_field = "sdk_ts_thread_response_thread"; field_type = "{ id: string }"; default = None };
  { owner = "sdk_ts_thread_response"; field = "sandbox"; ocaml_field = "sdk_ts_thread_response_sandbox"; field_type = "SandboxPolicy"; default = None };
  { owner = "sdk_ts_thread_response"; field = "runtimeWorkspaceRoots"; ocaml_field = "sdk_ts_thread_response_runtime_workspace_roots"; field_type = "string[]"; default = Some "optional" };
  { owner = "sdk_ts_thread_response_collaboration_mode"; field = "mode"; ocaml_field = "sdk_ts_thread_response_collaboration_mode_mode"; field_type = "string"; default = None };
  { owner = "sdk_ts_thread_response"; field = "collaborationMode"; ocaml_field = "sdk_ts_thread_response_collaboration_mode"; field_type = "{ mode: string } | null"; default = Some "optional" };
  { owner = "sdk_ts_pending_call"; field = "output"; ocaml_field = "sdk_ts_pending_call_output"; field_type = "\"function_call_output\" | \"custom_tool_call_output\" | \"tool_search_output\""; default = None };
  { owner = "sdk_ts_pending_call"; field = "callId"; ocaml_field = "sdk_ts_pending_call_call_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_pending_call"; field = "tool"; ocaml_field = "sdk_ts_pending_call_tool"; field_type = "string"; default = None };
  { owner = "sdk_ts_pending_call"; field = "startedId"; ocaml_field = "sdk_ts_pending_call_started_id"; field_type = "string"; default = Some "optional" };
  { owner = "sdk_ts_exec_item_variant2"; field = "id"; ocaml_field = "sdk_ts_exec_item_variant2_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_exec_item_variant2"; field = "type"; ocaml_field = "sdk_ts_exec_item_variant2_type_"; field_type = "\"command_execution\""; default = None };
  { owner = "sdk_ts_exec_item_variant2"; field = "command"; ocaml_field = "sdk_ts_exec_item_variant2_command"; field_type = "string"; default = None };
  { owner = "sdk_ts_exec_item_variant2"; field = "aggregated_output"; ocaml_field = "sdk_ts_exec_item_variant2_aggregated_output"; field_type = "string"; default = None };
  { owner = "sdk_ts_exec_item_variant2"; field = "exit_code"; ocaml_field = "sdk_ts_exec_item_variant2_exit_code"; field_type = "number"; default = Some "optional" };
  { owner = "sdk_ts_exec_item_variant2"; field = "status"; ocaml_field = "sdk_ts_exec_item_variant2_status"; field_type = "\"declined\""; default = None };
  { owner = "sdk_ts_exec_item_variant3"; field = "id"; ocaml_field = "sdk_ts_exec_item_variant3_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_exec_item_variant3"; field = "type"; ocaml_field = "sdk_ts_exec_item_variant3_type_"; field_type = "\"file_change\""; default = None };
  { owner = "sdk_ts_exec_item_variant3"; field = "changes"; ocaml_field = "sdk_ts_exec_item_variant3_changes"; field_type = "FileUpdateChange[]"; default = None };
  { owner = "sdk_ts_exec_item_variant3"; field = "status"; ocaml_field = "sdk_ts_exec_item_variant3_status"; field_type = "\"in_progress\""; default = None };
  { owner = "sdk_ts_turn_params"; field = "disabledPluginIds"; ocaml_field = "sdk_ts_turn_params_disabled_plugin_ids"; field_type = "Array<string> | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "clientUserMessageId"; ocaml_field = "sdk_ts_turn_params_client_user_message_id"; field_type = "string | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "input"; ocaml_field = "sdk_ts_turn_params_input"; field_type = "Array<UserInput>"; default = None };
  { owner = "sdk_ts_turn_params"; field = "turnTrigger"; ocaml_field = "sdk_ts_turn_params_turn_trigger"; field_type = "string | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "parentTurnId"; ocaml_field = "sdk_ts_turn_params_parent_turn_id"; field_type = "string | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "rootTurnId"; ocaml_field = "sdk_ts_turn_params_root_turn_id"; field_type = "string | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "toolOutput"; ocaml_field = "sdk_ts_turn_params_tool_output"; field_type = "TurnToolOutput | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "cwd"; ocaml_field = "sdk_ts_turn_params_cwd"; field_type = "string | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "approvalPolicy"; ocaml_field = "sdk_ts_turn_params_approval_policy"; field_type = "AskForApproval | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "approvalsReviewer"; ocaml_field = "sdk_ts_turn_params_approvals_reviewer"; field_type = "ApprovalsReviewer | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "sandboxPolicy"; ocaml_field = "sdk_ts_turn_params_sandbox_policy"; field_type = "SandboxPolicy | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "model"; ocaml_field = "sdk_ts_turn_params_model"; field_type = "string | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "serviceTier"; ocaml_field = "sdk_ts_turn_params_service_tier"; field_type = "string | null | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "serviceTierForTurn"; ocaml_field = "sdk_ts_turn_params_service_tier_for_turn"; field_type = "string | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "effort"; ocaml_field = "sdk_ts_turn_params_effort"; field_type = "ReasoningEffort | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "summary"; ocaml_field = "sdk_ts_turn_params_summary"; field_type = "ReasoningSummary | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "personality"; ocaml_field = "sdk_ts_turn_params_personality"; field_type = "Personality | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "outputSchema"; ocaml_field = "sdk_ts_turn_params_output_schema"; field_type = "JsonValue | null"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "cyberAccessProgram"; ocaml_field = "sdk_ts_turn_params_cyber_access_program"; field_type = "('index_access_keyof', ('typeof', 'cyberPrograms'), ('typeof', 'cyberPrograms'))"; default = Some "optional" };
  { owner = "sdk_ts_turn_params"; field = "runtimeWorkspaceRoots"; ocaml_field = "sdk_ts_turn_params_runtime_workspace_roots"; field_type = "string[]"; default = Some "optional" };
  { owner = "sdk_ts_codex_path_resolution"; field = "executablePath"; ocaml_field = "sdk_ts_codex_path_resolution_executable_path"; field_type = "string"; default = None };
  { owner = "sdk_ts_codex_path_resolution"; field = "pathDirs"; ocaml_field = "sdk_ts_codex_path_resolution_path_dirs"; field_type = "string[]"; default = None };
  { owner = "sdk_ts_codex_options"; field = "codexPathOverride"; ocaml_field = "sdk_ts_codex_options_codex_path_override"; field_type = "string"; default = Some "optional" };
  { owner = "sdk_ts_codex_options"; field = "baseUrl"; ocaml_field = "sdk_ts_codex_options_base_url"; field_type = "string"; default = Some "optional" };
  { owner = "sdk_ts_codex_options"; field = "apiKey"; ocaml_field = "sdk_ts_codex_options_api_key"; field_type = "string"; default = Some "optional" };
  { owner = "sdk_ts_codex_options"; field = "config"; ocaml_field = "sdk_ts_codex_options_config"; field_type = "CodexConfigObject"; default = Some "optional" };
  { owner = "sdk_ts_codex_options"; field = "configOverrides"; ocaml_field = "sdk_ts_codex_options_config_overrides"; field_type = "string[]"; default = Some "optional" };
  { owner = "sdk_ts_codex_options"; field = "env"; ocaml_field = "sdk_ts_codex_options_env"; field_type = "Record<string, string>"; default = Some "optional" };
  { owner = "sdk_ts_thread_started_event"; field = "type"; ocaml_field = "sdk_ts_thread_started_event_type_"; field_type = "\"thread.started\""; default = None };
  { owner = "sdk_ts_thread_started_event"; field = "thread_id"; ocaml_field = "sdk_ts_thread_started_event_thread_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_turn_started_event"; field = "type"; ocaml_field = "sdk_ts_turn_started_event_type_"; field_type = "\"turn.started\""; default = None };
  { owner = "sdk_ts_usage"; field = "input_tokens"; ocaml_field = "sdk_ts_usage_input_tokens"; field_type = "number"; default = None };
  { owner = "sdk_ts_usage"; field = "cached_input_tokens"; ocaml_field = "sdk_ts_usage_cached_input_tokens"; field_type = "number"; default = None };
  { owner = "sdk_ts_usage"; field = "cache_write_input_tokens"; ocaml_field = "sdk_ts_usage_cache_write_input_tokens"; field_type = "number"; default = None };
  { owner = "sdk_ts_usage"; field = "output_tokens"; ocaml_field = "sdk_ts_usage_output_tokens"; field_type = "number"; default = None };
  { owner = "sdk_ts_usage"; field = "reasoning_output_tokens"; ocaml_field = "sdk_ts_usage_reasoning_output_tokens"; field_type = "number"; default = None };
  { owner = "sdk_ts_turn_completed_event"; field = "type"; ocaml_field = "sdk_ts_turn_completed_event_type_"; field_type = "\"turn.completed\""; default = None };
  { owner = "sdk_ts_turn_completed_event"; field = "usage"; ocaml_field = "sdk_ts_turn_completed_event_usage"; field_type = "Usage"; default = None };
  { owner = "sdk_ts_turn_failed_event"; field = "type"; ocaml_field = "sdk_ts_turn_failed_event_type_"; field_type = "\"turn.failed\""; default = None };
  { owner = "sdk_ts_turn_failed_event"; field = "error"; ocaml_field = "sdk_ts_turn_failed_event_error"; field_type = "ThreadError"; default = None };
  { owner = "sdk_ts_item_started_event"; field = "type"; ocaml_field = "sdk_ts_item_started_event_type_"; field_type = "\"item.started\""; default = None };
  { owner = "sdk_ts_item_started_event"; field = "item"; ocaml_field = "sdk_ts_item_started_event_item"; field_type = "ThreadItem"; default = None };
  { owner = "sdk_ts_item_updated_event"; field = "type"; ocaml_field = "sdk_ts_item_updated_event_type_"; field_type = "\"item.updated\""; default = None };
  { owner = "sdk_ts_item_updated_event"; field = "item"; ocaml_field = "sdk_ts_item_updated_event_item"; field_type = "ThreadItem"; default = None };
  { owner = "sdk_ts_item_completed_event"; field = "type"; ocaml_field = "sdk_ts_item_completed_event_type_"; field_type = "\"item.completed\""; default = None };
  { owner = "sdk_ts_item_completed_event"; field = "item"; ocaml_field = "sdk_ts_item_completed_event_item"; field_type = "ThreadItem"; default = None };
  { owner = "sdk_ts_thread_error"; field = "message"; ocaml_field = "sdk_ts_thread_error_message"; field_type = "string"; default = None };
  { owner = "sdk_ts_thread_error_event"; field = "type"; ocaml_field = "sdk_ts_thread_error_event_type_"; field_type = "\"error\""; default = None };
  { owner = "sdk_ts_thread_error_event"; field = "message"; ocaml_field = "sdk_ts_thread_error_event_message"; field_type = "string"; default = None };
  { owner = "sdk_ts_function_tool"; field = "name"; ocaml_field = "sdk_ts_function_tool_name"; field_type = "string"; default = None };
  { owner = "sdk_ts_function_tool"; field = "description"; ocaml_field = "sdk_ts_function_tool_description"; field_type = "string"; default = None };
  { owner = "sdk_ts_function_tool"; field = "inputSchema"; ocaml_field = "sdk_ts_function_tool_input_schema"; field_type = "Record<string, unknown>"; default = None };
  { owner = "sdk_ts_function_tool_execute_context"; field = "callId"; ocaml_field = "sdk_ts_function_tool_execute_context_call_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_function_tool_execute_context"; field = "signal"; ocaml_field = "sdk_ts_function_tool_execute_context_signal"; field_type = "AbortSignal"; default = None };
  { owner = "sdk_ts_function_tool"; field = "execute"; ocaml_field = "sdk_ts_function_tool_execute"; field_type = "(args: unknown, context: { callId: string, signal: AbortSignal }) => string | Promise<string>"; default = None };
  { owner = "sdk_ts_definition"; field = "name"; ocaml_field = "sdk_ts_definition_name"; field_type = "string"; default = None };
  { owner = "sdk_ts_definition"; field = "description"; ocaml_field = "sdk_ts_definition_description"; field_type = "string"; default = None };
  { owner = "sdk_ts_definition"; field = "inputSchema"; ocaml_field = "sdk_ts_definition_input_schema"; field_type = "Record<string, unknown>"; default = None };
  { owner = "sdk_ts_definition"; field = "type"; ocaml_field = "sdk_ts_definition_type_"; field_type = "\"function\""; default = None };
  { owner = "sdk_ts_definition"; field = "deferLoading"; ocaml_field = "sdk_ts_definition_defer_loading"; field_type = "false"; default = None };
  { owner = "sdk_ts_command_execution_item"; field = "id"; ocaml_field = "sdk_ts_command_execution_item_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_command_execution_item"; field = "type"; ocaml_field = "sdk_ts_command_execution_item_type_"; field_type = "\"command_execution\""; default = None };
  { owner = "sdk_ts_command_execution_item"; field = "command"; ocaml_field = "sdk_ts_command_execution_item_command"; field_type = "string"; default = None };
  { owner = "sdk_ts_command_execution_item"; field = "aggregated_output"; ocaml_field = "sdk_ts_command_execution_item_aggregated_output"; field_type = "string"; default = None };
  { owner = "sdk_ts_command_execution_item"; field = "exit_code"; ocaml_field = "sdk_ts_command_execution_item_exit_code"; field_type = "number"; default = Some "optional" };
  { owner = "sdk_ts_command_execution_item"; field = "status"; ocaml_field = "sdk_ts_command_execution_item_status"; field_type = "CommandExecutionStatus"; default = None };
  { owner = "sdk_ts_file_update_change"; field = "path"; ocaml_field = "sdk_ts_file_update_change_path"; field_type = "string"; default = None };
  { owner = "sdk_ts_file_update_change"; field = "path_uri"; ocaml_field = "sdk_ts_file_update_change_path_uri"; field_type = "string"; default = Some "optional" };
  { owner = "sdk_ts_file_update_change"; field = "move_path_uri"; ocaml_field = "sdk_ts_file_update_change_move_path_uri"; field_type = "string"; default = Some "optional" };
  { owner = "sdk_ts_file_update_change"; field = "kind"; ocaml_field = "sdk_ts_file_update_change_kind"; field_type = "PatchChangeKind"; default = None };
  { owner = "sdk_ts_file_change_item"; field = "id"; ocaml_field = "sdk_ts_file_change_item_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_file_change_item"; field = "type"; ocaml_field = "sdk_ts_file_change_item_type_"; field_type = "\"file_change\""; default = None };
  { owner = "sdk_ts_file_change_item"; field = "changes"; ocaml_field = "sdk_ts_file_change_item_changes"; field_type = "FileUpdateChange[]"; default = None };
  { owner = "sdk_ts_file_change_item"; field = "status"; ocaml_field = "sdk_ts_file_change_item_status"; field_type = "PatchApplyStatus"; default = None };
  { owner = "sdk_ts_mcp_annotations"; field = "audience"; ocaml_field = "sdk_ts_mcp_annotations_audience"; field_type = "\"user\" | \"assistant\"[] | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_annotations"; field = "priority"; ocaml_field = "sdk_ts_mcp_annotations_priority"; field_type = "number | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_annotations"; field = "lastModified"; ocaml_field = "sdk_ts_mcp_annotations_last_modified"; field_type = "string | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_icon"; field = "src"; ocaml_field = "sdk_ts_mcp_icon_src"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_icon"; field = "mimeType"; ocaml_field = "sdk_ts_mcp_icon_mime_type"; field_type = "string | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_icon"; field = "sizes"; ocaml_field = "sdk_ts_mcp_icon_sizes"; field_type = "string[] | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_icon"; field = "theme"; ocaml_field = "sdk_ts_mcp_icon_theme"; field_type = "\"light\" | \"dark\" | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant1"; field = "annotations"; ocaml_field = "sdk_ts_mcp_content_block_variant1_annotations"; field_type = "McpAnnotations | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant1"; field = "_meta"; ocaml_field = "sdk_ts_mcp_content_block_variant1_meta_"; field_type = "Record<string, unknown> | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant1"; field = "type"; ocaml_field = "sdk_ts_mcp_content_block_variant1_type_"; field_type = "\"text\""; default = None };
  { owner = "sdk_ts_mcp_content_block_variant1"; field = "text"; ocaml_field = "sdk_ts_mcp_content_block_variant1_text"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_content_block_variant2"; field = "annotations"; ocaml_field = "sdk_ts_mcp_content_block_variant2_annotations"; field_type = "McpAnnotations | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant2"; field = "_meta"; ocaml_field = "sdk_ts_mcp_content_block_variant2_meta_"; field_type = "Record<string, unknown> | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant2"; field = "type"; ocaml_field = "sdk_ts_mcp_content_block_variant2_type_"; field_type = "\"image\""; default = None };
  { owner = "sdk_ts_mcp_content_block_variant2"; field = "data"; ocaml_field = "sdk_ts_mcp_content_block_variant2_data"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_content_block_variant2"; field = "mimeType"; ocaml_field = "sdk_ts_mcp_content_block_variant2_mime_type"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_content_block_variant3"; field = "annotations"; ocaml_field = "sdk_ts_mcp_content_block_variant3_annotations"; field_type = "McpAnnotations | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant3"; field = "_meta"; ocaml_field = "sdk_ts_mcp_content_block_variant3_meta_"; field_type = "Record<string, unknown> | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant3"; field = "type"; ocaml_field = "sdk_ts_mcp_content_block_variant3_type_"; field_type = "\"audio\""; default = None };
  { owner = "sdk_ts_mcp_content_block_variant3"; field = "data"; ocaml_field = "sdk_ts_mcp_content_block_variant3_data"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_content_block_variant3"; field = "mimeType"; ocaml_field = "sdk_ts_mcp_content_block_variant3_mime_type"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_content_block_variant4"; field = "annotations"; ocaml_field = "sdk_ts_mcp_content_block_variant4_annotations"; field_type = "McpAnnotations | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant4"; field = "_meta"; ocaml_field = "sdk_ts_mcp_content_block_variant4_meta_"; field_type = "Record<string, unknown> | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant4"; field = "type"; ocaml_field = "sdk_ts_mcp_content_block_variant4_type_"; field_type = "\"resource\""; default = None };
  { owner = "sdk_ts_mcp_content_block_variant4_resource_variant1"; field = "uri"; ocaml_field = "sdk_ts_mcp_content_block_variant4_resource_variant1_uri"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_content_block_variant4_resource_variant1"; field = "mimeType"; ocaml_field = "sdk_ts_mcp_content_block_variant4_resource_variant1_mime_type"; field_type = "string | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant4_resource_variant1"; field = "_meta"; ocaml_field = "sdk_ts_mcp_content_block_variant4_resource_variant1_meta_"; field_type = "Record<string, unknown> | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant4_resource_variant1"; field = "text"; ocaml_field = "sdk_ts_mcp_content_block_variant4_resource_variant1_text"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_content_block_variant4_resource_variant2"; field = "uri"; ocaml_field = "sdk_ts_mcp_content_block_variant4_resource_variant2_uri"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_content_block_variant4_resource_variant2"; field = "mimeType"; ocaml_field = "sdk_ts_mcp_content_block_variant4_resource_variant2_mime_type"; field_type = "string | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant4_resource_variant2"; field = "_meta"; ocaml_field = "sdk_ts_mcp_content_block_variant4_resource_variant2_meta_"; field_type = "Record<string, unknown> | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant4_resource_variant2"; field = "blob"; ocaml_field = "sdk_ts_mcp_content_block_variant4_resource_variant2_blob"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_content_block_variant4"; field = "resource"; ocaml_field = "sdk_ts_mcp_content_block_variant4_resource"; field_type = "{ uri: string, mimeType?: string | undefined, _meta?: Record<string, unknown> | undefined } & { text: string } | { blob: string }"; default = None };
  { owner = "sdk_ts_mcp_content_block_variant5"; field = "annotations"; ocaml_field = "sdk_ts_mcp_content_block_variant5_annotations"; field_type = "McpAnnotations | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant5"; field = "_meta"; ocaml_field = "sdk_ts_mcp_content_block_variant5_meta_"; field_type = "Record<string, unknown> | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant5"; field = "type"; ocaml_field = "sdk_ts_mcp_content_block_variant5_type_"; field_type = "\"resource_link\""; default = None };
  { owner = "sdk_ts_mcp_content_block_variant5"; field = "uri"; ocaml_field = "sdk_ts_mcp_content_block_variant5_uri"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_content_block_variant5"; field = "name"; ocaml_field = "sdk_ts_mcp_content_block_variant5_name"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_content_block_variant5"; field = "title"; ocaml_field = "sdk_ts_mcp_content_block_variant5_title"; field_type = "string | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant5"; field = "description"; ocaml_field = "sdk_ts_mcp_content_block_variant5_description"; field_type = "string | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant5"; field = "mimeType"; ocaml_field = "sdk_ts_mcp_content_block_variant5_mime_type"; field_type = "string | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant5"; field = "size"; ocaml_field = "sdk_ts_mcp_content_block_variant5_size"; field_type = "number | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_content_block_variant5"; field = "icons"; ocaml_field = "sdk_ts_mcp_content_block_variant5_icons"; field_type = "McpIcon[] | undefined"; default = Some "optional" };
  { owner = "sdk_ts_mcp_tool_call_item"; field = "id"; ocaml_field = "sdk_ts_mcp_tool_call_item_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_tool_call_item"; field = "type"; ocaml_field = "sdk_ts_mcp_tool_call_item_type_"; field_type = "\"mcp_tool_call\""; default = None };
  { owner = "sdk_ts_mcp_tool_call_item"; field = "server"; ocaml_field = "sdk_ts_mcp_tool_call_item_server"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_tool_call_item"; field = "tool"; ocaml_field = "sdk_ts_mcp_tool_call_item_tool"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_tool_call_item"; field = "arguments"; ocaml_field = "sdk_ts_mcp_tool_call_item_arguments"; field_type = "unknown"; default = None };
  { owner = "sdk_ts_mcp_tool_call_item"; field = "progress"; ocaml_field = "sdk_ts_mcp_tool_call_item_progress"; field_type = "string"; default = Some "optional" };
  { owner = "sdk_ts_mcp_tool_call_item_result"; field = "content"; ocaml_field = "sdk_ts_mcp_tool_call_item_result_content"; field_type = "McpContentBlock[]"; default = None };
  { owner = "sdk_ts_mcp_tool_call_item_result"; field = "_meta"; ocaml_field = "sdk_ts_mcp_tool_call_item_result_meta_"; field_type = "unknown"; default = Some "optional" };
  { owner = "sdk_ts_mcp_tool_call_item_result"; field = "structured_content"; ocaml_field = "sdk_ts_mcp_tool_call_item_result_structured_content"; field_type = "unknown"; default = None };
  { owner = "sdk_ts_mcp_tool_call_item"; field = "result"; ocaml_field = "sdk_ts_mcp_tool_call_item_result"; field_type = "{ content: McpContentBlock[], _meta?: unknown, structured_content: unknown }"; default = Some "optional" };
  { owner = "sdk_ts_mcp_tool_call_item_error"; field = "message"; ocaml_field = "sdk_ts_mcp_tool_call_item_error_message"; field_type = "string"; default = None };
  { owner = "sdk_ts_mcp_tool_call_item"; field = "error"; ocaml_field = "sdk_ts_mcp_tool_call_item_error"; field_type = "{ message: string }"; default = Some "optional" };
  { owner = "sdk_ts_mcp_tool_call_item"; field = "status"; ocaml_field = "sdk_ts_mcp_tool_call_item_status"; field_type = "McpToolCallStatus"; default = None };
  { owner = "sdk_ts_tool_call_item"; field = "id"; ocaml_field = "sdk_ts_tool_call_item_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_tool_call_item"; field = "type"; ocaml_field = "sdk_ts_tool_call_item_type_"; field_type = "\"tool_call\""; default = None };
  { owner = "sdk_ts_tool_call_item"; field = "tool"; ocaml_field = "sdk_ts_tool_call_item_tool"; field_type = "string"; default = None };
  { owner = "sdk_ts_collab_tool_call_item"; field = "id"; ocaml_field = "sdk_ts_collab_tool_call_item_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_collab_tool_call_item"; field = "type"; ocaml_field = "sdk_ts_collab_tool_call_item_type_"; field_type = "\"collab_tool_call\""; default = None };
  { owner = "sdk_ts_collab_tool_call_item"; field = "tool"; ocaml_field = "sdk_ts_collab_tool_call_item_tool"; field_type = "\"spawn_agent\" | \"send_input\" | \"wait\" | \"close_agent\" | \"send_message\" | \"followup_task\" | \"interrupt_agent\" | \"list_agents\""; default = None };
  { owner = "sdk_ts_collab_tool_call_item"; field = "sender_thread_id"; ocaml_field = "sdk_ts_collab_tool_call_item_sender_thread_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_collab_tool_call_item"; field = "receiver_thread_ids"; ocaml_field = "sdk_ts_collab_tool_call_item_receiver_thread_ids"; field_type = "string[]"; default = None };
  { owner = "sdk_ts_collab_tool_call_item"; field = "prompt"; ocaml_field = "sdk_ts_collab_tool_call_item_prompt"; field_type = "string | null"; default = None };
  { owner = "sdk_ts_collab_tool_call_item_agents_states_value"; field = "status"; ocaml_field = "sdk_ts_collab_tool_call_item_agents_states_value_status"; field_type = "\"pending_init\" | \"running\" | \"interrupted\" | \"completed\" | \"errored\" | \"shutdown\" | \"not_found\""; default = None };
  { owner = "sdk_ts_collab_tool_call_item_agents_states_value"; field = "message"; ocaml_field = "sdk_ts_collab_tool_call_item_agents_states_value_message"; field_type = "string | null"; default = None };
  { owner = "sdk_ts_collab_tool_call_item"; field = "agents_states"; ocaml_field = "sdk_ts_collab_tool_call_item_agents_states"; field_type = "Record<string, { status: \"pending_init\" | \"running\" | \"interrupted\" | \"completed\" | \"errored\" | \"shutdown\" | \"not_found\", message: string | null }>"; default = None };
  { owner = "sdk_ts_collab_tool_call_item"; field = "status"; ocaml_field = "sdk_ts_collab_tool_call_item_status"; field_type = "\"in_progress\" | \"completed\" | \"failed\" | \"interrupted\""; default = None };
  { owner = "sdk_ts_function_call_output_item"; field = "id"; ocaml_field = "sdk_ts_function_call_output_item_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_function_call_output_item"; field = "type"; ocaml_field = "sdk_ts_function_call_output_item_type_"; field_type = "\"function_call_output\""; default = None };
  { owner = "sdk_ts_function_call_output_item"; field = "name"; ocaml_field = "sdk_ts_function_call_output_item_name"; field_type = "string"; default = None };
  { owner = "sdk_ts_agent_message_item"; field = "id"; ocaml_field = "sdk_ts_agent_message_item_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_agent_message_item"; field = "type"; ocaml_field = "sdk_ts_agent_message_item_type_"; field_type = "\"agent_message\""; default = None };
  { owner = "sdk_ts_agent_message_item"; field = "text"; ocaml_field = "sdk_ts_agent_message_item_text"; field_type = "string"; default = None };
  { owner = "sdk_ts_agent_message_item"; field = "phase"; ocaml_field = "sdk_ts_agent_message_item_phase"; field_type = "MessagePhase"; default = Some "optional" };
  { owner = "sdk_ts_reasoning_item"; field = "id"; ocaml_field = "sdk_ts_reasoning_item_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_reasoning_item"; field = "type"; ocaml_field = "sdk_ts_reasoning_item_type_"; field_type = "\"reasoning\""; default = None };
  { owner = "sdk_ts_reasoning_item"; field = "text"; ocaml_field = "sdk_ts_reasoning_item_text"; field_type = "string"; default = None };
  { owner = "sdk_ts_web_search_item"; field = "id"; ocaml_field = "sdk_ts_web_search_item_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_web_search_item"; field = "type"; ocaml_field = "sdk_ts_web_search_item_type_"; field_type = "\"web_search\""; default = None };
  { owner = "sdk_ts_web_search_item"; field = "call_id"; ocaml_field = "sdk_ts_web_search_item_call_id"; field_type = "string"; default = Some "optional" };
  { owner = "sdk_ts_web_search_item"; field = "query"; ocaml_field = "sdk_ts_web_search_item_query"; field_type = "string"; default = None };
  { owner = "sdk_ts_error_item"; field = "id"; ocaml_field = "sdk_ts_error_item_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_error_item"; field = "type"; ocaml_field = "sdk_ts_error_item_type_"; field_type = "\"error\""; default = None };
  { owner = "sdk_ts_error_item"; field = "message"; ocaml_field = "sdk_ts_error_item_message"; field_type = "string"; default = None };
  { owner = "sdk_ts_error_item"; field = "severity"; ocaml_field = "sdk_ts_error_item_severity"; field_type = "\"warning\""; default = Some "optional" };
  { owner = "sdk_ts_todo_item"; field = "text"; ocaml_field = "sdk_ts_todo_item_text"; field_type = "string"; default = None };
  { owner = "sdk_ts_todo_item"; field = "completed"; ocaml_field = "sdk_ts_todo_item_completed"; field_type = "boolean"; default = None };
  { owner = "sdk_ts_todo_list_item"; field = "id"; ocaml_field = "sdk_ts_todo_list_item_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_todo_list_item"; field = "type"; ocaml_field = "sdk_ts_todo_list_item_type_"; field_type = "\"todo_list\""; default = None };
  { owner = "sdk_ts_todo_list_item"; field = "items"; ocaml_field = "sdk_ts_todo_list_item_items"; field_type = "TodoItem[]"; default = None };
  { owner = "sdk_ts_thread_item_hook_prompt"; field = "id"; ocaml_field = "sdk_ts_thread_item_hook_prompt_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_thread_item_hook_prompt"; field = "type"; ocaml_field = "sdk_ts_thread_item_hook_prompt_type_"; field_type = "\"hook_prompt\""; default = None };
  { owner = "sdk_ts_thread_item_sub_agent_activity"; field = "id"; ocaml_field = "sdk_ts_thread_item_sub_agent_activity_id"; field_type = "string"; default = None };
  { owner = "sdk_ts_thread_item_sub_agent_activity"; field = "type"; ocaml_field = "sdk_ts_thread_item_sub_agent_activity_type_"; field_type = "\"sub_agent_activity\""; default = None };
  { owner = "sdk_ts_thread_item_sub_agent_activity"; field = "kind"; ocaml_field = "sdk_ts_thread_item_sub_agent_activity_kind"; field_type = "\"interacted\" | \"interrupted\" | \"completed\""; default = None };
  { owner = "sdk_ts_turn"; field = "items"; ocaml_field = "sdk_ts_turn_items"; field_type = "ThreadItem[]"; default = None };
  { owner = "sdk_ts_turn"; field = "finalResponse"; ocaml_field = "sdk_ts_turn_final_response"; field_type = "string"; default = None };
  { owner = "sdk_ts_turn"; field = "usage"; ocaml_field = "sdk_ts_turn_usage"; field_type = "Usage | null"; default = None };
  { owner = "sdk_ts_streamed_turn"; field = "events"; ocaml_field = "sdk_ts_streamed_turn_events"; field_type = "AsyncGenerator<ThreadEvent>"; default = None };
  { owner = "sdk_ts_user_input_text"; field = "type"; ocaml_field = "sdk_ts_user_input_text_type_"; field_type = "\"text\""; default = None };
  { owner = "sdk_ts_user_input_text"; field = "text"; ocaml_field = "sdk_ts_user_input_text_text"; field_type = "string"; default = None };
  { owner = "sdk_ts_user_input_local_image"; field = "type"; ocaml_field = "sdk_ts_user_input_local_image_type_"; field_type = "\"local_image\""; default = None };
  { owner = "sdk_ts_user_input_local_image"; field = "path"; ocaml_field = "sdk_ts_user_input_local_image_path"; field_type = "string"; default = None };
  { owner = "sdk_ts_thread_options"; field = "model"; ocaml_field = "sdk_ts_thread_options_model"; field_type = "string"; default = Some "optional" };
  { owner = "sdk_ts_thread_options"; field = "threadSource"; ocaml_field = "sdk_ts_thread_options_thread_source"; field_type = "string"; default = Some "optional" };
  { owner = "sdk_ts_thread_options"; field = "sandboxMode"; ocaml_field = "sdk_ts_thread_options_sandbox_mode"; field_type = "SandboxMode"; default = Some "optional" };
  { owner = "sdk_ts_thread_options"; field = "workingDirectory"; ocaml_field = "sdk_ts_thread_options_working_directory"; field_type = "string"; default = Some "optional" };
  { owner = "sdk_ts_thread_options"; field = "skipGitRepoCheck"; ocaml_field = "sdk_ts_thread_options_skip_git_repo_check"; field_type = "boolean"; default = Some "optional" };
  { owner = "sdk_ts_thread_options"; field = "modelReasoningEffort"; ocaml_field = "sdk_ts_thread_options_model_reasoning_effort"; field_type = "ModelReasoningEffort"; default = Some "optional" };
  { owner = "sdk_ts_thread_options"; field = "networkAccessEnabled"; ocaml_field = "sdk_ts_thread_options_network_access_enabled"; field_type = "boolean"; default = Some "optional" };
  { owner = "sdk_ts_thread_options"; field = "webSearchMode"; ocaml_field = "sdk_ts_thread_options_web_search_mode"; field_type = "WebSearchMode"; default = Some "optional" };
  { owner = "sdk_ts_thread_options"; field = "webSearchEnabled"; ocaml_field = "sdk_ts_thread_options_web_search_enabled"; field_type = "boolean"; default = Some "optional" };
  { owner = "sdk_ts_thread_options"; field = "approvalPolicy"; ocaml_field = "sdk_ts_thread_options_approval_policy"; field_type = "ApprovalMode"; default = Some "optional" };
  { owner = "sdk_ts_thread_options"; field = "additionalDirectories"; ocaml_field = "sdk_ts_thread_options_additional_directories"; field_type = "string[]"; default = Some "optional" };
  { owner = "sdk_ts_turn_options"; field = "cyberAccessProgram"; ocaml_field = "sdk_ts_turn_options_cyber_access_program"; field_type = "CyberAccessProgram"; default = Some "optional" };
  { owner = "sdk_ts_turn_options"; field = "outputSchema"; ocaml_field = "sdk_ts_turn_options_output_schema"; field_type = "unknown"; default = Some "optional" };
  { owner = "sdk_ts_turn_options"; field = "tools"; ocaml_field = "sdk_ts_turn_options_tools"; field_type = "readonly FunctionTool[]"; default = Some "optional" };
  { owner = "sdk_ts_turn_options"; field = "signal"; ocaml_field = "sdk_ts_turn_options_signal"; field_type = "AbortSignal"; default = Some "optional" };
  { owner = "_GoalOperationState"; field = "thread_id"; ocaml_field = "sdk_py_goal_operation_state_thread_id"; field_type = "str"; default = None };
  { owner = "_GoalOperationState"; field = "logical_turn_id"; ocaml_field = "sdk_py_goal_operation_state_logical_turn_id"; field_type = "str | None"; default = Some "None" };
  { owner = "_GoalOperationState"; field = "current_turn_id"; ocaml_field = "sdk_py_goal_operation_state_current_turn_id"; field_type = "str | None"; default = Some "None" };
  { owner = "_GoalOperationState"; field = "status"; ocaml_field = "sdk_py_goal_operation_state_status"; field_type = "ThreadGoalStatus | None"; default = Some "None" };
  { owner = "_GoalOperationState"; field = "started_turn"; ocaml_field = "sdk_py_goal_operation_state_started_turn"; field_type = "Turn | None"; default = Some "None" };
  { owner = "_GoalOperationState"; field = "completed_turn"; ocaml_field = "sdk_py_goal_operation_state_completed_turn"; field_type = "Turn | None"; default = Some "None" };
  { owner = "_GoalOperationState"; field = "interrupted"; ocaml_field = "sdk_py_goal_operation_state_interrupted"; field_type = "bool"; default = Some "False" };
  { owner = "_GoalOperationState"; field = "interrupt_requested"; ocaml_field = "sdk_py_goal_operation_state_interrupt_requested"; field_type = "bool"; default = Some "False" };
  { owner = "_GoalOperationState"; field = "cleared"; ocaml_field = "sdk_py_goal_operation_state_cleared"; field_type = "bool"; default = Some "False" };
  { owner = "_GoalOperationState"; field = "_condition"; ocaml_field = "sdk_py_goal_operation_state_condition_"; field_type = "threading.Condition"; default = Some "field(default_factory=threading.Condition)" };
  { owner = "_GoalOperationState"; field = "_notifications"; ocaml_field = "sdk_py_goal_operation_state_notifications_"; field_type = "queue.Queue[Notification | BaseException]"; default = Some "field(default_factory=queue.Queue)" };
  { owner = "_GoalOperationState"; field = "_failure"; ocaml_field = "sdk_py_goal_operation_state_failure_"; field_type = "BaseException | None"; default = Some "None" };
  { owner = "_GoalOperationState"; field = "_finished"; ocaml_field = "sdk_py_goal_operation_state_finished_"; field_type = "bool"; default = Some "False" };
  { owner = "_GoalOperationState"; field = "_turn_routing_active"; ocaml_field = "sdk_py_goal_operation_state_turn_routing_active_"; field_type = "bool"; default = Some "False" };
  { owner = "_GoalStreamCursor"; field = "state"; ocaml_field = "sdk_py_goal_stream_cursor_state"; field_type = "_GoalOperationState"; default = None };
  { owner = "_GoalStreamCursor"; field = "started"; ocaml_field = "sdk_py_goal_stream_cursor_started"; field_type = "Turn | None"; default = Some "None" };
  { owner = "_GoalStreamCursor"; field = "last_completed"; ocaml_field = "sdk_py_goal_stream_cursor_last_completed"; field_type = "TurnCompletedNotification | None"; default = Some "None" };
  { owner = "_GoalStreamCursor"; field = "failed_completion"; ocaml_field = "sdk_py_goal_stream_cursor_failed_completion"; field_type = "TurnCompletedNotification | None"; default = Some "None" };
  { owner = "_GoalStreamCursor"; field = "status"; ocaml_field = "sdk_py_goal_stream_cursor_status"; field_type = "ThreadGoalStatus | None"; default = Some "None" };
  { owner = "_GoalStreamCursor"; field = "active"; ocaml_field = "sdk_py_goal_stream_cursor_active"; field_type = "bool"; default = Some "False" };
  { owner = "_GoalStreamCursor"; field = "cleared"; ocaml_field = "sdk_py_goal_stream_cursor_cleared"; field_type = "bool"; default = Some "False" };
  { owner = "_GoalNotificationStream"; field = "state"; ocaml_field = "sdk_py_goal_notification_stream_state"; field_type = "_GoalOperationState"; default = None };
  { owner = "_GoalNotificationStream"; field = "next_notification"; ocaml_field = "sdk_py_goal_notification_stream_next_notification"; field_type = "Callable[[], Notification]"; default = None };
  { owner = "_GoalNotificationStream"; field = "unregister"; ocaml_field = "sdk_py_goal_notification_stream_unregister"; field_type = "Callable[[], None]"; default = None };
  { owner = "_GoalNotificationStream"; field = "cancel_goal"; ocaml_field = "sdk_py_goal_notification_stream_cancel_goal"; field_type = "Callable[[], None]"; default = None };
  { owner = "_GoalNotificationStream"; field = "_cursor"; ocaml_field = "sdk_py_goal_notification_stream_cursor_"; field_type = "_GoalStreamCursor"; default = Some "field(init=False)" };
  { owner = "_GoalNotificationStream"; field = "_pending"; ocaml_field = "sdk_py_goal_notification_stream_pending_"; field_type = "deque[Notification]"; default = Some "field(default_factory=deque)" };
  { owner = "_GoalNotificationStream"; field = "_closed"; ocaml_field = "sdk_py_goal_notification_stream_closed_"; field_type = "bool"; default = Some "False" };
  { owner = "_AsyncGoalNotificationStream"; field = "state"; ocaml_field = "sdk_py_async_goal_notification_stream_state"; field_type = "_GoalOperationState"; default = None };
  { owner = "_AsyncGoalNotificationStream"; field = "next_notification"; ocaml_field = "sdk_py_async_goal_notification_stream_next_notification"; field_type = "Callable[[], Awaitable[Notification]]"; default = None };
  { owner = "_AsyncGoalNotificationStream"; field = "unregister"; ocaml_field = "sdk_py_async_goal_notification_stream_unregister"; field_type = "Callable[[], None]"; default = None };
  { owner = "_AsyncGoalNotificationStream"; field = "cancel_goal"; ocaml_field = "sdk_py_async_goal_notification_stream_cancel_goal"; field_type = "Callable[[], Awaitable[None]]"; default = None };
  { owner = "_AsyncGoalNotificationStream"; field = "_cursor"; ocaml_field = "sdk_py_async_goal_notification_stream_cursor_"; field_type = "_GoalStreamCursor"; default = Some "field(init=False)" };
  { owner = "_AsyncGoalNotificationStream"; field = "_pending"; ocaml_field = "sdk_py_async_goal_notification_stream_pending_"; field_type = "deque[Notification]"; default = Some "field(default_factory=deque)" };
  { owner = "_AsyncGoalNotificationStream"; field = "_closed"; ocaml_field = "sdk_py_async_goal_notification_stream_closed_"; field_type = "bool"; default = Some "False" };
  { owner = "TextInput"; field = "text"; ocaml_field = "sdk_py_text_input_text"; field_type = "str"; default = None };
  { owner = "ImageInput"; field = "url"; ocaml_field = "sdk_py_image_input_url"; field_type = "str"; default = None };
  { owner = "LocalImageInput"; field = "path"; ocaml_field = "sdk_py_local_image_input_path"; field_type = "str"; default = None };
  { owner = "SkillInput"; field = "name"; ocaml_field = "sdk_py_skill_input_name"; field_type = "str"; default = None };
  { owner = "SkillInput"; field = "path"; ocaml_field = "sdk_py_skill_input_path"; field_type = "str"; default = None };
  { owner = "MentionInput"; field = "name"; ocaml_field = "sdk_py_mention_input_name"; field_type = "str"; default = None };
  { owner = "MentionInput"; field = "path"; ocaml_field = "sdk_py_mention_input_path"; field_type = "str"; default = None };
  { owner = "ExternalMessage"; field = "tool_name"; ocaml_field = "sdk_py_external_message_tool_name"; field_type = "str"; default = None };
  { owner = "ExternalMessage"; field = "content"; ocaml_field = "sdk_py_external_message_content"; field_type = "str | Sequence[JsonObject | FunctionCallOutputContentItem]"; default = None };
  { owner = "ExternalMessage"; field = "namespace"; ocaml_field = "sdk_py_external_message_namespace"; field_type = "str | None"; default = Some "None" };
  { owner = "ChatgptLoginHandle"; field = "_client"; ocaml_field = "sdk_py_chatgpt_login_handle_client_"; field_type = "CodexClient"; default = None };
  { owner = "ChatgptLoginHandle"; field = "login_id"; ocaml_field = "sdk_py_chatgpt_login_handle_login_id"; field_type = "str"; default = None };
  { owner = "ChatgptLoginHandle"; field = "auth_url"; ocaml_field = "sdk_py_chatgpt_login_handle_auth_url"; field_type = "str"; default = None };
  { owner = "DeviceCodeLoginHandle"; field = "_client"; ocaml_field = "sdk_py_device_code_login_handle_client_"; field_type = "CodexClient"; default = None };
  { owner = "DeviceCodeLoginHandle"; field = "login_id"; ocaml_field = "sdk_py_device_code_login_handle_login_id"; field_type = "str"; default = None };
  { owner = "DeviceCodeLoginHandle"; field = "verification_url"; ocaml_field = "sdk_py_device_code_login_handle_verification_url"; field_type = "str"; default = None };
  { owner = "DeviceCodeLoginHandle"; field = "user_code"; ocaml_field = "sdk_py_device_code_login_handle_user_code"; field_type = "str"; default = None };
  { owner = "AsyncChatgptLoginHandle"; field = "_codex"; ocaml_field = "sdk_py_async_chatgpt_login_handle_codex_"; field_type = "_AsyncLoginOwner"; default = None };
  { owner = "AsyncChatgptLoginHandle"; field = "login_id"; ocaml_field = "sdk_py_async_chatgpt_login_handle_login_id"; field_type = "str"; default = None };
  { owner = "AsyncChatgptLoginHandle"; field = "auth_url"; ocaml_field = "sdk_py_async_chatgpt_login_handle_auth_url"; field_type = "str"; default = None };
  { owner = "AsyncDeviceCodeLoginHandle"; field = "_codex"; ocaml_field = "sdk_py_async_device_code_login_handle_codex_"; field_type = "_AsyncLoginOwner"; default = None };
  { owner = "AsyncDeviceCodeLoginHandle"; field = "login_id"; ocaml_field = "sdk_py_async_device_code_login_handle_login_id"; field_type = "str"; default = None };
  { owner = "AsyncDeviceCodeLoginHandle"; field = "verification_url"; ocaml_field = "sdk_py_async_device_code_login_handle_verification_url"; field_type = "str"; default = None };
  { owner = "AsyncDeviceCodeLoginHandle"; field = "user_code"; ocaml_field = "sdk_py_async_device_code_login_handle_user_code"; field_type = "str"; default = None };
  { owner = "_TurnState"; field = "id"; ocaml_field = "sdk_py_turn_state_id"; field_type = "str"; default = None };
  { owner = "_TurnState"; field = "thread_id"; ocaml_field = "sdk_py_turn_state_thread_id"; field_type = "str | None"; default = Some "None" };
  { owner = "_TurnState"; field = "events"; ocaml_field = "sdk_py_turn_state_events"; field_type = "dict[int, NotificationQueueItem]"; default = Some "field(default_factory=dict)" };
  { owner = "_TurnState"; field = "first_event"; ocaml_field = "sdk_py_turn_state_first_event"; field_type = "int"; default = Some "0" };
  { owner = "_TurnState"; field = "next_event"; ocaml_field = "sdk_py_turn_state_next_event"; field_type = "int"; default = Some "0" };
  { owner = "_TurnState"; field = "subscribers"; ocaml_field = "sdk_py_turn_state_subscribers"; field_type = "dict[object, int]"; default = Some "field(default_factory=dict)" };
  { owner = "_TurnState"; field = "completed"; ocaml_field = "sdk_py_turn_state_completed"; field_type = "bool"; default = Some "False" };
  { owner = "ParsedTurnResult"; field = "id"; ocaml_field = "sdk_py_parsed_turn_result_id"; field_type = "str"; default = None };
  { owner = "ParsedTurnResult"; field = "status"; ocaml_field = "sdk_py_parsed_turn_result_status"; field_type = "TurnStatus"; default = None };
  { owner = "ParsedTurnResult"; field = "error"; ocaml_field = "sdk_py_parsed_turn_result_error"; field_type = "TurnError | None"; default = None };
  { owner = "ParsedTurnResult"; field = "started_at"; ocaml_field = "sdk_py_parsed_turn_result_started_at"; field_type = "int | None"; default = None };
  { owner = "ParsedTurnResult"; field = "completed_at"; ocaml_field = "sdk_py_parsed_turn_result_completed_at"; field_type = "int | None"; default = None };
  { owner = "ParsedTurnResult"; field = "duration_ms"; ocaml_field = "sdk_py_parsed_turn_result_duration_ms"; field_type = "int | None"; default = None };
  { owner = "ParsedTurnResult"; field = "final_response"; ocaml_field = "sdk_py_parsed_turn_result_final_response"; field_type = "str | None"; default = None };
  { owner = "ParsedTurnResult"; field = "items"; ocaml_field = "sdk_py_parsed_turn_result_items"; field_type = "list[ThreadItem]"; default = None };
  { owner = "ParsedTurnResult"; field = "usage"; ocaml_field = "sdk_py_parsed_turn_result_usage"; field_type = "ThreadTokenUsage | None"; default = None };
  { owner = "ParsedTurnResult"; field = "parsed"; ocaml_field = "sdk_py_parsed_turn_result_parsed"; field_type = "OutputT"; default = None };
  { owner = "TurnResult"; field = "id"; ocaml_field = "sdk_py_turn_result_id"; field_type = "str"; default = None };
  { owner = "TurnResult"; field = "status"; ocaml_field = "sdk_py_turn_result_status"; field_type = "TurnStatus"; default = None };
  { owner = "TurnResult"; field = "error"; ocaml_field = "sdk_py_turn_result_error"; field_type = "TurnError | None"; default = None };
  { owner = "TurnResult"; field = "started_at"; ocaml_field = "sdk_py_turn_result_started_at"; field_type = "int | None"; default = None };
  { owner = "TurnResult"; field = "completed_at"; ocaml_field = "sdk_py_turn_result_completed_at"; field_type = "int | None"; default = None };
  { owner = "TurnResult"; field = "duration_ms"; ocaml_field = "sdk_py_turn_result_duration_ms"; field_type = "int | None"; default = None };
  { owner = "TurnResult"; field = "final_response"; ocaml_field = "sdk_py_turn_result_final_response"; field_type = "str | None"; default = None };
  { owner = "TurnResult"; field = "items"; ocaml_field = "sdk_py_turn_result_items"; field_type = "list[ThreadItem]"; default = None };
  { owner = "TurnResult"; field = "usage"; ocaml_field = "sdk_py_turn_result_usage"; field_type = "ThreadTokenUsage | None"; default = None };
  { owner = "CheckoutCapabilities"; field = "command"; ocaml_field = "sdk_py_checkout_capabilities_command"; field_type = "tuple[str, ...]"; default = None };
  { owner = "CheckoutCapabilities"; field = "cwd"; ocaml_field = "sdk_py_checkout_capabilities_cwd"; field_type = "str | None"; default = None };
  { owner = "CheckoutCapabilities"; field = "env"; ocaml_field = "sdk_py_checkout_capabilities_env"; field_type = "dict[str, str]"; default = None };
  { owner = "Thread"; field = "_client"; ocaml_field = "sdk_py_thread_client_"; field_type = "CodexClient"; default = None };
  { owner = "Thread"; field = "id"; ocaml_field = "sdk_py_thread_id"; field_type = "str"; default = None };
  { owner = "AsyncThread"; field = "_codex"; ocaml_field = "sdk_py_async_thread_codex_"; field_type = "AsyncCodex"; default = None };
  { owner = "AsyncThread"; field = "id"; ocaml_field = "sdk_py_async_thread_id"; field_type = "str"; default = None };
  { owner = "TurnHandle"; field = "_client"; ocaml_field = "sdk_py_turn_handle_client_"; field_type = "CodexClient"; default = None };
  { owner = "TurnHandle"; field = "thread_id"; ocaml_field = "sdk_py_turn_handle_thread_id"; field_type = "str"; default = None };
  { owner = "TurnHandle"; field = "id"; ocaml_field = "sdk_py_turn_handle_id"; field_type = "str"; default = None };
  { owner = "TurnHandle"; field = "_subscription"; ocaml_field = "sdk_py_turn_handle_subscription_"; field_type = "_TurnSubscription"; default = Some "field(init=False, repr=False, compare=False)" };
  { owner = "AsyncTurnHandle"; field = "_codex"; ocaml_field = "sdk_py_async_turn_handle_codex_"; field_type = "AsyncCodex"; default = None };
  { owner = "AsyncTurnHandle"; field = "thread_id"; ocaml_field = "sdk_py_async_turn_handle_thread_id"; field_type = "str"; default = None };
  { owner = "AsyncTurnHandle"; field = "id"; ocaml_field = "sdk_py_async_turn_handle_id"; field_type = "str"; default = None };
  { owner = "AsyncTurnHandle"; field = "_subscription"; ocaml_field = "sdk_py_async_turn_handle_subscription_"; field_type = "_TurnSubscription"; default = Some "field(init=False, repr=False, compare=False)" };
  { owner = "_ThreadStartLock"; field = "lock"; ocaml_field = "sdk_py_thread_start_lock_lock"; field_type = "LockType"; default = Some "field(default_factory=threading.Lock)" };
  { owner = "_ThreadStartLock"; field = "users"; ocaml_field = "sdk_py_thread_start_lock_users"; field_type = "int"; default = Some "0" };
  { owner = "CodexBinResolverOps"; field = "installed_codex_path"; ocaml_field = "sdk_py_codex_bin_resolver_ops_installed_codex_path"; field_type = "Callable[[], Path]"; default = None };
  { owner = "CodexBinResolverOps"; field = "path_exists"; ocaml_field = "sdk_py_codex_bin_resolver_ops_path_exists"; field_type = "Callable[[Path], bool]"; default = None };
  { owner = "CodexConfig"; field = "codex_bin"; ocaml_field = "sdk_py_codex_config_codex_bin"; field_type = "str | None"; default = Some "None" };
  { owner = "CodexConfig"; field = "launch_args_override"; ocaml_field = "sdk_py_codex_config_launch_args_override"; field_type = "tuple[str, ...] | None"; default = Some "None" };
  { owner = "CodexConfig"; field = "config_overrides"; ocaml_field = "sdk_py_codex_config_config_overrides"; field_type = "tuple[str, ...]"; default = Some "()" };
  { owner = "CodexConfig"; field = "cwd"; ocaml_field = "sdk_py_codex_config_cwd"; field_type = "str | None"; default = Some "None" };
  { owner = "CodexConfig"; field = "env"; ocaml_field = "sdk_py_codex_config_env"; field_type = "dict[str, str] | None"; default = Some "None" };
  { owner = "CodexConfig"; field = "client_name"; ocaml_field = "sdk_py_codex_config_client_name"; field_type = "str"; default = Some "'codex_python_sdk'" };
  { owner = "CodexConfig"; field = "client_title"; ocaml_field = "sdk_py_codex_config_client_title"; field_type = "str"; default = Some "'Codex Python SDK'" };
  { owner = "CodexConfig"; field = "client_version"; ocaml_field = "sdk_py_codex_config_client_version"; field_type = "str"; default = Some "SDK_VERSION" };
  { owner = "CodexConfig"; field = "experimental_api"; ocaml_field = "sdk_py_codex_config_experimental_api"; field_type = "bool"; default = Some "True" };
  { owner = "UnknownNotification"; field = "params"; ocaml_field = "sdk_py_unknown_notification_params"; field_type = "JsonObject"; default = None };
  { owner = "Notification"; field = "method"; ocaml_field = "sdk_py_notification_method_"; field_type = "str"; default = None };
  { owner = "Notification"; field = "payload"; ocaml_field = "sdk_py_notification_payload"; field_type = "NotificationPayload"; default = None };
  { owner = "ServerInfo"; field = "name"; ocaml_field = "sdk_py_server_info_name"; field_type = "str | None"; default = Some "None" };
  { owner = "ServerInfo"; field = "version"; ocaml_field = "sdk_py_server_info_version"; field_type = "str | None"; default = Some "None" };
  { owner = "InitializeResponse"; field = "serverInfo"; ocaml_field = "sdk_py_initialize_response_server_info"; field_type = "ServerInfo | None"; default = Some "None" };
  { owner = "InitializeResponse"; field = "userAgent"; ocaml_field = "sdk_py_initialize_response_user_agent"; field_type = "str | None"; default = Some "None" };
  { owner = "InitializeResponse"; field = "platformFamily"; ocaml_field = "sdk_py_initialize_response_platform_family"; field_type = "str | None"; default = Some "None" };
  { owner = "InitializeResponse"; field = "platformOs"; ocaml_field = "sdk_py_initialize_response_platform_os"; field_type = "str | None"; default = Some "None" };
]

(* sdk/typescript/src/index.ts re-exports *)
let ts_index_exports : (string * string) list = [
  ("ThreadEvent", "./events");
  ("ThreadStartedEvent", "./events");
  ("TurnStartedEvent", "./events");
  ("TurnCompletedEvent", "./events");
  ("TurnFailedEvent", "./events");
  ("ItemStartedEvent", "./events");
  ("ItemUpdatedEvent", "./events");
  ("ItemCompletedEvent", "./events");
  ("ThreadError", "./events");
  ("ThreadErrorEvent", "./events");
  ("Usage", "./events");
  ("ThreadItem", "./items");
  ("AgentMessageItem", "./items");
  ("MessagePhase", "./items");
  ("ReasoningItem", "./items");
  ("CommandExecutionItem", "./items");
  ("FileChangeItem", "./items");
  ("McpToolCallItem", "./items");
  ("ToolCallItem", "./items");
  ("CollabToolCallItem", "./items");
  ("FunctionCallOutputItem", "./items");
  ("WebSearchItem", "./items");
  ("TodoListItem", "./items");
  ("ErrorItem", "./items");
  ("Thread", "./thread");
  ("RunResult", "./thread");
  ("RunStreamedResult", "./thread");
  ("Input", "./thread");
  ("UserInput", "./thread");
  ("FunctionTool", "./functionTools");
  ("Codex", "./codex");
  ("CodexOptions", "./codexOptions");
  ("ThreadOptions", "./threadOptions");
  ("ApprovalMode", "./threadOptions");
  ("SandboxMode", "./threadOptions");
  ("ModelReasoningEffort", "./threadOptions");
  ("WebSearchMode", "./threadOptions");
  ("CyberAccessProgram", "./turnOptions");
  ("TurnOptions", "./turnOptions");
]

(* sdk/python/src/openai_codex/__init__.py __all__ *)
let py_init_exports : string list = [
  "__version__";
  "CodexConfig";
  "Codex";
  "AsyncCodex";
  "ApprovalMode";
  "Sandbox";
  "ChatgptLoginHandle";
  "DeviceCodeLoginHandle";
  "AsyncChatgptLoginHandle";
  "AsyncDeviceCodeLoginHandle";
  "Thread";
  "AsyncThread";
  "TurnHandle";
  "AsyncTurnHandle";
  "ParsedTurnResult";
  "TurnResult";
  "Input";
  "InputItem";
  "RunInput";
  "ExternalMessage";
  "TextInput";
  "ImageInput";
  "LocalImageInput";
  "SkillInput";
  "MentionInput";
  "retry_on_overload";
  "CodexError";
  "OutputParseError";
  "TransportClosedError";
  "JsonRpcError";
  "CodexRpcError";
  "ParseError";
  "InvalidRequestError";
  "MethodNotFoundError";
  "InvalidParamsError";
  "InternalRpcError";
  "ServerBusyError";
  "RetryLimitExceededError";
  "is_retryable_error";
]

(* sdk/python/src/openai_codex/types.py __all__ *)
let py_types_exports : string list = [
  "Account";
  "AccountLoginCompletedNotification";
  "ApprovalsReviewer";
  "AskForApproval";
  "CancelLoginAccountResponse";
  "CancelLoginAccountStatus";
  "GetAccountResponse";
  "InitializeResponse";
  "JsonObject";
  "ModelListResponse";
  "Notification";
  "Personality";
  "PlanType";
  "ReasoningEffort";
  "ReasoningSummary";
  "SandboxMode";
  "SandboxPolicy";
  "SortDirection";
  "ThreadArchiveResponse";
  "ThreadCompactStartResponse";
  "ThreadItem";
  "ThreadListCwdFilter";
  "ThreadListResponse";
  "ThreadReadResponse";
  "ThreadSetNameResponse";
  "ThreadSortKey";
  "ThreadSource";
  "ThreadSourceKind";
  "ThreadStartSource";
  "ThreadTokenUsage";
  "ThreadTokenUsageUpdatedNotification";
  "Turn";
  "TurnCompletedNotification";
  "TurnError";
  "TurnInterruptResponse";
  "TurnStatus";
  "TurnSteerResponse";
]

(* errors.py hierarchy: (class, parent, file) *)
let exception_hierarchy : (string * string * string) list = [
  ("_GoalStreamClosed", "Exception", "_goal.py");
  ("OutputParseError", "CodexError", "_output.py");
  ("CodexError", "Exception", "errors.py");
  ("JsonRpcError", "CodexError", "errors.py");
  ("TransportClosedError", "CodexError", "errors.py");
  ("CodexRpcError", "JsonRpcError", "errors.py");
  ("ParseError", "CodexRpcError", "errors.py");
  ("InvalidRequestError", "CodexRpcError", "errors.py");
  ("MethodNotFoundError", "CodexRpcError", "errors.py");
  ("InvalidParamsError", "CodexRpcError", "errors.py");
  ("InternalRpcError", "CodexRpcError", "errors.py");
  ("ServerBusyError", "CodexRpcError", "errors.py");
  ("RetryLimitExceededError", "ServerBusyError", "errors.py");
]

(* errors.map_jsonrpc_error fixed code mapping; the -32099..-32000
   server-error range maps to ServerBusyError /
   RetryLimitExceededError / CodexRpcError by overload detection. *)
let jsonrpc_error_code_classes : (int * string) list =
  [ (-32700, "ParseError"); (-32600, "InvalidRequestError");
    (-32601, "MethodNotFoundError"); (-32602, "InvalidParamsError");
    (-32603, "InternalRpcError") ]

let jsonrpc_server_error_range = (-32099, -32000)

