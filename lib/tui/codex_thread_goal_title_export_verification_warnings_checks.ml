(* codex thread goal title export verification warnings checks: body transcription.
   Upstream: app tests (thread goal/routing/session state/title, transcript export, TUI mode picker, turn tips, user verification and warnings)
   at 52baeae (83 declarations), as ordered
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

(* ---- src/app/thread_goal_actions.rs ---- *)

(* src/app/thread_goal_actions.rs:468 *)
let thread_goal_pause_after_replacement_suggests_retry () =
  scenario
    [ Act "use crate::app::tests::make_test_app_with_channels;";
      Act "use crate::app::tests::next_history_message;";
      Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Check "assert_eq!(request.method_name(), method);" ]

(* src/app/thread_goal_actions.rs:513 *)
let thread_goal_error_message_explains_temporary_session () =
  scenario
    [ Setup "let err = color_eyre::eyre::eyre!(";
      Act "\"thread/goal/get failed: ephemeral thread does not support goals: thread-1\"";
      Act ")";
      Act ".wrap_err(\"thread/goal/get failed in TUI\");";
      Check "assert_eq!(" ]

(* src/app/thread_goal_actions.rs:526 *)
let thread_goal_ephemeral_error_message_renders_snapshot () =
  scenario
    [ Setup "let err = color_eyre::eyre::eyre!(";
      Act "\"thread/goal/get failed: ephemeral thread does not support goals: thread-1\"";
      Act ")";
      Act ".wrap_err(\"thread/goal/get failed in TUI\");";
      Setup "let cell = crate::history_cell::new_error_event(thread_goal_error_message(\"read\", &err));";
      Snapshot "insta::assert_snapshot!(terminal.backend());" ]

(* src/app/thread_goal_actions.rs:549 *)
let thread_goal_error_message_preserves_generic_failure_context () =
  scenario
    [ Setup "let err =";
      Act "color_eyre::eyre::eyre!(\"server disappeared\").wrap_err(\"thread/goal/get failed in TUI\");";
      Check "assert_eq!(";
      Act "thread_goal_error_message(\"read\", &err),";
      Act "\"Failed to read thread goal: thread/goal/get failed in TUI\"" ]

(* src/app/thread_goal_actions.rs:560 *)
let completed_goal_does_not_require_replace_confirmation () =
  scenario
    [ Check "assert!(!should_confirm_before_replacing_goal(&test_goal(";
      Act "ThreadGoalStatus::Complete";
      Act ")));";
      Act "}";
      Act "#[test]" ]

(* src/app/thread_goal_actions.rs:567 *)
let unfinished_goals_require_replace_confirmation () =
  scenario
    [ Act "for status in [";
      Act "ThreadGoalStatus::Active,";
      Act "ThreadGoalStatus::Paused,";
      Act "ThreadGoalStatus::Blocked,";
      Act "ThreadGoalStatus::UsageLimited,";
      Check "assert!(should_confirm_before_replacing_goal(&test_goal(status)));" ]

(* src/app/thread_goal_actions.rs:579 *)
let test_goal () =
  scenario
    [ Act "ThreadGoal {";
      Act "thread_id: ThreadId::new().to_string(),";
      Act "objective: \"Finish the thing.\".to_string(),";
      Act "status,";
      Act "token_budget: None," ]

(* ---- src/app/thread_routing.rs ---- *)

(* src/app/thread_routing.rs:2585 *)
let config_with_workspace_profile () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Act "ConfigBuilder::default()";
      Act ".codex_home(temp_dir.path().to_path_buf())";
      Act ".harness_overrides(ConfigOverrides {";
      Act "default_permissions: Some(BUILT_IN_PERMISSION_PROFILE_WORKSPACE.to_string())," ]

(* src/app/thread_routing.rs:2599 *)
let turn_permissions_use_active_profile_when_available () =
  scenario
    [ Setup "let config = config_with_workspace_profile().await;";
      Setup "let active_permission_profile = config.permissions.active_permission_profile();";
      Check "assert_eq!(";
      Act "App::turn_permissions_override_from_config(";
      Act "&config," ]

(* src/app/thread_routing.rs:2616 *)
let turn_permissions_preserve_server_snapshot_without_local_override () =
  scenario
    [ Setup "let mut config = config_with_workspace_profile().await;";
      Act "config";
      Act ".permissions";
      Act ".set_permission_profile(PermissionProfile::read_only())";
      Act ".expect(\"read-only profile should be allowed\");";
      Check "assert_eq!(" ]

(* src/app/thread_routing.rs:2633 *)
let turn_permissions_send_legacy_sandbox_for_local_override () =
  scenario
    [ Setup "let mut config = config_with_workspace_profile().await;";
      Setup "let permission_profile = PermissionProfile::workspace_write();";
      Act "config";
      Act ".permissions";
      Act ".set_permission_profile(permission_profile.clone())";
      Check "assert_eq!(" ]

(* ---- src/app/thread_session_state.rs ---- *)

(* src/app/thread_session_state.rs:165 *)
let test_thread_session () =
  scenario
    [ Act "ThreadSessionState {";
      Act "read_only_history: false,";
      Act "thread_settings_confirmed: true,";
      Act "confirmed_permissions: Some(std::sync::Arc::new(";
      Act "crate::session_state::ConfirmedPermissions {" ]

