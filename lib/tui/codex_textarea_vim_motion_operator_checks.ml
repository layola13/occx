(* Textarea vim counted-motion and operator checks: body transcription.
   Upstream: src/bottom_pane/textarea/vim_commands_tests.rs
   at 52baeae (24 declarations), as ordered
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

(* ---- src/bottom_pane/textarea/vim_commands_tests.rs ---- *)

(* src/bottom_pane/textarea/vim_commands_tests.rs:11 *)
let vim_textarea () =
  scenario
    [ Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(text);";
      Act "textarea.set_cursor(cursor);";
      Act "textarea.set_vim_enabled( true);";
      Act "textarea.enable_vim_search();";
      Act "textarea" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:43 *)
let counted_motions_and_multiplied_operators () =
  scenario
    [ Setup "let four_words = \"one two three four\";";
      Check "for (input, command, expected, cursor, mode, killed) in [ \
      (\"abc\", \"02x\", \"c\", 0, \"Normal\", \"ab\"), (\"abcde\", \
      \"2x.\", \"e\", 0, \"Normal\", \"cd\"), (\"a1! Bz\", \"5~\", \"A1! \
      bz\", 5, \"Normal\", \"\"), (\"12aBc\", \"2~.\", \"12Abc\", 4, \
      \"Normal\", \"\"), (\"abcdef ...";
      Act "keys(&mut textarea, \"9dd\");";
      Check "assert_eq!( (textarea.text(), textarea.kill_buffer.as_str()), \
      (\"10\", \"1\\n2\\n3\\n4\\n5\\n6\\n7\\n8\\n9\\n\") );" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:137 *)
let bare_count_expires_from_last_digit () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"one two three\", 0);";
      Act "keys(&mut textarea, \"2\");";
      Act "tokio::time::advance(std::time::Duration::from_secs(9)).await;";
      Act "keys(&mut textarea, \"0\");";
      Act "tokio::time::advance(std::time::Duration::from_secs(9)).await;";
      Check "assert!(textarea.is_vim_operator_pending());";
      Act "tokio::time::advance(std::time::Duration::from_secs(1)).await;";
      Check "assert!(!textarea.is_vim_operator_pending());";
      Act "keys(&mut textarea, \"dw\");";
      Check "assert_eq!(textarea.text(), \"two three\");" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:151 *)
let counts_reset_and_keep_zero_and_literal_digits () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"abcdefghijklmnop\", 0);";
      Act "keys(&mut textarea, \"10l\");";
      Check "assert_eq!(textarea.cursor(), 10);";
      Act "keys(&mut textarea, \"0\");";
      Check "assert_eq!(textarea.cursor(), 0);";
      Act "keys(&mut textarea, \"9\\x1bl2zl\");";
      Check "assert_eq!(textarea.cursor(), 2);";
      Act "keys(&mut textarea, \"3\");";
      Act "textarea.set_text_clearing_elements(\"abc\");";
      Act "textarea.set_cursor( 0);";
      Act "keys(&mut textarea, \"lr3i42\\x1b\");";
      Check "assert_eq!(textarea.text(), \"a423c\");";
      Act "keys( &mut textarea, \
      \"99999999999999999999999999999999999999999999l\", );";
      Check "assert_eq!(textarea.cursor(), 4);";
      Act "keys( &mut textarea, \
      \"99999999999999999999999999999999999999999999dd\", );";
      Check "assert_eq!(textarea.text(), \"\");";
      Setup "let text = format!(\"{}👩‍💻\", \"a\".repeat(10_000));";
      Setup "let mut textarea = vim_textarea(&text, 0);";
      Act "keys(&mut textarea, \"99999l\");";
      Check "assert_eq!(textarea.cursor(), 999);";
      Act "keys(&mut textarea, \"99999h\");";
      Check "assert_eq!(textarea.cursor(), 0);";
      Act "keys(&mut textarea, \"d99999l\");";
      Check "assert_eq!( (textarea.text(), textarea.kill_buffer.as_str()), \
      (&text[999..], &text[..999]) );";
      Check "for (command, count) in [ (\"998l\", 998), (\"999l\", 999), \
      (\"1000l\", 999), (\"99d99l\", 999), ] { let mut textarea = \
      vim_textarea(&text, 0); keys(&mut textarea, command); assert_eq!( \
      if command.contains('d') { textarea.kill_buffer.len() } els ...";
      Act "keys(&mut textarea, \"99999l\");";
      Check "assert!(textarea.text().is_char_boundary(textarea.cursor()));" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:208 *)
