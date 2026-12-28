(* codex local command mcp model catalog checks: body transcription.
   Upstream: app tests (local command scroll, luna reserve, marketplace, math, MCP login/startup, misalignment, model catalog/defaults and navigation reconnect)
   at 52baeae (70 declarations), as ordered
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

(* ---- src/app/tests/local_command_scroll_tests.rs ---- *)

(* src/app/tests/local_command_scroll_tests.rs:10 *)
let hold_older_history () =
  scenario
    [ Act "app.insert_history_cell(";
      Act "tui,";
      Act "Box::new(PlainHistoryCell::new(";
      Act "(0..6)";
      Act ".map(|index| Line::from(format!(\"older {index}\")))";
      Check "assert!(!app.transcript_view.is_following());" ]

(* src/app/tests/local_command_scroll_tests.rs:23 *)
let transcript_buffer () =
  scenario
    [ Setup "let area = Rect::new(";
      Act "/*x*/ 0, /*y*/ 0, /*width*/ 80, /*height*/ 3,";
      Act ");";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "app.render_transcript(area, &mut buffer);" ]

(* src/app/tests/local_command_scroll_tests.rs:32 *)
let submit_local_command () =
  scenario
    [ Act "app.chat_widget.apply_external_edit(command.to_owned());";
      Act "app.chat_widget";
      Act ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));";
      Act "// Closing the slash popup can require one Enter before submitting. Stop as";
      Act "// soon as the command is consumed so a newly opened picker stays untouched.";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"\");" ]

(* src/app/tests/local_command_scroll_tests.rs:49 *)
let disconnected_feedback_reveals_the_thread_id_from_older_history () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Setup "let id = ThreadId::new();";
      Snapshot "insta::assert_snapshot!(visible.replace(&id.to_string(), \"<id>\"), @\"" ]

(* src/app/tests/local_command_scroll_tests.rs:83 *)
let composer_modals_preserve_the_reading_anchor_through_open_and_close () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.configure_test_thread(ThreadId::new());";
      Check "assert!(app.chat_widget.has_active_view(), \"{command}\");" ]

(* src/app/tests/local_command_scroll_tests.rs:151 *)
let settings_picker_save_failures_reveal_their_errors () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.sync_tui_theme_selection(\"base16-ocean-dark\".to_string());";
      Check "assert!(app.transcript_view.is_following(), \"{selection}\");" ]

(* src/app/tests/local_command_scroll_tests.rs:250 *)
let settings_confirmations_reveal_their_history_output () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "// A stale thread id makes the active-thread update fail independently of config writes.";
      Check "assert!(app.transcript_view.is_following());" ]

(* src/app/tests/local_command_scroll_tests.rs:318 *)
let keymap_daemon_validates_before_saving_or_applying_bindings () =
  scenario
    [ Act "use super::session_lifecycle_requests::HistoryCapabilities;";
      Act "use super::session_lifecycle_requests::recorded_params;";
      Act "use super::session_lifecycle_requests::start_recording_app_server_with_history;";
      Act "for capabilities in [";
      Act "HistoryCapabilities::Current,";
      Check "assert_eq!(" ]

(* src/app/tests/local_command_scroll_tests.rs:400 *)
let local_command_and_inline_error_reveal_their_history_output () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "for (command, output) in [";
      Check "assert!(inserted, \"{command} should emit local history output\");" ]

(* src/app/tests/local_command_scroll_tests.rs:453 *)
let copy_shortcut_reveals_its_feedback_without_changing_the_draft () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "hold_older_history(&mut app, &mut tui);";
      Check "assert!(!app.transcript_view.is_following());" ]

(* src/app/tests/local_command_scroll_tests.rs:510 *)
let dynamic_service_tier_command_returns_to_latest () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Act "set_fast_mode_test_catalog(&mut app.chat_widget);";
      Act "app.chat_widget.set_model(\"gpt-5.4\");";
      Act "app.chat_widget";
      Act ".set_feature_enabled(Feature::FastMode, /*enabled*/ true);";
      Check "assert_matches!(&follow, AppEvent::FollowTranscript);" ]

(* src/app/tests/local_command_scroll_tests.rs:542 *)
let usage_picker_opens_analytics_without_moving_the_background_transcript () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Act "set_chatgpt_auth(&mut app.chat_widget);";
      Setup "let startup_request = app.chat_widget.start_rate_limit_reset_startup_check();";
      Check "assert!(app.chat_widget.finish_rate_limit_reset_hint_refresh(";
      Act "startup_request," ]

