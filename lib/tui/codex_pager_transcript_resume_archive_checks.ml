(* codex pager transcript resume archive checks: body transcription.
   Upstream: pager_overlay transcript 30, resume_picker archive declarations 1-7
   at 52baeae (37 declarations), as ordered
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

(* ---- src/pager_overlay/transcript_tests.rs ---- *)

(* src/pager_overlay/transcript_tests.rs:11 *)
let testCell_decl =
  "struct TestCell { lines }"

(* src/pager_overlay/transcript_tests.rs:24 *)
let default_pager_keymap () =
  scenario
    [ Act "crate::keymap::RuntimeKeymap::defaults().pager.clone()" ]

(* src/pager_overlay/transcript_tests.rs:28 *)
let transcript_overlay () =
  scenario
    [ Act "TranscriptOverlay::new(cells, default_pager_keymap())" ]

(* src/pager_overlay/transcript_tests.rs:33 *)
let empty_pending_select_mode_closes_instead_of_retaining_overlay_focus () =
  scenario
    [ Setup "let mut overlay = transcript_overlay(Vec::new());";
      Act "overlay.begin_select_mode();";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, /*height*/ \
      8, );";
      Act "overlay.render(area, &mut Buffer::empty(area));";
      Check "assert!(overlay.is_done());" ]

(* src/pager_overlay/transcript_tests.rs:46 *)
let select_enter_closes_and_remapped_action_marks_in_the_inline_overlay () =
  scenario
    [ Setup "let cells = || { vec![Arc::new(TestCell { lines: vec![\"copy \
      me\".into()], }) as Arc<dyn HistoryCell>] };";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, /*height*/ \
      8, );";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut remapped = transcript_overlay(cells());";
      Setup "let config = serde_json::from_value(serde_json::json!({ \
      \"global\": {\"find_transcript\": \"v\"}, \"pager\": \
      {\"close_transcript\": \"4\"} }))?;";
      Setup "let keymap = \
      crate::keymap::RuntimeKeymap::from_config(&config).expect(\"configured \
      select shortcut\");";
      Act "remapped.set_keymap_bindings(&keymap);";
      Act "remapped.render(area, &mut Buffer::empty(area));";
      Act "remapped.begin_select_mode();";
      Act "remapped.handle_event(&mut tui, \
      TuiEvent::Key(KeyCode::Char('v').into()))?;";
      Check "assert_eq!( \
      remapped.view.selected_text(&remapped.cells).as_deref(), \
      Some(\"c\") );";
      Act "remapped.handle_event(&mut tui, \
      TuiEvent::Key(KeyCode::Char('4').into()))?;";
      Check "assert!(remapped.is_done());";
      Setup "let mut find = transcript_overlay(cells());";
      Act "find.set_keymap_bindings(&keymap);";
      Act "find.render(area, &mut Buffer::empty(area));";
      Act "find.begin_search();";
      Check "assert!(find.view.is_search_editing());";
      Check "assert!(!find.view.is_select_mode());";
      Check "assert!(custom.view.is_search_editing());";
      Check "assert!(enter.is_done());";
      Check "assert!( ordinary .view .begin_copy_mode(&ordinary.cells, \
      /*guard*/ None) );";
      Check "if let Some((id, close_overlay)) = ordinary.pending_follow_close { \
      assert!(close_overlay); ordinary.browsing_footer = None; \
      ordinary.finish_pending_copy(&(id, \
      Ok(crate::clipboard_copy::CopyStatus::Confirmed))); }";
      Check "assert!(ordinary.is_done());" ]

(* src/pager_overlay/transcript_tests.rs:128 *)
let copy_notice_completes_without_a_selection_and_ignores_stale_results () =
  scenario
    [ Act "use crate::clipboard_copy::CopyStatus;";
      Setup "let mut overlay = transcript_overlay(Vec::new());";
      Setup "let area = Rect::new(0, 0, 48, 8);";
      Setup "let status = Rect::new(0, 4, 48, 1);";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "overlay.show_copy_notice(Ok(CopyStatus::Pending(7)));";
      Act "overlay.finish_pending_copy(&(6, Err(\"stale\".into())));";
      Act "overlay.render(area, &mut buffer);";
      Setup "let pending = buffer_to_text(&buffer, status);";
      Act "overlay.finish_pending_copy(&(7, Err(\"clipboard \
      unavailable\".into())));";
      Act "overlay.render(area, &mut buffer);";
      Setup "let failure = buffer_to_text(&buffer, status);";
      Act "overlay.show_copy_notice(Ok(CopyStatus::Pending(8)));";
      Act "overlay.finish_pending_copy(&(8, Ok(CopyStatus::Confirmed)));";
      Act "overlay.render(area, &mut buffer);";
      Setup "let success = buffer_to_text(&buffer, status);";
      Snapshot "insta::assert_snapshot!(format!(\"{pending}{failure}{success}\"), \
      @\" Copying selection… Copy failed: clipboard unavailable Copied \
      selection to clipboard \");";
      Check "assert!(!overlay.is_done());" ]

