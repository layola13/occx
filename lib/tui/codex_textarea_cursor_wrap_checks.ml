(* Textarea cursor/wrap checks: body transcription.
   Upstream: bottom_pane cluster (textarea.rs declarations 54-106)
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

(* ---- src/bottom_pane/textarea.rs ---- *)

(* src/bottom_pane/textarea.rs:3638 *)
let yank_restores_last_kill () =
  scenario
    [ Setup "let mut t = ta_with(\"hello\");";
      Act "t.set_cursor( 0);";
      Act "t.kill_to_end_of_line();";
      Check "assert_eq!(t.text(), \"\");";
      Check "assert_eq!(t.cursor(), 0);";
      Act "t.yank_snapshot(&t.register_snapshot());";
      Check "assert_eq!(t.text(), \"hello\");";
      Check "assert_eq!(t.cursor(), 5);";
      Setup "let mut t = ta_with(\"hello world\");";
      Act "t.set_cursor(t.text().len());";
      Act "t.delete_backward_word();";
      Check "assert_eq!(t.text(), \"hello \");";
      Check "assert_eq!(t.cursor(), 6);";
      Act "t.yank_snapshot(&t.register_snapshot());";
      Check "assert_eq!(t.text(), \"hello world\");";
      Check "assert_eq!(t.cursor(), 11);";
      Setup "let mut t = ta_with(\"hello\");";
      Act "t.set_cursor( 5);";
      Act "t.kill_to_beginning_of_line();";
      Check "assert_eq!(t.text(), \"\");";
      Check "assert_eq!(t.cursor(), 0);";
      Act "t.yank_snapshot(&t.register_snapshot());";
      Check "assert_eq!(t.text(), \"hello\");";
      Check "assert_eq!(t.cursor(), 5);" ]

(* src/bottom_pane/textarea.rs:3671 *)
let kill_buffer_persists_across_set_text () =
  scenario
    [ Setup "let mut t = ta_with(\"restore me\");";
      Act "t.set_cursor( 0);";
      Act "t.kill_to_end_of_line();";
      Check "assert!(t.text().is_empty());";
      Act "t.set_text_clearing_elements(\"/diff\");";
      Act "t.set_text_clearing_elements(\"\");";
      Act "t.yank_snapshot(&t.register_snapshot());";
      Check "assert_eq!(t.text(), \"restore me\");";
      Check "assert_eq!(t.cursor(), \"restore me\".len());" ]

(* src/bottom_pane/textarea.rs:3686 *)
let cursor_left_and_right_handle_graphemes () =
  scenario
    [ Setup "let mut t = ta_with(\"a👍b\");";
      Act "t.set_cursor(t.text().len());";
      Act "t.move_cursor_left();";
      Setup "let after_first_left = t.cursor();";
      Act "t.move_cursor_left();";
      Setup "let after_second_left = t.cursor();";
      Act "t.move_cursor_left();";
      Setup "let after_third_left = t.cursor();";
      Check "assert!(after_first_left < t.text().len());";
      Check "assert!(after_second_left < after_first_left);";
      Check "assert!(after_third_left < after_second_left);";
      Act "t.move_cursor_right();";
      Act "t.move_cursor_right();";
      Act "t.move_cursor_right();";
      Check "assert_eq!(t.cursor(), t.text().len());" ]

(* src/bottom_pane/textarea.rs:3709 *)
let control_b_and_f_move_cursor () =
  scenario
    [ Setup "let mut t = ta_with(\"abcd\");";
      Act "t.set_cursor( 1);";
      Act "t.input(KeyEvent::new(KeyCode::Char('f'), KeyModifiers::CONTROL));";
      Check "assert_eq!(t.cursor(), 2);";
      Act "t.input(KeyEvent::new(KeyCode::Char('b'), KeyModifiers::CONTROL));";
      Check "assert_eq!(t.cursor(), 1);" ]

(* src/bottom_pane/textarea.rs:3721 *)
let control_b_f_fallback_control_chars_move_cursor () =
  scenario
    [ Setup "let mut t = ta_with(\"abcd\");";
      Act "t.set_cursor( 2);";
      Act "t.input(KeyEvent::new(KeyCode::Char('\\u{0002}'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(t.cursor(), 1);";
      Act "t.input(KeyEvent::new(KeyCode::Char('\\u{0006}'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(t.cursor(), 2);" ]

(* src/bottom_pane/textarea.rs:3736 *)
let c0_line_feed_inserts_newline_through_insert_newline_keymap () =
  scenario
    [ Setup "let mut t = ta_with(\"ab\");";
      Act "t.set_cursor( 1);";
      Act "t.input(KeyEvent::new(KeyCode::Char('\\u{000a}'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"a\\nb\");";
      Check "assert_eq!(t.cursor(), 2);" ]

(* src/bottom_pane/textarea.rs:3747 *)
let c0_control_chars_respect_unbound_editor_movement () =
  scenario
    [ Setup "let mut t = ta_with(\"a\\nb\");";
      Act "t.set_cursor( 2);";
      Setup "let mut keymap = RuntimeKeymap::defaults().editor.clone();";
      Act "Arc::make_mut(&mut keymap).move_up.clear();";
      Act "t.input_with_keymap( \
      KeyEvent::new(KeyCode::Char('\\u{0010}'), KeyModifiers::NONE), \
      &keymap, );";
      Check "assert_eq!(t.cursor(), 2);" ]

(* src/bottom_pane/textarea.rs:3762 *)
let c0_control_chars_respect_remapped_editor_movement () =
  scenario
    [ Setup "let mut t = ta_with(\"a\\nb\");";
      Act "t.set_cursor( 0);";
      Setup "let mut keymap = RuntimeKeymap::defaults().editor.clone();";
      Act "Arc::make_mut(&mut keymap).move_up.clear();";
      Act "Arc::make_mut(&mut keymap).move_down = \
      vec![crate::key_hint::ctrl(KeyCode::Char('p'))];";
      Act "t.input_with_keymap( \
      KeyEvent::new(KeyCode::Char('\\u{0010}'), KeyModifiers::NONE), \
      &keymap, );";
      Check "assert_eq!(t.cursor(), 2);" ]

(* src/bottom_pane/textarea.rs:3778 *)
let delete_backward_word_alt_keys () =
  scenario
    [ Setup "let mut t = ta_with(\"hello world\");";
      Act "t.set_cursor(t.text().len());";
      Act "t.input(KeyEvent::new( KeyCode::Char('h'), \
      KeyModifiers::CONTROL | KeyModifiers::ALT, ));";
      Check "assert_eq!(t.text(), \"hello \");";
      Check "assert_eq!(t.cursor(), 6);";
      Setup "let mut t = ta_with(\"hello world\");";
      Act "t.set_cursor(t.text().len());";
      Act "t.input(KeyEvent::new(KeyCode::Backspace, KeyModifiers::ALT));";
      Check "assert_eq!(t.text(), \"hello \");";
      Check "assert_eq!(t.cursor(), 6);" ]

(* src/bottom_pane/textarea.rs:3798 *)
let shift_backspace_and_shift_delete_keep_grapheme_delete_behavior () =
  scenario
    [ Setup "let mut t = ta_with(\"abc\");";
      Act "t.set_cursor( 2);";
      Act "t.input(KeyEvent::new(KeyCode::Backspace, KeyModifiers::SHIFT));";
      Check "assert_eq!(t.text(), \"ac\");";
      Check "assert_eq!(t.cursor(), 1);";
      Setup "let mut t = ta_with(\"abc\");";
      Act "t.set_cursor( 1);";
      Act "t.input(KeyEvent::new(KeyCode::Delete, KeyModifiers::SHIFT));";
      Check "assert_eq!(t.text(), \"ac\");";
      Check "assert_eq!(t.cursor(), 1);" ]

(* src/bottom_pane/textarea.rs:3815 *)
let control_backspace_variants_delete_backward_word () =
  scenario
    [ Act "for modifiers in [ KeyModifiers::CONTROL, \
      KeyModifiers::CONTROL | KeyModifiers::SHIFT, ] { let mut t = \
      ta_with(\"hello world\");";
      Act "t.set_cursor(t.text().len());";
      Act "t.input(KeyEvent::new(KeyCode::Backspace, modifiers));";
      Check "assert_eq!(t.text(), \"hello \");";
      Check "assert_eq!(t.cursor(), 6);";
      Act "}" ]

(* src/bottom_pane/textarea.rs:3830 *)
let control_delete_variants_delete_forward_word () =
  scenario
    [ Act "for modifiers in [ KeyModifiers::CONTROL, \
      KeyModifiers::CONTROL | KeyModifiers::SHIFT, ] { let mut t = \
      ta_with(\"hello world\");";
      Act "t.set_cursor( 0);";
      Act "t.input(KeyEvent::new(KeyCode::Delete, modifiers));";
      Check "assert_eq!(t.text(), \" world\");";
      Check "assert_eq!(t.cursor(), 0);";
      Act "}" ]

(* src/bottom_pane/textarea.rs:3845 *)
let delete_backward_word_handles_narrow_no_break_space () =
  scenario
    [ Setup "let mut t = ta_with(\"32\\u{202F}AM\");";
      Act "t.set_cursor(t.text().len());";
      Act "t.input(KeyEvent::new(KeyCode::Backspace, KeyModifiers::ALT));";
      Act "pretty_assertions::assert_eq!(t.text(), \"32\\u{202F}\");";
      Act "pretty_assertions::assert_eq!(t.cursor(), t.text().len());" ]

(* src/bottom_pane/textarea.rs:3854 *)
let delete_forward_word_with_without_alt_modifier () =
  scenario
    [ Setup "let mut t = ta_with(\"hello world\");";
      Act "t.set_cursor( 0);";
      Act "t.input(KeyEvent::new(KeyCode::Delete, KeyModifiers::ALT));";
      Check "assert_eq!(t.text(), \" world\");";
      Check "assert_eq!(t.cursor(), 0);";
      Setup "let mut t = ta_with(\"hello\");";
      Act "t.set_cursor( 0);";
      Act "t.input(KeyEvent::new(KeyCode::Delete, KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"ello\");";
      Check "assert_eq!(t.cursor(), 0);" ]

(* src/bottom_pane/textarea.rs:3869 *)
let delete_forward_word_alt_d () =
  scenario
    [ Setup "let mut t = ta_with(\"hello world\");";
      Act "t.set_cursor( 6);";
      Act "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::ALT));";
      Act "pretty_assertions::assert_eq!(t.text(), \"hello \");";
      Act "pretty_assertions::assert_eq!(t.cursor(), 6);" ]

(* src/bottom_pane/textarea.rs:3878 *)
let control_h_backspace () =
  scenario
    [ Setup "let mut t = ta_with(\"12345\");";
      Act "t.set_cursor( 3);";
      Act "t.input(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::CONTROL));";
      Check "assert_eq!(t.text(), \"1245\");";
      Check "assert_eq!(t.cursor(), 2);";
      Act "t.set_cursor( 0);";
      Act "t.input(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::CONTROL));";
      Check "assert_eq!(t.text(), \"1245\");";
      Check "assert_eq!(t.cursor(), 0);";
      Act "t.set_cursor(t.text().len());";
      Act "t.input(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::CONTROL));";
      Check "assert_eq!(t.text(), \"124\");";
      Check "assert_eq!(t.cursor(), 3);" ]

(* src/bottom_pane/textarea.rs:3901 *)
let altgr_ctrl_alt_char_inserts_literal () =
  scenario
    [ Setup "let mut t = ta_with(\"\");";
      Act "t.input(KeyEvent::new( KeyCode::Char('c'), \
      KeyModifiers::CONTROL | KeyModifiers::ALT, ));";
      Check "assert_eq!(t.text(), \"c\");";
      Check "assert_eq!(t.cursor(), 1);" ]

(* src/bottom_pane/textarea.rs:3912 *)
let cursor_vertical_movement_across_lines_and_bounds () =
  scenario
    [ Setup "let mut t = ta_with(\"short\\nloooooooooong\\nmid\");";
      Setup "let second_line_start = 6;";
      Act "t.set_cursor(second_line_start + 5);";
      Act "t.move_cursor_up();";
      Check "assert_eq!(t.cursor(), 5);";
      Act "t.move_cursor_up();";
      Check "assert_eq!(t.cursor(), 0);";
      Act "t.move_cursor_down();";
      Setup "let pos_after_down = t.cursor();";
      Check "assert!(pos_after_down >= second_line_start);";
      Act "t.move_cursor_down();";
      Setup "let third_line_start = t.text().find(\"mid\").unwrap();";
      Setup "let third_line_end = third_line_start + 3;";
      Check "assert!(t.cursor() >= third_line_start && t.cursor() <= \
      third_line_end);";
      Act "t.move_cursor_down();";
      Check "assert_eq!(t.cursor(), t.text().len());" ]

(* src/bottom_pane/textarea.rs:3944 *)
let home_end_and_emacs_style_home_end () =
  scenario
    [ Setup "let mut t = ta_with(\"one\\ntwo\\nthree\");";
      Setup "let second_line_start = t.text().find(\"two\").unwrap();";
      Act "t.set_cursor(second_line_start + 1);";
      Act "t.move_cursor_to_beginning_of_line( false);";
      Check "assert_eq!(t.cursor(), second_line_start);";
      Act "t.move_cursor_to_beginning_of_line( true);";
      Check "assert_eq!(t.cursor(), 0);";
      Act "t.move_cursor_to_end_of_line( false);";
      Check "assert_eq!(t.cursor(), 3);";
      Act "t.move_cursor_to_end_of_line( true);";
      Setup "let end_second_nl = t.text().find(\"\\nthree\").unwrap();";
      Check "assert_eq!(t.cursor(), end_second_nl);" ]

(* src/bottom_pane/textarea.rs:3969 *)
let end_of_line_or_down_at_end_of_text () =
  scenario
    [ Setup "let mut t = ta_with(\"one\\ntwo\");";
      Act "t.set_cursor(t.text().len());";
      Act "t.move_cursor_to_end_of_line( true);";
      Check "assert_eq!(t.cursor(), t.text().len());";
      Setup "let eol_first_line = 3;";
      Act "t.set_cursor(eol_first_line);";
      Act "t.move_cursor_to_end_of_line( true);";
      Check "assert_eq!(t.cursor(), t.text().len());" ]

(* src/bottom_pane/textarea.rs:3985 *)
let word_navigation_helpers () =
  scenario
    [ Setup "let t = ta_with(\" alpha beta gamma\");";
      Setup "let mut t = t;";
      Setup "let after_alpha = t.text().find(\"alpha\").unwrap() + \
      \"alpha\".len();";
      Act "t.set_cursor(after_alpha);";
      Check "assert_eq!(t.beginning_of_previous_word(), 2);";
      Setup "let beta_start = t.text().find(\"beta\").unwrap();";
      Act "t.set_cursor(beta_start);";
      Check "assert_eq!(t.end_of_next_word(), beta_start + \"beta\".len());";
      Act "t.set_cursor(t.text().len());";
      Check "assert_eq!(t.end_of_next_word(), t.text().len());" ]

(* src/bottom_pane/textarea.rs:4004 *)
let word_navigation_cjk_each_char_is_boundary () =
  scenario
    [ Setup "let text = \"你好世界\";";
      Setup "let mut t = ta_with(text);";
      Act "t.set_cursor( text.len());";
      Check "assert_eq!(t.beginning_of_previous_word(), 9);";
      Act "t.set_cursor( 9);";
      Check "assert_eq!(t.beginning_of_previous_word(), 6);";
      Act "t.set_cursor( 6);";
      Check "assert_eq!(t.beginning_of_previous_word(), 3);";
      Act "t.set_cursor( 3);";
      Check "assert_eq!(t.beginning_of_previous_word(), 0);" ]

(* src/bottom_pane/textarea.rs:4022 *)
let word_navigation_cjk_forward () =
  scenario
    [ Setup "let text = \"你好世界\";";
      Setup "let mut t = ta_with(text);";
      Act "t.set_cursor( 0);";
      Check "assert_eq!(t.end_of_next_word(), 3);";
      Act "t.set_cursor( 3);";
      Check "assert_eq!(t.end_of_next_word(), 6);";
      Act "t.set_cursor( 6);";
      Check "assert_eq!(t.end_of_next_word(), 9);";
      Act "t.set_cursor( 9);";
      Check "assert_eq!(t.end_of_next_word(), 12);" ]

(* src/bottom_pane/textarea.rs:4040 *)
let word_navigation_mixed_ascii_cjk () =
  scenario
    [ Setup "let text = \"hello你好\";";
      Setup "let mut t = ta_with(text);";
      Act "t.set_cursor( 0);";
      Check "assert_eq!(t.end_of_next_word(), 5);";
      Act "t.set_cursor( 5);";
      Check "assert_eq!(t.end_of_next_word(), 8);";
      Act "t.set_cursor( text.len());";
      Check "assert_eq!(t.beginning_of_previous_word(), 8);";
      Act "t.set_cursor( 8);";
      Check "assert_eq!(t.beginning_of_previous_word(), 5);";
      Act "t.set_cursor( 5);";
      Check "assert_eq!(t.beginning_of_previous_word(), 0);" ]

(* src/bottom_pane/textarea.rs:4061 *)
let word_navigation_preserves_separator_breaks_within_unicode_segments () =
  scenario
    [ Setup "let mut t = ta_with(\"can't 32.3 foo.bar\");";
      Act "t.set_cursor( 5);";
      Check "assert_eq!(t.beginning_of_previous_word(), 4);";
      Act "t.set_cursor( 4);";
      Check "assert_eq!(t.beginning_of_previous_word(), 3);";
      Act "t.set_cursor( 10);";
      Check "assert_eq!(t.beginning_of_previous_word(), 9);";
      Act "t.set_cursor( 18);";
      Check "assert_eq!(t.beginning_of_previous_word(), 15);" ]

(* src/bottom_pane/textarea.rs:4078 *)
let wrapping_and_cursor_positions () =
  scenario
    [ Setup "let mut t = ta_with(\"hello world here\");";
      Setup "let area = Rect::new(0, 0, 6, 10);";
      Check "assert!(t.desired_height(area.width) >= 3);";
      Setup "let world_start = t.text().find(\"world\").unwrap();";
      Act "t.set_cursor(world_start + 3);";
      Setup "let (_x, y) = t.cursor_pos(area).unwrap();";
      Check "assert_eq!(y, 1);";
      Setup "let mut state = TextAreaState::default();";
      Setup "let small_area = Rect::new(0, 0, 6, 1);";
      Setup "let (_x, y) = t.cursor_pos_with_state(small_area, \
      state).unwrap();";
      Check "assert_eq!(y, 0);";
      Setup "let mut buf = Buffer::empty(small_area);";
      Act "ratatui::widgets::StatefulWidgetRef::render_ref(&(&t), \
      small_area, &mut buf, &mut state);";
      Setup "let effective_lines = t.desired_height(small_area.width);";
      Check "assert!(state.scroll < usize::from(effective_lines));" ]

(* src/bottom_pane/textarea.rs:4106 *)
let cursor_wraps_after_filling_the_final_line () =
  scenario
    [ Act "for text in [\"abad\", \"界界\", \"abｶﾞ\"] { let mut t = \
      ta_with(text);";
      Act "t.set_cursor(t.text().len());";
      Setup "let area = Rect::new(2, 3, 4, 2);";
      Check "assert_eq!(t.desired_height(area.width), 2);";
      Check "assert_eq!(t.cursor_pos(area), Some((2, 4)));";
      Act "}" ]

(* src/bottom_pane/textarea.rs:4118 *)
let full_non_final_lines_reserve_visible_cursor_rows () =
  scenario
    [ Act "for text in [\"abad\\nef\", \"界界\\nef\", \"abｶﾞ\\nef\"] { let mut \
      t = ta_with(text);";
      Setup "let area = Rect::new(0, 0, 4, 3);";
      Setup "let newline = text.find('\\n').unwrap();";
      Check "assert_eq!(t.desired_height(area.width), 3);";
      Act "t.set_cursor(newline);";
      Check "assert_eq!(t.cursor_pos(area), Some((0, 1)));";
      Act "t.set_cursor(newline + 1);";
      Check "assert_eq!(t.cursor_pos(area), Some((0, 2)));";
      Act "}" ]

(* src/bottom_pane/textarea.rs:4135 *)
let full_non_final_line_cursor_snapshot () =
  scenario
    [ Setup "let mut t = ta_with(\"abad\\nef\");";
      Act "t.set_cursor( 4);";
      Setup "let area = Rect::new(0, 0, 4, 3);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(area.wid \
      th, area.height)).unwrap();";
      Setup "let mut state = TextAreaState::default();";
      Act "terminal .draw(|frame| { \
      StatefulWidgetRef::render_ref(&(&t), frame.area(), \
      frame.buffer_mut(), &mut state); }) .unwrap();";
      Snapshot "insta::assert_snapshot!( \
      \"textarea_full_non_final_line_has_a_visible_cursor_row\", \
      format!(\"cursor: {:?}\\n{}\", t.cursor_pos(area), \
      terminal.backend()) );" ]

(* src/bottom_pane/textarea.rs:4154 *)
let trailing_spaces_wrap_without_letting_the_cursor_escape () =
  scenario
    [ Setup "let mut t = ta_with(\"abad \");";
      Act "t.set_cursor(t.text().len());";
      Setup "let area = Rect::new(0, 0, 5, 3);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(area.wid \
      th, area.height)).unwrap();";
      Setup "let mut state = TextAreaState::default();";
      Act "terminal .draw(|frame| { \
      StatefulWidgetRef::render_ref(&(&t), frame.area(), \
      frame.buffer_mut(), &mut state); }) .unwrap();";
      Check "assert_eq!(t.desired_height(area.width), 3);";
      Snapshot "insta::assert_snapshot!( \
      \"textarea_trailing_spaces_wrap_without_cursor_overflow\", \
      format!(\"cursor: {:?}\\n{}\", t.cursor_pos(area), \
      terminal.backend()) );" ]

(* src/bottom_pane/textarea.rs:4174 *)
let separator_after_full_line_hangs_before_following_text () =
  scenario
    [ Setup "let mut t = ta_with(\"abad a\");";
      Act "t.set_cursor(t.text().len());";
      Setup "let area = Rect::new(0, 0, 4, 2);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(area.wid \
      th, area.height)).unwrap();";
      Setup "let mut state = TextAreaState::default();";
      Act "terminal .draw(|frame| { \
      StatefulWidgetRef::render_ref(&(&t), frame.area(), \
      frame.buffer_mut(), &mut state); }) .unwrap();";
      Check "assert_eq!(t.desired_height(area.width), 2);";
      Check "assert_eq!(t.cursor_pos(area), Some((1, 1)));";
      Snapshot "insta::assert_snapshot!( \
      \"textarea_separator_after_full_line_hangs_before_following_text\" \
      , format!(\"cursor: {:?}\\n{}\", t.cursor_pos(area), \
      terminal.backend()) );";
      Act "for text in [\"界界 a\", \"abｶﾞ a\", \"abad\\ta\"] { let mut t = \
      ta_with(text);";
      Act "t.set_cursor(t.text().len());";
      Check "assert_eq!(t.desired_height(area.width), 2);";
      Check "assert_eq!(t.cursor_pos(area), Some((1, 1)));";
      Act "}" ]

(* src/bottom_pane/textarea.rs:4203 *)
let breakable_unicode_space_hangs_before_following_text () =
  scenario
    [ Setup "let mut t = ta_with(\"abad\\u{3000}abcde\");";
      Act "t.set_cursor(t.text().len());";
      Setup "let area = Rect::new(0, 0, 4, 3);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(area.wid \
      th, area.height)).unwrap();";
      Setup "let mut state = TextAreaState::default();";
      Act "terminal .draw(|frame| { \
      StatefulWidgetRef::render_ref(&(&t), frame.area(), \
      frame.buffer_mut(), &mut state); }) .unwrap();";
      Check "assert_eq!(t.desired_height(area.width), 3);";
      Check "assert_eq!(t.cursor_pos(area), Some((1, 2)));";
      Snapshot "insta::assert_snapshot!( \
      \"textarea_breakable_unicode_space_hangs_before_following_text\", \
      format!(\"cursor: {:?}\\n{}\", t.cursor_pos(area), \
      terminal.backend()) );" ]

(* src/bottom_pane/textarea.rs:4224 *)
let leading_space_reflows_across_following_wrapped_fragments () =
  scenario
    [ Setup "let mut t = ta_with(\"abad abcde wxyz\");";
      Setup "let area = Rect::new(0, 0, 4, 5);";
      Check "assert_eq!(t.desired_height(area.width), 5);";
      Act "for (cursor, expected) in [(11, (0, 3)), (14, (3, 3)), \
      (15, (0, 4))] { t.set_cursor(cursor);";
      Check "assert_eq!(t.cursor_pos(area), Some(expected));";
      Act "} let mut t = ta_with(\"abad abcde xy zz\");";
      Setup "let area = Rect::new(0, 0, 4, 4);";
      Check "assert_eq!(t.desired_height(area.width), 4);";
      Act "for (cursor, expected) in [ (4, (0, 1)), (5, (0, 1)), (8, \
      (3, 1)), (9, (0, 2)), (10, (1, 2)), (11, (2, 2)), (12, (3, 2)), \
      (13, (0, 3)), (14, (0, 3)), (16, (2, 3)), ] { \
      t.set_cursor(cursor);";
      Check "assert_eq!(t.cursor_pos(area), Some(expected));";
      Act "} let mut terminal = \
      Terminal::new(TestBackend::new(area.width, \
      area.height)).unwrap();";
      Setup "let mut state = TextAreaState::default();";
      Act "terminal .draw(|frame| { \
      StatefulWidgetRef::render_ref(&(&t), frame.area(), \
      frame.buffer_mut(), &mut state); }) .unwrap();";
      Snapshot "insta::assert_snapshot!( \
      \"textarea_leading_space_reflows_across_following_wrapped_fragmen \
      ts\", format!(\"cursor: {:?}\\n{}\", t.cursor_pos(area), \
      terminal.backend()) );" ]

(* src/bottom_pane/textarea.rs:4267 *)
let reflow_keeps_fitting_remainder_on_current_row () =
  scenario
    [ Act "for (text, width, expected_height, expected_cursor) in [ \
      (\" -\", 1, 4, (0, 3)), (\"p a b\", 3, 3, (0, 2)), (\"p a b\", 5, 2, \
      (3, 1)), (\" aaaa a \", 3, 4, (1, 3)), ] { let mut t = \
      ta_with(text);";
      Act "t.set_cursor(t.text().len());";
      Setup "let area = Rect::new(0, 0, width, expected_height);";
      Check "assert_eq!(t.desired_height(area.width), expected_height);";
      Check "assert_eq!(t.cursor_pos(area), Some(expected_cursor));";
      Act "for range in t.wrapped_lines(width).iter() { assert!( \
      display_width(text[range.start..range.end - \
      1].trim_end_matches(' ')) <= usize::from(width) );";
      Act "} } let mut t = ta_with(\"p a b\");";
      Act "t.set_cursor(t.text().len());";
      Setup "let area = Rect::new(0, 0, 5, 2);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(area.wid \
      th, area.height)).unwrap();";
      Setup "let mut state = TextAreaState::default();";
      Act "terminal .draw(|frame| { \
      StatefulWidgetRef::render_ref(&(&t), frame.area(), \
      frame.buffer_mut(), &mut state); }) .unwrap();";
      Snapshot "insta::assert_snapshot!( \
      \"textarea_reflow_keeps_fitting_remainder_on_current_row\", \
      format!(\"cursor: {:?}\\n{}\", t.cursor_pos(area), \
      terminal.backend()) );" ]

(* src/bottom_pane/textarea.rs:4306 *)
let reflow_preserves_hyphenated_word_breakpoint_when_rendering () =
  scenario
    [ Setup "let mut t = ta_with(\"a foo-barbaz\");";
      Act "t.set_cursor(t.text().len());";
      Setup "let area = Rect::new(0, 0, 10, 2);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(area.wid \
      th, area.height)).unwrap();";
      Setup "let mut state = TextAreaState::default();";
      Act "terminal .draw(|frame| { \
      StatefulWidgetRef::render_ref(&(&t), frame.area(), \
      frame.buffer_mut(), &mut state); }) .unwrap();";
      Snapshot "insta::assert_snapshot!( \
      \"textarea_reflow_preserves_hyphenated_word_breakpoint\", \
      format!(\"cursor: {:?}\\n{}\", t.cursor_pos(area), \
      terminal.backend()) );" ]

(* src/bottom_pane/textarea.rs:4325 *)
let space_runs_hang_before_later_text () =
  scenario
    [ Setup "let mut t = ta_with(\"abad next\");";
      Setup "let area = Rect::new(0, 0, 4, 3);";
      Check "assert_eq!(t.desired_height(area.width), 3);";
      Act "for cursor in 4..=9 { t.set_cursor(cursor);";
      Check "assert_eq!(t.cursor_pos(area), Some((0, 1)));";
      Act "}" ]

(* src/bottom_pane/textarea.rs:4338 *)
let full_final_line_scrolls_to_its_visible_cursor_row () =
  scenario
    [ Setup "let mut t = ta_with(\"abcdefgh\");";
      Act "t.set_cursor(t.text().len());";
      Setup "let area = Rect::new(0, 0, 4, 2);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(area.wid \
      th, area.height)).unwrap();";
      Setup "let mut state = TextAreaState::default();";
      Act "terminal .draw(|frame| { \
      StatefulWidgetRef::render_ref(&(&t), frame.area(), \
      frame.buffer_mut(), &mut state); }) .unwrap();";
      Check "assert_eq!(t.desired_height(area.width), 3);";
      Snapshot "insta::assert_snapshot!( \
      \"textarea_full_final_line_scrolls_to_visible_cursor_row\", \
      format!( \"scroll: {}\\ncursor: {:?}\\n{}\", state.scroll, \
      t.cursor_pos_with_state(area, state), terminal.backend() ) );" ]

(* src/bottom_pane/textarea.rs:4363 *)
let text_rendering_does_not_overwrite_cells_outside_the_textarea () =
  scenario
    [ Setup "let t = ta_with(\"abad next\");";
      Setup "let area = Rect::new(0, 0, 4, 3);";
      Setup "let mut state = TextAreaState::default();";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, 8, 3));";
      Setup "let protected_style = Style::default().fg(Color::Red);";
      Act "buf.set_style(Rect::new(4, 0, 4, 3), protected_style);";
      Setup "let protected_cell = buf[(4, 0)].clone();";
      Act "StatefulWidgetRef::render_ref(&(&t), area, &mut buf, &mut state);";
      Check "assert_eq!(buf[(4, 0)], protected_cell);" ]