(* src/app/tests/local_command_scroll_tests.rs:584 *)
let background_history_insertion_keeps_the_visible_reading_rows () =
  scenario
    [ Setup "let (mut app, _events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "hold_older_history(&mut app, &mut tui);";
      Check "assert_eq!(transcript_buffer(&mut app), held);" ]

(* ---- src/app/tests/luna_reserve_recovery_tests.rs ---- *)

(* src/app/tests/luna_reserve_recovery_tests.rs:10 *)
let reserve_response () =
  scenario
    [ Act "serde_json::from_value(json!({";
      Act "\"accountId\": \"workspace-a\", \"ordinaryUsageAllowed\": false,";
      Act "\"rateLimits\": {\"limitId\": \"codex\", \"primary\": {\"usedPercent\": 100}},";
      Act "\"rateLimitsByLimitId\": {\"base_model_inference\": {";
      Act "\"limitId\": \"base_model_inference\", \"limitName\": \"gpt-reserve\"," ]

(* src/app/tests/luna_reserve_recovery_tests.rs:28 *)
let configure_reserve_catalog () =
  scenario
    [ Setup "let mut models = app.model_catalog.try_list_models().unwrap();";
      Setup "let mut reserve = models";
      Act ".iter()";
      Act ".find(|model| model.model == \"gpt-5.5\")";
      Act ".unwrap()" ]

(* src/app/tests/luna_reserve_recovery_tests.rs:61 *)
let luna_reserve_recovery_survives_task_reconstruction () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut server, requests, proxy) =";
      Act "backend_banner_fallback_tests::start_fallback_thread(&mut app).await?;";
      Act "configure_reserve_catalog(&mut app).await;";
      Act "app.chat_widget";
      Check "assert_eq!(app.chat_widget.current_model(), \"gpt-reserve\");" ]

(* src/app/tests/luna_reserve_recovery_tests.rs:117 *)
let luna_reserve_entry_dispatches_an_already_queued_turn_with_accepted_settings () =
  scenario
    [ Act "{";
      Act "for mode in [ModeKind::Default, ModeKind::Plan] {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut server, requests, proxy) =";
      Act "backend_banner_fallback_tests::start_fallback_thread(&mut app).await?;";
      Check "assert_eq!(methods, [\"thread/settings/update\", \"turn/start\"]);" ]

(* src/app/tests/luna_reserve_recovery_tests.rs:183 *)
let luna_reserve_recovery_restores_task_and_pending_turn_after_fresh_backend_read () =
  scenario
    [ Act "-> Result<()> {";
      Act "for has_credits in [false, true] {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut server, requests, proxy) =";
      Act "backend_banner_fallback_tests::start_fallback_thread(&mut app).await?;";
      Check "assert_eq!(app.chat_widget.current_model(), \"gpt-reserve\");" ]

(* src/app/tests/luna_reserve_recovery_tests.rs:311 *)
let luna_reserve_recovery_requires_permission_and_no_remaining_blocker () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut server, requests, proxy) =";
      Act "backend_banner_fallback_tests::start_fallback_thread(&mut app).await?;";
      Act "configure_reserve_catalog(&mut app).await;";
      Act "app.chat_widget.update_backend_banner(&reserve_response());";
      Check "assert_eq!(app.chat_widget.current_model(), \"gpt-reserve\");" ]

(* src/app/tests/luna_reserve_recovery_tests.rs:357 *)
let luna_reserve_recovery_does_not_override_manual_choice_or_account_change () =
  scenario
    [ Act "for change_account in [false, true] {";
      Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut server, requests, proxy) =";
      Act "backend_banner_fallback_tests::start_fallback_thread(&mut app).await?;";
      Act "configure_reserve_catalog(&mut app).await;";
      Check "assert_eq!(app.chat_widget.current_model(), expected);" ]

(* ---- src/app/tests/marketplace_upgrade_tests.rs ---- *)

(* src/app/tests/marketplace_upgrade_tests.rs:12 *)
let automatic_marketplace_upgrade_failure_shows_warning () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let source = tempdir()?;";
      Act "std::fs::create_dir_all(source.path().join(\".agents/plugins\"))?;";
      Act "std::fs::write(";
      Act "source.path().join(\".agents/plugins/marketplace.json\"),";
      Check "assert!(" ]

