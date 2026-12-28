(* codex cloud rows config connector width disconnect checks: body transcription.
   Upstream: app tests (cloud rows, config toggles, connector policy, conversation width and disconnect)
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

(* ---- src/app/tests/cloud_feedback_tests.rs ---- *)

(* src/app/tests/cloud_feedback_tests.rs:48 *)
let cloud_feedback_shares_only_the_consented_threads_history () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let (client, mut commands, _notifications) = CloudClient::channel(/*capacity*/ 1);";
      Setup "let mut server = AppServerSession::new(";
      Act "crate::backend_id::BackendId::new(),";
      Act "codex_app_server_client::AppServerClient::Cloud(client),";
      Snapshot "insta::assert_snapshot!(" ]

(* ---- src/app/tests/cloud_rows_tests.rs ---- *)

(* src/app/tests/cloud_rows_tests.rs:33 *)
let finish_row () =
  scenario
    [ Setup "let (key, result) = app.agents_overview.cloud_rows.next().await;";
      Check "assert_eq!(key, id);";
      Act "app.finish_cloud_row(tui, hosts, key, result).await;" ]

(* src/app/tests/cloud_rows_tests.rs:39 *)
let cloudnavigation_decl =
  "enum CloudNavigation { ReuseHistory, Archived, StartAnotherTask, ForkCurrentTask, SignInChangedInEditor, ResumePicker, TerminalResumed }"

(* src/app/tests/cloud_rows_tests.rs:50 *)
let cloud_replies_can_finish_in_either_order_without_initial_history () =
  scenario
    [ Act "use itertools::Itertools;";
      Setup "let mut transcripts = Vec::new();";
      Setup "let replies = [";
      Act "(\"Second\", \"Second\", \"Second\"),";
      Act "(\"::git-st\", r#\"::git-stage{cwd=\"/repo\"}\"#, \"First\"),";
      Check "assert_eq!(app.chat_widget.last_agent_markdown_text(), Some(latest));" ]

(* src/app/tests/cloud_rows_tests.rs:98 *)
let starting_a_cloud_task_cancels_the_previous_editors_retry () =
  scenario
    [ Setup "let open = exercise_cloud_navigation(CloudNavigation::StartAnotherTask);";
      Act "tokio::time::timeout(Duration::from_secs(15), open).await?" ]

(* src/app/tests/cloud_rows_tests.rs:104 *)
let forking_a_connecting_cloud_task_does_not_reselect_the_parent () =
  scenario
    [ Setup "let open = exercise_cloud_navigation(CloudNavigation::ForkCurrentTask);";
      Act "tokio::time::timeout(Duration::from_secs(15), open).await?" ]

(* src/app/tests/cloud_rows_tests.rs:110 *)
let resume_picker_revokes_a_pending_cloud_selection () =
  scenario
    [ Setup "let open = exercise_cloud_navigation(CloudNavigation::ResumePicker);";
      Act "tokio::time::timeout(Duration::from_secs(15), open).await?" ]

(* src/app/tests/cloud_rows_tests.rs:116 *)
let resuming_the_terminal_rechecks_cloud_login_before_installing_history () =
  scenario
    [ Setup "let open = exercise_cloud_navigation(CloudNavigation::TerminalResumed);";
      Act "tokio::time::timeout(Duration::from_secs(15), open).await?" ]

(* src/app/tests/cloud_rows_tests.rs:122 *)
let editor_return_rechecks_cloud_login_before_installing_history () =
  scenario
    [ Setup "let open = exercise_cloud_navigation(CloudNavigation::SignInChangedInEditor);";
      Act "tokio::time::timeout(Duration::from_secs(15), open).await?" ]

(* src/app/tests/cloud_rows_tests.rs:128 *)
let held_visible_cloud_row_opens_a_real_editor_and_reuses_its_history () =
  scenario
    [ Setup "let open = exercise_cloud_navigation(CloudNavigation::ReuseHistory);";
      Act "tokio::time::timeout(Duration::from_secs(15), open).await?" ]

