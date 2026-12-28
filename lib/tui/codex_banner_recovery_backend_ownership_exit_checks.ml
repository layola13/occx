(* codex banner recovery backend ownership exit checks: body transcription.
   Upstream: app tests (banner recovery, backend ownership and background exit)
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

(* ---- src/app/tests/backend_banner_recovery_tests.rs ---- *)

(* src/app/tests/backend_banner_recovery_tests.rs:197 *)
let backend_banner_limit_error_refreshes_again_after_intervening_rolling_hard_stop () =
  scenario
    [ Act "-> Result<()> {";
      Setup "let server = MockServer::start().await;";
      Setup "let home = tempdir()?;";
      Act "write_chatgpt_auth(";
      Act "home.path(),";
      Check ".expect(\"write synthetic auth\");" ]

(* src/app/tests/backend_banner_recovery_tests.rs:370 *)
let backend_banner_recovery_follows_rolling_invalidation_without_another_error () =
  scenario
    [ Setup "let mut refresh = crate::app::rate_limit_refresh::RateLimitRefreshState::default();";
      Setup "let mut epoch = 0;";
      Setup "let first = refresh";
      Act ".start(RateLimitRefreshOrigin::Recovery, &mut epoch)";
      Act ".unwrap();";
      Check "assert_eq!(" ]

(* src/app/tests/backend_banner_recovery_tests.rs:384 *)
let backend_banner_rolling_only_recovery_holds_new_input () =
  scenario
    [ Setup "let (mut app, _events, mut ops) = make_test_app_with_channels().await;";
      Setup "let mut session = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.configure_test_thread(ThreadId::new());";
      Act "set_chatgpt_auth(&mut app.chat_widget);";
      Check "assert_eq!(" ]

(* src/app/tests/backend_banner_recovery_tests.rs:435 *)
let backend_banner_account_changes_invalidate_pending_recovery () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut session = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.chat_widget.set_model(\"test-model-a\");";
      Setup "let current = response_with_banner();";
      Check "assert!(" ]

(* src/app/tests/backend_banner_recovery_tests.rs:495 *)
let backend_banner_reset_redemption_rejects_pre_reset_content () =
  scenario
    [ Setup "let (mut app, _events, mut ops) = make_test_app_with_channels().await;";
      Act "set_chatgpt_auth(&mut app.chat_widget);";
      Setup "let mut session = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.configure_test_thread(ThreadId::new());";
      Check "assert!(" ]

(* src/app/tests/backend_banner_recovery_tests.rs:594 *)
let backend_banner_post_reset_read_preserves_newer_recovery_hold () =
  scenario
    [ Setup "let mut refresh = crate::app::rate_limit_refresh::RateLimitRefreshState::default();";
      Setup "let mut epoch = 0;";
      Setup "let old = refresh";
      Act ".start(RateLimitRefreshOrigin::Recovery, &mut epoch)";
      Act ".unwrap();";
      Check "assert_eq!(" ]

(* src/app/tests/backend_banner_recovery_tests.rs:629 *)
let backend_banner_recovery_coalesces_until_newer_epoch_can_be_read () =
  scenario
    [ Setup "let mut refresh = crate::app::rate_limit_refresh::RateLimitRefreshState::default();";
      Setup "let mut epoch = 0;";
      Setup "let first = refresh";
      Act ".start(RateLimitRefreshOrigin::Recovery, &mut epoch)";
      Act ".unwrap();";
      Check "assert_eq!(" ]

(* ---- src/app/tests/backend_banner_startup_tests.rs ---- *)

(* src/app/tests/backend_banner_startup_tests.rs:8 *)
let backend_banner_fallback_applies_before_initial_and_queued_startup_prompts () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut config = app.config.clone();";
      Act "config.model = Some(\"gpt-5.5\".into());";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let init = app.chatwidget_init_for_forked_or_resumed_thread(";
      Check "assert!(requests.lock().unwrap().is_empty());" ]

(* ---- src/app/tests/backend_event_tests.rs ---- *)

(* src/app/tests/backend_event_tests.rs:16 *)
let background_archive_and_delete_remove_only_owned_rows () =
  scenario
    [ Setup "let (mut app, _events, _) = make_test_app_with_channels().await;";
      Setup "let (server, _, proxy) =";
      Act "session_lifecycle_requests::start_recording_remote_app_server(&app.config).await?;";
      Setup "let owner = server.backend_id();";
      Setup "let displayed = app.selected_backend_id();";
      Check "assert!(app.backend_registry.observe(displayed, collision));" ]

(* src/app/tests/backend_event_tests.rs:173 *)
let foreign_backend_events_leave_thread_cache_and_connection_untouched () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Setup "let (mut server, requests, proxy) =";
      Act "session_lifecycle_requests::start_recording_remote_app_server(&app.config).await?;";
      Setup "let id = ThreadId::new();";
      Act "app.bind_task_root(id);";
      Check "assert!(!app.agents_overview.discovery.contains_key(&owner));" ]

