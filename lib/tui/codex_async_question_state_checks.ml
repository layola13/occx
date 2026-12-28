(* Async-question state checks: body transcription.
   Upstream: src/bottom_pane/async_questions/state_tests.rs
   at 52baeae (28 declarations), as ordered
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

(* ---- src/bottom_pane/async_questions/state_tests.rs ---- *)

(* src/bottom_pane/async_questions/state_tests.rs:31 *)
let completed_requests_keep_large_pastes_and_confirmed_choices_but_drop_untouched_requests () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.set_expanded( true);";
      Setup "let large_answer = \"typed answer \".repeat( 200);";
      Act "editor.handle_paste(large_answer.clone());";
      Act "editor.navigate( true);";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Char('2')));";
      Act "editor.handle_paste(\" other answer \".into());";
      Act "editor.append(\"choice\", &[question(\"Third\", \
      Some(vec![\"Named\".into()]))]);";
      Act "editor.append(\"blank\", &[question(\"Blank?\", None)]);";
      Act "editor.navigate( true);";
      Act "editor.handle_paste(\"obsolete Other draft\".into());";
      Act "editor.select_option( 0);";
      Act "render_editor(&editor, 80, 20);";
      Act "editor.handle_key_event(KeyCode::Char('1').into());";
      Check "assert_eq!(editor.current_question().unwrap().title, \"Blank?\");";
      Act "editor.turn_completed(\"first-turn\");";
      Check "assert_eq!(editor.unanswered_count(), 3);";
      Check "assert!(editor.expanded);";
      Check "assert!(editor.submission.is_none());";
      Check "assert_eq!( editor.state.pending[0].draft.text_with_pending(), \
      large_answer );";
      Check "assert_eq!( editor.state.pending[1].draft.text_with_pending(), \" \
      other answer \" );";
      Check "assert_eq!( editor.state.pending[2].answer, \
      DraftAnswer::Choice(\"Named\".into()) );";
      Act "editor.expire_before_turn(\"next-turn\");";
      Check "assert_eq!((editor.unanswered_count(), editor.expanded), (0, \
      false));" ]

(* src/bottom_pane/async_questions/state_tests.rs:69 *)
let replay_preserves_drafts_and_does_not_reopen_handled_questions () =
  scenario
    [ Setup "let mut original = editor();";
      Act "original.set_expanded( true);";
      Setup "let first = original.state.pending[0].question_id.clone();";
      Act "original.remove_questions(&[first]);";
      Act "original.handle_key_event(KeyEvent::from(KeyCode::Char('2')));";
      Setup "let saved = original.capture();";
      Check "for replay_first in [false, true] { let mut restored = editor(); \
      if !replay_first { restored.state = QuestionState::default(); } \
      restored.restore(saved.clone()); restored.append(\"message\", \
      &[question(\"First\", None)]); assert_eq!(restored ..." ]

(* src/bottom_pane/async_questions/state_tests.rs:96 *)
let arrival_preserves_vim_undo_and_navigation_flushes_buffered_input () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.set_expanded( true);";
      Act "editor.set_vim_enabled( true);";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Char('i')));";
      Act "editor.handle_paste(\"draft\".into());";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Act "editor.append(\"new\", &[question(\"New\", None)]);";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Char('u')));";
      Check "assert_eq!(editor.composer.current_text(), \"\");";
      Act "editor.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!(editor.composer.current_text(), \"draft\");";
      Act "editor.set_vim_enabled( false);";
      Act "editor.composer.set_disable_paste_burst( false);";
      Act "editor.composer.move_cursor_to_end();";
      Check "for ch in \"buffered\".chars() { \
      editor.handle_key_event(KeyEvent::from(KeyCode::Char(ch))); } \
      assert!(editor.composer.is_in_paste_burst());";
      Act "editor.navigate( true);";
      Act "editor.navigate( false);";
      Check "assert_eq!(editor.composer.current_text_with_pending(), \
      \"draftbuffered\");";
      Check "for ch in \"skipped\".chars() { \
      editor.handle_key_event(KeyEvent::from(KeyCode::Char(ch))); } \
      assert!(editor.composer.is_in_paste_burst());";
      Act "editor.handle_key_event(KeyEvent::new(KeyCode::Char(']'), \
      KeyModifiers::CONTROL));";
      Act "editor.composer.flush_pending_input();";
      Check "assert_eq!( ( editor.current_question().unwrap().title.as_str(), \
      editor.composer.current_text() ), (\"Second\", String::new()) );" ]

