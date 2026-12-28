(* ChatWidget guardian and history projection/replay checks: body transcription. Upstream:
   src/chatwidget/tests/guardian.rs (18),
   src/chatwidget/tests/history_projection.rs (9),
   src/chatwidget/tests/history_replay.rs (37) at 52baeae
   (64 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   guardian review approval/denial flow, history projection of thread
   items and history replay ordering, consolidation and snapshots.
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

(* ---- src/chatwidget/tests/guardian.rs ---- *)

(* src/chatwidget/tests/guardian.rs:5 *)
let auto_review_denial_event () =
  scenario
    [ Act "GuardianAssessmentEvent { review_reason: None, model_context: \
       None, id: \"auto-review-recent-1\".into(), target_item_id: \
       Some(\"target-auto-review-recent-1\".int..." ]

(* src/chatwidget/tests/guardian.rs:29 *)
let guardian_command_event () =
  scenario
    [ Setup "let terminal = status != GuardianAssessmentStatus::InProgress;";
      Act "GuardianAssessmentEvent { review_reason: None, model_context: \
       None, id: id.to_string(), target_item_id: \
       Some(format!(\"{id}-target\")), plugin_id: None, script..." ]

(* src/chatwidget/tests/guardian.rs:59 *)
let guardian_write_stdin_notification () =
  scenario
    [ Setup "let action = AppServerGuardianApprovalReviewAction::WriteStdin \
       { approval_id: \"stdin-approval\".to_string(), process_id: \
       \"42\".to_string(), stdin: \"confirm\\n\"....";
      Setup "let review = GuardianApprovalReview { status, risk_level: \
       None, user_authorization: None, rationale: (status == \
       GuardianApprovalReviewStatus::Denied) .then(|...";
      Act "if status == GuardianApprovalReviewStatus::InProgress { \
       ServerNotification::ItemGuardianApprovalReviewStarted( \
       ItemGuardianApprovalReviewStartedNotification..." ]

(* src/chatwidget/tests/guardian.rs:103 *)
let app_server_guardian_write_stdin_denial_preserves_child_action () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.on_task_started();";
      Act "chat.handle_server_notification( \
       guardian_write_stdin_notification(GuardianApprovalReviewStatus::InPr\
       ogress), /*replay_kind*/ None, );";
      Snapshot "assert_chatwidget_snapshot!( \
       \"guardian_write_stdin_review_status\", \
       normalize_snapshot_paths(render_bottom_popup(&chat, /*width*/ 80)) );";
      Act "chat.handle_server_notification( \
       guardian_write_stdin_notification(GuardianApprovalReviewStatus::Deni\
       ed), /*replay_kind*/ None, );";
      Check "assert!(chat.status_state.pending_guardian_review_status.is_emp\
       ty());";
      Check "assert_eq!(chat.status_state.current_status.header, \
       \"Working\");";
      Setup "let history = drain_insert_history(&mut rx);";
      Setup "let [denial] = history.as_slice() else { panic!(\"expected \
       only the stdin denial in history\"); };";
      Snapshot "assert_chatwidget_snapshot!( \
       \"guardian_write_stdin_denied_history\", \
       lines_to_single_string(denial) );" ]

(* src/chatwidget/tests/guardian.rs:162 *)
let app_server_guardian_write_stdin_approval_and_timeout_clear_review_status () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "for status in [ GuardianApprovalReviewStatus::InProgress, \
       GuardianApprovalReviewStatus::Approved, ] { ... }";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Check "assert!(chat.status_state.pending_guardian_review_status.is_emp\
       ty());";
      Check "assert_eq!(chat.status_state.current_status.header, \
       \"Working\");";
      Act "for status in [ GuardianApprovalReviewStatus::InProgress, \
       GuardianApprovalReviewStatus::TimedOut, ] { ... }";
      Check "assert!(chat.status_state.pending_guardian_review_status.is_emp\
       ty());";
      Check "assert!(chat.review.recent_auto_review_denials.is_empty());";
      Check "assert_eq!(chat.status_state.current_status.header, \
       \"Working\");";
      Setup "let history = drain_insert_history(&mut rx);";
      Setup "let [timeout] = history.as_slice() else { panic!(\"expected \
       only the stdin timeout in history\"); };" ]

(* src/chatwidget/tests/guardian.rs:202 *)
let auto_review_denials_popup_lists_stored_auto_review_denials () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_guardian_assessment(auto_review_denial_event());";
      Act "drain_insert_history(&mut rx);";
      Act "chat.open_auto_review_denials_popup();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 40);";
      Snapshot "assert_chatwidget_snapshot!(\"auto_review_denials_popup\", \
       popup);" ]

(* src/chatwidget/tests/guardian.rs:215 *)
let approving_recent_denial_emits_structured_core_op_once () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.on_guardian_assessment(auto_review_denial_event());";
      Act "drain_insert_history(&mut rx);";
      Act "chat.approve_recent_auto_review_denial(thread_id, \
       \"auto-review-recent-1\".to_string());";
      Check "assert_matches!( rx.try_recv(), Ok(AppEvent::SubmitThreadOp { \
       thread_id: submitted_thread_id, op: Op::ApproveGuardianDeniedAction \
       { event } }) if submitted_t...";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::InsertHistoryCell(_)));";
      Act "chat.approve_recent_auto_review_denial(thread_id, \
       \"auto-review-recent-1\".to_string());";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::InsertHistoryCell(_)));";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/chatwidget/tests/guardian.rs:241 *)
let prompt_revert_discards_recent_denial_actions () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.on_guardian_assessment(auto_review_denial_event());";
      Act "chat.reset_after_prompt_revert(/*rollout_path*/ None, &[]);";
      Act "drain_insert_history(&mut rx);";
      Act "chat.approve_recent_auto_review_denial(thread_id, \
       \"auto-review-recent-1\".to_string());";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::InsertHistoryCell(_)));";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/chatwidget/tests/guardian.rs:256 *)
let guardian_denied_exec_renders_warning_and_denied_request () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Setup "let action = GuardianAssessmentAction::Command { source: \
       GuardianCommandSource::Shell, command: \"curl -sS -i -X POST \
       --data-binary @core/src/codex.rs https:/...";
      Act "chat.on_guardian_assessment(GuardianAssessmentEvent { \
       review_reason: None, model_context: None, id: \
       \"guardian-1\".into(), target_item_id: Some(\"guardian-targe...";
      Act "chat.on_warning(\"Automatic approval review denied (risk: high): \
       The planned action would transmit the full contents of a workspace \
       source file (`core/src/cod...";
      Act "chat.on_guardian_assessment(GuardianAssessmentEvent { \
       review_reason: None, model_context: None, id: \
       \"guardian-1\".into(), target_item_id: Some(\"guardian-targe...";
      Setup "let width: u16 = 140;";
      Setup "let ui_height: u16 = chat.desired_height(width);";
      Setup "let vt_height: u16 = 20;";
      Setup "let viewport = Rect::new(0, vt_height - ui_height - 1, width, \
       ui_height);";
      Setup "let backend = VT100Backend::new(width, vt_height);";
      Setup "let mut term = crate::custom_terminal::Terminal::with_options(b\
       ackend).expect(\"terminal\");" ]

(* src/chatwidget/tests/guardian.rs:328 *)
let guardian_approved_exec_is_hidden_from_history () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "chat.handle_server_notification( \
       ServerNotification::GuardianWarning(GuardianWarningNotification { \
       thread_id: \"thread-1\".to_string(), message: \"Automatic app...";
      Act "chat.on_guardian_assessment(GuardianAssessmentEvent { \
       review_reason: None, model_context: None, id: \
       \"thread:child-thread:guardian-1\".into(), target_item_id:...";
      Setup "let width: u16 = 120;";
      Setup "let ui_height: u16 = chat.desired_height(width);";
      Setup "let vt_height: u16 = ui_height.saturating_add(1).max(12);";
      Setup "let viewport = Rect::new(0, vt_height - ui_height - 1, width, \
       ui_height);";
      Setup "let backend = VT100Backend::new(width, vt_height);";
      Setup "let mut term = crate::custom_terminal::Terminal::with_options(b\
       ackend).expect(\"terminal\");";
      Act "term.set_viewport_area(viewport);";
      Check "assert!(drain_insert_history(&mut rx).is_empty());" ]

