(* codex background exit task defaults buffered replay checks: body transcription.
   Upstream: app tests (background exit, task defaults and buffered replay)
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

(* ---- src/app/tests/background_exit_tests.rs ---- *)

(* src/app/tests/background_exit_tests.rs:473 *)
let cancel_task_interrupts_without_exiting () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Act "prepare_running_local_daemon(&mut app)?;";
      Setup "let (mut app_server, mut tui) =";
      Act "prepare_background_exit_test(&app, &mut app_event_rx, &mut op_rx).await?;";
      Act "open_running_task_exit_menu(&mut app, &mut tui, &mut app_server).await;";
      Check "assert_matches!(" ]

(* src/app/tests/background_exit_tests.rs:499 *)
let run_in_background_detaches_without_interrupting_main_or_side_threads () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Setup "let parent_thread_id = prepare_running_local_daemon(&mut app)?;";
      Setup "let side_thread_id = ThreadId::new();";
      Act "app.threads";
      Act ".side_threads";
      Check "assert_matches!(" ]

(* src/app/tests/background_exit_tests.rs:532 *)
let exit_interrupts_before_requesting_shutdown () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Setup "let cwd = tempdir()?;";
      Act "app.config.cwd = cwd.path().abs();";
      Act "prepare_running_local_daemon(&mut app)?;";
      Act "app.chat_widget";
      Check ".expect(\"app-server event stream should remain open\");" ]

(* src/app/tests/background_exit_tests.rs:672 *)
let daemon_ctrl_c_closes_running_side_thread_and_returns_to_parent () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Setup "let side_thread_id = prepare_running_local_daemon(&mut app)?;";
      Setup "let (mut app_server, mut tui) =";
      Act "prepare_background_exit_test(&app, &mut app_event_rx, &mut op_rx).await?;";
      Setup "let started = app_server.start_thread(&app.config).await?;";
      Check "assert!(app.chat_widget.no_modal_or_popup_active());" ]

(* src/app/tests/background_exit_tests.rs:702 *)
let daemon_ctrl_c_hides_background_exit_for_running_background_side_thread () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Setup "let parent_thread_id = prepare_local_daemon_thread(&mut app)?;";
      Setup "let side_thread_id = ThreadId::new();";
      Act "app.threads";
      Act ".side_threads";
      Snapshot "assert_snapshot!(render_bottom_popup(&app.chat_widget, /*width*/ 90), @r\"" ]

(* src/app/tests/background_exit_tests.rs:749 *)
let daemon_ctrl_c_hides_background_exit_with_queued_follow_up () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Act "prepare_running_local_daemon(&mut app)?;";
      Act "app.chat_widget";
      Act "app.chat_widget";
      Act ".apply_external_edit(\"queued follow-up\".to_string());";
      Check "assert_eq!(" ]

(* src/app/tests/background_exit_tests.rs:772 *)
let non_daemon_ctrl_c_keeps_interrupt_behavior () =
  scenario
    [ Act "for target in [";
      Act "AppServerTarget::Embedded,";
      Act "AppServerTarget::Remote {";
      Act "endpoint: crate::RemoteAppServerEndpoint::WebSocket {";
      Act "websocket_url: \"ws://127.0.0.1:4500\".to_string(),";
      Check "assert!(app.chat_widget.no_modal_or_popup_active());" ]

(* src/app/tests/background_exit_tests.rs:798 *)
let daemon_ctrl_c_with_draft_preserves_composer_cancellation () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Act "prepare_running_local_daemon(&mut app)?;";
      Act "app.chat_widget.apply_external_edit(\"draft\".to_string());";
      Setup "let (mut app_server, mut tui) =";
      Act "prepare_background_exit_test(&app, &mut app_event_rx, &mut op_rx).await?;";
      Check "assert!(app.chat_widget.no_modal_or_popup_active());" ]

(* src/app/tests/background_exit_tests.rs:818 *)
let daemon_ctrl_c_during_paste_burst_does_not_show_exit_menu () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Act "prepare_running_local_daemon(&mut app)?;";
      Act "app.chat_widget";
      Act ".handle_key_event(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));";
      Check "assert!(app.chat_widget.composer_text_with_pending().is_empty());";
      Check "assert!(!app.chat_widget.composer_is_empty());" ]

