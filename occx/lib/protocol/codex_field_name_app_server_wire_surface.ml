(* Completeness round 31 (2026-12-25), protocol line: field-name
   layer, app-server wire params/response field homes (375 absent occurrences).
   Method, census totals and wire audit are in
   codex_field_name_surface.ml.  ococ overlap registered only. *)

module S = Codex_field_name_surface


let field_of owner variant name wire rule explicit typ is_pub ordinal skip
    flatten has_default : S.field_descriptor =
  { S.field_owner = owner; field_variant = variant;
    field_name = name; field_wire_name = wire;
    field_rename_rule = rule; field_explicit_rename = explicit;
    field_type = typ; field_is_pub = is_pub;
    field_ordinal = ordinal; field_skip = skip;
    field_flatten = flatten; field_has_default = has_default }

module App_server_protocol_export_generated_schema = struct
  let f = field_of "GeneratedSchema" None
  let in_v1_dir = f "in_v1_dir" "in_v1_dir" None false "bool" false 3 false false false
end

module App_server_protocol_export_generate_ts_options = struct
  let f = field_of "GenerateTsOptions" None
  let run_prettier = f "run_prettier" "run_prettier" None false "bool" true 2 false false false
end

module App_server_protocol_export_scan_state = struct
  let f = field_of "ScanState" None
  let string_delim = f "string_delim" "string_delim" None false "Option<char>" false 1 false false false
  let block_comment = f "block_comment" "block_comment" None false "bool" false 3 false false false
  let line_comment = f "line_comment" "line_comment" None false "bool" false 4 false false false
  let previous_char = f "previous_char" "previous_char" None false "Option<char>" false 5 false false false
end

module App_server_protocol_export_depth = struct
  let f = field_of "Depth" None
  let brace = f "brace" "brace" None false "i32" false 0 false false false
  let angle = f "angle" "angle" None false "i32" false 3 false false false
end

module App_server_protocol_precomputed_exports_generate_ts_options = struct
  let f = field_of "GenerateTsOptions" None
  let run_prettier = f "run_prettier" "run_prettier" None false "bool" true 2 false false false
end

module App_server_protocol_precomputed_exports_precomputed_exports = struct
  let f = field_of "PrecomputedExports" None
  let internal_json_schema = f "internal_json_schema" "internal_json_schema" None false "BTreeMap<String, String>" true 2 false false false
end

module App_server_protocol_protocol_common_client_request_serialization_scope_process = struct
  let f = field_of "ClientRequestSerializationScope" (Some "Process")
  let process_handle = f "process_handle" "process_handle" None false "String" false 0 false false false
end

module App_server_protocol_protocol_live_thread_projection_live_turn = struct
  let f = field_of "LiveTurn" None
  let evictable_agent_message_id = f "evictable_agent_message_id" "evictable_agent_message_id" None false "Option<String>" false 4 false false false
end

module App_server_protocol_protocol_thread_history_thread_history_change_accumulator = struct
  let f = field_of "ThreadHistoryChangeAccumulator" None
  let changed_item_indexes = f "changed_item_indexes" "changed_item_indexes" None false "HashMap<(String, String), usize>" false 1 false false false
  let changed_turn_indexes = f "changed_turn_indexes" "changed_turn_indexes" None false "HashMap<String, usize>" false 3 false false false
  let removed_turn_indexes = f "removed_turn_indexes" "removed_turn_indexes" None false "HashMap<String, usize>" false 5 false false false
end

module App_server_protocol_protocol_v1_initialize_params = struct
  let f = field_of "InitializeParams" None
  let capabilities = f "capabilities" "capabilities" (Some "camelCase") false "Option<InitializeCapabilities>" true 1 false false false
end

module App_server_protocol_protocol_v1_initialize_capabilities = struct
  let f = field_of "InitializeCapabilities" None
  let required_human_approval = f "required_human_approval" "requiredHumanApproval" (Some "camelCase") false "bool" true 0 false false true
  let explicit_gateway_oauth = f "explicit_gateway_oauth" "explicitGatewayOauth" (Some "camelCase") false "bool" true 1 false false true
  let request_attestation = f "request_attestation" "requestAttestation" (Some "camelCase") false "bool" true 3 false false true
  let mcp_server_openai_form_elicitation = f "mcp_server_openai_form_elicitation" "mcpServerOpenaiFormElicitation" (Some "camelCase") false "bool" true 4 false false true
  let opt_out_notification_methods = f "opt_out_notification_methods" "optOutNotificationMethods" (Some "camelCase") false "Option<Vec<String>>" true 5 false false false
end

module App_server_protocol_protocol_v1_initialize_response = struct
  let f = field_of "InitializeResponse" None
  let user_agent = f "user_agent" "userAgent" (Some "camelCase") false "String" true 0 false false false
  let platform_family = f "platform_family" "platformFamily" (Some "camelCase") false "String" true 2 false false false
  let platform_os = f "platform_os" "platformOs" (Some "camelCase") false "String" true 3 false false false
end

module App_server_protocol_protocol_v1_get_auth_status_params = struct
  let f = field_of "GetAuthStatusParams" None
  let include_token = f "include_token" "includeToken" (Some "camelCase") false "Option<bool>" true 0 false false false
  let refresh_token = f "refresh_token" "refreshToken" (Some "camelCase") false "Option<bool>" true 1 false false false
end

module App_server_protocol_protocol_v2_account_account_chatgpt = struct
  let f = field_of "Account" (Some "Chatgpt")
  let workspace_name = f "workspace_name" "workspaceName" (Some "camelCase") false "Option<String>" false 2 false false false
end

module App_server_protocol_protocol_v2_account_login_account_params_chatgpt = struct
  let f = field_of "LoginAccountParams" (Some "Chatgpt")
  let codex_streamlined_login = f "codex_streamlined_login" "codexStreamlinedLogin" (Some "camelCase") false "bool" false 0 false false true
  let use_hosted_login_success_page = f "use_hosted_login_success_page" "useHostedLoginSuccessPage" (Some "camelCase") false "bool" false 1 false false true
  let app_brand = f "app_brand" "appBrand" (Some "camelCase") false "Option<LoginAppBrand>" false 2 false false true
end

module App_server_protocol_protocol_v2_account_login_account_params_chatgpt_auth_tokens = struct
  let f = field_of "LoginAccountParams" (Some "ChatgptAuthTokens")
  let access_token = f "access_token" "accessToken" (Some "camelCase") false "String" false 0 false false false
  let chatgpt_account_id = f "chatgpt_account_id" "chatgptAccountId" (Some "camelCase") false "String" false 1 false false false
  let chatgpt_plan_type = f "chatgpt_plan_type" "chatgptPlanType" (Some "camelCase") false "Option<String>" false 2 false false false
end

module App_server_protocol_protocol_v2_account_login_account_params_amazon_bedrock_access_keys = struct
  let f = field_of "LoginAccountParams" (Some "AmazonBedrockAccessKeys")
  let access_key_id = f "access_key_id" "accessKeyId" (Some "camelCase") false "String" false 0 false false false
  let secret_access_key = f "secret_access_key" "secretAccessKey" (Some "camelCase") false "String" false 1 false false false
  let session_token = f "session_token" "sessionToken" (Some "camelCase") false "Option<String>" false 2 false false false
end

module App_server_protocol_protocol_v2_account_login_account_response_chatgpt = struct
  let f = field_of "LoginAccountResponse" (Some "Chatgpt")
  let login_id = f "login_id" "loginId" (Some "camelCase") false "String" false 0 false false false
  let auth_url = f "auth_url" "authUrl" (Some "camelCase") false "String" false 1 false false false
end

module App_server_protocol_protocol_v2_account_login_account_response_chatgpt_device_code = struct
  let f = field_of "LoginAccountResponse" (Some "ChatgptDeviceCode")
  let login_id = f "login_id" "loginId" (Some "camelCase") false "String" false 0 false false false
  let verification_url = f "verification_url" "verificationUrl" (Some "camelCase") false "String" false 1 false false false
  let user_code = f "user_code" "userCode" (Some "camelCase") false "String" false 2 false false false
end

module App_server_protocol_protocol_v2_account_cancel_login_account_params = struct
  let f = field_of "CancelLoginAccountParams" None
  let login_id = f "login_id" "loginId" (Some "camelCase") false "String" true 0 false false false
end

module App_server_protocol_protocol_v2_account_account_sessions_add_params = struct
  let f = field_of "AccountSessionsAddParams" None
  let switch_to_added_account = f "switch_to_added_account" "switchToAddedAccount" (Some "camelCase") false "bool" true 0 false false true
end

module App_server_protocol_protocol_v2_account_account_sessions_add_response = struct
  let f = field_of "AccountSessionsAddResponse" None
  let login_id = f "login_id" "loginId" (Some "camelCase") false "String" true 0 false false false
  let auth_url = f "auth_url" "authUrl" (Some "camelCase") false "String" true 1 false false false
end

module App_server_protocol_protocol_v2_account_account_sessions_list_params = struct
  let f = field_of "AccountSessionsListParams" None
  let refresh_workspace_metadata = f "refresh_workspace_metadata" "refreshWorkspaceMetadata" (Some "camelCase") false "bool" true 0 false false true
end

module App_server_protocol_protocol_v2_account_account_sessions_switch_params = struct
  let f = field_of "AccountSessionsSwitchParams" None
  let allow_browser_login = f "allow_browser_login" "allowBrowserLogin" (Some "camelCase") false "bool" true 2 false false true
end

module App_server_protocol_protocol_v2_account_account_sessions_switch_response_browser_login = struct
  let f = field_of "AccountSessionsSwitchResponse" (Some "BrowserLogin")
  let login_id = f "login_id" "loginId" (Some "camelCase") false "String" false 0 false false false
  let auth_url = f "auth_url" "authUrl" (Some "camelCase") false "String" false 1 false false false
end

module App_server_protocol_protocol_v2_account_account_sessions_response = struct
  let f = field_of "AccountSessionsResponse" None
  let supports_chatgpt_account_switching = f "supports_chatgpt_account_switching" "supportsChatgptAccountSwitching" (Some "camelCase") false "bool" true 0 false false true
  let active_session_id = f "active_session_id" "activeSessionId" (Some "camelCase") false "Option<String>" true 1 false false false
end

module App_server_protocol_protocol_v2_account_account_session = struct
  let f = field_of "AccountSession" None
  let last_used_at = f "last_used_at" "lastUsedAt" (Some "camelCase") false "i64" true 5 false false false
  let is_active = f "is_active" "isActive" (Some "camelCase") false "bool" true 6 false false false
  let selected_workspace_account_id = f "selected_workspace_account_id" "selectedWorkspaceAccountId" (Some "camelCase") false "Option<String>" true 7 false false false
  let workspaces = f "workspaces" "workspaces" (Some "camelCase") false "Vec<AccountSessionWorkspace>" true 8 false false false
end

module App_server_protocol_protocol_v2_account_account_session_workspace = struct
  let f = field_of "AccountSessionWorkspace" None
  let is_deactivated = f "is_deactivated" "isDeactivated" (Some "camelCase") false "bool" true 4 false false true
  let is_fedramp_compliant_workspace = f "is_fedramp_compliant_workspace" "isFedrampCompliantWorkspace" (Some "camelCase") false "bool" true 5 false false true
  let can_access_with_session = f "can_access_with_session" "canAccessWithSession" (Some "camelCase") false "Option<bool>" true 6 false false false
end

module App_server_protocol_protocol_v2_account_chatgpt_auth_tokens_refresh_params = struct
  let f = field_of "ChatgptAuthTokensRefreshParams" None
  let previous_account_id = f "previous_account_id" "previousAccountId" (Some "camelCase") false "Option<String>" true 1 false false false
end

module App_server_protocol_protocol_v2_account_chatgpt_auth_tokens_refresh_response = struct
  let f = field_of "ChatgptAuthTokensRefreshResponse" None
  let access_token = f "access_token" "accessToken" (Some "camelCase") false "String" true 0 false false false
  let chatgpt_account_id = f "chatgpt_account_id" "chatgptAccountId" (Some "camelCase") false "String" true 1 false false false
  let chatgpt_plan_type = f "chatgpt_plan_type" "chatgptPlanType" (Some "camelCase") false "Option<String>" true 2 false false false
end

module App_server_protocol_protocol_v2_account_get_account_rate_limits_params = struct
  let f = field_of "GetAccountRateLimitsParams" None
  let supports_luna_reserve = f "supports_luna_reserve" "supportsLunaReserve" (Some "camelCase") false "bool" true 1 false false true
  let exclude_reset_credit_details = f "exclude_reset_credit_details" "excludeResetCreditDetails" (Some "camelCase") false "bool" true 2 false false true
end

module App_server_protocol_protocol_v2_account_get_account_rate_limits_response = struct
  let f = field_of "GetAccountRateLimitsResponse" None
  let ordinary_usage_allowed = f "ordinary_usage_allowed" "ordinaryUsageAllowed" (Some "camelCase") false "Option<bool>" true 0 false false false
  let rate_limits_by_limit_id = f "rate_limits_by_limit_id" "rateLimitsByLimitId" (Some "camelCase") false "Option<HashMap<String, RateLimitSnapshot>>" true 2 false false false
  let rate_limit_reset_credits = f "rate_limit_reset_credits" "rateLimitResetCredits" (Some "camelCase") false "Option<RateLimitResetCreditsSummary>" true 3 false false false
  let rate_limit_upsell = f "rate_limit_upsell" "rateLimitUpsell" (Some "camelCase") false "Option<serde_json::Value>" true 5 false false false
end

module App_server_protocol_protocol_v2_account_rate_limit_reset_credits_summary = struct
  let f = field_of "RateLimitResetCreditsSummary" None
  let available_count = f "available_count" "availableCount" (Some "camelCase") false "i64" true 0 false false false
end

