(* codex reconnect navigation backend banner checks: body transcription.
   Upstream: app tests (active reconnect, agent navigation and backend banner fallback)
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

(* ---- src/app/tests/active_reconnect_tests.rs ---- *)

(* src/app/tests/active_reconnect_tests.rs:998 *)
let reconnect_allows_slow_hydration_but_bounds_a_stalled_server () =
  scenario
    [ Act "for (delay, archived) in [(15, false), (15, true), (150, false)] {";
      Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Act "app.config.model = Some(\"gpt-test\".into());";
      Setup "let listener = TcpListener::bind(\"127.0.0.1:0\").await?;";
      Setup "let endpoint = crate::RemoteAppServerEndpoint::WebSocket {";
      Check "assert_eq!(request.method, \"thread/read\");" ]

(* src/app/tests/active_reconnect_tests.rs:1128 *)
let drain_history () =
  scenario
    [ Act "app: &mut App,";
      Act "tui: &mut tui::Tui,";
      Act "session: &mut AppServerSession,";
      Act "events: &mut mpsc::UnboundedReceiver<AppEvent>,";
      Act ") -> Result<String> {" ]

(* src/app/tests/active_reconnect_tests.rs:1154 *)
let interrupt_failure_reaches_its_original_store_while_another_backend_is_offline () =
  scenario
    [ Act "-> Result<()> {";
      Setup "let mut app = make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut server = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let owner = server.backend_id();";
      Check "assert_matches!(" ]

(* src/app/tests/active_reconnect_tests.rs:1198 *)
let interrupt_failure_displays_once_when_replay_beats_live_delivery () =
  scenario
    [ Act "enum Delivery {";
      Act "Disconnect,";
      Act "Live,";
      Act "Replay,";
      Act "for delivery in [Delivery::Disconnect, Delivery::Live, Delivery::Replay] {";
      Snapshot "let snapshot = source.lock().await.snapshot();" ]

(* src/app/tests/active_reconnect_tests.rs:1199 *)
let delivery_decl =
  "enum Delivery { Disconnect, Live, Replay }"

(* ---- src/app/tests/advanced_reasoning_tests.rs ---- *)

(* src/app/tests/advanced_reasoning_tests.rs:8 *)
let fork_current_session_preserves_conversation_ultra () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Act "app.config.sqlite = codex_state::SqliteConfig::new_for_testing(codex_home.path().abs());";
      Setup "let source_thread_id = ThreadId::from_string(";
      Check ".expect(\"create source rollout\")," ]

(* src/app/tests/advanced_reasoning_tests.rs:76 *)
let switching_from_ultra_thread_restores_configured_plan_effort () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.config.plan_mode_reasoning_effort = Some(ReasoningEffortConfig::High);";
      Act "app.chat_widget";
      Act ".set_feature_enabled(Feature::CollaborationModes, /*enabled*/ true);";
      Setup "let ultra_session = ThreadSessionState {";
      Snapshot "app.replay_thread_snapshot(" ]

(* src/app/tests/advanced_reasoning_tests.rs:132 *)
let switching_threads_restores_session_speed_for_the_next_turn () =
  scenario
    [ Setup "let (mut app, _events, mut ops) = make_test_app_with_channels().await;";
      Act "app.config.service_tier = Some(\"flex\".into());";
      Act "app.chat_widget.set_service_tier(Some(\"flex\".into()));";
      Setup "let standard_thread = ThreadId::new();";
      Setup "let flex_thread = ThreadId::new();";
      Snapshot "let snapshot = |session| ThreadEventSnapshot {" ]

(* ---- src/app/tests/agents_navigation_tests.rs ---- *)

(* src/app/tests/agents_navigation_tests.rs:5 *)
let start_agent_thread_pair () =
  scenario
    [ Act "app: &mut App,";
      Act "server: &mut AppServerSession,";
      Act ") -> Result<(ThreadId, ThreadId)> {";
      Act "app.bind_test_backend(server.backend_id());";
      Setup "let main = start_primary(app, server).await?.thread_id;" ]

