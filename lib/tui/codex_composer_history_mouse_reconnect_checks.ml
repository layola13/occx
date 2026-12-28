(* Composer history-paste/mouse/reconnect checks: body transcription.
   Upstream: chat_composer history_search_paste 8, image_completion 2, mentions_layout 6, mouse 7, paste 12, popup_state 3, reconnect 22, skill_completion 6
   at 52baeae (66 declarations), as ordered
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

(* ---- src/bottom_pane/chat_composer/history_search_paste_tests.rs ---- *)

(* src/bottom_pane/chat_composer/history_search_paste_tests.rs:19 *)
let composer_with_history () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let mut composer = ChatComposer::new( true, \
      AppEventSender::new(tx), false, \"Ask Codex to do \
      anything\".to_string(), false, );";
      Act "for entry in [\"git status\", \"git log\"] { composer .history \
      .record_local_submission(HistoryEntry::new(entry.to_string())); }";
      Act "composer.set_text_content(\"draft\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer" ]

(* src/bottom_pane/chat_composer/history_search_paste_tests.rs:37 *)
let render_composer () =
  scenario
    [ Setup "let mut terminal = Terminal::new(TestBackend::new(width, \
      5)).unwrap();";
      Act "terminal .draw(|frame| composer.render(frame.area(), \
      frame.buffer_mut())) .unwrap();";
      Act "terminal" ]

(* src/bottom_pane/chat_composer/history_search_paste_tests.rs:46 *)
let history_search_paste_appends_query_and_accepts_match () =
  scenario
    [ Setup "let mut composer = composer_with_history();";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Check "assert!(composer.handle_paste(\"git\".to_string()));";
      Check "assert_eq!(composer.draft.textarea.text(), \"git log\");";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Char(' '), \
      KeyModifiers::NONE));";
      Setup "let paste_target = \
      composer.clipboard_paste_target(Some(KeyCode::Insert));";
      Act "composer.apply_history_search_result(HistorySearchResult::Found(HistoryEntry::new( \"git diff\".into(), )));";
      Check "assert_eq!( \
      composer.clipboard_paste_target(Some(KeyCode::Insert)), \
      paste_target );";
      Check "assert!(composer.handle_paste(\"status\".to_string()));";
      Check "assert_ne!( \
      composer.clipboard_paste_target(Some(KeyCode::Insert)), \
      paste_target );";
      Check "assert_eq!( composer.history_search.as_ref().unwrap().query, \
      \"git status\" );";
      Check "assert_eq!(composer.draft.textarea.text(), \"git status\");";
      Setup "let terminal = render_composer(&composer, 70);";
      Snapshot "insta::assert_snapshot!(\"history_search_pasted_query\", \
      terminal.backend());";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(matches!(result, InputResult::None));";
      Check "assert!(!composer.history_search_active());";
      Check "assert_eq!(composer.draft.textarea.text(), \"git status\");" ]

(* src/bottom_pane/chat_composer/history_search_paste_tests.rs:83 *)
let history_search_large_paste_clamps_cursor () =
  scenario
    [ Setup "let mut composer = composer_with_history();";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Act "composer.handle_paste(\"x\".repeat(usize::from(u16::MAX) + \
      1));";
      Setup "let terminal = render_composer(&composer, 80);";
      Setup "let cursor = composer.cursor_pos_with_options( \
      terminal.size().unwrap().into(), \
      ComposerRenderOptions::default(), );";
      Check "assert_eq!(cursor, Some((79, 4)));";
      Snapshot "insta::assert_snapshot!( \
      \"history_search_large_paste_cursor\", format!(\"{}\\nCursor: \
      {cursor:?}\", terminal.backend()) );" ]

(* src/bottom_pane/chat_composer/history_search_paste_tests.rs:101 *)
let history_search_empty_paste_preserves_selected_match () =
  scenario
    [ Setup "let mut composer = composer_with_history();";
      Setup "let reverse_search = KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL);";
      Act "composer.handle_key_event(reverse_search);";
      Act "composer.handle_paste(\"git\".to_string());";
      Check "assert_eq!(composer.draft.textarea.text(), \"git log\");";
      Act "composer.handle_key_event(reverse_search);";
      Check "assert_eq!(composer.draft.textarea.text(), \"git status\");";
      Setup "let selected_draft = composer.snapshot_draft();";
      Check "for paste in [\"\", \"\\x1b[31m\\x1b[0m\"] { \
      composer.handle_paste(paste.to_string()); \
      assert_eq!(composer.snapshot_draft(), selected_draft); }";
      Setup "let terminal = render_composer(&composer, 70);";
      Snapshot "insta::assert_snapshot!(\"history_search_empty_paste\", \
      terminal.backend());" ]

(* src/bottom_pane/chat_composer/history_search_paste_tests.rs:121 *)
let history_search_paste_shows_separators_and_matches_original_query () =
  scenario
    [ Setup "let mut composer = composer_with_history();";
      Act "for entry in [\"foobarbaz\", \"foo↵bar⇥baz\"] { composer \
      .history \
      .record_local_submission(HistoryEntry::new(entry.to_string())); }";
      Setup "let query = \"foo\\nbar\\tbaz\";";
      Setup "let reverse_search = KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL);";
      Act "composer.handle_key_event(reverse_search);";
      Act "composer.handle_paste(query.to_string());";
      Check "assert_eq!(composer.history_search.as_ref().unwrap().query, \
      query);";
      Check "assert_eq!(composer.draft.textarea.text(), \"draft\");";
      Setup "let terminal = render_composer(&composer, 70);";
      Setup "let cursor = composer.cursor_pos_with_options( \
      terminal.size().unwrap().into(), \
      ComposerRenderOptions::default(), );";
      Check "assert_eq!(cursor, Some((31, 4)));";
      Snapshot "insta::assert_snapshot!( \"history_search_pasted_separators\", \
      format!(\"{}\\nCursor: {cursor:?}\", terminal.backend()) );";
      Act "composer.handle_key_event(KeyCode::Esc.into());";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(query.to_string()));";
      Act "composer.handle_key_event(reverse_search);";
      Act "composer.handle_paste(query.to_string());";
      Act "composer.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(!composer.history_search_active());";
      Check "assert_eq!(composer.draft.textarea.text(), query);" ]

(* src/bottom_pane/chat_composer/history_search_paste_tests.rs:158 *)
let history_search_paste_preserves_original_draft_on_miss_and_cancel () =
  scenario
    [ Setup "let mut composer = composer_with_history();";
      Act "composer.handle_paste(\"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD \
      + 1));";
      Act "composer.draft.textarea.set_cursor( 2);";
      Setup "let original_draft = composer.snapshot_draft();";
      Check "for cancel_key in [ KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE), KeyEvent::new(KeyCode::Char('c'), \
      KeyModifiers::CONTROL), ] { \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL)); composer.handle_paste ..." ]

(* src/bottom_pane/chat_composer/history_search_paste_tests.rs:186 *)
let history_search_paste_uses_full_sanitized_text () =
  scenario
    [ Setup "let temp = tempfile::tempdir().unwrap();";
      Setup "let image_path = temp.path().join(\"history.png\");";
      Act "image::RgbaImage::new( 1, 1) .save(&image_path) .unwrap();";
      Setup "let image_path = image_path.to_string_lossy().into_owned();";
      Setup "let large_paste = \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + \
      1);";
      Check "for (pasted, query) in [ (image_path.clone(), image_path), \
      (large_paste.clone(), large_paste), ( \
      \"é\\r\\n中\\r\\x1b[31mtext\\x1b[0m\".to_string(), \
      \"é\\n中\\ntext\".to_string(), ), ] { let mut composer = \
      composer_with_history(); composer .history .r ..." ]

(* ---- src/bottom_pane/chat_composer/image_completion_tests.rs ---- *)

(* src/bottom_pane/chat_composer/image_completion_tests.rs:11 *)
let image_completion_submits_the_file_from_the_search_root () =
  scenario
    [ Setup "let tmp = tempdir().expect(\"create TempDir\");";
      Setup "let path = tmp.path().join(\"snap4.png\");";
      Act "image::RgbaImage::new(1, 1).save(&path).expect(\"write PNG\");";
      Check "for mentions_v2 in [false, true] { let (mut composer, _rx) = \
      new_test_composer(); \
      composer.set_mentions_v2_enabled(mentions_v2); \
      complete_file(&mut composer, \"@snap\", \"@snap\".len(), \
      \"snap\", path.clone()); insta::allow_duplicates! { insta ..." ]

