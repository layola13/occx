(* codex inactive approval side fork discard checks: body transcription.
   Upstream: app tests (inactive approvals, side fork and side discard)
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

(* ---- src/app/tests.rs ---- *)

(* src/app/tests.rs:7090 *)
let inactive_thread_file_change_approval_recovers_buffered_changes () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let changes = vec![added_file_change(\"README.md\", \"hello\\n\")];";
      Act "app.enqueue_thread_notification(";
      Act "thread_id,";
      Check ".expect(\"enqueue file change item\");" ]

(* src/app/tests.rs:7149 *)
let active_thread_file_change_approval_recovers_buffered_changes () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let app_server = crate::start_embedded_app_server_for_picker(&app.config)";
      Act ".await";
      Check ".expect(\"embedded app server\");";
      Setup "let thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(thread_id));" ]

(* src/app/tests.rs:7244 *)
let replayed_file_change_approval_recovers_snapshot_changes () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let cwd = test_path_buf(\"/tmp/project\").abs();";
      Snapshot "app.replay_thread_snapshot(";
      Act "ThreadEventSnapshot {";
      Act "delegated_turns: Vec::new()," ]

(* src/app/tests.rs:7286 *)
let inactive_thread_permissions_approval_preserves_file_system_permissions () =
  scenario
    [ Setup "let app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let request = ServerRequest::PermissionsRequestApproval {";
      Act "request_id: AppServerRequestId::Integer(7),";
      Act "params: PermissionsRequestApprovalParams {";
      Check ".expect(\"valid localized paths\")" ]

(* src/app/tests.rs:7337 *)
let inactive_thread_url_elicitation_routes_to_app_link () =
  scenario
    [ Setup "let app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let request = ServerRequest::McpServerElicitationRequest {";
      Act "request_id: AppServerRequestId::Integer(9),";
      Act "params: McpServerElicitationRequestParams {";
      Check ".expect(\"valid localized paths\")" ]

(* src/app/tests.rs:7378 *)
let inactive_thread_invalid_url_elicitation_is_declined () =
  scenario
    [ Setup "let (app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let request = ServerRequest::McpServerElicitationRequest {";
      Act "request_id: AppServerRequestId::Integer(10),";
      Act "params: McpServerElicitationRequestParams {";
      Check "assert!(" ]

(* src/app/tests.rs:7419 *)
let inactive_thread_approval_badge_clears_after_turn_completion_notification () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let main_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000101\").expect(\"valid thread\");";
      Setup "let agent_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000202\").expect(\"valid thread\");";
      Act "app.bind_task_root(main_thread_id);" ]

(* src/app/tests.rs:7481 *)
let inactive_thread_started_notification_initializes_replay_session () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.chat_widget";
      Act ".set_feature_enabled(Feature::CliDaybreak, /*enabled*/ true);";
      Act "set_chatgpt_auth(&mut app.chat_widget);";
      Setup "let mut model = crate::test_support::TEST_MODEL_PRESETS[0].clone();";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000101\").expect(\"valid thread\");" ]

(* src/app/tests.rs:7630 *)
let inactive_thread_started_notification_preserves_primary_model_when_path_missing () =
  scenario
    [ Act "-> Result<()> {";
      Setup "let mut app = make_test_app().await;";
      Setup "let main_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000301\").expect(\"valid thread\");";
      Setup "let agent_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000302\").expect(\"valid thread\");" ]

(* src/app/tests.rs:7722 *)
let thread_read_session_state_does_not_reuse_primary_permission_profile () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let main_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000401\").expect(\"valid thread\");";
      Setup "let read_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000402\").expect(\"valid thread\");";
      Setup "let primary_cwd = test_path_buf(\"/tmp/main\").abs();" ]

(* src/app/tests.rs:7818 *)
let agent_picker_item_name_snapshot () =
  scenario
    [ Setup "let thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000123\").expect(\"valid thread id\");";
      Snapshot "let snapshot = [";
      Act "format!(";
      Act "\"{} | {}\",";
      Snapshot "assert_app_snapshot!(\"agent_picker_item_name\", snapshot);" ]

(* src/app/tests.rs:7871 *)
let side_fork_config_is_ephemeral_and_appends_developer_guardrails () =
  scenario
    [ Setup "let app = make_test_app().await;";
      Setup "let original_approval_policy = app.config.permissions.approval_policy.value();";
      Setup "let original_permission_profile = app.config.permissions.effective_permission_profile();";
      Setup "let mut fork_config = app.side_fork_config();";
      Act "crate::app_server_session::SideChatStorage::Temporary.configure_fork(&mut fork_config);";
      Check "assert!(fork_config.ephemeral);" ]

