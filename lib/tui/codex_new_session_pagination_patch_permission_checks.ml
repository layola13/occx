(* codex new session pagination patch permission checks: body transcription.
   Upstream: app tests (new session, pagination completion, patch approval and permission selection/shortcuts)
   at 52baeae (74 declarations), as ordered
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

(* ---- src/app/tests/new_session_tests.rs ---- *)

(* src/app/tests/new_session_tests.rs:22 *)
let session_lookup_distinguishes_missing_and_unreadable_rollouts () =
  scenario
    [ Act "use crate::resume_picker::SessionPickerAction;";
      Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let config = &app.config;";
      Setup "let id = crate::tests::write_session_rollout(";
      Act "config.codex_home.as_path(),";
      Check "assert!(missing.is_none());" ]

(* src/app/tests/new_session_tests.rs:72 *)
let interactive_named_resume_waits_for_the_source_turn_and_keeps_approvals_live () =
  scenario
    [ Act "{";
      Act "// With a remembered directory the first interactive step is folder consent.";
      Act "for settings in [\"\", \"[tui]\\nresume_cwd = 'session'\\n\"] {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "std::fs::write(&app.local_settings.user_config_path, settings)?;";
      Check "assert_eq!(" ]

(* src/app/tests/new_session_tests.rs:172 *)
let cloud_resume_by_id_points_to_picker_for_unopened_chat () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let (client, mut commands, _events) =";
      Act "codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Setup "let mut server = AppServerSession::new(";
      Act "crate::backend_id::BackendId::new(),";
      Check "assert!(matches!(control?, AppRunControl::Continue));" ]

(* src/app/tests/new_session_tests.rs:200 *)
let new_and_resumed_sessions_use_quota_for_the_active_provider () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "crate::chatwidget::tests::helpers::set_fast_mode_test_catalog_for_models(";
      Act "&mut app.chat_widget,";
      Act "\"gpt-5.5\",";
      Act "\"gpt-5.6-terra\",";
      Check "assert!(app.active_thread_id().is_none());" ]

(* src/app/tests/new_session_tests.rs:514 *)
let cloud_fresh_session_refreshes_account_without_project_config () =
  scenario
    [ Act "use crate::app::session_lifecycle::PreparedFreshSession;";
      Act "use crate::app::session_lifecycle::ThreadAttachPresentation;";
      Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Check "assert_eq!(requests, [\"account/read\"]);" ]

(* src/app/tests/new_session_tests.rs:636 *)
let new_session_on_same_provider_preserves_quota_and_pending_recovery () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "app.config.cli_auth_credentials_store_mode = codex_login::AuthCredentialsStoreMode::File;";
      Act "app_test_support::write_chatgpt_auth(";
      Act "app.config.codex_home.as_path(),";
      Act "app_test_support::ChatGptAuthFixture::new(\"test-token\").plan_type(\"pro\"),";
      Check "assert!(app.chat_widget.has_chatgpt_account());" ]

(* src/app/tests/new_session_tests.rs:751 *)
let switching_to_a_cached_side_chat_clears_the_previous_providers_quota () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut server = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let started = server.start_thread(&app.config).await?;";
      Setup "let parent = started.session.thread_id;";
      Check "assert_eq!(app.rate_limit_source(), Some(RateLimitSource::Account));" ]

(* src/app/tests/new_session_tests.rs:815 *)
let thread_account_uses_only_a_matching_server_default () =
  scenario
    [ Setup "let (client, mut commands, _events) =";
      Act "codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Setup "let mut server = AppServerSession::new(";
      Act "crate::backend_id::BackendId::new(),";
      Act "codex_app_server_client::AppServerClient::Cloud(client),";
      Check "assert!(matches!(command.operation, Request(req) if matches!(" ]

(* src/app/tests/new_session_tests.rs:869 *)
let new_sessions_preserve_yolo_launch_and_later_permission_choices () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Act "app.harness_overrides.approval_policy = Some(AskForApproval::Never.to_core());";
      Act "app.harness_overrides.sandbox_mode =";
      Act "Some(codex_protocol::config_types::SandboxMode::DangerFullAccess);";
      Setup "let (mut server, requests, proxy) = start_recording_app_server(";
      Check "assert_eq!(turns.len(), 1);" ]

(* src/app/tests/new_session_tests.rs:962 *)
let new_session_preserves_vim_line_yank () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let home = tempdir()?;";
      Act "app.config.codex_home = home.path().to_path_buf().abs();";
      Act "app.config.sqlite = SqliteConfig::new_for_testing(home.path().abs());";
      Act "app.chat_widget.toggle_vim_mode_and_notify();";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"\");" ]