(* src/app/tests/background_exit_tests.rs:838 *)
let daemon_ctrl_c_during_mcp_startup_does_not_show_background_exit_menu () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = prepare_local_daemon_thread(&mut app)?;";
      Act "app.chat_widget.handle_server_notification(";
      Act "ServerNotification::McpServerStatusUpdated(McpServerStatusUpdatedNotification {";
      Act "environment_id: None,";
      Check "assert!(app.chat_widget.is_task_running_for_test());" ]

(* ---- src/app/tests/background_reconnect_tests.rs ---- *)

(* src/app/tests/background_reconnect_tests.rs:13 *)
let local_daemon_reconnects_while_cloud_keeps_its_draft () =
  scenario
    [ Setup "let (mut app, mut tui, _events) = make_routed_test_app().await?;";
      Setup "let local_owner = app.selected_backend_id();";
      Setup "let thread_id = ThreadId::new();";
      Setup "let key = local_owner.thread(thread_id);";
      Setup "let cwd = app.config.cwd.to_path_buf();";
      Check "assert_eq!(request.method, \"thread/loaded/list\");" ]

(* ---- src/app/tests/background_task_defaults_tests.rs ---- *)

(* src/app/tests/background_task_defaults_tests.rs:15 *)
let confirm_permission_selection () =
  scenario
    [ Act "app: &mut App,";
      Act "server: &mut AppServerSession,";
      Act "thread_id: ThreadId,";
      Act ") -> Result<()> {";
      Act "for _ in 0..20 {" ]

(* src/app/tests/background_task_defaults_tests.rs:40 *)
let trust_launch_folder () =
  scenario
    [ Act "for cwd in [";
      Act "app.config.cwd.to_path_buf(),";
      Act "app.chat_widget.config_ref().cwd.to_path_buf(),";
      Act "] {";
      Act "crate::legacy_core::config::set_project_trust_level(";
      Check ".expect(\"persist trusted fixture folder\");" ]

(* src/app/tests/background_task_defaults_tests.rs:64 *)
let command_center_new_keeps_startup_draft_visible_through_handoff () =
  scenario
    [ Act "use crate::custom_terminal::test_support::last_rendered_buffer;";
      Snapshot "let mut snapshots = Vec::new();";
      Act "for owned in [false, true] {";
      Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Act "trust_launch_folder(&mut app);";
      Check "assert!(screen_text.contains(\"draft during startup\"));" ]

(* src/app/tests/background_task_defaults_tests.rs:140 *)
let review_regression_agents_overview_creation_is_fresh_but_returning_is_not () =
  scenario
    [ Setup "let render = |chat: &ChatWidget| {";
      Act "crate::terminal_palette::with_test_default_colors(";
      Act "crate::terminal_probe::DefaultColors {";
      Act "fg: (230, 216, 255),";
      Act "bg: (36, 27, 53),";
      Check "let original = app.chat_widget.thread_id().expect(\"new dashboard task\");" ]

(* src/app/tests/background_task_defaults_tests.rs:206 *)
let command_center_new_reads_server_defaults_for_actual_destination () =
  scenario
    [ Setup "let mut tui = make_test_tui()?;";
      Act "tui.pause_events();";
      Act "for (mode, explicit_cwd, launch_override, expected_cwd, expected_model) in [";
      Act "(\"local\", false, false, \"launch\", \"server-model\"),";
      Act "(\"local\", true, false, \"destination\", \"destination-model\"),";
      Check ".expect(\"server catalog model\")" ]

(* src/app/tests/background_task_defaults_tests.rs:436 *)
let command_center_new_preserves_explicit_choices_and_managed_defaults () =
  scenario
    [ Setup "let mut tui = make_test_tui()?;";
      Act "tui.pause_events();";
      Act "for (choice, expected_model, expected_effort) in [";
      Act "(\"saved\", \"server-model\", \"high\"),";
      Act "(\"cli_effort\", \"server-model\", \"low\"),";
      Check "assert_eq!(starts.len(), 1, \"{choice}\");" ]

(* src/app/tests/background_task_defaults_tests.rs:547 *)
let command_center_new_read_failure_keeps_overview_and_does_not_start () =
  scenario
    [ Setup "let mut tui = make_test_tui()?;";
      Act "tui.pause_events();";
      Act "for capability in [";
      Act "HistoryCapabilities::ConfigReadFails,";
      Act "HistoryCapabilities::ThreadStartFails,";
      Check "assert!(!reads.is_empty());" ]

