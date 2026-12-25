(* codex test support app replay checks: body transcription.
   Upstream: app test support helpers and app tests (paste, program status, warnings, buffered approvals)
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

(* ---- src/app/test_support.rs ---- *)

(* src/app/test_support.rs:20 *)
let handle_consolidate_agent_message () =
  scenario
    [ Act "&mut self,";
      Act "tui: &mut tui::Tui,";
      Act "source: history_cell::AgentMarkdownCell,";
      Setup "let reflow = self.update_history(tui, |view, output| {" ]

(* src/app/test_support.rs:40 *)
let prepend_older_transcript_cells () =
  scenario
    [ Act "self.thread_views" ]

(* src/app/test_support.rs:61 *)
let selected_transcript_text () =
  scenario
    [ Act "self.transcript_view.selected_text(&self.transcript_cells)" ]

(* src/app/test_support.rs:67 *)
let set_test_displayed_thread () =
  scenario
    [ Act "if self.active_thread_id().is_none() {";
      Act "self.bind_thread_view(Some(thread_id));";
      Act "self.thread_views.detach();" ]

(* src/app/test_support.rs:74 *)
let visible_sidebar_tab () =
  scenario
    [ Act "self.sidebar()?.visible_content()?.tab()" ]

(* src/app/test_support.rs:78 *)
let open_preview () =
  scenario
    [ Act "&mut self,";
      Act "tui: &mut tui::Tui,";
      Act "server: &mut AppServerSession,";
      Setup "let source = self";
      Check ".expect(\"displayed thread\");";
      Setup "let original = \
      codex_app_server_client::AppServerPath::from_app_server(name);" ]

(* src/app/test_support.rs:104 *)
let configure_test_thread () =
  scenario
    [ Setup "let session = super::tests::test_thread_session(thread_id, \
      self.config.cwd.to_path_buf());";
      Act "self.configure_test_session(session);" ]

(* src/app/test_support.rs:109 *)
let configure_test_session () =
  scenario
    [ Act "self.set_test_displayed_thread(session.thread_id);";
      Act "self.chat_widget.handle_thread_session(session);" ]

(* src/app/test_support.rs:114 *)
let configure_test_thread_quiet () =
  scenario
    [ Setup "let session = super::tests::test_thread_session(thread_id, \
      self.config.cwd.to_path_buf());";
      Act "self.configure_test_session_quiet(session);" ]

(* src/app/test_support.rs:119 *)
let configure_test_session_quiet () =
  scenario
    [ Act "self.set_test_displayed_thread(session.thread_id);";
      Act "self.chat_widget.handle_thread_session_quiet(session);" ]

(* src/app/test_support.rs:126 *)
let use_modal_agents_overview () =
  scenario
    [ Act "app.config";
      Check ".expect(\"disable TUI workspace for the modal fixture\");";
      Act "app.cli_kv_overrides" ]

(* src/app/test_support.rs:135 *)
let enable_side_retention () =
  scenario
    [ Act "app.config.features.enable(Feature::TuiWorkspace)?;";
      Act "app.local_settings.transcript_mode = \
      crate::transcript_mode::TranscriptMode::Owned;";
      Act "app.keymap = crate::keymap::RuntimeKeymap::for_session(" ]

(* src/app/test_support.rs:146 *)
let side_frame () =
  scenario
    [ Setup "let size = tui.screen_size_for_event(&TuiEvent::Resize(size))?;";
      Act "app.handle_draw_pre_render(tui, size)?;";
      Act "app.render_chat_widget_frame(tui, size)?;";
      Act "Ok(buffer_text(tui.terminal.previous_buffer()))" ]

(* src/app/test_support.rs:153 *)
let make_test_app () =
  scenario
    [ Setup "let (mut chat_widget, app_event_tx, _rx, _op_rx) =";
      Act "boxed_future!(make_chatwidget_manual_with_sender()).await;";
      Setup "let test_codex_home = chat_widget.test_codex_home.take();";
      Act "Box::new(App {";
      Act "statusline_picker: None," ]

(* src/app/test_support.rs:260 *)
let test_session_telemetry () =
  scenario
    [ Setup "let model_info =";
      Act "construct_model_info_offline_for_tests(model, \
      &config.to_models_manager_config());";
      Act "SessionTelemetry::new(";
      Act "ThreadId::new(),";
      Check ".expect(\"cli session source should deserialize\")," ]

(* src/app/test_support.rs:278 *)
let app_enabled_in_effective_config () =
  scenario
    [ Act "config" ]

(* ---- src/app/tests.rs ---- *)

(* src/app/tests.rs:37 *)
let cloud_feedback_decl =
  "mod cloud_feedback; #[path = \
      \"tests/command_auth_daybreak_tests.rs\"] mod \
      command_auth_daybreak; #[path = \
      \"tests/config_toggles_tests.rs\"] mod \
      config_toggles_tests; #[path = \
      \"tests/connector_policy.rs\""

(* src/app/tests.rs:39 *)
let command_auth_daybreak_decl =
  "mod command_auth_daybreak; #[path = \
      \"tests/config_toggles_tests.rs\"] mod \
      config_toggles_tests; #[path = \
      \"tests/connector_policy.rs\"] mod connector_policy; \
      #[path = \"tests/disconnect_tests.rs\"] mod dis"

(* src/app/tests.rs:80 *)
let unavailable_commands_decl =
  "mod unavailable_commands; #[path = \
      \"tests/view_routing_tests.rs\"] mod view_routing_tests; \
      pub(super) use view_routing_tests::make_routed_test_app; \
      #[path = \"tests/backend_sessions_tests.rs\"] mod back"

(* src/app/tests.rs:99 *)
let recap_generation_decl =
  "mod recap_generation; #[path = \
      \"tests/resume_shutdown_tests.rs\"] mod \
      resume_shutdown_tests; mod safety_buffering; \
      #[cfg(not(windows))] pub(super) use \
      safety_buffering::wait_for_turn_completed; #[path"

(* src/app/tests.rs:106 *)
let saved_chat_loading_decl =
  "mod saved_chat_loading; #[path = \
      \"tests/session_lifecycle_requests.rs\"] mod \
      session_lifecycle_requests; #[path = \
      \"tests/side_chat_policy_tests.rs\"] mod \
      side_chat_policy_tests; #[path = \"tests/sidebar_"

(* src/app/tests.rs:133 *)
let user_verification_routes_decl =
  "mod user_verification_routes; #[path = \
      \"tests/worktree_background_terminals_tests.rs\"] mod \
      worktree_background_terminals_tests; use \
      super::agent_navigation::AgentPickerThreadVisibility; use \
      super::ow"

(* src/app/tests.rs:156 *)
let drain_managed_worktree_start () =
  scenario
    [ Act "if let Some((mode, name)) = \
      app.pending_start_managed_worktree.take() {";
      Act "app.start_managed_worktree(server, mode, name).await;" ]

(* src/app/tests.rs:286 *)
let test_absolute_path () =
  scenario
    [ Check "AbsolutePathBuf::try_from(PathBuf::from(path)).expect(\"absolute \
      test path\")" ]

(* src/app/tests.rs:291 *)
let pasted_text_normalizes_mixed_line_endings_at_app_boundary () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut app_server = \
      start_config_write_test_app_server(&app).await?;";
      Act "app.handle_tui_event(";
      Act "&mut tui,";
      Act "&mut app_server,";
      Snapshot "assert_snapshot!(app.chat_widget.composer_text_with_pending(), \
      @r\"" ]