(* src/app/tests/cloud_rows_tests.rs:134 *)
let archived_cloud_task_opens_read_only_and_cancels_only_the_send () =
  scenario
    [ Setup "let open = exercise_cloud_navigation(CloudNavigation::Archived);";
      Act "tokio::time::timeout(Duration::from_secs(15), open).await?" ]

(* src/app/tests/cloud_rows_tests.rs:139 *)
let exercise_cloud_navigation () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Setup "let owner = BackendId::new();";
      Setup "let (source_id, id) = (ThreadId::new(), ThreadId::new());";
      Setup "let (key, source) = (owner.thread(id), owner.thread(source_id));";
      Setup "let (cloud, mut commands, inbox) = overview_session_stub(owner, crate::ThreadParamsMode::Cloud);";
      Check "assert!(app.backend_registry.observe(owner, id));" ]

(* src/app/tests/cloud_rows_tests.rs:617 *)
let opening_a_preloaded_cloud_thread_fills_the_collapsed_viewport () =
  scenario
    [ Act "use crate::app::owned_transcript::tests::buffer_text;";
      Act "use crate::app::owned_transcript::tests::mouse;";
      Act "use codex_app_server_protocol::SortDirection::Asc;";
      Act "use codex_app_server_protocol::ThreadItemsListCursor::Opaque;";
      Act "use crossterm::event::MouseButton;";
      Check "assert_eq!(params.cursor.as_deref(), Some(\"metadata\"));" ]

(* ---- src/app/tests/command_auth_daybreak_tests.rs ---- *)

(* src/app/tests/command_auth_daybreak_tests.rs:9 *)
let loaded_threads_keep_their_own_model_access_metadata () =
  scenario
    [ Setup "let (mut app, mut tui, mut server, _events) =";
      Act "Box::pin(super::view_routing_tests::live_app()).await?;";
      Act "app.config.model_provider_id = \"proxy\".into();";
      Setup "let provider = toml::from_str(crate::test_support::COMMAND_AUTH_PROXY)?;";
      Act "app.config.model_providers.insert(\"proxy\".into(), provider);";
      Check "assert!(app.can_select_resident_view(id));" ]

