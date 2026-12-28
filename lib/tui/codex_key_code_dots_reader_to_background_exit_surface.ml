(* Key-code occurrence semantics surface: second embodied
   chunk of the key-event branch census opened in round
   fifty-eight.  Upstream codex-rs/tui at 52baeae; census
   definition in codex_key_code_census_registry (every
   named-variant KeyCode occurrence, path-component order,
   then line, then column; 7,416 in 399 files).  This
   chunk embodies occurrences 701..1,400
   (src/app/dots/reader_tests.rs:2034 KeyCode::Char(ch)
   .. src/app/tests/background_exit_tests.rs:822
   KeyCode::Char('x'); Char 231, Esc 128, Enter 123,
   Left 31, Tab 31, F 31, Right 20, Down 19, Up 18,
   End 15, Home 13, PageUp 9, Backspace 8, PageDown 8,
   Insert 5, BackTab 5, Delete 3, Null 1, Modifier 1)
   across 47 files, each entry carrying source, line,
   variant, parenthesised argument and trimmed source
   line.  Category classification and the Codex_key.code
   mapping are reused from the round fifty-eight surface.
   ococ overlap: tui_notty / tui_input key mapping
   registered only, no replacement. *)

module K = Codex_key_code_activation_to_dots_reader_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/app/dots/reader_tests.rs", 2034, "Char", "ch", "app.chat_widget.handle_key_event(KeyCode::Char(ch).into());");
  ("src/app/dots/reader_tests.rs", 2039, "Backspace", "", "app.chat_widget.handle_key_event(KeyCode::Backspace.into());");
  ("src/app/dots/reader_tests.rs", 2049, "Left", "", "app.chat_widget.handle_key_event(KeyCode::Left.into());");
  ("src/app/dots/reader_tests.rs", 2058, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/dots/reader_tests.rs", 2160, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/dots/reader_tests.rs", 2965, "Char", "'x'", "let prefix = KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL);");
  ("src/app/dots/reader_tests.rs", 2966, "Char", "'y'", "let suffix = KeyCode::Char('y').into();");
  ("src/app/dots/reader_tests.rs", 2968, "Char", "'+'", "TuiEvent::Key(KeyCode::Char('+').into()),");
  ("src/app/dots/reader_tests.rs", 2981, "Backspace", "", "TuiEvent::Key(KeyCode::Backspace.into()),");
  ("src/app/dots/reader_tests.rs", 3003, "Char", "'+'", "(KeyCode::Char('+'), \"\"),");
  ("src/app/dots/reader_tests.rs", 3004, "Esc", "", "(KeyCode::Esc, \"+\"),");
  ("src/app/dots/reader_tests.rs", 3005, "Char", "'+'", "(KeyCode::Char('+'), \"++\"),");
  ("src/app/dots/reader_tests.rs", 3328, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/dots/reader_tests.rs", 3423, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/dots/replies.rs", 193, "Esc", "", "|| !crate::key_hint::plain(KeyCode::Esc).is_press(key)");
  ("src/app/dots/reply_tests.rs", 62, "Char", "ch", "let ctrl = |ch| KeyEvent::new(KeyCode::Char(ch), KeyModifiers::CONTROL);");
  ("src/app/dots/reply_tests.rs", 63, "Char", "'+'", "let plus = KeyEvent::from(KeyCode::Char('+'));");
  ("src/app/dots/reply_tests.rs", 78, "Char", "'o'", "(KeyCode::Char('o').into(), true),");
  ("src/app/dots/reply_tests.rs", 126, "Char", "c", "let key = |c| TuiEvent::Key(KeyCode::Char(c).into());");
  ("src/app/dots/reply_tests.rs", 156, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/dots/reply_tests.rs", 293, "Char", "'x'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL)),");
  ("src/app/dots/reply_tests.rs", 294, "Char", "'['", "TuiEvent::Key(KeyCode::Char('[').into()),");
  ("src/app/dots/reply_tests.rs", 295, "Home", "", "TuiEvent::Key(KeyCode::Home.into()),");
  ("src/app/dots/reply_tests.rs", 296, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/dots/reply_tests.rs", 463, "Char", "'x'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL)),");
  ("src/app/dots/reply_tests.rs", 464, "Char", "'['", "TuiEvent::Key(KeyCode::Char('[').into()),");
  ("src/app/dots/reply_tests.rs", 466, "Char", "'k'", "TuiEvent::Key(KeyCode::Char('k').into()),");
  ("src/app/dots/reply_tests.rs", 467, "Char", "'k'", "TuiEvent::Key(KeyCode::Char('k').into()),");
  ("src/app/dots/reply_tests.rs", 468, "Char", "'k'", "TuiEvent::Key(KeyCode::Char('k').into()),");
  ("src/app/dots/reply_tests.rs", 469, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/dots/reply_tests.rs", 506, "Char", "'r'", "TuiEvent::Key(KeyCode::Char('r').into()),");
  ("src/app/dots/reply_tests.rs", 511, "Char", "'r'", "TuiEvent::Key(KeyCode::Char('r').into()),");
  ("src/app/dots/reply_tests.rs", 512, "Char", "'j'", "TuiEvent::Key(KeyCode::Char('j').into()),");
  ("src/app/dots/reply_tests.rs", 513, "End", "", "TuiEvent::Key(KeyCode::End.into()),");
  ("src/app/dots/reply_tests.rs", 545, "Tab", "", "TuiEvent::Key(KeyCode::Tab.into()),");
  ("src/app/dots/reply_tests.rs", 556, "Char", "'c'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL))");
  ("src/app/dots/reply_tests.rs", 647, "Enter", "", "view.handle_key(KeyCode::Enter.into(), cells);");
  ("src/app/dots/reply_tests.rs", 703, "Char", "'x'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL)),");
  ("src/app/dots/reply_tests.rs", 704, "Char", "'['", "TuiEvent::Key(KeyCode::Char('[').into()),");
  ("src/app/dots/reply_tests.rs", 706, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/dots/reply_tests.rs", 731, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/dots/reply_tests.rs", 747, "Enter", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Enter.into())))");
  ("src/app/dots/reply_tests.rs", 806, "Char", "'x'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL)),");
  ("src/app/dots/reply_tests.rs", 807, "Char", "'['", "TuiEvent::Key(KeyCode::Char('[').into()),");
  ("src/app/dots/reply_tests.rs", 809, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/dots/reply_tests.rs", 815, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/dots/reply_tests.rs", 819, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/dots/reply_tests.rs", 831, "F", "3", "TuiEvent::Key(KeyCode::F(3).into()),");
  ("src/app/dots/reply_tests.rs", 834, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/dots/reply_tests.rs", 835, "Char", "'x'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL)),");
  ("src/app/dots/reply_tests.rs", 836, "Char", "'['", "TuiEvent::Key(KeyCode::Char('[').into()),");
  ("src/app/dots/reply_tests.rs", 838, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/dots/reply_tests.rs", 840, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/dots/reply_tests.rs", 842, "Char", "'p'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL)),");
  ("src/app/dots/reply_tests.rs", 844, "Char", "'r'", "TuiEvent::Key(KeyCode::Char('r').into()),");
  ("src/app/dots/reply_tests.rs", 858, "Char", "'x'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL)),");
  ("src/app/dots/reply_tests.rs", 859, "Char", "'['", "TuiEvent::Key(KeyCode::Char('[').into()),");
  ("src/app/dots/reply_tests.rs", 861, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/dots/reply_tests.rs", 863, "Char", "'g'", "TuiEvent::Key(KeyCode::Char('g').into()),");
  ("src/app/dots/reply_tests.rs", 869, "Enter", "", "for event in [TuiEvent::Key(KeyCode::Enter.into()), TuiEvent::Draw] {");
  ("src/app/empty_state_animation_tests.rs", 68, "Esc", "", "KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE),");
  ("src/app/empty_state_animation_tests.rs", 80, "Char", "'?'", "for (key, visible) in [(KeyCode::Char('?'), false), (KeyCode::Right, true)] {");
  ("src/app/empty_state_animation_tests.rs", 80, "Right", "", "for (key, visible) in [(KeyCode::Char('?'), false), (KeyCode::Right, true)] {");
  ("src/app/empty_state_animation_tests.rs", 276, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/history_pagination_tests.rs", 101, "Char", "key", "view.handle_key(KeyCode::Char(key).into(), cells);");
  ("src/app/input/legacy.rs", 109, "Char", "c", "code: KeyCode::Char(c),");
  ("src/app/input/select_mode.rs", 14, "Esc", "", "&& matches!(code, KeyCode::Esc | KeyCode::Enter | KeyCode::Char('q')))");
  ("src/app/input/select_mode.rs", 14, "Enter", "", "&& matches!(code, KeyCode::Esc | KeyCode::Enter | KeyCode::Char('q')))");
  ("src/app/input/select_mode.rs", 14, "Char", "'q'", "&& matches!(code, KeyCode::Esc | KeyCode::Enter | KeyCode::Char('q')))");
  ("src/app/input/select_mode.rs", 40, "Esc", "", "&& (code == KeyCode::Esc");
  ("src/app/input/select_mode.rs", 42, "Enter", "", "&& matches!(code, KeyCode::Enter | KeyCode::PageUp | KeyCode::PageDown))");
  ("src/app/input/select_mode.rs", 42, "PageUp", "", "&& matches!(code, KeyCode::Enter | KeyCode::PageUp | KeyCode::PageDown))");
  ("src/app/input/select_mode.rs", 42, "PageDown", "", "&& matches!(code, KeyCode::Enter | KeyCode::PageUp | KeyCode::PageDown))");
  ("src/app/input/select_mode.rs", 44, "Char", "'c' | 'n' | 'p'", "&& matches!(code, KeyCode::Char('c' | 'n' | 'p'))));");
  ("src/app/input/select_mode.rs", 51, "Enter", "", "KeyCode::Enter | KeyCode::Esc | KeyCode::Char('q' | '/' | 'o' | 'y'),");
  ("src/app/input/select_mode.rs", 51, "Esc", "", "KeyCode::Enter | KeyCode::Esc | KeyCode::Char('q' | '/' | 'o' | 'y'),");
  ("src/app/input/select_mode.rs", 51, "Char", "'q' | '/' | 'o' | 'y'", "KeyCode::Enter | KeyCode::Esc | KeyCode::Char('q' | '/' | 'o' | 'y'),");
  ("src/app/input/select_mode.rs", 54, "Char", "' '", "KeyCode::Char(' '),");
  ("src/app/input/select_mode.rs", 57, "Char", "'v' | 'n' | 'g' | '$'", "KeyCode::Char('v' | 'n' | 'g' | '$'),");
  ("src/app/input/select_mode.rs", 60, "Left", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down,");
  ("src/app/input/select_mode.rs", 60, "Right", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down,");
  ("src/app/input/select_mode.rs", 60, "Up", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down,");
  ("src/app/input/select_mode.rs", 60, "Down", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down,");
  ("src/app/input/select_mode.rs", 63, "Char", "'h' | 'l' | 'k' | 'j' | 'w' | 'b' | 'e' | '0'", "KeyCode::Char('h' | 'l' | 'k' | 'j' | 'w' | 'b' | 'e' | '0'),");
  ("src/app/input/select_mode.rs", 66, "Home", "", "KeyCode::Home | KeyCode::End,");
  ("src/app/input/select_mode.rs", 66, "End", "", "KeyCode::Home | KeyCode::End,");
  ("src/app/input/select_mode.rs", 68, "PageUp", "", ") | (KeyCode::PageUp | KeyCode::PageDown, KeyModifiers::NONE)");
  ("src/app/input/select_mode.rs", 68, "PageDown", "", ") | (KeyCode::PageUp | KeyCode::PageDown, KeyModifiers::NONE)");
  ("src/app/input/select_mode.rs", 69, "Char", "'b' | 'f' | 'u' | 'd'", "| (KeyCode::Char('b' | 'f' | 'u' | 'd'), KeyModifiers::CONTROL)");
  ("src/app/input.rs", 85, "Esc", "", "let escape = KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE);");
  ("src/app/input.rs", 109, "Char", "_", "&& matches!(key_event.code, KeyCode::Char(_))");
  ("src/app/input.rs", 238, "Char", "'k'", "&& (crate::key_hint::plain(KeyCode::Char('k')).is_press(key_event)");
  ("src/app/input.rs", 685, "Char", "'c'", "if pressed && crate::key_hint::ctrl(KeyCode::Char('c')).is_press(key_event) {");
  ("src/app/input.rs", 699, "Esc", "", "&& (crate::key_hint::plain(KeyCode::Esc).is_press(key_event)");
  ("src/app/input.rs", 718, "Esc", "", "if key_event.code == KeyCode::Esc");
  ("src/app/input.rs", 734, "Char", "'c'", "KeyCode::Char('c') if self.chat_widget.rollout_path().is_some() => {");
  ("src/app/input.rs", 741, "Char", "'n'", "KeyCode::Char('n') => {");
  ("src/app/input.rs", 745, "Esc", "", "KeyCode::Esc => {");
  ("src/app/input.rs", 758, "Esc", "", "if key_event.code == KeyCode::Esc && modifiers == KeyModifiers::NONE {");
  ("src/app/input.rs", 763, "Char", "'q' | 'Q'", "KeyCode::Char('q' | 'Q') => {");
  ("src/app/input.rs", 766, "Char", "'c' | 'C'", "KeyCode::Char('c' | 'C') => {");
  ("src/app/input.rs", 777, "Char", "'f' | 'F'", "&& matches!(key_event.code, KeyCode::Char('f' | 'F'))");
  ("src/app/input.rs", 786, "Char", "'u' | 'U'", "matches!(key_event.code, KeyCode::Char('u' | 'U'))");
  ("src/app/input.rs", 788, "Char", "'r' | 'R'", "matches!(key_event.code, KeyCode::Char('r' | 'R'))");
  ("src/app/input.rs", 886, "Char", "'c'", "&& !crate::key_hint::ctrl(KeyCode::Char('c')).is_press(key_event)");
  ("src/app/input.rs", 901, "Esc", "", "if matches!(key_event.code, KeyCode::Esc)");
  ("src/app/input.rs", 927, "Enter", "", "code: KeyCode::Enter,");
  ("src/app/input.rs", 946, "Esc", "", "if key_event.code != KeyCode::Esc && self.backtrack.primed {");
  ("src/app/input.rs", 969, "Char", "'/'", "|| bindings.contains(&crate::key_hint::ctrl(KeyCode::Char('/')))");
  ("src/app/input.rs", 970, "Char", "'7'", "&& crate::key_hint::ctrl(KeyCode::Char('7')).is_press(key)");
  ("src/app/input.rs", 1057, "Char", "'c' | 'd'", "&& matches!(key_event.code, KeyCode::Char('c' | 'd')))");
  ("src/app/input_ownership_tests.rs", 21, "Char", "'p'", "KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL),");
  ("src/app/input_ownership_tests.rs", 22, "Enter", "", "KeyCode::Enter.into(),");
  ("src/app/input_ownership_tests.rs", 23, "Esc", "", "KeyCode::Esc.into(),");
  ("src/app/input_ownership_tests.rs", 32, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL)");
  ("src/app/input_ownership_tests.rs", 39, "Char", "' '", "KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL),");
  ("src/app/input_ownership_tests.rs", 45, "Right", "", ".handle_key(KeyCode::Right.into(), &thread_view.transcript_cells);");
  ("src/app/input_ownership_tests.rs", 47, "Char", "'c'", "let copy = KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL);");
  ("src/app/input_ownership_tests.rs", 70, "Char", "'c'", "let inspect = KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL | modifier);");
  ("src/app/input_ownership_tests.rs", 82, "Char", "cancel", ".handle_key_event(KeyEvent::new(KeyCode::Char(cancel), KeyModifiers::CONTROL));");
  ("src/app/model_welcome_tests.rs", 183, "Tab", "", "let tab = || TuiEvent::Key(KeyCode::Tab.into());");
  ("src/app/model_welcome_tests.rs", 474, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/model_welcome_tests.rs", 683, "Tab", "", "let tab = TuiEvent::Key(KeyCode::Tab.into());");
  ("src/app/owned_transcript.rs", 1612, "Char", "_", "KeyCode::Char(_) => {");
  ("src/app/owned_transcript.rs", 1618, "Enter", "", "KeyCode::Enter => {");
  ("src/app/owned_transcript.rs", 1621, "Tab", "", "KeyCode::Tab => key.modifiers != KeyModifiers::NONE,");
  ("src/app/owned_transcript.rs", 1646, "Esc", "", "&& crate::key_hint::plain(KeyCode::Esc).is_press(*key)");
  ("src/app/owned_transcript.rs", 1655, "Esc", "", "&& crate::key_hint::plain(KeyCode::Esc).is_press(*key)");
  ("src/app/owned_transcript.rs", 1679, "Esc", "", "&& key.code == KeyCode::Esc");
  ("src/app/owned_transcript.rs", 1711, "Enter", "", "code: KeyCode::Enter,");
  ("src/app/owned_transcript.rs", 1729, "PageUp", "", "&& matches!(key.code, KeyCode::PageUp | KeyCode::PageDown))");
  ("src/app/owned_transcript.rs", 1729, "PageDown", "", "&& matches!(key.code, KeyCode::PageUp | KeyCode::PageDown))");
  ("src/app/owned_transcript.rs", 1744, "PageUp", "", "&& matches!(k.code, KeyCode::PageUp | KeyCode::PageDown) && k.modifiers.is_empty());");
  ("src/app/owned_transcript.rs", 1744, "PageDown", "", "&& matches!(k.code, KeyCode::PageUp | KeyCode::PageDown) && k.modifiers.is_empty());");
  ("src/app/owned_transcript_browsing_tests.rs", 43, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 55, "Esc", "", "KeyCode::Esc,");
  ("src/app/owned_transcript_browsing_tests.rs", 63, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 116, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 127, "Left", "", "(KeyEvent::from(KeyCode::Left), false),");
  ("src/app/owned_transcript_browsing_tests.rs", 129, "Char", "'t'", "KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_browsing_tests.rs", 133, "Char", "'t'", "KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_browsing_tests.rs", 146, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 181, "Enter", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 192, "Char", "' '", "KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_browsing_tests.rs", 193, "Right", "", "KeyEvent::new(KeyCode::Right, KeyModifiers::SHIFT),");
  ("src/app/owned_transcript_browsing_tests.rs", 200, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 203, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 212, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 292, "Esc", "", "(KeyEvent::from(KeyCode::Esc), false, true),");
  ("src/app/owned_transcript_browsing_tests.rs", 294, "Char", "'t'", "KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_browsing_tests.rs", 298, "Esc", "", "(KeyEvent::from(KeyCode::Esc), true, false),");
  ("src/app/owned_transcript_browsing_tests.rs", 313, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 349, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_browsing_tests.rs", 350, "Char", "'t'", "KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_browsing_tests.rs", 354, "Left", "", "([KeyCode::Left.into(), KeyCode::F(6).into()], false),");
  ("src/app/owned_transcript_browsing_tests.rs", 354, "F", "6", "([KeyCode::Left.into(), KeyCode::F(6).into()], false),");
  ("src/app/owned_transcript_browsing_tests.rs", 355, "Enter", "", "([KeyCode::Enter.into(), KeyCode::F(6).into()], true),");
  ("src/app/owned_transcript_browsing_tests.rs", 355, "F", "6", "([KeyCode::Enter.into(), KeyCode::F(6).into()], true),");
  ("src/app/owned_transcript_browsing_tests.rs", 375, "Char", "code", "TuiEvent::Key(KeyEvent::new(KeyCode::Char(code), KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_browsing_tests.rs", 400, "Char", "'h'", "for code in [KeyCode::Char('h'), KeyCode::Right] {");
  ("src/app/owned_transcript_browsing_tests.rs", 400, "Right", "", "for code in [KeyCode::Char('h'), KeyCode::Right] {");
  ("src/app/owned_transcript_browsing_tests.rs", 414, "Up", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Up.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 420, "Char", "'x'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_browsing_tests.rs", 440, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 447, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 453, "Esc", "", "KeyCode::Esc,");
  ("src/app/owned_transcript_browsing_tests.rs", 460, "PageUp", "", "for key in [KeyCode::PageUp, KeyCode::F(8)] {");
  ("src/app/owned_transcript_browsing_tests.rs", 460, "F", "8", "for key in [KeyCode::PageUp, KeyCode::F(8)] {");
  ("src/app/owned_transcript_browsing_tests.rs", 464, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 479, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 482, "Esc", "", "(KeyCode::Esc, KeyEventKind::Repeat),");
  ("src/app/owned_transcript_browsing_tests.rs", 483, "Enter", "", "(KeyCode::Enter, KeyEventKind::Repeat),");
  ("src/app/owned_transcript_browsing_tests.rs", 484, "Enter", "", "(KeyCode::Enter, KeyEventKind::Release),");
  ("src/app/owned_transcript_browsing_tests.rs", 496, "Enter", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 504, "F", "8", "(\"f8\", vec![KeyCode::F(8)]),");
  ("src/app/owned_transcript_browsing_tests.rs", 505, "F", "8", "(\"f8 v\", vec![KeyCode::F(8), KeyCode::Char('v')]),");
  ("src/app/owned_transcript_browsing_tests.rs", 505, "Char", "'v'", "(\"f8 v\", vec![KeyCode::F(8), KeyCode::Char('v')]),");
  ("src/app/owned_transcript_browsing_tests.rs", 525, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 534, "F", "6", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::F(6).into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 538, "F", "7", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::F(7).into()))");
  ("src/app/owned_transcript_browsing_tests.rs", 576, "Up", "", "for code in [KeyCode::Up, KeyCode::Char('k')] {");
  ("src/app/owned_transcript_browsing_tests.rs", 576, "Char", "'k'", "for code in [KeyCode::Up, KeyCode::Char('k')] {");
  ("src/app/owned_transcript_browsing_tests.rs", 587, "Down", "", "(KeyCode::Down, 1),");
  ("src/app/owned_transcript_browsing_tests.rs", 588, "Char", "'j'", "(KeyCode::Char('j'), 1),");
  ("src/app/owned_transcript_browsing_tests.rs", 589, "Char", "'h'", "(KeyCode::Char('h'), 0),");
  ("src/app/owned_transcript_browsing_tests.rs", 590, "Char", "'l'", "(KeyCode::Char('l'), 1),");
  ("src/app/owned_transcript_browsing_tests.rs", 591, "Left", "", "(KeyCode::Left, 0),");
  ("src/app/owned_transcript_browsing_tests.rs", 592, "Right", "", "(KeyCode::Right, 1),");
  ("src/app/owned_transcript_follow_tests.rs", 204, "F", "4", "for key in [KeyCode::F(4), KeyCode::Enter] {");
  ("src/app/owned_transcript_follow_tests.rs", 204, "Enter", "", "for key in [KeyCode::F(4), KeyCode::Enter] {");
  ("src/app/owned_transcript_follow_tests.rs", 216, "Enter", "", ".handle_key(KeyCode::Enter.into(), &thread_view.transcript_cells);");
  ("src/app/owned_transcript_input_tests.rs", 43, "Char", "' '", "TuiEvent::Key(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_input_tests.rs", 58, "Right", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Right, KeyModifiers::SHIFT)),");
  ("src/app/owned_transcript_input_tests.rs", 111, "Char", "' '", "TuiEvent::Key(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_input_tests.rs", 149, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_input_tests.rs", 154, "F", "6", "KeyCode::F(6).into(),");
  ("src/app/owned_transcript_input_tests.rs", 171, "Char", "find", "TuiEvent::Key(KeyCode::Char(find).into()),");
  ("src/app/owned_transcript_input_tests.rs", 178, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/owned_transcript_input_tests.rs", 180, "Char", "'v'", "TuiEvent::Key(KeyCode::Char('v').into()),");
  ("src/app/owned_transcript_input_tests.rs", 188, "Char", "'v'", "TuiEvent::Key(KeyCode::Char('v').into()),");
  ("src/app/owned_transcript_input_tests.rs", 212, "PageUp", "", "TuiEvent::Key(KeyCode::PageUp.into()),");
  ("src/app/owned_transcript_input_tests.rs", 299, "Esc", "", "for close in [KeyCode::Esc, KeyCode::Enter] {");
  ("src/app/owned_transcript_input_tests.rs", 299, "Enter", "", "for close in [KeyCode::Esc, KeyCode::Enter] {");
  ("src/app/owned_transcript_input_tests.rs", 343, "Esc", "", "if close == KeyCode::Esc {");
  ("src/app/owned_transcript_input_tests.rs", 346, "PageDown", "", "for (key, selected) in [(KeyCode::PageDown, \"\226\128\186 3.\"), (KeyCode::PageUp, \"\226\128\186 1.\")] {");
  ("src/app/owned_transcript_input_tests.rs", 346, "PageUp", "", "for (key, selected) in [(KeyCode::PageDown, \"\226\128\186 3.\"), (KeyCode::PageUp, \"\226\128\186 1.\")] {");
  ("src/app/owned_transcript_input_tests.rs", 381, "Enter", "", "let expected = if close == KeyCode::Enter {");
  ("src/app/owned_transcript_input_tests.rs", 457, "Insert", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Insert, KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_input_tests.rs", 483, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_input_tests.rs", 539, "Enter", "", "KeyEvent::new_with_kind(KeyCode::Enter, KeyModifiers::NONE, KeyEventKind::Release),");
  ("src/app/owned_transcript_input_tests.rs", 540, "Enter", "", "KeyEvent::new_with_kind(KeyCode::Enter, KeyModifiers::NONE, KeyEventKind::Repeat),");
  ("src/app/owned_transcript_input_tests.rs", 541, "Enter", "", "KeyEvent::new(KeyCode::Enter, KeyModifiers::SHIFT),");
  ("src/app/owned_transcript_input_tests.rs", 563, "Enter", "", "TuiEvent::Key(KeyEvent::from(KeyCode::Enter)),");
  ("src/app/owned_transcript_input_tests.rs", 590, "Enter", "", "TuiEvent::Key(KeyEvent::from(KeyCode::Enter)),");
  ("src/app/owned_transcript_input_tests.rs", 604, "Enter", "", "&TuiEvent::Key(KeyEvent::from(KeyCode::Enter))");
  ("src/app/owned_transcript_input_tests.rs", 631, "Enter", "", "TuiEvent::Key(KeyEvent::from(KeyCode::Enter)),");
  ("src/app/owned_transcript_input_tests.rs", 666, "Enter", "", "let enter = TuiEvent::Key(KeyEvent::from(KeyCode::Enter));");
  ("src/app/owned_transcript_input_tests.rs", 674, "Esc", "", "&TuiEvent::Key(KeyEvent::from(KeyCode::Esc)),");
  ("src/app/owned_transcript_input_tests.rs", 681, "Char", "' '", "&TuiEvent::Key(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_input_tests.rs", 688, "Esc", "", "&TuiEvent::Key(KeyEvent::from(KeyCode::Esc)),");
  ("src/app/owned_transcript_input_tests.rs", 728, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_input_tests.rs", 767, "Esc", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE)),");
  ("src/app/owned_transcript_input_tests.rs", 785, "Char", "'i'", ".handle_key_event(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/app/owned_transcript_input_tests.rs", 786, "Esc", "", "let escape = KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE);");
  ("src/app/owned_transcript_input_tests.rs", 830, "Char", "'D'", "TuiEvent::Key(KeyCode::Char('D').into()),");
  ("src/app/owned_transcript_input_tests.rs", 850, "Enter", "", "'\\n' => KeyCode::Enter,");
  ("src/app/owned_transcript_input_tests.rs", 851, "Tab", "", "'\\t' => KeyCode::Tab,");
  ("src/app/owned_transcript_input_tests.rs", 852, "Char", "ch", "ch => KeyCode::Char(ch),");
  ("src/app/owned_transcript_input_tests.rs", 888, "Enter", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/owned_transcript_input_tests.rs", 917, "Char", "'t'", "TuiEvent::Key(KeyCode::Char('t').into()),");
  ("src/app/owned_transcript_input_tests.rs", 947, "Char", "'x'", "TuiEvent::Key(KeyCode::Char('x').into()),");
  ("src/app/owned_transcript_input_tests.rs", 981, "F", "3", "TuiEvent::Key(KeyCode::F(3).into()),");
  ("src/app/owned_transcript_input_tests.rs", 984, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/owned_transcript_input_tests.rs", 994, "Char", "'D'", "TuiEvent::Key(KeyCode::Char('D').into()),");
  ("src/app/owned_transcript_input_tests.rs", 1005, "Char", "ch", "TuiEvent::Key(KeyCode::Char(ch).into()),");
  ("src/app/owned_transcript_input_tests.rs", 1014, "Enter", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/owned_transcript_input_tests.rs", 1060, "Char", "'c'", "&TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL))");
  ("src/app/owned_transcript_input_tests.rs", 1065, "Left", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE)),");
  ("src/app/owned_transcript_input_tests.rs", 1096, "Left", "", "vec![KeyEvent::new(KeyCode::Left, KeyModifiers::CONTROL)],");
  ("src/app/owned_transcript_input_tests.rs", 1100, "Left", "", "vec![KeyEvent::new(KeyCode::Left, KeyModifiers::ALT)],");
  ("src/app/owned_transcript_input_tests.rs", 1105, "Left", "", "KeyEvent::new(KeyCode::Left, KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_input_tests.rs", 1106, "Right", "", "KeyEvent::new(KeyCode::Right, KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_input_tests.rs", 1112, "Left", "", "KeyEvent::new(KeyCode::Left, KeyModifiers::ALT),");
  ("src/app/owned_transcript_input_tests.rs", 1113, "Right", "", "KeyEvent::new(KeyCode::Right, KeyModifiers::ALT),");
  ("src/app/owned_transcript_input_tests.rs", 1119, "Left", "", "KeyCode::Left,");
  ("src/app/owned_transcript_input_tests.rs", 1126, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_input_tests.rs", 1127, "Char", "'h'", "KeyEvent::new(KeyCode::Char('h'), KeyModifiers::NONE),");
  ("src/app/owned_transcript_input_tests.rs", 1133, "Char", "'a'", "KeyEvent::new(KeyCode::Char('a'), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_input_tests.rs", 1134, "Char", "'f'", "KeyEvent::new(KeyCode::Char('f'), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_tests.rs", 206, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/owned_transcript_tests.rs", 432, "Char", "'?'", "app.chat_widget.handle_key_event(KeyCode::Char('?').into());");
  ("src/app/owned_transcript_tests.rs", 458, "Tab", "", "&TuiEvent::Key(KeyCode::Tab.into()),");
  ("src/app/owned_transcript_tests.rs", 475, "Char", "'?'", "app.chat_widget.handle_key_event(KeyCode::Char('?').into());");
  ("src/app/owned_transcript_tests.rs", 477, "Tab", "", "&TuiEvent::Key(KeyCode::Tab.into()),");
  ("src/app/owned_transcript_tests.rs", 502, "Enter", "", ".handle_key(KeyCode::Enter.into(), &thread_view.transcript_cells);");
  ("src/app/owned_transcript_tests.rs", 510, "Esc", "", ".handle_key(KeyCode::Esc.into(), &thread_view.transcript_cells);");
  ("src/app/owned_transcript_tests.rs", 555, "PageUp", "", "KeyEvent::new(KeyCode::PageUp, KeyModifiers::NONE),");
  ("src/app/owned_transcript_tests.rs", 631, "Left", "", "app.chat_widget.handle_key_event(KeyCode::Left.into());");
  ("src/app/owned_transcript_tests.rs", 826, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_tests.rs", 855, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_tests.rs", 886, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/owned_transcript_tests.rs", 898, "Char", "'t'", "&TuiEvent::Key(KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_tests.rs", 1032, "Esc", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 1061, "Esc", "", "for (code, selected) in [(KeyCode::Esc, 1), (KeyCode::Left, 0), (KeyCode::Right, 1)] {");
  ("src/app/owned_transcript_tests.rs", 1061, "Left", "", "for (code, selected) in [(KeyCode::Esc, 1), (KeyCode::Left, 0), (KeyCode::Right, 1)] {");
  ("src/app/owned_transcript_tests.rs", 1061, "Right", "", "for (code, selected) in [(KeyCode::Esc, 1), (KeyCode::Left, 0), (KeyCode::Right, 1)] {");
  ("src/app/owned_transcript_tests.rs", 1076, "Enter", "", "&TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE))");
  ("src/app/owned_transcript_tests.rs", 1117, "Char", "c", ".map(|c| TuiEvent::Key(KeyEvent::new(KeyCode::Char(c), KeyModifiers::NONE)))");
  ("src/app/owned_transcript_tests.rs", 1133, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/owned_transcript_tests.rs", 1146, "Left", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 1152, "Right", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 1170, "Enter", "", "&TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 1192, "F", "3", "TuiEvent::Key(KeyEvent::new(KeyCode::F(3), KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 1207, "Enter", "", "let accept = TuiEvent::Key(KeyCode::Enter.into());");
  ("src/app/owned_transcript_tests.rs", 1208, "Esc", "", "let escape = TuiEvent::Key(KeyCode::Esc.into());");
  ("src/app/owned_transcript_tests.rs", 1224, "Enter", "", "..KeyCode::Enter.into()");
  ("src/app/owned_transcript_tests.rs", 1243, "Enter", "", "let key = KeyEvent::new(KeyCode::Enter, modifiers);");
  ("src/app/owned_transcript_tests.rs", 1254, "Char", "' '", "KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_tests.rs", 1255, "Right", "", "KeyEvent::new(KeyCode::Right, KeyModifiers::NONE),");
  ("src/app/owned_transcript_tests.rs", 1263, "Insert", "", "let copy_key = KeyEvent::new(KeyCode::Insert, KeyModifiers::CONTROL);");
  ("src/app/owned_transcript_tests.rs", 1294, "Char", "'v'", "KeyCode::Char('v').into(),");
  ("src/app/owned_transcript_tests.rs", 1297, "Enter", "", "KeyCode::Enter.into(),");
  ("src/app/owned_transcript_tests.rs", 1305, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_tests.rs", 1306, "Char", "'['", "KeyCode::Char('[').into(),");
  ("src/app/owned_transcript_tests.rs", 1316, "Char", "'v'", "TuiEvent::Key(KeyCode::Char('v').into()),");
  ("src/app/owned_transcript_tests.rs", 1325, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/owned_transcript_tests.rs", 1342, "Enter", "", "KeyCode::Enter,");
  ("src/app/owned_transcript_tests.rs", 1378, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_tests.rs", 1379, "Char", "'['", "KeyCode::Char('[').into(),");
  ("src/app/owned_transcript_tests.rs", 1387, "F", "4", "TuiEvent::Key(KeyCode::F(4).into()),");
  ("src/app/owned_transcript_tests.rs", 1398, "F", "3", "TuiEvent::Key(KeyCode::F(3).into()),");
  ("src/app/owned_transcript_tests.rs", 1406, "Esc", "", "for key in [KeyCode::Esc, KeyCode::Char('q')] {");
  ("src/app/owned_transcript_tests.rs", 1406, "Char", "'q'", "for key in [KeyCode::Esc, KeyCode::Char('q')] {");
  ("src/app/owned_transcript_tests.rs", 1442, "Up", "", "TuiEvent::Key(KeyCode::Up.into()),");
  ("src/app/owned_transcript_tests.rs", 1444, "Up", "", "KeyCode::Up,");
  ("src/app/owned_transcript_tests.rs", 1459, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/owned_transcript_tests.rs", 1461, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/owned_transcript_tests.rs", 1462, "PageUp", "", "TuiEvent::Key(KeyCode::PageUp.into()),");
  ("src/app/owned_transcript_tests.rs", 1471, "Home", "", "for (start, restore) in [(KeyCode::Home, KeyCode::End), (KeyCode::Esc, KeyCode::Esc)] {");
  ("src/app/owned_transcript_tests.rs", 1471, "End", "", "for (start, restore) in [(KeyCode::Home, KeyCode::End), (KeyCode::Esc, KeyCode::Esc)] {");
  ("src/app/owned_transcript_tests.rs", 1471, "Esc", "", "for (start, restore) in [(KeyCode::Home, KeyCode::End), (KeyCode::Esc, KeyCode::Esc)] {");
  ("src/app/owned_transcript_tests.rs", 1471, "Esc", "", "for (start, restore) in [(KeyCode::Home, KeyCode::End), (KeyCode::Esc, KeyCode::Esc)] {");
  ("src/app/owned_transcript_tests.rs", 1473, "End", "", "TuiEvent::Key(KeyCode::End.into()),");
  ("src/app/owned_transcript_tests.rs", 1478, "Up", "", "TuiEvent::Key(KeyCode::Up.into()),");
  ("src/app/owned_transcript_tests.rs", 1488, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/owned_transcript_tests.rs", 1489, "End", "", "TuiEvent::Key(KeyCode::End.into()),");
  ("src/app/owned_transcript_tests.rs", 1490, "Char", "'/'", "TuiEvent::Key(KeyCode::Char('/').into()),");
  ("src/app/owned_transcript_tests.rs", 1492, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/owned_transcript_tests.rs", 1493, "Up", "", "TuiEvent::Key(KeyCode::Up.into()),");
  ("src/app/owned_transcript_tests.rs", 1519, "Up", "", "TuiEvent::Key(KeyCode::Up.into()),");
  ("src/app/owned_transcript_tests.rs", 1520, "Up", "", "TuiEvent::Key(KeyCode::Up.into()),");
  ("src/app/owned_transcript_tests.rs", 1521, "Down", "", "TuiEvent::Key(KeyCode::Down.into()),");
  ("src/app/owned_transcript_tests.rs", 1535, "Up", "", "for event in [TuiEvent::Key(KeyCode::Up.into()), TuiEvent::Draw] {");
  ("src/app/owned_transcript_tests.rs", 1552, "Char", "'/'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('/'), KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 1555, "Char", "'p'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_tests.rs", 1570, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/owned_transcript_tests.rs", 1610, "Esc", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 1616, "Esc", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 1645, "F", "4", "TuiEvent::Key(KeyEvent::new(KeyCode::F(4), KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 1647, "Char", "' '", "TuiEvent::Key(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_tests.rs", 1648, "Right", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 1651, "Char", "'g'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('g'), KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_tests.rs", 1652, "Char", "'x'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 1654, "Char", "'x'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_tests.rs", 1655, "Char", "'h'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 1656, "Char", "'f'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('f'), KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_tests.rs", 1657, "Delete", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Delete, KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 1715, "Char", "'c'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_tests.rs", 1756, "Char", "'c'", "let close = TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/app/owned_transcript_tests.rs", 1771, "Char", "'t'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_tests.rs", 1775, "Char", "'c'", "let quit = TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/app/owned_transcript_tests.rs", 1799, "Esc", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 1806, "Char", "'j'", "KeyEvent::new(KeyCode::Char('j'), KeyModifiers::NONE),");
  ("src/app/owned_transcript_tests.rs", 1807, "Char", "'h'", "KeyEvent::new(KeyCode::Char('h'), KeyModifiers::NONE),");
  ("src/app/owned_transcript_tests.rs", 1808, "Char", "'t'", "KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_tests.rs", 1823, "Enter", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE))");
  ("src/app/owned_transcript_tests.rs", 1842, "F", "3", "TuiEvent::Key(KeyEvent::new(KeyCode::F(3), KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 1851, "Esc", "", "(KeyCode::Esc, true, \"offline draft\"),");
  ("src/app/owned_transcript_tests.rs", 1854, "Backspace", "", "KeyCode::Backspace");
  ("src/app/owned_transcript_tests.rs", 1856, "Esc", "", "KeyCode::Esc");
  ("src/app/owned_transcript_tests.rs", 1900, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/owned_transcript_tests.rs", 1901, "Char", "'/'", "let slash = KeyEvent::new(KeyCode::Char('/'), KeyModifiers::NONE);");
  ("src/app/owned_transcript_tests.rs", 1908, "Char", "'m'", "for key in [slash, KeyCode::Char('m').into()] {");
  ("src/app/owned_transcript_tests.rs", 1919, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/owned_transcript_tests.rs", 1977, "Down", "", ".handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/app/owned_transcript_tests.rs", 1981, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/owned_transcript_tests.rs", 2014, "Esc", "", "for code in [KeyCode::Esc, KeyCode::Esc] {");
  ("src/app/owned_transcript_tests.rs", 2014, "Esc", "", "for code in [KeyCode::Esc, KeyCode::Esc] {");
  ("src/app/owned_transcript_tests.rs", 2021, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_tests.rs", 2022, "Char", "'h'", "KeyCode::Char('h').into(),");
  ("src/app/owned_transcript_tests.rs", 2030, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_tests.rs", 2031, "Char", "'h'", "KeyCode::Char('h').into(),");
  ("src/app/owned_transcript_tests.rs", 2038, "Left", "", "for (code, index) in [(KeyCode::Left, 1), (KeyCode::Left, 0), (KeyCode::Right, 1)] {");
  ("src/app/owned_transcript_tests.rs", 2038, "Left", "", "for (code, index) in [(KeyCode::Left, 1), (KeyCode::Left, 0), (KeyCode::Right, 1)] {");
  ("src/app/owned_transcript_tests.rs", 2038, "Right", "", "for (code, index) in [(KeyCode::Left, 1), (KeyCode::Left, 0), (KeyCode::Right, 1)] {");
  ("src/app/owned_transcript_tests.rs", 2107, "F", "4", "TuiEvent::Key(KeyCode::F(4).into()),");
  ("src/app/owned_transcript_tests.rs", 2112, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/app/owned_transcript_tests.rs", 2113, "Char", "'c'", "KeyCode::Char('c').into(),");
  ("src/app/owned_transcript_tests.rs", 2120, "F", "3", "TuiEvent::Key(KeyEvent::new(KeyCode::F(3), KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 2138, "F", "3", "TuiEvent::Key(KeyEvent::new(KeyCode::F(3), KeyModifiers::NONE)),");
  ("src/app/owned_transcript_tests.rs", 2203, "Left", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Left.into()))");
  ("src/app/owned_transcript_tests.rs", 2216, "Char", "key", "let event = KeyEvent::new_with_kind(KeyCode::Char(key), KeyModifiers::CONTROL, kind);");
  ("src/app/owned_transcript_tests.rs", 2278, "Char", "'c'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::SUPER)),");
  ("src/app/owned_transcript_tests.rs", 2279, "Char", "'c'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_tests.rs", 2280, "Insert", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Insert, KeyModifiers::CONTROL)),");
  ("src/app/owned_transcript_tests.rs", 2340, "Insert", "", "TuiEvent::Key(key) if key.code == KeyCode::Insert => \"ctrl-insert\",");
  ("src/app/owned_transcript_tests.rs", 2363, "Char", "'x'", "app.chat_widget.handle_key_event(KeyCode::Char('x').into());");
  ("src/app/owned_transcript_tests.rs", 2404, "Char", "'o'", "let only = KeyEvent::from(KeyCode::Char('o'));");
  ("src/app/owned_transcript_tests.rs", 2405, "Char", "'x'", "let leader = KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL);");
  ("src/app/owned_transcript_tests.rs", 2447, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/owned_transcript_tests.rs", 2481, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/owned_transcript_tests.rs", 2530, "Left", "", "app.chat_widget.handle_key_event(KeyCode::Left.into());");
  ("src/app/owned_transcript_tests.rs", 2536, "Right", "", "app.chat_widget.handle_key_event(KeyCode::Right.into());");
  ("src/app/owned_transcript_tests.rs", 2613, "Home", "", "app.chat_widget.handle_key_event(KeyCode::Home.into());");
  ("src/app/owned_transcript_tests.rs", 2616, "End", "", "app.chat_widget.handle_key_event(KeyCode::End.into());");
  ("src/app/owned_transcript_tests.rs", 2669, "Home", "", "app.chat_widget.handle_key_event(KeyCode::Home.into());");
  ("src/app/owned_transcript_tests.rs", 2670, "Delete", "", "app.chat_widget.handle_key_event(KeyCode::Delete.into());");
  ("src/app/owned_transcript_tests.rs", 2738, "Home", "", "app.chat_widget.handle_key_event(KeyCode::Home.into());");
  ("src/app/owned_transcript_tests.rs", 2740, "Up", "", "(KeyCode::Up, \"[Image #12]\"),");
  ("src/app/owned_transcript_tests.rs", 2741, "Up", "", "(KeyCode::Up, \"[Image #11]\"),");
  ("src/app/owned_transcript_tests.rs", 2742, "Delete", "", "(KeyCode::Delete, \"[Image #11]\"),");
  ("src/app/owned_transcript_tests.rs", 2743, "Down", "", "(KeyCode::Down, \"Edit this prompt\"),");
  ("src/app/owned_transcript_tests.rs", 3010, "Esc", "", "&TuiEvent::Key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE))");
  ("src/app/owned_transcript_tests.rs", 3037, "PageDown", "", "let page = KeyCode::PageDown.into();");
  ("src/app/platform_actions.rs", 265, "Char", "c", "code: KeyCode::Char(c),");
  ("src/app/platform_actions.rs", 281, "Char", "'c'", "KeyCode::Char('c'),");
  ("src/app/platform_actions.rs", 285, "Char", "'C'", "KeyCode::Char('C'),");
  ("src/app/platform_actions.rs", 289, "Char", "'d'", "KeyCode::Char('d'),");
  ("src/app/platform_actions.rs", 293, "Char", "'D'", "KeyCode::Char('D'),");
  ("src/app/platform_actions.rs", 297, "Esc", "", "KeyCode::Esc,");
  ("src/app/platform_actions.rs", 302, "Esc", "", "KeyCode::Esc,");
  ("src/app/provider/editor.rs", 119, "Enter", "", "if key.kind == KeyEventKind::Press && key_hint::plain(KeyCode::Enter).is_press(key) {");
  ("src/app/provider/editor.rs", 131, "Char", "' '", "if key_hint::ctrl(KeyCode::Char(' ')).is_press(key)");
  ("src/app/provider/editor.rs", 149, "Esc", "", ".should_handle_vim_insert_escape(KeyCode::Esc.into())");
  ("src/app/provider/editor.rs", 244, "Char", "' '", "key_hint::ctrl(KeyCode::Char(' ')).into(),");
  ("src/app/provider/editor.rs", 249, "Tab", "", "key_hint::plain(KeyCode::Tab).into(),");
  ("src/app/provider/editor.rs", 251, "Enter", "", "key_hint::plain(KeyCode::Enter).into(),");
  ("src/app/provider/editor.rs", 253, "Esc", "", "key_hint::plain(KeyCode::Esc).into(),");
  ("src/app/provider/editor_tests.rs", 46, "Esc", "", "form.handle_key_event(KeyCode::Esc.into());");
  ("src/app/provider/editor_tests.rs", 48, "Char", "'i'", "form.handle_key_event(KeyCode::Char('i').into());");
  ("src/app/provider/editor_tests.rs", 50, "Tab", "", "form.handle_key_event(KeyCode::Tab.into());");
  ("src/app/provider/editor_tests.rs", 52, "Backspace", "", "form.handle_key_event(KeyCode::Backspace.into());");
  ("src/app/provider/editor_tests.rs", 60, "Tab", "", "for key in [KeyCode::Tab, KeyCode::Tab, KeyCode::Enter] {");
  ("src/app/provider/editor_tests.rs", 60, "Tab", "", "for key in [KeyCode::Tab, KeyCode::Tab, KeyCode::Enter] {");
  ("src/app/provider/editor_tests.rs", 60, "Enter", "", "for key in [KeyCode::Tab, KeyCode::Tab, KeyCode::Enter] {");
  ("src/app/provider/editor_tests.rs", 66, "Tab", "", "let back = KeyEvent::new(KeyCode::Tab, KeyModifiers::SHIFT);");
  ("src/app/provider/editor_tests.rs", 74, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/app/provider/editor_tests.rs", 75, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/app/provider/editor_tests.rs", 78, "Enter", "", "..KeyCode::Enter.into()");
  ("src/app/provider/editor_tests.rs", 81, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/app/provider/editor_tests.rs", 126, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/app/provider/editor_tests.rs", 127, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/app/provider/editor_tests.rs", 129, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/app/provider/editor_tests.rs", 130, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/app/provider.rs", 189, "Enter", "", "key: key_hint::plain(KeyCode::Enter),");
  ("src/app/provider.rs", 295, "Char", "' '", "key: key_hint::plain(KeyCode::Char(' ')),");
  ("src/app/provider.rs", 379, "Char", "' '", "select.then(|| key_hint::plain(KeyCode::Char(' ')).into()),");
  ("src/app/provider_tests.rs", 46, "Enter", "", "crate::key_hint::plain(KeyCode::Enter),");
  ("src/app/provider_tests.rs", 68, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/provider_tests.rs", 70, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/provider_tests.rs", 81, "Char", "'q'", "TuiEvent::Key(KeyCode::Char('q').into()),");
  ("src/app/provider_tests.rs", 87, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/provider_tests.rs", 92, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/provider_tests.rs", 138, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/provider_tests.rs", 151, "PageDown", "", "pager.handle_event(&mut tui, TuiEvent::Key(KeyCode::PageDown.into()))?;");
  ("src/app/provider_tests.rs", 185, "Home", "", "app.chat_widget.handle_key_event(KeyCode::Home.into());");
  ("src/app/provider_tests.rs", 187, "Char", "' '", "app.chat_widget.handle_key_event(KeyCode::Char(' ').into());");
  ("src/app/provider_tests.rs", 207, "Home", "", "app.chat_widget.handle_key_event(KeyCode::Home.into());");
  ("src/app/provider_tests.rs", 208, "Char", "' '", "app.chat_widget.handle_key_event(KeyCode::Char(' ').into());");
  ("src/app/provider_tests.rs", 263, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/provider_tests.rs", 264, "Home", "", "app.chat_widget.handle_key_event(KeyCode::Home.into());");
  ("src/app/provider_tests.rs", 272, "End", "", "app.chat_widget.handle_key_event(KeyCode::End.into());");
  ("src/app/provider_tests.rs", 273, "Up", "", "app.chat_widget.handle_key_event(KeyCode::Up.into());");
  ("src/app/provider_tests.rs", 274, "Char", "' '", "app.chat_widget.handle_key_event(KeyCode::Char(' ').into());");
  ("src/app/provider_tests.rs", 281, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/provider_tests.rs", 1083, "End", "", "app.chat_widget.handle_key_event(KeyCode::End.into());");
  ("src/app/provider_tests.rs", 1084, "Up", "", "app.chat_widget.handle_key_event(KeyCode::Up.into());");
  ("src/app/provider_tests.rs", 1085, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/provider_tests.rs", 1101, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/provider_tests.rs", 1111, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/provider_tests.rs", 1113, "End", "", "app.chat_widget.handle_key_event(KeyCode::End.into());");
  ("src/app/provider_tests.rs", 1114, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/provider_tests.rs", 1136, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/app/provider_tests.rs", 1139, "Char", "' '", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL));");
  ("src/app/provider_tests.rs", 1141, "Tab", "", "chat.handle_key_event(KeyCode::Tab.into());");
  ("src/app/provider_tests.rs", 1142, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/app/reconnect.rs", 448, "Null", "", "KeyEvent::new(KeyCode::Null, KeyModifiers::NONE),");
  ("src/app/right_click_paste.rs", 224, "Insert", "", "KeyCode::Insert => key.modifiers == KeyModifiers::SHIFT,");
  ("src/app/right_click_paste.rs", 225, "Char", "c", "KeyCode::Char(c) if c.eq_ignore_ascii_case(&'v') => {");
  ("src/app/right_click_paste_tests.rs", 120, "Char", "'?'", "for key in [KeyCode::Char('?'), KeyCode::Tab] {");
  ("src/app/right_click_paste_tests.rs", 120, "Tab", "", "for key in [KeyCode::Char('?'), KeyCode::Tab] {");
  ("src/app/right_click_paste_tests.rs", 146, "Modifier", "ModifierKeyCode::LeftShift", "KeyCode::Modifier(ModifierKeyCode::LeftShift),");
  ("src/app/side.rs", 325, "Char", "'c'", "let close = crate::key_hint::ctrl(KeyCode::Char('c')).display_label();");
  ("src/app/side.rs", 500, "Char", "c", "if matches!(key.code, KeyCode::Char(c) if c.eq_ignore_ascii_case(&'c'))");
  ("src/app/side_focus.rs", 305, "Backspace", "", "} else if crate::key_hint::plain(KeyCode::Backspace).is_press(key)");
  ("src/app/side_focus.rs", 317, "Esc", "", "&& (crate::key_hint::plain(KeyCode::Esc).is_press(key)");
  ("src/app/side_focus.rs", 338, "Left", "", "|| (document_shortcut && crate::key_hint::plain(KeyCode::Left).is_press(key))");
  ("src/app/side_focus.rs", 343, "Right", "", "|| (document_shortcut && crate::key_hint::plain(KeyCode::Right).is_press(key))");
  ("src/app/side_focus.rs", 359, "Char", "'c'", "&& crate::key_hint::ctrl(KeyCode::Char('c')).is_press(key));");
  ("src/app/side_focus.rs", 588, "Char", "'!' | '/'", "KeyCode::Char('!' | '/') => start != 0,");
  ("src/app/side_focus.rs", 589, "Char", "'@' | '$'", "KeyCode::Char('@' | '$') => {");
  ("src/app/side_focus.rs", 594, "Char", "'+'", "KeyCode::Char('+') => {");
  ("src/app/side_pane.rs", 293, "Left", "", "(KeyCode::Left | KeyCode::Char('h'), KeyModifiers::NONE) => 1,");
  ("src/app/side_pane.rs", 293, "Char", "'h'", "(KeyCode::Left | KeyCode::Char('h'), KeyModifiers::NONE) => 1,");
  ("src/app/side_pane.rs", 294, "Right", "", "(KeyCode::Right | KeyCode::Char('l'), KeyModifiers::NONE) => -1,");
  ("src/app/side_pane.rs", 294, "Char", "'l'", "(KeyCode::Right | KeyCode::Char('l'), KeyModifiers::NONE) => -1,");
  ("src/app/side_pane.rs", 295, "Left", "", "(KeyCode::Left, KeyModifiers::SHIFT) => 10,");
  ("src/app/side_pane.rs", 296, "Right", "", "(KeyCode::Right, KeyModifiers::SHIFT) => -10,");
  ("src/app/side_pane.rs", 297, "Enter", "", "(KeyCode::Enter | KeyCode::Esc, KeyModifiers::NONE)");
  ("src/app/side_pane.rs", 297, "Esc", "", "(KeyCode::Enter | KeyCode::Esc, KeyModifiers::NONE)");
  ("src/app/sidebar_agent_status_tests.rs", 341, "F", "6", "app.keymap.app.focus_sidebar_tabs = vec![crate::key_hint::plain(KeyCode::F(6))];");
  ("src/app/sidebar_agent_status_tests.rs", 345, "F", "6", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::F(6).into())))");
  ("src/app/sidebar_agent_status_tests.rs", 614, "Down", "", "for key in [KeyCode::Down, KeyCode::End, KeyCode::PageDown] {");
  ("src/app/sidebar_agent_status_tests.rs", 614, "End", "", "for key in [KeyCode::Down, KeyCode::End, KeyCode::PageDown] {");
  ("src/app/sidebar_agent_status_tests.rs", 614, "PageDown", "", "for key in [KeyCode::Down, KeyCode::End, KeyCode::PageDown] {");
  ("src/app/sidebar_agent_status_tests.rs", 752, "F", "10", "let prefix = KeyCode::F(10).into();");
  ("src/app/sidebar_agent_status_tests.rs", 754, "Up", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Up.into())))");
  ("src/app/sidebar_agent_status_tests.rs", 757, "F", "11", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::F(11).into())))");
  ("src/app/sidebar_agent_status_tests.rs", 762, "F", "6", "app.keymap.pager.jump_top = vec![crate::key_hint::plain(KeyCode::F(6))];");
  ("src/app/sidebar_agent_status_tests.rs", 763, "F", "6", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::F(6).into())))");
  ("src/app/sidebar_agent_status_tests.rs", 766, "End", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::End.into())))");
  ("src/app/sidebar_agent_status_tests.rs", 783, "Enter", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Enter.into())))");
  ("src/app/sidebar_agent_status_tests.rs", 786, "F", "3", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::F(3).into())))");
  ("src/app/sidebar_agent_status_tests.rs", 790, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/sidebar_agent_status_tests.rs", 794, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/sidebar_agent_status_tests.rs", 834, "Down", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Down.into())))");
  ("src/app/sidebar_agent_status_tests.rs", 842, "Enter", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Enter.into())))");
  ("src/app/sidebar_agent_status_tests.rs", 947, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/sidebar_agent_status_tests.rs", 1015, "F", "8", "app.keymap.app.close_sidebar_tab = vec![crate::key_hint::plain(KeyCode::F(8))];");
  ("src/app/sidebar_agent_status_tests.rs", 1016, "F", "8", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::F(8).into())))");
  ("src/app/sidebar_agent_status_tests.rs", 1022, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/sidebar_close.rs", 195, "Tab", "", "KeyCode::Tab | KeyCode::Left | KeyCode::Right => {");
  ("src/app/sidebar_close.rs", 195, "Left", "", "KeyCode::Tab | KeyCode::Left | KeyCode::Right => {");
  ("src/app/sidebar_close.rs", 195, "Right", "", "KeyCode::Tab | KeyCode::Left | KeyCode::Right => {");
  ("src/app/sidebar_close.rs", 200, "Esc", "", "KeyCode::Esc => false,");
  ("src/app/sidebar_close.rs", 201, "Enter", "", "KeyCode::Enter if buttons[1].is_empty() => return true,");
  ("src/app/sidebar_close.rs", 202, "Enter", "", "KeyCode::Enter => confirmation.confirm,");
  ("src/app/sidebar_document/diff_tests.rs", 121, "Char", "'q'", "TuiEvent::Key(KeyCode::Char('q').into())");
  ("src/app/sidebar_document/diff_tests.rs", 182, "End", "", "TuiEvent::Key(KeyCode::End.into())");
  ("src/app/sidebar_document/path_actions.rs", 47, "Char", "'c'", "if plain(KeyCode::Char('c')).is_press(key) {");
  ("src/app/sidebar_document/path_actions.rs", 49, "Char", "'p'", "} else if plain(KeyCode::Char('p')).is_press(key) {");
  ("src/app/sidebar_document/path_actions.rs", 81, "Char", "'o' | 'f'", "!matches!(code, KeyCode::Char('o' | 'f'))");
  ("src/app/sidebar_document/path_actions.rs", 207, "Char", "ch", "(plain(KeyCode::Char(ch)).is_press(key) && available(keymap)(key.code))");
  ("src/app/sidebar_document/path_actions.rs", 306, "Char", "ch", "available(KeyCode::Char(ch)).then(|| ch.to_string()),");
  ("src/app/sidebar_document/path_actions.rs", 320, "Char", "*ch", ".filter(|(ch, _, _)| available(KeyCode::Char(*ch)))");
  ("src/app/sidebar_document/path_actions.rs", 323, "Esc", "", "format!(\"p/{}\", plain(KeyCode::Esc).display_label())");
  ("src/app/sidebar_document/path_actions_tests.rs", 165, "Char", "ch", "let key = |ch| KeyEvent::from(KeyCode::Char(ch));");
  ("src/app/sidebar_document/path_actions_tests.rs", 173, "Char", "'o'", "keys.pager.find = vec![plain(KeyCode::Char('o'))];");
  ("src/app/sidebar_document.rs", 318, "Backspace", "", "keymap.list.action_for(KeyCode::Backspace.into()).is_none()");
  ("src/app/sidebar_document.rs", 320, "Backspace", "", "footer::key_available(keymap)(KeyCode::Backspace)");
  ("src/app/sidebar_document.rs", 347, "Esc", "", "if self.path_actions.desktop.is_pending() && key.code == KeyCode::Esc {");
  ("src/app/sidebar_document.rs", 351, "Esc", "", "&& (key.code == KeyCode::Esc || keymap.list.cancel.is_pressed(key))");
  ("src/app/sidebar_document.rs", 358, "Esc", "", "&& (key.code != KeyCode::Esc || (self.link.is_none() && target.is_none()))");
  ("src/app/sidebar_document.rs", 399, "Enter", "", "self.link.is_none() && !self.owns_interaction_key(KeyCode::Enter.into())");
  ("src/app/sidebar_document.rs", 653, "Esc", "", "crate::key_hint::plain(KeyCode::Esc).display_label(),");
  ("src/app/sidebar_document.rs", 781, "Esc", "", "let esc = crate::key_hint::plain(KeyCode::Esc).display_label();");
  ("src/app/sidebar_document.rs", 785, "Enter", "", "if self.link.is_some() && available(KeyCode::Enter) {");
  ("src/app/sidebar_document.rs", 788, "Tab", "", "let link = (view.document_links && available(KeyCode::Tab))");
  ("src/app/sidebar_document.rs", 1338, "Esc", "", "let escape = crate::key_hint::plain(KeyCode::Esc).is_press(*key);");
  ("src/app/sidebar_document.rs", 1341, "Enter", "", "&& (escape || key.code == KeyCode::Enter)");
  ("src/app/sidebar_document.rs", 1364, "Enter", "", "if crate::key_hint::plain(KeyCode::Enter).is_press(*key)");
  ("src/app/sidebar_document.rs", 1425, "Tab", "", "&& let (code @ (KeyCode::Tab | KeyCode::BackTab), KeyModifiers::NONE) =");
  ("src/app/sidebar_document.rs", 1425, "BackTab", "", "&& let (code @ (KeyCode::Tab | KeyCode::BackTab), KeyModifiers::NONE) =");
  ("src/app/sidebar_document.rs", 1428, "Tab", "", "let forward = code == KeyCode::Tab;");
  ("src/app/sidebar_document.rs", 1431, "Enter", "", "} else if crate::key_hint::plain(KeyCode::Enter).is_press(*key)");
  ("src/app/sidebar_document_tests.rs", 67, "Char", "'x'", "let leader = KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL);");
  ("src/app/sidebar_document_tests.rs", 68, "Char", "'o'", "for key in [leader, KeyCode::Char('o').into()] {");
  ("src/app/sidebar_document_tests.rs", 119, "Char", "'w'", "for key in [leader, KeyCode::Char('w').into()] {");
  ("src/app/sidebar_document_tests.rs", 262, "Char", "'p'", "TuiEvent::Key(KeyCode::Char('p').into()),");
  ("src/app/sidebar_document_tests.rs", 280, "Char", "'x'", "let prefix = KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL);");
  ("src/app/sidebar_document_tests.rs", 283, "Char", "'j'", ".route_key_chord_event(&mut tui, KeyCode::Char('j').into())");
  ("src/app/sidebar_document_tests.rs", 286, "Char", "'q'", "for key in [prefix, KeyCode::Char('q').into()] {");
  ("src/app/sidebar_document_tests.rs", 355, "Char", "'p'", "vec![crate::key_hint::plain(KeyCode::Char('p'))],");
  ("src/app/sidebar_document_tests.rs", 363, "Tab", "", "KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE),");
  ("src/app/sidebar_document_tests.rs", 364, "Home", "", "KeyEvent::new(KeyCode::Home, KeyModifiers::CONTROL),");
  ("src/app/sidebar_document_tests.rs", 369, "Tab", "", "assert_eq!(scrolled.contains(\"Tab link\"), key.code != KeyCode::Tab);");
  ("src/app/sidebar_document_tests.rs", 372, "Home", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Home.into())))");
  ("src/app/sidebar_document_tests.rs", 377, "Down", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Down.into())))");
  ("src/app/sidebar_document_tests.rs", 383, "Home", "", "KeyEvent::new(KeyCode::Home, KeyModifiers::CONTROL),");
  ("src/app/sidebar_document_tests.rs", 384, "End", "", "KeyEvent::new(KeyCode::End, KeyModifiers::CONTROL),");
  ("src/app/sidebar_document_tests.rs", 392, "F", "3", "KeyCode::F(3),");
  ("src/app/sidebar_document_tests.rs", 393, "Char", "'e'", "KeyCode::Char('e'),");
  ("src/app/sidebar_document_tests.rs", 394, "Char", "'g'", "KeyCode::Char('g'),");
  ("src/app/sidebar_document_tests.rs", 395, "Char", "'g'", "KeyCode::Char('g'),");
  ("src/app/sidebar_document_tests.rs", 415, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/sidebar_document_tests.rs", 417, "F", "8", "let select = crossterm::event::KeyEvent::new(KeyCode::F(8), KeyModifiers::NONE);");
  ("src/app/sidebar_document_tests.rs", 426, "Char", "'v'", "for key in [KeyCode::Char('v'), KeyCode::Right] {");
  ("src/app/sidebar_document_tests.rs", 426, "Right", "", "for key in [KeyCode::Char('v'), KeyCode::Right] {");
  ("src/app/sidebar_document_tests.rs", 436, "Char", "'c'", "let copy = crossterm::event::KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL);");
  ("src/app/sidebar_document_tests.rs", 487, "Char", "'q'", "TuiEvent::Key(KeyCode::Char('q').into()),");
  ("src/app/sidebar_document_tests.rs", 493, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/app/sidebar_document_tests.rs", 494, "End", "", "KeyCode::End.into(),");
  ("src/app/sidebar_document_tests.rs", 502, "Tab", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Tab.into())))");
  ("src/app/sidebar_document_tests.rs", 515, "Esc", "", "for key in [KeyCode::Esc, KeyCode::Tab] {");
  ("src/app/sidebar_document_tests.rs", 515, "Tab", "", "for key in [KeyCode::Esc, KeyCode::Tab] {");
  ("src/app/sidebar_document_tests.rs", 520, "Home", "", "for key in [KeyCode::Home, KeyCode::Enter] {");
  ("src/app/sidebar_document_tests.rs", 520, "Enter", "", "for key in [KeyCode::Home, KeyCode::Enter] {");
  ("src/app/sidebar_document_tests.rs", 535, "Tab", "", "&TuiEvent::Key(KeyCode::Tab.into())");
  ("src/app/sidebar_document_tests.rs", 539, "Enter", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Enter.into())))");
  ("src/app/sidebar_document_tests.rs", 595, "Enter", "", "let enter = KeyCode::Enter.into();");
  ("src/app/sidebar_document_tests.rs", 646, "Backspace", "", "let back = KeyCode::Backspace.into();");
  ("src/app/sidebar_document_tests.rs", 665, "Esc", "", "for key in [back, KeyCode::Esc.into(), prefix, KeyCode::Char('q').into()] {");
  ("src/app/sidebar_document_tests.rs", 665, "Char", "'q'", "for key in [back, KeyCode::Esc.into(), prefix, KeyCode::Char('q').into()] {");
  ("src/app/sidebar_document_tests.rs", 671, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/sidebar_document_tests.rs", 676, "Esc", "", "KeyCode::Esc,");
  ("src/app/sidebar_document_tests.rs", 686, "Esc", "", "KeyCode::Esc,");
  ("src/app/sidebar_document_tests.rs", 708, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/sidebar_document_tests.rs", 714, "Esc", "", "KeyCode::Esc,");
  ("src/app/sidebar_document_tests.rs", 812, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/sidebar_document_tests.rs", 821, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/sidebar_document_tests.rs", 877, "Char", "ch", ".desktop_key(KeyCode::Char(ch).into(), &app.keymap)");
  ("src/app/sidebar_document_tests.rs", 1160, "Char", "'x'", "let leader = KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL);");
  ("src/app/sidebar_document_tests.rs", 1161, "Char", "'s'", "let toggle = KeyEvent::from(KeyCode::Char('s'));");
  ("src/app/sidebar_document_tests.rs", 1195, "Char", "ch", ".desktop_key(KeyCode::Char(ch).into(), &app.keymap)");
  ("src/app/sidebar_input_chooser.rs", 121, "Char", "'p'", "&& *key == KeyEvent::new(KeyCode::Char('p'), KeyModifiers::NONE)");
  ("src/app/sidebar_loading.rs", 155, "Esc", "", "let esc = crate::key_hint::plain(KeyCode::Esc).display_label();");
  ("src/app/sidebar_open_in_codex_tests.rs", 323, "Enter", "", "crossterm::event::KeyCode::Enter,");
  ("src/app/statusline_picker_tests.rs", 46, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/statusline_picker_tests.rs", 47, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/statusline_picker_tests.rs", 55, "Enter", "", "let repeat = KeyEvent::new_with_kind(KeyCode::Enter, KeyModifiers::NONE, KeyEventKind::Repeat);");
  ("src/app/statusline_picker_tests.rs", 58, "Enter", "", "KeyCode::Enter,");
  ("src/app/statusline_picker_tests.rs", 66, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/statusline_picker_tests.rs", 90, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/statusline_picker_tests.rs", 91, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/statusline_picker_tests.rs", 95, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/statusline_picker_tests.rs", 120, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/statusline_picker_tests.rs", 122, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/statusline_picker_tests.rs", 123, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/statusline_picker_tests.rs", 124, "Char", "' '", "app.chat_widget.handle_key_event(KeyCode::Char(' ').into());");
  ("src/app/statusline_picker_tests.rs", 134, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/statusline_picker_tests.rs", 167, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/statusline_picker_tests.rs", 191, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/statusline_picker_tests.rs", 203, "Enter", "", "crate::key_hint::plain(KeyCode::Enter),");
  ("src/app/statusline_picker_tests.rs", 256, "Enter", "", "crate::key_hint::plain(KeyCode::Enter),");
  ("src/app/statusline_picker_tests.rs", 284, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/statusline_picker_tests.rs", 288, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/statusline_picker_tests.rs", 295, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/statusline_picker_tests.rs", 299, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/terminal_input.rs", 112, "Esc", "", "let escape = KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE);");
  ("src/app/tests/active_reconnect_tests.rs", 104, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/active_reconnect_tests.rs", 113, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/active_reconnect_tests.rs", 295, "Esc", "", "for key in [KeyCode::Esc, KeyCode::Enter] {");
  ("src/app/tests/active_reconnect_tests.rs", 295, "Enter", "", "for key in [KeyCode::Esc, KeyCode::Enter] {");
  ("src/app/tests/active_reconnect_tests.rs", 304, "Up", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT)),");
  ("src/app/tests/active_reconnect_tests.rs", 540, "Up", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT)),");
  ("src/app/tests/active_reconnect_tests.rs", 560, "Char", "'u'", ".handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ("src/app/tests/active_reconnect_tests.rs", 564, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/active_reconnect_tests.rs", 683, "Char", "ch", "TuiEvent::Key(KeyCode::Char(ch).into()),");
  ("src/app/tests/active_reconnect_tests.rs", 710, "Tab", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Tab.into()))");
  ("src/app/tests/active_reconnect_tests.rs", 737, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/active_reconnect_tests.rs", 865, "Esc", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/tests/active_reconnect_tests.rs", 870, "Esc", "", "KeyCode::Esc.into(),");
  ("src/app/tests/active_reconnect_tests.rs", 871, "Char", "'r'", "KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL),");
  ("src/app/tests/active_reconnect_tests.rs", 872, "Char", "'d'", "KeyCode::Char('d').into(),");
  ("src/app/tests/active_reconnect_tests.rs", 873, "Char", "'r'", "KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL),");
  ("src/app/tests/active_reconnect_tests.rs", 883, "Char", "'x'", "TuiEvent::Key(KeyCode::Char('x').into()),");
  ("src/app/tests/active_reconnect_tests.rs", 887, "Enter", "", "vec![KeyCode::Enter.into()],");
  ("src/app/tests/active_reconnect_tests.rs", 888, "Char", "'r'", "vec![KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL)],");
  ("src/app/tests/active_reconnect_tests.rs", 890, "Esc", "", "KeyCode::Esc.into(),");
  ("src/app/tests/active_reconnect_tests.rs", 891, "Char", "'\\u{0012}'", "KeyEvent::new(KeyCode::Char('\\u{0012}'), KeyModifiers::NONE),");
  ("src/app/tests/active_reconnect_tests.rs", 912, "Down", "", "KeyCode::Down.into(),");
  ("src/app/tests/active_reconnect_tests.rs", 913, "Char", "'r'", "KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL),");
  ("src/app/tests/active_reconnect_tests.rs", 950, "Char", "'2'", "for key in [KeyCode::Char('2'), KeyCode::Enter] {");
  ("src/app/tests/active_reconnect_tests.rs", 950, "Enter", "", "for key in [KeyCode::Char('2'), KeyCode::Enter] {");
  ("src/app/tests/active_reconnect_tests.rs", 965, "Enter", "", "let repeat = KeyEvent::new_with_kind(KeyCode::Enter, KeyModifiers::NONE, KeyEventKind::Repeat);");
  ("src/app/tests/active_reconnect_tests.rs", 966, "Down", "", "for key in [KeyCode::Down.into(), repeat, KeyCode::Up.into()] {");
  ("src/app/tests/active_reconnect_tests.rs", 966, "Up", "", "for key in [KeyCode::Down.into(), repeat, KeyCode::Up.into()] {");
  ("src/app/tests/active_reconnect_tests.rs", 973, "Enter", "", "for key in [KeyCode::Enter, KeyCode::Char('2')] {");
  ("src/app/tests/active_reconnect_tests.rs", 973, "Char", "'2'", "for key in [KeyCode::Enter, KeyCode::Char('2')] {");
  ("src/app/tests/active_reconnect_tests.rs", 983, "Char", "'c'", "let cancel = KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL);");
  ("src/app/tests/active_reconnect_tests.rs", 984, "Down", "", "for key in [KeyCode::Down.into(), KeyCode::Enter.into(), cancel] {");
  ("src/app/tests/active_reconnect_tests.rs", 984, "Enter", "", "for key in [KeyCode::Down.into(), KeyCode::Enter.into(), cancel] {");
  ("src/app/tests/active_reconnect_tests.rs", 1077, "Enter", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)),");
  ("src/app/tests/advanced_reasoning_tests.rs", 40, "Tab", "", "app.chat_widget.handle_key_event(KeyCode::Tab.into());");
  ("src/app/tests/advanced_reasoning_tests.rs", 119, "BackTab", "", ".handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/app/tests/advanced_reasoning_tests.rs", 170, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/advanced_reasoning_tests.rs", 171, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/agents_navigation_tests.rs", 94, "Left", "", "app.chat_widget.handle_key_event(KeyCode::Left.into());");
  ("src/app/tests/agents_navigation_tests.rs", 244, "Left", "", "TuiEvent::Key(KeyCode::Left.into()),");
  ("src/app/tests/agents_navigation_tests.rs", 273, "Char", "ch", "let mut route = |ch| app.route_key_chord_event(&mut tui, KeyCode::Char(ch).into());");
  ("src/app/tests/agents_navigation_tests.rs", 282, "Char", "'h'", "let key = KeyCode::Char('h');");
  ("src/app/tests/agents_navigation_tests.rs", 294, "Down", "", "for next in [KeyCode::Down, key] {");
  ("src/app/tests/agents_navigation_tests.rs", 349, "Char", "'!'", "TuiEvent::Key(KeyCode::Char('!').into()),");
  ("src/app/tests/agents_navigation_tests.rs", 355, "End", "", "KeyCode::End.into(),");
  ("src/app/tests/agents_navigation_tests.rs", 356, "Char", "'u'", "KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL),");
  ("src/app/tests/agents_navigation_tests.rs", 367, "Left", "", "KeyCode::Left,");
  ("src/app/tests/agents_navigation_tests.rs", 377, "Left", "", "TuiEvent::Key(KeyCode::Left.into()),");
  ("src/app/tests/agents_navigation_tests.rs", 411, "Left", "", "KeyCode::Left,");
  ("src/app/tests/agents_navigation_tests.rs", 421, "Left", "", "TuiEvent::Key(KeyCode::Left.into()),");
  ("src/app/tests/agents_navigation_tests.rs", 787, "Char", "'u'", "Box::pin(app.handle_key_event(&mut tui, &mut app_server, KeyCode::Char('u').into()))");
  ("src/app/tests/archived_thread_tests.rs", 62, "Enter", "", "KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE),");
  ("src/app/tests/archived_thread_tests.rs", 63, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE),");
  ("src/app/tests/archived_thread_tests.rs", 95, "Char", "'u'", "KeyEvent::new(KeyCode::Char('u'), KeyModifiers::NONE),");
  ("src/app/tests/archived_thread_tests.rs", 136, "Char", "'u'", "KeyEvent::new(KeyCode::Char('u'), KeyModifiers::NONE),");
  ("src/app/tests/archived_thread_tests.rs", 181, "Char", "'u'", "KeyEvent::new(KeyCode::Char('u'), KeyModifiers::NONE),");
  ("src/app/tests/backend_banner_fallback_tests.rs", 59, "BackTab", "", ".handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/app/tests/backend_banner_fallback_tests.rs", 122, "Char", "'1'", ".handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/app/tests/backend_banner_fallback_tests.rs", 142, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/tests/backend_banner_fallback_tests.rs", 164, "BackTab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/app/tests/backend_banner_fallback_tests.rs", 166, "BackTab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/app/tests/backend_banner_fallback_tests.rs", 171, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/backend_banner_fallback_tests.rs", 388, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/backend_banner_fallback_tests.rs", 446, "Char", "'1'", ".handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/app/tests/backend_banner_fallback_tests.rs", 462, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/backend_banner_recovery_tests.rs", 98, "Enter", "", ".handle_key_event(crossterm::event::KeyCode::Enter.into());");
  ("src/app/tests/backend_banner_recovery_tests.rs", 406, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/backend_banner_recovery_tests.rs", 518, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/backend_banner_recovery_tests.rs", 564, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/tests/backend_banner_startup_tests.rs", 29, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/backend_sessions_tests.rs", 98, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/backend_sessions_tests.rs", 103, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/background_exit_tests.rs", 12, "Char", "'g'", "app.keymap.app.open_external_editor = vec![crate::key_hint::ctrl(KeyCode::Char('g'))];");
  ("src/app/tests/background_exit_tests.rs", 16, "Char", "'g'", "KeyEvent::new(KeyCode::Char('g'), KeyModifiers::CONTROL),");
  ("src/app/tests/background_exit_tests.rs", 30, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/app/tests/background_exit_tests.rs", 31, "Char", "'q'", "KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE),");
  ("src/app/tests/background_exit_tests.rs", 67, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/tests/background_exit_tests.rs", 68, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/background_exit_tests.rs", 111, "Char", "'x'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE)),");
  ("src/app/tests/background_exit_tests.rs", 126, "Char", "'t'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL)),");
  ("src/app/tests/background_exit_tests.rs", 133, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/tests/background_exit_tests.rs", 151, "Left", "", "(false, KeyCode::Left),");
  ("src/app/tests/background_exit_tests.rs", 152, "Left", "", "(true, KeyCode::Left),");
  ("src/app/tests/background_exit_tests.rs", 153, "Char", "'h'", "(false, KeyCode::Char('h')),");
  ("src/app/tests/background_exit_tests.rs", 154, "Char", "'h'", "(true, KeyCode::Char('h')),");
  ("src/app/tests/background_exit_tests.rs", 161, "Char", "'h'", "if key == KeyCode::Char('h') {");
  ("src/app/tests/background_exit_tests.rs", 164, "Char", "'i'", "app.chat_widget.handle_key_event(KeyCode::Char('i').into());");
  ("src/app/tests/background_exit_tests.rs", 180, "Char", "'h'", "key == KeyCode::Char('h')");
  ("src/app/tests/background_exit_tests.rs", 216, "Char", "ch", ".blocked_thread_command_center_key_pressed(KeyCode::Char(ch).into())");
  ("src/app/tests/background_exit_tests.rs", 228, "Left", "", "TuiEvent::Key(KeyCode::Left.into()),");
  ("src/app/tests/background_exit_tests.rs", 242, "F", "10", "app.keymap.agents.stop = vec![crate::key_hint::plain(KeyCode::F(10))];");
  ("src/app/tests/background_exit_tests.rs", 244, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/background_exit_tests.rs", 421, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/app/tests/background_exit_tests.rs", 462, "Esc", "", "KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE),");
  ("src/app/tests/background_exit_tests.rs", 481, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/background_exit_tests.rs", 511, "Down", "", ".handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/app/tests/background_exit_tests.rs", 513, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/background_exit_tests.rs", 732, "Down", "", ".handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/app/tests/background_exit_tests.rs", 734, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/background_exit_tests.rs", 755, "Tab", "", ".handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/app/tests/background_exit_tests.rs", 822, "Char", "'x'", ".handle_key_event(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));");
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
   bottom_pane/async_questions/input.rs other_label trims
   the saved draft with Rust str::trim (Unicode
   White_Space); Codex_bottom_async_questions_verification
   _surface.other_label used OCaml String.trim (ASCII
   only), so an NBSP-only draft labelled Other with the
   NBSP instead of falling back to the placeholder, and
   ideographic-space padding survived in the label. *)
let other_label_trim_pin =
  let module Q =
    Codex_bottom_async_questions_verification_surface
  in
  let label draft =
    Q.other_label ~other_selected:false
      ~draft_text:(Some draft) ~placeholder:"Other..."
      ~truncate_graphemes:(fun text _ -> text)
  in
  label "\194\160" = "Other..."
  && label "\227\128\128draft\194\160" = "draft"
  && Q.other_label ~other_selected:true
       ~draft_text:(Some "draft") ~placeholder:"Other..."
       ~truncate_graphemes:(fun text _ -> text)
     = "Other..."

let key_code_dots_reader_background_exit_pin =
  List.length embodied_entries = 700
  && count_variant "Char" = 231
  && count_variant "Esc" = 128
  && count_variant "Enter" = 123
  && count_variant "Left" = 31
  && count_variant "Tab" = 31
  && count_variant "F" = 31
  && count_variant "Right" = 20
  && count_variant "Down" = 19
  && count_variant "Up" = 18
  && count_variant "End" = 15
  && count_variant "Home" = 13
  && count_variant "PageUp" = 9
  && count_variant "Backspace" = 8
  && count_variant "PageDown" = 8
  && count_variant "Insert" = 5
  && count_variant "BackTab" = 5
  && count_variant "Delete" = 3
  && count_variant "Null" = 1
  && count_variant "Modifier" = 1
  && List.length distinct_files = 47
  && (match embodied_entries with
      | (path, line, variant, arg, _) :: _ ->
          path = "src/app/dots/reader_tests.rs"
          && line = 2034 && variant = "Char" && arg = "ch"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, variant, arg, _ ->
          path = "src/app/tests/background_exit_tests.rs"
          && line = 822 && variant = "Char" && arg = "'x'"
      | exception _ -> false)
  && count_category K.Character_key = 231
  && count_category K.Confirm_key = 123
  && count_category K.Cancel_key = 128
  && count_category K.Navigation_key = 133
  && count_category K.Editing_key = 16
  && count_category K.Focus_key = 36
  && count_category K.Function_key = 31
  && count_category K.Modifier_key = 1
  && count_category K.System_key = 0
  && count_category K.Placeholder_key = 1
  && List.for_all
       (fun (_, _, variant, arg, _) ->
         match K.category_of_variant variant with
         | K.Unknown_variant _ -> false
         | _ -> K.code_of_occurrence variant arg <> None)
       embodied_entries
  && other_label_trim_pin