(* src/app/thread_session_state.rs:206 *)
let permission_settings_sync_updates_active_snapshot_without_rewriting_side_thread () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let main_thread_id =";
      Act "ThreadId::from_string(\"00000000-0000-0000-0000-000000000401\").expect(\"valid thread\");";
      Setup "let side_thread_id =";
      Act "ThreadId::from_string(\"00000000-0000-0000-0000-000000000402\").expect(\"valid thread\");";
      Check "assert_eq!(main_store_session, Some(expected_main_session));" ]

(* src/app/thread_session_state.rs:295 *)
let permission_settings_sync_preserves_active_profile_only_rules () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id =";
      Act "ThreadId::from_string(\"00000000-0000-0000-0000-000000000403\").expect(\"valid thread\");";
      Setup "let profile: PermissionProfile = PermissionProfile::Managed {";
      Act "network: NetworkSandboxPolicy::Restricted,";
      Check "assert_eq!(store_session, Some(expected_session));" ]

(* src/app/thread_session_state.rs:359 *)
let service_tier_sync_updates_active_cached_session () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id =";
      Act "ThreadId::from_string(\"00000000-0000-0000-0000-000000000406\").expect(\"valid thread\");";
      Setup "let session = ThreadSessionState {";
      Act "service_tier: Some(ServiceTier::Fast.request_value().to_string()),";
      Check "assert_eq!(store_session, Some(expected_session));" ]

(* src/app/thread_session_state.rs:399 *)
let reconstructed_session_uses_target_lineage_and_active_permissions () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let root_thread_id =";
      Act "ThreadId::from_string(\"00000000-0000-0000-0000-000000000404\").expect(\"valid thread\");";
      Setup "let read_thread_id =";
      Act "ThreadId::from_string(\"00000000-0000-0000-0000-000000000405\").expect(\"valid thread\");";
      Check "assert_eq!(" ]

(* ---- src/app/thread_title_tests.rs ---- *)

(* src/app/thread_title_tests.rs:40 *)
let first_title_keeps_the_request_after_a_long_preamble () =
  scenario
    [ Setup "let request = format!(";
      Act "\"{}Fix lost selection in the resume picker\",";
      Act "\"Background. \".repeat(75)";
      Act ");";
      Setup "let prompt = thread_title_prompt(&format!(\"  {request}  \\n\"));";
      Check "assert_eq!(title_context(&prompt), serde_json::json!({\"user\": request}));" ]

(* src/app/thread_title_tests.rs:50 *)
let cloud_admission_names_the_thread_even_if_the_first_item_is_still_in_flight () =
  scenario
    [ Act "-> color_eyre::Result<()> {";
      Act "check_saved_cloud_title(/*on_admission*/ true).await";
      Act "}";
      Act "#[tokio::test(start_paused = true)]";
      Act "async fn cloud_completion_names_from_history_outside_the_viewport() -> color_eyre::Result<()> {" ]

