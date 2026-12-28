(* Catalog registries transcribed 1:1 from upstream source
   (52baeae), differential fix round 3:
   - FEATURES: features/src/lib.rs FeatureSpec registry (265
     specs, declaration order; stage Experimental carries the
     menu name/description/announcement verbatim; the two
     compile-time default_enabled gates -- statsig bundled key
     and cfg!(windows) -- resolve false on this Linux build
     without a bundled key, matching the oracle surface).
   - Bundled model catalog: models-manager/models.json (15
     ModelInfo rows) mapped through protocol openai_models
     ModelInfo->ModelPreset and app-server models.rs
     model_from_preset into v2 Model JSON, priority order,
     first picker-visible marked default.  Used as the
     model/list fallback when the integrator supplied no
     catalog (catalog_processor list_models over the bundled
     snapshot); a supplied catalog still wins.
   Copy-first: descriptions/announcements/model copy verbatim. *)

module J = Codex_json

type feature_stage =
  | Beta of string * string * string
  | Under_development
  | Stable
  | Deprecated
  | Removed

type feature_spec = {
  key : string;
  stage : feature_stage;
  default_enabled : bool;
}

let features : feature_spec list =
  [
  { key = "analytics_plan_history"; stage = Removed; default_enabled = true };
  { key = "cli_resume_account_check"; stage = Under_development; default_enabled = false };
  { key = "backend_first_thread_delete"; stage = Under_development; default_enabled = false };
  { key = "statsig_gates"; stage = Stable; default_enabled = false (* statsig bundled key gate *) };
  { key = "daemon_auto_start"; stage = Stable; default_enabled = true };
  { key = "tui_workspace"; stage = Stable; default_enabled = true };
  { key = "tui_multi_backend"; stage = Stable; default_enabled = true };
  { key = "tui_extensions_statusline"; stage = Stable; default_enabled = true };
  { key = "app_server_websocket_compression"; stage = Under_development; default_enabled = false };
  { key = "transcript_v2"; stage = Removed; default_enabled = false };
  { key = "undo"; stage = Removed; default_enabled = false };
  { key = "shell_tool"; stage = Stable; default_enabled = true };
  { key = "view_image"; stage = Stable; default_enabled = true };
  { key = "multi_env_copy_file"; stage = Under_development; default_enabled = false };
  { key = "sleep_tool"; stage = Stable; default_enabled = true };
  { key = "chatgpt_account_switching"; stage = Under_development; default_enabled = false };
  { key = "secret_auth_storage"; stage = Stable; default_enabled = false (* cfg windows *) };
  { key = "unified_exec"; stage = Stable; default_enabled = true };
  { key = "unified_exec_tty"; stage = Stable; default_enabled = true };
  { key = "shell_zsh_fork"; stage = Removed; default_enabled = false };
  { key = "unified_exec_zsh_fork"; stage = Removed; default_enabled = false };
  { key = "shell_snapshot"; stage = Stable; default_enabled = true };
  { key = "login_shell_package_path"; stage = Beta ("Bundled tools in login shells", "Keep bundled tools such as ripgrep available when login shell startup resets PATH.", ""); default_enabled = false };
  { key = "powershell_shell_version"; stage = Under_development; default_enabled = false };
  { key = "shell_snapshot_v2"; stage = Under_development; default_enabled = false };
  { key = "deferred_executor"; stage = Under_development; default_enabled = false };
  { key = "per_environment_context"; stage = Under_development; default_enabled = false };
  { key = "defer_environment_context"; stage = Removed; default_enabled = false };
  { key = "compact_filesystem_context"; stage = Under_development; default_enabled = false };
  { key = "cwd_relative_turn_diffs"; stage = Under_development; default_enabled = false };
  { key = "js_repl"; stage = Removed; default_enabled = false };
  { key = "content_item_kinds"; stage = Stable; default_enabled = true };
  { key = "additional_context_getter"; stage = Under_development; default_enabled = false };
  { key = "untrusted_as_tool_output"; stage = Stable; default_enabled = true };
  { key = "executed_tool_call_metadata"; stage = Under_development; default_enabled = false };
  { key = "connector_tool_result_passthrough"; stage = Under_development; default_enabled = false };
  { key = "stable_environment_tools"; stage = Removed; default_enabled = false };
  { key = "code_mode"; stage = Under_development; default_enabled = false };
  { key = "code_mode_tool_search"; stage = Under_development; default_enabled = false };
  { key = "code_mode_mcp_result_dedup"; stage = Under_development; default_enabled = false };
  { key = "code_mode_buffered_exec"; stage = Removed; default_enabled = false };
  { key = "code_mode_host"; stage = Stable; default_enabled = true };
  { key = "code_mode_host_grpc"; stage = Removed; default_enabled = false };
  { key = "code_mode_host_output_truncation"; stage = Stable; default_enabled = true };
  { key = "code_mode_prewarm"; stage = Under_development; default_enabled = false };
  { key = "restored_history_prewarm"; stage = Under_development; default_enabled = false };
  { key = "code_mode_interrupt"; stage = Stable; default_enabled = true };
  { key = "code_mode_tool_description_first"; stage = Removed; default_enabled = false };
  { key = "code_mode_all_tools_schema"; stage = Under_development; default_enabled = false };
  { key = "code_mode_schema_composition"; stage = Under_development; default_enabled = false };
  { key = "instant_interrupt"; stage = Under_development; default_enabled = true };
  { key = "interrupt_on_cancel"; stage = Under_development; default_enabled = false };
  { key = "code_mode_only"; stage = Under_development; default_enabled = false };
  { key = "code_mode_only_strict_3p_tools"; stage = Under_development; default_enabled = false };
  { key = "js_repl_tools_only"; stage = Removed; default_enabled = false };
  { key = "terminal_resize_reflow"; stage = Removed; default_enabled = true };
  { key = "web_search_request"; stage = Deprecated; default_enabled = false };
  { key = "web_search_cached"; stage = Deprecated; default_enabled = false };
  { key = "web_search_indexed_default"; stage = Stable; default_enabled = false };
  { key = "prefer_search_mcp"; stage = Under_development; default_enabled = false };
  { key = "standalone_web_search"; stage = Under_development; default_enabled = false };
  { key = "search_tool"; stage = Removed; default_enabled = false };
  { key = "codex_git_commit"; stage = Removed; default_enabled = false };
  { key = "runtime_metrics"; stage = Under_development; default_enabled = false };
  { key = "reuse_executor_config_for_mcp"; stage = Under_development; default_enabled = false };
  { key = "mcp_refresh_reason_telemetry"; stage = Under_development; default_enabled = false };
  { key = "critical_path_timing"; stage = Under_development; default_enabled = false };
  { key = "sqlite"; stage = Removed; default_enabled = true };
  { key = "memories"; stage = Stable; default_enabled = false };
  { key = "external_agent_memory_import"; stage = Stable; default_enabled = true };
  { key = "local_thread_store_compression"; stage = Under_development; default_enabled = false };
  { key = "local_thread_store_shared_compression"; stage = Removed; default_enabled = false };
  { key = "rollout_image_blobs"; stage = Under_development; default_enabled = false };
  { key = "background_paginated_rollout_migration"; stage = Under_development; default_enabled = false };
  { key = "realtime_frames_local"; stage = Under_development; default_enabled = false };
  { key = "chronicle"; stage = Under_development; default_enabled = false };
  { key = "apply_patch_freeform"; stage = Removed; default_enabled = false };
  { key = "apply_patch_streaming_events"; stage = Under_development; default_enabled = false };
  { key = "apply_patch_preserve_line_endings"; stage = Removed; default_enabled = false };
  { key = "exec_permission_approvals"; stage = Under_development; default_enabled = false };
  { key = "write_stdin_approval"; stage = Stable; default_enabled = true };
  { key = "hooks"; stage = Stable; default_enabled = true };
  { key = "request_permissions_tool"; stage = Under_development; default_enabled = false };
  { key = "config_tools"; stage = Under_development; default_enabled = false };
  { key = "use_linux_sandbox_bwrap"; stage = Removed; default_enabled = false };
  { key = "use_legacy_landlock"; stage = Deprecated; default_enabled = false };
  { key = "request_rule"; stage = Removed; default_enabled = false };
  { key = "experimental_windows_sandbox"; stage = Removed; default_enabled = false };
  { key = "elevated_windows_sandbox"; stage = Removed; default_enabled = false };
  { key = "windows_sandbox_service"; stage = Under_development; default_enabled = false };
  { key = "prefer_mxc"; stage = Under_development; default_enabled = false };
  { key = "remote_models"; stage = Removed; default_enabled = false };
  { key = "api_key_model_discovery"; stage = Stable; default_enabled = true };
  { key = "cli_daybreak"; stage = Stable; default_enabled = true };
  { key = "api_key_cyber_access_programs"; stage = Stable; default_enabled = true };
  { key = "daybreak_program_propagation"; stage = Under_development; default_enabled = false };
  { key = "enable_request_compression"; stage = Stable; default_enabled = true };
  { key = "unbounded_connection_retries"; stage = Stable; default_enabled = true };
  { key = "network_proxy"; stage = Beta ("Network proxy", "Apply network proxy restrictions to sandboxed sessions that already have network access.", "NEW: Network proxy can now be enabled from /experimental. Restart Codex after enabling it."); default_enabled = false };
  { key = "credential_masking"; stage = Under_development; default_enabled = false };
  { key = "worktrees"; stage = Removed; default_enabled = true };
  { key = "respect_system_proxy"; stage = Beta ("System proxy", "Use macOS or Windows system proxy settings for Codex requests.", ""); default_enabled = false };
  { key = "system_proxy_fallback"; stage = Stable; default_enabled = true };
  { key = "multi_agent"; stage = Deprecated; default_enabled = true };
  { key = "multi_agent_v2"; stage = Stable; default_enabled = false };
  { key = "hide_model_catalog_in_context"; stage = Stable; default_enabled = true };
  { key = "model_catalog_in_context"; stage = Stable; default_enabled = true };
  { key = "model_catalog_lookup"; stage = Stable; default_enabled = true };
  { key = "multi_agent_v2_dynamic_tools"; stage = Under_development; default_enabled = false };
  { key = "subagent_thread_environments"; stage = Under_development; default_enabled = false };
  { key = "subagent_default_context_limits"; stage = Under_development; default_enabled = false };
  { key = "defer_mailbox_preemption"; stage = Under_development; default_enabled = false };
  { key = "wake_on_agent_messages"; stage = Under_development; default_enabled = false };
  { key = "agent_message_board"; stage = Under_development; default_enabled = false };
  { key = "agent_message_board_mcp"; stage = Under_development; default_enabled = false };
  { key = "multi_agent_mode"; stage = Removed; default_enabled = false };
  { key = "enable_fanout"; stage = Removed; default_enabled = false };
  { key = "apps"; stage = Stable; default_enabled = true };
  { key = "catalog_apps_instructions"; stage = Under_development; default_enabled = false };
  { key = "psp"; stage = Under_development; default_enabled = false };
  { key = "enable_mcp_apps"; stage = Under_development; default_enabled = false };
  { key = "mcp_2026_07_28"; stage = Under_development; default_enabled = false };
  { key = "mcp_tool_list_changed"; stage = Under_development; default_enabled = false };
  { key = "mcp_direct_call_mixed_output"; stage = Under_development; default_enabled = false };
  { key = "truncate_mcp_arguments"; stage = Stable; default_enabled = true };
  { key = "mcp_connection_sharing"; stage = Stable; default_enabled = true };
  { key = "mcp_shared_repl_cwd"; stage = Stable; default_enabled = true };
  { key = "mcp_lazy_stdio_startup"; stage = Stable; default_enabled = true };
  { key = "multi_environment_mcp"; stage = Under_development; default_enabled = false };
  { key = "apps_early_resource_discovery"; stage = Under_development; default_enabled = false };
  { key = "codex_apps_mcp_2026_07_28"; stage = Under_development; default_enabled = false };
  { key = "apps_resource_links"; stage = Under_development; default_enabled = false };
  { key = "mcp_oauth_refresh_coordination"; stage = Stable; default_enabled = true };
  { key = "use_xaa"; stage = Under_development; default_enabled = false };
  { key = "apps_mcp_path_override"; stage = Removed; default_enabled = false };
  { key = "tool_search"; stage = Removed; default_enabled = false };
  { key = "tool_search_always_defer_mcp_tools"; stage = Removed; default_enabled = true };
  { key = "deferred_tool_world_state"; stage = Stable; default_enabled = true };
  { key = "omit_tool_namespace_descriptions"; stage = Under_development; default_enabled = false };
  { key = "command_sessions_world_state"; stage = Stable; default_enabled = true };
  { key = "incremental_tools"; stage = Stable; default_enabled = true };
  { key = "direct_tool_namespace_updates"; stage = Under_development; default_enabled = false };
  { key = "incremental_tools_legacy"; stage = Stable; default_enabled = true };
  { key = "suppress_model_change_announcements"; stage = Stable; default_enabled = false };
  { key = "prediction_preserve_parent_tools"; stage = Stable; default_enabled = true };
  { key = "incremental_exec_tools"; stage = Stable; default_enabled = true };
  { key = "non_prefixed_mcp_tool_names"; stage = Under_development; default_enabled = false };
  { key = "unavailable_dummy_tools"; stage = Removed; default_enabled = false };
  { key = "tool_suggest"; stage = Stable; default_enabled = true };
  { key = "recommended_plugins"; stage = Stable; default_enabled = false };
  { key = "plugins"; stage = Stable; default_enabled = true };
  { key = "simplified_selection_hints"; stage = Under_development; default_enabled = false };
  { key = "executor_capability_discovery"; stage = Under_development; default_enabled = false };
  { key = "executor_capability_discovery_v2"; stage = Under_development; default_enabled = false };
  { key = "executor_plugin_reconciliation"; stage = Under_development; default_enabled = false };
  { key = "skip_host_skill_discovery"; stage = Under_development; default_enabled = false };
  { key = "plugin_hooks"; stage = Removed; default_enabled = false };
  { key = "in_app_browser"; stage = Stable; default_enabled = true };
  { key = "browser_annotation_api"; stage = Stable; default_enabled = true };
  { key = "in_app_chat"; stage = Stable; default_enabled = true };
  { key = "in_app_dictation"; stage = Stable; default_enabled = true };
  { key = "in_app_voice"; stage = Stable; default_enabled = true };
  { key = "pets"; stage = Stable; default_enabled = true };
  { key = "pets_creation"; stage = Stable; default_enabled = true };
  { key = "in_app_local_automation"; stage = Stable; default_enabled = true };
  { key = "in_app_updates"; stage = Stable; default_enabled = true };
  { key = "daemon_updates"; stage = Stable; default_enabled = true };
  { key = "browser_use"; stage = Stable; default_enabled = true };
  { key = "browser_use_full_cdp_access"; stage = Stable; default_enabled = true };
  { key = "browser_use_external"; stage = Stable; default_enabled = true };
  { key = "computer_use"; stage = Stable; default_enabled = true };
  { key = "remote_plugin"; stage = Stable; default_enabled = true };
  { key = "plugin_discovery_prefetch"; stage = Removed; default_enabled = false };
  { key = "plugin_sharing"; stage = Stable; default_enabled = true };
  { key = "external_migration"; stage = Removed; default_enabled = false };
  { key = "image_generation"; stage = Stable; default_enabled = true };
  { key = "defer_image_generation"; stage = Under_development; default_enabled = false };
  { key = "image_generation_prompt_guidance"; stage = Under_development; default_enabled = false };
  { key = "image_generation_minimal_rewrite"; stage = Under_development; default_enabled = false };
  { key = "image_generation_animation"; stage = Under_development; default_enabled = false };
  { key = "omit_app_server_notification_media"; stage = Under_development; default_enabled = false };
  { key = "file_backed_tool_audio"; stage = Under_development; default_enabled = false };
  { key = "proactive_audio_history_trimming"; stage = Stable; default_enabled = true };
  { key = "image_resize_notice"; stage = Under_development; default_enabled = false };
  { key = "unified_image_budget"; stage = Stable; default_enabled = true };
  { key = "safe_image_decoder"; stage = Under_development; default_enabled = false };
  { key = "resize_all_images"; stage = Removed; default_enabled = true };
  { key = "item_ids"; stage = Removed; default_enabled = true };
  { key = "concurrent_reasoning_summaries"; stage = Stable; default_enabled = true };
  { key = "output_token_replay"; stage = Under_development; default_enabled = false };
  { key = "skill_mcp_dependency_install"; stage = Stable; default_enabled = true };
  { key = "omit_skill_descriptions"; stage = Stable; default_enabled = true };
  { key = "compress_skill_paths"; stage = Under_development; default_enabled = false };
  { key = "host_skills_read"; stage = Under_development; default_enabled = false };
  { key = "pathless_host_skills"; stage = Under_development; default_enabled = false };
  { key = "skill_search"; stage = Removed; default_enabled = false };
  { key = "skill_catalog_deltas"; stage = Under_development; default_enabled = false };
  { key = "skill_env_var_dependency_prompt"; stage = Removed; default_enabled = false };
  { key = "mentions_v2"; stage = Stable; default_enabled = true };
  { key = "steer"; stage = Removed; default_enabled = true };
  { key = "default_mode_request_user_input"; stage = Under_development; default_enabled = false };
  { key = "send_async_message"; stage = Removed; default_enabled = false };
  { key = "send_message_to_user_async"; stage = Under_development; default_enabled = false };
  { key = "defer_async_user_messaging"; stage = Stable; default_enabled = true };
  { key = "terminal_visualization_instructions"; stage = Under_development; default_enabled = false };
  { key = "guardian_approval"; stage = Stable; default_enabled = true };
  { key = "guardian_audio_transcription"; stage = Under_development; default_enabled = false };
  { key = "guardian_include_additional_context"; stage = Stable; default_enabled = true };
  { key = "guardian_recorded_items"; stage = Under_development; default_enabled = false };
  { key = "guardianv2.thread_context"; stage = Removed; default_enabled = false };
  { key = "guardian_reuse_parent_compaction"; stage = Stable; default_enabled = true };
  { key = "guardian_root_handoff_context"; stage = Under_development; default_enabled = false };
  { key = "guardian_native_multi_agent_history"; stage = Under_development; default_enabled = false };
  { key = "guardian_native_action_framing"; stage = Removed; default_enabled = false };
  { key = "guardian_nested_approval_context"; stage = Under_development; default_enabled = false };
  { key = "guardian_enhanced_node_repl_transcripts"; stage = Under_development; default_enabled = false };
  { key = "guardian_node_repl_transcript_images"; stage = Under_development; default_enabled = false };
  { key = "guardian_trust_orchestrator_connectors"; stage = Under_development; default_enabled = false };
  { key = "guardian_conversation_history_tools"; stage = Under_development; default_enabled = false };
  { key = "guardian_denial_reconsideration"; stage = Under_development; default_enabled = false };
  { key = "guardianv2"; stage = Under_development; default_enabled = false };
  { key = "guardianv2_decisions_comparison"; stage = Under_development; default_enabled = false };
  { key = "guardianv3"; stage = Under_development; default_enabled = false };
  { key = "guardianv3.shadow_enabled"; stage = Under_development; default_enabled = false };
  { key = "guardian_ext"; stage = Removed; default_enabled = false };
  { key = "goals"; stage = Stable; default_enabled = true };
  { key = "defer_goal_tools"; stage = Stable; default_enabled = true };
  { key = "token_budget"; stage = Under_development; default_enabled = false };
  { key = "context_management"; stage = Under_development; default_enabled = false };
  { key = "rollout_budget"; stage = Under_development; default_enabled = false };
  { key = "reasoning_effort_override"; stage = Stable; default_enabled = true };
  { key = "tui_dots"; stage = Under_development; default_enabled = false };
  { key = "current_time_reminder"; stage = Under_development; default_enabled = false };
  { key = "defer_current_time_tool"; stage = Under_development; default_enabled = false };
  { key = "utc_environment_date"; stage = Under_development; default_enabled = false };
  { key = "nonfatal_clock_read_errors"; stage = Under_development; default_enabled = false };
  { key = "collaboration_modes"; stage = Removed; default_enabled = true };
  { key = "tool_call_mcp_elicitation"; stage = Stable; default_enabled = true };
  { key = "auth_elicitation"; stage = Stable; default_enabled = true };
  { key = "bedrock_setup_wizard"; stage = Stable; default_enabled = true };
  { key = "gcp_setup_wizard"; stage = Stable; default_enabled = true };
  { key = "gateway_setup_wizard"; stage = Stable; default_enabled = true };
  { key = "personality"; stage = Removed; default_enabled = false };
  { key = "artifact"; stage = Under_development; default_enabled = false };
  { key = "fast_mode"; stage = Stable; default_enabled = true };
  { key = "ultrafast_mode"; stage = Stable; default_enabled = true };
  { key = "step_model_switching"; stage = Under_development; default_enabled = false };
  { key = "realtime_conversation"; stage = Removed; default_enabled = true };
  { key = "remote_control"; stage = Removed; default_enabled = false };
  { key = "image_detail_original"; stage = Removed; default_enabled = false };
  { key = "tui_app_server"; stage = Removed; default_enabled = true };
  { key = "prevent_idle_sleep"; stage = Beta ("Prevent sleep while running", "Keep your computer awake while Codex is running a thread.", "NEW: Prevent sleep while running is now available in /experimental."); default_enabled = false };
  { key = "workspace_owner_usage_nudge"; stage = Removed; default_enabled = false };
  { key = "responses_websockets"; stage = Removed; default_enabled = false };
  { key = "responses_websockets_v2"; stage = Removed; default_enabled = false };
  { key = "remote_compaction_v2"; stage = Removed; default_enabled = false };
  { key = "async_compaction"; stage = Under_development; default_enabled = false };
  { key = "async_compaction_root_only"; stage = Under_development; default_enabled = false };
  { key = "compaction_image_budget"; stage = Stable; default_enabled = true };
  { key = "file_image_token_accounting"; stage = Under_development; default_enabled = false };
  { key = "retain_client_developer_messages"; stage = Under_development; default_enabled = false };
  { key = "retain_client_tool_outputs"; stage = Stable; default_enabled = true };
  { key = "use_agent_identity"; stage = Under_development; default_enabled = false };
  { key = "runtime_agent_instances"; stage = Under_development; default_enabled = false };
  { key = "workspace_dependencies"; stage = Under_development; default_enabled = true };
  ]

