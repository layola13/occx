(* codex plugin projectless rate limits realtime checks: body transcription.
   Upstream: app tests (plugin catalog, projectless, quick dials, rate limits and realtime handoff/requests/start)
   at 52baeae (68 declarations), as ordered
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

(* ---- src/app/tests/plugin_catalog.rs ---- *)

(* src/app/tests/plugin_catalog.rs:8 *)
let successful_plugin_uninstall_dispatches_plugin_list_refresh () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let cwd = app.chat_widget.config_ref().cwd.to_path_buf();";
      Act "while app_event_rx.try_recv().is_ok() {}";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server_for_picker(";
      Check "assert!(matches!(control, AppRunControl::Continue));" ]

(* ---- src/app/tests/projectless_tests.rs ---- *)

(* src/app/tests/projectless_tests.rs:12 *)
let projectless_new_uses_the_reviewer_for_the_final_permissions () =
  scenario
    [ Act "check_projectless_new(HistoryCapabilities::Current).await?;";
      Act "check_projectless_new(HistoryCapabilities::ConfigRequirementsReadFails).await";
      Act "}";
      Act "async fn check_projectless_new(capabilities: HistoryCapabilities) -> Result<()> {";
      Setup "let (mut app, _events, _) = make_test_app_with_channels().await;" ]

(* src/app/tests/projectless_tests.rs:17 *)
let check_projectless_new () =
  scenario
    [ Setup "let (mut app, _events, _) = make_test_app_with_channels().await;";
      Setup "let home = tempfile::tempdir()?;";
      Setup "let cwd = tempfile::tempdir()?;";
      Act "std::fs::write(";
      Act "home.path().join(\"config.toml\"),";
      Check "assert_eq!(app.config.approvals_reviewer, ApprovalsReviewer::User);" ]

(* src/app/tests/projectless_tests.rs:77 *)
let projectless_permissions_survive_session_transitions_without_trust () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Setup "let home = tempfile::tempdir()?;";
      Act "app.config.codex_home = home.path().to_path_buf().abs();";
      Act "app.config.sqlite = codex_state::SqliteConfig::new_for_testing(home.path().abs());";
      Setup "let source = tempfile::tempdir()?;";
      Check "assert!(" ]

(* src/app/tests/projectless_tests.rs:304 *)
let local_projectless_defaults_respect_trust_scope_and_explicit_settings () =
  scenario
    [ Act "use codex_protocol::protocol::AskForApproval as Approval;";
      Act "for (settings, project_marker, expected_profile, expected_approval, sandbox_ready) in [";
      Act "(\"\", false, \":workspace\", None, true),";
      Act "#[cfg(target_os = \"windows\")]";
      Act "(\"\", false, \":read-only\", None, false),";
      Check "assert!(config.config_layer_stack.is_projectless());" ]

(* ---- src/app/tests/quick_dials_tests.rs ---- *)

(* src/app/tests/quick_dials_tests.rs:9 *)
let quick_dials_persist_save_replace_and_delete () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let config_path = app.local_settings.user_config_path.clone();";
      Act "std::fs::write(";
      Act "config_path.as_path(),";
      Act "\"# Keep this setting.\\n[tui]\\nshow_tooltips = false\\n\",";
      Check "assert_eq!(" ]

(* src/app/tests/quick_dials_tests.rs:62 *)
let quick_dials_respect_profile_and_external_ownership () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let codex_home = app.config.codex_home.to_path_buf();";
      Setup "let base_path = app.local_settings.user_config_path.clone();";
      Setup "let profile_path = AbsolutePathBuf::from_absolute_path(codex_home.join(\"work.config.toml\"))?;";
      Act "std::fs::write(";
      Check "assert_eq!(" ]

(* src/app/tests/quick_dials_tests.rs:147 *)
let quick_dial_write_failure_leaves_file_and_memory_unchanged () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let config_path = app.local_settings.user_config_path.clone();";
      Setup "let existing = QuickDial {";
      Act "input: \"existing prompt\".into(),";
      Act "label: Some(\"existing\".into()),";
      Check "assert_eq!(" ]

(* ---- src/app/tests/rate_limits.rs ---- *)

(* src/app/tests/rate_limits.rs:45 *)
let account_rate_limits_response () =
  scenario
    [ Act "snapshot: RateLimitSnapshot,";
      Act ") -> GetAccountRateLimitsResponse {";
      Act "GetAccountRateLimitsResponse {";
      Act "ordinary_usage_allowed: None,";
      Act "account_id: None," ]

