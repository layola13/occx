(* codex session lifecycle directives questions branch checks: body transcription.
   Upstream: app-server session lifecycle/fork, assistant directives, async question replies, auto-review denials, backend banners and branch summary tests
   at 52baeae (44 declarations), as ordered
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

(* ---- src/app_server_session.rs ---- *)

(* src/app_server_session.rs:5262 *)
let remote_resume_params_keep_cwd_without_overriding_saved_permissions () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = build_config(&temp_dir).await;";
      Setup "let remote_cwd = if cfg!(windows) { \
            std::path::PathBuf::from(\"/srv/remote/project\") } else { \
            std::path::PathBuf::from(r\"C:\\remote\\project\") };";
      Setup "let resume = thread_resume_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Remote), config, \
            ThreadId::new(), ThreadParamsMode::Remote, Some(remote_cwd.as_path()), \
            ResumeModelSettings::RestoreFromThread, \
            crate::resume_permissions::ResumePermissions::CURRENT_CONFIG, );";
      Check "assert_eq!(resume.cwd, Some(remote_cwd.to_string_lossy().to_string()));";
      Check "assert_eq!(resume.runtime_workspace_roots, None);" ]

(* src/app_server_session.rs:5286 *)
let sandbox_mode_preserves_workspace_metadata_at_the_destination () =
  scenario
    [ Setup "let workspace = tempfile::tempdir().expect(\"workspace\");";
      Setup "let cwd = workspace.path();";
      Act "std::fs::create_dir(cwd.join(\".git\")).expect(\"git metadata\");";
      Setup "let profile = PermissionProfile::from_legacy_sandbox_policy_for_cwd( \
            &codex_protocol::protocol::SandboxPolicy::new_workspace_write_policy(), cwd, );";
      Check "assert!(permission_profile_is_safely_represented_by_sandbox_mode( &profile, \
            cwd ));";
      Setup "let policy = profile .file_system_sandbox_policy() \
            .with_additional_writable_roots( cwd, \
            &[AbsolutePathBuf::from_absolute_path(cwd.join(\".git\")) .expect(\"absolute \
            metadata\")], );";
      Setup "let profile = PermissionProfile::from_runtime_permissions(&policy, \
            NetworkSandboxPolicy::Restricted);";
      Check "assert!(!permission_profile_is_safely_represented_by_sandbox_mode( \
            &profile, cwd ));" ]

(* src/app_server_session.rs:5312 *)
let sandbox_mode_does_not_project_non_cwd_write_roots_for_remote_sessions () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace/project\").abs();";
      Setup "let extra_root = test_path_buf(\"/workspace/cache\").abs();";
      Setup "let permission_profile: PermissionProfile = PermissionProfile::Managed { \
            network: NetworkSandboxPolicy::Restricted, file_system: \
            ManagedFileSystemPermissions::Restricted { entries: vec![ \
            FileSystemSandboxEntry { path: FileSystemPath::Special { value: \
            FileSystemSpecialPath::Root, }, access: FileSystemAccessMode::Read...";
      Check "assert_eq!( sandbox_mode_from_permission_profile(&permission_profile, \
            cwd.as_path()), Some(codex_app_server_protocol::SandboxMode::ReadOnly) );";
      Check "assert!(!permission_profile_is_safely_represented_by_sandbox_mode( \
            &permission_profile, cwd.as_path(), ));" ]

(* src/app_server_session.rs:5347 *)
let sandbox_mode_projects_cwd_write_for_remote_sessions () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace/project\").abs();";
      Setup "let permission_profile: PermissionProfile = PermissionProfile::Managed { \
            network: NetworkSandboxPolicy::Restricted, file_system: \
            ManagedFileSystemPermissions::Restricted { entries: vec![ \
            FileSystemSandboxEntry { path: FileSystemPath::Special { value: \
            FileSystemSpecialPath::Root, }, access: FileSystemAccessMode::Read...";
      Check "assert_eq!( sandbox_mode_from_permission_profile(&permission_profile, \
            cwd.as_path()), Some(codex_app_server_protocol::SandboxMode::WorkspaceWrite) );" ]

(* src/app_server_session.rs:5379 *)
let thread_lifecycle_params_forward_explicit_remote_cwd_override_for_remote_sessions () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = build_config(&temp_dir).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let remote_cwd = PathBuf::from(\"repo/on/server\");";
      Setup "let expected_sandbox = sandbox_mode_from_permission_profile( \
            &config.permissions.effective_permission_profile(), config.cwd.as_path(), );";
      Setup "let start = thread_start_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Remote), &config, \
            ThreadParamsMode::Remote, Some(remote_cwd.as_path()), \
            /*session_start_source*/ None, );";
      Setup "let resume = thread_resume_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Remote), \
            config.clone(), thread_id, ThreadParamsMode::Remote, \
            Some(remote_cwd.as_path()), ResumeModelSettings::Launch { model: None, \
            effort: None, }, crate::resume_permissions::ResumePermissions::CURRENT_CONFI \
            G, );";
      Setup "let fork = thread_fork_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Remote), config, \
            thread_id, ThreadParamsMode::Remote, Some(remote_cwd.as_path()), );";
      Check "assert_eq!(start.cwd.as_deref(), Some(\"repo/on/server\"));";
      Check "assert_eq!(resume.cwd.as_deref(), Some(\"repo/on/server\"));";
      Check "assert_eq!(fork.cwd.as_deref(), Some(\"repo/on/server\"));";
      Check "assert_eq!(start.runtime_workspace_roots, None);";
      Check "assert_eq!(resume.runtime_workspace_roots, None);";
      Check "assert_eq!(fork.runtime_workspace_roots, None);";
      Check "assert_eq!(start.model_provider, None);";
      Check "assert_eq!(resume.model_provider, None);";
      Check "assert_eq!(fork.model_provider, None);";
      Check "assert_eq!(start.sandbox, expected_sandbox);";
      Check "assert_eq!(resume.sandbox, None);";
      Check "assert_eq!(fork.sandbox, expected_sandbox);";
      Check "assert_eq!(start.permissions, None);";
      Check "assert_eq!(resume.permissions, None);";
      Check "assert_eq!(fork.permissions, None);";
      Check "assert_eq!(start.thread_source, Some(ThreadSource::User));";
      Check "assert_eq!(fork.thread_source, Some(ThreadSource::User));" ]

(* src/app_server_session.rs:5436 *)
let thread_lifecycle_params_forward_config_overrides_and_service_tier () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let mut config = build_config(&temp_dir).await;";
      Act "config.model_reasoning_effort = Some(ReasoningEffort::High);";
      Act "config.model_reasoning_summary = Some(ReasoningSummary::Detailed);";
      Act "config.model_verbosity = Some(Verbosity::Low);";
      Act "config .web_search_mode .set(WebSearchMode::Disabled) .expect(\"test web \
            search mode should be allowed\");";
      Act "config.bypass_hook_trust = true;";
      Act "config.service_tier = Some(ServiceTier::Fast.request_value().to_string());";
      Setup "let thread_id = ThreadId::new();";
      Setup "let start = thread_start_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Embedded), &config, \
            ThreadParamsMode::Embedded, /*remote_cwd_override*/ None, \
            /*session_start_source*/ None, );";
      Setup "let resume = thread_resume_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Embedded), \
            config.clone(), thread_id, ThreadParamsMode::Embedded, \
            /*remote_cwd_override*/ None, ResumeModelSettings::Launch { model: None, \
            effort: Some(serde_json::json!(\"high\")), }, \
            crate::resume_permissions::Resu...";
      Setup "let fork = thread_fork_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Embedded), config, \
            thread_id, ThreadParamsMode::Embedded, /*remote_cwd_override*/ None, );";
      Setup "let expected_service_tier = \
            Some(Some(ServiceTier::Fast.request_value().to_string()));";
      Check "assert_eq!(start.service_tier, expected_service_tier);";
      Check "assert_eq!(resume.service_tier, expected_service_tier);";
      Check "assert_eq!(fork.service_tier, expected_service_tier);";
      Setup "let string = |value: &str| serde_json::Value::String(value.to_string());";
      Setup "let expected_config = HashMap::from([ \
            (\"model_reasoning_effort\".to_string(), string(\"high\")), \
            (\"bypass_hook_trust\".to_string(), true.into()), ]);";
      Check "assert_eq!(start.config, Some(expected_config.clone()));";
      Check "assert_eq!(resume.config, Some(expected_config.clone()));";
      Check "assert_eq!(fork.config, Some(expected_config));" ]

