(* Textarea editing checks: body transcription.
   Upstream: bottom_pane cluster (textarea.rs declarations 1-53)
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

(* src/bottom_pane/textarea.rs:2639 *)
let rand_grapheme () =
  scenario
    [ Setup "let r: u8 = rng.random_range(0..100);";
      Act "match r { 0..=4 => \"\\n\".to_string(), 5..=12 => \" \
      \".to_string(), 13..=35 => (rng.random_range(b'a'..=b'z') as \
      char).to_string(), 36..=45 => (rng.random_range(b'A'..=b'Z') as \
      char).to_string(), 46..=52 => (rng.random_range(b'0'..=b'9') as \
      ...";
      Act "choices[rng.random_range(0..choices.len())].to_string() } \
      66..=75 => { let choices = [\"漢\", \"字\", \"測\", \"試\", \"你\", \"好\", \"界\", \
      \"编\", \"码\"];";
      Act "choices[rng.random_range(0..choices.len())].to_string() } \
      76..=85 => { let base = [\"e\", \"a\", \"o\", \"n\", \
      \"u\"][rng.random_range(0..5)];";
      Setup "let marks = [\"\\u{0301}\", \"\\u{0308}\", \"\\u{0302}\", \
      \"\\u{0303}\"];";
      Act "format!(\"{base}{}\", marks[rng.random_range(0..marks.len()) \
      ]) } 86..=92 => { let choices = [\"Ω\", \"β\", \"Ж\", \"ю\", \"ש\", \"م\", \
      \"ह\"];";
      Act "choices[rng.random_range(0..choices.len())].to_string() } \
      _ => { let choices = [ \"👩\\u{200D}💻\", \"👨\\u{200D}💻\", \
      \"🏳️\\u{200D}🌈\", ];";
      Act "choices[rng.random_range(0..choices.len())].to_string() } }" ]

(* src/bottom_pane/textarea.rs:2680 *)
let ta_with () =
  scenario
    [ Setup "let mut t = TextArea::new();";
      Act "t.insert_str(text);";
      Act "t" ]

(* src/bottom_pane/textarea.rs:2687 *)
let insert_and_replace_update_cursor_and_text () =
  scenario
    [ Setup "let mut t = ta_with(\"hello\");";
      Act "t.set_cursor( 5);";
      Act "t.insert_str(\"!\");";
      Check "assert_eq!(t.text(), \"hello!\");";
      Check "assert_eq!(t.cursor(), 6);";
      Act "t.insert_str_at( 0, \"X\");";
      Check "assert_eq!(t.text(), \"Xhello!\");";
      Check "assert_eq!(t.cursor(), 7);";
      Act "t.set_cursor( 1);";
      Setup "let end = t.text().len();";
      Act "t.insert_str_at(end, \"Y\");";
      Check "assert_eq!(t.text(), \"Xhello!Y\");";
      Check "assert_eq!(t.cursor(), 1);";
      Setup "let mut t = ta_with(\"abcd\");";
      Act "t.set_cursor( 1);";
      Act "t.replace_range(2..3, \"Z\");";
      Check "assert_eq!(t.text(), \"abZd\");";
      Check "assert_eq!(t.cursor(), 1);";
      Setup "let mut t = ta_with(\"abcd\");";
      Act "t.set_cursor( 2);";
      Act "t.replace_range(1..3, \"Q\");";
      Check "assert_eq!(t.text(), \"aQd\");";
      Check "assert_eq!(t.cursor(), 2);";
      Setup "let mut t = ta_with(\"abcd\");";
      Act "t.set_cursor( 4);";
      Act "t.replace_range(0..1, \"AA\");";
      Check "assert_eq!(t.text(), \"AAbcd\");";
      Check "assert_eq!(t.cursor(), 5);" ]

(* src/bottom_pane/textarea.rs:2730 *)
let insert_str_at_clamps_to_char_boundary () =
  scenario
    [ Setup "let mut t = TextArea::new();";
      Act "t.insert_str(\"你\");";
      Act "t.set_cursor( 0);";
      Act "t.insert_str_at( 1, \"A\");";
      Check "assert_eq!(t.text(), \"A你\");";
      Check "assert_eq!(t.cursor(), 1);" ]

(* src/bottom_pane/textarea.rs:2740 *)
let set_text_clamps_cursor_to_char_boundary () =
  scenario
    [ Setup "let mut t = TextArea::new();";
      Act "t.insert_str(\"abcd\");";
      Act "t.set_cursor( 1);";
      Act "t.set_text_clearing_elements(\"你\");";
      Check "assert_eq!(t.cursor(), 0);";
      Act "t.insert_str(\"a\");";
      Check "assert_eq!(t.text(), \"a你\");" ]

(* src/bottom_pane/textarea.rs:2751 *)
let delete_backward_and_forward_edges () =
  scenario
    [ Setup "let mut t = ta_with(\"abc\");";
      Act "t.set_cursor( 1);";
      Act "t.delete_backward( 1);";
      Check "assert_eq!(t.text(), \"bc\");";
      Check "assert_eq!(t.cursor(), 0);";
      Act "t.set_cursor( 0);";
      Act "t.delete_backward( 1);";
      Check "assert_eq!(t.text(), \"bc\");";
      Check "assert_eq!(t.cursor(), 0);";
      Act "t.set_cursor( 1);";
      Act "t.delete_forward( 1);";
      Check "assert_eq!(t.text(), \"b\");";
      Check "assert_eq!(t.cursor(), 1);";
      Act "t.set_cursor(t.text().len());";
      Act "t.delete_forward( 1);";
      Check "assert_eq!(t.text(), \"b\");" ]

(* src/bottom_pane/textarea.rs:2777 *)
let delete_backward_removes_thai_marks_one_at_a_time () =
  scenario
    [ Setup "let mut t = ta_with(\"ที่\");";
      Act "t.input(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));";
      Setup "let area = Rect::new(0, 0, 8, 1);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(area.wid \
      th, area.height)).unwrap();";
      Setup "let mut state = TextAreaState::default();";
      Act "terminal .draw(|frame| { \
      StatefulWidgetRef::render_ref(&(&t), frame.area(), \
      frame.buffer_mut(), &mut state); }) .unwrap();";
      Snapshot "insta::assert_snapshot!( \
      \"textarea_thai_backspace_preserves_remaining_marks\", \
      format!(\"cursor: {:?}\\n{}\", t.cursor_pos(area), \
      terminal.backend()) );";
      Check "assert_eq!(t.text(), \"ที\");";
      Act "t.delete_backward( 1);";
      Check "assert_eq!(t.text(), \"ท\");";
      Act "t.delete_backward( 1);";
      Check "assert_eq!(t.text(), \"\");" ]

(* src/bottom_pane/textarea.rs:2804 *)
let delete_backward_preserves_other_grapheme_behavior () =
  scenario
    [ Setup "let mut thai_spacing_vowel = ta_with(\"ซ้ำ\");";
      Act "thai_spacing_vowel.delete_backward( 1);";
      Check "assert_eq!(thai_spacing_vowel.text(), \"ซ้\");";
      Setup "let mut decomposed_latin = ta_with(\"e\\u{301}\");";
      Act "decomposed_latin.delete_backward( 1);";
      Check "assert_eq!(decomposed_latin.text(), \"\");";
      Setup "let mut family_emoji = \
      ta_with(\"👨\\u{200d}👩\\u{200d}👧\\u{200d}👦\");";
      Act "family_emoji.delete_backward( 1);";
      Check "assert_eq!(family_emoji.text(), \"\");" ]

(* src/bottom_pane/textarea.rs:2819 *)
let delete_backward_keeps_thai_elements_atomic () =
  scenario
    [ Setup "let mut t = TextArea::new();";
      Act "t.insert_str(\"before \");";
      Act "t.insert_element(\"ที่\");";
      Act "t.insert_str(\" after\");";
      Act "t.set_cursor(t.elements[0].range.end);";
      Act "t.delete_backward( 1);";
      Check "assert_eq!(t.text(), \"before after\");";
      Check "assert_eq!(t.cursor(), \"before \".len());";
      Check "assert!(t.elements.is_empty());" ]

(* src/bottom_pane/textarea.rs:2834 *)
let delete_forward_deletes_element_at_left_edge () =
  scenario
    [ Setup "let mut t = TextArea::new();";
      Act "t.insert_str(\"a\");";
      Act "t.insert_element(\"<element>\");";
      Act "t.insert_str(\"b\");";
      Setup "let elem_start = t.elements[0].range.start;";
      Act "t.set_cursor(elem_start);";
      Act "t.delete_forward( 1);";
      Check "assert_eq!(t.text(), \"ab\");";
      Check "assert_eq!(t.cursor(), elem_start);" ]

(* src/bottom_pane/textarea.rs:2849 *)
let vim_insert_and_escape () =
  scenario
    [ Setup "let mut t = TextArea::new();";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"h\");";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Normal\"));";
      Check "assert_eq!(t.cursor(), 0);" ]

(* src/bottom_pane/textarea.rs:2863 *)
let vim_insert_key_enters_insert_mode () =
  scenario
    [ Setup "let mut t = TextArea::new();";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Insert, KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"h\");";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));" ]

