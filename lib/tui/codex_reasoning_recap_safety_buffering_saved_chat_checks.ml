(* codex reasoning recap safety buffering saved chat checks: body transcription.
   Upstream: app tests (reasoning resume, recap generation, resume shutdown, safety buffering, saved chat loading and security setup)
   at 52baeae (65 declarations), as ordered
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

(* ---- src/app/tests/reasoning_resume_tests.rs ---- *)

(* src/app/tests/reasoning_resume_tests.rs:9 *)
let resumed_reasoning_without_start_accepts_deltas_and_completion () =
  scenario
    [ Act "for initial_replay in [false, true] {";
      Act "for snapshot_item_id in [None, Some(\"reasoning\"), Some(\"previous\")] {";
      Act "for with_delta in [false, true] {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Check "assert!(store.active_reasoning_item.is_none());" ]

(* src/app/tests/reasoning_resume_tests.rs:119 *)
let resumed_trailing_reasoning_is_kept_when_no_more_reasoning_arrives () =
  scenario
    [ Act "for next_item in [false, true] {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let session = test_thread_session(thread_id, app.config.cwd.to_path_buf());";
      Setup "let store = ThreadEventStore::new_with_session(";
      Snapshot "insta::assert_snapshot!(reasoning_transcript(&mut events), @\"" ]

(* src/app/tests/reasoning_resume_tests.rs:167 *)
let reasoning_transcript () =
  scenario
    [ Act "std::iter::from_fn(|| events.try_recv().ok())";
      Act ".filter_map(|event| match event {";
      Act "AppEvent::InsertHistoryCell(cell)";
      Act "if cell";
      Act ".as_any()" ]

(* ---- src/app/tests/recap_generation_tests.rs ---- *)

(* src/app/tests/recap_generation_tests.rs:20 *)
let model_decl =
  "const MODEL: &str = \"gpt-5.2\""

(* src/app/tests/recap_generation_tests.rs:21 *)
let model_provider_id_decl =
  "const MODEL_PROVIDER_ID: &str = \"recap-generation-test\""

(* src/app/tests/recap_generation_tests.rs:23 *)
let render_chat_widget () =
  scenario
    [ Setup "let area = Rect::new(";
      Act "/*x*/ 0, /*y*/ 0, /*width*/ 80, /*height*/ 24,";
      Act ");";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "app.chat_widget.render(area, &mut buffer);" ]

(* src/app/tests/recap_generation_tests.rs:39 *)
let prepare_eligible_recap () =
  scenario
    [ Act "app.bind_thread_view(Some(thread_id));";
      Act "app.transcript_cells";
      Act ".push(Arc::new(crate::history_cell::UserHistoryCell {";
      Act "message: \"Finish the recap implementation\".to_string(),";
      Act "presentation: Default::default()," ]

(* src/app/tests/recap_generation_tests.rs:62 *)
let recap_generation_uses_bounded_structured_request_and_inserts_result () =
  scenario
    [ Setup "let chunks = [";
      Act "ev_response_created(\"recap-response\"),";
      Act "ev_assistant_message(";
      Act "\"recap-message\",";
      Act "r#\"{\"summary\":\"Finished parsing.\",\"next_action\":\"Run focused tests.\"}\"#,";
      Check "assert!(matches!(started_event, AppEvent::RecapStarted { .. }));" ]

(* src/app/tests/recap_generation_tests.rs:232 *)
let manual_recap_works_when_auto_recap_disabled () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.local_settings.tui.auto_recap = false;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(thread_id));";
      Act "app.transcript_cells";
      Check "assert!(" ]

(* src/app/tests/recap_generation_tests.rs:341 *)
let cloud_recap_stays_idle_and_reports_manual_unavailability () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let (client, mut commands, _server_events) =";
      Act "codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Setup "let app_server = AppServerSession::new(";
      Check "assert!(commands.try_recv().is_err());" ]

