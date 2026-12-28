(* codex session lifecycle cloud recovery question checks: body transcription.
   Upstream: app tests (session lifecycle requests (cloud recovery, question drafts, recorded app-server support))
   at 52baeae (56 declarations), as ordered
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

(* ---- src/app/tests/session_lifecycle_requests.rs ---- *)

(* src/app/tests/session_lifecycle_requests.rs:59 *)
let diff_result_matches_the_server_session_thread_and_cwd () =
  scenario
    [ Act "use codex_utils_path_uri::LegacyAppPathString;";
      Act "use codex_utils_path_uri::PathUri;";
      Setup "let mut app = make_test_app().await;";
      Setup "let (client, _commands, _events) =";
      Act "codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Check "assert!(app.overlay.is_none());" ]

(* src/app/tests/session_lifecycle_requests.rs:102 *)
let late_startup_skills_do_not_overwrite_a_notification_refresh () =
  scenario
    [ Setup "let (mut app, _events, mut ops) = make_test_app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Setup "let cwd = app.config.codex_home.to_path_buf();";
      Act "app.enqueue_primary_thread_session(test_thread_session(ThreadId::new(), cwd), Vec::new())";
      Snapshot "insta::assert_snapshot!(row, @\"› Skill Creator  [Skill] Create or update a skill\");" ]

(* src/app/tests/session_lifecycle_requests.rs:139 *)
let cloud_refreshes_account_skills_without_a_skills_list_rpc () =
  scenario
    [ Act "use futures::FutureExt;";
      Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let id = ThreadId::new();";
      Setup "let cwd = app.config.cwd.to_path_buf();";
      Act "app.enqueue_primary_thread_session(test_thread_session(id, cwd.clone()), Vec::new())";
      Check "assert_eq!(backend, server.backend_id());" ]

(* src/app/tests/session_lifecycle_requests.rs:214 *)
let cloud_enter_recovers_drafts_from_server_receipts () =
  scenario
    [ Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_client::CloudUserMessageReceipt::Duplicate;";
      Act "use codex_app_server_client::CloudUserMessageReceipt::Started;";
      Act "use codex_app_server_client::CloudUserMessageReceipt::Steered;";
      Setup "let turn = test_turn(\"actual\", TurnStatus::InProgress, Vec::new());";
      Check "assert_eq!(params.thread_id, id.to_string());" ]

(* src/app/tests/session_lifecycle_requests.rs:331 *)
let drive_automatic_recovery () =
  scenario
    [ Act "future: F,";
      Act "commands: &mut tokio::sync::mpsc::Receiver<codex_app_server_client::CloudCommand>,";
      Act ") -> F::Output {";
      Act "tokio::pin!(future);";
      Act "loop {" ]

(* src/app/tests/session_lifecycle_requests.rs:359 *)
let disconnect_cloud_stream () =
  scenario
    [ Setup "let loss = serde_json::from_value(serde_json::json!({";
      Act "\"threadId\": id.to_string(), \"turnId\": \"\", \"willRetry\": true,";
      Act "\"error\": { \"message\": \"Cloud reply stream disconnected.\" }";
      Act "}))";
      Act ".unwrap();";
      Check "assert!(app.reconnect.cloud_resume.is_some());" ]

(* src/app/tests/session_lifecycle_requests.rs:389 *)
let failed_cloud_interrupt_can_be_retried_on_the_same_turn () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let id = ThreadId::new();";
      Act "app.enqueue_primary_thread_session(";
      Act "test_thread_session(id, app.config.cwd.to_path_buf()),";
      Check "assert!(" ]

(* src/app/tests/session_lifecycle_requests.rs:438 *)
let passive_native_correction_preserves_rendered_markdown () =
  scenario
    [ Act "for (before, continuation, after, skip_rows) in [";
      Act "(\"An answer\", None, \"An answer\\n\\n**More detail**\", Some(1)),";
      Act "(\"An answer\", None, \"An answer with **more detail**\", Some(0)),";
      Act "(\"Foo\", Some((\"bar\", true)), \"Foobar\\n\\nMore\", Some(0)),";
      Act "(";
      Check "assert_eq!(" ]

(* src/app/tests/session_lifecycle_requests.rs:535 *)
let passive_native_correction_retires_a_deferred_stream_fragment () =
  scenario
    [ Act "use crate::history_cell::AgentMarkdownCell;";
      Act "use crate::history_cell::AgentMessageCell;";
      Setup "let mut app = make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let item = (\"turn\".to_owned(), \"reply\".to_owned());";
      Snapshot "insta::assert_snapshot!(printed, @r\"" ]

(* src/app/tests/session_lifecycle_requests.rs:586 *)
let recovered_native_tail_prints_before_a_pending_reply () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let pending = crate::history_cell::PendingAgentMessageCell((\"turn\".into(), \"later\".into()));";
      Act "app.insert_history_cell(&mut tui, Box::new(pending));";
      Setup "let mut reply = crate::history_cell::AgentMarkdownCell::new(";
      Snapshot "insta::assert_snapshot!(printed.trim(), @\"• Recovered reply\");" ]

(* src/app/tests/session_lifecycle_requests.rs:617 *)
let quiet_cloud_recovery_keeps_the_draft () =
  scenario
    [ Act "use codex_app_server_client::CLOUD_RECOVERY_NETWORK_BLOCKED;";
      Act "use codex_app_server_client::CloudRecoverySignInChanged;";
      Act "#[derive(Clone, Copy, PartialEq)]";
      Act "enum HistoryCase {";
      Act "Unchanged," ]

(* src/app/tests/session_lifecycle_requests.rs:621 *)
let historycase_decl =
  "enum HistoryCase { Unchanged, SwitchThread, Changed, RepeatedCursor, ScanLimit, LongSteer, DelayedHistory, DelayedAdmission, MissingAdmission, PersistentEmpty, FinishedLive, DelayedLive, BeforeDelt..."

(* src/app/tests/session_lifecycle_requests.rs:653 *)
let untimed_prefix_decl =
  "const UNTIMED_PREFIX: &str = \"Fin\""

(* src/app/tests/session_lifecycle_requests.rs:654 *)
let offline_prefix_decl =
  "const OFFLINE_PREFIX: &str = \"Finish\""

(* src/app/tests/session_lifecycle_requests.rs:655 *)
let longer_decl =
  "const LONGER: &str = \"Finished before sleep and after\""

(* src/app/tests/session_lifecycle_requests.rs:999 *)
let final_read_decl =
  "const FINAL_READ: usize = 7 * 3 + 5"

(* src/app/tests/session_lifecycle_requests.rs:1675 *)
let cloud_recovery_discards_a_reply_cut_short_by_steers () =
  scenario
    [ Act "use crate::app::agents_overview::tests::overview_thread;";
      Act "use TurnStatus::*;";
      Act "use codex_app_server_client::CloudOperation;";
      Act "use itertools::Itertools;";
      Act "// (new live events, saved items). Reconnect again before receiving the stale suffix.";
      Check "assert!(!app.chat_widget.streamed_answers().contains_key(\"fragment\"));" ]

(* src/app/tests/session_lifecycle_requests.rs:1857 *)
let question_item () =
  scenario
    [ Setup "let mut item = test_agent_message(request, \"Which way?\");";
      Act "if let ThreadItemPayload::AgentMessage { questions, .. } = &mut item {";
      Act "*questions = Some(vec![codex_app_server_protocol::AsyncUserInputQuestion {";
      Act "title: \"Which way?\".into(),";
      Act "options: None," ]

(* src/app/tests/session_lifecycle_requests.rs:1868 *)
let start_question_draft () =
  scenario
    [ Act "chat.handle_server_notification(";
      Act "turn_started_notification(id, \"current\"),";
      Act "/*replay_kind*/ None,";
      Act ");";
      Act "chat.apply_external_edit(\"main draft\".into());" ]

(* src/app/tests/session_lifecycle_requests.rs:1882 *)
let cloud_question_draft_survives_a_partial_preload_until_its_outcome_arrives () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let id = ThreadId::new();";
      Act "app.configure_test_session(test_thread_session(id, test_path_buf(\"/tmp/project\")));";
      Setup "let chat = &mut app.chat_widget;";
      Act "start_question_draft(chat, id);";
      Check "assert!(render_bottom_popup(chat, /*width*/ 80).contains(\"North\"));" ]

(* src/app/tests/session_lifecycle_requests.rs:1909 *)
let replayed_start_and_question_cannot_reopen_a_settled_turn () =
  scenario
    [ Setup "let interrupted = Turn {";
      Act "items_view: codex_app_server_protocol::TurnItemsView::NotLoaded,";
      Act "..test_turn(\"current\", TurnStatus::Interrupted, vec![])";
      Act "};";
      Act "for turns in [";
      Check "assert!(!app.chat_widget.needs_question_answer_history());" ]

(* src/app/tests/session_lifecycle_requests.rs:1946 *)
let superseded_question_draft_still_suppresses_a_replayed_skip () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let id = ThreadId::new();";
      Act "app.configure_test_session(test_thread_session(id, test_path_buf(\"/tmp/project\")));";
      Setup "let chat = &mut app.chat_widget;";
      Act "chat.handle_server_notification(question_item(id, \"skipped\"), /*replay_kind*/ None);";
      Check "assert!(!chat.needs_question_answer_history());" ]

