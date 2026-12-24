(* ChatWidget app-server checks: body transcription. Upstream:
   src/chatwidget/tests/app_server.rs (59) at 52baeae
   (59 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   app-server notifications, thread settings, safety buffering,
   turn/item lifecycle and history projection from server events.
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

(* ---- src/chatwidget/tests/app_server.rs ---- *)

(* src/chatwidget/tests/app_server.rs:9 *)
let safety_buffering_header_text =
  "Giving this request a little extra thought"

(* src/chatwidget/tests/app_server.rs:11 *)
let thread_settings_for_test () =
  scenario
    [ Act "codex_app_server_protocol::ThreadSettingsUpdatedNotification { \
       thread_id: thread_id.to_string(), thread_settings: \
       codex_app_server_protocol::Thread..." ]

(* src/chatwidget/tests/app_server.rs:48 *)
let configured_thread_session () =
  scenario
    [ Act "crate::session_state::ThreadSessionState { read_only_history: \
       false, thread_settings_confirmed: true, confirmed_permissions: \
       Some(std::sync::Arc::n..." ]

(* src/chatwidget/tests/app_server.rs:91 *)
let session_header_uses_catalog_display_name_without_changing_model () =
  scenario
    [ Setup "let slug = \"us.openai.gpt-5.6-luna\";";
      Act "for (name, first_event, display_name) in [ (\"startup\", true, \
       Some(\"GPT-5.6 Luna\")), (\"resume\", false, Some(\"GPT-5.6 \
       Luna\")), (\"unknown_model\", fals...";
      Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(Some(slug)).await;";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "preset.model = slug.to_string();";
      Act "chat.local_settings.tui.show_tooltips = false;";
      Setup "let mut session = configured_thread_session(ThreadId::new());";
      Act "session.model = slug.to_string();";
      Act "session.reasoning_effort = Some(ReasoningEffortConfig::High);";
      Check "assert_chatwidget_snapshot!(format!(\"catalog_model_session_ \
       header_{name}\"), rendered);";
      Check "assert_eq!(chat.current_model(), slug);" ]

(* src/chatwidget/tests/app_server.rs:125 *)
let permission_status_follows_the_displayed_thread () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"permissions\".into(), \"approval-mode\".into()]);";
      Setup "let rendered = |chat: &mut ChatWidget| { \
       chat.show_status(/*quota_request*/ None); \
       chat.handle_key_event(KeyCode::Right.into()); let card = \
       render_...";
      Setup "let mut first = configured_thread_session(ThreadId::new());";
      Act "// A pending selection can be restored into execution config \
       when switching threads. first.permission_profile = \
       PermissionProfile::Disabled;";
      Act "history.confirmed_permissions = None;";
      Act "chat.handle_thread_session_quiet(history);";
      Setup "let unknown = rendered(&mut chat);";
      Check "assert_eq!(rendered(&mut chat), unknown);";
      Check "assert_eq!(rendered(&mut chat), before);";
      Snapshot "insta::assert_snapshot!(format!(\"{before}\\n{unknown}\\n{co \
       nfirmed}\"));" ]

(* src/chatwidget/tests/app_server.rs:173 *)
let session_and_settings_sync_server_provider_id () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "chat.config.model_provider.base_url = \
       Some(\"https://local-provider.example/v1\".to_string());";
      Act "chat.has_chatgpt_account = true;";
      Act "chat.config .features .enable(Feature::CliDaybreak) \
       .expect(\"enable Daybreak\");";
      Act "chat.config .model_providers \
       .insert(\"server-bedrock\".into(), \
       chat.config.model_provider.clone());";
      Check "assert_eq!(status_line_text(&chat), None);";
      Setup "let status = |chat: &mut ChatWidget| { \
       chat.show_status(/*quota_request*/ None); let report = \
       chat.active_status.upgrade().expect(\"status\").copy_te...";
      Check "assert!(!status(&mut chat).contains(\"Model provider:\"));";
      Setup "let first_id = ThreadId::new();";
      Setup "let mut first = configured_thread_session(first_id);";
      Act "chat.status_account_display = \
       Some(StatusAccountDisplay::ChatGpt { email: None, plan: None, \
       workspace: Some(\"account-123\".to_string())," ]