(* src/app_server_session.rs:5492 *)
let config_overrides_forward_explicit_summary_verbosity_and_web_search () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let workspace = home.path().join(\"workspace\");";
      Act "std::fs::create_dir_all(workspace.join(\".codex\"))?;";
      Act "std::fs::write( home.path().join(\"config.toml\"), format!( \
            \"model_reasoning_summary = \\\"concise\\\"\\nmodel_verbosity = \
            \\\"low\\\"\\nweb_search = \\\"disabled\\\"\\npersonality = \
            \\\"none\\\"\\n[projects.{}]\\ntrust_level = \\\"trusted\\\"\\n\", \
            toml::Value::String(workspace.to_string_lossy().into_owned()), ), )?;";
      Setup "let profile = AbsolutePathBuf::from_absolute_path(home.path().join(\"work.c \
            onfig.toml\"))?;";
      Act "std::fs::write( &profile, \"model_reasoning_summary = \
            \\\"detailed\\\"\\nmodel_verbosity = \\\"high\\\"\\nweb_search = \
            \\\"cached\\\"\\n\", )?;";
      Check "for (selected_profile, project, cli, expected) in [ (false, false, false, \
            [None, None, None]), ( true, false, false, [Some(\"detailed\"), \
            Some(\"high\"), Some(\"cached\")], ), ( false, false, true, [Some(\"auto\"), \
            Some(\"medium\"), Some(\"live\")], ), ( true, false, true, [Some(\"auto\"), \
            Some(\"medium\"), Some(\"live\")], ), (true,...";
      Act "Ok(())" ]

(* src/app_server_session.rs:5601 *)
let thread_resume_params_can_restore_persisted_model_settings () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let mut config = build_config(&temp_dir).await;";
      Act "config.model = Some(\"configured-model\".to_string());";
      Act "config.model_provider_id = \"configured-provider\".to_string();";
      Act "config.model_reasoning_effort = Some(ReasoningEffort::Ultra);";
      Act "config.model_reasoning_summary = Some(ReasoningSummary::Detailed);";
      Check "for (model, effort) in [ (None, None), (Some(\"launch-model\"), None), \
            (None, Some(\"low\")), ] { let settings = if model.is_some() || \
            effort.is_some() { ResumeModelSettings::Launch { model: \
            model.map(str::to_owned), effort: effort.map(Into::into), } } else { \
            ResumeModelSettings::RestoreFromThread }; let params = thread..." ]

(* src/app_server_session.rs:5644 *)
let thread_resume_params_can_rejoin_without_overriding_existing_settings () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = build_config(&temp_dir).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let params = thread_resume_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Embedded), config, \
            thread_id, ThreadParamsMode::Embedded, /*remote_cwd_override*/ None, \
            ResumeModelSettings::PreserveExistingThread, \
            crate::resume_permissions::ResumePermissions::CURRENT_CONFIG, );";
      Check "assert_eq!( params, ThreadResumeParams { thread_id: thread_id.to_string(), \
            ..ThreadResumeParams::default() } );" ]

(* src/app_server_session.rs:5669 *)
let connected_thread_start_preserves_flex_without_catalog_support () =
  scenario
    [ Check "for fast_mode_enabled in [false, true] { let codex_home = \
            tempfile::tempdir()?; let server_config = build_config(&codex_home).await; \
            let mut config = server_config.clone(); config.model = \
            Some(\"gpt-5.5\".to_string()); config.service_tier = \
            Some(ServiceTier::Flex.request_value().to_string()); config .features \
            .set_ena...";
      Act "Ok(())" ]

(* src/app_server_session.rs:5707 *)
let persisted_resume_does_not_forward_implicit_service_tier () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let mut config = build_config(&codex_home).await;";
      Act "config.model = Some(\"gpt-5.5\".to_string());";
      Act "config.service_tier = None;";
      Act "config .features .enable(Feature::FastMode) .expect(\"enable fast mode\");";
      Setup "let thread_id = ThreadId::from_string( &create_fake_rollout( \
            codex_home.path(), \"2025-01-05T12-00-00\", \"2025-01-05T12:00:00Z\", \
            \"Saved user message\", Some(config.model_provider_id.as_str()), \
            /*git_info*/ None, ) .expect(\"create source rollout\"), )?;";
      Setup "let mut app_server = crate::start_embedded_app_server_for_picker(&config).a \
            wait?;";
      Setup "let mut preset = crate::test_support::TEST_MODEL_PRESETS .iter() \
            .find(|preset| preset.model == \"gpt-5.5\") .expect(\"gpt-5.5 test preset\") \
            .clone();";
      Act "preset.service_tiers = vec![ModelServiceTier { id: \
            ServiceTier::Fast.request_value().to_string(), name: \"fast\".to_string(), \
            description: \"Fast tier\".to_string(), }];";
      Act "preset.default_service_tier = \
            Some(ServiceTier::Fast.request_value().to_string());";
      Act "app_server.catalogs.insert( /*provider*/ None, vec![preset], /*definition*/ \
            None, );";
      Act "config.service_tier = Some(\"flex\".into());";
      Setup "let local = crate::test_support::client_settings(&config);";
      Setup "let forked = app_server .fork_thread(&local, config.clone(), thread_id) \
            .await?;";
      Check "assert_eq!(forked.session.service_tier, None);";
      Setup "let mut disabled = config.clone();";
      Act "disabled.features.disable(Feature::FastMode)?;";
      Act "disabled.features.disable(Feature::UltrafastMode)?;";
      Check "assert_eq!( app_server.request_service_tier( Some(\"default\"), \
            config.model.as_deref(), &disabled, &local ), Some(Some(\"default\".into())) );";
      Setup "let resumed = app_server .resume_thread( &local, config.clone(), thread_id, \
            ResumeModelSettings::RestoreFromThread, ) .await?;";
      Check "assert_eq!(resumed.session.service_tier, None);";
      Act "// The same slug has a Fast default only on the newly selected provider. let \
            mut parent = config.clone();";
      Act "parent.service_tier = None;";
      Act "app_server.catalogs = crate::model_catalog::ProviderCatalogs::new( \
            Some(\"other\".into()), app_server.catalogs.models(&None).to_vec(), \
            /*definition*/ None, );";
      Setup "let forked = app_server .fork_thread_at( &local, parent, \
            /*parent_permissions*/ None, thread_id, /*last_turn_id*/ None, \
            /*before_turn_id*/ None, ForkGoalContinuation::StartIfIdle, \
            /*selected_profile*/ None, ) .await?;";
      Check "assert_eq!(forked.session.service_tier, None);";
      Check "assert_eq!(forked.session.model_provider_id, config.model_provider_id);";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/app_server_session.rs:5802 *)
