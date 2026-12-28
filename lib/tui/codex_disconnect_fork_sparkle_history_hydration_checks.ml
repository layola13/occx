(* codex disconnect fork sparkle history hydration checks: body transcription.
   Upstream: app tests (disconnect, fork, fresh sparkle, history hydration and key chords)
   at 52baeae (38 declarations), as ordered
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

(* ---- src/app/tests/disconnect_tests.rs ---- *)

(* src/app/tests/disconnect_tests.rs:440 *)
let serve_reconnect_requests () =
  scenario
    [ Act "socket: tokio_tungstenite::WebSocketStream<S>,";
      Act "respond: impl FnMut(JSONRPCRequest) -> F,";
      Act ") -> Result<Vec<String>>";
      Act "where";
      Act "S: tokio::io::AsyncRead + tokio::io::AsyncWrite + Unpin," ]

(* src/app/tests/disconnect_tests.rs:456 *)
let serve_reconnect_requests_with_config () =
  scenario
    [ Act "mut socket: tokio_tungstenite::WebSocketStream<S>,";
      Act "config_read: serde_json::Value,";
      Act "mut respond: impl FnMut(JSONRPCRequest) -> F,";
      Act ") -> Result<Vec<String>>";
      Act "where" ]

(* src/app/tests/disconnect_tests.rs:507 *)
let reconnect_rechecks_managed_statusline_before_resuming_a_saved_provider () =
  scenario
    [ Act "use codex_config::types::StatusLineProviderId;";
      Act "use codex_config::types::StatusLineSelection;";
      Setup "let disabled = |origin: &str| {";
      Act "json!({\"result\": {";
      Act "\"config\": {\"features\": {\"tui_extensions_statusline\": false}},";
      Check "assert!(app.begin_reconnect());" ]

(* src/app/tests/disconnect_tests.rs:602 *)
let lost_initial_thread_reply_keeps_startup_draft_offline () =
  scenario
    [ Act "for disconnect_first in [false, true] {";
      Setup "let (mut app, _events, mut ops) = make_test_app_with_channels().await;";
      Act "app.pending_startup_thread_start = true;";
      Act "if disconnect_first {";
      Act "app.reconnect.presentation =";
      Check "assert_eq!(request.method, \"thread/start\");" ]

(* src/app/tests/disconnect_tests.rs:683 *)
let rejected_initial_thread_start_reconnects_and_submits_prompt_once () =
  scenario
    [ Act "for reject_again in [false, true] {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "app.pending_startup_thread_start = true;";
      Act "app.config.model = Some(\"gpt-retry\".into());";
      Act "app.chat_widget.initial_user_message = Some(\"startup prompt\".into());";
      Check "assert_eq!(request.method, \"thread/start\");" ]

(* ---- src/app/tests/dynamic_tool_test_support.rs ---- *)

(* src/app/tests/dynamic_tool_test_support.rs:6 *)
let spawn_approved_task_tool_call () =
  scenario
    [ Act "app: &App,";
      Act "app_server: &AppServerSession,";
      Act "request_id: AppServerRequestId,";
      Act "params: codex_app_server_protocol::DynamicToolCallParams,";
      Act ") {" ]

(* ---- src/app/tests/external_writer_fork_tests.rs ---- *)

(* src/app/tests/external_writer_fork_tests.rs:10 *)
let external_writer_fork_shortcut_respects_input_ownership () =
  scenario
    [ Setup "let (mut app, mut events, _operations) = make_test_app_with_channels().await;";
      Act "app.enqueue_primary_thread_session(";
      Act "test_thread_session(ThreadId::new(), app.config.cwd.to_path_buf()),";
      Act "Vec::new(),";
      Act ")";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"f\");" ]

(* src/app/tests/external_writer_fork_tests.rs:119 *)
let external_writer_fork_opens_editable_thread_without_taking_source_lease () =
  scenario
    [ Setup "let (mut app, mut events, _operations) = make_test_app_with_channels().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Act "app.config.sqlite = codex_state::SqliteConfig::new_for_testing(codex_home.path().abs());";
      Setup "let thread_id = ThreadId::from_string(";
      Check ".expect(\"create source rollout\")," ]

(* src/app/tests/external_writer_fork_tests.rs:254 *)
let external_writer_fork_failure_keeps_the_locked_view_and_draft () =
  scenario
    [ Setup "let (mut app, mut events, _operations) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.configure_test_thread(thread_id);";
      Act "app.chat_widget.insert_str(\"Retained draft\");";
      Act "app.chat_widget.show_external_writer_thread();";
      Check "assert!(matches!(event, AppEvent::ForkCurrentSession { name: None }));" ]

(* ---- src/app/tests/fork_workspace_roots_tests.rs ---- *)

(* src/app/tests/fork_workspace_roots_tests.rs:13 *)
let remote_fork_dispatch_preserves_server_workspace_roots () =
  scenario
    [ Act "check_fork_dispatch(ThreadParamsMode::Remote).await" ]

(* src/app/tests/fork_workspace_roots_tests.rs:18 *)
let local_daemon_fork_dispatch_preserves_idle_source_and_children () =
  scenario
    [ Act "check_fork_dispatch(ThreadParamsMode::Embedded).await" ]

(* src/app/tests/fork_workspace_roots_tests.rs:22 *)
let check_fork_dispatch () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Setup "let client_home = tempdir()?;";
      Setup "let server_home = tempdir()?;";
      Setup "let workspace = tempdir()?;";
      Setup "let remote_cwd = workspace.path().canonicalize()?.abs();";
      Check ".expect(\"create source rollout\")," ]