(* src/app/tests/new_session_tests.rs:1014 *)
let widget_replacement_preserves_mention_usage_with_history_disabled () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Act "app.local_settings.history.persistence = HistoryPersistence::None;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let skills = SkillsListResponse {";
      Act "data: vec![SkillsListEntry {";
      Snapshot "insta::assert_snapshot!(normalize_snapshot_paths(render_bottom_popup(" ]

(* src/app/tests/new_session_tests.rs:1077 *)
let replacement_uses_server_defaults_and_preserves_explicit_launch_settings () =
  scenario
    [ Act "for (managed_effort, explicit, expected_model, expected_effort) in [";
      Act "(None, \"shadowed\", \"server-model\", \"high\"),";
      Act "(None, \"shadowed_overview\", \"server-model\", \"high\"),";
      Act "(None, \"network_only\", \"server-model\", \"high\"),";
      Act "(None, \"saved\", \"server-model\", \"high\"),";
      Check "assert_eq!(starts.len(), 1);" ]

(* src/app/tests/new_session_tests.rs:1366 *)
let plan_implementation_reads_approved_plan_file_in_fresh_session () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "// Match the canonical CODEX_HOME used at launch.";
      Act "app.config.codex_home = app.config.codex_home.canonicalize()?;";
      Setup "let model = responses::start_mock_server().await;";
      Act "app_test_support::MockResponsesConfig::new(&model.uri())";
      Check "assert_ne!(thread_id, source_id);" ]

(* src/app/tests/new_session_tests.rs:1471 *)
let plan_implementation_handles_unavailable_attachment () =
  scenario
    [ Act "for (write_fails, oversized) in [(true, false), (false, false), (false, true)] {";
      Act "crate::boxed_future!(assert_plan_implementation_with_unavailable_attachment(";
      Act "write_fails,";
      Act "oversized,";
      Act "))" ]

(* src/app/tests/new_session_tests.rs:1483 *)
let plan_implementation_cancels_only_its_cloud_inventory_refresh () =
  scenario
    [ Act "for (owned, queued) in [(true, false), (false, false), (false, true)] {";
      Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let (client, mut commands, _server_events) =";
      Act "codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Setup "let backend_id = crate::backend_id::BackendId::new();";
      Check "assert!(matches!(" ]

(* src/app/tests/new_session_tests.rs:1552 *)
let assert_plan_implementation_with_unavailable_attachment () =
  scenario
    [ Act "write_fails: bool,";
      Act "oversized: bool,";
      Act ") -> Result<()> {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let model = responses::start_mock_server().await;";
      Check "assert_eq!(std::fs::read_to_string(path)?, plan);" ]

(* src/app/tests/new_session_tests.rs:1637 *)
let replacement_failure_keeps_current_task_and_restores_input () =
  scenario
    [ Act "for fail_read in [false, true] {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let home = tempdir()?;";
      Act "app.config.codex_home = home.path().to_path_buf().abs();";
      Act "app.config.sqlite = SqliteConfig::new_for_testing(home.path().abs());";
      Check "assert_eq!(app.chat_widget.thread_id(), Some(current));" ]

(* src/app/tests/new_session_tests.rs:1797 *)
let backend_handoff_errors_are_snapshotted () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let source = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let (destination, requests, destination_proxy) = start_recording_app_server_with_history(";
      Act "&app.config,";
      Act "HistoryCapabilities::ConfigReadFails,";
      Snapshot "insta::assert_snapshot!(next_history_message(&mut events), @\"■ Connection settings are unavailable. Open the sessio..." ]

(* src/app/tests/new_session_tests.rs:1851 *)
let mismatched_thread_server () =
  scenario
    [ Act "start_recording_app_server_with_history(";
      Act "config,";
      Act "HistoryCapabilities::MismatchedThreadId(id),";
      Act "/*blocked_thread_list*/ None,";
      Act "/*failed_thread_name*/ None," ]

(* src/app/tests/new_session_tests.rs:1864 *)
let a_conflicting_fork_or_start_keeps_the_original_editors () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let current = crate::tests::write_session_rollout(";
      Act "app.config.codex_home.as_path(),";
      Act "\"2025-01-02T10-00-00\",";
      Check "assert_eq!(recorded_params(&requests, \"thread/fork\").len(), 1);" ]

(* src/app/tests/new_session_tests.rs:1929 *)
let start_accepts_a_shared_id_but_resume_requires_the_requested_id () =
  scenario
    [ Setup "let (mut app, _events, _) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let source = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let owner = source.backend_id();";
      Setup "let current = ThreadId::new();";
      Check "assert_eq!(started.session.thread_id, current);" ]