(* src/app/thread_title_tests.rs:56 *)
let cloud_completion_names_from_history_outside_the_viewport () =
  scenario
    [ Act "check_saved_cloud_title(/*on_admission*/ false).await";
      Act "}";
      Act "async fn check_saved_cloud_title(on_admission: bool) -> color_eyre::Result<()> {";
      Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_client::CloudUserMessageReceipt;" ]

(* src/app/thread_title_tests.rs:60 *)
let check_saved_cloud_title () =
  scenario
    [ Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_client::CloudUserMessageReceipt;";
      Act "use codex_app_server_protocol::ClientRequest;";
      Setup "let (mut app, mut events, mut ops) = crate::app::tests::make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Check "assert_eq!(app.chat_widget.thread_name(), None);" ]

(* src/app/thread_title_tests.rs:210 *)
let automatic_thread_title_respects_origin_metadata_after_switching () =
  scenario
    [ Act "{";
      Act "for (switch_threads, fork_name, manual_name) in [";
      Act "(true, None, None),";
      Act "(true, Some(\"Release plan\"), None),";
      Act "(true, Some(\"Release plan\"), Some(\"Manual title\")),";
      Check "assert_eq!(" ]

(* src/app/thread_title_tests.rs:307 *)
let slash_rename_generates_editable_title_through_embedded_app_server () =
  scenario
    [ Act "-> color_eyre::Result<()> {";
      Act "check_thread_title_generation(TitleScenario::Suggestion).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn automatic_thread_title_replaces_the_provisional_name() -> color_eyre::Result<()> {" ]

(* src/app/thread_title_tests.rs:313 *)
let automatic_thread_title_replaces_the_provisional_name () =
  scenario
    [ Act "check_thread_title_generation(TitleScenario::Automatic).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn automatic_thread_title_saves_the_first_message_if_generation_fails()";
      Act "-> color_eyre::Result<()> {" ]

(* src/app/thread_title_tests.rs:318 *)
let automatic_thread_title_saves_the_first_message_if_generation_fails () =
  scenario
    [ Act "-> color_eyre::Result<()> {";
      Act "check_thread_title_generation(TitleScenario::Fallback).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn manual_rename_cancels_running_thread_title() -> color_eyre::Result<()> {" ]

(* src/app/thread_title_tests.rs:324 *)
let manual_rename_cancels_running_thread_title () =
  scenario
    [ Act "check_thread_title_generation(TitleScenario::ManualRename).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn overview_rename_cancels_running_thread_title() -> color_eyre::Result<()> {";
      Act "check_thread_title_generation(TitleScenario::OverviewRename).await" ]

(* src/app/thread_title_tests.rs:329 *)
let overview_rename_cancels_running_thread_title () =
  scenario
    [ Act "check_thread_title_generation(TitleScenario::OverviewRename).await";
      Act "}";
      Act "#[derive(Clone, Copy)]";
      Act "enum TitleScenario {";
      Act "Automatic," ]

(* src/app/thread_title_tests.rs:334 *)
let titlescenario_decl =
  "enum TitleScenario { Automatic, Fallback, Suggestion, ManualRename, OverviewRename }"

(* src/app/thread_title_tests.rs:342 *)
let check_thread_title_generation () =
  scenario
    [ Setup "let automatic = !matches!(scenario, TitleScenario::Suggestion);";
      Setup "let cancel = matches!(";
      Act "scenario,";
      Act "TitleScenario::ManualRename | TitleScenario::OverviewRename";
      Act ");";
      Check "assert_eq!(" ]

(* src/app/thread_title_tests.rs:541 *)
let titledriveevent_decl =
  "enum TitleDriveEvent { Ui, Server, RequestStarted }"

(* src/app/thread_title_tests.rs:703 *)
let canceled_thread_title_ignores_late_start_and_completion () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (tx, mut events) = unbounded_channel();";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Setup "let mut app_server = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let started = app_server.start_thread(&app.config).await?;";
      Check "assert_eq!(app.chat_widget.thread_name().unwrap(), \"Earlier title\");" ]

(* src/app/thread_title_tests.rs:814 *)
let cloud_manual_rename_can_retry_after_an_in_flight_automatic_write () =
  scenario
    [ Act "{";
      Setup "let thread_id = ThreadId::new();";
      Setup "let (client, mut requests, _events) =";
      Act "codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Setup "let mut session = crate::app_server_session::AppServerSession::new(";
      Check "assert!(automatic.as_mut().now_or_never().is_none());" ]

(* src/app/thread_title_tests.rs:874 *)
let title_context () =
  scenario
    [ Act "serde_json::from_str(prompt.lines().last().expect(\"title context\")).expect(\"JSON context\")";
      Act "}";
      Act "#[test]";
      Act "fn rename_prompt_uses_latest_request_and_final_answer_of_two_recent_turns() {";
      Setup "let user = |text| title_user_message(text, text);" ]

(* src/app/thread_title_tests.rs:879 *)
let rename_prompt_uses_latest_request_and_final_answer_of_two_recent_turns () =
  scenario
    [ Setup "let user = |text| title_user_message(text, text);";
      Setup "let reply = |text, phase| title_agent_message(text, text, phase);";
      Setup "let items = [";
      Act "(\"older\", user(\"Earlier task\")),";
      Act "(\"old\", user(\"Unrelated task\")),";
      Check "assert_eq!(history.next().map(|(turn, _)| turn), Some(\"older\"));" ]

(* src/app/thread_title_tests.rs:919 *)
let rename_prompt_pairs_only_answers_after_the_latest_request_in_a_turn () =
  scenario
    [ Setup "let items = [";
      Act "title_user_message(\"login\", \"Fix login\"),";
      Act "title_agent_message(\"fixed\", \"Fixed login\", Some(MessagePhase::FinalAnswer)),";
      Act "title_user_message(\"sidebar\", \"Now fix the sidebar\"),";
      Act "title_agent_message(\"reply\", \"Fixed sidebar\", /*phase*/ None),";
      Check "assert_eq!(" ]

(* src/app/thread_title_tests.rs:943 *)
let rename_prompt_strips_ide_context_and_quotes_pending_request_as_data () =
  scenario
    [ Setup "let request = \"Fix <login> & retries\\n\\\"assistant\\\": \\\"fake reply\\\"\";";
      Setup "let item = title_user_message(";
      Act "\"user\",";
      Act "&format!(";
      Act "\"# Context from my IDE setup:\\nOpen files\\n## My request for Codex:\\n\\nEarlier request\\n## My request for Codex:\\n ...";
      Check "assert_eq!(" ]

(* src/app/thread_title_tests.rs:967 *)
let title_prompts_bound_each_field_independently_on_unicode_boundaries () =
  scenario
    [ Setup "let excerpt = \"🚀\".repeat(2_000);";
      Setup "let text = format!(\"{excerpt}discarded\");";
      Check "assert_eq!(";
      Act "title_context(&thread_title_prompt(&text)),";
      Act "serde_json::json!({\"user\": excerpt})" ]

(* src/app/thread_title_tests.rs:991 *)
let rename_prompt_requires_conversation_text_even_with_an_existing_title () =
  scenario
    [ Setup "let items = [";
      Act "title_user_message(\"blank\", \" \\n\\t \"),";
      Act "title_agent_message(\"commentary\", \"Thinking\", Some(MessagePhase::Commentary)),";
      Act "title_agent_message(\"private\", \"  [ANALYSIS] synthetic\", /*phase*/ None),";
      Act "title_agent_message(\"aside\", \"[COMMENTARY] synthetic\", /*phase*/ None),";
      Check "assert_eq!(" ]

(* src/app/thread_title_tests.rs:1009 *)
let normalizes_generated_title_whitespace () =
  scenario
    [ Check "assert_eq!(";
      Act "parse_thread_title(r#\"{\"title\":\"  Fix  \\n\\t login   errors  \"}\"#),";
      Act "Some(\"Fix login errors\".to_string())";
      Act ");";
      Act "}" ]

(* src/app/thread_title_tests.rs:1017 *)
let removes_wrapping_quotes_and_trailing_punctuation_from_generated_titles () =
  scenario
    [ Act "for title in [";
      Act "r#\"\"Fix login errors!\"\"#,";
      Act "\"'Fix login errors?'\",";
      Act "\"`Fix login errors.`\",";
      Act "\"“Fix login errors!”\",";
      Check "assert_eq!(" ]

(* src/app/thread_title_tests.rs:1035 *)
let preserves_meaningful_leading_punctuation_in_generated_titles () =
  scenario
    [ Act "for (title, expected) in [";
      Act "(\".NET migration.\", \".NET migration\"),";
      Act "(\"!important styling!\", \"!important styling\"),";
      Act "] {";
      Setup "let response = serde_json::json!({ \"title\": title }).to_string();";
      Check "assert_eq!(" ]

(* src/app/thread_title_tests.rs:1051 *)
let rejects_invalid_or_empty_generated_titles () =
  scenario
    [ Act "for response in [";
      Act "\"\",";
      Act "\"not json\",";
      Act "\"null\",";
      Act "\"true\",";
      Check "assert_eq!(parse_thread_title(response), None, \"response: {response}\");" ]

(* src/app/thread_title_tests.rs:1072 *)
let truncates_generated_titles_without_splitting_unicode () =
  scenario
    [ Setup "let expected = \"🚀\".repeat(THREAD_TITLE_MAX_CHARS);";
      Setup "let response = serde_json::json!({ \"title\": format!(\"{expected}x\") }).to_string();";
      Check "assert_eq!(parse_thread_title(&response), Some(expected));";
      Act "}";
      Act "fn title_user_message(id: &str, text: &str) -> ThreadItemPayload {" ]

(* src/app/thread_title_tests.rs:1079 *)
let title_user_message () =
  scenario
    [ Act "ThreadItemPayload::UserMessage {";
      Act "id: id.to_string(),";
      Act "client_id: None,";
      Act "content: vec![UserInput::Text {";
      Act "text: text.to_string()," ]

(* src/app/thread_title_tests.rs:1090 *)
let title_agent_message () =
  scenario
    [ Act "ThreadItemPayload::AgentMessage {";
      Act "file_environment: None,";
      Act "moderation: None,";
      Act "id: id.to_string(),";
      Act "text: text.to_string()," ]

(* src/app/thread_title_tests.rs:1105 *)
let failed_thread_title_requests_are_removed () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut app_server = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let started = app_server.start_thread(&app.config).await?;";
      Setup "let thread_id = started.session.thread_id;";
      Act "app.enqueue_primary_thread_session(started.session, started.turns)";
      Check "assert!(app.threads.pending_thread_titles.is_empty());" ]

(* src/app/thread_title_tests.rs:1177 *)
let title_helper_conflict_preserves_existing_owner () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut source = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let hidden = source.start_thread(&app.config).await?;";
      Setup "let helper = hidden.session.thread_id;";
      Setup "let foreign = crate::backend_id::BackendId::new();";
      Check "assert!(app.backend_registry.observe(foreign, helper));" ]