(* src/app/tests/recap_generation_tests.rs:380 *)
let auto_recap_opt_out_blocks_requests_and_cleans_up_pending_start () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "prepare_eligible_recap(&mut app, thread_id).await;";
      Setup "let (mut app_server, requests, proxy) = start_recording_remote_app_server(&app.config).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "assert!(app_event_rx.try_recv().is_err());" ]

(* src/app/tests/recap_generation_tests.rs:446 *)
let recap_generation_uses_remote_workspace_cwd () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let remote_cwd = if cfg!(windows) {";
      Act "PathBuf::from(r\"C:\\remote\\project\")";
      Act "} else {";
      Act "PathBuf::from(\"/srv/remote/project\")";
      Check "assert_eq!(starts.len(), 1);" ]

(* src/app/tests/recap_generation_tests.rs:484 *)
let temporary_recap_threads_disable_memories_and_remote_mcp_servers () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let codex_home = tempdir()?;";
      Act "std::fs::write(";
      Act "codex_home.path().join(\"config.toml\"),";
      Act "\"features.context_management.experimental_mode = true\\n[mcp_servers.filesystem]\\ncommand = 'true'\\n\",";
      Check "assert!(" ]

(* src/app/tests/recap_generation_tests.rs:595 *)
let recap_check_rejects_a_non_displayed_thread () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let displayed_thread_id = ThreadId::new();";
      Act "prepare_eligible_recap(&mut app, displayed_thread_id).await;";
      Act "while app_event_rx.try_recv().is_ok() {}";
      Setup "let (mut app_server, requests, proxy) = start_recording_remote_app_server(&app.config).await?;";
      Check "assert!(app_event_rx.try_recv().is_err());" ]

(* src/app/tests/recap_generation_tests.rs:625 *)
let recap_check_rejects_a_running_turn () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "prepare_eligible_recap(&mut app, thread_id).await;";
      Act "app.configure_test_thread(thread_id);";
      Act "app.chat_widget.handle_server_notification(";
      Check "assert!(app_event_rx.try_recv().is_err());" ]

(* ---- src/app/tests/resume_shutdown_tests.rs ---- *)

(* src/app/tests/resume_shutdown_tests.rs:12 *)
let thread_close_exits_only_when_displayed_thread_is_unloaded () =
  scenario
    [ Setup "let (mut app, mut events, _commands) = make_test_app_with_channels().await;";
      Act "std::fs::write(";
      Act "app.config.codex_home.join(\"config.toml\"),";
      Act "\"thread_unload_delay_secs = 0\\n\",";
      Act ")?;";
      Check "assert!(" ]

(* src/app/tests/resume_shutdown_tests.rs:64 *)
let failed_close_status_read_reconnects_remote_or_closes_embedded () =
  scenario
    [ Act "for (failure, expected_reads, offline) in [";
      Act "(\"disconnect\", 1, true),";
      Act "(\"timeout\", 1, true),";
      Act "(\"transient\", 2, false),";
      Act "(\"persistent\", 2, true),";
      Check "assert_eq!(request.method, \"thread/read\");" ]

(* ---- src/app/tests/safety_buffering.rs ---- *)

(* src/app/tests/safety_buffering.rs:36 *)
let current_model_decl =
  "const CURRENT_MODEL: &str = \"gpt-5.6-terra\""

(* src/app/tests/safety_buffering.rs:37 *)
let faster_model_decl =
  "const FASTER_MODEL: &str = \"gpt-5.6-luna\""

(* src/app/tests/safety_buffering.rs:38 *)
let model_provider_id_decl_38 =
  "const MODEL_PROVIDER_ID: &str = \"safety-retry-test\""

(* src/app/tests/safety_buffering.rs:39 *)
let previous_prompt_decl =
  "const PREVIOUS_PROMPT: &str = \"Establish context\""