module App_server_protocol_protocol_v2_account_rate_limit_reset_credit = struct
  let f = field_of "RateLimitResetCredit" None
  let reset_type = f "reset_type" "resetType" (Some "camelCase") false "RateLimitResetType" true 1 false false false
  let granted_at = f "granted_at" "grantedAt" (Some "camelCase") false "i64" true 3 false false false
  let expires_at = f "expires_at" "expiresAt" (Some "camelCase") false "Option<i64>" true 4 false false false
end

module App_server_protocol_protocol_v2_account_consume_account_rate_limit_reset_credit_params = struct
  let f = field_of "ConsumeAccountRateLimitResetCreditParams" None
  let credit_id = f "credit_id" "creditId" (Some "camelCase") false "Option<String>" true 1 false false false
end

module App_server_protocol_protocol_v2_account_get_account_token_usage_response = struct
  let f = field_of "GetAccountTokenUsageResponse" None
  let daily_usage_buckets = f "daily_usage_buckets" "dailyUsageBuckets" (Some "camelCase") false "Option<Vec<AccountTokenUsageDailyBucket>>" true 1 false false false
end

module App_server_protocol_protocol_v2_account_account_voice_settings_read_params = struct
  let f = field_of "AccountVoiceSettingsReadParams" None
  let spoken_language = f "spoken_language" "spokenLanguage" (Some "camelCase") false "Option<String>" true 0 false false false
end

module App_server_protocol_protocol_v2_account_account_voice_option = struct
  let f = field_of "AccountVoiceOption" None
  let accent = f "accent" "accent" (Some "camelCase") false "Option<String>" true 3 false false false
  let preview_url = f "preview_url" "previewUrl" (Some "camelCase") false "Option<String>" true 4 false false false
end

module App_server_protocol_protocol_v2_account_get_workspace_messages_response = struct
  let f = field_of "GetWorkspaceMessagesResponse" None
  let gateway = f "gateway" "gateway" (Some "camelCase") false "Option<GatewayOrganizationMessageState>" true 0 false false true
  let feature_enabled = f "feature_enabled" "featureEnabled" (Some "camelCase") false "bool" true 1 false false false
end

module App_server_protocol_protocol_v2_account_gateway_organization_message_state = struct
  let f = field_of "GatewayOrganizationMessageState" None
  let scope_id = f "scope_id" "scopeId" (Some "camelCase") false "String" true 0 false false false
  let dismissed_message_id = f "dismissed_message_id" "dismissedMessageId" (Some "camelCase") false "Option<String>" true 1 false false false
end

module App_server_protocol_protocol_v2_account_dismiss_organization_message_params = struct
  let f = field_of "DismissOrganizationMessageParams" None
  let scope_id = f "scope_id" "scopeId" (Some "camelCase") false "String" true 0 false false false
end

module App_server_protocol_protocol_v2_account_workspace_message = struct
  let f = field_of "WorkspaceMessage" None
  let message_body = f "message_body" "messageBody" (Some "camelCase") false "String" true 2 false false false
end

module App_server_protocol_protocol_v2_account_account_token_usage_summary = struct
  let f = field_of "AccountTokenUsageSummary" None
  let lifetime_tokens = f "lifetime_tokens" "lifetimeTokens" (Some "camelCase") false "Option<i64>" true 0 false false false
  let peak_daily_tokens = f "peak_daily_tokens" "peakDailyTokens" (Some "camelCase") false "Option<i64>" true 1 false false false
  let longest_running_turn_sec = f "longest_running_turn_sec" "longestRunningTurnSec" (Some "camelCase") false "Option<i64>" true 2 false false false
  let current_streak_days = f "current_streak_days" "currentStreakDays" (Some "camelCase") false "Option<i64>" true 3 false false false
  let longest_streak_days = f "longest_streak_days" "longestStreakDays" (Some "camelCase") false "Option<i64>" true 4 false false false
end

module App_server_protocol_protocol_v2_account_account_token_usage_daily_bucket = struct
  let f = field_of "AccountTokenUsageDailyBucket" None
  let start_date = f "start_date" "startDate" (Some "camelCase") false "String" true 0 false false false
end

module App_server_protocol_protocol_v2_account_send_add_credits_nudge_email_params = struct
  let f = field_of "SendAddCreditsNudgeEmailParams" None
  let credit_type = f "credit_type" "creditType" (Some "camelCase") false "AddCreditsNudgeCreditType" true 0 false false false
end

module App_server_protocol_protocol_v2_account_get_account_params = struct
  let f = field_of "GetAccountParams" None
  let refresh_token = f "refresh_token" "refreshToken" (Some "camelCase") false "bool" true 0 false false true
end

module App_server_protocol_protocol_v2_account_workspace_routing = struct
  let f = field_of "WorkspaceRouting" None
  let chatgpt_account_id = f "chatgpt_account_id" "chatgptAccountId" (Some "camelCase") false "String" true 0 false false false
  let backend_origin = f "backend_origin" "backendOrigin" (Some "camelCase") false "String" true 1 false false false
end

module App_server_protocol_protocol_v2_account_gateway_o_auth_changed_notification = struct
  let f = field_of "GatewayOAuthChangedNotification" None
  let login_id = f "login_id" "loginId" (Some "camelCase") false "Option<String>" true 0 false false false
  let auth_url = f "auth_url" "authUrl" (Some "camelCase") false "Option<String>" true 1 false false false
end

module App_server_protocol_protocol_v2_account_startup_gateway_o_auth_changed_notification = struct
  let f = field_of "StartupGatewayOAuthChangedNotification" None
  let auth_url = f "auth_url" "authUrl" (Some "camelCase") false "String" true 2 false false false
end

module App_server_protocol_protocol_v2_account_gateway_o_auth_login_params = struct
  let f = field_of "GatewayOAuthLoginParams" None
  let device_auth = f "device_auth" "deviceAuth" (Some "camelCase") false "bool" true 2 false false true
end

module App_server_protocol_protocol_v2_account_gateway_o_auth_read_response = struct
  let f = field_of "GatewayOAuthReadResponse" None
  let provider_name = f "provider_name" "providerName" (Some "camelCase") false "String" true 1 false false false
  let supports_device_auth = f "supports_device_auth" "supportsDeviceAuth" (Some "camelCase") false "bool" true 3 false false true
end

module App_server_protocol_protocol_v2_account_gateway_o_auth_prompt = struct
  let f = field_of "GatewayOAuthPrompt" None
  let login_id = f "login_id" "loginId" (Some "camelCase") false "String" true 0 false false false
  let verification_url = f "verification_url" "verificationUrl" (Some "camelCase") false "String" true 1 false false false
  let user_code = f "user_code" "userCode" (Some "camelCase") false "String" true 2 false false false
end

module App_server_protocol_protocol_v2_account_rate_limit_window = struct
  let f = field_of "RateLimitWindow" None
  let window_duration_mins = f "window_duration_mins" "windowDurationMins" (Some "camelCase") false "Option<i64>" true 1 false false false
end

module App_server_protocol_protocol_v2_account_account_login_completed_notification = struct
  let f = field_of "AccountLoginCompletedNotification" None
  let login_id = f "login_id" "loginId" (Some "camelCase") false "Option<String>" true 0 false false false
  let onboarding_entrypoint = f "onboarding_entrypoint" "onboardingEntrypoint" (Some "camelCase") false "Option<DesktopOnboardingEntrypoint>" true 3 false false false
end

module App_server_protocol_protocol_v2_account_get_account_security_setup_response = struct
  let f = field_of "GetAccountSecuritySetupResponse" None
  let notice = f "notice" "notice" (Some "camelCase") false "Option<AccountSecuritySetupNotice>" true 0 false false false
end

module App_server_protocol_protocol_v2_application_application_requirements = struct
  let f = field_of "ApplicationRequirements" None
  let storage = f "storage" "storage" (Some "camelCase") false "Option<ApplicationStorageRequirements>" true 1 false false false
end

module App_server_protocol_protocol_v2_application_application_storage_requirements = struct
  let f = field_of "ApplicationStorageRequirements" None
  let default_project_parent = f "default_project_parent" "defaultProjectParent" (Some "camelCase") false "Option<LegacyAppPathString>" true 0 false false false
  let projectless_workspace_root = f "projectless_workspace_root" "projectlessWorkspaceRoot" (Some "camelCase") false "Option<LegacyAppPathString>" true 1 false false false
end

module App_server_protocol_protocol_v2_bedrock_bedrock_discover_response = struct
  let f = field_of "BedrockDiscoverResponse" None
  let profiles = f "profiles" "profiles" (Some "camelCase") false "Vec<BedrockAwsProfile>" true 0 false false false
  let environment_credentials = f "environment_credentials" "environmentCredentials" (Some "camelCase") false "Vec<BedrockEnvironmentCredential>" true 1 false false false
end

module App_server_protocol_protocol_v2_bedrock_bedrock_environment_credential = struct
  let f = field_of "BedrockEnvironmentCredential" None
  let credential_type = f "credential_type" "type" (Some "camelCase") true "AwsCredentialType" true 0 false false false
end

module App_server_protocol_protocol_v2_bedrock_bedrock_check_gov_cloud_requirements_response = struct
  let f = field_of "BedrockCheckGovCloudRequirementsResponse" None
  let is_gov_cloud = f "is_gov_cloud" "isGovCloud" (Some "camelCase") false "bool" true 0 false false false
  let should_warn = f "should_warn" "shouldWarn" (Some "camelCase") false "bool" true 1 false false false
end

module App_server_protocol_protocol_v2_command_exec_command_exec_params = struct
  let f = field_of "CommandExecParams" None
  let tty = f "tty" "tty" (Some "camelCase") false "bool" true 2 false false true
  let stream_stdin = f "stream_stdin" "streamStdin" (Some "camelCase") false "bool" true 3 false false true
  let stream_stdout_stderr = f "stream_stdout_stderr" "streamStdoutStderr" (Some "camelCase") false "bool" true 4 false false true
  let output_bytes_cap = f "output_bytes_cap" "outputBytesCap" (Some "camelCase") false "Option<usize>" true 5 false false false
  let disable_output_cap = f "disable_output_cap" "disableOutputCap" (Some "camelCase") false "bool" true 6 false false true
  let disable_timeout = f "disable_timeout" "disableTimeout" (Some "camelCase") false "bool" true 7 false false true
end

module App_server_protocol_protocol_v2_command_exec_command_exec_write_params = struct
  let f = field_of "CommandExecWriteParams" None
  let delta_base64 = f "delta_base64" "deltaBase64" (Some "camelCase") false "Option<String>" true 1 false false false
  let close_stdin = f "close_stdin" "closeStdin" (Some "camelCase") false "bool" true 2 false false true
end

module App_server_protocol_protocol_v2_command_exec_command_exec_output_delta_notification = struct
  let f = field_of "CommandExecOutputDeltaNotification" None
  let delta_base64 = f "delta_base64" "deltaBase64" (Some "camelCase") false "String" true 2 false false false
  let cap_reached = f "cap_reached" "capReached" (Some "camelCase") false "bool" true 3 false false false
end

module App_server_protocol_protocol_v2_diagnostics_server_diagnostics_response = struct
  let f = field_of "ServerDiagnosticsResponse" None
  let gauges = f "gauges" "gauges" (Some "camelCase") false "Vec<ServerDiagnosticsGauge>" true 1 false false false
end

module App_server_protocol_protocol_v2_diagnostics_server_diagnostics_process = struct
  let f = field_of "ServerDiagnosticsProcess" None
  let resident_memory_bytes = f "resident_memory_bytes" "residentMemoryBytes" (Some "camelCase") false "Option<u64>" true 1 false false false
  let physical_footprint_bytes = f "physical_footprint_bytes" "physicalFootprintBytes" (Some "camelCase") false "Option<u64>" true 2 false false false
end

module App_server_protocol_protocol_v2_environment_environment_add_params = struct
  let f = field_of "EnvironmentAddParams" None
  let exec_server_url = f "exec_server_url" "execServerUrl" (Some "camelCase") false "String" true 1 false false false
  let auth_bearer_token = f "auth_bearer_token" "authBearerToken" (Some "camelCase") false "Option<RedactedString>" true 2 false false false
  let websocket_request_id = f "websocket_request_id" "websocketRequestId" (Some "camelCase") false "Option<String>" true 3 false false false
  let connect_timeout_ms = f "connect_timeout_ms" "connectTimeoutMs" (Some "camelCase") false "Option<u64>" true 4 false false false
  let skills = f "skills" "skills" (Some "camelCase") false "Option<EnvironmentSkillsParams>" true 5 false false false
end

module App_server_protocol_protocol_v2_experimental_feature_experimental_feature = struct
  let f = field_of "ExperimentalFeature" None
  let announcement = f "announcement" "announcement" (Some "camelCase") false "Option<String>" true 4 false false false
  let default_enabled = f "default_enabled" "defaultEnabled" (Some "camelCase") false "bool" true 6 false false false
end

module App_server_protocol_protocol_v2_experimental_feature_experimental_feature_enablement_set_params = struct
  let f = field_of "ExperimentalFeatureEnablementSetParams" None
  let enablement = f "enablement" "enablement" (Some "camelCase") false "BTreeMap<String, bool>" true 0 false false false
end

module App_server_protocol_protocol_v2_experimental_feature_experimental_feature_enablement_set_response = struct
  let f = field_of "ExperimentalFeatureEnablementSetResponse" None
  let enablement = f "enablement" "enablement" (Some "camelCase") false "BTreeMap<String, bool>" true 0 false false false
end

module App_server_protocol_protocol_v2_feedback_feedback_upload_params = struct
  let f = field_of "FeedbackUploadParams" None
  let model_request_share = f "model_request_share" "modelRequestShare" (Some "camelCase") false "Option<FeedbackModelRequestShare>" true 1 false false false
end

