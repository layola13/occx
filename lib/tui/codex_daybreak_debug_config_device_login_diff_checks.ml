(* codex daybreak debug config device login diff checks: body transcription.
   Upstream: daybreak, debug config, device login and diff-render style tests
   at 52baeae (42 declarations), as ordered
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

(* ---- src/daybreak_tests.rs ---- *)

(* src/daybreak_tests.rs:6 *)
let turn_program_uses_catalog_and_preserves_legacy_models () =
  scenario
    [ Setup "let mut model = crate::test_support::TEST_MODEL_PRESETS[0].clone();";
      Act "model.available_access_programs = Some(ModelAccessPrograms { \
            daybreak_availability: Default::default(), has_unknown_cyber_programs: \
            false, cyber: vec![ CyberAccessProgram::Standard, \
            CyberAccessProgram::DaybreakBlue, ], });";
      Setup "let models = vec![model.clone()];";
      Check "for (name, enabled, expected) in [ ( model.model.as_str(), true, \
            Some(CyberAccessProgram::DaybreakBlue), ), ( model.model.as_str(), false, \
            Some(CyberAccessProgram::Standard), ), (\"unlisted-model\", false, None), \
            (\"unlisted-model\", true, None), ] { assert_eq!( program_for_turn(&models, \
            name, /*eligible_account*/ true,...";
      Check "assert!( program_for_turn( &models, &model.model, /*eligible_account*/ \
            false, Some(true) ) .is_err() );";
      Check "for (programs, rejects) in [ (None, false), (Some(vec![]), false), \
            (Some(vec![CyberAccessProgram::Standard]), true), ] { \
            model.available_access_programs = programs.map(|cyber| ModelAccessPrograms { \
            cyber, daybreak_availability: Default::default(), \
            has_unknown_cyber_programs: false, }); let result = program_for_turn(..." ]

(* src/daybreak_tests.rs:70 *)
let side_chats_never_request_daybreak () =
  scenario
    [ Setup "let mut model = crate::test_support::TEST_MODEL_PRESETS[0].clone();";
      Setup "let mixed = serde_json::json!({\"cyber\": [\"standard\", \"daybreak_blue\"]});";
      Act "model.available_access_programs = Some(serde_json::from_value(mixed).unwrap());";
      Check "assert_eq!( side_chat_program_for_turn( std::slice::from_ref(&model), \
            &model.model, /*eligible_account*/ true ), \
            Ok(Some(CyberAccessProgram::Standard)) );";
      Act "model.available_access_programs = \
            Some(serde_json::from_value(serde_json::json!({\"cyber\": \
            [\"daybreak_red\"]})).unwrap());";
      Check "for eligible in [false, true] { assert!( \
            side_chat_program_for_turn(std::slice::from_ref(&model), &model.model, \
            eligible) .is_err() ); }" ]

(* src/daybreak_tests.rs:93 *)
let automatic_turns_respect_required_programs_but_never_override_off () =
  scenario
    [ Setup "let mut model = crate::test_support::TEST_MODEL_PRESETS[0].clone();";
      Act "model.available_access_programs = \
            Some(serde_json::from_value(serde_json::json!({\"cyber\": \
            [\"daybreak_red\"]})).unwrap());";
      Setup "let select = |enabled| { program_for_turn( std::slice::from_ref(&model), \
            &model.model, /*eligible_account*/ true, enabled, ) };";
      Check "assert_eq!(select(None), Ok(Some(CyberAccessProgram::DaybreakRed)));";
      Check "assert_eq!( select(Some(true)), Ok(Some(CyberAccessProgram::DaybreakRed)) );";
      Check "assert!(select(Some(false)).is_err());" ]

(* src/daybreak_tests.rs:114 *)
let refusal_guidance_uses_the_model_catalog () =
  scenario
    [ Setup "let mut model = crate::test_support::TEST_MODEL_PRESETS[0].clone();";
      Act "model.available_access_programs = Some(ModelAccessPrograms { \
            daybreak_availability: Default::default(), has_unknown_cyber_programs: \
            false, cyber: vec![CyberAccessProgram::Standard], });";
      Check "for (name, expected) in [ (\"gpt-5.6-sol\", Notice::Apply), \
            (\"gpt-6-astra\", Notice::Astra), (\"gpt-6-astra-wm\", Notice::Astra), ] { \
            model.model = name.into(); assert_eq!( notice_for_setting( \
            std::slice::from_ref(&model), name, /*enabled*/ false, /*can_switch_model*/ \
            true, ), expected ); }";
      Act "model .available_access_programs .as_mut() .unwrap() .cyber \
            .push(CyberAccessProgram::DaybreakBlue);";
      Check "assert_eq!( notice_for_setting( std::slice::from_ref(&model), &model.model, \
            /*enabled*/ false, /*can_switch_model*/ true, ), Notice::Disabled );";
      Check "assert_eq!( notice_for_setting( std::slice::from_ref(&model), &model.model, \
            /*enabled*/ true, /*can_switch_model*/ true, ), Notice::Enabled );";
      Act "model.available_access_programs.as_mut().unwrap().cyber = \
            vec![CyberAccessProgram::DaybreakBlue];";
      Check "assert_eq!( notice_for_setting( std::slice::from_ref(&model), &model.model, \
            /*enabled*/ false, /*can_switch_model*/ true ), Notice::Disabled );";
      Setup "let mut other = model.clone();";
      Act "other.show_in_picker = true;";
      Act "other.model_specialty = None;";
      Act "model.model = \"gpt-5.6-sol\".into();";
      Act "model.available_access_programs.as_mut().unwrap().cyber = \
            vec![CyberAccessProgram::Standard];";
      Check "assert_eq!( notice_for_setting( &[model.clone(), other.clone()], \
            &model.model, /*enabled*/ false, /*can_switch_model*/ true ), \
            Notice::SwitchModel(other.model.clone()) );";
      Setup "let mut preferred = other.clone();";
      Act "other.is_default = false;";
      Act "preferred.model = \"preferred\".into();";
      Act "preferred.is_default = true;";
      Setup "let mut hidden = preferred.clone();";
      Act "hidden.show_in_picker = false;";
      Act "hidden.model = \"hidden\".into();";
      Setup "let mut auto = preferred.clone();";
      Act "auto.model = \"auto\".into();";
      Setup "let mut red = preferred.clone();";
      Act "red.model = \"red\".into();";
      Act "red.available_access_programs.as_mut().unwrap().cyber = \
            vec![CyberAccessProgram::DaybreakRed];";
      Setup "let mut models = vec![model.clone(), hidden, auto, red];";
      Setup "let notice = |models: &[ModelPreset], enabled| { notice_for_setting( \
            models, &model.model, enabled, /*can_switch_model*/ true, ) };";
      Check "assert_eq!(notice(&models, /*enabled*/ false), Notice::Apply);";
      Act "models.extend([other, preferred]);";
      Check "for enabled in [false, true] { assert_eq!( notice(&models, enabled), \
            Notice::SwitchModel(\"preferred\".into()) ); }";
      Check "assert_eq!( notice_for_setting( &models, &model.model, /*enabled*/ false, \
            /*can_switch_model*/ false ), Notice::Apply );";
      Act "models[0].available_access_programs = None;";
      Check "assert_eq!(notice(&models, /*enabled*/ false), Notice::Apply);";
      Check "assert_eq!( notice_for_setting( &[], \"gpt-6-astra\", /*enabled*/ false, \
            /*can_switch_model*/ true ), Notice::Apply );" ]

(* ---- src/debug_config.rs ---- *)

(* src/debug_config.rs:718 *)
let debug_config_output_lists_agents_fields () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"create temp dir\");";
      Act "std::fs::write( codex_home.path().join(codex_config::CONFIG_TOML_FILE), \
            r#\"[agents] enabled = false max_concurrent_threads_per_session = 7 \
            max_depth = -2 default_subagent_model = \"gpt-5.6-terra\" \
            default_subagent_reasoning_effort = \"high\" interrupt_message = false \"#, \
            ) .expect(\"write config\");";
      Setup "let config = ConfigBuilder::default() \
            .codex_home(codex_home.path().to_path_buf()) \
            .fallback_cwd(Some(codex_home.path().to_path_buf())) \
            .loader_overrides(LoaderOverrides::without_managed_config_for_tests()) \
            .build() .await .expect(\"load config\");";
      Snapshot "insta::assert_snapshot!(render_to_text(&render_agents_config_lines(&conf \
            ig)));" ]