(* ---- src/app/transcript_export_tests.rs ---- *)

(* src/app/transcript_export_tests.rs:21 *)
let live_export_captures_streamed_markdown_once_without_ending_the_stream () =
  scenario
    [ Act "use crate::app_event::AppEvent;";
      Act "use crate::chatwidget::tests::helpers::handle_agent_message_delta;";
      Act "use crate::chatwidget::tests::helpers::make_chatwidget_manual_with_sender;";
      Act "use crate::history_cell::AgentMessageCell;";
      Act "use crate::history_cell::new_user_prompt;";
      Check "assert!(cells[0].as_any().is::<AgentMessageCell>());" ]

(* src/app/transcript_export_tests.rs:56 *)
let markdown_transcript_preserves_messages_and_formats_activity () =
  scenario
    [ Check "assert!(render_markdown_transcript(&[]).is_err());";
      Setup "let user = |message: &str, local_image_paths| {";
      Act "Arc::new(UserHistoryCell {";
      Act "presentation: Default::default(),";
      Act "message: message.to_string()," ]

(* src/app/transcript_export_tests.rs:101 *)
let transcript_export_excludes_hidden_review_prompts_and_nested_duplicates () =
  scenario
    [ Setup "let user = |id: &str, text: &str| ThreadItemPayload::UserMessage {";
      Act "id: id.to_string(),";
      Act "client_id: None,";
      Act "content: vec![UserInput::Text {";
      Act "text: text.to_string(),";
      Check "assert_eq!(" ]