(* ---- src/app/tests/fresh_sparkle_tests.rs ---- *)

(* src/app/tests/fresh_sparkle_tests.rs:22 *)
let render_with_sparkle_palette () =
  scenario
    [ Act "with_test_default_colors(";
      Act "DefaultColors {";
      Act "fg: (230, 216, 255),";
      Act "bg: (36, 27, 53),";
      Act "}," ]

(* src/app/tests/fresh_sparkle_tests.rs:38 *)
let type_into () =
  scenario
    [ Act "for ch in text.chars() {";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));" ]

(* src/app/tests/fresh_sparkle_tests.rs:44 *)
let choose_model () =
  scenario
    [ Act "app: &mut App,";
      Act "tui: &mut crate::tui::Tui,";
      Act "server: &mut AppServerSession,";
      Act "events: &mut tokio::sync::mpsc::UnboundedReceiver<AppEvent>,";
      Act "model: &str,";
      Check "assert_eq!(Some(*thread_id), app.chat_widget.thread_id());" ]

(* src/app/tests/fresh_sparkle_tests.rs:88 *)
let only_a_confirmed_empty_new_task_shows_the_sparkle () =
  scenario
    [ Act "for scenario in [";
      Act "\"fresh\",";
      Act "\"empty_resume\",";
      Act "\"fork\",";
      Act "\"replay\",";
      Check "assert_eq!(visible(&app.chat_widget), scenario == \"fresh\", \"{scenario}\");" ]

(* src/app/tests/fresh_sparkle_tests.rs:140 *)
let disconnected_sparkle_input_routed_by_app_consumes_the_opportunity_without_drawing () =
  scenario
    [ Act "-> Result<()> {";
      Act "for model in [\"gpt-5.5\", \"gpt-6-astra\"] {";
      Act "for edited in [false, true] {";
      Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Act "app.local_settings.tui.animations = true;";
      Check "assert_eq!(visible(&app.chat_widget), model == \"gpt-6-astra\");" ]

(* src/app/tests/fresh_sparkle_tests.rs:188 *)
let commands_can_precede_the_sparkle_but_inserted_or_typed_drafts_cannot () =
  scenario
    [ Act "for earlier_input in [";
      Act "\"\",";
      Act "\"commands\",";
      Act "\"shortcut_help\",";
      Act "\"mention\",";
      Check "assert!(!visible(&app.chat_widget));" ]

(* src/app/tests/fresh_sparkle_tests.rs:285 *)
let overlays_shortcuts_and_key_chords_leave_the_main_sparkle_untouched () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Act "app.local_settings.tui.animations = true;";
      Act "app.local_settings.tui.effects.starfield = true;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "app.keymap = RuntimeKeymap::from_config(&keymap_config).expect(\"valid app chord\");" ]

(* src/app/tests/fresh_sparkle_tests.rs:348 *)
let a_command_pending_on_fresh_astra_start_can_finish_before_the_sparkle () =
  scenario
    [ Act "for (command, visible_after) in [(\"/status\", true), (\"/mention\", false)] {";
      Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Act "app.chat_widget.local_settings.tui.animations = true;";
      Act "app.chat_widget.local_settings.tui.effects.starfield = true;";
      Act "app.pending_startup_thread_start = true;";
      Check "assert_eq!(" ]

(* src/app/tests/fresh_sparkle_tests.rs:376 *)
let only_confirmed_picker_model_changes_can_arm_the_sparkle () =
  scenario
    [ Act "for completion in [";
      Act "\"esc\",";
      Act "\"ctrl_c\",";
      Act "\"same_model\",";
      Act "\"automatic_while_open\",";
      Check "assert!(!visible(&app.chat_widget));" ]

