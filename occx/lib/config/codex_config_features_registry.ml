(* Round 21 T1 config: live body of the features crate,
   the config-adjacent registry earlier rounds only met
   through [features] schema generation and requirements
   alias renaming:

   - features/src/lib.rs (3,227 lines at 52baeae):
     Stage (UnderDevelopment / Experimental{name,
     menu_description, announcement} / Stable /
     Deprecated / Removed) with its three accessors
     (empty announcement reads as None), the Feature
     enum census (265 variants, declaration order kept
     as fs21_ord because BTreeSet<Feature> iterates in
     that order, not registry order), FeatureSpec and
     the full FEATURES registry (265 specs: id, key,
     stage, audience, default_enabled) transcribed
     1:1 including the two non-literal defaults
     (cfg!(windows) and the compile-time bundled-key
     match, both resolved from injected build facts)
     and the one platform-conditional stage
     (experimental on macOS/Linux/Windows,
     under-development elsewhere), Features resolution
     (with_defaults: default_enabled && General
     audience only; enable/disable/set_enabled;
     enabled_features in enum order; normalize_
     dependencies CodeModeOnly -> CodeMode), the
     derived gates (defer/image-generation animation,
     service_tier flex/ultrafast/fast, persistent
     execution by reasoning effort, apps-for-auth,
     plugin recommendations, legacy landlock),
     apply_map with every special key arm in upstream
     order (deprecated-and-ignored keys record a
     legacy usage and continue without toggling,
     silently-ignored removed keys continue with no
     record, web_search_request/cached and
     use_legacy_landlock record then still toggle,
     imagegenext shadowed by the canonical key,
     TuiAppServer never toggles, unknown keys warn),
     legacy_usage_notice wording for every arm,
     FeaturesToml entries() (flatten map minus
     daemon_updates, typed FeatureToml fields inserted
     over it in upstream order, guardian thread_context
     and guardianv3 shadow_enabled side entries),
     apply_toml send-message subagent/direct-only
     side effects, from_sources (base then profile,
     legacy toggle before each source's table,
     overrides last, normalize at the end),
     feature_for_key / canonical_feature_for_key /
     feature_toggle_field / is_known_feature_key.
   - features/src/legacy.rs (115 lines): the 10 legacy
     aliases in order, legacy_feature_keys,
     LegacyFeatureToggles (experimental_use_unified_
     exec_tool), log_alias info wording (returned as
     an event, nothing is logged here).
   - features/src/feature_policy.rs (38 lines):
     Audience::General (the only variant at 52baeae),
     FeaturePolicy::Production (the only variant,
     default), allows_audience / allows /
     first_disallowed in registry order.
   - features/src/runtime_auth.rs (31 lines):
     RuntimeAuthMode (dual_header default,
     assertion_only) and RuntimeAgentInstancesConfigToml
     shape; the full feature_configs census lives in
     Codex_config_feature_configs.

   Nothing here reads config files, env, or the clock
   (hard instruction to 2026-12-24 07:36 CST): build
   facts (platform, bundled key presence), TOML tables
   and warning/log sinks arrive injected; decisions
   and wordings are本体.

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): BTreeMap
   key-order iteration and BTreeSet legacy-usage
   ordering follow the sorted-assoc style of
   Codex_config_merge; the [features] table shape
   reuses the field census style of
   Codex_config_toml_field_tables.  ococ has no feature registry
   (opencode flags are ad-hoc env/config checks), so
   the registry and resolution bodies are new,
   transcribed from upstream.  照抄登记: feature
   keys, stage/menu/announcement strings, legacy
   aliases, deprecation summaries/details, warning
   and log wordings, compile-time default arms;
   values live in code only. *)

let live21_coverage =
  [ ("features registry",
     "265 specs: id/key/stage/audience/default, enum order");
    ("features resolution",
     "defaults, apply_map arms, entries, from_sources");
    ("legacy aliases + notices",
     "10 aliases, toggle, deprecation wording per arm");
    ("feature policy + runtime auth",
     "audience/policy, RuntimeAuthMode shape") ]

(* ---------- Stage / Audience / FeatureSpec ---------- *)

type experimental21 = {
  ex21_name : string;
  ex21_menu_description : string;
  ex21_announcement : string;
}

type stage21 =
  | Under_development21
  | Experimental21 of experimental21
  | Stable21
  | Deprecated21
  | Removed21

let stage21_experimental_menu_name = function
  | Experimental21 e -> Some e.ex21_name
  | Under_development21 | Stable21 | Deprecated21 | Removed21 ->
      None

let stage21_experimental_menu_description = function
  | Experimental21 e -> Some e.ex21_menu_description
  | Under_development21 | Stable21 | Deprecated21 | Removed21 ->
      None

let stage21_experimental_announcement = function
  | Experimental21 e when e.ex21_announcement = "" -> None
  | Experimental21 e -> Some e.ex21_announcement
  | Under_development21 | Stable21 | Deprecated21 | Removed21 ->
      None

type audience21 = Audience_general21

(* default_enabled is not always a literal upstream:
   cfg!(windows), and a compile-time option_env match
   for the bundled statsig key.  Both resolve from
   injected build facts, never from the runtime env. *)
type default21 =
  | Default_true21
  | Default_false21
  | Default_windows21
  | Default_statsig_bundled21

type platform21 = Platform_windows21 | Platform_macos21
                | Platform_linux21 | Platform_other21

type build_facts21 = {
  bf21_platform : platform21;
  bf21_bundled_statsig_key : string option;
    (* compile-time option_env value, if the build set it *)
}

let build_facts21_default =
  { bf21_platform = Platform_linux21;
    bf21_bundled_statsig_key = None }

let default21_resolve facts = function
  | Default_true21 -> true
  | Default_false21 -> false
  | Default_windows21 -> facts.bf21_platform = Platform_windows21
  | Default_statsig_bundled21 ->
      (match facts.bf21_bundled_statsig_key with
       | Some key -> key <> "" && key <> "client-launch-fixture"
       | None -> false)

type feature_spec21 = {
  fs21_ord : int;        (* Feature enum declaration order *)
  fs21_id : string;      (* Feature variant name *)
  fs21_key : string;     (* [features] table key *)
  fs21_stage : stage21;
  fs21_stage_other_platform : stage21 option;
    (* Some only for the cfg!(any(macos, linux, windows))
       experimental arm; fs21_stage is that arm *)
  fs21_audience : audience21;
  fs21_default : default21;
}

let spec21 ord id key stage stage_other default =
  { fs21_ord = ord; fs21_id = id; fs21_key = key;
    fs21_stage = stage; fs21_stage_other_platform = stage_other;
    fs21_audience = Audience_general21; fs21_default = default }

(* FEATURES, registry order, transcribed 1:1 from
   features/src/lib.rs. *)