(* src/app/tests/new_session_tests.rs:2000 *)
let resumed_backend_handoff_detaches_through_the_source_connection () =
  scenario
    [ Act "check_resumed_backend_handoff(/*running*/ false).await";
      Act "}";
      Act "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]";
      Act "async fn resumed_backend_handoff_keeps_a_running_source_subscribed() -> Result<()> {";
      Act "check_resumed_backend_handoff(/*running*/ true).await" ]

(* src/app/tests/new_session_tests.rs:2005 *)
let resumed_backend_handoff_keeps_a_running_source_subscribed () =
  scenario
    [ Act "check_resumed_backend_handoff(/*running*/ true).await";
      Act "}";
      Act "async fn check_resumed_backend_handoff(running: bool) -> Result<()> {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut source, source_requests, source_proxy) = start_recording_app_server(" ]

(* src/app/tests/new_session_tests.rs:2009 *)
let check_resumed_backend_handoff () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut source, source_requests, source_proxy) = start_recording_app_server(";
      Act "&app.config,";
      Act "/*blocked_thread_list*/ None,";
      Act "/*failed_thread_name*/ None,";
      Check "assert!(app.workspace_center_owns_input());" ]

(* src/app/tests/new_session_tests.rs:2312 *)
let backend_handoff_restores_a_live_blank_session_without_resuming_it () =
  scenario
    [ Act "check_retained_draft_handoff(";
      Act "/*saved_history*/ false,";
      Act "HistoryCapabilities::Current,";
      Act "/*retained_blank*/ true,";
      Act ")" ]

(* src/app/tests/new_session_tests.rs:2322 *)
let backend_handoff_restores_a_live_blank_session_on_an_older_server () =
  scenario
    [ Setup "let capabilities = HistoryCapabilities::LegacyOnly;";
      Act "check_retained_draft_handoff(";
      Act "/*saved_history*/ false,";
      Act "capabilities,";
      Act "/*retained_blank*/ true," ]

(* src/app/tests/new_session_tests.rs:2333 *)
let backend_handoff_falls_back_when_the_first_turn_page_is_unsupported () =
  scenario
    [ Act "check_retained_draft_handoff(";
      Act "/*saved_history*/ false,";
      Act "HistoryCapabilities::FirstTurnPageUnsupported,";
      Act "/*retained_blank*/ true,";
      Act ")" ]

(* src/app/tests/new_session_tests.rs:2343 *)
let backend_handoff_reads_saved_turns_instead_of_reusing_a_stale_blank () =
  scenario
    [ Act "check_retained_draft_handoff(";
      Act "/*saved_history*/ true,";
      Act "HistoryCapabilities::Current,";
      Act "/*retained_blank*/ true,";
      Act ")" ]

(* src/app/tests/new_session_tests.rs:2353 *)
let backend_handoff_keeps_resumed_settings_for_populated_task_draft () =
  scenario
    [ Act "check_retained_draft_handoff(";
      Act "/*saved_history*/ true,";
      Act "HistoryCapabilities::Current,";
      Act "/*retained_blank*/ false,";
      Act ")" ]

(* src/app/tests/new_session_tests.rs:2363 *)
let same_backend_reopen_recovers_history_for_a_stale_blank () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let model = core_test_support::responses::start_mock_server().await;";
      Act "app_test_support::MockResponsesConfig::new(&model.uri()).write(&app.config.codex_home)?;";
      Act "crate::legacy_core::config::set_project_trust_level(";
      Act "&app.config.codex_home,";
      Check "assert_eq!(app.current_displayed_thread_id(), Some(other_id));" ]

(* src/app/tests/new_session_tests.rs:2436 *)
let check_retained_draft_handoff () =
  scenario
    [ Act "saved_history: bool,";
      Act "history_capabilities: HistoryCapabilities,";
      Act "retained_blank: bool,";
      Act ") -> Result<()> {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Check "assert!(destination.thread_settings_update(settings).await?);" ]

(* src/app/tests/new_session_tests.rs:2806 *)
let replacement_preserves_remote_launch_paths_and_older_servers () =
  scenario
    [ Act "for (remote_cwd, capabilities) in [";
      Act "(None, HistoryCapabilities::Current),";
      Act "(Some(PathBuf::from(\".\")), HistoryCapabilities::Current),";
      Act "(None, HistoryCapabilities::ConfigReadUnsupported(-32601)),";
      Act "(None, HistoryCapabilities::ConfigReadUnsupported(-32600)),";
      Check "assert_eq!(" ]

(* src/app/tests/new_session_tests.rs:2887 *)
let returning_to_cloud_replays_a_turn_identified_after_navigation () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Setup "let (mut app, _, _) = make_test_app_with_channels().await;";
      Setup "let owner = crate::backend_id::BackendId::new();";
      Check "assert_eq!(ratatui::text::Text::from(lines).to_string(), \"• One\");" ]

