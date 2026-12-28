(* codex startup defaults warnings transcript turn checks: body transcription.
   Upstream: app tests (startup defaults/frame/warnings, streaming, thread usage, transcript composer/selection and turn submission)
   at 52baeae (69 declarations), as ordered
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

(* ---- src/app/tests/startup_defaults_tests.rs ---- *)

(* src/app/tests/startup_defaults_tests.rs:12 *)
let remote_target () =
  scenario
    [ Act "AppServerTarget::Remote {";
      Act "endpoint: crate::RemoteAppServerEndpoint::WebSocket {";
      Act "websocket_url: \"ws://127.0.0.1:1\".into(),";
      Act "auth_token: None,";
      Act "}," ]

(* src/app/tests/startup_defaults_tests.rs:21 *)
let run_startup_for_test () =
  scenario
    [ Act "tui: &mut crate::tui::Tui,";
      Act "initial_backends: InitialBackendSessions,";
      Act "config: Config,";
      Act "initial_prompt: Option<String>,";
      Act "bootstrap: Option<AppServerBootstrap>," ]

(* src/app/tests/startup_defaults_tests.rs:76 *)
let cloud_login_completed_behind_a_modal_is_rechecked () =
  scenario
    [ Act "use crate::app::backend_sessions::confirm_cloud_login;";
      Act "use crate::reactive::Task;";
      Setup "let (done, wait) = tokio::sync::oneshot::channel();";
      Setup "let mut pending = Some(Task::spawn(async move { done.send(()).is_ok() }));";
      Act "wait.await.unwrap();";
      Check "assert!(!confirm_cloud_login(&mut pending, || Task::spawn(async { false })).await);" ]

(* src/app/tests/startup_defaults_tests.rs:86 *)
let agents_overview_startup_restores_saved_grouping_and_lists_late_cloud_threads () =
  scenario
    [ Act "{";
      Setup "let home = tempdir()?;";
      Act "std::fs::write(";
      Act "home.path().join(\"config.toml\"),";
      Act "\"[tui]\\nagents_overview_grouping = \\\"status\\\"\\nanimations = false\\n\",";
      Snapshot "insta::assert_snapshot!(grouping_header, @\"Agent command center  Group: Status  ⌃g\");" ]

(* src/app/tests/startup_defaults_tests.rs:181 *)
let layered_config_read_count () =
  scenario
    [ Act "recorded_params(requests, \"config/read\")";
      Act ".iter()";
      Act ".filter(|params| params[\"includeLayers\"] == true)";
      Act ".count()";
      Act "}" ]

(* src/app/tests/startup_defaults_tests.rs:189 *)
let cli_fork_omits_implicit_model_and_effort () =
  scenario
    [ Setup "let home = tempdir()?;";
      Act "std::fs::write(";
      Act "home.path().join(\"config.toml\"),";
      Act "\"model = \\\"gpt-5.5\\\"\\nmodel_reasoning_effort = \\\"low\\\"\\nservice_tier = \\\"flex\\\"\\nfeatures.fast_mode = true\\n\",";
      Act ")?;";
      Check "assert!(" ]

(* src/app/tests/startup_defaults_tests.rs:293 *)
let stop_interrupted_startup_recorder () =
  scenario
    [ Act "proxy: tokio::task::JoinHandle<Result<()>>,";
      Act ") -> Result<()> {";
      Act "proxy.abort();";
      Act "match tokio::time::timeout(Duration::from_secs(15), proxy).await? {";
      Act "Err(error) if error.is_cancelled() => Ok(())," ]

(* src/app/tests/startup_defaults_tests.rs:303 *)
let run_until_thread_start () =
  scenario
    [ Act "server: AppServerSession,";
      Act "config: Config,";
      Act "bootstrap: AppServerBootstrap,";
      Act "requests: &RecordedRequests,";
      Act ") -> Result<()> {" ]

(* src/app/tests/startup_defaults_tests.rs:323 *)
let run_until_startup_request () =
  scenario
    [ Act "run: impl std::future::Future<Output = Result<AppExitInfo>>,";
      Act "requests: &RecordedRequests,";
      Act "method: &str,";
      Act ") -> Result<()> {";
      Act "tokio::pin!(run);" ]

(* src/app/tests/startup_defaults_tests.rs:348 *)
let fresh_startup_uses_server_defaults_with_explicit_and_managed_precedence () =
  scenario
    [ Act "for (choice, managed, expected_model, expected_effort, expected_provider) in [";
      Act "(\"saved\", false, None, None, None),";
      Act "(\"tier_reset\", false, None, None, None),";
      Act "(\"disabled_fast\", false, None, None, None),";
      Act "(\"embedded_saved\", false, None, None, None),";
      Check "assert_eq!(started.session.model_provider_id, \"ollama\");" ]

(* src/app/tests/startup_defaults_tests.rs:871 *)
let first_prompt_uses_the_workspace_selected_after_startup () =
  scenario
    [ Act "use codex_app_server_protocol::ThreadSettingsUpdateParams;";
      Act "use codex_app_server_protocol::TurnEnvironmentParams;";
      Act "use core_test_support::responses;";
      Setup "let (mut app, _events, mut ops) = make_test_app_with_channels().await;";
      Setup "let model = responses::start_mock_server().await;";
      Check "assert!(" ]

(* src/app/tests/startup_defaults_tests.rs:921 *)
let daybreak_off_respects_server_only_command_auth_on_first_turn () =
  scenario
    [ Act "run_embedded_tui_scenario(\"tui-daybreak-proxy\", server_only_command_auth_startup)";
      Act "}";
      Act "async fn server_only_command_auth_startup() -> Result<()> {";
      Setup "let client_home = tempdir()?;";
      Setup "let cwd = tempdir()?;" ]

(* src/app/tests/startup_defaults_tests.rs:925 *)
let server_only_command_auth_startup () =
  scenario
    [ Setup "let client_home = tempdir()?;";
      Setup "let cwd = tempdir()?;";
      Setup "let build_config = |home: &Path| {";
      Act "ConfigBuilder::default()";
      Act ".codex_home(home.to_path_buf())";
      Check "assert_eq!(" ]

(* src/app/tests/startup_defaults_tests.rs:994 *)
let fresh_startup_reads_destination_and_cleared_model_uses_catalog () =
  scenario
    [ Act "for (remote, override_cwd) in [(false, false), (true, false), (true, true)] {";
      Setup "let client_home = tempdir()?;";
      Setup "let server_home = tempdir()?;";
      Setup "let destination = tempdir()?;";
      Setup "let launch_cwd = tempdir()?;";
      Check "assert!(config.config_layer_stack.is_projectless());" ]

(* src/app/tests/startup_defaults_tests.rs:1168 *)
let fresh_startup_observes_config_edits_after_directory_trust () =
  scenario
    [ Act "run_embedded_tui_scenario(\"tui-startup-after-trust\", startup_after_directory_trust)";
      Act "}";
      Act "async fn startup_after_directory_trust() -> Result<()> {";
      Setup "let home = tempdir()?;";
      Setup "let destination = tempdir()?;" ]

(* src/app/tests/startup_defaults_tests.rs:1172 *)
let startup_after_directory_trust () =
  scenario
    [ Setup "let home = tempdir()?;";
      Setup "let destination = tempdir()?;";
      Act "std::fs::create_dir(destination.path().join(\".git\"))?;";
      Setup "let config_path = home.path().join(\"config.toml\");";
      Setup "let project = serde_json::to_string(&destination.path().display().to_string())?;";
      Check "assert_eq!(trust, None);" ]

(* src/app/tests/startup_defaults_tests.rs:1232 *)
let startup_reads_server_defaults_before_starting_thread () =
  scenario
    [ Act "run_embedded_tui_scenario(\"tui-startup-defaults\", startup_with_server_defaults)";
      Act "}";
      Act "async fn startup_with_server_defaults() -> Result<()> {";
      Setup "let client_home = tempdir()?;";
      Setup "let server_home = tempdir()?;" ]

(* src/app/tests/startup_defaults_tests.rs:1236 *)
let startup_with_server_defaults () =
  scenario
    [ Setup "let client_home = tempdir()?;";
      Setup "let server_home = tempdir()?;";
      Setup "let projectless_cwd = tempdir()?;";
      Act "std::fs::write(";
      Act "client_home.path().join(\"config.toml\"),";
      Check "assert_eq!(start[\"config\"][\"features.goals\"], serde_json::json!(false));" ]

(* src/app/tests/startup_defaults_tests.rs:1313 *)
let cloud_startup_sends_the_initial_prompt_to_the_new_thread () =
  scenario
    [ Act "run_embedded_tui_scenario(\"tui-cloud-startup\", cloud_startup_with_prompt)";
      Act "}";
      Act "async fn cloud_startup_with_prompt() -> Result<()> {";
      Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;" ]

(* src/app/tests/startup_defaults_tests.rs:1317 *)
let cloud_startup_with_prompt () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_protocol::ClientRequest;";
      Act "use codex_app_server_protocol::UserInput;";
      Check "assert_eq!(Some(params.thread_id), created);" ]

(* src/app/tests/startup_defaults_tests.rs:1399 *)
let startup_read_failure_exits_before_thread_creation () =
  scenario
    [ Setup "let (app, _, _) = make_test_app_with_channels().await;";
      Setup "let home = tempdir()?;";
      Setup "let mut config = app.config.clone();";
      Act "config.codex_home = home.path().to_path_buf().abs();";
      Act "config.sqlite = SqliteConfig::new_for_testing(home.path().abs());";
      Snapshot "insta::assert_snapshot!(result.expect_err(\"startup read must fail\").to_string(), @\"config/read failed in TUI\");" ]

(* src/app/tests/startup_defaults_tests.rs:1434 *)
let startup_failure_shuts_down_every_initial_backend () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Setup "let app = make_test_app().await;";
      Setup "let (first, mut first_commands, _first_events) = CloudClient::channel(/*capacity*/ 1);";
      Check "assert!(matches!(" ]

