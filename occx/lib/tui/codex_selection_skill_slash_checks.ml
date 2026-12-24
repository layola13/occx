(* Selection / skill / slash-command checks: body transcription.
   Upstream: bottom_pane cluster (scroll_state 2, selection_picker_tests 7, selection_popup_common 9, selection_row_links_tests 1, selection_tabs_tests 4, shortcut_overlay_tests 7, skill_popup 12, skills_toggle_view 7, slash_commands 17)
   at 52baeae (66 declarations), as ordered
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

(* ---- src/bottom_pane/scroll_state.rs ---- *)

(* src/bottom_pane/scroll_state.rs:206 *)
let wrap_navigation_and_visibility () =
  scenario
    [ Setup "let mut s = ScrollState::new();";
      Setup "let len = 10;";
      Setup "let vis = 5;";
      Act "s.clamp_selection(len);";
      Check "assert_eq!(s.selected_idx, Some(0));";
      Act "s.ensure_visible(len, vis);";
      Check "assert_eq!(s.scroll_top, 0);";
      Act "s.apply_vertical_action(ListAction::MoveUp, len, vis);";
      Check "assert_eq!(s.selected_idx, Some(len - 1));";
      Act "match s.selected_idx { Some(sel) => assert!(s.scroll_top \
      <= sel), None => panic!(\"expected Some(selected_idx) after \
      wrap\"), } s.apply_vertical_action(ListAction::MoveDown, len, \
      vis);";
      Check "assert_eq!(s.selected_idx, Some(0));";
      Check "assert_eq!(s.scroll_top, 0);" ]

(* src/bottom_pane/scroll_state.rs:229 *)
let page_and_jump_navigation_clamps () =
  scenario
    [ Setup "let mut s = ScrollState::new();";
      Setup "let len = 10;";
      Setup "let vis = 4;";
      Act "s.clamp_selection(len);";
      Act "s.apply_vertical_action(ListAction::PageDown, len, vis);";
      Check "assert_eq!(s.selected_idx, Some(4));";
      Check "assert_eq!(s.scroll_top, 1);";
      Act "s.apply_vertical_action(ListAction::PageDown, len, vis);";
      Check "assert_eq!(s.selected_idx, Some(8));";
      Check "assert_eq!(s.scroll_top, 5);";
      Act "s.apply_vertical_action(ListAction::PageDown, len, vis);";
      Check "assert_eq!(s.selected_idx, Some(9));";
      Check "assert_eq!(s.scroll_top, 6);";
      Act "s.apply_vertical_action(ListAction::PageUp, len, vis);";
      Check "assert_eq!(s.selected_idx, Some(5));";
      Check "assert_eq!(s.scroll_top, 5);";
      Act "s.apply_vertical_action(ListAction::JumpTop, len, vis);";
      Check "assert_eq!(s.selected_idx, Some(0));";
      Check "assert_eq!(s.scroll_top, 0);";
      Act "s.apply_vertical_action(ListAction::JumpBottom, len, vis);";
      Check "assert_eq!(s.selected_idx, Some(9));";
      Check "assert_eq!(s.scroll_top, 6);" ]

(* ---- src/bottom_pane/selection_picker_tests.rs ---- *)

(* src/bottom_pane/selection_picker_tests.rs:44 *)
let render_browser () =
  scenario
    [ Setup "let area = Rect::new( 0, 0, width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf);";
      Setup "let text = (0..height) .map(|y| { (0..width) .map(|x| \
      buf[(x, y)].symbol()) .collect::<String>() .trim_end() \
      .to_owned() }) .collect::<Vec<_>>() .join(\"\\n\");";
      Act "(text, buf)" ]

(* src/bottom_pane/selection_picker_tests.rs:62 *)
let shared_menu_presentation_at_wide_and_narrow_sizes () =
  scenario
    [ Setup "let keymap = crate::keymap::RuntimeKeymap::default_list();";
      Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let view = ListSelectionView::new( SelectionViewParams { \
      title: Some(\"Choose an option\".into()), subtitle: Some(\"A menu \
      with descriptions and disabled choices.\".into()), items: vec![ \
      SelectionItem { name: \"Recommended option\".into(), des ...";
      Setup "let mut snapshots = Vec::new();";
      Act "for (width, height) in [(80, 24), (40, 16)] { let (text, \
      buffer) = render_browser(&view, width, height);";
      Setup "let selected_y = text.lines().position(|line| \
      line.starts_with('›')).unwrap() as u16;";
      Check "assert_eq!( (0..width) .map(|x| buffer[(x, \
      selected_y)].bg) .collect::<Vec<_>>(), \
      vec![selection_style().bg.unwrap(); usize::from(width)] );";
      Check "assert!(text.contains(\"enter select · esc back\"));";
      Act "snapshots.push(format!(\"{width}x{height}\\n{text}\"));";
      Snapshot "} insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* src/bottom_pane/selection_picker_tests.rs:111 *)
let tiny_viewports_preserve_query_and_selection_when_enlarged () =
  scenario
    [ Setup "let mut view = browser();";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Char('2')));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Setup "let selected = view.selected_actual_idx();";
      Setup "let before = render_browser(&view, 80, 24).0;";
      Act "for (width, height) in [(0, 0), (1, 1), (4, 1), (12, 3), \
      (40, 8)] { render_browser(&view, width, height);";
      Check "assert_eq!( (view.search_query.as_str(), \
      view.selected_actual_idx()), (\"2\", selected) );";
      Act "} assert_eq!(render_browser(&view, 80, 24).0, before);" ]

(* src/bottom_pane/selection_picker_tests.rs:130 *)
let short_browser_keeps_header_tabs_search_and_footer () =
  scenario
    [ Setup "let view = browser();";
      Setup "let mut snapshots = Vec::new();";
      Act "for (width, height) in [(48, 6), (48, 7), (48, 13), (24, \
      6), (24, 7)] { let (text, _) = render_browser(&view, width, \
      height);";
      Check "assert!(text.contains(\"Keymap\"));";
      Check "assert!(text.contains(\"Common\"));";
      Check "assert!(text.contains(\"Type to search\"));";
      Check "assert!(text.contains(\"left/right group\"));";
      Check "assert!(view.rendered_item_count() > 0);";
      Act "snapshots.push(format!(\"{width}×{height}:\\n{text}\"));";
      Snapshot "} insta::assert_snapshot!(snapshots.join(\"\\n---\\n\"));" ]

(* src/bottom_pane/selection_picker_tests.rs:146 *)
let browser_page_navigation_uses_rows_that_fit () =
  scenario
    [ Setup "let mut view = browser();";
      Setup "let (_, initial_buf) = render_browser(&view, 60, 18);";
      Setup "let visible = view.rendered_item_count();";
      Check "assert!(visible < view.max_visible_rows);";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::PageDown));";
      Setup "let (text, buf) = render_browser(&view, 60, 18);";
      Snapshot "insta::assert_snapshot!(text);";
      Check "assert_eq!(view.selected_actual_idx(), Some(visible));";
      Setup "let selected_row = text .lines() .position(|line| \
      line.starts_with('›')) .expect(\"focused row\");";
      Check "assert_eq!( buf[(0, selected_row as u16)].bg, \
      selection_style().bg.unwrap() );";
      Check "assert_eq!(buf[(0, 1)].bg, initial_buf[(0, 1)].bg);" ]

(* src/bottom_pane/selection_picker_tests.rs:167 *)
let shrinking_the_browser_keeps_selection_visible_without_navigation () =
  scenario
    [ Act "for row_display in [ SelectionRowDisplay::SingleLine, \
      SelectionRowDisplay::Wrapped, ] { let mut view = browser();";
      Act "view.row_display = row_display;";
      Act "view.state.selected_idx = Some(7);";
      Act "view.state.scroll_top = 0;";
      Act "render_browser(&view, 60, 24);";
      Setup "let initial_count = view.rendered_item_count();";
      Check "assert!(initial_count >= 8);";
      Setup "let (text, _) = render_browser(&view, 60, 13);";
      Check "assert!(view.rendered_item_count() < initial_count);";
      Check "assert_eq!(view.selected_actual_idx(), Some(7));";
      Setup "let focused = text .lines() .find(|line| \
      line.starts_with('›')) .expect(\"focused row\");";
      Check "assert!(focused.contains(\"Action 07\"), \"{text}\");";
      Act "}" ]

(* src/bottom_pane/selection_picker_tests.rs:192 *)
let overflow_arrows_follow_the_painted_picker_surface () =
  scenario
    [ Act "for (fg, bg) in [ ((32, 32, 32), (255, 255, 255)), ((240, \
      240, 240), (24, 24, 24)), ((240, 240, 240), (80, 80, 80)), \
      ((32, 32, 32), (130, 130, 130)), ] { \
      crate::terminal_palette::with_test_default_colors( \
      crate::terminal_probe::DefaultCo ...";
      Act "}" ]

(* ---- src/bottom_pane/selection_popup_common.rs ---- *)

(* src/bottom_pane/selection_popup_common.rs:760 *)
let narrow_description_columns_hide_without_stacking () =
  scenario
    [ Setup "let rows = [ GenericDisplayRow { name: \"日本語\".into(), \
      name_prefix_spans: vec![\"› 1. \".into()], description: \
      Some(\"Details\".into()), ..Default::default() }, \
      GenericDisplayRow { name: \"Blocked\".into(), name_prefix_spans: \
      vec![\" 2. \".into()] ...";
      Setup "let state = ScrollState::new();";
      Setup "let columns = ColumnWidthConfig::new( \
      ColumnWidthMode::AutoAllRows, None, ) \
      .with_description_layout(SelectionDescriptionLayout::HideWhenNar \
      row { min_description_width: 24, });";
      Setup "let mut snapshots = Vec::new();";
      Act "for width in [48, 49, 80] { let height = \
      measure_rows_height_with_col_width_mode( &rows, &state, 2, \
      width, columns, );";
      Check "assert_eq!(height, 2);";
      Setup "let area = Rect::new( 0, 0, width, height);";
      Setup "let mut wrapped = Buffer::empty(area);";
      Act "render_rows_with_col_width_mode( area, &mut wrapped, \
      &rows, &state, 2, \"\", columns, );";
      Setup "let mut single_line = Buffer::empty(area);";
      Act "render_rows_single_line_with_col_width_mode( area, &mut \
      single_line, &rows, &state, 2, \"\", columns, );";
      Check "assert_eq!(wrapped, single_line);";
      Setup "let text = wrapped .content .chunks(usize::from(width)) \
      .map(|row| { row.iter() .map(ratatui::buffer::Cell::symbol) \
      .collect::<String>() .trim_end() .to_owned() }) \
      .collect::<Vec<_>>() .join(\"\\n\");";
      Check "assert_eq!(text.contains(\"Details\"), width >= 49);";
      Check "assert_eq!(text.contains(\"Unavailable\"), width >= 49);";
      Check "assert!(text.contains(\"Blocked (disabled)\"));";
      Act "snapshots.push(format!(\"width={width}\\n{text}\"));";
      Snapshot "} insta::assert_snapshot!(\"description_column_visibility\", \
       snapshots.join(\"\\n\\n\"));" ]

(* src/bottom_pane/selection_popup_common.rs:833 *)
let exact_fit_description_reserves_only_the_rendered_row () =
  scenario
    [ Setup "let rows = [GenericDisplayRow { name: \
      \"/model\".to_string(), description: Some(\"fits \
      exactly\".to_string()), ..Default::default() }];";
      Setup "let state = ScrollState::new();";
      Setup "let width = 20;";
      Setup "let height = measure_rows_height(&rows, &state, 1, width);";
      Setup "let area = Rect::new( 0, 0, width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Setup "let rendered = render_rows( area, &mut buf, &rows, \
      &state, 1, \"no matches\", );";
      Check "assert_eq!(height, rendered);";
      Setup "let text = buf .content() .chunks(usize::from(width)) \
      .map(|row| { row.iter() .map(ratatui::buffer::Cell::symbol) \
      .collect::<String>() }) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(text, @\"/model fits exactly\");" ]

(* src/bottom_pane/selection_popup_common.rs:867 *)
let one_cell_width_falls_back_without_panic_for_wrapped_two_column_rows () =
  scenario
    [ Setup "let row = GenericDisplayRow { name: \"1. Very long option \
      label\".to_string(), description: Some(\"Very long \
      description\".to_string()), wrap_indent: Some(4), \
      ..Default::default() };";
      Setup "let two_col = wrap_two_column_row(&row, 0, 1);";
      Check "assert_eq!(two_col.len(), 0);" ]

(* src/bottom_pane/selection_popup_common.rs:880 *)
let popup_name_truncation_counts_halfwidth_sound_marks () =
  scenario
    [ Act "for (name, desc_col, match_index, expected) in [(\"abｶﾞc\", \
      6, None, \"abｶﾞ…\"), (\"aｶﾞc\", 4, Some(1), \"a…\")] { let row = \
      GenericDisplayRow { name: name.to_string(), description: \
      Some(\"description\".to_string()), match_indices: match_index.map \
      ...";
      Setup "let text = build_full_line( &row, desc_col, 80, \
      SelectionDescriptionLayout::Columns, ) .to_string();";
      Check "assert!(text.starts_with(expected), \"unexpected row: \
      {text:?}\");";
      Act "}" ]

(* src/bottom_pane/selection_popup_common.rs:903 *)
let fuzzy_matched_emoji_graphemes_keep_description_alignment () =
  scenario
    [ Setup "let rows = [ GenericDisplayRow { name: \"👍🏻\".to_string(), \
      match_indices: Some(vec![1]), description: \
      Some(\"description\".to_string()), ..Default::default() }, \
      GenericDisplayRow { name: \"👨‍👩‍👧‍👦\".to_string(), match_indices: \
      Some(vec![2]), d ...";
      Setup "let area = Rect::new(0, 0, 20, 2);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "for (row_index, row) in rows.iter().enumerate() { let \
      line = build_full_line( row, 4, area.width, \
      SelectionDescriptionLayout::Columns, );";
      Setup "let name = line.spans.first().expect(\"fuzzy-matched name \
      span\");";
      Check "assert_eq!(name.content.as_ref(), row.name);";
      Check "assert!(name.style.add_modifier.contains(Modifier::BOLD));";
      Setup "let row_area = Rect::new(area.x, area.y + row_index as \
      u16, area.width, 1);";
      Act "ratatui::widgets::Widget::render( \
      ratatui::widgets::Paragraph::new(line), row_area, &mut buf, );";
      Check "assert_eq!(buf[(4, row_index as u16)].symbol(), \"d\");";
      Snapshot "} insta::assert_snapshot!(\"popup_fuzzy_matched_emoji_graph \
      emes\", format!(\"{buf:?}\"));" ]

(* src/bottom_pane/selection_popup_common.rs:945 *)
let wrapped_two_column_rows_count_halfwidth_sound_marks () =
  scenario
    [ Setup "let rows = vec![GenericDisplayRow { name: \
      \"abｶﾞc\".to_string(), description: Some(\"abﾊﾟc\".to_string()), \
      wrap_indent: Some(0), ..Default::default() }];";
      Setup "let area = Rect::new(0, 0, 9, 2);";
      Setup "let mut buf = Buffer::empty(area);";
      Setup "let rendered_lines = render_rows( area, &mut buf, &rows, \
      &ScrollState::default(), 1, \"no rows\", );";
      Setup "let rendered = (0..area.height) .map(|y| { \
      (0..area.width) .map(|x| buf[(x, y)].symbol()) \
      .collect::<String>() .trim_end() .to_string() }) \
      .collect::<Vec<_>>() .join(\"\\n\");";
      Check "assert_eq!(rendered_lines, 2);";
      Snapshot "insta::assert_snapshot!(rendered, @r\" abｶﾞ ab c ﾊﾟ c \");" ]

(* src/bottom_pane/selection_popup_common.rs:982 *)
let wrapped_two_column_rows_preserve_hard_line_breaks () =
  scenario
    [ Setup "let row = GenericDisplayRow { name: \
      \"first\\nsecond\".to_string(), description: \
      Some(\"alpha\\nbeta\".to_string()), wrap_indent: Some(0), \
      ..Default::default() };";
      Setup "let rendered = wrap_two_column_row(&row, 8, 24) \
      .into_iter() .map(|line| line.line.to_string()) \
      .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(rendered, @r\" first alpha second \
      beta \");" ]

(* src/bottom_pane/selection_popup_common.rs:1003 *)
let selection_preserves_semantic_spans_and_secondary_hierarchy () =
  scenario
    [ Act "for (fg, bg) in [ ((32, 32, 32), (255, 255, 255)), ((230, \
      230, 230), (18, 20, 30)), ] { \
      crate::terminal_palette::with_test_default_colors( \
      crate::terminal_probe::DefaultColors { fg, bg }, || { for \
      selected in [ crate::style::selection_st ...";
      Act "}" ]

(* src/bottom_pane/selection_popup_common.rs:1106 *)
let selected_rows_use_the_shared_accent_style () =
  scenario
    [ Setup "let rows = vec![GenericDisplayRow { name: \
      \"selected\".to_string(), ..Default::default() }];";
      Setup "let state = ScrollState { selected_idx: Some(0), \
      ..Default::default() };";
      Setup "let area = Rect::new(0, 0, 16, 1);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "render_rows( area, &mut buf, &rows, &state, 1, \"no rows\", );";
      Setup "let style = buf[(0, 0)].style();";
      Setup "let expected = accent_style();";
      Check "assert_eq!(style.fg, expected.fg);";
      Check "assert!(style.add_modifier.contains(Modifier::BOLD));" ]

(* ---- src/bottom_pane/selection_row_links_tests.rs ---- *)

(* src/bottom_pane/selection_row_links_tests.rs:4 *)
let choice_labels_and_descriptions_keep_complete_url_destinations () =
  scenario
    [ Setup "let label = \"https://github.com/openai/codex/pull/12345?di \
      ff=split\";";
      Setup "let description = \"https://example.com/releases/review/com \
      plete-destination\";";
      Setup "let mut snapshots = Vec::new();";
      Act "for prefix_label in [false, true] { for wrap_indent in \
      [Some(0), None] { let mut row = GenericDisplayRow { name: \
      format!(\"日本語 {label}\"), description: Some(description.into()), \
      wrap_indent, ..Default::default() };";
      Act "if prefix_label { row.name_prefix_spans = vec![\"1. \
      \".into(), std::mem::take(&mut row.name).bold()];";
      Act "row.description = None;";
      Act "} let rows = [row];";
      Act "for single_line in [false, true] { let area = \
      Rect::new(0, 0, 48, if single_line { 1 } else { 12 });";
      Setup "let mut buf = Buffer::empty(area);";
      Act "if single_line { render_rows_single_line_with_col_width_mo \
      de( area, &mut buf, &rows, &ScrollState::new(), 1, \"\", \
      ColumnWidthConfig::default(), );";
      Act "} else { render_rows( area, &mut buf, &rows, \
      &ScrollState::new(), 1, \"\", );";
      Act "} let mut linked = 0;";
      Act "for cell in &buf.content { if \
      cell.symbol().contains(\"\\x1b]8;;\") { linked += 1;";
      Check "assert!( [label, description].iter().any(|url| cell \
      .symbol() .starts_with(&format!(\"\\x1b]8;;{url}\\x07\"))) );";
      Check "assert_ne!(crate::terminal_hyperlinks::strip_osc8(cell.sym \
      bol()), \"…\");";
      Act "} } assert!(linked > 0);";
      Setup "let urls = if prefix_label { vec![label] } else { \
      vec![label, description] };";
      Act "for url in urls { let visible = buf .content .iter() \
      .filter(|cell| cell.symbol().starts_with(&format!(\"\\x1b]8;;{url} \
      \\x07\"))) .map(|cell| \
      crate::terminal_hyperlinks::strip_osc8(cell.symbol())) \
      .collect::<String>();";
      Check "assert!(!visible.is_empty() && url.starts_with(&visible));";
      Act "} let visible = buf .content .chunks(48) .map(|row| { \
      row.iter() .map(|cell| \
      crate::terminal_hyperlinks::strip_osc8(cell.symbol())) \
      .collect::<String>() .trim_end() .to_owned() }) \
      .collect::<Vec<_>>() .join(\"\\n\");";
      Act "snapshots.push(format!( \"prefix label: {prefix_label}, \
      wrapped label: {}, single line: {single_line}\\n{visible}\", \
      wrap_indent.is_some() ));";
      Snapshot "} } } insta::assert_snapshot!(\"choice_wrapped_urls\", \
      snapshots.join(\"\\n\\n\"));" ]

(* ---- src/bottom_pane/selection_tabs_tests.rs ---- *)

(* src/bottom_pane/selection_tabs_tests.rs:9 *)
let rendered_strip () =
  scenario
    [ Setup "let area = Rect::new( 0, 0, width, 1);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "buf.set_style( area, \
      Style::default().red().bg(Color::Yellow).underlined().dim(), );";
      Act "render_filled_tab_bar(labels, active_idx, area, &mut buf);";
      Setup "let text = (0..width).map(|x| buf[(x, \
      0)].symbol()).collect::<String>();";
      Act "(text.trim_end().to_owned(), buf)" ]

(* src/bottom_pane/selection_tabs_tests.rs:22 *)
let filled_tabs_window_around_active_tab () =
  scenario
    [ Act "crate::terminal_palette::with_test_default_colors( \
      crate::terminal_probe::DefaultColors { fg: (30, 30, 30), bg: \
      (255, 255, 255), }, || { let labels = [ \"All\", \"Common\", \
      \"Customized (3)\", \"Unbound (4)\", \"App\", \"Composer\", \"Debug\", ]; \
      let ..." ]

(* src/bottom_pane/selection_tabs_tests.rs:60 *)
let filled_tabs_truncate_unicode_without_hiding_active_tab () =
  scenario
    [ Setup "let labels = [\"All\", \"文件系统 plugins\", \"Debug\"];";
      Setup "let strips = [1, 4, 9, 16].map(|width| \
      rendered_strip(&labels, 1, width).0);";
      Snapshot "insta::assert_snapshot!(strips.join(\"\\n\"));" ]

(* src/bottom_pane/selection_tabs_tests.rs:69 *)
let filled_tab_unknown_palette_uses_readable_underlined_defaults () =
  scenario
    [ Setup "let (_, buf) = rendered_strip(&[\"All\"], 0, 5);";
      Check "assert_eq!( buf.content() .iter() .map(|cell| (cell.fg, \
      cell.bg, cell.modifier)) .collect::<Vec<_>>(), vec![ ( \
      Color::Reset, Color::Reset, Modifier::BOLD | \
      Modifier::UNDERLINED ); 5 ], );" ]

(* ---- src/bottom_pane/shortcut_overlay_tests.rs ---- *)

(* src/bottom_pane/shortcut_overlay_tests.rs:80 *)
let shortcut_overlay_uses_runtime_bindings_and_wsl_paste () =
  scenario
    [ Setup "let mut props = props();";
      Act "props.is_task_running = false;";
      Setup "let paste = key_hint::alt(KeyCode::Char('v'));";
      Setup "let config = toml::from_str(r#\"pager.mark_markdown = \
      \"alt-v\"\"#).unwrap();";
      Setup "let keymap = crate::keymap::RuntimeKeymap::from_config(&co \
      nfig).unwrap();";
      Act "props.key_hints.shortcut_guide = \
      ShortcutGuideKeys::from_keymap(&keymap, paste);";
      Act "props.esc_backtrack_hint = true;";
      Act "props.key_hints.external_editor = \
      Some(ShortcutHint::Chord { prefix: \
      key_hint::ctrl(KeyCode::Char('x')), completion: \
      key_hint::ctrl(KeyCode::Char('e')), });";
      Act "props.key_hints.toggle_shortcuts = \
      Some(ShortcutHint::Chord { prefix: \
      key_hint::ctrl(KeyCode::Char('x')), completion: \
      key_hint::plain(KeyCode::Char('h')), });";
      Act "props.key_hints.insert_newline = \
      Some(key_hint::shift(KeyCode::Enter).into());";
      Act "props.key_hints.focus_activity = \
      Some(key_hint::ctrl(KeyCode::Char('5')).into());";
      Act "props.key_hints.history_search = None;";
      Act "props.key_hints.reasoning_down = None;";
      Act "snapshot( \"shortcut_overlay_customized_wsl\", 68, None, \
      &props, );";
      Setup "let mut view = ShortcutView::Keyboard(ModifierLayers::defa \
      ult());";
      Check "assert!(view.handle_key( KeyEvent::new( \
      KeyCode::Modifier(ModifierKeyCode::LeftControl), \
      KeyModifiers::CONTROL, ), &props, ));";
      Act "props.mode = FooterMode::ShortcutOverlay(view);";
      Act "snapshot( \"shortcut_keyboard_remapped_chord\", 80, None, \
      &props, );";
      Act "props.mode = FooterMode::ShortcutOverlay(ShortcutView::List);";
      Act "for queue in [\"alt-v\", \"alt-v q\"] { let config = \
      toml::from_str(&format!(r#\"composer.queue = \
      \"{queue}\"\"#)).unwrap();";
      Setup "let keymap = crate::keymap::RuntimeKeymap::from_config(&co \
      nfig).unwrap();";
      Setup "let hint = keymap .primary_hint(crate::keymap::KeymapConte \
      xt::Composer, \"queue\") .unwrap();";
      Act "props.key_hints.queue = Some(hint);";
      Act "props.key_hints.shortcut_guide = \
      ShortcutGuideKeys::from_keymap(&keymap, paste);";
      Setup "let guide = ratatui::text::Text::from(lines(&props, \
      80)).to_string();";
      Check "assert!( guide .lines() .any(|row| \
      row.contains(&hint.display_label()) && row.contains(\"Send \
      message\")) );";
      Check "assert!(!guide.contains(\"Paste image\"));";
      Act "} let config = toml::from_str( r#\" global.copy = \"alt-v\" \
      pager.mark_markdown = \"ctrl-v\" \"#, ) .unwrap();";
      Setup "let keymap = crate::keymap::RuntimeKeymap::from_config(&co \
      nfig).unwrap();";
      Act "props.key_hints.shortcut_guide = \
      ShortcutGuideKeys::from_keymap(&keymap, paste);";
      Setup "let guide = ratatui::text::Text::from(lines(&props, \
      80)).to_string();";
      Check "assert!(!guide.contains(\"Paste image\"));";
      Setup "let ctrl_v = key_hint::ctrl(KeyCode::Char('v'));";
      Check "assert_eq!( ShortcutGuideKeys::from_keymap(&keymap, \
      ctrl_v).paste_image, Some(ctrl_v.into()) );" ]

(* src/bottom_pane/shortcut_overlay_tests.rs:158 *)
let shortcut_overlay_leaves_remapped_tab_and_function_keys_available () =
  scenario
    [ Setup "let config = toml::from_str( r#\" global.open_transcript = \
      \"tab\" vim_search.forward = \"f1\" composer.queue = [] \"#, ) \
      .unwrap();";
      Setup "let keymap = crate::keymap::RuntimeKeymap::from_config(&co \
      nfig).unwrap();";
      Setup "let mut props = props();";
      Act "props.key_hints.shortcut_guide = \
      ShortcutGuideKeys::from_keymap(&keymap, \
      key_hint::ctrl(KeyCode::Char('v')));";
      Setup "let mut view = ShortcutView::List;";
      Setup "let keys = props.key_hints.shortcut_guide;";
      Check "assert_eq!(keys.view, Some(KeyCode::F(5)));";
      Check "assert_ne!(keys.view, keys.layer);";
      Check "assert!(!view.handle_key(KeyCode::Tab.into(), &props));";
      Check "assert!(!view.handle_key(KeyCode::F(1).into(), &props));";
      Check "assert!(!view.handle_key(keys.layer.unwrap().into(), &props));";
      Check "assert!(view.handle_key(KeyCode::F(5).into(), &props));";
      Check "assert_eq!(view, ShortcutView::Keyboard(ModifierLayers::de \
      fault()));";
      Check "assert!(view.handle_key(keys.layer.unwrap().into(), &props));";
      Check "assert_eq!( view, ShortcutView::Keyboard(ModifierLayers { \
      selected: KeyModifiers::SHIFT, ..ModifierLayers::default() }) );";
      Check "assert!(view.handle_key(KeyCode::F(5).into(), &props));";
      Check "assert_eq!(view, ShortcutView::List);" ]

(* src/bottom_pane/shortcut_overlay_tests.rs:194 *)
let shortcut_overlay_keyboard_follows_held_modifiers () =
  scenario
    [ Setup "let mut props = props();";
      Setup "let mut view = ShortcutView::List;";
      Setup "let ctrl = KeyEvent::new( \
      KeyCode::Modifier(ModifierKeyCode::LeftControl), \
      KeyModifiers::CONTROL, );";
      Check "assert!(!view.handle_key(ctrl, &props));";
      Check "assert!(view.handle_key(KeyCode::Tab.into(), &props));";
      Act "props.mode = FooterMode::ShortcutOverlay(view);";
      Act "snapshot( \"shortcut_keyboard_base\", 80, None, &props, );";
      Act "props.supports_modifier_key_reporting = false;";
      Act "snapshot( \"shortcut_keyboard_no_modifier_reporting\", 80, \
      None, &props, );";
      Act "props.supports_modifier_key_reporting = true;";
      Act "snapshot( \"shortcut_keyboard_roomy\", 96, None, &props, );";
      Setup "let layers = |view| match view { \
      ShortcutView::Keyboard(layers) => layers, ShortcutView::List => \
      panic!(\"expected keyboard view\"), };";
      Setup "let ctrl = |key, kind| \
      KeyEvent::new_with_kind(KeyCode::Modifier(key), \
      KeyModifiers::CONTROL, kind);";
      Setup "let mut press = ctrl(ModifierKeyCode::LeftControl, \
      KeyEventKind::Press);";
      Act "press.modifiers |= KeyModifiers::SHIFT;";
      Check "assert!(view.handle_key(press, &props));";
      Check "assert_eq!(layers(view).active(), press.modifiers);";
      Act "for (key, kind) in [ (ModifierKeyCode::RightControl, \
      KeyEventKind::Press), (ModifierKeyCode::LeftControl, \
      KeyEventKind::Release), ] { assert!(view.handle_key(ctrl(key, \
      kind), &props));";
      Act "} props.mode = FooterMode::ShortcutOverlay(view);";
      Act "snapshot( \"shortcut_keyboard_ctrl\", 80, None, &props, );";
      Check "assert!(view.handle_key( \
      ctrl(ModifierKeyCode::RightControl, KeyEventKind::Release), \
      &props, ));";
      Check "assert_eq!(layers(view), ModifierLayers::default());";
      Setup "let layer_key = props.key_hints.shortcut_guide.layer.unwrap();";
      Check "assert!(view.handle_key(layer_key.into(), &props));";
      Check "assert_eq!(layers(view).active(), KeyModifiers::SHIFT);";
      Act "props.mode = FooterMode::ShortcutOverlay(view);";
      Act "snapshot( \"shortcut_keyboard_shift\", 80, None, &props, );";
      Check "assert!(view.handle_key( KeyEvent::new( \
      KeyCode::Modifier(ModifierKeyCode::LeftSuper), \
      KeyModifiers::SHIFT | KeyModifiers::CONTROL | \
      KeyModifiers::SUPER, ), &props, ));";
      Act "props.mode = FooterMode::ShortcutOverlay(view);";
      Act "snapshot( \"shortcut_keyboard_no_bindings\", 80, None, &props, );";
      Act "props.mode = FooterMode::ShortcutOverlay(ShortcutView::Key \
      board(ModifierLayers::default()));";
      Act "for width in [91, 92] { let rendered = \
      super::guide_lines(&props, width, 18);";
      Setup "let text = ratatui::text::Text::from(rendered.clone()).to_ \
      string();";
      Check "assert!(rendered.len() <= 18);";
      Check "assert!(text.contains(\"Esc\") && text.contains(\"F1: \
      Change\"));";
      Act "} assert_eq!( super::guide_lines(&props, 92, 18), \
      super::guide_lines(&props, 91, 18), );";
      Check "assert_ne!( super::guide_lines(&props, 92, usize::MAX), \
      super::guide_lines(&props, 92, 18), );";
      Act "for (width, height) in [(68, usize::MAX), (80, 12)] { let \
      fallback = ratatui::text::Text::from(super::guide_lines(&props, \
      width, height)).to_string();";
      Check "assert!(fallback.contains(\"Paste image\") && \
      fallback.contains(\"Change mode\"));";
      Act "}" ]

(* src/bottom_pane/shortcut_overlay_tests.rs:302 *)
let shortcut_keyboard_fallback_keeps_modifier_navigation_visible () =
  scenario
    [ Setup "let mut props = props();";
      Setup "let prefix = key_hint::ctrl(KeyCode::Char('8'));";
      Act "props.key_hints.external_editor = \
      Some(ShortcutHint::Chord { prefix, completion: \
      key_hint::plain(KeyCode::Char('e')), });";
      Act "props.key_hints.history_search = Some(ShortcutHint::Chord \
      { prefix, completion: key_hint::plain(KeyCode::Char('r')), });";
      Setup "let mut view = ShortcutView::Keyboard(ModifierLayers { \
      selected: KeyModifiers::CONTROL, ..ModifierLayers::default() });";
      Act "props.mode = FooterMode::ShortcutOverlay(view);";
      Setup "let text = ratatui::text::Text::from(lines(&props, \
      78)).to_string();";
      Check "assert!(text.contains(\"Keyboard unavailable\"));";
      Check "assert!(text.contains(\"Modifiers: Ctrl · F1: Change\"));";
      Check "assert!(view.handle_key(KeyCode::F(1).into(), &props));";
      Act "props.mode = FooterMode::ShortcutOverlay(view);";
      Setup "let text = ratatui::text::Text::from(lines(&props, \
      78)).to_string();";
      Check "assert!(!text.contains(\"Modifiers: Ctrl ·\"));" ]

(* src/bottom_pane/shortcut_overlay_tests.rs:328 *)
let shortcut_keyboard_adapts_to_probed_and_unknown_terminal_colors () =
  scenario
    [ Setup "let mut props = props();";
      Act "props.mode = FooterMode::ShortcutOverlay(ShortcutView::Key \
      board(ModifierLayers::default()));";
      Act "for colors in [ Some(crate::terminal_probe::DefaultColors \
      { fg: (230, 230, 230), bg: (20, 20, 20), }), \
      Some(crate::terminal_probe::DefaultColors { fg: (20, 20, 20), \
      bg: (245, 245, 245), }), None, ] { \
      crate::terminal_palette::with_test_de ...";
      Act "}" ]

(* src/bottom_pane/shortcut_overlay_tests.rs:371 *)
let shortcut_keyboard_keeps_diagram_for_keys_outside_us_layout () =
  scenario
    [ Setup "let mut props = props();";
      Act "props.key_hints.agents = \
      Some(key_hint::plain(KeyCode::F(13)).into());";
      Act "props.key_hints.show_transcript = \
      Some(key_hint::plain(KeyCode::Char('é')).into());";
      Setup "let mut view = ShortcutView::List;";
      Check "assert!(view.handle_key(KeyCode::Tab.into(), &props));";
      Act "props.mode = FooterMode::ShortcutOverlay(view);";
      Act "snapshot( \"shortcut_keyboard_off_diagram_keys\", 80, None, \
      &props, );";
      Check "assert_eq!( super::guide_lines(&props, 78, 17), \
      lines(&props, 78), );";
      Check "assert!(view.handle_key(KeyCode::Tab.into(), &props));";
      Act "props.mode = FooterMode::ShortcutOverlay(view);";
      Setup "let list = ratatui::text::Text::from(lines(&props, \
      80)).to_string();";
      Check "assert!( list.lines() .any(|row| row.contains(\"f13\") && \
      row.contains(\"Agents\")) );";
      Check "assert!( list.lines() .any(|row| row.contains('é') && \
      row.contains(\"Open transcript\")) );" ]

(* src/bottom_pane/shortcut_overlay_tests.rs:406 *)
let shortcut_overlay_clipping_preserves_customization_in_small_areas () =
  scenario
    [ Act "snapshot( \"shortcut_overlay_customize_only\", 28, Some(1), \
      &props(), );" ]

(* ---- src/bottom_pane/skill_popup.rs ---- *)

(* src/bottom_pane/skill_popup.rs:415 *)
let mention_item () =
  scenario
    [ Act "MentionItem { display_name: format!(\"Mention \
      {index:02}\"), description: Some(format!(\"Description \
      {index:02}\")), insert_text: format!(\"$mention-{index:02}\"), \
      search_terms: vec![format!(\"mention-{index:02}\")], path: \
      Some(format!(\"skill:// ..." ]

(* src/bottom_pane/skill_popup.rs:427 *)
let ranked_mention_item () =
  scenario
    [ Act "MentionItem { display_name: display_name.to_string(), \
      description: None, insert_text: format!(\"${display_name}\"), \
      search_terms: search_terms .iter() .map(|term| \
      (*term).to_string()) .collect(), path: None, category_tag: \
      Some(category_tag ..." ]

(* src/bottom_pane/skill_popup.rs:447 *)
let named_mention_item () =
  scenario
    [ Act "ranked_mention_item(display_name, search_terms, \"[Skill]\", 1)" ]

(* src/bottom_pane/skill_popup.rs:451 *)
let plugin_mention_item () =
  scenario
    [ Act "ranked_mention_item(display_name, search_terms, \"[Plugin]\", 0)" ]

(* src/bottom_pane/skill_popup.rs:456 *)
let filtered_mentions_preserve_results_beyond_popup_height () =
  scenario
    [ Setup "let popup = SkillPopup::new((0..(MAX_POPUP_ROWS + \
      2)).map(mention_item).collect());";
      Setup "let filtered_names: Vec<String> = popup .filtered_items() \
      .into_iter() .map(|idx| \
      popup.mentions[idx].display_name.clone()) .collect();";
      Check "assert_eq!( filtered_names, (0..(MAX_POPUP_ROWS + 2)) \
      .map(|idx| format!(\"Mention {idx:02}\")) .collect::<Vec<_>>() );";
      Check "assert_eq!( popup.calculate_required_height(72), \
      (MAX_POPUP_ROWS as u16) + 3 );" ]

(* src/bottom_pane/skill_popup.rs:477 *)
let render_popup () =
  scenario
    [ Setup "let area = Rect::new(0, 0, width, \
      popup.calculate_required_height(width));";
      Setup "let mut buf = Buffer::empty(area);";
      Act "popup.render_ref(area, &mut buf);";
      Act "format!(\"{buf:?}\")" ]

(* src/bottom_pane/skill_popup.rs:485 *)
let refresh_keeps_plain_skill_selected_over_same_named_link () =
  scenario
    [ Setup "let mut plain = mention_item( 1);";
      Act "plain.path = None;";
      Setup "let mut popup = SkillPopup::new(vec![plain.clone()]);";
      Act "popup.set_query(\"mention\");";
      Setup "let mut other = mention_item( 0);";
      Act "other.path = None;";
      Act "popup.set_mentions(vec![other, mention_item( 1), plain.clone()]);";
      Check "assert_eq!(popup.selected_mention(), Some(&plain));" ]

(* src/bottom_pane/skill_popup.rs:497 *)
let scrolling_mentions_shifts_rendered_window_snapshot () =
  scenario
    [ Setup "let mut popup = SkillPopup::new((1..(MAX_POPUP_ROWS + \
      2)).map(mention_item).collect());";
      Act "for _ in 0..MAX_POPUP_ROWS { popup.move_down();";
      Act "} popup.set_mentions((0..(MAX_POPUP_ROWS + \
      2)).map(mention_item).collect());";
      Snapshot "insta::assert_snapshot!(\"skill_popup_scrolled\", \
      render_popup(&popup, 72));" ]

(* src/bottom_pane/skill_popup.rs:509 *)
let category_tags_distinguish_mentions_when_descriptions_hide () =
  scenario
    [ Setup "let mut snapshots = Vec::new();";
      Act "for name in [\"Shared\", \"Shared mention with a very long \
      name\"] { let mut popup = SkillPopup::new( [(\"[App]\", 0), \
      (\"[Skill]\", 1)] .into_iter() .map(|(tag, rank)| MentionItem { \
      description: Some(\"Secondary details\".to_string()), ..ranked_m \
      ...";
      Act "popup.set_query(\"Shared\");";
      Act "for width in [32, 72] { let rendered = \
      render_popup(&popup, width);";
      Check "assert!(rendered.contains(\"[App]\"), \"{rendered}\");";
      Check "assert!(rendered.contains(\"[Skill]\"), \"{rendered}\");";
      Check "assert_eq!(rendered.contains(\"Secondary details\"), width \
      == 72);";
      Act "snapshots.push(format!(\"name={name:?}, \
      width={width}\\n{rendered}\"));";
      Snapshot "} } insta::assert_snapshot!(\"skill_popup_category_tags\", \
      snapshots.join(\"\\n\\n\"));" ]

(* src/bottom_pane/skill_popup.rs:535 *)
let lowercase_expansion_preserves_match_ranking_and_highlighting () =
  scenario
    [ Setup "let mut popup = SkillPopup::new(vec![ \
      named_mention_item(\"İx\", &[]), named_mention_item(\"i\\u{0307}x\", \
      &[]), named_mention_item(\"aİx\", &[]), \
      named_mention_item(\"ai\\u{0307}x\", &[]), ]);";
      Act "popup.set_query(\"\\u{0307}x\");";
      Check "assert_eq!( popup.filtered(), vec![ (3, Some(vec![2, 3]), \
      0), (2, Some(vec![1, 2]), 0), (1, Some(vec![1, 2]), 0), (0, \
      Some(vec![0, 1]), 0), ] );";
      Snapshot "insta::assert_snapshot!( \
      \"skill_popup_lowercase_expansion\", render_popup(&popup, 48) );" ]

(* src/bottom_pane/skill_popup.rs:562 *)
let display_name_match_sorting_beats_worse_secondary_search_term_matches () =
  scenario
    [ Setup "let mut popup = SkillPopup::new(vec![ \
      named_mention_item(\"pr-review-triage\", &[\"pr-review-triage\"]), \
      named_mention_item(\"prd\", &[\"prd\"]), named_mention_item(\"PR \
      Babysitter\", &[\"babysit-pr\", \"PR Babysitter\"]), \
      named_mention_item(\"Plugin C ...";
      Act "popup.set_query(\"pr\");";
      Setup "let filtered_names: Vec<String> = popup .filtered_items() \
      .into_iter() .map(|idx| \
      popup.mentions[idx].display_name.clone()) .collect();";
      Check "assert_eq!( filtered_names, vec![ \"PR \
      Babysitter\".to_string(), \"pr-review-triage\".to_string(), \
      \"prd\".to_string(), \"Plugin Creator\".to_string(), \"Logging Best \
      Practices\".to_string(), ] );" ]

(* src/bottom_pane/skill_popup.rs:594 *)
let match_tier_precedes_preference_and_plugin_rank () =
  scenario
    [ Setup "let mut popup = SkillPopup::new(vec![ MentionItem { path: \
      Some(\"plugin://github\".to_owned()), \
      ..plugin_mention_item(\"GitHub\", &[\"github\", \"pull requests\", \
      \"pr\"]) }, MentionItem { insert_text: \"$pr\".to_owned(), \
      ..named_mention_item(\"Revie ...";
      Act "popup.frequencies.insert(\"plugin://github\".to_owned(), 50);";
      Act "popup.set_query(\"pr\");";
      Setup "let filtered_items: Vec<(String, Option<String>)> = popup \
      .filtered_items() .into_iter() .map(|idx| { ( \
      popup.mentions[idx].display_name.clone(), \
      popup.mentions[idx].category_tag.clone(), ) }) .collect();";
      Check "assert_eq!( filtered_items, vec![ (\"Review and \
      triage\".to_string(), Some(\"[Skill]\".to_string())), (\"PR \
      Babysitter\".to_string(), Some(\"[Skill]\".to_string())), \
      (\"pr-review-triage\".to_string(), Some(\"[Skill]\".to_string())), \
      (\"prd\".to_string ...";
      Act "popup.set_query(\"tool-οσ\");";
      Snapshot "insta::assert_snapshot!( \"skill_popup_folded_name\", \
      render_popup(&popup, 48) );" ]

(* ---- src/bottom_pane/skills_toggle_view.rs ---- *)

(* src/bottom_pane/skills_toggle_view.rs:398 *)
let long_name_items () =
  scenario
    [ Act "vec![ SkillsToggleItem { name: \
      \"superpowers-systematic-debugging (polish)\".to_string(), \
      skill_name: \"polish:superpowers-systematic-debugging\".to_string( \
      ), description: \"Find root causes before fixing \
      bugs\".to_string(), enabled: true, pat ..." ]

(* src/bottom_pane/skills_toggle_view.rs:422 *)
let renders_basic_popup () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let items = vec![ SkillsToggleItem { name: \"Repo \
      Scout\".to_string(), skill_name: \"repo_scout\".to_string(), \
      description: \"Summarize the repo layout\".to_string(), enabled: \
      true, path: test_path_buf(\"/tmp/skills/repo_scout.toml\").abs().i \
      nto ...";
      Setup "let view = SkillsToggleView::new(items, tx, \
      crate::keymap::RuntimeKeymap::default_list());";
      Snapshot "assert_snapshot!(\"skills_toggle_basic\", \
      render_lines(&view, 72));" ]

(* src/bottom_pane/skills_toggle_view.rs:448 *)
let build_rows_preserves_full_skill_display_names () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = SkillsToggleView::new( long_name_items(), tx, \
      crate::keymap::RuntimeKeymap::default_list(), );";
      Setup "let row_names = view .build_rows() .into_iter() \
      .map(|row| row.name) .collect::<Vec<_>>();";
      Check "assert_eq!( row_names, vec![ \"› [x] \
      superpowers-systematic-debugging (polish)\", \" [ ] \
      superpowers-verification-before-completion (polish)\", ] );" ]

(* src/bottom_pane/skills_toggle_view.rs:473 *)
let filtering_long_skill_names_preserves_the_matching_row () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = SkillsToggleView::new( long_name_items(), \
      tx, crate::keymap::RuntimeKeymap::default_list(), );";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('c'), \
      KeyModifiers::NONE));";
      Check "assert!(view.handle_paste(\" ompletion\\r\\n\\t \
      \".to_string()));";
      Check "assert_eq!(view.search_query, \"completion\");";
      Setup "let rendered = render_lines(&view, 96);";
      Snapshot "assert_snapshot!(\"skills_toggle_pasted_search\", rendered);";
      Check "assert!(!view.handle_paste(\" \\r\\n\\t \".to_string()));";
      Check "assert_eq!(render_lines(&view, 96), rendered);";
      Setup "let row_names = view .build_rows() .into_iter() \
      .map(|row| row.name) .collect::<Vec<_>>();";
      Check "assert_eq!( row_names, vec![\"› [ ] \
      superpowers-verification-before-completion (polish)\"] );" ]

(* src/bottom_pane/skills_toggle_view.rs:503 *)
let renders_long_names_using_available_width () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = SkillsToggleView::new( long_name_items(), tx, \
      crate::keymap::RuntimeKeymap::default_list(), );";
      Snapshot "assert_snapshot!( \"skills_toggle_long_names_use_available_ \
      width\", render_lines(&view, 96) );" ]

(* src/bottom_pane/skills_toggle_view.rs:519 *)
let renders_long_names_at_narrow_width () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = SkillsToggleView::new( long_name_items(), tx, \
      crate::keymap::RuntimeKeymap::default_list(), );";
      Snapshot "assert_snapshot!( \"skills_toggle_long_names_at_narrow_widt \
      h\", render_lines(&view, 48) );" ]

(* src/bottom_pane/skills_toggle_view.rs:535 *)
let footer_hint_uses_list_keymap_accept_and_cancel () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::default_list();";
      Act "keymap.accept = vec![key_hint::ctrl(KeyCode::Char('t'))];";
      Act "keymap.cancel = vec![key_hint::ctrl(KeyCode::Char('x'))];";
      Setup "let view = SkillsToggleView::new(Vec::new(), tx, keymap);";
      Setup "let rendered = render_lines(&view, 72);";
      Check "assert!(rendered.contains(\"⌃t\"));";
      Check "assert!(rendered.contains(\"⌃x\"));";
      Check "assert!(!rendered.contains(\"enter\"));";
      Check "assert!(!rendered.contains(\"esc\"));" ]

