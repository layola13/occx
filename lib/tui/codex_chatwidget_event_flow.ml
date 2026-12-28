(* ChatWidget event-flow order semantics.
   Upstream: chatwidget.rs + chatwidget/{protocol,
   interaction,input_flow,input_submission,streaming,
   notifications,protocol_requests}.rs at 52baeae: per file,
   fn definition order (handler surface), enum variants
   (state machines), and match-arm heads in source order
   (ServerNotification/AppEvent/KeyCode dispatch evaluation
   order = event-flow ordering semantics).
   ococ reuse: mini_live loop + tui_notty events at wiring;
   ordering/wording is codex surface, transcribed new. *)

(* chatwidget.rs: 2356 lines *)
let chatwidget_fns = [
  "normalize_thread_name";
  "is_replay";
  "replay_kind";
  "exec_approval_request_from_params";
  "patch_approval_request_from_params";
  "token_usage_info_from_app_server";
  "set_collab_agent_metadata";
  "collab_agent_metadata";
  "restore_retry_status_header_if_present";
  "open_feedback";
  "open_feedback_note";
  "open_app_link_view";
  "dismiss_app_server_request";
  "open_feedback_consent";
  "open_feature_enable_prompt";
  "open_memories_popup";
  "set_memory_settings";
  "sync_context_window_visibility";
  "set_token_info";
  "apply_token_info";
  "context_remaining_percent";
  "context_used_tokens";
  "reset_review_mode";
  "handle_history_entry_response";
  "pre_draw_tick";
  "refresh_terminal_program_status";
  "flush_active_cell";
  "has_completed_tool_activity";
  "flush_completed_tool_activity";
  "add_to_history";
  "add_boxed_history";
  "take_history_insertion_prefix";
  "enter_review_mode_with_hint";
  "exit_review_mode_after_item";
  "remember_optimistic_user_message";
  "on_committed_user_message";
  "on_user_message_display";
  "request_immediate_exit";
  "request_quit_without_confirmation";
  "show_shutdown_in_progress";
  "frame_requester";
  "request_redraw";
  "bump_active_cell_revision";
  "finalize_active_cell_as_failed";
  "set_pending_thread_approvals";
  "clear_thread_rename_block";
  "set_thread_rename_block_message";
  "set_interrupted_turn_notice_mode";
  "add_debug_config_output";
  "add_ps_output";
  "clean_background_terminals";
  "plugins_for_mentions";
  "placeholder_session_header_cell";
  "apply_session_info_cell";
  "add_command_feedback";
  "add_info_message";
  "add_memories_enable_notice";
  "add_plain_history_lines";
  "add_warning_message";
  "add_server_version_warning";
  "add_error_message";
  "add_app_server_stub_message";
  "add_mcp_output";
  "clear_mcp_inventory_loading";
  "on_mcp_server_names";
  "apply_file_search_result";
  "current_stream_width";
  "raw_output_mode";
  "history_render_mode";
  "set_raw_output_mode";
  "raw_output_mode_notice";
  "set_raw_output_mode_and_notify";
  "toggle_raw_output_mode_and_notify";
  "on_terminal_resize";
  "resize_owned_conversation";
  "has_active_agent_stream";
  "has_active_plan_stream";
  "is_plan_streaming_in_tui";
  "composer_is_empty";
  "composer_is_vim_enabled";
  "is_task_running_for_test";
  "toggle_vim_mode_and_notify";
  "is_normal_backtrack_mode";
  "should_handle_vim_insert_escape";
  "insert_str";
  "set_remote_image_urls";
  "take_remote_image_urls";
  "remote_image_urls";
  "pending_thread_approvals";
  "has_active_view";
  "has_active_modal";
  "queued_prompt_needs_draw";
  "begin_prompt_draw";
  "show_esc_backtrack_hint";
  "clear_esc_backtrack_hint";
  "refresh_skills_for_current_cwd";
  "submit_op";
  "append_message_history_entry";
  "prepare_local_op_submission";
  "refresh_plugin_mentions";
  "cloud_sign_in_changed";
  "on_plugin_mentions_loaded";
  "sync_plugin_mentions_config";
  "token_usage";
  "restored_running_turn_id";
  "last_turn_id";
  "thread_id";
  "thread_name";
  "rollout_path";
  "active_cell_transcript_key";
  "active_cell_transcript_hyperlink_lines";
  "active_cell_transcript_lines";
  "config_ref";
  "status_line_text";
  "status_line_content";
  "clear_token_usage";
  "has_websocket_timing_metrics";
  "drop";
  "extract_first_bold";
]