(* src/debug_config.rs:743 *)
let empty_toml_table () =
  scenario
    [ Act "TomlValue::Table(toml::map::Map::new())" ]

(* src/debug_config.rs:747 *)
let absolute_path () =
  scenario
    [ Act "AbsolutePathBuf::from_absolute_path(path).expect(\"absolute path\")" ]

(* src/debug_config.rs:751 *)
let render_to_text () =
  scenario
    [ Act "lines .iter() .map(|line| { line.spans .iter() .map(|span| \
            span.content.as_ref()) .collect::<String>() }) .collect::<Vec<_>>() \
            .join(\"\\n\")" ]

(* src/debug_config.rs:764 *)
let render_stack_to_text () =
  scenario
    [ Act "render_stack_to_text_with_sandbox_mode_filter(stack, |_| true)" ]

(* src/debug_config.rs:768 *)
let render_stack_to_text_with_sandbox_mode_filter () =
  scenario
    [ Act "render_to_text(&render_debug_config_lines( stack, \
            sandbox_mode_is_effectively_allowed, ))" ]

(* src/debug_config.rs:779 *)
let debug_config_output_lists_all_layers_including_disabled () =
  scenario
    [ Setup "let system_file = if cfg!(windows) { \
            absolute_path(\"C:\\\\etc\\\\codex\\\\config.toml\") } else { \
            absolute_path(\"/etc/codex/config.toml\") };";
      Setup "let project_folder = if cfg!(windows) { \
            absolute_path(\"C:\\\\repo\\\\.codex\") } else { \
            absolute_path(\"/repo/.codex\") };";
      Setup "let layers = vec![ ConfigLayerEntry::new( ConfigLayerSource::System { file: \
            system_file }, empty_toml_table(), ), ConfigLayerEntry::new_disabled( \
            ConfigLayerSource::Project { dot_codex_folder: project_folder, }, \
            empty_toml_table(), \"project is untrusted\", ), ];";
      Setup "let stack = ConfigLayerStack::new( layers, ConfigRequirements::default(), \
            ConfigRequirementsToml::default(), ) .expect(\"config layer stack\");";
      Setup "let rendered = render_stack_to_text(&stack);";
      Check "assert!(rendered.contains(\"(enabled)\"));";
      Check "assert!(rendered.contains(\"(disabled)\"));";
      Check "assert!(rendered.contains(\"reason: project is untrusted\"));";
      Check "assert!(rendered.contains(\"Requirements:\"));";
      Check "assert!(rendered.contains(\" <none>\"));" ]