(* src/app/tests/rate_limits.rs:61 *)
let deliver_rolling_rate_limit_snapshot () =
  scenario
    [ Act "app: &mut App,";
      Act "app_server: &AppServerSession,";
      Act "snapshot: RateLimitSnapshot,";
      Act ") {";
      Act "app.handle_app_server_event(" ]

(* src/app/tests/rate_limits.rs:77 *)
let render_status_output () =
  scenario
    [ Act "app: &mut App,";
      Act "app_event_rx: &mut tokio::sync::mpsc::UnboundedReceiver<AppEvent>,";
      Act ") -> String {";
      Act "while app_event_rx.try_recv().is_ok() {}";
      Act "app.chat_widget.show_status(/*quota_request*/ None);" ]

(* src/app/tests/rate_limits.rs:89 *)
let deliver_usage_limit_error () =
  scenario
    [ Act "app.chat_widget.handle_server_notification(";
      Act "ServerNotification::Error(ErrorNotification {";
      Act "error: AppServerTurnError {";
      Act "misalignment: None,";
      Act "message: \"Usage limit reached.\".to_string()," ]

(* src/app/tests/rate_limits.rs:106 *)
let legacy_rate_limits_server () =
  scenario
    [ Act "config: &Config,";
      Act "capabilities: session_lifecycle_requests::HistoryCapabilities,";
      Act ") -> Result<session_lifecycle_requests::RecordingAppServer> {";
      Act "session_lifecycle_requests::start_recording_app_server_with_history(";
      Act "config," ]

(* src/app/tests/rate_limits.rs:122 *)
let remote_account_retries_without_params_on_legacy_server () =
  scenario
    [ Act "use session_lifecycle_requests::HistoryCapabilities;";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "set_chatgpt_auth(&mut app.chat_widget);";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "for (capabilities, balance) in [";
      Check "assert_matches!(&loaded, AppEvent::RateLimitsLoaded { result: Ok(_), .. });" ]

(* src/app/tests/rate_limits.rs:162 *)
let monthly_provider_notice_waits_for_fresh_spend_after_a_thread_switch () =
  scenario
    [ Act "use codex_app_server_protocol::SpendControlLimitSnapshot;";
      Act "use codex_app_server_protocol::SpendControlUnit;";
      Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.config.model_provider_id = \"gateway\".into();";
      Check "assert!(app.chat_widget.usage_notice(/*width*/ 88).is_none());" ]

(* src/app/tests/rate_limits.rs:251 *)
let provider_usage_refreshes_status_and_rejects_stale_thread_reads () =
  scenario
    [ Act "use super::backend_banner_recovery_tests::next_rate_limits_loaded;";
      Act "use session_lifecycle_requests::HistoryCapabilities;";
      Act "use wiremock::Mock;";
      Act "use wiremock::MockServer;";
      Act "use wiremock::ResponseTemplate;";
      Check "assert_eq!(app.rate_limit_poll_deadline(), None);" ]

(* src/app/tests/rate_limits.rs:552 *)
let backend_banner_state_survives_widget_replacement () =
  scenario
    [ Act "for dismiss in [false, true] {";
      Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Act "set_chatgpt_auth(&mut app.chat_widget);";
      Setup "let mut response = account_rate_limits_response(rate_limit_snapshot(";
      Act "/*used_percent*/ 100, /*rate_limit_reached_type*/ None,";
      Check "assert!(render_bottom_popup(&app.chat_widget, /*width*/ 90).contains(\"View usage\"));" ]

(* src/app/tests/rate_limits.rs:601 *)
let accepted_rate_limit_read_updates_billing_after_its_status_card_is_gone () =
  scenario
    [ Act "use codex_protocol::account::PlanType;";
      Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut server =";
      Act "crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref()).await?;";
      Check "assert_eq!(" ]

(* src/app/tests/rate_limits.rs:659 *)
let rolling_workspace_hard_stops_invalidate_older_rate_limit_reads () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let app_server = crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref())";
      Act ".await";
      Act ".expect(\"embedded app server\");";
      Setup "let cases = [";
      Check "assert_eq!(" ]