(* src/bottom_pane/textarea.rs:4378 *)
let styled_text_rendering_does_not_overwrite_cells_outside_the_textarea () =
  scenario
    [ Setup "let mut snapshots = Vec::new();";
      Act "for overlay in [\"element\", \"highlight\"] { let mut t = \
      ta_with(\"abad next\");";
      Act "if overlay == \"element\" { t.add_element_range(0..9);";
      Act "} let highlights = if overlay == \"highlight\" { \
      vec![(0..9, Style::default().fg(Color::Magenta))] } else { \
      Vec::new() };";
      Setup "let area = Rect::new(0, 0, 4, 3);";
      Setup "let mut terminal = Terminal::new(TestBackend::new( 8, \
      area.height)).unwrap();";
      Setup "let mut state = TextAreaState::default();";
      Act "terminal .draw(|frame| { frame.buffer_mut().set_string( \
      4, 0, \"KEEP\", Style::default().fg(Color::Red), ); \
      t.render_ref_styled_with_highlights( area, frame.buffer_mut(), \
      &mut state, Style::default(), &highlights, ); }) .unwrap();";
      Check "assert_eq!(terminal.backend().buffer()[(4, 0)].symbol(), \"K\");";
      Act "snapshots.push(format!(\"{overlay}\\n{}\", terminal.backend()));";
      Snapshot "} insta::assert_snapshot!( \
      \"textarea_styled_overlays_stay_inside_the_textarea\", \
      snapshots.join(\"\\n\\n\") );" ]