let chatwidget_enums = [
  ("ExternalEditorState", "Requested | Active");
  ("PendingCloudStatus", "AwaitingTurn | CheckingIdle(String");
  ("CodexOpTarget", "Direct(UnboundedSender<AppCommand>) | AppEvent");
  ("InterruptedTurnNoticeMode", "Suppress");
  ("ReplayKind", "ResumeInitialMessages | ThreadSnapshot");
  ("SessionConfiguredDisplay", "Normal | SideConversation");
  ("TurnAbortReason", "Interrupted | BudgetLimited");
  ("ThreadItemRenderSource", "Live | Replay(ReplayKind)");
]

let chatwidget_match_arms_in_order = [
  "AppEvent::InsertHistoryCell";
  "Event::InsertHistoryCell";
]

(* chatwidget/protocol.rs: 984 lines *)
let chatwidget_protocol_fns = [
  "set_awaiting_cloud_turn";
  "uses_cloud_stream_keys";
  "on_keyed_agent_message_delta";
  "apply_parked_notification";
  "handle_server_notification";
  "handle_turn_completed_notification";
  "handle_item_started_notification";
  "handle_item_completed_notification";
  "final_agent_message";
  "needs_agent_message";
]

let chatwidget_protocol_enums = []

let chatwidget_protocol_match_arms_in_order = [
  "ServerNotification::TurnStarted";
  "ServerNotification::TurnCompleted";
  "ServerNotification::McpServerOauthLoginCompleted";
  "ServerNotification::ThreadTokenUsageUpdated";
  "ServerNotification::ThreadNameUpdated";
  "ServerNotification::ThreadGoalUpdated";
  "ServerNotification::ThreadGoalCleared";
  "ServerNotification::ThreadSettingsUpdated";
  "ServerNotification::ThreadStatusChanged";
  "ServerNotification::TurnStarted";
  "ServerNotification::TurnCompleted";
  "ServerNotification::ItemStarted";
  "ServerNotification::McpToolCallProgress";
  "ServerNotification::ItemCompleted";
  "ServerNotification::AgentMessageDelta";
  "ServerNotification::PlanDelta";
  "ServerNotification::ReasoningSummaryTextDelta";
  "ServerNotification::ReasoningTextDelta";
  "ServerNotification::ReasoningSummaryPartAdded";
  "ServerNotification::TerminalInteraction";
  "ServerNotification::CommandExecutionOutputDelta";
  "ServerNotification::FileChangeOutputDelta";
  "ServerNotification::TurnDiffUpdated";
  "ServerNotification::TurnPlanUpdated";
  "ServerNotification::HookStarted";
  "ServerNotification::HookCompleted";
  "ServerNotification::Error";
  "ServerNotification::SkillsChanged";
  "ServerNotification::ModelRerouted";
  "ServerNotification::ModelVerification";
  "ServerNotification::ModelSafetyBufferingUpdated";
  "ServerNotification::TurnModerationMetadata";
  "ServerNotification::AuthRecoveryStarted";
  "ServerNotification::AuthRecoveryCompleted";
  "ServerNotification::Warning";
  "ServerNotification::GuardianWarning";
  "ServerNotification::StrictReviewRequired";
  "ServerNotification::DeprecationNotice";
  "ServerNotification::ConfigWarning";
  "ServerNotification::McpServerStatusUpdated";
  "ServerNotification::ItemGuardianApprovalReviewStarted";
  "ServerNotification::ItemGuardianApprovalReviewCompleted";
  "ServerNotification::ThreadClosed";
  "ServerNotification::ThreadRealtimeStarted";
  "ServerNotification::ThreadRealtimeTranscriptDelta";
  "ServerNotification::ThreadRealtimeTranscriptDone";
  "ServerNotification::ThreadRealtimeError";
  "ServerNotification::ThreadRealtimeClosed";
  "ServerNotification::ThreadProjectUpdated";
  "ServerNotification::ContextCompacted";
]