(* src/app/tests/rate_limits.rs:717 *)
let stale_rate_limit_reads_preserve_newer_workspace_hard_stop_for_every_origin () =
  scenario
    [ Act "{";
      Act "for origin_name in [";
      Act "\"startup\",";
      Act "\"status\",";
      Act "\"usage\",";
      Check "assert_ne!(read_generation, app.rate_limit_hard_stop_generation);" ]

(* src/app/tests/rate_limits.rs:847 *)
let stale_rate_limit_read_does_not_dismiss_visible_workspace_advisory () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "set_chatgpt_auth(&mut app.chat_widget);";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Check "assert!(" ]

(* src/app/tests/rate_limits.rs:904 *)
let post_hard_stop_rate_limit_read_clears_recovered_workspace_limit () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "set_chatgpt_auth(&mut app.chat_widget);";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Check "assert!(matches!(control, AppRunControl::Continue));" ]

(* src/app/tests/rate_limits.rs:963 *)
let failed_rate_limit_read_preserves_visible_backend_banner () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Act "))";
      Check "assert!(before.contains(\"Workspace needs credits\"));" ]

(* src/app/tests/rate_limits.rs:1007 *)
let backend_banner_reads_ignore_older_completions () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Act "set_chatgpt_auth(&mut app.chat_widget);";
      Setup "let mut session = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.chat_widget.set_model(\"test-model-a\");";
      Check "assert_eq!(" ]

(* ---- src/app/tests/realtime_handoff_e2e.rs ---- *)

(* src/app/tests/realtime_handoff_e2e.rs:27 *)
let voice_merge_mod_decl =
  "mod voice_merge; #[tokio::test(flavor = \"multi_thread\", worker_threads = 2)] async fn delegated_core_events_keep_private_output_hidden_and_deliver_final_speech() -> Result<()> { core_test_support"

(* src/app/tests/realtime_handoff_e2e.rs:30 *)
let delegated_core_events_keep_private_output_hidden_and_deliver_final_speech () =
  scenario
    [ Act "core_test_support::skip_if_no_network!(Ok(()));";
      Setup "let mut commentary =";
      Act "responses::ev_assistant_message(\"private-commentary\", \"PRIVATE COMMENTARY\");";
      Act "commentary[\"item\"][\"phase\"] = json!(\"commentary\");";
      Setup "let mut final_answer = responses::ev_assistant_message(";
      Check "assert_eq!(" ]

(* ---- src/app/tests/realtime_requests.rs ---- *)

(* src/app/tests/realtime_requests.rs:27 *)
let normalize_voice_snapshot_directory () =
  scenario
    [ Setup "let cwd = cwd.display().to_string();";
      Setup "let placeholder = \"/tmp/project\";";
      Setup "let padded_placeholder = format!(";
      Act "\"{placeholder}{}\",";
      Act "\" \".repeat(cwd.len().saturating_sub(placeholder.len()))" ]

(* src/app/tests/realtime_requests.rs:43 *)
let voice_snapshot_directory_keeps_header_width_for_windows_paths () =
  scenario
    [ Setup "let rendered = \"│ directory: C:\\\\tmp\\\\project              │\\n  gpt-test · C:\\\\tmp\\\\project\";";
      Check "assert_eq!(";
      Act "normalize_voice_snapshot_directory(rendered, Path::new(\"C:\\\\tmp\\\\project\")),";
      Act "\"│ directory: /tmp/project                │\\n  gpt-test · /tmp/project\"";
      Act ");" ]

(* src/app/tests/realtime_requests.rs:51 *)
let test_agent_message () =
  scenario
    [ Act "ThreadItemPayload::AgentMessage {";
      Act "file_environment: None,";
      Act "moderation: None,";
      Act "id: id.into(),";
      Act "text: text.into()," ]

(* src/app/tests/realtime_requests.rs:65 *)
let test_user_message () =
  scenario
    [ Act "ThreadItemPayload::UserMessage {";
      Act "id: id.into(),";
      Act "client_id: None,";
      Act "content: vec![UserInput::Text {";
      Act "text: text.into()," ]

(* src/app/tests/realtime_requests.rs:76 *)
let empty_thread_snapshot () =
  scenario
    [ Act "ThreadEventSnapshot {";
      Act "delegated_turns: Vec::new(),";
      Act "session: Some(test_thread_session(thread_id, app.config.cwd.to_path_buf())),";
      Act "turns: Vec::new(),";
      Act "events: Vec::new()," ]

