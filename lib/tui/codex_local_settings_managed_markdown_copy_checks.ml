(* codex local settings managed markdown copy checks: body transcription.
   Upstream: local settings, managed defaults/worktree and markdown copy-target tests
   at 52baeae (39 declarations), as ordered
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

(* ---- src/local_settings_tests.rs ---- *)

(* src/local_settings_tests.rs:15 *)
let launch_screen_mode_survives_configuration_reload () =
  scenario
    [ Act "use crate::transcript_mode::TranscriptMode;";
      Act "use codex_config::types::AltScreenMode;";
      Setup "let home = AbsolutePathBuf::current_dir()?;";
      Setup "let layers = ConfigLayerStack::default();";
      Check "assert_eq!( (local.transcript_mode, local.tui.alternate_screen \
       ), (expected_mode, expected_alt), );";
      Check "assert_eq!(local.reloaded(&layers)?, expected_reload);";
      Check "assert_eq!(refreshed.clone().for_tui(&tui), expected_launch);" ]

(* src/local_settings_tests.rs:84 *)
let system_motion_suppresses_animations_without_changing_saved_preferences () =
  scenario
    [ Act "use crate::motion::MotionMode;";
      Act "for configured in [true, false]";
      Setup "let home = tempfile::tempdir()?;";
      Check "assert_eq!(reduced, expected);";
      Check "assert_eq!(animated.tui.animations, configured);";
      Check "assert_eq!(config.animations, configured);";
      Check "assert_eq!( std::fs::read_to_string(home.path().join(\"config. \
       toml\"))?, config_text );" ]

(* src/local_settings_tests.rs:121 *)
let local_load_preserves_defaults_and_resolved_overrides () =
  scenario
    [ Act "for (config_text, expected_server) in [ (\"\", None), ( r#\" a \
       nalytics.enabled = false [tui] animations = false show_t...";
      Setup "let home = tempfile::tempdir()?;";
      Check "assert_eq!(config.startup_warnings, Vec::<String>::new());";
      Check "assert_eq!(config.tui_mouse_scroll_speed, Some(1.5));";
      Check "assert!(config.tui_fullscreen_transcript);";
      Check "assert_eq!(config.tui_collapse_turn_details, config_text.is_em \
       pty());";
      Check "assert_eq!( bootstrap.config_toml.analytics.as_ref().unwrap(). \
       enabled, Some(true) );" ]

(* src/local_settings_tests.rs:289 *)
let malformed_status_line_provider_uses_project_and_user_validation_rules () =
  scenario
    [ Act "use codex_config::ConfigLayerSource;";
      Setup "let home = tempfile::tempdir()?;";
      Check "assert_eq!( project_layer.version, codex_config::version_for_t \
       oml(&project_layer.config) );";
      Check "assert_eq!( project_layer.config[\"tui\"][\"status_line_provid \
       er\"].as_integer(), Some(42) );";
      Check "assert_eq!( project_layer.config[\"model_instructions_file\"]. \
       as_str(), project_config.join(\"instructions.md\").to_str...";
      Check "assert_eq!( layers.effective_config()[\"tui\"][\"status_line_p \
       rovider\"].as_str(), Some(\"default\") );";
      Check "assert_eq!( layers.origins_with_path_filter( |path| path.start \
       s_with(&[\"tui\".into(), \"status_line_provider\".into()]..." ]

(* src/local_settings_tests.rs:407 *)
let status_line_provider_requires_a_complete_identity_in_the_selected_profile () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let profile = AbsolutePathBuf::from_absolute_path(home.path(). \
       join(\"work.config.toml\"))?;";
      Act "std::fs::write( home.path().join(\"config.toml\"), \"[tui]\\ns \
       tatus_line_provider = { server = 'personal', tool = 'usag...";
      Act "for partial in [\"server = 'work'\", \"tool = 'quota'\"]";
      Act "std::fs::write( &profile, format!(\"[tui]\\nstatus_line_provid \
       er = {{ {partial} }}\\n\"), )?;";
      Setup "let config = ConfigBuilder::default() .codex_home(home.path(). \
       to_path_buf()) .loader_overrides(LoaderOverrides { us...";
      Check "assert_eq!( config.tui_status_line_provider.as_deref(), Some(& \
       StatusLineSelection::Builtin(BuiltinStatusLine::Defau..." ]

(* src/local_settings_tests.rs:438 *)
let copy_on_select_respects_terminal_defaults_and_config_overrides () =
  scenario
    [ Act "for (configured, launch_override, expected) in [ (None, None,  \
       CopyOnSelect::Auto), (Some(\"auto\"), None, CopyOnSelec...";
      Setup "let home = tempfile::tempdir()?;";
      Setup "let config_path = home.path().join(\"config.toml\");";
      Setup "let config_text = configured .map(|mode| format!(\"[tui]\\ncop \
       y_on_select = \\\"{mode}\\\"\\n\")) .unwrap_or_default();";
      Check "assert_eq!( (config.tui_copy_on_select, local.tui.copy_on_sele \
       ct), (expected, expected), );";
      Check "assert_eq!( local.copy_on_select_with( crate::terminal_capabil \
       ities::forwards_copy_shortcut_for(&terminal) ), match...";
      Check "assert_eq!(std::fs::read_to_string(config_path)?, config_text) \
       ;" ]

(* src/local_settings_tests.rs:545 *)
let local_writes_preserve_selected_user_file_and_home_destinations () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Act "std::fs::write( home.path().join(\"config.toml\"), \"[tui]\\nn \
       otifications = [\\\"agent-turn-complete\\\"]\\n\", )?;";
      Check "assert_eq!(local.user_config_path, selected);";
      Check "assert!(local.custom_notification_filters);";
      Check "assert_eq!( LocalSettings::from_layers(&reloaded.codex_home, & \
       reloaded.config_layer_stack)? .tui .theme .as_deref()...";
      Check "assert_eq!( home_config[\"tui\"][\"session_picker_view\"].as_s \
       tr(), Some(\"comfortable\") );";
      Check "assert_eq!(home_config[\"tui\"].get(\"theme\"), None);" ]

(* src/local_settings_tests.rs:598 *)
let screen_reader_default_yields_to_preferences_on_reload () =
  scenario
    [ Act "use crate::motion::MotionMode;";
      Setup "let home = tempfile::tempdir()?;";
      Act "for (config_text, expected) in [ (\"\", false), (\"[tui]\\nani \
       mations = true\\n\", true), (\"[tui]\\nanimations = false\\n\" \
       ,...";
      Act "std::fs::write(home.path().join(\"config.toml\"), config_text) \
       ?;";
      Setup "let config = ConfigBuilder::default() .codex_home(home.path(). \
       to_path_buf()) .loader_overrides(LoaderOverrides { ig...";
      Setup "let mut local = LocalSettings::from_layers(&config.codex_home, \
        &config.config_layer_stack)?;";
      Check "assert_eq!(local.tui.animations, expected);" ]

(* ---- src/managed_new_thread_defaults_tests.rs ---- *)

(* src/managed_new_thread_defaults_tests.rs:10 *)
let test_config () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = ConfigBuilder::default() .codex_home(codex_home.p \
       ath().to_path_buf()) .build() .await .expect(\"config\");";
      Act "(codex_home, config)" ]

(* src/managed_new_thread_defaults_tests.rs:29 *)
let applies_managed_defaults_to_a_new_thread_config () =
  scenario
    [ Setup "let (_codex_home, mut actual) = test_config().await;";
      Act "actual.model = Some(\"configured-model\".to_string());";
      Act "actual.model_reasoning_effort = Some(ReasoningEffort::Low);";
      Act "actual.service_tier = Some(\"flex\".to_string());";
      Setup "let mut expected = actual.clone();";
      Act "expected.model = Some(\"managed-model\".to_string());";
      Check "assert_eq!(actual, expected);" ]

(* src/managed_new_thread_defaults_tests.rs:50 *)
let explicit_model_skips_managed_model_and_reasoning_effort () =
  scenario
    [ Setup "let (_codex_home, mut actual) = test_config().await;";
      Act "actual.model = Some(\"explicit-model\".to_string());";
      Act "actual.model_reasoning_effort = None;";
      Act "actual.service_tier = Some(\"flex\".to_string());";
      Setup "let mut expected = actual.clone();";
      Act "expected.service_tier = Some(ServiceTier::Fast.request_value() \
       .to_string());";
      Check "assert_eq!(actual, expected);" ]

(* src/managed_new_thread_defaults_tests.rs:68 *)
let explicit_reasoning_effort_skips_managed_model_and_reasoning_effort () =
  scenario
    [ Setup "let (_codex_home, mut actual) = test_config().await;";
      Act "actual.model = Some(\"configured-model\".to_string());";
      Act "actual.model_reasoning_effort = Some(ReasoningEffort::Low);";
      Act "actual.service_tier = Some(\"flex\".to_string());";
      Setup "let mut expected = actual.clone();";
      Act "expected.service_tier = Some(ServiceTier::Fast.request_value() \
       .to_string());";
      Check "assert_eq!(actual, expected);" ]

(* src/managed_new_thread_defaults_tests.rs:91 *)
let explicit_launch_overrides_take_precedence () =
  scenario
    [ Setup "let (_codex_home, mut actual) = test_config().await;";
      Act "actual.model = Some(\"explicit-model\".to_string());";
      Act "actual.model_reasoning_effort = Some(ReasoningEffort::Low);";
      Act "actual.service_tier = Some(\"flex\".to_string());";
      Setup "let expected = actual.clone();";
      Setup "let cli_kv_overrides = vec![( \"model_reasoning_effort\".to_st \
       ring(), TomlValue::String(\"low\".to_string()), )];";
      Check "assert_eq!(actual, expected);" ]

(* src/managed_new_thread_defaults_tests.rs:118 *)
let selected_custom_provider_and_service_tier_preserve_the_profile_model () =
  scenario
    [ Setup "let home = tempfile::tempdir().expect(\"tempdir\");";
      Act "std::fs::write(home.path().join(\"config.toml\"), \"model = \\ \
       \"base-model\\\"\\n\") .expect(\"base config\");";
      Act "std::fs::write( home.path().join(\"custom.config.toml\"), \"mo \
       del = \\\"custom-model\\\"\\nmodel_provider = \\\"custom\\\"\\ \
       nser...";
      Setup "let mut actual = ConfigBuilder::default() .codex_home(home.pat \
       h().to_path_buf()) .loader_overrides(LoaderOverrides ...";
      Check "assert_eq!(actual.model.as_deref(), Some(\"custom-model\"));";
      Check "assert_eq!(actual.model_provider_id, \"custom\");";
      Check "assert_eq!(actual, expected);" ]

(* src/managed_new_thread_defaults_tests.rs:153 *)
let managed_defaults_win_when_a_project_setting_shadows_the_selected_profile () =
  scenario
    [ Setup "let home = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let project = tempfile::tempdir().expect(\"project\");";
      Act "std::fs::write( home.path().join(\"work.config.toml\"), \"mode \
       l = \\\"profile-model\\\"\\n\", ) .expect(\"profile\");";
      Act "std::fs::create_dir(project.path().join(\".codex\")).expect(\" \
       project config directory\");";
      Check "assert_eq!(actual.model.as_deref(), Some(\"project-model\"));";
      Check "assert!(actual.config_layer_stack.layers_high_to_low().any(|la \
       yer| { matches!( layer.name, ConfigLayerSource::User ...";
      Check "assert_eq!(actual, expected);" ]

(* ---- src/managed_worktree_model_tests.rs ---- *)

(* src/managed_worktree_model_tests.rs:13 *)
let model_call () =
  scenario
    [ Act "model.reset().await;";
      Setup "let call = if tool == \"exec_command\"";
      Act "responses::ev_function_call(tool, tool, &arguments.to_string() \
       )";
      Act "responses::ev_function_call_with_namespace( tool, \"mcp__codex \
       _tui\", tool, &arguments.to_string(), )";
      Setup "let mock = responses::mount_sse_sequence( model, vec![ respons \
       es::sse(vec![call, responses::ev_completed(\"call\")]),...";
      Setup "let _: TurnStartResponse = server .request_handle() .request_t \
       yped(ClientRequest::TurnStart { request_id: request_i...";
      Check "assert_eq!( requests.len(), 2, \"model must observe the MCP re \
       sult before answering\" );" ]

(* ---- src/managed_worktree_tools_tests.rs ---- *)

(* src/managed_worktree_tools_tests.rs:42 *)
let start_server () =
  scenario
    [ Setup "let mut server = crate::start_embedded_app_server_for_picker(c \
       onfig).await?;";
      Setup "let (events, _events_rx) = tokio::sync::mpsc::unbounded_channe \
       l();";
      Setup "let (status, _status_rx) = tokio::sync::broadcast::channel(16) \
       ;";
      Act "server .start_dynamic_tool_mcp( config.clone(), Default::defau \
       lt(), false, crate::app_event_sender::AppEventSender:...";
      Act "Ok(server)" ]

(* src/managed_worktree_tools_tests.rs:61 *)
let creation_attaches_to_original_task_and_survives_service_restart () =
  scenario
    [ Act "boxed_future!(creation_attaches_to_original_task_and_survives_ \
       service_restart_scenario()).await" ]

(* src/managed_worktree_tools_tests.rs:66 *)
let creation_attaches_to_original_task_and_survives_service_restart_scenario () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let responses = app_test_support::create_mock_responses_server \
       _repeating_assistant(\"Ready\").await;";
      Check "assert!(error.to_string().contains(\"owns the TUI tools namesp \
       ace\"));";
      Check "assert!(started.task_tools_available);";
      Check "assert!( !tools .execute( server.request_handle(), Uuid::new_v \
       4().to_string(), \"create_worktree\", json!({\"async\":tr...";
      Check "assert!(!tools.manager.settings().root.exists());";
      Check "assert!(!refused.success, \"{refused:?}\");" ]

(* src/managed_worktree_tools_tests.rs:377 *)
let model_tests_decl =
  "mod model_tests;"

(* ---- src/markdown.rs ---- *)

(* src/markdown.rs:474 *)
let copy_targets_preserve_fenced_code_language_and_exact_content () =
  scenario
    [ Setup "let markdown = \"```python title=example\\nprint('hi')\\n```\\ \
       n\\n ignored()\\n\\n~~~\\nplain()\\n~~~\";";
      Check "assert_eq!( extract_copy_targets(markdown), vec![ CopyTarget:: \
       Code { language: Some(\"python\".to_string()), content:...";
      Check "assert_eq!( extract_copy_targets(\"```powershell\\r\\nGet-Item \
        .\\r\\nWrite-Output ok\\r\\n```\\r\\n\"), vec![CopyTarget::Co \
       d..." ]

(* src/markdown.rs:500 *)
let copy_targets_preserve_nested_quote_markdown_and_source_order () =
  scenario
    [ Setup "let markdown = \"> outer **bold**\\n> > inner *quote*\\n> ```s \
       h\\n> nested()\\n> ```\\n\";";
      Check "assert_eq!( extract_copy_targets(markdown), vec![ CopyTarget:: \
       Quote(Arc::from( \"outer **bold**\\n> inner *quote*\\n``..." ]

(* src/markdown.rs:517 *)
let copy_targets_exclude_blockquotes_without_prose () =
  scenario
    [ Setup "let markdown = concat!( \"> > ::git-stage{cwd=\\\"/repo\\\"}\\ \
       n\\n\", \"> ::git-stage{cwd=\\\"/repo\\\"}\\n> ```sh\\n> code( \
       )\\n> `...";
      Check "assert_eq!( extract_copy_targets(markdown), vec![ CopyTarget:: \
       Code { language: Some(\"sh\".to_string()), content: Arc..." ]

(* src/markdown.rs:535 *)
let lines_to_strings () =
  scenario
    [ Act "lines .iter() .map(|l| { l.spans .iter() .map(|s| s.content.cl \
       one()) .collect::<String>() }) .collect()" ]

(* src/markdown.rs:548 *)
let citations_render_as_plain_text () =
  scenario
    [ Setup "let src = \"Before 【F:/x.rs†L1】\\nAfter 【F:/x.rs†L3】\\n\";";
      Setup "let mut out = Vec::new();";
      Act "append_markdown(src, None, None, &mut out);";
      Setup "let rendered = lines_to_strings(&out);";
      Check "assert_eq!( rendered, vec![ \"Before 【F:/x.rs†L1】\".to_string( \
       ), \"After 【F:/x.rs†L3】\".to_string() ] );" ]

(* src/markdown.rs:563 *)
let indented_code_blocks_preserve_leading_whitespace () =
  scenario
    [ Setup "let src = \"Before\\n\\n code 1\\n\\nAfter\\n\";";
      Setup "let mut out = Vec::new();";
      Act "append_markdown(src, None, None, &mut out);";
      Setup "let lines = lines_to_strings(&out);";
      Check "assert_eq!(lines, vec![\"Before\", \"\", \" code 1\", \"\", \" \
       After\"]);" ]

(* src/markdown.rs:573 *)
let append_markdown_preserves_full_text_line () =
  scenario
    [ Setup "let src = \"Hi! How can I help with codex-rs today? Want me to \
        explore the repo, run tests, or work on a specific ch...";
      Setup "let mut out = Vec::new();";
      Act "append_markdown(src, None, None, &mut out);";
      Check "assert_eq!( out.len(), 1, \"expected a single rendered line fo \
       r plain text\" );";
      Setup "let rendered: String = out .iter() .flat_map(|l| l.spans.iter( \
       )) .map(|s| s.content.clone()) .collect::<Vec<_>>() ....";
      Check "assert_eq!( rendered, \"Hi! How can I help with codex-rs today \
       ? Want me to explore the repo, run tests, or work on a..." ]

(* src/markdown.rs:595 *)
let append_markdown_matches_tui_markdown_for_ordered_item () =
  scenario
    [ Setup "let mut out = Vec::new();";
      Act "append_markdown( \"1. Tight item\\n\", None, None, &mut out, ) \
       ;";
      Setup "let lines = lines_to_strings(&out);";
      Check "assert_eq!(lines, vec![\"1. Tight item\".to_string()]);" ]

(* src/markdown.rs:608 *)
let append_markdown_keeps_ordered_list_line_unsplit_in_context () =
  scenario
    [ Setup "let src = \"Loose vs. tight list items:\\n1. Tight item\\n\";";
      Setup "let mut out = Vec::new();";
      Act "append_markdown(src, None, None, &mut out);";
      Setup "let lines = lines_to_strings(&out);";
      Check "assert!( lines.iter().any(|s| s == \"1. Tight item\"), \"expec \
       ted '1. Tight item' rendered as a single line; got: {lin...";
      Check "assert!( !lines .windows(2) .any(|w| w[0].trim_end() == \"1.\" \
        && w[1] == \"Tight item\"), \"did not expect a split into..." ]

(* src/markdown.rs:630 *)
let append_markdown_agent_unwraps_markdown_fences_for_table_rendering () =
  scenario
    [ Setup "let src = \"```markdown\\n| A | B |\\n|---|---|\\n| 1 | 2 |\\n \
       ```\\n\";";
      Setup "let mut out = Vec::new();";
      Act "append_markdown_agent(src, None, &mut out);";
      Setup "let rendered = lines_to_strings(&out);";
      Check "assert!(rendered.iter().any(|line| line.contains('━')));";
      Check "assert!(rendered.iter().any(|line| line.contains(\" 1 2\")));" ]

(* src/markdown.rs:640 *)
let append_markdown_agent_unwraps_markdown_fences_for_no_outer_table_rendering () =
  scenario
    [ Setup "let src = \"```md\\nCol A | Col B | Col C\\n--- | --- | ---\\n \
       x | y | z\\n10 | 20 | 30\\n```\\n\";";
      Setup "let mut out = Vec::new();";
      Act "append_markdown_agent(src, None, &mut out);";
      Setup "let rendered = lines_to_strings(&out);";
      Check "assert!(rendered.iter().any(|line| line.contains('━')));";
      Check "assert!( rendered .iter() .any(|line| line.contains(\" Col A C \
       ol B Col C\")) );";
      Check "assert!( !rendered .iter() .any(|line| line.trim() == \"Col A  \
       | Col B | Col C\") );" ]

(* src/markdown.rs:659 *)
let append_markdown_agent_unwraps_markdown_fences_for_two_column_no_outer_table () =
  scenario
    [ Setup "let src = \"```md\\nA | B\\n--- | ---\\nleft | right\\n```\\n \
       \";";
      Setup "let mut out = Vec::new();";
      Act "append_markdown_agent(src, None, &mut out);";
      Setup "let rendered = lines_to_strings(&out);";
      Check "assert!(rendered.iter().any(|line| line.contains('━')));";
      Check "assert!(rendered.iter().any(|line| line.contains(\" left right \
       \")));";
      Check "assert!(!rendered.iter().any(|line| line.trim() == \"A | B\")) \
       ;" ]

(* src/markdown.rs:670 *)
let append_markdown_agent_unwraps_markdown_fences_for_single_column_table () =
  scenario
    [ Setup "let src = \"```md\\n| Only |\\n|---|\\n| value |\\n```\\n\";";
      Setup "let mut out = Vec::new();";
      Act "append_markdown_agent(src, None, &mut out);";
      Setup "let rendered = lines_to_strings(&out);";
      Check "assert!(rendered.iter().any(|line| line.contains('━')));";
      Check "assert!(!rendered.iter().any(|line| line.trim() == \"| Only | \
       \"));" ]

(* src/markdown.rs:680 *)
let append_markdown_agent_keeps_non_markdown_fences_as_code () =
  scenario
    [ Setup "let src = \"```rust\\n| A | B |\\n|---|---|\\n| 1 | 2 |\\n``` \
       \\n\";";
      Setup "let mut out = Vec::new();";
      Act "append_markdown_agent(src, None, &mut out);";
      Setup "let rendered = lines_to_strings(&out);";
      Check "assert_eq!( rendered, vec![ \"| A | B |\".to_string(), \"|---| \
       ---|\".to_string(), \"| 1 | 2 |\".to_string(), ] );" ]

(* src/markdown.rs:696 *)
let append_markdown_agent_unwraps_blockquoted_markdown_fence_table () =
  scenario
    [ Setup "let src = \"> ```markdown\\n> | A | B |\\n> |---|---|\\n> | 1  \
       | 2 |\\n> ```\\n\";";
      Setup "let rendered = unwrap_markdown_fences(src);";
      Check "assert!( !rendered.contains(\"```\"), \"expected markdown fenc \
       e markers to be removed: {rendered:?}\" );" ]

(* src/markdown.rs:706 *)
let append_markdown_agent_keeps_non_blockquoted_markdown_fence_with_blockquote_table_example () =
  scenario
    [ Setup "let src = \"```markdown\\n> | A | B |\\n> |---|---|\\n> | 1 |  \
       2 |\\n```\\n\";";
      Setup "let normalized = unwrap_markdown_fences(src);";
      Check "assert_eq!(normalized, src);" ]

(* src/markdown.rs:713 *)
let append_markdown_agent_keeps_markdown_fence_when_content_is_not_table () =
  scenario
    [ Setup "let src = \"```markdown\\n**bold**\\n```\\n\";";
      Setup "let mut out = Vec::new();";
      Act "append_markdown_agent(src, None, &mut out);";
      Setup "let rendered = lines_to_strings(&out);";
      Check "assert_eq!(rendered, vec![\"**bold**\".to_string()]);" ]

(* src/markdown.rs:722 *)
let unwrap_markdown_fences_repro_keeps_fence_without_header_delimiter_pair () =
  scenario
    [ Setup "let src = \"```markdown\\n| A | B |\\nnot a delimiter row\\n|  \
       --- | --- |\\n# Heading\\n```\\n\";";
      Setup "let normalized = unwrap_markdown_fences(src);";
      Check "assert_eq!(normalized, src);" ]

(* src/markdown.rs:729 *)
let append_markdown_agent_keeps_markdown_fence_with_blank_line_between_header_and_delimiter () =
  scenario
    [ Setup "let src = \"```markdown\\n| A | B |\\n\\n|---|---|\\n| 1 | 2 | \
       \\n```\\n\";";
      Setup "let rendered = unwrap_markdown_fences(src);";
      Check "assert_eq!(rendered, src);" ]

let all_scenarios =
  [ launch_screen_mode_survives_configuration_reload ();
    system_motion_suppresses_animations_without_changing_saved_preferences ();
    local_load_preserves_defaults_and_resolved_overrides ();
    malformed_status_line_provider_uses_project_and_user_validation_rules ();
    status_line_provider_requires_a_complete_identity_in_the_selected_profile ();
    copy_on_select_respects_terminal_defaults_and_config_overrides ();
    local_writes_preserve_selected_user_file_and_home_destinations ();
    screen_reader_default_yields_to_preferences_on_reload ();
    test_config ();
    applies_managed_defaults_to_a_new_thread_config ();
    explicit_model_skips_managed_model_and_reasoning_effort ();
    explicit_reasoning_effort_skips_managed_model_and_reasoning_effort ();
    explicit_launch_overrides_take_precedence ();
    selected_custom_provider_and_service_tier_preserve_the_profile_model ();
    managed_defaults_win_when_a_project_setting_shadows_the_selected_profile ();
    model_call ();
    start_server ();
    creation_attaches_to_original_task_and_survives_service_restart ();
    creation_attaches_to_original_task_and_survives_service_restart_scenario ();
    copy_targets_preserve_fenced_code_language_and_exact_content ();
    copy_targets_preserve_nested_quote_markdown_and_source_order ();
    copy_targets_exclude_blockquotes_without_prose ();
    lines_to_strings ();
    citations_render_as_plain_text ();
    indented_code_blocks_preserve_leading_whitespace ();
    append_markdown_preserves_full_text_line ();
    append_markdown_matches_tui_markdown_for_ordered_item ();
    append_markdown_keeps_ordered_list_line_unsplit_in_context ();
    append_markdown_agent_unwraps_markdown_fences_for_table_rendering ();
    append_markdown_agent_unwraps_markdown_fences_for_no_outer_table_rendering ();
    append_markdown_agent_unwraps_markdown_fences_for_two_column_no_outer_table ();
    append_markdown_agent_unwraps_markdown_fences_for_single_column_table ();
    append_markdown_agent_keeps_non_markdown_fences_as_code ();
    append_markdown_agent_unwraps_blockquoted_markdown_fence_table ();
    append_markdown_agent_keeps_non_blockquoted_markdown_fence_with_blockquote_table_example ();
    append_markdown_agent_keeps_markdown_fence_when_content_is_not_table ();
    unwrap_markdown_fences_repro_keeps_fence_without_header_delimiter_pair ();
    append_markdown_agent_keeps_markdown_fence_with_blank_line_between_header_and_delimiter () ]

(* ---- executable semantic pins ---- *)
(* Markdown fence unwrapping: a markdown/md fence whose
   content is a table (header + delimiter pair, outer
   pipes optional, single column included) unwraps; a
   non-markdown fence, a non-table body, a missing
   delimiter pair and a blank line before the delimiter
   all keep the fence verbatim. *)
let local_settings_managed_markdown_copy_pin =
  let module M = Codex_markdown_links_surface in
  let unwrap src =
    M.unwrap_markdown_fences src
      ~extract_code_content:(fun _ -> Some "code")
  in
  unwrap "```markdown\n| A | B |\n|---|---|\n| 1 | 2 |\n```\n"
  = "| A | B |\n|---|---|\n| 1 | 2 |\n"
  && unwrap "```md\nA | B\n--- | ---\nleft | right\n```\n"
     = "A | B\n--- | ---\nleft | right\n"
  && unwrap "```md\n| Only |\n|---|\n| value |\n```\n"
     = "| Only |\n|---|\n| value |\n"
  && (let src = "```rust\n| A | B |\n|---|---|\n| 1 | 2 |\n```\n" in
      unwrap src = src)
  && (let src = "```markdown\n**bold**\n```\n" in
      unwrap src = src)
  && (let src =
        "```markdown\n| A | B |\nnot a delimiter row\n\
         | --- | --- |\n# Heading\n```\n"
      in
      unwrap src = src)
  && (let src =
        "```markdown\n| A | B |\n\n|---|---|\n| 1 | 2 |\n```\n"
      in
      unwrap src = src)
  && (let src =
        "```markdown\n> | A | B |\n> |---|---|\n> | 1 | 2 |\n```\n"
      in
      unwrap src = src)
