(* ChatWidget MCP startup, misalignment and model picker checks: body transcription. Upstream:
   src/chatwidget/tests/home_cleanup_tests.rs (1),
   src/chatwidget/tests/list_spacing_tests.rs (1),
   src/chatwidget/tests/luna_reserve_usage_tests.rs (5),
   src/chatwidget/tests/mcp_startup.rs (34),
   src/chatwidget/tests/misalignment_policy_tests.rs (7),
   src/chatwidget/tests/model_display_name_tests.rs (3),
   src/chatwidget/tests/model_picker_tests.rs (10) at 52baeae
   (61 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   home cleanup, list spacing, Luna reserve usage, MCP startup
   progress/failure, misalignment policy, model display names and
   model picker selection.
   Inputs, keys, widths, snapshot names and asserted
   text/styles follow upstream.
   ococ overlap: mini/tui_input/tui_dialog shapes
   registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/chatwidget/tests/home_cleanup_tests.rs ---- *)

(* src/chatwidget/tests/home_cleanup_tests.rs:7 *)
let widget_homes_remain_isolated_until_their_owners_drop () =
  scenario
    [ Setup "let (first, _first_events, _first_ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let (second, _second_events, _second_ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let first_home = first.config.codex_home.clone();";
      Setup "let second_home = second.config.codex_home.clone();";
      Check "assert_ne!(first_home, second_home);";
      Act "std::fs::create_dir_all(first_home.join(\"log\")).expect(\"first \
       fixture directory\");";
      Act "std::fs::write(first_home.join(\"log/test.log\"), \
       \"first\").expect(\"first fixture file\");";
      Act "std::fs::write(second_home.join(\"test.log\"), \
       \"second\").expect(\"second fixture file\");";
      Act "drop(first);";
      Check "assert!( !first_home.exists(), \"first fixture should be \
       removed recursively\" );";
      Check "assert_eq!( std::fs::read_to_string(second_home.join(\"test.log\
       \")).expect(\"second fixture remains\"), \"second\" );";
      Act "drop(second);" ]

(* ---- src/chatwidget/tests/list_spacing_tests.rs ---- *)

(* src/chatwidget/tests/list_spacing_tests.rs:8 *)
let list_spacing_streams_compact_then_reflows_on_completion_or_interruption () =
  scenario
    [ Setup "let source = \"1. One\\n2. This item has enough words to \
       wrap\\n3. Three\\n4. Four\";";
      Setup "let mut stages = Vec::new();";
      Act "for (enabled, alternate_screen) in [ (true, \
       AltScreenMode::Always), (false, AltScreenMode::Always), (true, \
       AltScreenMode::Never), ] { ... }";
      Snapshot "insta::assert_snapshot!(stages.join(\"\\n\\n---\\n\\n\"));" ]

(* ---- src/chatwidget/tests/luna_reserve_usage_tests.rs ---- *)

(* src/chatwidget/tests/luna_reserve_usage_tests.rs:10 *)
let reserve_snapshot () =
  scenario
    [ Act "RateLimitSnapshot { limit_id: \
       Some(\"base_model_inference\".into()), limit_name: \
       Some(\"gpt-reserve\".into()), normal_model_slug: None, primary: \
       Some(RateLimitWi..." ]

(* src/chatwidget/tests/luna_reserve_usage_tests.rs:30 *)
let luna_reserve_selector_supports_arrows_enter_shortcuts_and_escape_without_losing_draft () =
  scenario
    [ Act "for (keys, destination) in [ ( vec![KeyCode::Down, \
       KeyCode::Enter], Some(\"https://chatgpt.com/?cta_tab=personal&highli\
       ght_plan=plus#pricing\"), ), ( vec![KeyC..." ]

(* src/chatwidget/tests/luna_reserve_usage_tests.rs:109 *)
let luna_reserve_status_tracks_the_active_model () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.6-sol\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "chat.on_rate_limit_snapshot(Some(reserve_snapshot( \
       /*primary_used*/ 25, /*weekly_used*/ 60, )));";
      Check "assert!( !normalize_snapshot_paths(render_bottom_popup(&chat, \
       /*width*/ 80)) .contains(\"Luna Reserve\") );";
      Act "chat.set_model(\"gpt-reserve\");";
      Setup "let rendered = normalize_snapshot_paths(render_bottom_popup(&ch\
       at, /*width*/ 80));";
      Check "assert!(rendered.contains(\"Luna Reserve default\"));";
      Snapshot "insta::assert_snapshot!(\"luna_reserve_usage_wide\", \
       rendered);";
      Snapshot "insta::assert_snapshot!( \"luna_reserve_usage_narrow\", \
       normalize_snapshot_paths(render_bottom_popup(&chat, /*width*/ 34)) );";
      Act "chat.set_model(\"gpt-5.6-sol\");";
      Check "assert!( !normalize_snapshot_paths(render_bottom_popup(&chat, \
       /*width*/ 80)) .contains(\"Luna Reserve\") );";
      Act "chat.set_model(\"gpt-reserve\");" ]