(* src/pager_overlay/transcript_tests.rs:154 *)
let scrolling_prepend_and_resize_preserve_reading_content () =
  scenario
    [ Setup "let cells = (0..30) .map(|index| { Arc::new(TestCell { lines: \
      vec![format!(\"line {index}\").into()], }) as Arc<dyn HistoryCell> \
      }) .collect();";
      Setup "let mut overlay = transcript_overlay(cells);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, /*height*/ \
      12, );";
      Act "overlay.render(area, &mut Buffer::empty(area));";
      Act "overlay.view.jump_to_entry(&overlay.cells, /*index*/ 12);";
      Setup "let mut before = Buffer::empty(area);";
      Act "overlay.render(area, &mut before);";
      Act "overlay.prepend(vec![Arc::new(TestCell { lines: \
      vec![\"older\".into()], })]);";
      Setup "let mut after = Buffer::empty(area);";
      Act "overlay.render(area, &mut after);";
      Check "assert_eq!(after, before);";
      Setup "let narrow = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 24, /*height*/ \
      9, );";
      Setup "let mut resized = Buffer::empty(narrow);";
      Act "overlay.render(narrow, &mut resized);";
      Check "assert!(buffer_to_text(&resized, narrow).contains(\"line 12\"));";
      Check "assert!(!overlay.is_scrolled_to_bottom());" ]

(* src/pager_overlay/transcript_tests.rs:186 *)
let repeated_prepend_keeps_fork_lineage_first () =
  scenario
    [ Setup "let lineage: Arc<dyn HistoryCell> = \
      Arc::new(history_cell::ForkedThreadHistoryCell( \
      history_cell::PlainHistoryCell::new(vec![\"fork \
      lineage\".into()]), ));";
      Setup "let mut overlay = transcript_overlay(vec![ Arc::clone(&lineage), \
      Arc::new(TestCell { lines: vec![\"recent\".into()], }), ]);";
      Setup "let older = overlay.prepend(vec![Arc::new(TestCell { lines: \
      vec![\"older\".into()], })]);";
      Setup "let oldest = overlay.prepend(vec![Arc::new(TestCell { lines: \
      vec![\"oldest\".into()], })]);";
      Check "assert_eq!((older, oldest), (1, 1));";
      Check "assert!(Arc::ptr_eq(&overlay.cells[0], &lineage));" ]

(* src/pager_overlay/transcript_tests.rs:209 *)
let activity_hint_uses_the_configured_pager_jump_binding () =
  scenario
    [ Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let mut snapshots = Vec::new();";
      Check "for (label, binding) in [ (\"default\", \
      Some(key_hint::plain(KeyCode::End))), (\"remapped\", \
      Some(key_hint::plain(KeyCode::F(8)))), (\"unbound\", None), ] { \
      let mut keymap = default_pager_keymap(); keymap.jump_bottom = \
      binding.into_iter().collect(); let mut overl...";
      Snapshot "assert_snapshot!(snapshots.join(\"\\n\"), @\" default: New \
      activity · end latest remapped: New activity · f8 latest unbound: \
      New activity \");";
      Act "Ok(())" ]

(* src/pager_overlay/transcript_tests.rs:268 *)
let pager_bindings_use_rendered_page_height_and_keep_control_f_navigation () =
  scenario
    [ Setup "let mut overlay = transcript_overlay( (0..40) .map(|index| { \
      Arc::new(TestCell { lines: vec![format!(\"line {index}\").into()], \
      }) as Arc<dyn HistoryCell> }) .collect(), );";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, /*height*/ \
      11, );";
      Act "overlay.render(area, &mut Buffer::empty(area));";
      Act "overlay.view.jump_to_entry(&overlay.cells, /*index*/ 8);";
      Setup "let mut initial = Buffer::empty(area);";
      Act "overlay.render(area, &mut initial);";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "for key in [ KeyEvent::new(KeyCode::Char('f'), \
      crossterm::event::KeyModifiers::CONTROL), \
      KeyEvent::new(KeyCode::PageUp, \
      crossterm::event::KeyModifiers::NONE), ] { \
      overlay.handle_event(&mut tui, TuiEvent::Key(key))?; \
      overlay.render(area, &mut Buffer::empty(a...";
      Setup "let mut restored = Buffer::empty(area);";
      Act "overlay.render(area, &mut restored);";
      Check "assert_eq!(restored, initial);";
      Check "assert!(!overlay.view.has_active_interaction());";
      Act "Ok(())" ]

(* src/pager_overlay/transcript_tests.rs:301 *)
let focus_loss_stops_edge_drag_and_preserves_selection_after_focus_returns () =
  scenario
    [ Act "use crossterm::event::KeyModifiers;";
      Act "use crossterm::event::MouseButton;";
      Act "use crossterm::event::MouseEvent;";
      Act "use crossterm::event::MouseEventKind;";
      Act "use ratatui::layout::Size;";
      Setup "let mut overlay = transcript_overlay(vec![Arc::new(TestCell { \
      lines: (0..30).map(|row| format!(\"row \
      {row:02}\").into()).collect(), })]);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, /*height*/ \
      12, );";
      Act "overlay.render(area, &mut Buffer::empty(area));";
      Act "overlay.view.jump_to_entry(&overlay.cells, /*index*/ 0);";
      Act "overlay.render(area, &mut Buffer::empty(area));";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.terminal.resize(Size::new(area.width, area.height))?;";
      Act "for (kind, column, row) in [ \
      (MouseEventKind::Down(MouseButton::Left), 0, 2), \
      (MouseEventKind::Drag(MouseButton::Left), 6, 7), ] { \
      overlay.handle_event( &mut tui, TuiEvent::Mouse(MouseEvent { kind, \
      column, row, modifiers: KeyModifiers::NONE, }), )?; }";
      Check "assert!(overlay.view.tick_selection(&overlay.cells));";
      Setup "let mut before = Buffer::empty(area);";
      Act "overlay.render(area, &mut before);";
      Check "assert_eq!( selected.as_deref(), Some(\"row 01\\nrow 02\\nrow \
      03\\nrow 04\\nrow 05\\nrow 06\\nrow 07\") );";
      Check "assert_eq!(repainted, before);";
      Check "for event in [ TuiEvent::Resume, TuiEvent::FocusLost, \
      TuiEvent::Draw, TuiEvent::FocusGained, TuiEvent::Draw, ] { let \
      resumed = matches!(event, TuiEvent::Resume); \
      tui.screen_size_for_event(&event)?; overlay.handle_event(&mut tui, \
      event)?; if resumed { let re...";
      Snapshot "assert_snapshot!(buffer_to_text(&before, content_and_status), @\" \
      row 01 row 02 row 03 row 04 row 05 row 06 row 07 enter copy & \
      follow · esc clear \");";
      Check "assert_eq!(overlay.view.selected_text(&overlay.cells), None);";
      Check "assert!(overlay.is_scrolled_to_bottom());";
      Check "assert_eq!(overlay.view.selected_text(&overlay.cells), None);";
      Check "assert!(buffer_to_text(&after, area).contains(\"new output\"));" ]