(* src/debug_config.rs:820 *)
let debug_config_output_lists_requirement_sources () =
  scenario
    [ Setup "let requirements_file = if cfg!(windows) { \
            absolute_path(\"C:\\\\ProgramData\\\\OpenAI\\\\Codex\\\\requirements.toml\") \
            } else { absolute_path(\"/etc/codex/requirements.toml\") };";
      Setup "let denied_path = if cfg!(windows) { \
            absolute_path(\"C:\\\\Users\\\\alice\\\\.gitconfig\") } else { \
            absolute_path(\"/home/alice/.gitconfig\") };";
      Setup "let sqlite_home = if cfg!(windows) { \
            absolute_path(\"C:\\\\Users\\\\alice\\\\.codex\\\\state\") } else { \
            absolute_path(\"/home/alice/.codex/state\") };";
      Setup "let log_dir = if cfg!(windows) { \
            absolute_path(\"C:\\\\Users\\\\alice\\\\.codex\\\\logs\") } else { \
            absolute_path(\"/home/alice/.codex/logs\") };";
      Setup "let model_catalog_json = if cfg!(windows) { \
            absolute_path(\"C:\\\\Users\\\\alice\\\\.codex\\\\models.json\") } else { \
            absolute_path(\"/home/alice/.codex/models.json\") };";
      Setup "let requirements = ConfigRequirements { sqlite_home: Some(Sourced::new( \
            sqlite_home.clone(), RequirementSource::LegacyManagedConfigTomlFromMdm, )), \
            log_dir: Some(Sourced::new( log_dir.clone(), \
            RequirementSource::LegacyManagedConfigTomlFromMdm, )), model_catalog_json: \
            Some(Sourced::new( model_catalog_json.clone(), Re...";
      Setup "let requirements_toml = ConfigRequirementsToml { gateway: None, \
            config_server: None, application: None, workload_grants: None, \
            allowed_login_methods: None, allowed_chatgpt_workspaces: None, \
            cli_auth_credentials_store: None, chatgpt_base_url: None, sqlite_home: \
            Some(sqlite_home), unsafe_enforce_sqlite_journal_mode: N...";
      Setup "let user_file = if cfg!(windows) { \
            absolute_path(\"C:\\\\users\\\\alice\\\\.codex\\\\config.toml\") } else { \
            absolute_path(\"/home/alice/.codex/config.toml\") };";
      Setup "let stack = ConfigLayerStack::new( vec![ConfigLayerEntry::new( \
            ConfigLayerSource::User { file: user_file, profile: None, }, \
            empty_toml_table(), )], requirements, requirements_toml, ) .expect(\"config \
            layer stack\");";
      Setup "let rendered = render_stack_to_text(&stack);";
      Snapshot "#[cfg(not(windows))] insta::assert_snapshot!(\"debug_config_requirement_ \
            sources\", rendered.as_str());";
      Setup "let requirements_source = (RequirementSource::LegacyManagedConfigTomlFromMd \
            m).to_string();";
      Check "assert!(rendered.contains(&format!( \"allowed_approval_policies: on-request \
            (source: {requirements_source})\" )));";
      Check "assert!(rendered.contains( \"allowed_approvals_reviewers: auto_review \
            (source: MDM managed_config.toml (legacy))\" ));";
      Check "assert!( rendered.contains( format!( \"allowed_sandbox_modes: read-only \
            (source: {})\", requirements_file.as_path().display() ) .as_str(), ) );";
      Check "assert!(rendered.contains(&format!( \"allowed_web_search_modes: cached, \
            disabled (source: {requirements_source})\" )));";
      Check "assert!(rendered.contains(&format!( \"allow_managed_hooks_only: true \
            (source: {requirements_source})\" )));";
      Check "assert!(rendered.contains(&format!( \"allow_appshots: false (source: \
            {requirements_source})\" )));";
      Check "assert!(rendered.contains(&format!( \"allow_remote_control: false (source: \
            {requirements_source})\" )));";
      Check "assert!(rendered.contains(&format!( \"allow_local: false (source: {})\", \
            requirements_file.as_path().display() )));";
      Check "assert!(rendered.contains(&format!( \"guardian_policy_config: configured \
            (source: {requirements_source})\" )));";
      Check "assert!(rendered.contains(&format!( \"features: guardian_approval=true \
            (source: {requirements_source})\" )));";
      Check "assert!(rendered.contains(&format!( \"enforce_residency: us (source: \
            {requirements_source})\" )));";
      Check "assert!(rendered.contains(&format!( \"network_proxy: enabled=true, \
            transparent_tcp=true, domains={{example.com=allow}}, \
            review_domains={{api.example.com}}, header_injections=1 \
            hosts={{api.example.com}} (source: {requirements_source})\" )));";
      Check "assert!(!rendered.contains(\"secret-looking-value\"));";
      Check "assert!( rendered.contains( format!( \"permissions.filesystem.deny_read: \
            {}\", denied_path.as_path().display() ) .as_str() ) );";
      Check "assert!(!rendered.contains(\" - rules:\"));" ]

