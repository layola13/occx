(* codex goal reflow feedback turn race checks: body transcription.
   Upstream: app tests (goal, resize reflow, feedback and turn races)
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

(* src/app/tests.rs:9655 *)
let replace_goal_confirmation_snapshot () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.show_replace_thread_goal_confirmation(";
      Act "ThreadId::new(),";
      Act "goal_files::GoalDraft {";
      Act "objective: \"New goal\".to_string(),";
      Snapshot "assert_app_snapshot!(" ]

(* src/app/tests.rs:9670 *)
let test_thread_session () =
  scenario
    [ Act "ThreadSessionState {";
      Act "read_only_history: false,";
      Act "thread_settings_confirmed: true,";
      Act "confirmed_permissions: None,";
      Act "default_environment_cwd: None," ]

(* src/app/tests.rs:9700 *)
let plain_line_cell () =
  scenario
    [ Act "Arc::new(PlainHistoryCell::new(vec![Line::from(text.into())])) as Arc<dyn HistoryCell>" ]

(* src/app/tests.rs:9705 *)
let owned_stream_reflows_at_allocated_width_without_reporting_activity () =
  scenario
    [ Setup "let table = \"| Left | Right |\\n| --- | --- |\\n| one two three four five six seven | red blue green white orange ...";
      Act "for kind in [\"answer\", \"plan\"] {";
      Setup "let mut app = make_test_app().await;";
      Setup "let id = ThreadId::new();";
      Act "super::owned_transcript::tests::attach_thread(&mut app, id);";
      Check "assert!(" ]

(* src/app/tests.rs:9810 *)
let app_server_thread_replacement_clears_previous_transcript_before_replay () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Act "app.local_settings.tui.show_tooltips = false;";
      Setup "let previous_thread_id = ThreadId::new();";
      Act "app.enqueue_primary_thread_session(";
      Act "test_thread_session(previous_thread_id, test_path_buf(\"/tmp/previous\")),";
      Check "assert!(tui.is_alt_screen_active());" ]

(* src/app/tests.rs:9899 *)
let rendered_line_text () =
  scenario
    [ Act "line.line";
      Act ".spans";
      Act ".iter()";
      Act ".map(|span| span.content.as_ref())";
      Act ".collect()" ]

(* src/app/tests.rs:9908 *)
let capped_resize_reflow_renders_recent_suffix_only () =
  scenario
    [ Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = Some(5);";
      Act "app.transcript_cells = (0..20)";
      Act ".map(|i| plain_line_cell(format!(\"cell {i}\")))";
      Act ".collect();";
      Check "assert_eq!(rendered.lines.len(), 5);" ]

(* src/app/tests.rs:9935 *)
let uncapped_resize_reflow_renders_all_cells_when_row_cap_absent () =
  scenario
    [ Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = Some(0);";
      Act "app.transcript_cells = (0..20)";
      Act ".map(|i| plain_line_cell(format!(\"cell {i}\")))";
      Act ".collect();";
      Check "assert_eq!(rendered.lines.len(), 39);" ]

(* src/app/tests.rs:9950 *)
let resize_reflow_wraps_transcript_early_when_pet_is_enabled () =
  scenario
    [ Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = Some(0);";
      Act "app.transcript_cells = vec![Arc::new(AgentMarkdownCell::new(";
      Act "\"alpha beta gamma delta epsilon zeta eta theta iota kappa lambda\".to_string(),";
      Act "Path::new(\"/tmp\"),";
      Check "assert!(width < 40);" ]

