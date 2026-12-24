(* Textarea vim text-object and register checks: body transcription.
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

(* src/bottom_pane/textarea/vim_commands_tests.rs:661 *)
let character_find_is_line_local_and_works_as_operator_motion () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"alpha beta\\nbeta\", 0);";
      Act "keys(&mut textarea, \"fb\");";
      Check "assert_eq!(textarea.cursor(), \"alpha \".len());";
      Act "keys(&mut textarea, \"Fa\");";
      Check "assert_eq!(textarea.cursor(), \"alpha\".len() - 1);";
      Act "keys(&mut textarea, \"fz\");";
      Check "assert_eq!(textarea.cursor(), \"alpha\".len() - 1);";
      Check "for (motion, cursor, destination, range) in [ (\"fr\", 0, 3, \
      0..4), (\"tr\", 0, 2, 0..3), (\"Fb\", 3, 1, 1..3), (\"Tb\", 3, 2, \
      2..3), ] { let text = \"abcrdef\"; let mut textarea = \
      vim_textarea(text, cursor); keys(&mut textarea, motion); assert_eq \
      ...";
      Act "keys(&mut textarea, \"fx\");";
      Check "assert_eq!(textarea.text(), \"\\nabc\");";
      Check "assert_eq!(textarea.cursor(), 0);" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:714 *)
let find_and_till_handle_missing_cancelled_and_adjacent_targets () =
  scenario
    [ Check "for motion in ['f', 'F', 't', 'T'] { for operator in [\"\", \
      \"c\", \"d\", \"y\"] { let mut textarea = \
      vim_textarea(\"abc\\nz\", 1); keys(&mut textarea, \
      &format!(\"{operator}{motion}z\")); assert_eq!( ( textarea.text(), \
      textarea.cursor(), textarea.vim ..." ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:743 *)
let dot_repeat_replays_character_find_and_buffer_jump_operators () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"one:two:three\", 0);";
      Act "keys(&mut textarea, \"df:.\");";
      Check "assert_eq!(textarea.text(), \"three\");";
      Check "for (cursor, command, repeat, expected) in [ (0, \"cfrX\", \
      \"w.\", \"X X\"), (0, \"ctrX\", \"w.\", \"Xr Xr\"), (3, \"cFbX\", \
      concat!(\"w\", \"lll.\"), \"aXr aXr\"), (3, \"cTbX\", \
      concat!(\"w\", \"lll.\"), \"abXr abXr\"), ] { let mut textarea = \
      vim_textarea(\"abcr ab ...";
      Act "keys(&mut textarea, \"dggj.\");";
      Check "assert_eq!(textarea.text(), \"five\");" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:770 *)
let character_find_never_splits_extended_graphemes () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"a👩‍💻z\", 0);";
      Act "keys(&mut textarea, \"f💻\");";
      Check "assert_eq!(textarea.cursor(), 0);";
      Act "keys(&mut textarea, \"f👩rX\");";
      Check "assert_eq!(textarea.text(), \"aXz\");";
      Check "for (text, command, expected, cursor) in [ (\"a👩‍💻r\", \"tr\", \
      \"a👩‍💻r\", 1), (\"aहिr\", \"tr\", \"aहिr\", 1), (\"aहिr\", \
      \"dfह\", \"r\", 0), ] { let mut textarea = vim_textarea(text, 0); \
      keys(&mut textarea, command); assert_eq!((textarea.text(), \
      textarea ...";
      Act "textarea.set_cursor( 1);";
      Act "textarea.insert_element(\"[image]\");";
      Act "textarea.insert_str(\"r\");";
      Act "textarea.set_cursor( 0);";
      Act "keys(&mut textarea, \"t]\");";
      Check "assert_eq!(textarea.cursor(), 0);";
      Act "keys(&mut textarea, \"tr\");";
      Check "assert_eq!(textarea.cursor(), 1);";
      Act "textarea.set_cursor( 0);";
      Act "keys(&mut textarea, \"ctr\");";
      Check "assert_eq!((textarea.text(), textarea.elements.len()), (\"r\", \
      0));";
      Setup "let prefix = \"earlier line\\na\";";
      Check "for (command, cursor) in [(\"Fa\", prefix.len() - 1), (\"Ta\", \
      prefix.len())] { let mut textarea = vim_textarea(prefix, 0); \
      textarea.set_cursor(prefix.len()); \
      textarea.insert_element(\"[aaaa]\"); textarea.insert_str(\"z\"); \
      textarea.set_cursor(t ..." ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:814 *)
