(* codex recap remote resize reply paste safety checks: body transcription.
   Upstream: recap tail, remote control, resize reflow, retained reply, right-click paste and safety buffering tests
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

(* ---- src/app/recap_tests.rs ---- *)

(* src/app/recap_tests.rs:909 *)
let recap_history_cell_preserves_line_breaks_and_optional_next () =
  scenario
    [ Setup "let cell = ThreadRecapHistoryCell::new(\"Finished the \
      parser.\\nTwelve tests pass.\".to_string())";
      Act "\"Run focused tests and check the empty-input \
      case.\".to_string(),";
      Setup "let hyperlink_lines = \
      cell.display_hyperlink_lines(/*width*/ 48);";
      Check "let source = line.source.as_ref().expect(\"recap source\");";
      Check "assert!(";
      Snapshot "insta::assert_snapshot!(\"recap_dimmed\", \
      format!(\"{buffer:?}\"));" ]

(* src/app/recap_tests.rs:964 *)
let track_in_flight_recap () =
  scenario
    [ Setup "let request = RecapRequest {";
      Act "thread_id,";
      Act "request_id: Uuid::new_v4(),";
      Act "trigger: RecapTrigger::Automatic,";
      Setup "let temporary_thread_id = ThreadId::new();" ]

(* src/app/recap_tests.rs:982 *)
let app_with_visible_thread () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.bind_thread_view(Some(thread_id));" ]

(* src/app/recap_tests.rs:989 *)
let generated_recap_is_returned_for_synchronous_insertion () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let mut app = app_with_visible_thread(thread_id).await;";
      Act "request,";
      Act "temporary_thread_id,";
      Act "Ok(serde_json::json!({ \"summary\": \" Continue with \
      focused tests. \", \"next_action\": null }).to_string()),";
      Check ".expect(\"fresh recap\");" ]

(* src/app/recap_tests.rs:1013 *)
let auto_recap_opt_out_discards_results_without_retrying () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let mut app = app_with_visible_thread(thread_id).await;";
      Act "Ok(serde_json::json!({ \"summary\": \"obsolete\", \
      \"next_action\": null }).to_string()),";
      Act "Err(\"temporary failure\".to_string()),";
      Act "app.local_settings.tui.auto_recap = false;";
      Check "assert!(" ]

(* src/app/recap_tests.rs:1034 *)
let obsolete_recap_result_does_not_clear_the_current_request () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let mut app = app_with_visible_thread(thread_id).await;";
      Act "RecapRequest {";
      Act "request_id: Uuid::new_v4(),";
      Act "temporary_thread_id,";
      Check "assert!(cell.is_none());" ]

(* src/app/recap_tests.rs:1054 *)
let manual_recap_snapshot_can_arrive_after_the_turn_finishes () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let mut app = app_with_visible_thread(thread_id).await;";
      Act "request.trigger = RecapTrigger::Manual;";
      Act "app.recap.in_flight_trigger = Some(request.trigger);";
      Act "app.recap";
      Check "assert!(" ]

(* src/app/recap_tests.rs:1074 *)
let newer_terminal_turn_invalidates_generated_recap () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let mut app = app_with_visible_thread(thread_id).await;";
      Act "app.recap";
      Act "request,";
      Act "temporary_thread_id,";
      Check "assert!(cell.is_none());" ]

(* src/app/recap_tests.rs:1096 *)
let manual_recap_failure_does_not_schedule_retry () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let mut app = app_with_visible_thread(thread_id).await;";
      Act "request.trigger = RecapTrigger::Manual;";
      Act "app.recap.in_flight_trigger = Some(RecapTrigger::Manual);";
      Act "app.transcript_cells";
      Check "assert!(" ]

(* src/app/recap_tests.rs:1129 *)
let recap_failure_retries_once_for_the_same_turn_revision () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let mut app = app_with_visible_thread(thread_id).await;";
      Act "app.app_event_tx = AppEventSender::new(event_tx);";
      Check "assert!(";
      Act "app.handle_generated_recap(";
      Act "request," ]

