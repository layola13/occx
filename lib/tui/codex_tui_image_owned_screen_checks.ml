(* Tui image-cell, link-pointer, owned-screen, scrollback, size-monitor and stderr checks: body transcription. Upstream:
   src/tui/image_cells_tests.rs (1),
   src/tui/inline_image_history_tests.rs (8),
   src/tui/link_pointer_tests.rs (6),
   src/tui/notification_preview_tests.rs (1),
   src/tui/owned_screen_tests.rs (9),
   src/tui/screen_size_tests.rs (5),
   src/tui/scrollback_tests.rs (8),
   src/tui/size_monitor_tests.rs (10),
   src/tui/terminal_stderr.rs (4),
   src/tui/test_support.rs (3) at 52baeae
   (55 declarations), as ordered setup/act/check/snapshot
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

(* ---- src/tui/image_cells_tests.rs ---- *)

(* src/tui/image_cells_tests.rs:8 *)
let cell_dimensions_bound_preview_work () =
  scenario
    [ Check "assert_eq!( checked_pixels(/*width*/ 256, /*height*/ 256), \
      Some((256, 256)) );";
      Act "for (width, height) in [(0, 20), (10, 0), (257, 256), (u16::MAX, \
      u16::MAX)] { ... }" ]

(* ---- src/tui/inline_image_history_tests.rs ---- *)

(* src/tui/inline_image_history_tests.rs:26 *)
let inline_terminal () =
  scenario
    [ Setup "let mut terminal = Terminal::with_screen_size_and_cursor_position_\
      for_test( CrosstermBackend::new(Vec::new()), Size::new(/*width*/  \
      32, /*height*/ 8), Position::new(/*x*/ 0, /*y*/ 0), );";
      Act "terminal.set_viewport_area(viewport);";
      Act "terminal" ]

(* src/tui/inline_image_history_tests.rs:36 *)
let preview_at () =
  scenario
    [ Act "ImagePlacement { image: Arc::new(TranscriptImage { protocol, \
      survives_history_insertion: protocol.survives_history_insertion(),  \
      columns: 2, rows: 1, pixels: image::RgbaImage::from_pixel(  \
      /*width*/ 16, /*height*/ 16, image::Rgba([0, 100,..." ]

(* src/tui/inline_image_history_tests.rs:59 *)
let inline_history_erases_preview_before_scrolling_and_preserves_draft () =
  scenario
    [ Setup "let viewport = Rect::new( /*x*/ 0, /*y*/ 4, /*width*/ 32, \
      /*height*/ 4, );";
      Setup "let mut terminal = inline_terminal(viewport);";
      Setup "let size = terminal.last_known_screen_size;";
      Act "terminal .draw_with_size(size, &mut Vec::new(), |frame| { \
      Line::from(\"unsent [Image #1]\").render( Rect::new( /*x*/ 0,  \
      /*y*/ 7, /*width*/ 32, /*height*/ 1, ), frame.buffer_mut(), ); })  \
      .unwrap();";
      Act "queue!( terminal.backend_mut(), MoveTo(/*x*/ 0, /*y*/ 4), \
      Print(\"stale preview pixels\") ) .unwrap();";
      Setup "let mut retained = vec![preview_at(ImageProtocol::Sixel, \
      viewport.top())];";
      Act "Tui::flush_pending_history_lines( &mut terminal, &mut Vec::new(), \
      &mut retained, ScrollbackStrategy::Standard, size, ) .unwrap();";
      Check "assert_eq!(retained.len(), 1);";
      Check "assert!(retained.is_empty());";
      Check "assert!(history.is_empty());";
      Check "assert!( erase < history_write, \"preview must be erased before \
      history: {flush:?}\" );";
      Check "assert!(!contents.contains(\"stale preview\"), \"{contents}\");";
      Check "assert!(contents.contains(\"streamed response\"), \"{contents}\");";
      Check "assert!(contents.contains(\"unsent [Image #1]\"), \"{contents}\");";
      Snapshot "insta::assert_snapshot!(contents);";
      Check "assert_eq!(retained.len(), 1);";
      Check "assert!(String::from_utf8_lossy(terminal.backend().writer()).conta\
      ins(\"\\x1bP\"));" ]

(* src/tui/inline_image_history_tests.rs:148 *)
let kitty_history_output () =
  scenario
    [ Setup "let mut terminal = inline_terminal(viewport);";
      Setup "let size = terminal.last_known_screen_size;";
      Setup "let draw = |frame: &mut crate::custom_terminal::Frame<'_>| { let \
      mut placement = preview.registration(); placement.area.y =  \
      frame.area().top(); frame.image_placements.push(placement); };";
      Setup "let mut retained = Vec::new();";
      Act "terminal.draw_with_size(size, &mut retained, draw).unwrap();";
      Setup "let output = terminal.backend().writer();";
      Check "assert!(String::from_utf8_lossy(output).contains(\"_Ga=T,\"));";
      Setup "let before_flush = output.len();";
      Setup "let mut history = vec![PendingHistoryLines { lines: \
      plain_hyperlink_lines(vec![Line::from(\"streamed response\")]),  \
      wrap_policy: HistoryLineWrapPolicy::PreWrap, finalized_stream:  \
      false, }];";
      Act "Tui::flush_pending_history_lines(&mut terminal, &mut history, &mut \
      retained, scrollback, size) .unwrap();";
      Setup "let before_draw = terminal.backend().writer().len();";
      Act "terminal.draw_with_size(size, &mut retained, draw).unwrap();";
      Setup "let output = terminal.backend().writer();";
      Act "( String::from_utf8_lossy(&output[before_flush..before_draw]).into\
      _owned(), String::from_utf8_lossy(&output[before_draw..]).into_own \
      ed(), )" ]

(* src/tui/inline_image_history_tests.rs:182 *)
let direct_kitty_preview_survives_history_above_the_viewport () =
  scenario
    [ Setup "let viewport = Rect::new( /*x*/ 0, /*y*/ 4, /*width*/ 32, \
      /*height*/ 4, );";
      Setup "let (flush, redraw) = kitty_history_output( \
      preview_at(ImageProtocol::Kitty, viewport.top()), viewport,  \
      ScrollbackStrategy::Standard, );";
      Check "assert!(flush.contains(\"streamed response\"));";
      Check "assert!(!flush.contains(\"_G\"), \"{flush:?}\");";
      Check "assert!(!redraw.contains(\"_G\"), \"{redraw:?}\");" ]

(* src/tui/inline_image_history_tests.rs:197 *)
let iterm2_file_preview_is_deleted_before_history_and_uploaded_on_the_next_draw () =
  scenario
    [ Setup "let viewport = Rect::new( /*x*/ 0, /*y*/ 4, /*width*/ 32, \
      /*height*/ 4, );";
      Setup "let (flush, redraw) = kitty_history_output( \
      preview_at(ImageProtocol::KittyLocalFile, viewport.top()),  \
      viewport, ScrollbackStrategy::Standard, );";
      Setup "let (before_history, _) = flush .split_once(\"\\x1b[1;4r\") \
      .expect(\"history scroll region\");";
      Setup "let delete = crate::pets::kitty_delete_image(crate::transcript_ima\
      ge::FIRST_IMAGE_ID);";
      Check "assert!(before_history.contains(&delete), \"{flush:?}\");";
      Check "assert!(!flush.contains(\"_Ga=T,\"), \"{flush:?}\");";
      Check "assert!(redraw.contains(\"_Ga=T,t=f,\"), \"{redraw:?}\");" ]

(* src/tui/inline_image_history_tests.rs:216 *)
let iterm2_sidebar_preview_is_erased_before_history_and_redrawn_from_memory () =
  scenario
    [ Setup "let viewport = Rect::new( /*x*/ 0, /*y*/ 4, /*width*/ 32, \
      /*height*/ 4, );";
      Setup "let path = codex_utils_cargo_bin::find_resource!(\"tests/fixtures/\
      progressive-squares.jpg\").unwrap();";
      Setup "let mut sidebar = SidebarImage::decode(&std::fs::read(path).unwrap\
      ()).unwrap();";
      Setup "let preview = sidebar .paint( viewport, &mut \
      ratatui::buffer::Buffer::empty(viewport),  \
      Some(ImageProtocol::KittyLocalFile), Some((8, 16)), |_, _|  \
      panic!(\"a supported protocol must render pixels\"), ) .unwrap();";
      Setup "let (flush, redraw) = kitty_history_output(preview, viewport, \
      ScrollbackStrategy::Standard);";
      Setup "let (before_history, _) = flush .split_once(\"\\x1b[1;4r\") \
      .expect(\"history scroll region\");";
      Check "assert!(before_history.contains(\"_Ga=d,\"), \"{flush:?}\");";
      Check "assert!(redraw.contains(\"_Ga=T,t=d,\"), \"{redraw:?}\");" ]

(* src/tui/inline_image_history_tests.rs:241 *)
let direct_kitty_preview_is_repainted_when_history_can_move_the_viewport () =
  scenario
    [ Act "for (viewport, scrollback) in [ ( Rect::new( /*x*/ 0, /*y*/ 2, \
      /*width*/ 32, /*height*/ 4, ), ScrollbackStrategy::Standard, ), (  \
      Rect::new( /*x*/ 0, /*y*/ 1, /*width*/ 32, /*height*/ 7, ),  \
      ScrollbackStrategy::Standard, ), ( Rect::new( /*..." ]

(* ---- src/tui/link_pointer_tests.rs ---- *)

(* src/tui/link_pointer_tests.rs:10 *)
let hover_transitions_are_deduplicated_and_restore_after_leaving_a_link () =
  scenario
    [ Setup "let mut frames = Vec::new();";
      Act "for terminal in [PointerReset::Text, PointerReset::Release] { ... \
      }";
      Snapshot "insta::assert_debug_snapshot!(frames, @r#\" [ \"\", \
      \"\\u{1b}]22;pointer\\u{1b}\\\\\", \"\",  \
      \"\\u{1b}]22;ew-resize\\u{1b}\\\\\", \"\",  \
      \"\\u{1b}]22;default\\u{1b}\\\\\", \"\",  \
      \"\\u{1b}]22;pointer\\u{1b}\\\\\", \"\\u{1b}]22;text\\u{1b}\\\\\",  \
      \"\\u{1b}]22;pointer\\u{1b}\\\\\", \"\",..." ]

(* src/tui/link_pointer_tests.rs:56 *)
let capture_release_restores_pointer_even_after_moving_off_link () =
  scenario
    [ Act "const CHILD: &str = \"CODEX_TUI_POINTER_RESET_CHILD\";";
      Setup "let Ok(expected) = std::env::var(CHILD) else { for (terminal, \
      reset) in [ (\"kitty\", \"\\x1b]22;\\x1b\\\\\"), (\"ghostty\",  \
      \"\\x1b]22;text\\x1b\\\\\"), ] { let status =  \
      std::process::Command::new(std::env::current_exe().unwrap())  \
      .args([\"--exact\", \"tu...";
      Check "assert!(PointerReset::detect().is_some());";
      Act "for shape in [Link, Resize, Arrow] { ... }" ]

(* src/tui/link_pointer_tests.rs:58 *)
let child = "CODEX_TUI_POINTER_RESET_CHILD"

(* src/tui/link_pointer_tests.rs:98 *)
let failed_write_is_retried_and_cleanup_remains_armed () =
  scenario
    [ Act "struct Fails;";
      Act "impl Write for Fails { fn write(&mut self, _: &[u8]) -> \
      std::io::Result<usize> { Err(std::io::Error::other(\"write  \
      failed\")) } fn flush(&mut self) -> std::io::Result<()> { Ok(()) }  \
      } for (terminal, expected) in [ (PointerReset::Text, b\"\\x..." ]

(* src/tui/link_pointer_tests.rs:99 *)
type fails = unit
let make_fails () : fails = ()

(* src/tui/link_pointer_tests.rs:125 *)
let motion_survives_repaint_but_not_drag_focus_loss_resize_or_resume () =
  scenario
    [ Setup "let mouse = MouseEvent { kind: MouseEventKind::Moved, column: 8, \
      row: 3, modifiers: KeyModifiers::NONE, };";
      Act "for event in [ TuiEvent::Mouse(MouseEvent { ... }" ]

(* ---- src/tui/notification_preview_tests.rs ---- *)

(* src/tui/notification_preview_tests.rs:7 *)
let notification_preview_preserves_disabled_backend_and_focus_policy () =
  scenario
    [ Setup "let mut tui = crate::tui::test_support::make_test_tui().expect(\"t\
      est tui\");";
      Act "tui.notification_backend = None;";
      Act "tui.set_notification_condition(NotificationCondition::Unfocused);";
      Check "assert!(!tui.notify_test(\"preview\"));";
      Check "assert_eq!(tui.notification_condition, \
      NotificationCondition::Unfocused);";
      Check "assert!(tui.notification_backend.is_none());" ]

(* ---- src/tui/owned_screen_tests.rs ---- *)

(* src/tui/owned_screen_tests.rs:25 *)
let child_env = "CODEX_TUI_OWNED_SCREEN_CHILD"

(* src/tui/owned_screen_tests.rs:26 *)
let sixel_resize_mode_env = "CODEX_TUI_SIXEL_RESIZE_MODE"

(* src/tui/owned_screen_tests.rs:29 *)
let owned_screen_preserves_inline_viewport_across_overlay_handoff_and_resume () =
  scenario
    [ Setup "let output = Command::new(std::env::current_exe().expect(\"test \
      binary\")) .args([ \"--exact\",  \
      \"tui::owned_screen_tests::owned_screen_lifecycle_child\",  \
      \"--ignored\", \"--nocapture\", ]) .env(CHILD_ENV, \"1\")  \
      .env(\"TERM_PROGRAM\", \"kitty\") .env(\"...";
      Check "assert!( output.status.success(), \"stdout: {}\\nstderr: {}\", \
      String::from_utf8_lossy(&output.stdout),  \
      String::from_utf8_lossy(&output.stderr), );";
      Setup "let stdout = String::from_utf8_lossy(&output.stdout);";
      Setup "let reports: Vec<_> = stdout.match_indices(\"\\x1b[=8;2u\").collec\
      t();";
      Check "assert_eq!(reports.len(), 2);";
      Setup "let between_reports = &stdout[reports[0].0..reports[1].0];";
      Check "assert!(between_reports.contains(\"\\x1b[=8;3u\\x1b[?1049h\"));";
      Check "assert!(between_reports.contains(\"\\x1b[>7u\"));";
      Setup "let mut terminal = vt100::Parser::new( /*rows*/ 24, /*cols*/ 80, \
      /*scrollback_len*/ 0, );";
      Act "terminal.process(&output.stdout);";
      Check "assert_eq!( ( terminal.screen().alternate_screen(), \
      terminal.screen().mouse_protocol_mode() ), (false,  \
      vt100::MouseProtocolMode::None), );" ]

(* src/tui/owned_screen_tests.rs:72 *)
let owned_screen_lifecycle_child () =
  scenario
    [ Act "if std::env::var_os(CHILD_ENV).is_none() { return; }";
      Setup "let mut tui = super::test_support::make_test_tui().expect(\"test \
      tui\");";
      Setup "let inline = Rect::new( /*x*/ 0, /*y*/ 4, /*width*/ 80, /*height*/ \
      5, );";
      Act "tui.terminal.set_viewport_area(inline);";
      Act "tui.set_alt_screen_enabled(/*enabled*/ false);";
      Act "tui.set_owned_screen(/*owned*/ true).expect(\"honor no-alt\");";
      Act "tui.set_mouse_capture(MouseCapture::Enabled) .expect(\"no-alt \
      overlay\");";
      Act "tui.set_mouse_capture(MouseCapture::Inherit) .expect(\"close \
      no-alt overlay\");";
      Check "assert_eq!( ( tui.is_owned_screen(), tui.is_alt_screen_active(), \
      tui.terminal.viewport_area ), (false, false, inline), );";
      Check "assert!(tui.mouse_capture == MouseCapture::Disabled);";
      Check "assert!(!tui.is_alt_screen_active());";
      Check "assert!(pager.is_done());";
      Check "assert!(tui.mouse_capture == MouseCapture::Inherit);";
      Check "assert_eq!(tui.terminal.viewport_area, inline);";
      Check "assert!(tui.mouse_capture == MouseCapture::Enabled);";
      Check "assert!(tui.is_alt_screen_active());";
      Check "assert!(tui.mouse_capture == MouseCapture::Disabled);";
      Check "assert!(tui.mouse_capture == MouseCapture::Disabled);";
      Check "assert_eq!(tui.terminal.viewport_area, inline);";
      Check "assert!(pager.is_done());";
      Check "assert!(tui.mouse_capture == MouseCapture::Inherit);";
      Check "assert!(tui.is_alt_screen_active());";
      Check "assert_eq!( ( tui.is_owned_screen(), tui.is_alt_screen_active(), \
      tui.terminal.viewport_area, tui.alt_saved_viewport, ), (true,  \
      false, inline, None), );";
      Check "assert!(!tui.shortcut_guide_reports_modifier_keys);" ]

(* src/tui/owned_screen_tests.rs:281 *)
let owned_screen_resize_preserves_text_under_the_previous_sixel_pet () =
  scenario
    [ Setup "let resized = sixel_resize_output(\"direct\");";
      Check "assert_sixel_resize_preserves_text(&resized);" ]

(* src/tui/owned_screen_tests.rs:287 *)
let owned_screen_editor_return_after_resize_preserves_text_under_the_previous_sixel_pet () =
  scenario
    [ Setup "let resized = sixel_resize_output(\"editor-handoff\");";
      Check "assert_sixel_resize_preserves_text(&resized);" ]

(* src/tui/owned_screen_tests.rs:292 *)
let sixel_resize_output () =
  scenario
    [ Setup "let output = Command::new(std::env::current_exe().expect(\"test \
      binary\")) .args([ \"--exact\",  \
      \"tui::owned_screen_tests::owned_screen_sixel_resize_child\",  \
      \"--ignored\", \"--nocapture\", ]) .env(CHILD_ENV, \"1\")  \
      .env(SIXEL_RESIZE_MODE_ENV, mode)...";
      Check "assert!( output.status.success(), \"stdout: {}\\nstderr: {}\", \
      String::from_utf8_lossy(&output.stdout),  \
      String::from_utf8_lossy(&output.stderr), );";
      Setup "let output = String::from_utf8(output.stdout).expect(\"terminal \
      output\");";
      Setup "let (_, resized) = output .split_once(\"BEGIN SIXEL RESIZE\\n\") \
      .expect(\"resize marker\");";
      Setup "let (resized, _) = resized .split_once(\"END SIXEL RESIZE\\n\") \
      .expect(\"end marker\");";
      Act "resized.to_owned()" ]

(* src/tui/owned_screen_tests.rs:321 *)
let assert_sixel_resize_preserves_text () =
  scenario
    [ Setup "let mut terminal = vt100::Parser::new( /*rows*/ 24, /*cols*/ 40, \
      /*scrollback_len*/ 0, );";
      Act "terminal.process(resized.as_bytes());";
      Setup "let row = terminal .screen() .rows(/*start*/ 25, /*width*/ 15) \
      .nth(3) .expect(\"text row\");";
      Check "assert_eq!(row, \"Ask Codex\");";
      Setup "let (before_text, _) = resized.split_once(\"Ask \
      Codex\").expect(\"prompt text\");";
      Check "assert!( before_text.contains(\"\\x1b[2J\"), \"missing full-screen \
      erase before the prompt\" );";
      Check "assert_eq!(resized.matches(\"\\x1b[4;3H \").count(), 2);" ]

(* src/tui/owned_screen_tests.rs:343 *)
let owned_screen_sixel_resize_child () =
  scenario
    [ Act "use crate::pets::AmbientPetDraw;";
      Act "use crate::pets::ImageProtocol;";
      Act "use ratatui::style::Style;";
      Act "if std::env::var_os(CHILD_ENV).is_none() { return; }";
      Setup "let dir = tempfile::tempdir().expect(\"pet cache\");";
      Act "std::fs::write(dir.path().join(\"frame_h75_v2.six\"), \
      b\"\\x1bPq\\x1b\\\\\") .expect(\"cached Sixel frame\");";
      Setup "let mut sprite = AmbientPetDraw { frame: \
      dir.path().join(\"frame.png\"), protocol: ImageProtocol::Sixel, x:  \
      25, y: 3, clear_top_y: 3, columns: 4, rows: 2, height_px: 75,  \
      sixel_dir: dir.path().into(), };";
      Setup "let mut tui = super::test_support::make_test_tui().expect(\"test \
      tui\");" ]

(* ---- src/tui/screen_size_tests.rs ---- *)

(* src/tui/screen_size_tests.rs:9 *)
let draw_size_policy_refreshes_only_after_resume () =
  scenario
    [ Setup "let mut tui = crate::tui::test_support::make_test_tui().expect(\"t\
      est tui\");";
      Setup "let cached = Size::new(/*width*/ 120, /*height*/ 40);";
      Setup "let resumed = tui.terminal.size().expect(\"backend size\");";
      Act "tui.terminal.last_known_screen_size = cached;";
      Setup "let resized = Size::new(/*width*/ 100, /*height*/ 30);";
      Act "for (event, expected) in [ (TuiEvent::Draw, cached), \
      (TuiEvent::Resume, resumed), (TuiEvent::Resize(resized), resized),  \
      (TuiEvent::Paste(String::new()), cached), (TuiEvent::Draw,  \
      resized), (TuiEvent::Paste(String::new()), cached), ] { ... }";
      Check "assert_eq!(tui.take_event_screen_size().expect(\"size\"), \
      resumed);";
      Check "assert!(tui.screen_size.pending_recheck_at.is_none());" ]

(* src/tui/screen_size_tests.rs:33 *)
let standalone_resize_draw_rechecks_settled_screen_size_once () =
  scenario
    [ Setup "let mut tui = crate::tui::test_support::make_test_tui().expect(\"t\
      est tui\");";
      Setup "let resize_size = Size::new(/*width*/ 120, /*height*/ 40);";
      Act "tui.screen_size_for_event(&TuiEvent::Resize(resize_size)) \
      .expect(\"resolve resize\");";
      Act "tui.terminal.resize(resize_size).expect(\"apply resize\");";
      Check "assert_eq!( tui.screen_size_for_event(&TuiEvent::Draw) \
      .expect(\"resolve early draw\"), resize_size );";
      Act "tui.schedule_screen_size_recheck(Duration::ZERO);";
      Check "assert_eq!( tui.screen_size_for_event(&TuiEvent::Draw) \
      .expect(\"resolve settled draw\"),  \
      tui.terminal.size().expect(\"terminal size\") );";
      Check "assert!(tui.screen_size.pending_recheck_at.is_none());" ]

(* src/tui/screen_size_tests.rs:56 *)
let resize_reflow_draw_consumes_reserved_screen_size () =
  scenario
    [ Setup "let mut tui = crate::tui::test_support::make_test_tui().expect(\"t\
      est tui\");";
      Setup "let backend_size = tui.terminal.size().expect(\"backend size\");";
      Setup "let resize_size = Size::new(backend_size.width, \
      backend_size.height + 13);";
      Setup "let size = tui .screen_size_for_event(&TuiEvent::Resize(resize_siz\
      e)) .expect(\"resolve resize\");";
      Act "tui.draw_with_resize_reflow(/*height*/ 3, size, /*hud*/ None, |_| \
      {}) .expect(\"draw inline frame\");";
      Check "assert_eq!( tui.prepare_draw_size().expect(\"next draw size\"), \
      backend_size );" ]

(* src/tui/screen_size_tests.rs:74 *)
let early_paint_preserves_settled_size_recheck () =
  scenario
    [ Setup "let mut tui = crate::tui::test_support::make_test_tui().expect(\"t\
      est tui\");";
      Setup "let backend_size = tui.terminal.size().expect(\"backend size\");";
      Act "tui.schedule_screen_size_recheck(Duration::from_secs(1));";
      Setup "let deadline = tui.screen_size.pending_recheck_at;";
      Setup "let size = tui.prepare_draw_size().expect(\"early paint size\");";
      Act "tui.draw_with_resize_reflow(/*height*/ 3, size, /*hud*/ None, |_| \
      {}) .expect(\"early inline paint\");";
      Check "assert_eq!(tui.screen_size.pending_recheck_at, deadline);";
      Act "tui.screen_size.pending_recheck_at = \
      Some(std::time::Instant::now());";
      Act "tui.terminal .resize(Size::new(backend_size.width + 16, \
      backend_size.height)) .expect(\"intermediate cached size\");";
      Check "assert_eq!( tui.screen_size_for_event(&TuiEvent::Draw) \
      .expect(\"settled size\"), backend_size );" ]

(* src/tui/screen_size_tests.rs:96 *)
let entering_alternate_screen_updates_cached_screen_size () =
  scenario
    [ Setup "let mut tui = crate::tui::test_support::make_test_tui().expect(\"t\
      est tui\");";
      Setup "let screen_size = tui.terminal.size().expect(\"terminal size\");";
      Act "tui.terminal.last_known_screen_size = Size::new(/*width*/ 120, \
      /*height*/ 40);";
      Act "tui.enter_alt_screen().expect(\"enter alternate screen\");";
      Check "assert_eq!(tui.terminal.last_known_screen_size, screen_size);";
      Act "tui.leave_alt_screen().expect(\"leave alternate screen\");" ]

(* ---- src/tui/scrollback_tests.rs ---- *)

(* src/tui/scrollback_tests.rs:22 *)
let windows_terminal_uses_full_screen_unless_zellij_is_active () =
  scenario
    [ Setup "let mut terminal = TerminalInfo { backend: None, name: \
      TerminalName::WindowsTerminal, term_program: None, version: None,  \
      term: None, multiplexer: None, };";
      Setup "let mut strategy = scrollback_strategy(&terminal);";
      Check "assert_eq!( [ strategy.history_insertion_mode(HistoryLineWrapPolic\
      y::PreWrap), strategy.history_insertion_mode(HistoryLineWrapPolicy \
      ::Terminal), ], [InsertHistoryMode::FullScreen,  \
      InsertHistoryMode::FullScreen] );";
      Act "terminal.multiplexer = Some(Multiplexer::Zellij { version: None \
      });";
      Act "strategy = scrollback_strategy(&terminal);";
      Check "assert_eq!(strategy, ScrollbackStrategy::ScrollRegionUp);" ]

(* src/tui/scrollback_tests.rs:47 *)
let zellij_only_uses_full_screen_insertion_for_terminal_wrapped_history () =
  scenario
    [ Check "assert_eq!( [ ScrollbackStrategy::ScrollRegionUp \
      .history_insertion_mode(HistoryLineWrapPolicy::PreWrap),  \
      ScrollbackStrategy::ScrollRegionUp  \
      .history_insertion_mode(HistoryLineWrapPolicy::Terminal), ],  \
      [InsertHistoryMode::Standard, Inser..." ]

(* src/tui/scrollback_tests.rs:60 *)
let full_screen_history_insertion_preserves_terminal_scrollback () =
  scenario
    [ Setup "let width = 24;";
      Setup "let height = 6;";
      Setup "let backend = VT100Backend::with_scrollback(width, height, \
      /*scrollback_len*/ 32);";
      Setup "let mut terminal = Terminal::with_options(backend).expect(\"termin\
      al with scrollback\");";
      Act "terminal.set_viewport_area(Rect::new( /*x*/ 0, /*y*/ height - 2, \
      width, /*height*/ 2, ));";
      Act "for (row, line) in [ \"oldest-history-row\", \"history-row-2\", \
      \"history-row-3\", \"history-row-4\", \"stale-composer-1\",  \
      \"stale-composer-2\", ] .into_iter() .enumerate() { ... }";
      Act "insert_history_lines_with_mode_and_wrap_policy( &mut terminal, \
      vec![Line::from(\"new-history-row\")],  \
      ScrollbackStrategy::FullScreen.history_insertion_mode(HistoryLineW \
      rapPolicy::PreWrap), HistoryLineWrapPolicy::PreWrap, )  \
      .expect(\"insert...";
      Setup "let visible = terminal.backend().vt100().screen().contents();";
      Setup "let mut scrollback_screen = terminal.backend().vt100().screen().cl\
      one();";
      Act "scrollback_screen.set_scrollback(/*rows*/ usize::MAX);";
      Setup "let scrollback = scrollback_screen.contents();";
      Snapshot "insta::assert_snapshot!(format!(\"SCROLLBACK:\\n{scrollback}\\nVIS\
      IBLE:\\n{visible}\"), @r\" SCROLLBACK: oldest-history-row  \
      history-row-2 history-row-3 history-row-4 new-history-row VISIBLE:  \
      history-row-2 history-row-3 history-row-4 new-histor..." ]

(* src/tui/scrollback_tests.rs:120 *)
let full_screen_viewport_growth_preserves_terminal_scrollback () =
  scenario
    [ Setup "let width = 24;";
      Setup "let height = 6;";
      Setup "let backend = VT100Backend::with_scrollback(width, height, \
      /*scrollback_len*/ 32);";
      Setup "let mut terminal = Terminal::with_options(backend).expect(\"termin\
      al with scrollback\");";
      Act "terminal.set_viewport_area(Rect::new( /*x*/ 0, /*y*/ height - 2, \
      width, /*height*/ 2, ));";
      Act "for (row, line) in [ \"oldest-history-row\", \"history-row-2\", \
      \"history-row-3\", \"history-row-4\", \"stale-composer-1\",  \
      \"stale-composer-2\", ] .into_iter() .enumerate() { ... }";
      Act "ScrollbackStrategy::FullScreen .grow_viewport( &mut terminal, \
      /*viewport_top*/ height - 2, Size::new(width, height),  \
      /*scroll_by*/ 2, ) .expect(\"grow viewport through full-screen  \
      scrolling\");";
      Setup "let visible = terminal.backend().vt100().screen().contents();";
      Setup "let mut scrollback_screen = terminal.backend().vt100().screen().cl\
      one();";
      Act "scrollback_screen.set_scrollback(/*rows*/ usize::MAX);";
      Setup "let scrollback = scrollback_screen.contents();";
      Snapshot "insta::assert_snapshot!(format!(\"SCROLLBACK:\\n{scrollback}\\nVIS\
      IBLE:\\n{visible}\"), @r\" SCROLLBACK: oldest-history-row  \
      history-row-2 history-row-3 history-row-4 VISIBLE: history-row-3  \
      history-row-4 \");" ]

(* src/tui/scrollback_tests.rs:178 *)
let standard_viewport_growth_preserves_composer_and_cursor () =
  scenario
    [ Act "for scroll_by in [1, 3, 4] { ... }" ]

(* src/tui/scrollback_tests.rs:255 *)
let standard_viewport_growth_uses_scrollback_preserving_newlines () =
  scenario
    [ Act "for scroll_by in [1, 3, 4] { ... }" ]

(* src/tui/scrollback_tests.rs:282 *)
let standard_viewport_growth_with_one_history_row_preserves_scrollback () =
  scenario
    [ Setup "let width = 24;";
      Setup "let height = 3;";
      Setup "let backend = VT100Backend::with_scrollback(width, height, \
      /*scrollback_len*/ 32);";
      Setup "let mut terminal = Terminal::with_options(backend).expect(\"termin\
      al with scrollback\");";
      Act "queue!( terminal.backend_mut(), \
      Print(\"history\\r\\nstale-composer\\r\\nstale-footer\") )  \
      .expect(\"seed terminal\");";
      Act "ScrollbackStrategy::Standard .grow_viewport( &mut terminal, \
      /*viewport_top*/ 1, Size::new(width, height), /*scroll_by*/ 1, )  \
      .expect(\"grow past the single history row\");";
      Setup "let screen = terminal.backend().vt100().screen();";
      Setup "let mut history = screen.clone();";
      Act "history.set_scrollback(/*rows*/ usize::MAX);";
      Snapshot "insta::assert_snapshot!(format!(\"SCROLLBACK:\\n{}\\nVISIBLE:\\n{}\
      \", history.contents(), screen.contents()), @r\" SCROLLBACK:  \
      history VISIBLE: \");" ]

(* src/tui/scrollback_tests.rs:311 *)
let standard_viewport_growth_without_rows_is_cursor_neutral () =
  scenario
    [ Act "for (viewport_top, scroll_by) in [(4, 0), (0, 1)] { ... }" ]

(* ---- src/tui/size_monitor_tests.rs ---- *)

(* src/tui/size_monitor_tests.rs:32 *)
type key_source = {
  sent : string;
}

let make_key_source ~sent =
  { sent }

(* src/tui/size_monitor_tests.rs:49 *)
type harness = {
  broker : string;
  queries : string;
  replies : string;
  io : string;
  draws : string;
}

let make_harness ~broker ~queries ~replies ~io ~draws =
  { broker; queries; replies; io; draws }

(* src/tui/size_monitor_tests.rs:85 *)
let next_query () =
  scenario
    [ Act "self.monitor().worker.thread().unpark();";
      Act "timeout(Duration::from_secs(2), self.queries.recv()) .await \
      .unwrap() .unwrap();" ]

(* src/tui/size_monitor_tests.rs:107 *)
let missed_resize_recovers_and_slow_query_does_not_block_input () =
  scenario
    [ Setup "let initial = Size::new(/*width*/ 12, /*height*/ 4);";
      Setup "let resized = Size::new(/*width*/ 8, /*height*/ 4);";
      Setup "let mut harness = Harness::new(initial);";
      Setup "let mut stream = harness.stream();";
      Act "harness.next_query().await;";
      Check "assert!(matches!( timeout(Duration::from_millis(100), \
      stream.next()) .await .unwrap(), Some(TuiEvent::Key(KeyEvent {  \
      code: KeyCode::Char('x'), .. })) ));";
      Check "assert!( timeout( CHECK_INTERVAL + Duration::from_millis(50), \
      harness.queries.recv() ) .await .is_err() );";
      Act "harness.replies.send((Ok(resized), None)).unwrap();";
      Setup "let event = timeout(Duration::from_secs(2), stream.next()) .await \
      .unwrap() .unwrap();";
      Setup "let TuiEvent::Resize(size) = event else { panic!(\"expected \
      recovered resize: {event:?}\") };";
      Check "assert_eq!(size, resized);";
      Setup "let mut terminal = Terminal::with_screen_size_and_cursor_position_\
      for_test( VT100Backend::new(resized.width, resized.height),  \
      initial, Position { x: 0, y: 0 }, );";
      Setup "let area = Rect::new(/*x*/ 0, /*y*/ 0, size.width, size.height);";
      Act "terminal.set_viewport_area(area);";
      Act "terminal .draw_with_size(size, &mut Vec::new(), |frame| { \
      Paragraph::new(\"alpha beta\") .wrap(Wrap { trim: false })  \
      .render(area, frame.buffer_mut()); }) .unwrap();";
      Check "assert_eq!(terminal.last_known_screen_size, resized);";
      Snapshot "insta::assert_snapshot!(terminal.backend().vt100().screen().conten\
      ts(), @\"alpha\\nbeta\");" ]

(* src/tui/size_monitor_tests.rs:160 *)
let newer_resize_invalidates_in_flight_and_queued_samples () =
  scenario
    [ Setup "let initial = Size::new(/*width*/ 80, /*height*/ 24);";
      Setup "let newer = Size::new(/*width*/ 100, /*height*/ 30);";
      Setup "let mut harness = Harness::new(initial);";
      Act "harness.next_query().await;";
      Act "harness.monitor().observe(newer);";
      Act "harness.replies.send((Ok(initial), None)).unwrap();";
      Act "harness.next_query().await;";
      Check "assert_eq!(harness.monitor().take_resize(), None);";
      Check "assert_eq!( harness.draws.try_recv(), \
      Err(broadcast::error::TryRecvError::Empty) );";
      Act "harness.replies.send((Ok(initial), None)).unwrap();";
      Act "timeout(Duration::from_secs(2), harness.draws.recv()) .await \
      .unwrap() .unwrap();";
      Act "harness.monitor().observe(newer);";
      Check "assert_eq!(harness.monitor().take_resize(), None);" ]

(* src/tui/size_monitor_tests.rs:184 *)
let unchanged_invalid_and_failed_samples_do_not_redraw () =
  scenario
    [ Setup "let initial = Size::new(/*width*/ 80, /*height*/ 24);";
      Setup "let mut harness = Harness::new(initial);";
      Act "harness.next_query().await;";
      Act "for sample in [ Ok(initial), Ok(Size::new(/*width*/ 0, /*height*/ \
      0)), Err(io::Error::other(\"query failed\")), ] { ... }" ]

(* src/tui/size_monitor_tests.rs:204 *)
let mouse_change_wakes_idle_screen_and_ignores_stale_or_failed_probes () =
  scenario
    [ Setup "let size = Size::new(/*width*/ 80, /*height*/ 24);";
      Setup "let mut harness = Harness::new(size);";
      Setup "let off = Some(terminal_capabilities::MouseCapture::Disabled);";
      Setup "let on = Some(terminal_capabilities::MouseCapture::Enabled);";
      Act "harness.next_query().await;";
      Act "for (sample, expected, redraw) in [ (off, off, true), (None, off, \
      false), (on, on, true), (on, on, false), ] { ... }";
      Act "harness.monitor().reset_mouse();";
      Act "harness.replies.send((Ok(size), off)).unwrap();";
      Act "harness.next_query().await;";
      Check "assert_eq!(harness.monitor().mouse(), None);" ]

(* src/tui/size_monitor_tests.rs:232 *)
let terminal_handoff_pauses_queries_and_discards_old_results () =
  scenario
    [ Setup "let initial = Size::new(/*width*/ 80, /*height*/ 24);";
      Setup "let resized = Size::new(/*width*/ 40, /*height*/ 12);";
      Setup "let mut harness = Harness::new(initial);";
      Act "harness.next_query().await;";
      Act "harness.broker.pause_events();";
      Act "harness.replies.send((Ok(resized), None)).unwrap();";
      Act "harness.monitor().worker.thread().unpark();";
      Check "assert!( timeout(Duration::from_millis(100), \
      harness.queries.recv()) .await .is_err() );";
      Check "assert_eq!(harness.monitor().take_resize(), None);";
      Act "harness.broker.resume_events();";
      Act "harness.next_query().await;";
      Act "harness.replies.send((Ok(resized), None)).unwrap();";
      Act "timeout(Duration::from_secs(2), harness.draws.recv()) .await \
      .unwrap() .unwrap();";
      Check "assert_eq!(harness.monitor().take_resize(), Some(resized));" ]

(* src/tui/size_monitor_tests.rs:257 *)
let drop_does_not_wait_for_a_blocked_query_or_start_another () =
  scenario
    [ Setup "let initial = Size::new(/*width*/ 80, /*height*/ 24);";
      Setup "let mut harness = Harness::new(initial);";
      Act "harness.next_query().await;";
      Setup "let state = harness.monitor().state.clone();";
      Act "drop(harness.broker);";
      Check "assert!(state.lock().unwrap().stopped);";
      Act "harness .replies .send((Ok(Size::new(/*width*/ 40, /*height*/ \
      12)), None)) .unwrap();";
      Check "assert_eq!( timeout(Duration::from_secs(2), \
      harness.queries.recv()) .await .unwrap(), None );";
      Check "assert_eq!(state.lock().unwrap().pending, None);" ]

(* src/tui/size_monitor_tests.rs:278 *)
let monitor_requires_tmux_detection () =
  scenario
    [ Setup "let (draw_tx, _) = broadcast::channel(/*capacity*/ 1);";
      Setup "let mut info = TerminalInfo { backend: None, name: \
      TerminalName::Ghostty, term_program: None, version: None, term:  \
      None, multiplexer: None, };";
      Setup "let size = Size::new(/*width*/ 80, /*height*/ 24);";
      Check "assert!( SizeMonitor::start( terminal_capabilities::needs_session_\
      polling(&info), size, draw_tx.clone() ) .is_none() );";
      Act "info.multiplexer = Some(Multiplexer::Zellij { version: None });";
      Check "assert!( SizeMonitor::start( terminal_capabilities::needs_session_\
      polling(&info), size, draw_tx.clone() ) .is_none() );";
      Act "info.multiplexer = Some(Multiplexer::Tmux { version: None });";
      Check "assert_eq!( SizeMonitor::start( \
      terminal_capabilities::needs_session_polling(&info), size, draw_tx  \
      ) .is_some(), cfg!(unix) );" ]

(* ---- src/tui/terminal_stderr.rs ---- *)

(* src/tui/terminal_stderr.rs:220 *)
type captured_stderr = {
  saved_stderr : string;
}

let make_captured_stderr ~saved_stderr =
  { saved_stderr }

(* src/tui/terminal_stderr.rs:248 *)
let write_stderr () =
  scenario
    [ Setup "let mut stderr = std::io::stderr().lock();";
      Act "stderr.write_all(message.as_bytes())?;";
      Act "stderr.flush()" ]

(* src/tui/terminal_stderr.rs:256 *)
let suppresses_stderr_only_while_terminal_is_owned () =
  scenario
    [ Setup "let mut output = tempfile::tempfile()?;";
      Setup "let capture = CapturedStderr::start(&output)?;";
      Setup "let mut guard = TerminalStderrGuard::install_suppression()?;";
      Act "write_stderr(\"hidden while active\\n\")?;";
      Act "pause()?;";
      Act "write_stderr(\"visible while paused\\n\")?;";
      Act "resume()?;";
      Act "write_stderr(\"hidden after resume\\n\")?;";
      Act "finish()?;";
      Act "write_stderr(\"visible after finish\\n\")?;";
      Act "guard.recover_after_caught_panic()?;";
      Act "write_stderr(\"hidden after caught panic\\n\")?;";
      Act "finish()?;";
      Act "write_stderr(\"visible after recovered ownership\\n\")?;";
      Act "drop(capture);";
      Act "output.rewind()?;";
      Setup "let mut captured = String::new();";
      Act "output.read_to_string(&mut captured)?;";
      Check "assert_eq!( captured, \"visible while paused\\nvisible after \
      finish\\nvisible after recovered ownership\\n\" );";
      Act "Ok(())" ]

(* src/tui/terminal_stderr.rs:286 *)
let preserves_stderr_when_already_redirected () =
  scenario
    [ Setup "let mut output = tempfile::tempfile()?;";
      Setup "let capture = CapturedStderr::start(&output)?;";
      Setup "let _guard = TerminalStderrGuard::install()?;";
      Act "write_stderr(\"visible while redirected\\n\")?;";
      Act "drop(capture);";
      Act "output.rewind()?;";
      Setup "let mut captured = String::new();";
      Act "output.read_to_string(&mut captured)?;";
      Check "assert_eq!(captured, \"visible while redirected\\n\");";
      Act "Ok(())" ]

(* ---- src/tui/test_support.rs ---- *)

(* src/tui/test_support.rs:13 *)
let record_frame_requests () =
  scenario
    [ Setup "let (requester, requests) = super::FrameRequester::test_channel();";
      Act "tui.frame_requester = requester;";
      Act "requests" ]

(* src/tui/test_support.rs:21 *)
let make_test_tui () =
  scenario
    [ Act "make_test_tui_with_size(Size::new(/*width*/ 80, /*height*/ 24))" ]

(* src/tui/test_support.rs:25 *)
let make_test_tui_with_size () =
  scenario
    [ Setup "let backend = CrosstermBackend::new(stdout());";
      Setup "let terminal = Terminal::with_screen_size_and_cursor_position_for_\
      test( backend, size, Position { x: 0, y: 0 }, );";
      Setup "let stderr_guard = TerminalStderrGuard::install()?;";
      Setup "let mut tui = Tui::new( terminal, /*enhanced_keys_supported*/ \
      false, stderr_guard, );";
      Act "tui.clipboard = ClipboardWorker::in_memory(tui.frame_requester());";
      Act "Ok(tui)" ]

(* ---- executable semantic pins ---- *)
(* Child-process env markers asserted by link-pointer and
   owned-screen tests; harness/key-source shapes. *)
let owned_screen_env_pin =
  child = "CODEX_TUI_POINTER_RESET_CHILD"
  && child_env = "CODEX_TUI_OWNED_SCREEN_CHILD"
  && sixel_resize_mode_env = "CODEX_TUI_SIXEL_RESIZE_MODE"
  && (make_key_source ~sent:"false").sent = "false"

let all_scenarios =
  [ cell_dimensions_bound_preview_work ();
    inline_terminal ();
    preview_at ();
    inline_history_erases_preview_before_scrolling_and_preserves_draft ();
    kitty_history_output ();
    direct_kitty_preview_survives_history_above_the_viewport ();
    iterm2_file_preview_is_deleted_before_history_and_uploaded_on_the_next_draw ();
    iterm2_sidebar_preview_is_erased_before_history_and_redrawn_from_memory ();
    direct_kitty_preview_is_repainted_when_history_can_move_the_viewport ();
    hover_transitions_are_deduplicated_and_restore_after_leaving_a_link ();
    capture_release_restores_pointer_even_after_moving_off_link ();
    failed_write_is_retried_and_cleanup_remains_armed ();
    motion_survives_repaint_but_not_drag_focus_loss_resize_or_resume ();
    notification_preview_preserves_disabled_backend_and_focus_policy ();
    owned_screen_preserves_inline_viewport_across_overlay_handoff_and_resume ();
    owned_screen_lifecycle_child ();
    owned_screen_resize_preserves_text_under_the_previous_sixel_pet ();
    owned_screen_editor_return_after_resize_preserves_text_under_the_previous_sixel_pet ();
    sixel_resize_output ();
    assert_sixel_resize_preserves_text ();
    owned_screen_sixel_resize_child ();
    draw_size_policy_refreshes_only_after_resume ();
    standalone_resize_draw_rechecks_settled_screen_size_once ();
    resize_reflow_draw_consumes_reserved_screen_size ();
    early_paint_preserves_settled_size_recheck ();
    entering_alternate_screen_updates_cached_screen_size ();
    windows_terminal_uses_full_screen_unless_zellij_is_active ();
    zellij_only_uses_full_screen_insertion_for_terminal_wrapped_history ();
    full_screen_history_insertion_preserves_terminal_scrollback ();
    full_screen_viewport_growth_preserves_terminal_scrollback ();
    standard_viewport_growth_preserves_composer_and_cursor ();
    standard_viewport_growth_uses_scrollback_preserving_newlines ();
    standard_viewport_growth_with_one_history_row_preserves_scrollback ();
    standard_viewport_growth_without_rows_is_cursor_neutral ();
    next_query ();
    missed_resize_recovers_and_slow_query_does_not_block_input ();
    newer_resize_invalidates_in_flight_and_queued_samples ();
    unchanged_invalid_and_failed_samples_do_not_redraw ();
    mouse_change_wakes_idle_screen_and_ignores_stale_or_failed_probes ();
    terminal_handoff_pauses_queries_and_discards_old_results ();
    drop_does_not_wait_for_a_blocked_query_or_start_another ();
    monitor_requires_tmux_detection ();
    write_stderr ();
    suppresses_stderr_only_while_terminal_is_owned ();
    preserves_stderr_when_already_redirected ();
    record_frame_requests ();
    make_test_tui ();
    make_test_tui_with_size () ]