let character_find_and_operator_motion_use_configured_bindings () =
  scenario
    [ Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal).find_forward = \
      vec![crate::key_hint::plain(KeyCode::Char('z'))];";
      Act "keymap.vim_operator.motion_find_forward = \
      vec![crate::key_hint::plain(KeyCode::Char('z'))];";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal).till_forward = \
      vec![crate::key_hint::plain(KeyCode::Char('q'))];";
      Act "keymap.vim_operator.motion_till_forward = \
      vec![crate::key_hint::plain(KeyCode::Char('q'))];";
      Check "for (motion, cursor, expected) in [(\"zb\", 6, \"eta gamma\"), \
      (\"qb\", 5, \"beta gamma\")] { let mut textarea = \
      vim_textarea(\"alpha beta gamma\", 0); \
      textarea.set_keymap_bindings(&keymap); keys(&mut textarea, \
      motion); assert_eq!(textarea.cursor( ..." ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:834 *)
let uppercase_commands_accept_shift_only_terminal_events () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"alpha\\nbeta\", 0);";
      Act "textarea.input(KeyEvent::new(KeyCode::Char('g'), \
      KeyModifiers::SHIFT));";
      Check "assert_eq!(textarea.cursor(), \"alpha\\n\".len());";
      Act "textarea.set_cursor(\"alpha\\nbe\".len());";
      Act "textarea.input(KeyEvent::new(KeyCode::Char('f'), \
      KeyModifiers::SHIFT));";
      Act "keys(&mut textarea, \"b\");";
      Check "assert_eq!(textarea.cursor(), \"alpha\\n\".len());";
      Act "textarea.set_cursor(\"alpha\\nbe\".len());";
      Act "textarea.input(KeyEvent::new(KeyCode::Char('t'), \
      KeyModifiers::SHIFT));";
      Act "keys(&mut textarea, \"b\");";
      Check "assert_eq!(textarea.cursor(), \"alpha\\nb\".len());" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:850 *)
let buffer_jumps_target_first_non_blank_and_support_operators () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\" first\\n second\\n third\", \
      2);";
      Act "keys(&mut textarea, \"G\");";
      Check "assert_eq!(textarea.cursor(), \" first\\n second\\n \".len());";
      Act "keys(&mut textarea, \"gg\");";
      Check "assert_eq!(textarea.cursor(), 2);";
      Setup "let mut textarea = vim_textarea(\"first\\nsecond\\nthird\", \
      \"first\\n\".len());";
      Act "keys(&mut textarea, \"dG\");";
      Check "assert_eq!(textarea.text(), \"first\\n\");";
      Setup "let mut textarea = vim_textarea(\"first\\nsecond\\nthird\", \
      \"first\\n\".len());";
      Act "keys(&mut textarea, \"dgg\");";
      Check "assert_eq!(textarea.text(), \"third\");";
      Setup "let mut textarea = vim_textarea(\"one\\ntwo\\nthree\\nfour\", \
      \"one\\n\".len());";
      Act "keys(&mut textarea, \"dggp\");";
      Check "assert_eq!(textarea.text(), \"three\\none\\ntwo\\nfour\");";
      Setup "let mut textarea = vim_textarea(\"one\\ntwo\\nthree\", \
      \"one\\n\".len());";
      Act "keys(&mut textarea, \"yGp\");";
      Check "assert_eq!(textarea.text(), \"one\\ntwo\\ntwo\\nthree\\nthree\");";
      Setup "let mut textarea = vim_textarea(\"one\\ntwo\\nthree\", \
      \"one\\n\".len());";
      Act "keys(&mut textarea, \"cG\");";
      Check "assert_eq!(textarea.vim_mode_label(), Some(\"Insert\"));" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:879 *)