(* src/chatwidget/tests/app_server.rs:273 *)
let start_safety_buffering_test_turn () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let turn_id = \"turn-safety-buffering\";";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.submit_user_message(UserMessage::from(\"Explain the \
       request\"));";
      Setup "let turn = next_submit_op(op_rx);";
      Check "assert_matches!(&turn, Op::UserTurn { .." ]

(* src/chatwidget/tests/app_server.rs:305 *)
let safety_buffering_notification () =
  scenario
    [ Act "ModelSafetyBufferingUpdatedNotification { thread_id: \
       thread_id.to_string(), turn_id: turn_id.to_string(), model: \
       \"current-model\".to_string(), use_c..." ]

(* src/chatwidget/tests/app_server.rs:321 *)
let open_safety_buffering_retry_confirmation () =
  scenario
    [ Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Act "loop { ... }" ]

(* src/chatwidget/tests/app_server.rs:350 *)
let safety_buffering_offers_one_retry_with_app_wording () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "preset.model = \"faster-model\".to_string();";
      Act "preset.display_name = \"Faster Model\".to_string();";
      Act "set_test_model_catalog(&mut chat, vec![preset]);";
      Act "chat.handle_server_notification( \
       ServerNotification::ModelSafetyBufferingUpdated(notification \
       .clone()), /*replay_kind*/ None, );";
      Act "chat.handle_server_notification( \
       ServerNotification::ModelSafetyBufferingUpdated(notification \
       ), /*replay_kind*/ None, );";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert_chatwidget_snapshot!(\"safety_buffering_retry_prompt \
       \", popup);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::NONE));";
      Setup "let opened_url = loop { match rx.try_recv() { \
       Ok(AppEvent::OpenUrlInBrowser { url }) => break url, Ok(_) => \
       continue, Err(err) => panic!(\"expected..." ]

(* src/chatwidget/tests/app_server.rs:435 *)
let safety_buffering_retry_confirmation_can_keep_waiting () =
  scenario
    [ Act "for key in [KeyCode::Enter, KeyCode::Esc] { ... }" ]

(* src/chatwidget/tests/app_server.rs:461 *)
let safety_buffering_retry_confirmation_closes_when_turn_completes () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let (thread_id, turn_id, turn) = \
       start_safety_buffering_test_turn(&mut chat, &mut op_rx);";
      Act "chat.handle_server_notification( \
       ServerNotification::ModelSafetyBufferingUpdated(safety_buffe \
       ring_notification( thread_id, turn_id, Some(\"faster-mo...";
      Act "open_safety_buffering_retry_confirmation(&mut chat, &mut rx);";
      Act "handle_turn_completed(&mut chat, turn_id, /*duration_ms*/ \
       None);";
      Act "// A queued request to open the confirmation must not reopen \
       it after completion. chat.confirm_safety_buffered_retry( \
       thread_id, turn_id.to_string(...";
      Check "assert!(!render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Stop this attempt and retry?\"));";
      Check "assert!(!chat.can_retry_safety_buffered_turn(turn_id));" ]

(* src/chatwidget/tests/app_server.rs:489 *)
let safety_buffering_retry_does_not_enable_daybreak () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.set_feature_enabled(Feature::CliDaybreak, /*enabled*/ \
       true);";
      Setup "let mut faster = get_available_model(&chat, \"gpt-5.5\");";
      Act "faster.model = \"red-only\".into();";
      Act "faster.available_access_programs = \
       Some(codex_protocol::openai_models::ModelAccessPrograms { \
       daybreak_availability: Default::default(), has_unknown..." ]

(* src/chatwidget/tests/app_server.rs:526 *)
let safety_buffering_does_not_offer_retry_in_side_conversation () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_side_conversation_active(/*active*/ true);";
      Setup "let (thread_id, turn_id, _) = \
       start_safety_buffering_test_turn(&mut chat, &mut op_rx);";
      Act "chat.handle_server_notification( \
       ServerNotification::ModelSafetyBufferingUpdated(safety_buffe \
       ring_notification( thread_id, turn_id, Some(\"faster-mo...";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert_chatwidget_snapshot!(\"safety_buffering_side_conversa \
       tion_without_retry\", popup);" ]

(* src/chatwidget/tests/app_server.rs:545 *)
let safety_buffering_retry_confirmation_closes_when_response_starts () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let (thread_id, turn_id, _) = \
       start_safety_buffering_test_turn(&mut chat, &mut op_rx);";
      Act "chat.handle_server_notification( \
       ServerNotification::ModelSafetyBufferingUpdated(safety_buffe \
       ring_notification( thread_id, turn_id, Some(\"faster-mo...";
      Check "assert!(chat.can_retry_safety_buffered_turn(turn_id));";
      Act "open_safety_buffering_retry_confirmation(&mut chat, &mut rx);";
      Check "assert!(!chat.can_retry_safety_buffered_turn(turn_id));";
      Check "assert!(!popup.contains(SAFETY_BUFFERING_HEADER_TEXT));";
      Setup "let mut notification = \
       safety_buffering_notification(thread_id, turn_id, \
       faster_model);";
      Act "notification.show_buffering_ui = show_buffering_ui;";
      Check "assert!(!chat.can_retry_safety_buffered_turn(turn_id));";
      Check "assert!(!render_bottom_popup(&chat, /*width*/ \
       80).contains(SAFETY_BUFFERING_HEADER_TEXT));" ]