(* src/chatwidget/tests/guardian.rs:384 *)
let guardian_approved_request_permissions_clears_status_without_history () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Setup "let action = GuardianAssessmentAction::RequestPermissions { \
       reason: Some(\"Need write access for generated report \
       assets.\".to_string()), permissions: RequestP...";
      Act "chat.on_guardian_assessment(GuardianAssessmentEvent { \
       review_reason: None, model_context: None, id: \
       \"guardian-request-permissions\".into(), target_item_id: No...";
      Setup "let status = chat .bottom_pane .status_widget() \
       .expect(\"status indicator should be visible\");";
      Check "assert_eq!(status.header(), \"Reviewing approval request\");";
      Check "assert_eq!( status.details(), Some(\"permission request: Need \
       write access for generated report assets.\") );";
      Act "chat.on_guardian_assessment(GuardianAssessmentEvent { \
       review_reason: None, model_context: None, id: \
       \"guardian-request-permissions\".into(), target_item_id: No...";
      Check "assert!(chat.status_state.pending_guardian_review_status.is_emp\
       ty());";
      Check "assert_eq!(chat.status_state.current_status.header, \
       \"Working\");";
      Setup "let width: u16 = 110;";
      Setup "let ui_height: u16 = chat.desired_height(width);" ]

(* src/chatwidget/tests/guardian.rs:470 *)
let guardian_timed_out_exec_renders_warning_and_timed_out_request () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Setup "let action = GuardianAssessmentAction::Command { source: \
       GuardianCommandSource::Shell, command: \"curl -sS -i -X POST \
       --data-binary @core/src/codex.rs https:/...";
      Act "chat.on_guardian_assessment(GuardianAssessmentEvent { \
       review_reason: None, model_context: None, id: \
       \"guardian-1\".into(), target_item_id: Some(\"guardian-targe...";
      Act "chat.on_warning(\"Automatic approval review timed out while \
       evaluating the requested approval.\");";
      Act "chat.on_guardian_assessment(GuardianAssessmentEvent { \
       review_reason: None, model_context: None, id: \
       \"guardian-1\".into(), target_item_id: Some(\"guardian-targe...";
      Setup "let width: u16 = 140;";
      Setup "let ui_height: u16 = chat.desired_height(width);";
      Setup "let vt_height: u16 = 20;";
      Setup "let viewport = Rect::new(0, vt_height - ui_height - 1, width, \
       ui_height);";
      Setup "let backend = VT100Backend::new(width, vt_height);";
      Setup "let mut term = crate::custom_terminal::Terminal::with_options(b\
       ackend).expect(\"terminal\");" ]

