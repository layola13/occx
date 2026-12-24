(* codex status card permissions limits checks: body transcription.
   Upstream: status card snapshot/permissions/limits tests
   at 52baeae (48 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: inputs, keys, widths,
   snapshot names and asserted text/styles follow
   upstream; executable semantic pins for the
   pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty
   shapes registered only, no replacement. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/status/tests.rs ---- *)

(* src/status/tests.rs:62 *)
let stale_monthly_limit_marks_fresh_rolling_snapshot_stale () =
  scenario
    [ Setup "let now = Local::now();";
      Setup "let snapshot = RateLimitSnapshotDisplay { limit_id: \"codex\".to_string(), \
            limit_name: \"codex\".to_string(), normal_model_slug: None, captured_at: \
            now, primary: Some(RateLimitWindowDisplay { captured_at: now, used_percent: \
            20.0, resets_at_unix: None, resets_at: Some(\"soon\".to_string()), \
            window_minutes: Some(300), }), s...";
      Check "assert!(matches!( compose_rate_limit_data_many(&[snapshot], now), \
            StatusRateLimitData::Stale(_) ));" ]

(* src/status/tests.rs:94 *)
let app_server_workspace_write_profile () =
  scenario
    [ Act "PermissionProfile::Managed { network: if network_enabled { \
            NetworkSandboxPolicy::Enabled } else { NetworkSandboxPolicy::Restricted }, \
            file_system: ManagedFileSystemPermissions::Restricted { entries: vec![ \
            FileSystemSandboxEntry { path: FileSystemPath::Special { value: \
            FileSystemSpecialPath::Root, }, access: FileSyst..." ]

(* src/status/tests.rs:137 *)
let test_config () =
  scenario
    [ Setup "let mut config = ConfigBuilder::default() \
            .codex_home(temp_home.path().to_path_buf()) \
            .loader_overrides(LoaderOverrides::without_managed_config_for_tests()) \
            .build() .await .expect(\"load config\");";
      Act "config.approvals_reviewer = ApprovalsReviewer::User;";
      Act "config .permissions .set_permission_profile(app_server_workspace_write_profil \
            e( /*network_enabled*/ true, )) .expect(\"set permission profile\");";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Act "config" ]

(* src/status/tests.rs:155 *)
let set_workspace_cwd () =
  scenario
    [ Act "config.cwd = cwd.clone();";
      Act "config.workspace_roots = vec![cwd];";
      Act "config .permissions .set_workspace_roots(config.workspace_roots.clone());" ]

(* src/status/tests.rs:163 *)
let test_status_account_display () =
  scenario
    [ Act "None" ]

(* src/status/tests.rs:167 *)
let token_info_for () =
  scenario
    [ Setup "let context_window = construct_model_info_offline_for_tests(model_slug, \
            &config.to_models_manager_config()) .context_window;";
      Act "TokenUsageInfo { total_token_usage: usage.clone(), last_token_usage: \
            usage.clone(), model_context_window: context_window, }" ]

(* src/status/tests.rs:190 *)
let sanitize_directory () =
  scenario
    [ Act "lines .into_iter() .map(|line| { if let Some((prefix, value)) = \
            line.split_once(\"Directory:\") { let padding = &value[..value.len() - \
            value.trim_start().len()]; format!(\"{prefix}Directory:{padding}[[workspace] \
            ]\") } else { line } }) .collect()" ]

(* src/status/tests.rs:204 *)
let reset_at_from () =
  scenario
    [ Act "(*captured_at + ChronoDuration::seconds(seconds)) .with_timezone(&Utc) \
            .timestamp()" ]

(* src/status/tests.rs:210 *)
let permissions_text_for () =
  scenario
    [ Act "permissions_text_for_width(config, /*width*/ 80)" ]

(* src/status/tests.rs:214 *)
let permissions_text_for_width () =
  scenario
    [ Setup "let usage = TokenUsage::default();";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 1, 2, 3, 4, 5) \
            .single() .expect(\"timestamp\");";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let composite = new_status_output( config, \
            test_status_account_display().as_ref(), /*token_info*/ None, &usage, &None, \
            /*thread_name*/ None, /*forked_from*/ None, /*rate_limits*/ None, \
            /*quota_plan*/ None, captured_at, &model_slug, /*collaboration_mode*/ None, \
            /*reasoning_effort_override*/ None, );";
      Act "render_lines(&composite.display_lines(width)) .iter() .find(|line| \
            line.contains(\"Permissions:\")) .and_then(|line| { \
            line.split(\"Permissions:\") .nth(1) .map(str::trim) .map(|text| \
            text.trim_end_matches('│')) .map(str::trim) .map(ToString::to_string) })" ]

(* src/status/tests.rs:250 *)
let status_snapshot_includes_reasoning_details () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "config.model_provider_id = \"openai\".to_string();";
      Act "config.model_reasoning_summary = Some(ReasoningSummary::Detailed);";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Act "config .permissions .set_permission_profile(PermissionProfile::workspace_writ \
            e()) .expect(\"set permission profile\");";
      Setup "let account_display = test_status_account_display();";
      Setup "let usage = TokenUsage { input_tokens: 1_200, cached_input_tokens: 200, \
            cache_write_input_tokens: 0, output_tokens: 900, reasoning_output_tokens: \
            150, total_tokens: 2_250, };";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 1, 2, 3, 4, 5) \
            .single() .expect(\"timestamp\");";
      Setup "let snapshot = RateLimitSnapshot { limit_id: None, limit_name: None, \
            normal_model_slug: None, primary: Some(RateLimitWindow { used_percent: 72, \
            window_duration_mins: Some(300), resets_at: Some(reset_at_from(&captured_at, \
            /*seconds*/ 600)), }), secondary: Some(RateLimitWindow { used_percent: 45, \
            window_duration_mins:...";
      Setup "let rate_display = super::rate_limits::rate_limit_snapshot_display_for_limi \
            t( &snapshot, \"codex\".to_string(), captured_at, ClockFormat::TwelveHour, );";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let reasoning_effort_override = Some(Some(ReasoningEffort::High));";
      Setup "let composite = new_status_output( &config, account_display.as_ref(), \
            Some(&token_info), &usage, &None, /*thread_name*/ None, /*forked_from*/ \
            None, Some(&rate_display), /*quota_plan*/ None, captured_at, &model_slug, \
            /*collaboration_mode*/ None, reasoning_effort_override, );";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 80));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!(sanitized);" ]