(* src/chatwidget/tests/luna_reserve_usage_tests.rs:141 *)
let luna_reserve_usage_survives_banner_dismissal_and_typing_during_a_turn () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(Some(\"gpt-reserve\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "chat.on_rate_limit_snapshot(Some(reserve_snapshot( \
       /*primary_used*/ 48, /*weekly_used*/ 20, )));";
      Setup "let response = codex_app_server_protocol::GetAccountRateLimitsR\
       esponse { ordinary_usage_allowed: Some(false), account_id: \
       Some(\"account-preview\".into()), rat...";
      Act "chat.update_backend_banner(&response);";
      Act "for colors in [ DefaultColors { ... }";
      Snapshot "insta::assert_snapshot!( \
       \"luna_reserve_usage_with_upsell\", \
       normalize_snapshot_paths(render_bottom_popup(&chat, /*width*/ 80)) );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Check "assert!( !normalize_snapshot_paths(render_bottom_popup(&chat, \
       /*width*/ 80)) .contains(\"You’re now using Luna\") );";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('x'), \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Left, \
       KeyModifiers::NONE));" ]

(* src/chatwidget/tests/luna_reserve_usage_tests.rs:217 *)
let luna_reserve_prompt_preserves_the_composer_palette_on_exit () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(Some(\"gpt-reserve\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "chat.on_rate_limit_snapshot(Some(reserve_snapshot( \
       /*primary_used*/ 25, /*weekly_used*/ 60, )));";
      Act "for colors in [ DefaultColors { ... }" ]

(* ---- src/chatwidget/tests/mcp_startup.rs ---- *)

(* src/chatwidget/tests/mcp_startup.rs:5 *)
let notify_mcp_status () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::McpServerStatusUpdated(McpServerStatusUpdatedNot\
       ification { environment_id: None, thread_id: Some(\"threa..." ]

(* src/chatwidget/tests/mcp_startup.rs:20 *)
let notify_mcp_status_error () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::McpServerStatusUpdated(McpServerStatusUpdatedNot\
       ification { environment_id: None, thread_id: Some(\"threa..." ]

(* src/chatwidget/tests/mcp_startup.rs:36 *)
let mcp_startup_ignores_status_for_other_thread () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Setup "let parent_thread_id = ThreadId::new();";
      Setup "let child_thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(parent_thread_id);";
      Act "chat.on_stream_error( \"Connection interrupted, \
       retrying\".to_string(), /*additional_details*/ None, );";
      Setup "let status_before = chat.status_state.current_status.clone();";
      Setup "let retry_status_header_before = \
       chat.status_state.retry_status_header.clone();";
      Act "for status in [ McpServerStartupState::Starting, \
       McpServerStartupState::Failed, ] { ... }";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Check "assert!(!chat.bottom_pane.is_task_running());";
      Check "assert!(chat.mcp_startup_status.is_none());" ]

(* src/chatwidget/tests/mcp_startup.rs:79 *)
let mcp_apps_readiness_retries_an_in_flight_installed_mention_lookup () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.set_feature_enabled(Feature::Apps, /*enabled*/ true);";
      Act "chat.refresh_connector_mentions(/*force_refresh*/ false);";
      Act "chat.on_mcp_server_status_updated(McpServerStatusUpdatedNotificat\
       ion { environment_id: None, thread_id: None, name: \
       \"codex_apps\".to_string(), status: McpServ...";
      Check "assert_eq!(chat.connectors.mention_refresh_pending, \
       Some(false));";
      Setup "let snapshot = crate::app_event::ConnectorsSnapshot { \
       connectors: vec![] };";
      Act "chat.on_connector_mentions_loaded(chat.connector_scope_generation\
       (), Ok(snapshot));";
      Check "assert!(chat.connectors.mention_refresh_in_flight);" ]

(* src/chatwidget/tests/mcp_startup.rs:103 *)
let mcp_startup_dedupes_same_round_duplicate_failure_warning () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "notify_mcp_status(&mut chat, \"beta\", \
       McpServerStartupState::Starting);";
      Act "notify_mcp_status(&mut chat, \"alpha\", \
       McpServerStartupState::Starting);";
      Act "notify_mcp_status_error( &mut chat, \"alpha\", \"MCP client for \
       `alpha` failed to start: handshake failed\", );";
      Act "notify_mcp_status_error( &mut chat, \"alpha\", \"MCP client for \
       `alpha` failed to start: handshake failed\", );";
      Setup "let failure_text = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) .collect::<String>();";
      Check "assert_eq!( failure_text, \"⚠ MCP client for `alpha` failed to \
       start: handshake failed\\n\" );";
      Act "notify_mcp_status(&mut chat, \"beta\", \
       McpServerStartupState::Ready);";
      Setup "let summary_text = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) .collect::<String>();";
      Check "assert_eq!(summary_text, \"⚠ MCP startup incomplete (failed: \
       alpha)\\n\");" ]

(* src/chatwidget/tests/mcp_startup.rs:139 *)
let mcp_startup_header_booting_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "notify_mcp_status(&mut chat, \"alpha\", \
       McpServerStartupState::Starting);";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Check "assert!(!chat.bottom_pane.status_indicator_visible());";
      Setup "let height = chat.desired_height(/*width*/ 80);";
      Setup "let mut terminal = ratatui::Terminal::new(ratatui::backend::Tes\
       tBackend::new(80, height)) .expect(\"create terminal\");";
      Act "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw chat widget\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"mcp_startup_header_booting\", \
       normalized_backend_snapshot(terminal.backend()) );" ]

(* src/chatwidget/tests/mcp_startup.rs:160 *)
let mcp_startup_updates_preserve_plan_stream_status_suppression () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = collaboration_modes::mask_for_kind(chat.model_c\
       atalog.as_ref(), ModeKind::Plan) .expect(\"expected plan \
       collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.on_plan_delta(\"- Step 1\\n\".to_string());";
      Act "chat.on_commit_tick();";
      Check "assert!(!chat.bottom_pane.status_indicator_visible());";
      Act "notify_mcp_status(&mut chat, \"alpha\", \
       McpServerStartupState::Ready);";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Check "assert!(!chat.bottom_pane.status_indicator_visible());" ]

(* src/chatwidget/tests/mcp_startup.rs:177 *)
let mcp_startup_warning_identity_survives_resume_and_task_switch () =
  scenario
    [ Act "use AppServerTurnStatus::Completed;";
      Act "use AppServerTurnStatus::InProgress;";
      Act "use ReplayKind::ResumeInitialMessages;";
      Act "use ReplayKind::ThreadSnapshot;";
      Act "for (replay_kind, status) in [ (ResumeInitialMessages, \
       Completed), (ResumeInitialMessages, InProgress), (ThreadSnapshot, \
       Completed), ] { ... }" ]

(* src/chatwidget/tests/mcp_startup.rs:211 *)
let mcp_startup_complete_does_not_clear_running_task () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Check "assert!(chat.bottom_pane.status_indicator_visible());";
      Act "notify_mcp_status(&mut chat, \"schaltwerk\", \
       McpServerStartupState::Starting);";
      Act "notify_mcp_status(&mut chat, \"schaltwerk\", \
       McpServerStartupState::Ready);";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Check "assert!(chat.bottom_pane.status_indicator_visible());";
      Check "assert_eq!(chat.status_state.current_status.header, \
       \"Working\");" ]

(* src/chatwidget/tests/mcp_startup.rs:228 *)
let review_opens_during_mcp_startup () =
  scenario
    [ Act "for dismiss_completion in [false, true] { ... }" ]

(* src/chatwidget/tests/mcp_startup.rs:254 *)
let inline_review_submits_during_mcp_startup () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "notify_mcp_status(&mut chat, \"slow\", \
       McpServerStartupState::Starting);";
      Act "chat.bottom_pane.set_composer_text( \"/review check \
       regressions\".to_string(), Vec::new(), Vec::new(), );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_eq!( op_rx.try_recv().expect(\"review command\"), \
       Op::Review { target: ReviewTarget::Custom { instructions: \"check \
       regressions\".to_string(), } } );";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"\");" ]

(* src/chatwidget/tests/mcp_startup.rs:278 *)
let review_and_fork_during_mcp_startup_preserve_drafts_when_foreground_work_is_pending () =
  scenario
    [ Act "for activity in [\"turn\", \"review\", \"pending\", \"queued\", \
       \"images\"] { ... }" ]

(* src/chatwidget/tests/mcp_startup.rs:334 *)
let pending_mcp_startup_does_not_block_queued_follow_up () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "notify_mcp_status(&mut chat, \"slow\", \
       McpServerStartupState::Starting);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.queue_user_message(\"queued follow-up\".into());";
      Act "handle_turn_completed(&mut chat, \"turn-1\", /*duration_ms*/ \
       None);";
      Check "assert!(chat.mcp_startup_status.is_some());";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Check "assert_matches!(next_submit_op(&mut op_rx), Op::UserTurn { \
       items, .. } if items == vec![ UserInput::Text { text: \"queued \
       follow-up\".to_string(), text_element...";
      Act "chat.finish_mcp_startup();";
      Check "assert!(chat.input_queue.user_turn_pending_start);" ]