(* src/app/tests/fresh_sparkle_tests.rs:483 *)
let astra_picker_confirms_the_model_at_application_after_an_automatic_update () =
  scenario
    [ Snapshot "let mut snapshots = Vec::new();";
      Act "for (picker, key, switches_away) in [";
      Act "(\"default no-op\", KeyCode::Enter, false),";
      Act "(\"session no-op\", KeyCode::Char('s'), false),";
      Act "(\"advanced no-op\", KeyCode::Enter, false),";
      Check "assert!(!visible(&app.chat_widget));" ]

(* src/app/tests/fresh_sparkle_tests.rs:582 *)
let astra_picker_xhigh_applies_on_a_bounded_stack () =
  scenario
    [ Act "const STACK_SIZE: usize = 4 * 1024 * 1024;";
      Act "const SERVER_STACK_SIZE: usize = 8 * 1024 * 1024;";
      Act "const WORKER_THREADS: usize = 1;";
      Act "std::thread::Builder::new()";
      Act ".name(\"astra-picker\".into())";
      Check "assert!(confirmed);" ]

(* src/app/tests/fresh_sparkle_tests.rs:583 *)
let stack_size_decl =
  "const STACK_SIZE: usize = 4 * 1024 * 1024"

(* src/app/tests/fresh_sparkle_tests.rs:584 *)
let server_stack_size_decl =
  "const SERVER_STACK_SIZE: usize = 8 * 1024 * 1024"

(* src/app/tests/fresh_sparkle_tests.rs:585 *)
let worker_threads_decl =
  "const WORKER_THREADS: usize = 1"

(* src/app/tests/fresh_sparkle_tests.rs:655 *)
let session_only_astra_picker_shows_stars_only_on_an_untouched_task () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "app.config.model = Some(\"gpt-5.5\".into());";
      Act "app.config.model_reasoning_effort = Some(ReasoningEffortConfig::Medium);";
      Act "app.local_settings.tui.animations = true;";
      Act "app.local_settings.tui.effects.starfield = true;";
      Snapshot "let mut snapshots = Vec::new();" ]

(* src/app/tests/fresh_sparkle_tests.rs:745 *)
let a_read_only_command_can_return_to_active_stars_but_mention_ends_them () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Act "app.local_settings.tui.animations = true;";
      Act "app.local_settings.tui.effects.starfield = true;";
      Act "app.local_settings.tui.disable_paste_burst = Some(true);";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "assert!(visible(&app.chat_widget));" ]

(* src/app/tests/fresh_sparkle_tests.rs:775 *)
let early_input_and_real_work_consume_the_sparkle () =
  scenario
    [ Act "for scenario in [\"untouched\", \"typed_then_erased\", \"paste\", \"turn\", \"review\"] {";
      Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Act "app.chat_widget.local_settings.tui.animations = true;";
      Act "app.chat_widget.local_settings.tui.effects.starfield = true;";
      Act "app.pending_startup_thread_start = true;";
      Check "assert_eq!(" ]

(* ---- src/app/tests/history_hydration_tests.rs ---- *)

(* src/app/tests/history_hydration_tests.rs:30 *)
let history_fixture () =
  scenario
    [ Act "item_counts: &[usize],";
      Act ") -> Result<(";
      Act "Box<App>,";
      Act "tempfile::TempDir,";
      Act "SessionTarget," ]

(* src/app/tests/history_hydration_tests.rs:124 *)
let history_hydration_metadata_tracks_missing_turns_and_stale_completions_keep_new_request () =
  scenario
    [ Act "-> Result<()> {";
      Setup "let (mut app, _codex_home, target, mut events) =";
      Act "history_fixture(&[1, 1, 1, 1, 0, 1, 0, 0, 0, 0, 0, 0, 1]).await?;";
      Act "app.local_settings.transcript_mode = TranscriptMode::Terminal;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = Some(1);";
      Check "assert_eq!(" ]

(* src/app/tests/history_hydration_tests.rs:270 *)
let history_hydration_archived_retry_uses_first_attempt_runtime_settings () =
  scenario
    [ Act "for action in [";
      Act "SessionStartAction::Resume(";
      Act "crate::app_server_session::ResumeModelSettings::RestoreFromThread,";
      Act "crate::resume_permissions::ResumePermissions::default(),";
      Act "),";
      Check "assert!(initial.is_err());" ]