let side_fork_skips_parent_title_lookup_but_normal_ephemeral_fork_keeps_it () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = build_config(&codex_home).await;";
      Setup "let source_thread_id = ThreadId::from_string( &create_fake_rollout( \
            codex_home.path(), \"2025-01-05T12-00-00\", \"2025-01-05T12:00:00Z\", \
            \"Saved user message\", Some(config.model_provider_id.as_str()), \
            /*git_info*/ None, ) .expect(\"create source rollout\"), )?;";
      Setup "let local_settings = crate::test_support::client_settings(&config);";
      Setup "let mut app_server = crate::start_embedded_app_server_for_picker(&config).a \
            wait?;";
      Act "app_server .resume_thread( &local_settings, config.clone(), source_thread_id, \
            ResumeModelSettings::RestoreFromThread, ) .await?;";
      Act "app_server .thread_set_name(source_thread_id, \"Source thread\".to_string()) \
            .await?;";
      Setup "let mut ephemeral_config = config;";
      Act "ephemeral_config.ephemeral = true;";
      Setup "let normal_ephemeral_fork = app_server .fork_thread(&local_settings, \
            ephemeral_config.clone(), source_thread_id) .await?;";
      Setup "let side_fork = app_server .fork_side_thread( &local_settings, \
            ephemeral_config, /*parent_permissions*/ None, source_thread_id, \
            /*selected_profile*/ None, crate::app_server_session::SideChatStorage::Tempo \
            rary, ) .await?;";
      Check "assert_eq!( normal_ephemeral_fork.session.fork_parent_title.as_deref(), \
            Some(\"Source thread\") );";
      Check "assert_eq!(side_fork.session.fork_parent_title, None);";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/app_server_session.rs:5857 *)
let ephemeral_paginated_fork_skips_unsupported_history_hydration () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir()?;";
      Setup "let config = build_config(&codex_home).await;";
      Setup "let source_thread_id = ThreadId::from_string( \
            &create_fake_paginated_rollout( codex_home.path(), \"2025-01-05T12-00-00\", \
            \"2025-01-05T12:00:00Z\", \"Saved user message\", \
            Some(config.model_provider_id.as_str()), /*git_info*/ None, ) \
            .map_err(|error| { color_eyre::eyre::eyre!(\"failed to create paginated \
            rollout: {error}\")...";
      Setup "let mut app_server = crate::start_embedded_app_server_for_picker(&config).a \
            wait?;";
      Setup "let mut ephemeral_config = config;";
      Act "ephemeral_config.ephemeral = true;";
      Setup "let fork = app_server .fork_thread( \
            &crate::test_support::client_settings(&ephemeral_config), ephemeral_config, \
            source_thread_id, ) .await?;";
      Check "assert_eq!(fork.session.forked_from_id, Some(source_thread_id));";
      Check "assert!(fork.turns.is_empty());";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/app_server_session.rs:5892 *)
let side_fork_uses_one_request_for_long_paginated_history () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = build_config(&codex_home).await;";
      Setup "let mut local_settings = crate::test_support::client_settings(&config);";
      Act "local_settings.tui.terminal_resize_reflow_max_rows = Some(100);";
      Setup "let filename_ts = \"2025-01-05T12-00-00\";";
      Setup "let source_id = create_fake_paginated_rollout( codex_home.path(), \
            filename_ts, \"2025-01-05T12:00:00Z\", \"Saved user message\", \
            Some(config.model_provider_id.as_str()), /*git_info*/ None, ) \
            .expect(\"create long paginated source rollout\");";
      Setup "let source_path = app_test_support::rollout_path(codex_home.path(), \
            filename_ts, source_id.as_str());";
      Setup "let mut contents = std::fs::read_to_string(&source_path)?;";
      Setup "let rollout_line = |ordinal: usize, payload: serde_json::Value| { \
            serde_json::json!({ \"timestamp\": \"2025-01-05T12:00:00Z\", \"type\": \
            \"event_msg\", \"payload\": payload, \"ordinal\": ordinal, }) };";
      Setup "let started = rollout_line( /*ordinal*/ 3, serde_json::json!({ \"type\": \
            \"task_started\", \"turn_id\": \"long-history-turn\", \
            \"model_context_window\": null, }), );";
      Act "contents.push_str(&format!(\"{started}\\n\"));";
      Act "for index in 0..256 { let item = rollout_line( index + 4, serde_json::json!({ \
            \"type\": \"item_completed\", \"thread_id\": source_id, \"turn_id\": \
            \"long-history-turn\", \"item\": { \"type\": \"UserMessage\", \"id\": \
            format!(\"long-history-user-{index}\"), \"content\": [{ \"type\": \"text\", \
            \"text\": format!(\"long history message {index}\"), }...";
      Act "std::fs::write(source_path, contents)?;";
      Setup "let source_thread_id = ThreadId::from_string(source_id.as_str())?;";
      Setup "let mut app_server = crate::start_embedded_app_server_for_picker(&config).a \
            wait?;";
      Setup "let resumed = app_server .resume_thread( &local_settings, config.clone(), \
            source_thread_id, ResumeModelSettings::RestoreFromThread, ) .await?;";
      Setup "let loaded_items: usize = resumed.turns.iter().map(|turn| \
            turn.items.len()).sum();";
      Check "assert!(loaded_items <= HISTORY_ITEM_PAGE_LIMIT as usize);";
      Check "assert!(app_server.has_older_history(source_thread_id));";
      Setup "let mut side_config = config;";
      Act "side_config.ephemeral = true;";
      Setup "let next_request_id = app_server.next_request_id;";
      Setup "let side = app_server .fork_side_thread( &local_settings, side_config, \
            /*parent_permissions*/ None, source_thread_id, /*selected_profile*/ None, \
            crate::app_server_session::SideChatStorage::Temporary, ) .await?;";
      Check "assert_eq!(app_server.next_request_id, next_request_id + 1);";
      Check "assert_eq!(side.session.forked_from_id, Some(source_thread_id));";
      Check "assert_eq!(side.turns, Vec::<Turn>::new());";
      Check "assert!(app_server.has_older_history(source_thread_id));";
      Check "assert!( !app_server .history_pagination \
            .contains_key(&side.session.thread_id) );";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/app_server_session.rs:5991 *)
let thread_fork_params_forward_instruction_overrides () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let mut config = build_config(&temp_dir).await;";
      Act "config.base_instructions = Some(\"Base override.\".to_string());";
      Act "config.base_instructions_provenance = Some(BaseInstructionsProvenance::Custom);";
      Act "config.developer_instructions = Some(\"Developer override.\".to_string());";
      Setup "let thread_id = ThreadId::new();";
      Setup "let params = thread_fork_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Embedded), \
            config.clone(), thread_id, ThreadParamsMode::Embedded, \
            /*remote_cwd_override*/ None, );";
      Check "assert_eq!(params.base_instructions.as_deref(), Some(\"Base override.\"));";
      Check "assert_eq!( params.developer_instructions.as_deref(), Some(\"Developer \
            override.\") );";
      Act "config.base_instructions_provenance = Some(BaseInstructionsProvenance::Model \
            { model: \"gpt-5.2\".to_string(), });";
      Setup "let params = thread_fork_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Remote), config, \
            thread_id, ThreadParamsMode::Remote, /*remote_cwd_override*/ None, );";
      Check "assert_eq!(params.base_instructions, None);" ]