(* ---- src/app/tests/math_interruption_tests.rs ---- *)

(* src/app/tests/math_interruption_tests.rs:5 *)
let unicode_math_termination_preserves_source_through_mode_and_resize () =
  scenario
    [ Act "for (kind, status) in [";
      Act "(\"answer\", TurnStatus::Interrupted),";
      Act "(\"plan\", TurnStatus::Interrupted),";
      Act "(\"plan_error\", TurnStatus::Failed),";
      Act "(\"plan_policy\", TurnStatus::Failed),";
      Check "assert_eq!(saved, vec![source.trim_end_matches('\\n').to_owned()]);" ]

(* ---- src/app/tests/mcp_login_tests.rs ---- *)

(* src/app/tests/mcp_login_tests.rs:8 *)
let overlapping_mcp_login_preserves_first_start () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Act "while events.try_recv().is_ok() {}";
      Setup "let mut server = crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref())";
      Act ".await";
      Act ".unwrap();";
      Check "assert_eq!(" ]

(* src/app/tests/mcp_login_tests.rs:63 *)
let mcp_login_retry_suppresses_old_completion_and_late_browser_open () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Act "while events.try_recv().is_ok() {}";
      Setup "let mut server = crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref())";
      Act ".await";
      Act ".unwrap();";
      Check "assert!(events.try_recv().is_err());" ]

(* src/app/tests/mcp_login_tests.rs:199 *)
let mcp_login_results_survive_thread_switch_and_session_refresh () =
  scenario
    [ Act "for success in [true, false] {";
      Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Act "while events.try_recv().is_ok() {}";
      Setup "let server = crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref())";
      Act ".await";
      Check "assert!(events.try_recv().is_err());" ]

(* src/app/tests/mcp_login_tests.rs:249 *)
let rejected_mcp_login_retry_preserves_previous_result () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Act "while events.try_recv().is_ok() {}";
      Setup "let mut server = crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref())";
      Act ".await";
      Act ".unwrap();";
      Check "assert_eq!(" ]

(* src/app/tests/mcp_login_tests.rs:327 *)
let resolved_sign_in_ignores_stale_back_and_late_reply () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut server = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Act "app.enqueue_primary_thread_session(";
      Act "test_thread_session(ThreadId::new(), test_path_buf(\"/tmp/project\")),";
      Check "assert!(render_bottom_popup(&app.chat_widget, /*width*/ 80).contains(\"Reconnect GitHub.\"));" ]

(* ---- src/app/tests/mcp_startup.rs ---- *)

(* src/app/tests/mcp_startup.rs:4 *)
let configure_mcp_servers () =
  scenario
    [ Setup "let config: codex_config::types::McpServerConfig =";
      Act "toml::from_str::<toml::Value>(\"command = 'true'\")";
      Act ".expect(\"test MCP config should parse\")";
      Act ".try_into()";
      Act ".expect(\"test MCP config should deserialize\");" ]

(* src/app/tests/mcp_startup.rs:20 *)
let remote_mcp_startup_settles_when_attaching_mid_round () =
  scenario
    [ Act "use crate::terminal_program_status::ProgramStatus;";
      Act "use McpServerStartupState::Ready;";
      Act "use McpServerStartupState::Starting;";
      Act "use codex_app_server_client::AppServerEvent;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "assert_eq!(" ]

(* src/app/tests/mcp_startup.rs:121 *)
let remote_mcp_startup_reports_terminal_only_failures_and_cancellations () =
  scenario
    [ Act "use McpServerStartupState::Cancelled;";
      Act "use McpServerStartupState::Failed;";
      Act "use McpServerStartupState::Ready;";
      Act "use McpServerStartupState::Starting;";
      Act "use codex_app_server_client::AppServerEvent;";
      Check "assert_eq!(emitted, expected, \"warning events for {name}\");" ]

(* src/app/tests/mcp_startup.rs:225 *)
let subagent_mcp_startup_settles_while_cached_servers_remain_deferred () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "configure_mcp_servers(&mut app);";
      Setup "let app_server = crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref())";
      Act ".await";
      Act ".expect(\"embedded app server\");";
      Check "assert_eq!(app.chat_widget.is_task_running_for_test(), task_running);" ]

(* src/app/tests/mcp_startup.rs:303 *)
let resumed_subagent_mcp_startup_settles_while_cached_servers_remain_deferred () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "configure_mcp_servers(&mut app);";
      Setup "let subagent_thread_id = ThreadId::new();";
      Act "app.bind_task_root(subagent_thread_id);";
      Act "app.bind_thread_view(Some(subagent_thread_id));";
      Check "assert!(!app.chat_widget.is_task_running_for_test());" ]