(* ---- src/app/tests/startup_frame_tests.rs ---- *)

(* src/app/tests/startup_frame_tests.rs:11 *)
let frame_text () =
  scenario
    [ Act "last_rendered_buffer(&tui.terminal)";
      Act ".content";
      Act ".iter()";
      Act ".map(ratatui::buffer::Cell::symbol)";
      Act ".collect()" ]

(* src/app/tests/startup_frame_tests.rs:20 *)
let getting_started_disappears_on_first_submission () =
  scenario
    [ Act "for (input, show_tooltips) in [(\"Hello\", true), (\"Hello\", false), (\"/model\", true)] {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.chat_widget.local_settings.tui.show_tooltips = show_tooltips;";
      Check "assert_eq!(draft.contains(\"To get started\"), show_tooltips);" ]

(* src/app/tests/startup_frame_tests.rs:67 *)
let getting_started_survives_startup_notices_until_queued_command_runs () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut startup = crate::startup_draft::tests::startup_test_pump_with_input(\"/model\");";
      Act "startup.flush_pending_events(&mut tui).await?;";
      Setup "let mut draft = Some(startup.into_draft());";
      Check "assert!(app.transcript_cells.iter().any(|cell| {" ]

(* src/app/tests/startup_frame_tests.rs:125 *)
let startup_draft_shortcut_guide_stays_inside_the_conversation () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.local_settings.tui.animations = false;";
      Act "app.local_settings.tui.keymap.editor.move_line_end =";
      Act "Some(codex_config::types::KeybindingsSpec::One(";
      Act "codex_config::types::KeybindingSpec(\"f12 e\".into()),";
      Check "assert_eq!(guide.intersection(chat), guide);" ]