(* src/bottom_pane/textarea.rs:4422 *)
let empty_textarea_areas_do_not_have_a_cursor () =
  scenario
    [ Setup "let t = ta_with(\"abad\");";
      Check "assert_eq!( t.cursor_pos(Rect::new(0, 0, 0, 1)), None );";
      Check "assert_eq!( t.cursor_pos(Rect::new(0, 0, 1, 0)), None );" ]

(* src/bottom_pane/textarea.rs:4436 *)
let render_highlights_apply_style_without_mutating_text () =
  scenario
    [ Setup "let t = ta_with(\"hello world\");";
      Setup "let area = Rect::new(0, 0, 20, 1);";
      Setup "let mut state = TextAreaState::default();";
      Setup "let mut buf = Buffer::empty(area);";
      Setup "let highlight_style = \
      Style::default().add_modifier(ratatui::style::Modifier::REVERSED \
      );";
      Act "t.render_ref_styled_with_highlights( area, &mut buf, &mut \
      state, Style::default(), &[(6..11, highlight_style)], );";
      Check "assert_eq!(t.text(), \"hello world\");";
      Check "assert!( !buf[(0, 0)] .style() .add_modifier \
      .contains(ratatui::style::Modifier::REVERSED) );";
      Check "assert!( buf[(6, 0)] .style() .add_modifier \
      .contains(ratatui::style::Modifier::REVERSED) );";
      Check "assert!( buf[(10, 0)] .style() .add_modifier \
      .contains(ratatui::style::Modifier::REVERSED) );" ]

