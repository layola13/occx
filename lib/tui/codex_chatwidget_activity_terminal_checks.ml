(* ChatWidget activity/terminal checks: body transcription. Upstream:
   src/chatwidget/tests/subagent_activity_tests.rs,
   src/chatwidget/tests/terminal_program_status.rs,
   src/chatwidget/tests/terminal_title.rs,
   src/chatwidget/tests/tool_activity_tests.rs,
   src/chatwidget/tests/worktree_picker_tests.rs at 52baeae (33
   declarations), as ordered setup/act/check/snapshot step scenarios
   over the already-transcribed bodies: subagent and tool activity
   rendering, terminal program status/title and the worktree picker.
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

(* ---- src/chatwidget/tests/subagent_activity_tests.rs ---- *)

(* src/chatwidget/tests/subagent_activity_tests.rs:6 *)
let prefix = "The top is PR #42.\n\n"

(* src/chatwidget/tests/subagent_activity_tests.rs:7 *)
let suffix = "Branch: feature/rollout."

(* src/chatwidget/tests/subagent_activity_tests.rs:8 *)
let activity = "\u{2022} Completed `/root/stack_tip`\n"

(* src/chatwidget/tests/subagent_activity_tests.rs:11 *)
type finalized_event = Answer | History

(* src/chatwidget/tests/subagent_activity_tests.rs:16 *)
let complete_subagent () =
  scenario
    [ Setup "let item = AppServerThreadItemPayload::SubAgentActivity { \
       model: None, reasoning_effort: None, id: id.to_string(), kind: \
       codex_app_server_protocol:...";
      Act "for notification in [ \
       ServerNotification::ItemStarted(ItemStartedNotification::new( \
       \"thread-1\".to_string(), \"turn-1\".to_string(), \
       item.clone(), /*s...";
      Act "chat.handle_server_notification(notification, /*replay_kind*/ \
       None);" ]

(* src/chatwidget/tests/subagent_activity_tests.rs:45 *)
let drain_finalized_transcript () =
  scenario
    [ Setup "let mut events = Vec::new();";
      Setup "let mut rendered = Vec::new();";
      Act "while let Ok(event) = rx.try_recv() { ... }";
      Act "match event { AppEvent::ConsolidateAgentMessage { source, cwd, \
       inline_visualization_context, .. } => { let cell = \
       history_cell::AgentMarkdownCell::...";
      Act "(events, rendered.join(\"\\n\"))" ]

(* src/chatwidget/tests/subagent_activity_tests.rs:81 *)
let subagent_completion_preserves_stream_and_authoritative_answer () =
  scenario
    [ Setup "let answer = format!(\"{PREFIX}{SUFFIX}\");";
      Act "for (before_activity, after_activity) in [ // The reported \
       session: all deltas precede activity, then the answer item \
       completes. (answer.as_str(), ...";
      Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "handle_agent_message_delta(&mut chat, before_activity);";
      Act "chat.run_commit_tick();";
      Check "assert_eq!( events, vec![ \
       FinalizedEvent::Answer(answer.clone()), \
       FinalizedEvent::History(ACTIVITY.to_string()), ], );";
      Check "assert!(chat.interrupts.is_empty());";
      Check "assert_eq!( chat.transcript.last_agent_markdown.as_deref(), \
       Some(answer.as_str()) );";
      Snapshot "insta::allow_duplicates! { insta::assert_snapshot!(rendered, \
       @\" • The top is PR #42. Branch: feature/rollout. • Completed \
       `/root/stack_tip` \"); }" ]

(* src/chatwidget/tests/subagent_activity_tests.rs:136 *)
let interrupted_answer_flushes_queued_subagent_activity () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "handle_agent_message_delta(&mut chat, PREFIX);";
      Act "chat.run_commit_tick();";
      Act "complete_subagent(&mut chat, \"activity-1\");";
      Check "assert!(!chat.interrupts.is_empty());";
      Setup "let FinalizedEvent::History(interrupted) = &events[2] else { \
       panic!(\"expected interruption notice after the answer and \
       subagent activity\"); };";
      Check "assert!(interrupted.starts_with(\"■ Conversation \
       interrupted\"));";
      Check "assert!(chat.interrupts.is_empty());";
      Check "assert!(chat.stream_controller.is_none());" ]

