(* Key-code occurrence semantics surface: ninth embodied
   chunk of the key-event branch census opened in round
   fifty-eight.  Upstream codex-rs/tui at 52baeae; census
   definition in codex_key_code_census_registry (every
   named-variant KeyCode occurrence, path-component order,
   then line, then column; 7,416 in 399 files).  This
   chunk embodies occurrences 5,601..6,300
   (src/keymap/chords_tests.rs:541 KeyCode::Char('x') ..
   src/oss_selection.rs:86 KeyCode::Left;
   Char 374, F 52, Enter 49, Esc 41, Down 34, Up 24,
   Right 23, Left 21, Backspace 17, Home 11, Tab 11,
   PageUp 9, PageDown 9, BackTab 8, End 8, Delete 8,
   Insert 1) across 29 files, each entry carrying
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
  ("src/keymap/chords_tests.rs", 541, "Char", "'x'", "let prefix = key_event(key_hint::ctrl(KeyCode::Char('x')));");
  ("src/keymap/chords_tests.rs", 550, "Esc", "", "KeyEvent::new(KeyCode::Esc, crossterm::event::KeyModifiers::NONE),");
  ("src/keymap/chords_tests.rs", 566, "Char", "'t'", "key_event(key_hint::ctrl(KeyCode::Char('t'))),");
  ("src/keymap/chords_tests.rs", 584, "Char", "'x'", "key_event(key_hint::ctrl(KeyCode::Char('x'))),");
  ("src/keymap/chords_tests.rs", 592, "Home", "", "KeyCode::Home.into(),");
  ("src/keymap/chords_tests.rs", 618, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/keymap/chords_tests.rs", 619, "Char", "'c'", "KeyCode::Char('c'),");
  ("src/keymap/chords_tests.rs", 625, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/keymap/chords_tests.rs", 626, "Char", "'c'", "KeyCode::Char('c'),");
  ("src/keymap/chords_tests.rs", 632, "F", "12", "KeyCode::F(12).into(),");
  ("src/keymap/chords_tests.rs", 633, "Char", "'t'", "KeyCode::Char('t'),");
  ("src/keymap/chords_tests.rs", 654, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/keymap/chords_tests.rs", 667, "F", "12", "matcher.advance(KeyCode::F(12).into(), &runtime.chords, combined),");
  ("src/keymap/chords_tests.rs", 684, "Char", "'x'", "let prefix = KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL);");
  ("src/keymap/chords_tests.rs", 690, "Char", "'c'", "matcher.advance(KeyCode::Char('c').into(), &runtime.chords, contexts)");
  ("src/keymap/chords_tests.rs", 719, "F", "7", "let undo = KeyEvent::new(KeyCode::F(7), KeyModifiers::NONE);");
  ("src/keymap/chords_tests.rs", 720, "Char", "'r'", "let redo = KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL);");
  ("src/keymap/conflict_tests.rs", 45, "Char", "letter", "&[crate::key_hint::ctrl(super::KeyCode::Char(letter))]");
  ("src/keymap/conflict_tests.rs", 175, "F", "4", ".contains(&key_hint::plain(KeyCode::F(4)))");
  ("src/keymap/conflict_tests.rs", 189, "F", "12", "vec![key_hint::plain(KeyCode::F(12))],");
  ("src/keymap/conflict_tests.rs", 194, "PageUp", "", "vec![key_hint::plain(KeyCode::PageUp)],");
  ("src/keymap/conflict_tests.rs", 230, "F", "3", "for (configured, remaining) in [(\"/\", KeyCode::F(3)), (\"f3\", KeyCode::Char('/'))] {");
  ("src/keymap/conflict_tests.rs", 230, "Char", "'/'", "for (configured, remaining) in [(\"/\", KeyCode::F(3)), (\"f3\", KeyCode::Char('/'))] {");
  ("src/keymap/global_find_tests.rs", 23, "F", "3", "assert!(!runtime.app.find_transcript.is_pressed(KeyCode::F(3).into()));");
  ("src/keymap/global_find_tests.rs", 24, "F", "3", "assert!(runtime.pager.find.is_pressed(KeyCode::F(3).into()));");
  ("src/keymap/global_find_tests.rs", 25, "Char", "'/'", "assert!(runtime.pager.find.is_pressed(KeyCode::Char('/').into()));");
  ("src/keymap/global_find_tests.rs", 30, "Char", "'f'", ".is_pressed(KeyEvent::new(KeyCode::Char('f'), KeyModifiers::CONTROL))");
  ("src/keymap/global_find_tests.rs", 42, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/keymap/global_find_tests.rs", 49, "Char", "'f'", "matcher.advance(KeyCode::Char('f').into(), &runtime.chords, context)");
  ("src/keymap/global_find_tests.rs", 69, "F", "3", "assert!(!runtime.app.find_transcript.is_pressed(KeyCode::F(3).into()));");
  ("src/keymap/leader.rs", 17, "Char", "'x'", "let default = key_hint::ctrl(KeyCode::Char('x'));");
  ("src/keymap/leader.rs", 50, "Char", "_", "if matches!(key, KeyCode::Char(_))");
  ("src/keymap/leader.rs", 61, "Char", "'z'", "if *prefix == key_hint::ctrl(KeyCode::Char('z')) {");
  ("src/keymap/navigation.rs", 13, "Right", "", "if self.action_for(KeyCode::Right.into()) == Some(ListAction::MoveRight) {");
  ("src/keymap/navigation.rs", 19, "Left", "", "!matches!(code, KeyCode::Left | KeyCode::Right)");
  ("src/keymap/navigation.rs", 19, "Right", "", "!matches!(code, KeyCode::Left | KeyCode::Right)");
  ("src/keymap/navigation.rs", 22, "Tab", "", "KeyCode::Tab");
  ("src/keymap/navigation.rs", 23, "BackTab", "", "| KeyCode::BackTab");
  ("src/keymap/navigation.rs", 24, "Char", "'?'", "| KeyCode::Char('?')");
  ("src/keymap/navigation.rs", 25, "Backspace", "", "| KeyCode::Backspace");
  ("src/keymap/navigation_tests.rs", 9, "F", "6", "Arc::make_mut(&mut keymap.vim_normal).move_left = vec![key_hint::plain(KeyCode::F(6))];");
  ("src/keymap/navigation_tests.rs", 10, "F", "7", "Arc::make_mut(&mut keymap.vim_normal).move_right = vec![key_hint::plain(KeyCode::F(7))];");
  ("src/keymap/navigation_tests.rs", 12, "Tab", "", "KeyCode::Tab,");
  ("src/keymap/navigation_tests.rs", 13, "BackTab", "", "KeyCode::BackTab,");
  ("src/keymap/navigation_tests.rs", 14, "Char", "'?'", "KeyCode::Char('?'),");
  ("src/keymap/navigation_tests.rs", 15, "Backspace", "", "KeyCode::Backspace,");
  ("src/keymap/navigation_tests.rs", 22, "F", "6", "[KeyCode::F(6), KeyCode::F(7)].map(|key| list.action_for(key.into())),");
  ("src/keymap/navigation_tests.rs", 22, "F", "7", "[KeyCode::F(6), KeyCode::F(7)].map(|key| list.action_for(key.into())),");
  ("src/keymap/navigation_tests.rs", 31, "F", "7", "keymap.list.accept.push(key_hint::plain(KeyCode::F(7)));");
  ("src/keymap/navigation_tests.rs", 34, "F", "7", "list.action_for(KeyCode::F(7).into()),");
  ("src/keymap/select_transcript_tests.rs", 24, "Char", "'['", "matcher.advance(KeyCode::Char('[').into(), &runtime.chords, contexts)");
  ("src/keymap/select_transcript_tests.rs", 41, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/keymap/select_transcript_tests.rs", 54, "F", "6", "KeyCode::F(6).into(),");
  ("src/keymap/unicode_tests.rs", 28, "Char", "'N'", "KeyBinding::new(KeyCode::Char('N'), KeyModifiers::NONE),");
  ("src/keymap/unicode_tests.rs", 29, "Char", "'n'", "KeyBinding::new(KeyCode::Char('n'), KeyModifiers::SHIFT),");
  ("src/keymap/unicode_tests.rs", 41, "Char", "ch", ".is_pressed(KeyEvent::new(KeyCode::Char(ch), modifiers))");
  ("src/keymap/unicode_tests.rs", 48, "Char", "'n'", ".is_pressed(KeyEvent::new(KeyCode::Char('n'), KeyModifiers::NONE))");
  ("src/keymap/unicode_tests.rs", 71, "Char", "ch", "..KeyEvent::new(KeyCode::Char(ch), other_modifiers | shift)");
  ("src/keymap/unicode_tests.rs", 91, "Char", "'ф'", ".action_for(KeyEvent::new(KeyCode::Char('ф'), other_modifiers)),");
  ("src/keymap/unicode_tests.rs", 98, "Char", "'Ф'", ".action_for(KeyEvent::new(KeyCode::Char('Ф'), KeyModifiers::CONTROL,)),");
  ("src/keymap/unicode_tests.rs", 137, "BackTab", "", "KeyEvent::new(KeyCode::BackTab, KeyModifiers::NONE),");
  ("src/keymap/unicode_tests.rs", 138, "BackTab", "", "KeyEvent::new(KeyCode::BackTab, KeyModifiers::SHIFT),");
  ("src/keymap/unicode_tests.rs", 139, "Tab", "", "KeyEvent::new(KeyCode::Tab, KeyModifiers::SHIFT),");
  ("src/keymap/unicode_tests.rs", 193, "Char", "ch", "let event = KeyEvent::new(KeyCode::Char(ch), modifiers);");
  ("src/keymap/unicode_tests.rs", 201, "Char", "ascii", "let binding = KeyBinding::new(KeyCode::Char(ascii), KeyModifiers::SHIFT);");
  ("src/keymap/unicode_tests.rs", 202, "Char", "unicode", "assert!(!binding.is_press(KeyEvent::new(KeyCode::Char(unicode), KeyModifiers::NONE)));");
  ("src/keymap/unicode_tests.rs", 203, "Char", "unicode", "assert!(!binding.is_press(KeyEvent::new(KeyCode::Char(unicode), KeyModifiers::SHIFT)));");
  ("src/keymap/vim_search.rs", 19, "Char", "'/'", "forward: vec![plain(KeyCode::Char('/'))],");
  ("src/keymap/vim_search.rs", 20, "Char", "'?'", "backward: vec![plain(KeyCode::Char('?')), shift(KeyCode::Char('?'))],");
  ("src/keymap/vim_search.rs", 20, "Char", "'?'", "backward: vec![plain(KeyCode::Char('?')), shift(KeyCode::Char('?'))],");
  ("src/keymap/vim_search.rs", 21, "Char", "'n'", "next: vec![plain(KeyCode::Char('n'))],");
  ("src/keymap/vim_search.rs", 22, "Char", "'N'", "previous: vec![plain(KeyCode::Char('N')), shift(KeyCode::Char('n'))],");
  ("src/keymap/vim_search.rs", 22, "Char", "'n'", "previous: vec![plain(KeyCode::Char('N')), shift(KeyCode::Char('n'))],");
  ("src/keymap/voice_tests.rs", 62, "Char", "'x'", "let prefix = KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL);");
  ("src/keymap/voice_tests.rs", 63, "Char", "'m'", "let completion = KeyEvent::new(KeyCode::Char('m'), KeyModifiers::NONE);");
  ("src/keymap/voice_tests.rs", 183, "F", "8", "let prefix = KeyEvent::new(KeyCode::F(8), KeyModifiers::NONE);");
  ("src/keymap/voice_tests.rs", 204, "Char", "'v'", "KeyEvent::new(KeyCode::Char('v'), KeyModifiers::NONE),");
  ("src/keymap.rs", 728, "Char", "'c'", "&& fallback.code == KeyCode::Char('c')");
  ("src/keymap.rs", 868, "F", "9", "&& binding.chord.prefix.parts() == key_hint::plain(KeyCode::F(9)).parts()");
  ("src/keymap.rs", 1063, "F", "8", "&& binding.chord.prefix.parts() == key_hint::plain(KeyCode::F(8)).parts()");
  ("src/keymap.rs", 1637, "Down", "", "(\"alt-down\", key_hint::alt(KeyCode::Down)),");
  ("src/keymap.rs", 1638, "Right", "", "(\"shift-right\", key_hint::shift(KeyCode::Right)),");
  ("src/keymap.rs", 1644, "Char", "']'", "vec![(\"ctrl-]\", key_hint::ctrl(KeyCode::Char(']')))],");
  ("src/keymap.rs", 1669, "Down", "", ".retain(|binding| *binding != key_hint::shift(KeyCode::Down));");
  ("src/keymap.rs", 1675, "Up", "", ".retain(|binding| *binding != key_hint::shift(KeyCode::Up));");
  ("src/keymap.rs", 2075, "Char", "'z'", "let mut undo = vec![KeyBinding::new(KeyCode::Char('z'), undo_modifier)];");
  ("src/keymap.rs", 2077, "Char", "'z'", "undo.push(KeyBinding::new(KeyCode::Char('z'), KeyModifiers::SUPER));");
  ("src/keymap.rs", 2079, "F", "7", "undo.push(key_hint::plain(KeyCode::F(7)));");
  ("src/keymap.rs", 2109, "Char", "'t'", "open_transcript: default_bindings![ctrl(KeyCode::Char('t'))],");
  ("src/keymap.rs", 2110, "F", "3", "find_transcript: default_bindings![plain(KeyCode::F(3))],");
  ("src/keymap.rs", 2112, "F", "4", "focus_activity: default_bindings![plain(KeyCode::F(4))],");
  ("src/keymap.rs", 2113, "F", "2", "open_warnings: default_bindings![plain(KeyCode::F(2))],");
  ("src/keymap.rs", 2114, "Char", "'g'", "open_external_editor: default_bindings![ctrl(KeyCode::Char('g'))],");
  ("src/keymap.rs", 2115, "Char", "'o'", "copy: default_bindings![ctrl(KeyCode::Char('o'))],");
  ("src/keymap.rs", 2116, "Char", "'l'", "clear_terminal: default_bindings![ctrl(KeyCode::Char('l'))],");
  ("src/keymap.rs", 2119, "Char", "'r'", "toggle_raw_output: default_bindings![alt(KeyCode::Char('r'))],");
  ("src/keymap.rs", 2120, "Char", "'/'", "toggle_side_conversation: default_bindings![ctrl(KeyCode::Char('/'))],");
  ("src/keymap.rs", 2127, "F", "8", "toggle_voice: default_bindings![plain(KeyCode::F(8))],");
  ("src/keymap.rs", 2128, "F", "9", "toggle_voice_mute: default_bindings![plain(KeyCode::F(9))],");
  ("src/keymap.rs", 2130, "Esc", "", "interrupt_turn: default_bindings![plain(KeyCode::Esc)],");
  ("src/keymap.rs", 2132, "Char", "','", "alt(KeyCode::Char(',')),");
  ("src/keymap.rs", 2133, "Down", "", "shift(KeyCode::Down)");
  ("src/keymap.rs", 2136, "Char", "'.'", "alt(KeyCode::Char('.')),");
  ("src/keymap.rs", 2137, "Up", "", "shift(KeyCode::Up)");
  ("src/keymap.rs", 2141, "Left", "", "edit_queued_message: default_bindings![shift(KeyCode::Left), alt(KeyCode::Up)],");
  ("src/keymap.rs", 2141, "Up", "", "edit_queued_message: default_bindings![shift(KeyCode::Left), alt(KeyCode::Up)],");
  ("src/keymap.rs", 2142, "Right", "", "prompt_stack_back: default_bindings![shift(KeyCode::Right), alt(KeyCode::Down)],");
  ("src/keymap.rs", 2142, "Down", "", "prompt_stack_back: default_bindings![shift(KeyCode::Right), alt(KeyCode::Down)],");
  ("src/keymap.rs", 2143, "Char", "']'", "skip_question: default_bindings![ctrl(KeyCode::Char(']'))],");
  ("src/keymap.rs", 2146, "Enter", "", "submit: default_bindings![plain(KeyCode::Enter)],");
  ("src/keymap.rs", 2147, "Tab", "", "queue: default_bindings![plain(KeyCode::Tab)],");
  ("src/keymap.rs", 2149, "Char", "'?'", "plain(KeyCode::Char('?')),");
  ("src/keymap.rs", 2150, "Char", "'?'", "shift(KeyCode::Char('?'))");
  ("src/keymap.rs", 2152, "Char", "'r'", "history_search_previous: default_bindings![ctrl(KeyCode::Char('r'))],");
  ("src/keymap.rs", 2153, "Char", "'s'", "history_search_next: default_bindings![ctrl(KeyCode::Char('s'))],");
  ("src/keymap.rs", 2159, "Char", "'j'", "ctrl(KeyCode::Char('j')),");
  ("src/keymap.rs", 2160, "Char", "'m'", "ctrl(KeyCode::Char('m')),");
  ("src/keymap.rs", 2161, "Enter", "", "plain(KeyCode::Enter),");
  ("src/keymap.rs", 2162, "Enter", "", "shift(KeyCode::Enter),");
  ("src/keymap.rs", 2163, "Enter", "", "alt(KeyCode::Enter)");
  ("src/keymap.rs", 2165, "Left", "", "move_left: default_bindings![plain(KeyCode::Left), ctrl(KeyCode::Char('b'))],");
  ("src/keymap.rs", 2165, "Char", "'b'", "move_left: default_bindings![plain(KeyCode::Left), ctrl(KeyCode::Char('b'))],");
  ("src/keymap.rs", 2166, "Right", "", "move_right: default_bindings![plain(KeyCode::Right), ctrl(KeyCode::Char('f'))],");
  ("src/keymap.rs", 2166, "Char", "'f'", "move_right: default_bindings![plain(KeyCode::Right), ctrl(KeyCode::Char('f'))],");
  ("src/keymap.rs", 2167, "Up", "", "move_up: default_bindings![plain(KeyCode::Up), ctrl(KeyCode::Char('p'))],");
  ("src/keymap.rs", 2167, "Char", "'p'", "move_up: default_bindings![plain(KeyCode::Up), ctrl(KeyCode::Char('p'))],");
  ("src/keymap.rs", 2168, "Down", "", "move_down: default_bindings![plain(KeyCode::Down), ctrl(KeyCode::Char('n'))],");
  ("src/keymap.rs", 2168, "Char", "'n'", "move_down: default_bindings![plain(KeyCode::Down), ctrl(KeyCode::Char('n'))],");
  ("src/keymap.rs", 2170, "Char", "'b'", "alt(KeyCode::Char('b')),");
  ("src/keymap.rs", 2171, "Left", "", "raw(KeyBinding::new(KeyCode::Left, KeyModifiers::ALT)),");
  ("src/keymap.rs", 2172, "Left", "", "raw(KeyBinding::new(KeyCode::Left, KeyModifiers::CONTROL))");
  ("src/keymap.rs", 2175, "Char", "'f'", "alt(KeyCode::Char('f')),");
  ("src/keymap.rs", 2176, "Right", "", "raw(KeyBinding::new(KeyCode::Right, KeyModifiers::ALT)),");
  ("src/keymap.rs", 2177, "Right", "", "raw(KeyBinding::new(KeyCode::Right, KeyModifiers::CONTROL))");
  ("src/keymap.rs", 2180, "Home", "", "plain(KeyCode::Home),");
  ("src/keymap.rs", 2181, "Char", "'a'", "ctrl(KeyCode::Char('a')),");
  ("src/keymap.rs", 2182, "Left", "", "raw(KeyBinding::new(KeyCode::Left, KeyModifiers::SUPER))");
  ("src/keymap.rs", 2185, "End", "", "plain(KeyCode::End),");
  ("src/keymap.rs", 2186, "Char", "'e'", "ctrl(KeyCode::Char('e')),");
  ("src/keymap.rs", 2187, "Right", "", "raw(KeyBinding::new(KeyCode::Right, KeyModifiers::SUPER))");
  ("src/keymap.rs", 2190, "Backspace", "", "plain(KeyCode::Backspace),");
  ("src/keymap.rs", 2191, "Backspace", "", "shift(KeyCode::Backspace),");
  ("src/keymap.rs", 2192, "Char", "'h'", "ctrl(KeyCode::Char('h'))");
  ("src/keymap.rs", 2195, "Delete", "", "plain(KeyCode::Delete),");
  ("src/keymap.rs", 2196, "Delete", "", "shift(KeyCode::Delete),");
  ("src/keymap.rs", 2197, "Char", "'d'", "ctrl(KeyCode::Char('d'))");
  ("src/keymap.rs", 2200, "Backspace", "", "alt(KeyCode::Backspace),");
  ("src/keymap.rs", 2201, "Backspace", "", "ctrl(KeyCode::Backspace),");
  ("src/keymap.rs", 2203, "Backspace", "", "KeyCode::Backspace,");
  ("src/keymap.rs", 2206, "Char", "'w'", "ctrl(KeyCode::Char('w')),");
  ("src/keymap.rs", 2208, "Char", "'h'", "KeyCode::Char('h'),");
  ("src/keymap.rs", 2213, "Delete", "", "alt(KeyCode::Delete),");
  ("src/keymap.rs", 2214, "Delete", "", "ctrl(KeyCode::Delete),");
  ("src/keymap.rs", 2216, "Delete", "", "KeyCode::Delete,");
  ("src/keymap.rs", 2219, "Char", "'d'", "alt(KeyCode::Char('d'))");
  ("src/keymap.rs", 2222, "Char", "'u'", "ctrl(KeyCode::Char('u')),");
  ("src/keymap.rs", 2223, "Backspace", "", "raw(KeyBinding::new(KeyCode::Backspace, KeyModifiers::SUPER))");
  ("src/keymap.rs", 2226, "Char", "'k'", "kill_line_end: default_bindings![ctrl(KeyCode::Char('k'))],");
  ("src/keymap.rs", 2227, "Char", "'y'", "yank: default_bindings![ctrl(KeyCode::Char('y'))],");
  ("src/keymap.rs", 2230, "Char", "'i'", "enter_insert: default_bindings![plain(KeyCode::Char('i')), plain(KeyCode::Insert)],");
  ("src/keymap.rs", 2230, "Insert", "", "enter_insert: default_bindings![plain(KeyCode::Char('i')), plain(KeyCode::Insert)],");
  ("src/keymap.rs", 2231, "Char", "'a'", "append_after_cursor: default_bindings![plain(KeyCode::Char('a'))],");
  ("src/keymap.rs", 2233, "Char", "'a'", "shift(KeyCode::Char('a')),");
  ("src/keymap.rs", 2234, "Char", "'A'", "plain(KeyCode::Char('A'))");
  ("src/keymap.rs", 2237, "Char", "'i'", "shift(KeyCode::Char('i')),");
  ("src/keymap.rs", 2238, "Char", "'I'", "plain(KeyCode::Char('I'))");
  ("src/keymap.rs", 2240, "Char", "'o'", "open_line_below: default_bindings![plain(KeyCode::Char('o'))],");
  ("src/keymap.rs", 2242, "Char", "'o'", "shift(KeyCode::Char('o')),");
  ("src/keymap.rs", 2243, "Char", "'O'", "plain(KeyCode::Char('O'))");
  ("src/keymap.rs", 2246, "Char", "'r'", "shift(KeyCode::Char('r')),");
  ("src/keymap.rs", 2247, "Char", "'R'", "plain(KeyCode::Char('R'))");
  ("src/keymap.rs", 2249, "Char", "'h'", "move_left: default_bindings![plain(KeyCode::Char('h')), plain(KeyCode::Left)],");
  ("src/keymap.rs", 2249, "Left", "", "move_left: default_bindings![plain(KeyCode::Char('h')), plain(KeyCode::Left)],");
  ("src/keymap.rs", 2250, "Char", "'l'", "move_right: default_bindings![plain(KeyCode::Char('l')), plain(KeyCode::Right)],");
  ("src/keymap.rs", 2250, "Right", "", "move_right: default_bindings![plain(KeyCode::Char('l')), plain(KeyCode::Right)],");
  ("src/keymap.rs", 2251, "Char", "'k'", "move_up: default_bindings![plain(KeyCode::Char('k')), plain(KeyCode::Up)],");
  ("src/keymap.rs", 2251, "Up", "", "move_up: default_bindings![plain(KeyCode::Char('k')), plain(KeyCode::Up)],");
  ("src/keymap.rs", 2252, "Char", "'j'", "move_down: default_bindings![plain(KeyCode::Char('j')), plain(KeyCode::Down)],");
  ("src/keymap.rs", 2252, "Down", "", "move_down: default_bindings![plain(KeyCode::Char('j')), plain(KeyCode::Down)],");
  ("src/keymap.rs", 2253, "Char", "'w'", "move_word_forward: default_bindings![plain(KeyCode::Char('w'))],");
  ("src/keymap.rs", 2254, "Char", "'b'", "move_word_backward: default_bindings![plain(KeyCode::Char('b'))],");
  ("src/keymap.rs", 2255, "Char", "'e'", "move_word_end: default_bindings![plain(KeyCode::Char('e'))],");
  ("src/keymap.rs", 2256, "Char", "'0'", "move_line_start: default_bindings![plain(KeyCode::Char('0'))],");
  ("src/keymap.rs", 2258, "Char", "'$'", "plain(KeyCode::Char('$')),");
  ("src/keymap.rs", 2259, "Char", "'$'", "shift(KeyCode::Char('$'))");
  ("src/keymap.rs", 2261, "Char", "'f'", "find_forward: default_bindings![plain(KeyCode::Char('f'))],");
  ("src/keymap.rs", 2262, "Char", "'f'", "find_backward: default_bindings![shift(KeyCode::Char('f'))],");
  ("src/keymap.rs", 2263, "Char", "'t'", "till_forward: default_bindings![plain(KeyCode::Char('t'))],");
  ("src/keymap.rs", 2264, "Char", "'t'", "till_backward: default_bindings![shift(KeyCode::Char('t'))],");
  ("src/keymap.rs", 2267, "Char", "'g'", "shift(KeyCode::Char('g')),");
  ("src/keymap.rs", 2268, "Char", "'G'", "plain(KeyCode::Char('G'))");
  ("src/keymap.rs", 2270, "Char", "'x'", "delete_char: default_bindings![plain(KeyCode::Char('x'))],");
  ("src/keymap.rs", 2271, "Char", "'r'", "replace_char: default_bindings![plain(KeyCode::Char('r'))],");
  ("src/keymap.rs", 2273, "Char", "'~'", "key_hint::plain(KeyCode::Char('~')),");
  ("src/keymap.rs", 2274, "Char", "'~'", "key_hint::shift(KeyCode::Char('~')),");
  ("src/keymap.rs", 2276, "Char", "'~'", "key_hint::ctrl_alt(KeyCode::Char('~')),");
  ("src/keymap.rs", 2278, "Char", "'.'", "repeat_last_change: default_bindings![plain(KeyCode::Char('.'))],");
  ("src/keymap.rs", 2279, "Char", "'s'", "substitute_char: default_bindings![plain(KeyCode::Char('s'))],");
  ("src/keymap.rs", 2281, "Char", "'d'", "shift(KeyCode::Char('d')),");
  ("src/keymap.rs", 2282, "Char", "'D'", "plain(KeyCode::Char('D'))");
  ("src/keymap.rs", 2285, "Char", "'c'", "shift(KeyCode::Char('c')),");
  ("src/keymap.rs", 2286, "Char", "'C'", "plain(KeyCode::Char('C'))");
  ("src/keymap.rs", 2288, "Char", "'y'", "yank_line: default_bindings![shift(KeyCode::Char('y')), plain(KeyCode::Char('Y'))],");
  ("src/keymap.rs", 2288, "Char", "'Y'", "yank_line: default_bindings![shift(KeyCode::Char('y')), plain(KeyCode::Char('Y'))],");
  ("src/keymap.rs", 2290, "Char", "'p'", "shift(KeyCode::Char('p')),");
  ("src/keymap.rs", 2291, "Char", "'P'", "plain(KeyCode::Char('P'))");
  ("src/keymap.rs", 2294, "Char", "'x'", "shift(KeyCode::Char('x')),");
  ("src/keymap.rs", 2295, "Char", "'X'", "plain(KeyCode::Char('X'))");
  ("src/keymap.rs", 2298, "Char", "'s'", "shift(KeyCode::Char('s')),");
  ("src/keymap.rs", 2299, "Char", "'S'", "plain(KeyCode::Char('S'))");
  ("src/keymap.rs", 2301, "Char", "'p'", "paste_after: default_bindings![plain(KeyCode::Char('p'))],");
  ("src/keymap.rs", 2302, "Char", "'d'", "start_delete_operator: default_bindings![plain(KeyCode::Char('d'))],");
  ("src/keymap.rs", 2303, "Char", "'y'", "start_yank_operator: default_bindings![plain(KeyCode::Char('y'))],");
  ("src/keymap.rs", 2304, "Char", "'c'", "start_change_operator: default_bindings![plain(KeyCode::Char('c'))],");
  ("src/keymap.rs", 2305, "Char", "'u'", "undo: default_bindings![plain(KeyCode::Char('u'))],");
  ("src/keymap.rs", 2306, "Char", "'r'", "redo: default_bindings![ctrl(KeyCode::Char('r'))],");
  ("src/keymap.rs", 2307, "Esc", "", "cancel_operator: default_bindings![plain(KeyCode::Esc)],");
  ("src/keymap.rs", 2311, "Char", "'d'", "delete_line: default_bindings![plain(KeyCode::Char('d'))],");
  ("src/keymap.rs", 2312, "Char", "'y'", "yank_line: default_bindings![plain(KeyCode::Char('y'))],");
  ("src/keymap.rs", 2313, "Char", "'h'", "motion_left: default_bindings![plain(KeyCode::Char('h'))],");
  ("src/keymap.rs", 2314, "Char", "'l'", "motion_right: default_bindings![plain(KeyCode::Char('l'))],");
  ("src/keymap.rs", 2315, "Char", "'k'", "motion_up: default_bindings![plain(KeyCode::Char('k'))],");
  ("src/keymap.rs", 2316, "Char", "'j'", "motion_down: default_bindings![plain(KeyCode::Char('j'))],");
  ("src/keymap.rs", 2317, "Char", "'w'", "motion_word_forward: default_bindings![plain(KeyCode::Char('w'))],");
  ("src/keymap.rs", 2318, "Char", "'b'", "motion_word_backward: default_bindings![plain(KeyCode::Char('b'))],");
  ("src/keymap.rs", 2319, "Char", "'e'", "motion_word_end: default_bindings![plain(KeyCode::Char('e'))],");
  ("src/keymap.rs", 2320, "Char", "'0'", "motion_line_start: default_bindings![plain(KeyCode::Char('0'))],");
  ("src/keymap.rs", 2322, "Char", "'$'", "plain(KeyCode::Char('$')),");
  ("src/keymap.rs", 2323, "Char", "'$'", "shift(KeyCode::Char('$'))");
  ("src/keymap.rs", 2325, "Char", "'f'", "motion_find_forward: default_bindings![plain(KeyCode::Char('f'))],");
  ("src/keymap.rs", 2326, "Char", "'f'", "motion_find_backward: default_bindings![shift(KeyCode::Char('f'))],");
  ("src/keymap.rs", 2327, "Char", "'t'", "motion_till_forward: default_bindings![plain(KeyCode::Char('t'))],");
  ("src/keymap.rs", 2328, "Char", "'t'", "motion_till_backward: default_bindings![shift(KeyCode::Char('t'))],");
  ("src/keymap.rs", 2331, "Char", "'g'", "shift(KeyCode::Char('g')),");
  ("src/keymap.rs", 2332, "Char", "'G'", "plain(KeyCode::Char('G'))");
  ("src/keymap.rs", 2334, "Char", "'i'", "select_inner_text_object: default_bindings![plain(KeyCode::Char('i'))],");
  ("src/keymap.rs", 2335, "Char", "'a'", "select_around_text_object: default_bindings![plain(KeyCode::Char('a'))],");
  ("src/keymap.rs", 2336, "Esc", "", "cancel: default_bindings![plain(KeyCode::Esc)],");
  ("src/keymap.rs", 2339, "Char", "'w'", "word: default_bindings![plain(KeyCode::Char('w'))],");
  ("src/keymap.rs", 2340, "Char", "'w'", "big_word: default_bindings![shift(KeyCode::Char('w')), plain(KeyCode::Char('W'))],");
  ("src/keymap.rs", 2340, "Char", "'W'", "big_word: default_bindings![shift(KeyCode::Char('w')), plain(KeyCode::Char('W'))],");
  ("src/keymap.rs", 2342, "Char", "'('", "plain(KeyCode::Char('(')),");
  ("src/keymap.rs", 2343, "Char", "'('", "shift(KeyCode::Char('(')),");
  ("src/keymap.rs", 2344, "Char", "')'", "plain(KeyCode::Char(')')),");
  ("src/keymap.rs", 2345, "Char", "')'", "shift(KeyCode::Char(')')),");
  ("src/keymap.rs", 2346, "Char", "'b'", "plain(KeyCode::Char('b'))");
  ("src/keymap.rs", 2348, "Char", "'['", "brackets: default_bindings![plain(KeyCode::Char('[')), plain(KeyCode::Char(']'))],");
  ("src/keymap.rs", 2348, "Char", "']'", "brackets: default_bindings![plain(KeyCode::Char('[')), plain(KeyCode::Char(']'))],");
  ("src/keymap.rs", 2350, "Char", "'{'", "plain(KeyCode::Char('{')),");
  ("src/keymap.rs", 2351, "Char", "'{'", "shift(KeyCode::Char('{')),");
  ("src/keymap.rs", 2352, "Char", "'}'", "plain(KeyCode::Char('}')),");
  ("src/keymap.rs", 2353, "Char", "'}'", "shift(KeyCode::Char('}')),");
  ("src/keymap.rs", 2354, "Char", "'b'", "shift(KeyCode::Char('b')),");
  ("src/keymap.rs", 2355, "Char", "'B'", "plain(KeyCode::Char('B'))");
  ("src/keymap.rs", 2358, "Char", "'\"'", "plain(KeyCode::Char('\"')),");
  ("src/keymap.rs", 2359, "Char", "'\"'", "shift(KeyCode::Char('\"'))");
  ("src/keymap.rs", 2361, "Char", "'\\''", "single_quote: default_bindings![plain(KeyCode::Char('\\''))],");
  ("src/keymap.rs", 2362, "Char", "'`'", "backtick: default_bindings![plain(KeyCode::Char('`'))],");
  ("src/keymap.rs", 2363, "Esc", "", "cancel: default_bindings![plain(KeyCode::Esc)],");
  ("src/keymap.rs", 2366, "Up", "", "scroll_up: default_bindings![plain(KeyCode::Up), plain(KeyCode::Char('k'))],");
  ("src/keymap.rs", 2366, "Char", "'k'", "scroll_up: default_bindings![plain(KeyCode::Up), plain(KeyCode::Char('k'))],");
  ("src/keymap.rs", 2367, "Down", "", "scroll_down: default_bindings![plain(KeyCode::Down), plain(KeyCode::Char('j'))],");
  ("src/keymap.rs", 2367, "Char", "'j'", "scroll_down: default_bindings![plain(KeyCode::Down), plain(KeyCode::Char('j'))],");
  ("src/keymap.rs", 2369, "PageUp", "", "plain(KeyCode::PageUp),");
  ("src/keymap.rs", 2370, "Char", "' '", "shift(KeyCode::Char(' ')),");
  ("src/keymap.rs", 2371, "Char", "'b'", "ctrl(KeyCode::Char('b'))");
  ("src/keymap.rs", 2374, "PageDown", "", "plain(KeyCode::PageDown),");
  ("src/keymap.rs", 2375, "Char", "' '", "plain(KeyCode::Char(' ')),");
  ("src/keymap.rs", 2376, "Char", "'f'", "ctrl(KeyCode::Char('f'))");
  ("src/keymap.rs", 2378, "Char", "'u'", "half_page_up: default_bindings![ctrl(KeyCode::Char('u'))],");
  ("src/keymap.rs", 2379, "Char", "'d'", "half_page_down: default_bindings![ctrl(KeyCode::Char('d'))],");
  ("src/keymap.rs", 2380, "Home", "", "jump_top: default_bindings![plain(KeyCode::Home)],");
  ("src/keymap.rs", 2381, "End", "", "jump_bottom: default_bindings![plain(KeyCode::End)],");
  ("src/keymap.rs", 2382, "Char", "'q'", "close: default_bindings![plain(KeyCode::Char('q')), ctrl(KeyCode::Char('c'))],");
  ("src/keymap.rs", 2382, "Char", "'c'", "close: default_bindings![plain(KeyCode::Char('q')), ctrl(KeyCode::Char('c'))],");
  ("src/keymap.rs", 2383, "Char", "'t'", "close_transcript: default_bindings![ctrl(KeyCode::Char('t'))],");
  ("src/keymap.rs", 2384, "F", "3", "find: default_bindings![plain(KeyCode::F(3)), plain(KeyCode::Char('/'))],");
  ("src/keymap.rs", 2384, "Char", "'/'", "find: default_bindings![plain(KeyCode::F(3)), plain(KeyCode::Char('/'))],");
  ("src/keymap.rs", 2385, "Char", "'m'", "mark_markdown: default_bindings![plain(KeyCode::Char('m'))],");
  ("src/keymap.rs", 2390, "Up", "", "plain(KeyCode::Up),");
  ("src/keymap.rs", 2391, "Char", "'p'", "ctrl(KeyCode::Char('p')),");
  ("src/keymap.rs", 2392, "Char", "'k'", "ctrl(KeyCode::Char('k')),");
  ("src/keymap.rs", 2393, "Char", "'k'", "plain(KeyCode::Char('k'))");
  ("src/keymap.rs", 2396, "Down", "", "plain(KeyCode::Down),");
  ("src/keymap.rs", 2397, "Char", "'n'", "ctrl(KeyCode::Char('n')),");
  ("src/keymap.rs", 2398, "Char", "'j'", "ctrl(KeyCode::Char('j')),");
  ("src/keymap.rs", 2399, "Char", "'j'", "plain(KeyCode::Char('j'))");
  ("src/keymap.rs", 2401, "Left", "", "move_left: default_bindings![plain(KeyCode::Left), ctrl(KeyCode::Char('h'))],");
  ("src/keymap.rs", 2401, "Char", "'h'", "move_left: default_bindings![plain(KeyCode::Left), ctrl(KeyCode::Char('h'))],");
  ("src/keymap.rs", 2402, "Right", "", "move_right: default_bindings![plain(KeyCode::Right), ctrl(KeyCode::Char('l'))],");
  ("src/keymap.rs", 2402, "Char", "'l'", "move_right: default_bindings![plain(KeyCode::Right), ctrl(KeyCode::Char('l'))],");
  ("src/keymap.rs", 2403, "PageUp", "", "page_up: default_bindings![plain(KeyCode::PageUp), ctrl(KeyCode::Char('b'))],");
  ("src/keymap.rs", 2403, "Char", "'b'", "page_up: default_bindings![plain(KeyCode::PageUp), ctrl(KeyCode::Char('b'))],");
  ("src/keymap.rs", 2404, "PageDown", "", "page_down: default_bindings![plain(KeyCode::PageDown), ctrl(KeyCode::Char('f'))],");
  ("src/keymap.rs", 2404, "Char", "'f'", "page_down: default_bindings![plain(KeyCode::PageDown), ctrl(KeyCode::Char('f'))],");
  ("src/keymap.rs", 2405, "Home", "", "jump_top: default_bindings![plain(KeyCode::Home)],");
  ("src/keymap.rs", 2406, "End", "", "jump_bottom: default_bindings![plain(KeyCode::End)],");
  ("src/keymap.rs", 2407, "Enter", "", "accept: default_bindings![plain(KeyCode::Enter)],");
  ("src/keymap.rs", 2408, "Esc", "", "cancel: default_bindings![plain(KeyCode::Esc)],");
  ("src/keymap.rs", 2412, "Down", "", "next_group: default_bindings![shift(KeyCode::Down), shift(KeyCode::Char('j'))],");
  ("src/keymap.rs", 2412, "Char", "'j'", "next_group: default_bindings![shift(KeyCode::Down), shift(KeyCode::Char('j'))],");
  ("src/keymap.rs", 2413, "Up", "", "previous_group: default_bindings![shift(KeyCode::Up), shift(KeyCode::Char('k'))],");
  ("src/keymap.rs", 2413, "Char", "'k'", "previous_group: default_bindings![shift(KeyCode::Up), shift(KeyCode::Char('k'))],");
  ("src/keymap.rs", 2414, "Char", "'o'", "resume: default_bindings![plain(KeyCode::Char('o'))],");
  ("src/keymap.rs", 2415, "Char", "'/'", "search: default_bindings![plain(KeyCode::Char('/')), plain(KeyCode::F(3))],");
  ("src/keymap.rs", 2415, "F", "3", "search: default_bindings![plain(KeyCode::Char('/')), plain(KeyCode::F(3))],");
  ("src/keymap.rs", 2416, "Char", "'n'", "new_task: default_bindings![plain(KeyCode::Char('n'))],");
  ("src/keymap.rs", 2417, "Char", "'w'", "new_worktree: default_bindings![plain(KeyCode::Char('w'))],");
  ("src/keymap.rs", 2418, "Char", "'f'", "fork: default_bindings![plain(KeyCode::Char('f'))],");
  ("src/keymap.rs", 2419, "Char", "'r'", "rename: default_bindings![plain(KeyCode::Char('r'))],");
  ("src/keymap.rs", 2420, "Char", "'x'", "stop: default_bindings![plain(KeyCode::Char('x'))],");
  ("src/keymap.rs", 2421, "Char", "'a'", "archive: default_bindings![plain(KeyCode::Char('a'))],");
  ("src/keymap.rs", 2422, "Backspace", "", "delete: default_bindings![plain(KeyCode::Backspace)],");
  ("src/keymap.rs", 2423, "Char", "'h'", "hide: default_bindings![plain(KeyCode::Char('h'))],");
  ("src/keymap.rs", 2424, "Char", "'p'", "toggle_pin: default_bindings![plain(KeyCode::Char('p'))],");
  ("src/keymap.rs", 2425, "Char", "'g'", "toggle_grouping: default_bindings![ctrl(KeyCode::Char('g'))],");
  ("src/keymap.rs", 2430, "Char", "'a'", "ctrl(KeyCode::Char('a')),");
  ("src/keymap.rs", 2432, "Char", "'a'", "KeyCode::Char('a'),");
  ("src/keymap.rs", 2436, "Char", "'o'", "open_thread: default_bindings![plain(KeyCode::Char('o'))],");
  ("src/keymap.rs", 2437, "Char", "'y'", "approve: default_bindings![plain(KeyCode::Char('y'))],");
  ("src/keymap.rs", 2438, "Char", "'a'", "approve_for_session: default_bindings![plain(KeyCode::Char('a'))],");
  ("src/keymap.rs", 2439, "Char", "'p'", "approve_for_prefix: default_bindings![plain(KeyCode::Char('p'))],");
  ("src/keymap.rs", 2440, "Char", "'d'", "deny: default_bindings![plain(KeyCode::Char('d'))],");
  ("src/keymap.rs", 2441, "Esc", "", "decline: default_bindings![plain(KeyCode::Esc), plain(KeyCode::Char('n'))],");
  ("src/keymap.rs", 2441, "Char", "'n'", "decline: default_bindings![plain(KeyCode::Esc), plain(KeyCode::Char('n'))],");
  ("src/keymap.rs", 2442, "Char", "'c'", "cancel: default_bindings![plain(KeyCode::Char('c'))],");
  ("src/keymap.rs", 2480, "Char", "'1'..='9'", "(KeyCode::Char('1'..='9'), KeyModifiers::NONE)");
  ("src/keymap.rs", 2511, "Char", "ch", "matches!(code, KeyCode::Char(ch) if !ch.is_ascii())");
  ("src/keymap.rs", 2555, "Char", "_", "|| matches!(code, KeyCode::Char(_)) && crate::key_hint::is_altgr(modifiers)");
  ("src/keymap.rs", 2600, "Char", "'z'", "if bindings.contains(&key_hint::ctrl(KeyCode::Char('z'))) {");
  ("src/keymap.rs", 2607, "Char", "_", "matches!(binding.parts(), (KeyCode::Char(_), modifiers)");
  ("src/keymap.rs", 2616, "Char", "'/'", "let slash_binding = key_hint::ctrl(KeyCode::Char('/'));");
  ("src/keymap.rs", 2617, "Char", "'7'", "let legacy_slash_binding = key_hint::ctrl(KeyCode::Char('7'));");
  ("src/keymap.rs", 2732, "Esc", "", "key_hint::plain(KeyCode::Esc),");
  ("src/keymap.rs", 2789, "Char", "'l'", "key_hint::ctrl(KeyCode::Char('l')),");
  ("src/keymap.rs", 2956, "Enter", "", "key_hint::plain(KeyCode::Enter),");
  ("src/keymap.rs", 3110, "Char", "'/'", "key_hint::plain(KeyCode::Char('/')),");
  ("src/keymap.rs", 3115, "Char", "'z'", "if bindings.contains(&key_hint::ctrl(KeyCode::Char('z'))) {");
  ("src/keymap.rs", 3123, "Backspace", "", "&& code == KeyCode::Backspace");
  ("src/keymap.rs", 3125, "Char", "_", "|| (matches!(code, KeyCode::Char(_)) && crate::key_hint::is_altgr(modifiers))");
  ("src/keymap.rs", 3145, "Esc", "", "&& key == (KeyCode::Esc, KeyModifiers::NONE)");
  ("src/keymap.rs", 3255, "Char", "' '", "pub(crate) const START_TRANSCRIPT_SELECTION: KeyBinding = key_hint::ctrl(KeyCode::Char(' '));");
  ("src/keymap.rs", 3260, "Char", "'c'", "key_hint::ctrl(KeyCode::Char('c')),");
  ("src/keymap.rs", 3262, "Char", "'d'", "(\"fixed.quit\", key_hint::ctrl(KeyCode::Char('d'))),");
  ("src/keymap.rs", 3263, "Char", "'v'", "(\"fixed.paste_image\", key_hint::ctrl(KeyCode::Char('v'))),");
  ("src/keymap.rs", 3264, "Char", "'v'", "(\"fixed.paste_image\", key_hint::ctrl_alt(KeyCode::Char('v'))),");
  ("src/keymap.rs", 3267, "Tab", "", "key_hint::shift(KeyCode::Tab),");
  ("src/keymap.rs", 3269, "Esc", "", "(\"fixed.backtrack\", key_hint::plain(KeyCode::Esc)),");
  ("src/keymap.rs", 3270, "Left", "", "(\"fixed.previous_agent\", key_hint::alt(KeyCode::Left)),");
  ("src/keymap.rs", 3271, "Right", "", "(\"fixed.next_agent\", key_hint::alt(KeyCode::Right)),");
  ("src/keymap.rs", 3272, "Char", "'/'", "(\"fixed.slash_command\", key_hint::plain(KeyCode::Char('/'))),");
  ("src/keymap.rs", 3273, "Char", "'!'", "(\"fixed.shell_command\", key_hint::plain(KeyCode::Char('!'))),");
  ("src/keymap.rs", 3274, "Char", "'@'", "(\"fixed.file_paths\", key_hint::plain(KeyCode::Char('@'))),");
  ("src/keymap.rs", 3277, "Char", "'$'", "key_hint::plain(KeyCode::Char('$')),");
  ("src/keymap.rs", 3284, "Esc", "", "key_hint::plain(KeyCode::Esc),");
  ("src/keymap.rs", 3288, "Left", "", "key_hint::plain(KeyCode::Left),");
  ("src/keymap.rs", 3292, "Right", "", "key_hint::plain(KeyCode::Right),");
  ("src/keymap.rs", 3296, "Enter", "", "key_hint::plain(KeyCode::Enter),");
  ("src/keymap.rs", 3481, "Char", "ch", "key_hint::normalize_non_ascii_key_parts(KeyCode::Char(ch), modifiers);");
  ("src/keymap.rs", 3485, "Enter", "", "\"enter\" => KeyCode::Enter,");
  ("src/keymap.rs", 3486, "Tab", "", "\"tab\" => KeyCode::Tab,");
  ("src/keymap.rs", 3487, "Backspace", "", "\"backspace\" => KeyCode::Backspace,");
  ("src/keymap.rs", 3488, "Esc", "", "\"esc\" => KeyCode::Esc,");
  ("src/keymap.rs", 3489, "Delete", "", "\"delete\" => KeyCode::Delete,");
  ("src/keymap.rs", 3490, "Up", "", "\"up\" => KeyCode::Up,");
  ("src/keymap.rs", 3491, "Down", "", "\"down\" => KeyCode::Down,");
  ("src/keymap.rs", 3492, "Left", "", "\"left\" => KeyCode::Left,");
  ("src/keymap.rs", 3493, "Right", "", "\"right\" => KeyCode::Right,");
  ("src/keymap.rs", 3494, "Home", "", "\"home\" => KeyCode::Home,");
  ("src/keymap.rs", 3495, "End", "", "\"end\" => KeyCode::End,");
  ("src/keymap.rs", 3496, "PageUp", "", "\"page-up\" => KeyCode::PageUp,");
  ("src/keymap.rs", 3497, "PageDown", "", "\"page-down\" => KeyCode::PageDown,");
  ("src/keymap.rs", 3498, "Char", "' '", "\"space\" => KeyCode::Char(' '),");
  ("src/keymap.rs", 3499, "Char", "'-'", "\"minus\" => KeyCode::Char('-'),");
  ("src/keymap.rs", 3503, "F", "number", "KeyCode::F(number)");
  ("src/keymap.rs", 3545, "Char", "'a'", "assert_eq!(binding.parts().0, KeyCode::Char('a'));");
  ("src/keymap.rs", 3660, "Enter", "", "key_hint::ctrl(KeyCode::Enter),");
  ("src/keymap.rs", 3661, "Enter", "", "KeyBinding::new(KeyCode::Enter, KeyModifiers::CONTROL | KeyModifiers::SHIFT)");
  ("src/keymap.rs", 3674, "Char", "'q'", "vec![key_hint::ctrl(KeyCode::Char('q'))]");
  ("src/keymap.rs", 3740, "Char", "'l'", "vec![key_hint::ctrl(KeyCode::Char('l'))]");
  ("src/keymap.rs", 3745, "Esc", "", "vec![key_hint::plain(KeyCode::Esc)]");
  ("src/keymap.rs", 3750, "Char", "','", "key_hint::alt(KeyCode::Char(',')),");
  ("src/keymap.rs", 3751, "Down", "", "key_hint::shift(KeyCode::Down),");
  ("src/keymap.rs", 3757, "Char", "'.'", "key_hint::alt(KeyCode::Char('.')),");
  ("src/keymap.rs", 3758, "Up", "", "key_hint::shift(KeyCode::Up),");
  ("src/keymap.rs", 3763, "Left", "", "vec![key_hint::shift(KeyCode::Left), key_hint::alt(KeyCode::Up)]");
  ("src/keymap.rs", 3763, "Up", "", "vec![key_hint::shift(KeyCode::Left), key_hint::alt(KeyCode::Up)]");
  ("src/keymap.rs", 3767, "Char", "'r'", "vec![key_hint::ctrl(KeyCode::Char('r'))]");
  ("src/keymap.rs", 3771, "Char", "'s'", "vec![key_hint::ctrl(KeyCode::Char('s'))]");
  ("src/keymap.rs", 3783, "Up", "", "key_hint::plain(KeyCode::Up),");
  ("src/keymap.rs", 3784, "Char", "'p'", "key_hint::ctrl(KeyCode::Char('p')),");
  ("src/keymap.rs", 3785, "Char", "'k'", "key_hint::ctrl(KeyCode::Char('k')),");
  ("src/keymap.rs", 3786, "Char", "'k'", "key_hint::plain(KeyCode::Char('k')),");
  ("src/keymap.rs", 3792, "Down", "", "key_hint::plain(KeyCode::Down),");
  ("src/keymap.rs", 3793, "Char", "'n'", "key_hint::ctrl(KeyCode::Char('n')),");
  ("src/keymap.rs", 3794, "Char", "'j'", "key_hint::ctrl(KeyCode::Char('j')),");
  ("src/keymap.rs", 3795, "Char", "'j'", "key_hint::plain(KeyCode::Char('j')),");
  ("src/keymap.rs", 3801, "Left", "", "key_hint::plain(KeyCode::Left),");
  ("src/keymap.rs", 3802, "Char", "'h'", "key_hint::ctrl(KeyCode::Char('h')),");
  ("src/keymap.rs", 3808, "Right", "", "key_hint::plain(KeyCode::Right),");
  ("src/keymap.rs", 3809, "Char", "'l'", "key_hint::ctrl(KeyCode::Char('l')),");
  ("src/keymap.rs", 3815, "PageUp", "", "key_hint::plain(KeyCode::PageUp),");
  ("src/keymap.rs", 3816, "Char", "'b'", "key_hint::ctrl(KeyCode::Char('b')),");
  ("src/keymap.rs", 3822, "PageDown", "", "key_hint::plain(KeyCode::PageDown),");
  ("src/keymap.rs", 3823, "Char", "'f'", "key_hint::ctrl(KeyCode::Char('f')),");
  ("src/keymap.rs", 3826, "Home", "", "assert_eq!(runtime.list.jump_top, vec![key_hint::plain(KeyCode::Home)]);");
  ("src/keymap.rs", 3829, "End", "", "vec![key_hint::plain(KeyCode::End)]");
  ("src/keymap.rs", 3841, "Up", "", "assert_eq!(runtime.editor.move_up, vec![key_hint::shift(KeyCode::Up)]);");
  ("src/keymap.rs", 3844, "Down", "", "vec![key_hint::shift(KeyCode::Down)]");
  ("src/keymap.rs", 3848, "Char", "','", "vec![key_hint::alt(KeyCode::Char(','))]");
  ("src/keymap.rs", 3852, "Char", "'.'", "vec![key_hint::alt(KeyCode::Char('.'))]");
  ("src/keymap.rs", 3873, "PageUp", "", "assert_eq!(runtime.list.move_up, vec![key_hint::plain(KeyCode::PageUp)]);");
  ("src/keymap.rs", 3876, "PageDown", "", "vec![key_hint::plain(KeyCode::PageDown)]");
  ("src/keymap.rs", 3880, "Char", "'b'", "vec![key_hint::ctrl(KeyCode::Char('b'))]");
  ("src/keymap.rs", 3884, "Char", "'f'", "vec![key_hint::ctrl(KeyCode::Char('f'))]");
  ("src/keymap.rs", 3901, "PageUp", "", "key_hint::plain(KeyCode::PageUp),");
  ("src/keymap.rs", 3902, "Char", "'b'", "key_hint::ctrl(KeyCode::Char('b')),");
  ("src/keymap.rs", 3924, "PageDown", "", "assert_eq!(runtime.app.copy, vec![key_hint::plain(KeyCode::PageDown)]);");
  ("src/keymap.rs", 3927, "Char", "'f'", "vec![key_hint::ctrl(KeyCode::Char('f'))]");
  ("src/keymap.rs", 3940, "Home", "", "vec![key_hint::plain(KeyCode::Home)]");
  ("src/keymap.rs", 3963, "Char", "'c'", "vec![key_hint::plain(KeyCode::Char('c'))]");
  ("src/keymap.rs", 3995, "Char", "'s'", "vec![key_hint::plain(KeyCode::Char('s'))]");
  ("src/keymap.rs", 4018, "Char", "'r'", "vec![key_hint::plain(KeyCode::Char('r'))]");
  ("src/keymap.rs", 4032, "Char", "'r'", "vec![key_hint::plain(KeyCode::Char('r'))]");
  ("src/keymap.rs", 4047, "Char", "'r'", "&& binding.chord.prefix == key_hint::plain(KeyCode::Char('r'))");
  ("src/keymap.rs", 4183, "Char", "'.'", "&& binding.chord.prefix == key_hint::plain(KeyCode::Char('.'))");
  ("src/keymap.rs", 4286, "Char", "'i'", "vec![key_hint::plain(KeyCode::Char('i'))]");
  ("src/keymap.rs", 4290, "Char", "'a'", "vec![key_hint::plain(KeyCode::Char('a'))]");
  ("src/keymap.rs", 4399, "Char", "'.'", "assert_eq!(runtime.app.copy, vec![key_hint::alt(KeyCode::Char('.'))]);");
  ("src/keymap.rs", 4412, "Char", "'u'", "KeyCode::Char('u'),");
  ("src/keymap.rs", 4429, "Char", "'u'", "vec![key_hint::ctrl(KeyCode::Char('u'))]");
  ("src/keymap.rs", 4443, "Char", "'f'", "KeyCode::Char('f'),");
  ("src/keymap.rs", 4481, "F", "12", "vec![key_hint::plain(KeyCode::F(12))],");
  ("src/keymap.rs", 4482, "F", "6", "vec![key_hint::plain(KeyCode::F(6))],");
  ("src/keymap.rs", 4483, "F", "7", "vec![key_hint::plain(KeyCode::F(7))],");
  ("src/keymap.rs", 4484, "F", "5", "vec![key_hint::plain(KeyCode::F(5))],");
  ("src/keymap.rs", 4485, "F", "9", "vec![key_hint::plain(KeyCode::F(9))],");
  ("src/keymap.rs", 4486, "F", "10", "vec![key_hint::plain(KeyCode::F(10))],");
  ("src/keymap.rs", 4487, "F", "8", "vec![key_hint::plain(KeyCode::F(8))],");
  ("src/keymap.rs", 4501, "Right", "", ".contains(&key_hint::plain(KeyCode::Right))");
  ("src/keymap.rs", 4538, "Right", "", "assert_eq!(runtime.agents.search, vec![key_hint::plain(KeyCode::Right)]);");
  ("src/keymap.rs", 4550, "Char", "'r'", "vec![key_hint::plain(KeyCode::Char('r'))]");
  ("src/keymap.rs", 4662, "F", "12", "vec![key_hint::plain(KeyCode::F(12))]");
  ("src/keymap.rs", 4751, "Esc", "", "vec![key_hint::plain(KeyCode::Esc)]");
  ("src/keymap.rs", 4758, "F", "12", "vec![key_hint::plain(KeyCode::F(12))]");
  ("src/keymap.rs", 4817, "F", "1", "Some((KeyCode::F(1), KeyModifiers::NONE))");
  ("src/keymap.rs", 4821, "F", "24", "Some((KeyCode::F(24), KeyModifiers::NONE))");
  ("src/keymap.rs", 4829, "Tab", "", "(\"tab\", KeyCode::Tab),");
  ("src/keymap.rs", 4830, "Backspace", "", "(\"backspace\", KeyCode::Backspace),");
  ("src/keymap.rs", 4831, "Esc", "", "(\"esc\", KeyCode::Esc),");
  ("src/keymap.rs", 4832, "Delete", "", "(\"delete\", KeyCode::Delete),");
  ("src/keymap.rs", 4833, "Up", "", "(\"up\", KeyCode::Up),");
  ("src/keymap.rs", 4834, "Down", "", "(\"down\", KeyCode::Down),");
  ("src/keymap.rs", 4835, "Left", "", "(\"left\", KeyCode::Left),");
  ("src/keymap.rs", 4836, "Right", "", "(\"right\", KeyCode::Right),");
  ("src/keymap.rs", 4837, "Home", "", "(\"home\", KeyCode::Home),");
  ("src/keymap.rs", 4838, "End", "", "(\"end\", KeyCode::End),");
  ("src/keymap.rs", 4839, "PageUp", "", "(\"page-up\", KeyCode::PageUp),");
  ("src/keymap.rs", 4840, "PageDown", "", "(\"page-down\", KeyCode::PageDown),");
  ("src/keymap.rs", 4841, "Char", "' '", "(\"space\", KeyCode::Char(' ')),");
  ("src/keymap.rs", 4842, "Char", "'-'", "(\"minus\", KeyCode::Char('-')),");
  ("src/keymap.rs", 4864, "Char", "'-'", "Some((KeyCode::Char('-'), KeyModifiers::ALT))");
  ("src/keymap.rs", 4868, "Char", "'-'", "Some((KeyCode::Char('-'), KeyModifiers::ALT))");
  ("src/keymap.rs", 4872, "Char", "'-'", "Some((KeyCode::Char('-'), KeyModifiers::NONE))");
  ("src/keymap.rs", 4906, "Char", "'r'", "vec![key_hint::alt(KeyCode::Char('r'))]");
  ("src/keymap.rs", 4919, "F", "12", "vec![key_hint::plain(KeyCode::F(12))]");
  ("src/keymap.rs", 4929, "Char", "'j'", "key_hint::ctrl(KeyCode::Char('j')),");
  ("src/keymap.rs", 4930, "Char", "'m'", "key_hint::ctrl(KeyCode::Char('m')),");
  ("src/keymap.rs", 4931, "Enter", "", "key_hint::plain(KeyCode::Enter),");
  ("src/keymap.rs", 4932, "Enter", "", "key_hint::shift(KeyCode::Enter),");
  ("src/keymap.rs", 4933, "Enter", "", "key_hint::alt(KeyCode::Enter),");
  ("src/keymap.rs", 4941, "Char", "'a'", "key_hint::ctrl(KeyCode::Char('a')),");
  ("src/keymap.rs", 4942, "Char", "'b'", "key_hint::shift(KeyCode::Char('b')),");
  ("src/keymap.rs", 4946, "Char", "'a'", "Some(key_hint::ctrl(KeyCode::Char('a')))");
  ("src/keymap.rs", 4969, "Char", "'r'", "vec![key_hint::ctrl(KeyCode::Char('r'))],");
  ("src/keymap_setup/capture.rs", 152, "Esc", "", "if crate::key_hint::plain(KeyCode::Esc).is_press(key_event) {");
  ("src/keymap_setup/capture.rs", 161, "Char", "'c'", ".is_some_and(|fallback| fallback.code == KeyCode::Char('c'))");
  ("src/keymap_setup/capture_tests.rs", 74, "Char", "'x'", "view.handle_key_event(ctrl_key(KeyCode::Char('x')));");
  ("src/keymap_setup/capture_tests.rs", 101, "F", "/*n*/ 24", "KeyCode::F(/*n*/ 24),");
  ("src/keymap_setup/capture_tests.rs", 123, "F", "/*n*/ 25", "view.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 25)));");
  ("src/keymap_setup/capture_tests.rs", 125, "Char", "'x'", "view.handle_key_event(ctrl_key(KeyCode::Char('x')));");
  ("src/keymap_setup/capture_tests.rs", 129, "Char", "'x'", "..ctrl_key(KeyCode::Char('x'))");
  ("src/keymap_setup/capture_tests.rs", 136, "Char", "'x'", "view.handle_key_event(ctrl_key(KeyCode::Char('x')));");
  ("src/keymap_setup/capture_tests.rs", 157, "Char", "'x'", "canceled_view.handle_key_event(ctrl_key(KeyCode::Char('x')));");
  ("src/keymap_setup/capture_tests.rs", 158, "Esc", "", "canceled_view.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/keymap_setup/capture_tests.rs", 162, "Char", "'x'", "let ctrl_x = ctrl_key(KeyCode::Char('x'));");
  ("src/keymap_setup/capture_tests.rs", 163, "Home", "", "let ctrl_home = ctrl_key(KeyCode::Home);");
  ("src/keymap_setup/capture_tests.rs", 164, "Esc", "", "let ctrl_esc = ctrl_key(KeyCode::Esc);");
  ("src/keymap_setup/capture_tests.rs", 165, "Esc", "", "let alt_esc = KeyEvent::new(KeyCode::Esc, KeyModifiers::ALT);");
  ("src/keymap_setup/capture_tests.rs", 263, "Char", "'с'", "..ctrl_key(KeyCode::Char('с'))");
  ("src/keymap_setup/capture_tests.rs", 300, "Char", "'j'", "let replacement = KeyEvent::new(KeyCode::Char('j'), KeyModifiers::ALT);");
  ("src/keymap_setup/capture_tests.rs", 350, "Char", "'с'", "..KeyEvent::new(KeyCode::Char('с'), modifiers)");
  ("src/keymap_setup/capture_tests.rs", 366, "Char", "ch", "view.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/keymap_setup/capture_tests.rs", 370, "Char", "'界'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('界'), KeyModifiers::NONE));");
  ("src/keymap_setup/menu_tests.rs", 70, "F", "/*n*/ 3", "runtime.list.accept = vec![key_hint::plain(KeyCode::F(/*n*/ 3))];");
  ("src/keymap_setup/menu_tests.rs", 71, "F", "/*n*/ 2", "runtime.list.cancel = vec![key_hint::plain(KeyCode::F(/*n*/ 2))];");
  ("src/keymap_setup/menu_tests.rs", 78, "Enter", "", "view.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/keymap_setup/menu_tests.rs", 80, "F", "/*n*/ 3", "view.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 3)));");
  ("src/keymap_setup/menu_tests.rs", 94, "F", "/*n*/ 2", "view.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 2)));");
  ("src/keymap_setup/picker_tests.rs", 35, "Right", "", "view.handle_key_event(KeyEvent::from(KeyCode::Right));");
  ("src/keymap_setup.rs", 709, "Enter", "", "KeyCode::Enter => \"enter\".to_string(),");
  ("src/keymap_setup.rs", 710, "Tab", "", "KeyCode::Tab => \"tab\".to_string(),");
  ("src/keymap_setup.rs", 711, "BackTab", "", "KeyCode::BackTab => {");
  ("src/keymap_setup.rs", 715, "Backspace", "", "KeyCode::Backspace => \"backspace\".to_string(),");
  ("src/keymap_setup.rs", 716, "Esc", "", "KeyCode::Esc => \"esc\".to_string(),");
  ("src/keymap_setup.rs", 717, "Delete", "", "KeyCode::Delete => \"delete\".to_string(),");
  ("src/keymap_setup.rs", 718, "Up", "", "KeyCode::Up => \"up\".to_string(),");
  ("src/keymap_setup.rs", 719, "Down", "", "KeyCode::Down => \"down\".to_string(),");
  ("src/keymap_setup.rs", 720, "Left", "", "KeyCode::Left => \"left\".to_string(),");
  ("src/keymap_setup.rs", 721, "Right", "", "KeyCode::Right => \"right\".to_string(),");
  ("src/keymap_setup.rs", 722, "Home", "", "KeyCode::Home => \"home\".to_string(),");
  ("src/keymap_setup.rs", 723, "End", "", "KeyCode::End => \"end\".to_string(),");
  ("src/keymap_setup.rs", 724, "PageUp", "", "KeyCode::PageUp => \"page-up\".to_string(),");
  ("src/keymap_setup.rs", 725, "PageDown", "", "KeyCode::PageDown => \"page-down\".to_string(),");
  ("src/keymap_setup.rs", 726, "F", "number", "KeyCode::F(number) if (1..=MAX_FUNCTION_KEY).contains(&number) => format!(\"f{number}\"),");
  ("src/keymap_setup.rs", 727, "F", "_", "KeyCode::F(_) => {");
  ("src/keymap_setup.rs", 732, "Char", "' '", "KeyCode::Char(' ') => \"space\".to_string(),");
  ("src/keymap_setup.rs", 733, "Char", "mut ch", "KeyCode::Char(mut ch) => {");
  ("src/keymap_setup.rs", 1469, "Down", "", "view.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/keymap_setup.rs", 1582, "F", "8", "view.handle_key_event(KeyEvent::new(KeyCode::F(8), KeyModifiers::NONE));");
  ("src/keymap_setup.rs", 1598, "Char", "'в'", "..KeyEvent::new(KeyCode::Char('в'), KeyModifiers::CONTROL)");
  ("src/keymap_setup.rs", 1612, "Char", "'q'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('q'), KeyModifiers::CONTROL));");
  ("src/keymap_setup.rs", 1631, "Enter", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/keymap_setup.rs", 1654, "Char", "'K'", "pane.handle_key_event(KeyEvent::new(KeyCode::Char('K'), KeyModifiers::CONTROL));");
  ("src/keymap_setup.rs", 1694, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/keymap_setup.rs", 1723, "Down", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/keymap_setup.rs", 1725, "Enter", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/keymap_setup.rs", 1761, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/keymap_setup.rs", 1808, "Esc", "", "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/keymap_setup.rs", 1818, "Char", "'K'", "KeyCode::Char('K'),");
  ("src/keymap_setup.rs", 1831, "PageDown", "", "key_event_to_config_key_spec(KeyEvent::new(KeyCode::PageDown, KeyModifiers::SHIFT)),");
  ("src/keymap_setup.rs", 1835, "BackTab", "", "key_event_to_config_key_spec(KeyEvent::from(KeyCode::BackTab)),");
  ("src/keymap_setup.rs", 1839, "Tab", "", "key_event_to_config_key_spec(KeyEvent::new(KeyCode::Tab, KeyModifiers::SHIFT)),");
  ("src/keymap_setup.rs", 1847, "F", "13", "key_event_to_config_key_spec(KeyEvent::from(KeyCode::F(13))),");
  ("src/keymap_setup.rs", 1851, "F", "24", "key_event_to_config_key_spec(KeyEvent::from(KeyCode::F(24))),");
  ("src/keymap_setup.rs", 1855, "F", "25", "key_event_to_config_key_spec(KeyEvent::from(KeyCode::F(25))),");
  ("src/keymap_setup.rs", 1864, "Char", "'\\u{000a}'", "KeyCode::Char('\\u{000a}'),");
  ("src/keymap_setup.rs", 1871, "Char", "'\\u{0015}'", "KeyCode::Char('\\u{0015}'),");
  ("src/keymap_setup.rs", 1878, "Char", "'\\u{0010}'", "KeyCode::Char('\\u{0010}'),");
  ("src/keymap_setup.rs", 1888, "Char", "'-'", "key_event_to_config_key_spec(KeyEvent::new(KeyCode::Char('-'), KeyModifiers::NONE)),");
  ("src/keymap_setup.rs", 1892, "Char", "'-'", "key_event_to_config_key_spec(KeyEvent::new(KeyCode::Char('-'), KeyModifiers::ALT)),");
  ("src/keymap_setup.rs", 1897, "Char", "'-'", "KeyCode::Char('-'),");
  ("src/model_migration.rs", 245, "Esc", "", "} else if matches!(key_event.code, KeyCode::Esc | KeyCode::Enter) {");
  ("src/model_migration.rs", 245, "Enter", "", "} else if matches!(key_event.code, KeyCode::Esc | KeyCode::Enter) {");
  ("src/model_migration.rs", 296, "Enter", "", "key_hint::plain(KeyCode::Enter).display_label(),");
  ("src/model_migration.rs", 297, "Esc", "", "key_hint::plain(KeyCode::Esc).display_label()");
  ("src/model_migration.rs", 304, "Char", "'c'", "hints.push(key_hint::ctrl(KeyCode::Char('c')).into());");
  ("src/model_migration.rs", 325, "Up", "", "KeyCode::Up | KeyCode::Char('k') => {");
  ("src/model_migration.rs", 325, "Char", "'k'", "KeyCode::Up | KeyCode::Char('k') => {");
  ("src/model_migration.rs", 328, "Down", "", "KeyCode::Down | KeyCode::Char('j') => {");
  ("src/model_migration.rs", 328, "Char", "'j'", "KeyCode::Down | KeyCode::Char('j') => {");
  ("src/model_migration.rs", 331, "Char", "'1'", "KeyCode::Char('1') => {");
  ("src/model_migration.rs", 335, "Char", "'2'", "KeyCode::Char('2') => {");
  ("src/model_migration.rs", 339, "Enter", "", "KeyCode::Enter | KeyCode::Esc => self.confirm_selection(),");
  ("src/model_migration.rs", 339, "Esc", "", "KeyCode::Enter | KeyCode::Esc => self.confirm_selection(),");
  ("src/model_migration.rs", 400, "Char", "'c'", "&& matches!(key_event.code, KeyCode::Char('c') | KeyCode::Char('d'))");
  ("src/model_migration.rs", 400, "Char", "'d'", "&& matches!(key_event.code, KeyCode::Char('c') | KeyCode::Char('d'))");
  ("src/model_migration.rs", 504, "Esc", "", "KeyCode::Esc,");
  ("src/model_migration.rs", 532, "Down", "", "KeyCode::Down,");
  ("src/model_migration.rs", 536, "Enter", "", "KeyCode::Enter,");
  ("src/model_migration.rs", 592, "Down", "", "screen.handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/model_migration.rs", 604, "Esc", "", "screen.handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/multi_agents.rs", 124, "Left", "", "crate::key_hint::alt(KeyCode::Left)");
  ("src/multi_agents.rs", 128, "Right", "", "crate::key_hint::alt(KeyCode::Right)");
  ("src/multi_agents.rs", 164, "Char", "'b'", "code: KeyCode::Char('b'),");
  ("src/multi_agents.rs", 190, "Char", "'f'", "code: KeyCode::Char('f'),");
  ("src/multi_agents.rs", 941, "Left", "", "KeyEvent::new(KeyCode::Left, KeyModifiers::ALT),");
  ("src/multi_agents.rs", 945, "Right", "", "KeyEvent::new(KeyCode::Right, KeyModifiers::ALT),");
  ("src/multi_agents.rs", 949, "Char", "'b'", "KeyEvent::new(KeyCode::Char('b'), KeyModifiers::ALT),");
  ("src/multi_agents.rs", 953, "Char", "'f'", "KeyEvent::new(KeyCode::Char('f'), KeyModifiers::ALT),");
  ("src/multi_agents.rs", 957, "Char", "'b'", "KeyEvent::new(KeyCode::Char('b'), KeyModifiers::ALT),");
  ("src/multi_agents.rs", 961, "Char", "'f'", "KeyEvent::new(KeyCode::Char('f'), KeyModifiers::ALT),");
  ("src/multi_agents.rs", 970, "Left", "", "KeyEvent::new(KeyCode::Left, crossterm::event::KeyModifiers::ALT,),");
  ("src/multi_agents.rs", 974, "Right", "", "KeyEvent::new(KeyCode::Right, crossterm::event::KeyModifiers::ALT,),");
  ("src/multi_agents.rs", 978, "Char", "'b'", "KeyEvent::new(KeyCode::Char('b'), crossterm::event::KeyModifiers::ALT,),");
  ("src/multi_agents.rs", 982, "Char", "'f'", "KeyEvent::new(KeyCode::Char('f'), crossterm::event::KeyModifiers::ALT,),");
  ("src/onboarding/auth/activation_key_tests.rs", 12, "Enter", "", "let enter = |kind| KeyEvent::new_with_kind(KeyCode::Enter, KeyModifiers::NONE, kind);");
  ("src/onboarding/auth/activation_key_tests.rs", 14, "Up", "", "widget.handle_key_event(KeyCode::Up.into());");
  ("src/onboarding/auth/activation_key_tests.rs", 18, "Down", "", "widget.handle_key_event(KeyCode::Down.into());");
  ("src/onboarding/auth/activation_key_tests.rs", 40, "Left", "", "widget.handle_key_event(KeyCode::Left.into());");
  ("src/onboarding/auth.rs", 944, "Backspace", "", "KeyCode::Backspace => {");
  ("src/onboarding/auth.rs", 954, "Char", "c", "KeyCode::Char(c)");
  ("src/onboarding/auth.rs", 1570, "Char", "'3'", "widget.handle_key_event(KeyCode::Char('3').into());");
  ("src/onboarding/auth.rs", 1575, "Esc", "", "widget.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/onboarding/bedrock.rs", 279, "Char", "digit @ '1'..='9'", "} else if let KeyCode::Char(digit @ '1'..='9') = key_event.code");
  ("src/onboarding/bedrock_tests.rs", 10, "Enter", "", "KeyCode::Enter,");
  ("src/onboarding/bedrock_tests.rs", 14, "Enter", "", "assert!(state.handle_guidance_key_event(&KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)));");
  ("src/onboarding/bedrock_tests.rs", 44, "Down", "", "!state.handle_guidance_key_event(&KeyEvent::new(KeyCode::Down, KeyModifiers::NONE))");
  ("src/onboarding/bedrock_tests.rs", 51, "Up", "", "state.handle_guidance_key_event(&KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/onboarding/bedrock_tests.rs", 57, "Down", "", "state.handle_guidance_key_event(&KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/onboarding/bedrock_tests.rs", 106, "Esc", "", ".handle_key_event(&KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE))");
  ("src/onboarding/bedrock_tests.rs", 443, "Char", "'x'", "access_keys.handle_key_event(&KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));");
  ("src/onboarding/bedrock_tests.rs", 446, "Down", "", "access_keys.handle_key_event(&KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/onboarding/bedrock_tests.rs", 464, "Home", "", "access_keys.handle_key_event(&KeyEvent::new(KeyCode::Home, KeyModifiers::NONE));");
  ("src/onboarding/bedrock_tests.rs", 466, "Right", "", "access_keys.handle_key_event(&KeyEvent::new(KeyCode::Right, KeyModifiers::NONE));");
  ("src/onboarding/bedrock_tests.rs", 468, "Char", "'u'", "access_keys.handle_key_event(&KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ("src/onboarding/bedrock_tests.rs", 474, "End", "", "access_keys.handle_key_event(&KeyEvent::new(KeyCode::End, KeyModifiers::NONE));");
  ("src/onboarding/bedrock_tests.rs", 487, "Char", "'z'", "access_keys.handle_key_event(&KeyEvent::new(KeyCode::Char('z'), KeyModifiers::NONE));");
  ("src/onboarding/gateway_tests.rs", 40, "Char", "'3'", "widget.handle_key_event(KeyCode::Char('3').into());");
  ("src/onboarding/gateway_tests.rs", 42, "Char", "'4'", "widget.handle_key_event(KeyCode::Char('4').into());");
  ("src/onboarding/gateway_tests.rs", 45, "Esc", "", "widget.handle_key_event(KeyCode::Esc.into());");
  ("src/onboarding/gateway_tests.rs", 49, "Char", "'4'", "widget.handle_key_event(KeyCode::Char('4').into());");
  ("src/onboarding/gateway_tests.rs", 54, "Esc", "", "widget.handle_key_event(KeyCode::Esc.into());");
  ("src/onboarding/gateway_tests.rs", 65, "Char", "'4'", "widget.handle_key_event(KeyCode::Char('4').into());");
  ("src/onboarding/gateway_tests.rs", 68, "Enter", "", "widget.handle_key_event(KeyCode::Enter.into());");
  ("src/onboarding/gateway_tests.rs", 97, "Char", "'3'", "widget.handle_key_event(KeyCode::Char('3').into());");
  ("src/onboarding/gateway_tests.rs", 98, "Char", "'4'", "widget.handle_key_event(KeyCode::Char('4').into());");
  ("src/onboarding/gateway_tests.rs", 100, "Down", "", "widget.handle_key_event(KeyCode::Down.into());");
  ("src/onboarding/gateway_tests.rs", 101, "Enter", "", "widget.handle_key_event(KeyCode::Enter.into());");
  ("src/onboarding/gateway_tests.rs", 115, "Down", "", "widget.handle_key_event(KeyCode::Down.into());");
  ("src/onboarding/gateway_tests.rs", 117, "Down", "", "widget.handle_key_event(KeyCode::Down.into());");
  ("src/onboarding/gateway_tests.rs", 119, "Down", "", "widget.handle_key_event(KeyCode::Down.into());");
  ("src/onboarding/gateway_tests.rs", 121, "Enter", "", "widget.handle_key_event(KeyCode::Enter.into());");
  ("src/onboarding/gateway_tests.rs", 123, "Up", "", "widget.handle_key_event(KeyCode::Up.into());");
  ("src/onboarding/gateway_tests.rs", 124, "Backspace", "", "widget.handle_key_event(KeyCode::Backspace.into());");
  ("src/onboarding/gateway_tests.rs", 125, "Down", "", "widget.handle_key_event(KeyCode::Down.into());");
  ("src/onboarding/gateway_tests.rs", 126, "Enter", "", "widget.handle_key_event(KeyCode::Enter.into());");
  ("src/onboarding/gateway_tests.rs", 131, "Up", "", "widget.handle_key_event(KeyCode::Up.into());");
  ("src/onboarding/gateway_tests.rs", 132, "Up", "", "widget.handle_key_event(KeyCode::Up.into());");
  ("src/onboarding/gateway_tests.rs", 133, "Backspace", "", "widget.handle_key_event(KeyCode::Backspace.into());");
  ("src/onboarding/gateway_tests.rs", 134, "Down", "", "widget.handle_key_event(KeyCode::Down.into());");
  ("src/onboarding/gateway_tests.rs", 135, "Down", "", "widget.handle_key_event(KeyCode::Down.into());");
  ("src/onboarding/gateway_tests.rs", 136, "Enter", "", "widget.handle_key_event(KeyCode::Enter.into());");
  ("src/onboarding/gateway_tests.rs", 140, "Enter", "", "KeyCode::Enter,");
  ("src/onboarding/gateway_tests.rs", 152, "Enter", "", "KeyCode::Enter,");
  ("src/onboarding/gateway_tests.rs", 156, "Enter", "", "widget.handle_key_event(KeyCode::Enter.into());");
  ("src/onboarding/gcp_tests.rs", 45, "Char", "'3'", "widget.handle_key_event(press(KeyCode::Char('3')));");
  ("src/onboarding/gcp_tests.rs", 52, "Char", "'3'", "KeyCode::Char('3'),");
  ("src/onboarding/gcp_tests.rs", 62, "Up", "", "widget.handle_key_event(press(KeyCode::Up));");
  ("src/onboarding/gcp_tests.rs", 64, "Esc", "", "widget.handle_key_event(press(KeyCode::Esc));");
  ("src/onboarding/gcp_tests.rs", 82, "Char", "'3'", "widget.handle_key_event(press(KeyCode::Char('3')));");
  ("src/onboarding/gcp_tests.rs", 89, "Char", "'3'", "widget.handle_key_event(press(KeyCode::Char('3')));");
  ("src/onboarding/gcp_tests.rs", 90, "Char", "'1'", "widget.handle_key_event(press(KeyCode::Char('1')));");
  ("src/onboarding/gcp_tests.rs", 91, "Esc", "", "widget.handle_key_event(press(KeyCode::Esc));");
  ("src/onboarding/gcp_tests.rs", 93, "Char", "'3'", "widget.handle_key_event(press(KeyCode::Char('3')));");
  ("src/onboarding/gcp_tests.rs", 94, "Esc", "", "widget.handle_key_event(press(KeyCode::Esc));");
  ("src/onboarding/gcp_tests.rs", 96, "Enter", "", "widget.handle_key_event(press(KeyCode::Enter));");
  ("src/onboarding/gcp_tests.rs", 100, "Enter", "", "KeyCode::Enter,");
  ("src/onboarding/gcp_tests.rs", 104, "Enter", "", "widget.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/onboarding/gcp_tests.rs", 109, "Char", "'q'", "widget.handle_key_event(KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE));");
  ("src/onboarding/gcp_tests.rs", 110, "Backspace", "", "widget.handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/onboarding/gcp_tests.rs", 111, "Char", "'c'", "widget.handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::SUPER));");
  ("src/onboarding/gcp_tests.rs", 112, "Char", "'v'", "widget.handle_key_event(KeyEvent::new(KeyCode::Char('v'), KeyModifiers::SUPER));");
  ("src/onboarding/gcp_tests.rs", 115, "Left", "", "widget.handle_key_event(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE));");
  ("src/onboarding/gcp_tests.rs", 119, "Char", "'u'", "KeyCode::Char('u'),");
  ("src/onboarding/gcp_tests.rs", 124, "Enter", "", "widget.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/onboarding/gcp_tests.rs", 128, "Esc", "", "widget.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/onboarding/gcp_tests.rs", 129, "Enter", "", "widget.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/onboarding/gcp_tests.rs", 130, "Char", "'u'", "widget.handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ("src/onboarding/gcp_tests.rs", 131, "Enter", "", "widget.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/onboarding/gcp_tests.rs", 138, "Enter", "", "widget.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/onboarding/gcp_tests.rs", 140, "Esc", "", "widget.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/onboarding/gcp_tests.rs", 141, "Enter", "", "widget.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/onboarding/gcp_tests.rs", 175, "Char", "'u'", "widget.handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ("src/onboarding/gcp_tests.rs", 176, "Enter", "", "widget.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/onboarding/keys.rs", 10, "Up", "", "key_hint::plain(KeyCode::Up),");
  ("src/onboarding/keys.rs", 11, "Char", "'k'", "key_hint::plain(KeyCode::Char('k')),");
  ("src/onboarding/keys.rs", 14, "Down", "", "key_hint::plain(KeyCode::Down),");
  ("src/onboarding/keys.rs", 15, "Char", "'j'", "key_hint::plain(KeyCode::Char('j')),");
  ("src/onboarding/keys.rs", 18, "Char", "'1'", "key_hint::plain(KeyCode::Char('1')),");
  ("src/onboarding/keys.rs", 19, "Char", "'y'", "key_hint::plain(KeyCode::Char('y')),");
  ("src/onboarding/keys.rs", 22, "Char", "'2'", "key_hint::plain(KeyCode::Char('2')),");
  ("src/onboarding/keys.rs", 23, "Char", "'n'", "key_hint::plain(KeyCode::Char('n')),");
  ("src/onboarding/keys.rs", 25, "Char", "'3'", "pub(crate) const SELECT_THIRD: [KeyBinding; 1] = [key_hint::plain(KeyCode::Char('3'))];");
  ("src/onboarding/keys.rs", 26, "Char", "'4'", "pub(crate) const SELECT_FOURTH: [KeyBinding; 1] = [key_hint::plain(KeyCode::Char('4'))];");
  ("src/onboarding/keys.rs", 27, "Enter", "", "pub(crate) const CONFIRM: [KeyBinding; 1] = [key_hint::plain(KeyCode::Enter)];");
  ("src/onboarding/keys.rs", 28, "Esc", "", "pub(crate) const CANCEL: [KeyBinding; 1] = [key_hint::plain(KeyCode::Esc)];");
  ("src/onboarding/keys.rs", 29, "Char", "'c'", "pub(crate) const COPY_LINK: [KeyBinding; 1] = [key_hint::plain(KeyCode::Char('c'))];");
  ("src/onboarding/keys.rs", 31, "Char", "'q'", "key_hint::plain(KeyCode::Char('q')),");
  ("src/onboarding/keys.rs", 32, "Char", "'c'", "key_hint::ctrl(KeyCode::Char('c')),");
  ("src/onboarding/keys.rs", 33, "Char", "'d'", "key_hint::ctrl(KeyCode::Char('d')),");
  ("src/onboarding/keys.rs", 36, "Char", "'.'", "key_hint::ctrl(KeyCode::Char('.')),");
  ("src/onboarding/keys.rs", 38, "Char", "'.'", "KeyCode::Char('.'),");
  ("src/onboarding/onboarding_screen.rs", 447, "Char", "_", "&& matches!(key_event.code, KeyCode::Char(_))");
  ("src/onboarding/onboarding_screen.rs", 1071, "Enter", "", "let enter = super::TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/onboarding/onboarding_screen.rs", 1080, "Char", "'q'", "KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE),");
  ("src/onboarding/onboarding_screen.rs", 1092, "Char", "'q'", "KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE),");
  ("src/onboarding/onboarding_screen.rs", 1104, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/onboarding/onboarding_screen.rs", 1116, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE),");
  ("src/onboarding/onboarding_screen.rs", 1146, "Enter", "", "let mut buffered_keys = vec![KeyEvent::from(KeyCode::Enter)];");
  ("src/onboarding/onboarding_screen.rs", 1170, "Down", "", "let mut navigation_keys = vec![KeyEvent::from(KeyCode::Down)];");
  ("src/onboarding/onboarding_screen.rs", 1187, "Char", "'q'", "onboarding_screen.handle_key_event(KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE));");
  ("src/onboarding/onboarding_screen.rs", 1193, "Enter", "", "for key in [KeyCode::Enter, KeyCode::Esc] {");
  ("src/onboarding/onboarding_screen.rs", 1193, "Esc", "", "for key in [KeyCode::Enter, KeyCode::Esc] {");
  ("src/onboarding/onboarding_screen.rs", 1215, "Esc", "", "assert_eq!(screen.should_exit(), key == KeyCode::Esc);");
  ("src/onboarding/provider_setup.rs", 126, "Up", "", "(KeyCode::Up | KeyCode::BackTab, KeyModifiers::NONE)");
  ("src/onboarding/provider_setup.rs", 126, "BackTab", "", "(KeyCode::Up | KeyCode::BackTab, KeyModifiers::NONE)");
  ("src/onboarding/provider_setup.rs", 127, "Tab", "", "| (KeyCode::Tab | KeyCode::BackTab, KeyModifiers::SHIFT) => (*selected + count - 1) % count,");
  ("src/onboarding/provider_setup.rs", 127, "BackTab", "", "| (KeyCode::Tab | KeyCode::BackTab, KeyModifiers::SHIFT) => (*selected + count - 1) % count,");
  ("src/onboarding/provider_setup.rs", 128, "Down", "", "(KeyCode::Down | KeyCode::Tab, KeyModifiers::NONE) => (*selected + 1) % count,");
  ("src/onboarding/provider_setup.rs", 128, "Tab", "", "(KeyCode::Down | KeyCode::Tab, KeyModifiers::NONE) => (*selected + 1) % count,");
  ("src/onboarding/trust_directory.rs", 324, "Enter", "", "..KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)");
  ("src/onboarding/trust_directory.rs", 330, "Enter", "", "KeyEvent::new_with_kind(KeyCode::Enter, KeyModifiers::NONE, KeyEventKind::Repeat);");
  ("src/onboarding/trust_directory.rs", 334, "Enter", "", "let press = KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE);");
  ("src/onboarding/trust_directory.rs", 347, "Char", "character", "widget.handle_key_event(KeyEvent::new(KeyCode::Char(character), KeyModifiers::NONE));");
  ("src/onboarding/trust_directory.rs", 353, "Enter", "", "widget.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/onboarding/trust_directory.rs", 403, "Esc", "", "widget.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/oss_selection.rs", 70, "Char", "'l'", "key: KeyCode::Char('l'),");
  ("src/oss_selection.rs", 76, "Char", "'o'", "key: KeyCode::Char('o'),");
  ("src/oss_selection.rs", 86, "Left", "", "key_hint::plain(KeyCode::Left),");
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
   Codex_git_goal_status_format_surface against
   git_action_directives.rs: rewrite_code_comment_line
   trimmed title / body / file with OCaml String.trim
   (ASCII whitespace only) where upstream lines 103-105
   use Rust str::trim (Unicode White_Space), so an
   NBSP-only title was kept instead of rejecting the
   directive; directive_integer likewise ASCII-trimmed,
   stripped only one leading P/p where upstream
   trim_start_matches(['P', 'p']) strips them all, and
   parsed with int_of_string_opt, accepting 0x.. and
   underscores that Rust i64::from_str rejects;
   title_has_priority skipped only space/tab where
   upstream trim_start is Unicode; parse_assistant_
   markdown trim_end and its trailing-blank test were
   ASCII-only where upstream trim_end / trim are
   Unicode.  Negative probes below pin each: Unicode-
   blank title rejected, Unicode padding stripped,
   PP-prefixed and NBSP-padded integers accepted,
   hex/underscore integers rejected, NBSP before a
   [P2] title recognised, NBSP trailing blank line
   dropped and NBSP trim_end applied to a rewritten
   line, while an unchanged line keeps its trailing
   NBSP exactly as upstream. *)
let git_directive_unicode_trim_pin =
  let module G = Codex_git_goal_status_format_surface in
  let nbsp = "\194\160" in
  let ideo = "\227\128\128" in
  let directive attributes =
    { G.name = "code-comment"; G.attributes; G.raw = "line" }
  in
  let rewrite attributes =
    G.rewrite_code_comment_line
      ~parse_directive:(fun _ -> Some (directive attributes))
      ~parse_suffix:(fun suffix -> (suffix, []))
      ~cwd:"/repo" "line"
  in
  rewrite
    [ ("title", nbsp); ("body", "b"); ("file", "f.rs") ]
  = None
  && rewrite
       [ ("title", nbsp ^ "Fix" ^ ideo);
         ("body", ideo ^ "Body" ^ nbsp);
         ("file", nbsp ^ "/repo/src/app.ts" ^ ideo);
         ("start", nbsp ^ "PP2" ^ ideo) ]
     = Some
         ("- Fix \xe2\x80\x94 src/app.ts:2\n  Body", [])
  && G.directive_integer
       (directive [ ("start", "0x10") ])
       "start"
     = None
  && G.directive_integer
       (directive [ ("start", "1_0") ])
       "start"
     = None
  && G.directive_integer
       (directive [ ("start", nbsp ^ "pP+3" ^ nbsp) ])
       "start"
     = Some 3
  && G.title_has_priority (nbsp ^ "[P2] Fix")
  && (G.parse_assistant_markdown
        ~rewrite_line:(fun _ -> None)
        ~strip_line:(fun line -> (line, []))
        ("Done" ^ nbsp ^ "\n" ^ nbsp))
       .G.visible_markdown
     = "Done" ^ nbsp
  && (G.parse_assistant_markdown
        ~rewrite_line:(fun _ -> Some ("Done" ^ nbsp, []))
        ~strip_line:(fun line -> (line, []))
        "x")
       .G.visible_markdown
     = "Done"

let key_code_keymap_chords_oss_selection_pin =
  List.length embodied_entries = 700
  && count_variant "Char" = 374
  && count_variant "F" = 52
  && count_variant "Enter" = 49
  && count_variant "Esc" = 41
  && count_variant "Down" = 34
  && count_variant "Up" = 24
  && count_variant "Right" = 23
  && count_variant "Left" = 21
  && count_variant "Backspace" = 17
  && count_variant "Home" = 11
  && count_variant "Tab" = 11
  && count_variant "PageUp" = 9
  && count_variant "PageDown" = 9
  && count_variant "BackTab" = 8
  && count_variant "End" = 8
  && count_variant "Delete" = 8
  && count_variant "Insert" = 1
  && List.length distinct_files = 29
  && (match embodied_entries with
      | (path, line, variant, arg, _) :: _ ->
          path = "src/keymap/chords_tests.rs"
          && line = 541 && variant = "Char" && arg = "'x'"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, variant, arg, _ ->
          path = "src/oss_selection.rs"
          && line = 86 && variant = "Left" && arg = ""
      | exception _ -> false)
  && count_category K.Character_key = 374
  && count_category K.Confirm_key = 49
  && count_category K.Cancel_key = 41
  && count_category K.Navigation_key = 139
  && count_category K.Editing_key = 26
  && count_category K.Focus_key = 19
  && count_category K.Function_key = 52
  && count_category K.Modifier_key = 0
  && count_category K.System_key = 0
  && count_category K.Placeholder_key = 0
  && List.for_all
       (fun (_, _, variant, arg, _) ->
         match K.category_of_variant variant with
         | K.Unknown_variant _ -> false
         | _ -> K.code_of_occurrence variant arg <> None)
       embodied_entries
  && git_directive_unicode_trim_pin
