(* Key-code occurrence semantics surface: sixth embodied
   chunk of the key-event branch census opened in round
   fifty-eight.  Upstream codex-rs/tui at 52baeae; census
   definition in codex_key_code_census_registry (every
   named-variant KeyCode occurrence, path-component order,
   then line, then column; 7,416 in 399 files).  This
   chunk embodies occurrences 3,501..4,200
   (src/bottom_pane/mcp_server_elicitation.rs:2311
   KeyCode::Char('n') ..
   src/chatwidget/tests/app_server.rs:1533
   KeyCode::Right; Char 323, Esc 73, Enter 65, F 35,
   Backspace 29, Tab 29, Down 26, Left 17, PageDown 17,
   Modifier 14, Right 13, Up 11, End 11, Delete 9,
   Home 8, Insert 5, PageUp 5, Null 3, BackTab 2,
   CapsLock/Menu/PrintScreen/ScrollLock/Pause 1 each)
   across 52 files, each entry carrying source, line,
   variant, parenthesised argument and trimmed source
   line.  This chunk exhausts the Modifier, CapsLock,
   Menu, PrintScreen, ScrollLock and Pause heads.
   Category classification and the Codex_key.code mapping
   are reused from the round fifty-eight surface.  ococ
   overlap: tui_notty / tui_input key mapping registered
   only, no replacement. *)