(* src/bottom_pane/textarea.rs:2875 *)
let vim_normal_arrows_and_hjkl_move_cursor () =
  scenario
    [ Setup "let mut t = ta_with(\"ab\\ncd\");";
      Act "t.set_cursor( 1);";
      Act "t.set_vim_enabled( true);";
      Act "for (key, cursor) in [ (KeyCode::Right, 1), \
      (KeyCode::Down, 4), (KeyCode::Left, 3), (KeyCode::Up, 0), \
      (KeyCode::Char('l'), 1), (KeyCode::Char('j'), 4), \
      (KeyCode::Char('h'), 3), (KeyCode::Char('k'), 0), ] { \
      t.input(KeyEvent::new(key, KeyM ...";
      Check "assert_eq!(t.cursor(), cursor, \"{key:?}\");";
      Act "}" ]

(* src/bottom_pane/textarea.rs:2896 *)
let vim_escape_from_insert_at_start_does_not_underflow () =
  scenario
    [ Setup "let mut t = TextArea::new();";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('z'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Normal\"));";
      Check "assert_eq!(t.cursor(), 0);" ]

(* src/bottom_pane/textarea.rs:2908 *)
let vim_escape_from_insert_at_line_start_stays_on_line () =
  scenario
    [ Setup "let mut t = ta_with(\"one\\ntwo\");";
      Act "t.set_cursor( \"one\\n\".len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Normal\"));";
      Check "assert_eq!(t.cursor(), \"one\\n\".len());" ]

(* src/bottom_pane/textarea.rs:2921 *)
let vim_escape_moves_by_grapheme_boundary () =
  scenario
    [ Setup "let mut t = ta_with(\"👍👍\");";
      Act "t.set_cursor(t.text().len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Normal\"));";
      Check "assert_eq!(t.cursor(), \"👍\".len());" ]

(* src/bottom_pane/textarea.rs:2934 *)
let vim_escape_respects_atomic_element_boundary () =
  scenario
    [ Setup "let mut t = TextArea::new();";
      Act "t.insert_str(\"a\");";
      Act "t.insert_element(\"<element>\");";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Normal\"));";
      Check "assert_eq!(t.cursor(), 1);" ]

(* src/bottom_pane/textarea.rs:2948 *)
let vim_shift_i_enters_insert_at_first_non_blank_with_shift_only_binding () =
  scenario
    [ Setup "let mut t = ta_with(\"hello\\n world\");";
      Act "Arc::make_mut(&mut t.keymap.vim_normal).insert_line_start \
      = vec![key_hint::shift(KeyCode::Char('i'))];";
      Act "t.set_cursor( \"hello\\n wor\".len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('I'), KeyModifiers::NONE));";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));";
      Check "assert_eq!(t.cursor(), \"hello\\n \".len());" ]