(* ---- src/bottom_pane/slash_commands.rs ---- *)

(* src/bottom_pane/slash_commands.rs:241 *)
let all_enabled_flags () =
  scenario
    [ Act "BuiltinCommandFlags { collaboration_modes_enabled: true, \
      connectors_enabled: true, plugins_command_enabled: true, \
      token_activity_command_enabled: true, \
      service_tier_commands_enabled: true, \
      daybreak_command_description: Some(\"\"), goal_com ..." ]

(* src/bottom_pane/slash_commands.rs:261 *)
let worktree_command_lookup_requires_feature () =
  scenario
    [ Check "assert_eq!( find_builtin_command(\"worktree\", \
      BuiltinCommandFlags::default()), None );";
      Check "assert_eq!( find_builtin_command(\"worktree\", \
      all_enabled_flags()), Some(SlashCommand::Worktree) );" ]

(* src/bottom_pane/slash_commands.rs:273 *)
let debug_command_still_resolves_for_dispatch () =
  scenario
    [ Setup "let cmd = find_builtin_command(\"debug-config\", \
      all_enabled_flags());";
      Check "assert_eq!(cmd, Some(SlashCommand::DebugConfig));" ]

(* src/bottom_pane/slash_commands.rs:279 *)
let clear_command_resolves_for_dispatch () =
  scenario
    [ Check "assert_eq!( find_builtin_command(\"clear\", \
      all_enabled_flags()), Some(SlashCommand::Clear) );" ]