(* src/chatwidget/tests/app_server.rs:588 *)
let safety_buffering_without_retry_shows_short_app_message () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let (thread_id, turn_id, turn) = \
       start_safety_buffering_test_turn(&mut chat, &mut op_rx);";
      Act "chat.handle_server_notification( \
       ServerNotification::ModelSafetyBufferingUpdated(safety_buffe \
       ring_notification( thread_id, turn_id, /*faster_model*...";
      Setup "let render_popup = |chat: &ChatWidget| { \
       normalize_snapshot_paths(render_bottom_popup(chat, /*width*/ \
       80)) };";
      Setup "let popup = render_popup(&chat);";
      Check "assert_chatwidget_snapshot!(\"safety_buffering_status_withou \
       t_retry\", popup,);";
      Act "chat.handle_server_notification( \
       ServerNotification::ModelSafetyBufferingUpdated(notification \
       .clone()), /*replay_kind*/ None, );";
      Check "assert_eq!(render_popup(&chat), popup);";
      Act "chat.record_safety_buffering_turn(turn_id.to_string(), &turn);";
      Check "assert_eq!(render_popup(&chat), popup);";
      Check "assert!( !render_bottom_popup(&chat, /*width*/ 80) \
       .contains(\"Press enter to confirm or esc to go back\") );" ]

(* src/chatwidget/tests/app_server.rs:628 *)
let safety_buffering_ignores_hidden_stale_and_historical_updates () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let (thread_id, turn_id, _) = \
       start_safety_buffering_test_turn(&mut chat, &mut op_rx);";
      Setup "let mut hidden = safety_buffering_notification(thread_id, \
       turn_id, Some(\"faster-model\"));";
      Act "hidden.show_buffering_ui = false;";
      Act "chat.handle_server_notification( \
       ServerNotification::ModelSafetyBufferingUpdated(hidden), \
       /*replay_kind*/ None, );";
      Check "assert!(!render_bottom_popup(&chat, /*width*/ \
       80).contains(SAFETY_BUFFERING_HEADER_TEXT));";
      Act "chat.handle_server_notification( \
       ServerNotification::ModelSafetyBufferingUpdated(hidden.clone \
       ()), /*replay_kind*/ None, );";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(SAFETY_BUFFERING_HEADER_TEXT));";
      Act "open_safety_buffering_retry_confirmation(&mut chat, &mut rx);";
      Check "assert!(!render_bottom_popup(&chat, /*width*/ \
       80).contains(SAFETY_BUFFERING_HEADER_TEXT));";
      Check "assert!(!render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Stop this attempt and retry?\"));" ]

(* src/chatwidget/tests/app_server.rs:681 *)
let tool_suggestion_install_url_is_validated_before_opening () =
  scenario
    [ Act "for install_url in [ \"file:///tmp/connector\", \
       \"http://example.test/install\", \
       \"custom://example.test/install\", \"not a URL\", \
       \"https://user:password@e..." ]

(* src/chatwidget/tests/app_server.rs:754 *)
let invalid_url_elicitation_is_declined () =
  scenario
    [ Setup "let (mut chat, _app_event_tx, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let visible_thread_id = ThreadId::new();";
      Setup "let request_thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(visible_thread_id);";
      Act "chat.handle_elicitation_request_now( \
       codex_app_server_protocol::RequestId::Integer(9), \
       codex_app_server_protocol::McpServerElicitationRequestParams \
       ..." ]

(* src/chatwidget/tests/app_server.rs:792 *)
let statusline_workspace_follows_sole_executor_and_legacy_settings () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Setup "let id = ThreadId::new();";
      Act "chat.handle_thread_session(configured_thread_session(id));";
      Setup "let mut update = thread_settings_for_test(\"gpt-5.2\", id);";
      Setup "let host = update.thread_settings.cwd.to_string();";
      Setup "let selection = codex_app_server_protocol::ThreadEnvironment { \
       environment_id: \"remote\".into(), cwd: \
       codex_utils_path_uri::LegacyAppPathString::fro...";
      Act "for (environments, expected) in [ (Some(vec![selection]), \
       remote), (None, remote), (Some(vec![]), host.as_str()), ] { \
       ... }";
      Act "update.thread_settings.environments = environments;";
      Act "chat.handle_server_notification( \
       ServerNotification::ThreadSettingsUpdated(update.clone()), \
       /*replay_kind*/ None, );";
      Setup "let state = \
       serde_json::to_value(chat.statusline_state()).unwrap();";
      Check "assert_eq!(state[\"thread\"][\"workspace\"][\"cwd\"], \
       expected);" ]