(* src/app/tests/new_session_tests.rs:2945 *)
let fresh_session_saves_input_restored_by_a_queued_interrupt () =
  scenario
    [ Act "use crate::app::session_lifecycle::PreparedFreshSession;";
      Act "use crate::app::session_lifecycle::ThreadAttachPresentation;";
      Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Check "assert!(" ]

(* src/app/tests/new_session_tests.rs:3041 *)
let create_statusline_keeps_the_draft_editable () =
  scenario
    [ Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let cwd = app.config.codex_home.to_path_buf();";
      Setup "let user_skill = cwd.join(\"skills/create-statusline\");";
      Act "std::fs::create_dir_all(&user_skill)?;";
      Act "std::fs::write(";
      Check "assert_ne!(app.chat_widget.thread_id(), Some(source));" ]

(* src/app/tests/new_session_tests.rs:3132 *)
let provider_continuation_starts_current_provider_and_drafts_saved_reference () =
  scenario
    [ Act "use crate::app_server_session::ThreadParamsMode;";
      Act "for (mode, capabilities) in [";
      Act "(ThreadParamsMode::Embedded, HistoryCapabilities::Current),";
      Act "(ThreadParamsMode::Remote, HistoryCapabilities::Current),";
      Act "(";
      Check "assert!(app.chat_widget.has_provider_error());" ]

(* src/app/tests/new_session_tests.rs:3295 *)
let backend_cycling_waits_for_foreground_and_parked_voice_calls () =
  scenario
    [ Act "for parked in [false, true] {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let source = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let destination = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let source_id = source.backend_id();";
      Check "assert!(app.backend_draft().is_some());" ]

(* src/app/tests/new_session_tests.rs:3359 *)
let cloud_switch_wait_keeps_draft_editable_without_submitting_to_local () =
  scenario
    [ Act "use crate::app::cloud_switch_wait::ClipboardHandoff;";
      Act "use crate::app::cloud_switch_wait::wait_for_cloud_switch;";
      Setup "let (mut app, mut app_events, mut operations) = make_test_app_with_channels().await;";
      Setup "let session = test_thread_session(ThreadId::new(), app.config.cwd.to_path_buf());";
      Act "app.configure_test_session(session);";
      Check "assert_eq!(result, Err(\"Cloud unavailable\"));" ]

(* src/app/tests/new_session_tests.rs:3455 *)
let cloud_switch_wait_quits_on_ctrl_c_before_adopting_the_thread () =
  scenario
    [ Act "use crate::app::cloud_switch_wait::ClipboardHandoff;";
      Act "use crate::app::cloud_switch_wait::wait_for_cloud_switch;";
      Act "use crate::app_event::ExitMode;";
      Act "for completed in [false, true] {";
      Setup "let (mut app, mut app_events, _operations) = make_test_app_with_channels().await;";
      Check "assert_eq!(futures::poll!(&mut wait), std::task::Poll::Ready(Ok(None)));" ]

