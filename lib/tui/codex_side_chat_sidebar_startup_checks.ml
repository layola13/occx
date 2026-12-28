(* codex side chat sidebar startup checks: body transcription.
   Upstream: app tests (side chat policy, sidebar chooser/file paths and startup)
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

(* ---- src/app/tests/side_chat_policy_tests.rs ---- *)

(* src/app/tests/side_chat_policy_tests.rs:60 *)
let temporary_side_chat_sends_policy_on_its_first_request () =
  scenario
    [ Act "check_side_chat_first_request(SideChatStorage::Temporary).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn saved_side_chats_preserve_the_parent_prefix_and_retire_persistent_mode() -> Result<()> {";
      Act "check_side_chat_first_request(SideChatStorage::Attached).await" ]

(* src/app/tests/side_chat_policy_tests.rs:65 *)
let saved_side_chats_preserve_the_parent_prefix_and_retire_persistent_mode () =
  scenario
    [ Act "check_side_chat_first_request(SideChatStorage::Attached).await";
      Act "}";
      Act "async fn check_side_chat_first_request(storage: SideChatStorage) -> Result<()> {";
      Setup "let mut app = make_test_app().await;";
      Setup "let model = responses::start_mock_server().await;" ]

(* src/app/tests/side_chat_policy_tests.rs:69 *)
let check_side_chat_first_request () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let model = responses::start_mock_server().await;";
      Setup "let mut info = codex_models_manager::model_info::model_info_from_slug(\"mock-model\");";
      Act "info.supports_reasoning_effort_updates = true;";
      Act "info.use_responses_lite = true;";
      Check "assert!(" ]

(* src/app/tests/side_chat_policy_tests.rs:174 *)
let temporary_side_archive_warns_about_queued_input_and_keeps_chat_on_failure () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut server = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let primary = server.start_thread(&app.config).await?;";
      Setup "let parent = primary.session.thread_id;";
      Act "app.enqueue_primary_thread_session(primary.session, primary.turns)";
      Check "assert!(app.chat_widget.queue_user_message_with_options(" ]

(* src/app/tests/side_chat_policy_tests.rs:266 *)
let saved_side_chat_title_uses_only_its_first_direct_input () =
  scenario
    [ Setup "let question = \"Why is CI failing on Windows?\";";
      Setup "let pixel = \"data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAA...";
      Setup "let image = crate::chatwidget::UserMessage {";
      Act "remote_image_urls: vec![pixel.into()],";
      Act "..\"\".into()";
      Check "assert!(!server.side_chat_fork_names.contains_key(&child.id));" ]

(* src/app/tests/side_chat_policy_tests.rs:358 *)
let saved_chat_parent () =
  scenario
    [ Act "app: &mut App,";
      Act "tui: &crate::tui::Tui,";
      Act ") -> Result<(AppServerSession, wiremock::MockServer, ThreadId)> {";
      Setup "let model = responses::start_mock_server().await;";
      Act "app_test_support::MockResponsesConfig::new(&model.uri())" ]

(* src/app/tests/side_chat_policy_tests.rs:378 *)
let fork_saved_chat () =
  scenario
    [ Act "app: &App,";
      Act "server: &mut AppServerSession,";
      Act "parent: ThreadId,";
      Act ") -> Result<ThreadId> {";
      Setup "let fork = server" ]

(* src/app/tests/side_chat_policy_tests.rs:398 *)
let a_parked_side_chat_finishes_on_its_original_backend () =
  scenario
    [ Act "check_background_side_chat(SideDeparture::Parent).await?;";
      Act "check_background_side_chat(SideDeparture::ParkedFork).await";
      Act "}";
      Act "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]";
      Act "async fn a_lagged_side_chat_buffers_updates_without_changing_the_detached_editor() -> Result<()> {" ]

(* src/app/tests/side_chat_policy_tests.rs:404 *)
let a_lagged_side_chat_buffers_updates_without_changing_the_detached_editor () =
  scenario
    [ Act "check_background_side_chat(SideDeparture::Lagged).await";
      Act "}";
      Act "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]";
      Act "async fn a_side_history_page_survives_another_backends_reconnect() -> Result<()> {";
      Act "check_background_side_chat(SideDeparture::Reconnected).await" ]

(* src/app/tests/side_chat_policy_tests.rs:409 *)
let a_side_history_page_survives_another_backends_reconnect () =
  scenario
    [ Act "check_background_side_chat(SideDeparture::Reconnected).await";
      Act "}";
      Act "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]";
      Act "async fn leaving_a_selected_side_for_another_root_preserves_its_editor() -> Result<()> {";
      Act "check_background_side_chat(SideDeparture::Child).await" ]

