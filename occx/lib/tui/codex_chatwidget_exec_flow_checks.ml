(* ChatWidget exec-flow checks: body transcription. Upstream:
   src/chatwidget/tests/exec_flow.rs at 52baeae (54 declarations), as
   ordered setup/act/check/snapshot step scenarios over the already-
   transcribed bodies: exec cell begin/end, unified-exec output, command
   approval flow and exec history rendering.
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

(* ---- src/chatwidget/tests/exec_flow.rs ---- *)

(* src/chatwidget/tests/exec_flow.rs:6 *)
let external_writer_snapshot_freezes_active_command_and_mcp_rows () =
  scenario
    [ Setup "let mut rendered = Vec::new();";
      Act "for active_mcp in [false, true] { ... }";
      Setup "let (mut chat, _events, _operations) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "if active_mcp { ... }";
      Setup "let calls = ActiveMcpCalls::default();";
      Act "if active_mcp { ... }";
      Check "assert!(cell.transcript_animation_tick().is_none());";
      Check "assert!(!cell.is_pending_tool());";
      Snapshot "insta::assert_snapshot!(rendered.join(\"\\n---\\n\"));" ]

(* src/chatwidget/tests/exec_flow.rs:55 *)
let replayed_background_terminals_belong_to_the_displayed_thread () =
  scenario
    [ Setup "let (mut parent, _events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let inherited = begin_unified_exec_startup(&mut parent, \
       \"parent-call\", \"42\", \"sleep 100\");";
      Setup "let (mut fork, mut events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "fork.replay_thread_item( inherited, \"turn-1\".into(), \
       ReplayKind::ResumeInitialMessages, );";
      Act "// A resumed fork can have terminals of its own alongside the \
       inherited command history. let request_id = \
       fork.begin_background_terminal_restore();";
      Setup "let live = codex_app_server_protocol::ThreadBackgroundTerminal \
       { item_id: \"child-call\".into(), process_id: \"43\".into(), \
       command: \"sleep 200\".into()...";
      Act "fork.on_exec_command_output_delta(\"child-call\", chunk);";
      Act "fork.add_ps_output();";
      Setup "let history = drain_insert_history(&mut events) .iter() \
       .map(|lines| lines_to_single_string(lines)) \
       .collect::<String>();";
      Snapshot "insta::assert_snapshot!(history, @r\" /ps Background terminals \
       • sleep 200 ↳ Warning 100% Done \");" ]

(* src/chatwidget/tests/exec_flow.rs:110 *)
let replayed_command_completion_preserves_tracking_without_duplicate_starts () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Setup "let token = \"eHh4\".repeat(448);";
      Setup "let command = format!(\"printf '%s' '{token}' | base64 -d | \
       git apply --whitespace=nowarn\");";
      Setup "let mut item = begin_unified_exec_startup(&mut chat, \
       \"call-replay\", \"process-replay\", &command);";
      Act "if let AppServerThreadItemPayload::CommandExecution { ... }";
      Setup "let history = drain_insert_history_with(&mut rx, |cell| \
       cell.display_lines(u16::MAX));";
      Check "assert_eq!(history.len(), 1);";
      Setup "let rendered = \
       lines_to_single_string(&history[0]).replace(&token, \
       \"<base64>\");";
      Snapshot "insta::assert_snapshot!(rendered, @r\" • Ran printf '%s' \
       '<base64>' | base64 -d | git apply --whitespace=nowarn └ (no \
       output) \");" ]

(* src/chatwidget/tests/exec_flow.rs:143 *)
let replayed_completion_preserves_unrelated_running_command () =
  scenario
    [ Act "for active_mcp in [false, true] { ... }";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Setup "let mut completed = begin_exec(&mut chat, \"call-running\", \
       \"sleep 5\");";
      Act "if active_mcp { ... }";
      Setup "let calls = ActiveMcpCalls::default();";
      Act "id, command, status, ..";
      Act "= &mut completed { *id = \"call-completed\".to_string(); \
       *command = \"printf completed\".to_string(); *status = \
       AppServerCommandExecutionStatus::Comple...";
      Check "assert_eq!(drain_insert_history(&mut rx).len(), 1);";
      Check "assert!(active_blob(&chat).contains(if active_mcp { \
       \"Calling\" } else { \"Running sleep 5\" }));" ]

(* src/chatwidget/tests/exec_flow.rs:186 *)
let failed_exploration_keeps_overlapping_commands_active_until_all_finish () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Setup "let failed = begin_exec(&mut chat, \"call-failed\", \"ls \
       missing\");";
      Setup "let running = begin_exec(&mut chat, \"call-running\", \"cat \
       foo.txt\");";
      Act "end_exec(&mut chat, failed, \"\", \"missing\\n\", \
       /*exit_code*/ 1);";
      Setup "let followup = begin_exec(&mut chat, \"call-followup\", \"cat \
       bar.txt\");";
      Snapshot "insta::assert_snapshot!(active_blob(&chat), @r\" • Explored └ \
       List missing (exit 1) Read foo.txt, bar.txt \");";
      Setup "let later = begin_exec(&mut chat, \"call-after-failure\", \
       \"cat later.txt\");";
      Act "end_exec(&mut chat, later, \"later\\n\", \"\", /*exit_code*/ \
       0);";
      Snapshot "insta::assert_snapshot!(active_blob(&chat), @r\" • Explored └ \
       List missing (exit 1) Read foo.txt, bar.txt, later.txt \");" ]

(* src/chatwidget/tests/exec_flow.rs:225 *)
let exploration_nonzero_exits_remain_visible_beside_successful_reads () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "for (id, command, exit_code) in [ (\"read\", \"cat \
       first.txt\", 0), (\"missing\", \"cat missing.txt\", 1), \
       (\"later\", \"cat later.txt\", 0), (\"search\", \"rg ab...";
      Setup "let item = begin_exec(&mut chat, id, command);";
      Act "end_exec(&mut chat, item, \"\", \"\", exit_code);";
      Snapshot "insta::assert_snapshot!(active_blob(&chat));";
      Snapshot "insta::assert_snapshot!( \
       \"compact_exploration_with_failures\", chat.transcript \
       .active_cell .as_ref() .unwrap() \
       .compact_hyperlink_lines(/*width*/ 2...";
      Setup "let statuses = chat .transcript .active_cell .as_ref() \
       .unwrap() .display_lines(/*width*/ 80) .into_iter() \
       .flat_map(|line| line.spans) .filter(|sp...";
      Check "assert_eq!( statuses, vec![ (\" (exit 1)\".to_string(), \
       Some(ratatui::style::Color::Red)), (\" (exit 1)\".to_string(), \
       None), (\" (exit 2)\".to_string(),..." ]