(* src/chatwidget/tests/subagent_activity_tests.rs:164 *)
let terminal_turn_drains_subagents_without_opening_queued_questions () =
  scenario
    [ Act "for status in [AppServerTurnStatus::Completed, \
       AppServerTurnStatus::Failed] { ... }";
      Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "handle_agent_message_delta(&mut chat, PREFIX);";
      Act "chat.run_commit_tick();";
      Act "chat.on_request_user_input(crate::bottom_pane::UserInputRequest \
       { request_id: \
       codex_app_server_protocol::RequestId::String(\"question-1\".to_string()...";
      Check "assert_eq!( drain_finalized_transcript(&mut rx).0, \
       vec![FinalizedEvent::History(ACTIVITY.to_string())], );";
      Check "assert!(!chat.bottom_pane.has_active_view());";
      Check "assert!(chat.interrupts.remove_resolved_prompt( \
       &crate::app::app_server_requests::ResolvedAppServerRequest::UserInput \
       { request_id: codex_app_serve...";
      Check "assert!(chat.interrupts.is_empty());" ]

(* ---- src/chatwidget/tests/terminal_program_status.rs ---- *)

(* src/chatwidget/tests/terminal_program_status.rs:11 *)
let session_status_follows_existing_lifecycle_state () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut states = vec![chat.desired_program_status()];";
      Act "handle_turn_started(&mut chat, \"session-status-turn\");";
      Act "states.push(chat.desired_program_status());";
      Act "handle_exec_approval_request( &mut chat, \
       \"session-status-approval\", ExecApprovalRequestEvent { kind: \
       Default::default(), call_id: \"session-status-c...";
      Act "states.push(chat.desired_program_status());";
      Act "states.push(chat.desired_program_status());";
      Act "chat.acknowledge_program_status();";
      Act "states.push(chat.desired_program_status());";
      Check "assert_eq!( states, [ Idle, Working, \
       Blocked(ProgramStatusKind::Permission), Working, Done, Idle ] \
       );" ]

(* src/chatwidget/tests/terminal_program_status.rs:63 *)
let session_status_detail_uses_only_foreground_activity () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let detail = |chat: &ChatWidget, status| \
       chat.session_status_detail(status).map(ToString::to_string);";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Setup "let generic = detail(&chat, Working);";
      Act "chat.set_status_header(\"Reading source\".to_string());";
      Setup "let working = detail(&chat, Working);";
      Setup "let idle = detail(&chat, Idle);";
      Setup "let background = detail(&chat, Working);";
      Setup "let details = [generic, working, waiting, idle, background] \
       .map(|detail| detail.unwrap_or_else(|| \"-\".to_string())) \
       .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(details, @r\" - Reading source - - - \
       \");" ]

(* ---- src/chatwidget/tests/terminal_title.rs ---- *)