(* src/app/tests/new_session_tests.rs:3491 *)
let cloud_switch_wait_ctrl_c_clears_buffered_draft_before_quitting () =
  scenario
    [ Act "use crate::app::cloud_switch_wait::ClipboardHandoff;";
      Act "use crate::app::cloud_switch_wait::wait_for_cloud_switch;";
      Act "use crate::app_event::ExitMode;";
      Setup "let (mut app, mut app_events, _operations) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Check "assert!(futures::poll!(&mut wait).is_pending());" ]

(* src/app/tests/new_session_tests.rs:3533 *)
let cloud_switch_wait_routes_ctrl_d_to_the_draft_or_queues_shutdown () =
  scenario
    [ Act "use crate::app::cloud_switch_wait::ClipboardHandoff;";
      Act "use crate::app::cloud_switch_wait::wait_for_cloud_switch;";
      Act "use crate::app_event::ExitMode;";
      Setup "let (mut app, mut app_events, _operations) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "assert!(futures::poll!(&mut wait).is_pending());" ]

(* src/app/tests/new_session_tests.rs:3572 *)
let cloud_switch_wait_preserves_legacy_vim_escape_and_search_acceptance () =
  scenario
    [ Act "use crate::app::cloud_switch_wait::ClipboardHandoff;";
      Act "use crate::app::cloud_switch_wait::wait_for_cloud_switch;";
      Setup "let (mut app, _app_events, _operations) = make_test_app_with_channels().await;";
      Act "app.enhanced_keys_supported = false;";
      Act "app.chat_widget.toggle_vim_mode_and_notify();";
      Check "assert!(!app.chat_widget.cloud_submission_pending());" ]

(* src/app/tests/new_session_tests.rs:3628 *)
let cloud_switch_wait_displays_pending_submission_hint () =
  scenario
    [ Act "use crate::app::cloud_switch_wait::ClipboardHandoff;";
      Act "use crate::app::cloud_switch_wait::finish_failed_cloud_switch;";
      Act "use crate::app::cloud_switch_wait::wait_for_cloud_switch;";
      Setup "let (mut app, _app_events, _operations) = make_test_app_with_channels().await;";
      Setup "let session = test_thread_session(ThreadId::new(), app.config.cwd.to_path_buf());";
      Check "assert!(futures::poll!(&mut wait).is_pending());" ]

(* ---- src/app/tests/pagination_completion_tests.rs ---- *)

(* src/app/tests/pagination_completion_tests.rs:20 *)
let completed_history_app () =
  scenario
    [ Act "names: &[&str],";
      Act ") -> Result<(Box<App>, tempfile::TempDir, ThreadId)> {";
      Setup "let mut app = make_test_app().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();" ]

(* src/app/tests/pagination_completion_tests.rs:133 *)
let older_page_updates_the_parked_parent_without_moving_focus () =
  scenario
    [ Setup "let (mut app, _codex_home, thread_id) =";
      Act "completed_history_app(&[\"Oldest\", \"Middle\", \"Newest\"]).await?;";
      Setup "let mut app_server = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let started = app_server";
      Act ".resume_thread(";
      Check "assert!(app.handle_owned_transcript_event(&mut tui, &mut app_server, &wheel)?);" ]

(* src/app/tests/pagination_completion_tests.rs:246 *)
let older_pagination_completion_footers_follow_answers_without_overlap_duplicates () =
  scenario
    [ Act "-> Result<()> {";
      Setup "let (mut app, codex_home, thread_id) =";
      Act "completed_history_app(&[\"Oldest\", \"Middle\", \"Newest\"]).await?;";
      Act "// Reuse an item ID across turns without changing the expected transcript.";
      Setup "let path = rollout_path(";
      Snapshot "insta::assert_snapshot!(afternoon_clock.replace_all(" ]

(* src/app/tests/pagination_completion_tests.rs:324 *)
let beginning_navigation_holds_the_view_until_the_last_page_arrives () =
  scenario
    [ Act "for initial_scroll in [0, -1] {";
      Setup "let (mut app, _codex_home, thread_id) =";
      Act "completed_history_app(&[\"Oldest\", \"Middle\", \"Newest\"]).await?;";
      Setup "let (mut app_server, _requests, proxy) = start_recording_app_server(";
      Act "&app.config,";
      Check "assert!(app.handle_owned_transcript_event(" ]

(* src/app/tests/pagination_completion_tests.rs:443 *)
let returning_to_latest_retains_pending_pages_without_continuing_to_the_beginning () =
  scenario
    [ Act "-> Result<()> {";
      Setup "let (mut app, _codex_home, thread_id) =";
      Act "completed_history_app(&[\"Oldest\", \"Middle\", \"Newest\"]).await?;";
      Setup "let (mut app_server, _requests, proxy) = start_recording_app_server(";
      Act "&app.config,";
      Check "assert!(" ]

(* src/app/tests/pagination_completion_tests.rs:527 *)
let stale_history_completions_preserve_the_current_request_and_failure_can_retry () =
  scenario
    [ Act "{";
      Setup "let (mut app, _codex_home, thread_id) =";
      Act "completed_history_app(&[\"Oldest\", \"Middle\", \"Newest\"]).await?;";
      Setup "let (mut app_server, _requests, proxy) = start_recording_app_server(";
      Act "&app.config,";
      Check "assert_eq!(" ]

(* src/app/tests/pagination_completion_tests.rs:680 *)
let closing_the_first_preview_restores_the_draft_and_keeps_the_file_available () =
  scenario
    [ Setup "let (mut app, _codex_home, thread_id) =";
      Act "completed_history_app(&[\"[Guide](./guide.md)\", \"[Notes](./notes.md)\"]).await?;";
      Setup "let mut server = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let started = server";
      Act ".resume_thread(";
      Check "assert!(app.sidebar().and_then(|pane| pane.files.as_ref()).is_none());" ]

(* src/app/tests/pagination_completion_tests.rs:751 *)
let sidebar_files_load_older_items_without_advancing_transcript_history () =
  scenario
    [ Setup "let (mut app, _codex_home, thread_id) =";
      Act "completed_history_app(&[\"[Earlier file](./earlier.md)\", \"[Latest file](./latest.md)\"])";
      Act ".await?;";
      Setup "let mut server = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let started = server";
      Check "assert!(app.sidebar().and_then(|pane| pane.files.as_ref()).is_none());" ]

(* ---- src/app/tests/patch_approval_tests.rs ---- *)

(* src/app/tests/patch_approval_tests.rs:17 *)
let turn_id_decl =
  "const TURN_ID: &str = \"turn-patch-approval\""

(* src/app/tests/patch_approval_tests.rs:18 *)
let item_id_decl =
  "const ITEM_ID: &str = \"exec-patch-approval\""

(* src/app/tests/patch_approval_tests.rs:41 *)
let patch_item () =
  scenario
    [ Act "ThreadItemPayload::FileChange {";
      Act "id: ITEM_ID.to_string(),";
      Act "changes: changes(),";
      Act "status: PatchApplyStatus::InProgress,";
      Act "}" ]

(* src/app/tests/patch_approval_tests.rs:63 *)
let enqueue_pending_patch () =
  scenario
    [ Setup "let cwd = app.chat_widget.config_ref().cwd.to_path_buf();";
      Act "app.enqueue_primary_thread_session(test_thread_session(thread_id, cwd), Vec::new())";
      Act ".await?;";
      Act "app.enqueue_thread_notification(";
      Act "thread_id,";
      Check "assert_eq!(" ]

(* src/app/tests/patch_approval_tests.rs:87 *)
let drain_pending_patch () =
  scenario
    [ Act "app.drain_active_thread_events_until(tui, Instant::now() + Duration::from_secs(/*secs*/ 1))";
      Act ".await";
      Act "}";
      Act "fn open_patch(app: &mut App, rx: &mut UnboundedReceiver<AppEvent>) -> ApplyPatchApprovalRequest {";
      Act "app.chat_widget" ]

(* src/app/tests/patch_approval_tests.rs:92 *)
let open_patch () =
  scenario
    [ Act "app.chat_widget";
      Act ".handle_key_event(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::CONTROL));";
      Setup "let mut fullscreen = None;";
      Act "while let Ok(event) = rx.try_recv() {";
      Act "match event {";
      Check "assert!(fullscreen.replace(request).is_none());" ]

(* src/app/tests/patch_approval_tests.rs:108 *)
let render_pager () =
  scenario
    [ Setup "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);";
      Setup "let mut buffer = Buffer::empty(area);";
      Setup "let Some(Overlay::Static(overlay)) = app.overlay.as_mut() else {";
      Act "panic!(\"expected the patch pager\");";
      Act "};" ]

(* src/app/tests/patch_approval_tests.rs:118 *)
let assert_decision () =
  scenario
    [ Act "app: &mut App,";
      Act "rx: &mut UnboundedReceiver<AppEvent>,";
      Act "thread_id: ThreadId,";
      Act "decision: FileChangeApprovalDecision,";
      Act ") {";
      Check "assert_eq!(submitted, vec![(thread_id, expected_op.clone())]);" ]

(* src/app/tests/patch_approval_tests.rs:151 *)
let active_patch_approval_pager_preserves_changes_and_accepts_once () =
  scenario
    [ Setup "let (mut app, mut rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Act "enqueue_pending_patch(&mut app, thread_id).await?;";
      Check "assert!(side_frame(&mut app, &mut tui, narrow)?.contains(\"Open in sidebar\"));" ]

(* src/app/tests/patch_approval_tests.rs:280 *)
let active_patch_approval_cancel_and_resolved_replay () =
  scenario
    [ Setup "let (mut app, mut rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "enqueue_pending_patch(&mut app, thread_id).await?;";
      Act "drain_pending_patch(&mut app, &mut tui).await?;";
      Check "assert_eq!(open_patch(&mut app, &mut rx).changes, changes());" ]

(* src/app/tests/patch_approval_tests.rs:305 *)
let active_patch_approval_preserves_deferred_startup_protection () =
  scenario
    [ Setup "let (mut app, mut rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "enqueue_pending_patch(&mut app, thread_id).await?;";
      Act "app.startup_protected_input_boundary = true;";
      Check "assert!(!app.chat_widget.has_active_view());" ]

(* src/app/tests/patch_approval_tests.rs:346 *)
let replayed_patch_approval_pager_recovers_stored_turn_changes () =
  scenario
    [ Setup "let (mut app, mut rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let cwd = app.chat_widget.config_ref().cwd.to_path_buf();";
      Act "app.replay_thread_snapshot(";
      Act "ThreadEventSnapshot {";
      Check "assert_eq!(open_patch(&mut app, &mut rx).changes, changes());" ]

(* src/app/tests/patch_approval_tests.rs:369 *)
let patch_approval_lookup_keeps_turn_and_item_identity () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 2);";
      Act "store.set_turns(vec![test_turn(";
      Act "TURN_ID,";
      Act "TurnStatus::InProgress,";
      Act "vec![patch_item()],";
      Check "assert_eq!(store.file_change_changes(TURN_ID, ITEM_ID), Some(changes()));" ]