let pending_replacement_owns_escape_before_turn_interruption () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"alpha\", 0);";
      Setup "let escape = KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE);";
      Check "assert!(!textarea.should_handle_vim_insert_escape(escape));";
      Act "keys(&mut textarea, \"r\");";
      Check "assert!(textarea.should_handle_vim_insert_escape(escape));";
      Act "textarea.input(escape);";
      Check "assert!(!textarea.should_handle_vim_insert_escape(escape));";
      Check "assert_eq!(textarea.text(), \"alpha\");" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:892 *)
let editor_commands_have_visual_snapshot_coverage () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"alpha beta\\ngamma delta\", 0);";
      Setup "let mut states = Vec::new();";
      Check "for command in [\"rZ\", \"~\", \"cw\"] { keys(&mut textarea, \
      command); states.push(format!( \"{command}: {}\\n{}^\", \
      textarea.text().replace('\\n', \"\\\\n\"), \" \
      \".repeat(command.len() + 2 + textarea.cursor()) )); } \
      insta::assert_snapshot!(states.join ..." ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:916 *)
let dot_repeat_has_visual_snapshot_coverage () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"alpha beta\\ngamma delta\", 0);";
      Setup "let mut states = Vec::new();";
      Check "for command in [\"dw\", \".\"] { keys(&mut textarea, command); \
      states.push(format!( \"{command}: {}\\n{}^\", \
      textarea.text().replace('\\n', \"\\\\n\"), \" \
      \".repeat(textarea.cursor()) )); } \
      insta::assert_snapshot!(states.join(\"\\n\\n\"), @r###\" dw: \
      beta\\ ..." ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:937 *)
let find_and_navigation_have_visual_snapshot_coverage () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"alpha beta\\ngamma delta\", 0);";
      Setup "let mut states = Vec::new();";
      Check "for command in [\"tb\", \"fb\", \"Ta\", \"Fa\", \"G\", \"gg\"] { \
      keys(&mut textarea, command); states.push(format!( \"{command}: \
      {}\\n{}^\", textarea.text().replace('\\n', \"\\\\n\"), \" \
      \".repeat(textarea.cursor()) )); } \
      insta::assert_snapshot!(states.join(\" ..." ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:970 *)
let search_motions_compose_with_operators_and_repeat () =
  scenario
    [ Check "for (commands, text, cursor, mode) in [ (\"/b\\n\", \"a b c b d \
      b\", 2, \"Normal\"), (\"/b\\nn\", \"a b c b d b\", 6, \"Normal\"), \
      (\"/b\\nnN\", \"a b c b d b\", 2, \"Normal\"), (\"/b\\nnnn\", \"a \
      b c b d b\", 2, \"Normal\"), (\"?b\\n\", \"a b c b d b\", 10, \
      \"Normal\"),  ..." ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:1012 *)