(* src/chatwidget/tests/exec_flow.rs:276 *)
let exploration_reasoning_during_followup_command_stays_ordered () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let first = begin_exec(&mut chat, \"first\", \"ls\");";
      Act "end_exec(&mut chat, first, \"file.txt\\n\", \"\", \
       /*exit_code*/ 0);";
      Act "chat.on_agent_reasoning_delta(\"Read the file \
       next.\".to_string());";
      Act "chat.on_agent_reasoning_final();";
      Setup "let second = begin_exec(&mut chat, \"second\", \"cat \
       file.txt\");";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Act "end_exec(&mut chat, second, \"contents\\n\", \"\", \
       /*exit_code*/ 0);";
      Setup "let transcript = chat.active_cell_transcript_lines(/*width*/ \
       80).unwrap();";
      Snapshot "insta::assert_snapshot!(lines_to_single_string(&transcript));" ]

(* src/chatwidget/tests/exec_flow.rs:292 *)
let adjacent_exploration_groups_across_reasoning_live_and_replayed () =
  scenario
    [ Setup "let mut renders = Vec::new();";
      Act "for replay in [false, true] { ... }";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "for (id, script, exit_code) in [ (\"list\", \"ls missing\", \
       1), (\"read\", \"cat index.html\", 0), (\"run\", \"echo \
       boundary\", 0), (\"later\", \"cat later.txt\", ...";
      Setup "let command = vec![\"bash\".to_string(), \"-lc\".to_string(), \
       script.to_string()];";
      Act "render.push('\\n');";
      Act "renders.push(render);";
      Check "assert_eq!(renders[0], renders[1]);";
      Snapshot "insta::assert_snapshot!(renders[0]);" ]

(* src/chatwidget/tests/exec_flow.rs:397 *)
let replayed_commands_preserve_individual_output_and_failure_status () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let cwd = chat.config.cwd.clone();";
      Setup "let replayed_command = |id: &str, output: &str, source: \
       ExecCommandSource| { \
       AppServerThreadItemPayload::CommandExecution { model_context: \
       None, sa...";
      Setup "let mut declined = replayed_command(\"call-declined\", \
       \"declined\", ExecCommandSource::Agent);";
      Setup "let mut failed = replayed_command( \"call-failed\", \
       \"failure\", ExecCommandSource::UnifiedExecStartup, );";
      Act "if let AppServerThreadItemPayload::CommandExecution { ... }";
      Setup "let cells = std::iter::from_fn(|| rx.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) => Some(cell.transcript_l...";
      Check "assert_eq!(cells.len(), 4);";
      Setup "let transcript = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(transcript, @r\"$ printf first first ✓ \
       • 5ms $ printf second second ✓ • 5ms $ printf failure failure \
       ✗ (7) • 5ms $ printf de..." ]

(* src/chatwidget/tests/exec_flow.rs:496 *)
let unified_exec_begin_restores_status_indicator_after_preamble () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Check "assert_eq!(chat.bottom_pane.status_indicator_visible(), true);";
      Act "// Simulate a hidden status row during an active turn. \
       chat.bottom_pane.hide_status_indicator();";
      Check "assert_eq!(chat.bottom_pane.status_indicator_visible(), \
       false);";
      Check "assert_eq!(chat.bottom_pane.is_task_running(), true);";
      Act "begin_unified_exec_startup(&mut chat, \"call-1\", \"proc-1\", \
       \"sleep 2\");";
      Check "assert_eq!(chat.bottom_pane.status_indicator_visible(), true);" ]

(* src/chatwidget/tests/exec_flow.rs:513 *)
let unified_exec_begin_restores_working_status_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "chat.on_agent_message_delta(\"Preamble line\\n\".to_string());";
      Act "chat.on_commit_tick();";
      Act "drain_insert_history(&mut rx);";
      Act "begin_unified_exec_startup(&mut chat, \"call-1\", \"proc-1\", \
       \"sleep 2\");";
      Setup "let height = chat.desired_height(width);";
      Setup "let mut terminal = \
       ratatui::Terminal::new(ratatui::backend::TestBackend::new(width, \
       height)) .expect(\"create terminal\");";
      Act "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw chatwidget\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"unified_exec_begin_restores_working_status\", \
       normalized_backend_snapshot(terminal.backend()) );" ]

(* src/chatwidget/tests/exec_flow.rs:537 *)
let exec_history_cell_shows_working_then_completed () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// Begin command let begin = begin_exec(&mut chat, \"call-1\", \
       \"echo done\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 0, \"no exec cell should have been \
       flushed yet\");";
      Act "// End command successfully end_exec(&mut chat, begin, \
       \"done\", \"\", /*exit_code*/ 0);";
      Setup "let cells = drain_insert_history(&mut rx);";
      Act "// Inspect the flushed exec cell rendering. let lines = \
       &cells[0];";
      Setup "let blob = lines_to_single_string(lines);";
      Check "// New behavior: no glyph markers; ensure command is shown and \
       no panic. assert!( blob.contains(\"• Ran\"), \"expected \
       summary header present: {blob:?...";
      Check "assert!( blob.contains(\"echo done\"), \"expected command text \
       to be present: {blob:?}\" );" ]

(* src/chatwidget/tests/exec_flow.rs:567 *)
let exec_history_cell_shows_working_then_failed () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// Begin command let begin = begin_exec(&mut chat, \"call-2\", \
       \"false\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 0, \"no exec cell should have been \
       flushed yet\");";
      Act "// End command with failure end_exec(&mut chat, begin, \"\", \
       \"Bloop\", /*exit_code*/ 2);";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let lines = &cells[0];";
      Setup "let blob = lines_to_single_string(lines);";
      Check "assert!( blob.contains(\"• Ran false\"), \"expected command \
       and header text present: {blob:?}\" );";
      Check "assert!(blob.to_lowercase().contains(\"bloop\"), \"expected \
       error text\");" ]

(* src/chatwidget/tests/exec_flow.rs:591 *)
let exec_end_without_begin_uses_event_command () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let command = vec![ \"bash\".to_string(), \"-lc\".to_string(), \
       \"echo orphaned\".to_string(), ];";
      Setup "let command_actions = \
       codex_shell_command::parse_command::parse_command(&command) \
       .into_iter() .map(|parsed| \
       AppServerCommandAction::from_core_with...";
      Setup "let cwd = chat.config.cwd.clone();";
      Act "handle_exec_end( &mut chat, \
       AppServerThreadItemPayload::CommandExecution { model_context: \
       None, sandbox_type: None, executor_environment_id: None, ...";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1, \"expected finalized exec cell to \
       flush\");";
      Setup "let blob = lines_to_single_string(&cells[0]);";
      Check "assert!( blob.contains(\"• Ran echo orphaned\"), \"expected \
       command text to come from event: {blob:?}\" );";
      Check "assert!( !blob.contains(\"call-orphan\"), \"call id should not \
       be rendered when event has the command: {blob:?}\" );" ]