(* src/status/tests.rs:333 *)
let status_snapshot_shows_chatgpt_plan_without_email () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let profile_path = temp_home.path().join(\"work.config.toml\");";
      Setup "let loader_overrides = LoaderOverrides { user_config_path: \
            Some(profile_path.abs()), user_config_profile: \
            Some(\"work\".parse().expect(\"profile\")), \
            ..LoaderOverrides::without_managed_config_for_tests() };";
      Setup "let server = wiremock::MockServer::start().await;";
      Act "wiremock::Mock::given(wiremock::matchers::path(\"/api/codex/accounts/check\") \
            ) .respond_with( wiremock::ResponseTemplate::new(200).set_body_json(serde_js \
            on::json!({ \"accounts\": [{ \"id\": \"account-123\", \"name\": \"Example \
            workspace\", \"workspace_backend_origin\": \"https://chatgpt.com\", \
            \"account_routing_override\": \"NO_CONSTR...";
      Act "wiremock::Mock::given(wiremock::matchers::path(\"/api/codex/config/bundle\")) \
            .respond_with(wiremock::ResponseTemplate::new(/*s*/ \
            200).set_body_string(\"{}\")) .mount(&server) .await;";
      Act "std::fs::write( &profile_path, format!(\"chatgpt_base_url = '{}'\", \
            server.uri()), ) .expect(\"configure local ChatGPT fixture\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.chatgpt_base_url = server.uri();";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "config.model_provider_id = \"openai\".to_string();";
      Act "config.cli_auth_credentials_store_mode = AuthCredentialsStoreMode::File;";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Act "write_chatgpt_auth( temp_home.path(), \
            ChatGptAuthFixture::new(\"access-chatgpt\") \
            .plan_type(\"enterprise_cbp_automation\") .account_id(\"account-123\"), \
            AuthCredentialsStoreMode::File, ) .expect(\"write email-less ChatGPT auth\");";
      Act "write_models_cache(temp_home.path()) .await .expect(\"write models cache\");";
      Setup "let mut app_server = crate::start_app_server_for_picker( \
            crate::backend_id::BackendId::new(), &config, \
            &crate::AppServerTarget::Embedded, Vec::new(), loader_overrides, \
            Arc::new(codex_exec_server::EnvironmentManager::default_for_tests()), ) \
            .await .expect(\"start embedded app server\");";
      Setup "let bootstrap = app_server .bootstrap(&config) .await .expect(\"bootstrap \
            app server session\");";
      Act "app_server.shutdown().await.expect(\"shut down app server\");";
      Setup "let account_display = bootstrap .status_account_display .expect(\"bootstrap \
            should return ChatGPT account display\");";
      Check "assert_eq!( account_display, StatusAccountDisplay::ChatGpt { email: None, \
            plan: Some(\"Enterprise (Automation)\".to_string()), workspace: \
            Some(\"Example workspace (account-123)\".to_string()), } );";
      Setup "let usage = TokenUsage::default();";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 1, 2, 3, 4, 5) \
            .single() .expect(\"timestamp\");";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let composite = new_status_output( &config, Some(&account_display), \
            /*token_info*/ None, &usage, &None, /*thread_name*/ None, /*forked_from*/ \
            None, /*rate_limits*/ None, /*quota_plan*/ None, captured_at, &model_slug, \
            /*collaboration_mode*/ None, /*reasoning_effort_override*/ None, );";
      Setup "let sanitized = sanitize_directory(render_lines(&composite.display_lines(/* \
            width*/ 80))).join(\"\\n\");";
      Snapshot "assert_snapshot!(sanitized);" ]

(* src/status/tests.rs:436 *)
let status_permissions_non_default_workspace_write_uses_workspace_label () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "config.model_provider_id = \"openai\".to_string();";
      Act "config .permissions .approval_policy \
            .set(AskForApproval::OnRequest.to_core()) .expect(\"set approval policy\");";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Act "config .permissions .set_permission_profile(app_server_workspace_write_profil \
            e( /*network_enabled*/ true, )) .expect(\"set permission profile\");";
      Check "assert_eq!( permissions_text_for(&config).as_deref(), Some(\"Custom \
            (workspace with network access, Ask for approval)\") );" ]

(* src/status/tests.rs:461 *)
let status_permissions_named_read_only_profile_shows_builtin_label () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config .permissions .approval_policy \
            .set(AskForApproval::OnRequest.to_core()) .expect(\"set approval policy\");";
      Act "config .permissions .set_permission_profile_from_session_snapshot(PermissionP \
            rofileSnapshot::active( PermissionProfile::read_only(), \
            ActivePermissionProfile::read_only(), )) .expect(\"set permission profile\");";
      Check "assert_eq!( permissions_text_for(&config).as_deref(), Some(\"Read Only (Ask \
            for approval)\") );" ]

(* src/status/tests.rs:484 *)
let status_permissions_read_only_profile_shows_additional_writable_roots () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config .permissions .approval_policy \
            .set(AskForApproval::OnRequest.to_core()) .expect(\"set approval policy\");";
      Setup "let extra_root = test_path_buf(\"/workspace/extra\").abs();";
      Setup "let file_system_policy = PermissionProfile::read_only() \
            .file_system_sandbox_policy() \
            .with_additional_writable_roots(config.cwd.as_path(), \
            std::slice::from_ref(&extra_root));";
      Act "config .permissions .set_permission_profile_from_session_snapshot(PermissionP \
            rofileSnapshot::active( PermissionProfile::from_runtime_permissions( \
            &file_system_policy, NetworkSandboxPolicy::Restricted, ), \
            ActivePermissionProfile::read_only(), )) .expect(\"set permission profile\");";
      Check "assert_eq!( permissions_text_for(&config).as_deref(), Some(\"Read Only (Ask \
            for approval)\") );" ]

(* src/status/tests.rs:514 *)
let status_permissions_named_workspace_profile_shows_builtin_label () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config .permissions .approval_policy \
            .set(AskForApproval::OnRequest.to_core()) .expect(\"set approval policy\");";
      Act "config .permissions .set_permission_profile_from_session_snapshot(PermissionP \
            rofileSnapshot::active( PermissionProfile::workspace_write(), \
            ActivePermissionProfile::new(BUILT_IN_PERMISSION_PROFILE_WORKSPACE), )) \
            .expect(\"set permission profile\");";
      Check "assert_eq!( permissions_text_for(&config).as_deref(), Some(\"Workspace (Ask \
            for approval)\") );" ]

(* src/status/tests.rs:537 *)
let status_permissions_workspace_auto_review_shows_reviewer_label () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.approvals_reviewer = ApprovalsReviewer::AutoReview;";
      Act "config .permissions .approval_policy \
            .set(AskForApproval::OnRequest.to_core()) .expect(\"set approval policy\");";
      Act "config .permissions .set_permission_profile_from_session_snapshot(PermissionP \
            rofileSnapshot::active( PermissionProfile::workspace_write(), \
            ActivePermissionProfile::new(BUILT_IN_PERMISSION_PROFILE_WORKSPACE), )) \
            .expect(\"set permission profile\");";
      Check "assert_eq!( permissions_text_for(&config).as_deref(), Some(\"Workspace \
            (Approve for me)\") );" ]