(* src/pager_overlay/transcript_tests.rs:407 *)
let opening_find_retains_the_selected_mutable_revision () =
  scenario
    [ Setup "let cell = history_cell::DynamicToolCallCell::from_item( \
      codex_app_server_protocol::ThreadItemPayload::DynamicToolCall { \
      id: \"tool\".into(), namespace: None, tool: \"inspect\".into(), \
      arguments: serde_json::json!({}), status: \
      codex_app_server_protocol::Dynamic...";
      Setup "let mut overlay = \
      transcript_overlay(vec![Arc::new(cell.clone())]);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 60, /*height*/ \
      12, );";
      Setup "let mut before = Buffer::empty(area);";
      Act "overlay.render(area, &mut before);";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "overlay.handle_event( &mut tui, \
      TuiEvent::Key(KeyEvent::new(KeyCode::Char(' '), \
      KeyModifiers::CONTROL)), )?;";
      Act "cell.mark_interrupted();";
      Act "overlay.handle_event( &mut tui, \
      TuiEvent::Key(KeyEvent::new(KeyCode::F(3), KeyModifiers::NONE)), \
      )?;";
      Check "assert!(overlay.view.is_search_editing());";
      Act "overlay.handle_event( &mut tui, \
      TuiEvent::Key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE)), \
      )?;";
      Setup "let mut after = Buffer::empty(area);";
      Act "overlay.render(area, &mut after);";
      Setup "let content = Rect::new( /*x*/ 0, /*y*/ 1, /*width*/ 60, \
      /*height*/ 7, );";
      Check "assert_eq!( buffer_to_text(&after, content), \
      buffer_to_text(&before, content) );";
      Act "Ok(())" ]

(* src/pager_overlay/transcript_tests.rs:454 *)
let buffer_to_text () =
  scenario
    [ Setup "let mut out = String::new();";
      Act "for y in area.y..area.bottom() { for x in area.x..area.right() { \
      let symbol = buf[(x, y)].symbol(); if symbol.is_empty() { \
      out.push(' '); } else { out.push(symbol.chars().next().unwrap_or(' \
      ')); } } // Trim trailing spaces for stability. while \
      out.ends_with...";
      Act "out" ]

(* src/pager_overlay/transcript_tests.rs:475 *)
let jump_top_requests_older_history_from_the_bottom () =
  scenario
    [ Setup "let mut overlay = transcript_overlay(vec![Arc::new(TestCell { \
      lines: vec![Line::from(\"recent\")], })]);";
      Setup "let home = KeyEvent::new(KeyCode::Home, \
      crossterm::event::KeyModifiers::NONE);";
      Check "assert!(overlay.should_load_older(home));";
      Check "assert!(overlay.should_load_from_start(home));";
      Check "assert!(!overlay.should_load_from_start(KeyEvent::new( \
      KeyCode::PageUp, crossterm::event::KeyModifiers::NONE, )));" ]

(* src/pager_overlay/transcript_tests.rs:491 *)
let paged_yank_copies_once_unless_canceled_or_failed () =
  scenario
    [ Act "use crate::clipboard_copy::worker::PasteSource;";
      Act "enum Page { Ready, Canceled(KeyCode), Failed, } for page in [ \
      Page::Ready, Page::Canceled(KeyCode::Esc), \
      Page::Canceled(KeyCode::Char('l')), Page::Failed, ] { let mut tui \
      = crate::tui::test_support::make_test_tui()?; let mut overlay = \
      transcript_overlay(vec..." ]