(* src/chatwidget/tests/exec_flow.rs:638 *)
let exec_end_without_begin_does_not_flush_unrelated_running_exploring_cell () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let orphan = begin_unified_exec_startup(&mut chat, \
       \"call-orphan\", \"proc-1\", \"echo repro-marker\");";
      Act "chat.on_task_started();";
      Act "begin_exec(&mut chat, \"call-exploring\", \"cat /dev/null\");";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Check "assert!(active_blob(&chat).contains(\"Read null\"));";
      Setup "let active = active_blob(&chat);";
      Check "assert!( active.contains(\"• Exploring\"), \"expected \
       unrelated exploring call to remain active: {active:?}\" );";
      Check "assert!( active.contains(\"Read null\"), \"expected active \
       exploring command to remain visible: {active:?}\" );";
      Check "assert!( !active.contains(\"echo repro-marker\"), \"orphaned \
       end should not replace the active exploring cell: {active:?}\" \
       );" ]

(* src/chatwidget/tests/exec_flow.rs:679 *)
let exec_end_without_begin_flushes_completed_unrelated_exploring_cell () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let orphan = begin_unified_exec_startup(&mut chat, \
       \"call-after\", \"proc-1\", \"echo after\");";
      Act "chat.on_task_started();";
      Setup "let begin_ls = begin_exec(&mut chat, \"call-ls\", \"ls -la\");";
      Act "end_exec(&mut chat, begin_ls, \"\", \"\", /*exit_code*/ 0);";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Check "assert!( first.contains(\"• Explored\"), \"expected flushed \
       exploring cell: {first:?}\" );";
      Check "assert!( first.contains(\"List ls -la\"), \"expected flushed \
       exploring cell: {first:?}\" );";
      Check "assert!( second.contains(\"• Ran echo after\"), \"expected \
       orphan end entry after flush: {second:?}\" );";
      Check "assert!( chat.transcript.active_cell.is_none(), \"both entries \
       should be finalized\" );" ]

(* src/chatwidget/tests/exec_flow.rs:718 *)
let overlapping_exploring_exec_end_is_not_misclassified_as_orphan () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let begin_ls = begin_exec(&mut chat, \"call-ls\", \"ls -la\");";
      Setup "let begin_cat = begin_exec(&mut chat, \"call-cat\", \"cat \
       foo.txt\");";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Act "end_exec(&mut chat, begin_ls, \"foo.txt\\n\", \"\", \
       /*exit_code*/ 0);";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert!( active.contains(\"List ls -la\"), \"expected first \
       command still grouped: {active:?}\" );";
      Check "assert!( active.contains(\"Read foo.txt\"), \"expected second \
       running command to stay in the same active cell: {active:?}\" \
       );";
      Check "assert!( active.contains(\"• Exploring\"), \"expected grouped \
       exploring header to remain active: {active:?}\" );";
      Act "end_exec(&mut chat, begin_cat, \"hello\\n\", \"\", \
       /*exit_code*/ 0);" ]

(* src/chatwidget/tests/exec_flow.rs:750 *)
let exec_history_shows_unified_exec_startup_commands () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Setup "let begin = begin_exec_with_source( &mut chat, \
       \"call-startup\", \"echo unified exec startup\", \
       ExecCommandSource::UnifiedExecStartup, );";
      Check "assert!( drain_insert_history(&mut rx).is_empty(), \"exec \
       begin should not flush until completion\" );";
      Act "end_exec( &mut chat, begin, \"echo unified exec startup\\n\", \
       \"\", /*exit_code*/ 0, );";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1, \"expected finalized exec cell to \
       flush\");";
      Setup "let blob = lines_to_single_string(&cells[0]);";
      Check "assert!( blob.contains(\"• Ran echo unified exec startup\"), \
       \"expected startup command to render: {blob:?}\" );" ]

(* src/chatwidget/tests/exec_flow.rs:783 *)
let exec_history_shows_unified_exec_tool_calls () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "for (id, command) in [ (\"call-startup\", \"ls\"), ( \
       \"call-search\", \"fd --max-depth 1 --type f -e py . \
       repro/scripts\", ), ] { ... }";
      Setup "let begin = begin_exec_with_source( &mut chat, id, command, \
       ExecCommandSource::UnifiedExecStartup, );";
      Act "end_exec(&mut chat, begin, \"\", \"\", /*exit_code*/ 0);";
      Snapshot "insta::assert_snapshot!(active_blob(&chat), @r\" • Explored └ \
       List ls Search . in scripts \");" ]

(* src/chatwidget/tests/exec_flow.rs:811 *)
let unified_exec_unknown_end_with_active_exploring_cell_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let orphan = begin_unified_exec_startup(&mut chat, \
       \"call-orphan\", \"proc-1\", \"echo repro-marker\");";
      Act "chat.on_task_started();";
      Act "begin_exec(&mut chat, \"call-exploring\", \"cat /dev/null\");";
      Act "end_exec( &mut chat, orphan, \"repro-marker\\n\", \"\", \
       /*exit_code*/ 0, );";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let history = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<String>();";
      Setup "let active = active_blob(&chat);";
      Setup "let snapshot = \
       format!(\"History:\\n{history}\\nActive:\\n{active}\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"unified_exec_unknown_end_with_active_exploring_cell\", \
       snapshot );" ]

(* src/chatwidget/tests/exec_flow.rs:840 *)
let unified_exec_late_exit_updates_the_original_row () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.tui.animations = false;";
      Act "chat.on_task_started();";
      Setup "let slow = begin_unified_exec_startup(&mut chat, \"slow\", \
       \"1\", \"sleep 20; echo marker; exit 1\");";
      Setup "let started = active_blob(&chat);";
      Setup "let quick = begin_unified_exec_startup(&mut chat, \"quick\", \
       \"2\", \"echo quick\");";
      Setup "let native = \
       lines_to_single_string(&crate::terminal_hyperlinks::visible_lines( \
       app.deferred_history_lines.clone(), ));";
      Setup "let finished = app .transcript_cells .iter() .map(|cell| \
       lines_to_single_string(&cell.transcript_lines(/*width*/ 80))) \
       .collect::<String>();";
      Snapshot "assert_chatwidget_snapshot!( \"unified_exec_late_exit\", \
       format!( \"Active\\n{started}\\nNative \
       scrollback\\n{native}\\nTranscript after \
       exit\\n{finished}\"...";
      Act "Ok(())" ]

