(* Completeness round 31 (2026-12-25), protocol line: field-name
   layer, app-server config/plugin/apps field homes (321 absent occurrences).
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

module App_server_protocol_protocol_v2_apps_apps_list_params = struct
  let f = field_of "AppsListParams" None
  let force_refetch = f "force_refetch" "forceRefetch" (Some "camelCase") false "bool" true 3 false false true
end

module App_server_protocol_protocol_v2_apps_apps_installed_params = struct
  let f = field_of "AppsInstalledParams" None
  let force_refresh = f "force_refresh" "forceRefresh" (Some "camelCase") false "bool" true 1 false false true
end

module App_server_protocol_protocol_v2_apps_installed_app = struct
  let f = field_of "InstalledApp" None
  let runtime_name = f "runtime_name" "runtimeName" (Some "camelCase") false "Option<String>" true 1 false false false
  let callable = f "callable" "callable" (Some "camelCase") false "bool" true 3 false false false
end

module App_server_protocol_protocol_v2_apps_app_branding = struct
  let f = field_of "AppBranding" None
  let website = f "website" "website" (Some "camelCase") false "Option<String>" true 2 false false false
  let privacy_policy = f "privacy_policy" "privacyPolicy" (Some "camelCase") false "Option<String>" true 3 false false false
  let terms_of_service = f "terms_of_service" "termsOfService" (Some "camelCase") false "Option<String>" true 4 false false false
  let is_discoverable_app = f "is_discoverable_app" "isDiscoverableApp" (Some "camelCase") false "bool" true 5 false false false
end

module App_server_protocol_protocol_v2_apps_app_screenshot = struct
  let f = field_of "AppScreenshot" None
  let user_prompt = f "user_prompt" "userPrompt" (Some "camelCase") false "String" true 2 false false false
end

module App_server_protocol_protocol_v2_apps_app_metadata = struct
  let f = field_of "AppMetadata" None
  let sub_categories = f "sub_categories" "subCategories" (Some "camelCase") false "Option<Vec<String>>" true 2 false false false
  let seo_description = f "seo_description" "seoDescription" (Some "camelCase") false "Option<String>" true 3 false false false
  let screenshots = f "screenshots" "screenshots" (Some "camelCase") false "Option<Vec<AppScreenshot>>" true 4 false false false
  let version_id = f "version_id" "versionId" (Some "camelCase") false "Option<String>" true 7 false false false
  let version_notes = f "version_notes" "versionNotes" (Some "camelCase") false "Option<String>" true 8 false false false
  let first_party_requires_install = f "first_party_requires_install" "firstPartyRequiresInstall" (Some "camelCase") false "Option<bool>" true 9 false false false
  let show_in_composer_when_unlinked = f "show_in_composer_when_unlinked" "showInComposerWhenUnlinked" (Some "camelCase") false "Option<bool>" true 10 false false false
end

module App_server_protocol_protocol_v2_apps_app_info = struct
  let f = field_of "AppInfo" None
  let logo_url = f "logo_url" "logoUrl" (Some "camelCase") false "Option<String>" true 3 false false false
  let logo_url_dark = f "logo_url_dark" "logoUrlDark" (Some "camelCase") false "Option<String>" true 4 false false false
  let icon_assets = f "icon_assets" "iconAssets" (Some "camelCase") false "Option<HashMap<String, String>>" true 5 false false false
  let icon_dark_assets = f "icon_dark_assets" "iconDarkAssets" (Some "camelCase") false "Option<HashMap<String, String>>" true 6 false false false
  let distribution_channel = f "distribution_channel" "distributionChannel" (Some "camelCase") false "Option<String>" true 7 false false false
  let branding = f "branding" "branding" (Some "camelCase") false "Option<AppBranding>" true 8 false false false
  let install_url = f "install_url" "installUrl" (Some "camelCase") false "Option<String>" true 11 false false false
  let is_accessible = f "is_accessible" "isAccessible" (Some "camelCase") false "bool" true 12 false false true
  let plugin_display_names = f "plugin_display_names" "pluginDisplayNames" (Some "camelCase") false "Vec<String>" true 14 false false true
end

module App_server_protocol_protocol_v2_apps_apps_read_params = struct
  let f = field_of "AppsReadParams" None
  let app_ids = f "app_ids" "appIds" (Some "camelCase") false "Vec<String>" true 0 false false false
  let include_tools = f "include_tools" "includeTools" (Some "camelCase") false "bool" true 2 false false true
end

module App_server_protocol_protocol_v2_apps_app_tool_summary = struct
  let f = field_of "AppToolSummary" None
  let disabled_reason = f "disabled_reason" "disabledReason" (Some "camelCase") false "Option<String>" true 4 false false false
  let is_read_only = f "is_read_only" "isReadOnly" (Some "camelCase") false "bool" true 5 false false true
end

module App_server_protocol_protocol_v2_apps_connector_metadata = struct
  let f = field_of "ConnectorMetadata" None
  let icon_url = f "icon_url" "iconUrl" (Some "camelCase") false "Option<String>" true 3 false false false
  let icon_url_dark = f "icon_url_dark" "iconUrlDark" (Some "camelCase") false "Option<String>" true 4 false false false
  let distribution_channel = f "distribution_channel" "distributionChannel" (Some "camelCase") false "Option<String>" true 5 false false false
  let install_url = f "install_url" "installUrl" (Some "camelCase") false "Option<String>" true 6 false false false
  let plugin_display_names = f "plugin_display_names" "pluginDisplayNames" (Some "camelCase") false "Vec<String>" true 7 false false true
  let tool_summaries = f "tool_summaries" "toolSummaries" (Some "camelCase") false "Option<Vec<AppToolSummary>>" true 8 false false false
end

module App_server_protocol_protocol_v2_apps_apps_read_response = struct
  let f = field_of "AppsReadResponse" None
  let missing_app_ids = f "missing_app_ids" "missingAppIds" (Some "camelCase") false "Vec<String>" true 1 false false false
end

module App_server_protocol_protocol_v2_apps_app_summary = struct
  let f = field_of "AppSummary" None
  let install_url = f "install_url" "installUrl" (Some "camelCase") false "Option<String>" true 3 false false false
end

module App_server_protocol_protocol_v2_browser_use_config_browser_use_config = struct
  let f = field_of "BrowserUseConfig" None
  let allow_history_access = f "allow_history_access" "allow_history_access" (Some "snake_case") false "Option<bool>" true 0 false false false
  let default_origin_policy = f "default_origin_policy" "default_origin_policy" (Some "snake_case") false "Option<BrowserUseOriginPolicyConfig>" true 1 false false false
  let origins = f "origins" "origins" (Some "snake_case") false "Option<BTreeMap<String, BrowserUseOriginPolicyConfig>>" true 2 false false false
end

module App_server_protocol_protocol_v2_browser_use_config_browser_use_origin_policy_config = struct
  let f = field_of "BrowserUseOriginPolicyConfig" None
  let downloads = f "downloads" "downloads" (Some "snake_case") false "Option<AllowDenyRequirement>" true 1 false false false
  let uploads = f "uploads" "uploads" (Some "snake_case") false "Option<AllowDenyRequirement>" true 2 false false false
  let full_cdp_access = f "full_cdp_access" "full_cdp_access" (Some "snake_case") false "Option<AllowDenyRequirement>" true 3 false false false
end

module App_server_protocol_protocol_v2_computer_use_config_computer_use_config = struct
  let f = field_of "ComputerUseConfig" None
  let default_app_access = f "default_app_access" "default_app_access" (Some "snake_case") false "Option<AllowDenyRequirement>" true 0 false false false
end

module App_server_protocol_protocol_v2_computer_use_config_computer_use_macos_config = struct
  let f = field_of "ComputerUseMacosConfig" None
  let bundle_ids = f "bundle_ids" "bundle_ids" (Some "snake_case") false "Option<BTreeMap<String, AllowDenyRequirement>>" true 0 false false false
end

module App_server_protocol_protocol_v2_computer_use_config_computer_use_windows_config = struct
  let f = field_of "ComputerUseWindowsConfig" None
  let aumids = f "aumids" "aumids" (Some "snake_case") false "Option<BTreeMap<String, AllowDenyRequirement>>" true 0 false false false
  let exes = f "exes" "exes" (Some "snake_case") false "Option<Vec<ComputerUseWindowsExeConfig>>" true 1 false false false
end

module App_server_protocol_protocol_v2_computer_use_config_computer_use_windows_exe_config = struct
  let f = field_of "ComputerUseWindowsExeConfig" None
  let publisher_name = f "publisher_name" "publisher_name" (Some "snake_case") false "String" true 0 false false false
  let product_name = f "product_name" "product_name" (Some "snake_case") false "String" true 1 false false false
  let binary_name = f "binary_name" "binary_name" (Some "snake_case") false "Option<String>" true 2 false false false
end

module App_server_protocol_protocol_v2_config_config_layer_source_project = struct
  let f = field_of "ConfigLayerSource" (Some "Project")
  let dot_codex_folder = f "dot_codex_folder" "dotCodexFolder" (Some "camelCase") false "AbsolutePathBuf" false 0 false false false
end

module App_server_protocol_protocol_v2_config_apps_default_config = struct
  let f = field_of "AppsDefaultConfig" None
  let destructive_enabled = f "destructive_enabled" "destructive_enabled" (Some "snake_case") false "bool" true 2 false false true
  let open_world_enabled = f "open_world_enabled" "open_world_enabled" (Some "snake_case") false "bool" true 3 false false true
  let default_tools_approval_mode = f "default_tools_approval_mode" "default_tools_approval_mode" (Some "snake_case") false "Option<AppToolApproval>" true 4 false false false
end

module App_server_protocol_protocol_v2_config_app_link_config = struct
  let f = field_of "AppLinkConfig" None
  let default_tools_approval_mode = f "default_tools_approval_mode" "default_tools_approval_mode" (Some "snake_case") false "Option<AppToolApproval>" true 1 false false false
end

module App_server_protocol_protocol_v2_config_app_config = struct
  let f = field_of "AppConfig" None
  let omit_tools_from = f "omit_tools_from" "omit_tools_from" (Some "snake_case") false "Option<Vec<ToolExposureSurface>>" true 1 false false false
  let destructive_enabled = f "destructive_enabled" "destructive_enabled" (Some "snake_case") false "Option<bool>" true 3 false false false
  let open_world_enabled = f "open_world_enabled" "open_world_enabled" (Some "snake_case") false "Option<bool>" true 4 false false false
  let default_tools_approval_mode = f "default_tools_approval_mode" "default_tools_approval_mode" (Some "snake_case") false "Option<AppToolApproval>" true 5 false false false
  let default_tools_enabled = f "default_tools_enabled" "default_tools_enabled" (Some "snake_case") false "Option<bool>" true 6 false false false
end

module App_server_protocol_protocol_v2_config_config = struct
  let f = field_of "Config" None
  let review_model = f "review_model" "review_model" (Some "snake_case") false "Option<String>" true 1 false false false
  let model_auto_compact_token_limit_scope = f "model_auto_compact_token_limit_scope" "model_auto_compact_token_limit_scope" (Some "snake_case") false "Option<AutoCompactTokenLimitScope>" true 4 false false false
  let compact_prompt = f "compact_prompt" "compact_prompt" (Some "snake_case") false "Option<String>" true 16 false false false
  let analytics = f "analytics" "analytics" (Some "snake_case") false "Option<AnalyticsConfig>" true 21 false false false
  let desktop = f "desktop" "desktop" (Some "snake_case") false "Option<HashMap<String, JsonValue>>" true 25 false false false
end

module App_server_protocol_protocol_v2_config_config_layer = struct
  let f = field_of "ConfigLayer" None
  let disabled_reason = f "disabled_reason" "disabledReason" (Some "camelCase") false "Option<String>" true 3 false false false
end

module App_server_protocol_protocol_v2_config_overridden_metadata = struct
  let f = field_of "OverriddenMetadata" None
  let overriding_layer = f "overriding_layer" "overridingLayer" (Some "camelCase") false "ConfigLayerMetadata" true 1 false false false
  let effective_value = f "effective_value" "effectiveValue" (Some "camelCase") false "JsonValue" true 2 false false false
end

module App_server_protocol_protocol_v2_config_config_write_response = struct
  let f = field_of "ConfigWriteResponse" None
  let file_path = f "file_path" "filePath" (Some "camelCase") false "AbsolutePathBuf" true 2 false false false
end

module App_server_protocol_protocol_v2_config_config_read_response = struct
  let f = field_of "ConfigReadResponse" None
  let origins = f "origins" "origins" (Some "camelCase") false "HashMap<String, ConfigLayerMetadata>" true 1 false false false
  let layers = f "layers" "layers" (Some "camelCase") false "Option<Vec<ConfigLayer>>" true 2 false false false
end

module App_server_protocol_protocol_v2_config_config_requirements = struct
  let f = field_of "ConfigRequirements" None
  let allowed_login_methods = f "allowed_login_methods" "allowedLoginMethods" (Some "camelCase") false "Option<Vec<ForcedLoginMethod>>" true 3 false false false
  let cli_auth_credentials_store = f "cli_auth_credentials_store" "cliAuthCredentialsStore" (Some "camelCase") false "Option<CliAuthCredentialsStoreMode>" true 4 false false false
  let chatgpt_base_url = f "chatgpt_base_url" "chatgptBaseUrl" (Some "camelCase") false "Option<String>" true 5 false false false
  let additional_developer_instructions = f "additional_developer_instructions" "additionalDeveloperInstructions" (Some "camelCase") false "Option<String>" true 6 false false false
  let workspace_announcements = f "workspace_announcements" "workspaceAnnouncements" (Some "camelCase") false "Option<Vec<WorkspaceAnnouncement>>" true 7 false false false
  let allowed_approval_policies = f "allowed_approval_policies" "allowedApprovalPolicies" (Some "camelCase") false "Option<Vec<AskForApproval>>" true 8 false false false
  let allowed_approvals_reviewers = f "allowed_approvals_reviewers" "allowedApprovalsReviewers" (Some "camelCase") false "Option<Vec<ApprovalsReviewer>>" true 9 false false false
  let allowed_sandbox_modes = f "allowed_sandbox_modes" "allowedSandboxModes" (Some "camelCase") false "Option<Vec<SandboxMode>>" true 10 false false false
  let allowed_windows_sandbox_implementations = f "allowed_windows_sandbox_implementations" "allowedWindowsSandboxImplementations" (Some "camelCase") false "Option<Vec<WindowsSandboxImplementation>>" true 11 false false false
  let allowed_permission_profiles = f "allowed_permission_profiles" "allowedPermissionProfiles" (Some "camelCase") false "Option<BTreeMap<String, bool>>" true 12 false false false
  let default_permissions = f "default_permissions" "defaultPermissions" (Some "camelCase") false "Option<String>" true 13 false false false
  let allowed_web_search_modes = f "allowed_web_search_modes" "allowedWebSearchModes" (Some "camelCase") false "Option<Vec<WebSearchMode>>" true 14 false false false
  let allow_managed_hooks_only = f "allow_managed_hooks_only" "allowManagedHooksOnly" (Some "camelCase") false "Option<bool>" true 15 false false false
  let allow_browser_and_computer_use = f "allow_browser_and_computer_use" "allowBrowserAndComputerUse" (Some "camelCase") false "Option<bool>" true 16 false false false
  let allow_appshots = f "allow_appshots" "allowAppshots" (Some "camelCase") false "Option<bool>" true 17 false false false
  let allow_remote_control = f "allow_remote_control" "allowRemoteControl" (Some "camelCase") false "Option<bool>" true 18 false false false
  let allow_local = f "allow_local" "allowLocal" (Some "camelCase") false "bool" true 19 false false true
  let in_app_browser = f "in_app_browser" "inAppBrowser" (Some "camelCase") false "Option<InAppBrowserRequirements>" true 22 false false false
  let feature_requirements = f "feature_requirements" "featureRequirements" (Some "camelCase") false "Option<BTreeMap<String, bool>>" true 23 false false false
  let enforce_residency = f "enforce_residency" "enforceResidency" (Some "camelCase") false "Option<ResidencyRequirement>" true 25 false false false
  let application = f "application" "application" (Some "camelCase") false "Option<ApplicationRequirements>" true 27 false false false
  let model_catalog_json = f "model_catalog_json" "modelCatalogJson" (Some "camelCase") false "Option<PathUri>" true 32 false false false
  let check_for_update_on_startup = f "check_for_update_on_startup" "checkForUpdateOnStartup" (Some "camelCase") false "Option<bool>" true 33 false false false
  let allow_login_shell = f "allow_login_shell" "allowLoginShell" (Some "camelCase") false "Option<bool>" true 34 false false false
  let otel = f "otel" "otel" (Some "camelCase") false "Option<OtelRequirements>" true 36 false false false
end

module App_server_protocol_protocol_v2_config_workspace_announcement = struct
  let f = field_of "WorkspaceAnnouncement" None
  let button_label = f "button_label" "buttonLabel" (Some "camelCase") false "Option<String>" true 3 false false false
end

module App_server_protocol_protocol_v2_config_auto_review_requirements = struct
  let f = field_of "AutoReviewRequirements" None
  let required_on_models = f "required_on_models" "requiredOnModels" (Some "camelCase") false "Option<Vec<String>>" true 0 false false false
  let ignore_rules = f "ignore_rules" "ignoreRules" (Some "camelCase") false "Option<Vec<String>>" true 1 false false false
end

module App_server_protocol_protocol_v2_config_models_requirements = struct
  let f = field_of "ModelsRequirements" None
  let new_thread = f "new_thread" "newThread" (Some "camelCase") false "Option<NewThreadModelDefaults>" true 0 false false false
end

module App_server_protocol_protocol_v2_config_otel_requirements = struct
  let f = field_of "OtelRequirements" None
  let headers_helper = f "headers_helper" "headers_helper" (Some "snake_case") false "Option<String>" true 0 false false false
  let headers_helper_refresh_interval_ms = f "headers_helper_refresh_interval_ms" "headers_helper_refresh_interval_ms" (Some "snake_case") false "Option<NonZeroU64>" true 1 false false false
  let tool_result = f "tool_result" "tool_result" (Some "snake_case") false "Option<OtelToolResultLogConfig>" true 2 false false false
  let log_sse_deltas = f "log_sse_deltas" "log_sse_deltas" (Some "snake_case") false "Option<bool>" true 3 false false false
  let log_user_prompt = f "log_user_prompt" "log_user_prompt" (Some "snake_case") false "Option<bool>" true 4 false false false
  let log_agent_responses = f "log_agent_responses" "log_agent_responses" (Some "snake_case") false "Option<bool>" true 5 false false false
  let log_guardian_assessments = f "log_guardian_assessments" "log_guardian_assessments" (Some "snake_case") false "Option<bool>" true 6 false false false
  let exporter = f "exporter" "exporter" (Some "snake_case") false "Option<OtelExporter>" true 8 false false false
  let trace_exporter = f "trace_exporter" "trace_exporter" (Some "snake_case") false "Option<OtelExporter>" true 9 false false false
  let metrics_exporter = f "metrics_exporter" "metrics_exporter" (Some "snake_case") false "Option<OtelExporter>" true 10 false false false
  let span_attributes = f "span_attributes" "span_attributes" (Some "snake_case") false "Option<HashMap<String, String>>" true 11 false false false
  let resource_attributes = f "resource_attributes" "resource_attributes" (Some "snake_case") false "Option<HashMap<String, String>>" true 12 false false false
end

module App_server_protocol_protocol_v2_config_otel_exporter_otlp_http = struct
  let f = field_of "OtelExporter" (Some "OtlpHttp")
  let endpoint = f "endpoint" "endpoint" None false "String" false 0 false false false
  let tls = f "tls" "tls" None false "Option<OtelTlsConfig>" false 3 false false false
end

module App_server_protocol_protocol_v2_config_otel_exporter_otlp_grpc = struct
  let f = field_of "OtelExporter" (Some "OtlpGrpc")
  let endpoint = f "endpoint" "endpoint" None false "String" false 0 false false false
  let tls = f "tls" "tls" None false "Option<OtelTlsConfig>" false 2 false false false
end

module App_server_protocol_protocol_v2_config_otel_tls_config = struct
  let f = field_of "OtelTlsConfig" None
  let ca_certificate = f "ca_certificate" "ca-certificate" (Some "kebab-case") false "Option<PathBuf>" true 0 false false false
  let client_certificate = f "client_certificate" "client-certificate" (Some "kebab-case") false "Option<PathBuf>" true 1 false false false
  let client_private_key = f "client_private_key" "client-private-key" (Some "kebab-case") false "Option<PathBuf>" true 2 false false false
end

module App_server_protocol_protocol_v2_config_computer_use_requirements = struct
  let f = field_of "ComputerUseRequirements" None
  let allow_locked_computer_use = f "allow_locked_computer_use" "allowLockedComputerUse" (Some "camelCase") false "Option<bool>" true 0 false false false
  let allow_persistent_approval = f "allow_persistent_approval" "allowPersistentApproval" (Some "camelCase") false "Option<bool>" true 1 false false false
  let default_app_access = f "default_app_access" "defaultAppAccess" (Some "camelCase") false "Option<AllowDenyRequirement>" true 2 false false false
end

module App_server_protocol_protocol_v2_config_browser_use_requirements = struct
  let f = field_of "BrowserUseRequirements" None
  let allow_webmcp = f "allow_webmcp" "allowWebmcp" (Some "camelCase") false "Option<bool>" true 1 false false false
  let bypass_network_sandbox_policy = f "bypass_network_sandbox_policy" "bypassNetworkSandboxPolicy" (Some "camelCase") false "Option<bool>" true 2 false false false
  let allow_history_access = f "allow_history_access" "allowHistoryAccess" (Some "camelCase") false "Option<bool>" true 3 false false false
  let disable_auto_review = f "disable_auto_review" "disableAutoReview" (Some "camelCase") false "Option<bool>" true 4 false false false
  let allow_global_persistent_approval = f "allow_global_persistent_approval" "allowGlobalPersistentApproval" (Some "camelCase") false "Option<bool>" true 5 false false false
  let default_origin_policy = f "default_origin_policy" "defaultOriginPolicy" (Some "camelCase") false "Option<BrowserUseOriginPolicy>" true 6 false false false
  let origins = f "origins" "origins" (Some "camelCase") false "Option<BTreeMap<String, BrowserUseOriginPolicy>>" true 7 false false false
end

module App_server_protocol_protocol_v2_config_browser_use_extension_requirements = struct
  let f = field_of "BrowserUseExtensionRequirements" None
  let request_headers = f "request_headers" "requestHeaders" (Some "camelCase") false "Option<Vec<RequestHeader>>" true 0 false false false
end

module App_server_protocol_protocol_v2_config_browser_use_origin_policy = struct
  let f = field_of "BrowserUseOriginPolicy" None
  let downloads = f "downloads" "downloads" (Some "camelCase") false "Option<AllowDenyRequirement>" true 1 false false false
  let uploads = f "uploads" "uploads" (Some "camelCase") false "Option<AllowDenyRequirement>" true 2 false false false
  let full_cdp_access = f "full_cdp_access" "fullCdpAccess" (Some "camelCase") false "Option<AllowDenyRequirement>" true 3 false false false
  let persistent_approval = f "persistent_approval" "persistentApproval" (Some "camelCase") false "Option<bool>" true 5 false false false
  let access_approval_lifetime = f "access_approval_lifetime" "accessApprovalLifetime" (Some "camelCase") false "Option<BrowserUseAccessApprovalLifetime>" true 6 false false false
end

module App_server_protocol_protocol_v2_config_computer_use_macos_requirements = struct
  let f = field_of "ComputerUseMacosRequirements" None
  let bundle_ids = f "bundle_ids" "bundleIds" (Some "camelCase") false "Option<BTreeMap<String, AllowDenyRequirement>>" true 0 false false false
end

module App_server_protocol_protocol_v2_config_computer_use_windows_requirements = struct
  let f = field_of "ComputerUseWindowsRequirements" None
  let aumids = f "aumids" "aumids" (Some "camelCase") false "Option<BTreeMap<String, AllowDenyRequirement>>" true 0 false false false
  let exes = f "exes" "exes" (Some "camelCase") false "Option<Vec<ComputerUseWindowsExeRequirement>>" true 1 false false false
end

module App_server_protocol_protocol_v2_config_computer_use_windows_exe_requirement = struct
  let f = field_of "ComputerUseWindowsExeRequirement" None
  let publisher_name = f "publisher_name" "publisherName" (Some "camelCase") false "String" true 0 false false false
  let product_name = f "product_name" "productName" (Some "camelCase") false "String" true 1 false false false
  let binary_name = f "binary_name" "binaryName" (Some "camelCase") false "Option<String>" true 2 false false false
end

module App_server_protocol_protocol_v2_config_in_app_browser_requirements = struct
  let f = field_of "InAppBrowserRequirements" None
  let allow_external_browser_settings_import = f "allow_external_browser_settings_import" "allowExternalBrowserSettingsImport" (Some "camelCase") false "Option<bool>" true 0 false false false
end

module App_server_protocol_protocol_v2_config_managed_hooks_requirements = struct
  let f = field_of "ManagedHooksRequirements" None
  let managed_dir = f "managed_dir" "managedDir" (Some "camelCase") false "Option<PathBuf>" true 2 false false false
  let windows_managed_dir = f "windows_managed_dir" "windowsManagedDir" (Some "camelCase") false "Option<PathBuf>" true 3 false false false
end

module App_server_protocol_protocol_v2_config_configured_hook_handler_command = struct
  let f = field_of "ConfiguredHookHandler" (Some "Command")
  let async = f "async" "async" None false "bool" false 3 false false false
end

module App_server_protocol_protocol_v2_config_network_requirements = struct
  let f = field_of "NetworkRequirements" None
  let http_port = f "http_port" "httpPort" (Some "camelCase") false "Option<u16>" true 1 false false false
  let socks_port = f "socks_port" "socksPort" (Some "camelCase") false "Option<u16>" true 2 false false false
  let allow_upstream_proxy = f "allow_upstream_proxy" "allowUpstreamProxy" (Some "camelCase") false "Option<bool>" true 3 false false false
  let dangerously_allow_non_loopback_proxy = f "dangerously_allow_non_loopback_proxy" "dangerouslyAllowNonLoopbackProxy" (Some "camelCase") false "Option<bool>" true 4 false false false
  let dangerously_allow_all_unix_sockets = f "dangerously_allow_all_unix_sockets" "dangerouslyAllowAllUnixSockets" (Some "camelCase") false "Option<bool>" true 5 false false false
  let review_domains = f "review_domains" "reviewDomains" (Some "camelCase") false "Option<Vec<String>>" true 7 false false false
  let managed_allowed_domains_only = f "managed_allowed_domains_only" "managedAllowedDomainsOnly" (Some "camelCase") false "Option<bool>" true 8 false false false
  let denied_domains = f "denied_domains" "deniedDomains" (Some "camelCase") false "Option<Vec<String>>" true 10 false false false
  let unix_sockets = f "unix_sockets" "unixSockets" (Some "camelCase") false "Option<BTreeMap<String, NetworkUnixSocketPermission>>" true 11 false false false
  let allow_unix_sockets = f "allow_unix_sockets" "allowUnixSockets" (Some "camelCase") false "Option<Vec<String>>" true 12 false false false
  let allow_local_binding = f "allow_local_binding" "allowLocalBinding" (Some "camelCase") false "Option<bool>" true 13 false false false
end

module App_server_protocol_protocol_v2_config_config_requirements_read_response = struct
  let f = field_of "ConfigRequirementsReadResponse" None
  let supports_independent_speed_modes = f "supports_independent_speed_modes" "supportsIndependentSpeedModes" (Some "camelCase") false "Option<bool>" true 0 false false true
end

module App_server_protocol_protocol_v2_config_plugins_migration = struct
  let f = field_of "PluginsMigration" None
  let marketplace_name = f "marketplace_name" "marketplaceName" (Some "camelCase") true "String" true 0 false false false
  let plugin_names = f "plugin_names" "pluginNames" (Some "camelCase") true "Vec<String>" true 1 false false false
end

module App_server_protocol_protocol_v2_config_migration_details = struct
  let f = field_of "MigrationDetails" None
  let skills = f "skills" "skills" (Some "camelCase") false "Vec<SkillMigration>" true 1 false false true
  let subagents = f "subagents" "subagents" (Some "camelCase") false "Vec<SubagentMigration>" true 5 false false true
end

module App_server_protocol_protocol_v2_config_external_agent_config_detect_response = struct
  let f = field_of "ExternalAgentConfigDetectResponse" None
  let connectors = f "connectors" "connectors" (Some "camelCase") false "Vec<ExternalAgentDetectedConnectorCandidate>" true 1 false false true
end

module App_server_protocol_protocol_v2_config_external_agent_config_detect_params = struct
  let f = field_of "ExternalAgentConfigDetectParams" None
  let include_home = f "include_home" "includeHome" (Some "camelCase") false "bool" true 0 false false true
  let max_session_age_days = f "max_session_age_days" "maxSessionAgeDays" (Some "camelCase") false "Option<u32>" true 2 false false false
  let max_sessions = f "max_sessions" "maxSessions" (Some "camelCase") false "Option<u32>" true 3 false false false
  let migration_source = f "migration_source" "migrationSource" (Some "camelCase") false "Option<String>" true 5 false false false
end

module App_server_protocol_protocol_v2_config_external_agent_config_import_params = struct
  let f = field_of "ExternalAgentConfigImportParams" None
  let migration_items = f "migration_items" "migrationItems" (Some "camelCase") false "Vec<ExternalAgentConfigMigrationItem>" true 0 false false false
  let migration_source = f "migration_source" "migrationSource" (Some "camelCase") false "Option<String>" true 3 false false false
end

module App_server_protocol_protocol_v2_config_external_agent_config_import_item_type_failure = struct
  let f = field_of "ExternalAgentConfigImportItemTypeFailure" None
  let error_type = f "error_type" "errorType" (Some "camelCase") false "Option<String>" true 1 false false false
  let sub_error_type = f "sub_error_type" "subErrorType" (Some "camelCase") false "Option<String>" true 2 false false false
end

module App_server_protocol_protocol_v2_config_external_agent_config_import_history_record_params = struct
  let f = field_of "ExternalAgentConfigImportHistoryRecordParams" None
  let item_type_results = f "item_type_results" "itemTypeResults" (Some "camelCase") false "Vec<ExternalAgentConfigImportHistoryRecordTypeResultParams>" true 1 false false false
end

module App_server_protocol_protocol_v2_config_external_agent_config_import_histories_read_response = struct
  let f = field_of "ExternalAgentConfigImportHistoriesReadResponse" None
  let connectors = f "connectors" "connectors" (Some "camelCase") false "Vec<ExternalAgentImportedConnectorCandidate>" true 1 false false false
end

module App_server_protocol_protocol_v2_config_external_agent_imported_connector_candidate = struct
  let f = field_of "ExternalAgentImportedConnectorCandidate" None
  let session_count = f "session_count" "sessionCount" (Some "camelCase") false "u32" true 1 false false false
end

module App_server_protocol_protocol_v2_config_external_agent_detected_connector_candidate = struct
  let f = field_of "ExternalAgentDetectedConnectorCandidate" None
  let session_count = f "session_count" "sessionCount" (Some "camelCase") false "u32" true 1 false false false
end

module App_server_protocol_protocol_v2_config_external_agent_config_import_progress_notification = struct
  let f = field_of "ExternalAgentConfigImportProgressNotification" None
  let item_type_results = f "item_type_results" "itemTypeResults" (Some "camelCase") false "Vec<ExternalAgentConfigImportTypeResult>" true 1 false false false
end

module App_server_protocol_protocol_v2_config_external_agent_config_import_completed_notification = struct
  let f = field_of "ExternalAgentConfigImportCompletedNotification" None
  let item_type_results = f "item_type_results" "itemTypeResults" (Some "camelCase") false "Vec<ExternalAgentConfigImportTypeResult>" true 1 false false false
end

module App_server_protocol_protocol_v2_config_config_value_write_params = struct
  let f = field_of "ConfigValueWriteParams" None
  let key_path = f "key_path" "keyPath" (Some "camelCase") false "String" true 0 false false false
  let file_path = f "file_path" "filePath" (Some "camelCase") false "Option<String>" true 3 false false false
  let expected_version = f "expected_version" "expectedVersion" (Some "camelCase") false "Option<String>" true 4 false false false
end

module App_server_protocol_protocol_v2_config_config_batch_write_params = struct
  let f = field_of "ConfigBatchWriteParams" None
  let file_path = f "file_path" "filePath" (Some "camelCase") false "Option<String>" true 1 false false false
  let expected_version = f "expected_version" "expectedVersion" (Some "camelCase") false "Option<String>" true 2 false false false
  let reload_user_config = f "reload_user_config" "reloadUserConfig" (Some "camelCase") false "bool" true 3 false false true
end

module App_server_protocol_protocol_v2_config_config_edit = struct
  let f = field_of "ConfigEdit" None
  let key_path = f "key_path" "keyPath" (Some "camelCase") false "String" true 0 false false false
end

module App_server_protocol_protocol_v2_plugin_skills_list_params = struct
  let f = field_of "SkillsListParams" None
  let force_reload = f "force_reload" "forceReload" (Some "camelCase") false "bool" true 1 false false true
end

module App_server_protocol_protocol_v2_plugin_skills_extra_roots_set_params = struct
  let f = field_of "SkillsExtraRootsSetParams" None
  let extra_roots = f "extra_roots" "extraRoots" (Some "camelCase") false "Vec<AbsolutePathBuf>" true 0 false false false
end

module App_server_protocol_protocol_v2_plugin_marketplace_add_params = struct
  let f = field_of "MarketplaceAddParams" None
  let ref_name = f "ref_name" "refName" (Some "camelCase") false "Option<String>" true 1 false false false
  let sparse_paths = f "sparse_paths" "sparsePaths" (Some "camelCase") false "Option<Vec<String>>" true 2 false false false
end

module App_server_protocol_protocol_v2_plugin_marketplace_add_response = struct
  let f = field_of "MarketplaceAddResponse" None
  let marketplace_name = f "marketplace_name" "marketplaceName" (Some "camelCase") false "String" true 0 false false false
  let installed_root = f "installed_root" "installedRoot" (Some "camelCase") false "AbsolutePathBuf" true 1 false false false
  let already_added = f "already_added" "alreadyAdded" (Some "camelCase") false "bool" true 2 false false false
end

module App_server_protocol_protocol_v2_plugin_marketplace_remove_params = struct
  let f = field_of "MarketplaceRemoveParams" None
  let marketplace_name = f "marketplace_name" "marketplaceName" (Some "camelCase") false "String" true 0 false false false
end

module App_server_protocol_protocol_v2_plugin_marketplace_remove_response = struct
  let f = field_of "MarketplaceRemoveResponse" None
  let marketplace_name = f "marketplace_name" "marketplaceName" (Some "camelCase") false "String" true 0 false false false
  let installed_root = f "installed_root" "installedRoot" (Some "camelCase") false "Option<AbsolutePathBuf>" true 1 false false false
end

module App_server_protocol_protocol_v2_plugin_marketplace_upgrade_params = struct
  let f = field_of "MarketplaceUpgradeParams" None
  let marketplace_name = f "marketplace_name" "marketplaceName" (Some "camelCase") false "Option<String>" true 0 false false false
end

module App_server_protocol_protocol_v2_plugin_marketplace_upgrade_response = struct
  let f = field_of "MarketplaceUpgradeResponse" None
  let selected_marketplaces = f "selected_marketplaces" "selectedMarketplaces" (Some "camelCase") false "Vec<String>" true 0 false false false
  let upgraded_roots = f "upgraded_roots" "upgradedRoots" (Some "camelCase") false "Vec<AbsolutePathBuf>" true 1 false false false
end

module App_server_protocol_protocol_v2_plugin_marketplace_upgrade_error_info = struct
  let f = field_of "MarketplaceUpgradeErrorInfo" None
  let marketplace_name = f "marketplace_name" "marketplaceName" (Some "camelCase") false "String" true 0 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_list_params = struct
  let f = field_of "PluginListParams" None
  let marketplace_kinds = f "marketplace_kinds" "marketplaceKinds" (Some "camelCase") false "Option<Vec<PluginListMarketplaceKind>>" true 1 false false false
  let force_refetch = f "force_refetch" "forceRefetch" (Some "camelCase") false "bool" true 2 false false true
end

module App_server_protocol_protocol_v2_plugin_plugin_installed_params = struct
  let f = field_of "PluginInstalledParams" None
  let install_suggestion_plugin_names = f "install_suggestion_plugin_names" "installSuggestionPluginNames" (Some "camelCase") false "Option<Vec<String>>" true 1 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_list_response = struct
  let f = field_of "PluginListResponse" None
  let marketplaces = f "marketplaces" "marketplaces" (Some "camelCase") false "Vec<PluginMarketplaceEntry>" true 0 false false false
  let marketplace_load_errors = f "marketplace_load_errors" "marketplaceLoadErrors" (Some "camelCase") false "Vec<MarketplaceLoadErrorInfo>" true 1 false false true
  let featured_plugin_ids = f "featured_plugin_ids" "featuredPluginIds" (Some "camelCase") false "Vec<String>" true 2 false false true
end

module App_server_protocol_protocol_v2_plugin_plugin_installed_response = struct
  let f = field_of "PluginInstalledResponse" None
  let marketplaces = f "marketplaces" "marketplaces" (Some "camelCase") false "Vec<PluginMarketplaceEntry>" true 0 false false false
  let marketplace_load_errors = f "marketplace_load_errors" "marketplaceLoadErrors" (Some "camelCase") false "Vec<MarketplaceLoadErrorInfo>" true 1 false false true
end

module App_server_protocol_protocol_v2_plugin_plugin_reconcile_response = struct
  let f = field_of "PluginReconcileResponse" None
  let changed_plugins = f "changed_plugins" "changedPlugins" (Some "camelCase") false "Vec<PluginReconcileChangedPlugin>" true 0 false false false
  let failed_remote_plugin_ids = f "failed_remote_plugin_ids" "failedRemotePluginIds" (Some "camelCase") false "Vec<String>" true 1 false false false
  let failed_materialization_remote_plugin_ids = f "failed_materialization_remote_plugin_ids" "failedMaterializationRemotePluginIds" (Some "camelCase") false "Vec<String>" true 2 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_reconcile_changed_plugin = struct
  let f = field_of "PluginReconcileChangedPlugin" None
  let has_mcps = f "has_mcps" "hasMcps" (Some "camelCase") false "bool" true 1 false false false
  let has_apps = f "has_apps" "hasApps" (Some "camelCase") false "bool" true 2 false false false
  let has_hooks = f "has_hooks" "hasHooks" (Some "camelCase") false "bool" true 3 false false false
  let has_skills = f "has_skills" "hasSkills" (Some "camelCase") false "bool" true 4 false false false
end

module App_server_protocol_protocol_v2_plugin_marketplace_load_error_info = struct
  let f = field_of "MarketplaceLoadErrorInfo" None
  let marketplace_path = f "marketplace_path" "marketplacePath" (Some "camelCase") false "AbsolutePathBuf" true 0 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_read_params = struct
  let f = field_of "PluginReadParams" None
  let marketplace_path = f "marketplace_path" "marketplacePath" (Some "camelCase") false "Option<AbsolutePathBuf>" true 0 false false false
  let remote_marketplace_name = f "remote_marketplace_name" "remoteMarketplaceName" (Some "camelCase") false "Option<String>" true 1 false false false
  let plugin_name = f "plugin_name" "pluginName" (Some "camelCase") false "String" true 2 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_skill_read_params = struct
  let f = field_of "PluginSkillReadParams" None
  let remote_marketplace_name = f "remote_marketplace_name" "remoteMarketplaceName" (Some "camelCase") false "String" true 0 false false false
  let remote_plugin_id = f "remote_plugin_id" "remotePluginId" (Some "camelCase") false "String" true 1 false false false
  let skill_name = f "skill_name" "skillName" (Some "camelCase") false "String" true 2 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_share_save_params = struct
  let f = field_of "PluginShareSaveParams" None
  let plugin_path = f "plugin_path" "pluginPath" (Some "camelCase") false "AbsolutePathBuf" true 0 false false false
  let remote_plugin_id = f "remote_plugin_id" "remotePluginId" (Some "camelCase") false "Option<String>" true 1 false false false
  let discoverability = f "discoverability" "discoverability" (Some "camelCase") false "Option<PluginShareDiscoverability>" true 2 false false false
  let share_targets = f "share_targets" "shareTargets" (Some "camelCase") false "Option<Vec<PluginShareTarget>>" true 3 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_share_save_response = struct
  let f = field_of "PluginShareSaveResponse" None
  let remote_plugin_id = f "remote_plugin_id" "remotePluginId" (Some "camelCase") false "String" true 0 false false false
  let share_url = f "share_url" "shareUrl" (Some "camelCase") false "String" true 1 false false false
  let can_publish_to_workspace = f "can_publish_to_workspace" "canPublishToWorkspace" (Some "camelCase") false "Option<bool>" true 2 false false true
end

module App_server_protocol_protocol_v2_plugin_plugin_share_update_targets_params = struct
  let f = field_of "PluginShareUpdateTargetsParams" None
  let remote_plugin_id = f "remote_plugin_id" "remotePluginId" (Some "camelCase") false "String" true 0 false false false
  let discoverability = f "discoverability" "discoverability" (Some "camelCase") false "PluginShareUpdateDiscoverability" true 1 false false false
  let share_targets = f "share_targets" "shareTargets" (Some "camelCase") false "Vec<PluginShareTarget>" true 2 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_share_update_targets_response = struct
  let f = field_of "PluginShareUpdateTargetsResponse" None
  let principals = f "principals" "principals" (Some "camelCase") false "Vec<PluginSharePrincipal>" true 0 false false false
  let discoverability = f "discoverability" "discoverability" (Some "camelCase") false "PluginShareDiscoverability" true 1 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_share_checkout_params = struct
  let f = field_of "PluginShareCheckoutParams" None
  let remote_plugin_id = f "remote_plugin_id" "remotePluginId" (Some "camelCase") false "String" true 0 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_share_checkout_response = struct
  let f = field_of "PluginShareCheckoutResponse" None
  let remote_plugin_id = f "remote_plugin_id" "remotePluginId" (Some "camelCase") false "String" true 0 false false false
  let plugin_name = f "plugin_name" "pluginName" (Some "camelCase") false "String" true 2 false false false
  let plugin_path = f "plugin_path" "pluginPath" (Some "camelCase") false "AbsolutePathBuf" true 3 false false false
  let marketplace_name = f "marketplace_name" "marketplaceName" (Some "camelCase") false "String" true 4 false false false
  let marketplace_path = f "marketplace_path" "marketplacePath" (Some "camelCase") false "AbsolutePathBuf" true 5 false false false
  let remote_version = f "remote_version" "remoteVersion" (Some "camelCase") false "Option<String>" true 6 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_share_delete_params = struct
  let f = field_of "PluginShareDeleteParams" None
  let remote_plugin_id = f "remote_plugin_id" "remotePluginId" (Some "camelCase") false "String" true 0 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_share_list_item = struct
  let f = field_of "PluginShareListItem" None
  let local_plugin_path = f "local_plugin_path" "localPluginPath" (Some "camelCase") false "Option<AbsolutePathBuf>" true 1 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_share_target = struct
  let f = field_of "PluginShareTarget" None
  let principal_type = f "principal_type" "principalType" (Some "camelCase") false "PluginSharePrincipalType" true 0 false false false
  let principal_id = f "principal_id" "principalId" (Some "camelCase") false "String" true 1 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_share_principal = struct
  let f = field_of "PluginSharePrincipal" None
  let principal_type = f "principal_type" "principalType" (Some "camelCase") false "PluginSharePrincipalType" true 0 false false false
  let principal_id = f "principal_id" "principalId" (Some "camelCase") false "String" true 1 false false false
end

module App_server_protocol_protocol_v2_plugin_skill_metadata = struct
  let f = field_of "SkillMetadata" None
  let short_description = f "short_description" "shortDescription" (Some "camelCase") false "Option<String>" true 2 false false true
  let dependencies = f "dependencies" "dependencies" (Some "camelCase") false "Option<SkillDependencies>" true 4 false false true
end

module App_server_protocol_protocol_v2_plugin_skill_interface = struct
  let f = field_of "SkillInterface" None
  let short_description = f "short_description" "shortDescription" (Some "camelCase") false "Option<String>" true 1 false false false
  let icon_small = f "icon_small" "iconSmall" (Some "camelCase") false "Option<AbsolutePathBuf>" true 2 false false false
  let icon_large = f "icon_large" "iconLarge" (Some "camelCase") false "Option<AbsolutePathBuf>" true 3 false false false
  let icon_small_url = f "icon_small_url" "iconSmallUrl" (Some "camelCase") false "Option<String>" true 4 false false false
  let icon_large_url = f "icon_large_url" "iconLargeUrl" (Some "camelCase") false "Option<String>" true 5 false false false
  let brand_color = f "brand_color" "brandColor" (Some "camelCase") false "Option<String>" true 6 false false false
  let default_prompt = f "default_prompt" "defaultPrompt" (Some "camelCase") false "Option<String>" true 7 false false false
end

module App_server_protocol_protocol_v2_plugin_skills_list_entry = struct
  let f = field_of "SkillsListEntry" None
  let skills = f "skills" "skills" (Some "camelCase") false "Vec<SkillMetadata>" true 1 false false false
end

module App_server_protocol_protocol_v2_plugin_hooks_list_entry = struct
  let f = field_of "HooksListEntry" None
  let warnings = f "warnings" "warnings" (Some "camelCase") false "Vec<String>" true 2 false false false
end

module App_server_protocol_protocol_v2_plugin_hook_handler_metadata_command = struct
  let f = field_of "HookHandlerMetadata" (Some "Command")
  let async = f "async" "async" None false "bool" false 1 false false true
end

module App_server_protocol_protocol_v2_plugin_hook_metadata = struct
  let f = field_of "HookMetadata" None
  let event_name = f "event_name" "eventName" (Some "camelCase") false "HookEventName" true 1 false false false
  let handler = f "handler" "handler" (Some "camelCase") false "HookHandlerMetadata" true 2 false true false
  let display_order = f "display_order" "displayOrder" (Some "camelCase") false "i64" true 11 false false false
  let is_managed = f "is_managed" "isManaged" (Some "camelCase") false "bool" true 13 false false false
  let current_hash = f "current_hash" "currentHash" (Some "camelCase") false "String" true 14 false false false
  let trust_status = f "trust_status" "trustStatus" (Some "camelCase") false "HookTrustStatus" true 15 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_summary = struct
  let f = field_of "PluginSummary" None
  let remote_plugin_id = f "remote_plugin_id" "remotePluginId" (Some "camelCase") false "Option<String>" true 1 false false false
  let local_version = f "local_version" "localVersion" (Some "camelCase") false "Option<String>" true 3 false false true
  let share_context = f "share_context" "shareContext" (Some "camelCase") false "Option<PluginShareContext>" true 5 false false false
  let installed = f "installed" "installed" (Some "camelCase") false "bool" true 7 false false false
  let installed_at = f "installed_at" "installedAt" (Some "camelCase") false "Option<i64>" true 8 false false true
  let install_policy = f "install_policy" "installPolicy" (Some "camelCase") false "PluginInstallPolicy" true 10 false false false
  let install_policy_source = f "install_policy_source" "installPolicySource" (Some "camelCase") false "Option<PluginInstallPolicySource>" true 11 false false false
  let must_show_installation_interstitial = f "must_show_installation_interstitial" "mustShowInstallationInterstitial" (Some "camelCase") false "Option<bool>" true 12 false false true
  let auth_policy = f "auth_policy" "authPolicy" (Some "camelCase") false "PluginAuthPolicy" true 13 false false false
  let disabled_reason = f "disabled_reason" "disabledReason" (Some "camelCase") false "Option<PluginDisabledReason>" true 15 false false true
  let eligible_plan_types = f "eligible_plan_types" "eligiblePlanTypes" (Some "camelCase") false "Option<Vec<String>>" true 16 false false true
end

module App_server_protocol_protocol_v2_plugin_plugin_share_context = struct
  let f = field_of "PluginShareContext" None
  let remote_plugin_id = f "remote_plugin_id" "remotePluginId" (Some "camelCase") false "String" true 0 false false false
  let remote_version = f "remote_version" "remoteVersion" (Some "camelCase") false "Option<String>" true 1 false false true
  let discoverability = f "discoverability" "discoverability" (Some "camelCase") false "Option<PluginShareDiscoverability>" true 2 false false false
  let share_url = f "share_url" "shareUrl" (Some "camelCase") false "Option<String>" true 3 false false false
  let creator_account_user_id = f "creator_account_user_id" "creatorAccountUserId" (Some "camelCase") false "Option<String>" true 4 false false false
  let creator_name = f "creator_name" "creatorName" (Some "camelCase") false "Option<String>" true 5 false false false
  let share_principals = f "share_principals" "sharePrincipals" (Some "camelCase") false "Option<Vec<PluginSharePrincipal>>" true 6 false false false
  let can_publish_to_workspace = f "can_publish_to_workspace" "canPublishToWorkspace" (Some "camelCase") false "Option<bool>" true 7 false false true
end

module App_server_protocol_protocol_v2_plugin_plugin_detail = struct
  let f = field_of "PluginDetail" None
  let marketplace_name = f "marketplace_name" "marketplaceName" (Some "camelCase") false "String" true 0 false false false
  let marketplace_path = f "marketplace_path" "marketplacePath" (Some "camelCase") false "Option<AbsolutePathBuf>" true 1 false false false
  let share_url = f "share_url" "shareUrl" (Some "camelCase") false "Option<String>" true 3 false false false
  let skills = f "skills" "skills" (Some "camelCase") false "Vec<SkillSummary>" true 5 false false false
  let onboarding_skill = f "onboarding_skill" "onboardingSkill" (Some "camelCase") false "Option<SkillSummary>" true 6 false false true
  let app_templates = f "app_templates" "appTemplates" (Some "camelCase") false "Vec<AppTemplateSummary>" true 9 false false false
  let scheduled_tasks = f "scheduled_tasks" "scheduledTasks" (Some "camelCase") false "Option<Vec<ScheduledTaskSummary>>" true 11 false false false
end

module App_server_protocol_protocol_v2_plugin_scheduled_task_schedule_hourly = struct
  let f = field_of "ScheduledTaskSchedule" (Some "Hourly")
  let interval_hours = f "interval_hours" "intervalHours" (Some "camelCase") false "u32" false 0 false false false
end

module App_server_protocol_protocol_v2_plugin_app_template_summary = struct
  let f = field_of "AppTemplateSummary" None
  let template_id = f "template_id" "templateId" (Some "camelCase") false "String" true 0 false false false
  let canonical_connector_id = f "canonical_connector_id" "canonicalConnectorId" (Some "camelCase") false "Option<String>" true 4 false false false
  let logo_url = f "logo_url" "logoUrl" (Some "camelCase") false "Option<String>" true 5 false false false
  let logo_url_dark = f "logo_url_dark" "logoUrlDark" (Some "camelCase") false "Option<String>" true 6 false false false
  let materialized_app_ids = f "materialized_app_ids" "materializedAppIds" (Some "camelCase") false "Vec<String>" true 7 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_hook_summary = struct
  let f = field_of "PluginHookSummary" None
  let event_name = f "event_name" "eventName" (Some "camelCase") false "HookEventName" true 1 false false false
end

module App_server_protocol_protocol_v2_plugin_skill_summary = struct
  let f = field_of "SkillSummary" None
  let short_description = f "short_description" "shortDescription" (Some "camelCase") false "Option<String>" true 2 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_interface = struct
  let f = field_of "PluginInterface" None
  let short_description = f "short_description" "shortDescription" (Some "camelCase") false "Option<String>" true 1 false false false
  let long_description = f "long_description" "longDescription" (Some "camelCase") false "Option<String>" true 2 false false false
  let developer_name = f "developer_name" "developerName" (Some "camelCase") false "Option<String>" true 3 false false false
  let capabilities = f "capabilities" "capabilities" (Some "camelCase") false "Vec<String>" true 5 false false false
  let website_url = f "website_url" "websiteUrl" (Some "camelCase") false "Option<String>" true 6 false false false
  let privacy_policy_url = f "privacy_policy_url" "privacyPolicyUrl" (Some "camelCase") false "Option<String>" true 7 false false false
  let terms_of_service_url = f "terms_of_service_url" "termsOfServiceUrl" (Some "camelCase") false "Option<String>" true 8 false false false
  let default_prompt = f "default_prompt" "defaultPrompt" (Some "camelCase") false "Option<Vec<String>>" true 9 false false false
  let brand_color = f "brand_color" "brandColor" (Some "camelCase") false "Option<String>" true 10 false false false
  let composer_icon = f "composer_icon" "composerIcon" (Some "camelCase") false "Option<AbsolutePathBuf>" true 11 false false false
  let composer_icon_url = f "composer_icon_url" "composerIconUrl" (Some "camelCase") false "Option<String>" true 12 false false false
  let logo = f "logo" "logo" (Some "camelCase") false "Option<AbsolutePathBuf>" true 13 false false false
  let logo_dark = f "logo_dark" "logoDark" (Some "camelCase") false "Option<AbsolutePathBuf>" true 14 false false false
  let logo_url = f "logo_url" "logoUrl" (Some "camelCase") false "Option<String>" true 15 false false false
  let logo_url_dark = f "logo_url_dark" "logoUrlDark" (Some "camelCase") false "Option<String>" true 16 false false false
  let screenshots = f "screenshots" "screenshots" (Some "camelCase") false "Vec<AbsolutePathBuf>" true 17 false false false
  let screenshot_urls = f "screenshot_urls" "screenshotUrls" (Some "camelCase") false "Vec<String>" true 18 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_source_git = struct
  let f = field_of "PluginSource" (Some "Git")
  let ref_name = f "ref_name" "refName" (Some "camelCase") false "Option<String>" false 2 false false false
end

module App_server_protocol_protocol_v2_plugin_skills_config_write_response = struct
  let f = field_of "SkillsConfigWriteResponse" None
  let effective_enabled = f "effective_enabled" "effectiveEnabled" (Some "camelCase") false "bool" true 0 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_install_params = struct
  let f = field_of "PluginInstallParams" None
  let marketplace_path = f "marketplace_path" "marketplacePath" (Some "camelCase") false "Option<AbsolutePathBuf>" true 0 false false false
  let remote_marketplace_name = f "remote_marketplace_name" "remoteMarketplaceName" (Some "camelCase") false "Option<String>" true 1 false false false
  let install_attempt_id = f "install_attempt_id" "installAttemptId" (Some "camelCase") false "Option<String>" true 2 false false false
  let plugin_name = f "plugin_name" "pluginName" (Some "camelCase") false "String" true 3 false false false
end

module App_server_protocol_protocol_v2_plugin_plugin_install_response = struct
  let f = field_of "PluginInstallResponse" None
  let auth_policy = f "auth_policy" "authPolicy" (Some "camelCase") false "PluginAuthPolicy" true 0 false false false
  let apps_needing_auth = f "apps_needing_auth" "appsNeedingAuth" (Some "camelCase") false "Vec<AppSummary>" true 1 false false false
end

let all_descriptors =
  [
    App_server_protocol_protocol_v2_apps_apps_list_params.force_refetch;
    App_server_protocol_protocol_v2_apps_apps_installed_params.force_refresh;
    App_server_protocol_protocol_v2_apps_installed_app.runtime_name;
    App_server_protocol_protocol_v2_apps_installed_app.callable;
    App_server_protocol_protocol_v2_apps_app_branding.website;
    App_server_protocol_protocol_v2_apps_app_branding.privacy_policy;
    App_server_protocol_protocol_v2_apps_app_branding.terms_of_service;
    App_server_protocol_protocol_v2_apps_app_branding.is_discoverable_app;
    App_server_protocol_protocol_v2_apps_app_screenshot.user_prompt;
    App_server_protocol_protocol_v2_apps_app_metadata.sub_categories;
    App_server_protocol_protocol_v2_apps_app_metadata.seo_description;
    App_server_protocol_protocol_v2_apps_app_metadata.screenshots;
    App_server_protocol_protocol_v2_apps_app_metadata.version_id;
    App_server_protocol_protocol_v2_apps_app_metadata.version_notes;
    App_server_protocol_protocol_v2_apps_app_metadata.first_party_requires_install;
    App_server_protocol_protocol_v2_apps_app_metadata.show_in_composer_when_unlinked;
    App_server_protocol_protocol_v2_apps_app_info.logo_url;
    App_server_protocol_protocol_v2_apps_app_info.logo_url_dark;
    App_server_protocol_protocol_v2_apps_app_info.icon_assets;
    App_server_protocol_protocol_v2_apps_app_info.icon_dark_assets;
    App_server_protocol_protocol_v2_apps_app_info.distribution_channel;
    App_server_protocol_protocol_v2_apps_app_info.branding;
    App_server_protocol_protocol_v2_apps_app_info.install_url;
    App_server_protocol_protocol_v2_apps_app_info.is_accessible;
    App_server_protocol_protocol_v2_apps_app_info.plugin_display_names;
    App_server_protocol_protocol_v2_apps_apps_read_params.app_ids;
    App_server_protocol_protocol_v2_apps_apps_read_params.include_tools;
    App_server_protocol_protocol_v2_apps_app_tool_summary.disabled_reason;
    App_server_protocol_protocol_v2_apps_app_tool_summary.is_read_only;
    App_server_protocol_protocol_v2_apps_connector_metadata.icon_url;
    App_server_protocol_protocol_v2_apps_connector_metadata.icon_url_dark;
    App_server_protocol_protocol_v2_apps_connector_metadata.distribution_channel;
    App_server_protocol_protocol_v2_apps_connector_metadata.install_url;
    App_server_protocol_protocol_v2_apps_connector_metadata.plugin_display_names;
    App_server_protocol_protocol_v2_apps_connector_metadata.tool_summaries;
    App_server_protocol_protocol_v2_apps_apps_read_response.missing_app_ids;
    App_server_protocol_protocol_v2_apps_app_summary.install_url;
    App_server_protocol_protocol_v2_browser_use_config_browser_use_config.allow_history_access;
    App_server_protocol_protocol_v2_browser_use_config_browser_use_config.default_origin_policy;
    App_server_protocol_protocol_v2_browser_use_config_browser_use_config.origins;
    App_server_protocol_protocol_v2_browser_use_config_browser_use_origin_policy_config.downloads;
    App_server_protocol_protocol_v2_browser_use_config_browser_use_origin_policy_config.uploads;
    App_server_protocol_protocol_v2_browser_use_config_browser_use_origin_policy_config.full_cdp_access;
    App_server_protocol_protocol_v2_computer_use_config_computer_use_config.default_app_access;
    App_server_protocol_protocol_v2_computer_use_config_computer_use_macos_config.bundle_ids;
    App_server_protocol_protocol_v2_computer_use_config_computer_use_windows_config.aumids;
    App_server_protocol_protocol_v2_computer_use_config_computer_use_windows_config.exes;
    App_server_protocol_protocol_v2_computer_use_config_computer_use_windows_exe_config.publisher_name;
    App_server_protocol_protocol_v2_computer_use_config_computer_use_windows_exe_config.product_name;
    App_server_protocol_protocol_v2_computer_use_config_computer_use_windows_exe_config.binary_name;
    App_server_protocol_protocol_v2_config_config_layer_source_project.dot_codex_folder;
    App_server_protocol_protocol_v2_config_apps_default_config.destructive_enabled;
    App_server_protocol_protocol_v2_config_apps_default_config.open_world_enabled;
    App_server_protocol_protocol_v2_config_apps_default_config.default_tools_approval_mode;
    App_server_protocol_protocol_v2_config_app_link_config.default_tools_approval_mode;
    App_server_protocol_protocol_v2_config_app_config.omit_tools_from;
    App_server_protocol_protocol_v2_config_app_config.destructive_enabled;
    App_server_protocol_protocol_v2_config_app_config.open_world_enabled;
    App_server_protocol_protocol_v2_config_app_config.default_tools_approval_mode;
    App_server_protocol_protocol_v2_config_app_config.default_tools_enabled;
    App_server_protocol_protocol_v2_config_config.review_model;
    App_server_protocol_protocol_v2_config_config.model_auto_compact_token_limit_scope;
    App_server_protocol_protocol_v2_config_config.compact_prompt;
    App_server_protocol_protocol_v2_config_config.analytics;
    App_server_protocol_protocol_v2_config_config.desktop;
    App_server_protocol_protocol_v2_config_config_layer.disabled_reason;
    App_server_protocol_protocol_v2_config_overridden_metadata.overriding_layer;
    App_server_protocol_protocol_v2_config_overridden_metadata.effective_value;
    App_server_protocol_protocol_v2_config_config_write_response.file_path;
    App_server_protocol_protocol_v2_config_config_read_response.origins;
    App_server_protocol_protocol_v2_config_config_read_response.layers;
    App_server_protocol_protocol_v2_config_config_requirements.allowed_login_methods;
    App_server_protocol_protocol_v2_config_config_requirements.cli_auth_credentials_store;
    App_server_protocol_protocol_v2_config_config_requirements.chatgpt_base_url;
    App_server_protocol_protocol_v2_config_config_requirements.additional_developer_instructions;
    App_server_protocol_protocol_v2_config_config_requirements.workspace_announcements;
    App_server_protocol_protocol_v2_config_config_requirements.allowed_approval_policies;
    App_server_protocol_protocol_v2_config_config_requirements.allowed_approvals_reviewers;
    App_server_protocol_protocol_v2_config_config_requirements.allowed_sandbox_modes;
    App_server_protocol_protocol_v2_config_config_requirements.allowed_windows_sandbox_implementations;
    App_server_protocol_protocol_v2_config_config_requirements.allowed_permission_profiles;
    App_server_protocol_protocol_v2_config_config_requirements.default_permissions;
    App_server_protocol_protocol_v2_config_config_requirements.allowed_web_search_modes;
    App_server_protocol_protocol_v2_config_config_requirements.allow_managed_hooks_only;
    App_server_protocol_protocol_v2_config_config_requirements.allow_browser_and_computer_use;
    App_server_protocol_protocol_v2_config_config_requirements.allow_appshots;
    App_server_protocol_protocol_v2_config_config_requirements.allow_remote_control;
    App_server_protocol_protocol_v2_config_config_requirements.allow_local;
    App_server_protocol_protocol_v2_config_config_requirements.in_app_browser;
    App_server_protocol_protocol_v2_config_config_requirements.feature_requirements;
    App_server_protocol_protocol_v2_config_config_requirements.enforce_residency;
    App_server_protocol_protocol_v2_config_config_requirements.application;
    App_server_protocol_protocol_v2_config_config_requirements.model_catalog_json;
    App_server_protocol_protocol_v2_config_config_requirements.check_for_update_on_startup;
    App_server_protocol_protocol_v2_config_config_requirements.allow_login_shell;
    App_server_protocol_protocol_v2_config_config_requirements.otel;
    App_server_protocol_protocol_v2_config_workspace_announcement.button_label;
    App_server_protocol_protocol_v2_config_auto_review_requirements.required_on_models;
    App_server_protocol_protocol_v2_config_auto_review_requirements.ignore_rules;
    App_server_protocol_protocol_v2_config_models_requirements.new_thread;
    App_server_protocol_protocol_v2_config_otel_requirements.headers_helper;
    App_server_protocol_protocol_v2_config_otel_requirements.headers_helper_refresh_interval_ms;
    App_server_protocol_protocol_v2_config_otel_requirements.tool_result;
    App_server_protocol_protocol_v2_config_otel_requirements.log_sse_deltas;
    App_server_protocol_protocol_v2_config_otel_requirements.log_user_prompt;
    App_server_protocol_protocol_v2_config_otel_requirements.log_agent_responses;
    App_server_protocol_protocol_v2_config_otel_requirements.log_guardian_assessments;
    App_server_protocol_protocol_v2_config_otel_requirements.exporter;
    App_server_protocol_protocol_v2_config_otel_requirements.trace_exporter;
    App_server_protocol_protocol_v2_config_otel_requirements.metrics_exporter;
    App_server_protocol_protocol_v2_config_otel_requirements.span_attributes;
    App_server_protocol_protocol_v2_config_otel_requirements.resource_attributes;
    App_server_protocol_protocol_v2_config_otel_exporter_otlp_http.endpoint;
    App_server_protocol_protocol_v2_config_otel_exporter_otlp_http.tls;
    App_server_protocol_protocol_v2_config_otel_exporter_otlp_grpc.endpoint;
    App_server_protocol_protocol_v2_config_otel_exporter_otlp_grpc.tls;
    App_server_protocol_protocol_v2_config_otel_tls_config.ca_certificate;
    App_server_protocol_protocol_v2_config_otel_tls_config.client_certificate;
    App_server_protocol_protocol_v2_config_otel_tls_config.client_private_key;
    App_server_protocol_protocol_v2_config_computer_use_requirements.allow_locked_computer_use;
    App_server_protocol_protocol_v2_config_computer_use_requirements.allow_persistent_approval;
    App_server_protocol_protocol_v2_config_computer_use_requirements.default_app_access;
    App_server_protocol_protocol_v2_config_browser_use_requirements.allow_webmcp;
    App_server_protocol_protocol_v2_config_browser_use_requirements.bypass_network_sandbox_policy;
    App_server_protocol_protocol_v2_config_browser_use_requirements.allow_history_access;
    App_server_protocol_protocol_v2_config_browser_use_requirements.disable_auto_review;
    App_server_protocol_protocol_v2_config_browser_use_requirements.allow_global_persistent_approval;
    App_server_protocol_protocol_v2_config_browser_use_requirements.default_origin_policy;
    App_server_protocol_protocol_v2_config_browser_use_requirements.origins;
    App_server_protocol_protocol_v2_config_browser_use_extension_requirements.request_headers;
    App_server_protocol_protocol_v2_config_browser_use_origin_policy.downloads;
    App_server_protocol_protocol_v2_config_browser_use_origin_policy.uploads;
    App_server_protocol_protocol_v2_config_browser_use_origin_policy.full_cdp_access;
    App_server_protocol_protocol_v2_config_browser_use_origin_policy.persistent_approval;
    App_server_protocol_protocol_v2_config_browser_use_origin_policy.access_approval_lifetime;
    App_server_protocol_protocol_v2_config_computer_use_macos_requirements.bundle_ids;
    App_server_protocol_protocol_v2_config_computer_use_windows_requirements.aumids;
    App_server_protocol_protocol_v2_config_computer_use_windows_requirements.exes;
    App_server_protocol_protocol_v2_config_computer_use_windows_exe_requirement.publisher_name;
    App_server_protocol_protocol_v2_config_computer_use_windows_exe_requirement.product_name;
    App_server_protocol_protocol_v2_config_computer_use_windows_exe_requirement.binary_name;
    App_server_protocol_protocol_v2_config_in_app_browser_requirements.allow_external_browser_settings_import;
    App_server_protocol_protocol_v2_config_managed_hooks_requirements.managed_dir;
    App_server_protocol_protocol_v2_config_managed_hooks_requirements.windows_managed_dir;
    App_server_protocol_protocol_v2_config_configured_hook_handler_command.async;
    App_server_protocol_protocol_v2_config_network_requirements.http_port;
    App_server_protocol_protocol_v2_config_network_requirements.socks_port;
    App_server_protocol_protocol_v2_config_network_requirements.allow_upstream_proxy;
    App_server_protocol_protocol_v2_config_network_requirements.dangerously_allow_non_loopback_proxy;
    App_server_protocol_protocol_v2_config_network_requirements.dangerously_allow_all_unix_sockets;
    App_server_protocol_protocol_v2_config_network_requirements.review_domains;
    App_server_protocol_protocol_v2_config_network_requirements.managed_allowed_domains_only;
    App_server_protocol_protocol_v2_config_network_requirements.denied_domains;
    App_server_protocol_protocol_v2_config_network_requirements.unix_sockets;
    App_server_protocol_protocol_v2_config_network_requirements.allow_unix_sockets;
    App_server_protocol_protocol_v2_config_network_requirements.allow_local_binding;
    App_server_protocol_protocol_v2_config_config_requirements_read_response.supports_independent_speed_modes;
    App_server_protocol_protocol_v2_config_plugins_migration.marketplace_name;
    App_server_protocol_protocol_v2_config_plugins_migration.plugin_names;
    App_server_protocol_protocol_v2_config_migration_details.skills;
    App_server_protocol_protocol_v2_config_migration_details.subagents;
    App_server_protocol_protocol_v2_config_external_agent_config_detect_response.connectors;
    App_server_protocol_protocol_v2_config_external_agent_config_detect_params.include_home;
    App_server_protocol_protocol_v2_config_external_agent_config_detect_params.max_session_age_days;
    App_server_protocol_protocol_v2_config_external_agent_config_detect_params.max_sessions;
    App_server_protocol_protocol_v2_config_external_agent_config_detect_params.migration_source;
    App_server_protocol_protocol_v2_config_external_agent_config_import_params.migration_items;
    App_server_protocol_protocol_v2_config_external_agent_config_import_params.migration_source;
    App_server_protocol_protocol_v2_config_external_agent_config_import_item_type_failure.error_type;
    App_server_protocol_protocol_v2_config_external_agent_config_import_item_type_failure.sub_error_type;
    App_server_protocol_protocol_v2_config_external_agent_config_import_history_record_params.item_type_results;
    App_server_protocol_protocol_v2_config_external_agent_config_import_histories_read_response.connectors;
    App_server_protocol_protocol_v2_config_external_agent_imported_connector_candidate.session_count;
    App_server_protocol_protocol_v2_config_external_agent_detected_connector_candidate.session_count;
    App_server_protocol_protocol_v2_config_external_agent_config_import_progress_notification.item_type_results;
    App_server_protocol_protocol_v2_config_external_agent_config_import_completed_notification.item_type_results;
    App_server_protocol_protocol_v2_config_config_value_write_params.key_path;
    App_server_protocol_protocol_v2_config_config_value_write_params.file_path;
    App_server_protocol_protocol_v2_config_config_value_write_params.expected_version;
    App_server_protocol_protocol_v2_config_config_batch_write_params.file_path;
    App_server_protocol_protocol_v2_config_config_batch_write_params.expected_version;
    App_server_protocol_protocol_v2_config_config_batch_write_params.reload_user_config;
    App_server_protocol_protocol_v2_config_config_edit.key_path;
    App_server_protocol_protocol_v2_plugin_skills_list_params.force_reload;
    App_server_protocol_protocol_v2_plugin_skills_extra_roots_set_params.extra_roots;
    App_server_protocol_protocol_v2_plugin_marketplace_add_params.ref_name;
    App_server_protocol_protocol_v2_plugin_marketplace_add_params.sparse_paths;
    App_server_protocol_protocol_v2_plugin_marketplace_add_response.marketplace_name;
    App_server_protocol_protocol_v2_plugin_marketplace_add_response.installed_root;
    App_server_protocol_protocol_v2_plugin_marketplace_add_response.already_added;
    App_server_protocol_protocol_v2_plugin_marketplace_remove_params.marketplace_name;
    App_server_protocol_protocol_v2_plugin_marketplace_remove_response.marketplace_name;
    App_server_protocol_protocol_v2_plugin_marketplace_remove_response.installed_root;
    App_server_protocol_protocol_v2_plugin_marketplace_upgrade_params.marketplace_name;
    App_server_protocol_protocol_v2_plugin_marketplace_upgrade_response.selected_marketplaces;
    App_server_protocol_protocol_v2_plugin_marketplace_upgrade_response.upgraded_roots;
    App_server_protocol_protocol_v2_plugin_marketplace_upgrade_error_info.marketplace_name;
    App_server_protocol_protocol_v2_plugin_plugin_list_params.marketplace_kinds;
    App_server_protocol_protocol_v2_plugin_plugin_list_params.force_refetch;
    App_server_protocol_protocol_v2_plugin_plugin_installed_params.install_suggestion_plugin_names;
    App_server_protocol_protocol_v2_plugin_plugin_list_response.marketplaces;
    App_server_protocol_protocol_v2_plugin_plugin_list_response.marketplace_load_errors;
    App_server_protocol_protocol_v2_plugin_plugin_list_response.featured_plugin_ids;
    App_server_protocol_protocol_v2_plugin_plugin_installed_response.marketplaces;
    App_server_protocol_protocol_v2_plugin_plugin_installed_response.marketplace_load_errors;
    App_server_protocol_protocol_v2_plugin_plugin_reconcile_response.changed_plugins;
    App_server_protocol_protocol_v2_plugin_plugin_reconcile_response.failed_remote_plugin_ids;
    App_server_protocol_protocol_v2_plugin_plugin_reconcile_response.failed_materialization_remote_plugin_ids;
    App_server_protocol_protocol_v2_plugin_plugin_reconcile_changed_plugin.has_mcps;
    App_server_protocol_protocol_v2_plugin_plugin_reconcile_changed_plugin.has_apps;
    App_server_protocol_protocol_v2_plugin_plugin_reconcile_changed_plugin.has_hooks;
    App_server_protocol_protocol_v2_plugin_plugin_reconcile_changed_plugin.has_skills;
    App_server_protocol_protocol_v2_plugin_marketplace_load_error_info.marketplace_path;
    App_server_protocol_protocol_v2_plugin_plugin_read_params.marketplace_path;
    App_server_protocol_protocol_v2_plugin_plugin_read_params.remote_marketplace_name;
    App_server_protocol_protocol_v2_plugin_plugin_read_params.plugin_name;
    App_server_protocol_protocol_v2_plugin_plugin_skill_read_params.remote_marketplace_name;
    App_server_protocol_protocol_v2_plugin_plugin_skill_read_params.remote_plugin_id;
    App_server_protocol_protocol_v2_plugin_plugin_skill_read_params.skill_name;
    App_server_protocol_protocol_v2_plugin_plugin_share_save_params.plugin_path;
    App_server_protocol_protocol_v2_plugin_plugin_share_save_params.remote_plugin_id;
    App_server_protocol_protocol_v2_plugin_plugin_share_save_params.discoverability;
    App_server_protocol_protocol_v2_plugin_plugin_share_save_params.share_targets;
    App_server_protocol_protocol_v2_plugin_plugin_share_save_response.remote_plugin_id;
    App_server_protocol_protocol_v2_plugin_plugin_share_save_response.share_url;
    App_server_protocol_protocol_v2_plugin_plugin_share_save_response.can_publish_to_workspace;
    App_server_protocol_protocol_v2_plugin_plugin_share_update_targets_params.remote_plugin_id;
    App_server_protocol_protocol_v2_plugin_plugin_share_update_targets_params.discoverability;
    App_server_protocol_protocol_v2_plugin_plugin_share_update_targets_params.share_targets;
    App_server_protocol_protocol_v2_plugin_plugin_share_update_targets_response.principals;
    App_server_protocol_protocol_v2_plugin_plugin_share_update_targets_response.discoverability;
    App_server_protocol_protocol_v2_plugin_plugin_share_checkout_params.remote_plugin_id;
    App_server_protocol_protocol_v2_plugin_plugin_share_checkout_response.remote_plugin_id;
    App_server_protocol_protocol_v2_plugin_plugin_share_checkout_response.plugin_name;
    App_server_protocol_protocol_v2_plugin_plugin_share_checkout_response.plugin_path;
    App_server_protocol_protocol_v2_plugin_plugin_share_checkout_response.marketplace_name;
    App_server_protocol_protocol_v2_plugin_plugin_share_checkout_response.marketplace_path;
    App_server_protocol_protocol_v2_plugin_plugin_share_checkout_response.remote_version;
    App_server_protocol_protocol_v2_plugin_plugin_share_delete_params.remote_plugin_id;
    App_server_protocol_protocol_v2_plugin_plugin_share_list_item.local_plugin_path;
    App_server_protocol_protocol_v2_plugin_plugin_share_target.principal_type;
    App_server_protocol_protocol_v2_plugin_plugin_share_target.principal_id;
    App_server_protocol_protocol_v2_plugin_plugin_share_principal.principal_type;
    App_server_protocol_protocol_v2_plugin_plugin_share_principal.principal_id;
    App_server_protocol_protocol_v2_plugin_skill_metadata.short_description;
    App_server_protocol_protocol_v2_plugin_skill_metadata.dependencies;
    App_server_protocol_protocol_v2_plugin_skill_interface.short_description;
    App_server_protocol_protocol_v2_plugin_skill_interface.icon_small;
    App_server_protocol_protocol_v2_plugin_skill_interface.icon_large;
    App_server_protocol_protocol_v2_plugin_skill_interface.icon_small_url;
    App_server_protocol_protocol_v2_plugin_skill_interface.icon_large_url;
    App_server_protocol_protocol_v2_plugin_skill_interface.brand_color;
    App_server_protocol_protocol_v2_plugin_skill_interface.default_prompt;
    App_server_protocol_protocol_v2_plugin_skills_list_entry.skills;
    App_server_protocol_protocol_v2_plugin_hooks_list_entry.warnings;
    App_server_protocol_protocol_v2_plugin_hook_handler_metadata_command.async;
    App_server_protocol_protocol_v2_plugin_hook_metadata.event_name;
    App_server_protocol_protocol_v2_plugin_hook_metadata.handler;
    App_server_protocol_protocol_v2_plugin_hook_metadata.display_order;
    App_server_protocol_protocol_v2_plugin_hook_metadata.is_managed;
    App_server_protocol_protocol_v2_plugin_hook_metadata.current_hash;
    App_server_protocol_protocol_v2_plugin_hook_metadata.trust_status;
    App_server_protocol_protocol_v2_plugin_plugin_summary.remote_plugin_id;
    App_server_protocol_protocol_v2_plugin_plugin_summary.local_version;
    App_server_protocol_protocol_v2_plugin_plugin_summary.share_context;
    App_server_protocol_protocol_v2_plugin_plugin_summary.installed;
    App_server_protocol_protocol_v2_plugin_plugin_summary.installed_at;
    App_server_protocol_protocol_v2_plugin_plugin_summary.install_policy;
    App_server_protocol_protocol_v2_plugin_plugin_summary.install_policy_source;
    App_server_protocol_protocol_v2_plugin_plugin_summary.must_show_installation_interstitial;
    App_server_protocol_protocol_v2_plugin_plugin_summary.auth_policy;
    App_server_protocol_protocol_v2_plugin_plugin_summary.disabled_reason;
    App_server_protocol_protocol_v2_plugin_plugin_summary.eligible_plan_types;
    App_server_protocol_protocol_v2_plugin_plugin_share_context.remote_plugin_id;
    App_server_protocol_protocol_v2_plugin_plugin_share_context.remote_version;
    App_server_protocol_protocol_v2_plugin_plugin_share_context.discoverability;
    App_server_protocol_protocol_v2_plugin_plugin_share_context.share_url;
    App_server_protocol_protocol_v2_plugin_plugin_share_context.creator_account_user_id;
    App_server_protocol_protocol_v2_plugin_plugin_share_context.creator_name;
    App_server_protocol_protocol_v2_plugin_plugin_share_context.share_principals;
    App_server_protocol_protocol_v2_plugin_plugin_share_context.can_publish_to_workspace;
    App_server_protocol_protocol_v2_plugin_plugin_detail.marketplace_name;
    App_server_protocol_protocol_v2_plugin_plugin_detail.marketplace_path;
    App_server_protocol_protocol_v2_plugin_plugin_detail.share_url;
    App_server_protocol_protocol_v2_plugin_plugin_detail.skills;
    App_server_protocol_protocol_v2_plugin_plugin_detail.onboarding_skill;
    App_server_protocol_protocol_v2_plugin_plugin_detail.app_templates;
    App_server_protocol_protocol_v2_plugin_plugin_detail.scheduled_tasks;
    App_server_protocol_protocol_v2_plugin_scheduled_task_schedule_hourly.interval_hours;
    App_server_protocol_protocol_v2_plugin_app_template_summary.template_id;
    App_server_protocol_protocol_v2_plugin_app_template_summary.canonical_connector_id;
    App_server_protocol_protocol_v2_plugin_app_template_summary.logo_url;
    App_server_protocol_protocol_v2_plugin_app_template_summary.logo_url_dark;
    App_server_protocol_protocol_v2_plugin_app_template_summary.materialized_app_ids;
    App_server_protocol_protocol_v2_plugin_plugin_hook_summary.event_name;
    App_server_protocol_protocol_v2_plugin_skill_summary.short_description;
    App_server_protocol_protocol_v2_plugin_plugin_interface.short_description;
    App_server_protocol_protocol_v2_plugin_plugin_interface.long_description;
    App_server_protocol_protocol_v2_plugin_plugin_interface.developer_name;
    App_server_protocol_protocol_v2_plugin_plugin_interface.capabilities;
    App_server_protocol_protocol_v2_plugin_plugin_interface.website_url;
    App_server_protocol_protocol_v2_plugin_plugin_interface.privacy_policy_url;
    App_server_protocol_protocol_v2_plugin_plugin_interface.terms_of_service_url;
    App_server_protocol_protocol_v2_plugin_plugin_interface.default_prompt;
    App_server_protocol_protocol_v2_plugin_plugin_interface.brand_color;
    App_server_protocol_protocol_v2_plugin_plugin_interface.composer_icon;
    App_server_protocol_protocol_v2_plugin_plugin_interface.composer_icon_url;
    App_server_protocol_protocol_v2_plugin_plugin_interface.logo;
    App_server_protocol_protocol_v2_plugin_plugin_interface.logo_dark;
    App_server_protocol_protocol_v2_plugin_plugin_interface.logo_url;
    App_server_protocol_protocol_v2_plugin_plugin_interface.logo_url_dark;
    App_server_protocol_protocol_v2_plugin_plugin_interface.screenshots;
    App_server_protocol_protocol_v2_plugin_plugin_interface.screenshot_urls;
    App_server_protocol_protocol_v2_plugin_plugin_source_git.ref_name;
    App_server_protocol_protocol_v2_plugin_skills_config_write_response.effective_enabled;
    App_server_protocol_protocol_v2_plugin_plugin_install_params.marketplace_path;
    App_server_protocol_protocol_v2_plugin_plugin_install_params.remote_marketplace_name;
    App_server_protocol_protocol_v2_plugin_plugin_install_params.install_attempt_id;
    App_server_protocol_protocol_v2_plugin_plugin_install_params.plugin_name;
    App_server_protocol_protocol_v2_plugin_plugin_install_response.auth_policy;
    App_server_protocol_protocol_v2_plugin_plugin_install_response.apps_needing_auth;
  ]

let checks =
  [
    ( "descriptor count and wire-engine consistency",
      List.length all_descriptors = 321
      && List.for_all S.descriptor_wire_consistent all_descriptors );
  ]

let check_count = List.length checks