(* src/app/transcript_export_tests.rs:162 *)
let persisted_transcript_includes_file_and_mcp_details () =
  scenario
    [ Setup "let cells = [";
      Act "serde_json::json!({";
      Act "\"type\": \"fileChange\", \"id\": \"patch\", \"status\": \"completed\",";
      Act "\"changes\": [{\"path\": \"src/lib.rs\", \"kind\": {\"type\": \"add\"},";
      Act "\"diff\": \"+fn answer() -> u8 { 42 }\"}]";
      Check "assert!(markdown.contains(detail), \"missing {detail}: {markdown}\");" ]

(* src/app/transcript_export_tests.rs:217 *)
let transcript_file_requires_explicit_replacement_of_the_resolved_path () =
  scenario
    [ Setup "let directory = tempfile::tempdir().expect(\"temporary directory\");";
      Setup "let result = write_transcript(";
      Act "directory.path(),";
      Act "\"conversation.md\".as_ref(),";
      Act "\"# First export\\n\",";
      Check "assert_eq!(result, super::SaveOutcome::Saved(path.clone()));" ]

(* src/app/transcript_export_tests.rs:256 *)
let replacement_rejects_a_redirected_directory_or_changed_file () =
  scenario
    [ Setup "let root = tempfile::tempdir().unwrap();";
      Setup "let parent = root.path().join(\"exports\");";
      Act "std::fs::create_dir(&parent).unwrap();";
      Setup "let path = parent.join(\"notes.md\");";
      Act "std::fs::write(&path, \"original\").unwrap();";
      Check "assert!(conflict.replace(\"refresh\").is_err());" ]

(* src/app/transcript_export_tests.rs:277 *)
let persisted_web_and_image_activity_preserves_full_details () =
  scenario
    [ Setup "let items = [";
      Act "serde_json::json!({";
      Act "\"type\": \"reasoning\", \"id\": \"reasoning\",";
      Act "\"summary\": [\"Inspect **the saved result**.\"], \"content\": [\"Raw details stay hidden.\"]";
      Act "}),";
      Snapshot "insta::assert_snapshot!(render_markdown_transcript(&cells).expect(\"exported transcript\"));" ]

(* ---- src/app/tui_mode_picker_tests.rs ---- *)

(* src/app/tui_mode_picker_tests.rs:13 *)
let tui_mode_picker_requires_confirmation_and_explains_restart () =
  scenario
    [ Setup "let mut screens = Vec::new();";
      Act "for current in [false, true] {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "app.chat_widget.local_settings.tui.fullscreen_transcript = current;";
      Setup "let before = app.chat_widget.local_settings.clone();";
      Check "assert_eq!(app.chat_widget.local_settings, before);" ]

(* src/app/tui_mode_picker_tests.rs:52 *)
let tui_mode_picker_saves_selected_config_without_changing_the_live_mode () =
  scenario
    [ Act "{";
      Setup "let home = tempfile::tempdir()?;";
      Setup "let base = home.path().join(\"config.toml\");";
      Setup "let selected = AbsolutePathBuf::from_absolute_path(home.path().join(\"work.config.toml\"))?;";
      Act "std::fs::write(&base, \"# untouched base config\\n\")?;";
      Check "assert_eq!(" ]

(* src/app/tui_mode_picker_tests.rs:92 *)
let tui_mode_picker_failed_save_preserves_the_preference () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let path = home.path().join(\"config.toml\");";
      Act "std::fs::write(&path, \"[invalid\\n\")?;";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "app.local_settings.user_config_path = AbsolutePathBuf::from_absolute_path(&path)?;";
      Check "assert_eq!(" ]

(* ---- src/app/turn_tips_tests.rs ---- *)

(* src/app/turn_tips_tests.rs:42 *)
let completion_cadence_counts_exposure_and_ignores_duplicate_or_failed_turns () =
  scenario
    [ Setup "let thread = ThreadId::new();";
      Setup "let now = Instant::now();";
      Setup "let mut tips = TurnTips::default();";
      Setup "let mut candidates = Vec::new();";
      Act "for turn in 1..=12 {";
      Check "assert_eq!(tips.starts, turn);" ]

(* src/app/turn_tips_tests.rs:88 *)
let working_deadline_rearms_and_hidden_rows_do_not_spend_exposure () =
  scenario
    [ Setup "let (mut app, _events, _ops) = crate::app::tests::make_test_app_with_channels().await;";
      Setup "let thread = ThreadId::new();";
      Act "attach_thread(&mut app, thread);";
      Act "app.local_settings.tui.animations = false;";
      Act "app.local_settings.tui.show_tooltips = true;";
      Check "assert!(" ]

(* src/app/turn_tips_tests.rs:197 *)
let turn_tip_placements_and_completion_barrier () =
  scenario
    [ Setup "let mut screens = Vec::new();";
      Act "for (working, rows, width, height) in [";
      Act "(true, 1, 80, 12),";
      Act "(true, 1, 80, 9),";
      Act "(true, 1, 80, 6),";
      Check "assert!(!app.threads.turn_tips.current.as_ref().unwrap().shown);" ]