(* ---- src/app/remote_control_tests.rs ---- *)

(* src/app/remote_control_tests.rs:13 *)
let rc_requests_durable_changes_and_manual_pairing () =
  scenario
    [ Setup "let (client, mut commands, _events) = \
      CloudClient::channel(/*capacity*/ 3);";
      Setup "let session = AppServerSession::new(";
      Act "BackendId::new(),";
      Act "AppServerClient::Cloud(client),";
      Act "ThreadParamsMode::Cloud,";
      Check "panic!(\"expected request\")" ]

(* src/app/remote_control_tests.rs:50 *)
let rc_menu_snapshot () =
  scenario
    [ Setup "let (mut chat, _, _, _) = \
      make_chatwidget_manual_with_sender().await;";
      Setup "let mut views = Vec::new();";
      Act "None,";
      Act "Some((RemoteControlConnectionStatus::Disabled, Some(false))),";
      Act "Some((RemoteControlConnectionStatus::Connected, Some(true))),";
      Snapshot "insta::assert_snapshot!(\"rc_menu\", views.join(\"\\n\\n\"));" ]

(* src/app/remote_control_tests.rs:77 *)
let rc_from_cloud_uses_only_the_parked_local_daemon () =
  scenario
    [ Act "use super::super::backend_sessions::BackendSessions;";
      Act "use super::super::test_support::make_test_app;";
      Act "use crate::AppServerTarget;";
      Setup "let mut app = make_test_app().await;";
      Setup "let (cloud, _cloud_commands, _cloud_events) = \
      CloudClient::channel(/*capacity*/ 2);";
      Check "assert!(local_daemon(&app, &backends).is_none());" ]

(* src/app/remote_control_tests.rs:127 *)
let stalled_mutation_reports_unknown_outcome () =
  scenario
    [ Setup "let result = bounded(Action::Disable, \
      std::future::pending()).await;";
      Act "assert_matches::assert_matches!(result, \
      Outcome::Error(message) if message.contains(\"outcome is \
      unknown\"));" ]

(* ---- src/app/resize_reflow_tests.rs ---- *)

(* src/app/resize_reflow_tests.rs:6 *)
let plain_history_cells () =
  scenario
    [ Act "(0..count)";
      Act "Arc::new(PlainHistoryCell::new(vec![Line::from(format!(";
      Act "\"cell {index}\"" ]

(* src/app/resize_reflow_tests.rs:16 *)
let rendered_line_text () =
  scenario
    [ Act "line.line" ]

(* src/app/resize_reflow_tests.rs:25 *)
let resize_reflow_preserves_configured_scrollback_beyond_the_visible_viewport () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = \
      Some(32);";
      Act "app.transcript_cells = plain_history_cells(/*count*/ 64);";
      Setup "let screen_size = Size::new(/*width*/ 80, /*height*/ 24);";
      Act "screen_size.width,";
      Check "assert_eq!(app.resize_reflow_max_rows(), Some(32));" ]

(* src/app/resize_reflow_tests.rs:53 *)
let initial_resume_replay_retains_scrollback_beyond_the_visible_viewport () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = \
      Some(32);";
      Setup "let screen_size = Size::new(/*width*/ 80, /*height*/ 24);";
      Act "app.update_visible_history_rows(screen_size);";
      Check ".expect(\"visible history row budget\");";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/resize_reflow_tests.rs:103 *)
let resize_reflow_preserves_configured_scrollback_when_the_terminal_height_changes () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = \
      Some(48);";
      Act "app.transcript_cells = plain_history_cells(/*count*/ 64);";
      Act "app.update_visible_history_rows(Size::new(/*width*/ 80, \
      /*height*/ 24));";
      Setup "let smaller = \
      app.render_transcript_lines_for_reflow(/*width*/ 80);";
      Check "assert_eq!(smaller.lines.len(), 48);" ]