(* src/chatwidget/tests/exec_flow.rs:887 *)
let unified_exec_interaction_after_task_complete_is_suppressed () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "chat.on_task_complete( /*last_agent_message*/ None, \
       /*completion*/ None, /*from_replay*/ false, );";
      Act "terminal_interaction(&mut chat, \"call-1\", \"proc-1\", \
       \"ls\\n\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert!( cells.is_empty(), \"expected unified exec interaction \
       after task complete to be suppressed\" );" ]

(* src/chatwidget/tests/exec_flow.rs:904 *)
let unified_exec_wait_after_final_agent_message_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "begin_unified_exec_startup(&mut chat, \"call-wait\", \
       \"proc-1\", \"cargo test -p codex-core\");";
      Act "terminal_interaction(&mut chat, \"call-wait-stdin\", \
       \"proc-1\", \"\");";
      Act "complete_assistant_message(&mut chat, \"msg-1\", \"Final \
       response.\", /*phase*/ None);";
      Act "handle_turn_completed(&mut chat, \"turn-1\", /*duration_ms*/ \
       None);";
      Setup "let cells = drain_insert_history_transcript_normalized(&mut \
       rx);";
      Setup "let combined = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<String>();";
      Snapshot "assert_chatwidget_snapshot!(\"unified_exec_wait_after_final_agent_message\", \
       combined);" ]

(* src/chatwidget/tests/exec_flow.rs:923 *)
let unified_exec_wait_before_streamed_agent_message_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "begin_unified_exec_startup( &mut chat, \"call-wait-stream\", \
       \"proc-1\", \"cargo test -p codex-core\", );";
      Act "terminal_interaction(&mut chat, \"call-wait-stream-stdin\", \
       \"proc-1\", \"\");";
      Act "handle_agent_message_delta(&mut chat, \"Streaming \
       response.\");";
      Act "handle_turn_completed(&mut chat, \"turn-wait-1\", \
       /*duration_ms*/ None);";
      Setup "let cells = drain_insert_history_transcript_normalized(&mut \
       rx);";
      Setup "let combined = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<String>();";
      Snapshot "assert_chatwidget_snapshot!(\"unified_exec_wait_before_streamed_agent_message\", \
       combined);" ]

(* src/chatwidget/tests/exec_flow.rs:947 *)
let final_worked_for_uses_cumulative_turn_duration_snapshot () =
  scenario
    [ Act "for duration_ms in [Some(125_000), None] { ... }";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Setup "let exec = begin_exec_with_source( &mut chat, \"call-1\", \
       \"echo preparing\", ExecCommandSource::Agent, );";
      Act "end_exec(&mut chat, exec, \"preparing\\n\", \"\", \
       /*exit_code*/ 0);";
      Act "chat.bottom_pane \
       .reset_status_timer(Duration::from_secs(/*secs*/ 125));";
      Act "handle_turn_completed(&mut chat, \"turn-1\", duration_ms);";
      Setup "let cells = drain_insert_history_with(&mut rx, |cell| { let \
       rendered = \
       lines_to_single_string(&cell.display_lines(/*width*/ 80)); if \
       cell.as_any()....";
      Setup "let combined = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<String>();";
      Snapshot "assert_chatwidget_snapshot!(\"final_worked_for_uses_cumulative_turn_duration\", \
       combined);" ]

(* src/chatwidget/tests/exec_flow.rs:993 *)
let unified_exec_wait_status_header_updates_on_late_command_display () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "chat.unified_exec_processes.push(UnifiedExecProcessSummary { \
       key: \"proc-1\".to_string(), call_id: \"call-1\".to_string(), \
       command_display: \"sleep 5\".t...";
      Act "terminal_interaction(&mut chat, \"call-1\", \"proc-1\", \"\");";
      Check "assert!(chat.transcript.active_cell.is_none());";
      Check "assert_eq!( chat.status_state.current_status.header, \"Waiting \
       for background terminal\" );";
      Setup "let status = chat .bottom_pane .status_widget() \
       .expect(\"status indicator should be visible\");";
      Check "assert_eq!(status.header(), \"Waiting for background \
       terminal\");";
      Check "assert_eq!(status.details(), Some(\"sleep 5\"));" ]

(* src/chatwidget/tests/exec_flow.rs:1020 *)
let unified_exec_empty_poll_for_finished_process_does_not_show_waiting_status () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "terminal_interaction(&mut chat, \"call-finished\", \
       \"proc-finished\", \"\");";
      Check "assert_eq!(chat.status_state.current_status.header, \
       \"Working\");";
      Setup "let status = chat .bottom_pane .status_widget() .expect(\"task \
       status indicator should remain visible\");";
      Check "assert_eq!(status.header(), \"Working\");";
      Check "assert!(chat.unified_exec_wait_streak.is_none());" ]

(* src/chatwidget/tests/exec_flow.rs:1036 *)
let unified_exec_waiting_multiple_empty_snapshots () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "begin_unified_exec_startup(&mut chat, \"call-wait-1\", \
       \"proc-1\", \"just fix\");";
      Act "terminal_interaction(&mut chat, \"call-wait-1a\", \"proc-1\", \
       \"\");";
      Act "terminal_interaction(&mut chat, \"call-wait-1b\", \"proc-1\", \
       \"\");";
      Check "assert_eq!( chat.status_state.current_status.header, \"Waiting \
       for background terminal\" );";
      Setup "let compact = cells .iter() .map(|cell| { \
       normalize_completion_timestamps( cell.as_ref(), \
       lines_to_single_string(&cell.display_lines(/*width*/ 80))...";
      Setup "let transcript = cells .iter() .map(|cell| { \
       normalize_completion_timestamps( cell.as_ref(), \
       lines_to_single_string(&cell.transcript_lines(/*width*...";
      Setup "let combined = \
       format!(\"Chat:\\n{compact}\\nTranscript:\\n{transcript}\");";
      Snapshot "assert_chatwidget_snapshot!(\"unified_exec_waiting_multiple_empty_after\", \
       combined);" ]

(* src/chatwidget/tests/exec_flow.rs:1085 *)
let unified_exec_wait_status_renders_command_in_single_details_row_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "begin_unified_exec_startup( &mut chat, \"call-wait-ui\", \
       \"proc-ui\", \"cargo test -p codex-core -- --exact \
       some::very::long::test::name\", );";
      Act "terminal_interaction(&mut chat, \"call-wait-ui-stdin\", \
       \"proc-ui\", \"\");";
      Setup "let rendered = render_bottom_popup(&chat, /*width*/ 48);";
      Snapshot "assert_chatwidget_snapshot!( \
       \"unified_exec_wait_status_renders_command_in_single_details_row\", \
       normalize_snapshot_paths(rendered) );" ]