(* src/bottom_pane/async_questions/state_tests.rs:134 *)
let long_prompt_keeps_the_active_input_visible () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.state.pending[0].question.title = \"A lengthy prompt. \
      \".repeat(30);";
      Act "editor.handle_paste(\"visible answer\".into());";
      Setup "let buffer = render_editor(&editor, 40, 8);";
      Setup "let text = buffer_text(&buffer);";
      Check "assert!(text.contains(\"visible answer\"));";
      Check "insta::assert_snapshot!(\"long_prompt_active_input\", text);" ]

(* src/bottom_pane/async_questions/state_tests.rs:145 *)
let wrapped_question_url_keeps_its_complete_destination () =
  scenario
    [ Setup "let url = \
      \"https://github.com/openai/codex/pull/12345?diff=split\";";
      Setup "let mut editor = editor();";
      Act "editor.navigate( true);";
      Act "editor.state.pending[1].question.title = format!(\"Review this \
      change ({url})?\");";
      Setup "let width = 40;";
      Setup "let full_height = editor.desired_height(width);";
      Check "for height in [full_height, 4] { let buffer = \
      render_editor(&editor, width, height); let linked_text = buffer \
      .content .iter() .filter_map(|cell| { let symbol = cell.symbol(); \
      symbol.contains(\"\\x1b]8;;\").then(|| { let text = crate::termi \
      ..." ]

(* src/bottom_pane/async_questions/state_tests.rs:185 *)
let markdown_question_preserves_formatting_and_link_destinations () =
  scenario
    [ Setup "let url = \"https://example.com/diagnostics?view=full\";";
      Setup "let title = format!( \"Run **this command**:\\n\\n```sh\\nprintf \
      '診断'\\n```\\nThen review the [diagnostics]({url})?\\n\" );";
      Setup "let mut rendered = Vec::new();";
      Check "for line_ending in [\"\\n\", \"\\r\\n\"] { let mut editor = \
      editor(); editor.state.pending[0].question.title = \
      title.replace('\\n', line_ending); for width in [20, 60] { let \
      height = editor.desired_height(width); let buffer = \
      render_editor(&edit ...";
      Check "insta::assert_snapshot!(\"question_multiline\", rendered[0]);" ]

(* src/bottom_pane/async_questions/state_tests.rs:233 *)
let selected_other_renders_as_a_dim_placeholder () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.navigate( true);";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Char('2')));";
      Setup "let mut repeat = KeyEvent::from(KeyCode::Char('2'));";
      Act "repeat.kind = KeyEventKind::Repeat;";
      Act "editor.handle_key_event(repeat);";
      Check "assert!(editor.composer.is_empty());";
      Act "editor.handle_paste(\"saved\".into());";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Up));";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Char('2')));";
      Act "editor.handle_key_event(repeat);";
      Check "assert_eq!(editor.composer.current_text(), \"saved\");";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Char('2')));";
      Act "editor.handle_key_event(repeat);";
      Check "assert_eq!(editor.composer.current_text(), \"saved22\");";
      Act "editor.on_ctrl_c();";
      Act "editor.state.pending[1].question.title = \"Long question \
      \".repeat(40);";
      Setup "let buffer = render_editor(&editor, 50, 10);";
      Setup "let area = buffer.area;";
      Check "assert!(editor.cursor_pos(area).is_some());";
      Setup "let input = editor.other_input_area( editor \
      .layout_sections(crate::bottom_pane::selection_popup_common::menu_surface_inset(area)) \
      .options_area, );";
      Check "for offset in 0..5 { assert_eq!(buffer[(input.x + offset, \
      input.y)].modifier, Modifier::DIM); } \
      insta::assert_snapshot!(\"selected_other_placeholder\", \
      buffer_text(&buffer));";
      Act "editor.state.pending[1].question.title = \"Second\".into();";
      Act "render_editor(&editor, 50, 10);";
      Act "editor.set_vim_enabled( true);";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Char('i')));";
      Act "editor.handle_paste(\"draft\".into());";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Up));";
      Check "assert_eq!(editor.selected_option_index(), Some(0));";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert!(editor.submission.take().is_some());";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Char('x')));";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Check "for _ in 0..2 { \
      editor.handle_key_event(KeyEvent::from(KeyCode::Char('u'))); } \
      assert_eq!(editor.composer.current_text(), \"\");" ]