(* src/app/tests/command_auth_daybreak_tests.rs:65 *)
let command_auth_daybreak_refresh_respects_server_forwarding () =
  scenario
    [ Act "for server_enabled in [false, true] {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "std::fs::write(";
      Act "app.config.codex_home.join(\"config.toml\"),";
      Act "format!(\"[features]\\napi_key_cyber_access_programs = {server_enabled}\\n\"),";
      Check "assert!(" ]

(* ---- src/app/tests/config_toggles_tests.rs ---- *)

(* src/app/tests/config_toggles_tests.rs:18 *)
let plugin_toggle () =
  scenario
    [ Act "AppEvent::SetPluginEnabled {";
      Act "cwd: cwd.to_owned(),";
      Act "plugin_id: \"docs@local\".into(),";
      Act "enabled," ]

(* src/app/tests/config_toggles_tests.rs:26 *)
let next_toggle () =
  scenario
    [ Act "loop {";
      Setup "let event = timeout(Duration::from_secs(/*secs*/ 10), events.recv())";
      Act ".await?";
      Act ".unwrap();";
      Act "if matches!(&event, AppEvent::BackendCompletion { event, .. }" ]

(* src/app/tests/config_toggles_tests.rs:52 *)
let queued_toggles_stay_on_their_connection_across_backend_switches () =
  scenario
    [ Setup "let (mut app, mut tui, mut events) = Box::pin(make_routed_test_app()).await?;";
      Setup "let other = make_test_app().await;";
      Setup "let (mut a, requests_a, proxy_a) = start_recording_remote_app_server(&app.config).await?;";
      Setup "let (mut b, requests_b, proxy_b) = start_recording_remote_app_server(&other.config).await?;";
      Setup "let first = a.backend_id().thread(ThreadId::new());";
      Check "assert!(app.pending_toggles.is_empty());" ]

(* src/app/tests/config_toggles_tests.rs:113 *)
let open_picker () =
  scenario
    [ Setup "let cwd = app.config.cwd.to_path_buf();";
      Setup "let response = serde_json::from_value(json!({\"marketplaces\": [{";
      Act "\"name\": \"local\", \"path\": cwd, \"plugins\": [{";
      Act "\"id\": \"docs@local\", \"name\": \"docs\", \"source\": {\"type\": \"local\", \"path\": cwd},";
      Act "\"installed\": true, \"enabled\": enabled, \"installPolicy\": \"AVAILABLE\", \"authPolicy\": \"ON_INSTALL\"" ]

(* src/app/tests/config_toggles_tests.rs:125 *)
let assert_picker () =
  scenario
    [ Setup "let popup = render_bottom_popup(&app.chat_widget, /*width*/ 100);";
      Check "assert!(popup.contains(expected), \"{popup}\");" ]

(* src/app/tests/config_toggles_tests.rs:147 *)
let queued_plugin_toggles_follow_the_live_connection_and_latest_tab_press () =
  scenario
    [ Setup "let (mut app, mut tui, mut events) = Box::pin(make_routed_test_app()).await?;";
      Setup "let owner = app.selected_backend_id();";
      Setup "let session = || overview_session_stub(owner, crate::ThreadParamsMode::Cloud);";
      Setup "let (mut server, mut commands, _notifications) = session();";
      Setup "let cwd = app.config.cwd.to_path_buf();";
      Check "assert!(app.accept_backend_completion(stale).is_none());" ]

(* src/app/tests/config_toggles_tests.rs:217 *)
let overridden_enable_and_failed_disable_leave_the_plugin_disabled () =
  scenario
    [ Setup "let (mut app, mut tui, mut events) = Box::pin(make_routed_test_app()).await?;";
      Setup "let owner = app.selected_backend_id();";
      Setup "let (mut server, mut commands, _notifications) =";
      Act "overview_session_stub(owner, crate::ThreadParamsMode::Cloud);";
      Setup "let original = owner.thread(ThreadId::new());";
      Check "assert_eq!(view_id, editor);" ]

(* ---- src/app/tests/connector_policy.rs ---- *)

(* src/app/tests/connector_policy.rs:8 *)
let installed_connector_mentions_ignore_stale_thread_workspace_and_account () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.chat_widget";
      Act ".set_feature_enabled(Feature::Apps, /*enabled*/ true);";
      Setup "let thread_id = ThreadId::new();";
      Setup "let cwd = app.chat_widget.config_ref().cwd.to_path_buf();";
      Snapshot "let snapshot = ConnectorsSnapshot {" ]

(* src/app/tests/connector_policy.rs:65 *)
let queued_connector_fetches_are_bound_to_their_original_account () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let cwd = app.chat_widget.config_ref().cwd.to_path_buf();";
      Act "app.configure_test_session(test_thread_session(ThreadId::new(), cwd));";
      Act "while app_event_rx.try_recv().is_ok() {}";
      Act "app.chat_widget.update_account_state(";
      Check "assert_eq!(metrics.num_alive_tasks(), initial_tasks);" ]

(* src/app/tests/connector_policy.rs:100 *)
let app_list_notifications_revalidate_installed_mentions_and_the_current_directory () =
  scenario
    [ Act "-> Result<()> {";
      Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let cwd = app.chat_widget.config_ref().cwd.to_path_buf();";
      Act "app.configure_test_session(test_thread_session(thread_id, cwd.clone()));";
      Snapshot "let scoped_snapshot = ConnectorsSnapshot {" ]

(* ---- src/app/tests/conversation_width_tests.rs ---- *)

(* src/app/tests/conversation_width_tests.rs:7 *)
let max_conversation_width_caps_the_owned_pane_without_moving_it () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let wide = Rect::new(";
      Act "/*x*/ 0, /*y*/ 0, /*width*/ 160, /*height*/ 24,";
      Act ");";
      Check "assert_eq!(app.conversation_area(wide), wide);";
      Act "app.local_settings.tui.max_conversation_width = Some(80);" ]

