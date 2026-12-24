(* codex history separator transcript follow checks: body transcription.
   Upstream: history_cell separators 9, session_transcript 2, warnings 2, thread_transcript 13, transcript_view activity 3, bookmark 3, composer_gap 4, copy_on_select 4, diff_source 3, follow_control 10
   at 52baeae (53 declarations), as ordered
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

(* ---- src/history_cell/separators_tests.rs ---- *)

(* src/history_cell/separators_tests.rs:22 *)
let completion_label_shows_known_durations_including_short_turns () =
  scenario
    [ Setup "let completed_at = completed_at();";
      Setup "let labels = [ None, Some(0), Some(12), Some(60), Some(61), \
      Some(125), Some(3_605), ] .into_iter() .map(|elapsed_seconds| \
      { FinalMessageSeparator::new(elapsed_seconds, \
      /*runtime_metrics*/ None) .with_completed_at(completed_at, \
      ClockForma...";
      Snapshot "insta::assert_snapshot!(labels.join(\"\\n\"), @\" 2:32 PM \
      Worked for <1s • 2:32 PM Worked for 12s • 2:32 PM Worked for \
      1m 0s • 2:32 PM Worked for 1m 1s • 2:32 PM Worked for 2m 5s • \
      2:32 PM Worked for 1h 0m 5s • 2:32 PM \");" ]

(* src/history_cell/separators_tests.rs:54 *)
let completion_label_includes_date_when_viewed_on_another_day () =
  scenario
    [ Setup "let completed_at = completed_at();";
      Setup "let cell = FinalMessageSeparator::new( /*elapsed_seconds*/ \
      Some(125), /*runtime_metrics*/ None, ) \
      .with_completed_at(completed_at, ClockFormat::TwelveHour);";
      Setup "let tomorrow = \
      completed_at.date_naive().succ_opt().expect(\"next day\");";
      Snapshot "insta::assert_snapshot!(cell.label(tomorrow).expect(\"completion \
      label\"), @\"Worked for 2m 5s • Sep 6 at 2:32 PM\");";
      Setup "let next_year = tomorrow.with_year(/*year*/ \
      2001).expect(\"valid next year\");";
      Snapshot "insta::assert_snapshot!(cell.label(next_year).expect(\"completion \
      label\"), @\"Worked for 2m 5s • Sep 6, 2000 at 2:32 PM\");" ]

(* src/history_cell/separators_tests.rs:69 *)
let completion_uses_twelve_hour_time_at_midnight_noon_and_afternoon () =
  scenario
    [ Setup "let labels = [0, 12, 15].map(|hour| { let completed_at = \
      completed_at().with_hour(hour).expect(\"valid hour\"); \
      FinalMessageSeparator::new(/*elapsed_seconds*/ None, \
      /*runtime_metrics*/ None) .with_completed_at(completed_at, \
      ClockFormat::Tw...";
      Snapshot "insta::assert_snapshot!(labels.join(\"\\n\"), @\" 12:32 AM \
      12:32 PM 3:32 PM \");" ]

(* src/history_cell/separators_tests.rs:85 *)
let completion_uses_twenty_four_hour_time_with_dates_and_wrapping () =
  scenario
    [ Setup "let today = completed_at().date_naive();";
      Setup "let tomorrow = today.succ_opt().unwrap();";
      Setup "let next_year = today.with_year(/*year*/ 2001).unwrap();";
      Setup "let mut labels = Vec::new();";
      Check "for hour in [0, 12, 23] { let completed_at = completed_at() \
      .with_hour(hour) .unwrap() .with_minute(/*min*/ 25) .unwrap(); \
      let mut cell = FinalMessageSeparator::new(Some(125), \
      /*runtime_metrics*/ None) .with_completed_at(completed_at, \
      Cl...";
      Snapshot "insta::assert_snapshot!(labels.join(\"\\n\"));" ]

(* src/history_cell/separators_tests.rs:118 *)
let completion_without_metadata_has_no_visible_or_raw_lines () =
  scenario
    [ Setup "let cell = FinalMessageSeparator::new(/*elapsed_seconds*/ \
      None, /*runtime_metrics*/ None);";
      Check "assert_eq!(cell.display_lines(/*width*/ 80), \
      Vec::<Line>::new());";
      Check "assert_eq!(cell.raw_lines(), Vec::<Line>::new());" ]

(* src/history_cell/separators_tests.rs:126 *)
let completion_without_timestamp_retains_known_elapsed_duration () =
  scenario
    [ Setup "let cell = FinalMessageSeparator::new( /*elapsed_seconds*/ \
      Some(125), /*runtime_metrics*/ None, );";
      Snapshot "insta::assert_snapshot!(cell.raw_lines()[0].to_string(), \
      @\"Worked for 2m 5s\");" ]

(* src/history_cell/separators_tests.rs:135 *)
let completion_wraps_metadata_and_preserves_unwrapped_raw_text () =
  scenario
    [ Setup "let cell = FinalMessageSeparator::new( /*elapsed_seconds*/ \
      Some(125), /*runtime_metrics*/ None, ) \
      .with_completed_at(completed_at(), ClockFormat::TwelveHour) \
      .with_runtime_metrics(Some(RuntimeMetricsSummary { tool_calls: \
      RuntimeMetricTot...";
      Setup "let lines = cell.display_lines(/*width*/ 24);";
      Setup "let rendered = \
      lines.iter().map(ToString::to_string).collect::<Vec<_>>();";
      Snapshot "insta::assert_snapshot!(rendered.join(\"\\n\"), @r\" Worked \
      for 2m 5s • Sep 6, 2000 at 2:32 PM • Local tools: 3 calls \
      (2.5s) \");";
      Snapshot "insta::assert_snapshot!(cell.raw_lines()[0].to_string(), \
      @\"Worked for 2m 5s • Sep 6, 2000 at 2:32 PM • Local tools: 3 \
      calls (2.5s)\");";
      Check "for width in [0, 1, 5, 24] { assert!( \
      cell.display_lines(width) .iter() .all(|line| line.width() <= \
      usize::from(width)) ); }" ]

(* src/history_cell/separators_tests.rs:168 *)
let completion_renders_with_dim_default_colors () =
  scenario
    [ Setup "let cell: Box<dyn HistoryCell> = Box::new( \
      FinalMessageSeparator::new(/*elapsed_seconds*/ None, \
      /*runtime_metrics*/ None) .with_completed_at(completed_at(), \
      ClockFormat::TwelveHour), );";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
      /*height*/ 1, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "cell.render(area, &mut buffer);";
      Setup "let text_width = cell.display_lines(area.width)[0].width();";
      Setup "let styles = (0..text_width) .map(|x| { let rendered = \
      &buffer[(x as u16, 0)]; (rendered.fg, rendered.bg, \
      rendered.modifier) }) .collect::<Vec<_>>();";
      Check "assert_eq!( styles, vec![(Color::Reset, Color::Reset, \
      Modifier::DIM); text_width] );" ]

(* src/history_cell/separators_tests.rs:192 *)
let completion_rendering_uses_the_captured_display_date () =
  scenario
    [ Setup "let completed_at = completed_at();";
      Setup "let mut cell = FinalMessageSeparator::new(/*elapsed_seconds*/ \
      None, /*runtime_metrics*/ None) \
      .with_completed_at(completed_at, ClockFormat::TwelveHour);";
      Act "cell.display_date = completed_at.date_naive();";
      Snapshot "insta::assert_snapshot!(cell.display_lines(/*width*/ \
      80)[0].to_string(), @\" 2:32 PM\");";
      Check "assert_eq!(cell.raw_lines(), vec![Line::from(\"2:32 PM\")]);" ]

(* ---- src/history_cell/session_transcript_tests.rs ---- *)

(* src/history_cell/session_transcript_tests.rs:15 *)
let wheel_at_hidden_session_header_keeps_the_loaded_message_anchor () =
  scenario
    [ Setup "let header: Arc<dyn HistoryCell> = \
      Arc::new(SessionInfoCell(CompositeHistoryCell { parts: \
      vec![Box::new(PlainHistoryCell::new(vec![ \"session \
      announcement\".into(), ]))], }));";
      Setup "let recent: Arc<dyn HistoryCell> = \
      Arc::new(PlainHistoryCell::new( (0..6) .map(|row| \
      format!(\"recent row {row}\").into()) .collect(), ));";
      Setup "let mut cells = vec![header, recent];";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 30, \
      /*height*/ 3, );";
      Setup "let mut view = TranscriptView::default();";
      Act "view.history = TranscriptHistoryState::Partial;";
      Setup "let mut before = Buffer::empty(area);";
      Act "view.render(area, &mut before, &cells);";
      Act "for _ in 0..2 { view.handle_mouse( MouseEvent { kind: \
      MouseEventKind::ScrollUp, column: 0, row: 0, modifiers: \
      KeyModifiers::NONE, }, &cells, ); view.render(area, &mut \
      before, &cells); }";
      Check "assert!(view.needs_history(&cells));";
      Setup "let page = (0..3).map(|row| { \
      Arc::new(PlainHistoryCell::new(vec![ format!(\"older row \
      {row}\").into(), ])) as Arc<dyn HistoryCell> });";
      Act "cells.splice(1..1, page);";
      Act "view.history_loaded(&cells, 1..4);";
      Check "assert!( !view.needs_history(&cells), \"one wheel gesture must \
      not keep requesting older pages\" );";
      Setup "let mut after = Buffer::empty(area);";
      Act "view.render(area, &mut after, &cells);";
      Check "assert_eq!(after, before);" ]