(* src/bottom_pane/textarea.rs:2962 *)
let vim_shift_a_enters_insert_at_line_end_with_shift_only_binding () =
  scenario
    [ Setup "let mut t = ta_with(\"hello\\nworld\");";
      Act "Arc::make_mut(&mut t.keymap.vim_normal).append_line_end = \
      vec![key_hint::shift(KeyCode::Char('a'))];";
      Act "t.set_cursor( 8);";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('A'), KeyModifiers::NONE));";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));";
      Check "assert_eq!(t.cursor(), 11);" ]

(* src/bottom_pane/textarea.rs:2976 *)
let vim_shift_c_changes_to_line_end_and_enters_insert_mode () =
  scenario
    [ Setup "let mut t = ta_with(\"hello world\\nnext line\");";
      Act "t.set_cursor( 6);";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::SHIFT));";
      Check "assert_eq!(t.text(), \"hello \\nnext line\");";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));";
      Check "assert_eq!(t.cursor(), 6);";
      Check "assert_eq!(t.kill_buffer, \"world\");" ]

(* src/bottom_pane/textarea.rs:2990 *)
let vim_uppercase_c_changes_to_line_end () =
  scenario
    [ Setup "let mut t = ta_with(\"hello world\\nnext line\");";
      Act "t.set_cursor( 6);";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('C'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"hello \\nnext line\");";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));";
      Check "assert_eq!(t.cursor(), 6);" ]

(* src/bottom_pane/textarea.rs:3003 *)
let vim_s_substitutes_current_character_and_enters_insert_mode () =
  scenario
    [ Setup "let mut t = ta_with(\"abc\");";
      Act "t.set_cursor( 1);";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('s'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"ac\");";
      Check "assert_eq!(t.cursor(), 1);";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));";
      Act "t.input(KeyEvent::new(KeyCode::Char('X'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"aXc\");";
      Check "assert_eq!(t.cursor(), 2);";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));" ]

(* src/bottom_pane/textarea.rs:3022 *)
let vim_s_on_empty_line_enters_insert_without_deleting_newline () =
  scenario
    [ Setup "let mut t = ta_with(\"before\\n\\nnext\");";
      Act "t.set_cursor( \"before\\n\".len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('s'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"before\\n\\nnext\");";
      Check "assert_eq!(t.cursor(), \"before\\n\".len());";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));" ]

(* src/bottom_pane/textarea.rs:3035 *)
let vim_d_at_line_end_does_not_remove_newline () =
  scenario
    [ Setup "let mut t = ta_with(\"hello\\nworld\");";
      Act "t.set_cursor( \"hello\".len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('D'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"hello\\nworld\");";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Normal\"));";
      Check "assert_eq!(t.kill_buffer, \"\");" ]

(* src/bottom_pane/textarea.rs:3048 *)
let vim_c_at_line_end_enters_insert_without_removing_newline () =
  scenario
    [ Setup "let mut t = ta_with(\"hello\\nworld\");";
      Act "t.set_cursor( \"hello\".len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('C'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"hello\\nworld\");";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));";
      Check "assert_eq!(t.cursor(), \"hello\".len());";
      Check "assert_eq!(t.kill_buffer, \"\");" ]

