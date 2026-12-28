(* Key-code occurrence semantics surface: seventh embodied
   chunk of the key-event branch census opened in round
   fifty-eight.  Upstream codex-rs/tui at 52baeae; census
   definition in codex_key_code_census_registry (every
   named-variant KeyCode occurrence, path-component order,
   then line, then column; 7,416 in 399 files).  This
   chunk embodies occurrences 4,201..4,900
   (src/chatwidget/tests/app_server.rs:1540 KeyCode::Esc ..
   src/chatwidget/tests/review_mode.rs:304 KeyCode::Esc;
   Enter 232, Char 114, Up 87, Esc 83, Down 68, F 40,
   Tab 33, Right 15, Left 14, BackTab 5, Backspace 3,
   End 2, PageDown 2, Null 1, Delete 1) across 30 files,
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
  ("src/chatwidget/tests/app_server.rs", 1540, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/approval_requests.rs", 42, "Char", "'y'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/approval_requests.rs", 239, "Char", "'a'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/approval_requests.rs", 282, "Char", "'y'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/approval_requests.rs", 325, "Char", "'n'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('n'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/approval_requests.rs", 421, "Char", "'y'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/approval_requests.rs", 489, "Char", "'n'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('n'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/approval_requests.rs", 520, "Char", "'n'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('n'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/backend_banners_tests.rs", 58, "Char", "'1'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/backend_banners_tests.rs", 73, "Char", "'1'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/backend_banners_tests.rs", 86, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/backend_banners_tests.rs", 133, "Char", "'1'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/backend_banners_tests.rs", 135, "Left", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE));");
  ("src/chatwidget/tests/backend_banners_tests.rs", 147, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/backend_banners_tests.rs", 156, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/backend_banners_tests.rs", 177, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/backend_banners_tests.rs", 216, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/backend_banners_tests.rs", 350, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/backend_banners_tests.rs", 381, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/bedrock_catalog_tests.rs", 53, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/bedrock_catalog_tests.rs", 59, "Char", "'5'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('5')));");
  ("src/chatwidget/tests/bedrock_catalog_tests.rs", 72, "Char", "'2'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('2')));");
  ("src/chatwidget/tests/bedrock_catalog_tests.rs", 193, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/bedrock_catalog_tests.rs", 207, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/bedrock_catalog_tests.rs", 246, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 66, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 67, "Tab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 71, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 72, "Tab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 73, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 138, "Char", "'u'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 146, "Tab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 147, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 197, "Up", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Up));");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 198, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 259, "Up", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Up));");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 265, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 277, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/collaboration_catalog_tests.rs", 90, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 183, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/chatwidget/tests/composer_submission.rs", 281, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/chatwidget/tests/composer_submission.rs", 325, "Char", "'v'", "let alt_v = KeyEvent::new(KeyCode::Char('v'), KeyModifiers::ALT);");
  ("src/chatwidget/tests/composer_submission.rs", 328, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/composer_submission.rs", 333, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/chatwidget/tests/composer_submission.rs", 338, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/composer_submission.rs", 347, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/composer_submission.rs", 359, "Tab", "", "chat.handle_restricted_key(KeyCode::Tab.into(), RestrictedInputMode::Disconnected);");
  ("src/chatwidget/tests/composer_submission.rs", 368, "End", "", "for key in [KeyCode::End, KeyCode::Left, KeyCode::Left, KeyCode::Down] {");
  ("src/chatwidget/tests/composer_submission.rs", 368, "Left", "", "for key in [KeyCode::End, KeyCode::Left, KeyCode::Left, KeyCode::Down] {");
  ("src/chatwidget/tests/composer_submission.rs", 368, "Left", "", "for key in [KeyCode::End, KeyCode::Left, KeyCode::Left, KeyCode::Down] {");
  ("src/chatwidget/tests/composer_submission.rs", 368, "Down", "", "for key in [KeyCode::End, KeyCode::Left, KeyCode::Left, KeyCode::Down] {");
  ("src/chatwidget/tests/composer_submission.rs", 371, "Null", "", "chat.handle_restricted_key(KeyCode::Null.into(), RestrictedInputMode::Disconnected);");
  ("src/chatwidget/tests/composer_submission.rs", 377, "Enter", "", "restored.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/composer_submission.rs", 391, "Esc", "", "chat.handle_restricted_key(KeyCode::Esc.into(), RestrictedInputMode::Disconnected);");
  ("src/chatwidget/tests/composer_submission.rs", 398, "Enter", "", "restored.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/composer_submission.rs", 409, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/composer_submission.rs", 465, "Char", "'v'", "let alt_v = KeyEvent::new(KeyCode::Char('v'), KeyModifiers::ALT);");
  ("src/chatwidget/tests/composer_submission.rs", 504, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 526, "Tab", "", "for key in [KeyCode::Tab, KeyCode::Enter] {");
  ("src/chatwidget/tests/composer_submission.rs", 526, "Enter", "", "for key in [KeyCode::Tab, KeyCode::Enter] {");
  ("src/chatwidget/tests/composer_submission.rs", 570, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/composer_submission.rs", 604, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/composer_submission.rs", 642, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/composer_submission.rs", 708, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 719, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 723, "Up", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Up));");
  ("src/chatwidget/tests/composer_submission.rs", 724, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 731, "Tab", "", "for key in [KeyCode::Tab, KeyCode::Enter] {");
  ("src/chatwidget/tests/composer_submission.rs", 731, "Enter", "", "for key in [KeyCode::Tab, KeyCode::Enter] {");
  ("src/chatwidget/tests/composer_submission.rs", 738, "Tab", "", "if key == KeyCode::Tab {");
  ("src/chatwidget/tests/composer_submission.rs", 754, "Up", "", "chat.chat_keymap.edit_queued_message = vec![crate::key_hint::alt(KeyCode::Up)];");
  ("src/chatwidget/tests/composer_submission.rs", 758, "Tab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/chatwidget/tests/composer_submission.rs", 759, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/composer_submission.rs", 760, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 773, "Tab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/chatwidget/tests/composer_submission.rs", 775, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 796, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 798, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 811, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 813, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 825, "Tab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/chatwidget/tests/composer_submission.rs", 833, "Char", "'r'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/composer_submission.rs", 834, "Char", "'e'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('e')));");
  ("src/chatwidget/tests/composer_submission.rs", 838, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/composer_submission.rs", 839, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 850, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 870, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 905, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 930, "BackTab", "", "KeyEvent::from(KeyCode::BackTab),");
  ("src/chatwidget/tests/composer_submission.rs", 931, "Char", "'.'", "KeyEvent::new(KeyCode::Char('.'), KeyModifiers::ALT),");
  ("src/chatwidget/tests/composer_submission.rs", 932, "Char", "','", "KeyEvent::new(KeyCode::Char(','), KeyModifiers::ALT),");
  ("src/chatwidget/tests/composer_submission.rs", 1059, "Char", "'v'", "KeyEvent::new(KeyCode::Char('v'), KeyModifiers::ALT),");
  ("src/chatwidget/tests/composer_submission.rs", 1075, "Enter", "", "source.handle_restricted_key(KeyCode::Enter.into(), RestrictedInputMode::CloudHandoff);");
  ("src/chatwidget/tests/composer_submission.rs", 1077, "Esc", "", "source.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/composer_submission.rs", 1082, "Enter", "", "source.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/composer_submission.rs", 1109, "Enter", "", "destination.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/composer_submission.rs", 1121, "Enter", "", "destination.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/composer_submission.rs", 1145, "Char", "'!'", "chat.handle_key_event(KeyCode::Char('!').into());");
  ("src/chatwidget/tests/composer_submission.rs", 1149, "Char", "'v'", "let paste = chat.handle_key_event(KeyEvent::new(KeyCode::Char('v'), KeyModifiers::ALT));");
  ("src/chatwidget/tests/composer_submission.rs", 1157, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/composer_submission.rs", 1171, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/composer_submission.rs", 1245, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 1357, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 1414, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 1476, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 1571, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 1648, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::SHIFT));");
  ("src/chatwidget/tests/composer_submission.rs", 1694, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 1743, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 1823, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 1925, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/chatwidget/tests/composer_submission.rs", 2047, "Delete", "", "source.handle_key_event(KeyEvent::from(KeyCode::Delete));");
  ("src/chatwidget/tests/composer_submission.rs", 2051, "Enter", "", "source.handle_restricted_key(KeyCode::Enter.into(), RestrictedInputMode::CloudHandoff);");
  ("src/chatwidget/tests/composer_submission.rs", 2065, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 2075, "Enter", "", "source.handle_restricted_key(KeyCode::Enter.into(), RestrictedInputMode::CloudHandoff);");
  ("src/chatwidget/tests/composer_submission.rs", 2091, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 2109, "F", "7", "chat.handle_key_event(KeyEvent::from(KeyCode::F(7)));");
  ("src/chatwidget/tests/composer_submission.rs", 2111, "F", "7", "chat.handle_key_event(KeyEvent::new(KeyCode::F(7), KeyModifiers::SHIFT));");
  ("src/chatwidget/tests/composer_submission.rs", 2172, "F", "7", "chat.handle_key_event(KeyEvent::from(KeyCode::F(7)));");
  ("src/chatwidget/tests/composer_submission.rs", 2176, "F", "7", "chat.handle_key_event(KeyEvent::new(KeyCode::F(7), KeyModifiers::SHIFT));");
  ("src/chatwidget/tests/composer_submission.rs", 2264, "Up", "", ".handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 2283, "Up", "", ".handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 2302, "Char", "'x'", ".handle_key_event(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 2304, "Right", "", ".handle_key_event(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 2351, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 2496, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 2649, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 2688, "Esc", "", "let esc = KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE);");
  ("src/chatwidget/tests/composer_submission.rs", 2723, "Char", "'c'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/composer_submission.rs", 2743, "Esc", "", "let esc = KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE);");
  ("src/chatwidget/tests/composer_submission.rs", 2750, "Char", "'i'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 2773, "F", "12", "keymap.chat.interrupt_turn = vec![crate::key_hint::plain(KeyCode::F(12))];");
  ("src/chatwidget/tests/composer_submission.rs", 2781, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 2786, "F", "12", "chat.handle_key_event(KeyEvent::new(KeyCode::F(12), KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 2816, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/composer_submission.rs", 2883, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 2930, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 3022, "Left", "", "chat.handle_key_event(KeyCode::Left.into());");
  ("src/chatwidget/tests/composer_submission.rs", 3109, "Left", "", "let recall = KeyEvent::new(KeyCode::Left, KeyModifiers::SHIFT);");
  ("src/chatwidget/tests/composer_submission.rs", 3214, "Up", "", "KeyEvent::new(KeyCode::Up, KeyModifiers::ALT),");
  ("src/chatwidget/tests/composer_submission.rs", 3222, "Up", "", "KeyEvent::new(KeyCode::Up, KeyModifiers::ALT),");
  ("src/chatwidget/tests/composer_submission.rs", 3280, "Left", "", "KeyEvent::new(KeyCode::Left, KeyModifiers::SHIFT),");
  ("src/chatwidget/tests/composer_submission.rs", 3281, "Up", "", "KeyEvent::new(KeyCode::Up, KeyModifiers::ALT),");
  ("src/chatwidget/tests/composer_submission.rs", 3313, "Left", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Left, KeyModifiers::SHIFT));");
  ("src/chatwidget/tests/composer_submission.rs", 3314, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/composer_submission.rs", 3339, "Char", "'x'", "prefix: crate::key_hint::ctrl(KeyCode::Char('x')),");
  ("src/chatwidget/tests/composer_submission.rs", 3340, "Up", "", "completion: crate::key_hint::plain(KeyCode::Up),");
  ("src/chatwidget/tests/composer_submission.rs", 3359, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 3366, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 3370, "Tab", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 4255, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 4320, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/composer_submission.rs", 4376, "Char", "'x'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('x')));");
  ("src/chatwidget/tests/composer_submission.rs", 4377, "Right", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Right));");
  ("src/chatwidget/tests/composer_submission.rs", 4385, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/composer_submission.rs", 4432, "Esc", "", "KeyEvent::from(KeyCode::Esc)");
  ("src/chatwidget/tests/composer_submission.rs", 4434, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL)");
  ("src/chatwidget/tests/composer_submission.rs", 4474, "Esc", "", "KeyCode::Esc.into(),");
  ("src/chatwidget/tests/composer_submission.rs", 4528, "Char", "'/'", "KeyEvent::new(KeyCode::Char('/'), KeyModifiers::NONE)");
  ("src/chatwidget/tests/composer_submission.rs", 4530, "Char", "'r'", "KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL)");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 29, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 50, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 66, "F", "/*n*/ 3", "keymap.list.accept = vec![key_hint::plain(KeyCode::F(/*n*/ 3))];");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 67, "F", "/*n*/ 2", "keymap.list.cancel = vec![key_hint::plain(KeyCode::F(/*n*/ 2))];");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 78, "F", "/*n*/ 3", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 3)));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 95, "F", "/*n*/ 2", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 2)));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 103, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 104, "F", "/*n*/ 3", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 3)));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 115, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 130, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 131, "F", "/*n*/ 3", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 3)));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 145, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 146, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 147, "F", "/*n*/ 3", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 3)));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 158, "F", "/*n*/ 3", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 3)));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 174, "Char", "'a'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 175, "Char", "'k'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('k'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 178, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 198, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/exec_flow.rs", 1362, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/exec_flow.rs", 1396, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/exec_flow.rs", 1927, "Char", "'y'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/exec_flow.rs", 1974, "Char", "'y'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/gateway_organization_notice_tests.rs", 31, "Char", "'1'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/gateway_organization_notice_tests.rs", 39, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/goal_menu.rs", 95, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/goal_menu.rs", 137, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/goal_menu.rs", 175, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/goal_menu.rs", 200, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/goal_menu.rs", 221, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/goal_menu.rs", 222, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/goal_validation.rs", 24, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/goal_validation.rs", 25, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/goal_validation.rs", 26, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/goal_validation.rs", 32, "Tab", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/chatwidget/tests/helpers.rs", 1755, "Right", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Right));");
  ("src/chatwidget/tests/helpers.rs", 1764, "Char", "ch", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/chatwidget/tests/history_replay.rs", 217, "BackTab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/chatwidget/tests/history_replay.rs", 266, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/history_replay.rs", 277, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/history_replay.rs", 302, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/history_replay.rs", 336, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/history_replay.rs", 415, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/history_replay.rs", 521, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/history_replay.rs", 609, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/history_replay.rs", 1987, "Char", "'c'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 33, "Down", "", "vec![KeyCode::Down, KeyCode::Enter],");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 33, "Enter", "", "vec![KeyCode::Down, KeyCode::Enter],");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 37, "Down", "", "vec![KeyCode::Down, KeyCode::Up, KeyCode::Enter],");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 37, "Up", "", "vec![KeyCode::Down, KeyCode::Up, KeyCode::Enter],");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 37, "Enter", "", "vec![KeyCode::Down, KeyCode::Up, KeyCode::Enter],");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 41, "Char", "'1'", "vec![KeyCode::Char('1')],");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 45, "Char", "'2'", "vec![KeyCode::Char('2')],");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 48, "Down", "", "(vec![KeyCode::Down, KeyCode::Esc], None),");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 48, "Esc", "", "(vec![KeyCode::Down, KeyCode::Esc], None),");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 77, "Down", "", "if key == KeyCode::Down {");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 203, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 209, "Char", "'x'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 210, "Left", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE));");
  ("src/chatwidget/tests/mcp_startup.rs", 238, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/mcp_startup.rs", 241, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/mcp_startup.rs", 263, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/mcp_startup.rs", 308, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/mcp_startup.rs", 367, "Tab", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/chatwidget/tests/mcp_startup.rs", 395, "Tab", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/chatwidget/tests/mcp_startup.rs", 412, "Enter", "", "(\"/review\", KeyCode::Enter),");
  ("src/chatwidget/tests/mcp_startup.rs", 413, "Tab", "", "(\"queued follow-up\", KeyCode::Tab),");
  ("src/chatwidget/tests/mcp_startup.rs", 424, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/tests/mcp_startup.rs", 425, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/mcp_startup.rs", 444, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/mcp_startup.rs", 445, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/mcp_startup.rs", 490, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 81, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 83, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::ALT));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 148, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 149, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 150, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 156, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 160, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 161, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 162, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 167, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 168, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 190, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 192, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::ALT));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 193, "Char", "'r'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 220, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 246, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 269, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 274, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 304, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/model_display_name_tests.rs", 52, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/model_display_name_tests.rs", 59, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/model_display_name_tests.rs", 68, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/model_picker_tests.rs", 67, "F", "3", "keymap.list.accept = vec![key_hint::plain(KeyCode::F(3))];");
  ("src/chatwidget/tests/model_picker_tests.rs", 68, "F", "2", "keymap.list.cancel = vec![key_hint::plain(KeyCode::F(2))];");
  ("src/chatwidget/tests/model_picker_tests.rs", 73, "F", "3", "chat.handle_key_event(KeyEvent::from(KeyCode::F(3)));");
  ("src/chatwidget/tests/model_picker_tests.rs", 75, "F", "2", "chat.handle_key_event(KeyEvent::from(KeyCode::F(2)));");
  ("src/chatwidget/tests/model_picker_tests.rs", 91, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/model_picker_tests.rs", 128, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/model_picker_tests.rs", 298, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::SHIFT));");
  ("src/chatwidget/tests/permission_picker_tests.rs", 67, "F", "/*n*/ 3", "keymap.list.accept = vec![key_hint::plain(KeyCode::F(/*n*/ 3))];");
  ("src/chatwidget/tests/permission_picker_tests.rs", 68, "F", "/*n*/ 2", "keymap.list.cancel = vec![key_hint::plain(KeyCode::F(/*n*/ 2))];");
  ("src/chatwidget/tests/permission_picker_tests.rs", 78, "F", "/*n*/ 3", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 3)));");
  ("src/chatwidget/tests/permission_picker_tests.rs", 87, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/permission_picker_tests.rs", 88, "F", "/*n*/ 3", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 3)));");
  ("src/chatwidget/tests/permission_picker_tests.rs", 94, "F", "/*n*/ 2", "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 2)));");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 36, "Char", "'\209\129'", "..KeyEvent::new(KeyCode::Char('\209\129'), KeyModifiers::CONTROL)");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 44, "Char", "'y'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::ALT));");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 62, "F", "8", "chat.chat_keymap.next_permission_mode = vec![crate::key_hint::plain(KeyCode::F(8))];");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 63, "F", "7", "chat.chat_keymap.previous_permission_mode = vec![crate::key_hint::plain(KeyCode::F(7))];");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 80, "F", "8", "(\":workspace\", User, KeyCode::F(8), \":workspace\", AutoReview),");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 81, "F", "8", "(\":workspace\", AutoReview, KeyCode::F(8), \":read-only\", User),");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 82, "F", "8", "(\":read-only\", User, KeyCode::F(8), \":workspace\", User),");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 83, "F", "7", "(\":read-only\", User, KeyCode::F(7), \":workspace\", AutoReview),");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 135, "F", "8", "chat.handle_key_event(KeyEvent::from(KeyCode::F(8)));");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 149, "F", "8", "chat.handle_key_event(KeyEvent::from(KeyCode::F(8)));");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 170, "F", "8", "chat.chat_keymap.next_permission_mode = vec![crate::key_hint::plain(KeyCode::F(8))];");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 187, "F", "8", "chat.handle_key_event(KeyEvent::from(KeyCode::F(8)));");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 205, "F", "8", "chat.chat_keymap.next_permission_mode = vec![crate::key_hint::plain(KeyCode::F(8))];");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 206, "F", "8", "chat.handle_key_event(KeyEvent::from(KeyCode::F(8)));");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 209, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 210, "F", "8", "chat.handle_key_event(KeyEvent::from(KeyCode::F(8)));");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 218, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 225, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 226, "F", "8", "chat.handle_key_event(KeyEvent::from(KeyCode::F(8)));");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 234, "F", "8", "chat.handle_key_event(KeyEvent::from(KeyCode::F(8)));");
  ("src/chatwidget/tests/permissions.rs", 160, "Char", "'2'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('2')));");
  ("src/chatwidget/tests/permissions.rs", 188, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/permissions.rs", 210, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/permissions.rs", 220, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/permissions.rs", 260, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/permissions.rs", 261, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 266, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/permissions.rs", 359, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 378, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/permissions.rs", 443, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 455, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 628, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 672, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 704, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/permissions.rs", 705, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 842, "Up", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Up));");
  ("src/chatwidget/tests/permissions.rs", 843, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 1054, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 1161, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/permissions.rs", 1185, "Char", "character", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(character), KeyModifiers::NONE));");
  ("src/chatwidget/tests/permissions.rs", 1196, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/permissions.rs", 1434, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/permissions.rs", 1449, "Char", "disabled_shortcut", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(disabled_shortcut)));");
  ("src/chatwidget/tests/permissions.rs", 1464, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 1500, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/permissions.rs", 1501, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 1525, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/permissions.rs", 1527, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/permissions.rs", 1528, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 1542, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 1572, "Up", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Up));");
  ("src/chatwidget/tests/permissions.rs", 1574, "Up", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Up));");
  ("src/chatwidget/tests/permissions.rs", 1576, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 1612, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 1812, "Up", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Up));");
  ("src/chatwidget/tests/permissions.rs", 1813, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 1859, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/permissions.rs", 1867, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 1918, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/permissions.rs", 1920, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/permissions.rs", 1921, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 1956, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/permissions.rs", 1990, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/plan_mode.rs", 115, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 141, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/plan_mode.rs", 142, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 252, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/plan_mode.rs", 255, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 282, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 314, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 337, "Char", "'.'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('.'), KeyModifiers::ALT));");
  ("src/chatwidget/tests/plan_mode.rs", 390, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 455, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 473, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/plan_mode.rs", 474, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 672, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 730, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 904, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/plan_mode.rs", 1015, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/plan_mode.rs", 1057, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/plan_mode.rs", 1330, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/chatwidget/tests/plan_mode.rs", 1332, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/chatwidget/tests/plan_mode.rs", 1342, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/plan_mode.rs", 1363, "Up", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Up));");
  ("src/chatwidget/tests/plan_mode.rs", 1370, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 1422, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/plan_mode.rs", 1436, "BackTab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/chatwidget/tests/plan_mode.rs", 1440, "BackTab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/chatwidget/tests/plan_mode.rs", 1446, "BackTab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/chatwidget/tests/plan_mode.rs", 1535, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/plan_mode.rs", 1568, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/plan_mode.rs", 1574, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/plan_mode.rs", 1593, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/plan_mode.rs", 1597, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/plan_mode.rs", 1607, "Backspace", "", "chat.handle_key_event(KeyCode::Backspace.into());");
  ("src/chatwidget/tests/plan_mode.rs", 1612, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/plan_mode.rs", 1626, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 1649, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 1670, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 1672, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 1685, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 1687, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 1699, "Tab", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/chatwidget/tests/plan_mode.rs", 1718, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plan_mode.rs", 1793, "Char", "'x'", "chat.handle_key_event(KeyCode::Char('x').into());");
  ("src/chatwidget/tests/plan_mode.rs", 1794, "Right", "", "chat.handle_key_event(KeyCode::Right.into());");
  ("src/chatwidget/tests/plan_mode.rs", 1795, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/plan_mode.rs", 1796, "Char", "'.'", "chat.handle_key_event(KeyCode::Char('.').into());");
  ("src/chatwidget/tests/plan_mode.rs", 1894, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 19, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 45, "Tab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 57, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 123, "Char", "ch", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 125, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 154, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 158, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 165, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 169, "Tab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 183, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 416, "Up", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Up));");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 427, "End", "", "chat.handle_key_event(KeyEvent::from(KeyCode::End));");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 430, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 733, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 80, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/popups_and_settings.rs", 342, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 356, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 419, "Char", "'u'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/popups_and_settings.rs", 420, "Char", "'u'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/popups_and_settings.rs", 516, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/popups_and_settings.rs", 524, "Right", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Right));");
  ("src/chatwidget/tests/popups_and_settings.rs", 582, "Char", "'r'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/popups_and_settings.rs", 595, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1003, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1010, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1163, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1240, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1241, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1302, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1303, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1373, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1511, "Tab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1566, "Right", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Right));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1720, "Right", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Right));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1729, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1779, "Right", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Right));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1787, "Left", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Left));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1790, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1862, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 2017, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 2018, "Char", "' '", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::NONE));");
  ("src/chatwidget/tests/popups_and_settings.rs", 2034, "Tab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/chatwidget/tests/popups_and_settings.rs", 2086, "Tab", "", "keymap.list.move_down = vec![crate::key_hint::plain(KeyCode::Tab)];");
  ("src/chatwidget/tests/popups_and_settings.rs", 2144, "Char", "' '", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::NONE));");
  ("src/chatwidget/tests/popups_and_settings.rs", 2184, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 2186, "Char", "' '", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::NONE));");
  ("src/chatwidget/tests/popups_and_settings.rs", 2310, "Right", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Right));");
  ("src/chatwidget/tests/popups_and_settings.rs", 2356, "Right", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Right));");
  ("src/chatwidget/tests/popups_and_settings.rs", 2357, "Right", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Right));");
  ("src/chatwidget/tests/popups_and_settings.rs", 2429, "Right", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Right));");
  ("src/chatwidget/tests/popups_and_settings.rs", 2487, "Backspace", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Backspace));");
  ("src/chatwidget/tests/popups_and_settings.rs", 2691, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/popups_and_settings.rs", 2693, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/popups_and_settings.rs", 2946, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3212, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3517, "F", "2", "keymap.cancel = vec![crate::key_hint::plain(KeyCode::F(2))];");
  ("src/chatwidget/tests/popups_and_settings.rs", 3534, "Char", "' '", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::NONE));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3541, "F", "2", "chat.handle_key_event(KeyEvent::new(KeyCode::F(2), KeyModifiers::NONE));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3566, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3611, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3622, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3652, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3653, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3654, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3659, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3661, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3673, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3674, "Char", "' '", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(' ')));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3675, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3694, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3695, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3696, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3697, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3726, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3746, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3755, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3781, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3817, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3848, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3861, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3872, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3890, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3920, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3924, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3926, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3939, "Enter", "", "KeyCode::Enter");
  ("src/chatwidget/tests/popups_and_settings.rs", 3941, "Esc", "", "KeyCode::Esc");
  ("src/chatwidget/tests/popups_and_settings.rs", 3975, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3996, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/popups_and_settings.rs", 4166, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 4167, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 4203, "Down", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/popups_and_settings.rs", 4204, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 4211, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 4264, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 4319, "Char", "'.'", "KeyEvent::new(KeyCode::Char('.'), KeyModifiers::ALT),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4320, "Up", "", "KeyEvent::new(KeyCode::Up, KeyModifiers::SHIFT),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4331, "Char", "','", "KeyEvent::new(KeyCode::Char(','), KeyModifiers::ALT),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4332, "Down", "", "KeyEvent::new(KeyCode::Down, KeyModifiers::SHIFT),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4344, "Char", "'c'", "chat.arm_quit_shortcut(key_hint::ctrl(KeyCode::Char('c')));");
  ("src/chatwidget/tests/popups_and_settings.rs", 4346, "Char", "'.'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('.'), KeyModifiers::ALT));");
  ("src/chatwidget/tests/popups_and_settings.rs", 4367, "Char", "'.'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('.'), KeyModifiers::ALT));");
  ("src/chatwidget/tests/popups_and_settings.rs", 4388, "Char", "'.'", "KeyEvent::new(KeyCode::Char('.'), KeyModifiers::ALT),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4389, "Up", "", "KeyEvent::new(KeyCode::Up, KeyModifiers::SHIFT),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4443, "Char", "'.'", "if key.code == KeyCode::Char('.') {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4489, "Char", "'.'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('.'), KeyModifiers::ALT));");
  ("src/chatwidget/tests/popups_and_settings.rs", 4536, "Char", "','", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(','), KeyModifiers::ALT));");
  ("src/chatwidget/tests/popups_and_settings.rs", 4659, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/popups_and_settings.rs", 4685, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/popups_and_settings.rs", 4710, "Enter", "", "KeyCode::Enter,");
  ("src/chatwidget/tests/popups_and_settings.rs", 4711, "Char", "'1'", "KeyCode::Char('1'),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4712, "PageDown", "", "KeyCode::PageDown,");
  ("src/chatwidget/tests/popups_and_settings.rs", 4713, "PageDown", "", "KeyCode::PageDown,");
  ("src/chatwidget/tests/popups_and_settings.rs", 4723, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/popups_and_settings.rs", 4772, "Char", "'1'", "chat.handle_key_event(KeyCode::Char('1').into());");
  ("src/chatwidget/tests/popups_and_settings.rs", 4790, "Char", "'2'", "chat.handle_key_event(KeyCode::Char('2').into());");
  ("src/chatwidget/tests/popups_and_settings.rs", 4806, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/popups_and_settings.rs", 4847, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/tests/program_status.rs", 54, "Char", "'y'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 24, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 51, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 54, "Char", "ch", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 56, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::ALT));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 58, "Char", "ch", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 63, "Char", "'r'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 64, "Char", "'e'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('e')));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 103, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 107, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 134, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 136, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::ALT));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 142, "Char", "'r'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 143, "Char", "'e'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('e')));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 152, "Char", "'+'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('+')));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 175, "Char", "'z'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('z')));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 176, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 179, "Backspace", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Backspace));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 187, "Enter", "", "MainInput::HistoryAccept => KeyEvent::from(KeyCode::Enter),");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 188, "Esc", "", "_ => KeyEvent::from(KeyCode::Esc),");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 238, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 299, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 332, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 371, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 418, "Up", "", "let next = KeyEvent::new(KeyCode::Up, KeyModifiers::ALT);");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 432, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::ALT));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 448, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 452, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 468, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 469, "Char", "'N'", "chat.handle_key_event(KeyCode::Char('N').into());");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 472, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/questions_tests.rs", 19, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 21, "Char", "']'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(']'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/questions_tests.rs", 25, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 29, "Char", "']'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(']'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/questions_tests.rs", 44, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 45, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 54, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 60, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/questions_tests.rs", 63, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 102, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 104, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 106, "Char", "']'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(']'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/questions_tests.rs", 146, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/chatwidget/tests/questions_tests.rs", 181, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 191, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/chatwidget/tests/questions_tests.rs", 203, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/questions_tests.rs", 230, "Tab", "", "KeyCode::Tab");
  ("src/chatwidget/tests/questions_tests.rs", 232, "Enter", "", "KeyCode::Enter");
  ("src/chatwidget/tests/questions_tests.rs", 266, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 283, "Tab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/chatwidget/tests/questions_tests.rs", 303, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 305, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 322, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 324, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 463, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 465, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 468, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/questions_tests.rs", 496, "Left", "", "restored.handle_key_event(KeyEvent::new(KeyCode::Left, KeyModifiers::SHIFT));");
  ("src/chatwidget/tests/questions_tests.rs", 500, "Enter", "", "restored.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/questions_tests.rs", 513, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 525, "Up", "", "KeyEvent::new(KeyCode::Up, KeyModifiers::ALT),");
  ("src/chatwidget/tests/questions_tests.rs", 530, "Enter", "", "KeyEvent::from(KeyCode::Enter),");
  ("src/chatwidget/tests/questions_tests.rs", 536, "Char", "']'", "KeyEvent::new(KeyCode::Char(']'), KeyModifiers::CONTROL),");
  ("src/chatwidget/tests/questions_tests.rs", 566, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 569, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 577, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 595, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 597, "Char", "'2'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('2')));");
  ("src/chatwidget/tests/questions_tests.rs", 599, "Char", "'i'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('i')));");
  ("src/chatwidget/tests/questions_tests.rs", 602, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/questions_tests.rs", 604, "Char", "ch", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/chatwidget/tests/questions_tests.rs", 610, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 615, "Char", "ch", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/chatwidget/tests/questions_tests.rs", 618, "Char", "'u'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('u')));");
  ("src/chatwidget/tests/questions_tests.rs", 620, "Char", "'r'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/questions_tests.rs", 622, "Char", "'u'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('u')));");
  ("src/chatwidget/tests/questions_tests.rs", 624, "Char", "ch", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/chatwidget/tests/questions_tests.rs", 627, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 631, "Char", "ch", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/chatwidget/tests/questions_tests.rs", 634, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/questions_tests.rs", 635, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 671, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 676, "Up", "", "(KeyCode::Up, \"newest answer\"),");
  ("src/chatwidget/tests/questions_tests.rs", 677, "Up", "", "(KeyCode::Up, \"earlier answer\"),");
  ("src/chatwidget/tests/questions_tests.rs", 678, "Down", "", "(KeyCode::Down, \"newest answer\"),");
  ("src/chatwidget/tests/questions_tests.rs", 687, "Char", "'c'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/questions_tests.rs", 692, "Char", "ch", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/chatwidget/tests/questions_tests.rs", 703, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 705, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 725, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 736, "Esc", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/chatwidget/tests/questions_tests.rs", 752, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 754, "Char", "'2'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('2')));");
  ("src/chatwidget/tests/questions_tests.rs", 759, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 764, "Char", "'5'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char('5'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/questions_tests.rs", 794, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 807, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 810, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 813, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 824, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 826, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 828, "Tab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/chatwidget/tests/questions_tests.rs", 830, "Tab", "", "let mut repeat = KeyEvent::from(KeyCode::Tab);");
  ("src/chatwidget/tests/questions_tests.rs", 835, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/questions_tests.rs", 854, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/chatwidget/tests/questions_tests.rs", 855, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 857, "Char", "']'", "KeyEvent::new(KeyCode::Char(']'), KeyModifiers::CONTROL)");
  ("src/chatwidget/tests/questions_tests.rs", 859, "Enter", "", "KeyCode::Enter.into()");
  ("src/chatwidget/tests/questions_tests.rs", 862, "Char", "'1'", "chat.handle_key_event(KeyCode::Char('1').into());");
  ("src/chatwidget/tests/questions_tests.rs", 881, "Char", "key", "chat.handle_key_event(KeyEvent::from(KeyCode::Char(key)));");
  ("src/chatwidget/tests/questions_tests.rs", 884, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 887, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/questions_tests.rs", 888, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 889, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 890, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/chatwidget/tests/questions_tests.rs", 893, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 898, "Char", "']'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(']'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/questions_tests.rs", 910, "Char", "'2'", "chat.handle_key_event(KeyCode::Char('2').into());");
  ("src/chatwidget/tests/questions_tests.rs", 913, "Char", "'1'", "chat.handle_key_event(KeyCode::Char('1').into());");
  ("src/chatwidget/tests/questions_tests.rs", 937, "Enter", "", "for key in [KeyCode::Enter, KeyCode::Char('1')] {");
  ("src/chatwidget/tests/questions_tests.rs", 937, "Char", "'1'", "for key in [KeyCode::Enter, KeyCode::Char('1')] {");
  ("src/chatwidget/tests/questions_tests.rs", 951, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 968, "Up", "", "let forward = KeyEvent::new(KeyCode::Up, KeyModifiers::ALT);");
  ("src/chatwidget/tests/questions_tests.rs", 983, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 1005, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1006, "Char", "'2'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('2')));");
  ("src/chatwidget/tests/questions_tests.rs", 1042, "Char", "']'", "chat.handle_question_key(KeyEvent::new(KeyCode::Char(']'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/questions_tests.rs", 1043, "Enter", "", "chat.handle_question_key(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 1046, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1048, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1057, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1115, "Left", "", "let forward_hint = key_hint::shift(KeyCode::Left).display_label();");
  ("src/chatwidget/tests/questions_tests.rs", 1116, "Right", "", "let backward_hint = key_hint::shift(KeyCode::Right).display_label();");
  ("src/chatwidget/tests/questions_tests.rs", 1128, "Left", "", "KeyEvent::new(KeyCode::Left, KeyModifiers::SHIFT),");
  ("src/chatwidget/tests/questions_tests.rs", 1129, "Right", "", "KeyEvent::new(KeyCode::Right, KeyModifiers::SHIFT),");
  ("src/chatwidget/tests/questions_tests.rs", 1132, "Up", "", "KeyEvent::new(KeyCode::Up, KeyModifiers::ALT),");
  ("src/chatwidget/tests/questions_tests.rs", 1133, "Down", "", "KeyEvent::new(KeyCode::Down, KeyModifiers::ALT),");
  ("src/chatwidget/tests/questions_tests.rs", 1140, "Left", "", "if forward.code == KeyCode::Left {");
  ("src/chatwidget/tests/questions_tests.rs", 1167, "Up", "", "let forward_hint = key_hint::alt(KeyCode::Up).display_label();");
  ("src/chatwidget/tests/questions_tests.rs", 1171, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1189, "Char", "'x'", "prefix: key_hint::ctrl(KeyCode::Char('x')),");
  ("src/chatwidget/tests/questions_tests.rs", 1195, "Down", "", "assert!(rendered.contains(&format!(\"{} main prompt\", hint(KeyCode::Down))));");
  ("src/chatwidget/tests/questions_tests.rs", 1196, "Up", "", "assert!(rendered.contains(&format!(\"{} next question\", hint(KeyCode::Up))));");
  ("src/chatwidget/tests/questions_tests.rs", 1197, "Right", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Right, KeyModifiers::SHIFT));");
  ("src/chatwidget/tests/questions_tests.rs", 1200, "Up", "", ".contains(&format!(\"{} to answer\", hint(KeyCode::Up)))");
  ("src/chatwidget/tests/questions_tests.rs", 1213, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1271, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 1358, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1361, "Char", "']'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(']'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/questions_tests.rs", 1391, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1395, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/chatwidget/tests/questions_tests.rs", 1436, "Left", "", "let answer = KeyEvent::new(KeyCode::Left, KeyModifiers::SHIFT);");
  ("src/chatwidget/tests/questions_tests.rs", 1481, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1502, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1504, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1509, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/questions_tests.rs", 1510, "Char", "']'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(']'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/questions_tests.rs", 1517, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/questions_tests.rs", 1531, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1534, "Tab", "", "KeyCode::Tab.into()");
  ("src/chatwidget/tests/questions_tests.rs", 1536, "Enter", "", "KeyCode::Enter.into()");
  ("src/chatwidget/tests/questions_tests.rs", 1540, "Char", "']'", "let skip = KeyEvent::new(KeyCode::Char(']'), KeyModifiers::CONTROL);");
  ("src/chatwidget/tests/questions_tests.rs", 1571, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1573, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/questions_tests.rs", 1607, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1611, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/questions_tests.rs", 1630, "Up", "", "let next = KeyEvent::new(KeyCode::Up, KeyModifiers::ALT);");
  ("src/chatwidget/tests/questions_tests.rs", 1635, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1638, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/questions_tests.rs", 1639, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/questions_tests.rs", 1640, "Char", "']'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(']'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/questions_tests.rs", 1648, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/questions_tests.rs", 1666, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/chatwidget/tests/questions_tests.rs", 1668, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/questions_tests.rs", 1677, "Char", "']'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(']'), KeyModifiers::CONTROL));");
  ("src/chatwidget/tests/quick_dials_tests.rs", 64, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 65, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 75, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 76, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 77, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 87, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 88, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 89, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 90, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 128, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 156, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 181, "Esc", "", "let escape = KeyCode::Esc.into();");
  ("src/chatwidget/tests/quick_dials_tests.rs", 185, "Esc", "", "KeyCode::Esc,");
  ("src/chatwidget/tests/quick_dials_tests.rs", 200, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 207, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 212, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 231, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 233, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 237, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 246, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 249, "Char", "'d'", "chat.handle_key_event(KeyCode::Char('d').into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 254, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 265, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 276, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 290, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 333, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 346, "Char", "'s'", "chat.handle_key_event(KeyCode::Char('s').into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 347, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/tests/quick_dials_tests.rs", 356, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/review_mode.rs", 304, "Esc", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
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
   app/turn_tips.rs line 51 is_final_answer requires the
   agent message text to be non-empty after Rust str::trim
   (Unicode White_Space);
   Codex_exit_attachment_rename_tips_chooser_surface
   .is_final_answer tested blankness with OCaml
   String.trim (ASCII whitespace only), so an NBSP-only
   or ideographic-space-only final answer wrongly counted
   as a final answer for completion tips.  Negative probe:
   Unicode-blank texts are not final answers in either
   accepted phase; a real answer padded with NBSP still
   counts, and a commentary-phase answer never does. *)
let turn_tips_unicode_trim_pin =
  let module T =
    Codex_exit_attachment_rename_tips_chooser_surface
  in
  let nbsp = "\194\160" in
  let ideo = "\227\128\128" in
  (not (T.is_final_answer ~text:nbsp ~phase:None))
  && (not
        (T.is_final_answer ~text:ideo
           ~phase:(Some "FinalAnswer")))
  && T.is_final_answer ~text:(nbsp ^ "done" ^ ideo)
       ~phase:None
  && T.is_final_answer ~text:(nbsp ^ "done" ^ ideo)
       ~phase:(Some "FinalAnswer")
  && not
       (T.is_final_answer ~text:"done"
          ~phase:(Some "Commentary"))

let key_code_app_server_review_mode_tests_pin =
  List.length embodied_entries = 700
  && count_variant "Enter" = 232
  && count_variant "Char" = 114
  && count_variant "Up" = 87
  && count_variant "Esc" = 83
  && count_variant "Down" = 68
  && count_variant "F" = 40
  && count_variant "Tab" = 33
  && count_variant "Right" = 15
  && count_variant "Left" = 14
  && count_variant "BackTab" = 5
  && count_variant "Backspace" = 3
  && count_variant "End" = 2
  && count_variant "PageDown" = 2
  && count_variant "Null" = 1
  && count_variant "Delete" = 1
  && List.length distinct_files = 30
  && (match embodied_entries with
      | (path, line, variant, arg, _) :: _ ->
          path = "src/chatwidget/tests/app_server.rs"
          && line = 1540 && variant = "Esc" && arg = ""
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, variant, arg, _ ->
          path = "src/chatwidget/tests/review_mode.rs"
          && line = 304 && variant = "Esc" && arg = ""
      | exception _ -> false)
  && count_category K.Character_key = 114
  && count_category K.Confirm_key = 232
  && count_category K.Cancel_key = 83
  && count_category K.Navigation_key = 188
  && count_category K.Editing_key = 4
  && count_category K.Focus_key = 38
  && count_category K.Function_key = 40
  && count_category K.Modifier_key = 0
  && count_category K.System_key = 0
  && count_category K.Placeholder_key = 1
  && List.for_all
       (fun (_, _, variant, arg, _) ->
         match K.category_of_variant variant with
         | K.Unknown_variant _ -> false
         | _ -> K.code_of_occurrence variant arg <> None)
       embodied_entries
  && turn_tips_unicode_trim_pin