let features21_registry : feature_spec21 list =
  [
    spec21 0 "AnalyticsPlanHistory" "analytics_plan_history" (Removed21) None Default_true21;
    spec21 5 "CliResumeAccountCheck" "cli_resume_account_check" (Under_development21) None Default_false21;
    spec21 6 "BackendFirstThreadDelete" "backend_first_thread_delete" (Under_development21) None Default_false21;
    spec21 7 "StatsigGates" "statsig_gates" (Stable21) None Default_statsig_bundled21;
    spec21 15 "DaemonAutoStart" "daemon_auto_start" (Stable21) None Default_true21;
    spec21 17 "TuiWorkspace" "tui_workspace" (Stable21) None Default_true21;
    spec21 16 "TuiMultiBackend" "tui_multi_backend" (Stable21) None Default_true21;
    spec21 18 "TuiExtensionsStatusLine" "tui_extensions_statusline" (Stable21) None Default_true21;
    spec21 19 "AppServerWebSocketCompression" "app_server_websocket_compression" (Under_development21) None Default_false21;
    spec21 8 "TranscriptV2" "transcript_v2" (Removed21) None Default_false21;
    spec21 242 "GhostCommit" "undo" (Removed21) None Default_false21;
    spec21 9 "ShellTool" "shell_tool" (Stable21) None Default_true21;
    spec21 10 "ViewImage" "view_image" (Stable21) None Default_true21;
    spec21 21 "MultiEnvCopyFile" "multi_env_copy_file" (Under_development21) None Default_false21;
    spec21 11 "SleepTool" "sleep_tool" (Stable21) None Default_true21;
    spec21 14 "ChatgptAccountSwitching" "chatgpt_account_switching" (Under_development21) None Default_false21;
    spec21 13 "SecretAuthStorage" "secret_auth_storage" (Stable21) None Default_windows21;
    spec21 42 "UnifiedExec" "unified_exec" (Stable21) None Default_true21;
    spec21 43 "UnifiedExecTty" "unified_exec_tty" (Stable21) None Default_true21;
    spec21 44 "ShellZshFork" "shell_zsh_fork" (Removed21) None Default_false21;
    spec21 45 "UnifiedExecZshFork" "unified_exec_zsh_fork" (Removed21) None Default_false21;
    spec21 60 "ShellSnapshot" "shell_snapshot" (Stable21) None Default_true21;
    spec21 61 "LoginShellPackagePath" "login_shell_package_path" (Experimental21 { ex21_name = "Bundled tools in login shells"; ex21_menu_description = "Keep bundled tools such as ripgrep available when login shell startup resets PATH."; ex21_announcement = "" }) None Default_false21;
    spec21 62 "PowerShellShellVersion" "powershell_shell_version" (Under_development21) None Default_false21;
    spec21 63 "ShellSnapshotV2" "shell_snapshot_v2" (Under_development21) None Default_false21;
    spec21 64 "DeferredExecutor" "deferred_executor" (Under_development21) None Default_false21;
    spec21 65 "PerEnvironmentContext" "per_environment_context" (Under_development21) None Default_false21;
    spec21 66 "DeferEnvironmentContext" "defer_environment_context" (Removed21) None Default_false21;
    spec21 67 "CompactFilesystemContext" "compact_filesystem_context" (Under_development21) None Default_false21;
    spec21 68 "CwdRelativeTurnDiffs" "cwd_relative_turn_diffs" (Under_development21) None Default_false21;
    spec21 243 "JsRepl" "js_repl" (Removed21) None Default_false21;
    spec21 22 "ContentItemKinds" "content_item_kinds" (Stable21) None Default_true21;
    spec21 24 "AdditionalContextGetter" "additional_context_getter" (Under_development21) None Default_false21;
    spec21 23 "UntrustedAsToolOutput" "untrusted_as_tool_output" (Stable21) None Default_true21;
    spec21 25 "ExecutedToolCallMetadata" "executed_tool_call_metadata" (Under_development21) None Default_false21;
    spec21 26 "ConnectorToolResultPassthrough" "connector_tool_result_passthrough" (Under_development21) None Default_false21;
    spec21 20 "StableEnvironmentTools" "stable_environment_tools" (Removed21) None Default_false21;
    spec21 27 "CodeMode" "code_mode" (Under_development21) None Default_false21;
    spec21 28 "CodeModeToolSearch" "code_mode_tool_search" (Under_development21) None Default_false21;
    spec21 29 "CodeModeMcpResultDedup" "code_mode_mcp_result_dedup" (Under_development21) None Default_false21;
    spec21 30 "CodeModeBufferedExec" "code_mode_buffered_exec" (Removed21) None Default_false21;
    spec21 31 "CodeModeHost" "code_mode_host" (Stable21) None Default_true21;
    spec21 32 "CodeModeHostGrpc" "code_mode_host_grpc" (Removed21) None Default_false21;
    spec21 33 "CodeModeHostOutputTruncation" "code_mode_host_output_truncation" (Stable21) None Default_true21;
    spec21 34 "CodeModePrewarm" "code_mode_prewarm" (Under_development21) None Default_false21;
    spec21 35 "RestoredHistoryPrewarm" "restored_history_prewarm" (Under_development21) None Default_false21;
    spec21 36 "CodeModeInterrupt" "code_mode_interrupt" (Stable21) None Default_true21;
    spec21 37 "CodeModeToolDescriptionFirst" "code_mode_tool_description_first" (Removed21) None Default_false21;
    spec21 38 "CodeModeAllToolsSchema" "code_mode_all_tools_schema" (Under_development21) None Default_false21;
    spec21 39 "CodeModeSchemaComposition" "code_mode_schema_composition" (Under_development21) None Default_false21;
    spec21 98 "InstantInterrupt" "instant_interrupt" (Under_development21) None Default_true21;
    spec21 99 "InterruptOnCancel" "interrupt_on_cancel" (Under_development21) None Default_false21;
    spec21 40 "CodeModeOnly" "code_mode_only" (Under_development21) None Default_false21;
    spec21 41 "CodeModeOnlyStrictThirdPartyTools" "code_mode_only_strict_3p_tools" (Under_development21) None Default_false21;
    spec21 244 "JsReplToolsOnly" "js_repl_tools_only" (Removed21) None Default_false21;
    spec21 46 "TerminalResizeReflow" "terminal_resize_reflow" (Removed21) None Default_true21;
    spec21 54 "WebSearchRequest" "web_search_request" (Deprecated21) None Default_false21;
    spec21 55 "WebSearchCached" "web_search_cached" (Deprecated21) None Default_false21;
    spec21 56 "WebSearchIndexedDefault" "web_search_indexed_default" (Stable21) None Default_false21;
    spec21 58 "PreferSearchMcp" "prefer_search_mcp" (Under_development21) None Default_false21;
    spec21 57 "StandaloneWebSearch" "standalone_web_search" (Under_development21) None Default_false21;
    spec21 245 "SearchTool" "search_tool" (Removed21) None Default_false21;
    spec21 253 "CodexGitCommit" "codex_git_commit" (Removed21) None Default_false21;
    spec21 69 "RuntimeMetrics" "runtime_metrics" (Under_development21) None Default_false21;
    spec21 70 "ReuseExecutorConfigForMcp" "reuse_executor_config_for_mcp" (Under_development21) None Default_false21;
    spec21 71 "McpRefreshReasonTelemetry" "mcp_refresh_reason_telemetry" (Under_development21) None Default_false21;
    spec21 72 "CriticalPathTiming" "critical_path_timing" (Under_development21) None Default_false21;
    spec21 254 "Sqlite" "sqlite" (Removed21) None Default_true21;
    spec21 73 "MemoryTool" "memories" (Stable21) None Default_false21;
    spec21 74 "ExternalAgentMemoryImport" "external_agent_memory_import" (Stable21) None Default_true21;
    spec21 75 "LocalThreadStoreCompression" "local_thread_store_compression" (Under_development21) None Default_false21;
    spec21 76 "LocalThreadStoreSharedCompression" "local_thread_store_shared_compression" (Removed21) None Default_false21;
    spec21 77 "RolloutImageBlobs" "rollout_image_blobs" (Under_development21) None Default_false21;
    spec21 78 "BackgroundPaginatedRolloutMigration" "background_paginated_rollout_migration" (Under_development21) None Default_false21;
    spec21 79 "RealtimeFramesLocal" "realtime_frames_local" (Under_development21) None Default_false21;
    spec21 80 "Chronicle" "chronicle" (Under_development21) None Default_false21;
    spec21 255 "ApplyPatchFreeform" "apply_patch_freeform" (Removed21) None Default_false21;
    spec21 48 "ApplyPatchStreamingEvents" "apply_patch_streaming_events" (Under_development21) None Default_false21;
    spec21 49 "ApplyPatchPreserveLineEndings" "apply_patch_preserve_line_endings" (Removed21) None Default_false21;
    spec21 50 "ExecPermissionApprovals" "exec_permission_approvals" (Under_development21) None Default_false21;
    spec21 51 "WriteStdinApproval" "write_stdin_approval" (Stable21) None Default_true21;
    spec21 12 "CodexHooks" "hooks" (Stable21) None Default_true21;
    spec21 52 "RequestPermissionsTool" "request_permissions_tool" (Under_development21) None Default_false21;
    spec21 53 "ConfigTools" "config_tools" (Under_development21) None Default_false21;
    spec21 246 "UseLinuxSandboxBwrap" "use_linux_sandbox_bwrap" (Removed21) None Default_false21;
    spec21 59 "UseLegacyLandlock" "use_legacy_landlock" (Deprecated21) None Default_false21;
    spec21 247 "RequestRule" "request_rule" (Removed21) None Default_false21;
    spec21 248 "WindowsSandbox" "experimental_windows_sandbox" (Removed21) None Default_false21;
    spec21 249 "WindowsSandboxElevated" "elevated_windows_sandbox" (Removed21) None Default_false21;
    spec21 250 "WindowsSandboxService" "windows_sandbox_service" (Under_development21) None Default_false21;
    spec21 251 "PreferMxc" "prefer_mxc" (Under_development21) None Default_false21;
    spec21 252 "RemoteModels" "remote_models" (Removed21) None Default_false21;
    spec21 1 "ApiKeyModelDiscovery" "api_key_model_discovery" (Stable21) None Default_true21;
    spec21 3 "CliDaybreak" "cli_daybreak" (Stable21) None Default_true21;
    spec21 2 "ApiKeyCyberAccessPrograms" "api_key_cyber_access_programs" (Stable21) None Default_true21;
    spec21 4 "DaybreakProgramPropagation" "daybreak_program_propagation" (Under_development21) None Default_false21;
    spec21 81 "EnableRequestCompression" "enable_request_compression" (Stable21) None Default_true21;
    spec21 82 "UnboundedConnectionRetries" "unbounded_connection_retries" (Stable21) None Default_true21;
    spec21 83 "NetworkProxy" "network_proxy" (Experimental21 { ex21_name = "Network proxy"; ex21_menu_description = "Apply network proxy restrictions to sandboxed sessions that already have network access."; ex21_announcement = "NEW: Network proxy can now be enabled from /experimental. Restart Codex after enabling it." }) None Default_false21;
    spec21 84 "CredentialMasking" "credential_masking" (Under_development21) None Default_false21;
    spec21 85 "Worktrees" "worktrees" (Removed21) None Default_true21;
    spec21 86 "RespectSystemProxy" "respect_system_proxy" (Experimental21 { ex21_name = "System proxy"; ex21_menu_description = "Use macOS or Windows system proxy settings for Codex requests."; ex21_announcement = "" }) None Default_false21;
    spec21 87 "SystemProxyFallback" "system_proxy_fallback" (Stable21) None Default_true21;
    spec21 88 "Collab" "multi_agent" (Deprecated21) None Default_true21;
    spec21 89 "MultiAgentV2" "multi_agent_v2" (Stable21) None Default_false21;
    spec21 90 "HideModelCatalogInContext" "hide_model_catalog_in_context" (Stable21) None Default_true21;
    spec21 91 "ModelCatalogInContext" "model_catalog_in_context" (Stable21) None Default_true21;
    spec21 92 "ModelCatalogLookup" "model_catalog_lookup" (Stable21) None Default_true21;
    spec21 93 "MultiAgentV2DynamicTools" "multi_agent_v2_dynamic_tools" (Under_development21) None Default_false21;
    spec21 94 "SubagentThreadEnvironments" "subagent_thread_environments" (Under_development21) None Default_false21;
    spec21 95 "SubagentDefaultContextLimits" "subagent_default_context_limits" (Under_development21) None Default_false21;
    spec21 96 "DeferMailboxPreemption" "defer_mailbox_preemption" (Under_development21) None Default_false21;
    spec21 97 "WakeOnAgentMessages" "wake_on_agent_messages" (Under_development21) None Default_false21;
    spec21 100 "AgentMessageBoard" "agent_message_board" (Under_development21) None Default_false21;
    spec21 101 "AgentMessageBoardMcp" "agent_message_board_mcp" (Under_development21) None Default_false21;
    spec21 102 "MultiAgentMode" "multi_agent_mode" (Removed21) None Default_false21;
    spec21 103 "SpawnCsv" "enable_fanout" (Removed21) None Default_false21;
    spec21 104 "Apps" "apps" (Stable21) None Default_true21;
    spec21 105 "CatalogAppsInstructions" "catalog_apps_instructions" (Under_development21) None Default_false21;
    spec21 106 "Psp" "psp" (Under_development21) None Default_false21;
    spec21 107 "EnableMcpApps" "enable_mcp_apps" (Under_development21) None Default_false21;
    spec21 108 "Mcp20260728" "mcp_2026_07_28" (Under_development21) None Default_false21;
    spec21 109 "McpToolListChanged" "mcp_tool_list_changed" (Under_development21) None Default_false21;
    spec21 110 "McpDirectCallMixedOutput" "mcp_direct_call_mixed_output" (Under_development21) None Default_false21;
    spec21 111 "TruncateMcpArguments" "truncate_mcp_arguments" (Stable21) None Default_true21;
    spec21 112 "McpConnectionSharing" "mcp_connection_sharing" (Stable21) None Default_true21;
    spec21 113 "McpSharedReplCwd" "mcp_shared_repl_cwd" (Stable21) None Default_true21;
    spec21 114 "McpLazyStdioStartup" "mcp_lazy_stdio_startup" (Stable21) None Default_true21;
    spec21 115 "MultiEnvironmentMcp" "multi_environment_mcp" (Under_development21) None Default_false21;
    spec21 117 "AppsEarlyResourceDiscovery" "apps_early_resource_discovery" (Under_development21) None Default_false21;
    spec21 116 "CodexAppsMcp20260728" "codex_apps_mcp_2026_07_28" (Under_development21) None Default_false21;
    spec21 118 "AppsResourceLinks" "apps_resource_links" (Under_development21) None Default_false21;
    spec21 119 "McpOAuthRefreshCoordination" "mcp_oauth_refresh_coordination" (Stable21) None Default_true21;
    spec21 120 "UseXaa" "use_xaa" (Under_development21) None Default_false21;
    spec21 121 "AppsMcpPathOverride" "apps_mcp_path_override" (Removed21) None Default_false21;
    spec21 122 "ToolSearch" "tool_search" (Removed21) None Default_false21;
    spec21 123 "ToolSearchAlwaysDeferMcpTools" "tool_search_always_defer_mcp_tools" (Removed21) None Default_true21;
    spec21 124 "DeferredToolWorldState" "deferred_tool_world_state" (Stable21) None Default_true21;
    spec21 125 "OmitToolNamespaceDescriptions" "omit_tool_namespace_descriptions" (Under_development21) None Default_false21;
    spec21 126 "CommandSessionsWorldState" "command_sessions_world_state" (Stable21) None Default_true21;
    spec21 127 "IncrementalTools" "incremental_tools" (Stable21) None Default_true21;
    spec21 128 "DirectToolNamespaceUpdates" "direct_tool_namespace_updates" (Under_development21) None Default_false21;
    spec21 129 "IncrementalToolsLegacy" "incremental_tools_legacy" (Stable21) None Default_true21;
    spec21 130 "SuppressModelChangeAnnouncements" "suppress_model_change_announcements" (Stable21) None Default_false21;
    spec21 131 "PredictionPreserveParentTools" "prediction_preserve_parent_tools" (Stable21) None Default_true21;
    spec21 132 "IncrementalExecTools" "incremental_exec_tools" (Stable21) None Default_true21;
    spec21 133 "NonPrefixedMcpToolNames" "non_prefixed_mcp_tool_names" (Under_development21) None Default_false21;
    spec21 256 "UnavailableDummyTools" "unavailable_dummy_tools" (Removed21) None Default_false21;
    spec21 134 "ToolSuggest" "tool_suggest" (Stable21) None Default_true21;
    spec21 135 "RecommendedPlugins" "recommended_plugins" (Stable21) None Default_false21;
    spec21 136 "Plugins" "plugins" (Stable21) None Default_true21;
    spec21 137 "SimplifiedSelectionHints" "simplified_selection_hints" (Under_development21) None Default_false21;
    spec21 138 "ExecutorCapabilityDiscovery" "executor_capability_discovery" (Under_development21) None Default_false21;
    spec21 139 "ExecutorCapabilityDiscoveryV2" "executor_capability_discovery_v2" (Under_development21) None Default_false21;
    spec21 140 "ExecutorPluginReconciliation" "executor_plugin_reconciliation" (Under_development21) None Default_false21;
    spec21 141 "SkipHostSkillDiscovery" "skip_host_skill_discovery" (Under_development21) None Default_false21;
    spec21 142 "PluginHooks" "plugin_hooks" (Removed21) None Default_false21;
    spec21 143 "InAppBrowser" "in_app_browser" (Stable21) None Default_true21;
    spec21 144 "BrowserAnnotationApi" "browser_annotation_api" (Stable21) None Default_true21;
    spec21 145 "InAppChat" "in_app_chat" (Stable21) None Default_true21;
    spec21 146 "InAppDictation" "in_app_dictation" (Stable21) None Default_true21;
    spec21 147 "InAppVoice" "in_app_voice" (Stable21) None Default_true21;
    spec21 148 "Pets" "pets" (Stable21) None Default_true21;
    spec21 149 "PetsCreation" "pets_creation" (Stable21) None Default_true21;
    spec21 150 "InAppLocalAutomation" "in_app_local_automation" (Stable21) None Default_true21;
    spec21 151 "InAppUpdates" "in_app_updates" (Stable21) None Default_true21;
    spec21 152 "DaemonUpdates" "daemon_updates" (Stable21) None Default_true21;
    spec21 153 "BrowserUse" "browser_use" (Stable21) None Default_true21;
    spec21 154 "BrowserUseFullCdpAccess" "browser_use_full_cdp_access" (Stable21) None Default_true21;
    spec21 155 "BrowserUseExternal" "browser_use_external" (Stable21) None Default_true21;
    spec21 156 "ComputerUse" "computer_use" (Stable21) None Default_true21;
    spec21 157 "RemotePlugin" "remote_plugin" (Stable21) None Default_true21;
    spec21 158 "PluginDiscoveryPrefetch" "plugin_discovery_prefetch" (Removed21) None Default_false21;
    spec21 159 "PluginSharing" "plugin_sharing" (Stable21) None Default_true21;
    spec21 160 "ExternalMigration" "external_migration" (Removed21) None Default_false21;
    spec21 161 "ImageGeneration" "image_generation" (Stable21) None Default_true21;
    spec21 162 "DeferImageGeneration" "defer_image_generation" (Under_development21) None Default_false21;
    spec21 163 "ImageGenerationPromptGuidance" "image_generation_prompt_guidance" (Under_development21) None Default_false21;
    spec21 164 "ImageGenerationMinimalRewrite" "image_generation_minimal_rewrite" (Under_development21) None Default_false21;
    spec21 165 "ImageGenerationAnimation" "image_generation_animation" (Under_development21) None Default_false21;
    spec21 166 "OmitAppServerNotificationMedia" "omit_app_server_notification_media" (Under_development21) None Default_false21;
    spec21 167 "FileBackedToolAudio" "file_backed_tool_audio" (Under_development21) None Default_false21;
    spec21 168 "ProactiveAudioHistoryTrimming" "proactive_audio_history_trimming" (Stable21) None Default_true21;
    spec21 169 "ImageResizeNotice" "image_resize_notice" (Under_development21) None Default_false21;
    spec21 171 "UnifiedImageBudget" "unified_image_budget" (Stable21) None Default_true21;
    spec21 170 "SafeImageDecoder" "safe_image_decoder" (Under_development21) None Default_false21;
    spec21 172 "ResizeAllImages" "resize_all_images" (Removed21) None Default_true21;
    spec21 173 "ItemIds" "item_ids" (Removed21) None Default_true21;
    spec21 174 "ConcurrentReasoningSummaries" "concurrent_reasoning_summaries" (Stable21) None Default_true21;
    spec21 175 "OutputTokenReplay" "output_token_replay" (Under_development21) None Default_false21;
    spec21 176 "SkillMcpDependencyInstall" "skill_mcp_dependency_install" (Stable21) None Default_true21;
    spec21 177 "OmitSkillDescriptions" "omit_skill_descriptions" (Stable21) None Default_true21;
    spec21 178 "CompressSkillPaths" "compress_skill_paths" (Under_development21) None Default_false21;
    spec21 179 "HostSkillsRead" "host_skills_read" (Under_development21) None Default_false21;
    spec21 180 "PathlessHostSkills" "pathless_host_skills" (Under_development21) None Default_false21;
    spec21 181 "SkillSearch" "skill_search" (Removed21) None Default_false21;
    spec21 182 "SkillCatalogDeltas" "skill_catalog_deltas" (Under_development21) None Default_false21;
    spec21 183 "SkillEnvVarDependencyPrompt" "skill_env_var_dependency_prompt" (Removed21) None Default_false21;
    spec21 184 "MentionsV2" "mentions_v2" (Stable21) None Default_true21;
    spec21 257 "Steer" "steer" (Removed21) None Default_true21;
    spec21 185 "DefaultModeRequestUserInput" "default_mode_request_user_input" (Under_development21) None Default_false21;
    spec21 186 "SendAsyncMessage" "send_async_message" (Removed21) None Default_false21;
    spec21 187 "SendMessageToUserAsync" "send_message_to_user_async" (Under_development21) None Default_false21;
    spec21 188 "DeferAsyncUserMessaging" "defer_async_user_messaging" (Stable21) None Default_true21;
    spec21 47 "TerminalVisualizationInstructions" "terminal_visualization_instructions" (Under_development21) None Default_false21;
    spec21 189 "GuardianApproval" "guardian_approval" (Stable21) None Default_true21;
    spec21 190 "GuardianAudioTranscription" "guardian_audio_transcription" (Under_development21) None Default_false21;
    spec21 191 "GuardianIncludeAdditionalContext" "guardian_include_additional_context" (Stable21) None Default_true21;
    spec21 192 "GuardianRecordedItems" "guardian_recorded_items" (Under_development21) None Default_false21;
    spec21 193 "GuardianThreadContext" "guardianv2.thread_context" (Removed21) None Default_false21;
    spec21 194 "GuardianReuseParentCompaction" "guardian_reuse_parent_compaction" (Stable21) None Default_true21;
    spec21 195 "GuardianRootHandoffContext" "guardian_root_handoff_context" (Under_development21) None Default_false21;
    spec21 196 "GuardianNativeMultiAgentHistory" "guardian_native_multi_agent_history" (Under_development21) None Default_false21;
    spec21 197 "GuardianNativeActionFraming" "guardian_native_action_framing" (Removed21) None Default_false21;
    spec21 198 "GuardianNestedApprovalContext" "guardian_nested_approval_context" (Under_development21) None Default_false21;
    spec21 199 "GuardianEnhancedNodeReplTranscripts" "guardian_enhanced_node_repl_transcripts" (Under_development21) None Default_false21;
    spec21 200 "GuardianNodeReplTranscriptImages" "guardian_node_repl_transcript_images" (Under_development21) None Default_false21;
    spec21 201 "GuardianTrustOrchestratorConnectors" "guardian_trust_orchestrator_connectors" (Under_development21) None Default_false21;
    spec21 202 "GuardianConversationHistoryTools" "guardian_conversation_history_tools" (Under_development21) None Default_false21;
    spec21 203 "GuardianDenialReconsideration" "guardian_denial_reconsideration" (Under_development21) None Default_false21;
    spec21 204 "GuardianV2" "guardianv2" (Under_development21) None Default_false21;
    spec21 205 "GuardianV2DecisionsComparison" "guardianv2_decisions_comparison" (Under_development21) None Default_false21;
    spec21 206 "GuardianV3" "guardianv3" (Under_development21) None Default_false21;
    spec21 207 "GuardianV3Shadow" "guardianv3.shadow_enabled" (Under_development21) None Default_false21;
    spec21 208 "GuardianExt" "guardian_ext" (Removed21) None Default_false21;
    spec21 209 "Goals" "goals" (Stable21) None Default_true21;
    spec21 210 "DeferGoalTools" "defer_goal_tools" (Stable21) None Default_true21;
    spec21 211 "TokenBudget" "token_budget" (Under_development21) None Default_false21;
    spec21 212 "ContextManagement" "context_management" (Under_development21) None Default_false21;
    spec21 213 "RolloutBudget" "rollout_budget" (Under_development21) None Default_false21;
    spec21 214 "ReasoningEffortOverride" "reasoning_effort_override" (Stable21) None Default_true21;
    spec21 215 "TuiDots" "tui_dots" (Under_development21) None Default_false21;
    spec21 216 "CurrentTimeReminder" "current_time_reminder" (Under_development21) None Default_false21;
    spec21 217 "DeferCurrentTimeTool" "defer_current_time_tool" (Under_development21) None Default_false21;
    spec21 218 "UtcEnvironmentDate" "utc_environment_date" (Under_development21) None Default_false21;
    spec21 219 "NonfatalClockReadErrors" "nonfatal_clock_read_errors" (Under_development21) None Default_false21;
    spec21 258 "CollaborationModes" "collaboration_modes" (Removed21) None Default_true21;
    spec21 220 "ToolCallMcpElicitation" "tool_call_mcp_elicitation" (Stable21) None Default_true21;
    spec21 221 "AuthElicitation" "auth_elicitation" (Stable21) None Default_true21;
    spec21 222 "BedrockSetupWizard" "bedrock_setup_wizard" (Stable21) None Default_true21;
    spec21 223 "GcpSetupWizard" "gcp_setup_wizard" (Stable21) None Default_true21;
    spec21 224 "GatewaySetupWizard" "gateway_setup_wizard" (Stable21) None Default_true21;
    spec21 225 "Personality" "personality" (Removed21) None Default_false21;
    spec21 226 "Artifact" "artifact" (Under_development21) None Default_false21;
    spec21 227 "FastMode" "fast_mode" (Stable21) None Default_true21;
    spec21 228 "UltrafastMode" "ultrafast_mode" (Stable21) None Default_true21;
    spec21 229 "StepModelSwitching" "step_model_switching" (Under_development21) None Default_false21;
    spec21 230 "RealtimeConversation" "realtime_conversation" (Removed21) None Default_true21;
    spec21 259 "RemoteControl" "remote_control" (Removed21) None Default_false21;
    spec21 260 "ImageDetailOriginal" "image_detail_original" (Removed21) None Default_false21;
    spec21 261 "TuiAppServer" "tui_app_server" (Removed21) None Default_true21;
    spec21 231 "PreventIdleSleep" "prevent_idle_sleep" (Experimental21 { ex21_name = "Prevent sleep while running"; ex21_menu_description = "Keep your computer awake while Codex is running a thread."; ex21_announcement = "NEW: Prevent sleep while running is now available in /experimental." }) (Some Under_development21) Default_false21;
    spec21 262 "WorkspaceOwnerUsageNudge" "workspace_owner_usage_nudge" (Removed21) None Default_false21;
    spec21 263 "ResponsesWebsockets" "responses_websockets" (Removed21) None Default_false21;
    spec21 264 "ResponsesWebsocketsV2" "responses_websockets_v2" (Removed21) None Default_false21;
    spec21 232 "RemoteCompactionV2" "remote_compaction_v2" (Removed21) None Default_false21;
    spec21 233 "AsyncCompaction" "async_compaction" (Under_development21) None Default_false21;
    spec21 234 "AsyncCompactionRootOnly" "async_compaction_root_only" (Under_development21) None Default_false21;
    spec21 235 "CompactionImageBudget" "compaction_image_budget" (Stable21) None Default_true21;
    spec21 236 "FileImageTokenAccounting" "file_image_token_accounting" (Under_development21) None Default_false21;
    spec21 237 "RetainClientDeveloperMessages" "retain_client_developer_messages" (Under_development21) None Default_false21;
    spec21 238 "RetainClientToolOutputs" "retain_client_tool_outputs" (Stable21) None Default_true21;
    spec21 239 "UseAgentIdentity" "use_agent_identity" (Under_development21) None Default_false21;
    spec21 240 "RuntimeAgentInstances" "runtime_agent_instances" (Under_development21) None Default_false21;
    spec21 241 "WorkspaceDependencies" "workspace_dependencies" (Stable21) None Default_true21;
  ]