(* src/status/tests.rs:561 *)
let status_permissions_named_profile_shows_additional_writable_roots () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config .permissions .approval_policy \
            .set(AskForApproval::OnRequest.to_core()) .expect(\"set approval policy\");";
      Setup "let extra_root = test_path_buf(\"/workspace/extra\").abs();";
      Act "config .permissions .set_permission_profile_from_session_snapshot(PermissionP \
            rofileSnapshot::active( PermissionProfile::workspace_write_with( \
            std::slice::from_ref(&extra_root), NetworkSandboxPolicy::Restricted, \
            /*exclude_tmpdir_env_var*/ false, /*exclude_slash_tmp*/ false, ), \
            ActivePermissionProfile::new(BUILT_IN_PE...";
      Check "assert_eq!( permissions_text_for(&config).as_deref(), Some(\"Workspace (Ask \
            for approval)\") );" ]

(* src/status/tests.rs:590 *)
let status_permissions_workspace_roots_show_additional_directories () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Act "config .permissions .approval_policy \
            .set(AskForApproval::OnRequest.to_core()) .expect(\"set approval policy\");";
      Setup "let extra_root = test_path_buf(\"/workspace/extra\").abs();";
      Act "config.workspace_roots = vec![config.cwd.clone(), extra_root.clone()];";
      Act "config .permissions .set_workspace_roots(config.workspace_roots.clone());";
      Act "config .permissions .set_permission_profile_from_session_snapshot(PermissionP \
            rofileSnapshot::active( PermissionProfile::workspace_write(), \
            ActivePermissionProfile::new(\":workspace\"), )) .expect(\"set permission \
            profile\");";
      Check "assert_eq!( permissions_text_for(&config), Some(format!( \"Workspace [{}] \
            (Ask for approval)\", extra_root.display() )) );" ]

(* src/status/tests.rs:622 *)
let status_permissions_workspace_roots_include_profile_defined_directories () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Act "config .permissions .approval_policy \
            .set(AskForApproval::OnRequest.to_core()) .expect(\"set approval policy\");";
      Setup "let profile_root = test_path_buf(\"/workspace/shared\").abs();";
      Act "config .permissions .set_permission_profile_from_session_snapshot( \
            PermissionProfileSnapshot::active_with_profile_workspace_roots( \
            PermissionProfile::workspace_write_with( \
            std::slice::from_ref(&profile_root), NetworkSandboxPolicy::Restricted, \
            /*exclude_tmpdir_env_var*/ false, /*exclude_slash_tmp*/ false, ), ActivePe...";
      Check "assert_eq!( permissions_text_for(&config), Some(format!( \"Workspace [{}] \
            (Ask for approval)\", profile_root.display() )) );" ]

(* src/status/tests.rs:658 *)
let status_permissions_broadened_workspace_profile_shows_builtin_label () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config .permissions .approval_policy \
            .set(AskForApproval::OnRequest.to_core()) .expect(\"set approval policy\");";
      Act "config .permissions .set_permission_profile_from_session_snapshot(PermissionP \
            rofileSnapshot::active( PermissionProfile::workspace_write_with( &[], \
            NetworkSandboxPolicy::Enabled, /*exclude_tmpdir_env_var*/ false, \
            /*exclude_slash_tmp*/ false, ), \
            ActivePermissionProfile::new(BUILT_IN_PERMISSION_PROFILE_WORKSPACE), )) ....";
      Check "assert_eq!( permissions_text_for(&config).as_deref(), Some(\"Workspace with \
            network access (Ask for approval)\") );" ]

(* src/status/tests.rs:686 *)
let status_permissions_user_defined_profile_shows_name () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config .permissions .set_permission_profile_from_session_snapshot(PermissionP \
            rofileSnapshot::active( PermissionProfile::read_only(), \
            ActivePermissionProfile::new(\"locked\"), )) .expect(\"set permission \
            profile\");";
      Check "assert_eq!( permissions_text_for(&config).as_deref(), Some(\"Profile locked \
            (Ask for approval)\") );" ]

(* src/status/tests.rs:704 *)
let status_snapshot_shows_active_user_defined_profile () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Act "config .permissions .set_permission_profile_from_session_snapshot(PermissionP \
            rofileSnapshot::active( PermissionProfile::read_only(), \
            ActivePermissionProfile::new(\"locked\"), )) .expect(\"set permission \
            profile\");";
      Setup "let usage = TokenUsage::default();";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 1, 2, 3, 4, 5) \
            .single() .expect(\"timestamp\");";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let composite = new_status_output( &config, \
            test_status_account_display().as_ref(), Some(&token_info), &usage, &None, \
            /*thread_name*/ None, /*forked_from*/ None, /*rate_limits*/ None, \
            /*quota_plan*/ None, captured_at, &model_slug, /*collaboration_mode*/ None, \
            /*reasoning_effort_override*/ None, );";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 80));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!(sanitized);" ]

(* src/status/tests.rs:751 *)
let status_uses_server_provider_id_and_auth_requirement () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.6-sol\".to_string());";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Act "config.model_provider_id = \"amazon-bedrock\".to_string();";
      Act "config.model_provider = ModelProviderInfo::create_amazon_bedrock_provider(Som \
            e(ModelProviderAwsAuthInfo { profile: None, region: \
            Some(\"eu-west-1\".to_string()), credential_export: None, auth_refresh: \
            None, }));";
      Act "config.model_provider.base_url = \
            Some(\"https://bedrock-mantle.us-east-1.api.aws/openai/v1\".to_string());";
      Setup "let usage = TokenUsage::default();";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 1, 2, 3, 4, 5) \
            .single() .expect(\"timestamp\");";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Act "config.model_provider.requires_openai_auth = true;";
      Setup "let composite = StatusReport::new( &config, \
            config.model.clone().unwrap_or_default(), /*confirmed_permissions*/ None, \
            /*uses_chatgpt_quota*/ false, Some(\"server-ollama\"), /*remote_connection*/ \
            None, test_status_account_display().as_ref(), /*token_info*/ None, &usage, \
            &None, /*thread_name*/ None, /*forked_from*/ None...";
      Setup "let rendered = sanitize_directory(render_lines(&composite.display_lines(/*w \
            idth*/ 120))).join(\"\\n\");";
      Snapshot "assert_snapshot!(\"status_server_auth_not_required\", rendered);";
      Act "config.model_provider_id = \"openai-proxy\".to_string();";
      Act "config.model_provider = ModelProviderInfo { name: \"OpenAI \
            Proxy\".to_string(), base_url: \
            Some(\"https://openai-proxy.example/v1\".to_string()), requires_openai_auth: \
            false, ..ModelProviderInfo::default() };";
      Setup "let composite = StatusReport::new( &config, \
            config.model.clone().unwrap_or_default(), /*confirmed_permissions*/ None, \
            /*uses_chatgpt_quota*/ true, Some(\"server-openai\"), /*remote_connection*/ \
            None, test_status_account_display().as_ref(), /*token_info*/ None, &usage, \
            &None, /*thread_name*/ None, /*forked_from*/ None,...";
      Setup "let rendered = sanitize_directory(render_lines(&composite.display_lines(/*w \
            idth*/ 120))).join(\"\\n\");";
      Snapshot "assert_snapshot!(\"status_server_auth_required\", rendered);";
      Check "assert_eq!( composite.usage_url(), \
            Some(\"https://chatgpt.com/settings/usage\") );" ]