(* src/app_server_session.rs:6028 *)
let cloud_fork_opens_only_the_child_and_reports_its_id_on_failure () =
  scenario
    [ Act "use codex_app_server_client::CloudOperation;";
      Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = build_config(&temp_dir).await;";
      Setup "let (client, mut commands, _events) = \
            codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Setup "let mut app_server = AppServerSession::new( \
            crate::backend_id::BackendId::new(), AppServerClient::Cloud(client), \
            ThreadParamsMode::Cloud, );";
      Setup "let parent = ThreadId::new();";
      Setup "let settings = crate::test_support::client_settings(&config);";
      Setup "let (invalid, ()) = tokio::join!( app_server.fork_thread(&settings, \
            config.clone(), parent), async { let fork = commands.recv().await.unwrap(); \
            let alias = parent.to_string().replace('-', \"\"); \
            fork.response.send(Ok(Ok(alias.into()))).unwrap(); } );";
      Check "assert!(invalid.unwrap_err().to_string().contains(\"invalid fork ID\"));";
      Setup "let child = \"019b7d6d-65cc-75b5-bf5b-74f249456a23\";";
      Setup "let worker = tokio::spawn(async move { let fork = \
            commands.recv().await.unwrap(); assert!(matches!(fork.operation, \
            CloudOperation::ForkThread { thread_id, last_turn_id: None } if thread_id == \
            parent.to_string())); fork.response.send(Ok(Ok(child.into()))).unwrap(); let \
            prepare = commands.recv().await.unwrap(); let Cl...";
      Setup "let error = app_server .fork_thread_with_permission_mode( &settings, \
            config, parent, ForkPermissionMode::Launch(Default::default()), ) .await \
            .expect_err(\"the attachment failed\");";
      Act "worker.await.unwrap();";
      Setup "let message = error.to_string();";
      Snapshot "insta::assert_snapshot!(message.lines().next().unwrap(), @\"Fork \
            created. To open it, run codex --cloud resume \
            019b7d6d-65cc-75b5-bf5b-74f249456a23.\");";
      Check "assert!(message.contains(\"offline\"));" ]

(* src/app_server_session.rs:6089 *)
let side_fork_excludes_turns_without_clearing_regular_ephemeral_fork () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let mut config = build_config(&codex_home).await;";
      Act "config.ephemeral = true;";
      Setup "let thread_id = ThreadId::from_string( &create_fake_rollout( \
            codex_home.path(), \"2025-01-05T12-00-00\", \"2025-01-05T12:00:00Z\", \
            \"Saved user message\", Some(config.model_provider_id.as_str()), \
            /*git_info*/ None, ) .expect(\"create rollout\"), )?;";
      Setup "let local_settings = crate::test_support::client_settings(&config);";
      Setup "let mut app_server = crate::start_embedded_app_server_for_picker(&config).a \
            wait?;";
      Setup "let regular = app_server .fork_thread(&local_settings, config.clone(), \
            thread_id) .await?;";
      Setup "let side = app_server .fork_side_thread( &local_settings, config, \
            /*parent_permissions*/ None, thread_id, /*selected_profile*/ None, \
            crate::app_server_session::SideChatStorage::Temporary, ) .await?;";
      Check "assert_eq!(regular.turns.len(), 1);";
      Check "assert!(matches!( regular.turns[0].items.as_slice(), \
            [codex_app_server_protocol::ThreadItem { payload: \
            codex_app_server_protocol::ThreadItemPayload::UserMessage { content, .. }, \
            .. }] if content == &[UserInput::Text { text: \"Saved user \
            message\".to_string(), text_elements: Vec::new(), }] ));";
      Check "assert_eq!(side.turns, Vec::<Turn>::new());";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/app_server_session.rs:6136 *)
let terminal_visualization_instructions_are_gated_for_all_tui_thread_flows () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let mut config = build_config(&temp_dir).await;";
      Act "config.developer_instructions = Some(\"Developer override.\".to_string());";
      Setup "let thread_id = ThreadId::new();";
      Setup "let control_start = thread_start_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Embedded), &config, \
            ThreadParamsMode::Embedded, /*remote_cwd_override*/ None, \
            /*session_start_source*/ None, );";
      Setup "let control_resume = thread_resume_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Embedded), \
            config.clone(), thread_id, ThreadParamsMode::Embedded, \
            /*remote_cwd_override*/ None, ResumeModelSettings::Launch { model: None, \
            effort: None, }, crate::resume_permissions::ResumePermissions::CURR...";
      Setup "let control_fork = thread_fork_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Embedded), \
            config.clone(), thread_id, ThreadParamsMode::Embedded, \
            /*remote_cwd_override*/ None, );";
      Check "assert_eq!(control_start.developer_instructions, None);";
      Check "assert_eq!(control_resume.developer_instructions, None);";
      Check "assert_eq!( control_fork.developer_instructions.as_deref(), \
            Some(\"Developer override.\") );";
      Setup "let _ = config .features .enable(Feature::TerminalVisualizationInstructions);";
      Setup "let treatment_start = thread_start_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Embedded), &config, \
            ThreadParamsMode::Embedded, /*remote_cwd_override*/ None, \
            /*session_start_source*/ None, );";
      Setup "let treatment_resume = thread_resume_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Embedded), \
            config.clone(), thread_id, ThreadParamsMode::Embedded, \
            /*remote_cwd_override*/ None, ResumeModelSettings::Launch { model: None, \
            effort: None, }, crate::resume_permissions::ResumePermissions::CU...";
      Setup "let treatment_fork = thread_fork_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Embedded), config, \
            thread_id, ThreadParamsMode::Embedded, /*remote_cwd_override*/ None, );";
      Setup "let expected = format!( \"Developer override.\\n\\n{}\", \
            crate::terminal_visualization_instructions::TERMINAL_VISUALIZATION_INSTRUCTI \
            ONS );";
      Check "assert_eq!( treatment_start.developer_instructions.as_deref(), \
            Some(expected.as_str()) );";
      Check "assert_eq!( treatment_resume.developer_instructions.as_deref(), \
            Some(expected.as_str()) );";
      Check "assert_eq!( treatment_fork.developer_instructions.as_deref(), \
            Some(expected.as_str()) );" ]