(* src/pager_overlay/transcript_tests.rs:552 *)
let jump_top_holds_the_visible_page_until_all_history_arrives () =
  scenario
    [ Setup "let mut overlay = transcript_overlay(vec![Arc::new(TestCell { \
      lines: (0..8).map(|index| format!(\"line \
      {index}\").into()).collect(), })]);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 27, /*height*/ \
      8, );";
      Setup "let content = Rect::new( /*x*/ 0, /*y*/ 1, /*width*/ 27, \
      /*height*/ 3, );";
      Setup "let content_and_status = Rect::new( /*x*/ 0, /*y*/ 1, /*width*/ \
      27, /*height*/ 4, );";
      Act "overlay.set_history_state(TranscriptHistoryState::Partial);";
      Setup "let mut initial = Buffer::empty(area);";
      Act "overlay.render(area, &mut initial);";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let home = KeyEvent::new(KeyCode::Home, \
      crossterm::event::KeyModifiers::NONE);";
      Act "overlay.handle_event(&mut tui, TuiEvent::Key(home))?;";
      Setup "let mut pending = Buffer::empty(area);";
      Act "overlay.render(area, &mut pending);";
      Snapshot "assert_snapshot!(buffer_to_text(&pending, content_and_status), @\" \
      line 5 line 6 line 7 ↑ Loading… · end latest \");";
      Check "for label in [\"earlier\", \"oldest\"] { \
      overlay.prepend(vec![Arc::new(TestCell { lines: [\"zero\", \
      \"one\", \"two\"] .map(|row| format!(\"{label} {row}\").into()) \
      .into(), })]); overlay.handle_event(&mut tui, \
      TuiEvent::Key(home))?; overlay.render(area, &mut pending);...";
      Act "overlay.set_history_state(TranscriptHistoryState::Complete);";
      Setup "let mut complete = Buffer::empty(area);";
      Act "overlay.render(area, &mut complete);";
      Snapshot "assert_snapshot!(buffer_to_text(&complete, content_and_status), \
      @\" oldest zero oldest one oldest two end latest \");";
      Act "overlay.handle_event( &mut tui, TuiEvent::Key(KeyEvent::new( \
      KeyCode::End, crossterm::event::KeyModifiers::NONE, )), )?;";
      Act "overlay.handle_event(&mut tui, TuiEvent::Key(home))?;";
      Act "overlay.render(area, &mut pending);";
      Check "assert_eq!(pending, complete);";
      Act "Ok(())" ]

(* src/pager_overlay/transcript_tests.rs:619 *)
let highlighting_reveals_prompt_body_when_only_padding_is_visible () =
  scenario
    [ Setup "let mut overlay = transcript_overlay(vec![ \
      Arc::new(history_cell::new_user_prompt( \"first prompt\".into(), \
      Vec::new(), Vec::new(), Vec::new(), )), \
      Arc::new(history_cell::PlainHistoryCell::new(vec![ \"tail \
      one\".into(), \"tail two\".into(), \"tail three\".into(), ]...";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 120, /*height*/ \
      10, );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "overlay.render(area, &mut buf);";
      Check "assert!(!buffer_to_text(&buf, area).contains(\"first prompt\"));";
      Act "overlay.set_highlight_cell(Some(0));";
      Setup "let mut buf = Buffer::empty(area);";
      Act "overlay.render(area, &mut buf);";
      Setup "let text = buffer_to_text(&buf, area);";
      Check "assert!(text.contains(\"first prompt\"), \"{text}\");";
      Setup "let highlighted = buf .content() .iter() .filter(|cell| \
      cell.modifier.contains(ratatui::style::Modifier::REVERSED)) \
      .map(ratatui::buffer::Cell::symbol) .collect::<String>();";
      Check "assert_eq!(highlighted, \"first prompt\");" ]

(* src/pager_overlay/transcript_tests.rs:654 *)
let transcript_overlay_snapshots_paginated_history_states () =
  scenario
    [ Setup "let mut overlay = transcript_overlay(vec![Arc::new(TestCell { \
      lines: vec![Line::from(\"recent transcript\")], })]);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 72, /*height*/ \
      10, );";
      Setup "let mut snapshots = String::new();";
      Act "for (name, state) in [ (\"loading\", \
      TranscriptHistoryState::LoadingOlder), (\"partial\", \
      TranscriptHistoryState::Partial), (\"failed\", \
      TranscriptHistoryState::Failed), (\"complete\", \
      TranscriptHistoryState::Complete), ] { \
      overlay.set_history_state(state); let mut...";
      Snapshot "assert_snapshot!(\"transcript_overlay_paginated_history_states\", \
      snapshots);" ]

(* src/pager_overlay/transcript_tests.rs:679 *)
let reaching_the_loaded_top_reveals_only_the_next_page_with_reduced_motion () =
  scenario
    [ Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let page = |text: &'static str| \
      Arc::new(history_cell::PlainHistoryCell::new(vec![text.into(); \
      8]));";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 34, /*height*/ \
      11, );";
      Setup "let state = TranscriptHistoryState::Partial;";
      Setup "let draw = |overlay: &mut TranscriptOverlay| { let mut frame = \
      Buffer::empty(area); overlay.render(area, &mut frame); \
      buffer_to_text(&frame, area) };";
      Check "for (action, first, expected) in [ (\"reveal\", \"recent\", \
      \"earlier\"), (\"select\", \"recent\", \"recent\"), (\"fork\", \
      \"Warning\", \"earlier\"), ] { let mut cells: Vec<Arc<dyn \
      HistoryCell>> = Vec::new(); if action == \"fork\" { \
      cells.push(Arc::new(history_cell::StartupWar...";
      Act "Ok(())" ]

(* src/pager_overlay/transcript_tests.rs:749 *)
let transcript_overlay_preserves_semantic_web_links () =
  scenario
    [ Setup "let destination = \"https://example.com/a/very/long/path\";";
      Setup "let mut overlay = \
      transcript_overlay(vec![Arc::new(history_cell::AgentMarkdownCell::new( \
      destination.to_string(), std::path::Path::new(\"/tmp\"), ))]);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 24, /*height*/ \
      10, );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "overlay.render(area, &mut buf);";
      Check "assert!(area.positions().any(|position| { buf[position] .symbol() \
      .contains(&format!(\"\\x1b]8;;{destination}\\x07\")) }));" ]