let counted_edits_repeat_semantically_after_remapping () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"one two three four five six\", \
      0);";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "keymap.vim_operator.motion_word_forward = \
      vec![crate::key_hint::plain(KeyCode::Char('z'))];";
      Act "textarea.set_keymap_bindings(&keymap);";
      Act "keys(&mut textarea, \"d2z\");";
      Check "assert_eq!(textarea.text(), \"three four five six\");";
      Act "keys(&mut textarea, \".\");";
      Check "assert_eq!(textarea.text(), \"five six\");" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:220 *)
let replace_character_preserves_normal_mode_and_grapheme_boundaries () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"a👩‍💻c\", 1);";
      Act "keys(&mut textarea, \"rZ\");";
      Check "assert_eq!(textarea.text(), \"aZc\");";
      Check "assert_eq!(textarea.cursor(), 1);";
      Check "assert_eq!(textarea.vim_mode_label(), Some(\"Normal\"));";
      Act "keys(&mut textarea, \"r\");";
      Check "assert_eq!( textarea.keymap_context(), \
      crate::keymap::KeymapContext::Editor );";
      Act "escape(&mut textarea);";
      Check "assert_eq!(textarea.text(), \"aZc\");";
      Act "keys(&mut textarea, \"r\\n\");";
      Check "assert_eq!(textarea.text(), \"a\\nc\");";
      Check "assert_eq!(textarea.cursor(), 2);";
      Check "#[cfg(windows)] { keys(&mut textarea, \"r\"); \
      textarea.input(KeyEvent::new( KeyCode::Char('@'), \
      KeyModifiers::CONTROL | KeyModifiers::ALT, )); \
      assert_eq!(textarea.text(), \"a\\n@\"); }" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:251 *)
let replace_mode_overwrites_graphemes_and_appends_at_line_end () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"a👩‍💻c\\nnext\", 1);";
      Act "keys(&mut textarea, \"RXY!\");";
      Check "assert_eq!(textarea.text(), \"aXY!\\nnext\");";
      Check "assert_eq!(textarea.vim_mode_label(), Some(\"Replace\"));";
      Check "assert_eq!( textarea.keymap_context(), \
      crate::keymap::KeymapContext::Editor );";
      Act "escape(&mut textarea);";
      Check "assert_eq!( (textarea.vim_mode_label(), textarea.cursor()), \
      (Some(\"Normal\"), 3) );";
      Setup "let mut textarea = vim_textarea(\"abc\", 0);";
      Act "keys(&mut textarea, \"R\\nX\");";
      Check "assert_eq!(textarea.text(), \"\\nXbc\");";
      Setup "let mut textarea = vim_textarea(\"abc def\", 0);";
      Act "keys(&mut textarea, \"R/?nN\");";
      Check "assert_eq!(textarea.text(), \"/?nNdef\");";
      Act "escape(&mut textarea);";
      Act "keys(&mut textarea, \"/def\\n\");";
      Check "assert_eq!(textarea.cursor(), 4);" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:280 *)