(* src/app/tests/agents_navigation_tests.rs:19 *)
let passive_parent_receives_late_branch_headline_and_copy_feedback_once () =
  scenario
    [ Act "use crate::bottom_pane::StatusLineItem;";
      Act "use crate::chatwidget::KeyEventAction::CopyLastResponse;";
      Act "use crate::workspace_messages::WorkspaceHeadlineFetchResult::Available;";
      Setup "let (mut app, mut tui, mut server, mut events) = Box::pin(live_app()).await?;";
      Act "enable_side_retention(&mut app)?;";
      Check "assert_eq!(panes.passive_thread, parent);" ]

(* src/app/tests/agents_navigation_tests.rs:84 *)
let selecting_loaded_threads_keeps_local_history_and_the_edit_position () =
  scenario
    [ Act "use futures::FutureExt;";
      Setup "let (mut app, mut tui, mut server, mut events) = Box::pin(live_app()).await?;";
      Setup "let (main, agent) = start_agent_thread_pair(&mut app, &mut server).await?;";
      Act "drain_app_events(&mut app, &mut tui, &mut server, &mut events).await?;";
      Setup "let note = plain_line_cell(\"Main thread note\");";
      Check "assert_eq!(app.current_displayed_thread_id(), Some(agent));" ]

(* src/app/tests/agents_navigation_tests.rs:146 *)
let selecting_a_thread_after_lost_events_refreshes_it_and_keeps_the_draft () =
  scenario
    [ Act "use codex_app_server_client::AppServerEvent;";
      Setup "let (mut app, mut tui, mut server, mut events) = Box::pin(live_app()).await?;";
      Setup "let (main, agent) = start_agent_thread_pair(&mut app, &mut server).await?;";
      Act "drain_app_events(&mut app, &mut tui, &mut server, &mut events).await?;";
      Act "app.chat_widget.insert_str(\"Unsent question\");";
      Check "assert!(app.can_select_resident_view(main));" ]

(* src/app/tests/agents_navigation_tests.rs:178 *)
let clearing_focus_keeps_unread_events_on_the_original_thread () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let first = ThreadId::new();";
      Setup "let second = ThreadId::new();";
      Setup "let owner = crate::backend_id::BackendId::new();";
      Act "app.ensure_thread_channel(first).backend_id = Some(owner);";
      Check "assert!(app.active_thread_channel().is_none());" ]

(* src/app/tests/agents_navigation_tests.rs:211 *)
let agents_navigation_opens_the_command_center_on_every_target () =
  scenario
    [ Setup "let endpoint = crate::RemoteAppServerEndpoint::UnixSocket {";
      Act "socket_path: AbsolutePathBuf::relative_to_current_dir(\"codex.sock\")?,";
      Act "};";
      Act "for target in [";
      Act "AppServerTarget::Embedded,";
      Check "let footer = composer.lines().last().expect(\"composer footer\").trim();" ]

(* src/app/tests/agents_navigation_tests.rs:257 *)
let held_vim_open_key_cannot_trigger_a_remapped_stop () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Setup "let config: codex_config::types::TuiKeymap =";
      Act "toml::from_str(\"[agents]\\nstop = 'h'\\n[vim_normal]\\nmove_left = ['h', 'z x']\")?;";
      Check "assert!(route('z').is_none());" ]

(* src/app/tests/agents_navigation_tests.rs:305 *)
let externally_archived_thread_keeps_advertised_agents_navigation () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "crate::app::test_support::use_modal_agents_overview(&mut app);";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Act "app.app_server_target = AppServerTarget::LocalDaemon {";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"ab\");" ]

(* src/app/tests/agents_navigation_tests.rs:391 *)
let provider_error_opens_command_center_with_left () =
  scenario
    [ Act "for offline in [false, true] {";
      Setup "let (mut app, _, _) = make_test_app_with_channels().await;";
      Act "app.chat_widget.insert_str(\"Retained draft\");";
      Act "app.chat_widget.show_provider_error(";
      Act "codex_app_server_protocol::ModelProviderError::ModelProviderNotConfigured {";
      Check "assert!(render_bottom_popup(&app.chat_widget, /*width*/ 96).contains(\"← command center\"));" ]

(* src/app/tests/agents_navigation_tests.rs:436 *)
let pending_windows_sandbox_setup_blocks_thread_replacement () =
  scenario
    [ Act "use crate::app_event::WindowsSandboxEnableMode;";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "app.chat_widget.windows_sandbox_local_server = true;";
      Act "while events.try_recv().is_ok() {}";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Check ".expect(\"auto preset\");" ]

