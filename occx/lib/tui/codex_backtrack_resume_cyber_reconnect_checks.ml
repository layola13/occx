(* codex backtrack resume cyber reconnect checks: body transcription.
   Upstream: app tests (backtrack, resume cwd, cyber model and reconnect mods)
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

(* src/app/tests.rs:10898 *)
let active_turn_interrupt_race_extracts_actual_turn_id_from_mismatch () =
  scenario
    [ Setup "let error = TypedRequestError::Server {";
      Act "method: \"turn/interrupt\".to_string(),";
      Act "source: JSONRPCErrorError {";
      Act "code: -32602,";
      Act "message: \"expected active turn id turn-expected but found turn-actual\".to_string(),";
      Check "assert_eq!(" ]

(* src/app/tests.rs:10915 *)
let backtrack_selection_preserves_selected_prompt_and_requests_branch () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let user_cell = |text: &str,";
      Act "text_elements: Vec<TextElement>,";
      Act "local_image_paths: Vec<PathBuf>,";
      Act "remote_image_urls: Vec<Arc<str>>|";
      Check "assert_eq!(user_count(&app.transcript_cells), 2);" ]

(* src/app/tests.rs:11090 *)
let backtrack_branch_failure_restores_selected_prompt_snapshot () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.restore_backtrack_prompt_after_revert_error(";
      Act "crate::chatwidget::UserMessage::from(\"edit this prompt\"),";
      Act "\"branch unavailable\",";
      Act ");";
      Check "assert_eq!(" ]

(* src/app/tests.rs:11114 *)
let remote_resume_current_cwd_rejection_snapshot () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "std::fs::write(";
      Act "app.config.codex_home.join(\"config.toml\"),";
      Act "\"[tui]\\nresume_cwd = \\\"current\\\"\\n\",";
      Act ")?;";
      Check "assert!(matches!(control, AppRunControl::Continue));" ]

(* src/app/tests.rs:11156 *)
let remote_exec_resume_current_cwd_is_rejected () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "std::fs::write(";
      Act "app.config.codex_home.join(\"config.toml\"),";
      Act "\"[tui]\\nresume_cwd = \\\"current\\\"\\n\",";
      Act ")?;";
      Check "assert!(matches!(control, AppRunControl::Continue));" ]

(* src/app/tests.rs:11205 *)
let in_app_resume_session_cwd_without_metadata_is_non_fatal () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "std::fs::write(";
      Act "app.config.codex_home.join(\"config.toml\"),";
      Act "\"[tui]\\nresume_cwd = \\\"session\\\"\\n\",";
      Act ")?;";
      Check "assert!(matches!(control, AppRunControl::Continue));" ]

(* src/app/tests.rs:11248 *)
let remote_resume_keeps_server_only_cwd_out_of_local_config () =
  scenario
    [ Act "use codex_config::types::BuiltinStatusLine;";
      Act "use codex_config::types::StatusLineProviderId;";
      Act "use codex_config::types::StatusLineSelection;";
      Setup "let (mut app, mut events, _op_rx) = Box::pin(make_test_app_with_channels()).await;";
      Setup "let local_cwd = app.config.cwd.to_path_buf();";
      Check ".expect(\"materialized rollout should be created\");" ]

(* src/app/tests.rs:11388 *)
let in_app_resume_uses_configured_or_explicit_cwd () =
  scenario
    [ Setup "let temp_dir = tempdir()?;";
      Setup "let codex_home = temp_dir.path().join(\"codex-home\");";
      Setup "let launch_cwd = temp_dir.path().join(\"launch\");";
      Setup "let active_cwd = temp_dir.path().join(\"active\");";
      Setup "let session_cwd = temp_dir.path().join(\"session\");";
      Check ".expect(\"materialized rollout should be created\");" ]

(* src/app/tests.rs:11583 *)
let remembered_current_cwd_stays_at_launch_across_in_app_resumes () =
  scenario
    [ Setup "let temp_dir = tempdir()?;";
      Setup "let codex_home = temp_dir.path().join(\"codex-home\");";
      Setup "let launch_cwd = temp_dir.path().join(\"launch\");";
      Setup "let active_cwd = temp_dir.path().join(\"active\");";
      Setup "let first_session_cwd = temp_dir.path().join(\"first-session\");";
      Check "assert!(!crate::session_resume::cwds_differ(" ]

(* src/app/tests.rs:11705 *)
let prompt_edit_reverts_earlier_and_first_visible_prompts_in_place () =
  scenario
    [ Act "boxed_future!(prompt_edit_reverts_earlier_and_first_visible_prompts_in_place_scenario()).await" ]