(* src/status/tests.rs:840 *)
let status_snapshot_shows_auto_review_permissions () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Act "config.approvals_reviewer = ApprovalsReviewer::AutoReview;";
      Act "config .permissions .set_permission_profile_from_session_snapshot(PermissionP \
            rofileSnapshot::active( PermissionProfile::workspace_write(), \
            ActivePermissionProfile::new(BUILT_IN_PERMISSION_PROFILE_WORKSPACE), )) \
            .expect(\"set permission profile\");";
      Setup "let usage = TokenUsage::default();";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 1, 2, 3, 4, 5) \
            .single() .expect(\"timestamp\");";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let composite = new_status_output( &config, \
            test_status_account_display().as_ref(), Some(&token_info), &usage, &None, \
            /*thread_name*/ None, /*forked_from*/ None, /*rate_limits*/ None, \
            /*quota_plan*/ None, captured_at, &model_slug, /*collaboration_mode*/ None, \
            /*reasoning_effort_override*/ None, );";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 80));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!(sanitized);" ]

(* src/status/tests.rs:888 *)
let status_permissions_full_disk_managed_with_network_is_danger_full_access () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config .permissions .approval_policy \
            .set(AskForApproval::OnRequest.to_core()) .expect(\"set approval policy\");";
      Act "config .permissions .set_permission_profile(PermissionProfile::Managed { \
            network: NetworkSandboxPolicy::Enabled, file_system: \
            ManagedFileSystemPermissions::Unrestricted, }) .expect(\"set permission \
            profile\");";
      Check "assert_eq!( permissions_text_for(&config).as_deref(), Some(\"Custom \
            (danger-full-access, Ask for approval)\") );" ]

(* src/status/tests.rs:911 *)
let status_permissions_full_disk_managed_without_network_is_external_sandbox () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config .permissions .approval_policy \
            .set(AskForApproval::OnRequest.to_core()) .expect(\"set approval policy\");";
      Act "config .permissions .set_permission_profile(PermissionProfile::Managed { \
            network: NetworkSandboxPolicy::Restricted, file_system: \
            ManagedFileSystemPermissions::Unrestricted, }) .expect(\"set permission \
            profile\");";
      Check "assert_eq!( permissions_text_for(&config).as_deref(), Some(\"Custom \
            (external-sandbox, Ask for approval)\") );" ]

(* src/status/tests.rs:934 *)
let status_snapshot_includes_forked_from () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "config.model_provider_id = \"openai\".to_string();";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let account_display = test_status_account_display();";
      Setup "let usage = TokenUsage { input_tokens: 800, cached_input_tokens: 0, \
            cache_write_input_tokens: 0, output_tokens: 400, reasoning_output_tokens: 0, \
            total_tokens: 1_200, };";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 8, 9, 10, 11, 12) \
            .single() .expect(\"valid time\");";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let session_id = ThreadId::from_string(\"0f0f3c13-6cf9-4aa4-8b80-7d49c2f1be \
            2e\").expect(\"session id\");";
      Setup "let forked_from = ThreadId::from_string(\"e9f18a88-8081-4e51-9d4e-8af5cde2d \
            8dd\").expect(\"forked id\");";
      Setup "let composite = new_status_output( &config, account_display.as_ref(), \
            Some(&token_info), &usage, &Some(session_id), /*thread_name*/ None, \
            Some(forked_from), /*rate_limits*/ None, /*quota_plan*/ None, captured_at, \
            &model_slug, /*collaboration_mode*/ None, /*reasoning_effort_override*/ \
            None, );";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 80));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!(sanitized);" ]

(* src/status/tests.rs:989 *)
let status_snapshot_includes_monthly_limit () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "config.model_provider_id = \"openai\".to_string();";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let account_display = test_status_account_display();";
      Setup "let usage = TokenUsage { input_tokens: 800, cached_input_tokens: 0, \
            cache_write_input_tokens: 0, output_tokens: 400, reasoning_output_tokens: 0, \
            total_tokens: 1_200, };";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 5, 6, 7, 8, 9) \
            .single() .expect(\"timestamp\");";
      Setup "let snapshot = RateLimitSnapshot { limit_id: None, limit_name: None, \
            normal_model_slug: None, primary: Some(RateLimitWindow { used_percent: 12, \
            window_duration_mins: Some(43_200), resets_at: \
            Some(reset_at_from(&captured_at, /*seconds*/ 86_400)), }), secondary: None, \
            credits: None, individual_limit: None, spend_contr...";
      Setup "let rate_display = rate_limit_snapshot_display(&snapshot, captured_at);";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let composite = new_status_output( &config, account_display.as_ref(), \
            Some(&token_info), &usage, &None, /*thread_name*/ None, /*forked_from*/ \
            None, Some(&rate_display), /*quota_plan*/ None, captured_at, &model_slug, \
            /*collaboration_mode*/ None, /*reasoning_effort_override*/ None, );";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 80));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!(sanitized);" ]

(* src/status/tests.rs:1056 *)
let status_snapshot_provider_monthly_spend () =
  scenario
    [ Setup "let home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&home).await;";
      Act "config.model_provider_id = \"gateway\".into();";
      Act "config.model_provider.requires_openai_auth = false;";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let now = Local .with_ymd_and_hms( /*year*/ 2024, /*month*/ 5, /*day*/ 6, \
            /*hour*/ 7, /*min*/ 8, /*sec*/ 9, ) .single() .unwrap();";
      Setup "let mut samples = Vec::new();";
      Act "for (used, limit, remaining, reached, width) in [ (\"3.35168735\", \"5\", 33, \
            false, 92), (\"0.000000001\", \"1.5\", 100, false, 92), (\"99.999999999\", \
            \"100.00\", 0, false, 58), (\"0.00\", \"0.00\", 0, true, 92), (\"1.005\", \
            \"unlimited\", 100, false, 92), ] { let snapshot = RateLimitSnapshot { \
            limit_id: Some(\"gateway\".into()), limit...";
      Snapshot "assert_snapshot!(samples.join(\"\\n\\n\"));" ]