(* src/bottom_pane/async_questions/state_tests.rs:281 *)
let page_to () =
  scenario
    [ Act "for _ in 0..12 { if buffer_text(buffer).contains(end) { return; } \
      editor.handle_key_event(KeyCode::PageDown.into()); \
      editor.render(buffer.area, buffer); } panic!(\"paging did not \
      reveal {end}\");" ]

(* src/bottom_pane/async_questions/state_tests.rs:292 *)
let buffer_text () =
  scenario
    [ Act "(buffer.area.y..buffer.area.bottom()) .map(|y| { \
      (buffer.area.x..buffer.area.right()) .map(|x| buffer[(x, \
      y)].symbol()) .collect::<String>() .trim_end() .to_string() }) \
      .collect::<Vec<_>>() .join(\"\\n\")" ]

(* src/bottom_pane/async_questions/state_tests.rs:306 *)
let question_choice_remaps_paging_and_inline_feedback () =
  scenario
    [ Act "use codex_config::types::KeybindingSpec;";
      Act "use codex_config::types::KeybindingsSpec;";
      Act "use codex_config::types::TuiKeymap;";
      Setup "let mut editor = editor();";
      Act "editor.navigate( true);";
      Act "editor.state.pending[1].question.options = Some( (1..=12) .map(|i| \
      format!(\"Option {i} is long enough to wrap across rows\")) \
      .collect(), );";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.list.move_down = \
      Some(KeybindingsSpec::One(KeybindingSpec(\"x\".into())));";
      Act "config.list.accept = \
      Some(KeybindingsSpec::One(KeybindingSpec(\"f9\".into())));";
      Act "config.list.jump_top = \
      Some(KeybindingsSpec::One(KeybindingSpec(\"7\".into())));";
      Act "editor.set_keymap(&RuntimeKeymap::from_config(&config).unwrap());";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Check "assert_eq!(editor.selected_option_index(), Some(0));";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Char('x')));";
      Check "assert_eq!(editor.selected_option_index(), Some(1));";
      Setup "let mut buffer = render_editor(&editor, 50, 12);";
      Setup "let area = buffer.area;";
      Setup "let visible = editor.option_viewport.borrow().visible.len();";
      Check "assert_eq!(visible, 2);";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::PageDown));";
      Check "assert_eq!(editor.selected_option_index(), Some(1 + visible));";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Char('7')));";
      Check "assert_eq!(editor.selected_option_index(), Some(0));";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Char('7')));";
      Check "assert_eq!(editor.selected_option_index(), Some(0));";
      Act "editor.render(area, &mut buffer);";
      Check "insta::assert_snapshot!(\"question_remapped_choice_footer\", \
      buffer_text(&buffer));" ]

(* src/bottom_pane/async_questions/state_tests.rs:341 *)
let question_inline_history_search () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.navigate( true);";
      Act "editor.state.pending[1].question.options = Some((1..=12).map(|i| \
      format!(\"Option {i}\")).collect());";
      Act "editor.select_option( 12);";
      Act "editor .composer \
      .record_replayed_user_message_history(crate::bottom_pane::HistoryEntry::new( \
      \"earlier answer\".into(), ));";
      Act "editor.handle_paste(\"original answer\".into());";
      Setup "let saved = editor.capture();";
      Act "editor.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Char('e')));";
      Setup "let buffer = render_editor(&editor, 50, 12);";
      Check "assert!( buffer .content .iter() .any(|cell| \
      cell.modifier.contains(Modifier::REVERSED)) );";
      Check "insta::assert_snapshot!(\"question_inline_history_search\", \
      buffer_text(&buffer));";
      Check "assert_eq!(editor.capture(), saved);" ]