(* src/chatwidget/tests/exec_flow.rs:1105 *)
let unified_exec_empty_then_non_empty_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "begin_unified_exec_startup(&mut chat, \"call-wait-2\", \
       \"proc-2\", \"just fix\");";
      Act "terminal_interaction(&mut chat, \"call-wait-2a\", \"proc-2\", \
       \"\");";
      Act "terminal_interaction(&mut chat, \"call-wait-2b\", \"proc-2\", \
       \"ls\\n\");";
      Act "chat.flush_active_cell();";
      Setup "let cells = drain_insert_history_transcript(&mut rx);";
      Setup "let combined = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<String>();";
      Snapshot "assert_chatwidget_snapshot!(\"unified_exec_empty_then_non_empty_after\", \
       combined);" ]

(* src/chatwidget/tests/exec_flow.rs:1123 *)
let unified_exec_non_empty_then_empty_snapshots () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "begin_unified_exec_startup(&mut chat, \"call-wait-3\", \
       \"proc-3\", \"just fix\");";
      Act "terminal_interaction(&mut chat, \"call-wait-3a\", \"proc-3\", \
       \"pwd\\n\");";
      Act "terminal_interaction(&mut chat, \"call-wait-3b\", \"proc-3\", \
       \"\");";
      Check "assert_eq!( chat.status_state.current_status.header, \"Waiting \
       for background terminal\" );";
      Snapshot "assert_chatwidget_snapshot!(\"unified_exec_non_empty_then_empty_active\", \
       active_combined);";
      Act "handle_turn_completed(&mut chat, \"turn-1\", /*duration_ms*/ \
       None);";
      Setup "let combined = \
       lines_to_single_string(&drain_insert_history_transcript_normalized(&mut \
       rx).concat());";
      Snapshot "assert_chatwidget_snapshot!(\"unified_exec_non_empty_then_empty_after\", \
       combined);" ]

(* src/chatwidget/tests/exec_flow.rs:1152 *)
let view_image_tool_call_adds_history_cell () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let image_path = chat.config.cwd.join(\"example.png\");";
      Act "handle_view_image_tool_call(&mut chat, \"call-image\", \
       image_path);";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1, \"expected a single history \
       cell\");";
      Setup "let combined = lines_to_single_string(&cells[0]);";
      Check "assert_eq!(combined, \"• Viewed image example.png\\n\");" ]

(* src/chatwidget/tests/exec_flow.rs:1165 *)
let view_image_tool_call_preserves_foreign_path () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let image_path: LegacyAppPathString = \
       serde_json::from_value(json!(r\"C:\\workspace\\assets\\example.png\")) \
       .expect(\"valid legacy app path string\");";
      Act "handle_view_image_tool_call(&mut chat, \"call-image\", \
       image_path);";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1, \"expected a single history \
       cell\");";
      Setup "let combined = lines_to_single_string(&cells[0]);";
      Check "assert_eq!(combined, \"• Viewed image example.png\\n\");" ]

(* src/chatwidget/tests/exec_flow.rs:1180 *)
let image_generation_begin_restores_working_status_after_single_line_preamble () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "chat.on_agent_message_delta(\"Generating an \
       image.\".to_string());";
      Act "chat.on_image_generation_begin();";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Check "assert!(chat.bottom_pane.status_indicator_visible());" ]

(* src/chatwidget/tests/exec_flow.rs:1192 *)
let image_generation_call_adds_history_cell () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Owned;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "handle_image_generation_end( &mut chat, \
       \"call-image-generation\", \"completed\", Some(\"A tiny blue \
       square\".into()), Some(test_path_buf(\"/tmp/ig-1.png\"...";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Act "complete_assistant_message( &mut chat, \"image-answer\", \
       \"Here is the square.\", Some(MessagePhase::FinalAnswer), );";
      Act "handle_image_generation_end( &mut chat, \
       \"call-image-generation-failed\", \"failed\", Some(\"A tiny \
       blue square\".into()), /*saved_path*/ None, );";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1, \"expected a single failure history \
       cell\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"failed_image_generation_call_history_snapshot\", \
       lines_to_single_string(&cells[0]) );" ]

(* src/chatwidget/tests/exec_flow.rs:1246 *)
let exec_history_extends_previous_when_consecutive () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// 1) Start \"ls -la\" (List) let begin_ls = begin_exec(&mut \
       chat, \"call-ls\", \"ls -la\");";
      Snapshot "assert_chatwidget_snapshot!(\"exploring_step1_start_ls\", \
       active_blob(&chat));";
      Act "// 2) Finish \"ls -la\" end_exec(&mut chat, begin_ls, \"\", \
       \"\", /*exit_code*/ 0);";
      Snapshot "assert_chatwidget_snapshot!(\"exploring_step2_finish_ls\", \
       active_blob(&chat));";
      Act "// 3) Start \"cat foo.txt\" (Read) let begin_cat_foo = \
       begin_exec(&mut chat, \"call-cat-foo\", \"cat foo.txt\");";
      Check "assert_eq!(active_blob(&chat), explored_foo);";
      Act "// 6) Start & complete \"cat bar.txt\" let begin_cat_bar = \
       begin_exec(&mut chat, \"call-cat-bar\", \"cat bar.txt\");";
      Act "end_exec( &mut chat, begin_cat_bar, \"hello from bar\", \"\", \
       /*exit_code*/ 0, );";
      Snapshot "assert_chatwidget_snapshot!(\"exploring_step6_finish_cat_bar\", \
       active_blob(&chat));" ]

(* src/chatwidget/tests/exec_flow.rs:1296 *)
let user_shell_command_renders_output_not_exploring () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let begin_ls = begin_exec_with_source( &mut chat, \
       \"user-shell-ls\", \"ls\", ExecCommandSource::UserShell, );";
      Act "end_exec( &mut chat, begin_ls, \"file1\\nfile2\\n\", \"\", \
       /*exit_code*/ 0, );";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!( cells.len(), 1, \"expected a single history cell \
       for the user command\" );";
      Setup "let blob = lines_to_single_string(cells.first().unwrap());";
      Snapshot "assert_chatwidget_snapshot!(\"user_shell_ls_output\", blob);" ]

(* src/chatwidget/tests/exec_flow.rs:1324 *)
let bang_shell_enter_while_task_running_submits_run_user_shell_command () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Setup "let configured = crate::session_state::ThreadSessionState { \
       read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None,...";
      Act "chat.handle_thread_session(configured);";
      Act "drain_insert_history(&mut rx);";
      Act "match op_rx.try_recv() { Ok(Op::RunUserShellCommand { command \
       }) => assert_eq!(command, \"echo hi\"), other => \
       panic!(\"expected RunUserShellCommand o...";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::FollowTranscript));";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::AppendMessageHistoryEntry { text, .. }) if text \
       == \"!echo hi\" );";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/exec_flow.rs:1377 *)