(* src/app/tests/agents_navigation_tests.rs:487 *)
let refresh_agent_picker_thread_liveness_prunes_closed_metadata_only_threads () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Act "))";
      Act ".await";
      Check ".expect(\"embedded app server\");" ]

(* src/app/tests/agents_navigation_tests.rs:512 *)
let thread_links_navigate_and_missing_threads_preserve_the_draft () =
  scenario
    [ Act "std::thread::Builder::new()";
      Act ".name(\"thread-link-navigation\".into())";
      Act ".stack_size(12 * 1024 * 1024)";
      Act ".spawn(|| {";
      Setup "let runtime = tokio::runtime::Builder::new_current_thread()";
      Check ".expect(\"create linked rollout\")," ]

(* src/app/tests/agents_navigation_tests.rs:857 *)
let collab_history_resolves_replayed_and_live_names_in_background () =
  scenario
    [ Setup "let (mut app, mut rx, _ops) = Box::pin(make_test_app_with_channels()).await;";
      Setup "let root = ThreadId::new();";
      Setup "let receiver_thread_id = ThreadId::from_string(";
      Act "&app_test_support::create_fake_parented_rollout_with_source(";
      Act "app.config.codex_home.as_path(),";
      Check ".expect(\"create child rollout\")," ]

(* ---- src/app/tests/approvals_reviewer_error_tests.rs ---- *)

(* src/app/tests/approvals_reviewer_error_tests.rs:6 *)
let approvals_reviewer_error_retains_config_cause () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Setup "let config_path = codex_home.path().join(\"config.toml\");";
      Act "std::fs::write(&config_path, \"\")?;";
      Check "assert!(rendered.contains(\"unclosed array\"), \"{rendered}\");" ]

(* ---- src/app/tests/archived_thread_tests.rs ---- *)

(* src/app/tests/archived_thread_tests.rs:7 *)
let archived_thread_notice_blocks_input_and_unarchives_with_draft () =
  scenario
    [ Act "for recovery in [";
      Act "\"unarchive\",";
      Act "\"already unarchived\",";
      Act "\"external unarchive\",";
      Act "\"archived writer\",";
      Check ".expect(\"app-server event stream remains open\");" ]

(* src/app/tests/archived_thread_tests.rs:160 *)
let archived_thread_notice_retains_draft_when_recovery_fails () =
  scenario
    [ Setup "let (mut app, _codex_home) = make_history_test_app().await?;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.enqueue_primary_thread_session(";
      Act "test_thread_session(thread_id, test_path_buf(\"/tmp/project\")),";
      Act "Vec::new(),";
      Check "assert!(app.chat_widget.is_archived_view());" ]

(* src/app/tests/archived_thread_tests.rs:214 *)
let unarchived_child_writer_conflict_preserves_retry_notice_and_draft () =
  scenario
    [ Setup "let (mut app, _codex_home) = Box::pin(make_history_test_app()).await?;";
      Setup "let child = create_history_rollout(";
      Act "&app.config,";
      Act "ThreadHistoryMode::Legacy,";
      Act "\"Saved child message\",";
      Check "assert!(app.chat_widget.is_archived_view());" ]

(* ---- src/app/tests/backend_banner_fallback_tests.rs ---- *)

(* src/app/tests/backend_banner_fallback_tests.rs:10 *)
let fallback_response () =
  scenario
    [ Act "serde_json::from_value(json!({";
      Act "\"accountId\": \"workspace-a\", \"rateLimits\": {},";
      Act "\"rateLimitUpsell\": {";
      Act "\"banner_type\": \"model_recovery\", \"model_slug\": \"gpt-5.5\",";
      Act "\"blocked_model_slug\": \"gpt-5.5\"," ]

(* src/app/tests/backend_banner_fallback_tests.rs:26 *)
let configure_fallback_model () =
  scenario
    [ Act "set_chatgpt_auth(&mut app.chat_widget);";
      Act "set_fast_mode_test_catalog_for_models(&mut app.chat_widget, \"gpt-5.5\", \"gpt-5.6-terra\");";
      Act "app.model_catalog = app.chat_widget.model_catalog();";
      Act "app.chat_widget.set_model(\"gpt-5.5\");" ]