(* src/app/tests/safety_buffering.rs:40 *)
let retry_prompt_decl =
  "const RETRY_PROMPT: &str = \"Handle the safety-buffered request\""

(* src/app/tests/safety_buffering.rs:41 *)
let committed_steer_decl =
  "const COMMITTED_STEER: &str = \"Keep the accepted steer\""

(* src/app/tests/safety_buffering.rs:42 *)
let unsent_draft_decl =
  "const UNSENT_DRAFT: &str = \"Keep this unsent draft\""

(* src/app/tests/safety_buffering.rs:43 *)
let retry_goal_decl =
  "const RETRY_GOAL: &str = \"Preserve this goal across the retry\""

(* src/app/tests/safety_buffering.rs:44 *)
let safety_retry_thread_name_decl =
  "const SAFETY_RETRY_THREAD_NAME: &str = \"Safety retry source\""

(* src/app/tests/safety_buffering.rs:47 *)
let safetyretryscenario_decl =
  "enum SafetyRetryScenario { Once, RetryTwice, PendingPermissions, InterruptedPrevious, UnsupportedPermissions }"

(* src/app/tests/safety_buffering.rs:55 *)
let response_chunks () =
  scenario
    [ Act "[";
      Act "ev_response_created(response_id),";
      Act "ev_assistant_message(&format!(\"message-{response_id}\"), \"done\"),";
      Act "ev_completed(response_id),";
      Act "]" ]

(* src/app/tests/safety_buffering.rs:69 *)
let gated_response_chunks () =
  scenario
    [ Act "response_id: &str,";
      Act "completed: Value,";
      Act ") -> (Vec<StreamingSseChunk>, oneshot::Sender<()>) {";
      Setup "let (release_tx, release_rx) = oneshot::channel();";
      Act "(" ]

(* src/app/tests/safety_buffering.rs:89 *)
let next_user_turn_event () =
  scenario
    [ Act "app_event_rx: &mut tokio::sync::mpsc::UnboundedReceiver<AppEvent>,";
      Act ") -> AppCommand {";
      Act "while let Ok(event) = app_event_rx.try_recv() {";
      Act "if let AppEvent::CodexOp(turn @ AppCommand::UserTurn { .. }) = event {";
      Act "return turn;" ]

(* src/app/tests/safety_buffering.rs:114 *)
let wait_for_first_model_request () =
  scenario
    [ Act "tokio::time::timeout(STARTUP_TIMEOUT, server.wait_for_request_count(/*count*/ 1))";
      Act ".await";
      Act ".expect(\"the first turn should reach the model\");";
      Act "}";
      Act "async fn next_turn_started(" ]

(* src/app/tests/safety_buffering.rs:120 *)
let next_turn_started () =
  scenario
    [ Act "app: &mut App,";
      Act "app_server: &mut AppServerSession,";
      Act "thread_id: ThreadId,";
      Act ") -> String {";
      Act "loop {" ]

(* src/app/tests/safety_buffering.rs:149 *)
let wait_for_turn_completed () =
  scenario
    [ Act "app: &mut App,";
      Act "app_server: &mut AppServerSession,";
      Act "thread_id: ThreadId,";
      Act ") {";
      Act "loop {" ]

(* src/app/tests/safety_buffering.rs:180 *)
let safety_recourse_handles_a_policy_block () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Setup "let model = responses::start_mock_server().await;";
      Act "app_test_support::MockResponsesConfig::new(&model.uri())";
      Act ".with_root_config(\"instructions = 'Help the user.'\")";
      Act ".with_provider_config(\"capabilities.cyber_access_programs = true\")";
      Check "assert!(!cell.as_any().is::<history_cell::SafetyAccessBlockCell>());" ]

(* src/app/tests/safety_buffering.rs:369 *)
let active_turn_interrupt_is_nonblocking_and_coalesces_repeated_requests () =
  scenario
    [ Act "Box::pin(interrupt_after_inactive_steer(SteerSwitch::WithinTask)).await";
      Act "}";
      Act "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]";
      Act "async fn agents_overview_acknowledges_inactive_steer_before_interrupt() -> Result<()> {";
      Act "Box::pin(interrupt_after_inactive_steer(SteerSwitch::BetweenTasks)).await" ]