let user_message_during_user_shell_command_is_queued_not_steered () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "begin_unified_exec_startup(&mut chat, \"background\", \"1\", \
       \"sleep 20\");";
      Act "chat.on_task_complete( /*last_agent_message*/ None, \
       /*completion*/ None, /*from_replay*/ false, );";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "complete_assistant_message( &mut chat, \"msg-done\", \"done\", \
       Some(MessagePhase::FinalAnswer), );";
      Act "handle_turn_completed(&mut chat, \"turn-1\", /*duration_ms*/ \
       None);";
      Act "match next_submit_op(&mut op_rx) { Op::UserTurn { items, .. } \
       => assert_eq!( items, vec![UserInput::Text { text: \
       \"hi\".to_string(), text_elements: V...";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());" ]

(* src/chatwidget/tests/exec_flow.rs:1424 *)
let disabled_slash_command_while_task_running_snapshot () =
  scenario
    [ Act "// Build a chat widget and simulate an active task let (mut \
       chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "// Resume remains available during MCP startup, but not while \
       an agent turn is active. \
       chat.dispatch_command(SlashCommand::Resume);";
      Act "// Drain history and snapshot the rendered error line(s) let \
       cells = drain_insert_history(&mut rx);";
      Check "assert!( !cells.is_empty(), \"expected an error message \
       history cell to be emitted\", );";
      Setup "let blob = lines_to_single_string(cells.last().unwrap());";
      Snapshot "assert_chatwidget_snapshot!(\"disabled_slash_command_while_task_running_snapshot\", \
       blob);" ]

(* src/chatwidget/tests/exec_flow.rs:1448 *)
let approval_modal_exec_snapshot () =
  scenario
    [ Act "// Build a chat widget with manual channels to avoid spawning \
       the agent. let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ No...";
      Act "// Ensure policy allows surfacing approvals explicitly (not \
       strictly required for direct event). chat.config .permissions \
       .approval_policy .set(Ask...";
      Act "// Inject an exec approval request to display the approval \
       modal. let ev = ExecApprovalRequestEvent { kind: \
       Default::default(), call_id: \"call-appr...";
      Act "handle_exec_approval_request(&mut chat, \"sub-approve\", ev);";
      Act "// Render to a fixed-size test terminal and snapshot. // Call \
       desired_height first and use that exact height for rendering. \
       let width = 100;";
      Setup "let height = chat.desired_height(width);";
      Act "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw approval modal\");";
      Check "assert!( terminal .backend() .vt100() .screen() .contents() \
       .contains(\"echo hello world\") );";
      Snapshot "assert_chatwidget_snapshot!( \"approval_modal_exec\", \
       terminal.backend().vt100().screen().contents() );";
      Act "Ok(())" ]

(* src/chatwidget/tests/exec_flow.rs:1509 *)
let approval_modal_exec_without_reason_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config .permissions .approval_policy \
       .set(AskForApproval::OnRequest.to_core())?;";
      Setup "let ev = ExecApprovalRequestEvent { kind: Default::default(), \
       call_id: \"call-approve-cmd-noreason\".into(), approval_id: \
       Some(\"call-approve-cmd-nore...";
      Act "handle_exec_approval_request(&mut chat, \
       \"sub-approve-noreason\", ev);";
      Setup "let width = 100;";
      Setup "let height = chat.desired_height(width);";
      Setup "let mut terminal = \
       ratatui::Terminal::new(VT100Backend::new(width, \
       height)).expect(\"create terminal\");";
      Act "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw approval modal (no reason)\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"approval_modal_exec_no_reason\", \
       terminal.backend().vt100().screen().contents() );";
      Act "Ok(())" ]

(* src/chatwidget/tests/exec_flow.rs:1553 *)
let approval_modal_exec_multiline_prefix_hides_execpolicy_option_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config .permissions .approval_policy \
       .set(AskForApproval::OnRequest.to_core())?;";
      Setup "let script = \"python - \
       <<'PY'\\nprint('hello')\\nPY\".to_string();";
      Setup "let command = vec![\"bash\".into(), \"-lc\".into(), script];";
      Setup "let ev = ExecApprovalRequestEvent { kind: Default::default(), \
       call_id: \"call-approve-cmd-multiline-trunc\".into(), \
       approval_id: Some(\"call-approve-c...";
      Act "handle_exec_approval_request(&mut chat, \
       \"sub-approve-multiline-trunc\", ev);";
      Setup "let contents = terminal.backend().vt100().screen().contents();";
      Check "assert!(!contents.contains(\"don't ask again\"));";
      Snapshot "assert_chatwidget_snapshot!( \
       \"approval_modal_exec_multiline_prefix_no_execpolicy\", \
       contents );";
      Act "Ok(())" ]

(* src/chatwidget/tests/exec_flow.rs:1599 *)
let approval_modal_patch_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config.cwd = test_path_buf(\"/tmp/project\").abs();";
      Act "chat.config .permissions .approval_policy \
       .set(AskForApproval::OnRequest.to_core())?;";
      Act "// Build a small changeset and a reason/grant_root to exercise \
       the prompt text. let mut changes = HashMap::new();";
      Act "changes.insert( PathBuf::from(\"README.md\"), FileChange::Add \
       { content: \"hello\\nworld\\n\".into(), }, );";
      Setup "let ev = ApplyPatchApprovalRequestEvent { call_id: \
       \"call-approve-patch\".into(), turn_id: \
       \"turn-approve-patch\".into(), changes: \
       codex_app_server_pro...";
      Setup "let contents = terminal.backend().vt100().screen().contents();";
      Check "assert!(!contents.contains(\"$ apply_patch\"));";
      Snapshot "assert_chatwidget_snapshot!(\"approval_modal_patch\", \
       normalize_snapshot_paths(contents));";
      Act "Ok(())" ]

(* src/chatwidget/tests/exec_flow.rs:1641 *)
let interrupt_preserves_unified_exec_processes () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "begin_unified_exec_startup(&mut chat, \"call-1\", \
       \"process-1\", \"sleep 5\");";
      Act "begin_unified_exec_startup(&mut chat, \"call-2\", \
       \"process-2\", \"sleep 6\");";
      Check "assert_eq!(chat.unified_exec_processes.len(), 2);";
      Act "handle_turn_interrupted(&mut chat, \"turn-1\");";
      Check "assert_eq!(chat.unified_exec_processes.len(), 2);";
      Setup "let combined = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert!( combined.contains(\"Background terminals\"), \
       \"expected /ps to remain available after interrupt; got \
       {combined:?}\" );";
      Check "assert!( combined.contains(\"sleep 5\") && \
       combined.contains(\"sleep 6\"), \"expected /ps to list running \
       unified exec processes; got {combined:?}\" );";
      Setup "let _ = drain_insert_history(&mut rx);" ]