let features21_registry_count = List.length features21_registry

let spec21_of_id id =
  List.find_opt (fun s -> s.fs21_id = id) features21_registry

let spec21_of_key key =
  List.find_opt (fun s -> s.fs21_key = key) features21_registry

(* Feature::key / stage / default_enabled.  info()
   upstream is unreachable! on a missing spec; the
   census check in the goldens module proves every
   enum variant has exactly one spec. *)
let feature21_key id =
  match spec21_of_id id with
  | Some s -> s.fs21_key
  | None -> invalid_arg ("missing FeatureSpec for " ^ id)

let feature21_stage facts id =
  match spec21_of_id id with
  | Some s ->
      (match s.fs21_stage_other_platform, facts.bf21_platform with
       | Some other, Platform_other21 -> other
       | _ -> s.fs21_stage)
  | None -> invalid_arg ("missing FeatureSpec for " ^ id)

let feature21_default_enabled facts id =
  match spec21_of_id id with
  | Some s ->
      default21_resolve facts s.fs21_default
      && s.fs21_audience = Audience_general21
  | None -> invalid_arg ("missing FeatureSpec for " ^ id)

(* ---------- legacy.rs ---------- *)

let legacy21_aliases =
  [ ("connectors", "Apps");
    ("enable_experimental_windows_sandbox", "WindowsSandbox");
    ("experimental_use_unified_exec_tool", "UnifiedExec");
    ("request_permissions", "ExecPermissionApprovals");
    ("web_search", "WebSearchRequest");
    ("imagegenext", "ImageGeneration");
    ("collab", "Collab");
    ("memory_tool", "MemoryTool");
    ("telepathy", "Chronicle");
    ("codex_hooks", "CodexHooks") ]