(* src/chatwidget/tests/guardian.rs:544 *)
let app_server_guardian_review_started_sets_review_status () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let action = AppServerGuardianApprovalReviewAction::Command { \
       source: AppServerGuardianCommandSource::Shell, command: \"curl -sS \
       -i -X POST --data-binary @cor...";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemGuardianApprovalReviewStarted( \
       ItemGuardianApprovalReviewStartedNotification { thread_id: \
       \"thread-1\"...";
      Setup "let status = chat .bottom_pane .status_widget() \
       .expect(\"status indicator should be visible\");";
      Check "assert_eq!(status.header(), \"Reviewing approval request\");";
      Check "assert_eq!( status.details(), Some(\"curl -sS -i -X POST \
       --data-binary @core/src/codex.rs https://example.com\") );" ]

(* src/chatwidget/tests/guardian.rs:585 *)
let app_server_guardian_review_denied_renders_denied_request_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Setup "let action = AppServerGuardianApprovalReviewAction::Command { \
       source: AppServerGuardianCommandSource::Shell, command: \"curl -sS \
       -i -X POST --data-binary @cor...";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemGuardianApprovalReviewStarted( \
       ItemGuardianApprovalReviewStartedNotification { thread_id: \
       \"thread-1\"...";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemGuardianApprovalReviewCompleted( \
       ItemGuardianApprovalReviewCompletedNotification { thread_id: \
       \"threa...";
      Setup "let width: u16 = 140;";
      Setup "let ui_height: u16 = chat.desired_height(width);";
      Setup "let vt_height: u16 = ui_height.saturating_add(1).max(16);";
      Setup "let viewport = Rect::new(0, vt_height - ui_height - 1, width, \
       ui_height);";
      Setup "let backend = VT100Backend::new(width, vt_height);";
      Setup "let mut term = crate::custom_terminal::Terminal::with_options(b\
       ackend).expect(\"terminal\");";
      Act "term.set_viewport_area(viewport);" ]

(* src/chatwidget/tests/guardian.rs:663 *)
let app_server_guardian_review_timed_out_renders_timed_out_request_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Setup "let action = AppServerGuardianApprovalReviewAction::Command { \
       source: AppServerGuardianCommandSource::Shell, command: \"curl -sS \
       -i -X POST --data-binary @cor...";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemGuardianApprovalReviewStarted( \
       ItemGuardianApprovalReviewStartedNotification { thread_id: \
       \"thread-1\"...";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemGuardianApprovalReviewCompleted( \
       ItemGuardianApprovalReviewCompletedNotification { thread_id: \
       \"threa...";
      Setup "let width: u16 = 140;";
      Setup "let ui_height: u16 = chat.desired_height(width);";
      Setup "let vt_height: u16 = ui_height.saturating_add(1).max(16);";
      Setup "let viewport = Rect::new(0, vt_height - ui_height - 1, width, \
       ui_height);";
      Setup "let backend = VT100Backend::new(width, vt_height);";
      Setup "let mut term = crate::custom_terminal::Terminal::with_options(b\
       ackend).expect(\"terminal\");";
      Act "term.set_viewport_area(viewport);" ]

(* src/chatwidget/tests/guardian.rs:744 *)
let guardian_parallel_reviews_render_aggregate_status_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "for (id, command) in [ (\"guardian-1\", \"rm -rf '/tmp/guardian \
       target 1'\"), (\"guardian-2\", \"rm -rf '/tmp/guardian target \
       2'\"), ] { ... }";
      Setup "let rendered = render_bottom_popup(&chat, /*width*/ 72);";
      Snapshot "assert_chatwidget_snapshot!( \
       \"guardian_parallel_reviews_render_aggregate_status\", \
       normalize_snapshot_paths(rendered) );" ]

(* src/chatwidget/tests/guardian.rs:768 *)
let guardian_parallel_reviews_keep_remaining_review_visible_after_denial () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "chat.on_guardian_assessment(guardian_command_event( \
       \"guardian-1\", \"turn-1\", \"rm -rf '/tmp/guardian target 1'\", \
       GuardianAssessmentStatus::InProgress, ));";
      Act "chat.on_guardian_assessment(guardian_command_event( \
       \"guardian-2\", \"turn-1\", \"rm -rf '/tmp/guardian target 2'\", \
       GuardianAssessmentStatus::InProgress, ));";
      Act "chat.on_guardian_assessment(guardian_command_event( \
       \"guardian-1\", \"turn-1\", \"rm -rf '/tmp/guardian target 1'\", \
       GuardianAssessmentStatus::Denied, ));";
      Check "assert_eq!( chat.status_state.current_status.header, \
       \"Reviewing approval request\" );";
      Check "assert_eq!( chat.status_state.current_status.details, \
       Some(\"rm -rf '/tmp/guardian target 2'\".to_string()) );" ]

(* src/chatwidget/tests/guardian.rs:802 *)
let guardian_cleanup_drops_stale_reviews_and_restores_mcp_status () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.on_mcp_server_status_updated(McpServerStatusUpdatedNotificat\
       ion { environment_id: None, thread_id: None, name: \
       \"alpha\".to_string(), status: McpServerSta...";
      Act "chat.on_guardian_assessment(guardian_command_event( \
       \"stale-review\", \"turn-1\", \"rm -rf '/tmp/stale-review'\", \
       GuardianAssessmentStatus::InProgress, ));";
      Act "handle_turn_interrupted(&mut chat, \"turn-1\");";
      Check "assert!(chat.status_state.pending_guardian_review_status.is_emp\
       ty());";
      Check "assert_eq!( chat.status_state.current_status.header, \"Booting \
       MCP server: alpha\" );";
      Act "handle_turn_started(&mut chat, \"turn-2\");";
      Act "chat.on_guardian_assessment(guardian_command_event( \
       \"current-review\", \"turn-2\", \"rm -rf '/tmp/current-review'\", \
       GuardianAssessmentStatus::InProgress, ));";
      Setup "let rendered = render_bottom_popup(&chat, /*width*/ 72);";
      Snapshot "assert_chatwidget_snapshot!( \
       \"guardian_goal_continuation_drops_stale_reviews\", \
       normalize_snapshot_paths(rendered) );";
      Act "handle_turn_completed(&mut chat, \"turn-2\", /*duration_ms*/ \
       None);" ]

(* ---- src/chatwidget/tests/history_projection.rs ---- *)

(* src/chatwidget/tests/history_projection.rs:12 *)
let replay_resolves_visualizations_only_for_messages_that_can_use_them () =
  scenario
    [ Act "use crate::inline_visualization::CODE_BLOCK_SCANS;";
      Act "use crate::inline_visualization::ROOT_RESOLUTIONS;";
      Act "use crate::terminal_hyperlinks::TerminalHyperlink;";
      Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::from_string(\"00000000-0000-7000-8000\
       -000000000001\")?;";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.config .permissions \
       .set_permission_profile(PermissionProfile::read_only())?;";
      Act "drain_insert_history(&mut rx);";
      Act "ROOT_RESOLUTIONS.set(0);";
      Setup "let dir = std::fs::canonicalize(chat.config.codex_home.as_path(\
       ))? .join(\"visualizations/1970/01/01\") \
       .join(thread_id.to_string());";
      Act "std::fs::create_dir_all(&dir)?;";
      Setup "let chart = dir.join(\"chart.html\");" ]

(* src/chatwidget/tests/history_projection.rs:121 *)
let older_tool_projection_matches_initial_replay () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "drain_insert_history(&mut rx);";
      Setup "let command = \"cargo check\";";
      Setup "let mut items = vec![AppServerThreadItemPayload::CommandExecuti\
       on { id: \"command\".to_string(), plugin_id: None, script_path: \
       None, model_context: None, sandb...";
      Act "for name in [\"one.rs\", \"two.rs\"] { let command = \
       format!(\"cat {name}\"); \
       items.push(AppServerThreadItemPayload::CommandExecution { id: \
       name.to_string(), plugi...";
      Act "chat.replay_thread_turns( vec![AppServerTurn { items: \
       items.into_iter().map(ThreadItem::untimed).collect(), \
       ..app_server_turn( \"turn\", AppServerTurnStatus::C...";
      Check "assert!(chat.transcript.active_cell.is_none());";
      Setup "let replayed = std::iter::from_fn(|| rx.try_recv().ok()) \
       .filter_map(|event| match event { AppEvent::InsertHistoryCell(cell) \
       if !cell.as_any().is::<history_c...";
      Act "for width in [40, 100] { ... }";
      Setup "let exploration = replayed .iter() .find(|cell| { \
       cell.as_any() .downcast_ref::<ExecCell>() .is_some_and(|cell| \
       cell.iter_calls().count() == 2) }) .expect(\"a...";
      Snapshot "insta::assert_snapshot!( \
       \"completion_only_replay_exploration_group\", format!( \
       \"compact:\\n{}\\ndetailed:\\n{}\", \
       lines_to_single_string(&exploration.display_line..." ]

(* src/chatwidget/tests/history_projection.rs:292 *)
let snapshot_formatter_reasoning_matches_compact_and_detailed_replay () =
  scenario
    [ Setup "let mut snapshots = Vec::new();";
      Act "for visibility in [ RawReasoningVisibility::Hidden, \
       RawReasoningVisibility::Visible, ] { ... }";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\"));" ]

(* src/chatwidget/tests/history_projection.rs:362 *)
let raw_reasoning_keeps_its_own_heading () =
  scenario
    [ Setup "let projected = thread_items_to_transcript_cells( \
       /*thread_id*/ None, &codex_utils_absolute_path::AbsolutePathBuf::cur\
       rent_dir().unwrap(), [AppServerThreadIt...";
      Snapshot "insta::assert_snapshot!(lines_to_single_string(&projected[0]\
       .transcript_lines(/*width*/ 80)), @\" • Raw investigation Keep this \
       heading and its details. \");" ]

(* src/chatwidget/tests/history_projection.rs:381 *)
let snapshot_formatter_completed_patch_needs_no_started_notification () =
  scenario
    [ Act "for replay_kind in [ ReplayKind::ResumeInitialMessages, \
       ReplayKind::ThreadSnapshot, ] { ... }" ]

(* src/chatwidget/tests/history_projection.rs:419 *)
let snapshot_formatter_live_and_buffered_patch_notifications_render_once () =
  scenario
    [ Act "for replay_kind in [ None, Some(ReplayKind::ThreadSnapshot), \
       Some(ReplayKind::ResumeInitialMessages), ] { ... }" ]

(* src/chatwidget/tests/history_projection.rs:456 *)
let snapshot_formatter_empty_success_and_failed_patch_keep_their_outcomes () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "drain_insert_history(&mut rx);";
      Act "chat.replay_thread_item( AppServerThreadItemPayload::FileChange \
       { id: \"empty\".to_string(), changes: Vec::new(), status: \
       AppServerPatchApplyStatus::Completed,...";
      Act "chat.replay_thread_item( \
       patch_item(AppServerPatchApplyStatus::Failed), \
       \"turn\".to_string(), ReplayKind::ThreadSnapshot, );";
      Setup "let replayed = take_history_cells(&mut rx);";
      Check "assert_eq!(replayed.len(), 1);";
      Snapshot "insta::assert_snapshot!(lines_to_single_string(&replayed[0].\
       display_lines(/*width*/ 80)), @\" ✘ Failed to apply patch \");" ]

(* src/chatwidget/tests/history_projection.rs:480 *)
let patch_item () =
  scenario
    [ Act "AppServerThreadItemPayload::FileChange { id: \
       \"patch\".to_string(), changes: vec![FileUpdateChange { path: \
       \"sample.txt\".to_string(), path_uri: None, kind: Patc..." ]

(* src/chatwidget/tests/history_projection.rs:496 *)
let take_history_cells () =
  scenario
    [ Act "std::iter::from_fn(|| rx.try_recv().ok()) .filter_map(|event| \
       match event { AppEvent::InsertHistoryCell(cell) => Some(cell), _ => \
       None, }) .collect()" ]

(* ---- src/chatwidget/tests/history_replay.rs ---- *)

(* src/chatwidget/tests/history_replay.rs:16 *)
let resumed_initial_messages_render_history () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::CliDaybreak, /*enabled*/ false);";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Setup "let mut configured = crate::session_state::ThreadSessionState \
       { read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None, defau...";
      Act "chat.status_account_display = Some(StatusAccountDisplay::ApiKey);";
      Setup "let mut model = crate::test_support::TEST_MODEL_PRESETS[0].clon\
       e();";
      Act "model.available_access_programs = \
       Some(codex_protocol::openai_models::ModelAccessPrograms { \
       daybreak_availability: Default::default(), has_unknown_cyber_prog...";
      Act "set_test_model_catalog(&mut chat, vec![model]);";
      Act "chat.handle_thread_session(configured.clone());";
      Check "assert!( chat.model_catalog .models() .iter() .all(|model| \
       model.available_access_programs.is_none()), \"access from the \
       launch directory must not carry over...";
      Check "assert!(!chat.daybreak_enabled);" ]

(* src/chatwidget/tests/history_replay.rs:134 *)
let replayed_failed_turns_preserve_overload_warnings_between_retries () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let prompt = \"The workspace also looks super confusing with \
       its separator.\";";
      Setup "let error_message = \"Selected model is at capacity. Please \
       try a different model.\";";
      Setup "let failed_turn = |turn_id: &str, item_id: &str| AppServerTurn \
       { items: vec![ThreadItem::untimed( \
       AppServerThreadItemPayload::UserMessage { id: item_id.to_st...";
      Act "chat.replay_thread_turns( vec![ failed_turn(\"turn-1\", \
       \"user-1\"), failed_turn(\"turn-2\", \"user-2\"), ], \
       ReplayKind::ResumeInitialMessages, );";
      Setup "let rendered = drain_insert_history_transcript(&mut rx) \
       .into_iter() .map(|lines| lines_to_single_string(&lines)) \
       .collect::<String>();";
      Check "assert_eq!(rendered.matches(prompt).count(), 2);";
      Check "assert_eq!(rendered.matches(error_message).count(), 2);";
      Snapshot "insta::assert_snapshot!( \
       \"replayed_failed_turns_preserve_overload_warnings_between_retries\"\
       , rendered );" ]

(* src/chatwidget/tests/history_replay.rs:185 *)
let restored_conversation_ultra_remains_selected_after_switching_to_plan () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Act "chat.set_plan_mode_reasoning_effort(Some(ReasoningEffortConfig::H\
       igh));";
      Act "chat.handle_thread_session(crate::session_state::ThreadSessionSta\
       te { read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None,...";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::BackTab));";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       ModeKind::Plan);";
      Check "assert_eq!( chat.current_reasoning_effort(), \
       Some(ReasoningEffortConfig::Ultra) );" ]

(* src/chatwidget/tests/history_replay.rs:227 *)
let replayed_user_messages_seed_composer_history () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane.set_history_metadata( ThreadId::new(), \
       /*log_id*/ 1, /*entry_count*/ 3, );";
      Setup "let mut replay_mention = |id: &str, text: &str, name: &str, \
       path: &str| { replay_user_message_inputs( &mut chat, id, vec![ \
       AppServerUserInput::Text { text: t...";
      Act "replay_mention( \"user-1\", \"use $sample\", \"Sample Plugin\", \
       \"plugin://sample@test\", );";
      Act "replay_mention( \"user-2\", \"use $google-calendar\", \"Google \
       Calendar\", \"app://google_calendar\", );";
      Act "drain_insert_history(&mut rx);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::NONE));";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"use \
       $google-calendar\");";
      Check "assert_eq!( chat.bottom_pane.take_mention_bindings(), \
       vec![MentionBinding { sigil: '$', mention: \
       \"google-calendar\".to_string(), path: \"app://google_calendar\"...";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::NONE));";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"use $sample\");";
      Check "assert_eq!( chat.bottom_pane.take_mention_bindings(), \
       vec![MentionBinding { sigil: '$', mention: \"sample\".to_string(), \
       path: \"plugin://sample@test\".to_string..." ]