(* src/bottom_pane/textarea.rs:3062 *)
let vim_shift_o_opens_line_above_with_shift_only_binding () =
  scenario
    [ Setup "let mut t = ta_with(\"hello\\nworld\");";
      Act "Arc::make_mut(&mut t.keymap.vim_normal).open_line_above = \
      vec![key_hint::shift(KeyCode::Char('o'))];";
      Act "t.set_cursor( 8);";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('O'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"hello\\n\\nworld\");";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));";
      Check "assert_eq!(t.cursor(), 6);" ]

(* src/bottom_pane/textarea.rs:3077 *)
let vim_o_opens_line_below_on_inserted_line () =
  scenario
    [ Setup "let mut t = ta_with(\"one\\ntwo\");";
      Act "t.set_cursor( 1);";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"one\\n\\ntwo\");";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));";
      Check "assert_eq!(t.cursor(), \"one\\n\".len());" ]

(* src/bottom_pane/textarea.rs:3090 *)
let vim_o_opens_line_below_final_line_and_moves_to_new_line () =
  scenario
    [ Setup "let mut t = ta_with(\"one\");";
      Act "t.set_cursor( 1);";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"one\\n\");";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));";
      Check "assert_eq!(t.cursor(), \"one\\n\".len());" ]

(* src/bottom_pane/textarea.rs:3103 *)
let vim_delete_word () =
  scenario
    [ Setup "let mut t = ta_with(\"hello world\");";
      Act "t.set_cursor( 0);";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('w'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"world\");";
      Check "assert_eq!(t.kill_buffer, \"hello \");" ]

(* src/bottom_pane/textarea.rs:3116 *)
let vim_change_inner_word_deletes_word_and_enters_insert () =
  scenario
    [ Setup "let mut t = ta_with(\"hello world\");";
      Act "t.set_cursor( \"hello \".len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('w'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"hello \");";
      Check "assert_eq!(t.kill_buffer, \"world\");";
      Check "assert_eq!(t.cursor(), \"hello \".len());";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));" ]

(* src/bottom_pane/textarea.rs:3132 *)
let vim_word_text_objects_cover_delete_yank_and_big_word () =
  scenario
    [ Setup "let mut t = ta_with(\"hello world\");";
      Act "t.set_cursor( 1);";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('w'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"hello world\");";
      Check "assert_eq!(t.kill_buffer, \"hello \");";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Normal\"));";
      Setup "let mut t = ta_with(\"foo.bar/baz qux\");";
      Act "t.set_cursor( \"foo.\".len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('W'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \" qux\");";
      Check "assert_eq!(t.kill_buffer, \"foo.bar/baz\");" ]

(* src/bottom_pane/textarea.rs:3158 *)
let vim_word_text_objects_accept_cursor_at_word_end () =
  scenario
    [ Setup "let mut t = ta_with(\"hello world\");";
      Act "t.set_cursor( \"hello\".len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('w'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"world\");";
      Check "assert_eq!(t.kill_buffer, \"hello \");";
      Setup "let mut t = ta_with(\"foo bar\");";
      Act "t.set_cursor(t.text().len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('W'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"foo \");";
      Check "assert_eq!(t.kill_buffer, \"bar\");";
      Check "assert_eq!(t.cursor(), \"foo \".len());";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));" ]

(* src/bottom_pane/textarea.rs:3185 *)
let vim_delimiter_text_objects_select_innermost_pair_and_aliases () =
  scenario
    [ Setup "let mut t = ta_with(\"a(b(c)d)e\");";
      Act "t.set_cursor( \"a(b(\".len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('b'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"a(b()d)e\");";
      Check "assert_eq!(t.kill_buffer, \"c\");";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));";
      Setup "let mut t = ta_with(\"a [b] c\");";
      Act "t.set_cursor( \"a [\".len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char(']'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"a c\");";
      Check "assert_eq!(t.kill_buffer, \"[b]\");" ]

(* src/bottom_pane/textarea.rs:3211 *)
let vim_empty_inner_text_objects_are_valid_targets () =
  scenario
    [ Setup "let mut t = ta_with(\"call()\");";
      Act "t.set_cursor( \"call(\".len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('('), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"call()\");";
      Check "assert_eq!(t.kill_buffer, \"\");";
      Check "assert_eq!(t.cursor(), \"call(\".len());";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Insert\"));";
      Setup "let mut t = ta_with(r#\"say \"\" now\"#);";
      Act "t.set_cursor( r#\"say \"\"#.len()); \
      t.set_vim_enabled(/*enabled*/ true); \
      t.input(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE)); \
      t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE)); \
      t.input(KeyEvent::new(KeyCode::Char('\"' ..." ]