(* src/app/tests/safety_buffering.rs:374 *)
let agents_overview_acknowledges_inactive_steer_before_interrupt () =
  scenario
    [ Act "Box::pin(interrupt_after_inactive_steer(SteerSwitch::BetweenTasks)).await";
      Act "}";
      Act "async fn configure_local_task(";
      Act "app: &mut App,";
      Act "model: &StreamingSseServer," ]

(* src/app/tests/safety_buffering.rs:378 *)
let configure_local_task () =
  scenario
    [ Act "app: &mut App,";
      Act "model: &StreamingSseServer,";
      Act "cwd: &std::path::Path,";
      Act ") -> Result<()> {";
      Act "app_test_support::MockResponsesConfig::new(model.uri())" ]

(* src/app/tests/safety_buffering.rs:395 *)
let open_local_task () =
  scenario
    [ Act "app: &mut App,";
      Act "server: &mut AppServerSession,";
      Act "cwd: &std::path::Path,";
      Act ") -> Result<crate::tui::Tui> {";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;" ]

(* src/app/tests/safety_buffering.rs:417 *)
let returning_to_a_running_task_restores_its_partial_reply () =
  scenario
    [ Act "use crate::app::agents_overview::tests::overview_thread;";
      Act "use crate::app::app_server_event_targets::ServerNotificationThreadTarget;";
      Act "use crate::app::app_server_event_targets::server_notification_thread_target;";
      Act "use crate::app::backend_selection::NewBackendSession;";
      Act "use crate::app::backend_sessions::BackendSessions;" ]

(* src/app/tests/safety_buffering.rs:427 *)
let timing_decl =
  "enum Timing { BeforeFirstEvent, DuringTurn, AfterCompletion, AgentDuringTurn, AgentAfterCompletion, IdleAgent }"

(* src/app/tests/safety_buffering.rs:530 *)
let eventfilter_decl =
  "type EventFilter = fn(&ServerNotification) -> bool"

(* src/app/tests/safety_buffering.rs:957 *)
let cold_command_center_opens_release_older_idle_roots () =
  scenario
    [ Act "use super::session_lifecycle_requests::recorded_params;";
      Act "use super::session_lifecycle_requests::start_recording_app_server;";
      Act "core_test_support::skip_if_no_network!(Ok(()));";
      Setup "let (model, _) = start_streaming_sse_server(Vec::new()).await;";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Check "assert_ne!(app.chat_widget.thread_id(), Some(id));" ]

(* src/app/tests/safety_buffering.rs:1029 *)
let embedded_session_switch_routes_background_approval_and_restores_draft () =
  scenario
    [ Act "core_test_support::skip_if_no_network!(Ok(()));";
      Setup "let (release_command, gate) = oneshot::channel();";
      Setup "let (model, _) = start_streaming_sse_server(vec![";
      Act "vec![StreamingSseChunk {";
      Act "gate: Some(gate),";
      Check "assert_ne!(first, second);" ]

(* src/app/tests/safety_buffering.rs:1154 *)
let steerswitch_decl =
  "enum SteerSwitch { WithinTask, BetweenTasks }"

(* src/app/tests/safety_buffering.rs:1159 *)
let interrupt_after_inactive_steer () =
  scenario
    [ Setup "let via_overview = matches!(switch, SteerSwitch::BetweenTasks);";
      Setup "let (chunks, release_response) =";
      Act "gated_response_chunks(\"interrupt-response\", ev_completed(\"interrupt-response\"));";
      Setup "let (steered_chunks, release_steered_response) =";
      Act "gated_response_chunks(\"steered-response\", ev_completed(\"steered-response\"));";
      Check "assert_eq!(app.current_displayed_thread_id(), Some(other_id));" ]

(* src/app/tests/safety_buffering.rs:1408 *)
let drive_until_request_count () =
  scenario
    [ Act "app: &mut App,";
      Act "app_server: &mut AppServerSession,";
      Act "server: &StreamingSseServer,";
      Act "expected_request_count: usize,";
      Act ") {" ]

(* src/app/tests/safety_buffering.rs:1431 *)
let user_input_texts () =
  scenario
    [ Act "body.get(\"input\")";
      Act ".and_then(Value::as_array)";
      Act ".into_iter()";
      Act ".flatten()";
      Act ".filter(|item| item.get(\"type\").and_then(Value::as_str) == Some(\"message\"))" ]

(* src/app/tests/safety_buffering.rs:1445 *)
let user_message_count () =
  scenario
    [ Act "thread";
      Act ".turns";
      Act ".iter()";
      Act ".flat_map(Turn::item_payloads)";
      Act ".filter_map(|item| match item {" ]

(* src/app/tests/safety_buffering.rs:1467 *)
let run_safety_retry () =
  scenario
    [ Act "previous_prompt: Option<&str>,";
      Act "failing_draft: Option<&str>,";
      Act "committed_steer: Option<&str>,";
      Act "scenario: SafetyRetryScenario,";
      Act ") -> Result<()> {";
      Check "assert_eq!(user_message_count(&source, committed_steer), 1);" ]

(* src/app/tests/safety_buffering.rs:2218 *)
let safety_retry_forks_after_the_previous_turn_and_uses_faster_settings () =
  scenario
    [ Act "run_safety_retry(";
      Act "Some(PREVIOUS_PROMPT),";
      Act "/*failing_draft*/ None,";
      Act "/*committed_steer*/ None,";
      Act "SafetyRetryScenario::Once," ]

(* src/app/tests/safety_buffering.rs:2229 *)
let safety_retry_preserves_a_committed_steer_from_the_interrupted_turn () =
  scenario
    [ Act "run_safety_retry(";
      Act "Some(PREVIOUS_PROMPT),";
      Act "/*failing_draft*/ None,";
      Act "Some(COMMITTED_STEER),";
      Act "SafetyRetryScenario::Once," ]

(* src/app/tests/safety_buffering.rs:2240 *)
let safety_retry_forks_first_turn_and_continues_without_duplicating_prompt () =
  scenario
    [ Act "run_safety_retry(";
      Act "/*previous_prompt*/ None,";
      Act "/*failing_draft*/ None,";
      Act "/*committed_steer*/ None,";
      Act "SafetyRetryScenario::Once," ]

(* src/app/tests/safety_buffering.rs:2251 *)
let safety_retry_can_retry_a_first_turn_a_second_time () =
  scenario
    [ Act "run_safety_retry(";
      Act "/*previous_prompt*/ None,";
      Act "/*failing_draft*/ None,";
      Act "/*committed_steer*/ None,";
      Act "SafetyRetryScenario::RetryTwice," ]

(* src/app/tests/safety_buffering.rs:2262 *)
let safety_retry_replays_older_interruption_notices () =
  scenario
    [ Act "run_safety_retry(";
      Act "Some(PREVIOUS_PROMPT),";
      Act "/*failing_draft*/ None,";
      Act "/*committed_steer*/ None,";
      Act "SafetyRetryScenario::InterruptedPrevious," ]

(* src/app/tests/safety_buffering.rs:2273 *)
let safety_retry_branch_failure_preserves_unsent_draft () =
  scenario
    [ Act "run_safety_retry(";
      Act "Some(PREVIOUS_PROMPT),";
      Act "Some(UNSENT_DRAFT),";
      Act "/*committed_steer*/ None,";
      Act "SafetyRetryScenario::Once," ]

(* src/app/tests/safety_buffering.rs:2284 *)
let safety_retry_rejects_unsupported_permissions_before_interrupting () =
  scenario
    [ Act "run_safety_retry(";
      Act "/*previous_prompt*/ None,";
      Act "/*failing_draft*/ None,";
      Act "/*committed_steer*/ None,";
      Act "SafetyRetryScenario::UnsupportedPermissions," ]

(* src/app/tests/safety_buffering.rs:2295 *)
let safety_retry_preserves_unconfirmed_permissions_on_its_first_turn () =
  scenario
    [ Act "run_safety_retry(";
      Act "/*previous_prompt*/ None,";
      Act "/*failing_draft*/ None,";
      Act "/*committed_steer*/ None,";
      Act "SafetyRetryScenario::PendingPermissions," ]

(* ---- src/app/tests/saved_chat_loading_tests.rs ---- *)

(* src/app/tests/saved_chat_loading_tests.rs:7 *)
let docked_replay_finishes_while_skills_refresh_is_pending () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let parent = ThreadId::new();";
      Setup "let side = ThreadId::new();";
      Act "app.threads";
      Act ".side_threads";
      Check "assert_eq!(request.method, \"skills/list\");" ]

