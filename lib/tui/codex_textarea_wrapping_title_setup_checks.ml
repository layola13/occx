(* Textarea wrapping and terminal-title setup checks: body transcription.
   Upstream: src/bottom_pane/textarea/wrapping_tests.rs, src/bottom_pane/title_setup.rs
   at 52baeae (30 declarations), as ordered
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

(* ---- src/bottom_pane/textarea/wrapping_tests.rs ---- *)

(* src/bottom_pane/textarea/wrapping_tests.rs:26 *)
let vertical_navigation_preserves_destination_tab_columns () =
  scenario
    [ Setup "let mut t = TextArea::new();";
      Act "t.insert_str(\"a\\tb\\nxyz\");";
      Setup "let area = Rect::new(0, 0, 8, 2);";
      Act "t.set_cursor( 5);";
      Setup "let _ = t.desired_height(area.width);";
      Act "t.move_cursor_up();";
      Check "assert_eq!((t.cursor(), t.cursor_pos(area)), (1, Some((1, 0))));";
      Act "t.move_cursor_down();";
      Check "assert_eq!((t.cursor(), t.cursor_pos(area)), (5, Some((1, 1))));" ]

(* src/bottom_pane/textarea/wrapping_tests.rs:39 *)
let mandatory_breaks_keep_distinct_cursor_positions () =
  scenario
    [ Setup "let area = Rect::new(0, 0, 4, 3);";
      Check "for separator in [\"\\u{b}\", \"\\u{c}\", \"\\u{85}\", \
      \"\\u{2028}\", \"\\u{2029}\", \"\\r\"] { let text = \
      format!(\"abad{separator}next\"); let rows = wrapped_rows(&text, \
      area.width); assert_eq!(rows, [\"abad\", \
      &format!(\"{separator}nex\"), \"t\"]); let mut t = ..." ]

(* src/bottom_pane/textarea/wrapping_tests.rs:80 *)
let visible_prefix_bounds_long_hanging_runs_without_splitting_graphemes () =
  scenario
    [ Setup "let width = 80;";
      Setup "let count = MAX_USER_INPUT_TEXT_CHARS - 2;";
      Setup "let area = Rect::new(0, 0, width, 2);";
      Check "for separator in [\" \", \"\\t\", \"\\u{2003}\", \"\\u{3000}\"] { \
      let text = format!(\"a{}x\", separator.repeat(count)); assert_eq!( \
      visible_prefix(&text, width), format!(\"a{}\", \
      separator.repeat(usize::from(width))) ); let mut t = \
      TextArea::new(); t. ..." ]

(* src/bottom_pane/textarea/wrapping_tests.rs:103 *)
let preserves_textwrap_word_boundaries () =
  scenario
    [ Check "for (text, width, expected_rows) in [ (\"a foo-barbaz\", 10, [\"a \
      foo-\", \"barbaz\"]), (\"a foo-barbazqux\", 10, [\"a foo-\", \
      \"barbazqux\"]), (\"a café-barbaz\", 10, [\"a café-\", \
      \"barbaz\"]), (\"a foo/barbaz\", 10, [\"a foo/\", \"barbaz\"]), \
      (\"a foo—barbaz\" ..." ]

(* src/bottom_pane/textarea/wrapping_tests.rs:125 *)
let breakable_unicode_spaces_hang_before_following_words () =
  scenario
    [ Check "for (text, expected_rows) in [ (\"abad abcde\", [\"abad \", \
      \"abcd\", \"e\"]), (\"abad\\u{2003}abcde\", [\"abad\\u{2003}\", \
      \"abcd\", \"e\"]), ( \"abad\\u{2003}\\u{2003}abcde\", \
      [\"abad\\u{2003}\\u{2003}\", \"abcd\", \"e\"], ), \
      (\"abad\\u{3000}abcde\", [\"abad\\u{3000}\",  ..." ]

(* src/bottom_pane/textarea/wrapping_tests.rs:148 *)
let hanging_spaces_preserve_source_editing_and_visual_navigation () =
  scenario
    [ Setup "let text = \"abad next\";";
      Setup "let area = Rect::new(0, 0, 4, 3);";
      Setup "let mut t = TextArea::new();";
      Act "t.insert_str(text);";
      Check "assert_eq!(t.desired_height(area.width), 3);";
      Check "assert_eq!(t.text(), text);";
      Check "for cursor in 4..=6 { t.set_cursor(cursor); \
      assert_eq!(t.cursor_pos(area), Some((0, 1))); } \
      t.move_cursor_left();";
      Check "assert_eq!(t.cursor(), 5);";
      Act "t.move_cursor_up();";
      Check "assert_eq!(t.cursor(), 0);";
      Act "t.move_cursor_down();";
      Check "assert_eq!(t.cursor(), 6);";
      Act "t.delete_backward( 1);";
      Check "assert_eq!(t.text(), \"abad next\");";
      Check "assert_eq!(t.cursor_pos(area), Some((0, 1)));";
      Act "t.delete_backward( 1);";
      Check "assert_eq!(t.text(), \"abadnext\");";
      Check "assert_eq!(t.cursor_pos(area), Some((0, 1)));" ]

(* src/bottom_pane/textarea/wrapping_tests.rs:175 *)
let hanging_tabs_keep_cursor_scrolling_and_navigation_aligned () =
  scenario
    [ Setup "let text = \"abc\\t a\";";
      Setup "let area = Rect::new(0, 0, 4, 2);";
      Setup "let mut t = TextArea::new();";
      Act "t.insert_str(text);";
      Setup "let cursors = (0..=text.len()) .map(|pos| { t.set_cursor(pos); \
      t.cursor_pos(area) }) .collect::<Vec<_>>();";
      Check "assert_eq!( cursors, [(0, 0), (1, 0), (2, 0), (3, 0), (0, 1), (0, \
      1), (1, 1)].map(Some) );";
      Act "t.set_cursor( 4);";
      Setup "let mut state = TextAreaState::default();";
      Setup "let mut terminal = Terminal::new(TestBackend::new(area.width, \
      1)).unwrap();";
      Act "terminal .draw(|frame| { StatefulWidgetRef::render_ref(&(&t), \
      frame.area(), frame.buffer_mut(), &mut state); }) .unwrap();";
      Setup "let scrolled_cursor = \
      t.cursor_pos_with_state(terminal.backend().buffer().area, state);";
      Check "assert_eq!((state.scroll, scrolled_cursor), (1, Some((0, 0))));";
      Check "insta::assert_snapshot!( \"hanging_tab_cursor_and_scroll\", \
      format!( \"cursors: {cursors:?}\\nscroll: {}\\ncursor: \
      {scrolled_cursor:?}\\n{}\", state.scroll, terminal.backend() ) );";
      Act "t.move_cursor_up();";
      Check "assert_eq!((t.cursor(), t.cursor_pos(area)), (0, Some((0, 0))));";
      Act "t.move_cursor_down();";
      Check "assert_eq!((t.cursor(), t.cursor_pos(area)), (5, Some((0, 1))));";
      Check "assert_eq!(t.text(), text);" ]

(* src/bottom_pane/textarea/wrapping_tests.rs:218 *)
let vertical_navigation_clamps_saved_column_after_resize () =
  scenario
    [ Setup "let text = \"abcdefghij\\nabcd xyz\";";
      Setup "let mut t = TextArea::new();";
      Act "t.insert_str(text);";
      Setup "let mut cursors = Vec::new();";
      Check "let mut record = |t: &TextArea, label: &str, width: u16, \
      expected| { let area = Rect::new(0, 0, width, \
      t.desired_height(width)); let cursor = (t.cursor(), \
      t.cursor_pos(area)); assert_eq!(cursor, expected, \"{label}\"); \
      cursors.push(format! ...";
      Setup "let _ = t.desired_height( 10);";
      Act "t.move_cursor_up();";
      Act "record(&t, \"up at width 10\", 10, (10, Some((0, 1))));";
      Act "record( &t, \"resize to width 4\", 4, (10, Some((2, 2))), );";
      Act "t.move_cursor_down();";
      Act "record(&t, \"down to abcd\", 4, (14, Some((3, 3))));";
      Act "t.move_cursor_down();";
      Act "record(&t, \"down to xyz\", 4, (20, Some((3, 4))));";
      Act "t.move_cursor_up();";
      Act "record(&t, \"up to abcd\", 4, (14, Some((3, 3))));";
      Act "t.move_cursor_up();";
      Act "record(&t, \"up to ij\", 4, (10, Some((2, 2))));";
      Setup "let _ = t.desired_height( 10);";
      Act "t.move_cursor_down();";
      Act "record( &t, \"restore width 10\", 10, (20, Some((9, 2))), );";
      Check "assert_eq!(t.text(), text);";
      Setup "let layouts = [4, 10].map(|width| { let mut terminal = \
      Terminal::new(TestBackend::new(width, \
      t.desired_height(width))).unwrap(); terminal .draw(|frame| { \
      WidgetRef::render_ref(&(&t), frame.area(), frame.buffer_mut()); }) \
      .unwrap(); forma ...";
      Check "insta::assert_snapshot!( \"vertical_navigation_after_resize\", \
      format!(\"{}\\n\\n{}\", cursors.join(\"\\n\"), \
      layouts.join(\"\\n\")) );" ]

(* src/bottom_pane/textarea/wrapping_tests.rs:273 *)
let typing_after_eol_spaces_reflows_without_changing_text () =
  scenario
    [ Setup "let area = Rect::new(0, 0, 4, 2);";
      Setup "let mut t = TextArea::new();";
      Setup "let mut terminal = Terminal::new(TestBackend::new(area.width, \
      area.height)).unwrap();";
      Setup "let mut snapshots = Vec::new();";
      Check "for (label, input, expected_cursor) in [ (\"full line\", \
      \"abad\", (0, 1)), (\"trailing spaces\", \" \", (3, 1)), \
      (\"following word\", \"x\", (1, 1)), (\"delete following word\", \
      \"\", (3, 1)), ] { if input.is_empty() { t.delete_backward( 1); } \
      else { t ...";
      Check "insta::assert_snapshot!(\"typing_after_eol_spaces\", \
      snapshots.join(\"\\n\\n\"));" ]

(* src/bottom_pane/textarea/wrapping_tests.rs:306 *)
let explicit_indentation_and_trailing_spaces_do_not_hang () =
  scenario
    [ Check "for (text, expected_rows) in [ (\"abad\\n a\", vec![\"abad\", \
      \"\", \" a\"]), (\"abad \\n a\", vec![\"abad\", \" \", \" a\"]), \
      (\" a\", vec![\" \", \"a\"]), (\"abad \", vec![\"abad\", \" \"]), \
      (\"abad\\u{2003}\", vec![\"abad\", \"\\u{2003}\"]), \
      (\"abad\\u{3000}\\n a\", vec![\"aba ..." ]

(* src/bottom_pane/textarea/wrapping_tests.rs:324 *)
let nonbreaking_spaces_never_hang () =
  scenario
    [ Check "for space in ['\\u{a0}', '\\u{2007}', '\\u{202f}'] { let text = \
      format!(\"abcd{space} x\"); let last = format!(\"{space} x\"); \
      assert_eq!(wrapped_rows(&text, 4), [\"abcd\", last.as_str()]); }" ]

(* src/bottom_pane/textarea/wrapping_tests.rs:333 *)
let prose_wraps_like_the_queued_input_preview () =
  scenario
    [ Check "for text in [ \"new access tokens\", \"aaaa next\", \"a \
      foo-barbaz\", \"some ordinary prose\", ] { for width in 3..=16 { \
      let composer = wrapped_rows(text, width) .into_iter() .map(|row| \
      row.trim_end_matches(' ')) .filter(|row| !row.is_empty()) . ..." ]

(* src/bottom_pane/textarea/wrapping_tests.rs:357 *)
let wraps_maximum_length_unbroken_word_in_one_pass () =
  scenario
    [ Setup "let text = \"x\".repeat(MAX_USER_INPUT_TEXT_CHARS);";
      Setup "let width = 80;";
      Setup "let ranges = wrapped_lines(&text, width, AmbiguousWidth::Narrow);";
      Check "assert_eq!( ranges.len(), \
      MAX_USER_INPUT_TEXT_CHARS.div_ceil(usize::from(width)) );";
      Check "assert_eq!(ranges.first(), Some(&(0..usize::from(width) + 1)));";
      Check "assert_eq!( ranges.last().map(|range| range.end), \
      Some(MAX_USER_INPUT_TEXT_CHARS + 1) );" ]

(* src/bottom_pane/textarea/wrapping_tests.rs:374 *)
let ascii_wrapped_rows_fit_and_preserve_cursor_positions () =
  scenario
    [ Check "for len in 0_u32..=7 { for mut encoded in 0..4_usize.pow(len) { \
      let mut text = String::with_capacity(len as usize); for _ in \
      0..len { text.push([' ', 'a', 'b', '-'][encoded % 4]); encoded /= \
      4; } for width in 1_u16..=5 { let mut t = Text ..." ]

(* src/bottom_pane/textarea/wrapping_tests.rs:420 *)
let ambiguous_width_tracks_each_frame_and_the_edited_draft () =
  scenario
    [ Act "use ratatui::buffer::Buffer;";
      Act "use ratatui::buffer::CellWidth;";
      Setup "let mut snapshots = Vec::new();";
      Check "for (mode, step) in [(AmbiguousWidth::Narrow, 1), \
      (AmbiguousWidth::Wide, 2)] { let mut editor = \
      TextArea::with_keymap(crate::keymap::RuntimeKeymap::defaults(), \
      mode); let area = Rect::new(0, 0, 9, 1); let mut previous = \
      Buffer::empty(are ..." ]

(* src/bottom_pane/textarea/wrapping_tests.rs:467 *)
let masked_rows_follow_measured_cursor_and_wrap_within_the_viewport () =
  scenario
    [ Setup "let mut snapshots = Vec::new();";
      Check "for mode in [AmbiguousWidth::Narrow, AmbiguousWidth::Wide] { for \
      (text, width) in [(\"①②③\", 7), (\"①②③A界\", 6), (\"①②③A界\", 1)] { \
      let mut editor = \
      TextArea::with_keymap(crate::keymap::RuntimeKeymap::defaults(), \
      mode); editor.insert_str(text); ..." ]

(* src/bottom_pane/textarea/wrapping_tests.rs:493 *)
let hanging_wide_space_does_not_hide_the_next_widget () =
  scenario
    [ Act "use ratatui::buffer::Buffer;";
      Act "use ratatui::buffer::CellWidth;";
      Act "use ratatui::style::Color;";
      Act "use ratatui::style::Style;";
      Setup "let mut editor = TextArea::with_keymap( \
      crate::keymap::RuntimeKeymap::defaults(), AmbiguousWidth::Wide, );";
      Act "editor.insert_str(\"①\\u{3000}x\");";
      Setup "let outer = Rect::new(0, 0, 4, 2);";
      Setup "let before = Buffer::empty(outer);";
      Setup "let mut frame = before.clone();";
      Act "frame[(3, 0)].set_symbol(\"X\");";
      Act "editor.render_ref_styled_with_highlights( Rect::new(0, 0, 3, 2), \
      &mut frame, &mut TextAreaState::default(), \
      Style::default().bg(Color::Blue), &[], );";
      Check "assert_eq!(frame[(2, 0)].symbol(), \" \");";
      Check "assert_eq!(frame[(2, 0)].cell_width(), 1);";
      Check "assert_eq!(frame[(2, 0)].bg, Color::Blue);";
      Check "assert!( before .diff_iter(&frame) .any(|(x, y, cell)| (x, y, \
      cell.symbol()) == (3, 0, \"X\")) );";
      Check "assert_eq!(editor.text(), \"①\\u{3000}x\");" ]

(* src/bottom_pane/textarea/wrapping_tests.rs:527 *)
let measured_draft_uses_original_word_breaks () =
  scenario
    [ Setup "let mut rendered = Vec::new();";
      Check "for text in [\"abc café\", \"café-bar\"] { let rows = \
      wrapped_lines(text, 8, AmbiguousWidth::Wide); rendered.push( \
      rows.iter() .map(|row| text[row.start..row.end - 1].trim_end()) \
      .collect::<Vec<_>>() .join(\"\\n\"), ); assert_eq!(wrapped_rows(t \
      ..." ]

(* ---- src/bottom_pane/title_setup.rs ---- *)

(* src/bottom_pane/title_setup.rs:313 *)
let renders_title_setup_popup () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let selected = [ \"project-name\".to_string(), \
      \"activity\".to_string(), \"run-state\".to_string(), \
      \"thread-title\".to_string(), ];";
      Setup "let view = terminal_title_setup( Some(&selected), \
      StatusSurfacePreviewData::default(), tx, \
      crate::keymap::RuntimeKeymap::default_list(), );";
      Check "assert!(view.accepts_input_when_disconnected());";
      Check "assert_snapshot!( \"terminal_title_setup_basic\", \
      render_lines(&view, 84) );" ]

(* src/bottom_pane/title_setup.rs:336 *)
let parse_terminal_title_items_preserves_order () =
  scenario
    [ Setup "let items = parse_terminal_title_items( [\"project-name\", \
      \"activity\", \"run-state\", \"thread-title\"].into_iter(), );";
      Check "assert_eq!( items, Some(vec![ TerminalTitleItem::Project, \
      TerminalTitleItem::Spinner, TerminalTitleItem::Status, \
      TerminalTitleItem::Thread, ]) );" ]

(* src/bottom_pane/title_setup.rs:352 *)
let parse_terminal_title_items_rejects_invalid_ids () =
  scenario
    [ Setup "let items = parse_terminal_title_items([\"project\", \
      \"not-a-title-item\"].into_iter());";
      Check "assert_eq!(items, None);" ]

(* src/bottom_pane/title_setup.rs:358 *)
let activity_is_canonical_and_accepts_spinner_legacy_id () =
  scenario
    [ Check "assert_eq!(TerminalTitleItem::Spinner.to_string(), \"activity\");";
      Check "assert_eq!( \"activity\".parse::<TerminalTitleItem>(), \
      Ok(TerminalTitleItem::Spinner) );";
      Check "assert_eq!( \"spinner\".parse::<TerminalTitleItem>(), \
      Ok(TerminalTitleItem::Spinner) );" ]

(* src/bottom_pane/title_setup.rs:371 *)
let project_name_is_canonical_and_accepts_project_legacy_id () =
  scenario
    [ Check "assert_eq!(TerminalTitleItem::Project.to_string(), \
      \"project-name\");";
      Check "assert_eq!( \"project-name\".parse::<TerminalTitleItem>(), \
      Ok(TerminalTitleItem::Project) );";
      Check "assert_eq!( \"project\".parse::<TerminalTitleItem>(), \
      Ok(TerminalTitleItem::Project) );" ]

(* src/bottom_pane/title_setup.rs:384 *)
let thread_title_is_canonical_and_accepts_thread_legacy_id () =
  scenario
    [ Check "assert_eq!(TerminalTitleItem::Thread.to_string(), \
      \"thread-title\");";
      Check "assert_eq!( \"thread-title\".parse::<TerminalTitleItem>(), \
      Ok(TerminalTitleItem::Thread) );";
      Check "assert_eq!( \"thread\".parse::<TerminalTitleItem>(), \
      Ok(TerminalTitleItem::Thread) );" ]

(* src/bottom_pane/title_setup.rs:397 *)
let model_is_canonical_and_accepts_model_name_legacy_id () =
  scenario
    [ Check "assert_eq!(TerminalTitleItem::Model.to_string(), \"model\");";
      Check "assert_eq!( \"model\".parse::<TerminalTitleItem>(), \
      Ok(TerminalTitleItem::Model) );";
      Check "assert_eq!( \"model-name\".parse::<TerminalTitleItem>(), \
      Ok(TerminalTitleItem::Model) );" ]

(* src/bottom_pane/title_setup.rs:410 *)
let run_state_is_canonical_and_accepts_status_legacy_id () =
  scenario
    [ Check "assert_eq!(TerminalTitleItem::Status.to_string(), \"run-state\");";
      Check "assert_eq!( \"run-state\".parse::<TerminalTitleItem>(), \
      Ok(TerminalTitleItem::Status) );";
      Check "assert_eq!( \"status\".parse::<TerminalTitleItem>(), \
      Ok(TerminalTitleItem::Status) );" ]

(* src/bottom_pane/title_setup.rs:423 *)
let model_with_reasoning_has_distinct_id () =
  scenario
    [ Check "assert_eq!( TerminalTitleItem::ModelWithReasoning.to_string(), \
      \"model-with-reasoning\" );";
      Check "assert_eq!( \
      \"model-with-reasoning\".parse::<TerminalTitleItem>(), \
      Ok(TerminalTitleItem::ModelWithReasoning) );" ]

(* src/bottom_pane/title_setup.rs:435 *)
let reasoning_is_selectable_id () =
  scenario
    [ Check "assert_eq!(TerminalTitleItem::Reasoning.to_string(), \
      \"reasoning\");";
      Check "assert_eq!( \"reasoning\".parse::<TerminalTitleItem>(), \
      Ok(TerminalTitleItem::Reasoning) );" ]

(* src/bottom_pane/title_setup.rs:444 *)
let thread_usage_items_are_independently_selectable () =
  scenario
    [ Check "assert_eq!( parse_terminal_title_items([\"thread-credits\", \
      \"estimated-thread-cost\"].into_iter()), Some(vec![ \
      TerminalTitleItem::ThreadCredits, \
      TerminalTitleItem::EstimatedThreadCost, ]) );" ]

(* src/bottom_pane/title_setup.rs:455 *)
let parse_terminal_title_items_accepts_kebab_case_variants () =
  scenario
    [ Setup "let items = parse_terminal_title_items( [ \"app-name\", \
      \"context-remaining\", \"context-used\", \"five-hour-limit\", \
      \"git-branch\", \"activity\", \"current-dir\", \"project-name\", \
      \"model\", \"model-with-reasoning\", \"reasoning\", \
      \"weekly-limit\", \"codex-v ...";
      Check "assert_eq!( items, Some(vec![ TerminalTitleItem::AppName, \
      TerminalTitleItem::ContextRemaining, \
      TerminalTitleItem::ContextUsed, TerminalTitleItem::FiveHourLimit, \
      TerminalTitleItem::GitBranch, TerminalTitleItem::Spinner, \
      TerminalTitleItem: ..." ]

let all_scenarios =
  [ vertical_navigation_preserves_destination_tab_columns ();
    mandatory_breaks_keep_distinct_cursor_positions ();
    visible_prefix_bounds_long_hanging_runs_without_splitting_graphemes ();
    preserves_textwrap_word_boundaries ();
    breakable_unicode_spaces_hang_before_following_words ();
    hanging_spaces_preserve_source_editing_and_visual_navigation ();
    hanging_tabs_keep_cursor_scrolling_and_navigation_aligned ();
    vertical_navigation_clamps_saved_column_after_resize ();
    typing_after_eol_spaces_reflows_without_changing_text ();
    explicit_indentation_and_trailing_spaces_do_not_hang ();
    nonbreaking_spaces_never_hang ();
    prose_wraps_like_the_queued_input_preview ();
    wraps_maximum_length_unbroken_word_in_one_pass ();
    ascii_wrapped_rows_fit_and_preserve_cursor_positions ();
    ambiguous_width_tracks_each_frame_and_the_edited_draft ();
    masked_rows_follow_measured_cursor_and_wrap_within_the_viewport ();
    hanging_wide_space_does_not_hide_the_next_widget ();
    measured_draft_uses_original_word_breaks ();
    renders_title_setup_popup ();
    parse_terminal_title_items_preserves_order ();
    parse_terminal_title_items_rejects_invalid_ids ();
    activity_is_canonical_and_accepts_spinner_legacy_id ();
    project_name_is_canonical_and_accepts_project_legacy_id ();
    thread_title_is_canonical_and_accepts_thread_legacy_id ();
    model_is_canonical_and_accepts_model_name_legacy_id ();
    run_state_is_canonical_and_accepts_status_legacy_id ();
    model_with_reasoning_has_distinct_id ();
    reasoning_is_selectable_id ();
    thread_usage_items_are_independently_selectable ();
    parse_terminal_title_items_accepts_kebab_case_variants () ]

(* ---- executable semantic pins ---- *)
(* Wrapping visual lines plus terminal-title item
   parsing (title_setup.rs): canonical + legacy ids,
   order preserved, invalid id rejects all. *)
let textarea_wrapping_title_pin =
  let module T = Codex_textarea in
  let lines = T.visual_lines (T.of_text "hello world") ~width:5 in
  let parsed =
    Codex_statusline.parse_terminal_title_items
      [ "project-name"; "spinner"; "status"; "thread" ]
  in
  let variants =
    Option.map
      (List.map (fun i -> i.Codex_statusline.variant))
      parsed
  in
  List.length lines >= 2
  && variants = Some [ "Project"; "Spinner"; "Status"; "Thread" ]
  && Codex_statusline.parse_terminal_title_items
       [ "project"; "not-a-title-item" ]
     = None
  && List.length Codex_statusline.title_items = 25