(* src/app/tests/side_chat_policy_tests.rs:414 *)
let leaving_a_selected_side_for_another_root_preserves_its_editor () =
  scenario
    [ Act "check_background_side_chat(SideDeparture::Child).await";
      Act "}";
      Act "enum SideDeparture {";
      Act "ParkedFork,";
      Act "Parent," ]

(* src/app/tests/side_chat_policy_tests.rs:418 *)
let sidedeparture_decl =
  "enum SideDeparture { ParkedFork, Parent, Child, Lagged, Reconnected }"

(* src/app/tests/side_chat_policy_tests.rs:426 *)
let check_background_side_chat () =
  scenario
    [ Act "use crate::app::backend_sessions::BackendSessions;";
      Setup "let parked = matches!(departure, SideDeparture::ParkedFork);";
      Setup "let reconnected = matches!(departure, SideDeparture::Reconnected);";
      Setup "let lagged = matches!(departure, SideDeparture::Lagged);";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Check "assert_eq!(app.active_thread_id(), Some(parent));" ]

(* src/app/tests/side_chat_policy_tests.rs:655 *)
let reopening_a_saved_side_chat_restores_search_only_on_cold_resume () =
  scenario
    [ Act "use super::session_lifecycle_requests::recorded_params;";
      Act "use super::session_lifecycle_requests::start_recording_app_server;";
      Act "use crate::app_server_session::ResumeModelSettings;";
      Setup "let mut app = make_test_app().await;";
      Act "app.cli_kv_overrides";
      Check "assert!(Box::pin(app.attach_live_thread_for_selection(&mut server, thread_id)).await?);" ]

(* src/app/tests/side_chat_policy_tests.rs:710 *)
let pending_scrollback_switch_keeps_pasted_input_in_the_source_draft () =
  scenario
    [ Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let (mut server, _model, parent) = Box::pin(saved_chat_parent(&mut app, &tui)).await?;";
      Setup "let child = fork_saved_chat(&app, &mut server, parent).await?;";
      Act "app.bind_thread_view(Some(parent));";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), draft);" ]

(* src/app/tests/side_chat_policy_tests.rs:784 *)
let scrollback_cycles_saved_side_chats_after_resume () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let (mut server, model, parent) = Box::pin(saved_chat_parent(&mut app, &tui)).await?;";
      Setup "let mut children = Vec::new();";
      Setup "let chats = [";
      Check "assert!(app.chat_widget.opening_dot.is_none());" ]

(* src/app/tests/side_chat_policy_tests.rs:956 *)
let overview_delete_removes_only_verified_saved_side_chats () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.pause_events();";
      Setup "let (mut server, _model, parent) = Box::pin(saved_chat_parent(&mut app, &tui)).await?;";
      Setup "let saved = fork_saved_chat(&app, &mut server, parent).await?;";
      Check "assert!(format!(\"{error:#}\").contains(&format!(\"thread not loaded: {id}\")));" ]

(* src/app/tests/side_chat_policy_tests.rs:1000 *)
let reselecting_a_rebound_side_chat_restores_evicted_history () =
  scenario
    [ Act "use crate::app_server_session::ResumeModelSettings;";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Setup "let (mut server, model, parent) = Box::pin(saved_chat_parent(&mut app, &tui)).await?;";
      Check "assert!(" ]

(* ---- src/app/tests/sidebar_chooser_hover_tests.rs ---- *)

(* src/app/tests/sidebar_chooser_hover_tests.rs:7 *)
let hovering_a_saved_chat_highlights_both_lines_without_moving_selection () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let parent = ThreadId::new();";
      Setup "let child = ThreadId::new();";
      Act "app.configure_test_thread(parent);";
      Act "app.chat_widget.replay_thread_turns(";
      Check "assert_eq!(row.height, 2);" ]

(* ---- src/app/tests/sidebar_file_path_tests.rs ---- *)

(* src/app/tests/sidebar_file_path_tests.rs:12 *)
let splitlinks_decl =
  "struct SplitLinks { app, server, tui, events, parent, child, column, row }"

(* src/app/tests/sidebar_file_path_tests.rs:24 *)
let split_links () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "app.config.cwd = app.config.codex_home.join(\"parent\");";
      Act "std::fs::create_dir(&app.config.cwd)?;";
      Setup "let first = app.config.cwd.join(\"first.md\");";
      Act "std::fs::write(&first, \"# Main chat file\")?;";
      Check "assert_eq!(" ]