(* src/history_cell/session_transcript_tests.rs:64 *)
let session_information_waits_for_older_pages_and_reappears_after_completion () =
  scenario
    [ Setup "let header: Arc<dyn HistoryCell> = \
      Arc::new(SessionInfoCell(CompositeHistoryCell { parts: \
      vec![Box::new(PlainHistoryCell::new(vec![ \"session \
      announcement\".into(), ]))], }));";
      Setup "let cells = vec![header];";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 30, \
      /*height*/ 2, );";
      Setup "let mut view = TranscriptView::default();";
      Setup "let mut output = Vec::new();";
      Act "for history in [ TranscriptHistoryState::Complete, \
      TranscriptHistoryState::Partial, \
      TranscriptHistoryState::LoadingOlder, \
      TranscriptHistoryState::LoadingBeginning, \
      TranscriptHistoryState::Failed, \
      TranscriptHistoryState::Complete, ] { vie...";
      Check "assert_eq!( output, [ \"session announcement\", \"\", \"\", \
      \"\", \"\", \"session announcement\" ] );" ]

(* ---- src/history_cell/warnings_tests.rs ---- *)

(* src/history_cell/warnings_tests.rs:7 *)
let usage_warnings_render_in_both_transcripts_including_composites () =
  scenario
    [ Setup "let message = \"Only 8% of your 5h limit remains. Run /status \
      for details.\";";
      Setup "let usage = new_visible_warning_event(message.into());";
      Setup "let diagnostic = new_warning_event(message.into());";
      Setup "let composite = CompositeHistoryCell::new(vec![ \
      Box::new(PlainHistoryCell::new(vec![\"Earlier \
      output\".into()])), Box::new(new_warning_event(\"Hidden \
      diagnostic\".into())), \
      Box::new(new_visible_warning_event(message.into())), ]);";
      Check "assert_eq!(usage.warning_entries(), \
      diagnostic.warning_entries());";
      Check "for mode in [HistoryRenderMode::Rich, HistoryRenderMode::Raw] \
      { let visible = \
      usage.display_hyperlink_lines_for_mode(/*width*/ 28, mode); \
      let expected = match mode { HistoryRenderMode::Rich => \
      usage.transcript_hyperlink_lines(/*width*/ 2..." ]