(* src/chatwidget/tests/terminal_title.rs:8 *)
let daybreak_status_surfaces_follow_the_model_and_thread_preference () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.tui.terminal_title = \
       Some(vec![\"daybreak\".into()]);";
      Setup "let status = |chat: &mut ChatWidget| { format!( \"{} | {}\", \
       chat.status_line_value_for_item(StatusLineItem::Daybreak) \
       .unwrap(), chat.last_terminal_...";
      Setup "let mut values = Vec::new();";
      Act "for enabled in [false, true] { ... }";
      Act "chat.daybreak_enabled = enabled;";
      Act "for model in [\"daybreak-only\", \"unlisted-model\"] { ... }";
      Act "chat.set_model(model);";
      Act "values.push(status(&mut chat));";
      Snapshot "insta::assert_snapshot!(values.join(\"\\n\"), @r\" Daybreak \
       off | Daybreak off Daybreak on | Daybreak on Daybreak off | \
       Daybreak off Daybreak on | Dayb..." ]

(* src/chatwidget/tests/terminal_title.rs:54 *)
let goal_clock_refresh_redraws_only_when_elapsed_label_changes () =
  scenario
    [ Setup "let (frame_requester, mut draw_rx) = \
       FrameRequester::test_channel();";
      Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual_with_auth( /*model_override*/ None, \
       /*has_chatgpt_account*/ false, /*has_codex_backend_auth*/ ...";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.bottom_pane.hide_status_indicator();";
      Setup "let observed_at = Instant::now() - \
       Duration::from_secs(/*secs*/ 90);";
      Act "chat.refresh_terminal_title();";
      Check "assert_eq!( draw_rx.try_recv(), \
       Err(tokio::sync::mpsc::error::TryRecvError::Empty) );";
      Setup "let labels = [ initial_indicator.as_ref(), \
       chat.current_goal_status_indicator.as_ref(), ] \
       .map(|indicator| { let line = goal_status_indicator_line(...";
      Snapshot "insta::assert_snapshot!(labels.join(\"\\n\"), @r\" Pursuing \
       goal (1m) Pursuing goal (2m) \");" ]

(* src/chatwidget/tests/terminal_title.rs:112 *)
let terminal_title_shows_action_required_while_exec_approval_is_pending () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let (frame_requester, mut draw_rx) = \
       FrameRequester::test_channel();";
      Act "chat.frame_requester = frame_requester;";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Setup "let before_refresh = Instant::now();";
      Act "chat.refresh_terminal_title();";
      Act "chat.local_settings.tui.animations = animations;";
      Act "chat.local_settings.tui.terminal_title = title_items;";
      Act "chat.refresh_terminal_title();";
      Check "assert!(chat.terminal_title_next_refresh.is_none());" ]

(* src/chatwidget/tests/terminal_title.rs:189 *)
let terminal_title_action_required_respects_spinner_setting () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.tui.terminal_title = \
       Some(vec![\"project\".to_string()]);";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.refresh_terminal_title();";
      Setup "let request = ExecApprovalRequestEvent { kind: \
       Default::default(), call_id: \"call-no-spinner\".into(), \
       approval_id: Some(\"call-no-spinner\".into()), ...";
      Act "handle_exec_approval_request(&mut chat, \"sub-no-spinner\", \
       request);";
      Act "chat.pre_draw_tick();";
      Check "assert_eq!(chat.last_terminal_title, \
       Some(\"project\".to_string()));";
      Check "assert!(!chat.should_animate_terminal_title_action_required());" ]

(* src/chatwidget/tests/terminal_title.rs:219 *)
let terminal_title_action_required_blinks_when_animations_are_enabled () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.tui.effects.title = false;";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Check "assert!(chat.should_animate_terminal_title_spinner());";
      Act "chat.local_settings.tui.effects.progress = false;";
      Check "assert!(!chat.should_animate_terminal_title_spinner());";
      Act "chat.local_settings.tui.effects.title = false;";
      Act "chat.refresh_terminal_title();";
      Check "assert_eq!( chat.last_terminal_title, Some(\"[ ! ] Action \
       Required | project\".into()) );";
      Check "assert!(!chat.should_animate_terminal_title_action_required());" ]

(* src/chatwidget/tests/terminal_title.rs:265 *)
let terminal_title_activity_indicators_do_not_animate_when_animations_are_disabled () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.tui.animations = false;";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.terminal_title_animation_origin = Instant::now() - \
       std::time::Duration::from_millis(1500);";
      Act "chat.refresh_terminal_title();";
      Check "assert_eq!(chat.last_terminal_title, \
       Some(\"project\".to_string()));";
      Act "handle_exec_approval_request(&mut chat, \"sub-no-animations\", \
       request);";
      Act "chat.pre_draw_tick();";
      Check "assert_eq!( chat.last_terminal_title, Some(\"[ ! ] Action \
       Required | project\".to_string()) );";
      Check "assert!(!chat.should_animate_terminal_title_action_required());" ]