(* src/chatwidget/tests/history_replay.rs:317 *)
let replayed_review_prompt_does_not_seed_composer_history () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.replay_thread_item( \
       AppServerThreadItemPayload::EnteredReviewMode { id: \
       \"review-start\".to_string(), review: \"changes against \
       main\".to_string(), }, \"turn...";
      Act "replay_user_message_text( &mut chat, \"review-prompt\", \"Review \
       the code changes against the base branch 'main'.\", \
       ReplayKind::ResumeInitialMessages, );";
      Act "drain_insert_history(&mut rx);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::NONE));";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"\");" ]

(* src/chatwidget/tests/history_replay.rs:341 *)
let replayed_delegated_tool_output_is_attributed_without_seeding_composer_history () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let item = AppServerThreadItemPayload::FunctionCallOutput { \
       kind: None, is_steer: false, id: \"delegation-1\".to_string(), \
       name: \"send_message_to_thread\".to_st...";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
       \"thread-1\".to_string(), \"turn-1\".to_string(), item.clone()...";
      Setup "let live = drain_insert_history(&mut rx);";
      Act "chat.replay_thread_item( item.clone(), \"turn-1\".to_string(), \
       ReplayKind::ResumeInitialMessages, );";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1);";
      Check "assert_eq!(live, cells);";
      Snapshot "assert_chatwidget_snapshot!( \
       \"replayed_delegated_tool_output\", \
       lines_to_single_string(&cells[0]) );";
      Setup "let projected = crate::thread_transcript::thread_items_to_trans\
       cript_cells( /*thread_id*/ None, &chat.config.cwd, [item], \
       crate::thread_transcript::RawReason...";
      Check "assert_eq!( projected .iter() .map(|cell| \
       cell.transcript_lines(/*width*/ 80)) .collect::<Vec<_>>(), cells, );";
      Check "assert_eq!( projected[0] .transcript_hyperlink_lines(/*width*/ \
       80) .iter() .flat_map(|line| &line.hyperlinks) .map(|link| \
       link.destination.as_str()) .collect..." ]

(* src/chatwidget/tests/history_replay.rs:420 *)
let replayed_explicit_prompts_render_without_thread_attribution_or_composer_history () =
  scenario
    [ Act "use codex_app_server_protocol::FunctionCallOutputKind::Automation;";
      Act "use codex_app_server_protocol::FunctionCallOutputKind::Delegation;";
      Act "use codex_app_server_protocol::FunctionCallOutputKind::ToolResult;";
      Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let assignment = |id: &str, kind, text: &str| \
       AppServerThreadItemPayload::FunctionCallOutput { id: \
       id.to_string(), namespace: Some(\"tasks\".into()), name: \"as...";
      Setup "let scheduled = |id: &str, kind, text: &str| \
       AppServerThreadItemPayload::FunctionCallOutput { id: \
       id.to_string(), namespace: Some(\"agent\".into()), name: \"aut...";
      Setup "let items = [ assignment(\"task\", Some(Delegation), \"Check \
       the build.\"), assignment( \"compact\", Some(Delegation), concat!( \
       \"<codex_delegation><source_thread_i...";
      Act "for item in &items { ... }";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let projected = crate::thread_transcript::thread_items_to_trans\
       cript_cells( /*thread_id*/ None, &chat.config.cwd, items, \
       crate::thread_transcript::RawReasoni...";
      Setup "let rendered = lines_to_single_string(&cells.concat());";
      Setup "let transcript = projected .iter() .map(|cell| \
       lines_to_single_string(&cell.transcript_lines(/*width*/ 80))) \
       .collect::<Vec<_>>() .join(\"\\n\");" ]

(* src/chatwidget/tests/history_replay.rs:526 *)
let replayed_nested_review_prompts_do_not_render_or_seed_composer_history () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let review_hint = \"current changes\";";
      Setup "let review_prompt = \"Review the current code changes (staged, \
       unstaged, and untracked files).\";";
      Setup "let user_message = |id: &str, text: &str| \
       AppServerThreadItemPayload::UserMessage { id: id.to_string(), \
       client_id: None, content: vec![AppServerUserInput::Te...";
      Setup "let review_marker = |turn_id: &str| AppServerTurn { items: \
       vec![ ThreadItem::untimed(AppServerThreadItemPayload::EnteredReviewM\
       ode { id: format!(\"{turn_id}-s...";
      Act "chat.replay_thread_turns( vec![ \
       review_marker(\"turn-review-before-steer\"), AppServerTurn { items: \
       vec![ ThreadItem::untimed(user_message(\"interrupted-prompt\"...";
      Setup "let rendered = drain_insert_history(&mut rx) .into_iter() \
       .map(|lines| lines_to_single_string(&lines)) .collect::<String>();";
      Check "assert!(!rendered.contains(review_prompt));";
      Check "assert_eq!(rendered.matches(review_hint).count(), 4);";
      Snapshot "insta::assert_snapshot!(\"replayed_nested_review_prompts\", \
       rendered);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::NONE));";
      Check "assert_eq!(chat.bottom_pane.composer_text(), review_hint);" ]

(* src/chatwidget/tests/history_replay.rs:614 *)
let replayed_user_message_preserves_text_elements_and_local_images () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let placeholder = \"[Image #1]\";";
      Setup "let message = format!(\"{placeholder} replayed\");";
      Setup "let text_elements = vec![TextElement::new( \
       (0..placeholder.len()).into(), Some(placeholder.to_string()), )];";
      Setup "let local_images = vec![PathBuf::from(\"/tmp/replay.png\")];";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Setup "let configured = crate::session_state::ThreadSessionState { \
       read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None, default_e...";
      Act "chat.handle_thread_session(configured);";
      Act "replay_user_message_inputs( &mut chat, \"user-1\", vec![ \
       AppServerUserInput::Text { text: message.clone(), text_elements: \
       text_elements.clone().into_iter().map...";
      Setup "let mut user_cell = None;";
      Act "while let Ok(ev) = rx.try_recv() { if let \
       AppEvent::InsertHistoryCell(cell) = ev && let Some(cell) = \
       cell.as_any().downcast_ref::<UserHistoryCell>() { user_c..." ]

(* src/chatwidget/tests/history_replay.rs:696 *)
let replayed_user_message_preserves_remote_image_urls () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let message = \"replayed with remote image\".to_string();";
      Setup "let remote_image_urls: Vec<Arc<str>> = \
       vec![Arc::from(\"https://example.com/image.png\")];";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Setup "let configured = crate::session_state::ThreadSessionState { \
       read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None, default_e...";
      Act "chat.handle_thread_session(configured);";
      Act "replay_user_message_inputs( &mut chat, \"user-1\", vec![ \
       AppServerUserInput::Text { text: message.clone(), text_elements: \
       Vec::new(), }, AppServerUserInput::Im...";
      Setup "let mut user_cell = None;";
      Act "while let Ok(ev) = rx.try_recv() { if let \
       AppEvent::InsertHistoryCell(cell) = ev && let Some(cell) = \
       cell.as_any().downcast_ref::<UserHistoryCell>() { user_c...";
      Setup "let (stored_message, stored_local_images, \
       stored_remote_image_urls) = user_cell.expect(\"expected a replayed \
       user history cell\");";
      Check "assert_eq!(stored_message, message);" ]