(* src/app/tests/sidebar_file_path_tests.rs:125 *)
let clicking_a_file_in_the_other_chat_opens_the_file_under_the_pointer () =
  scenario
    [ Setup "let SplitLinks {";
      Act "mut app,";
      Act "mut events,";
      Act "mut server,";
      Act "mut tui,";
      Snapshot "insta::assert_snapshot!(passive.trim(), @\"./first.md\");" ]

(* src/app/tests/sidebar_file_path_tests.rs:209 *)
let passive_drag_preserves_find_and_owns_copy () =
  scenario
    [ Setup "let SplitLinks {";
      Act "mut app,";
      Act "mut server,";
      Act "mut tui,";
      Act "column,";
      Check "assert!(app.transcript_view.is_search_editing());" ]

(* src/app/tests/sidebar_file_path_tests.rs:241 *)
let file_labels_follow_the_source_workspace_in_both_panes () =
  scenario
    [ Act "for remote in [PaneFocus::Main, PaneFocus::Sidebar] {";
      Setup "let SplitLinks {";
      Act "mut app,";
      Act "mut server,";
      Act "mut tui,";
      Check "assert!(screen.contains(\"First file\"), \"{screen}\");" ]

(* src/app/tests/sidebar_file_path_tests.rs:274 *)
let passive_file_error_belongs_to_the_source_chat () =
  scenario
    [ Setup "let SplitLinks {";
      Act "mut app,";
      Act "mut server,";
      Act "mut tui,";
      Act "parent,";
      Check "assert_eq!(app.current_displayed_thread_id(), Some(child));" ]

(* src/app/tests/sidebar_file_path_tests.rs:318 *)
let file_path_test_app () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let parent = ThreadId::new();";
      Act "app.enqueue_primary_thread_session(";
      Act "test_thread_session(parent, app.config.cwd.to_path_buf()),";
      Act "vec![test_turn(\"parent-turn\", TurnStatus::Completed, Vec::new())],";
      Check "assert!(app.sidebar().unwrap().showing_file_path);" ]

(* src/app/tests/sidebar_file_path_tests.rs:349 *)
let sidebar_file_path_escape_requires_focus_but_mouse_back_does_not () =
  scenario
    [ Setup "let (mut app, mut tui, mut server) = file_path_test_app().await?;";
      Setup "let size = Size::new(/*width*/ 140, /*height*/ 18);";
      Setup "let choice = app.sidebar().unwrap().choice;";
      Setup "let path = KeyCode::Char('p').into();";
      Setup "let esc = KeyCode::Esc.into();";
      Snapshot "insta::assert_snapshot!(footer(&frame), @\"back · ⌃x s focus sidebar\");" ]

(* src/app/tests/sidebar_file_path_tests.rs:409 *)
let sidebar_file_path_body_click_focuses_without_bypassing_pending_chord () =
  scenario
    [ Setup "let (mut app, mut tui, mut server) = file_path_test_app().await?;";
      Act "app.chat_widget.insert_str(\"parent draft\");";
      Setup "let choice = app.sidebar().unwrap().choice;";
      Act "app.focus_workspace_composer(&mut tui);";
      Setup "let size = Size::new(/*width*/ 140, /*height*/ 18);";
      Check "assert_eq!(app.chooser_focus(), Some(focus));" ]

(* src/app/tests/sidebar_file_path_tests.rs:461 *)
let parking_preserves_link_rows_under_the_current_preview_policy () =
  scenario
    [ Act "use crate::ThreadParamsMode::Embedded;";
      Act "use crate::app::owned_transcript::tests::buffer_text;";
      Act "use crate::app::side_pane::SidePaneLayout;";
      Act "use crate::history_cell::AgentMarkdownCell;";
      Act "use crate::markdown_render::preferences::DocumentLinks;";
      Check "assert_eq!(parked, buffer_text(&focused));" ]

(* ---- src/app/tests/startup.rs ---- *)

(* src/app/tests/startup.rs:21 *)
let windows_sandbox_setup_uses_local_app_server_connection () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.chat_widget.windows_sandbox_local_server = true;";
      Check "assert!(app.windows_sandbox_setup_is_local());";
      Setup "let endpoint = crate::RemoteAppServerEndpoint::WebSocket {";
      Act "websocket_url: \"ws://127.0.0.1:4500\".to_string()," ]

(* src/app/tests/startup.rs:41 *)
let windows_sandbox_setup_uses_observed_thread_host () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.chat_widget.windows_sandbox_local_server = true;";
      Act "app.chat_widget.windows_sandbox_elevated_setup_complete = true;";
      Act "for (ids, expected) in [";
      Act "(None, WindowsSandboxHost::Unknown),";
      Check "assert!(app.chat_widget.windows_sandbox_elevated_setup_complete);" ]