let search_and_toggle_case_preserve_elements_and_graphemes () =
  scenario
    [ Setup "let mut area = vim_textarea(\"é e\\u{301}\\n\", 0);";
      Act "area.insert_element(\"[photo.png]\");";
      Act "keys(&mut area, \"/photo\\n\");";
      Check "assert_eq!(area.cursor(), \"[photo.png]\".len());";
      Act "keys(&mut area, \"/\\u{301}\\n\");";
      Check "assert_eq!(area.cursor(), \"[photo.png]\".len());";
      Act "keys(&mut area, \"/e\\u{301}\\n\");";
      Check "assert_eq!(area.cursor(), \"[photo.png]é \".len());";
      Snapshot "let elements = area.text_element_snapshots();";
      Act "keys(&mut area, \"04\");";
      Act "area.input(KeyEvent::new(KeyCode::Char('~'), KeyModifiers::SHIFT));";
      Check "assert_eq!(area.text(), \"[photo.png]É E\\u{301}\\n\");";
      Check "assert_eq!(area.text_element_snapshots(), elements);" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:1029 *)
let yank_capture_debug_redacts_register_contents () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"private-register-marker\", 0);";
      Act "keys(&mut textarea, \"y$\");";
      Setup "let action = \
      VimAction::Yank(std::sync::Arc::new(textarea.register_snapshot()));";
      Check "assert!(!format!(\"{action:?}\").contains(\"private-register-marker\"));" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:1037 *)
let linewise_delete_put_restores_a_single_line () =
  scenario
    [ Check "for text in [\"testing\", \"testing \", \"👩‍💻 café\"] { let mut \
      textarea = vim_textarea(text, 0); keys(&mut textarea, \"ddp\"); \
      assert_eq!((textarea.text(), textarea.cursor()), (text, 0)); }" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:1046 *)
let linewise_put_only_fills_completely_empty_drafts () =
  scenario
    [ Check "for (destination, cursor, expected, expected_cursor) in [ (\"\", \
      0, \"saved\", 0), (\" \", 0, \" \\nsaved\", 2), (\"\\n\", 0, \
      \"\\nsaved\\n\", 1), (\"left\\n\\nright\", 5, \
      \"left\\n\\nsaved\\nright\", 6), ] { let mut textarea = \
      vim_textarea(\"saved\\nother\", 0); k ..." ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:1066 *)
let paste_before_respects_register_kind_and_cursor_boundaries () =
  scenario
    [ Check "for (source, yank, destination, cursor, expected, \
      expected_cursor) in [ (\"xy\", \"y$\", \"abc\", 1, \"axybc\", 2), \
      (\"e\\u{301}\", \"y$\", \"abc\", 0, \"e\\u{301}abc\", 0), \
      (\"xy\\nzz!\", \"2yy\", \"abc\", 1, \"xy\\nzz!\\nabc\", 0), (\" \
      thing\", \"yy\", \"abc\", 1, \" thi ...";
      Act "keys(&mut textarea, \"y/!\\n\");";
      Act "textarea.set_text_clearing_elements(\"abc\");";
      Act "textarea.set_cursor( 1);";
      Act "keys(&mut textarea, \"P\");";
      Check "assert_eq!((textarea.text(), textarea.cursor()), (\"axy\\nzzbc\", \
      1));" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:1108 *)
let linewise_paste_before_places_following_delete_on_first_non_blank () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\" thing\", 0);";
      Act "keys(&mut textarea, \"yyPx\");";
      Check "assert_eq!((textarea.text(), textarea.cursor()), (\" hing\\n \
      thing\", 2));";
      Setup "let mut textarea = vim_textarea(\" \", 2);";
      Act "textarea.insert_element(\"<image>\");";
      Act "textarea.set_cursor( 0);";
      Act "keys(&mut textarea, \"yyPx\");";
      Check "assert_eq!( (textarea.text(), textarea.element_payloads()), (\" \
      \\n <image>\", vec![\"<image>\".to_owned()]) );" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:1124 *)