module App_server_protocol_protocol_v2_feedback_feedback_model_request_share = struct
  let f = field_of "FeedbackModelRequestShare" None
  let chatgpt_account_id = f "chatgpt_account_id" "chatgptAccountId" (Some "camelCase") false "String" true 1 false false false
end

module App_server_protocol_protocol_v2_feedback_feedback_upload_response = struct
  let f = field_of "FeedbackUploadResponse" None
  let prompt_hash = f "prompt_hash" "promptHash" (Some "camelCase") false "Option<String>" true 1 false false true
end

module App_server_protocol_protocol_v2_feedback_feedback_save_params = struct
  let f = field_of "FeedbackSaveParams" None
  let save_path = f "save_path" "savePath" (Some "camelCase") false "LegacyAppPathString" true 1 false false false
end

module App_server_protocol_protocol_v2_feedback_feedback_save_response = struct
  let f = field_of "FeedbackSaveResponse" None
  let prompt_hash = f "prompt_hash" "promptHash" (Some "camelCase") false "Option<String>" true 2 false false false
end

module App_server_protocol_protocol_v2_fs_fs_read_file_response = struct
  let f = field_of "FsReadFileResponse" None
  let data_base64 = f "data_base64" "dataBase64" (Some "camelCase") false "String" true 0 false false false
end

module App_server_protocol_protocol_v2_fs_fs_write_file_params = struct
  let f = field_of "FsWriteFileParams" None
  let data_base64 = f "data_base64" "dataBase64" (Some "camelCase") false "String" true 1 false false false
end

module App_server_protocol_protocol_v2_fs_fs_create_unique_directory_params = struct
  let f = field_of "FsCreateUniqueDirectoryParams" None
  let resolve_symlinks_through = f "resolve_symlinks_through" "resolveSymlinksThrough" (Some "camelCase") false "Option<std::path::PathBuf>" true 1 false false false
  let subdirectories = f "subdirectories" "subdirectories" (Some "camelCase") false "Option<Vec<String>>" true 2 false false false
end

module App_server_protocol_protocol_v2_fs_fs_create_unique_directory_response = struct
  let f = field_of "FsCreateUniqueDirectoryResponse" None
  let subdirectories_created = f "subdirectories_created" "subdirectoriesCreated" (Some "camelCase") false "bool" true 1 false false false
end

module App_server_protocol_protocol_v2_fs_fs_get_metadata_response = struct
  let f = field_of "FsGetMetadataResponse" None
  let modified_at_ms = f "modified_at_ms" "modifiedAtMs" (Some "camelCase") false "i64" true 4 false false false
  let size_bytes = f "size_bytes" "sizeBytes" (Some "camelCase") false "Option<u64>" true 5 false false false
end

module App_server_protocol_protocol_v2_fs_fs_copy_params = struct
  let f = field_of "FsCopyParams" None
  let destination_path = f "destination_path" "destinationPath" (Some "camelCase") false "AbsolutePathBuf" true 1 false false false
end

module App_server_protocol_protocol_v2_fs_fs_changed_notification = struct
  let f = field_of "FsChangedNotification" None
  let changed_paths = f "changed_paths" "changedPaths" (Some "camelCase") false "Vec<AbsolutePathBuf>" true 1 false false false
end

module App_server_protocol_protocol_v2_gcp_gcp_setup_params = struct
  let f = field_of "GcpSetupParams" None
  let credential_file = f "credential_file" "credentialFile" (Some "camelCase") false "Option<String>" true 2 false false false
end

module App_server_protocol_protocol_v2_hook_hook_run_summary = struct
  let f = field_of "HookRunSummary" None
  let event_name = f "event_name" "eventName" (Some "camelCase") false "HookEventName" true 1 false false false
  let handler_type = f "handler_type" "handlerType" (Some "camelCase") false "HookHandlerType" true 2 false false false
  let execution_mode = f "execution_mode" "executionMode" (Some "camelCase") false "HookExecutionMode" true 3 false false false
  let display_order = f "display_order" "displayOrder" (Some "camelCase") false "i64" true 7 false false false
end

module App_server_protocol_protocol_v2_item_command_execution_approval_decision_accept_with_execpolicy_amendment = struct
  let f = field_of "CommandExecutionApprovalDecision" (Some "AcceptWithExecpolicyAmendment")
  let execpolicy_amendment = f "execpolicy_amendment" "execpolicy_amendment" None false "ExecPolicyAmendment" false 0 false false false
end

module App_server_protocol_protocol_v2_item_agent_message_moderation = struct
  let f = field_of "AgentMessageModeration" None
  let prompt_wellbeing_results = f "prompt_wellbeing_results" "promptWellbeingResults" (Some "camelCase") false "Option<Vec<PromptWellbeingResult>>" true 0 false false false
end

module App_server_protocol_protocol_v2_item_thread_item_payload_agent_message = struct
  let f = field_of "ThreadItemPayload" (Some "AgentMessage")
  let intelligent_ui = f "intelligent_ui" "intelligentUi" (Some "camelCase") false "Option<IntelligentUi>" false 8 true false false
end

module App_server_protocol_protocol_v2_item_thread_item_payload_command_execution = struct
  let f = field_of "ThreadItemPayload" (Some "CommandExecution")
  let executor_environment_id = f "executor_environment_id" "executorEnvironmentId" (Some "camelCase") false "Option<String>" false 1 true false false
end

module App_server_protocol_protocol_v2_item_patch_change_kind_update = struct
  let f = field_of "PatchChangeKind" (Some "Update")
  let move_path_uri = f "move_path_uri" "movePathUri" None true "Option<EnvironmentPathUri>" false 1 false false false
end

module App_server_protocol_protocol_v2_item_item_guardian_approval_review_started_notification = struct
  let f = field_of "ItemGuardianApprovalReviewStartedNotification" None
  let review_id = f "review_id" "reviewId" (Some "camelCase") false "String" true 3 false false false
end

module App_server_protocol_protocol_v2_item_item_guardian_approval_review_completed_notification = struct
  let f = field_of "ItemGuardianApprovalReviewCompletedNotification" None
  let review_id = f "review_id" "reviewId" (Some "camelCase") false "String" true 4 false false false
end

module App_server_protocol_protocol_v2_item_agent_message_delta_notification = struct
  let f = field_of "AgentMessageDeltaNotification" None
  let delta_encoded = f "delta_encoded" "deltaEncoded" (Some "camelCase") false "Option<AgentMessageDeltaExtension>" true 4 true false false
end

module App_server_protocol_protocol_v2_item_dynamic_tool_call_params = struct
  let f = field_of "DynamicToolCallParams" None
  let supported_result_format = f "supported_result_format" "supportedResultFormat" (Some "camelCase") false "Option<DynamicToolResultFormat>" true 0 false false true
end

module App_server_protocol_protocol_v2_item_tool_request_user_input_answer = struct
  let f = field_of "ToolRequestUserInputAnswer" None
  let answers = f "answers" "answers" (Some "camelCase") false "Vec<String>" true 0 false false false
end

module App_server_protocol_protocol_v2_item_tool_request_user_input_response = struct
  let f = field_of "ToolRequestUserInputResponse" None
  let answers = f "answers" "answers" (Some "camelCase") false "HashMap<String, ToolRequestUserInputAnswer>" true 0 false false false
end

module App_server_protocol_protocol_v2_mcp_mcp_server_status = struct
  let f = field_of "McpServerStatus" None
  let runtime_status = f "runtime_status" "runtimeStatus" (Some "camelCase") false "Option<McpServerConnectionStatus>" true 2 false false false
  let http_origin = f "http_origin" "httpOrigin" (Some "camelCase") false "Option<String>" true 4 false false false
  let http_url = f "http_url" "httpUrl" (Some "camelCase") false "Option<RedactedString>" true 5 false false false
  let server_info = f "server_info" "serverInfo" (Some "camelCase") false "Option<McpServerInfo>" true 6 false false false
  let server_capabilities = f "server_capabilities" "serverCapabilities" (Some "camelCase") false "Option<serde_json::Value>" true 7 false false false
  let tool_list_meta = f "tool_list_meta" "toolListMeta" (Some "camelCase") false "Option<serde_json::Value>" true 8 false false false
  let tools_error = f "tools_error" "toolsError" (Some "camelCase") false "Option<String>" true 10 false false false
  let resource_templates = f "resource_templates" "resourceTemplates" (Some "camelCase") false "Vec<McpResourceTemplate>" true 12 false false false
  let auth_status = f "auth_status" "authStatus" (Some "camelCase") false "McpAuthStatus" true 13 false false false
end

module App_server_protocol_protocol_v2_mcp_mcp_resource_read_params = struct
  let f = field_of "McpResourceReadParams" None
  let origin_call_id = f "origin_call_id" "originCallId" (Some "camelCase") false "Option<String>" true 2 false false false
end

module App_server_protocol_protocol_v2_mcp_mcp_resource_read_response = struct
  let f = field_of "McpResourceReadResponse" None
  let origin_call_id = f "origin_call_id" "originCallId" (Some "camelCase") false "Option<String>" true 1 false false false
end

module App_server_protocol_protocol_v2_mcp_mcp_server_event_stream_start_params = struct
  let f = field_of "McpServerEventStreamStartParams" None
  let subscription_id = f "subscription_id" "subscriptionId" (Some "camelCase") false "String" true 2 false false false
end

module App_server_protocol_protocol_v2_mcp_mcp_server_event_stream_stop_params = struct
  let f = field_of "McpServerEventStreamStopParams" None
  let subscription_id = f "subscription_id" "subscriptionId" (Some "camelCase") false "String" true 0 false false false
end

module App_server_protocol_protocol_v2_mcp_mcp_server_event_notification = struct
  let f = field_of "McpServerEventNotification" None
  let method_ = f "method" "method" (Some "camelCase") false "String" true 0 false false false
end

module App_server_protocol_protocol_v2_mcp_mcp_server_event_stream_notification = struct
  let f = field_of "McpServerEventStreamNotification" None
  let subscription_id = f "subscription_id" "subscriptionId" (Some "camelCase") false "String" true 0 false false false
end

module App_server_protocol_protocol_v2_mcp_mcp_server_oauth_login_params = struct
  let f = field_of "McpServerOauthLoginParams" None
  let client_registration = f "client_registration" "clientRegistration" (Some "camelCase") false "Option<McpServerOauthClientRegistration>" true 3 false false false
  let scopes = f "scopes" "scopes" (Some "camelCase") false "Option<Vec<String>>" true 4 false false true
end

module App_server_protocol_protocol_v2_mcp_mcp_server_oauth_login_response = struct
  let f = field_of "McpServerOauthLoginResponse" None
  let authorization_url = f "authorization_url" "authorizationUrl" (Some "camelCase") false "String" true 0 false false false
  let login_id = f "login_id" "loginId" (Some "camelCase") false "Option<String>" true 1 false false true
end

module App_server_protocol_protocol_v2_mcp_mcp_server_oauth_login_completed_notification = struct
  let f = field_of "McpServerOauthLoginCompletedNotification" None
  let login_id = f "login_id" "loginId" (Some "camelCase") false "Option<String>" true 2 false false false
end

module App_server_protocol_protocol_v2_mcp_mcp_server_status_updated_notification = struct
  let f = field_of "McpServerStatusUpdatedNotification" None
  let failure_reason = f "failure_reason" "failureReason" (Some "camelCase") false "Option<McpServerStartupFailureReason>" true 6 false false false
end

module App_server_protocol_protocol_v2_mcp_mcp_elicitation_legacy_titled_enum_schema = struct
  let f = field_of "McpElicitationLegacyTitledEnumSchema" None
  let enum_ = f "enum_" "enum" (Some "camelCase") true "Vec<String>" true 3 false false false
  let enum_names = f "enum_names" "enumNames" (Some "camelCase") true "Option<Vec<String>>" true 4 false false false
end

module App_server_protocol_protocol_v2_mcp_mcp_elicitation_untitled_single_select_enum_schema = struct
  let f = field_of "McpElicitationUntitledSingleSelectEnumSchema" None
  let enum_ = f "enum_" "enum" (Some "camelCase") true "Vec<String>" true 3 false false false
end

module App_server_protocol_protocol_v2_mcp_mcp_elicitation_untitled_enum_items = struct
  let f = field_of "McpElicitationUntitledEnumItems" None
  let enum_ = f "enum_" "enum" None true "Vec<String>" true 1 false false false
end

module App_server_protocol_protocol_v2_mcp_mcp_elicitation_titled_enum_items = struct
  let f = field_of "McpElicitationTitledEnumItems" None
  let any_of = f "any_of" "anyOf" None true "Vec<McpElicitationConstOption>" true 0 false false false
end

module App_server_protocol_protocol_v2_memory_memory_status_params = struct
  let f = field_of "MemoryStatusParams" None
  let min_consolidated_threads = f "min_consolidated_threads" "minConsolidatedThreads" (Some "camelCase") false "Option<u32>" true 0 false false false
end

module App_server_protocol_protocol_v2_memory_memory_status_response = struct
  let f = field_of "MemoryStatusResponse" None
  let v2_consolidated_threads = f "v2_consolidated_threads" "v2ConsolidatedThreads" (Some "camelCase") false "u32" true 0 false false false
  let v2_ready = f "v2_ready" "v2Ready" (Some "camelCase") false "bool" true 1 false false false
end

module App_server_protocol_protocol_v2_model_model_provider_capabilities_read_response = struct
  let f = field_of "ModelProviderCapabilitiesReadResponse" None
  let image_generation = f "image_generation" "imageGeneration" (Some "camelCase") false "bool" true 0 false false false
end

module App_server_protocol_protocol_v2_model_model = struct
  let f = field_of "Model" None
  let upgrade_info = f "upgrade_info" "upgradeInfo" (Some "camelCase") false "Option<ModelUpgradeInfo>" true 3 false false false
  let hidden = f "hidden" "hidden" (Some "camelCase") false "bool" true 8 false false false