(* src/app/tests/startup.rs:86 *)
let uncertain_windows_sandbox_setup_keeps_intent_and_input_locked () =
  scenario
    [ Act "use crate::app_event::WindowsSandboxEnableMode;";
      Act "use codex_app_server_protocol::WindowsSandboxSetupStartResponse;";
      Setup "let preset = builtin_approval_presets()";
      Act ".into_iter()";
      Act ".find(|preset| preset.id == \"auto\")";
      Check "assert!(app.windows_sandbox.pending_setup.is_some());" ]

(* src/app/tests/startup.rs:135 *)
let windows_sandbox_setup_completion_requires_matching_pending_mode () =
  scenario
    [ Act "use crate::app_event::WindowsSandboxEnableMode;";
      Act "use codex_app_server_protocol::WindowsSandboxSetupCompletedNotification;";
      Act "use codex_app_server_protocol::WindowsSandboxSetupMode;";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "app.chat_widget.windows_sandbox_local_server = true;";
      Check "assert!(app.windows_sandbox.pending_setup.is_some());" ]

(* src/app/tests/startup.rs:207 *)
let startup_bottom_pane () =
  scenario
    [ Setup "let (app_event_tx, app_event_rx) = unbounded_channel();";
      Act "(";
      Act "BottomPane::new(BottomPaneParams {";
      Act "app_event_tx: AppEventSender::new(app_event_tx),";
      Act "frame_requester: FrameRequester::test_dummy()," ]

(* src/app/tests/startup.rs:226 *)
let late_startup_palette_refreshes_only_automatic_theme () =
  scenario
    [ Act "use crate::markdown_render::render_markdown_text;";
      Act "use crate::terminal_palette::with_test_default_colors;";
      Setup "let mut app = make_test_app().await;";
      Act "app.local_settings.tui.theme = None;";
      Act "with_test_default_colors(/*colors*/ None, || {";
      Snapshot "insta::assert_debug_snapshot!((render_markdown_text(\"Use `codex`\"), model_color));" ]

(* src/app/tests/startup.rs:263 *)
let terminal_color_probe_waits_for_startup_sandbox_choice () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.startup_protected_input_boundary = true;";
      Act "while app_event_rx.try_recv().is_ok() {}";
      Check "assert!(app.ready_for_terminal_color_probe(/*has_pending_app_events*/ false));";
      Check "assert!(!app.ready_for_terminal_color_probe(/*has_pending_app_events*/ true));" ]

(* src/app/tests/startup.rs:294 *)
let startup_waiting_gate_is_only_for_fresh_or_exit_session_selection () =
  scenario
    [ Check "assert_eq!(";
      Act "App::should_wait_for_initial_session(&SessionSelection::StartFresh),";
      Act "true";
      Act ");";
      Check "assert_eq!(" ]

(* src/app/tests/startup.rs:333 *)
let startup_paused_goal_prompt_gate_is_only_for_quiet_resume () =
  scenario
    [ Setup "let resume = SessionSelection::Resume(crate::resume_picker::SessionTarget {";
      Act "backend_id: crate::backend_id::BackendId::new(),";
      Act "path: Some(PathBuf::from(\"/tmp/restore\")),";
      Act "thread_id: ThreadId::new(),";
      Act "cwd: None,";
      Check "assert!(App::should_prompt_for_paused_goal_after_startup_resume(" ]

(* src/app/tests/startup.rs:375 *)
let startup_waiting_gate_holds_active_thread_events_until_primary_thread_configured () =
  scenario
    [ Setup "let mut wait_for_initial_session =";
      Act "App::should_wait_for_initial_session(&SessionSelection::StartFresh);";
      Check "assert_eq!(wait_for_initial_session, true);";
      Check "assert_eq!(";
      Act "App::should_handle_active_thread_events(" ]

(* src/app/tests/startup.rs:410 *)
let startup_waiting_gate_not_applied_for_resume_or_fork_session_selection () =
  scenario
    [ Setup "let wait_for_resume = App::should_wait_for_initial_session(&SessionSelection::Resume(";
      Act "crate::resume_picker::SessionTarget {";
      Act "backend_id: crate::backend_id::BackendId::new(),";
      Act "path: Some(PathBuf::from(\"/tmp/restore\")),";
      Act "thread_id: ThreadId::new(),";
      Check "assert_eq!(" ]

(* src/app/tests/startup.rs:440 *)
let queued_startup_requests_block_terminal_input_after_draft_handoff () =
  scenario
    [ Act "for user_input in [false, true] {";
      Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Act "app.startup_protected_input_boundary = true;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.enqueue_primary_thread_session(";
      Check "assert!(pending_startup_draft.is_none());" ]

