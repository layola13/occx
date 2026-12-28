(* Key-code occurrence semantics surface: eleventh and
   final embodied chunk of the key-event branch census
   opened in round fifty-eight.  Upstream codex-rs/tui
   at 52baeae; census definition in
   codex_key_code_census_registry (every named-variant
   KeyCode occurrence, path-component order, then line,
   then column; 7,416 in 399 files).  This chunk
   embodies occurrences 7,001..7,416
   (src/transcript_view/select_mode_tests.rs:482
   KeyCode::Char('y') .. src/update_prompt.rs:372
   KeyCode::Esc; Char 175, Enter 58, Esc 33, Down 30,
   Right 26, Up 22, Tab 19, Left 17, BackTab 11, F 11,
   End 4, PageDown 4, Home 3, PageUp 3) across 19
   files, each entry carrying source, line, variant,
   parenthesised argument and trimmed source line.
   This chunk exhausts every remaining head, closing
   the census at embodied 7,416, residual 0.
   Category classification and the Codex_key.code
   mapping are reused from the round fifty-eight
   surface.  ococ overlap: tui_notty / tui_input key
   mapping registered only, no replacement. *)

module K = Codex_key_code_activation_to_dots_reader_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/transcript_view/select_mode_tests.rs", 482, "Char", "'y'", "let key = KeyEvent::new_with_kind(KeyCode::Char('y'), KeyModifiers::NONE, kind);");
  ("src/transcript_view/select_mode_tests.rs", 492, "Esc", "", "press(&mut view, &cells, KeyCode::Esc);");
  ("src/transcript_view/select_mode_tests.rs", 493, "Right", "", "press(&mut view, &cells, KeyCode::Right);");
  ("src/transcript_view/select_mode_tests.rs", 494, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 496, "Char", "'y'", "view.handle_key(KeyCode::Char('y').into(), &cells),");
  ("src/transcript_view/select_mode_tests.rs", 507, "Char", "'g'", "press(&mut view, &cells, KeyCode::Char('g'));");
  ("src/transcript_view/select_mode_tests.rs", 510, "Char", "'$'", "KeyEvent::new(KeyCode::Char('$'), KeyModifiers::SHIFT),");
  ("src/transcript_view/select_mode_tests.rs", 515, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 518, "Esc", "", "press(&mut view, &cells, KeyCode::Esc);");
  ("src/transcript_view/select_mode_tests.rs", 519, "Char", "'j'", "press(&mut view, &cells, KeyCode::Char('j'));");
  ("src/transcript_view/select_mode_tests.rs", 520, "End", "", "press(&mut view, &cells, KeyCode::End);");
  ("src/transcript_view/select_mode_tests.rs", 521, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 528, "Char", "'g'", "press(&mut view, &cells, KeyCode::Char('g'));");
  ("src/transcript_view/select_mode_tests.rs", 529, "Char", "'j'", "press(&mut view, &cells, KeyCode::Char('j'));");
  ("src/transcript_view/select_mode_tests.rs", 530, "End", "", "press(&mut view, &cells, KeyCode::End);");
  ("src/transcript_view/select_mode_tests.rs", 548, "Char", "'g'", "press(&mut view, &cells, KeyCode::Char('g'));");
  ("src/transcript_view/select_mode_tests.rs", 551, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 556, "Char", "key", "press(&mut view, &cells, KeyCode::Char(key));");
  ("src/transcript_view/select_mode_tests.rs", 573, "Down", "", "press(&mut view, &cells, KeyCode::Down);");
  ("src/transcript_view/select_mode_tests.rs", 630, "PageDown", "", "press(&mut view, &cells, KeyCode::PageDown);");
  ("src/transcript_view/select_mode_tests.rs", 631, "Char", "'j'", "press(&mut view, &cells, KeyCode::Char('j'));");
  ("src/transcript_view/select_mode_tests.rs", 641, "PageDown", "", "press(&mut view, &cells, KeyCode::PageDown);");
  ("src/transcript_view/select_mode_tests.rs", 645, "Up", "", "press(&mut view, &cells, KeyCode::Up);");
  ("src/transcript_view/select_mode_tests.rs", 659, "Char", "'G'", "press(&mut view, &cells, KeyCode::Char('G'));");
  ("src/transcript_view/select_mode_tests.rs", 660, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 671, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 672, "Char", "'o'", "press(&mut view, &cells, KeyCode::Char('o'));");
  ("src/transcript_view/select_mode_tests.rs", 674, "Char", "'o'", "press(&mut view, &cells, KeyCode::Char('o'));");
  ("src/transcript_view/select_mode_tests.rs", 676, "Char", "'l'", "press(&mut view, &cells, KeyCode::Char('l'));");
  ("src/transcript_view/select_mode_tests.rs", 679, "Char", "'o'", "press(&mut view, &cells, KeyCode::Char('o'));");
  ("src/transcript_view/select_mode_tests.rs", 680, "Char", "'l'", "press(&mut view, &cells, KeyCode::Char('l'));");
  ("src/transcript_view/select_mode_tests.rs", 690, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 691, "Char", "'l'", "press(&mut view, &cells, KeyCode::Char('l'));");
  ("src/transcript_view/select_mode_tests.rs", 692, "Char", "'y'", "let Some(ViewAction::Copy(text)) = view.handle_key(KeyCode::Char('y').into(), &cells) else {");
  ("src/transcript_view/select_mode_tests.rs", 706, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 720, "Char", "'/'", "press(&mut view, &cells, KeyCode::Char('/'));");
  ("src/transcript_view/select_mode_tests.rs", 723, "Enter", "", "press(&mut view, &cells, KeyCode::Enter);");
  ("src/transcript_view/select_mode_tests.rs", 730, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 731, "Char", "'4'", "press(&mut view, &cells, KeyCode::Char('4'));");
  ("src/transcript_view/select_mode_tests.rs", 737, "Esc", "", "press(&mut view, &cells, KeyCode::Esc);");
  ("src/transcript_view/select_mode_tests.rs", 746, "Right", "", "press(&mut view, &cells, KeyCode::Right);");
  ("src/transcript_view/select_mode_tests.rs", 749, "Char", "'/'", "press(&mut view, &cells, KeyCode::Char('/'));");
  ("src/transcript_view/select_mode_tests.rs", 754, "Esc", "", "press(&mut view, &cells, KeyCode::Esc);");
  ("src/transcript_view/select_mode_tests.rs", 757, "Char", "'/'", "press(&mut view, &cells, KeyCode::Char('/'));");
  ("src/transcript_view/select_mode_tests.rs", 760, "Char", "'\\u{3}'", "KeyEvent::new(KeyCode::Char('\\u{3}'), KeyModifiers::NONE),");
  ("src/transcript_view/select_mode_tests.rs", 767, "Char", "'/'", "press(&mut view, &cells, KeyCode::Char('/'));");
  ("src/transcript_view/select_mode_tests.rs", 770, "Enter", "", "press(&mut view, &cells, KeyCode::Enter);");
  ("src/transcript_view/select_mode_tests.rs", 805, "Char", "'/'", "press(&mut view, &cells, KeyCode::Char('/'));");
  ("src/transcript_view/select_mode_tests.rs", 808, "Enter", "", "press(&mut view, &cells, KeyCode::Enter);");
  ("src/transcript_view/select_mode_tests.rs", 816, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 827, "Char", "'/'", "press(&mut view, &cells, KeyCode::Char('/'));");
  ("src/transcript_view/select_mode_tests.rs", 830, "Enter", "", "press(&mut view, &cells, KeyCode::Enter);");
  ("src/transcript_view/select_mode_tests.rs", 839, "Char", "'/'", "press(&mut view, &cells, KeyCode::Char('/'));");
  ("src/transcript_view/select_mode_tests.rs", 840, "Enter", "", "press(&mut view, &cells, KeyCode::Enter);");
  ("src/transcript_view/select_mode_tests.rs", 849, "Char", "'n'", "press(&mut view, &cells, KeyCode::Char('n'));");
  ("src/transcript_view/select_mode_tests.rs", 850, "Right", "", "press(&mut view, &cells, KeyCode::Right);");
  ("src/transcript_view/select_mode_tests.rs", 860, "Char", "'n'", "press(&mut view, &cells, KeyCode::Char('n'));");
  ("src/transcript_view/select_mode_tests.rs", 870, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 873, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::SHIFT),");
  ("src/transcript_view/select_mode_tests.rs", 914, "Char", "'/'", "press(&mut view, &cells, KeyCode::Char('/'));");
  ("src/transcript_view/select_mode_tests.rs", 917, "Enter", "", "press(&mut view, &cells, KeyCode::Enter);");
  ("src/transcript_view/select_mode_tests.rs", 941, "Char", "'/'", "press(&mut view, &cells, KeyCode::Char('/'));");
  ("src/transcript_view/select_mode_tests.rs", 942, "Esc", "", "press(&mut view, &cells, KeyCode::Esc);");
  ("src/transcript_view/select_mode_tests.rs", 955, "Char", "'q'", "view.handle_key(KeyCode::Char('q').into(), &cells),");
  ("src/transcript_view/select_mode_tests.rs", 975, "Char", "'y'", "press(&mut view, &cells, KeyCode::Char('y'));");
  ("src/transcript_view/select_mode_tests.rs", 976, "Char", "'g'", "press(&mut view, &cells, KeyCode::Char('g'));");
  ("src/transcript_view/select_mode_tests.rs", 1006, "Char", "'g'", "press(&mut view, &cells, KeyCode::Char('g'));");
  ("src/transcript_view/select_mode_tests.rs", 1013, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 1023, "Char", "'g'", "press(&mut view, &cells, KeyCode::Char('g'));");
  ("src/transcript_view/select_mode_tests.rs", 1024, "Right", "", "press(&mut view, &cells, KeyCode::Right);");
  ("src/transcript_view/select_mode_tests.rs", 1025, "Right", "", "press(&mut view, &cells, KeyCode::Right);");
  ("src/transcript_view/select_mode_tests.rs", 1026, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 1027, "Right", "", "press(&mut view, &cells, KeyCode::Right);");
  ("src/transcript_view/select_mode_tests.rs", 1028, "Right", "", "press(&mut view, &cells, KeyCode::Right);");
  ("src/transcript_view/select_mode_tests.rs", 1056, "Char", "'h'", "press(&mut word_view, &word_cells, KeyCode::Char('h'));");
  ("src/transcript_view/select_mode_tests.rs", 1072, "Char", "'k'", "press(&mut line_view, &line_cells, KeyCode::Char('k'));");
  ("src/transcript_view/select_mode_tests.rs", 1085, "Char", "'g'", "press(&mut view, &cells, KeyCode::Char('g'));");
  ("src/transcript_view/select_mode_tests.rs", 1086, "Char", "'j'", "press(&mut view, &cells, KeyCode::Char('j'));");
  ("src/transcript_view/select_mode_tests.rs", 1087, "Char", "'V'", "press(&mut view, &cells, KeyCode::Char('V'));");
  ("src/transcript_view/select_mode_tests.rs", 1088, "Char", "'k'", "press(&mut view, &cells, KeyCode::Char('k'));");
  ("src/transcript_view/select_mode_tests.rs", 1110, "Char", "'j'", "press(&mut view, &cells, KeyCode::Char('j'));");
  ("src/transcript_view/select_mode_tests.rs", 1139, "Char", "'g'", "press(&mut view, &cells, KeyCode::Char('g'));");
  ("src/transcript_view/select_mode_tests.rs", 1140, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 1142, "Right", "", "press(&mut view, &cells, KeyCode::Right);");
  ("src/transcript_view/select_mode_tests.rs", 1154, "Esc", "", "press(&mut view, &cells, KeyCode::Esc);");
  ("src/transcript_view/select_mode_tests.rs", 1155, "Char", "'/'", "press(&mut view, &cells, KeyCode::Char('/'));");
  ("src/transcript_view/select_mode_tests.rs", 1173, "Enter", "", "press(&mut view, &cells, KeyCode::Enter);");
  ("src/transcript_view/select_mode_tests.rs", 1174, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 1175, "Right", "", "press(&mut view, &cells, KeyCode::Right);");
  ("src/transcript_view/select_mode_tests.rs", 1193, "Char", "'/'", "press(&mut view, cells, KeyCode::Char('/'));");
  ("src/transcript_view/select_mode_tests.rs", 1196, "Enter", "", "press(&mut view, cells, KeyCode::Enter);");
  ("src/transcript_view/select_mode_tests.rs", 1201, "Char", "'m'", "press(view, cells, KeyCode::Char('m'));");
  ("src/transcript_view/select_mode_tests.rs", 1243, "Char", "'2'", "press(&mut view, &cells, KeyCode::Char('2'));");
  ("src/transcript_view/select_mode_tests.rs", 1244, "Char", "'$'", "press(&mut view, &cells, KeyCode::Char('$'));");
  ("src/transcript_view/select_mode_tests.rs", 1246, "Down", "", "press(&mut view, &cells, KeyCode::Down);");
  ("src/transcript_view/select_mode_tests.rs", 1247, "Char", "'h'", "press(&mut view, &cells, KeyCode::Char('h'));");
  ("src/transcript_view/select_mode_tests.rs", 1250, "Char", "'y'", "view.handle_key(KeyCode::Char('y').into(), &cells),");
  ("src/transcript_view/select_mode_tests.rs", 1280, "Char", "'/'", "press(&mut view, &cells, KeyCode::Char('/'));");
  ("src/transcript_view/select_mode_tests.rs", 1281, "Esc", "", "press(&mut view, &cells, KeyCode::Esc);");
  ("src/transcript_view/select_mode_tests.rs", 1283, "Char", "'o'", "press(&mut view, &cells, KeyCode::Char('o'));");
  ("src/transcript_view/select_mode_tests.rs", 1284, "Down", "", "press(&mut view, &cells, KeyCode::Down);");
  ("src/transcript_view/select_mode_tests.rs", 1285, "Left", "", "press(&mut view, &cells, KeyCode::Left);");
  ("src/transcript_view/select_mode_tests.rs", 1287, "Esc", "", "press(&mut view, &cells, KeyCode::Esc);");
  ("src/transcript_view/select_mode_tests.rs", 1300, "Right", "", "press(&mut view, &cells, KeyCode::Right);");
  ("src/transcript_view/select_mode_tests.rs", 1315, "Left", "", "for (motion, target, expected) in [(KeyCode::Left, \"e\", \"bcd\"), (KeyCode::Right, \"a\", \"ab\")] {");
  ("src/transcript_view/select_mode_tests.rs", 1315, "Right", "", "for (motion, target, expected) in [(KeyCode::Left, \"e\", \"bcd\"), (KeyCode::Right, \"a\", \"ab\")] {");
  ("src/transcript_view/select_mode_tests.rs", 1318, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 1355, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 1356, "Char", "motion", "press(&mut view, &cells, KeyCode::Char(motion));");
  ("src/transcript_view/select_mode_tests.rs", 1358, "Char", "'y'", "view.handle_key(KeyCode::Char('y').into(), &cells),");
  ("src/transcript_view/select_mode_tests.rs", 1372, "Down", "", "press(&mut view, &cells, KeyCode::Down);");
  ("src/transcript_view/select_mode_tests.rs", 1411, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 1412, "Char", "'e'", "press(&mut view, &cells, KeyCode::Char('e'));");
  ("src/transcript_view/select_mode_tests.rs", 1417, "Char", "'b'", "press(&mut view, &cells, KeyCode::Char('b'));");
  ("src/transcript_view/select_mode_tests.rs", 1418, "Char", "'w'", "press(&mut view, &cells, KeyCode::Char('w'));");
  ("src/transcript_view/select_mode_tests.rs", 1434, "Char", "'j'", "press(&mut view, &cells, KeyCode::Char('j'));");
  ("src/transcript_view/select_mode_tests.rs", 1435, "Char", "'j'", "press(&mut view, &cells, KeyCode::Char('j'));");
  ("src/transcript_view/select_mode_tests.rs", 1441, "Char", "'k'", "press(&mut view, &cells, KeyCode::Char('k'));");
  ("src/transcript_view/select_mode_tests.rs", 1442, "Esc", "", "press(&mut view, &cells, KeyCode::Esc);");
  ("src/transcript_view/select_mode_tests.rs", 1445, "Char", "'k'", "press(&mut view, &cells, KeyCode::Char('k'));");
  ("src/transcript_view/select_mode_tests.rs", 1451, "Down", "", "press(&mut view, &cells, KeyCode::Down);");
  ("src/transcript_view/select_mode_tests.rs", 1452, "Esc", "", "press(&mut view, &cells, KeyCode::Esc);");
  ("src/transcript_view/select_mode_tests.rs", 1453, "Up", "", "press(&mut view, &cells, KeyCode::Up); // Cross the separator.");
  ("src/transcript_view/select_mode_tests.rs", 1454, "Up", "", "press(&mut view, &cells, KeyCode::Up);");
  ("src/transcript_view/select_mode_tests.rs", 1470, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 1472, "Down", "", "press(&mut view, &cells, KeyCode::Down);");
  ("src/transcript_view/select_mode_tests.rs", 1477, "Up", "", "press(&mut view, &cells, KeyCode::Up);");
  ("src/transcript_view/select_mode_tests.rs", 1478, "Char", "'w'", "press(&mut view, &cells, KeyCode::Char('w'));");
  ("src/transcript_view/select_mode_tests.rs", 1480, "End", "", "press(&mut view, &cells, KeyCode::End);");
  ("src/transcript_view/select_mode_tests.rs", 1481, "Right", "", "press(&mut view, &cells, KeyCode::Right);");
  ("src/transcript_view/select_mode_tests.rs", 1484, "Char", "'y'", "view.handle_key(KeyCode::Char('y').into(), &cells),");
  ("src/transcript_view/select_mode_tests.rs", 1506, "Char", "'o'", "press(&mut view, &cells, KeyCode::Char('o'));");
  ("src/transcript_view/select_mode_tests.rs", 1507, "Home", "", "press(&mut view, &cells, KeyCode::Home);");
  ("src/transcript_view/select_mode_tests.rs", 1508, "Left", "", "press(&mut view, &cells, KeyCode::Left);");
  ("src/transcript_view/select_mode_tests.rs", 1542, "Down", "", "press(&mut view, &cells, KeyCode::Down);");
  ("src/transcript_view/select_mode_tests.rs", 1545, "Tab", "", "press(&mut view, &cells, KeyCode::Tab);");
  ("src/transcript_view/select_mode_tests.rs", 1547, "Char", "'/'", "press(&mut view, &cells, KeyCode::Char('/'));");
  ("src/transcript_view/select_mode_tests.rs", 1548, "Esc", "", "press(&mut view, &cells, KeyCode::Esc);");
  ("src/transcript_view/select_mode_tests.rs", 1573, "Char", "'y'", "let Some(ViewAction::Copy(text)) = view.handle_key(KeyCode::Char('y').into(), &updated) else {");
  ("src/transcript_view/select_mode_tests.rs", 1592, "BackTab", "", "press(&mut view, &updated, KeyCode::BackTab);");
  ("src/transcript_view/select_mode_tests.rs", 1594, "Char", "'o'", "press(&mut view, &updated, KeyCode::Char('o'));");
  ("src/transcript_view/select_mode_tests.rs", 1595, "Down", "", "press(&mut view, &updated, KeyCode::Down);");
  ("src/transcript_view/select_mode_tests.rs", 1615, "Right", "", "(KeyCode::Right, \"Open the **disk image**.\"),");
  ("src/transcript_view/select_mode_tests.rs", 1616, "Left", "", "(KeyCode::Left, \"### macOS\"),");
  ("src/transcript_view/select_mode_tests.rs", 1617, "Tab", "", "(KeyCode::Tab, macos),");
  ("src/transcript_view/select_mode_tests.rs", 1618, "Char", "'l'", "(KeyCode::Char('l'), linux),");
  ("src/transcript_view/select_mode_tests.rs", 1619, "BackTab", "", "(KeyCode::BackTab, \"### Linux\"),");
  ("src/transcript_view/select_mode_tests.rs", 1620, "Tab", "", "(KeyCode::Tab, linux),");
  ("src/transcript_view/select_mode_tests.rs", 1621, "Char", "'h'", "(KeyCode::Char('h'), macos),");
  ("src/transcript_view/select_mode_tests.rs", 1622, "Char", "'j'", "(KeyCode::Char('j'), platforms.as_str()),");
  ("src/transcript_view/select_mode_tests.rs", 1623, "Tab", "", "(KeyCode::Tab, install.as_str()),");
  ("src/transcript_view/select_mode_tests.rs", 1624, "BackTab", "", "(KeyCode::BackTab, platforms.as_str()),");
  ("src/transcript_view/select_mode_tests.rs", 1625, "Char", "'k'", "(KeyCode::Char('k'), macos),");
  ("src/transcript_view/select_mode_tests.rs", 1626, "Tab", "", "(KeyCode::Tab, install.as_str()),");
  ("src/transcript_view/select_mode_tests.rs", 1627, "BackTab", "", "(KeyCode::BackTab, macos),");
  ("src/transcript_view/select_mode_tests.rs", 1646, "Tab", "", "(KeyCode::Tab, \"#### Example\\n\\n```sh\\n# a comment\\n```\"),");
  ("src/transcript_view/select_mode_tests.rs", 1648, "Tab", "", "KeyCode::Tab,");
  ("src/transcript_view/select_mode_tests.rs", 1651, "BackTab", "", "(KeyCode::BackTab, \"#### Example\\n\\n```sh\\n# a comment\\n```\"),");
  ("src/transcript_view/select_mode_tests.rs", 1652, "BackTab", "", "(KeyCode::BackTab, \"#### Example\"),");
  ("src/transcript_view/select_mode_tests.rs", 1671, "Char", "'j'", "press(&mut view, &cells, KeyCode::Char('j'));");
  ("src/transcript_view/select_mode_tests.rs", 1676, "Char", "'l'", "(KeyCode::Char('l'), \"- Third\"),");
  ("src/transcript_view/select_mode_tests.rs", 1677, "Right", "", "(KeyCode::Right, \"- Third\"),");
  ("src/transcript_view/select_mode_tests.rs", 1678, "Left", "", "(KeyCode::Left, \"- Second\"),");
  ("src/transcript_view/select_mode_tests.rs", 1679, "Tab", "", "(KeyCode::Tab, \"- **Nested**\\n- Second\\n- Third\"),");
  ("src/transcript_view/select_mode_tests.rs", 1680, "BackTab", "", "(KeyCode::BackTab, \"- Second\"),");
  ("src/transcript_view/select_mode_tests.rs", 1681, "Char", "'h'", "(KeyCode::Char('h'), \"- **Nested**\"),");
  ("src/transcript_view/select_mode_tests.rs", 1682, "Left", "", "(KeyCode::Left, \"- **Nested**\"),");
  ("src/transcript_view/select_mode_tests.rs", 1683, "Right", "", "(KeyCode::Right, \"- Second\"),");
  ("src/transcript_view/select_mode_tests.rs", 1684, "Char", "'k'", "(KeyCode::Char('k'), pair),");
  ("src/transcript_view/select_mode_tests.rs", 1693, "Char", "'o'", "press(&mut view, &cells, KeyCode::Char('o'));");
  ("src/transcript_view/select_mode_tests.rs", 1694, "Tab", "", "press(&mut view, &cells, KeyCode::Tab);");
  ("src/transcript_view/select_mode_tests.rs", 1717, "Tab", "", "press(&mut view, &cells, KeyCode::Tab);");
  ("src/transcript_view/select_mode_tests.rs", 1722, "BackTab", "", "press(&mut view, &cells, KeyCode::BackTab);");
  ("src/transcript_view/select_mode_tests.rs", 1723, "BackTab", "", "press(&mut view, &cells, KeyCode::BackTab);");
  ("src/transcript_view/select_mode_tests.rs", 1725, "Char", "'v'", "press(&mut view, &cells, KeyCode::Char('v'));");
  ("src/transcript_view/select_mode_tests.rs", 1738, "Up", "", "view.handle_key(KeyEvent::new(KeyCode::Up, KeyModifiers::ALT), &cells);");
  ("src/transcript_view/select_mode_tests.rs", 1743, "Down", "", "view.handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::ALT), &cells);");
  ("src/transcript_view/select_mode_tests.rs", 1751, "Tab", "", "press(&mut view, &cells, KeyCode::Tab); // Paragraph to item.");
  ("src/transcript_view/select_mode_tests.rs", 1752, "Tab", "", "press(&mut view, &cells, KeyCode::Tab); // Item to list.");
  ("src/transcript_view/select_mode_tests.rs", 1776, "BackTab", "", "press(&mut view, &cells, KeyCode::BackTab);");
  ("src/transcript_view/select_mode_tests.rs", 1777, "Right", "", "press(&mut view, &cells, KeyCode::Right);");
  ("src/transcript_view/select_mode_tests.rs", 1792, "Tab", "", "press(&mut view, &cells, KeyCode::Tab);");
  ("src/transcript_view/select_mode_tests.rs", 1820, "Down", "", "press(&mut view, &cells, KeyCode::Down);");
  ("src/transcript_view/select_mode_tests.rs", 1822, "Tab", "", "press(&mut view, &cells, KeyCode::Tab);");
  ("src/transcript_view/select_mode_tests.rs", 1824, "BackTab", "", "press(&mut view, &cells, KeyCode::BackTab);");
  ("src/transcript_view/select_mode_tests.rs", 1840, "Tab", "", "press(&mut view, &cells, KeyCode::Tab);");
  ("src/transcript_view/select_mode_tests.rs", 1871, "Tab", "", "press(&mut view, &[], KeyCode::Tab);");
  ("src/transcript_view/selection.rs", 882, "Up", "", "KeyCode::Up | KeyCode::Down | KeyCode::Left | KeyCode::Right");
  ("src/transcript_view/selection.rs", 882, "Down", "", "KeyCode::Up | KeyCode::Down | KeyCode::Left | KeyCode::Right");
  ("src/transcript_view/selection.rs", 882, "Left", "", "KeyCode::Up | KeyCode::Down | KeyCode::Left | KeyCode::Right");
  ("src/transcript_view/selection.rs", 882, "Right", "", "KeyCode::Up | KeyCode::Down | KeyCode::Left | KeyCode::Right");
  ("src/transcript_view/selection.rs", 891, "Up", "", "let column = if matches!(code, KeyCode::Up | KeyCode::Down) {");
  ("src/transcript_view/selection.rs", 891, "Down", "", "let column = if matches!(code, KeyCode::Up | KeyCode::Down) {");
  ("src/transcript_view/selection.rs", 1139, "Up", "", "KeyCode::Up | KeyCode::Down => {");
  ("src/transcript_view/selection.rs", 1139, "Down", "", "KeyCode::Up | KeyCode::Down => {");
  ("src/transcript_view/selection.rs", 1140, "Up", "", "let direction = if code == KeyCode::Up { -1 } else { 1 };");
  ("src/transcript_view/selection.rs", 1164, "Left", "", "KeyCode::Left if offset == 0 && index > 0 => {");
  ("src/transcript_view/selection.rs", 1168, "Right", "", "KeyCode::Right if offset == layout.text().len() => {");
  ("src/transcript_view/selection.rs", 1176, "Left", "", "KeyCode::Left => layout.text()[..offset]");
  ("src/transcript_view/selection.rs", 1180, "Right", "", "KeyCode::Right => {");
  ("src/transcript_view/selection_tests.rs", 44, "Char", "'o'", "view.handle_key(KeyCode::Char('o').into(), &cells);");
  ("src/transcript_view/selection_tests.rs", 48, "Left", "", "view.handle_key(KeyCode::Left.into(), &cells);");
  ("src/transcript_view/selection_tests.rs", 63, "Char", "'v'", "view.handle_key(KeyCode::Char('v').into(), &cells);");
  ("src/transcript_view/selection_tests.rs", 65, "Right", "", "view.handle_key(KeyCode::Right.into(), &cells);");
  ("src/transcript_view/selection_tests.rs", 85, "Up", "", "view.move_selection_endpoint(&cells, end, KeyCode::Up, /*preferred_column*/ None),");
  ("src/transcript_view/selection_tests.rs", 146, "Enter", "", "KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE),");
  ("src/transcript_view/selection_tests.rs", 147, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/transcript_view/selection_tests.rs", 148, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::SUPER),");
  ("src/transcript_view/selection_tests.rs", 150, "Char", "'c'", "KeyCode::Char('c'),");
  ("src/transcript_view/selection_tests.rs", 154, "Char", "'C'", "KeyCode::Char('C'),");
  ("src/transcript_view/selection_tests.rs", 157, "Char", "'C'", "KeyEvent::new(KeyCode::Char('C'), KeyModifiers::CONTROL),");
  ("src/transcript_view/selection_tests.rs", 170, "Enter", "", "key.code == KeyCode::Enter");
  ("src/transcript_view/selection_tests.rs", 216, "Enter", "", "view.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE), &cells)");
  ("src/transcript_view/selection_tests.rs", 231, "Char", "'c'", "let command_c = KeyEvent::new(KeyCode::Char('c'), KeyModifiers::SUPER);");
  ("src/transcript_view/selection_tests.rs", 238, "Char", "'c'", "KeyCode::Char('c'),");
  ("src/transcript_view/selection_tests.rs", 258, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/transcript_view/selection_tests.rs", 273, "Enter", "", "view.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE), &cells),");
  ("src/transcript_view/selection_tests.rs", 392, "Esc", "", "view.handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/selection_tests.rs", 475, "Esc", "", "view.handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/selection_tests.rs", 478, "Esc", "", "view.handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE), &cells);");
  ("src/transcript_view/selection_tests.rs", 522, "Char", "'c'", "KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL),");
  ("src/transcript_view/selection_tests.rs", 566, "Right", "", "view.selection_key(&cells, KeyCode::Right);");
  ("src/transcript_view/selection_tests.rs", 570, "Down", "", "for key in [KeyCode::Down, KeyCode::Down, KeyCode::Up, KeyCode::Up] {");
  ("src/transcript_view/selection_tests.rs", 570, "Down", "", "for key in [KeyCode::Down, KeyCode::Down, KeyCode::Up, KeyCode::Up] {");
  ("src/transcript_view/selection_tests.rs", 570, "Up", "", "for key in [KeyCode::Down, KeyCode::Down, KeyCode::Up, KeyCode::Up] {");
  ("src/transcript_view/selection_tests.rs", 570, "Up", "", "for key in [KeyCode::Down, KeyCode::Down, KeyCode::Up, KeyCode::Up] {");
  ("src/transcript_view/selection_tests.rs", 575, "Down", "", "view.selection_key(&cells, KeyCode::Down);");
  ("src/transcript_view/selection_tests.rs", 584, "Up", "", "view.selection_key(&cells, KeyCode::Up);");
  ("src/transcript_view/selection_tests.rs", 595, "Left", "", "(KeyCode::Left, \"d\"),");
  ("src/transcript_view/selection_tests.rs", 596, "Right", "", "(KeyCode::Right, \"e\"),");
  ("src/transcript_view/selection_tests.rs", 597, "Up", "", "(KeyCode::Up, \"bc\\nd\"),");
  ("src/transcript_view/selection_tests.rs", 598, "Down", "", "(KeyCode::Down, \"ef\\ng\"),");
  ("src/transcript_view/selection_tests.rs", 626, "Left", "", "for code in [KeyCode::Left, KeyCode::Right, KeyCode::Up, KeyCode::Down] {");
  ("src/transcript_view/selection_tests.rs", 626, "Right", "", "for code in [KeyCode::Left, KeyCode::Right, KeyCode::Up, KeyCode::Down] {");
  ("src/transcript_view/selection_tests.rs", 626, "Up", "", "for code in [KeyCode::Left, KeyCode::Right, KeyCode::Up, KeyCode::Down] {");
  ("src/transcript_view/selection_tests.rs", 626, "Down", "", "for code in [KeyCode::Left, KeyCode::Right, KeyCode::Up, KeyCode::Down] {");
  ("src/transcript_view/selection_tests.rs", 656, "Left", "", "for code in [KeyCode::Left, KeyCode::Right, KeyCode::Up, KeyCode::Down] {");
  ("src/transcript_view/selection_tests.rs", 656, "Right", "", "for code in [KeyCode::Left, KeyCode::Right, KeyCode::Up, KeyCode::Down] {");
  ("src/transcript_view/selection_tests.rs", 656, "Up", "", "for code in [KeyCode::Left, KeyCode::Right, KeyCode::Up, KeyCode::Down] {");
  ("src/transcript_view/selection_tests.rs", 656, "Down", "", "for code in [KeyCode::Left, KeyCode::Right, KeyCode::Up, KeyCode::Down] {");
  ("src/transcript_view/selection_tests.rs", 739, "Left", "", "view.selection_key(&cells, KeyCode::Left);");
  ("src/transcript_view/table_copy_tests.rs", 131, "Right", "", "assert!(view.selection_key(&cells, crossterm::event::KeyCode::Right));");
  ("src/transcript_view/text_tests.rs", 70, "Char", "key", "action = view.handle_key(KeyCode::Char(key).into(), &cells);");
  ("src/transcript_view_tests.rs", 272, "PageUp", "", "view.handle_key(KeyCode::PageUp.into(), &cells).is_some(),");
  ("src/transcript_view_tests.rs", 285, "PageDown", "", "view.handle_key(KeyCode::PageDown.into(), &cells).is_some(),");
  ("src/transcript_view_tests.rs", 293, "Char", "'j'", "KeyCode::Char('j').into(),");
  ("src/transcript_view_tests.rs", 294, "Char", "'u'", "KeyEvent::new(KeyCode::Char('u'), KeyModifiers::CONTROL),");
  ("src/transcript_view_tests.rs", 752, "PageUp", "", "Some(KeyEvent::new(KeyCode::PageUp, KeyModifiers::NONE)),");
  ("src/transcript_view_tests.rs", 753, "F", "3", "Some(KeyEvent::new(KeyCode::F(3), KeyModifiers::NONE)),");
  ("src/transcript_view_tests.rs", 754, "Char", "' '", "Some(KeyEvent::new(KeyCode::Char(' '), KeyModifiers::CONTROL)),");
  ("src/transcript_view_tests.rs", 766, "F", "3", "Some(key) if key.code == KeyCode::F(3) => view.begin_search(),");
  ("src/transcript_view_tests.rs", 798, "Home", "", "KeyEvent::new(KeyCode::Home, KeyModifiers::CONTROL),");
  ("src/transcript_view_tests.rs", 799, "End", "", "KeyEvent::new(KeyCode::End, KeyModifiers::CONTROL),");
  ("src/transcript_view_tests.rs", 802, "Char", "'<'", "KeyEvent::new(KeyCode::Char('<'), KeyModifiers::ALT),");
  ("src/transcript_view_tests.rs", 803, "Char", "'>'", "KeyEvent::new(KeyCode::Char('>'), KeyModifiers::ALT),");
  ("src/transcript_view_tests.rs", 806, "Char", "'<'", "KeyEvent::new(KeyCode::Char('<'), KeyModifiers::ALT | KeyModifiers::SHIFT),");
  ("src/transcript_view_tests.rs", 807, "Char", "'>'", "KeyEvent::new(KeyCode::Char('>'), KeyModifiers::ALT | KeyModifiers::SHIFT),");
  ("src/transcript_view_tests.rs", 810, "Char", "','", "KeyEvent::new(KeyCode::Char(','), KeyModifiers::ALT | KeyModifiers::SHIFT),");
  ("src/transcript_view_tests.rs", 811, "Char", "'.'", "KeyEvent::new(KeyCode::Char('.'), KeyModifiers::ALT | KeyModifiers::SHIFT),");
  ("src/transcript_view_tests.rs", 850, "Char", "'<'", "KeyEvent::new(KeyCode::Char('<'), KeyModifiers::NONE),");
  ("src/transcript_view_tests.rs", 851, "Char", "'>'", "KeyEvent::new(KeyCode::Char('>'), KeyModifiers::SHIFT),");
  ("src/transcript_view_tests.rs", 852, "Char", "','", "KeyEvent::new(KeyCode::Char(','), KeyModifiers::ALT),");
  ("src/transcript_view_tests.rs", 853, "Char", "'.'", "KeyEvent::new(KeyCode::Char('.'), KeyModifiers::ALT),");
  ("src/transcript_view_tests.rs", 855, "Char", "'<'", "KeyCode::Char('<'),");
  ("src/transcript_view_tests.rs", 858, "Char", "'>'", "KeyEvent::new(KeyCode::Char('>'), KeyModifiers::ALT | KeyModifiers::SUPER),");
  ("src/transcript_view_tests.rs", 860, "Char", "'<'", "KeyCode::Char('<'),");
  ("src/transcript_view_tests.rs", 879, "Home", "", "view.handle_key(KeyEvent::new(KeyCode::Home, KeyModifiers::CONTROL), &cells);");
  ("src/transcript_view_tests.rs", 896, "PageDown", "", "view.handle_key(KeyEvent::new(KeyCode::PageDown, KeyModifiers::NONE), &cells);");
  ("src/transcript_view_tests.rs", 1276, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::CONTROL),");
  ("src/transcript_view_tests.rs", 1345, "Esc", "", "view.handle_key(KeyCode::Esc.into(), &cells);");
  ("src/transcript_view_tests.rs", 1671, "F", "4", "view.handle_key(KeyCode::F(4).into(), cells);");
  ("src/transcript_view_tests.rs", 1672, "Enter", "", "view.handle_key(KeyCode::Enter.into(), cells);");
  ("src/transcript_view_tests.rs", 1714, "F", "4", "view.handle_key(KeyCode::F(4).into(), &cells);");
  ("src/transcript_view_tests.rs", 1715, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view_tests.rs", 1721, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view_tests.rs", 1758, "Down", "", "view.handle_key(KeyCode::Down.into(), cells);");
  ("src/transcript_view_tests.rs", 1759, "Enter", "", "view.handle_key(KeyCode::Enter.into(), cells);");
  ("src/transcript_view_tests.rs", 1782, "Down", "", "view.handle_key(KeyCode::Down.into(), cells);");
  ("src/transcript_view_tests.rs", 1783, "Left", "", "view.handle_key(KeyCode::Left.into(), cells);");
  ("src/transcript_view_tests.rs", 1785, "Up", "", "view.handle_key(KeyCode::Up.into(), cells);");
  ("src/transcript_view_tests.rs", 1786, "Left", "", "view.handle_key(KeyCode::Left.into(), cells);");
  ("src/transcript_view_tests.rs", 1799, "Enter", "", "view.handle_key(KeyCode::Enter.into(), cells);");
  ("src/transcript_view_tests.rs", 1807, "Enter", "", "view.handle_key(KeyCode::Enter.into(), cells);");
  ("src/transcript_view_tests.rs", 1823, "Enter", "", "reader.handle_key(KeyCode::Enter.into(), &committed);");
  ("src/transcript_view_tests.rs", 1841, "Enter", "", "paged.handle_key(KeyCode::Enter.into(), &committed);");
  ("src/transcript_view_tests.rs", 1872, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &committed);");
  ("src/transcript_view_tests.rs", 1882, "Right", "", "view.handle_key(KeyCode::Right.into(), &committed);");
  ("src/transcript_view_tests.rs", 1907, "F", "4", "for key in [KeyCode::F(4), KeyCode::Enter, KeyCode::Down, KeyCode::Enter] {");
  ("src/transcript_view_tests.rs", 1907, "Enter", "", "for key in [KeyCode::F(4), KeyCode::Enter, KeyCode::Down, KeyCode::Enter] {");
  ("src/transcript_view_tests.rs", 1907, "Down", "", "for key in [KeyCode::F(4), KeyCode::Enter, KeyCode::Down, KeyCode::Enter] {");
  ("src/transcript_view_tests.rs", 1907, "Enter", "", "for key in [KeyCode::F(4), KeyCode::Enter, KeyCode::Down, KeyCode::Enter] {");
  ("src/transcript_view_tests.rs", 1916, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view_tests.rs", 1983, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view_tests.rs", 2014, "F", "4", "view.handle_key(KeyCode::F(4).into(), &cells);");
  ("src/transcript_view_tests.rs", 2015, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view_tests.rs", 2102, "PageUp", "", "paged.handle_select_mode_key(KeyCode::PageUp.into(), split);");
  ("src/transcript_view_tests.rs", 2123, "F", "4", "view.handle_key(KeyCode::F(4).into(), &cells);");
  ("src/transcript_view_tests.rs", 2125, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view_tests.rs", 2130, "Down", "", "view.handle_key(KeyCode::Down.into(), &cells);");
  ("src/transcript_view_tests.rs", 2131, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view_tests.rs", 2139, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view_tests.rs", 2160, "Esc", "", "view.handle_key(KeyCode::Esc.into(), &cells);");
  ("src/transcript_view_tests.rs", 2193, "F", "4", "view.handle_key(KeyCode::F(4).into(), &cells);");
  ("src/transcript_view_tests.rs", 2216, "F", "4", "view.handle_key(KeyCode::F(4).into(), &cells);");
  ("src/transcript_view_tests.rs", 2217, "Enter", "", "view.handle_key(KeyCode::Enter.into(), &cells);");
  ("src/transcript_view_tests.rs", 2285, "F", "4", "focused.handle_key(KeyCode::F(4).into(), &[]);");
  ("src/transcript_view_tests.rs", 2286, "Enter", "", "focused.handle_key(KeyCode::Enter.into(), &[]);");
  ("src/transcript_view_tests.rs", 2310, "Left", "", "focused.handle_key(KeyCode::Left.into(), &[]);");
  ("src/transcript_view_tests.rs", 2330, "F", "4", "view.handle_key(KeyCode::F(4).into(), cells);");
  ("src/transcript_view_tests.rs", 2331, "Enter", "", "view.handle_key(KeyCode::Enter.into(), cells);");
  ("src/tui/event_stream.rs", 419, "Esc", "", "&& crate::key_hint::plain(KeyCode::Esc).is_press(key)");
  ("src/tui/event_stream.rs", 479, "Enter", "", "crossterm::event::KeyCode::Enter");
  ("src/tui/event_stream.rs", 480, "Tab", "", "| crossterm::event::KeyCode::Tab");
  ("src/tui/event_stream.rs", 855, "Enter", "", "let mut release = KeyEvent::from(KeyCode::Enter);");
  ("src/tui/event_stream.rs", 857, "Esc", "", "let escape = KeyEvent::from(KeyCode::Esc);");
  ("src/tui/event_stream.rs", 864, "Enter", "", "Event::Key(KeyCode::Enter.into()),");
  ("src/tui/event_stream.rs", 885, "Char", "'x'", "let key = KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE);");
  ("src/tui/event_stream.rs", 887, "Enter", "", "KeyCode::Enter,");
  ("src/tui/event_stream.rs", 890, "Tab", "", "handle.send(Ok(Event::Key(KeyCode::Tab.into())));");
  ("src/tui/event_stream.rs", 895, "Esc", "", "KeyCode::Esc,");
  ("src/tui/event_stream.rs", 900, "Esc", "", "|key| key.code == KeyCode::Esc,");
  ("src/tui/event_stream.rs", 901, "Enter", "", "|key| matches!(key.code, KeyCode::Enter | KeyCode::Tab),");
  ("src/tui/event_stream.rs", 901, "Tab", "", "|key| matches!(key.code, KeyCode::Enter | KeyCode::Tab),");
  ("src/tui/event_stream.rs", 930, "Char", "'a'", "let expected = KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE);");
  ("src/tui/event_stream.rs", 956, "Esc", "", "handle.send(Ok(Event::Key(KeyCode::Esc.into())));");
  ("src/tui/event_stream.rs", 958, "Esc", "", ".wait_for_cancel(|key| key.code == KeyCode::Esc, |_| false)");
  ("src/tui/event_stream.rs", 973, "Enter", "", "handle.send(Ok(Event::Key(KeyCode::Enter.into())));");
  ("src/tui/event_stream.rs", 983, "Enter", "", "assert!(matches!(stream.next().await, Some(TuiEvent::Key(k)) if k.code == KeyCode::Enter));");
  ("src/tui/event_stream.rs", 1019, "Char", "'f'", "let expected_key = KeyEvent::new(KeyCode::Char('f'), KeyModifiers::NONE);");
  ("src/tui/event_stream.rs", 1050, "Char", "'a'", "let expected_key = KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE);");
  ("src/tui/event_stream.rs", 1127, "Char", "'r'", "let expected_key = KeyEvent::new(KeyCode::Char('r'), KeyModifiers::NONE);");
  ("src/tui/event_stream.rs", 1150, "Char", "'p'", "let expected_key = KeyEvent::new(KeyCode::Char('p'), KeyModifiers::NONE);");
  ("src/tui/job_control.rs", 24, "Char", "'z'", "pub const SUSPEND_KEY: key_hint::KeyBinding = key_hint::ctrl(KeyCode::Char('z'));");
  ("src/tui/owned_screen_tests.rs", 109, "Char", "'q'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE)),");
  ("src/tui/owned_screen_tests.rs", 183, "Char", "'q'", "TuiEvent::Key(KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE)),");
  ("src/tui/size_monitor_tests.rs", 43, "Char", "'x'", "KeyCode::Char('x'),");
  ("src/tui/size_monitor_tests.rs", 119, "Char", "'x'", "code: KeyCode::Char('x'),");
  ("src/tui/windows_console_tests.rs", 327, "Char", "'g'", "let open_editor = KeyEvent::new(KeyCode::Char('g'), KeyModifiers::CONTROL);");
  ("src/tui/windows_console_tests.rs", 347, "Char", "'x'", "Event::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE))");
  ("src/tui/windows_key_sequence.rs", 27, "Esc", "", "KeyCode::Esc,");
  ("src/tui/windows_key_sequence.rs", 28, "Char", "'['", "KeyCode::Char('['),");
  ("src/tui/windows_key_sequence.rs", 29, "Char", "'1'", "KeyCode::Char('1'),");
  ("src/tui/windows_key_sequence.rs", 30, "Char", "'3'", "KeyCode::Char('3'),");
  ("src/tui/windows_key_sequence.rs", 31, "Char", "';'", "KeyCode::Char(';'),");
  ("src/tui/windows_key_sequence.rs", 32, "Char", "'2'", "KeyCode::Char('2'),");
  ("src/tui/windows_key_sequence.rs", 33, "Char", "'u'", "KeyCode::Char('u'),");
  ("src/tui/windows_key_sequence.rs", 107, "Enter", "", "KeyCode::Enter,");
  ("src/tui/windows_key_sequence.rs", 116, "Esc", "", "if matches!(event, Event::Key(key) if key == KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE))");
  ("src/tui/windows_key_sequence_tests.rs", 12, "Esc", "", "KeyCode::Esc");
  ("src/tui/windows_key_sequence_tests.rs", 14, "Char", "ch", "KeyCode::Char(ch)");
  ("src/tui/windows_key_sequence_tests.rs", 31, "Enter", "", "let expected = Event::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::SHIFT));");
  ("src/tui/windows_key_sequence_tests.rs", 65, "Enter", "", "Event::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::SHIFT))");
  ("src/tui/windows_key_sequence_tests.rs", 82, "Enter", "", "KeyCode::Enter,");
  ("src/tui/windows_key_sequence_tests.rs", 105, "Enter", "", "Event::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::SHIFT))");
  ("src/tui/windows_key_sequence_tests.rs", 140, "Enter", "", "Event::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)),");
  ("src/tui/windows_key_sequence_tests.rs", 141, "Enter", "", "Event::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::SHIFT)),");
  ("src/tui/windows_key_sequence_tests.rs", 142, "Char", "'j'", "Event::Key(KeyEvent::new(KeyCode::Char('j'), KeyModifiers::CONTROL)),");
  ("src/tui/windows_key_sequence_tests.rs", 144, "Char", "'x'", "KeyCode::Char('x'),");
  ("src/tui/windows_key_sequence_tests.rs", 149, "Esc", "", "KeyCode::Esc,");
  ("src/tui/windows_key_sequence_tests.rs", 171, "Enter", "", "KeyCode::Enter,");
  ("src/tui/windows_startup_handoff_tests.rs", 59, "Enter", "", "assert_eq!(confirmation, KeyCode::Enter);");
  ("src/tui_startup_tests.rs", 238, "Char", "'h'", "KeyCode::Char('h'),");
  ("src/tui_startup_tests.rs", 239, "Char", "'e'", "KeyCode::Char('e'),");
  ("src/tui_startup_tests.rs", 240, "Char", "'l'", "KeyCode::Char('l'),");
  ("src/tui_startup_tests.rs", 241, "Char", "'l'", "KeyCode::Char('l'),");
  ("src/tui_startup_tests.rs", 242, "Char", "'o'", "KeyCode::Char('o'),");
  ("src/tui_startup_tests.rs", 254, "Up", "", "Event::Key(key) if key.code == KeyCode::Up");
  ("src/tui_startup_tests.rs", 309, "Esc", "", "Event::Key(key) if key.code == KeyCode::Esc");
  ("src/tui_startup_tests.rs", 344, "Char", "'q'", "matches!(crossterm::event::read().expect(\"read fresh transition key\"), Event::Key(key) if key.code == KeyCode::Char('q'))");
  ("src/tui_startup_tests.rs", 363, "Char", "'x'", "matches!(events.next().await, Some(TuiEvent::Key(key)) if key.code == KeyCode::Char('x'))");
  ("src/tui_startup_tests.rs", 402, "Char", "'z'", "matches!(events.next().await, Some(TuiEvent::Key(key)) if key.code == KeyCode::Char('z'))");
  ("src/tui_startup_tests.rs", 439, "Char", "'n'", "Event::Key(key) if key.code == KeyCode::Char('n')");
  ("src/ui_consts.rs", 15, "Char", "'t'", "crate::key_hint::ctrl(crossterm::event::KeyCode::Char('t')).display_label()");
  ("src/unarchive_prompt.rs", 148, "Char", "'c'", "&& matches!(key.code, KeyCode::Char('c') | KeyCode::Char('d'))");
  ("src/unarchive_prompt.rs", 148, "Char", "'d'", "&& matches!(key.code, KeyCode::Char('c') | KeyCode::Char('d'))");
  ("src/unarchive_prompt.rs", 153, "Up", "", "KeyCode::Up | KeyCode::Down | KeyCode::Char('k' | 'j') => {");
  ("src/unarchive_prompt.rs", 153, "Down", "", "KeyCode::Up | KeyCode::Down | KeyCode::Char('k' | 'j') => {");
  ("src/unarchive_prompt.rs", 153, "Char", "'k' | 'j'", "KeyCode::Up | KeyCode::Down | KeyCode::Char('k' | 'j') => {");
  ("src/unarchive_prompt.rs", 160, "Char", "'1' | 'y' | 'Y'", "KeyCode::Char('1' | 'y' | 'Y') => Some(UnarchiveChoice::Unarchive),");
  ("src/unarchive_prompt.rs", 161, "Esc", "", "KeyCode::Esc | KeyCode::Char('2' | 'n' | 'N') => Some(UnarchiveChoice::Cancel),");
  ("src/unarchive_prompt.rs", 161, "Char", "'2' | 'n' | 'N'", "KeyCode::Esc | KeyCode::Char('2' | 'n' | 'N') => Some(UnarchiveChoice::Cancel),");
  ("src/unarchive_prompt.rs", 162, "Enter", "", "KeyCode::Enter => Some(self.highlighted),");
  ("src/unarchive_prompt.rs", 199, "Enter", "", "key_hint::plain(KeyCode::Enter).into(),");
  ("src/unarchive_prompt.rs", 201, "Esc", "", "key_hint::plain(KeyCode::Esc).into(),");
  ("src/unarchive_prompt_tests.rs", 54, "Down", "", "screen.handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE)),");
  ("src/unarchive_prompt_tests.rs", 67, "Enter", "", "screen.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)),");
  ("src/unarchive_prompt_tests.rs", 78, "Esc", "", "KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE),");
  ("src/unarchive_prompt_tests.rs", 79, "Char", "'n'", "KeyEvent::new(KeyCode::Char('n'), KeyModifiers::NONE),");
  ("src/unarchive_prompt_tests.rs", 80, "Char", "'2'", "KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE),");
  ("src/unarchive_prompt_tests.rs", 86, "Char", "key", "screen.handle_key(KeyEvent::new(KeyCode::Char(key), KeyModifiers::CONTROL)),");
  ("src/unarchive_prompt_tests.rs", 92, "Enter", "", "KeyCode::Enter,");
  ("src/unarchive_prompt_tests.rs", 99, "Enter", "", "screen.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)),");
  ("src/update_prompt.rs", 149, "Char", "'c'", "&& matches!(key_event.code, KeyCode::Char('c') | KeyCode::Char('d'))");
  ("src/update_prompt.rs", 149, "Char", "'d'", "&& matches!(key_event.code, KeyCode::Char('c') | KeyCode::Char('d'))");
  ("src/update_prompt.rs", 155, "Up", "", "KeyCode::Up | KeyCode::Char('k') => self.set_highlight(self.highlighted.prev()),");
  ("src/update_prompt.rs", 155, "Char", "'k'", "KeyCode::Up | KeyCode::Char('k') => self.set_highlight(self.highlighted.prev()),");
  ("src/update_prompt.rs", 156, "Down", "", "KeyCode::Down | KeyCode::Char('j') => self.set_highlight(self.highlighted.next()),");
  ("src/update_prompt.rs", 156, "Char", "'j'", "KeyCode::Down | KeyCode::Char('j') => self.set_highlight(self.highlighted.next()),");
  ("src/update_prompt.rs", 157, "Char", "'1'", "KeyCode::Char('1') => self.select(UpdateSelection::UpdateNow),");
  ("src/update_prompt.rs", 158, "Char", "'2'", "KeyCode::Char('2') => self.select(UpdateSelection::NotNow),");
  ("src/update_prompt.rs", 159, "Char", "'3'", "KeyCode::Char('3') => self.select(UpdateSelection::DontRemind),");
  ("src/update_prompt.rs", 160, "Enter", "", "KeyCode::Enter => self.select(self.highlighted),");
  ("src/update_prompt.rs", 161, "Esc", "", "KeyCode::Esc => self.select(UpdateSelection::NotNow),");
  ("src/update_prompt.rs", 262, "Enter", "", "key_hint::plain(KeyCode::Enter).into(),");
  ("src/update_prompt.rs", 264, "Esc", "", "key_hint::plain(KeyCode::Esc).into(),");
  ("src/update_prompt.rs", 315, "Enter", "", "screen.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/update_prompt.rs", 323, "Down", "", "screen.handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/update_prompt.rs", 324, "Enter", "", "screen.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/update_prompt.rs", 332, "Down", "", "screen.handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/update_prompt.rs", 333, "Down", "", "screen.handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/update_prompt.rs", 334, "Enter", "", "screen.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));");
  ("src/update_prompt.rs", 342, "Char", "'c'", "screen.handle_key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));");
  ("src/update_prompt.rs", 350, "Up", "", "screen.handle_key(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/update_prompt.rs", 352, "Down", "", "screen.handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));");
  ("src/update_prompt.rs", 360, "Up", "", "screen.handle_key(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));");
  ("src/update_prompt.rs", 372, "Esc", "", "screen.handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));");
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

(* Production deviations fixed this round, both in
   Codex_sleep_blossom_tooltip against tooltips.rs.
   parse_raw_tips trimmed each raw tip line with OCaml
   String.trim (ASCII whitespace only) where the
   TOOLTIPS lazy static (line 32) maps str::trim
   (Unicode White_Space, via
   Codex_markdown_table_render.trim_whitespace) before
   dropping empty and comment lines, so an NBSP-only
   line survived as a tip and an NBSP-prefixed comment
   was kept.  announcement_from_raw likewise trimmed
   content with String.trim where AnnouncementTip::
   from_raw (line 311) uses str::trim, so an NBSP-only
   announcement was accepted and Unicode padding
   survived in the stored content.  Negative probes
   below pin each, including an NBSP-padded real tip
   and announcement keeping only their text. *)
let tooltip_trim_pin =
  let module T = Codex_sleep_blossom_tooltip in
  let nbsp = "\194\160" in
  let ideo = "\227\128\128" in
  let announce content =
    T.announcement_from_raw ~content ~dates_ok:true
      ~regex_ok:true ~plans_have_unknown:false
      ~oses_have_unknown:false ~target_app:None
      ~from_date:None ~to_date:None ~version_matches:true
      ~target_plan_types:None ~target_oses:None
  in
  T.parse_raw_tips
    (nbsp ^ "\n" ^ nbsp ^ "# comment\n" ^ ideo
   ^ "real tip" ^ nbsp ^ "\n  plain  \n")
  = [ "real tip"; "plain" ]
  && announce nbsp = None
  && announce ideo = None
  && (match announce (nbsp ^ "hello" ^ ideo) with
      | Some tip -> tip.T.content = "hello"
      | None -> false)

let key_code_transcript_select_mode_update_prompt_pin =
  List.length embodied_entries = 416
  && count_variant "Char" = 175
  && count_variant "Enter" = 58
  && count_variant "Esc" = 33
  && count_variant "Down" = 30
  && count_variant "Right" = 26
  && count_variant "Up" = 22
  && count_variant "Tab" = 19
  && count_variant "Left" = 17
  && count_variant "BackTab" = 11
  && count_variant "F" = 11
  && count_variant "End" = 4
  && count_variant "PageDown" = 4
  && count_variant "Home" = 3
  && count_variant "PageUp" = 3
  && List.length distinct_files = 19
  && (match embodied_entries with
      | (path, line, variant, arg, _) :: _ ->
          path = "src/transcript_view/select_mode_tests.rs"
          && line = 482 && variant = "Char" && arg = "'y'"
      | [] -> false)
  && (match List.nth embodied_entries 415 with
      | path, line, variant, arg, _ ->
          path = "src/update_prompt.rs" && line = 372
          && variant = "Esc" && arg = ""
      | exception _ -> false)
  && count_category K.Character_key = 175
  && count_category K.Confirm_key = 58
  && count_category K.Cancel_key = 33
  && count_category K.Navigation_key = 109
  && count_category K.Editing_key = 0
  && count_category K.Focus_key = 30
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
  && tooltip_trim_pin