(* src/bottom_pane/async_questions/state_tests.rs:368 *)
let question_other_remains_visible_at_nine_columns_and_distinguishes_named_other () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.navigate( true);";
      Act "editor.state.pending[1].question.options = \
      Some(vec![\"Other\".into()]);";
      Act "editor.handle_paste(\"other\".into());";
      Act "editor.on_ctrl_c();";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Up));";
      Setup "let buffer = render_editor(&editor, 50, 12);";
      Check "insta::assert_snapshot!(\"question_named_other\", \
      buffer_text(&buffer));";
      Act "editor.select_option( 1);";
      Act "editor.handle_paste(\"x\".into());";
      Setup "let buffer = render_editor(&editor, 9, 8);";
      Setup "let narrow = buffer.area;";
      Check "assert!(editor.cursor_pos(narrow).is_some());";
      Check "assert!(buffer.content.iter().any(|cell| cell.symbol() == \
      \"x\"));";
      Check "insta::assert_snapshot!(\"question_narrow_other\", \
      buffer_text(&buffer));" ]

(* src/bottom_pane/async_questions/state_tests.rs:387 *)
let horizontally_clipped_choice_cannot_be_submitted () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.state.pending.remove( 0);";
      Act "editor.state.pending[0].question.options = Some(vec![\"界\".into(), \
      \"x\".into()]);";
      Act "editor.restore_current_draft();";
      Setup "let area = Rect::new(0, 0, 6, 4);";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "editor.render_scrollable_options(area, &mut buffer, \
      &editor.option_rows(area.width));";
      Act "editor.go_next_or_submit();";
      Check "assert!(editor.submission.is_none());";
      Act "editor.handle_key_event(KeyCode::Char('2').into());";
      Check "assert!(editor.submission.take().is_some());";
      Act "editor.select_option( 0);";
      Setup "let area = Rect::new(0, 0, 8, 4);";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "editor.render_scrollable_options(area, &mut buffer, \
      &editor.option_rows(area.width));";
      Act "editor.go_next_or_submit();";
      Check "assert!(editor.submission.is_some());" ]

(* src/bottom_pane/async_questions/state_tests.rs:411 *)
let question_options_reserve_wrapped_height_at_the_width_boundary () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.state.pending.remove( 0);";
      Act "editor.state.pending[0].question.options = Some(vec![\"abcdefgh \
      *ijklmno*\".into(), \"pqrstuvw xyzabcd\".into()]);";
      Act "editor.restore_current_draft();";
      Check "assert_eq!( ( editor.answer_height( 20, &editor.option_rows( \
      20)), editor.answer_height( 21, &editor.option_rows( 21)), ), (5, \
      3) );";
      Setup "let width = 24;";
      Setup "let buffer = render_editor(&editor, width, \
      editor.desired_height(width));";
      Check "assert_eq!(editor.option_viewport.borrow().visible, 0..3);";
      Act "editor.restore_current_draft();";
      Setup "let clipped = render_editor(&editor, width, 4);";
      Check "assert_eq!(editor.option_viewport.borrow().visible, 0..0);";
      Act "editor.go_next_or_submit();";
      Check "assert!(editor.submission.is_none());";
      Check "insta::assert_snapshot!( \"question_options_width_boundary\", \
      format!( \"Full height:\\n{}\\n\\nClipped:\\n{}\", \
      buffer_text(&buffer), buffer_text(&clipped), ) );" ]

(* src/bottom_pane/async_questions/state_tests.rs:447 *)
let question_other_excludes_clipped_options_at_the_width_boundary () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.state.pending.remove( 0);";
      Act "editor.state.pending[0].question.options = Some(vec![\"abcdefgh \
      ijklmno\".into(), \"pqrstuvw xyzabcd\".into()]);";
      Act "editor.select_option( 2);";
      Setup "let area = Rect::new( 0, 0, 20, 2, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "editor.render_inline_options(area, &mut buffer, \
      &editor.option_rows(area.width));";
      Check "assert_eq!(editor.option_viewport.borrow().visible, 0..0);";
      Check "insta::assert_snapshot!( \
      \"question_other_clipped_width_boundary\", buffer_text(&buffer) );" ]