(* src/pager_overlay/transcript_tests.rs:770 *)
let transcript_overlay_preserves_live_tail_when_prepending_history () =
  scenario
    [ Setup "let mut overlay = transcript_overlay(vec![Arc::new(TestCell { \
      lines: vec![Line::from(\"recent\")], })]);";
      Act "overlay.sync_live_tail( /*width*/ 40, Some(ActiveCellTranscriptKey \
      { cacheable: true, revision: 1, is_stream_continuation: false, \
      animation_tick: None, }), |_| Some(vec![HyperlinkLine::from(\"live \
      tail\")]), );";
      Act "overlay.prepend(vec![Arc::new(TestCell { lines: \
      vec![Line::from(\"older\")], })]);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, /*height*/ \
      10, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "overlay.render(area, &mut buffer);";
      Setup "let rendered = buffer_to_text(&buffer, area);";
      Check "assert!(rendered.contains(\"older\"));";
      Check "assert!(rendered.contains(\"recent\"));";
      Check "assert!(rendered.contains(\"live tail\"));" ]

(* src/pager_overlay/transcript_tests.rs:800 *)
let transcript_overlay_absorbs_older_tail_into_live_without_duplicate_cells () =
  scenario
    [ Setup "let header: Arc<dyn HistoryCell> = \
      Arc::new(history_cell::SessionHeaderHistoryCell::new( \"test \
      model\".to_owned(), /*reasoning_effort*/ None, \
      std::path::PathBuf::from(\"/project\"), \"test\", ));";
      Setup "let mut overlay = transcript_overlay(vec![Arc::clone(&header)]);";
      Setup "let key = ActiveCellTranscriptKey { cacheable: true, revision: 1, \
      is_stream_continuation: false, animation_tick: None, };";
      Act "overlay.sync_live_tail(/*width*/ 40, Some(key), |_| { \
      Some(vec![HyperlinkLine::from(\"current group\")]) });";
      Act "overlay.prepend(vec![Arc::new(TestCell { lines: vec![\"older \
      group\".into()], })]);";
      Act "overlay.set_highlight_cell(Some(1));";
      Act "overlay.absorb_tail_into_live(/*previous_revision*/ 1, \
      /*hydrated_revision*/ 2);";
      Act "overlay.sync_live_tail( /*width*/ 40, Some(ActiveCellTranscriptKey \
      { revision: 2, ..key }), |_| \
      Some(vec![HyperlinkLine::from(\"hydrated group\")]), );";
      Check "assert_eq!(overlay.cells.len(), 1);";
      Check "assert!(Arc::ptr_eq(&overlay.cells[0], &header));";
      Check "assert_eq!(overlay.highlight_cell, Some(1));";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, /*height*/ \
      10, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "overlay.render(area, &mut buffer);";
      Setup "let rendered = buffer_to_text(&buffer, area);";
      Check "assert!(rendered.contains(\"hydrated group\"));";
      Check "assert!(!rendered.contains(\"older group\"));";
      Check "assert!(!rendered.contains(\"New activity\"));" ]

(* src/pager_overlay/transcript_tests.rs:843 *)
let transcript_overlay_live_tail_preserves_semantic_web_links () =
  scenario
    [ Setup "let destination = \"https://example.com/a/streamed/path\";";
      Setup "let cell = \
      history_cell::AgentMarkdownCell::new(destination.to_string(), \
      std::path::Path::new(\"/tmp\"));";
      Setup "let mut overlay = transcript_overlay(Vec::new());";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 24, /*height*/ \
      10, );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "overlay.sync_live_tail( area.width, Some(ActiveCellTranscriptKey { \
      cacheable: true, revision: 1, is_stream_continuation: false, \
      animation_tick: None, }), |width| \
      Some(cell.transcript_hyperlink_lines(width)), );";
      Act "overlay.render(area, &mut buf);";
      Check "assert!(area.positions().any(|position| { buf[position] .symbol() \
      .contains(&format!(\"\\x1b]8;;{destination}\\x07\")) }));" ]

(* src/pager_overlay/transcript_tests.rs:873 *)
let transcript_overlay_reuses_identical_live_keys_only_when_cacheable () =
  scenario
    [ Setup "let mut overlay = transcript_overlay(vec![Arc::new(TestCell { \
      lines: vec![Line::from(\"alpha\")], })]);";
      Setup "let calls = std::cell::Cell::new(/*value*/ 0usize);";
      Setup "let key = ActiveCellTranscriptKey { cacheable: true, revision: 1, \
      is_stream_continuation: false, animation_tick: None, };";
      Act "overlay.sync_live_tail(/*width*/ 40, Some(key), |_| { \
      calls.set(calls.get() + 1); \
      Some(vec![HyperlinkLine::from(\"tail\")]) });";
      Act "overlay.sync_live_tail(/*width*/ 40, Some(key), |_| { \
      calls.set(calls.get() + 1); \
      Some(vec![HyperlinkLine::from(\"tail2\")]) });";
      Check "assert_eq!(calls.get(), 1);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, /*height*/ \
      10, );";
      Setup "let up = TuiEvent::Key(KeyCode::Up.into());";
      Act "overlay.render(area, &mut Buffer::empty(area));";
      Check "assert!(overlay.can_scroll_without_refresh(&up, Some(key)));";
      Setup "let mutable = ActiveCellTranscriptKey { cacheable: false, ..key };";
      Act "overlay.sync_live_tail(area.width, Some(mutable), |_| { \
      Some(vec![HyperlinkLine::from(\"changing tail\")]) });";
      Act "overlay.render(area, &mut Buffer::empty(area));";
      Check "assert!(!overlay.can_scroll_without_refresh(&up, Some(mutable)));" ]