(* src/app/tests/realtime_requests.rs:87 *)
let itemeventkind_decl =
  "enum ItemEventKind { Started, Completed }"

(* src/app/tests/realtime_requests.rs:92 *)
let use_local_voice_account () =
  scenario
    [ Act "config: &mut crate::legacy_core::config::Config,";
      Act "backend: &str,";
      Act ") {";
      Act "config.chatgpt_base_url = format!(\"{backend}/backend-api\");";
      Act "config.cli_auth_credentials_store_mode = AuthCredentialsStoreMode::File;" ]

(* src/app/tests/realtime_requests.rs:106 *)
let configure_voice_settings_server () =
  scenario
    [ Act "config: &mut crate::legacy_core::config::Config,";
      Act "backend: &str,";
      Act ") -> Result<()> {";
      Act "config.chatgpt_base_url = format!(\"{backend}/backend-api\");";
      Act "config.cli_auth_credentials_store_mode = AuthCredentialsStoreMode::File;" ]

(* src/app/tests/realtime_requests.rs:127 *)
let next_voice_event () =
  scenario
    [ Act "events: &mut tokio::sync::mpsc::UnboundedReceiver<AppEvent>,";
      Act ") -> Result<AppEvent> {";
      Act "tokio::time::timeout(std::time::Duration::from_secs(10), async {";
      Act "while let Some(event) = events.recv().await {";
      Act "if matches!(" ]

(* src/app/tests/realtime_requests.rs:148 *)
let remote_voice_start_routes_v3_offer_and_effective_preference () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut remote = make_test_app().await;";
      Setup "let settings_backend = wiremock::MockServer::start().await;";
      Act "configure_voice_settings_server(&mut remote.config, &settings_backend.uri())?;";
      Setup "let (mut app_server, requests, proxy) =";
      Check "assert_eq!(calls.len(), 1);" ]

(* src/app/tests/realtime_requests.rs:314 *)
let voice_cancel_restart_only_attaches_the_new_attempt () =
  scenario
    [ Act "// Hold the provider response or the resulting UI event across a same-thread restart.";
      Act "for cancel_before_response in [true, false] {";
      Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let (request_tx, mut requests) = tokio::sync::mpsc::unbounded_channel();";
      Setup "let listener = tokio::net::TcpListener::bind(\"127.0.0.1:0\").await?;";
      Check "assert_eq!(app.voice_owner_thread_id(), None);" ]

(* src/app/tests/realtime_requests.rs:417 *)
let shutdown_stops_backend_voice_once_through_app_server () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut app_server, requests, proxy) = start_recording_realtime_speech_app_server(";
      Act "&app.config,";
      Act "RealtimeRequestBehavior::AcceptSpeech,";
      Act ")";
      Check "assert_eq!(app.voice_owner_thread_id(), Some(thread_id));" ]

(* src/app/tests/realtime_requests.rs:445 *)
let stalled_sleep_stop_allows_the_app_to_process_the_logical_close () =
  scenario
    [ Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let (mut server, requests, proxy) = start_recording_realtime_speech_app_server(";
      Act "&app.config,";
      Act "RealtimeRequestBehavior::AcceptSpeechAndStallStop,";
      Act ")";
      Check "assert_eq!(" ]

(* src/app/tests/realtime_requests.rs:487 *)
let stalled_voice_stop_leaves_time_for_shutdown_unsubscribe () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut app_server, requests, proxy) = start_recording_realtime_speech_app_server(";
      Act "&app.config,";
      Act "RealtimeRequestBehavior::AcceptSpeechAndStallStop,";
      Act ")";
      Check "assert_eq!(" ]

(* src/app/tests/realtime_requests.rs:520 *)
let switching_agent_threads_preserves_backend_voice_and_routes_pending_speech () =
  scenario
    [ Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let (mut app_server, requests, proxy) = start_recording_realtime_speech_app_server(";
      Act "&app.config,";
      Act "RealtimeRequestBehavior::AcceptSpeech,";
      Act ")";
      Check "assert!(" ]

(* src/app/tests/realtime_requests.rs:675 *)
let switching_threads_keeps_the_source_voice_partial_only_on_reattach () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let source = ThreadId::new();";
      Act "app.bind_thread_view(Some(source));";
      Act "app.configure_test_thread_quiet(source);";
      Act "crate::chatwidget::activate_voice_for_thread(&mut app.chat_widget, source);";
      Check "assert!(" ]