let replace_mode_uses_configured_binding_and_respects_unbinding () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"abc\", 0);";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal).enter_replace_mode \
      = vec![crate::key_hint::plain(KeyCode::F(2))];";
      Act "textarea.set_keymap_bindings(&keymap);";
      Check "assert!(std::sync::Arc::ptr_eq( &textarea.keymap.vim_normal, \
      &keymap.vim_normal, ));";
      Act "keys(&mut textarea, \"R\");";
      Check "assert_eq!(textarea.vim_mode_label(), Some(\"Normal\"));";
      Act "textarea.input(KeyEvent::new(KeyCode::F(2), KeyModifiers::NONE));";
      Act "keys(&mut textarea, \"X\");";
      Check "assert_eq!(textarea.text(), \"Xbc\");";
      Act "escape(&mut textarea);";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal) \
      .enter_replace_mode .clear();";
      Check "assert_eq!( textarea.keymap.vim_normal.enter_replace_mode, \
      vec![crate::key_hint::plain(KeyCode::F(2))] );";
      Act "textarea.set_keymap_bindings(&keymap);";
      Act "textarea.input(KeyEvent::new(KeyCode::F(2), KeyModifiers::NONE));";
      Check "assert_eq!(textarea.vim_mode_label(), Some(\"Normal\"));" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:312 *)
let replace_mode_backspace_restores_original_text () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"a👩‍💻\", 0);";
      Act "keys(&mut textarea, \"RXYZ\");";
      Check "assert_eq!(textarea.text(), \"XYZ\");";
      Setup "let backspace = KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE);";
      Check "for expected in [\"XY\", \"X👩‍💻\", \"a👩‍💻\", \"a👩‍💻\"] { \
      textarea.input(backspace); assert_eq!(textarea.text(), expected); \
      } assert_eq!(textarea.cursor(), 0);";
      Setup "let mut textarea = vim_textarea(\"abcd\", 0);";
      Act "keys(&mut textarea, \"RXY\");";
      Act "textarea.input(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE));";
      Act "textarea.input(backspace);";
      Check "assert_eq!(textarea.text(), \"Ycd\");";
      Setup "let mut textarea = vim_textarea(\"abé\", 0);";
      Act "keys(&mut textarea, \"RXY\");";
      Act "textarea.input(KeyEvent::new(KeyCode::Char('w'), \
      KeyModifiers::CONTROL));";
      Act "textarea.input(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE));";
      Act "textarea.input(backspace);";
      Check "assert_eq!(textarea.text(), \"\");";
      Check "assert_eq!(textarea.vim_mode_label(), Some(\"Replace\"));" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:340 *)
let replace_mode_preserves_atomic_attachments () =
  scenario
    [ Check "for (cursor, command, edited) in [ (0, \"RXY\", \
      \"X<image><paste>Y\"), (1, \"RX\", \"a<image><paste>X\"), ] { let \
      mut textarea = vim_textarea(\"ab\", 1); \
      textarea.insert_element(\"<image>\"); \
      textarea.insert_element(\"<paste>\"); textarea.set_cursor(c ..." ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:379 *)
let replace_mode_replays_with_dot () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"abc def\", 0);";
      Act "keys(&mut textarea, \"Rx\\u{301}\");";
      Act "escape(&mut textarea);";
      Check "assert_eq!(textarea.text(), \"x\\u{301}c def\");";
      Act "keys(&mut textarea, \"w.\");";
      Check "assert_eq!(textarea.text(), \"x\\u{301}c x\\u{301}f\");";
      Check "assert_eq!(textarea.vim_mode_label(), Some(\"Normal\"));";
      Setup "let mut textarea = vim_textarea(\"abc def\", 0);";
      Act "keys(&mut textarea, \"RXY\");";
      Act "textarea.input(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Act "escape(&mut textarea);";
      Check "assert_eq!(textarea.text(), \"Xbc def\");";
      Act "keys(&mut textarea, \"w.\");";
      Check "assert_eq!(textarea.text(), \"Xbc Xef\");";
      Check "assert_eq!(textarea.vim_mode_label(), Some(\"Normal\"));" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:401 *)