(* src/chatwidget/tests/mcp_startup.rs:359 *)
let pending_mcp_startup_dispatches_queued_slash_commands () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.empty_state_animation.borrow_mut().start_fresh();";
      Act "notify_mcp_status(&mut chat, \"slow\", \
       McpServerStartupState::Starting);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.bottom_pane .set_composer_text(\"/resume\".to_string(), \
       Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, \
       KeyModifiers::NONE));";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenResumePicker));";
      Check "assert_no_submit_op(&mut op_rx);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 48, \
       /*height*/ 17, );";
      Setup "let mut buffer = ratatui::buffer::Buffer::empty(area);";
      Check "assert!( chat.empty_state_animation .borrow_mut() .render_in( \
       area, &mut buffer, crate::empty_state_animation::Presentation::Anima\
       ted, ) .is_some() );" ]

(* src/chatwidget/tests/mcp_startup.rs:388 *)
let pending_mcp_startup_does_not_reject_queued_compaction () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "notify_mcp_status(&mut chat, \"slow\", \
       McpServerStartupState::Starting);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.bottom_pane .set_composer_text(\"/compact\".to_string(), \
       Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, \
       KeyModifiers::NONE));";
      Act "handle_turn_completed(&mut chat, \"turn-1\", /*duration_ms*/ \
       None);";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, AppEvent::CodexOp(Op::Compact))) );" ]

(* src/chatwidget/tests/mcp_startup.rs:406 *)
let pending_mcp_startup_does_not_drain_follow_up_before_review_starts () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "notify_mcp_status(&mut chat, \"slow\", \
       McpServerStartupState::Starting);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "for (message, key) in [ (\"/review\", KeyCode::Enter), (\"queued \
       follow-up\", KeyCode::Tab), ] { ... }";
      Act "chat.bottom_pane .set_composer_text(\"new draft\".to_string(), \
       Vec::new(), Vec::new());";
      Act "handle_turn_completed(&mut chat, \"turn-1\", /*duration_ms*/ \
       None);";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"new draft\");";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| { matches!(event, AppEvent::CodexOp(Op::Review { .. \
       })) }) );" ]

(* src/chatwidget/tests/mcp_startup.rs:436 *)
let pending_mcp_startup_does_not_unblock_external_review () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "notify_mcp_status(&mut chat, \"slow\", \
       McpServerStartupState::Starting);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_local_worktree_operations(/*enabled*/ false);";
      Act "chat.bottom_pane .set_composer_text(\"/fork\".into(), \
       Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, AppEvent::ForkCurrentSession { name: \
       None })) );";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"\");";
      Act "handle_entered_review_mode(&mut chat, \"current changes\");";
      Check "assert!(chat.bottom_pane.status_indicator_visible());";
      Act "chat.queue_user_message(\"queued follow-up\".into());" ]

(* src/chatwidget/tests/mcp_startup.rs:476 *)
let pending_mcp_startup_does_not_unblock_foreground_shell () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "notify_mcp_status(&mut chat, \"slow\", \
       McpServerStartupState::Starting);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.queue_user_message_with_options( \"!echo hi\".into(), \
       QueuedInputAction::RunShell, Vec::new(), );";
      Check "assert_matches!(op_rx.try_recv(), Ok(Op::RunUserShellCommand { \
       command }) if command == \"echo hi\");";
      Act "chat.bottom_pane .set_composer_text(\"queued \
       follow-up\".to_string(), Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);";
      Check "assert_no_submit_op(&mut op_rx);";
      Act "chat.finish_mcp_startup();";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);" ]

(* src/chatwidget/tests/mcp_startup.rs:505 *)
let pending_mcp_startup_does_not_unblock_foreground_compaction () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(crate::slash_command::SlashCommand::Compact\
       );";
      Act "notify_mcp_status(&mut chat, \"slow\", \
       McpServerStartupState::Starting);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.queue_user_message(\"queued follow-up\".into());";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/mcp_startup.rs:518 *)
let turn_start_preserves_active_mcp_startup_header () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "notify_mcp_status(&mut chat, \"schaltwerk\", \
       McpServerStartupState::Starting);";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Check "assert_eq!( chat.status_state.current_status.header, \"Booting \
       MCP server: schaltwerk\" );";
      Act "notify_mcp_status(&mut chat, \"schaltwerk\", \
       McpServerStartupState::Ready);";
      Check "assert_eq!(chat.status_state.current_status.header, \
       \"Working\");" ]