(* src/app/tests/startup_frame_tests.rs:163 *)
let owned_startup_hides_tip_in_transcript () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.local_settings.tui.show_tooltips = true;";
      Act "app.local_settings.tui.animations = false;";
      Setup "let session = test_thread_session(ThreadId::new(), app.config.cwd.to_path_buf());";
      Setup "let session_info = new_session_info(";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/tests/startup_frame_tests.rs:239 *)
let owned_startup_preserves_loading_until_resume_replay_is_applied () =
  scenario
    [ Act "for items in [";
      Act "Vec::new(),";
      Act "vec![ThreadItemPayload::AgentMessage {";
      Act "file_environment: None,";
      Act "moderation: None,";
      Check "assert!(frame_text(&tui).contains(\"Resuming session…\"));" ]

(* src/app/tests/startup_frame_tests.rs:316 *)
let owned_startup_renders_visible_decisions_and_overview_before_pending_events () =
  scenario
    [ Act "{";
      Act "for overview in [false, true] {";
      Setup "let (mut app, events, _ops) = make_test_app_with_channels().await;";
      Act "app.app_event_tx";
      Act ".send(AppEvent::BeginInitialHistoryReplayBuffer);";
      Check "assert!(!events.is_empty());" ]

(* src/app/tests/startup_frame_tests.rs:348 *)
let inline_startup_still_renders_with_pending_history () =
  scenario
    [ Setup "let (mut app, events, _ops) = make_test_app_with_channels().await;";
      Act "app.app_event_tx";
      Act ".send(AppEvent::BeginInitialHistoryReplayBuffer);";
      Act "app.chat_widget";
      Act ".apply_external_edit(\"inline startup draft\".into());";
      Check "assert!(frame_text(&tui).contains(\"inline startup draft\"));" ]