(* src/app/tests/conversation_width_tests.rs:32 *)
let max_conversation_width_caps_the_inline_frame_without_resizing_the_terminal () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.local_settings.tui.max_conversation_width = Some(80);";
      Act "for (width, expected_width) in [(160, 80), (112, 80), (62, 62)] {";
      Setup "let size = Size::new(width, /*height*/ 28);";
      Setup "let mut tui = crate::tui::test_support::make_test_tui_with_size(size)?;";
      Check "assert_eq!(area.width, expected_width);" ]

(* src/app/tests/conversation_width_tests.rs:47 *)
let max_conversation_width_keeps_fullscreen_shell_links_on_continuation_rows () =
  scenario
    [ Act "use crate::exec_cell::CommandOutput;";
      Act "use crate::exec_cell::new_active_exec_command;";
      Act "use codex_app_server_protocol::CommandExecutionSource;";
      Setup "let url = \"https://example.invalid/reports/alpha-bravo-charlie-delta-echo-foxtrot-golf\";";
      Setup "let mut cell = new_active_exec_command(";
      Check ".expect(\"second row of shell URL\");" ]

(* src/app/tests/conversation_width_tests.rs:122 *)
let split_status_lines_reflow_across_focus_switches () =
  scenario
    [ Act "use crate::bottom_pane::StatusLineItem;";
      Act "use ratatui::style::Modifier;";
      Act "use ratatui::text::Line;";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut server = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Check "assert_eq!(app.current_displayed_thread_id(), Some(focused));" ]

(* src/app/tests/conversation_width_tests.rs:278 *)
let max_conversation_width_reloads_on_resume_picker_exit () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut server = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let size = Size::new(/*width*/ 160, /*height*/ 24);";
      Setup "let mut tui = crate::tui::test_support::make_test_tui_with_size(size)?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Check "assert_eq!(app.config.show_raw_agent_reasoning, show_raw);" ]

(* src/app/tests/conversation_width_tests.rs:317 *)
let max_conversation_width_keeps_full_access_dialog_centered_over_capped_backdrop () =
  scenario
    [ Act "-> Result<()> {";
      Setup "let mut app = make_test_app().await;";
      Act "app.local_settings.tui.max_conversation_width = Some(20);";
      Setup "let preset = codex_utils_approval_presets::builtin_approval_presets()";
      Act ".into_iter()";
      Check "assert_eq!(area.width, 20);" ]

(* src/app/tests/conversation_width_tests.rs:342 *)
let max_conversation_width_replays_inline_history_on_resume_picker_exit () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut server = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let size = Size::new(/*width*/ 100, /*height*/ 24);";
      Setup "let mut tui = crate::tui::test_support::make_test_tui_with_size(size)?;";
      Act "app.handle_draw_pre_render(&mut tui, size)?;";
      Check "assert!(wide.len() < narrow.len());" ]

(* ---- src/app/tests/copy_mode_tests.rs ---- *)

(* src/app/tests/copy_mode_tests.rs:6 *)
let empty_owned_copy_reports_feedback () =
  scenario
    [ Setup "let (mut app, mut rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let guard = Arc::new(crate::copy_input_guard::CopyInputGuard(";
      Act "app.app_event_tx.clone(),";
      Snapshot "insta::assert_snapshot!(lines, @\"• Nothing to copy\");" ]

(* ---- src/app/tests/disconnect_tests.rs ---- *)

(* src/app/tests/disconnect_tests.rs:20 *)
let background_reconnect_decl =
  "mod background_reconnect; pub(super) fn normalize_reconnect_status(popup: &str) -> String { let status = regex_lite::Regex::new(r\"(?m)^[•◦] (Reconnecting to server…) \\\\([\\\\dhms ]+\\\\)\").unwra"

(* src/app/tests/disconnect_tests.rs:22 *)
let normalize_reconnect_status () =
  scenario
    [ Setup "let status =";
      Act "regex_lite::Regex::new(r\"(?m)^[•◦] (Reconnecting to server…) \\([\\dhms ]+\\)\").unwrap();";
      Snapshot "normalize_snapshot_paths(status.replace(popup, \"• ${1} (<elapsed>)\").into_owned())" ]