(* src/chatwidget/tests/mcp_startup.rs:536 *)
let turn_start_replaces_idle_completed_mcp_startup_header () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "notify_mcp_status(&mut chat, \"schaltwerk\", \
       McpServerStartupState::Starting);";
      Act "notify_mcp_status(&mut chat, \"schaltwerk\", \
       McpServerStartupState::Ready);";
      Check "assert!(!chat.bottom_pane.is_task_running());";
      Check "assert_eq!( chat.status_state.current_status.header, \"Booting \
       MCP server: schaltwerk\" );";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Check "assert_eq!(chat.status_state.current_status.header, \
       \"Working\");" ]

(* src/chatwidget/tests/mcp_startup.rs:555 *)
let app_server_mcp_startup_failure_renders_warning_history () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Setup "let width: u16 = 120;";
      Act "for environment_id in [\"env-a\", \"env-b\"] { ... }";
      Check "assert_eq!( chat.status_state.current_status.header, \
       \"Starting MCP servers (0/2): notes (environment env-a), notes \
       (environment env-b)\" );";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Act "for _ in 0..2 { ... }";
      Setup "let failure_cells = drain_insert_history_with(&mut rx, |cell| \
       cell.transcript_lines(width));";
      Setup "let failure_text = failure_cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<String>();";
      Check "assert_eq!( failure_text, \"⚠ notes (environment env-a): MCP \
       client for `notes` failed to start: handshake failed\\n\" );";
      Check "assert!(!failure_text.contains(\"MCP startup incomplete\"));" ]

(* src/chatwidget/tests/mcp_startup.rs:652 *)
let mcp_startup_failure_restores_running_status_header () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "notify_mcp_status(&mut chat, \"alpha\", \
       McpServerStartupState::Starting);";
      Act "notify_mcp_status(&mut chat, \"beta\", \
       McpServerStartupState::Starting);";
      Check "assert!( chat.status_state .current_status .header \
       .starts_with(\"Starting MCP servers\") );";
      Act "notify_mcp_status_error( &mut chat, \"alpha\", \"MCP client for \
       `alpha` failed to start: handshake failed\", );";
      Act "notify_mcp_status(&mut chat, \"beta\", \
       McpServerStartupState::Ready);";
      Setup "let warnings = drain_insert_history(&mut rx);";
      Snapshot "insta::assert_snapshot!( \"runtime_mcp_warning\", warnings \
       .iter() .map(|lines| lines_to_single_string(lines)) \
       .collect::<String>() );";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Check "assert!(chat.bottom_pane.status_indicator_visible());" ]

(* src/chatwidget/tests/mcp_startup.rs:687 *)
let mcp_startup_complete_preserves_review_status () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "notify_mcp_status(&mut chat, \"alpha\", \
       McpServerStartupState::Starting);";
      Check "assert!( chat.status_state .current_status .header \
       .starts_with(\"Booting MCP server\") );";
      Act "chat.on_guardian_assessment(GuardianAssessmentEvent { \
       review_reason: None, model_context: None, id: \
       \"guardian-1\".to_string(), target_item_id: Some(\"guardian-...";
      Act "notify_mcp_status(&mut chat, \"alpha\", \
       McpServerStartupState::Ready);";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Check "assert!(chat.bottom_pane.status_indicator_visible());";
      Check "assert_eq!( chat.status_state.current_status.header, \
       \"Reviewing approval request\" );";
      Check "assert_eq!( chat.status_state.current_status.details, \
       Some(\"rm -rf '/tmp/guardian target'\".to_string()) );" ]

(* src/chatwidget/tests/mcp_startup.rs:737 *)
let app_server_mcp_startup_lag_settles_startup_and_tracks_new_starts () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "notify_mcp_status(&mut chat, \"beta\", \
       McpServerStartupState::Starting);";
      Act "notify_mcp_status(&mut chat, \"alpha\", \
       McpServerStartupState::Starting);";
      Act "notify_mcp_status_error( &mut chat, \"alpha\", \"MCP client for \
       `alpha` failed to start: handshake failed\", );";
      Setup "let _ = drain_insert_history(&mut rx);";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Act "chat.finish_mcp_startup_after_lag();";
      Setup "let summary_text = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) .collect::<String>();";
      Snapshot "insta::assert_snapshot!(summary_text, @r\" ⚠ MCP startup \
       incomplete (failed: alpha) \");";
      Check "assert!(!chat.bottom_pane.is_task_running());";
      Act "notify_mcp_status(&mut chat, \"beta\", \
       McpServerStartupState::Starting);" ]

(* src/chatwidget/tests/mcp_startup.rs:775 *)
let app_server_mcp_startup_lag_reports_only_explicit_cancellations () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "notify_mcp_status(&mut chat, \"beta\", \
       McpServerStartupState::Starting);";
      Act "notify_mcp_status(&mut chat, \"alpha\", \
       McpServerStartupState::Starting);";
      Act "notify_mcp_status(&mut chat, \"alpha\", \
       McpServerStartupState::Cancelled);";
      Setup "let _ = drain_insert_history(&mut rx);";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Act "chat.finish_mcp_startup_after_lag();";
      Setup "let summary_text = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) .collect::<String>();";
      Check "assert_eq!( summary_text, \"⚠ MCP startup interrupted. The \
       following servers were not initialized: alpha\\n\" );";
      Check "assert!(!chat.bottom_pane.is_task_running());" ]

(* src/chatwidget/tests/mcp_startup.rs:800 *)
let app_server_mcp_startup_reports_failure_after_lag () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "notify_mcp_status(&mut chat, \"alpha\", \
       McpServerStartupState::Starting);";
      Act "chat.finish_mcp_startup_after_lag();";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Act "notify_mcp_status_error( &mut chat, \"alpha\", \"MCP client for \
       `alpha` failed to start: handshake failed\", );";
      Setup "let warning_text = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) .collect::<String>();";
      Check "assert!(warning_text.contains(\"MCP client for `alpha` failed \
       to start: handshake failed\"));";
      Check "assert!(warning_text.contains(\"MCP startup incomplete \
       (failed: alpha)\"));";
      Check "assert!(!warning_text.contains(\"MCP startup interrupted\"));" ]