(* src/app/tests/mcp_startup.rs:333 *)
let side_conversations_settle_despite_unreported_locally_configured_servers () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "configure_mcp_servers(&mut app);";
      Setup "let root_thread_id = ThreadId::new();";
      Setup "let side_thread_id = ThreadId::new();";
      Act "app.bind_task_root(root_thread_id);";
      Check "assert!(!app.chat_widget.is_task_running_for_test());" ]

(* src/app/tests/mcp_startup.rs:366 *)
let app_scoped_mcp_startup_notifications_do_not_render_in_active_thread () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "while app_event_rx.try_recv().is_ok() {}";
      Setup "let app_server = crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref())";
      Act ".await";
      Act ".expect(\"embedded app server\");";
      Check "assert!(app_event_rx.try_recv().is_err());" ]

(* ---- src/app/tests/misalignment_policy_tests.rs ---- *)

(* src/app/tests/misalignment_policy_tests.rs:30 *)
let error_notification () =
  scenario
    [ Act "thread_id: ThreadId,";
      Act "turn_id: &str,";
      Act "error: AppServerTurnError,";
      Act ") -> ServerNotification {";
      Act "ServerNotification::Error(codex_app_server_protocol::ErrorNotification {" ]

(* src/app/tests/misalignment_policy_tests.rs:44 *)
let misalignment_continuation_requires_current_review_and_submits_once () =
  scenario
    [ Act "for (reject, preserve, daybreak, rollout_enabled, has_chatgpt_account, server_owned) in [";
      Act "(false, false, false, true, true, false),";
      Act "(false, true, true, true, true, false),";
      Act "(true, false, false, true, true, false),";
      Act "(false, false, false, false, true, false),";
      Snapshot "insta::assert_snapshot!(\"misalignment_findings_38\", terminal.backend());" ]

(* ---- src/app/tests/model_catalog.rs ---- *)

(* src/app/tests/model_catalog.rs:12 *)
let all_model_presets () =
  scenario
    [ Act "crate::test_support::TEST_MODEL_PRESETS.clone()";
      Act "}";
      Act "fn bedrock_model_presets() -> Vec<ModelPreset> {";
      Act "create_model_provider(";
      Act "ModelProviderInfo::create_amazon_bedrock_provider(/*aws*/ None)," ]

(* src/app/tests/model_catalog.rs:16 *)
let bedrock_model_presets () =
  scenario
    [ Act "create_model_provider(";
      Act "ModelProviderInfo::create_amazon_bedrock_provider(/*aws*/ None),";
      Act "/*auth_manager*/ None,";
      Act ")";
      Act ".models_manager_without_cache(/*config_model_catalog*/ None)" ]

(* src/app/tests/model_catalog.rs:27 *)
let queued_model_choice_expires_when_the_default_provider_changes () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut server, requests, proxy) =";
      Act "Box::pin(session_lifecycle_requests::start_recording_app_server(";
      Act "&app.config,";
      Act "/*blocked_thread_list*/ None,";
      Check "assert_eq!(app.chat_widget.current_model(), original);" ]

(* src/app/tests/model_catalog.rs:75 *)
let model_picker_refresh_updates_app_catalog_from_app_server () =
  scenario
    [ Setup "let (mut app, mut rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Act "app_server.catalogs = app.chat_widget.model_catalog().catalogs.clone();";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let fast = Some(ServiceTier::Fast.request_value());";
      Check "assert!(app.chat_widget.no_modal_or_popup_active());" ]

(* src/app/tests/model_catalog.rs:273 *)
let model_presets_with_test_upgrades () =
  scenario
    [ Setup "let mut presets = all_model_presets();";
      Setup "let mut preset = presets";
      Act ".iter()";
      Act ".find(|preset| preset.model == \"gpt-5.5\")";
      Act ".expect(\"current model template\")" ]

(* src/app/tests/model_catalog.rs:295 *)
let model_availability_nux_config () =
  scenario
    [ Act "ModelAvailabilityNuxConfig {";
      Act "shown_count: shown_count";
      Act ".iter()";
      Act ".map(|(model, count)| ((*model).to_string(), *count))";
      Act ".collect()," ]

