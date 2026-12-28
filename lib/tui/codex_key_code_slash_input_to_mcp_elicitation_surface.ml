(* Key-code occurrence semantics surface: fifth embodied
   chunk of the key-event branch census opened in round
   fifty-eight.  Upstream codex-rs/tui at 52baeae; census
   definition in codex_key_code_census_registry (every
   named-variant KeyCode occurrence, path-component order,
   then line, then column; 7,416 in 399 files).  This
   chunk embodies occurrences 2,801..3,500
   (src/bottom_pane/chat_composer/slash_input.rs:855
   KeyCode::Tab ..
   src/bottom_pane/mcp_server_elicitation.rs:2307
   KeyCode::Char('3'); Char 286, Enter 150, Esc 86,
   Tab 42, Backspace 34, Up 22, Down 19, F 14, Left 10,
   Delete 10, PageDown 9, Home 5, PageUp 5, Right 4,
   End 3, Null 1) across 23 files, each entry carrying
   source, line, variant, parenthesised argument and
   trimmed source line.  Category classification and the
   Codex_key.code mapping are reused from the round
   fifty-eight surface.  ococ overlap: tui_notty /
   tui_input key mapping registered only, no
   replacement. *)

module K = Codex_key_code_activation_to_dots_reader_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/bottom_pane/chat_composer/slash_input.rs", 855, "Tab", "", "assert_eq!(press(&mut composer, KeyCode::Tab), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 859, "Tab", "", "press(&mut composer, KeyCode::Tab),");
  ("src/bottom_pane/chat_composer/slash_input.rs", 868, "Tab", "", "let result = press(&mut composer, KeyCode::Tab);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 879, "Down", "", "assert_eq!(press(&mut composer, KeyCode::Down), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 880, "Tab", "", "assert_eq!(press(&mut composer, KeyCode::Tab), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 883, "Enter", "", "press(&mut composer, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/slash_input.rs", 891, "Tab", "", "assert_eq!(press(&mut composer, KeyCode::Tab), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 894, "Enter", "", "assert_eq!(press(&mut composer, KeyCode::Enter), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 898, "Tab", "", "assert_eq!(press(&mut composer, KeyCode::Tab), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 921, "Tab", "", "assert_eq!(press(&mut composer, KeyCode::Tab), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 934, "Tab", "", "assert_eq!(press(&mut composer, KeyCode::Tab), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 951, "Tab", "", "press(&mut composer, KeyCode::Tab),");
  ("src/bottom_pane/chat_composer/slash_input.rs", 971, "Char", "'/'", "assert_eq!(press(&mut composer, KeyCode::Char('/')), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 980, "Esc", "", "assert_eq!(press(&mut composer, KeyCode::Esc), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 992, "Tab", "", "assert_eq!(press(&mut composer, KeyCode::Tab), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 998, "Enter", "", "press(&mut composer, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/slash_input.rs", 1011, "Enter", "", "press(&mut composer, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/slash_input.rs", 1031, "Enter", "", "press(&mut composer, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/slash_input.rs", 1038, "Tab", "", "assert_eq!(press(&mut composer, KeyCode::Tab), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 1053, "Tab", "", "assert_eq!(press(&mut composer, KeyCode::Tab), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 1061, "Tab", "", "assert_eq!(press(&mut composer, KeyCode::Tab), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 1066, "Enter", "", "press(&mut composer, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 116, "Char", "'x'", "composer.handle_input_basic_with_time(KeyCode::Char('x').into(), now);");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 146, "Tab", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 182, "Char", "'g'", "prefix: key_hint::ctrl(KeyCode::Char('g')),");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 183, "Char", "'g'", "completion: key_hint::ctrl(KeyCode::Char('g')),");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 189, "Char", "'x'", "prefix: key_hint::ctrl(KeyCode::Char('x')),");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 190, "Enter", "", "completion: key_hint::plain(KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/sparkle.rs", 157, "Char", "'/'", "&& !(key.code == KeyCode::Char('/')");
  ("src/bottom_pane/chat_composer/sparkle.rs", 198, "Char", "ch", "if let KeyCode::Char(ch) = key.code");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 109, "Char", "ch", "key(pane, KeyCode::Char(ch));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 156, "Char", "'x'", "key(&mut pane, KeyCode::Char('x'));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 231, "Char", "'x'", "KeyCode::Char('x'),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 232, "Char", "'?'", "KeyCode::Char('?'),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 233, "Esc", "", "KeyCode::Esc,");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 234, "Left", "", "KeyCode::Left,");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 245, "Char", "'x'", "if input == KeyCode::Char('x') {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 263, "Char", "'?'", "KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 267, "Char", "'?'", "KeyEvent::new(KeyCode::Char('?'), KeyModifiers::SHIFT),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 271, "Char", "'q'", "KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 275, "Char", "'?'", "KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 281, "Char", "'q'", "vec![crate::key_hint::plain(KeyCode::Char('q'))];");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 309, "Enter", "", "key(&mut pane, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 332, "Char", "'q'", "vec![crate::key_hint::plain(KeyCode::Char('q'))];");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 335, "Char", "'c'", "crate::key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 339, "Char", "'?'", "key(&mut pane, KeyCode::Char('?'));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 350, "Backspace", "", "key(&mut pane, KeyCode::Backspace);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 353, "Enter", "", "key(&mut pane, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 381, "Char", "'?'", "KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 385, "Char", "'?'", "KeyEvent::new(KeyCode::Char('?'), KeyModifiers::SHIFT),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 389, "Char", "'q'", "KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 396, "Char", "'q'", "vec![crate::key_hint::plain(KeyCode::Char('q'))];");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 440, "Char", "'?'", "key(&mut waiting, KeyCode::Char('?'));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 444, "Char", "'?'", "key(&mut waiting, KeyCode::Char('?'));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 452, "Backspace", "", "key(&mut literal, KeyCode::Backspace);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 474, "Null", "", "for key in [KeyCode::Null, KeyCode::Enter, KeyCode::Tab] {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 474, "Enter", "", "for key in [KeyCode::Null, KeyCode::Enter, KeyCode::Tab] {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 474, "Tab", "", "for key in [KeyCode::Null, KeyCode::Enter, KeyCode::Tab] {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 482, "Char", "'x'", "KeyCode::Char('x'),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 495, "Char", "ch", "KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 503, "Backspace", "", "KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 541, "Enter", "", "key(&mut pane, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 546, "Backspace", "", "key(&mut pane, KeyCode::Backspace);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 602, "Char", "'r'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 610, "Enter", "", "key(&mut pane, KeyCode::Enter);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 615, "Esc", "", "key(&mut pane, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 657, "Char", "'r'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 669, "Esc", "", "key(&mut pane, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 671, "Enter", "", "key(&mut pane, KeyCode::Enter);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 717, "Char", "'/'", "key(&mut pane, KeyCode::Char('/'));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 721, "Char", "'r'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 733, "Esc", "", "key(&mut pane, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 738, "Backspace", "", "key(&mut pane, KeyCode::Backspace);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 746, "Enter", "", "key(&mut pane, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 772, "Char", "'r'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 777, "Esc", "", "key(&mut pane, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 782, "Enter", "", "key(&mut pane, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 794, "Char", "'r'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 800, "Esc", "", "key(&mut pane, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 817, "Enter", "", "key(&mut pane, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 824, "Tab", "", "key(&mut pane, KeyCode::Tab);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 827, "Enter", "", "key(&mut pane, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 860, "Backspace", "", "key(&mut provisional, KeyCode::Backspace);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 872, "Backspace", "", "key(&mut canceled, KeyCode::Backspace);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 887, "Enter", "", "key(&mut pane, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 922, "Char", "'/'", "key(&mut pane, KeyCode::Char('/'));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 926, "Backspace", "", "key(&mut pane, KeyCode::Backspace);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 937, "Enter", "", "key(&mut pane, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 967, "Enter", "", "key(&mut buffered, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 980, "Enter", "", "key(&mut inline, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 1011, "Enter", "", "key(&mut pane, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 1028, "Enter", "", "key(&mut pane, KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 139, "Char", "'x'", "for key in [None, Some(KeyCode::Char('x')), Some(KeyCode::Backspace)] {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 139, "Backspace", "", "for key in [None, Some(KeyCode::Char('x')), Some(KeyCode::Backspace)] {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 958, "Char", "'x'", "composer.handle_input_basic_with_time(KeyCode::Char('x').into(), now);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 999, "Char", "'?'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1009, "Tab", "", "&crate::tui::TuiEvent::Key(KeyCode::Tab.into()),");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1058, "Char", "'?'", "Some(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE)),");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1059, "Esc", "", "Some(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE)),");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1093, "Char", "'?'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1127, "Char", "'x'", "prefix: key_hint::ctrl(KeyCode::Char('x')),");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1129, "F", "12", "KeyCode::F(12),");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1139, "Char", "'?'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1237, "Char", "ch", "composer.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1270, "Char", "ch", "composer.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1272, "Down", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1340, "Char", "'?'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 21, "Char", "ch", "key(composer, KeyCode::Char(ch));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 33, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 100, "Char", "'y'", "let _ = previous.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 101, "Esc", "", "key(&mut previous, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 113, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 142, "Char", "'y'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 144, "Char", "'w'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('w'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 145, "Char", "'y'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 146, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 149, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 181, "Char", "ch", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 183, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 230, "Char", "'y'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 239, "Backspace", "", "key(&mut composer, KeyCode::Backspace);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 258, "Char", "'y'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 259, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 271, "Char", "'y'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 273, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 293, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 356, "Char", "'y'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 364, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 376, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 391, "Char", "'y'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 394, "Backspace", "", "key(&mut composer, KeyCode::Backspace);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 431, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 457, "Char", "'y'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 458, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 483, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 485, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 509, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 512, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 583, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 617, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 631, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 634, "Delete", "", "key(&mut composer, KeyCode::Delete);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 635, "Home", "", "key(&mut composer, KeyCode::Home);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 636, "Char", "'y'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 637, "Esc", "", "key(&mut composer, KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 23, "Char", "'i'", "for entry in [KeyCode::Char('i'), KeyCode::Esc] {");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 23, "Esc", "", "for entry in [KeyCode::Char('i'), KeyCode::Esc] {");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 27, "Enter", "", "let (result, _) = composer.handle_key_event(KeyCode::Enter.into());");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 30, "Char", "'x'", "for key in [KeyCode::Char('x'), KeyCode::Esc, KeyCode::Char('.')] {");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 30, "Esc", "", "for key in [KeyCode::Char('x'), KeyCode::Esc, KeyCode::Char('.')] {");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 30, "Char", "'.'", "for key in [KeyCode::Char('x'), KeyCode::Esc, KeyCode::Char('.')] {");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 35, "Enter", "", "composer.handle_key_event(KeyCode::Enter.into());");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 57, "Char", "ch", ".handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 60, "Backspace", "", "composer.handle_key_event(KeyCode::Backspace.into());");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 89, "Backspace", "", "KeyCode::Backspace");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 91, "Char", "ch", "KeyCode::Char(ch)");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 108, "Esc", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 109, "Char", "'?'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/warning_notice_tests.rs", 17, "F", "2", "composer.footer.show_warnings_key = Some(crate::key_hint::plain(KeyCode::F(2)).into());");
  ("src/bottom_pane/chat_composer/warning_notice_tests.rs", 104, "F", "12", "composer.footer.show_warnings_key = Some(crate::key_hint::plain(KeyCode::F(12)).into());");
  ("src/bottom_pane/chat_composer.rs", 302, "Char", "", "//! Some terminals, especially Windows, deliver pastes as rapid `KeyCode::Char`/`Enter`/`Tab` events.");
  ("src/bottom_pane/chat_composer.rs", 814, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/chat_composer.rs", 1502, "Esc", "", "if binding.parts().0 == KeyCode::Esc && self.is_agent_command())");
  ("src/bottom_pane/chat_composer.rs", 2070, "Char", "_", "let is_char = matches!(key_event.code, KeyCode::Char(_));");
  ("src/bottom_pane/chat_composer.rs", 2084, "Char", "'/'", "&& key_event.code == KeyCode::Char('/')");
  ("src/bottom_pane/chat_composer.rs", 2156, "Tab", "", "self.handle_key_event(KeyCode::Tab.into());");
  ("src/bottom_pane/chat_composer.rs", 2210, "Char", "ch", "code: KeyCode::Char(ch),");
  ("src/bottom_pane/chat_composer.rs", 2274, "Esc", "", "if key_event.code == KeyCode::Esc {");
  ("src/bottom_pane/chat_composer.rs", 2289, "Up", "", "code: KeyCode::Up, ..");
  ("src/bottom_pane/chat_composer.rs", 2292, "Char", "'p'", "code: KeyCode::Char('p'),");
  ("src/bottom_pane/chat_composer.rs", 2300, "Down", "", "code: KeyCode::Down,");
  ("src/bottom_pane/chat_composer.rs", 2304, "Char", "'n'", "code: KeyCode::Char('n'),");
  ("src/bottom_pane/chat_composer.rs", 2312, "Esc", "", "code: KeyCode::Esc, ..");
  ("src/bottom_pane/chat_composer.rs", 2326, "Tab", "", "code: KeyCode::Tab, ..");
  ("src/bottom_pane/chat_composer.rs", 2329, "Enter", "", "code: KeyCode::Enter,");
  ("src/bottom_pane/chat_composer.rs", 2335, "Enter", "", "return if key_event.code == KeyCode::Enter {");
  ("src/bottom_pane/chat_composer.rs", 2372, "Up", "", "code: KeyCode::Up, ..");
  ("src/bottom_pane/chat_composer.rs", 2375, "Char", "'p'", "code: KeyCode::Char('p'),");
  ("src/bottom_pane/chat_composer.rs", 2383, "Down", "", "code: KeyCode::Down,");
  ("src/bottom_pane/chat_composer.rs", 2387, "Char", "'n'", "code: KeyCode::Char('n'),");
  ("src/bottom_pane/chat_composer.rs", 2395, "Esc", "", "code: KeyCode::Esc, ..");
  ("src/bottom_pane/chat_composer.rs", 2408, "Tab", "", "code: KeyCode::Tab, ..");
  ("src/bottom_pane/chat_composer.rs", 2411, "Enter", "", "code: KeyCode::Enter,");
  ("src/bottom_pane/chat_composer.rs", 2459, "Up", "", "code: KeyCode::Up, ..");
  ("src/bottom_pane/chat_composer.rs", 2462, "Char", "'p'", "code: KeyCode::Char('p'),");
  ("src/bottom_pane/chat_composer.rs", 2470, "Down", "", "code: KeyCode::Down,");
  ("src/bottom_pane/chat_composer.rs", 2474, "Char", "'n'", "code: KeyCode::Char('n'),");
  ("src/bottom_pane/chat_composer.rs", 2482, "Left", "", "code: KeyCode::Left,");
  ("src/bottom_pane/chat_composer.rs", 2494, "Right", "", "code: KeyCode::Right,");
  ("src/bottom_pane/chat_composer.rs", 2506, "Esc", "", "code: KeyCode::Esc, ..");
  ("src/bottom_pane/chat_composer.rs", 2520, "Tab", "", "code: KeyCode::Tab, ..");
  ("src/bottom_pane/chat_composer.rs", 2527, "Enter", "", "code: KeyCode::Enter,");
  ("src/bottom_pane/chat_composer.rs", 3635, "Delete", "", "let removes_remote_image = matches!(key_event.code, KeyCode::Delete | KeyCode::Backspace)");
  ("src/bottom_pane/chat_composer.rs", 3635, "Backspace", "", "let removes_remote_image = matches!(key_event.code, KeyCode::Delete | KeyCode::Backspace)");
  ("src/bottom_pane/chat_composer.rs", 3658, "Esc", "", "if self.draft.is_bash_mode && key_event.code == KeyCode::Esc {");
  ("src/bottom_pane/chat_composer.rs", 3680, "Char", "'!'", "code: KeyCode::Char('!'),");
  ("src/bottom_pane/chat_composer.rs", 3693, "Esc", "", "if key_event.code == KeyCode::Esc {");
  ("src/bottom_pane/chat_composer.rs", 3715, "Enter", "", "if key_event.code != KeyCode::Enter || !key_event.modifiers.is_empty() {");
  ("src/bottom_pane/chat_composer.rs", 3725, "Char", "'d'", "code: KeyCode::Char('d'),");
  ("src/bottom_pane/chat_composer.rs", 3815, "Esc", "", "if !matches!(input.code, KeyCode::Esc) {");
  ("src/bottom_pane/chat_composer.rs", 3820, "Enter", "", "if matches!(input.code, KeyCode::Enter)");
  ("src/bottom_pane/chat_composer.rs", 3837, "Char", "ch", "KeyCode::Char(ch) if !has_non_text_modifier => self");
  ("src/bottom_pane/chat_composer.rs", 3850, "Char", "ch", "code: KeyCode::Char(ch),");
  ("src/bottom_pane/chat_composer.rs", 3916, "Char", "_", "if !matches!(input.code, KeyCode::Char(_) | KeyCode::Enter)");
  ("src/bottom_pane/chat_composer.rs", 3916, "Enter", "", "if !matches!(input.code, KeyCode::Char(_) | KeyCode::Enter)");
  ("src/bottom_pane/chat_composer.rs", 4004, "Char", "_", "KeyCode::Char(_) => {");
  ("src/bottom_pane/chat_composer.rs", 4009, "Enter", "", "KeyCode::Enter => {");
  ("src/bottom_pane/chat_composer.rs", 4054, "Esc", "", "if self.shortcut_overlay_visible() && key_hint::plain(KeyCode::Esc).is_press(*key_event) {");
  ("src/bottom_pane/chat_composer.rs", 4629, "Enter", "", "let shift_enter = key_hint::shift(KeyCode::Enter);");
  ("src/bottom_pane/chat_composer.rs", 4634, "Enter", "", "let plain_enter = key_hint::plain(KeyCode::Enter);");
  ("src/bottom_pane/chat_composer.rs", 5390, "Char", "'?'", ".handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5400, "Char", "'?'", ".handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5409, "Char", "'c'", "key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/chat_composer.rs", 5420, "Char", "'c'", "key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/chat_composer.rs", 5423, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5432, "Char", "'?'", ".handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5433, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5442, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5451, "Char", "'?'", ".handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5472, "Char", "'r'", ".handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer.rs", 5474, "Char", "'c'", ".handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5486, "Char", "ch", ".handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5520, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5711, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5716, "Up", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5770, "Home", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Home, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5772, "Delete", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Delete, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5777, "End", "", "composer.handle_key_event(KeyEvent::new(KeyCode::End, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5784, "Tab", "", "KeyCode::Tab");
  ("src/bottom_pane/chat_composer.rs", 5786, "Enter", "", "KeyCode::Enter");
  ("src/bottom_pane/chat_composer.rs", 5811, "Home", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Home, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5813, "Delete", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Delete, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5819, "Home", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Home, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5821, "Delete", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Delete, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5848, "Esc", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5873, "Char", "'g'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('g'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 5878, "Esc", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6148, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6170, "Char", "'i'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6176, "Esc", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6185, "Char", "'R'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('R'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6192, "Char", "'R'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('R'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6198, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6201, "Esc", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6221, "Char", "'i'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6224, "Char", "'/'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('/'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6252, "Char", "ch", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6258, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6284, "Char", "'i'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6288, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6303, "Char", "'x'", "for code in [KeyCode::Char('x'), KeyCode::Esc, KeyCode::Char('.')] {");
  ("src/bottom_pane/chat_composer.rs", 6303, "Esc", "", "for code in [KeyCode::Char('x'), KeyCode::Esc, KeyCode::Char('.')] {");
  ("src/bottom_pane/chat_composer.rs", 6303, "Char", "'.'", "for code in [KeyCode::Char('x'), KeyCode::Esc, KeyCode::Char('.')] {");
  ("src/bottom_pane/chat_composer.rs", 6327, "Char", "'!'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('!'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6355, "Char", "ch", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6380, "Char", "'c'", ".show_quit_shortcut_hint(key_hint::ctrl(KeyCode::Char('c')), /*has_focus*/ true);");
  ("src/bottom_pane/chat_composer.rs", 6394, "Char", "ch", "composer.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/bottom_pane/chat_composer.rs", 6399, "Enter", "", "composer.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/chat_composer.rs", 6468, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6531, "Char", "'i'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6534, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6564, "Char", "'i'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6594, "Char", "'i'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6597, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6621, "Char", "'i'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6630, "Esc", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6652, "Char", "'i'", "KeyCode::Char('i'),");
  ("src/bottom_pane/chat_composer.rs", 6653, "Esc", "", "KeyCode::Esc,");
  ("src/bottom_pane/chat_composer.rs", 6654, "Char", "'/'", "KeyCode::Char('/'),");
  ("src/bottom_pane/chat_composer.rs", 6655, "Esc", "", "KeyCode::Esc,");
  ("src/bottom_pane/chat_composer.rs", 6656, "Char", "'R'", "KeyCode::Char('R'),");
  ("src/bottom_pane/chat_composer.rs", 6657, "Esc", "", "KeyCode::Esc,");
  ("src/bottom_pane/chat_composer.rs", 6820, "Char", "'?'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6826, "Char", "'?'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6834, "Char", "'?'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 6861, "Char", "'?'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::SHIFT));");
  ("src/bottom_pane/chat_composer.rs", 6892, "Char", "ch", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 7180, "Enter", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 7258, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 7330, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 7340, "Enter", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 7358, "Enter", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 7687, "Enter", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 7913, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 7981, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8102, "Char", "'?'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8562, "Right", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8566, "Right", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8570, "Left", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8574, "Left", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8625, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8660, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8693, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8720, "Char", "'1'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8723, "Char", "'\227\129\130'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('\227\129\130'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8726, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8751, "Char", "'\227\129\130'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('\227\129\130'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8780, "Char", "'\228\189\160'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('\228\189\160'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8781, "Char", "'\229\165\189'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('\229\165\189'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8782, "Enter", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8783, "Char", "'h'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8784, "Char", "'i'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8815, "Char", "ch", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8817, "Enter", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8819, "Char", "ch", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 8866, "Enter", "", "KeyCode::Enter");
  ("src/bottom_pane/chat_composer.rs", 8868, "Char", "ch", "KeyCode::Char(ch)");
  ("src/bottom_pane/chat_composer.rs", 8895, "Char", "'h'", "KeyEvent::new(KeyCode::Char('h'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer.rs", 8900, "Char", "'i'", "KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer.rs", 8915, "Char", "ch", "KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer.rs", 8950, "Char", "ch", "KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer.rs", 8999, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9028, "Char", "'h'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9029, "Char", "'i'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9033, "Left", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9059, "Char", "'a'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9067, "Char", "'b'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('b'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9098, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9124, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9160, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9188, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9216, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9258, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9303, "Backspace", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9359, "Backspace", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9378, "Char", "'u'", "previous.handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer.rs", 9380, "Char", "'y'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer.rs", 9424, "Up", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9425, "Up", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9427, "Delete", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Delete, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9524, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9562, "Char", "ch", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9567, "Char", "' '", "KeyCode::Char(' '),");
  ("src/bottom_pane/chat_composer.rs", 9596, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9644, "Char", "'u'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer.rs", 9649, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9657, "Char", "'y'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer.rs", 9659, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9695, "Char", "'k'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer.rs", 9700, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9710, "Char", "'y'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer.rs", 9733, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9777, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9810, "Tab", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9864, "Char", "'j'", "keymap.composer.submit = vec![key_hint::ctrl(KeyCode::Char('j'))];");
  ("src/bottom_pane/chat_composer.rs", 9868, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9897, "Char", "'q'", "keymap.composer.queue = vec![key_hint::ctrl(KeyCode::Char('q'))];");
  ("src/bottom_pane/chat_composer.rs", 9901, "Tab", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9925, "F", "2", "keymap.composer.history_search_previous = vec![key_hint::plain(KeyCode::F(2))];");
  ("src/bottom_pane/chat_composer.rs", 9928, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer.rs", 9931, "F", "2", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::F(2), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9957, "Tab", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 9992, "Tab", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10039, "Tab", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10068, "Char", "'/'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('/'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10094, "Tab", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10099, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10212, "Tab", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10241, "Tab", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10264, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10294, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10347, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10396, "Tab", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10405, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10447, "Tab", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10509, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10510, "Char", "'u'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10571, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10603, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10604, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10609, "Backspace", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10617, "Backspace", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10629, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10630, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10713, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10769, "Backspace", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10780, "Backspace", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10830, "Backspace", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10866, "Backspace", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10912, "Backspace", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10955, "Backspace", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 10990, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11038, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11064, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11070, "Up", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11107, "Up", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11127, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11132, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11136, "Up", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11144, "Up", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11152, "Down", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11160, "Down", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11182, "Char", "'d'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11186, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11196, "F", "24", "assert_remapped_history_navigation(/*vim_enabled*/ false, KeyCode::F(24));");
  ("src/bottom_pane/chat_composer.rs", 11201, "F", "23", "assert_remapped_history_navigation(/*vim_enabled*/ true, KeyCode::F(23));");
  ("src/bottom_pane/chat_composer.rs", 11217, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11233, "Up", "", "assert!(before.editor.move_up.is_pressed(KeyCode::Up.into()));");
  ("src/bottom_pane/chat_composer.rs", 11239, "Up", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11264, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11269, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11273, "Up", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11278, "Up", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11296, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11301, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11307, "Char", "'k'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11312, "Char", "'k'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11361, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11404, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11447, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11499, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11510, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11538, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11612, "Backspace", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11623, "Backspace", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11655, "Backspace", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11689, "Backspace", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11764, "Backspace", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11807, "Delete", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Delete, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11841, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11878, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 11901, "Char", "'a'", "KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer.rs", 11902, "Char", "' '", "KeyEvent::new(KeyCode::Char(' '), KeyModifiers::SUPER),");
  ("src/bottom_pane/chat_composer.rs", 11903, "Char", "'b'", "KeyEvent::new(KeyCode::Char('b'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer.rs", 11926, "Char", "' '", ".handle_input_basic_with_time(KeyEvent::new(KeyCode::Char(' '), modifiers), now);");
  ("src/bottom_pane/chat_composer.rs", 11946, "Char", "' '", ".handle_input_basic_with_time(KeyEvent::new(KeyCode::Char(' '), modifiers), now);");
  ("src/bottom_pane/chat_composer.rs", 11961, "Char", "'a'", "KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer.rs", 11962, "Char", "' '", "KeyEvent::new(KeyCode::Char(' '), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer.rs", 11963, "Char", "'b'", "KeyEvent::new(KeyCode::Char('b'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer.rs", 11983, "Char", "'a'", "KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer.rs", 11987, "Char", "'b'", "KeyEvent::new(KeyCode::Char('b'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer.rs", 11995, "Char", "' '", "KeyEvent::new(KeyCode::Char(' '), KeyModifiers::SUPER),");
  ("src/bottom_pane/chat_composer.rs", 12014, "Char", "'@'", ".handle_input_basic_with_time(KeyEvent::new(KeyCode::Char('@'), modifiers), now);");
  ("src/bottom_pane/chat_composer.rs", 12050, "Char", "'h'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 12080, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer.rs", 12119, "Char", "'z'", "KeyEvent::new(KeyCode::Char('z'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer.rs", 12158, "Up", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 12195, "Up", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 12197, "Down", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 12221, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 12227, "Up", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 12246, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 12252, "Up", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 12273, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 12286, "Up", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 12663, "Up", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 12664, "Delete", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Delete, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 12675, "Up", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 12676, "Delete", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Delete, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer.rs", 12708, "Char", "'x'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer_enter_tests.rs", 29, "Char", "ch", "KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer_enter_tests.rs", 62, "Char", "'x'", "composer.handle_input_basic_with_time(KeyCode::Char('x').into(), start);");
  ("src/bottom_pane/chat_composer_enter_tests.rs", 71, "Char", "'y'", "composer.handle_input_basic_with_time(KeyCode::Char('y').into(), painted);");
  ("src/bottom_pane/chat_composer_enter_tests.rs", 98, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer_enter_tests.rs", 102, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)),");
  ("src/bottom_pane/cloud_feedback_consent.rs", 87, "PageUp", "", "(_, KeyCode::PageUp) if self.offset.get() > 0 => {");
  ("src/bottom_pane/cloud_feedback_consent.rs", 91, "PageDown", "", "(Some(next), KeyCode::PageDown | KeyCode::Down) => self.offset.set(next),");
  ("src/bottom_pane/cloud_feedback_consent.rs", 91, "Down", "", "(Some(next), KeyCode::PageDown | KeyCode::Down) => self.offset.set(next),");
  ("src/bottom_pane/cloud_feedback_consent.rs", 152, "PageDown", "", "key_hint::plain(KeyCode::PageDown).into(),");
  ("src/bottom_pane/cloud_feedback_consent.rs", 154, "Esc", "", "key_hint::plain(KeyCode::Esc).into(),");
  ("src/bottom_pane/custom_prompt_view/picker.rs", 102, "Enter", "", "key_hint::plain(KeyCode::Enter).into(),");
  ("src/bottom_pane/custom_prompt_view/picker.rs", 104, "Esc", "", "key_hint::plain(KeyCode::Esc).into(),");
  ("src/bottom_pane/custom_prompt_view.rs", 150, "Esc", "", "code: KeyCode::Esc, ..");
  ("src/bottom_pane/custom_prompt_view.rs", 160, "Enter", "", "code: KeyCode::Enter,");
  ("src/bottom_pane/custom_prompt_view.rs", 190, "Char", "_", "code: KeyCode::Char(_),");
  ("src/bottom_pane/custom_prompt_view.rs", 201, "Tab", "", "code: KeyCode::Tab,");
  ("src/bottom_pane/custom_prompt_view.rs", 241, "Esc", "", ".should_handle_vim_insert_escape(KeyEvent::from(KeyCode::Esc))");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 39, "Esc", "", "view.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 41, "Esc", "", "view.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 55, "Char", "ch", "view.handle_key_event_at(KeyEvent::from(KeyCode::Char(ch)), now + elapsed(ms));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 58, "Enter", "", "view.handle_key_event_at(KeyEvent::from(KeyCode::Enter), now + elapsed(ms));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 61, "Char", "ch", "view.handle_key_event_at(KeyEvent::from(KeyCode::Char(ch)), now + elapsed(ms));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 68, "Enter", "", "view.handle_key_event_at(KeyEvent::from(KeyCode::Enter), now + elapsed(/*ms*/ 200));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 84, "Char", "'x'", "view.handle_key_event_at(KeyEvent::from(KeyCode::Char('x')), now + elapsed(ms));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 86, "Tab", "", "view.handle_key_event_at(KeyEvent::from(KeyCode::Tab), now + elapsed(ms));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 88, "Enter", "", "view.handle_key_event_at(KeyEvent::from(KeyCode::Enter), now + elapsed(ms));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 91, "Char", "ch", "view.handle_key_event_at(KeyEvent::from(KeyCode::Char(ch)), now + elapsed(ms));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 98, "Enter", "", "view.handle_key_event_at(KeyEvent::from(KeyCode::Enter), now + elapsed(/*ms*/ 200));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 110, "Char", "ch", "view.handle_key_event_at(KeyEvent::from(KeyCode::Char(ch)), now + elapsed(idx * 20));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 112, "Enter", "", "view.handle_key_event_at(KeyEvent::from(KeyCode::Enter), now + elapsed(/*ms*/ 80));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 125, "Char", "ch", "view.handle_key_event_at(KeyEvent::from(KeyCode::Char(ch)), now + elapsed(idx));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 127, "Esc", "", "view.handle_key_event_at(KeyEvent::from(KeyCode::Esc), now + elapsed(/*ms*/ 3));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 128, "Enter", "", "view.handle_key_event_at(KeyEvent::from(KeyCode::Enter), now + elapsed(/*ms*/ 4));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 161, "Esc", "", "view.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 164, "Char", "'R'", "view.handle_key_event(KeyEvent::from(KeyCode::Char('R')));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 181, "F", "3", "vec![key_hint::plain(KeyCode::F(3))];");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 183, "F", "2", "view.handle_key_event(KeyEvent::from(KeyCode::F(2)));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 200, "Esc", "", "view.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 209, "Enter", "", "for key_code in [KeyCode::Enter, KeyCode::Esc] {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 209, "Esc", "", "for key_code in [KeyCode::Enter, KeyCode::Esc] {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 210, "Char", "'d'", "view.handle_key_event(KeyEvent::from(KeyCode::Char('d')));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 219, "Char", "'d'", "view.handle_key_event(KeyEvent::from(KeyCode::Char('d')));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 220, "Char", "'i'", "view.handle_key_event(KeyEvent::from(KeyCode::Char('i')));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 225, "Esc", "", "view.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 227, "Char", "'h'", "view.handle_key_event(KeyEvent::from(KeyCode::Char('h')));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 228, "F", "3", "view.handle_key_event(KeyEvent::from(KeyCode::F(3)));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 231, "Char", "'i'", "view.handle_key_event(KeyEvent::from(KeyCode::Char('i')));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 236, "Char", "'m'", "view.handle_key_event(KeyEvent::from(KeyCode::Char('m')));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 239, "Esc", "", "view.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 240, "Char", "'R'", "view.handle_key_event(KeyEvent::from(KeyCode::Char('R')));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 242, "Char", "'x'", "view.handle_key_event(KeyEvent::from(KeyCode::Char('x')));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 244, "Esc", "", "view.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 248, "Esc", "", "view.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 257, "Esc", "", "view.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 273, "Enter", "", "view.handle_key_event_at(KeyEvent::from(KeyCode::Enter), Instant::now());");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 299, "Char", "'x'", "view.handle_key_event_at(KeyEvent::from(KeyCode::Char('x')), Instant::now());");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 300, "Backspace", "", "view.handle_key_event_at(KeyEvent::from(KeyCode::Backspace), Instant::now());");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 331, "Left", "", "view.handle_key_event_at(KeyEvent::from(KeyCode::Left), Instant::now());");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 346, "Esc", "", "for code in [KeyCode::Esc, KeyCode::Char('R')] {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 346, "Char", "'R'", "for code in [KeyCode::Esc, KeyCode::Char('R')] {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 350, "Left", "", "for code in [KeyCode::Left, KeyCode::Char('X'), KeyCode::Backspace] {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 350, "Char", "'X'", "for code in [KeyCode::Left, KeyCode::Char('X'), KeyCode::Backspace] {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 350, "Backspace", "", "for code in [KeyCode::Left, KeyCode::Char('X'), KeyCode::Backspace] {");
  ("src/bottom_pane/experimental_features_view.rs", 356, "Char", "' '", "code: KeyCode::Char(' '),");
  ("src/bottom_pane/experimental_features_view.rs", 450, "Char", "' '", "let mut spans = vec![key_hint::plain(KeyCode::Char(' ')).into(), \" toggle\".into()];");
  ("src/bottom_pane/experimental_features_view_tests.rs", 142, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/experimental_features_view_tests.rs", 172, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/experimental_features_view_tests.rs", 194, "Esc", "", "view.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/feedback_note_view.rs", 41, "Char", "'s'", "const SAVE_LOCALLY: key_hint::KeyBinding = key_hint::ctrl(KeyCode::Char('s'));");
  ("src/bottom_pane/feedback_note_view.rs", 117, "PageUp", "", "code: KeyCode::PageUp,");
  ("src/bottom_pane/feedback_note_view.rs", 127, "PageDown", "", "code: KeyCode::PageDown,");
  ("src/bottom_pane/feedback_note_view.rs", 137, "Esc", "", "code: KeyCode::Esc, ..");
  ("src/bottom_pane/feedback_note_view.rs", 142, "Enter", "", "code: KeyCode::Enter,");
  ("src/bottom_pane/feedback_note_view.rs", 160, "Char", "_", "code: KeyCode::Char(_),");
  ("src/bottom_pane/feedback_note_view.rs", 171, "Tab", "", "code: KeyCode::Tab,");
  ("src/bottom_pane/feedback_note_view.rs", 343, "PageUp", "", "key_hint::plain(KeyCode::PageUp).into(),");
  ("src/bottom_pane/feedback_note_view.rs", 345, "PageDown", "", "key_hint::plain(KeyCode::PageDown).into(),");
  ("src/bottom_pane/feedback_note_view.rs", 361, "Enter", "", "key_hint::plain(KeyCode::Enter).display_label(),");
  ("src/bottom_pane/feedback_note_view.rs", 366, "Esc", "", "key_hint::plain(KeyCode::Esc).display_label(),");
  ("src/bottom_pane/feedback_note_view_tests.rs", 139, "PageDown", "", "(\"scrolled\", Some(KeyCode::PageDown)),");
  ("src/bottom_pane/feedback_note_view_tests.rs", 140, "PageUp", "", "(\"restored\", Some(KeyCode::PageUp)),");
  ("src/bottom_pane/feedback_note_view_tests.rs", 185, "PageDown", "", "view.handle_key_event(KeyEvent::from(KeyCode::PageDown));");
  ("src/bottom_pane/feedback_note_view_tests.rs", 229, "Enter", "", "'\\n' => KeyCode::Enter,");
  ("src/bottom_pane/feedback_note_view_tests.rs", 230, "Tab", "", "'\\t' => KeyCode::Tab,");
  ("src/bottom_pane/feedback_note_view_tests.rs", 231, "Char", "ch", "ch => KeyCode::Char(ch),");
  ("src/bottom_pane/feedback_note_view_tests.rs", 247, "Enter", "", "KeyEvent::from(KeyCode::Enter),");
  ("src/bottom_pane/feedback_note_view_tests.rs", 286, "Char", "'x'", "pane.handle_key_event(KeyEvent::from(KeyCode::Char('x')));");
  ("src/bottom_pane/feedback_note_view_tests.rs", 290, "Enter", "", "pane.handle_key_event(KeyEvent::from(KeyCode::Enter)),");
  ("src/bottom_pane/feedback_note_view_tests.rs", 323, "Char", "'s'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('s'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/feedback_note_view_tests.rs", 327, "Enter", "", "view.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/feedback_note_view_tests.rs", 356, "Enter", "", "view.handle_key_event(KeyCode::Enter.into());");
  ("src/bottom_pane/feedback_note_view_tests.rs", 389, "Enter", "", "view.handle_key_event(KeyCode::Enter.into());");
  ("src/bottom_pane/feedback_note_view_tests.rs", 393, "Char", "'s'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('s'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/feedback_note_view_tests.rs", 418, "Esc", "", "view.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/footer.rs", 118, "Char", "'?'", "toggle_shortcuts: Some(key_hint::plain(KeyCode::Char('?')).into()),");
  ("src/bottom_pane/footer.rs", 121, "Char", "'v'", "key_hint::ctrl(KeyCode::Char('v')),");
  ("src/bottom_pane/footer.rs", 123, "Tab", "", "queue: Some(key_hint::plain(KeyCode::Tab).into()),");
  ("src/bottom_pane/footer.rs", 124, "Char", "'j'", "insert_newline: Some(key_hint::ctrl(KeyCode::Char('j')).into()),");
  ("src/bottom_pane/footer.rs", 125, "Char", "'g'", "external_editor: Some(key_hint::ctrl(KeyCode::Char('g')).into()),");
  ("src/bottom_pane/footer.rs", 126, "Esc", "", "edit_previous: Some(key_hint::plain(KeyCode::Esc).into()),");
  ("src/bottom_pane/footer.rs", 127, "Char", "'t'", "show_transcript: Some(key_hint::ctrl(KeyCode::Char('t')).into()),");
  ("src/bottom_pane/footer.rs", 128, "F", "3", "find_transcript: Some(key_hint::plain(KeyCode::F(3)).into()),");
  ("src/bottom_pane/footer.rs", 129, "F", "4", "focus_activity: Some(key_hint::plain(KeyCode::F(4)).into()),");
  ("src/bottom_pane/footer.rs", 130, "Char", "'r'", "history_search: Some(key_hint::ctrl(KeyCode::Char('r')).into()),");
  ("src/bottom_pane/footer.rs", 131, "Char", "','", "reasoning_down: Some(key_hint::alt(KeyCode::Char(',')).into()),");
  ("src/bottom_pane/footer.rs", 132, "Char", "'.'", "reasoning_up: Some(key_hint::alt(KeyCode::Char('.')).into()),");
  ("src/bottom_pane/footer.rs", 133, "F", "8", "toggle_voice: Some(key_hint::plain(KeyCode::F(8)).into()),");
  ("src/bottom_pane/footer.rs", 143, "Tab", "", "key_hint::shift(KeyCode::Tab).display_label()");
  ("src/bottom_pane/footer.rs", 157, "Tab", "", "line.extend(key_hint::shift(KeyCode::Tab).spans());");
  ("src/bottom_pane/footer.rs", 936, "Esc", "", "let esc = key_hint::plain(KeyCode::Esc);");
  ("src/bottom_pane/footer.rs", 1302, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1319, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1323, "Enter", "", "insert_newline: Some(key_hint::shift(KeyCode::Enter).into()),");
  ("src/bottom_pane/footer.rs", 1339, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1356, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1373, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1390, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1407, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1424, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1443, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1462, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1477, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1505, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1526, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1542, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1558, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1574, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1604, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1626, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1649, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1677, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1693, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/footer.rs", 1712, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/hooks_browser_render_tests.rs", 77, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 530, "Esc", "", ".unwrap_or_else(|| key_hint::plain(KeyCode::Esc).into());");
  ("src/bottom_pane/hooks_browser_view.rs", 535, "Char", "'t'", "spans.extend(key_hint::plain(KeyCode::Char('t')).spans());");
  ("src/bottom_pane/hooks_browser_view.rs", 553, "Char", "'t'", "spans.extend(key_hint::plain(KeyCode::Char('t')).spans());");
  ("src/bottom_pane/hooks_browser_view.rs", 556, "Char", "' '", "let mut toggle = key_hint::plain(KeyCode::Char(' ')).display_label();");
  ("src/bottom_pane/hooks_browser_view.rs", 599, "Char", "' '", "code: KeyCode::Char(' '),");
  ("src/bottom_pane/hooks_browser_view.rs", 608, "Char", "'t'", "code: KeyCode::Char('t'),");
  ("src/bottom_pane/hooks_browser_view.rs", 1023, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1033, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1091, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1120, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1152, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1192, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1219, "Down", "", "view.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/bottom_pane/hooks_browser_view.rs", 1220, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1257, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1258, "Down", "", "view.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/bottom_pane/hooks_browser_view.rs", 1288, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1290, "Down", "", "view.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/bottom_pane/hooks_browser_view.rs", 1325, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1341, "Down", "", "view.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/bottom_pane/hooks_browser_view.rs", 1342, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1457, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1482, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1496, "Char", "' '", "for key_code in [KeyCode::Char(' '), KeyCode::Enter] {");
  ("src/bottom_pane/hooks_browser_view.rs", 1496, "Enter", "", "for key_code in [KeyCode::Char(' '), KeyCode::Enter] {");
  ("src/bottom_pane/hooks_browser_view.rs", 1519, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1520, "Char", "' '", "view.handle_key_event(KeyEvent::from(KeyCode::Char(' ')));");
  ("src/bottom_pane/hooks_browser_view.rs", 1546, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1547, "Char", "'t'", "view.handle_key_event(KeyEvent::from(KeyCode::Char('t')));");
  ("src/bottom_pane/hooks_browser_view.rs", 1582, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1583, "Char", "'t'", "view.handle_key_event(KeyEvent::from(KeyCode::Char('t')));");
  ("src/bottom_pane/hooks_browser_view.rs", 1645, "Char", "'t'", "view.handle_key_event(KeyEvent::from(KeyCode::Char('t')));");
  ("src/bottom_pane/hooks_browser_view.rs", 1681, "Down", "", "view.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/bottom_pane/hooks_browser_view.rs", 1682, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/hooks_browser_view.rs", 1683, "Esc", "", "view.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/list_selection_view.rs", 1363, "Home", "", "|| matches!(key_event.code, KeyCode::Home | KeyCode::End)");
  ("src/bottom_pane/list_selection_view.rs", 1363, "End", "", "|| matches!(key_event.code, KeyCode::Home | KeyCode::End)");
  ("src/bottom_pane/list_selection_view.rs", 1418, "Esc", "", "code: KeyCode::Esc,");
  ("src/bottom_pane/list_selection_view.rs", 1423, "Enter", "", "code: KeyCode::Enter,");
  ("src/bottom_pane/list_selection_view.rs", 1428, "Backspace", "", "code: KeyCode::Backspace,");
  ("src/bottom_pane/list_selection_view.rs", 1436, "Char", "' '", "code: KeyCode::Char(' '),");
  ("src/bottom_pane/list_selection_view.rs", 1448, "Char", "' '", "code: KeyCode::Char(' '),");
  ("src/bottom_pane/list_selection_view.rs", 1484, "Char", "c", "code: KeyCode::Char(c),");
  ("src/bottom_pane/list_selection_view.rs", 1488, "Char", "c", "code: KeyCode::Char(c),");
  ("src/bottom_pane/list_selection_view.rs", 1498, "Char", "c", "code: KeyCode::Char(c),");
  ("src/bottom_pane/list_selection_view.rs", 2083, "Esc", "", "for key in [KeyCode::Esc, KeyCode::Char('0'), KeyCode::Char('2')] {");
  ("src/bottom_pane/list_selection_view.rs", 2083, "Char", "'0'", "for key in [KeyCode::Esc, KeyCode::Char('0'), KeyCode::Char('2')] {");
  ("src/bottom_pane/list_selection_view.rs", 2083, "Char", "'2'", "for key in [KeyCode::Esc, KeyCode::Char('0'), KeyCode::Char('2')] {");
  ("src/bottom_pane/list_selection_view.rs", 2088, "Char", "ch", "view.handle_key_event(KeyCode::Char(ch).into());");
  ("src/bottom_pane/list_selection_view.rs", 2091, "Char", "'2'", "view.handle_key_event(KeyCode::Char('2').into());");
  ("src/bottom_pane/list_selection_view.rs", 2094, "Char", "ch", "view.handle_key_event(KeyCode::Char(ch).into());");
  ("src/bottom_pane/list_selection_view.rs", 2149, "Char", "'s'", "(false, false, KeyCode::Char('s'), Some(\"secondary\")),");
  ("src/bottom_pane/list_selection_view.rs", 2150, "Enter", "", "(false, false, KeyCode::Enter, Some(\"primary\")),");
  ("src/bottom_pane/list_selection_view.rs", 2151, "Char", "'s'", "(false, true, KeyCode::Char('s'), None),");
  ("src/bottom_pane/list_selection_view.rs", 2152, "Char", "'s'", "(true, false, KeyCode::Char('s'), None),");
  ("src/bottom_pane/list_selection_view.rs", 2166, "Char", "'s'", "key: crate::key_hint::plain(KeyCode::Char('s')),");
  ("src/bottom_pane/list_selection_view.rs", 2194, "Char", "'z'", "crate::key_hint::plain(KeyCode::Char('z')),");
  ("src/bottom_pane/list_selection_view.rs", 2195, "Enter", "", "crate::key_hint::plain(KeyCode::Enter),");
  ("src/bottom_pane/list_selection_view.rs", 2213, "Char", "'z'", "view.handle_key_event(KeyEvent::from(KeyCode::Char('z')));");
  ("src/bottom_pane/list_selection_view.rs", 2326, "Down", "", "view.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/bottom_pane/list_selection_view.rs", 2538, "Char", "'f'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('f'), KeyModifiers::NONE));");
  ("src/bottom_pane/list_selection_view.rs", 2607, "Left", "", "view.handle_key_event(KeyEvent::from(KeyCode::Left));");
  ("src/bottom_pane/list_selection_view.rs", 2611, "Char", "'l'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('l'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/list_selection_view.rs", 2613, "Char", "'h'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/list_selection_view.rs", 2676, "Left", "", "view.handle_key_event(KeyEvent::from(KeyCode::Left));");
  ("src/bottom_pane/list_selection_view.rs", 2706, "Char", "' '", "view.handle_key_event(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::NONE));");
  ("src/bottom_pane/list_selection_view.rs", 2727, "Tab", "", "keymap.move_down = vec![crate::key_hint::plain(KeyCode::Tab)];");
  ("src/bottom_pane/list_selection_view.rs", 2747, "Tab", "", "search_toggle_key: Some(crate::key_hint::plain(KeyCode::Tab)),");
  ("src/bottom_pane/list_selection_view.rs", 2754, "Tab", "", "view.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/list_selection_view.rs", 2775, "Char", "' '", "keymap.cancel = vec![crate::key_hint::plain(KeyCode::Char(' '))];");
  ("src/bottom_pane/list_selection_view.rs", 2795, "Char", "' '", "view.handle_key_event(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::NONE));");
  ("src/bottom_pane/list_selection_view.rs", 2950, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/list_selection_view.rs", 2981, "Down", "", "view.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/bottom_pane/list_selection_view.rs", 3042, "Char", "'2'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/bottom_pane/list_selection_view.rs", 3066, "Down", "", "view.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/bottom_pane/list_selection_view.rs", 3067, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/list_selection_view.rs", 3097, "Char", "'\\u{0010}'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('\\u{0010}'), KeyModifiers::NONE));");
  ("src/bottom_pane/list_selection_view.rs", 3128, "Char", "'\\u{000e}'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('\\u{000e}'), KeyModifiers::NONE));");
  ("src/bottom_pane/list_selection_view.rs", 3140, "Char", "'p'", "keymap.move_down = vec![crate::key_hint::ctrl(KeyCode::Char('p'))];");
  ("src/bottom_pane/list_selection_view.rs", 3160, "Char", "'\\u{0010}'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('\\u{0010}'), KeyModifiers::NONE));");
  ("src/bottom_pane/list_selection_view.rs", 3170, "Char", "'d'", "keymap.page_down = vec![crate::key_hint::ctrl(KeyCode::Char('d'))];");
  ("src/bottom_pane/list_selection_view.rs", 3171, "Char", "'u'", "keymap.page_up = vec![crate::key_hint::ctrl(KeyCode::Char('u'))];");
  ("src/bottom_pane/list_selection_view.rs", 3172, "Char", "'e'", "keymap.jump_bottom = vec![crate::key_hint::ctrl(KeyCode::Char('e'))];");
  ("src/bottom_pane/list_selection_view.rs", 3173, "Char", "'a'", "keymap.jump_top = vec![crate::key_hint::ctrl(KeyCode::Char('a'))];");
  ("src/bottom_pane/list_selection_view.rs", 3188, "PageDown", "", "view.handle_key_event(KeyEvent::from(KeyCode::PageDown));");
  ("src/bottom_pane/list_selection_view.rs", 3191, "Char", "'d'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/list_selection_view.rs", 3194, "Char", "'u'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/list_selection_view.rs", 3197, "Char", "'e'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('e'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/list_selection_view.rs", 3200, "Char", "'a'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/list_selection_view.rs", 3223, "PageDown", "", "view.handle_key_event(KeyEvent::from(KeyCode::PageDown));");
  ("src/bottom_pane/list_selection_view.rs", 3229, "End", "", "view.handle_key_event(KeyEvent::from(KeyCode::End));");
  ("src/bottom_pane/list_selection_view.rs", 3502, "Down", "", "view.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/bottom_pane/mcp_server_elicitation.rs", 70, "F", "6", "const DECLINE_FORM: KeyBinding = crate::key_hint::plain(KeyCode::F(6));");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1080, "Char", "'p'", "crate::key_hint::ctrl(KeyCode::Char('p')).display_label(),");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1081, "Char", "'n'", "crate::key_hint::ctrl(KeyCode::Char('n')).display_label()");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1623, "Esc", "", "if matches!(key_event.code, KeyCode::Esc)");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1634, "Char", "'p'", "code: KeyCode::Char('p'),");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1639, "PageUp", "", "code: KeyCode::PageUp,");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1647, "Char", "'n'", "code: KeyCode::Char('n'),");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1652, "PageDown", "", "code: KeyCode::PageDown,");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1660, "Left", "", "code: KeyCode::Left,");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1665, "Char", "'h'", "code: KeyCode::Char('h'),");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1679, "Right", "", "code: KeyCode::Right,");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1684, "Char", "'l'", "code: KeyCode::Char('l'),");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1704, "Up", "", "(Some(ListAction::MoveUp), _) | (_, KeyCode::Up | KeyCode::Char('k')) => {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1704, "Char", "'k'", "(Some(ListAction::MoveUp), _) | (_, KeyCode::Up | KeyCode::Char('k')) => {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1710, "Down", "", "(Some(ListAction::MoveDown), _) | (_, KeyCode::Down | KeyCode::Char('j')) => {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1710, "Char", "'j'", "(Some(ListAction::MoveDown), _) | (_, KeyCode::Down | KeyCode::Char('j')) => {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1716, "Backspace", "", "(_, KeyCode::Backspace | KeyCode::Delete) => self.clear_selection(),");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1716, "Delete", "", "(_, KeyCode::Backspace | KeyCode::Delete) => self.clear_selection(),");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1718, "Char", "' '", "(_, KeyCode::Char(' ')) => self.select_current_option(/*committed*/ true),");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1719, "Enter", "", "(Some(ListAction::Accept), _) | (_, KeyCode::Enter) => {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1725, "Char", "ch", "(_, KeyCode::Char(ch)) => {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2286, "Enter", "", "let enter = KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE);");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2306, "Backspace", "", "overlay.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2307, "Char", "'3'", "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('3'), KeyModifiers::NONE));");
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

(* Production deviations fixed this round, all in
   Codex_async_questions_layout_selection_turn_end_surface
   against turn_end_questions.rs, where Rust Unicode
   White_Space trim / trim_start / trim_end and char-count
   columns decide, not OCaml String.trim (ASCII only) or
   byte counts: container_name trimmed the suffix on both
   ends, so ":::other {x} " was accepted and an NBSP before
   the attributes rejected (upstream suffix.trim_start()
   only); content_indent / check_indent only skipped ASCII
   space/tab and counted indent bytes, so NBSP padding
   mis-measured the content column and an NBSP-only
   continuation line was not skipped as blank;
   parse_body_valid tested prompt / label blankness with
   ASCII trim, so an NBSP-only prompt or ideographic-space
   label passed validation. *)
let turn_end_unicode_trim_pin =
  let module Q =
    Codex_async_questions_layout_selection_turn_end_surface
  in
  let nbsp = "\194\160" in
  let ideo = "\227\128\128" in
  Q.container_name (":::other" ^ nbsp ^ "{x}")
  = Some "other"
  && Q.container_name ":::other {x} " = None
  && Q.container_name ":::question_for_user"
     = Some "question_for_user"
  && Q.indent_columns (nbsp ^ nbsp ^ "\t") = 4
  && Q.content_indent ("- " ^ nbsp ^ "item") = Some 3
  && Q.content_indent (nbsp ^ "- item") = Some 3
  && Q.content_indent "-   " = None
  && Q.check_indent ("- item\n" ^ nbsp ^ nbsp ^ "cont")
  && Q.check_indent ("- item\n" ^ nbsp ^ "\n  cont")
  && not (Q.check_indent "- item\n cont")
  && not
       (Q.parse_body_valid ~prompt:nbsp ~labels:[ "yes" ]
          ~recommended:None
          ~has_reference_definitions:false
          ~has_unsupported_block:false)
  && not
       (Q.parse_body_valid ~prompt:"why?" ~labels:[ ideo ]
          ~recommended:None
          ~has_reference_definitions:false
          ~has_unsupported_block:false)
  && Q.parse_body_valid ~prompt:"why?"
       ~labels:[ "yes"; "no" ] ~recommended:(Some 1)
       ~has_reference_definitions:false
       ~has_unsupported_block:false

let key_code_slash_input_mcp_elicitation_pin =
  List.length embodied_entries = 700
  && count_variant "Char" = 286
  && count_variant "Enter" = 150
  && count_variant "Esc" = 86
  && count_variant "Tab" = 42
  && count_variant "Backspace" = 34
  && count_variant "Up" = 22
  && count_variant "Down" = 19
  && count_variant "F" = 14
  && count_variant "Left" = 10
  && count_variant "Delete" = 10
  && count_variant "PageDown" = 9
  && count_variant "Home" = 5
  && count_variant "PageUp" = 5
  && count_variant "Right" = 4
  && count_variant "End" = 3
  && count_variant "Null" = 1
  && List.length distinct_files = 23
  && (match embodied_entries with
      | (path, line, variant, arg, _) :: _ ->
          path
          = "src/bottom_pane/chat_composer/slash_input.rs"
          && line = 855 && variant = "Tab" && arg = ""
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, variant, arg, _ ->
          path = "src/bottom_pane/mcp_server_elicitation.rs"
          && line = 2307 && variant = "Char" && arg = "'3'"
      | exception _ -> false)
  && count_category K.Character_key = 286
  && count_category K.Confirm_key = 150
  && count_category K.Cancel_key = 86
  && count_category K.Navigation_key = 77
  && count_category K.Editing_key = 44
  && count_category K.Focus_key = 42
  && count_category K.Function_key = 14
  && count_category K.Modifier_key = 0
  && count_category K.System_key = 0
  && count_category K.Placeholder_key = 1
  && List.for_all
       (fun (_, _, variant, arg, _) ->
         match K.category_of_variant variant with
         | K.Unknown_variant _ -> false
         | _ -> K.code_of_occurrence variant arg <> None)
       embodied_entries
  && turn_end_unicode_trim_pin