let linewise_paste_before_renders_cursor_after_indentation () =
  scenario
    [ Act "use super::super::TextAreaState;";
      Act "use ratatui::Terminal;";
      Act "use ratatui::backend::TestBackend;";
      Act "use ratatui::layout::Rect;";
      Act "use ratatui::widgets::StatefulWidgetRef;";
      Setup "let mut textarea = vim_textarea(\" thing\", 0);";
      Act "keys(&mut textarea, \"yy\");";
      Act "textarea.set_text_clearing_elements(\"abc\");";
      Act "keys(&mut textarea, \"P\");";
      Setup "let area = Rect::new(0, 0, 8, 2);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(area.width, \
      area.height)).unwrap();";
      Setup "let mut state = TextAreaState::default();";
      Act "terminal .draw(|frame| { StatefulWidgetRef::render_ref( \
      &(&textarea), frame.area(), frame.buffer_mut(), &mut state, ); }) \
      .unwrap();";
      Check "insta::assert_snapshot!( format!(\"cursor: {:?}\\n{}\", \
      textarea.cursor_pos(area), terminal.backend()), @r###\" cursor: \
      Some((2, 0)) \" thing \" \"abc \" \"### );" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:1159 *)
let backward_delete_and_substitute_line_reuse_counted_semantic_edits () =
  scenario
    [ Check "for (text, cursor, command, expected, expected_cursor) in [ \
      (\"abc\\ndef\", 4, \"X\", \"abc\\ndef\", 4), (\"abc\\ndef\", 4, \
      \"dh\", \"abc\\ndef\", 4), (\"abc\\ndef\", 5, \"9X\", \
      \"abc\\nef\", 4), (\"a👩‍💻b\", \"a👩‍💻\".len(), \"X\", \"ab\", 1), \
      (\"abc\\ndef\", 1, \"Snew\\x1b\" ..." ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:1181 *)
let paste_before_and_uppercase_aliases_support_remapping_and_unbinding () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"abc\", 1);";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal).paste_before = \
      vec![crate::key_hint::plain(KeyCode::Char('z'))];";
      Act "std::sync::Arc::make_mut(&mut \
      keymap.vim_normal).delete_char_backward = \
      vec![crate::key_hint::plain(KeyCode::Char('q'))];";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal).substitute_line = \
      vec![crate::key_hint::plain(KeyCode::Char('v'))];";
      Act "textarea.set_keymap_bindings(&keymap);";
      Act "keys(&mut textarea, \"qz\");";
      Check "assert_eq!((textarea.text(), textarea.cursor()), (\"abc\", 0));";
      Act "keys(&mut textarea, \"vnew\\x1b\");";
      Check "assert_eq!(textarea.text(), \"new\");";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal) .paste_before \
      .clear();";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal) \
      .delete_char_backward .clear();";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal) .substitute_line \
      .clear();";
      Act "textarea.set_keymap_bindings(&keymap);";
      Act "keys(&mut textarea, \"zqvPXS\");";
      Check "assert_eq!((textarea.text(), textarea.cursor()), (\"new\", 2));" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:1210 *)
let linewise_register_preserves_selected_final_empty_lines () =
  scenario
    [ Check "for (source, cursor, command, register) in [ (\"a\\n\", 0, \
      \"yy\", \"a\\n\"), (\"a\\n\", 0, \"yyGdd\", \"a\\n\"), (\"a\\n\", \
      0, \"yyGyj\", \"a\\n\"), (\"a\\n\", 0, \"dd2cc\\x1b\", \"a\\n\"), \
      (\"a\\n\", 0, \"2yy\", \"a\\n\\n\"), (\"a\\n\", 0, \"2dd\", \
      \"a\\n\\n\"), (\"a\\n\", 0, \"2cc\\x1b\", \" ..." ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:1253 *)