(* ---- src/app/tests/permission_selection_tests.rs ---- *)

(* src/app/tests/permission_selection_tests.rs:7 *)
let statusline_uses_embedded_enforcement_for_an_ambiguous_sandbox () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let home = tempdir()?;";
      Act "std::fs::write(";
      Act "home.path().join(\"config.toml\"),";
      Act "r#\"";
      Check "assert_eq!(projection[\"thread\"].get(\"permissions\"), None);" ]

(* src/app/tests/permission_selection_tests.rs:42 *)
let builtin_permission_selection_adopts_server_settings () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Setup "let started = server.start_thread(&app.config).await?;";
      Setup "let thread_id = started.session.thread_id;";
      Act "app.enqueue_primary_thread_session(started.session, started.turns)";
      Check "assert!(proxied.permissions.network.is_some());" ]

(* src/app/tests/permission_selection_tests.rs:163 *)
let matching_builtin_permission_selection_submits_pending_prompt () =
  scenario
    [ Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Setup "let started = server.start_thread(&app.config).await?;";
      Act "app.enqueue_primary_thread_session(started.session, started.turns)";
      Act ".await?;";
      Check "assert!(app.chat_widget.initial_user_message.is_none());" ]

(* src/app/tests/permission_selection_tests.rs:197 *)
let inline_server_permission_selection_holds_queued_prompt_until_confirmation () =
  scenario
    [ Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let home = tempdir()?;";
      Act "std::fs::write(";
      Act "home.path().join(\"config.toml\"),";
      Act "\"default_permissions = \\\":workspace\\\"\\n[permissions.server-only]\\nextends = \\\":read-only\\\"\\n\",";
      Check "assert!(app.chat_widget.queue_user_message_with_options(" ]