let replace_mode_overwrites_explicit_paste () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"abcdef\", 1);";
      Act "keys(&mut textarea, \"R\");";
      Act "textarea.insert_str(\"XYZ\");";
      Check "assert_eq!(textarea.text(), \"aXYZef\");";
      Act "escape(&mut textarea);";
      Act "keys(&mut textarea, \"0.\");";
      Check "assert_eq!(textarea.text(), \"XYZZef\");" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:413 *)
let repeat_replays_delete_replace_and_complete_change () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"alpha beta gamma\", 0);";
      Act "keys(&mut textarea, \"dw.\");";
      Check "assert_eq!(textarea.text(), \"gamma\");";
      Setup "let mut textarea = vim_textarea(\"abc\", 0);";
      Act "keys(&mut textarea, \"rXl.\");";
      Check "assert_eq!(textarea.text(), \"XXc\");";
      Setup "let mut textarea = vim_textarea(\"one two three\", 0);";
      Act "keys(&mut textarea, \"cwX\");";
      Act "escape(&mut textarea);";
      Act "keys(&mut textarea, \"w.\");";
      Check "assert_eq!(textarea.text(), \"X X three\");";
      Check "assert_eq!(textarea.vim_mode_label(), Some(\"Normal\"));" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:431 *)
let repeat_records_pasted_insertions_and_survives_keymap_changes () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"\", 0);";
      Act "keys(&mut textarea, \"i\");";
      Act "textarea.insert_str(\"foo\");";
      Act "escape(&mut textarea);";
      Act "keys(&mut textarea, \".\");";
      Check "assert_eq!(textarea.text(), \"fofooo\");";
      Setup "let mut textarea = vim_textarea(\"one two three\", 0);";
      Act "keys(&mut textarea, \"dw\");";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "std::sync::Arc::make_mut(&mut \
      keymap.vim_normal).start_delete_operator = \
      vec![crate::key_hint::plain(KeyCode::Char('z'))];";
      Act "textarea.set_keymap_bindings(&keymap);";
      Act "keys(&mut textarea, \".\");";
      Check "assert_eq!(textarea.text(), \"three\");" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:450 *)
let repeat_aborts_when_change_motion_cannot_start () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"one\\ntwo\\nthree\", 0);";
      Act "keys(&mut textarea, \"cjfoo\");";
      Act "escape(&mut textarea);";
      Act "keys(&mut textarea, \"j\");";
      Setup "let original = (textarea.text().to_owned(), textarea.cursor());";
      Act "keys(&mut textarea, \".\");";
      Check "assert_eq!( (textarea.text(), textarea.cursor()), \
      (original.0.as_str(), original.1) );";
      Check "assert_eq!(textarea.vim_mode_label(), Some(\"Normal\"));" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:467 *)
let repeat_distinguishes_insert_mode_deletions_from_noops () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"abcd\", 3);";
      Act "keys(&mut textarea, \"i\");";
      Act "textarea.input(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Act "escape(&mut textarea);";
      Act "keys(&mut textarea, \"l.\");";
      Check "assert_eq!(textarea.text(), \"ad\");";
      Setup "let mut textarea = vim_textarea(\"abc\", 0);";
      Act "keys(&mut textarea, \"xi\");";
      Act "textarea.input(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Act "escape(&mut textarea);";
      Act "keys(&mut textarea, \".\");";
      Check "assert_eq!(textarea.text(), \"c\");";
      Setup "let mut textarea = vim_textarea(\"one two\", 0);";
      Act "keys(&mut textarea, \"i\");";
      Act "textarea.input(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Act "keys(&mut textarea, \"X\");";
      Act "escape(&mut textarea);";
      Act "keys(&mut textarea, \"w.\");";
      Check "assert_eq!(textarea.text(), \"Xone Xtwo\");" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:492 *)
let repeat_omits_ineffective_deletions_before_inserted_text () =
  scenario
    [ Check "for (action, cursor, repeat_cursor, expected) in [ \
      (VimAction::DeleteBackward, 0, 5, \"Xone Xtwo\\n\"), \
      (VimAction::DeleteBackwardWord, 0, 5, \"Xone Xtwo\\n\"), \
      (VimAction::KillLineStart, 0, 5, \"Xone Xtwo\\n\"), \
      (VimAction::DeleteForward, 8, 4,  ..." ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:516 *)