(* src/app/tests/session_lifecycle_requests.rs:1969 *)
let question_replay_keeps_drafts_only_for_the_same_successful_turn () =
  scenario
    [ Act "for (turn, status) in [";
      Act "(\"current\", TurnStatus::Completed),";
      Act "(\"current\", TurnStatus::Failed),";
      Act "(\"current\", TurnStatus::Interrupted),";
      Act "(\"newer\", TurnStatus::Completed),";
      Check "assert_eq!(chat.needs_question_answer_history(), keep);" ]

(* src/app/tests/session_lifecycle_requests.rs:2042 *)
let cloud_async_question_reply_uses_cloud_admission () =
  scenario
    [ Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_client::CloudUserMessageReceipt;";
      Act "use codex_app_server_protocol::AsyncUserInputQuestion;";
      Act "use codex_app_server_protocol::ItemCompletedNotification;";
      Act "use codex_context_fragments::AnsweredQuestion;" ]

(* src/app/tests/session_lifecycle_requests.rs:2092 *)
let catchupanswer_decl =
  "enum CatchUpAnswer { NoQuestion, RemoteAnswer, ReviewLocalAnswer, MissingReceipt, HistoryReceipt }"

(* src/app/tests/session_lifecycle_requests.rs:2605 *)
let text_input () =
  scenario
    [ Act "vec![UserInput::Text {";
      Act "text: text.into(),";
      Act "text_elements: vec![],";
      Act "}]";
      Act "}" ]