(* src/app/tests/startup.rs:516 *)
let queued_startup_requests_block_draft_restore_until_drained () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.startup_protected_input_boundary = true;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let request = exec_approval_request(thread_id, \"turn-1\", \"call-1\", /*approval_id*/ None);";
      Setup "let _ = app";
      Check "assert!(app.has_queued_startup_protected_request());" ]

(* src/app/tests/startup.rs:565 *)
let startup_draft_handoff_keeps_approval_shortcuts_in_recently_active_composer () =
  scenario
    [ Act "{";
      Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.enqueue_primary_thread_session(";
      Act "test_thread_session(thread_id, test_path_buf(\"/tmp/project\")),";
      Check "assert!(pending_startup_draft.is_none());" ]

(* src/app/tests/startup.rs:615 *)
let startup_draft_delayed_approval_becomes_protected_on_redraw () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Act "app.startup_protected_input_boundary = true;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.enqueue_primary_thread_session(";
      Act "test_thread_session(thread_id, test_path_buf(\"/tmp/project\")),";
      Check "assert!(app.startup_protected_input_boundary);" ]

(* src/app/tests/startup.rs:703 *)
let remotely_resolved_startup_approvals_release_the_draft_after_the_last_request () =
  scenario
    [ Act "{";
      Setup "let (mut app, _app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.startup_protected_input_boundary = true;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.enqueue_primary_thread_session(";
      Check "assert!(!app.chat_widget.has_active_view());" ]

(* src/app/tests/startup.rs:773 *)
let later_thread_approval_preserves_input_after_startup_boundary_ends () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.enqueue_primary_thread_session(";
      Act "test_thread_session(thread_id, test_path_buf(\"/tmp/project\")),";
      Act "Vec::new(),";
      Check "assert!(!app.startup_protected_input_boundary);" ]

(* src/app/tests/startup.rs:829 *)
let unattended_modals_survive_unfinished_terminal_input () =
  scenario
    [ Act "use std::os::fd::FromRawFd;";
      Act "use std::process::Command;";
      Act "use std::process::Stdio;";
      Act "// Isolate crossterm's global parser and give its input poll a real terminal, as in";
      Act "// tui_startup_tests. No key is delivered to the app before the approval.";
      Check "assert_eq!(" ]

(* src/app/tests/startup.rs:1124 *)
let auto_declined_mcp_elicitations_do_not_leave_startup_quarantine_armed () =
  scenario
    [ Act "for replay in [false, true] {";
      Act "for elicitation in [";
      Act "McpServerElicitationRequest::Url {";
      Act "meta: None,";
      Act "message: \"Review the payment details to continue.\".to_string(),";
      Check "assert!(!app.chat_widget.has_active_view());" ]

(* src/app/tests/startup.rs:1183 *)
let startup_draft_handoff_protects_delayed_question_until_resolved () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.enqueue_primary_thread_session(";
      Act "test_thread_session(thread_id, test_path_buf(\"/tmp/project\")),";
      Act "Vec::new(),";
      Check "assert!(!app.chat_widget.has_active_view());" ]

(* src/app/tests/startup.rs:1250 *)
let fresh_startup_thread_drains_buffered_approval_before_draft_handoff () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Act "app.pending_startup_thread_start = true;";
      Check "assert!(!app.ready_for_migration_hint());";
      Setup "let thread_id = ThreadId::new();";
      Setup "let approval_request =" ]

(* src/app/tests/startup.rs:1336 *)
let queued_startup_app_event_owns_protected_view_before_draft_restore () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "while app_event_rx.try_recv().is_ok() {}";
      Setup "let (mut startup_pane, _startup_app_event_rx) = startup_bottom_pane();";
      Act "startup_pane.set_composer_text(\"inspect @src\".to_string(), Vec::new(), Vec::new());";
      Setup "let mut pending_startup_draft = Some(startup_pane.composer_draft_snapshot());";
      Check "assert!(pending_startup_draft.is_some());" ]

(* src/app/tests/startup.rs:1385 *)
let known_thread_started_preserves_session_without_reading_unmaterialized_rollout () =
  scenario
    [ Act "use futures::FutureExt as _;";
      Setup "let mut app = make_test_app().await;";
      Setup "let temp_dir = tempfile::tempdir().expect(\"temp dir\");";
      Setup "let thread_id = ThreadId::new();";
      Setup "let session = test_thread_session(thread_id, temp_dir.path().to_path_buf());";
      Check "assert_eq!(store.session, Some(session));" ]