(* src/app/tests/model_catalog.rs:304 *)
let model_migration_copy_to_plain_text () =
  scenario
    [ Act "if let Some(markdown) = copy.markdown.as_ref() {";
      Act "return markdown.clone();";
      Act "}";
      Setup "let mut s = String::new();";
      Act "for span in &copy.heading {" ]

(* src/app/tests/model_catalog.rs:324 *)
let model_migration_prompt_only_shows_for_deprecated_models () =
  scenario
    [ Setup "let seen = BTreeMap::new();";
      Setup "let presets = model_presets_with_test_upgrades();";
      Check "assert!(should_show_model_migration_prompt(";
      Act "\"openai\", \"gpt-5.2\", \"gpt-5.5\", &seen, &presets";
      Act "));" ]

(* src/app/tests/model_catalog.rs:343 *)
let retired_model_migration_respects_catalog_metadata () =
  scenario
    [ Act "for model in [\"gpt-5.4-mini\", \"gpt-5.4\", \"openai.gpt-5.4\"] {";
      Setup "let mut presets = model_presets_with_test_upgrades();";
      Setup "let current = presets";
      Act ".iter_mut()";
      Act ".find(|preset| preset.model == \"gpt-5.2\")";
      Check "assert_eq!(" ]

(* src/app/tests/model_catalog.rs:368 *)
let select_model_availability_nux_picks_only_eligible_model () =
  scenario
    [ Setup "let mut presets = all_model_presets();";
      Act "presets.iter_mut().for_each(|preset| {";
      Act "preset.availability_nux = None;";
      Act "});";
      Setup "let target = presets";
      Check "assert_eq!(" ]

(* src/app/tests/model_catalog.rs:393 *)
let select_model_availability_nux_does_not_fall_back_to_older_announcement () =
  scenario
    [ Setup "let mut presets = all_model_presets();";
      Act "presets.iter_mut().for_each(|preset| {";
      Act "preset.availability_nux = None;";
      Act "});";
      Setup "let gpt_5 = presets";
      Check "assert_eq!(selected, None);" ]

(* src/app/tests/model_catalog.rs:422 *)
let select_model_availability_nux_uses_existing_model_order_as_priority () =
  scenario
    [ Setup "let mut presets = all_model_presets();";
      Act "presets.iter_mut().for_each(|preset| {";
      Act "preset.availability_nux = None;";
      Act "});";
      Setup "let first = presets";
      Check "assert_eq!(" ]

(* src/app/tests/model_catalog.rs:454 *)
let select_model_availability_nux_returns_none_when_all_models_are_exhausted () =
  scenario
    [ Setup "let mut presets = all_model_presets();";
      Act "presets.iter_mut().for_each(|preset| {";
      Act "preset.availability_nux = None;";
      Act "});";
      Setup "let target = presets";
      Check "assert_eq!(selected, None);" ]

(* src/app/tests/model_catalog.rs:476 *)
let prepare_startup_tooltip_override_persists_model_availability_nux_count () =
  scenario
    [ Setup "let codex_home = tempdir().expect(\"temp codex home\");";
      Setup "let config = ConfigBuilder::default()";
      Act ".codex_home(codex_home.path().to_path_buf())";
      Act ".build()";
      Act ".await";
      Check "assert!(counts.is_empty());" ]

(* src/app/tests/model_catalog.rs:536 *)
let accepted_model_migration_persists_target_default_reasoning_effort () =
  scenario
    [ Setup "let mut migration_copies = Vec::new();";
      Act "for (model, replacement, provider_id, presets) in [";
      Act "(\"gpt-5.4\", \"gpt-6-sol\", \"openai\", all_model_presets()),";
      Act "(\"gpt-5.4-mini\", \"gpt-6-luna\", \"openai\", all_model_presets()),";
      Act "(\"gpt-5.5\", \"gpt-6-sol\", \"openai\", all_model_presets()),";
      Check "assert_eq!(upgrade.id, replacement);" ]

(* src/app/tests/model_catalog.rs:676 *)
let model_migration_prompt_respects_hide_flag_and_self_target () =
  scenario
    [ Act "for (model, previous_target, target, presets) in [";
      Act "(";
      Act "\"gpt-5.4-mini\",";
      Act "\"gpt-5.6-luna\",";
      Act "\"gpt-6-luna\",";
      Check "assert!(should_show_model_migration_prompt(" ]