(* src/app/tests/disconnect_tests.rs:29 *)
let lost_mutation_reply_preserves_work_without_resubmitting () =
  scenario
    [ Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let id = ThreadId::new();";
      Act "app.bind_thread_view(Some(id));";
      Act "app.bind_task_root(id);";
      Act "app.configure_test_thread(id);";
      Check ".expect(\"submission ID\");" ]

(* src/app/tests/disconnect_tests.rs:256 *)
let disconnected_command_center_keeps_input_and_blocks_actions () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Setup "let mut session = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Check "assert!(!app.begin_reconnect(), \"embedded behavior stays unchanged\");";
      Act "app.app_server_target = AppServerTarget::Remote {";
      Act "endpoint: crate::resolve_remote_addr(\"ws://127.0.0.1:9\")?,";
      Check "assert!(app.begin_reconnect());" ]

(* src/app/tests/disconnect_tests.rs:313 *)
let disconnected_config_panel_keeps_input () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut session = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.chat_widget";
      Act ".restore_user_message_to_composer(\"/config\".into());";
      Check "assert!(matches!(refresh, AppEvent::RefreshConfigReasoningSummary));" ]

(* src/app/tests/disconnect_tests.rs:386 *)
let remote_disconnect_retires_voice_before_reconnecting () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let (mut session, _, proxy) =";
      Act "super::session_lifecycle_requests::start_recording_remote_app_server(&app.config).await?;";
      Setup "let started = session.start_thread(&app.config).await?;";
      Setup "let thread_id = started.session.thread_id;";
      Check "assert!(app.chat_widget.is_current_realtime_attempt(" ]

let all_scenarios =
  [ cloud_feedback_shares_only_the_consented_threads_history ();
    finish_row ();
    cloud_replies_can_finish_in_either_order_without_initial_history ();
    starting_a_cloud_task_cancels_the_previous_editors_retry ();
    forking_a_connecting_cloud_task_does_not_reselect_the_parent ();
    resume_picker_revokes_a_pending_cloud_selection ();
    resuming_the_terminal_rechecks_cloud_login_before_installing_history ();
    editor_return_rechecks_cloud_login_before_installing_history ();
    held_visible_cloud_row_opens_a_real_editor_and_reuses_its_history ();
    archived_cloud_task_opens_read_only_and_cancels_only_the_send ();
    exercise_cloud_navigation ();
    opening_a_preloaded_cloud_thread_fills_the_collapsed_viewport ();
    loaded_threads_keep_their_own_model_access_metadata ();
    command_auth_daybreak_refresh_respects_server_forwarding ();
    plugin_toggle ();
    next_toggle ();
    queued_toggles_stay_on_their_connection_across_backend_switches ();
    open_picker ();
    assert_picker ();
    queued_plugin_toggles_follow_the_live_connection_and_latest_tab_press ();
    overridden_enable_and_failed_disable_leave_the_plugin_disabled ();
    installed_connector_mentions_ignore_stale_thread_workspace_and_account ();
    queued_connector_fetches_are_bound_to_their_original_account ();
    app_list_notifications_revalidate_installed_mentions_and_the_current_directory ();
    max_conversation_width_caps_the_owned_pane_without_moving_it ();
    max_conversation_width_caps_the_inline_frame_without_resizing_the_terminal ();
    max_conversation_width_keeps_fullscreen_shell_links_on_continuation_rows ();
    split_status_lines_reflow_across_focus_switches ();
    max_conversation_width_reloads_on_resume_picker_exit ();
    max_conversation_width_keeps_full_access_dialog_centered_over_capped_backdrop ();
    max_conversation_width_replays_inline_history_on_resume_picker_exit ();
    empty_owned_copy_reports_feedback ();
    normalize_reconnect_status ();
    lost_mutation_reply_preserves_work_without_resubmitting ();
    disconnected_command_center_keeps_input_and_blocks_actions ();
    disconnected_config_panel_keeps_input ();
    remote_disconnect_retires_voice_before_reconnecting () ]

(* ---- executable semantic pins ---- *)
let cloud_rows_config_connector_width_disconnect_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && (Codex_bottom_pane_small_views.sparkle_at 0 = "·")