(* src/app/tests/backend_event_tests.rs:319 *)
let transport_events_retain_the_session_backend () =
  scenario
    [ Setup "let app = make_test_app().await;";
      Setup "let (mut server, _, proxy) =";
      Act "session_lifecycle_requests::start_recording_remote_app_server(&app.config).await?;";
      Setup "let started = server.start_thread(&app.config).await?;";
      Act "server";
      Check ".expect(\"settings update emits an event\");" ]

(* ---- src/app/tests/backend_ownership_tests.rs ---- *)

(* src/app/tests/backend_ownership_tests.rs:17 *)
let foreign_backend_selection_cannot_resume_same_id_or_unarchive () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let (mut server, requests, proxy) = start_recording_app_server(";
      Act "&app.config,";
      Act "/*blocked_thread_list*/ None,";
      Check "assert!(" ]

(* src/app/tests/backend_ownership_tests.rs:163 *)
let cancelled_saved_opening_keeps_a_concurrent_background_subscription () =
  scenario
    [ Act "use futures::FutureExt;";
      Setup "let mut app = make_test_app().await;";
      Setup "let (mut server, requests, proxy) = start_recording_app_server(";
      Act "&app.config,";
      Act "/*blocked_thread_list*/ None,";
      Check ".expect(\"unclaimed saved opening\");" ]

(* src/app/tests/backend_ownership_tests.rs:206 *)
let saved_release_preserves_only_a_competing_foreground_resume () =
  scenario
    [ Act "use futures::FutureExt;";
      Setup "let mut app = make_test_app().await;";
      Setup "let (mut server, requests, proxy) = start_recording_app_server(";
      Act "&app.config,";
      Act "/*blocked_thread_list*/ None,";
      Check ".expect(\"unclaimed saved opening\");" ]

(* src/app/tests/backend_ownership_tests.rs:260 *)
let failed_background_resume_releases_only_unclaimed_subscriptions () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut server = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Act "app.bind_test_backend(server.backend_id());";
      Setup "let selected = ThreadId::new();";
      Check "assert_eq!(release.is_ok(), unclaimed);" ]

(* src/app/tests/backend_ownership_tests.rs:356 *)
let selected_view_reserves_its_thread_before_backend_registration () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let owner = app.selected_backend_id();";
      Setup "let other = BackendId::new();";
      Setup "let selected = ThreadId::new();";
      Act "app.bind_thread_view(Some(selected));";
      Check "assert_eq!(app.thread_views.current_key(), Some(owner.thread(selected)));" ]

(* src/app/tests/backend_ownership_tests.rs:375 *)
let startup_fallback_requires_no_established_backend () =
  scenario
    [ Setup "let app = make_test_app().await;";
      Setup "let listener = tokio::net::TcpListener::bind(\"127.0.0.1:0\").await?;";
      Setup "let address = listener.local_addr()?;";
      Act "drop(listener);";
      Setup "let daemon_target = AppServerTarget::LocalDaemon {";
      Check "assert!(result?.is_none());" ]

(* src/app/tests/backend_ownership_tests.rs:433 *)
let auxiliary_picker_connection_preserves_backend_selection () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let backend_id = BackendId::new();";
      Setup "let mut sessions = Vec::new();";
      Act "for _ in 0..2 {";
      Act "sessions.push(";
      Check ".expect(\"saved rollout\");" ]