(* chatwidget/interaction.rs: 1003 lines *)
let chatwidget_interaction_fns = [
  "current_patch_approval";
  "clear_composer_selection";
  "end_composer_drag";
  "cancel_composer_primary";
  "copy_composer_selection";
  "copy_composer_selection_on_release";
  "set_composer_cursor";
  "handle_composer_mouse";
  "clipboard_paste_target";
  "prepare_composer_mouse";
  "agents_navigation_key_available";
  "cancel_vim_count";
  "keymap_contexts";
  "set_key_chord_pending";
  "take_key_chord_reset";
  "suppress_current_view_key_until_release";
  "inherit_view_transition_key_guard";
  "set_view_transition_key_guard";
  "resume_task_input";
  "protect_modal_from_held_activation_key";
  "consume_view_transition_key_event";
  "handle_key_event";
  "set_new_backend_control";
  "can_choose_new_backend";
  "visible_new_backend_control";
  "interrupts_acknowledged_steer";
  "ignore_late_interrupt";
  "handle_key_event_with_activation_key";
  "can_attach_clipboard_image";
  "attach_clipboard_images";
  "attach_images";
  "composer_text_revision";
  "composer_text_with_pending";
  "apply_external_edit";
  "external_editor_state";
  "set_external_editor_state";
  "set_footer_hint_override";
  "dismiss_provider_view";
  "show_selection_view";
  "show_bottom_pane_view";
  "take_active_view";
  "replace_bottom_pane_view_if_present";
  "selected_index_for_present_view";
  "selected_index_for_active_view";
  "replace_selection_view_if_present";
  "shortcut_overlay_visible";
  "shortcut_guide_is_keyboard";
  "handle_shortcut_guide_event";
  "no_modal_or_popup_active";
  "complete_deferred_mention";
  "completion_can_yield_focus";
  "can_launch_external_editor";
  "can_run_ctrl_l_clear_now";
  "prepare_last_response_copy";
  "show_selection_copy_result";
  "show_copy_result";
  "last_agent_markdown_text";
  "show_rename_prompt";
  "apply_thread_name_suggestion";
  "ensure_thread_rename_allowed";
  "handle_paste";
  "is_in_paste_burst";
  "flush_pending_composer_input";
  "handle_paste_burst_tick";
  "prepare_typing_preview";
  "finish_typing_preview";
  "handle_handoff_paste_tick";
  "finish_paste_burst_tick";
  "on_ctrl_c";
  "is_ctrl_d_press";
  "on_ctrl_d";
  "quit_shortcut_active_for";
  "arm_quit_shortcut";
  "is_cancellable_work_active";
  "is_agent_turn_running";
  "is_active_goal_turn_running";
  "pause_active_goal_for_interrupt";
]

let chatwidget_interaction_enums = []

let chatwidget_interaction_match_arms_in_order = []