(* src/app_server_session.rs:6225 *)
let resume_response_restores_turns_from_thread_items () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = build_config(&temp_dir).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let forked_from_id = ThreadId::new();";
      Setup "let read_only_profile = PermissionProfile::read_only();";
      Setup "let mut response = ThreadResumeResponse { disabled_plugin_ids: Vec::new(), \
            thread: codex_app_server_protocol::Thread { originator: None, environments: \
            Some(vec![codex_app_server_protocol::ThreadEnvironment { environment_id: \
            \"remote\".into(), cwd: LegacyAppPathString::from_string(\"/executor/work\") \
            , runtime_workspace_r...";
      Setup "let started = started_thread_from_resume_response( response.clone(), \
            &crate::test_support::client_settings(&config), ThreadSettingsOwner::Client, \
            /*cwd_convention*/ None, ) .await .expect(\"resume response should map\");";
      Check "assert_eq!(started.session.forked_from_id, Some(forked_from_id));";
      Check "assert_eq!( started.session.runtime_workspace_roots, response \
            .runtime_workspace_roots .clone() .into_iter() .map(PathUri::try_from) \
            .collect::<Result<Vec<_>, _>>() .unwrap() );";
      Check "assert_eq!( started.session.instruction_source_paths, \
            response.instruction_source_path_uris() );";
      Check "assert_eq!(started.session.permission_profile, read_only_profile);";
      Setup "let mut interrupted = response.thread.turns[0].clone();";
      Act "interrupted.status = TurnStatus::Interrupted;";
      Check "assert_eq!(started.turns, vec![interrupted]);";
      Check "assert!(!started.blocks_direct_input);";
      Act "// The first prompt after resume must preserve the server's restored mode. \
            let (mut chat, _sender, _events, mut commands) = \
            crate::chatwidget::tests::helpers::make_chatwidget_manual_with_sender().await;";
      Act "chat.handle_thread_session(started.session);";
      Act "chat.replay_thread_turns( started.turns, \
            crate::chatwidget::ReplayKind::ResumeInitialMessages, );";
      Snapshot "insta::assert_snapshot!( \"resumed_plan_mode\", \
            crate::chatwidget::tests::helpers::normalize_snapshot_paths( \
            crate::chatwidget::tests::helpers::render_bottom_popup(&chat, /*width*/ 40), \
            ) );";
      Act "chat.handle_paste(\"Continue planning\".to_string());";
      Act "chat.handle_key_event(crossterm::event::KeyCode::Enter.into());";
      Setup "let submitted_mode = std::iter::from_fn(|| \
            commands.try_recv().ok()).find_map(|command| { if let \
            crate::app_command::AppCommand::UserTurn { collaboration_mode, .. } = \
            command { Some(collaboration_mode) } else { None } });";
      Check "assert_eq!(submitted_mode, Some(response.collaboration_mode.clone()));";
      Setup "let embedded_config = ConfigBuilder::default() \
            .codex_home(temp_dir.path().join(\"embedded-codex-home\")) \
            .harness_overrides(ConfigOverrides { default_permissions: \
            Some(BUILT_IN_PERMISSION_PROFILE_WORKSPACE.to_string()), \
            ..ConfigOverrides::default() }) .build() .await .expect(\"config should \
            build\");";
      Act "response.thread.status = ThreadStatus::Active { active_flags: Vec::new(), };";
      Setup "let mut multi = response.clone();";
      Act "multi .thread .environments .as_mut() .expect(\"remote environment\") \
            .push(codex_app_server_protocol::ThreadEnvironment { environment_id: \
            \"local\".into(), cwd: response.cwd.clone(), runtime_workspace_roots: \
            vec![response.cwd.clone()], });";
      Act "multi.runtime_workspace_roots.clear();";
      Setup "let started = started_thread_from_resume_response( multi, \
            &crate::test_support::client_settings(&embedded_config), \
            ThreadSettingsOwner::Client, /*cwd_convention*/ None, ) .await \
            .expect(\"embedded resume response should map\");";
      Check "assert_eq!(started.turns, response.thread.turns);";
      Check "assert_eq!(started.session.permission_profile, read_only_profile);";
      Check "assert_eq!( started.session.runtime_workspace_roots, [started.session.cwd] );";
      Setup "let mut thread = response.thread.clone();";
      Setup "let mut empty_roots_response = response.clone();";
      Act "empty_roots_response.runtime_workspace_roots = Vec::new();";
      Setup "let server_cwd = r\"/\\repo\";";
      Act "empty_roots_response.cwd = LegacyAppPathString::from_string(server_cwd);";
      Setup "let started = started_thread_from_resume_response( empty_roots_response, \
            &crate::test_support::client_settings(&config), ThreadSettingsOwner::Client, \
            Some(PathConvention::Posix), ) .await .expect(\"resume response should map\");";
      Check "assert_eq!(started.session.runtime_workspace_roots, Vec::new());";
      Check "assert_eq!( started.session.cwd.infer_path_convention(), \
            Some(PathConvention::Posix) );";
      Check "assert_eq!( started.session.cwd.inferred_native_path_string(), server_cwd );";
      Act "// Cloud can filter every item in its newest page while older prompts remain. \
            thread.history_mode = ThreadHistoryMode::Paginated;";
      Act "thread.status = ThreadStatus::Idle;";
      Setup "let mut turn = thread.turns.pop().unwrap();";
      Setup "let prompt = turn.items.remove(0);";
      Act "turn.items.clear();";
      Act "turn.items_view = codex_app_server_protocol::TurnItemsView::NotLoaded;";
      Setup "let (client, mut commands, _events) = \
            codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Setup "let mut server = AppServerSession::new( \
            crate::backend_id::BackendId::new(), AppServerClient::Cloud(client), \
            ThreadParamsMode::Cloud, );";
      Setup "let worker = tokio::spawn(async move { while let Some(command) = \
            commands.recv().await { let codex_app_server_client::CloudOperation::Request \
            (request) = command.operation else { panic!(\"expected history request\"); \
            }; let reply = match *request { ClientRequest::ThreadTurnsList { .. } => \
            json!({\"data\": [turn]}), Clien...";
      Setup "let mut settings = crate::test_support::client_settings(&config);";
      Act "settings.transcript_mode = crate::transcript_mode::TranscriptMode::Terminal;";
      Act "settings.tui.terminal_resize_reflow_max_rows = Some(1);";
      Act "server .hydrate_initial_thread_history( &mut thread, /*turn_cursor*/ None, \
            /*item_cursor*/ None, Some(&config), Some(&settings), \
            HistoryHydrationScope::Initial, ) .await .expect(\"Cloud history should load \
            past a hidden page\");";
      Act "// Activation was idle, but the unanchored Cloud page includes a live turn. \
            response.thread = thread.clone();";
      Act "response.sandbox = codex_app_server_protocol::SandboxPolicy::WorkspaceWrite { \
            writable_roots: response.runtime_workspace_roots.clone(), network_access: \
            true, exclude_tmpdir_env_var: true, exclude_slash_tmp: false, };";
      Setup "let profile = response.sandbox.permission_profile_template().unwrap();";
      Setup "let started = started_thread_from_resume_response( response, &settings, \
            ThreadSettingsOwner::Server, /*cwd_convention*/ None, ) .await .unwrap();";
      Setup "let session = started.session;";
      Check "assert_eq!(session.permission_profile, profile);";
      Check "assert_eq!(session.confirmed_permissions.unwrap().profile, profile);";
      Check "assert_eq!(started.turns, thread.turns);";
      Setup "let cells = crate::thread_transcript::thread_to_transcript_cells( thread, \
            crate::thread_transcript::RawReasoningVisibility::Hidden, /*config*/ None, );";
      Setup "let lines = cells[0].display_lines(/*width*/ 80);";
      Snapshot "insta::assert_snapshot!(lines.get(1).map(ToString::to_string).unwrap_or_ \
            default(), @\"› hello from history\");";
      Setup "let next = server.begin_older_history_page(thread_id);";
      Check "assert_eq!(next.as_deref(), Some(\"oldest\"));";
      Act "drop(server);";
      Act "worker.await.unwrap();" ]

(* src/app_server_session.rs:6552 *)
let session_configured_populates_history_metadata () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = build_config(&temp_dir).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let history_config = codex_message_history::HistoryConfig::new(config.codex \
            _home.clone(), &config.history);";
      Act "codex_message_history::append_entry(\"older\", &thread_id, &history_config) \
            .await .expect(\"history append should succeed\");";
      Act "codex_message_history::append_entry(\"newer\", &thread_id, &history_config) \
            .await .expect(\"history append should succeed\");";
      Setup "let session = thread_session_state_from_thread_response( \
            &thread_id.to_string(), /*environments*/ None, /*forked_from_id*/ None, \
            Some(\"restore\".to_string()), /*rollout_path*/ None, \
            \"gpt-5.4\".to_string(), \"openai\".to_string(), /*service_tier*/ None, \
            AskForApproval::Never, codex_protocol::config_types::ApprovalsReview...";
      Check "assert_eq!(session.confirmed_permissions, None);";
      Setup "let metadata = session .message_history .expect(\"session should include \
            message-history metadata\");";
      Check "assert_ne!(metadata.log_id, 0);";
      Check "assert_eq!(metadata.entry_count, 2);" ]

(* src/app_server_session.rs:6599 *)
let session_configured_preserves_fork_source_thread_id () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = build_config(&temp_dir).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let forked_from_id = ThreadId::new();";
      Setup "let session = thread_session_state_from_thread_response( \
            &thread_id.to_string(), /*environments*/ None, \
            Some(forked_from_id.to_string()), Some(\"restore\".to_string()), \
            /*rollout_path*/ None, \"gpt-5.4\".to_string(), \"openai\".to_string(), \
            /*service_tier*/ None, AskForApproval::Never, \
            codex_protocol::config_types::Approv...";
      Check "assert_eq!(session.forked_from_id, Some(forked_from_id));";
      Check "assert_eq!( session.confirmed_permissions.unwrap().profile, \
            PermissionProfile::Disabled );";
      Check "assert_eq!(session.permission_profile, PermissionProfile::read_only());" ]