end

module App_server_protocol_protocol_v2_model_provider_model_provider_list_response = struct
  let f = field_of "ModelProviderListResponse" None
  let default_provider_id = f "default_provider_id" "defaultProviderId" (Some "camelCase") false "String" true 1 false false false
  let can_change_default = f "can_change_default" "canChangeDefault" (Some "camelCase") false "bool" true 2 false false false
end

module App_server_protocol_protocol_v2_model_provider_model_provider_summary = struct
  let f = field_of "ModelProviderSummary" None
  let can_edit = f "can_edit" "canEdit" (Some "camelCase") false "bool" true 2 false false false
  let base_url = f "base_url" "baseUrl" (Some "camelCase") false "Option<String>" true 3 false false false
end

module App_server_protocol_protocol_v2_model_provider_provider_settings_gcp = struct
  let f = field_of "ProviderSettings" (Some "Gcp")
  let credential_file = f "credential_file" "credentialFile" None true "Option<String>" false 2 false false false
end

module App_server_protocol_protocol_v2_model_provider_gateway_auth_environment_variable = struct
  let f = field_of "GatewayAuth" (Some "EnvironmentVariable")
  let env_key = f "env_key" "envKey" None true "String" false 0 false false false
end

module App_server_protocol_protocol_v2_model_provider_gateway_auth_externally_configured = struct
  let f = field_of "GatewayAuth" (Some "ExternallyConfigured")
  let env_key = f "env_key" "envKey" None true "Option<String>" false 0 false false false
end

module App_server_protocol_protocol_v2_model_provider_custom_gateway_settings_params = struct
  let f = field_of "CustomGatewaySettingsParams" None
  let base_url = f "base_url" "baseUrl" (Some "camelCase") false "Option<Option<String>>" true 2 false false true
  let env_key = f "env_key" "envKey" (Some "camelCase") false "Option<Option<String>>" true 3 false false true
end

module App_server_protocol_protocol_v2_model_provider_gcp_settings_params = struct
  let f = field_of "GcpSettingsParams" None
  let credential_file = f "credential_file" "credentialFile" (Some "camelCase") false "Option<Option<String>>" true 3 false false true
end

module App_server_protocol_protocol_v2_permissions_sandbox_policy_deserialize_workspace_write = struct
  let f = field_of "SandboxPolicyDeserialize" (Some "WorkspaceWrite")
  let read_only_access = f "read_only_access" "readOnlyAccess" (Some "camelCase") false "Option<LegacyReadOnlyAccess>" false 1 false false true
end

module App_server_protocol_protocol_v2_permissions_permissions_request_approval_response = struct
  let f = field_of "PermissionsRequestApprovalResponse" None
  let strict_auto_review = f "strict_auto_review" "strictAutoReview" (Some "camelCase") false "Option<bool>" true 2 false false true
end

module App_server_protocol_protocol_v2_plugin_search_plugin_search_result = struct
  let f = field_of "PluginSearchResult" None
  let marketplace_name = f "marketplace_name" "marketplaceName" (Some "camelCase") false "String" true 1 false false false
  let marketplace_path = f "marketplace_path" "marketplacePath" (Some "camelCase") false "Option<AbsolutePathBuf>" true 2 false false false
end

module App_server_protocol_protocol_v2_process_process_spawn_params = struct
  let f = field_of "ProcessSpawnParams" None
  let process_handle = f "process_handle" "processHandle" (Some "camelCase") false "String" true 1 false false false
  let tty = f "tty" "tty" (Some "camelCase") false "bool" true 3 false false true
  let stream_stdin = f "stream_stdin" "streamStdin" (Some "camelCase") false "bool" true 4 false false true
  let stream_stdout_stderr = f "stream_stdout_stderr" "streamStdoutStderr" (Some "camelCase") false "bool" true 5 false false true
  let output_bytes_cap = f "output_bytes_cap" "outputBytesCap" (Some "camelCase") false "Option<Option<usize>>" true 6 false false true
end

module App_server_protocol_protocol_v2_process_process_write_stdin_params = struct
  let f = field_of "ProcessWriteStdinParams" None
  let process_handle = f "process_handle" "processHandle" (Some "camelCase") false "String" true 0 false false false
  let delta_base64 = f "delta_base64" "deltaBase64" (Some "camelCase") false "Option<String>" true 1 false false false
  let close_stdin = f "close_stdin" "closeStdin" (Some "camelCase") false "bool" true 2 false false true
end

module App_server_protocol_protocol_v2_process_process_kill_params = struct
  let f = field_of "ProcessKillParams" None
  let process_handle = f "process_handle" "processHandle" (Some "camelCase") false "String" true 0 false false false
end

module App_server_protocol_protocol_v2_process_process_resize_pty_params = struct
  let f = field_of "ProcessResizePtyParams" None
  let process_handle = f "process_handle" "processHandle" (Some "camelCase") false "String" true 0 false false false
end

module App_server_protocol_protocol_v2_process_process_output_delta_notification = struct
  let f = field_of "ProcessOutputDeltaNotification" None
  let process_handle = f "process_handle" "processHandle" (Some "camelCase") false "String" true 0 false false false
  let delta_base64 = f "delta_base64" "deltaBase64" (Some "camelCase") false "String" true 2 false false false
  let cap_reached = f "cap_reached" "capReached" (Some "camelCase") false "bool" true 3 false false false
end

module App_server_protocol_protocol_v2_process_process_exited_notification = struct
  let f = field_of "ProcessExitedNotification" None
  let process_handle = f "process_handle" "processHandle" (Some "camelCase") false "String" true 0 false false false
  let output_drain_timed_out = f "output_drain_timed_out" "outputDrainTimedOut" (Some "camelCase") false "Option<bool>" true 2 false false false
  let stdout_cap_reached = f "stdout_cap_reached" "stdoutCapReached" (Some "camelCase") false "bool" true 4 false false false
  let stderr_cap_reached = f "stderr_cap_reached" "stderrCapReached" (Some "camelCase") false "bool" true 6 false false false
end

module App_server_protocol_protocol_v2_project_project_changed_notification = struct
  let f = field_of "ProjectChangedNotification" None
  let change_type = f "change_type" "changeType" (Some "camelCase") false "ProjectChangeType" true 1 false false false
end

module App_server_protocol_protocol_v2_realtime_thread_realtime_item = struct
  let f = field_of "ThreadRealtimeItem" None
  let observed_at_ms = f "observed_at_ms" "observedAtMs" (Some "camelCase") false "Option<i64>" true 2 false false true
end

module App_server_protocol_protocol_v2_realtime_thread_realtime_audio_chunk = struct
  let f = field_of "ThreadRealtimeAudioChunk" None
  let sample_rate = f "sample_rate" "sampleRate" (Some "camelCase") false "u32" true 1 false false false
  let num_channels = f "num_channels" "numChannels" (Some "camelCase") false "u16" true 2 false false false
  let samples_per_channel = f "samples_per_channel" "samplesPerChannel" (Some "camelCase") false "Option<u32>" true 3 false false false
end

module App_server_protocol_protocol_v2_realtime_thread_realtime_start_params = struct
  let f = field_of "ThreadRealtimeStartParams" None
  let client_managed_handoffs = f "client_managed_handoffs" "clientManagedHandoffs" (Some "camelCase") false "Option<bool>" true 1 false false false
  let delegation_ack_filler = f "delegation_ack_filler" "delegationAckFiller" (Some "camelCase") false "Option<bool>" true 2 false false false
  let flush_transcript_tail_on_session_end = f "flush_transcript_tail_on_session_end" "flushTranscriptTailOnSessionEnd" (Some "camelCase") false "Option<bool>" true 3 false false false
  let codex_responses_as_items = f "codex_responses_as_items" "codexResponsesAsItems" (Some "camelCase") false "Option<bool>" true 4 false false false
  let codex_response_item_prefix = f "codex_response_item_prefix" "codexResponseItemPrefix" (Some "camelCase") false "Option<String>" true 5 false false false
  let backend_reasoning_status = f "backend_reasoning_status" "backendReasoningStatus" (Some "camelCase") false "bool" true 7 false false true
  let codex_response_handoff_channel_prefixes = f "codex_response_handoff_channel_prefixes" "codexResponseHandoffChannelPrefixes" (Some "camelCase") false "Option<BTreeMap<String, Vec<String>>>" true 8 false false false
  let output_modality = f "output_modality" "outputModality" (Some "camelCase") false "RealtimeOutputModality" true 10 false false false
  let include_startup_context = f "include_startup_context" "includeStartupContext" (Some "camelCase") false "Option<bool>" true 11 false false false
  let voice_session_id = f "voice_session_id" "voiceSessionId" (Some "camelCase") false "Option<String>" true 17 false false false
end

module App_server_protocol_protocol_v2_realtime_history_thread_realtime_list_params = struct
  let f = field_of "ThreadRealtimeListParams" None
  let from_observed_at_ms = f "from_observed_at_ms" "fromObservedAtMs" (Some "camelCase") false "Option<i64>" true 2 false false false
  let to_observed_at_ms = f "to_observed_at_ms" "toObservedAtMs" (Some "camelCase") false "Option<i64>" true 3 false false false
  let after_position = f "after_position" "afterPosition" (Some "camelCase") false "Option<u64>" true 5 false false false
  let required_through_position = f "required_through_position" "requiredThroughPosition" (Some "camelCase") false "Option<u64>" true 10 false false false
end

module App_server_protocol_protocol_v2_realtime_history_thread_realtime_list_response = struct
  let f = field_of "ThreadRealtimeListResponse" None
  let projected_through_item_index = f "projected_through_item_index" "projectedThroughItemIndex" (Some "camelCase") false "u64" true 3 false false false
  let coverage = f "coverage" "coverage" (Some "camelCase") false "ThreadRealtimeCoverage" true 4 false false false
end

module App_server_protocol_protocol_v2_remote_control_remote_control_pairing_start_params = struct
  let f = field_of "RemoteControlPairingStartParams" None
  let manual_code = f "manual_code" "manualCode" (Some "camelCase") false "bool" true 0 false false true
end

module App_server_protocol_protocol_v2_remote_control_remote_control_pairing_start_response = struct
  let f = field_of "RemoteControlPairingStartResponse" None
  let pairing_code = f "pairing_code" "pairingCode" (Some "camelCase") false "String" true 0 false false false
  let manual_pairing_code = f "manual_pairing_code" "manualPairingCode" (Some "camelCase") false "Option<String>" true 1 false false false
  let expires_at = f "expires_at" "expiresAt" (Some "camelCase") false "i64" true 3 false false false
end

module App_server_protocol_protocol_v2_remote_control_remote_control_pairing_status_params = struct
  let f = field_of "RemoteControlPairingStatusParams" None
  let pairing_code = f "pairing_code" "pairingCode" (Some "camelCase") false "Option<String>" true 0 false false false
  let manual_pairing_code = f "manual_pairing_code" "manualPairingCode" (Some "camelCase") false "Option<String>" true 1 false false false
end

module App_server_protocol_protocol_v2_remote_control_remote_control_client = struct
  let f = field_of "RemoteControlClient" None
  let device_type = f "device_type" "deviceType" (Some "camelCase") false "Option<String>" true 2 false false false
  let os_version = f "os_version" "osVersion" (Some "camelCase") false "Option<String>" true 4 false false false
  let device_model = f "device_model" "deviceModel" (Some "camelCase") false "Option<String>" true 5 false false false
  let app_version = f "app_version" "appVersion" (Some "camelCase") false "Option<String>" true 6 false false false
  let last_seen_at = f "last_seen_at" "lastSeenAt" (Some "camelCase") false "Option<i64>" true 7 false false false
end

module App_server_protocol_protocol_v2_review_review_start_response = struct
  let f = field_of "ReviewStartResponse" None
  let review_thread_id = f "review_thread_id" "reviewThreadId" (Some "camelCase") false "String" true 1 false false false
end

module App_server_protocol_protocol_v2_thread_thread_start_params = struct
  let f = field_of "ThreadStartParams" None
  let use_search_mcp = f "use_search_mcp" "useSearchMcp" (Some "camelCase") false "Option<bool>" true 0 false false false
  let allow_provider_model_fallback = f "allow_provider_model_fallback" "allowProviderModelFallback" (Some "camelCase") false "bool" true 3 false false true
  let disable_implicit_project_trust = f "disable_implicit_project_trust" "disableImplicitProjectTrust" (Some "camelCase") false "bool" true 6 false false true
  let service_name = f "service_name" "serviceName" (Some "camelCase") false "Option<String>" true 13 false false false
  let session_start_source = f "session_start_source" "sessionStartSource" (Some "camelCase") false "Option<ThreadStartSource>" true 20 false false false
  let daybreak_program_propagation_enrolled = f "daybreak_program_propagation_enrolled" "daybreakProgramPropagationEnrolled" (Some "camelCase") false "Option<bool>" true 24 false false false
  let isolated_dynamic_tools = f "isolated_dynamic_tools" "isolatedDynamicTools" (Some "camelCase") false "bool" true 26 false false true
  let mock_experimental_field = f "mock_experimental_field" "mockExperimentalField" (Some "camelCase") false "Option<String>" true 29 false false false
  let experimental_raw_events = f "experimental_raw_events" "experimentalRawEvents" (Some "camelCase") false "bool" true 30 false false true
end

module App_server_protocol_protocol_v2_thread_mock_experimental_method_response = struct
  let f = field_of "MockExperimentalMethodResponse" None
  let echoed = f "echoed" "echoed" (Some "camelCase") false "Option<String>" true 0 false false false
end

module App_server_protocol_protocol_v2_thread_thread_start_response = struct
  let f = field_of "ThreadStartResponse" None
  let isolated_dynamic_tools = f "isolated_dynamic_tools" "isolatedDynamicTools" (Some "camelCase") false "bool" true 0 false false true
  let instruction_sources = f "instruction_sources" "instructionSources" (Some "camelCase") false "Vec<LegacyAppPathString>" true 8 false false true