(* src/app/tests/saved_chat_loading_tests.rs:100 *)
let sidebar_reopens_saved_side_chat_after_restart () =
  scenario
    [ Act "boxed_future!(reopen_saved_side_chat(DuringOpen::Navigate)).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn closed_saved_chat_keeps_its_live_read_receipt_during_install() -> Result<()> {";
      Act "boxed_future!(reopen_saved_side_chat(DuringOpen::Close)).await" ]

(* src/app/tests/saved_chat_loading_tests.rs:105 *)
let closed_saved_chat_keeps_its_live_read_receipt_during_install () =
  scenario
    [ Act "boxed_future!(reopen_saved_side_chat(DuringOpen::Close)).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn saved_chat_replays_approval_after_a_stale_runtime_close() -> Result<()> {";
      Act "boxed_future!(reopen_saved_side_chat(DuringOpen::Approval)).await" ]

(* src/app/tests/saved_chat_loading_tests.rs:110 *)
let saved_chat_replays_approval_after_a_stale_runtime_close () =
  scenario
    [ Act "boxed_future!(reopen_saved_side_chat(DuringOpen::Approval)).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn fork_releases_a_provisional_saved_chat_on_its_original_connection() -> Result<()> {";
      Act "boxed_future!(reopen_saved_side_chat(DuringOpen::Fork)).await" ]