(* src/bottom_pane/async_questions/state_tests.rs:468 *)
let question_wrapped_options_and_other_share_the_text_indent () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.state.pending.remove(0);";
      Act "editor.state.pending[0].question.options = Some(vec![ \"A suggested \
      answer that is long enough to wrap across multiple rows\".into(), \
      ]);";
      Act "editor.restore_current_draft();";
      Setup "let buffer = render_editor(&editor, 36, 16);";
      Check "insta::assert_snapshot!(\"question_wrapped_named_option\", \
      buffer_text(&buffer));";
      Setup "let options = \
      editor.state.pending[0].question.options.as_mut().unwrap();";
      Act "options.insert( 0, \"Another suggested answer that wraps over \
      several rows before the selected option\".into(), );";
      Act "editor.select_option( 1);";
      Setup "let clipped = render_editor(&editor, 36, 10);";
      Check "insta::assert_snapshot!(\"question_wrapped_selected_option\", \
      buffer_text(&clipped));";
      Act "render_editor(&editor, 0, 0);";
      Act "editor.go_next_or_submit();";
      Check "assert!(editor.submission.is_none());";
      Act "render_editor(&editor, 36, 6);";
      Act "editor.go_next_or_submit();";
      Check "assert!(editor.submission.is_none());";
      Check "insta::assert_snapshot!( \"question_clipped_choice_rejected\", \
      buffer_text(&render_editor( &editor, 50, 8 )) );";
      Act "render_editor(&editor, 80, 20);";
      Act "editor.go_next_or_submit();";
      Check "assert!(editor.submission.take().is_some());";
      Act "editor.append( \"many\", &[question(\"Bounded\", \
      Some(vec![\"x\".repeat(41); 1000]))], );";
      Act "editor.navigate( true);";
      Check "assert_eq!(editor.options().len(), 32);";
      Act "render_editor(&editor, 50, 10);";
      Setup "let height = editor.desired_height( 50);";
      Check "assert_eq!(editor.option_viewport.borrow().visible.len(), 2);";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::End));";
      Check "assert_eq!(editor.desired_height( 50), height);";
      Check "assert_eq!( editor.current_answer().unwrap().options_state, \
      ScrollState { selected_idx: Some(editor.options_len() - 1), \
      scroll_top: editor.options_len() - \
      editor.option_viewport.borrow().visible.len(), } );";
      Act "editor.handle_key_event(KeyEvent::from(KeyCode::Up));";
      Act "render_editor(&editor, 80, 80);";
      Check "assert_eq!( editor.option_viewport.borrow().visible, \
      0..editor.options_len() );";
      Act "editor.state.pending[editor.state.current_idx] .question .title = \
      \"Long question \".repeat(3 * 65_536);";
      Check "assert_eq!(editor.desired_height( 50), u16::MAX);";
      Setup "let clipped = render_editor(&editor, 50, 3);";
      Act "editor.go_next_or_submit();";
      Check "assert!(editor.submission.is_none());";
      Check "insta::assert_snapshot!(\"question_clipped_prompt\", \
      buffer_text(&clipped));";
      Act "editor.state.pending.last_mut().unwrap().question.title = \
      \"Question\".into();";
      Check "for action in [\"move_left\", \"move_right\", \"cancel\"] { let \
      config = toml::from_str(&format!(\"[list]\\n{action} = \
      '1'\")).unwrap(); \
      editor.set_keymap(&RuntimeKeymap::from_config(&config).unwrap()); \
      editor.set_expanded( true); render_editor(& ..." ]

