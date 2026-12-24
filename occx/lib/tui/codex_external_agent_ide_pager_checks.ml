(* codex external agent ide pager checks: body transcription.
   Upstream: external_agent_config_migration flow 8, mod 20, source 4, ide_context prompt 7, windows_pipe 1, pager_overlay scrolling 3
   at 52baeae (43 declarations), as ordered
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

(* ---- src/external_agent_config_migration/flow_tests.rs ---- *)

(* src/external_agent_config_migration/flow_tests.rs:15 *)
let detected_item () =
  scenario
    [ Act "ExternalAgentConfigMigrationItem { item_type: \
      ExternalAgentConfigMigrationItemType::Config, description: \
      description.to_string(), cwd: None, details: None, }" ]

(* src/external_agent_config_migration/flow_tests.rs:119 *)
let completed_notification () =
  scenario
    [ Act "ExternalAgentConfigImportCompletedNotification { import_id: \
      \"import-1\".to_string(), item_type_results: vec![ \
      ExternalAgentConfigImportTypeResult { item_type: \
      ExternalAgentConfigMigrationItemType::Config, successes: \
      vec![ExternalAgentConfigImportItemTypeSucc..." ]

(* src/external_agent_config_migration/flow_tests.rs:178 *)
let external_agent_config_migration_messages_snapshot () =
  scenario
    [ Setup "let selected_items = selected_items();";
      Setup "let completed_notification = completed_notification();";
      Setup "let messages = [0, 1, 2] .into_iter() \
      .flat_map(|remaining_item_count| { \
      external_agent_config_migration_started_lines(&selected_items, \
      remaining_item_count) }) \
      .chain(external_agent_config_migration_finished_lines( \
      &completed_notification, )) .chain([ Line...";
      Snapshot "insta::assert_snapshot!(\"external_agent_config_migration_messages\", \
      messages);" ]

(* src/external_agent_config_migration/flow_tests.rs:206 *)
let memory_without_a_selection_counts_as_zero () =
  scenario
    [ Setup "let item = ExternalAgentConfigMigrationItem { item_type: \
      ExternalAgentConfigMigrationItemType::Memory, description: \
      \"Import memory\".to_string(), cwd: None, details: None, };";
      Check "assert_eq!(external_agent_config_migration_item_count(&item), 0);" ]

(* src/external_agent_config_migration/flow_tests.rs:218 *)
let external_agent_config_migration_status_lines_use_semantic_colors () =
  scenario
    [ Check "assert_eq!( external_agent_config_migration_started_lines( \
      &selected_items(), /*remaining_item_count*/ 0, ), vec![ \
      Line::from(vec![ \"• \".dim(), \"Import started.\".cyan(), \" You \
      can keep working while it finishes.\".into(), ]), Line::from(vec![ \
      \" \".into(), \"Im...";
      Check "assert_eq!( \
      external_agent_config_migration_finished_lines(&completed_notification()), \
      vec![ Line::from(vec![ \"• \".dim(), \"Import finished: \".into(), \
      \"4 imported\".green(), \", \".into(), \"1 failed\".red(), \
      \".\".into(), ]), Line::from(vec![\" \".into(), \"Results b..." ]

(* src/external_agent_config_migration/flow_tests.rs:329 *)
let external_agent_config_detection_keeps_one_or_multiple_available_sources () =
  scenario
    [ Setup "let mut detection = ExternalAgentConfigDetection::default();";
      Act "detection.record_items( ExternalAgentConfigMigrationSource::Cla, \
      vec![detected_item(\"first\")], );";
      Act "detection.record_items(ExternalAgentConfigMigrationSource::Cur, \
      Vec::new());";
      Setup "let ExternalAgentConfigDetectionOutcome::Sources(sources) = \
      detection.finish() else { panic!(\"expected one detected \
      source\"); };";
      Check "assert_eq!(sources.len(), 1);";
      Check "assert_eq!(sources[0].source, \
      ExternalAgentConfigMigrationSource::Cla);";
      Check "assert_eq!(sources[0].items, vec![detected_item(\"first\")]);";
      Setup "let mut detection = ExternalAgentConfigDetection::default();";
      Act "detection.record_items( ExternalAgentConfigMigrationSource::Cla, \
      vec![detected_item(\"first\")], );";
      Act "detection.record_items( ExternalAgentConfigMigrationSource::Cur, \
      vec![detected_item(\"second\")], );";
      Setup "let ExternalAgentConfigDetectionOutcome::Sources(sources) = \
      detection.finish() else { panic!(\"expected two detected \
      sources\"); };";
      Check "assert_eq!(sources.len(), 2);";
      Check "assert_eq!(sources[0].source, \
      ExternalAgentConfigMigrationSource::Cla);";
      Check "assert_eq!(sources[1].source, \
      ExternalAgentConfigMigrationSource::Cur);" ]

(* src/external_agent_config_migration/flow_tests.rs:361 *)
let external_agent_config_detection_tolerates_a_partial_failure () =
  scenario
    [ Setup "let mut detection = ExternalAgentConfigDetection::default();";
      Act "detection.record_error(ExternalAgentConfigMigrationSource::Cla, \
      \"unavailable\");";
      Act "detection.record_items( ExternalAgentConfigMigrationSource::Cur, \
      vec![detected_item(\"available\")], );";
      Setup "let ExternalAgentConfigDetectionOutcome::Sources(sources) = \
      detection.finish() else { panic!(\"expected the available \
      source\"); };";
      Check "assert_eq!(sources.len(), 1);";
      Check "assert_eq!(sources[0].source, \
      ExternalAgentConfigMigrationSource::Cur);" ]

(* src/external_agent_config_migration/flow_tests.rs:377 *)
let external_agent_config_detection_distinguishes_no_items_from_total_failure () =
  scenario
    [ Check "assert!(matches!( \
      ExternalAgentConfigDetection::default().finish(), \
      ExternalAgentConfigDetectionOutcome::NoItems ));";
      Setup "let mut detection = ExternalAgentConfigDetection::default();";
      Act "detection.record_error(ExternalAgentConfigMigrationSource::Cla, \
      \"first failure\");";
      Act "detection.record_error(ExternalAgentConfigMigrationSource::Cur, \
      \"second failure\");";
      Setup "let ExternalAgentConfigDetectionOutcome::Failed(error) = \
      detection.finish() else { panic!(\"expected detection failure\"); \
      };";
      Check "assert_eq!( error, \"Could not check for importable setup: Claude \
      Code: first failure; Cursor: second failure\" );" ]

(* ---- src/external_agent_config_migration/mod.rs ---- *)

(* src/external_agent_config_migration/mod.rs:733 *)
let sample_plugin_details () =
  scenario
    [ Act "codex_app_server_protocol::MigrationDetails { plugins: vec![ \
      PluginsMigration { marketplace_name: \"acme-tools\".to_string(), \
      plugin_names: vec![ \"deployer\".to_string(), \
      \"formatter\".to_string(), \"lint\".to_string(), ], }, \
      PluginsMigration { marketplace_name: \"..." ]

(* src/external_agent_config_migration/mod.rs:762 *)
let sample_project_root () =
  scenario
    [ Act "PathBuf::from(r\"C:\\workspace\\project\")" ]

(* src/external_agent_config_migration/mod.rs:767 *)
let sample_project_root_2 () =
  scenario
    [ Act "PathBuf::from(\"/workspace/project\")" ]

(* src/external_agent_config_migration/mod.rs:771 *)
let sample_project_path () =
  scenario
    [ Act "sample_project_root().join(path).display().to_string()" ]

(* src/external_agent_config_migration/mod.rs:775 *)
let sample_items () =
  scenario
    [ Setup "let project_root = sample_project_root();";
      Act "vec![ ExternalAgentConfigMigrationItem { item_type: \
      ExternalAgentConfigMigrationItemType::Config, description: \
      \"Migrate /Users/alex/.claude/settings.json into \
      /Users/alex/.codex/config.toml\" .to_string(), cwd: None, details: \
      None, }, ExternalAgentConfigMigr..." ]

(* src/external_agent_config_migration/mod.rs:821 *)
let sample_items_with_memory () =
  scenario
    [ Setup "let mut items = sample_items();";
      Act "items.insert( 1, ExternalAgentConfigMigrationItem { item_type: \
      ExternalAgentConfigMigrationItemType::Memory, description: \
      \"Migrate memory files from /Users/alex/.claude/projects to \
      /Users/alex/.codex/memories/extensions/external_agent_import/resources\".to_s...";
      Act "items" ]

(* src/external_agent_config_migration/mod.rs:838 *)
let render_screen () =
  scenario
    [ Setup "let backend = VT100Backend::new(width, height);";
      Setup "let mut terminal = \
      Terminal::with_options(backend).expect(\"terminal\");";
      Act "terminal.set_viewport_area(Rect::new(0, 0, width, height));";
      Act "{ let mut frame = terminal.get_frame(); \
      frame.render_widget_ref(screen, frame.area()); } \
      terminal.flush().expect(\"flush\");";
      Act "terminal .backend() .to_string() .lines() .map(str::trim_end) \
      .collect::<Vec<_>>() .join(\"\\n\")" ]

(* src/external_agent_config_migration/mod.rs:861 *)
let prompt_snapshot () =
  scenario
    [ Setup "let items = sample_items_with_memory();";
      Setup "let screen = ExternalAgentConfigMigrationScreen::new( \
      FrameRequester::test_dummy(), &items, &items, /*error*/ None, );";
      Setup "let rendered = render_screen(&screen, /*width*/ 80, /*height*/ \
      24);";
      Snapshot "assert_snapshot!(\"external_agent_config_migration_prompt\", \
      rendered);" ]

(* src/external_agent_config_migration/mod.rs:875 *)
let customize_snapshot () =
  scenario
    [ Setup "let items = sample_items_with_memory();";
      Setup "let mut screen = ExternalAgentConfigMigrationScreen::new( \
      FrameRequester::test_dummy(), &items, &items, /*error*/ None, );";
      Act "screen.customize();";
      Setup "let rendered = render_screen(&screen, /*width*/ 80, /*height*/ \
      34);";
      Snapshot "#[cfg(windows)] assert_snapshot!( \
      \"external_agent_config_migration_customize_windows\", rendered );";
      Snapshot "#[cfg(not(windows))] \
      assert_snapshot!(\"external_agent_config_migration_customize\", \
      rendered);" ]

(* src/external_agent_config_migration/mod.rs:896 *)
let secondary_source_customize_snapshot () =
  scenario
    [ Setup "let items = vec![ExternalAgentConfigMigrationItem { item_type: \
      ExternalAgentConfigMigrationItemType::Config, description: \
      \"Migrate /Users/alex/.cursor/cli-config.json into \
      /Users/alex/.codex/config.toml\" .to_string(), cwd: None, details: \
      None, }];";
      Setup "let mut screen = ExternalAgentConfigMigrationScreen::new( \
      FrameRequester::test_dummy(), &items, &items, /*error*/ None, );";
      Act "screen.customize();";
      Setup "let rendered = render_screen(&screen, /*width*/ 80, /*height*/ \
      18);";
      Snapshot "assert_snapshot!( \
      \"external_agent_config_migration_secondary_source_customize\", \
      rendered );" ]

(* src/external_agent_config_migration/mod.rs:921 *)
let customize_action_snapshot () =
  scenario
    [ Setup "let items = sample_items();";
      Setup "let mut screen = ExternalAgentConfigMigrationScreen::new( \
      FrameRequester::test_dummy(), &items, &items, /*error*/ None, );";
      Act "screen.customize();";
      Act "screen.move_up();";
      Setup "let rendered = render_screen(&screen, /*width*/ 80, /*height*/ \
      30);";
      Snapshot "#[cfg(windows)] assert_snapshot!( \
      \"external_agent_config_migration_customize_action_windows\", \
      rendered );";
      Snapshot "#[cfg(not(windows))] \
      assert_snapshot!(\"external_agent_config_migration_customize_action\", \
      rendered);" ]

(* src/external_agent_config_migration/mod.rs:943 *)
let action_rows_keep_single_line_allocation_and_focus_style () =
  scenario
    [ Setup "let items = sample_items();";
      Setup "let mut screen = ExternalAgentConfigMigrationScreen::new( \
      FrameRequester::test_dummy(), &items, &items, /*error*/ None, );";
      Act "screen.customize();";
      Act "screen.highlighted_action = screen.available_actions()[0];";
      Check "for focus in [FocusArea::Items, FocusArea::Actions] { screen.focus \
      = focus; for width in [30, 80] { let area = Rect::new(/*x*/ 0, \
      /*y*/ 0, width, /*height*/ 30); let mut buf = \
      ratatui::buffer::Buffer::empty(area); \
      ratatui::widgets::WidgetRef::render_ref(&&s..." ]

(* src/external_agent_config_migration/mod.rs:998 *)
let proceed_returns_selected_items () =
  scenario
    [ Setup "let items = sample_items();";
      Setup "let mut screen = ExternalAgentConfigMigrationScreen::new( \
      FrameRequester::test_dummy(), &items, &items, /*error*/ None, );";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(screen.is_done());";
      Check "assert_eq!( screen.outcome(), \
      ExternalAgentConfigMigrationOutcome::Proceed(items) );" ]

(* src/external_agent_config_migration/mod.rs:1017 *)
let toggle_item_then_proceed_keeps_remaining_selection () =
  scenario
    [ Setup "let items = sample_items();";
      Setup "let mut screen = ExternalAgentConfigMigrationScreen::new( \
      FrameRequester::test_dummy(), &items, &items, /*error*/ None, );";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Char('c'), \
      KeyModifiers::NONE));";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Char(' '), \
      KeyModifiers::NONE));";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Char('b'), \
      KeyModifiers::NONE));";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Char('1'), \
      KeyModifiers::NONE));";
      Check "assert!(screen.is_done());";
      Check "assert_eq!( screen.outcome(), \
      ExternalAgentConfigMigrationOutcome::Proceed(vec![ \
      items[1].clone(), items[2].clone(), items[3].clone(), ]) );" ]