(* src/bottom_pane/textarea.rs:3240 *)
let vim_quote_text_objects_are_line_local_and_handle_escapes () =
  scenario
    [ Setup "let mut t = ta_with(r#\"say \"a \\\"b\\\" c\" now\"#); \
      t.set_cursor(/*pos*/ r#\"say \"a \\\"#.len()); \
      t.set_vim_enabled(/*enabled*/ true); \
      t.input(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE)); \
      t.input(KeyEvent::new(KeyCode::Char('i'), KeyM ..." ]

(* src/bottom_pane/textarea.rs:3266 *)
let vim_text_object_cancellation_does_not_edit () =
  scenario
    [ Setup "let mut t = ta_with(\"hello world\");";
      Act "t.set_cursor( 1);";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));";
      Check "assert!(t.is_vim_operator_pending());";
      Act "t.input(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"hello world\");";
      Check "assert_eq!(t.kill_buffer, \"\");";
      Check "assert!(!t.is_vim_operator_pending());" ]

(* src/bottom_pane/textarea.rs:3282 *)
let vim_operator_invalid_motion_is_consumed () =
  scenario
    [ Setup "let mut t = ta_with(\"hello\");";
      Act "t.set_cursor( 0);";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));";
      Check "assert!(t.is_vim_operator_pending());";
      Act "t.input(KeyEvent::new(KeyCode::Char('z'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"hello\");";
      Check "assert_eq!(t.vim_mode_label(), Some(\"Normal\"));";
      Check "assert_eq!(t.cursor(), 0);";
      Check "assert!(!t.is_vim_operator_pending());" ]

(* src/bottom_pane/textarea.rs:3299 *)
let vim_e_lands_on_word_end_character () =
  scenario
    [ Setup "let mut t = ta_with(\"abc\");";
      Act "t.set_cursor( 0);";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('e'), KeyModifiers::NONE));";
      Check "assert_eq!(t.cursor(), 2);";
      Act "t.input(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"ab\");";
      Check "assert_eq!(t.kill_buffer, \"c\");" ]

(* src/bottom_pane/textarea.rs:3315 *)
let vim_e_advances_from_each_word_end () =
  scenario
    [ Setup "let mut t = ta_with(\"alpha beta gamma\");";
      Act "t.set_cursor(\"alph\".len());";
      Act "t.set_vim_enabled( true);";
      Setup "let mut states = Vec::new();";
      Act "for _ in 0..3 { t.input(KeyEvent::new(KeyCode::Char('e'), \
      KeyModifiers::NONE));";
      Act "states.push(format!(\"{}\\n{}^\", t.text(), \" \
      \".repeat(t.cursor())));";
      Snapshot "} insta::assert_snapshot!(\"vim_e_advances_from_each_word_e \
      nd\", states.join(\"\\n\\n\"));" ]

(* src/bottom_pane/textarea.rs:3330 *)
let vim_delete_to_word_end_advances_from_existing_word_end () =
  scenario
    [ Setup "let mut t = ta_with(\"alpha beta gamma\");";
      Act "t.set_cursor(\"alph\".len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('e'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"alph gamma\");";
      Check "assert_eq!(t.kill_buffer, \"a beta\");" ]

(* src/bottom_pane/textarea.rs:3343 *)
let vim_e_from_word_end_can_land_on_trailing_space () =
  scenario
    [ Setup "let mut t = ta_with(\"alpha \");";
      Act "t.set_cursor(\"alph\".len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('e'), KeyModifiers::NONE));";
      Check "assert_eq!(t.cursor(), \"alpha \".len());" ]

(* src/bottom_pane/textarea.rs:3354 *)
let vim_e_advances_across_atomic_element_word_ends () =
  scenario
    [ Setup "let mut t = TextArea::new();";
      Act "t.insert_str(\"alpha \");";
      Act "t.insert_element(\"<element>\");";
      Act "t.insert_str(\" gamma\");";
      Setup "let element_start = t.elements[0].range.start;";
      Act "t.set_cursor(\"alph\".len());";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('e'), KeyModifiers::NONE));";
      Check "assert_eq!(t.cursor(), element_start);";
      Act "t.input(KeyEvent::new(KeyCode::Char('e'), KeyModifiers::NONE));";
      Check "assert_eq!(t.cursor(), \"alpha <element> gamm\".len());" ]

(* src/bottom_pane/textarea.rs:3371 *)
let vim_dollar_lands_on_line_end_character () =
  scenario
    [ Setup "let mut t = ta_with(\"abc\\n123\");";
      Act "t.set_cursor( 1);";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('$'), KeyModifiers::NONE));";
      Check "assert_eq!(t.cursor(), 2);";
      Act "t.input(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"ab\\n123\");";
      Check "assert_eq!(t.kill_buffer, \"c\");" ]

(* src/bottom_pane/textarea.rs:3387 *)
let vim_linewise_yank_pastes_below_current_line () =
  scenario
    [ Setup "let mut t = ta_with(\"abc\\n123\\nxyz\");";
      Act "t.set_cursor( 1);";
      Act "t.set_vim_enabled( true);";
      Act "t.input(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));";
      Act "t.input(KeyEvent::new(KeyCode::Char('p'), KeyModifiers::NONE));";
      Check "assert_eq!(t.text(), \"abc\\nabc\\n123\\nxyz\");";
      Check "assert_eq!(t.cursor(), \"abc\\n\".len());";
      Check "assert_eq!(t.kill_buffer, \"abc\\n\");";
      Check "assert_eq!(t.kill_buffer_kind, KillBufferKind::Linewise);" ]