(* src/debug_config.rs:1100 *)
let debug_config_output_filters_sandbox_modes_blocked_by_deny_read_requirements () =
  scenario
    [ Setup "let requirements_file = if cfg!(windows) { \
            absolute_path(\"C:\\\\ProgramData\\\\OpenAI\\\\Codex\\\\requirements.toml\") \
            } else { absolute_path(\"/etc/codex/requirements.toml\") };";
      Setup "let denied_path = if cfg!(windows) { \
            absolute_path(\"C:\\\\Users\\\\alice\\\\.gitconfig\") } else { \
            absolute_path(\"/home/alice/.gitconfig\") };";
      Setup "let requirements = ConfigRequirements { permission_profile: \
            ConstrainedWithSource::new( Constrained::allow_any(PermissionProfile::read_o \
            nly()), Some(RequirementSource::SystemRequirementsToml { file: \
            requirements_file.clone(), }), ), filesystem: Some(Sourced::new( \
            FilesystemConstraints { deny_read: vec![denied_path.i...";
      Setup "let requirements_toml = ConfigRequirementsToml { allowed_sandbox_modes: \
            Some(vec![ SandboxModeRequirement::ReadOnly, \
            SandboxModeRequirement::WorkspaceWrite, \
            SandboxModeRequirement::DangerFullAccess, \
            SandboxModeRequirement::ExternalSandbox, ]), \
            ..ConfigRequirementsToml::default() };";
      Setup "let stack = ConfigLayerStack::new(Vec::new(), requirements, \
            requirements_toml) .expect(\"config layer stack\");";
      Setup "let constrained_permission_profile = \
            Constrained::new(PermissionProfile::read_only(), |candidate| { let mode = \
            sandbox_mode_requirement_for_permission_profile(candidate); match mode { \
            SandboxModeRequirement::ReadOnly | SandboxModeRequirement::WorkspaceWrite => \
            { Ok(()) } SandboxModeRequirement::DangerFullAccess | Sa...";
      Setup "let permissions = Permissions::from_approval_and_profile( \
            Constrained::allow_any(AskForApproval::OnRequest.to_core()), \
            constrained_permission_profile, ) .expect(\"permissions\");";
      Setup "let rendered = render_stack_to_text_with_sandbox_mode_filter(&stack, |mode| \
            { sandbox_mode_is_allowed_by_permissions(&permissions, mode) });";
      Snapshot "#[cfg(not(windows))] insta::assert_snapshot!( \
            \"debug_config_effective_sandbox_modes_with_deny_read\", rendered.as_str() );";
      Check "assert!( rendered.contains( format!( \"allowed_sandbox_modes: read-only, \
            workspace-write (source: {})\", requirements_file.as_path().display() ) \
            .as_str() ) );";
      Check "assert!(!rendered.contains(\"danger-full-access\"));";
      Check "assert!(!rendered.contains(\"external-sandbox\"));" ]

(* src/debug_config.rs:1187 *)
let debug_config_output_lists_approvals_reviewer_as_requirement () =
  scenario
    [ Setup "let requirements = ConfigRequirements { approvals_reviewer: \
            ConstrainedWithSource::new( Constrained::allow_any(ApprovalsReviewer::AutoRe \
            view), Some(RequirementSource::LegacyManagedConfigTomlFromMdm), ), \
            ..ConfigRequirements::default() };";
      Setup "let requirements_toml = ConfigRequirementsToml { \
            allowed_approvals_reviewers: Some(vec![ApprovalsReviewer::AutoReview]), \
            ..ConfigRequirementsToml::default() };";
      Setup "let stack = ConfigLayerStack::new(Vec::new(), requirements, \
            requirements_toml) .expect(\"config layer stack\");";
      Setup "let rendered = render_stack_to_text(&stack);";
      Check "assert!(rendered.contains( \"allowed_approvals_reviewers: auto_review \
            (source: MDM managed_config.toml (legacy))\" ));";
      Check "assert!(!rendered.contains(\"Requirements:\\n <none>\"));" ]

(* src/debug_config.rs:1210 *)
let debug_config_output_formats_unix_socket_permissions () =
  scenario
    [ Setup "let requirements = ConfigRequirements { network: Some(Sourced::new( \
            NetworkConstraints { unix_sockets: Some(NetworkUnixSocketPermissionsToml { \
            entries: BTreeMap::from([ ( \"/tmp/codex.sock\".to_string(), \
            NetworkUnixSocketPermissionToml::Allow, ), ( \
            \"/tmp/blocked.sock\".to_string(), NetworkUnixSocketPermissionToml::Deny...";
      Setup "let stack = ConfigLayerStack::new(Vec::new(), requirements, \
            ConfigRequirementsToml::default()) .expect(\"config layer stack\");";
      Setup "let rendered = render_stack_to_text(&stack);";
      Setup "let requirements_source = (RequirementSource::LegacyManagedConfigTomlFromMd \
            m).to_string();";
      Check "assert!(rendered.contains(&format!( \"network_proxy: \
            unix_sockets={{/tmp/blocked.sock=deny, /tmp/codex.sock=allow}} (source: \
            {requirements_source})\" )));" ]

(* src/debug_config.rs:1245 *)
let debug_config_network_requirement_surfaces () =
  scenario
    [ Setup "let mut outputs = Vec::new();";
      Act "for table in [ \"network_proxy\", \"experimental_network\", \
            \"permissions.network\", ] { let layer = RequirementsLayerEntry::from_toml( \
            RequirementSource::EnterpriseManaged { id: \"network\".to_string(), name: \
            \"Network policy\".to_string(), }, format!(\"[{table}]\\nenabled = true\"), \
            ); let sourced = compose_requirements([layer...";
      Snapshot "insta::assert_snapshot!(outputs.join(\"\\n\\n\"));" ]

(* src/debug_config.rs:1273 *)
let debug_config_output_lists_session_flag_key_value_pairs () =
  scenario
    [ Setup "let session_flags = toml::from_str::<TomlValue>( r#\" model = \"gpt-5\" \
            [sandbox_workspace_write] network_access = true writable_roots = [\"/tmp\"] \
            \"#, ) .expect(\"session flags\");";
      Setup "let stack = ConfigLayerStack::new( vec![ConfigLayerEntry::new( \
            ConfigLayerSource::SessionFlags, session_flags, )], \
            ConfigRequirements::default(), ConfigRequirementsToml::default(), ) \
            .expect(\"config layer stack\");";
      Setup "let rendered = render_stack_to_text(&stack);";
      Check "assert!(rendered.contains(\"session-flags (enabled)\"));";
      Check "assert!(rendered.contains(\" - model = \\\"gpt-5\\\"\"));";
      Check "assert!(rendered.contains(\" - sandbox_workspace_write.network_access = \
            true\"));";
      Check "assert!(rendered.contains(\"sandbox_workspace_write.writable_roots\"));";
      Check "assert!(rendered.contains(\"/tmp\"));" ]