(* src/bottom_pane/slash_commands.rs:287 *)
let goal_command_allows_extra_os_for_dispatch () =
  scenario
    [ Check "assert_eq!( find_builtin_command(\"goooooooooooal\", \
      all_enabled_flags()), Some(SlashCommand::Goal) );" ]

(* src/bottom_pane/slash_commands.rs:295 *)
let stop_command_resolves_for_dispatch () =
  scenario
    [ Check "assert_eq!( find_builtin_command(\"stop\", \
      all_enabled_flags()), Some(SlashCommand::Stop) );" ]

(* src/bottom_pane/slash_commands.rs:303 *)
let clean_command_alias_resolves_for_dispatch () =
  scenario
    [ Check "assert_eq!( find_builtin_command(\"clean\", \
      all_enabled_flags()), Some(SlashCommand::Stop) );" ]

(* src/bottom_pane/slash_commands.rs:311 *)
let service_tier_commands_are_hidden_when_disabled () =
  scenario
    [ Setup "let mut flags = all_enabled_flags();";
      Act "flags.service_tier_commands_enabled = false;";
      Setup "let commands = vec![ServiceTierCommand { id: \
      \"priority\".to_string(), name: \"fast\".to_string(), description: \
      \"fastest inference\".to_string(), }];";
      Check "assert_eq!(find_slash_command(\"fast\", flags, &commands), \
      None);" ]