(* src/bottom_pane/chat_composer/image_completion_tests.rs:32 *)
let image_completion_keeps_a_named_pipe_as_relative_text () =
  scenario
    [ Setup "let tmp = tempdir().expect(\"create TempDir\");";
      Setup "let path = tmp.path().join(\"pipe.png\");";
      Setup "let status = std::process::Command::new(\"mkfifo\") \
      .arg(&path) .status() .expect(\"run mkfifo\");";
      Check "assert!(status.success());";
      Setup "let (mut composer, _rx) = new_test_composer();";
      Act "complete_file(&mut composer, \"@pipe\", \"@pipe\".len(), \
      \"pipe\", path);";
      Snapshot "insta::assert_snapshot!(composer.current_text().trim_end(), \
      @\"pipe.png\");" ]

(* ---- src/bottom_pane/chat_composer/mentions_layout_tests.rs ---- *)

(* src/bottom_pane/chat_composer/mentions_layout_tests.rs:39 *)
let render_overlay () =
  scenario
    [ Setup "let options = \
      composer.resolve_render_options(ComposerRenderOptions { \
      command_popup_placement: CommandPopupPlacement::Overlay, \
      footer: Some(footer), ..Default::default() });";
      Setup "let mut buffer = Buffer::empty(Rect::new( 0, 0, size.width, \
      size.height, ));";
      Setup "let height = composer .desired_height_with_options(size.width, \
      options) .min(size.height);";
      Setup "let area = Rect::new( 0, size.height - height, size.width, \
      height);";
      Act "for y in 0..area.y { Line::from(format!(\"Transcript row \
      {y:02}: behind the menu\").magenta()) .render(Rect::new( 0, y, \
      size.width, 1), &mut buffer); }";
      Act "composer.render_with_options(area, &mut buffer, None, \
      options);";
      Act "( buffer, area, composer.cursor_pos_with_options(area, \
      options), )" ]

(* src/bottom_pane/chat_composer/mentions_layout_tests.rs:71 *)
let buffer_text () =
  scenario
    [ Act "buffer .content .chunks(usize::from(buffer.area.width)) \
      .map(|row| { row.iter() .map(ratatui::buffer::Cell::symbol) \
      .collect::<String>() .trim_end() .to_string() }) \
      .collect::<Vec<_>>() .join(\"\\n\")" ]

(* src/bottom_pane/chat_composer/mentions_layout_tests.rs:87 *)
let mention_scopes_overlay_history_without_moving_composer_or_footer () =
  scenario
    [ Setup "let footer = TranscriptFooter { text: \"TRANSCRIPT \
      STATUS\".into(), cursor_column: None, focus: \
      TranscriptFocus::Passive, };";
      Check "for (width, height) in [(80, 32), (40, 32), (80, 12), (80, 7), \
      (80, 6), (80, 5)] { let mut composer = composer(); \
      composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE)); let size = Size::new(width, height); let \
      (close ..." ]

(* src/bottom_pane/chat_composer/mentions_layout_tests.rs:155 *)
let mention_menu_reserves_height_above_composer_and_owns_cursor_over_interactive_footer () =
  scenario
    [ Setup "let composer = composer();";
      Setup "let footer = TranscriptFooter { text: \"Find: needle\".into(), \
      cursor_column: Some(6), focus: TranscriptFocus::Keyboard, };";
      Setup "let options = \
      composer.resolve_render_options(ComposerRenderOptions { \
      footer: Some(&footer), ..Default::default() });";
      Check "assert!(options.footer.is_none());";
      Setup "let width = 80;";
      Setup "let area = Rect::new( 0, 0, width, \
      composer.desired_height_with_options(width, options), );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "composer.render_with_options(area, &mut buffer, None, \
      options);";
      Setup "let ComposerLayout { composer: surface, textarea, popup, \
      status, .. } = composer.layout_with_options(area, options);";
      Check "assert_eq!((popup.bottom(), surface.bottom()), (surface.y, \
      status.y));";
      Check "assert_eq!( composer.cursor_pos_with_options(area, options), \
      Some((3, textarea.y)) );";
      Snapshot "insta::assert_snapshot!(\"mention_menu_above_composer\", \
      buffer_text(&buffer));" ]

(* src/bottom_pane/chat_composer/mentions_layout_tests.rs:192 *)
let fallback_completions_keep_the_draft_cursor_and_footer_anchored () =
  scenario
    [ Setup "let footer = TranscriptFooter { text: \"TRANSCRIPT \
      STATUS\".into(), cursor_column: None, focus: \
      TranscriptFocus::Passive, };";
      Check "for (width, height) in [(80, 24), (40, 16), (20, 5)] { for \
      token in [\"$\", \"@\"] { let mut composer = composer(); \
      composer.popups.active = ActivePopup::None; \
      composer.draft.textarea.set_text_clearing_elements(token); let \
      size = Size::new(w ..." ]

(* src/bottom_pane/chat_composer/mentions_layout_tests.rs:245 *)
let task_mention_titles_are_normalized_and_bounded_before_insertion () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_mentions_v2_enabled( true);";
      Act "composer.set_task_mentions_enabled( true);";
      Act "composer.set_text_content(\"@task\".to_string(), Vec::new(), \
      Vec::new());";
      Setup "let task = crate::task_mentions::TaskMention { thread_id: \
      \"task-123\".to_string(), title: format!(\"task\\n\\t{}é{}\", \
      \"a\".repeat(154), \"é\".repeat(200)), label_style: \
      crate::thread_label::ThreadLabelStyle::Plain, cwd: \
      \"/workspace/project\".to_ ...";
      Act "composer.on_task_search_result(Some(\"task\"), false, \
      vec![task.clone()]);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!( composer.mention_bindings(), vec![MentionBinding { \
      sigil: '@', mention: format!(\"task {}é\", \"a\".repeat(154)), \
      path: \"thread://task-123\".to_string(), }] );";
      Act "composer.draft.textarea.set_text_clearing_elements(\"@task\");";
      Act "composer.sync_popups();";
      Act "composer.on_task_search_result(Some(\"task\"), false, \
      vec![task]);";
      Check "assert!(matches!(&composer.popups.active, \
      ActivePopup::MentionV2(popup) if popup.selected().is_some()));";
      Check "for (plugin_path, legacy_structured) in [ \
      (\"plugin://sample@test\", false), \
      (\"plugin://plugins~Plugin_sample\", false), \
      (\"plugin://plugins~Plugin_sample\", true), ] { let plugin = \
      if legacy_structured { \"@sample\".into() } else { \
      format!(\"[@ ..." ]

(* ---- src/bottom_pane/chat_composer/mouse_tests.rs ---- *)

(* src/bottom_pane/chat_composer/mouse_tests.rs:24 *)
let composer_mouse_edits_flush_typing_and_reconcile_placeholders () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.insert_str(\"hello\");";
      Act "composer .draft .paste_burst \
      .begin_with_retro_grabbed(\"\\nworld\".into(), \
      Instant::now());";
      Setup "let area = Rect::new( 0, 0, 80, 4, );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render(area, &mut buf);";
      Setup "let (x, y) = composer.cursor_pos(area).unwrap();";
      Check "assert_eq!(buf[(x - 5, y)].symbol(), \"h\");";
      Act "mouse(&mut composer, area, Down(Left), x - 5, y);";
      Act "composer.insert_str(\"X\");";
      Check "assert_eq!(composer.current_text(), \"Xhello\\nworld\");";
      Act "composer.handle_paste(\"z\".repeat(LARGE_PASTE_CHAR_THRESHOLD \
      + 1));";
      Check "for path in [Some(\"first.png\"), Some(\"second.png\"), None] \
      { composer.render(area, &mut Buffer::empty(area)); let (x, y) \
      = composer.cursor_pos(area).unwrap(); for kind in [Down(Left), \
      Up(Left), Down(Left), Up(Left)] { mouse(&mut composer, ..." ]

(* src/bottom_pane/chat_composer/mouse_tests.rs:62 *)
let recovery_keeps_unselected_text_after_a_held_replace_key () =
  scenario
    [ Check "for (text, expected) in [(\"abcd\", \"aXd\"), (\"!abcd\", \
      \"!aXd\")] { let (mut composer, _rx) = new_test_composer(); \
      composer.set_text_content(text.into(), Vec::new(), \
      Vec::new()); composer.draft.textarea.set_cursor( 0); \
      composer.set_vim_enable ..." ]