(* src/external_agent_config_migration/mod.rs:1043 *)
let escape_skips_prompt () =
  scenario
    [ Setup "let items = sample_items();";
      Setup "let mut screen = ExternalAgentConfigMigrationScreen::new( \
      FrameRequester::test_dummy(), &items, &items, /*error*/ None, );";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(screen.is_done());";
      Check "assert_eq!(screen.outcome(), \
      ExternalAgentConfigMigrationOutcome::Skip);" ]

(* src/external_agent_config_migration/mod.rs:1059 *)
let numeric_shortcuts_follow_visible_actions_when_proceed_is_disabled () =
  scenario
    [ Setup "let items = sample_items();";
      Setup "let mut screen = ExternalAgentConfigMigrationScreen::new( \
      FrameRequester::test_dummy(), &items, &items, /*error*/ None, );";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Char('c'), \
      KeyModifiers::NONE));";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Char('n'), \
      KeyModifiers::NONE));";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Char('b'), \
      KeyModifiers::NONE));";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Char('1'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(screen.view, MigrationView::Customize);" ]

(* src/external_agent_config_migration/mod.rs:1077 *)
let empty_selection_enter_opens_customize_instead_of_proceeding () =
  scenario
    [ Setup "let items = sample_items();";
      Setup "let mut screen = ExternalAgentConfigMigrationScreen::new( \
      FrameRequester::test_dummy(), &items, &[], /*error*/ None, );";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(!screen.is_done());";
      Check "assert_eq!(screen.view, MigrationView::Customize);" ]