(* src/bottom_pane/async_questions/state_tests.rs:549 *)
let question_wrapped_other_shares_the_text_indent () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.state.pending.remove(0);";
      Act "editor.state.pending[0].question.options = Some(vec![ \"A suggested \
      answer that is long enough to wrap across multiple rows\".into(), \
      ]);";
      Act "editor.select_option( 1);";
      Act "editor.handle_paste(\"An alternative answer that wraps across \
      several option rows\".into());";
      Setup "let buffer = render_editor(&editor, 36, 16);";
      Check "insta::assert_snapshot!(\"question_wrapped_other\", \
      buffer_text(&buffer));";
      Act "editor.composer.clear_for_ctrl_c();";
      Act "editor.handle_paste(\" \\n \".into());";
      Act "editor.select_option( 0);";
      Check "assert_eq!(editor.other_label(), \"Other\");";
      Act "editor.select_option( 1);";
      Act "editor .composer .set_text_content(\"long draft\\n\".repeat(1000), \
      Vec::new(), Vec::new());";
      Act "editor.composer.move_cursor_to_end();";
      Setup "let buffer = render_editor(&editor, 50, 18);";
      Check "assert_eq!(editor.cursor_pos(buffer.area), Some((7, 12)));";
      Check "insta::assert_snapshot!(\"question_capped_other\", \
      buffer_text(&buffer));";
      Act "editor.select_option( 0);";
      Check "assert!(editor.other_label().len() <= 128);";
      Act "editor.state.pending[0].draft.text = format!(\"a{}\", \
      \"\\u{301}\".repeat(10_000));";
      Check "assert!(editor.other_label().len() <= 512);" ]

(* src/bottom_pane/async_questions/state_tests.rs:584 *)
let render_editor () =
  scenario
    [ Setup "let area = Rect::new( 0, 0, width, height);";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "editor.render(area, &mut buffer);";
      Act "buffer" ]

(* src/bottom_pane/async_questions/state_tests.rs:592 *)
let existing_cross_context_keymaps_load_without_misleading_submit_hints () =
  scenario
    [ Check "for action in [\"interrupt_turn\", \"edit_queued_message\"] { let \
      config = toml::from_str(&format!(\"[chat]\\n{action} = \
      'f12'\\n[list]\\naccept = 'f12'\")).unwrap(); let keymap = \
      RuntimeKeymap::from_config(&config).unwrap(); let mut editor = edi \
      ..." ]

(* src/bottom_pane/async_questions/state_tests.rs:607 *)
let question_navigation_resets_history_recall () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "for text in [\"older\", \"newer\"] { \
      editor.composer.record_replayed_user_message_history( \
      crate::bottom_pane::HistoryEntry::new(text.into()), ); } \
      editor.handle_key_event(KeyCode::Up.into());";
      Check "assert_eq!(editor.composer.current_text(), \"newer\");";
      Act "editor.navigate( true);";
      Act "editor.navigate( false);";
      Act "editor.handle_key_event(KeyCode::Up.into());";
      Check "assert_eq!(editor.composer.current_text(), \"newer\");" ]

(* src/bottom_pane/async_questions/state_tests.rs:623 *)
let named_choices_share_selection_while_other_keeps_its_inline_cursor () =
  scenario
    [ Check "crate::terminal_palette::with_test_default_colors( \
      crate::terminal_probe::DefaultColors { fg: (30, 30, 30), bg: (255, \
      255, 255), }, || { let mut editor = editor(); let buffer = \
      render_editor(&editor, 40, 16); let cursor = editor.cursor_p ..." ]

(* src/bottom_pane/async_questions/state_tests.rs:674 *)
let resolving_another_question_preserves_the_displayed_choice () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.navigate( true);";
      Act "render_editor(&editor, 40, 12);";
      Setup "let first_id = editor.state.pending[0].question_id.clone();";
      Check "assert!(!editor.resolve_answers(&[first_id]));";
      Act "editor.go_next_or_submit();";
      Check "assert!(editor.submission.is_some());" ]

(* src/bottom_pane/async_questions/state_tests.rs:685 *)
let answered_questions_do_not_reopen_when_history_precedes_local_drafts () =
  scenario
    [ Setup "let mut original = editor();";
      Setup "let saved = original.capture();";
      Act "original.resolve_answers(&[\"unknown\".into()]);";
      Check "assert_eq!(original.state.pending, saved.pending);";
      Setup "let mut restored = editor();";
      Act "restored.state = QuestionState::default();";
      Act "restored.resolve_answers(&[r#\"[\"request_user_input_async\",\"message\",0]\"#.into()]);";
      Act "restored.append( \"message\", &[ question(\"First\", None), \
      question(\"Second\", None), ], );";
      Check "assert_eq!(restored.unanswered_count(), 1);";
      Act "restored.restore(saved);";
      Check "assert_eq!(restored.state.pending, original.state.pending[1..]);";
      Act "restored.resolve_answers(&[\"message\".into()]);";
      Check "assert_eq!(restored.unanswered_count(), 0);";
      Check "assert!(restored.composer.is_empty());" ]