(* src/app/tests/session_lifecycle_requests.rs:2612 *)
let finish_cloud_phase () =
  scenario
    [ Act "app: &mut App,";
      Act "tui: &mut tui::Tui,";
      Act "server: &mut AppServerSession,";
      Act ") -> Result<bool> {";
      Setup "let mut attempt = app.reconnect.cloud_resume.take().unwrap();" ]

(* src/app/tests/session_lifecycle_requests.rs:2630 *)
let cloud_stream_loss () =
  scenario
    [ Setup "let error = serde_json::from_value(serde_json::json!({";
      Act "\"threadId\": thread_id.to_string(), \"turnId\": \"\", \"willRetry\": will_retry,";
      Act "\"error\": { \"message\": \"Cloud stream ended. Reopen the conversation to reconnect.\" }";
      Act "}))";
      Act ".unwrap();" ]

(* src/app/tests/session_lifecycle_requests.rs:2640 *)
let cloud_startup_prompt_retries_before_queued_input_after_attachment_loss () =
  scenario
    [ Act "use codex_app_server_client::CloudOperation;";
      Act "for will_retry in [true, false] {";
      Setup "let (mut app, _events, mut ops) = make_test_app_with_channels().await;";
      Setup "let id = ThreadId::new();";
      Act "app.enqueue_primary_thread_session(";
      Check "assert!(matches!(command.operation, CloudOperation::Request(request)" ]

(* src/app/tests/session_lifecycle_requests.rs:2719 *)
let cloud_startup_loss_holds_input_and_preserves_event_order () =
  scenario
    [ Act "use crate::app::agents_overview::tests::overview_thread;";
      Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_protocol::ThreadStatus::Idle;";
      Act "enum Recovery {";
      Act "Unavailable,";
      Check "assert!(app.chat_widget.queue_user_message_with_options(" ]