(* chatwidget/input_flow.rs: 624 lines *)
let chatwidget_input_flow_fns = [
  "set_parent_owned_thread";
  "cloud_input_waiting";
  "handle_composer_input_result";
  "defer_input_until_settings_applied";
  "on_modal_or_popup_closed";
  "resume_queue_after_dispatch";
  "queue_user_message";
  "set_queue_submissions_until_session_configured";
  "queue_user_message_with_options";
  "queue_user_message_with_options_and_source";
  "maybe_send_next_queued_input";
  "is_user_turn_pending_or_running";
  "only_user_shell_commands_running";
  "refresh_pending_input_preview";
  "submit_user_message_with_mode";
  "queued_user_message_texts";
]

let chatwidget_input_flow_enums = []

let chatwidget_input_flow_match_arms_in_order = []

(* chatwidget/input_submission.rs: 763 lines *)
let chatwidget_input_submission_fns = [
  "set_task_mentions_enabled";
  "task_mentions_enabled";
  "can_mention_cloud_from_local";
  "on_cloud_tasks_available";
  "on_task_search_result";
  "user_message_from_submission";
  "submit_shell_command";
  "reject_user_shell_command";
  "submit_shell_command_with_history";
  "submit_queued_shell_prompt";
  "submit_user_message";
  "submit_prompt";
  "submit_user_message_with_shell_escape_policy";
  "prepare_safety_recourse_rewrite";
  "submit_user_message_with_history_and_shell_escape_policy";
  "submit_user_message_with_prepared_images";
  "restore_blocked_image_submission";
]

let chatwidget_input_submission_enums = []

let chatwidget_input_submission_match_arms_in_order = []

(* chatwidget/streaming.rs: 1027 lines *)
let chatwidget_streaming_fns = [
  "streamed_message_matches_completed";
  "visualizations";
  "refresh_reasoning_heading";
  "on_reasoning_item_started";
  "restore_reasoning_status_header";
  "flush_answer_and_plan_streams";
  "flush_answer_stream_with_separator";
  "flush_answer_stream";
  "finish_answer_stream";
  "streamed_answers";
  "stream_controllers_idle";
  "maybe_restore_status_indicator_after_stream_idle";
  "side_draft";
  "side_work";
  "finalize_completed_assistant_message";
  "on_agent_message_delta";
  "on_plan_delta";
  "on_plan_item_completed";
  "replace_reasoning_parts";
  "on_agent_reasoning_delta";
  "on_agent_reasoning_final";
  "on_reasoning_section_break";
  "on_stream_error";
  "cloud_response_order";
  "reconcile_corrected_cloud_copy";
  "on_agent_message_item_completed";
  "on_commit_tick";
  "run_commit_tick";
  "run_catch_up_commit_tick";
  "run_commit_tick_with_scope";
  "flush_interrupt_queue";
  "flush_interrupt_activity";
  "defer_or_handle";
  "handle_stream_finished";
  "handle_streaming_delta";
  "active_cell_is_stream_tail";
  "has_active_stream_tail";
  "sync_active_stream_tail";
  "clear_active_stream_tail";
]

let chatwidget_streaming_enums = []

let chatwidget_streaming_match_arms_in_order = []

(* chatwidget/notifications.rs: 126 lines *)
let chatwidget_notifications_fns = [
  "notify";
  "maybe_post_pending_notification";
  "display";
  "type_name";
  "priority";
  "allowed_for";
  "agent_turn_preview";
  "user_input_request_summary";
]

let chatwidget_notifications_enums = []

let chatwidget_notifications_match_arms_in_order = []

(* chatwidget/protocol_requests.rs: 181 lines *)
let chatwidget_protocol_requests_fns = [
  "handle_server_request";
  "on_patch_apply_output_delta";
  "on_guardian_review_notification";
  "on_shutdown_complete";
  "on_turn_diff";
  "on_deprecation_notice";
]

let chatwidget_protocol_requests_enums = []

let chatwidget_protocol_requests_match_arms_in_order = []


(* First-use occurrence order of event variants per file
   (event-flow sequence semantics) *)