let legacy21_feature_keys = List.map fst legacy21_aliases

(* log_alias: info event wording, None when the alias
   already is the canonical key. *)
let legacy21_log_alias alias feature_id =
  let canonical = feature21_key feature_id in
  if alias = canonical then None
  else
    Some
      (Printf.sprintf
         "legacy feature toggle detected; prefer \
          `[features].%s` (alias=%s canonical=%s)"
         canonical alias canonical)

(* legacy::feature_for_key: alias hit also logs. *)
let legacy21_feature_for_key key =
  match List.assoc_opt key legacy21_aliases with
  | Some feature_id ->
      Some (feature_id, legacy21_log_alias key feature_id)
  | None -> None

(* ---------- key lookup (lib.rs) ---------- *)

(* feature_for_key: canonical registry first, then
   legacy aliases.  Returns the id plus any log event
   the alias arm emits. *)
let feature21_for_key key =
  match spec21_of_key key with
  | Some s -> Some (s.fs21_id, None)
  | None -> legacy21_feature_for_key key

let canonical21_feature_for_key key =
  match spec21_of_key key with
  | Some s -> Some s.fs21_id
  | None -> None

let feature21_toggle_field = function
  | "send_message_to_user_async" -> "root_agent"
  | _ -> "enabled"

let is_known21_feature_key key =
  key = "tool_registry" || feature21_for_key key <> None