(* src/bottom_pane/textarea.rs:4473 *)
let tabs_render_as_spaces_and_align_with_cursor_snapshot () =
  scenario
    [ Setup "use ratatui::Terminal;";
      Setup "use ratatui::backend::TestBackend;";
      Setup "let text = \"❌\\tSimulation\\tformatter[large/dataset.py]\\t7. \
      4 ms\\t8.1 ms\\t-8.29%\";";
      Setup "let mut t = ta_with(text);";
      Act "t.set_cursor(text.len());";
      Setup "let mut terminal = Terminal::new(TestBackend::new( 100, \
      1)).unwrap();";
      Act "terminal .draw(|frame| { \
      ratatui::widgets::WidgetRef::render_ref(&(&t), frame.area(), \
      frame.buffer_mut()); }) .unwrap();";
      Setup "let cursor = t.cursor_pos(terminal.backend().buffer().area \
      ).unwrap();";
      Check "assert_eq!( terminal.backend().buffer()[(cursor.0 - 1, \
      cursor.1)].symbol(), \"%\" );";
      Snapshot "insta::assert_snapshot!( \
      \"textarea_tabs_render_as_spaces_and_align_with_cursor\", \
      format!(\"cursor: {cursor:?}\\n{}\", terminal.backend()) );" ]