(* src/bottom_pane/slash_commands.rs:324 *)
let all_service_tiers_are_exposed_as_commands_after_model () =
  scenario
    [ Setup "let commands = vec![ ServiceTierCommand { id: \
      \"priority\".to_string(), name: \"fast\".to_string(), description: \
      \"fastest inference\".to_string(), }, ServiceTierCommand { id: \
      \"batch\".to_string(), name: \"slow\".to_string(), description: \
      \"slower ...";
      Setup "let items = commands_for_popup(all_enabled_flags(), &commands);";
      Setup "let model_idx = items .iter() .position(|item| \
      matches!(item, SlashCommandItem::Builtin(SlashCommand::Model))) \
      .expect(\"model command should be visible\");";
      Setup "let inserted = items .into_iter() .skip(model_idx + 1) \
      .take(commands.len()) .collect::<Vec<_>>();";
      Setup "let expected = commands .into_iter() \
      .map(SlashCommandItem::ServiceTier) .collect::<Vec<_>>();";
      Check "assert_eq!(inserted, expected);" ]

(* src/bottom_pane/slash_commands.rs:357 *)
let goal_command_is_hidden_when_disabled () =
  scenario
    [ Setup "let mut flags = all_enabled_flags();";
      Act "flags.goal_command_enabled = false;";
      Act "flags.persistent_command_description = None;";
      Check "assert_eq!(find_builtin_command(\"goal\", flags), None);" ]