(* src/debug_config.rs:1303 *)
let debug_config_output_shows_legacy_mdm_layer_value () =
  scenario
    [ Setup "let raw_mdm_toml = r#\" # managed by MDM model = \"managed_model\" \
            approval_policy = \"never\" \"#;";
      Setup "let mdm_value = toml::from_str::<TomlValue>(raw_mdm_toml).expect(\"MDM \
            value\");";
      Setup "let mdm_base_dir = if cfg!(windows) { absolute_path(\"C:\\\\codex\") } else \
            { absolute_path(\"/var/lib/codex\") };";
      Setup "let stack = ConfigLayerStack::new( \
            vec![ConfigLayerEntry::new_with_raw_toml( \
            ConfigLayerSource::LegacyManagedConfigTomlFromMdm, mdm_value, \
            raw_mdm_toml.to_string(), mdm_base_dir, )], ConfigRequirements::default(), \
            ConfigRequirementsToml::default(), ) .expect(\"config layer stack\");";
      Setup "let rendered = render_stack_to_text(&stack);";
      Check "assert!(rendered.contains(\"legacy managed_config.toml (MDM) (enabled)\"));";
      Check "assert!(rendered.contains(\"MDM value:\"));";
      Check "assert!(rendered.contains(\"# managed by MDM\"));";
      Check "assert!(rendered.contains(\"model = \\\"managed_model\\\"\"));";
      Check "assert!(rendered.contains(\"approval_policy = \\\"never\\\"\"));" ]

(* src/debug_config.rs:1337 *)
let debug_config_output_shows_enterprise_managed_layer_value () =
  scenario
    [ Setup "let raw_cloud_toml = r#\" # managed by cloud model = \"enterprise_model\" \
            approval_policy = \"never\" \"#;";
      Setup "let cloud_value = toml::from_str::<TomlValue>(raw_cloud_toml).expect(\"clou \
            d value\");";
      Setup "let cloud_base_dir = if cfg!(windows) { absolute_path(\"C:\\\\codex\") } \
            else { absolute_path(\"/var/lib/codex\") };";
      Setup "let stack = ConfigLayerStack::new( \
            vec![ConfigLayerEntry::new_with_raw_toml( \
            ConfigLayerSource::EnterpriseManaged { id: \"cfg_123\".to_string(), name: \
            \"Base policy\".to_string(), }, cloud_value, raw_cloud_toml.to_string(), \
            cloud_base_dir, )], ConfigRequirements::default(), \
            ConfigRequirementsToml::default(), ) .expect(\"...";
      Setup "let rendered = render_stack_to_text(&stack);";
      Check "assert!(rendered.contains(\"enterprise-managed (Base policy, cfg_123) \
            (enabled)\"));";
      Check "assert!(rendered.contains(\"Enterprise-managed config value:\"));";
      Check "assert!(!rendered.contains(\"MDM value:\"));";
      Check "assert!(rendered.contains(\"# managed by cloud\"));";
      Check "assert!(rendered.contains(\"model = \\\"enterprise_model\\\"\"));";
      Check "assert!(rendered.contains(\"approval_policy = \\\"never\\\"\"));" ]

(* src/debug_config.rs:1375 *)
let debug_config_output_normalizes_empty_web_search_mode_list () =
  scenario
    [ Setup "let requirements = ConfigRequirements { web_search_mode: \
            ConstrainedWithSource::new( Constrained::allow_any(WebSearchMode::Disabled), \
            Some(RequirementSource::LegacyManagedConfigTomlFromMdm), ), \
            ..ConfigRequirements::default() };";
      Setup "let requirements_toml = ConfigRequirementsToml { allowed_approval_policies: \
            None, allowed_approvals_reviewers: None, allowed_sandbox_modes: None, \
            allowed_permission_profiles: None, default_permissions: None, \
            remote_sandbox_config: None, allowed_web_search_modes: Some(Vec::new()), \
            allow_managed_hooks_only: None, allo...";
      Setup "let stack = ConfigLayerStack::new(Vec::new(), requirements, \
            requirements_toml) .expect(\"config layer stack\");";
      Setup "let rendered = render_stack_to_text(&stack);";
      Setup "let requirements_source = (RequirementSource::LegacyManagedConfigTomlFromMd \
            m).to_string();";
      Check "assert!(rendered.contains(&format!( \"allowed_web_search_modes: disabled \
            (source: {requirements_source})\" )));" ]

(* src/debug_config.rs:1424 *)
let debug_config_output_lists_managed_hooks_requirement () =
  scenario
    [ Setup "let requirements = ConfigRequirements { managed_hooks: \
            Some(ConstrainedWithSource::new( \
            Constrained::allow_any(ManagedHooksRequirementsToml { managed_dir: Some(if \
            cfg!(windows) { std::path::PathBuf::from(r\"C:\\enterprise\\hooks\") } else \
            { std::path::PathBuf::from(\"/enterprise/hooks\") }), windows_managed_dir: \
            Some(std:...";
      Setup "let requirements_toml = ConfigRequirementsToml { hooks: requirements \
            .managed_hooks .as_ref() .map(|hooks| hooks.get().clone()), \
            ..ConfigRequirementsToml::default() };";
      Setup "let stack = ConfigLayerStack::new(Vec::new(), requirements, \
            requirements_toml) .expect(\"config layer stack\");";
      Setup "let rendered = render_stack_to_text(&stack);";
      Setup "let requirements_source = (RequirementSource::LegacyManagedConfigTomlFromMd \
            m).to_string();";
      Check "assert!(rendered.contains(\"hooks:\"));";
      Check "assert!(rendered.contains(\"handlers=1\"));";
      Check "assert!(rendered.contains(&format!(\"(source: {requirements_source})\")));" ]