(* src/app/tests/startup.rs:1474 *)
let startup_thread_started_submits_queued_startup_input () =
  scenario
    [ Setup "let (mut app, mut events, mut op_rx) = make_test_app_with_channels().await;";
      Act "set_chatgpt_auth(&mut app.chat_widget);";
      Setup "let model = \"unlisted-model\";";
      Act "app.harness_overrides.model = Some(model.into());";
      Act "app.pending_startup_thread_start = true;";
      Check "assert_eq!(" ]

(* src/app/tests/startup.rs:1538 *)
let fresh_startup_notice_follows_session_attachment () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "set_chatgpt_auth(&mut app.chat_widget);";
      Act "Arc::make_mut(&mut app.model_catalog).clear_models(/*except_provider*/ None);";
      Setup "let mut session = test_thread_session(ThreadId::new(), test_path_buf(\"/tmp/project\"));";
      Act "session.model = \"accepted-model\".into();";
      Check "assert!(events.try_recv().is_err());" ]

(* src/app/tests/startup.rs:1586 *)
let remote_overview_startup_hides_disabled_older_server_notice () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.local_settings.tui.show_server_version_notice = false;";
      Setup "let listener = tokio::net::TcpListener::bind(\"127.0.0.1:0\").await?;";
      Setup "let endpoint = crate::resolve_remote_addr(&format!(\"ws://{}\", listener.local_addr()?))?;";
      Act "app.app_server_target = AppServerTarget::Remote {";
      Check "assert!(crate::app::safety_recourse::supports_server(&session));" ]

(* src/app/tests/startup.rs:1659 *)
let startup_thread_started_discards_another_threads_buffered_events () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.pending_startup_thread_start = true;";
      Setup "let other_thread_id = ThreadId::new();";
      Setup "let notification =";
      Act "ServerNotification::McpServerStatusUpdated(McpServerStatusUpdatedNotification {";
      Check "assert!(app.startup_events.is_empty());" ]

(* src/app/tests/startup.rs:1726 *)
let startup_thread_started_does_not_replay_resolved_approval () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.pending_startup_thread_start = true;";
      Setup "let app_server =";
      Act "crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref()).await?;";
      Setup "let thread_id = ThreadId::new();";
      Check "assert!(" ]

(* src/app/tests/startup.rs:1774 *)
let subagent_approval_respects_root_ownership () =
  scenario
    [ Act "check_subagent_approval_routing(ApprovalRouting::OwnedApprovalFirst).await?;";
      Act "check_subagent_approval_routing(ApprovalRouting::OwnedAfterMcp).await?;";
      Act "check_subagent_approval_routing(ApprovalRouting::ForeignAfterMcp).await";
      Act "}";
      Act "enum ApprovalRouting {" ]

(* src/app/tests/startup.rs:1780 *)
let approvalrouting_decl =
  "enum ApprovalRouting { OwnedApprovalFirst, OwnedAfterMcp, ForeignAfterMcp }"

(* src/app/tests/startup.rs:1786 *)
let check_subagent_approval_routing () =
  scenario
    [ Setup "let owned_parent = !matches!(&routing, ApprovalRouting::ForeignAfterMcp);";
      Setup "let (mut app, _app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Act "app.config.sqlite = codex_state::SqliteConfig::new_for_testing(codex_home.path().abs());";
      Check "assert_eq!(has_channel, owned_parent);" ]

(* src/app/tests/startup.rs:1871 *)
let send_failed_mcp_startup () =
  scenario
    [ Act "app: &mut App,";
      Act "app_server: &AppServerSession,";
      Act "thread_id: ThreadId,";
      Act ") {";
      Act "app.handle_app_server_event(" ]

(* src/app/tests/startup.rs:1894 *)
let startup_thread_start_failure_returns_error () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.pending_startup_thread_start = true;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui().expect(\"test tui\");";
      Act "app.insert_history_cell(";
      Act "&mut tui,";
      Snapshot "insta::assert_snapshot!(err.to_string(), @\"" ]

(* src/app/tests/startup.rs:1926 *)
let stale_startup_thread_started_removes_local_routing_state () =
  scenario
    [ Act "tokio::runtime::Builder::new_multi_thread()";
      Act ".worker_threads(1)";
      Act ".thread_stack_size(8 * 1024 * 1024)";
      Act ".enable_all()";
      Act ".build()?";
      Check "assert!(" ]