(* src/history_cell/warnings_tests.rs:47 *)
let warning_count_deduplicates_messages_mcp_summaries_and_composites () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = vec![ \
      Arc::new(new_warning_event(\"Repeated warning\".into())), \
      Arc::new(StartupWarningsCell::new(vec![\"Repeated \
      warning\".into()])), Arc::new(StartupWarningsCell::mcp( \
      vec![\"MCP alpha failed\".into()],...";
      Check "assert_eq!(warning_count(&cells), 3);";
      Check "assert_eq!( warning_entries(&cells), vec![ WarningEntry { id: \
      WarningId::Message(\"Repeated warning\".into()), source: \
      \"Warning\".into(), details: \"Repeated warning\".into() }, \
      WarningEntry { id: WarningId::McpServer(\"alpha\".into()), \
      source:...";
      Setup "let replay = [cells.clone(), cells.clone()].concat();";
      Check "assert_eq!(warning_count(&replay), 3);";
      Check "assert_eq!(warning_entries(&replay), warning_entries(&cells));";
      Check "assert_eq!(warning_count(&[]), 0);";
      Check "assert!( cells .iter() .all(|cell| \
      cell.compact_hyperlink_lines(/*width*/ 40).is_empty()) );";
      Check "assert!(cells.iter().all(|cell| { \
      cell.display_lines_for_mode(/*width*/ 40, \
      HistoryRenderMode::Raw) .is_empty() }));";
      Check "assert!(cells.iter().all(|cell| \
      !cell.raw_lines().is_empty()));" ]

(* ---- src/thread_transcript/computer_groups_tests.rs ---- *)

(* src/thread_transcript/computer_groups_tests.rs:50 *)
let every_page_split_retains_the_same_rich_computer_group () =
  scenario
    [ Setup "let turns = vec![turn( \"turn\", vec![ computer(\"first\"), \
      ThreadItemPayload::Reasoning { id: \
      \"reasoning-first\".to_owned(), summary: vec![\"Inspect the \
      second screen\".to_owned()], content: Vec::new(), }, \
      computer(\"second\"), computer(\"third\")...";
      Setup "let items = &turns[0].items;";
      Setup "let expected = project(items);";
      Check "for split in 1..items.len() { let older = \
      project(&items[..split]); let newer = \
      project(&items[split..]); let detail_count = newer .iter() \
      .take_while(|cell| { \
      crate::thread_transcript::activity_pages::is_hidden_activity_detail(cell) \
      }) ..." ]

(* src/thread_transcript/computer_groups_tests.rs:105 *)
let successive_single_item_pages_reunite_without_duplicating_calls () =
  scenario
    [ Setup "let turns = vec![turn( \"turn\", (0..6).map(|i| \
      computer(&i.to_string())).collect(), )];";
      Setup "let items = &turns[0].items;";
      Setup "let mut joined = project(&items[5..]).remove(/*index*/ 0);";
      Act "for item in items[..5].iter().rev() { let older = \
      project(std::slice::from_ref(item)); joined = \
      join_computer_groups(&older[0], &joined, &turns).unwrap(); }";
      Setup "let expected = project(items);";
      Check "assert_eq!( joined.transcript_lines(/*width*/ 80), \
      expected[0].transcript_lines(/*width*/ 80) );" ]

(* src/thread_transcript/computer_groups_tests.rs:124 *)
let joins_respect_actual_turns_and_intervening_items () =
  scenario
    [ Setup "let first = computer(\"first\");";
      Setup "let last = computer(\"last\");";
      Setup "let older = project(std::slice::from_ref(&first));";
      Setup "let newer = project(std::slice::from_ref(&last));";
      Setup "let turns = vec![ turn(\"first-turn\", vec![first.clone()]), \
      turn(\"last-turn\", vec![last.clone()]), ];";
      Check "assert!(join_computer_groups(&older[0], &newer[0], \
      &turns).is_none());";
      Setup "let grouped = project(&[ first.clone(), \
      ThreadItemPayload::Sleep(codex_app_server_protocol::SleepItem \
      { id: \"sleep\".into(), duration_ms: 10, }), last.clone(), ]);";
      Setup "let adjacent = project(&[first.clone(), last.clone()]);";
      Check "assert_eq!(grouped.len(), 1);";
      Check "assert_eq!( grouped[0].transcript_lines(/*width*/ 80), \
      adjacent[0].transcript_lines(/*width*/ 80) );";
      Setup "let mut turns = vec![turn( \"turn\", vec![ first, \
      ThreadItemPayload::Reasoning { id: \"reasoning\".to_string(), \
      summary: Vec::new(), content: Vec::new(), }, last, ], )];";
      Setup "let joined = join_computer_groups(&older[0], &newer[0], \
      &turns) .expect(\"hidden reasoning retains the adjacent \
      computer group\");";
      Setup "let expected = project(&turns[0].items);";
      Check "assert_eq!( joined.transcript_lines(/*width*/ 80), \
      expected[0].transcript_lines(/*width*/ 80), );";
      Act "turns[0].items[1] = \
      ThreadItem::untimed(ThreadItemPayload::AgentMessage { \
      file_environment: None, moderation: None, id: \
      \"message\".to_string(), text: \"Visible \
      boundary\".to_string(), phase: None, memory_citation: None, \
      delivery: None, ques...";
      Check "assert!(join_computer_groups(&older[0], &newer[0], \
      &turns).is_none());" ]

(* ---- src/thread_transcript/other_items_tests.rs ---- *)

(* src/thread_transcript/other_items_tests.rs:23 *)
let completed_patch_restores_rich_diff_and_styles () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace\").abs();";
      Setup "let mut changes = vec![ FileUpdateChange { path: \
      \"new.rs\".to_string(), path_uri: None, kind: \
      PatchChangeKind::Add, diff: \"fn greet() {\\n \
      println!(\\\"hello\\\");\\n}\\n\".to_string(), }, \
      FileUpdateChange { path: \"old.txt\".to_string(), path_uri:...";
      Setup "let expected = history_cell::new_patch_event(changes.clone(), \
      cwd.as_path());";
      Act "changes[2].diff.push_str(\"\\n\\nMoved to: src/after.rs\");";
      Setup "let actual = cells( ThreadItemPayload::FileChange { id: \
      \"patch-1\".to_string(), changes, status: \
      PatchApplyStatus::Completed, }, &cwd, );";
      Check "assert_eq!(actual.len(), 1);";
      Check "assert_eq!( actual[0].transcript_hyperlink_lines(/*width*/ \
      80), expected.transcript_hyperlink_lines(/*width*/ 80), );" ]

(* src/thread_transcript/other_items_tests.rs:67 *)
let unfinished_and_rejected_patches_keep_their_outcome () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace\").abs();";
      Setup "let rendered = [ PatchApplyStatus::InProgress, \
      PatchApplyStatus::Declined, PatchApplyStatus::Failed, ] \
      .into_iter() .flat_map(|status| { cells( \
      ThreadItemPayload::FileChange { id: \"patch-1\".to_string(), \
      changes: vec![FileUpdateChange { p...";
      Snapshot "insta::assert_snapshot!(rendered, @\" • Patch application in \
      progress • Patch application declined ✘ Failed to apply patch \
      \");" ]

(* src/thread_transcript/other_items_tests.rs:103 *)
let tool_and_notice_projection_uses_normal_transcript_presentation () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace\").abs();";
      Setup "let image = ImageGenerationItem { id: \"image-1\".to_string(), \
      status: \"completed\".to_string(), revised_prompt: Some(\"A \
      diagram of the history pages\".to_string()), image: \
      GeneratedImageRef::Inline { result: Arc::default(), }, \
      transparent_b...";
      Setup "let items = vec![ ThreadItemPayload::EnteredReviewMode { id: \
      \"review-start\".to_string(), review: \"current \
      changes\".to_string(), }, \
      ThreadItemPayload::WebSearch(WebSearchItem { id: \
      \"search-1\".to_string(), query: \"fallback \
      query\".to_string...";
      Setup "let rendered = items .into_iter() .flat_map(|item| cells(item, \
      &cwd)) .flat_map(|cell| cell.display_lines(/*width*/ 80)) \
      .map(|line| line.to_string()) .collect::<Vec<_>>() \
      .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(rendered, @\" >> Code review started: \
      current changes << • Searched for 'pagination' in \
      https://example.com • Viewed image diagram.png • Generated \
      Image: └ A diagram of the history pages • Image generation · \
      in_pro..." ]

(* ---- src/thread_transcript/tools_tests.rs ---- *)

(* src/thread_transcript/tools_tests.rs:12 *)
let command_item () =
  scenario
    [ Act "ThreadItemPayload::CommandExecution { id: \
      \"command\".to_string(), plugin_id: None, script_path: None, \
      model_context: None, sandbox_type: None, \
      executor_environment_id: None, command: \"cargo \
      check\".to_string(), cwd: LegacyAppPathString::fr..." ]

(* src/thread_transcript/tools_tests.rs:39 *)
let mcp_item () =
  scenario
    [ Act "ThreadItemPayload::McpToolCall { environment_id: None, id: \
      id.to_string(), server: server.to_string(), tool: \
      \"js\".to_string(), status: McpToolCallStatus::Completed, \
      arguments: json!({\"title\": format!(\"Inspect page {id}\"), \
      \"code\": \"await ..." ]

(* src/thread_transcript/tools_tests.rs:63 *)
let completed_tools_keep_compact_and_detailed_presentations () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace\").abs();";
      Setup "let items = [ command_item(CommandExecutionStatus::Completed), \
      mcp_item(\"example\", \"mcp\"), ];";
      Setup "let cells = thread_items_to_transcript_cells( /*thread_id*/ \
      None, &cwd, items, RawReasoningVisibility::Hidden, /*config*/ \
      None, );";
      Check "assert_eq!(cells.len(), 2);";
      Check "let rendered = [\"Command\", \"MCP\"] .into_iter() .zip(cells) \
      .map(|(label, cell)| { \
      assert_eq!(cell.transcript_animation_tick(), None); let \
      display = cell .display_lines(/*width*/ 80) .iter() \
      .map(ToString::to_string) .collect::<Vec<_>>() ...";
      Snapshot "insta::assert_snapshot!(\"completed_tool_presentations\", \
      rendered);" ]

(* src/thread_transcript/tools_tests.rs:102 *)
let failed_commands_keep_failure_when_exit_code_is_missing_or_zero () =
  scenario
    [ Check "for exit in [None, Some(0)] { let mut item = \
      command_item(CommandExecutionStatus::Failed); if let \
      ThreadItemPayload::CommandExecution { exit_code, .. } = &mut \
      item { *exit_code = exit; } let command = \
      CommandHistory::from_item(item).unwr..." ]