(* src/chatwidget/tests/mcp_startup.rs:824 *)
let reported_mcp_startup_rechecks_an_identical_failure_after_lag () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "notify_mcp_status_error(&mut chat, \"alpha\", \"handshake \
       failed\");";
      Setup "let first = drain_insert_history(&mut rx);";
      Check "assert!(!first.is_empty());";
      Act "chat.finish_mcp_startup_after_lag();";
      Act "notify_mcp_status_error(&mut chat, \"alpha\", \"handshake \
       failed\");";
      Check "assert_eq!(drain_insert_history(&mut rx), first);";
      Check "assert!(!chat.bottom_pane.is_task_running());" ]

(* src/chatwidget/tests/mcp_startup.rs:837 *)
let app_server_mcp_startup_reports_cancellation_after_lag () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "notify_mcp_status(&mut chat, \"alpha\", \
       McpServerStartupState::Starting);";
      Act "chat.finish_mcp_startup_after_lag();";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Act "notify_mcp_status(&mut chat, \"alpha\", \
       McpServerStartupState::Cancelled);";
      Setup "let warning_text = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) .collect::<String>();";
      Check "assert_eq!( warning_text, \"⚠ MCP startup interrupted. The \
       following servers were not initialized: alpha\\n\" );" ]

(* src/chatwidget/tests/mcp_startup.rs:858 *)
let app_server_mcp_startup_after_lag_can_settle_without_starting_updates () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "chat.finish_mcp_startup_after_lag();";
      Act "notify_mcp_status_error( &mut chat, \"alpha\", \"MCP client for \
       `alpha` failed to start: handshake failed\", );";
      Setup "let failure_text = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) .collect::<String>();";
      Check "assert!(failure_text.contains(\"MCP client for `alpha` failed \
       to start: handshake failed\"));";
      Check "assert!(failure_text.contains(\"MCP startup incomplete \
       (failed: alpha)\"));";
      Check "assert!(!chat.bottom_pane.is_task_running());";
      Act "notify_mcp_status(&mut chat, \"beta\", \
       McpServerStartupState::Ready);";
      Setup "let summary_text = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) .collect::<String>();";
      Check "assert!(summary_text.is_empty());";
      Check "assert!(!chat.bottom_pane.is_task_running());" ]

(* src/chatwidget/tests/mcp_startup.rs:889 *)
let app_server_mcp_startup_late_failure_does_not_reopen_the_next_round () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "notify_mcp_status(&mut chat, \"alpha\", \
       McpServerStartupState::Starting);";
      Act "notify_mcp_status_error( &mut chat, \"alpha\", \"MCP client for \
       `alpha` failed to start: handshake failed\", );";
      Act "notify_mcp_status(&mut chat, \"beta\", \
       McpServerStartupState::Starting);";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "chat.finish_mcp_startup_after_lag();";
      Setup "let _ = drain_insert_history(&mut rx);";
      Check "assert!(!chat.bottom_pane.is_task_running());";
      Act "notify_mcp_status_error( &mut chat, \"alpha\", \"MCP client for \
       `alpha` failed to start: stale handshake failed\", );";
      Check "assert!(!drain_insert_history(&mut rx).is_empty());";
      Check "assert!(!chat.bottom_pane.is_task_running());" ]

(* src/chatwidget/tests/mcp_startup.rs:933 *)
let app_server_mcp_startup_completed_failure_does_not_carry_into_the_next_round () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "chat.finish_mcp_startup_after_lag();";
      Act "notify_mcp_status(&mut chat, \"alpha\", \
       McpServerStartupState::Starting);";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Act "notify_mcp_status_error( &mut chat, \"alpha\", \"MCP client for \
       `alpha` failed to start: handshake failed\", );";
      Setup "let failure_text = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) .collect::<String>();";
      Check "assert!(failure_text.contains(\"MCP client for `alpha` failed \
       to start: handshake failed\"));";
      Check "assert!(failure_text.contains(\"MCP startup incomplete \
       (failed: alpha)\"));";
      Act "notify_mcp_status(&mut chat, \"beta\", \
       McpServerStartupState::Starting);";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Check "assert!(chat.bottom_pane.is_task_running());" ]

(* src/chatwidget/tests/mcp_startup.rs:970 *)
let app_server_mcp_startup_next_reported_start_reactivates_progress () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "notify_mcp_status(&mut chat, \"initial\", \
       McpServerStartupState::Starting);";
      Act "notify_mcp_status(&mut chat, \"initial\", \
       McpServerStartupState::Ready);";
      Act "notify_mcp_status(&mut chat, \"runtime\", \
       McpServerStartupState::Starting);";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Act "notify_mcp_status_error( &mut chat, \"runtime\", \"MCP client \
       for `runtime` failed to start: handshake failed\", );";
      Setup "let summary_text = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) .collect::<String>();";
      Check "assert!(summary_text.contains(\"MCP client for `runtime` \
       failed to start: handshake failed\"));";
      Check "assert!(summary_text.contains(\"MCP startup incomplete \
       (failed: runtime)\"));";
      Check "assert!(!chat.bottom_pane.is_task_running());" ]

(* src/chatwidget/tests/mcp_startup.rs:996 *)
let disconnect_drops_stale_mcp_activity_but_keeps_an_active_turn_busy () =
  scenario
    [ Act "for running in [false, true] { ... }" ]

(* ---- src/chatwidget/tests/misalignment_policy_tests.rs ---- *)

(* src/chatwidget/tests/misalignment_policy_tests.rs:5 *)
let error_message = "Responses API returned misalignment_policy_violation"

(* src/chatwidget/tests/misalignment_policy_tests.rs:8 *)
let misalignment_precaution_retires_voice_and_keeps_late_turn_blocked () =
  scenario
    [ Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "handle_turn_started(&mut chat, \"unsafe-turn\");";
      Act "activate_voice_for_thread(&mut chat, thread_id);";
      Act "handle_error( &mut chat, ERROR_MESSAGE, \
       Some(CodexErrorInfo::MisalignmentPolicyViolation), );";
      Check "assert!(!chat.realtime_conversation_is_running());";
      Check "assert_matches!( ops.try_recv(), \
       Ok(Op::RealtimeConversationStop { thread_id: stopped }) if stopped \
       == thread_id );";
      Check "assert!(ops.try_recv().is_err());";
      Check "assert!(chat.has_misalignment_policy_violation());";
      Check "assert!(!chat.bottom_pane.composer_input_enabled());";
      Check "assert!(chat.submit_op(Op::RealtimeConversationStop { \
       thread_id }));" ]

