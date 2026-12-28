(* Key-code occurrence semantics surface: fourth embodied
   chunk of the key-event branch census opened in round
   fifty-eight.  Upstream codex-rs/tui at 52baeae; census
   definition in codex_key_code_census_registry (every
   named-variant KeyCode occurrence, path-component order,
   then line, then column; 7,416 in 399 files).  This
   chunk embodies occurrences 2,101..2,800
   (src/app/tests.rs:4425 KeyCode::Char('-') ..
   src/bottom_pane/chat_composer/slash_input.rs:843
   KeyCode::Tab; Char 278, Enter 102, Esc 67, Tab 64,
   Down 31, Left 30, Up 30, F 25, Backspace 18, Right 17,
   End 8, Insert 6, PageDown 6, Null 5, Delete 5,
   PageUp 3, Home 2, BackTab 2, Modifier 1) across 41
   files, each entry carrying source, line, variant,
   parenthesised argument and trimmed source line.
   Category classification and the Codex_key.code
   mapping are reused from the round fifty-eight surface.
   ococ overlap: tui_notty / tui_input key mapping
   registered only, no replacement. *)

module K = Codex_key_code_activation_to_dots_reader_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/app/tests.rs", 4425, "Char", "'-'", ".map(|kind| KeyEvent::new_with_kind(KeyCode::Char('-'), KeyModifiers::NONE, kind));");
  ("src/app/tests.rs", 4426, "Char", "'c'", "let main = KeyEvent::from(KeyCode::Char('c'));");
  ("src/app/tests.rs", 4427, "Char", "'s'", "let side = KeyEvent::from(KeyCode::Char('s'));");
  ("src/app/tests.rs", 4506, "Char", "'t'", "keys!(leader, KeyCode::Char('t').into());");
  ("src/app/tests.rs", 4519, "Enter", "", "keys!(KeyCode::Enter.into());");
  ("src/app/tests.rs", 4523, "Enter", "", "keys!(KeyCode::Enter.into());");
  ("src/app/tests.rs", 4542, "Char", "'o'", "let only = KeyEvent::from(KeyCode::Char('o'));");
  ("src/app/tests.rs", 4544, "Char", "'o'", "KeyEvent::new_with_kind(KeyCode::Char('o'), KeyModifiers::NONE, KeyEventKind::Repeat);");
  ("src/app/tests.rs", 4552, "Backspace", "", "keys!(KeyCode::Backspace.into());");
  ("src/app/tests.rs", 4565, "F", "12", "KeyCode::F(12).into()");
  ("src/app/tests.rs", 4580, "Left", "", "for completion in [main, KeyCode::Left.into(), KeyCode::Char('o').into()] {");
  ("src/app/tests.rs", 4580, "Char", "'o'", "for completion in [main, KeyCode::Left.into(), KeyCode::Char('o').into()] {");
  ("src/app/tests.rs", 4640, "Left", "", "keys!(KeyCode::Left.into());");
  ("src/app/tests.rs", 4643, "Right", "", "keys!(prefix, KeyCode::Right.into());");
  ("src/app/tests.rs", 4709, "F", "12", "let prefix = KeyCode::F(12).into();");
  ("src/app/tests.rs", 4734, "Right", "", "for completion in [side, KeyCode::Right.into()] {");
  ("src/app/tests.rs", 4756, "Char", "'v'", "keys!(KeyCode::Char('v').into(), KeyCode::Right.into());");
  ("src/app/tests.rs", 4756, "Right", "", "keys!(KeyCode::Char('v').into(), KeyCode::Right.into());");
  ("src/app/tests.rs", 4759, "Right", "", "keys!(prefix, KeyCode::Right.into());");
  ("src/app/tests.rs", 4762, "Char", "'h'", "keys!(prefix, KeyCode::Char('h').into());");
  ("src/app/tests.rs", 4767, "Char", "'v'", "keys!(KeyCode::Char('v').into(), KeyCode::Right.into());");
  ("src/app/tests.rs", 4767, "Right", "", "keys!(KeyCode::Char('v').into(), KeyCode::Right.into());");
  ("src/app/tests.rs", 4770, "Left", "", "keys!(prefix, KeyCode::Left.into());");
  ("src/app/tests.rs", 4773, "Char", "'l'", "keys!(prefix, KeyCode::Char('l').into());");
  ("src/app/tests.rs", 4777, "Left", "", "keys!(prefix, KeyCode::Left.into());");
  ("src/app/tests.rs", 4785, "Left", "", "keys!(KeyCode::Left.into());");
  ("src/app/tests.rs", 4787, "Right", "", "keys!(prefix, KeyCode::Right.into());");
  ("src/app/tests.rs", 4788, "Left", "", "keys!(prefix, KeyCode::Left.into());");
  ("src/app/tests.rs", 4790, "Char", "'x'", "keys!(KeyCode::Char('x').into());");
  ("src/app/tests.rs", 4800, "Right", "", "keys!(prefix, KeyCode::Right.into());");
  ("src/app/tests.rs", 4801, "Left", "", "keys!(prefix, KeyCode::Left.into());");
  ("src/app/tests.rs", 4804, "Char", "'!'", "keys!(KeyCode::Char('!').into(), KeyCode::End.into());");
  ("src/app/tests.rs", 4804, "End", "", "keys!(KeyCode::Char('!').into(), KeyCode::End.into());");
  ("src/app/tests.rs", 4841, "Char", "'x'", "keys!(KeyCode::Char('x').into(), KeyCode::End.into());");
  ("src/app/tests.rs", 4841, "End", "", "keys!(KeyCode::Char('x').into(), KeyCode::End.into());");
  ("src/app/tests.rs", 5001, "Char", "key", "keys!(prefix, KeyCode::Char(key).into());");
  ("src/app/tests.rs", 5005, "Char", "'z'", "let zoom = KeyEvent::from(KeyCode::Char('z'));");
  ("src/app/tests.rs", 5008, "Char", "'o'", "keys!(prefix, zoom, prefix, KeyCode::Char('o').into());");
  ("src/app/tests.rs", 5034, "Char", "'='", "keys!(prefix, KeyCode::Char('=').into());");
  ("src/app/tests.rs", 5042, "Char", "key", "keys!(prefix, KeyCode::Char(key).into());");
  ("src/app/tests.rs", 5076, "Char", "'p'", "keys!(KeyCode::Char('p').into());");
  ("src/app/tests.rs", 5084, "Esc", "", "keys!(KeyCode::Esc.into());");
  ("src/app/tests.rs", 5087, "Char", "'r'", "keys!(prefix, KeyCode::Char('r').into(), KeyCode::Left.into());");
  ("src/app/tests.rs", 5087, "Left", "", "keys!(prefix, KeyCode::Char('r').into(), KeyCode::Left.into());");
  ("src/app/tests.rs", 5102, "Left", "", "keys!(KeyEvent::new(KeyCode::Left, KeyModifiers::SHIFT));");
  ("src/app/tests.rs", 5105, "Esc", "", "keys!(KeyCode::Esc.into());");
  ("src/app/tests.rs", 5118, "Char", "'r'", "KeyCode::Char('r').into(),");
  ("src/app/tests.rs", 5119, "Right", "", "KeyEvent::new(KeyCode::Right, KeyModifiers::SHIFT)");
  ("src/app/tests.rs", 5131, "Char", "'H'", "let upper_h = KeyEvent::from(KeyCode::Char('H'));");
  ("src/app/tests.rs", 5341, "Char", "'k'", "let kill_line = KeyEvent::new(KeyCode::Char('k'), KeyModifiers::CONTROL);");
  ("src/app/tests.rs", 5346, "Esc", "", "keys!(KeyCode::Esc.into(), prefix, side);");
  ("src/app/tests.rs", 5350, "Char", "'t'", "keys!(prefix, KeyCode::Char('t').into());");
  ("src/app/tests.rs", 5353, "Enter", "", "keys!(KeyCode::Enter.into());");
  ("src/app/tests.rs", 5364, "Char", "'v'", "for key in [KeyCode::Char('v'), KeyCode::Right] {");
  ("src/app/tests.rs", 5364, "Right", "", "for key in [KeyCode::Char('v'), KeyCode::Right] {");
  ("src/app/tests.rs", 5368, "Insert", "", "keys!(KeyEvent::new(KeyCode::Insert, KeyModifiers::CONTROL));");
  ("src/app/tests.rs", 5373, "Char", "'t'", "let chooser_key = KeyEvent::from(KeyCode::Char('t'));");
  ("src/app/tests.rs", 5374, "Char", "'k'", "let [up, enter] = [KeyCode::Char('k'), KeyCode::Enter].map(KeyEvent::from);");
  ("src/app/tests.rs", 5374, "Enter", "", "let [up, enter] = [KeyCode::Char('k'), KeyCode::Enter].map(KeyEvent::from);");
  ("src/app/tests.rs", 5379, "Home", "", "keys!(KeyCode::Home.into());");
  ("src/app/tests.rs", 5454, "Enter", "", "keys!(KeyCode::Enter.into());");
  ("src/app/tests.rs", 5550, "Esc", "", "keys!(KeyCode::Esc.into());");
  ("src/app/tests.rs", 5553, "Tab", "", "(KeyCode::Tab, side_thread_id, child_draft.as_str()),");
  ("src/app/tests.rs", 5554, "BackTab", "", "(KeyCode::BackTab, sibling, \"sibling draft\"),");
  ("src/app/tests.rs", 5555, "Down", "", "(KeyCode::Down, side_thread_id, child_draft.as_str()),");
  ("src/app/tests.rs", 5556, "Char", "'k'", "(KeyCode::Char('k'), sibling, \"sibling draft\"),");
  ("src/app/tests.rs", 5557, "Char", "'j'", "(KeyCode::Char('j'), side_thread_id, child_draft.as_str()),");
  ("src/app/tests.rs", 5558, "Up", "", "(KeyCode::Up, sibling, \"sibling draft\"),");
  ("src/app/tests.rs", 5568, "F", "7", "keys!(KeyCode::F(7).into());");
  ("src/app/tests.rs", 5605, "Esc", "", "keys!(KeyCode::Esc.into());");
  ("src/app/tests.rs", 5662, "Char", "'r'", "keys!(prefix, KeyCode::Char('r').into());");
  ("src/app/tests.rs", 5667, "Esc", "", "keys!(KeyCode::Esc.into());");
  ("src/app/tests.rs", 5678, "Char", "'='", "keys!(prefix, chooser_key, prefix, KeyCode::Char('=').into());");
  ("src/app/tests.rs", 5681, "Char", "'r'", "keys!(prefix, KeyCode::Char('r').into(), KeyCode::Left.into());");
  ("src/app/tests.rs", 5681, "Left", "", "keys!(prefix, KeyCode::Char('r').into(), KeyCode::Left.into());");
  ("src/app/tests.rs", 5689, "Esc", "", "keys!(KeyCode::Esc.into());");
  ("src/app/tests.rs", 5745, "Esc", "", "keys!(KeyCode::Esc.into());");
  ("src/app/tests.rs", 5784, "Esc", "", "keys!(KeyCode::Esc.into());");
  ("src/app/tests.rs", 5787, "Char", "'w'", "keys!(prefix, KeyCode::Char('w').into());");
  ("src/app/tests.rs", 5789, "Right", "", "keys!(KeyCode::Right.into(), enter);");
  ("src/app/tests.rs", 5841, "Enter", "", "let enter = KeyEvent::from(KeyCode::Enter);");
  ("src/app/tests.rs", 5859, "Enter", "", "let repeat = KeyEvent::new_with_kind(KeyCode::Enter, KeyModifiers::NONE, KeyEventKind::Repeat);");
  ("src/app/tests.rs", 5863, "Esc", "", "let esc = TuiEvent::Key(KeyCode::Esc.into());");
  ("src/app/tests.rs", 6118, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests.rs", 6179, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests.rs", 6199, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests.rs", 6650, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests.rs", 9057, "Char", "'l'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('l'), KeyModifiers::CONTROL)),");
  ("src/app/tests.rs", 9087, "Char", "'t'", "let ctrl_t = KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL);");
  ("src/app/tests.rs", 9098, "Home", "", "let home = KeyEvent::new(KeyCode::Home, KeyModifiers::CONTROL);");
  ("src/app/tests.rs", 10053, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests.rs", 12790, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests.rs", 13338, "Esc", "", "let esc = crossterm::event::KeyEvent::new(crossterm::event::KeyCode::Esc, KeyModifiers::NONE);");
  ("src/app/tests.rs", 13348, "Char", "'i'", "crossterm::event::KeyCode::Char('i'),");
  ("src/app/tests.rs", 13364, "Esc", "", "let esc = crossterm::event::KeyEvent::new(crossterm::event::KeyCode::Esc, KeyModifiers::NONE);");
  ("src/app/tests.rs", 13375, "Char", "'i'", "crossterm::event::KeyCode::Char('i'),");
  ("src/app/thread_title_tests.rs", 83, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/thread_title_tests.rs", 537, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tui_mode_picker_tests.rs", 19, "Up", "", "let other = if current { KeyCode::Up } else { KeyCode::Down };");
  ("src/app/tui_mode_picker_tests.rs", 19, "Down", "", "let other = if current { KeyCode::Up } else { KeyCode::Down };");
  ("src/app/tui_mode_picker_tests.rs", 28, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tui_mode_picker_tests.rs", 38, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/turn_tips_tests.rs", 165, "Tab", "", ".handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/app/user_verification_tests.rs", 213, "Enter", "", "crossterm::event::KeyCode::Enter,");
  ("src/app/user_verification_tests.rs", 297, "Esc", "", ".handle_key_event(crossterm::event::KeyCode::Esc.into());");
  ("src/app/warning_notice_tests.rs", 89, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/warning_notice_tests.rs", 97, "Char", "'t'", "&TuiEvent::Key(KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL))");
  ("src/app/warnings_tests.rs", 58, "Char", "'E'", "TuiEvent::Key(KeyCode::Char('E').into()),");
  ("src/app/warnings_tests.rs", 69, "Char", "'k'", "TuiEvent::Key(KeyCode::Char('k').into()),");
  ("src/app/warnings_tests.rs", 74, "Char", "'k'", "KeyEvent::new_with_kind(KeyCode::Char('k'), KeyModifiers::NONE, KeyEventKind::Repeat);");
  ("src/app/warnings_tests.rs", 103, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/warnings_tests.rs", 142, "Char", "'c'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL)),");
  ("src/app/warnings_tests.rs", 158, "Esc", "", "let escape = KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE);");
  ("src/app/warnings_tests.rs", 165, "F", "2", "TuiEvent::Key(KeyCode::F(2).into()),");
  ("src/app/warnings_tests.rs", 169, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/warnings_tests.rs", 174, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/warnings_tests.rs", 223, "Char", "'k'", "app.chat_widget.handle_key_event(KeyCode::Char('k').into());");
  ("src/app/warnings_tests.rs", 258, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/warnings_tests.rs", 266, "F", "2", "app.chat_widget.handle_key_event(KeyCode::F(2).into());");
  ("src/app/warnings_tests.rs", 276, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/warnings_tests.rs", 283, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/warnings_tests.rs", 285, "Char", "'k'", "app.chat_widget.handle_key_event(KeyCode::Char('k').into());");
  ("src/app/warnings_tests.rs", 294, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/warnings_tests.rs", 325, "Char", "key", "widget.handle_key_event(KeyEvent::new(KeyCode::Char(key), KeyModifiers::CONTROL));");
  ("src/app/warnings_tests.rs", 348, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL)");
  ("src/app/warnings_tests.rs", 353, "Char", "'c'", ".route_key_chord_event(&mut tui, KeyCode::Char('c').into())");
  ("src/app.rs", 869, "Tab", "", ".owns_interaction_key(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE))))");
  ("src/app.rs", 1013, "Modifier", "_", "matches!(&event, TuiEvent::Key(key) if matches!(key.code, KeyCode::Modifier(_)));");
  ("src/app.rs", 1065, "Esc", "", "&& key.code == KeyCode::Esc");
  ("src/app.rs", 1114, "Char", "'r'", "&& crate::key_hint::ctrl(KeyCode::Char('r')).is_press(*key)");
  ("src/app.rs", 1212, "Char", "character", "&& let KeyCode::Char(character) = key.code");
  ("src/app.rs", 1225, "Char", "'r'", "if crate::key_hint::ctrl(KeyCode::Char('r')).is_press(*key)");
  ("src/app.rs", 1440, "Enter", "", "&& !(self.reconnect.offline && key.code == KeyCode::Enter))");
  ("src/app.rs", 1484, "Esc", "", "&& crate::key_hint::plain(KeyCode::Esc).is_press(*key))");
  ("src/app.rs", 1612, "Null", "", "KeyEvent::new(KeyCode::Null, KeyModifiers::NONE),");
  ("src/app_backtrack/browsing.rs", 81, "Esc", "", "TuiEvent::Key(key) => key.code != KeyCode::Esc && key.kind != KeyEventKind::Release,");
  ("src/app_backtrack/legacy_input.rs", 60, "Esc", "", "if key.code == KeyCode::Esc");
  ("src/app_backtrack/legacy_input.rs", 78, "Esc", "", "&& (key.code == KeyCode::Esc");
  ("src/app_backtrack/legacy_input.rs", 80, "Left", "", "&& matches!(key.code, KeyCode::Left | KeyCode::Right)))");
  ("src/app_backtrack/legacy_input.rs", 80, "Right", "", "&& matches!(key.code, KeyCode::Left | KeyCode::Right)))");
  ("src/app_backtrack/legacy_input.rs", 96, "Esc", "", "code: KeyCode::Esc,");
  ("src/app_backtrack/legacy_input.rs", 203, "Up", "", "KeyCode::Up | KeyCode::Down | KeyCode::Char('h' | 'j' | 'k' | 'l')");
  ("src/app_backtrack/legacy_input.rs", 203, "Down", "", "KeyCode::Up | KeyCode::Down | KeyCode::Char('h' | 'j' | 'k' | 'l')");
  ("src/app_backtrack/legacy_input.rs", 203, "Char", "'h' | 'j' | 'k' | 'l'", "KeyCode::Up | KeyCode::Down | KeyCode::Char('h' | 'j' | 'k' | 'l')");
  ("src/app_backtrack/legacy_input.rs", 214, "Enter", "", "(KeyCode::Enter, KeyEventKind::Press) if self.backtrack.base_id.is_some() => {");
  ("src/app_backtrack/legacy_input.rs", 219, "Esc", "", "(KeyCode::Esc, KeyEventKind::Press) => {");
  ("src/app_backtrack/legacy_input.rs", 223, "Left", "", "code @ (KeyCode::Left | KeyCode::Right | KeyCode::Char('h' | 'l')),");
  ("src/app_backtrack/legacy_input.rs", 223, "Right", "", "code @ (KeyCode::Left | KeyCode::Right | KeyCode::Char('h' | 'l')),");
  ("src/app_backtrack/legacy_input.rs", 223, "Char", "'h' | 'l'", "code @ (KeyCode::Left | KeyCode::Right | KeyCode::Char('h' | 'l')),");
  ("src/app_backtrack/legacy_input.rs", 231, "Left", "", "if matches!(code, KeyCode::Left | KeyCode::Char('h')) {");
  ("src/app_backtrack/legacy_input.rs", 231, "Char", "'h'", "if matches!(code, KeyCode::Left | KeyCode::Char('h')) {");
  ("src/app_backtrack/legacy_input.rs", 238, "Up", "", "code @ (KeyCode::Up | KeyCode::Down | KeyCode::Char('j' | 'k')),");
  ("src/app_backtrack/legacy_input.rs", 238, "Down", "", "code @ (KeyCode::Up | KeyCode::Down | KeyCode::Char('j' | 'k')),");
  ("src/app_backtrack/legacy_input.rs", 238, "Char", "'j' | 'k'", "code @ (KeyCode::Up | KeyCode::Down | KeyCode::Char('j' | 'k')),");
  ("src/app_backtrack/legacy_input.rs", 241, "Up", "", "let rows = if matches!(code, KeyCode::Up | KeyCode::Char('k')) {");
  ("src/app_backtrack/legacy_input.rs", 241, "Char", "'k'", "let rows = if matches!(code, KeyCode::Up | KeyCode::Char('k')) {");
  ("src/app_backtrack/legacy_input.rs", 253, "Esc", "", "(KeyCode::Esc | KeyCode::Enter, KeyEventKind::Repeat) => {}");
  ("src/app_backtrack/legacy_input.rs", 253, "Enter", "", "(KeyCode::Esc | KeyCode::Enter, KeyEventKind::Repeat) => {}");
  ("src/app_backtrack.rs", 523, "Esc", "", "== Some(crate::key_hint::plain(crossterm::event::KeyCode::Esc))");
  ("src/app_backtrack.rs", 849, "Enter", "", "let key = crate::key_hint::KeyBinding::from_event(KeyCode::Enter.into());");
  ("src/app_backtrack.rs", 864, "Enter", "", "KeyCode::Enter,");
  ("src/app_server_session.rs", 6392, "Enter", "", "chat.handle_key_event(crossterm::event::KeyCode::Enter.into());");
  ("src/bottom_pane/actionable_banner.rs", 280, "Esc", "", "|| (key.code == KeyCode::Esc && self.composer.shortcut_overlay_visible())");
  ("src/bottom_pane/actionable_banner.rs", 296, "Esc", "", "if key.code == KeyCode::Esc {");
  ("src/bottom_pane/actionable_banner.rs", 304, "Char", "digit @ '1'..='9'", "(None, KeyCode::Char(digit @ '1'..='9')) => {");
  ("src/bottom_pane/actionable_banner.rs", 307, "Up", "", "(Some(count), KeyCode::Up | KeyCode::Down | KeyCode::Enter) => {");
  ("src/bottom_pane/actionable_banner.rs", 307, "Down", "", "(Some(count), KeyCode::Up | KeyCode::Down | KeyCode::Enter) => {");
  ("src/bottom_pane/actionable_banner.rs", 307, "Enter", "", "(Some(count), KeyCode::Up | KeyCode::Down | KeyCode::Enter) => {");
  ("src/bottom_pane/app_link_view.rs", 702, "Tab", "", "let mut spans = vec![key_hint::plain(KeyCode::Tab).into()];");
  ("src/bottom_pane/app_link_view.rs", 734, "Esc", "", "code: KeyCode::Esc, ..");
  ("src/bottom_pane/app_link_view.rs", 742, "Up", "", "code: KeyCode::Up, ..");
  ("src/bottom_pane/app_link_view.rs", 745, "BackTab", "", "code: KeyCode::BackTab,");
  ("src/bottom_pane/app_link_view.rs", 749, "Char", "'k'", "code: KeyCode::Char('k'),");
  ("src/bottom_pane/app_link_view.rs", 761, "Down", "", "code: KeyCode::Down,");
  ("src/bottom_pane/app_link_view.rs", 765, "Tab", "", "code: KeyCode::Tab, ..");
  ("src/bottom_pane/app_link_view.rs", 768, "Char", "'j'", "code: KeyCode::Char('j'),");
  ("src/bottom_pane/app_link_view.rs", 783, "Char", "c", "code: KeyCode::Char(c),");
  ("src/bottom_pane/app_link_view.rs", 798, "Enter", "", "code: KeyCode::Enter,");
  ("src/bottom_pane/app_link_view.rs", 1210, "Char", "'l'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('l'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/app_link_view.rs", 1212, "Char", "'h'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/app_link_view.rs", 1221, "Char", "'x'", "list_keymap.move_left = vec![key_hint::plain(KeyCode::Char('x'))];");
  ("src/bottom_pane/app_link_view.rs", 1222, "Char", "'z'", "list_keymap.move_right = vec![key_hint::plain(KeyCode::Char('z'))];");
  ("src/bottom_pane/app_link_view.rs", 1241, "Char", "'l'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('l'), KeyModifiers::NONE));");
  ("src/bottom_pane/app_link_view.rs", 1243, "Right", "", "view.handle_key_event(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE));");
  ("src/bottom_pane/app_link_view.rs", 1246, "Char", "'z'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('z'), KeyModifiers::NONE));");
  ("src/bottom_pane/app_link_view.rs", 1248, "Char", "'h'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::NONE));");
  ("src/bottom_pane/app_link_view.rs", 1250, "Left", "", "view.handle_key_event(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE));");
  ("src/bottom_pane/app_link_view.rs", 1253, "Char", "'x'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));");
  ("src/bottom_pane/app_link_view.rs", 1277, "Char", "'2'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/bottom_pane/app_link_view.rs", 1315, "Enter", "", "view.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/app_link_view.rs", 1325, "Enter", "", "view.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/app_link_view.rs", 1464, "Enter", "", "view.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/app_link_view.rs", 1474, "Enter", "", "view.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/app_link_view.rs", 1522, "Char", "'2'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/bottom_pane/app_link_view.rs", 1564, "Char", "'2'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/bottom_pane/app_link_view.rs", 1791, "Enter", "", "view.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay/clipping_tests.rs", 18, "Char", "'g'", "for binding in [Some(key_hint::ctrl(KeyCode::Char('g'))), None] {");
  ("src/bottom_pane/approval_overlay/clipping_tests.rs", 85, "Char", "'g'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('g'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/approval_overlay.rs", 1090, "Esc", "", ".filter(|shortcut| shortcut.parts() != (KeyCode::Esc, KeyModifiers::NONE))");
  ("src/bottom_pane/approval_overlay.rs", 1104, "Char", "'r'", "shortcuts: vec![key_hint::plain(KeyCode::Char('r'))],");
  ("src/bottom_pane/approval_overlay.rs", 1127, "Esc", "", "let mut cancel_shortcuts = vec![key_hint::plain(KeyCode::Esc)];");
  ("src/bottom_pane/approval_overlay.rs", 1322, "Char", "'x'", "prefix: key_hint::ctrl(KeyCode::Char('x')),");
  ("src/bottom_pane/approval_overlay.rs", 1323, "Char", "'y'", "completion: key_hint::plain(KeyCode::Char('y')),");
  ("src/bottom_pane/approval_overlay.rs", 1325, "Char", "'y'", "let single = crate::key_hint::ShortcutHint::Single(key_hint::plain(KeyCode::Char('y')));");
  ("src/bottom_pane/approval_overlay.rs", 1387, "Char", "'q'", "keymap.list.cancel = vec![key_hint::plain(KeyCode::Char('q'))];");
  ("src/bottom_pane/approval_overlay.rs", 1396, "Char", "'q'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 1418, "Char", "'q'", "keymap.list.cancel = vec![key_hint::plain(KeyCode::Char('q'))];");
  ("src/bottom_pane/approval_overlay.rs", 1431, "Char", "'q'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 1454, "Char", "'y'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 1490, "Char", "'d'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 1594, "Char", "'d'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 1675, "Char", "'o'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 1690, "Char", "'x'", "keymap.approval.open_thread = vec![key_hint::plain(KeyCode::Char('x'))];");
  ("src/bottom_pane/approval_overlay.rs", 1714, "Char", "'o'", "KeyCode::Char('o'),");
  ("src/bottom_pane/approval_overlay.rs", 1720, "Char", "'x'", "KeyCode::Char('x'),");
  ("src/bottom_pane/approval_overlay.rs", 1785, "Char", "'p'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('p'), KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 1844, "Char", "'d'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 2071, "Char", "'a'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 2090, "Char", "'x'", "keymap.approval.deny = vec![key_hint::plain(KeyCode::Char('x'))];");
  ("src/bottom_pane/approval_overlay.rs", 2100, "Char", "'x'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 2128, "Char", "'r'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 2463, "Char", "'a'", "KeyCode::Char('a'),");
  ("src/bottom_pane/approval_overlay.rs", 2558, "Char", "'y'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 2591, "Char", "'y'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 2592, "Esc", "", "view.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 2614, "Esc", "", "key_hint::plain(KeyCode::Esc),");
  ("src/bottom_pane/approval_overlay.rs", 2615, "Char", "'n'", "key_hint::plain(KeyCode::Char('n')),");
  ("src/bottom_pane/approval_overlay.rs", 2617, "Char", "'x'", "keymap.approval.cancel = vec![key_hint::plain(KeyCode::Char('x'))];");
  ("src/bottom_pane/approval_overlay.rs", 2627, "Esc", "", "view.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 2645, "Esc", "", "key_hint::plain(KeyCode::Esc),");
  ("src/bottom_pane/approval_overlay.rs", 2646, "Char", "'n'", "key_hint::plain(KeyCode::Char('n')),");
  ("src/bottom_pane/approval_overlay.rs", 2648, "Char", "'x'", "keymap.approval.cancel = vec![key_hint::plain(KeyCode::Char('x'))];");
  ("src/bottom_pane/approval_overlay.rs", 2661, "Char", "'\209\130'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('\209\130'), KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 2672, "Char", "'n'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('n'), KeyModifiers::NONE));");
  ("src/bottom_pane/approval_overlay.rs", 2692, "Enter", "", "view.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/async_questions/input.rs", 192, "Char", "_", "let printable = matches!(key.code, KeyCode::Char(_))");
  ("src/bottom_pane/async_questions/input.rs", 199, "Up", "", "&& (!self.focus_is_notes() || matches!(key.code, KeyCode::Up | KeyCode::Down))");
  ("src/bottom_pane/async_questions/input.rs", 199, "Down", "", "&& (!self.focus_is_notes() || matches!(key.code, KeyCode::Up | KeyCode::Down))");
  ("src/bottom_pane/async_questions/input.rs", 237, "Char", "ch", "} else if let KeyCode::Char(ch) = key.code");
  ("src/bottom_pane/async_questions/state_tests.rs", 37, "Char", "'2'", "editor.handle_key_event(KeyEvent::from(KeyCode::Char('2')));");
  ("src/bottom_pane/async_questions/state_tests.rs", 45, "Char", "'1'", "editor.handle_key_event(KeyCode::Char('1').into());");
  ("src/bottom_pane/async_questions/state_tests.rs", 74, "Char", "'2'", "original.handle_key_event(KeyEvent::from(KeyCode::Char('2')));");
  ("src/bottom_pane/async_questions/state_tests.rs", 100, "Char", "'i'", "editor.handle_key_event(KeyEvent::from(KeyCode::Char('i')));");
  ("src/bottom_pane/async_questions/state_tests.rs", 102, "Esc", "", "editor.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/async_questions/state_tests.rs", 104, "Char", "'u'", "editor.handle_key_event(KeyEvent::from(KeyCode::Char('u')));");
  ("src/bottom_pane/async_questions/state_tests.rs", 106, "Char", "'r'", "editor.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/async_questions/state_tests.rs", 112, "Char", "ch", "editor.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/bottom_pane/async_questions/state_tests.rs", 119, "Char", "ch", "editor.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/bottom_pane/async_questions/state_tests.rs", 122, "Char", "']'", "editor.handle_key_event(KeyEvent::new(KeyCode::Char(']'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/async_questions/state_tests.rs", 236, "Char", "'2'", "editor.handle_key_event(KeyEvent::from(KeyCode::Char('2')));");
  ("src/bottom_pane/async_questions/state_tests.rs", 237, "Char", "'2'", "let mut repeat = KeyEvent::from(KeyCode::Char('2'));");
  ("src/bottom_pane/async_questions/state_tests.rs", 242, "Up", "", "editor.handle_key_event(KeyEvent::from(KeyCode::Up));");
  ("src/bottom_pane/async_questions/state_tests.rs", 243, "Char", "'2'", "editor.handle_key_event(KeyEvent::from(KeyCode::Char('2')));");
  ("src/bottom_pane/async_questions/state_tests.rs", 246, "Char", "'2'", "editor.handle_key_event(KeyEvent::from(KeyCode::Char('2')));");
  ("src/bottom_pane/async_questions/state_tests.rs", 266, "Char", "'i'", "editor.handle_key_event(KeyEvent::from(KeyCode::Char('i')));");
  ("src/bottom_pane/async_questions/state_tests.rs", 268, "Esc", "", "editor.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/async_questions/state_tests.rs", 269, "Up", "", "editor.handle_key_event(KeyEvent::from(KeyCode::Up));");
  ("src/bottom_pane/async_questions/state_tests.rs", 271, "Enter", "", "editor.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/async_questions/state_tests.rs", 273, "Char", "'x'", "editor.handle_key_event(KeyEvent::from(KeyCode::Char('x')));");
  ("src/bottom_pane/async_questions/state_tests.rs", 274, "Esc", "", "editor.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/async_questions/state_tests.rs", 276, "Char", "'u'", "editor.handle_key_event(KeyEvent::from(KeyCode::Char('u')));");
  ("src/bottom_pane/async_questions/state_tests.rs", 286, "PageDown", "", "editor.handle_key_event(KeyCode::PageDown.into());");
  ("src/bottom_pane/async_questions/state_tests.rs", 322, "Down", "", "editor.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/bottom_pane/async_questions/state_tests.rs", 324, "Char", "'x'", "editor.handle_key_event(KeyEvent::from(KeyCode::Char('x')));");
  ("src/bottom_pane/async_questions/state_tests.rs", 330, "PageDown", "", "editor.handle_key_event(KeyEvent::from(KeyCode::PageDown));");
  ("src/bottom_pane/async_questions/state_tests.rs", 332, "Char", "'7'", "editor.handle_key_event(KeyEvent::from(KeyCode::Char('7')));");
  ("src/bottom_pane/async_questions/state_tests.rs", 334, "Char", "'7'", "editor.handle_key_event(KeyEvent::from(KeyCode::Char('7')));");
  ("src/bottom_pane/async_questions/state_tests.rs", 354, "Char", "'r'", "editor.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/async_questions/state_tests.rs", 355, "Char", "'e'", "editor.handle_key_event(KeyEvent::from(KeyCode::Char('e')));");
  ("src/bottom_pane/async_questions/state_tests.rs", 374, "Up", "", "editor.handle_key_event(KeyEvent::from(KeyCode::Up));");
  ("src/bottom_pane/async_questions/state_tests.rs", 399, "Char", "'2'", "editor.handle_key_event(KeyCode::Char('2').into());");
  ("src/bottom_pane/async_questions/state_tests.rs", 509, "End", "", "editor.handle_key_event(KeyEvent::from(KeyCode::End));");
  ("src/bottom_pane/async_questions/state_tests.rs", 518, "Up", "", "editor.handle_key_event(KeyEvent::from(KeyCode::Up));");
  ("src/bottom_pane/async_questions/state_tests.rs", 539, "Char", "'1'", "editor.handle_key_event(KeyEvent::new(KeyCode::Char('1'), modifiers));");
  ("src/bottom_pane/async_questions/state_tests.rs", 542, "Char", "'1'", "editor.handle_key_event(KeyEvent::from(KeyCode::Char('1')));");
  ("src/bottom_pane/async_questions/state_tests.rs", 601, "F", "12", "editor.handle_key_event(KeyEvent::from(KeyCode::F(12)));");
  ("src/bottom_pane/async_questions/state_tests.rs", 614, "Up", "", "editor.handle_key_event(KeyCode::Up.into());");
  ("src/bottom_pane/async_questions/state_tests.rs", 618, "Up", "", "editor.handle_key_event(KeyCode::Up.into());");
  ("src/bottom_pane/async_questions/state_tests.rs", 742, "PageDown", "", "editor.handle_key_event(KeyCode::PageDown.into());");
  ("src/bottom_pane/async_questions/state_tests.rs", 749, "PageUp", "", "editor.handle_key_event(KeyCode::PageUp.into());");
  ("src/bottom_pane/async_questions/state_tests.rs", 752, "PageDown", "", "editor.handle_key_event(KeyCode::PageDown.into());");
  ("src/bottom_pane/async_questions/state_tests.rs", 762, "PageUp", "", "editor.handle_key_event(KeyCode::PageUp.into());");
  ("src/bottom_pane/async_questions/state_tests.rs", 774, "PageUp", "", "editor.handle_key_event(KeyCode::PageUp.into());");
  ("src/bottom_pane/async_questions/state_tests.rs", 790, "Down", "", "editor.handle_key_event(KeyCode::Down.into());");
  ("src/bottom_pane/async_questions/state_tests.rs", 791, "PageDown", "", "editor.handle_key_event(KeyCode::PageDown.into());");
  ("src/bottom_pane/async_questions/state_tests.rs", 794, "PageDown", "", "editor.handle_key_event(KeyCode::PageDown.into());");
  ("src/bottom_pane/async_questions/state_tests.rs", 800, "Down", "", "for key in [KeyCode::Down, KeyCode::Char('2')] {");
  ("src/bottom_pane/async_questions/state_tests.rs", 800, "Char", "'2'", "for key in [KeyCode::Down, KeyCode::Char('2')] {");
  ("src/bottom_pane/chat_composer/agents_navigation.rs", 15, "Char", "'!'", "&& key_hint::plain(KeyCode::Char('!')).is_press(key))");
  ("src/bottom_pane/chat_composer/agents_navigation.rs", 20, "Left", "", "let left = key_hint::plain(KeyCode::Left).is_press(key);");
  ("src/bottom_pane/chat_composer/agents_navigation.rs", 51, "Left", "", "&& !matches!(binding.parts().0, KeyCode::Left | KeyCode::Right)");
  ("src/bottom_pane/chat_composer/agents_navigation.rs", 51, "Right", "", "&& !matches!(binding.parts().0, KeyCode::Left | KeyCode::Right)");
  ("src/bottom_pane/chat_composer/agents_navigation.rs", 68, "Char", "'c' | 'C' | 'd' | 'D'", "&& matches!(key.code, KeyCode::Char('c' | 'C' | 'd' | 'D')))");
  ("src/bottom_pane/chat_composer/agents_navigation.rs", 77, "Left", "", "std::iter::once(key_hint::plain(KeyCode::Left))");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 45, "Enter", "", "composer.handle_key_event(KeyCode::Enter.into()).0,");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 58, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE))");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 69, "Left", "", "composer.handle_key_event(KeyCode::Left.into());");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 77, "Left", "", "KeyCode::Left,");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 83, "Left", "", "composer.handle_key_event(KeyCode::Left.into());");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 96, "Char", "'x'", "composer.handle_key_event(KeyCode::Char('x').into());");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 99, "Char", "'r'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 106, "Left", "", "composer.handle_key_event(KeyCode::Left.into());");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 133, "Char", "'?'", "composer.handle_key_event(KeyCode::Char('?').into());");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 156, "Enter", "", "composer.handle_key_event(KeyCode::Enter.into());");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 173, "Char", "'h'", "vim.then(|| key_hint::plain(KeyCode::Char('h')).into())");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 175, "Left", "", "composer.handle_key_event(KeyCode::Left.into());");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 188, "Char", "'b'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('b'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 195, "Left", "", "for key in [KeyCode::Left, KeyCode::Char('h')] {");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 195, "Char", "'h'", "for key in [KeyCode::Left, KeyCode::Char('h')] {");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 211, "Char", "'d'", "composer.handle_key_event(KeyCode::Char('d').into());");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 220, "Char", "'h'", "composer.handle_key_event(KeyCode::Char('h').into());");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 234, "Char", "'h'", "composer.handle_key_event(KeyCode::Char('h').into());");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 236, "Left", "", "composer.handle_key_event(KeyCode::Left.into());");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 252, "Char", "'!'", "composer.handle_key_event(KeyCode::Char('!').into());");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 264, "Char", "'h'", "composer.handle_key_event(KeyCode::Char('h').into());");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 285, "F", "6", "composer.agents_navigation_key_available(KeyCode::F(6).into()),");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 288, "Char", "'i'", "composer.handle_key_event(KeyCode::Char('i').into());");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 290, "F", "6", "assert!(!composer.agents_navigation_key_available(KeyCode::F(6).into()));");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 292, "Char", "'b'", "KeyCode::Char('b'),");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 296, "Left", "", "[KeyCode::Left, KeyCode::Char('h')]");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 296, "Char", "'h'", "[KeyCode::Left, KeyCode::Char('h')]");
  ("src/bottom_pane/chat_composer/attachment_state.rs", 154, "Up", "", "KeyCode::Up => {");
  ("src/bottom_pane/chat_composer/attachment_state.rs", 165, "Down", "", "KeyCode::Down => {");
  ("src/bottom_pane/chat_composer/attachment_state.rs", 177, "Delete", "", "KeyCode::Delete | KeyCode::Backspace => {");
  ("src/bottom_pane/chat_composer/attachment_state.rs", 177, "Backspace", "", "KeyCode::Delete | KeyCode::Backspace => {");
  ("src/bottom_pane/chat_composer/blockquote_paste_tests.rs", 74, "Enter", "", "let (result, _) = composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/edit_history.rs", 186, "Char", "_", "|| matches!(event.code, crossterm::event::KeyCode::Char(_))");
  ("src/bottom_pane/chat_composer/edit_history.rs", 193, "Enter", "", "crossterm::event::KeyCode::Enter | crossterm::event::KeyCode::Tab");
  ("src/bottom_pane/chat_composer/edit_history.rs", 193, "Tab", "", "crossterm::event::KeyCode::Enter | crossterm::event::KeyCode::Tab");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 37, "Enter", "", "KeyCode::Enter");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 39, "Char", "key", "KeyCode::Char(key)");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 46, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 50, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 220, "Char", "'u'", "keymap.vim_operator.motion_word_forward = vec![crate::key_hint::plain(KeyCode::Char('u'))];");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 319, "Delete", "", "for key in [KeyCode::Delete, KeyCode::Backspace] {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 319, "Backspace", "", "for key in [KeyCode::Delete, KeyCode::Backspace] {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 325, "Up", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 439, "Backspace", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 487, "Backspace", "", "let _ = composer.handle_key_event(KeyEvent::from(KeyCode::Backspace));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 521, "Char", "'z'", "vec![crate::key_hint::plain(KeyCode::Char('z'))];");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 523, "Char", "'v'", "vec![crate::key_hint::plain(KeyCode::Char('v'))];");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 577, "Char", "'u'", ".handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::NONE))");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 619, "Backspace", "", "let _ = composer.handle_key_event(KeyEvent::from(KeyCode::Backspace));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 644, "Char", "'u'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 650, "Char", "'y'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 651, "Backspace", "", "composer.handle_key_event(KeyEvent::from(KeyCode::Backspace));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 662, "Char", "key", "composer.begin_vim_edit(KeyEvent::new(KeyCode::Char(key), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 712, "Tab", "", "let _ = composer.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 714, "Enter", "", "let (result, _) = composer.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 732, "Backspace", "", "let _ = composer.handle_key_event(KeyEvent::from(KeyCode::Backspace));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 746, "Char", "'h'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 793, "Char", "ch", "let _ = composer.handle_input_basic_with_time(KeyEvent::from(KeyCode::Char(ch)), now);");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 826, "Backspace", "", "let _ = composer.handle_key_event(KeyEvent::from(KeyCode::Backspace));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 842, "Backspace", "", "let _ = composer.handle_key_event(KeyEvent::from(KeyCode::Backspace));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 844, "Char", "'X'", "for code in [KeyCode::Char('X'), KeyCode::Backspace] {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 844, "Backspace", "", "for code in [KeyCode::Char('X'), KeyCode::Backspace] {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 872, "Delete", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Delete, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 879, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE))");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 895, "Right", "", "(KeyCode::Right, KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 896, "Char", "'k'", "(KeyCode::Char('k'), KeyModifiers::CONTROL),");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 897, "Backspace", "", "(KeyCode::Backspace, KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 898, "Char", "'y'", "(KeyCode::Char('y'), KeyModifiers::CONTROL),");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 924, "F", "7", "let undo = KeyEvent::new(KeyCode::F(7), KeyModifiers::NONE);");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 925, "F", "7", "let redo = KeyEvent::new(KeyCode::F(7), KeyModifiers::SHIFT);");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 927, "Char", "ch", "composer.handle_key_event(KeyCode::Char(ch).into());");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 934, "Backspace", "", "composer.handle_key_event(KeyCode::Backspace.into());");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 959, "Backspace", "", "composer.handle_key_event(KeyCode::Backspace.into());");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 962, "F", "7", "let undo = KeyEvent::from(KeyCode::F(7));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 963, "F", "7", "let redo = KeyEvent::new(KeyCode::F(7), KeyModifiers::SHIFT);");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 975, "Char", "'X'", "(vec![KeyCode::Char('X'), KeyCode::Char('Y')], \"XY\"),");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 975, "Char", "'Y'", "(vec![KeyCode::Char('X'), KeyCode::Char('Y')], \"XY\"),");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 977, "Char", "'X'", "vec![KeyCode::Char('X'), KeyCode::Enter, KeyCode::Char('Y')],");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 977, "Enter", "", "vec![KeyCode::Char('X'), KeyCode::Enter, KeyCode::Char('Y')],");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 977, "Char", "'Y'", "vec![KeyCode::Char('X'), KeyCode::Enter, KeyCode::Char('Y')],");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 981, "Char", "'X'", "vec![KeyCode::Char('X'), KeyCode::Tab, KeyCode::Char('Y')],");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 981, "Tab", "", "vec![KeyCode::Char('X'), KeyCode::Tab, KeyCode::Char('Y')],");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 981, "Char", "'Y'", "vec![KeyCode::Char('X'), KeyCode::Tab, KeyCode::Char('Y')],");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 986, "Char", "'a'", "composer.handle_key_event(KeyCode::Char('a').into());");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 993, "F", "7", "composer.handle_key_event(KeyEvent::from(KeyCode::F(7)));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 995, "F", "7", "composer.handle_key_event(KeyEvent::new(KeyCode::F(7), KeyModifiers::SHIFT));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1026, "F", "7", "composer.handle_key_event(KeyCode::F(7).into());");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1028, "F", "7", "composer.handle_key_event(KeyEvent::new(KeyCode::F(7), KeyModifiers::SHIFT));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1038, "Enter", "", "composer.handle_key_event(KeyCode::Enter.into()).0,");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1041, "F", "7", "composer.handle_key_event(KeyCode::F(7).into());");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1067, "Char", "'h'", "KeyCode::Char('h'),");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1071, "F", "7", "composer.handle_key_event(KeyCode::F(7).into());");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1080, "Enter", "", "let (result, _) = composer.handle_key_event(KeyCode::Enter.into());");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1172, "Backspace", "", "let _ = composer.handle_key_event(KeyCode::Backspace.into());");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1195, "Char", "'z'", "normal.move_line_start = vec![crate::key_hint::plain(KeyCode::Char('z'))];");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1196, "Char", "'0'", "normal.repeat_last_change = vec![crate::key_hint::plain(KeyCode::Char('0'))];");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 19, "Char", "prefix", "composer.handle_key_event(KeyEvent::new(KeyCode::Char(prefix), modifiers));");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 22, "Tab", "", "composer.handle_key_event(KeyCode::Tab.into()).0,");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 34, "Char", "'x'", "composer.handle_key_event(KeyCode::Char('x').into());");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 38, "Char", "'y'", "composer.handle_key_event(KeyCode::Char('y').into());");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 41, "Up", "", "composer.handle_key_event(KeyCode::Up.into());");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 48, "Char", "'x'", "composer.handle_key_event(KeyCode::Char('x').into());");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 62, "Enter", "", "composer.handle_key_event(KeyCode::Enter.into()).0,");
  ("src/bottom_pane/chat_composer/footer_state.rs", 146, "Esc", "", "edit_previous: Some(key_hint::plain(KeyCode::Esc).into()),");
  ("src/bottom_pane/chat_composer/history_search.rs", 174, "Up", "", "|| matches!(key_event.code, KeyCode::Up)");
  ("src/bottom_pane/chat_composer/history_search.rs", 183, "Down", "", ") || matches!(key_event.code, KeyCode::Down)");
  ("src/bottom_pane/chat_composer/history_search.rs", 191, "Esc", "", "code: KeyCode::Esc, ..");
  ("src/bottom_pane/chat_composer/history_search.rs", 197, "Char", "c", "code: KeyCode::Char(c),");
  ("src/bottom_pane/chat_composer/history_search.rs", 205, "Char", "'\\u{0003}'", "code: KeyCode::Char('\\u{0003}'),");
  ("src/bottom_pane/chat_composer/history_search.rs", 213, "Enter", "", "code: KeyCode::Enter,");
  ("src/bottom_pane/chat_composer/history_search.rs", 233, "Backspace", "", "code: KeyCode::Backspace,");
  ("src/bottom_pane/chat_composer/history_search.rs", 237, "Char", "'h'", "code: KeyCode::Char('h'),");
  ("src/bottom_pane/chat_composer/history_search.rs", 247, "Char", "'u'", "code: KeyCode::Char('u'),");
  ("src/bottom_pane/chat_composer/history_search.rs", 255, "Char", "ch", "code: KeyCode::Char(ch),");
  ("src/bottom_pane/chat_composer/history_search.rs", 411, "Enter", "", "line.push_span(Self::history_search_action_key_span(KeyCode::Enter));");
  ("src/bottom_pane/chat_composer/history_search.rs", 414, "Esc", "", "line.push_span(Self::history_search_action_key_span(KeyCode::Esc));");
  ("src/bottom_pane/chat_composer/history_search.rs", 584, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 589, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 595, "Char", "'k'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 600, "Char", "'k'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 605, "Char", "'j'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('j'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 610, "Char", "'j'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('j'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 635, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 640, "F", "2", "vec![key_hint::plain(KeyCode::F(2))];");
  ("src/bottom_pane/chat_composer/history_search.rs", 642, "F", "3", "vec![key_hint::plain(KeyCode::F(3))];");
  ("src/bottom_pane/chat_composer/history_search.rs", 646, "Char", "'k'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 649, "F", "2", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::F(2), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 652, "F", "3", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::F(3), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 674, "Char", "'j'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('j'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 677, "Char", "'k'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 695, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 700, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 705, "Char", "'k'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 708, "Char", "'d'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 709, "Char", "'k'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 730, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 825, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 830, "Char", "ch", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 835, "Enter", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 865, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 867, "Char", "ch", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 891, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 893, "Char", "ch", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 902, "Char", "'r'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 916, "Down", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 952, "Char", "'r'", ".handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 954, "Char", "'c'", ".handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1025, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1027, "Char", "ch", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1051, "Enter", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1069, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1071, "Char", "ch", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1076, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1080, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1081, "Char", "'!'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('!'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1090, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1094, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1096, "Char", "'\\u{301}'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('\\u{301}'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1132, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1134, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1137, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1162, "Char", "'r'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1164, "Char", "'r'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1170, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/bottom_pane/chat_composer/history_search.rs", 1171, "Char", "'\\u{0003}'", "KeyEvent::new(KeyCode::Char('\\u{0003}'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer/history_search.rs", 1195, "Char", "'h'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1199, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1205, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1229, "Char", "ch", "KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer/history_search.rs", 1237, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1243, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1268, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1270, "Char", "ch", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1274, "Esc", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1278, "Up", "", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1298, "Char", "'r'", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1300, "Char", "ch", "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 48, "Char", "'r'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 52, "Char", "' '", "composer.handle_key_event(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 53, "Insert", "", "let paste_target = composer.clipboard_paste_target(Some(KeyCode::Insert));");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 59, "Insert", "", "composer.clipboard_paste_target(Some(KeyCode::Insert)),");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 64, "Insert", "", "composer.clipboard_paste_target(Some(KeyCode::Insert)),");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 76, "Enter", "", "let (result, _) = composer.handle_key_event(KeyCode::Enter.into());");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 85, "Char", "'r'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 103, "Char", "'r'", "let reverse_search = KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL);");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 129, "Char", "'r'", "let reverse_search = KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL);");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 146, "Esc", "", "composer.handle_key_event(KeyCode::Esc.into());");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 152, "Enter", "", "composer.handle_key_event(KeyCode::Enter.into());");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 165, "Esc", "", "KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 166, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 168, "Char", "'r'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 207, "Char", "'r'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/image_completion_tests.rs", 24, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/inline_input.rs", 113, "Up", "", "&& !matches!(key.code, KeyCode::Up | KeyCode::Down)");
  ("src/bottom_pane/chat_composer/inline_input.rs", 113, "Down", "", "&& !matches!(key.code, KeyCode::Up | KeyCode::Down)");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 95, "Esc", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 144, "Right", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 146, "Esc", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 257, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 54, "Char", "'\195\169'", "composer.handle_key_event(KeyCode::Char('\195\169').into());");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 68, "Char", "'R'", "composer.handle_key_event(KeyCode::Char('R').into());");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 82, "Char", "'X'", "composer.handle_input_basic_with_time(KeyCode::Char('X').into(), now);");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 108, "Backspace", "", "composer.handle_key_event(KeyCode::Backspace.into());");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 117, "Up", "", "(KeyCode::Up, false),");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 118, "Down", "", "(KeyCode::Down, false),");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 119, "Up", "", "(KeyCode::Up, true),");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 127, "Up", "", "composer.handle_key_event(KeyCode::Up.into());");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 138, "Up", "", "composer.handle_key_event(KeyCode::Up.into());");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 140, "Up", "", "let (start, end) = if key == KeyCode::Up {");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 229, "Char", "'c'", "let key = TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 231, "Insert", "", "let paste_target = composer.clipboard_paste_target(Some(KeyCode::Insert));");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 238, "Insert", "", "composer.clipboard_paste_target(Some(KeyCode::Insert)),");
  ("src/bottom_pane/chat_composer/passive_hints.rs", 360, "Esc", "", "let escape = KeyEvent::from(KeyCode::Esc);");
  ("src/bottom_pane/chat_composer/paste_input.rs", 407, "Tab", "", "key.code == KeyCode::Tab");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 26, "Backspace", "", "composer.handle_key_event(KeyEvent::from(KeyCode::Backspace));");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 37, "Char", "ch", "composer.handle_key_event(KeyCode::Char(ch).into());");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 41, "Enter", "", "let (result, _) = composer.handle_key_event(KeyCode::Enter.into());");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 44, "Tab", "", "composer.handle_key_event(KeyCode::Tab.into()).0,");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 48, "Char", "ch", "composer.handle_key_event(KeyCode::Char(ch).into());");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 62, "Enter", "", "let (result, _) = composer.handle_key_event(KeyCode::Enter.into());");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 78, "Tab", "", "assert!(composer.handle_paste_tab(KeyEvent::from(KeyCode::Tab), now));");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 83, "Char", "ch", ".handle_input_basic_with_time(KeyEvent::from(KeyCode::Char(ch)), now),");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 100, "Tab", "", "let (result, _) = composer.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 124, "Char", "first_char", "composer.handle_input_basic_with_time(KeyEvent::from(KeyCode::Char(first_char)), now);");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 125, "Tab", "", "assert!(composer.handle_paste_tab(KeyEvent::from(KeyCode::Tab), now));");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 129, "Tab", "", "assert!(composer.handle_paste_tab(KeyEvent::from(KeyCode::Tab), now));");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 135, "Tab", "", "KeyEvent::from(KeyCode::Tab),");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 151, "Tab", "", "let (result, _) = composer.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 168, "Char", "'x'", "KeyEvent::from(KeyCode::Char('x')),");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 172, "Tab", "", "let (result, _) = composer.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 189, "Char", "'q'", "composer.keymap.composer.queue = vec![key_hint::ctrl(KeyCode::Char('q'))];");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 190, "Char", "'x'", "composer.handle_input_basic_with_time(KeyEvent::from(KeyCode::Char('x')), Instant::now());");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 193, "Char", "'q'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('q'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 390, "Char", "'a'", "KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer/reconnect.rs", 133, "Enter", "", "let paste_separator = (key.code == KeyCode::Enter");
  ("src/bottom_pane/chat_composer/reconnect.rs", 227, "Tab", "", "KeyCode::Tab | KeyCode::Up | KeyCode::Down | KeyCode::Esc");
  ("src/bottom_pane/chat_composer/reconnect.rs", 227, "Up", "", "KeyCode::Tab | KeyCode::Up | KeyCode::Down | KeyCode::Esc");
  ("src/bottom_pane/chat_composer/reconnect.rs", 227, "Down", "", "KeyCode::Tab | KeyCode::Up | KeyCode::Down | KeyCode::Esc");
  ("src/bottom_pane/chat_composer/reconnect.rs", 227, "Esc", "", "KeyCode::Tab | KeyCode::Up | KeyCode::Down | KeyCode::Esc");
  ("src/bottom_pane/chat_composer/reconnect.rs", 229, "Char", "'p' | 'n'", "&& matches!(key.code, KeyCode::Char('p' | 'n')))");
  ("src/bottom_pane/chat_composer/reconnect.rs", 249, "Tab", "", "} else if key.code == KeyCode::Tab {");
  ("src/bottom_pane/chat_composer/reconnect.rs", 272, "Enter", "", "let popup_key = if submit { KeyCode::Enter.into() } else { key };");
  ("src/bottom_pane/chat_composer/reconnect.rs", 287, "Up", "", "&& (matches!(key.code, KeyCode::Up | KeyCode::Down | KeyCode::Esc)");
  ("src/bottom_pane/chat_composer/reconnect.rs", 287, "Down", "", "&& (matches!(key.code, KeyCode::Up | KeyCode::Down | KeyCode::Esc)");
  ("src/bottom_pane/chat_composer/reconnect.rs", 287, "Esc", "", "&& (matches!(key.code, KeyCode::Up | KeyCode::Down | KeyCode::Esc)");
  ("src/bottom_pane/chat_composer/reconnect.rs", 291, "Char", "'p' | 'n'", "code: KeyCode::Char('p' | 'n'),");
  ("src/bottom_pane/chat_composer/reconnect.rs", 342, "Enter", "", "if !matches!(key.code, KeyCode::Enter | KeyCode::Tab)");
  ("src/bottom_pane/chat_composer/reconnect.rs", 342, "Tab", "", "if !matches!(key.code, KeyCode::Enter | KeyCode::Tab)");
  ("src/bottom_pane/chat_composer/reconnect.rs", 362, "Null", "", "let before = if key.code == KeyCode::Null {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 12, "Char", "'\231\140\171'", "for key in [KeyCode::Char('\231\140\171'), KeyCode::Enter, KeyCode::Char('\231\138\172')] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 12, "Enter", "", "for key in [KeyCode::Char('\231\140\171'), KeyCode::Enter, KeyCode::Char('\231\138\172')] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 12, "Char", "'\231\138\172'", "for key in [KeyCode::Char('\231\140\171'), KeyCode::Enter, KeyCode::Char('\231\138\172')] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 20, "Enter", "", "composer.handle_restricted_key(KeyCode::Enter.into(), RestrictedInputMode::DraftHandoff);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 25, "Char", "'\231\140\171'", "composer.handle_key_event(KeyCode::Char('\231\140\171').into());");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 26, "Enter", "", "let (result, _) = composer.handle_key_event(KeyCode::Enter.into());");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 40, "Char", "ch", "KeyCode::Char(ch).into(),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 48, "Char", "'u'", "KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 54, "Enter", "", "let (result, _) = composer.handle_key_event(KeyCode::Enter.into());");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 88, "Null", "", "for key in [KeyCode::Null, KeyCode::Enter, KeyCode::Tab] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 88, "Enter", "", "for key in [KeyCode::Null, KeyCode::Enter, KeyCode::Tab] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 88, "Tab", "", "for key in [KeyCode::Null, KeyCode::Enter, KeyCode::Tab] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 94, "Delete", "", "composer.handle_restricted_key(KeyCode::Delete.into(), RestrictedInputMode::Disconnected);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 125, "Char", "'!'", "KeyEvent::new(KeyCode::Char('!'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 152, "Char", "'u'", "KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 172, "Char", "'!'", "KeyEvent::new(KeyCode::Char('!'), KeyModifiers::NONE),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 202, "Char", "ch", "KeyCode::Char(ch).into(),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 211, "Enter", "", "KeyEvent::from(KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 225, "F", "7", "KeyCode::F(7).into(),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 238, "Char", "ch", "KeyCode::Char(ch).into(),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 249, "Enter", "", "KeyCode::Enter.into(),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 259, "Enter", "", "KeyCode::Enter.into(),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 267, "Left", "", "composer.handle_restricted_key(KeyCode::Left.into(), RestrictedInputMode::UnavailableThread);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 268, "Down", "", "composer.handle_restricted_key(KeyCode::Down.into(), RestrictedInputMode::UnavailableThread);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 271, "Enter", "", "KeyCode::Enter.into(),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 290, "Down", "", ".handle_restricted_key(KeyCode::Down.into(), RestrictedInputMode::UnavailableThread);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 292, "Down", "", "let key = KeyEvent::new(KeyCode::Down, KeyModifiers::CONTROL | KeyModifiers::ALT);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 307, "Char", "ch", "KeyCode::Char(ch).into(),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 315, "Esc", "", "composer.handle_restricted_key(KeyCode::Esc.into(), RestrictedInputMode::UnavailableThread);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 321, "Char", "'/'", "KeyCode::Char('/').into(),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 335, "Char", "ch", "composer.handle_restricted_key(KeyCode::Char(ch).into(), mode);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 337, "Esc", "", "composer.handle_restricted_key(KeyCode::Esc.into(), mode);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 341, "Enter", "", "composer.handle_restricted_key(KeyCode::Enter.into(), mode),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 350, "Char", "'/'", "composer.handle_restricted_key(KeyCode::Char('/').into(), mode);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 351, "Down", "", "for key in [KeyCode::Down, KeyCode::Down, KeyCode::Up] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 351, "Down", "", "for key in [KeyCode::Down, KeyCode::Down, KeyCode::Up] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 351, "Up", "", "for key in [KeyCode::Down, KeyCode::Down, KeyCode::Up] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 362, "Tab", "", "composer.handle_restricted_key(KeyCode::Tab.into(), mode),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 372, "Enter", "", "for key in [KeyCode::Enter, KeyCode::Tab] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 372, "Tab", "", "for key in [KeyCode::Enter, KeyCode::Tab] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 397, "Down", "", "composer.handle_key_event(KeyCode::Down.into());");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 409, "Enter", "", "composer.handle_restricted_key(KeyCode::Enter.into(), mode),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 413, "Tab", "", "composer.handle_restricted_key(KeyCode::Tab.into(), mode);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 415, "Down", "", "composer.handle_restricted_key(KeyCode::Down.into(), mode);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 417, "Enter", "", "composer.handle_restricted_key(KeyCode::Enter.into(), mode),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 427, "End", "", "for key in [KeyCode::End, KeyCode::Left, KeyCode::Left, KeyCode::Down] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 427, "Left", "", "for key in [KeyCode::End, KeyCode::Left, KeyCode::Left, KeyCode::Down] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 427, "Left", "", "for key in [KeyCode::End, KeyCode::Left, KeyCode::Left, KeyCode::Down] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 427, "Down", "", "for key in [KeyCode::End, KeyCode::Left, KeyCode::Left, KeyCode::Down] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 438, "Enter", "", "composer.handle_restricted_key(KeyCode::Enter.into(), RestrictedInputMode::Disconnected),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 442, "End", "", "composer.handle_restricted_key(KeyCode::End.into(), RestrictedInputMode::Disconnected);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 444, "Enter", "", "composer.handle_restricted_key(KeyCode::Enter.into(), RestrictedInputMode::Disconnected),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 454, "Null", "", "composer.handle_restricted_key(KeyCode::Null.into(), mode);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 457, "Enter", "", "composer.handle_restricted_key(KeyCode::Enter.into(), mode),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 461, "Enter", "", "composer.handle_key_event(KeyCode::Enter.into()).0,");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 464, "Down", "", "composer.handle_restricted_key(KeyCode::Down.into(), mode);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 468, "Enter", "", "composer.handle_key_event(KeyCode::Enter.into()).0,");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 480, "Enter", "", "KeyEvent::from(KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 488, "Enter", "", "composer.handle_restricted_key(KeyCode::Enter.into(), RestrictedInputMode::Disconnected),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 502, "Char", "'s'", "let key = KeyEvent::new(KeyCode::Char('s'), KeyModifiers::CONTROL);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 503, "Char", "'s'", "composer.keymap.composer.submit = vec![key_hint::ctrl(KeyCode::Char('s'))];");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 507, "Enter", "", "KeyEvent::from(KeyCode::Enter),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 546, "Enter", "", "for key in [KeyCode::Enter, KeyCode::Tab] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 546, "Tab", "", "for key in [KeyCode::Enter, KeyCode::Tab] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 560, "Enter", "", ".handle_restricted_key(KeyCode::Enter.into(), RestrictedInputMode::Disconnected),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 570, "Tab", "", "for key in [KeyCode::Tab, KeyCode::Enter] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 570, "Enter", "", "for key in [KeyCode::Tab, KeyCode::Enter] {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 587, "Enter", "", "KeyCode::Enter.into(),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 599, "Char", "'a'", "composer.handle_key_event(KeyCode::Char('a').into());");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 600, "F", "7", "let undo = KeyEvent::new(KeyCode::F(7), KeyModifiers::NONE);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 603, "Char", "'b'", "composer.handle_restricted_key(KeyCode::Char('b').into(), RestrictedInputMode::Disconnected);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 604, "F", "7", "composer.handle_key_event(KeyEvent::new(KeyCode::F(7), KeyModifiers::SHIFT));");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 613, "Left", "", "composer.handle_restricted_key(KeyCode::Left.into(), mode);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 614, "End", "", "composer.handle_restricted_key(KeyCode::End.into(), mode);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 616, "Enter", "", "composer.handle_restricted_key(KeyCode::Enter.into(), mode),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 623, "Enter", "", "composer.handle_restricted_key(KeyCode::Enter.into(), mode),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 636, "Tab", "", "composer.handle_restricted_key(KeyCode::Tab.into(), mode),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 643, "Tab", "", "composer.handle_restricted_key(KeyCode::Tab.into(), mode),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 647, "End", "", "composer.handle_restricted_key(KeyCode::End.into(), mode);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 649, "Enter", "", "composer.handle_restricted_key(KeyCode::Enter.into(), mode),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 659, "Char", "ch", "composer.handle_restricted_key(KeyCode::Char(ch).into(), mode);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 662, "Enter", "", "composer.handle_restricted_key(KeyCode::Enter.into(), mode),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 667, "Tab", "", "composer.handle_restricted_key(KeyCode::Tab.into(), mode),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 672, "Enter", "", "composer.handle_restricted_key(KeyCode::Enter.into(), mode),");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 19, "Enter", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 20, "Char", "'\227\128\139'", "composer.handle_key_event(KeyEvent::new(KeyCode::Char('\227\128\139'), KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 69, "Tab", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 70, "Char", "ch", "composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), modifiers));");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 90, "Tab", "", "KeyCode::Tab,");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 91, "Left", "", "KeyCode::Left,");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 92, "Right", "", "KeyCode::Right,");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 93, "Char", "','", "KeyCode::Char(','),");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 108, "Tab", "", "KeyCode::Tab,");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 109, "Char", "ch", "KeyCode::Char(ch),");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 110, "Char", "'x'", "KeyCode::Char('x'),");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 111, "Enter", "", "KeyCode::Enter,");
  ("src/bottom_pane/chat_composer/slash_argument.rs", 322, "Tab", "", "let current = (key.code == KeyCode::Tab)");
  ("src/bottom_pane/chat_composer/slash_argument.rs", 329, "Up", "", "(KeyCode::Up, _) | (KeyCode::Char('p'), KeyModifiers::CONTROL) => {");
  ("src/bottom_pane/chat_composer/slash_argument.rs", 329, "Char", "'p'", "(KeyCode::Up, _) | (KeyCode::Char('p'), KeyModifiers::CONTROL) => {");
  ("src/bottom_pane/chat_composer/slash_argument.rs", 335, "Down", "", "(KeyCode::Down, _) | (KeyCode::Char('n'), KeyModifiers::CONTROL) => {");
  ("src/bottom_pane/chat_composer/slash_argument.rs", 335, "Char", "'n'", "(KeyCode::Down, _) | (KeyCode::Char('n'), KeyModifiers::CONTROL) => {");
  ("src/bottom_pane/chat_composer/slash_argument.rs", 341, "Tab", "", "(KeyCode::Tab, _) => {");
  ("src/bottom_pane/chat_composer/slash_argument.rs", 367, "Esc", "", "(KeyCode::Esc, _) => {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 18, "Tab", "", "composer.handle_key_event(KeyCode::Tab.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 33, "Down", "", "composer.handle_key_event(KeyCode::Down.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 34, "Tab", "", "composer.handle_key_event(KeyCode::Tab.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 41, "Esc", "", "composer.handle_key_event(KeyCode::Esc.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 44, "Char", "'n'", "composer.handle_key_event(KeyCode::Char('n').into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 59, "Delete", "", "composer.handle_key_event(KeyCode::Delete.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 60, "End", "", "composer.handle_key_event(KeyCode::End.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 62, "Enter", "", "composer.handle_key_event(KeyCode::Enter.into()).0,");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 76, "Tab", "", "composer.handle_key_event(KeyCode::Tab.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 83, "Enter", "", "composer.handle_key_event(KeyCode::Enter.into()).0,");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 98, "Tab", "", "let tab = KeyCode::Tab.into();");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 108, "Char", "' '", "composer.handle_key_event(KeyCode::Char(' ').into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 115, "Char", "ch", "composer.handle_key_event(KeyCode::Char(ch).into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 120, "Down", "", "composer.handle_key_event(KeyCode::Down.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 149, "Tab", "", "let tab = KeyCode::Tab.into();");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 162, "Esc", "", "composer.handle_key_event(KeyCode::Esc.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 194, "Tab", "", "composer.handle_key_event(KeyCode::Tab.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 197, "Tab", "", "composer.handle_key_event(KeyCode::Tab.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 202, "Tab", "", "composer.handle_key_event(KeyCode::Tab.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 208, "Tab", "", "composer.handle_key_event(KeyCode::Tab.into()).0,");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 214, "Tab", "", "composer.handle_key_event(KeyCode::Tab.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 221, "Down", "", "let submit = KeyEvent::new(KeyCode::Down, KeyModifiers::CONTROL | KeyModifiers::ALT);");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 259, "Tab", "", "composer.handle_restricted_key(KeyCode::Tab.into(), mode);");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 262, "Tab", "", "composer.handle_restricted_key(KeyCode::Tab.into(), mode);");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 292, "Tab", "", "composer.handle_key_event(KeyCode::Tab.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 302, "Tab", "", "composer.handle_key_event(KeyCode::Tab.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 315, "Tab", "", "composer.handle_key_event(KeyCode::Tab.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 342, "Esc", "", "composer.handle_key_event(KeyCode::Esc.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 370, "Tab", "", "composer.handle_key_event(KeyCode::Tab.into()).0,");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 403, "Tab", "", "composer.handle_slash_argument_key(KeyCode::Tab.into());");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 411, "Enter", "", "composer.handle_restricted_key(KeyCode::Enter.into(), mode),");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 414, "Tab", "", "composer.handle_restricted_key(KeyCode::Tab.into(), mode);");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 428, "Tab", "", "composer.handle_restricted_key(KeyCode::Tab.into(), mode);");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 432, "Tab", "", "composer.handle_restricted_key(KeyCode::Tab.into(), mode);");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 449, "Tab", "", "composer.handle_key_event(KeyCode::Tab.into()).0,");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 464, "Tab", "", "composer.handle_restricted_key(KeyCode::Tab.into(), RestrictedInputMode::UnavailableThread);");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 480, "Null", "", "composer.handle_restricted_key(KeyCode::Null.into(), mode);");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 483, "Tab", "", "composer.handle_restricted_key(KeyCode::Tab.into(), mode);");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 486, "Enter", "", "composer.handle_restricted_key(KeyCode::Enter.into(), mode),");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 496, "Tab", "", "composer.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/bottom_pane/chat_composer/slash_input.rs", 351, "Esc", "", "if key_event.code == KeyCode::Esc {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 366, "Up", "", "code: KeyCode::Up, ..");
  ("src/bottom_pane/chat_composer/slash_input.rs", 369, "Char", "'p'", "code: KeyCode::Char('p'),");
  ("src/bottom_pane/chat_composer/slash_input.rs", 377, "Down", "", "code: KeyCode::Down,");
  ("src/bottom_pane/chat_composer/slash_input.rs", 381, "Char", "'n'", "code: KeyCode::Char('n'),");
  ("src/bottom_pane/chat_composer/slash_input.rs", 389, "Tab", "", "code: KeyCode::Tab, ..");
  ("src/bottom_pane/chat_composer/slash_input.rs", 464, "Char", "'/'", "code: KeyCode::Char('/'),");
  ("src/bottom_pane/chat_composer/slash_input.rs", 503, "Enter", "", "code: KeyCode::Enter,");
  ("src/bottom_pane/chat_composer/slash_input.rs", 823, "Enter", "", "assert_eq!(press(&mut composer, KeyCode::Enter), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 826, "Tab", "", "assert_eq!(press(&mut composer, KeyCode::Tab), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 829, "Tab", "", "press(&mut composer, KeyCode::Tab),");
  ("src/bottom_pane/chat_composer/slash_input.rs", 838, "Enter", "", "assert_eq!(press(&mut composer, KeyCode::Enter), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 840, "Tab", "", "assert_eq!(press(&mut composer, KeyCode::Tab), InputResult::None);");
  ("src/bottom_pane/chat_composer/slash_input.rs", 843, "Tab", "", "let result = press(&mut composer, KeyCode::Tab);");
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
   turn_end_questions.rs parse_body (lines 260-265) splits
   an option item as text.trim_end().split_once('\n'),
   label.trim() and detail.lines().map(str::trim).join(" ")
   -- Rust Unicode White_Space trim, and empty detail lines
   survive the join as extra spaces.
   Codex_async_questions_layout_selection_turn_end_surface
   .split_option_text used OCaml String.trim (ASCII only)
   and dropped empty detail lines, so NBSP / ideographic
   padding stayed on the label and detail, and a blank
   detail line collapsed. *)
let turn_end_option_trim_pin =
  let module Q =
    Codex_async_questions_layout_selection_turn_end_surface
  in
  let nbsp = "\194\160" in
  let ideo = "\227\128\128" in
  Q.split_option_text (nbsp ^ "yes" ^ ideo)
  = ("yes", None)
  && Q.split_option_text
       (ideo ^ "yes" ^ nbsp ^ "\n" ^ nbsp ^ "first" ^ ideo
        ^ "\n\n" ^ nbsp ^ "second" ^ nbsp ^ "\n\n")
     = ("yes", Some "first  second")
  && Q.split_option_text "yes\n   \n"
     = ("yes", None)
  && Q.split_option_text "yes\nfirst\nsecond"
     = ("yes", Some "first second")

let key_code_app_tests_slash_input_pin =
  List.length embodied_entries = 700
  && count_variant "Char" = 278
  && count_variant "Enter" = 102
  && count_variant "Esc" = 67
  && count_variant "Tab" = 64
  && count_variant "Down" = 31
  && count_variant "Left" = 30
  && count_variant "Up" = 30
  && count_variant "F" = 25
  && count_variant "Backspace" = 18
  && count_variant "Right" = 17
  && count_variant "End" = 8
  && count_variant "Insert" = 6
  && count_variant "PageDown" = 6
  && count_variant "Null" = 5
  && count_variant "Delete" = 5
  && count_variant "PageUp" = 3
  && count_variant "Home" = 2
  && count_variant "BackTab" = 2
  && count_variant "Modifier" = 1
  && List.length distinct_files = 41
  && (match embodied_entries with
      | (path, line, variant, arg, _) :: _ ->
          path = "src/app/tests.rs" && line = 4425
          && variant = "Char" && arg = "'-'"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, variant, arg, _ ->
          path
          = "src/bottom_pane/chat_composer/slash_input.rs"
          && line = 843 && variant = "Tab" && arg = ""
      | exception _ -> false)
  && count_category K.Character_key = 278
  && count_category K.Confirm_key = 102
  && count_category K.Cancel_key = 67
  && count_category K.Navigation_key = 127
  && count_category K.Editing_key = 29
  && count_category K.Focus_key = 66
  && count_category K.Function_key = 25
  && count_category K.Modifier_key = 1
  && count_category K.System_key = 0
  && count_category K.Placeholder_key = 5
  && List.for_all
       (fun (_, _, variant, arg, _) ->
         match K.category_of_variant variant with
         | K.Unknown_variant _ -> false
         | _ -> K.code_of_occurrence variant arg <> None)
       embodied_entries
  && turn_end_option_trim_pin