(* src/bottom_pane/chat_composer/mouse_tests.rs:92 *)
let backspace_deletes_a_body_selection_before_an_absorbed_prefix () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.insert_str(\"!review text\");";
      Setup "let area = Rect::new( 0, 0, 80, 4, );";
      Act "composer.render(area, &mut Buffer::empty(area));";
      Setup "let (x, y) = composer.cursor_pos(area).unwrap();";
      Act "for (kind, column) in [ (Down(Left), x), \
      (MouseEventKind::Drag(Left), x - \"review text\".len() as \
      u16), (Up(Left), x - \"review text\".len() as u16), ] { \
      mouse(&mut composer, area, kind, column, y); }";
      Act "composer.handle_key_event(KeyCode::Backspace.into());";
      Check "assert_eq!(composer.current_text(), \"!\");";
      Check "assert_eq!(composer.draft.textarea.mouse_selection_range(), \
      None);" ]

(* src/bottom_pane/chat_composer/mouse_tests.rs:115 *)
let selected_text_navigation_does_not_recall_history_or_select_images () =
  scenario
    [ Check "for (key, remote) in [ (KeyCode::Up, false), (KeyCode::Down, \
      false), (KeyCode::Up, true), ] { let (mut composer, _rx) = \
      new_test_composer(); for text in [\"first\", \"second\"] { \
      composer .history .record_local_submission(HistoryEntry::new(t \
      ..." ]

(* src/bottom_pane/chat_composer/mouse_tests.rs:166 *)
let right_click_copy_uses_the_refreshed_editor_bounds () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.insert_str(\"hello world\");";
      Setup "let area = Rect::new( 0, 0, 40, 4, );";
      Act "composer.render(area, &mut Buffer::empty(area));";
      Setup "let (x, y) = composer.cursor_pos(area).unwrap();";
      Act "for (kind, column) in [ (Down(Left), x - 11), \
      (MouseEventKind::Drag(Left), x - 6), (Up(Left), x - 6), ] { \
      mouse(&mut composer, area, kind, column, y); }";
      Setup "let click = MouseEvent { kind: Down(Right), column: x - 9, \
      row: y, modifiers: KeyModifiers::NONE, };";
      Check "assert_eq!( composer.copy_selection(&TuiEvent::Mouse(click), \
      |text| { assert_eq!(text, \"hello\"); \
      Ok(CopyStatus::Unconfirmed) }), Some((5, \
      Ok(CopyStatus::Unconfirmed))) );";
      Setup "let shifted_area = Rect::new( 0, 10, 20, 4, );";
      Check "assert!(composer.prepare_mouse(click));";
      Act "composer.render(shifted_area, &mut \
      Buffer::empty(shifted_area));";
      Check "assert_eq!( composer.copy_selection(&TuiEvent::Mouse(click), \
      |_| unreachable!()), None );";
      Setup "let (_, row) = composer.cursor_pos(shifted_area).unwrap();";
      Check "assert_eq!( \
      composer.copy_selection(&TuiEvent::Mouse(MouseEvent { row, \
      ..click }), |text| { assert_eq!(text, \"hello\"); \
      Ok(CopyStatus::Unconfirmed) }), Some((5, \
      Ok(CopyStatus::Unconfirmed))) );";
      Check "assert_eq!(composer.current_text(), \"hello world\");";
      Setup "let event = TuiEvent::Mouse(MouseEvent { row, ..click });";
      Act "composer.copy_selection(&event, |_| \
      Ok(CopyStatus::Pending(1)));";
      Act "for (kind, column) in [ (Down(Left), x - 11), \
      (MouseEventKind::Drag(Left), x - 6), (Up(Left), x - 6), ] { \
      mouse(&mut composer, shifted_area, kind, column, row); }";
      Setup "let selection = \
      composer.draft.textarea.mouse_selection_range();";
      Check "assert_eq!( composer.finish_copy(&(1, \
      Ok(CopyStatus::Confirmed)), true), None );";
      Check "assert_eq!(composer.draft.textarea.mouse_selection_range(), \
      selection);";
      Setup "let key = TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), \
      KeyModifiers::CONTROL));";
      Act "composer.copy_selection(&key, |_| Ok(CopyStatus::Pending(2)));";
      Setup "let paste_target = \
      composer.clipboard_paste_target(Some(KeyCode::Insert));";
      Check "assert_eq!( composer.finish_copy(&(2, \
      Ok(CopyStatus::Confirmed)), true), Some(5) );";
      Check "assert_eq!(composer.draft.textarea.mouse_selection_range(), \
      None);";
      Check "assert_ne!( \
      composer.clipboard_paste_target(Some(KeyCode::Insert)), \
      paste_target );" ]

(* src/bottom_pane/chat_composer/mouse_tests.rs:244 *)
let selection_release_copies_and_keeps_the_editable_selection () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.insert_str(\"hello world\");";
      Setup "let area = Rect::new( 0, 0, 40, 4, );";
      Act "composer.render(area, &mut Buffer::empty(area));";
      Setup "let (x, y) = composer.cursor_pos(area).unwrap();";
      Setup "let release = MouseEvent { kind: Up(Left), column: x - 6, row: \
      y, modifiers: KeyModifiers::NONE, };";
      Act "for (kind, column) in [ (Down(Left), x - 11), \
      (MouseEventKind::Drag(Left), x - 6), (Up(Left), x - 6), ] { \
      mouse(&mut composer, area, kind, column, y); }";
      Setup "let selection_copy = crate::tui::SelectionCopy::on_select( \
      true, true, false, );";
      Setup "let owner = std::sync::Arc::new(());";
      Setup "let retained = std::sync::Arc::downgrade(&owner);";
      Check "assert_eq!( composer.copy_selection_on_release(release, \
      selection_copy, |text, policy| { assert_eq!((text, policy), \
      (\"hello\", selection_copy)); (Ok(CopyStatus::Confirmed), \
      Some(owner)) }), Some((5, Some(Ok(CopyStatus::Confirmed)))) );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "composer.render(area, &mut buffer);";
      Setup "let highlight = (x - 11..x) .map(|column| { buffer[(column, \
      y)] .modifier .contains(ratatui::style::Modifier::REVERSED) }) \
      .collect::<Vec<_>>();";
      Check "assert_eq!( highlight, vec![ true, true, true, true, true, \
      false, false, false, false, false, false ] );";
      Check "assert!(retained.upgrade().is_some());";
      Act "composer.insert_str(\"X\");";
      Check "assert_eq!(composer.current_text(), \"X world\");";
      Check "assert!(retained.upgrade().is_none());" ]

(* src/bottom_pane/chat_composer/mouse_tests.rs:302 *)
let selection_release_reports_only_clipboard_result () =
  scenario
    [ Check "for (clipboard, expected) in [(true, \
      Some(Ok(CopyStatus::Pending(7)))), (false, None)] { let (mut \
      composer, _rx) = new_test_composer(); \
      composer.insert_str(\"hello world\"); let area = Rect::new( 0, \
      0, 40, 4, ); composer.render(area, &mut ..." ]

(* ---- src/bottom_pane/chat_composer/paste_tests.rs ---- *)

(* src/bottom_pane/chat_composer/paste_tests.rs:14 *)
let pasting_fifo_path_keeps_it_editable () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let name = \"tty.usbserial-110\";";
      Setup "let status = std::process::Command::new(\"mkfifo\") \
      .arg(dir.path().join(name)) .status() .unwrap();";
      Check "assert!(status.success());";
      Setup "let (mut composer, _rx) = new_test_composer();";
      Setup "let prefix = \
      shlex::try_quote(dir.path().to_str().unwrap()).unwrap();";
      Act "composer.handle_paste(format!(\"{prefix}/{name}\"));";
      Act "composer.handle_key_event(KeyEvent::from(KeyCode::Backspace));";
      Snapshot "insta::assert_snapshot!( \
      composer.current_text().strip_prefix(prefix.as_ref()).unwrap(), @\"/tty.usbserial-11\" );" ]

(* src/bottom_pane/chat_composer/paste_tests.rs:34 *)
let paste_burst_keeps_newlines_after_short_unicode_and_flushed_lines () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "for ch in \"有几个问题:\".chars() { \
      composer.handle_key_event(KeyCode::Char(ch).into()); }";
      Check "assert_eq!(composer.current_text(), \"有几个问题:\");";
      Check "for line in [\"- first\", \"- second\"] { let (result, _) = \
      composer.handle_key_event(KeyCode::Enter.into()); \
      assert_eq!(result, InputResult::None); assert_eq!( \
      composer.handle_key_event(KeyCode::Tab.into()).0, \
      InputResult::None ); for ch in ...";
      Snapshot "insta::assert_snapshot!(composer.current_text(), @\"有几个问题: \
      \\t- first \\t- second\");";
      Act "tokio::time::advance(Duration::from_secs(1)).await;";
      Setup "let expected = InputResult::Submitted { text: \
      composer.current_text(), text_elements: Vec::new(), };";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyCode::Enter.into());";
      Check "assert_eq!(result, expected);" ]