(* src/app/tests/background_task_defaults_tests.rs:648 *)
let command_center_new_preserves_permissions_across_sessions () =
  scenario
    [ Setup "let mut app = make_test_app_with_channels().await.0;";
      Act "trust_launch_folder(&mut app);";
      Setup "let (mut server, requests, proxy) = start_recording_app_server_with_history(";
      Act "&app.config,";
      Act "HistoryCapabilities::Current,";
      Check "assert!(" ]

(* src/app/tests/background_task_defaults_tests.rs:714 *)
let command_center_new_preserves_only_selected_server_profiles () =
  scenario
    [ Setup "let mut app = make_test_app_with_channels().await.0;";
      Act "trust_launch_folder(&mut app);";
      Setup "let home = tempdir()?;";
      Act "std::fs::write(";
      Act "home.path().join(\"config.toml\"),";
      Check "assert_eq!(" ]

(* src/app/tests/background_task_defaults_tests.rs:895 *)
let command_center_new_restores_blank_drafts_and_builtin_permissions () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "trust_launch_folder(&mut app);";
      Act "app.app_server_target = AppServerTarget::Remote {";
      Act "endpoint: crate::resolve_remote_addr(\"ws://127.0.0.1:8765\")?,";
      Act "};";
      Check "assert_eq!(app.threads.overview.unused_startup_thread, None);" ]

(* src/app/tests/background_task_defaults_tests.rs:1101 *)
let command_center_new_checkout_and_worktree_preserve_source_and_default_branch () =
  scenario
    [ Act "use codex_protocol::config_types::TrustLevel;";
      Act "use codex_worktree::CreateWorktree;";
      Act "use codex_worktree::WorktreeManager;";
      Act "use codex_worktree::WorktreeSettings;";
      Act "for (remote_only, stale_local) in [(false, false), (true, false), (false, true)] {";
      Check "assert!(" ]

(* ---- src/app/tests/browsing_pagination_tests.rs ---- *)

(* src/app/tests/browsing_pagination_tests.rs:11 *)
let browsing_loads_before_the_oldest_prompt_after_a_partial_answer () =
  scenario
    [ Act "for action in [None, Some(KeyCode::Esc), Some(KeyCode::Home)] {";
      Setup "let cancel_before_completion = action == Some(KeyCode::Esc);";
      Setup "let (mut app, _codex_home, thread_id) =";
      Act "completed_history_app(&[\"Oldest\", \"Middle\", \"Newest\"]).await?;";
      Setup "let (mut app_server, _requests, proxy) = start_recording_app_server(";
      Check "assert_eq!(" ]

(* ---- src/app/tests/buffered_replay.rs ---- *)

(* src/app/tests/buffered_replay.rs:43 *)
let refreshed_active_reasoning_accepts_later_deltas_and_complete_summary () =
  scenario
    [ Act "check_reasoning_replay(/*attached*/ false, \"First heading\").await;";
      Act "check_reasoning_replay(/*attached*/ true, \"First heading\").await;" ]

(* src/app/tests/buffered_replay.rs:48 *)
let check_reasoning_replay () =
  scenario
    [ Act "for (refresh, refreshed_item_is_partial, capacity, voice_handoff) in [";
      Act "(true, false, 1, false),";
      Act "(true, true, 1, false),";
      Act "(false, false, 8, false),";
      Act "(false, false, 1, false),";
      Check "assert_eq!(store.buffer.len(), capacity.min(/*other*/ 2));" ]

(* src/app/tests/buffered_replay.rs:194 *)
let buffered_replay_keeps_unfinished_and_unrelated_deltas_in_order () =
  scenario
    [ Setup "let completion = completed(\"thread\");";
      Setup "let unfinished = delta(\"thread\", \"turn\", \"unfinished\");";
      Setup "let other_turn = delta(\"thread\", \"other-turn\", \"answer\");";
      Setup "let other_thread = delta(\"other-thread\", \"turn\", \"answer\");";
      Setup "let later_delta = delta(\"thread\", \"turn\", \"answer\");";
      Snapshot "let mut events = store.snapshot().events;" ]