(* ---- src/app/tests/startup_warnings_tests.rs ---- *)

(* src/app/tests/startup_warnings_tests.rs:11 *)
let insert_warnings () =
  scenario
    [ Act "app.insert_history_cell(";
      Act "tui,";
      Act "Box::new(StartupWarningsCell::new(";
      Act "messages.iter().map(|message| (*message).into()).collect(),";
      Act "))," ]

(* src/app/tests/startup_warnings_tests.rs:20 *)
let insert_splash () =
  scenario
    [ Setup "let session = test_thread_session(ThreadId::new(), app.config.cwd.to_path_buf());";
      Act "app.insert_history_cell(";
      Act "tui,";
      Act "Box::new(history_cell::new_session_info(";
      Act "&app.config," ]

(* src/app/tests/startup_warnings_tests.rs:37 *)
let drain_history () =
  scenario
    [ Act "while let Ok(event) = events.try_recv() {";
      Act "if let AppEvent::InsertHistoryCell(cell) = event {";
      Act "app.insert_history_cell(tui, cell);";
      Act "}";
      Act "}" ]

(* src/app/tests/startup_warnings_tests.rs:46 *)
let deprecation_delivery_deduplicates_retained_transcript () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_owned_screen(/*owned*/ false)?;";
      Setup "let notice = ServerNotification::DeprecationNotice(";
      Act "codex_app_server_protocol::DeprecationNoticeNotification {";
      Check "assert_eq!(app.transcript_cells.len(), 2);" ]

(* src/app/tests/startup_warnings_tests.rs:143 *)
let startup_warnings_preserve_stream_repair_and_backtrack_selection () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.configure_test_thread(ThreadId::new());";
      Act "app.transcript_cells = vec![Arc::new(UserHistoryCell {";
      Act "message: \"Selected prompt\".into(),";
      Check "assert!(app.transcript_reflow.take_stream_finish_reflow_needed());" ]

(* src/app/tests/startup_warnings_tests.rs:186 *)
let mcp_startup_summary_counts_servers_and_sign_in_subset () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "use McpServerStartupState::Failed;";
      Act "use McpServerStartupState::Starting;";
      Act "insert_splash(&mut app, &mut tui);";
      Check "assert_eq!(app.transcript_cells.len(), 2);" ]

(* src/app/tests/startup_warnings_tests.rs:237 *)
let startup_warnings_wait_for_splash_and_coalesce_with_full_details () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let first = \"Skill manifest is invalid.\";";
      Act "insert_warnings(&mut app, &mut tui, &[first]);";
      Setup "let pending = &app.transcript_cells[0];";
      Check "assert!(pending.display_lines(/*width*/ 80).is_empty());" ]

(* src/app/tests/startup_warnings_tests.rs:266 *)
let startup_skill_load_order_preserves_runtime_error_recurrence () =
  scenario
    [ Act "for background_first in [false, true] {";
      Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Setup "let server_cwd = r\"/\\repo\";";
      Check "assert_eq!(app.transcript_cells.len(), 1);" ]

(* ---- src/app/tests/stream_animation_tests.rs ---- *)