(* src/thread_transcript/tools_tests.rs:114 *)
let incomplete_tool_payloads_preserve_last_known_status_and_output () =
  scenario
    [ Setup "let command = \
      command_item(CommandExecutionStatus::InProgress);";
      Setup "let mut mcp = mcp_item(\"example\", \"pending\");";
      Act "if let ThreadItemPayload::McpToolCall { status, result, .. }";
      Act "= &mut mcp { *status = McpToolCallStatus::InProgress; *result \
      = None; } let mut missing_result = mcp_item(\"example\", \
      \"completed\");";
      Act "if let ThreadItemPayload::McpToolCall { result, .. }";
      Act "= &mut missing_result { *result = None; } let cwd = \
      test_path_buf(\"/workspace\").abs();";
      Setup "let rendered = thread_items_to_transcript_cells( /*thread_id*/ \
      None, &cwd, [command, mcp, missing_result], \
      RawReasoningVisibility::Hidden, /*config*/ None, ) \
      .into_iter() .flat_map(|cell| cell.display_lines(/*width*/ \
      80)) .map(|line| lin...";
      Snapshot "insta::assert_snapshot!(\"pending_tool_presentations\", \
      rendered);" ]

(* src/thread_transcript/tools_tests.rs:142 *)
let historical_command_fallbacks_preserve_status_output_and_group_boundaries () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace\").abs();";
      Setup "let exploration = |call_id: &str| { let mut item = \
      command_item(CommandExecutionStatus::Completed); if let \
      ThreadItemPayload::CommandExecution { id, command, \
      command_actions, .. } = &mut item { *id = call_id.to_owned(); \
      *command = \"cat R...";
      Setup "let mut snapshots = Vec::new();";
      Snapshot "for (source, status, recorded_exit, label) in [ ( \
      CommandExecutionSource::Agent, \
      CommandExecutionStatus::Declined, None, \"declined\", ), ( \
      CommandExecutionSource::Agent, \
      CommandExecutionStatus::Completed, Some(0), \"opaque \
      command\", ), ( C...";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* src/thread_transcript/tools_tests.rs:266 *)
let agent_tool_fallbacks_preserve_status_without_duplicating_v2_activity () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace\").abs();";
      Setup "let mut snapshots = Vec::new();";
      Snapshot "for (tool, status) in [ ( CollabAgentTool::SpawnAgent, \
      CollabAgentToolCallStatus::InProgress, ), ( \
      CollabAgentTool::SendInput, CollabAgentToolCallStatus::Failed, \
      ), ( CollabAgentTool::CloseAgent, \
      CollabAgentToolCallStatus::Interrupted, )...";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\"));" ]

(* ---- src/transcript_view/activity_tests.rs ---- *)

(* src/transcript_view/activity_tests.rs:23 *)
let visible_updates_and_empty_tail_cells_do_not_report_activity () =
  scenario
    [ Setup "let mut cells = vec![cell(\"one\\ntwo\\nthree\\nfour\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells, /*height*/ 3);";
      Act "view.scroll(&cells, /*rows*/ -3);";
      Act "cells.push(cell(\"\"));";
      Act "render(&mut view, &cells, /*height*/ 3);";
      Check "assert!(!view.unseen_activity);";
      Act "cells.extend([cell(\"visible output\"), cell(\"\")]);";
      Act "render(&mut view, &cells, /*height*/ 3);";
      Check "assert!(view.unseen_activity);";
      Act "render(&mut view, &cells, /*height*/ 8);";
      Check "assert!(!view.unseen_activity);";
      Check "assert!(view.footer(/*width*/ 80, \
      MotionMode::Reduced).is_none());" ]

(* src/transcript_view/activity_tests.rs:40 *)
let unchanged_live_revisions_do_not_report_activity_but_hidden_text_does () =
  scenario
    [ Setup "let cells = vec![cell(\"one\\ntwo\\nthree\\nfour\")];";
      Setup "let mut view = TranscriptView::default();";
      Check "for (revision, text, unseen) in [ (1, \"tail\", false), (2, \
      \"tail\", false), (3, \"new tail\", true), ] { \
      view.sync_live_tail( /*width*/ 32, \
      Some(ActiveCellTranscriptKey { revision, animation_tick: None, \
      is_stream_continuation: false, cacheab..." ]

(* src/transcript_view/activity_tests.rs:71 *)
let escape_closes_selection_and_search_before_returning_to_latest () =
  scenario
    [ Setup "let mut cells = vec![cell(\"one\\ntwo\\nthree\\nfour\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells, /*height*/ 3);";
      Act "view.scroll(&cells, /*rows*/ -1);";
      Act "cells.push(cell(\"new output\"));";
      Act "render(&mut view, &cells, /*height*/ 3);";
      Act "view.begin_search();";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 0, \
      /*clicks*/ 3);";
      Setup "let escape = KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE);";
      Act "view.handle_key(escape, &cells);";
      Check "assert!(view.selection.is_none());";
      Check "assert!(view.is_search_editing());";
      Act "view.handle_key(escape, &cells);";
      Check "assert!(!view.is_search_editing());";
      Check "assert!(!view.is_following());";
      Check "assert!(matches!( view.handle_key(escape, &cells), \
      Some(ViewAction::Changed) ));";
      Check "assert!(view.is_following());";
      Check "assert!(view.footer(/*width*/ 80, \
      MotionMode::Reduced).is_none());";
      Check "assert!(view.handle_key(escape, &cells).is_none());" ]

(* ---- src/transcript_view/bookmark_tests.rs ---- *)

(* src/transcript_view/bookmark_tests.rs:8 *)
let cancel_restores_both_positions_after_resize_and_pagination () =
  scenario
    [ Setup "let mut cells = vec![ cell(\"first prompt\\nfirst response\"), \
      cell(\"second prompt\\nsecond response\"), ];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells, /*width*/ 30, /*height*/ 3);";
      Act "view.jump_to_entry(&cells, /*index*/ 0);";
      Setup "let before = text(&render( &mut view, &cells, /*width*/ 30, \
      /*height*/ 3, ));";
      Setup "let positions = (view.position, view.saved_position);";
      Setup "let bookmark = view.bookmark(&cells);";
      Act "view.set_presentation(/*detailed*/ true, \
      HistoryRenderMode::Rich);";
      Act "view.jump_to_entry(&cells, /*index*/ 1);";
      Act "render(&mut view, &cells, /*width*/ 12, /*height*/ 4);";
      Act "cells.insert(/*index*/ 0, cell(\"older page\"));";
      Act "cells.push(cell(\"new response\"));";
      Act "view.restore_bookmark(bookmark);";
      Check "assert_eq!((view.position, view.saved_position), positions);";
      Check "assert_eq!(view.is_detailed(), false);";
      Check "assert_eq!( text(&render( &mut view, &cells, /*width*/ 30, \
      /*height*/ 3 )), before );" ]

(* src/transcript_view/bookmark_tests.rs:38 *)
let following_origin_returns_to_new_output_in_original_presentation () =
  scenario
    [ Setup "let mut cells = vec![cell(\"first prompt\"), cell(\"second \
      prompt\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "view.set_presentation(/*detailed*/ true, \
      HistoryRenderMode::Rich);";
      Setup "let bookmark = view.bookmark(&cells);";
      Act "view.set_presentation(/*detailed*/ false, \
      HistoryRenderMode::Rich);";
      Act "view.jump_to_entry(&cells, /*index*/ 0);";
      Act "cells.push(cell(\"new output\"));";
      Act "view.restore_bookmark(bookmark);";
      Check "assert_eq!((view.is_detailed(), view.is_following()), (true, \
      true));";
      Check "assert!( text(&render( &mut view, &cells, /*width*/ 30, \
      /*height*/ 2 )) .contains(\"new output\") );" ]

