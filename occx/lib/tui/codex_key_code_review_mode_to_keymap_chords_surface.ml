(* Key-code occurrence semantics surface: eighth embodied
   chunk of the key-event branch census opened in round
   fifty-eight.  Upstream codex-rs/tui at 52baeae; census
   definition in codex_key_code_census_registry (every
   named-variant KeyCode occurrence, path-component order,
   then line, then column; 7,416 in 399 files).  This
   chunk embodies occurrences 4,901..5,600
   (src/chatwidget/tests/review_mode.rs:505 KeyCode::Enter ..
   src/keymap/chords_tests.rs:514 KeyCode::Home;
   Char 252, Enter 192, Esc 75, Down 46, Up 39, F 20, Right 19, Tab 17, Left 8, BackTab 8, Home 6, Insert 5, Backspace 4, End 3, PageDown 2, PageUp 2, Null 1, Delete 1) across 34 files,
   each entry carrying source, line, variant,
   parenthesised argument and trimmed source line.
   Category classification and the Codex_key.code mapping
   are reused from the round fifty-eight surface.  ococ
   overlap: tui_notty / tui_input key mapping registered
   only, no replacement. *)

module K = Codex_key_code_activation_to_dots_reader_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/chatwidget/tests/review_mode.rs", 505, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 526, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 567, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 606, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 754, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 757, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 844, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 882, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 896, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 916, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 964, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 998, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 1006, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 1034, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 1069, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 1143, "Char", "'C'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('C'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/review_mode.rs", 1153, "Char", "'c'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/review_mode.rs", 1159, "Char", "'c'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/review_mode.rs", 1179, "Char", "'c'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/review_mode.rs", 1184, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 1207, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 1208, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 1209, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 1211, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 1294, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 1318, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 1507, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/review_mode.rs", 1509, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/review_mode.rs", 1542, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 1550, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 1578, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 1586, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_mode.rs", 1607, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/review_picker_tests.rs", 10, "F", "/*n*/ 3", "keymap.list.accept = vec![key_hint::plain(KeyCode::F(/*n*/ 3))];");
  ("src/chatwidget/tests/review_picker_tests.rs", 11, "F", "/*n*/ 2", "keymap.list.cancel = vec![key_hint::plain(KeyCode::F(/*n*/ 2))];");
  ("src/chatwidget/tests/review_picker_tests.rs", 17, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/review_picker_tests.rs", 19, "F", "/*n*/ 3", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 3)));");
  ("src/chatwidget/tests/review_picker_tests.rs", 34, "Char", "'a'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('a')));");
  ("src/chatwidget/tests/review_picker_tests.rs", 35, "F", "/*n*/ 2", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 2)));");
  ("src/chatwidget/tests/review_picker_tests.rs", 39, "F", "/*n*/ 3", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 3)));");
  ("src/chatwidget/tests/review_picker_tests.rs", 43, "Char", "ch", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/chatwidget/tests/review_picker_tests.rs", 45, "F", "/*n*/ 3", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 3)));");
  ("src/chatwidget/tests/security_setup_tests.rs", 35, "Char", "'1'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/security_setup_tests.rs", 40, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/security_setup_tests.rs", 75, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/security_setup_tests.rs", 96, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/security_setup_tests.rs", 171, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/security_setup_tests.rs", 183, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 13, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 14, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 19, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 95, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 97, "Char", "'s'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('s')));");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 152, "Char", "'s'", "chat.handle_key_event(KeyCode::Char('s').into());");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 220, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 250, "Char", "'s'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('s')));");
  ("src/chatwidget/tests/side.rs", 100, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/side.rs", 101, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/side.rs", 216, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/side.rs", 230, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/side.rs", 262, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/side.rs", 374, "Char", "'/'", "let key_style = crate::key_hint::ctrl(KeyCode::Char('/')).spans()[0].style;");
  ("src/chatwidget/tests/slash_commands.rs", 58, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 59, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 60, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 66, "Tab", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 73, "Tab", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 79, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 205, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 239, "Enter", "", "KeyCode::Enter.into(),");
  ("src/chatwidget/tests/slash_commands.rs", 242, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/slash_commands.rs", 246, "Enter", "", "chat.bottom_pane.handle_key_event(KeyCode::Enter.into())");
  ("src/chatwidget/tests/slash_commands.rs", 272, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/slash_commands.rs", 273, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/chatwidget/tests/slash_commands.rs", 346, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 358, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/slash_commands.rs", 360, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/slash_commands.rs", 444, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/slash_commands.rs", 617, "Esc", "", "KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE),");
  ("src/chatwidget/tests/slash_commands.rs", 623, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/chatwidget/tests/slash_commands.rs", 649, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 698, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 871, "Char", "'d'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/slash_commands.rs", 880, "Char", "'d'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/slash_commands.rs", 906, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 917, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 966, "End", "", "chat.handle_key_event(KeyEvent::new(KeyCode::End, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 967, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 968, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 997, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 1057, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 1065, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 1110, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 1223, "Enter", "", "chat.bottom_pane.handle_key_event(KeyCode::Enter.into()),");
  ("src/chatwidget/tests/slash_commands.rs", 1228, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/chatwidget/tests/slash_commands.rs", 1267, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 1299, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/slash_commands.rs", 1300, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 1327, "Char", "'x'", "chat.handle_key_event(KeyCode::Char('x').into());");
  ("src/chatwidget/tests/slash_commands.rs", 1328, "Right", "", "chat.handle_key_event(KeyCode::Right.into());");
  ("src/chatwidget/tests/slash_commands.rs", 1329, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/slash_commands.rs", 1330, "Char", "'.'", "chat.handle_key_event(KeyCode::Char('.').into());");
  ("src/chatwidget/tests/slash_commands.rs", 1409, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/chatwidget/tests/slash_commands.rs", 1414, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/slash_commands.rs", 1460, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/slash_commands.rs", 1486, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 1487, "Backspace", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 1694, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 1713, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 1744, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 1781, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 1816, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 1834, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 1956, "Char", "'u'", "chat.handle_key_event(KeyCode::Char('u').into());");
  ("src/chatwidget/tests/slash_commands.rs", 2012, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 2060, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 2065, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 2133, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 2232, "Char", "'1'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2272, "Char", "'1'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2278, "Char", "'2'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2291, "Char", "'2'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2335, "Char", "key", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(key), KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2355, "Enter", "", "for close_key in [KeyCode::Enter, KeyCode::Esc] {");
  ("src/chatwidget/tests/slash_commands.rs", 2355, "Esc", "", "for close_key in [KeyCode::Enter, KeyCode::Esc] {");
  ("src/chatwidget/tests/slash_commands.rs", 2377, "Enter", "", "if close_key == KeyCode::Enter {");
  ("src/chatwidget/tests/slash_commands.rs", 2448, "Char", "'c'", "chat.handle_key_event(KeyCode::Char('c').into());");
  ("src/chatwidget/tests/slash_commands.rs", 2464, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/chatwidget/tests/slash_commands.rs", 2465, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 2468, "Right", "", "chat.handle_key_event(KeyCode::Right.into());");
  ("src/chatwidget/tests/slash_commands.rs", 2469, "End", "", "chat.handle_key_event(KeyCode::End.into());");
  ("src/chatwidget/tests/slash_commands.rs", 2470, "Char", "'c'", "chat.handle_key_event(KeyCode::Char('c').into());");
  ("src/chatwidget/tests/slash_commands.rs", 2483, "Right", "", "chat.handle_key_event(KeyCode::Right.into());");
  ("src/chatwidget/tests/slash_commands.rs", 2484, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/chatwidget/tests/slash_commands.rs", 2485, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/chatwidget/tests/slash_commands.rs", 2487, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 2498, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/slash_commands.rs", 2502, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 2521, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/slash_commands.rs", 2524, "Char", "'1'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2542, "Tab", "", "KeyCode::Tab");
  ("src/chatwidget/tests/slash_commands.rs", 2544, "Char", "'y'", "KeyCode::Char('y')");
  ("src/chatwidget/tests/slash_commands.rs", 2559, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2581, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2597, "Char", "'1'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2604, "Char", "'2'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2631, "Char", "key", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(key), KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2655, "Char", "'2'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2665, "Char", "'3'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('3'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2684, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2690, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2691, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2707, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2723, "Tab", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2725, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2728, "Char", "'1'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 2946, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 2951, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 3022, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 3025, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/slash_commands.rs", 3030, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 3046, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 3077, "Char", "'o'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/slash_commands.rs", 3112, "Char", "key", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(key), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/slash_commands.rs", 3137, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 3142, "F", "4", "chat.handle_key_event(KeyEvent::new(KeyCode::F(4), KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 3153, "Char", "'c'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/slash_commands.rs", 3171, "Char", "key", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(key), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/slash_commands.rs", 3226, "Char", "'v'", "(KeyCode::Char('v'), KeyModifiers::CONTROL),");
  ("src/chatwidget/tests/slash_commands.rs", 3227, "Char", "'V'", "(KeyCode::Char('V'), KeyModifiers::CONTROL),");
  ("src/chatwidget/tests/slash_commands.rs", 3229, "Char", "'V'", "KeyCode::Char('V'),");
  ("src/chatwidget/tests/slash_commands.rs", 3232, "Char", "'v'", "(KeyCode::Char('v'), KeyModifiers::ALT),");
  ("src/chatwidget/tests/slash_commands.rs", 3247, "Insert", "", "let shift_insert = KeyEvent::new(KeyCode::Insert, KeyModifiers::SHIFT);");
  ("src/chatwidget/tests/slash_commands.rs", 3250, "Char", "'q'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('q')));");
  ("src/chatwidget/tests/slash_commands.rs", 3254, "Insert", "", "text_fallback: Some(KeyCode::Insert),");
  ("src/chatwidget/tests/slash_commands.rs", 3275, "Char", "'o'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/slash_commands.rs", 3282, "Char", "'v'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('v'), KeyModifiers::ALT)),");
  ("src/chatwidget/tests/slash_commands.rs", 3297, "Char", "'v'", "let paste = KeyEvent::new(KeyCode::Char('v'), KeyModifiers::CONTROL);");
  ("src/chatwidget/tests/slash_commands.rs", 3312, "Char", "'x'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('x')));");
  ("src/chatwidget/tests/slash_commands.rs", 3334, "Char", "'o'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::CONTROL)),");
  ("src/chatwidget/tests/slash_commands.rs", 3506, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 3510, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 3530, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 3550, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 3578, "Char", "'c'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/slash_commands.rs", 3584, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 3588, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 3591, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 3604, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 3629, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 3632, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/slash_commands.rs", 3635, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 3651, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 3655, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/chatwidget/tests/slash_commands.rs", 3656, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 3674, "Enter", "", "KeyEvent::from(KeyCode::Enter),");
  ("src/chatwidget/tests/slash_commands.rs", 3675, "Esc", "", "KeyEvent::from(KeyCode::Esc),");
  ("src/chatwidget/tests/slash_commands.rs", 3676, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/chatwidget/tests/slash_commands.rs", 3785, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/chatwidget/tests/slash_commands.rs", 3788, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/slash_commands.rs", 3818, "Tab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/chatwidget/tests/slash_commands.rs", 3905, "Char", "'2'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('2')));");
  ("src/chatwidget/tests/slash_commands.rs", 3906, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/slash_commands.rs", 3917, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/slash_commands.rs", 3918, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/slash_commands.rs", 3932, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/slash_commands.rs", 3933, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/slash_commands.rs", 3947, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/slash_commands.rs", 3973, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/slash_commands.rs", 4019, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/slash_commands.rs", 4046, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/slash_commands.rs", 4078, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/slash_commands.rs", 4091, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/slash_commands.rs", 4108, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/slash_commands.rs", 4177, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/slash_commands.rs", 4233, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/slash_commands.rs", 4261, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/slash_commands.rs", 4474, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/slash_commands.rs", 4506, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/slash_commands.rs", 4548, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/slash_commands.rs", 4636, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/startup_submission_tests.rs", 13, "Char", "ch", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/chatwidget/tests/startup_submission_tests.rs", 46, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/startup_submission_tests.rs", 70, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/chatwidget/tests/startup_submission_tests.rs", 85, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/chatwidget/tests/startup_submission_tests.rs", 165, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/chatwidget/tests/startup_submission_tests.rs", 184, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/chatwidget/tests/startup_submission_tests.rs", 190, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/startup_submission_tests.rs", 224, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/chatwidget/tests/startup_submission_tests.rs", 226, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/chatwidget/tests/startup_submission_tests.rs", 247, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/chatwidget/tests/startup_submission_tests.rs", 265, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/startup_submission_tests.rs", 268, "Char", "'b'", "KeyEvent::new(KeyCode::Char('b'), KeyModifiers::CONTROL),");
  ("src/chatwidget/tests/startup_submission_tests.rs", 269, "Char", "'f'", "KeyEvent::new(KeyCode::Char('f'), KeyModifiers::ALT),");
  ("src/chatwidget/tests/startup_submission_tests.rs", 304, "Esc", "", "KeyEvent::from(KeyCode::Esc),");
  ("src/chatwidget/tests/startup_submission_tests.rs", 313, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/startup_submission_tests.rs", 340, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/startup_submission_tests.rs", 344, "Null", "", "for key in [KeyCode::Null, KeyCode::Left, KeyCode::Right, KeyCode::Enter] {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 344, "Left", "", "for key in [KeyCode::Null, KeyCode::Left, KeyCode::Right, KeyCode::Enter] {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 344, "Right", "", "for key in [KeyCode::Null, KeyCode::Left, KeyCode::Right, KeyCode::Enter] {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 344, "Enter", "", "for key in [KeyCode::Null, KeyCode::Left, KeyCode::Right, KeyCode::Enter] {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 357, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/startup_submission_tests.rs", 387, "Char", "'x'", "for key in [KeyCode::Char('x'), KeyCode::Backspace] {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 387, "Backspace", "", "for key in [KeyCode::Char('x'), KeyCode::Backspace] {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 446, "F", "8", "crate::tui::TuiEvent::Key(KeyCode::F(8).into()),");
  ("src/chatwidget/tests/startup_submission_tests.rs", 469, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/startup_submission_tests.rs", 487, "F", "6", "keymap.composer.submit = vec![crate::key_hint::plain(KeyCode::F(6))];");
  ("src/chatwidget/tests/startup_submission_tests.rs", 489, "F", "6", "chat.handle_restricted_key(KeyCode::F(6).into(), RestrictedInputMode::CloudHandoff);");
  ("src/chatwidget/tests/startup_submission_tests.rs", 506, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/startup_submission_tests.rs", 509, "Char", "'c'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/startup_submission_tests.rs", 514, "F", "6", "chat.handle_restricted_key(KeyCode::F(6).into(), RestrictedInputMode::CloudHandoff);");
  ("src/chatwidget/tests/startup_submission_tests.rs", 519, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/status_and_layout.rs", 186, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/status_and_layout.rs", 237, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/status_and_layout.rs", 244, "Char", "'5'", "chat.handle_key_event(KeyCode::Char('5').into());");
  ("src/chatwidget/tests/status_and_layout.rs", 260, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/status_and_layout.rs", 262, "Char", "'4'", "chat.handle_key_event(KeyCode::Char('4').into());");
  ("src/chatwidget/tests/status_and_layout.rs", 319, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/status_and_layout.rs", 368, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/status_and_layout.rs", 380, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/status_and_layout.rs", 386, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/status_and_layout.rs", 401, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/status_and_layout.rs", 407, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/status_and_layout.rs", 1977, "Enter", "", "for key in [KeyCode::Enter, KeyCode::Esc] {");
  ("src/chatwidget/tests/status_and_layout.rs", 1977, "Esc", "", "for key in [KeyCode::Enter, KeyCode::Esc] {");
  ("src/chatwidget/tests/status_and_layout.rs", 2475, "Char", "'y'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/status_and_layout.rs", 2495, "Char", "'y'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/status_and_layout.rs", 2522, "Char", "'y'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/status_and_layout.rs", 2544, "Char", "'y'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/status_and_layout.rs", 2690, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/status_and_layout.rs", 2706, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/status_and_layout.rs", 2848, "Tab", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/chatwidget/tests/status_and_layout.rs", 2857, "Char", "'c'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/status_and_layout.rs", 2923, "Char", "'c'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/status_and_layout.rs", 2942, "Char", "'x'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/status_and_layout.rs", 2966, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/status_and_layout.rs", 2985, "Esc", "", "KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE),");
  ("src/chatwidget/tests/status_and_layout.rs", 2986, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/chatwidget/tests/status_and_layout.rs", 3075, "Insert", "", "chat.handle_key_event(KeyCode::Insert.into());");
  ("src/chatwidget/tests/status_and_layout.rs", 3077, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/status_and_layout.rs", 3096, "Insert", "", "chat.handle_key_event(KeyCode::Insert.into());");
  ("src/chatwidget/tests/status_and_layout.rs", 3098, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/status_and_layout.rs", 3178, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/status_and_layout.rs", 3298, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 56, "Char", "'c'", "chat.handle_key_event(KeyCode::Char('c').into());");
  ("src/chatwidget/tests/status_command_tests.rs", 62, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 144, "Right", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Right));");
  ("src/chatwidget/tests/status_command_tests.rs", 536, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 613, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 615, "Char", "'j'", "chat.handle_key_event(KeyCode::Char('j').into());");
  ("src/chatwidget/tests/status_command_tests.rs", 617, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 619, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 622, "Down", "", "(KeyCode::Down, &first),");
  ("src/chatwidget/tests/status_command_tests.rs", 623, "Up", "", "(KeyCode::Up, &last),");
  ("src/chatwidget/tests/status_command_tests.rs", 624, "Char", "'k'", "(KeyCode::Char('k'), &last),");
  ("src/chatwidget/tests/status_command_tests.rs", 626, "Right", "", "chat.handle_key_event(KeyCode::Right.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 627, "Left", "", "chat.handle_key_event(KeyCode::Left.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 636, "Char", "'k'", "chat.handle_key_event(KeyCode::Char('k').into());");
  ("src/chatwidget/tests/status_command_tests.rs", 637, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 642, "Right", "", "chat.handle_key_event(KeyCode::Right.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 644, "Right", "", "chat.handle_key_event(KeyCode::Right.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 647, "Char", "'u'", "chat.handle_key_event(KeyCode::Char('u').into());");
  ("src/chatwidget/tests/status_command_tests.rs", 656, "Char", "'j'", "chat.handle_key_event(KeyCode::Char('j').into());");
  ("src/chatwidget/tests/status_command_tests.rs", 657, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 662, "Char", "'k'", "chat.handle_key_event(KeyCode::Char('k').into());");
  ("src/chatwidget/tests/status_command_tests.rs", 663, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 690, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 712, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 714, "Left", "", "chat.handle_key_event(KeyCode::Left.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 718, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 720, "PageDown", "", "chat.handle_key_event(KeyCode::PageDown.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 722, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 726, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 728, "Home", "", "chat.handle_key_event(KeyCode::Home.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 730, "End", "", "chat.handle_key_event(KeyCode::End.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 739, "PageUp", "", "chat.handle_key_event(KeyCode::PageUp.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 740, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 741, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 759, "Char", "'i'", "key_hint::plain(KeyCode::Char('i')),");
  ("src/chatwidget/tests/status_command_tests.rs", 760, "Char", "'u'", "key_hint::plain(KeyCode::Char('u')),");
  ("src/chatwidget/tests/status_command_tests.rs", 762, "Char", "'c'", "keymap.list.move_left = vec![key_hint::plain(KeyCode::Char('c'))];");
  ("src/chatwidget/tests/status_command_tests.rs", 763, "Char", "'n'", "keymap.list.move_down = vec![key_hint::plain(KeyCode::Char('n'))];");
  ("src/chatwidget/tests/status_command_tests.rs", 764, "Char", "'p'", "keymap.list.move_up = vec![key_hint::plain(KeyCode::Char('p'))];");
  ("src/chatwidget/tests/status_command_tests.rs", 765, "Char", "'y'", "keymap.list.accept = vec![key_hint::plain(KeyCode::Char('y'))];");
  ("src/chatwidget/tests/status_command_tests.rs", 775, "Char", "'i'", "chat.handle_key_event(KeyCode::Char('i').into());");
  ("src/chatwidget/tests/status_command_tests.rs", 777, "Char", "'c'", "chat.handle_key_event(KeyCode::Char('c').into());");
  ("src/chatwidget/tests/status_command_tests.rs", 779, "Char", "'u'", "chat.handle_key_event(KeyCode::Char('u').into());");
  ("src/chatwidget/tests/status_command_tests.rs", 787, "Char", "'a'", "chat.handle_key_event(KeyCode::Char('a').into());");
  ("src/chatwidget/tests/status_command_tests.rs", 789, "Char", "'n'", "chat.handle_key_event(KeyCode::Char('n').into());");
  ("src/chatwidget/tests/status_command_tests.rs", 791, "Char", "'y'", "chat.handle_key_event(KeyCode::Char('y').into());");
  ("src/chatwidget/tests/status_command_tests.rs", 804, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 811, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 813, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 814, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 819, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/chatwidget/tests/status_command_tests.rs", 823, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/status_surface_command_tests.rs", 32, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/status_surface_command_tests.rs", 33, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/terminal_program_status.rs", 39, "Char", "'y'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/terminal_title.rs", 164, "Char", "'y'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 25, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 42, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/usage.rs", 164, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 191, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 218, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 219, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 249, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 298, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 299, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 311, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 312, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 328, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 329, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 485, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 539, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 540, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 543, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 546, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 548, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 551, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 553, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 575, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 576, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 577, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 582, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 583, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 617, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 619, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 651, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 654, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 655, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 698, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 744, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 762, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 798, "Char", "'c'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/usage.rs", 915, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 941, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 966, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 967, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 998, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/usage.rs", 1142, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 31, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 38, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 44, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 62, "Char", "'2'", "chat.handle_key_event(KeyCode::Char('2').into());");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 67, "Char", "'1'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 73, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 76, "Char", "'2'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 161, "Char", "character", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(character)));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 163, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 177, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 200, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 210, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 213, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 214, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 224, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 277, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 304, "F", "/*n*/ 3", "keymap.list.accept = vec![key_hint::plain(KeyCode::F(/*n*/ 3))];");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 305, "F", "/*n*/ 2", "keymap.list.cancel = vec![key_hint::plain(KeyCode::F(/*n*/ 2))];");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 317, "Char", "ch", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 325, "F", "/*n*/ 3", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 3)));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 335, "F", "/*n*/ 2", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 2)));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 352, "Char", "'2'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('2')));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 354, "F", "/*n*/ 2", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 2)));");
  ("src/chatwidget/warnings.rs", 152, "Char", "'k'", "&& crate::key_hint::plain(crossterm::event::KeyCode::Char('k')).is_press(*key)");
  ("src/clipboard_copy/worker_tests.rs", 73, "Char", "'v'", "Some(KeyCode::Char('v')),");
  ("src/clipboard_copy/worker_tests.rs", 147, "Char", "'o'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::CONTROL)),");
  ("src/clipboard_copy/worker_tests.rs", 175, "Char", "'t'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL)),");
  ("src/clipboard_copy/worker_tests.rs", 185, "Char", "'v'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('v'), KeyModifiers::CONTROL)),");
  ("src/clipboard_copy/worker_tests.rs", 405, "Char", "'v'", "let ctrl_v = KeyCode::Char('v');");
  ("src/clipboard_copy/worker_tests.rs", 406, "Insert", "", "let shift_insert = KeyCode::Insert;");
  ("src/clipboard_copy/worker_tests.rs", 503, "Enter", "", "KeyCode::Enter");
  ("src/clipboard_copy/worker_tests.rs", 505, "Tab", "", "KeyCode::Tab");
  ("src/clipboard_copy/worker_tests.rs", 645, "Char", "'v'", "let shortcut = Some(KeyCode::Char('v'));");
  ("src/clipboard_copy/worker_tests.rs", 650, "Enter", "", "(shortcut, Some(TuiEvent::Key(KeyCode::Enter.into()))),");
  ("src/clipboard_copy/worker_tests.rs", 676, "Char", "'x'", ".send(TuiEvent::Key(KeyCode::Char('x').into()))");
  ("src/clipboard_copy/worker_tests.rs", 721, "Char", "'x'", "let prefix = KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL);");
  ("src/config_panel/config_panel_tests.rs", 79, "Down", "", ".handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/config_panel/config_panel_tests.rs", 83, "Up", "", ".handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/config_panel/config_panel_tests.rs", 90, "Right", "", ".handle_key_event(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE));");
  ("src/config_panel/config_panel_tests.rs", 105, "Enter", "", "view.handle_key_event(KeyCode::Enter.into());");
  ("src/config_panel/config_panel_tests.rs", 114, "Enter", "", "view.handle_key_event(KeyCode::Enter.into());");
  ("src/config_panel/config_panel_tests.rs", 127, "Left", "", "panel.handle_key_event(KeyCode::Left.into());");
  ("src/config_panel/config_panel_tests.rs", 128, "Char", "'/'", "panel.handle_key_event(KeyCode::Char('/').into());");
  ("src/config_panel/config_panel_tests.rs", 143, "Enter", "", "panel.handle_key_event(KeyCode::Enter.into());");
  ("src/config_panel/config_panel_tests.rs", 147, "Left", "", "panel.handle_key_event(KeyCode::Left.into());");
  ("src/config_panel/config_panel_tests.rs", 148, "Char", "'/'", "panel.handle_key_event(KeyCode::Char('/').into());");
  ("src/config_panel/config_panel_tests.rs", 150, "Enter", "", "panel.handle_key_event(KeyCode::Enter.into());");
  ("src/config_panel/config_panel_tests.rs", 180, "Right", "", "panel.handle_key_event(KeyCode::Right.into());");
  ("src/config_panel/config_panel_tests.rs", 199, "Right", "", "panel.handle_key_event(KeyCode::Right.into());");
  ("src/config_panel/config_panel_tests.rs", 200, "Down", "", "panel.handle_key_event(KeyCode::Down.into());");
  ("src/config_panel/config_panel_tests.rs", 207, "Char", "'/'", "panel.handle_key_event(KeyEvent::from(KeyCode::Char('/')));");
  ("src/config_panel/config_panel_tests.rs", 211, "Right", "", "panel.handle_key_event(KeyEvent::from(KeyCode::Right));");
  ("src/config_panel/config_panel_tests.rs", 214, "Esc", "", "panel.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/config_panel/config_panel_tests.rs", 218, "Char", "'/'", "panel.handle_key_event(KeyEvent::from(KeyCode::Char('/')));");
  ("src/config_panel/config_panel_tests.rs", 220, "Enter", "", "panel.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/config_panel/config_panel_tests.rs", 234, "Char", "'t'", "keymap.accept = vec![crate::key_hint::plain(KeyCode::Char('t'))];");
  ("src/config_panel/config_panel_tests.rs", 235, "Char", "'h'", "keymap.cancel = vec![crate::key_hint::plain(KeyCode::Char('h'))];");
  ("src/config_panel/config_panel_tests.rs", 243, "Char", "'t'", "panel.handle_key_event(KeyEvent::from(KeyCode::Char('t')));");
  ("src/config_panel/config_panel_tests.rs", 251, "Char", "'/'", "panel.handle_key_event(KeyEvent::from(KeyCode::Char('/')));");
  ("src/config_panel/config_panel_tests.rs", 254, "Char", "character", "panel.handle_key_event(KeyEvent::from(KeyCode::Char(character)));");
  ("src/config_panel/config_panel_tests.rs", 267, "Enter", "", "panel.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/config_panel/config_panel_tests.rs", 286, "Char", "'/'", "panel.handle_key_event(KeyEvent::from(KeyCode::Char('/')));");
  ("src/config_panel/config_panel_tests.rs", 288, "Enter", "", "panel.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/config_panel/config_panel_tests.rs", 299, "Right", "", "panel.handle_key_event(KeyCode::Right.into());");
  ("src/config_panel/config_panel_tests.rs", 301, "Char", "'/'", "panel.handle_key_event(KeyCode::Char('/').into());");
  ("src/config_panel/config_panel_tests.rs", 303, "Enter", "", "panel.handle_key_event(KeyCode::Enter.into());");
  ("src/config_panel/config_panel_tests.rs", 321, "Down", "", "picker.handle_key_event(KeyCode::Down.into());");
  ("src/config_panel/config_panel_tests.rs", 322, "Enter", "", "picker.handle_key_event(KeyCode::Enter.into());");
  ("src/config_panel/config_panel_tests.rs", 348, "Enter", "", "picker.handle_key_event(KeyCode::Enter.into());");
  ("src/config_panel/config_panel_tests.rs", 358, "Char", "'/'", "panel.handle_key_event(KeyCode::Char('/').into());");
  ("src/config_panel/config_panel_tests.rs", 360, "Enter", "", "panel.handle_key_event(KeyCode::Enter.into());");
  ("src/config_panel/config_panel_tests.rs", 381, "Down", "", "picker.handle_key_event(KeyCode::Down.into());");
  ("src/config_panel/config_panel_tests.rs", 382, "Enter", "", "picker.handle_key_event(KeyCode::Enter.into());");
  ("src/config_panel/config_panel_tests.rs", 395, "Right", "", "panel.handle_key_event(KeyCode::Right.into());");
  ("src/config_panel/config_panel_tests.rs", 397, "Char", "'/'", "panel.handle_key_event(KeyCode::Char('/').into());");
  ("src/config_panel/config_panel_tests.rs", 399, "Enter", "", "panel.handle_key_event(KeyCode::Enter.into());");
  ("src/config_panel/config_panel_tests.rs", 416, "Down", "", "picker.handle_key_event(KeyCode::Down.into());");
  ("src/config_panel/config_panel_tests.rs", 417, "Enter", "", "picker.handle_key_event(KeyCode::Enter.into());");
  ("src/config_panel/config_panel_tests.rs", 447, "Right", "", "panel.handle_key_event(KeyCode::Right.into());");
  ("src/config_panel/config_panel_tests.rs", 449, "Down", "", "panel.handle_key_event(KeyCode::Down.into());");
  ("src/config_panel/config_panel_tests.rs", 450, "Down", "", "panel.handle_key_event(KeyCode::Down.into());");
  ("src/config_panel/config_panel_tests.rs", 455, "Enter", "", "panel.handle_key_event(KeyCode::Enter.into());");
  ("src/config_panel/config_panel_tests.rs", 472, "Down", "", "picker.handle_key_event(KeyCode::Down.into());");
  ("src/config_panel/config_panel_tests.rs", 473, "Enter", "", "picker.handle_key_event(KeyCode::Enter.into());");
  ("src/config_panel/config_panel_tests.rs", 497, "Down", "", "picker.handle_key_event(KeyCode::Down.into());");
  ("src/config_panel/config_panel_tests.rs", 498, "Enter", "", "picker.handle_key_event(KeyCode::Enter.into());");
  ("src/config_panel/config_panel_tests.rs", 511, "Char", "'/'", "panel.handle_key_event(KeyEvent::from(KeyCode::Char('/')));");
  ("src/config_panel/config_panel_tests.rs", 513, "Enter", "", "panel.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/config_panel/config_panel_tests.rs", 537, "Enter", "", "panel.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/config_panel/config_panel_tests.rs", 568, "BackTab", "", "keymap.accept = vec![crate::key_hint::plain(KeyCode::BackTab)];");
  ("src/config_panel/config_panel_tests.rs", 570, "Char", "'/'", "panel.handle_key_event(KeyEvent::from(KeyCode::Char('/')));");
  ("src/config_panel/config_panel_tests.rs", 572, "BackTab", "", "panel.handle_key_event(KeyEvent::new(KeyCode::BackTab, KeyModifiers::SHIFT));");
  ("src/config_panel/config_panel_tests.rs", 580, "BackTab", "", "crate::key_hint::plain(KeyCode::BackTab)");
  ("src/config_panel/config_panel_tests.rs", 586, "Tab", "", "KeyCode::Tab,");
  ("src/config_panel/config_panel_tests.rs", 596, "Tab", "", "KeyCode::Tab,");
  ("src/config_panel/config_panel_tests.rs", 601, "Esc", "", "panel.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/config_panel/config_panel_tests.rs", 613, "Enter", "", "panel.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/config_panel/config_panel_tests.rs", 617, "Enter", "", "panel.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/config_panel/render.rs", 531, "Char", "'/'", "let search = crate::key_hint::plain(KeyCode::Char('/'));");
  ("src/cwd_prompt.rs", 223, "Char", "'c'", "&& matches!(key_event.code, KeyCode::Char('c') | KeyCode::Char('d'))");
  ("src/cwd_prompt.rs", 223, "Char", "'d'", "&& matches!(key_event.code, KeyCode::Char('c') | KeyCode::Char('d'))");
  ("src/cwd_prompt.rs", 231, "Up", "", "KeyCode::Up | KeyCode::Char('k') => {");
  ("src/cwd_prompt.rs", 231, "Char", "'k'", "KeyCode::Up | KeyCode::Char('k') => {");
  ("src/cwd_prompt.rs", 238, "Down", "", "KeyCode::Down | KeyCode::Char('j') => {");
  ("src/cwd_prompt.rs", 238, "Char", "'j'", "KeyCode::Down | KeyCode::Char('j') => {");
  ("src/cwd_prompt.rs", 245, "Char", "'1'", "KeyCode::Char('1') => self.select(CwdSelection::Session),");
  ("src/cwd_prompt.rs", 246, "Char", "'2'", "KeyCode::Char('2') => self.select(CwdSelection::Current),");
  ("src/cwd_prompt.rs", 247, "Char", "'3'", "KeyCode::Char('3') => self.select(CwdSelection::SessionAndRemember),");
  ("src/cwd_prompt.rs", 248, "Char", "'4'", "KeyCode::Char('4') if self.allow_remember_current => {");
  ("src/cwd_prompt.rs", 251, "Enter", "", "KeyCode::Enter => self.select(self.highlighted),");
  ("src/cwd_prompt.rs", 252, "Esc", "", "KeyCode::Esc => self.select(CwdSelection::Session),");
  ("src/cwd_prompt.rs", 332, "Enter", "", "key_hint::plain(KeyCode::Enter).into(),");
  ("src/cwd_prompt.rs", 334, "Esc", "", "key_hint::plain(KeyCode::Esc).into(),");
  ("src/cwd_prompt.rs", 336, "Char", "'c'", "key_hint::ctrl(KeyCode::Char('c')).into(),");
  ("src/cwd_prompt.rs", 455, "Enter", "", "screen.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/cwd_prompt.rs", 462, "Down", "", "screen.handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/cwd_prompt.rs", 463, "Enter", "", "screen.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/cwd_prompt.rs", 472, "Up", "", "screen.handle_key(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/cwd_prompt.rs", 483, "Esc", "", "screen.handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/cwd_prompt.rs", 498, "Char", "'4'", "screen.handle_key(KeyEvent::new(KeyCode::Char('4'), KeyModifiers::NONE));");
  ("src/cwd_prompt.rs", 500, "Up", "", "screen.handle_key(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/cwd_prompt.rs", 507, "Char", "'c'", "screen.handle_key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/cwd_prompt.rs", 538, "Char", "key", "screen.handle_key(KeyEvent::new(KeyCode::Char(key), KeyModifiers::NONE));");
  ("src/daemon_recovery.rs", 88, "Char", "'c' | 'd'", "&& matches!(key.code, KeyCode::Char('c' | 'd'))");
  ("src/daemon_recovery_tests.rs", 56, "Enter", "", "view.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/daemon_recovery_tests.rs", 60, "Char", "'2'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/daemon_recovery_tests.rs", 63, "Enter", "", "view.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/dot/dot_tests.rs", 169, "Char", "'c'", "matches!(view.handle_key(key(KeyCode::Char('c')), &cells), Some(ViewAction::Copy(text)) if text == \"Ready \240\159\171\161 for review\\nSecond line\\nThird line\")");
  ("src/dot/dot_tests.rs", 171, "Char", "'s'", "view.handle_key(key(KeyCode::Char('s')), &cells);");
  ("src/dot/dot_tests.rs", 172, "Char", "'v'", "view.handle_key(key(KeyCode::Char('v')), &cells);");
  ("src/dot/dot_tests.rs", 173, "Right", "", "view.handle_key(key(KeyCode::Right), &cells);");
  ("src/dot/dot_tests.rs", 175, "Char", "'c'", "matches!(view.handle_key(key(KeyCode::Char('c')), &cells), Some(ViewAction::Copy(text)) if text == \"Re\")");
  ("src/dot/dot_tests.rs", 181, "Char", "'c'", "matches!(view.handle_key(key(KeyCode::Char('c')), &cells), Some(ViewAction::Copy(text)) if text == \"Re\")");
  ("src/dot/dot_tests.rs", 211, "Home", "", "view.handle_key(KeyCode::Home.into(), &cells);");
  ("src/dot/dot_tests.rs", 222, "Esc", "", "view.handle_key(KeyCode::Esc.into(), &cells[1..]),");
  ("src/dot/dot_tests.rs", 254, "Home", "", "for key in [KeyCode::Home, KeyCode::Down, KeyCode::Char('j')] {");
  ("src/dot/dot_tests.rs", 254, "Down", "", "for key in [KeyCode::Home, KeyCode::Down, KeyCode::Char('j')] {");
  ("src/dot/dot_tests.rs", 254, "Char", "'j'", "for key in [KeyCode::Home, KeyCode::Down, KeyCode::Char('j')] {");
  ("src/dot/dot_tests.rs", 259, "Up", "", "view.handle_key(KeyCode::Up.into(), &cells);");
  ("src/dot/dot_tests.rs", 261, "Esc", "", "view.handle_key(KeyCode::Esc.into(), &cells);");
  ("src/dot/dot_tests.rs", 278, "Down", "", "view.handle_key(KeyEvent::from(KeyCode::Down), &cells);");
  ("src/dot/dot_tests.rs", 284, "Char", "'j'", "view.handle_key(KeyEvent::from(KeyCode::Char('j')), &cells);");
  ("src/dot/dot_tests.rs", 293, "Esc", "", "view.handle_key(KeyCode::Esc.into(), &cells);");
  ("src/dot/dot_tests.rs", 342, "Enter", "", "picker.handle_key_event(KeyCode::Enter.into());");
  ("src/dot/dot_tests.rs", 349, "Char", "c", "picker.handle_key_event(KeyCode::Char(c).into());");
  ("src/dot/dot_tests.rs", 351, "Enter", "", "picker.handle_key_event(KeyCode::Enter.into());");
  ("src/dot/dot_tests.rs", 638, "Char", "'c'", "view.handle_key(crossterm::event::KeyCode::Char('c').into(), &cells),");
  ("src/external_agent_config_migration/mod.rs", 527, "Up", "", "KeyCode::Up | KeyCode::Char('k') => self.move_up(),");
  ("src/external_agent_config_migration/mod.rs", 527, "Char", "'k'", "KeyCode::Up | KeyCode::Char('k') => self.move_up(),");
  ("src/external_agent_config_migration/mod.rs", 528, "Down", "", "KeyCode::Down | KeyCode::Char('j') => self.move_down(),");
  ("src/external_agent_config_migration/mod.rs", 528, "Char", "'j'", "KeyCode::Down | KeyCode::Char('j') => self.move_down(),");
  ("src/external_agent_config_migration/mod.rs", 529, "Char", "number @ '1'..='9'", "KeyCode::Char(number @ '1'..='9') => self.select_numbered_action(number),");
  ("src/external_agent_config_migration/mod.rs", 530, "Char", "'c'", "KeyCode::Char('c') if self.view == MigrationView::Summary => self.customize(),");
  ("src/external_agent_config_migration/mod.rs", 531, "Char", "'b'", "KeyCode::Char('b') if self.view == MigrationView::Customize => self.back_to_summary(),");
  ("src/external_agent_config_migration/mod.rs", 532, "Char", "' '", "KeyCode::Char(' ') if self.view == MigrationView::Customize => {");
  ("src/external_agent_config_migration/mod.rs", 535, "Char", "'a'", "KeyCode::Char('a') if self.view == MigrationView::Customize => {");
  ("src/external_agent_config_migration/mod.rs", 538, "Char", "'n'", "KeyCode::Char('n') if self.view == MigrationView::Customize => {");
  ("src/external_agent_config_migration/mod.rs", 541, "Enter", "", "KeyCode::Enter => self.confirm_selection(),");
  ("src/external_agent_config_migration/mod.rs", 542, "Esc", "", "KeyCode::Esc => match self.view {");
  ("src/external_agent_config_migration/mod.rs", 708, "Char", "'c' | 'd'", "matches!(key_event.code, KeyCode::Char('c' | 'd'))");
  ("src/external_agent_config_migration/mod.rs", 1007, "Enter", "", "screen.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/external_agent_config_migration/mod.rs", 1026, "Char", "'c'", "screen.handle_key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE));");
  ("src/external_agent_config_migration/mod.rs", 1027, "Char", "' '", "screen.handle_key(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::NONE));");
  ("src/external_agent_config_migration/mod.rs", 1028, "Char", "'b'", "screen.handle_key(KeyEvent::new(KeyCode::Char('b'), KeyModifiers::NONE));");
  ("src/external_agent_config_migration/mod.rs", 1029, "Char", "'1'", "screen.handle_key(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/external_agent_config_migration/mod.rs", 1052, "Esc", "", "screen.handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/external_agent_config_migration/mod.rs", 1068, "Char", "'c'", "screen.handle_key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE));");
  ("src/external_agent_config_migration/mod.rs", 1069, "Char", "'n'", "screen.handle_key(KeyEvent::new(KeyCode::Char('n'), KeyModifiers::NONE));");
  ("src/external_agent_config_migration/mod.rs", 1070, "Char", "'b'", "screen.handle_key(KeyEvent::new(KeyCode::Char('b'), KeyModifiers::NONE));");
  ("src/external_agent_config_migration/mod.rs", 1071, "Char", "'1'", "screen.handle_key(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/external_agent_config_migration/mod.rs", 1086, "Enter", "", "screen.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/external_agent_config_migration/mod.rs", 1095, "Char", "'c'", "for key_code in [KeyCode::Char('c'), KeyCode::Char('d')] {");
  ("src/external_agent_config_migration/mod.rs", 1095, "Char", "'d'", "for key_code in [KeyCode::Char('c'), KeyCode::Char('d')] {");
  ("src/external_agent_config_migration/mod.rs", 1120, "Char", "'1'", "proceed_screen.handle_key(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/external_agent_config_migration/mod.rs", 1132, "Char", "'2'", "customize_screen.handle_key(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/external_agent_config_migration/mod.rs", 1134, "Char", "'1'", "customize_screen.handle_key(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/external_agent_config_migration/mod.rs", 1143, "Char", "'3'", "skip_screen.handle_key(KeyEvent::new(KeyCode::Char('3'), KeyModifiers::NONE));");
  ("src/external_agent_config_migration/mod.rs", 1160, "Char", "' '", "screen.handle_key(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::NONE));");
  ("src/external_agent_config_migration/render.rs", 175, "Up", "", "key_hint::plain(KeyCode::Up).into(),");
  ("src/external_agent_config_migration/render.rs", 177, "Down", "", "key_hint::plain(KeyCode::Down).into(),");
  ("src/external_agent_config_migration/render.rs", 179, "Enter", "", "key_hint::plain(KeyCode::Enter).into(),");
  ("src/external_agent_config_migration/render.rs", 186, "Enter", "", "key_hint::plain(KeyCode::Enter).into(),");
  ("src/external_agent_config_migration/render.rs", 188, "Up", "", "key_hint::plain(KeyCode::Up).into(),");
  ("src/external_agent_config_migration/render.rs", 190, "Down", "", "key_hint::plain(KeyCode::Down).into(),");
  ("src/external_agent_config_migration/render.rs", 197, "Up", "", "key_hint::plain(KeyCode::Up).into(),");
  ("src/external_agent_config_migration/render.rs", 199, "Down", "", "key_hint::plain(KeyCode::Down).into(),");
  ("src/external_agent_config_migration/render.rs", 201, "Char", "' '", "key_hint::plain(KeyCode::Char(' ')).into(),");
  ("src/external_agent_config_migration/source.rs", 109, "Char", "'c'", "&& matches!(key_event.code, KeyCode::Char('c') | KeyCode::Char('d'))");
  ("src/external_agent_config_migration/source.rs", 109, "Char", "'d'", "&& matches!(key_event.code, KeyCode::Char('c') | KeyCode::Char('d'))");
  ("src/external_agent_config_migration/source.rs", 115, "Up", "", "KeyCode::Up | KeyCode::Char('k') => self.move_highlight(/*delta*/ -1),");
  ("src/external_agent_config_migration/source.rs", 115, "Char", "'k'", "KeyCode::Up | KeyCode::Char('k') => self.move_highlight(/*delta*/ -1),");
  ("src/external_agent_config_migration/source.rs", 116, "Down", "", "KeyCode::Down | KeyCode::Char('j') => self.move_highlight(/*delta*/ 1),");
  ("src/external_agent_config_migration/source.rs", 116, "Char", "'j'", "KeyCode::Down | KeyCode::Char('j') => self.move_highlight(/*delta*/ 1),");
  ("src/external_agent_config_migration/source.rs", 117, "Char", "character", "KeyCode::Char(character) if character.is_ascii_digit() => {");
  ("src/external_agent_config_migration/source.rs", 126, "Enter", "", "KeyCode::Enter => self.select(self.highlighted_idx),");
  ("src/external_agent_config_migration/source.rs", 127, "Esc", "", "KeyCode::Esc => self.cancel(),");
  ("src/external_agent_config_migration/source.rs", 195, "Enter", "", "key_hint::plain(KeyCode::Enter).into(),");
  ("src/external_agent_config_migration/source.rs", 197, "Esc", "", "key_hint::plain(KeyCode::Esc).into(),");
  ("src/external_agent_config_migration/source_tests.rs", 30, "Down", "", "screen.handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/external_agent_config_migration/source_tests.rs", 31, "Enter", "", "screen.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/external_agent_config_migration/source_tests.rs", 41, "Esc", "", "screen.handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/footer_hint_tests.rs", 46, "Char", "'s'", "crate::key_hint::plain(crossterm::event::KeyCode::Char('s')).into(),");
  ("src/footer_selection_tests.rs", 97, "Left", "", "selection.handle_event(&TuiEvent::Key(KeyCode::Left.into()), &buffer);");
  ("src/footer_selection_tests.rs", 101, "Enter", "", "selection.handle_event(&TuiEvent::Key(KeyCode::Enter.into()), &buffer),");
  ("src/footer_selection_tests.rs", 104, "Right", "", "selection.handle_event(&TuiEvent::Key(KeyCode::Right.into()), &buffer);");
  ("src/footer_selection_tests.rs", 116, "Char", "'f'", "&TuiEvent::Key(KeyEvent::new(KeyCode::Char('f'), KeyModifiers::CONTROL)),");
  ("src/history_cell/computer_activity.rs", 256, "Char", "'t'", "crate::key_hint::ctrl(crossterm::event::KeyCode::Char('t')).display_label()");
  ("src/key_hint.rs", 111, "BackTab", "", "if self.key == KeyCode::BackTab {");
  ("src/key_hint.rs", 112, "Tab", "", "return Self::new(KeyCode::Tab, self.modifiers | KeyModifiers::SHIFT).display_label();");
  ("src/key_hint.rs", 125, "Backspace", "", "KeyCode::Backspace => \"backspace\".to_string(),");
  ("src/key_hint.rs", 127, "Delete", "", "KeyCode::Delete => \"del\".to_string(),");
  ("src/key_hint.rs", 128, "Enter", "", "KeyCode::Enter => \"enter\".to_string(),");
  ("src/key_hint.rs", 129, "Char", "' '", "KeyCode::Char(' ') => \"space\".to_string(),");
  ("src/key_hint.rs", 130, "Up", "", "KeyCode::Up => \"\226\134\145\".to_string(),");
  ("src/key_hint.rs", 131, "Down", "", "KeyCode::Down => \"\226\134\147\".to_string(),");
  ("src/key_hint.rs", 132, "Left", "", "KeyCode::Left => \"\226\134\144\".to_string(),");
  ("src/key_hint.rs", 133, "Right", "", "KeyCode::Right => \"\226\134\146\".to_string(),");
  ("src/key_hint.rs", 134, "PageUp", "", "KeyCode::PageUp => \"pgup\".to_string(),");
  ("src/key_hint.rs", 135, "PageDown", "", "KeyCode::PageDown => \"pgdn\".to_string(),");
  ("src/key_hint.rs", 172, "Char", "'5'", "(KeyCode::Char('5'), KeyModifiers::CONTROL) => ctrl(KeyCode::Char(']')).parts(),");
  ("src/key_hint.rs", 172, "Char", "']'", "(KeyCode::Char('5'), KeyModifiers::CONTROL) => ctrl(KeyCode::Char(']')).parts(),");
  ("src/key_hint.rs", 186, "BackTab", "", "KeyCode::BackTab => KeyCode::Tab,");
  ("src/key_hint.rs", 186, "Tab", "", "KeyCode::BackTab => KeyCode::Tab,");
  ("src/key_hint.rs", 201, "Char", "active", "let (KeyCode::Char(active), Some((base @ ('c' | 'd'), KeyModifiers::CONTROL))) =");
  ("src/key_hint.rs", 207, "Char", "base", "code: KeyCode::Char(base),");
  ("src/key_hint.rs", 217, "BackTab", "", "if key == KeyCode::BackTab || (key == KeyCode::Tab && modifiers.contains(KeyModifiers::SHIFT)) {");
  ("src/key_hint.rs", 217, "Tab", "", "if key == KeyCode::BackTab || (key == KeyCode::Tab && modifiers.contains(KeyModifiers::SHIFT)) {");
  ("src/key_hint.rs", 219, "BackTab", "", "return (KeyCode::BackTab, modifiers);");
  ("src/key_hint.rs", 221, "Char", "ch", "let KeyCode::Char(ch) = key else {");
  ("src/key_hint.rs", 227, "Char", "ctrl_char", "return normalize_key_parts(KeyCode::Char(ctrl_char), KeyModifiers::CONTROL);");
  ("src/key_hint.rs", 231, "Char", "ch.to_ascii_lowercase()", "return (KeyCode::Char(ch.to_ascii_lowercase()), modifiers);");
  ("src/key_hint.rs", 243, "Char", "ch", "if let KeyCode::Char(ch) = key");
  ("src/key_hint.rs", 255, "Char", "lower", "return (KeyCode::Char(lower), modifiers);");
  ("src/key_hint.rs", 299, "Char", "ch", "code: KeyCode::Char(ch),");
  ("src/key_hint.rs", 395, "Char", "'k'", "let binding = ctrl(KeyCode::Char('k'));");
  ("src/key_hint.rs", 396, "Char", "'k'", "let press = KeyEvent::new(KeyCode::Char('k'), KeyModifiers::CONTROL);");
  ("src/key_hint.rs", 405, "Char", "'k'", "let wrong_modifiers = KeyEvent::new(KeyCode::Char('k'), KeyModifiers::NONE);");
  ("src/key_hint.rs", 415, "Char", "'a'", "let bindings = [plain(KeyCode::Char('a')), ctrl(KeyCode::Char('b'))];");
  ("src/key_hint.rs", 415, "Char", "'b'", "let bindings = [plain(KeyCode::Char('a')), ctrl(KeyCode::Char('b'))];");
  ("src/key_hint.rs", 417, "Char", "'a'", "assert!(bindings.is_pressed(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE)));");
  ("src/key_hint.rs", 418, "Char", "'b'", "assert!(bindings.is_pressed(KeyEvent::new(KeyCode::Char('b'), KeyModifiers::CONTROL)));");
  ("src/key_hint.rs", 419, "Char", "'c'", "assert!(!bindings.is_pressed(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE)));");
  ("src/key_hint.rs", 425, "Char", "'j'", "KeyCode::Char('j'),");
  ("src/key_hint.rs", 432, "Char", "'a'", "let binding = shift(KeyCode::Char('a'));");
  ("src/key_hint.rs", 434, "Char", "'a'", "assert!(binding.is_press(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::SHIFT)));");
  ("src/key_hint.rs", 435, "Char", "'A'", "assert!(binding.is_press(KeyEvent::new(KeyCode::Char('A'), KeyModifiers::NONE)));");
  ("src/key_hint.rs", 436, "Char", "'A'", "assert!(binding.is_press(KeyEvent::new(KeyCode::Char('A'), KeyModifiers::SHIFT)));");
  ("src/key_hint.rs", 442, "Char", "'i'", "KeyCode::Char('i'),");
  ("src/key_hint.rs", 446, "Char", "'I'", "assert!(binding.is_press(KeyEvent::new(KeyCode::Char('I'), KeyModifiers::CONTROL)));");
  ("src/key_hint.rs", 451, "Char", "'o'", "let binding = shift(KeyCode::Char('o'));");
  ("src/key_hint.rs", 453, "Char", "'o'", "assert!(!binding.is_press(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::NONE)));");
  ("src/key_hint.rs", 454, "Char", "'P'", "assert!(!binding.is_press(KeyEvent::new(KeyCode::Char('P'), KeyModifiers::NONE)));");
  ("src/key_hint.rs", 459, "Char", "'p'", "let binding = ctrl(KeyCode::Char('p'));");
  ("src/key_hint.rs", 461, "Char", "'\\u{0010}'", "assert!(binding.is_press(KeyEvent::new(KeyCode::Char('\\u{0010}'), KeyModifiers::NONE)));");
  ("src/key_hint.rs", 462, "Char", "'\\u{0010}'", "assert!(!binding.is_press(KeyEvent::new(KeyCode::Char('\\u{0010}'), KeyModifiers::ALT)));");
  ("src/key_hint.rs", 504, "Char", "ctrl_char", "ctrl(KeyCode::Char(ctrl_char))");
  ("src/key_hint.rs", 505, "Char", "c0_char", ".is_press(KeyEvent::new(KeyCode::Char(c0_char), KeyModifiers::NONE)),");
  ("src/key_hint.rs", 509, "Char", "ctrl_char", "!ctrl(KeyCode::Char(ctrl_char))");
  ("src/key_hint.rs", 510, "Char", "c0_char", ".is_press(KeyEvent::new(KeyCode::Char(c0_char), KeyModifiers::ALT)),");
  ("src/key_hint.rs", 519, "Char", "'['", "!ctrl(KeyCode::Char('['))");
  ("src/key_hint.rs", 520, "Char", "'\\u{001b}'", ".is_press(KeyEvent::new(KeyCode::Char('\\u{001b}'), KeyModifiers::NONE,))");
  ("src/key_hint.rs", 523, "Char", "'?'", "!ctrl(KeyCode::Char('?'))");
  ("src/key_hint.rs", 524, "Char", "'\\u{007f}'", ".is_press(KeyEvent::new(KeyCode::Char('\\u{007f}'), KeyModifiers::NONE,))");
  ("src/key_hint.rs", 531, "Char", "'r'", "ctrl(KeyCode::Char('r'))");
  ("src/key_hint.rs", 532, "Char", "'\\u{0012}'", ".is_press(KeyEvent::new(KeyCode::Char('\\u{0012}'), KeyModifiers::NONE))");
  ("src/key_hint.rs", 535, "Char", "'s'", "ctrl(KeyCode::Char('s'))");
  ("src/key_hint.rs", 536, "Char", "'\\u{0013}'", ".is_press(KeyEvent::new(KeyCode::Char('\\u{0013}'), KeyModifiers::NONE))");
  ("src/key_hint.rs", 543, "Char", "'v'", "ctrl_alt(KeyCode::Char('v')).parts(),");
  ("src/key_hint.rs", 545, "Char", "'v'", "KeyCode::Char('v'),");
  ("src/key_hint_label_tests.rs", 20, "Char", "'t'", "let prefix = KeyBinding::new(KeyCode::Char('t'), modifiers);");
  ("src/key_hint_label_tests.rs", 23, "Enter", "", "completion: plain(KeyCode::Enter),");
  ("src/keymap/chords/leader_defaults.rs", 29, "Char", "", "use KeyCode::Char;");
  ("src/keymap/chords/leader_defaults.rs", 40, "Left", "", "(Global, \"focus_pane_left\", KeyCode::Left, \"left\"),");
  ("src/keymap/chords/leader_defaults.rs", 42, "Right", "", "(Global, \"focus_pane_right\", KeyCode::Right, \"right\"),");
  ("src/keymap/chords/leader_defaults.rs", 53, "BackTab", "", "(Global, \"sidebar_up\", KeyCode::BackTab, \"shift-tab\"),");
  ("src/keymap/chords/leader_defaults.rs", 54, "Tab", "", "(Global, \"sidebar_down\", KeyCode::Tab, \"tab\"),");
  ("src/keymap/chords/leader_defaults.rs", 55, "Up", "", "(Global, \"sidebar_up\", KeyCode::Up, \"up\"),");
  ("src/keymap/chords/leader_defaults.rs", 57, "Down", "", "(Global, \"sidebar_down\", KeyCode::Down, \"down\"),");
  ("src/keymap/chords.rs", 41, "Char", "'c'", "(\"cancel\", ctrl(KeyCode::Char('c'))),");
  ("src/keymap/chords.rs", 42, "Char", "'t'", "(\"resume_picker.toggle_transcript\", ctrl(KeyCode::Char('t'))),");
  ("src/keymap/chords.rs", 43, "Char", "'e'", "(\"resume_picker.toggle_expansion\", ctrl(KeyCode::Char('e'))),");
  ("src/keymap/chords.rs", 44, "Char", "'o'", "(\"resume_picker.toggle_density\", ctrl(KeyCode::Char('o'))),");
  ("src/keymap/chords.rs", 186, "F", "_", "(!native_chat && !matches!(prefix.parts().0, KeyCode::F(_)))");
  ("src/keymap/chords.rs", 380, "Char", "'c' | 'C' | 'd' | 'D'", "&& matches!(code, KeyCode::Char('c' | 'C' | 'd' | 'D')))");
  ("src/keymap/chords.rs", 383, "Char", "ch", "&& matches!(code, KeyCode::Char(ch) if !ch.is_ascii()))");
  ("src/keymap/chords.rs", 487, "Char", "'g'", "let g = crate::key_hint::plain(KeyCode::Char('g'));");
  ("src/keymap/chords.rs", 789, "Esc", "", "if crate::key_hint::plain(KeyCode::Esc).is_press(key_event)");
  ("src/keymap/chords.rs", 864, "F", "function_key", "KeyCode::F(function_key),");
  ("src/keymap/chords.rs", 878, "F", "FIRST_DISPATCH_FUNCTION_KEY..=LAST_DISPATCH_FUNCTION_KEY", "KeyCode::F(FIRST_DISPATCH_FUNCTION_KEY..=LAST_DISPATCH_FUNCTION_KEY),");
  ("src/keymap/chords.rs", 887, "F", "FIRST_DISPATCH_FUNCTION_KEY..=LAST_DISPATCH_FUNCTION_KEY", "KeyCode::F(FIRST_DISPATCH_FUNCTION_KEY..=LAST_DISPATCH_FUNCTION_KEY)");
  ("src/keymap/chords.rs", 892, "Char", "'/'", "let ctrl_slash = crate::key_hint::ctrl(KeyCode::Char('/'));");
  ("src/keymap/chords.rs", 893, "Char", "'7'", "let ctrl_seven = crate::key_hint::ctrl(KeyCode::Char('7'));");
  ("src/keymap/chords.rs", 921, "Char", "'7'", "if binding.parts() == crate::key_hint::ctrl(KeyCode::Char('7')).parts() {");
  ("src/keymap/chords.rs", 922, "Char", "'/'", "crate::key_hint::ctrl(KeyCode::Char('/'))");
  ("src/keymap/chords.rs", 1002, "Char", "_", "if matches!(prefix_key, KeyCode::Char(_))");
  ("src/keymap/chords.rs", 1013, "Char", "_", "if matches!(prefix_key, KeyCode::Char(_))");
  ("src/keymap/chords.rs", 1034, "Char", "'0'", "&& binding.chord.prefix.parts() == (KeyCode::Char('0'), KeyModifiers::NONE))");
  ("src/keymap/chords.rs", 1037, "Char", "'0'..='9'", "(KeyCode::Char('0'..='9'), KeyModifiers::NONE)");
  ("src/keymap/chords.rs", 1057, "Esc", "", "if strokes.contains(&(KeyCode::Esc, KeyModifiers::NONE)) {");
  ("src/keymap/chords.rs", 1065, "Backspace", "", "&& binding.chord.prefix.parts() == (KeyCode::Backspace, KeyModifiers::NONE)");
  ("src/keymap/chords.rs", 1074, "Char", "'z'", "if strokes.contains(&crate::key_hint::ctrl(KeyCode::Char('z')).parts()) {");
  ("src/keymap/chords.rs", 1100, "Char", "'c'", "|| reserved.parts() == ctrl(KeyCode::Char('c')).parts())");
  ("src/keymap/chords_tests.rs", 67, "Char", "'x'", "key_hint::ctrl(KeyCode::Char('x')),");
  ("src/keymap/chords_tests.rs", 133, "Char", "'t'", "vec![key_hint::ctrl(KeyCode::Char('t'))]");
  ("src/keymap/chords_tests.rs", 155, "Char", "'g'", "let g = key_event(key_hint::plain(KeyCode::Char('g')));");
  ("src/keymap/chords_tests.rs", 172, "Char", "'g'", "&& binding.chord.prefix == key_hint::plain(KeyCode::Char('g'))");
  ("src/keymap/chords_tests.rs", 173, "Char", "'g'", "&& binding.chord.completion == key_hint::plain(KeyCode::Char('g'))");
  ("src/keymap/chords_tests.rs", 207, "Char", "'g'", ".is_pressed(key_event(key_hint::plain(KeyCode::Char('g'))))");
  ("src/keymap/chords_tests.rs", 219, "Home", "", "assert!(runtime.vim_normal.jump_top.is_pressed(KeyCode::Home.into()));");
  ("src/keymap/chords_tests.rs", 223, "Char", "'x'", "&& binding.chord.prefix == key_hint::ctrl(KeyCode::Char('x'))");
  ("src/keymap/chords_tests.rs", 224, "Char", "'g'", "&& binding.chord.completion == key_hint::plain(KeyCode::Char('g'))");
  ("src/keymap/chords_tests.rs", 464, "Char", "'x'", "key_event(key_hint::ctrl(KeyCode::Char('x'))),");
  ("src/keymap/chords_tests.rs", 480, "Char", "'t'", "key_event(key_hint::ctrl(KeyCode::Char('t'))),");
  ("src/keymap/chords_tests.rs", 499, "Char", "'t'", "key_event(key_hint::ctrl(KeyCode::Char('t'))),");
  ("src/keymap/chords_tests.rs", 500, "Char", "'t'", "key_event(key_hint::ctrl(KeyCode::Char('t'))),");
  ("src/keymap/chords_tests.rs", 506, "Char", "'x'", "key_event(key_hint::ctrl(KeyCode::Char('x'))),");
  ("src/keymap/chords_tests.rs", 507, "Home", "", "KeyEvent::new(KeyCode::Home, crossterm::event::KeyModifiers::NONE),");
  ("src/keymap/chords_tests.rs", 513, "Char", "'x'", "key_event(key_hint::ctrl(KeyCode::Char('x'))),");
  ("src/keymap/chords_tests.rs", 514, "Home", "", "KeyEvent::new(KeyCode::Home, crossterm::event::KeyModifiers::NONE),");
  ]

let count_variant variant =
  List.length
    (List.filter
       (fun (_, _, v, _, _) -> v = variant)
       embodied_entries)

let count_category category =
  List.length
    (List.filter
       (fun (_, _, v, _, _) ->
         K.category_of_variant v = category)
       embodied_entries)

let distinct_files =
  List.sort_uniq String.compare
    (List.map (fun (path, _, _, _, _) -> path) embodied_entries)

(* Production deviation fixed this round:
   goal_files.rs materialize_goal_draft rejects a blank
   objective at line 46 and trims the expanded objective
   at line 84 with Rust str::trim (Unicode White_Space);
   Codex_git_goal_status_format_surface
   .materialize_goal_draft tested blankness and trimmed
   with OCaml String.trim (ASCII whitespace only), so an
   NBSP-only or ideographic-space-only goal objective
   was accepted and Unicode padding survived into the
   stored objective.  Negative probe: Unicode-blank
   objectives are rejected as empty, while a real
   objective padded with NBSP / ideographic space is
   stored trimmed. *)
let goal_objective_unicode_trim_pin =
  let module G = Codex_git_goal_status_format_surface in
  let nbsp = "\194\160" in
  let ideo = "\227\128\128" in
  let draft =
    { G.objective = ""; G.placeholders = [];
      G.local_images = []; G.remote_image_urls = [] }
  in
  let materialize expanded_objective =
    G.materialize_goal_draft ~max_chars:1000
      ~expanded_objective draft ~output_dir:"/tmp"
  in
  materialize nbsp
  = Error "Goal objective must not be empty."
  && materialize ideo
     = Error "Goal objective must not be empty."
  && materialize (nbsp ^ "ship it" ^ ideo)
     = Ok ("ship it", None, [])

let key_code_review_mode_keymap_chords_pin =
  List.length embodied_entries = 700
  && count_variant "Char" = 252
  && count_variant "Enter" = 192
  && count_variant "Esc" = 75
  && count_variant "Down" = 46
  && count_variant "Up" = 39
  && count_variant "F" = 20
  && count_variant "Right" = 19
  && count_variant "Tab" = 17
  && count_variant "Left" = 8
  && count_variant "BackTab" = 8
  && count_variant "Home" = 6
  && count_variant "Insert" = 5
  && count_variant "Backspace" = 4
  && count_variant "End" = 3
  && count_variant "PageDown" = 2
  && count_variant "PageUp" = 2
  && count_variant "Null" = 1
  && count_variant "Delete" = 1
  && List.length distinct_files = 34
  && (match embodied_entries with
      | (path, line, variant, arg, _) :: _ ->
          path = "src/chatwidget/tests/review_mode.rs"
          && line = 505 && variant = "Enter" && arg = ""
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, variant, arg, _ ->
          path = "src/keymap/chords_tests.rs"
          && line = 514 && variant = "Home" && arg = ""
      | exception _ -> false)
  && count_category K.Character_key = 252
  && count_category K.Confirm_key = 192
  && count_category K.Cancel_key = 75
  && count_category K.Navigation_key = 125
  && count_category K.Editing_key = 10
  && count_category K.Focus_key = 25
  && count_category K.Function_key = 20
  && count_category K.Modifier_key = 0
  && count_category K.System_key = 0
  && count_category K.Placeholder_key = 1
  && List.for_all
       (fun (_, _, variant, arg, _) ->
         match K.category_of_variant variant with
         | K.Unknown_variant _ -> false
         | _ -> K.code_of_occurrence variant arg <> None)
       embodied_entries
  && goal_objective_unicode_trim_pin