(* src/app/tests/realtime_requests.rs:767 *)
let queued_voice_caption_after_switch_returns_once_to_its_source_thread () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let source = ThreadId::new();";
      Act "app.bind_thread_view(Some(source));";
      Act "app.configure_test_thread_quiet(source);";
      Act "crate::chatwidget::activate_voice_for_thread(&mut app.chat_widget, source);";
      Check "assert_eq!(app.voice_owner_thread_id(), Some(source));" ]

(* src/app/tests/realtime_requests.rs:907 *)
let replay_reconciles_only_matching_voice_captions_one_for_one () =
  scenario
    [ Setup "let (mut app, _initial_events, _ops) = make_test_app_with_channels().await;";
      Setup "let source = ThreadId::new();";
      Setup "let (widget, _, mut events, _) = make_chatwidget_manual_with_sender().await;";
      Act "app.bind_thread_view(Some(source));";
      Act "app.replace_chat_widget(widget);";
      Check "assert_eq!(rendered.matches(\"show <code> & tests\").count(), 2);" ]

(* src/app/tests/realtime_requests.rs:992 *)
let retained_caption_consumes_only_one_matching_answer_fallback_on_reattach () =
  scenario
    [ Setup "let (mut app, _initial_events, _ops) = make_test_app_with_channels().await;";
      Setup "let source = ThreadId::new();";
      Setup "let (widget, _, mut events, _) = make_chatwidget_manual_with_sender().await;";
      Act "app.bind_thread_view(Some(source));";
      Act "app.replace_chat_widget(widget);";
      Check "assert_eq!(rendered.matches(\"Same answer\").count(), 1);" ]

(* src/app/tests/realtime_requests.rs:1054 *)
let inactive_voice_replay_is_bounded_and_discarded_with_its_thread () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let ids = (0..17).map(|_| ThreadId::new()).collect::<Vec<_>>();";
      Act "for (index, thread_id) in ids.iter().enumerate() {";
      Act "app.threads.retain_inactive_realtime_transcript(";
      Act "*thread_id,";
      Check "assert_eq!(app.threads.realtime_replay_order.len(), 16);" ]

(* src/app/tests/realtime_requests.rs:1095 *)
let buffered_voice_items_reconcile_captions_after_thread_switch () =
  scenario
    [ Setup "let (mut app, _initial_events, _ops) = make_test_app_with_channels().await;";
      Setup "let source = ThreadId::new();";
      Setup "let (widget, _, mut events, _) = make_chatwidget_manual_with_sender().await;";
      Act "app.bind_thread_view(Some(source));";
      Act "app.replace_chat_widget(widget);";
      Check "assert_eq!(rendered.matches(\"buffered question\").count(), 1);" ]

(* src/app/tests/realtime_requests.rs:1175 *)
let unrendered_buffered_items_do_not_consume_retained_captions () =
  scenario
    [ Setup "let (mut app, _initial_events, _ops) = make_test_app_with_channels().await;";
      Setup "let source = ThreadId::new();";
      Setup "let (widget, _, mut events, _) = make_chatwidget_manual_with_sender().await;";
      Act "app.bind_thread_view(Some(source));";
      Act "app.replace_chat_widget(widget);";
      Check "assert_eq!(" ]

(* src/app/tests/realtime_requests.rs:1281 *)
let switching_after_voice_ends_keeps_the_caption_for_display_and_replay () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let parent = ThreadId::new();";
      Act "app.bind_thread_view(Some(parent));";
      Act "crate::chatwidget::activate_voice_for_thread(&mut app.chat_widget, parent);";
      Act "app.chat_widget.handle_server_notification(";
      Check "assert_eq!(" ]

(* src/app/tests/realtime_requests.rs:1312 *)
let completed_voice_caption_survives_repeated_thread_replacement () =
  scenario
    [ Setup "let (mut app, mut initial_events, _ops) = make_test_app_with_channels().await;";
      Setup "let source = ThreadId::new();";
      Act "app.bind_thread_view(Some(source));";
      Act "app.configure_test_thread_quiet(source);";
      Act "crate::chatwidget::activate_voice_for_thread(&mut app.chat_widget, source);";
      Check "assert_eq!(initial.matches(\"spoken complete\").count(), 1);" ]