(* src/debug_config.rs:1473 *)
let session_all_proxy_url_uses_socks_when_enabled () =
  scenario
    [ Check "assert_eq!( session_all_proxy_url( \"127.0.0.1:3128\", \"127.0.0.1:8081\", \
            /*socks_enabled*/ true ), \"socks5h://127.0.0.1:8081\".to_string() );" ]

(* src/debug_config.rs:1485 *)
let session_all_proxy_url_uses_http_when_socks_disabled () =
  scenario
    [ Check "assert_eq!( session_all_proxy_url( \"127.0.0.1:3128\", \"127.0.0.1:8081\", \
            /*socks_enabled*/ false ), \"http://127.0.0.1:3128\".to_string() );" ]

(* ---- src/device_login_tests.rs ---- *)

(* src/device_login_tests.rs:18 *)
let device_prompt_shows_where_to_enter_the_code_and_how_to_cancel () =
  scenario
    [ Setup "let prompt = codex_app_server_protocol::GatewayOAuthPrompt { login_id: \
            \"attempt\".into(), verification_url: \
            \"https://login.example.com/device\".into(), user_code: \
            \"ABCD-EFGH\".into(), };";
      Setup "let backend = crate::test_backend::VT100Backend::new(/*width*/ 80, \
            /*height*/ 16);";
      Setup "let mut terminal = ratatui::Terminal::new(backend).unwrap();";
      Act "terminal .draw(|frame| { crate::onboarding::onboarding_screen::render_gateway \
            _device_prompt( &prompt, frame.area(), frame.buffer_mut(), ) }) .unwrap();";
      Snapshot "insta::assert_snapshot!(terminal.backend().to_string());" ]

(* src/device_login_tests.rs:39 *)
let login_success_is_not_lost_while_waiting_for_the_device_code () =
  scenario
    [ Setup "let (mut session, gateway) = gateway_session([ \
            vec![gateway_needs_sign_in(/*id*/ 1)], vec![ \
            json!({\"id\":\"approval\",\"method\":\"item/fileChange/requestApproval\",\" \
            params\":{ \"threadId\":\"thread\", \"turnId\":\"turn\", \
            \"itemId\":\"edit\", \"startedAtMs\":0 }}), \
            json!({\"method\":\"account/gatewayOAuth/changed\",\"params\":{ \
            \"providerId\":\"...";
      Setup "let prompt = start_at_startup(&mut session).await?.expect(\"device code\");";
      Setup "let origin = session.request_handle();";
      Act "tokio::time::timeout(std::time::Duration::from_secs(2), async { loop { let \
            event = session.next_event().await.expect(\"session open\"); if \
            super::handle_event_during_device_login(&prompt, event.event, \
            &origin).await? { break; } } Ok::<_, std::io::Error>(()) }) .await??;";
      Setup "let received = tokio::time::timeout( std::time::Duration::from_secs(2), \
            gateway.wait_for_request(/*connection_index*/ 0, /*request_index*/ 4), ) \
            .await?;";
      Check "assert_eq!(received.body_json()[\"id\"], \"approval\");";
      Check "assert_eq!(received.body_json()[\"error\"][\"code\"], -32000);";
      Act "Ok(())" ]

(* src/device_login_tests.rs:78 *)
let losing_the_connection_during_device_login_explains_how_to_recover () =
  scenario
    [ Setup "let (mut session, gateway) = gateway_session([ \
            vec![gateway_needs_sign_in(/*id*/ 1)], vec![device_login_response(/*id*/ \
            2)], ]) .await?;";
      Setup "let prompt = start_at_startup(&mut session).await?.expect(\"device code\");";
      Act "gateway.shutdown().await;";
      Setup "let event = tokio::time::timeout(std::time::Duration::from_secs(10), \
            session.next_event()) .await? .expect(\"disconnect event\");";
      Setup "let error = super::handle_event_during_device_login(&prompt, event.event, \
            &session.request_handle()) .await .expect_err(\"sign-in should stop when the \
            connection closes\");";
      Snapshot "insta::assert_snapshot!(error.to_string(), @\"Codex lost its connection \
            during setup. Restart Codex to continue.\");";
      Act "Ok(())" ]

(* src/device_login_tests.rs:99 *)
let selecting_openai_skips_gateway_sign_in () =
  scenario
    [ Setup "let (mut session, gateway) = \
            gateway_session([vec![json!({\"id\":1,\"result\":{ \
            \"providerId\":\"openai\",\"providerName\":\"OpenAI\",\"required\":false,\"s \
            tatus\":null }})]]) .await?;";
      Act "session.model_provider_override = Some(\"openai\".into());";
      Setup "let home = tempfile::tempdir()?;";
      Setup "let config = load_default_config_for_test(&home).await;";
      Setup "let prompt = super::start_if_needed( &mut session, \
            &SessionSelection::StartFresh, &config, async { panic!(\"OpenAI sign-in \
            should not probe for a browser\") }, ) .await?;";
      Check "assert_eq!(prompt, None);";
      Check "assert_eq!( gateway.single_connection()[2].body_json()[\"params\"], \
            json!({\"modelProvider\":\"openai\"}) );";
      Check "assert!( gateway .single_connection() .iter() .all(|request| \
            request.body_json()[\"method\"] != \"account/gatewayOAuth/login\") );";
      Act "Ok(())" ]

(* src/device_login_tests.rs:129 *)
let legacy_servers_skip_device_login_but_current_servers_report_read_errors () =
  scenario
    [ Setup "let reason = \"Named read rejected\";";
      Check "for legacy in [true, false] { let mut state = \
            json!({\"providerId\":\"openai\",\"providerName\":\"OpenAI\",\"required\":fa \
            lse,\"status\":null}); if !legacy { state[\"supportsDeviceAuth\"] = \
            json!(false); } let (mut session, gateway) = gateway_session([ \
            vec![json!({\"id\":1,\"error\":{\"code\":-32600,\"message\":reason}})], \
            vec![json!({\"i...";
      Act "Ok(())" ]