(* src/chatwidget/tests/exec_flow.rs:1672 *)
let interrupt_preserves_unified_exec_wait_streak_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Setup "let begin = begin_unified_exec_startup(&mut chat, \"call-1\", \
       \"process-1\", \"just fix\");";
      Act "terminal_interaction(&mut chat, \"call-1a\", \"process-1\", \
       \"\");";
      Act "handle_turn_interrupted(&mut chat, \"turn-1\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let snapshot = format!(\"cells={}\\n{combined}\", \
       cells.len());";
      Snapshot "assert_chatwidget_snapshot!(\"interrupt_preserves_unified_exec_wait_streak\", \
       snapshot);";
      Act "end_exec(&mut chat, begin, \"\", \"\", /*exit_code*/ 0);";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, \
       AppEvent::CompleteBackgroundCommand(_))) );" ]

(* src/chatwidget/tests/exec_flow.rs:1699 *)
let turn_complete_keeps_unified_exec_processes () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "begin_unified_exec_startup(&mut chat, \"call-1\", \
       \"process-1\", \"sleep 5\");";
      Act "begin_unified_exec_startup(&mut chat, \"call-2\", \
       \"process-2\", \"sleep 6\");";
      Check "assert_eq!(chat.unified_exec_processes.len(), 2);";
      Act "handle_turn_completed(&mut chat, \"turn-1\", /*duration_ms*/ \
       None);";
      Check "assert_eq!(chat.unified_exec_processes.len(), 2);";
      Setup "let combined = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert!( combined.contains(\"Background terminals\"), \
       \"expected /ps to remain available after turn complete; got \
       {combined:?}\" );";
      Check "assert!( combined.contains(\"sleep 5\") && \
       combined.contains(\"sleep 6\"), \"expected /ps to list running \
       unified exec processes; got {combined:?}\" );";
      Setup "let _ = drain_insert_history(&mut rx);" ]

(* src/chatwidget/tests/exec_flow.rs:1730 *)
let apply_patch_events_emit_history_cells () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// 1) Approval request -> proposed patch summary cell let mut \
       changes = HashMap::new();";
      Act "changes.insert( PathBuf::from(\"foo.txt\"), FileChange::Add { \
       content: (1..=16).map(|line| format!(\"line \
       {line}\\n\")).collect(), }, );";
      Setup "let ev = ApplyPatchApprovalRequestEvent { call_id: \
       \"c1\".into(), turn_id: \"turn-c1\".into(), changes: \
       codex_app_server_protocol::convert_patch_change...";
      Act "handle_apply_patch_approval_request(&mut chat, \"s1\", ev);";
      Check "assert!( drain_insert_history(&mut rx).is_empty(), \"expected \
       approval request to surface via modal without emitting history \
       cells\" );";
      Act "end_changes.insert( PathBuf::from(\"foo.txt\"), \
       FileChange::Add { content: (1..=16).map(|line| format!(\"line \
       {line}\\n\")).collect(), }, );";
      Act "handle_patch_apply_end( &mut chat, \"c1\", \"turn-c1\", \
       end_changes, AppServerPatchApplyStatus::Completed, );";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert!( cells.is_empty(), \"no success cell should be emitted \
       anymore\" );" ]

(* src/chatwidget/tests/exec_flow.rs:1811 *)
let apply_patch_manual_approval_adjusts_header () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut proposed_changes = HashMap::new();";
      Act "proposed_changes.insert( PathBuf::from(\"foo.txt\"), \
       FileChange::Add { content: \"hello\\n\".to_string(), }, );";
      Act "handle_apply_patch_approval_request( &mut chat, \"s1\", \
       ApplyPatchApprovalRequestEvent { call_id: \"c1\".into(), \
       turn_id: \"turn-c1\".into(), changes: co...";
      Act "drain_insert_history(&mut rx);";
      Setup "let mut apply_changes = HashMap::new();";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert!(!cells.is_empty(), \"expected apply block cell to be \
       sent\");";
      Setup "let blob = lines_to_single_string(cells.last().unwrap());";
      Check "assert!( blob.contains(\"Added foo.txt\") || \
       blob.contains(\"Edited foo.txt\"), \"expected apply summary \
       header for foo.txt: {blob:?}\" );" ]

(* src/chatwidget/tests/exec_flow.rs:1856 *)
let apply_patch_manual_flow_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut proposed_changes = HashMap::new();";
      Act "proposed_changes.insert( PathBuf::from(\"foo.txt\"), \
       FileChange::Add { content: \"hello\\n\".to_string(), }, );";
      Act "handle_apply_patch_approval_request( &mut chat, \"s1\", \
       ApplyPatchApprovalRequestEvent { call_id: \"c1\".into(), \
       turn_id: \"turn-c1\".into(), changes: co...";
      Setup "let history_before_apply = drain_insert_history(&mut rx);";
      Check "assert!( history_before_apply.is_empty(), \"expected approval \
       modal to defer history emission\" );";
      Act "apply_changes.insert( PathBuf::from(\"foo.txt\"), \
       FileChange::Add { content: \"hello\\n\".to_string(), }, );";
      Act "handle_patch_apply_begin(&mut chat, \"c1\", \"turn-c1\", \
       apply_changes);";
      Setup "let approved_lines = drain_insert_history(&mut rx) .pop() \
       .expect(\"approved patch cell\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"apply_patch_manual_flow_history_approved\", \
       lines_to_single_string(&approved_lines) );" ]

(* src/chatwidget/tests/exec_flow.rs:1905 *)
let apply_patch_approval_sends_op_with_call_id () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// Simulate receiving an approval request with a distinct \
       event id and call id. let mut changes = HashMap::new();";
      Act "changes.insert( PathBuf::from(\"file.rs\"), FileChange::Add { \
       content: \"fn main(){}\\n\".into(), }, );";
      Setup "let ev = ApplyPatchApprovalRequestEvent { call_id: \
       \"call-999\".into(), turn_id: \"turn-999\".into(), changes: \
       codex_app_server_protocol::convert_patch...";
      Act "handle_apply_patch_approval_request(&mut chat, \"sub-123\", \
       ev);";
      Act "// Approve via key press 'y' \
       chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), \
       KeyModifiers::NONE));";
      Act "if let AppEvent::SubmitThreadOp { ... }";
      Act "op: Op::PatchApproval { id, decision }, ..";
      Check "= app_ev { assert_eq!(id, \"call-999\"); assert_matches!( \
       decision, \
       codex_app_server_protocol::FileChangeApprovalDecision::Accept \
       ); found = true; br...";
      Check "assert!(found, \"expected PatchApproval op to be sent\");" ]