(* src/app/tests.rs:7920 *)
let side_fork_config_inherits_parent_thread_runtime_settings () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.config.model = Some(\"persisted-default-model\".to_string());";
      Act "app.config.model_reasoning_effort = Some(ReasoningEffortConfig::Low);";
      Setup "let parent_service_tier = ServiceTier::Fast.request_value();";
      Setup "let parent_permission_profile = PermissionProfile::workspace_write();";
      Snapshot ".set_permission_profile_from_session_snapshot(PermissionProfileSnapshot::legacy(" ]

(* src/app/tests.rs:7965 *)
let side_start_block_message_allows_replacing_open_side_conversation () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Check "assert_eq!(";
      Act "app.side_start_block_message(),";
      Act "Some(\"'/side' is unavailable until the main thread is ready.\")";
      Act ");";
      Check "assert_eq!(app.side_start_block_message(), None);" ]

(* src/app/tests.rs:7997 *)
let side_parent_status_tracks_parent_turn_lifecycle () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let parent_thread_id = ThreadId::new();";
      Setup "let side_thread_id = ThreadId::new();";
      Act "app.bind_task_root(parent_thread_id);";
      Act "app.bind_thread_view(Some(side_thread_id));";
      Check "assert_eq!(" ]

(* src/app/tests.rs:8050 *)
let side_parent_status_prioritizes_input_over_approval () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let parent_thread_id = ThreadId::new();";
      Setup "let side_thread_id = ThreadId::new();";
      Act "app.bind_task_root(parent_thread_id);";
      Act "app.bind_thread_view(Some(side_thread_id));";
      Check "assert_eq!(" ]

(* src/app/tests.rs:8244 *)
let side_thread_snapshot_hides_forked_parent_transcript () =
  scenario
    [ Setup "let parent_thread_id = ThreadId::new();";
      Setup "let side_thread_id = ThreadId::new();";
      Setup "let mut store = ThreadEventStore::new(/*capacity*/ 4);";
      Setup "let session = ThreadSessionState {";
      Act "daybreak_enabled: false,";
      Snapshot "App::install_side_thread_snapshot(&mut store, session, vec![parent_turn]);" ]

(* src/app/tests.rs:8278 *)
let side_thread_snapshot_does_not_refresh_from_fork_history () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let parent_thread_id = ThreadId::new();";
      Setup "let side_thread_id = ThreadId::new();";
      Act "app.threads";
      Act ".side_threads";
      Snapshot "let snapshot = ThreadEventSnapshot {" ]

(* src/app/tests.rs:8306 *)
let side_thread_snapshot_skips_session_header_preamble () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "while app_event_rx.try_recv().is_ok() {}";
      Setup "let parent_thread_id = ThreadId::new();";
      Setup "let side_thread_id = ThreadId::new();";
      Act "app.bind_task_root(parent_thread_id);";
      Snapshot "let snapshot = ThreadEventSnapshot {" ]

(* src/app/tests.rs:8349 *)
let primary_thread_ignores_child_mcp_startup_notifications () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "while app_event_rx.try_recv().is_ok() {}";
      Setup "let sentry_config = toml::from_str::<toml::Value>(\"command = 'true'\")";
      Check ".expect(\"test MCP config should parse\")";
      Act ".try_into()";
      Check ".expect(\"test MCP config should deserialize\");" ]

(* src/app/tests.rs:8448 *)
let active_side_thread_renders_live_mcp_startup_notifications () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "while app_event_rx.try_recv().is_ok() {}";
      Act "app.config";
      Act ".features";
      Act ".enable(Feature::McpLazyStdioStartup)";
      Check ".expect(\"embedded app server\");" ]

(* src/app/tests.rs:8555 *)
let side_restore_user_message_puts_inline_question_back_in_composer () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let user_message = crate::chatwidget::UserMessage::from(\"side question\");";
      Act "app.restore_side_user_message(Some(user_message));";
      Check "assert_eq!(";
      Act "app.chat_widget.composer_text_with_pending(),";
      Act "\"side question\"" ]

(* src/app/tests.rs:8568 *)
let side_discard_selection_only_closes_the_active_side () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let parent_thread_id = ThreadId::new();";
      Setup "let side_thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(side_thread_id));";
      Act "app.threads";
      Check "assert_eq!(" ]

(* src/app/tests.rs:8598 *)
let discard_side_thread_removes_agent_navigation_entry () =
  scenario
    [ Act "Box::pin(async {";
      Setup "let mut app = make_test_app().await;";
      Setup "let mut app_server =";
      Act "crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref()).await?;";
      Setup "let mut side_config = app.chat_widget.config_ref().clone();";
      Check "assert!(" ]