(* src/chatwidget/tests/terminal_title.rs:302 *)
let thread_identity_renders_names_and_fallbacks_on_both_surfaces () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = \
       Some(ThreadId::from_string(\"550e8400-e29b-41d4-a716-446655440000\").unwrap());";
      Act "chat.local_settings.tui.animations = false;";
      Setup "let mut rendered = Vec::new();";
      Act "for (mode, name) in [ (crate::ThreadParamsMode::Embedded, \
       None), (crate::ThreadParamsMode::Embedded, Some(\"Fix login \
       timeout\")), (crate::ThreadPara...";
      Act "chat.thread_params_mode = mode;";
      Snapshot "insta::assert_snapshot!(\"thread_identity_status_surfaces\", \
       rendered.join(\"\\n\\n\"));";
      Act "chat.thread_name = Some(\" \".to_string());";
      Check "assert_eq!( \
       chat.status_line_value_for_item(StatusLineItem::ThreadName), \
       None );";
      Check "assert_eq!( \
       chat.terminal_title_value_for_item(TerminalTitleItem::ThreadName, \
       Instant::now()), None );" ]

(* ---- src/chatwidget/tests/tool_activity_tests.rs ---- *)

(* src/chatwidget/tests/tool_activity_tests.rs:4 *)
let image_result_live_and_replay_render_in_the_owning_call () =
  scenario
    [ Setup "let item: AppServerThreadItemPayload = \
       serde_json::from_value(json!({ \"type\": \"mcpToolCall\", \
       \"id\": \"image\", \"server\": \"node_repl\", \"tool\": \
       \"js\", \"s...";
      Setup "let mut outputs = Vec::new();";
      Act "for replay in [false, true] { ... }";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "if replay { ... }";
      Act "chat.replay_thread_item(item.clone(), \"turn-1\".into(), \
       ReplayKind::ThreadSnapshot);";
      Check "assert_eq!(cells.len(), 1);";
      Act "outputs.push(lines_to_single_string(&cells[0]));";
      Check "assert_eq!(outputs[0], outputs[1]);";
      Snapshot "insta::assert_snapshot!(outputs[0]);" ]

(* src/chatwidget/tests/tool_activity_tests.rs:36 *)
let warehouse_item () =
  scenario
    [ Act "serde_json::from_value(json!({ \"type\": \"mcpToolCall\", \
       \"id\": id, \"server\": \"warehouse\", \"tool\": id, \
       \"status\": status, \"arguments\": {}, \"result\": if ..." ]

(* src/chatwidget/tests/tool_activity_tests.rs:50 *)
let mcp_tool_call_progress_preserves_out_of_order_results_in_read_only_history () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.read_only_history = true;";
      Act "drain_insert_history(&mut rx);";
      Act "for id in [\"query\", \"export\"] { ... }";
      Act "chat.on_mcp_tool_call_started(warehouse_item(id, \
       \"inProgress\"), \"turn\".into());";
      Act "chat.on_mcp_tool_call_completed(warehouse_item(\"export\", \
       \"completed\"));";
      Setup "let history = drain_insert_history(&mut rx);";
      Check "assert_eq!(history.len(), 2);";
      Check "assert!(lines_to_single_string(&history[0]).contains(\"query \
       done\"));";
      Check "assert!(lines_to_single_string(&history[1]).contains(\"export \
       done\"));" ]

