(* Key-code occurrence semantics surface: first embodied
   chunk of the key-event branch census opened in
   completeness deepening round fifty-eight, after the
   attribute-occurrence residual cleared to zero in round
   fifty-seven.  Upstream codex-rs/tui at 52baeae.
   Census definition: every named-variant occurrence of
   crossterm KeyCode (regex (?<![A-Za-z0-9_])KeyCode::
   ([A-Za-z]+), so ModifierKeyCode:: and glob imports
   KeyCode::* are excluded) in .rs files under
   codex-rs/tui (src + tests), ordered by path, then
   line, then column: 7,416 occurrences in 399 files,
   24 variants.  This chunk embodies the first 700
   (src/activation_key_guard_tests.rs:8 KeyCode::Enter
   .. src/app/dots/reader_tests.rs:2031
   KeyCode::Char('u'); Char 268, Enter 103, Esc 93,
   Tab 42, Down 42, Right 23, F 23, BackTab 20,
   Left 18, Home 15, End 12, Up 12, PageDown 12,
   Backspace 10, PageUp 5, Delete 1, Modifier 1)
   across 39 files.  Each entry carries source, line,
   variant, parenthesised argument (empty when none)
   and the trimmed source line.  The classifier below
   gives every variant its semantic key category and
   maps it onto Codex_key.code; opening this census
   exposed that Null / Modifier / CapsLock / Menu /
   PrintScreen / ScrollLock / Pause (36 upstream
   occurrences) had no occx code variant at all, now
   added to codex_key.ml.  ococ overlap: tui_notty /
   tui_input key mapping registered only, no
   replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/activation_key_guard_tests.rs", 8, "Enter", "", "let key = key_hint::plain(KeyCode::Enter);");
  ("src/activation_key_guard_tests.rs", 65, "BackTab", "", "key_hint::plain(KeyCode::BackTab),");
  ("src/activation_key_guard_tests.rs", 69, "Tab", "", "let tab = key_hint::plain(KeyCode::Tab);");
  ("src/analytics/account_layout_tests.rs", 40, "Char", "char::from_digit(index as u32 + 1, /*radix*/ 10).unwrap()", "KeyCode::Char(char::from_digit(index as u32 + 1, /*radix*/ 10).unwrap()),");
  ("src/analytics/account_layout_tests.rs", 44, "Tab", "", "press(&mut view, KeyCode::Tab);");
  ("src/analytics/account_layout_tests.rs", 46, "BackTab", "", "press(&mut view, KeyCode::BackTab);");
  ("src/analytics/account_layout_tests.rs", 57, "Left", "", "press(&mut view, KeyCode::Left);");
  ("src/analytics/account_layout_tests.rs", 58, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics/account_layout_tests.rs", 59, "Char", "'r'", "press(&mut view, KeyCode::Char('r'));");
  ("src/analytics/account_layout_tests.rs", 61, "Char", "'g'", "press(&mut view, KeyCode::Char('g'));");
  ("src/analytics/account_layout_tests.rs", 89, "Char", "'r'", "press(&mut view, KeyCode::Char('r'));");
  ("src/analytics/account_layout_tests.rs", 105, "Char", "'2'", "press(&mut view, KeyCode::Char('2'));");
  ("src/analytics/account_layout_tests.rs", 106, "Char", "'r'", "press(&mut view, KeyCode::Char('r'));");
  ("src/analytics/account_layout_tests.rs", 125, "Char", "'3'", "press(&mut view, KeyCode::Char('3'));");
  ("src/analytics/account_layout_tests.rs", 128, "Char", "'m'", "press(&mut view, KeyCode::Char('m'));");
  ("src/analytics/account_layout_tests.rs", 244, "Char", "'R'", "press(&mut view, KeyCode::Char('R'));");
  ("src/analytics/account_layout_tests.rs", 280, "Char", "'g'", "press(&mut view, KeyCode::Char('g'));");
  ("src/analytics/account_layout_tests.rs", 282, "Char", "'g'", "press(&mut view, KeyCode::Char('g'));");
  ("src/analytics/account_layout_tests.rs", 300, "End", "", "press(&mut view, KeyCode::End);");
  ("src/analytics/account_layout_tests.rs", 302, "Char", "'g'", "press(&mut view, KeyCode::Char('g'));");
  ("src/analytics/account_layout_tests.rs", 319, "Char", "'6'", "press(&mut view, KeyCode::Char('6'));");
  ("src/analytics/account_layout_tests.rs", 368, "Char", "'6'", "press(&mut view, KeyCode::Char('6'));");
  ("src/analytics/account_layout_tests.rs", 384, "Char", "'6'", "press(&mut view, KeyCode::Char('6'));");
  ("src/analytics/chat_panel_tests.rs", 18, "Char", "'6'", "press(&mut view, KeyCode::Char('6'));");
  ("src/analytics/chat_panel_tests.rs", 24, "Char", "'r'", "press(&mut view, KeyCode::Char('r'));");
  ("src/analytics/chat_panel_tests.rs", 33, "Home", "", "for key in [KeyCode::Home, KeyCode::End, KeyCode::Enter] {");
  ("src/analytics/chat_panel_tests.rs", 33, "End", "", "for key in [KeyCode::Home, KeyCode::End, KeyCode::Enter] {");
  ("src/analytics/chat_panel_tests.rs", 33, "Enter", "", "for key in [KeyCode::Home, KeyCode::End, KeyCode::Enter] {");
  ("src/analytics/chat_panel_tests.rs", 46, "Char", "'r'", "press(&mut view, KeyCode::Char('r'));");
  ("src/analytics/chat_panel_tests.rs", 48, "Char", "'2'", "press(&mut view, KeyCode::Char('2'));");
  ("src/analytics/chat_panel_tests.rs", 49, "Char", "'r'", "press(&mut view, KeyCode::Char('r'));");
  ("src/analytics/chat_panel_tests.rs", 81, "Char", "'6'", "press(&mut view, KeyCode::Char('6'));");
  ("src/analytics/chat_panel_tests.rs", 82, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics/chat_panel_tests.rs", 96, "Char", "'a'", "press(&mut view, KeyCode::Char('a'));");
  ("src/analytics/chat_panel_tests.rs", 100, "Char", "'a'", "press(&mut view, KeyCode::Char('a'));");
  ("src/analytics/chat_panel_tests.rs", 116, "Char", "'6'", "press(&mut view, KeyCode::Char('6'));");
  ("src/analytics/chat_panel_tests.rs", 117, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics/chat_panel_tests.rs", 125, "Enter", "", "for key in [KeyCode::Enter, KeyCode::Right] {");
  ("src/analytics/chat_panel_tests.rs", 125, "Right", "", "for key in [KeyCode::Enter, KeyCode::Right] {");
  ("src/analytics/chat_panel_tests.rs", 143, "Esc", "", "press(&mut view, KeyCode::Esc);");
  ("src/analytics/chat_panel_tests.rs", 169, "Down", "", "(0, KeyCode::Down),");
  ("src/analytics/chat_panel_tests.rs", 170, "Up", "", "(1, KeyCode::Up),");
  ("src/analytics/chat_panel_tests.rs", 171, "End", "", "(0, KeyCode::End),");
  ("src/analytics/chat_panel_tests.rs", 172, "Home", "", "(2, KeyCode::Home),");
  ("src/analytics/chat_panel_tests.rs", 177, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics/chat_panel_tests.rs", 181, "Esc", "", "press(&mut view, KeyCode::Esc);");
  ("src/analytics/chat_panel_tests.rs", 202, "Char", "'a'", "press(&mut view, KeyCode::Char('a'));");
  ("src/analytics/chrome.rs", 91, "Char", "'?'", "crossterm::event::KeyCode::Char('?'),");
  ("src/analytics/chrome.rs", 102, "Tab", "", "crate::key_hint::shift(crossterm::event::KeyCode::Tab).display_label()");
  ("src/analytics/chrome.rs", 153, "Char", "'c'", "crate::key_hint::ctrl(crossterm::event::KeyCode::Char('c')).display_label()");
  ("src/analytics/connection_tests.rs", 234, "Char", "'R'", "crossterm::event::KeyCode::Char('R'),");
  ("src/analytics/consumer_refresh_tests.rs", 40, "Down", "", "press(&mut view, KeyCode::Down);");
  ("src/analytics/consumer_refresh_tests.rs", 41, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics/consumer_refresh_tests.rs", 45, "Up", "", "press(&mut view, KeyCode::Up);");
  ("src/analytics/consumer_refresh_tests.rs", 46, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics/consumer_refresh_tests.rs", 104, "Char", "'s'", "press(&mut view, KeyCode::Char('s'));");
  ("src/analytics/consumer_refresh_tests.rs", 123, "End", "", "press(&mut view, KeyCode::End);");
  ("src/analytics/consumer_refresh_tests.rs", 124, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics/consumer_refresh_tests.rs", 134, "Esc", "", "press(&mut view, KeyCode::Esc);");
  ("src/analytics/consumer_refresh_tests.rs", 136, "Esc", "", "press(&mut view, KeyCode::Esc);");
  ("src/analytics/controls.rs", 145, "Char", "'r'", "key_hint::plain(KeyCode::Char('r')).into(),");
  ("src/analytics/controls.rs", 167, "Char", "'g'", "key_hint::plain(KeyCode::Char('g')).into(),");
  ("src/analytics/controls.rs", 179, "Char", "'m'", "key_hint::plain(KeyCode::Char('m')).into(),");
  ("src/analytics/controls.rs", 192, "Char", "'s'", "key_hint::plain(KeyCode::Char('s')).into(),");
  ("src/analytics/dashboard_tests.rs", 35, "Char", "'z'", "press(&mut view, KeyCode::Char('z'));");
  ("src/analytics/dashboard_tests.rs", 39, "Left", "", "press(&mut view, KeyCode::Left);");
  ("src/analytics/dashboard_tests.rs", 67, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics/dashboard_tests.rs", 83, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics/dashboard_tests.rs", 85, "Char", "'z'", "press(&mut view, KeyCode::Char('z'));");
  ("src/analytics/dashboard_tests.rs", 87, "Esc", "", "press(&mut view, KeyCode::Esc);");
  ("src/analytics/mouse_tests.rs", 60, "Char", "'R'", "press(&mut view, KeyCode::Char('R'));");
  ("src/analytics/mouse_tests.rs", 92, "Char", "'z'", "press(&mut view, KeyCode::Char('z'));");
  ("src/analytics/mouse_tests.rs", 168, "Char", "'?'", "press(&mut view, KeyCode::Char('?'));");
  ("src/analytics/mouse_tests.rs", 175, "Esc", "", "press(&mut view, KeyCode::Esc);");
  ("src/analytics/navigation_tests.rs", 14, "Char", "alias", "press(&mut views[0], KeyCode::Char(alias));");
  ("src/analytics/navigation_tests.rs", 43, "Left", "", "('h', KeyCode::Left),");
  ("src/analytics/navigation_tests.rs", 44, "Left", "", "('h', KeyCode::Left),");
  ("src/analytics/navigation_tests.rs", 45, "Right", "", "('l', KeyCode::Right),");
  ("src/analytics/navigation_tests.rs", 46, "Down", "", "('j', KeyCode::Down),");
  ("src/analytics/navigation_tests.rs", 47, "Up", "", "('k', KeyCode::Up),");
  ("src/analytics/navigation_tests.rs", 103, "Right", "", "('l', KeyCode::Right),");
  ("src/analytics/navigation_tests.rs", 104, "Down", "", "('j', KeyCode::Down),");
  ("src/analytics/navigation_tests.rs", 105, "Up", "", "('k', KeyCode::Up),");
  ("src/analytics/navigation_tests.rs", 106, "Left", "", "('h', KeyCode::Left),");
  ("src/analytics/navigation_tests.rs", 107, "Down", "", "('j', KeyCode::Down),");
  ("src/analytics/navigation_tests.rs", 142, "Left", "", "('h', KeyCode::Left),");
  ("src/analytics/navigation_tests.rs", 143, "Right", "", "('l', KeyCode::Right),");
  ("src/analytics/navigation_tests.rs", 144, "Down", "", "('j', KeyCode::Down),");
  ("src/analytics/navigation_tests.rs", 145, "Down", "", "('j', KeyCode::Down),");
  ("src/analytics/navigation_tests.rs", 146, "Up", "", "('k', KeyCode::Up),");
  ("src/analytics/navigation_tests.rs", 183, "Right", "", "('l', KeyCode::Right),");
  ("src/analytics/navigation_tests.rs", 184, "Left", "", "('h', KeyCode::Left),");
  ("src/analytics/navigation_tests.rs", 185, "Right", "", "('l', KeyCode::Right),");
  ("src/analytics/navigation_tests.rs", 186, "Down", "", "('j', KeyCode::Down),");
  ("src/analytics/navigation_tests.rs", 187, "Right", "", "('l', KeyCode::Right),");
  ("src/analytics/navigation_tests.rs", 188, "Up", "", "('k', KeyCode::Up),");
  ("src/analytics/navigation_tests.rs", 217, "Tab", "", "KeyCode::Tab");
  ("src/analytics/navigation_tests.rs", 219, "Char", "binding.chars().next().unwrap()", "KeyCode::Char(binding.chars().next().unwrap())");
  ("src/analytics/navigation_tests.rs", 254, "Char", "'?'", "view.handle_key(KeyEvent::new(KeyCode::Char('?'), modifiers));");
  ("src/analytics/navigation_tests.rs", 270, "Char", "alias", "press(&mut view, KeyCode::Char(alias));");
  ("src/analytics/navigation_tests.rs", 286, "Char", "alias", "press(&mut view, KeyCode::Char(alias));");
  ("src/analytics/navigation_tests.rs", 293, "Char", "'h'", "press(&mut view, KeyCode::Char('h'));");
  ("src/analytics/navigation_tests.rs", 295, "Char", "'l'", "press(&mut view, KeyCode::Char('l'));");
  ("src/analytics/navigation_tests.rs", 309, "Char", "alias", "view.handle_key(KeyEvent::new(KeyCode::Char(alias), modifiers));");
  ("src/analytics/navigation_tests.rs", 314, "Char", "alias", "..KeyEvent::new(KeyCode::Char(alias), KeyModifiers::NONE)");
  ("src/analytics/navigation_tests.rs", 321, "Char", "alias", "..KeyEvent::new(KeyCode::Char(alias), KeyModifiers::NONE)");
  ("src/analytics/plan_tests.rs", 63, "Char", "'z'", "for code in [KeyCode::Char('z'), KeyCode::Right] {");
  ("src/analytics/plan_tests.rs", 63, "Right", "", "for code in [KeyCode::Char('z'), KeyCode::Right] {");
  ("src/analytics/plan_tests.rs", 67, "Enter", "", "view.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/analytics/plan_tests.rs", 70, "Char", "'?'", "view.handle_key(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/analytics/plan_tests.rs", 72, "Esc", "", "view.handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/analytics/plan_tests.rs", 77, "PageUp", "", "view.handle_key(KeyEvent::new(KeyCode::PageUp, KeyModifiers::NONE));");
  ("src/analytics/plan_tests.rs", 81, "Char", "'z'", "for code in [KeyCode::Char('z'), KeyCode::Enter] {");
  ("src/analytics/plan_tests.rs", 81, "Enter", "", "for code in [KeyCode::Char('z'), KeyCode::Enter] {");
  ("src/analytics/plan_tests.rs", 86, "Char", "'?'", "view.handle_key(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/analytics/plan_tests.rs", 88, "Esc", "", "view.handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/analytics/plan_tests.rs", 110, "PageDown", "", "view.handle_key(KeyEvent::new(KeyCode::PageDown, KeyModifiers::NONE));");
  ("src/analytics/plan_tests.rs", 124, "Enter", "", "view.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/analytics/plan_tests.rs", 125, "Right", "", "view.handle_key(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE));");
  ("src/analytics/plan_tests.rs", 126, "Enter", "", "view.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/analytics/plan_tests.rs", 251, "Enter", "", "view.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/analytics/plan_tests.rs", 252, "Esc", "", "view.handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/analytics/plan_tests.rs", 254, "Esc", "", "view.handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/analytics/plan_tests.rs", 272, "Enter", "", "view.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/analytics/plan_tests.rs", 273, "Down", "", "view.handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/analytics/plan_tests.rs", 282, "Right", "", "for code in [KeyCode::Right, KeyCode::Tab, KeyCode::BackTab] {");
  ("src/analytics/plan_tests.rs", 282, "Tab", "", "for code in [KeyCode::Right, KeyCode::Tab, KeyCode::BackTab] {");
  ("src/analytics/plan_tests.rs", 282, "BackTab", "", "for code in [KeyCode::Right, KeyCode::Tab, KeyCode::BackTab] {");
  ("src/analytics/redesign_tests.rs", 30, "PageDown", "", "press(&mut view, KeyCode::PageDown);");
  ("src/analytics/redesign_tests.rs", 33, "BackTab", "", "press(&mut view, KeyCode::BackTab);");
  ("src/analytics/redesign_tests.rs", 36, "PageDown", "", "press(&mut view, KeyCode::PageDown);");
  ("src/analytics/redesign_tests.rs", 38, "Tab", "", "press(&mut view, KeyCode::Tab);");
  ("src/analytics/redesign_tests.rs", 47, "Char", "'?'", "view.handle_key(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::SHIFT));");
  ("src/analytics/redesign_tests.rs", 53, "PageDown", "", "press(&mut view, KeyCode::PageDown);");
  ("src/analytics/redesign_tests.rs", 56, "Esc", "", "press(&mut view, KeyCode::Esc);");
  ("src/analytics/redesign_tests.rs", 61, "Char", "'?'", "press(&mut view, KeyCode::Char('?'));");
  ("src/analytics/redesign_tests.rs", 63, "Char", "'?'", "press(&mut view, KeyCode::Char('?'));");
  ("src/analytics/redesign_tests.rs", 65, "Char", "'z'", "press(&mut view, KeyCode::Char('z'));");
  ("src/analytics/redesign_tests.rs", 68, "Char", "'?'", "press(&mut view, KeyCode::Char('?'));");
  ("src/analytics/redesign_tests.rs", 69, "Esc", "", "press(&mut view, KeyCode::Esc);");
  ("src/analytics/redesign_tests.rs", 74, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics/redesign_tests.rs", 89, "Char", "'z'", "press(&mut view, KeyCode::Char('z'));");
  ("src/analytics/redesign_tests.rs", 91, "Char", "'7'", "press(&mut view, KeyCode::Char('7'));");
  ("src/analytics/summary_tests.rs", 29, "Char", "'g'", "press(&mut view, KeyCode::Char('g'));");
  ("src/analytics/summary_tests.rs", 32, "Tab", "", "press(&mut view, KeyCode::Tab);");
  ("src/analytics/summary_tests.rs", 33, "BackTab", "", "press(&mut view, KeyCode::BackTab);");
  ("src/analytics/summary_tests.rs", 35, "Char", "'g'", "press(&mut view, KeyCode::Char('g'));");
  ("src/analytics/summary_tests.rs", 45, "End", "", "press(&mut view, KeyCode::End);");
  ("src/analytics/summary_tests.rs", 48, "Home", "", "press(&mut view, KeyCode::Home);");
  ("src/analytics/summary_tests.rs", 50, "Esc", "", "press(&mut view, KeyCode::Esc);");
  ("src/analytics/summary_tests.rs", 98, "Char", "'g'", "press(&mut view, KeyCode::Char('g'));");
  ("src/analytics/summary_tests.rs", 99, "Tab", "", "press(&mut view, KeyCode::Tab);");
  ("src/analytics/summary_tests.rs", 102, "BackTab", "", "press(&mut view, KeyCode::BackTab);");
  ("src/analytics/summary_tests.rs", 143, "Char", "'g'", "press(&mut view, KeyCode::Char('g'));");
  ("src/analytics/tool_panel_tests.rs", 14, "Left", "", "press(&mut view, KeyCode::Left);");
  ("src/analytics/tool_panel_tests.rs", 15, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics/tool_panel_tests.rs", 26, "Char", "'r'", "press(&mut view, KeyCode::Char('r'));");
  ("src/analytics/tool_panel_tests.rs", 35, "Char", "'r'", "press(&mut view, KeyCode::Char('r'));");
  ("src/analytics/tool_panel_tests.rs", 60, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics/tool_panel_tests.rs", 62, "Left", "", "press(&mut view, KeyCode::Left);");
  ("src/analytics.rs", 299, "Char", "'q'", "if key_hint::plain(KeyCode::Char('q')).is_press(key)");
  ("src/analytics.rs", 300, "Char", "'c'", "|| key_hint::ctrl(KeyCode::Char('c')).is_press(key)");
  ("src/analytics.rs", 305, "Char", "' '", "let action = if key_hint::plain(KeyCode::Char(' ')).is_press(key) {");
  ("src/analytics.rs", 314, "Char", "'h'", "KeyCode::Char('h') => KeyCode::Left,");
  ("src/analytics.rs", 314, "Left", "", "KeyCode::Char('h') => KeyCode::Left,");
  ("src/analytics.rs", 315, "Char", "'l'", "KeyCode::Char('l') => KeyCode::Right,");
  ("src/analytics.rs", 315, "Right", "", "KeyCode::Char('l') => KeyCode::Right,");
  ("src/analytics.rs", 336, "Char", "'?'", "&& (key_hint::plain(KeyCode::Char('?')).is_press(key)");
  ("src/analytics.rs", 337, "Char", "'?'", "|| key_hint::shift(KeyCode::Char('?')).is_press(key))");
  ("src/analytics.rs", 353, "Char", "'z'", "if key_hint::plain(KeyCode::Char('z')).is_press(key)");
  ("src/analytics.rs", 363, "Char", "'R'", "if key_hint::plain(KeyCode::Char('R')).is_press(key) {");
  ("src/analytics.rs", 368, "Char", "'a'", "&& key_hint::plain(KeyCode::Char('a')).is_press(key)");
  ("src/analytics.rs", 374, "Char", "'m'", "&& key_hint::plain(KeyCode::Char('m')).is_press(key)");
  ("src/analytics.rs", 379, "Char", "'r'", "if key_hint::plain(KeyCode::Char('r')).is_press(key)");
  ("src/analytics.rs", 385, "Char", "'g'", "if key_hint::plain(KeyCode::Char('g')).is_press(key)");
  ("src/analytics.rs", 401, "Char", "n @ '1'..='7'", "KeyCode::Char(n @ '1'..='7') if key.modifiers.is_empty() => {");
  ("src/analytics.rs", 404, "Tab", "", "KeyCode::Tab => Some(visible[(current + 1) % visible.len()]),");
  ("src/analytics.rs", 405, "BackTab", "", "KeyCode::BackTab => Some(visible[(current + visible.len() - 1) % visible.len()]),");
  ("src/analytics.rs", 425, "Char", "'s'", "&& key_hint::plain(KeyCode::Char('s')).is_press(key)");
  ("src/analytics_tests.rs", 69, "Char", "'r'", "press(&mut view, KeyCode::Char('r'));");
  ("src/analytics_tests.rs", 71, "Home", "", "press(&mut view, KeyCode::Home);");
  ("src/analytics_tests.rs", 74, "Right", "", "press(&mut view, KeyCode::Right);");
  ("src/analytics_tests.rs", 92, "Char", "'2'", "press(&mut view, KeyCode::Char('2'));");
  ("src/analytics_tests.rs", 94, "Left", "", "press(&mut view, KeyCode::Left);");
  ("src/analytics_tests.rs", 104, "Char", "'g'", "press(&mut view, KeyCode::Char('g'));");
  ("src/analytics_tests.rs", 275, "Char", "'2'", "press(&mut view, KeyCode::Char('2'));");
  ("src/analytics_tests.rs", 276, "Home", "", "press(&mut view, KeyCode::Home);");
  ("src/analytics_tests.rs", 280, "Right", "", "vec![KeyCode::Right, KeyCode::Enter],");
  ("src/analytics_tests.rs", 280, "Enter", "", "vec![KeyCode::Right, KeyCode::Enter],");
  ("src/analytics_tests.rs", 281, "Right", "", "vec![KeyCode::Right],");
  ("src/analytics_tests.rs", 339, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics_tests.rs", 355, "Char", "'2'", "press(&mut view, KeyCode::Char('2'));");
  ("src/analytics_tests.rs", 374, "Char", "'2'", "press(&mut view, KeyCode::Char('2'));");
  ("src/analytics_tests.rs", 378, "Home", "", "press(&mut view, KeyCode::Home);");
  ("src/analytics_tests.rs", 380, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics_tests.rs", 409, "Right", "", "press(&mut view, KeyCode::Right);");
  ("src/analytics_tests.rs", 412, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics_tests.rs", 422, "Char", "'r'", "press(&mut view, KeyCode::Char('r'));");
  ("src/analytics_tests.rs", 502, "Char", "'g'", "press(&mut view, KeyCode::Char('g'));");
  ("src/analytics_tests.rs", 503, "Down", "", "press(&mut view, KeyCode::Down);");
  ("src/analytics_tests.rs", 504, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics_tests.rs", 557, "Left", "", "press(&mut view, KeyCode::Left);");
  ("src/analytics_tests.rs", 592, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics_tests.rs", 596, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics_tests.rs", 600, "Right", "", "press(&mut view, KeyCode::Right);");
  ("src/analytics_tests.rs", 607, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics_tests.rs", 620, "Char", "'6'", "press(&mut view, KeyCode::Char('6'));");
  ("src/analytics_tests.rs", 621, "Enter", "", "press(&mut view, KeyCode::Enter);");
  ("src/analytics_tests.rs", 631, "PageDown", "", "press(&mut view, KeyCode::PageDown);");
  ("src/analytics_tests.rs", 641, "Tab", "", "press(&mut view, KeyCode::Tab);");
  ("src/analytics_tests.rs", 642, "Char", "'6'", "press(&mut view, KeyCode::Char('6'));");
  ("src/analytics_tests.rs", 651, "Esc", "", "press(&mut view, KeyCode::Esc);");
  ("src/analytics_tests.rs", 659, "Esc", "", "press(&mut view, KeyCode::Esc);");
  ("src/app/agent_center/hints.rs", 31, "Tab", "", "[key_hint::plain(KeyCode::Tab), key_hint::shift(KeyCode::Tab)]");
  ("src/app/agent_center/hints.rs", 31, "Tab", "", "[key_hint::plain(KeyCode::Tab), key_hint::shift(KeyCode::Tab)]");
  ("src/app/agent_center/hints.rs", 80, "Up", "", "KeyCode::Up | KeyCode::Down | KeyCode::Char('j' | 'k'),");
  ("src/app/agent_center/hints.rs", 80, "Down", "", "KeyCode::Up | KeyCode::Down | KeyCode::Char('j' | 'k'),");
  ("src/app/agent_center/hints.rs", 80, "Char", "'j' | 'k'", "KeyCode::Up | KeyCode::Down | KeyCode::Char('j' | 'k'),");
  ("src/app/agent_center/hints.rs", 97, "Char", "'c'", ".push(Shortcut::new(key_hint::ctrl(KeyCode::Char('c')), \"Quit\"));");
  ("src/app/agent_center/hints.rs", 175, "Char", "'?'", ".is_pressed(KeyEvent::new(KeyCode::Char('?'), modifiers))");
  ("src/app/agent_center/hints.rs", 183, "Tab", "", "&& self.search_sort_key(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE))");
  ("src/app/agent_center/input.rs", 81, "Backspace", "", "&& !(code == KeyCode::Backspace && modifiers.is_empty())");
  ("src/app/agent_center/input.rs", 87, "Tab", "", "key.code == KeyCode::Tab");
  ("src/app/agent_center/input.rs", 146, "Char", "'?'", "let toggle_help = key.code == KeyCode::Char('?')");
  ("src/app/agent_center/input.rs", 177, "Tab", "", "if key.code == KeyCode::Tab");
  ("src/app/agent_center_tests.rs", 126, "Tab", "", "view.handle_key_event(KeyCode::Tab.into()); // Needs you");
  ("src/app/agent_center_tests.rs", 127, "Tab", "", "view.handle_key_event(KeyCode::Tab.into()); // Working");
  ("src/app/agent_center_tests.rs", 141, "Tab", "", "view.handle_key_event(KeyCode::Tab.into()); // Ready");
  ("src/app/agent_center_tests.rs", 212, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agent_center_tests.rs", 215, "Enter", "", "view.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agent_center_tests.rs", 216, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 284, "Home", "", "view.handle_key_event(KeyCode::Home.into());");
  ("src/app/agent_center_tests.rs", 286, "Down", "", "view.handle_key_event(KeyCode::Down.into());");
  ("src/app/agent_center_tests.rs", 288, "Down", "", "view.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::SHIFT));");
  ("src/app/agent_center_tests.rs", 290, "Up", "", "view.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::SHIFT));");
  ("src/app/agent_center_tests.rs", 292, "Up", "", "view.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::SHIFT));");
  ("src/app/agent_center_tests.rs", 294, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agent_center_tests.rs", 298, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 300, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agent_center_tests.rs", 302, "Tab", "", "view.handle_key_event(KeyCode::Tab.into());");
  ("src/app/agent_center_tests.rs", 304, "Tab", "", "view.handle_key_event(KeyCode::Tab.into());");
  ("src/app/agent_center_tests.rs", 305, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 317, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agent_center_tests.rs", 320, "Down", "", "view.handle_key_event(KeyCode::Down.into());");
  ("src/app/agent_center_tests.rs", 323, "Enter", "", "view.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agent_center_tests.rs", 335, "Home", "", "dock.handle_key_event(KeyCode::Home.into());");
  ("src/app/agent_center_tests.rs", 359, "Char", "'G'", "center.handle_key_event(KeyCode::Char('G').into());");
  ("src/app/agent_center_tests.rs", 362, "Home", "", "center.handle_key_event(KeyCode::Home.into());");
  ("src/app/agent_center_tests.rs", 365, "End", "", "center.handle_key_event(KeyCode::End.into());");
  ("src/app/agent_center_tests.rs", 366, "Enter", "", "view().handle_key_event(KeyCode::Enter.into());");
  ("src/app/agent_center_tests.rs", 589, "Char", "'?'", "view.handle_key_event(KeyCode::Char('?').into());");
  ("src/app/agent_center_tests.rs", 593, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 595, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agent_center_tests.rs", 606, "Tab", "", "view.handle_key_event(KeyCode::Tab.into()); // Needs you hides Alpha before the next paint.");
  ("src/app/agent_center_tests.rs", 610, "BackTab", "", "view.handle_key_event(KeyCode::BackTab.into());");
  ("src/app/agent_center_tests.rs", 662, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agent_center_tests.rs", 667, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 671, "Tab", "", "view.handle_key_event(KeyCode::Tab.into());");
  ("src/app/agent_center_tests.rs", 676, "Tab", "", "view.handle_key_event(KeyCode::Tab.into());");
  ("src/app/agent_center_tests.rs", 678, "BackTab", "", "view.handle_key_event(KeyEvent::new(KeyCode::BackTab, KeyModifiers::SHIFT));");
  ("src/app/agent_center_tests.rs", 679, "BackTab", "", "view.handle_key_event(KeyEvent::new(KeyCode::BackTab, KeyModifiers::SHIFT));");
  ("src/app/agent_center_tests.rs", 796, "Down", "", "view.handle_key_event(KeyCode::Down.into());");
  ("src/app/agent_center_tests.rs", 858, "Char", "'x'", "let stop = KeyEvent::from(KeyCode::Char('x'));");
  ("src/app/agent_center_tests.rs", 968, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agent_center_tests.rs", 987, "Char", "'?'", "view.handle_key_event(KeyCode::Char('?').into());");
  ("src/app/agent_center_tests.rs", 989, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 1015, "Char", "'?'", "view.handle_key_event(KeyCode::Char('?').into());");
  ("src/app/agent_center_tests.rs", 1017, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 1018, "Char", "'r'", "view.handle_key_event(KeyCode::Char('r').into());");
  ("src/app/agent_center_tests.rs", 1020, "Char", "'r'", "view.handle_key_event(KeyCode::Char('r').into());");
  ("src/app/agent_center_tests.rs", 1023, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 1026, "PageDown", "", "view.handle_key_event(KeyCode::PageDown.into());");
  ("src/app/agent_center_tests.rs", 1033, "PageUp", "", "view.handle_key_event(KeyCode::PageUp.into());");
  ("src/app/agent_center_tests.rs", 1035, "PageUp", "", "view.handle_key_event(KeyCode::PageUp.into());");
  ("src/app/agent_center_tests.rs", 1040, "Char", "'f'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('f'), KeyModifiers::CONTROL));");
  ("src/app/agent_center_tests.rs", 1050, "PageDown", "", "view.handle_key_event(KeyCode::PageDown.into());");
  ("src/app/agent_center_tests.rs", 1057, "PageUp", "", "view.handle_key_event(KeyCode::PageUp.into());");
  ("src/app/agent_center_tests.rs", 1094, "PageDown", "", "view.handle_key_event(KeyCode::PageDown.into());");
  ("src/app/agent_center_tests.rs", 1098, "Char", "'g'", "view.handle_key_event(KeyCode::Char('g').into());");
  ("src/app/agent_center_tests.rs", 1100, "Char", "'g'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('g'), KeyModifiers::SHIFT));");
  ("src/app/agent_center_tests.rs", 1104, "Home", "", "view.handle_key_event(KeyCode::Home.into());");
  ("src/app/agent_center_tests.rs", 1107, "PageDown", "", "view.handle_key_event(KeyCode::PageDown.into());");
  ("src/app/agent_center_tests.rs", 1113, "PageDown", "", "view.handle_key_event(KeyCode::PageDown.into());");
  ("src/app/agent_center_tests.rs", 1116, "PageUp", "", "view.handle_key_event(KeyCode::PageUp.into());");
  ("src/app/agent_center_tests.rs", 1124, "Char", "'?'", "view.handle_key_event(KeyCode::Char('?').into());");
  ("src/app/agent_center_tests.rs", 1127, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 1128, "PageDown", "", "view.handle_key_event(KeyCode::PageDown.into());");
  ("src/app/agent_center_tests.rs", 1136, "Home", "", "for code in [KeyCode::Home, KeyCode::Down, KeyCode::Down] {");
  ("src/app/agent_center_tests.rs", 1136, "Down", "", "for code in [KeyCode::Home, KeyCode::Down, KeyCode::Down] {");
  ("src/app/agent_center_tests.rs", 1136, "Down", "", "for code in [KeyCode::Home, KeyCode::Down, KeyCode::Down] {");
  ("src/app/agent_center_tests.rs", 1177, "Down", "", "(KeyEvent::new(KeyCode::Down, KeyModifiers::SHIFT), 102),");
  ("src/app/agent_center_tests.rs", 1178, "Char", "'J'", "(KeyCode::Char('J').into(), 104),");
  ("src/app/agent_center_tests.rs", 1179, "Char", "'j'", "(KeyEvent::new(KeyCode::Char('j'), KeyModifiers::SHIFT), 105),");
  ("src/app/agent_center_tests.rs", 1180, "Char", "'J'", "(KeyCode::Char('J').into(), 105),");
  ("src/app/agent_center_tests.rs", 1181, "Char", "'K'", "(KeyCode::Char('K').into(), 104),");
  ("src/app/agent_center_tests.rs", 1182, "Up", "", "(KeyEvent::new(KeyCode::Up, KeyModifiers::SHIFT), 102),");
  ("src/app/agent_center_tests.rs", 1183, "Down", "", "(KeyCode::Down.into(), 103),");
  ("src/app/agent_center_tests.rs", 1184, "Char", "'K'", "(KeyCode::Char('K').into(), 102),");
  ("src/app/agent_center_tests.rs", 1185, "Char", "'K'", "(KeyCode::Char('K').into(), 100),");
  ("src/app/agent_center_tests.rs", 1186, "Char", "'k'", "(KeyEvent::new(KeyCode::Char('k'), KeyModifiers::SHIFT), 100),");
  ("src/app/agent_center_tests.rs", 1191, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agent_center_tests.rs", 1192, "Char", "'J'", "view.handle_key_event(KeyCode::Char('J').into());");
  ("src/app/agent_center_tests.rs", 1194, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 1195, "Char", "'r'", "view.handle_key_event(KeyCode::Char('r').into());");
  ("src/app/agent_center_tests.rs", 1196, "F", "8", "view.handle_key_event(KeyCode::F(8).into());");
  ("src/app/agent_center_tests.rs", 1214, "Char", "key", "view.handle_key_event(KeyCode::Char(key).into());");
  ("src/app/agent_center_tests.rs", 1235, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 1261, "Esc", "", "for key in [KeyCode::Esc, KeyCode::Enter] {");
  ("src/app/agent_center_tests.rs", 1261, "Enter", "", "for key in [KeyCode::Esc, KeyCode::Enter] {");
  ("src/app/agent_center_tests.rs", 1265, "Esc", "", "if key == KeyCode::Esc {");
  ("src/app/agent_center_tests.rs", 1267, "Tab", "", "view.handle_key_event(KeyCode::Tab.into());");
  ("src/app/agent_center_tests.rs", 1270, "Char", "'r'", "view.handle_key_event(KeyCode::Char('r').into());");
  ("src/app/agent_center_tests.rs", 1277, "Enter", "", "if key == KeyCode::Enter {");
  ("src/app/agent_center_tests.rs", 1279, "Esc", "", "KeyCode::Esc,");
  ("src/app/agent_center_tests.rs", 1280, "Char", "'0'", "KeyCode::Char('0'),");
  ("src/app/agent_center_tests.rs", 1281, "Char", "'c'", "KeyCode::Char('c'),");
  ("src/app/agent_center_tests.rs", 1282, "Char", "'w'", "KeyCode::Char('w'),");
  ("src/app/agent_center_tests.rs", 1288, "Char", "'!'", "view.handle_key_event(KeyCode::Char('!').into());");
  ("src/app/agent_center_tests.rs", 1290, "Esc", "", "if key == KeyCode::Esc {");
  ("src/app/agent_center_tests.rs", 1295, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 1298, "Enter", "", "if key == KeyCode::Enter {");
  ("src/app/agent_center_tests.rs", 1323, "Enter", "", "retry.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agent_center_tests.rs", 1338, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 1390, "Tab", "", "view.handle_key_event(KeyCode::Tab.into());");
  ("src/app/agent_center_tests.rs", 1392, "BackTab", "", "view.handle_key_event(KeyEvent::new(KeyCode::BackTab, KeyModifiers::SHIFT));");
  ("src/app/agent_center_tests.rs", 1393, "Tab", "", "view.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::SHIFT));");
  ("src/app/agent_center_tests.rs", 1399, "Tab", "", "view.handle_key_event(KeyCode::Tab.into());");
  ("src/app/agent_center_tests.rs", 1402, "Char", "'?'", "KeyEvent::new_with_kind(KeyCode::Char('?'), KeyModifiers::NONE, KeyEventKind::Repeat);");
  ("src/app/agent_center_tests.rs", 1404, "Char", "'?'", "view.handle_key_event(KeyCode::Char('?').into());");
  ("src/app/agent_center_tests.rs", 1405, "End", "", "view.handle_key_event(KeyCode::End.into());");
  ("src/app/agent_center_tests.rs", 1407, "Home", "", "view.handle_key_event(KeyCode::Home.into());");
  ("src/app/agent_center_tests.rs", 1420, "PageDown", "", "view.handle_key_event(KeyCode::PageDown.into());");
  ("src/app/agent_center_tests.rs", 1432, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 1436, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 1455, "Char", "editor_key", "view.handle_key_event(KeyCode::Char(editor_key).into());");
  ("src/app/agent_center_tests.rs", 1463, "Char", "'q'", "view.handle_key_event(KeyCode::Char('q').into());");
  ("src/app/agent_center_tests.rs", 1474, "Tab", "", "(\"tab\", KeyEvent::from(KeyCode::Tab)),");
  ("src/app/agent_center_tests.rs", 1475, "Char", "'?'", "(\"?\", KeyEvent::from(KeyCode::Char('?'))),");
  ("src/app/agent_center_tests.rs", 1478, "Char", "'?'", "KeyEvent::new(KeyCode::Char('?'), KeyModifiers::SHIFT),");
  ("src/app/agent_center_tests.rs", 1480, "F", "9", "(\"f9\", KeyEvent::from(KeyCode::F(9))),");
  ("src/app/agent_center_tests.rs", 1481, "Enter", "", "(\"enter\", KeyEvent::from(KeyCode::Enter)),");
  ("src/app/agent_center_tests.rs", 1492, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 1494, "Char", "'?'", "if key.code == KeyCode::Char('?') {");
  ("src/app/agent_center_tests.rs", 1497, "Enter", "", "if key.code == KeyCode::Enter {");
  ("src/app/agent_center_tests.rs", 1499, "Char", "'?'", "view.handle_key_event(KeyCode::Char('?').into());");
  ("src/app/agent_center_tests.rs", 1507, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 1509, "F", "9", "view.handle_key_event(KeyCode::F(9).into());");
  ("src/app/agent_center_tests.rs", 1516, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agent_center_tests.rs", 1571, "Char", "'?'", "view.handle_key_event(KeyCode::Char('?').into());");
  ("src/app/agent_center_tests.rs", 1611, "Char", "'/'", "for key in [KeyCode::Char('/'), KeyCode::F(3)] {");
  ("src/app/agent_center_tests.rs", 1611, "F", "3", "for key in [KeyCode::Char('/'), KeyCode::F(3)] {");
  ("src/app/agent_center_tests.rs", 1618, "Char", "'g'", "view.handle_key_event(KeyCode::Char('g').into());");
  ("src/app/agent_center_tests.rs", 1620, "Backspace", "", "view.handle_key_event(KeyCode::Backspace.into());");
  ("src/app/agent_center_tests.rs", 1621, "Tab", "", "view.handle_key_event(KeyCode::Tab.into());");
  ("src/app/agent_center_tests.rs", 1625, "BackTab", "", "view.handle_key_event(KeyCode::BackTab.into());");
  ("src/app/agent_center_tests.rs", 1627, "Tab", "", "view.handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::SHIFT));");
  ("src/app/agent_center_tests.rs", 1629, "Tab", "", "view.handle_key_event(KeyCode::Tab.into());");
  ("src/app/agent_center_tests.rs", 1630, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 1635, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agent_center_tests.rs", 1638, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 1676, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agent_center_tests.rs", 1712, "Delete", "", "view.handle_key_event(KeyCode::Delete.into());");
  ("src/app/agent_center_tests.rs", 1714, "Enter", "", "view.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agent_center_tests.rs", 1742, "Char", "key", "view.handle_key_event(KeyCode::Char(key).into());");
  ("src/app/agent_center_tests.rs", 1745, "Backspace", "", "view.handle_key_event(KeyCode::Backspace.into());");
  ("src/app/agent_center_tests.rs", 1754, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 1813, "Char", "'J'", "view.handle_key_event(KeyCode::Char('J').into());");
  ("src/app/agent_center_tests.rs", 1819, "Char", "'K'", "view.handle_key_event(KeyCode::Char('K').into());");
  ("src/app/agent_center_tests.rs", 1821, "Down", "", "view.handle_key_event(KeyCode::Down.into());");
  ("src/app/agent_center_tests.rs", 1822, "Enter", "", "view.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agent_center_tests.rs", 1823, "Enter", "", "view.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agent_center_tests.rs", 1833, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agent_center_tests.rs", 1933, "Char", "'x'", "let prefix = KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL);");
  ("src/app/agent_center_tests.rs", 1934, "Char", "'a'", "for key in [prefix, KeyCode::Char('a').into()] {");
  ("src/app/agent_center_tests.rs", 2010, "F", "12", "app.keymap.app.select_transcript = vec![crate::key_hint::plain(KeyCode::F(12))];");
  ("src/app/agent_center_tests.rs", 2011, "F", "12", "Box::pin(app.handle_workspace_key(&mut tui, &mut server, KeyCode::F(12).into())).await;");
  ("src/app/agent_center_tests.rs", 2032, "Tab", "", "TuiEvent::Key(KeyCode::Tab.into())");
  ("src/app/agent_center_tests.rs", 2046, "BackTab", "", "for key in [KeyCode::BackTab, KeyCode::Enter] {");
  ("src/app/agent_center_tests.rs", 2046, "Enter", "", "for key in [KeyCode::BackTab, KeyCode::Enter] {");
  ("src/app/agent_center_tests.rs", 2171, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into())");
  ("src/app/agent_center_tests.rs", 2190, "Backspace", "", "TuiEvent::Key(KeyCode::Backspace.into()),");
  ("src/app/agent_center_tests.rs", 2221, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into())");
  ("src/app/agent_center_tests.rs", 2244, "F", "12", "for key in [KeyCode::F(12), KeyCode::Char('a')] {");
  ("src/app/agent_center_tests.rs", 2244, "Char", "'a'", "for key in [KeyCode::F(12), KeyCode::Char('a')] {");
  ("src/app/agent_center_tests.rs", 2254, "Char", "ch", "|ch| KeyEvent::new_with_kind(KeyCode::Char(ch), KeyModifiers::NONE, KeyEventKind::Repeat);");
  ("src/app/agent_center_tests.rs", 2268, "F", "10", "TuiEvent::Key(KeyCode::F(10).into())");
  ("src/app/agent_center_tests.rs", 2276, "F", "11", "for key in [KeyCode::F(11), KeyCode::Char('g')] {");
  ("src/app/agent_center_tests.rs", 2276, "Char", "'g'", "for key in [KeyCode::F(11), KeyCode::Char('g')] {");
  ("src/app/agent_center_tests.rs", 2288, "F", "12", "for key in [KeyCode::F(12), KeyCode::Char('c')] {");
  ("src/app/agent_center_tests.rs", 2288, "Char", "'c'", "for key in [KeyCode::F(12), KeyCode::Char('c')] {");
  ("src/app/agent_center_tests.rs", 2341, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agent_center_tests.rs", 2343, "Char", "'a'", "let group_key = crate::key_hint::ctrl(KeyCode::Char('a')).display_label();");
  ("src/app/agent_center_tests.rs", 2349, "Tab", "", "view.handle_key_event(KeyCode::Tab.into());");
  ("src/app/agent_center_tests.rs", 2359, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agent_center_tests.rs", 2360, "Char", "'r'", "view.handle_key_event(KeyCode::Char('r').into());");
  ("src/app/agent_center_tests.rs", 2367, "Char", "'a'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::CONTROL));");
  ("src/app/agent_center_tests.rs", 2372, "Tab", "", "view.handle_key_event(KeyCode::Tab.into());");
  ("src/app/agent_center_tests.rs", 2397, "Char", "'r'", "KeyCode::Char('r'),");
  ("src/app/agent_center_tests.rs", 2398, "Esc", "", "KeyCode::Esc,");
  ("src/app/agent_center_tests.rs", 2399, "Char", "'0'", "KeyCode::Char('0'),");
  ("src/app/agent_center_tests.rs", 2400, "Char", "'2'", "KeyCode::Char('2'),");
  ("src/app/agent_center_tests.rs", 2409, "Char", "ch", "view.handle_key_event(KeyCode::Char(ch).into());");
  ("src/app/agents_overview.rs", 370, "Left", "", "if key != crate::key_hint::plain(crossterm::event::KeyCode::Left)");
  ("src/app/agents_overview.rs", 371, "Esc", "", "&& key != crate::key_hint::plain(crossterm::event::KeyCode::Esc)");
  ("src/app/agents_overview_action_progress_tests.rs", 82, "End", "", "tui::TuiEvent::Key(KeyCode::End.into()),");
  ("src/app/agents_overview_action_progress_tests.rs", 84, "Esc", "", "tui::TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/agents_overview_action_progress_tests.rs", 85, "Enter", "", "tui::TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/agents_overview_action_progress_tests.rs", 86, "Char", "'n'", "tui::TuiEvent::Key(KeyCode::Char('n').into()),");
  ("src/app/agents_overview_actions_tests.rs", 67, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_actions_tests.rs", 280, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_actions_tests.rs", 398, "Char", "key", "app.chat_widget.handle_key_event(KeyCode::Char(key).into());");
  ("src/app/agents_overview_actions_tests.rs", 451, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_actions_tests.rs", 452, "Char", "'/'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('/'), KeyModifiers::NONE));");
  ("src/app/agents_overview_actions_tests.rs", 462, "F", "key", "view.handle_key_event(KeyCode::F(key).into());");
  ("src/app/agents_overview_actions_tests.rs", 469, "F", "8", "view.handle_key_event(KeyCode::F(8).into());");
  ("src/app/agents_overview_actions_tests.rs", 473, "F", "7", "view.handle_key_event(KeyCode::F(7).into());");
  ("src/app/agents_overview_actions_tests.rs", 478, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_actions_tests.rs", 563, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_actions_tests.rs", 565, "Down", "", "view.handle_key_event(KeyCode::Down.into());");
  ("src/app/agents_overview_actions_tests.rs", 612, "Char", "'r'", "app.chat_widget.handle_key_event(KeyCode::Char('r').into());");
  ("src/app/agents_overview_actions_tests.rs", 614, "F", "5", "app.chat_widget.handle_key_event(KeyCode::F(5).into());");
  ("src/app/agents_overview_actions_tests.rs", 619, "Char", "'2'", "app.chat_widget.handle_key_event(KeyCode::Char('2').into());");
  ("src/app/agents_overview_actions_tests.rs", 621, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_actions_tests.rs", 707, "Char", "'a'", "single_task_overview(&app, thread_id).handle_key_event(KeyCode::Char('a').into());");
  ("src/app/agents_overview_actions_tests.rs", 715, "Char", "'2'", "let key = TuiEvent::Key(KeyCode::Char('2').into());");
  ("src/app/agents_overview_actions_tests.rs", 838, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_actions_tests.rs", 1186, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_actions_tests.rs", 1188, "Down", "", "view.handle_key_event(KeyCode::Down.into());");
  ("src/app/agents_overview_actions_tests.rs", 1295, "F", "7", "KeyCode::F(7)");
  ("src/app/agents_overview_actions_tests.rs", 1297, "Char", "'h'", "KeyCode::Char('h')");
  ("src/app/agents_overview_actions_tests.rs", 1308, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_actions_tests.rs", 1311, "Down", "", "view.handle_key_event(KeyCode::Down.into());");
  ("src/app/agents_overview_actions_tests.rs", 1414, "Char", "'r'", "view.handle_key_event(KeyCode::Char('r').into());");
  ("src/app/agents_overview_actions_tests.rs", 1418, "F", "7", "app.chat_widget.handle_key_event(KeyCode::F(7).into());");
  ("src/app/agents_overview_actions_tests.rs", 1430, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_actions_tests.rs", 1462, "Char", "'h'", ".handle_key_event(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::NONE));");
  ("src/app/agents_overview_actions_tests.rs", 1570, "Char", "'a'", "AgentsOverviewAction::Archive => KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE),");
  ("src/app/agents_overview_actions_tests.rs", 1571, "Backspace", "", "AgentsOverviewAction::Delete => KeyCode::Backspace.into(),");
  ("src/app/agents_overview_actions_tests.rs", 1731, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_actions_tests.rs", 1842, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_actions_tests.rs", 1881, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_actions_tests.rs", 1891, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/agents_overview_actions_tests.rs", 1892, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_actions_tests.rs", 1947, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_actions_tests.rs", 1948, "Char", "'2'", "app.chat_widget.handle_key_event(KeyCode::Char('2').into());");
  ("src/app/agents_overview_actions_tests.rs", 2017, "Char", "editor", "view.handle_key_event(KeyCode::Char(editor).into());");
  ("src/app/agents_overview_actions_tests.rs", 2018, "Char", "'f'", "view.handle_key_event(KeyCode::Char('f').into());");
  ("src/app/agents_overview_actions_tests.rs", 2026, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_actions_tests.rs", 2028, "Char", "'f'", "view.handle_key_event(KeyCode::Char('f').into());");
  ("src/app/agents_overview_discovery_tests.rs", 47, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_discovery_tests.rs", 62, "Char", "character", "view.handle_key_event(KeyCode::Char(character).into());");
  ("src/app/agents_overview_discovery_tests.rs", 106, "Char", "'b'", "view.handle_key_event(KeyCode::Char('b').into());");
  ("src/app/agents_overview_discovery_tests.rs", 567, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_discovery_tests.rs", 617, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_discovery_tests.rs", 661, "Char", "'/'", "app.chat_widget.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_discovery_tests.rs", 703, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_discovery_tests.rs", 705, "Enter", "", "view.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_discovery_tests.rs", 730, "Char", "'u'", "Box::pin(app.handle_key_event(&mut tui, server, KeyCode::Char('u').into())).await;");
  ("src/app/agents_overview_discovery_tests.rs", 747, "Char", "'r'", "Box::pin(app.handle_key_event(&mut tui, server, KeyCode::Char('r').into())).await;");
  ("src/app/agents_overview_discovery_tests.rs", 765, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_discovery_tests.rs", 897, "Esc", "", "for key in [KeyCode::Esc, KeyCode::Enter] {");
  ("src/app/agents_overview_discovery_tests.rs", 897, "Enter", "", "for key in [KeyCode::Esc, KeyCode::Enter] {");
  ("src/app/agents_overview_discovery_tests.rs", 898, "Enter", "", "if key == KeyCode::Enter {");
  ("src/app/agents_overview_discovery_tests.rs", 905, "Esc", "", "if key == KeyCode::Esc {");
  ("src/app/agents_overview_discovery_tests.rs", 927, "Enter", "", "if key == KeyCode::Enter {");
  ("src/app/agents_overview_discovery_tests.rs", 966, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut cloud, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/agents_overview_discovery_tests.rs", 1571, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/agents_overview_discovery_tests.rs", 1573, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_discovery_tests.rs", 2203, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_discovery_tests.rs", 2219, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_discovery_tests.rs", 2221, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_discovery_tests.rs", 2224, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_discovery_tests.rs", 2232, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_discovery_tests.rs", 2236, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_discovery_tests.rs", 2247, "Tab", "", "view.handle_key_event(KeyCode::Tab.into());");
  ("src/app/agents_overview_discovery_tests.rs", 2265, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_discovery_tests.rs", 2405, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_discovery_tests.rs", 2407, "Char", "c", "view.handle_key_event(KeyCode::Char(c).into());");
  ("src/app/agents_overview_discovery_tests.rs", 2419, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_discovery_tests.rs", 2441, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_discovery_tests.rs", 2507, "Enter", "", "view.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_discovery_tests.rs", 2518, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_discovery_tests.rs", 2722, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_discovery_tests.rs", 2783, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_tests.rs", 43, "Char", "key", "view.handle_key_event(KeyCode::Char(key).into());");
  ("src/app/agents_overview_tests.rs", 304, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_tests.rs", 524, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/agents_overview_tests.rs", 525, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_tests.rs", 650, "Char", "'n'", "view.handle_key_event(KeyCode::Char('n').into());");
  ("src/app/agents_overview_tests.rs", 679, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_tests.rs", 692, "Char", "'p'", "app.chat_widget.handle_key_event(KeyCode::Char('p').into());");
  ("src/app/agents_overview_tests.rs", 699, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_tests.rs", 708, "Char", "'p'", "app.chat_widget.handle_key_event(KeyCode::Char('p').into());");
  ("src/app/agents_overview_tests.rs", 885, "Right", "", "app.chat_widget.handle_key_event(KeyCode::Right.into());");
  ("src/app/agents_overview_tests.rs", 892, "Down", "", "view.handle_key_event(KeyCode::Down.into());");
  ("src/app/agents_overview_tests.rs", 894, "Right", "", "app.chat_widget.handle_key_event(KeyCode::Right.into());");
  ("src/app/agents_overview_tests.rs", 905, "Char", "'l'", "let key = KeyCode::Char('l');");
  ("src/app/agents_overview_tests.rs", 914, "Char", "'a'", "let other = KeyCode::Char('a').into();");
  ("src/app/agents_overview_tests.rs", 941, "Char", "'?'", "app.chat_widget.handle_key_event(KeyCode::Char('?').into());");
  ("src/app/agents_overview_tests.rs", 949, "Char", "'?'", "app.chat_widget.handle_key_event(KeyCode::Char('?').into());");
  ("src/app/agents_overview_tests.rs", 951, "Char", "'l'", "app.chat_widget.handle_key_event(KeyCode::Char('l').into());");
  ("src/app/agents_overview_tests.rs", 954, "Char", "'l'", "matches!(rx.try_recv(), Ok(AppEvent::GuardAgentsTaskKey(key)) if key == crate::key_hint::plain(KeyCode::Char('l')))");
  ("src/app/agents_overview_tests.rs", 989, "Char", "pressed", "KeyCode::Char(pressed),");
  ("src/app/agents_overview_tests.rs", 998, "Char", "pressed", "view.handle_key_event(KeyCode::Char(pressed).into());");
  ("src/app/agents_overview_tests.rs", 1014, "Char", "'r'", "view.handle_key_event(KeyCode::Char('r').into());");
  ("src/app/agents_overview_tests.rs", 1015, "Char", "'l'", "view.handle_key_event(KeyCode::Char('l').into());");
  ("src/app/agents_overview_tests.rs", 1017, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_tests.rs", 1018, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_tests.rs", 1020, "Char", "'l'", "view.handle_key_event(KeyCode::Char('l').into());");
  ("src/app/agents_overview_tests.rs", 1044, "Char", "'l'", "view.handle_key_event(KeyCode::Char('l').into());");
  ("src/app/agents_overview_tests.rs", 1065, "Char", "'r'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::NONE));");
  ("src/app/agents_overview_tests.rs", 1066, "Right", "", "view.handle_key_event(KeyCode::Right.into());");
  ("src/app/agents_overview_tests.rs", 1075, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_tests.rs", 1081, "Right", "", "view.handle_key_event(KeyCode::Right.into());");
  ("src/app/agents_overview_tests.rs", 1082, "Char", "'n'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('n'), KeyModifiers::NONE));");
  ("src/app/agents_overview_tests.rs", 1084, "Right", "", "view.handle_key_event(KeyCode::Right.into());");
  ("src/app/agents_overview_tests.rs", 2510, "Char", "'g'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('g'), KeyModifiers::CONTROL));");
  ("src/app/agents_overview_tests.rs", 2522, "Up", "", "(KeyCode::Up, 3),");
  ("src/app/agents_overview_tests.rs", 2523, "Down", "", "(KeyCode::Down, 1),");
  ("src/app/agents_overview_tests.rs", 2524, "Down", "", "(KeyCode::Down, 2),");
  ("src/app/agents_overview_tests.rs", 2525, "Down", "", "(KeyCode::Down, 4),");
  ("src/app/agents_overview_tests.rs", 2620, "Char", "'/'", "action_view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_tests.rs", 2626, "Enter", "", "action_view.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_tests.rs", 2774, "F", "10", "view.handle_key_event(KeyEvent::new(KeyCode::F(10), KeyModifiers::NONE));");
  ("src/app/agents_overview_tests.rs", 2777, "Char", "key", "view.handle_key_event(KeyCode::Char(key).into());");
  ("src/app/agents_overview_tests.rs", 2782, "F", "6", "view.handle_key_event(KeyEvent::new(KeyCode::F(6), KeyModifiers::NONE));");
  ("src/app/agents_overview_tests.rs", 2788, "F", "8", "view.handle_key_event(KeyEvent::new(KeyCode::F(8), KeyModifiers::NONE));");
  ("src/app/agents_overview_tests.rs", 2794, "F", "10", "view.handle_key_event(KeyEvent::new(KeyCode::F(10), KeyModifiers::NONE));");
  ("src/app/agents_overview_tests.rs", 2799, "Enter", "", "view.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/agents_overview_tests.rs", 2813, "F", "6", "view.handle_key_event(KeyCode::F(6).into());");
  ("src/app/agents_overview_tests.rs", 2816, "F", "7", "view.handle_key_event(KeyCode::F(7).into());");
  ("src/app/agents_overview_tests.rs", 2844, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_tests.rs", 2880, "Esc", "", "for code in [KeyCode::Esc, KeyCode::Char('d'), KeyCode::Char('d')] {");
  ("src/app/agents_overview_tests.rs", 2880, "Char", "'d'", "for code in [KeyCode::Esc, KeyCode::Char('d'), KeyCode::Char('d')] {");
  ("src/app/agents_overview_tests.rs", 2880, "Char", "'d'", "for code in [KeyCode::Esc, KeyCode::Char('d'), KeyCode::Char('d')] {");
  ("src/app/agents_overview_tests.rs", 2901, "Char", "'p'", ".handle_key_event(KeyEvent::new(KeyCode::Char('p'), KeyModifiers::NONE));");
  ("src/app/agents_overview_tests.rs", 3060, "Down", "", "app.handle_workspace_key(&mut tui, &mut server, KeyCode::Down.into())");
  ("src/app/agents_overview_tests.rs", 3077, "Backspace", "", "app.chat_widget.handle_key_event(KeyCode::Backspace.into());");
  ("src/app/agents_overview_tests.rs", 3666, "Char", "'g'", "KeyEvent::new(KeyCode::Char('g'), KeyModifiers::CONTROL),");
  ("src/app/agents_overview_tests.rs", 3667, "Char", "'/'", "KeyEvent::new(KeyCode::Char('/'), KeyModifiers::NONE),");
  ("src/app/agents_overview_tests.rs", 3668, "Char", "'S'", "KeyEvent::new(KeyCode::Char('S'), KeyModifiers::NONE),");
  ("src/app/agents_overview_tests.rs", 3669, "Esc", "", "KeyCode::Esc.into(),");
  ("src/app/agents_overview_tests.rs", 3679, "Char", "'o'", ".handle_key_event(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::NONE));");
  ("src/app/agents_overview_tests.rs", 3719, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_tests.rs", 3720, "Char", "key", "view.handle_key_event(KeyEvent::new(KeyCode::Char(key), KeyModifiers::NONE));");
  ("src/app/agents_overview_tests.rs", 3754, "Char", "'o'", ".handle_key_event(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::NONE));");
  ("src/app/agents_overview_tests.rs", 3814, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/agents_overview_tests.rs", 3975, "Esc", "", ".handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/app/agents_overview_tests.rs", 4060, "Tab", "", ".handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/app/agents_overview_tests.rs", 4088, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/agents_overview_tests.rs", 4228, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/agents_overview_tests.rs", 4337, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_tests.rs", 4362, "Right", "", "app.chat_widget.handle_key_event(KeyCode::Right.into());");
  ("src/app/agents_overview_tests.rs", 4393, "Left", "", "for key in [KeyCode::Left, KeyCode::Esc] {");
  ("src/app/agents_overview_tests.rs", 4393, "Esc", "", "for key in [KeyCode::Left, KeyCode::Esc] {");
  ("src/app/agents_overview_tests.rs", 4427, "Char", "'r'", "Box::pin(app.handle_key_event(&mut tui, &mut server, KeyCode::Char('r').into())).await;");
  ("src/app/agents_overview_tests.rs", 4480, "Char", "'r'", "Box::pin(app.handle_key_event(&mut tui, &mut server, KeyCode::Char('r').into())).await;");
  ("src/app/agents_overview_tests.rs", 4501, "Char", "'/'", "view.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_tests.rs", 4632, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/agents_overview_tests.rs", 4724, "Char", "'/'", "search.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/agents_overview_tests.rs", 4732, "Esc", "", "search.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_tests.rs", 4745, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_tests.rs", 4747, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/agents_overview_tests.rs", 4976, "Char", "'g'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('g'), KeyModifiers::CONTROL));");
  ("src/app/agents_overview_tests.rs", 5049, "Char", "'p'", "view.handle_key_event(KeyCode::Char('p').into());");
  ("src/app/agents_overview_tests.rs", 5051, "Char", "'p'", "view.handle_key_event(KeyCode::Char('p').into());");
  ("src/app/agents_overview_tests.rs", 5054, "Char", "'n'", "view.handle_key_event(KeyCode::Char('n').into());");
  ("src/app/agents_overview_tests.rs", 5058, "Char", "'w'", "view.handle_key_event(KeyCode::Char('w').into());");
  ("src/app/agents_overview_tests.rs", 5062, "Char", "'g'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('g'), KeyModifiers::CONTROL));");
  ("src/app/agents_overview_tests.rs", 5072, "Char", "'r'", "view.handle_key_event(KeyCode::Char('r').into());");
  ("src/app/agents_overview_tests.rs", 5074, "Char", "character", "view.handle_key_event(KeyCode::Char(character).into());");
  ("src/app/agents_overview_tests.rs", 5077, "Enter", "", "view.handle_key_event(KeyCode::Enter.into());");
  ("src/app/agents_overview_tests.rs", 5082, "Char", "'n'", "empty.handle_key_event(KeyCode::Char('n').into());");
  ("src/app/agents_overview_view.rs", 432, "Char", "ch", "let key = KeyCode::Char(ch).into();");
  ("src/app/agents_overview_view.rs", 955, "BackTab", "", "if key.code == KeyCode::BackTab {");
  ("src/app/agents_overview_view.rs", 956, "Tab", "", "key.code = KeyCode::Tab;");
  ("src/app/agents_overview_view.rs", 969, "Backspace", "", "if key.code == KeyCode::Backspace");
  ("src/app/agents_overview_view.rs", 980, "Char", "character", "&& let KeyCode::Char(character) = key.code");
  ("src/app/agents_overview_view.rs", 1174, "Backspace", "", "} else if key.code == KeyCode::Backspace {");
  ("src/app/cloud_environments_tests.rs", 35, "Char", "", "for key in \"rust\".chars().map(KeyCode::Char) {");
  ("src/app/cloud_environments_tests.rs", 38, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/cloud_environments_tests.rs", 54, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/cloud_open.rs", 194, "Esc", "", "if key.code != KeyCode::Esc && !crate::key_hint::ctrl(KeyCode::Char('c')).is_press(*key)");
  ("src/app/cloud_open.rs", 194, "Char", "'c'", "if key.code != KeyCode::Esc && !crate::key_hint::ctrl(KeyCode::Char('c')).is_press(*key)");
  ("src/app/cloud_open.rs", 205, "Char", "'c'", "let exit = matches!(event, TuiEvent::Key(key) if crate::key_hint::ctrl(KeyCode::Char('c')).is_press(key));");
  ("src/app/cloud_open.rs", 213, "Esc", "", "&& (key.code == KeyCode::Esc || self.keymap.app.open_agents.is_pressed(key)))");
  ("src/app/cloud_open_tests.rs", 50, "Home", "", "assert!(opening.reader.navigate_pager(KeyCode::Home.into()));");
  ("src/app/cloud_open_tests.rs", 56, "End", "", "assert!(opening.reader.navigate_pager(KeyCode::End.into()));");
  ("src/app/cloud_open_tests.rs", 58, "Up", "", "assert!(opening.reader.navigate_pager(KeyCode::Up.into()));");
  ("src/app/cloud_open_tests.rs", 69, "Enter", "", "input.send(TuiEvent::Key(KeyCode::Enter.into())).unwrap();");
  ("src/app/cloud_open_tests.rs", 70, "Esc", "", "input.send(TuiEvent::Key(KeyCode::Esc.into())).unwrap();");
  ("src/app/cloud_open_tests.rs", 81, "Char", "'x'", "KeyCode::Char('x'),");
  ("src/app/cloud_open_tests.rs", 86, "Char", "'a'", "app.handle_cloud_open_event(&mut tui, TuiEvent::Key(KeyCode::Char('a').into()))");
  ("src/app/cloud_open_tests.rs", 103, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/cloud_open_tests.rs", 104, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/cloud_switch_wait.rs", 85, "Char", "'c'", "&& crate::key_hint::ctrl(KeyCode::Char('c')).is_press(key)");
  ("src/app/cloud_switch_wait.rs", 105, "Esc", "", "Some(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE))");
  ("src/app/composer_hints_tests.rs", 65, "Left", "", "app.keymap.chat.edit_queued_message = vec![crate::key_hint::shift(KeyCode::Left)];");
  ("src/app/composer_hints_tests.rs", 70, "Tab", "", ".handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/app/composer_hints_tests.rs", 145, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/composer_hints_tests.rs", 197, "Esc", "", "let escape = KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE);");
  ("src/app/composer_hints_tests.rs", 198, "Char", "'?'", "let toggle = KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE);");
  ("src/app/composer_hints_tests.rs", 229, "Char", "' '", "&TuiEvent::Key(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL)),");
  ("src/app/composer_hints_tests.rs", 255, "Char", "'?'", "for key in [KeyCode::Char('?'), KeyCode::Tab] {");
  ("src/app/composer_hints_tests.rs", 255, "Tab", "", "for key in [KeyCode::Char('?'), KeyCode::Tab] {");
  ("src/app/composer_hints_tests.rs", 276, "Modifier", "crossterm::event::ModifierKeyCode::LeftShift", "KeyCode::Modifier(crossterm::event::ModifierKeyCode::LeftShift),");
  ("src/app/config_panel_tests.rs", 18, "Enter", "", "crate::key_hint::plain(KeyCode::Enter),");
  ("src/app/config_panel_tests.rs", 182, "Char", "'a'", "app.chat_widget.handle_key_event(KeyCode::Char('a').into());");
  ("src/app/config_panel_tests.rs", 205, "Char", "'b'", "app.chat_widget.handle_key_event(KeyCode::Char('b').into());");
  ("src/app/config_panel_tests.rs", 234, "Char", "'/'", "app.chat_widget.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/config_panel_tests.rs", 238, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/config_panel_tests.rs", 294, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/config_panel_tests.rs", 295, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/config_panel_tests.rs", 304, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/config_panel_tests.rs", 335, "Char", "shortcut", ".handle_key_event(KeyCode::Char(shortcut).into());");
  ("src/app/config_panel_tests.rs", 347, "Char", "'1'", "app.chat_widget.handle_key_event(KeyCode::Char('1').into());");
  ("src/app/config_panel_tests.rs", 360, "Char", "'2'", "app.chat_widget.handle_key_event(KeyCode::Char('2').into());");
  ("src/app/config_panel_tests.rs", 383, "Char", "'1'", "app.chat_widget.handle_key_event(KeyCode::Char('1').into());");
  ("src/app/config_panel_tests.rs", 384, "Char", "'2'", "app.chat_widget.handle_key_event(KeyCode::Char('2').into());");
  ("src/app/config_panel_tests.rs", 392, "Char", "'2'", "app.chat_widget.handle_key_event(KeyCode::Char('2').into());");
  ("src/app/config_panel_tests.rs", 416, "Right", "", "app.chat_widget.handle_key_event(KeyCode::Right.into());");
  ("src/app/config_panel_tests.rs", 417, "Char", "'/'", "app.chat_widget.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/config_panel_tests.rs", 419, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/config_panel_tests.rs", 428, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/config_panel_tests.rs", 430, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/config_persistence.rs", 1603, "BackTab", "", ".handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/app/config_persistence.rs", 1614, "BackTab", "", ".handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/app/config_persistence.rs", 1620, "BackTab", "", ".handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/app/config_persistence.rs", 1650, "BackTab", "", ".handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/app/config_persistence.rs", 1672, "BackTab", "", ".handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/app/config_persistence.rs", 1677, "BackTab", "", ".handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/app/conversation_workspace.rs", 352, "Esc", "", "view.handle_key_event(KeyCode::Esc.into());");
  ("src/app/conversation_workspace.rs", 412, "Char", "'c'", "if crate::key_hint::ctrl(KeyCode::Char('c')).is_press(key) {");
  ("src/app/daemon_menu_tests.rs", 110, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/daemon_menu_tests.rs", 113, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/daemon_menu_tests.rs", 132, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/daemon_menu_tests.rs", 136, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/daemon_menu_tests.rs", 137, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/daemon_menu_tests.rs", 162, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/daemon_menu_tests.rs", 163, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/daemon_menu_tests.rs", 164, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/daemon_menu_tests.rs", 209, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/daemon_menu_tests.rs", 212, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/daemon_menu_tests.rs", 213, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/daemon_menu_tests.rs", 227, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/daemon_menu_tests.rs", 228, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/daemon_menu_tests.rs", 229, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/daemon_menu_tests.rs", 252, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/daemon_menu_tests.rs", 255, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/daemon_menu_tests.rs", 260, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/daemon_menu_tests.rs", 264, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/daemon_menu_tests.rs", 265, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/daemon_menu_tests.rs", 280, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/daemon_menu_tests.rs", 292, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/daemon_menu_tests.rs", 320, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/dots/automation_tests.rs", 186, "Char", "'s'", ".handle_select_mode_key(KeyCode::Char('s').into(), cells);");
  ("src/app/dots/directory_tests.rs", 60, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/dots/directory_tests.rs", 406, "F", "7", "app.handle_workspace_key(&mut tui, &mut server, KeyCode::F(7).into())");
  ("src/app/dots/directory_tests.rs", 556, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/dots/directory_tests.rs", 611, "End", "", "app.handle_workspace_key(&mut tui, &mut server, KeyCode::End.into())");
  ("src/app/dots/directory_tests.rs", 615, "Enter", "", "app.handle_workspace_key(&mut tui, &mut server, KeyCode::Enter.into())");
  ("src/app/dots/directory_tests.rs", 628, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/dots/directory_tests.rs", 657, "Enter", "", "app.handle_workspace_key(&mut tui, &mut server, KeyCode::Enter.into())");
  ("src/app/dots/directory_tests.rs", 823, "Home", "", "view.handle_key_event(KeyCode::Home.into());");
  ("src/app/dots/directory_tests.rs", 824, "Down", "", "view.handle_key_event(KeyCode::Down.into());");
  ("src/app/dots/directory_tests.rs", 825, "Enter", "", "view.handle_key_event(KeyCode::Enter.into());");
  ("src/app/dots/mod.rs", 140, "Esc", "", "&& key.code == KeyCode::Esc");
  ("src/app/dots/reactions.rs", 68, "Esc", "", "if key.code == KeyCode::Esc");
  ("src/app/dots/reactions.rs", 89, "Char", "'+'", "if key.code != KeyCode::Char('+')");
  ("src/app/dots/reader_tests.rs", 175, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/dots/reader_tests.rs", 211, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/dots/reader_tests.rs", 213, "Char", "c", "let key = |c| TuiEvent::Key(KeyCode::Char(c).into());");
  ("src/app/dots/reader_tests.rs", 334, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/dots/reader_tests.rs", 461, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/dots/reader_tests.rs", 576, "Esc", "", "let esc = || TuiEvent::Key(KeyCode::Esc.into());");
  ("src/app/dots/reader_tests.rs", 611, "Backspace", "", "TuiEvent::Key(KeyCode::Backspace.into()),");
  ("src/app/dots/reader_tests.rs", 612, "End", "", "TuiEvent::Key(KeyCode::End.into()),");
  ("src/app/dots/reader_tests.rs", 637, "Enter", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Enter.into())))");
  ("src/app/dots/reader_tests.rs", 661, "Enter", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Enter.into())))");
  ("src/app/dots/reader_tests.rs", 668, "Tab", "", "key(KeyCode::Tab),");
  ("src/app/dots/reader_tests.rs", 669, "Tab", "", "key(KeyCode::Tab), // Held Tab on a press-only terminal.");
  ("src/app/dots/reader_tests.rs", 671, "Backspace", "", "key(KeyCode::Backspace),");
  ("src/app/dots/reader_tests.rs", 672, "Left", "", "key(KeyCode::Left),");
  ("src/app/dots/reader_tests.rs", 673, "Left", "", "key(KeyCode::Left),");
  ("src/app/dots/reader_tests.rs", 674, "Left", "", "key(KeyCode::Left),");
  ("src/app/dots/reader_tests.rs", 675, "Char", "'c'", "key(KeyCode::Char('c')),");
  ("src/app/dots/reader_tests.rs", 676, "End", "", "key(KeyCode::End),");
  ("src/app/dots/reader_tests.rs", 692, "Char", "'r'", "key(KeyCode::Char('r')),");
  ("src/app/dots/reader_tests.rs", 719, "Enter", "", "for event in [key(KeyCode::Enter), key(KeyCode::Tab), key(KeyCode::Enter)] {");
  ("src/app/dots/reader_tests.rs", 719, "Tab", "", "for event in [key(KeyCode::Enter), key(KeyCode::Tab), key(KeyCode::Enter)] {");
  ("src/app/dots/reader_tests.rs", 719, "Enter", "", "for event in [key(KeyCode::Enter), key(KeyCode::Tab), key(KeyCode::Enter)] {");
  ("src/app/dots/reader_tests.rs", 825, "Char", "'?'", "reader.handle_event(&mut tui, TuiEvent::Key(KeyCode::Char('?').into()))?;");
  ("src/app/dots/reader_tests.rs", 832, "Char", "'?'", "reader.handle_event(&mut tui, TuiEvent::Key(KeyCode::Char('?').into()))?;");
  ("src/app/dots/reader_tests.rs", 880, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/dots/reader_tests.rs", 939, "Enter", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/dots/reader_tests.rs", 982, "Char", "'/'", "KeyCode::Char('/'),");
  ("src/app/dots/reader_tests.rs", 1744, "Home", "", "crate::tui::TuiEvent::Key(crossterm::event::KeyCode::Home.into()),");
  ("src/app/dots/reader_tests.rs", 1780, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/dots/reader_tests.rs", 2010, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/dots/reader_tests.rs", 2031, "Char", "'u'", ".handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ]

type key_category =
  | Character_key
  | Confirm_key
  | Cancel_key
  | Navigation_key
  | Editing_key
  | Focus_key
  | Function_key
  | Modifier_key
  | System_key
  | Placeholder_key
  | Unknown_variant of string

let category_of_variant = function
  | "Char" -> Character_key
  | "Enter" -> Confirm_key
  | "Esc" -> Cancel_key
  | "Up" | "Down" | "Left" | "Right" | "Home" | "End"
  | "PageUp" | "PageDown" ->
      Navigation_key
  | "Backspace" | "Delete" | "Insert" -> Editing_key
  | "Tab" | "BackTab" -> Focus_key
  | "F" -> Function_key
  | "Modifier" | "CapsLock" -> Modifier_key
  | "Menu" | "PrintScreen" | "ScrollLock" | "Pause" ->
      System_key
  | "Null" -> Placeholder_key
  | other -> Unknown_variant other

(* Map a census occurrence onto the occx key model.
   Char/F with a literal argument decode exactly; a
   computed argument (Char(ch), F(key)) keeps its source
   form in Text / Modifier so no occurrence is dropped. *)
let code_of_occurrence variant arg : Codex_key.code option =
  match variant with
  | "Char" ->
      if
        String.length arg = 3 && arg.[0] = '\''
        && arg.[2] = '\''
      then Some (Codex_key.Char arg.[1])
      else Some (Codex_key.Text arg)
  | "Enter" -> Some Codex_key.Enter
  | "Tab" -> Some Codex_key.Tab
  | "BackTab" -> Some Codex_key.Back_tab
  | "Esc" -> Some Codex_key.Esc
  | "Backspace" -> Some Codex_key.Backspace
  | "Delete" -> Some Codex_key.Delete
  | "Left" -> Some Codex_key.Left
  | "Right" -> Some Codex_key.Right
  | "Up" -> Some Codex_key.Up
  | "Down" -> Some Codex_key.Down
  | "Home" -> Some Codex_key.Home
  | "End" -> Some Codex_key.End
  | "PageUp" -> Some Codex_key.Page_up
  | "PageDown" -> Some Codex_key.Page_down
  | "Insert" -> Some Codex_key.Insert
  | "F" -> (
      match int_of_string_opt arg with
      | Some n -> Some (Codex_key.F n)
      | None -> Some (Codex_key.Text ("F(" ^ arg ^ ")")))
  | "Null" -> Some Codex_key.Null
  | "Modifier" -> Some (Codex_key.Modifier arg)
  | "CapsLock" -> Some Codex_key.Caps_lock
  | "Menu" -> Some Codex_key.Menu
  | "PrintScreen" -> Some Codex_key.Print_screen
  | "ScrollLock" -> Some Codex_key.Scroll_lock
  | "Pause" -> Some Codex_key.Pause
  | _ -> None

let count_variant variant =
  List.length
    (List.filter
       (fun (_, _, v, _, _) -> v = variant)
       embodied_entries)

let count_category category =
  List.length
    (List.filter
       (fun (_, _, v, _, _) ->
         category_of_variant v = category)
       embodied_entries)

let distinct_files =
  List.sort_uniq String.compare
    (List.map (fun (path, _, _, _, _) -> path) embodied_entries)

(* Production deviation fixed this round:
   bottom_pane/async_questions/state.rs advance_or_submit
   trims each answer with Rust str::trim (Unicode
   White_Space); Codex_async_question_picker_usage_surface
   .advance_or_submit trimmed draft text and choice labels
   with OCaml String.trim (ASCII whitespace only), so an
   NBSP / ideographic-space padded answer kept its padding
   in the submitted reply. *)
let async_answer_trim_pin =
  let module Q = Codex_async_question_picker_usage_surface in
  let page answer draft_text =
    { Q.message_id = "m"; Q.question_id = "q";
      Q.title = "t"; Q.options = None;
      Q.selected_idx = None; Q.answer; Q.queue_answer = false;
      Q.draft_text }
  in
  let q =
    { Q.state =
        { Q.pending =
            [ page Q.Answer_freeform
                "\194\160hi\227\128\128";
              page (Q.Answer_choice "\194\160") "" ];
          Q.current_idx = 1; Q.seen_ids = [];
          Q.answered_ids = []; Q.completed_turn = None;
          Q.async_turn_id = None; Q.async_turn_started_at = None;
          Q.expanded_saved = false };
      Q.expanded = true; Q.delivery_enabled = true;
      Q.needs_redraw = false; Q.queue_on_submit = false;
      Q.option_viewport = false; Q.submission = None }
  in
  let q, _effects =
    Q.advance_or_submit
      ~render_reply:(fun answers ->
        String.concat ","
          (List.map (fun (a, _, _) -> a) answers))
      ~char_count:String.length q
  in
  q.Q.submission = Some ("hi,", [ "q"; "q" ], false)

let key_code_activation_dots_reader_pin =
  List.length embodied_entries = 700
  && count_variant "Char" = 268
  && count_variant "Enter" = 103
  && count_variant "Esc" = 93
  && count_variant "Tab" = 42
  && count_variant "Down" = 42
  && count_variant "Right" = 23
  && count_variant "F" = 23
  && count_variant "BackTab" = 20
  && count_variant "Left" = 18
  && count_variant "Home" = 15
  && count_variant "End" = 12
  && count_variant "Up" = 12
  && count_variant "PageDown" = 12
  && count_variant "Backspace" = 10
  && count_variant "PageUp" = 5
  && count_variant "Delete" = 1
  && count_variant "Modifier" = 1
  && List.length distinct_files = 39
  && (match embodied_entries with
      | (path, line, variant, _, _) :: _ ->
          path = "src/activation_key_guard_tests.rs"
          && line = 8 && variant = "Enter"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, variant, arg, _ ->
          path = "src/app/dots/reader_tests.rs"
          && line = 2031 && variant = "Char"
          && arg = "'u'"
      | exception _ -> false)
  && count_category Character_key = 268
  && count_category Confirm_key = 103
  && count_category Cancel_key = 93
  && count_category Navigation_key = 139
  && count_category Editing_key = 11
  && count_category Focus_key = 62
  && count_category Function_key = 23
  && count_category Modifier_key = 1
  && count_category System_key = 0
  && count_category Placeholder_key = 0
  && List.for_all
       (fun (_, _, variant, arg, _) ->
         match category_of_variant variant with
         | Unknown_variant _ -> false
         | _ -> code_of_occurrence variant arg <> None)
       embodied_entries
  && code_of_occurrence "Null" "" = Some Codex_key.Null
  && code_of_occurrence "CapsLock" ""
     = Some Codex_key.Caps_lock
  && code_of_occurrence "Menu" "" = Some Codex_key.Menu
  && code_of_occurrence "PrintScreen" ""
     = Some Codex_key.Print_screen
  && code_of_occurrence "ScrollLock" ""
     = Some Codex_key.Scroll_lock
  && code_of_occurrence "Pause" "" = Some Codex_key.Pause
  && code_of_occurrence "Modifier"
       "crossterm::event::ModifierKeyCode::LeftShift"
     = Some
         (Codex_key.Modifier
            "crossterm::event::ModifierKeyCode::LeftShift")
  && code_of_occurrence "Char" "'u'"
     = Some (Codex_key.Char 'u')
  && code_of_occurrence "F" "12" = Some (Codex_key.F 12)
  && async_answer_trim_pin