(* src/external_agent_config_migration/mod.rs:1093 *)
let control_exit_shortcuts_cancel_prompt () =
  scenario
    [ Setup "let items = sample_items();";
      Check "for key_code in [KeyCode::Char('c'), KeyCode::Char('d')] { let mut \
      screen = ExternalAgentConfigMigrationScreen::new( \
      FrameRequester::test_dummy(), &items, &items, /*error*/ None, ); \
      screen.handle_key(KeyEvent::new(key_code, KeyModifiers::CONTROL)); \
      assert!(..." ]

(* src/external_agent_config_migration/mod.rs:1111 *)
let numeric_shortcuts_choose_actions () =
  scenario
    [ Setup "let items = sample_items();";
      Setup "let mut proceed_screen = ExternalAgentConfigMigrationScreen::new( \
      FrameRequester::test_dummy(), &items, &items, /*error*/ None, );";
      Act "proceed_screen.handle_key(KeyEvent::new(KeyCode::Char('1'), \
      KeyModifiers::NONE));";
      Check "assert_eq!( proceed_screen.outcome(), \
      ExternalAgentConfigMigrationOutcome::Proceed(items.clone()) );";
      Setup "let mut customize_screen = \
      ExternalAgentConfigMigrationScreen::new( \
      FrameRequester::test_dummy(), &items, &items, /*error*/ None, );";
      Act "customize_screen.handle_key(KeyEvent::new(KeyCode::Char('2'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(customize_screen.view, MigrationView::Customize);";
      Act "customize_screen.handle_key(KeyEvent::new(KeyCode::Char('1'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(customize_screen.view, MigrationView::Summary);";
      Setup "let mut skip_screen = ExternalAgentConfigMigrationScreen::new( \
      FrameRequester::test_dummy(), &items, &items, /*error*/ None, );";
      Act "skip_screen.handle_key(KeyEvent::new(KeyCode::Char('3'), \
      KeyModifiers::NONE));";
      Check "assert_eq!( skip_screen.outcome(), \
      ExternalAgentConfigMigrationOutcome::Skip );" ]