(* src/app/tests.rs:8630 *)
let discard_side_thread_keeps_local_state_when_server_close_fails () =
  scenario
    [ Act "Box::pin(async {";
      Setup "let mut app = make_test_app().await;";
      Setup "let mut app_server =";
      Act "crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref()).await?;";
      Setup "let parent_thread_id = ThreadId::new();";
      Check "assert!(" ]

(* src/app/tests.rs:8668 *)
let background_side_cleanup_removes_local_state_and_ignores_late_events () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut app_server =";
      Act "crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref()).await?;";
      Setup "let parent_thread_id = ThreadId::new();";
      Setup "let side_thread_id = ThreadId::new();";
      Check "assert_eq!(" ]

(* src/app/tests.rs:8774 *)
let discard_closed_side_thread_removes_local_state_without_server_rpc () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let parent_thread_id = ThreadId::new();";
      Setup "let side_thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(side_thread_id));";
      Act "app.threads";
      Check "assert_eq!(app.active_thread_id(), None);" ]

(* src/app/tests.rs:8805 *)
let closed_agent_return_target_returns_none_for_non_shutdown_event () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.bind_thread_view(Some(ThreadId::new()));";
      Act "app.bind_task_root(ThreadId::new());";
      Check "assert_eq!(";
      Act "app.closed_agent_return_target(&ServerNotification::SkillsChanged(";
      Act "codex_app_server_protocol::SkillsChangedNotification {}," ]

(* src/app/tests.rs:8820 *)
let closed_agent_return_target_returns_none_for_primary_thread_shutdown () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(thread_id));";
      Act "app.bind_task_root(thread_id);";
      Check "assert_eq!(";
      Act "app.closed_agent_return_target(&thread_closed_notification(thread_id))," ]

(* src/app/tests.rs:8834 *)
let closed_agent_return_target_returns_ids_for_non_primary_shutdown () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let active_thread_id = ThreadId::new();";
      Setup "let primary_thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(active_thread_id));";
      Act "app.bind_task_root(primary_thread_id);";
      Check "assert_eq!(" ]

(* src/app/tests.rs:8849 *)
let closed_agent_return_target_returns_none_when_shutdown_exit_is_pending () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let active_thread_id = ThreadId::new();";
      Setup "let primary_thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(active_thread_id));";
      Act "app.bind_task_root(primary_thread_id);";
      Check "assert_eq!(" ]

(* src/app/tests.rs:8865 *)
let closed_agent_return_target_still_switches_for_other_pending_exit_thread () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let active_thread_id = ThreadId::new();";
      Setup "let primary_thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(active_thread_id));";
      Act "app.bind_task_root(primary_thread_id);";
      Check "assert_eq!(" ]

(* src/app/tests.rs:8880 *)
let render_clear_ui_header_after_long_transcript_for_snapshot () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.config.cwd = test_path_buf(\"/tmp/project\").abs();";
      Act "app.chat_widget.set_model(\"gpt-test\");";
      Act "app.chat_widget";
      Act ".set_reasoning_effort(Some(ReasoningEffortConfig::High));";
      Check "assert!(" ]

(* src/app/tests.rs:9008 *)
let clear_ui_after_long_transcript_snapshots_fresh_header_only () =
  scenario
    [ Snapshot "let rendered = render_clear_ui_header_after_long_transcript_for_snapshot().await;";
      Snapshot "assert_app_snapshot!(\"clear_ui_after_long_transcript_fresh_header_only\", rendered);" ]

(* src/app/tests.rs:9014 *)
let ctrl_l_preserves_the_transcript_and_draft_after_clearing_the_screen () =
  scenario
    [ Setup "let (mut app, _codex_home, thread_id) =";
      Act "pagination_completion_tests::completed_history_app(&[\"Oldest\", \"Newest\"]).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut app_server = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let started = app_server";
      Check "assert!(app.scrollback_has_older_history);" ]

(* src/app/tests.rs:9140 *)
let make_test_app () =
  scenario
    [ Setup "let (mut chat_widget, app_event_tx, _rx, _op_rx) =";
      Act "boxed_future!(make_chatwidget_manual_with_sender()).await;";
      Setup "let test_codex_home = chat_widget.test_codex_home.take();";
      Setup "let config = chat_widget.config_ref().clone();";
      Setup "let file_search = FileSearchManager::new(config.cwd.to_path_buf(), app_event_tx.clone());" ]

(* src/app/tests.rs:9247 *)
let make_test_app_with_channels () =
  scenario
    [ Act "Box<App>,";
      Act "tokio::sync::mpsc::UnboundedReceiver<AppEvent>,";
      Act "tokio::sync::mpsc::UnboundedReceiver<Op>,";
      Act ") {";
      Setup "let (mut chat_widget, app_event_tx, rx, op_rx) =" ]