(* src/bottom_pane/async_questions/state_tests.rs:710 *)
let oversized_question_ids_keep_questions_answerable_without_echoing_the_id () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.clear_pending();";
      Act "editor.append(&\"x\".repeat(1024), &[question(\"Question\", \
      None)]);";
      Check "assert_eq!(editor.unanswered_count(), 1);";
      Act "editor.set_expanded( true);";
      Act "editor.handle_paste(\"Answer\".into());";
      Act "editor.append(\"skip\", &[question(\"Skip?\", None)]);";
      Setup "let submitted = editor.state.pending[0].question_id.clone();";
      Setup "let skipped = editor.state.pending[1].question_id.clone();";
      Act "editor.go_next_or_submit();";
      Act "render_editor(&editor, 80, 12);";
      Act "editor.skip();";
      Setup "let submission = editor.submission.expect(\"submitted answer\");";
      Check "assert_eq!(submission.question_ids, [submitted, skipped]);";
      Check "assert_eq!(submission.text, \"> Question\\n\\nAnswer\");" ]

(* src/bottom_pane/async_questions/state_tests.rs:729 *)
let scrolling_an_oversized_choice_preserves_selection_and_requires_reading_every_line () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.state.pending.remove( 0);";
      Act "editor.state.pending[0].question.options = Some(vec![ \"Preceding \
      choice\".into(), format!(\"Line 1.\\n\\n{}End of choice.\", \
      \"More.\\n\\n\".repeat(12)), \"Second choice\".into(), ]);";
      Act "editor.select_option( 1);";
      Setup "let mut buffer = render_editor(&editor, 40, 12);";
      Setup "let area = buffer.area;";
      Act "for _ in 0..2 { editor.handle_key_event(KeyCode::PageDown.into()); \
      } editor.render(area, &mut buffer);";
      Act "editor.go_next_or_submit();";
      Check "assert!(editor.submission.is_none());";
      Act "for _ in 0..2 { editor.handle_key_event(KeyCode::PageUp.into()); } \
      editor.render(area, &mut buffer);";
      Act "editor.handle_key_event(KeyCode::PageDown.into());";
      Act "editor.render(area, &mut buffer);";
      Check "assert!(!buffer_text(&buffer).contains(\"Line 1.\"));";
      Act "page_to(&mut editor, &mut buffer, \"End of choice.\");";
      Check "assert_eq!(editor.selected_option_index(), Some(1));";
      Check "for _ in 0..12 { if buffer_text(&buffer).contains(\"Line 1.\") { \
      break; } editor.handle_key_event(KeyCode::PageUp.into()); \
      editor.render(area, &mut buffer); } \
      assert!(buffer_text(&buffer).contains(\"Line 1.\"));";
      Act "render_editor(&editor, 40, 13);";
      Act "editor.go_next_or_submit();";
      Check "assert!(editor.submission.take().is_some());";
      Act "editor.select_option(editor.options().len());";
      Act "editor.handle_paste(\"My answer\".into());";
      Act "editor.render(area, &mut buffer);";
      Act "editor.handle_key_event(KeyCode::PageUp.into());";
      Act "editor.render(area, &mut buffer);";
      Check "assert!(buffer_text(&buffer).contains(\"My answer\"));";
      Check "assert!(editor.cursor_pos(area).is_some());" ]

(* src/bottom_pane/async_questions/state_tests.rs:781 *)
let paging_waits_for_the_current_choice_to_be_rendered () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.state.pending.remove( 0);";
      Act "editor.state.pending[0].question.options = Some(vec![ \"First \
      choice\".into(), \"Oversized choice.\\n\\n\".repeat(20), \"Third \
      choice\".into(), ]);";
      Setup "let mut buffer = render_editor(&editor, 40, 12);";
      Act "editor.handle_key_event(KeyCode::Down.into());";
      Act "editor.handle_key_event(KeyCode::PageDown.into());";
      Check "assert_eq!(editor.selected_option_index(), Some(1));";
      Act "editor.render(buffer.area, &mut buffer);";
      Act "editor.handle_key_event(KeyCode::PageDown.into());";
      Check "assert_eq!(editor.selected_option_index(), Some(1));" ]