end

module App_server_protocol_protocol_v2_thread_thread_resume_params = struct
  let f = field_of "ThreadResumeParams" None
  let use_search_mcp = f "use_search_mcp" "useSearchMcp" (Some "camelCase") false "Option<bool>" true 0 false false false
  let exclude_turns = f "exclude_turns" "excludeTurns" (Some "camelCase") false "bool" true 17 false false true
  let initial_turns_page = f "initial_turns_page" "initialTurnsPage" (Some "camelCase") false "Option<ThreadResumeInitialTurnsPageParams>" true 18 false false false
end

module App_server_protocol_protocol_v2_thread_thread_resume_response = struct
  let f = field_of "ThreadResumeResponse" None
  let instruction_sources = f "instruction_sources" "instructionSources" (Some "camelCase") false "Vec<LegacyAppPathString>" true 7 false false true
  let initial_turns_page = f "initial_turns_page" "initialTurnsPage" (Some "camelCase") false "Option<TurnsPage>" true 15 false false true
end

module App_server_protocol_protocol_v2_thread_thread_fork_params = struct
  let f = field_of "ThreadForkParams" None
  let use_search_mcp = f "use_search_mcp" "useSearchMcp" (Some "camelCase") false "Option<bool>" true 0 false false false
  let experimental_prediction_mode = f "experimental_prediction_mode" "experimentalPredictionMode" (Some "camelCase") false "bool" true 2 false false true
  let experimental_disable_prediction_mcp = f "experimental_disable_prediction_mcp" "experimentalDisablePredictionMcp" (Some "camelCase") false "bool" true 3 false false true
  let last_turn_id = f "last_turn_id" "lastTurnId" (Some "camelCase") false "Option<String>" true 4 false false false
  let before_turn_id = f "before_turn_id" "beforeTurnId" (Some "camelCase") false "Option<String>" true 5 false false false
  let attach_to_source = f "attach_to_source" "attachToSource" (Some "camelCase") false "bool" true 20 false false true
  let exclude_turns = f "exclude_turns" "excludeTurns" (Some "camelCase") false "bool" true 22 false false true
  let defer_goal_continuation = f "defer_goal_continuation" "deferGoalContinuation" (Some "camelCase") false "bool" true 23 false false true
end

module App_server_protocol_protocol_v2_thread_thread_fork_response = struct
  let f = field_of "ThreadForkResponse" None
  let instruction_sources = f "instruction_sources" "instructionSources" (Some "camelCase") false "Vec<LegacyAppPathString>" true 7 false false true
end

module App_server_protocol_protocol_v2_thread_thread_delete_params = struct
  let f = field_of "ThreadDeleteParams" None
  let saved_side_chat_ids = f "saved_side_chat_ids" "savedSideChatIds" (Some "camelCase") false "Option<Vec<String>>" true 1 false false false
end

module App_server_protocol_protocol_v2_thread_queued_submission = struct
  let f = field_of "QueuedSubmission" None
  let client_user_message_id = f "client_user_message_id" "clientUserMessageId" (Some "camelCase") false "String" true 2 false false false
  let responsesapi_client_metadata = f "responsesapi_client_metadata" "responsesapiClientMetadata" (Some "camelCase") false "Option<HashMap<String, String>>" true 3 false false false
end

module App_server_protocol_protocol_v2_thread_thread_queue_add_params = struct
  let f = field_of "ThreadQueueAddParams" None
  let client_user_message_id = f "client_user_message_id" "clientUserMessageId" (Some "camelCase") false "String" true 2 false false false
  let responsesapi_client_metadata = f "responsesapi_client_metadata" "responsesapiClientMetadata" (Some "camelCase") false "Option<HashMap<String, String>>" true 3 false false false
end

module App_server_protocol_protocol_v2_thread_thread_queue_update_params = struct
  let f = field_of "ThreadQueueUpdateParams" None
  let responsesapi_client_metadata = f "responsesapi_client_metadata" "responsesapiClientMetadata" (Some "camelCase") false "Option<HashMap<String, String>>" true 3 false false false
end

module App_server_protocol_protocol_v2_thread_thread_queue_reorder_params = struct
  let f = field_of "ThreadQueueReorderParams" None
  let queued_submission_ids = f "queued_submission_ids" "queuedSubmissionIds" (Some "camelCase") false "Vec<String>" true 1 false false false
end

module App_server_protocol_protocol_v2_thread_thread_background_terminal = struct
  let f = field_of "ThreadBackgroundTerminal" None
  let os_pid = f "os_pid" "osPid" (Some "camelCase") false "Option<u32>" true 4 false false false
  let cpu_percent = f "cpu_percent" "cpuPercent" (Some "camelCase") false "Option<f64>" true 5 false false false
  let rss_kb = f "rss_kb" "rssKb" (Some "camelCase") false "Option<u64>" true 6 false false false
end

module App_server_protocol_protocol_v2_thread_thread_background_terminals_terminate_response = struct
  let f = field_of "ThreadBackgroundTerminalsTerminateResponse" None
  let terminated = f "terminated" "terminated" (Some "camelCase") false "bool" true 0 false false false
end

module App_server_protocol_protocol_v2_thread_thread_revert_params = struct
  let f = field_of "ThreadRevertParams" None
  let before_turn_id = f "before_turn_id" "beforeTurnId" (Some "camelCase") false "String" true 1 false false false
end

module App_server_protocol_protocol_v2_thread_thread_list_params = struct
  let f = field_of "ThreadListParams" None
  let current_account_only = f "current_account_only" "currentAccountOnly" (Some "camelCase") false "bool" true 1 false false true
  let excluded_thread_ids = f "excluded_thread_ids" "excludedThreadIds" (Some "camelCase") false "Option<Vec<String>>" true 5 false false false
  let source_kinds = f "source_kinds" "sourceKinds" (Some "camelCase") false "Option<Vec<ThreadSourceKind>>" true 9 false false false
  let originators = f "originators" "originators" (Some "camelCase") false "Option<Vec<String>>" true 10 false false false
  let use_state_db_only = f "use_state_db_only" "useStateDbOnly" (Some "camelCase") false "bool" true 15 false false true
  let ancestor_thread_id = f "ancestor_thread_id" "ancestorThreadId" (Some "camelCase") false "Option<String>" true 18 false false false
  let attached_to_thread_id = f "attached_to_thread_id" "attachedToThreadId" (Some "camelCase") false "Option<String>" true 19 false false false
end

module App_server_protocol_protocol_v2_thread_thread_search_params = struct
  let f = field_of "ThreadSearchParams" None
  let current_account_only = f "current_account_only" "currentAccountOnly" (Some "camelCase") false "bool" true 1 false false true
  let source_kinds = f "source_kinds" "sourceKinds" (Some "camelCase") false "Option<Vec<ThreadSourceKind>>" true 6 false false false
end

module App_server_protocol_protocol_v2_thread_thread_search_occurrence = struct
  let f = field_of "ThreadSearchOccurrence" None
  let snippet_match_range = f "snippet_match_range" "snippetMatchRange" (Some "camelCase") false "ThreadSearchTextRange" true 3 false false false
  let turn_cursor = f "turn_cursor" "turnCursor" (Some "camelCase") false "String" true 4 false false false
end

module App_server_protocol_protocol_v2_thread_thread_status_active = struct
  let f = field_of "ThreadStatus" (Some "Active")
  let active_flags = f "active_flags" "activeFlags" (Some "camelCase") false "Vec<ThreadActiveFlag>" false 0 false false false
end

module App_server_protocol_protocol_v2_thread_thread_read_params = struct
  let f = field_of "ThreadReadParams" None
  let include_turns = f "include_turns" "includeTurns" (Some "camelCase") false "bool" true 1 false false true
end

module App_server_protocol_protocol_v2_thread_thread_read_response = struct
  let f = field_of "ThreadReadResponse" None
  let read_state = f "read_state" "readState" (Some "camelCase") false "Option<ThreadReadState>" true 1 false false false
end

module App_server_protocol_protocol_v2_thread_thread_guardian_review_params = struct
  let f = field_of "ThreadGuardianReviewParams" None
  let tool_call = f "tool_call" "toolCall" (Some "camelCase") false "Box<ResponseItem>" true 1 false false false
  let root_evidence = f "root_evidence" "rootEvidence" (Some "camelCase") false "Option<GuardianRootEvidence>" true 2 false false false
end

module App_server_protocol_protocol_v2_thread_guardian_root_evidence = struct
  let f = field_of "GuardianRootEvidence" None
  let missing_user_instructions = f "missing_user_instructions" "missingUserInstructions" (Some "camelCase") false "bool" true 1 false false false
  let missing_assistant_context = f "missing_assistant_context" "missingAssistantContext" (Some "camelCase") false "bool" true 2 false false false
end

module App_server_protocol_protocol_v2_thread_thread_guardian_review_response = struct
  let f = field_of "ThreadGuardianReviewResponse" None
  let used_root_evidence = f "used_root_evidence" "usedRootEvidence" (Some "camelCase") false "bool" true 0 false false true
end

module App_server_protocol_protocol_v2_thread_thread_prepare_approved_plan_params = struct
  let f = field_of "ThreadPrepareApprovedPlanParams" None
  let attachment_path = f "attachment_path" "attachmentPath" (Some "camelCase") false "Option<String>" true 2 false false false
end

module App_server_protocol_protocol_v2_thread_thread_turns_list_params = struct
  let f = field_of "ThreadTurnsListParams" None
  let defer_images = f "defer_images" "deferImages" (Some "camelCase") false "bool" true 1 false false true
end

module App_server_protocol_protocol_v2_thread_thread_items_list_params = struct
  let f = field_of "ThreadItemsListParams" None
  let defer_images = f "defer_images" "deferImages" (Some "camelCase") false "bool" true 1 false false true
  let defer_output = f "defer_output" "deferOutput" (Some "camelCase") false "Option<ThreadItemOutputDeferral>" true 6 false false false
end

module App_server_protocol_protocol_v2_thread_thread_item_output_deferral = struct
  let f = field_of "ThreadItemOutputDeferral" None
  let command_execution = f "command_execution" "commandExecution" (Some "camelCase") false "bool" true 0 false false true
  let mcp_tool_call = f "mcp_tool_call" "mcpToolCall" (Some "camelCase") false "bool" true 1 false false true
end

module App_server_protocol_protocol_v2_thread_thread_item_entry = struct
  let f = field_of "ThreadItemEntry" None
  let output_deferred = f "output_deferred" "outputDeferred" (Some "camelCase") false "bool" true 2 false false true
end

module App_server_protocol_protocol_v2_thread_thread_items_read_params = struct
  let f = field_of "ThreadItemsReadParams" None
  let defer_images = f "defer_images" "deferImages" (Some "camelCase") false "bool" true 3 false false true
  let defer_output = f "defer_output" "deferOutput" (Some "camelCase") false "Option<ThreadItemOutputDeferral>" true 4 false false false
end

module App_server_protocol_protocol_v2_thread_thread_timeline_list_response = struct
  let f = field_of "ThreadTimelineListResponse" None
  let active_realtime_session_at_page_start = f "active_realtime_session_at_page_start" "activeRealtimeSessionAtPageStart" (Some "camelCase") false "Option<String>" true 2 false false false
end

module App_server_protocol_protocol_v2_thread_response_usage_metadata = struct
  let f = field_of "ResponseUsageMetadata" None
  let amount = f "amount" "amount" (Some "camelCase") false "Option<String>" true 0 false false false
end

module App_server_protocol_protocol_v2_thread_thread_read_state_update_response = struct
  let f = field_of "ThreadReadStateUpdateResponse" None
  let read_state = f "read_state" "readState" (Some "camelCase") false "ThreadReadState" true 0 false false false
end

module App_server_protocol_protocol_v2_thread_thread_read_state_changed_notification = struct
  let f = field_of "ThreadReadStateChangedNotification" None
  let read_state = f "read_state" "readState" (Some "camelCase") false "ThreadReadState" true 1 false false false
end

module App_server_protocol_protocol_v2_thread_sample_thread_sample_params = struct
  let f = field_of "ThreadSampleParams" None
  let allow_in_progress_turn = f "allow_in_progress_turn" "allowInProgressTurn" (Some "camelCase") false "bool" true 2 false false true
  let responsesapi_client_metadata = f "responsesapi_client_metadata" "responsesapiClientMetadata" (Some "camelCase") false "Option<HashMap<String, String>>" true 9 false false false
  let disable_mcp = f "disable_mcp" "disableMcp" (Some "camelCase") false "bool" true 10 false false true
  let interrupt_on_cancel = f "interrupt_on_cancel" "interruptOnCancel" (Some "camelCase") false "Option<bool>" true 11 false false false
end

module App_server_protocol_protocol_v2_thread_usage_thread_usage = struct
  let f = field_of "ThreadUsage" None
  let estimated_usage_credits_micros = f "estimated_usage_credits_micros" "estimatedUsageCreditsMicros" (Some "camelCase") false "i64" true 1 false false false
  let estimated_usage_usd_micros = f "estimated_usage_usd_micros" "estimatedUsageUsdMicros" (Some "camelCase") false "Option<i64>" true 2 false false false
  let native_usage_usd_micros = f "native_usage_usd_micros" "nativeUsageUsdMicros" (Some "camelCase") false "Option<i64>" true 3 false false false
end

module App_server_protocol_protocol_v2_thread_usage_thread_usage_breakdown_group = struct
  let f = field_of "ThreadUsageBreakdownGroup" None
  let speed = f "speed" "speed" (Some "camelCase") false "Option<String>" true 2 false false false
  let estimated_usage_credits_micros = f "estimated_usage_credits_micros" "estimatedUsageCreditsMicros" (Some "camelCase") false "i64" true 3 false false false
  let net_new_input_tokens = f "net_new_input_tokens" "netNewInputTokens" (Some "camelCase") false "Option<i64>" true 4 false false false