(* src/device_login_tests.rs:158 *)
let resuming_a_running_thread_signs_in_to_its_saved_gateway () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let id = ThreadId::new();";
      Setup "let thread = json!({\"id\":id, \"sessionId\":id, \"preview\":\"\", \
            \"ephemeral\":false, \"modelProvider\":\"company\", \
            \"status\":{\"type\":\"idle\"}, \"createdAt\":0, \"updatedAt\":0, \
            \"cwd\":home.path(), \"cliVersion\":\"1\", \"source\":\"cli\", \"turns\":[]});";
      Setup "let (mut session, gateway) = gateway_session([ \
            vec![json!({\"id\":1,\"result\":{\"thread\":thread}})], \
            vec![gateway_needs_sign_in(/*id*/ 2)], vec![device_login_response(/*id*/ \
            3)], ]) .await?;";
      Act "session.model_provider_override = Some(\"openai\".into());";
      Setup "let resume = SessionSelection::Resume(SessionTarget { backend_id: \
            session.backend_id(), thread_id: id, path: None, cwd: None, history_mode: \
            None, });";
      Setup "let config = load_default_config_for_test(&home).await;";
      Setup "let prompt = super::start_if_needed(&mut session, &resume, &config, \
            std::future::ready(true)).await?;";
      Check "assert!(prompt.is_some());";
      Setup "let requests = gateway.single_connection();";
      Check "assert_eq!( requests[3].body_json()[\"params\"], \
            json!({\"modelProvider\":\"company\"}) );";
      Check "assert_eq!( requests[4].body_json()[\"params\"], \
            json!({\"modelProvider\":\"company\",\"target\":null,\"deviceAuth\":true}) );";
      Act "Ok(())" ]

(* src/device_login_tests.rs:194 *)
let start_at_startup () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let config = load_default_config_for_test(&home).await;";
      Act "Ok(super::start_if_needed( session, &SessionSelection::StartFresh, &config, \
            std::future::ready(true), ) .await?)" ]

(* src/device_login_tests.rs:208 *)
let gateway_session () =
  scenario
    [ Setup "let mut script = vec![ vec![json!({\"id\": \"initialize\", \"result\": \
            {\"userAgent\": \"gateway-test/1.0\"}})], vec![], // initialized \
            notification ];";
      Act "script.extend(replies);";
      Act "// Keep the connection open after the final reply. An extra request is \
            recorded and closes it. script.push(vec![]);";
      Setup "let gateway = start_websocket_server(vec![script]).await;";
      Setup "let client = crate::connect_remote_app_server(crate::resolve_remote_addr(ga \
            teway.uri())?).await?;";
      Act "Ok(( AppServerSession::new(BackendId::new(), client, \
            ThreadParamsMode::Embedded), gateway, ))" ]

(* src/device_login_tests.rs:227 *)
let device_login_response () =
  scenario
    [ Act "json!({\"id\": id, \"result\": {\"prompt\": { \"loginId\": \"device\", \
            \"verificationUrl\": \"https://login.example/device\", \"userCode\": \
            \"ABCD-EFGH\" }}})" ]

(* src/device_login_tests.rs:233 *)
let gateway_needs_sign_in () =
  scenario
    [ Act "json!({\"id\": id, \"result\": { \"providerId\": \"company\", \
            \"providerName\": \"Company\", \"required\": true, \"supportsDeviceAuth\": \
            true, \"status\": \"notReady\" }})" ]

(* ---- src/diff_render.rs ---- *)

(* src/diff_render.rs:1277 *)
let syntax_colors_follow_the_actual_diff_background () =
  scenario
    [ Act "use ratatui::buffer::Buffer;";
      Act "use ratatui::layout::Rect;";
      Act "use ratatui::widgets::Widget;";
      Setup "let colors = crate::terminal_probe::DefaultColors { fg: (30, 30, 30), bg: \
            (255, 255, 255), };";
      Snapshot "crate::terminal_palette::with_test_default_colors(colors, || { let spans \
            = [ RtSpan::from(\"let value = 1;\") .fg(rgb_color((235, 210, 170))) .dim(), \
            RtSpan::from(\" plain\"), RtSpan::from(\" reset\").fg(Color::Reset), ]; let \
            style = DiffRenderStyleContext { theme: DiffTheme::Light, color_level: \
            DiffColorLevel::TrueColor,..." ]

(* src/diff_render.rs:1332 *)
let ansi16_add_style_uses_foreground_only () =
  scenario
    [ Setup "let style = style_add( DiffTheme::Dark, DiffColorLevel::Ansi16, \
            fallback_diff_backgrounds(DiffTheme::Dark, DiffColorLevel::Ansi16), );";
      Check "assert_eq!(style.fg, Some(Color::Green));";
      Check "assert_eq!(style.bg, None);" ]

(* src/diff_render.rs:1343 *)
let ansi16_del_style_uses_foreground_only () =
  scenario
    [ Setup "let style = style_del( DiffTheme::Dark, DiffColorLevel::Ansi16, \
            fallback_diff_backgrounds(DiffTheme::Dark, DiffColorLevel::Ansi16), );";
      Check "assert_eq!(style.fg, Some(Color::Red));";
      Check "assert_eq!(style.bg, None);" ]