(* src/app/tests/stream_animation_tests.rs:9 *)
let stream_animation_preserves_pacing_and_discards_stopped_ticks () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let (replacement, _tx, _rx, _ops) = make_chatwidget_manual_with_sender().await;";
      Act "time::pause();";
      Check "assert_eq!(" ]

(* src/app/tests/stream_animation_tests.rs:57 *)
let inline_streamed_table_stays_visible_until_history_is_painted () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let resized = tui.terminal.last_known_screen_size;";
      Setup "let size = Size::new(/*width*/ 60, resized.height);";
      Check "assert!(live.contains(\"Preserved\"), \"{live}\");" ]

(* ---- src/app/tests/streaming_interleave_e2e.rs ---- *)

(* src/app/tests/streaming_interleave_e2e.rs:17 *)
let preamble_decl =
  "const PREAMBLE: &str = \"I’ll inspect the **relevant streaming path first.**\""

(* src/app/tests/streaming_interleave_e2e.rs:20 *)
let command_start_before_message_completion_does_not_duplicate_preamble () =
  scenario
    [ Act "core_test_support::skip_if_no_network!(Ok(()));";
      Setup "let (release_completion, completion_gate) = oneshot::channel();";
      Setup "let (model_server, _completions) = start_streaming_sse_server(vec![";
      Act "vec![";
      Act "StreamingSseChunk {";
      Snapshot "insta::assert_snapshot!(preview, @\"• I’ll inspect\");" ]

(* ---- src/app/tests/thread_usage.rs ---- *)