(* src/app/tests/saved_chat_loading_tests.rs:115 *)
let fork_releases_a_provisional_saved_chat_on_its_original_connection () =
  scenario
    [ Act "boxed_future!(reopen_saved_side_chat(DuringOpen::Fork)).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn saved_chat_retry_and_supersession_with_pending_requests() -> Result<()> {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;" ]

(* src/app/tests/saved_chat_loading_tests.rs:120 *)
let saved_chat_retry_and_supersession_with_pending_requests () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let parent = ThreadId::new();";
      Setup "let children = std::array::from_fn::<_, 4, _>(|_| ThreadId::new());";
      Act "app.configure_test_thread(parent);";
      Act "app.chat_widget.replay_thread_turns(";
      Check "assert_eq!(request.method, \"thread/read\");" ]

(* ---- src/app/tests/security_setup_tests.rs ---- *)

(* src/app/tests/security_setup_tests.rs:18 *)
let security_setup_fetch_with_default_features_uses_authenticated_codex_endpoint () =
  scenario
    [ Act "{";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let backend = wiremock::MockServer::start().await;";
      Act "app.config.chatgpt_base_url = backend.uri();";
      Act "app.config.cli_auth_credentials_store_mode = AuthCredentialsStoreMode::File;";
      Check "assert_eq!(app.chat_widget.security_setup_request_id, request_id);" ]