(* src/chatwidget/tests/app_server.rs:820 *)
let statusline_and_title_abbreviate_only_the_local_workspace () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Setup "let id = ThreadId::new();";
      Act "chat.handle_thread_session(configured_thread_session(id));";
      Setup "let mut update = thread_settings_for_test(\"gpt-5.2\", id);";
      Setup "let path = dirs::home_dir() .unwrap() \
       .join(\"a-checkout-with-a-long-directory-name\");";
      Setup "let raw = path.display().to_string();";
      Setup "let local = format_directory_display(&path, /*max_width*/ \
       None);";
      Act "for (environment_id, expected) in [ (\"remote\", \
       raw.as_str()), (codex_exec_server::LOCAL_ENVIRONMENT_ID, \
       local.as_str()), ] { ... }" ]

(* src/chatwidget/tests/app_server.rs:860 *)
let thread_settings_updated_updates_visible_state_without_transcript () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Act "chat.set_feature_enabled(Feature::Apps, /*enabled*/ true);";
      Setup "let thread_id = ThreadId::new();";
      Act "session.runtime_workspace_roots = vec![session.cwd.clone()];";
      Act "session.thread_settings_confirmed = false;";
      Act "chat.handle_thread_session(session);";
      Act "chat.config.permissions.approval_policy = \
       Constrained::allow_only(AskForApproval::Never.to_core());";
      Setup "let previous_generation = chat.connector_scope_generation();";
      Act "chat.connectors.mention_snapshot = \
       Some(crate::app_event::ConnectorsSnapshot { connectors: \
       vec![old_app]," ]

(* src/chatwidget/tests/app_server.rs:960 *)
let thread_settings_updated_during_replay_restores_effort_without_animating () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"model-with-reasoning\".to_string()]);";
      Setup "let mut session = configured_thread_session(thread_id);";
      Act "session.reasoning_effort = Some(ReasoningEffortConfig::Ultra);";
      Act "chat.handle_thread_session(session);";
      Act "chat.show_welcome_banner = false;";
      Setup "let settings = |effort| { let mut update = \
       thread_settings_for_test(\"gpt-5.2\", thread_id); \
       update.thread_settings.collaboration_mode.mode = ModeKin...";
      Snapshot "crate::terminal_palette::with_test_palette(/*colors*/ None, || \
       { // Switching back restores the current session before \
       replaying older settings. le..." ]

(* src/chatwidget/tests/app_server.rs:1007 *)
let thread_settings_updated_preserves_default_settings_for_plan_mode () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let mut session = configured_thread_session(thread_id);";
      Act "session.model = \"gpt-default\".to_string();";
      Act "session.reasoning_effort = Some(ReasoningEffortConfig::Low);";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       ModeKind::Plan);";
      Check "assert_eq!(chat.current_model(), \"gpt-plan\");";
      Check "assert_eq!( chat.current_reasoning_effort(), \
       Some(ReasoningEffortConfig::High) );";
      Check "assert_eq!(chat.current_collaboration_mode(), &default_mode);";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       ModeKind::Default);";
      Check "assert_eq!( chat.current_reasoning_effort(), \
       Some(ReasoningEffortConfig::Low) );" ]