module K = Codex_key_code_activation_to_dots_reader_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/bottom_pane/mcp_server_elicitation.rs", 2311, "Char", "'n'", "let next = KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL);");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2314, "Backspace", "", "overlay.handle_key_event(KeyCode::Backspace.into()); // Clear the optional tip");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2387, "Char", "'l'", "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('l'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2389, "Char", "'h'", "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2421, "Enter", "", "overlay.handle_key_event(KeyCode::Enter.into());");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2423, "Char", "'n'", "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2708, "F", "6", "overlay.handle_key_event(KeyCode::F(6).into());");
  ("src/bottom_pane/mcp_server_elicitation_consent_tests.rs", 38, "Char", "'\209\129'", "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('\209\129'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/mcp_server_elicitation_consent_tests.rs", 53, "Char", "'y'", "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::ALT));");
  ("src/bottom_pane/memories_settings_view.rs", 297, "Char", "' '", "code: KeyCode::Char(' '),");
  ("src/bottom_pane/memories_settings_view.rs", 456, "Char", "' '", "let mut spans = vec![key_hint::plain(KeyCode::Char(' ')).into(), \" toggle\".into()];");
  ("src/bottom_pane/mentions_v2/footer.rs", 16, "Enter", "", "(vec![KeyCode::Enter, KeyCode::Tab], \" insert \194\183 \"),");
  ("src/bottom_pane/mentions_v2/footer.rs", 16, "Tab", "", "(vec![KeyCode::Enter, KeyCode::Tab], \" insert \194\183 \"),");
  ("src/bottom_pane/mentions_v2/footer.rs", 17, "Esc", "", "(vec![KeyCode::Esc], \" close \194\183 \"),");
  ("src/bottom_pane/mentions_v2/footer.rs", 18, "Up", "", "(vec![KeyCode::Up, KeyCode::Down], \" select \194\183 \"),");
  ("src/bottom_pane/mentions_v2/footer.rs", 18, "Down", "", "(vec![KeyCode::Up, KeyCode::Down], \" select \194\183 \"),");
  ("src/bottom_pane/mentions_v2/footer.rs", 19, "Left", "", "(vec![KeyCode::Left, KeyCode::Right], \" filter\"),");
  ("src/bottom_pane/mentions_v2/footer.rs", 19, "Right", "", "(vec![KeyCode::Left, KeyCode::Right], \" filter\"),");
  ("src/bottom_pane/mod.rs", 1054, "Char", "'k'", "key_hint::plain(KeyCode::Char('k')).is_press(key_event);");
  ("src/bottom_pane/mod.rs", 1086, "Esc", "", "key_event.code == KeyCode::Esc && view.prefer_esc_to_handle_key_event();");
  ("src/bottom_pane/mod.rs", 1087, "Esc", "", "let cancel_handled = key_event.code == KeyCode::Esc");
  ("src/bottom_pane/mod.rs", 1216, "Char", "'c'", "self.show_quit_shortcut_hint(key_hint::ctrl(KeyCode::Char('c')));");
  ("src/bottom_pane/mod.rs", 1228, "Char", "'c'", "self.show_quit_shortcut_hint(key_hint::ctrl(KeyCode::Char('c')));");
  ("src/bottom_pane/mod.rs", 2047, "Esc", "", "&& key_hint::plain(KeyCode::Esc).is_press(key_event))");
  ("src/bottom_pane/mod.rs", 2049, "Esc", "", "&& !(key_event.code == KeyCode::Esc && self.composer.is_agent_command())");
  ("src/bottom_pane/mod.rs", 2280, "Enter", "", "&& key != key_hint::plain(KeyCode::Enter)");
  ("src/bottom_pane/mod.rs", 2281, "Backspace", "", "&& key != key_hint::plain(KeyCode::Backspace)");
  ("src/bottom_pane/mod.rs", 2816, "Esc", "", "self.composer_should_handle_vim_insert_escape(KeyCode::Esc.into()),");
  ("src/bottom_pane/mod.rs", 3107, "Char", "'a'", "pane.composer.handle_key_event(KeyCode::Char('a').into());");
  ("src/bottom_pane/mod.rs", 3111, "F", "7", "pane.composer.handle_key_event(KeyCode::F(7).into());");
  ("src/bottom_pane/mod.rs", 3157, "Char", "ch", "pane.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/bottom_pane/mod.rs", 3182, "Char", "ch", "covering.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/bottom_pane/mod.rs", 3224, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 3246, "Char", "'?'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 3249, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 3253, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 3292, "Char", "'2'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 3351, "F", "11", "let activation_key = crate::key_hint::plain(KeyCode::F(11));");
  ("src/bottom_pane/mod.rs", 3418, "Enter", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 3420, "Enter", "", "KeyCode::Enter,");
  ("src/bottom_pane/mod.rs", 3447, "Enter", "", "if key_event.code == KeyCode::Enter {");
  ("src/bottom_pane/mod.rs", 3505, "Char", "'r'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/mod.rs", 3515, "Char", "ch", "pane.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 3521, "Char", "ch", "pane.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 3601, "Down", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 3623, "Enter", "", "pane.handle_key_event(KeyCode::Enter.into());");
  ("src/bottom_pane/mod.rs", 3671, "Char", "'y'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 3672, "Char", "'a'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 3678, "Null", "", "KeyEvent::new(KeyCode::Null, KeyModifiers::NONE),");
  ("src/bottom_pane/mod.rs", 3704, "Char", "'y'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 3788, "Esc", "", "for code in [KeyCode::Esc, KeyCode::Char('0'), KeyCode::Char('2')] {");
  ("src/bottom_pane/mod.rs", 3788, "Char", "'0'", "for code in [KeyCode::Esc, KeyCode::Char('0'), KeyCode::Char('2')] {");
  ("src/bottom_pane/mod.rs", 3788, "Char", "'2'", "for code in [KeyCode::Esc, KeyCode::Char('0'), KeyCode::Char('2')] {");
  ("src/bottom_pane/mod.rs", 3800, "Esc", "", "for code in [KeyCode::Esc, KeyCode::Char('0'), KeyCode::Char('2')] {");
  ("src/bottom_pane/mod.rs", 3800, "Char", "'0'", "for code in [KeyCode::Esc, KeyCode::Char('0'), KeyCode::Char('2')] {");
  ("src/bottom_pane/mod.rs", 3800, "Char", "'2'", "for code in [KeyCode::Esc, KeyCode::Char('0'), KeyCode::Char('2')] {");
  ("src/bottom_pane/mod.rs", 3804, "Char", "'d'", "for code in [KeyCode::Char('d'), KeyCode::Char('w'), KeyCode::Enter] {");
  ("src/bottom_pane/mod.rs", 3804, "Char", "'w'", "for code in [KeyCode::Char('d'), KeyCode::Char('w'), KeyCode::Enter] {");
  ("src/bottom_pane/mod.rs", 3804, "Enter", "", "for code in [KeyCode::Char('d'), KeyCode::Char('w'), KeyCode::Enter] {");
  ("src/bottom_pane/mod.rs", 3809, "Char", "ch", "pane.handle_key_event(KeyCode::Char(ch).into());");
  ("src/bottom_pane/mod.rs", 3813, "Char", "'2'", "pane.handle_key_event(KeyCode::Char('2').into());");
  ("src/bottom_pane/mod.rs", 3822, "Char", "'x'", "let _ = pane.composer.handle_key_event(KeyCode::Char('x').into());");
  ("src/bottom_pane/mod.rs", 3848, "Enter", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 3907, "Enter", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 3943, "Char", "'n'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('n'), KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 4051, "Enter", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 4338, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 4399, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 4452, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 4490, "Esc", "", "KeyCode::Esc,");
  ("src/bottom_pane/mod.rs", 4495, "Esc", "", "KeyCode::Esc,");
  ("src/bottom_pane/mod.rs", 4530, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 4538, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 4551, "Insert", "", "pane.handle_key_event(KeyCode::Insert.into());");
  ("src/bottom_pane/mod.rs", 4623, "F", "12", "keymap.chat.interrupt_turn = vec![crate::key_hint::plain(KeyCode::F(12))];");
  ("src/bottom_pane/mod.rs", 4630, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 4636, "F", "12", "pane.handle_key_event(KeyEvent::new(KeyCode::F(12), KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 4643, "F", "12", "pane.handle_key_event(KeyEvent::new(KeyCode::F(12), KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 4656, "Char", "'q'", "keymap.list.cancel = vec![crate::key_hint::plain(KeyCode::Char('q'))];");
  ("src/bottom_pane/mod.rs", 4670, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 4675, "Char", "'q'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 4735, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/mod.rs", 4783, "Down", "", "KeyCode::Down,");
  ("src/bottom_pane/mod.rs", 4788, "Down", "", "KeyCode::Down,");
  ("src/bottom_pane/mod.rs", 4871, "Down", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/bottom_pane/multi_select_picker.rs", 580, "Backspace", "", "code: KeyCode::Backspace,");
  ("src/bottom_pane/multi_select_picker.rs", 587, "Char", "' '", "code: KeyCode::Char(' '),");
  ("src/bottom_pane/multi_select_picker.rs", 596, "Char", "c", "code: KeyCode::Char(c),");
  ("src/bottom_pane/multi_select_picker.rs", 833, "Char", "' '", "let mut spans = vec![key_hint::plain(KeyCode::Char(' ')).into(), \" toggle\".dim()];");
  ("src/bottom_pane/multi_select_picker.rs", 995, "Down", "", "picker.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/bottom_pane/multi_select_picker.rs", 1018, "Char", "'l'", "picker.handle_key_event(KeyEvent::new(KeyCode::Char('l'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/multi_select_picker.rs", 1028, "Char", "'h'", "picker.handle_key_event(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/multi_select_picker.rs", 1075, "Char", "'j'", "picker.handle_key_event(KeyEvent::new(KeyCode::Char('j'), KeyModifiers::NONE));");
  ("src/bottom_pane/multi_select_picker.rs", 1086, "Char", "'d'", "keymap.page_down = vec![key_hint::ctrl(KeyCode::Char('d'))];");
  ("src/bottom_pane/multi_select_picker.rs", 1088, "Char", "'u'", "keymap.page_up = vec![key_hint::ctrl(KeyCode::Char('u'))];");
  ("src/bottom_pane/multi_select_picker.rs", 1089, "Char", "'e'", "keymap.jump_bottom = vec![key_hint::ctrl(KeyCode::Char('e'))];");
  ("src/bottom_pane/multi_select_picker.rs", 1090, "Char", "'a'", "keymap.jump_top = vec![key_hint::ctrl(KeyCode::Char('a'))];");
  ("src/bottom_pane/multi_select_picker.rs", 1110, "PageDown", "", "picker.handle_key_event(KeyEvent::from(KeyCode::PageDown));");
  ("src/bottom_pane/multi_select_picker.rs", 1113, "Char", "'d'", "picker.handle_key_event(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/multi_select_picker.rs", 1116, "Char", "'u'", "picker.handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/multi_select_picker.rs", 1119, "Char", "'e'", "picker.handle_key_event(KeyEvent::new(KeyCode::Char('e'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/multi_select_picker.rs", 1122, "Char", "'a'", "picker.handle_key_event(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/multi_select_picker.rs", 1140, "End", "", "picker.handle_key_event(KeyEvent::from(KeyCode::End));");
  ("src/bottom_pane/multi_select_picker.rs", 1221, "End", "", "picker.handle_key_event(KeyEvent::from(KeyCode::End));");
  ("src/bottom_pane/multi_select_picker.rs", 1225, "Char", "'z'", "picker.handle_key_event(KeyEvent::new(KeyCode::Char('z'), KeyModifiers::NONE));");
  ("src/bottom_pane/paste_burst.rs", 4, "Char", "", "//! `KeyCode::Char`, `KeyCode::Enter`, and `KeyCode::Tab` key events rather than as a single \"paste\" event.");
  ("src/bottom_pane/paste_burst.rs", 4, "Enter", "", "//! `KeyCode::Char`, `KeyCode::Enter`, and `KeyCode::Tab` key events rather than as a single \"paste\" event.");
  ("src/bottom_pane/paste_burst.rs", 4, "Tab", "", "//! `KeyCode::Char`, `KeyCode::Enter`, and `KeyCode::Tab` key events rather than as a single \"paste\" event.");
  ("src/bottom_pane/paste_burst.rs", 25, "Char", "", "//! - For each text-producing `KeyCode::Char`, call [`PasteBurst::on_plain_char`] (ASCII and");
  ("src/bottom_pane/pending_input_preview.rs", 50, "Left", "", "edit_binding: Some(key_hint::shift(KeyCode::Left).into()),");
  ("src/bottom_pane/pending_input_preview.rs", 51, "Esc", "", "interrupt_binding: Some(key_hint::plain(KeyCode::Esc).into()),");
  ("src/bottom_pane/pending_input_preview.rs", 482, "F", "12", "queue.set_interrupt_binding(Some(key_hint::plain(KeyCode::F(12)).into()));");
  ("src/bottom_pane/popup_consts.rs", 20, "Enter", "", "key_hint::plain(KeyCode::Enter).into(),");
  ("src/bottom_pane/popup_consts.rs", 22, "Esc", "", "key_hint::plain(KeyCode::Esc).into(),");
  ("src/bottom_pane/questions_tests.rs", 26, "Char", "ch", "pane.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/bottom_pane/questions_tests.rs", 67, "Left", "", "pane.handle_key_event(KeyCode::Left.into());");
  ("src/bottom_pane/request_user_input/mod.rs", 642, "Char", "'p'", "crate::key_hint::ctrl(KeyCode::Char('p')).display_label(),");
  ("src/bottom_pane/request_user_input/mod.rs", 643, "Char", "'n'", "crate::key_hint::ctrl(KeyCode::Char('n')).display_label()");
  ("src/bottom_pane/request_user_input/mod.rs", 652, "Esc", "", "&& interrupt_key == ShortcutHint::Single(crate::key_hint::plain(KeyCode::Esc)))");
  ("src/bottom_pane/request_user_input/mod.rs", 1107, "Esc", "", "KeyCode::Esc | KeyCode::Backspace => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1107, "Backspace", "", "KeyCode::Esc | KeyCode::Backspace => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1113, "Up", "", "KeyCode::Up | KeyCode::Char('k') => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1113, "Char", "'k'", "KeyCode::Up | KeyCode::Char('k') => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1116, "Down", "", "KeyCode::Down | KeyCode::Char('j') => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1116, "Char", "'j'", "KeyCode::Down | KeyCode::Char('j') => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1119, "Enter", "", "KeyCode::Enter => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1128, "Char", "'1'", "KeyCode::Char('1') | KeyCode::Char('2') => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1128, "Char", "'2'", "KeyCode::Char('1') | KeyCode::Char('2') => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1129, "Char", "'1'", "let idx = if matches!(key_event.code, KeyCode::Char('1')) {");
  ("src/bottom_pane/request_user_input/mod.rs", 1164, "Char", "'c'", "if KeyBinding::new(KeyCode::Char('c'), KeyModifiers::CONTROL).is_press(key_event) {");
  ("src/bottom_pane/request_user_input/mod.rs", 1172, "Esc", "", "&& !(matches!(key_event.code, KeyCode::Esc)");
  ("src/bottom_pane/request_user_input/mod.rs", 1190, "Esc", "", "if matches!(key_event.code, KeyCode::Esc) && self.has_options() && self.notes_ui_visible() {");
  ("src/bottom_pane/request_user_input/mod.rs", 1224, "Char", "'p'", "code: KeyCode::Char('p'),");
  ("src/bottom_pane/request_user_input/mod.rs", 1229, "PageUp", "", "code: KeyCode::PageUp,");
  ("src/bottom_pane/request_user_input/mod.rs", 1237, "PageDown", "", "code: KeyCode::PageDown,");
  ("src/bottom_pane/request_user_input/mod.rs", 1242, "Char", "'n'", "code: KeyCode::Char('n'),");
  ("src/bottom_pane/request_user_input/mod.rs", 1250, "Char", "'h'", "code: KeyCode::Char('h'),");
  ("src/bottom_pane/request_user_input/mod.rs", 1255, "Left", "", "code: KeyCode::Left,");
  ("src/bottom_pane/request_user_input/mod.rs", 1270, "Char", "'l'", "code: KeyCode::Char('l'),");
  ("src/bottom_pane/request_user_input/mod.rs", 1275, "Right", "", "code: KeyCode::Right,");
  ("src/bottom_pane/request_user_input/mod.rs", 1297, "Up", "", "(Some(ListAction::MoveUp), _) | (_, KeyCode::Up | KeyCode::Char('k')) => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1297, "Char", "'k'", "(Some(ListAction::MoveUp), _) | (_, KeyCode::Up | KeyCode::Char('k')) => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1309, "Down", "", "(Some(ListAction::MoveDown), _) | (_, KeyCode::Down | KeyCode::Char('j')) => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1309, "Char", "'j'", "(Some(ListAction::MoveDown), _) | (_, KeyCode::Down | KeyCode::Char('j')) => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1321, "Char", "' '", "(_, KeyCode::Char(' ')) => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1324, "Backspace", "", "(_, KeyCode::Backspace | KeyCode::Delete) => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1324, "Delete", "", "(_, KeyCode::Backspace | KeyCode::Delete) => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1327, "Tab", "", "(_, KeyCode::Tab) | (Some(ListAction::Accept), _) | (_, KeyCode::Enter)");
  ("src/bottom_pane/request_user_input/mod.rs", 1327, "Enter", "", "(_, KeyCode::Tab) | (Some(ListAction::Accept), _) | (_, KeyCode::Enter)");
  ("src/bottom_pane/request_user_input/mod.rs", 1329, "Tab", "", "&& (key_event.code == KeyCode::Tab");
  ("src/bottom_pane/request_user_input/mod.rs", 1339, "Enter", "", "(Some(ListAction::Accept), _) | (_, KeyCode::Enter) => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1346, "Char", "ch", "(_, KeyCode::Char(ch)) => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1360, "Tab", "", "if self.has_options() && matches!(key_event.code, KeyCode::Tab) {");
  ("src/bottom_pane/request_user_input/mod.rs", 1364, "Backspace", "", "if self.has_options() && matches!(key_event.code, KeyCode::Backspace) && notes_empty");
  ("src/bottom_pane/request_user_input/mod.rs", 1374, "Up", "", "if self.has_options() && matches!(key_event.code, KeyCode::Up | KeyCode::Down) {");
  ("src/bottom_pane/request_user_input/mod.rs", 1374, "Down", "", "if self.has_options() && matches!(key_event.code, KeyCode::Up | KeyCode::Down) {");
  ("src/bottom_pane/request_user_input/mod.rs", 1377, "Up", "", "KeyCode::Up => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1389, "Down", "", "KeyCode::Down => {");
  ("src/bottom_pane/request_user_input/mod.rs", 1408, "Char", "_", "KeyCode::Char(_) | KeyCode::Backspace | KeyCode::Delete");
  ("src/bottom_pane/request_user_input/mod.rs", 1408, "Backspace", "", "KeyCode::Char(_) | KeyCode::Backspace | KeyCode::Delete");
  ("src/bottom_pane/request_user_input/mod.rs", 1408, "Delete", "", "KeyCode::Char(_) | KeyCode::Backspace | KeyCode::Delete");
  ("src/bottom_pane/request_user_input/mod.rs", 1803, "Esc", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/request_user_input/mod.rs", 1841, "Char", "'a'", "pane.handle_key_event(KeyCode::Char('a').into());");
  ("src/bottom_pane/request_user_input/mod.rs", 1845, "Char", "'b'", "pane.handle_key_event(KeyCode::Char('b').into());");
  ("src/bottom_pane/request_user_input/mod.rs", 2025, "Down", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/bottom_pane/request_user_input/mod.rs", 2139, "Char", "ch", "overlay.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/bottom_pane/request_user_input/mod.rs", 2239, "Enter", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/request_user_input/mod.rs", 2264, "Enter", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/request_user_input/mod.rs", 2274, "Enter", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/request_user_input/mod.rs", 2296, "F", "12", "(false, KeyCode::F(12)),");
  ("src/bottom_pane/request_user_input/mod.rs", 2297, "F", "12", "(true, KeyCode::F(12)),");
  ("src/bottom_pane/request_user_input/mod.rs", 2298, "End", "", "(false, KeyCode::End),");
  ("src/bottom_pane/request_user_input/mod.rs", 2303, "F", "12", "let f12 = vec![crate::key_hint::plain(KeyCode::F(12))];");
  ("src/bottom_pane/request_user_input/mod.rs", 2304, "End", "", "if edit == KeyCode::End {");
  ("src/bottom_pane/request_user_input/mod.rs", 2306, "Home", "", "pane.handle_key_event(KeyCode::Home.into());");
  ("src/bottom_pane/request_user_input/mod.rs", 2311, "Char", "'$'", "pane.handle_key_event(KeyCode::Char('$').into());");
  ("src/bottom_pane/request_user_input/mod.rs", 2327, "Char", "'2'", "pane.handle_key_event(KeyEvent::from(KeyCode::Char('2')));");
  ("src/bottom_pane/request_user_input/mod.rs", 2334, "Char", "'2'", "pane.handle_key_event(KeyEvent::from(KeyCode::Char('2')));");
  ("src/bottom_pane/request_user_input/mod.rs", 2384, "Char", "'j'", "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('j')));");
  ("src/bottom_pane/request_user_input/mod.rs", 2388, "Char", "'k'", "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('k')));");
  ("src/bottom_pane/request_user_input/mod.rs", 2412, "Char", "'x'", "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('x')));");
  ("src/bottom_pane/request_user_input/mod.rs", 2437, "Char", "'l'", "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('l')));");
  ("src/bottom_pane/request_user_input/mod.rs", 2439, "Char", "'h'", "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('h')));");
  ("src/bottom_pane/request_user_input/mod.rs", 2461, "Right", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Right));");
  ("src/bottom_pane/request_user_input/mod.rs", 2463, "Left", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Left));");
  ("src/bottom_pane/request_user_input/mod.rs", 2485, "Char", "'l'", "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('l'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/request_user_input/mod.rs", 2487, "Char", "'h'", "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/request_user_input/mod.rs", 2519, "Tab", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/request_user_input/mod.rs", 2562, "Char", "'j'", "keymap.composer.submit = vec![crate::key_hint::ctrl(KeyCode::Char('j'))];");
  ("src/bottom_pane/request_user_input/mod.rs", 2624, "F", "12", "keymap.chat.interrupt_turn = vec![crate::key_hint::plain(KeyCode::F(12))];");
  ("src/bottom_pane/request_user_input/mod.rs", 2635, "Tab", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/request_user_input/mod.rs", 2648, "F", "12", "overlay.handle_key_event(KeyEvent::from(KeyCode::F(12)));");
  ("src/bottom_pane/request_user_input/mod.rs", 2668, "Tab", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/request_user_input/mod.rs", 2724, "Enter", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/request_user_input/mod.rs", 2730, "Char", "'1'", "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('1')));");
  ("src/bottom_pane/request_user_input/mod.rs", 2731, "Enter", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/request_user_input/mod.rs", 2752, "Esc", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/request_user_input/mod.rs", 2769, "Esc", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/request_user_input/mod.rs", 2789, "Tab", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/request_user_input/mod.rs", 2790, "Esc", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/request_user_input/mod.rs", 2817, "Tab", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/request_user_input/mod.rs", 2818, "Char", "'a'", "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('a')));");
  ("src/bottom_pane/request_user_input/mod.rs", 2819, "Esc", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/request_user_input/mod.rs", 2849, "Enter", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/request_user_input/mod.rs", 2855, "Esc", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/bottom_pane/request_user_input/mod.rs", 2873, "Backspace", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Backspace));");
  ("src/bottom_pane/request_user_input/mod.rs", 2894, "Tab", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/request_user_input/mod.rs", 2898, "Backspace", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Backspace));");
  ("src/bottom_pane/request_user_input/mod.rs", 2920, "Tab", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/request_user_input/mod.rs", 2925, "Tab", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/request_user_input/mod.rs", 2989, "Enter", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/request_user_input/mod.rs", 3012, "Enter", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/request_user_input/mod.rs", 3040, "Enter", "", "overlay.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::SHIFT));");
  ("src/bottom_pane/request_user_input/mod.rs", 3051, "Char", "'j'", "keymap.composer.submit = vec![crate::key_hint::ctrl(KeyCode::Char('j'))];");
  ("src/bottom_pane/request_user_input/mod.rs", 3072, "Char", "'j'", "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('j'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/request_user_input/mod.rs", 3082, "Char", "'n'", "keymap.composer.submit = vec![crate::key_hint::ctrl(KeyCode::Char('n'))];");
  ("src/bottom_pane/request_user_input/mod.rs", 3103, "Char", "'n'", "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/request_user_input/mod.rs", 3172, "Enter", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/request_user_input/mod.rs", 3249, "Down", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/bottom_pane/request_user_input/mod.rs", 3250, "Tab", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/request_user_input/mod.rs", 3256, "Enter", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/request_user_input/mod.rs", 3266, "Tab", "", "for key in [KeyCode::Tab, KeyCode::Enter] {");
  ("src/bottom_pane/request_user_input/mod.rs", 3266, "Enter", "", "for key in [KeyCode::Tab, KeyCode::Enter] {");
  ("src/bottom_pane/request_user_input/mod.rs", 3394, "Enter", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/request_user_input/mod.rs", 3395, "Char", "'p'", "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('p'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/request_user_input/mod.rs", 3437, "Tab", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/request_user_input/mod.rs", 3865, "Char", "'j'", "keymap.composer.submit = vec![crate::key_hint::ctrl(KeyCode::Char('j'))];");
  ("src/bottom_pane/request_user_input/mod.rs", 3885, "F", "12", "keymap.chat.interrupt_turn = vec![crate::key_hint::plain(KeyCode::F(12))];");
  ("src/bottom_pane/request_user_input/mod.rs", 3991, "Down", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/bottom_pane/request_user_input/paging.rs", 110, "PageUp", "", "let pages = [KeyCode::PageUp, KeyCode::PageDown];");
  ("src/bottom_pane/request_user_input/paging.rs", 110, "PageDown", "", "let pages = [KeyCode::PageUp, KeyCode::PageDown];");
  ("src/bottom_pane/request_user_input/paging.rs", 115, "Home", "", "([KeyCode::Home, KeyCode::End], KeyModifiers::ALT),");
  ("src/bottom_pane/request_user_input/paging.rs", 115, "End", "", "([KeyCode::Home, KeyCode::End], KeyModifiers::ALT),");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 66, "Tab", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 106, "Char", "'y'", "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('y')));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 110, "PageDown", "", "overlay.handle_key_event(alt(KeyCode::PageDown));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 116, "PageUp", "", "overlay.handle_key_event(alt(KeyCode::PageUp));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 119, "Enter", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 130, "PageDown", "", "overlay.handle_key_event(alt(KeyCode::PageDown));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 161, "PageDown", "", "let submit = alt(KeyCode::PageDown);");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 168, "PageDown", "", "overlay.handle_key_event(KeyEvent::new(KeyCode::PageDown, KeyModifiers::CONTROL));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 170, "Char", "'y'", "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('y')));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 180, "PageDown", "", "let next = alt(KeyCode::PageDown);");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 202, "PageDown", "", "overlay.handle_key_event(alt(KeyCode::PageDown));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 203, "PageDown", "", "overlay.handle_key_event(alt(KeyCode::PageDown));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 205, "Tab", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 215, "Tab", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 227, "Tab", "", "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 229, "Char", "ch", "overlay.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 250, "PageDown", "", "overlay.handle_key_event(alt(KeyCode::PageDown));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 280, "PageUp", "", ".extend(modifiers.map(|m| KeyBinding::new(KeyCode::PageUp, m)));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 287, "End", "", "for down in [KeyCode::End, KeyCode::PageDown] {");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 287, "PageDown", "", "for down in [KeyCode::End, KeyCode::PageDown] {");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 288, "PageDown", "", "if down == KeyCode::PageDown {");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 289, "End", "", "keymap.list.jump_bottom.push(alt_binding(KeyCode::End));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 293, "Home", "", "let up = alt(KeyCode::Home);");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 295, "Home", "", "let home = alt_binding(KeyCode::Home).display_label();");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 308, "Home", "", "keymap.list.jump_top.push(alt_binding(KeyCode::Home));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 311, "PageDown", "", "let next = alt(KeyCode::PageDown);");
  ("src/bottom_pane/selection_picker_tests.rs", 113, "Char", "'2'", "view.handle_key_event(KeyEvent::from(KeyCode::Char('2')));");
  ("src/bottom_pane/selection_picker_tests.rs", 114, "Down", "", "view.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/bottom_pane/selection_picker_tests.rs", 151, "PageDown", "", "view.handle_key_event(KeyEvent::from(KeyCode::PageDown));");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 156, "Modifier", "key", "let pressed = matches!(code, KeyCode::Modifier(key) if layers.lights(key));");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 165, "Char", "' '", "KeyCode::Char(' ') => 12,");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 166, "F", "1..=4", "KeyCode::F(1..=4) => label.len() + 2,");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 167, "Up", "", "KeyCode::Up | KeyCode::Down | KeyCode::Left | KeyCode::Right => 6,");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 167, "Down", "", "KeyCode::Up | KeyCode::Down | KeyCode::Left | KeyCode::Right => 6,");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 167, "Left", "", "KeyCode::Up | KeyCode::Down | KeyCode::Left | KeyCode::Right => 6,");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 167, "Right", "", "KeyCode::Up | KeyCode::Down | KeyCode::Left | KeyCode::Right => 6,");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 261, "Backspace", "", "1 => (&[], \"`1234567890-=\", &[Cap(KeyCode::Backspace, \"Bksp\", 9)]),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 262, "Tab", "", "2 => (&[Cap(KeyCode::Tab, \"Tab\", 6)], \"qwertyuiop[]\\\\\", &[]),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 264, "CapsLock", "", "&[Cap(KeyCode::CapsLock, \"Caps\", 7)],");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 266, "Enter", "", "&[Cap(KeyCode::Enter, \"Enter\", 8)],");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 269, "Modifier", "LeftShift", "&[Cap(KeyCode::Modifier(LeftShift), \"Shift\", 8)],");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 271, "Modifier", "RightShift", "&[Cap(KeyCode::Modifier(RightShift), \"Shift\", 10)],");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 275, "Modifier", "LeftControl", "Cap(KeyCode::Modifier(LeftControl), \"Ctrl\", 5),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 276, "Modifier", "LeftSuper", "Cap(KeyCode::Modifier(LeftSuper), \"Super\", 6),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 277, "Modifier", "LeftAlt", "key(KeyCode::Modifier(LeftAlt), \"Alt\"),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 278, "Char", "' '", "Cap(KeyCode::Char(' '), \"Space\", 11),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 279, "Modifier", "RightAlt", "key(KeyCode::Modifier(RightAlt), \"Alt\"),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 280, "Modifier", "RightSuper", "Cap(KeyCode::Modifier(RightSuper), \"Super\", 6),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 281, "Menu", "", "Cap(KeyCode::Menu, \"Menu\", 5),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 282, "Modifier", "RightControl", "Cap(KeyCode::Modifier(RightControl), \"Ctrl\", 5),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 291, "Esc", "", "key(KeyCode::Esc, \"Esc\"),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 305, "F", "number", "Cap(KeyCode::F(number), &label, label.len() + 1),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 328, "Char", "letter", "Cap(KeyCode::Char(letter), label, width),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 341, "PrintScreen", "", "Cap(KeyCode::PrintScreen, \"PrtSc\", 6),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 342, "ScrollLock", "", "Cap(KeyCode::ScrollLock, \"ScrLk\", 6),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 343, "Pause", "", "Cap(KeyCode::Pause, \"Pau\", 4),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 346, "Insert", "", "key(KeyCode::Insert, \"Ins\"),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 347, "Home", "", "key(KeyCode::Home, \"Home\"),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 348, "PageUp", "", "key(KeyCode::PageUp, \"PgU\"),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 351, "Delete", "", "key(KeyCode::Delete, \"Del\"),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 352, "End", "", "Cap(KeyCode::End, \"End\", 6),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 353, "PageDown", "", "key(KeyCode::PageDown, \"PgD\"),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 355, "Up", "", "4 => &[Cap(KeyCode::Up, \"\226\134\145\", 6)],");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 357, "Left", "", "Cap(KeyCode::Left, \"\226\134\144\", 5),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 358, "Down", "", "Cap(KeyCode::Down, \"\226\134\147\", 6),");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 359, "Right", "", "Cap(KeyCode::Right, \"\226\134\146\", 5),");
  ("src/bottom_pane/shortcut_overlay.rs", 64, "Tab", "", "let mut free = std::iter::once(KeyCode::Tab)");
  ("src/bottom_pane/shortcut_overlay.rs", 65, "F", "", ".chain((1..=12).map(KeyCode::F))");
  ("src/bottom_pane/shortcut_overlay.rs", 173, "Modifier", "key", "if let KeyCode::Modifier(key) = event.code {");
  ("src/bottom_pane/shortcut_overlay.rs", 345, "Char", "'5'", "if (code, modifiers) == (KeyCode::Char('5'), KeyModifiers::CONTROL) {");
  ("src/bottom_pane/shortcut_overlay.rs", 350, "BackTab", "", "KeyCode::BackTab => (KeyCode::Tab, modifiers | KeyModifiers::SHIFT),");
  ("src/bottom_pane/shortcut_overlay.rs", 350, "Tab", "", "KeyCode::BackTab => (KeyCode::Tab, modifiers | KeyModifiers::SHIFT),");
  ("src/bottom_pane/shortcut_overlay.rs", 351, "Char", "ch", "KeyCode::Char(ch) => keyboard::unshift(ch).map_or((code, modifiers), |base| {");
  ("src/bottom_pane/shortcut_overlay.rs", 352, "Char", "base", "(KeyCode::Char(base), modifiers | KeyModifiers::SHIFT)");
  ("src/bottom_pane/shortcut_overlay.rs", 520, "Esc", "", "line.extend(key_hint::plain(KeyCode::Esc).spans());");
  ("src/bottom_pane/shortcut_overlay.rs", 523, "Esc", "", "line = Line::from(key_hint::plain(KeyCode::Esc).spans());");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 32, "Char", "'c'", "quit_shortcut_key: key_hint::ctrl(KeyCode::Char('c')),");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 36, "Left", "", "agents: Some(key_hint::plain(KeyCode::Left).into()),");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 83, "Char", "'v'", "let paste = key_hint::alt(KeyCode::Char('v'));");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 89, "Char", "'x'", "prefix: key_hint::ctrl(KeyCode::Char('x')),");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 90, "Char", "'e'", "completion: key_hint::ctrl(KeyCode::Char('e')),");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 93, "Char", "'x'", "prefix: key_hint::ctrl(KeyCode::Char('x')),");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 94, "Char", "'h'", "completion: key_hint::plain(KeyCode::Char('h')),");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 96, "Enter", "", "props.key_hints.insert_newline = Some(key_hint::shift(KeyCode::Enter).into());");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 97, "Char", "'5'", "props.key_hints.focus_activity = Some(key_hint::ctrl(KeyCode::Char('5')).into());");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 109, "Modifier", "ModifierKeyCode::LeftControl", "KeyCode::Modifier(ModifierKeyCode::LeftControl),");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 150, "Char", "'v'", "let ctrl_v = key_hint::ctrl(KeyCode::Char('v'));");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 170, "Char", "'v'", "ShortcutGuideKeys::from_keymap(&keymap, key_hint::ctrl(KeyCode::Char('v')));");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 174, "F", "5", "assert_eq!(keys.view, Some(KeyCode::F(5)));");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 176, "Tab", "", "assert!(!view.handle_key(KeyCode::Tab.into(), &props));");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 177, "F", "1", "assert!(!view.handle_key(KeyCode::F(1).into(), &props));");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 179, "F", "5", "assert!(view.handle_key(KeyCode::F(5).into(), &props));");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 189, "F", "5", "assert!(view.handle_key(KeyCode::F(5).into(), &props));");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 198, "Modifier", "ModifierKeyCode::LeftControl", "KeyCode::Modifier(ModifierKeyCode::LeftControl),");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 202, "Tab", "", "assert!(view.handle_key(KeyCode::Tab.into(), &props));");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 230, "Modifier", "key", "|key, kind| KeyEvent::new_with_kind(KeyCode::Modifier(key), KeyModifiers::CONTROL, kind);");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 267, "Modifier", "ModifierKeyCode::LeftSuper", "KeyCode::Modifier(ModifierKeyCode::LeftSuper),");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 304, "Char", "'8'", "let prefix = key_hint::ctrl(KeyCode::Char('8'));");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 307, "Char", "'e'", "completion: key_hint::plain(KeyCode::Char('e')),");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 311, "Char", "'r'", "completion: key_hint::plain(KeyCode::Char('r')),");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 321, "F", "1", "assert!(view.handle_key(KeyCode::F(1).into(), &props));");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 373, "F", "13", "props.key_hints.agents = Some(key_hint::plain(KeyCode::F(13)).into());");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 374, "Char", "'\195\169'", "props.key_hints.show_transcript = Some(key_hint::plain(KeyCode::Char('\195\169')).into());");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 376, "Tab", "", "assert!(view.handle_key(KeyCode::Tab.into(), &props));");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 392, "Tab", "", "assert!(view.handle_key(KeyCode::Tab.into(), &props));");
  ("src/bottom_pane/skill_popup.rs", 401, "Enter", "", "key_hint::plain(KeyCode::Enter).into(),");
  ("src/bottom_pane/skill_popup.rs", 403, "Esc", "", "key_hint::plain(KeyCode::Esc).into(),");
  ("src/bottom_pane/skills_toggle_view.rs", 218, "Backspace", "", "code: KeyCode::Backspace,");
  ("src/bottom_pane/skills_toggle_view.rs", 225, "Char", "' '", "code: KeyCode::Char(' '),");
  ("src/bottom_pane/skills_toggle_view.rs", 234, "Char", "c", "code: KeyCode::Char(c),");
  ("src/bottom_pane/skills_toggle_view.rs", 343, "Char", "' '", "let space = key_hint::plain(KeyCode::Char(' '));");
  ("src/bottom_pane/skills_toggle_view.rs", 481, "Char", "'c'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE));");
  ("src/bottom_pane/skills_toggle_view.rs", 539, "Char", "'t'", "keymap.accept = vec![key_hint::ctrl(KeyCode::Char('t'))];");
  ("src/bottom_pane/skills_toggle_view.rs", 540, "Char", "'x'", "keymap.cancel = vec![key_hint::ctrl(KeyCode::Char('x'))];");
  ("src/bottom_pane/status_line_setup.rs", 646, "Enter", "", "view.handle_key_event(crossterm::event::KeyCode::Enter.into());");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 12, "F", "/*n*/ 3", "keymap.list.accept = vec![crate::key_hint::plain(KeyCode::F(/*n*/ 3))];");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 13, "F", "/*n*/ 2", "keymap.list.cancel = vec![crate::key_hint::plain(KeyCode::F(/*n*/ 2))];");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 16, "Left", "", "pane.handle_key_event(KeyEvent::from(KeyCode::Left));");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 48, "F", "/*n*/ 3", "KeyCode::F(/*n*/ 3)");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 50, "F", "/*n*/ 2", "KeyCode::F(/*n*/ 2)");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 114, "Char", "'1'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 119, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 139, "Char", "'1'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 147, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 190, "Down", "", "assert!(!pane.handle_inline_banner_key(KeyCode::Down.into()));");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 191, "Enter", "", "assert!(!pane.handle_inline_banner_key(KeyCode::Enter.into()));");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 192, "Char", "'2'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 218, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 255, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 260, "Char", "'1'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('1'), KeyModifiers::NONE));");
  ("src/bottom_pane/tests/picker_hint_tests.rs", 15, "F", "/*n*/ 3", "keymap.list.accept = vec![crate::key_hint::plain(KeyCode::F(/*n*/ 3))];");
  ("src/bottom_pane/tests/picker_hint_tests.rs", 16, "F", "/*n*/ 2", "keymap.list.cancel = vec![crate::key_hint::plain(KeyCode::F(/*n*/ 2))];");
  ("src/bottom_pane/tests/picker_hint_tests.rs", 36, "F", "/*n*/ 2", "pane.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 2)));");
  ("src/bottom_pane/textarea/editing_tests.rs", 101, "Char", "'R'", "textarea.input(KeyCode::Char('R').into());");
  ("src/bottom_pane/textarea/editing_tests.rs", 105, "Backspace", "", "textarea.input(KeyCode::Backspace.into());");
  ("src/bottom_pane/textarea/mouse_tests.rs", 145, "Backspace", "", "let backward_word = KeyEvent::new(KeyCode::Backspace, KeyModifiers::CONTROL);");
  ("src/bottom_pane/textarea/mouse_tests.rs", 146, "Delete", "", "let forward_word = KeyEvent::new(KeyCode::Delete, KeyModifiers::CONTROL);");
  ("src/bottom_pane/textarea/mouse_tests.rs", 147, "Char", "'k'", "let kill_line = KeyEvent::new(KeyCode::Char('k'), KeyModifiers::CONTROL);");
  ("src/bottom_pane/textarea/mouse_tests.rs", 149, "Char", "'X'", "((1, 1), (3, 2), KeyCode::Char('X').into(), (\"hXld!\", 2)),");
  ("src/bottom_pane/textarea/mouse_tests.rs", 150, "Backspace", "", "((3, 1), (1, 0), KeyCode::Backspace.into(), (\"hld!\", 1)),");
  ("src/bottom_pane/textarea/mouse_tests.rs", 151, "Delete", "", "((1, 1), (3, 2), KeyCode::Delete.into(), (\"hld!\", 1)),");
  ("src/bottom_pane/textarea/mouse_tests.rs", 160, "Char", "'A'", "t.input(KeyCode::Char('A').into());");
  ("src/bottom_pane/textarea/mouse_tests.rs", 161, "Char", "'!'", "t.input(KeyCode::Char('!').into());");
  ("src/bottom_pane/textarea/mouse_tests.rs", 162, "Esc", "", "t.input(KeyCode::Esc.into());");
  ("src/bottom_pane/textarea/mouse_tests.rs", 163, "Char", "'R'", "t.input(KeyCode::Char('R').into());");
  ("src/bottom_pane/textarea/mouse_tests.rs", 198, "Char", "'y'", "t.input(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/textarea/mouse_tests.rs", 201, "Esc", "", "t.input(KeyCode::Esc.into());");
  ("src/bottom_pane/textarea/mouse_tests.rs", 239, "Char", "ch", "t.input(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea/mouse_tests.rs", 243, "Char", "ch", "t.input(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea/single_line_tests.rs", 14, "Char", "'j'", "KeyEvent::new(KeyCode::Char('j'), KeyModifiers::CONTROL),");
  ("src/bottom_pane/textarea/single_line_tests.rs", 15, "Char", "'m'", "KeyEvent::new(KeyCode::Char('m'), KeyModifiers::CONTROL),");
  ("src/bottom_pane/textarea/single_line_tests.rs", 16, "Enter", "", "KeyEvent::new(KeyCode::Enter, KeyModifiers::SHIFT),");
  ("src/bottom_pane/textarea/single_line_tests.rs", 21, "Esc", "", "input.input(KeyCode::Esc.into());");
  ("src/bottom_pane/textarea/single_line_tests.rs", 22, "Char", "'0'", "input.input(KeyCode::Char('0').into());");
  ("src/bottom_pane/textarea/single_line_tests.rs", 23, "Char", "'.'", "input.input(KeyCode::Char('.').into());");
  ("src/bottom_pane/textarea/single_line_tests.rs", 27, "Char", "code", "input.input(KeyCode::Char(code).into());");
  ("src/bottom_pane/textarea/single_line_tests.rs", 33, "Char", "'r'", "input.input(KeyCode::Char('r').into());");
  ("src/bottom_pane/textarea/single_line_tests.rs", 34, "Enter", "", "input.input(KeyCode::Enter.into());");
  ("src/bottom_pane/textarea/single_line_tests.rs", 37, "Char", "code", "input.input(KeyCode::Char(code).into());");
  ("src/bottom_pane/textarea/single_line_tests.rs", 49, "Char", "code", "input.input(KeyCode::Char(code).into());");
  ("src/bottom_pane/textarea/vim_commands.rs", 865, "Enter", "", "if event.code == KeyCode::Enter {");
  ("src/bottom_pane/textarea/vim_commands.rs", 868, "Char", "ch", "let KeyCode::Char(ch) = event.code else {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 25, "Enter", "", "'\\n' => KeyCode::Enter,");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 26, "Esc", "", "'\\x1b' => KeyCode::Esc,");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 27, "Char", "ch", "ch => KeyCode::Char(ch),");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 39, "Esc", "", "textarea.input(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 211, "Char", "'z'", "keymap.vim_operator.motion_word_forward = vec![crate::key_hint::plain(KeyCode::Char('z'))];");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 243, "Char", "'@'", "KeyCode::Char('@'),");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 284, "F", "2", "vec![crate::key_hint::plain(KeyCode::F(2))];");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 294, "F", "2", "textarea.input(KeyEvent::new(KeyCode::F(2), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 304, "F", "2", "vec![crate::key_hint::plain(KeyCode::F(2))]");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 307, "F", "2", "textarea.input(KeyEvent::new(KeyCode::F(2), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 317, "Backspace", "", "let backspace = KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE);");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 326, "Left", "", "textarea.input(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 332, "Char", "'w'", "textarea.input(KeyEvent::new(KeyCode::Char('w'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 333, "Right", "", "textarea.input(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 355, "Backspace", "", "textarea.input(KeyEvent::from(KeyCode::Backspace));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 365, "Backspace", "", "textarea.input(KeyEvent::from(KeyCode::Backspace));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 391, "Backspace", "", "textarea.input(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 443, "Char", "'z'", "vec![crate::key_hint::plain(KeyCode::Char('z'))];");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 470, "Backspace", "", "textarea.input(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 477, "Backspace", "", "textarea.input(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 484, "Backspace", "", "textarea.input(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 519, "Left", "", "textarea.input(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 525, "Char", "'z'", "vec![crate::key_hint::plain(KeyCode::Char('z'))];");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 548, "Char", "'n'", "vec![crate::key_hint::plain(KeyCode::Char('n'))];");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 563, "Char", "'z'", "vec![crate::key_hint::plain(KeyCode::Char('z'))];");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 596, "Char", "'z'", "vec![crate::key_hint::plain(KeyCode::Char('z'))];");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 655, "Char", "'c'", "vec![crate::key_hint::plain(KeyCode::Char('c'))];");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 817, "Char", "'z'", "vec![crate::key_hint::plain(KeyCode::Char('z'))];");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 818, "Char", "'z'", "keymap.vim_operator.motion_find_forward = vec![crate::key_hint::plain(KeyCode::Char('z'))];");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 820, "Char", "'q'", "vec![crate::key_hint::plain(KeyCode::Char('q'))];");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 821, "Char", "'q'", "keymap.vim_operator.motion_till_forward = vec![crate::key_hint::plain(KeyCode::Char('q'))];");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 836, "Char", "'g'", "textarea.input(KeyEvent::new(KeyCode::Char('g'), KeyModifiers::SHIFT));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 840, "Char", "'f'", "textarea.input(KeyEvent::new(KeyCode::Char('f'), KeyModifiers::SHIFT));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 844, "Char", "'t'", "textarea.input(KeyEvent::new(KeyCode::Char('t'), KeyModifiers::SHIFT));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 881, "Esc", "", "let escape = KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE);");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1023, "Char", "'~'", "area.input(KeyEvent::new(KeyCode::Char('~'), KeyModifiers::SHIFT));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1185, "Char", "'z'", "vec![crate::key_hint::plain(KeyCode::Char('z'))];");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1187, "Char", "'q'", "vec![crate::key_hint::plain(KeyCode::Char('q'))];");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1189, "Char", "'v'", "vec![crate::key_hint::plain(KeyCode::Char('v'))];");
  ("src/bottom_pane/textarea/vim_counts.rs", 51, "Char", "ch @ '0'..='9'", "let KeyCode::Char(ch @ '0'..='9') = key.code else {");
  ("src/bottom_pane/textarea/vim_search.rs", 133, "Esc", "", "(KeyCode::Esc, _) | (KeyCode::Char('c'), KeyModifiers::CONTROL) => {");
  ("src/bottom_pane/textarea/vim_search.rs", 133, "Char", "'c'", "(KeyCode::Esc, _) | (KeyCode::Char('c'), KeyModifiers::CONTROL) => {");
  ("src/bottom_pane/textarea/vim_search.rs", 137, "Backspace", "", "(KeyCode::Backspace, KeyModifiers::NONE) if input.editor.is_empty() => {");
  ("src/bottom_pane/textarea/vim_search.rs", 141, "Enter", "", "(KeyCode::Enter, KeyModifiers::NONE) => {}");
  ("src/bottom_pane/textarea.rs", 457, "Esc", "", "&& event.code == KeyCode::Esc");
  ("src/bottom_pane/textarea.rs", 773, "Char", "c", "code: KeyCode::Char(c),");
  ("src/bottom_pane/textarea.rs", 841, "Char", "'a'", "code: KeyCode::Char('a'),");
  ("src/bottom_pane/textarea.rs", 853, "Char", "'e'", "code: KeyCode::Char('e'),");
  ("src/bottom_pane/textarea.rs", 863, "Char", "c", "code: KeyCode::Char(c),");
  ("src/bottom_pane/textarea.rs", 910, "Esc", "", "if matches!(event.code, KeyCode::Esc) {");
  ("src/bottom_pane/textarea.rs", 2780, "Backspace", "", "t.input(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2853, "Char", "'i'", "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2854, "Char", "'h'", "t.input(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2855, "Esc", "", "t.input(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2867, "Insert", "", "t.input(KeyEvent::new(KeyCode::Insert, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2868, "Char", "'h'", "t.input(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2881, "Right", "", "(KeyCode::Right, 1),");
  ("src/bottom_pane/textarea.rs", 2882, "Down", "", "(KeyCode::Down, 4),");
  ("src/bottom_pane/textarea.rs", 2883, "Left", "", "(KeyCode::Left, 3),");
  ("src/bottom_pane/textarea.rs", 2884, "Up", "", "(KeyCode::Up, 0),");
  ("src/bottom_pane/textarea.rs", 2885, "Char", "'l'", "(KeyCode::Char('l'), 1),");
  ("src/bottom_pane/textarea.rs", 2886, "Char", "'j'", "(KeyCode::Char('j'), 4),");
  ("src/bottom_pane/textarea.rs", 2887, "Char", "'h'", "(KeyCode::Char('h'), 3),");
  ("src/bottom_pane/textarea.rs", 2888, "Char", "'k'", "(KeyCode::Char('k'), 0),");
  ("src/bottom_pane/textarea.rs", 2900, "Char", "'z'", "t.input(KeyEvent::new(KeyCode::Char('z'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2901, "Esc", "", "t.input(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2913, "Char", "'i'", "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2914, "Esc", "", "t.input(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2926, "Char", "'i'", "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2927, "Esc", "", "t.input(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2940, "Char", "'i'", "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2941, "Esc", "", "t.input(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2951, "Char", "'i'", "vec![key_hint::shift(KeyCode::Char('i'))];");
  ("src/bottom_pane/textarea.rs", 2955, "Char", "'I'", "t.input(KeyEvent::new(KeyCode::Char('I'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2965, "Char", "'a'", "vec![key_hint::shift(KeyCode::Char('a'))];");
  ("src/bottom_pane/textarea.rs", 2969, "Char", "'A'", "t.input(KeyEvent::new(KeyCode::Char('A'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 2981, "Char", "'c'", "t.input(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::SHIFT));");
  ("src/bottom_pane/textarea.rs", 2995, "Char", "'C'", "t.input(KeyEvent::new(KeyCode::Char('C'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3008, "Char", "'s'", "t.input(KeyEvent::new(KeyCode::Char('s'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3014, "Char", "'X'", "t.input(KeyEvent::new(KeyCode::Char('X'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3027, "Char", "'s'", "t.input(KeyEvent::new(KeyCode::Char('s'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3040, "Char", "'D'", "t.input(KeyEvent::new(KeyCode::Char('D'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3053, "Char", "'C'", "t.input(KeyEvent::new(KeyCode::Char('C'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3065, "Char", "'o'", "vec![key_hint::shift(KeyCode::Char('o'))];");
  ("src/bottom_pane/textarea.rs", 3069, "Char", "'O'", "t.input(KeyEvent::new(KeyCode::Char('O'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3082, "Char", "'o'", "t.input(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3095, "Char", "'o'", "t.input(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3108, "Char", "'d'", "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3109, "Char", "'w'", "t.input(KeyEvent::new(KeyCode::Char('w'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3121, "Char", "'c'", "t.input(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3122, "Char", "'i'", "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3123, "Char", "'w'", "t.input(KeyEvent::new(KeyCode::Char('w'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3137, "Char", "'y'", "t.input(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3138, "Char", "'a'", "t.input(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3139, "Char", "'w'", "t.input(KeyEvent::new(KeyCode::Char('w'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3149, "Char", "'d'", "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3150, "Char", "'i'", "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3151, "Char", "'W'", "t.input(KeyEvent::new(KeyCode::Char('W'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3163, "Char", "'d'", "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3164, "Char", "'a'", "t.input(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3165, "Char", "'w'", "t.input(KeyEvent::new(KeyCode::Char('w'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3174, "Char", "'c'", "t.input(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3175, "Char", "'i'", "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3176, "Char", "'W'", "t.input(KeyEvent::new(KeyCode::Char('W'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3190, "Char", "'c'", "t.input(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3191, "Char", "'i'", "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3192, "Char", "'b'", "t.input(KeyEvent::new(KeyCode::Char('b'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3202, "Char", "'d'", "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3203, "Char", "'a'", "t.input(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3204, "Char", "']'", "t.input(KeyEvent::new(KeyCode::Char(']'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3216, "Char", "'c'", "t.input(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3217, "Char", "'i'", "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3218, "Char", "'('), KeyModifiers::NONE", "t.input(KeyEvent::new(KeyCode::Char('('), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3229, "Char", "'c'", "t.input(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3230, "Char", "'i'", "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3231, "Char", "'\"'", "t.input(KeyEvent::new(KeyCode::Char('\"'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3245, "Char", "'c'", "t.input(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3246, "Char", "'i'", "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3247, "Char", "'\"'", "t.input(KeyEvent::new(KeyCode::Char('\"'), KeyModifiers::SHIFT));");
  ("src/bottom_pane/textarea.rs", 3257, "Char", "'d'", "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3258, "Char", "'i'", "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3259, "Char", "'\"'", "t.input(KeyEvent::new(KeyCode::Char('\"'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3271, "Char", "'d'", "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3272, "Char", "'i'", "t.input(KeyEvent::new(KeyCode::Char('i'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3274, "Esc", "", "t.input(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3287, "Char", "'d'", "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3290, "Char", "'z'", "t.input(KeyEvent::new(KeyCode::Char('z'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3304, "Char", "'e'", "t.input(KeyEvent::new(KeyCode::Char('e'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3308, "Char", "'x'", "t.input(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3322, "Char", "'e'", "t.input(KeyEvent::new(KeyCode::Char('e'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3335, "Char", "'d'", "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3336, "Char", "'e'", "t.input(KeyEvent::new(KeyCode::Char('e'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3348, "Char", "'e'", "t.input(KeyEvent::new(KeyCode::Char('e'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3363, "Char", "'e'", "t.input(KeyEvent::new(KeyCode::Char('e'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3366, "Char", "'e'", "t.input(KeyEvent::new(KeyCode::Char('e'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3376, "Char", "'$'", "t.input(KeyEvent::new(KeyCode::Char('$'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3380, "Char", "'x'", "t.input(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3392, "Char", "'y'", "t.input(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3393, "Char", "'y'", "t.input(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3394, "Char", "'p'", "t.input(KeyEvent::new(KeyCode::Char('p'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3458, "Left", "", "textarea.input(KeyEvent::new(KeyCode::Left, KeyModifiers::SUPER));");
  ("src/bottom_pane/textarea.rs", 3461, "Right", "", "textarea.input(KeyEvent::new(KeyCode::Right, KeyModifiers::SUPER));");
  ("src/bottom_pane/textarea.rs", 3464, "Backspace", "", "textarea.input(KeyEvent::new(KeyCode::Backspace, KeyModifiers::SUPER));");
  ("src/bottom_pane/textarea.rs", 3501, "Char", "'u'", "Arc::make_mut(&mut keymap).kill_whole_line = vec![key_hint::ctrl(KeyCode::Char('u'))];");
  ("src/bottom_pane/textarea.rs", 3504, "Char", "'u'", "KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL),");
  ("src/bottom_pane/textarea.rs", 3713, "Char", "'f'", "t.input(KeyEvent::new(KeyCode::Char('f'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/textarea.rs", 3716, "Char", "'b'", "t.input(KeyEvent::new(KeyCode::Char('b'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/textarea.rs", 3727, "Char", "'\\u{0002}'", "t.input(KeyEvent::new(KeyCode::Char('\\u{0002}'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3731, "Char", "'\\u{0006}'", "t.input(KeyEvent::new(KeyCode::Char('\\u{0006}'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3740, "Char", "'\\u{000a}'", "t.input(KeyEvent::new(KeyCode::Char('\\u{000a}'), KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3754, "Char", "'\\u{0010}'", "KeyEvent::new(KeyCode::Char('\\u{0010}'), KeyModifiers::NONE),");
  ("src/bottom_pane/textarea.rs", 3767, "Char", "'p'", "Arc::make_mut(&mut keymap).move_down = vec![crate::key_hint::ctrl(KeyCode::Char('p'))];");
  ("src/bottom_pane/textarea.rs", 3770, "Char", "'\\u{0010}'", "KeyEvent::new(KeyCode::Char('\\u{0010}'), KeyModifiers::NONE),");
  ("src/bottom_pane/textarea.rs", 3783, "Char", "'h'", "KeyCode::Char('h'),");
  ("src/bottom_pane/textarea.rs", 3792, "Backspace", "", "t.input(KeyEvent::new(KeyCode::Backspace, KeyModifiers::ALT));");
  ("src/bottom_pane/textarea.rs", 3802, "Backspace", "", "t.input(KeyEvent::new(KeyCode::Backspace, KeyModifiers::SHIFT));");
  ("src/bottom_pane/textarea.rs", 3809, "Delete", "", "t.input(KeyEvent::new(KeyCode::Delete, KeyModifiers::SHIFT));");
  ("src/bottom_pane/textarea.rs", 3823, "Backspace", "", "t.input(KeyEvent::new(KeyCode::Backspace, modifiers));");
  ("src/bottom_pane/textarea.rs", 3838, "Delete", "", "t.input(KeyEvent::new(KeyCode::Delete, modifiers));");
  ("src/bottom_pane/textarea.rs", 3848, "Backspace", "", "t.input(KeyEvent::new(KeyCode::Backspace, KeyModifiers::ALT));");
  ("src/bottom_pane/textarea.rs", 3857, "Delete", "", "t.input(KeyEvent::new(KeyCode::Delete, KeyModifiers::ALT));");
  ("src/bottom_pane/textarea.rs", 3863, "Delete", "", "t.input(KeyEvent::new(KeyCode::Delete, KeyModifiers::NONE));");
  ("src/bottom_pane/textarea.rs", 3872, "Char", "'d'", "t.input(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::ALT));");
  ("src/bottom_pane/textarea.rs", 3882, "Char", "'h'", "t.input(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/textarea.rs", 3888, "Char", "'h'", "t.input(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/textarea.rs", 3894, "Char", "'h'", "t.input(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/textarea.rs", 3904, "Char", "'c'", "KeyCode::Char('c'),");
  ("src/bottom_pane/user_verification_tests.rs", 79, "Enter", "", "view.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/user_verification_tests.rs", 84, "Enter", "", "view.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/user_verification_tests.rs", 99, "Esc", "", "for cancel_key in [KeyCode::Esc, KeyCode::Char('c'), KeyCode::Char('x')] {");
  ("src/bottom_pane/user_verification_tests.rs", 99, "Char", "'c'", "for cancel_key in [KeyCode::Esc, KeyCode::Char('c'), KeyCode::Char('x')] {");
  ("src/bottom_pane/user_verification_tests.rs", 99, "Char", "'x'", "for cancel_key in [KeyCode::Esc, KeyCode::Char('c'), KeyCode::Char('x')] {");
  ("src/bottom_pane/user_verification_tests.rs", 102, "Char", "'x'", "if cancel_key == KeyCode::Char('x') {");
  ("src/bottom_pane/user_verification_tests.rs", 103, "Char", "'x'", "view.approval_keymap.cancel = vec![crate::key_hint::plain(KeyCode::Char('x'))];");
  ("src/bottom_pane/user_verification_tests.rs", 144, "Char", "'v'", "view.approval_keymap.open_fullscreen = vec![crate::key_hint::ctrl(KeyCode::Char('v'))];");
  ("src/bottom_pane/user_verification_tests.rs", 146, "Char", "'v'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('v'), KeyModifiers::CONTROL));");
  ("src/bottom_pane/user_verification_tests.rs", 179, "Enter", "", "view.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/bottom_pane/user_verification_tests.rs", 231, "End", "", "crate::tui::TuiEvent::Key(KeyEvent::new(KeyCode::End, KeyModifiers::NONE)),");
  ("src/bottom_pane/warnings_view.rs", 116, "Char", "'k'", "let action = if key_hint::plain(KeyCode::Char('k')).is_press(event) {");
  ("src/bottom_pane/warnings_view_render.rs", 83, "Char", "'k'", "*binding != key_hint::plain(KeyCode::Char('k'))");
  ("src/bottom_pane/warnings_view_render.rs", 100, "Char", "'c'", ".unwrap_or_else(|| key_hint::ctrl(KeyCode::Char('c')).into())");
  ("src/bottom_pane/warnings_view_tests.rs", 62, "Char", "'x'", "for (navigation, index) in [(KeyCode::Char('x'), 1), (KeyCode::Left, 0)] {");
  ("src/bottom_pane/warnings_view_tests.rs", 62, "Left", "", "for (navigation, index) in [(KeyCode::Char('x'), 1), (KeyCode::Left, 0)] {");
  ("src/bottom_pane/warnings_view_tests.rs", 72, "Esc", "", "assert!(key(&mut view, KeyCode::Esc));");
  ("src/bottom_pane/warnings_view_tests.rs", 90, "PageDown", "", "key(&mut view, KeyCode::PageDown);");
  ("src/bottom_pane/warnings_view_tests.rs", 92, "End", "", "key(&mut view, KeyCode::End);");
  ("src/bottom_pane/warnings_view_tests.rs", 94, "Right", "", "key(&mut view, KeyCode::Right);");
  ("src/bottom_pane/warnings_view_tests.rs", 96, "Left", "", "key(&mut view, KeyCode::Left);");
  ("src/bottom_pane/warnings_view_tests.rs", 119, "Char", "'z'", "key(&mut view, KeyCode::Char('z'));");
  ("src/bottom_pane/warnings_view_tests.rs", 148, "Right", "", "assert!(!key(&mut view, KeyCode::Right));");
  ("src/bottom_pane/warnings_view_tests.rs", 149, "Right", "", "assert!(!key(&mut view, KeyCode::Right));");
  ("src/bottom_pane/warnings_view_tests.rs", 151, "Left", "", "key(&mut view, KeyCode::Left);");
  ("src/bottom_pane/warnings_view_tests.rs", 152, "F", "2", "assert!(key(&mut view, KeyCode::F(2)));");
  ("src/bottom_pane/warnings_view_tests.rs", 186, "Char", "'k'", "assert!(!key(&mut view, KeyCode::Char('k')));");
  ("src/bottom_pane/warnings_view_tests.rs", 191, "Char", "'k'", "KeyEvent::new_with_kind(KeyCode::Char('k'), KeyModifiers::NONE, KeyEventKind::Repeat);");
  ("src/bottom_pane/warnings_view_tests.rs", 194, "Left", "", "key(&mut view, KeyCode::Left);");
  ("src/bottom_pane/warnings_view_tests.rs", 195, "F", "2", "assert!(key(&mut view, KeyCode::F(2)));");
  ("src/bottom_pane/warnings_view_tests.rs", 235, "Down", "", "key(&mut view, KeyCode::Down);");
  ("src/bottom_pane/warnings_view_tests.rs", 239, "Down", "", "key(&mut view, KeyCode::Down);");
  ("src/chatwidget/clipboard.rs", 113, "Insert", "", "let shift_insert = cfg!(windows) && key_hint::shift(KeyCode::Insert).is_press(key);");
  ("src/chatwidget/clipboard.rs", 115, "Char", "c", "&& ((matches!(key.code, KeyCode::Char(c) if c.eq_ignore_ascii_case(&'v'))");
  ("src/chatwidget/clipboard.rs", 147, "Insert", "", "let text_fallback = (key.code == KeyCode::Insert");
  ("src/chatwidget/clipboard_tests.rs", 34, "Char", "'x'", "chat.handle_key_event(KeyCode::Char('x').into());");
  ("src/chatwidget/clipboard_tests.rs", 35, "Backspace", "", "chat.handle_key_event(KeyCode::Backspace.into());");
  ("src/chatwidget/clipboard_tests.rs", 37, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/chatwidget/interaction.rs", 249, "Char", "c", "code: KeyCode::Char(c),");
  ("src/chatwidget/interaction.rs", 256, "Char", "'r'", "|| (!key_hint::ctrl(KeyCode::Char('r')).is_press(key_event)");
  ("src/chatwidget/interaction.rs", 257, "Char", "'u'", "&& !key_hint::ctrl(KeyCode::Char('u')).is_press(key_event)))");
  ("src/chatwidget/interaction.rs", 288, "Esc", "", "if self.shortcut_overlay_visible() && key_hint::plain(KeyCode::Esc).is_press(key_event) {");
  ("src/chatwidget/interaction.rs", 303, "Char", "'c'", "|| key_hint::ctrl(KeyCode::Char('c')).is_press(key_event))");
  ("src/chatwidget/interaction.rs", 341, "Char", "c", "code: KeyCode::Char(c),");
  ("src/chatwidget/interaction.rs", 444, "BackTab", "", "code: KeyCode::BackTab,");
  ("src/chatwidget/interaction.rs", 845, "Char", "'c'", "let key = key_hint::ctrl(KeyCode::Char('c'));");
  ("src/chatwidget/interaction.rs", 850, "Char", "'c'", "KeyCode::Char('c'),");
  ("src/chatwidget/interaction.rs", 914, "Char", "c", "code: KeyCode::Char(c),");
  ("src/chatwidget/interaction.rs", 927, "Char", "'d'", "let key = key_hint::ctrl(KeyCode::Char('d'));");
  ("src/chatwidget/plugin_catalog.rs", 409, "Enter", "", "Span::from(key_hint::plain(KeyCode::Enter)),");
  ("src/chatwidget/plugin_catalog.rs", 412, "Esc", "", "Span::from(key_hint::plain(KeyCode::Esc)),");
  ("src/chatwidget/plugin_catalog.rs", 945, "Tab", "", "search_toggle_key: Some(crate::key_hint::plain(KeyCode::Tab)),");
  ("src/chatwidget/plugin_catalog.rs", 1298, "Tab", "", ".action_for(KeyEvent::from(KeyCode::Tab))");
  ("src/chatwidget/plugin_catalog.rs", 1309, "Char", "'u'", "let upgrade = crate::key_hint::ctrl(KeyCode::Char('u')).display_label();");
  ("src/chatwidget/plugin_catalog.rs", 1313, "Char", "'r'", "let remove = crate::key_hint::ctrl(KeyCode::Char('r')).display_label();");
  ("src/chatwidget/plugins.rs", 759, "Char", "'r'", "let remove_marketplace = key_hint::ctrl(KeyCode::Char('r')).is_press(key_event);");
  ("src/chatwidget/plugins.rs", 760, "Char", "'u'", "let upgrade_marketplace = key_hint::ctrl(KeyCode::Char('u')).is_press(key_event);");
  ("src/chatwidget/questions.rs", 377, "Esc", "", "if key.code == KeyCode::Esc && self.local_settings.tui.question_esc_back && !editing {");
  ("src/chatwidget/questions.rs", 381, "Char", "'c'", "} else if key_hint::ctrl(KeyCode::Char('c')).is_press(key) {");
  ("src/chatwidget/quick_dials.rs", 271, "Char", "char::from(b'0' + slot)", "key_hint::plain(KeyCode::Char(char::from(b'0' + slot))).into(),");
  ("src/chatwidget/quick_dials.rs", 545, "Enter", "", "if key.kind != KeyEventKind::Press || key.code == KeyCode::Enter {");
  ("src/chatwidget/quick_dials.rs", 558, "Esc", "", "KeyCode::Esc => true,");
  ("src/chatwidget/quick_dials.rs", 559, "Char", "'n'", "KeyCode::Char('n') => {");
  ("src/chatwidget/quick_dials.rs", 563, "Char", "'s'", "KeyCode::Char('s') => {");
  ("src/chatwidget/quick_dials.rs", 567, "Char", "'e'", "KeyCode::Char('e') => {");
  ("src/chatwidget/quick_dials.rs", 571, "Char", "'d'", "KeyCode::Char('d') => {");
  ("src/chatwidget/quick_dials.rs", 575, "Char", "c @ '0'..='9'", "KeyCode::Char(c @ '0'..='9') => {");
  ("src/chatwidget/rate_limits.rs", 783, "Char", "'y'", "display_shortcut: Some(key_hint::plain(KeyCode::Char('y')).into()),");
  ("src/chatwidget/rate_limits.rs", 790, "Char", "'n'", "display_shortcut: Some(key_hint::plain(KeyCode::Char('n')).into()),");
  ("src/chatwidget/read_only.rs", 58, "Esc", "", "&& (matches!(key.code, KeyCode::Esc | KeyCode::Char('n'))");
  ("src/chatwidget/read_only.rs", 58, "Char", "'n'", "&& (matches!(key.code, KeyCode::Esc | KeyCode::Char('n'))");
  ("src/chatwidget/read_only.rs", 59, "Char", "'c'", "|| (key.code == KeyCode::Char('c') && self.rollout_path().is_some()))");
  ("src/chatwidget/read_only.rs", 62, "Char", "'c' | 'C'", "KeyCode::Char('c' | 'C') => {");
  ("src/chatwidget/read_only.rs", 65, "Char", "ch", "KeyCode::Char(ch) if KeyModifiers::SHIFT.contains(key.modifiers) => {");
  ("src/chatwidget/read_only.rs", 74, "Esc", "", "KeyCode::Esc => key.modifiers.is_empty(),");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 134, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 23, "Down", "", ".handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 25, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 44, "Home", "", ".handle_key_event(KeyEvent::new(KeyCode::Home, KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 46, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 69, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 80, "Home", "", ".handle_key_event(KeyEvent::new(KeyCode::Home, KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 82, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 102, "Down", "", ".handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 104, "Char", "' '", ".handle_key_event(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 111, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 132, "Char", "' '", ".handle_key_event(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 134, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 142, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 160, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 197, "Esc", "", "for key in [KeyCode::Esc, KeyCode::Enter] {");
  ("src/chatwidget/realtime_settings_tests.rs", 197, "Enter", "", "for key in [KeyCode::Esc, KeyCode::Enter] {");
  ("src/chatwidget/realtime_settings_tests.rs", 198, "Enter", "", "if sound_parent && key == KeyCode::Enter {");
  ("src/chatwidget/realtime_settings_tests.rs", 203, "Enter", "", "if key == KeyCode::Enter {");
  ("src/chatwidget/realtime_settings_tests.rs", 205, "End", "", ".handle_key_event(KeyEvent::new(KeyCode::End, KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 267, "Char", "'2'", ".handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 276, "Char", "'a'", ".handle_key_event(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 288, "Char", "'4'", ".handle_key_event(KeyEvent::new(KeyCode::Char('4'), KeyModifiers::NONE));");
  ("src/chatwidget/realtime_settings_tests.rs", 315, "Char", "'2'", ".handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/chatwidget/reconnect.rs", 165, "Char", "'r'", "crate::key_hint::ctrl(KeyCode::Char('r')).display_label(),");
  ("src/chatwidget/reconnect.rs", 175, "Char", "'c'", "crate::key_hint::ctrl(KeyCode::Char('c')).display_label(),");
  ("src/chatwidget/reconnect.rs", 347, "Char", "'c'", "if crate::key_hint::ctrl(KeyCode::Char('c')).is_press(key) {");
  ("src/chatwidget/reconnect.rs", 350, "Char", "'r'", "&& crate::key_hint::ctrl(KeyCode::Char('r')).is_press(key)");
  ("src/chatwidget/reconnect.rs", 462, "Null", "", "&& (key.code == KeyCode::Null || self.handle_startup_submission_key(key));");
  ("src/chatwidget/reconnect.rs", 495, "Null", "", "KeyEvent::new(KeyCode::Null, KeyModifiers::NONE),");
  ("src/chatwidget/rendering.rs", 177, "Esc", "", "let escape = crate::key_hint::plain(KeyCode::Esc).display_label();");
  ("src/chatwidget/rendering.rs", 195, "Char", "'c'", "crate::key_hint::ctrl(KeyCode::Char('c')).display_label(),");
  ("src/chatwidget/rendering.rs", 196, "Char", "'q'", "crate::key_hint::plain(KeyCode::Char('q')).display_label(),");
  ("src/chatwidget/rendering_tests.rs", 300, "Char", "'k'", "keymap.app.open_transcript = vec![crate::key_hint::ctrl(KeyCode::Char('k'))];");
  ("src/chatwidget/rendering_tests.rs", 617, "Char", "'x'", "restored.handle_key_event(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));");
  ("src/chatwidget/rendering_tests.rs", 618, "Enter", "", "restored.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/session_model_selection.rs", 103, "Char", "'s'", "let key = key_hint::plain(KeyCode::Char('s'));");
  ("src/chatwidget/startup_submission.rs", 150, "Esc", "", "if key.code == KeyCode::Esc || key_hint::ctrl(KeyCode::Char('c')).is_press(key) {");
  ("src/chatwidget/startup_submission.rs", 150, "Char", "'c'", "if key.code == KeyCode::Esc || key_hint::ctrl(KeyCode::Char('c')).is_press(key) {");
  ("src/chatwidget/startup_submission.rs", 161, "Esc", "", "if key.code == KeyCode::Esc {");
  ("src/chatwidget/status_view.rs", 96, "Char", "key", "let code = KeyCode::Char(key);");
  ("src/chatwidget/status_view.rs", 124, "Up", "", "(KeyCode::Up, ListAction::MoveUp),");
  ("src/chatwidget/status_view.rs", 125, "Down", "", "(KeyCode::Down, ListAction::MoveDown),");
  ("src/chatwidget/status_view.rs", 126, "Char", "'j'", "(KeyCode::Char('j'), ListAction::MoveDown),");
  ("src/chatwidget/status_view.rs", 127, "Char", "'k'", "(KeyCode::Char('k'), ListAction::MoveUp),");
  ("src/chatwidget/tests/app_server.rs", 130, "Right", "", "chat.handle_key_event(KeyCode::Right.into());");
  ("src/chatwidget/tests/app_server.rs", 132, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/app_server.rs", 190, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/chatwidget/tests/app_server.rs", 325, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/app_server.rs", 371, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/tests/app_server.rs", 372, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/tests/app_server.rs", 373, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/app_server.rs", 384, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/app_server.rs", 385, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/chatwidget/tests/app_server.rs", 408, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/chatwidget/tests/app_server.rs", 409, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/app_server.rs", 436, "Enter", "", "for key in [KeyCode::Enter, KeyCode::Esc] {");
  ("src/chatwidget/tests/app_server.rs", 436, "Esc", "", "for key in [KeyCode::Enter, KeyCode::Esc] {");
  ("src/chatwidget/tests/app_server.rs", 620, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/app_server.rs", 723, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/app_server.rs", 1119, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/app_server.rs", 1313, "Enter", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/chatwidget/tests/app_server.rs", 1533, "Right", "", "chat.handle_key_event(KeyCode::Right.into());");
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
   chatwidget/plan_implementation.rs line 51 enables the
   clear-context item only when the approved plan is
   non-empty after Rust str::trim (Unicode White_Space);
   Codex_cloud_ide_permissions_plan_readonly_surface
   .plan_implementation_items tested blankness with OCaml
   String.trim (ASCII whitespace only), so an NBSP-only
   or ideographic-space-only plan wrongly enabled
   clear-context instead of showing the no-approved-plan
   reason.  Negative probe: Unicode-blank plans stay
   disabled; a real plan padded with NBSP still enables. *)
let plan_implementation_unicode_trim_pin =
  let module P =
    Codex_cloud_ide_permissions_plan_readonly_surface
  in
  let nbsp = "\194\160" in
  let ideo = "\227\128\128" in
  let clear_item plan =
    List.nth
      (P.plan_implementation_items ~has_default_mask:true
         ~plan_markdown:(Some plan) ~usage_label:None)
      1
  in
  (clear_item nbsp).P.si_disabled_reason
  = Some P.plan_implementation_no_approved_plan
  && (clear_item nbsp).P.si_action = None
  && (clear_item ideo).P.si_disabled_reason
     = Some P.plan_implementation_no_approved_plan
  && (clear_item (nbsp ^ "# Plan" ^ ideo)).P.si_disabled_reason
     = None
  && (clear_item (nbsp ^ "# Plan" ^ ideo)).P.si_action
     = Some "ImplementPlanInFreshSession"

let key_code_mcp_elicitation_app_server_tests_pin =
  List.length embodied_entries = 700
  && count_variant "Char" = 323
  && count_variant "Esc" = 73
  && count_variant "Enter" = 65
  && count_variant "F" = 35
  && count_variant "Backspace" = 29
  && count_variant "Tab" = 29
  && count_variant "Down" = 26
  && count_variant "Left" = 17
  && count_variant "PageDown" = 17
  && count_variant "Modifier" = 14
  && count_variant "Right" = 13
  && count_variant "Up" = 11
  && count_variant "End" = 11
  && count_variant "Delete" = 9
  && count_variant "Home" = 8
  && count_variant "Insert" = 5
  && count_variant "PageUp" = 5
  && count_variant "Null" = 3
  && count_variant "BackTab" = 2
  && count_variant "CapsLock" = 1
  && count_variant "Menu" = 1
  && count_variant "PrintScreen" = 1
  && count_variant "ScrollLock" = 1
  && count_variant "Pause" = 1
  && List.length distinct_files = 52
  && (match embodied_entries with
      | (path, line, variant, arg, _) :: _ ->
          path = "src/bottom_pane/mcp_server_elicitation.rs"
          && line = 2311 && variant = "Char" && arg = "'n'"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, variant, arg, _ ->
          path = "src/chatwidget/tests/app_server.rs"
          && line = 1533 && variant = "Right" && arg = ""
      | exception _ -> false)
  && count_category K.Character_key = 323
  && count_category K.Confirm_key = 65
  && count_category K.Cancel_key = 73
  && count_category K.Navigation_key = 108
  && count_category K.Editing_key = 43
  && count_category K.Focus_key = 31
  && count_category K.Function_key = 35
  && count_category K.Modifier_key = 15
  && count_category K.System_key = 4
  && count_category K.Placeholder_key = 3
  && List.for_all
       (fun (_, _, variant, arg, _) ->
         match K.category_of_variant variant with
         | K.Unknown_variant _ -> false
         | _ -> K.code_of_occurrence variant arg <> None)
       embodied_entries
  && plan_implementation_unicode_trim_pin