(* src/bottom_pane/slash_commands.rs:365 *)
let dot_command_requires_opt_in () =
  scenario
    [ Setup "let mut flags = BuiltinCommandFlags::default();";
      Check "assert_eq!(find_builtin_command(\"dot\", flags), None);";
      Act "flags.dots_enabled = true;";
      Check "assert_eq!(find_builtin_command(\"dot\", flags), \
      Some(SlashCommand::Dot));" ]

(* src/bottom_pane/slash_commands.rs:373 *)
let voice_command_is_hidden_when_disabled () =
  scenario
    [ Setup "let mut flags = all_enabled_flags();";
      Act "flags.voice_command_enabled = false;";
      Check "assert_eq!(find_builtin_command(\"voice\", flags), None);" ]

(* src/bottom_pane/slash_commands.rs:380 *)
let usage_command_is_hidden_from_input_when_account_token_activity_is_disabled () =
  scenario
    [ Setup "let mut flags = all_enabled_flags();";
      Act "flags.token_activity_command_enabled = false;";
      Check "assert_eq!( builtins_for_input(flags) .into_iter() \
      .find(|(_, command)| *command == SlashCommand::Usage), None );" ]

(* src/bottom_pane/slash_commands.rs:392 *)
let usage_command_exact_lookup_still_resolves_when_account_token_activity_is_disabled () =
  scenario
    [ Setup "let mut flags = all_enabled_flags();";
      Act "flags.token_activity_command_enabled = false;";
      Check "assert_eq!( find_builtin_command(\"usage\", flags), \
      Some(SlashCommand::Usage) );" ]