(* src/bottom_pane/textarea.rs:4500 *)
let tabs_wrap_at_their_rendered_width () =
  scenario
    [ Setup "let text = \"1234\\t5\";";
      Setup "let mut t = ta_with(text);";
      Act "t.set_cursor(text.len());";
      Setup "let area = Rect::new(0, 0, 5, 2);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "ratatui::widgets::WidgetRef::render_ref(&(&t), area, &mut buf);";
      Check "assert_eq!(t.desired_height(area.width), 2);";
      Check "assert_eq!(t.cursor_pos(area), Some((1, 1)));";
      Check "assert_eq!(buf[(0, 1)].symbol(), \"5\");" ]

(* src/bottom_pane/textarea.rs:4515 *)
let halfwidth_sound_marks_wrap_and_align_with_the_cursor () =
  scenario
    [ Setup "use ratatui::Terminal;";
      Setup "use ratatui::backend::TestBackend;";
      Setup "let mut snapshots = Vec::new();";
      Act "for (label, text, width, height, cursor, cells) in [ \
      (\"dakuten\", \"12ｶﾞx\", 4, 2, (1, 1), [(2, 0, \"ｶﾞ\"), (0, 1, \
      \"x\")]), ( \"handakuten\", \"abﾊﾟc\", 3, 3, (0, 2), [(0, 1, \"ﾊﾟ\"), \
      (2, 1, \"c\")], ), (\"standalone\", \"a ﾞb\", 2, 3, (0, 2), [(0, 1, \
      \"ﾞ\" ...";
      Act "t.set_cursor(text.len());";
      Setup "let area = Rect::new(0, 0, width, height);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(area.wid \
      th, area.height)).unwrap();";
      Act "terminal .draw(|frame| { \
      ratatui::widgets::WidgetRef::render_ref( &(&t), frame.area(), \
      frame.buffer_mut(), ); }) .unwrap();";
      Check "assert_eq!(t.desired_height(area.width), height);";
      Check "assert_eq!(t.cursor_pos(area), Some(cursor));";
      Act "for (x, y, expected) in cells { \
      assert_eq!(terminal.backend().buffer()[(x, y)].symbol(), \
      expected);";
      Act "} snapshots.push(format!( \"{label}\\ncursor: {:?}\\n{}\", \
      t.cursor_pos(area), terminal.backend() ));";
      Snapshot "} insta::assert_snapshot!( \
      \"textarea_halfwidth_sound_marks_wrap_and_align_with_cursor\", \
      snapshots.join(\"\\n\\n\") );" ]