(* src/transcript_view/bookmark_tests.rs:57 *)
let cancel_restores_a_group_replaced_during_browsing () =
  scenario
    [ Setup "let mut cells = vec![cell(\"original group\\noriginal \
      output\"), cell(\"next prompt\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells, /*width*/ 30, /*height*/ 2);";
      Act "view.jump_to_entry(&cells, /*index*/ 0);";
      Setup "let before = text(&render( &mut view, &cells, /*width*/ 30, \
      /*height*/ 2, ));";
      Setup "let bookmark = view.bookmark(&cells);";
      Act "view.jump_to_latest();";
      Act "cells[0] = cell(\"replacement group\\nreplacement output\");";
      Act "view.restore_bookmark(bookmark);";
      Check "assert_eq!( text(&render( &mut view, &cells, /*width*/ 30, \
      /*height*/ 2 )), before );" ]

(* ---- src/transcript_view/composer_gap_tests.rs ---- *)

(* src/transcript_view/composer_gap_tests.rs:14 *)
let pending_copy_feedback_survives_expiry_and_selection_replacement () =
  scenario
    [ Setup "let cells = vec![cell(\"selected text\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells, /*width*/ 60, /*height*/ 3);";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 0, \
      /*clicks*/ 3);";
      Setup "let selected = view.selected_text(&cells).unwrap();";
      Setup "let pending = view.copy_selected_text_with( &cells, &selected, \
      /*clear_selection*/ true, |_, _format| \
      Ok(CopyStatus::Pending(1)), );";
      Act "view.show_copy_feedback(&pending, selected.chars().count());";
      Act "view.show_copy_feedback(&Ok(CopyStatus::Busy), /*characters*/ \
      0);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 60, \
      /*height*/ 1, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Setup "let later = Instant::now() + Duration::from_secs(/*secs*/ 10);";
      Check "assert!(view.composer_gap_has_content(area.width, /*hint*/ \
      None, later));";
      Check "assert_eq!( view.render_composer_gap(Some(area), /*hint*/ \
      None, &mut buffer, later), None );";
      Setup "let pending_frame = text(&buffer);";
      Check "assert_eq!( view.finish_copy( &cells, &(1, Err(\"setup timed \
      out\".into())), /*current*/ true ), Some(false) );";
      Check "assert_eq!(view.selected_text(&cells), Some(selected));";
      Snapshot "insta::assert_snapshot!(format!( \"Pending after ten \
      seconds\\n{pending_frame}\\nSetup failed\\n{}\", text(&buffer) \
      ));";
      Check "assert_eq!( view.finish_copy( &cells, &(2, \
      Ok(CopyStatus::Confirmed)), /*current*/ false ), None );";
      Check "assert_eq!( view.copy_feedback.as_ref().unwrap().result, \
      Ok(CopyStatus::Confirmed) );";
      Check "assert_eq!( view.copy_feedback.as_ref().unwrap().result, \
      Ok(CopyStatus::Pending(3)) );";
      Check "assert!(view.copy_feedback.is_none());" ]

(* src/transcript_view/composer_gap_tests.rs:85 *)
let copy_feedback_is_right_aligned_and_does_not_claim_terminal_delivery () =
  scenario
    [ Setup "let mut snapshots = Vec::new();";
      Snapshot "for result in [ Ok(CopyStatus::Pending(1)), \
      Ok(CopyStatus::Busy), Ok(CopyStatus::Confirmed), \
      Ok(CopyStatus::Unconfirmed), Err(\"unavailable\".to_owned()), \
      ] { for width in [80, 32, 18] { let mut view = \
      TranscriptView::default(); view.show_...";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* src/transcript_view/composer_gap_tests.rs:118 *)
let feedback_releases_navigation_targets_and_expiry_restores_them () =
  scenario
    [ Setup "let cells = vec![cell(\"one\\ntwo\\nthree\\nfour\\nfive\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells, /*width*/ 60, /*height*/ 3);";
      Act "view.scroll(&cells, /*rows*/ -2);";
      Act "render(&mut view, &cells, /*width*/ 60, /*height*/ 3);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 3, /*width*/ 60, \
      /*height*/ 1, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Check "assert!(view.composer_gap_has_content(area.width, /*hint*/ \
      None, Instant::now()));";
      Act "view.render_composer_gap(Some(area), /*hint*/ None, &mut \
      buffer, Instant::now());";
      Check "assert!(text(&buffer).contains(\"Back to bottom\"));";
      Act "view.show_copy_feedback(&Ok(CopyStatus::Unconfirmed), \
      /*characters*/ 3);";
      Act "buffer.reset();";
      Act "view.render_composer_gap(Some(area), /*hint*/ None, &mut \
      buffer, Instant::now());";
      Check "assert!(!text(&buffer).contains(\"Back to bottom\"));";
      Check "assert!(!view.is_following());";
      Act "view.copy_feedback.as_mut().unwrap().expires_at = \
      Some(Instant::now());";
      Act "buffer.reset();";
      Check "assert_eq!( view.render_composer_gap(Some(area), /*hint*/ \
      None, &mut buffer, Instant::now()), None );";
      Check "assert!(text(&buffer).contains(\"Back to bottom\"));";
      Act "view.jump_to_latest();";
      Act "render(&mut view, &cells, /*width*/ 60, /*height*/ 3);";
      Check "assert!(!view.composer_gap_has_content(area.width, /*hint*/ \
      None, Instant::now()));" ]

(* src/transcript_view/composer_gap_tests.rs:149 *)
let tip_links_follow_alignment_and_release_stale_targets () =
  scenario
    [ Setup "let destination = \"https://example.com/docs\";";
      Setup "let mut tip = HyperlinkLine::from(\"Tip: \");";
      Act "tip.push_span(\"文档\".into(), Some(destination));";
      Setup "let mut view = TranscriptView::default();";
      Setup "let area = Rect::new( /*x*/ 4, /*y*/ 3, /*width*/ 30, \
      /*height*/ 1, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Setup "let click = MouseEvent { kind: \
      MouseEventKind::Down(MouseButton::Left), column: area.right() \
      - 3, row: area.y, modifiers: KeyModifiers::CONTROL, };";
      Act "view.render_composer_gap(Some(area), Some(&tip), &mut buffer, \
      Instant::now());";
      Check "assert!( buffer[(click.column, click.row)] .symbol() \
      .contains(destination) );";
      Check "for column in area.right() - 5..area.right() - 1 { for \
      modifiers in [KeyModifiers::CONTROL, KeyModifiers::SUPER] { \
      let Some(ViewAction::OpenLink(url)) = view.handle_mouse( \
      MouseEvent { column, modifiers, ..click }, &[], ) else { \
      panic!(\"...";
      Check "for event in [ MouseEvent { modifiers: KeyModifiers::NONE, \
      ..click }, MouseEvent { kind: \
      MouseEventKind::Up(MouseButton::Left), ..click }, MouseEvent { \
      column: area.right() - 6, ..click }, MouseEvent { row: area.y \
      + 1, ..click }, ] { ass...";
      Check "for replacement in [None, Some(HyperlinkLine::from(\"Other \
      tip\"))] { view.render_composer_gap(Some(area), Some(&tip), \
      &mut buffer, Instant::now()); view.render_composer_gap( \
      Some(area), replacement.as_ref(), &mut buffer, Instant::now(), \
      )...";
      Check "for next_area in [ None, Some(Rect::new( /*x*/ 4, /*y*/ 3, \
      /*width*/ 0, /*height*/ 1, )), Some(Rect::new( /*x*/ 4, /*y*/ \
      3, /*width*/ 8, /*height*/ 1, )), Some(Rect::new( /*x*/ 4, \
      /*y*/ 3, /*width*/ 20, /*height*/ 1, )), ] { view.render_...";
      Act "view.render_composer_gap(Some(area), Some(&tip), &mut buffer, \
      Instant::now());";
      Act "view.show_copy_feedback(&Ok(CopyStatus::Confirmed), \
      /*characters*/ 3);";
      Act "view.render_composer_gap(Some(area), Some(&tip), &mut buffer, \
      Instant::now());";
      Check "assert!(view.handle_mouse(click, &[]).is_none());";
      Act "view.copy_feedback.as_mut().unwrap().expires_at = \
      Some(Instant::now());";
      Act "view.render_composer_gap(Some(area), Some(&tip), &mut buffer, \
      Instant::now());";
      Check "assert!(matches!( view.handle_mouse(click, &[]), \
      Some(ViewAction::OpenLink(_)) ));";
      Act "view.render(area, &mut buffer, &[]);";
      Check "assert!(!matches!( view.handle_mouse(click, &[]), \
      Some(ViewAction::OpenLink(_)) ));" ]