end

module App_server_protocol_protocol_v2_turn_turn_start_params = struct
  let f = field_of "TurnStartParams" None
  let client_user_message_id = f "client_user_message_id" "clientUserMessageId" (Some "camelCase") false "Option<String>" true 2 false false false
  let tool_output = f "tool_output" "toolOutput" (Some "camelCase") false "Option<Box<TurnToolOutput>>" true 7 false false false
  let responsesapi_client_metadata = f "responsesapi_client_metadata" "responsesapiClientMetadata" (Some "camelCase") false "Option<HashMap<String, String>>" true 8 false false false
  let responsesapi_client_metadata_patch = f "responsesapi_client_metadata_patch" "responsesapiClientMetadataPatch" (Some "camelCase") false "Option<HashMap<String, String>>" true 9 false false false
  let additional_context = f "additional_context" "additionalContext" (Some "camelCase") false "Option<HashMap<String, AdditionalContextEntry>>" true 10 false false false
  let service_tier_for_turn = f "service_tier_for_turn" "serviceTierForTurn" (Some "camelCase") false "Option<String>" true 20 false false false
end

module App_server_protocol_protocol_v2_turn_turn_steer_params = struct
  let f = field_of "TurnSteerParams" None
  let client_user_message_id = f "client_user_message_id" "clientUserMessageId" (Some "camelCase") false "Option<String>" true 1 false false false
  let responsesapi_client_metadata = f "responsesapi_client_metadata" "responsesapiClientMetadata" (Some "camelCase") false "Option<HashMap<String, String>>" true 3 false false false
  let responsesapi_client_metadata_patch = f "responsesapi_client_metadata_patch" "responsesapiClientMetadataPatch" (Some "camelCase") false "Option<HashMap<String, String>>" true 4 false false false
  let additional_context = f "additional_context" "additionalContext" (Some "camelCase") false "Option<HashMap<String, AdditionalContextEntry>>" true 5 false false false
end

module App_server_protocol_protocol_v2_turn_metadata_thread_turn_metadata_file_edit = struct
  let f = field_of "ThreadTurnMetadataFileEdit" None
  let added = f "added" "added" (Some "camelCase") false "Option<u32>" true 2 false false false
end

module App_server_protocol_protocol_v2_turn_metadata_thread_turn_metadata_mcp_tool_call = struct
  let f = field_of "ThreadTurnMetadataMcpToolCall" None
  let has_explicit_resource_activities = f "has_explicit_resource_activities" "hasExplicitResourceActivities" (Some "camelCase") false "bool" true 8 false false false
end

module App_server_protocol_protocol_v2_turn_metadata_computer_use_app_app_id = struct
  let f = field_of "ComputerUseApp" (Some "AppId")
  let app_id = f "app_id" "appId" (Some "camelCase") false "String" false 0 false false false
end

module App_server_protocol_protocol_v2_turn_metadata_browser_use_surface = struct
  let f = field_of "BrowserUseSurface" None
  let open_tabs = f "open_tabs" "openTabs" (Some "camelCase") false "Option<Vec<BrowserTab>>" true 6 false false false
end

module App_server_protocol_protocol_v2_turn_metadata_web_mcp_call = struct
  let f = field_of "WebMcpCall" None
  let source_hostname = f "source_hostname" "sourceHostname" (Some "camelCase") false "Option<String>" true 3 false false false
  let has_details = f "has_details" "hasDetails" (Some "camelCase") false "bool" true 4 false false true
end

module App_server_protocol_protocol_v2_turn_metadata_thread_turn_metadata_generated_image = struct
  let f = field_of "ThreadTurnMetadataGeneratedImage" None
  let has_panorama_prompt = f "has_panorama_prompt" "hasPanoramaPrompt" (Some "camelCase") false "Option<bool>" true 6 false false false
end

module App_server_protocol_protocol_v2_turn_metadata_thread_metadata_entry = struct
  let f = field_of "ThreadMetadataEntry" None
  let source_item_id = f "source_item_id" "sourceItemId" (Some "camelCase") false "Option<String>" true 1 false false false
  let first_seen_ordinal = f "first_seen_ordinal" "firstSeenOrdinal" (Some "camelCase") false "i64" true 2 false false false
end

module App_server_protocol_protocol_v2_turn_metadata_thread_metadata_list_response = struct
  let f = field_of "ThreadMetadataListResponse" None
  let unavailable_turn_ids = f "unavailable_turn_ids" "unavailableTurnIds" (Some "camelCase") false "Vec<String>" true 2 false false false
end

module App_server_protocol_protocol_v2_turn_metadata_site_publication = struct
  let f = field_of "SitePublication" None
  let version_id = f "version_id" "version_id" None false "Option<String>" true 2 false false false
  let is_current = f "is_current" "is_current" None false "Option<bool>" true 9 false false false
  let is_async_publication = f "is_async_publication" "is_async_publication" None false "Option<bool>" true 10 false false false
  let has_mcp = f "has_mcp" "has_mcp" None false "Option<Option<bool>>" true 11 false false true
  let mcp_connection = f "mcp_connection" "mcp_connection" None false "Option<SiteMcpConnection>" true 17 false false false
end

module App_server_protocol_protocol_v2_user_verification_user_verification_status_response = struct
  let f = field_of "UserVerificationStatusResponse" None
  let unavailable_reason = f "unavailable_reason" "unavailableReason" (Some "camelCase") false "Option<UserVerificationUnavailableReason>" true 1 false false false
  let unavailable_message = f "unavailable_message" "unavailableMessage" (Some "camelCase") false "Option<String>" true 2 false false false
end

module App_server_protocol_protocol_v2_user_verification_user_verification_verify_response = struct
  let f = field_of "UserVerificationVerifyResponse" None
  let biometric_type = f "biometric_type" "biometricType" (Some "camelCase") false "Option<UserVerificationBiometricType>" true 1 false false false
end

module App_server_protocol_protocol_v2_windows_sandbox_windows_world_writable_warning_notification = struct
  let f = field_of "WindowsWorldWritableWarningNotification" None
  let sample_paths = f "sample_paths" "samplePaths" (Some "camelCase") false "Vec<String>" true 0 false false false
  let extra_count = f "extra_count" "extraCount" (Some "camelCase") false "usize" true 1 false false false
  let failed_scan = f "failed_scan" "failedScan" (Some "camelCase") false "bool" true 2 false false false
end

module App_server_protocol_rpc_j_s_o_n_r_p_c_request = struct
  let f = field_of "JSONRPCRequest" None
  let method_ = f "method" "method" None false "String" true 1 false false false
end

module App_server_protocol_rpc_j_s_o_n_r_p_c_notification = struct
  let f = field_of "JSONRPCNotification" None
  let method_ = f "method" "method" None false "String" true 0 false false false
end