(* src/status/tests.rs:1127 *)
let status_snapshot_includes_enterprise_monthly_credit_limit () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "config.model_provider_id = \"openai\".to_string();";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let account_display = test_status_account_display();";
      Setup "let usage = TokenUsage { input_tokens: 800, cached_input_tokens: 0, \
            cache_write_input_tokens: 0, output_tokens: 400, reasoning_output_tokens: 0, \
            total_tokens: 1_200, };";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 5, 6, 7, 8, 9) \
            .single() .expect(\"timestamp\");";
      Setup "let snapshot = RateLimitSnapshot { limit_id: None, limit_name: None, \
            normal_model_slug: None, primary: None, secondary: None, credits: None, \
            individual_limit: Some(SpendControlLimitSnapshot { unit: \
            SpendControlUnit::Credit, limit: \"25000\".to_string(), used: \
            \"8000\".to_string(), remaining_percent: 68, resets_at: reset...";
      Setup "let rate_display = rate_limit_snapshot_display(&snapshot, captured_at);";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let composite = new_status_output( &config, account_display.as_ref(), \
            Some(&token_info), &usage, &None, /*thread_name*/ None, /*forked_from*/ \
            None, Some(&rate_display), /*quota_plan*/ None, captured_at, &model_slug, \
            /*collaboration_mode*/ None, /*reasoning_effort_override*/ None, );";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 92));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!(sanitized);";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 46));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!( \"status_snapshot_wraps_enterprise_monthly_credit_deta \
            ils_in_narrow_terminal\", sanitized );";
      Snapshot "crate::test_support::HIDE_MEMBER_USAGE.sync_scope((), || { let \
            [overview, ..] = composite.tabs(/*width*/ 92); assert_snapshot!( \
            \"status_enterprise_member_usage_hidden\", \
            render_lines(&overview.lines).join(\"\\n\") ); \
            assert!(!composite.copy_text().contains(\"Monthly credit limit\")); });" ]

(* src/status/tests.rs:1216 *)
let status_snapshot_uses_generic_limit_labels_for_unsupported_windows () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "config.model_provider_id = \"openai\".to_string();";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let account_display = test_status_account_display();";
      Setup "let usage = TokenUsage { input_tokens: 800, cached_input_tokens: 0, \
            cache_write_input_tokens: 0, output_tokens: 400, reasoning_output_tokens: 0, \
            total_tokens: 1_200, };";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 5, 6, 7, 8, 9) \
            .single() .expect(\"timestamp\");";
      Setup "let snapshot = RateLimitSnapshot { limit_id: None, limit_name: None, \
            normal_model_slug: None, primary: Some(RateLimitWindow { used_percent: 35, \
            window_duration_mins: Some(2 * 60), resets_at: \
            Some(reset_at_from(&captured_at, /*seconds*/ 86_400)), }), secondary: \
            Some(RateLimitWindow { used_percent: 50, window_duration...";
      Setup "let rate_display = rate_limit_snapshot_display(&snapshot, captured_at);";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let composite = new_status_output( &config, account_display.as_ref(), \
            Some(&token_info), &usage, &None, /*thread_name*/ None, /*forked_from*/ \
            None, Some(&rate_display), /*quota_plan*/ None, captured_at, &model_slug, \
            /*collaboration_mode*/ None, /*reasoning_effort_override*/ None, );";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 80));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!(sanitized);" ]

(* src/status/tests.rs:1287 *)
let status_renders_unlimited_rounded_or_available_credits () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let config = test_config(&temp_home).await;";
      Setup "let account_display = test_status_account_display();";
      Setup "let usage = TokenUsage::default();";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 4, 5, 6, 7, 8) \
            .single() .expect(\"timestamp\");";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Check "for (has_credits, unlimited, balance, expected) in [ (true, true, None, \
            \"Unlimited\"), (false, true, None, \"Unlimited\"), (true, false, \
            Some(\"12.5\"), \"13 credits\"), (true, false, None, \"Available\"), (true, \
            false, Some(\"\"), \"Available\"), (true, false, Some(\"0\"), \
            \"Available\"), (true, false, Some(\"not-a-number\"), \"Availa..." ]

(* src/status/tests.rs:1352 *)
let status_card_token_usage_excludes_cached_tokens () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let account_display = test_status_account_display();";
      Setup "let usage = TokenUsage { input_tokens: 1_200, cached_input_tokens: 200, \
            cache_write_input_tokens: 0, output_tokens: 900, reasoning_output_tokens: 0, \
            total_tokens: 2_100, };";
      Setup "let now = chrono::Local .with_ymd_and_hms(2024, 1, 1, 0, 0, 0) .single() \
            .expect(\"timestamp\");";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let composite = new_status_output( &config, account_display.as_ref(), \
            Some(&token_info), &usage, &None, /*thread_name*/ None, /*forked_from*/ \
            None, /*rate_limits*/ None, /*quota_plan*/ None, now, &model_slug, \
            /*collaboration_mode*/ None, /*reasoning_effort_override*/ None, );";
      Setup "let rendered = render_lines(&composite.display_lines(/*width*/ 120));";
      Check "assert!( rendered.iter().all(|line| !line.contains(\"cached\")), \"cached \
            tokens should not be displayed, got: {rendered:?}\" );" ]

(* src/status/tests.rs:1399 *)
let status_wraps_long_paths_and_session_ids_without_losing_text () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Setup "let directory = test_path_buf(\"/workspace/projects/界界/ｶﾞﾞ/a-very-long-dire \
            ctory-name/codex\");";
      Act "set_workspace_cwd(&mut config, directory.abs());";
      Setup "let session = ThreadId::from_string(\"00000000-0000-0000-0000-000000000123 \
            \").expect(\"session id\");";
      Setup "let usage = TokenUsage::default();";
      Setup "let status = StatusReport::new( &config, \
            config.model.clone().unwrap_or_default(), /*confirmed_permissions*/ None, \
            /*uses_chatgpt_quota*/ true, /*model_provider_id*/ None, \
            /*remote_connection*/ None, /*account_display*/ None, /*token_info*/ None, \
            &usage, &Some(session), Some(\"A thread with a long descriptive name\".t...";
      Setup "let directory = directory.to_string_lossy();";
      Check "for width in [7, 12, 17, 18, 24, 25, 40, 80] { let lines = \
            status.display_lines(width); assert!( lines.iter().all(|line| line.width() \
            <= usize::from(width)), \"overwide row at width {width}: {:?}\", \
            render_lines(&lines) ); let joined = lines .iter() .map(|line| \
            line.to_string().trim().to_string()) .collect::<String>()...";
      Check "assert!(status.copy_text().contains(directory.as_ref()));";
      Check "assert!(status.copy_text().contains(&session.to_string()));" ]

(* src/status/tests.rs:1455 *)
let status_snapshot_wraps_in_narrow_terminal () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "config.model_provider_id = \"openai\".to_string();";
      Act "config.model_reasoning_summary = Some(ReasoningSummary::Detailed);";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let account_display = test_status_account_display();";
      Setup "let usage = TokenUsage { input_tokens: 1_200, cached_input_tokens: 200, \
            cache_write_input_tokens: 0, output_tokens: 900, reasoning_output_tokens: \
            150, total_tokens: 2_250, };";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 1, 2, 3, 4, 5) \
            .single() .expect(\"timestamp\");";
      Setup "let snapshot = RateLimitSnapshot { limit_id: None, limit_name: None, \
            normal_model_slug: None, primary: Some(RateLimitWindow { used_percent: 72, \
            window_duration_mins: Some(300), resets_at: Some(reset_at_from(&captured_at, \
            /*seconds*/ 600)), }), secondary: None, credits: None, individual_limit: \
            None, spend_control_rea...";
      Setup "let rate_display = rate_limit_snapshot_display(&snapshot, captured_at);";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let reasoning_effort_override = Some(Some(ReasoningEffort::High));";
      Setup "let composite = new_status_output( &config, account_display.as_ref(), \
            Some(&token_info), &usage, &None, /*thread_name*/ None, /*forked_from*/ \
            None, Some(&rate_display), /*quota_plan*/ None, captured_at, &model_slug, \
            /*collaboration_mode*/ None, reasoning_effort_override, );";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 70));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!(\"status_snapshot_truncates_in_narrow_terminal\", \
            sanitized);" ]