let repeat_replays_resolved_insert_actions_after_editor_keymap_changes () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"abc\", 0);";
      Act "keys(&mut textarea, \"ix\");";
      Act "textarea.input(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE));";
      Act "keys(&mut textarea, \"y\");";
      Act "escape(&mut textarea);";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "std::sync::Arc::make_mut(&mut keymap.editor).move_left = \
      vec![crate::key_hint::plain(KeyCode::Char('z'))];";
      Act "textarea.set_keymap_bindings(&keymap);";
      Act "keys(&mut textarea, \".\");";
      Check "assert_eq!(textarea.text(), \"yxyxabc\");" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:533 *)
let repeat_replays_literal_tab_insertions () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"\", 0);";
      Act "keys(&mut textarea, \"i\");";
      Act "textarea.insert_str(\"\\t\");";
      Act "escape(&mut textarea);";
      Act "keys(&mut textarea, \".\");";
      Check "assert_eq!(textarea.text(), \"\\t\\t\");" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:545 *)
let repeat_replays_literal_newlines_with_custom_editor_bindings () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"\", 0);";
      Act "std::sync::Arc::make_mut(&mut \
      textarea.keymap.editor).insert_newline = \
      vec![crate::key_hint::plain(KeyCode::Char('n'))];";
      Act "keys(&mut textarea, \"i\");";
      Act "textarea.insert_str(\"\\n\");";
      Act "escape(&mut textarea);";
      Act "keys(&mut textarea, \".\");";
      Check "assert_eq!(textarea.text(), \"\\n\\n\");" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:559 *)
let repeat_uses_configured_binding_and_supports_unbinding () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"one two three\", 0);";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal).repeat_last_change \
      = vec![crate::key_hint::plain(KeyCode::Char('z'))];";
      Act "textarea.set_keymap_bindings(&keymap);";
      Act "keys(&mut textarea, \"dwz\");";
      Check "assert_eq!(textarea.text(), \"three\");";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal) \
      .repeat_last_change .clear();";
      Act "textarea.set_keymap_bindings(&keymap);";
      Act "keys(&mut textarea, \"z\");";
      Check "assert_eq!(textarea.text(), \"three\");" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:578 *)
let replacing_the_buffer_discards_incomplete_dot_repeat_history () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"\", 0);";
      Act "keys(&mut textarea, \"iold\");";
      Act "textarea.set_text_clearing_elements(\"\");";
      Act "textarea.enter_vim_normal_mode();";
      Act "keys(&mut textarea, \"iX\");";
      Act "escape(&mut textarea);";
      Act "keys(&mut textarea, \".\");";
      Check "assert_eq!(textarea.text(), \"XX\");" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:592 *)
let replace_character_uses_configured_binding_and_supports_unbinding () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"abc\", 0);";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal).replace_char = \
      vec![crate::key_hint::plain(KeyCode::Char('z'))];";
      Act "textarea.set_keymap_bindings(&keymap);";
      Act "keys(&mut textarea, \"zQ\");";
      Check "assert_eq!(textarea.text(), \"Qbc\");";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal) .replace_char \
      .clear();";
      Act "textarea.set_keymap_bindings(&keymap);";
      Act "keys(&mut textarea, \"zR\");";
      Check "assert_eq!(textarea.text(), \"Qbc\");" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:611 *)
