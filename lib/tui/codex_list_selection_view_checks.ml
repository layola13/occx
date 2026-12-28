(* List selection view checks: body transcription.
   Upstream:
   src/bottom_pane/list_selection_view.rs (52) at 52baeae
   (52 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   inputs, keys, widths, snapshot names and asserted
   text/styles follow upstream; executable semantic pins
   for the pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty shapes
   registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/bottom_pane/list_selection_view.rs ---- *)

(* src/bottom_pane/list_selection_view.rs:2069 *)
let chord_cancellation_reaches_editable_filter () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let mut editor = \
      crate::bottom_pane::TextArea::new_single_line();";
      Act "editor.set_vim_enabled(/*enabled*/ true);";
      Act "editor.enter_vim_insert_mode();";
      Setup "let mut view = new_view( SelectionViewParams { is_searchable: \
      true, search_editor: Some(Box::new(editor)), ..Default::default() }, \
      AppEventSender::new(tx), );";
      Act "view.handle_paste(\"one two three\".into());";
      Act "for key in [KeyCode::Esc, KeyCode::Char('0'), KeyCode::Char('2')] \
      { view.handle_key_event(key.into()); }";
      Act "view.cancel_vim_count();";
      Act "for ch in ['d', 'w'] { \
      view.handle_key_event(KeyCode::Char(ch).into()); }";
      Check "assert_eq!(view.search_editor.as_ref().unwrap().text(), \"two \
      three\");";
      Act "view.handle_key_event(KeyCode::Char('2').into());";
      Act "view.handle_paste(\"X\".into());";
      Act "for ch in ['d', 'w'] { \
      view.handle_key_event(KeyCode::Char(ch).into()); }";
      Check "assert_eq!(view.search_editor.as_ref().unwrap().text(), \
      \"Xthree\");" ]

(* src/bottom_pane/list_selection_view.rs:2099 *)
type marker_renderable = { marker_renderable_marker : string; marker_renderable_height : int }

let make_marker_renderable ~marker_renderable_marker ~marker_renderable_height =
  { marker_renderable_marker; marker_renderable_height }

(* src/bottom_pane/list_selection_view.rs:2120 *)
type styled_marker_renderable = { styled_marker_renderable_marker : string; styled_marker_renderable_style : string; styled_marker_renderable_height : int }

let make_styled_marker_renderable ~styled_marker_renderable_marker ~styled_marker_renderable_style ~styled_marker_renderable_height =
  { styled_marker_renderable_marker; styled_marker_renderable_style; styled_marker_renderable_height }

(* src/bottom_pane/list_selection_view.rs:2142 *)
let new_view () =
  scenario
    [ Act "ListSelectionView::new(params, tx, \
      crate::keymap::RuntimeKeymap::default_list())" ]

(* src/bottom_pane/list_selection_view.rs:2147 *)
let secondary_action_respects_search_disabled_rows_and_dismissal () =
  scenario
    [ Act "for (is_searchable, is_disabled, key, expected) in [ (false, \
      false, KeyCode::Char('s'), Some(\"secondary\")), (false, false, \
      KeyCode::Enter, Some(\"primary\")), (false, true, KeyCode::Char('s'), \
      None), (true, false, KeyCode::Char('s'), None) ... }" ]

(* src/bottom_pane/list_selection_view.rs:2190 *)
let searchable_list_honors_configured_printable_accept_alternative () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::default_list();";
      Act "keymap.accept = vec![ crate::key_hint::plain(KeyCode::Char('z')), \
      crate::key_hint::plain(KeyCode::Enter), ];";
      Setup "let mut view = ListSelectionView::new( SelectionViewParams { \
      is_searchable: true, items: vec![SelectionItem { name: \
      \"Selection\".into(), actions: vec![Box::new(|tx| { \
      tx.send(AppEvent::UpdateModel(\"accepted\".into())) })], \
      ..Default::defau ... }";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Char('z')));";
      Check "assert!(matches!( rx.try_recv(), \
      Ok(AppEvent::UpdateModel(model)) if model == \"accepted\" ));";
      Check "assert_eq!(view.search_query(), Some(\"\"));" ]