(* src/chatwidget/tests/history_replay.rs:773 *)
let session_configured_syncs_widget_config_permissions_and_cwd () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config .permissions .approval_policy \
       .set(AskForApproval::OnRequest.to_core()) .expect(\"set approval \
       policy\");";
      Act "chat.config .permissions \
       .set_permission_profile(PermissionProfile::workspace_write()) \
       .expect(\"set permission profile\");";
      Act "chat.config.cwd = test_path_buf(\"/home/user/main\").abs();";
      Setup "let expected_cwd = test_path_buf(\"/home/user/sub-agent\").abs(\
       );";
      Setup "let expected_app_server_permission_profile = \
       PermissionProfile::Managed { network: \
       NetworkSandboxPolicy::Restricted, file_system: \
       ManagedFileSystemPermission...";
      Setup "let expected_permission_profile = \
       expected_app_server_permission_profile.clone();";
      Setup "let configured = crate::session_state::ThreadSessionState { \
       read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None, default_e...";
      Act "chat.handle_thread_session(configured);";
      Check "assert_eq!( AskForApproval::from(chat.config_ref().permissions.\
       approval_policy.value()), AskForApproval::Never );";
      Check "assert_eq!( chat.config_ref().permissions.effective_permission_\
       profile(), expected_app_server_permission_profile );";
      Check "assert_eq!(&chat.config_ref().cwd, &expected_cwd);" ]

(* src/chatwidget/tests/history_replay.rs:877 *)
let session_configured_preserves_profile_workspace_roots () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let previous_cwd = test_path_buf(\"/home/user/main\").abs();";
      Setup "let profile_root = test_path_buf(\"/home/user/shared\").abs();";
      Act "chat.config.cwd = previous_cwd.clone();";
      Act "chat.config.workspace_roots = vec![previous_cwd, \
       profile_root.clone()];";
      Act "chat.config.workspace_roots_explicit = false;";
      Act "chat.config .permissions \
       .set_workspace_roots(chat.config.workspace_roots.clone());";
      Setup "let session_cwd = test_path_buf(\"/home/user/sub-agent\").abs();";
      Setup "let session_runtime_workspace_roots = vec![session_cwd.clone()];";
      Setup "let session_effective_workspace_roots = \
       vec![session_cwd.clone(), profile_root];";
      Setup "let session_permission_profile = \
       PermissionProfile::workspace_write() \
       .materialize_project_roots_with_workspace_roots(&session_effective_w\
       orkspace_roots);";
      Setup "let configured = crate::session_state::ThreadSessionState { \
       read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None, default_e..." ]

(* src/chatwidget/tests/history_replay.rs:939 *)
let session_configured_external_sandbox_keeps_external_runtime_policy () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let expected_app_server_permission_profile = \
       PermissionProfile::External { network: \
       NetworkSandboxPolicy::Restricted, };";
      Setup "let expected_permission_profile = \
       expected_app_server_permission_profile.clone();";
      Setup "let configured = crate::session_state::ThreadSessionState { \
       read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None, default_e...";
      Act "chat.handle_thread_session(configured);";
      Check "assert_eq!( chat.config_ref().permissions.effective_permission_\
       profile(), expected_app_server_permission_profile );" ]