(* src/bottom_pane/textarea.rs:4565 *)
let masked_graphemes_align_with_the_cursor () =
  scenario
    [ Setup "use ratatui::Terminal;";
      Setup "use ratatui::backend::TestBackend;";
      Setup "let text = \"界ﾞa\";";
      Setup "let mut t = ta_with(text);";
      Act "t.set_cursor(text.len());";
      Setup "let area = Rect::new(0, 0, 4, 2);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(area.wid \
      th, area.height)).unwrap();";
      Setup "let mut state = TextAreaState::default();";
      Act "terminal .draw(|frame| { \
      t.render_ref_masked(frame.area(), frame.buffer_mut(), &mut \
      state, '*'); }) .unwrap();";
      Check "assert_eq!(t.cursor_pos(area), Some((0, 1)));";
      Snapshot "insta::assert_snapshot!( \
      \"textarea_masked_graphemes_align_with_cursor\", format!(\"cursor: \
      {:?}\\n{}\", t.cursor_pos(area), terminal.backend()) );" ]

(* src/bottom_pane/textarea.rs:4589 *)
let overwide_halfwidth_sound_marks_keep_the_final_cursor_visible () =
  scenario
    [ Setup "let area = Rect::new(0, 0, 2, 3);";
      Act "for grapheme in [\"ｶﾞﾞ\", \"界ﾞ\"] { let text = \
      format!(\"{grapheme}ab\");";
      Setup "let mut t = ta_with(&text);";
      Act "t.set_cursor(text.len());";
      Check "assert_eq!(t.desired_height(area.width), 3);";
      Check "assert_eq!(t.cursor_pos(area), Some((0, 2)));";
      Act "t.set_cursor(grapheme.len());";
      Check "assert_eq!(t.cursor_pos(area), Some((0, 1)));";
      Act "}" ]

(* src/bottom_pane/textarea.rs:4606 *)
let tall_draft_height_saturates_at_the_terminal_limit () =
  scenario
    [ Setup "let text = \"\\n\".repeat(usize::from(u16::MAX)) + \"x\";";
      Setup "let mut textarea = ta_with(&text);";
      Act "textarea.set_cursor(text.len());";
      Setup "let area = Rect::new( 0, 0, 32, 2, );";
      Setup "let mut buf = Buffer::empty(area);";
      Setup "let mut state = TextAreaState::default();";
      Act "textarea.render_ref_styled_with_highlights( area, &mut \
      buf, &mut state, Style::default(), &[], );";
      Check "assert_eq!(textarea.desired_height(area.width), u16::MAX);";
      Check "assert_eq!(buf[(0, 1)].symbol(), \"x\");";
      Check "assert_eq!(textarea.cursor_pos_with_state(area, state), \
      Some((1, 1)));" ]