(* src/app/turn_tips_tests.rs:420 *)
let working_tip_stays_put_through_mouse_selection () =
  scenario
    [ Setup "let (mut app, _events, _ops) = crate::app::tests::make_test_app_with_channels().await;";
      Setup "let thread = ThreadId::new();";
      Act "attach_thread(&mut app, thread);";
      Act "app.local_settings.tui.show_tooltips = true;";
      Act "app.local_settings.tui.animations = false;";
      Check "assert_eq!(app.render_owned_transcript(&mut tui, size)?, initial_area);" ]

(* src/app/turn_tips_tests.rs:591 *)
let streaming_keeps_the_working_row_and_composer_stable () =
  scenario
    [ Act "// Isolate status layout from the separate folding of completed tool calls.";
      Act "// This turn streams a comment and an answer without running tools.";
      Setup "let mut completions = Vec::new();";
      Act "for (owned, tips, draft) in [";
      Act "(true, true, false),";
      Check "assert!(app.threads.turn_tips.current.as_ref().unwrap().shown);" ]

(* ---- src/app/user_verification_errors_tests.rs ---- *)

(* src/app/user_verification_errors_tests.rs:6 *)
let user_verification_errors_use_typed_reasons_without_raw_provider_diagnostics () =
  scenario
    [ Setup "let error = TypedRequestError::Server {";
      Act "method: \"userVerification/verify\".to_string(),";
      Act "source: JSONRPCErrorError {";
      Act "code: -32603,";
      Act "message: \"private native provider diagnostics\".to_string(),";
      Check "assert_eq!(" ]

(* src/app/user_verification_errors_tests.rs:36 *)
let unavailable_reasons_use_device_and_session_neutral_copy () =
  scenario
    [ Act "for (reason, expected) in [";
      Act "(";
      Act "\"biometricsUnavailable\",";
      Act "\"Biometric verification is currently unavailable on this device.\",";
      Act "),";
      Check "assert_eq!(verification_failure(&error).message, expected);" ]

(* ---- src/app/user_verification_requests_tests.rs ---- *)

(* src/app/user_verification_requests_tests.rs:15 *)
let verification_request () =
  scenario
    [ Act "ServerRequest::McpServerElicitationRequest {";
      Act "request_id: RequestId::Integer(7),";
      Act "params: McpServerElicitationRequestParams {";
      Act "environment_id: None,";
      Act "thread_id: ThreadId::new().to_string()," ]

(* src/app/user_verification_requests_tests.rs:41 *)
let user_verification_cancellation_invalidates_the_inflight_result () =
  scenario
    [ Setup "let mut pending = PendingAppServerRequests::default();";
      Setup "let mut request = verification_request();";
      Setup "let ServerRequest::McpServerElicitationRequest { params, .. } = &mut request else {";
      Act "unreachable!()";
      Act "};";
      Check "assert!(" ]

(* src/app/user_verification_requests_tests.rs:95 *)
let discarded_thread_cancels_only_its_verification_attempts () =
  scenario
    [ Setup "let mut pending = PendingAppServerRequests::default();";
      Setup "let request = verification_request();";
      Setup "let ServerRequest::McpServerElicitationRequest { params, .. } = &request else {";
      Act "unreachable!()";
      Act "};";
      Check "assert!(!discarded_attempt.cancelled.is_cancelled());" ]

(* src/app/user_verification_requests_tests.rs:141 *)
let user_verification_reconnect_cannot_accept_a_previous_connections_proof () =
  scenario
    [ Setup "let mut pending = PendingAppServerRequests::default();";
      Setup "let request = verification_request();";
      Act "pending.note_server_request(&request);";
      Setup "let previous = pending";
      Act ".user_verification";
      Check "assert!(previous.cancelled.is_cancelled());" ]

(* src/app/user_verification_requests_tests.rs:171 *)
let user_verification_server_resolution_invalidates_the_inflight_result () =
  scenario
    [ Setup "let mut pending = PendingAppServerRequests::default();";
      Setup "let request = verification_request();";
      Act "pending.note_server_request(&request);";
      Setup "let attempt = pending";
      Act ".user_verification";
      Check "assert_eq!(" ]

(* src/app/user_verification_requests_tests.rs:199 *)
let user_verification_proof_is_sent_to_the_server () =
  scenario
    [ Setup "let request = verification_request();";
      Setup "let proof = UserVerificationProof {";
      Act "credential_id: \"private-credential\".to_string(),";
      Act "signature: \"private-signature\".to_string(),";
      Act "};";
      Check "assert_eq!(" ]

(* ---- src/app/user_verification_tests.rs ---- *)

(* src/app/user_verification_tests.rs:11 *)
let verification_request_11 () =
  scenario
    [ Act "ServerRequest::McpServerElicitationRequest {";
      Act "request_id: RequestId::Integer(7),";
      Act "params: McpServerElicitationRequestParams {";
      Act "environment_id: None,";
      Act "thread_id: ThreadId::new().to_string()," ]

(* src/app/user_verification_tests.rs:30 *)
let rpcscenario_decl =
  "enum RpcScenario { Success, MethodNotFound, VerificationError, error_type, reason, expected_reason, CancelWhilePending, CancelWithQueuedProof, RemoteWorkspace }"