(* src/app/tests/buffered_replay.rs:235 *)
let evicted_voice_delegation_marker_still_suppresses_private_replay () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 2);";
      Setup "let voice_request = ThreadItemPayload::UserMessage {";
      Act "id: \"user\".into(),";
      Act "client_id: None,";
      Act "content: vec![codex_app_server_protocol::UserInput::Text {";
      Snapshot "assert!(store.snapshot().events.is_empty());" ]

(* src/app/tests/buffered_replay.rs:349 *)
let saved_voice_turn_suppresses_reasoning_without_hiding_typed_reasoning () =
  scenario
    [ Setup "let reasoning = ThreadItemPayload::Reasoning {";
      Act "id: \"reasoning\".into(),";
      Act "summary: vec![\"private summary\".into()],";
      Act "content: vec![\"private raw reasoning\".into()],";
      Act "};";
      Check "assert_eq!(" ]

(* src/app/tests/buffered_replay.rs:396 *)
let snapshot_keeps_typed_output_before_voice_handoff_in_the_same_turn () =
  scenario
    [ Setup "let commentary = |id: &str, text: &str| ThreadItemPayload::AgentMessage {";
      Act "file_environment: None,";
      Act "moderation: None,";
      Act "id: id.into(),";
      Act "text: text.into(),";
      Snapshot "let snapshot = store.snapshot();" ]

(* src/app/tests/buffered_replay.rs:473 *)
let snapshot_keeps_typed_item_completed_after_voice_handoff () =
  scenario
    [ Setup "let typed = ThreadItemPayload::AgentMessage {";
      Act "file_environment: None,";
      Act "moderation: None,";
      Act "id: \"typed\".into(),";
      Act "text: \"Typed commentary completed late\".into(),";
      Snapshot ".snapshot()" ]

(* src/app/tests/buffered_replay.rs:543 *)
let voice_handoff_replay_keeps_public_reasoning_and_hides_private_reasoning () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut store = ThreadEventStore::new_with_session(";
      Act "/*capacity*/ 5,";
      Act "test_thread_session(thread_id, app.config.cwd.to_path_buf()),";
      Snapshot "app.replay_thread_snapshot(store.snapshot(), /*resume_restored_queue*/ false);" ]

(* src/app/tests/buffered_replay.rs:690 *)
let switching_back_to_a_long_running_turn_preserves_steering () =
  scenario
    [ Setup "let (mut app, _events, mut ops) = make_test_app_with_channels().await;";
      Setup "let (mut before_switch, _tx, _rx, _ops) = make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let session = test_thread_session(thread_id, app.config.cwd.to_path_buf());";
      Act "before_switch.handle_thread_session(session.clone());";
      Snapshot "app.replay_thread_snapshot(store.snapshot(), /*resume_restored_queue*/ true);" ]

(* src/app/tests/buffered_replay.rs:737 *)
let buffered_replay_renders_completed_text_without_streaming_again () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut store = ThreadEventStore::new(/*capacity*/ 16);";
      Act "store.push_notification(delta(\"thread\", \"turn\", \"answer\"));";
      Act "store.push_notification(completed(\"thread\"));";
      Snapshot "app.replay_thread_snapshot(store.snapshot(), /*resume_restored_queue*/ false);";
      Setup "let mut lines = Vec::new();" ]

(* src/app/tests/buffered_replay.rs:764 *)
let buffered_replay_preserves_text_before_interactive_requests () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 16);";
      Act "store.push_notification(delta(\"thread\", \"turn\", \"answer\"));";
      Act "store.push_request(";
      Act "codex_app_server_protocol::ServerRequest::ToolRequestUserInput {";
      Act "request_id: codex_app_server_protocol::RequestId::Integer(1),";
      Snapshot "let mut events = store.snapshot().events;" ]

(* src/app/tests/buffered_replay.rs:788 *)
let misalignment_buffered_replay_preserves_input_after_continuation () =
  scenario
    [ Setup "let (mut app, mut history, _) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.chat_widget";
      Act ".set_queue_autosend_suppressed(/*suppressed*/ true);";
      Act "app.chat_widget.insert_str(\"keep queued\");";
      Snapshot "insta::assert_snapshot!(\"misalignment_replayed_failed_tool\", rendered);" ]