(* src/app_server_session.rs:6637 *)
let status_account_display_from_auth_mode_uses_remapped_plan_labels () =
  scenario
    [ Setup "let business = status_account_display_from_auth_mode( \
            Some(AuthMode::Chatgpt), Some(codex_protocol::account::PlanType::EnterpriseC \
            bpUsageBased), );";
      Check "assert!(matches!( business, Some(StatusAccountDisplay::ChatGpt { email: \
            None, plan: Some(ref plan), .. }) if plan == \"Enterprise\" ));";
      Setup "let team = status_account_display_from_auth_mode( Some(AuthMode::Chatgpt), \
            Some(codex_protocol::account::PlanType::SelfServeBusinessUsageBased), );";
      Check "assert!(matches!( team, Some(StatusAccountDisplay::ChatGpt { email: None, \
            plan: Some(ref plan), .. }) if plan == \"Business\" ));";
      Setup "let business_prolite = status_account_display_from_auth_mode( \
            Some(AuthMode::Chatgpt), Some(codex_protocol::account::PlanType::SelfServeBu \
            sinessProLite), );";
      Check "assert!(matches!( business_prolite, Some(StatusAccountDisplay::ChatGpt { \
            email: None, plan: Some(ref plan), .. }) if plan == \"Business Premium\" ));" ]

(* ---- src/assistant_directives_tests.rs ---- *)

(* src/assistant_directives_tests.rs:12 *)
let parses_git_receipts_with_unquoted_attributes () =
  scenario
    [ Setup "let raw = r#\"::git-create-pr{cwd=\"/repo\\\" branch=\"feature/report\" \
            isDraft=true}\"#;";
      Check "assert_eq!( parse_assistant_directive(raw, QuoteEscaping::Literal), \
            Some(AssistantDirective { name: \"git-create-pr\", label: None, attributes: \
            BTreeMap::from([ (\"branch\", Cow::Borrowed(\"feature/report\")), (\"cwd\", \
            Cow::Borrowed(r\"/repo\\\")), (\"isDraft\", Cow::Borrowed(\"true\")), ]), \
            raw, }), );" ]

(* src/assistant_directives_tests.rs:31 *)
let parses_triple_colon_comments_with_escaped_quotes_and_closing_braces () =
  scenario
    [ Setup "let raw = r#\":::code-comment{title=\"Fix class\" body=\"Keep \
            \\\"px-${size}\\\" literal.\" file=\"C:\\Users\\me\\app.ts\" start=10 \
            priority=2}\"#;";
      Setup "let source = format!(\"{raw} remaining text\");";
      Check "assert_eq!( parse_assistant_directive(&source, QuoteEscaping::Backslash), \
            Some(AssistantDirective { name: \"code-comment\", label: None, attributes: \
            BTreeMap::from([ ( \"body\", Cow::Owned(r#\"Keep \"px-${size}\" \
            literal.\"#.to_string()) ), (\"file\", \
            Cow::Borrowed(r\"C:\\Users\\me\\app.ts\")), (\"priority\", \
            Cow::Borrowed(\"2\")), (\"..." ]

(* src/assistant_directives_tests.rs:56 *)
let preserves_artifact_metadata_and_single_quoted_values () =
  scenario
    [ Setup "let raw = \":artifact{path='Quarterly Report.xlsx' label='team\\\\'s \
            report' sheet='Revenue' range='A1:D8'}\";";
      Check "assert_eq!( parse_assistant_directive(raw, QuoteEscaping::Backslash), \
            Some(AssistantDirective { name: \"artifact\", label: None, attributes: \
            BTreeMap::from([ (\"label\", Cow::Owned(\"team's report\".to_string())), \
            (\"path\", Cow::Borrowed(\"Quarterly Report.xlsx\")), (\"range\", \
            Cow::Borrowed(\"A1:D8\")), (\"sheet\", Cow::Borrowed(..." ]

(* src/assistant_directives_tests.rs:76 *)
let rejects_ambiguous_or_incomplete_directives () =
  scenario
    [ Check "for source in [ r#\"::git-push{cwd=\"/repo\" cwd=\"/other\"}\"#, \
            r#\"::git-push{cwd=\"/repo\" branch=\"feature\"\"#, \
            \"::git-push[anything]{cwd=/repo branch=main}\", \
            \"::code-comment[anything]{body=comment file=foo}\", \
            \":codex-file-citation[caption]{path=foo}\", \
            \"::::code-comment{title=comment}\", \":artifact{path=/tmp/a path=:artifac..." ]

(* src/assistant_directives_tests.rs:96 *)
let malformed_retries_exhaust_the_shared_scan_budget () =
  scenario
    [ Setup "let source = format!( \"codex-file-citation {} x bad}}\", \
            \":a{k=\".repeat(/*n*/ 16_000) );";
      Setup "let mut remaining = source.len() * 4;";
      Setup "let mut attempts = 0;";
      Check "for (offset, _) in source.match_indices(':') { if remaining == 0 { break; } \
            assert_eq!( parse_assistant_directive_with_budget( &source[offset..], \
            QuoteEscaping::Literal, &mut remaining, ), None, ); attempts += 1; }";
      Check "assert!(attempts <= 8, \"retried {attempts} long malformed values\");";
      Check "assert_eq!(remaining, 0);" ]

(* src/assistant_directives_tests.rs:122 *)
let scan_budget_counts_inspected_values_not_the_unread_suffix () =
  scenario
    [ Setup "let tail = \"x\".repeat(/*n*/ 16_000);";
      Setup "let raw = \":artifact{path=report.xlsx}\";";
      Setup "let source = format!(\"{raw}{tail}\");";
      Setup "let mut remaining = 64;";
      Check "assert_eq!( parse_assistant_directive_with_budget(&source, \
            QuoteEscaping::Literal, &mut remaining), parse_assistant_directive(raw, \
            QuoteEscaping::Literal), );";
      Check "for source in [ format!(\":artifact{{path=\\\"{tail}\"), \
            format!(\":artifact{{path={tail}\"), ] { let mut remaining = 64; assert_eq!( \
            parse_assistant_directive_with_budget(&source, QuoteEscaping::Literal, &mut \
            remaining), None, ); assert_eq!(remaining, 0); }" ]

(* ---- src/async_question_reply_tests.rs ---- *)

(* src/async_question_reply_tests.rs:6 *)
let desktop_question_reply_accepts_single_and_batched_envelopes () =
  scenario
    [ Setup "let reply = json!({\"questionItemId\": \
            \"[\\\"request_user_input_async\\\",\\\"item\\\",0]\", \"question\": \"Which \
            environment?\", \"answer\": \"Staging\", \"extra\": true});";
      Check "for payload in [reply.clone(), json!([reply])] { let text = format!( \" \
            \\n<send_user_message_question_reply>\\n{payload}\\n</send_user_message_ques \
            tion_reply>\\n \" ); assert_eq!( display_text(&text).as_deref(), Some(\"> \
            Which environment?\\n\\nStaging\") ); }";
      Setup "let text = \"<send_user_message_question_reply>[{\\\"questionItemId\\\":\\ \
            \"one\\\",\\\"question\\\":\\\"First?\\\",\\\"answer\\\":\\\"Yes\\\"},{\\\"q \
            uestionItemId\\\":\\\"two\\\",\\\"question\\\":\\\"Second?\\\",\\\"answer\\ \
            \":\\\"No\\\"}]</send_user_message_question_reply>\";";
      Check "assert_eq!( display_text(text).as_deref(), Some(\"> First?\\n\\nYes\\n\\n> \
            Second?\\n\\nNo\") );" ]