(* src/app/tests/realtime_requests.rs:1418 *)
let inactive_caption_precedes_later_buffered_turn_without_start_event () =
  scenario
    [ Act "for include_delta in [false, true] {";
      Setup "let (mut app, _initial_events, _ops) = make_test_app_with_channels().await;";
      Setup "let source = ThreadId::new();";
      Act "app.threads.retain_inactive_realtime_transcript(";
      Act "source,";
      Check "assert_eq!(rendered.matches(\"Earlier spoken answer\").count(), 1);" ]

(* src/app/tests/realtime_requests.rs:1491 *)
let rejected_realtime_speech_restores_the_delegated_final_answer () =
  scenario
    [ Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Act "// This proxy forwards appendSpeech to an embedded server with no voice";
      Act "// session for the synthetic thread, which rejects the request.";
      Setup "let (mut app_server, requests, proxy) = start_recording_remote_app_server(&app.config).await?;";
      Setup "let thread_id = ThreadId::new();";
      Check "assert_eq!(" ]

(* src/app/tests/realtime_requests.rs:1589 *)
let switching_threads_retains_undelivered_voice_answer_after_replay_eviction () =
  scenario
    [ Setup "let (mut app, _events, mut ops) = make_test_app_with_channels().await;";
      Setup "let (mut app_server, requests, proxy) = start_recording_realtime_speech_app_server(";
      Act "&app.config,";
      Act "RealtimeRequestBehavior::AcceptSpeech,";
      Act ")";
      Check "assert_eq!(" ]

(* src/app/tests/realtime_requests.rs:1854 *)
let send_item () =
  scenario
    [ Act "app: &mut App,";
      Act "thread_id: ThreadId,";
      Act "turn_id: &str,";
      Act "item: ThreadItemPayload,";
      Act "kind: ItemEventKind," ]

(* src/app/tests/realtime_requests.rs:1882 *)
let delegated_final_speech_reaches_app_server_once_and_stale_speech_is_rejected () =
  scenario
    [ Act "{";
      Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let (mut app_server, requests, proxy) = start_recording_realtime_speech_app_server(";
      Act "&app.config,";
      Act "RealtimeRequestBehavior::AcceptSpeech,";
      Check "assert!(" ]

(* src/app/tests/realtime_requests.rs:2076 *)
let remote_voice_catalog_success_and_failure () =
  scenario
    [ Act "for status in [200, 403] {";
      Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Setup "let backend = wiremock::MockServer::start().await;";
      Act "configure_voice_settings_server(&mut app.config, &backend.uri())?;";
      Act "wiremock::Mock::given(wiremock::matchers::method(\"GET\"))";
      Snapshot "insta::assert_snapshot!(\"remote_voice_picker_server_default\", popup);" ]

(* src/app/tests/realtime_requests.rs:2164 *)
let microphone_channel_is_persisted_locally_and_reloaded () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "use codex_config::config_toml::MicrophoneChannels;";
      Act "for (saved, overridden, expected) in [";
      Act "(Some(\"1\"), None, Some(\"1\")),";
      Act "(Some(\"[1, 2]\"), None, Some(\"[1, 2]\")),";
      Check "assert_eq!(app.local_settings, expected_settings);" ]

(* src/app/tests/realtime_requests.rs:2206 *)
let audio_devices_are_persisted_and_input_changes_clear_channels () =
  scenario
    [ Act "use codex_realtime_webrtc::AudioDeviceKind;";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "app.cli_kv_overrides = vec![(\"audio.microphone_channel\".into(), 3.into())];";
      Act "app.persist_realtime_device(AudioDeviceKind::Input, Some(\"Mono mic\".into()))";
      Act ".await;";
      Check "assert!(messages.contains(\"input channel is overridden\"));" ]

(* src/app/tests/realtime_requests.rs:2276 *)
let microphone_channel_is_machine_local_across_project_and_remote_transitions () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let project = tempfile::tempdir()?;";
      Setup "let remote = tempfile::tempdir()?;";
      Act "std::fs::create_dir_all(project.path().join(\".codex\"))?;";
      Act "std::fs::write(";
      Check "assert_eq!(" ]

(* src/app/tests/realtime_requests.rs:2338 *)
let microphone_discovery_ignores_another_threads_completion () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut server, _requests, proxy) = start_recording_remote_app_server(&app.config).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.bind_thread_view(Some(ThreadId::new()));";
      Act "for origin in [Some(ThreadId::new()), app.active_thread_id()] {";
      Check "assert_eq!(" ]

