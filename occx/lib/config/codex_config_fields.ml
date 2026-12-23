(* Machine-extracted field / feature tables for occx config (OCCX-006/023).

   Upstream correspondence: the [config_toml_fields] table below was
   extracted mechanically from `pub struct ConfigToml` in
   codex-rs/config/src/config_toml.rs at baseline 52baeae (field name and
   Rust type verbatim, in declaration order; 109 fields).  The
   [feature_keys] list was extracted mechanically from the FEATURES table
   in codex-rs/features/src/lib.rs (265 keys, declaration order);
   [legacy_feature_keys] is transcribed from codex-rs/features/src/legacy.rs.
   Regenerate by re-running the extraction against a new baseline rather
   than hand-editing individual rows. *)

type field_kind = String | Boolean | Integer | Enum | Table | Array | Map | Any

type field = { name : string; rust_type : string; kind : field_kind }

let config_toml_fields : field list =
  [
    { name = "model"; rust_type = "Option<String>"; kind = String };
    { name = "daybreak"; rust_type = "Option<bool>"; kind = Boolean };
    { name = "review_model"; rust_type = "Option<String>"; kind = String };
    { name = "model_provider"; rust_type = "Option<String>"; kind = String };
    { name = "model_context_window"; rust_type = "Option<i64>"; kind = Integer };
    { name = "model_auto_compact_token_limit"; rust_type = "Option<i64>"; kind = Integer };
    { name = "model_auto_compact_token_limit_scope"; rust_type = "Option<AutoCompactTokenLimitScope>"; kind = Enum };
    { name = "model_post_turn_compact_threshold_percent"; rust_type = "Option<u8>"; kind = Integer };
    { name = "approval_policy"; rust_type = "Option<AskForApproval>"; kind = Enum };
    { name = "approvals_reviewer"; rust_type = "Option<ApprovalsReviewer>"; kind = Enum };
    { name = "auto_review"; rust_type = "Option<AutoReviewToml>"; kind = Table };
    { name = "browser_use"; rust_type = "Option<BrowserUseConfigToml>"; kind = Table };
    { name = "computer_use"; rust_type = "Option<ComputerUseConfigToml>"; kind = Table };
    { name = "shell_environment_policy"; rust_type = "ShellEnvironmentPolicyToml"; kind = Table };
    { name = "allow_login_shell"; rust_type = "Option<bool>"; kind = Boolean };
    { name = "sandbox_mode"; rust_type = "Option<SandboxMode>"; kind = Enum };
    { name = "allow_symlinked_codex_home"; rust_type = "Option<bool>"; kind = Boolean };
    { name = "sandbox_workspace_write"; rust_type = "Option<SandboxWorkspaceWrite>"; kind = Table };
    { name = "default_permissions"; rust_type = "Option<String>"; kind = String };
    { name = "permissions"; rust_type = "Option<PermissionsToml>"; kind = Table };
    { name = "notify"; rust_type = "Option<Vec<String>>"; kind = Array };
    { name = "instructions"; rust_type = "Option<String>"; kind = String };
    { name = "developer_instructions"; rust_type = "Option<String>"; kind = String };
    { name = "include_permissions_instructions"; rust_type = "Option<bool>"; kind = Boolean };
    { name = "include_apps_instructions"; rust_type = "Option<bool>"; kind = Boolean };
    { name = "include_collaboration_mode_instructions"; rust_type = "Option<bool>"; kind = Boolean };
    { name = "include_environment_context"; rust_type = "Option<bool>"; kind = Boolean };
    { name = "include_environment_context_time"; rust_type = "Option<bool>"; kind = Boolean };
    { name = "model_instructions_file"; rust_type = "Option<AbsolutePathBuf>"; kind = String };
    { name = "compact_prompt"; rust_type = "Option<String>"; kind = String };
    { name = "forced_chatgpt_workspace_id"; rust_type = "Option<ForcedChatgptWorkspaceIds>"; kind = Any };
    { name = "forced_login_method"; rust_type = "Option<ForcedLoginMethod>"; kind = Enum };
    { name = "cli_auth_credentials_store"; rust_type = "Option<AuthCredentialsStoreMode>"; kind = Enum };
    { name = "mcp_servers"; rust_type = "HashMap<String, McpServerConfig>"; kind = Map };
    { name = "mcp_enterprise_managed_auth"; rust_type = "Option<McpEnterpriseManagedAuthConfig>"; kind = Table };
    { name = "mcp_oauth_credentials_store"; rust_type = "Option<OAuthCredentialsStoreMode>"; kind = Enum };
    { name = "mcp_oauth_callback_port"; rust_type = "Option<u16>"; kind = Integer };
    { name = "mcp_oauth_callback_url"; rust_type = "Option<String>"; kind = String };
    { name = "mcp_optional_startup_grace_ms"; rust_type = "Option<u64>"; kind = Integer };
    { name = "model_providers"; rust_type = "HashMap<String, ModelProviderInfo>"; kind = Map };
    { name = "project_doc_max_bytes"; rust_type = "Option<usize>"; kind = Integer };
    { name = "project_doc_fallback_filenames"; rust_type = "Option<Vec<String>>"; kind = Array };
    { name = "tool_output_token_limit"; rust_type = "Option<usize>"; kind = Integer };
    { name = "background_terminal_max_timeout"; rust_type = "Option<u64>"; kind = Integer };
    { name = "thread_unload_delay_secs"; rust_type = "Option<u64>"; kind = Integer };
    { name = "js_repl_node_path"; rust_type = "Option<AbsolutePathBuf>"; kind = String };
    { name = "js_repl_node_module_dirs"; rust_type = "Option<Vec<AbsolutePathBuf>>"; kind = Array };
    { name = "profile"; rust_type = "Option<String>"; kind = String };
    { name = "profiles"; rust_type = "HashMap<String, ConfigProfile>"; kind = Map };
    { name = "history"; rust_type = "Option<History>"; kind = Table };
    { name = "rollout_trace"; rust_type = "Option<RolloutTraceToml>"; kind = Table };
    { name = "sqlite_home"; rust_type = "Option<AbsolutePathBuf>"; kind = String };
    { name = "log_dir"; rust_type = "Option<AbsolutePathBuf>"; kind = String };
    { name = "file_opener"; rust_type = "Option<UriBasedFileOpener>"; kind = Enum };
    { name = "tui"; rust_type = "Option<Tui>"; kind = Table };
    { name = "hide_agent_reasoning"; rust_type = "Option<bool>"; kind = Boolean };
    { name = "show_raw_agent_reasoning"; rust_type = "Option<bool>"; kind = Boolean };
    { name = "model_reasoning_effort"; rust_type = "Option<ReasoningEffort>"; kind = Enum };
    { name = "plan_mode_reasoning_effort"; rust_type = "Option<ReasoningEffort>"; kind = Enum };
    { name = "model_reasoning_summary"; rust_type = "Option<ReasoningSummary>"; kind = Enum };
    { name = "model_verbosity"; rust_type = "Option<Verbosity>"; kind = Enum };
    { name = "model_catalog_json"; rust_type = "Option<AbsolutePathBuf>"; kind = String };
    { name = "personality"; rust_type = "Option<Personality>"; kind = Enum };
    { name = "service_tier"; rust_type = "Option<String>"; kind = String };
    { name = "chatgpt_base_url"; rust_type = "Option<String>"; kind = String };
    { name = "apps_mcp_product_sku"; rust_type = "Option<String>"; kind = String };
    { name = "responses"; rust_type = "Option<ResponsesToml>"; kind = Table };
    { name = "responses_api_metadata"; rust_type = "Option<BTreeMap<String, String>>"; kind = Map };
    { name = "orchestrator"; rust_type = "Option<OrchestratorToml>"; kind = Table };
    { name = "cloud"; rust_type = "Option<CloudToml>"; kind = Table };
    { name = "openai_base_url"; rust_type = "Option<String>"; kind = String };
    { name = "audio"; rust_type = "Option<RealtimeAudioToml>"; kind = Table };
    { name = "experimental_realtime_ws_base_url"; rust_type = "Option<String>"; kind = String };
    { name = "experimental_realtime_webrtc_call_base_url"; rust_type = "Option<String>"; kind = String };
    { name = "experimental_realtime_ws_model"; rust_type = "Option<String>"; kind = String };
    { name = "realtime"; rust_type = "Option<RealtimeToml>"; kind = Table };
    { name = "experimental_realtime_ws_backend_prompt"; rust_type = "Option<String>"; kind = String };
    { name = "experimental_realtime_ws_startup_context"; rust_type = "Option<String>"; kind = String };
    { name = "experimental_realtime_start_instructions"; rust_type = "Option<String>"; kind = String };
    { name = "experimental_thread_store_endpoint"; rust_type = "Option<String>"; kind = String };
    { name = "experimental_thread_store"; rust_type = "Option<ThreadStoreToml>"; kind = Table };
    { name = "projects"; rust_type = "Option<HashMap<String, ProjectConfig>>"; kind = Map };
    { name = "web_search"; rust_type = "Option<WebSearchMode>"; kind = Enum };
    { name = "tools"; rust_type = "Option<ToolsToml>"; kind = Table };
    { name = "tool_suggest"; rust_type = "Option<ToolSuggestConfig>"; kind = Table };
    { name = "code_mode"; rust_type = "Option<CodeModeToml>"; kind = Table };
    { name = "agents"; rust_type = "Option<AgentsToml>"; kind = Table };
    { name = "goals"; rust_type = "Option<GoalsToml>"; kind = Table };
    { name = "memories"; rust_type = "Option<MemoriesToml>"; kind = Table };
    { name = "skills"; rust_type = "Option<SkillsConfig>"; kind = Table };
    { name = "hooks"; rust_type = "Option<HooksToml>"; kind = Table };
    { name = "plugins"; rust_type = "PluginsConfigToml"; kind = Table };
    { name = "marketplaces"; rust_type = "HashMap<String, MarketplaceConfig>"; kind = Map };
    { name = "features"; rust_type = "Option<FeaturesToml>"; kind = Table };
    { name = "suppress_unstable_features_warning"; rust_type = "Option<bool>"; kind = Boolean };
    { name = "ghost_snapshot"; rust_type = "Option<GhostSnapshotToml>"; kind = Table };
    { name = "project_root_markers"; rust_type = "Option<Vec<String>>"; kind = Array };
    { name = "check_for_update_on_startup"; rust_type = "Option<bool>"; kind = Boolean };
    { name = "disable_paste_burst"; rust_type = "Option<bool>"; kind = Boolean };
    { name = "analytics"; rust_type = "Option<AnalyticsConfigToml>"; kind = Table };
    { name = "feedback"; rust_type = "Option<FeedbackConfigToml>"; kind = Table };
    { name = "apps"; rust_type = "Option<AppsConfigToml>"; kind = Table };
    { name = "desktop"; rust_type = "Option<HashMap<String, JsonValue>>"; kind = Map };
    { name = "otel"; rust_type = "Option<OtelConfigToml>"; kind = Table };
    { name = "windows"; rust_type = "Option<WindowsToml>"; kind = Table };
    { name = "notice"; rust_type = "Option<Notice>"; kind = Table };
    { name = "experimental_compact_prompt_file"; rust_type = "Option<AbsolutePathBuf>"; kind = String };
    { name = "experimental_use_unified_exec_tool"; rust_type = "Option<bool>"; kind = Boolean };
    { name = "oss_provider"; rust_type = "Option<String>"; kind = String };
  ]