(* src/status/tests.rs:1525 *)
let status_snapshot_wraps_halfwidth_kana_in_narrow_terminal () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let account = StatusAccountDisplay::ChatGpt { email: \
            Some(\"ｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟ@example.com\".to_string()), plan: Some(\"ｶﾞﾊﾟ \
            plan\".to_string()), workspace: None, };";
      Setup "let usage = TokenUsage::default();";
      Setup "let now = chrono::Local .with_ymd_and_hms(2024, 1, 2, 3, 4, 5) .single() \
            .expect(\"timestamp\");";
      Setup "let composite = new_status_output( &config, Some(&account), /*token_info*/ \
            None, &usage, &None, Some(\"ｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟ thread\".to_string()), \
            /*forked_from*/ None, /*rate_limits*/ None, /*quota_plan*/ None, now, \
            \"ｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟ-model\", Some(\"ｶﾞﾊﾟ collaboration mode\"), \
            /*reasoning_effort_override*/ None, );";
      Setup "let rendered_lines = render_lines(&composite.display_lines(/*width*/ 42));";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!( \"status_snapshot_truncates_halfwidth_kana_in_narrow_t \
            erminal\", sanitized );" ]

(* src/status/tests.rs:1565 *)
let status_snapshot_shows_missing_limits_message () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let account_display = test_status_account_display();";
      Setup "let usage = TokenUsage { input_tokens: 500, cached_input_tokens: 0, \
            cache_write_input_tokens: 0, output_tokens: 250, reasoning_output_tokens: 0, \
            total_tokens: 750, };";
      Setup "let now = chrono::Local .with_ymd_and_hms(2024, 2, 3, 4, 5, 6) .single() \
            .expect(\"timestamp\");";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let composite = new_status_output( &config, account_display.as_ref(), \
            Some(&token_info), &usage, &None, /*thread_name*/ None, /*forked_from*/ \
            None, /*rate_limits*/ None, /*quota_plan*/ None, now, &model_slug, \
            /*collaboration_mode*/ None, /*reasoning_effort_override*/ None, );";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 80));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!(sanitized);" ]

(* src/status/tests.rs:1614 *)
let status_snapshot_uses_default_reasoning_when_config_empty () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let account_display = test_status_account_display();";
      Setup "let usage = TokenUsage { input_tokens: 500, cached_input_tokens: 0, \
            cache_write_input_tokens: 0, output_tokens: 250, reasoning_output_tokens: 0, \
            total_tokens: 750, };";
      Setup "let now = chrono::Local .with_ymd_and_hms(2024, 2, 3, 4, 5, 6) .single() \
            .expect(\"timestamp\");";
      Setup "let connections = [ ( None, \
            \"status_snapshot_uses_default_reasoning_when_config_empty\", ), \
            (Some(false), \"status_snapshot_remote_server\"), (Some(true), \
            \"status_snapshot_local_background_server\"), ] .map(|(is_local_daemon, \
            snapshot)| { let remote_connection = is_local_daemon.map(|is_local_daemon| \
            RemoteConnectionStat...";
      Snapshot "for (remote_connection, snapshot) in connections.into_iter().chain([ ( \
            remote_connection_status_value( &crate::AppServerTarget::Cloud, \
            /*server_version*/ None, ), \"status_snapshot_cloud_server\", ), ( \
            remote_connection_status_value(&crate::AppServerTarget::Cloud, \
            Some(\"0.133.0\")), \"status_snapshot_cloud_server_with_v..." ]

(* src/status/tests.rs:1710 *)
let status_snapshot_shows_refreshing_limits_notice () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let usage = TokenUsage { input_tokens: 500, cached_input_tokens: 0, \
            cache_write_input_tokens: 0, output_tokens: 250, reasoning_output_tokens: 0, \
            total_tokens: 750, };";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 6, 7, 8, 9, 10) \
            .single() .expect(\"timestamp\");";
      Setup "let snapshot = RateLimitSnapshot { limit_id: None, limit_name: None, \
            normal_model_slug: None, primary: Some(RateLimitWindow { used_percent: 45, \
            window_duration_mins: Some(300), resets_at: Some(reset_at_from(&captured_at, \
            /*seconds*/ 900)), }), secondary: Some(RateLimitWindow { used_percent: 30, \
            window_duration_mins:...";
      Setup "let rate_display = rate_limit_snapshot_display(&snapshot, captured_at);";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let composite = new_status_output_with_rate_limits( &config, \
            /*account_display*/ None, Some(&token_info), &usage, &None, /*thread_name*/ \
            None, /*forked_from*/ None, std::slice::from_ref(&rate_display), \
            /*quota_plan*/ None, captured_at, &model_slug, /*collaboration_mode*/ None, \
            /*reasoning_effort_override*/ None, /*r...";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 80));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!(sanitized);" ]

(* src/status/tests.rs:1779 *)
let status_snapshot_includes_credits_and_limits () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex\".to_string());";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let account_display = Some(StatusAccountDisplay::ChatGpt { email: \
            Some(\"user@example.com\".into()), plan: Some(\"Pro 200\".into()), \
            workspace: None, });";
      Setup "let usage = TokenUsage { input_tokens: 1_500, cached_input_tokens: 100, \
            cache_write_input_tokens: 0, output_tokens: 600, reasoning_output_tokens: 0, \
            total_tokens: 2_200, };";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 7, 8, 9, 10, 11) \
            .single() .expect(\"timestamp\");";
      Setup "let snapshot = RateLimitSnapshot { limit_id: None, limit_name: None, \
            normal_model_slug: None, primary: Some(RateLimitWindow { used_percent: 45, \
            window_duration_mins: Some(300), resets_at: Some(reset_at_from(&captured_at, \
            /*seconds*/ 900)), }), secondary: Some(RateLimitWindow { used_percent: 30, \
            window_duration_mins:...";
      Setup "let rate_display = rate_limit_snapshot_display(&snapshot, captured_at);";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let composite = new_status_output( &config, account_display.as_ref(), \
            Some(&token_info), &usage, &None, /*thread_name*/ None, /*forked_from*/ \
            None, Some(&rate_display), /*quota_plan*/ None, captured_at, &model_slug, \
            /*collaboration_mode*/ None, /*reasoning_effort_override*/ None, );";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 80));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!(sanitized);" ]

(* src/status/tests.rs:1857 *)
let status_snapshot_shows_unavailable_limits_message () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let account_display = test_status_account_display();";
      Setup "let usage = TokenUsage { input_tokens: 500, cached_input_tokens: 0, \
            cache_write_input_tokens: 0, output_tokens: 250, reasoning_output_tokens: 0, \
            total_tokens: 750, };";
      Setup "let snapshot = RateLimitSnapshot { limit_id: None, limit_name: None, \
            normal_model_slug: None, primary: None, secondary: None, credits: None, \
            individual_limit: None, spend_control_reached: None, plan_type: None, \
            rate_limit_reached_type: None, };";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 6, 7, 8, 9, 10) \
            .single() .expect(\"timestamp\");";
      Setup "let rate_display = rate_limit_snapshot_display(&snapshot, captured_at);";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let composite = new_status_output( &config, account_display.as_ref(), \
            Some(&token_info), &usage, &None, /*thread_name*/ None, /*forked_from*/ \
            None, Some(&rate_display), /*quota_plan*/ None, captured_at, &model_slug, \
            /*collaboration_mode*/ None, /*reasoning_effort_override*/ None, );";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 80));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!(sanitized);" ]