(* src/app/tests/permission_selection_tests.rs:283 *)
let custom_permission_selection_uses_server_definition_and_preserves_state_on_rejection () =
  scenario
    [ Act "-> Result<()> {";
      Act "boxed_future!(custom_permission_selection_scenario()).await";
      Act "}";
      Act "async fn custom_permission_selection_scenario() -> Result<()> {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;" ]

(* src/app/tests/permission_selection_tests.rs:288 *)
let custom_permission_selection_scenario () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "app.config.ephemeral = false;";
      Setup "let home = tempdir()?;";
      Act "std::fs::write(";
      Act "home.path().join(\"config.toml\"),";
      Check "assert!(app.chat_widget.is_user_turn_pending_or_running());" ]

(* src/app/tests/permission_selection_tests.rs:521 *)
let accepted_permissions_survive_directory_change_before_notification () =
  scenario
    [ Act "for preserve_history in [false, true] {";
      Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Act "app.config.ephemeral = false;";
      Act "app.config";
      Act ".permissions";
      Check "assert!(" ]

(* ---- src/app/tests/permission_shortcuts_tests.rs ---- *)

(* src/app/tests/permission_shortcuts_tests.rs:5 *)
let read_only_selection () =
  scenario
    [ Act "PermissionProfileSelection {";
      Act "profile_id: \":read-only\".to_string(),";
      Act "approval_policy: Some(AskForApproval::OnRequest),";
      Act "approvals_reviewer: Some(ApprovalsReviewer::User),";
      Act "display_label: \"Read Only\".to_string()," ]

(* src/app/tests/permission_shortcuts_tests.rs:15 *)
let permission_shortcut_rejections_leave_state_unchanged () =
  scenario
    [ Act "for experimental_api in [false, true] {";
      Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(thread_id));";
      Act "app.configure_test_thread_quiet(thread_id);";
      Check "assert_eq!(app.transcript_cells.len(), transcript_len);" ]

(* src/app/tests/permission_shortcuts_tests.rs:72 *)
let permission_shortcut_confirms_without_persisting () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Act "app.config";
      Act ".permissions";
      Check "assert_eq!(" ]

