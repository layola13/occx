(* Key-code occurrence semantics surface: tenth embodied
   chunk of the key-event branch census opened in round
   fifty-eight.  Upstream codex-rs/tui at 52baeae; census
   definition in codex_key_code_census_registry (every
   named-variant KeyCode occurrence, path-component order,
   then line, then column; 7,416 in 399 files).  This
   chunk embodies occurrences 6,301..7,000
   (src/oss_selection.rs:87 KeyCode::Char('h') ..
   src/transcript_view/select_mode_tests.rs:479
   KeyCode::Char(key); Char 349, Enter 101, Esc 41,
   Up 39, Right 29, Left 25, Down 22, Home 18, End 17,
   PageUp 15, PageDown 13, F 11, Tab 10, Backspace 4,
   BackTab 3, Delete 2, Insert 1) across 46 files, each
   entry carrying source, line, variant, parenthesised
   argument and trimmed source line.  This chunk
   exhausts the Backspace (137/137), Delete (42/42) and
   Insert (23/23) heads.  Category classification and
   the Codex_key.code mapping are reused from the round
   fifty-eight surface.  ococ overlap: tui_notty /
   tui_input key mapping registered only, no
   replacement. *)

module K = Codex_key_code_activation_to_dots_reader_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/oss_selection.rs", 87, "Char", "'h'", "key_hint::ctrl(KeyCode::Char('h')),");
  ("src/oss_selection.rs", 90, "Right", "", "key_hint::plain(KeyCode::Right),");
  ("src/oss_selection.rs", 91, "Char", "'l'", "key_hint::ctrl(KeyCode::Char('l')),");
  ("src/oss_selection.rs", 132, "Char", "", "/// - For `KeyCode::Char`, converts to lowercase for case-insensitive matching.");
  ("src/oss_selection.rs", 136, "Char", "c", "KeyCode::Char(c) => KeyCode::Char(c.to_ascii_lowercase()),");
  ("src/oss_selection.rs", 136, "Char", "c.to_ascii_lowercase()", "KeyCode::Char(c) => KeyCode::Char(c.to_ascii_lowercase()),");
  ("src/oss_selection.rs", 144, "Char", "'c'", "code: KeyCode::Char('c'),");
  ("src/oss_selection.rs", 151, "Up", "", "|| matches!(key_event.code, KeyCode::Up | KeyCode::Char('k')) =>");
  ("src/oss_selection.rs", 151, "Char", "'k'", "|| matches!(key_event.code, KeyCode::Up | KeyCode::Char('k')) =>");
  ("src/oss_selection.rs", 157, "Down", "", "|| matches!(key_event.code, KeyCode::Down | KeyCode::Char('j')) =>");
  ("src/oss_selection.rs", 157, "Char", "'j'", "|| matches!(key_event.code, KeyCode::Down | KeyCode::Char('j')) =>");
  ("src/oss_selection.rs", 162, "Enter", "", "code: KeyCode::Enter,");
  ("src/oss_selection.rs", 169, "Esc", "", "code: KeyCode::Esc, ..");
  ("src/oss_selection.rs", 174, "Char", "'1' | '2'", "code: KeyCode::Char('1' | '2'),");
  ("src/oss_selection.rs", 177, "Char", "'2'", "let index = usize::from(key_event.code == KeyCode::Char('2'));");
  ("src/oss_selection.rs", 254, "Enter", "", "key_hint::plain(KeyCode::Enter).into(),");
  ("src/oss_selection.rs", 256, "Esc", "", "key_hint::plain(KeyCode::Esc).into(),");
  ("src/oss_selection.rs", 258, "Char", "'c'", "key_hint::ctrl(KeyCode::Char('c')).into(),");
  ("src/oss_selection.rs", 403, "Char", "'l'", "widget.handle_key_event(KeyEvent::new(KeyCode::Char('l'), KeyModifiers::CONTROL));");
  ("src/oss_selection.rs", 405, "Char", "'h'", "widget.handle_key_event(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::CONTROL));");
  ("src/oss_selection_tests.rs", 57, "Up", "", "KeyEvent::new(KeyCode::Up, KeyModifiers::NONE),");
  ("src/oss_selection_tests.rs", 58, "Down", "", "KeyEvent::new(KeyCode::Down, KeyModifiers::NONE),");
  ("src/oss_selection_tests.rs", 59, "Char", "'j'", "KeyEvent::new(KeyCode::Char('j'), KeyModifiers::NONE),");
  ("src/oss_selection_tests.rs", 60, "Char", "'k'", "KeyEvent::new(KeyCode::Char('k'), KeyModifiers::NONE),");
  ("src/oss_selection_tests.rs", 79, "Char", "key", "widget.handle_key_event(KeyEvent::new(KeyCode::Char(key), KeyModifiers::NONE)),");
  ("src/pager_overlay/transcript.rs", 721, "Esc", "", "if self.is_dot_exchange() && key.code == KeyCode::Esc && !self.view.has_active_interaction()");
  ("src/pager_overlay/transcript.rs", 751, "Char", "'1'..='9'", "if !matches!(key.code, KeyCode::Char('1'..='9') if close)");
  ("src/pager_overlay/transcript.rs", 906, "Esc", "", "pairs.push((vec![key_hint::plain(KeyCode::Esc).into()], \"browse prompts\"));");
  ("src/pager_overlay/transcript.rs", 908, "Right", "", "pairs.push((vec![key_hint::plain(KeyCode::Right).into()], \"to edit next\"));");
  ("src/pager_overlay/transcript.rs", 910, "Enter", "", "vec![key_hint::plain(KeyCode::Enter).into()],");
  ("src/pager_overlay/transcript_tests.rs", 67, "Char", "'v'", "remapped.handle_event(&mut tui, TuiEvent::Key(KeyCode::Char('v').into()))?;");
  ("src/pager_overlay/transcript_tests.rs", 73, "Char", "'4'", "remapped.handle_event(&mut tui, TuiEvent::Key(KeyCode::Char('4').into()))?;");
  ("src/pager_overlay/transcript_tests.rs", 80, "Char", "'v'", "find.handle_event(&mut tui, TuiEvent::Key(KeyCode::Char('v').into()))?;");
  ("src/pager_overlay/transcript_tests.rs", 91, "Char", "'Y'", "custom.handle_event(&mut tui, TuiEvent::Key(KeyCode::Char('Y').into()))?;");
  ("src/pager_overlay/transcript_tests.rs", 97, "Enter", "", "KeyCode::Enter.into(),");
  ("src/pager_overlay/transcript_tests.rs", 102, "Enter", "", "enter.handle_event(&mut tui, TuiEvent::Key(KeyCode::Enter.into()))?;");
  ("src/pager_overlay/transcript_tests.rs", 116, "Enter", "", "ordinary.handle_event(&mut tui, TuiEvent::Key(KeyCode::Enter.into()))?;");
  ("src/pager_overlay/transcript_tests.rs", 213, "End", "", "(\"default\", Some(key_hint::plain(KeyCode::End))),");
  ("src/pager_overlay/transcript_tests.rs", 214, "F", "8", "(\"remapped\", Some(key_hint::plain(KeyCode::F(8)))),");
  ("src/pager_overlay/transcript_tests.rs", 242, "End", "", ".unwrap_or_else(|| key_hint::plain(KeyCode::End))");
  ("src/pager_overlay/transcript_tests.rs", 287, "Char", "'f'", "KeyEvent::new(KeyCode::Char('f'), crossterm::event::KeyModifiers::CONTROL),");
  ("src/pager_overlay/transcript_tests.rs", 288, "PageUp", "", "KeyEvent::new(KeyCode::PageUp, crossterm::event::KeyModifiers::NONE),");
  ("src/pager_overlay/transcript_tests.rs", 430, "Char", "' '", "TuiEvent::Key(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL)),");
  ("src/pager_overlay/transcript_tests.rs", 435, "F", "3", "TuiEvent::Key(KeyEvent::new(KeyCode::F(3), KeyModifiers::NONE)),");
  ("src/pager_overlay/transcript_tests.rs", 440, "Esc", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE)),");
  ("src/pager_overlay/transcript_tests.rs", 480, "Home", "", "let home = KeyEvent::new(KeyCode::Home, crossterm::event::KeyModifiers::NONE);");
  ("src/pager_overlay/transcript_tests.rs", 485, "PageUp", "", "KeyCode::PageUp,");
  ("src/pager_overlay/transcript_tests.rs", 501, "Esc", "", "Page::Canceled(KeyCode::Esc),");
  ("src/pager_overlay/transcript_tests.rs", 502, "Char", "'l'", "Page::Canceled(KeyCode::Char('l')),");
  ("src/pager_overlay/transcript_tests.rs", 516, "Char", "key", "overlay.handle_event(&mut tui, TuiEvent::Key(KeyCode::Char(key).into()))?;");
  ("src/pager_overlay/transcript_tests.rs", 527, "Esc", "", "if code == KeyCode::Esc {");
  ("src/pager_overlay/transcript_tests.rs", 569, "Home", "", "let home = KeyEvent::new(KeyCode::Home, crossterm::event::KeyModifiers::NONE);");
  ("src/pager_overlay/transcript_tests.rs", 608, "End", "", "KeyCode::End,");
  ("src/pager_overlay/transcript_tests.rs", 900, "Up", "", "let up = TuiEvent::Key(KeyCode::Up.into());");
  ("src/pager_overlay/transcript_tests.rs", 1136, "Up", "", "KeyEvent::new(KeyCode::Up, KeyModifiers::NONE),");
  ("src/pager_overlay/transcript_tests.rs", 1137, "Down", "", "KeyEvent::new(KeyCode::Down, KeyModifiers::NONE),");
  ("src/pager_overlay/transcript_tests.rs", 1138, "PageUp", "", "KeyEvent::new(KeyCode::PageUp, KeyModifiers::NONE),");
  ("src/pager_overlay/transcript_tests.rs", 1139, "PageDown", "", "KeyEvent::new(KeyCode::PageDown, KeyModifiers::NONE),");
  ("src/pager_overlay/transcript_tests.rs", 1140, "Char", "'u'", "KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL),");
  ("src/pager_overlay/transcript_tests.rs", 1141, "Char", "'d'", "KeyEvent::new(KeyCode::Char('d'), KeyModifiers::CONTROL),");
  ("src/pager_overlay/transcript_tests.rs", 1142, "End", "", "KeyEvent::new(KeyCode::End, KeyModifiers::NONE),");
  ("src/pager_overlay/transcript_tests.rs", 1162, "Home", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Home, KeyModifiers::NONE)),");
  ("src/pager_overlay.rs", 573, "Char", "'x'", "prefix: key_hint::ctrl(KeyCode::Char('x')),");
  ("src/pager_overlay.rs", 574, "PageUp", "", "completion: key_hint::plain(KeyCode::PageUp),");
  ("src/recap/player.rs", 313, "Esc", "", "KeyCode::Esc => Control::Exit,");
  ("src/recap/player.rs", 314, "Enter", "", "KeyCode::Enter if key.modifiers.is_empty() => Control::Play,");
  ("src/recap/player.rs", 315, "Char", "'c'", "KeyCode::Char('c') if key.modifiers.contains(KeyModifiers::CONTROL) => {");
  ("src/recap/player.rs", 318, "Char", "'m' | 'M'", "KeyCode::Char('m' | 'M') => Control::Mute,");
  ("src/recap/recap_tests.rs", 32, "Down", "", "chat.handle_key_event(KeyCode::Down.into());");
  ("src/recap/recap_tests.rs", 37, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/recap/recap_tests.rs", 43, "Up", "", "chat.handle_key_event(KeyCode::Up.into());");
  ("src/recap/recap_tests.rs", 44, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/recap/recap_tests.rs", 50, "Char", "'2'", "chat.handle_key_event(KeyCode::Char('2').into());");
  ("src/recap/recap_tests.rs", 80, "Char", "'3'", "chat.handle_key_event(KeyCode::Char('3').into());");
  ("src/resume_picker/archive.rs", 40, "Char", "'a'", "let archive_key = KeyEvent::new(KeyCode::Char('a'), KeyModifiers::CONTROL);");
  ("src/resume_picker/archive_tests.rs", 77, "Char", "'\\u{0001}'", "let shortcut = KeyEvent::new(KeyCode::Char('\\u{0001}'), KeyModifiers::NONE);");
  ("src/resume_picker/archive_tests.rs", 93, "Enter", "", ".handle_key(KeyEvent::from(KeyCode::Enter))");
  ("src/resume_picker/archive_tests.rs", 109, "Enter", "", ".handle_key(KeyEvent::from(KeyCode::Enter))");
  ("src/resume_picker/archive_tests.rs", 175, "Char", "'\\u{0001}'", "KeyCode::Char('\\u{0001}'),");
  ("src/resume_picker/archive_tests.rs", 272, "Enter", "", ".handle_key(KeyEvent::from(KeyCode::Enter))");
  ("src/resume_picker/archive_tests.rs", 282, "Enter", "", ".handle_key(KeyEvent::from(KeyCode::Enter))");
  ("src/resume_picker/catalog_tests.rs", 127, "Enter", "", ".handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE))");
  ("src/resume_picker/catalog_tests.rs", 135, "Down", "", ".handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE))");
  ("src/resume_picker/catalog_tests.rs", 139, "Enter", "", ".handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE))");
  ("src/resume_picker/sources_tests.rs", 150, "Tab", "", "picker.handle_key(KeyCode::Tab.into()).await.unwrap();");
  ("src/resume_picker.rs", 1650, "Char", "'c'", "code: KeyCode::Char('c'),");
  ("src/resume_picker.rs", 1688, "Char", "'c'", "code: KeyCode::Char('c'),");
  ("src/resume_picker.rs", 1701, "Char", "'t'", "code: KeyCode::Char('t'),");
  ("src/resume_picker.rs", 1708, "Char", "'e'", "code: KeyCode::Char('e'),");
  ("src/resume_picker.rs", 1715, "Char", "'\\u{0014}'", "code: KeyCode::Char('\\u{0014}'),");
  ("src/resume_picker.rs", 1722, "Char", "'\\u{0005}'", "code: KeyCode::Char('\\u{0005}'),");
  ("src/resume_picker.rs", 1729, "Char", "'o'", "code: KeyCode::Char('o'),");
  ("src/resume_picker.rs", 1736, "Char", "'\\u{000f}'", "code: KeyCode::Char('\\u{000f}'),");
  ("src/resume_picker.rs", 1823, "Tab", "", "code: KeyCode::Tab, ..");
  ("src/resume_picker.rs", 1829, "BackTab", "", "code: KeyCode::BackTab,");
  ("src/resume_picker.rs", 1844, "Backspace", "", "code: KeyCode::Backspace,");
  ("src/resume_picker.rs", 1852, "Char", "'a'", "&& crate::key_hint::ctrl(KeyCode::Char('a')).is_press(key) =>");
  ("src/resume_picker.rs", 1857, "Char", "c", "code: KeyCode::Char(c),");
  ("src/resume_picker.rs", 3039, "Char", "'c'", "key: crate::key_hint::ctrl(KeyCode::Char('c')).display_label(),");
  ("src/resume_picker.rs", 3088, "Char", "'a'", "key: crate::key_hint::ctrl(KeyCode::Char('a')).display_label(),");
  ("src/resume_picker.rs", 3104, "Char", "'c'", "key: crate::key_hint::ctrl(KeyCode::Char('c')).display_label(),");
  ("src/resume_picker.rs", 3132, "Char", "'o'", "key: crate::key_hint::ctrl(KeyCode::Char('o')).display_label(),");
  ("src/resume_picker.rs", 3138, "Char", "'t'", "key: crate::key_hint::ctrl(KeyCode::Char('t')).display_label(),");
  ("src/resume_picker.rs", 3144, "Char", "'e'", "key: crate::key_hint::ctrl(KeyCode::Char('e')).display_label(),");
  ("src/resume_picker.rs", 4643, "Enter", "", "let accept = KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE);");
  ("src/resume_picker.rs", 4882, "Enter", "", ".handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 5459, "Char", "'h'", "state.keymap.list.move_left = vec![crate::key_hint::ctrl(KeyCode::Char('h'))];");
  ("src/resume_picker.rs", 5460, "Char", "'l'", "state.keymap.list.move_right = vec![crate::key_hint::ctrl(KeyCode::Char('l'))];");
  ("src/resume_picker.rs", 5750, "Char", "'o'", ".handle_key(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 5791, "Char", "'t'", ".handle_key(KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 5847, "Down", "", ".handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 5856, "Char", "'x'", ".handle_key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE))");
  ("src/resume_picker.rs", 5891, "Char", "'t'", ".handle_key(KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 5898, "Esc", "", ".handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 5915, "Down", "", ".handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 5936, "Char", "'c'", ".handle_key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 6045, "Char", "'\\u{0014}'", ".handle_key(KeyEvent::new(KeyCode::Char('\\u{0014}'), KeyModifiers::NONE))");
  ("src/resume_picker.rs", 6078, "Char", "'t'", ".handle_key(KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 6147, "Char", "' '", "let select = KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL);");
  ("src/resume_picker.rs", 6150, "Char", "'x'", "state.route_key_chord(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL)),");
  ("src/resume_picker.rs", 6178, "F", "3", "TuiEvent::Key(KeyEvent::new(KeyCode::F(3), KeyModifiers::NONE)),");
  ("src/resume_picker.rs", 6186, "Char", "'a'", "vec![KeyEvent::new(KeyCode::Char('a'), KeyModifiers::ALT)],");
  ("src/resume_picker.rs", 6191, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/resume_picker.rs", 6192, "Char", "'h'", "KeyEvent::new(KeyCode::Char('h'), KeyModifiers::NONE),");
  ("src/resume_picker.rs", 6229, "Char", "'p'", "for completion in [KeyCode::Char('p'), KeyCode::F(12)] {");
  ("src/resume_picker.rs", 6229, "F", "12", "for completion in [KeyCode::Char('p'), KeyCode::F(12)] {");
  ("src/resume_picker.rs", 6231, "Char", "'x'", "state.route_key_chord(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL)),");
  ("src/resume_picker.rs", 6283, "Esc", "", ".handle_transcript_loading_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/resume_picker.rs", 6354, "Char", "'t'", ".handle_key(KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 6386, "Char", "'o'", ".handle_key(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 6421, "Char", "'o'", ".handle_key(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 6451, "Char", "'\\u{000f}'", ".handle_key(KeyEvent::new(KeyCode::Char('\\u{000f}'), KeyModifiers::NONE))");
  ("src/resume_picker.rs", 6474, "Char", "' '", ".handle_key(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::NONE))");
  ("src/resume_picker.rs", 6478, "Char", "'r'", ".handle_key(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::NONE))");
  ("src/resume_picker.rs", 6519, "Char", "'e'", ".handle_key(KeyEvent::new(KeyCode::Char('e'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 6530, "Char", "'e'", ".handle_key(KeyEvent::new(KeyCode::Char('e'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 6564, "Char", "'\\u{0005}'", ".handle_key(KeyEvent::new(KeyCode::Char('\\u{0005}'), KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7378, "Tab", "", ".handle_key(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7382, "Tab", "", ".handle_key(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7386, "Char", "'l'", ".handle_key(KeyEvent::new(KeyCode::Char('l'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 7421, "Right", "", ".handle_key(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7430, "Left", "", "(KeyCode::Left, SessionFilterMode::Repo, cwd_filter),");
  ("src/resume_picker.rs", 7431, "Left", "", "(KeyCode::Left, SessionFilterMode::Cwd, cwd_filter),");
  ("src/resume_picker.rs", 7432, "Right", "", "(KeyCode::Right, SessionFilterMode::Repo, cwd_filter),");
  ("src/resume_picker.rs", 7433, "Right", "", "(KeyCode::Right, SessionFilterMode::All, None),");
  ("src/resume_picker.rs", 7474, "Right", "", ".handle_key(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7511, "Right", "", ".handle_key(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7515, "Tab", "", ".handle_key(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7519, "Right", "", ".handle_key(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7561, "PageDown", "", ".handle_key(KeyEvent::new(KeyCode::PageDown, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7567, "PageDown", "", ".handle_key(KeyEvent::new(KeyCode::PageDown, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7573, "PageUp", "", ".handle_key(KeyEvent::new(KeyCode::PageUp, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7579, "End", "", ".handle_key(KeyEvent::new(KeyCode::End, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7585, "Home", "", ".handle_key(KeyEvent::new(KeyCode::Home, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7624, "Char", "'d'", "state.keymap.list.page_down = vec![crate::key_hint::ctrl(KeyCode::Char('d'))];");
  ("src/resume_picker.rs", 7625, "Char", "'u'", "state.keymap.list.page_up = vec![crate::key_hint::ctrl(KeyCode::Char('u'))];");
  ("src/resume_picker.rs", 7626, "Char", "'y'", "state.keymap.list.jump_bottom = vec![crate::key_hint::ctrl(KeyCode::Char('y'))];");
  ("src/resume_picker.rs", 7627, "Char", "'a'", "state.keymap.list.jump_top = vec![crate::key_hint::ctrl(KeyCode::Char('a'))];");
  ("src/resume_picker.rs", 7645, "PageDown", "", ".handle_key(KeyEvent::new(KeyCode::PageDown, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7651, "Char", "'d'", ".handle_key(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 7657, "Char", "'u'", ".handle_key(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 7663, "Char", "'y'", ".handle_key(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 7669, "Char", "'a'", ".handle_key(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 7687, "Char", "'c'", "state.keymap.list.cancel = vec![crate::key_hint::ctrl(KeyCode::Char('c'))];");
  ("src/resume_picker.rs", 7690, "Char", "'c'", ".handle_key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL))");
  ("src/resume_picker.rs", 7733, "End", "", ".handle_key(KeyEvent::new(KeyCode::End, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7775, "Enter", "", ".handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 7817, "Enter", "", ".handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 8169, "Down", "", ".handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 8175, "Down", "", ".handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 8218, "Up", "", ".handle_key(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 8257, "Up", "", ".handle_key(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 8543, "Esc", "", ".handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE))");
  ("src/resume_picker.rs", 8575, "Esc", "", ".handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE))");
  ("src/resume_picker_color_tests.rs", 342, "Tab", "", ".handle_key(KeyEvent::from(KeyCode::Tab))");
  ("src/resume_picker_pagination_error_tests.rs", 61, "PageDown", "", ".handle_key(KeyEvent::from(KeyCode::PageDown))");
  ("src/resume_picker_pagination_error_tests.rs", 96, "Enter", "", ".handle_key(KeyEvent::from(KeyCode::Enter))");
  ("src/sidebar_chooser.rs", 628, "Char", "'p'", ".action_for(crossterm::event::KeyCode::Char('p').into())");
  ("src/startup_draft_input.rs", 35, "Char", "_", "code: KeyCode::Char(_),");
  ("src/startup_draft_input.rs", 46, "Enter", "", "code: KeyCode::Enter,");
  ("src/startup_draft_input.rs", 96, "Char", "'c'", "&& !key_hint::ctrl(KeyCode::Char('c')).is_press(key)");
  ("src/startup_draft_input.rs", 97, "Char", "'d'", "&& !key_hint::ctrl(KeyCode::Char('d')).is_press(key)");
  ("src/startup_draft_input.rs", 115, "Enter", "", "if key.code == KeyCode::Enter");
  ("src/startup_draft_input.rs", 159, "Esc", "", "&& key.code == KeyCode::Esc");
  ("src/startup_draft_input.rs", 232, "Enter", "", "|| key.code == KeyCode::Enter");
  ("src/startup_draft_input.rs", 235, "Tab", "", "|| matches!(key.code, KeyCode::Tab | KeyCode::BackTab)");
  ("src/startup_draft_input.rs", 235, "BackTab", "", "|| matches!(key.code, KeyCode::Tab | KeyCode::BackTab)");
  ("src/startup_draft_input.rs", 241, "Char", "_", "if let KeyCode::Char(_) = key.code {");
  ("src/startup_draft_input.rs", 243, "Char", "'r' | 'v'", "if key_hint::has_ctrl_or_alt(modifiers) && matches!(code, KeyCode::Char('r' | 'v')) {");
  ("src/startup_draft_input.rs", 246, "Char", "'c'", "let is_ctrl_c = key_hint::ctrl(KeyCode::Char('c')).is_press(key);");
  ("src/startup_draft_input.rs", 247, "Char", "'d'", "let is_ctrl_d = key_hint::ctrl(KeyCode::Char('d')).is_press(key);");
  ("src/startup_draft_input.rs", 263, "Enter", "", "|| key.code == KeyCode::Enter");
  ("src/startup_draft_input.rs", 269, "Char", "_", "KeyCode::Char(_)");
  ("src/startup_draft_input.rs", 270, "Enter", "", "| KeyCode::Enter");
  ("src/startup_draft_input.rs", 271, "Esc", "", "| KeyCode::Esc");
  ("src/startup_draft_input.rs", 272, "Left", "", "| KeyCode::Left");
  ("src/startup_draft_input.rs", 273, "Right", "", "| KeyCode::Right");
  ("src/startup_draft_input.rs", 274, "Up", "", "| KeyCode::Up");
  ("src/startup_draft_input.rs", 275, "Down", "", "| KeyCode::Down");
  ("src/startup_draft_input.rs", 276, "Home", "", "| KeyCode::Home");
  ("src/startup_draft_input.rs", 277, "End", "", "| KeyCode::End");
  ("src/startup_draft_input.rs", 278, "Backspace", "", "| KeyCode::Backspace");
  ("src/startup_draft_input.rs", 279, "Delete", "", "| KeyCode::Delete");
  ("src/startup_draft_submission_tests.rs", 16, "Enter", "", "pump.handle_event(&mut tui, TuiEvent::Key(KeyEvent::from(KeyCode::Enter)))");
  ("src/startup_draft_submission_tests.rs", 21, "Esc", "", "pump.handle_event(&mut tui, TuiEvent::Key(KeyEvent::from(KeyCode::Esc)))");
  ("src/startup_draft_submission_tests.rs", 25, "Enter", "", "pump.handle_event(&mut tui, TuiEvent::Key(KeyEvent::from(KeyCode::Enter)))");
  ("src/startup_draft_submission_tests.rs", 36, "Enter", "", "pump.handle_event(&mut tui, TuiEvent::Key(KeyEvent::from(KeyCode::Enter)))");
  ("src/startup_draft_submission_tests.rs", 44, "Char", "character", "KeyCode::Char(character),");
  ("src/startup_draft_submission_tests.rs", 65, "Char", "'a'", "KeyCode::Char('a'),");
  ("src/startup_draft_submission_tests.rs", 66, "Char", "'b'", "KeyCode::Char('b'),");
  ("src/startup_draft_submission_tests.rs", 67, "Enter", "", "KeyCode::Enter,");
  ("src/startup_draft_submission_tests.rs", 68, "Char", "'c'", "KeyCode::Char('c'),");
  ("src/startup_draft_submission_tests.rs", 78, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/startup_draft_submission_tests.rs", 79, "Char", "'a'", "KeyEvent::from(KeyCode::Char('a')),");
  ("src/startup_draft_submission_tests.rs", 85, "Enter", "", "pump.handle_event(&mut tui, TuiEvent::Key(KeyEvent::from(KeyCode::Enter)))");
  ("src/startup_draft_submission_tests.rs", 90, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/startup_draft_submission_tests.rs", 91, "Char", "'s'", "KeyEvent::from(KeyCode::Char('s')),");
  ("src/startup_draft_submission_tests.rs", 105, "Char", "ch", "pump.handle_event(&mut tui, TuiEvent::Key(KeyEvent::from(KeyCode::Char(ch))))");
  ("src/startup_draft_submission_tests.rs", 111, "Enter", "", "pump.handle_event(&mut tui, TuiEvent::Key(KeyEvent::from(KeyCode::Enter)))");
  ("src/startup_draft_submission_tests.rs", 115, "Enter", "", "pump.handle_event(&mut tui, TuiEvent::Key(KeyEvent::from(KeyCode::Enter)))");
  ("src/startup_draft_submission_tests.rs", 131, "Enter", "", "pump.handle_event(&mut tui, TuiEvent::Key(KeyEvent::from(KeyCode::Enter)))");
  ("src/startup_draft_submission_tests.rs", 160, "Enter", "", "pump.handle_event(&mut tui, TuiEvent::Key(KeyEvent::from(KeyCode::Enter)))");
  ("src/startup_draft_tests.rs", 76, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/startup_draft_tests.rs", 119, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into())");
  ("src/startup_draft_tests.rs", 154, "Char", "character", "pump.handle_event(&mut tui, TuiEvent::Key(KeyCode::Char(character).into()))");
  ("src/startup_draft_tests.rs", 163, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into())");
  ("src/startup_draft_tests.rs", 168, "Enter", "", ".then_some(TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/startup_draft_tests.rs", 173, "Char", "c", ".map(|c| TuiEvent::Key(KeyCode::Char(c).into())),");
  ("src/startup_draft_tests.rs", 526, "Char", "character", "KeyEvent::new(KeyCode::Char(character), KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 535, "Enter", "", "KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 536, "Enter", "", "KeyEvent::new_with_kind(KeyCode::Enter, KeyModifiers::NONE, KeyEventKind::Repeat),");
  ("src/startup_draft_tests.rs", 537, "Tab", "", "KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 538, "Char", "'v'", "KeyEvent::new(KeyCode::Char('v'), KeyModifiers::CONTROL),");
  ("src/startup_draft_tests.rs", 539, "Char", "'v'", "KeyEvent::new(KeyCode::Char('v'), KeyModifiers::ALT),");
  ("src/startup_draft_tests.rs", 541, "Char", "'x'", "KeyCode::Char('x'),");
  ("src/startup_draft_tests.rs", 561, "Char", "character", "KeyEvent::new(KeyCode::Char(character), KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 568, "Left", "", "KeyEvent::new(KeyCode::Left, KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 573, "Char", "'d'", "KeyEvent::new(KeyCode::Char('d'), KeyModifiers::CONTROL),");
  ("src/startup_draft_tests.rs", 578, "Char", "'c'", "let ctrl_c = KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL);");
  ("src/startup_draft_tests.rs", 585, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 593, "Char", "'\\u{3}'", "KeyEvent::new(KeyCode::Char('\\u{3}'), KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 594, "Char", "'\\u{4}'", "KeyEvent::new(KeyCode::Char('\\u{4}'), KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 608, "Enter", "", "KeyEvent::new(KeyCode::Enter, KeyModifiers::SHIFT),");
  ("src/startup_draft_tests.rs", 609, "Enter", "", "KeyEvent::new(KeyCode::Enter, KeyModifiers::ALT),");
  ("src/startup_draft_tests.rs", 610, "Char", "'j'", "KeyEvent::new(KeyCode::Char('j'), KeyModifiers::CONTROL),");
  ("src/startup_draft_tests.rs", 611, "Char", "'\\n'", "KeyEvent::new(KeyCode::Char('\\n'), KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 618, "Enter", "", "KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 633, "Enter", "", "KeyCode::Enter");
  ("src/startup_draft_tests.rs", 635, "Char", "character", "KeyCode::Char(character)");
  ("src/startup_draft_tests.rs", 653, "Enter", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)),");
  ("src/startup_draft_tests.rs", 672, "Char", "character", "TuiEvent::Key(KeyEvent::new(KeyCode::Char(character), KeyModifiers::NONE)),");
  ("src/startup_draft_tests.rs", 678, "Enter", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)),");
  ("src/startup_draft_tests.rs", 687, "Char", "'s'", "KeyCode::Char('s'),");
  ("src/startup_draft_tests.rs", 712, "Char", "character", "TuiEvent::Key(KeyEvent::new(KeyCode::Char(character), KeyModifiers::NONE)),");
  ("src/startup_draft_tests.rs", 718, "Enter", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)),");
  ("src/startup_draft_tests.rs", 737, "Char", "'b'", "KeyEvent::new(KeyCode::Char('b'), KeyModifiers::ALT),");
  ("src/startup_draft_tests.rs", 740, "Char", "'a'", "(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::CONTROL), 0),");
  ("src/startup_draft_tests.rs", 742, "Char", "'e'", "KeyEvent::new(KeyCode::Char('e'), KeyModifiers::CONTROL),");
  ("src/startup_draft_tests.rs", 751, "Char", "'w'", "KeyEvent::new(KeyCode::Char('w'), KeyModifiers::CONTROL),");
  ("src/startup_draft_tests.rs", 758, "Char", "'z'", "editor.move_line_start = vec![crate::key_hint::ctrl(KeyCode::Char('z'))];");
  ("src/startup_draft_tests.rs", 759, "Char", "'v'", "editor.move_line_end = vec![crate::key_hint::ctrl(KeyCode::Char('v'))];");
  ("src/startup_draft_tests.rs", 760, "Char", "'s'", "editor.move_left = vec![crate::key_hint::ctrl(KeyCode::Char('s'))];");
  ("src/startup_draft_tests.rs", 761, "Enter", "", "editor.insert_newline = vec![crate::key_hint::plain(KeyCode::Enter)];");
  ("src/startup_draft_tests.rs", 762, "Char", "'s'", "keymap.composer.submit = vec![crate::key_hint::ctrl(KeyCode::Char('s'))];");
  ("src/startup_draft_tests.rs", 766, "Char", "'z'", "KeyEvent::new(KeyCode::Char('z'), KeyModifiers::CONTROL),");
  ("src/startup_draft_tests.rs", 773, "Enter", "", "KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 780, "Char", "'v'", "KeyEvent::new(KeyCode::Char('v'), KeyModifiers::CONTROL),");
  ("src/startup_draft_tests.rs", 781, "Char", "'\\u{16}'", "KeyEvent::new(KeyCode::Char('\\u{16}'), KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 782, "Char", "'r'", "KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL),");
  ("src/startup_draft_tests.rs", 783, "Char", "'\\u{12}'", "KeyEvent::new(KeyCode::Char('\\u{12}'), KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 784, "Char", "'s'", "KeyEvent::new(KeyCode::Char('s'), KeyModifiers::CONTROL),");
  ("src/startup_draft_tests.rs", 785, "Char", "'\\u{13}'", "KeyEvent::new(KeyCode::Char('\\u{13}'), KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 791, "Char", "'s'", "keymap.composer.submit = vec![crate::key_hint::plain(KeyCode::Char('s'))];");
  ("src/startup_draft_tests.rs", 792, "Char", "'q'", "keymap.composer.queue = vec![crate::key_hint::plain(KeyCode::Char('q'))];");
  ("src/startup_draft_tests.rs", 793, "Char", "'r'", "keymap.composer.history_search_previous = vec![crate::key_hint::plain(KeyCode::Char('r'))];");
  ("src/startup_draft_tests.rs", 798, "Char", "character", "KeyEvent::new(KeyCode::Char(character), KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 817, "Char", "'@'", "KeyCode::Char('@'),");
  ("src/startup_draft_tests.rs", 839, "Char", "'a'", "KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 852, "Char", "'b'", "KeyEvent::new(KeyCode::Char('b'), KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 862, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 894, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE),");
  ("src/startup_draft_tests.rs", 903, "Char", "'z'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('z'), KeyModifiers::SUPER)),");
  ("src/startup_draft_tests.rs", 918, "F", "12", "pump.handle_event(&mut tui, TuiEvent::Key(KeyCode::F(12).into()))");
  ("src/startup_draft_tests.rs", 940, "Char", "'e'", "pump.handle_event(&mut tui, TuiEvent::Key(KeyCode::Char('e').into()))");
  ("src/startup_draft_tests.rs", 944, "Enter", "", "pump.handle_event(&mut tui, TuiEvent::Key(KeyEvent::from(KeyCode::Enter)))");
  ("src/startup_draft_tests.rs", 968, "Char", "'x'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE)),");
  ("src/startup_draft_tests.rs", 1030, "Char", "'y'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE)),");
  ("src/startup_draft_tests.rs", 1041, "Char", "character", "KeyCode::Char(character),");
  ("src/startup_draft_tests.rs", 1059, "Char", "'x'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE)),");
  ("src/startup_draft_tests.rs", 1079, "Char", "'y'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE)),");
  ("src/startup_draft_tests.rs", 1085, "Char", "'c'", "let ctrl_c = TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/startup_draft_tests.rs", 1098, "Char", "'c'", "KeyCode::Char('c'),");
  ("src/startup_draft_tests.rs", 1114, "Char", "'!'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('!'), KeyModifiers::NONE)),");
  ("src/startup_draft_tests.rs", 1115, "Enter", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)),");
  ("src/startup_draft_tests.rs", 1117, "Char", "'@'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('@'), KeyModifiers::NONE)),");
  ("src/startup_draft_tests.rs", 1118, "Char", "'s'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('s'), KeyModifiers::NONE)),");
  ("src/startup_draft_tests.rs", 1119, "Left", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE)),");
  ("src/startup_hooks_review.rs", 193, "Char", "c", "&& matches!(physical.code, crossterm::event::KeyCode::Char(c) if c.eq_ignore_ascii_case(&'c'))");
  ("src/startup_hooks_review.rs", 466, "Char", "character", "view.handle_key_event(KeyEvent::new(KeyCode::Char(character), KeyModifiers::NONE));");
  ("src/startup_hooks_review.rs", 474, "Enter", "", "view.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/startup_hooks_review.rs", 497, "Char", "shortcut", "view.handle_key_event(KeyEvent::new(KeyCode::Char(shortcut), KeyModifiers::NONE));");
  ("src/startup_hooks_review.rs", 550, "Enter", "", "view.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/startup_hooks_review_layout_tests.rs", 55, "Char", "'2'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/startup_hooks_review_layout_tests.rs", 64, "Char", "code", "..KeyEvent::new(KeyCode::Char(code), modifiers)");
  ("src/startup_presentation_tests.rs", 19, "F", "12", "(\"\\\"f12\\\"\", vec![crate::key_hint::plain(KeyCode::F(12))]),");
  ("src/startup_recovery_tests.rs", 52, "Backspace", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Backspace));");
  ("src/startup_recovery_tests.rs", 77, "Char", "'R'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('R')));");
  ("src/startup_recovery_tests.rs", 78, "Char", "'X'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('X')));");
  ("src/startup_recovery_tests.rs", 163, "Char", "'x'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('x')));");
  ("src/startup_recovery_tests.rs", 164, "Char", "'y'", "chat.handle_key_event(KeyEvent::from(KeyCode::Char('y')));");
  ("src/startup_recovery_tests.rs", 172, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/status_indicator_widget.rs", 124, "Esc", "", "interrupt_binding: Some(key_hint::plain(KeyCode::Esc).into()),");
  ("src/status_indicator_widget.rs", 333, "Esc", "", "if self.escape_leaves_insert_mode && interrupt_binding.is_press(KeyCode::Esc.into()) {");
  ("src/status_indicator_widget.rs", 637, "F", "12", "w.set_interrupt_binding(Some(key_hint::plain(KeyCode::F(12)).into()));");
  ("src/terminal_capabilities.rs", 452, "Char", "'v'", "let key = KeyCode::Char('v');");
  ("src/terminal_capabilities_tests.rs", 103, "Char", "'v'", "let key = KeyCode::Char('v');");
  ("src/text_selection.rs", 74, "Char", "'c'", "&& ((code == KeyCode::Char('c')");
  ("src/text_selection.rs", 77, "Insert", "", "|| (code == KeyCode::Insert && modifiers == KeyModifiers::CONTROL))");
  ("src/transcript_view/activity_tests.rs", 80, "Esc", "", "let escape = KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE);");
  ("src/transcript_view/copy_mode.rs", 54, "Up", "", "self.move_copy_target(cells, KeyCode::Up);");
  ("src/transcript_view/copy_mode.rs", 69, "Char", "'k'", "(KeyCode::Char('k'), KeyModifiers::NONE) => KeyCode::Up,");
  ("src/transcript_view/copy_mode.rs", 69, "Up", "", "(KeyCode::Char('k'), KeyModifiers::NONE) => KeyCode::Up,");
  ("src/transcript_view/copy_mode.rs", 70, "Char", "'j'", "(KeyCode::Char('j'), KeyModifiers::NONE) => KeyCode::Down,");
  ("src/transcript_view/copy_mode.rs", 70, "Down", "", "(KeyCode::Char('j'), KeyModifiers::NONE) => KeyCode::Down,");
  ("src/transcript_view/copy_mode.rs", 71, "Char", "'g'", "(KeyCode::Char('g'), KeyModifiers::NONE) => KeyCode::Home,");
  ("src/transcript_view/copy_mode.rs", 71, "Home", "", "(KeyCode::Char('g'), KeyModifiers::NONE) => KeyCode::Home,");
  ("src/transcript_view/copy_mode.rs", 72, "Char", "'g'", "(KeyCode::Char('g'), KeyModifiers::SHIFT) => KeyCode::End,");
  ("src/transcript_view/copy_mode.rs", 72, "End", "", "(KeyCode::Char('g'), KeyModifiers::SHIFT) => KeyCode::End,");
  ("src/transcript_view/copy_mode.rs", 76, "Up", "", "KeyCode::Up | KeyCode::Down | KeyCode::Home | KeyCode::End => {");
  ("src/transcript_view/copy_mode.rs", 76, "Down", "", "KeyCode::Up | KeyCode::Down | KeyCode::Home | KeyCode::End => {");
  ("src/transcript_view/copy_mode.rs", 76, "Home", "", "KeyCode::Up | KeyCode::Down | KeyCode::Home | KeyCode::End => {");
  ("src/transcript_view/copy_mode.rs", 76, "End", "", "KeyCode::Up | KeyCode::Down | KeyCode::Home | KeyCode::End => {");
  ("src/transcript_view/copy_mode.rs", 79, "Esc", "", "KeyCode::Esc => self.jump_to_latest(),");
  ("src/transcript_view/copy_mode.rs", 80, "Enter", "", "_ if key.code == KeyCode::Enter || crate::text_selection::is_copy_key(key) => {");
  ("src/transcript_view/copy_mode.rs", 85, "PageUp", "", "KeyCode::PageUp | KeyCode::PageDown => return self.handle_scroll_key(key, cells),");
  ("src/transcript_view/copy_mode.rs", 85, "PageDown", "", "KeyCode::PageUp | KeyCode::PageDown => return self.handle_scroll_key(key, cells),");
  ("src/transcript_view/copy_mode.rs", 95, "End", "", "if direction == KeyCode::End && self.select_copy_response(cells) {");
  ("src/transcript_view/copy_mode.rs", 100, "Home", "", "let edge = matches!(direction, KeyCode::Home | KeyCode::End);");
  ("src/transcript_view/copy_mode.rs", 100, "End", "", "let edge = matches!(direction, KeyCode::Home | KeyCode::End);");
  ("src/transcript_view/copy_mode.rs", 101, "Up", "", "let older = matches!(direction, KeyCode::Up | KeyCode::End);");
  ("src/transcript_view/copy_mode.rs", 101, "End", "", "let older = matches!(direction, KeyCode::Up | KeyCode::End);");
  ("src/transcript_view/copy_mode_tests.rs", 62, "Up", "", "view.move_copy_target(&cells, KeyCode::Up);");
  ("src/transcript_view/copy_mode_tests.rs", 67, "Down", "", "view.move_copy_target(&cells, KeyCode::Down);");
  ("src/transcript_view/copy_mode_tests.rs", 96, "Down", "", "view.move_copy_target(&cells, KeyCode::Down);");
  ("src/transcript_view/copy_mode_tests.rs", 120, "Char", "key", "KeyEvent::new(KeyCode::Char(key), KeyModifiers::NONE),");
  ("src/transcript_view/copy_mode_tests.rs", 126, "Esc", "", "view.handle_copy_mode_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/copy_mode_tests.rs", 142, "Up", "", "view.move_copy_target(&cells, KeyCode::Up);");
  ("src/transcript_view/copy_mode_tests.rs", 171, "Char", "'k'", "(KeyCode::Char('k'), KeyModifiers::NONE, messages[0]),");
  ("src/transcript_view/copy_mode_tests.rs", 172, "Char", "'j'", "(KeyCode::Char('j'), KeyModifiers::NONE, messages[1]),");
  ("src/transcript_view/copy_mode_tests.rs", 173, "Char", "'g'", "(KeyCode::Char('g'), KeyModifiers::NONE, messages[0]),");
  ("src/transcript_view/copy_mode_tests.rs", 174, "Char", "'G'", "(KeyCode::Char('G'), KeyModifiers::NONE, messages[1]),");
  ("src/transcript_view/copy_mode_tests.rs", 175, "Char", "'g'", "(KeyCode::Char('g'), KeyModifiers::NONE, messages[0]),");
  ("src/transcript_view/copy_mode_tests.rs", 176, "Char", "'g'", "(KeyCode::Char('g'), KeyModifiers::SHIFT, messages[1]),");
  ("src/transcript_view/copy_mode_tests.rs", 205, "Up", "", "view.handle_key(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/copy_mode_tests.rs", 214, "Enter", "", "view.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE), &cells)");
  ("src/transcript_view/copy_mode_tests.rs", 239, "Up", "", "view.move_copy_target(&cells, KeyCode::Up);");
  ("src/transcript_view/copy_mode_tests.rs", 318, "Up", "", "view.move_copy_target(&cells, KeyCode::Up);");
  ("src/transcript_view/copy_mode_tests.rs", 340, "Up", "", "view.move_copy_target(&cells, KeyCode::Up);");
  ("src/transcript_view/copy_mode_tests.rs", 342, "Up", "", "view.move_copy_target(&cells, KeyCode::Up);");
  ("src/transcript_view/copy_mode_tests.rs", 467, "Esc", "", "view.handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/copy_mode_tests.rs", 545, "Up", "", "view.move_copy_target(&cells, KeyCode::Up);");
  ("src/transcript_view/copy_mode_tests.rs", 547, "Up", "", "view.move_copy_target(&cells, KeyCode::Up);");
  ("src/transcript_view/copy_mode_tests.rs", 549, "Up", "", "view.move_copy_target(&cells, KeyCode::Up);");
  ("src/transcript_view/copy_mode_tests.rs", 567, "Up", "", "view.move_copy_target(&cells, KeyCode::Up);");
  ("src/transcript_view/copy_mode_tests.rs", 569, "Up", "", "view.move_copy_target(&cells, KeyCode::Up);");
  ("src/transcript_view/copy_mode_tests.rs", 633, "Up", "", "view.move_copy_target(&cells, KeyCode::Up);");
  ("src/transcript_view/copy_mode_tests.rs", 653, "Up", "", "view.move_copy_target(&cells, KeyCode::Up);");
  ("src/transcript_view/copy_mode_tests.rs", 693, "Up", "", "for (key, expected_row) in [(KeyCode::Up, 11), (KeyCode::Up, 4), (KeyCode::Down, 11)] {");
  ("src/transcript_view/copy_mode_tests.rs", 693, "Up", "", "for (key, expected_row) in [(KeyCode::Up, 11), (KeyCode::Up, 4), (KeyCode::Down, 11)] {");
  ("src/transcript_view/copy_mode_tests.rs", 693, "Down", "", "for (key, expected_row) in [(KeyCode::Up, 11), (KeyCode::Up, 4), (KeyCode::Down, 11)] {");
  ("src/transcript_view/copy_mode_tests.rs", 795, "Home", "", "view.move_copy_target(&cells, KeyCode::Home);");
  ("src/transcript_view/copy_mode_tests.rs", 797, "Down", "", "view.move_copy_target(&cells, KeyCode::Down);");
  ("src/transcript_view/follow_control_tests.rs", 169, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view/footer.rs", 135, "Char", "'c'", "let copy = crate::key_hint::ctrl(KeyCode::Char('c')).display_label();");
  ("src/transcript_view/footer.rs", 185, "Char", "'c'", "crate::key_hint::ctrl(KeyCode::Char('c')).display_label()");
  ("src/transcript_view/footer.rs", 256, "Home", "", "crate::key_hint::ctrl(KeyCode::Home).display_label()");
  ("src/transcript_view/footer.rs", 343, "Char", "'c'", "crate::key_hint::ctrl(KeyCode::Char('c')).display_label()");
  ("src/transcript_view/footer_tests.rs", 200, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/transcript_view/footer_tests.rs", 274, "Esc", "", "view.handle_key(KeyCode::Esc.into(), &cells);");
  ("src/transcript_view/footer_tests.rs", 277, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/transcript_view/footer_tests.rs", 295, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view/footer_tests.rs", 519, "F", "4", "view.handle_key(KeyEvent::new(KeyCode::F(4), KeyModifiers::NONE), &cells);");
  ("src/transcript_view/footer_tests.rs", 527, "Enter", "", "view.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/footer_tests.rs", 542, "Enter", "", "view.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/footer_tests.rs", 545, "Esc", "", "view.handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/input.rs", 70, "Home", "", "Self::Beginning => (KeyCode::Home, KeyCode::Char('<')),");
  ("src/transcript_view/input.rs", 70, "Char", "'<'", "Self::Beginning => (KeyCode::Home, KeyCode::Char('<')),");
  ("src/transcript_view/input.rs", 71, "End", "", "Self::Latest => (KeyCode::End, KeyCode::Char('>')),");
  ("src/transcript_view/input.rs", 71, "Char", "'>'", "Self::Latest => (KeyCode::End, KeyCode::Char('>')),");
  ("src/transcript_view/input.rs", 85, "Home", "", "(KeyCode::Home, KeyModifiers::CONTROL) => Some(Self::Beginning),");
  ("src/transcript_view/input.rs", 86, "End", "", "(KeyCode::End, KeyModifiers::CONTROL) => Some(Self::Latest),");
  ("src/transcript_view/input.rs", 88, "Char", "','", "(KeyCode::Char(','), modifiers)");
  ("src/transcript_view/input.rs", 93, "Char", "'.'", "(KeyCode::Char('.'), modifiers)");
  ("src/transcript_view/input.rs", 99, "Char", "'<'", "(KeyCode::Char('<'), modifiers)");
  ("src/transcript_view/input.rs", 104, "Char", "'>'", "(KeyCode::Char('>'), modifiers)");
  ("src/transcript_view/input.rs", 275, "Esc", "", "|| code == KeyCode::Esc");
  ("src/transcript_view/input.rs", 276, "Enter", "", "|| (code == KeyCode::Enter && modifiers == KeyModifiers::NONE)");
  ("src/transcript_view/input.rs", 280, "Left", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down");
  ("src/transcript_view/input.rs", 280, "Right", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down");
  ("src/transcript_view/input.rs", 280, "Up", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down");
  ("src/transcript_view/input.rs", 280, "Down", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down");
  ("src/transcript_view/input.rs", 283, "PageUp", "", "&& matches!(code, KeyCode::PageUp | KeyCode::PageDown));");
  ("src/transcript_view/input.rs", 283, "PageDown", "", "&& matches!(code, KeyCode::PageUp | KeyCode::PageDown));");
  ("src/transcript_view/input.rs", 286, "Esc", "", "&& (code == KeyCode::Esc");
  ("src/transcript_view/input.rs", 287, "Enter", "", "|| (code == KeyCode::Enter");
  ("src/transcript_view/input.rs", 290, "PageUp", "", "&& matches!(code, KeyCode::PageUp | KeyCode::PageDown))");
  ("src/transcript_view/input.rs", 290, "PageDown", "", "&& matches!(code, KeyCode::PageUp | KeyCode::PageDown))");
  ("src/transcript_view/input.rs", 292, "Char", "'c' | 'n' | 'p'", "&& matches!(code, KeyCode::Char('c' | 'n' | 'p'))))");
  ("src/transcript_view/input.rs", 310, "Enter", "", "let accepting = code == KeyCode::Enter && modifiers == KeyModifiers::NONE;");
  ("src/transcript_view/input.rs", 311, "Esc", "", "let cancelling = code == KeyCode::Esc");
  ("src/transcript_view/input.rs", 312, "Char", "'c'", "|| (code == KeyCode::Char('c') && modifiers == KeyModifiers::CONTROL);");
  ("src/transcript_view/input.rs", 573, "Enter", "", "|| (key.modifiers == KeyModifiers::NONE && key.code == KeyCode::Enter)");
  ("src/transcript_view/input.rs", 579, "Enter", "", "if key.code == KeyCode::Enter {");
  ("src/transcript_view/input.rs", 587, "Esc", "", "if key.code == KeyCode::Esc {");
  ("src/transcript_view/input.rs", 606, "PageUp", "", "(KeyCode::PageUp | KeyCode::PageDown, KeyModifiers::NONE) => {");
  ("src/transcript_view/input.rs", 606, "PageDown", "", "(KeyCode::PageUp | KeyCode::PageDown, KeyModifiers::NONE) => {");
  ("src/transcript_view/input.rs", 625, "Esc", "", "(KeyCode::Esc, KeyModifiers::NONE) if self.can_return_to_latest() => {");
  ("src/transcript_view/input_tests.rs", 402, "Char", "'g'", "view.handle_key(KeyCode::Char('g').into(), &cells);");
  ("src/transcript_view/input_tests.rs", 403, "Char", "'e'", "view.handle_key(KeyCode::Char('e').into(), &cells);");
  ("src/transcript_view/input_tests.rs", 417, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells),");
  ("src/transcript_view/input_tests.rs", 422, "Char", "'v'", "view.handle_key(KeyCode::Char('v').into(), &cells);");
  ("src/transcript_view/input_tests.rs", 424, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells),");
  ("src/transcript_view/input_tests.rs", 684, "Char", "'g'", "view.handle_key(KeyCode::Char('g').into(), &cells);");
  ("src/transcript_view/layout_tests.rs", 593, "Char", "'/'", "view.handle_key(KeyCode::Char('/').into(), &cells).unwrap();");
  ("src/transcript_view/layout_tests.rs", 596, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells).unwrap();");
  ("src/transcript_view/layout_tests.rs", 602, "Char", "'q'", "view.handle_key(KeyCode::Char('q').into(), &cells).unwrap();");
  ("src/transcript_view/layout_tests.rs", 689, "Char", "'/'", "view.handle_key(KeyCode::Char('/').into(), &cells).unwrap();");
  ("src/transcript_view/layout_tests.rs", 692, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells).unwrap();");
  ("src/transcript_view/layout_tests.rs", 704, "Char", "'q'", "view.handle_key(KeyCode::Char('q').into(), &cells).unwrap();");
  ("src/transcript_view/layout_tests.rs", 708, "Char", "'q'", "view.handle_key(KeyCode::Char('q').into(), &cells).unwrap();");
  ("src/transcript_view/layout_tests.rs", 787, "Char", "'/'", "view.handle_key(KeyCode::Char('/').into(), &cells).unwrap();");
  ("src/transcript_view/layout_tests.rs", 790, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells).unwrap();");
  ("src/transcript_view/layout_tests.rs", 795, "Char", "'q'", "view.handle_key(KeyCode::Char('q').into(), &cells).unwrap();");
  ("src/transcript_view/mutations_tests.rs", 410, "Right", "", "view.selection_key(&cells, crossterm::event::KeyCode::Right);");
  ("src/transcript_view/prompt_header_tests.rs", 194, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/transcript_view/prompt_header_tests.rs", 232, "Up", "", "view.handle_key(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE), &cells),");
  ("src/transcript_view/search.rs", 199, "Esc", "", "(KeyCode::Esc, _) if self.search.is_reading() => self.jump_to_latest(),");
  ("src/transcript_view/search.rs", 200, "Esc", "", "(KeyCode::Esc, _) | (KeyCode::Char('c'), KeyModifiers::CONTROL) => {");
  ("src/transcript_view/search.rs", 200, "Char", "'c'", "(KeyCode::Esc, _) | (KeyCode::Char('c'), KeyModifiers::CONTROL) => {");
  ("src/transcript_view/search.rs", 205, "Enter", "", "(KeyCode::Enter, _) if self.search.is_reading() => {");
  ("src/transcript_view/search.rs", 208, "Enter", "", "(KeyCode::Enter, KeyModifiers::NONE) => {");
  ("src/transcript_view/search.rs", 229, "Char", "'n'", "(KeyCode::Char('n'), KeyModifiers::CONTROL) => {");
  ("src/transcript_view/search.rs", 232, "Char", "'p'", "(KeyCode::Char('p'), KeyModifiers::CONTROL) => {");
  ("src/transcript_view/search.rs", 235, "PageUp", "", "(KeyCode::PageUp | KeyCode::PageDown, KeyModifiers::NONE) => return false,");
  ("src/transcript_view/search.rs", 235, "PageDown", "", "(KeyCode::PageUp | KeyCode::PageDown, KeyModifiers::NONE) => return false,");
  ("src/transcript_view/search_footer.rs", 51, "Char", "'p'", "let previous = crate::key_hint::ctrl(crossterm::event::KeyCode::Char('p')).display_label();");
  ("src/transcript_view/search_footer.rs", 52, "Char", "'n'", "let next = crate::key_hint::ctrl(crossterm::event::KeyCode::Char('n')).display_label();");
  ("src/transcript_view/search_tests.rs", 84, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 94, "Char", "'p'", "KeyCode::Char('p'),");
  ("src/transcript_view/search_tests.rs", 112, "Char", "'c'", "view.handle_key(KeyCode::Char('c').into(), &cells),");
  ("src/transcript_view/search_tests.rs", 115, "Char", "'s'", "view.handle_key(KeyCode::Char('s').into(), &cells);");
  ("src/transcript_view/search_tests.rs", 132, "Enter", "", "raw.handle_key(KeyCode::Enter.into(), &earlier);");
  ("src/transcript_view/search_tests.rs", 149, "Char", "'/'", "view.handle_key(KeyCode::Char('/').into(), &cells);");
  ("src/transcript_view/search_tests.rs", 152, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 156, "Char", "key", "KeyCode::Char(key),");
  ("src/transcript_view/search_tests.rs", 163, "Char", "'c'", "matches!(view.handle_key(KeyCode::Char('c').into(), &cells), Some(ViewAction::Copy(text)) if text == expected)");
  ("src/transcript_view/search_tests.rs", 183, "Char", "'c'", "view.handle_key(KeyCode::Char('c').into(), &cells),");
  ("src/transcript_view/search_tests.rs", 186, "Home", "", "view.handle_key(KeyCode::Home.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 188, "Char", "'s'", "view.handle_key(KeyCode::Char('s').into(), &cells);");
  ("src/transcript_view/search_tests.rs", 189, "Char", "'v'", "view.handle_key(KeyCode::Char('v').into(), &cells);");
  ("src/transcript_view/search_tests.rs", 194, "Char", "'c'", "view.handle_key(KeyCode::Char('c').into(), &cells),");
  ("src/transcript_view/search_tests.rs", 197, "Esc", "", "view.handle_key(KeyCode::Esc.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 199, "Char", "'c'", "view.handle_key(KeyCode::Char('c').into(), &cells),");
  ("src/transcript_view/search_tests.rs", 206, "Home", "", "for key in [KeyCode::Home, KeyCode::Char('g')] {");
  ("src/transcript_view/search_tests.rs", 206, "Char", "'g'", "for key in [KeyCode::Home, KeyCode::Char('g')] {");
  ("src/transcript_view/search_tests.rs", 221, "Char", "'c'", "view.handle_key(KeyCode::Char('c').into(), &cells),");
  ("src/transcript_view/search_tests.rs", 229, "Char", "'c'", "view.handle_key(KeyCode::Char('c').into(), &cells),");
  ("src/transcript_view/search_tests.rs", 251, "Char", "key", "view.handle_key(KeyCode::Char(key).into(), &cells);");
  ("src/transcript_view/search_tests.rs", 254, "Char", "motion", "let Some(ViewAction::Copy(text)) = view.handle_key(KeyCode::Char(motion).into(), &cells)");
  ("src/transcript_view/search_tests.rs", 270, "Char", "'s'", "view.handle_key(KeyCode::Char('s').into(), &cells);");
  ("src/transcript_view/search_tests.rs", 271, "Char", "'y'", "view.handle_key(KeyCode::Char('y').into(), &cells);");
  ("src/transcript_view/search_tests.rs", 276, "Esc", "", "view.handle_key(KeyCode::Esc.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 283, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells),");
  ("src/transcript_view/search_tests.rs", 315, "Char", "'c'", "view.handle_key(KeyCode::Char('c').into(), &cells),");
  ("src/transcript_view/search_tests.rs", 353, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 402, "Char", "'p'", "KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 410, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 456, "Char", "'n'", "let next = KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL);");
  ("src/transcript_view/search_tests.rs", 485, "PageDown", "", "view.handle_key(KeyCode::PageDown.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 490, "PageUp", "", "view.handle_key(KeyCode::PageUp.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 495, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 509, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells),");
  ("src/transcript_view/search_tests.rs", 517, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 519, "Char", "'p'", "KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 524, "Esc", "", "view.handle_key(KeyCode::Esc.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 576, "Char", "'p'", "KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 586, "Esc", "", "view.handle_key(KeyCode::Esc.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 590, "Char", "'\\u{e}'", "KeyEvent::new(KeyCode::Char('\\u{e}'), KeyModifiers::NONE),");
  ("src/transcript_view/search_tests.rs", 597, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 626, "PageUp", "", "view.handle_key(KeyCode::PageUp.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 630, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 670, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 674, "Char", "key", "KeyEvent::new(KeyCode::Char(key), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 700, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 711, "Char", "key", "KeyEvent::new(KeyCode::Char(key), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 721, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 727, "Char", "'p'", "KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 750, "PageUp", "", "view.handle_key(KeyCode::PageUp.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 752, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 753, "PageUp", "", "view.handle_key(KeyCode::PageUp.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 776, "PageDown", "", "view.handle_key(KeyCode::PageDown.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 995, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE),");
  ("src/transcript_view/search_tests.rs", 999, "Backspace", "", "KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE),");
  ("src/transcript_view/search_tests.rs", 1028, "Char", "'p'", "KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1038, "Char", "'p'", "KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1066, "Char", "character", "KeyEvent::new(KeyCode::Char(character), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1098, "Char", "'p'", "KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1122, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1147, "Enter", "", "view.handle_search_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/search_tests.rs", 1162, "Enter", "", "KeyCode::Enter.into(),");
  ("src/transcript_view/search_tests.rs", 1163, "Char", "'p'", "KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1188, "Enter", "", "view.handle_search_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/search_tests.rs", 1192, "Enter", "", "view.handle_search_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/search_tests.rs", 1197, "Enter", "", "view.handle_search_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/search_tests.rs", 1315, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &parked);");
  ("src/transcript_view/search_tests.rs", 1323, "Char", "'p'", "KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1365, "Char", "'p'", "KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1374, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1389, "Left", "", "view.handle_search_key(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/search_tests.rs", 1391, "Esc", "", "view.handle_key(KeyCode::Esc.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 1419, "Char", "character", "KeyEvent::new(KeyCode::Char(character), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1470, "F", "4", "view.handle_key(KeyCode::F(4).into(), &cells);");
  ("src/transcript_view/search_tests.rs", 1471, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 1478, "Char", "'p'", "Some(KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL)),");
  ("src/transcript_view/search_tests.rs", 1482, "Char", "'n'", "Some(KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL)),");
  ("src/transcript_view/search_tests.rs", 1508, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 1510, "F", "4", "view.handle_key(KeyCode::F(4).into(), &cells);");
  ("src/transcript_view/search_tests.rs", 1511, "Home", "", "view.handle_key(KeyCode::Home.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 1531, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 1532, "Esc", "", "view.handle_key(KeyCode::Esc.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 1540, "F", "4", "view.handle_key(KeyCode::F(4).into(), &cells);");
  ("src/transcript_view/search_tests.rs", 1541, "End", "", "view.handle_key(KeyCode::End.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 1542, "Up", "", "view.handle_key(KeyCode::Up.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 1551, "Right", "", "(KeyCode::Right, true),");
  ("src/transcript_view/search_tests.rs", 1552, "Left", "", "(KeyCode::Left, false),");
  ("src/transcript_view/search_tests.rs", 1553, "Right", "", "(KeyCode::Right, true),");
  ("src/transcript_view/search_tests.rs", 1554, "Left", "", "(KeyCode::Left, false),");
  ("src/transcript_view/search_tests.rs", 1606, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view/search_tests.rs", 1622, "Char", "'p'", "KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1633, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1700, "Char", "'p'", "KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1709, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1760, "Char", "'t'", "KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1766, "Enter", "", "view.handle_search_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/search_tests.rs", 1772, "Esc", "", "view.handle_search_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/search_tests.rs", 1822, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1863, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1868, "Char", "'p'", "KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1874, "Char", "'u'", "KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1938, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1956, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1966, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1976, "Char", "'p'", "KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 1991, "Char", "'u'", "KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 2002, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 2022, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 2072, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 2078, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 2126, "Char", "'F'", "KeyEvent::new(KeyCode::Char('F'), KeyModifiers::NONE),");
  ("src/transcript_view/search_tests.rs", 2142, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 2158, "Left", "", "view.handle_search_key(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE), &[]);");
  ("src/transcript_view/search_tests.rs", 2166, "Char", "'c'", "view.handle_search_key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE), &[]);");
  ("src/transcript_view/search_tests.rs", 2172, "Delete", "", "view.handle_search_key(KeyEvent::new(KeyCode::Delete, KeyModifiers::NONE), &[]);");
  ("src/transcript_view/search_tests.rs", 2182, "Home", "", "view.handle_search_key(KeyEvent::new(KeyCode::Home, KeyModifiers::NONE), &[]);");
  ("src/transcript_view/search_tests.rs", 2208, "Char", "' '", "KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 2211, "Right", "", "view.handle_key(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/search_tests.rs", 2214, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/transcript_view/search_tests.rs", 2221, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE),");
  ("src/transcript_view/select_mode/blocks.rs", 87, "Tab", "", "let backtab = crate::key_hint::shift(KeyCode::Tab).display_label();");
  ("src/transcript_view/select_mode/blocks.rs", 201, "Up", "", "(KeyCode::Up, KeyModifiers::ALT) | (KeyCode::Tab, KeyModifiers::NONE) => true,");
  ("src/transcript_view/select_mode/blocks.rs", 201, "Tab", "", "(KeyCode::Up, KeyModifiers::ALT) | (KeyCode::Tab, KeyModifiers::NONE) => true,");
  ("src/transcript_view/select_mode/blocks.rs", 202, "Down", "", "(KeyCode::Down, KeyModifiers::ALT) | (KeyCode::BackTab, KeyModifiers::NONE) => false,");
  ("src/transcript_view/select_mode/blocks.rs", 202, "BackTab", "", "(KeyCode::Down, KeyModifiers::ALT) | (KeyCode::BackTab, KeyModifiers::NONE) => false,");
  ("src/transcript_view/select_mode/blocks.rs", 311, "Left", "", "CursorMotion::Character(KeyCode::Left) => siblings.rfind(|(id, _)| *id < block.active),");
  ("src/transcript_view/select_mode/blocks.rs", 312, "Right", "", "CursorMotion::Character(KeyCode::Right) => siblings.find(|(id, _)| *id > block.active),");
  ("src/transcript_view/select_mode/motion.rs", 129, "Left", "", "KeyCode::Left if offset > 0 => selectable_graphemes(&layout.text()[..offset])");
  ("src/transcript_view/select_mode/motion.rs", 132, "Right", "", "KeyCode::Right if offset < layout.text().len() => {");
  ("src/transcript_view/select_mode/motion.rs", 150, "Left", "", "KeyCode::Left => index.checked_sub(1)?,");
  ("src/transcript_view/select_mode/motion.rs", 151, "Right", "", "KeyCode::Right => index + 1,");
  ("src/transcript_view/select_mode/motion.rs", 156, "Left", "", "KeyCode::Left => selectable_graphemes(next.text())");
  ("src/transcript_view/select_mode/motion.rs", 159, "Right", "", "KeyCode::Right => selectable_graphemes(next.text())");
  ("src/transcript_view/select_mode/motion.rs", 182, "Up", "", "let code = if rows < 0 { KeyCode::Up } else { KeyCode::Down };");
  ("src/transcript_view/select_mode/motion.rs", 182, "Down", "", "let code = if rows < 0 { KeyCode::Up } else { KeyCode::Down };");
  ("src/transcript_view/select_mode/motion.rs", 281, "Left", "", "(first, KeyCode::Left)");
  ("src/transcript_view/select_mode/motion.rs", 288, "Right", "", "(after, KeyCode::Right)");
  ("src/transcript_view/select_mode/motion.rs", 471, "Left", "", "self.move_select_character(cells, anchor, KeyCode::Left)");
  ("src/transcript_view/select_mode/table.rs", 200, "Left", "", "CursorMotion::Character(KeyCode::Left) => {");
  ("src/transcript_view/select_mode/table.rs", 203, "Right", "", "CursorMotion::Character(KeyCode::Right) => {");
  ("src/transcript_view/select_mode/table.rs", 279, "Left", "", "CursorMotion::Character(KeyCode::Left) => column.checked_sub(1).map(|col| (row, col)),");
  ("src/transcript_view/select_mode/table.rs", 280, "Right", "", "CursorMotion::Character(KeyCode::Right) => Some((row, column + 1)),");
  ("src/transcript_view/select_mode/yank.rs", 9, "Char", "'Y'", "KeyCode::Char('Y').into(),");
  ("src/transcript_view/select_mode/yank.rs", 68, "Left", "", "CursorMotion::Character(code @ (KeyCode::Left | KeyCode::Right)) => {");
  ("src/transcript_view/select_mode/yank.rs", 68, "Right", "", "CursorMotion::Character(code @ (KeyCode::Left | KeyCode::Right)) => {");
  ("src/transcript_view/select_mode/yank.rs", 73, "Left", "", "if code == KeyCode::Left {");
  ("src/transcript_view/select_mode/yank.rs", 76, "Right", "", "for _ in usize::from(code == KeyCode::Right)..count {");
  ("src/transcript_view/select_mode.rs", 283, "Char", "'y'", "let yank = code == KeyCode::Char('y') && modifiers == KeyModifiers::NONE;");
  ("src/transcript_view/select_mode.rs", 290, "Char", "'1'..='9'", "let bound_digit = matches!(code, KeyCode::Char('1'..='9'))");
  ("src/transcript_view/select_mode.rs", 310, "Esc", "", "if code == KeyCode::Esc && modifiers.is_empty() && (pending.is_some() || count.active()) {");
  ("src/transcript_view/select_mode.rs", 321, "Char", "'y'", "&& code == KeyCode::Char('y')");
  ("src/transcript_view/select_mode.rs", 357, "Enter", "", "|| (pressed && code == KeyCode::Enter && modifiers == KeyModifiers::NONE)");
  ("src/transcript_view/select_mode.rs", 360, "Enter", "", "if code == KeyCode::Enter {");
  ("src/transcript_view/select_mode.rs", 372, "Enter", "", "return Some(if code == KeyCode::Enter {");
  ("src/transcript_view/select_mode.rs", 378, "Esc", "", "if pressed && code == KeyCode::Esc && modifiers == KeyModifiers::NONE {");
  ("src/transcript_view/select_mode.rs", 385, "Char", "'q'", "if pressed && code == KeyCode::Char('q') && modifiers == KeyModifiers::NONE {");
  ("src/transcript_view/select_mode.rs", 388, "Char", "'/'", "if pressed && code == KeyCode::Char('/') && modifiers == KeyModifiers::NONE {");
  ("src/transcript_view/select_mode.rs", 393, "Char", "'v'", "&& matches!(code, KeyCode::Char('v') | KeyCode::Char(' '))");
  ("src/transcript_view/select_mode.rs", 393, "Char", "' '", "&& matches!(code, KeyCode::Char('v') | KeyCode::Char(' '))");
  ("src/transcript_view/select_mode.rs", 396, "Char", "'v'", "if self.table_mark().is_some() && code == KeyCode::Char('v') {");
  ("src/transcript_view/select_mode.rs", 403, "Char", "'v'", "if pressed && code == KeyCode::Char('v') && modifiers == KeyModifiers::SHIFT {");
  ("src/transcript_view/select_mode.rs", 416, "Char", "'o'", "if pressed && code == KeyCode::Char('o') && modifiers == KeyModifiers::NONE {");
  ("src/transcript_view/select_mode.rs", 420, "Char", "'n'", "if code == KeyCode::Char('n')");
  ("src/transcript_view/select_mode.rs", 430, "Left", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down");
  ("src/transcript_view/select_mode.rs", 430, "Right", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down");
  ("src/transcript_view/select_mode.rs", 430, "Up", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down");
  ("src/transcript_view/select_mode.rs", 430, "Down", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down");
  ("src/transcript_view/select_mode.rs", 437, "Left", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down,");
  ("src/transcript_view/select_mode.rs", 437, "Right", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down,");
  ("src/transcript_view/select_mode.rs", 437, "Up", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down,");
  ("src/transcript_view/select_mode.rs", 437, "Down", "", "KeyCode::Left | KeyCode::Right | KeyCode::Up | KeyCode::Down,");
  ("src/transcript_view/select_mode.rs", 440, "Up", "", "if matches!(code, KeyCode::Up | KeyCode::Down) {");
  ("src/transcript_view/select_mode.rs", 440, "Down", "", "if matches!(code, KeyCode::Up | KeyCode::Down) {");
  ("src/transcript_view/select_mode.rs", 441, "Up", "", "CursorMotion::Rows(if code == KeyCode::Up { -1 } else { 1 })");
  ("src/transcript_view/select_mode.rs", 448, "Char", "'h'", "(KeyCode::Char('h'), KeyModifiers::NONE) => CursorMotion::Character(KeyCode::Left),");
  ("src/transcript_view/select_mode.rs", 448, "Left", "", "(KeyCode::Char('h'), KeyModifiers::NONE) => CursorMotion::Character(KeyCode::Left),");
  ("src/transcript_view/select_mode.rs", 449, "Char", "'l'", "(KeyCode::Char('l'), KeyModifiers::NONE) => CursorMotion::Character(KeyCode::Right),");
  ("src/transcript_view/select_mode.rs", 449, "Right", "", "(KeyCode::Char('l'), KeyModifiers::NONE) => CursorMotion::Character(KeyCode::Right),");
  ("src/transcript_view/select_mode.rs", 450, "Char", "'k'", "(KeyCode::Char('k'), KeyModifiers::NONE) => CursorMotion::Rows(-1),");
  ("src/transcript_view/select_mode.rs", 451, "Char", "'j'", "(KeyCode::Char('j'), KeyModifiers::NONE) => CursorMotion::Rows(1),");
  ("src/transcript_view/select_mode.rs", 452, "Char", "'w'", "(KeyCode::Char('w'), KeyModifiers::NONE) => CursorMotion::WordForward,");
  ("src/transcript_view/select_mode.rs", 453, "Char", "'b'", "(KeyCode::Char('b'), KeyModifiers::NONE) => CursorMotion::WordBackward,");
  ("src/transcript_view/select_mode.rs", 454, "Char", "'e'", "(KeyCode::Char('e'), KeyModifiers::NONE) => CursorMotion::WordEnd,");
  ("src/transcript_view/select_mode.rs", 455, "Home", "", "(KeyCode::Home | KeyCode::Char('0'), KeyModifiers::NONE) => CursorMotion::LineStart,");
  ("src/transcript_view/select_mode.rs", 455, "Char", "'0'", "(KeyCode::Home | KeyCode::Char('0'), KeyModifiers::NONE) => CursorMotion::LineStart,");
  ("src/transcript_view/select_mode.rs", 456, "End", "", "(KeyCode::End, KeyModifiers::NONE)");
  ("src/transcript_view/select_mode.rs", 457, "Char", "'$'", "| (KeyCode::Char('$'), KeyModifiers::NONE | KeyModifiers::SHIFT) => {");
  ("src/transcript_view/select_mode.rs", 460, "PageUp", "", "(KeyCode::PageUp, KeyModifiers::NONE) | (KeyCode::Char('b'), KeyModifiers::CONTROL) => {");
  ("src/transcript_view/select_mode.rs", 460, "Char", "'b'", "(KeyCode::PageUp, KeyModifiers::NONE) | (KeyCode::Char('b'), KeyModifiers::CONTROL) => {");
  ("src/transcript_view/select_mode.rs", 466, "PageDown", "", "(KeyCode::PageDown, KeyModifiers::NONE)");
  ("src/transcript_view/select_mode.rs", 467, "Char", "'f'", "| (KeyCode::Char('f'), KeyModifiers::CONTROL) => CursorMotion::Rows(");
  ("src/transcript_view/select_mode.rs", 470, "Char", "'u'", "(KeyCode::Char('u'), KeyModifiers::CONTROL) => CursorMotion::Rows(");
  ("src/transcript_view/select_mode.rs", 473, "Char", "'d'", "(KeyCode::Char('d'), KeyModifiers::CONTROL) => CursorMotion::Rows(");
  ("src/transcript_view/select_mode.rs", 476, "Char", "'g'", "(KeyCode::Char('g'), KeyModifiers::NONE) | (KeyCode::Home, KeyModifiers::CONTROL) => {");
  ("src/transcript_view/select_mode.rs", 476, "Home", "", "(KeyCode::Char('g'), KeyModifiers::NONE) | (KeyCode::Home, KeyModifiers::CONTROL) => {");
  ("src/transcript_view/select_mode.rs", 479, "Char", "'g'", "(KeyCode::Char('g'), KeyModifiers::SHIFT) => CursorMotion::End,");
  ("src/transcript_view/select_mode.rs", 480, "End", "", "(KeyCode::End, KeyModifiers::CONTROL) => CursorMotion::End,");
  ("src/transcript_view/select_mode_tests.rs", 50, "Char", "'g'", "press(&mut view, &cells, KeyCode::Char('g'));");
  ("src/transcript_view/select_mode_tests.rs", 52, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells),");
  ("src/transcript_view/select_mode_tests.rs", 68, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 78, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 99, "Left", "", "press(&mut view, &cells, KeyCode::Left);");
  ("src/transcript_view/select_mode_tests.rs", 100, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 103, "Esc", "", "press(&mut view, &cells, KeyCode::Esc);");
  ("src/transcript_view/select_mode_tests.rs", 104, "Right", "", "press(&mut view, &cells, KeyCode::Right);");
  ("src/transcript_view/select_mode_tests.rs", 105, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 122, "Right", "", "press(&mut view, &cells, KeyCode::Right);");
  ("src/transcript_view/select_mode_tests.rs", 123, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 131, "Left", "", "press(&mut view, &cells, KeyCode::Left);");
  ("src/transcript_view/select_mode_tests.rs", 132, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 134, "Esc", "", "press(&mut view, &cells, KeyCode::Esc);");
  ("src/transcript_view/select_mode_tests.rs", 135, "Char", "'y'", "press(&mut view, &cells, KeyCode::Char('y'));");
  ("src/transcript_view/select_mode_tests.rs", 136, "Char", "'w'", "let Some(ViewAction::Copy(text)) = view.handle_key(KeyCode::Char('w').into(), &cells) else {");
  ("src/transcript_view/select_mode_tests.rs", 168, "Char", "'o'", "press(&mut view, &cells, KeyCode::Char('o'));");
  ("src/transcript_view/select_mode_tests.rs", 170, "Char", "'l'", "press(&mut view, &cells, KeyCode::Char('l'));");
  ("src/transcript_view/select_mode_tests.rs", 187, "Char", "'h'", "press(&mut view, &cells, KeyCode::Char('h'));");
  ("src/transcript_view/select_mode_tests.rs", 189, "Char", "'h'", "press(&mut view, &cells, KeyCode::Char('h'));");
  ("src/transcript_view/select_mode_tests.rs", 222, "Char", "key", "press(&mut view, &cells, KeyCode::Char(key));");
  ("src/transcript_view/select_mode_tests.rs", 236, "Right", "", "press(&mut view, &cells, KeyCode::Right);");
  ("src/transcript_view/select_mode_tests.rs", 238, "Up", "", "press(&mut view, &cells, KeyCode::Up);");
  ("src/transcript_view/select_mode_tests.rs", 239, "Up", "", "press(&mut view, &cells, KeyCode::Up);");
  ("src/transcript_view/select_mode_tests.rs", 240, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 251, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells),");
  ("src/transcript_view/select_mode_tests.rs", 256, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 259, "Char", "'v'", "KeyEvent::new_with_kind(KeyCode::Char('v'), KeyModifiers::NONE, KeyEventKind::Repeat,),");
  ("src/transcript_view/select_mode_tests.rs", 265, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells),");
  ("src/transcript_view/select_mode_tests.rs", 276, "Char", "'g'", "press(&mut view, &cells, KeyCode::Char('g'));");
  ("src/transcript_view/select_mode_tests.rs", 277, "Char", "'j'", "press(&mut view, &cells, KeyCode::Char('j'));");
  ("src/transcript_view/select_mode_tests.rs", 279, "Char", "'w'", "press(&mut view, &cells, KeyCode::Char('w'));");
  ("src/transcript_view/select_mode_tests.rs", 280, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 281, "Char", "'e'", "press(&mut view, &cells, KeyCode::Char('e'));");
  ("src/transcript_view/select_mode_tests.rs", 292, "Char", "'g'", "press(&mut view, &cells, KeyCode::Char('g'));");
  ("src/transcript_view/select_mode_tests.rs", 293, "Char", "'j'", "press(&mut view, &cells, KeyCode::Char('j'));");
  ("src/transcript_view/select_mode_tests.rs", 294, "Char", "'j'", "press(&mut view, &cells, KeyCode::Char('j'));");
  ("src/transcript_view/select_mode_tests.rs", 295, "Char", "'V'", "press(&mut view, &cells, KeyCode::Char('V'));");
  ("src/transcript_view/select_mode_tests.rs", 296, "Char", "'k'", "press(&mut view, &cells, KeyCode::Char('k'));");
  ("src/transcript_view/select_mode_tests.rs", 300, "Char", "'Y'", "view.handle_key(KeyCode::Char('Y').into(), &cells),");
  ("src/transcript_view/select_mode_tests.rs", 313, "Char", "'Y'", "(\"gjwvww\", KeyCode::Char('Y').into()),");
  ("src/transcript_view/select_mode_tests.rs", 316, "Char", "'y'", "KeyEvent::new(KeyCode::Char('y'), KeyModifiers::SHIFT),");
  ("src/transcript_view/select_mode_tests.rs", 323, "Char", "key", "press(&mut view, &cells, KeyCode::Char(key));");
  ("src/transcript_view/select_mode_tests.rs", 344, "Char", "'2'", "press(&mut view, &updated, KeyCode::Char('2'));");
  ("src/transcript_view/select_mode_tests.rs", 356, "Char", "'l'", "press(&mut view, &updated, KeyCode::Char('l'));");
  ("src/transcript_view/select_mode_tests.rs", 357, "Char", "'v'", "press(&mut view, &updated, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 404, "Char", "key", "press(&mut view, &cells, KeyCode::Char(key));");
  ("src/transcript_view/select_mode_tests.rs", 406, "Char", "last", "let Some(ViewAction::Copy(text)) = view.handle_key(KeyCode::Char(last).into(), &cells)");
  ("src/transcript_view/select_mode_tests.rs", 435, "Char", "'y'", "press(&mut view, &cells, KeyCode::Char('y'));");
  ("src/transcript_view/select_mode_tests.rs", 436, "Char", "motion", "let Some(ViewAction::Copy(text)) = view.handle_key(KeyCode::Char(motion).into(), &cells)");
  ("src/transcript_view/select_mode_tests.rs", 448, "Char", "'j'", "press(&mut view, &cells, KeyCode::Char('j'));");
  ("src/transcript_view/select_mode_tests.rs", 450, "Char", "key", "press(&mut view, &cells, KeyCode::Char(key));");
  ("src/transcript_view/select_mode_tests.rs", 453, "Char", "'y'", "view.handle_key(KeyCode::Char('y').into(), &cells),");
  ("src/transcript_view/select_mode_tests.rs", 468, "Char", "'Y'", "press(&mut view, &cells, KeyCode::Char('Y'));");
  ("src/transcript_view/select_mode_tests.rs", 479, "Char", "key", "press(&mut view, &cells, KeyCode::Char(key));");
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
   Codex_history_cell_variants.  non_empty_exec_snippet
   tested blankness with OCaml String.trim where
   history_cell/approvals.rs lines 20-23 test is_empty
   only, so a whitespace-only command snippet was
   dropped instead of shown.  user_has_visible_content
   and normalize_whitespace_lines trimmed with OCaml
   String.trim (ASCII whitespace only) where
   history_cell/messages.rs has_visible_content (lines
   162-168) and the trailing-line span test (line 357)
   use Rust str::trim (Unicode White_Space, via
   Codex_markdown_table_render.trim_whitespace), so an
   NBSP-only user message counted as visible and an
   ideographic-space-only line was not normalised.
   Negative probes below pin each, including an
   NBSP-padded real message staying visible and a
   padded real line surviving normalisation. *)
let history_cell_trim_pin =
  let module H = Codex_history_cell_variants in
  let nbsp = "\194\160" in
  let ideo = "\227\128\128" in
  let cell message image_count =
    { H.message;
      H.image_count;
      H.local_image_paths = [];
      H.remote_image_urls = [];
      H.kind = H.Typed;
      H.cloud_prompt_id = None }
  in
  (* snippet is shell-escaped (approvals.rs exec_snippet
     via strip_bash_lc_and_escape), so whitespace-only
     arguments appear quoted, still Some *)
  H.non_empty_exec_snippet [ nbsp ] = Some ("'" ^ nbsp ^ "'")
  && H.non_empty_exec_snippet [ " " ] = Some "' '"
  && H.non_empty_exec_snippet [] = None
  && H.non_empty_exec_snippet [ "" ] = Some "''"
  && not (H.user_has_visible_content (cell nbsp 0))
  && not (H.user_has_visible_content (cell ideo 0))
  && H.user_has_visible_content (cell (nbsp ^ "hi" ^ ideo) 0)
  && H.user_has_visible_content (cell nbsp 1)
  && H.normalize_whitespace_lines
       [ nbsp; ideo ^ "x" ^ nbsp; "  " ]
     = [ ""; ideo ^ "x" ^ nbsp; "" ]

let key_code_oss_selection_transcript_select_mode_pin =
  List.length embodied_entries = 700
  && count_variant "Char" = 349
  && count_variant "Enter" = 101
  && count_variant "Esc" = 41
  && count_variant "Up" = 39
  && count_variant "Right" = 29
  && count_variant "Left" = 25
  && count_variant "Down" = 22
  && count_variant "Home" = 18
  && count_variant "End" = 17
  && count_variant "PageUp" = 15
  && count_variant "PageDown" = 13
  && count_variant "F" = 11
  && count_variant "Tab" = 10
  && count_variant "Backspace" = 4
  && count_variant "BackTab" = 3
  && count_variant "Delete" = 2
  && count_variant "Insert" = 1
  && List.length distinct_files = 46
  && (match embodied_entries with
      | (path, line, variant, arg, _) :: _ ->
          path = "src/oss_selection.rs"
          && line = 87 && variant = "Char" && arg = "'h'"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, variant, arg, _ ->
          path = "src/transcript_view/select_mode_tests.rs"
          && line = 479 && variant = "Char" && arg = "key"
      | exception _ -> false)
  && count_category K.Character_key = 349
  && count_category K.Confirm_key = 101
  && count_category K.Cancel_key = 41
  && count_category K.Navigation_key = 178
  && count_category K.Editing_key = 7
  && count_category K.Focus_key = 13
  && count_category K.Function_key = 11
  && count_category K.Modifier_key = 0
  && count_category K.System_key = 0
  && count_category K.Placeholder_key = 0
  && List.for_all
       (fun (_, _, variant, arg, _) ->
         match K.category_of_variant variant with
         | K.Unknown_variant _ -> false
         | _ -> K.code_of_occurrence variant arg <> None)
       embodied_entries
  && history_cell_trim_pin