(* src/external_agent_config_migration/mod.rs:1151 *)
let summary_does_not_toggle_selection () =
  scenario
    [ Setup "let items = sample_items();";
      Setup "let mut screen = ExternalAgentConfigMigrationScreen::new( \
      FrameRequester::test_dummy(), &items, &items, /*error*/ None, );";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Char(' '), \
      KeyModifiers::NONE));";
      Check "assert_eq!(screen.selected_items(), items);" ]

(* ---- src/external_agent_config_migration/source_tests.rs ---- *)

(* src/external_agent_config_migration/source_tests.rs:9 *)
let new_screen () =
  scenario
    [ Act "ExternalAgentConfigSourceScreen::new( \
      FrameRequester::test_dummy(), \
      &ExternalAgentConfigMigrationSource::ALL, )" ]

(* src/external_agent_config_migration/source_tests.rs:17 *)
let external_agent_config_source_prompt_snapshot () =
  scenario
    [ Setup "let screen = new_screen();";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(/*width*/ 80, \
      /*height*/ 12)).expect(\"terminal\");";
      Act "terminal .draw(|frame| frame.render_widget_ref(&screen, \
      frame.area())) .expect(\"render source prompt\");";
      Snapshot "insta::assert_snapshot!(\"external_agent_config_source_prompt\", \
      terminal.backend());" ]