(* src/chatwidget/tests/misalignment_policy_tests.rs:50 *)
let misalignment_policy_failure_stops_the_thread_and_renders_once () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.handle_server_notification( \
       ServerNotification::ModelSafetyBufferingUpdated(ModelSafetyBuffering\
       UpdatedNotification { thread_id: thread_id.to_string(),...";
      Check "assert!( render_bottom_popup(&chat, /*width*/ 80) \
       .contains(\"Giving this request a little extra thought\") );";
      Act "chat.queue_user_message(UserMessage::from(\"queued follow-up\"));";
      Act "chat.bottom_pane .set_composer_text(\"stale draft\".to_string(), \
       Vec::new(), Vec::new());";
      Act "chat.add_async_questions( \"question\", \
       &[codex_protocol::items::AsyncUserInputQuestion { title: \"Which \
       way?\".into(), options: None, }], );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.bottom_pane.handle_paste(\"answer\".into());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::ALT));" ]

(* src/chatwidget/tests/misalignment_policy_tests.rs:174 *)
let misalignment_turn_end_discards_history_search_and_question_drafts () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "handle_turn_started(&mut chat, \"turn\");";
      Act "chat.bottom_pane .handle_paste(\"blocked draft \".repeat(/*n*/ \
       200));";
      Act "chat.bottom_pane .set_remote_image_urls(vec![\"https://example.co\
       m/blocked.png\".into()]);";
      Act "chat.add_async_questions( \"question\", \
       &[codex_protocol::items::AsyncUserInputQuestion { title: \"Which \
       way?\".into(), options: None, }], );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.bottom_pane.handle_paste(\"answer\".into());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::ALT));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
       KeyModifiers::CONTROL));";
      Act "chat.handle_server_notification( \
       ServerNotification::TurnCompleted(TurnCompletedNotification { \
       thread_id: thread_id.to_string(), turn: app_server_turn( \"turn..." ]

(* src/chatwidget/tests/misalignment_policy_tests.rs:229 *)
let review_details () =
  scenario
    [ Act "codex_app_server_protocol::MisalignmentErrorDetails { \
       error_type: Some(\"new_category\".to_string()), review_target: \
       None, detailed_explanation: Some( \"The age..." ]

(* src/chatwidget/tests/misalignment_policy_tests.rs:242 *)
let select_review () =
  scenario
    [ Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "std::iter::from_fn(|| rx.try_recv().ok()) .find_map(|event| \
       match event { AppEvent::ReviewMisalignment(review) => Some(review), \
       _ => None, }) .expect(\"review..." ]

(* src/chatwidget/tests/misalignment_policy_tests.rs:256 *)
let misalignment_review_requires_current_findings () =
  scenario
    [ Setup "let (mut chat, mut rx, _) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.on_misalignment_error(Some(\"turn-1\".to_string()), \
       Some(review_details()));";
      Setup "let review = select_review(&mut chat, &mut rx);";
      Act "chat.show_misalignment_review_confirmation(Arc::clone(&review));";
      Act "chat.bottom_pane .set_status_line(Some(\"test project\".into()));";
      Snapshot "assert_chatwidget_snapshot!( \
       \"misalignment_review_narrow\", render_bottom_popup(&chat, \
       /*width*/ 38) );";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert!( matches!(rx.try_recv(), \
       Ok(AppEvent::ContinueMisalignment(current)) if \
       Arc::ptr_eq(&current, &review)) );";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert!(rx.try_recv().is_err());" ]

(* ---- src/chatwidget/tests/model_display_name_tests.rs ---- *)

(* src/chatwidget/tests/model_display_name_tests.rs:7 *)
let model_command_popup_tracks_current_display_name () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(\"provider-model\")).await;";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "preset.model = \"provider-model\".to_string();";
      Act "preset.display_name = \"Custom Model\".to_string();";
      Act "set_test_model_catalog(&mut chat, vec![preset]);";
      Act "chat.set_model(\"provider-model\");";
      Act "chat.bottom_pane .set_composer_text(\"/m\".into(), vec![], \
       vec![]);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!(popup.contains(\"Custom Model · choose model\"), \
       \"{popup}\");";
      Act "chat.set_model(\"other-model\");";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!(popup.contains(\"other-model · choose model\"));" ]

(* src/chatwidget/tests/model_display_name_tests.rs:26 *)
let custom_model_display_name_in_pickers_preserves_selection_slug () =
  scenario
    [ Setup "let slug = \"us.openai.gpt-5.6-luna\";";
      Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(Some(slug)).await;";
      Setup "let preset = crate::app_server_session::model_preset_from_api_m\
       odel( serde_json::from_value(serde_json::json!({ \"id\": slug, \
       \"model\": slug, \"displayName\": \"GP...";
      Setup "let mut auto = preset.clone();";
      Act "auto.id = \"codex-auto-fast\".to_string();";
      Act "auto.model = auto.id.clone();";
      Act "auto.display_name = \"Auto Fast\".to_string();";
      Act "set_test_model_catalog(&mut chat, vec![auto, preset.clone()]);";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::High));";
      Act "chat.open_model_popup_with_presets(chat.model_catalog.models().to\
       _vec());";
      Snapshot "assert_chatwidget_snapshot!( \
       \"custom_model_display_name_quick_picker\", \
       render_bottom_popup(&chat, /*width*/ 80) );";
      Act "chat.handle_key_event(KeyCode::Enter.into());" ]

(* src/chatwidget/tests/model_display_name_tests.rs:77 *)
let custom_model_display_name_in_status_line_and_fallback () =
  scenario
    [ Act "use ratatui::Terminal;";
      Act "use ratatui::backend::TestBackend;";
      Setup "let slug = \"us.openai.gpt-5.6-luna\";";
      Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(slug)).await;";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "preset.model = slug.to_string();";
      Act "preset.display_name = \"GPT-5.6 Luna\".to_string();";
      Act "preset.show_in_picker = false;";
      Act "set_test_model_catalog(&mut chat, vec![preset]);";
      Act "chat.show_welcome_banner = false;";
      Act "chat.local_settings.tui.status_line = Some(vec![ \
       \"model-name\".to_string(), \"model-with-reasoning\".to_string(), ]);";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::High));" ]