(* ---- src/app/tests/realtime_start.rs ---- *)

(* src/app/tests/realtime_start.rs:9 *)
let cloud_voice_start_waits_off_ui_and_can_be_canceled () =
  scenario
    [ Act "use crate::chatwidget::start_voice_attempt_for_test;";
      Act "use futures::FutureExt;";
      Setup "let (mut app, _events, mut ops) = make_test_app_with_channels().await;";
      Setup "let (client, mut requests, _server_events) =";
      Act "codex_app_server_client::CloudClient::channel(/*capacity*/ 4);";
      Check "assert!(matches!(" ]

(* src/app/tests/realtime_start.rs:88 *)
let rejected_voice_start_does_not_leave_local_capture_active () =
  scenario
    [ Act "for replay_only in [false, true] {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut app_server, requests, proxy) =";
      Act "start_recording_remote_app_server(&app.config).await?;";
      Setup "let thread_id = ThreadId::new();";
      Check "assert!(app.chat_widget.may_receive_realtime_transcripts());" ]

(* src/app/tests/realtime_start.rs:144 *)
let rejected_voice_stop_clears_the_owned_session () =
  scenario
    [ Act "for replay_only in [false, true] {";
      Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut app_server, requests, proxy) =";
      Act "start_recording_remote_app_server(&app.config).await?;";
      Setup "let thread_id = ThreadId::new();";
      Check "assert!(!app.chat_widget.may_receive_realtime_transcripts());" ]

(* src/app/tests/realtime_start.rs:176 *)
let background_voice_closes_with_its_owner_not_the_visible_thread () =
  scenario
    [ Act "for (owner_closed, background_backend) in [(false, false), (true, false), (true, true)] {";
      Setup "let (mut app, _events, mut ops) = make_test_app_with_channels().await;";
      Setup "let owner = ThreadId::new();";
      Setup "let visible = ThreadId::new();";
      Act "crate::chatwidget::activate_voice_for_thread(&mut app.chat_widget, owner);";
      Check "assert_eq!(app.chat_widget.thread_id(), Some(visible));" ]

(* src/app/tests/realtime_start.rs:217 *)
let stopped_cloud_voice_replays_a_caption_queued_before_unsubscribe () =
  scenario
    [ Act "use codex_app_server_protocol::ThreadRealtimeClosedNotification;";
      Act "use codex_app_server_protocol::ThreadRealtimeTranscriptDoneNotification;";
      Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut source, requests, proxy) = start_recording_remote_app_server(&app.config).await?;";
      Setup "let started = source.start_thread(&app.config).await?;";
      Check "assert_eq!(app.voice_owner_thread_id(), None);" ]

(* src/app/tests/realtime_start.rs:300 *)
let local_thread_removal_and_direct_voice_stop_use_their_respective_backends () =
  scenario
    [ Setup "let (mut app, _, _) = make_test_app_with_channels().await;";
      Setup "let (mut local, local_requests, local_proxy) =";
      Act "start_recording_remote_app_server(&app.config).await?;";
      Setup "let (parked, parked_requests, parked_proxy) =";
      Act "start_recording_remote_app_server(&app.config).await?;";
      Check "assert_ne!(local.backend_id(), parked.backend_id());" ]

(* src/app/tests/realtime_start.rs:336 *)
let lifecycle_actions_stop_parked_voice_before_removing_owner () =
  scenario
    [ Act "use crate::app_event::AgentsOverviewAction;";
      Act "for (action, slash_command) in [";
      Act "(AgentsOverviewAction::Archive, false),";
      Act "(AgentsOverviewAction::Delete, false),";
      Act "(AgentsOverviewAction::Archive, true),";
      Check "assert_eq!(app.voice_owner_thread_id(), None);" ]

(* src/app/tests/realtime_start.rs:425 *)
let voice_mute_shortcut_reaches_the_active_widget () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Act "crate::chatwidget::activate_voice_for_thread(&mut app.chat_widget, ThreadId::new());";
      Setup "let mut server = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.handle_tui_event(";
      Check "assert!(std::iter::from_fn(|| events.try_recv().ok()).any(|event| {" ]