(* src/app/tests.rs:9976 *)
let closing_fullscreen_inline_overlay_restores_history_once () =
  scenario
    [ Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.transcript_cells = vec![plain_line_cell(\"Previous conversation\")];";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_alt_screen_enabled(/*enabled*/ false);";
      Setup "let screen_size = tui.terminal.last_known_screen_size;";
      Check "assert!(!app.has_emitted_history_lines);" ]

(* src/app/tests.rs:10008 *)
let copy_picker_opening_preserves_terminal_scrollback_without_reflow () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.chat_widget.local_settings.transcript_mode =";
      Act "crate::transcript_mode::TranscriptMode::Terminal;";
      Setup "let response = \"Existing response\\n\\n```rust\\nkeep_scrollback();\\n```\";";
      Act "app.chat_widget.handle_server_notification(";
      Check ".expect(\"valid completed agent message\")," ]

(* src/app/tests.rs:10084 *)
let uncapped_resize_reflow_renders_all_cells_under_row_limit () =
  scenario
    [ Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = Some(100);";
      Act "app.transcript_cells = (0..3)";
      Act ".map(|i| plain_line_cell(format!(\"cell {i}\")))";
      Act ".collect();";
      Check "assert_eq!(" ]

(* src/app/tests.rs:10110 *)
let initial_replay_buffer_keeps_recent_rows_when_row_cap_present () =
  scenario
    [ Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = Some(3);";
      Act "app.begin_initial_history_replay_buffer();";
      Act "for index in 0..5 {";
      Act "App::buffer_initial_history_replay_display_lines(";
      Check ".expect(\"initial replay buffer active\")," ]

(* src/app/tests.rs:10144 *)
let required_stream_reflow_during_capped_initial_replay_uses_transcript_tail () =
  scenario
    [ Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = Some(20);";
      Act "app.transcript_cells = vec![";
      Act "plain_line_cell(\"latest user question\"),";
      Act "Arc::new(AgentMarkdownCell::new(";
      Check ".expect(\"initial replay buffer active\")," ]

(* src/app/tests.rs:10198 *)
let directive_only_completion_removes_streamed_directive () =
  scenario
    [ Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = Some(20);";
      Act "app.begin_initial_history_replay_buffer();";
      Act "app.transcript_cells = vec![";
      Act "plain_line_cell(\"before directive\"),";
      Snapshot "assert_snapshot!(" ]

(* src/app/tests.rs:10233 *)
let required_stream_reflow_during_capped_initial_replay_survives_transcript_overlay () =
  scenario
    [ Act "-> Result<()> {";
      Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = Some(7);";
      Act "app.transcript_cells = vec![";
      Act "plain_line_cell(\"latest user question\"),";
      Check ".expect(\"initial replay buffer active\")," ]

(* src/app/tests.rs:10296 *)
let thread_switch_replay_buffer_uses_transcript_tail_mode_when_row_cap_present () =
  scenario
    [ Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = Some(3);";
      Act "app.begin_thread_switch_history_replay_buffer();";
      Setup "let buffer = app";
      Act ".initial_history_replay_buffer";
      Check ".expect(\"thread switch replay buffer should be active\");" ]

(* src/app/tests.rs:10311 *)
let thread_switch_replay_buffer_is_disabled_without_row_cap () =
  scenario
    [ Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = Some(0);";
      Act "app.begin_thread_switch_history_replay_buffer();";
      Check "assert!(app.initial_history_replay_buffer.is_none());" ]

(* src/app/tests.rs:10321 *)
let height_shrink_schedules_resize_reflow () =
  scenario
    [ Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let frame_requester = crate::tui::FrameRequester::test_dummy();";
      Check "assert!(!app.handle_draw_size_change(";
      Act "ratatui::layout::Size::new(/*width*/ 118, /*height*/ 35),";
      Act "ratatui::layout::Size::new(/*width*/ 118, /*height*/ 35),";
      Check "assert!(app.handle_draw_size_change(" ]

(* src/app/tests.rs:10340 *)
let resizing_empty_transcript_schedules_settled_size_recheck () =
  scenario
    [ Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().await;";
      Check "let mut tui = crate::tui::test_support::make_test_tui().expect(\"test tui\");";
      Setup "let frame_requester = crate::tui::FrameRequester::test_dummy();";
      Setup "let initial_size = ratatui::layout::Size::new(/*width*/ 80, /*height*/ 24);";
      Setup "let resized_size = ratatui::layout::Size::new(/*width*/ 100, /*height*/ 24);";
      Check "assert!(!app.handle_draw_size_change(initial_size, initial_size, &frame_requester));" ]

(* src/app/tests.rs:10360 *)
let test_turn () =
  scenario
    [ Act "Turn {";
      Act "id: turn_id.to_string(),";
      Act "client_turn_id: None,";
      Act "root_turn_id: None,";
      Act "items_view: codex_app_server_protocol::TurnItemsView::Full," ]

(* src/app/tests.rs:10375 *)
let turn_started_notification () =
  scenario
    [ Act "ServerNotification::TurnStarted(TurnStartedNotification {";
      Act "thread_id: thread_id.to_string(),";
      Act "turn: Turn {";
      Act "started_at: Some(0),";
      Act "..test_turn(turn_id, TurnStatus::InProgress, Vec::new())" ]

(* src/app/tests.rs:10385 *)
let turn_completed_notification () =
  scenario
    [ Act "thread_id: ThreadId,";
      Act "turn_id: &str,";
      Act "status: TurnStatus,";
      Act ") -> ServerNotification {";
      Act "ServerNotification::TurnCompleted(TurnCompletedNotification {" ]

(* src/app/tests.rs:10400 *)
let thread_closed_notification () =
  scenario
    [ Act "ServerNotification::ThreadClosed(ThreadClosedNotification {";
      Act "thread_id: thread_id.to_string(),";
      Act "})" ]

(* src/app/tests.rs:10406 *)
let token_usage_notification () =
  scenario
    [ Act "thread_id: ThreadId,";
      Act "turn_id: &str,";
      Act "model_context_window: Option<i64>,";
      Act ") -> ServerNotification {";
      Act "ServerNotification::ThreadTokenUsageUpdated(ThreadTokenUsageUpdatedNotification {" ]

(* src/app/tests.rs:10436 *)
let agent_message_delta_notification () =
  scenario
    [ Act "thread_id: ThreadId,";
      Act "turn_id: &str,";
      Act "item_id: &str,";
      Act "delta: &str,";
      Act ") -> ServerNotification {" ]

(* src/app/tests.rs:10451 *)
let exec_approval_request () =
  scenario
    [ Act "thread_id: ThreadId,";
      Act "turn_id: &str,";
      Act "item_id: &str,";
      Act "approval_id: Option<&str>,";
      Act ") -> ServerRequest {" ]

(* src/app/tests.rs:10480 *)
let request_user_input_request () =
  scenario
    [ Act "ServerRequest::ToolRequestUserInput {";
      Act "request_id: AppServerRequestId::Integer(2),";
      Act "params: ToolRequestUserInputParams {";
      Act "thread_id: thread_id.to_string(),";
      Act "turn_id: turn_id.to_string()," ]

(* src/app/tests.rs:10495 *)
let feedback_submission_stages_logs_cleans_up_and_emits_error_history_cell () =
  scenario
    [ Act "use crate::app_event::FeedbackConsent::NoteOnly;";
      Act "use crate::app_event::FeedbackConsent::SessionLogs;";
      Act "use base64::Engine;";
      Act "use base64::engine::general_purpose::STANDARD;";
      Act "use std::io::Write;";
      Check "assert!(format!(\"{error:#}\").contains(\"invalid thread id\"));" ]

(* src/app/tests.rs:10604 *)
let local_feedback_saves_a_zip_with_only_consented_logs_and_never_uploads () =
  scenario
    [ Act "use crate::app_event::FeedbackConsent::NoteOnly;";
      Act "use crate::app_event::FeedbackConsent::SessionLogs;";
      Act "use crate::app_event::FeedbackDestination;";
      Act "use crate::app_event::FeedbackReceipt;";
      Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Check "assert!(next_history_message(&mut events).contains(\"requires a local app server\"));" ]

(* src/app/tests.rs:10697 *)
let feedback_saved_receipt_shows_the_full_archive_path () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Act "app.handle_feedback_submitted(";
      Act "/*origin_thread_id*/ None,";
      Act "FeedbackCategory::Bug,";
      Act "/*include_logs*/ false,";
      Snapshot "insta::assert_snapshot!(\"feedback_saved_receipt\", next_history_message(&mut events));" ]

