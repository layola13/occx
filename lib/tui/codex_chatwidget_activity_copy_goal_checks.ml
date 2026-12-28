(* ChatWidget computer/dynamic activity, copy-export and goal checks: body transcription. Upstream:
   src/chatwidget/tests/computer_activity_tests.rs (6),
   src/chatwidget/tests/config_errors_tests.rs (1),
   src/chatwidget/tests/copy_export_picker_tests.rs (5),
   src/chatwidget/tests/dynamic_activity_tests.rs (4),
   src/chatwidget/tests/gateway_organization_notice_tests.rs (1),
   src/chatwidget/tests/goal_menu.rs (12),
   src/chatwidget/tests/goal_validation.rs (11) at 52baeae
   (40 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   computer/dynamic activity grouping live vs replay, config-error
   history, copy/export picker payloads, gateway notice, goal menu
   snapshots/prompts and goal validation submission.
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

(* ---- src/chatwidget/tests/computer_activity_tests.rs ---- *)

(* src/chatwidget/tests/computer_activity_tests.rs:4 *)
let computer_item () =
  scenario
    [ Act "AppServerThreadItemPayload::McpToolCall { environment_id: None, \
       id: id.to_string(), server: \"cua_repl\".to_string(), tool: \
       \"js\".to_string(), status, arguments..." ]

(* src/chatwidget/tests/computer_activity_tests.rs:31 *)
let computer_activity_live_and_replay_group_identically () =
  scenario
    [ Act "use codex_app_server_protocol::McpToolCallStatus;";
      Setup "let mut outputs = Vec::new();";
      Act "for replay in [false, true] { ... }";
      Check "assert_eq!(outputs[0], outputs[1]);";
      Snapshot "insta::assert_snapshot!( \"computer_activity_replayed\", \
       lines_to_single_string(&outputs[0].0) );" ]

(* src/chatwidget/tests/computer_activity_tests.rs:67 *)
let computer_activity_keeps_reasoning_in_order_live_and_replayed () =
  scenario
    [ Act "use codex_app_server_protocol::McpToolCallStatus;";
      Setup "let mut outputs = Vec::new();";
      Act "for replay in [false, true] { ... }";
      Check "assert_eq!(outputs[0], outputs[1]);";
      Snapshot "insta::assert_snapshot!(outputs[0]);" ]

(* src/chatwidget/tests/computer_activity_tests.rs:134 *)
let computer_activity_preserves_boundaries_and_expanded_output () =
  scenario
    [ Act "use codex_app_server_protocol::McpToolCallStatus;";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_mcp_tool_call_completed(computer_item(\"1\", \
       McpToolCallStatus::Completed));";
      Act "chat.prepare_assistant_message();";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert!(lines_to_single_string(&cells[0]).contains(\"Used \
       computer · 1 action\"));";
      Act "chat.on_mcp_tool_call_completed(computer_item(\"2\", \
       McpToolCallStatus::Completed));";
      Setup "let mut other = computer_item(\"other\", \
       McpToolCallStatus::Completed);";
      Act "if let AppServerThreadItemPayload::McpToolCall { server, .. }";
      Act "= &mut other { *server = \"another_server\".to_string(); } \
       chat.on_mcp_tool_call_completed(other);";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 2);" ]

(* src/chatwidget/tests/computer_activity_tests.rs:158 *)
let computer_activity_out_of_order_completion_and_interruption () =
  scenario
    [ Act "use codex_app_server_protocol::McpToolCallStatus;";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_mcp_tool_call_started( computer_item(\"1\", \
       McpToolCallStatus::InProgress), \"turn-1\".into(), );";
      Act "chat.on_mcp_tool_call_started( computer_item(\"2\", \
       McpToolCallStatus::InProgress), \"turn-1\".into(), );";
      Act "chat.on_mcp_tool_call_completed(computer_item(\"2\", \
       McpToolCallStatus::Completed));";
      Check "assert!(active_blob(&chat).contains(\"Using computer\"));";
      Act "chat.finalize_turn();";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1);";
      Snapshot "insta::assert_snapshot!( \
       \"computer_activity_partial_interruption\", \
       lines_to_single_string(&cells[0]) );" ]

(* src/chatwidget/tests/computer_activity_tests.rs:181 *)
let restored_computer_activity_stops_showing_progress_at_idle () =
  scenario
    [ Act "use codex_app_server_protocol::McpToolCallProgressNotification;";
      Act "use codex_app_server_protocol::McpToolCallStatus;";
      Act "use codex_app_server_protocol::ThreadStatus;";
      Act "use codex_app_server_protocol::ThreadStatusChangedNotification;";
      Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread = ThreadId::new();";
      Act "chat.thread_id = Some(thread);";
      Act "chat.on_task_started();";
      Act "chat.turn_lifecycle.running_from_history = true;";
      Act "chat.replay_thread_item( computer_item(\"1\", \
       McpToolCallStatus::InProgress), \"turn\".into(), \
       ReplayKind::ThreadSnapshot, );";
      Act "chat.handle_mcp_progress_now(McpToolCallProgressNotification { \
       thread_id: thread.to_string(), turn_id: \"turn\".into(), item_id: \
       \"1\".into(), message: \"Opening...";
      Check "assert!(active_blob(&chat).contains(\"Opening page\"));" ]

(* ---- src/chatwidget/tests/config_errors_tests.rs ---- *)

(* src/chatwidget/tests/config_errors_tests.rs:4 *)
let chained_config_error_wraps_in_history_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.add_error_message( \"Failed to save default model: \
       config/batchWrite failed in TUI: Invalid configuration: \
       features.fast_mode=true is not supported; allo...";
      Setup "let width = 56;";
      Setup "let height = 8;";
      Setup "let backend = VT100Backend::new(width, height);";
      Setup "let mut term = crate::custom_terminal::Terminal::with_options(b\
       ackend).expect(\"terminal\");";
      Act "term.set_viewport_area(ratatui::layout::Rect::new(0, 0, width, \
       height));";
      Act "for lines in drain_insert_history(&mut rx) { ... }";
      Snapshot "assert_chatwidget_snapshot!( \
       \"chained_config_error_wraps_in_history_snapshot\", \
       normalize_snapshot_paths(term.backend().vt100().screen().contents())\
        );" ]

(* ---- src/chatwidget/tests/copy_export_picker_tests.rs ---- *)

(* src/chatwidget/tests/copy_export_picker_tests.rs:9 *)
let whole_response_copy_uses_followup_labels () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Setup "let directive = r#\":codex-followup[**Inspect \
       items[0]**]{prompt=\"private\"}\"#;";
      Setup "let literal = format!(\"\\n\\n`{directive}`\\n\\n```text\\n{dir\
       ective}\\n```\\n\\n:codex-followup[unfinished\");";
      Setup "let source = format!(\"- {directive}{literal}\");";
      Setup "let expected = format!(\"- **Inspect items[0]**{literal}\");";
      Act "replay_agent_message( &mut chat, \"followups\", source.clone(), \
       ReplayKind::ThreadSnapshot, );";
      Setup "let shortcut = match chat.prepare_last_response_copy() { \
       crate::chatwidget::KeyEventAction::CopyLastResponse(text) => \
       Some(text.to_string()), _ => None, };";
      Check "assert_eq!(shortcut, Some(expected.clone()));";
      Act "chat.show_copy_picker();";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let copied = std::iter::from_fn(|| \
       rx.try_recv().ok()).find_map(|event| match event { \
       AppEvent::CopySelection { text, format, .. } => \
       Some((text.to_string(),..." ]

(* src/chatwidget/tests/copy_export_picker_tests.rs:39 *)
let completed_response_copy_preserves_markdown_line_endings () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Setup "let markdown = \"Hard break: \\nstarts a new \
       line.\\n\\n```text\\ncode with trailing spaces \\n```\";";
      Act "replay_agent_message( &mut chat, \"hard-break\", \
       format!(\"{markdown}\\n\\n::git-stage{{cwd=\\\"/repo\\\"}}\"), \
       ReplayKind::ThreadSnapshot, );";
      Act "chat.show_copy_picker();";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let copied = std::iter::from_fn(|| \
       rx.try_recv().ok()).find_map(|event| match event { \
       AppEvent::CopySelection { text, format, .. } => \
       Some((text.to_string(),...";
      Check "assert_eq!(copied, Some((markdown.to_string(), \
       CopyFormat::Markdown)));";
      Act "insta::assert_debug_snapshot!(crate::clipboard_html::render_markd\
       own( chat.transcript.last_agent_markdown.as_deref().unwrap() ), \
       @r#\"\"<p>Hard break:<br />\\ns..." ]

(* src/chatwidget/tests/copy_export_picker_tests.rs:62 *)
let copy_export_picker_custom_keys_preserve_payloads_and_composer_draft () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "keymap.list.accept = vec![key_hint::plain(KeyCode::F(/*n*/ 3))];";
      Act "keymap.list.cancel = vec![key_hint::plain(KeyCode::F(/*n*/ 2))];";
      Act "chat.bottom_pane.set_keymap_bindings(&keymap);";
      Act "chat.bottom_pane .set_composer_text(\"Keep this draft\".into(), \
       Vec::new(), Vec::new());";
      Setup "let source = \"A long preview with 日本語 and cafe\\u{301}; keep \
       all of it. \".repeat(/*n*/ 4);";
      Act "chat.transcript.last_agent_markdown = Some(source.clone());";
      Act "chat.show_copy_picker();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!(popup.contains(\"...\"), \"{popup}\");" ]

(* src/chatwidget/tests/copy_export_picker_tests.rs:192 *)
let owned_copy_opens_transcript_selection () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Owned;";
      Setup "let markdown = \"Latest **response**\\n\\n```sh\\necho hello \
       \\n```\";";
      Act "chat.transcript.last_agent_markdown = Some(markdown.into());";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Act "chat.handle_key_event(KeyCode::Esc.into());";
      Act "chat.dispatch_command(SlashCommand::Copy);";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, AppEvent::SelectTranscriptCopy { .. \
       })) );";
      Check "assert!(chat.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/copy_export_picker_tests.rs:208 *)
let completed_copy_source_survives_replay_and_stream_consolidation () =
  scenario
    [ Setup "let source = \"Intro\\r\\n\\r\\n```sh\\r\\necho x \
       \\r\\n```\\r\\n\";";
      Act "for replay in [false, true] { ... }" ]

(* ---- src/chatwidget/tests/dynamic_activity_tests.rs ---- *)

(* src/chatwidget/tests/dynamic_activity_tests.rs:15 *)
let dynamic_item () =
  scenario
    [ Setup "let completed = status != DynamicToolCallStatus::InProgress;";
      Act "AppServerThreadItemPayload::DynamicToolCall { id: \
       id.to_string(), namespace: Some(\"test\".to_string()), tool: \
       \"lookup\".to_string(), arguments: json!({ \"id\": i..." ]

(* src/chatwidget/tests/dynamic_activity_tests.rs:34 *)
let terminal_dynamic_activity_retains_calls_across_both_fallbacks () =
  scenario
    [ Setup "let mut outputs = Vec::new();";
      Act "for (owned_enabled, alternate_screen) in [(false, \
       AltScreenMode::Always), (true, AltScreenMode::Never)] { ... }";
      Check "assert_eq!(outputs[0], outputs[1]);";
      Snapshot "insta::assert_snapshot!( \
       lines_to_single_string(&outputs[0]), @\" • Failed test.lookup · \
       25ms └ Result for call-1 • Called test.lookup · 25ms └ Result for \
       cal..." ]

(* src/chatwidget/tests/dynamic_activity_tests.rs:86 *)
let owned_dynamic_activity_updates_the_retained_row_after_config_refresh () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = TranscriptMode::Owned;";
      Act "chat.config.tui_fullscreen_transcript = false;";
      Act "drain_insert_history(&mut rx);";
      Act "chat.on_dynamic_tool_item(dynamic_item(\"call-1\", \
       DynamicToolCallStatus::InProgress));";
      Setup "let retained = std::iter::from_fn(|| rx.try_recv().ok()) \
       .filter_map(|event| match event { AppEvent::InsertHistoryCell(cell) \
       => Some(cell), _ => None, }) .co...";
      Check "assert_eq!(retained.len(), 1);";
      Check "assert_eq!( lines_to_single_string(&retained[0].display_lines(/\
       *width*/ 80)), \"• Calling test.lookup\\n\", );";
      Act "chat.on_dynamic_tool_item(dynamic_item(\"call-1\", \
       DynamicToolCallStatus::Completed));";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Check "assert!(chat.transcript.dynamic_calls.is_empty());";
      Check "assert_eq!( lines_to_single_string(&retained[0].display_lines(/\
       *width*/ 80)), \"• Called test.lookup · 25ms\\n └ Result for \
       call-1\\n\", );" ]

(* src/chatwidget/tests/dynamic_activity_tests.rs:115 *)
let turn_finalization_drains_lifecycle_queue_before_interrupting_remaining_calls () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "drain_insert_history(&mut events);";
      Act "chat.interrupts.push_user_input(UserInputRequest { request_id: \
       codex_app_server_protocol::RequestId::String(\"question-1\".to_strin\
       g()), thread_id: codex_proto...";
      Act "chat.interrupts .push_item_started(dynamic_item(\"completed\", \
       DynamicToolCallStatus::InProgress));";
      Act "chat.interrupts .push_item_completed(dynamic_item(\"completed\", \
       DynamicToolCallStatus::Completed));";
      Act "chat.interrupts.push_item_started(dynamic_item( \"unfinished\", \
       DynamicToolCallStatus::InProgress, ));";
      Act "chat.finalize_turn();";
      Check "assert!(chat.interrupts.has_pending_prompt());";
      Check "assert!(!chat.bottom_pane.has_active_view());";
      Setup "let cells = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { AppEvent::InsertHistoryCell(cell) \
       if cell.as_any().is::<history_c...";
      Check "assert_eq!(cells.len(), 2);";
      Check "assert!(chat.transcript.dynamic_calls.is_empty());" ]

(* ---- src/chatwidget/tests/gateway_organization_notice_tests.rs ---- *)

(* src/chatwidget/tests/gateway_organization_notice_tests.rs:8 *)
let informational_notice () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(Some(\"test-model-a\")).await;";
      Setup "let params = DismissOrganizationMessageParams { scope_id: \
       \"gateway-employee\".into(), message_id: \"announcement-1\".into(), \
       };";
      Setup "let mut notice = Notice { params: params.clone(), body: \"Do \
       not submit customer secrets.\\nUse the approved company \
       tools.\".into(), presented: false, dismisse...";
      Check "assert_eq!( chat.sync_gateway_organization_notice(Some(&mut \
       notice)), None );";
      Snapshot "insta::assert_snapshot!(normalize_snapshot_paths(render_bott\
       om_popup( &chat, /*width*/ 70 )));";
      Check "assert_eq!( chat.sync_gateway_organization_notice(Some(&mut \
       notice)), None );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('1'), \
       KeyModifiers::NONE));";
      Check "assert!( matches!(events.try_recv(), \
       Ok(AppEvent::OpenOrganizationAnnouncement { body }) if body == \
       notice.body) );";
      Check "assert_eq!( chat.sync_gateway_organization_notice(Some(&mut \
       notice)), None );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Check "assert_eq!( chat.sync_gateway_organization_notice(Some(&mut \
       notice)), Some(params) );";
      Check "assert!(!render_bottom_popup(&chat, /*width*/ \
       70).contains(\"Organization announcement\"));" ]

(* ---- src/chatwidget/tests/goal_menu.rs ---- *)

(* src/chatwidget/tests/goal_menu.rs:4 *)
let goal_menu_active_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.show_goal_summary(test_goal( thread_id, \
       AppThreadGoalStatus::Active, /*token_budget*/ Some(80_000), ));";
      Snapshot "assert_chatwidget_snapshot!(\"goal_menu_active\", \
       rendered_goal_summary(&mut rx));" ]

(* src/chatwidget/tests/goal_menu.rs:18 *)
let goal_menu_paused_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.show_goal_summary(test_goal( thread_id, \
       AppThreadGoalStatus::Paused, /*token_budget*/ None, ));";
      Snapshot "assert_chatwidget_snapshot!(\"goal_menu_paused\", \
       rendered_goal_summary(&mut rx));" ]

(* src/chatwidget/tests/goal_menu.rs:32 *)
let goal_menu_budget_limited_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.show_goal_summary(test_goal( thread_id, \
       AppThreadGoalStatus::BudgetLimited, /*token_budget*/ Some(80_000), \
       ));";
      Snapshot "assert_chatwidget_snapshot!(\"goal_menu_budget_limited\", \
       rendered_goal_summary(&mut rx));" ]

(* src/chatwidget/tests/goal_menu.rs:46 *)
let resume_paused_goal_prompt_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.show_resume_paused_goal_prompt( thread_id, \"Keep improving \
       the bare goal command until it feels calm and \
       useful.\".to_string(), );";
      Snapshot "assert_chatwidget_snapshot!( \"resume_paused_goal_prompt\", \
       render_bottom_popup(&chat, /*width*/ 100) );" ]

(* src/chatwidget/tests/goal_menu.rs:62 *)
let goal_edit_prompt_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.show_goal_edit_prompt( thread_id, test_goal( thread_id, \
       AppThreadGoalStatus::Active, /*token_budget*/ Some(80_000), ), );";
      Snapshot "assert_chatwidget_snapshot!( \"goal_edit_prompt\", \
       render_bottom_popup(&chat, /*width*/ 100) );" ]

(* src/chatwidget/tests/goal_menu.rs:82 *)
let goal_edit_prompt_submits_preserved_status_and_budget () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.show_goal_edit_prompt( thread_id, test_goal( thread_id, \
       AppThreadGoalStatus::Paused, /*token_budget*/ Some(80_000), ), );";
      Act "chat.handle_paste(\" with clearer wording\".to_string());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "match rx.try_recv() { Ok(AppEvent::SetThreadGoalDraft { \
       thread_id: event_thread_id, draft, mode: \
       crate::app_event::ThreadGoalSetMode::UpdateExisting { status...";
      Check "assert!(chat.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/goal_menu.rs:121 *)
let goal_edit_prompt_preserves_resumable_stopped_statuses () =
  scenario
    [ Act "for stopped_status in [ AppThreadGoalStatus::Blocked, \
       AppThreadGoalStatus::UsageLimited, ] { ... }" ]

(* src/chatwidget/tests/goal_menu.rs:157 *)
let goal_edit_prompt_resets_terminal_status_to_active () =
  scenario
    [ Setup "let cases = [ AppThreadGoalStatus::BudgetLimited, \
       AppThreadGoalStatus::Complete, ];";
      Act "for terminal_status in cases { ... }" ]

(* src/chatwidget/tests/goal_menu.rs:195 *)
let resume_paused_goal_prompt_default_resumes_goal () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.show_resume_paused_goal_prompt(thread_id, \"Finish the \
       paused goal.\".to_string());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "match rx.try_recv() { Ok(AppEvent::SetThreadGoalStatus { \
       thread_id: event_thread_id, status, }) => { \
       assert_eq!(event_thread_id, thread_id); assert_eq!(statu...";
      Check "assert!(chat.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/goal_menu.rs:216 *)
let resume_paused_goal_prompt_can_leave_goal_paused () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.show_resume_paused_goal_prompt(thread_id, \"Finish the \
       paused goal.\".to_string());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert!(matches!(rx.try_recv(), Err(TryRecvError::Empty)));";
      Check "assert!(chat.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/goal_menu.rs:228 *)
let test_goal () =
  scenario
    [ Act "AppThreadGoal { thread_id: thread_id.to_string(), objective: \
       \"Keep improving the bare goal command until it feels calm and \
       useful.\" .to_string(), status, tok..." ]

(* src/chatwidget/tests/goal_menu.rs:246 *)
let rendered_goal_summary () =
  scenario
    [ Act "drain_insert_history(rx) .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<Vec<_>>() .join(\"\\n\")" ]

(* ---- src/chatwidget/tests/goal_validation.rs ---- *)

(* src/chatwidget/tests/goal_validation.rs:5 *)
let complete_turn_with_message () =
  scenario
    [ Act "if let Some(message) = message { complete_assistant_message( \
       chat, &format!(\"{turn_id}-message\"), message, \
       Some(MessagePhase::FinalAnswer), ); }";
      Act "handle_turn_completed(chat, turn_id, /*duration_ms*/ None);" ]

(* src/chatwidget/tests/goal_validation.rs:17 *)
let submit_composer_text () =
  scenario
    [ Act "chat.bottom_pane .set_composer_text(text.to_string(), \
       Vec::new(), Vec::new());";
      Act "submit_current_composer(chat);" ]

(* src/chatwidget/tests/goal_validation.rs:23 *)
let submit_current_composer () =
  scenario
    [ Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));" ]

(* src/chatwidget/tests/goal_validation.rs:29 *)
let queue_composer_text_with_tab () =
  scenario
    [ Act "chat.bottom_pane .set_composer_text(text.to_string(), \
       Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, \
       KeyModifiers::NONE));" ]

(* src/chatwidget/tests/goal_validation.rs:35 *)
let next_goal_objective () =
  scenario
    [ Act "loop { let event = rx.try_recv().expect(\"expected goal \
       objective event\"); if let AppEvent::SetThreadGoalDraft { \
       thread_id, draft, .. } = event { assert_eq!(t..." ]

(* src/chatwidget/tests/goal_validation.rs:52 *)
let goal_slash_command_accepts_objective_at_limit () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_traditional_goals(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Setup "let objective = \"x\".repeat(MAX_THREAD_GOAL_OBJECTIVE_CHARS);";
      Setup "let command = format!(\"/goal {objective}\");";
      Act "submit_composer_text(&mut chat, &command);";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Setup "let event = rx.try_recv().expect(\"expected goal objective \
       event\");";
      Setup "let AppEvent::SetThreadGoalDraft { thread_id: \
       actual_thread_id, draft, .. } = event else { panic!(\"expected \
       SetThreadGoalDraft, got {event:?}\"); };";
      Check "assert_eq!(actual_thread_id, thread_id);";
      Check "assert_eq!(draft.objective, objective);" ]

(* src/chatwidget/tests/goal_validation.rs:78 *)
let goal_slash_command_accepts_multiline_objective_after_blank_first_line () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_traditional_goals(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Setup "let objective = \"follow these instructions\\npreserve this \
       detail\";";
      Act "submit_composer_text(&mut chat, &format!(\"/goal \
       \\n\\n{objective}\"));";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Setup "let event = rx.try_recv().expect(\"expected goal objective \
       event\");";
      Setup "let AppEvent::SetThreadGoalDraft { thread_id: \
       actual_thread_id, draft, .. } = event else { panic!(\"expected \
       SetThreadGoalDraft, got {event:?}\"); };";
      Check "assert_eq!(actual_thread_id, thread_id);";
      Check "assert_eq!(draft.objective, objective);";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/goal_validation.rs:103 *)
let goal_slash_command_emits_oversized_objective () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_traditional_goals(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Setup "let objective = \"x\".repeat(MAX_THREAD_GOAL_OBJECTIVE_CHARS + \
       1);";
      Act "submit_composer_text(&mut chat, &format!(\"/goal {objective}\"));";
      Check "assert_eq!(next_goal_objective(&mut rx, thread_id), objective);";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/goal_validation.rs:117 *)
let goal_slash_command_preserves_large_pasted_objective () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_traditional_goals(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Setup "let objective = \"x\".repeat(MAX_THREAD_GOAL_OBJECTIVE_CHARS + \
       1);";
      Act "chat.bottom_pane .set_composer_text(\"/goal \".to_string(), \
       Vec::new(), Vec::new());";
      Act "chat.handle_paste(objective.clone());";
      Check "assert!( chat.bottom_pane.composer_text().contains(\"[Pasted \
       Content\"), \"expected large paste placeholder in composer\" );";
      Act "submit_current_composer(&mut chat);";
      Setup "let draft = next_goal_draft(&mut rx, thread_id);";
      Check "assert_eq!(draft.pending_pastes[0].1, objective);";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/goal_validation.rs:139 *)
let queued_goal_slash_command_emits_oversized_objective_and_stops_queue () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_traditional_goals(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Setup "let objective = \"x\".repeat(MAX_THREAD_GOAL_OBJECTIVE_CHARS + \
       1);";
      Act "queue_composer_text_with_tab(&mut chat, &format!(\"/goal \
       {objective}\"));";
      Act "queue_composer_text_with_tab(&mut chat, \"continue\");";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 2);";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", Some(\"done\"));";
      Check "assert_eq!(next_goal_objective(&mut rx, thread_id), objective);";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);" ]

(* src/chatwidget/tests/goal_validation.rs:159 *)
let goal_slash_command_emits_only_inserted_paste_text_element () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_traditional_goals(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Setup "let paste = \"x\".repeat(1_001);";
      Setup "let placeholder = format!(\"[Pasted Content {} chars]\", \
       paste.chars().count());";
      Act "chat.bottom_pane.set_composer_text( format!(\"/goal keep literal \
       {placeholder} and \"), Vec::new(), Vec::new(), );";
      Act "chat.handle_paste(paste.clone());";
      Act "submit_current_composer(&mut chat);";
      Setup "let draft = next_goal_draft(&mut rx, thread_id);";
      Check "assert!( draft .objective .contains(&format!(\"keep literal \
       {placeholder} and {placeholder}\")), \"expected literal placeholder \
       and inserted paste placeholder,...";
      Check "assert_eq!(draft.pending_pastes, vec![(placeholder, paste)]);" ]

let all_scenarios =
  [ computer_item ();
    computer_activity_live_and_replay_group_identically ();
    computer_activity_keeps_reasoning_in_order_live_and_replayed ();
    computer_activity_preserves_boundaries_and_expanded_output ();
    computer_activity_out_of_order_completion_and_interruption ();
    restored_computer_activity_stops_showing_progress_at_idle ();
    chained_config_error_wraps_in_history_snapshot ();
    whole_response_copy_uses_followup_labels ();
    completed_response_copy_preserves_markdown_line_endings ();
    copy_export_picker_custom_keys_preserve_payloads_and_composer_draft ();
    owned_copy_opens_transcript_selection ();
    completed_copy_source_survives_replay_and_stream_consolidation ();
    dynamic_item ();
    terminal_dynamic_activity_retains_calls_across_both_fallbacks ();
    owned_dynamic_activity_updates_the_retained_row_after_config_refresh ();
    turn_finalization_drains_lifecycle_queue_before_interrupting_remaining_calls ();
    informational_notice ();
    goal_menu_active_snapshot ();
    goal_menu_paused_snapshot ();
    goal_menu_budget_limited_snapshot ();
    resume_paused_goal_prompt_snapshot ();
    goal_edit_prompt_snapshot ();
    goal_edit_prompt_submits_preserved_status_and_budget ();
    goal_edit_prompt_preserves_resumable_stopped_statuses ();
    goal_edit_prompt_resets_terminal_status_to_active ();
    resume_paused_goal_prompt_default_resumes_goal ();
    resume_paused_goal_prompt_can_leave_goal_paused ();
    test_goal ();
    rendered_goal_summary ();
    complete_turn_with_message ();
    submit_composer_text ();
    submit_current_composer ();
    queue_composer_text_with_tab ();
    next_goal_objective ();
    goal_slash_command_accepts_objective_at_limit ();
    goal_slash_command_accepts_multiline_objective_after_blank_first_line ();
    goal_slash_command_emits_oversized_objective ();
    goal_slash_command_preserves_large_pasted_objective ();
    queued_goal_slash_command_emits_oversized_objective_and_stops_queue ();
    goal_slash_command_emits_only_inserted_paste_text_element () ]