(* src/bottom_pane/textarea.rs:4628 *)
let cursor_pos_with_state_basic_and_scroll_behaviors () =
  scenario
    [ Setup "let mut t = ta_with(\"hello world\");";
      Act "t.set_cursor( 3);";
      Setup "let area = Rect::new(2, 5, 20, 3);";
      Setup "let bad_state = TextAreaState { scroll: 999, \
      ..Default::default() };";
      Setup "let (x1, y1) = t.cursor_pos(area).unwrap();";
      Setup "let (x2, y2) = t.cursor_pos_with_state(area, \
      bad_state).unwrap();";
      Check "assert_eq!((x2, y2), (x1, y1));";
      Setup "let mut t = ta_with(\"one two three four five six\");";
      Setup "let wrap_width = 4;";
      Setup "let _ = t.desired_height(wrap_width);";
      Act "t.set_cursor(t.text().len().saturating_sub(2));";
      Setup "let small_area = Rect::new(0, 0, wrap_width, 2);";
      Setup "let state = TextAreaState { scroll: 0, ..Default::default() };";
      Setup "let (_x, y) = t.cursor_pos_with_state(small_area, \
      state).unwrap();";
      Check "assert_eq!(y, small_area.y + small_area.height - 1);";
      Setup "let mut t = ta_with(\"alpha beta gamma delta epsilon zeta\");";
      Setup "let wrap_width = 5;";
      Setup "let lines = t.desired_height(wrap_width);";
      Act "t.set_cursor( 1);";
      Setup "let area = Rect::new(0, 0, wrap_width, 3);";
      Setup "let state = TextAreaState { scroll: usize::from(lines) * \
      2, ..Default::default() };";
      Setup "let (_x, y) = t.cursor_pos_with_state(area, state).unwrap();";
      Check "assert_eq!(y, area.y);" ]

(* src/bottom_pane/textarea.rs:4676 *)
let wrapped_navigation_across_visual_lines () =
  scenario
    [ Setup "let mut t = ta_with(\"abcdefghij\");";
      Setup "let _ = t.desired_height( 4);";
      Act "t.set_cursor( 0);";
      Act "t.move_cursor_down();";
      Check "assert_eq!(t.cursor(), 4);";
      Act "t.set_cursor( 4);";
      Setup "let area = Rect::new(0, 0, 4, 10);";
      Setup "let (x, y) = t.cursor_pos(area).unwrap();";
      Check "assert_eq!((x, y), (0, 1));";
      Setup "let small_area = Rect::new(0, 0, 4, 1);";
      Setup "let state = TextAreaState::default();";
      Setup "let (x, y) = t.cursor_pos_with_state(small_area, \
      state).unwrap();";
      Check "assert_eq!((x, y), (0, 0));";
      Act "t.set_cursor( 6);";
      Act "t.move_cursor_up();";
      Check "assert_eq!(t.cursor(), 2);";
      Act "t.move_cursor_down();";
      Check "assert_eq!(t.cursor(), 6);";
      Act "t.move_cursor_down();";
      Check "assert_eq!(t.cursor(), t.text().len());" ]

(* src/bottom_pane/textarea.rs:4714 *)
let cursor_pos_with_state_after_movements () =
  scenario
    [ Setup "let mut t = ta_with(\"abcdefghij\");";
      Setup "let _ = t.desired_height( 4);";
      Setup "let area = Rect::new(0, 0, 4, 2);";
      Setup "let mut state = TextAreaState::default();";
      Setup "let mut buf = Buffer::empty(area);";
      Act "t.set_cursor( 0);";
      Act "ratatui::widgets::StatefulWidgetRef::render_ref(&(&t), \
      area, &mut buf, &mut state);";
      Setup "let (x, y) = t.cursor_pos_with_state(area, state).unwrap();";
      Check "assert_eq!((x, y), (0, 0));";
      Act "t.move_cursor_down();";
      Act "ratatui::widgets::StatefulWidgetRef::render_ref(&(&t), \
      area, &mut buf, &mut state);";
      Setup "let (x, y) = t.cursor_pos_with_state(area, state).unwrap();";
      Check "assert_eq!((x, y), (0, 1));";
      Act "t.move_cursor_down();";
      Act "ratatui::widgets::StatefulWidgetRef::render_ref(&(&t), \
      area, &mut buf, &mut state);";
      Setup "let (x, y) = t.cursor_pos_with_state(area, state).unwrap();";
      Check "assert_eq!((x, y), (0, 1));";
      Act "t.move_cursor_up();";
      Act "ratatui::widgets::StatefulWidgetRef::render_ref(&(&t), \
      area, &mut buf, &mut state);";
      Setup "let (x, y) = t.cursor_pos_with_state(area, state).unwrap();";
      Check "assert_eq!((x, y), (0, 0));";
      Act "t.set_cursor( 2);";
      Act "ratatui::widgets::StatefulWidgetRef::render_ref(&(&t), \
      area, &mut buf, &mut state);";
      Setup "let (x0, y0) = t.cursor_pos_with_state(area, state).unwrap();";
      Check "assert_eq!((x0, y0), (2, 0));";
      Act "t.move_cursor_down();";
      Act "ratatui::widgets::StatefulWidgetRef::render_ref(&(&t), \
      area, &mut buf, &mut state);";
      Setup "let (x1, y1) = t.cursor_pos_with_state(area, state).unwrap();";
      Check "assert_eq!((x1, y1), (2, 1));" ]

(* src/bottom_pane/textarea.rs:4758 *)
let wrapped_navigation_with_newlines_and_spaces () =
  scenario
    [ Setup "let mut t = ta_with(\"word1 word2\\nword3\");";
      Setup "let _ = t.desired_height( 6);";
      Setup "let start_word2 = t.text().find(\"word2\").unwrap();";
      Act "t.set_cursor(start_word2 + 1);";
      Act "t.move_cursor_up();";
      Check "assert_eq!(t.cursor(), 1);";
      Act "t.move_cursor_down();";
      Check "assert_eq!(t.cursor(), start_word2 + 1);";
      Act "t.move_cursor_down();";
      Setup "let start_word3 = t.text().find(\"word3\").unwrap();";
      Check "assert_eq!(t.cursor(), start_word3 + 1);" ]

(* src/bottom_pane/textarea.rs:4783 *)
let wrapped_navigation_with_wide_graphemes () =
  scenario
    [ Setup "let mut t = ta_with(\"👍👍👍👍\");";
      Setup "let _ = t.desired_height( 3);";
      Act "t.set_cursor(\"👍👍\".len());";
      Act "t.move_cursor_down();";
      Setup "let pos_after_down = t.cursor();";
      Check "assert!(pos_after_down >= \"👍👍\".len());";
      Act "t.move_cursor_up();";
      Check "assert_eq!(t.cursor(), \"👍👍\".len());" ]