(* src/chatwidget/tests/tool_activity_tests.rs:67 *)
let mcp_tool_call_progress_updates_only_the_matching_live_row () =
  scenario
    [ Act "use \
       codex_app_server_protocol::McpToolCallProgressNotification;";
      Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread = ThreadId::new();";
      Act "chat.thread_id = Some(thread);";
      Act "// The in-process client may miss turn/started while receiving \
       item/started. chat.turn_lifecycle.last_turn_id = \
       Some(\"previous\".into());";
      Act "chat.local_settings.tui.animations = false;";
      Setup "let history = drain_insert_history(&mut rx);";
      Check "assert_eq!(history.len(), 2);";
      Check "assert_eq!( lines_to_single_string(&history[0]), \"• Called \
       warehouse.query({})\\n └ query done\\n\" );";
      Check "assert_eq!( lines_to_single_string(&history[1]), \"\\n• Called \
       warehouse.export({})\\n └ export done\\n\" );" ]

(* src/chatwidget/tests/tool_activity_tests.rs:165 *)
let mcp_tool_call_progress_follows_a_deferred_start_and_stops_at_interruption () =
  scenario
    [ Act "use \
       codex_app_server_protocol::McpToolCallProgressNotification;";
      Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread = ThreadId::new();";
      Act "chat.thread_id = Some(thread);";
      Act "chat.turn_lifecycle.last_turn_id = Some(\"turn\".into());";
      Act "drain_insert_history(&mut rx);";
      Check "assert!(chat.transcript.active_cell.is_none());";
      Setup "let history = drain_insert_history(&mut rx);";
      Check "assert_eq!(history.len(), 1);";
      Snapshot "insta::assert_snapshot!(lines_to_single_string(&history[0]), \
       @\" • Called warehouse.query({}) └ Error: interrupted \");" ]

(* src/chatwidget/tests/tool_activity_tests.rs:206 *)
let mcp_tool_call_progress_survives_an_interleaved_command () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread = ThreadId::new();";
      Act "chat.thread_id = Some(thread);";
      Act "chat.turn_lifecycle.last_turn_id = Some(\"turn\".into());";
      Act "chat.local_settings.tui.animations = false;";
      Act "drain_insert_history(&mut rx);";
      Check "assert!(chat.transcript.mcp_calls.is_empty());";
      Check "assert_eq!( \
       lines_to_single_string(&row.display_lines(/*width*/ 80)), \"• \
       Called warehouse.query({})\\n └ Query result\\n\" );";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Check "assert!(active_blob(&chat).contains(\"Running sleep 5\"));" ]

(* src/chatwidget/tests/tool_activity_tests.rs:267 *)
let query_item () =
  scenario
    [ Act "serde_json::from_value(json!({ \"type\": \"mcpToolCall\", \
       \"id\": \"call\", \"server\": \"warehouse\", \"tool\": \
       \"query\", \"status\": status, \"arguments\": {}, \"res..." ]

(* src/chatwidget/tests/tool_activity_tests.rs:277 *)
let cloud_recovery_finishes_a_seen_mcp_call_only_in_its_owning_turn () =
  scenario
    [ Act "use codex_app_server_protocol::ThreadItem;";
      Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"current\");";
      Act "chat.on_mcp_tool_call_started(query_item(\"inProgress\"), \
       \"current\".into());";
      Act "chat.flush_active_cell();";
      Setup "let current = Some(\"current\");";
      Act "chat.replay_cloud_recovery( vec![turn], current, \
       &std::collections::HashSet::from([\"call\".to_string()]), \
       &crate::chatwidget::CloudReplayCorrections...";
      Check "assert!(!row.is_pending_tool());";
      Snapshot "insta::assert_snapshot!(lines_to_single_string(&row.display_lines(/*width*/ \
       80)), @\" • Called warehouse.query({}) └ Query result \");" ]