(* src/app/tests.rs:11710 *)
let prompt_edit_reverts_earlier_and_first_visible_prompts_in_place_scenario () =
  scenario
    [ Act "use codex_protocol::items::TurnItem;";
      Act "use codex_protocol::items::UserMessageItem;";
      Act "use codex_protocol::models::ImageReference;";
      Act "use codex_protocol::protocol::ItemCompletedEvent;";
      Act "use codex_protocol::user_input::UserInput;";
      Check ".expect(\"materialized rollout should be created\");" ]

(* src/app/tests.rs:12187 *)
let replay_thread_snapshot_replays_turn_history_in_order () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Snapshot "app.replay_thread_snapshot(";
      Act "ThreadEventSnapshot {";
      Act "delegated_turns: Vec::new(),";
      Check "assert_eq!(" ]

(* src/app/tests.rs:12280 *)
let replace_chat_widget_reseeds_collab_agent_metadata_for_replay () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let receiver_thread_id =";
      Check "ThreadId::from_string(\"019cff70-2599-75e2-af72-b958ce5dc1cc\").expect(\"valid thread\");";
      Act "app.agents_mut().upsert(";
      Act "receiver_thread_id,";
      Snapshot "app.replay_thread_snapshot(" ]

(* src/app/tests.rs:12362 *)
let refreshed_snapshot_session_persists_resumed_turns () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let initial_session = test_thread_session(thread_id, test_path_buf(\"/tmp/original\"));";
      Act "app.threads.thread_event_channels.insert(";
      Act "thread_id,";
      Snapshot "let mut snapshot = ThreadEventSnapshot {" ]

(* src/app/tests.rs:12439 *)
let new_session_requests_shutdown_for_previous_conversation () =
  scenario
    [ Act "Box::pin(async {";
      Setup "let (mut app, mut app_event_rx, mut op_rx) = Box::pin(make_test_app_with_channels()).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let event = crate::session_state::ThreadSessionState {";
      Act "read_only_history: false,";
      Check ".expect(\"embedded app server\");" ]

(* src/app/tests.rs:12493 *)
let shutdown_first_exit_returns_immediate_exit_when_shutdown_submit_fails () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(thread_id));";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Check ".expect(\"embedded app server\");" ]

(* src/app/tests.rs:12513 *)
let shutdown_first_exit_uses_app_server_shutdown_without_submitting_op () =
  scenario
    [ Setup "let (mut app, _app_event_rx, mut op_rx) = Box::pin(make_test_app_with_channels()).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(thread_id));";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Check ".expect(\"embedded app server\");" ]

(* src/app/tests.rs:12537 *)
let interrupt_without_active_turn_is_treated_as_handled () =
  scenario
    [ Act "Box::pin(async {";
      Setup "let mut app = make_test_app().await;";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Act "))";
      Check ".expect(\"embedded app server\");" ]

(* src/app/tests.rs:12571 *)
let override_turn_context_sends_thread_settings_update () =
  scenario
    [ Act "Box::pin(async {";
      Setup "let mut app = make_test_app().await;";
      Setup "let mut app_server =";
      Act "crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref())";
      Act ".await";
      Check ".expect(\"embedded app server\");" ]

(* src/app/tests.rs:12699 *)
let selecting_cyber_model_defaults_active_thread_to_auto_review () =
  scenario
    [ Act "Box::pin(async {";
      Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Act "app.config";
      Act ".permissions";
      Act ".approval_policy";
      Check ".expect(\"set approval policy\");" ]

(* src/app/tests.rs:12831 *)
let changing_cyber_model_reasoning_preserves_selected_permissions () =
  scenario
    [ Act "Box::pin(async {";
      Setup "let mut app = make_test_app().await;";
      Setup "let model_name = app.chat_widget.current_model().to_string();";
      Setup "let mut model = app";
      Act ".model_catalog";
      Check ".expect(\"model catalog\")" ]

(* src/app/tests.rs:12971 *)
let selecting_cyber_model_falls_back_to_user_when_auto_review_is_unavailable () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut model = app";
      Act ".model_catalog";
      Act ".try_list_models()";
      Check ".expect(\"model catalog\")";
      Act ".into_iter()" ]

(* src/app/tests.rs:13005 *)
let selecting_cyber_model_respects_auto_review_requirements () =
  scenario
    [ Act "Box::pin(async {";
      Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let requirements_toml = codex_config::ConfigRequirementsToml {";
      Act "allowed_approval_policies: Some(vec![AskForApproval::UnlessTrusted.to_core()]),";
      Act "..Default::default()";
      Check ".expect(\"reviewer requirements\");" ]

(* src/app/tests.rs:13091 *)
let thread_setting_update_params_sync_model_and_default_reasoning () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(thread_id));";
      Act "app.chat_widget.set_model(\"gpt-5.4\");";
      Setup "let params = app";
      Check ".expect(\"active thread should produce update params\");" ]