(* src/app/resize_reflow_tests.rs:134 *)
let resize_reflow_preserves_explicitly_unlimited_history () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = \
      Some(0);";
      Act "app.transcript_cells = plain_history_cells(/*count*/ 20);";
      Act "app.update_visible_history_rows(Size::new(/*width*/ 80, \
      /*height*/ 24));";
      Setup "let rendered = \
      app.render_transcript_lines_for_reflow(/*width*/ 80);";
      Check "assert_eq!(app.resize_reflow_max_rows(), None);" ]

(* src/app/resize_reflow_tests.rs:155 *)
let capped_resize_reflow_prepends_transcript_notice_without_changing_transcript () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = \
      Some(8);";
      Act "app.transcript_cells = plain_history_cells(/*count*/ 12);";
      Setup "let rendered = \
      app.render_transcript_lines_for_reflow(/*width*/ 80);";
      Check "assert_eq!(rendered.lines.len(), 8);";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/resize_reflow_tests.rs:185 *)
let capped_resize_reflow_counts_wrapped_notice_rows () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = \
      Some(8);";
      Act "app.transcript_cells = plain_history_cells(/*count*/ 12);";
      Setup "let rendered = \
      app.render_transcript_lines_for_reflow(/*width*/ 28);";
      Check "assert_eq!(rendered.lines.len(), 8);";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/resize_reflow_tests.rs:214 *)
let one_row_history_cap_preserves_conversation_instead_of_notice () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = \
      Some(1);";
      Act "app.scrollback_has_older_history = true;";
      Act "app.transcript_cells = plain_history_cells(/*count*/ 2);";
      Setup "let rendered = \
      app.render_transcript_lines_for_reflow(/*width*/ 80);";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/resize_reflow_tests.rs:235 *)
let paginated_resize_reflow_prepends_transcript_notice_for_unloaded_history () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = \
      Some(32);";
      Act "app.scrollback_has_older_history = true;";
      Act "app.transcript_cells = plain_history_cells(/*count*/ 2);";
      Setup "let rendered = \
      app.render_transcript_lines_for_reflow(/*width*/ 80);";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/resize_reflow_tests.rs:260 *)
let scrollback_refill_only_loads_older_pages_for_an_underfilled_row_cap () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = \
      Some(32);";
      Act "app.scrollback_has_older_history = true;";
      Check "assert!(app.scrollback_history_needs_top_up(/*rendered_rows*/ \
      31));";
      Check "assert!(!app.scrollback_history_needs_top_up(/*rendered_rows*/ \
      32));";
      Act "app.scrollback_has_older_history = false;" ]

(* ---- src/app/retained_reply_tests.rs ---- *)

(* src/app/retained_reply_tests.rs:78 *)
let patch_request () =
  scenario
    [ Act "ServerRequest::FileChangeRequestApproval {";
      Act "request_id: AppServerRequestId::Integer(7),";
      Act "params: FileChangeRequestApprovalParams {" ]

(* src/app/retained_reply_tests.rs:92 *)
let command_request () =
  scenario
    [ Act "ServerRequest::CommandExecutionRequestApproval {";
      Act "request_id: AppServerRequestId::Integer(7),";
      Act "params: CommandExecutionRequestApprovalParams {" ]

(* src/app/retained_reply_tests.rs:117 *)
let direct_and_buffered_colliding_ids_reply_on_their_origin () =
  scenario
    [ Setup "let (mut app, _events, _ops) = \
      crate::app::tests::make_test_app_with_channels().await;";
      Setup "let (command_server, mut command_replies, command_task) = \
      connection().await?;";
      Act "app.bind_task_root(command_thread);";
      Act "app.bind_thread_view(Some(command_thread));";
      Act "app.ensure_thread_channel(command_thread);";
      Check "assert_eq!(" ]