(* ---- src/chatwidget/tests/model_picker_tests.rs ---- *)

(* src/chatwidget/tests/model_picker_tests.rs:11 *)
let model_picker_explains_an_older_local_server_catalog () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Setup "let client = \"0.177.3\";";
      Setup "let server = Some(\"0.157.0\");";
      Setup "let endpoint = RemoteAppServerEndpoint::UnixSocket { \
       socket_path: AbsolutePathBuf::relative_to_current_dir(\"daemon.sock\
       \").unwrap(), };";
      Setup "let local = AppServerTarget::LocalDaemon { endpoint: \
       endpoint.clone(), allow_embedded_fallback: true, };";
      Act "chat.remote_connection = remote_connection_status_value(&local, \
       server);";
      Setup "let version_only = chat.model_menu_warning_line(client);";
      Snapshot "insta::assert_snapshot!( version_only.as_ref().unwrap(), \
       @\"Older server v0.157.0 may list fewer models than CLI v0.177.3.\" \
       );";
      Act "chat.remote_connection.as_mut().unwrap().is_managed_daemon = true;";
      Snapshot "insta::assert_snapshot!( \
       chat.model_menu_warning_line(client).unwrap(), @\"Older server \
       v0.157.0 may list fewer models than CLI v0.177.3. To update, see \
       /daem...";
      Act "chat.set_feature_enabled(Feature::DaemonUpdates, /*enabled*/ \
       false);";
      Check "assert_eq!(chat.model_menu_warning_line(client), version_only);" ]

(* src/chatwidget/tests/model_picker_tests.rs:64 *)
let model_picker_compact_hint_and_actions_follow_configured_bindings () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "keymap.list.accept = vec![key_hint::plain(KeyCode::F(3))];";
      Act "keymap.list.cancel = vec![key_hint::plain(KeyCode::F(2))];";
      Act "chat.bottom_pane.set_keymap_bindings(&keymap);";
      Act "chat.open_all_models_popup();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 40);";
      Check "assert_eq!(popup.lines().last().unwrap().trim(), \"f3 select · \
       f2 back\");";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::F(3)));";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenReasoningPopup \
       { .. }));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::F(2)));";
      Check "assert!(chat.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/model_picker_tests.rs:80 *)
let model_picker_opens_after_discovery_populates_an_empty_catalog () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let presets = chat.model_catalog.models().to_vec();";
      Act "Arc::make_mut(&mut chat.model_catalog).set_models(Vec::new());";
      Act "chat.open_model_popup();";
      Setup "let loading = render_bottom_popup(&chat, /*width*/ 80);";
      Setup "let loading_title = loading.lines().find(|line| \
       line.contains(\"Loading models\"));";
      Snapshot "insta::assert_snapshot!(loading_title.unwrap().trim(), \
       @\"Loading models…\");";
      Setup "let obsolete = chat.model_popup_request_id.unwrap();";
      Check "assert!(chat.welcome_models().is_none());";
      Act "chat.handle_key_event(KeyCode::Esc.into());";
      Check "assert!(chat.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/model_picker_tests.rs:103 *)
let model_picker_keeps_choices_session_only_until_the_new_source_is_verified () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "preset.model = \"old-endpoint-model\".into();";
      Act "preset.supported_reasoning_efforts.clear();";
      Act "preset.default_reasoning_effort = ReasoningEffortConfig::Medium;";
      Setup "let id = chat.config.model_provider_id.clone();";
      Setup "let mut old = chat.config.model_providers[&id].clone();";
      Act "old.base_url = Some(\"https://old.example/v1\".into());";
      Setup "let catalogs = crate::model_catalog::ProviderCatalogs::new( \
       Some(id.clone()), vec![preset.clone()], Some(&old), );";
      Act "catalogs.insert(Some(id.clone()), Vec::new(), /*definition*/ \
       None);";
      Act "chat.model_catalog = \
       Arc::new(ModelCatalog::from_catalogs(catalogs.clone()));" ]

(* src/chatwidget/tests/model_picker_tests.rs:142 *)
let daybreak_refresh_releases_queued_input_only_after_the_current_lookup_finishes () =
  scenario
    [ Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.status_account_display = Some(StatusAccountDisplay::ApiKey);";
      Act "chat.set_feature_enabled(Feature::CliDaybreak, /*enabled*/ true);";
      Act "chat.set_feature_enabled(Feature::ApiKeyCyberAccessPrograms, \
       /*enabled*/ true);";
      Act "chat.set_daybreak_enabled(/*enabled*/ true);";
      Act "chat.refresh_account_scoped_models();";
      Setup "let stale = chat.model_popup_request_id.unwrap();";
      Check "assert!(chat.queue_user_message(\"queued prompt\".into()));";
      Act "chat.refresh_account_scoped_models();";
      Setup "let current = chat.model_popup_request_id.unwrap();";
      Act "chat.on_models_loaded(stale, Ok(Vec::new()));" ]

(* src/chatwidget/tests/model_picker_tests.rs:163 *)
let model_picker_restores_provider_models_and_ignores_late_replies () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Setup "let mut session = configured_thread_session(ThreadId::new());";
      Act "session.model_provider_id = \"openai\".into();";
      Setup "let defaults = chat.model_catalog.models().to_vec();";
      Setup "let mut alternate = defaults[0].clone();";
      Act "alternate.model = \"alternate-only\".into();";
      Setup "let alternate = vec![alternate];";
      Act "chat.handle_thread_session(session.clone());";
      Act "chat.open_model_popup();";
      Setup "let stale = chat.model_popup_request_id.unwrap();";
      Setup "let mut other = session.clone();";
      Act "other.thread_id = ThreadId::new();" ]

(* src/chatwidget/tests/model_picker_tests.rs:210 *)
let first_remote_thread_checks_the_catalog_provider_not_the_local_default () =
  scenario
    [ Act "for provider in [Some(\"remote\"), None] { ... }" ]