(* src/status/tests.rs:1919 *)
let status_snapshot_treats_refreshing_empty_limits_as_unavailable () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let usage = TokenUsage { input_tokens: 500, cached_input_tokens: 0, \
            cache_write_input_tokens: 0, output_tokens: 250, reasoning_output_tokens: 0, \
            total_tokens: 750, };";
      Setup "let snapshot = RateLimitSnapshot { limit_id: None, limit_name: None, \
            normal_model_slug: None, primary: None, secondary: None, credits: None, \
            individual_limit: None, spend_control_reached: None, plan_type: None, \
            rate_limit_reached_type: None, };";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 6, 7, 8, 9, 10) \
            .single() .expect(\"timestamp\");";
      Setup "let rate_display = rate_limit_snapshot_display(&snapshot, captured_at);";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let composite = new_status_output_with_rate_limits( &config, \
            /*account_display*/ None, Some(&token_info), &usage, &None, /*thread_name*/ \
            None, /*forked_from*/ None, std::slice::from_ref(&rate_display), \
            /*quota_plan*/ None, captured_at, &model_slug, /*collaboration_mode*/ None, \
            /*reasoning_effort_override*/ None, /*r...";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 80));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Check "assert!(sanitized.contains(\"Limits: not available for this account\"));" ]

(* src/status/tests.rs:1981 *)
let status_snapshot_shows_stale_limits_message () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex-max\".to_string());";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let account_display = test_status_account_display();";
      Setup "let usage = TokenUsage { input_tokens: 1_200, cached_input_tokens: 200, \
            cache_write_input_tokens: 0, output_tokens: 900, reasoning_output_tokens: \
            150, total_tokens: 2_250, };";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 1, 2, 3, 4, 5) \
            .single() .expect(\"timestamp\");";
      Setup "let snapshot = RateLimitSnapshot { limit_id: None, limit_name: None, \
            normal_model_slug: None, primary: Some(RateLimitWindow { used_percent: 72, \
            window_duration_mins: Some(300), resets_at: Some(reset_at_from(&captured_at, \
            /*seconds*/ 600)), }), secondary: Some(RateLimitWindow { used_percent: 40, \
            window_duration_mins:...";
      Setup "let rate_display = rate_limit_snapshot_display(&snapshot, captured_at);";
      Setup "let now = captured_at + ChronoDuration::minutes(20);";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let composite = new_status_output( &config, account_display.as_ref(), \
            Some(&token_info), &usage, &None, /*thread_name*/ None, /*forked_from*/ \
            None, Some(&rate_display), /*quota_plan*/ None, now, &model_slug, \
            /*collaboration_mode*/ None, /*reasoning_effort_override*/ None, );";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 80));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!(sanitized);" ]

(* src/status/tests.rs:2052 *)
let status_snapshot_cached_limits_hide_credits_without_flag () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model = Some(\"gpt-5.1-codex\".to_string());";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/tests\").abs());";
      Setup "let account_display = test_status_account_display();";
      Setup "let usage = TokenUsage { input_tokens: 900, cached_input_tokens: 200, \
            cache_write_input_tokens: 0, output_tokens: 350, reasoning_output_tokens: 0, \
            total_tokens: 1_450, };";
      Setup "let captured_at = chrono::Local .with_ymd_and_hms(2024, 9, 10, 11, 12, 13) \
            .single() .expect(\"timestamp\");";
      Setup "let snapshot = RateLimitSnapshot { limit_id: None, limit_name: None, \
            normal_model_slug: None, primary: Some(RateLimitWindow { used_percent: 60, \
            window_duration_mins: Some(300), resets_at: Some(reset_at_from(&captured_at, \
            /*seconds*/ 1_200)), }), secondary: Some(RateLimitWindow { used_percent: 35, \
            window_duration_min...";
      Setup "let rate_display = rate_limit_snapshot_display(&snapshot, captured_at);";
      Setup "let now = captured_at + ChronoDuration::minutes(20);";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = token_info_for(&model_slug, &config, &usage);";
      Setup "let composite = new_status_output( &config, account_display.as_ref(), \
            Some(&token_info), &usage, &None, /*thread_name*/ None, /*forked_from*/ \
            None, Some(&rate_display), /*quota_plan*/ None, now, &model_slug, \
            /*collaboration_mode*/ None, /*reasoning_effort_override*/ None, );";
      Setup "let mut rendered_lines = render_lines(&composite.display_lines(/*width*/ 80));";
      Act "if cfg!(windows) { for line in &mut rendered_lines { *line = \
            line.replace('\\\\', \"/\"); } }";
      Setup "let sanitized = sanitize_directory(rendered_lines).join(\"\\n\");";
      Snapshot "assert_snapshot!(sanitized);" ]

(* src/status/tests.rs:2127 *)
let status_context_window_uses_last_usage () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "config.model_context_window = Some(272_000);";
      Setup "let account_display = test_status_account_display();";
      Setup "let total_usage = TokenUsage { input_tokens: 12_800, cached_input_tokens: \
            0, cache_write_input_tokens: 0, output_tokens: 879, reasoning_output_tokens: \
            0, total_tokens: 102_000, };";
      Setup "let last_usage = TokenUsage { input_tokens: 12_800, cached_input_tokens: 0, \
            cache_write_input_tokens: 0, output_tokens: 879, reasoning_output_tokens: 0, \
            total_tokens: 13_679, };";
      Setup "let now = chrono::Local .with_ymd_and_hms(2024, 6, 1, 12, 0, 0) .single() \
            .expect(\"timestamp\");";
      Setup "let model_slug = get_model_offline_for_tests(config.model.as_deref());";
      Setup "let token_info = TokenUsageInfo { total_token_usage: total_usage.clone(), \
            last_token_usage: last_usage, model_context_window: \
            config.model_context_window, };";
      Setup "let composite = new_status_output( &config, account_display.as_ref(), \
            Some(&token_info), &total_usage, &None, /*thread_name*/ None, \
            /*forked_from*/ None, /*rate_limits*/ None, /*quota_plan*/ None, now, \
            &model_slug, /*collaboration_mode*/ None, /*reasoning_effort_override*/ \
            None, );";
      Setup "let rendered_lines = render_lines(&composite.display_lines(/*width*/ 80));";
      Setup "let context_line = rendered_lines .into_iter() .find(|line| \
            line.contains(\"Context window\")) .expect(\"context line\");";
      Check "assert!( context_line.contains(\"13.7K used / 272K\"), \"expected context \
            line to reflect last usage tokens, got: {context_line}\" );";
      Check "assert!( !context_line.contains(\"102K\"), \"context line should not use \
            total aggregated tokens, got: {context_line}\" );" ]