(* src/bottom_pane/textarea.rs:3403 *)
let delete_backward_word_and_kill_line_variants () =
  scenario
    [ Setup "let mut t = ta_with(\"hello world \");";
      Act "t.set_cursor(t.text().len());";
      Act "t.delete_backward_word();";
      Check "assert_eq!(t.text(), \"hello \");";
      Check "assert_eq!(t.cursor(), 8);";
      Setup "let mut t = ta_with(\"foo bar\");";
      Act "t.set_cursor( 6);";
      Act "t.delete_backward_word();";
      Check "assert_eq!(t.text(), \"foo r\");";
      Check "assert_eq!(t.cursor(), 4);";
      Setup "let mut t = ta_with(\"foo bar\");";
      Act "t.set_cursor(t.text().len());";
      Act "t.delete_backward_word();";
      Check "assert_eq!(t.text(), \"foo \");";
      Check "assert_eq!(t.cursor(), 4);";
      Setup "let mut t = ta_with(\"abc\\ndef\");";
      Act "t.set_cursor( 1);";
      Act "t.kill_to_end_of_line();";
      Check "assert_eq!(t.text(), \"a\\ndef\");";
      Check "assert_eq!(t.cursor(), 1);";
      Setup "let mut t = ta_with(\"abc\\ndef\");";
      Act "t.set_cursor( 3);";
      Act "t.kill_to_end_of_line();";
      Check "assert_eq!(t.text(), \"abcdef\");";
      Check "assert_eq!(t.cursor(), 3);";
      Setup "let mut t = ta_with(\"abc\\ndef\");";
      Act "t.set_cursor( 5);";
      Act "t.kill_to_beginning_of_line();";
      Check "assert_eq!(t.text(), \"abc\\nef\");";
      Setup "let mut t = ta_with(\"abc\\ndef\");";
      Act "t.set_cursor( 4);";
      Act "t.kill_to_beginning_of_line();";
      Check "assert_eq!(t.text(), \"abcdef\");";
      Check "assert_eq!(t.cursor(), 3);" ]

(* src/bottom_pane/textarea.rs:3454 *)
let super_line_editing_defaults_follow_macos_conventions () =
  scenario
    [ Setup "let mut textarea = ta_with(\"first\\nsecond third\");";
      Act "textarea.set_cursor(\"first\\nsecond\".len());";
      Act "textarea.input(KeyEvent::new(KeyCode::Left, KeyModifiers::SUPER));";
      Check "assert_eq!(textarea.cursor(), \"first\\n\".len());";
      Act "textarea.input(KeyEvent::new(KeyCode::Right, \
      KeyModifiers::SUPER));";
      Check "assert_eq!(textarea.cursor(), textarea.text().len());";
      Act "textarea.input(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::SUPER));";
      Check "assert_eq!(textarea.text(), \"first\\n\");";
      Check "assert_eq!(textarea.cursor(), \"first\\n\".len());" ]

(* src/bottom_pane/textarea.rs:3470 *)
let kill_current_line_removes_current_line_linewise () =
  scenario
    [ Setup "let mut t = ta_with(\"abc\\ndef\\nghi\");";
      Act "t.set_cursor( 5);";
      Act "t.kill_current_line();";
      Check "assert_eq!(t.text(), \"abc\\nghi\");";
      Check "assert_eq!(t.cursor(), 4);";
      Check "assert_eq!(t.kill_buffer, \"def\\n\");";
      Check "assert_eq!(t.kill_buffer_kind, KillBufferKind::Linewise);" ]

(* src/bottom_pane/textarea.rs:3483 *)
let kill_current_line_keeps_previous_newline_for_final_line () =
  scenario
    [ Setup "let mut t = ta_with(\"abc\\ndef\");";
      Act "t.set_cursor( 5);";
      Act "t.kill_current_line();";
      Check "assert_eq!(t.text(), \"abc\\n\");";
      Check "assert_eq!(t.cursor(), 4);";
      Check "assert_eq!(t.kill_buffer, \"def\");";
      Check "assert_eq!(t.kill_buffer_kind, KillBufferKind::Linewise);" ]

(* src/bottom_pane/textarea.rs:3496 *)
let kill_whole_line_keymap_dispatch_uses_linewise_kill () =
  scenario
    [ Setup "let mut t = ta_with(\"abc\\ndef\\nghi\");";
      Act "t.set_cursor( 5);";
      Setup "let mut keymap = RuntimeKeymap::defaults().editor.clone();";
      Act "Arc::make_mut(&mut keymap).kill_line_start.clear();";
      Act "Arc::make_mut(&mut keymap).kill_whole_line = \
      vec![key_hint::ctrl(KeyCode::Char('u'))];";
      Act "t.input_with_keymap( KeyEvent::new(KeyCode::Char('u'), \
      KeyModifiers::CONTROL), &keymap, );";
      Check "assert_eq!(t.text(), \"abc\\nghi\");";
      Check "assert_eq!(t.cursor(), 4);";
      Check "assert_eq!(t.kill_buffer, \"def\\n\");";
      Check "assert_eq!(t.kill_buffer_kind, KillBufferKind::Linewise);" ]