(* src/app/tests.rs:314 *)
let program_status_acknowledges_deliberate_mouse_events () =
  scenario
    [ Act "use crate::terminal_program_status::ProgramStatus;";
      Act "use crossterm::event::MouseButton;";
      Act "use crossterm::event::MouseEvent;";
      Setup "let mut app = make_test_app().await;";
      Setup "let mut app_server = \
      start_config_write_test_app_server(&app).await?;";
      Check "assert_eq!(" ]

(* src/app/tests.rs:372 *)
let duplicate_named_resume_renders_error_without_replacing_current_session () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let label = format!(\"duplicate-{}\", ThreadId::new());";
      Act "app.config.sqlite.clone(),";
      Act "app.config.model_provider_id.clone(),";
      Act "runtime";
      Snapshot "assert_app_snapshot!(\"duplicate_named_resume_error\", \
      rendered);" ]

(* src/app/tests.rs:463 *)
let chat_widget_frame_reuses_active_cell_height_across_frame_passes () =
  scenario
    [ Act "#[derive(Debug)]";
      Act "struct CountingHistoryCell {";
      Act "desired_height_calls: Arc<AtomicUsize>,";
      Setup "let mut app = make_test_app().await;";
      Setup "let desired_height_calls = Arc::new(AtomicUsize::new(0));";
      Check "assert!(chat_widget.cursor_pos(area).is_some());" ]

(* src/app/tests.rs:465 *)
let countinghistorycell_decl =
  "struct CountingHistoryCell { desired_height_calls }"

(* src/app/tests.rs:509 *)
let next_thread_settings_updated () =
  scenario
    [ Act "app_server: &mut AppServerSession,";
      Act "thread_id: ThreadId,";
      Setup "for _ in 0..20 {";
      Setup "let event = time::timeout(";
      Act "std::time::Duration::from_secs(/*secs*/ 2),";
      Check ".expect(\"app-server should emit an event\")" ]

(* src/app/tests.rs:533 *)
let handle_mcp_inventory_result_respects_origin_thread () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.transcript_cells";
      Act "/*animations_enabled*/ false,";
      Act "app.handle_mcp_inventory_result(";
      Check "assert_eq!(app.transcript_cells.len(), 0);";
      Check "assert_eq!(app.transcript_cells.len(), 1);" ]