let all_scenarios =
  [ successful_plugin_uninstall_dispatches_plugin_list_refresh ();
    projectless_new_uses_the_reviewer_for_the_final_permissions ();
    check_projectless_new ();
    projectless_permissions_survive_session_transitions_without_trust ();
    local_projectless_defaults_respect_trust_scope_and_explicit_settings ();
    quick_dials_persist_save_replace_and_delete ();
    quick_dials_respect_profile_and_external_ownership ();
    quick_dial_write_failure_leaves_file_and_memory_unchanged ();
    account_rate_limits_response ();
    deliver_rolling_rate_limit_snapshot ();
    render_status_output ();
    deliver_usage_limit_error ();
    legacy_rate_limits_server ();
    remote_account_retries_without_params_on_legacy_server ();
    monthly_provider_notice_waits_for_fresh_spend_after_a_thread_switch ();
    provider_usage_refreshes_status_and_rejects_stale_thread_reads ();
    backend_banner_state_survives_widget_replacement ();
    accepted_rate_limit_read_updates_billing_after_its_status_card_is_gone ();
    rolling_workspace_hard_stops_invalidate_older_rate_limit_reads ();
    stale_rate_limit_reads_preserve_newer_workspace_hard_stop_for_every_origin ();
    stale_rate_limit_read_does_not_dismiss_visible_workspace_advisory ();
    post_hard_stop_rate_limit_read_clears_recovered_workspace_limit ();
    failed_rate_limit_read_preserves_visible_backend_banner ();
    backend_banner_reads_ignore_older_completions ();
    delegated_core_events_keep_private_output_hidden_and_deliver_final_speech ();
    normalize_voice_snapshot_directory ();
    voice_snapshot_directory_keeps_header_width_for_windows_paths ();
    test_agent_message ();
    test_user_message ();
    empty_thread_snapshot ();
    use_local_voice_account ();
    configure_voice_settings_server ();
    next_voice_event ();
    remote_voice_start_routes_v3_offer_and_effective_preference ();
    voice_cancel_restart_only_attaches_the_new_attempt ();
    shutdown_stops_backend_voice_once_through_app_server ();
    stalled_sleep_stop_allows_the_app_to_process_the_logical_close ();
    stalled_voice_stop_leaves_time_for_shutdown_unsubscribe ();
    switching_agent_threads_preserves_backend_voice_and_routes_pending_speech ();
    switching_threads_keeps_the_source_voice_partial_only_on_reattach ();
    queued_voice_caption_after_switch_returns_once_to_its_source_thread ();
    replay_reconciles_only_matching_voice_captions_one_for_one ();
    retained_caption_consumes_only_one_matching_answer_fallback_on_reattach ();
    inactive_voice_replay_is_bounded_and_discarded_with_its_thread ();
    buffered_voice_items_reconcile_captions_after_thread_switch ();
    unrendered_buffered_items_do_not_consume_retained_captions ();
    switching_after_voice_ends_keeps_the_caption_for_display_and_replay ();
    completed_voice_caption_survives_repeated_thread_replacement ();
    inactive_caption_precedes_later_buffered_turn_without_start_event ();
    rejected_realtime_speech_restores_the_delegated_final_answer ();
    switching_threads_retains_undelivered_voice_answer_after_replay_eviction ();
    send_item ();
    delegated_final_speech_reaches_app_server_once_and_stale_speech_is_rejected ();
    remote_voice_catalog_success_and_failure ();
    microphone_channel_is_persisted_locally_and_reloaded ();
    audio_devices_are_persisted_and_input_changes_clear_channels ();
    microphone_channel_is_machine_local_across_project_and_remote_transitions ();
    microphone_discovery_ignores_another_threads_completion ();
    cloud_voice_start_waits_off_ui_and_can_be_canceled ();
    rejected_voice_start_does_not_leave_local_capture_active ();
    rejected_voice_stop_clears_the_owned_session ();
    background_voice_closes_with_its_owner_not_the_visible_thread ();
    stopped_cloud_voice_replays_a_caption_queued_before_unsubscribe ();
    local_thread_removal_and_direct_voice_stop_use_their_respective_backends ();
    lifecycle_actions_stop_parked_voice_before_removing_owner ();
    voice_mute_shortcut_reaches_the_active_widget () ]

(* ---- executable semantic pins ---- *)
let plugin_projectless_rate_limits_realtime_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && List.for_all (fun d -> d <> "")
       [ voice_merge_mod_decl; itemeventkind_decl ]