(* src/bottom_pane/textarea.rs:3515 *)
let delete_forward_word_variants () =
  scenario
    [ Setup "let mut t = ta_with(\"hello world \");";
      Act "t.set_cursor( 0);";
      Act "t.delete_forward_word();";
      Check "assert_eq!(t.text(), \" world \");";
      Check "assert_eq!(t.cursor(), 0);";
      Setup "let mut t = ta_with(\"hello world \");";
      Act "t.set_cursor( 1);";
      Act "t.delete_forward_word();";
      Check "assert_eq!(t.text(), \"h world \");";
      Check "assert_eq!(t.cursor(), 1);";
      Setup "let mut t = ta_with(\"hello world\");";
      Act "t.set_cursor(t.text().len());";
      Act "t.delete_forward_word();";
      Check "assert_eq!(t.text(), \"hello world\");";
      Check "assert_eq!(t.cursor(), t.text().len());";
      Setup "let mut t = ta_with(\"foo \\nbar\");";
      Act "t.set_cursor( 3);";
      Act "t.delete_forward_word();";
      Check "assert_eq!(t.text(), \"foo\");";
      Check "assert_eq!(t.cursor(), 3);";
      Setup "let mut t = ta_with(\"foo\\nbar\");";
      Act "t.set_cursor( 3);";
      Act "t.delete_forward_word();";
      Check "assert_eq!(t.text(), \"foo\");";
      Check "assert_eq!(t.cursor(), 3);";
      Setup "let mut t = ta_with(\"hello world \");";
      Act "t.set_cursor(t.text().len() + 10);";
      Act "t.delete_forward_word();";
      Check "assert_eq!(t.text(), \"hello world \");";
      Check "assert_eq!(t.cursor(), t.text().len());" ]

(* src/bottom_pane/textarea.rs:3554 *)
let delete_forward_word_handles_atomic_elements () =
  scenario
    [ Setup "let mut t = TextArea::new();";
      Act "t.insert_element(\"<element>\");";
      Act "t.insert_str(\" tail\");";
      Act "t.set_cursor( 0);";
      Act "t.delete_forward_word();";
      Check "assert_eq!(t.text(), \" tail\");";
      Check "assert_eq!(t.cursor(), 0);";
      Setup "let mut t = TextArea::new();";
      Act "t.insert_str(\" \");";
      Act "t.insert_element(\"<element>\");";
      Act "t.insert_str(\" tail\");";
      Act "t.set_cursor( 0);";
      Act "t.delete_forward_word();";
      Check "assert_eq!(t.text(), \" tail\");";
      Check "assert_eq!(t.cursor(), 0);";
      Setup "let mut t = TextArea::new();";
      Act "t.insert_str(\"prefix \");";
      Act "t.insert_element(\"<element>\");";
      Act "t.insert_str(\" tail\");";
      Setup "let elem_range = t.elements[0].range.clone();";
      Act "t.cursor_pos = elem_range.start + (elem_range.len() / 2);";
      Act "t.delete_forward_word();";
      Check "assert_eq!(t.text(), \"prefix tail\");";
      Check "assert_eq!(t.cursor(), elem_range.start);" ]

(* src/bottom_pane/textarea.rs:3588 *)
let delete_backward_word_respects_word_separators () =
  scenario
    [ Setup "let mut t = ta_with(\"path/to/file\");";
      Act "t.set_cursor(t.text().len());";
      Act "t.delete_backward_word();";
      Check "assert_eq!(t.text(), \"path/to/\");";
      Check "assert_eq!(t.cursor(), t.text().len());";
      Act "t.delete_backward_word();";
      Check "assert_eq!(t.text(), \"path/to\");";
      Check "assert_eq!(t.cursor(), t.text().len());";
      Setup "let mut t = ta_with(\"foo/ \");";
      Act "t.set_cursor(t.text().len());";
      Act "t.delete_backward_word();";
      Check "assert_eq!(t.text(), \"foo\");";
      Check "assert_eq!(t.cursor(), 3);";
      Setup "let mut t = ta_with(\"foo /\");";
      Act "t.set_cursor(t.text().len());";
      Act "t.delete_backward_word();";
      Check "assert_eq!(t.text(), \"foo \");";
      Check "assert_eq!(t.cursor(), 4);" ]