(* src/app/retained_reply_tests.rs:190 *)
let closed_origin_consumes_reply_without_falling_through () =
  scenario
    [ Setup "let (mut app, _events, _ops) = \
      crate::app::tests::make_test_app_with_channels().await;";
      Setup "let (original, _replies, task) = connection().await?;";
      Act "app.threads";
      Act "app.enqueue_thread_request(thread, request.request).await?;";
      Act "original.shutdown().await?;";
      Check "assert!(" ]

(* src/app/retained_reply_tests.rs:224 *)
let only_the_live_question_gets_a_reply_and_history () =
  scenario
    [ Setup "let (mut app, _tui, mut events) = \
      crate::app::tests::make_routed_test_app().await?;";
      Setup "let (server, mut replies, task) = connection().await?;";
      Act "app.bind_thread_view(Some(thread));";
      Act "\"same-item\".into(),";
      Act "history_cell::McpInvocation {";
      Check "assert!(" ]

(* ---- src/app/right_click_paste_tests.rs ---- *)

(* src/app/right_click_paste_tests.rs:6 *)
let policy_preserves_explicit_modes_and_terminal_ownership () =
  scenario
    [ Act "use PasteOwner::Application;";
      Act "use PasteOwner::Unknown;";
      Setup "const SSH_UNAVAILABLE: &str = \"Unavailable over SSH; use \
      your terminal's paste command\";";
      Setup "const VSCODE_UNAVAILABLE: &str = \"VS Code handles \
      pasting; use its terminal paste command\";";
      Act "\"Auto cannot identify this WSL terminal; use On or your \
      terminal's paste command\";";
      Check "assert_eq!(" ]

(* src/app/right_click_paste_tests.rs:10 *)
let ssh_unavailable_const =
  "const SSH_UNAVAILABLE: &str = \"Unavailable over SSH"

(* src/app/right_click_paste_tests.rs:11 *)
let vscode_unavailable_const =
  "const VSCODE_UNAVAILABLE: &str = \"VS Code handles pasting"

(* src/app/right_click_paste_tests.rs:12 *)
let wsl_auto_unavailable_const =
  "const WSL_AUTO_UNAVAILABLE: &str = \"Auto cannot identify \
      this WSL terminal"

(* src/app/right_click_paste_tests.rs:14 *)
let inline_unavailable_const =
  "const INLINE_UNAVAILABLE: &str = \"Unavailable in inline mode"

(* src/app/right_click_paste_tests.rs:74 *)
let pending_primary_paste_survives_release_but_not_other_input () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "for (kind, keep) in [";
      Act "(MouseEventKind::Up(MouseButton::Middle), true),";
      Act "(MouseEventKind::Moved, true),";
      Act "(MouseEventKind::Down(MouseButton::Middle), true),";
      Check "assert_eq!(app.pending_right_click_paste.is_some(), keep);" ]

(* src/app/right_click_paste_tests.rs:109 *)
let keyboard_guide_modifier_preserves_pending_right_click_paste () =
  scenario
    [ Act "use crate::clipboard_copy::CopyFormat;";
      Act "use crate::clipboard_copy::CopyStatus;";
      Act "use crossterm::event::ModifierKeyCode;";
      Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Check "assert!(app.shortcut_guide_owns_input(&tui));" ]

(* ---- src/app/safety_buffering_tests.rs ---- *)

(* src/app/safety_buffering_tests.rs:20 *)
let retry_rejects_a_stale_or_in_progress_turn () =
  scenario
    [ Setup "let stale = vec![";
      Act "turn(\"turn-1\", TurnStatus::Interrupted),";
      Act "turn(\"turn-2\", TurnStatus::InProgress),";
      Setup "let in_progress = vec![turn(\"turn-1\", \
      TurnStatus::InProgress)];";
      Act "turn(\"turn-1\", TurnStatus::InProgress),";
      Check "assert!(safety_retry_fork_point(&stale, \"turn-1\").is_err());" ]