(* src/async_question_reply_tests.rs:25 *)
let tagged_replies_bound_model_fields_and_preserve_user_mentions () =
  scenario
    [ Setup "let prefix = \"$skill @plugin\\n\\r\";";
      Setup "let title = format!(\"{prefix}{}\", \"a\".repeat(511 - prefix.len()));";
      Setup "let mut replies = [ AsyncQuestionReply { question_item_id: \
            format!(\"$@{}\", \"é\".repeat(255)), question: format!(\"{title}é\"), \
            answer: \"Use $typed @user\\n\\\"second line\\\"\".into(), }, \
            AsyncQuestionReply { question_item_id: \"x\".repeat(513), question: \
            \"Next?\".into(), answer: \"Yes\".into(), }, ];";
      Setup "let single = render(&replies[..1]);";
      Setup "let batch = render(&replies);";
      Check "assert!(batch.contains(\"$typed @user\"));";
      Check "assert_eq!(batch.matches(['$', '@']).count(), 2);";
      Act "replies[0].question = title.replace('\\r', \" \");";
      Act "replies[1].question_item_id.clear();";
      Check "assert_eq!(parse(&single).unwrap(), replies[..1]);";
      Check "assert_eq!(parse(&batch).unwrap(), replies);" ]

(* src/async_question_reply_tests.rs:52 *)
let replies_without_any_bounded_id_keep_plain_single_line_quotes () =
  scenario
    [ Setup "let replies = [ AsyncQuestionReply { question_item_id: \"x\".repeat(513), \
            question: \"Who?\\n\\n$skill\".into(), answer: \"$typed\".into(), }, \
            AsyncQuestionReply { question_item_id: \"é\".repeat(257), question: \
            \"Where?\\rHere?\".into(), answer: \"Yes\".into(), }, ];";
      Check "assert_eq!( render(&replies), \"> Re: Who? $skill\\n\\n$typed\\n\\n> Where? \
            Here?\\n\\nYes\" );" ]

(* src/async_question_reply_tests.rs:72 *)
let editable_question_keeps_literal_commands_and_user_mentions () =
  scenario
    [ Setup "let question = \"Run `npm install @scope/pkg` in `$HOME`?\\nUse $prompt?\";";
      Setup "let text = format!( r#\"<send_user_message_question_reply>{}</send_user_mes \
            sage_question_reply>\"#, json!({\"questionItemId\":\"a\",\"question\":questi \
            on,\"answer\":\"Use $other\"}) );";
      Setup "let draft = editable_text(&text).unwrap();";
      Check "assert_eq!( draft, \"> Re: Run `npm install @scope/pkg` in `$HOME`?\\n> Use \
            $prompt?\\n\\nUse $other\" );";
      Check "assert_eq!( codex_skills::extract_tool_mentions(&draft) .plain_names() \
            .collect::<Vec<_>>(), [\"other\"] );";
      Check "assert!(codex_skills::extract_tool_mentions_with_sigil(&draft, \
            '@').is_empty());" ]

(* src/async_question_reply_tests.rs:93 *)
let malformed_or_embedded_question_envelopes_remain_ordinary_text () =
  scenario
    [ Check "for text in [ \"> Which environment?\\n\\nStaging\", \
            \"<send_user_message_question_reply>[]</send_user_message_question_reply>\", \
            \"<send_user_message_question_reply>[{\\\"questionItemId\\\":\\\"one\\\",\\ \
            \"question\\\":\\\"First?\\\",\\\"answer\\\":\\\"Yes\\\"},null]</send_user_m \
            essage_question_reply>\", \"Quoted: <send_user_message_question_reply..." ]

(* ---- src/auto_review_denials.rs ---- *)

(* src/auto_review_denials.rs:95 *)
let denied_event () =
  scenario
    [ Act "GuardianAssessmentEvent { review_reason: None, model_context: None, id: \
            format!(\"review-{id}\"), target_item_id: None, plugin_id: None, \
            script_path: None, turn_id: \"turn-1\".to_string(), started_at_ms: 0, \
            completed_at_ms: Some(1), status: GuardianAssessmentStatus::Denied, \
            risk_level: None, user_authorization: None, ra..." ]

(* src/auto_review_denials.rs:120 *)
let keeps_only_ten_most_recent_denials () =
  scenario
    [ Setup "let mut denials = RecentAutoReviewDenials::default();";
      Act "for id in 0..12 { denials.push(denied_event(id)); }";
      Setup "let ids = denials .entries() .map(|entry| entry.id.as_str()) \
            .collect::<Vec<_>>();";
      Check "assert_eq!( ids, vec![ \"review-11\", \"review-10\", \"review-9\", \
            \"review-8\", \"review-7\", \"review-6\", \"review-5\", \"review-4\", \
            \"review-3\", \"review-2\", ] );" ]

(* ---- src/backend_banners_tests.rs ---- *)

(* src/backend_banners_tests.rs:33 *)
let parse_rejects_unsupported_or_unrenderable_content () =
  scenario
    [ Setup "let valid = json!({ \"banner_type\": \"usage_limit\", \"title\": \"Usage \
            limit reached\", \"description\": \"Choose how to continue.\", \"ctas\": [], \
            });";
      Check "for invalid_fields in [ json!({\"presentation\":\"future_mode\"}), \
            json!({\"presentation\":null}), json!({\"title\":\" \"}), \
            json!({\"title\":\"x\".repeat(1025)}), \
            json!({\"title\":\"line\\n\".repeat(4)}), \
            json!({\"description\":\"x\".repeat(4097)}), \
            json!({\"description\":\"line\\n\".repeat(13)}), \
            json!({\"blocked_model_slug\":\"\"}), json!({\"blo..." ]

(* ---- src/branch_summary.rs ---- *)

(* src/branch_summary.rs:537 *)
let branch_diff_stats_prefers_remote_default_ref_over_stale_local_branch () =
  scenario
    [ Setup "let runner = FakeRunner::new(vec![ response( &[\"git\", \"rev-parse\", \
            \"--git-dir\"], /*exit_code*/ 0, \".git\\n\", ), response(&[\"git\", \
            \"remote\"], /*exit_code*/ 0, \"origin\\n\"), response( &[\"git\", \
            \"symbolic-ref\", \"--quiet\", \"refs/remotes/origin/HEAD\"], /*exit_code*/ \
            0, \"refs/remotes/origin/main\\n\", ), response( &[ \"git\", \"r...";
      Setup "let stats = branch_diff_stats_to_default_branch(&runner, \
            Path::new(\"/repo\")) .await .expect(\"branch diff stats\");";
      Check "assert_eq!( stats, GitBranchDiffStats { additions: 1, deletions: 0, } );";
      Check "assert!(runner.saw(&[\"git\", \"merge-base\", \"HEAD\", \
            \"refs/remotes/origin/main\"]));" ]

(* src/branch_summary.rs:588 *)
let open_pull_request_uses_current_branch_view_first () =
  scenario
    [ Setup "let runner = FakeRunner::new(vec![response( &[\"gh\", \"pr\", \"view\", \
            \"--json\", \"number,url,state\"], /*exit_code*/ 0, \
            r#\"{\"number\":20252,\"url\":\"https://github.com/openai/codex/pull/20252\" \
            ,\"state\":\"OPEN\"}\"#, )]);";
      Setup "let pull_request = open_pull_request( &runner, Path::new(\"/repo\"), \
            &PullRequestLookup::DaemonDefault, ) .await .expect(\"pull request\");";
      Check "assert_eq!( pull_request, StatusLinePullRequest { number: 20_252, url: \
            \"https://github.com/openai/codex/pull/20252\".to_string(), } );";
      Check "assert!(!runner.saw(&[\"git\", \"rev-parse\", \"HEAD\"]));" ]