(* src/chatwidget/tests/history_replay.rs:983 *)
let replayed_user_message_with_only_remote_images_renders_history_cell () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let remote_image_urls: Vec<Arc<str>> = \
       vec![Arc::from(\"https://example.com/remote-only.png\")];";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Setup "let configured = crate::session_state::ThreadSessionState { \
       read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None, default_e...";
      Act "chat.handle_thread_session(configured);";
      Act "replay_user_message_inputs( &mut chat, \"user-1\", \
       vec![AppServerUserInput::Image { image: ImageReference::Inline { \
       url: remote_image_urls[0].clone(), }, detai...";
      Setup "let mut user_cell = None;";
      Act "while let Ok(ev) = rx.try_recv() { if let \
       AppEvent::InsertHistoryCell(cell) = ev && let Some(cell) = \
       cell.as_any().downcast_ref::<UserHistoryCell>() { user_c...";
      Setup "let (stored_message, stored_remote_image_urls) = \
       user_cell.expect(\"expected a replayed remote-image-only user \
       history cell\");";
      Check "assert!(stored_message.is_empty());";
      Check "assert_eq!(stored_remote_image_urls, remote_image_urls);" ]

(* src/chatwidget/tests/history_replay.rs:1048 *)
let replayed_user_message_with_only_local_images_renders_history_cell () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let local_images = [PathBuf::from(\"/tmp/replay-local-only.png\
       \")];";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Setup "let configured = crate::session_state::ThreadSessionState { \
       read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None, default_e...";
      Act "chat.handle_thread_session(configured);";
      Act "replay_user_message_inputs( &mut chat, \"user-1\", \
       vec![AppServerUserInput::LocalImage { path: \
       local_images[0].clone(), detail: None, }], ReplayKind::ResumeIni...";
      Setup "let mut user_cell = None;";
      Act "while let Ok(ev) = rx.try_recv() { if let \
       AppEvent::InsertHistoryCell(cell) = ev && let Some(cell) = \
       cell.as_any().downcast_ref::<UserHistoryCell>() { user_c...";
      Setup "let (stored_message, stored_local_images) = \
       user_cell.expect(\"expected a replayed local-image-only user \
       history cell\");";
      Check "assert!(stored_message.is_empty());";
      Check "assert_eq!(stored_local_images, local_images);" ]

(* src/chatwidget/tests/history_replay.rs:1111 *)
let forked_thread_history_line_includes_name_and_id_snapshot () =
  scenario
    [ Setup "let (chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut chat = chat;";
      Setup "let forked_from_id = \
       ThreadId::from_string(\"e9f18a88-8081-4e51-9d4e-8af5cde2d8dd\").expe\
       ct(\"forked id\");";
      Act "chat.emit_forked_thread_event(forked_from_id, \
       Some(\"named-thread\".to_string()));";
      Setup "let history_cell = tokio::time::timeout(std::time::Duration::fr\
       om_secs(2), async { loop { match rx.recv().await { \
       Some(AppEvent::InsertHistoryCell(cell)) =>...";
      Setup "let combined = lines_to_single_string(&history_cell.display_lin\
       es(/*width*/ 80));";
      Check "assert!( combined.contains(\"Thread forked from\"), \"expected \
       forked thread message in history\" );";
      Snapshot "assert_chatwidget_snapshot!(\"forked_thread_history_line\", \
       combined);" ]

(* src/chatwidget/tests/history_replay.rs:1141 *)
let forked_thread_history_line_without_name_shows_id_once_snapshot () =
  scenario
    [ Setup "let (chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut chat = chat;";
      Setup "let temp = tempdir().expect(\"tempdir\");";
      Act "chat.config.codex_home = \
       codex_utils_absolute_path::AbsolutePathBuf::from_absolute_path(temp.\
       path()) .expect(\"temp dir is absolute\");";
      Setup "let forked_from_id = \
       ThreadId::from_string(\"019c2d47-4935-7423-a190-05691f566092\").expe\
       ct(\"forked id\");";
      Act "chat.emit_forked_thread_event(forked_from_id, \
       /*fork_parent_title*/ None);";
      Setup "let history_cell = tokio::time::timeout(std::time::Duration::fr\
       om_secs(2), async { loop { match rx.recv().await { \
       Some(AppEvent::InsertHistoryCell(cell)) =>...";
      Setup "let combined = lines_to_single_string(&history_cell.display_lin\
       es(/*width*/ 80));";
      Snapshot "assert_chatwidget_snapshot!(\"forked_thread_history_line_wit\
       hout_name\", combined);" ]

(* src/chatwidget/tests/history_replay.rs:1170 *)
let prompt_edit_stops_streaming_without_submitting_queued_input () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "chat.on_agent_message_delta(\"removed response\".into());";
      Act "chat.queue_user_message(\"queued follow-up\".into());";
      Act "chat.enter_review_mode_with_hint(\"review\".into(), \
       /*from_replay*/ false);";
      Setup "let retained_turn = AppServerTurn { items: vec![ \
       ThreadItem::untimed(AppServerThreadItemPayload::AgentMessage { \
       file_environment: None, moderation: None, id:...";
      Act "chat.reset_after_prompt_revert(/*rollout_path*/ None, \
       &[retained_turn]);";
      Check "assert!(chat.turn_lifecycle.has_turn_history);";
      Act "chat.pre_draw_tick();";
      Check "assert_eq!( ( chat.is_user_turn_pending_or_running(), \
       chat.has_active_stream_tail(), chat.maybe_send_next_queued_input(), \
       chat.last_agent_markdown_text(), ),..." ]

(* src/chatwidget/tests/history_replay.rs:1234 *)
let prompt_edit_thread_history_line_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.emit_prompt_edit_thread_event();";
      Setup "let history_cell = tokio::time::timeout(std::time::Duration::fr\
       om_secs(/*secs*/ 2), async { loop { match rx.recv().await { \
       Some(AppEvent::InsertHistoryCell(c...";
      Setup "let combined = lines_to_single_string(&history_cell.display_lin\
       es(/*width*/ 80));";
      Snapshot "assert_chatwidget_snapshot!(\"prompt_edit_thread_history_lin\
       e\", combined);" ]

(* src/chatwidget/tests/history_replay.rs:1256 *)
let app_server_forked_thread_history_line_uses_app_server_title_snapshot () =
  scenario
    [ Setup "let (chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut chat = chat;";
      Setup "let temp = tempdir().expect(\"tempdir\");";
      Act "chat.config.codex_home = \
       codex_utils_absolute_path::AbsolutePathBuf::from_absolute_path(temp.\
       path()) .expect(\"temp dir is absolute\");";
      Setup "let forked_from_id = \
       ThreadId::from_string(\"e9f18a88-8081-4e51-9d4e-8af5cde2d8dd\").expe\
       ct(\"forked id\");";
      Setup "let session_index_entry = format!( \
       \"{{\\\"id\\\":\\\"{forked_from_id}\\\",\\\"thread_name\\\":\\\"stal\
       e-local-thread\\\",\\\"updated_at\\\":\\\"2024-01-02T00:00:00Z\\\"}}\
       \\n\" );";
      Act "std::fs::write(temp.path().join(\"session_index.jsonl\"), \
       session_index_entry) .expect(\"write session index\");";
      Act "chat.emit_forked_thread_event(forked_from_id, \
       Some(\"app-server-parent-thread\".to_string()));";
      Setup "let history_cell = tokio::time::timeout(std::time::Duration::fr\
       om_secs(2), async { loop { match rx.recv().await { \
       Some(AppEvent::InsertHistoryCell(cell)) =>...";
      Setup "let combined = lines_to_single_string(&history_cell.display_lin\
       es(/*width*/ 80));";
      Check "assert!(combined.contains(\"app-server-parent-thread\"));";
      Check "assert!( !combined.contains(\"stale-local-thread\"), \
       \"app-server fork title lookup should not read local CODEX_HOME\" );" ]

(* src/chatwidget/tests/history_replay.rs:1296 *)
let app_server_forked_thread_history_line_without_app_server_name_ignores_local_snapshot () =
  scenario
    [ Setup "let (chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut chat = chat;";
      Setup "let temp = tempdir().expect(\"tempdir\");";
      Act "chat.config.codex_home = \
       codex_utils_absolute_path::AbsolutePathBuf::from_absolute_path(temp.\
       path()) .expect(\"temp dir is absolute\");";
      Setup "let forked_from_id = \
       ThreadId::from_string(\"019c2d47-4935-7423-a190-05691f566092\").expe\
       ct(\"forked id\");";
      Setup "let session_index_entry = format!( \
       \"{{\\\"id\\\":\\\"{forked_from_id}\\\",\\\"thread_name\\\":\\\"stal\
       e-local-thread\\\",\\\"updated_at\\\":\\\"2024-01-02T00:00:00Z\\\"}}\
       \\n\" );";
      Act "std::fs::write(temp.path().join(\"session_index.jsonl\"), \
       session_index_entry) .expect(\"write session index\");";
      Act "chat.emit_forked_thread_event(forked_from_id, \
       /*fork_parent_title*/ None);";
      Setup "let history_cell = tokio::time::timeout(std::time::Duration::fr\
       om_secs(2), async { loop { match rx.recv().await { \
       Some(AppEvent::InsertHistoryCell(cell)) =>...";
      Setup "let combined = lines_to_single_string(&history_cell.display_lin\
       es(/*width*/ 80));";
      Check "assert!( !combined.contains(\"stale-local-thread\"), \
       \"app-server fork title lookup should not read local CODEX_HOME\" );";
      Snapshot "assert_chatwidget_snapshot!( \
       \"app_server_forked_thread_history_line_without_app_server_name\", \
       combined );" ]

(* src/chatwidget/tests/history_replay.rs:1338 *)
let thread_snapshot_replay_preserves_agent_message_during_review_mode () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "replay_entered_review_mode(&mut chat, \"current changes\");";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "replay_agent_message( &mut chat, \"review-message\", \"Review \
       progress update\", ReplayKind::ThreadSnapshot, );";
      Setup "let inserted = drain_insert_history(&mut rx);";
      Check "assert_eq!(inserted.len(), 1);";
      Check "assert!(lines_to_single_string(&inserted[0]).contains(\"Review \
       progress update\"));" ]