(* src/chatwidget/tests/model_picker_tests.rs:237 *)
let switching_threads_restarts_a_pending_refresh_for_the_same_provider () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.handle_thread_session(configured_thread_session(ThreadId::ne\
       w()));";
      Setup "let cached = chat.model_catalog.models().to_vec();";
      Check "assert!(!cached.is_empty());";
      Act "chat.refresh_account_scoped_models();";
      Setup "let stale = chat.model_popup_request_id.unwrap();";
      Act "chat.handle_thread_session(configured_thread_session(ThreadId::ne\
       w()));";
      Setup "let current = chat.model_popup_request_id.expect(\"replacement \
       refresh\");";
      Check "assert_eq!(chat.model_catalog.models(), cached);";
      Setup "let mut refreshed = cached;";
      Act "refreshed[0].description = \"Updated model details\".into();" ]

(* src/chatwidget/tests/model_picker_tests.rs:257 *)
let legacy_remote_picker_keeps_the_server_catalog_unscoped () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_params_mode = crate::ThreadParamsMode::Remote;";
      Setup "let preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "chat.model_catalog = Arc::new(ModelCatalog::new( \
       vec![preset.clone()], /*provider*/ None, ));";
      Setup "let mut session = configured_thread_session(ThreadId::new());";
      Act "session.model_provider_id = \"alternate\".into();";
      Act "chat.handle_thread_session(session);";
      Check "assert!(chat.welcome_models().is_none());";
      Act "chat.open_model_popup();";
      Check "assert_eq!(chat.model_catalog.provider(), None);";
      Check "assert_eq!(chat.model_catalog.models(), &[preset]);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);" ]

(* src/chatwidget/tests/model_picker_tests.rs:277 *)
let initial_session_catalog_refresh_restores_reasoning_shortcuts () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let presets = chat.model_catalog.models().to_vec();";
      Act "chat.clear_account_models(/*except_provider*/ None);";
      Act "chat.refresh_account_scoped_models();";
      Setup "let stale = chat.model_popup_request_id.unwrap();";
      Setup "let mut session = configured_thread_session(ThreadId::new());";
      Act "session.model = \"gpt-5.5\".into();";
      Act "session.reasoning_effort = Some(ReasoningEffortConfig::Medium);";
      Act "chat.handle_thread_session(session);";
      Check "assert!(!chat.on_models_loaded(stale, Ok(presets.clone())));";
      Setup "let current = std::iter::from_fn(|| events.try_recv().ok()) \
       .find_map(|event| match event { AppEvent::FetchModels { request_id \
       } if request_id != stale => So..." ]

let all_scenarios =
  [ widget_homes_remain_isolated_until_their_owners_drop ();
    list_spacing_streams_compact_then_reflows_on_completion_or_interruption ();
    reserve_snapshot ();
    luna_reserve_selector_supports_arrows_enter_shortcuts_and_escape_without_losing_draft ();
    luna_reserve_status_tracks_the_active_model ();
    luna_reserve_usage_survives_banner_dismissal_and_typing_during_a_turn ();
    luna_reserve_prompt_preserves_the_composer_palette_on_exit ();
    notify_mcp_status ();
    notify_mcp_status_error ();
    mcp_startup_ignores_status_for_other_thread ();
    mcp_apps_readiness_retries_an_in_flight_installed_mention_lookup ();
    mcp_startup_dedupes_same_round_duplicate_failure_warning ();
    mcp_startup_header_booting_snapshot ();
    mcp_startup_updates_preserve_plan_stream_status_suppression ();
    mcp_startup_warning_identity_survives_resume_and_task_switch ();
    mcp_startup_complete_does_not_clear_running_task ();
    review_opens_during_mcp_startup ();
    inline_review_submits_during_mcp_startup ();
    review_and_fork_during_mcp_startup_preserve_drafts_when_foreground_work_is_pending ();
    pending_mcp_startup_does_not_block_queued_follow_up ();
    pending_mcp_startup_dispatches_queued_slash_commands ();
    pending_mcp_startup_does_not_reject_queued_compaction ();
    pending_mcp_startup_does_not_drain_follow_up_before_review_starts ();
    pending_mcp_startup_does_not_unblock_external_review ();
    pending_mcp_startup_does_not_unblock_foreground_shell ();
    pending_mcp_startup_does_not_unblock_foreground_compaction ();
    turn_start_preserves_active_mcp_startup_header ();
    turn_start_replaces_idle_completed_mcp_startup_header ();
    app_server_mcp_startup_failure_renders_warning_history ();
    mcp_startup_failure_restores_running_status_header ();
    mcp_startup_complete_preserves_review_status ();
    app_server_mcp_startup_lag_settles_startup_and_tracks_new_starts ();
    app_server_mcp_startup_lag_reports_only_explicit_cancellations ();
    app_server_mcp_startup_reports_failure_after_lag ();
    reported_mcp_startup_rechecks_an_identical_failure_after_lag ();
    app_server_mcp_startup_reports_cancellation_after_lag ();
    app_server_mcp_startup_after_lag_can_settle_without_starting_updates ();
    app_server_mcp_startup_late_failure_does_not_reopen_the_next_round ();
    app_server_mcp_startup_completed_failure_does_not_carry_into_the_next_round ();
    app_server_mcp_startup_next_reported_start_reactivates_progress ();
    disconnect_drops_stale_mcp_activity_but_keeps_an_active_turn_busy ();
    misalignment_precaution_retires_voice_and_keeps_late_turn_blocked ();
    misalignment_policy_failure_stops_the_thread_and_renders_once ();
    misalignment_turn_end_discards_history_search_and_question_drafts ();
    review_details ();
    select_review ();
    misalignment_review_requires_current_findings ();
    model_command_popup_tracks_current_display_name ();
    custom_model_display_name_in_pickers_preserves_selection_slug ();
    custom_model_display_name_in_status_line_and_fallback ();
    model_picker_explains_an_older_local_server_catalog ();
    model_picker_compact_hint_and_actions_follow_configured_bindings ();
    model_picker_opens_after_discovery_populates_an_empty_catalog ();
    model_picker_keeps_choices_session_only_until_the_new_source_is_verified ();
    daybreak_refresh_releases_queued_input_only_after_the_current_lookup_finishes ();
    model_picker_restores_provider_models_and_ignores_late_replies ();
    first_remote_thread_checks_the_catalog_provider_not_the_local_default ();
    switching_threads_restarts_a_pending_refresh_for_the_same_provider ();
    legacy_remote_picker_keeps_the_server_catalog_unscoped ();
    initial_session_catalog_refresh_restores_reasoning_shortcuts () ]