let stage_wire = function
  | Beta _ -> "beta"
  | Under_development -> "underDevelopment"
  | Stable -> "stable"
  | Deprecated -> "deprecated"
  | Removed -> "removed"

(* ApiExperimentalFeature JSON (catalog_processor
   experimental_feature_list_response): display fields only for
   the Experimental/Beta stage, null otherwise; [enabled] is the
   resolved config value supplied by the caller. *)
let feature_json ~enabled (spec : feature_spec) : J.t =
  let display_name, description, announcement =
    match spec.stage with
    | Beta (name, menu_description, announcement) ->
        (J.String name, J.String menu_description, J.String announcement)
    | _ -> (J.Null, J.Null, J.Null)
  in
  J.Object
    [
      ("name", J.String spec.key);
      ("stage", J.String (stage_wire spec.stage));
      ("displayName", display_name);
      ("description", description);
      ("announcement", announcement);
      ("enabled", J.Bool enabled);
      ("defaultEnabled", J.Bool spec.default_enabled);
    ]

(* Bundled models.json mapped to v2 Model JSON (see header). *)
let bundled_model_catalog_json =
  "[{\"id\":\"gpt-6.3-astra\",\"model\":\"gpt-6.3-astra\",\"upgrade\":null,\"upgradeInfo\":null,\"availabilityNux\":n" ^
  "ull,\"displayName\":\"GPT-6.3-Astra\",\"description\":\"Our most capable and intuitive model.\",\"modelSpecia" ^
  "lty\":null,\"hidden\":false,\"supportedReasoningEfforts\":[{\"reasoningEffort\":\"low\",\"description\":\"Fast r" ^
  "esponses with lighter reasoning\"},{\"reasoningEffort\":\"medium\",\"description\":\"Balances speed and reas" ^
  "oning depth for everyday tasks\"},{\"reasoningEffort\":\"high\",\"description\":\"Greater reasoning depth fo" ^
  "r complex problems\"},{\"reasoningEffort\":\"xhigh\",\"description\":\"Extra high reasoning depth for comple" ^
  "x problems\"},{\"reasoningEffort\":\"max\",\"description\":\"Maximum reasoning depth for the hardest problem" ^
  "s\"},{\"reasoningEffort\":\"ultra\",\"description\":\"Maximum reasoning with automatic task delegation\"},{\"r" ^
  "easoningEffort\":\"persistent\",\"description\":\"Keep working on long-running tasks\"}],\"defaultReasoningE" ^
  "ffort\":\"low\",\"inputModalities\":[\"text\",\"image\",\"audio\"],\"supportsPersonality\":false,\"multiAgentVersi" ^
  "on\":\"v2\",\"additionalSpeedTiers\":[\"fast\"],\"serviceTiers\":[{\"id\":\"priority\",\"name\":\"Fast\",\"description" ^
  "\":\"2x speed, increased usage\"}],\"defaultServiceTier\":null,\"availableAccessPrograms\":null,\"isDefault\"" ^
  ":true},{\"id\":\"gpt-6.2-sol\",\"model\":\"gpt-6.2-sol\",\"upgrade\":null,\"upgradeInfo\":null,\"availabilityNux\"" ^
  ":null,\"displayName\":\"GPT-6.2-Sol\",\"description\":\"Fast, go-to model for coding and everyday work.\",\"m" ^
  "odelSpecialty\":null,\"hidden\":false,\"supportedReasoningEfforts\":[{\"reasoningEffort\":\"low\",\"descriptio" ^
  "n\":\"Fast responses with lighter reasoning\"},{\"reasoningEffort\":\"medium\",\"description\":\"Balances spee" ^
  "d and reasoning depth for everyday tasks\"},{\"reasoningEffort\":\"high\",\"description\":\"Greater reasonin" ^
  "g depth for complex problems\"},{\"reasoningEffort\":\"xhigh\",\"description\":\"Extra high reasoning depth " ^
  "for complex problems\"},{\"reasoningEffort\":\"max\",\"description\":\"Maximum reasoning depth for the harde" ^
  "st problems\"},{\"reasoningEffort\":\"ultra\",\"description\":\"Maximum reasoning with automatic task delega" ^
  "tion\"}],\"defaultReasoningEffort\":\"low\",\"inputModalities\":[\"text\",\"image\"],\"supportsPersonality\":fals" ^
  "e,\"multiAgentVersion\":\"v2\",\"additionalSpeedTiers\":[\"fast\"],\"serviceTiers\":[{\"id\":\"priority\",\"name\":\"" ^
  "Fast\",\"description\":\"2x speed, increased usage\"}],\"defaultServiceTier\":null,\"availableAccessPrograms" ^
  "\":null,\"isDefault\":false},{\"id\":\"gpt-6.2-astra\",\"model\":\"gpt-6.2-astra\",\"upgrade\":null,\"upgradeInfo\"" ^
  ":null,\"availabilityNux\":null,\"displayName\":\"GPT-6.2-Astra\",\"description\":\"Previous generation model " ^
  "for complex coding and professional work.\",\"modelSpecialty\":null,\"hidden\":false,\"supportedReasoningE" ^
  "fforts\":[{\"reasoningEffort\":\"low\",\"description\":\"Fast responses with lighter reasoning\"},{\"reasoning" ^
  "Effort\":\"medium\",\"description\":\"Balances speed and reasoning depth for everyday tasks\"},{\"reasoningE" ^
  "ffort\":\"high\",\"description\":\"Greater reasoning depth for complex problems\"},{\"reasoningEffort\":\"xhig" ^
  "h\",\"description\":\"Extra high reasoning depth for complex problems\"},{\"reasoningEffort\":\"max\",\"descri" ^
  "ption\":\"Maximum reasoning depth for the hardest problems\"},{\"reasoningEffort\":\"ultra\",\"description\":" ^
  "\"Maximum reasoning with automatic task delegation\"}],\"defaultReasoningEffort\":\"low\",\"inputModalities" ^
  "\":[\"text\",\"image\"],\"supportsPersonality\":false,\"multiAgentVersion\":\"v2\",\"additionalSpeedTiers\":[\"fas" ^
  "t\"],\"serviceTiers\":[{\"id\":\"priority\",\"name\":\"Fast\",\"description\":\"2x speed, increased usage\"}],\"defa" ^
  "ultServiceTier\":null,\"availableAccessPrograms\":null,\"isDefault\":false},{\"id\":\"gpt-6.1-terra\",\"model\"" ^
  ":\"gpt-6.1-terra\",\"upgrade\":null,\"upgradeInfo\":null,\"availabilityNux\":null,\"displayName\":\"GPT-6.1 Ter" ^
  "ra\",\"description\":\"Efficient model that excels at visual understanding and computer use.\",\"modelSpec" ^
  "ialty\":null,\"hidden\":false,\"supportedReasoningEfforts\":[{\"reasoningEffort\":\"low\",\"description\":\"Fast" ^
  " responses with lighter reasoning\"},{\"reasoningEffort\":\"medium\",\"description\":\"Balances speed and re" ^
  "asoning depth for everyday tasks\"},{\"reasoningEffort\":\"high\",\"description\":\"Greater reasoning depth " ^
  "for complex problems\"},{\"reasoningEffort\":\"xhigh\",\"description\":\"Extra high reasoning depth for comp" ^
  "lex problems\"},{\"reasoningEffort\":\"max\",\"description\":\"Maximum reasoning depth for the hardest probl" ^
  "ems\"},{\"reasoningEffort\":\"ultra\",\"description\":\"Maximum reasoning with automatic task delegation\"}]," ^
  "\"defaultReasoningEffort\":\"low\",\"inputModalities\":[\"text\",\"image\"],\"supportsPersonality\":false,\"multi" ^
  "AgentVersion\":\"v2\",\"additionalSpeedTiers\":[\"fast\"],\"serviceTiers\":[{\"id\":\"priority\",\"name\":\"Fast\",\"d" ^
  "escription\":\"1.5x speed\"}],\"defaultServiceTier\":null,\"availableAccessPrograms\":null,\"isDefault\":fals" ^
  "e},{\"id\":\"gpt-6.1-sol\",\"model\":\"gpt-6.1-sol\",\"upgrade\":null,\"upgradeInfo\":null,\"availabilityNux\":{\"m" ^
  "essage\":\"Maximize usage with GPT-6.1 Sol. Try it on complex work for near-Astra performance at a low" ^
  "er cost.\"},\"displayName\":\"GPT-6.1-Sol\",\"description\":\"Previous generation model for coding and every" ^
  "day work.\",\"modelSpecialty\":null,\"hidden\":false,\"supportedReasoningEfforts\":[{\"reasoningEffort\":\"low" ^
  "\",\"description\":\"Fast responses with lighter reasoning\"},{\"reasoningEffort\":\"medium\",\"description\":\"" ^
  "Balances speed and reasoning depth for everyday tasks\"},{\"reasoningEffort\":\"high\",\"description\":\"Gre" ^
  "ater reasoning depth for complex problems\"},{\"reasoningEffort\":\"xhigh\",\"description\":\"Extra high rea" ^
  "soning depth for complex problems\"},{\"reasoningEffort\":\"max\",\"description\":\"Maximum reasoning depth " ^
  "for the hardest problems\"},{\"reasoningEffort\":\"ultra\",\"description\":\"Maximum reasoning with automati" ^
  "c task delegation\"}],\"defaultReasoningEffort\":\"low\",\"inputModalities\":[\"text\",\"image\"],\"supportsPers" ^
  "onality\":false,\"multiAgentVersion\":\"v2\",\"additionalSpeedTiers\":[\"fast\"],\"serviceTiers\":[{\"id\":\"prior" ^
  "ity\",\"name\":\"Fast\",\"description\":\"2x speed, increased usage\"}],\"defaultServiceTier\":null,\"availableA" ^
  "ccessPrograms\":null,\"isDefault\":false},{\"id\":\"gpt-6-astra\",\"model\":\"gpt-6-astra\",\"upgrade\":null,\"upg" ^
  "radeInfo\":null,\"availabilityNux\":null,\"displayName\":\"GPT-6-Astra\",\"description\":\"Previous generation" ^
  " model for complex coding and professional work.\",\"modelSpecialty\":null,\"hidden\":false,\"supportedRea" ^
  "soningEfforts\":[{\"reasoningEffort\":\"low\",\"description\":\"Fast responses with lighter reasoning\"},{\"re" ^
  "asoningEffort\":\"medium\",\"description\":\"Balances speed and reasoning depth for everyday tasks\"},{\"rea" ^
  "soningEffort\":\"high\",\"description\":\"Greater reasoning depth for complex problems\"},{\"reasoningEffort" ^
  "\":\"xhigh\",\"description\":\"Extra high reasoning depth for complex problems\"},{\"reasoningEffort\":\"max\"," ^
  "\"description\":\"Maximum reasoning depth for the hardest problems\"},{\"reasoningEffort\":\"ultra\",\"descri" ^
  "ption\":\"Maximum reasoning with automatic task delegation\"}],\"defaultReasoningEffort\":\"low\",\"inputMod" ^
  "alities\":[\"text\",\"image\"],\"supportsPersonality\":false,\"multiAgentVersion\":\"v2\",\"additionalSpeedTiers" ^
  "\":[\"fast\"],\"serviceTiers\":[{\"id\":\"priority\",\"name\":\"Fast\",\"description\":\"2x speed, increased usage\"}" ^
  "],\"defaultServiceTier\":null,\"availableAccessPrograms\":null,\"isDefault\":false},{\"id\":\"gpt-6-sol\",\"mod" ^
  "el\":\"gpt-6-sol\",\"upgrade\":null,\"upgradeInfo\":null,\"availabilityNux\":null,\"displayName\":\"GPT-6-Sol\",\"" ^
  "description\":\"Legacy model for coding and everyday work.\",\"modelSpecialty\":null,\"hidden\":false,\"supp" ^
  "ortedReasoningEfforts\":[{\"reasoningEffort\":\"low\",\"description\":\"Fast responses with lighter reasonin" ^
  "g\"},{\"reasoningEffort\":\"medium\",\"description\":\"Balances speed and reasoning depth for everyday tasks" ^
  "\"},{\"reasoningEffort\":\"high\",\"description\":\"Greater reasoning depth for complex problems\"},{\"reasoni" ^
  "ngEffort\":\"xhigh\",\"description\":\"Extra high reasoning depth for complex problems\"},{\"reasoningEffort" ^
  "\":\"max\",\"description\":\"Maximum reasoning depth for the hardest problems\"},{\"reasoningEffort\":\"ultra\"" ^
  ",\"description\":\"Maximum reasoning with automatic task delegation\"}],\"defaultReasoningEffort\":\"medium" ^
  "\",\"inputModalities\":[\"text\",\"image\"],\"supportsPersonality\":false,\"multiAgentVersion\":\"v2\",\"additiona" ^
  "lSpeedTiers\":[\"fast\"],\"serviceTiers\":[{\"id\":\"priority\",\"name\":\"Fast\",\"description\":\"1.5x speed\"}],\"d" ^
  "efaultServiceTier\":\"priority\",\"availableAccessPrograms\":null,\"isDefault\":false},{\"id\":\"gpt-6-luna\",\"" ^
  "model\":\"gpt-6-luna\",\"upgrade\":null,\"upgradeInfo\":null,\"availabilityNux\":null,\"displayName\":\"GPT-6-Lu" ^
  "na\",\"description\":\"Fast and affordable model for easier tasks.\",\"modelSpecialty\":null,\"hidden\":false" ^
  ",\"supportedReasoningEfforts\":[{\"reasoningEffort\":\"low\",\"description\":\"Fast responses with lighter re" ^
  "asoning\"},{\"reasoningEffort\":\"medium\",\"description\":\"Balances speed and reasoning depth for everyday" ^
  " tasks\"},{\"reasoningEffort\":\"high\",\"description\":\"Greater reasoning depth for complex problems\"},{\"r" ^
  "easoningEffort\":\"xhigh\",\"description\":\"Extra high reasoning depth for complex problems\"},{\"reasoning" ^
  "Effort\":\"max\",\"description\":\"Maximum reasoning depth for the hardest problems\"}],\"defaultReasoningEf" ^
  "fort\":\"medium\",\"inputModalities\":[\"text\",\"image\"],\"supportsPersonality\":false,\"multiAgentVersion\":\"v" ^
  "2\",\"additionalSpeedTiers\":[\"fast\"],\"serviceTiers\":[{\"id\":\"priority\",\"name\":\"Fast\",\"description\":\"1.5" ^
  "x speed\"}],\"defaultServiceTier\":\"priority\",\"availableAccessPrograms\":null,\"isDefault\":false},{\"id\":\"" ^
  "gpt-5.6-sol\",\"model\":\"gpt-5.6-sol\",\"upgrade\":\"gpt-6-sol\",\"upgradeInfo\":{\"model\":\"gpt-6-sol\",\"upgrade" ^
  "Copy\":null,\"modelLink\":null,\"migrationMarkdown\":\"Meet GPT-6 Sol\\n\\nOur latest Sol is more intelligen" ^
  "t and more efficient so your usage limits go further. This model is a great daily driver for complex" ^
  " tasks, especially coding.\\n\",\"retirementAt\":null},\"availabilityNux\":null,\"displayName\":\"GPT-5.6-Sol" ^
  "\",\"description\":\"Legacy model for coding and everyday work.\",\"modelSpecialty\":null,\"hidden\":false,\"s" ^
  "upportedReasoningEfforts\":[{\"reasoningEffort\":\"low\",\"description\":\"Fast responses with lighter reaso" ^
  "ning\"},{\"reasoningEffort\":\"medium\",\"description\":\"Balances speed and reasoning depth for everyday ta" ^
  "sks\"},{\"reasoningEffort\":\"high\",\"description\":\"Greater reasoning depth for complex problems\"},{\"reas" ^
  "oningEffort\":\"xhigh\",\"description\":\"Extra high reasoning depth for complex problems\"},{\"reasoningEff" ^
  "ort\":\"max\",\"description\":\"Maximum reasoning depth for the hardest problems\"},{\"reasoningEffort\":\"ult" ^
  "ra\",\"description\":\"Maximum reasoning with automatic task delegation\"}],\"defaultReasoningEffort\":\"low" ^
  "\",\"inputModalities\":[\"text\",\"image\"],\"supportsPersonality\":false,\"multiAgentVersion\":\"v2\",\"additiona" ^
  "lSpeedTiers\":[\"fast\"],\"serviceTiers\":[{\"id\":\"priority\",\"name\":\"Fast\",\"description\":\"1.5x speed, incr" ^
  "eased usage\"}],\"defaultServiceTier\":null,\"availableAccessPrograms\":null,\"isDefault\":false},{\"id\":\"gp" ^
  "t-5.6-terra\",\"model\":\"gpt-5.6-terra\",\"upgrade\":\"gpt-6-sol\",\"upgradeInfo\":{\"model\":\"gpt-6-sol\",\"upgra" ^
  "deCopy\":null,\"modelLink\":null,\"migrationMarkdown\":\"Meet GPT-6 Sol\\n\\nOur latest Sol is more intellig" ^
  "ent and more efficient so your usage limits go further. This model is a great daily driver for compl" ^
  "ex tasks, especially coding.\\n\",\"retirementAt\":null},\"availabilityNux\":null,\"displayName\":\"GPT-5.6-T" ^
  "erra\",\"description\":\"Legacy balanced model for agentic coding.\",\"modelSpecialty\":null,\"hidden\":false" ^
  ",\"supportedReasoningEfforts\":[{\"reasoningEffort\":\"low\",\"description\":\"Fast responses with lighter re" ^
  "asoning\"},{\"reasoningEffort\":\"medium\",\"description\":\"Balances speed and reasoning depth for everyday" ^
  " tasks\"},{\"reasoningEffort\":\"high\",\"description\":\"Greater reasoning depth for complex problems\"},{\"r" ^
  "easoningEffort\":\"xhigh\",\"description\":\"Extra high reasoning depth for complex problems\"},{\"reasoning" ^
  "Effort\":\"max\",\"description\":\"Maximum reasoning depth for the hardest problems\"},{\"reasoningEffort\":\"" ^
  "ultra\",\"description\":\"Maximum reasoning with automatic task delegation\"}],\"defaultReasoningEffort\":\"" ^
  "medium\",\"inputModalities\":[\"text\",\"image\"],\"supportsPersonality\":false,\"multiAgentVersion\":\"v2\",\"add" ^
  "itionalSpeedTiers\":[\"fast\"],\"serviceTiers\":[{\"id\":\"priority\",\"name\":\"Fast\",\"description\":\"1.5x speed" ^
  ", increased usage\"}],\"defaultServiceTier\":null,\"availableAccessPrograms\":null,\"isDefault\":false},{\"i" ^
  "d\":\"gpt-5.6-luna\",\"model\":\"gpt-5.6-luna\",\"upgrade\":\"gpt-6-luna\",\"upgradeInfo\":{\"model\":\"gpt-6-luna\"," ^
  "\"upgradeCopy\":null,\"modelLink\":null,\"migrationMarkdown\":\"Meet GPT-6 Luna\\n\\nOur latest Luna is signi" ^
  "ficantly more efficient, so your usage limits go even further. Reach for it for any job that doesn't" ^
  " require frontier intelligence.\\n\",\"retirementAt\":null},\"availabilityNux\":null,\"displayName\":\"GPT-5." ^
  "6-Luna\",\"description\":\"Legacy fast model for simpler tasks.\",\"modelSpecialty\":null,\"hidden\":false,\"s" ^
  "upportedReasoningEfforts\":[{\"reasoningEffort\":\"low\",\"description\":\"Fast responses with lighter reaso" ^
  "ning\"},{\"reasoningEffort\":\"medium\",\"description\":\"Balances speed and reasoning depth for everyday ta" ^
  "sks\"},{\"reasoningEffort\":\"high\",\"description\":\"Greater reasoning depth for complex problems\"},{\"reas" ^
  "oningEffort\":\"xhigh\",\"description\":\"Extra high reasoning depth for complex problems\"},{\"reasoningEff" ^
  "ort\":\"max\",\"description\":\"Maximum reasoning depth for the hardest problems\"}],\"defaultReasoningEffor" ^
  "t\":\"medium\",\"inputModalities\":[\"text\",\"image\"],\"supportsPersonality\":false,\"multiAgentVersion\":\"v1\"," ^
  "\"additionalSpeedTiers\":[\"fast\"],\"serviceTiers\":[{\"id\":\"priority\",\"name\":\"Fast\",\"description\":\"1.5x s" ^
  "peed, increased usage\"}],\"defaultServiceTier\":null,\"availableAccessPrograms\":null,\"isDefault\":false}" ^
  ",{\"id\":\"gpt-daybreak-blue-latest\",\"model\":\"gpt-daybreak-blue-latest\",\"upgrade\":null,\"upgradeInfo\":nu" ^
  "ll,\"availabilityNux\":null,\"displayName\":\"Daybreak Blue\",\"description\":\"Latest frontier agentic codin" ^
  "g model for broad defensive cybersecurity work.\",\"modelSpecialty\":\"cyber\",\"hidden\":true,\"supportedRe" ^
  "asoningEfforts\":[{\"reasoningEffort\":\"low\",\"description\":\"Fast responses with lighter reasoning\"},{\"r" ^
  "easoningEffort\":\"medium\",\"description\":\"Balances speed and reasoning depth for everyday tasks\"},{\"re" ^
  "asoningEffort\":\"high\",\"description\":\"Greater reasoning depth for complex problems\"},{\"reasoningEffor" ^
  "t\":\"xhigh\",\"description\":\"Extra high reasoning depth for complex problems\"},{\"reasoningEffort\":\"max\"" ^
  ",\"description\":\"Maximum reasoning depth for the hardest problems\"},{\"reasoningEffort\":\"ultra\",\"descr" ^
  "iption\":\"Maximum reasoning with automatic task delegation\"}],\"defaultReasoningEffort\":\"low\",\"inputMo" ^
  "dalities\":[\"text\",\"image\"],\"supportsPersonality\":false,\"multiAgentVersion\":\"v2\",\"additionalSpeedTier" ^
  "s\":[],\"serviceTiers\":[],\"defaultServiceTier\":null,\"availableAccessPrograms\":null,\"isDefault\":false}," ^
  "{\"id\":\"gpt-daybreak-red-latest\",\"model\":\"gpt-daybreak-red-latest\",\"upgrade\":null,\"upgradeInfo\":null," ^
  "\"availabilityNux\":null,\"displayName\":\"Daybreak Red\",\"description\":\"Cyber-permissive variant of our l" ^
  "atest frontier agentic coding model for advanced, authorized cybersecurity research.\",\"modelSpecialt" ^
  "y\":\"cyber\",\"hidden\":true,\"supportedReasoningEfforts\":[{\"reasoningEffort\":\"low\",\"description\":\"Fast r" ^
  "esponses with lighter reasoning\"},{\"reasoningEffort\":\"medium\",\"description\":\"Balances speed and reas" ^
  "oning depth for everyday tasks\"},{\"reasoningEffort\":\"high\",\"description\":\"Greater reasoning depth fo" ^
  "r complex problems\"},{\"reasoningEffort\":\"xhigh\",\"description\":\"Extra high reasoning depth for comple" ^
  "x problems\"},{\"reasoningEffort\":\"max\",\"description\":\"Maximum reasoning depth for the hardest problem" ^
  "s\"},{\"reasoningEffort\":\"ultra\",\"description\":\"Maximum reasoning with automatic task delegation\"}],\"d" ^
  "efaultReasoningEffort\":\"medium\",\"inputModalities\":[\"text\",\"image\"],\"supportsPersonality\":false,\"mult" ^
  "iAgentVersion\":\"v2\",\"additionalSpeedTiers\":[],\"serviceTiers\":[],\"defaultServiceTier\":null,\"available" ^
  "AccessPrograms\":null,\"isDefault\":false},{\"id\":\"gpt-5.5\",\"model\":\"gpt-5.5\",\"upgrade\":\"gpt-6-sol\",\"upg" ^
  "radeInfo\":{\"model\":\"gpt-6-sol\",\"upgradeCopy\":null,\"modelLink\":null,\"migrationMarkdown\":\"Meet GPT-6 S" ^
  "ol\\n\\nOur latest Sol is more intelligent and more efficient so your usage limits go further. This mo" ^
  "del is a great daily driver for complex tasks, especially coding.\\n\",\"retirementAt\":null},\"availabil" ^
  "ityNux\":null,\"displayName\":\"GPT-5.5\",\"description\":\"Legacy coding model.\",\"modelSpecialty\":null,\"hid" ^
  "den\":false,\"supportedReasoningEfforts\":[{\"reasoningEffort\":\"low\",\"description\":\"Fast responses with " ^
  "lighter reasoning\"},{\"reasoningEffort\":\"medium\",\"description\":\"Balances speed and reasoning depth fo" ^
  "r everyday tasks\"},{\"reasoningEffort\":\"high\",\"description\":\"Greater reasoning depth for complex prob" ^
  "lems\"},{\"reasoningEffort\":\"xhigh\",\"description\":\"Extra high reasoning depth for complex problems\"}]," ^
  "\"defaultReasoningEffort\":\"medium\",\"inputModalities\":[\"text\",\"image\"],\"supportsPersonality\":false,\"mu" ^
  "ltiAgentVersion\":null,\"additionalSpeedTiers\":[\"fast\"],\"serviceTiers\":[{\"id\":\"priority\",\"name\":\"Fast\"" ^
  ",\"description\":\"1.5x speed, increased usage\"}],\"defaultServiceTier\":null,\"availableAccessPrograms\":n" ^
  "ull,\"isDefault\":false},{\"id\":\"codex-auto-review\",\"model\":\"codex-auto-review\",\"upgrade\":null,\"upgrade" ^
  "Info\":null,\"availabilityNux\":null,\"displayName\":\"Codex Auto Review\",\"description\":\"Automatic approva" ^
  "l review model for Codex.\",\"modelSpecialty\":null,\"hidden\":true,\"supportedReasoningEfforts\":[{\"reason" ^
  "ingEffort\":\"low\",\"description\":\"Fast responses with lighter reasoning\"},{\"reasoningEffort\":\"medium\"," ^
  "\"description\":\"Balances speed and reasoning depth for everyday tasks\"},{\"reasoningEffort\":\"high\",\"de" ^
  "scription\":\"Greater reasoning depth for complex problems\"},{\"reasoningEffort\":\"xhigh\",\"description\":" ^
  "\"Extra high reasoning depth for complex problems\"},{\"reasoningEffort\":\"max\",\"description\":\"Maximum r" ^
  "easoning depth for the hardest problems\"}],\"defaultReasoningEffort\":\"medium\",\"inputModalities\":[\"tex" ^
  "t\",\"image\"],\"supportsPersonality\":false,\"multiAgentVersion\":\"v1\",\"additionalSpeedTiers\":[\"fast\"],\"se" ^
  "rviceTiers\":[{\"id\":\"priority\",\"name\":\"Fast\",\"description\":\"1.5x speed, increased usage\"}],\"defaultSe" ^
  "rviceTier\":null,\"availableAccessPrograms\":null,\"isDefault\":false}]"

let bundled_model_catalog : J.t list =
  match J.parse bundled_model_catalog_json with
  | Ok (J.Array models) -> models
  | _ -> []

(* models-manager default_model_from_available: first
   is_default preset, else first available; presets are
   priority-ordered with the first picker-visible marked
   default (mark_default_by_picker_visibility). *)
let default_model_of_catalog catalog =
  let pick models =
    List.find_map (fun model -> J.string_field "model" model) models
  in
  match
    pick
      (List.filter
         (fun model -> J.bool_field "isDefault" model = Some true)
         catalog)
  with
  | Some _ as found -> found
  | None ->
      pick
        (List.filter
           (fun model -> J.bool_field "hidden" model <> Some true)
           catalog)