let linewise_final_empty_capture_keeps_rich_ranges_and_clears_empty_register () =
  scenario
    [ Setup "let mut textarea = vim_textarea(\"\", 0);";
      Act "textarea.insert_element(\"<image>\");";
      Act "textarea.insert_str(\"\\n\");";
      Act "textarea.set_cursor( 0);";
      Act "keys(&mut textarea, \"2yy\");";
      Check "assert_eq!(textarea.kill_buffer, \"<image>\\n\\n\");";
      Act "textarea.set_text_clearing_elements(\"z\");";
      Act "keys(&mut textarea, \"p\");";
      Check "assert_eq!( (textarea.text(), textarea.element_payloads()), \
      (\"z\\n<image>\\n\", vec![\"<image>\".to_owned()]) );";
      Act "textarea.set_cursor(textarea.text().len());";
      Act "keys(&mut textarea, \"yy\");";
      Check "assert_eq!(textarea.kill_buffer, \"\\n\");";
      Check "assert!(textarea.register_elements.elements.is_empty());" ]

(* src/bottom_pane/textarea/vim_commands_tests.rs:1273 *)
let linewise_paste_renders_selected_final_empty_line () =
  scenario
    [ Act "use super::super::TextAreaState;";
      Act "use ratatui::Terminal;";
      Act "use ratatui::backend::TestBackend;";
      Act "use ratatui::layout::Rect;";
      Act "use ratatui::widgets::StatefulWidgetRef;";
      Setup "let mut textarea = vim_textarea(\"a\\n\", 0);";
      Act "keys(&mut textarea, \"2yyP\");";
      Setup "let area = Rect::new(0, 0, 3, 4);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(area.width, \
      area.height)).unwrap();";
      Setup "let mut state = TextAreaState::default();";
      Act "terminal .draw(|frame| { StatefulWidgetRef::render_ref( \
      &(&textarea), frame.area(), frame.buffer_mut(), &mut state, ); }) \
      .unwrap();";
      Check "insta::assert_snapshot!(terminal.backend(), @r###\" \"a \" \" \" \
      \"a \" \" \" \"###);" ]

let all_scenarios =
  [ character_find_is_line_local_and_works_as_operator_motion ();
    find_and_till_handle_missing_cancelled_and_adjacent_targets ();
    dot_repeat_replays_character_find_and_buffer_jump_operators ();
    character_find_never_splits_extended_graphemes ();
    character_find_and_operator_motion_use_configured_bindings ();
    uppercase_commands_accept_shift_only_terminal_events ();
    buffer_jumps_target_first_non_blank_and_support_operators ();
    pending_replacement_owns_escape_before_turn_interruption ();
    editor_commands_have_visual_snapshot_coverage ();
    dot_repeat_has_visual_snapshot_coverage ();
    find_and_navigation_have_visual_snapshot_coverage ();
    search_motions_compose_with_operators_and_repeat ();
    search_and_toggle_case_preserve_elements_and_graphemes ();
    yank_capture_debug_redacts_register_contents ();
    linewise_delete_put_restores_a_single_line ();
    linewise_put_only_fills_completely_empty_drafts ();
    paste_before_respects_register_kind_and_cursor_boundaries ();
    linewise_paste_before_places_following_delete_on_first_non_blank ();
    linewise_paste_before_renders_cursor_after_indentation ();
    backward_delete_and_substitute_line_reuse_counted_semantic_edits ();
    paste_before_and_uppercase_aliases_support_remapping_and_unbinding ();
    linewise_register_preserves_selected_final_empty_lines ();
    linewise_final_empty_capture_keeps_rich_ranges_and_clears_empty_register ();
    linewise_paste_renders_selected_final_empty_line () ]

(* ---- executable semantic pins ---- *)
(* Vim text-object ranges (vim_commands_tests): inner
   word / delimiter ranges around the cursor. *)
let textarea_vim_text_object_pin =
  let module V = Codex_vim in
  let editor =
    { (Codex_textarea.of_text "foo (bar baz) qux") with
      Codex_textarea.cursor = 6 }
  in
  match V.text_object_range editor "iw", V.text_object_range editor "i(" with
  | Some (a, b), Some (c, d) ->
      String.sub editor.Codex_textarea.text a (b - a) = "bar"
      && String.sub editor.Codex_textarea.text c (d - c) = "bar baz"
  | _ -> false