(* src/pager_overlay/transcript_tests.rs:916 *)
let transcript_overlay_history_rebuild_preserves_only_the_live_tail () =
  scenario
    [ Snapshot "for replace in [false, true] { for tail in [ None, \
      Some(Vec::new()), Some(vec![HyperlinkLine::from(\"live\")]), ] { \
      let mut overlay = transcript_overlay( [\"first\", \"last\"] \
      .map(|line| { Arc::new(TestCell { lines: vec![line.into()], }) as \
      Arc<dyn HistoryCell>..." ]

(* src/pager_overlay/transcript_tests.rs:970 *)
let transcript_overlay_consolidation_remaps_highlight_inside_range () =
  scenario
    [ Setup "let mut overlay = transcript_overlay( (0..6) .map(|i| { \
      Arc::new(TestCell { lines: vec![Line::from(format!(\"line{i}\"))], \
      }) as Arc<dyn HistoryCell> }) .collect(), );";
      Act "overlay.set_highlight_cell(Some(3));";
      Act "overlay.consolidate_cells( 2..5, Arc::new(TestCell { lines: \
      vec![Line::from(\"consolidated\")], }), );";
      Check "assert_eq!( overlay.highlight_cell, Some(2), \"highlight inside \
      consolidated range should point to replacement cell\", );" ]

(* src/pager_overlay/transcript_tests.rs:997 *)
let transcript_overlay_consolidation_remaps_highlight_after_range () =
  scenario
    [ Setup "let mut overlay = transcript_overlay( (0..7) .map(|i| { \
      Arc::new(TestCell { lines: vec![Line::from(format!(\"line{i}\"))], \
      }) as Arc<dyn HistoryCell> }) .collect(), );";
      Act "overlay.set_highlight_cell(Some(6));";
      Act "overlay.prepend(vec![Arc::new(TestCell { lines: \
      vec![\"older\".into()], })]);";
      Act "overlay.regroup_cells( 3..6, Arc::new(TestCell { lines: \
      vec![Line::from(\"consolidated\")], }), );";
      Check "assert_eq!( overlay.highlight_cell, Some(5), \"highlight after \
      consolidated range should shift left by removed cells\", );";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, /*height*/ \
      7, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "overlay.render(area, &mut buffer);";
      Setup "let selected = buffer .content() .iter() .filter(|cell| \
      cell.modifier.contains(ratatui::style::Modifier::REVERSED)) \
      .map(ratatui::buffer::Cell::symbol) .collect::<String>();";
      Check "assert_eq!(selected, \"line6\");" ]

(* src/pager_overlay/transcript_tests.rs:1039 *)
let completing_agent_and_plan_streams_preserves_reading_in_later_fragments () =
  scenario
    [ Act "use crate::history_cell::HistoryRenderMode;";
      Act "use crate::streaming::controller::PlanStreamController;";
      Act "use crate::streaming::controller::StreamController;";
      Setup "let cwd = std::path::Path::new(\"/workspace\");";
      Setup "let source = (0..12) .map(|index| { format!(\"Passage {index:02} \
      alpha beta gamma delta epsilon zeta theta.\\n\\n\") }) \
      .collect::<String>();";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, /*height*/ \
      9, );";
      Setup "let render = |overlay: &mut TranscriptOverlay, area: Rect| { let \
      mut buffer = Buffer::empty(area); overlay.render(area, &mut \
      buffer); buffer };";
      Check "for plan in [false, true] { let mut cells = \
      vec![Arc::new(history_cell::PlainHistoryCell::new(vec![ \
      \"preceding prompt\".into(), ])) as Arc<dyn HistoryCell>]; let \
      replacement: Arc<dyn HistoryCell> = if plan { let mut controller = \
      PlanStreamController::new( So..." ]

(* src/pager_overlay/transcript_tests.rs:1129 *)
let navigation_supersedes_home_before_and_after_the_first_draw () =
  scenario
    [ Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"tui\");";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, /*height*/ \
      10, );";
      Check "for rendered in [false, true] { for key in [ \
      KeyEvent::new(KeyCode::Up, KeyModifiers::NONE), \
      KeyEvent::new(KeyCode::Down, KeyModifiers::NONE), \
      KeyEvent::new(KeyCode::PageUp, KeyModifiers::NONE), \
      KeyEvent::new(KeyCode::PageDown, KeyModifiers::NONE), KeyEvent..." ]

(* src/pager_overlay/transcript_tests.rs:1196 *)
let thread_links_return_navigation_to_the_overlay_owner () =
  scenario
    [ Act "use crossterm::event::MouseButton;";
      Act "use crossterm::event::MouseEvent;";
      Act "use crossterm::event::MouseEventKind;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let id = codex_protocol::ThreadId::new();";
      Setup "let lines = \
      crate::markdown_render::render_markdown_lines_with_width_and_cwd( \
      &format!(\"[other thread](codex://threads/{id})\"), /*width*/ \
      None, /*cwd*/ None, );";
      Setup "let mut overlay = transcript_overlay(vec![Arc::new( \
      history_cell::AgentMessageCell::new_hyperlink_lines(lines, \
      /*is_first_line*/ true), )]);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 90, /*height*/ \
      12, );";
      Act "overlay.render(area, &mut Buffer::empty(area));";
      Act "for kind in [ MouseEventKind::Down(MouseButton::Left), \
      MouseEventKind::Up(MouseButton::Left), ] { overlay.handle_event( \
      &mut tui, TuiEvent::Mouse(MouseEvent { kind, column: 4, row: 1, \
      modifiers: KeyModifiers::NONE, }), )?; overlay.render(area, &mut \
      Buffer::...";
      Check "assert_eq!(overlay.pending_thread_link.take(), Some(id));";
      Act "Ok(())" ]