(* ---------- legacy usage notices ---------- *)

type legacy_usage21 = {
  lu21_alias : string;
  lu21_feature : string;
  lu21_summary : string;
  lu21_details : string option;
}

let web_search21_details =
  "Set `web_search` to `\"live\"`, `\"indexed\"`, \
   `\"cached\"`, or `\"disabled\"` at the top level \
   (or under a profile) in config.toml if you want to \
   override it."

let legacy21_usage_notice alias feature_id =
  let canonical = feature21_key feature_id in
  match feature_id with
  | "ShellZshFork" | "UnifiedExecZshFork" ->
      ( Printf.sprintf
          "`[features].%s` is deprecated and ignored." canonical,
        Some
          (Printf.sprintf
             "The patched zsh backend has been removed. \
              Shell commands now use the standard shell \
              executor. Remove `%s` from [features] in \
              config.toml or profile configuration files."
             canonical) )
  | "GuardianThreadContext" ->
      ( "`[features.guardianv2].thread_context` is \
         deprecated and ignored.",
        Some
          "Thread-owned Guardian context is always \
           enabled. Remove `thread_context` from \
           [features.guardianv2] in config.toml, \
           including profile overrides." )
  | "CodeModeHostGrpc" ->
      ( "`[features].code_mode_host_grpc` is deprecated \
         and ignored.",
        Some
          "The local code-mode host always uses gRPC \
           over stdio. Remove this setting from your \
           configuration." )
  | "TranscriptV2" ->
      ( "`[features].transcript_v2` is deprecated and \
         ignored.",
        Some
          "Use `[tui].fullscreen_transcript` in \
           config.toml instead." )
  | "WebSearchRequest" | "WebSearchCached" ->
      let label =
        match alias with
        | "web_search" -> "[features].web_search"
        | "features.web_search_request" | "web_search_request" ->
            "[features].web_search_request"
        | "features.web_search_cached" | "web_search_cached" ->
            "[features].web_search_cached"
        | other -> other
      in
      ( Printf.sprintf
          "`%s` is deprecated because web search is \
           enabled by default." label,
        Some web_search21_details )
  | "UseLegacyLandlock" ->
      let label =
        match alias with
        | "features.use_legacy_landlock" | "use_legacy_landlock" ->
            "[features].use_legacy_landlock"
        | other -> other
      in
      ( Printf.sprintf
          "`%s` is deprecated and will be removed soon." label,
        Some
          "Remove this setting to stop opting into the \
           legacy Linux sandbox behavior." )
  | _ ->
      let label =
        if String.contains alias '.' || String.starts_with
             ~prefix:"[" alias
        then alias
        else "[features]." ^ alias
      in
      let summary =
        Printf.sprintf
          "`%s` is deprecated. Use `[features].%s` instead."
          label canonical
      in
      let details =
        if alias = canonical then None
        else
          Some
            (Printf.sprintf
               "Enable it with `--enable %s` or \
                `[features].%s` in config.toml. See \
                https://developers.openai.com/codex/config-basic#feature-flags \
                for details."
               canonical canonical)
      in
      (summary, details)