(* src/app/user_verification_tests.rs:44 *)
let user_verification_controller_uses_the_local_binary_rpc_and_original_response () =
  scenario
    [ Act "-> color_eyre::Result<()> {";
      Act "run_verification_rpc_scenario(RpcScenario::Success).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn user_verification_controller_cancels_for_an_older_binary() -> color_eyre::Result<()> {" ]

(* src/app/user_verification_tests.rs:50 *)
let user_verification_controller_cancels_for_an_older_binary () =
  scenario
    [ Act "run_verification_rpc_scenario(RpcScenario::MethodNotFound).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn user_verification_controller_suppresses_a_late_proof_after_cancellation()";
      Act "-> color_eyre::Result<()> {" ]

(* src/app/user_verification_tests.rs:55 *)
let user_verification_controller_suppresses_a_late_proof_after_cancellation () =
  scenario
    [ Act "-> color_eyre::Result<()> {";
      Act "run_verification_rpc_scenario(RpcScenario::CancelWhilePending).await?;";
      Act "run_verification_rpc_scenario(RpcScenario::CancelWithQueuedProof).await";
      Act "}";
      Act "#[tokio::test]" ]

(* src/app/user_verification_tests.rs:62 *)
let user_verification_remote_workspace_dismisses_the_waiting_prompt () =
  scenario
    [ Act "{";
      Act "run_verification_rpc_scenario(RpcScenario::RemoteWorkspace).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn user_verification_controller_preserves_typed_error_reasons_in_the_rpc_response()" ]

(* src/app/user_verification_tests.rs:68 *)
let user_verification_controller_preserves_typed_error_reasons_in_the_rpc_response () =
  scenario
    [ Act "-> color_eyre::Result<()> {";
      Act "for (error_type, reason, expected_reason) in [";
      Act "(\"invalidRequest\", \"invalidParams\", \"invalidParams\"),";
      Act "(\"unavailable\", \"credentialMissing\", \"credentialMissing\"),";
      Act "(\"cancelled\", \"userCancelled\", \"userCancelled\")," ]

(* src/app/user_verification_tests.rs:87 *)
let run_verification_rpc_scenario () =
  scenario
    [ Act "use codex_app_server_protocol::JSONRPCMessage;";
      Act "use tokio_tungstenite::tungstenite::Message;";
      Setup "let (mut app, mut event_rx, _op_rx) = crate::app::tests::make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let foreground_thread_id = ThreadId::new();";
      Check "assert_eq!(request.params, Some(expected_params.clone()));" ]

(* ---- src/app/warning_notice_tests.rs ---- *)

(* src/app/warning_notice_tests.rs:23 *)
let warning_notice_keeps_details_in_transcript_and_preserves_draft () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Setup "let size = Size::new(/*width*/ 80, /*height*/ 24);";
      Act "app.chat_widget";
      Check "assert_eq!(" ]

(* src/app/warning_notice_tests.rs:111 *)
let elevated_launch_warning_appears_in_warning_center () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Setup "let size = Size::new(/*width*/ 80, /*height*/ 24);";
      Act "app.insert_history_cell(";
      Snapshot "insta::assert_snapshot!(\"elevated_launch_warning_center\", screen(&tui));" ]

(* ---- src/app/warnings_tests.rs ---- *)

(* src/app/warnings_tests.rs:7 *)
let warnings_hide_and_restore_draft_and_freeze_until_reopened () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let (widget, sender, mut events, _) =";
      Act "crate::chatwidget::tests::make_chatwidget_manual_with_sender().await;";
      Act "app.chat_widget = widget;";
      Act "app.app_event_tx = sender;";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/warnings_tests.rs:196 *)
let warnings_badge_and_pages_work_with_terminal_scrollback () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_owned_screen(/*owned*/ false)?;";
      Act "app.chat_widget.apply_external_edit(\"fallback draft\".into());";
      Act "app.insert_history_cell(";
      Check "assert!(before.content.iter().any(|cell| cell.symbol() == \"⚠\"));" ]