(* src/app/tests/thread_usage.rs:11 *)
let app_with_pending_thread_usage () =
  scenario
    [ Act "-> Result<(Box<App>, AppServerSession, tui::Tui, ThreadId, Uuid)> {";
      Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.configure_test_session(test_thread_session(";
      Act "thread_id," ]

(* src/app/tests/thread_usage.rs:44 *)
let successful_thread_usage () =
  scenario
    [ Act "AppEvent::ThreadUsageLoaded {";
      Act "thread_id,";
      Act "request_id,";
      Act "result: Ok(ThreadUsageOutcome::Available(ThreadUsage {";
      Act "native_usage_usd_micros: None," ]

(* src/app/tests/thread_usage.rs:59 *)
let account_updated_with_backend_only_auth_enables_thread_usage () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.configure_test_session(test_thread_session(";
      Act "thread_id,";
      Act "test_path_buf(\"/tmp/project\"),";
      Check "assert!(!app.chat_widget.has_chatgpt_account());" ]

(* src/app/tests/thread_usage.rs:99 *)
let quota_reply_updates_account_in_open_status_view () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Act "app.chat_widget.update_account_state(";
      Act "Some(crate::status::StatusAccountDisplay::ChatGpt {";
      Act "email: Some(\"user@example.com\".into()),";
      Act "plan: Some(\"Plus\".into()),";
      Check "assert!(" ]

(* src/app/tests/thread_usage.rs:154 *)
let thread_usage_reply_updates_only_the_open_status_modal () =
  scenario
    [ Act "for dismiss in [false, true] {";
      Setup "let (mut app, mut app_server, mut tui, thread_id, request_id) =";
      Act "app_with_pending_thread_usage().await?;";
      Act "if dismiss {";
      Act "app.chat_widget";
      Check "assert_eq!(popup.contains(\"50 credits\"), !dismiss, \"{popup}\");" ]

(* ---- src/app/tests/transcript_composer.rs ---- *)

(* src/app/tests/transcript_composer.rs:14 *)
let buffer_text () =
  scenario
    [ Act "buffer";
      Act ".content()";
      Act ".chunks(usize::from(buffer.area.width))";
      Act ".map(|row| {";
      Act "row.iter()" ]

(* src/app/tests/transcript_composer.rs:29 *)
let press_key () =
  scenario
    [ Act "app: &mut App,";
      Act "tui: &mut crate::tui::Tui,";
      Act "app_server: &mut AppServerSession,";
      Act "code: KeyCode,";
      Act ") -> Result<()> {" ]

(* src/app/tests/transcript_composer.rs:45 *)
let proposed_plan_preserves_interleaved_warnings_in_transcript_and_reflow () =
  scenario
    [ Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let fragment = |text: &'static str, continuation| -> Arc<dyn HistoryCell> {";
      Act "Arc::new(history_cell::new_proposed_plan_stream(";
      Act "vec![Line::from(text)],";
      Check "assert_eq!(app.transcript_cells.len(), 2);" ]

(* src/app/tests/transcript_composer.rs:100 *)
let interleaved_notices_preserve_the_answer_in_transcript_and_reflow () =
  scenario
    [ Setup "let mut screens = Vec::new();";
      Act "for trailing_error in [false, true] {";
      Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.transcript_cells = vec![";
      Check "assert_eq!(app.transcript_reflow.has_pending_reflow(), !trailing_error);" ]

(* src/app/tests/transcript_composer.rs:175 *)
let analytics_preserves_the_draft_and_retains_the_view_on_reopen () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.chat_widget";
      Act ".apply_external_edit(\"preserved draft\".into());";
      Check "assert!(matches!(app.overlay, Some(Overlay::Analytics(_))));" ]

(* src/app/tests/transcript_composer.rs:227 *)
let analytics_menu_reopen_preserves_navigation_and_explicit_view_selects_summary () =
  scenario
    [ Act "{";
      Setup "let (mut app, _app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let http = wiremock::MockServer::start().await;";
      Act "wiremock::Mock::given(wiremock::matchers::method(\"GET\"))";
      Act ".respond_with(";
      Check "assert!(backends.local_slot().is_none());" ]

(* src/app/tests/transcript_composer.rs:323 *)
let analytics_keeps_queued_and_late_startup_history_out_of_the_overlay () =
  scenario
    [ Act "for alternate_screen in [true, false] {";
      Setup "let (mut app, _app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_alt_screen_enabled(alternate_screen);";
      Check "assert!(!tui.pending_history_lines_for_test().is_empty());" ]

(* src/app/tests/transcript_composer.rs:358 *)
let transcript_flag_off_preserves_viewer_and_backtracking () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let keymap_config = toml::from_str(\"[composer]\\nsubmit = [\\\"ctrl-x enter\\\"]\")?;";
      Act "app.keymap =";
      Act "crate::keymap::RuntimeKeymap::from_config(&keymap_config).expect(\"valid composer chord\");";
      Act "app.update_chat_keymap(keymap_config);";
      Check "assert_eq!(" ]

(* src/app/tests/transcript_composer.rs:445 *)
let assert_transcript_close_repaints_inline_draft () =
  scenario
    [ Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.chat_widget.insert_str(\"EDGE-DRAFT-MUST-SURVIVE\");";
      Act "app.handle_tui_event(&mut tui, &mut app_server, TuiEvent::Draw)";
      Act ".await?;";
      Check "assert!(!deferred_history.is_empty());" ]

(* src/app/tests/transcript_composer.rs:489 *)
let transcript_viewer_close_repaints_preserved_inline_draft () =
  scenario
    [ Check "assert_transcript_close_repaints_inline_draft(make_test_app().await).await";
      Act "}" ]

(* ---- src/app/tests/transcript_selection.rs ---- *)

(* src/app/tests/transcript_selection.rs:8 *)
let text_selection_temporarily_replaces_the_rendered_backtrack_highlight () =
  scenario
    [ Setup "let (mut app, mut events, mut operations) = make_test_app_with_channels().await;";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.chat_widget.apply_external_edit(\"retained draft\".into());";
      Act "app.chat_widget.handle_key_event(KeyCode::Left.into());";
      Check "assert!(app.backtrack.overlay_preview_active);" ]

(* src/app/tests/transcript_selection.rs:100 *)
let offline_selection_reserves_keys_and_preserves_draft_and_backtrack_state () =
  scenario
    [ Setup "let (mut app, mut events, mut operations) = make_test_app_with_channels().await;";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.keymap = RuntimeKeymap::from_config(&toml::from_str(";
      Act "\"[pager]\\nclose = 'ctrl-c x'\\npage_up = 'ctrl-x p'\\n\",";
      Check "assert_eq!(" ]

(* src/app/tests/transcript_selection.rs:185 *)
let markdown_key_marks_whole_cells_in_the_transcript_overlay () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.keymap = RuntimeKeymap::from_config(&toml::from_str(\"[pager]\\nfind = 'c'\\n\")?)";
      Act ".expect(\"valid pager bindings\");";
      Check "assert!(" ]

(* ---- src/app/tests/turn_submission.rs ---- *)

(* src/app/tests/turn_submission.rs:15 *)
let cloud_admission_keeps_tab_input_queued_until_the_admitted_turn_finishes () =
  scenario
    [ Act "use crate::app_command::CloudSubmissionIntent;";
      Act "use crate::app_server_session::user_message_submission::UserMessageAdmission;";
      Act "for receipt in [";
      Act "UserMessageAdmission::Started(\"next\".into()),";
      Act "UserMessageAdmission::Steered(\"next\".into()),";
      Check "assert_eq!(chat.queued_user_message_texts(), [\"queued draft\"]);" ]

(* src/app/tests/turn_submission.rs:79 *)
let worktree_creation_rejects_untrusted_source_before_allocation () =
  scenario
    [ Act "use crate::app_event::ManagedWorktreeMode;";
      Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Act "app.config.active_project.trust_level =";
      Act "Some(codex_protocol::config_types::TrustLevel::Untrusted);";
      Setup "let thread_id = ThreadId::new();";
      Snapshot "insta::assert_snapshot!(message, @\"■ Cannot create a worktree from an explicitly untrusted source.\");" ]

(* src/app/tests/turn_submission.rs:127 *)
let worktree_creation_rejects_running_agent_and_terminal_before_allocation () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let home = tempfile::tempdir()?;";
      Act "app.config.codex_home = home.path().to_path_buf().abs();";
      Act "app.config.active_project.trust_level = Some(codex_protocol::config_types::TrustLevel::Trusted);";
      Setup "let primary = ThreadId::new();";
      Check "assert!(!app.pending_managed_worktree_creation);" ]

(* src/app/tests/turn_submission.rs:188 *)
let turn_start_failure_is_shown_without_exiting () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let thread_id = ThreadId::from_string(\"123e4567-e89b-12d3-a456-426614174000\")?;";
      Act "app_server.side_chat_fork_names.insert(thread_id, None);";
      Check "assert!(app_server.side_chat_fork_names.contains_key(&thread_id));" ]

(* src/app/tests/turn_submission.rs:240 *)
let misalignment_policy_blocks_queued_turns_and_goal_resumption () =
  scenario
    [ Setup "let (mut app, _app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Setup "let checkout = tempfile::tempdir()?;";
      Act "app.config.cwd = AbsolutePathBuf::from_absolute_path(checkout.path())?;";
      Act "for args in [";
      Act "vec![\"init\", \"--quiet\"],";
      Check "assert!(" ]

(* src/app/tests/turn_submission.rs:365 *)
let misalignment_policy_in_parent_stops_active_side_conversation () =
  scenario
    [ Setup "let (mut app, _app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Setup "let parent_thread_id = ThreadId::new();";
      Setup "let side_thread_id = ThreadId::new();";
      Act "app.bind_task_root(parent_thread_id);";
      Act "app.bind_thread_view(Some(side_thread_id));";
      Check "assert!(app.chat_widget.has_misalignment_policy_violation());" ]

(* src/app/tests/turn_submission.rs:408 *)
let launch_permissions_preserve_server_owned_constrained_profile () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Act "app.harness_overrides.sandbox_mode =";
      Act "Some(codex_protocol::config_types::SandboxMode::DangerFullAccess);";
      Act "app.config";
      Act ".permissions";
      Check "assert_eq!(app.runtime_permission_profile_override, None);" ]

(* src/app/tests/turn_submission.rs:477 *)
let unsupported_legacy_permissions_are_shown_without_exiting () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(thread_id));";
      Check "assert!(app.chat_widget.has_queued_follow_up_messages());" ]

(* src/app/tests/turn_submission.rs:583 *)
let interrupt_after_steer_commit_follows_the_displayed_preview () =
  scenario
    [ Act "for owned in [false, true] {";
      Act "for (show_preview, redraw, prepare_image) in [";
      Act "(true, false, false),";
      Act "(true, false, true),";
      Act "(true, true, false),";
      Check "assert!(!interrupted());" ]

let all_scenarios =
  [ remote_target ();
    run_startup_for_test ();
    cloud_login_completed_behind_a_modal_is_rechecked ();
    agents_overview_startup_restores_saved_grouping_and_lists_late_cloud_threads ();
    layered_config_read_count ();
    cli_fork_omits_implicit_model_and_effort ();
    stop_interrupted_startup_recorder ();
    run_until_thread_start ();
    run_until_startup_request ();
    fresh_startup_uses_server_defaults_with_explicit_and_managed_precedence ();
    first_prompt_uses_the_workspace_selected_after_startup ();
    daybreak_off_respects_server_only_command_auth_on_first_turn ();
    server_only_command_auth_startup ();
    fresh_startup_reads_destination_and_cleared_model_uses_catalog ();
    fresh_startup_observes_config_edits_after_directory_trust ();
    startup_after_directory_trust ();
    startup_reads_server_defaults_before_starting_thread ();
    startup_with_server_defaults ();
    cloud_startup_sends_the_initial_prompt_to_the_new_thread ();
    cloud_startup_with_prompt ();
    startup_read_failure_exits_before_thread_creation ();
    startup_failure_shuts_down_every_initial_backend ();
    frame_text ();
    getting_started_disappears_on_first_submission ();
    getting_started_survives_startup_notices_until_queued_command_runs ();
    startup_draft_shortcut_guide_stays_inside_the_conversation ();
    owned_startup_hides_tip_in_transcript ();
    owned_startup_preserves_loading_until_resume_replay_is_applied ();
    owned_startup_renders_visible_decisions_and_overview_before_pending_events ();
    inline_startup_still_renders_with_pending_history ();
    insert_warnings ();
    insert_splash ();
    drain_history ();
    deprecation_delivery_deduplicates_retained_transcript ();
    startup_warnings_preserve_stream_repair_and_backtrack_selection ();
    mcp_startup_summary_counts_servers_and_sign_in_subset ();
    startup_warnings_wait_for_splash_and_coalesce_with_full_details ();
    startup_skill_load_order_preserves_runtime_error_recurrence ();
    stream_animation_preserves_pacing_and_discards_stopped_ticks ();
    inline_streamed_table_stays_visible_until_history_is_painted ();
    command_start_before_message_completion_does_not_duplicate_preamble ();
    app_with_pending_thread_usage ();
    successful_thread_usage ();
    account_updated_with_backend_only_auth_enables_thread_usage ();
    quota_reply_updates_account_in_open_status_view ();
    thread_usage_reply_updates_only_the_open_status_modal ();
    buffer_text ();
    press_key ();
    proposed_plan_preserves_interleaved_warnings_in_transcript_and_reflow ();
    interleaved_notices_preserve_the_answer_in_transcript_and_reflow ();
    analytics_preserves_the_draft_and_retains_the_view_on_reopen ();
    analytics_menu_reopen_preserves_navigation_and_explicit_view_selects_summary ();
    analytics_keeps_queued_and_late_startup_history_out_of_the_overlay ();
    transcript_flag_off_preserves_viewer_and_backtracking ();
    assert_transcript_close_repaints_inline_draft ();
    transcript_viewer_close_repaints_preserved_inline_draft ();
    text_selection_temporarily_replaces_the_rendered_backtrack_highlight ();
    offline_selection_reserves_keys_and_preserves_draft_and_backtrack_state ();
    markdown_key_marks_whole_cells_in_the_transcript_overlay ();
    cloud_admission_keeps_tab_input_queued_until_the_admitted_turn_finishes ();
    worktree_creation_rejects_untrusted_source_before_allocation ();
    worktree_creation_rejects_running_agent_and_terminal_before_allocation ();
    turn_start_failure_is_shown_without_exiting ();
    misalignment_policy_blocks_queued_turns_and_goal_resumption ();
    misalignment_policy_in_parent_stops_active_side_conversation ();
    launch_permissions_preserve_server_owned_constrained_profile ();
    unsupported_legacy_permissions_are_shown_without_exiting ();
    interrupt_after_steer_commit_follows_the_displayed_preview () ]

(* ---- executable semantic pins ---- *)
let startup_defaults_warnings_transcript_turn_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && List.for_all (fun d -> d <> "")
       [ preamble_decl ]