(* ---------- Features state ---------- *)

type features21 = {
  f21_enabled : string list;
    (* feature ids, kept in enum (BTreeSet) order *)
  f21_legacy_usages : legacy_usage21 list;
    (* BTreeSet order: alias, feature ord, summary, details *)
  f21_subagent_async_messages_enabled : bool;
  f21_async_messages_in_code_mode : bool;
  f21_warnings : string list;
    (* unknown-key warns + alias info events, in order;
       upstream tracing side effects, captured here *)
}

let features21_empty =
  { f21_enabled = []; f21_legacy_usages = [];
    f21_subagent_async_messages_enabled = false;
    f21_async_messages_in_code_mode = false;
    f21_warnings = [] }

let ord21_of_id id =
  match spec21_of_id id with
  | Some s -> s.fs21_ord
  | None -> max_int

let sort21_enabled ids =
  List.sort_uniq
    (fun a b -> compare (ord21_of_id a) (ord21_of_id b)) ids

let features21_with_defaults facts =
  let enabled =
    List.filter_map
      (fun s ->
         if default21_resolve facts s.fs21_default
            && s.fs21_audience = Audience_general21
         then Some s.fs21_id else None)
      features21_registry
  in
  { features21_empty with f21_enabled = sort21_enabled enabled }

let features21_enabled st id = List.mem id st.f21_enabled

let features21_enable st id =
  { st with f21_enabled = sort21_enabled (id :: st.f21_enabled) }

let features21_disable st id =
  { st with
    f21_enabled = List.filter (fun x -> x <> id) st.f21_enabled }

let features21_set_enabled st id enabled =
  if enabled then features21_enable st id
  else features21_disable st id

let features21_enabled_features st = st.f21_enabled

let compare21_legacy_usage a b =
  match compare a.lu21_alias b.lu21_alias with
  | 0 ->
      (match compare (ord21_of_id a.lu21_feature)
               (ord21_of_id b.lu21_feature) with
       | 0 ->
           (match compare a.lu21_summary b.lu21_summary with
            | 0 -> compare a.lu21_details b.lu21_details
            | c -> c)
       | c -> c)
  | c -> c

let record21_legacy_usage_force st alias feature_id =
  let summary, details = legacy21_usage_notice alias feature_id in
  let usage =
    { lu21_alias = alias; lu21_feature = feature_id;
      lu21_summary = summary; lu21_details = details }
  in
  if List.mem usage st.f21_legacy_usages then st
  else
    { st with
      f21_legacy_usages =
        List.sort compare21_legacy_usage
          (usage :: st.f21_legacy_usages) }

let record21_legacy_usage st alias feature_id =
  if alias = feature21_key feature_id then st
  else record21_legacy_usage_force st alias feature_id

(* derived gates *)
let features21_defer_image_generation_enabled st =
  features21_enabled st "DeferImageGeneration"

let features21_image_generation_animation_enabled st =
  features21_enabled st "ImageGenerationAnimation"

let features21_service_tier_enabled st tier =
  match tier with
  | "flex" -> true
  | "ultrafast" -> features21_enabled st "UltrafastMode"
  | _ -> features21_enabled st "FastMode"

(* ReasoningEffort::Persistent is the only effort that
   enables persistent execution; the effort value
   itself belongs to the protocol track. *)
let features21_persistent_execution_enabled effort =
  effort = Some "persistent"

let features21_apps_enabled_for_auth st has_chatgpt_auth =
  features21_enabled st "Apps" && has_chatgpt_auth

let features21_plugin_recommendations_enabled st =
  features21_enabled st "Apps"
  && features21_enabled st "Plugins"
  && (features21_enabled st "ToolSuggest"
      || features21_enabled st "RecommendedPlugins")

let features21_use_legacy_landlock st =
  features21_enabled st "UseLegacyLandlock"

let features21_normalize_dependencies st =
  if features21_enabled st "CodeModeOnly"
     && not (features21_enabled st "CodeMode")
  then features21_enable st "CodeMode"
  else st

(* ---------- apply_map ---------- *)

(* Silently ignored removed keys: continue with no
   legacy record and no toggle, whatever the value. *)
let apply21_silent_keys =
  [ "tui_app_server"; "worktrees"; "realtime_conversation";
    "defer_environment_context"; "undo"; "js_repl";
    "js_repl_tools_only"; "remote_control";
    "remote_compaction_v2"; "apply_patch_freeform";
    "tool_search"; "tool_search_always_defer_mcp_tools";
    "apps_mcp_path_override"; "image_detail_original";
    "resize_all_images"; "item_ids"; "personality";
    "plugin_discovery_prefetch"; "plugin_hooks";
    "skill_env_var_dependency_prompt"; "skill_search";
    "analytics_plan_history"; "terminal_resize_reflow" ]

(* Deprecated-and-ignored keys: record, then continue
   without toggling. *)
let apply21_record_continue =
  [ ("shell_zsh_fork", "shell_zsh_fork", "ShellZshFork");
    ("unified_exec_zsh_fork", "unified_exec_zsh_fork",
     "UnifiedExecZshFork");
    ("code_mode_host_grpc", "features.code_mode_host_grpc",
     "CodeModeHostGrpc");
    ("transcript_v2", "features.transcript_v2", "TranscriptV2");
    ("guardianv2.thread_context", "features.guardianv2.thread_context",
     "GuardianThreadContext") ]