(* src/chatwidget/tests/history_replay.rs:1357 *)
let replayed_retryable_app_server_error_keeps_turn_running () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_server_notification( \
       ServerNotification::TurnStarted(TurnStartedNotification { \
       thread_id: \"thread-1\".to_string(), turn: AppServerTurn { id: \
       \"turn...";
      Act "drain_insert_history(&mut rx);";
      Act "chat.handle_server_notification( \
       ServerNotification::Error(ErrorNotification { error: \
       AppServerTurnError { misalignment: None, message: \"Reconnecting... \
       1/5\"...";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Setup "let status = chat .bottom_pane .status_widget() \
       .expect(\"status indicator should be visible\");";
      Check "assert_eq!(status.header(), \"Working\");";
      Check "assert_eq!(status.details(), None);" ]

(* src/chatwidget/tests/history_replay.rs:1406 *)
let replayed_thread_closed_notification_does_not_exit_tui () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_server_notification( \
       ServerNotification::ThreadClosed(ThreadClosedNotification { \
       thread_id: \"thread-1\".to_string(), }), Some(ReplayKind::ThreadSn...";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/history_replay.rs:1420 *)
let replayed_reasoning_item_preserves_summary_parts_and_hides_raw_reasoning_when_disabled () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config.show_raw_agent_reasoning = false;";
      Act "chat.handle_thread_session(crate::session_state::ThreadSessionSta\
       te { read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None,...";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "chat.replay_thread_item( AppServerThreadItemPayload::Reasoning { \
       id: \"reasoning-1\".to_string(), summary: vec![ \
       \"**Plan**\\n\\ndone\".to_string(), \"**Checking te...";
      Setup "let rendered = match rx.try_recv() { \
       Ok(AppEvent::InsertHistoryCell(cell)) => { \
       lines_to_single_string(&cell.transcript_lines(/*width*/ 80)) } \
       other => panic...";
      Check "assert_eq!(rendered, \"• done\\n\");";
      Check "assert!(!rendered.contains(\"Raw reasoning\"));" ]

(* src/chatwidget/tests/history_replay.rs:1476 *)
let replayed_reasoning_item_shows_raw_reasoning_when_enabled () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config.show_raw_agent_reasoning = true;";
      Act "chat.handle_thread_session(crate::session_state::ThreadSessionSta\
       te { read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None,...";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "chat.replay_thread_item( AppServerThreadItemPayload::Reasoning { \
       id: \"reasoning-1\".to_string(), summary: vec![\"Summary \
       only\".to_string()], content: vec![\"Raw...";
      Setup "let rendered = match rx.try_recv() { \
       Ok(AppEvent::InsertHistoryCell(cell)) => { \
       lines_to_single_string(&cell.transcript_lines(/*width*/ 80)) } \
       other => panic...";
      Check "assert!(rendered.contains(\"Raw reasoning\"));" ]

(* src/chatwidget/tests/history_replay.rs:1528 *)
let replayed_mcp_tool_call_stays_active_until_completion () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let _ = drain_insert_history(&mut rx);";
      Setup "let mut item = AppServerThreadItemPayload::McpToolCall { \
       environment_id: None, id: \"mcp-1\".to_string(), server: \
       \"copilot-bridge\".to_string(), tool: \"copilot\"...";
      Act "chat.replay_thread_item( item.clone(), \"turn-1\".to_string(), \
       ReplayKind::ThreadSnapshot, );";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Setup "let active = active_blob(&chat);";
      Check "assert!(active.contains(\"Calling\"));";
      Check "assert!(!active.contains(\"MCP tool call completed without a \
       result\"));";
      Act "if let AppServerThreadItemPayload::McpToolCall { status, .. }";
      Act "= &mut item { *status = \
       codex_app_server_protocol::McpToolCallStatus::Completed; } \
       chat.on_mcp_tool_call_completed(item);";
      Check "assert!(chat.transcript.active_cell.is_none());";
      Setup "let completed = drain_insert_history(&mut rx);" ]

(* src/chatwidget/tests/history_replay.rs:1572 *)
let failed_repl_mcp_tool_call_preserves_status_and_result () =
  scenario
    [ Act "for server in [\"node_repl\", \"cua_repl\"] { ... }" ]

(* src/chatwidget/tests/history_replay.rs:1636 *)
let deferred_mcp_lifecycle_events_keep_fifo_after_stream_finishes () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let cwd = chat.config.cwd.to_path_buf();";
      Act "chat.stream_controller = \
       Some(crate::streaming::controller::StreamController::new( /*width*/ \
       Some(80), cwd.as_path(), chat.history_render_mode(), ));";
      Act "chat.on_mcp_tool_call_started( \
       AppServerThreadItemPayload::McpToolCall { environment_id: None, id: \
       \"mcp-deferred\".to_string(), server: \"copilot-bridge\".to_st...";
      Check "assert!(!chat.interrupts.is_empty());";
      Act "chat.stream_controller = None;";
      Act "chat.on_mcp_tool_call_completed(AppServerThreadItemPayload::McpTo\
       olCall { environment_id: None, id: \"mcp-deferred\".to_string(), \
       server: \"copilot-bridge\".to_s...";
      Check "assert!(!chat.interrupts.is_empty());";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Act "chat.flush_interrupt_queue();";
      Check "assert!(chat.interrupts.is_empty());";
      Check "assert!(chat.transcript.active_cell.is_none());" ]

(* src/chatwidget/tests/history_replay.rs:1703 *)
let live_reasoning_summary_is_not_rendered_twice_when_item_completes () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "chat.handle_server_notification( \
       ServerNotification::TurnStarted(TurnStartedNotification { \
       thread_id: \"thread-1\".to_string(), turn: AppServerTurn { id: \
       \"turn...";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "handle_agent_reasoning_started(&mut chat, \"reasoning-1\");";
      Act "chat.handle_server_notification( \
       ServerNotification::ReasoningSummaryTextDelta(ReasoningSummaryTextDe\
       ltaNotification { thread_id: \"thread-1\".to_string(), tur...";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
       \"thread-1\".to_string(), \"turn-1\".to_string(), AppServerThr...";
      Setup "let rendered = match rx.try_recv() { \
       Ok(AppEvent::InsertHistoryCell(cell)) => { \
       lines_to_single_string(&cell.transcript_lines(/*width*/ 80)) } \
       other => panic...";
      Check "assert_eq!(rendered.matches(\"Summary only\").count(), 1);" ]

(* src/chatwidget/tests/history_replay.rs:1765 *)
let live_reasoning_summary_drops_empty_parts_without_losing_content () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "chat.handle_server_notification( \
       ServerNotification::TurnStarted(TurnStartedNotification { \
       thread_id: \"thread-1\".to_string(), turn: AppServerTurn { id: \
       \"turn...";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "handle_agent_reasoning_started(&mut chat, \"reasoning-1\");";
      Act "for (summary_index, delta) in [ (0, \"**Plan**\\n\\ndone\"), (1, \
       \"**Checking tests**\\n\\n<!-- -->\"), ] { ... }";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
       \"thread-1\".to_string(), \"turn-1\".to_string(), AppServerThr...";
      Setup "let rendered = match rx.try_recv() { \
       Ok(AppEvent::InsertHistoryCell(cell)) => { \
       lines_to_single_string(&cell.transcript_lines(/*width*/ 80)) } \
       other => panic...";
      Check "assert_eq!(rendered, \"• done\\n\");" ]

(* src/chatwidget/tests/history_replay.rs:1846 *)
let thread_snapshot_replayed_turn_started_marks_task_running () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let started_at = chrono::Utc::now().timestamp() - 125;";
      Act "chat.handle_server_notification( \
       ServerNotification::TurnStarted(TurnStartedNotification { \
       thread_id: \"thread-1\".to_string(), turn: AppServerTurn { \
       started_a...";
      Act "drain_insert_history(&mut rx);";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Setup "let before = chrono::Utc::now().timestamp() - started_at;";
      Setup "let elapsed = chat.bottom_pane.status_elapsed().unwrap().as_sec\
       s() as i64;";
      Setup "let after = chrono::Utc::now().timestamp() - started_at;";
      Check "assert!( (before - 1..=after).contains(&elapsed), \"{elapsed} \
       not in {before}..={after}\" );";
      Setup "let timer = regex_lite::Regex::new(r\"\\(\\d+(?:h \\d+m \
       \\d+s|m \\d+s|s) •\").unwrap();";
      Snapshot "insta::assert_snapshot!( \
       timer.replace_all(render_bottom_first_row(&chat, /*width*/ \
       80).trim(), \"(<elapsed> •\"), @\"• Working (<elapsed> • esc to \
       interrupt)\" );" ]