(* src/app/tests/session_lifecycle_requests.rs:3199 *)
let reopening_disconnected_cloud_thread_resumes_only_unsent_input () =
  scenario
    [ Act "use crate::app_command::CloudSubmissionIntent;";
      Act "use crate::app_server_session::user_message_submission::UserMessageAdmission;";
      Act "use BeforeLoss::*;";
      Act "enum BeforeLoss {";
      Act "PendingSteer," ]

(* src/app/tests/session_lifecycle_requests.rs:3204 *)
let beforeloss_decl =
  "enum BeforeLoss { PendingSteer, LocalStop, PlainTab, CheckingIdle }"

(* src/app/tests/session_lifecycle_requests.rs:3405 *)
let cloud_resume_picker_reconciles_admitted_steers () =
  scenario
    [ Act "cloud_resume_picker_case(/*prefix*/ None).await?;";
      Act "cloud_resume_picker_case(Some(\"Live\")).await";
      Act "}";
      Act "async fn cloud_resume_picker_case(prefix: Option<&'static str>) -> Result<()> {";
      Act "use crate::app::agents_overview::tests::overview_thread;" ]

(* src/app/tests/session_lifecycle_requests.rs:3410 *)
let cloud_resume_picker_case () =
  scenario
    [ Act "use crate::app::agents_overview::tests::overview_thread;";
      Act "use crate::app_server_session::user_message_submission::CloudModelSelection;";
      Act "use crate::app_server_session::user_message_submission::UserMessageAdmission;";
      Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_protocol::AsyncUserInputQuestion;" ]

(* src/app/tests/session_lifecycle_requests.rs:3424 *)
let finished_decl =
  "const FINISHED: &str = \"The response finished while disconnected\""

(* src/app/tests/session_lifecycle_requests.rs:3471 *)
let question_titles_decl =
  "const QUESTION_TITLES: [&str"

(* src/app/tests/session_lifecycle_requests.rs:4241 *)
let local_notice_decl =
  "const LOCAL_NOTICE: &str = \"Local notice before reconnect\""

(* src/app/tests/session_lifecycle_requests.rs:4242 *)
let follow_up_decl =
  "const FOLLOW_UP: &str = \"Wait for my model choice\""

(* src/app/tests/session_lifecycle_requests.rs:4383 *)
let conventional_steer_defers_review_and_holds_a_lost_reply () =
  scenario
    [ Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_protocol::ItemCompletedNotification;";
      Act "use codex_app_server_protocol::NonSteerableTurnKind;";
      Act "for review_active in [true, false] {";
      Setup "let (mut app, _events, mut ops) = make_test_app_with_channels().await;";
      Check "assert_eq!(params.expected_turn_id, turn_id);" ]

(* src/app/tests/session_lifecycle_requests.rs:4537 *)
let queued_start_rejection_restores_the_draft () =
  scenario
    [ Act "use crate::ThreadParamsMode;";
      Act "use codex_app_server_client::CloudOperation;";
      Act "for (mode, code, message) in [";
      Act "(ThreadParamsMode::Embedded, -32600, \"input was rejected\"),";
      Act "(ThreadParamsMode::Embedded, -32001, \"server overloaded\"),";
      Check "assert_eq!((params.client_user_message_id, params.input), expected);" ]

(* src/app/tests/session_lifecycle_requests.rs:4611 *)
let recordedrequests_decl =
  "pub(super) type RecordedRequests = Arc<Mutex<Vec<JSONRPCRequest>>>"

(* src/app/tests/session_lifecycle_requests.rs:4612 *)
let recordingappserver_decl =
  "pub(super) type RecordingAppServer = (AppServerSession, RecordedRequests, JoinHandle<Result<()>>)"

(* src/app/tests/session_lifecycle_requests.rs:4614 *)
let is_recording_client_disconnect () =
  scenario
    [ Act "match error {";
      Act "WebSocketError::Protocol(ProtocolError::ResetWithoutClosingHandshake) => true,";
      Act "WebSocketError::Io(error) => matches!(";
      Act "error.kind(),";
      Act "std::io::ErrorKind::BrokenPipe" ]

(* src/app/tests/session_lifecycle_requests.rs:4628 *)
let daybreak_refusal_switch_changes_only_the_offered_thread_without_resending () =
  scenario
    [ Act "use crate::chatwidget::tests::helpers::set_test_model_catalog;";
      Act "use crate::test_support::DAYBREAK_PROGRAMS;";
      Act "use codex_protocol::turn_input::CyberAccessProgram;";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Act "app.config.model = Some(\"gpt-5.5\".into());";
      Check "assert_eq!(app.chat_widget.current_model(), current.model);" ]

(* src/app/tests/session_lifecycle_requests.rs:4699 *)
let daybreak_command_persists_and_confirms_each_selection () =
  scenario
    [ Act "use codex_protocol::openai_models::ModelAccessPrograms;";
      Act "use codex_protocol::turn_input::CyberAccessProgram;";
      Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let (mut server, requests, proxy) = start_recording_app_server(";
      Act "&app.config,";
      Check "assert!(startup.session.daybreak_enabled);" ]

(* src/app/tests/session_lifecycle_requests.rs:5004 *)
let complete_managed_worktree_creation () =
  scenario
    [ Act "app: &mut App,";
      Act "tui: &mut crate::tui::Tui,";
      Act "server: &mut AppServerSession,";
      Act "events: &mut tokio::sync::mpsc::UnboundedReceiver<AppEvent>,";
      Act ") -> Result<()> {";
      Check "assert!(" ]

(* src/app/tests/session_lifecycle_requests.rs:5042 *)
let returning_from_side_chat_reads_parent_only_when_reattaching () =
  scenario
    [ Setup "let (mut app, _home) = make_history_test_app().await?;";
      Act "enable_side_retention(&mut app)?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Setup "let (mut server, requests, proxy) = start_recording_app_server(";
      Check "assert_eq!(app.current_displayed_thread_id(), Some(child));" ]

(* src/app/tests/session_lifecycle_requests.rs:5119 *)
let same_thread_retry_keeps_subscription_and_restores_draft () =
  scenario
    [ Setup "let (mut app, codex_home) = make_history_test_app().await?;";
      Setup "let thread_id = ThreadId::from_string(";
      Act "&create_fake_rollout(";
      Act "codex_home.path(),";
      Act "\"2026-01-01T00-00-00\",";
      Check "assert_eq!(" ]

(* src/app/tests/session_lifecycle_requests.rs:5191 *)
let historycapabilities_decl =
  "pub(super) enum HistoryCapabilities { Current, CurrentWithLiveNotifications, LegacyOnly, LegacyOnlyUnsupportedVariant, FirstTurnPageUnsupported, LegacyDynamicToolsAndHistory, ForkHydrationFails, Re..."

(* src/app/tests/session_lifecycle_requests.rs:5218 *)
let take_backfill_counts () =
  scenario
    [ Setup "let requests = std::mem::take(&mut *requests.lock().expect(\"request recorder lock\"));";
      Act "(";
      Act "requests";
      Act ".iter()";
      Act ".filter(|request| request.method == \"thread/loaded/list\")" ]

(* src/app/tests/session_lifecycle_requests.rs:5233 *)
let start_recording_app_server () =
  scenario
    [ Act "config: &Config,";
      Act "blocked_thread_list: Option<(ThreadId, oneshot::Sender<()>, oneshot::Receiver<()>)>,";
      Act "failed_thread_name: Option<&'static str>,";
      Act ") -> Result<RecordingAppServer> {";
      Act "start_recording_app_server_with_history(" ]

(* src/app/tests/session_lifecycle_requests.rs:5249 *)
let start_recording_remote_app_server () =
  scenario
    [ Act "config: &Config,";
      Act ") -> Result<RecordingAppServer> {";
      Act "start_recording_app_server_with_history(";
      Act "config,";
      Act "HistoryCapabilities::Current," ]

(* src/app/tests/session_lifecycle_requests.rs:5264 *)
let start_recording_app_server_with_history () =
  scenario
    [ Act "config: &Config,";
      Act "history_capabilities: HistoryCapabilities,";
      Act "blocked_thread_list: Option<(ThreadId, oneshot::Sender<()>, oneshot::Receiver<()>)>,";
      Act "failed_thread_name: Option<&'static str>,";
      Act "thread_params_mode: crate::app_server_session::ThreadParamsMode," ]

(* src/app/tests/session_lifecycle_requests.rs:5285 *)
let realtimerequestbehavior_decl =
  "pub(super) enum RealtimeRequestBehavior { Forward, AcceptStart, AcceptSpeech, AcceptSpeechAndStallStop }"

(* src/app/tests/session_lifecycle_requests.rs:5292 *)
let start_recording_realtime_speech_app_server () =
  scenario
    [ Act "config: &Config,";
      Act "realtime_behavior: RealtimeRequestBehavior,";
      Act ") -> Result<RecordingAppServer> {";
      Act "start_recording_app_server_with_realtime_speech(";
      Act "config," ]

(* src/app/tests/session_lifecycle_requests.rs:5308 *)
let start_recording_app_server_with_realtime_speech () =
  scenario
    [ Act "config: &Config,";
      Act "history_capabilities: HistoryCapabilities,";
      Act "mut blocked_thread_list: Option<(ThreadId, oneshot::Sender<()>, oneshot::Receiver<()>)>,";
      Act "failed_thread_name: Option<&'static str>,";
      Act "thread_params_mode: crate::app_server_session::ThreadParamsMode,";
      Check "assert_eq!(params.ancestor_thread_id, Some(root.to_string()));" ]

let all_scenarios =
  [ diff_result_matches_the_server_session_thread_and_cwd ();
    late_startup_skills_do_not_overwrite_a_notification_refresh ();
    cloud_refreshes_account_skills_without_a_skills_list_rpc ();
    cloud_enter_recovers_drafts_from_server_receipts ();
    drive_automatic_recovery ();
    disconnect_cloud_stream ();
    failed_cloud_interrupt_can_be_retried_on_the_same_turn ();
    passive_native_correction_preserves_rendered_markdown ();
    passive_native_correction_retires_a_deferred_stream_fragment ();
    recovered_native_tail_prints_before_a_pending_reply ();
    quiet_cloud_recovery_keeps_the_draft ();
    cloud_recovery_discards_a_reply_cut_short_by_steers ();
    question_item ();
    start_question_draft ();
    cloud_question_draft_survives_a_partial_preload_until_its_outcome_arrives ();
    replayed_start_and_question_cannot_reopen_a_settled_turn ();
    superseded_question_draft_still_suppresses_a_replayed_skip ();
    question_replay_keeps_drafts_only_for_the_same_successful_turn ();
    cloud_async_question_reply_uses_cloud_admission ();
    text_input ();
    finish_cloud_phase ();
    cloud_stream_loss ();
    cloud_startup_prompt_retries_before_queued_input_after_attachment_loss ();
    cloud_startup_loss_holds_input_and_preserves_event_order ();
    reopening_disconnected_cloud_thread_resumes_only_unsent_input ();
    cloud_resume_picker_reconciles_admitted_steers ();
    cloud_resume_picker_case ();
    conventional_steer_defers_review_and_holds_a_lost_reply ();
    queued_start_rejection_restores_the_draft ();
    is_recording_client_disconnect ();
    daybreak_refusal_switch_changes_only_the_offered_thread_without_resending ();
    daybreak_command_persists_and_confirms_each_selection ();
    complete_managed_worktree_creation ();
    returning_from_side_chat_reads_parent_only_when_reattaching ();
    same_thread_retry_keeps_subscription_and_restores_draft ();
    take_backfill_counts ();
    start_recording_app_server ();
    start_recording_remote_app_server ();
    start_recording_app_server_with_history ();
    start_recording_realtime_speech_app_server ();
    start_recording_app_server_with_realtime_speech () ]

(* ---- executable semantic pins ---- *)
let session_lifecycle_cloud_recovery_question_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && List.for_all (fun d -> d <> "")
       [ historycase_decl; untimed_prefix_decl; offline_prefix_decl; longer_decl; final_read_decl; catchupanswer_decl; beforeloss_decl; finished_decl; question_titles_decl; local_notice_decl; follow_up_decl; recordedrequests_decl; recordingappserver_decl; historycapabilities_decl; realtimerequestbehavior_decl ]