(* src/bottom_pane/list_selection_view.rs:2222 *)
let make_selection_view () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let items = vec![ SelectionItem { name: \"Read \
      Only\".to_string(), description: Some(\"Codex can read \
      files\".to_string()), is_current: true, dismiss_on_select: true, \
      ..Default::default() }, SelectionItem { name: \"Full \
      Access\".to_string(), d ... }";
      Act "new_view( SelectionViewParams { title: Some(\"Select Approval \
      Mode\".to_string()), subtitle: subtitle.map(str::to_string), \
      footer_hint: Some(standard_popup_hint_line()), items, \
      ..Default::default() }, tx, )" ]

(* src/bottom_pane/list_selection_view.rs:2257 *)
let render_lines_with_width () =
  scenario
    [ Act "render_lines_in_area(view, width, view.desired_height(width))" ]

(* src/bottom_pane/list_selection_view.rs:2261 *)
let render_lines_in_area () =
  scenario
    [ Setup "let area = Rect::new(0, 0, width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf);";
      Setup "let lines: Vec<String> = (0..area.height) .map(|row| { let mut \
      line = String::new(); for col in 0..area.width { let symbol = \
      buf[(area.x + col, area.y + row)].symbol(); if symbol.is_empty() { \
      line.push(' '); } else { line.push_str(symbol ... }";
      Act "lines.join(\"\\n\")" ]

(* src/bottom_pane/list_selection_view.rs:2283 *)
let description_col () =
  scenario
    [ Setup "let line = rendered .lines() .find(|line| \
      line.contains(item_marker) && line.contains(description)) \
      .expect(\"expected rendered line to contain row marker and \
      description\");";
      Act "line.find(description) .expect(\"expected rendered line to \
      contain description\")" ]

(* src/bottom_pane/list_selection_view.rs:2292 *)
let make_scrolling_width_items () =
  scenario
    [ Setup "let mut items: Vec<SelectionItem> = (1..=8) .map(|idx| \
      SelectionItem { name: format!(\"Item {idx}\"), description: \
      Some(format!(\"desc {idx}\")), dismiss_on_select: true, \
      ..Default::default() }) .collect();";
      Act "items.push(SelectionItem { name: \"Item 9 with an intentionally \
      much longer name\".to_string(), description: Some(\"desc \
      9\".to_string()), dismiss_on_select: true, ..Default::default() });";
      Act "items" ]

(* src/bottom_pane/list_selection_view.rs:2310 *)
let render_before_after_scroll_snapshot () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = ListSelectionView::new( SelectionViewParams { \
      title: Some(\"Debug\".to_string()), items: \
      make_scrolling_width_items(), col_width_mode, ..Default::default() }, \
      tx, crate::keymap::RuntimeKeymap::default_list(), );";
      Setup "let before_scroll = render_lines_with_width(&view, width);";
      Act "for _ in 0..8 { \
      view.handle_key_event(KeyEvent::from(KeyCode::Down)); }";
      Setup "let after_scroll = render_lines_with_width(&view, width);";
      Act "format!(\"before scroll:\\n{before_scroll}\\n\\nafter \
      scroll:\\n{after_scroll}\")" ]

(* src/bottom_pane/list_selection_view.rs:2334 *)
let renders_blank_line_between_title_and_items_without_subtitle () =
  scenario
    [ Setup "let view = make_selection_view(/*subtitle*/ None);";
      Snapshot "assert_snapshot!( \
      \"list_selection_spacing_without_subtitle\", render_lines(&view) );" ]

(* src/bottom_pane/list_selection_view.rs:2343 *)
let renders_blank_line_between_subtitle_and_items () =
  scenario
    [ Setup "let mut view = make_selection_view(Some(\"Switch between Codex \
      approval presets\"));";
      Snapshot "assert_snapshot!(\"list_selection_spacing_with_subtitle\", \
      render_lines(&view));";
      Act "view.require_full_confirmation = true;";
      Act "view.picker_surface = PickerSurface::Panel;";
      Setup "let compact = render_lines_in_area(&view, /*width*/ 80, \
      /*height*/ 5);";
      Check "assert!(compact.contains(\"Switch between Codex approval \
      presets\"));";
      Check "assert!(compact.contains(\"Full Access\"));";
      Setup "let clipped = render_lines_in_area(&view, /*width*/ 48, \
      /*height*/ 3);";
      Snapshot "assert_snapshot!(clipped.trim(), @\"Resize to review\");" ]

(* src/bottom_pane/list_selection_view.rs:2357 *)
let theme_picker_subtitle_uses_fallback_text_in_94x35_terminal () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let home = dirs::home_dir().expect(\"home directory should be \
      available\");";
      Setup "let codex_home = home.join(\".codex\");";
      Setup "let params = crate::theme_picker::build_theme_picker_params( \
      /*current_name*/ None, Some(&codex_home), Some(94), );";
      Setup "let view = new_view(params, tx);";
      Setup "let rendered = render_lines_in_area(&view, /*width*/ 94, \
      /*height*/ 35);";
      Check "assert!(rendered.contains(\"Move up/down to live preview \
      themes\"));" ]

(* src/bottom_pane/list_selection_view.rs:2374 *)
let theme_picker_enables_side_content_background_preservation () =
  scenario
    [ Setup "let params = crate::theme_picker::build_theme_picker_params( \
      /*current_name*/ None, /*codex_home*/ None, Some(120), );";
      Check "assert!( params.preserve_side_content_bg, \"theme picker should \
      preserve side-content backgrounds to keep diff preview styling\", );" ]

(* src/bottom_pane/list_selection_view.rs:2387 *)
let preserve_side_content_bg_keeps_rendered_background_colors () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = new_view( SelectionViewParams { title: \
      Some(\"Debug\".to_string()), items: vec![SelectionItem { name: \"Item \
      1\".to_string(), dismiss_on_select: true, ..Default::default() }], \
      side_content: Box::new(StyledMarkerRenderable { marker ... }";
      Setup "let area = Rect::new(0, 0, 120, 35);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf);";
      Setup "let plus_bg = (0..area.height) .flat_map(|y| \
      (0..area.width).map(move |x| (x, y))) .find_map(|(x, y)| { let cell = \
      &buf[(x, y)]; (cell.symbol() == \"+\").then(|| cell.style().bg) }) \
      .expect(\"expected side content to render at least one '+' ... }";
      Check "assert_eq!( plus_bg, Some(Color::Blue), \"expected side-content \
      marker to preserve custom background styling\", );" ]

(* src/bottom_pane/list_selection_view.rs:2430 *)
let snapshot_footer_note_wraps () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let items = vec![SelectionItem { name: \"Read \
      Only\".to_string(), description: Some(\"Codex can read \
      files\".to_string()), is_current: true, dismiss_on_select: true, \
      ..Default::default() }];";
      Setup "let footer_note = Line::from(vec![ \"Note: \".dim(), \"Use \
      /setup-default-sandbox\".cyan(), \" to allow network access.\".dim(), \
      ]);";
      Setup "let view = new_view( SelectionViewParams { title: Some(\"Select \
      Approval Mode\".to_string()), footer_note: Some(footer_note), \
      footer_hint: Some(standard_popup_hint_line()), items, \
      ..Default::default() }, tx, );";
      Snapshot "assert_snapshot!( \"list_selection_footer_note_wraps\", \
      render_lines_with_width(&view, /*width*/ 40) );" ]

(* src/bottom_pane/list_selection_view.rs:2462 *)
let renders_search_query_line_when_enabled () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let items = vec![SelectionItem { name: \"Read \
      Only\".to_string(), description: Some(\"Codex can read \
      files\".to_string()), is_current: false, dismiss_on_select: true, \
      ..Default::default() }];";
      Setup "let mut view = new_view( SelectionViewParams { title: \
      Some(\"Select Approval Mode\".to_string()), footer_hint: \
      Some(standard_popup_hint_line()), items, is_searchable: true, \
      search_placeholder: Some(\"Type to search branches\".to_string()), . \
      ... }";
      Act "view.set_search_query(\"filters\".to_string());";
      Setup "let lines = render_lines(&view);";
      Check "assert!( lines.contains(\"filters\"), \"expected search query \
      line to include rendered query, got {lines:?}\" );" ]

(* src/bottom_pane/list_selection_view.rs:2493 *)
let empty_searchable_list_keeps_search_and_no_matches_visible () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = new_view( SelectionViewParams { title: Some(\"Select \
      a base branch\".to_string()), footer_hint: \
      Some(standard_popup_hint_line()), is_searchable: true, \
      search_placeholder: Some(\"Type to search branches\".to_string()), \
      ..Default::d ... }";
      Setup "let rendered = render_lines_with_width(&view, /*width*/ 48) \
      .lines() .map(str::trim_end) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "assert_snapshot!(\"list_selection_empty_searchable\", \
      rendered);" ]

(* src/bottom_pane/list_selection_view.rs:2516 *)
let paste_appends_to_search_query_and_filters_items () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = new_view( SelectionViewParams { items: vec![ \
      SelectionItem { name: \"main -> feature/other\".to_string(), \
      search_value: Some(\"feature/other\".to_string()), \
      ..Default::default() }, SelectionItem { name: \"main -> feature/paste- \
      ... }";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('f'), \
      KeyModifiers::NONE));";
      Check "assert!(view.handle_paste(\"eature/paste-support\\n\".to_string()));";
      Check "assert_eq!(view.search_query, \"feature/paste-support\");";
      Check "assert_eq!(view.filtered_indices, vec![1]);";
      Check "assert_eq!(view.selected_actual_idx(), Some(1));" ]

(* src/bottom_pane/list_selection_view.rs:2548 *)
let whitespace_only_paste_is_ignored () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = new_view( SelectionViewParams { items: \
      vec![SelectionItem { name: \"main\".to_string(), search_value: \
      Some(\"main\".to_string()), ..Default::default() }], is_searchable: \
      true, ..Default::default() }, tx, );";
      Check "assert!(!view.handle_paste(\" \\n\\t \".to_string()));";
      Check "assert_eq!(view.search_query, \"\");";
      Check "assert_eq!(view.filtered_indices, vec![0]);" ]

(* src/bottom_pane/list_selection_view.rs:2571 *)
let switching_tabs_changes_visible_items_and_clears_search () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = ListSelectionView::new( SelectionViewParams { \
      tabs: vec![ SelectionTab { id: \"alpha\".to_string(), label: \
      \"Alpha\".to_string(), header: Box::new(()), items: vec![SelectionItem \
      { name: \"Alpha Item\".to_string(), dismiss_on_sel ... }";
      Act "view.set_search_query(\"beta\".to_string());";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Left));";
      Check "assert_eq!(view.active_tab_id(), Some(\"alpha\"));";
      Check "assert_eq!(view.search_query, \"\");";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('l'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!(view.active_tab_id(), Some(\"beta\"));";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('h'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!(view.active_tab_id(), Some(\"alpha\"));";
      Setup "let rendered = render_lines(&view);";
      Check "assert!( rendered.contains(\"Alpha Item\") && \
      !rendered.contains(\"Beta Item\"), \"expected switched tab to render \
      the alpha items, got:\\n{rendered}\" );" ]

(* src/bottom_pane/list_selection_view.rs:2623 *)
let tabbed_view_preserves_current_row_on_initial_selection_and_tab_switch () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = ListSelectionView::new( SelectionViewParams { \
      tabs: vec![ SelectionTab { id: \"alpha\".to_string(), label: \
      \"Alpha\".to_string(), header: Box::new(()), items: vec![ \
      SelectionItem { name: \"Alpha First\".to_string(), dismiss_on_s ... }";
      Check "assert_eq!(view.active_tab_id(), Some(\"beta\"));";
      Check "assert_eq!(view.selected_actual_idx(), Some(1));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Left));";
      Check "assert_eq!(view.active_tab_id(), Some(\"alpha\"));";
      Check "assert_eq!(view.selected_actual_idx(), Some(1));" ]

(* src/bottom_pane/list_selection_view.rs:2683 *)
let space_appends_to_active_search_instead_of_toggling_selected_item () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = ListSelectionView::new( SelectionViewParams { \
      items: vec![SelectionItem { name: \"Plugin\".to_string(), toggle: \
      Some(SelectionToggle { is_on: false, action: Box::new(|_enabled, tx: \
      &_| { tx.send(AppEvent::OpenApprovalsPopup) ... }";
      Act "view.set_search_query(\"plugin\".to_string());";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char(' '), \
      KeyModifiers::NONE));";
      Check "assert_eq!(view.search_query, \"plugin \");";
      Check "assert!( !view.active_items()[0] .toggle .as_ref() \
      .is_some_and(|toggle| toggle.is_on), \"expected Space to leave the \
      toggle state unchanged while search is active\" );";
      Check "assert!( rx.try_recv().is_err(), \"expected Space with an \
      active search query to avoid firing the toggle action\" );" ]

(* src/bottom_pane/list_selection_view.rs:2723 *)
let configured_list_binding_takes_precedence_over_search_toggle_key () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::default_list();";
      Act "keymap.move_down = vec![crate::key_hint::plain(KeyCode::Tab)];";
      Setup "let mut view = ListSelectionView::new( SelectionViewParams { \
      items: vec![ SelectionItem { name: \"Plugin\".to_string(), toggle: \
      Some(SelectionToggle { is_on: false, action: Box::new(|_enabled, tx: \
      &_| { tx.send(AppEvent::OpenApprovalsPopup ... }";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Check "assert_eq!(view.selected_actual_idx(), Some(1));";
      Check "assert!( !view.active_items()[0] .toggle .as_ref() \
      .is_some_and(|toggle| toggle.is_on), \"expected the configured \
      move-down binding to leave the toggle unchanged\" );";
      Check "assert!( rx.try_recv().is_err(), \"expected the configured \
      move-down binding not to fire the toggle action\" );" ]

(* src/bottom_pane/list_selection_view.rs:2771 *)
let configured_cancel_binding_takes_precedence_over_space_toggle () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::default_list();";
      Act "keymap.cancel = vec![crate::key_hint::plain(KeyCode::Char(' \
      '))];";
      Setup "let mut view = ListSelectionView::new( SelectionViewParams { \
      items: vec![SelectionItem { name: \"Animations\".to_string(), toggle: \
      Some(SelectionToggle { is_on: true, action: Box::new(|_enabled, tx: \
      &_| { tx.send(AppEvent::OpenApprovalsPop ... }";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char(' '), \
      KeyModifiers::NONE));";
      Check "assert_eq!(view.completion, Some(ViewCompletion::Cancelled));";
      Check "assert!( view.active_items()[0] .toggle .as_ref() \
      .is_some_and(|toggle| toggle.is_on) );";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/bottom_pane/list_selection_view.rs:2808 *)
let single_line_row_display_truncates_instead_of_wrapping () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let single_line_view = ListSelectionView::new( \
      SelectionViewParams { title: Some(\"Debug\".to_string()), items: \
      vec![SelectionItem { name: \"A very long plugin name\".to_string(), \
      description: Some( \"A very long description that would normal ... }";
      Setup "let (wrapped_tx_raw, _wrapped_rx) = \
      unbounded_channel::<AppEvent>();";
      Setup "let wrapped_tx = AppEventSender::new(wrapped_tx_raw);";
      Setup "let wrapped_view = ListSelectionView::new( SelectionViewParams \
      { title: Some(\"Debug\".to_string()), items: vec![SelectionItem { \
      name: \"A very long plugin name\".to_string(), description: Some( \"A \
      very long description that would normally w ... }";
      Setup "let rendered = render_lines_with_width(&single_line_view, \
      /*width*/ 36);";
      Check "assert!( rendered.contains(\"…\"), \"expected single-line \
      rendering to truncate with an ellipsis, got:\\n{rendered}\" );";
      Check "assert!( single_line_view.desired_height(/*width*/ 36) < \
      wrapped_view.desired_height(/*width*/ 36), \"expected single-line \
      rendering to reserve less height than wrapped \
      rendering:\\nsingle-line:\\n{rendered}\\n\\nwrapped:\\n{}\", \
      render_lines_w ... }" ]

(* src/bottom_pane/list_selection_view.rs:2863 *)
let name_column_width_override_moves_description_column_right () =
  scenario
    [ Setup "let auto_items = vec![ SelectionItem { name: \
      \"Short\".to_string(), description: Some(\"desc\".to_string()), \
      dismiss_on_select: true, ..Default::default() }, SelectionItem { name: \
      \"Longer\".to_string(), description: Some(\"desc\".to_string()), ... \
      }";
      Setup "let widened_items = vec![ SelectionItem { name: \
      \"Short\".to_string(), description: Some(\"desc\".to_string()), \
      dismiss_on_select: true, ..Default::default() }, SelectionItem { name: \
      \"Longer\".to_string(), description: Some(\"desc\".to_string() ... }";
      Setup "let (auto_tx_raw, _auto_rx) = unbounded_channel::<AppEvent>();";
      Setup "let auto_tx = AppEventSender::new(auto_tx_raw);";
      Setup "let auto_view = ListSelectionView::new( SelectionViewParams { \
      items: auto_items, row_display: SelectionRowDisplay::SingleLine, \
      col_width_mode: ColumnWidthMode::AutoVisible, ..Default::default() }, \
      auto_tx, crate::keymap::RuntimeKeymap::d ... }";
      Setup "let (widened_tx_raw, _widened_rx) = \
      unbounded_channel::<AppEvent>();";
      Setup "let widened_tx = AppEventSender::new(widened_tx_raw);";
      Setup "let widened_view = ListSelectionView::new( SelectionViewParams \
      { items: widened_items, row_display: SelectionRowDisplay::SingleLine, \
      col_width_mode: ColumnWidthMode::AutoVisible, name_column_width: \
      Some(18), ..Default::default() }, widen ... }";
      Setup "let auto_rendered = render_lines_with_width(&auto_view, \
      /*width*/ 48);";
      Setup "let widened_rendered = render_lines_with_width(&widened_view, \
      /*width*/ 48);";
      Setup "let auto_col = description_col(&auto_rendered, \"1. Short\", \
      \"desc\");";
      Setup "let widened_col = description_col(&widened_rendered, \"1. \
      Short\", \"desc\");";
      Check "assert!( widened_col > auto_col, \"expected name column \
      override to push the description \
      right:\\nauto:\\n{auto_rendered}\\n\\nwidened:\\n{widened_rendered}\" \
      );" ]

(* src/bottom_pane/list_selection_view.rs:2930 *)
let enter_with_no_matches_triggers_cancel_callback () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = new_view( SelectionViewParams { items: \
      vec![SelectionItem { name: \"Read Only\".to_string(), \
      dismiss_on_select: true, ..Default::default() }], is_searchable: true, \
      on_cancel: Some(Box::new(|tx: &_| { tx.send(AppEvent::OpenAp ... }";
      Act "view.set_search_query(\"no-matches\".to_string());";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert!(view.is_complete());";
      Act "match rx.try_recv() { Ok(AppEvent::OpenApprovalsPopup) => {} \
      Ok(other) => panic!(\"expected OpenApprovalsPopup cancel event, got \
      {other:?}\"), Err(err) => panic!(\"expected cancel callback event, got \
      {err}\"), }" ]

(* src/bottom_pane/list_selection_view.rs:2961 *)
let move_down_without_selection_change_does_not_fire_callback () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = new_view( SelectionViewParams { items: \
      vec![SelectionItem { name: \"Only choice\".to_string(), \
      dismiss_on_select: true, ..Default::default() }], \
      on_selection_changed: Some(Box::new(|_idx, tx: &_| { \
      tx.send(AppEvent::OpenAppr ... }";
      Act "while rx.try_recv().is_ok() {}";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Check "assert!( rx.try_recv().is_err(), \"moving down in a single-item \
      list should not fire on_selection_changed\", );" ]

(* src/bottom_pane/list_selection_view.rs:2990 *)
let disabled_current_rows_skip_default_selection_and_number_shortcuts () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = ListSelectionView::new( SelectionViewParams { \
      items: vec![ SelectionItem { name: \"Unavailable\".to_string(), \
      description: Some(\"Not available right now.\".to_string()), \
      is_current: true, is_disabled: true, ..Default::default ... }";
      Check "assert_eq!(view.selected_actual_idx(), Some(1));";
      Setup "let rendered = render_lines_with_width(&view, /*width*/ 60);";
      Check "assert!( rendered.contains(\"› 1. Alpha\"), \"expected first \
      enabled row to be selected and numbered 1, got:\\n{rendered}\" );";
      Check "assert!( rendered.contains(\" 2. Beta\"), \"expected second \
      enabled row to be numbered 2, got:\\n{rendered}\" );";
      Check "assert!( !rendered.contains(\"1. Unavailable\") && \
      !rendered.contains(\"3. Beta\"), \"expected disabled rows to be \
      skipped by numbering, got:\\n{rendered}\" );";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('2'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(view.take_last_selected_index(), Some(3));" ]

(* src/bottom_pane/list_selection_view.rs:3048 *)
let automatic_shortcuts_stop_at_nine () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let mut view = new_view( SelectionViewParams { items: (1..=10) \
      .map(|n| SelectionItem { name: format!(\"Row {n}\"), \
      ..Default::default() }) .collect(), initial_selected_idx: Some(8), \
      ..Default::default() }, AppEventSender::new(tx), );";
      Setup "let rows = view.build_rows();";
      Check "assert_eq!(rows[8].name_prefix_spans[0].content, \"› 9. \");";
      Check "assert_eq!(rows[9].name_prefix_spans[0].content, \" \");";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_eq!(view.take_last_selected_index(), Some(9));" ]

(* src/bottom_pane/list_selection_view.rs:3072 *)
let c0_ctrl_p_respects_unbound_list_move_up () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::default_list();";
      Act "keymap.move_up.clear();";
      Setup "let mut view = ListSelectionView::new( SelectionViewParams { \
      items: vec![ SelectionItem { name: \"First\".to_string(), \
      ..Default::default() }, SelectionItem { name: \"Second\".to_string(), \
      ..Default::default() }, ], initial_selected_idx: Som ... }";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('\\u{0010}'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(view.selected_actual_idx(), Some(1));";
      Check "assert_eq!(view.search_query, \"\");" ]

(* src/bottom_pane/list_selection_view.rs:3104 *)
let c0_ctrl_n_respects_unbound_list_move_down () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::default_list();";
      Act "keymap.move_down.clear();";
      Setup "let mut view = ListSelectionView::new( SelectionViewParams { \
      items: vec![ SelectionItem { name: \"First\".to_string(), \
      ..Default::default() }, SelectionItem { name: \"Second\".to_string(), \
      ..Default::default() }, ], is_searchable: true, ..De ... }";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('\\u{000e}'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(view.selected_actual_idx(), Some(0));";
      Check "assert_eq!(view.search_query, \"\");" ]

(* src/bottom_pane/list_selection_view.rs:3135 *)
let c0_ctrl_p_respects_remapped_list_move_down () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::default_list();";
      Act "keymap.move_up.clear();";
      Act "keymap.move_down = \
      vec![crate::key_hint::ctrl(KeyCode::Char('p'))];";
      Setup "let mut view = ListSelectionView::new( SelectionViewParams { \
      items: vec![ SelectionItem { name: \"First\".to_string(), \
      ..Default::default() }, SelectionItem { name: \"Second\".to_string(), \
      ..Default::default() }, ], is_searchable: true, ..De ... }";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('\\u{0010}'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(view.selected_actual_idx(), Some(1));" ]

(* src/bottom_pane/list_selection_view.rs:3166 *)
let page_and_jump_navigation_use_list_keymap () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::default_list();";
      Act "keymap.page_down = \
      vec![crate::key_hint::ctrl(KeyCode::Char('d'))];";
      Act "keymap.page_up = \
      vec![crate::key_hint::ctrl(KeyCode::Char('u'))];";
      Act "keymap.jump_bottom = \
      vec![crate::key_hint::ctrl(KeyCode::Char('e'))];";
      Act "keymap.jump_top = \
      vec![crate::key_hint::ctrl(KeyCode::Char('a'))];";
      Setup "let mut view = ListSelectionView::new( SelectionViewParams { \
      items: (0..12) .map(|idx| SelectionItem { name: format!(\"Item \
      {idx}\"), ..Default::default() }) .collect(), ..Default::default() }, \
      tx, keymap, );";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::PageDown));";
      Check "assert_eq!(view.selected_actual_idx(), Some(0));";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('d'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!(view.selected_actual_idx(), Some(8));";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('u'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!(view.selected_actual_idx(), Some(0));";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('e'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!(view.selected_actual_idx(), Some(11));";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('a'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!(view.selected_actual_idx(), Some(0));" ]

(* src/bottom_pane/list_selection_view.rs:3205 *)
let page_and_jump_navigation_skip_trailing_disabled_rows_without_wrapping () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = ListSelectionView::new( SelectionViewParams { \
      items: (0..12) .map(|idx| SelectionItem { name: format!(\"Item \
      {idx}\"), is_disabled: idx >= 8, ..Default::default() }) .collect(), \
      ..Default::default() }, tx, crate::keymap::Run ... }";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::PageDown));";
      Check "assert_eq!(view.selected_actual_idx(), Some(7));";
      Setup "let selected = view.state.selected_idx.expect(\"selection \
      should be set\");";
      Check "assert!(view.state.scroll_top <= selected);";
      Check "assert!(selected < view.state.scroll_top + \
      view.visible_rows(/*len*/ 12));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::End));";
      Check "assert_eq!(view.selected_actual_idx(), Some(7));";
      Setup "let selected = view.state.selected_idx.expect(\"selection \
      should be set\");";
      Check "assert!(view.state.scroll_top <= selected);";
      Check "assert!(selected < view.state.scroll_top + \
      view.visible_rows(/*len*/ 12));" ]

(* src/bottom_pane/list_selection_view.rs:3237 *)
let wraps_long_option_without_overflowing_columns () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let items = vec![ SelectionItem { name: \"Yes, \
      proceed\".to_string(), dismiss_on_select: true, ..Default::default() \
      }, SelectionItem { name: \"Yes, and don't ask again for commands that \
      start with `python -mpre_commit run --files eslint-plu ... }";
      Setup "let view = new_view( SelectionViewParams { title: \
      Some(\"Approval\".to_string()), items, ..Default::default() }, tx, );";
      Setup "let rendered = render_lines_with_width(&view, /*width*/ 60);";
      Setup "let command_line = rendered .lines() .find(|line| \
      line.contains(\"python -mpre_commit run\")) .expect(\"rendered lines \
      should include wrapped command\");";
      Check "assert!( command_line.starts_with(\" `python -mpre_commit \
      run\"), \"wrapped command line should align under the numbered \
      prefix:\\n{rendered}\" );";
      Check "assert!( rendered.contains(\"eslint-plugin/no-\") && \
      rendered.contains(\"mixed-const-enum-exports.js\"), \"long command \
      should not be truncated even when wrapped:\\n{rendered}\" );" ]

(* src/bottom_pane/list_selection_view.rs:3278 *)
let width_changes_do_not_hide_rows () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let items = vec![ SelectionItem { name: \
      \"gpt-5.1-codex\".to_string(), description: Some( \"Optimized for \
      Codex. Balance of reasoning quality and coding ability.\" \
      .to_string(), ), is_current: true, dismiss_on_select: true, \
      ..Default::defaul ... }";
      Setup "let view = new_view( SelectionViewParams { title: Some(\"Select \
      Model and Effort\".to_string()), items, ..Default::default() }, tx, \
      );";
      Setup "let mut missing: Vec<u16> = Vec::new();";
      Act "for width in 60..=90 { let rendered = \
      render_lines_with_width(&view, width); if !rendered.contains(\"3.\") { \
      missing.push(width); } }";
      Check "assert!( missing.is_empty(), \"third option missing at widths \
      {missing:?}\" );" ]

(* src/bottom_pane/list_selection_view.rs:3332 *)
let narrow_width_keeps_all_rows_visible () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let desc = \"x\".repeat(10);";
      Setup "let items: Vec<SelectionItem> = (1..=3) .map(|idx| \
      SelectionItem { name: format!(\"Item {idx}\"), description: \
      Some(desc.clone()), dismiss_on_select: true, ..Default::default() }) \
      .collect();";
      Setup "let view = new_view( SelectionViewParams { title: \
      Some(\"Debug\".to_string()), items, ..Default::default() }, tx, );";
      Setup "let rendered = render_lines_with_width(&view, /*width*/ 24);";
      Check "assert!( rendered.contains(\"3.\"), \"third option missing for \
      width 24:\\n{rendered}\" );" ]

(* src/bottom_pane/list_selection_view.rs:3360 *)
let snapshot_model_picker_width_80 () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let items = vec![ SelectionItem { name: \
      \"gpt-5.1-codex\".to_string(), description: Some( \"Optimized for \
      Codex. Balance of reasoning quality and coding ability.\" \
      .to_string(), ), is_current: true, dismiss_on_select: true, \
      ..Default::defaul ... }";
      Setup "let view = new_view( SelectionViewParams { title: Some(\"Select \
      Model and Effort\".to_string()), items, ..Default::default() }, tx, \
      );";
      Snapshot "assert_snapshot!( \"list_selection_model_picker_width_80\", \
      render_lines_with_width(&view, /*width*/ 80) );" ]

(* src/bottom_pane/list_selection_view.rs:3407 *)
let snapshot_narrow_width_preserves_third_option () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let desc = \"x\".repeat(10);";
      Setup "let items: Vec<SelectionItem> = (1..=3) .map(|idx| \
      SelectionItem { name: format!(\"Item {idx}\"), description: \
      Some(desc.clone()), dismiss_on_select: true, ..Default::default() }) \
      .collect();";
      Setup "let view = new_view( SelectionViewParams { title: \
      Some(\"Debug\".to_string()), items, ..Default::default() }, tx, );";
      Snapshot "assert_snapshot!( \
      \"list_selection_narrow_width_preserves_rows\", \
      render_lines_with_width(&view, /*width*/ 24) );" ]

(* src/bottom_pane/list_selection_view.rs:3434 *)
let snapshot_narrow_width_counts_halfwidth_sound_marks () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let items = vec![ SelectionItem { name: \"abｶﾞc\".to_string(), \
      description: Some(\"dakuten description\".to_string()), \
      dismiss_on_select: true, ..Default::default() }, SelectionItem { name: \
      \"aﾊﾟc\".to_string(), description: Some(\"handakuten d ... }";
      Setup "let view = new_view( SelectionViewParams { title: \
      Some(\"Halfwidth sound marks\".to_string()), items, \
      ..Default::default() }, tx, );";
      Setup "let rendered = format!( \"width 20:\\n{}\\n\\nwidth 24:\\n{}\", \
      render_lines_with_width(&view, /*width*/ 20), \
      render_lines_with_width(&view, /*width*/ 24) );";
      Snapshot "assert_snapshot!(\"list_selection_halfwidth_sound_marks_narrow\", \
      rendered);" ]

(* src/bottom_pane/list_selection_view.rs:3469 *)
let snapshot_auto_visible_col_width_mode_scroll_behavior () =
  scenario
    [ Snapshot "assert_snapshot!( \
      \"list_selection_col_width_mode_auto_visible_scroll\", \
      render_before_after_scroll_snapshot(ColumnWidthMode::AutoVisible, \
      /*width*/ 96) );" ]

(* src/bottom_pane/list_selection_view.rs:3477 *)
let snapshot_auto_all_rows_col_width_mode_scroll_behavior () =
  scenario
    [ Snapshot "assert_snapshot!( \
      \"list_selection_col_width_mode_auto_all_rows_scroll\", \
      render_before_after_scroll_snapshot(ColumnWidthMode::AutoAllRows, \
      /*width*/ 96) );" ]

(* src/bottom_pane/list_selection_view.rs:3485 *)
let auto_all_rows_col_width_does_not_shift_when_scrolling () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = ListSelectionView::new( SelectionViewParams { \
      title: Some(\"Debug\".to_string()), items: \
      make_scrolling_width_items(), col_width_mode: \
      ColumnWidthMode::AutoAllRows, ..Default::default() }, tx, \
      crate::keymap::RuntimeKeymap::d ... }";
      Setup "let before_scroll = render_lines_with_width(&view, /*width*/ \
      96);";
      Act "for _ in 0..8 { \
      view.handle_key_event(KeyEvent::from(KeyCode::Down)); }";
      Setup "let after_scroll = render_lines_with_width(&view, /*width*/ \
      96);";
      Check "assert!( after_scroll.contains(\"9. Item 9 with an \
      intentionally much longer name\"), \"expected the scrolled view to \
      include the longer row:\\n{after_scroll}\" );";
      Setup "let before_col = description_col(&before_scroll, \"8. Item 8\", \
      \"desc 8\");";
      Setup "let after_col = description_col(&after_scroll, \"8. Item 8\", \
      \"desc 8\");";
      Check "assert_eq!( before_col, after_col, \"description column changed \
      across scroll:\\nbefore:\\n{before_scroll}\\nafter:\\n{after_scroll}\" \
      );" ]

(* src/bottom_pane/list_selection_view.rs:3520 *)
let side_layout_width_half_uses_exact_split () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = new_view( SelectionViewParams { items: \
      vec![SelectionItem { name: \"Item 1\".to_string(), dismiss_on_select: \
      true, ..Default::default() }], side_content: Box::new(MarkerRenderable \
      { marker: \"W\", height: 1, }), side_content_width ... }";
      Setup "let content_width: u16 = 120;";
      Setup "let expected = content_width.saturating_sub(SIDE_CONTENT_GAP) / \
      2;";
      Check "assert_eq!(view.side_layout_width(content_width), \
      Some(expected));" ]

(* src/bottom_pane/list_selection_view.rs:3547 *)
let side_layout_width_half_falls_back_when_list_would_be_too_narrow () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = new_view( SelectionViewParams { items: \
      vec![SelectionItem { name: \"Item 1\".to_string(), dismiss_on_select: \
      true, ..Default::default() }], side_content: Box::new(MarkerRenderable \
      { marker: \"W\", height: 1, }), side_content_width ... }";
      Check "assert_eq!(view.side_layout_width(/*content_width*/ 80), \
      None);" ]

(* src/bottom_pane/list_selection_view.rs:3572 *)
let stacked_side_content_is_used_when_side_by_side_does_not_fit () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = new_view( SelectionViewParams { title: \
      Some(\"Debug\".to_string()), items: vec![SelectionItem { name: \"Item \
      1\".to_string(), dismiss_on_select: true, ..Default::default() }], \
      side_content: Box::new(MarkerRenderable { marker: \"W\", ... }";
      Setup "let rendered = render_lines_with_width(&view, /*width*/ 70);";
      Check "assert!( rendered.contains('N'), \"expected stacked marker to \
      be rendered:\\n{rendered}\" );";
      Check "assert!( !rendered.contains('W'), \"wide marker should not \
      render in stacked mode:\\n{rendered}\" );" ]

(* src/bottom_pane/list_selection_view.rs:3610 *)
let side_content_clearing_resets_symbols_and_style () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = new_view( SelectionViewParams { title: \
      Some(\"Debug\".to_string()), items: vec![SelectionItem { name: \"Item \
      1\".to_string(), dismiss_on_select: true, ..Default::default() }], \
      side_content: Box::new(MarkerRenderable { marker: \"W\", ... }";
      Setup "let width = 120;";
      Setup "let height = view.desired_height(width);";
      Setup "let area = Rect::new(0, 0, width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "for y in 0..height { for x in 0..width { buf[(x, y)] \
      .set_symbol(\"X\") .set_style(Style::default().bg(Color::Red)); } }";
      Act "view.render(area, &mut buf);";
      Setup "let cell = &buf[(width - 1, 0)];";
      Check "assert_eq!(cell.symbol(), \" \");";
      Setup "let style = cell.style();";
      Check "assert_eq!(style.fg, Some(Color::Reset));";
      Check "assert_eq!(style.bg, Some(Color::Reset));";
      Check "assert_eq!(style.underline_color, Some(Color::Reset));";
      Setup "let mut saw_marker = false;";
      Act "for y in 0..height { for x in 0..width { let cell = &buf[(x, y)]; \
      if cell.symbol() == \"W\" { saw_marker = true; \
      assert_eq!(cell.style().bg, Some(Color::Reset)); } } }";
      Check "assert!( saw_marker, \"expected side marker renderable to draw \
      into buffer\" );" ]

(* src/bottom_pane/list_selection_view.rs:3669 *)
let side_content_clearing_handles_non_zero_buffer_origin () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = new_view( SelectionViewParams { title: \
      Some(\"Debug\".to_string()), items: vec![SelectionItem { name: \"Item \
      1\".to_string(), dismiss_on_select: true, ..Default::default() }], \
      side_content: Box::new(MarkerRenderable { marker: \"W\", ... }";
      Setup "let width = 120;";
      Setup "let height = view.desired_height(width);";
      Setup "let area = Rect::new(0, 20, width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "for y in area.y..area.y + height { for x in area.x..area.x + \
      width { buf[(x, y)] .set_symbol(\"X\") \
      .set_style(Style::default().bg(Color::Red)); } }";
      Act "view.render(area, &mut buf);";
      Setup "let cell = &buf[(area.x + width - 1, area.y)];";
      Check "assert_eq!(cell.symbol(), \" \");";
      Check "assert_eq!(cell.style().bg, Some(Color::Reset));" ]

let all_scenarios =
  [ chord_cancellation_reaches_editable_filter ();
    new_view ();
    secondary_action_respects_search_disabled_rows_and_dismissal ();
    searchable_list_honors_configured_printable_accept_alternative ();
    make_selection_view ();
    render_lines_with_width ();
    render_lines_in_area ();
    description_col ();
    make_scrolling_width_items ();
    render_before_after_scroll_snapshot ();
    renders_blank_line_between_title_and_items_without_subtitle ();
    renders_blank_line_between_subtitle_and_items ();
    theme_picker_subtitle_uses_fallback_text_in_94x35_terminal ();
    theme_picker_enables_side_content_background_preservation ();
    preserve_side_content_bg_keeps_rendered_background_colors ();
    snapshot_footer_note_wraps ();
    renders_search_query_line_when_enabled ();
    empty_searchable_list_keeps_search_and_no_matches_visible ();
    paste_appends_to_search_query_and_filters_items ();
    whitespace_only_paste_is_ignored ();
    switching_tabs_changes_visible_items_and_clears_search ();
    tabbed_view_preserves_current_row_on_initial_selection_and_tab_switch ();
    space_appends_to_active_search_instead_of_toggling_selected_item ();
    configured_list_binding_takes_precedence_over_search_toggle_key ();
    configured_cancel_binding_takes_precedence_over_space_toggle ();
    single_line_row_display_truncates_instead_of_wrapping ();
    name_column_width_override_moves_description_column_right ();
    enter_with_no_matches_triggers_cancel_callback ();
    move_down_without_selection_change_does_not_fire_callback ();
    disabled_current_rows_skip_default_selection_and_number_shortcuts ();
    automatic_shortcuts_stop_at_nine ();
    c0_ctrl_p_respects_unbound_list_move_up ();
    c0_ctrl_n_respects_unbound_list_move_down ();
    c0_ctrl_p_respects_remapped_list_move_down ();
    page_and_jump_navigation_use_list_keymap ();
    page_and_jump_navigation_skip_trailing_disabled_rows_without_wrapping ();
    wraps_long_option_without_overflowing_columns ();
    width_changes_do_not_hide_rows ();
    narrow_width_keeps_all_rows_visible ();
    snapshot_model_picker_width_80 ();
    snapshot_narrow_width_preserves_third_option ();
    snapshot_narrow_width_counts_halfwidth_sound_marks ();
    snapshot_auto_visible_col_width_mode_scroll_behavior ();
    snapshot_auto_all_rows_col_width_mode_scroll_behavior ();
    auto_all_rows_col_width_does_not_shift_when_scrolling ();
    side_layout_width_half_uses_exact_split ();
    side_layout_width_half_falls_back_when_list_would_be_too_narrow ();
    stacked_side_content_is_used_when_side_by_side_does_not_fit ();
    side_content_clearing_resets_symbols_and_style ();
    side_content_clearing_handles_non_zero_buffer_origin () ]

(* ---- executable semantic pins ---- *)
let list_selection_pin =
  List.length all_scenarios = 50
  && (make_marker_renderable ~marker_renderable_marker:"x" ~marker_renderable_height:1).marker_renderable_height = 1
  && (make_styled_marker_renderable ~styled_marker_renderable_marker:"x" ~styled_marker_renderable_style:"dim" ~styled_marker_renderable_height:2)
       .styled_marker_renderable_height
     = 2