(* src/branch_summary.rs:614 *)
let stalled_policy_read_skips_gh_and_commit_fallback () =
  scenario
    [ Act "use crate::workspace_command::AppServerWorkspaceCommandRunner;";
      Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_protocol::ClientRequest;";
      Setup "let (client, mut commands, _events) = CloudClient::channel(/*capacity*/ 2);";
      Setup "let runner = AppServerWorkspaceCommandRunner::new(AppServerClient::Cloud(cl \
            ient).request_handle());";
      Setup "let lookup = PullRequestLookup::Profile(\"work\".into());";
      Check "// Leave the policy request unanswered and let Tokio advance to its \
            deadline. assert_eq!( open_pull_request(&runner, Path::new(\"/repo\"), \
            &lookup).await, None );";
      Setup "let CloudOperation::Request(request) = \
            commands.try_recv().unwrap().operation else { panic!(\"expected a policy \
            read\"); };";
      Check "assert!(matches!( *request, ClientRequest::ConfigRequirementsRead { .. } ));";
      Check "assert!(commands.is_empty());" ]

(* src/branch_summary.rs:641 *)
let open_pull_request_falls_back_to_parent_repo_commit_lookup () =
  scenario
    [ Setup "let runner = FakeRunner::new(vec![ response( &[\"gh\", \"pr\", \"view\", \
            \"--json\", \"number,url,state\"], /*exit_code*/ 1, \"\", ), response( \
            &[\"git\", \"rev-parse\", \"HEAD\"], /*exit_code*/ 0, \"head-sha\\n\", ), \
            response( &[\"gh\", \"repo\", \"view\", \"--json\", \
            \"nameWithOwner,parent\"], /*exit_code*/ 0, \
            r#\"{\"nameWithOwner\":\"fcoury/codex\"...";
      Setup "let pull_request = open_pull_request( &runner, Path::new(\"/repo\"), \
            &PullRequestLookup::Profile(\":danger-full-access\".into()), ) .await \
            .expect(\"pull request\");";
      Check "assert_eq!( pull_request, StatusLinePullRequest { number: 20_252, url: \
            \"https://github.com/openai/codex/pull/20252\".to_string(), } );";
      Check "for command in runner.seen.lock().unwrap().iter() { let expected = \
            (command.argv[0] == \"gh\").then_some(\":danger-full-access\"); \
            assert_eq!(command.permission_profile.as_deref(), expected); }";
      Check "assert!(runner.saw(&[ \"gh\", \"api\", \"-H\", \"Accept: \
            application/vnd.github+json\", \
            \"repos/openai/codex/commits/head-sha/pulls\", ]));" ]

(* src/branch_summary.rs:700 *)
let status_line_pr_view_parser_requires_open_pr () =
  scenario
    [ Check "assert_eq!( pull_request_from_view_output( \
            r#\"{\"number\":20252,\"url\":\"https://github.com/openai/codex/pull/20252\" \
            ,\"state\":\"OPEN\"}\"# ), Some(StatusLinePullRequest { number: 20_252, url: \
            \"https://github.com/openai/codex/pull/20252\".to_string(), }) );";
      Check "assert_eq!( pull_request_from_view_output( \
            r#\"{\"number\":20252,\"url\":\"https://github.com/openai/codex/pull/20252\" \
            ,\"state\":\"MERGED\"}\"# ), None );" ]

(* src/branch_summary.rs:720 *)
let status_line_pr_fallback_searches_parent_repo_first () =
  scenario
    [ Check "assert_eq!( repo_search_order_from_output( \
            r#\"{\"nameWithOwner\":\"fcoury/codex\",\"parent\":{\"nameWithOwner\":\"open \
            ai/codex\"}}\"# ), Some(vec![\"openai/codex\".to_string(), \
            \"fcoury/codex\".to_string()]) );" ]

(* src/branch_summary.rs:750 *)
let fakeResponse_decl =
  "struct FakeResponse { argv: Vec<String>, output: WorkspaceCommandOutput, }"

(* src/branch_summary.rs:755 *)
let fakeRunner_decl =
  "struct FakeRunner { responses: Mutex<VecDeque<FakeResponse>>, seen: \
            Mutex<Vec<WorkspaceCommand>>, }"

let all_scenarios =
  [ remote_resume_params_keep_cwd_without_overriding_saved_permissions ();
    sandbox_mode_preserves_workspace_metadata_at_the_destination ();
    sandbox_mode_does_not_project_non_cwd_write_roots_for_remote_sessions ();
    sandbox_mode_projects_cwd_write_for_remote_sessions ();
    thread_lifecycle_params_forward_explicit_remote_cwd_override_for_remote_sessions ();
    thread_lifecycle_params_forward_config_overrides_and_service_tier ();
    config_overrides_forward_explicit_summary_verbosity_and_web_search ();
    thread_resume_params_can_restore_persisted_model_settings ();
    thread_resume_params_can_rejoin_without_overriding_existing_settings ();
    connected_thread_start_preserves_flex_without_catalog_support ();
    persisted_resume_does_not_forward_implicit_service_tier ();
    side_fork_skips_parent_title_lookup_but_normal_ephemeral_fork_keeps_it ();
    ephemeral_paginated_fork_skips_unsupported_history_hydration ();
    side_fork_uses_one_request_for_long_paginated_history ();
    thread_fork_params_forward_instruction_overrides ();
    cloud_fork_opens_only_the_child_and_reports_its_id_on_failure ();
    side_fork_excludes_turns_without_clearing_regular_ephemeral_fork ();
    terminal_visualization_instructions_are_gated_for_all_tui_thread_flows ();
    resume_response_restores_turns_from_thread_items ();
    session_configured_populates_history_metadata ();
    session_configured_preserves_fork_source_thread_id ();
    status_account_display_from_auth_mode_uses_remapped_plan_labels ();
    parses_git_receipts_with_unquoted_attributes ();
    parses_triple_colon_comments_with_escaped_quotes_and_closing_braces ();
    preserves_artifact_metadata_and_single_quoted_values ();
    rejects_ambiguous_or_incomplete_directives ();
    malformed_retries_exhaust_the_shared_scan_budget ();
    scan_budget_counts_inspected_values_not_the_unread_suffix ();
    desktop_question_reply_accepts_single_and_batched_envelopes ();
    tagged_replies_bound_model_fields_and_preserve_user_mentions ();
    replies_without_any_bounded_id_keep_plain_single_line_quotes ();
    editable_question_keeps_literal_commands_and_user_mentions ();
    malformed_or_embedded_question_envelopes_remain_ordinary_text ();
    denied_event ();
    keeps_only_ten_most_recent_denials ();
    parse_rejects_unsupported_or_unrenderable_content ();
    branch_diff_stats_prefers_remote_default_ref_over_stale_local_branch ();
    open_pull_request_uses_current_branch_view_first ();
    stalled_policy_read_skips_gh_and_commit_fallback ();
    open_pull_request_falls_back_to_parent_repo_commit_lookup ();
    status_line_pr_view_parser_requires_open_pr ();
    status_line_pr_fallback_searches_parent_repo_first () ]

(* ---- executable semantic pins ---- *)
(* assistant-directive parsing (git receipts, escaped
   quotes, ambiguous rejection) and the ten-denial cap. *)
let session_lifecycle_directives_questions_branch_pin =
  let module D =
    Codex_terminal_input_launch_directive_prompt_surface
  in
  let module A = Codex_app_info_backend_cli in
  (match
     D.parse_assistant_directive
       "::git-create-pr{cwd=\"/repo\\\" branch=\"feature/report\" isDraft=true}"
       D.Literal
   with
   | Some d ->
       d.D.ad_name = "git-create-pr"
       && List.assoc_opt "branch" d.D.ad_attributes
          = Some "feature/report"
       && List.assoc_opt "isDraft" d.D.ad_attributes
          = Some "true"
   | None -> false)
  && D.parse_assistant_directive
       "::git-push{cwd=\"/repo\" cwd=\"/other\"}"
       D.Backslash
     = None
  && D.parse_assistant_directive
       "::::code-comment{title=comment}" D.Backslash
     = None
  && A.max_recent_denials = 10
  && (let r =
        List.fold_left A.push_denial { A.denials = [] }
          (List.init 12 (fun i -> string_of_int i))
      in
      r.A.denials
      = List.init 10 (fun i -> string_of_int (i + 2)))