(* src/chatwidget/tests/history_replay.rs:1884 *)
let cloud_final_answer_replay_keeps_working_until_turn_completion () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let mut turn = app_server_turn( \"turn-1\", \
       AppServerTurnStatus::InProgress, /*duration_ms*/ None, /*error*/ \
       None, );";
      Act "turn.items.push(ThreadItem::untimed( \
       AppServerThreadItemPayload::AgentMessage { file_environment: None, \
       moderation: None, id: \"msg-1\".into(), text: \"First pa...";
      Act "chat.replay_backend_thread_turns( vec![turn], \
       ReplayKind::ThreadSnapshot, &crate::AppServerTarget::Cloud, );";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Setup "let after_replay = chat.bottom_pane.status_indicator_visible();";
      Act "handle_agent_message_delta(&mut chat, \" and more.\\n\");";
      Act "chat.on_commit_tick();";
      Setup "let after_delta = chat.bottom_pane.status_indicator_visible();";
      Act "complete_assistant_message( &mut chat, \"msg-1\", \"First part \
       and more.\\n\", Some(MessagePhase::FinalAnswer), );";
      Setup "let after_message = chat.bottom_pane.status_indicator_visible();" ]

(* src/chatwidget/tests/history_replay.rs:1936 *)
let replayed_in_progress_turn_marks_task_running () =
  scenario
    [ Act "for replay_kind in [ ReplayKind::ResumeInitialMessages, \
       ReplayKind::ThreadSnapshot, ] { ... }" ]

(* src/chatwidget/tests/history_replay.rs:2023 *)
let replayed_stream_error_does_not_set_retry_status_or_status_indicator () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_status_header(\"Idle\".to_string());";
      Act "handle_stream_error_with_replay( &mut chat, \"Reconnecting... \
       2/5\", Some(\"Idle timeout waiting for SSE\".to_string()), \
       Some(ReplayKind::ResumeInitialMessages), );";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert!( cells.is_empty(), \"expected no history cell for \
       replayed StreamError event\" );";
      Check "assert_eq!(chat.status_state.current_status.header, \"Idle\");";
      Check "assert!(chat.status_state.retry_status_header.is_none());";
      Check "assert!(chat.bottom_pane.status_widget().is_none());" ]

(* src/chatwidget/tests/history_replay.rs:2045 *)
let thread_snapshot_replayed_stream_recovery_restores_previous_status_header () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "replay_turn_started(&mut chat, ReplayKind::ThreadSnapshot);";
      Act "drain_insert_history(&mut rx);";
      Act "handle_stream_error_with_replay( &mut chat, \"Reconnecting... \
       1/5\", /*additional_details*/ None, \
       Some(ReplayKind::ThreadSnapshot), );";
      Act "drain_insert_history(&mut rx);";
      Act "replay_agent_message_delta(&mut chat, \"hello\", \
       ReplayKind::ThreadSnapshot);";
      Check "assert_eq!(chat.status_state.current_status.header, \
       \"Working\");";
      Check "assert_eq!(chat.status_state.current_status.details, None);";
      Check "assert!(chat.status_state.retry_status_header.is_none());";
      Setup "let status = chat.bottom_pane.status_widget().unwrap();";
      Check "assert_eq!(status.header(), \"Working\");";
      Check "assert!(chat.active_cell_is_stream_tail());" ]

(* src/chatwidget/tests/history_replay.rs:2070 *)
let stream_recovery_restores_previous_status_header () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "drain_insert_history(&mut rx);";
      Act "handle_stream_error( &mut chat, \"Reconnecting... 1/5\", \
       /*additional_details*/ None, );";
      Act "drain_insert_history(&mut rx);";
      Act "handle_agent_message_delta(&mut chat, \"hello\");";
      Check "assert_eq!(chat.status_state.current_status.header, \
       \"Working\");";
      Check "assert_eq!(chat.status_state.current_status.details, None);";
      Check "assert!(chat.status_state.retry_status_header.is_none());";
      Setup "let status = chat.bottom_pane.status_widget().unwrap();";
      Check "assert_eq!(status.header(), \"Working\");";
      Check "assert!(chat.active_cell_is_stream_tail());" ]

let all_scenarios =
  [ auto_review_denial_event ();
    guardian_command_event ();
    guardian_write_stdin_notification ();
    app_server_guardian_write_stdin_denial_preserves_child_action ();
    app_server_guardian_write_stdin_approval_and_timeout_clear_review_status ();
    auto_review_denials_popup_lists_stored_auto_review_denials ();
    approving_recent_denial_emits_structured_core_op_once ();
    prompt_revert_discards_recent_denial_actions ();
    guardian_denied_exec_renders_warning_and_denied_request ();
    guardian_approved_exec_is_hidden_from_history ();
    guardian_approved_request_permissions_clears_status_without_history ();
    guardian_timed_out_exec_renders_warning_and_timed_out_request ();
    app_server_guardian_review_started_sets_review_status ();
    app_server_guardian_review_denied_renders_denied_request_snapshot ();
    app_server_guardian_review_timed_out_renders_timed_out_request_snapshot ();
    guardian_parallel_reviews_render_aggregate_status_snapshot ();
    guardian_parallel_reviews_keep_remaining_review_visible_after_denial ();
    guardian_cleanup_drops_stale_reviews_and_restores_mcp_status ();
    replay_resolves_visualizations_only_for_messages_that_can_use_them ();
    older_tool_projection_matches_initial_replay ();
    snapshot_formatter_reasoning_matches_compact_and_detailed_replay ();
    raw_reasoning_keeps_its_own_heading ();
    snapshot_formatter_completed_patch_needs_no_started_notification ();
    snapshot_formatter_live_and_buffered_patch_notifications_render_once ();
    snapshot_formatter_empty_success_and_failed_patch_keep_their_outcomes ();
    patch_item ();
    take_history_cells ();
    resumed_initial_messages_render_history ();
    replayed_failed_turns_preserve_overload_warnings_between_retries ();
    restored_conversation_ultra_remains_selected_after_switching_to_plan ();
    replayed_user_messages_seed_composer_history ();
    replayed_review_prompt_does_not_seed_composer_history ();
    replayed_delegated_tool_output_is_attributed_without_seeding_composer_history ();
    replayed_explicit_prompts_render_without_thread_attribution_or_composer_history ();
    replayed_nested_review_prompts_do_not_render_or_seed_composer_history ();
    replayed_user_message_preserves_text_elements_and_local_images ();
    replayed_user_message_preserves_remote_image_urls ();
    session_configured_syncs_widget_config_permissions_and_cwd ();
    session_configured_preserves_profile_workspace_roots ();
    session_configured_external_sandbox_keeps_external_runtime_policy ();
    replayed_user_message_with_only_remote_images_renders_history_cell ();
    replayed_user_message_with_only_local_images_renders_history_cell ();
    forked_thread_history_line_includes_name_and_id_snapshot ();
    forked_thread_history_line_without_name_shows_id_once_snapshot ();
    prompt_edit_stops_streaming_without_submitting_queued_input ();
    prompt_edit_thread_history_line_snapshot ();
    app_server_forked_thread_history_line_uses_app_server_title_snapshot ();
    app_server_forked_thread_history_line_without_app_server_name_ignores_local_snapshot ();
    thread_snapshot_replay_preserves_agent_message_during_review_mode ();
    replayed_retryable_app_server_error_keeps_turn_running ();
    replayed_thread_closed_notification_does_not_exit_tui ();
    replayed_reasoning_item_preserves_summary_parts_and_hides_raw_reasoning_when_disabled ();
    replayed_reasoning_item_shows_raw_reasoning_when_enabled ();
    replayed_mcp_tool_call_stays_active_until_completion ();
    failed_repl_mcp_tool_call_preserves_status_and_result ();
    deferred_mcp_lifecycle_events_keep_fifo_after_stream_finishes ();
    live_reasoning_summary_is_not_rendered_twice_when_item_completes ();
    live_reasoning_summary_drops_empty_parts_without_losing_content ();
    thread_snapshot_replayed_turn_started_marks_task_running ();
    cloud_final_answer_replay_keeps_working_until_turn_completion ();
    replayed_in_progress_turn_marks_task_running ();
    replayed_stream_error_does_not_set_retry_status_or_status_indicator ();
    thread_snapshot_replayed_stream_recovery_restores_previous_status_header ();
    stream_recovery_restores_previous_status_header () ]