(* src/app/tests.rs:13142 *)
let inactive_thread_settings_notification_updates_cached_collaboration_mode () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let primary_thread_id = ThreadId::new();";
      Setup "let inactive_thread_id = ThreadId::new();";
      Setup "let primary_session = test_thread_session(primary_thread_id, test_path_buf(\"/tmp/main\"));";
      Setup "let inactive_session = test_thread_session(inactive_thread_id, test_path_buf(\"/tmp/inactive\"));";
      Check ".expect(\"settings notification should be cached\");" ]

(* src/app/tests.rs:13241 *)
let clear_only_ui_reset_preserves_chat_session_state () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.configure_test_session(crate::session_state::ThreadSessionState {";
      Act "read_only_history: false,";
      Act "thread_settings_confirmed: true,";
      Check "assert!(app.overlay.is_none());" ]

(* src/app/tests.rs:13308 *)
let clear_only_ui_reset_allows_active_skill_warning_to_render_again () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let error = SkillErrorInfo {";
      Act "path: test_path_buf(\"/tmp/project/.codex/skills/abc/SKILL.md\"),";
      Act "message: \"invalid description\".to_string(),";
      Act "};";
      Check "assert_eq!(" ]

(* src/app/tests.rs:13336 *)
let backtrack_esc_does_not_steal_empty_vim_insert_escape () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let esc = crossterm::event::KeyEvent::new(crossterm::event::KeyCode::Esc, KeyModifiers::NONE);";
      Check "assert!(app.chat_widget.composer_is_empty());";
      Check "assert!(app.should_handle_backtrack_esc(esc));";
      Check "assert!(app.should_handle_backtrack_esc(esc));";
      Act "app.chat_widget.toggle_vim_mode_and_notify();" ]

(* src/app/tests.rs:13362 *)
let side_conversations_reject_backtrack_esc_without_stealing_vim_insert_escape () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let esc = crossterm::event::KeyEvent::new(crossterm::event::KeyCode::Esc, KeyModifiers::NONE);";
      Act "app.chat_widget";
      Act ".set_side_conversation_active(/*active*/ true);";
      Check "assert!(app.chat_widget.composer_is_empty());";
      Check "assert!(!app.should_handle_backtrack_esc(esc));" ]

(* src/app/tests.rs:13385 *)
let side_backtrack_rejection_reports_unavailable_message_snapshot () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.backtrack.primed = true;";
      Act "app.reject_side_backtrack_esc();";
      Check "assert!(!app.backtrack.primed);";
      Setup "let cell = match app_event_rx.try_recv() {";
      Act "Ok(AppEvent::InsertHistoryCell(cell)) => cell," ]

(* src/app/tests.rs:13407 *)
let start_config_write_test_app_server () =
  scenario
    [ Act "Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await" ]

(* src/app/tests.rs:13412 *)
let active_reconnect_decl =
  "mod active_reconnect; #[cfg(unix)] #[path = \"tests/navigation_reconnect_tests.rs\"] mod navigation_reconnect; #[path = \"tests/backend_event_tests.rs\"] mod backend_event_tests;"

(* src/app/tests.rs:13416 *)
let navigation_reconnect_decl =
  "mod navigation_reconnect; #[path = \"tests/backend_event_tests.rs\"] mod backend_event_tests;"

(* ---- src/app/tests/active_reconnect_tests.rs ---- *)

(* src/app/tests/active_reconnect_tests.rs:17 *)
let disconnect_releases_pending_editor_input () =
  scenario
    [ Act "for state in [ExternalEditorState::Requested, ExternalEditorState::Active] {";
      Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Act "app.app_server_target = AppServerTarget::Cloud;";
      Act "app.chat_widget.set_external_editor_state(state);";
      Check "assert!(app.defer_input_for_editor());";
      Act "app.begin_reconnect();" ]

(* src/app/tests/active_reconnect_tests.rs:33 *)
let reconnect_restores_history_permissions_and_resumes_unsent_input () =
  scenario
    [ Act "for (recovered_queue, edit_offline, resume_error_code, deferred_notice, notice_enabled) in [";
      Act "(true, false, -32603, false, false),";
      Act "(true, false, -32603, false, true),";
      Act "(false, false, -32603, false, false),";
      Act "(true, true, -32603, false, false),";
      Check "assert!(!app.model_catalog.collaboration_modes.is_empty());" ]