(* src/bottom_pane/slash_commands.rs:402 *)
let side_conversation_hides_commands_without_side_flag () =
  scenario
    [ Setup "let commands = builtins_for_input(BuiltinCommandFlags { \
      side_conversation_active: true, ..all_enabled_flags() }) \
      .into_iter() .map(|(_, command)| command) .collect::<Vec<_>>();";
      Check "assert_eq!( commands, vec![ SlashCommand::Ide, \
      SlashCommand::Rename, SlashCommand::Archive, \
      SlashCommand::Agents, SlashCommand::Dot, SlashCommand::Copy, \
      SlashCommand::Export, SlashCommand::Raw, SlashCommand::Diff, \
      SlashCommand::Mention, ..." ]

(* src/bottom_pane/slash_commands.rs:435 *)
let side_conversation_exact_lookup_still_resolves_hidden_commands_for_dispatch_error () =
  scenario
    [ Check "assert_eq!( find_builtin_command( \"review\", \
      BuiltinCommandFlags { side_conversation_active: true, \
      ..all_enabled_flags() }, ), Some(SlashCommand::Review) );" ]

(* src/bottom_pane/slash_commands.rs:449 *)
let side_conversation_exact_lookup_still_resolves_service_tier_commands_for_dispatch_error () =
  scenario
    [ Setup "let command = ServiceTierCommand { id: \
      \"priority\".to_string(), name: \"fast\".to_string(), description: \
      \"fastest inference\".to_string(), };";
      Setup "let flags = BuiltinCommandFlags { \
      side_conversation_active: true, ..all_enabled_flags() };";
      Check "assert_eq!( find_slash_command(\"fast\", flags, \
      from_ref(&command)), \
      Some(SlashCommandItem::ServiceTier(command)) );" ]