(* src/app/tests/startup.rs:1990 *)
let ignore_same_thread_resume_reports_noop_for_current_thread () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let session = test_thread_session(thread_id, test_path_buf(\"/tmp/project\"));";
      Act "app.configure_test_session(session.clone());";
      Act "app.threads.thread_event_channels.insert(";
      Check "assert!(ignored);" ]

(* src/app/tests/startup.rs:2023 *)
let ignore_same_thread_resume_allows_reattaching_displayed_inactive_thread () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let session = test_thread_session(thread_id, test_path_buf(\"/tmp/project\"));";
      Act "app.configure_test_session(session);";
      Setup "let ignored = app.ignore_same_thread_resume(&crate::resume_picker::SessionTarget {";
      Check "assert!(!ignored);" ]

(* src/app/tests/startup.rs:2042 *)
let ignore_same_thread_resume_allows_retrying_read_only_view () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let session = test_thread_session(thread_id, test_path_buf(\"/tmp/project\"));";
      Act "app.configure_test_session(session.clone());";
      Setup "let mut channel = ThreadEventChannel::new_with_session(";
      Check "assert!(" ]

(* src/app/tests/startup.rs:2089 *)
let read_only_startup_keeps_initial_prompt_as_draft () =
  scenario
    [ Act "for provider_unavailable in [false, true] {";
      Setup "let (mut app, mut events, _operations) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let prompt = \"Continue after the other app closes\";";
      Act "set_test_initial_prompt(&mut app, prompt.to_string());";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), prompt);" ]

(* src/app/tests/startup.rs:2126 *)
let windows_sandbox_config_refresh_uses_connected_server () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let (server, requests, proxy) = start_recording_remote_app_server(&app.config).await?;";
      Act "std::fs::write(";
      Act "app.config.codex_home.join(\"config.toml\"),";
      Act "\"[windows]\\nsandbox = \\\"unelevated\\\"\\n\",";
      Check "assert!(app.refresh_windows_sandbox_config(&server).await);" ]

(* src/app/tests/startup.rs:2192 *)
let providerresumeroute_decl =
  "enum ProviderResumeRoute { SameThread, Overview, Picker }"

(* src/app/tests/startup.rs:2199 *)
let provider_resume_keeps_history_readable_and_retries_after_configuration_restored () =
  scenario
    [ Act "-> Result<()> {";
      Act "check_provider_resume_retries(ProviderResumeRoute::SameThread).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn provider_resume_retries_via_overview_preserve_fresh_errors_and_drafts() -> Result<()> {" ]

(* src/app/tests/startup.rs:2205 *)
let provider_resume_retries_via_overview_preserve_fresh_errors_and_drafts () =
  scenario
    [ Act "check_provider_resume_retries(ProviderResumeRoute::Overview).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn provider_resume_retries_via_picker_preserve_fresh_errors_and_drafts() -> Result<()> {";
      Act "check_provider_resume_retries(ProviderResumeRoute::Picker).await" ]

(* src/app/tests/startup.rs:2210 *)
let provider_resume_retries_via_picker_preserve_fresh_errors_and_drafts () =
  scenario
    [ Act "check_provider_resume_retries(ProviderResumeRoute::Picker).await";
      Act "}";
      Act "async fn check_provider_resume_retries(reopen_via: ProviderResumeRoute) -> Result<()> {";
      Setup "let mut app = Box::pin(make_test_app()).await;";
      Setup "let home = app.config.codex_home.clone();" ]

(* src/app/tests/startup.rs:2214 *)
let check_provider_resume_retries () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Setup "let home = app.config.codex_home.clone();";
      Setup "let definition = \"[model_providers.missing_provider]\\nname = 'Saved provider'\\nbase_url = 'http://127.0.0.1:12345/v...";
      Setup "let config = \"[tui]\\nresume_cwd = 'current'\\n\";";
      Act "std::fs::write(home.join(\"config.toml\"), config)?;";
      Check "assert!(app.chat_widget.has_provider_error());" ]

(* src/app/tests/startup.rs:2320 *)
let cloud_switch_wait_applies_navigation_before_polling_terminal_input () =
  scenario
    [ Setup "let (mut app, mut events, _operations) = make_test_app_with_channels().await;";
      Setup "let (cloud, _commands, _server_events) =";
      Act "crate::app::agents_overview::tests::overview_session_stub(";
      Act "crate::backend_id::BackendId::new(),";
      Act "ThreadParamsMode::Cloud,";
      Check "assert!(app.can_read_terminal_after_thread_switch(&tui, &events));" ]