(* ---- src/transcript_view/copy_on_select_tests.rs ---- *)

(* src/transcript_view/copy_on_select_tests.rs:26 *)
let copy_on_select_waits_for_release_and_confirmed_delivery () =
  scenario
    [ Setup "let cells = vec![cell(\"selected text\")];";
      Snapshot "for (enabled, clear_selection) in [(false, false), (true, \
      false), (true, true)] { let mut view = TranscriptView { \
      copy_on_select: enabled, copy_on_select_clear_selection: \
      clear_selection, ..Default::default() }; render(&mut view, \
      &cells,..." ]

(* src/transcript_view/copy_on_select_tests.rs:145 *)
let copy_on_select_copies_word_and_line_on_release_without_dragging () =
  scenario
    [ Setup "let cells = vec![cell(\"alpha beta gamma\")];";
      Setup "let mut view = TranscriptView { copy_on_select: true, \
      ..Default::default() };";
      Act "render(&mut view, &cells, /*width*/ 24, /*height*/ 1);";
      Setup "let down = mouse(MouseEventKind::Down(MouseButton::Left), \
      /*column*/ 7);";
      Setup "let up = MouseEvent { kind: \
      MouseEventKind::Up(MouseButton::Left), ..down };";
      Check "for expected in [None, Some(\"beta\"), Some(\"alpha beta \
      gamma\")] { if let Some((at, ..)) = &mut view.last_click { *at \
      = Instant::now(); } assert!(matches!( view.handle_mouse(down, \
      &cells), Some(ViewAction::Changed) )); let copied = match v..." ]

(* src/transcript_view/copy_on_select_tests.rs:179 *)
let copy_on_select_preserves_link_activation_and_ignores_empty_drags () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(AgentMarkdownCell::new( \
      \"[example.com](https://example.com/docs)\".into(), \
      std::path::Path::new(\"/\"), ))];";
      Check "for (drag, release) in [(None, 2), (Some(5), 5), (Some(5), 2)] \
      { let mut view = TranscriptView { copy_on_select: true, \
      ..Default::default() }; render(&mut view, &cells, /*width*/ \
      30, /*height*/ 2); let down = mouse(MouseEventKind::Down(M..." ]

(* src/transcript_view/copy_on_select_tests.rs:226 *)
let x11_release_preserves_primary_when_auto_copy_is_disabled () =
  scenario
    [ Setup "let cells = vec![cell(\"visit the café\")];";
      Check "for auto_copy in [false, true] { let mut view = TranscriptView \
      { copy_on_select: auto_copy, primary_selection: true, \
      ..Default::default() }; render(&mut view, &cells, /*width*/ \
      20, /*height*/ 1); for event in [ \
      mouse(MouseEventKind::Down..." ]

(* ---- src/transcript_view/diff_source_tests.rs ---- *)

(* src/transcript_view/diff_source_tests.rs:13 *)
let wrapped_added_code_keeps_indentation_and_graphemes_when_copied_and_resized () =
  scenario
    [ Setup "let code = \"\\tlet message = \\\"a long value with 界 \
      e\\u{301} and 👩‍💻 inside\\\";\\n return message;\\n\";";
      Setup "let patch = crate::history_cell::new_patch_event( \
      convert_patch_changes( &HashMap::from([( \
      PathBuf::from(\"test.rs\"), FileChange::Add { content: \
      code.to_string(), }, )]), /*environment_cwd*/ None, ), \
      Path::new(\"/project\"), );";
      Setup "let layout = TextLayout::new( \
      patch.display_hyperlink_lines(/*width*/ 40), /*width*/ 40, );";
      Setup "let expected = \"• Added test.rs (+2 -0)\\n+ let message = \
      \\\"a long value with 界 e\\u{301} and 👩‍💻 inside\\\";\\n+ \
      return message;\";";
      Check "assert_eq!(layout.text(), expected);";
      Check "assert_eq!(layout.rewrap(/*width*/ 18).text(), expected);";
      Check "assert!(layout.row_count() > 3);" ]

(* src/transcript_view/diff_source_tests.rs:39 *)
let annotated_diff_preserves_the_existing_hard_wrapped_visual_output () =
  scenario
    [ Setup "let changes = HashMap::from([( PathBuf::from(\"test.rs\"), \
      FileChange::Add { content: \" let answer = \
      calculate_the_result(first_argument, second_argument);\\n\" \
      .to_string(), }, )]);";
      Setup "let lines = \
      crate::diff_render::create_diff_summary_with_links( \
      &convert_patch_changes(&changes, /*environment_cwd*/ None), \
      Path::new(\"/project\"), /*wrap_cols*/ 40, );";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, \
      /*height*/ 8, );";
      Setup "let mut expected = Buffer::empty(area);";
      Act "HyperlinkParagraph::new(&lines, Style::default()).render(area, \
      &mut expected);";
      Setup "let mut actual = Buffer::empty(area);";
      Act "TextLayout::new(lines, /*width*/ 40).render(area, &mut actual, \
      /*start_row*/ 0);";
      Check "assert_eq!(actual, expected);" ]

(* src/transcript_view/diff_source_tests.rs:63 *)
let updated_diff_copy_includes_signs_but_no_line_number_gutters () =
  scenario
    [ Setup "let patch = crate::history_cell::new_patch_event( \
      convert_patch_changes(&HashMap::from([(PathBuf::from(\"example.txt\"), \
      FileChange::Update { unified_diff: \"--- a/example.txt\\n+++ \
      b/example.txt\\n@@ -1,2 +1,2 @@\\n unchanged\\n-old long \
      value...";
      Setup "let layout = TextLayout::new( \
      patch.display_hyperlink_lines(/*width*/ 20), /*width*/ 20, );";
      Setup "let body = layout.text().split_once('\\n').expect(\"header \
      then diff\").1;";
      Check "assert_eq!( body, \" unchanged\\n-old long value with several \
      words\\n+new long value with several words\" );" ]

(* ---- src/transcript_view/follow_control_tests.rs ---- *)

(* src/transcript_view/follow_control_tests.rs:51 *)
let empty_click_restores_following_but_not_an_existing_pause () =
  scenario
    [ Check "for following in [true, false] { let mut cells = \
      vec![cell(\"one\\ntwo\\nthree\\nfour\")]; let mut view = \
      TranscriptView::default(); paint(&mut view, &cells, /*width*/ \
      40); if !following { view.scroll(&cells, /*rows*/ -1); \
      paint(&mut view, &c..." ]