(* src/chatwidget/tests/tool_activity_tests.rs:318 *)
let mcp_calls_release_native_scrollback_when_the_attachment_stops () =
  scenario
    [ Act "use codex_app_server_protocol::ThreadStatus;";
      Act "use \
       codex_app_server_protocol::ThreadStatusChangedNotification;";
      Act "for disconnected in [false, true] { ... }";
      Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread = ThreadId::new();";
      Act "chat.thread_id = Some(thread);";
      Act "chat.pause_unavailable_thread();";
      Snapshot "insta::assert_snapshot!(lines_to_single_string(&row.display_lines(/*width*/ \
       80)), @\" • Calling warehouse.query({}) └ Scanning 12 \
       partitions \");";
      Check "assert!(!row.is_pending_tool());";
      Check "assert!(row.transcript_animation_tick().is_none());" ]

(* src/chatwidget/tests/tool_activity_tests.rs:369 *)
let mcp_result_survives_a_plan_tail_refresh () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.on_plan_delta(\"| Step | Owner |\\n\".to_string());";
      Check "assert!(chat.active_cell_is_stream_tail());";
      Act "chat.on_mcp_tool_call_completed(query_item(\"completed\"));";
      Setup "let rows = drain_insert_history(&mut rx);";
      Check "assert_eq!(rows.len(), 1);";
      Snapshot "insta::assert_snapshot!(lines_to_single_string(&rows[0]), @\" \
       • Called warehouse.query({}) └ Query result \");" ]

(* ---- src/chatwidget/tests/worktree_picker_tests.rs ---- *)

(* src/chatwidget/tests/worktree_picker_tests.rs:9 *)
let slash_new_and_fork_offer_checkout_choices_inside_local_git_repository () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_local_worktree_operations(/*enabled*/ false);";
      Setup "let checkout = tempdir().expect(\"temporary checkout\");";
      Act "std::fs::create_dir(checkout.path().join(\".git\")).expect(\"git \
       directory\");";
      Act "std::fs::write(checkout.path().join(\".git/HEAD\"), \"ref: \
       refs/heads/main\\n\").expect(\"git HEAD\");";
      Act "chat.config.cwd = \
       AbsolutePathBuf::from_absolute_path(checkout.path()).expect(\"absolute \
       checkout\");";
      Act "chat.bottom_pane .set_composer_text(\"/work\".into(), \
       Vec::new(), Vec::new());";
      Setup "let popup = \
       normalize_snapshot_paths(render_bottom_popup(&chat, /*width*/ \
       80));";
      Snapshot "assert_chatwidget_snapshot!(snapshot, popup);";
      Check "assert_eq!(popup.contains(\"/worktree\"), available);" ]

(* src/chatwidget/tests/worktree_picker_tests.rs:108 *)
let slash_worktree_offers_current_or_new_conversation () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let checkout = tempdir().expect(\"temporary checkout\");";
      Act "std::fs::create_dir(checkout.path().join(\".git\")).expect(\"git \
       directory\");";
      Act "std::fs::write(checkout.path().join(\".git/HEAD\"), \"ref: \
       refs/heads/main\\n\").expect(\"git HEAD\");";
      Act "chat.config.cwd = \
       AbsolutePathBuf::from_absolute_path(checkout.path()).expect(\"absolute \
       checkout\");";
      Act "chat.set_local_worktree_operations(/*enabled*/ true);";
      Snapshot "assert_chatwidget_snapshot!(\"worktrees_conversation_choices\", \
       popup);";
      Check "assert!( popup.contains(\"Continue current conversation\"), \
       \"popup: {popup}\" );";
      Check "assert!(popup.contains(\"Start new conversation\"), \"popup: \
       {popup}\");";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/worktree_picker_tests.rs:130 *)
let worktree_browser_actions_and_stale_results () =
  scenario
    [ Act "use crate::worktree_browser::Entry;";
      Act "use crate::worktree_browser::Owner;";
      Act "use crate::worktree_browser::ThreadSummary;";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let checkout = tempdir().unwrap();";
      Act "std::fs::create_dir(checkout.path().join(\".git\")).unwrap();";
      Check "assert_eq!(chat.worktree_popup_request_id, Some(current.id));";
      Act "chat.config.cwd = \
       AbsolutePathBuf::from_absolute_path(checkout.path().join(\"other\")).unwrap();";
      Act "chat.on_managed_worktrees_loaded(current, Ok(Vec::new()));";
      Check "assert!(!chat.bottom_pane.has_active_view());" ]