(* src/bottom_pane/chat_composer/paste_tests.rs:67 *)
let paste_burst_tabs_preserve_multiline_draft () =
  scenario
    [ Check "for running in [false, true] { for first_line in [\"x\", \
      \"界\", \"first line\\n\"] { let (mut composer, _rx) = \
      new_test_composer(); composer.set_task_running(running); let \
      mut now = Instant::now(); let payload = \
      format!(\"{first_line}\\t\\tsecond ..." ]

(* src/bottom_pane/chat_composer/paste_tests.rs:120 *)
let paste_burst_tabs_refresh_idle_timeout () =
  scenario
    [ Check "for first_char in ['x', '界'] { let (mut composer, _rx) = \
      new_test_composer(); let mut now = Instant::now(); \
      composer.handle_input_basic_with_time(KeyEvent::from(KeyCode::Char(first_char)), now); assert!(composer.handle_paste_tab(KeyEvent ..." ]

(* src/bottom_pane/chat_composer/paste_tests.rs:142 *)
let paste_burst_tab_does_not_accept_a_completion () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.insert_str(\"/\");";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::Command(_)));";
      Act "composer .draft .paste_burst \
      .begin_with_retro_grabbed(\"review this\".to_string(), \
      Instant::now());";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Check "assert_eq!(result, InputResult::None);";
      Setup "let pasted = composer .draft .paste_burst \
      .flush_before_modified_input() .unwrap();";
      Act "composer.handle_paste(pasted);";
      Check "assert_eq!(composer.current_text(), \"/review this\\t\");" ]

(* src/bottom_pane/chat_composer/paste_tests.rs:164 *)
let paste_burst_expired_before_tab_still_queues () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_task_running( true);";
      Act "composer.handle_input_basic_with_time( \
      KeyEvent::from(KeyCode::Char('x')), Instant::now() - \
      Duration::from_secs( 1), );";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Check "assert_eq!( result, InputResult::Queued { text: \
      \"x\".to_string(), text_elements: Vec::new(), action: \
      QueuedInputAction::Plain, pending_pastes: Vec::new(), } );" ]