(* ---- src/resume_picker/archive_tests.rs ---- *)

(* src/resume_picker/archive_tests.rs:26 *)
let archive_picker_state () =
  scenario
    [ Setup "let requests = Arc::new(Mutex::new(Vec::new()));";
      Setup "let request_sink = Arc::clone(&requests);";
      Setup "let picker_loader: PickerLoader = Arc::new(move |request| { if let \
      PickerLoadRequest::Archive { thread_id, .. } | \
      PickerLoadRequest::Unarchive { thread_id, .. } = request { \
      request_sink .lock() .expect(\"archive request sink\") \
      .push(thread_id); } });";
      Setup "let state = PickerState::new( crate::backend_id::BackendId::new(), \
      FrameRequester::test_dummy(), picker_loader, ProviderFilter::Any, \
      /*show_all*/ true, /*filter_cwd*/ None, \
      SessionPickerAction::Resume, );";
      Act "(state, requests)" ]

(* src/resume_picker/archive_tests.rs:51 *)
let set_selected_session () =
  scenario
    [ Act "state.all_rows = vec![Row { backend_id: None, history_mode: None, \
      path: None, preview: String::from(\"Selected session\"), \
      thread_id: Some(thread_id), thread_name: None, created_at: None, \
      updated_at: None, cwd: None, git_branch: None, }];";
      Act "state.apply_filter();" ]

(* src/resume_picker/archive_tests.rs:68 *)
let archive_shortcut_archives_selected_session_once () =
  scenario
    [ Setup "let (mut state, _requests) = archive_picker_state();";
      Setup "let (requests, mut actions) = \
      tokio::sync::mpsc::unbounded_channel();";
      Act "state.picker_loader = Arc::new(move |request| \
      requests.send(request).unwrap());";
      Setup "let backend_id = crate::backend_id::BackendId::new();";
      Setup "let thread_id = ThreadId::new();";
      Act "set_selected_session(&mut state, thread_id);";
      Act "state.all_rows[0].backend_id = Some(backend_id);";
      Act "state.apply_filter();";
      Setup "let shortcut = KeyEvent::new(KeyCode::Char('\\u{0001}'), \
      KeyModifiers::NONE);";
      Check "assert!(state.handle_key(shortcut).await.unwrap().is_none());";
      Check "assert!(state.handle_key(shortcut).await.unwrap().is_none());";
      Check "assert_eq!( state.archive_state, ArchiveState::Pending { \
      backend_id, thread_id } );";
      Check "assert!( matches!(actions.recv().await, \
      Some(PickerLoadRequest::Archive { backend_id: owner, thread_id: \
      archived }) if (owner, archived) == (backend_id, thread_id)) );";
      Check "assert!( state .handle_key(KeyEvent::from(KeyCode::Enter)) .await \
      .unwrap() .is_none() );";
      Act "state.handle_archive_result(backend_id, thread_id, Ok(()));";
      Check "assert_eq!(state.archive_state, ArchiveState::Idle);";
      Check "assert!(state.filtered_rows.is_empty());";
      Act "state.status = SessionStatus::Archived;";
      Act "set_selected_session(&mut state, thread_id);";
      Act "state.all_rows[0].backend_id = Some(backend_id);";
      Act "state.apply_filter();";
      Act "state .handle_key(KeyEvent::from(KeyCode::Enter)) .await \
      .unwrap();";
      Check "assert!( matches!(actions.recv().await, \
      Some(PickerLoadRequest::Unarchive { backend_id: owner, thread_id: \
      restored }) if (owner, restored) == (backend_id, thread_id)) );" ]

(* src/resume_picker/archive_tests.rs:118 *)
let archive_request_rejects_current_session () =
  scenario
    [ Setup "let (mut state, requests) = archive_picker_state();";
      Setup "let thread_id = ThreadId::new();";
      Act "state.launch_context = SessionPickerLaunchContext::ExistingSession \
      { current_thread_id: Some((state.backend_id, thread_id)), };";
      Act "set_selected_session(&mut state, thread_id);";
      Act "state.request_archive_for_selected_session();";
      Check "assert_eq!(state.archive_state, ArchiveState::Idle);";
      Check "assert_eq!( state.inline_error.as_deref(), Some(\"Use /archive to \
      archive the current session and exit.\") );";
      Check "assert!(requests.lock().unwrap().is_empty());" ]

(* src/resume_picker/archive_tests.rs:137 *)
let archive_failure_preserves_session_and_reports_server_error () =
  scenario
    [ Setup "let (mut state, requests) = archive_picker_state();";
      Setup "let thread_id = ThreadId::new();";
      Act "set_selected_session(&mut state, thread_id);";
      Act "state.request_archive_for_selected_session();";
      Setup "let error = TypedRequestError::Server { method: \
      String::from(\"thread/archive\"), source: JSONRPCErrorError { \
      code: -32600, message: String::from(\"thread already has an active \
      writer\"), data: None, }, };";
      Act "state.handle_archive_result( state.backend_id, thread_id, \
      Err(std::io::Error::other(error)), );";
      Check "assert_eq!(state.archive_state, ArchiveState::Idle);";
      Check "assert_eq!( state.inline_error.as_deref(), Some( \"Failed to \
      archive session: thread/archive failed: thread already has an \
      active writer (code -32600)\" ) );";
      Check "assert_eq!(state.filtered_rows.len(), 1);";
      Act "state.request_archive_for_selected_session();";
      Check "assert_eq!(*requests.lock().unwrap(), vec![thread_id, thread_id]);" ]