(* src/bottom_pane/async_questions/state_tests.rs:799 *)
let leaving_a_clipped_choice_cannot_submit_it_or_the_previous_choice () =
  scenario
    [ Check "for key in [KeyCode::Down, KeyCode::Char('2')] { let mut editor = \
      editor(); editor.state.pending[0].question.options = \
      Some(vec![\"Stable\".into(), \"Canary \".repeat( 60)]); \
      editor.select_option( 0); editor.set_expanded( true); render_edito \
      ..." ]

(* src/bottom_pane/async_questions/state_tests.rs:820 *)
let empty_paste_does_not_queue_another_answer () =
  scenario
    [ Setup "let mut editor = editor();";
      Act "editor.append(\"last\", &[question(\"Last?\", None)]);";
      Act "editor.set_expanded( true);";
      Act "editor.handle_paste(\"first\".into());";
      Act "editor.confirm_answer( true);";
      Check "assert!(editor.navigate( false));";
      Act "editor .composer .set_text_content(String::new(), vec![], vec![]);";
      Act "editor.handle_paste(\" \".repeat( 5000));";
      Check "assert!(editor.navigate( true));";
      Act "editor.handle_paste(\"Linux\".into());";
      Act "editor.go_next_or_submit();";
      Setup "let panel = buffer_text(&render_editor( &editor, 80, 18, ));";
      Check "assert!(panel.contains(\"skip and send\"), \"{panel}\");";
      Act "editor.skip();";
      Setup "let reply = editor.submission.unwrap();";
      Check "assert!(!reply.queued);";
      Check "assert_eq!( \
      crate::async_question_reply::display_text(&reply.text).unwrap(), \
      \"> Second\\n\\nLinux\" );" ]

let all_scenarios =
  [ completed_requests_keep_large_pastes_and_confirmed_choices_but_drop_untouched_requests ();
    replay_preserves_drafts_and_does_not_reopen_handled_questions ();
    arrival_preserves_vim_undo_and_navigation_flushes_buffered_input ();
    long_prompt_keeps_the_active_input_visible ();
    wrapped_question_url_keeps_its_complete_destination ();
    markdown_question_preserves_formatting_and_link_destinations ();
    selected_other_renders_as_a_dim_placeholder ();
    page_to ();
    buffer_text ();
    question_choice_remaps_paging_and_inline_feedback ();
    question_inline_history_search ();
    question_other_remains_visible_at_nine_columns_and_distinguishes_named_other ();
    horizontally_clipped_choice_cannot_be_submitted ();
    question_options_reserve_wrapped_height_at_the_width_boundary ();
    question_other_excludes_clipped_options_at_the_width_boundary ();
    question_wrapped_options_and_other_share_the_text_indent ();
    question_wrapped_other_shares_the_text_indent ();
    render_editor ();
    existing_cross_context_keymaps_load_without_misleading_submit_hints ();
    question_navigation_resets_history_recall ();
    named_choices_share_selection_while_other_keeps_its_inline_cursor ();
    resolving_another_question_preserves_the_displayed_choice ();
    answered_questions_do_not_reopen_when_history_precedes_local_drafts ();
    oversized_question_ids_keep_questions_answerable_without_echoing_the_id ();
    scrolling_an_oversized_choice_preserves_selection_and_requires_reading_every_line ();
    paging_waits_for_the_current_choice_to_be_rendered ();
    leaving_a_clipped_choice_cannot_submit_it_or_the_previous_choice ();
    empty_paste_does_not_queue_another_answer () ]

(* ---- executable semantic pins ---- *)
(* Async-question text truncation by graphemes
   (state_tests.rs). *)
let async_question_state_pin =
  let module Q = Codex_async_question_state in
  Q.truncate_text "hello world" 5 = "he..."
  && Q.truncate_text "hello" 10 = "hello"
  && Q.trim "  hi\t" = "hi"