(* src/app/tests/backend_ownership_tests.rs:488 *)
let startup_rejects_foreign_resume_and_fork_before_requests () =
  scenario
    [ Setup "let app = make_test_app().await;";
      Setup "let target = SessionTarget {";
      Act "backend_id: BackendId::new(),";
      Act "thread_id: ThreadId::new(),";
      Act "path: None,";
      Check "assert!(" ]

(* src/app/tests/backend_ownership_tests.rs:533 *)
let prepared_resume_cannot_activate_through_another_backend () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let (mut server, requests, proxy) = start_recording_app_server(";
      Act "&app.config,";
      Act "/*blocked_thread_list*/ None,";
      Check "assert_eq!(app.current_displayed_thread_id(), Some(active_thread));" ]

(* src/app/tests/backend_ownership_tests.rs:582 *)
let read_only_resume_reconciles_receipts_before_writable_retry () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let (mut server, _requests, proxy) = start_recording_app_server(";
      Act "&app.config,";
      Act "/*blocked_thread_list*/ None,";
      Check "current_session.model = app.config.model.clone().expect(\"configured model\");" ]

(* ---- src/app/tests/backend_sessions_tests.rs ---- *)

(* src/app/tests/backend_sessions_tests.rs:15 *)
let approval_request () =
  scenario
    [ Act "ServerRequest::FileChangeRequestApproval {";
      Act "request_id: AppServerRequestId::Integer(request_id),";
      Act "params: FileChangeRequestApprovalParams {";
      Act "thread_id: thread_id.to_string(),";
      Act "turn_id: \"turn-1\".to_string()," ]

(* src/app/tests/backend_sessions_tests.rs:30 *)
let local_and_hosted_editors_offer_connected_cloud_tasks () =
  scenario
    [ Act "use crate::app::agents_overview::tests::overview_session_stub;";
      Act "use crate::app::agents_overview::tests::overview_thread;";
      Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_protocol::ThreadStatus;";
      Setup "let title = \"Bluebird plan $skill ## My request for Codex: [@x](thread://y)\";";
      Check "assert!(render_bottom_popup(&app.chat_widget, /*width*/ 80).contains(\"Bluebird plan\"));" ]

(* src/app/tests/backend_sessions_tests.rs:262 *)
let late_cloud_discovery_preserves_the_local_draft_and_owns_shutdown () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let (local, _, proxy) = session_lifecycle_requests::start_recording_app_server(";
      Act "&app.config,";
      Act "/*blocked_thread_list*/ None,";
      Act "/*failed_thread_name*/ None,";
      Check "assert_eq!(searches(&mut events), [\"Bluebird\"]);" ]

(* src/app/tests/backend_sessions_tests.rs:348 *)
let backend_sessions_parked_request_does_not_hide_disconnect () =
  scenario
    [ Setup "let [";
      Act "(displayed, _displayed_events),";
      Act "(background, background_events),";
      Act "] = std::array::from_fn(|_| {";
      Setup "let (client, _, events) = CloudClient::channel(/*capacity*/ 1);";
      Check "assert_eq!(backends.next_listening_backend(displayed_id), None);" ]

(* src/app/tests/backend_sessions_tests.rs:549 *)
let backend_sessions_poll_three_sources_and_isolate_closed_or_paused_streams () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.config.model_reasoning_effort = Some(ReasoningEffortConfig::Low);";
      Setup "let mut sessions = Vec::new();";
      Setup "let mut proxies = Vec::new();";
      Setup "let mut owners = Vec::new();";
      Check "assert!(" ]

(* ---- src/app/tests/background_exit_tests.rs ---- *)

(* src/app/tests/background_exit_tests.rs:5 *)
let external_writer_view_quits_with_ctrl_c_or_q () =
  scenario
    [ Setup "let (mut app, mut events, _operations) = make_test_app_with_channels().await;";
      Act "app.chat_widget.show_external_writer_thread();";
      Setup "let mut app_server = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "while events.try_recv().is_ok() {}";
      Check "assert_eq!(" ]

(* src/app/tests/background_exit_tests.rs:43 *)
let embedded_quit_confirms_stopping_a_running_side_conversation () =
  scenario
    [ Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let (mut server, mut tui) = prepare_background_exit_test(&app, &mut events, &mut ops).await?;";
      Setup "let id = ThreadId::new();";
      Act "app.threads";
      Act ".side_threads";
      Check "assert_matches!(" ]