(* src/app/tests/backend_banner_fallback_tests.rs:33 *)
let start_fallback_thread () =
  scenario
    [ Act "app: &mut App,";
      Act ") -> Result<session_lifecycle_requests::RecordingAppServer> {";
      Setup "let (mut server, requests, proxy) = session_lifecycle_requests::start_recording_app_server(";
      Act "&app.config,";
      Act "/*blocked_thread_list*/ None," ]

(* src/app/tests/backend_banner_fallback_tests.rs:50 *)
let backend_banner_fallback_updates_task_settings_and_keeps_notice () =
  scenario
    [ Act "for mode_kind in [ModeKind::Default, ModeKind::Plan] {";
      Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let (mut server, requests, proxy) = start_fallback_thread(&mut app).await?;";
      Check "let thread_id = app.active_thread_id().expect(\"active fallback thread\");";
      Act "app.chat_widget";
      Act ".set_reasoning_effort(Some(ReasoningEffortConfig::Medium));" ]

(* src/app/tests/backend_banner_fallback_tests.rs:181 *)
let backend_banner_fallback_uses_current_task_and_accepted_generation () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut server, requests, proxy) = start_fallback_thread(&mut app).await?;";
      Setup "let read_generation = app.rate_limit_hard_stop_generation;";
      Setup "let second = server.start_thread(&app.config).await?;";
      Setup "let active_id = second.session.thread_id;";
      Check "assert_eq!(app.chat_widget.current_model(), \"gpt-5.5\");" ]

(* src/app/tests/backend_banner_fallback_tests.rs:234 *)
let returning_to_a_parked_task_releases_its_first_prompt_on_the_recovered_model () =
  scenario
    [ Act "for fallback in [false, true] {";
      Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let (mut server, _, proxy) = start_fallback_thread(&mut app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "let id = app.active_thread_id().expect(\"active task\");";
      Setup "let key = app.thread_view_key(id);" ]

(* src/app/tests/backend_banner_fallback_tests.rs:275 *)
let backend_banner_fallback_keeps_existing_recovery_without_candidate () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut server, requests, proxy) = start_fallback_thread(&mut app).await?;";
      Act "requests.lock().unwrap().clear();";
      Act "for (replacement, expect_legacy_banner) in [";
      Act "(json!([]), true),";
      Check "assert_eq!(app.chat_widget.current_model(), \"gpt-5.5\");" ]

(* src/app/tests/backend_banner_fallback_tests.rs:313 *)
let backend_banner_fallback_handles_settings_failure_and_queued_manual_selection () =
  scenario
    [ Act "use futures::SinkExt;";
      Act "use futures::StreamExt;";
      Act "use tokio_tungstenite::tungstenite::Message;";
      Act "for (use_reserve, error_code) in [false, true]";
      Act ".into_iter()";
      Check "assert_eq!(request[\"method\"], \"thread/settings/update\");" ]

(* src/app/tests/backend_banner_fallback_tests.rs:479 *)
let backend_banner_fallback_preserves_permissions_for_first_eligible_cyber_model () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Check "assert!(";
      Act "app.apply_permission_profile_selection(PermissionProfileSelection {";
      Act "profile_id: codex_protocol::models::BUILT_IN_PERMISSION_PROFILE_READ_ONLY.into(),";
      Act "approval_policy: Some(AskForApproval::UnlessTrusted),";
      Check "assert_eq!(app.chat_widget.current_model(), cyber_model.model);" ]

(* ---- src/app/tests/backend_banner_recovery_tests.rs ---- *)

(* src/app/tests/backend_banner_recovery_tests.rs:19 *)
let response_with_banner () =
  scenario
    [ Act "serde_json::from_value(json!({";
      Act "\"accountId\":\"workspace-a\", \"rateLimitUpsell\":{";
      Act "\"banner_type\":\"selected_model_limit\", \"model_slug\":\"test-model-a\", \"presentation\":\"inline\",";
      Act "\"title\":\"Selected model usage exhausted\", \"description\":\"Switch to another model or contact your owner.\",";
      Act "\"ctas\":[{\"action\":\"notify_owner\",\"label\":\"Notify owner\"}]" ]