(* src/app/safety_buffering_tests.rs:38 *)
let retry_accepts_a_targeted_latest_turn_and_its_completed_predecessor () =
  scenario
    [ Setup "let turns = vec![";
      Act "turn(\"turn-1\", TurnStatus::Completed),";
      Act "turn(\"turn-2\", TurnStatus::Interrupted),";
      Check "assert!(safety_retry_fork_point(&turns, \"turn-2\").is_ok());";
      Check "assert!(safety_retry_fork_point(&turns[1..], \
      \"turn-2\").is_ok());" ]

let all_scenarios =
  [ recap_history_cell_preserves_line_breaks_and_optional_next ();
    track_in_flight_recap ();
    app_with_visible_thread ();
    generated_recap_is_returned_for_synchronous_insertion ();
    auto_recap_opt_out_discards_results_without_retrying ();
    obsolete_recap_result_does_not_clear_the_current_request ();
    manual_recap_snapshot_can_arrive_after_the_turn_finishes ();
    newer_terminal_turn_invalidates_generated_recap ();
    manual_recap_failure_does_not_schedule_retry ();
    recap_failure_retries_once_for_the_same_turn_revision ();
    rc_requests_durable_changes_and_manual_pairing ();
    rc_menu_snapshot ();
    rc_from_cloud_uses_only_the_parked_local_daemon ();
    stalled_mutation_reports_unknown_outcome ();
    plain_history_cells ();
    rendered_line_text ();
    resize_reflow_preserves_configured_scrollback_beyond_the_visible_viewport ();
    initial_resume_replay_retains_scrollback_beyond_the_visible_viewport ();
    resize_reflow_preserves_configured_scrollback_when_the_terminal_height_changes ();
    resize_reflow_preserves_explicitly_unlimited_history ();
    capped_resize_reflow_prepends_transcript_notice_without_changing_transcript ();
    capped_resize_reflow_counts_wrapped_notice_rows ();
    one_row_history_cap_preserves_conversation_instead_of_notice ();
    paginated_resize_reflow_prepends_transcript_notice_for_unloaded_history ();
    scrollback_refill_only_loads_older_pages_for_an_underfilled_row_cap ();
    patch_request ();
    command_request ();
    direct_and_buffered_colliding_ids_reply_on_their_origin ();
    closed_origin_consumes_reply_without_falling_through ();
    only_the_live_question_gets_a_reply_and_history ();
    policy_preserves_explicit_modes_and_terminal_ownership ();
    pending_primary_paste_survives_release_but_not_other_input ();
    keyboard_guide_modifier_preserves_pending_right_click_paste ();
    retry_rejects_a_stale_or_in_progress_turn ();
    retry_accepts_a_targeted_latest_turn_and_its_completed_predecessor () ]

(* ---- executable semantic pins ---- *)
let recap_remote_resize_reply_paste_safety_pin =
  let module P = Codex_analytics_agent_panels in
  P.right_click_paste_status ~mode:"Off"
    ~transcript_owned:false ~ssh:true ~wsl:true
    ~owner:(`Terminal "x") ~android:false
    ~platform_default:false
  = Ok false
  && P.right_click_paste_status ~mode:"On"
       ~transcript_owned:true ~ssh:true ~wsl:false
       ~owner:`Application ~android:false
       ~platform_default:true
     = Error P.paste_unavailable_ssh
  && P.right_click_paste_status ~mode:"Auto"
       ~transcript_owned:true ~ssh:false ~wsl:true
       ~owner:`Unknown ~android:false
       ~platform_default:true
     = Error P.paste_unavailable_wsl_auto
  && P.right_click_paste_status ~mode:"Auto"
       ~transcript_owned:true ~ssh:false ~wsl:false
       ~owner:`Application ~android:false
       ~platform_default:false
     = Ok false