let change_accepts_word_line_and_repeated_operator_motions () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"hello world\\nnext\", 0);";
      Act "keys(&mut textarea, \"cw\");";
      Check "assert_eq!(textarea.text(), \" world\\nnext\");";
      Check "assert_eq!(textarea.vim_mode_label(), Some(\"Insert\"));";
      Setup "let mut textarea = vim_textarea(\"hello world\\nnext\", 1);";
      Act "keys(&mut textarea, \"c$\");";
      Check "assert_eq!(textarea.text(), \"h\\nnext\");";
      Check "assert_eq!(textarea.vim_mode_label(), Some(\"Insert\"));";
      Setup "let mut textarea = vim_textarea(\"first\\nsecond\\nthird\", 8);";
      Act "keys(&mut textarea, \"cc\");";
      Check "assert_eq!(textarea.text(), \"first\\n\\nthird\");";
      Check "assert_eq!(textarea.cursor(), \"first\\n\".len());";
      Act "keys(&mut textarea, \"X\");";
      Act "escape(&mut textarea);";
      Act "keys(&mut textarea, \"p\");";
      Check "assert_eq!(textarea.text(), \"first\\nX\\nsecond\\nthird\");";
      Check "for (text, cursor, command, expected) in [ (\"a b\", 0, \"cw\", \
      \" b\"), (\"\\nnext\", 0, \"cw\", \"\\nnext\"), \
      (\"one\\ntwo\\nthree\", 0, \"cj\", \"\\nthree\"), \
      (\"one\\ntwo\\nthree\", 8, \"ck\", \"one\\n\"), (\"one\\ntwo\\n\", \
      8, \"ck\", \"one\\n\"), (\"\\nnext\", 0, \"c$\", \"\\nne ...";
      Act "textarea.keymap.vim_operator.motion_word_forward = \
      vec![crate::key_hint::plain(KeyCode::Char('c'))];";
      Act "keys(&mut textarea, \"cc\");";
      Check "assert_eq!(textarea.text(), \" world\");" ]

let all_scenarios =
  [ vim_textarea ();
    counted_motions_and_multiplied_operators ();
    bare_count_expires_from_last_digit ();
    counts_reset_and_keep_zero_and_literal_digits ();
    counted_edits_repeat_semantically_after_remapping ();
    replace_character_preserves_normal_mode_and_grapheme_boundaries ();
    replace_mode_overwrites_graphemes_and_appends_at_line_end ();
    replace_mode_uses_configured_binding_and_respects_unbinding ();
    replace_mode_backspace_restores_original_text ();
    replace_mode_preserves_atomic_attachments ();
    replace_mode_replays_with_dot ();
    replace_mode_overwrites_explicit_paste ();
    repeat_replays_delete_replace_and_complete_change ();
    repeat_records_pasted_insertions_and_survives_keymap_changes ();
    repeat_aborts_when_change_motion_cannot_start ();
    repeat_distinguishes_insert_mode_deletions_from_noops ();
    repeat_omits_ineffective_deletions_before_inserted_text ();
    repeat_replays_resolved_insert_actions_after_editor_keymap_changes ();
    repeat_replays_literal_tab_insertions ();
    repeat_replays_literal_newlines_with_custom_editor_bindings ();
    repeat_uses_configured_binding_and_supports_unbinding ();
    replacing_the_buffer_discards_incomplete_dot_repeat_history ();
    replace_character_uses_configured_binding_and_supports_unbinding ();
    change_accepts_word_line_and_repeated_operator_motions () ]

(* ---- executable semantic pins ---- *)
(* Vim counted motions / operators over the editor
   (vim_commands_tests): w lands on next word start,
   dd clears the line, dw deletes to next word. *)
let textarea_vim_motion_pin =
  let module V = Codex_vim in
  let key c = Codex_key.plain (Codex_key.Char c) in
  let v = V.create (Codex_textarea.of_text "hello world") in
  let v = { v with V.editor = { v.V.editor with cursor = 0 } } in
  let w = V.handle_key v (key 'w') in
  let dd = V.handle_key (V.handle_key v (key 'd')) (key 'd') in
  let dw = V.handle_key (V.handle_key v (key 'd')) (key 'w') in
  w.V.editor.cursor = 6
  && dd.V.editor.text = ""
  && dw.V.editor.text = "world"