let all_scenarios =
  [ wrap_navigation_and_visibility ();
    page_and_jump_navigation_clamps ();
    render_browser ();
    shared_menu_presentation_at_wide_and_narrow_sizes ();
    tiny_viewports_preserve_query_and_selection_when_enlarged ();
    short_browser_keeps_header_tabs_search_and_footer ();
    browser_page_navigation_uses_rows_that_fit ();
    shrinking_the_browser_keeps_selection_visible_without_navigation ();
    overflow_arrows_follow_the_painted_picker_surface ();
    narrow_description_columns_hide_without_stacking ();
    exact_fit_description_reserves_only_the_rendered_row ();
    one_cell_width_falls_back_without_panic_for_wrapped_two_column_rows ();
    popup_name_truncation_counts_halfwidth_sound_marks ();
    fuzzy_matched_emoji_graphemes_keep_description_alignment ();
    wrapped_two_column_rows_count_halfwidth_sound_marks ();
    wrapped_two_column_rows_preserve_hard_line_breaks ();
    selection_preserves_semantic_spans_and_secondary_hierarchy ();
    selected_rows_use_the_shared_accent_style ();
    choice_labels_and_descriptions_keep_complete_url_destinations ();
    rendered_strip ();
    filled_tabs_window_around_active_tab ();
    filled_tabs_truncate_unicode_without_hiding_active_tab ();
    filled_tab_unknown_palette_uses_readable_underlined_defaults ();
    shortcut_overlay_uses_runtime_bindings_and_wsl_paste ();
    shortcut_overlay_leaves_remapped_tab_and_function_keys_available ();
    shortcut_overlay_keyboard_follows_held_modifiers ();
    shortcut_keyboard_fallback_keeps_modifier_navigation_visible ();
    shortcut_keyboard_adapts_to_probed_and_unknown_terminal_colors ();
    shortcut_keyboard_keeps_diagram_for_keys_outside_us_layout ();
    shortcut_overlay_clipping_preserves_customization_in_small_areas ();
    mention_item ();
    ranked_mention_item ();
    named_mention_item ();
    plugin_mention_item ();
    filtered_mentions_preserve_results_beyond_popup_height ();
    render_popup ();
    refresh_keeps_plain_skill_selected_over_same_named_link ();
    scrolling_mentions_shifts_rendered_window_snapshot ();
    category_tags_distinguish_mentions_when_descriptions_hide ();
    lowercase_expansion_preserves_match_ranking_and_highlighting ();
    display_name_match_sorting_beats_worse_secondary_search_term_matches ();
    match_tier_precedes_preference_and_plugin_rank ();
    long_name_items ();
    renders_basic_popup ();
    build_rows_preserves_full_skill_display_names ();
    filtering_long_skill_names_preserves_the_matching_row ();
    renders_long_names_using_available_width ();
    renders_long_names_at_narrow_width ();
    footer_hint_uses_list_keymap_accept_and_cancel ();
    all_enabled_flags ();
    worktree_command_lookup_requires_feature ();
    debug_command_still_resolves_for_dispatch ();
    clear_command_resolves_for_dispatch ();
    goal_command_allows_extra_os_for_dispatch ();
    stop_command_resolves_for_dispatch ();
    clean_command_alias_resolves_for_dispatch ();
    service_tier_commands_are_hidden_when_disabled ();
    all_service_tiers_are_exposed_as_commands_after_model ();
    goal_command_is_hidden_when_disabled ();
    dot_command_requires_opt_in ();
    voice_command_is_hidden_when_disabled ();
    usage_command_is_hidden_from_input_when_account_token_activity_is_disabled ();
    usage_command_exact_lookup_still_resolves_when_account_token_activity_is_disabled ();
    side_conversation_hides_commands_without_side_flag ();
    side_conversation_exact_lookup_still_resolves_hidden_commands_for_dispatch_error ();
    side_conversation_exact_lookup_still_resolves_service_tier_commands_for_dispatch_error () ]