(* src/bottom_pane/chat_composer/paste_tests.rs:186 *)
let paste_burst_modified_queue_binding_still_dispatches () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_task_running( true);";
      Act "composer.keymap.composer.queue = \
      vec![key_hint::ctrl(KeyCode::Char('q'))];";
      Act "composer.handle_input_basic_with_time(KeyEvent::from(KeyCode::Char('x')), Instant::now());";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('q'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!( result, InputResult::Queued { text: \
      \"x\".to_string(), text_elements: Vec::new(), action: \
      QueuedInputAction::Plain, pending_pastes: Vec::new(), } );" ]

(* src/bottom_pane/chat_composer/paste_tests.rs:207 *)
let pasting_filepath_attaches_image () =
  scenario
    [ Setup "let tmp = tempdir().expect(\"create TempDir\");";
      Setup "let tmp_path: PathBuf = \
      tmp.path().join(\"codex_tui_test_paste_image.png\");";
      Setup "let img: ImageBuffer<Rgba<u8>, Vec<u8>> = \
      ImageBuffer::from_fn(3, 2, |_x, _y| Rgba([1, 2, 3, 255]));";
      Act "img.save(&tmp_path).expect(\"failed to write temp png\");";
      Setup "let (mut composer, _rx) = new_test_composer();";
      Setup "let needs_redraw = \
      composer.handle_paste(tmp_path.to_string_lossy().to_string());";
      Check "assert!(needs_redraw);";
      Check "assert!(composer.draft.textarea.text().starts_with(\"[Image \
      #1] \"));";
      Setup "let imgs = composer.take_recent_submission_images();";
      Check "let [attachment] = imgs.as_slice() else { panic!(\"expected \
      one image attachment\"); };";
      Setup "let expected = std::fs::read(&tmp_path).unwrap();";
      Act "std::fs::write(&tmp_path, b\"changed\").unwrap();";
      Check "assert_eq!(std::fs::read(attachment).unwrap(), expected);";
      Setup "let next = composer .app_event_tx \
      .new_scope(composer.app_event_tx.channel());";
      Act "drop(composer);";
      Check "assert_eq!(std::fs::read(attachment).unwrap(), expected);";
      Act "next.pasted_images.clear();";
      Check "assert!(!attachment.exists());";
      Check "assert_eq!(std::fs::read(tmp_path).unwrap(), b\"changed\");" ]

(* src/bottom_pane/chat_composer/paste_tests.rs:238 *)
let pasting_relative_image_paths_preserves_shell_escaping () =
  scenario
    [ Setup "let tmp = \
      tempfile::tempdir_in(std::env::current_dir().unwrap()).unwrap();";
      Setup "let prefix = \
      tmp.path().file_name().unwrap().to_str().unwrap();";
      Act "for (name, color) in [ (\"plain.png\", [1u8, 2, 3, 255]), \
      (\"O'Brien.png\", [4, 5, 6, 255]), (\"O'Brien image.png\", [7, \
      8, 9, 255]), (\"O\\\\'Brien.png\", [10, 11, 12, 255]), \
      (\"'plain'.png\", [13, 14, 15, 255]), (\"Photo of \
      O'Brien.png\", [16, 17, 1 ...";
      Check "for (pasted, expected) in [ (\"plain.png\", \"plain.png\"), \
      (\"O'Brien.png\", \"O'Brien.png\"), (\"O'Brien image.png\", \
      \"O'Brien image.png\"), (\"\\\"O'Brien image.png\\\"\", \
      \"O'Brien image.png\"), (\"'O'\\\\''Brien image.png'\", \
      \"O'Brien image.png\"), (\"O\\\\'B ..." ]

(* src/bottom_pane/chat_composer/paste_tests.rs:299 *)
let pasting_invalid_image_paths_keeps_the_exact_text () =
  scenario
    [ Setup "let tmp = \
      tempfile::tempdir_in(std::env::current_dir().unwrap()).unwrap();";
      Setup "let prefix = \
      tmp.path().file_name().unwrap().to_str().unwrap();";
      Act "for name in [\"plain.png\", \"plain.png plain.png\"] { \
      ImageBuffer::from_pixel(3, 2, Rgba([1u8, 2, 3, 255])) \
      .save(tmp.path().join(name)) .unwrap(); }";
      Act "for name in [ \"O'Brien.txt\", \"O'Broken.png\", \"Photo of \
      O'Brien.txt\", \"Photo of O'Broken.png\", ] { \
      std::fs::write(tmp.path().join(name), b\"not an \
      image\").unwrap(); }";
      Check "for pasted in [ format!(\"{prefix}/plain.png plain.png\"), \
      format!(\"{prefix}/plain.png {prefix}/plain.png\"), \
      format!(\"{prefix}/plain.png '{prefix}/missing.png\"), \
      format!(\"{prefix}/plain.png {prefix}/plain.png \
      '{prefix}/missing.png\"), forma ..." ]

(* src/bottom_pane/chat_composer/paste_tests.rs:342 *)
let oversized_pasted_image_reports_error_without_copying () =
  scenario
    [ Setup "let tmp = tempdir().unwrap();";
      Setup "let path = tmp.path().join(\"oversized.png\");";
      Act "ImageBuffer::from_pixel(1, 1, Rgba([0u8, 0, 0, 255])) \
      .save(&path) .unwrap();";
      Act "std::fs::OpenOptions::new() .write(true) .open(&path) \
      .unwrap() \
      .set_len(crate::clipboard_paste::MAX_PASTED_IMAGE_BYTES + 1) \
      .unwrap();";
      Setup "let (mut composer, mut rx) = new_test_composer();";
      Act "composer.set_text_content(\"draft\".to_string(), Vec::new(), \
      Vec::new());";
      Setup "let before = composer.draft_snapshot();";
      Setup "let now = Instant::now();";
      Act "composer.draft.paste_burst.on_plain_char_no_hold(now);";
      Act "composer .draft .paste_burst \
      .begin_with_retro_grabbed(path.to_string_lossy().into_owned(), \
      now);";
      Setup "let flushed_at = now + \
      PasteBurst::recommended_active_flush_delay();";
      Check "assert!(composer.handle_paste_burst_flush(flushed_at));";
      Check "assert_eq!(composer.draft_snapshot(), before);";
      Check "assert!(!composer.handle_paste_enter(flushed_at));";
      Check "let AppEvent::InsertHistoryCell(cell) = rx.try_recv().unwrap() \
      else { panic!(\"expected an image paste error\"); };";
      Setup "let message = cell .display_lines( 80) .into_iter() \
      .map(|line| line.to_string()) .collect::<Vec<_>>() \
      .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(\"oversized_pasted_image_error\", \
      message);" ]

(* src/bottom_pane/chat_composer/paste_tests.rs:382 *)
let burst_paste_fast_small_buffers_and_flushes_on_stop () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Setup "let count = 32;";
      Setup "let mut now = Instant::now();";
      Setup "let step = Duration::from_millis( 1);";
      Check "for _ in 0..count { let _ = \
      composer.handle_input_basic_with_time( \
      KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE), now, ); \
      assert!( composer.is_in_paste_burst(), \"expected active paste \
      burst during fast typing\" ); assert!( compose ...";
      Check "assert!( composer.draft.textarea.text().is_empty(), \"text \
      should remain empty until flush\" );";
      Setup "let flush_time = now + \
      PasteBurst::recommended_active_flush_delay() + step;";
      Setup "let flushed = composer.handle_paste_burst_flush(flush_time);";
      Check "assert!(flushed, \"expected buffered text to flush after \
      stop\");";
      Check "assert_eq!(composer.draft.textarea.text(), \
      \"a\".repeat(count));";
      Check "assert!( composer.draft.pending_pastes.is_empty(), \"no \
      placeholder for small burst\" );" ]

(* ---- src/bottom_pane/chat_composer/popup_state_tests.rs ---- *)

(* src/bottom_pane/chat_composer/popup_state_tests.rs:6 *)
let dismissed_tokens_after_adjacent_elements_are_occurrence_scoped () =
  scenario
    [ Setup "let first_bound = \"$bound1\";";
      Setup "let second_bound = \"$bound2\";";
      Setup "let token = \"$other\";";
      Setup "let text = format!(\"{first_bound}{token} \
      {second_bound}{token}\");";
      Setup "let first_start = first_bound.len();";
      Setup "let second_start = text.rfind(token).expect(\"second token\");";
      Setup "let second_bound_start = \
      text.find(second_bound).expect(\"second bound mention\");";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(&text);";
      Act "textarea.add_element_range(0..first_start);";
      Act "textarea.add_element_range(second_bound_start..second_bound_start + second_bound.len());";
      Setup "let dismissed = DismissedToken::new( &textarea, \
      first_start..first_start + token.len(), \"other\".to_string(), \
      );";
      Check "assert!(!dismissed.matches( &textarea, \
      &(second_start..second_start + token.len()), \"other\", ));" ]

(* src/bottom_pane/chat_composer/popup_state_tests.rs:32 *)
let nested_at_query_does_not_count_as_complete_dismissed_token () =
  scenario
    [ Setup "let text = \"@ma@latest @ma\";";
      Setup "let second_start = text.rfind(\"@ma\").expect(\"second \
      token\");";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(text);";
      Check "assert_eq!( complete_token_occurrences_before(&textarea, \
      \"@ma\", second_start), 0 );" ]

(* src/bottom_pane/chat_composer/popup_state_tests.rs:45 *)
let non_sigil_elements_delimit_dismissed_token_occurrences () =
  scenario
    [ Setup "let token = \"$other\";";
      Setup "let first_element = \"[one]\";";
      Setup "let text = format!(\"{token}{first_element} {token}\");";
      Setup "let second_start = text.rfind(token).expect(\"second token\");";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(&text);";
      Act "textarea.add_element_range(token.len()..token.len() + \
      first_element.len());";
      Setup "let dismissed = DismissedToken::new(&textarea, 0..token.len(), \
      \"other\".to_string());";
      Check "assert!(!dismissed.matches( &textarea, \
      &(second_start..second_start + token.len()), \"other\", ));" ]

(* ---- src/bottom_pane/chat_composer/reconnect_tests.rs ---- *)

(* src/bottom_pane/chat_composer/reconnect_tests.rs:10 *)
let draft_handoff_preserves_newline_after_short_unicode_prefix () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Check "for key in [KeyCode::Char('猫'), KeyCode::Enter, \
      KeyCode::Char('犬')] { assert_eq!( \
      composer.handle_restricted_key(key.into(), \
      RestrictedInputMode::DraftHandoff), InputResult::None, ); }";
      Act "tokio::time::advance(Duration::from_millis( 100)).await;";
      Act "composer.flush_paste_burst_if_due();";
      Act "composer.handle_restricted_key(KeyCode::Enter.into(), \
      RestrictedInputMode::DraftHandoff);";
      Snapshot "insta::assert_snapshot!(composer.current_text(), @\"猫 犬\");";
      Setup "let (mut composer, _) = new_test_composer();";
      Act "composer.handle_key_event(KeyCode::Char('猫').into());";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(matches!(result, InputResult::Submitted { text, .. } \
      if text == \"猫\"));" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:31 *)
let handoff_edit_discards_stale_command_before_ordinary_enter () =
  scenario
    [ Check "for bracketed_paste in [true, false] { let (mut composer, _) = \
      new_test_composer(); if bracketed_paste { \
      composer.handle_paste(\"/quit\".into()); \
      assert!(matches!(composer.popups.active, \
      ActivePopup::Command(_))); } else { for ch in \"/quit ..." ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:60 *)
let offline_delete_reveals_the_edited_row_without_moving_the_caret () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Setup "let area = Rect::new( 0, 0, 40, 8, );";
      Setup "let options = ComposerRenderOptions { max_height: \
      Some(area.height), ..ComposerRenderOptions::default() };";
      Setup "let text = (1..=20) .map(|n| format!(\"line {n:02} abc\")) \
      .collect::<Vec<_>>() .join(\"\\n\");";
      Act "composer.set_text_content(text.clone(), Vec::new(), \
      Vec::new());";
      Setup "let cursor = text.len() - 2;";
      Act "composer.draft.textarea.set_cursor(cursor);";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "composer.render_with_options(area, &mut buffer, None, \
      options);";
      Setup "let (x, y) = composer.cursor_pos_with_options(area, \
      options).unwrap();";
      Check "for _ in 0..3 { assert!(composer.handle_mouse(MouseEvent { \
      kind: MouseEventKind::ScrollUp, column: x, row: y, modifiers: \
      KeyModifiers::NONE, })); }";
      Check "for key in [KeyCode::Null, KeyCode::Enter, KeyCode::Tab] { \
      composer.handle_restricted_key(key.into(), \
      RestrictedInputMode::Disconnected); let mut buffer = \
      Buffer::empty(area); composer.render_with_options(area, &mut \
      buffer, None, options ...";
      Act "composer.handle_restricted_key(KeyCode::Delete.into(), \
      RestrictedInputMode::Disconnected);";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "composer.render_with_options(area, &mut buffer, None, \
      options);";
      Check "assert_eq!( (composer.current_text(), \
      composer.draft.textarea.cursor()), (text.replace(\"line 20 \
      abc\", \"line 20 ac\"), cursor) );";
      Check "assert!(composer.cursor_pos_with_options(area, \
      options).is_some());";
      Setup "let rows = buffer .content .chunks(usize::from(area.width)) \
      .map(|row| { row.iter() .map(ratatui::buffer::Cell::symbol) \
      .collect::<String>() }) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(\"offline_delete_after_wheel\", rows);" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:116 *)
let reconnect_expands_pastes_preserving_images_and_cursor () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Setup "let paste = \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 1);";
      Act "composer.handle_paste(paste.clone());";
      Act "composer.attach_image(PathBuf::from(\"local.png\"));";
      Act "composer.handle_paste(paste);";
      Setup "let expanded = composer.current_text_with_pending();";
      Setup "let images = composer.draft_snapshot().local_images;";
      Act "composer.handle_restricted_key( \
      KeyEvent::new(KeyCode::Char('!'), KeyModifiers::NONE), \
      RestrictedInputMode::Disconnected, );";
      Setup "let draft = composer.draft_snapshot();";
      Check "assert_eq!( ( draft.text, draft.cursor, draft.local_images, \
      draft.pending_pastes ), ( format!(\"{expanded}!\"), \
      expanded.len() + 1, images, Vec::new() ) );";
      Check "assert_eq!(draft.text_elements.len(), 1);" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:147 *)