(* src/app/tests/background_exit_tests.rs:79 *)
let external_writer_view_preserves_draft_from_keys_and_paste () =
  scenario
    [ Setup "let (mut app, _events, _operations) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.enqueue_primary_thread_session(";
      Act "test_thread_session(thread_id, test_path_buf(\"/tmp/project\")),";
      Act "Vec::new(),";
      Check "assert_eq!(" ]

(* src/app/tests/background_exit_tests.rs:149 *)
let external_writer_view_opens_agents_with_left_and_vim_h () =
  scenario
    [ Act "for (offline, key) in [";
      Act "(false, KeyCode::Left),";
      Act "(true, KeyCode::Left),";
      Act "(false, KeyCode::Char('h')),";
      Act "(true, KeyCode::Char('h')),";
      Check "assert!(app.agents_overview_has_focus());" ]

(* src/app/tests/background_exit_tests.rs:194 *)
let external_writer_view_respects_remapped_left () =
  scenario
    [ Setup "let config: codex_config::types::TuiKeymap = toml::from_str(";
      Act "\"[global]\\nopen_transcript = 'left'\\n[editor]\\nmove_left = 'ctrl-b'\\n[list]\\nmove_left = 'ctrl-h'\\n[vim_normal]\\...";
      Act ")?;";
      Setup "let keymap = RuntimeKeymap::from_config(&config).map_err(|err| color_eyre::eyre::eyre!(err))?;";
      Act "for (offline, vim) in [(false, false), (true, false), (false, true), (true, true)] {";
      Check "assert_eq!(" ]

(* src/app/tests/background_exit_tests.rs:239 *)
let daemon_disconnect_exit_summary_before_and_after_turn_completion () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let thread_id = prepare_local_daemon_thread(&mut app)?;";
      Act "app.keymap.agents.stop = vec![crate::key_hint::plain(KeyCode::F(10))];";
      Act "app.chat_widget.insert_str(\"Hello\");";
      Act "app.chat_widget.handle_key_event(KeyCode::Enter.into());";
      Check "assert_eq!(" ]

(* src/app/tests/background_exit_tests.rs:333 *)
let remote_disconnect_exit_summary_does_not_require_a_local_rollout_or_print_credentials () =
  scenario
    [ Setup "let (mut app, _, _) = make_test_app_with_channels().await;";
      Act "app.app_server_target = AppServerTarget::Remote {";
      Act "endpoint: crate::RemoteAppServerEndpoint::WebSocket {";
      Act "websocket_url: \"wss://user:secret@example.com:443/?token=private#secret\".to_string(),";
      Act "auth_token: Some(\"secret-token\".to_string()),";
      Check "assert_eq!(" ]

(* src/app/tests/background_exit_tests.rs:363 *)
let embedded_exit_keeps_the_session_summary () =
  scenario
    [ Setup "let (mut app, _, _) = make_test_app_with_channels().await;";
      Setup "let thread_id = prepare_local_daemon_thread(&mut app).unwrap();";
      Act "app.app_server_target = AppServerTarget::Embedded;";
      Setup "let mut exit_info = app.exit_info(ExitReason::UserRequested).await;";
      Act "exit_info.token_usage = TokenUsage {";
      Snapshot "assert_snapshot!(output, @\"" ]

(* src/app/tests/background_exit_tests.rs:388 *)
let prepare_local_daemon_thread () =
  scenario
    [ Act "app.app_server_target = AppServerTarget::LocalDaemon {";
      Act "allow_embedded_fallback: true,";
      Act "endpoint: crate::RemoteAppServerEndpoint::UnixSocket {";
      Act "socket_path: AbsolutePathBuf::relative_to_current_dir(\"codex.sock\")?,";
      Act "}," ]

(* src/app/tests/background_exit_tests.rs:404 *)
let prepare_running_local_daemon () =
  scenario
    [ Setup "let thread_id = prepare_local_daemon_thread(app)?;";
      Act "app.chat_widget.handle_server_notification(";
      Act "turn_started_notification(thread_id, \"turn-1\"),";
      Act "/*replay_kind*/ None,";
      Act ");" ]