(* src/diff_render.rs:1354 *)
let ansi16_sign_styles_use_foreground_only () =
  scenario
    [ Setup "let add_sign = style_sign_add( DiffTheme::Dark, DiffColorLevel::Ansi16, \
            fallback_diff_backgrounds(DiffTheme::Dark, DiffColorLevel::Ansi16), );";
      Check "assert_eq!(add_sign.fg, Some(Color::Green));";
      Check "assert_eq!(add_sign.bg, None);";
      Setup "let del_sign = style_sign_del( DiffTheme::Dark, DiffColorLevel::Ansi16, \
            fallback_diff_backgrounds(DiffTheme::Dark, DiffColorLevel::Ansi16), );";
      Check "assert_eq!(del_sign.fg, Some(Color::Red));";
      Check "assert_eq!(del_sign.bg, None);" ]

(* src/diff_render.rs:1371 *)
let render_patch () =
  scenario
    [ Act "create_diff_summary( &convert_patch_changes(changes, /*environment_cwd*/ \
            None), cwd, wrap_cols, )" ]

(* src/diff_render.rs:1383 *)
let diff_summary_for_tests () =
  scenario
    [ Act "render_patch(changes, &PathBuf::from(\"/\"), /*wrap_cols*/ 80)" ]

(* src/diff_render.rs:1387 *)
let snapshot_lines () =
  scenario
    [ Setup "let mut terminal = Terminal::new(TestBackend::new(width, \
            height)).expect(\"terminal\");";
      Act "terminal .draw(|f| { Paragraph::new(Text::from(lines)) .wrap(Wrap { trim: \
            false }) .render(f.area(), f.buffer_mut()) }) .expect(\"draw\");";
      Check "assert!( terminal .backend() .buffer() .content() .iter() .all(|cell| \
            !cell.symbol().contains('\\t')), \"diff buffer should not contain literal \
            tabs\" );";
      Snapshot "assert_snapshot!(name, terminal.backend());" ]

(* src/diff_render.rs:1414 *)
let line_display_width () =
  scenario
    [ Act "line.spans .iter() .map(|span| display_width(span.content.as_ref())) .sum()" ]

(* src/diff_render.rs:1421 *)
let snapshot_lines_text () =
  scenario
    [ Act "// Convert Lines to plain text rows and trim trailing spaces so it's // \
            easier to validate indentation visually in snapshots. let text = lines \
            .iter() .map(|l| { l.spans .iter() .map(|s| s.content.as_ref()) \
            .collect::<String>() }) .map(|s| s.trim_end().to_string()) \
            .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "assert_snapshot!(name, text);" ]

let all_scenarios =
  [ turn_program_uses_catalog_and_preserves_legacy_models ();
    side_chats_never_request_daybreak ();
    automatic_turns_respect_required_programs_but_never_override_off ();
    refusal_guidance_uses_the_model_catalog ();
    debug_config_output_lists_agents_fields ();
    empty_toml_table ();
    absolute_path ();
    render_to_text ();
    render_stack_to_text ();
    render_stack_to_text_with_sandbox_mode_filter ();
    debug_config_output_lists_all_layers_including_disabled ();
    debug_config_output_lists_requirement_sources ();
    debug_config_output_filters_sandbox_modes_blocked_by_deny_read_requirements ();
    debug_config_output_lists_approvals_reviewer_as_requirement ();
    debug_config_output_formats_unix_socket_permissions ();
    debug_config_network_requirement_surfaces ();
    debug_config_output_lists_session_flag_key_value_pairs ();
    debug_config_output_shows_legacy_mdm_layer_value ();
    debug_config_output_shows_enterprise_managed_layer_value ();
    debug_config_output_normalizes_empty_web_search_mode_list ();
    debug_config_output_lists_managed_hooks_requirement ();
    session_all_proxy_url_uses_socks_when_enabled ();
    session_all_proxy_url_uses_http_when_socks_disabled ();
    device_prompt_shows_where_to_enter_the_code_and_how_to_cancel ();
    login_success_is_not_lost_while_waiting_for_the_device_code ();
    losing_the_connection_during_device_login_explains_how_to_recover ();
    selecting_openai_skips_gateway_sign_in ();
    legacy_servers_skip_device_login_but_current_servers_report_read_errors ();
    resuming_a_running_thread_signs_in_to_its_saved_gateway ();
    start_at_startup ();
    gateway_session ();
    device_login_response ();
    gateway_needs_sign_in ();
    syntax_colors_follow_the_actual_diff_background ();
    ansi16_add_style_uses_foreground_only ();
    ansi16_del_style_uses_foreground_only ();
    ansi16_sign_styles_use_foreground_only ();
    render_patch ();
    diff_summary_for_tests ();
    snapshot_lines ();
    line_display_width ();
    snapshot_lines_text () ]

(* ---- executable semantic pins ---- *)
(* daybreak program selection: side chats never request
   Daybreak, automatic turns respect required programs,
   ineligible enable is an error; device-login gating. *)
let daybreak_debug_config_device_login_diff_pin =
  let module D = Codex_precision_hyperlink_daybreak in
  let model programs =
    { D.model = "gpt-x"; D.show_in_picker = true;
      D.is_default = true; D.model_specialty = None;
      D.available_access_programs =
        Some { D.cyber = programs } }
  in
  let models = [ model [ D.Program_daybreak_blue ] ] in
  D.daybreak_program_for_turn models "gpt-x" true None
  = Ok (Some D.Program_daybreak_blue)
  && (match D.daybreak_side_chat_program models "gpt-x" true with
      | Error _ -> true
      | Ok _ -> false)
  && (match
        D.daybreak_program_for_turn models "gpt-x" false
          (Some true)
      with
      | Error _ -> true
      | Ok _ -> false)
  && D.daybreak_program_for_turn
       [ model [ D.Program_standard; D.Program_daybreak_red ] ]
       "gpt-x" true None
     = Ok (Some D.Program_standard)
  && Codex_app_info_backend_cli.needs_device_login
       ~supports_device_auth:true ~prefer_device:true
  && Codex_app_info_backend_cli.is_daybreak_model
       "gpt-daybreak-blue-latest"