let chatwidget_event_sequence = [
  "AppEvent::EnableFeatureForNewThreads";
  "AppEvent::InsertHistoryCell";
  "AppEvent::InsertRecoveredHistoryCell";
  "AppEvent::InsertHistoryCell";
  "AppEvent::Exit";
  "AppEvent::InsertHistoryCell";
  "AppEvent::FetchMcpInventory";
  "AppEvent::CodexOp";
  "AppEvent::AppendMessageHistoryEntry";
  "AppEvent::RefreshPluginMentions";
  "AppEvent::StopRealtimeConversation";
]

let chatwidget_protocol_event_sequence = [
  "ServerNotification::TurnStarted";
  "ServerNotification::TurnCompleted";
  "ServerNotification::McpServerStatusUpdated";
  "ServerNotification::TurnStarted";
  "ServerNotification::ItemStarted";
  "ServerNotification::Error";
  "ServerNotification::ThreadNameUpdated";
  "ServerNotification::ThreadGoalCleared";
  "ServerNotification::ThreadGoalUpdated";
  "ServerNotification::McpServerOauthLoginCompleted";
  "ServerNotification::ThreadTokenUsageUpdated";
  "ServerNotification::ThreadNameUpdated";
  "ServerNotification::ThreadGoalUpdated";
  "ServerNotification::ThreadGoalCleared";
  "ServerNotification::ThreadSettingsUpdated";
  "ServerNotification::ThreadStatusChanged";
  "ServerNotification::TurnStarted";
  "ServerNotification::TurnCompleted";
  "ServerNotification::ItemStarted";
  "ServerNotification::McpToolCallProgress";
  "ServerNotification::ItemCompleted";
  "ServerNotification::AgentMessageDelta";
  "ServerNotification::PlanDelta";
  "ServerNotification::ReasoningSummaryTextDelta";
  "ServerNotification::ReasoningTextDelta";
  "ServerNotification::ReasoningSummaryPartAdded";
  "ServerNotification::TerminalInteraction";
  "ServerNotification::CommandExecutionOutputDelta";
  "ServerNotification::FileChangeOutputDelta";
  "ServerNotification::TurnDiffUpdated";
  "ServerNotification::TurnPlanUpdated";
  "ServerNotification::HookStarted";
  "ServerNotification::HookCompleted";
  "ServerNotification::Error";
  "ServerNotification::SkillsChanged";
  "ServerNotification::ModelRerouted";
  "ServerNotification::ModelVerification";
  "ServerNotification::ModelSafetyBufferingUpdated";
  "ServerNotification::TurnModerationMetadata";
  "ServerNotification::AuthRecoveryStarted";
  "ServerNotification::AuthRecoveryCompleted";
  "ServerNotification::Warning";
  "ServerNotification::GuardianWarning";
  "ServerNotification::StrictReviewRequired";
  "AppEvent::InsertHistoryCell";
  "ServerNotification::DeprecationNotice";
  "ServerNotification::ConfigWarning";
  "ServerNotification::McpServerStatusUpdated";
  "ServerNotification::ItemGuardianApprovalReviewStarted";
  "ServerNotification::ItemGuardianApprovalReviewCompleted";
  "ServerNotification::ThreadClosed";
  "ServerNotification::ThreadRealtimeStarted";
  "ServerNotification::ThreadRealtimeTranscriptDelta";
  "ServerNotification::ThreadRealtimeTranscriptDone";
  "ServerNotification::ThreadRealtimeError";
  "ServerNotification::ThreadRealtimeClosed";
  "ServerNotification::ThreadRealtimeStarted";
  "ServerNotification::ThreadRealtimeTranscriptDelta";
  "ServerNotification::ThreadRealtimeTranscriptDone";
  "ServerNotification::ThreadRealtimeError";
  "ServerNotification::ThreadRealtimeClosed";
  "ServerNotification::ServerRequestResolved";
  "ServerNotification::AccountUpdated";
  "ServerNotification::GatewayOAuthChanged";
  "ServerNotification::AccountRateLimitsUpdated";
  "ServerNotification::ThreadStarted";
  "ServerNotification::ThreadReadStateChanged";
  "ServerNotification::ThreadSectionChanged";
  "ServerNotification::ThreadReverted";
  "ServerNotification::ThreadQueueChanged";
  "ServerNotification::ThreadPredictionUpdated";
  "ServerNotification::ThreadArchived";
  "ServerNotification::ThreadDeleted";
  "ServerNotification::ThreadUnarchived";
  "ServerNotification::ThreadAttachmentUpdated";
  "ServerNotification::RawResponseItemCompleted";
  "ServerNotification::RawResponseCompleted";
  "ServerNotification::CommandExecOutputDelta";
  "ServerNotification::ProcessOutputDelta";
  "ServerNotification::ProcessExited";
  "ServerNotification::ThreadSampleTextDelta";
  "ServerNotification::McpServerEventStream";
  "ServerNotification::FileChangePatchUpdated";
  "ServerNotification::AppListUpdated";
  "ServerNotification::EnvironmentConnected";
  "ServerNotification::EnvironmentDisconnected";
  "ServerNotification::RemoteControlStatusChanged";
  "ServerNotification::ExternalAgentConfigImportProgress";
  "ServerNotification::ExternalAgentConfigImportCompleted";
  "ServerNotification::FsChanged";
  "ServerNotification::ThreadSearchPartial";
  "ServerNotification::FuzzyFileSearchSessionUpdated";
  "ServerNotification::FuzzyFileSearchSessionCompleted";
  "ServerNotification::ThreadRealtimeSdp";
  "ServerNotification::ThreadRealtimeItemAdded";
  "ServerNotification::ThreadRealtimeItemStarted";
  "ServerNotification::ThreadRealtimeItemTranscriptDelta";
  "ServerNotification::ThreadRealtimeItemCompleted";
  "ServerNotification::ThreadRealtimeOutputAudioDelta";
  "ServerNotification::WindowsWorldWritableWarning";
  "ServerNotification::WindowsSandboxSetupCompleted";
  "ServerNotification::AccountLoginCompleted";
  "ServerNotification::ProjectChanged";
  "ServerNotification::ThreadProjectUpdated";
  "ServerNotification::ContextCompacted";
]