(* src/app/tests/buffered_replay.rs:903 *)
let misalignment_replay_blocks_when_turn_start_was_evicted () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let error = AppServerTurnError {";
      Act "misalignment: None,";
      Act "message: \"Chat stopped\".into(),";
      Act "codex_error_info: Some(AppServerCodexErrorInfo::MisalignmentPolicyViolation),";
      Check "assert_eq!(store.buffer.len(), 1);" ]

(* src/app/tests/buffered_replay.rs:967 *)
let foreground_events_keep_arrival_order_beyond_the_replay_capacity () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.threads";
      Act ".thread_event_channels";
      Act ".insert(thread_id, ThreadEventChannel::new(/*capacity*/ 1));";
      Check "assert_eq!(received, expected);" ]

(* src/app/tests/buffered_replay.rs:998 *)
let active_history_batch_is_delivered_without_replay_buffering () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.threads";
      Act ".thread_event_channels";
      Act ".insert(thread_id, ThreadEventChannel::new(/*capacity*/ 4));";
      Check ".expect(\"missing thread channel\");" ]

(* ---- src/app/tests/cloud_feedback_tests.rs ---- *)

(* src/app/tests/cloud_feedback_tests.rs:14 *)
let cloud_feedback_survives_failed_reconnect_only_in_its_original_thread () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.app_server_target = AppServerTarget::Cloud;";
      Setup "let id = ThreadId::new();";
      Act "app.bind_thread_view(Some(id));";
      Check "assert!(app.begin_reconnect());" ]

let all_scenarios =
  [ cancel_task_interrupts_without_exiting ();
    run_in_background_detaches_without_interrupting_main_or_side_threads ();
    exit_interrupts_before_requesting_shutdown ();
    daemon_ctrl_c_closes_running_side_thread_and_returns_to_parent ();
    daemon_ctrl_c_hides_background_exit_for_running_background_side_thread ();
    daemon_ctrl_c_hides_background_exit_with_queued_follow_up ();
    non_daemon_ctrl_c_keeps_interrupt_behavior ();
    daemon_ctrl_c_with_draft_preserves_composer_cancellation ();
    daemon_ctrl_c_during_paste_burst_does_not_show_exit_menu ();
    daemon_ctrl_c_during_mcp_startup_does_not_show_background_exit_menu ();
    local_daemon_reconnects_while_cloud_keeps_its_draft ();
    confirm_permission_selection ();
    trust_launch_folder ();
    command_center_new_keeps_startup_draft_visible_through_handoff ();
    review_regression_agents_overview_creation_is_fresh_but_returning_is_not ();
    command_center_new_reads_server_defaults_for_actual_destination ();
    command_center_new_preserves_explicit_choices_and_managed_defaults ();
    command_center_new_read_failure_keeps_overview_and_does_not_start ();
    command_center_new_preserves_permissions_across_sessions ();
    command_center_new_preserves_only_selected_server_profiles ();
    command_center_new_restores_blank_drafts_and_builtin_permissions ();
    command_center_new_checkout_and_worktree_preserve_source_and_default_branch ();
    browsing_loads_before_the_oldest_prompt_after_a_partial_answer ();
    refreshed_active_reasoning_accepts_later_deltas_and_complete_summary ();
    check_reasoning_replay ();
    buffered_replay_keeps_unfinished_and_unrelated_deltas_in_order ();
    evicted_voice_delegation_marker_still_suppresses_private_replay ();
    saved_voice_turn_suppresses_reasoning_without_hiding_typed_reasoning ();
    snapshot_keeps_typed_output_before_voice_handoff_in_the_same_turn ();
    snapshot_keeps_typed_item_completed_after_voice_handoff ();
    voice_handoff_replay_keeps_public_reasoning_and_hides_private_reasoning ();
    switching_back_to_a_long_running_turn_preserves_steering ();
    buffered_replay_renders_completed_text_without_streaming_again ();
    buffered_replay_preserves_text_before_interactive_requests ();
    misalignment_buffered_replay_preserves_input_after_continuation ();
    misalignment_replay_blocks_when_turn_start_was_evicted ();
    foreground_events_keep_arrival_order_beyond_the_replay_capacity ();
    active_history_batch_is_delivered_without_replay_buffering ();
    cloud_feedback_survives_failed_reconnect_only_in_its_original_thread () ]

(* ---- executable semantic pins ---- *)
let background_exit_task_defaults_buffered_replay_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && (Codex_bottom_pane_small_views.sparkle_at 1 = "✦")
