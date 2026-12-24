(* Completeness round 27 (2026-12-25), protocol line: attribute /
   impl / field layer census + leak registry.

   Method: upstream codex 52baeae, owned crates protocol /
   history / rollout / state / app-server-protocol / prompts +
   the utils subcrates this track names (absolute-path, string,
   output-truncation, json-equality, path-uri, model-facing-id,
   redacted-string).  Non-test .rs (not tests/, not *_tests.rs,
   not tests.rs; #[cfg(test)] modules stripped).  Counts are
   lexical: pub struct/enum/trait/type/const/static decls,
   trait/inherent impl blocks, #[derive]/#[serde]/#[ts]/
   #[schemars]/#[cfg_attr] attribute occurrences, and pub
   fields.  "Absent" = the upstream name in snake_case (or
   verbatim / lowercase for constants) occurred nowhere as an
   identifier in occx/lib/protocol/*.ml at round-27 start
   (b21ce32b).  Absent is an upper bound on untranscribed:
   several were already bodied under prefixed or inlined names
   (event payload records, recorder_params, ordinal_state,
   quick_check_manager, template constants); round 27 gives
   every absent name an exact-name home with its attribute /
   impl / field semantics, in the module recorded per entry.
   Remaining absent after round 27: 0 by construction of this
   registry (each entry's occx_name is defined in its module).
   ococ overlap registered only; nothing reused. *)

type crate_census = {
  census_crate : string;
  census_structs : int;
  census_enums : int;
  census_traits : int;
  census_type_aliases : int;
  census_consts : int;
  census_statics : int;
  census_trait_impls : int;
  census_inherent_impls : int;
  census_derive_attrs : int;
  census_serde_attrs : int;
  census_ts_attrs : int;
  census_schemars_attrs : int;
  census_cfg_attrs : int;
  census_pub_fields : int;
}

let crate_censuses =
  [
    { census_crate = "protocol"; census_structs = 352; census_enums = 221; census_traits = 2; census_type_aliases = 4; census_consts = 97; census_statics = 0; census_trait_impls = 156; census_inherent_impls = 154; census_derive_attrs = 600; census_serde_attrs = 1154; census_ts_attrs = 495; census_schemars_attrs = 68; census_cfg_attrs = 0; census_pub_fields = 1487 };
    { census_crate = "history"; census_structs = 34; census_enums = 10; census_traits = 0; census_type_aliases = 0; census_consts = 1; census_statics = 0; census_trait_impls = 21; census_inherent_impls = 16; census_derive_attrs = 45; census_serde_attrs = 90; census_ts_attrs = 0; census_schemars_attrs = 3; census_cfg_attrs = 0; census_pub_fields = 124 };
    { census_crate = "rollout"; census_structs = 28; census_enums = 14; census_traits = 1; census_type_aliases = 5; census_consts = 10; census_statics = 1; census_trait_impls = 15; census_inherent_impls = 35; census_derive_attrs = 49; census_serde_attrs = 10; census_ts_attrs = 0; census_schemars_attrs = 0; census_cfg_attrs = 0; census_pub_fields = 65 };
    { census_crate = "state"; census_structs = 64; census_enums = 26; census_traits = 6; census_type_aliases = 2; census_consts = 28; census_statics = 6; census_trait_impls = 19; census_inherent_impls = 60; census_derive_attrs = 82; census_serde_attrs = 5; census_ts_attrs = 0; census_schemars_attrs = 0; census_cfg_attrs = 0; census_pub_fields = 225 };
    { census_crate = "app-server-protocol"; census_structs = 788; census_enums = 225; census_traits = 1; census_type_aliases = 12; census_consts = 11; census_statics = 0; census_trait_impls = 139; census_inherent_impls = 52; census_derive_attrs = 1008; census_serde_attrs = 1579; census_ts_attrs = 1796; census_schemars_attrs = 68; census_cfg_attrs = 1; census_pub_fields = 2576 };
    { census_crate = "prompts"; census_structs = 17; census_enums = 2; census_traits = 0; census_type_aliases = 0; census_consts = 14; census_statics = 0; census_trait_impls = 6; census_inherent_impls = 4; census_derive_attrs = 19; census_serde_attrs = 0; census_ts_attrs = 0; census_schemars_attrs = 0; census_cfg_attrs = 0; census_pub_fields = 57 };
    { census_crate = "utils/absolute-path"; census_structs = 2; census_enums = 0; census_traits = 2; census_type_aliases = 0; census_consts = 0; census_statics = 0; census_trait_impls = 11; census_inherent_impls = 3; census_derive_attrs = 1; census_serde_attrs = 0; census_ts_attrs = 0; census_schemars_attrs = 0; census_cfg_attrs = 0; census_pub_fields = 0 };
    { census_crate = "utils/string"; census_structs = 1; census_enums = 0; census_traits = 0; census_type_aliases = 0; census_consts = 0; census_statics = 0; census_trait_impls = 0; census_inherent_impls = 1; census_derive_attrs = 1; census_serde_attrs = 0; census_ts_attrs = 0; census_schemars_attrs = 0; census_cfg_attrs = 0; census_pub_fields = 2 };
    { census_crate = "utils/output-truncation"; census_structs = 2; census_enums = 0; census_traits = 0; census_type_aliases = 0; census_consts = 0; census_statics = 0; census_trait_impls = 1; census_inherent_impls = 1; census_derive_attrs = 1; census_serde_attrs = 0; census_ts_attrs = 0; census_schemars_attrs = 0; census_cfg_attrs = 0; census_pub_fields = 2 };
    { census_crate = "utils/json-equality"; census_structs = 0; census_enums = 0; census_traits = 0; census_type_aliases = 0; census_consts = 0; census_statics = 0; census_trait_impls = 0; census_inherent_impls = 0; census_derive_attrs = 1; census_serde_attrs = 1; census_ts_attrs = 0; census_schemars_attrs = 0; census_cfg_attrs = 0; census_pub_fields = 0 };
    { census_crate = "utils/path-uri"; census_structs = 4; census_enums = 5; census_traits = 0; census_type_aliases = 0; census_consts = 1; census_statics = 0; census_trait_impls = 18; census_inherent_impls = 9; census_derive_attrs = 9; census_serde_attrs = 3; census_ts_attrs = 5; census_schemars_attrs = 2; census_cfg_attrs = 0; census_pub_fields = 2 };
    { census_crate = "utils/model-facing-id"; census_structs = 7; census_enums = 1; census_traits = 1; census_type_aliases = 0; census_consts = 1; census_statics = 0; census_trait_impls = 1; census_inherent_impls = 7; census_derive_attrs = 8; census_serde_attrs = 2; census_ts_attrs = 0; census_schemars_attrs = 0; census_cfg_attrs = 0; census_pub_fields = 4 };
    { census_crate = "utils/redacted-string"; census_structs = 2; census_enums = 0; census_traits = 0; census_type_aliases = 0; census_consts = 1; census_statics = 0; census_trait_impls = 6; census_inherent_impls = 2; census_derive_attrs = 2; census_serde_attrs = 2; census_ts_attrs = 0; census_schemars_attrs = 0; census_cfg_attrs = 0; census_pub_fields = 0 };
  ]

type absent_surface = {
  absent_crate : string;
  absent_file : string;
  absent_kind : string;
  absent_name : string;
  absent_module : string;
  absent_occx_name : string;
}

let absent_surfaces =
  [
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/approvals.rs"; absent_kind = "struct"; absent_name = "ResolvedPermissionProfile"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "resolved_permission_profile" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/approvals.rs"; absent_kind = "enum"; absent_name = "EscalationPermissions"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "escalation_permissions" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/config_types.rs"; absent_kind = "struct"; absent_name = "ToolResultLogConfig"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "tool_result_log_config" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/config_types.rs"; absent_kind = "struct"; absent_name = "WebSearchFilters"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "web_search_filters" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/config_types.rs"; absent_kind = "struct"; absent_name = "WebSearchUserLocation"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "web_search_user_location" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/config_types.rs"; absent_kind = "struct"; absent_name = "WebSearchConfig"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "web_search_config" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/config_types.rs"; absent_kind = "enum"; absent_name = "ShellEnvironmentPolicyFilter"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "shell_environment_policy_filter" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/config_types.rs"; absent_kind = "enum"; absent_name = "WindowsSandboxProxySettingsMode"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "windows_sandbox_proxy_settings_mode" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/config_types.rs"; absent_kind = "enum"; absent_name = "WebSearchUserLocationType"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "web_search_user_location_type" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/config_types.rs"; absent_kind = "enum"; absent_name = "TrustLevel"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "trust_level" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/config_types.rs"; absent_kind = "enum"; absent_name = "AltScreenMode"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "alt_screen_mode" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp.rs"; absent_kind = "const"; absent_name = "ENTERPRISE_MANAGED_AUTHORIZATION_EXTENSION_ID"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "enterprise_managed_authorization_extension_id" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "enum"; absent_name = "McpApprovalCancellationReason"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "mcp_approval_cancellation_reason" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "APPROVAL_KIND_BROWSER_AUTH"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "approval_kind_browser_auth" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "APPROVAL_KIND_TOOL_SUGGESTION"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "approval_kind_tool_suggestion" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "REQUIRES_USER_INPUT_KEY"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "requires_user_input_key" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "REQUEST_TYPE_KEY"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "request_type_key" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "REQUEST_TYPE_APPROVAL_REQUEST"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "request_type_approval_request" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "STRICT_AUTO_REVIEW_KEY"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "strict_auto_review_key" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "SENSITIVE_ACTION_KEY"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "sensitive_action_key" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "APPROVALS_REVIEWER_KEY"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "approvals_reviewer_key" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "CANCELLATION_REASON_KEY"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "cancellation_reason_key" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "CONNECTOR_ID_KEY"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "connector_id_key" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "CONNECTOR_NAME_KEY"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "connector_name_key" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "CONNECTOR_DESCRIPTION_KEY"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "connector_description_key" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "TOOL_NAME_KEY"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "tool_name_key" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "TOOL_ANNOTATIONS_KEY"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "tool_annotations_key" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "TOOL_TITLE_KEY"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "tool_title_key" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "TOOL_DESCRIPTION_KEY"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "tool_description_key" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "TOOL_PARAMS_KEY"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "tool_params_key" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_approval_meta.rs"; absent_kind = "const"; absent_name = "TOOL_PARAMS_DISPLAY_KEY"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "tool_params_display_key" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_policy.rs"; absent_kind = "struct"; absent_name = "McpServerCommandMatcher"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "mcp_server_command_matcher" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_policy.rs"; absent_kind = "struct"; absent_name = "PluginMcpRequirements"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "plugin_mcp_requirements" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_policy.rs"; absent_kind = "enum"; absent_name = "McpServerIdentity"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "mcp_server_identity" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_policy.rs"; absent_kind = "enum"; absent_name = "McpServerValueMatcher"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "mcp_server_value_matcher" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/mcp_policy.rs"; absent_kind = "enum"; absent_name = "McpServerRequirement"; absent_module = "codex_protocol_config_mcp_policy_surface"; absent_occx_name = "mcp_server_requirement" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/models.rs"; absent_kind = "struct"; absent_name = "SearchToolCallParams"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "search_tool_call_params" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/models.rs"; absent_kind = "const"; absent_name = "BASE_INSTRUCTIONS_DEFAULT"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "base_instructions_default" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/openai_models.rs"; absent_kind = "struct"; absent_name = "CatalogModel"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "catalog_model" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/openai_models.rs"; absent_kind = "enum"; absent_name = "ModelOrigin"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "model_origin" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/openai_models.rs"; absent_kind = "type_alias"; absent_name = "ToolDescriptionPrefixes"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "tool_description_prefixes" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/permissions.rs"; absent_kind = "struct"; absent_name = "RawFileSystemSandboxEntry"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "raw_file_system_sandbox_entry" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/permissions.rs"; absent_kind = "struct"; absent_name = "RawFileSystemSandboxPolicy"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "raw_file_system_sandbox_policy" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/permissions.rs"; absent_kind = "struct"; absent_name = "FileSystemSandboxPolicyContext"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "file_system_sandbox_policy_context" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/permissions.rs"; absent_kind = "enum"; absent_name = "FileSystemSandboxEntryMissingPathBehavior"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "file_system_sandbox_entry_missing_path_behavior" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "RealtimeTranscriptDelta"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "realtime_transcript_delta" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "RealtimeTranscriptDone"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "realtime_transcript_done" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "RealtimeHandoffRequested"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "realtime_handoff_requested" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "RealtimeNoopRequested"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "realtime_noop_requested" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "RealtimeInputAudioSpeechStarted"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "realtime_input_audio_speech_started" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "RealtimeResponseCancelled"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "realtime_response_cancelled" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "RealtimeResponseCreated"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "realtime_response_created" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "RealtimeResponseDone"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "realtime_response_done" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "WarningEvent"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "warning_event" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "ContextCompactedEvent"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "context_compacted_event" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "TokenCountEvent"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "token_count_event" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "AgentReasoningEvent"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "agent_reasoning_event" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "AgentReasoningRawContentEvent"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "agent_reasoning_raw_content_event" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "AgentReasoningSectionBreakEvent"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "agent_reasoning_section_break_event" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "ConversationPathResponseEvent"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "conversation_path_response_event" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "ThreadRolledBackEvent"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "thread_rolled_back_event" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "struct"; absent_name = "StreamInfoEvent"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "stream_info_event" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "USER_INSTRUCTIONS_OPEN_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "user_instructions_open_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "USER_INSTRUCTIONS_CLOSE_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "user_instructions_close_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "ENVIRONMENT_CONTEXT_OPEN_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "environment_context_open_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "ENVIRONMENT_CONTEXT_CLOSE_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "environment_context_close_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "ENVIRONMENTS_INSTRUCTIONS_OPEN_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "environments_instructions_open_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "ENVIRONMENTS_INSTRUCTIONS_CLOSE_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "environments_instructions_close_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "APPS_INSTRUCTIONS_OPEN_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "apps_instructions_open_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "APPS_INSTRUCTIONS_CLOSE_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "apps_instructions_close_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "CATALOG_APPS_INSTRUCTIONS_OPEN_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "catalog_apps_instructions_open_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "CATALOG_APPS_INSTRUCTIONS_CLOSE_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "catalog_apps_instructions_close_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "SKILLS_INSTRUCTIONS_OPEN_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "skills_instructions_open_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "SKILLS_INSTRUCTIONS_CLOSE_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "skills_instructions_close_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "PLUGINS_INSTRUCTIONS_OPEN_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "plugins_instructions_open_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "PLUGINS_INSTRUCTIONS_CLOSE_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "plugins_instructions_close_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "TOOLS_OPEN_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "tools_open_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "TOOLS_CLOSE_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "tools_close_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "COLLABORATION_MODE_OPEN_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "collaboration_mode_open_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "COLLABORATION_MODE_CLOSE_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "collaboration_mode_close_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "MULTI_AGENT_MODE_OPEN_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "multi_agent_mode_open_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "MULTI_AGENT_MODE_CLOSE_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "multi_agent_mode_close_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "REALTIME_CONVERSATION_OPEN_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "realtime_conversation_open_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "REALTIME_CONVERSATION_CLOSE_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "realtime_conversation_close_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "CONTEXT_WINDOW_OPEN_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "context_window_open_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "CONTEXT_WINDOW_CLOSE_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "context_window_close_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "CONTEXT_WINDOW_GUIDANCE_OPEN_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "context_window_guidance_open_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/protocol.rs"; absent_kind = "const"; absent_name = "CONTEXT_WINDOW_GUIDANCE_CLOSE_TAG"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "context_window_guidance_close_tag" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/request_country.rs"; absent_kind = "struct"; absent_name = "InvalidRequestCountry"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "invalid_request_country" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/turn_input.rs"; absent_kind = "struct"; absent_name = "AnnotatedResponseItem"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "annotated_response_item" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/turn_input.rs"; absent_kind = "struct"; absent_name = "ResponseItemAnnotations"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "response_item_annotations" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/turn_input.rs"; absent_kind = "struct"; absent_name = "InjectedResponseItem"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "injected_response_item" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/turn_input.rs"; absent_kind = "struct"; absent_name = "ResponsesApiClientMetadataUpdate"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "responses_api_client_metadata_update" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/turn_input.rs"; absent_kind = "enum"; absent_name = "TurnInputMode"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "turn_input_mode" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/turn_input.rs"; absent_kind = "enum"; absent_name = "StartIfIdleSubmission"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "start_if_idle_submission" };
    { absent_crate = "protocol"; absent_file = "codex-rs/protocol/src/turn_input.rs"; absent_kind = "enum"; absent_name = "SteerSubmission"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "steer_submission" };
    { absent_crate = "history"; absent_file = "codex-rs/history/src/retained_source.rs"; absent_kind = "struct"; absent_name = "RetainedSourceId"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "retained_source_id" };
    { absent_crate = "history"; absent_file = "codex-rs/history/src/rollout_payload.rs"; absent_kind = "struct"; absent_name = "RolloutEventPayload"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "rollout_event_payload" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/compression.rs"; absent_kind = "enum"; absent_name = "RolloutCompressionTrigger"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "rollout_compression_trigger" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/compression.rs"; absent_kind = "const"; absent_name = "FILE_COUNTER"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "file_counter" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/compression.rs"; absent_kind = "const"; absent_name = "MATERIALIZE_COUNTER"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "materialize_counter" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/compression.rs"; absent_kind = "const"; absent_name = "RUN_COUNTER"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "run_counter" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/compression.rs"; absent_kind = "const"; absent_name = "RUN_DURATION_HISTOGRAM"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "run_duration_histogram" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/compression.rs"; absent_kind = "const"; absent_name = "TEMP_CLEANUP_COUNTER"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "temp_cleanup_counter" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/compression/error_metrics.rs"; absent_kind = "enum"; absent_name = "FailureMetric"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "failure_metric" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/list.rs"; absent_kind = "type_alias"; absent_name = "ConversationItem"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "conversation_item" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/list.rs"; absent_kind = "type_alias"; absent_name = "ConversationsPage"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "conversations_page" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/maintenance.rs"; absent_kind = "struct"; absent_name = "RolloutMaintenanceGuard"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "rollout_maintenance_guard" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/ordinal.rs"; absent_kind = "enum"; absent_name = "RolloutOrdinalState"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "rollout_ordinal_state" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/persistence_metrics.rs"; absent_kind = "struct"; absent_name = "RolloutPersistenceTelemetry"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "rollout_persistence_telemetry" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/recorder.rs"; absent_kind = "enum"; absent_name = "RolloutRecorderParams"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "rollout_recorder_params" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/search.rs"; absent_kind = "struct"; absent_name = "RolloutSearchCandidate"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "rollout_search_candidate" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/search.rs"; absent_kind = "type_alias"; absent_name = "RolloutSearchMatches"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "rollout_search_matches" };
    { absent_crate = "rollout"; absent_file = "codex-rs/rollout/src/state_db.rs"; absent_kind = "type_alias"; absent_name = "StateDbHandle"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "state_db_handle" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/log_db.rs"; absent_kind = "struct"; absent_name = "LogSinkQueueConfig"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "log_sink_queue_config" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/log_db.rs"; absent_kind = "trait"; absent_name = "LogWriter"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "Log_writer" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/log_db.rs"; absent_kind = "trait"; absent_name = "LogWriteFailureReporter"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "Log_write_failure_reporter" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/migrations.rs"; absent_kind = "static"; absent_name = "STATE_MIGRATOR"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "state_migrator" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/migrations.rs"; absent_kind = "static"; absent_name = "LOGS_MIGRATOR"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "logs_migrator" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/migrations.rs"; absent_kind = "static"; absent_name = "GOALS_MIGRATOR"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "goals_migrator" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/migrations.rs"; absent_kind = "static"; absent_name = "MEMORIES_MIGRATOR"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "memories_migrator" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/migrations.rs"; absent_kind = "static"; absent_name = "QUEUE_MIGRATOR"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "queue_migrator" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/migrations.rs"; absent_kind = "static"; absent_name = "THREAD_HISTORY_MIGRATOR"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "thread_history_migrator" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/model/graph.rs"; absent_kind = "enum"; absent_name = "DirectionalThreadSpawnEdgeStatus"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "directional_thread_spawn_edge_status" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/model/memories.rs"; absent_kind = "struct"; absent_name = "Stage1JobClaim"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "stage1_job_claim" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/model/thread_goal.rs"; absent_kind = "struct"; absent_name = "ThreadGoalRow"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "thread_goal_row" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/model/thread_metadata.rs"; absent_kind = "struct"; absent_name = "BackfillStats"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "backfill_stats" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/nfs_migration.rs"; absent_kind = "struct"; absent_name = "NfsDbMigration"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "nfs_db_migration" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/nfs_migration.rs"; absent_kind = "enum"; absent_name = "NfsDbMigrationOutcome"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "nfs_db_migration_outcome" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/runtime.rs"; absent_kind = "struct"; absent_name = "ThreadHistoryDb"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "thread_history_db" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/runtime/goals.rs"; absent_kind = "struct"; absent_name = "GoalStore"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "goal_store" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/runtime/memories.rs"; absent_kind = "struct"; absent_name = "MemoryStore"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "memory_store" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/runtime/model_ids.rs"; absent_kind = "type_alias"; absent_name = "ModelIdStoreFuture"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "model_id_store_future" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/runtime/queued_items.rs"; absent_kind = "struct"; absent_name = "SqliteQueueStore"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "sqlite_queue_store" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/runtime/reclamation.rs"; absent_kind = "struct"; absent_name = "SqliteReclamationWorker"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "sqlite_reclamation_worker" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/sqlite/busy_retry.rs"; absent_kind = "trait"; absent_name = "SqlitePoolWriteExt"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "Sqlite_pool_write_ext" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/sqlite/busy_retry.rs"; absent_kind = "trait"; absent_name = "SqliteWriteQueryExt"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "Sqlite_write_query_ext" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/sqlite/private.rs"; absent_kind = "enum"; absent_name = "AclPolicy"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "acl_policy" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/sqlite/validation.rs"; absent_kind = "struct"; absent_name = "SqliteQuickCheckManager"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "sqlite_quick_check_manager" };
    { absent_crate = "state"; absent_file = "codex-rs/state/src/telemetry.rs"; absent_kind = "type_alias"; absent_name = "DbTelemetryHandle"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "db_telemetry_handle" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/common.rs"; absent_kind = "const"; absent_name = "MESSAGE_BOARD_CLIENT_NAME"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "message_board_client_name" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v1.rs"; absent_kind = "struct"; absent_name = "LoginApiKeyParams"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "login_api_key_params" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v1.rs"; absent_kind = "struct"; absent_name = "UserSavedConfig"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "user_saved_config" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v1.rs"; absent_kind = "struct"; absent_name = "SandboxSettings"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "sandbox_settings" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v1.rs"; absent_kind = "struct"; absent_name = "InterruptConversationResponse"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "interrupt_conversation_response" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/account.rs"; absent_kind = "struct"; absent_name = "AccountSessionsLogoutParams"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "account_sessions_logout_params" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/config.rs"; absent_kind = "enum"; absent_name = "ConfigWriteErrorCode"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "config_write_error_code" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/feedback.rs"; absent_kind = "struct"; absent_name = "FeedbackParams"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "feedback_params" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/item.rs"; absent_kind = "struct"; absent_name = "AgentMessageDeltaExtension"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "agent_message_delta_extension" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/item.rs"; absent_kind = "struct"; absent_name = "GuardianCommandReviewAction"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "guardian_command_review_action" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/item.rs"; absent_kind = "struct"; absent_name = "GuardianExecveReviewAction"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "guardian_execve_review_action" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/item.rs"; absent_kind = "struct"; absent_name = "GuardianApplyPatchReviewAction"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "guardian_apply_patch_review_action" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/item.rs"; absent_kind = "struct"; absent_name = "GuardianNetworkAccessReviewAction"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "guardian_network_access_review_action" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/item.rs"; absent_kind = "struct"; absent_name = "GuardianMcpToolCallReviewAction"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "guardian_mcp_tool_call_review_action" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/item.rs"; absent_kind = "struct"; absent_name = "GuardianRequestPermissionsReviewAction"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "guardian_request_permissions_review_action" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/mcp.rs"; absent_kind = "struct"; absent_name = "McpServerRefreshParams"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "mcp_server_refresh_params" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/realtime.rs"; absent_kind = "enum"; absent_name = "ThreadRealtimeItemContent"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "thread_realtime_item_content" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/thread.rs"; absent_kind = "struct"; absent_name = "ThreadTurnsListPage"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "thread_turns_list_page" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/thread.rs"; absent_kind = "struct"; absent_name = "DeferredItemOutput"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "deferred_item_output" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/thread.rs"; absent_kind = "struct"; absent_name = "ThreadItemsListPage"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "thread_items_list_page" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/thread_list.rs"; absent_kind = "struct"; absent_name = "ThreadListEntry"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "thread_list_entry" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/thread_list.rs"; absent_kind = "struct"; absent_name = "ThreadListTurn"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "thread_list_turn" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/thread_list.rs"; absent_kind = "enum"; absent_name = "ThreadListInput"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "thread_list_input" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/thread_list.rs"; absent_kind = "enum"; absent_name = "DeferredImageInput"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "deferred_image_input" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/thread_list.rs"; absent_kind = "enum"; absent_name = "ThreadListItem"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "thread_list_item" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/thread_list.rs"; absent_kind = "enum"; absent_name = "DeferredImagePayload"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "deferred_image_payload" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/thread_list.rs"; absent_kind = "enum"; absent_name = "ThreadListRows"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "thread_list_rows" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/thread_list.rs"; absent_kind = "type_alias"; absent_name = "ThreadItemRows"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "thread_item_rows" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/protocol/v2/thread_list.rs"; absent_kind = "type_alias"; absent_name = "ThreadTurnRows"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "thread_turn_rows" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/rpc.rs"; absent_kind = "const"; absent_name = "JSONRPC_VERSION"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "jsonrpc_version" };
    { absent_crate = "app-server-protocol"; absent_file = "codex-rs/app-server-protocol/src/schema_fixtures.rs"; absent_kind = "struct"; absent_name = "SchemaFixtureOptions"; absent_module = "codex_app_server_absent_wire_surface"; absent_occx_name = "schema_fixture_options" };
    { absent_crate = "prompts"; absent_file = "codex-rs/prompts/src/model_messages/permissions.rs"; absent_kind = "const"; absent_name = "DANGER_FULL_ACCESS_TEMPLATE"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "danger_full_access_template" };
    { absent_crate = "prompts"; absent_file = "codex-rs/prompts/src/model_messages/permissions.rs"; absent_kind = "const"; absent_name = "READ_ONLY_TEMPLATE"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "read_only_template" };
    { absent_crate = "prompts"; absent_file = "codex-rs/prompts/src/realtime.rs"; absent_kind = "const"; absent_name = "BACKEND_PROMPT"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "backend_prompt" };
    { absent_crate = "prompts"; absent_file = "codex-rs/prompts/src/realtime.rs"; absent_kind = "const"; absent_name = "END_INSTRUCTIONS"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "end_instructions" };
    { absent_crate = "prompts"; absent_file = "codex-rs/prompts/src/realtime.rs"; absent_kind = "const"; absent_name = "START_INSTRUCTIONS"; absent_module = "codex_protocol_turn_permission_event_surface"; absent_occx_name = "start_instructions" };
    { absent_crate = "utils/absolute-path"; absent_file = "codex-rs/utils/absolute-path/src/lib.rs"; absent_kind = "trait"; absent_name = "PathBufExt"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "Path_buf_ext" };
    { absent_crate = "utils/model-facing-id"; absent_file = "codex-rs/utils/model-facing-id/src/bindings.rs"; absent_kind = "trait"; absent_name = "ModelIdKind"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "Model_id_kind" };
    { absent_crate = "utils/model-facing-id"; absent_file = "codex-rs/utils/model-facing-id/src/lib.rs"; absent_kind = "struct"; absent_name = "ModelFacingIdGeneratorState"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "model_facing_id_generator_state" };
    { absent_crate = "utils/model-facing-id"; absent_file = "codex-rs/utils/model-facing-id/src/lib.rs"; absent_kind = "enum"; absent_name = "RestoreError"; absent_module = "codex_rollout_state_wrapper_surface"; absent_occx_name = "restore_error" };
  ]

let absent_count = List.length absent_surfaces

let absent_count_by_kind kind =
  List.length (List.filter (fun a -> a.absent_kind = kind) absent_surfaces)

let absent_count_by_module module_name =
  List.length (List.filter (fun a -> a.absent_module = module_name) absent_surfaces)

let census_total f =
  List.fold_left (fun acc c -> acc + f c) 0 crate_censuses

let checks =
  [
    ( "attribute_impl_field_census_totals",
      census_total (fun c -> c.census_structs) = 1301
      && census_total (fun c -> c.census_enums) = 504
      && census_total (fun c -> c.census_trait_impls) = 393
      && census_total (fun c -> c.census_inherent_impls) = 344
      && census_total (fun c -> c.census_derive_attrs) = 1826
      && census_total (fun c -> c.census_serde_attrs) = 2846
      && census_total (fun c -> c.census_ts_attrs) = 2296
      && census_total (fun c -> c.census_schemars_attrs) = 141
      && census_total (fun c -> c.census_pub_fields) = 4544 );
    ( "absent_surface_registry_complete",
      absent_count = 180
      && absent_count_by_kind "struct" = 71
      && absent_count_by_kind "enum" = 30
      && absent_count_by_kind "const" = 58
      && absent_count_by_kind "type_alias" = 9
      && absent_count_by_kind "trait" = 6
      && absent_count_by_kind "static" = 6
      && absent_count_by_module "codex_protocol_config_mcp_policy_surface"
         + absent_count_by_module "codex_protocol_turn_permission_event_surface"
         + absent_count_by_module "codex_app_server_absent_wire_surface"
         + absent_count_by_module "codex_rollout_state_wrapper_surface"
         = absent_count );
    ( "round27_module_pin_counts",
      Codex_protocol_config_mcp_policy_surface.check_count = 9
      && Codex_protocol_turn_permission_event_surface.check_count = 16
      && Codex_app_server_absent_wire_surface.check_count = 10
      && Codex_rollout_state_wrapper_surface.check_count = 10 );
  ]

let check_count = List.length checks

