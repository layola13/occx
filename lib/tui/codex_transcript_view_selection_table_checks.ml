(* codex transcript view selection table checks: body transcription.
   Upstream: transcript_view right_click_copy 2, selection 17, source_cell 8, table_copy 16, text mod 1, text_tabs 5, turn_details 1
   at 52baeae (50 declarations), as ordered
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

(* ---- src/transcript_view/right_click_copy_tests.rs ---- *)

(* src/transcript_view/right_click_copy_tests.rs:12 *)
let right_click_retains_selection_until_confirmed_and_preserves_reading_position () =
  scenario
    [ Setup "let cells = vec![cell(\"selected text\\nsecond line\\nthird \
      line\\nlatest line\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells, /*width*/ 40, /*height*/ 3);";
      Act "view.scroll(&cells, /*rows*/ -1);";
      Act "render(&mut view, &cells, /*width*/ 40, /*height*/ 3);";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 0, \
      /*clicks*/ 3);";
      Act "view.end_drag();";
      Setup "let position = view.position;";
      Setup "let click = MouseEvent { kind: \
      MouseEventKind::Down(MouseButton::Right), column: 4, row: 0, \
      modifiers: KeyModifiers::NONE, };";
      Setup "let mut frames = Vec::new();";
      Check "for result in [ Err(\"clipboard unavailable\".to_owned()), \
      Ok(CopyStatus::Unconfirmed), Ok(CopyStatus::Confirmed), ] { \
      let Some(ViewAction::Copy(selected)) = \
      view.handle_mouse(click, &cells) else { panic!(\"right-click \
      must request a copy w...";
      Snapshot "insta::assert_snapshot!(frames.join(\"\\n\\n\"));";
      Check "assert!(view.handle_mouse(click, &cells).is_none());" ]

(* src/transcript_view/right_click_copy_tests.rs:80 *)
let right_click_requires_a_nonempty_selection_and_a_press_inside_the_transcript () =
  scenario
    [ Setup "let cells = vec![cell(\"selected text\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells, /*width*/ 40, /*height*/ 3);";
      Setup "let click = MouseEvent { kind: \
      MouseEventKind::Down(MouseButton::Right), column: 4, row: 0, \
      modifiers: KeyModifiers::NONE, };";
      Check "assert!(view.handle_mouse(click, &cells).is_none());";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 0, \
      /*clicks*/ 1);";
      Check "assert!(view.handle_mouse(click, &cells).is_none());";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 0, \
      /*clicks*/ 3);";
      Check "// Outside presses must stay ignored even while an active drag \
      owns mouse events. for event in [ MouseEvent { column: 40, \
      ..click }, MouseEvent { row: 3, ..click }, MouseEvent { kind: \
      MouseEventKind::Up(MouseButton::Right), ..click }, ] ..." ]

(* ---- src/transcript_view/selection_tests.rs ---- *)

(* src/transcript_view/selection_tests.rs:21 *)
let rtl_view () =
  scenario
    [ Setup "let mut view = TranscriptView { bidi_layout: true, \
      ..Default::default() };";
      Setup "let painted = render(&mut view, cells, /*width*/ 20, \
      /*height*/ 2);";
      Act "(view, painted)" ]

