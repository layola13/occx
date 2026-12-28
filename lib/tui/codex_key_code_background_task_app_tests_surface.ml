(* Key-code occurrence semantics surface: third embodied
   chunk of the key-event branch census opened in round
   fifty-eight.  Upstream codex-rs/tui at 52baeae; census
   definition in codex_key_code_census_registry (every
   named-variant KeyCode occurrence, path-component order,
   then line, then column; 7,416 in 399 files).  This
   chunk embodies occurrences 1,401..2,100
   (src/app/tests/background_task_defaults_tests.rs:1246
   KeyCode::Up .. src/app/tests.rs:4419
   KeyCode::Char('x'); Char 243, Enter 182, Esc 117,
   Tab 25, F 25, Up 19, Left 17, Down 15, Right 14,
   Home 10, Backspace 10, End 7, PageUp 6, PageDown 4,
   Modifier 2, BackTab 2, Delete 2) across 48 files,
   each entry carrying source, line, variant,
   parenthesised argument and trimmed source line.
   Category classification and the Codex_key.code
   mapping are reused from the round fifty-eight surface.
   ococ overlap: tui_notty / tui_input key mapping
   registered only, no replacement. *)

module K = Codex_key_code_activation_to_dots_reader_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/app/tests/background_task_defaults_tests.rs", 1246, "Up", "", "app.chat_widget.handle_key_event(KeyCode::Up.into());");
  ("src/app/tests/background_task_defaults_tests.rs", 1247, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/browsing_pagination_tests.rs", 12, "Esc", "", "for action in [None, Some(KeyCode::Esc), Some(KeyCode::Home)] {");
  ("src/app/tests/browsing_pagination_tests.rs", 12, "Home", "", "for action in [None, Some(KeyCode::Esc), Some(KeyCode::Home)] {");
  ("src/app/tests/browsing_pagination_tests.rs", 13, "Esc", "", "let cancel_before_completion = action == Some(KeyCode::Esc);");
  ("src/app/tests/browsing_pagination_tests.rs", 62, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/tests/browsing_pagination_tests.rs", 87, "Left", "", "for code in [KeyCode::Left, KeyCode::Char('h')] {");
  ("src/app/tests/browsing_pagination_tests.rs", 87, "Char", "'h'", "for code in [KeyCode::Left, KeyCode::Char('h')] {");
  ("src/app/tests/browsing_pagination_tests.rs", 141, "Left", "", "for (code, selected) in [(KeyCode::Left, 1), (KeyCode::Char('h'), 0)] {");
  ("src/app/tests/browsing_pagination_tests.rs", 141, "Char", "'h'", "for (code, selected) in [(KeyCode::Left, 1), (KeyCode::Char('h'), 0)] {");
  ("src/app/tests/buffered_replay.rs", 708, "Tab", "", "before_switch.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/app/tests/buffered_replay.rs", 718, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/buffered_replay.rs", 795, "Tab", "", ".handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/app/tests/cloud_feedback_tests.rs", 67, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/cloud_feedback_tests.rs", 74, "Char", "'2'", "app.chat_widget.handle_key_event(KeyCode::Char('2').into());");
  ("src/app/tests/cloud_feedback_tests.rs", 95, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/cloud_feedback_tests.rs", 98, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/cloud_rows_tests.rs", 197, "Char", "key", "let event = TuiEvent::Key(KeyCode::Char(key).into());");
  ("src/app/tests/cloud_rows_tests.rs", 203, "Enter", "", "app.handle_workspace_key(tui, server, KeyCode::Enter.into())");
  ("src/app/tests/cloud_rows_tests.rs", 234, "Left", "", "TuiEvent::Key(KeyCode::Left.into()),");
  ("src/app/tests/cloud_rows_tests.rs", 250, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/cloud_rows_tests.rs", 259, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/cloud_rows_tests.rs", 305, "PageDown", "", "let page_down = TuiEvent::Key(KeyCode::PageDown.into());");
  ("src/app/tests/cloud_rows_tests.rs", 306, "PageUp", "", "let page_up = TuiEvent::Key(KeyCode::PageUp.into());");
  ("src/app/tests/cloud_rows_tests.rs", 312, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/cloud_rows_tests.rs", 421, "Char", "'f'", "app.handle_workspace_key(tui, server, KeyCode::Char('f').into())");
  ("src/app/tests/cloud_rows_tests.rs", 482, "Char", "'g'", "let ctrl_g = KeyEvent::new(KeyCode::Char('g'), KeyModifiers::CONTROL);");
  ("src/app/tests/cloud_rows_tests.rs", 541, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/cloud_rows_tests.rs", 557, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/cloud_rows_tests.rs", 569, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/cloud_rows_tests.rs", 583, "Left", "", "app.chat_widget.handle_key_event(KeyCode::Left.into());");
  ("src/app/tests/cloud_rows_tests.rs", 584, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/cloud_rows_tests.rs", 743, "PageUp", "", "let page_up = TuiEvent::Key(KeyCode::PageUp.into());");
  ("src/app/tests/config_toggles_tests.rs", 199, "Tab", "", ".handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/app/tests/disconnect_tests.rs", 75, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/disconnect_tests.rs", 82, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/disconnect_tests.rs", 103, "Enter", "", "KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE),");
  ("src/app/tests/disconnect_tests.rs", 104, "Char", "'d'", "KeyEvent::new(KeyCode::Char('d'), KeyModifiers::CONTROL),");
  ("src/app/tests/disconnect_tests.rs", 105, "Char", "'D'", "KeyEvent::new(KeyCode::Char('D'), KeyModifiers::CONTROL),");
  ("src/app/tests/disconnect_tests.rs", 106, "Char", "'!'", "KeyEvent::new(KeyCode::Char('!'), KeyModifiers::NONE),");
  ("src/app/tests/disconnect_tests.rs", 167, "Char", "'u'", "KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL),");
  ("src/app/tests/disconnect_tests.rs", 168, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/app/tests/disconnect_tests.rs", 169, "Up", "", "KeyEvent::new(KeyCode::Up, KeyModifiers::NONE),");
  ("src/app/tests/disconnect_tests.rs", 170, "Enter", "", "KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE),");
  ("src/app/tests/disconnect_tests.rs", 207, "Char", "'u'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL)),");
  ("src/app/tests/disconnect_tests.rs", 216, "Char", "character", "KeyCode::Char(character),");
  ("src/app/tests/disconnect_tests.rs", 228, "Enter", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/tests/disconnect_tests.rs", 234, "Down", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Down.into()))");
  ("src/app/tests/disconnect_tests.rs", 237, "Enter", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/tests/disconnect_tests.rs", 266, "F", "3", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::F(3).into()))");
  ("src/app/tests/disconnect_tests.rs", 281, "Esc", "", "KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE),");
  ("src/app/tests/disconnect_tests.rs", 282, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::NONE),");
  ("src/app/tests/disconnect_tests.rs", 283, "Char", "'w'", "KeyEvent::new(KeyCode::Char('w'), KeyModifiers::NONE),");
  ("src/app/tests/disconnect_tests.rs", 284, "Char", "'o'", "KeyEvent::new(KeyCode::Char('o'), KeyModifiers::NONE),");
  ("src/app/tests/disconnect_tests.rs", 285, "Char", "'f'", "KeyEvent::new(KeyCode::Char('f'), KeyModifiers::NONE),");
  ("src/app/tests/disconnect_tests.rs", 293, "Enter", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)),");
  ("src/app/tests/disconnect_tests.rs", 320, "Enter", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/tests/disconnect_tests.rs", 334, "Char", "'/'", "TuiEvent::Key(KeyCode::Char('/').into()),");
  ("src/app/tests/disconnect_tests.rs", 340, "Char", "'t'", "TuiEvent::Key(KeyCode::Char('t').into()),");
  ("src/app/tests/disconnect_tests.rs", 362, "Char", "'c'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL))");
  ("src/app/tests/disconnect_tests.rs", 373, "Esc", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/tests/disconnect_tests.rs", 377, "Enter", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/tests/disconnect_tests.rs", 666, "Enter", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)),");
  ("src/app/tests/external_writer_fork_tests.rs", 19, "Char", "'f'", "let fork_key = KeyEvent::new(KeyCode::Char('f'), KeyModifiers::NONE);");
  ("src/app/tests/external_writer_fork_tests.rs", 26, "Left", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Left, KeyModifiers::NONE)),");
  ("src/app/tests/external_writer_fork_tests.rs", 38, "Char", "'F'", "(KeyEvent::new(KeyCode::Char('F'), KeyModifiers::SHIFT), true),");
  ("src/app/tests/external_writer_fork_tests.rs", 39, "Char", "'F'", "(KeyEvent::new(KeyCode::Char('F'), KeyModifiers::NONE), true),");
  ("src/app/tests/external_writer_fork_tests.rs", 40, "Char", "'f'", "(KeyEvent::new(KeyCode::Char('f'), KeyModifiers::ALT), false),");
  ("src/app/tests/external_writer_fork_tests.rs", 42, "Char", "'f'", "KeyEvent::new(KeyCode::Char('f'), KeyModifiers::CONTROL),");
  ("src/app/tests/external_writer_fork_tests.rs", 46, "Char", "'f'", "KeyEvent::new(KeyCode::Char('f'), KeyModifiers::SUPER),");
  ("src/app/tests/external_writer_fork_tests.rs", 50, "Char", "'f'", "KeyEvent::new_with_kind(KeyCode::Char('f'), KeyModifiers::NONE, KeyEventKind::Repeat),");
  ("src/app/tests/external_writer_fork_tests.rs", 55, "Char", "'f'", "KeyCode::Char('f'),");
  ("src/app/tests/external_writer_fork_tests.rs", 71, "Char", "'f'", "for code in [KeyCode::Char('f'), KeyCode::Char('r')] {");
  ("src/app/tests/external_writer_fork_tests.rs", 71, "Char", "'r'", "for code in [KeyCode::Char('f'), KeyCode::Char('r')] {");
  ("src/app/tests/external_writer_fork_tests.rs", 88, "F", "3", "TuiEvent::Key(KeyEvent::new(KeyCode::F(3), KeyModifiers::NONE)),");
  ("src/app/tests/external_writer_fork_tests.rs", 181, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/external_writer_fork_tests.rs", 196, "Char", "'f'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('f'), KeyModifiers::NONE)),");
  ("src/app/tests/external_writer_fork_tests.rs", 266, "Char", "'f'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('f'), KeyModifiers::NONE)),");
  ("src/app/tests/fresh_sparkle_tests.rs", 40, "Char", "ch", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE));");
  ("src/app/tests/fresh_sparkle_tests.rs", 162, "Char", "'?'", "for code in [KeyCode::Char('?'), KeyCode::Backspace] {");
  ("src/app/tests/fresh_sparkle_tests.rs", 162, "Backspace", "", "for code in [KeyCode::Char('?'), KeyCode::Backspace] {");
  ("src/app/tests/fresh_sparkle_tests.rs", 217, "Backspace", "", ".handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/app/tests/fresh_sparkle_tests.rs", 223, "Backspace", "", ".handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/app/tests/fresh_sparkle_tests.rs", 227, "Char", "'?'", ".handle_key_event(KeyEvent::new(KeyCode::Char('?'), KeyModifiers::SHIFT));");
  ("src/app/tests/fresh_sparkle_tests.rs", 237, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/fresh_sparkle_tests.rs", 239, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/fresh_sparkle_tests.rs", 246, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/fresh_sparkle_tests.rs", 248, "Backspace", "", ".handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/app/tests/fresh_sparkle_tests.rs", 255, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/fresh_sparkle_tests.rs", 259, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/tests/fresh_sparkle_tests.rs", 269, "Enter", "", "KeyCode::Enter,");
  ("src/app/tests/fresh_sparkle_tests.rs", 303, "Char", "ch", "let ctrl = |ch| KeyEvent::new(KeyCode::Char(ch), KeyModifiers::CONTROL);");
  ("src/app/tests/fresh_sparkle_tests.rs", 306, "Char", "'r'", "(KeyCode::Char('r').into(), false, true),");
  ("src/app/tests/fresh_sparkle_tests.rs", 308, "Esc", "", "(KeyCode::Esc.into(), false, true),");
  ("src/app/tests/fresh_sparkle_tests.rs", 326, "Char", "'j'", "TuiEvent::Key(KeyCode::Char('j').into()),");
  ("src/app/tests/fresh_sparkle_tests.rs", 341, "Esc", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/tests/fresh_sparkle_tests.rs", 366, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/fresh_sparkle_tests.rs", 368, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/fresh_sparkle_tests.rs", 402, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/fresh_sparkle_tests.rs", 408, "Esc", "", "KeyCode::Esc.into()");
  ("src/app/tests/fresh_sparkle_tests.rs", 410, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL)");
  ("src/app/tests/fresh_sparkle_tests.rs", 424, "Enter", "", "KeyCode::Enter,");
  ("src/app/tests/fresh_sparkle_tests.rs", 434, "Char", "'c'", ".handle_key_event(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/app/tests/fresh_sparkle_tests.rs", 445, "Enter", "", "KeyCode::Enter,");
  ("src/app/tests/fresh_sparkle_tests.rs", 486, "Enter", "", "(\"default no-op\", KeyCode::Enter, false),");
  ("src/app/tests/fresh_sparkle_tests.rs", 487, "Char", "'s'", "(\"session no-op\", KeyCode::Char('s'), false),");
  ("src/app/tests/fresh_sparkle_tests.rs", 488, "Enter", "", "(\"advanced no-op\", KeyCode::Enter, false),");
  ("src/app/tests/fresh_sparkle_tests.rs", 489, "Enter", "", "(\"default queued no-op\", KeyCode::Enter, false),");
  ("src/app/tests/fresh_sparkle_tests.rs", 490, "Char", "'s'", "(\"session queued no-op\", KeyCode::Char('s'), false),");
  ("src/app/tests/fresh_sparkle_tests.rs", 491, "Enter", "", "(\"default changes model\", KeyCode::Enter, true),");
  ("src/app/tests/fresh_sparkle_tests.rs", 492, "Char", "'s'", "(\"session changes model\", KeyCode::Char('s'), true),");
  ("src/app/tests/fresh_sparkle_tests.rs", 493, "Enter", "", "(\"advanced changes model\", KeyCode::Enter, true),");
  ("src/app/tests/fresh_sparkle_tests.rs", 624, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/fresh_sparkle_tests.rs", 682, "Backspace", "", "app.chat_widget.handle_key_event(KeyCode::Backspace.into());");
  ("src/app/tests/fresh_sparkle_tests.rs", 685, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/fresh_sparkle_tests.rs", 694, "Char", "'s'", "KeyCode::Char('s'),");
  ("src/app/tests/fresh_sparkle_tests.rs", 723, "Backspace", "", "app.chat_widget.handle_key_event(KeyCode::Backspace.into());");
  ("src/app/tests/fresh_sparkle_tests.rs", 731, "Char", "'s'", "KeyCode::Char('s'),");
  ("src/app/tests/fresh_sparkle_tests.rs", 762, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/fresh_sparkle_tests.rs", 763, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/fresh_sparkle_tests.rs", 767, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/fresh_sparkle_tests.rs", 769, "Backspace", "", ".handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/app/tests/fresh_sparkle_tests.rs", 785, "Backspace", "", ".handle_key_event(KeyEvent::new(KeyCode::Backspace, KeyModifiers::NONE));");
  ("src/app/tests/key_chords.rs", 76, "Char", "ch", "KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE)");
  ("src/app/tests/key_chords.rs", 88, "Char", "ch", "KeyEvent::new(KeyCode::Char(ch), KeyModifiers::CONTROL)");
  ("src/app/tests/key_chords.rs", 124, "Char", "'d'", "crate::key_hint::ctrl(KeyCode::Char('d')),");
  ("src/app/tests/key_chords.rs", 133, "Right", "", "press(&mut app, &mut tui, &mut app_server, KeyCode::Right.into()).await?;");
  ("src/app/tests/key_chords.rs", 382, "Char", "'e'", ".route_key_chord_event(&mut tui, KeyCode::Char('e').into())");
  ("src/app/tests/key_chords.rs", 399, "Char", "'b'", ".route_key_chord_event(&mut tui, KeyCode::Char('b').into())");
  ("src/app/tests/key_chords.rs", 418, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/key_chords.rs", 453, "Esc", "", "KeyCode::Esc");
  ("src/app/tests/key_chords.rs", 455, "Char", "key", "KeyCode::Char(key)");
  ("src/app/tests/key_chords.rs", 490, "Char", "key", "_ => KeyCode::Char(key).into(),");
  ("src/app/tests/key_chords.rs", 496, "Char", "key", "KeyEvent::new_with_kind(KeyCode::Char(key), KeyModifiers::NONE, kind);");
  ("src/app/tests/key_chords.rs", 512, "Char", "ch", "let key = |ch| TuiEvent::Key(KeyCode::Char(ch).into());");
  ("src/app/tests/key_chords.rs", 547, "Char", "key", "KeyCode::Char(key).into(),");
  ("src/app/tests/key_chords.rs", 589, "F", "12", "press(&mut app, &mut tui, &mut app_server, KeyCode::F(12).into()).await?;");
  ("src/app/tests/key_chords.rs", 623, "F", "12", "press(&mut app, &mut tui, &mut app_server, KeyCode::F(12).into()).await?;");
  ("src/app/tests/key_chords.rs", 633, "Char", "'?'", "for key in [KeyCode::Char('?'), KeyCode::Tab] {");
  ("src/app/tests/key_chords.rs", 633, "Tab", "", "for key in [KeyCode::Char('?'), KeyCode::Tab] {");
  ("src/app/tests/key_chords.rs", 638, "Modifier", "ModifierKeyCode::LeftShift", "KeyCode::Modifier(ModifierKeyCode::LeftShift),");
  ("src/app/tests/key_chords.rs", 670, "Char", "'?'", "KeyCode::Char('?').into(),");
  ("src/app/tests/key_chords.rs", 675, "Tab", "", "press(&mut app, &mut tui, &mut app_server, KeyCode::Tab.into()).await?;");
  ("src/app/tests/key_chords.rs", 681, "Modifier", "ModifierKeyCode::LeftShift", "KeyCode::Modifier(ModifierKeyCode::LeftShift),");
  ("src/app/tests/key_chords.rs", 686, "Char", "'E'", "KeyCode::Char('E'),");
  ("src/app/tests/key_chords.rs", 706, "Char", "'r'", "for key in [ctrl('x'), KeyCode::Char('r').into()] {");
  ("src/app/tests/key_chords.rs", 711, "PageUp", "", "press(&mut app, &mut tui, &mut app_server, KeyCode::PageUp.into()).await?;");
  ("src/app/tests/key_chords.rs", 722, "PageUp", "", "&TuiEvent::Key(KeyCode::PageUp.into()),");
  ("src/app/tests/key_chords.rs", 728, "PageDown", "", "KeyCode::PageDown.into(),");
  ("src/app/tests/key_chords.rs", 735, "Char", "'e'", "for key in [ctrl('x'), KeyCode::Char('e').into()] {");
  ("src/app/tests/key_chords.rs", 755, "Char", "ch", "press(&mut app, &mut tui, &mut server, KeyCode::Char(ch).into()).await?;");
  ("src/app/tests/key_chords.rs", 760, "Enter", "", "press(&mut app, &mut tui, &mut server, KeyCode::Enter.into()).await?;");
  ("src/app/tests/key_chords.rs", 789, "Enter", "", "press(&mut app, &mut tui, &mut app_server, KeyCode::Enter.into()).await?;");
  ("src/app/tests/key_chords.rs", 799, "Char", "'q'", "let wrong_second = KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE);");
  ("src/app/tests/key_chords.rs", 806, "Esc", "", "let escape = KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE);");
  ("src/app/tests/key_chords.rs", 832, "Char", "'/'", "KeyCode::Char('/').into(),");
  ("src/app/tests/key_chords.rs", 843, "Enter", "", "press(&mut app, &mut tui, &mut app_server, KeyCode::Enter.into()).await?;");
  ("src/app/tests/key_chords.rs", 853, "Enter", "", "crate::key_hint::plain(KeyCode::Enter)");
  ("src/app/tests/key_chords.rs", 864, "Enter", "", "let repeat = KeyEvent::new_with_kind(KeyCode::Enter, KeyModifiers::NONE, KeyEventKind::Repeat);");
  ("src/app/tests/key_chords.rs", 868, "Enter", "", "KeyEvent::new_with_kind(KeyCode::Enter, KeyModifiers::NONE, KeyEventKind::Release);");
  ("src/app/tests/key_chords.rs", 872, "Enter", "", "press(&mut app, &mut tui, &mut app_server, KeyCode::Enter.into()).await?;");
  ("src/app/tests/key_chords.rs", 900, "Enter", "", "press(&mut app, &mut tui, &mut app_server, KeyCode::Enter.into()).await?;");
  ("src/app/tests/key_chords.rs", 918, "Char", "'x'", "(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::ALT), \"ab\"),");
  ("src/app/tests/key_chords.rs", 920, "Char", "'D'", "KeyEvent::new(KeyCode::Char('D'), KeyModifiers::ALT | KeyModifiers::SHIFT),");
  ("src/app/tests/key_chords.rs", 923, "Char", "'h'", "(KeyEvent::new(KeyCode::Char('h'), KeyModifiers::ALT), \"abc\"),");
  ("src/app/tests/key_chords.rs", 932, "Char", "'i'", "KeyCode::Char('i').into(),");
  ("src/app/tests/key_chords.rs", 944, "Down", "", "let other = KeyCode::Down.into();");
  ("src/app/tests/key_chords.rs", 952, "Esc", "", ".should_handle_vim_insert_escape(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE))");
  ("src/app/tests/key_chords.rs", 979, "Char", "'i'", "let insert = KeyCode::Char('i').into();");
  ("src/app/tests/key_chords.rs", 986, "Char", "key", "KeyEvent::new(KeyCode::Char(key), KeyModifiers::ALT),");
  ("src/app/tests/key_chords.rs", 992, "Esc", "", ".should_handle_vim_insert_escape(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE))");
  ("src/app/tests/key_chords.rs", 1010, "Char", "'i'", "KeyCode::Char('i').into(),");
  ("src/app/tests/key_chords.rs", 1018, "Char", "'r'", "KeyEvent::new(KeyCode::Char('r'), KeyModifiers::ALT),");
  ("src/app/tests/key_chords.rs", 1025, "Esc", "", ".should_handle_vim_insert_escape(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE))");
  ("src/app/tests/key_chords.rs", 1048, "Char", "'i'", "KeyCode::Char('i').into(),");
  ("src/app/tests/key_chords.rs", 1071, "Char", "character", "KeyEvent::new(KeyCode::Char(character), modifiers),");
  ("src/app/tests/key_chords.rs", 1081, "Esc", "", "KeyCode::Esc,");
  ("src/app/tests/key_chords.rs", 1111, "Char", "'i'", "KeyCode::Char('i').into(),");
  ("src/app/tests/key_chords.rs", 1119, "Char", "'q'", "KeyEvent::new(KeyCode::Char('q'), KeyModifiers::ALT),");
  ("src/app/tests/key_chords.rs", 1134, "Char", "'q'", "KeyEvent::new(KeyCode::Char('q'), KeyModifiers::ALT),");
  ("src/app/tests/key_chords.rs", 1135, "Char", "'r'", "KeyCode::Char('r').into(),");
  ("src/app/tests/key_chords.rs", 1140, "Char", "'h'", "KeyEvent::new(KeyCode::Char('h'), KeyModifiers::ALT),");
  ("src/app/tests/key_chords.rs", 1157, "Char", "'i'", "KeyCode::Char('i').into(),");
  ("src/app/tests/key_chords.rs", 1182, "Char", "mode", "KeyCode::Char(mode).into(),");
  ("src/app/tests/key_chords.rs", 1186, "Char", "'v'", "KeyEvent::new(KeyCode::Char('v'), KeyModifiers::ALT),");
  ("src/app/tests/key_chords.rs", 1187, "Char", "'V'", "KeyEvent::new(KeyCode::Char('V'), KeyModifiers::ALT | KeyModifiers::SHIFT),");
  ("src/app/tests/key_chords.rs", 1193, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::ALT,)");
  ("src/app/tests/key_chords.rs", 1216, "Char", "mode", "KeyCode::Char(mode).into(),");
  ("src/app/tests/key_chords.rs", 1221, "Char", "key", "let event = KeyEvent::new(KeyCode::Char(key), KeyModifiers::ALT);");
  ("src/app/tests/key_chords.rs", 1226, "Char", "key", "let event = KeyEvent::new(KeyCode::Char(key), KeyModifiers::ALT);");
  ("src/app/tests/key_chords.rs", 1247, "Char", "'i'", "KeyCode::Char('i').into(),");
  ("src/app/tests/key_chords.rs", 1255, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), modifiers),");
  ("src/app/tests/key_chords.rs", 1261, "Esc", "", ".should_handle_vim_insert_escape(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE))");
  ("src/app/tests/key_chords.rs", 1277, "Char", "'i'", "KeyCode::Char('i').into(),");
  ("src/app/tests/key_chords.rs", 1287, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::ALT),");
  ("src/app/tests/key_chords.rs", 1292, "Left", "", "press(&mut app, &mut tui, &mut app_server, KeyCode::Left.into()).await?;");
  ("src/app/tests/key_chords.rs", 1296, "Esc", "", ".should_handle_vim_insert_escape(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE))");
  ("src/app/tests/key_chords.rs", 1354, "Char", "'j'", "KeyCode::Char('j').into(),");
  ("src/app/tests/key_chords.rs", 1363, "Enter", "", "press(&mut app, &mut tui, &mut app_server, KeyCode::Enter.into()).await?;");
  ("src/app/tests/key_chords.rs", 1402, "Char", "'j'", "KeyCode::Char('j').into(),");
  ("src/app/tests/key_chords.rs", 1438, "Esc", "", "app.route_key_chord_event(&mut tui, KeyCode::Esc.into()),");
  ("src/app/tests/key_chords.rs", 1455, "Char", "'/'", "app.chat_widget.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/tests/key_chords.rs", 1457, "Char", "key", "let event = KeyCode::Char(key).into();");
  ("src/app/tests/key_chords.rs", 1464, "Esc", "", "app.route_key_chord_event(&mut tui, KeyCode::Esc.into());");
  ("src/app/tests/key_chords.rs", 1465, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/key_chords.rs", 1467, "Char", "'n'", "app.route_key_chord_event(&mut tui, KeyCode::Char('n').into()),");
  ("src/app/tests/key_chords.rs", 1483, "Esc", "", "app.route_key_chord_event(&mut tui, KeyCode::Esc.into()),");
  ("src/app/tests/key_chords.rs", 1490, "Char", "'n'", "app.route_key_chord_event(&mut tui, KeyCode::Char('n').into()),");
  ("src/app/tests/key_chords.rs", 1516, "Home", "", "for code in [KeyCode::Home, KeyCode::End, KeyCode::Char(' ')] {");
  ("src/app/tests/key_chords.rs", 1516, "End", "", "for code in [KeyCode::Home, KeyCode::End, KeyCode::Char(' ')] {");
  ("src/app/tests/key_chords.rs", 1516, "Char", "' '", "for code in [KeyCode::Home, KeyCode::End, KeyCode::Char(' ')] {");
  ("src/app/tests/key_chords.rs", 1523, "Char", "' '", "let fixed = KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL);");
  ("src/app/tests/key_chords.rs", 1530, "Char", "'q'", "KeyCode::Char('q').into(),");
  ("src/app/tests/key_chords.rs", 1546, "Home", "", "let home = KeyEvent::new(KeyCode::Home, KeyModifiers::CONTROL);");
  ("src/app/tests/key_chords.rs", 1583, "F", "9", "press(&mut app, &mut tui, &mut app_server, KeyCode::F(9).into()).await?;");
  ("src/app/tests/key_chords.rs", 1606, "Char", "'g'", "KeyCode::Char('g').into(),");
  ("src/app/tests/key_chords.rs", 1613, "Char", "'v'", "KeyCode::Char('v').into(),");
  ("src/app/tests/key_chords.rs", 1617, "F", "6", "press(&mut app, &mut tui, &mut app_server, KeyCode::F(6).into()).await?;");
  ("src/app/tests/key_chords.rs", 1632, "F", "6", "press(&mut app, &mut tui, &mut app_server, KeyCode::F(6).into()).await?;");
  ("src/app/tests/key_chords.rs", 1637, "Char", "stroke", "KeyCode::Char(stroke).into(),");
  ("src/app/tests/key_chords.rs", 1648, "F", "6", "for key in [plain('G'), plain('4'), KeyCode::F(6).into()] {");
  ("src/app/tests/key_chords.rs", 1702, "Char", "'/'", "KeyCode::Char('/'),");
  ("src/app/tests/key_chords.rs", 1712, "Char", "'j'", "KeyCode::Char('j').into(),");
  ("src/app/tests/key_chords.rs", 1730, "Esc", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE)),");
  ("src/app/tests/key_chords.rs", 1764, "Char", "'h'", "KeyCode::Char('h').into(),");
  ("src/app/tests/key_chords.rs", 1772, "Char", "ch", "KeyCode::Char(ch).into(),");
  ("src/app/tests/key_chords.rs", 1777, "End", "", "press(&mut app, &mut tui, &mut app_server, KeyCode::End.into()).await?;");
  ("src/app/tests/key_chords.rs", 1793, "Char", "'v'", "let paste = KeyEvent::new(KeyCode::Char('v'), KeyModifiers::ALT);");
  ("src/app/tests/key_chords.rs", 1807, "Char", "'x'", "let alt_x = KeyEvent::new(KeyCode::Char('x'), KeyModifiers::ALT);");
  ("src/app/tests/key_chords.rs", 1822, "Esc", "", "press(&mut app, &mut tui, &mut server, KeyCode::Esc.into()).await?;");
  ("src/app/tests/key_chords.rs", 1881, "F", "12", "press(&mut app, &mut tui, &mut server, KeyCode::F(12).into()).await?;");
  ("src/app/tests/key_chords.rs", 1916, "Left", "", "for key in std::iter::once(KeyCode::Left.into()).chain(open_both) {");
  ("src/app/tests/key_chords.rs", 1928, "Right", "", "for key in [ctrl('x'), only, repeat, plain('X'), KeyCode::Right.into()] {");
  ("src/app/tests/key_chords.rs", 1948, "End", "", "for key in [ctrl('x'), only, repeat, only, KeyCode::End.into()] {");
  ("src/app/tests/key_chords.rs", 1979, "Esc", "", "Box::pin(press(&mut app, &mut tui, &mut server, KeyCode::Esc.into())).await?;");
  ("src/app/tests/key_chords.rs", 2000, "F", "12", "let f12 = KeyEvent::from(KeyCode::F(12));");
  ("src/app/tests/key_chords.rs", 2001, "Char", "'!'", "let bang = KeyEvent::new(KeyCode::Char('!'), KeyModifiers::SHIFT);");
  ("src/app/tests/key_chords.rs", 2004, "Char", "'@'", "let at = KeyEvent::new(KeyCode::Char('@'), KeyModifiers::SHIFT);");
  ("src/app/tests/key_chords.rs", 2007, "Enter", "", "(ctrl('x'), KeyCode::Enter.into(), \"draft\", \"draft\"),");
  ("src/app/tests/key_chords.rs", 2008, "Tab", "", "(ctrl('x'), KeyCode::Tab.into(), \"draft\", \"draft\"),");
  ("src/app/tests/key_chords.rs", 2067, "Char", "'t'", "KeyCode::Char('t').into(),");
  ("src/app/tests/key_chords.rs", 2069, "Char", "'r'", "KeyCode::Char('r').into(),");
  ("src/app/tests/key_chords.rs", 2079, "Enter", "", "app.handle_pane_resize(&tui, &TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/tests/key_chords.rs", 2102, "Enter", "", "KeyCode::Enter.into(),");
  ("src/app/tests/key_chords.rs", 2136, "Char", "'?'", "press(&mut app, &mut tui, &mut server, KeyCode::Char('?').into()).await?;");
  ("src/app/tests/key_chords.rs", 2143, "Tab", "", "press(&mut app, &mut tui, &mut server, KeyCode::Tab.into()).await?;");
  ("src/app/tests/key_chords.rs", 2187, "Char", "'s'", "let open_chooser = [ctrl('x'), KeyCode::Char('s').into()];");
  ("src/app/tests/key_chords.rs", 2189, "Esc", "", "for (key, widths) in [(KeyCode::Esc, [1, 20, 40]), (KeyCode::Enter, [20, 30, 40])] {");
  ("src/app/tests/key_chords.rs", 2189, "Enter", "", "for (key, widths) in [(KeyCode::Esc, [1, 20, 40]), (KeyCode::Enter, [20, 30, 40])] {");
  ("src/app/tests/key_chords.rs", 2197, "Esc", "", "if key == KeyCode::Esc && elapsed == 90 && width == 20 {");
  ("src/app/tests/key_chords.rs", 2219, "Esc", "", "if key == KeyCode::Esc {");
  ("src/app/tests/key_chords.rs", 2241, "Char", "direction", "KeyCode::Char(direction).into(),");
  ("src/app/tests/key_chords.rs", 2258, "Enter", "", "KeyCode::Enter.into(),");
  ("src/app/tests/key_chords.rs", 2263, "Char", "'c'", "KeyCode::Char('c').into(),");
  ("src/app/tests/key_chords.rs", 2265, "Char", "'c'", "KeyCode::Char('c'),");
  ("src/app/tests/key_chords.rs", 2269, "Char", "'c'", "KeyCode::Char('c').into(),");
  ("src/app/tests/key_chords.rs", 2270, "Char", "'!'", "KeyCode::Char('!').into(),");
  ("src/app/tests/key_chords.rs", 2271, "Left", "", "KeyCode::Left.into(), // Flush buffered typing before the focus change.");
  ("src/app/tests/key_chords.rs", 2286, "F", "12", "let prefix = KeyEvent::from(KeyCode::F(12));");
  ("src/app/tests/key_chords.rs", 2288, "End", "", "for code in [KeyCode::End, KeyCode::Char('8'), KeyCode::End] {");
  ("src/app/tests/key_chords.rs", 2288, "Char", "'8'", "for code in [KeyCode::End, KeyCode::Char('8'), KeyCode::End] {");
  ("src/app/tests/key_chords.rs", 2288, "End", "", "for code in [KeyCode::End, KeyCode::Char('8'), KeyCode::End] {");
  ("src/app/tests/key_chords.rs", 2304, "Esc", "", "let strokes = if key == KeyCode::Esc {");
  ("src/app/tests/key_chords.rs", 2305, "Esc", "", "&[KeyCode::Esc][..]");
  ("src/app/tests/key_chords.rs", 2307, "F", "5", "&[KeyCode::F(5), KeyCode::Char('g')]");
  ("src/app/tests/key_chords.rs", 2307, "Char", "'g'", "&[KeyCode::F(5), KeyCode::Char('g')]");
  ("src/app/tests/key_chords.rs", 2318, "Enter", "", "assert_eq!(dispatched, key == KeyCode::Enter);");
  ("src/app/tests/key_chords.rs", 2319, "Esc", "", "if key == KeyCode::Esc {");
  ("src/app/tests/key_chords.rs", 2384, "Enter", "", "KeyCode::Enter.into(),");
  ("src/app/tests/key_chords.rs", 2388, "Esc", "", "Box::pin(press(&mut app, &mut tui, &mut server, KeyCode::Esc.into())).await?;");
  ("src/app/tests/key_chords.rs", 2413, "PageDown", "", "(KeyCode::PageDown, 5),");
  ("src/app/tests/key_chords.rs", 2414, "PageDown", "", "(KeyCode::PageDown, 5),");
  ("src/app/tests/key_chords.rs", 2415, "PageUp", "", "(KeyCode::PageUp, 0),");
  ("src/app/tests/key_chords.rs", 2416, "PageUp", "", "(KeyCode::PageUp, 0),");
  ("src/app/tests/key_chords.rs", 2436, "Char", "'\\u{200b}'", "(KeyCode::Char('\\u{200b}').into(), \"Only printable keys\"),");
  ("src/app/tests/key_chords.rs", 2437, "Char", "'\\u{202e}'", "(KeyCode::Char('\\u{202e}').into(), \"Only printable keys\"),");
  ("src/app/tests/key_chords.rs", 2457, "Char", "'j'", "KeyEvent::new(KeyCode::Char('j'), KeyModifiers::ALT),");
  ("src/app/tests/key_chords.rs", 2492, "F", "8", "let f8 = KeyCode::F(8).into();");
  ("src/app/tests/key_chords.rs", 2493, "F", "12", "let f12 = KeyCode::F(12).into();");
  ("src/app/tests/key_chords.rs", 2543, "Char", "'%'", "for key in [KeyCode::Char('%'), KeyCode::Right] {");
  ("src/app/tests/key_chords.rs", 2543, "Right", "", "for key in [KeyCode::Char('%'), KeyCode::Right] {");
  ("src/app/tests/key_chords.rs", 2558, "Char", "'%'", "for key in [KeyCode::Char('%'), KeyCode::Char('!'), KeyCode::Right] {");
  ("src/app/tests/key_chords.rs", 2558, "Char", "'!'", "for key in [KeyCode::Char('%'), KeyCode::Char('!'), KeyCode::Right] {");
  ("src/app/tests/key_chords.rs", 2558, "Right", "", "for key in [KeyCode::Char('%'), KeyCode::Char('!'), KeyCode::Right] {");
  ("src/app/tests/key_chords.rs", 2564, "Char", "'%'", "for key in [KeyCode::Char('%'), KeyCode::Right] {");
  ("src/app/tests/key_chords.rs", 2564, "Right", "", "for key in [KeyCode::Char('%'), KeyCode::Right] {");
  ("src/app/tests/key_chords.rs", 2570, "Char", "'h'", "KeyCode::Char('h'),");
  ("src/app/tests/key_chords.rs", 2571, "Left", "", "KeyCode::Left,");
  ("src/app/tests/key_chords.rs", 2572, "Char", "'l'", "KeyCode::Char('l'),");
  ("src/app/tests/key_chords.rs", 2573, "Right", "", "KeyCode::Right,");
  ("src/app/tests/key_chords.rs", 2574, "Char", "'!'", "KeyCode::Char('!'),");
  ("src/app/tests/key_chords.rs", 2575, "Right", "", "KeyCode::Right,");
  ("src/app/tests/local_command_scroll_tests.rs", 35, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/tests/local_command_scroll_tests.rs", 40, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/local_command_scroll_tests.rs", 62, "Char", "ch", "TuiEvent::Key(KeyCode::Char(ch).into()),");
  ("src/app/tests/local_command_scroll_tests.rs", 66, "Enter", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/tests/local_command_scroll_tests.rs", 94, "Esc", "", "(\"/model\", KeyCode::Esc),");
  ("src/app/tests/local_command_scroll_tests.rs", 95, "Esc", "", "(\"/status\", KeyCode::Esc),");
  ("src/app/tests/local_command_scroll_tests.rs", 96, "Enter", "", "(\"/theme\", KeyCode::Enter),");
  ("src/app/tests/local_command_scroll_tests.rs", 97, "Esc", "", "(\"/keymap\", KeyCode::Esc),");
  ("src/app/tests/local_command_scroll_tests.rs", 98, "Esc", "", "(\"/memories\", KeyCode::Esc),");
  ("src/app/tests/local_command_scroll_tests.rs", 99, "Esc", "", "(\"/title\", KeyCode::Esc),");
  ("src/app/tests/local_command_scroll_tests.rs", 100, "Esc", "", "(\"/statusline\", KeyCode::Esc),");
  ("src/app/tests/local_command_scroll_tests.rs", 200, "Enter", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/tests/local_command_scroll_tests.rs", 467, "Char", "'o'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('o'), KeyModifiers::CONTROL)),");
  ("src/app/tests/local_command_scroll_tests.rs", 475, "Char", "'o'", "TuiEvent::Key(KeyCode::Char('o').into()),");
  ("src/app/tests/local_command_scroll_tests.rs", 569, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 129, "BackTab", "", ".handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 134, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 218, "Esc", "", ".handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 222, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/marketplace_upgrade_tests.rs", 92, "F", "2", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::F(2).into())))");
  ("src/app/tests/marketplace_upgrade_tests.rs", 97, "Right", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Right.into())))");
  ("src/app/tests/mcp_login_tests.rs", 379, "Esc", "", "let back = TuiEvent::Key(KeyCode::Esc.into());");
  ("src/app/tests/mcp_startup.rs", 94, "Esc", "", "app.handle_key_event(&mut tui, &mut app_server, KeyCode::Esc.into())");
  ("src/app/tests/mcp_startup.rs", 108, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/app/tests/misalignment_policy_tests.rs", 120, "Esc", "", ".handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/app/tests/misalignment_policy_tests.rs", 133, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/model_catalog.rs", 914, "Char", "key", ".handle_key_event(KeyEvent::new(KeyCode::Char(key), KeyModifiers::ALT));");
  ("src/app/tests/model_defaults_tests.rs", 48, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/model_defaults_tests.rs", 49, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/model_defaults_tests.rs", 77, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/model_defaults_tests.rs", 78, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/model_defaults_tests.rs", 149, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/model_defaults_tests.rs", 150, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/model_defaults_tests.rs", 212, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/model_defaults_tests.rs", 216, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/model_defaults_tests.rs", 217, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/model_defaults_tests.rs", 219, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/model_defaults_tests.rs", 246, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/model_defaults_tests.rs", 247, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/model_defaults_tests.rs", 345, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/model_defaults_tests.rs", 356, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/model_defaults_tests.rs", 357, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/model_defaults_tests.rs", 359, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/model_defaults_tests.rs", 397, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/model_defaults_tests.rs", 398, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/model_defaults_tests.rs", 446, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/model_defaults_tests.rs", 555, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/model_defaults_tests.rs", 668, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/model_defaults_tests.rs", 714, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/model_defaults_tests.rs", 715, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/model_defaults_tests.rs", 787, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/model_defaults_tests.rs", 788, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/model_defaults_tests.rs", 823, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/model_defaults_tests.rs", 1169, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/model_defaults_tests.rs", 1307, "Enter", "", ".handle_restricted_key(KeyCode::Enter.into(), mode);");
  ("src/app/tests/navigation_reconnect_tests.rs", 31, "Char", "'a'", "app.keymap.app.open_agents = vec![crate::key_hint::alt(KeyCode::Char('a'))];");
  ("src/app/tests/navigation_reconnect_tests.rs", 72, "Char", "'u'", ".handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ("src/app/tests/navigation_reconnect_tests.rs", 149, "Char", "'r'", "view.handle_key_event(KeyCode::Char('r').into());");
  ("src/app/tests/navigation_reconnect_tests.rs", 150, "Char", "'u'", "view.handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ("src/app/tests/navigation_reconnect_tests.rs", 344, "Down", "", "for key in [KeyCode::Down, KeyCode::Enter] {");
  ("src/app/tests/navigation_reconnect_tests.rs", 344, "Enter", "", "for key in [KeyCode::Down, KeyCode::Enter] {");
  ("src/app/tests/navigation_reconnect_tests.rs", 352, "Esc", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/tests/navigation_reconnect_tests.rs", 361, "Char", "'r'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL)),");
  ("src/app/tests/navigation_reconnect_tests.rs", 475, "Enter", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)),");
  ("src/app/tests/navigation_reconnect_tests.rs", 512, "Esc", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE)),");
  ("src/app/tests/navigation_reconnect_tests.rs", 524, "Char", "'l'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('l'), KeyModifiers::CONTROL)),");
  ("src/app/tests/navigation_reconnect_tests.rs", 545, "Enter", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)),");
  ("src/app/tests/navigation_reconnect_tests.rs", 569, "Esc", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE)),");
  ("src/app/tests/navigation_reconnect_tests.rs", 629, "Char", "'u'", "KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL),");
  ("src/app/tests/navigation_reconnect_tests.rs", 630, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/app/tests/navigation_reconnect_tests.rs", 631, "Enter", "", "KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE),");
  ("src/app/tests/navigation_reconnect_tests.rs", 652, "Enter", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)),");
  ("src/app/tests/new_session_tests.rs", 135, "Char", "'y'", "app.chat_widget.handle_key_event(KeyCode::Char('y').into());");
  ("src/app/tests/new_session_tests.rs", 462, "Esc", "", ".handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/app/tests/new_session_tests.rs", 505, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/new_session_tests.rs", 722, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/new_session_tests.rs", 969, "Esc", "", "for code in [KeyCode::Esc, KeyCode::Char('d'), KeyCode::Char('d')] {");
  ("src/app/tests/new_session_tests.rs", 969, "Char", "'d'", "for code in [KeyCode::Esc, KeyCode::Char('d'), KeyCode::Char('d')] {");
  ("src/app/tests/new_session_tests.rs", 969, "Char", "'d'", "for code in [KeyCode::Esc, KeyCode::Char('d'), KeyCode::Char('d')] {");
  ("src/app/tests/new_session_tests.rs", 997, "Char", "'p'", ".handle_key_event(KeyEvent::new(KeyCode::Char('p'), KeyModifiers::NONE));");
  ("src/app/tests/new_session_tests.rs", 1053, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/new_session_tests.rs", 2084, "Enter", "", "boxed_future!(app.handle_workspace_key(&mut tui, &mut source, KeyCode::Enter.into())).await;");
  ("src/app/tests/new_session_tests.rs", 2182, "Enter", "", "app.route_key_chord_event(&mut tui, KeyCode::Enter.into())");
  ("src/app/tests/new_session_tests.rs", 2186, "Enter", "", "KeyEvent::new_with_kind(KeyCode::Enter, KeyModifiers::NONE, KeyEventKind::Repeat);");
  ("src/app/tests/new_session_tests.rs", 2963, "Tab", "", "app.chat_widget.handle_key_event(KeyCode::Tab.into());");
  ("src/app/tests/new_session_tests.rs", 3060, "Tab", "", "app.chat_widget.handle_key_event(KeyCode::Tab.into());");
  ("src/app/tests/new_session_tests.rs", 3065, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/tests/new_session_tests.rs", 3066, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/new_session_tests.rs", 3091, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/new_session_tests.rs", 3102, "Char", "'u'", ".handle_key_event(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL));");
  ("src/app/tests/new_session_tests.rs", 3197, "Char", "'c'", "TuiEvent::Key(KeyCode::Char('c').into()),");
  ("src/app/tests/new_session_tests.rs", 3258, "Enter", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/tests/new_session_tests.rs", 3373, "Char", "'q'", ".push(crate::key_hint::plain(KeyCode::Char('q')));");
  ("src/app/tests/new_session_tests.rs", 3380, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/tests/new_session_tests.rs", 3381, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/tests/new_session_tests.rs", 3382, "Char", "'q'", "TuiEvent::Key(KeyCode::Char('q').into()),");
  ("src/app/tests/new_session_tests.rs", 3383, "Down", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Down, KeyModifiers::SHIFT)),");
  ("src/app/tests/new_session_tests.rs", 3384, "Char", "'x'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL)),");
  ("src/app/tests/new_session_tests.rs", 3385, "Char", "'b'", "TuiEvent::Key(KeyCode::Char('b').into()),");
  ("src/app/tests/new_session_tests.rs", 3387, "Enter", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::SHIFT)),");
  ("src/app/tests/new_session_tests.rs", 3388, "Char", "'a'", "TuiEvent::Key(KeyCode::Char('a').into()),");
  ("src/app/tests/new_session_tests.rs", 3389, "Char", "'a'", "TuiEvent::Key(KeyCode::Char('a').into()),");
  ("src/app/tests/new_session_tests.rs", 3392, "Char", "'b'", "KeyCode::Char('b'),");
  ("src/app/tests/new_session_tests.rs", 3393, "Char", "'b'", "KeyCode::Char('b'),");
  ("src/app/tests/new_session_tests.rs", 3394, "Tab", "", "KeyCode::Tab,");
  ("src/app/tests/new_session_tests.rs", 3395, "Char", "'c'", "KeyCode::Char('c'),");
  ("src/app/tests/new_session_tests.rs", 3396, "Char", "'c'", "KeyCode::Char('c'),");
  ("src/app/tests/new_session_tests.rs", 3397, "Char", "'?'", "KeyCode::Char('?'),");
  ("src/app/tests/new_session_tests.rs", 3411, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into())");
  ("src/app/tests/new_session_tests.rs", 3469, "Char", "'c'", "let ctrl_c = TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/app/tests/new_session_tests.rs", 3502, "Char", "'c'", "let ctrl_c = TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/app/tests/new_session_tests.rs", 3503, "Char", "'a'", "send.send(TuiEvent::Key(KeyCode::Char('a').into()))?;");
  ("src/app/tests/new_session_tests.rs", 3540, "Char", "'d'", "let ctrl_d = TuiEvent::Key(KeyEvent::new(KeyCode::Char('d'), KeyModifiers::CONTROL));");
  ("src/app/tests/new_session_tests.rs", 3542, "Char", "'a'", "TuiEvent::Key(KeyCode::Char('a').into()),");
  ("src/app/tests/new_session_tests.rs", 3544, "Home", "", "TuiEvent::Key(KeyCode::Home.into()),");
  ("src/app/tests/new_session_tests.rs", 3586, "Char", "'i'", "TuiEvent::Key(KeyCode::Char('i').into()),");
  ("src/app/tests/new_session_tests.rs", 3587, "Char", "'x'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::ALT)),");
  ("src/app/tests/new_session_tests.rs", 3589, "Char", "'?'", "TuiEvent::Key(KeyCode::Char('?').into()),");
  ("src/app/tests/new_session_tests.rs", 3590, "Char", "'l'", "TuiEvent::Key(KeyCode::Char('l').into()),");
  ("src/app/tests/new_session_tests.rs", 3591, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/tests/new_session_tests.rs", 3592, "Char", "'d'", "TuiEvent::Key(KeyCode::Char('d').into()),");
  ("src/app/tests/new_session_tests.rs", 3593, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/tests/new_session_tests.rs", 3594, "Char", "'x'", "TuiEvent::Key(KeyCode::Char('x').into()),");
  ("src/app/tests/new_session_tests.rs", 3603, "Char", "'u'", "(KeyCode::Char('u').into(), \"alpha beta\"),");
  ("src/app/tests/new_session_tests.rs", 3605, "Char", "'r'", "KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL),");
  ("src/app/tests/new_session_tests.rs", 3622, "Char", "'x'", ".handle_restricted_key(KeyCode::Char('x').into(), draft_mode);");
  ("src/app/tests/new_session_tests.rs", 3645, "Char", "'x'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL)),");
  ("src/app/tests/new_session_tests.rs", 3646, "Char", "'b'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('b'), KeyModifiers::NONE)),");
  ("src/app/tests/new_session_tests.rs", 3671, "Backspace", "", "TuiEvent::Key(KeyCode::Backspace.into()),");
  ("src/app/tests/new_session_tests.rs", 3672, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/tests/new_session_tests.rs", 3673, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/tests/pagination_completion_tests.rs", 390, "Char", "'<'", "&TuiEvent::Key(KeyEvent::new(KeyCode::Char('<'), KeyModifiers::ALT)),");
  ("src/app/tests/pagination_completion_tests.rs", 482, "Home", "", "KeyEvent::new(KeyCode::Home, KeyModifiers::CONTROL),");
  ("src/app/tests/pagination_completion_tests.rs", 500, "End", "", "KeyEvent::new(KeyCode::End, KeyModifiers::CONTROL),");
  ("src/app/tests/pagination_completion_tests.rs", 716, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/tests/pagination_completion_tests.rs", 723, "Char", "'X'", "TuiEvent::Key(KeyCode::Char('X').into()),");
  ("src/app/tests/pagination_completion_tests.rs", 838, "Esc", "", "Box::pin(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/tests/patch_approval_tests.rs", 94, "Char", "'a'", ".handle_key_event(KeyEvent::new(KeyCode::Char('a'), KeyModifiers::CONTROL));");
  ("src/app/tests/patch_approval_tests.rs", 169, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/tests/patch_approval_tests.rs", 226, "End", "", "TuiEvent::Key(KeyEvent::new(KeyCode::End, KeyModifiers::NONE)),");
  ("src/app/tests/patch_approval_tests.rs", 239, "Char", "'q'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE)),");
  ("src/app/tests/patch_approval_tests.rs", 256, "Char", "'y'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE)),");
  ("src/app/tests/patch_approval_tests.rs", 288, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/tests/permission_selection_tests.rs", 115, "Tab", "", "app.chat_widget.handle_key_event(KeyCode::Tab.into());");
  ("src/app/tests/projectless_tests.rs", 200, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/rate_limits.rs", 85, "Esc", "", ".handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/app/tests/rate_limits.rs", 362, "Esc", "", ".handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/app/tests/rate_limits.rs", 570, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/tests/rate_limits.rs", 748, "Esc", "", ".handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/app/tests/rate_limits.rs", 763, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/tests/rate_limits.rs", 765, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/rate_limits.rs", 858, "Esc", "", ".handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/app/tests/rate_limits.rs", 926, "Esc", "", ".handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/app/tests/rate_limits.rs", 987, "Esc", "", ".handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/app/tests/realtime_handoff_e2e.rs", 300, "Enter", "", "crossterm::event::KeyCode::Enter,");
  ("src/app/tests/realtime_requests.rs", 221, "Home", "", ".handle_key_event(KeyEvent::from(KeyCode::Home));");
  ("src/app/tests/realtime_requests.rs", 223, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/realtime_requests.rs", 637, "F", "8", "tui::TuiEvent::Key(KeyCode::F(8).into()),");
  ("src/app/tests/realtime_requests.rs", 2126, "Home", "", ".handle_key_event(KeyEvent::from(KeyCode::Home));");
  ("src/app/tests/realtime_requests.rs", 2128, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/realtime_start.rs", 433, "F", "9", "tui::TuiEvent::Key(KeyEvent::new(KeyCode::F(9), KeyModifiers::NONE)),");
  ("src/app/tests/safety_buffering.rs", 103, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/safety_buffering.rs", 310, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/safety_buffering.rs", 578, "Left", "", "app.chat_widget.handle_key_event(KeyCode::Left.into());");
  ("src/app/tests/safety_buffering.rs", 1101, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/safety_buffering.rs", 1112, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/safety_buffering.rs", 1979, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/safety_buffering.rs", 1985, "Down", "", ".handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/app/tests/safety_buffering.rs", 1987, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/saved_chat_loading_tests.rs", 289, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into())");
  ("src/app/tests/security_setup_tests.rs", 106, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/tests/session_lifecycle_requests.rs", 255, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/session_lifecycle_requests.rs", 903, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 922, "Tab", "", "app.chat_widget.handle_key_event(KeyCode::Tab.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 925, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 946, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/session_lifecycle_requests.rs", 1244, "Backspace", "", "let key = TuiEvent::Key(KeyCode::Backspace.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 1272, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 1877, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/app/tests/session_lifecycle_requests.rs", 1898, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/app/tests/session_lifecycle_requests.rs", 1952, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/app/tests/session_lifecycle_requests.rs", 1953, "Char", "']'", "chat.handle_key_event(KeyEvent::new(KeyCode::Char(']'), KeyModifiers::CONTROL));");
  ("src/app/tests/session_lifecycle_requests.rs", 2022, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/app/tests/session_lifecycle_requests.rs", 2207, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/app/tests/session_lifecycle_requests.rs", 2209, "Enter", "", "chat.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 2224, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/app/tests/session_lifecycle_requests.rs", 2226, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/app/tests/session_lifecycle_requests.rs", 2229, "Down", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::ALT));");
  ("src/app/tests/session_lifecycle_requests.rs", 2422, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 2458, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/app/tests/session_lifecycle_requests.rs", 2462, "Esc", "", "chat.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 2556, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/app/tests/session_lifecycle_requests.rs", 2558, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/session_lifecycle_requests.rs", 2656, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 2965, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 3154, "Up", "", "app.chat_widget.handle_key_event(KeyCode::Up.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 3160, "Up", "", "app.chat_widget.handle_key_event(KeyCode::Up.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 3242, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 3262, "Tab", "", "app.chat_widget.handle_key_event(KeyCode::Tab.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 3365, "Up", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/app/tests/session_lifecycle_requests.rs", 3369, "Left", "", "chat.handle_key_event(KeyEvent::new(KeyCode::Left, KeyModifiers::SHIFT));");
  ("src/app/tests/session_lifecycle_requests.rs", 3446, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/session_lifecycle_requests.rs", 4090, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 4121, "Up", "", ".handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/app/tests/session_lifecycle_requests.rs", 4125, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 4141, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 4263, "Up", "", ".handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/app/tests/session_lifecycle_requests.rs", 4291, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 4312, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 4317, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 4342, "Enter", "", "app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/tests/session_lifecycle_requests.rs", 4359, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 4407, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 4435, "Tab", "", "app.chat_widget.handle_key_event(KeyCode::Tab.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 4562, "Tab", "", "app.chat_widget.handle_key_event(KeyCode::Tab.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 4765, "Esc", "", ".handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/app/tests/session_lifecycle_requests.rs", 4772, "Esc", "", ".handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/app/tests/session_lifecycle_requests.rs", 4774, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/session_lifecycle_requests.rs", 4797, "Esc", "", ".handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/app/tests/session_lifecycle_requests.rs", 4801, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/session_lifecycle_requests.rs", 5857, "Up", "", "let expand = KeyEvent::new(KeyCode::Up, KeyModifiers::ALT);");
  ("src/app/tests/session_lifecycle_requests.rs", 5861, "Down", "", ".handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::ALT));");
  ("src/app/tests/session_lifecycle_requests.rs", 6126, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 8468, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/session_lifecycle_requests.rs", 8508, "Char", "'<'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('<'), KeyModifiers::ALT)),");
  ("src/app/tests/session_lifecycle_requests.rs", 8907, "Char", "'t'", "KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL),");
  ("src/app/tests/session_lifecycle_requests.rs", 8938, "Home", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Home, KeyModifiers::NONE)),");
  ("src/app/tests/session_lifecycle_requests.rs", 10645, "F", "12", "assert_eq!(app.keymap.app.open_transcript, vec![plain(KeyCode::F(12))]);");
  ("src/app/tests/session_lifecycle_requests.rs", 10676, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/tests/session_lifecycle_requests.rs", 10725, "Char", "'/'", "app.chat_widget.handle_key_event(KeyCode::Char('/').into());");
  ("src/app/tests/session_lifecycle_requests.rs", 10733, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/session_lifecycle_requests.rs", 10900, "Esc", "", "app.chat_widget.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/tests/session_lifecycle_requests.rs", 11259, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/tests/session_lifecycle_requests.rs", 11272, "Down", "", ".handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/app/tests/session_lifecycle_requests.rs", 11377, "Char", "'q'", "KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE),");
  ("src/app/tests/session_lifecycle_requests.rs", 11378, "Char", "'Q'", "KeyEvent::new(KeyCode::Char('Q'), KeyModifiers::SHIFT),");
  ("src/app/tests/session_lifecycle_requests.rs", 11379, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/app/tests/session_lifecycle_requests.rs", 11387, "Esc", "", "KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE),");
  ("src/app/tests/session_lifecycle_requests.rs", 11594, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/side_chat_policy_tests.rs", 207, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into())");
  ("src/app/tests/side_chat_policy_tests.rs", 229, "Down", "", "app.chat_widget.handle_key_event(KeyCode::Down.into());");
  ("src/app/tests/side_chat_policy_tests.rs", 230, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/side_chat_policy_tests.rs", 720, "Char", "'/'", "let cycle = TuiEvent::Key(KeyEvent::new(KeyCode::Char('/'), KeyModifiers::CONTROL));");
  ("src/app/tests/side_chat_policy_tests.rs", 721, "Enter", "", "let enter = TuiEvent::Key(KeyCode::Enter.into());");
  ("src/app/tests/side_chat_policy_tests.rs", 744, "Enter", "", "for key in [KeyCode::Enter, KeyCode::Tab] {");
  ("src/app/tests/side_chat_policy_tests.rs", 744, "Tab", "", "for key in [KeyCode::Enter, KeyCode::Tab] {");
  ("src/app/tests/side_chat_policy_tests.rs", 761, "Esc", "", "boxed_future!(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/tests/side_chat_policy_tests.rs", 801, "Char", "'/'", "let cycle = TuiEvent::Key(KeyEvent::new(KeyCode::Char('/'), KeyModifiers::CONTROL));");
  ("src/app/tests/side_chat_policy_tests.rs", 854, "Esc", "", "boxed_future!(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/tests/sidebar_file_path_tests.rs", 342, "Char", "'p'", "let path = KeyCode::Char('p').into();");
  ("src/app/tests/sidebar_file_path_tests.rs", 353, "Char", "'p'", "let path = KeyCode::Char('p').into();");
  ("src/app/tests/sidebar_file_path_tests.rs", 354, "Esc", "", "let esc = KeyCode::Esc.into();");
  ("src/app/tests/sidebar_file_path_tests.rs", 446, "Char", "'x'", "let prefix = KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL);");
  ("src/app/tests/sidebar_file_path_tests.rs", 447, "Esc", "", "let esc = KeyCode::Esc.into();");
  ("src/app/tests/startup.rs", 119, "Char", "'x'", ".handle_key_event(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));");
  ("src/app/tests/startup.rs", 280, "Char", "'2'", ".handle_key_event(KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE));");
  ("src/app/tests/startup.rs", 285, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/startup.rs", 576, "Char", "'x'", "startup_pane.handle_key_event(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));");
  ("src/app/tests/startup.rs", 599, "Char", "'y'", ".handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/app/tests/startup.rs", 601, "Right", "", ".handle_key_event(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE));");
  ("src/app/tests/startup.rs", 667, "Right", "", "TuiEvent::Key(KeyEvent::new(KeyCode::Right, KeyModifiers::NONE)),");
  ("src/app/tests/startup.rs", 968, "Char", "'y'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE)),");
  ("src/app/tests/startup.rs", 989, "Esc", "", "let esc = TuiEvent::Key(KeyCode::Esc.into());");
  ("src/app/tests/startup.rs", 995, "Esc", "", "let repeat = KeyEvent::new_with_kind(KeyCode::Esc, KeyModifiers::NONE, KeyEventKind::Repeat);");
  ("src/app/tests/startup.rs", 999, "Char", "'y'", "let accept = TuiEvent::Key(KeyCode::Char('y').into());");
  ("src/app/tests/startup.rs", 1110, "Char", "'n'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('n'), KeyModifiers::NONE)),");
  ("src/app/tests/startup.rs", 1193, "Char", "'x'", "startup_pane.handle_key_event(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE));");
  ("src/app/tests/startup.rs", 1485, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/startup_defaults_tests.rs", 834, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/startup_defaults_tests.rs", 907, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/startup_frame_tests.rs", 55, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/startup_frame_tests.rs", 142, "F", "12", "[TuiEvent::Key(KeyCode::F(12).into())].into_iter(),");
  ("src/app/tests/startup_warnings_tests.rs", 60, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/stream_animation_tests.rs", 80, "Char", "'\195\169'", "TuiEvent::Key(KeyCode::Char('\195\169').into()),");
  ("src/app/tests/streaming_interleave_e2e.rs", 105, "Enter", "", "crossterm::event::KeyCode::Enter,");
  ("src/app/tests/thread_usage.rs", 122, "Left", "", ".handle_key_event(KeyEvent::from(KeyCode::Left));");
  ("src/app/tests/thread_usage.rs", 160, "Esc", "", ".handle_key_event(KeyEvent::from(KeyCode::Esc));");
  ("src/app/tests/transcript_composer.rs", 188, "Char", "'4'", "KeyCode::Char('4'),");
  ("src/app/tests/transcript_composer.rs", 189, "Enter", "", "KeyCode::Enter,");
  ("src/app/tests/transcript_composer.rs", 190, "Down", "", "KeyCode::Down,");
  ("src/app/tests/transcript_composer.rs", 191, "Char", "'r'", "KeyCode::Char('r'),");
  ("src/app/tests/transcript_composer.rs", 197, "Char", "'q'", "press_key(&mut app, &mut tui, &mut app_server, KeyCode::Char('q')).await?;");
  ("src/app/tests/transcript_composer.rs", 208, "Char", "'q'", "press_key(&mut app, &mut tui, &mut app_server, KeyCode::Char('q')).await?;");
  ("src/app/tests/transcript_composer.rs", 280, "Char", "'5'", "press_key(&mut app, &mut tui, app_server, KeyCode::Char('5')).await?;");
  ("src/app/tests/transcript_composer.rs", 314, "Char", "'q'", "press_key(&mut app, &mut tui, app_server, KeyCode::Char('q')).await?;");
  ("src/app/tests/transcript_composer.rs", 350, "Char", "'q'", "press_key(&mut app, &mut tui, &mut app_server, KeyCode::Char('q')).await?;");
  ("src/app/tests/transcript_composer.rs", 384, "Char", "'j'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('j'), KeyModifiers::NONE)),");
  ("src/app/tests/transcript_composer.rs", 393, "Char", "'x'", "let chord_prefix = KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL);");
  ("src/app/tests/transcript_composer.rs", 408, "Esc", "", "(KeyCode::Esc, 1),");
  ("src/app/tests/transcript_composer.rs", 409, "Left", "", "(KeyCode::Left, 0),");
  ("src/app/tests/transcript_composer.rs", 410, "Right", "", "(KeyCode::Right, 1),");
  ("src/app/tests/transcript_composer.rs", 411, "Right", "", "(KeyCode::Right, 1),");
  ("src/app/tests/transcript_composer.rs", 431, "Enter", "", "press_key(&mut app, &mut tui, &mut app_server, KeyCode::Enter).await?;");
  ("src/app/tests/transcript_composer.rs", 469, "Char", "'t'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('t'), KeyModifiers::CONTROL)),");
  ("src/app/tests/transcript_selection.rs", 13, "Left", "", "app.chat_widget.handle_key_event(KeyCode::Left.into());");
  ("src/app/tests/transcript_selection.rs", 29, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/tests/transcript_selection.rs", 60, "Char", "' '", "TuiEvent::Key(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL)),");
  ("src/app/tests/transcript_selection.rs", 70, "Right", "", "TuiEvent::Key(KeyCode::Right.into()),");
  ("src/app/tests/transcript_selection.rs", 81, "Esc", "", "TuiEvent::Key(KeyCode::Esc.into()),");
  ("src/app/tests/transcript_selection.rs", 116, "Left", "", "app.chat_widget.handle_key_event(KeyCode::Left.into());");
  ("src/app/tests/transcript_selection.rs", 135, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/app/tests/transcript_selection.rs", 142, "Char", "' '", "KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL),");
  ("src/app/tests/transcript_selection.rs", 143, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/app/tests/transcript_selection.rs", 144, "Enter", "", "KeyCode::Enter.into(),");
  ("src/app/tests/transcript_selection.rs", 145, "Right", "", "KeyCode::Right.into(),");
  ("src/app/tests/transcript_selection.rs", 146, "Left", "", "KeyCode::Left.into(),");
  ("src/app/tests/transcript_selection.rs", 147, "Esc", "", "KeyCode::Esc.into(),");
  ("src/app/tests/transcript_selection.rs", 175, "Char", "'c'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL)),");
  ("src/app/tests/transcript_selection.rs", 208, "Char", "'c'", "TuiEvent::Key(KeyCode::Char('c').into()),");
  ("src/app/tests/transcript_selection.rs", 217, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into()),");
  ("src/app/tests/transcript_selection.rs", 218, "Char", "'m'", "TuiEvent::Key(KeyCode::Char('m').into()),");
  ("src/app/tests/turn_submission.rs", 33, "Tab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/app/tests/turn_submission.rs", 35, "Enter", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/turn_submission.rs", 54, "Tab", "", "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));");
  ("src/app/tests/turn_submission.rs", 201, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/turn_submission.rs", 286, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/turn_submission.rs", 378, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/turn_submission.rs", 525, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/turn_submission.rs", 530, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/turn_submission.rs", 607, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/turn_submission.rs", 624, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/turn_submission.rs", 648, "Esc", "", "let esc = KeyEvent::from(KeyCode::Esc);");
  ("src/app/tests/unavailable_commands_tests.rs", 27, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/unavailable_commands_tests.rs", 41, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/unavailable_commands_tests.rs", 54, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/unavailable_commands_tests.rs", 72, "Enter", "", "app.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests/unavailable_commands_tests.rs", 75, "Tab", "", "app.chat_widget.handle_key_event(KeyCode::Tab.into());");
  ("src/app/tests/unavailable_commands_tests.rs", 105, "Enter", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/tests/unavailable_commands_tests.rs", 130, "Enter", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/tests/unavailable_commands_tests.rs", 141, "Enter", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/tests/unavailable_commands_tests.rs", 148, "Esc", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/tests/unavailable_commands_tests.rs", 156, "Enter", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/tests/unavailable_commands_tests.rs", 158, "Esc", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Esc.into()))");
  ("src/app/tests/unavailable_commands_tests.rs", 177, "Char", "'u'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL)),");
  ("src/app/tests/unavailable_commands_tests.rs", 182, "Enter", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/tests/unavailable_commands_tests.rs", 243, "Enter", "", "app.handle_tui_event(&mut tui, &mut session, TuiEvent::Key(KeyCode::Enter.into()))");
  ("src/app/tests/user_verification_routes_tests.rs", 84, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/tests/user_verification_routes_tests.rs", 256, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests/user_verification_routes_tests.rs", 364, "Esc", "", ".handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
  ("src/app/tests/view_routing_tests.rs", 1193, "Up", "", ".handle_key_event(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT));");
  ("src/app/tests/view_routing_tests.rs", 1196, "Home", "", ".handle_key_event(KeyEvent::from(KeyCode::Home));");
  ("src/app/tests/view_routing_tests.rs", 1204, "Home", "", "for key in [KeyCode::Home, KeyCode::Delete, KeyCode::Delete] {");
  ("src/app/tests/view_routing_tests.rs", 1204, "Delete", "", "for key in [KeyCode::Home, KeyCode::Delete, KeyCode::Delete] {");
  ("src/app/tests/view_routing_tests.rs", 1204, "Delete", "", "for key in [KeyCode::Home, KeyCode::Delete, KeyCode::Delete] {");
  ("src/app/tests/view_routing_tests.rs", 1209, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests/view_routing_tests.rs", 1555, "Char", "'x'", "app.chat_widget.handle_key_event(KeyCode::Char('x').into());");
  ("src/app/tests/view_routing_tests.rs", 1663, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/view_routing_tests.rs", 1752, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/view_routing_tests.rs", 1770, "Esc", "", "app.chat_widget.handle_key_event(KeyCode::Esc.into());");
  ("src/app/tests/view_routing_tests.rs", 1781, "F", "8", "app.chat_widget.handle_key_event(KeyCode::F(8).into());");
  ("src/app/tests/view_routing_tests.rs", 1814, "F", "8", "app.chat_widget.handle_key_event(KeyCode::F(8).into());");
  ("src/app/tests/view_routing_tests.rs", 1842, "Char", "'r'", ".handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyModifiers::CONTROL));");
  ("src/app/tests/view_routing_tests.rs", 1843, "Char", "'n'", "app.chat_widget.handle_key_event(KeyCode::Char('n').into());");
  ("src/app/tests/view_routing_tests.rs", 1883, "Enter", "", "view.chat_widget.handle_key_event(KeyCode::Enter.into());");
  ("src/app/tests.rs", 783, "Char", "'y'", ".handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/app/tests.rs", 857, "Char", "'y'", ".handle_key_event(KeyEvent::new(KeyCode::Char('y'), KeyModifiers::NONE));");
  ("src/app/tests.rs", 1003, "Up", "", "app.chat_widget.handle_key_event(KeyCode::Up.into());");
  ("src/app/tests.rs", 1469, "Tab", "", ".handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/app/tests.rs", 1585, "Tab", "", ".handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/app/tests.rs", 1661, "Tab", "", ".handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/app/tests.rs", 1715, "Tab", "", ".handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/app/tests.rs", 1766, "Tab", "", ".handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/app/tests.rs", 1842, "Enter", "", ".handle_key_event(KeyEvent::from(KeyCode::Enter));");
  ("src/app/tests.rs", 1846, "Tab", "", ".handle_key_event(KeyEvent::new(KeyCode::Tab, KeyModifiers::NONE));");
  ("src/app/tests.rs", 1946, "Char", "'!'", "app.chat_widget.handle_key_event(KeyCode::Char('!').into());");
  ("src/app/tests.rs", 1974, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests.rs", 2039, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests.rs", 2137, "BackTab", "", ".handle_key_event(KeyEvent::from(KeyCode::BackTab));");
  ("src/app/tests.rs", 2162, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests.rs", 2673, "Down", "", ".handle_key_event(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/app/tests.rs", 2686, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests.rs", 3072, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests.rs", 3085, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests.rs", 3114, "Enter", "", ".handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/app/tests.rs", 3350, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/app/tests.rs", 3351, "Char", "'t'", "KeyCode::Char('t').into(),");
  ("src/app/tests.rs", 3380, "Enter", "", "let enter = KeyEvent::from(KeyCode::Enter);");
  ("src/app/tests.rs", 3382, "Enter", "", "KeyEvent::new_with_kind(KeyCode::Enter, KeyModifiers::NONE, KeyEventKind::Release);");
  ("src/app/tests.rs", 3441, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into())");
  ("src/app/tests.rs", 3451, "Enter", "", "KeyEvent::new_with_kind(KeyCode::Enter, KeyModifiers::NONE, KeyEventKind::Repeat),");
  ("src/app/tests.rs", 3495, "Char", "'k'", "for key in [KeyCode::Char('k'), KeyCode::Char('j')] {");
  ("src/app/tests.rs", 3495, "Char", "'j'", "for key in [KeyCode::Char('k'), KeyCode::Char('j')] {");
  ("src/app/tests.rs", 3571, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into())");
  ("src/app/tests.rs", 3592, "Down", "", "for key in [KeyCode::Down, KeyCode::F(5), KeyCode::Char('g')] {");
  ("src/app/tests.rs", 3592, "F", "5", "for key in [KeyCode::Down, KeyCode::F(5), KeyCode::Char('g')] {");
  ("src/app/tests.rs", 3592, "Char", "'g'", "for key in [KeyCode::Down, KeyCode::F(5), KeyCode::Char('g')] {");
  ("src/app/tests.rs", 3654, "Char", "'x'", "KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL),");
  ("src/app/tests.rs", 3655, "Char", "'c'", "KeyCode::Char('c').into(),");
  ("src/app/tests.rs", 3747, "Esc", "", "boxed_future!(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/tests.rs", 3750, "Esc", "", "boxed_future!(app.handle_tui_event(&mut tui, &mut server, TuiEvent::Key(KeyCode::Esc.into())))");
  ("src/app/tests.rs", 3757, "Esc", "", "KeyCode::Esc,");
  ("src/app/tests.rs", 3765, "F", "5", "for key in [KeyCode::F(5), KeyCode::Char('g')] {");
  ("src/app/tests.rs", 3765, "Char", "'g'", "for key in [KeyCode::F(5), KeyCode::Char('g')] {");
  ("src/app/tests.rs", 3807, "Char", "'g'", "let held_accept = |kind| KeyEvent::new_with_kind(KeyCode::Char('g'), KeyModifiers::NONE, kind);");
  ("src/app/tests.rs", 3865, "Char", "'g'", "KeyCode::Char('g'),");
  ("src/app/tests.rs", 3874, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into())");
  ("src/app/tests.rs", 3879, "Left", "", "let previous = KeyEvent::new(KeyCode::Left, KeyModifiers::ALT);");
  ("src/app/tests.rs", 3917, "Char", "'C'", "let archive = KeyEvent::new(KeyCode::Char('C'), KeyModifiers::CONTROL);");
  ("src/app/tests.rs", 3925, "F", "5", "for key in [KeyCode::F(5), KeyCode::Char('g')] {");
  ("src/app/tests.rs", 3925, "Char", "'g'", "for key in [KeyCode::F(5), KeyCode::Char('g')] {");
  ("src/app/tests.rs", 3942, "Enter", "", "let enter = TuiEvent::Key(KeyCode::Enter.into());");
  ("src/app/tests.rs", 3957, "Down", "", "for key in [KeyCode::Down, KeyCode::F(5), KeyCode::Char('g')].map(Into::into) {");
  ("src/app/tests.rs", 3957, "F", "5", "for key in [KeyCode::Down, KeyCode::F(5), KeyCode::Char('g')].map(Into::into) {");
  ("src/app/tests.rs", 3957, "Char", "'g'", "for key in [KeyCode::Down, KeyCode::F(5), KeyCode::Char('g')].map(Into::into) {");
  ("src/app/tests.rs", 4184, "Enter", "", "TuiEvent::Key(KeyCode::Enter.into())");
  ("src/app/tests.rs", 4271, "Char", "'/'", "let toggle = KeyEvent::new(KeyCode::Char('/'), KeyModifiers::CONTROL);");
  ("src/app/tests.rs", 4333, "Char", "'!'", "app.chat_widget.handle_key_event(KeyCode::Char('!').into());");
  ("src/app/tests.rs", 4419, "Char", "'x'", "let leader = KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL);");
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

(* Production deviations fixed this round:
   bottom_pane/async_questions/mod.rs save_visible_choice
   (line 284) rejects a label whose Rust str::trim
   (Unicode White_Space) is empty, and save_current_draft
   (line 262) classifies a draft Empty by the same trim;
   Codex_async_questions_layout_selection_turn_end_surface
   used OCaml String.trim (ASCII only) for both, so an
   NBSP-only option label was saved as a choice and an
   ideographic-space-only draft classified Freeform. *)
let async_draft_trim_pin =
  let module Q =
    Codex_async_questions_layout_selection_turn_end_surface
  in
  let question options =
    { Q.pq_message_id = "m"; Q.pq_question_id = "q";
      Q.pq_title = "t"; Q.pq_options = options;
      Q.pq_selected_idx = Some 0; Q.pq_answer = Q.Draft_empty;
      Q.pq_queue_answer = false; Q.pq_draft_text = "" }
  in
  let nbsp = "\194\160" in
  let ideo = "\227\128\128" in
  Q.save_visible_choice (question [ nbsp ]) ~fully_seen:(fun _ -> true)
  = (question [ nbsp ], false)
  && (match
        Q.save_visible_choice (question [ ideo ^ "yes" ^ nbsp ])
          ~fully_seen:(fun _ -> true)
      with
      | q, true -> q.Q.pq_answer = Q.Draft_choice (ideo ^ "yes" ^ nbsp)
      | _ -> false)
  && Q.classify_saved_draft ~focus_notes:true
       ~draft_text:(nbsp ^ ideo) ~answer:Q.Draft_unread_choice
     = Q.Draft_empty
  && Q.classify_saved_draft ~focus_notes:true
       ~draft_text:(ideo ^ "hi") ~answer:Q.Draft_unread_choice
     = Q.Draft_freeform
  && Q.classify_saved_draft ~focus_notes:false
       ~draft_text:nbsp ~answer:Q.Draft_unread_choice
     = Q.Draft_unread_choice

let key_code_background_task_app_tests_pin =
  List.length embodied_entries = 700
  && count_variant "Char" = 243
  && count_variant "Enter" = 182
  && count_variant "Esc" = 117
  && count_variant "Tab" = 25
  && count_variant "F" = 25
  && count_variant "Up" = 19
  && count_variant "Left" = 17
  && count_variant "Down" = 15
  && count_variant "Right" = 14
  && count_variant "Home" = 10
  && count_variant "Backspace" = 10
  && count_variant "End" = 7
  && count_variant "PageUp" = 6
  && count_variant "PageDown" = 4
  && count_variant "Modifier" = 2
  && count_variant "BackTab" = 2
  && count_variant "Delete" = 2
  && List.length distinct_files = 48
  && (match embodied_entries with
      | (path, line, variant, arg, _) :: _ ->
          path
          = "src/app/tests/background_task_defaults_tests.rs"
          && line = 1246 && variant = "Up" && arg = ""
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, variant, arg, _ ->
          path = "src/app/tests.rs" && line = 4419
          && variant = "Char" && arg = "'x'"
      | exception _ -> false)
  && count_category K.Character_key = 243
  && count_category K.Confirm_key = 182
  && count_category K.Cancel_key = 117
  && count_category K.Navigation_key = 92
  && count_category K.Editing_key = 12
  && count_category K.Focus_key = 27
  && count_category K.Function_key = 25
  && count_category K.Modifier_key = 2
  && count_category K.System_key = 0
  && count_category K.Placeholder_key = 0
  && List.for_all
       (fun (_, _, variant, arg, _) ->
         match K.category_of_variant variant with
         | K.Unknown_variant _ -> false
         | _ -> K.code_of_occurrence variant arg <> None)
       embodied_entries
  && async_draft_trim_pin
