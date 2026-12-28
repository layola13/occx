(* Textarea image-target, hyperlink, mouse and single-line checks: body transcription.
   Upstream: src/bottom_pane/textarea/editing_tests.rs, src/bottom_pane/textarea/hyperlinks_tests.rs, src/bottom_pane/textarea/mouse_tests.rs, src/bottom_pane/textarea/single_line_tests.rs
   at 52baeae (29 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: inputs, keys, widths,
   snapshot names and asserted text/styles follow
   upstream; executable semantic pins for the
   pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty
   shapes registered only, no replacement. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/bottom_pane/textarea/editing_tests.rs ---- *)

(* src/bottom_pane/textarea/editing_tests.rs:9 *)
let editing_through_an_image_target_cancels_its_reservation () =
  scenario
    [ Setup "let cancel = CancellationToken::new();";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(\"before\");";
      Act "textarea.set_cursor( 3);";
      Act "textarea.reserve_image_paste(cancel.clone());";
      Act "textarea.replace_range(1..4, \"changed\");";
      Check "assert!(cancel.is_cancelled());";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(\"/pl\");";
      Act "textarea.reserve_image_paste(CancellationToken::new());";
      Act "textarea.insert_str(\"an \");";
      Act "textarea.add_element_range(0..5).unwrap();";
      Check "assert_eq!(textarea.pending_image_target(), None);";
      Check "assert_eq!(textarea.text(), \"/plan \");" ]

(* src/bottom_pane/textarea/editing_tests.rs:29 *)
let target_replaces_forward_and_backward_selections_after_image_delivery () =
  scenario
    [ Check "for (anchor, cursor, expected, prefix) in [(1, 4, \"a界[img]ef\", \
      \"a\"), (4, 1, \"a[img]界ef\", \"a[img]\")] { let mut textarea = \
      TextArea::new(); textarea.insert_str(\"abcdef\"); \
      textarea.set_cursor(usize::from(cursor)); \
      textarea.reserve_image_pas ..." ]

(* src/bottom_pane/textarea/editing_tests.rs:73 *)
let target_element_insertion_preserves_adjacent_elements () =
  scenario
    [ Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(\"before \");";
      Act "textarea.insert_element(\"[old]\");";
      Act "textarea.insert_str(\" after\");";
      Act "textarea.set_cursor(\"before \".len());";
      Setup "let target = textarea.edit_target();";
      Act "textarea.insert_element_at_target(target, \"[new]\");";
      Check "assert_eq!( ( textarea.text(), textarea.cursor(), \
      textarea.element_payloads() ), ( \"before [new][old] after\", \
      \"before [new]\".len(), vec![\"[new]\".to_string(), \
      \"[old]\".to_string()] ), );" ]

(* src/bottom_pane/textarea/editing_tests.rs:96 *)
let target_text_preserves_vim_replace_and_backspace_recovery () =
  scenario
    [ Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(\"abc\");";
      Act "textarea.set_cursor( 0);";
      Act "textarea.set_vim_enabled( true);";
      Act "textarea.input(KeyCode::Char('R').into());";
      Setup "let target = textarea.edit_target();";
      Act "textarea.insert_str_at_target(target, \"界\");";
      Check "assert_eq!((textarea.text(), textarea.cursor()), (\"界bc\", \
      \"界\".len()));";
      Act "textarea.input(KeyCode::Backspace.into());";
      Check "assert_eq!((textarea.text(), textarea.cursor()), (\"abc\", 0));" ]

(* ---- src/bottom_pane/textarea/hyperlinks_tests.rs ---- *)

(* src/bottom_pane/textarea/hyperlinks_tests.rs:18 *)
let linkedCell_decl = "type LinkedCell = (u16, u16, String, String);"

(* src/bottom_pane/textarea/hyperlinks_tests.rs:20 *)
let linked_cells () =
  scenario
    [ Act "buf.area .positions() .filter_map(|position| { let symbol = \
      buf[position].symbol(); let (destination, _) = \
      symbol.strip_prefix(\"\\x1b]8;;\")?.split_once('\\x07')?; Some(( \
      position.x, position.y, strip_osc8(symbol), \
      destination.to_string(),  ..." ]

(* src/bottom_pane/textarea/hyperlinks_tests.rs:46 *)
let linked_text () =
  scenario
    [ Act "cells.iter().map(|(_, _, text, _)| text.as_str()).collect()" ]

(* src/bottom_pane/textarea/hyperlinks_tests.rs:50 *)
let hyperlink_snapshot () =
  scenario
    [ Setup "let mut snapshot = (0..buf.area.height) .map(|row| { let text = \
      (0..buf.area.width) .map(|column| strip_osc8(buf[(column, \
      row)].symbol())) .collect::<String>(); format!(\"|{text}|\\n\") }) \
      .collect::<String>();";
      Setup "let linked = linked_cells(buf);";
      Act "snapshot.push_str(\"Hyperlinks:\\n\");";
      Act "if linked.is_empty() { snapshot.push_str(\" none\\n\"); } for cells \
      in linked.chunk_by(|left, right| { left.1 == right.1 && left.3 == \
      right.3 && usize::from(left.0) + display_width(&left.2) == \
      usize::from(right.0) }) { let (column, row, _,  ..." ]

(* src/bottom_pane/textarea/hyperlinks_tests.rs:79 *)
let assert_destination () =
  scenario
    [ Setup "let linked = linked_cells(buf);";
      Check "assert!(!linked.is_empty());";
      Check "assert!(linked.iter().all(|(_, _, _, target)| target == \
      destination));";
      Act "linked" ]

(* src/bottom_pane/textarea/hyperlinks_tests.rs:87 *)
let wrapped_url_fragments_keep_the_complete_destination () =
  scenario
    [ Setup "let url = \"https://github.com/openai/codex/pull/20252\";";
      Setup "let (_, _, buf) = render( &format!(\"Fix CI on {url}\"), 26, 5, \
      );";
      Setup "let area = buf.area;";
      Check "let linked = assert_destination(&buf, url);";
      Check "assert_eq!(linked_text(&linked), url);";
      Check "assert!(linked.windows(2).any(|pair| pair[0].1 != pair[1].1));";
      Check "assert!(!buf[(0, 0)].symbol().contains(\"\\x1b]8;;\"));";
      Setup "let visible = (0..area.height) .map(|row| { (0..area.width) \
      .map(|column| strip_osc8(buf[(column, row)].symbol())) \
      .collect::<String>() .trim_end() .to_string() }) .filter(|line| \
      !line.is_empty()) .collect::<Vec<_>>() .join(\"\\n\");";
      Check "insta::assert_snapshot!(\"wrapped_textarea_url_keeps_original_appearance\", \
      visible);" ]

(* src/bottom_pane/textarea/hyperlinks_tests.rs:115 *)
let composer_wrapped_url_fragments_keep_the_complete_destination () =
  scenario
    [ Setup "let url = \"https://github.com/openai/codex/pull/20252\";";
      Setup "let (sender, _receiver) = unbounded_channel::<AppEvent>();";
      Setup "let mut composer = ChatComposer::new( true, \
      AppEventSender::new(sender), true, \"Ask Codex to do \
      anything\".to_string(), false, );";
      Act "composer.set_text_content(format!(\"Fix CI on {url}\"), Vec::new(), \
      Vec::new());";
      Setup "let area = Rect::new( 0, 0, 34, 8, );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render(area, &mut buf);";
      Check "let linked = assert_destination(&buf, url);";
      Check "assert_eq!(linked_text(&linked), url);";
      Check "assert!(linked.windows(2).any(|pair| pair[0].1 != pair[1].1));" ]

(* src/bottom_pane/textarea/hyperlinks_tests.rs:139 *)
let scrolled_url_fragments_keep_the_offscreen_destination () =
  scenario
    [ Setup "let url = \
      \"https://example.test/alpha/beta/gamma/delta/epsilon\";";
      Setup "let (_, state, buf) = render(&format!(\"لا\\n{url}\"), 16, 2);";
      Check "let visible_url = linked_text(&assert_destination(&buf, url));";
      Check "assert!(state.scroll > 0);";
      Check "assert_ne!(visible_url, url);";
      Check "assert!(url.ends_with(&visible_url));" ]

(* src/bottom_pane/textarea/hyperlinks_tests.rs:149 *)
let long_drafts_reuse_hyperlink_detection_across_cursor_redraws () =
  scenario
    [ Setup "let text = \"x\".repeat(MAX_USER_INPUT_TEXT_CHARS);";
      Setup "let (mut textarea, mut state, mut buf) = render(&text, 80, 2);";
      Setup "let area = buf.area;";
      Check "let first_cache = { let cache = textarea.wrap_cache.borrow(); let \
      hyperlinks = cache.as_ref().unwrap().hyperlinks.get().unwrap(); \
      assert!(hyperlinks.hyperlinks.is_empty()); hyperlinks as *const \
      super::HyperlinkCache };";
      Act "textarea.set_cursor(text.len() - 1);";
      Act "StatefulWidgetRef::render_ref(&(&textarea), area, &mut buf, &mut \
      state);";
      Setup "let cache = textarea.wrap_cache.borrow();";
      Setup "let second_cache = \
      cache.as_ref().unwrap().hyperlinks.get().unwrap();";
      Check "assert!(std::ptr::eq(first_cache, second_cache));" ]

(* src/bottom_pane/textarea/hyperlinks_tests.rs:170 *)
let maximum_length_urls_render_without_osc8_annotations () =
  scenario
    [ Setup "let prefix = \"https://example.test/\";";
      Setup "let text = format!( \"{prefix}{}\", \
      \"a\".repeat(MAX_USER_INPUT_TEXT_CHARS - prefix.len()) );";
      Setup "let (textarea, _, buf) = render(&text, 80, 2);";
      Check "assert_eq!(textarea.text(), text);";
      Check "assert_eq!(linked_cells(&buf), Vec::new());";
      Check "assert!(buf.content.iter().all(|cell| cell.symbol().len() == 1));";
      Check "insta::assert_snapshot!( \
      \"maximum_length_url_without_annotations\", \
      hyperlink_snapshot(&buf) );" ]

(* src/bottom_pane/textarea/hyperlinks_tests.rs:188 *)
let many_urls_render_with_the_complete_destination () =
  scenario
    [ Setup "let destination = \"https://x.io\";";
      Setup "let text = format!(\"{destination} \").repeat( 50_000);";
      Setup "let (textarea, state, buf) = render(&text, 80, 2);";
      Check "assert!(state.scroll > 0);";
      Check "assert_destination(&buf, destination);";
      Check "assert_eq!( textarea .wrap_cache .borrow() .as_ref() .unwrap() \
      .hyperlinks .get() .unwrap() .hyperlinks .len(), 50_000 );" ]

(* src/bottom_pane/textarea/hyperlinks_tests.rs:211 *)
let joined_emoji_preserve_complete_url_cell_ranges () =
  scenario
    [ Setup "let mut snapshots = Vec::new();";
      Check "for url in [\"https://example.test/path\", \
      \"https://example.test/👩‍💻/path\"] { for width in [64, 24, 16] { \
      let (_, _, buf) = render(&format!(\"👩‍💻 {url} tail\"), width, 6); \
      let linked = assert_destination(&buf, url); \
      assert_eq!(linked_text(&l ..." ]

(* src/bottom_pane/textarea/hyperlinks_tests.rs:239 *)
let unicode_whitespace_separates_url_destinations () =
  scenario
    [ Setup "let first = \"https://one.test/a\";";
      Setup "let second = \"https://two.test/b\";";
      Setup "let mut snapshots = Vec::new();";
      Check "for separator in ['\\u{2003}', '\\u{a0}', '\\u{2007}', \
      '\\u{202f}', '\\u{2028}'] { for width in [48, 20] { let (_, _, \
      buf) = render( &format!(\"{first}{separator}{second}\"), width, 4, \
      ); let linked = linked_cells(&buf); for destination in [fir ..." ]

(* src/bottom_pane/textarea/hyperlinks_tests.rs:271 *)
let hyperlink_cache_is_invalidated_when_text_changes () =
  scenario
    [ Setup "let first = \"https://one.test/before\";";
      Setup "let second = \"https://two.test/after\";";
      Setup "let (mut textarea, mut state, mut buf) = render(first, 40, 1);";
      Setup "let area = buf.area;";
      Act "textarea.set_text_clearing_elements(second);";
      Check "assert!(textarea.wrap_cache.borrow().is_none());";
      Act "buf = Buffer::empty(area);";
      Act "StatefulWidgetRef::render_ref(&(&textarea), area, &mut buf, &mut \
      state);";
      Check "assert_eq!(linked_text(&assert_destination(&buf, second)), \
      second);" ]

(* src/bottom_pane/textarea/hyperlinks_tests.rs:286 *)
let distinct_urls_respect_punctuation_wide_prefixes_and_tabs () =
  scenario
    [ Setup "let first = \"https://one.test/a\";";
      Setup "let second = \"https://two.test/b\";";
      Setup "let (_, _, buf) = render( \
      &format!(\"界\\t({first}),\\n{second}!\"), 48, 2, );";
      Setup "let linked = linked_cells(&buf);";
      Check "for (row, column, destination) in [(0, 4, first), (1, 0, second)] \
      { let cells = linked .iter() .filter(|(_, cell_row, _, _)| \
      *cell_row == row) .cloned() .collect::<Vec<_>>(); \
      assert_eq!(cells.first().map(|cell| cell.0), Some(column)); as ..." ]

(* src/bottom_pane/textarea/hyperlinks_tests.rs:308 *)
let url_hyperlinks_preserve_existing_highlight_styles () =
  scenario
    [ Setup "let url = \"https://example.test/highlight\";";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(url);";
      Setup "let area = Rect::new( 0, 0, 40, 1, );";
      Setup "let mut buf = Buffer::empty(area);";
      Setup "let mut state = TextAreaState::default();";
      Setup "let highlight = Style::default().fg(Color::Magenta);";
      Act "textarea.render_ref_styled_with_highlights( area, &mut buf, &mut \
      state, Style::default(), &[(0..url.len(), highlight)], );";
      Check "let linked = assert_destination(&buf, url);";
      Check "assert_eq!(linked.len(), url.len());";
      Check "assert!( linked .iter() .all(|(column, row, _, _)| { \
      buf[(*column, *row)].fg == Color::Magenta }) );" ]

(* src/bottom_pane/textarea/hyperlinks_tests.rs:337 *)
let masked_url_input_never_exposes_hyperlink_destinations () =
  scenario
    [ Setup "let url = \"https://example.test/secret\";";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(url);";
      Setup "let area = Rect::new( 0, 0, 40, 1, );";
      Setup "let mut buf = Buffer::empty(area);";
      Setup "let mut state = TextAreaState::default();";
      Act "textarea.render_ref_masked(area, &mut buf, &mut state, '*');";
      Check "assert_eq!(linked_cells(&buf), Vec::new());";
      Check "assert!( area.positions() .all(|position| \
      !buf[position].symbol().contains(url)) );" ]

(* ---- src/bottom_pane/textarea/mouse_tests.rs ---- *)

(* src/bottom_pane/textarea/mouse_tests.rs:30 *)
let wheel_at_edges_preserves_caret_following_or_browsing_after_resize () =
  scenario
    [ Setup "let area = Rect::new( 0, 0, 14, 4, );";
      Setup "let down = MouseEvent { kind: MouseEventKind::ScrollDown, column: \
      area.x, row: area.y, modifiers: KeyModifiers::NONE, };";
      Setup "let up = MouseEvent { kind: MouseEventKind::ScrollUp, ..down };";
      Setup "let mut t = TextArea::new();";
      Act "t.insert_str( \"line one abc\\nline two abc\\nline three ab\\nline \
      four abc\\nline five abc\\nline six abc\", );";
      Setup "let mut frames = Vec::new();";
      Check "for resized in [Rect { height: 2, ..area }, Rect { width: 7, \
      ..area }] { for browsing in [false, true] { let mut state = \
      TextAreaState::default(); render(&t, area, &mut state); if \
      browsing { assert!(t.scroll_mouse(up, &mut state)); asser ..." ]

(* src/bottom_pane/textarea/mouse_tests.rs:88 *)
let wheel_after_edit_starts_at_the_caret_and_accumulates_without_painting () =
  scenario
    [ Setup "let area = Rect::new( 0, 0, 12, 3, );";
      Setup "let up = MouseEvent { kind: MouseEventKind::ScrollUp, column: \
      area.x, row: area.y, modifiers: KeyModifiers::NONE, };";
      Setup "let mut t = TextArea::new();";
      Act "t.insert_str(\"one\\ntwo\\nthree\\nfour\\nfive\");";
      Setup "let mut state = TextAreaState::default();";
      Act "render(&t, area, &mut state);";
      Check "assert!(t.scroll_mouse(up, &mut state));";
      Act "t.insert_str(\"\\nsix\\nseven\\neight\");";
      Act "state.follow_cursor();";
      Setup "let mut painted = state;";
      Act "render(&t, area, &mut painted);";
      Check "for _ in 0..2 { assert!(t.scroll_mouse(up, &mut state)); \
      assert!(t.scroll_mouse(up, &mut painted)); } assert_eq!(render(&t, \
      area, &mut state), render(&t, area, &mut painted));" ]

(* src/bottom_pane/textarea/mouse_tests.rs:116 *)
let mouse_click_maps_wrapping_unicode_tabs_and_empty_lines () =
  scenario
    [ Setup "let area = Rect::new( 3, 2, 8, 8, );";
      Setup "let mut t = TextArea::new();";
      Setup "let text = \"ab 界e\\u{301}👩‍💻\\n\\nx\\ty\";";
      Act "t.insert_str(text);";
      Setup "let mut state = TextAreaState::default();";
      Act "render(&t, area, &mut state);";
      Check "for (pos, _) in text .grapheme_indices( true) \
      .chain(std::iter::once((text.len(), \"\"))) { t.set_cursor(pos); \
      let (x, y) = t.cursor_pos_with_state(area, state).unwrap(); \
      mouse(&mut t, state, Down(Left), x, y); assert_eq!(t.cursor(), \
      pos); ...";
      Act "t.insert_str(\"!\");";
      Check "assert_eq!(t.text(), \"ab !界e\\u{301}👩‍💻\\n\\nx\\ty\");" ]

(* src/bottom_pane/textarea/mouse_tests.rs:141 *)
let mouse_drag_highlights_and_edits_wrapped_selection () =
  scenario
    [ Setup "let area = Rect::new( 0, 1, 8, 1, );";
      Setup "let backward_word = KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::CONTROL);";
      Setup "let forward_word = KeyEvent::new(KeyCode::Delete, \
      KeyModifiers::CONTROL);";
      Setup "let kill_line = KeyEvent::new(KeyCode::Char('k'), \
      KeyModifiers::CONTROL);";
      Check "for (start, end, key, expected) in [ ((1, 1), (3, 2), \
      KeyCode::Char('X').into(), (\"hXld!\", 2)), ((3, 1), (1, 0), \
      KeyCode::Backspace.into(), (\"hld!\", 1)), ((1, 1), (3, 2), \
      KeyCode::Delete.into(), (\"hld!\", 1)), ((3, 1), (1, 0), \
      backward_wo ..." ]

(* src/bottom_pane/textarea/mouse_tests.rs:208 *)
let mouse_multiclick_preserves_the_initial_word_or_wrapped_line_when_reversing () =
  scenario
    [ Check "for (clicks, selected, backward) in [(2, \"two\", \"one two\"), \
      (3, \"one two six\\n\", \"one two six\\n\")] { let mut t = \
      TextArea::new(); t.insert_str(\"one two six\\nnext\"); let area = \
      Rect::new( 0, 0, 8, 4, ); let mut state = TextAreaState::defa ..." ]

(* src/bottom_pane/textarea/mouse_tests.rs:231 *)
let mouse_click_cancels_pending_vim_counts () =
  scenario
    [ Check "for prefix in [\"d2\", \"2\"] { let mut t = TextArea::new(); \
      t.insert_str(\"one two three\"); t.set_vim_enabled( true); let mut \
      state = TextAreaState::default(); render(&t, Rect::new(0, 0, 20, \
      1), &mut state); for ch in prefix.chars() { t.inpu ..." ]

(* ---- src/bottom_pane/textarea/single_line_tests.rs ---- *)

(* src/bottom_pane/textarea/single_line_tests.rs:5 *)
let single_line_vim_newline_commands_are_noops_and_yanks_stay_inline () =
  scenario
    [ Setup "let mut input = TextArea::new_single_line();";
      Act "input.set_vim_enabled( true);";
      Act "input.set_text_clearing_elements(\"one\\r\\ntwo\\nthree\\rfour\\n\\nfive\");";
      Check "assert_eq!(input.text(), \"one two threefour five\");";
      Act "input.set_text_clearing_elements(\"\");";
      Act "input.enter_vim_insert_mode();";
      Act "input.insert_str(\"word\");";
      Check "for event in [ KeyEvent::new(KeyCode::Char('j'), \
      KeyModifiers::CONTROL), KeyEvent::new(KeyCode::Char('m'), \
      KeyModifiers::CONTROL), KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::SHIFT), ] { input.input(event); } \
      assert_eq!(input.text(), \"wo ...";
      Act "input.input(KeyCode::Esc.into());";
      Act "input.input(KeyCode::Char('0').into());";
      Act "input.input(KeyCode::Char('.').into());";
      Check "assert_eq!(input.text(), \"wordword\");";
      Setup "let cursor = input.cursor_pos;";
      Check "for code in ['o', 'O'] { input.input(KeyCode::Char(code).into()); \
      assert_eq!( (input.text(), input.cursor_pos, \
      input.is_vim_normal_mode()), (\"wordword\", cursor, true) ); } \
      input.input(KeyCode::Char('r').into());";
      Act "input.input(KeyCode::Enter.into());";
      Check "assert_eq!((input.text(), input.cursor_pos), (\"wordword\", \
      cursor));";
      Check "for code in ['y', 'y', 'p'] { \
      input.input(KeyCode::Char(code).into()); } \
      assert_eq!(input.text(), \"wordwordwordword\");" ]

(* src/bottom_pane/textarea/single_line_tests.rs:43 *)
let single_line_paste_before_separates_yanked_lines_with_spaces () =
  scenario
    [ Setup "let mut input = TextArea::new_single_line();";
      Act "input.set_text_clearing_elements(\"abc\");";
      Act "input.set_cursor( 1);";
      Act "input.set_vim_enabled( true);";
      Check "for code in ['y', 'y', 'P'] { \
      input.input(KeyCode::Char(code).into()); } \
      insta::assert_snapshot!(input.text(), @\"abc abc\");";
      Check "assert_eq!(input.cursor_pos, 0);" ]

let all_scenarios =
  [ editing_through_an_image_target_cancels_its_reservation ();
    target_replaces_forward_and_backward_selections_after_image_delivery ();
    target_element_insertion_preserves_adjacent_elements ();
    target_text_preserves_vim_replace_and_backspace_recovery ();
    linked_cells ();
    linked_text ();
    hyperlink_snapshot ();
    assert_destination ();
    wrapped_url_fragments_keep_the_complete_destination ();
    composer_wrapped_url_fragments_keep_the_complete_destination ();
    scrolled_url_fragments_keep_the_offscreen_destination ();
    long_drafts_reuse_hyperlink_detection_across_cursor_redraws ();
    maximum_length_urls_render_without_osc8_annotations ();
    many_urls_render_with_the_complete_destination ();
    joined_emoji_preserve_complete_url_cell_ranges ();
    unicode_whitespace_separates_url_destinations ();
    hyperlink_cache_is_invalidated_when_text_changes ();
    distinct_urls_respect_punctuation_wide_prefixes_and_tabs ();
    url_hyperlinks_preserve_existing_highlight_styles ();
    masked_url_input_never_exposes_hyperlink_destinations ();
    wheel_at_edges_preserves_caret_following_or_browsing_after_resize ();
    wheel_after_edit_starts_at_the_caret_and_accumulates_without_painting ();
    mouse_click_maps_wrapping_unicode_tabs_and_empty_lines ();
    mouse_drag_highlights_and_edits_wrapped_selection ();
    mouse_multiclick_preserves_the_initial_word_or_wrapped_line_when_reversing ();
    mouse_click_cancels_pending_vim_counts ();
    single_line_vim_newline_commands_are_noops_and_yanks_stay_inline ();
    single_line_paste_before_separates_yanked_lines_with_spaces () ]

(* ---- executable semantic pins ---- *)
(* Atomic image element: insert as one element, move and
   delete across it as one unit (editing_tests). *)
let textarea_image_hyperlink_pin =
  let module T = Codex_textarea in
  let t = T.insert (T.of_text "ab") "" in
  let t = T.insert_element t T.Image_chip "[Image #1]" in
  let t = T.insert t "cd" in
  let back = T.move_left (T.move_left (T.move_left t)) in
  let deleted =
    T.delete_backward
      { t with T.cursor = 2 + String.length "[Image #1]" }
  in
  t.T.text = "ab[Image #1]cd"
  && List.length t.T.elements = 1
  && back.T.cursor = 2
  && deleted.T.text = "abcd" && deleted.T.elements = []