(* Record-then-still-toggle keys. *)
let apply21_record_toggle =
  [ ("web_search_request", "features.web_search_request",
     "WebSearchRequest");
    ("web_search_cached", "features.web_search_cached",
     "WebSearchCached");
    ("use_legacy_landlock", "features.use_legacy_landlock",
     "UseLegacyLandlock") ]

(* BTreeMap<String, bool> iteration is key-sorted;
   duplicate keys in the input collapse last-wins
   before iteration, as map construction would. *)
let btree21_of_entries entries =
  let sorted =
    List.stable_sort (fun (a, _) (b, _) -> compare a b) entries
  in
  let rec dedup = function
    | (k, _) :: ((k', _) :: _ as rest) when k = k' -> dedup rest
    | x :: rest -> x :: dedup rest
    | [] -> []
  in
  dedup sorted

let features21_apply_map st entries =
  let map = btree21_of_entries entries in
  List.fold_left
    (fun st (k, v) ->
       let record_continue =
         List.find_opt (fun (key, _, _) -> key = k)
           apply21_record_continue
       in
       match record_continue with
       | Some (_, alias, feature_id) ->
           record21_legacy_usage_force st alias feature_id
       | None ->
           if List.mem k apply21_silent_keys then st
           else begin
             let st =
               match
                 List.find_opt (fun (key, _, _) -> key = k)
                   apply21_record_toggle
               with
               | Some (_, alias, feature_id) ->
                   record21_legacy_usage_force st alias feature_id
               | None -> st
             in
             if k = "imagegenext"
                && List.mem_assoc (feature21_key "ImageGeneration") map
             then record21_legacy_usage st k "ImageGeneration"
             else
               match feature21_for_key k with
               | Some ("TuiAppServer", _) -> st
               | Some (feature_id, log_event) ->
                   let st =
                     match log_event with
                     | Some event ->
                         { st with
                           f21_warnings =
                             st.f21_warnings @ [ event ] }
                     | None -> st
                   in
                   let st =
                     if k <> feature21_key feature_id then
                       record21_legacy_usage st k feature_id
                     else st
                   in
                   features21_set_enabled st feature_id v
               | None ->
                   { st with
                     f21_warnings =
                       st.f21_warnings
                       @ [ "unknown feature key in config: " ^ k ] }
           end)
    st map

(* ---------- FeaturesToml ---------- *)

(* Typed FeatureToml fields of FeaturesToml, each as
   its resolved enabled() value; guardian side entries
   and the send-message side fields ride along.
   tool_registry carries no toggle and never enters
   entries(); removed_apps_mcp_path_override is
   deserialize-only and likewise never enters. *)
type features_toml21 = {
  ft21_entries : (string * bool) list;
    (* #[serde(flatten)] boolean toggles *)
  ft21_async_compaction : bool option;
  ft21_code_mode : bool option;
  ft21_code_mode_host : bool option;
  ft21_non_prefixed_mcp_tool_names : bool option;
  ft21_guardianv2 : bool option;
  ft21_guardianv2_thread_context : bool option;
  ft21_guardianv3 : bool option;
  ft21_guardianv3_shadow_enabled : bool option;
  ft21_multi_agent_v2 : bool option;
  ft21_token_budget : bool option;
  ft21_context_management : bool option;
  ft21_rollout_budget : bool option;
  ft21_current_time_reminder : bool option;
  ft21_network_proxy : bool option;
  ft21_send_message_to_user_async : bool option;
  ft21_send_subagents : bool option;
  ft21_send_direct_only : bool option;
  ft21_sleep_tool : bool option;
  ft21_runtime_agent_instances : bool option;
}

let features_toml21_empty =
  { ft21_entries = []; ft21_async_compaction = None;
    ft21_code_mode = None; ft21_code_mode_host = None;
    ft21_non_prefixed_mcp_tool_names = None;
    ft21_guardianv2 = None; ft21_guardianv2_thread_context = None;
    ft21_guardianv3 = None; ft21_guardianv3_shadow_enabled = None;
    ft21_multi_agent_v2 = None; ft21_token_budget = None;
    ft21_context_management = None; ft21_rollout_budget = None;
    ft21_current_time_reminder = None; ft21_network_proxy = None;
    ft21_send_message_to_user_async = None;
    ft21_send_subagents = None; ft21_send_direct_only = None;
    ft21_sleep_tool = None; ft21_runtime_agent_instances = None }

(* FeaturesToml::entries: flatten map, daemon_updates
   removed, typed fields inserted over it in upstream
   order (insert overwrites a flatten entry). *)
let features_toml21_entries t =
  let insert map feature_id = function
    | None -> map
    | Some enabled ->
        (feature21_key feature_id, enabled)
        :: List.remove_assoc (feature21_key feature_id) map
  in
  let map =
    List.remove_assoc (feature21_key "DaemonUpdates")
      (btree21_of_entries t.ft21_entries)
  in
  let map = insert map "AsyncCompaction" t.ft21_async_compaction in
  let map = insert map "CodeMode" t.ft21_code_mode in
  let map = insert map "CodeModeHost" t.ft21_code_mode_host in
  let map =
    insert map "NonPrefixedMcpToolNames"
      t.ft21_non_prefixed_mcp_tool_names
  in
  let map = insert map "GuardianV2" t.ft21_guardianv2 in
  let map =
    insert map "GuardianThreadContext"
      t.ft21_guardianv2_thread_context
  in
  let map = insert map "GuardianV3" t.ft21_guardianv3 in
  let map =
    insert map "GuardianV3Shadow" t.ft21_guardianv3_shadow_enabled
  in
  let map = insert map "MultiAgentV2" t.ft21_multi_agent_v2 in
  let map = insert map "TokenBudget" t.ft21_token_budget in
  let map =
    insert map "ContextManagement" t.ft21_context_management
  in
  let map = insert map "RolloutBudget" t.ft21_rollout_budget in
  let map =
    insert map "CurrentTimeReminder" t.ft21_current_time_reminder
  in
  let map = insert map "NetworkProxy" t.ft21_network_proxy in
  let map =
    insert map "SendMessageToUserAsync"
      t.ft21_send_message_to_user_async
  in
  let map = insert map "SleepTool" t.ft21_sleep_tool in
  let map =
    insert map "RuntimeAgentInstances"
      t.ft21_runtime_agent_instances
  in
  btree21_of_entries map

(* Features::apply_toml: send-message config side
   fields land before the toggle map applies. *)
let features21_apply_toml st t =
  let st =
    match t.ft21_send_subagents with
    | Some subagents ->
        { st with
          f21_subagent_async_messages_enabled = subagents }
    | None -> st
  in
  let st =
    match t.ft21_send_direct_only with
    | Some direct_only ->
        { st with f21_async_messages_in_code_mode = not direct_only }
    | None -> st
  in
  features21_apply_map st (features_toml21_entries t)

(* ---------- from_sources / overrides ---------- *)

type feature_config_source21 = {
  fcs21_features : features_toml21 option;
  fcs21_experimental_use_unified_exec_tool : bool option;
}

let feature_config_source21_empty =
  { fcs21_features = None;
    fcs21_experimental_use_unified_exec_tool = None }

type feature_overrides21 = { fo21_web_search_request : bool option }

(* LegacyFeatureToggles::apply + set_if_some. *)
let apply21_legacy_toggles st experimental_use_unified_exec_tool =
  match experimental_use_unified_exec_tool with
  | None -> st
  | Some enabled ->
      let st = features21_set_enabled st "UnifiedExec" enabled in
      let st =
        match
          legacy21_log_alias "experimental_use_unified_exec_tool"
            "UnifiedExec"
        with
        | Some event ->
            { st with f21_warnings = st.f21_warnings @ [ event ] }
        | None -> st
      in
      record21_legacy_usage st "experimental_use_unified_exec_tool"
        "UnifiedExec"

let features21_from_sources facts base profile overrides =
  let st = features21_with_defaults facts in
  let apply_source st source =
    let st =
      apply21_legacy_toggles st
        source.fcs21_experimental_use_unified_exec_tool
    in
    match source.fcs21_features with
    | Some t -> features21_apply_toml st t
    | None -> st
  in
  let st = apply_source st base in
  let st = apply_source st profile in
  let st =
    match overrides.fo21_web_search_request with
    | None -> st
    | Some enabled ->
        let st =
          features21_set_enabled st "WebSearchRequest" enabled
        in
        record21_legacy_usage st "web_search_request"
          "WebSearchRequest"
  in
  features21_normalize_dependencies st

(* ---------- feature_policy.rs ---------- *)

type feature_policy21 = Policy_production21

let feature_policy21_default = Policy_production21

let feature_policy21_allows_audience _policy = function
  | Audience_general21 -> true

let feature_policy21_allows policy feature_id =
  match spec21_of_id feature_id with
  | Some s -> feature_policy21_allows_audience policy s.fs21_audience
  | None -> invalid_arg ("missing FeatureSpec for " ^ feature_id)

(* first_disallowed scans the registry, not the
   enabled set. *)
let feature_policy21_first_disallowed policy st =
  match
    List.find_opt
      (fun s ->
         not (feature_policy21_allows_audience policy s.fs21_audience)
         && features21_enabled st s.fs21_id)
      features21_registry
  with
  | Some s -> Some s.fs21_id
  | None -> None

(* ---------- runtime_auth.rs ---------- *)

type runtime_auth_mode21 =
  | Runtime_auth_dual_header21
  | Runtime_auth_assertion_only21

let runtime_auth_mode21_default = Runtime_auth_dual_header21

let runtime_auth_mode21_to_string = function
  | Runtime_auth_dual_header21 -> "dual_header"
  | Runtime_auth_assertion_only21 -> "assertion_only"

let runtime_auth_mode21_of_string = function
  | "dual_header" -> Some Runtime_auth_dual_header21
  | "assertion_only" -> Some Runtime_auth_assertion_only21
  | _ -> None

type runtime_agent_instances_config21 = {
  rai21_enabled : bool option;
  rai21_mode : runtime_auth_mode21 option;
}

let runtime_agent_instances21_enabled c = c.rai21_enabled

(* ---------- FeaturesToml value extraction ----------
   The [features] table value (already validated by
   the ConfigToml decode in Codex_config_toml_types)
   resolved to the typed toggles above: a boolean
   shorthand sets only the toggle field, a table reads
   the toggle/side fields by name, and a positional
   seq reads them by declaration-order index (serde
   struct seq form, e.g. guardianv3 = [512, true,
   true, false, {}, {}, 1] sets enabled).  tool_
   registry carries no toggle and the removed
   apps_mcp_path_override is deserialize-only; neither
   enters entries().  Every other boolean key is a
   flattened toggle. *)

let features_toml21_of_value value =
  let entries =
    match value with Codex_toml.Table entries -> entries | _ -> []
  in
  let last key =
    List.fold_left
      (fun acc (k, v) -> if k = key then Some v else acc)
      None entries
  in
  let bool_field key field index =
    match last key with
    | Some (Codex_toml.Boolean enabled) ->
        if index = -1 then Some enabled else None
    | Some (Codex_toml.Table fields) -> (
        match List.assoc_opt field fields with
        | Some (Codex_toml.Boolean enabled) -> Some enabled
        | _ -> None)
    | Some (Codex_toml.Array items) -> (
        match List.nth_opt items index with
        | Some (Codex_toml.Boolean enabled) -> Some enabled
        | _ -> None)
    | _ -> None
  in
  (* toggle extraction: boolean shorthand or the
     toggle field; index -1 marks the shorthand arm *)
  let toggle key field index =
    match last key with
    | Some (Codex_toml.Boolean _) -> bool_field key field (-1)
    | _ -> bool_field key field index
  in
  let typed_keys =
    [ "tool_registry"; "apps_mcp_path_override"; "async_compaction";
      "code_mode"; "code_mode_host"; "non_prefixed_mcp_tool_names";
      "guardianv2"; "guardianv3"; "multi_agent_v2"; "token_budget";
      "context_management"; "rollout_budget"; "current_time_reminder";
      "network_proxy"; "send_message_to_user_async"; "sleep_tool";
      "runtime_agent_instances" ]
  in
  { ft21_entries =
      List.filter_map
        (fun (k, v) ->
          if List.mem k typed_keys then None
          else
            match v with
            | Codex_toml.Boolean enabled -> Some (k, enabled)
            | _ -> None)
        entries;
    ft21_async_compaction = toggle "async_compaction" "enabled" 0;
    ft21_code_mode = toggle "code_mode" "enabled" 0;
    ft21_code_mode_host = toggle "code_mode_host" "enabled" 0;
    ft21_non_prefixed_mcp_tool_names =
      toggle "non_prefixed_mcp_tool_names" "enabled" 0;
    ft21_guardianv2 = toggle "guardianv2" "enabled" 7;
    ft21_guardianv2_thread_context =
      bool_field "guardianv2" "thread_context" 9;
    ft21_guardianv3 = toggle "guardianv3" "enabled" 2;
    ft21_guardianv3_shadow_enabled =
      bool_field "guardianv3" "shadow_enabled" 3;
    ft21_multi_agent_v2 = toggle "multi_agent_v2" "enabled" 0;
    ft21_token_budget = toggle "token_budget" "enabled" 0;
    ft21_context_management =
      toggle "context_management" "experimental_mode" 0;
    ft21_rollout_budget = toggle "rollout_budget" "enabled" 1;
    ft21_current_time_reminder =
      toggle "current_time_reminder" "enabled" 0;
    ft21_network_proxy = toggle "network_proxy" "enabled" 0;
    ft21_send_message_to_user_async =
      toggle "send_message_to_user_async" "root_agent" 0;
    ft21_send_subagents =
      bool_field "send_message_to_user_async" "subagents" 1;
    ft21_send_direct_only =
      bool_field "send_message_to_user_async" "direct_only" 2;
    ft21_sleep_tool = toggle "sleep_tool" "enabled" 0;
    ft21_runtime_agent_instances =
      toggle "runtime_agent_instances" "enabled" 0 }

(* ---------- unstable-features warning ----------
   unstable_features_warning_event (features/src/
   lib.rs): the warning message, or None when
   suppressed, when no effective-features table is
   given, or when no configured-and-enabled feature
   is under development.  A configured key counts as
   enabled as a boolean true or as a table whose
   toggle field is true; unknown keys and features
   not enabled in the resolved state are skipped.
   Keys are sorted and joined.  The Event envelope
   (empty id, Warning msg) belongs to the protocol
   track; the message decision is here. *)
let features21_unstable_warning_message effective_features suppress st
    config_path =
  if suppress then None
  else
    match effective_features with
    | None -> None
    | Some table ->
        let keys =
          List.filter_map
            (fun (key, value) ->
              let is_enabled =
                value = Codex_toml.Boolean true
                ||
                match value with
                | Codex_toml.Table fields ->
                    List.assoc_opt (feature21_toggle_field key) fields
                    = Some (Codex_toml.Boolean true)
                | _ -> false
              in
              if not is_enabled then None
              else
                match spec21_of_key key with
                | Some spec
                  when spec.fs21_stage = Under_development21
                       && features21_enabled st spec.fs21_id ->
                    Some spec.fs21_key
                | _ -> None)
            table
        in
        (match List.sort_uniq compare keys with
        | [] -> None
        | keys ->
            Some
              (Printf.sprintf
                 "Under-development features enabled: %s. \
                  Under-development features are incomplete and may \
                  behave unpredictably. To suppress this warning, set \
                  `suppress_unstable_features_warning = true` in %s."
                 (String.concat ", " keys) config_path))

let live21_remaining_long_tail =
  [ "Feature enum Debug/Ord derive surface beyond \
     declaration order (protocol/TUI tracks)";
    "FeaturesToml typed-table field bodies beyond the \
     toggle/side-field extraction above (census + \
     validation in r21_precision; TOML value decode \
     in Codex_config_toml_types)";
    "experimental menu rendering + announcement \
     display (TUI track)";
    "statsig gate evaluation behind StatsigGates \
     (provider track); compile-time default arm here" ]