(* src/status/tests.rs:2193 *)
let status_permissions_include_executor_profile_root () =
  scenario
    [ Setup "let temp_home = TempDir::new().expect(\"temp home\");";
      Setup "let mut config = test_config(&temp_home).await;";
      Act "set_workspace_cwd(&mut config, test_path_buf(\"/workspace/repo\").abs());";
      Act "config .permissions .approval_policy \
            .set(AskForApproval::OnRequest.to_core()) .expect(\"set approval policy\");";
      Setup "let root = PathUri::parse(\"file://server/share/foreign\").expect(\"executo \
            r URI\");";
      Act "config .permissions .set_permission_profile_from_session_snapshot( \
            PermissionProfileSnapshot::active_with_profile_workspace_roots( \
            PermissionProfile::workspace_write_with_path_uris( \
            std::slice::from_ref(&root), NetworkSandboxPolicy::Restricted, \
            /*exclude_tmpdir_env_var*/ true, /*exclude_slash_tmp*/ true, ), ActivePe...";
      Snapshot "assert_snapshot!( permissions_text_for_width(&config, /*width*/ \
            160).expect(\"permissions line\"), @r\"Profile executor (workspace roots \
            [\\\\server\\share\\foreign], Ask for approval)\" );" ]

(* src/status/tests.rs:2226 *)
let reset_timestamps_follow_clock_preference () =
  scenario
    [ Setup "let captured_at = Local .with_ymd_and_hms( /*year*/ 2026, /*month*/ 9, \
            /*day*/ 21, /*hour*/ 0, /*min*/ 0, /*sec*/ 0, ) .single() .unwrap();";
      Setup "let labels = [ClockFormat::TwelveHour, ClockFormat::TwentyFourHour] \
            .into_iter() .flat_map(|clock_format| { [0, 12, 23, 24].map(|hours| { \
            super::helpers::format_reset_timestamp( captured_at + \
            ChronoDuration::hours(hours), captured_at, clock_format, ) }) }) \
            .collect::<Vec<_>>();";
      Snapshot "assert_snapshot!(labels.join(\"\\n\"), @\" 12:00 AM 12:00 PM 11:00 PM \
            12:00 AM on 22 Sep 00:00 12:00 23:00 00:00 on 22 Sep \");" ]

let all_scenarios =
  [ stale_monthly_limit_marks_fresh_rolling_snapshot_stale ();
    app_server_workspace_write_profile ();
    test_config ();
    set_workspace_cwd ();
    test_status_account_display ();
    token_info_for ();
    sanitize_directory ();
    reset_at_from ();
    permissions_text_for ();
    permissions_text_for_width ();
    status_snapshot_includes_reasoning_details ();
    status_snapshot_shows_chatgpt_plan_without_email ();
    status_permissions_non_default_workspace_write_uses_workspace_label ();
    status_permissions_named_read_only_profile_shows_builtin_label ();
    status_permissions_read_only_profile_shows_additional_writable_roots ();
    status_permissions_named_workspace_profile_shows_builtin_label ();
    status_permissions_workspace_auto_review_shows_reviewer_label ();
    status_permissions_named_profile_shows_additional_writable_roots ();
    status_permissions_workspace_roots_show_additional_directories ();
    status_permissions_workspace_roots_include_profile_defined_directories ();
    status_permissions_broadened_workspace_profile_shows_builtin_label ();
    status_permissions_user_defined_profile_shows_name ();
    status_snapshot_shows_active_user_defined_profile ();
    status_uses_server_provider_id_and_auth_requirement ();
    status_snapshot_shows_auto_review_permissions ();
    status_permissions_full_disk_managed_with_network_is_danger_full_access ();
    status_permissions_full_disk_managed_without_network_is_external_sandbox ();
    status_snapshot_includes_forked_from ();
    status_snapshot_includes_monthly_limit ();
    status_snapshot_provider_monthly_spend ();
    status_snapshot_includes_enterprise_monthly_credit_limit ();
    status_snapshot_uses_generic_limit_labels_for_unsupported_windows ();
    status_renders_unlimited_rounded_or_available_credits ();
    status_card_token_usage_excludes_cached_tokens ();
    status_wraps_long_paths_and_session_ids_without_losing_text ();
    status_snapshot_wraps_in_narrow_terminal ();
    status_snapshot_wraps_halfwidth_kana_in_narrow_terminal ();
    status_snapshot_shows_missing_limits_message ();
    status_snapshot_uses_default_reasoning_when_config_empty ();
    status_snapshot_shows_refreshing_limits_notice ();
    status_snapshot_includes_credits_and_limits ();
    status_snapshot_shows_unavailable_limits_message ();
    status_snapshot_treats_refreshing_empty_limits_as_unavailable ();
    status_snapshot_shows_stale_limits_message ();
    status_snapshot_cached_limits_hide_credits_without_flag ();
    status_context_window_uses_last_usage ();
    status_permissions_include_executor_profile_root ();
    reset_timestamps_follow_clock_preference () ]

(* ---- executable semantic pins ---- *)
(* status card pure wording: token compaction promotion,
   credit balance/status values and permission summaries
   behind the snapshot/permissions/limits scenarios. *)
let status_card_permissions_limits_pin =
  let module C = Codex_status_card in
  C.format_tokens_compact 0 = "0"
  && C.format_tokens_compact 999 = "999"
  && C.format_tokens_compact 1_500 = "1.5K"
  && C.format_tokens_compact 999_500 = "1M"
  && C.format_credit_balance "0" = Some "<$0.01"
  && C.format_credit_balance "12.345" = Some "$12.35"
  && C.format_credit_balance "junk" = None
  && C.status_permission_summary ~sandbox:"read-only"
       ~network:false
     = "read-only"
  && C.status_permission_summary ~sandbox:"workspace-write"
       ~network:true
     = "workspace with network access"
  && C.status_permission_summary ~sandbox:"danger-full-access"
       ~network:false
     = "full access"
  && C.token_usage_line
       { C.total = 1_500; C.input = 1_000; C.output = 500;
         C.context_window = None }
     = "1.5K total  (1K input + 500 output)"