(* src/chatwidget/tests/exec_flow.rs:1950 *)
let apply_patch_full_flow_integration_like () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// 1) Backend requests approval let mut changes = \
       HashMap::new();";
      Act "changes.insert( PathBuf::from(\"pkg.rs\"), FileChange::Add { \
       content: \"\".into() }, );";
      Act "handle_apply_patch_approval_request( &mut chat, \"sub-xyz\", \
       ApplyPatchApprovalRequestEvent { call_id: \"call-1\".into(), \
       turn_id: \"turn-call-1\".into()...";
      Act "// 2) User approves via 'y' and App receives a thread-scoped \
       op chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), \
       KeyModifiers::NONE));";
      Setup "let mut maybe_op: Option<Op> = None;";
      Act "handle_patch_apply_begin(&mut chat, \"call-1\", \
       \"turn-call-1\", changes2);";
      Setup "let mut end_changes = HashMap::new();";
      Act "end_changes.insert( PathBuf::from(\"pkg.rs\"), FileChange::Add \
       { content: \"\".into() }, );";
      Act "handle_patch_apply_end( &mut chat, \"call-1\", \
       \"turn-call-1\", end_changes, \
       AppServerPatchApplyStatus::Completed, );" ]

(* src/chatwidget/tests/exec_flow.rs:2022 *)
let apply_patch_untrusted_shows_approval_modal () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// Ensure approval policy is untrusted (OnRequest) chat.config \
       .permissions .approval_policy \
       .set(AskForApproval::OnRequest.to_core())?;";
      Act "// Simulate a patch approval request from backend let mut \
       changes = HashMap::new();";
      Act "changes.insert( PathBuf::from(\"a.rs\"), FileChange::Add { \
       content: \"\".into() }, );";
      Act "handle_apply_patch_approval_request( &mut chat, \"sub-1\", \
       ApplyPatchApprovalRequestEvent { call_id: \"call-1\".into(), \
       turn_id: \"turn-call-1\".into(), ...";
      Act "// Render and ensure the approval modal title is present let \
       area = Rect::new(0, 0, 80, 12);";
      Act "contains_title = true;";
      Act "break;";
      Check "assert!( contains_title, \"expected approval modal to be \
       visible with title 'Would you like to make the following \
       edits?'\" );";
      Act "Ok(())" ]

(* src/chatwidget/tests/exec_flow.rs:2075 *)
let apply_patch_request_omits_diff_summary_from_modal () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// Ensure we are in OnRequest so an approval is surfaced \
       chat.config .permissions .approval_policy \
       .set(AskForApproval::OnRequest.to_core())?;";
      Act "// Simulate backend asking to apply a patch adding two lines \
       to README.md let mut changes = HashMap::new();";
      Act "changes.insert( PathBuf::from(\"README.md\"), FileChange::Add \
       { // Two lines (no trailing empty line counted) content: \
       \"line one\\nline two\\n\".into(),...";
      Act "handle_apply_patch_approval_request( &mut chat, \"sub-apply\", \
       ApplyPatchApprovalRequestEvent { call_id: \
       \"call-apply\".into(), turn_id: \"turn-apply\".i...";
      Check "assert!( drain_insert_history(&mut rx).is_empty(), \"expected \
       approval request to render via modal instead of history\" );";
      Check "assert!(!contents.contains(\"README.md (+2 -0)\"));";
      Check "assert!(!contents.contains(\"+line one\"));";
      Check "assert!(!contents.contains(\"+line two\"));";
      Act "Ok(())" ]

let all_scenarios =
  [ external_writer_snapshot_freezes_active_command_and_mcp_rows ();
    replayed_background_terminals_belong_to_the_displayed_thread ();
    replayed_command_completion_preserves_tracking_without_duplicate_starts ();
    replayed_completion_preserves_unrelated_running_command ();
    failed_exploration_keeps_overlapping_commands_active_until_all_finish ();
    exploration_nonzero_exits_remain_visible_beside_successful_reads ();
    exploration_reasoning_during_followup_command_stays_ordered ();
    adjacent_exploration_groups_across_reasoning_live_and_replayed ();
    replayed_commands_preserve_individual_output_and_failure_status ();
    unified_exec_begin_restores_status_indicator_after_preamble ();
    unified_exec_begin_restores_working_status_snapshot ();
    exec_history_cell_shows_working_then_completed ();
    exec_history_cell_shows_working_then_failed ();
    exec_end_without_begin_uses_event_command ();
    exec_end_without_begin_does_not_flush_unrelated_running_exploring_cell ();
    exec_end_without_begin_flushes_completed_unrelated_exploring_cell ();
    overlapping_exploring_exec_end_is_not_misclassified_as_orphan ();
    exec_history_shows_unified_exec_startup_commands ();
    exec_history_shows_unified_exec_tool_calls ();
    unified_exec_unknown_end_with_active_exploring_cell_snapshot ();
    unified_exec_late_exit_updates_the_original_row ();
    unified_exec_interaction_after_task_complete_is_suppressed ();
    unified_exec_wait_after_final_agent_message_snapshot ();
    unified_exec_wait_before_streamed_agent_message_snapshot ();
    final_worked_for_uses_cumulative_turn_duration_snapshot ();
    unified_exec_wait_status_header_updates_on_late_command_display ();
    unified_exec_empty_poll_for_finished_process_does_not_show_waiting_status ();
    unified_exec_waiting_multiple_empty_snapshots ();
    unified_exec_wait_status_renders_command_in_single_details_row_snapshot ();
    unified_exec_empty_then_non_empty_snapshot ();
    unified_exec_non_empty_then_empty_snapshots ();
    view_image_tool_call_adds_history_cell ();
    view_image_tool_call_preserves_foreign_path ();
    image_generation_begin_restores_working_status_after_single_line_preamble ();
    image_generation_call_adds_history_cell ();
    exec_history_extends_previous_when_consecutive ();
    user_shell_command_renders_output_not_exploring ();
    bang_shell_enter_while_task_running_submits_run_user_shell_command ();
    user_message_during_user_shell_command_is_queued_not_steered ();
    disabled_slash_command_while_task_running_snapshot ();
    approval_modal_exec_snapshot ();
    approval_modal_exec_without_reason_snapshot ();
    approval_modal_exec_multiline_prefix_hides_execpolicy_option_snapshot ();
    approval_modal_patch_snapshot ();
    interrupt_preserves_unified_exec_processes ();
    interrupt_preserves_unified_exec_wait_streak_snapshot ();
    turn_complete_keeps_unified_exec_processes ();
    apply_patch_events_emit_history_cells ();
    apply_patch_manual_approval_adjusts_header ();
    apply_patch_manual_flow_snapshot ();
    apply_patch_approval_sends_op_with_call_id ();
    apply_patch_full_flow_integration_like ();
    apply_patch_untrusted_shows_approval_modal ();
    apply_patch_request_omits_diff_summary_from_modal () ]