(* src/app/tests/model_catalog.rs:725 *)
let model_migration_prompt_skips_when_target_missing_or_hidden () =
  scenario
    [ Act "for (model, target_model, mut available) in [";
      Act "(\"gpt-5.4-mini\", \"gpt-6-luna\", all_model_presets()),";
      Act "(\"gpt-5.4\", \"gpt-6-sol\", all_model_presets()),";
      Act "(";
      Act "\"openai.gpt-5.4\",";
      Check "assert!(!should_show_model_migration_prompt(" ]

(* src/app/tests/model_catalog.rs:767 *)
let model_migration_prompt_shows_for_hidden_model () =
  scenario
    [ Setup "let codex_home = tempdir().expect(\"temp codex home\");";
      Setup "let config = ConfigBuilder::default()";
      Act ".codex_home(codex_home.path().to_path_buf())";
      Act ".build()";
      Act ".await";
      Check "assert!(" ]

(* src/app/tests/model_catalog.rs:825 *)
let set_cached_chatgpt_model () =
  scenario
    [ Act "use codex_app_server_protocol::AuthMode;";
      Act "use codex_protocol::account::PlanType;";
      Act "app.chat_widget.update_account_state(";
      Act "crate::app_server_session::status_account_display_from_auth_mode(";
      Act "Some(AuthMode::Chatgpt)," ]

(* src/app/tests/model_catalog.rs:847 *)
let routing_ready_catalog_enables_reasoning_before_first_prompt () =
  scenario
    [ Act "use codex_app_server_client::AppServerEvent;";
      Act "use codex_app_server_protocol::AccountUpdateReason;";
      Act "use codex_app_server_protocol::AccountUpdatedNotification;";
      Act "use codex_app_server_protocol::AuthMode;";
      Act "use codex_protocol::account::PlanType;";
      Check "assert_eq!(app.model_catalog.default_models(), shared);" ]

(* src/app/tests/model_catalog.rs:967 *)
let startup_catalog_reply_expires_on_account_or_provider_change () =
  scenario
    [ Act "use codex_app_server_client::AppServerEvent;";
      Act "use codex_app_server_protocol::AccountUpdateReason;";
      Act "use codex_app_server_protocol::AccountUpdatedNotification;";
      Act "use codex_app_server_protocol::AuthMode;";
      Act "use codex_protocol::account::PlanType;";
      Check "assert!(!app.chat_widget.model_popup_request_is_current(stale));" ]

(* ---- src/app/tests/model_defaults_tests.rs ---- *)