let reconnect_edit_removes_deleted_attachment_and_paste_metadata () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Act "composer.attach_image(PathBuf::from(\"local.png\"));";
      Act "composer.handle_paste(\"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD \
      + 1));";
      Act "composer.handle_restricted_key( \
      KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL), \
      RestrictedInputMode::Disconnected, );";
      Setup "let draft = composer.draft_snapshot();";
      Check "assert_eq!( (draft.text, draft.local_images, \
      draft.pending_pastes), (String::new(), Vec::new(), Vec::new()) \
      );" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:163 *)
let reconnect_edit_cancels_history_preview_without_losing_original_draft () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Act "composer.set_text_content(\"original draft\".into(), \
      Vec::new(), Vec::new());";
      Act "composer.draft.textarea.set_cursor( 14);";
      Act "composer.begin_history_search();";
      Act "composer.apply_history_search_result(HistorySearchResult::Found(HistoryEntry::new( \"history preview\".into(), )));";
      Act "composer.handle_restricted_key( \
      KeyEvent::new(KeyCode::Char('!'), KeyModifiers::NONE), \
      RestrictedInputMode::Disconnected, );";
      Check "assert_eq!(composer.current_text(), \"original draft!\");";
      Check "assert!(!composer.history_search_active());" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:180 *)
let unavailable_thread_dispatches_recovery_and_local_commands () =
  scenario
    [ Check "for command in [ SlashCommand::New, SlashCommand::Clear, \
      SlashCommand::Resume, SlashCommand::Agents, \
      SlashCommand::MultiAgents, SlashCommand::Quit, \
      SlashCommand::Exit, SlashCommand::Status, \
      SlashCommand::DebugConfig, SlashCommand::Pwd, S ..." ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:234 *)
let unavailable_thread_accepts_highlighted_recovery_completion () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Act "for ch in \"/sub\".chars() { composer.handle_restricted_key( \
      KeyCode::Char(ch).into(), \
      RestrictedInputMode::UnavailableThread, ); }";
      Setup "let mut terminal = \
      ratatui::Terminal::new(ratatui::backend::TestBackend::new(80, \
      10)).unwrap();";
      Act "terminal .draw(|frame| composer.render(frame.area(), \
      frame.buffer_mut())) .unwrap();";
      Snapshot "insta::assert_snapshot!(\"unavailable_thread_recovery_completion\", terminal.backend());";
      Check "assert_eq!( composer.handle_restricted_key( \
      KeyCode::Enter.into(), RestrictedInputMode::UnavailableThread \
      ), InputResult::Command(SlashCommand::MultiAgents), );";
      Check "assert_eq!(composer.current_text(), \"\");";
      Act "composer.set_text_content(\"/comp\".into(), Vec::new(), \
      Vec::new());";
      Check "assert_eq!( composer.handle_restricted_key( \
      KeyCode::Enter.into(), RestrictedInputMode::UnavailableThread \
      ), InputResult::None, );";
      Check "assert_eq!(composer.current_text(), \"/comp\");";
      Act "composer.set_text_content(\"/status \".into(), Vec::new(), \
      Vec::new());";
      Act "composer.handle_restricted_key(KeyCode::Left.into(), \
      RestrictedInputMode::UnavailableThread);";
      Act "composer.handle_restricted_key(KeyCode::Down.into(), \
      RestrictedInputMode::UnavailableThread);";
      Check "assert_eq!( composer.handle_restricted_key( \
      KeyCode::Enter.into(), RestrictedInputMode::UnavailableThread \
      ), InputResult::None, );";
      Check "assert_eq!(composer.current_text(), \"/status \");";
      Act "composer.set_text_content(\"/\".into(), Vec::new(), \
      Vec::new());";
      Act "composer.blocks_direct_input = true;";
      Check "let ActivePopup::Command(popup) = &composer.popups.active else \
      { panic!(\"expected command popup\"); };";
      Act "for _ in 0..popup.filtered_items().len() { if \
      matches!(&composer.popups.active, ActivePopup::Command(popup) \
      if popup.selected_item() == \
      Some(CommandItem::Builtin(SlashCommand::MultiAgents))) { \
      break; } composer .handle_restricted_key(Key ...";
      Setup "let key = KeyEvent::new(KeyCode::Down, KeyModifiers::CONTROL | \
      KeyModifiers::ALT);";
      Act "composer.keymap.composer.submit = \
      vec![key_hint::KeyBinding::from_event(key)];";
      Check "assert_eq!( composer.handle_restricted_key(key, \
      RestrictedInputMode::UnavailableThread), \
      InputResult::Command(SlashCommand::MultiAgents), );" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:301 *)
let unavailable_thread_vim_escape_and_search_keep_popup_closed () =
  scenario
    [ Check "for text in [\"/sub\", \"/raw \"] { let (mut composer, _) = \
      new_test_composer(); composer.enable_vim_in_insert_mode(); for \
      ch in text.chars() { composer.handle_restricted_key( \
      KeyCode::Char(ch).into(), \
      RestrictedInputMode::UnavailableThread, ..." ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:330 *)
let disconnected_vim_submit_after_escape_dispatches_the_complete_command () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Act "composer.enable_vim_in_insert_mode();";
      Setup "let mode = RestrictedInputMode::Disconnected;";
      Act "for ch in \"/feedback\".chars() { \
      composer.handle_restricted_key(KeyCode::Char(ch).into(), \
      mode); }";
      Act "composer.handle_restricted_key(KeyCode::Esc.into(), mode);";
      Act "composer.sync_popups();";
      Check "assert!(composer.draft.textarea.is_vim_normal_mode());";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Enter.into(), mode), \
      InputResult::Command(SlashCommand::Feedback) );" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:347 *)
let disconnected_menu_keeps_its_selection_across_redraws_and_restores_the_catalog () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Setup "let mode = RestrictedInputMode::Disconnected;";
      Act "composer.handle_restricted_key(KeyCode::Char('/').into(), \
      mode);";
      Act "for key in [KeyCode::Down, KeyCode::Down, KeyCode::Up] { \
      composer.handle_restricted_key(key.into(), mode); \
      composer.set_restricted_input_mode(Some(mode)); \
      composer.sync_popups(); }";
      Setup "let mut terminal = \
      ratatui::Terminal::new(ratatui::backend::TestBackend::new(80, \
      10)).unwrap();";
      Act "terminal .draw(|frame| composer.render(frame.area(), \
      frame.buffer_mut())) .unwrap();";
      Snapshot "insta::assert_snapshot!(\"disconnected_command_menu\", \
      terminal.backend());";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Tab.into(), mode), \
      InputResult::None );";
      Check "assert_eq!(composer.current_text(), \"/rc \");";
      Act "composer.set_text_content(\"/model\".into(), Vec::new(), \
      Vec::new());";
      Act "terminal .draw(|frame| composer.render(frame.area(), \
      frame.buffer_mut())) .unwrap();";
      Snapshot "insta::assert_snapshot!(\"disconnected_server_command\", \
      terminal.backend());";
      Check "for key in [KeyCode::Enter, KeyCode::Tab] { assert_eq!( \
      composer.handle_restricted_key(key.into(), mode), \
      InputResult::None ); assert_eq!(composer.current_text(), \
      \"/model\"); }";
      Act "composer.set_text_content(\"/\".into(), Vec::new(), \
      Vec::new());";
      Act "composer.set_restricted_input_mode( None);";
      Act "composer.sync_popups();";
      Check "let ActivePopup::Command(popup) = &composer.popups.active else \
      { panic!(\"expected command popup after reconnect\"); };";
      Check "assert!( popup .filtered_items() \
      .contains(&CommandItem::Builtin(SlashCommand::Model)) );" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:394 *)
let disconnected_popup_never_retargets_export_to_exit () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Act "composer.set_text_content(\"/ex\".into(), Vec::new(), \
      Vec::new());";
      Act "composer.handle_key_event(KeyCode::Down.into());";
      Check "let ActivePopup::Command(popup) = &composer.popups.active else \
      { panic!(\"expected command popup\"); };";
      Check "assert_eq!( popup.selected_item(), \
      Some(CommandItem::Builtin(SlashCommand::Export)) );";
      Setup "let mode = RestrictedInputMode::Disconnected;";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Enter.into(), mode), \
      InputResult::None );";
      Act "composer.sync_popups();";
      Act "composer.handle_restricted_key(KeyCode::Tab.into(), mode);";
      Check "assert_eq!(composer.current_text(), \"/ex\");";
      Act "composer.handle_restricted_key(KeyCode::Down.into(), mode);";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Enter.into(), mode), \
      InputResult::Command(SlashCommand::Exit) );" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:423 *)