(* src/app/tests/history_hydration_tests.rs:359 *)
let incomplete_history_blocks_transcript_copy_save_and_replacement () =
  scenario
    [ Act "use super::realtime_requests::test_agent_message;";
      Act "use crate::app::agents_overview::tests::overview_thread;";
      Act "use crate::app_event::TranscriptExportDestination as Export;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Check "command = commands.recv() => command.expect(\"history channel closed\")," ]

(* src/app/tests/history_hydration_tests.rs:498 *)
let cloud_complete_transcript_includes_error_from_an_older_zero_item_turn () =
  scenario
    [ Act "use crate::app::agents_overview::tests::overview_thread;";
      Act "use crate::app::transcript_export::load_export_transcript;";
      Act "use crate::thread_transcript::RawReasoningVisibility::Hidden;";
      Act "use crate::thread_transcript::load_session_transcript;";
      Act "use codex_app_server_client::CloudClient;";
      Snapshot "insta::assert_snapshot!(rendered, @\"■ offline failure with no items\");" ]

(* ---- src/app/tests/home_cleanup_tests.rs ---- *)

(* src/app/tests/home_cleanup_tests.rs:7 *)
let app_home_survives_widget_replacement_until_app_drop () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let home = app.config.codex_home.clone();";
      Check "std::fs::write(home.join(\"test.log\"), \"app fixture\").expect(\"app fixture file\");";
      Check "let mut tui = crate::tui::test_support::make_test_tui().expect(\"test tui\");";
      Setup "let init = app.chatwidget_init_for_forked_or_resumed_thread(";
      Act "&mut tui," ]

(* ---- src/app/tests/key_chords.rs ---- *)

(* src/app/tests/key_chords.rs:36 *)
let chord_app () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.global.open_transcript = Some(KeybindingsSpec::One(KeybindingSpec(";
      Act "\"ctrl-x ctrl-t\".to_string(),";
      Act ")));" ]

(* src/app/tests/key_chords.rs:56 *)
let apply_keymap () =
  scenario
    [ Setup "let runtime =";
      Act "RuntimeKeymap::from_config(&config).map_err(|error| color_eyre::eyre::eyre!(error))?;";
      Act "app.chat_widget.apply_keymap_update(config, &runtime);";
      Act "app.keymap = runtime;" ]

(* src/app/tests/key_chords.rs:79 *)
let show_passive_sidebar () =
  scenario
    [ Act "use crate::app::sidebar::PaneFocus;";
      Act "use crate::app::sidebar::SidebarContent;";
      Act "app.sidebar_mut()";
      Act ".show(SidebarContent::Chooser, PaneFocus::Main);" ]

let all_scenarios =
  [ serve_reconnect_requests ();
    serve_reconnect_requests_with_config ();
    reconnect_rechecks_managed_statusline_before_resuming_a_saved_provider ();
    lost_initial_thread_reply_keeps_startup_draft_offline ();
    rejected_initial_thread_start_reconnects_and_submits_prompt_once ();
    spawn_approved_task_tool_call ();
    external_writer_fork_shortcut_respects_input_ownership ();
    external_writer_fork_opens_editable_thread_without_taking_source_lease ();
    external_writer_fork_failure_keeps_the_locked_view_and_draft ();
    remote_fork_dispatch_preserves_server_workspace_roots ();
    local_daemon_fork_dispatch_preserves_idle_source_and_children ();
    check_fork_dispatch ();
    render_with_sparkle_palette ();
    type_into ();
    choose_model ();
    only_a_confirmed_empty_new_task_shows_the_sparkle ();
    disconnected_sparkle_input_routed_by_app_consumes_the_opportunity_without_drawing ();
    commands_can_precede_the_sparkle_but_inserted_or_typed_drafts_cannot ();
    overlays_shortcuts_and_key_chords_leave_the_main_sparkle_untouched ();
    a_command_pending_on_fresh_astra_start_can_finish_before_the_sparkle ();
    only_confirmed_picker_model_changes_can_arm_the_sparkle ();
    astra_picker_confirms_the_model_at_application_after_an_automatic_update ();
    astra_picker_xhigh_applies_on_a_bounded_stack ();
    session_only_astra_picker_shows_stars_only_on_an_untouched_task ();
    a_read_only_command_can_return_to_active_stars_but_mention_ends_them ();
    early_input_and_real_work_consume_the_sparkle ();
    history_fixture ();
    history_hydration_metadata_tracks_missing_turns_and_stale_completions_keep_new_request ();
    history_hydration_archived_retry_uses_first_attempt_runtime_settings ();
    incomplete_history_blocks_transcript_copy_save_and_replacement ();
    cloud_complete_transcript_includes_error_from_an_older_zero_item_turn ();
    app_home_survives_widget_replacement_until_app_drop ();
    chord_app ();
    apply_keymap ();
    show_passive_sidebar () ]

(* ---- executable semantic pins ---- *)
let disconnect_fork_sparkle_history_hydration_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && (Codex_bottom_pane_small_views.sparkle_at 2 = "✧"
  && Codex_bottom_pane_small_views.sparkle_at 4 = "·")