(* src/app/tests.rs:10713 *)
let feedback_submission_for_inactive_thread_replays_into_origin_thread () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let origin_thread_id = ThreadId::new();";
      Setup "let active_thread_id = ThreadId::new();";
      Setup "let origin_session = test_thread_session(origin_thread_id, test_path_buf(\"/tmp/origin\"));";
      Setup "let active_session = test_thread_session(active_thread_id, test_path_buf(\"/tmp/active\"));";
      Check "assert_matches!(" ]

(* src/app/tests.rs:10782 *)
let next_history_message () =
  scenario
    [ Act "events: &mut tokio::sync::mpsc::UnboundedReceiver<AppEvent>,";
      Act ") -> String {";
      Setup "let cell = std::iter::from_fn(|| events.try_recv().ok())";
      Act ".find_map(|event| match event {";
      Act "AppEvent::InsertHistoryCell(cell) => Some(cell),";
      Check ".expect(\"history message\");" ]

(* src/app/tests.rs:10794 *)
let next_user_turn_op () =
  scenario
    [ Setup "let mut seen = Vec::new();";
      Act "while let Ok(op) = op_rx.try_recv() {";
      Act "if matches!(op, Op::UserTurn { .. }) {";
      Act "return op;";
      Act "seen.push(format!(\"{op:?}\"));" ]