(* src/transcript_view/follow_control_tests.rs:84 *)
let no_op_scroll_keeps_following_and_real_scroll_pauses () =
  scenario
    [ Setup "let cells = vec![cell(\"one\\ntwo\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "paint(&mut view, &cells, /*width*/ 40);";
      Act "view.scroll(&cells, /*rows*/ -3);";
      Check "assert!(view.is_following());";
      Act "// Scrolling toward an unloaded page is meaningful even when \
      the loaded rows fit. view.history = \
      TranscriptHistoryState::Partial;";
      Act "view.scroll(&cells, /*rows*/ -3);";
      Check "assert!(!view.is_following());";
      Check "assert!(view.needs_history(&cells));";
      Act "view.history = TranscriptHistoryState::Complete;";
      Act "view.jump_to_latest();";
      Setup "let cells = vec![cell(\"one\\ntwo\\nthree\\nfour\")];";
      Act "paint(&mut view, &cells, /*width*/ 40);";
      Act "view.scroll(&cells, /*rows*/ -3);";
      Check "assert!(view.can_return_to_latest());";
      Act "view.scroll(&cells, /*rows*/ 3);";
      Check "assert!(view.is_following());" ]

(* src/transcript_view/follow_control_tests.rs:106 *)
let empty_viewport_does_not_show_back_to_bottom () =
  scenario
    [ Setup "let cells = vec![cell(\"one\")];";
      Setup "let mut view = TranscriptView::default();";
      Setup "let gap = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, \
      /*height*/ 1, );";
      Setup "let mut buffer = Buffer::empty(gap);";
      Act "view.render(Rect { height: 0, ..gap }, &mut buffer, &cells);";
      Act "view.render_follow_control(Some(gap), &mut buffer);";
      Check "assert!(view.is_following());";
      Check "assert!(view.follow_control.area.is_none());";
      Check "assert_eq!(buffer, Buffer::empty(gap));";
      Snapshot "insta::assert_snapshot!(crate::transcript_view::tests::text(&buffer), \
      @\"\");" ]

(* src/transcript_view/follow_control_tests.rs:123 *)
let copying_selection_at_bottom_does_not_show_back_to_bottom () =
  scenario
    [ Setup "let cells = vec![cell(\"one\\ntwo\\nthree\\nfour\\nneedle\")];";
      Setup "let mut view = TranscriptView::default();";
      Setup "let before = paint(&mut view, &cells, /*width*/ 40);";
      Check "assert!(view.tail_visible);";
      Check "assert!(view.follow_control.area.is_none());";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 2, \
      /*clicks*/ 2);";
      Act "view.end_drag();";
      Setup "let selected = view.selected_text(&cells).expect(\"selected \
      word\");";
      Check "view.copy_selected_text_with( &cells, &selected, \
      /*clear_selection*/ true, |text, _format| { assert_eq!(text, \
      \"needle\"); Ok(crate::clipboard_copy::CopyStatus::Confirmed) \
      }, ) .expect(\"successful copy\");";
      Setup "let after = paint(&mut view, &cells, /*width*/ 40);";
      Check "assert!(view.selected_text(&cells).is_none());";
      Check "assert!(!view.is_following());";
      Check "assert!(view.tail_visible);";
      Check "assert!(view.follow_control.area.is_none());";
      Check "assert_eq!(after, before);";
      Snapshot "insta::assert_snapshot!(crate::transcript_view::tests::text(&after), \
      @\" three four needle \");" ]

(* src/transcript_view/follow_control_tests.rs:158 *)
let closing_find_at_bottom_does_not_show_back_to_bottom () =
  scenario
    [ Setup "let cells = vec![cell(\"one\\ntwo\\nthree\\nfour\\nneedle\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "paint(&mut view, &cells, /*width*/ 40);";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 2, \
      /*clicks*/ 2);";
      Act "view.end_drag();";
      Act "view.begin_search();";
      Act "view.paste_search(\"needle\");";
      Check "assert!(!view.advance_search(&cells));";
      Setup "let before = paint(&mut view, &cells, /*width*/ 40);";
      Act "view.handle_key(KeyCode::Enter.into(), &cells);";
      Setup "let after = paint(&mut view, &cells, /*width*/ 40);";
      Check "assert!(!view.is_search_editing());";
      Check "assert!(!view.is_following());";
      Check "assert!(view.tail_visible);";
      Check "assert!(view.follow_control.area.is_none());";
      Check "assert_eq!(after, before);" ]

(* src/transcript_view/follow_control_tests.rs:179 *)
let enlarging_paused_view_hides_back_to_bottom_when_tail_fits () =
  scenario
    [ Setup "let cells = vec![cell(\"one\\ntwo\\nthree\\nfour\\nfive\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "paint(&mut view, &cells, /*width*/ 40);";
      Act "view.scroll(&cells, /*rows*/ -2);";
      Act "paint(&mut view, &cells, /*width*/ 40);";
      Check "assert!(view.follow_control.area.is_some());";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, \
      /*height*/ 6, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "view.render( Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, \
      /*height*/ 5, ), &mut buffer, &cells, );";
      Act "view.render_follow_control( Some(Rect::new( /*x*/ 0, /*y*/ 5, \
      /*width*/ 40, /*height*/ 1, )), &mut buffer, );";
      Check "assert!(!view.is_following());";
      Check "assert!(view.tail_visible);";
      Check "assert!(view.follow_control.area.is_none());";
      Snapshot "insta::assert_snapshot!(crate::transcript_view::tests::text(&buffer), \
      @\" one two three four five \");" ]

(* src/transcript_view/follow_control_tests.rs:217 *)
let copying_live_selection_retains_the_displayed_revision () =
  scenario
    [ Setup "let mut view = TranscriptView::default();";
      Setup "let cells = Vec::new();";
      Act "view.sync_live_tail(/*width*/ 40, /*key*/ None, |_| { \
      Some(vec![HyperlinkLine::from(\"original live text\")]) });";
      Act "paint(&mut view, &cells, /*width*/ 40);";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 0, \
      /*clicks*/ 3);";
      Setup "let selected = view.selected_text(&cells).unwrap();";
      Act "view.sync_live_tail(/*width*/ 40, /*key*/ None, |_| { \
      Some(vec![HyperlinkLine::from(\"changed live text\")]) });";
      Act "view.copy_selected_text_with( &cells, &selected, \
      /*clear_selection*/ true, |_, _format| \
      Ok(crate::clipboard_copy::CopyStatus::Confirmed), ) .unwrap();";
      Setup "let buffer = paint(&mut view, &cells, /*width*/ 40);";
      Check "assert!(!view.is_following());";
      Check "assert!(!view.tail_visible);";
      Check "assert!(view.follow_control.area.is_some());";
      Check "assert!(format!(\"{buffer:?}\").contains(\"original live \
      text\"));";
      Check "assert!( \
      crate::transcript_view::tests::text(&buffer).contains(\"New \
      activity · ↓ Back to bottom\") );";
      Act "view.jump_to_latest();";
      Setup "let buffer = paint(&mut view, &cells, /*width*/ 40);";
      Check "assert!(format!(\"{buffer:?}\").contains(\"changed live \
      text\"));";
      Check "assert!(view.tail_visible);";
      Check "assert!(view.follow_control.area.is_none());" ]