let all_descriptors =
  [
    App_server_protocol_export_generated_schema.in_v1_dir;
    App_server_protocol_export_generate_ts_options.run_prettier;
    App_server_protocol_export_scan_state.string_delim;
    App_server_protocol_export_scan_state.block_comment;
    App_server_protocol_export_scan_state.line_comment;
    App_server_protocol_export_scan_state.previous_char;
    App_server_protocol_export_depth.brace;
    App_server_protocol_export_depth.angle;
    App_server_protocol_precomputed_exports_generate_ts_options.run_prettier;
    App_server_protocol_precomputed_exports_precomputed_exports.internal_json_schema;
    App_server_protocol_protocol_common_client_request_serialization_scope_process.process_handle;
    App_server_protocol_protocol_live_thread_projection_live_turn.evictable_agent_message_id;
    App_server_protocol_protocol_thread_history_thread_history_change_accumulator.changed_item_indexes;
    App_server_protocol_protocol_thread_history_thread_history_change_accumulator.changed_turn_indexes;
    App_server_protocol_protocol_thread_history_thread_history_change_accumulator.removed_turn_indexes;
    App_server_protocol_protocol_v1_initialize_params.capabilities;
    App_server_protocol_protocol_v1_initialize_capabilities.required_human_approval;
    App_server_protocol_protocol_v1_initialize_capabilities.explicit_gateway_oauth;
    App_server_protocol_protocol_v1_initialize_capabilities.request_attestation;
    App_server_protocol_protocol_v1_initialize_capabilities.mcp_server_openai_form_elicitation;
    App_server_protocol_protocol_v1_initialize_capabilities.opt_out_notification_methods;
    App_server_protocol_protocol_v1_initialize_response.user_agent;
    App_server_protocol_protocol_v1_initialize_response.platform_family;
    App_server_protocol_protocol_v1_initialize_response.platform_os;
    App_server_protocol_protocol_v1_get_auth_status_params.include_token;
    App_server_protocol_protocol_v1_get_auth_status_params.refresh_token;
    App_server_protocol_protocol_v2_account_account_chatgpt.workspace_name;
    App_server_protocol_protocol_v2_account_login_account_params_chatgpt.codex_streamlined_login;
    App_server_protocol_protocol_v2_account_login_account_params_chatgpt.use_hosted_login_success_page;
    App_server_protocol_protocol_v2_account_login_account_params_chatgpt.app_brand;
    App_server_protocol_protocol_v2_account_login_account_params_chatgpt_auth_tokens.access_token;
    App_server_protocol_protocol_v2_account_login_account_params_chatgpt_auth_tokens.chatgpt_account_id;
    App_server_protocol_protocol_v2_account_login_account_params_chatgpt_auth_tokens.chatgpt_plan_type;
    App_server_protocol_protocol_v2_account_login_account_params_amazon_bedrock_access_keys.access_key_id;
    App_server_protocol_protocol_v2_account_login_account_params_amazon_bedrock_access_keys.secret_access_key;
    App_server_protocol_protocol_v2_account_login_account_params_amazon_bedrock_access_keys.session_token;
    App_server_protocol_protocol_v2_account_login_account_response_chatgpt.login_id;
    App_server_protocol_protocol_v2_account_login_account_response_chatgpt.auth_url;
    App_server_protocol_protocol_v2_account_login_account_response_chatgpt_device_code.login_id;
    App_server_protocol_protocol_v2_account_login_account_response_chatgpt_device_code.verification_url;
    App_server_protocol_protocol_v2_account_login_account_response_chatgpt_device_code.user_code;
    App_server_protocol_protocol_v2_account_cancel_login_account_params.login_id;
    App_server_protocol_protocol_v2_account_account_sessions_add_params.switch_to_added_account;
    App_server_protocol_protocol_v2_account_account_sessions_add_response.login_id;
    App_server_protocol_protocol_v2_account_account_sessions_add_response.auth_url;
    App_server_protocol_protocol_v2_account_account_sessions_list_params.refresh_workspace_metadata;
    App_server_protocol_protocol_v2_account_account_sessions_switch_params.allow_browser_login;
    App_server_protocol_protocol_v2_account_account_sessions_switch_response_browser_login.login_id;
    App_server_protocol_protocol_v2_account_account_sessions_switch_response_browser_login.auth_url;
    App_server_protocol_protocol_v2_account_account_sessions_response.supports_chatgpt_account_switching;
    App_server_protocol_protocol_v2_account_account_sessions_response.active_session_id;
    App_server_protocol_protocol_v2_account_account_session.last_used_at;
    App_server_protocol_protocol_v2_account_account_session.is_active;
    App_server_protocol_protocol_v2_account_account_session.selected_workspace_account_id;
    App_server_protocol_protocol_v2_account_account_session.workspaces;
    App_server_protocol_protocol_v2_account_account_session_workspace.is_deactivated;
    App_server_protocol_protocol_v2_account_account_session_workspace.is_fedramp_compliant_workspace;
    App_server_protocol_protocol_v2_account_account_session_workspace.can_access_with_session;
    App_server_protocol_protocol_v2_account_chatgpt_auth_tokens_refresh_params.previous_account_id;
    App_server_protocol_protocol_v2_account_chatgpt_auth_tokens_refresh_response.access_token;
    App_server_protocol_protocol_v2_account_chatgpt_auth_tokens_refresh_response.chatgpt_account_id;
    App_server_protocol_protocol_v2_account_chatgpt_auth_tokens_refresh_response.chatgpt_plan_type;
    App_server_protocol_protocol_v2_account_get_account_rate_limits_params.supports_luna_reserve;
    App_server_protocol_protocol_v2_account_get_account_rate_limits_params.exclude_reset_credit_details;
    App_server_protocol_protocol_v2_account_get_account_rate_limits_response.ordinary_usage_allowed;
    App_server_protocol_protocol_v2_account_get_account_rate_limits_response.rate_limits_by_limit_id;
    App_server_protocol_protocol_v2_account_get_account_rate_limits_response.rate_limit_reset_credits;
    App_server_protocol_protocol_v2_account_get_account_rate_limits_response.rate_limit_upsell;
    App_server_protocol_protocol_v2_account_rate_limit_reset_credits_summary.available_count;
    App_server_protocol_protocol_v2_account_rate_limit_reset_credit.reset_type;
    App_server_protocol_protocol_v2_account_rate_limit_reset_credit.granted_at;
    App_server_protocol_protocol_v2_account_rate_limit_reset_credit.expires_at;
    App_server_protocol_protocol_v2_account_consume_account_rate_limit_reset_credit_params.credit_id;
    App_server_protocol_protocol_v2_account_get_account_token_usage_response.daily_usage_buckets;
    App_server_protocol_protocol_v2_account_account_voice_settings_read_params.spoken_language;
    App_server_protocol_protocol_v2_account_account_voice_option.accent;
    App_server_protocol_protocol_v2_account_account_voice_option.preview_url;
    App_server_protocol_protocol_v2_account_get_workspace_messages_response.gateway;
    App_server_protocol_protocol_v2_account_get_workspace_messages_response.feature_enabled;
    App_server_protocol_protocol_v2_account_gateway_organization_message_state.scope_id;
    App_server_protocol_protocol_v2_account_gateway_organization_message_state.dismissed_message_id;
    App_server_protocol_protocol_v2_account_dismiss_organization_message_params.scope_id;
    App_server_protocol_protocol_v2_account_workspace_message.message_body;
    App_server_protocol_protocol_v2_account_account_token_usage_summary.lifetime_tokens;
    App_server_protocol_protocol_v2_account_account_token_usage_summary.peak_daily_tokens;
    App_server_protocol_protocol_v2_account_account_token_usage_summary.longest_running_turn_sec;
    App_server_protocol_protocol_v2_account_account_token_usage_summary.current_streak_days;
    App_server_protocol_protocol_v2_account_account_token_usage_summary.longest_streak_days;
    App_server_protocol_protocol_v2_account_account_token_usage_daily_bucket.start_date;
    App_server_protocol_protocol_v2_account_send_add_credits_nudge_email_params.credit_type;
    App_server_protocol_protocol_v2_account_get_account_params.refresh_token;
    App_server_protocol_protocol_v2_account_workspace_routing.chatgpt_account_id;
    App_server_protocol_protocol_v2_account_workspace_routing.backend_origin;
    App_server_protocol_protocol_v2_account_gateway_o_auth_changed_notification.login_id;
    App_server_protocol_protocol_v2_account_gateway_o_auth_changed_notification.auth_url;
    App_server_protocol_protocol_v2_account_startup_gateway_o_auth_changed_notification.auth_url;
    App_server_protocol_protocol_v2_account_gateway_o_auth_login_params.device_auth;
    App_server_protocol_protocol_v2_account_gateway_o_auth_read_response.provider_name;
    App_server_protocol_protocol_v2_account_gateway_o_auth_read_response.supports_device_auth;
    App_server_protocol_protocol_v2_account_gateway_o_auth_prompt.login_id;
    App_server_protocol_protocol_v2_account_gateway_o_auth_prompt.verification_url;
    App_server_protocol_protocol_v2_account_gateway_o_auth_prompt.user_code;
    App_server_protocol_protocol_v2_account_rate_limit_window.window_duration_mins;
    App_server_protocol_protocol_v2_account_account_login_completed_notification.login_id;
    App_server_protocol_protocol_v2_account_account_login_completed_notification.onboarding_entrypoint;
    App_server_protocol_protocol_v2_account_get_account_security_setup_response.notice;
    App_server_protocol_protocol_v2_application_application_requirements.storage;
    App_server_protocol_protocol_v2_application_application_storage_requirements.default_project_parent;
    App_server_protocol_protocol_v2_application_application_storage_requirements.projectless_workspace_root;
    App_server_protocol_protocol_v2_bedrock_bedrock_discover_response.profiles;
    App_server_protocol_protocol_v2_bedrock_bedrock_discover_response.environment_credentials;
    App_server_protocol_protocol_v2_bedrock_bedrock_environment_credential.credential_type;
    App_server_protocol_protocol_v2_bedrock_bedrock_check_gov_cloud_requirements_response.is_gov_cloud;
    App_server_protocol_protocol_v2_bedrock_bedrock_check_gov_cloud_requirements_response.should_warn;
    App_server_protocol_protocol_v2_command_exec_command_exec_params.tty;
    App_server_protocol_protocol_v2_command_exec_command_exec_params.stream_stdin;
    App_server_protocol_protocol_v2_command_exec_command_exec_params.stream_stdout_stderr;
    App_server_protocol_protocol_v2_command_exec_command_exec_params.output_bytes_cap;
    App_server_protocol_protocol_v2_command_exec_command_exec_params.disable_output_cap;
    App_server_protocol_protocol_v2_command_exec_command_exec_params.disable_timeout;
    App_server_protocol_protocol_v2_command_exec_command_exec_write_params.delta_base64;
    App_server_protocol_protocol_v2_command_exec_command_exec_write_params.close_stdin;
    App_server_protocol_protocol_v2_command_exec_command_exec_output_delta_notification.delta_base64;
    App_server_protocol_protocol_v2_command_exec_command_exec_output_delta_notification.cap_reached;
    App_server_protocol_protocol_v2_diagnostics_server_diagnostics_response.gauges;
    App_server_protocol_protocol_v2_diagnostics_server_diagnostics_process.resident_memory_bytes;
    App_server_protocol_protocol_v2_diagnostics_server_diagnostics_process.physical_footprint_bytes;
    App_server_protocol_protocol_v2_environment_environment_add_params.exec_server_url;
    App_server_protocol_protocol_v2_environment_environment_add_params.auth_bearer_token;
    App_server_protocol_protocol_v2_environment_environment_add_params.websocket_request_id;
    App_server_protocol_protocol_v2_environment_environment_add_params.connect_timeout_ms;
    App_server_protocol_protocol_v2_environment_environment_add_params.skills;
    App_server_protocol_protocol_v2_experimental_feature_experimental_feature.announcement;
    App_server_protocol_protocol_v2_experimental_feature_experimental_feature.default_enabled;
    App_server_protocol_protocol_v2_experimental_feature_experimental_feature_enablement_set_params.enablement;
    App_server_protocol_protocol_v2_experimental_feature_experimental_feature_enablement_set_response.enablement;
    App_server_protocol_protocol_v2_feedback_feedback_upload_params.model_request_share;
    App_server_protocol_protocol_v2_feedback_feedback_model_request_share.chatgpt_account_id;
    App_server_protocol_protocol_v2_feedback_feedback_upload_response.prompt_hash;
    App_server_protocol_protocol_v2_feedback_feedback_save_params.save_path;
    App_server_protocol_protocol_v2_feedback_feedback_save_response.prompt_hash;
    App_server_protocol_protocol_v2_fs_fs_read_file_response.data_base64;
    App_server_protocol_protocol_v2_fs_fs_write_file_params.data_base64;
    App_server_protocol_protocol_v2_fs_fs_create_unique_directory_params.resolve_symlinks_through;
    App_server_protocol_protocol_v2_fs_fs_create_unique_directory_params.subdirectories;
    App_server_protocol_protocol_v2_fs_fs_create_unique_directory_response.subdirectories_created;
    App_server_protocol_protocol_v2_fs_fs_get_metadata_response.modified_at_ms;
    App_server_protocol_protocol_v2_fs_fs_get_metadata_response.size_bytes;
    App_server_protocol_protocol_v2_fs_fs_copy_params.destination_path;
    App_server_protocol_protocol_v2_fs_fs_changed_notification.changed_paths;
    App_server_protocol_protocol_v2_gcp_gcp_setup_params.credential_file;
    App_server_protocol_protocol_v2_hook_hook_run_summary.event_name;
    App_server_protocol_protocol_v2_hook_hook_run_summary.handler_type;
    App_server_protocol_protocol_v2_hook_hook_run_summary.execution_mode;
    App_server_protocol_protocol_v2_hook_hook_run_summary.display_order;
    App_server_protocol_protocol_v2_item_command_execution_approval_decision_accept_with_execpolicy_amendment.execpolicy_amendment;
    App_server_protocol_protocol_v2_item_agent_message_moderation.prompt_wellbeing_results;
    App_server_protocol_protocol_v2_item_thread_item_payload_agent_message.intelligent_ui;
    App_server_protocol_protocol_v2_item_thread_item_payload_command_execution.executor_environment_id;
    App_server_protocol_protocol_v2_item_patch_change_kind_update.move_path_uri;
    App_server_protocol_protocol_v2_item_item_guardian_approval_review_started_notification.review_id;
    App_server_protocol_protocol_v2_item_item_guardian_approval_review_completed_notification.review_id;
    App_server_protocol_protocol_v2_item_agent_message_delta_notification.delta_encoded;
    App_server_protocol_protocol_v2_item_dynamic_tool_call_params.supported_result_format;
    App_server_protocol_protocol_v2_item_tool_request_user_input_answer.answers;
    App_server_protocol_protocol_v2_item_tool_request_user_input_response.answers;
    App_server_protocol_protocol_v2_mcp_mcp_server_status.runtime_status;
    App_server_protocol_protocol_v2_mcp_mcp_server_status.http_origin;
    App_server_protocol_protocol_v2_mcp_mcp_server_status.http_url;
    App_server_protocol_protocol_v2_mcp_mcp_server_status.server_info;
    App_server_protocol_protocol_v2_mcp_mcp_server_status.server_capabilities;
    App_server_protocol_protocol_v2_mcp_mcp_server_status.tool_list_meta;
    App_server_protocol_protocol_v2_mcp_mcp_server_status.tools_error;
    App_server_protocol_protocol_v2_mcp_mcp_server_status.resource_templates;
    App_server_protocol_protocol_v2_mcp_mcp_server_status.auth_status;
    App_server_protocol_protocol_v2_mcp_mcp_resource_read_params.origin_call_id;
    App_server_protocol_protocol_v2_mcp_mcp_resource_read_response.origin_call_id;
    App_server_protocol_protocol_v2_mcp_mcp_server_event_stream_start_params.subscription_id;
    App_server_protocol_protocol_v2_mcp_mcp_server_event_stream_stop_params.subscription_id;
    App_server_protocol_protocol_v2_mcp_mcp_server_event_notification.method_;
    App_server_protocol_protocol_v2_mcp_mcp_server_event_stream_notification.subscription_id;
    App_server_protocol_protocol_v2_mcp_mcp_server_oauth_login_params.client_registration;
    App_server_protocol_protocol_v2_mcp_mcp_server_oauth_login_params.scopes;
    App_server_protocol_protocol_v2_mcp_mcp_server_oauth_login_response.authorization_url;
    App_server_protocol_protocol_v2_mcp_mcp_server_oauth_login_response.login_id;
    App_server_protocol_protocol_v2_mcp_mcp_server_oauth_login_completed_notification.login_id;
    App_server_protocol_protocol_v2_mcp_mcp_server_status_updated_notification.failure_reason;
    App_server_protocol_protocol_v2_mcp_mcp_elicitation_legacy_titled_enum_schema.enum_;
    App_server_protocol_protocol_v2_mcp_mcp_elicitation_legacy_titled_enum_schema.enum_names;
    App_server_protocol_protocol_v2_mcp_mcp_elicitation_untitled_single_select_enum_schema.enum_;
    App_server_protocol_protocol_v2_mcp_mcp_elicitation_untitled_enum_items.enum_;
    App_server_protocol_protocol_v2_mcp_mcp_elicitation_titled_enum_items.any_of;
    App_server_protocol_protocol_v2_memory_memory_status_params.min_consolidated_threads;
    App_server_protocol_protocol_v2_memory_memory_status_response.v2_consolidated_threads;
    App_server_protocol_protocol_v2_memory_memory_status_response.v2_ready;
    App_server_protocol_protocol_v2_model_model_provider_capabilities_read_response.image_generation;
    App_server_protocol_protocol_v2_model_model.upgrade_info;
    App_server_protocol_protocol_v2_model_model.hidden;
    App_server_protocol_protocol_v2_model_provider_model_provider_list_response.default_provider_id;
    App_server_protocol_protocol_v2_model_provider_model_provider_list_response.can_change_default;
    App_server_protocol_protocol_v2_model_provider_model_provider_summary.can_edit;
    App_server_protocol_protocol_v2_model_provider_model_provider_summary.base_url;
    App_server_protocol_protocol_v2_model_provider_provider_settings_gcp.credential_file;
    App_server_protocol_protocol_v2_model_provider_gateway_auth_environment_variable.env_key;
    App_server_protocol_protocol_v2_model_provider_gateway_auth_externally_configured.env_key;
    App_server_protocol_protocol_v2_model_provider_custom_gateway_settings_params.base_url;
    App_server_protocol_protocol_v2_model_provider_custom_gateway_settings_params.env_key;
    App_server_protocol_protocol_v2_model_provider_gcp_settings_params.credential_file;
    App_server_protocol_protocol_v2_permissions_sandbox_policy_deserialize_workspace_write.read_only_access;
    App_server_protocol_protocol_v2_permissions_permissions_request_approval_response.strict_auto_review;
    App_server_protocol_protocol_v2_plugin_search_plugin_search_result.marketplace_name;
    App_server_protocol_protocol_v2_plugin_search_plugin_search_result.marketplace_path;
    App_server_protocol_protocol_v2_process_process_spawn_params.process_handle;
    App_server_protocol_protocol_v2_process_process_spawn_params.tty;
    App_server_protocol_protocol_v2_process_process_spawn_params.stream_stdin;
    App_server_protocol_protocol_v2_process_process_spawn_params.stream_stdout_stderr;
    App_server_protocol_protocol_v2_process_process_spawn_params.output_bytes_cap;
    App_server_protocol_protocol_v2_process_process_write_stdin_params.process_handle;
    App_server_protocol_protocol_v2_process_process_write_stdin_params.delta_base64;
    App_server_protocol_protocol_v2_process_process_write_stdin_params.close_stdin;
    App_server_protocol_protocol_v2_process_process_kill_params.process_handle;
    App_server_protocol_protocol_v2_process_process_resize_pty_params.process_handle;
    App_server_protocol_protocol_v2_process_process_output_delta_notification.process_handle;
    App_server_protocol_protocol_v2_process_process_output_delta_notification.delta_base64;
    App_server_protocol_protocol_v2_process_process_output_delta_notification.cap_reached;
    App_server_protocol_protocol_v2_process_process_exited_notification.process_handle;
    App_server_protocol_protocol_v2_process_process_exited_notification.output_drain_timed_out;
    App_server_protocol_protocol_v2_process_process_exited_notification.stdout_cap_reached;
    App_server_protocol_protocol_v2_process_process_exited_notification.stderr_cap_reached;
    App_server_protocol_protocol_v2_project_project_changed_notification.change_type;
    App_server_protocol_protocol_v2_realtime_thread_realtime_item.observed_at_ms;
    App_server_protocol_protocol_v2_realtime_thread_realtime_audio_chunk.sample_rate;
    App_server_protocol_protocol_v2_realtime_thread_realtime_audio_chunk.num_channels;
    App_server_protocol_protocol_v2_realtime_thread_realtime_audio_chunk.samples_per_channel;
    App_server_protocol_protocol_v2_realtime_thread_realtime_start_params.client_managed_handoffs;
    App_server_protocol_protocol_v2_realtime_thread_realtime_start_params.delegation_ack_filler;
    App_server_protocol_protocol_v2_realtime_thread_realtime_start_params.flush_transcript_tail_on_session_end;
    App_server_protocol_protocol_v2_realtime_thread_realtime_start_params.codex_responses_as_items;
    App_server_protocol_protocol_v2_realtime_thread_realtime_start_params.codex_response_item_prefix;
    App_server_protocol_protocol_v2_realtime_thread_realtime_start_params.backend_reasoning_status;
    App_server_protocol_protocol_v2_realtime_thread_realtime_start_params.codex_response_handoff_channel_prefixes;
    App_server_protocol_protocol_v2_realtime_thread_realtime_start_params.output_modality;
    App_server_protocol_protocol_v2_realtime_thread_realtime_start_params.include_startup_context;
    App_server_protocol_protocol_v2_realtime_thread_realtime_start_params.voice_session_id;
    App_server_protocol_protocol_v2_realtime_history_thread_realtime_list_params.from_observed_at_ms;
    App_server_protocol_protocol_v2_realtime_history_thread_realtime_list_params.to_observed_at_ms;
    App_server_protocol_protocol_v2_realtime_history_thread_realtime_list_params.after_position;
    App_server_protocol_protocol_v2_realtime_history_thread_realtime_list_params.required_through_position;
    App_server_protocol_protocol_v2_realtime_history_thread_realtime_list_response.projected_through_item_index;
    App_server_protocol_protocol_v2_realtime_history_thread_realtime_list_response.coverage;
    App_server_protocol_protocol_v2_remote_control_remote_control_pairing_start_params.manual_code;
    App_server_protocol_protocol_v2_remote_control_remote_control_pairing_start_response.pairing_code;
    App_server_protocol_protocol_v2_remote_control_remote_control_pairing_start_response.manual_pairing_code;
    App_server_protocol_protocol_v2_remote_control_remote_control_pairing_start_response.expires_at;
    App_server_protocol_protocol_v2_remote_control_remote_control_pairing_status_params.pairing_code;
    App_server_protocol_protocol_v2_remote_control_remote_control_pairing_status_params.manual_pairing_code;
    App_server_protocol_protocol_v2_remote_control_remote_control_client.device_type;
    App_server_protocol_protocol_v2_remote_control_remote_control_client.os_version;
    App_server_protocol_protocol_v2_remote_control_remote_control_client.device_model;
    App_server_protocol_protocol_v2_remote_control_remote_control_client.app_version;
    App_server_protocol_protocol_v2_remote_control_remote_control_client.last_seen_at;
    App_server_protocol_protocol_v2_review_review_start_response.review_thread_id;
    App_server_protocol_protocol_v2_thread_thread_start_params.use_search_mcp;
    App_server_protocol_protocol_v2_thread_thread_start_params.allow_provider_model_fallback;
    App_server_protocol_protocol_v2_thread_thread_start_params.disable_implicit_project_trust;
    App_server_protocol_protocol_v2_thread_thread_start_params.service_name;
    App_server_protocol_protocol_v2_thread_thread_start_params.session_start_source;
    App_server_protocol_protocol_v2_thread_thread_start_params.daybreak_program_propagation_enrolled;
    App_server_protocol_protocol_v2_thread_thread_start_params.isolated_dynamic_tools;
    App_server_protocol_protocol_v2_thread_thread_start_params.mock_experimental_field;
    App_server_protocol_protocol_v2_thread_thread_start_params.experimental_raw_events;
    App_server_protocol_protocol_v2_thread_mock_experimental_method_response.echoed;
    App_server_protocol_protocol_v2_thread_thread_start_response.isolated_dynamic_tools;
    App_server_protocol_protocol_v2_thread_thread_start_response.instruction_sources;
    App_server_protocol_protocol_v2_thread_thread_resume_params.use_search_mcp;
    App_server_protocol_protocol_v2_thread_thread_resume_params.exclude_turns;
    App_server_protocol_protocol_v2_thread_thread_resume_params.initial_turns_page;
    App_server_protocol_protocol_v2_thread_thread_resume_response.instruction_sources;
    App_server_protocol_protocol_v2_thread_thread_resume_response.initial_turns_page;
    App_server_protocol_protocol_v2_thread_thread_fork_params.use_search_mcp;
    App_server_protocol_protocol_v2_thread_thread_fork_params.experimental_prediction_mode;
    App_server_protocol_protocol_v2_thread_thread_fork_params.experimental_disable_prediction_mcp;
    App_server_protocol_protocol_v2_thread_thread_fork_params.last_turn_id;
    App_server_protocol_protocol_v2_thread_thread_fork_params.before_turn_id;
    App_server_protocol_protocol_v2_thread_thread_fork_params.attach_to_source;
    App_server_protocol_protocol_v2_thread_thread_fork_params.exclude_turns;
    App_server_protocol_protocol_v2_thread_thread_fork_params.defer_goal_continuation;
    App_server_protocol_protocol_v2_thread_thread_fork_response.instruction_sources;
    App_server_protocol_protocol_v2_thread_thread_delete_params.saved_side_chat_ids;
    App_server_protocol_protocol_v2_thread_queued_submission.client_user_message_id;
    App_server_protocol_protocol_v2_thread_queued_submission.responsesapi_client_metadata;
    App_server_protocol_protocol_v2_thread_thread_queue_add_params.client_user_message_id;
    App_server_protocol_protocol_v2_thread_thread_queue_add_params.responsesapi_client_metadata;
    App_server_protocol_protocol_v2_thread_thread_queue_update_params.responsesapi_client_metadata;
    App_server_protocol_protocol_v2_thread_thread_queue_reorder_params.queued_submission_ids;
    App_server_protocol_protocol_v2_thread_thread_background_terminal.os_pid;
    App_server_protocol_protocol_v2_thread_thread_background_terminal.cpu_percent;
    App_server_protocol_protocol_v2_thread_thread_background_terminal.rss_kb;
    App_server_protocol_protocol_v2_thread_thread_background_terminals_terminate_response.terminated;
    App_server_protocol_protocol_v2_thread_thread_revert_params.before_turn_id;
    App_server_protocol_protocol_v2_thread_thread_list_params.current_account_only;
    App_server_protocol_protocol_v2_thread_thread_list_params.excluded_thread_ids;
    App_server_protocol_protocol_v2_thread_thread_list_params.source_kinds;
    App_server_protocol_protocol_v2_thread_thread_list_params.originators;
    App_server_protocol_protocol_v2_thread_thread_list_params.use_state_db_only;
    App_server_protocol_protocol_v2_thread_thread_list_params.ancestor_thread_id;
    App_server_protocol_protocol_v2_thread_thread_list_params.attached_to_thread_id;
    App_server_protocol_protocol_v2_thread_thread_search_params.current_account_only;
    App_server_protocol_protocol_v2_thread_thread_search_params.source_kinds;
    App_server_protocol_protocol_v2_thread_thread_search_occurrence.snippet_match_range;
    App_server_protocol_protocol_v2_thread_thread_search_occurrence.turn_cursor;
    App_server_protocol_protocol_v2_thread_thread_status_active.active_flags;
    App_server_protocol_protocol_v2_thread_thread_read_params.include_turns;
    App_server_protocol_protocol_v2_thread_thread_read_response.read_state;
    App_server_protocol_protocol_v2_thread_thread_guardian_review_params.tool_call;
    App_server_protocol_protocol_v2_thread_thread_guardian_review_params.root_evidence;
    App_server_protocol_protocol_v2_thread_guardian_root_evidence.missing_user_instructions;
    App_server_protocol_protocol_v2_thread_guardian_root_evidence.missing_assistant_context;
    App_server_protocol_protocol_v2_thread_thread_guardian_review_response.used_root_evidence;
    App_server_protocol_protocol_v2_thread_thread_prepare_approved_plan_params.attachment_path;
    App_server_protocol_protocol_v2_thread_thread_turns_list_params.defer_images;
    App_server_protocol_protocol_v2_thread_thread_items_list_params.defer_images;
    App_server_protocol_protocol_v2_thread_thread_items_list_params.defer_output;
    App_server_protocol_protocol_v2_thread_thread_item_output_deferral.command_execution;
    App_server_protocol_protocol_v2_thread_thread_item_output_deferral.mcp_tool_call;
    App_server_protocol_protocol_v2_thread_thread_item_entry.output_deferred;
    App_server_protocol_protocol_v2_thread_thread_items_read_params.defer_images;
    App_server_protocol_protocol_v2_thread_thread_items_read_params.defer_output;
    App_server_protocol_protocol_v2_thread_thread_timeline_list_response.active_realtime_session_at_page_start;
    App_server_protocol_protocol_v2_thread_response_usage_metadata.amount;
    App_server_protocol_protocol_v2_thread_thread_read_state_update_response.read_state;
    App_server_protocol_protocol_v2_thread_thread_read_state_changed_notification.read_state;
    App_server_protocol_protocol_v2_thread_sample_thread_sample_params.allow_in_progress_turn;
    App_server_protocol_protocol_v2_thread_sample_thread_sample_params.responsesapi_client_metadata;
    App_server_protocol_protocol_v2_thread_sample_thread_sample_params.disable_mcp;
    App_server_protocol_protocol_v2_thread_sample_thread_sample_params.interrupt_on_cancel;
    App_server_protocol_protocol_v2_thread_usage_thread_usage.estimated_usage_credits_micros;
    App_server_protocol_protocol_v2_thread_usage_thread_usage.estimated_usage_usd_micros;
    App_server_protocol_protocol_v2_thread_usage_thread_usage.native_usage_usd_micros;
    App_server_protocol_protocol_v2_thread_usage_thread_usage_breakdown_group.speed;
    App_server_protocol_protocol_v2_thread_usage_thread_usage_breakdown_group.estimated_usage_credits_micros;
    App_server_protocol_protocol_v2_thread_usage_thread_usage_breakdown_group.net_new_input_tokens;
    App_server_protocol_protocol_v2_turn_turn_start_params.client_user_message_id;
    App_server_protocol_protocol_v2_turn_turn_start_params.tool_output;
    App_server_protocol_protocol_v2_turn_turn_start_params.responsesapi_client_metadata;
    App_server_protocol_protocol_v2_turn_turn_start_params.responsesapi_client_metadata_patch;
    App_server_protocol_protocol_v2_turn_turn_start_params.additional_context;
    App_server_protocol_protocol_v2_turn_turn_start_params.service_tier_for_turn;
    App_server_protocol_protocol_v2_turn_turn_steer_params.client_user_message_id;
    App_server_protocol_protocol_v2_turn_turn_steer_params.responsesapi_client_metadata;
    App_server_protocol_protocol_v2_turn_turn_steer_params.responsesapi_client_metadata_patch;
    App_server_protocol_protocol_v2_turn_turn_steer_params.additional_context;
    App_server_protocol_protocol_v2_turn_metadata_thread_turn_metadata_file_edit.added;
    App_server_protocol_protocol_v2_turn_metadata_thread_turn_metadata_mcp_tool_call.has_explicit_resource_activities;
    App_server_protocol_protocol_v2_turn_metadata_computer_use_app_app_id.app_id;
    App_server_protocol_protocol_v2_turn_metadata_browser_use_surface.open_tabs;
    App_server_protocol_protocol_v2_turn_metadata_web_mcp_call.source_hostname;
    App_server_protocol_protocol_v2_turn_metadata_web_mcp_call.has_details;
    App_server_protocol_protocol_v2_turn_metadata_thread_turn_metadata_generated_image.has_panorama_prompt;
    App_server_protocol_protocol_v2_turn_metadata_thread_metadata_entry.source_item_id;
    App_server_protocol_protocol_v2_turn_metadata_thread_metadata_entry.first_seen_ordinal;
    App_server_protocol_protocol_v2_turn_metadata_thread_metadata_list_response.unavailable_turn_ids;
    App_server_protocol_protocol_v2_turn_metadata_site_publication.version_id;
    App_server_protocol_protocol_v2_turn_metadata_site_publication.is_current;
    App_server_protocol_protocol_v2_turn_metadata_site_publication.is_async_publication;
    App_server_protocol_protocol_v2_turn_metadata_site_publication.has_mcp;
    App_server_protocol_protocol_v2_turn_metadata_site_publication.mcp_connection;
    App_server_protocol_protocol_v2_user_verification_user_verification_status_response.unavailable_reason;
    App_server_protocol_protocol_v2_user_verification_user_verification_status_response.unavailable_message;
    App_server_protocol_protocol_v2_user_verification_user_verification_verify_response.biometric_type;
    App_server_protocol_protocol_v2_windows_sandbox_windows_world_writable_warning_notification.sample_paths;
    App_server_protocol_protocol_v2_windows_sandbox_windows_world_writable_warning_notification.extra_count;
    App_server_protocol_protocol_v2_windows_sandbox_windows_world_writable_warning_notification.failed_scan;
    App_server_protocol_rpc_j_s_o_n_r_p_c_request.method_;
    App_server_protocol_rpc_j_s_o_n_r_p_c_notification.method_;
  ]

let checks =
  [
    ( "descriptor count and wire-engine consistency",
      List.length all_descriptors = 375
      && List.for_all S.descriptor_wire_consistent all_descriptors );
  ]

let check_count = List.length checks