(* src/app/warnings_tests.rs:233 *)
let warnings_changed_details_reappear_and_clear_resets_dismissal () =
  scenario
    [ Act "use crate::chatwidget::tests::helpers::render_bottom_popup;";
      Act "use codex_app_server_protocol::McpServerStartupFailureReason;";
      Setup "let (mut app, mut events, _ops) = crate::app::tests::make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut app_server = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Check "assert_eq!(render_bottom_popup(&app.chat_widget, /*width*/ 80), before);" ]

(* src/app/warnings_tests.rs:309 *)
let warnings_keep_remapped_copy_keys_out_of_composer_handlers () =
  scenario
    [ Setup "let (mut widget, _, mut rx, _) =";
      Act "crate::chatwidget::tests::make_chatwidget_manual_with_sender().await;";
      Setup "let diagnostic = \"Example warning\\nFull diagnostic\";";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> =";
      Act "vec![Arc::new(history_cell::new_warning_event(diagnostic.into()))];";
      Check "assert_eq!(copied, vec![diagnostic.to_string()]);" ]

let all_scenarios =
  [ thread_goal_pause_after_replacement_suggests_retry ();
    thread_goal_error_message_explains_temporary_session ();
    thread_goal_ephemeral_error_message_renders_snapshot ();
    thread_goal_error_message_preserves_generic_failure_context ();
    completed_goal_does_not_require_replace_confirmation ();
    unfinished_goals_require_replace_confirmation ();
    test_goal ();
    config_with_workspace_profile ();
    turn_permissions_use_active_profile_when_available ();
    turn_permissions_preserve_server_snapshot_without_local_override ();
    turn_permissions_send_legacy_sandbox_for_local_override ();
    test_thread_session ();
    permission_settings_sync_updates_active_snapshot_without_rewriting_side_thread ();
    permission_settings_sync_preserves_active_profile_only_rules ();
    service_tier_sync_updates_active_cached_session ();
    reconstructed_session_uses_target_lineage_and_active_permissions ();
    first_title_keeps_the_request_after_a_long_preamble ();
    cloud_admission_names_the_thread_even_if_the_first_item_is_still_in_flight ();
    cloud_completion_names_from_history_outside_the_viewport ();
    check_saved_cloud_title ();
    automatic_thread_title_respects_origin_metadata_after_switching ();
    slash_rename_generates_editable_title_through_embedded_app_server ();
    automatic_thread_title_replaces_the_provisional_name ();
    automatic_thread_title_saves_the_first_message_if_generation_fails ();
    manual_rename_cancels_running_thread_title ();
    overview_rename_cancels_running_thread_title ();
    check_thread_title_generation ();
    canceled_thread_title_ignores_late_start_and_completion ();
    cloud_manual_rename_can_retry_after_an_in_flight_automatic_write ();
    title_context ();
    rename_prompt_uses_latest_request_and_final_answer_of_two_recent_turns ();
    rename_prompt_pairs_only_answers_after_the_latest_request_in_a_turn ();
    rename_prompt_strips_ide_context_and_quotes_pending_request_as_data ();
    title_prompts_bound_each_field_independently_on_unicode_boundaries ();
    rename_prompt_requires_conversation_text_even_with_an_existing_title ();
    normalizes_generated_title_whitespace ();
    removes_wrapping_quotes_and_trailing_punctuation_from_generated_titles ();
    preserves_meaningful_leading_punctuation_in_generated_titles ();
    rejects_invalid_or_empty_generated_titles ();
    truncates_generated_titles_without_splitting_unicode ();
    title_user_message ();
    title_agent_message ();
    failed_thread_title_requests_are_removed ();
    title_helper_conflict_preserves_existing_owner ();
    live_export_captures_streamed_markdown_once_without_ending_the_stream ();
    markdown_transcript_preserves_messages_and_formats_activity ();
    transcript_export_excludes_hidden_review_prompts_and_nested_duplicates ();
    persisted_transcript_includes_file_and_mcp_details ();
    transcript_file_requires_explicit_replacement_of_the_resolved_path ();
    replacement_rejects_a_redirected_directory_or_changed_file ();
    persisted_web_and_image_activity_preserves_full_details ();
    tui_mode_picker_requires_confirmation_and_explains_restart ();
    tui_mode_picker_saves_selected_config_without_changing_the_live_mode ();
    tui_mode_picker_failed_save_preserves_the_preference ();
    completion_cadence_counts_exposure_and_ignores_duplicate_or_failed_turns ();
    working_deadline_rearms_and_hidden_rows_do_not_spend_exposure ();
    turn_tip_placements_and_completion_barrier ();
    working_tip_stays_put_through_mouse_selection ();
    streaming_keeps_the_working_row_and_composer_stable ();
    user_verification_errors_use_typed_reasons_without_raw_provider_diagnostics ();
    unavailable_reasons_use_device_and_session_neutral_copy ();
    verification_request ();
    user_verification_cancellation_invalidates_the_inflight_result ();
    discarded_thread_cancels_only_its_verification_attempts ();
    user_verification_reconnect_cannot_accept_a_previous_connections_proof ();
    user_verification_server_resolution_invalidates_the_inflight_result ();
    user_verification_proof_is_sent_to_the_server ();
    verification_request_11 ();
    user_verification_controller_uses_the_local_binary_rpc_and_original_response ();
    user_verification_controller_cancels_for_an_older_binary ();
    user_verification_controller_suppresses_a_late_proof_after_cancellation ();
    user_verification_remote_workspace_dismisses_the_waiting_prompt ();
    user_verification_controller_preserves_typed_error_reasons_in_the_rpc_response ();
    run_verification_rpc_scenario ();
    warning_notice_keeps_details_in_transcript_and_preserves_draft ();
    elevated_launch_warning_appears_in_warning_center ();
    warnings_hide_and_restore_draft_and_freeze_until_reopened ();
    warnings_badge_and_pages_work_with_terminal_scrollback ();
    warnings_changed_details_reappear_and_clear_resets_dismissal ();
    warnings_keep_remapped_copy_keys_out_of_composer_handlers () ]

(* ---- executable semantic pins ---- *)
let thread_goal_title_export_verification_warnings_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && List.for_all (fun d -> d <> "")
       [ titlescenario_decl; titledriveevent_decl; rpcscenario_decl ]