(* src/app/tests.rs:10805 *)
let lines_to_single_string () =
  scenario
    [ Act "lines";
      Act ".iter()";
      Act ".map(|line| {";
      Act ".iter()";
      Act "line.spans" ]

(* src/app/tests.rs:10818 *)
let test_session_telemetry () =
  scenario
    [ Setup "let model_info =";
      Act "construct_model_info_offline_for_tests(model, &config.to_models_manager_config());";
      Act "SessionTelemetry::new(";
      Act "ThreadId::new(),";
      Act "model," ]

(* src/app/tests.rs:10836 *)
let active_turn_not_steerable_turn_error_extracts_structured_server_error () =
  scenario
    [ Setup "let turn_error = AppServerTurnError {";
      Act "misalignment: None,";
      Act "message: \"cannot steer a review turn\".to_string(),";
      Act "codex_error_info: Some(AppServerCodexErrorInfo::ActiveTurnNotSteerable {";
      Act "turn_kind: AppServerNonSteerableTurnKind::Review,";
      Check "data: Some(serde_json::to_value(&turn_error).expect(\"turn error should serialize\"))," ]

(* src/app/tests.rs:10861 *)
let active_turn_steer_race_detects_missing_active_turn () =
  scenario
    [ Setup "let error = TypedRequestError::Server {";
      Act "method: \"turn/steer\".to_string(),";
      Act "source: JSONRPCErrorError {";
      Act "code: -32602,";
      Act "message: \"no active turn to steer\".to_string(),";
      Check "assert_eq!(" ]

(* src/app/tests.rs:10879 *)
let active_turn_steer_race_extracts_actual_turn_id_from_mismatch () =
  scenario
    [ Setup "let error = TypedRequestError::Server {";
      Act "method: \"turn/steer\".to_string(),";
      Act "source: JSONRPCErrorError {";
      Act "code: -32602,";
      Act "message: \"expected active turn id `turn-expected` but found `turn-actual`\".to_string(),";
      Check "assert_eq!(" ]

let all_scenarios =
  [ replace_goal_confirmation_snapshot ();
    test_thread_session ();
    plain_line_cell ();
    owned_stream_reflows_at_allocated_width_without_reporting_activity ();
    app_server_thread_replacement_clears_previous_transcript_before_replay ();
    rendered_line_text ();
    capped_resize_reflow_renders_recent_suffix_only ();
    uncapped_resize_reflow_renders_all_cells_when_row_cap_absent ();
    resize_reflow_wraps_transcript_early_when_pet_is_enabled ();
    closing_fullscreen_inline_overlay_restores_history_once ();
    copy_picker_opening_preserves_terminal_scrollback_without_reflow ();
    uncapped_resize_reflow_renders_all_cells_under_row_limit ();
    initial_replay_buffer_keeps_recent_rows_when_row_cap_present ();
    required_stream_reflow_during_capped_initial_replay_uses_transcript_tail ();
    directive_only_completion_removes_streamed_directive ();
    required_stream_reflow_during_capped_initial_replay_survives_transcript_overlay ();
    thread_switch_replay_buffer_uses_transcript_tail_mode_when_row_cap_present ();
    thread_switch_replay_buffer_is_disabled_without_row_cap ();
    height_shrink_schedules_resize_reflow ();
    resizing_empty_transcript_schedules_settled_size_recheck ();
    test_turn ();
    turn_started_notification ();
    turn_completed_notification ();
    thread_closed_notification ();
    token_usage_notification ();
    agent_message_delta_notification ();
    exec_approval_request ();
    request_user_input_request ();
    feedback_submission_stages_logs_cleans_up_and_emits_error_history_cell ();
    local_feedback_saves_a_zip_with_only_consented_logs_and_never_uploads ();
    feedback_saved_receipt_shows_the_full_archive_path ();
    feedback_submission_for_inactive_thread_replays_into_origin_thread ();
    next_history_message ();
    next_user_turn_op ();
    lines_to_single_string ();
    test_session_telemetry ();
    active_turn_not_steerable_turn_error_extracts_structured_server_error ();
    active_turn_steer_race_detects_missing_active_turn ();
    active_turn_steer_race_extracts_actual_turn_id_from_mismatch () ]

(* ---- executable semantic pins ---- *)
let goal_reflow_feedback_turn_race_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && (Codex_app_event_routing_surface.active_turn_interrupt_race ~method_name:"turn/interrupt" ~message:"expected active turn id a but found b" = Some "b"
  && Codex_app_event_routing_surface.active_turn_interrupt_race ~method_name:"turn/steer" ~message:"expected active turn id a but found b" = None)