(* src/bottom_pane/textarea.rs:4803 *)
let fuzz_textarea_randomized () =
  scenario
    [ Setup "let pst_today_seed: u64 = (chrono::Utc::now() - \
      chrono::Duration::hours(8)) .date_naive() .and_hms_opt(0, 0, 0) \
      .unwrap() .and_utc() .timestamp() as u64;";
      Setup "let mut rng = rand::rngs::StdRng::seed_from_u64(pst_today_seed);";
      Act "for _case in 0..500 { let mut ta = TextArea::new();";
      Setup "let mut state = TextAreaState::default();";
      Setup "let mut elem_texts: Vec<String> = Vec::new();";
      Setup "let mut next_elem_id: usize = 0;";
      Setup "let base_len = rng.random_range(0..30);";
      Setup "let mut base = String::new();";
      Act "for _ in 0..base_len { base.push_str(&rand_grapheme(&mut rng));";
      Act "} ta.set_text_clearing_elements(&base);";
      Setup "let mut boundaries: Vec<usize> = vec![0];";
      Act "boundaries.extend(ta.text().char_indices().map(|(i, _)| \
      i).skip(1));";
      Act "boundaries.push(ta.text().len());";
      Setup "let init = boundaries[rng.random_range(0..boundaries.len())];";
      Act "ta.set_cursor(init);";
      Setup "let mut width: u16 = rng.random_range(1..=12);";
      Setup "let mut height: u16 = rng.random_range(1..=4);";
      Act "for _step in 0..60 { if rng.random_bool(0.1) { width = \
      rng.random_range(1..=12);";
      Act "} if rng.random_bool(0.1) { height = rng.random_range(1..=4);";
      Act "} match rng.random_range(0..18) { 0 => { let len = \
      rng.random_range(0..6);";
      Setup "let mut s = String::new();";
      Act "for _ in 0..len { s.push_str(&rand_grapheme(&mut rng));";
      Act "} ta.insert_str(&s);";
      Act "} 1 => { let mut b: Vec<usize> = vec![0];";
      Act "b.extend(ta.text().char_indices().map(|(i, _)| i).skip(1));";
      Act "b.push(ta.text().len());";
      Setup "let i1 = rng.random_range(0..b.len());";
      Setup "let i2 = rng.random_range(0..b.len());";
      Setup "let (start, end) = if b[i1] <= b[i2] { (b[i1], b[i2]) } \
      else { (b[i2], b[i1]) };";
      Setup "let insert_len = rng.random_range(0..=4);";
      Setup "let mut s = String::new();";
      Act "for _ in 0..insert_len { s.push_str(&rand_grapheme(&mut rng));";
      Act "} let before = ta.text().len();";
      Setup "let intersects_element = elem_texts.iter().any(|payload| \
      { if let Some(pstart) = ta.text().find(payload) { let pend = \
      pstart + payload.len(); pstart < end && pend > start } else { \
      false } });";
      Check "assert_eq!( after as isize, before as isize + (s.len() as \
      isize) - ((end - start) as isize) );";
      Check "assert_eq!(&ta.text()[start..end], payload);";
      Check "assert!( c <= start || c >= end, \"cursor inside element: \
      {start}..{end} at {c}\" );" ]

let all_scenarios =
  [ yank_restores_last_kill ();
    kill_buffer_persists_across_set_text ();
    cursor_left_and_right_handle_graphemes ();
    control_b_and_f_move_cursor ();
    control_b_f_fallback_control_chars_move_cursor ();
    c0_line_feed_inserts_newline_through_insert_newline_keymap ();
    c0_control_chars_respect_unbound_editor_movement ();
    c0_control_chars_respect_remapped_editor_movement ();
    delete_backward_word_alt_keys ();
    shift_backspace_and_shift_delete_keep_grapheme_delete_behavior ();
    control_backspace_variants_delete_backward_word ();
    control_delete_variants_delete_forward_word ();
    delete_backward_word_handles_narrow_no_break_space ();
    delete_forward_word_with_without_alt_modifier ();
    delete_forward_word_alt_d ();
    control_h_backspace ();
    altgr_ctrl_alt_char_inserts_literal ();
    cursor_vertical_movement_across_lines_and_bounds ();
    home_end_and_emacs_style_home_end ();
    end_of_line_or_down_at_end_of_text ();
    word_navigation_helpers ();
    word_navigation_cjk_each_char_is_boundary ();
    word_navigation_cjk_forward ();
    word_navigation_mixed_ascii_cjk ();
    word_navigation_preserves_separator_breaks_within_unicode_segments ();
    wrapping_and_cursor_positions ();
    cursor_wraps_after_filling_the_final_line ();
    full_non_final_lines_reserve_visible_cursor_rows ();
    full_non_final_line_cursor_snapshot ();
    trailing_spaces_wrap_without_letting_the_cursor_escape ();
    separator_after_full_line_hangs_before_following_text ();
    breakable_unicode_space_hangs_before_following_text ();
    leading_space_reflows_across_following_wrapped_fragments ();
    reflow_keeps_fitting_remainder_on_current_row ();
    reflow_preserves_hyphenated_word_breakpoint_when_rendering ();
    space_runs_hang_before_later_text ();
    full_final_line_scrolls_to_its_visible_cursor_row ();
    text_rendering_does_not_overwrite_cells_outside_the_textarea ();
    styled_text_rendering_does_not_overwrite_cells_outside_the_textarea ();
    empty_textarea_areas_do_not_have_a_cursor ();
    render_highlights_apply_style_without_mutating_text ();
    tabs_render_as_spaces_and_align_with_cursor_snapshot ();
    tabs_wrap_at_their_rendered_width ();
    halfwidth_sound_marks_wrap_and_align_with_the_cursor ();
    masked_graphemes_align_with_the_cursor ();
    overwide_halfwidth_sound_marks_keep_the_final_cursor_visible ();
    tall_draft_height_saturates_at_the_terminal_limit ();
    cursor_pos_with_state_basic_and_scroll_behaviors ();
    wrapped_navigation_across_visual_lines ();
    cursor_pos_with_state_after_movements ();
    wrapped_navigation_with_newlines_and_spaces ();
    wrapped_navigation_with_wide_graphemes ();
    fuzz_textarea_randomized () ]

(* ---- executable semantic pins ---- *)
(* Textarea cursor/word/visual-line semantics. *)
let textarea_cursor_wrap_pin =
  let module T = Codex_textarea in
  let t = T.move_left (T.of_text "ab") in
  let t2 = T.move_word_left (T.of_text "hello world") in
  let t3 =
    T.move_word_right { (T.of_text "hello world") with T.cursor = 0 }
  in
  let t4 =
    T.move_up { (T.of_text "abc\nde") with T.cursor = 5 }
  in
  let t5 =
    T.move_down { (T.of_text "abc\nde") with T.cursor = 2 }
  in
  let lines = T.visual_lines (T.of_text "abcdef") ~width:3 in
  t.T.cursor = 1
  && t2.T.cursor = 6
  && t3.T.cursor = 5
  && t4.T.cursor = 1
  && t5.T.cursor = 6
  && List.length lines >= 2