(* src/external_agent_config_migration/source_tests.rs:28 *)
let external_agent_config_source_prompt_selects_highlighted_source () =
  scenario
    [ Setup "let mut screen = new_screen();";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Down, \
      KeyModifiers::NONE));";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!( screen.selection(), \
      Some(ExternalAgentConfigMigrationSource::Cur) );" ]

(* src/external_agent_config_migration/source_tests.rs:39 *)
let external_agent_config_source_prompt_can_cancel () =
  scenario
    [ Setup "let mut screen = new_screen();";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert_eq!(screen.selection(), None);" ]

(* ---- src/ide_context/prompt.rs ---- *)

(* src/ide_context/prompt.rs:139 *)
let async_question_reply_stays_recognizable_with_ide_context () =
  scenario
    [ Act "use codex_context_fragments::AnsweredQuestion;";
      Act "use codex_context_fragments::ContextualUserFragment;";
      Setup "let context = IdeContext { active_file: None, open_tabs: \
      vec![descriptor(\"lib.rs\", \"src/lib.rs\")], };";
      Setup "let mut expected = vec![ UserInput::Text { text: \
      AnsweredQuestion::new( \"question-id\", \"Where?\", \"Staging\\n## \
      My request for Codex:\\nKeep this literal\", ) .render() \
      .expect_text(), text_elements: Vec::new(), }, UserInput::Skill { \
      name: \"route\".into(), path:...";
      Setup "let mut items = expected.clone();";
      Setup "let replies = crate::async_question_reply::parse_input(&items);";
      Setup "let display = \
      crate::chatwidget::ChatWidget::user_message_display_from_inputs(&items);";
      Check "assert_eq!( display.message, \"> Where?\\n\\nStaging\\n## My \
      request for Codex:\\nKeep this literal\" );";
      Setup "let UserInput::Text { text, .. } = &mut expected[0] else { \
      panic!(\"reply text\"); };";
      Act "*text = format!( \"# Context from my IDE setup:\\n\\n## Open \
      tabs:\\n- lib.rs: src/lib.rs\\n\\n## My request for \
      Codex:\\n{text}\" );";
      Check "assert!(apply_ide_context_to_user_input(&context, &mut \
      items).is_some());";
      Check "assert_eq!(items, expected);";
      Check "assert_eq!(crate::async_question_reply::parse_input(&items), \
      replies);";
      Check "assert_eq!( \
      crate::chatwidget::ChatWidget::user_message_display_from_inputs(&items), \
      display );" ]

(* src/ide_context/prompt.rs:186 *)
let render_prompt_context_matches_app_format () =
  scenario
    [ Setup "let context = IdeContext { active_file: Some(ActiveFile { \
      descriptor: descriptor(\"lib.rs\", \"src/lib.rs\"), selection: \
      Range { start: Position { line: 4, character: 0, }, end: Position \
      { line: 6, character: 1, }, }, active_selection_content: \"fn \
      selected() {}...";
      Check "assert_eq!( render_prompt_context(&context), Some( \"# Context \
      from my IDE setup:\\n\\n## Active file: src/lib.rs\\n\\n## Active \
      selection of the file:\\nfn selected() {}\\n## Open tabs:\\n- \
      lib.rs: src/lib.rs\\n- main.rs: src/main.rs\\n\" .to_string() ) );" ]

(* src/ide_context/prompt.rs:219 *)
let render_prompt_context_omits_empty_context () =
  scenario
    [ Setup "let context = IdeContext { active_file: None, open_tabs: \
      Vec::new(), };";
      Check "assert_eq!(render_prompt_context(&context), None);" ]

(* src/ide_context/prompt.rs:229 *)
let apply_ide_context_uses_desktop_prompt_request_delimiter () =
  scenario
    [ Setup "let context = IdeContext { active_file: Some(ActiveFile { \
      descriptor: descriptor(\"lib.rs\", \"src/lib.rs\"), selection: \
      Range { start: Position { line: 0, character: 0, }, end: Position \
      { line: 0, character: 0, }, }, active_selection_content: \
      String::new(), se...";
      Setup "let text = \"Ask $figma\".to_string();";
      Setup "let mut items = vec![ UserInput::LocalImage { path: \
      PathBuf::from(\"/tmp/screenshot.png\"), detail: None, }, \
      UserInput::Text { text, text_elements: vec![TextElement::new( \
      ByteRange { start: 4, end: 10 }, Some(\"$figma\".to_string()), )], \
      }, ];";
      Setup "let heading = apply_ide_context_to_user_input(&context, &mut \
      items);";
      Setup "let expected_prefix = \"# Context from my IDE setup:\\n\\n## \
      Active file: src/lib.rs\\n\\n## My request for Codex:\\n\";";
      Check "assert_eq!( heading, \
      expected_prefix.find(crate::user_prompt::REQUEST_HEADING) );";
      Setup "let prefix_len = expected_prefix.len();";
      Check "assert_eq!( items, vec![ UserInput::LocalImage { path: \
      PathBuf::from(\"/tmp/screenshot.png\"), detail: None, }, \
      UserInput::Text { text: format!(\"{expected_prefix}Ask $figma\"), \
      text_elements: vec![TextElement::new( ByteRange { start: \
      prefix_len + 4, end: prefi..." ]

(* src/ide_context/prompt.rs:293 *)
let render_prompt_context_includes_selection_ranges_without_content () =
  scenario
    [ Setup "let first_range = Range { start: Position { line: 1, character: 2, \
      }, end: Position { line: 1, character: 5, }, };";
      Setup "let second_range = Range { start: Position { line: 3, character: \
      0, }, end: Position { line: 4, character: 1, }, };";
      Setup "let context = IdeContext { active_file: Some(ActiveFile { \
      descriptor: descriptor(\"lib.rs\", \"src/lib.rs\"), selection: \
      first_range.clone(), active_selection_content: String::new(), \
      selections: vec![first_range, second_range], }), open_tabs: \
      Vec::new(), };";
      Check "assert_eq!( render_prompt_context(&context), Some( \"# Context \
      from my IDE setup:\\n\\n## Active file: src/lib.rs\\n\\n## Active \
      selection ranges:\\n- src/lib.rs: line 2, column 3 to line 2, \
      column 6\\n- src/lib.rs: line 4, column 1 to line 5, column 2\\n\" \
      .to_stri..." ]

(* src/ide_context/prompt.rs:334 *)
let render_prompt_context_truncates_large_selection () =
  scenario
    [ Setup "let context = IdeContext { active_file: Some(ActiveFile { \
      descriptor: descriptor(\"large.txt\", \"large.txt\"), selection: \
      Range { start: Position { line: 0, character: 0, }, end: Position \
      { line: 0, character: 1, }, }, active_selection_content: \
      format!(\"{}tail...";
      Setup "let rendered = render_prompt_context(&context).expect(\"rendered \
      IDE context\");";
      Check "assert!(rendered.contains(&format!( \"[Selection truncated to \
      {MAX_ACTIVE_SELECTION_CHARS} characters.]\" )));";
      Check "assert!(!rendered.contains(\"tail\"));" ]

(* src/ide_context/prompt.rs:362 *)
let render_prompt_context_omits_excess_open_tabs () =
  scenario
    [ Setup "let open_tabs = (0..MAX_OPEN_TABS + 2) .map(|index| \
      descriptor(&format!(\"file-{index}.rs\"), \
      &format!(\"src/file-{index}.rs\"))) .collect::<Vec<_>>();";
      Setup "let context = IdeContext { active_file: None, open_tabs, };";
      Setup "let rendered = render_prompt_context(&context).expect(\"rendered \
      IDE context\");";
      Check "assert!(rendered.contains(\"- file-99.rs: src/file-99.rs\\n\"));";
      Check "assert!(!rendered.contains(\"- file-100.rs: \
      src/file-100.rs\\n\"));";
      Check "assert!(rendered.contains(\"[2 open tabs omitted.]\\n\"));" ]

(* ---- src/ide_context/windows_pipe_tests.rs ---- *)

(* src/ide_context/windows_pipe_tests.rs:19 *)
let pipe_server_cannot_impersonate_client () =
  scenario
    [ Setup "let pipe_path = PathBuf::from(format!( \
      r\"\\\\.\\pipe\\codex-ide-context-{}\", uuid::Uuid::new_v4() ));";
      Setup "let wide_path = pipe_path .as_os_str() .encode_wide() \
      .chain(std::iter::once(0)) .collect::<Vec<_>>();";
      Setup "let pipe = unsafe { CreateNamedPipeW( wide_path.as_ptr(), \
      PIPE_ACCESS_DUPLEX, PIPE_TYPE_BYTE | PIPE_READMODE_BYTE | \
      PIPE_WAIT, /*nmaxinstances*/ 1, /*noutbuffersize*/ 1024, \
      /*ninbuffersize*/ 1024, /*ndefaulttimeout*/ 0, ptr::null(), ) };";
      Check "assert_ne!(pipe, INVALID_HANDLE_VALUE);";
      Setup "let pipe = unsafe { OwnedHandle::from_raw_handle(pipe) };";
      Setup "let server = std::thread::spawn(move || { if unsafe { \
      ConnectNamedPipe(pipe.as_raw_handle(), ptr::null_mut()) } == FALSE \
      { assert_eq!( io::Error::last_os_error().raw_os_error(), \
      Some(ERROR_PIPE_CONNECTED as i32) ); } let mut message = [0_u8]; \
      let mut bytes_...";
      Setup "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 5);";
      Setup "let mut stream = WindowsPipeStream::connect(pipe_path, \
      deadline).expect(\"connect pipe client\");";
      Act "stream.write_all(&[1]).expect(\"write pipe message\");";
      Check "assert_eq!( server.join().expect(\"join pipe server\"), \
      SecurityIdentification );" ]

(* ---- src/pager_overlay/scrolling_tests.rs ---- *)

(* src/pager_overlay/scrolling_tests.rs:18 *)
let scrolled_static_renderables_match_clipped_buffer_slices () =
  scenario
    [ Setup "let lines = vec![ Line::from(vec![ \"prefix \".green(), \"漢字 ｶﾞ \
      \".bold(), \"styled words that wrap across rows\".blue(), ]), \
      Line::default(), Line::from(\"last 漢字 ｶﾞ row\".red()), ];";
      Check "for width in [5, 7, 13, 28] { let paragraph = || \
      Paragraph::new(Text::from(lines.clone())).wrap(Wrap { trim: false \
      }); let renderables: Vec<Box<dyn Renderable>> = vec![ \
      Box::new(paragraph()), \
      Box::new(CachedRenderable::new(paragraph())), \
      Box::new(InsetRende..." ]

(* src/pager_overlay/scrolling_tests.rs:72 *)
let fallback_handles_offsets_near_maximum_height () =
  scenario
    [ Act "struct MaximumHeightRenderable;";
      Act "impl Renderable for MaximumHeightRenderable { fn render(&self, \
      area: Rect, buf: &mut Buffer) { let last_row = \
      area.bottom().saturating_sub(/*rhs*/ 1); buf[(area.x, \
      last_row)].set_symbol(\"x\"); } fn desired_height(&self, _width: \
      u16) -> u16 { u16::MAX } } let...";
      Setup "let mut actual = Buffer::empty(area);";
      Setup "let mut expected = Buffer::empty(area);";
      Act "expected[(area.x, area.y)].set_symbol(\"x\");";
      Setup "let height = render_offset_content(area, &mut actual, \
      &MaximumHeightRenderable, u16::MAX - 1);";
      Check "assert_eq!((height, actual), (1, expected));" ]

(* src/pager_overlay/scrolling_tests.rs:73 *)
let maximumHeightRenderable_decl =
  "struct MaximumHeightRenderable; impl Renderable for \
      MaximumHeightRenderable { render, desired_height, u16 }"

let all_scenarios =
  [ detected_item ();
    completed_notification ();
    external_agent_config_migration_messages_snapshot ();
    memory_without_a_selection_counts_as_zero ();
    external_agent_config_migration_status_lines_use_semantic_colors ();
    external_agent_config_detection_keeps_one_or_multiple_available_sources ();
    external_agent_config_detection_tolerates_a_partial_failure ();
    external_agent_config_detection_distinguishes_no_items_from_total_failure ();
    sample_plugin_details ();
    sample_project_root ();
    sample_project_root_2 ();
    sample_project_path ();
    sample_items ();
    sample_items_with_memory ();
    render_screen ();
    prompt_snapshot ();
    customize_snapshot ();
    secondary_source_customize_snapshot ();
    customize_action_snapshot ();
    action_rows_keep_single_line_allocation_and_focus_style ();
    proceed_returns_selected_items ();
    toggle_item_then_proceed_keeps_remaining_selection ();
    escape_skips_prompt ();
    numeric_shortcuts_follow_visible_actions_when_proceed_is_disabled ();
    empty_selection_enter_opens_customize_instead_of_proceeding ();
    control_exit_shortcuts_cancel_prompt ();
    numeric_shortcuts_choose_actions ();
    summary_does_not_toggle_selection ();
    new_screen ();
    external_agent_config_source_prompt_snapshot ();
    external_agent_config_source_prompt_selects_highlighted_source ();
    external_agent_config_source_prompt_can_cancel ();
    async_question_reply_stays_recognizable_with_ide_context ();
    render_prompt_context_matches_app_format ();
    render_prompt_context_omits_empty_context ();
    apply_ide_context_uses_desktop_prompt_request_delimiter ();
    render_prompt_context_includes_selection_ranges_without_content ();
    render_prompt_context_truncates_large_selection ();
    render_prompt_context_omits_excess_open_tabs ();
    pipe_server_cannot_impersonate_client ();
    scrolled_static_renderables_match_clipped_buffer_slices ();
    fallback_handles_offsets_near_maximum_height () ]

(* ---- executable semantic pins ---- *)
(* ide_context/prompt.rs render_prompt_context: empty
   context renders nothing, selection ranges are 1-based,
   selection truncation counts characters, and the open
   tab budget breaks at the first oversized tab. *)
let contains_substring haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n
    && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let external_agent_ide_pager_pin =
  let module I = Codex_ide_insert_onboarding_pets_surface in
  let empty =
    { I.ic_active_path = None; I.ic_selections = [];
      I.ic_selection_content = ""; I.ic_open_tabs = [] }
  in
  let ranged =
    { I.ic_active_path = Some "src/a.rs";
      I.ic_selections =
        [ { I.isr_start_line = 0; I.isr_start_character = 0;
            I.isr_end_line = 1; I.isr_end_character = 2 } ];
      I.ic_selection_content = ""; I.ic_open_tabs = [] }
  in
  let tabs =
    { empty with
      I.ic_open_tabs =
        [ (String.make 20_001 'x', "big.rs");
          ("small.rs", "src/small.rs") ] }
  in
  let truncated =
    { I.ic_active_path = Some "large.txt"; I.ic_selections = [];
      I.ic_selection_content =
        String.concat ""
          (List.init I.max_active_selection_chars
             (fun _ -> "\xc3\xa9"))
        ^ "tail";
      I.ic_open_tabs = [] }
  in
  I.render_prompt_context empty = None
  && (match I.render_prompt_context ranged with
      | Some text ->
          contains_substring text
            "- src/a.rs: line 1, column 1 to line 2, column 3"
      | None -> false)
  && (match I.render_prompt_context tabs with
      | Some text ->
          contains_substring text "[2 open tabs omitted.]"
          && not (contains_substring text "small.rs")
      | None -> false)
  && (match I.render_prompt_context truncated with
      | Some text ->
          contains_substring text
            "[Selection truncated to 40000 characters.]"
          && not (contains_substring text "tail")
      | None -> false)