(* src/resume_picker/archive_tests.rs:172 *)
let archive_shortcut_preserves_configured_list_binding () =
  scenario
    [ Setup "let (mut state, _requests) = archive_picker_state();";
      Act "state.keymap.list.move_up.push(KeyBinding::new( \
      KeyCode::Char('\\u{0001}'), KeyModifiers::NONE, ));";
      Check "assert!(!state.archive_shortcut_available());" ]

(* src/resume_picker/archive_tests.rs:183 *)
let archive_footer_shows_shortcut_for_resume_sessions () =
  scenario
    [ Setup "let (mut state, _requests) = archive_picker_state();";
      Act "set_selected_session(&mut state, ThreadId::new());";
      Setup "let footer = super::super::footer_hint_lines(&state, /*width*/ \
      220) .into_iter() .map(|line| line.to_string()) \
      .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(footer, @\" enter resume ⌃a archive esc \
      start new ⌃c quit tab focus sort/filter ←/→ change option ⌃o dense \
      view ⌃t transcript ⌃e expand ↑/↓ browse \");" ]

let all_scenarios =
  [ default_pager_keymap ();
    transcript_overlay ();
    empty_pending_select_mode_closes_instead_of_retaining_overlay_focus ();
    select_enter_closes_and_remapped_action_marks_in_the_inline_overlay ();
    copy_notice_completes_without_a_selection_and_ignores_stale_results ();
    scrolling_prepend_and_resize_preserve_reading_content ();
    repeated_prepend_keeps_fork_lineage_first ();
    activity_hint_uses_the_configured_pager_jump_binding ();
    pager_bindings_use_rendered_page_height_and_keep_control_f_navigation ();
    focus_loss_stops_edge_drag_and_preserves_selection_after_focus_returns ();
    opening_find_retains_the_selected_mutable_revision ();
    buffer_to_text ();
    jump_top_requests_older_history_from_the_bottom ();
    paged_yank_copies_once_unless_canceled_or_failed ();
    jump_top_holds_the_visible_page_until_all_history_arrives ();
    highlighting_reveals_prompt_body_when_only_padding_is_visible ();
    transcript_overlay_snapshots_paginated_history_states ();
    reaching_the_loaded_top_reveals_only_the_next_page_with_reduced_motion ();
    transcript_overlay_preserves_semantic_web_links ();
    transcript_overlay_preserves_live_tail_when_prepending_history ();
    transcript_overlay_absorbs_older_tail_into_live_without_duplicate_cells ();
    transcript_overlay_live_tail_preserves_semantic_web_links ();
    transcript_overlay_reuses_identical_live_keys_only_when_cacheable ();
    transcript_overlay_history_rebuild_preserves_only_the_live_tail ();
    transcript_overlay_consolidation_remaps_highlight_inside_range ();
    transcript_overlay_consolidation_remaps_highlight_after_range ();
    completing_agent_and_plan_streams_preserves_reading_in_later_fragments ();
    navigation_supersedes_home_before_and_after_the_first_draw ();
    thread_links_return_navigation_to_the_overlay_owner ();
    archive_picker_state ();
    set_selected_session ();
    archive_shortcut_archives_selected_session_once ();
    archive_request_rejects_current_session ();
    archive_failure_preserves_session_and_reports_server_error ();
    archive_shortcut_preserves_configured_list_binding ();
    archive_footer_shows_shortcut_for_resume_sessions () ]

(* ---- executable semantic pins ---- *)
(* Resume-picker archive rules (archive_tests):
   Ctrl-A only in resume/active unbound, archiving the
   current session is rejected with the /archive wording,
   a server failure preserves the row and reports. *)
let pager_transcript_resume_archive_pin =
  let module A = Codex_resume_picker_archive_preview in
  let host =
    { A.action = "resume"; A.status = "active";
      A.archive_state = A.Idle;
      A.rows =
        [ { A.backend_id = None; A.thread_id = Some "t1";
            A.seen_key = "k1" } ];
      A.selected = 0; A.inline_error = None;
      A.backend_id = "local";
      A.launch_current = Some ("local", "t1"); A.query = "";
      A.has_next_cursor = false; A.reached_scan_cap = false;
      A.search_active = false; A.expanded = None;
      A.previews = []; A.transcript_cells = [];
      A.pending_transcript_open = None;
      A.chord_cancelled = false }
  in
  let shortcut_ok =
    A.archive_shortcut_available host ~ctrl_a_bound:false
      ~ctrl_a_chord_prefix:false
    && not
         (A.archive_shortcut_available host ~ctrl_a_bound:true
            ~ctrl_a_chord_prefix:false)
  in
  let rejected = A.request_archive_for_selected_session host in
  let current_rejected =
    rejected = [ A.Request_frame ]
    && host.A.inline_error
       = Some "Use /archive to archive the current session and exit."
    && host.A.archive_state = A.Idle
  in
  host.A.launch_current <- Some ("local", "other");
  host.A.inline_error <- None;
  let sent = A.request_archive_for_selected_session host in
  let failure =
    A.handle_archive_result host "local" "t1" (Error "boom")
  in
  shortcut_ok && current_rejected
  && sent = [ A.Request_frame; A.Send_archive ("local", "t1") ]
  && failure = [ A.Request_frame ]
  && host.A.inline_error
     = Some "Failed to archive session: boom"
  && List.length host.A.rows = 1
  && host.A.archive_state = A.Idle