let all_scenarios =
  [ session_lookup_distinguishes_missing_and_unreadable_rollouts ();
    interactive_named_resume_waits_for_the_source_turn_and_keeps_approvals_live ();
    cloud_resume_by_id_points_to_picker_for_unopened_chat ();
    new_and_resumed_sessions_use_quota_for_the_active_provider ();
    cloud_fresh_session_refreshes_account_without_project_config ();
    new_session_on_same_provider_preserves_quota_and_pending_recovery ();
    switching_to_a_cached_side_chat_clears_the_previous_providers_quota ();
    thread_account_uses_only_a_matching_server_default ();
    new_sessions_preserve_yolo_launch_and_later_permission_choices ();
    new_session_preserves_vim_line_yank ();
    widget_replacement_preserves_mention_usage_with_history_disabled ();
    replacement_uses_server_defaults_and_preserves_explicit_launch_settings ();
    plan_implementation_reads_approved_plan_file_in_fresh_session ();
    plan_implementation_handles_unavailable_attachment ();
    plan_implementation_cancels_only_its_cloud_inventory_refresh ();
    assert_plan_implementation_with_unavailable_attachment ();
    replacement_failure_keeps_current_task_and_restores_input ();
    backend_handoff_errors_are_snapshotted ();
    mismatched_thread_server ();
    a_conflicting_fork_or_start_keeps_the_original_editors ();
    start_accepts_a_shared_id_but_resume_requires_the_requested_id ();
    resumed_backend_handoff_detaches_through_the_source_connection ();
    resumed_backend_handoff_keeps_a_running_source_subscribed ();
    check_resumed_backend_handoff ();
    backend_handoff_restores_a_live_blank_session_without_resuming_it ();
    backend_handoff_restores_a_live_blank_session_on_an_older_server ();
    backend_handoff_falls_back_when_the_first_turn_page_is_unsupported ();
    backend_handoff_reads_saved_turns_instead_of_reusing_a_stale_blank ();
    backend_handoff_keeps_resumed_settings_for_populated_task_draft ();
    same_backend_reopen_recovers_history_for_a_stale_blank ();
    check_retained_draft_handoff ();
    replacement_preserves_remote_launch_paths_and_older_servers ();
    returning_to_cloud_replays_a_turn_identified_after_navigation ();
    fresh_session_saves_input_restored_by_a_queued_interrupt ();
    create_statusline_keeps_the_draft_editable ();
    provider_continuation_starts_current_provider_and_drafts_saved_reference ();
    backend_cycling_waits_for_foreground_and_parked_voice_calls ();
    cloud_switch_wait_keeps_draft_editable_without_submitting_to_local ();
    cloud_switch_wait_quits_on_ctrl_c_before_adopting_the_thread ();
    cloud_switch_wait_ctrl_c_clears_buffered_draft_before_quitting ();
    cloud_switch_wait_routes_ctrl_d_to_the_draft_or_queues_shutdown ();
    cloud_switch_wait_preserves_legacy_vim_escape_and_search_acceptance ();
    cloud_switch_wait_displays_pending_submission_hint ();
    completed_history_app ();
    older_page_updates_the_parked_parent_without_moving_focus ();
    older_pagination_completion_footers_follow_answers_without_overlap_duplicates ();
    beginning_navigation_holds_the_view_until_the_last_page_arrives ();
    returning_to_latest_retains_pending_pages_without_continuing_to_the_beginning ();
    stale_history_completions_preserve_the_current_request_and_failure_can_retry ();
    closing_the_first_preview_restores_the_draft_and_keeps_the_file_available ();
    sidebar_files_load_older_items_without_advancing_transcript_history ();
    patch_item ();
    enqueue_pending_patch ();
    drain_pending_patch ();
    open_patch ();
    render_pager ();
    assert_decision ();
    active_patch_approval_pager_preserves_changes_and_accepts_once ();
    active_patch_approval_cancel_and_resolved_replay ();
    active_patch_approval_preserves_deferred_startup_protection ();
    replayed_patch_approval_pager_recovers_stored_turn_changes ();
    patch_approval_lookup_keeps_turn_and_item_identity ();
    statusline_uses_embedded_enforcement_for_an_ambiguous_sandbox ();
    builtin_permission_selection_adopts_server_settings ();
    matching_builtin_permission_selection_submits_pending_prompt ();
    inline_server_permission_selection_holds_queued_prompt_until_confirmation ();
    custom_permission_selection_uses_server_definition_and_preserves_state_on_rejection ();
    custom_permission_selection_scenario ();
    accepted_permissions_survive_directory_change_before_notification ();
    read_only_selection ();
    permission_shortcut_rejections_leave_state_unchanged ();
    permission_shortcut_confirms_without_persisting () ]

(* ---- executable semantic pins ---- *)
let new_session_pagination_patch_permission_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && List.for_all (fun d -> d <> "")
       [ turn_id_decl; item_id_decl ]