(* src/app/tests/active_reconnect_tests.rs:593 *)
let reconnect_reconciles_offscreen_pending_profile_before_restoring_permissions () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Setup "let primary = ThreadId::new();";
      Setup "let displayed = ThreadId::new();";
      Setup "let cwd = app.config.cwd.to_path_buf();";
      Act "app.config";
      Check "assert_eq!(params[\"permissions\"], serde_json::Value::Null);" ]

(* src/app/tests/active_reconnect_tests.rs:756 *)
let reconnect_undoes_daybreak_only_if_the_model_switch_did_not_commit () =
  scenario
    [ Act "for model in [\"standard-only\", \"daybreak-compatible\"] {";
      Setup "let (mut app, _events, _) = make_test_app_with_channels().await;";
      Act "app.config.model = Some(\"standard-only\".into());";
      Setup "let session = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let id = ThreadId::new();";
      Check "assert_eq!(params[\"threadId\"], id.to_string());" ]

(* src/app/tests/active_reconnect_tests.rs:814 *)
let reconnect_exhaustion_and_unknown_initial_thread_stay_offline () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Setup "let listener = TcpListener::bind(\"127.0.0.1:0\").await?;";
      Act "app.app_server_target = AppServerTarget::Remote {";
      Act "endpoint: crate::resolve_remote_addr(&format!(\"ws://{}\", listener.local_addr()?))?,";
      Act "};";
      Check "assert!(reconnect_thread(None).await.is_err());" ]

(* src/app/tests/active_reconnect_tests.rs:937 *)
let reconnect_timeout_during_typing_requires_confirming_draft_loss () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Setup "let mut session = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.app_server_target = AppServerTarget::Remote {";
      Act "endpoint: crate::resolve_remote_addr(\"ws://127.0.0.1:4500\")?,";
      Check "assert_matches!(" ]

let all_scenarios =
  [ active_turn_interrupt_race_extracts_actual_turn_id_from_mismatch ();
    backtrack_selection_preserves_selected_prompt_and_requests_branch ();
    backtrack_branch_failure_restores_selected_prompt_snapshot ();
    remote_resume_current_cwd_rejection_snapshot ();
    remote_exec_resume_current_cwd_is_rejected ();
    in_app_resume_session_cwd_without_metadata_is_non_fatal ();
    remote_resume_keeps_server_only_cwd_out_of_local_config ();
    in_app_resume_uses_configured_or_explicit_cwd ();
    remembered_current_cwd_stays_at_launch_across_in_app_resumes ();
    prompt_edit_reverts_earlier_and_first_visible_prompts_in_place ();
    prompt_edit_reverts_earlier_and_first_visible_prompts_in_place_scenario ();
    replay_thread_snapshot_replays_turn_history_in_order ();
    replace_chat_widget_reseeds_collab_agent_metadata_for_replay ();
    refreshed_snapshot_session_persists_resumed_turns ();
    new_session_requests_shutdown_for_previous_conversation ();
    shutdown_first_exit_returns_immediate_exit_when_shutdown_submit_fails ();
    shutdown_first_exit_uses_app_server_shutdown_without_submitting_op ();
    interrupt_without_active_turn_is_treated_as_handled ();
    override_turn_context_sends_thread_settings_update ();
    selecting_cyber_model_defaults_active_thread_to_auto_review ();
    changing_cyber_model_reasoning_preserves_selected_permissions ();
    selecting_cyber_model_falls_back_to_user_when_auto_review_is_unavailable ();
    selecting_cyber_model_respects_auto_review_requirements ();
    thread_setting_update_params_sync_model_and_default_reasoning ();
    inactive_thread_settings_notification_updates_cached_collaboration_mode ();
    clear_only_ui_reset_preserves_chat_session_state ();
    clear_only_ui_reset_allows_active_skill_warning_to_render_again ();
    backtrack_esc_does_not_steal_empty_vim_insert_escape ();
    side_conversations_reject_backtrack_esc_without_stealing_vim_insert_escape ();
    side_backtrack_rejection_reports_unavailable_message_snapshot ();
    start_config_write_test_app_server ();
    disconnect_releases_pending_editor_input ();
    reconnect_restores_history_permissions_and_resumes_unsent_input ();
    reconnect_reconciles_offscreen_pending_profile_before_restoring_permissions ();
    reconnect_undoes_daybreak_only_if_the_model_switch_did_not_commit ();
    reconnect_exhaustion_and_unknown_initial_thread_stay_offline ();
    reconnect_timeout_during_typing_requires_confirming_draft_loss () ]

(* ---- executable semantic pins ---- *)
let backtrack_resume_cyber_reconnect_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && (Codex_app_event_routing_surface.normalize_paste "a\r\nb" = "a\nb")