let disconnected_popup_does_not_submit_the_draft_when_the_cursor_splits_the_name () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Act "composer.set_text_content(\"/exit\".into(), Vec::new(), \
      Vec::new());";
      Act "for key in [KeyCode::End, KeyCode::Left, KeyCode::Left, \
      KeyCode::Down] { composer.handle_key_event(key.into()); }";
      Check "let ActivePopup::Command(popup) = &composer.popups.active else \
      { panic!(\"expected command popup\"); };";
      Check "assert_eq!( popup.selected_item(), \
      Some(CommandItem::Builtin(SlashCommand::Export)) );";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Enter.into(), \
      RestrictedInputMode::Disconnected), InputResult::None );";
      Check "assert_eq!(composer.current_text(), \"/exit\");";
      Act "composer.handle_restricted_key(KeyCode::End.into(), \
      RestrictedInputMode::Disconnected);";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Enter.into(), \
      RestrictedInputMode::Disconnected), \
      InputResult::Command(SlashCommand::Exit) );" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:450 *)
let disconnected_popup_requires_navigation_when_the_selection_disappears () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Act "composer.set_text_content(\"/\".into(), Vec::new(), \
      Vec::new());";
      Setup "let mode = RestrictedInputMode::Disconnected;";
      Act "composer.handle_restricted_key(KeyCode::Null.into(), mode);";
      Act "composer.sync_popups();";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Enter.into(), mode), \
      InputResult::None );";
      Check "assert_eq!( \
      composer.handle_key_event(KeyCode::Enter.into()).0, \
      InputResult::None );";
      Act "composer.handle_restricted_key(KeyCode::Down.into(), mode);";
      Act "composer.set_restricted_input_mode( None);";
      Act "composer.sync_popups();";
      Check "assert_eq!( \
      composer.handle_key_event(KeyCode::Enter.into()).0, \
      InputResult::Command(SlashCommand::Config) );" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:474 *)
let disconnected_input_dispatches_local_config_command () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Act "composer.set_text_content(\"/config\".into(), Vec::new(), \
      Vec::new());";
      Check "assert_eq!( composer.handle_restricted_key( \
      KeyEvent::from(KeyCode::Enter), \
      RestrictedInputMode::Disconnected, ), \
      InputResult::Command(SlashCommand::Config), );";
      Check "assert_eq!(composer.current_text(), \"\");";
      Act "composer.set_text_content(\"/rc\".into(), Vec::new(), \
      Vec::new());";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Enter.into(), \
      RestrictedInputMode::Disconnected), \
      InputResult::Command(SlashCommand::Rc), );" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:494 *)
let unavailable_thread_dispatches_inline_commands_with_configured_submit_key () =
  scenario
    [ Check "for (text, command, args) in [ (\"/new recovery\", \
      SlashCommand::New, \"recovery\"), (\"/clear recovery\", \
      SlashCommand::Clear, \"recovery\"), (\"/resume saved\", \
      SlashCommand::Resume, \"saved\"), (\"/raw on\", \
      SlashCommand::Raw, \"on\"), ] { let (mut c ..." ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:521 *)
let restricted_input_preserves_blocked_drafts_and_attachments () =
  scenario
    [ Check "for mode in [ RestrictedInputMode::Disconnected, \
      RestrictedInputMode::UnavailableThread, ] { for text in [ \
      \"keep my draft\", \"!echo hello\", \"/review\", \"/rename \
      changed\", \"/compact\", \"/voice\", \"/unknown\", \"/q \
      extra\", \"/q\\nkeep my draft\", \" ...";
      Check "for text in [\"/status\", \"/new\", \"/clear\", \"/raw on\"] { \
      let (mut composer, _) = new_test_composer(); \
      composer.set_text_content(text.into(), Vec::new(), \
      Vec::new()); assert_eq!( composer \
      .handle_restricted_key(KeyCode::Enter.into(), Restri ...";
      Setup "let (mut composer, _) = new_test_composer();";
      Act "composer.set_text_content(\"/question\".into(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"/q\".len());";
      Act "composer.sync_popups();";
      Check "for key in [KeyCode::Tab, KeyCode::Enter] { assert_eq!( \
      composer.handle_restricted_key(key.into(), \
      RestrictedInputMode::Disconnected), InputResult::None ); \
      assert_eq!(composer.current_text(), \"/question\"); }" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:580 *)
let unavailable_thread_expands_pasted_commands_without_dispatching () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Setup "let text = format!(\"/clear {}\", \
      \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 1));";
      Act "composer.handle_paste(text.clone());";
      Check "assert_ne!(composer.current_text(), text);";
      Check "assert_eq!( composer.handle_restricted_key( \
      KeyCode::Enter.into(), RestrictedInputMode::UnavailableThread, \
      ), InputResult::None );";
      Check "assert_eq!(composer.current_text(), text);" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:596 *)
let disconnected_edit_invalidates_ordinary_redo () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Act "composer.set_disable_paste_burst( true);";
      Act "composer.handle_key_event(KeyCode::Char('a').into());";
      Setup "let undo = KeyEvent::new(KeyCode::F(7), KeyModifiers::NONE);";
      Act "composer.handle_restricted_key(undo, \
      RestrictedInputMode::Disconnected);";
      Check "assert_eq!(composer.current_text(), \"\");";
      Act "composer.handle_restricted_key(KeyCode::Char('b').into(), \
      RestrictedInputMode::Disconnected);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::F(7), \
      KeyModifiers::SHIFT));";
      Check "assert_eq!(composer.current_text(), \"b\");" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:609 *)
let disconnected_completion_checks_the_full_command_and_task_state () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Setup "let mode = RestrictedInputMode::Disconnected;";
      Act "composer.handle_paste(\"/warnings\".into());";
      Act "composer.handle_restricted_key(KeyCode::Left.into(), mode);";
      Act "composer.handle_restricted_key(KeyCode::End.into(), mode);";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Enter.into(), mode), \
      InputResult::Command(SlashCommand::Warnings) );";
      Act "composer.set_task_running( true);";
      Act "composer.handle_paste(\"/config\".into());";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Enter.into(), mode), \
      InputResult::Command(SlashCommand::Config) );";
      Check "assert_eq!(composer.current_text(), \"\");" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:630 *)
let disconnected_mid_token_keeps_arguments_and_dispatches_literal_aliases () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Setup "let mode = RestrictedInputMode::Disconnected;";
      Act "composer.set_text_content(\"/rc stop\".into(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor( 2);";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Tab.into(), mode), \
      InputResult::None );";
      Check "assert_eq!(composer.current_text(), \"/rc stop\");";
      Act "composer.set_text_content(\"/remote\".into(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor( 2);";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Tab.into(), mode), \
      InputResult::None );";
      Check "assert_eq!(composer.current_text(), \"/remote\");";
      Act "composer.handle_restricted_key(KeyCode::End.into(), mode);";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Enter.into(), mode), \
      InputResult::Command(SlashCommand::Rc) );" ]

(* src/bottom_pane/chat_composer/reconnect_tests.rs:655 *)
let disconnected_shutdown_prefix_requires_completion_before_submit () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Setup "let mode = RestrictedInputMode::Disconnected;";
      Act "for ch in \"/q\".chars() { \
      composer.handle_restricted_key(KeyCode::Char(ch).into(), \
      mode); }";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Enter.into(), mode), \
      InputResult::None );";
      Check "assert_eq!(composer.current_text(), \"/q\");";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Tab.into(), mode), \
      InputResult::None );";
      Check "assert_eq!(composer.current_text(), \"/quit \");";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Enter.into(), mode), \
      InputResult::Command(SlashCommand::Quit) );" ]

(* ---- src/bottom_pane/chat_composer/skill_completion_tests.rs ---- *)

(* src/bottom_pane/chat_composer/skill_completion_tests.rs:12 *)
let skill_completion_attaches_typed_punctuation_snapshot () =
  scenario
    [ Check "snapshot_composer_state( \
      \"skill_completion_attaches_typed_punctuation\", false, \
      |composer| { \
      composer.set_skill_mentions(Some(vec![test_skill_metadata(\"rustdoc\")])); composer.insert_str(\"请用 $ru\"); composer.handle_key_event(KeyEvent::new(K ..." ]