(* src/bottom_pane/textarea.rs:3613 *)
let delete_forward_word_respects_word_separators () =
  scenario
    [ Setup "let mut t = ta_with(\"path/to/file\");";
      Act "t.set_cursor( 0);";
      Act "t.delete_forward_word();";
      Check "assert_eq!(t.text(), \"/to/file\");";
      Check "assert_eq!(t.cursor(), 0);";
      Act "t.delete_forward_word();";
      Check "assert_eq!(t.text(), \"to/file\");";
      Check "assert_eq!(t.cursor(), 0);";
      Setup "let mut t = ta_with(\"/ foo\");";
      Act "t.set_cursor( 0);";
      Act "t.delete_forward_word();";
      Check "assert_eq!(t.text(), \" foo\");";
      Check "assert_eq!(t.cursor(), 0);";
      Setup "let mut t = ta_with(\" /foo\");";
      Act "t.set_cursor( 0);";
      Act "t.delete_forward_word();";
      Check "assert_eq!(t.text(), \"foo\");";
      Check "assert_eq!(t.cursor(), 0);" ]

let all_scenarios =
  [ rand_grapheme ();
    ta_with ();
    insert_and_replace_update_cursor_and_text ();
    insert_str_at_clamps_to_char_boundary ();
    set_text_clamps_cursor_to_char_boundary ();
    delete_backward_and_forward_edges ();
    delete_backward_removes_thai_marks_one_at_a_time ();
    delete_backward_preserves_other_grapheme_behavior ();
    delete_backward_keeps_thai_elements_atomic ();
    delete_forward_deletes_element_at_left_edge ();
    vim_insert_and_escape ();
    vim_insert_key_enters_insert_mode ();
    vim_normal_arrows_and_hjkl_move_cursor ();
    vim_escape_from_insert_at_start_does_not_underflow ();
    vim_escape_from_insert_at_line_start_stays_on_line ();
    vim_escape_moves_by_grapheme_boundary ();
    vim_escape_respects_atomic_element_boundary ();
    vim_shift_i_enters_insert_at_first_non_blank_with_shift_only_binding ();
    vim_shift_a_enters_insert_at_line_end_with_shift_only_binding ();
    vim_shift_c_changes_to_line_end_and_enters_insert_mode ();
    vim_uppercase_c_changes_to_line_end ();
    vim_s_substitutes_current_character_and_enters_insert_mode ();
    vim_s_on_empty_line_enters_insert_without_deleting_newline ();
    vim_d_at_line_end_does_not_remove_newline ();
    vim_c_at_line_end_enters_insert_without_removing_newline ();
    vim_shift_o_opens_line_above_with_shift_only_binding ();
    vim_o_opens_line_below_on_inserted_line ();
    vim_o_opens_line_below_final_line_and_moves_to_new_line ();
    vim_delete_word ();
    vim_change_inner_word_deletes_word_and_enters_insert ();
    vim_word_text_objects_cover_delete_yank_and_big_word ();
    vim_word_text_objects_accept_cursor_at_word_end ();
    vim_delimiter_text_objects_select_innermost_pair_and_aliases ();
    vim_empty_inner_text_objects_are_valid_targets ();
    vim_quote_text_objects_are_line_local_and_handle_escapes ();
    vim_text_object_cancellation_does_not_edit ();
    vim_operator_invalid_motion_is_consumed ();
    vim_e_lands_on_word_end_character ();
    vim_e_advances_from_each_word_end ();
    vim_delete_to_word_end_advances_from_existing_word_end ();
    vim_e_from_word_end_can_land_on_trailing_space ();
    vim_e_advances_across_atomic_element_word_ends ();
    vim_dollar_lands_on_line_end_character ();
    vim_linewise_yank_pastes_below_current_line ();
    delete_backward_word_and_kill_line_variants ();
    super_line_editing_defaults_follow_macos_conventions ();
    kill_current_line_removes_current_line_linewise ();
    kill_current_line_keeps_previous_newline_for_final_line ();
    kill_whole_line_keymap_dispatch_uses_linewise_kill ();
    delete_forward_word_variants ();
    delete_forward_word_handles_atomic_elements ();
    delete_backward_word_respects_word_separators ();
    delete_forward_word_respects_word_separators () ]

(* ---- executable semantic pins ---- *)
(* Textarea insert/delete/word/kill/undo semantics. *)
let textarea_editing_pin =
  let module T = Codex_textarea in
  let t = T.insert (T.of_text "hello") " world" in
  let t2 = T.delete_backward (T.of_text "ab") in
  let t3 = T.delete_backward_word (T.of_text "hello world") in
  let t4 =
    let x = { (T.of_text "hello world") with T.cursor = 5 } in
    T.kill_line_end x
  in
  let t5 = T.yank { (T.of_text "hi") with T.kill_buffer = "!" } in
  let t6 = T.undo (T.insert (T.of_text "a") "b") in
  let t7 =
    T.delete_backward (T.of_text "e\xcc\x81x")
  in
  t.T.text = "hello world" && t.T.cursor = 11
  && t2.T.text = "a" && t2.T.cursor = 1
  && t3.T.text = "hello " && t3.T.kill_buffer = "world"
  && t4.T.text = "hello" && t4.T.kill_buffer = " world"
  && t5.T.text = "hi!"
  && t6.T.text = "a"
  && t7.T.text = "e\xcc\x81"

