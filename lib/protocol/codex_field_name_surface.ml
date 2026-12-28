(* Completeness round 31 (2026-12-25), protocol line: field-name
   layer.  Census: upstream codex 52baeae, owned crates protocol /
   history / rollout / state / app-server-protocol / prompts +
   utils/{absolute-path,string,output-truncation,json-equality,
   path-uri,model-facing-id,redacted-string}; non-test .rs (not
   tests/, *_tests.rs, tests.rs; #[cfg(test)] items stripped).
   A field is a named struct field or enum struct-variant field
   only -- fn parameters, patterns, tuple fields and macro
   templates are excluded (the round-29 rough count mixed those
   in).  Totals: 5,978 fields (5,046 struct, 932 variant; 4,453
   pub), 1,996 unique names, 1,669 field-bearing owners
   (1,334 brace structs + 526 brace enums; the 3 macro-generated
   enums ClientRequest/ClientResponse/ClientResponsePayload carry
   no named fields of their own, their params structs are counted).
   A field is absent when its exact name occurs nowhere as an
   identifier in occx/lib/protocol code (strings and comments do
   not count) at round start (5d73a4f3): 928 occurrences, 696
   unique names, 415 owners (app-server-protocol 696, protocol
   124, history 50, rollout 33, state 22, prompts 3).  Absent is
   an upper bound: most bodies exist under prefixed record fields
   (wstc_context_size, rpr_strict_auto_review) or as JSON keys.
   Every absent occurrence gets an exact-name home: one submodule
   per owning type (variant), the binding named by the field
   (OCaml keywords inherit/method take a trailing underscore) and
   carrying owner, variant, wire name, rename rule or explicit
   rename, upstream type text, visibility, ordinal and
   skip/flatten/default flags.  The wire name is checked, not just
   recorded: [serde_field_rename] below is serde_derive
   RenameRule::apply_to_field transcribed 1:1, and the pins check
   every non-explicit descriptor against it.
   Wire audit over all 4,737 serde-derived non-skip non-flatten
   fields: 58 wire names occurred nowhere as a quoted string in
   occx (protocol 8, app-server-protocol 50).  Triage and the
   production fixes are in COVERAGE.md round 31; in short
   HookPromptXml @hook_run_id/$text are quick-xml names whose XML
   body already matched, the app-server 50 are newer
   params/response types carried by the generic envelope
   (params stay opaque JSON, so wire is preserved) and the
   generated schema, and the remaining protocol gaps got typed
   production codecs this round.
   ococ overlap registered only; nothing reused (ococ has no
   codex field wire surface).  This file homes the core crates
   (232); app-server homes are in
   codex_field_name_app_server_config_surface.ml (321) and
   codex_field_name_app_server_wire_surface.ml (375); the census
   and registry are in codex_field_name_census.ml. *)

type field_descriptor = {
  field_owner : string;
  field_variant : string option;
  field_name : string;
  field_wire_name : string;
  field_rename_rule : string option;
  field_explicit_rename : bool;
  field_type : string;
  field_is_pub : bool;
  field_ordinal : int;
  field_skip : bool;
  field_flatten : bool;
  field_has_default : bool;
}

(* serde_derive RenameRule::apply_to_field. *)
let serde_field_rename rule name =
  let pascal =
    let buf = Buffer.create (String.length name) in
    let cap = ref true in
    String.iter
      (fun c ->
        if c = '_' then cap := true
        else if !cap then begin
          Buffer.add_char buf (Char.uppercase_ascii c);
          cap := false
        end
        else Buffer.add_char buf c)
      name;
    Buffer.contents buf
  in
  match rule with
  | "lowercase" -> String.lowercase_ascii name
  | "UPPERCASE" -> String.uppercase_ascii name
  | "PascalCase" -> pascal
  | "camelCase" ->
      if pascal = "" then pascal
      else
        String.make 1 (Char.lowercase_ascii pascal.[0])
        ^ String.sub pascal 1 (String.length pascal - 1)
  | "snake_case" -> name
  | "SCREAMING_SNAKE_CASE" -> String.uppercase_ascii name
  | "kebab-case" -> String.map (fun c -> if c = '_' then '-' else c) name
  | "SCREAMING-KEBAB-CASE" ->
      String.map
        (fun c -> if c = '_' then '-' else Char.uppercase_ascii c)
        name
  | _ -> name


let field_of owner variant name wire rule explicit typ is_pub ordinal skip
    flatten has_default : field_descriptor =
  { field_owner = owner; field_variant = variant;
    field_name = name; field_wire_name = wire;
    field_rename_rule = rule; field_explicit_rename = explicit;
    field_type = typ; field_is_pub = is_pub;
    field_ordinal = ordinal; field_skip = skip;
    field_flatten = flatten; field_has_default = has_default }

module Protocol_config_types_shell_environment_policy = struct
  let f = field_of "ShellEnvironmentPolicy" None
  let inherit_ = f "inherit" "inherit" None false "ShellEnvironmentPolicyInherit" true 0 false false false
  let ignore_default_excludes = f "ignore_default_excludes" "ignore_default_excludes" None false "bool" true 1 false false false
  let exclude = f "exclude" "exclude" None false "Vec<EnvironmentVariablePattern>" true 2 false false false
  let include_only = f "include_only" "include_only" None false "Vec<EnvironmentVariablePattern>" true 4 false false false
  let use_profile = f "use_profile" "use_profile" None false "bool" true 5 false false false
end

module Protocol_config_types_web_search_tool_config = struct
  let f = field_of "WebSearchToolConfig" None
  let context_size = f "context_size" "context_size" None false "Option<WebSearchContextSize>" true 0 false false false
end

module Protocol_dynamic_tools_legacy_dynamic_tool_spec = struct
  let f = field_of "LegacyDynamicToolSpec" None
  let expose_to_context = f "expose_to_context" "exposeToContext" (Some "camelCase") false "Option<bool>" false 6 false false false
end

module Protocol_environment_turn_environment_selections = struct
  let f = field_of "TurnEnvironmentSelections" None
  let legacy_fallback_cwd = f "legacy_fallback_cwd" "legacy_fallback_cwd" None false "AbsolutePathBuf" true 0 false false false
end

module Protocol_environment_turn_environment_requests = struct
  let f = field_of "TurnEnvironmentRequests" None
  let legacy_fallback_cwd = f "legacy_fallback_cwd" "legacy_fallback_cwd" None false "AbsolutePathBuf" true 0 false false false
  let environment_requests = f "environment_requests" "environment_requests" None false "Vec<TurnEnvironmentRequest>" true 1 false false false
end

module Protocol_environment_environment_plugins_config = struct
  let f = field_of "EnvironmentPluginsConfig" None
  let invalid_plugin_ids = f "invalid_plugin_ids" "invalid_plugin_ids" None false "BTreeSet<String>" true 2 true false false
end

module Protocol_environment_environment_config = struct
  let f = field_of "EnvironmentConfig" None
  let environment_hooks = f "environment_hooks" "environment_hooks" None false "crate::hooks::HookEventsToml" true 0 false false false
  let allow_login_shell = f "allow_login_shell" "allow_login_shell" None false "bool" true 1 false false false
  let windows_sandbox_type = f "windows_sandbox_type" "windows_sandbox_type" None false "SandboxType" true 6 false false false
  let use_legacy_landlock = f "use_legacy_landlock" "use_legacy_landlock" None false "bool" true 7 false false false
  let exec_policy = f "exec_policy" "exec_policy" None false "Option<RequirementsExecPolicy>" true 8 false false false
  let mcp_policy = f "mcp_policy" "mcp_policy" None false "Option<EnvironmentMcpPolicy>" true 10 false false false
end

module Protocol_error_codex_err = struct
  let f = field_of "CodexErr" None
  let agent_context = f "agent_context" "agent_context" None false "Option<AgentErrorContext>" false 3 false false false
end

module Protocol_error_response_incomplete_error = struct
  let f = field_of "ResponseIncompleteError" None
  let partial_output = f "partial_output" "partial_output" None false "Vec<serde_json::Value>" true 0 false false false
end

module Protocol_error_cyber_policy_context = struct
  let f = field_of "CyberPolicyContext" None
  let resolved_program = f "resolved_program" "resolved_program" None false "Option<CyberAccessProgram>" true 2 false false false
end

module Protocol_error_unexpected_response_error = struct
  let f = field_of "UnexpectedResponseError" None
  let cf_ray = f "cf_ray" "cf_ray" None false "Option<String>" true 4 false false false
  let identity_authorization_error = f "identity_authorization_error" "identity_authorization_error" None false "Option<String>" true 6 false false false
end

module Protocol_error_usage_limit_reached_error = struct
  let f = field_of "UsageLimitReachedError" None
  let limit_window_minutes = f "limit_window_minutes" "limit_window_minutes" None false "Option<u16>" true 2 false false false
  let promo_message = f "promo_message" "promo_message" None false "Option<String>" true 4 false false false
end

module Protocol_error_env_var_error = struct
  let f = field_of "EnvVarError" None
  let var = f "var" "var" None false "String" true 0 false false false
end

module Protocol_exec_output_stream_output = struct
  let f = field_of "StreamOutput" None
  let truncated_after_lines = f "truncated_after_lines" "truncated_after_lines" None false "Option<u32>" true 1 false false false
end

module Protocol_hooks_hook_handler_config_command = struct
  let f = field_of "HookHandlerConfig" (Some "Command")
  let async = f "async" "async" None false "bool" false 3 false false true
end

module Protocol_items_display_stored_moderation = struct
  let f = field_of "StoredModeration" None
  let prompt_wellbeing_results = f "prompt_wellbeing_results" "promptWellbeingResults" None true "Option<Value>" false 2 false false false
end

module Protocol_items_agent_message_moderation = struct
  let f = field_of "AgentMessageModeration" None
  let prompt_wellbeing_results = f "prompt_wellbeing_results" "promptWellbeingResults" None true "Option<Vec<PromptWellbeingResult>>" true 0 false false true
end

module Protocol_items_reasoning_item = struct
  let f = field_of "ReasoningItem" None
  let raw_content = f "raw_content" "raw_content" None false "Vec<String>" true 2 false false true
end

module Protocol_items_model_invocation_context = struct
  let f = field_of "ModelInvocationContext" None
  let model_slug = f "model_slug" "model_slug" None false "String" true 0 false false false
end

module Protocol_items_command_execution_item = struct
  let f = field_of "CommandExecutionItem" None
  let executor_environment_id = f "executor_environment_id" "executor_environment_id" None false "Option<String>" true 1 true false false
end

module Protocol_items_mcp_app_ui = struct
  let f = field_of "McpAppUi" None
  let preferred_model_display_mode = f "preferred_model_display_mode" "preferredModelDisplayMode" (Some "camelCase") false "McpAppDisplayMode" true 1 false false false
end

module Protocol_mcp_mcp_resource_origin_checkpoint = struct
  let f = field_of "McpResourceOriginCheckpoint" None
  let origins = f "origins" "origins" None false "Vec<McpResourceOrigin>" true 0 false false false
end

module Protocol_mcp_mcp_resource_origin = struct
  let f = field_of "McpResourceOrigin" None
  let ambiguous_account = f "ambiguous_account" "ambiguous_account" None false "bool" true 6 false false true
end

module Protocol_mcp_mcp_server_info = struct
  let f = field_of "McpServerInfo" None
  let website_url = f "website_url" "websiteUrl" (Some "camelCase") false "Option<String>" true 5 false false false
end

module Protocol_mcp_resource_content_blob = struct
  let f = field_of "ResourceContent" (Some "Blob")
  let blob = f "blob" "blob" (Some "camelCase") false "String" false 2 false false false
end

module Protocol_models_item_metadata_stored_metadata = struct
  let f = field_of "StoredMetadata" None
  let harness_injected = f "harness_injected" "harness_injected" None false "Option<bool>" false 1 false false true
  let source_tool_namespace = f "source_tool_namespace" "source_tool_namespace" None false "Option<String>" false 2 false false true
end

module Protocol_models_mcp_content_mcp_content_resource_link = struct
  let f = field_of "McpContent" (Some "ResourceLink")
  let _link = f "_link" "_link" None false "Resource" false 0 false true false
end

module Protocol_models_mcp_content_mcp_content_resource = struct
  let f = field_of "McpContent" (Some "Resource")
  let _resource = f "_resource" "resource" None true "ResourceContent" false 0 false false false
end

module Protocol_models_internal_chat_message_metadata_passthrough = struct
  let f = field_of "InternalChatMessageMetadataPassthrough" None
  let content_item_kinds = f "content_item_kinds" "content_item_kinds" None false "Option<Vec<ContentItemKind>>" true 3 false false true
  let executed_tool_calls = f "executed_tool_calls" "executed_tool_calls" None false "Option<Vec<ExecutedToolCall>>" true 6 false false true
  let tool_calls_complete = f "tool_calls_complete" "tool_calls_complete" None false "Option<bool>" true 7 false false true
end

module Protocol_openai_models_guardian_guardian_model_policy = struct
  let f = field_of "GuardianModelPolicy" None
  let other_tools = f "other_tools" "other_tools" None false "GuardianReviewMode" true 6 false false true
  let unscored_action = f "unscored_action" "unscored_action" None false "GuardianUnscoredAction" true 7 false false true
  let initial_cua_call = f "initial_cua_call" "initial_cua_call" None false "Option<bool>" true 8 false false true
  let sandboxed_exec_commands = f "sandboxed_exec_commands" "sandboxed_exec_commands" None false "Option<bool>" true 9 false false true
end

module Protocol_permissions_deny_read_validator_deny_read_validator = struct
  let f = field_of "DenyReadValidator" None
  let required_entries = f "required_entries" "required_entries" None false "Vec<FileSystemSandboxEntry>" false 0 false false false
end

module Protocol_permissions_enforcement_resolved_file_system_permissions = struct
  let f = field_of "ResolvedFileSystemPermissions" None
  let unreadable_globs = f "unreadable_globs" "unreadable_globs" None false "Vec<String>" true 6 false false false
end

module Protocol_permissions_local_aliases_local_policy_context = struct
  let f = field_of "LocalPolicyContext" None
  let temporary_directories = f "temporary_directories" "temporary_directories" None false "Vec<PathUri>" false 2 false false false
end

module Protocol_permissions_path_access_path_access_matcher = struct
  let f = field_of "PathAccessMatcher" None
  let full_disk_write_access = f "full_disk_write_access" "full_disk_write_access" None false "OnceLock<bool>" false 3 false false false
end

module Protocol_permissions_file_system_sandbox_policy_context = struct
  let f = field_of "FileSystemSandboxPolicyContext" None
  let temporary_directories = f "temporary_directories" "temporary_directories" None false "Option<&'a [PathUri]>" true 3 false false false
end

module Protocol_permissions_resolved_file_system_entry = struct
  let f = field_of "ResolvedFileSystemEntry" None
  let ambient_temp_root = f "ambient_temp_root" "ambient_temp_root" None false "bool" false 2 false false false
end

module Protocol_permissions_read_deny_matcher = struct
  let f = field_of "ReadDenyMatcher" None
  let native_cwd = f "native_cwd" "native_cwd" None false "Option<AbsolutePathBuf>" false 0 false false false
  let temporary_directories = f "temporary_directories" "temporary_directories" None false "Vec<PathUri>" false 2 false false false
end

module Protocol_protocol_conversation_start_params = struct
  let f = field_of "ConversationStartParams" None
  let client_managed_handoffs = f "client_managed_handoffs" "client_managed_handoffs" None false "bool" true 0 false false false
  let delegation_ack_filler = f "delegation_ack_filler" "delegation_ack_filler" None false "Option<bool>" true 1 false false false
  let flush_transcript_tail_on_session_end = f "flush_transcript_tail_on_session_end" "flush_transcript_tail_on_session_end" None false "bool" true 2 false false false
  let codex_responses_as_items = f "codex_responses_as_items" "codex_responses_as_items" None false "bool" true 3 false false false
  let codex_response_item_prefix = f "codex_response_item_prefix" "codex_response_item_prefix" None false "Option<String>" true 4 false false false
  let backend_reasoning_status = f "backend_reasoning_status" "backend_reasoning_status" None false "bool" true 6 false false false
  let codex_response_handoff_channel_prefixes = f "codex_response_handoff_channel_prefixes" "codex_response_handoff_channel_prefixes" None false "Option<BTreeMap<String, Vec<String>>>" true 7 false false false
  let output_modality = f "output_modality" "output_modality" None false "RealtimeOutputModality" true 9 false false false
  let include_startup_context = f "include_startup_context" "include_startup_context" None false "bool" true 10 false false false
  let voice_session_id = f "voice_session_id" "voice_session_id" None false "Option<String>" true 16 false false false
end

module Protocol_protocol_realtime_attachment_options = struct
  let f = field_of "RealtimeAttachmentOptions" None
  let cancel = f "cancel" "cancel" None false "Option<watch::Receiver<bool>>" true 0 false false false
  let start_before = f "start_before" "start_before" None false "Option<SystemTime>" true 1 false false false
  let existing_call_auth = f "existing_call_auth" "existing_call_auth" None false "RealtimeExistingCallAuth" true 2 false false false
  let attest_realtime_origin = f "attest_realtime_origin" "attest_realtime_origin" None false "bool" true 3 false false false
end

module Protocol_protocol_realtime_sideband_transport = struct
  let f = field_of "RealtimeSidebandTransport" None
  let outgoing = f "outgoing" "outgoing" None false "tokio::sync::mpsc::Sender<String>" true 1 false false false
end

module Protocol_protocol_realtime_voices_list = struct
  let f = field_of "RealtimeVoicesList" None
  let default_v1 = f "default_v1" "defaultV1" (Some "camelCase") false "RealtimeVoice" true 3 false false false
  let default_v2 = f "default_v2" "defaultV2" (Some "camelCase") false "RealtimeVoice" true 4 false false false
end

module Protocol_protocol_realtime_audio_frame = struct
  let f = field_of "RealtimeAudioFrame" None
  let sample_rate = f "sample_rate" "sample_rate" None false "u32" true 1 false false false
  let num_channels = f "num_channels" "num_channels" None false "u16" true 2 false false false
  let samples_per_channel = f "samples_per_channel" "samples_per_channel" None false "Option<u32>" true 3 false false false
end

module Protocol_protocol_hook_run_summary = struct
  let f = field_of "HookRunSummary" None
  let event_name = f "event_name" "event_name" (Some "snake_case") false "HookEventName" true 2 false false false
  let handler_type = f "handler_type" "handler_type" (Some "snake_case") false "HookHandlerType" true 3 false false false
  let execution_mode = f "execution_mode" "execution_mode" (Some "snake_case") false "HookExecutionMode" true 4 false false false
  let display_order = f "display_order" "display_order" (Some "snake_case") false "i64" true 8 false false false
end

module Protocol_protocol_guardian_response_attribution = struct
  let f = field_of "GuardianResponseAttribution" None
  let incomplete_error = f "incomplete_error" "incomplete_error" None false "bool" true 2 false false true
end

module Protocol_protocol_engine_timing = struct
  let f = field_of "EngineTiming" None
  let num_engine_calls = f "num_engine_calls" "numEngineCalls" (Some "camelCase") false "u32" true 3 false false false
  let engine_service_ttft_ms = f "engine_service_ttft_ms" "engineServiceTtftMs" (Some "camelCase") false "Option<f64>" true 4 false false false
  let engine_service_sampling_ms = f "engine_service_sampling_ms" "engineServiceSamplingMs" (Some "camelCase") false "Option<f64>" true 5 false false false
end

module Protocol_protocol_misalignment_error_details = struct
  let f = field_of "MisalignmentErrorDetails" None
  let error_type = f "error_type" "error_type" None false "Option<String>" true 0 false false true
  let detailed_explanation = f "detailed_explanation" "detailed_explanation" None false "Option<String>" true 1 false false true
  let steer = f "steer" "steer" None false "Option<MisalignmentSteer>" true 2 false false true
end

module Protocol_protocol_targeted_answer_moderation = struct
  let f = field_of "TargetedAnswerModeration" None
  let prompt_wellbeing_results = f "prompt_wellbeing_results" "promptWellbeingResults" None true "Option<Vec<crate::items::PromptWellbeingResult>>" true 0 false false true
end

module Protocol_protocol_thread_settings_snapshot = struct
  let f = field_of "ThreadSettingsSnapshot" None
  let spawn_environment_ids = f "spawn_environment_ids" "spawn_environment_ids" None false "Option<Vec<String>>" true 0 false false true
  let requested_approvals_reviewer = f "requested_approvals_reviewer" "requested_approvals_reviewer" None false "Option<ApprovalsReviewer>" true 7 false false true
end

module Protocol_protocol_token_usage = struct
  let f = field_of "TokenUsage" None
  let codex_rollout_budget_units = f "codex_rollout_budget_units" "codex_rollout_budget_units" None false "Option<serde_json::Number>" true 6 false false true
end

module Protocol_protocol_review_output_event = struct
  let f = field_of "ReviewOutputEvent" None
  let overall_correctness = f "overall_correctness" "overall_correctness" None false "String" true 1 false false false
  let overall_explanation = f "overall_explanation" "overall_explanation" None false "String" true 2 false false false
  let overall_confidence_score = f "overall_confidence_score" "overall_confidence_score" None false "f32" true 3 false false false
end

module Protocol_protocol_review_finding = struct
  let f = field_of "ReviewFinding" None
  let confidence_score = f "confidence_score" "confidence_score" None false "f32" true 2 false false false
  let code_location = f "code_location" "code_location" None false "ReviewCodeLocation" true 4 false false false
end

module Protocol_protocol_review_code_location = struct
  let f = field_of "ReviewCodeLocation" None
  let line_range = f "line_range" "line_range" None false "ReviewLineRange" true 1 false false false
end

module Protocol_protocol_skill_metadata = struct
  let f = field_of "SkillMetadata" None
  let short_description = f "short_description" "short_description" None false "Option<String>" true 2 false false true
  let dependencies = f "dependencies" "dependencies" None false "Option<SkillDependencies>" true 4 false false true
end

module Protocol_protocol_skill_interface = struct
  let f = field_of "SkillInterface" None
  let short_description = f "short_description" "short_description" None false "Option<String>" true 1 false false false
  let icon_small = f "icon_small" "icon_small" None false "Option<AbsolutePathBuf>" true 2 false false false
  let icon_large = f "icon_large" "icon_large" None false "Option<AbsolutePathBuf>" true 3 false false false
  let brand_color = f "brand_color" "brand_color" None false "Option<String>" true 4 false false false
  let default_prompt = f "default_prompt" "default_prompt" None false "Option<String>" true 5 false false false
end

module Protocol_protocol_chunk = struct
  let f = field_of "Chunk" None
  let orig_index = f "orig_index" "orig_index" None false "u32" true 0 false false false
  let deleted_lines = f "deleted_lines" "deleted_lines" None false "Vec<String>" true 1 false false false
  let inserted_lines = f "inserted_lines" "inserted_lines" None false "Vec<String>" true 2 false false false
end

module Protocol_realtime_realtime_item = struct
  let f = field_of "RealtimeItem" None
  let observed_at_ms = f "observed_at_ms" "observed_at_ms" None false "Option<i64>" true 2 false false true
end

module Protocol_request_permissions_request_permissions_response = struct
  let f = field_of "RequestPermissionsResponse" None
  let strict_auto_review = f "strict_auto_review" "strict_auto_review" None false "bool" true 2 false false true
end

module Protocol_request_user_input_request_user_input_question = struct
  let f = field_of "RequestUserInputQuestion" None
  let is_other = f "is_other" "isOther" None true "bool" true 3 false false true
  let is_secret = f "is_secret" "isSecret" None true "bool" true 4 false false true
end

module Protocol_request_user_input_request_user_input_answer = struct
  let f = field_of "RequestUserInputAnswer" None
  let answers = f "answers" "answers" None false "Vec<String>" true 0 false false false
end

module Protocol_request_user_input_request_user_input_response = struct
  let f = field_of "RequestUserInputResponse" None
  let answers = f "answers" "answers" None false "HashMap<String, RequestUserInputAnswer>" true 0 false false false
end

module Protocol_response_usage_response_usage_metadata = struct
  let f = field_of "ResponseUsageMetadata" None
  let amount = f "amount" "amount" None false "Option<String>" true 0 false false false
end

module Protocol_security_risk_security_risk_score = struct
  let f = field_of "SecurityRiskScore" None
  let sampled_at = f "sampled_at" "sampled_at" None false "Option<DateTime<Utc>>" true 3 false false true
end

module Protocol_turn_input_turn_input_request = struct
  let f = field_of "TurnInputRequest" None
  let user_input_extension_data = f "user_input_extension_data" "user_input_extension_data" None false "BTreeMap<String, Value>" true 1 false false false
  let additional_context = f "additional_context" "additional_context" None false "Option<BTreeMap<String, AdditionalContextEntry>>" true 4 false false false
  let responsesapi_client_metadata = f "responsesapi_client_metadata" "responsesapi_client_metadata" None false "ResponsesApiClientMetadataUpdate" true 5 false false false
end

module Protocol_turn_input_cyber_fallback_progress = struct
  let f = field_of "CyberFallbackProgress" None
  let recovery_id = f "recovery_id" "recovery_id" None false "String" true 1 false false false
  let to_program = f "to_program" "to_program" None false "CyberAccessProgram" true 4 false false false
end

module Protocol_turn_input_turn_start_options = struct
  let f = field_of "TurnStartOptions" None
  let inferred_workspace_kind = f "inferred_workspace_kind" "inferred_workspace_kind" None false "Option<String>" true 1 false false false
  let final_output_json_schema = f "final_output_json_schema" "final_output_json_schema" None false "Option<Value>" true 3 false false false
  let cyber_fallback = f "cyber_fallback" "cyber_fallback" None false "Option<CyberFallbackRequest>" true 11 false false false
  let inherited_client_metadata = f "inherited_client_metadata" "inherited_client_metadata" None false "HashMap<String, String>" true 12 false false false
end

module History_compaction_resume_metadata_compaction_resume_metadata = struct
  let f = field_of "CompactionResumeMetadata" None
  let observation_clock_floor_ms = f "observation_clock_floor_ms" "observation_clock_floor_ms" None false "Option<i64>" true 4 false false true
  let last_started_turn_id = f "last_started_turn_id" "last_started_turn_id" None false "Option<String>" true 6 false false false
end

module History_compaction_resume_metadata_spawn_environment_grant = struct
  let f = field_of "SpawnEnvironmentGrant" None
  let environment_ids = f "environment_ids" "environment_ids" None false "Vec<String>" true 1 false false false
end

module History_guardian_history_guardian_retained_omissions = struct
  let f = field_of "GuardianRetainedOmissions" None
  let user_instructions = f "user_instructions" "user_instructions" None false "bool" true 0 false false false
  let assistant_context = f "assistant_context" "assistant_context" None false "bool" true 1 false false false
end

module History_guardian_history_entry = struct
  let f = field_of "Entry" None
  let guardian_metadata = f "guardian_metadata" "guardian_metadata" None false "Option<Cow<'a, CodexHarnessMetadata>>" false 1 false false true
end

module History_initial_context_ids_initial_context_ids = struct
  let f = field_of "InitialContextIds" None
  let initial_window_id = f "initial_window_id" "initial_window_id" None false "ContextWindowId" true 1 false false false
end

module History_lib_codex_harness_metadata = struct
  let f = field_of "CodexHarnessMetadata" None
  let realtime_handoff = f "realtime_handoff" "realtime_handoff" None false "Option<Box<RealtimeHandoffMetadata>>" true 0 false false true
  let realtime_session_input = f "realtime_session_input" "realtime_session_input" None false "Option<Box<RealtimeSessionInputMetadata>>" true 1 false false true
  let realtime_session_end_input = f "realtime_session_end_input" "realtime_session_end_input" None false "bool" true 2 false false true
  let history_sequence = f "history_sequence" "history_sequence" None false "Option<u64>" true 3 false false true
  let sampled_through_sequence = f "sampled_through_sequence" "sampled_through_sequence" None false "Option<u64>" true 4 false false true
  let image_replay_sources = f "image_replay_sources" "image_replay_sources" None false "Vec<ImageReplaySource>" true 5 false false true
  let prepared_file_image_dimensions = f "prepared_file_image_dimensions" "prepared_file_image_dimensions" None false "BTreeMap<String, (u32, u32)>" true 6 true false false
  let file_audio_transcripts = f "file_audio_transcripts" "file_audio_transcripts" None false "BTreeMap<String, Arc<str>>" true 7 false false true
  let inline_audio_transcripts = f "inline_audio_transcripts" "inline_audio_transcripts" None false "Vec<Option<Arc<str>>>" true 8 false false true
  let omitted_tool_audio_transcripts = f "omitted_tool_audio_transcripts" "omitted_tool_audio_transcripts" None false "BTreeSet<String>" true 9 false false true
  let guardian_sources = f "guardian_sources" "guardian_sources" None false "Vec<RetainedSource>" true 10 false false true
  let guardian_review_ids = f "guardian_review_ids" "guardian_review_ids" None false "Vec<codex_protocol::ResponseItemId>" true 11 false false true
  let guardian_source_order_guidance = f "guardian_source_order_guidance" "guardian_source_order_guidance" None false "bool" true 13 false false true
  let additional_context_tool_output = f "additional_context_tool_output" "additional_context_tool_output" None false "bool" true 16 false false true
  let client_authored = f "client_authored" "client_authored" None false "bool" true 17 false false true
  let retain_across_windows = f "retain_across_windows" "retain_across_windows" None false "Option<bool>" true 18 false false true
  let retain_in_children = f "retain_in_children" "retain_in_children" None false "Option<bool>" true 19 false false true
  let history_truncation_token_limit = f "history_truncation_token_limit" "fallback_token_limit_override" None true "Option<usize>" true 20 false false true
  let producer_bounded_tool_audio = f "producer_bounded_tool_audio" "producer_bounded_tool_audio" None false "bool" true 21 true false false
  let tool_audio_budget_applied = f "tool_audio_budget_applied" "tool_audio_budget_applied" None false "bool" true 22 false false true
  let delivered_assistant_message = f "delivered_assistant_message" "delivered_assistant_message" None false "Option<String>" true 23 false false true
  let delivered_assistant_message_incomplete = f "delivered_assistant_message_incomplete" "delivered_assistant_message_incomplete" None false "bool" true 24 false false true
  let harness_authored_configuration = f "harness_authored_configuration" "harness_authored_configuration" None false "bool" true 25 false false true
  let compaction_without_file_error_sources = f "compaction_without_file_error_sources" "compaction_without_file_error_sources" None false "bool" true 26 false false true
  let compaction_model_hash = f "compaction_model_hash" "compaction_model_hash" None false "Option<String>" true 27 false false true
  let compaction_output = f "compaction_output" "compaction_output" None false "bool" true 29 false false true
  let inherited_user_message = f "inherited_user_message" "inherited_user_message" None false "bool" true 30 false false true
end

module History_lib_realtime_handoff_metadata = struct
  let f = field_of "RealtimeHandoffMetadata" None
  let observed_at_ms = f "observed_at_ms" "observed_at_ms" None false "i64" true 2 false false false
end

module History_lib_realtime_session_input_metadata = struct
  let f = field_of "RealtimeSessionInputMetadata" None
  let observed_at_ms = f "observed_at_ms" "observed_at_ms" None false "i64" true 2 false false false
end

module History_lib_image_replay_source = struct
  let f = field_of "ImageReplaySource" None
  let prepared_url_digest = f "prepared_url_digest" "prepared_url_digest" None false "Vec<u8>" true 0 false false false
  let original_data_url = f "original_data_url" "original_data_url" None false "Arc<str>" true 2 false false false
end

module History_lib_rollout_event_metadata = struct
  let f = field_of "RolloutEventMetadata" None
  let persist_full_mcp_arguments = f "persist_full_mcp_arguments" "persist_full_mcp_arguments" None false "bool" true 0 false false false
end

module History_lib_resumed_history = struct
  let f = field_of "ResumedHistory" None
  let history_revision = f "history_revision" "history_revision" None false "Option<String>" true 2 true false false
end

module History_reconciled_retained_context_reconciled_retained_context = struct
  let f = field_of "ReconciledRetainedContext" None
  let latest_user_turn_id = f "latest_user_turn_id" "latest_user_turn_id" None false "Option<String>" true 2 false false false
  let missing_user_messages = f "missing_user_messages" "missing_user_messages" None false "bool" true 3 false false false
end

module History_retained_context_retained_context = struct
  let f = field_of "RetainedContext" None
  let verified_answers = f "verified_answers" "verified_answers" None false "VecDeque<Ordered<VerifiedAnswer>>" false 1 false false false
  let verified_answers_incomplete = f "verified_answers_incomplete" "incomplete" None true "bool" false 2 false false false
  let user_messages = f "user_messages" "user_messages" None false "VecDeque<Ordered<RetainedUserMessage>>" false 3 false false true
  let user_messages_incomplete = f "user_messages_incomplete" "user_messages_incomplete" None false "bool" false 4 false false true
  let assistant_messages = f "assistant_messages" "assistant_messages" None false "VecDeque<Ordered<RetainedUserMessage>>" false 5 false false true
  let assistant_messages_incomplete = f "assistant_messages_incomplete" "assistant_messages_incomplete" None false "bool" false 7 false false true
  let sender_deliveries = f "sender_deliveries" "sender_deliveries" None false "VecDeque<Ordered<SenderUserMessages>>" false 9 false false true
end

module History_rollout_payload_rollout_event_map = struct
  let f = field_of "RolloutEventMap" None
  let error_field = f "error_field" "error_field" None false "bool" false 1 false false false
end

module Rollout_compression_blocking_reader_measured_lines = struct
  let f = field_of "MeasuredLines" None
  let queue_duration = f "queue_duration" "queue_duration" None false "Duration" false 3 false false false
end

module Rollout_compression_read_diagnostics_failure_details = struct
  let f = field_of "FailureDetails" None
  let first_frame_content_bytes = f "first_frame_content_bytes" "first_frame_content_bytes" None false "Option<u64>" false 1 false false false
  let file_changed = f "file_changed" "file_changed" None false "Option<bool>" false 3 false false false
end

module Rollout_compression_read_diagnostics_source = struct
  let f = field_of "Source" None
  let opened_metadata = f "opened_metadata" "opened_metadata" None false "Option<Metadata>" false 1 false false false
end

module Rollout_compression_read_metrics_read_metrics = struct
  let f = field_of "ReadMetrics" None
  let reached_eof = f "reached_eof" "reached_eof" None false "bool" true 1 false false false
  let read_any_line = f "read_any_line" "read_any_line" None false "bool" true 3 false false false
end

module Rollout_compression_read_metrics_read_failure = struct
  let f = field_of "ReadFailure" None
  let read_progress = f "read_progress" "read_progress" None false "&'static str" false 3 false false false
end

module Rollout_compression_compression_pass = struct
  let f = field_of "CompressionPass" None
  let _maintenance = f "_maintenance" "_maintenance" None false "crate::RolloutMaintenanceGuard" false 0 false false false
  let writer_locks = f "writer_locks" "writer_locks" None false "crate::WriterLockCoordinator" false 1 false false false
end

module Rollout_compression_file_state = struct
  let f = field_of "FileState" None
  let change_time = f "change_time" "change_time" None false "(i64, i64)" false 3 false false false
end

module Rollout_images_rollout_image = struct
  let f = field_of "RolloutImage" None
  let representation = f "representation" "representation" None false "ImageRepresentation" false 1 false false false
end

module Rollout_list_threads_page = struct
  let f = field_of "ThreadsPage" None
  let num_scanned_files = f "num_scanned_files" "num_scanned_files" None false "usize" true 2 false false false
end

module Rollout_list_thread_item = struct
  let f = field_of "ThreadItem" None
  let attached_to_thread_id = f "attached_to_thread_id" "attached_to_thread_id" None false "Option<ThreadId>" true 14 false false false
end

module Rollout_list_head_tail_summary = struct
  let f = field_of "HeadTailSummary" None
  let saw_session_meta = f "saw_session_meta" "saw_session_meta" None false "bool" false 1 false false false
  let has_fork_history = f "has_fork_history" "has_fork_history" None false "bool" false 2 false false false
  let attached_to_thread_id = f "attached_to_thread_id" "attached_to_thread_id" None false "Option<ThreadId>" false 3 false false false
end

module Rollout_list_files_by_created_at_visitor = struct
  let f = field_of "FilesByCreatedAtVisitor" None
  let more_matches_available = f "more_matches_available" "more_matches_available" None false "bool" false 3 false false false
end

module Rollout_list_provider_matcher = struct
  let f = field_of "ProviderMatcher" None
  let matches_default_provider = f "matches_default_provider" "matches_default_provider" None false "bool" false 1 false false false
end

module Rollout_model_context_call = struct
  let f = field_of "Call" None
  let _arguments = f "_arguments" "arguments" None true "IgnoredAny" false 0 false false false
  let _result = f "_result" "result" None true "Option<IgnoredAny>" false 1 false false true
end

module Rollout_persistence_metrics_rollout_persistence_telemetry = struct
  let f = field_of "RolloutPersistenceTelemetry" None
  let turn_state = f "turn_state" "turn_state" None false "Option<Arc<Mutex<TurnMeasurementState>>>" false 2 false false false
end

module Rollout_recorder_rollout_recorder = struct
  let f = field_of "RolloutRecorder" None
  let tx = f "tx" "tx" None false "Sender<RolloutCmd>" false 0 false false false
  let writer_task = f "writer_task" "writer_task" None false "Arc<RolloutWriterTask>" false 1 false false false
end

module Rollout_recorder_rollout_recorder_params_create = struct
  let f = field_of "RolloutRecorderParams" (Some "Create")
  let initial_window_id = f "initial_window_id" "initial_window_id" None false "Option<codex_protocol::ContextWindowId>" false 21 false false false
end

module Rollout_recorder_rollout_writer_task = struct
  let f = field_of "RolloutWriterTask" None
  let _writer_lock = f "_writer_lock" "_writer_lock" None false "Option<Arc<crate::WriterLockGuard>>" false 0 false false false
  let creation_meta_flushed = f "creation_meta_flushed" "creation_meta_flushed" None false "Option<AtomicBool>" false 1 false false false
end

module Rollout_recorder_rollout_writer_state = struct
  let f = field_of "RolloutWriterState" None
  let writer_task = f "writer_task" "writer_task" None false "Arc<RolloutWriterTask>" false 0 false false false
  let deferred_creation = f "deferred_creation" "deferred_creation" None false "bool" false 2 false false false
  let pending_items = f "pending_items" "pending_items" None false "VecDeque<RolloutItem>" false 3 false false false
  let realtime_sync_pending = f "realtime_sync_pending" "realtime_sync_pending" None false "bool" false 4 false false false
  let directories_to_sync = f "directories_to_sync" "directories_to_sync" None false "Vec<PathBuf>" false 5 false false false
  let last_logged_error = f "last_logged_error" "last_logged_error" None false "Option<String>" false 13 false false false
end

module Rollout_rollout_reference_index_indexed_rollout = struct
  let f = field_of "IndexedRollout" None
  let attached_to_thread_id = f "attached_to_thread_id" "attached_to_thread_id" None false "Option<ThreadId>" false 3 false false false
end

module State_log_db_log_sink_queue_config = struct
  let f = field_of "LogSinkQueueConfig" None
  let flush_interval = f "flush_interval" "flush_interval" None false "Duration" true 2 false false false
end

module State_log_db_log_db_layer = struct
  let f = field_of "LogDbLayer" None
  let has_write_failure = f "has_write_failure" "has_write_failure" None false "Arc<AtomicBool>" false 1 false false false
end

module State_log_db_span_log_context = struct
  let f = field_of "SpanLogContext" None
  let formatted_fields = f "formatted_fields" "formatted_fields" None false "String" false 1 false false false
end

module State_model_memories_stage1_output = struct
  let f = field_of "Stage1Output" None
  let rollout_slug = f "rollout_slug" "rollout_slug" None false "Option<String>" true 5 false false false
end

module State_model_rollout_migration_state_rollout_migration_skipped_rollout = struct
  let f = field_of "RolloutMigrationSkippedRollout" None
  let rollout_size_bytes = f "rollout_size_bytes" "rollout_size_bytes" None false "i64" true 1 false false false
  let rollout_modified_at_ns = f "rollout_modified_at_ns" "rollout_modified_at_ns" None false "i64" true 2 false false false
  let skip_reason = f "skip_reason" "skip_reason" None false "String" true 3 false false false
end

module State_model_thread_metadata_threads_page = struct
  let f = field_of "ThreadsPage" None
  let parent_thread_ids = f "parent_thread_ids" "parent_thread_ids" None false "HashMap<ThreadId, ThreadId>" true 1 false false false
end

module State_model_thread_metadata_thread_metadata = struct
  let f = field_of "ThreadMetadata" None
  let section_entered_at = f "section_entered_at" "section_entered_at" None false "Option<DateTime<Utc>>" true 30 false false false
end

module State_nfs_migration_nfs_db_migration = struct
  let f = field_of "NfsDbMigration" None
  let _lock = f "_lock" "_lock" None false "File" false 0 false false false
end

module State_runtime_external_agent_config_imports_external_agent_config_import_failure_record = struct
  let f = field_of "ExternalAgentConfigImportFailureRecord" None
  let error_type = f "error_type" "error_type" None false "Option<String>" true 1 false false false
  let sub_error_type = f "sub_error_type" "sub_error_type" None false "Option<String>" true 2 false false true
end

module State_runtime_queued_items_sqlite_queue_store = struct
  let f = field_of "SqliteQueueStore" None
  let change_version_connection = f "change_version_connection" "change_version_connection" None false "Arc<Mutex<Option<SqliteConnection>>>" false 1 false false false
end

module State_runtime_reclamation_reclamation_state = struct
  let f = field_of "ReclamationState" None
  let stalled_passes = f "stalled_passes" "stalled_passes" None false "u32" false 1 false false false
end

module State_runtime_state_runtime = struct
  let f = field_of "StateRuntime" None
  let thread_goals = f "thread_goals" "thread_goals" None false "GoalStore" false 5 false false false
  let memories = f "memories" "memories" None false "MemoryStore" false 6 false false false
  let memories_v2 = f "memories_v2" "memories_v2" None false "Arc<tokio::sync::OnceCell<MemoryStore>>" false 7 false false false
  let thread_updated_at_millis = f "thread_updated_at_millis" "thread_updated_at_millis" None false "Arc<AtomicI64>" false 9 false false false
  let thread_recency_at_millis = f "thread_recency_at_millis" "thread_recency_at_millis" None false "Arc<AtomicI64>" false 10 false false false
  let reclamation = f "reclamation" "reclamation" None false "Arc<reclamation::SqliteReclamationWorker>" false 11 false false false
end

module State_sqlite_private_private_db_path = struct
  let f = field_of "PrivateDbPath" None
  let _directory = f "_directory" "_directory" None false "std::os::windows::io::OwnedHandle" false 1 false false false
end

module State_sqlite_sqlite_config = struct
  let f = field_of "SqliteConfig" None
  let logs_is_nfs = f "logs_is_nfs" "logs_is_nfs" None false "Arc<OnceCell<bool>>" false 3 false false false
end

module Prompts_multi_agent_instructions_multi_agent_role_instructions_composed = struct
  let f = field_of "MultiAgentRoleInstructions" (Some "Composed")
  let omit_update_plan_instructions = f "omit_update_plan_instructions" "omit_update_plan_instructions" None false "bool" false 2 false false false
  let wait_agent_enabled = f "wait_agent_enabled" "wait_agent_enabled" None false "bool" false 6 false false false
  let expose_model_overrides = f "expose_model_overrides" "expose_model_overrides" None false "bool" false 7 false false false
end

let all_descriptors =
  [
    Protocol_config_types_shell_environment_policy.inherit_;
    Protocol_config_types_shell_environment_policy.ignore_default_excludes;
    Protocol_config_types_shell_environment_policy.exclude;
    Protocol_config_types_shell_environment_policy.include_only;
    Protocol_config_types_shell_environment_policy.use_profile;
    Protocol_config_types_web_search_tool_config.context_size;
    Protocol_dynamic_tools_legacy_dynamic_tool_spec.expose_to_context;
    Protocol_environment_turn_environment_selections.legacy_fallback_cwd;
    Protocol_environment_turn_environment_requests.legacy_fallback_cwd;
    Protocol_environment_turn_environment_requests.environment_requests;
    Protocol_environment_environment_plugins_config.invalid_plugin_ids;
    Protocol_environment_environment_config.environment_hooks;
    Protocol_environment_environment_config.allow_login_shell;
    Protocol_environment_environment_config.windows_sandbox_type;
    Protocol_environment_environment_config.use_legacy_landlock;
    Protocol_environment_environment_config.exec_policy;
    Protocol_environment_environment_config.mcp_policy;
    Protocol_error_codex_err.agent_context;
    Protocol_error_response_incomplete_error.partial_output;
    Protocol_error_cyber_policy_context.resolved_program;
    Protocol_error_unexpected_response_error.cf_ray;
    Protocol_error_unexpected_response_error.identity_authorization_error;
    Protocol_error_usage_limit_reached_error.limit_window_minutes;
    Protocol_error_usage_limit_reached_error.promo_message;
    Protocol_error_env_var_error.var;
    Protocol_exec_output_stream_output.truncated_after_lines;
    Protocol_hooks_hook_handler_config_command.async;
    Protocol_items_display_stored_moderation.prompt_wellbeing_results;
    Protocol_items_agent_message_moderation.prompt_wellbeing_results;
    Protocol_items_reasoning_item.raw_content;
    Protocol_items_model_invocation_context.model_slug;
    Protocol_items_command_execution_item.executor_environment_id;
    Protocol_items_mcp_app_ui.preferred_model_display_mode;
    Protocol_mcp_mcp_resource_origin_checkpoint.origins;
    Protocol_mcp_mcp_resource_origin.ambiguous_account;
    Protocol_mcp_mcp_server_info.website_url;
    Protocol_mcp_resource_content_blob.blob;
    Protocol_models_item_metadata_stored_metadata.harness_injected;
    Protocol_models_item_metadata_stored_metadata.source_tool_namespace;
    Protocol_models_mcp_content_mcp_content_resource_link._link;
    Protocol_models_mcp_content_mcp_content_resource._resource;
    Protocol_models_internal_chat_message_metadata_passthrough.content_item_kinds;
    Protocol_models_internal_chat_message_metadata_passthrough.executed_tool_calls;
    Protocol_models_internal_chat_message_metadata_passthrough.tool_calls_complete;
    Protocol_openai_models_guardian_guardian_model_policy.other_tools;
    Protocol_openai_models_guardian_guardian_model_policy.unscored_action;
    Protocol_openai_models_guardian_guardian_model_policy.initial_cua_call;
    Protocol_openai_models_guardian_guardian_model_policy.sandboxed_exec_commands;
    Protocol_permissions_deny_read_validator_deny_read_validator.required_entries;
    Protocol_permissions_enforcement_resolved_file_system_permissions.unreadable_globs;
    Protocol_permissions_local_aliases_local_policy_context.temporary_directories;
    Protocol_permissions_path_access_path_access_matcher.full_disk_write_access;
    Protocol_permissions_file_system_sandbox_policy_context.temporary_directories;
    Protocol_permissions_resolved_file_system_entry.ambient_temp_root;
    Protocol_permissions_read_deny_matcher.native_cwd;
    Protocol_permissions_read_deny_matcher.temporary_directories;
    Protocol_protocol_conversation_start_params.client_managed_handoffs;
    Protocol_protocol_conversation_start_params.delegation_ack_filler;
    Protocol_protocol_conversation_start_params.flush_transcript_tail_on_session_end;
    Protocol_protocol_conversation_start_params.codex_responses_as_items;
    Protocol_protocol_conversation_start_params.codex_response_item_prefix;
    Protocol_protocol_conversation_start_params.backend_reasoning_status;
    Protocol_protocol_conversation_start_params.codex_response_handoff_channel_prefixes;
    Protocol_protocol_conversation_start_params.output_modality;
    Protocol_protocol_conversation_start_params.include_startup_context;
    Protocol_protocol_conversation_start_params.voice_session_id;
    Protocol_protocol_realtime_attachment_options.cancel;
    Protocol_protocol_realtime_attachment_options.start_before;
    Protocol_protocol_realtime_attachment_options.existing_call_auth;
    Protocol_protocol_realtime_attachment_options.attest_realtime_origin;
    Protocol_protocol_realtime_sideband_transport.outgoing;
    Protocol_protocol_realtime_voices_list.default_v1;
    Protocol_protocol_realtime_voices_list.default_v2;
    Protocol_protocol_realtime_audio_frame.sample_rate;
    Protocol_protocol_realtime_audio_frame.num_channels;
    Protocol_protocol_realtime_audio_frame.samples_per_channel;
    Protocol_protocol_hook_run_summary.event_name;
    Protocol_protocol_hook_run_summary.handler_type;
    Protocol_protocol_hook_run_summary.execution_mode;
    Protocol_protocol_hook_run_summary.display_order;
    Protocol_protocol_guardian_response_attribution.incomplete_error;
    Protocol_protocol_engine_timing.num_engine_calls;
    Protocol_protocol_engine_timing.engine_service_ttft_ms;
    Protocol_protocol_engine_timing.engine_service_sampling_ms;
    Protocol_protocol_misalignment_error_details.error_type;
    Protocol_protocol_misalignment_error_details.detailed_explanation;
    Protocol_protocol_misalignment_error_details.steer;
    Protocol_protocol_targeted_answer_moderation.prompt_wellbeing_results;
    Protocol_protocol_thread_settings_snapshot.spawn_environment_ids;
    Protocol_protocol_thread_settings_snapshot.requested_approvals_reviewer;
    Protocol_protocol_token_usage.codex_rollout_budget_units;
    Protocol_protocol_review_output_event.overall_correctness;
    Protocol_protocol_review_output_event.overall_explanation;
    Protocol_protocol_review_output_event.overall_confidence_score;
    Protocol_protocol_review_finding.confidence_score;
    Protocol_protocol_review_finding.code_location;
    Protocol_protocol_review_code_location.line_range;
    Protocol_protocol_skill_metadata.short_description;
    Protocol_protocol_skill_metadata.dependencies;
    Protocol_protocol_skill_interface.short_description;
    Protocol_protocol_skill_interface.icon_small;
    Protocol_protocol_skill_interface.icon_large;
    Protocol_protocol_skill_interface.brand_color;
    Protocol_protocol_skill_interface.default_prompt;
    Protocol_protocol_chunk.orig_index;
    Protocol_protocol_chunk.deleted_lines;
    Protocol_protocol_chunk.inserted_lines;
    Protocol_realtime_realtime_item.observed_at_ms;
    Protocol_request_permissions_request_permissions_response.strict_auto_review;
    Protocol_request_user_input_request_user_input_question.is_other;
    Protocol_request_user_input_request_user_input_question.is_secret;
    Protocol_request_user_input_request_user_input_answer.answers;
    Protocol_request_user_input_request_user_input_response.answers;
    Protocol_response_usage_response_usage_metadata.amount;
    Protocol_security_risk_security_risk_score.sampled_at;
    Protocol_turn_input_turn_input_request.user_input_extension_data;
    Protocol_turn_input_turn_input_request.additional_context;
    Protocol_turn_input_turn_input_request.responsesapi_client_metadata;
    Protocol_turn_input_cyber_fallback_progress.recovery_id;
    Protocol_turn_input_cyber_fallback_progress.to_program;
    Protocol_turn_input_turn_start_options.inferred_workspace_kind;
    Protocol_turn_input_turn_start_options.final_output_json_schema;
    Protocol_turn_input_turn_start_options.cyber_fallback;
    Protocol_turn_input_turn_start_options.inherited_client_metadata;
    History_compaction_resume_metadata_compaction_resume_metadata.observation_clock_floor_ms;
    History_compaction_resume_metadata_compaction_resume_metadata.last_started_turn_id;
    History_compaction_resume_metadata_spawn_environment_grant.environment_ids;
    History_guardian_history_guardian_retained_omissions.user_instructions;
    History_guardian_history_guardian_retained_omissions.assistant_context;
    History_guardian_history_entry.guardian_metadata;
    History_initial_context_ids_initial_context_ids.initial_window_id;
    History_lib_codex_harness_metadata.realtime_handoff;
    History_lib_codex_harness_metadata.realtime_session_input;
    History_lib_codex_harness_metadata.realtime_session_end_input;
    History_lib_codex_harness_metadata.history_sequence;
    History_lib_codex_harness_metadata.sampled_through_sequence;
    History_lib_codex_harness_metadata.image_replay_sources;
    History_lib_codex_harness_metadata.prepared_file_image_dimensions;
    History_lib_codex_harness_metadata.file_audio_transcripts;
    History_lib_codex_harness_metadata.inline_audio_transcripts;
    History_lib_codex_harness_metadata.omitted_tool_audio_transcripts;
    History_lib_codex_harness_metadata.guardian_sources;
    History_lib_codex_harness_metadata.guardian_review_ids;
    History_lib_codex_harness_metadata.guardian_source_order_guidance;
    History_lib_codex_harness_metadata.additional_context_tool_output;
    History_lib_codex_harness_metadata.client_authored;
    History_lib_codex_harness_metadata.retain_across_windows;
    History_lib_codex_harness_metadata.retain_in_children;
    History_lib_codex_harness_metadata.history_truncation_token_limit;
    History_lib_codex_harness_metadata.producer_bounded_tool_audio;
    History_lib_codex_harness_metadata.tool_audio_budget_applied;
    History_lib_codex_harness_metadata.delivered_assistant_message;
    History_lib_codex_harness_metadata.delivered_assistant_message_incomplete;
    History_lib_codex_harness_metadata.harness_authored_configuration;
    History_lib_codex_harness_metadata.compaction_without_file_error_sources;
    History_lib_codex_harness_metadata.compaction_model_hash;
    History_lib_codex_harness_metadata.compaction_output;
    History_lib_codex_harness_metadata.inherited_user_message;
    History_lib_realtime_handoff_metadata.observed_at_ms;
    History_lib_realtime_session_input_metadata.observed_at_ms;
    History_lib_image_replay_source.prepared_url_digest;
    History_lib_image_replay_source.original_data_url;
    History_lib_rollout_event_metadata.persist_full_mcp_arguments;
    History_lib_resumed_history.history_revision;
    History_reconciled_retained_context_reconciled_retained_context.latest_user_turn_id;
    History_reconciled_retained_context_reconciled_retained_context.missing_user_messages;
    History_retained_context_retained_context.verified_answers;
    History_retained_context_retained_context.verified_answers_incomplete;
    History_retained_context_retained_context.user_messages;
    History_retained_context_retained_context.user_messages_incomplete;
    History_retained_context_retained_context.assistant_messages;
    History_retained_context_retained_context.assistant_messages_incomplete;
    History_retained_context_retained_context.sender_deliveries;
    History_rollout_payload_rollout_event_map.error_field;
    Rollout_compression_blocking_reader_measured_lines.queue_duration;
    Rollout_compression_read_diagnostics_failure_details.first_frame_content_bytes;
    Rollout_compression_read_diagnostics_failure_details.file_changed;
    Rollout_compression_read_diagnostics_source.opened_metadata;
    Rollout_compression_read_metrics_read_metrics.reached_eof;
    Rollout_compression_read_metrics_read_metrics.read_any_line;
    Rollout_compression_read_metrics_read_failure.read_progress;
    Rollout_compression_compression_pass._maintenance;
    Rollout_compression_compression_pass.writer_locks;
    Rollout_compression_file_state.change_time;
    Rollout_images_rollout_image.representation;
    Rollout_list_threads_page.num_scanned_files;
    Rollout_list_thread_item.attached_to_thread_id;
    Rollout_list_head_tail_summary.saw_session_meta;
    Rollout_list_head_tail_summary.has_fork_history;
    Rollout_list_head_tail_summary.attached_to_thread_id;
    Rollout_list_files_by_created_at_visitor.more_matches_available;
    Rollout_list_provider_matcher.matches_default_provider;
    Rollout_model_context_call._arguments;
    Rollout_model_context_call._result;
    Rollout_persistence_metrics_rollout_persistence_telemetry.turn_state;
    Rollout_recorder_rollout_recorder.tx;
    Rollout_recorder_rollout_recorder.writer_task;
    Rollout_recorder_rollout_recorder_params_create.initial_window_id;
    Rollout_recorder_rollout_writer_task._writer_lock;
    Rollout_recorder_rollout_writer_task.creation_meta_flushed;
    Rollout_recorder_rollout_writer_state.writer_task;
    Rollout_recorder_rollout_writer_state.deferred_creation;
    Rollout_recorder_rollout_writer_state.pending_items;
    Rollout_recorder_rollout_writer_state.realtime_sync_pending;
    Rollout_recorder_rollout_writer_state.directories_to_sync;
    Rollout_recorder_rollout_writer_state.last_logged_error;
    Rollout_rollout_reference_index_indexed_rollout.attached_to_thread_id;
    State_log_db_log_sink_queue_config.flush_interval;
    State_log_db_log_db_layer.has_write_failure;
    State_log_db_span_log_context.formatted_fields;
    State_model_memories_stage1_output.rollout_slug;
    State_model_rollout_migration_state_rollout_migration_skipped_rollout.rollout_size_bytes;
    State_model_rollout_migration_state_rollout_migration_skipped_rollout.rollout_modified_at_ns;
    State_model_rollout_migration_state_rollout_migration_skipped_rollout.skip_reason;
    State_model_thread_metadata_threads_page.parent_thread_ids;
    State_model_thread_metadata_thread_metadata.section_entered_at;
    State_nfs_migration_nfs_db_migration._lock;
    State_runtime_external_agent_config_imports_external_agent_config_import_failure_record.error_type;
    State_runtime_external_agent_config_imports_external_agent_config_import_failure_record.sub_error_type;
    State_runtime_queued_items_sqlite_queue_store.change_version_connection;
    State_runtime_reclamation_reclamation_state.stalled_passes;
    State_runtime_state_runtime.thread_goals;
    State_runtime_state_runtime.memories;
    State_runtime_state_runtime.memories_v2;
    State_runtime_state_runtime.thread_updated_at_millis;
    State_runtime_state_runtime.thread_recency_at_millis;
    State_runtime_state_runtime.reclamation;
    State_sqlite_private_private_db_path._directory;
    State_sqlite_sqlite_config.logs_is_nfs;
    Prompts_multi_agent_instructions_multi_agent_role_instructions_composed.omit_update_plan_instructions;
    Prompts_multi_agent_instructions_multi_agent_role_instructions_composed.wait_agent_enabled;
    Prompts_multi_agent_instructions_multi_agent_role_instructions_composed.expose_model_overrides;
  ]

let descriptor_wire_consistent (d : field_descriptor) =
  d.field_explicit_rename
  || match d.field_rename_rule with
     | None -> d.field_wire_name = d.field_name
     | Some rule -> serde_field_rename rule d.field_name = d.field_wire_name

let checks =
  let module Cfg = Codex_config_types in
  let module P = Codex_protocol_types in
  let module E = Codex_event_payloads in
  let module J = Codex_json in
  [
    ( "core descriptor count and wire-engine consistency",
      List.length all_descriptors = 232
      && List.for_all descriptor_wire_consistent all_descriptors );
    ( "serde field rename engine arms",
      serde_field_rename "camelCase" "include_token" = "includeToken"
      && serde_field_rename "camelCase" "v2_ready" = "v2Ready"
      && serde_field_rename "camelCase" "oauth_token" = "oauthToken"
      && serde_field_rename "snake_case" "strict_auto_review"
         = "strict_auto_review"
      && serde_field_rename "kebab-case" "foo_bar" = "foo-bar"
      && serde_field_rename "lowercase" "Foo" = "foo"
      && serde_field_rename "PascalCase" "foo_bar" = "FooBar"
      && serde_field_rename "SCREAMING_SNAKE_CASE" "foo_bar" = "FOO_BAR" );
    ( "web search tool config wire codec nulls and roundtrip",
      let cfg =
        { Cfg.wstc_context_size = Some Cfg.Web_search_context_high;
          wstc_allowed_domains = Some [ "openai.com" ];
          wstc_location =
            Some
              { Cfg.wsl_country = Some "US"; wsl_region = None;
                wsl_city = Some "SF"; wsl_timezone = None } }
      in
      let json = Cfg.web_search_tool_config_to_json cfg in
      J.opt_string json "context_size" = Some "high"
      && Cfg.web_search_tool_config_of_json json = Ok cfg
      && Cfg.web_search_tool_config_of_json
           (Cfg.web_search_tool_config_to_json
              Cfg.web_search_tool_config_default)
         = Ok Cfg.web_search_tool_config_default
      && J.find "context_size"
           (Cfg.web_search_tool_config_to_json
              Cfg.web_search_tool_config_default)
         = Some J.Null );
    ( "chunk wire codec roundtrip",
      let chunk =
        { P.chunk_orig_index = 3; chunk_deleted_lines = [ "old" ];
          chunk_inserted_lines = [ "new"; "newer" ] }
      in
      let json = P.chunk_to_json chunk in
      J.opt_int64 json "orig_index" = Some 3L
      && P.chunk_of_json json = Ok chunk );
    ( "request permissions response wire codec defaults",
      let resp =
        { E.rpr_permissions =
            { E.rpp_network = None; rpp_file_system = None };
          rpr_scope = E.Grant_session; rpr_strict_auto_review = true }
      in
      let json = E.request_permissions_response_to_json resp in
      J.opt_string json "scope" = Some "session"
      && J.opt_bool json "strict_auto_review" = Some true
      && E.request_permissions_response_of_json json = Ok resp
      && (match
            E.request_permissions_response_of_json
              (J.obj [ ("permissions", J.some (J.obj [])) ])
          with
          | Ok r ->
              r.E.rpr_scope = E.Grant_turn
              && not r.E.rpr_strict_auto_review
          | Error _ -> false)
      && J.find "strict_auto_review"
           (E.request_permissions_response_to_json
              { resp with E.rpr_strict_auto_review = false })
         = None );
    ( "token usage budget units decode-only extraction",
      let json =
        J.obj
          [ ("input_tokens", J.some (J.int64 10L));
            ("codex_rollout_budget_units", J.some (J.float 2.5)) ]
      in
      (match P.token_usage_codex_rollout_budget_units_of_json json with
       | Some (J.Number n) -> n = "2.5"
       | _ -> false)
      && P.token_usage_codex_rollout_budget_units_of_json (J.obj [])
         = None
      && J.find "codex_rollout_budget_units"
           (P.token_usage_to_json P.token_usage_default)
         = None );
  ]

let check_count = List.length checks