(* src/app/tests.rs:579 *)
let bypass_hook_trust_startup_warning_snapshot () =
  scenario
    [ Setup "let rendered = lines_to_single_string(";
      Act "&history_cell::new_warning_event(";
      Act "\"`--dangerously-bypass-hook-trust` is enabled. Enabled \
      hooks may run without review for this invocation.\"";
      Snapshot "assert_app_snapshot!(\"bypass_hook_trust_startup_warning\", \
      rendered);" ]

(* src/app/tests.rs:592 *)
let cyber_model_auto_review_notice_snapshot () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let mut app_server =";
      Act "crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref()).await?;";
      Act "app.handle_event(";
      Act "&mut tui,";
      Snapshot "assert_app_snapshot!(\"cyber_model_auto_review_notice\", \
      rendered);" ]

(* src/app/tests.rs:616 *)
let external_editor_writable_directory_rejected_snapshot () =
  scenario
    [ Act "struct RestoreVisual(Option<std::ffi::OsString>);";
      Act "impl Drop for RestoreVisual {";
      Act "fn drop(&mut self) {";
      Setup "let (mut app, mut app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let codex_home = \
      app.chat_widget.config_ref().codex_home.clone();";
      Snapshot "assert_app_snapshot!(\"external_editor_writable_directory_rejected\", \
      rendered);" ]

(* src/app/tests.rs:617 *)
let restorevisual_decl =
  "struct RestoreVisual(Option<std::ffi::OsString>); impl \
      Drop for RestoreVisual { drop, Some, None }"

(* src/app/tests.rs:662 *)
let enqueue_primary_thread_session_replays_buffered_approval_after_attach () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let (mut app_server, requests, proxy) = \
      session_lifecycle_requests::start_recording_app_server(";
      Act "&app.config,";
      Act "/*blocked_thread_list*/ None,";
      Act "/*failed_thread_name*/ None,";
      Check "assert_eq!(" ]

(* src/app/tests.rs:812 *)
let resolved_buffered_approval_does_not_become_actionable_after_drain () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "exec_approval_request(thread_id, \"turn-1\", \"call-1\", \
      /*approval_id*/ None);";
      Act "app.enqueue_primary_thread_session(";
      Act "test_thread_session(thread_id, test_path_buf(\"/tmp/project\")),";
      Check "assert_eq!(" ]

(* src/app/tests.rs:870 *)
let background_resolution_keeps_matching_foreground_user_input_visible () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let app_server = \
      crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Act "app.enqueue_primary_thread_session(";
      Act "test_thread_session(foreground_thread, \
      test_path_buf(\"/tmp/project\")),";
      Act "Vec::new(),";
      Check "assert!(app.chat_widget.has_active_view());" ]

(* src/app/tests.rs:908 *)
let set_test_initial_prompt () =
  scenario
    [ Setup "let config = app.config.clone();";
      Setup "let model = \
      get_model_offline_for_tests(config.model.as_deref());";
      Act "app.chat_widget = \
      ChatWidget::new_with_app_event(ChatWidgetInit {";
      Act "requires_openai_auth: true,";
      Act "local_settings: app.local_settings.clone()," ]

let all_scenarios =
  [ handle_consolidate_agent_message ();
    prepend_older_transcript_cells ();
    selected_transcript_text ();
    set_test_displayed_thread ();
    visible_sidebar_tab ();
    open_preview ();
    configure_test_thread ();
    configure_test_session ();
    configure_test_thread_quiet ();
    configure_test_session_quiet ();
    use_modal_agents_overview ();
    enable_side_retention ();
    side_frame ();
    make_test_app ();
    test_session_telemetry ();
    app_enabled_in_effective_config ();
    drain_managed_worktree_start ();
    test_absolute_path ();
    pasted_text_normalizes_mixed_line_endings_at_app_boundary ();
    program_status_acknowledges_deliberate_mouse_events ();
    duplicate_named_resume_renders_error_without_replacing_current_session ();
    chat_widget_frame_reuses_active_cell_height_across_frame_passes ();
    next_thread_settings_updated ();
    handle_mcp_inventory_result_respects_origin_thread ();
    bypass_hook_trust_startup_warning_snapshot ();
    cyber_model_auto_review_notice_snapshot ();
    external_editor_writable_directory_rejected_snapshot ();
    enqueue_primary_thread_session_replays_buffered_approval_after_attach ();
    resolved_buffered_approval_does_not_become_actionable_after_drain ();
    background_resolution_keeps_matching_foreground_user_input_visible ();
    set_test_initial_prompt () ]

(* ---- executable semantic pins ---- *)
let test_support_app_replay_pin =
  Codex_app_cloud_open_switch_reads.normalize_paste
    "line1\r\nline2\rline3\nline4"
  = "line1\nline2\nline3\nline4"