let chatwidget_interaction_event_sequence = [
  "KeyCode::Char";
  "AppEvent::CycleNewConversationBackend";
  "AppEvent::ChooseCloudEnvironment";
  "KeyCode::Esc";
  "KeyCode::Char";
  "KeyCode::BackTab";
  "AppEvent::FollowTranscript";
  "AppEvent::InsertHistoryCell";
  "AppEvent::SuggestThreadName";
  "KeyCode::Char";
  "AppEvent::SetThreadGoalStatus";
]

let chatwidget_input_flow_event_sequence = [
  "AppEvent::FollowTranscript";
  "AppEvent::Dot";
  "AppEvent::FollowTranscript";
  "AppEvent::SettingsSelectionClosed";
  "AppEvent::ResumeQueuedInput";
]

let chatwidget_input_submission_event_sequence = [
  "AppEvent::InsertHistoryCell";
]

let chatwidget_streaming_event_sequence = [
  "AppEvent::ConsolidateProposedPlan";
  "AppEvent::ConsolidateAgentMessage";
  "AppEvent::StopCommitAnimation";
  "AppEvent::StartCommitAnimation";
  "AppEvent::ConsolidateProposedPlan";
  "AppEvent::CorrectFlushedAgentMessage";
  "AppEvent::SyncThreadGitBranch";
  "AppEvent::StopCommitAnimation";
  "AppEvent::StartCommitAnimation";
]

let chatwidget_notifications_event_sequence = []

let chatwidget_protocol_requests_event_sequence = []