let config_toml_field_names = List.map (fun f -> f.name) config_toml_fields

let is_known_config_field name = List.mem name config_toml_field_names


let feature_keys : string list =
  [
    "analytics_plan_history"; "cli_resume_account_check"; "backend_first_thread_delete"; "statsig_gates";
    "daemon_auto_start"; "tui_workspace"; "tui_multi_backend"; "tui_extensions_statusline";
    "app_server_websocket_compression"; "transcript_v2"; "undo"; "shell_tool";
    "view_image"; "multi_env_copy_file"; "sleep_tool"; "chatgpt_account_switching";
    "secret_auth_storage"; "unified_exec"; "unified_exec_tty"; "shell_zsh_fork";
    "unified_exec_zsh_fork"; "shell_snapshot"; "login_shell_package_path"; "powershell_shell_version";
    "shell_snapshot_v2"; "deferred_executor"; "per_environment_context"; "defer_environment_context";
    "compact_filesystem_context"; "cwd_relative_turn_diffs"; "js_repl"; "content_item_kinds";
    "additional_context_getter"; "untrusted_as_tool_output"; "executed_tool_call_metadata"; "connector_tool_result_passthrough";
    "stable_environment_tools"; "code_mode"; "code_mode_tool_search"; "code_mode_mcp_result_dedup";
    "code_mode_buffered_exec"; "code_mode_host"; "code_mode_host_grpc"; "code_mode_host_output_truncation";
    "code_mode_prewarm"; "restored_history_prewarm"; "code_mode_interrupt"; "code_mode_tool_description_first";
    "code_mode_all_tools_schema"; "code_mode_schema_composition"; "instant_interrupt"; "interrupt_on_cancel";
    "code_mode_only"; "code_mode_only_strict_3p_tools"; "js_repl_tools_only"; "terminal_resize_reflow";
    "web_search_request"; "web_search_cached"; "web_search_indexed_default"; "prefer_search_mcp";
    "standalone_web_search"; "search_tool"; "codex_git_commit"; "runtime_metrics";
    "reuse_executor_config_for_mcp"; "mcp_refresh_reason_telemetry"; "critical_path_timing"; "sqlite";
    "memories"; "external_agent_memory_import"; "local_thread_store_compression"; "local_thread_store_shared_compression";
    "rollout_image_blobs"; "background_paginated_rollout_migration"; "realtime_frames_local"; "chronicle";
    "apply_patch_freeform"; "apply_patch_streaming_events"; "apply_patch_preserve_line_endings"; "exec_permission_approvals";
    "write_stdin_approval"; "hooks"; "request_permissions_tool"; "config_tools";
    "use_linux_sandbox_bwrap"; "use_legacy_landlock"; "request_rule"; "experimental_windows_sandbox";
    "elevated_windows_sandbox"; "windows_sandbox_service"; "prefer_mxc"; "remote_models";
    "api_key_model_discovery"; "cli_daybreak"; "api_key_cyber_access_programs"; "daybreak_program_propagation";
    "enable_request_compression"; "unbounded_connection_retries"; "network_proxy"; "credential_masking";
    "worktrees"; "respect_system_proxy"; "system_proxy_fallback"; "multi_agent";
    "multi_agent_v2"; "hide_model_catalog_in_context"; "model_catalog_in_context"; "model_catalog_lookup";
    "multi_agent_v2_dynamic_tools"; "subagent_thread_environments"; "subagent_default_context_limits"; "defer_mailbox_preemption";
    "wake_on_agent_messages"; "agent_message_board"; "agent_message_board_mcp"; "multi_agent_mode";
    "enable_fanout"; "apps"; "catalog_apps_instructions"; "psp";
    "enable_mcp_apps"; "mcp_2026_07_28"; "mcp_tool_list_changed"; "mcp_direct_call_mixed_output";
    "truncate_mcp_arguments"; "mcp_connection_sharing"; "mcp_shared_repl_cwd"; "mcp_lazy_stdio_startup";
    "multi_environment_mcp"; "apps_early_resource_discovery"; "codex_apps_mcp_2026_07_28"; "apps_resource_links";
    "mcp_oauth_refresh_coordination"; "use_xaa"; "apps_mcp_path_override"; "tool_search";
    "tool_search_always_defer_mcp_tools"; "deferred_tool_world_state"; "omit_tool_namespace_descriptions"; "command_sessions_world_state";
    "incremental_tools"; "direct_tool_namespace_updates"; "incremental_tools_legacy"; "suppress_model_change_announcements";
    "prediction_preserve_parent_tools"; "incremental_exec_tools"; "non_prefixed_mcp_tool_names"; "unavailable_dummy_tools";
    "tool_suggest"; "recommended_plugins"; "plugins"; "simplified_selection_hints";
    "executor_capability_discovery"; "executor_capability_discovery_v2"; "executor_plugin_reconciliation"; "skip_host_skill_discovery";
    "plugin_hooks"; "in_app_browser"; "browser_annotation_api"; "in_app_chat";
    "in_app_dictation"; "in_app_voice"; "pets"; "pets_creation";
    "in_app_local_automation"; "in_app_updates"; "daemon_updates"; "browser_use";
    "browser_use_full_cdp_access"; "browser_use_external"; "computer_use"; "remote_plugin";
    "plugin_discovery_prefetch"; "plugin_sharing"; "external_migration"; "image_generation";
    "defer_image_generation"; "image_generation_prompt_guidance"; "image_generation_minimal_rewrite"; "image_generation_animation";
    "omit_app_server_notification_media"; "file_backed_tool_audio"; "proactive_audio_history_trimming"; "image_resize_notice";
    "unified_image_budget"; "safe_image_decoder"; "resize_all_images"; "item_ids";
    "concurrent_reasoning_summaries"; "output_token_replay"; "skill_mcp_dependency_install"; "omit_skill_descriptions";
    "compress_skill_paths"; "host_skills_read"; "pathless_host_skills"; "skill_search";
    "skill_catalog_deltas"; "skill_env_var_dependency_prompt"; "mentions_v2"; "steer";
    "default_mode_request_user_input"; "send_async_message"; "send_message_to_user_async"; "defer_async_user_messaging";
    "terminal_visualization_instructions"; "guardian_approval"; "guardian_audio_transcription"; "guardian_include_additional_context";
    "guardian_recorded_items"; "guardianv2.thread_context"; "guardian_reuse_parent_compaction"; "guardian_root_handoff_context";
    "guardian_native_multi_agent_history"; "guardian_native_action_framing"; "guardian_nested_approval_context"; "guardian_enhanced_node_repl_transcripts";
    "guardian_node_repl_transcript_images"; "guardian_trust_orchestrator_connectors"; "guardian_conversation_history_tools"; "guardian_denial_reconsideration";
    "guardianv2"; "guardianv2_decisions_comparison"; "guardianv3"; "guardianv3.shadow_enabled";
    "guardian_ext"; "goals"; "defer_goal_tools"; "token_budget";
    "context_management"; "rollout_budget"; "reasoning_effort_override"; "tui_dots";
    "current_time_reminder"; "defer_current_time_tool"; "utc_environment_date"; "nonfatal_clock_read_errors";
    "collaboration_modes"; "tool_call_mcp_elicitation"; "auth_elicitation"; "bedrock_setup_wizard";
    "gcp_setup_wizard"; "gateway_setup_wizard"; "personality"; "artifact";
    "fast_mode"; "ultrafast_mode"; "step_model_switching"; "realtime_conversation";
    "remote_control"; "image_detail_original"; "tui_app_server"; "prevent_idle_sleep";
    "workspace_owner_usage_nudge"; "responses_websockets"; "responses_websockets_v2"; "remote_compaction_v2";
    "async_compaction"; "async_compaction_root_only"; "compaction_image_budget"; "file_image_token_accounting";
    "retain_client_developer_messages"; "retain_client_tool_outputs"; "use_agent_identity"; "runtime_agent_instances";
    "workspace_dependencies";
  ]

let legacy_feature_keys : string list =
  [
    "connectors";
    "enable_experimental_windows_sandbox";
    "experimental_use_unified_exec_tool";
    "request_permissions";
    "web_search";
    "imagegenext";
    "collab";
    "memory_tool";
    "telepathy";
    "codex_hooks";
  ]

(* upstream: codex-rs/features/src/lib.rs is_known_feature_key *)
let is_known_feature_key key =
  key = "tool_registry" || List.mem key feature_keys
  || List.mem key legacy_feature_keys

(* upstream: codex-rs/features/src/lib.rs feature_toggle_field *)
let feature_toggle_field = function
  | "send_message_to_user_async" -> "root_agent"
  | _ -> "enabled"