(* ---- executable semantic pins ---- *)
(* Scroll wrap/page clamps (upstream scroll_state
   tests verbatim) and slash popup gating. *)
let selection_skill_slash_pin =
  let module S = Codex_picker_scroll_theme_status in
  let s = S.scroll_state_new () in
  S.clamp_selection s 10;
  let a = s.S.selected = Some 0 in
  S.ensure_visible s 10 5;
  let b = s.S.scroll_top = 0 in
  S.apply_vertical_action s S.Move_up 10 5;
  let c = s.S.selected = Some 9 && s.S.scroll_top <= 9 in
  S.apply_vertical_action s S.Move_down 10 5;
  let d = s.S.selected = Some 0 && s.S.scroll_top = 0 in
  let s = S.scroll_state_new () in
  S.clamp_selection s 10;
  S.apply_vertical_action s S.Page_down 10 4;
  let e = s.S.selected = Some 4 && s.S.scroll_top = 1 in
  S.apply_vertical_action s S.Page_down 10 4;
  let f = s.S.selected = Some 8 && s.S.scroll_top = 5 in
  S.apply_vertical_action s S.Page_down 10 4;
  let g = s.S.selected = Some 9 && s.S.scroll_top = 6 in
  S.apply_vertical_action s S.Page_up 10 4;
  let h = s.S.selected = Some 5 && s.S.scroll_top = 5 in
  S.apply_vertical_action s S.Jump_top 10 4;
  let i = s.S.selected = Some 0 && s.S.scroll_top = 0 in
  S.apply_vertical_action s S.Jump_bottom 10 4;
  let j = s.S.selected = Some 9 && s.S.scroll_top = 6 in
  let names prefix =
    List.map
      (fun c -> c.Codex_slash.command)
      (Codex_slash.filter_prefix prefix)
  in
  a && b && c && d && e && f && g && h && i && j
  && S.wheel_rows_in ~modifiers_empty:true ~inside:true
       ~kind:`Scroll_down
     = Some 3
  && S.wheel_rows_in ~modifiers_empty:false ~inside:true
       ~kind:`Scroll_down
     = None
  && not (List.mem "quit" (names ""))
  && List.mem "quit" (names "qu")
  && (match names "mo" with "model" :: _ -> true | _ -> false)