(* src/bottom_pane/chat_composer/skill_completion_tests.rs:43 *)
let unified_skill_completion_keeps_draft_spacing_after_punctuation () =
  scenario
    [ Check "for (suffix, ch, modifiers, expected) in [ (\"\", ',', \
      KeyModifiers::NONE, \"$rustdoc,\"), (\"\", '!', \
      KeyModifiers::SHIFT, \"$rustdoc!\"), ( \" then continue\", \
      '!', KeyModifiers::SHIFT, \"$rustdoc! then continue\", ), (\" \
      \", '!', KeyModifiers::SHIF ..." ]

(* src/bottom_pane/chat_composer/skill_completion_tests.rs:84 *)
let skill_completion_keeps_space_after_cursor_navigation () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_disable_paste_burst( true);";
      Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"rustdoc\")]));";
      Act "composer.insert_str(\"$ru\");";
      Act "for key in [ KeyCode::Tab, KeyCode::Left, KeyCode::Right, \
      KeyCode::Char(','), ] { \
      composer.handle_key_event(KeyEvent::new(key, \
      KeyModifiers::NONE)); }";
      Check "assert_eq!(composer.current_text(), \"$rustdoc ,\");" ]

(* src/bottom_pane/chat_composer/skill_completion_tests.rs:102 *)
let skill_completion_keeps_space_before_a_punctuation_paste_burst () =
  scenario
    [ Check "for (ch, expected) in [(',', \"$rustdoc ,x\\n\"), ('。', \
      \"$rustdoc 。x\\n\")] { let (mut composer, _rx) = \
      new_test_composer(); \
      composer.set_skill_mentions(Some(vec![test_skill_metadata(\"rustdoc\")])); composer.insert_str(\"$ru\"); for key in [ Key ..." ]

(* src/bottom_pane/chat_composer/skill_completion_tests.rs:124 *)
let default_unified_mention_popup_snapshot () =
  scenario
    [ Act "snapshot_composer_state( \"default_unified_mention_popup\", \
      false, |composer| { let features = \
      codex_features::Features::with_defaults(); \
      composer.set_mentions_v2_enabled(features.enabled(codex_features::Feature::MentionsV2)); composer.set ..." ]

(* src/bottom_pane/chat_composer/skill_completion_tests.rs:167 *)
let skill_popup_accepts_lowercase_skill_named_like_env_var () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"home\")]));";
      Act "composer.set_text_content(\"$home\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"$home\".len());";
      Act "composer.sync_popups();";
      Check "let ActivePopup::Skill(popup) = &composer.popups.active else { \
      panic!(\"expected skill popup for lowercase home skill\"); };";
      Check "assert_eq!( popup .selected_mention() .expect(\"expected home \
      skill selection\") .insert_text, \"$home\" );";
      Act "composer.complete_deferred_mention();";
      Check "assert_eq!(composer.draft.textarea.text(), \"$home \");";
      Act "composer.complete_deferred_mention();";
      Check "assert_eq!(composer.draft.textarea.text(), \"$home \");" ]

let all_scenarios =
  [ composer_with_history ();
    render_composer ();
    history_search_paste_appends_query_and_accepts_match ();
    history_search_large_paste_clamps_cursor ();
    history_search_empty_paste_preserves_selected_match ();
    history_search_paste_shows_separators_and_matches_original_query ();
    history_search_paste_preserves_original_draft_on_miss_and_cancel ();
    history_search_paste_uses_full_sanitized_text ();
    image_completion_submits_the_file_from_the_search_root ();
    image_completion_keeps_a_named_pipe_as_relative_text ();
    render_overlay ();
    buffer_text ();
    mention_scopes_overlay_history_without_moving_composer_or_footer ();
    mention_menu_reserves_height_above_composer_and_owns_cursor_over_interactive_footer ();
    fallback_completions_keep_the_draft_cursor_and_footer_anchored ();
    task_mention_titles_are_normalized_and_bounded_before_insertion ();
    composer_mouse_edits_flush_typing_and_reconcile_placeholders ();
    recovery_keeps_unselected_text_after_a_held_replace_key ();
    backspace_deletes_a_body_selection_before_an_absorbed_prefix ();
    selected_text_navigation_does_not_recall_history_or_select_images ();
    right_click_copy_uses_the_refreshed_editor_bounds ();
    selection_release_copies_and_keeps_the_editable_selection ();
    selection_release_reports_only_clipboard_result ();
    pasting_fifo_path_keeps_it_editable ();
    paste_burst_keeps_newlines_after_short_unicode_and_flushed_lines ();
    paste_burst_tabs_preserve_multiline_draft ();
    paste_burst_tabs_refresh_idle_timeout ();
    paste_burst_tab_does_not_accept_a_completion ();
    paste_burst_expired_before_tab_still_queues ();
    paste_burst_modified_queue_binding_still_dispatches ();
    pasting_filepath_attaches_image ();
    pasting_relative_image_paths_preserves_shell_escaping ();
    pasting_invalid_image_paths_keeps_the_exact_text ();
    oversized_pasted_image_reports_error_without_copying ();
    burst_paste_fast_small_buffers_and_flushes_on_stop ();
    dismissed_tokens_after_adjacent_elements_are_occurrence_scoped ();
    nested_at_query_does_not_count_as_complete_dismissed_token ();
    non_sigil_elements_delimit_dismissed_token_occurrences ();
    draft_handoff_preserves_newline_after_short_unicode_prefix ();
    handoff_edit_discards_stale_command_before_ordinary_enter ();
    offline_delete_reveals_the_edited_row_without_moving_the_caret ();
    reconnect_expands_pastes_preserving_images_and_cursor ();
    reconnect_edit_removes_deleted_attachment_and_paste_metadata ();
    reconnect_edit_cancels_history_preview_without_losing_original_draft ();
    unavailable_thread_dispatches_recovery_and_local_commands ();
    unavailable_thread_accepts_highlighted_recovery_completion ();
    unavailable_thread_vim_escape_and_search_keep_popup_closed ();
    disconnected_vim_submit_after_escape_dispatches_the_complete_command ();
    disconnected_menu_keeps_its_selection_across_redraws_and_restores_the_catalog ();
    disconnected_popup_never_retargets_export_to_exit ();
    disconnected_popup_does_not_submit_the_draft_when_the_cursor_splits_the_name ();
    disconnected_popup_requires_navigation_when_the_selection_disappears ();
    disconnected_input_dispatches_local_config_command ();
    unavailable_thread_dispatches_inline_commands_with_configured_submit_key ();
    restricted_input_preserves_blocked_drafts_and_attachments ();
    unavailable_thread_expands_pasted_commands_without_dispatching ();
    disconnected_edit_invalidates_ordinary_redo ();
    disconnected_completion_checks_the_full_command_and_task_state ();
    disconnected_mid_token_keeps_arguments_and_dispatches_literal_aliases ();
    disconnected_shutdown_prefix_requires_completion_before_submit ();
    skill_completion_attaches_typed_punctuation_snapshot ();
    unified_skill_completion_keeps_draft_spacing_after_punctuation ();
    skill_completion_keeps_space_after_cursor_navigation ();
    skill_completion_keeps_space_before_a_punctuation_paste_burst ();
    default_unified_mention_popup_snapshot ();
    skill_popup_accepts_lowercase_skill_named_like_env_var () ]

(* ---- executable semantic pins ---- *)
(* Paste classification gates (paste_tests.rs,
   history_search_paste_tests.rs): history-search paste
   goes to the query, the image gate is 2..=1000 chars,
   a lone char stays literal. *)
let composer_history_reconnect_pin =
  let module T = Codex_composer_completion_paste in
  T.classify_paste ~history_search:true ~vim_query:false
    ~image_paste_enabled:true 5000
  = T.Paste_history_query
  && T.classify_paste ~history_search:false ~vim_query:false
       ~image_paste_enabled:true 1
     = T.Paste_literal
  && T.classify_paste ~history_search:false ~vim_query:false
       ~image_paste_enabled:true 2
     = T.Paste_image_candidate
  && T.classify_paste ~history_search:false ~vim_query:false
       ~image_paste_enabled:false 2
     = T.Paste_literal
  && T.has_paste_window ~disabled:false ~in_burst_window:false
       ~recent_plain_chars:2
  && not
       (T.has_paste_window ~disabled:false
          ~in_burst_window:false ~recent_plain_chars:1)