(* src/transcript_view/selection_tests.rs:31 *)
let rtl_transcript_keyboard_crosses_original_mouse_anchor () =
  scenario
    [ Setup "let cell = AgentMarkdownCell::new(\"A אבג B\".into(), \
      std::path::Path::new(\".\"));";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = vec![Arc::new(cell)];";
      Setup "let (mut view, painted) = rtl_view(&cells);";
      Setup "let column = |ch| painted.chars().position(|c| c == \
      ch).unwrap() as u16;";
      Setup "let margin = view.area.width - 2;";
      Act "view.begin_selection(&cells, margin, /*row*/ 0, /*clicks*/ 1);";
      Act "view.extend_selection(margin + 1, /*row*/ 0);";
      Check "assert_eq!(view.selected_text(&cells), None);";
      Act "view.begin_selection(&cells, column('ג'), /*row*/ 0, \
      /*clicks*/ 1);";
      Act "view.extend_selection(column('B'), /*row*/ 0);";
      Check "assert!(view.begin_select_mode(&cells));";
      Check "for _ in 0..2 { view.handle_key(KeyCode::Char('o').into(), \
      &cells); assert_eq!(view.selected_text(&cells).as_deref(), \
      Some(\"אבג B\")); }";
      Act "for _ in 0..3 { view.handle_key(KeyCode::Left.into(), &cells); \
      }";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
      Some(\"בג\"));" ]

(* src/transcript_view/selection_tests.rs:54 *)
let rtl_transcript_keyboard_selection_is_logical_and_mouse_selection_is_visual () =
  scenario
    [ Setup "let text = \"אבג Codex Two זחט\";";
      Setup "let cell = AgentMarkdownCell::new(format!(\"דהו \\n{text}\"), \
      std::path::Path::new(\".\"));";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = vec![Arc::new(cell)];";
      Setup "let (mut view, painted) = rtl_view(&cells);";
      Setup "let line = painted.lines().last().unwrap();";
      Setup "let column = |ch| line.chars().position(|c| c == ch).unwrap() \
      as u16;";
      Check "assert!(view.begin_select_mode(&cells));";
      Act "// Right advances in source order through the Hebrew word. \
      view.handle_key(KeyCode::Char('v').into(), &cells);";
      Act "for _ in 0..2 { view.handle_key(KeyCode::Right.into(), \
      &cells); }";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
      Some(\"אבג\"));";
      Setup "let (mut view, _) = rtl_view(&cells);";
      Act "view.begin_selection(&cells, column('ט'), /*row*/ 1, \
      /*clicks*/ 2);";
      Act "view.extend_selection(column('T'), /*row*/ 1);";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), Some(\"Codex \
      Two זחט\"));";
      Act "view.begin_selection(&cells, column('ט'), /*row*/ 1, \
      /*clicks*/ 1);";
      Act "view.extend_selection(column('T'), /*row*/ 1);";
      Check "assert!(view.begin_select_mode(&cells));";
      Check "assert_eq!(cursor.offset, \"דהו\\nאבג Codex \".len());";
      Check "assert_eq!( view.move_selection_endpoint(&cells, end, \
      KeyCode::Up, /*preferred_column*/ None), Some(end) );";
      Check "for (start, end, expected) in [ ((column('ט'), 1), \
      (view.area.width - 1, 1), text), ((column('א'), 1), (0, 1), \
      text), ((0, 0), (column('א'), 1), \"דהו\\nאבג Codex Two \
      זחט\"), ((column('א'), 1), (0, 0), \"דהו\\nאבג Codex Two \
      זחט\"), ] { view.be..." ]

(* src/transcript_view/selection_tests.rs:101 *)
let selection_highlights_hard_breaks_within_and_between_entries () =
  scenario
    [ Setup "let mut frames = Vec::new();";
      Check "for (lines, end_row) in [ (vec![vec![\"code\", \"next\"]], 1), \
      (vec![vec![\"code\"], vec![\"next\"]], 2), ] { let cells: \
      Vec<Arc<dyn HistoryCell>> = lines .into_iter() .map(|lines| { \
      Arc::new(PlainHistoryCell::new( \
      lines.into_iter().map(Line::fr...";
      Snapshot "insta::assert_snapshot!(frames.join(\"\\n\"));" ]

(* src/transcript_view/selection_tests.rs:139 *)
let copy_shortcuts_clear_selection_only_after_confirmed_delivery () =
  scenario
    [ Act "use crate::clipboard_copy::CopyStatus;";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(PlainHistoryCell::new(vec![ \
      \"selected\\tca\\rfé\\x1b\\u{85}\".into(), ]))];";
      Check "for key in [ KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE), KeyEvent::new(KeyCode::Char('c'), \
      KeyModifiers::CONTROL), KeyEvent::new(KeyCode::Char('c'), \
      KeyModifiers::SUPER), KeyEvent::new( KeyCode::Char('c'), \
      KeyModifiers::CONTROL | ..." ]

(* src/transcript_view/selection_tests.rs:226 *)
let command_c_ignores_release_and_copies_only_an_active_selection () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(PlainHistoryCell::new(vec![ \"selected \
      café\".into(), ]))];";
      Setup "let mut view = TranscriptView::default();";
      Setup "let command_c = KeyEvent::new(KeyCode::Char('c'), \
      KeyModifiers::SUPER);";
      Act "render(&mut view, &cells, /*width*/ 24, /*height*/ 3);";
      Check "assert!(view.handle_key(command_c, &cells).is_none());";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 0, \
      /*clicks*/ 3);";
      Check "assert!( view.handle_key( KeyEvent::new_with_kind( \
      KeyCode::Char('c'), KeyModifiers::SUPER, \
      KeyEventKind::Release, ), &cells, ) .is_none() );";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
      Some(\"selected café\"));";
      Setup "let Some(ViewAction::Copy(text)) = view.handle_key(command_c, \
      &cells) else { panic!(\"Cmd+C must copy the transcript \
      selection\"); };";
      Check "assert_eq!(text, \"selected café\");";
      Act "view.copy_selected_text_with(&cells, &text, \
      /*clear_selection*/ true, |_, _format| { \
      Ok(crate::clipboard_copy::CopyStatus::Confirmed) }) .unwrap();";
      Check "assert!(view.handle_key(command_c, &cells).is_none());";
      Check "assert!( view.handle_key( KeyEvent::new(KeyCode::Char('c'), \
      KeyModifiers::CONTROL), &cells ) .is_none() );" ]

(* src/transcript_view/selection_tests.rs:266 *)
let enter_on_an_empty_selection_does_not_copy_or_reach_the_composer () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(PlainHistoryCell::new(vec![\"select \
      this\".into()]))];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells, /*width*/ 32, /*height*/ 3);";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 0, \
      /*clicks*/ 1);";
      Check "assert!(matches!( \
      view.handle_key(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE), &cells), Some(ViewAction::Changed) ));";
      Check "assert_eq!(view.selected_text(&cells), None);" ]

(* src/transcript_view/selection_tests.rs:337 *)
let clicking_and_clearing_selection_preserves_the_separator_row () =
  scenario
    [ Setup "let mut frames = Vec::new();";
      Check "for prepend in [false, true] { let mut cells = vec![ \
      agent(&[\"first\"]), agent(&[\"alpha beta gamma\", \"second \
      line\", \"third line\"]), agent(&[\"tail\"]), ]; let mut view \
      = TranscriptView::default(); view.jump_to_entry(&cells, \
      /*index*/ 1); re...";
      Snapshot "insta::assert_snapshot!(frames.join(\"\\n\\n\"), @\" \
      prepend=false • alpha beta gamma second line prepend=true • \
      alpha beta gamma second line \");" ]

(* src/transcript_view/selection_tests.rs:429 *)
let live_selection_survives_commits_finalization_new_live_content_and_resize () =
  scenario
    [ Setup "let mut cells = vec![agent(&[\"first\"])];";
      Setup "let mut view = TranscriptView::default();";
      Setup "let tail = StreamingAgentTailCell::new(vec![\"tail \
      selected\".into()], /*is_first_line*/ false);";
      Act "live(&mut view, &tail, /*revision*/ 1);";
      Act "render(&mut view, &cells, /*width*/ 32, /*height*/ 4);";
      Act "view.begin_selection(&cells, /*column*/ 4, /*row*/ 1, \
      /*clicks*/ 3);";
      Act "release(&mut view, &cells, /*column*/ 4, /*row*/ 1);";
      Check "assert_eq!(view.selected_text(&cells), Some(\"tail \
      selected\".to_owned()));";
      Act "cells.push(Arc::new(AgentMessageCell::new( vec![\"tail \
      selected\".into()], /*is_first_line*/ false, )));";
      Setup "let finalized: Arc<dyn HistoryCell> = \
      Arc::new(AgentMarkdownCell::new( \"first\\ntail \
      selected\".to_owned(), std::path::Path::new(\".\"), ));";
      Act "view.replace_range(&cells, 0..2, &finalized);";
      Act "cells.splice(0..2, [finalized]);";
      Setup "let unrelated = StreamingAgentTailCell::new( vec![\"unrelated \
      next tail\".into()], /*is_first_line*/ true, );";
      Act "live(&mut view, &unrelated, /*revision*/ 2);";
      Snapshot "insta::assert_snapshot!(render(&mut view, &cells, /*width*/ \
      32, /*height*/ 4), @\" • first tail selected \");";
      Act "render(&mut view, &cells, /*width*/ 10, /*height*/ 6);";
      Check "assert_eq!(view.selected_text(&cells), Some(\"tail \
      selected\".to_owned()));";
      Check "assert_eq!(view.selected_text(&cells), Some(\"tail \
      selected\".to_owned()));";
      Snapshot "assert_eq!( view.selection .as_ref() .expect(\"selection\") \
      .snapshot .cells .len(), 2 );";
      Check "assert!(!view.is_following());";
      Check "assert!(view.selection.is_none());";
      Check "assert!(view.is_following());" ]

(* src/transcript_view/selection_tests.rs:484 *)
let tool_selection_copies_its_displayed_revision_after_the_tool_commits () =
  scenario
    [ Setup "let tool = ExecCell::new( ExecCall { call_id: \
      \"tool\".to_owned(), command: vec![\"printf\".to_owned(), \
      \"selected tool output\".to_owned()], parsed: Vec::new(), \
      output: Some(CommandOutput::new( /*exit_code*/ 0, \"selected \
      tool output\".to_owned...";
      Setup "let mut cells = Vec::new();";
      Setup "let mut view = TranscriptView::default();";
      Act "live(&mut view, &tool, /*revision*/ 1);";
      Setup "let visible = render(&mut view, &cells, /*width*/ 32, \
      /*height*/ 8);";
      Setup "let row = visible .lines() .enumerate() .filter_map(|(row, \
      line)| line.contains(\"selected tool output\").then_some(row)) \
      .last() .expect(\"tool output\") as u16;";
      Act "view.begin_selection(&cells, /*column*/ 4, row, /*clicks*/ 3);";
      Act "release(&mut view, &cells, /*column*/ 4, row);";
      Setup "let selected = view.selected_text(&cells).expect(\"selected \
      tool output\");";
      Act "cells.push(Arc::new(tool) as Arc<dyn HistoryCell>);";
      Act "live( &mut view, agent(&[\"another answer\"]).as_ref(), \
      /*revision*/ 2, );";
      Act "render(&mut view, &cells, /*width*/ 32, /*height*/ 8);";
      Setup "let Some(ViewAction::Copy(copied)) = view.handle_key( \
      KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL), \
      &cells, ) else { panic!(\"copy action\"); };";
      Check "assert_eq!(copied, selected);" ]

(* src/transcript_view/selection_tests.rs:531 *)
let word_and_line_drags_keep_the_initial_unit_when_direction_changes () =
  scenario
    [ Setup "let cells = vec![agent(&[\"alpha beta gamma\", \"second \
      line\", \"third\"])];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells, /*width*/ 32, /*height*/ 5);";
      Act "view.begin_selection(&cells, /*column*/ 9, /*row*/ 0, \
      /*clicks*/ 2);";
      Act "view.extend_selection(/*column*/ 16, /*row*/ 0);";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), Some(\"beta \
      gamma\"));";
      Act "view.extend_selection(/*column*/ 3, /*row*/ 0);";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), Some(\"alpha \
      beta\"));";
      Act "view.extend_selection(/*column*/ 16, /*row*/ 0);";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), Some(\"beta \
      gamma\"));";
      Act "view.begin_selection(&cells, /*column*/ 4, /*row*/ 1, \
      /*clicks*/ 3);";
      Act "view.extend_selection(/*column*/ 3, /*row*/ 0);";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
      Some(\"alpha beta gamma\\nsecond line\\n\") );";
      Act "view.extend_selection(/*column*/ 4, /*row*/ 2);";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
      Some(\"second line\\nthird\") );" ]

(* src/transcript_view/selection_tests.rs:557 *)
let keyboard_selection_moves_by_grapheme_and_keeps_its_column_across_short_lines () =
  scenario
    [ Setup "let cells = vec![ agent(&[\"A👨‍👩‍👧‍👦界e\\u{301}Z\", \"x\", \
      \"1234567890\"]), agent(&[\"tail\"]), ];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells, /*width*/ 32, /*height*/ 5);";
      Act "view.begin_selection(&cells, /*column*/ 2, /*row*/ 0, \
      /*clicks*/ 1);";
      Act "for _ in 0..4 { view.selection_key(&cells, KeyCode::Right); }";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
      Some(\"A👨‍👩‍👧‍👦界e\\u{301}\"));";
      Setup "let original = \
      view.selection.as_ref().expect(\"selection\").end;";
      Act "for key in [KeyCode::Down, KeyCode::Down, KeyCode::Up, \
      KeyCode::Up] { view.selection_key(&cells, key); }";
      Check "assert_eq!(view.selection.as_ref().expect(\"selection\").end, \
      original);";
      Act "for _ in 0..10 { view.selection_key(&cells, KeyCode::Down); }";
      Setup "let end = view.selection.as_ref().expect(\"selection\").end;";
      Check "assert!(end.index < cells.len());";
      Setup "let layout = view .layout(&cells, end.index) .expect(\"valid \
      endpoint layout\");";
      Check "assert!(layout.text().is_char_boundary(end.offset));";
      Act "for _ in 0..10 { view.selection_key(&cells, KeyCode::Up); }";
      Check "assert_eq!(view.selection.as_ref().expect(\"selection\").end, \
      original);" ]

(* src/transcript_view/selection_tests.rs:590 *)
let plain_and_shift_arrows_move_selection_on_press_and_repeat () =
  scenario
    [ Setup "let cells = vec![agent(&[\"abc\", \"def\", \"ghi\"])];";
      Check "for kind in [KeyEventKind::Press, KeyEventKind::Repeat] { for \
      modifiers in [KeyModifiers::NONE, KeyModifiers::SHIFT] { for \
      (code, expected) in [ (KeyCode::Left, \"d\"), (KeyCode::Right, \
      \"e\"), (KeyCode::Up, \"bc\\nd\"), (KeyCode::Down, \
      \"ef\\ng\"..." ]

(* src/transcript_view/selection_tests.rs:614 *)
let modified_arrows_end_selection_and_return_input_to_the_owner () =
  scenario
    [ Setup "let cells = vec![agent(&[\"alpha beta gamma\"])];";
      Check "for kind in [KeyEventKind::Press, KeyEventKind::Repeat] { for \
      modifier in [ KeyModifiers::CONTROL, KeyModifiers::ALT, \
      KeyModifiers::CONTROL | KeyModifiers::ALT, \
      KeyModifiers::SUPER, KeyModifiers::HYPER, KeyModifiers::META, \
      ] { for modifi..." ]

(* src/transcript_view/selection_tests.rs:648 *)
let released_arrows_preserve_selection_and_reading_position () =
  scenario
    [ Setup "let cells = vec![agent(&[\"alpha beta gamma\"])];";
      Check "for modifiers in [ KeyModifiers::NONE, KeyModifiers::SHIFT, \
      KeyModifiers::CONTROL, KeyModifiers::ALT | \
      KeyModifiers::SHIFT, ] { for code in [KeyCode::Left, \
      KeyCode::Right, KeyCode::Up, KeyCode::Down] { let mut view = \
      TranscriptView::defa..." ]

(* src/transcript_view/selection_tests.rs:679 *)
let loading_older_history_extends_the_snapshot_without_adopting_new_commits () =
  scenario
    [ Setup "let header = agent(&[\"header\"]);";
      Setup "let selected = agent(&[\"selected\"]);";
      Setup "let mut cells = vec![Arc::clone(&header), \
      Arc::clone(&selected)];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells, /*width*/ 32, /*height*/ 5);";
      Act "view.begin_selection(&cells, /*column*/ 4, /*row*/ 2, \
      /*clicks*/ 2);";
      Act "release(&mut view, &cells, /*column*/ 4, /*row*/ 2);";
      Act "cells.push(agent(&[\"new commit\"]));";
      Setup "let older = agent(&[\"older\"]);";
      Act "cells.insert(/*index*/ 1, Arc::clone(&older));";
      Act "view.prepend_snapshot_history(&cells, 1..2);";
      Act "view.prepend_snapshot_history(&cells, 1..2);";
      Snapshot "assert_eq!( view.snapshot_cells() .expect(\"snapshot\") \
      .iter() .map(EntryKey::cell) .collect::<Vec<_>>(), vec![ \
      EntryKey::cell(&header), EntryKey::cell(&older), \
      EntryKey::cell(&selected) ], );";
      Act "render(&mut view, &cells, /*width*/ 32, /*height*/ 6);";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
      Some(\"selected\"));" ]

(* src/transcript_view/selection_tests.rs:709 *)
let pending_copy_only_finishes_the_original_selection () =
  scenario
    [ Act "use crate::clipboard_copy::CopyStatus;";
      Check "for change in [ \"none\", \"replace\", \"move\", \"navigate\", \
      \"hide\", \"presentation\", ] { let cells = vec![ \
      Arc::new(PlainHistoryCell::new(vec![\"selected \
      text\".into()])) as Arc<dyn HistoryCell>, ]; let mut view = \
      TranscriptView::default(); rend..." ]

(* ---- src/transcript_view/source_cell_tests.rs ---- *)

(* src/transcript_view/source_cell_tests.rs:20 *)
let reasoning_copy_joins_soft_wraps_and_retains_the_existing_rendering () =
  scenario
    [ Setup "let content = \"Investigate the failing condition and preserve \
      the current user experience across terminal resize.\";";
      Setup "let cell = ReasoningSummaryCell::new( \"Thinking\".to_owned(), \
      content.to_owned(), Path::new(\"/project\"), \
      /*transcript_only*/ true, );";
      Setup "let width = 36;";
      Setup "let lines = cell.transcript_hyperlink_lines(width);";
      Setup "let layout = TextLayout::new(lines.clone(), width);";
      Check "assert_eq!(layout.text(), content);";
      Check "assert_eq!(layout.rewrap(/*width*/ 19).text(), content);";
      Check "assert_eq!(cell.display_hyperlink_lines(width), Vec::new());";
      Check "assert_layout_paints_like_lines(lines, width);" ]

(* src/transcript_view/source_cell_tests.rs:39 *)
let plan_copy_retains_checkboxes_but_omits_wrapping_gutters () =
  scenario
    [ Setup "let note = \"Preserve the existing behavior while simplifying \
      the transcript renderer.\";";
      Setup "let step = \"Replace the terminal scrollback path with an \
      owned transcript viewport.\";";
      Setup "let cell = crate::history_cell::new_plan_update(UpdatePlanArgs \
      { explanation: Some(note.to_owned()), plan: vec![PlanItemArg { \
      step: step.to_owned(), status: StepStatus::Completed, }], });";
      Setup "let width = 38;";
      Setup "let lines = cell.display_hyperlink_lines(width);";
      Setup "let layout = TextLayout::new(lines.clone(), width);";
      Setup "let expected_text = format!(\"• Updated Plan\\n{note}\\n✔ \
      {step}\");";
      Check "assert_eq!(layout.text(), expected_text);";
      Check "assert_eq!(layout.rewrap(/*width*/ 20).text(), expected_text);";
      Check "assert_layout_paints_like_lines(lines, width);" ]

(* src/transcript_view/source_cell_tests.rs:60 *)
let question_copy_retains_answer_labels_masks_secrets_and_keeps_unanswered_suffixes () =
  scenario
    [ Setup "let question = \"Which behavior should remain available when \
      this long conversation is resumed?\";";
      Setup "let answer = \"Preserve all of the existing selection and \
      navigation controls across resize.\";";
      Setup "let secret_question = ToolRequestUserInputQuestion { id: \
      \"secret\".to_owned(), header: \"Token\".to_owned(), question: \
      \"Which token?\".to_owned(), is_other: false, is_secret: true, \
      options: None, };";
      Setup "let cell = RequestUserInputResultCell { questions: vec![ \
      ToolRequestUserInputQuestion { id: \"behavior\".to_owned(), \
      header: \"Behavior\".to_owned(), question: \
      question.to_owned(), is_other: false, is_secret: false, \
      options: None, }, secret_...";
      Setup "let width = 48;";
      Setup "let lines = cell.display_hyperlink_lines(width);";
      Setup "let layout = TextLayout::new(lines.clone(), width);";
      Setup "let expected = format!( \"• Questions 2/3 answered \
      (interrupted)\\n• {question}\\nanswer: {answer}\\n• Which \
      token?\\nanswer: ••••••\\n• Where next? (unanswered)\\n↳ \
      interrupted with 1 unanswered\" );";
      Check "assert_eq!(layout.text(), expected);";
      Check "assert_eq!(layout.rewrap(/*width*/ 24).text(), expected);";
      Check "assert_layout_paints_like_lines(lines, width);" ]

(* src/transcript_view/source_cell_tests.rs:118 *)
let recap_copy_preserves_hard_lines_and_reflows_only_soft_wraps () =
  scenario
    [ Setup "let recap = \"The café review is paused at \
      https://example.com/review/42. 日本語\\n An indented hard \
      line.\";";
      Setup "let next_action = \"Review \
      https://example.com/integration/report before continuing.\";";
      Setup "let cell = ThreadRecapHistoryCell::new(recap.to_owned()) \
      .with_next_action(Some(next_action.to_owned()));";
      Setup "let expected_text = format!(\"{recap}\\nNext: \
      {next_action}\");";
      Setup "let retained = TextLayout::new( \
      cell.display_hyperlink_lines(/*width*/ 80), /*width*/ 80, );";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = vec![Arc::new(cell)];";
      Setup "let mut view = \
      crate::transcript_view::TranscriptView::default();";
      Check "for width in [80, 32, 12, 80] { // Ordinary resize renders the \
      cell again; a selected revision rewraps its saved source. \
      assert_eq!( retained.rewrap(width).text(), expected_text, \
      \"retained copy at {width} columns\" ); \
      view.end_selection(&..." ]

(* src/transcript_view/source_cell_tests.rs:187 *)
let recap_tabs_preserve_url_wrapping_and_source_across_resize () =
  scenario
    [ Setup "let recap = \"\\thttps://example.com\";";
      Setup "let cell = ThreadRecapHistoryCell::new(recap.to_owned());";
      Setup "let wide = TextLayout::new( \
      cell.display_hyperlink_lines(/*width*/ 80), /*width*/ 80, );";
      Setup "let narrow = wide.rewrap(/*width*/ 32);";
      Check "assert_eq!(narrow.text(), recap);";
      Check "assert_eq!( narrow .rows .iter() .map(|row| \
      row.line.line.to_string()) .collect::<Vec<_>>(), [\" ↳ Recap: \
      \", \" https://example.com\"], );";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 32, \
      narrow.row_count() as u16, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "narrow.render(area, &mut buffer, /*start_row*/ 0);";
      Setup "let restored = narrow.rewrap(/*width*/ 80).rewrap(/*width*/ \
      32);";
      Setup "let mut restored_buffer = Buffer::empty(area);";
      Act "restored.render(area, &mut restored_buffer, /*start_row*/ 0);";
      Check "assert_eq!(restored_buffer, buffer);";
      Setup "let link_start = recap.find(\"https://\").expect(\"URL in \
      recap\");";
      Check "assert_eq!( narrow.position_at( \
      narrow.row_for_offset(link_start), \
      narrow.column_for_offset(link_start) ), link_start, );" ]

(* src/transcript_view/source_cell_tests.rs:227 *)
let selected_recap_remains_visible_when_resize_cannot_fit_its_gutter () =
  scenario
    [ Setup "let mut frames = Vec::new();";
      Check "for recap in [ \"The café review is paused at \
      https://example.com/review/42.\", \"\\thttps://example.com\", \
      ] { let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(ThreadRecapHistoryCell::new(recap.to_owned()))]; \
      let mut view = crate::transc...";
      Snapshot "insta::assert_snapshot!(\"owned_recap_selected_narrow\", \
      frames.join(\"\\n---\\n\"));" ]

(* src/transcript_view/source_cell_tests.rs:293 *)
let resize_restores_the_exact_styles_of_whitespace_omitted_by_wrapping () =
  scenario
    [ Setup "let line = HyperlinkLine::new(Line::from(vec![ \
      \"alpha\".bold(), \" \".on_red(), \"beta\".italic(), \" \
      \".dim(), \"gamma\".underlined(), ]));";
      Setup "let wrapped = \
      crate::terminal_hyperlinks::adaptive_wrap_hyperlink_lines( \
      std::slice::from_ref(&line), RtOptions::new(/*width*/ 6), );";
      Setup "let layout = TextLayout::new(wrapped, /*width*/ \
      6).rewrap(/*width*/ 24);";
      Check "assert_eq!(layout.text(), \"alpha beta gamma\");";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 24, \
      /*height*/ 2, );";
      Setup "let mut expected = Buffer::empty(area);";
      Act "HyperlinkParagraph::new(&[line], \
      Style::default()).render(area, &mut expected);";
      Setup "let mut actual = Buffer::empty(area);";
      Act "layout.render(area, &mut actual, /*start_row*/ 0);";
      Check "assert_eq!(actual, expected);" ]

(* src/transcript_view/source_cell_tests.rs:317 *)
let assert_layout_paints_like_lines () =
  scenario
    [ Setup "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 30);";
      Setup "let mut expected = Buffer::empty(area);";
      Act "HyperlinkParagraph::new(&lines, Style::default()).render(area, \
      &mut expected);";
      Setup "let mut actual = Buffer::empty(area);";
      Act "TextLayout::new(lines, width).render(area, &mut actual, \
      /*start_row*/ 0);";
      Check "assert_eq!(actual, expected);" ]

(* ---- src/transcript_view/table_copy_tests.rs ---- *)

(* src/transcript_view/table_copy_tests.rs:8 *)
let table_const =
  "const TABLE: &str = \"| Task | Status | Next step \
      |\\n|---|---|---|\\n| Task 1 | Complete | Review results |\\n| \
      Task 2 | In progress | Finish implementation |\\n| Task 3 | \
      Planned | Confirm requirements |\""

(* src/transcript_view/table_copy_tests.rs:10 *)
let symbol_position () =
  scenario
    [ Setup "let index = buffer .content() .iter() .position(|cell| \
      strip_osc8(cell.symbol()) == symbol) .unwrap();";
      Act "buffer.pos_of(index)" ]

(* src/transcript_view/table_copy_tests.rs:19 *)
let table_cells () =
  scenario
    [ Act "fn table_cells(markdown: impl Into<String>) -> [Arc<dyn \
      HistoryCell>; 1]" ]

(* src/transcript_view/table_copy_tests.rs:27 *)
let rtl_table_wraps_cells_and_copies_in_markdown_order () =
  scenario
    [ Act "use crate::transcript_view::tests::text;";
      Setup "let source = \"| الميزة | الوصف |\\n|---|---|\\n| البحث | يدعم \
      Google Gemini اللغة العربية |\";";
      Setup "let cells = table_cells(format!( \"{source}\\n| رابط | \
      [هنا](https://x.io) |\\n\\n| Name | Language |\\n|---|---|\\n| \
      Codex | العربية |\" ));";
      Setup "let mut native_view = TranscriptView::default();";
      Setup "let native = render( &mut native_view, &cells, /*width*/ 36, \
      /*height*/ 14, );";
      Setup "let logical = text(&native);";
      Check "assert!(logical.find(\"الميزة\").unwrap() < \
      logical.find(\"الوصف\").unwrap());";
      Setup "let mut view = TranscriptView { bidi_layout: true, \
      ..Default::default() };";
      Setup "let buffer = render(&mut view, &cells, /*width*/ 36, \
      /*height*/ 14);";
      Setup "let painted = strip_osc8(&text(&buffer));";
      Setup "let (x, y) = symbol_position(&buffer, \"ز\");";
      Setup "let (to, last) = symbol_position(&buffer, \"غ\");";
      Act "view.begin_selection(&cells, x, y, /*clicks*/ 3);";
      Act "view.extend_selection(to, last);";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
      Some(source));";
      Setup "let (start, row) = symbol_position(&buffer, \"G\");";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), Some(\"يدعم \
      Google Gemini\") );";
      Check "assert_eq!(view.link_at(column, row).as_deref(), \
      Some(\"https://x.io\"));";
      Snapshot "insta::assert_snapshot!(painted.trim_end());" ]

(* src/transcript_view/table_copy_tests.rs:73 *)
let diagonal_cell_drag_in_stacked_records_copies_both_complete_rows () =
  scenario
    [ Setup "let first_two = \"| Left | Right |\\n|---|---|\\n| alpha | \
      Beta |\\n| Gamma | delta |\";";
      Setup "let source = format!(\"{first_two}\\n| omega | last |\");";
      Setup "let expected = \"| | |\\n|---|---|\\n| alpha | Beta |\\n| \
      Gamma | delta |\";";
      Setup "let cells = table_cells(&source);";
      Setup "let mut view = TranscriptView::default();";
      Setup "let buffer = render(&mut view, &cells, /*width*/ 10, \
      /*height*/ 24);";
      Setup "let (right, left) = (symbol_position(&buffer, \"B\"), \
      symbol_position(&buffer, \"G\"));";
      Check "for ((x, y), (to_x, to_y)) in [(right, left), (left, right)] { \
      view.begin_selection(&cells, x, y, /*clicks*/ 3); \
      view.extend_selection(to_x, to_y); \
      assert_eq!(view.selected_text(&cells).as_deref(), \
      Some(expected)); }";
      Setup "let first = symbol_position(&buffer, \"R\");";
      Setup "let last_label = buffer .content() .iter() .rposition(|cell| \
      cell.symbol() == \"R\");";
      Setup "let third = buffer.pos_of(last_label.unwrap());";
      Check "assert_ne!(first, third);";
      Act "view.begin_selection(&cells, left.0, left.1, /*clicks*/ 3);";
      Check "for ((x, y), expected) in [ (first, first_two), ( third, \"| \
      Left | Right |\\n|---|---|\\n| Gamma | delta |\\n| omega | \
      last |\", ), ] { view.extend_selection(x, y); \
      assert_eq!(view.selected_text(&cells).as_deref(), \
      Some(expected)); }";
      Setup "let (x, y) = symbol_position(&buffer, \"a\");";
      Act "view.begin_selection(&cells, x, y, /*clicks*/ 1);";
      Act "view.extend_selection(third.0, third.1);";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
      Some(source.as_str()));" ]

(* src/transcript_view/table_copy_tests.rs:112 *)
let table_drag_falls_back_to_text_and_keeps_the_release_endpoint () =
  scenario
    [ Setup "let cells = table_cells(\"| A | B |\\n|---|---|\\n| alpha | \
      Beta |\\n| Gamma | delta |\\n\\nParagraph.\");";
      Setup "let mut view = TranscriptView::default();";
      Setup "let buffer = render(&mut view, &cells, /*width*/ 40, \
      /*height*/ 14);";
      Setup "let (x, y) = symbol_position(&buffer, \"d\");";
      Setup "let (period, last) = symbol_position(&buffer, \".\");";
      Act "view.begin_selection(&cells, x, y, /*clicks*/ 1);";
      Act "view.extend_selection(period + 1, last);";
      Setup "let text = view.selected_text(&cells).unwrap();";
      Check "assert!( text.starts_with(\"delta\") && \
      text.ends_with(\"Paragraph.\"), \"{text:?}\" );";
      Setup "let (left, top) = symbol_position(&buffer, \"a\");";
      Act "view.begin_selection(&cells, x, y, /*clicks*/ 1);";
      Act "view.extend_selection(left, top);";
      Act "view.end_drag();";
      Check "assert!(view.selection_key(&cells, \
      crossterm::event::KeyCode::Right));";
      Setup "let text = view.selected_text(&cells).unwrap();";
      Check "assert!(text.starts_with(\"lpha\"));";
      Check "assert!(text.ends_with(\"delta\"));" ]

(* src/transcript_view/table_copy_tests.rs:138 *)
let rectangular_clipboard_text_escapes_literal_pipes () =
  scenario
    [ Setup "let cells = table_cells(\"| A | B |\\n|---|---|\\n| a\\\\|b | \
      Value |\");";
      Setup "let mut view = TranscriptView::default();";
      Setup "let buffer = render(&mut view, &cells, /*width*/ 40, \
      /*height*/ 10);";
      Setup "let (x, y) = symbol_position(&buffer, \"a\");";
      Setup "let (right, row) = symbol_position(&buffer, \"V\");";
      Act "view.begin_selection(&cells, x, y, /*clicks*/ 1);";
      Act "view.extend_selection(right, row);";
      Setup "let text = view.selected_text(&cells).unwrap();";
      Setup "let expected = \"| | |\\n|---|---|\\n| a\\\\|b | Value |\";";
      Check "assert_eq!(text, expected);";
      Check "view.copy_selected_text_with( &cells, &text, \
      /*clear_selection*/ false, |plain, format| { assert_eq!( \
      (plain, format), (expected, \
      CopyFormat::MarkdownSelection(expected.into())) ); \
      Ok(crate::clipboard_copy::CopyStatus::Confirmed) }, ) .u..." ]

(* src/transcript_view/table_copy_tests.rs:165 *)
let table_copy_preserves_structure_across_grid_and_record_layouts () =
  scenario
    [ Setup "let table = TABLE.replace(\"Finish implementation\", \"Finish \
      my_long_file_name!.txt\");";
      Setup "let source = format!( \"The project is moving forward, with \
      one task complete and two still to \
      finish.\\n\\n{table}\\n\\nThe next priority is to finish Task \
      2 while gathering the requirements needed to begin Task 3.\" \
      );";
      Setup "let markdown = source.replace(\"my_long_file_name!.txt\", \
      r\"my\\_long\\_file\\_name\\!.txt\");";
      Check "for width in [12, 24, 40, 80, 120] { let layout = \
      markdown_layout(&source, width); let mut lines = Vec::new(); \
      layout.copy_lines(0..layout.text().len(), \"\", &[], &mut \
      lines); assert_eq!( payload(&layout, 0..layout.text().len()), \
      (markdow..." ]

(* src/transcript_view/table_copy_tests.rs:194 *)
let partial_table_selection_never_adds_unselected_cell_text () =
  scenario
    [ Setup "let code = markdown_layout( \"| A | B |\\n|---|---|\\n| \
      `a\\\\|b` | value |\", /*width*/ 80, );";
      Setup "let start = code.text().find(\"a|b\").unwrap();";
      Check "assert_eq!( payload(&code, start..start + 3), (\"a|b\".into(), \
      CopyFormat::PlainText) );";
      Check "assert_eq!( payload(&code, start + 1..start + 3), \
      (\"|b\".into(), CopyFormat::PlainText) );";
      Setup "let mixed = markdown_layout( \"Before\\n\\n| `a\\\\|b` | B \
      |\\n|---|---|\\n| left | right |\", /*width*/ 80, );";
      Setup "let end = mixed.text().find(\"a|b\").unwrap() + \"a|b\".len();";
      Check "assert_eq!( payload(&mixed, 0..end), \
      (\"Before\\n\\n`a|b`\".into(), CopyFormat::Markdown) );";
      Setup "let controls = markdown_layout( \"| A | B |\\n|---|---|\\n| \
      `a\\u{7}\\\\|b` | value |\", /*width*/ 80, );";
      Setup "let selected = \"a\\u{7}|b\";";
      Setup "let start = controls.text().find(selected).unwrap();";
      Check "assert_eq!( payload(&controls, start..start + selected.len()), \
      (\"a|b\".into(), CopyFormat::PlainText) );";
      Setup "let repeated = markdown_layout( \"| alpha SECRET omega \
      |\\n|---|\\n| long_value_one |\\n| long_value_two |\", \
      /*width*/ 12, );";
      Setup "let start = repeated.text().find(\"omega\").unwrap();";
      Setup "let end = repeated.text().rfind(\"alpha\").unwrap() + \
      \"alpha\".len();";
      Check "assert!(!payload(&repeated, \
      start..end).0.contains(\"SECRET\"));";
      Check "assert!( payload(&repeated, start..repeated.text().len()) .0 \
      .starts_with(\"| alpha SECRET omega |\") );";
      Setup "let layout = markdown_layout( \"| Label | Value \
      |\\n|---|---|\\n| **alpha** | beta |\\n| gamma | delta |\", \
      /*width*/ 80, );";
      Setup "let start = layout.text().find(\"alpha\").unwrap();";
      Check "assert_eq!( payload(&layout, start + 1..start + 4), \
      (\"**lph**\".into(), CopyFormat::Markdown) );";
      Setup "let end = layout.text().find(\"delta\").unwrap() + \
      \"delta\".len();";
      Setup "let copied = payload(&layout, start..end).0;";
      Check "assert_eq!( copied, \"| | |\\n|---|---|\\n| **alpha** | beta \
      |\\n| gamma | delta |\" );" ]

(* src/transcript_view/table_copy_tests.rs:257 *)
let table_cells_keep_inline_formatting_alignment_and_literal_pipes () =
  scenario
    [ Setup "let source = \"| Left | Center | Right \
      |\\n|:---|:---:|---:|\\n| **bold** _italic_ ~~strike~~ | \
      `a\\\\|b` | [link](<https://example.com/?a=1&b=2>) |\\n| café \
      界 | escaped \\\\*star\\\\* | last |\";";
      Setup "let expected_html = crate::clipboard_html::render_markdown( \
      &source.replace(\"[link]\", \"[link \
      (https://example.com/?a=1&b=2)]\"), );";
      Check "for width in [16, 48, 120] { let layout = \
      markdown_layout(source, width); let copied = payload(&layout, \
      0..layout.text().len()).0; assert_eq!( \
      crate::clipboard_html::render_markdown(&copied), \
      expected_html, \"width {width}: {copied}\" ); }" ]

(* src/transcript_view/table_copy_tests.rs:274 *)
let triple_click_below_a_short_grid_header_selects_its_text () =
  scenario
    [ Setup "let source = \"| ID | A longer heading that wraps across many \
      display lines |\\n|---|---|\";";
      Setup "let cells = table_cells(source);";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells, /*width*/ 30, /*height*/ 8);";
      Act "view.begin_selection(&cells, /*column*/ 3, /*row*/ 2, \
      /*clicks*/ 3);";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
      Some(\"ID\"));" ]

(* src/transcript_view/table_copy_tests.rs:284 *)
let header_only_and_empty_cells_keep_their_table_positions () =
  scenario
    [ Check "for source in [ \"| A | B |\\n|---|---|\", \"| A |\\n|---|\", \
      \"| A | B |\\n|---|---|\\n| | right |\\n| | |\\n| left | |\", \
      \"| A | B |\\n|---|---|\\n| ` ` | value |\", ] { for width in \
      [4, 80] { let layout = markdown_layout(source, width); let \
      copied =..." ]

(* src/transcript_view/table_copy_tests.rs:304 *)
let separate_tables_and_code_remain_separate_blocks () =
  scenario
    [ Setup "let source = \"Before\\n\\n| A | B |\\n|---|---|\\n| one | two \
      |\\n\\n```text\\n| literal | code |\\n```\\n\\n| C | D \
      |\\n|---|---|\\n| three | four |\\n\\nAfter\";";
      Setup "let layout = markdown_layout(source, /*width*/ 80);";
      Setup "let copied = payload(&layout, 0..layout.text().len()).0;";
      Check "assert_eq!(copied, source.replace(\"```text\", \"```\"));" ]

(* src/transcript_view/table_copy_tests.rs:312 *)
let table_separator_only_selection_keeps_visible_text () =
  scenario
    [ Check "for width in [12, 80] { let layout = markdown_layout(TABLE, \
      width); let mut offset = 0; let mut checked = false; for line \
      in layout.text().split('\\n') { if line.contains('─') || \
      line.contains('━') { assert_eq!(payload(&layout, offset..of..." ]

(* src/transcript_view/table_copy_tests.rs:329 *)
let empty_selected_rows_keep_copy_spacing_without_newline_highlights () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(AgentMarkdownCell::new( \
      format!(\"Before\\n\\n{TABLE}\\n\\nAfter\"), Path::new(\"/\"), \
      ))];";
      Setup "let mut view = TranscriptView::default();";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
      /*height*/ 20, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "view.render(area, &mut buffer, &cells);";
      Act "view.begin_selection(&cells, /*column*/ 2, /*row*/ 0, \
      /*clicks*/ 1);";
      Act "view.extend_selection(/*column*/ 79, /*row*/ 19);";
      Act "view.render(area, &mut buffer, &cells);";
      Setup "let mut highlighted = Vec::new();";
      Check "for row in 0..area.height { let text = (0..area.width) \
      .map(|column| buffer[(column, row)].symbol()) \
      .collect::<String>(); let selected = (0..area.width) \
      .map(|column| { if buffer[(column, row)] .modifier \
      .contains(ratatui::style::Modifi...";
      Setup "let plain = view.selected_text(&cells).unwrap();";
      Check "view.copy_selected_text_with( &cells, &plain, \
      /*clear_selection*/ false, |text, format| { assert_eq!( (text, \
      format), ( \
      format!(\"Before\\n\\n{TABLE}\\n\\nAfter\").as_str(), \
      CopyFormat::MarkdownSelection(format!(\"Before\\n\\n{TABLE}\\n\\nAfter\").i...";
      Snapshot "insta::assert_snapshot!(highlighted.join(\"\\n\"));" ]

(* src/transcript_view/table_copy_tests.rs:386 *)
let mouse_selects_wrapped_cell_text_and_rectangles () =
  scenario
    [ Act "use crate::transcript_view::tests::text;";
      Act "use crossterm::event::KeyModifiers;";
      Act "use crossterm::event::MouseButton::Left;";
      Act "use crossterm::event::MouseEvent;";
      Act "use crossterm::event::MouseEventKind;";
      Setup "let rich = \"Adds **cell selection** for a viewer who reads \
      the room history with 界 characters.\";";
      Setup "let full = rich.replace(\"**\", \"\");";
      Setup "let table_header = \"| | | |\\n|---|---|---:|\";";
      Setup "let markdown = format!( \"| PR | What it adds | Size \
      |\\n|---|---|---:|\\n| First change | {rich} | +332 |\\n| \
      Pending | | |\\n| Awaiting | | TBD |\\n| Next change | \
      Connects the reader. | +434 |\" );";
      Setup "let cells = table_cells(markdown);";
      Setup "let mut view = TranscriptView { copy_on_select: true, \
      ..Default::default() };";
      Setup "let buffer = render(&mut view, &cells, /*width*/ 60, \
      /*height*/ 12);";
      Setup "let position = |symbol| symbol_position(&buffer, symbol);";
      Setup "let start @ (first, first_row) = position(\"A\");";
      Setup "let end @ (period, last_row) = position(\".\");";
      Setup "let highlighted_rows = |view: &mut TranscriptView, last: u16| \
      { let buffer = render(view, &cells, /*width*/ 60, /*height*/ \
      12); let display = text(&buffer); let mut rows = Vec::new(); \
      for (row, line) in (first_row..=last).zip(display.lin...";
      Check "for (from, to, expected) in [ (position(\"+\"), end, \
      two_cells.as_str()), partial, partial, // Repeating a drag \
      from the same spot starts a fresh selection. ((first - 2, \
      first_row), end, full.as_str()), (end, start, full.as_str()), \
      ((perio...";
      Snapshot "insta::assert_snapshot!(\"mouse_drag_selects_only_the_wrapped_table_cell\", \
      highlight);";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
      Some(\"+332\"));";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
      Some(full.as_str()));";
      Check "assert_eq!(highlighted_rows(&mut view, last_row), highlight);";
      Snapshot "for (to, expected) in [ ((size_column, last_row), \
      two_cells.as_str()), // Blank space below +332. ((first, \
      pending_row), pending_description.as_str()), ((size_column, \
      pending_row), pending_size.as_str()), ((size_column, \
      final_row), recta..." ]

(* ---- src/transcript_view/text.rs ---- *)

(* src/transcript_view/text.rs:1480 *)
let tab_tests_mod_decl =
  "mod tab_tests;"

(* ---- src/transcript_view/text_tabs_tests.rs ---- *)

(* src/transcript_view/text_tabs_tests.rs:15 *)
let styled_tabs_use_row_stops_including_the_gutter () =
  scenario
    [ Setup "let mut line = \
      HyperlinkLine::new(Line::from(\"\\ttabs:\\t\".green()));";
      Act "line.push_span(\"one\".cyan(), \
      Some(\"https://example.com/one\"));";
      Act "line.push_span(\"\\t\".magenta().underlined(), /*destination*/ \
      None);";
      Act "line.push_span(\"two\".cyan(), \
      Some(\"https://example.com/two\"));";
      Setup "let lines = prefix_hyperlink_lines(vec![line], \"› \".bold(), \
      \" \".into());";
      Setup "let layout = TextLayout::new(lines, /*width*/ 32);";
      Setup "let area = Rect::new( /*x*/ 3, /*y*/ 2, /*width*/ 32, \
      /*height*/ 1, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "layout.render(area, &mut buffer, /*start_row*/ 0);";
      Check "assert_eq!(layout.text(), \"\\ttabs:\\tone\\ttwo\");";
      Check "assert_eq!( [0, 1, 6, 7, 10, 11].map(|offset| \
      layout.column_for_offset(offset)), [2, 8, 13, 16, 19, 24], );";
      Check "assert_eq!( [2, 7, 13, 15, 19, 23].map(|column| \
      layout.position_at(/*row*/ 0, column)), [0, 0, 6, 6, 10, 10], \
      );";
      Check "assert_eq!( ( layout .reader_link_at(/*row*/ 0, /*column*/ 16, \
      /*documents*/ false) \
      .map(crate::terminal_hyperlinks::ReaderLink::into_destination) \
      .as_deref(), layout .reader_link_at(/*row*/ 0, /*column*/ 24, \
      /*documents*/ false) .map(cr...";
      Check "assert_eq!( ( buffer[(area.x + 3, area.y)].fg, buffer[(area.x \
      + 20, area.y)].fg ), (Color::Green, Color::Magenta), );";
      Act "layout.highlight(6..7, area, &mut buffer, /*start_row*/ 0);";
      Check "assert_eq!( (0..32) .filter(|column| buffer[(area.x + column, \
      area.y)] .modifier .contains(Modifier::REVERSED)) \
      .collect::<Vec<_>>(), vec![13, 14, 15], );";
      Check "assert_eq!(&layout.text()[6..7], \"\\t\");";
      Snapshot "insta::assert_snapshot!(\"styled_tab_stops_and_selection\", \
      format!(\"{buffer:?}\"));" ]

(* src/transcript_view/text_tabs_tests.rs:78 *)
let tab_stops_restart_after_wrapping_and_resize_preserves_source_and_links () =
  scenario
    [ Setup "let mut line = \
      HyperlinkLine::new(Line::from(\"abcdefghi\\t\".green()));";
      Act "line.push_span(\"X\".cyan(), Some(\"https://example.com/x\"));";
      Act "line.push_span(\"\\tYZ\".magenta(), /*destination*/ None);";
      Setup "let lines = prefix_hyperlink_lines(vec![line], \"› \".bold(), \
      \" \".into());";
      Setup "let layout = TextLayout::new(lines, /*width*/ 10);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 10, \
      /*height*/ 3, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "layout.render(area, &mut buffer, /*start_row*/ 0);";
      Check "assert_eq!(layout.text(), \"abcdefghi\\tX\\tYZ\");";
      Check "assert_eq!(layout.row_count(), 3);";
      Check "assert_eq!( [9, 10, 12].map(|offset| ( \
      layout.row_for_offset(offset), \
      layout.column_for_offset(offset) )), [(1, 3), (1, 8), (2, 2)], \
      );";
      Check "assert_eq!( layout .reader_link_at(/*row*/ 1, /*column*/ 8, \
      /*documents*/ false) \
      .map(crate::terminal_hyperlinks::ReaderLink::into_destination) \
      .as_deref(), Some(\"https://example.com/x\") );";
      Setup "let wide = layout.rewrap(/*width*/ 40);";
      Check "assert_eq!((wide.text(), wide.row_count()), (layout.text(), \
      1));";
      Setup "let restored = wide.rewrap(/*width*/ 10);";
      Setup "let mut restored_buffer = Buffer::empty(area);";
      Act "restored.render(area, &mut restored_buffer, /*start_row*/ 0);";
      Check "assert_eq!(restored_buffer, buffer);" ]

(* src/transcript_view/text_tabs_tests.rs:114 *)
let leading_and_repeated_tabs_remain_selectable_below_one_tab_stop () =
  scenario
    [ Check "for width in 1..8 { let layout = \
      TextLayout::new(vec![\"\\t\\t界e\\u{301}\\tX\".into()], width); \
      assert_eq!(layout.text(), \"\\t\\t界e\\u{301}\\tX\"); \
      assert_eq!(layout.position_at(/*row*/ 0, width - 1), 0); \
      assert_eq!(layout.position_at(/*row*/ 1, wi..." ]

(* src/transcript_view/text_tabs_tests.rs:143 *)
let ordinary_spaces_before_tabs_affect_the_stop_without_entering_the_gutter () =
  scenario
    [ Setup "let layout = TextLayout::new(vec![\"ab \\tX\\t\\tY\".into()], \
      /*width*/ 32);";
      Check "assert_eq!(layout.text(), \"ab \\tX\\t\\tY\");";
      Check "assert_eq!( [5, 6, 7, 8, 9].map(|offset| \
      layout.column_for_offset(offset)), [5, 8, 9, 16, 24] );";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 32, \
      /*height*/ 1, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "layout.render(area, &mut buffer, /*start_row*/ 0);";
      Check "assert_eq!( (buffer[(8, 0)].symbol(), buffer[(24, \
      0)].symbol()), (\"X\", \"Y\") );" ]

(* src/transcript_view/text_tabs_tests.rs:162 *)
let hard_wrapped_tabs_keep_source_characters_and_actual_row_stops () =
  scenario
    [ Setup "let mut line = \
      HyperlinkLine::new(Line::from(\"abcde\\tX\\tY\"));";
      Setup "let mut source = \
      crate::terminal_hyperlinks::LogicalLineSource::from_line(&line.line);";
      Act "source.wrap_policy = \
      crate::terminal_hyperlinks::LineWrapPolicy::Hard;";
      Act "line.source = Some(source);";
      Setup "let layout = TextLayout::new(vec![line], /*width*/ 4);";
      Check "assert_eq!(layout.text(), \"abcde\\tX\\tY\");";
      Check "assert_eq!( (layout.row_count(), \
      layout.row_for_offset(/*offset*/ 8)), (4, 3) );";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 4, \
      /*height*/ 4, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "layout.render(area, &mut buffer, /*start_row*/ 0);";
      Snapshot "insta::assert_snapshot!(\"hard_wrapped_tabs\", \
      format!(\"{buffer:?}\"));" ]

(* ---- src/transcript_view/turn_details_tests.rs ---- *)

(* src/transcript_view/turn_details_tests.rs:10 *)
let tool_group_keeps_only_the_last_label_from_the_newest_cell () =
  scenario
    [ Setup "let older = \
      PlainHistoryCell::new(Vec::new()).with_tool_label(\"Ran # \
      older\".into());";
      Setup "let cells: &[Arc<dyn HistoryCell>] = &[Arc::new(older)];";
      Snapshot "for (latest, summary) in [ (\"Searching for a\\nb\", \"3 tool \
      calls · Searching for a …\"), (\"\", \"3 tool calls · \"), ] { \
      let mut details = TurnDetails::default(); details.live.0 = \
      vec![\"Read file\".into(), latest.into()]; \
      details.index_turn(ce..." ]

let all_scenarios =
  [ right_click_retains_selection_until_confirmed_and_preserves_reading_position ();
    right_click_requires_a_nonempty_selection_and_a_press_inside_the_transcript ();
    rtl_view ();
    rtl_transcript_keyboard_crosses_original_mouse_anchor ();
    rtl_transcript_keyboard_selection_is_logical_and_mouse_selection_is_visual ();
    selection_highlights_hard_breaks_within_and_between_entries ();
    copy_shortcuts_clear_selection_only_after_confirmed_delivery ();
    command_c_ignores_release_and_copies_only_an_active_selection ();
    enter_on_an_empty_selection_does_not_copy_or_reach_the_composer ();
    clicking_and_clearing_selection_preserves_the_separator_row ();
    live_selection_survives_commits_finalization_new_live_content_and_resize ();
    tool_selection_copies_its_displayed_revision_after_the_tool_commits ();
    word_and_line_drags_keep_the_initial_unit_when_direction_changes ();
    keyboard_selection_moves_by_grapheme_and_keeps_its_column_across_short_lines ();
    plain_and_shift_arrows_move_selection_on_press_and_repeat ();
    modified_arrows_end_selection_and_return_input_to_the_owner ();
    released_arrows_preserve_selection_and_reading_position ();
    loading_older_history_extends_the_snapshot_without_adopting_new_commits ();
    pending_copy_only_finishes_the_original_selection ();
    reasoning_copy_joins_soft_wraps_and_retains_the_existing_rendering ();
    plan_copy_retains_checkboxes_but_omits_wrapping_gutters ();
    question_copy_retains_answer_labels_masks_secrets_and_keeps_unanswered_suffixes ();
    recap_copy_preserves_hard_lines_and_reflows_only_soft_wraps ();
    recap_tabs_preserve_url_wrapping_and_source_across_resize ();
    selected_recap_remains_visible_when_resize_cannot_fit_its_gutter ();
    resize_restores_the_exact_styles_of_whitespace_omitted_by_wrapping ();
    assert_layout_paints_like_lines ();
    symbol_position ();
    table_cells ();
    rtl_table_wraps_cells_and_copies_in_markdown_order ();
    diagonal_cell_drag_in_stacked_records_copies_both_complete_rows ();
    table_drag_falls_back_to_text_and_keeps_the_release_endpoint ();
    rectangular_clipboard_text_escapes_literal_pipes ();
    table_copy_preserves_structure_across_grid_and_record_layouts ();
    partial_table_selection_never_adds_unselected_cell_text ();
    table_cells_keep_inline_formatting_alignment_and_literal_pipes ();
    triple_click_below_a_short_grid_header_selects_its_text ();
    header_only_and_empty_cells_keep_their_table_positions ();
    separate_tables_and_code_remain_separate_blocks ();
    table_separator_only_selection_keeps_visible_text ();
    empty_selected_rows_keep_copy_spacing_without_newline_highlights ();
    mouse_selects_wrapped_cell_text_and_rectangles ();
    styled_tabs_use_row_stops_including_the_gutter ();
    tab_stops_restart_after_wrapping_and_resize_preserves_source_and_links ();
    leading_and_repeated_tabs_remain_selectable_below_one_tab_stop ();
    ordinary_spaces_before_tabs_affect_the_stop_without_entering_the_gutter ();
    hard_wrapped_tabs_keep_source_characters_and_actual_row_stops ();
    tool_group_keeps_only_the_last_label_from_the_newest_cell () ]

(* ---- executable semantic pins ---- *)
let transcript_selection_table_pin =
  let module A = Codex_analytics_agent_panels in
  A.expand_tabs "\tx" = "        x"
  && A.expand_tabs "1234567\tx" = "1234567 x"
  && A.expand_tabs "12345678\tx" = "12345678        x"