(* src/chatwidget/tests/app_server.rs:1043 *)
let collab_spawn_end_shows_requested_model_and_effort () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let sender_thread_id = ThreadId::new();";
      Setup "let spawned_thread_id = ThreadId::new();";
      Act "chat.set_collab_agent_metadata( spawned_thread_id, \
       Some(\"Robie\".to_string()), Some(\"explorer\".to_string()), \
       );";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemStarted(ItemStartedNotification::new \
       ( \"thread-1\".to_string(), \"turn-1\".to_string(), AppSer..." ]

(* src/chatwidget/tests/app_server.rs:1113 *)
let live_app_server_user_message_item_completed_does_not_duplicate_rendered_prompt () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.bottom_pane .set_composer_text(\"Hi, are you \
       there?\".to_string(), Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Act "match next_submit_op(&mut op_rx) { ... }";
      Act "Op::UserTurn { .. } => {} other => panic!(\"expected \
       Op::UserTurn, got {other:?}\"),";
      Setup "let inserted = drain_insert_history(&mut rx);";
      Check "assert_eq!(inserted.len(), 1);";
      Check "assert!(lines_to_single_string(&inserted[0]).contains(\"Hi, \
       are you there?\"));";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification: \
       :new( \"thread-1\".to_string(), \"turn-1\".to_string(), Ap..." ]

(* src/chatwidget/tests/app_server.rs:1152 *)
let live_app_server_user_message_omits_unsupported_media () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification: \
       :new( \"thread-1\".to_string(), \"turn-1\".to_string(), Ap..." ]

(* src/chatwidget/tests/app_server.rs:1192 *)
let live_app_server_turn_completed_clears_working_status_after_answer_item () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_server_notification( \
       ServerNotification::TurnStarted(TurnStartedNotification { \
       thread_id: \"thread-1\".to_string(), turn: AppServerTurn {..." ]

(* src/chatwidget/tests/app_server.rs:1284 *)
let live_app_server_turn_started_sets_feedback_turn_id () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_server_notification( \
       ServerNotification::TurnStarted(TurnStartedNotification { \
       thread_id: \"thread-1\".to_string(), turn: AppServerTurn {..." ]

(* src/chatwidget/tests/app_server.rs:1328 *)
let live_app_server_warning_notification_renders_message () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_server_notification( \
       ServerNotification::Warning(WarningNotification { thread_id: \
       None, message: \"Exceeded skills context budget of 2%...." ]

(* src/chatwidget/tests/app_server.rs:1382 *)
let live_app_server_guardian_warning_notification_renders_message () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_server_notification( \
       ServerNotification::GuardianWarning(GuardianWarningNotificat \
       ion { thread_id: \"thread-1\".to_string(), message: \"Aut..." ]

(* src/chatwidget/tests/app_server.rs:1403 *)
let live_app_server_strict_review_required_notification_renders_message () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "begin_exec(&mut chat, \"cmd-1\", \"printf 'streamed \
       output\\\\n'\");";
      Act "drain_insert_history(&mut rx);";
      Act "chat.handle_server_notification( \
       ServerNotification::StrictReviewRequired( \
       codex_app_server_protocol::StrictReviewRequiredNotification { \
       thread_id:..." ]

(* src/chatwidget/tests/app_server.rs:1436 *)
let config_warning_during_turn_retains_transcript_details () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.handle_server_notification( \
       ServerNotification::ConfigWarning(ConfigWarningNotification { \
       summary: \"Invalid configuration; using defaults.\".in..." ]

(* src/chatwidget/tests/app_server.rs:1459 *)
let sqlite_recovery_warning_shows_backup_and_metadata_limitations () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_server_notification( \
       ServerNotification::ConfigWarning(ConfigWarningNotification { \
       summary: \"Codex rebuilt its local database\".into(),..." ]

(* src/chatwidget/tests/app_server.rs:1481 *)
let startup_config_warning_is_not_repeated_by_thread () =
  scenario
    [ Setup "let mut warnings = Vec::new();";
      Act "for (local_daemon, managed_daemon) in [(false, false), (true, \
       true), (true, false)] { ... }" ]

(* src/chatwidget/tests/app_server.rs:1553 *)
let live_app_server_file_change_item_started_preserves_changes () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let item = AppServerThreadItemPayload::FileChange { id: \
       \"patch-1\".to_string(), changes: vec![FileUpdateChange { \
       path: \"foo.txt\".to_string(), path_u...";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemStarted(ItemStartedNotification::new \
       ( \"thread-1\".to_string(), \"turn-1\".to_string(), item.c...";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert!(!cells.is_empty(), \"expected patch history to be \
       rendered\");";
      Setup "let transcript = \
       lines_to_single_string(cells.last().expect(\"patch cell\"));";
      Setup "let AppServerThreadItemPayload::FileChange { id, changes, .. } \
       = item else { unreachable!() };";
      Act "chat.replay_thread_item( \
       AppServerThreadItemPayload::FileChange { id, changes, status: \
       AppServerPatchApplyStatus::Completed," ]

(* src/chatwidget/tests/app_server.rs:1601 *)
let live_app_server_command_execution_strips_shell_wrapper () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let script = r#\"python3 -c 'print(\"Hello, world!\")'\"#;";
      Setup "let command = shlex::try_join([\"/bin/zsh\", \"-lc\", \
       script]).expect(\"round-trippable shell wrapper\");";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemStarted(ItemStartedNotification::new \
       ( \"thread-1\".to_string(), \"turn-1\".to_string(), AppSer..." ]

(* src/chatwidget/tests/app_server.rs:1677 *)
let live_app_server_command_output_delta_transcript_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "begin_exec(&mut chat, \"cmd-1\", \"printf \
       'stdout\\\\nstderr\\\\n'\");";
      Act "for delta in [\"stdout\\n\", \"stderr\\n\"] { ... }" ]

(* src/chatwidget/tests/app_server.rs:1728 *)
let live_app_server_sub_agent_activity_renders_once () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let activity = AppServerThreadItemPayload::SubAgentActivity { \
       model: None, reasoning_effort: None, id: \
       \"activity-1\".to_string(), kind: codex_app_se...";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemStarted(ItemStartedNotification::new \
       ( \"thread-1\".to_string(), \"turn-1\".to_string(), activi...";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification: \
       :new( \"thread-1\".to_string(), \"turn-1\".to_string(), ac...";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1);";
      Setup "let rendered = lines_to_single_string(&cells[0]);";
      Check "assert_chatwidget_snapshot!(\"app_server_sub_agent_activity_ \
       renders_once\", rendered);" ]

(* src/chatwidget/tests/app_server.rs:1766 *)
let live_app_server_collab_wait_items_render_history () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let sender_thread_id = \
       ThreadId::from_string(\"019cff70-2599-75e2-af72-b90000000001 \
       \").expect(\"valid thread id\");";
      Setup "let receiver_thread_id = \
       ThreadId::from_string(\"019cff70-2599-75e2-af72-b958ce5dc1cc \
       \").expect(\"valid thread id\");";
      Setup "let other_receiver_thread_id = \
       ThreadId::from_string(\"019cff70-2599-75e2-af72-b96db334332d \
       \").expect(\"valid thread id\");";
      Act "chat.set_collab_agent_metadata( receiver_thread_id, \
       Some(\"Robie\".to_string()), Some(\"explorer\".to_string()), \
       );";
      Act "chat.set_collab_agent_metadata( other_receiver_thread_id, \
       Some(\"Ada\".to_string()), Some(\"reviewer\".to_string()), );";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemStarted(ItemStartedNotification::new \
       ( \"thread-1\".to_string(), \"turn-1\".to_string(), AppSer..." ]

(* src/chatwidget/tests/app_server.rs:1856 *)
let live_app_server_collab_spawn_completed_renders_requested_model_and_effort () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let sender_thread_id = \
       ThreadId::from_string(\"019cff70-2599-75e2-af72-b90000000002 \
       \").expect(\"valid thread id\");";
      Setup "let spawned_thread_id = \
       ThreadId::from_string(\"019cff70-2599-75e2-af72-b91781b41a8e \
       \").expect(\"valid thread id\");";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemStarted(ItemStartedNotification::new \
       ( \"thread-1\".to_string(), \"turn-1\".to_string(), AppSer..." ]

(* src/chatwidget/tests/app_server.rs:1922 *)
let live_app_server_failed_turn_does_not_duplicate_error_history () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_server_notification( \
       ServerNotification::TurnStarted(TurnStartedNotification { \
       thread_id: \"thread-1\".to_string(), turn: AppServerTurn {..." ]

(* src/chatwidget/tests/app_server.rs:1991 *)
let live_app_server_failed_turn_consolidates_streamed_answer () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "while rx.try_recv().is_ok() { ... }";
      Act "handle_agent_message_delta(&mut chat, \"I’ll check the \
       patch.\");";
      Act "chat.flush_answer_stream_with_separator();";
      Act "while rx.try_recv().is_ok() { ... }";
      Act "handle_error( &mut chat, \"stream disconnected before \
       completion\", /*codex_error_info*/ None, );";
      Setup "let mut saw_consolidate = false;";
      Act "while let Ok(event) = rx.try_recv() { ... }";
      Act "if let AppEvent::ConsolidateAgentMessage { ... }";
      Check "assert!( saw_consolidate, \"failed turn should consolidate \
       streamed cells before clearing the stream controller\" );" ]

(* src/chatwidget/tests/app_server.rs:2027 *)
let live_app_server_turn_completion_repairs_dropped_message_deltas () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "while rx.try_recv().is_ok() { ... }";
      Act "handle_agent_message_delta(&mut chat, \"The transport kept \
       this.\\n\");";
      Act "chat.run_commit_tick();";
      Act "while rx.try_recv().is_ok() { ... }";
      Setup "let mut completed_turn = app_server_turn( \"turn-1\", \
       AppServerTurnStatus::Completed, Some(1_000), /*error*/ None, \
       );";
      Act "completed_turn.items_view = \
       codex_app_server_protocol::TurnItemsView::Summary;";
      Act "completed_turn.items = \
       vec![ThreadItem::untimed(AppServerThreadItemPayload::AgentMe \
       ssage { file_environment: None, moderation: None, id: \
       \"msg-1\".to..." ]

(* src/chatwidget/tests/app_server.rs:2099 *)
let live_app_server_interleaved_flush_repairs_mismatched_completion () =
  scenario
    [ Setup "let prefix = \"The transport kept this.\";";
      Setup "let full = \"The transport kept this.\\nAnd dropped this.\";";
      Act "for (completed_item_id, later_delta, completed, expected) in [ \
       (\"msg-1\", \"\", full, full), (\"msg-1\", \"\\nAnd\", full, \
       full), (\"msg-1\", \"\\n\", full, ful..." ]

(* src/chatwidget/tests/app_server.rs:2147 *)
let live_app_server_stream_recovery_restores_previous_status_header () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.handle_server_notification( \
       ServerNotification::TurnStarted(TurnStartedNotification { \
       thread_id: thread_id.to_string(), turn: AppServerTurn {..." ]

(* src/chatwidget/tests/app_server.rs:2272 *)
let live_app_server_errors_render_upstream_message () =
  scenario
    [ Act "for (error, snapshot) in [ ( \
       CodexErr::from(CodexErrorDetails::RateLimitExceeded( \"Please \
       try again in 10s.\".to_string(), )), \"rate_limit_exceeded_...";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "drain_insert_history(&mut rx);";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Act "handle_error( &mut chat, error.to_string(), \
       Some(error.to_codex_protocol_error().into()), );";
      Setup "let lines = drain_insert_history(&mut rx) .into_iter() \
       .flatten() .collect::<Vec<_>>();";
      Check "assert_chatwidget_snapshot!(snapshot, \
       lines_to_single_string(&lines));";
      Check "assert!(!chat.bottom_pane.is_task_running());" ]

(* src/chatwidget/tests/app_server.rs:2305 *)
let live_app_server_server_overloaded_error_renders_error () =
  scenario
    [ Act "for (message, error_info) in [ (\"server overloaded\", \
       CodexErrorInfo::ServerOverloaded), ( \"server overloaded\", \
       CodexErrorInfo::PolicyCapacityUnavai..." ]

(* src/chatwidget/tests/app_server.rs:2367 *)
let live_app_server_cyber_policy_error_renders_dedicated_notice () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_server_notification( \
       ServerNotification::TurnStarted(TurnStartedNotification { \
       thread_id: \"thread-1\".to_string(), turn: AppServerTurn {..." ]

(* src/chatwidget/tests/app_server.rs:2415 *)
let app_server_safety_access_errors_render_dedicated_notice () =
  scenario
    [ Setup "let legacy_message = \"Invalid prompt: we've limited access to \
       this content for safety reasons.\";";
      Setup "let bio_policy_message = \"This content was flagged for \
       possible biological risk.\";";
      Setup "let cases = [ (\"legacy plain message\", \
       legacy_message.to_string()), ( \"legacy JSON message\", \
       json!({ \"error\": { \"message\": legacy_message" ]

(* src/chatwidget/tests/app_server.rs:2458 *)
let live_app_server_model_verification_renders_warning () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_server_notification( \
       ServerNotification::ModelVerification(ModelVerificationNotif \
       ication { thread_id: \"thread-1\".to_string(), turn_id:..." ]

(* src/chatwidget/tests/app_server.rs:2480 *)
let live_app_server_invalid_thread_name_update_is_ignored () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.thread_name = Some(\"original name\".to_string());";
      Act "chat.handle_server_notification( \
       ServerNotification::ThreadNameUpdated( \
       codex_app_server_protocol::ThreadNameUpdatedNotification { \
       thread_id: \"not-..." ]

(* src/chatwidget/tests/app_server.rs:2501 *)
let live_app_server_manual_thread_name_updates_status_surfaces () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = \
       ThreadId::from_string(\"123e4567-e89b-12d3-a456-426614174000 \
       \").expect(\"thread id\");";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.display_thread_name(thread_id, \
       \"review-fix\".to_string());";
      Act "chat.handle_server_notification( \
       ServerNotification::ThreadNameUpdated( \
       codex_app_server_protocol::ThreadNameUpdatedNotification { \
       thread_id: threa..." ]

(* src/chatwidget/tests/app_server.rs:2536 *)
let live_app_server_automatic_thread_name_update_is_silent () =
  scenario
    [ Act "for replay_kind in [ None, Some(ReplayKind::ThreadSnapshot), \
       Some(ReplayKind::ResumeInitialMessages), ] { ... }" ]

(* src/chatwidget/tests/app_server.rs:2571 *)
let live_app_server_manual_thread_name_is_visible_before_notification () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.display_thread_name(thread_id, \"Manual \
       title\".to_string());";
      Check "assert_eq!(chat.thread_name(), Some(\"Manual \
       title\".to_string()));";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Act "chat.handle_server_notification( \
       ServerNotification::ThreadNameUpdated( \
       codex_app_server_protocol::ThreadNameUpdatedNotification { \
       thread_id: threa..." ]

(* src/chatwidget/tests/app_server.rs:2596 *)
let thread_name_suggestion_requires_matching_thread_and_request () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let request_id = uuid::Uuid::new_v4();";
      Act "chat.thread_id = Some(thread_id);";
      Setup "let view = CustomPromptView::new( \"Rename \
       thread\".to_string(), \"Type a name and press \
       Enter\".to_string(), /*initial_text*/ String::new(), \
       /*context..." ]

(* src/chatwidget/tests/app_server.rs:2627 *)
let live_app_server_thread_closed_requests_immediate_exit () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_server_notification( \
       ServerNotification::ThreadClosed(ThreadClosedNotification { \
       thread_id: \"thread-1\".to_string()," ]

(* src/chatwidget/tests/app_server.rs:2641 *)
let permission_discovery_invalidates_on_thread_settings_and_uses_updated_cwd () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.config.explicit_permission_profile_mode = true;";
      Act "for complete in [false, true] { ... }";
      Act "chat.on_permission_profiles_loaded(request_id, \
       Err(\"disconnected\".to_string()));";
      Act "chat.on_thread_settings_updated(thread_settings_for_test(\"g \
       pt-5.2\", thread_id));";
      Act "chat.on_permission_profiles_loaded(request_id, \
       Err(\"stale\".to_string()));";
      Check "assert!(!chat.bottom_pane.has_active_view());";
      Act "while rx.try_recv().is_ok() { ... }";
      Check "assert_eq!(thread_cwd, \
       Some(test_path_buf(\"/tmp/thread-settings\")));" ]

(* src/chatwidget/tests/app_server.rs:2665 *)
let sqlite_log_write_warning_is_visible_in_warnings () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.warning_display_state.startup_complete = true;";
      Act "chat.handle_server_notification( \
       ServerNotification::Warning(WarningNotification { thread_id: \
       None, message: \"Codex couldn't save diagnostic logs t..." ]

let all_scenarios =
  [ thread_settings_for_test ();
    configured_thread_session ();
    session_header_uses_catalog_display_name_without_changing_model ();
    permission_status_follows_the_displayed_thread ();
    session_and_settings_sync_server_provider_id ();
    start_safety_buffering_test_turn ();
    safety_buffering_notification ();
    open_safety_buffering_retry_confirmation ();
    safety_buffering_offers_one_retry_with_app_wording ();
    safety_buffering_retry_confirmation_can_keep_waiting ();
    safety_buffering_retry_confirmation_closes_when_turn_completes ();
    safety_buffering_retry_does_not_enable_daybreak ();
    safety_buffering_does_not_offer_retry_in_side_conversation ();
    safety_buffering_retry_confirmation_closes_when_response_starts ();
    safety_buffering_without_retry_shows_short_app_message ();
    safety_buffering_ignores_hidden_stale_and_historical_updates ();
    tool_suggestion_install_url_is_validated_before_opening ();
    invalid_url_elicitation_is_declined ();
    statusline_workspace_follows_sole_executor_and_legacy_settings ();
    statusline_and_title_abbreviate_only_the_local_workspace ();
    thread_settings_updated_updates_visible_state_without_transcript ();
    thread_settings_updated_during_replay_restores_effort_without_animating ();
    thread_settings_updated_preserves_default_settings_for_plan_mode ();
    collab_spawn_end_shows_requested_model_and_effort ();
    live_app_server_user_message_item_completed_does_not_duplicate_rendered_prompt ();
    live_app_server_user_message_omits_unsupported_media ();
    live_app_server_turn_completed_clears_working_status_after_answer_item ();
    live_app_server_turn_started_sets_feedback_turn_id ();
    live_app_server_warning_notification_renders_message ();
    live_app_server_guardian_warning_notification_renders_message ();
    live_app_server_strict_review_required_notification_renders_message ();
    config_warning_during_turn_retains_transcript_details ();
    sqlite_recovery_warning_shows_backup_and_metadata_limitations ();
    startup_config_warning_is_not_repeated_by_thread ();
    live_app_server_file_change_item_started_preserves_changes ();
    live_app_server_command_execution_strips_shell_wrapper ();
    live_app_server_command_output_delta_transcript_snapshot ();
    live_app_server_sub_agent_activity_renders_once ();
    live_app_server_collab_wait_items_render_history ();
    live_app_server_collab_spawn_completed_renders_requested_model_and_effort ();
    live_app_server_failed_turn_does_not_duplicate_error_history ();
    live_app_server_failed_turn_consolidates_streamed_answer ();
    live_app_server_turn_completion_repairs_dropped_message_deltas ();
    live_app_server_interleaved_flush_repairs_mismatched_completion ();
    live_app_server_stream_recovery_restores_previous_status_header ();
    live_app_server_errors_render_upstream_message ();
    live_app_server_server_overloaded_error_renders_error ();
    live_app_server_cyber_policy_error_renders_dedicated_notice ();
    app_server_safety_access_errors_render_dedicated_notice ();
    live_app_server_model_verification_renders_warning ();
    live_app_server_invalid_thread_name_update_is_ignored ();
    live_app_server_manual_thread_name_updates_status_surfaces ();
    live_app_server_automatic_thread_name_update_is_silent ();
    live_app_server_manual_thread_name_is_visible_before_notification ();
    thread_name_suggestion_requires_matching_thread_and_request ();
    live_app_server_thread_closed_requests_immediate_exit ();
    permission_discovery_invalidates_on_thread_settings_and_uses_updated_cwd ();
    sqlite_log_write_warning_is_visible_in_warnings () ]