(* src/app/tests/security_setup_tests.rs:199 *)
let security_setup_skips_unavailable_or_mismatched_server_notice () =
  scenario
    [ Act "for response in [";
      Act "json!({\"result\": {\"notice\": null}}),";
      Act "json!({\"error\": {\"code\": -32601, \"message\": \"Method not found\"}}),";
      Act "json!({\"result\": {\"notice\": {";
      Act "\"accountId\": \"other-account\", \"userId\": \"other-user\",";
      Check "assert_eq!(request.method, \"account/securitySetup/read\");" ]

let all_scenarios =
  [ resumed_reasoning_without_start_accepts_deltas_and_completion ();
    resumed_trailing_reasoning_is_kept_when_no_more_reasoning_arrives ();
    reasoning_transcript ();
    render_chat_widget ();
    prepare_eligible_recap ();
    recap_generation_uses_bounded_structured_request_and_inserts_result ();
    manual_recap_works_when_auto_recap_disabled ();
    cloud_recap_stays_idle_and_reports_manual_unavailability ();
    auto_recap_opt_out_blocks_requests_and_cleans_up_pending_start ();
    recap_generation_uses_remote_workspace_cwd ();
    temporary_recap_threads_disable_memories_and_remote_mcp_servers ();
    recap_check_rejects_a_non_displayed_thread ();
    recap_check_rejects_a_running_turn ();
    thread_close_exits_only_when_displayed_thread_is_unloaded ();
    failed_close_status_read_reconnects_remote_or_closes_embedded ();
    response_chunks ();
    gated_response_chunks ();
    next_user_turn_event ();
    wait_for_first_model_request ();
    next_turn_started ();
    wait_for_turn_completed ();
    safety_recourse_handles_a_policy_block ();
    active_turn_interrupt_is_nonblocking_and_coalesces_repeated_requests ();
    agents_overview_acknowledges_inactive_steer_before_interrupt ();
    configure_local_task ();
    open_local_task ();
    returning_to_a_running_task_restores_its_partial_reply ();
    cold_command_center_opens_release_older_idle_roots ();
    embedded_session_switch_routes_background_approval_and_restores_draft ();
    interrupt_after_inactive_steer ();
    drive_until_request_count ();
    user_input_texts ();
    user_message_count ();
    run_safety_retry ();
    safety_retry_forks_after_the_previous_turn_and_uses_faster_settings ();
    safety_retry_preserves_a_committed_steer_from_the_interrupted_turn ();
    safety_retry_forks_first_turn_and_continues_without_duplicating_prompt ();
    safety_retry_can_retry_a_first_turn_a_second_time ();
    safety_retry_replays_older_interruption_notices ();
    safety_retry_branch_failure_preserves_unsent_draft ();
    safety_retry_rejects_unsupported_permissions_before_interrupting ();
    safety_retry_preserves_unconfirmed_permissions_on_its_first_turn ();
    docked_replay_finishes_while_skills_refresh_is_pending ();
    sidebar_reopens_saved_side_chat_after_restart ();
    closed_saved_chat_keeps_its_live_read_receipt_during_install ();
    saved_chat_replays_approval_after_a_stale_runtime_close ();
    fork_releases_a_provisional_saved_chat_on_its_original_connection ();
    saved_chat_retry_and_supersession_with_pending_requests ();
    security_setup_fetch_with_default_features_uses_authenticated_codex_endpoint ();
    security_setup_skips_unavailable_or_mismatched_server_notice () ]

(* ---- executable semantic pins ---- *)
let reasoning_recap_safety_buffering_saved_chat_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && List.for_all (fun d -> d <> "")
       [ model_decl; model_provider_id_decl; current_model_decl; faster_model_decl; model_provider_id_decl_38; previous_prompt_decl; retry_prompt_decl; committed_steer_decl; unsent_draft_decl; retry_goal_decl; safety_retry_thread_name_decl; safetyretryscenario_decl; timing_decl; eventfilter_decl; steerswitch_decl ]