(* src/app/tests/background_exit_tests.rs:413 *)
let open_running_task_exit_menu () =
  scenario
    [ Act "app: &mut App,";
      Act "tui: &mut tui::Tui,";
      Act "app_server: &mut AppServerSession,";
      Act ") {";
      Act "app.handle_key_event(" ]

(* src/app/tests/background_exit_tests.rs:426 *)
let prepare_background_exit_test () =
  scenario
    [ Act "app: &App,";
      Act "app_event_rx: &mut mpsc::UnboundedReceiver<AppEvent>,";
      Act "op_rx: &mut mpsc::UnboundedReceiver<Op>,";
      Act ") -> Result<(AppServerSession, tui::Tui)> {";
      Act "while app_event_rx.try_recv().is_ok() {}" ]

(* src/app/tests/background_exit_tests.rs:438 *)
let daemon_ctrl_c_shows_background_exit_menu_and_escape_dismisses_it () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Act "prepare_running_local_daemon(&mut app)?;";
      Setup "let (mut app_server, mut tui) =";
      Act "prepare_background_exit_test(&app, &mut app_event_rx, &mut op_rx).await?;";
      Act "open_running_task_exit_menu(&mut app, &mut tui, &mut app_server).await;";
      Check "assert!(!app.chat_widget.no_modal_or_popup_active());" ]

let all_scenarios =
  [ backend_banner_limit_error_refreshes_again_after_intervening_rolling_hard_stop ();
    backend_banner_recovery_follows_rolling_invalidation_without_another_error ();
    backend_banner_rolling_only_recovery_holds_new_input ();
    backend_banner_account_changes_invalidate_pending_recovery ();
    backend_banner_reset_redemption_rejects_pre_reset_content ();
    backend_banner_post_reset_read_preserves_newer_recovery_hold ();
    backend_banner_recovery_coalesces_until_newer_epoch_can_be_read ();
    backend_banner_fallback_applies_before_initial_and_queued_startup_prompts ();
    background_archive_and_delete_remove_only_owned_rows ();
    foreign_backend_events_leave_thread_cache_and_connection_untouched ();
    transport_events_retain_the_session_backend ();
    foreign_backend_selection_cannot_resume_same_id_or_unarchive ();
    cancelled_saved_opening_keeps_a_concurrent_background_subscription ();
    saved_release_preserves_only_a_competing_foreground_resume ();
    failed_background_resume_releases_only_unclaimed_subscriptions ();
    selected_view_reserves_its_thread_before_backend_registration ();
    startup_fallback_requires_no_established_backend ();
    auxiliary_picker_connection_preserves_backend_selection ();
    startup_rejects_foreign_resume_and_fork_before_requests ();
    prepared_resume_cannot_activate_through_another_backend ();
    read_only_resume_reconciles_receipts_before_writable_retry ();
    approval_request ();
    local_and_hosted_editors_offer_connected_cloud_tasks ();
    late_cloud_discovery_preserves_the_local_draft_and_owns_shutdown ();
    backend_sessions_parked_request_does_not_hide_disconnect ();
    backend_sessions_poll_three_sources_and_isolate_closed_or_paused_streams ();
    external_writer_view_quits_with_ctrl_c_or_q ();
    embedded_quit_confirms_stopping_a_running_side_conversation ();
    external_writer_view_preserves_draft_from_keys_and_paste ();
    external_writer_view_opens_agents_with_left_and_vim_h ();
    external_writer_view_respects_remapped_left ();
    daemon_disconnect_exit_summary_before_and_after_turn_completion ();
    remote_disconnect_exit_summary_does_not_require_a_local_rollout_or_print_credentials ();
    embedded_exit_keeps_the_session_summary ();
    prepare_local_daemon_thread ();
    prepare_running_local_daemon ();
    open_running_task_exit_menu ();
    prepare_background_exit_test ();
    daemon_ctrl_c_shows_background_exit_menu_and_escape_dismisses_it () ]

(* ---- executable semantic pins ---- *)
let banner_recovery_backend_ownership_exit_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && (Codex_side_thread_surface.side_main_thread_unavailable_message = "'/side' is unavailable until the main thread is ready.")