(* src/chatwidget/tests/worktree_picker_tests.rs:237 *)
let worktree_browser_names_archived_and_missing_owners () =
  scenario
    [ Act "use crate::worktree_browser::Entry;";
      Act "use crate::worktree_browser::Owner;";
      Act "use crate::worktree_browser::ThreadSummary;";
      Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let checkout = tempdir().unwrap();";
      Act "std::fs::create_dir(checkout.path().join(\".git\")).unwrap();";
      Act "chat.show_managed_worktree_actions( request, Entry { root: \
       PathBuf::from(\"/repo/archived\"), cwd: \
       PathBuf::from(\"/repo/archived\"), owner: Owner::Arc...";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!(popup.contains(\"Worktree: Fix settings\"), \"popup: \
       {popup}\");";
      Check "assert!(!popup.contains(\"Resume owner\"));" ]

(* src/chatwidget/tests/worktree_picker_tests.rs:296 *)
let worktree_picker_custom_keys_preserve_draft_and_protect_current_checkout () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let checkout = tempdir().unwrap();";
      Act "std::fs::create_dir(checkout.path().join(\".git\")).unwrap();";
      Act "std::fs::write(checkout.path().join(\".git/HEAD\"), \"ref: \
       refs/heads/main\\n\").unwrap();";
      Act "chat.config.cwd = \
       AbsolutePathBuf::from_absolute_path(checkout.path()).unwrap();";
      Act "chat.set_local_worktree_operations(/*enabled*/ true);";
      Act "chat.confirm_managed_worktree_removal(request, current.root);";
      Check "assert!(chat.no_modal_or_popup_active());";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"Keep this \
       draft\");";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));" ]

let all_scenarios =
  [ complete_subagent ();
    drain_finalized_transcript ();
    subagent_completion_preserves_stream_and_authoritative_answer ();
    interrupted_answer_flushes_queued_subagent_activity ();
    terminal_turn_drains_subagents_without_opening_queued_questions ();
    session_status_follows_existing_lifecycle_state ();
    session_status_detail_uses_only_foreground_activity ();
    daybreak_status_surfaces_follow_the_model_and_thread_preference ();
    goal_clock_refresh_redraws_only_when_elapsed_label_changes ();
    terminal_title_shows_action_required_while_exec_approval_is_pending ();
    terminal_title_action_required_respects_spinner_setting ();
    terminal_title_action_required_blinks_when_animations_are_enabled ();
    terminal_title_activity_indicators_do_not_animate_when_animations_are_disabled ();
    thread_identity_renders_names_and_fallbacks_on_both_surfaces ();
    image_result_live_and_replay_render_in_the_owning_call ();
    warehouse_item ();
    mcp_tool_call_progress_preserves_out_of_order_results_in_read_only_history ();
    mcp_tool_call_progress_updates_only_the_matching_live_row ();
    mcp_tool_call_progress_follows_a_deferred_start_and_stops_at_interruption ();
    mcp_tool_call_progress_survives_an_interleaved_command ();
    query_item ();
    cloud_recovery_finishes_a_seen_mcp_call_only_in_its_owning_turn ();
    mcp_calls_release_native_scrollback_when_the_attachment_stops ();
    mcp_result_survives_a_plan_tail_refresh ();
    slash_new_and_fork_offer_checkout_choices_inside_local_git_repository ();
    slash_worktree_offers_current_or_new_conversation ();
    worktree_browser_actions_and_stale_results ();
    worktree_browser_names_archived_and_missing_owners ();
    worktree_picker_custom_keys_preserve_draft_and_protect_current_checkout () ]