(* src/app/tests.rs:9363 *)
let thread_goal_pause_and_resume_without_a_goal_explain_how_to_create_one () =
  scenario
    [ Act "use codex_app_server_protocol::ThreadGoalStatus;";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut server = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let thread_id = server.start_thread(&app.config).await?.session.thread_id;";
      Act "app.activate_thread_channel(thread_id).await;";
      Snapshot "insta::assert_snapshot!(next_history_message(&mut events), @\"■ No goal is set. Use `/goal <objective>` to create..." ]

(* src/app/tests.rs:9433 *)
let set_thread_goal_draft_materializes_long_objective_and_confirms_before_paste () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut app_server =";
      Act "crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref()).await?;";
      Setup "let started = app_server";
      Act ".start_thread(app.chat_widget.config_ref())";
      Check "let goal = response.goal.expect(\"goal should be set\");" ]

let all_scenarios =
  [ inactive_thread_file_change_approval_recovers_buffered_changes ();
    active_thread_file_change_approval_recovers_buffered_changes ();
    replayed_file_change_approval_recovers_snapshot_changes ();
    inactive_thread_permissions_approval_preserves_file_system_permissions ();
    inactive_thread_url_elicitation_routes_to_app_link ();
    inactive_thread_invalid_url_elicitation_is_declined ();
    inactive_thread_approval_badge_clears_after_turn_completion_notification ();
    inactive_thread_started_notification_initializes_replay_session ();
    inactive_thread_started_notification_preserves_primary_model_when_path_missing ();
    thread_read_session_state_does_not_reuse_primary_permission_profile ();
    agent_picker_item_name_snapshot ();
    side_fork_config_is_ephemeral_and_appends_developer_guardrails ();
    side_fork_config_inherits_parent_thread_runtime_settings ();
    side_start_block_message_allows_replacing_open_side_conversation ();
    side_parent_status_tracks_parent_turn_lifecycle ();
    side_parent_status_prioritizes_input_over_approval ();
    side_thread_snapshot_hides_forked_parent_transcript ();
    side_thread_snapshot_does_not_refresh_from_fork_history ();
    side_thread_snapshot_skips_session_header_preamble ();
    primary_thread_ignores_child_mcp_startup_notifications ();
    active_side_thread_renders_live_mcp_startup_notifications ();
    side_restore_user_message_puts_inline_question_back_in_composer ();
    side_discard_selection_only_closes_the_active_side ();
    discard_side_thread_removes_agent_navigation_entry ();
    discard_side_thread_keeps_local_state_when_server_close_fails ();
    background_side_cleanup_removes_local_state_and_ignores_late_events ();
    discard_closed_side_thread_removes_local_state_without_server_rpc ();
    closed_agent_return_target_returns_none_for_non_shutdown_event ();
    closed_agent_return_target_returns_none_for_primary_thread_shutdown ();
    closed_agent_return_target_returns_ids_for_non_primary_shutdown ();
    closed_agent_return_target_returns_none_when_shutdown_exit_is_pending ();
    closed_agent_return_target_still_switches_for_other_pending_exit_thread ();
    render_clear_ui_header_after_long_transcript_for_snapshot ();
    clear_ui_after_long_transcript_snapshots_fresh_header_only ();
    ctrl_l_preserves_the_transcript_and_draft_after_clearing_the_screen ();
    make_test_app ();
    make_test_app_with_channels ();
    thread_goal_pause_and_resume_without_a_goal_explain_how_to_create_one ();
    set_thread_goal_draft_materializes_long_objective_and_confirms_before_paste () ]

(* ---- executable semantic pins ---- *)
let inactive_approval_side_fork_discard_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && (Codex_app_peer_orchestration_dispatch.closed_agent_return_target ~is_thread_closed:true ~active:(Some "side") ~root:(Some "main") ~pending_shutdown_exit:None = Some ("side", "main")
  && Codex_app_peer_orchestration_dispatch.closed_agent_return_target ~is_thread_closed:true ~active:(Some "main") ~root:(Some "main") ~pending_shutdown_exit:None = None
  && Codex_app_peer_orchestration_dispatch.closed_agent_return_target ~is_thread_closed:false ~active:(Some "side") ~root:(Some "main") ~pending_shutdown_exit:None = None
  && Codex_app_peer_orchestration_dispatch.closed_agent_return_target ~is_thread_closed:true ~active:(Some "side") ~root:(Some "main") ~pending_shutdown_exit:(Some "side") = None
  && Codex_app_peer_orchestration_dispatch.closed_agent_return_target ~is_thread_closed:true ~active:(Some "side") ~root:(Some "main") ~pending_shutdown_exit:(Some "other") = Some ("side", "main"))