(* src/transcript_view/follow_control_tests.rs:252 *)
let control_tracks_pause_activity_hover_resize_and_click () =
  scenario
    [ Setup "let mut cells = \
      vec![cell(\"one\\ntwo\\nthree\\nfour\\nfive\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "paint(&mut view, &cells, /*width*/ 80);";
      Check "assert!(view.follow_control.area.is_none());";
      Act "view.scroll(&cells, /*rows*/ -2);";
      Setup "let mut snapshots = vec![format!( \"paused\\n{:?}\", \
      paint(&mut view, &cells, /*width*/ 80) )];";
      Act "cells.push(cell(\"new output\"));";
      Act "for width in [80, 20] { snapshots.push(format!( \"activity at \
      {width}\\n{:?}\", paint(&mut view, &cells, width) )); if width \
      == 80 { let area = view.follow_control.area.unwrap(); \
      mouse(&mut view, &cells, MouseEventKind::Moved, area.x, \
      area....";
      Setup "let area = view.follow_control.area.unwrap();";
      Act "mouse( &mut view, &cells, \
      MouseEventKind::Down(MouseButton::Left), area.x, area.y, );";
      Act "mouse( &mut view, &cells, \
      MouseEventKind::Up(MouseButton::Left), area.x, area.y, );";
      Check "assert!(view.is_following());";
      Act "paint(&mut view, &cells, /*width*/ 20);";
      Check "assert!(view.follow_control.area.is_none());";
      Snapshot "insta::assert_snapshot!(\"follow_control\", \
      snapshots.join(\"\\n\\n\"));" ]

(* src/transcript_view/follow_control_tests.rs:296 *)
let hidden_control_does_not_consume_clicks_and_drag_out_cancels () =
  scenario
    [ Setup "let cells = vec![cell(\"one\\ntwo\\nthree\\nfour\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "paint(&mut view, &cells, /*width*/ 40);";
      Act "view.scroll(&cells, /*rows*/ -1);";
      Act "paint(&mut view, &cells, /*width*/ 40);";
      Setup "let area = view.follow_control.area.unwrap();";
      Act "mouse( &mut view, &cells, \
      MouseEventKind::Down(MouseButton::Left), area.x, area.y, );";
      Act "mouse( &mut view, &cells, \
      MouseEventKind::Up(MouseButton::Left), /*column*/ 0, /*row*/ \
      0, );";
      Check "assert!(!view.is_following());";
      Setup "let mut buf = Buffer::empty(Rect::new( /*x*/ 0, /*y*/ 0, \
      /*width*/ 40, /*height*/ 4, ));";
      Act "// A multiline draft shrinks when this chat loses focus. The \
      former control // row now belongs to the retained transcript. \
      view.render_passive(buf.area, &mut buf, &cells, /*inset*/ 0);";
      Check "assert!(view.follow_control.area.is_none());";
      Check "assert!( view.handle_follow_control_mouse(MouseEvent { kind: \
      MouseEventKind::Down(MouseButton::Left), column: area.x, row: \
      area.y, modifiers: KeyModifiers::NONE, }) .is_none() );" ]

(* src/transcript_view/follow_control_tests.rs:337 *)
let height_changes_backfill_after_empty_click_but_preserve_deliberate_pause () =
  scenario
    [ Setup "let rows = (0..60) .map(|row| format!(\"row {row:02}\")) \
      .collect::<Vec<_>>() .join(\"\\n\");";
      Setup "let cells = vec![cell(&rows)];";
      Check "for pause in [\"none\", \"scroll\", \"selection\"] { let mut \
      view = TranscriptView::default(); let short = Rect::new( /*x*/ \
      0, /*y*/ 0, /*width*/ 120, /*height*/ 24, ); \
      view.render(short, &mut Buffer::empty(short), &cells); if \
      pause == \"scroll..." ]

let all_scenarios =
  [ completion_label_shows_known_durations_including_short_turns ();
    completion_label_includes_date_when_viewed_on_another_day ();
    completion_uses_twelve_hour_time_at_midnight_noon_and_afternoon ();
    completion_uses_twenty_four_hour_time_with_dates_and_wrapping ();
    completion_without_metadata_has_no_visible_or_raw_lines ();
    completion_without_timestamp_retains_known_elapsed_duration ();
    completion_wraps_metadata_and_preserves_unwrapped_raw_text ();
    completion_renders_with_dim_default_colors ();
    completion_rendering_uses_the_captured_display_date ();
    wheel_at_hidden_session_header_keeps_the_loaded_message_anchor ();
    session_information_waits_for_older_pages_and_reappears_after_completion ();
    usage_warnings_render_in_both_transcripts_including_composites ();
    warning_count_deduplicates_messages_mcp_summaries_and_composites ();
    every_page_split_retains_the_same_rich_computer_group ();
    successive_single_item_pages_reunite_without_duplicating_calls ();
    joins_respect_actual_turns_and_intervening_items ();
    completed_patch_restores_rich_diff_and_styles ();
    unfinished_and_rejected_patches_keep_their_outcome ();
    tool_and_notice_projection_uses_normal_transcript_presentation ();
    command_item ();
    mcp_item ();
    completed_tools_keep_compact_and_detailed_presentations ();
    failed_commands_keep_failure_when_exit_code_is_missing_or_zero ();
    incomplete_tool_payloads_preserve_last_known_status_and_output ();
    historical_command_fallbacks_preserve_status_output_and_group_boundaries ();
    agent_tool_fallbacks_preserve_status_without_duplicating_v2_activity ();
    visible_updates_and_empty_tail_cells_do_not_report_activity ();
    unchanged_live_revisions_do_not_report_activity_but_hidden_text_does ();
    escape_closes_selection_and_search_before_returning_to_latest ();
    cancel_restores_both_positions_after_resize_and_pagination ();
    following_origin_returns_to_new_output_in_original_presentation ();
    cancel_restores_a_group_replaced_during_browsing ();
    pending_copy_feedback_survives_expiry_and_selection_replacement ();
    copy_feedback_is_right_aligned_and_does_not_claim_terminal_delivery ();
    feedback_releases_navigation_targets_and_expiry_restores_them ();
    tip_links_follow_alignment_and_release_stale_targets ();
    copy_on_select_waits_for_release_and_confirmed_delivery ();
    copy_on_select_copies_word_and_line_on_release_without_dragging ();
    copy_on_select_preserves_link_activation_and_ignores_empty_drags ();
    x11_release_preserves_primary_when_auto_copy_is_disabled ();
    wrapped_added_code_keeps_indentation_and_graphemes_when_copied_and_resized ();
    annotated_diff_preserves_the_existing_hard_wrapped_visual_output ();
    updated_diff_copy_includes_signs_but_no_line_number_gutters ();
    empty_click_restores_following_but_not_an_existing_pause ();
    no_op_scroll_keeps_following_and_real_scroll_pauses ();
    empty_viewport_does_not_show_back_to_bottom ();
    copying_selection_at_bottom_does_not_show_back_to_bottom ();
    closing_find_at_bottom_does_not_show_back_to_bottom ();
    enlarging_paused_view_hides_back_to_bottom_when_tail_fits ();
    copying_live_selection_retains_the_displayed_revision ();
    control_tracks_pause_activity_hover_resize_and_click ();
    hidden_control_does_not_consume_clicks_and_drag_out_cancels ();
    height_changes_backfill_after_empty_click_but_preserve_deliberate_pause () ]

(* ---- executable semantic pins ---- *)
let history_separator_follow_pin =
  let module E = Codex_exec_cell_render in
  let o =
    E.live_output_push E.live_output_new "hello\r\n\nworld"
  in
  E.live_output_total_lines o = 3
  && E.live_output_retained_lines o = 3
  && E.live_output_lines o = [ "hello"; ""; "world" ]
  && E.live_output_omitted o = 0