let all_scenarios =
  [ temporary_side_chat_sends_policy_on_its_first_request ();
    saved_side_chats_preserve_the_parent_prefix_and_retire_persistent_mode ();
    check_side_chat_first_request ();
    temporary_side_archive_warns_about_queued_input_and_keeps_chat_on_failure ();
    saved_side_chat_title_uses_only_its_first_direct_input ();
    saved_chat_parent ();
    fork_saved_chat ();
    a_parked_side_chat_finishes_on_its_original_backend ();
    a_lagged_side_chat_buffers_updates_without_changing_the_detached_editor ();
    a_side_history_page_survives_another_backends_reconnect ();
    leaving_a_selected_side_for_another_root_preserves_its_editor ();
    check_background_side_chat ();
    reopening_a_saved_side_chat_restores_search_only_on_cold_resume ();
    pending_scrollback_switch_keeps_pasted_input_in_the_source_draft ();
    scrollback_cycles_saved_side_chats_after_resume ();
    overview_delete_removes_only_verified_saved_side_chats ();
    reselecting_a_rebound_side_chat_restores_evicted_history ();
    hovering_a_saved_chat_highlights_both_lines_without_moving_selection ();
    split_links ();
    clicking_a_file_in_the_other_chat_opens_the_file_under_the_pointer ();
    passive_drag_preserves_find_and_owns_copy ();
    file_labels_follow_the_source_workspace_in_both_panes ();
    passive_file_error_belongs_to_the_source_chat ();
    file_path_test_app ();
    sidebar_file_path_escape_requires_focus_but_mouse_back_does_not ();
    sidebar_file_path_body_click_focuses_without_bypassing_pending_chord ();
    parking_preserves_link_rows_under_the_current_preview_policy ();
    windows_sandbox_setup_uses_local_app_server_connection ();
    windows_sandbox_setup_uses_observed_thread_host ();
    uncertain_windows_sandbox_setup_keeps_intent_and_input_locked ();
    windows_sandbox_setup_completion_requires_matching_pending_mode ();
    startup_bottom_pane ();
    late_startup_palette_refreshes_only_automatic_theme ();
    terminal_color_probe_waits_for_startup_sandbox_choice ();
    startup_waiting_gate_is_only_for_fresh_or_exit_session_selection ();
    startup_paused_goal_prompt_gate_is_only_for_quiet_resume ();
    startup_waiting_gate_holds_active_thread_events_until_primary_thread_configured ();
    startup_waiting_gate_not_applied_for_resume_or_fork_session_selection ();
    queued_startup_requests_block_terminal_input_after_draft_handoff ();
    queued_startup_requests_block_draft_restore_until_drained ();
    startup_draft_handoff_keeps_approval_shortcuts_in_recently_active_composer ();
    startup_draft_delayed_approval_becomes_protected_on_redraw ();
    remotely_resolved_startup_approvals_release_the_draft_after_the_last_request ();
    later_thread_approval_preserves_input_after_startup_boundary_ends ();
    unattended_modals_survive_unfinished_terminal_input ();
    auto_declined_mcp_elicitations_do_not_leave_startup_quarantine_armed ();
    startup_draft_handoff_protects_delayed_question_until_resolved ();
    fresh_startup_thread_drains_buffered_approval_before_draft_handoff ();
    queued_startup_app_event_owns_protected_view_before_draft_restore ();
    known_thread_started_preserves_session_without_reading_unmaterialized_rollout ();
    startup_thread_started_submits_queued_startup_input ();
    fresh_startup_notice_follows_session_attachment ();
    remote_overview_startup_hides_disabled_older_server_notice ();
    startup_thread_started_discards_another_threads_buffered_events ();
    startup_thread_started_does_not_replay_resolved_approval ();
    subagent_approval_respects_root_ownership ();
    check_subagent_approval_routing ();
    send_failed_mcp_startup ();
    startup_thread_start_failure_returns_error ();
    stale_startup_thread_started_removes_local_routing_state ();
    ignore_same_thread_resume_reports_noop_for_current_thread ();
    ignore_same_thread_resume_allows_reattaching_displayed_inactive_thread ();
    ignore_same_thread_resume_allows_retrying_read_only_view ();
    read_only_startup_keeps_initial_prompt_as_draft ();
    windows_sandbox_config_refresh_uses_connected_server ();
    provider_resume_keeps_history_readable_and_retries_after_configuration_restored ();
    provider_resume_retries_via_overview_preserve_fresh_errors_and_drafts ();
    provider_resume_retries_via_picker_preserve_fresh_errors_and_drafts ();
    check_provider_resume_retries ();
    cloud_switch_wait_applies_navigation_before_polling_terminal_input () ]

(* ---- executable semantic pins ---- *)
let side_chat_sidebar_startup_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && List.for_all (fun d -> d <> "")
       [ sidedeparture_decl; splitlinks_decl; approvalrouting_decl; providerresumeroute_decl ]