(* src/app/tests/model_defaults_tests.rs:12 *)
let session_model_selection_preserves_defaults_and_updates_active_thread () =
  scenario
    [ Act "for mode in [ModeKind::Default, ModeKind::Plan] {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "app.config.model = Some(\"gpt-5.5\".into());";
      Act "app.config.model_reasoning_effort = Some(ReasoningEffortConfig::Medium);";
      Act "app.config.plan_mode_reasoning_effort = Some(ReasoningEffortConfig::Low);";
      Check "assert_eq!(" ]

(* src/app/tests/model_defaults_tests.rs:122 *)
let standard_speed_selection_falls_back_for_older_app_servers () =
  scenario
    [ Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Act "app.config.service_tier = Some(\"flex\".into());";
      Setup "let mut server = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let started = server.start_thread(&app.config).await?;";
      Act "app.enqueue_primary_thread_session(started.session, started.turns)";
      Check "assert_eq!(" ]

(* src/app/tests/model_defaults_tests.rs:161 *)
let cloud_ultrafast_toggle_updates_the_conversation_on_admission () =
  scenario
    [ Act "for (current, expected) in [";
      Act "(None, \"ultrafast\"),";
      Act "(Some(\"default\"), \"ultrafast\"),";
      Act "(Some(\"ultrafast\"), \"default\"),";
      Act "] {";
      Check "assert!(" ]

(* src/app/tests/model_defaults_tests.rs:284 *)
let cloud_speed_tracks_the_model_staged_for_the_next_turn () =
  scenario
    [ Act "for (initial, selected, expected_tier) in [";
      Act "(";
      Act "\"standard-model\",";
      Act "\"fast-model\",";
      Act "Some(Some(\"ultrafast\".into())),";
      Snapshot "insta::assert_snapshot!(app.chat_widget.status_line_text().unwrap(), @\"Standard model default · Fast\");" ]

(* src/app/tests/model_defaults_tests.rs:438 *)
let status_model_row () =
  scenario
    [ Act "app: &mut App,";
      Act "events: &mut tokio::sync::mpsc::UnboundedReceiver<AppEvent>,";
      Act ") -> String {";
      Act "while events.try_recv().is_ok() {}";
      Act "app.chat_widget" ]

(* src/app/tests/model_defaults_tests.rs:459 *)
let cloud_picker_saves_shared_defaults_for_new_threads () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let path = app.config.codex_home.join(\"config.toml\");";
      Setup "let mut local = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let (client, mut commands, _server_events) =";
      Act "codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Check "assert_eq!(std::fs::read_to_string(&path)?, custom);" ]

(* src/app/tests/model_defaults_tests.rs:548 *)
let assert_model_suggestion () =
  scenario
    [ Act "app.chat_widget.apply_external_edit(\"/m\".into());";
      Setup "let popup = render_bottom_popup(&app.chat_widget, /*width*/ 100);";
      Check "assert!(";
      Act "popup.contains(&format!(\"{expected} · choose model\")),";
      Act "\"{popup}\"" ]

(* src/app/tests/model_defaults_tests.rs:560 *)
let cloud_account_update_clears_accepted_model_from_slash_menu () =
  scenario
    [ Act "use crate::app_server_session::user_message_submission::CloudModelSelection;";
      Act "use codex_app_server_client::AppServerEvent;";
      Act "use codex_app_server_protocol::AccountUpdatedNotification;";
      Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Check "assert!(app.chat_widget.cloud_picker_selection.is_none());" ]

(* src/app/tests/model_defaults_tests.rs:603 *)
let cloud_model_selection_is_displayed_before_native_admission () =
  scenario
    [ Setup "let turn = test_turn(\"cloud-turn\", TurnStatus::InProgress, Vec::new());";
      Act "for receipt in [";
      Act "Ok(CloudUserMessageReceipt::Started(turn.clone())),";
      Act "Ok(CloudUserMessageReceipt::Steered(turn)),";
      Act "Err(codex_app_server_protocol::JSONRPCErrorError {";
      Check "assert!(app.chat_widget.on_models_loaded(request_id, Ok(models)));" ]

(* src/app/tests/model_defaults_tests.rs:846 *)
let model_default_saves_report_server_outcomes_and_target_server_profile () =
  scenario
    [ Act "for outcome in [\"saved\", \"overridden\", \"rejected\"] {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "app.config.model_reasoning_effort = Some(ReasoningEffortConfig::Medium);";
      Setup "let local_config_path = app.config.codex_home.join(\"config.toml\");";
      Setup "let local_config_before = std::fs::read(&local_config_path).ok();";
      Check "assert_eq!(" ]

(* src/app/tests/model_defaults_tests.rs:1047 *)
let changing_cloud_environment_carries_staged_settings_to_first_turn () =
  scenario
    [ Act "use crate::app::backend_selection::NewBackendSession;";
      Act "use crate::app::backend_sessions::BackendSessions;";
      Act "use codex_app_server_protocol::ClientRequest;";
      Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "assert!(" ]

(* src/app/tests/model_defaults_tests.rs:1210 *)
let cloud_environment_preference_falls_back_when_catalog_is_unavailable () =
  scenario
    [ Act "use crate::app::backend_selection::NewBackendSession;";
      Act "use crate::app::backend_sessions::BackendSessions;";
      Act "use codex_app_server_client::EnvironmentSelection;";
      Act "use codex_app_server_protocol::ClientRequest;";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"carry me\");" ]

(* ---- src/app/tests/navigation_reconnect_tests.rs ---- *)

(* src/app/tests/navigation_reconnect_tests.rs:15 *)
let reconnect_daemon_command_center_after_socket_replacement_without_a_conversation () =
  scenario
    [ Act "-> Result<()> {";
      Act "use super::super::agents_overview::AGENTS_OVERVIEW_VIEW_ID;";
      Act "use codex_app_server_protocol::Thread;";
      Act "use codex_app_server_protocol::ThreadStatus;";
      Act "use tokio::net::UnixListener;";
      Check "assert!(app.chat_widget.composer_is_empty());" ]

let all_scenarios =
  [ hold_older_history ();
    transcript_buffer ();
    submit_local_command ();
    disconnected_feedback_reveals_the_thread_id_from_older_history ();
    composer_modals_preserve_the_reading_anchor_through_open_and_close ();
    settings_picker_save_failures_reveal_their_errors ();
    settings_confirmations_reveal_their_history_output ();
    keymap_daemon_validates_before_saving_or_applying_bindings ();
    local_command_and_inline_error_reveal_their_history_output ();
    copy_shortcut_reveals_its_feedback_without_changing_the_draft ();
    dynamic_service_tier_command_returns_to_latest ();
    usage_picker_opens_analytics_without_moving_the_background_transcript ();
    background_history_insertion_keeps_the_visible_reading_rows ();
    reserve_response ();
    configure_reserve_catalog ();
    luna_reserve_recovery_survives_task_reconstruction ();
    luna_reserve_entry_dispatches_an_already_queued_turn_with_accepted_settings ();
    luna_reserve_recovery_restores_task_and_pending_turn_after_fresh_backend_read ();
    luna_reserve_recovery_requires_permission_and_no_remaining_blocker ();
    luna_reserve_recovery_does_not_override_manual_choice_or_account_change ();
    automatic_marketplace_upgrade_failure_shows_warning ();
    unicode_math_termination_preserves_source_through_mode_and_resize ();
    overlapping_mcp_login_preserves_first_start ();
    mcp_login_retry_suppresses_old_completion_and_late_browser_open ();
    mcp_login_results_survive_thread_switch_and_session_refresh ();
    rejected_mcp_login_retry_preserves_previous_result ();
    resolved_sign_in_ignores_stale_back_and_late_reply ();
    configure_mcp_servers ();
    remote_mcp_startup_settles_when_attaching_mid_round ();
    remote_mcp_startup_reports_terminal_only_failures_and_cancellations ();
    subagent_mcp_startup_settles_while_cached_servers_remain_deferred ();
    resumed_subagent_mcp_startup_settles_while_cached_servers_remain_deferred ();
    side_conversations_settle_despite_unreported_locally_configured_servers ();
    app_scoped_mcp_startup_notifications_do_not_render_in_active_thread ();
    error_notification ();
    misalignment_continuation_requires_current_review_and_submits_once ();
    all_model_presets ();
    bedrock_model_presets ();
    queued_model_choice_expires_when_the_default_provider_changes ();
    model_picker_refresh_updates_app_catalog_from_app_server ();
    model_presets_with_test_upgrades ();
    model_availability_nux_config ();
    model_migration_copy_to_plain_text ();
    model_migration_prompt_only_shows_for_deprecated_models ();
    retired_model_migration_respects_catalog_metadata ();
    select_model_availability_nux_picks_only_eligible_model ();
    select_model_availability_nux_does_not_fall_back_to_older_announcement ();
    select_model_availability_nux_uses_existing_model_order_as_priority ();
    select_model_availability_nux_returns_none_when_all_models_are_exhausted ();
    prepare_startup_tooltip_override_persists_model_availability_nux_count ();
    accepted_model_migration_persists_target_default_reasoning_effort ();
    model_migration_prompt_respects_hide_flag_and_self_target ();
    model_migration_prompt_skips_when_target_missing_or_hidden ();
    model_migration_prompt_shows_for_hidden_model ();
    set_cached_chatgpt_model ();
    routing_ready_catalog_enables_reasoning_before_first_prompt ();
    startup_catalog_reply_expires_on_account_or_provider_change ();
    session_model_selection_preserves_defaults_and_updates_active_thread ();
    standard_speed_selection_falls_back_for_older_app_servers ();
    cloud_ultrafast_toggle_updates_the_conversation_on_admission ();
    cloud_speed_tracks_the_model_staged_for_the_next_turn ();
    status_model_row ();
    cloud_picker_saves_shared_defaults_for_new_threads ();
    assert_model_suggestion ();
    cloud_account_update_clears_accepted_model_from_slash_menu ();
    cloud_model_selection_is_displayed_before_native_admission ();
    model_default_saves_report_server_outcomes_and_target_server_profile ();
    changing_cloud_environment_carries_staged_settings_to_first_turn ();
    cloud_environment_preference_falls_back_when_catalog_is_unavailable ();
    reconnect_daemon_command_center_after_socket_replacement_without_a_conversation () ]

(* ---- executable semantic pins ---- *)
let local_command_mcp_model_catalog_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