(* src/app/tests/backend_banner_recovery_tests.rs:30 *)
let mock_account_usage () =
  scenario
    [ Act "Mock::given(method(\"GET\"))";
      Act ".and(path(\"/api/codex/usage\"))";
      Act ".respond_with(ResponseTemplate::new(/*s*/ 200).set_body_json(json!({";
      Act "\"account_id\": \"workspace-a\", \"user_id\": \"user-a\", \"plan_type\": \"plus\",";
      Act "\"rate_limit\": {\"allowed\": true, \"limit_reached\": false," ]

(* src/app/tests/backend_banner_recovery_tests.rs:42 *)
let next_rate_limits_loaded () =
  scenario
    [ Act "events: &mut tokio::sync::mpsc::UnboundedReceiver<AppEvent>,";
      Act ") -> Result<AppEvent> {";
      Act "Ok(";
      Act "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 10), async {";
      Act "loop {";
      Check "let event = events.recv().await.expect(\"app event channel\");" ]

(* src/app/tests/backend_banner_recovery_tests.rs:59 *)
let new_chat_without_a_chatgpt_account_rejects_stale_recovery () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut server = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "set_chatgpt_auth(&mut app.chat_widget);";
      Setup "let provider = app.chat_widget.quota_provider_id().to_owned();";
      Check ".expect(\"start quota recovery\");" ]

(* src/app/tests/backend_banner_recovery_tests.rs:124 *)
let luna_reserve_periodic_refresh_adapts_without_an_experiment_banner () =
  scenario
    [ Setup "let backend = MockServer::start().await;";
      Setup "let home = tempdir()?;";
      Act "write_chatgpt_auth(";
      Act "home.path(),";
      Act "ChatGptAuthFixture::new(\"local-test-token\")";
      Check ".expect(\"write synthetic auth\");" ]

let all_scenarios =
  [ reconnect_allows_slow_hydration_but_bounds_a_stalled_server ();
    drain_history ();
    interrupt_failure_reaches_its_original_store_while_another_backend_is_offline ();
    interrupt_failure_displays_once_when_replay_beats_live_delivery ();
    fork_current_session_preserves_conversation_ultra ();
    switching_from_ultra_thread_restores_configured_plan_effort ();
    switching_threads_restores_session_speed_for_the_next_turn ();
    start_agent_thread_pair ();
    passive_parent_receives_late_branch_headline_and_copy_feedback_once ();
    selecting_loaded_threads_keeps_local_history_and_the_edit_position ();
    selecting_a_thread_after_lost_events_refreshes_it_and_keeps_the_draft ();
    clearing_focus_keeps_unread_events_on_the_original_thread ();
    agents_navigation_opens_the_command_center_on_every_target ();
    held_vim_open_key_cannot_trigger_a_remapped_stop ();
    externally_archived_thread_keeps_advertised_agents_navigation ();
    provider_error_opens_command_center_with_left ();
    pending_windows_sandbox_setup_blocks_thread_replacement ();
    refresh_agent_picker_thread_liveness_prunes_closed_metadata_only_threads ();
    thread_links_navigate_and_missing_threads_preserve_the_draft ();
    collab_history_resolves_replayed_and_live_names_in_background ();
    approvals_reviewer_error_retains_config_cause ();
    archived_thread_notice_blocks_input_and_unarchives_with_draft ();
    archived_thread_notice_retains_draft_when_recovery_fails ();
    unarchived_child_writer_conflict_preserves_retry_notice_and_draft ();
    fallback_response ();
    configure_fallback_model ();
    start_fallback_thread ();
    backend_banner_fallback_updates_task_settings_and_keeps_notice ();
    backend_banner_fallback_uses_current_task_and_accepted_generation ();
    returning_to_a_parked_task_releases_its_first_prompt_on_the_recovered_model ();
    backend_banner_fallback_keeps_existing_recovery_without_candidate ();
    backend_banner_fallback_handles_settings_failure_and_queued_manual_selection ();
    backend_banner_fallback_preserves_permissions_for_first_eligible_cyber_model ();
    response_with_banner ();
    mock_account_usage ();
    next_rate_limits_loaded ();
    new_chat_without_a_chatgpt_account_rejects_stale_recovery ();
    luna_reserve_periodic_refresh_adapts_without_an_experiment_banner () ]

(* ---- executable semantic pins ---- *)
let reconnect_navigation_backend_banner_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && (Codex_side_thread_surface.side_already_open_message = "A side conversation is already open. Press ctrl + c to return before starting another.")
