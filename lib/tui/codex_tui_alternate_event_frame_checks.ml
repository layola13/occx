(* Tui alternate-screen, event-stream and frame scheduling checks: body transcription. Upstream:
   src/tui/alternate_screen_tests.rs (15),
   src/tui/event_stream.rs (18),
   src/tui/frame_rate_limiter.rs (2),
   src/tui/frame_requester.rs (11) at 52baeae
   (46 declarations), as ordered setup/act/check/snapshot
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

(* ---- src/tui/alternate_screen_tests.rs ---- *)

(* src/tui/alternate_screen_tests.rs:12 *)
type keyboard_screens = {
  main : string;
  alternate : string;
  alternate_active : string;
  alternate_scroll : string;
}

let make_keyboard_screens ~main ~alternate ~alternate_active ~alternate_scroll =
  { main; alternate; alternate_active; alternate_scroll }

(* src/tui/alternate_screen_tests.rs:20 *)
let refreshed_mouse_policy_applies_to_fullscreen_and_overlays () =
  scenario
    [ Act "for owned in [false, true] { ... }" ]

(* src/tui/alternate_screen_tests.rs:104 *)
let alternate_scroll_is_restored_across_handoff_and_exit () =
  scenario
    [ Act "for initial_scroll in [false, true] { ... }" ]

(* src/tui/alternate_screen_tests.rs:137 *)
let editor_handoff_balances_keyboard_stacks_if_editor_leaves_the_screen () =
  scenario
    [ Act "if keyboard_modes::keyboard_enhancement_disabled() { return; }";
      Act "for editor_leaves in [false, true] { ... }" ]

(* src/tui/alternate_screen_tests.rs:176 *)
let enter_with_mouse_enabled () =
  scenario
    [ Act "screen.enter(writer, capture_mouse)?;";
      Act "if screen .mouse_capture_disabled .swap(/*val*/ false, \
      Ordering::Relaxed) && capture_mouse { ... }";
      Act "Ok(())" ]

(* src/tui/alternate_screen_tests.rs:192 *)
type fail_once = {
  output : string;
  sequence : string;
  failed : string;
}

let make_fail_once ~output ~sequence ~failed =
  { output; sequence; failed }

(* src/tui/alternate_screen_tests.rs:214 *)
let emergency_restore_cleans_up_alternate_screen_overlays () =
  scenario
    [ Act "if keyboard_modes::keyboard_enhancement_disabled() { return; }";
      Act "for close_before_restore in [false, true] { ... }" ]

(* src/tui/alternate_screen_tests.rs:252 *)
let cleanup_write_failure_does_not_pop_the_wrong_screen () =
  scenario
    [ Act "if keyboard_modes::keyboard_enhancement_disabled() { return; }";
      Act "for (sequence, stays_in_alternate) in [ \
      (b\"\\x1b[?1049h\".as_slice(), false),  \
      (b\"\\x1b[?1007l\".as_slice(), false),  \
      (b\"\\x1b[?1049l\".as_slice(), true), ] { ... }" ]

(* src/tui/alternate_screen_tests.rs:314 *)
let owned_overlay_promotion_and_handoff_balance_both_keyboard_stacks () =
  scenario
    [ Act "if keyboard_modes::keyboard_enhancement_disabled() { return; }";
      Setup "let screen = AlternateScreen::default();";
      Setup "let mut output = Vec::new();";
      Setup "let mut keyboard = KeyboardScreens::default();";
      Setup "let mut terminal = vt100::Parser::new( /*rows*/ 24, /*cols*/ 80, \
      /*scrollback_len*/ 0, );";
      Act "keyboard_modes::enable_keyboard_enhancement(&mut output);";
      Act "enter_with_mouse_enabled(&screen, &mut output, /*capture_mouse*/ \
      false).unwrap();";
      Act "keyboard.process(&output);";
      Act "terminal.process(&std::mem::take(&mut output));";
      Setup "let stacks = (keyboard.main.clone(), keyboard.alternate.clone());";
      Act "for _ in 0..2 { ... }";
      Act "screen .restore(&mut output, KeyboardRestore::ResetAfterExit) \
      .unwrap();";
      Act "keyboard.process(&output);";
      Act "terminal.process(&output);";
      Check "assert_eq!( (keyboard.state(), \
      terminal.screen().mouse_protocol_mode()), ((false, &[][..],  \
      &[][..]), vt100::MouseProtocolMode::None), );" ]

(* src/tui/alternate_screen_tests.rs:379 *)
let failed_mouse_encoding_setup_is_cleaned_up () =
  scenario
    [ Setup "let screen = AlternateScreen::default();";
      Setup "let mut output = Vec::new();";
      Act "enter_with_mouse_enabled(&screen, &mut output, /*capture_mouse*/ \
      false).unwrap();";
      Setup "let mut writer = FailOnce { output, sequence: b\"\\x1b[?1006h\", \
      failed: false, };";
      Check "assert!( screen .configure_input(&mut writer, /*capture_mouse*/ \
      true) .is_err() );";
      Act "screen.leave(&mut writer).unwrap();";
      Setup "let mut terminal = vt100::Parser::new( /*rows*/ 24, /*cols*/ 80, \
      /*scrollback_len*/ 0, );";
      Act "terminal.process(&writer.output);";
      Check "assert_eq!( ( terminal.screen().alternate_screen(), \
      terminal.screen().mouse_protocol_mode(),  \
      terminal.screen().mouse_protocol_encoding(), ), ( false,  \
      vt100::MouseProtocolMode::None,  \
      vt100::MouseProtocolEncoding::Default, ), );" ]

(* src/tui/alternate_screen_tests.rs:415 *)
let failed_mouse_cleanup_still_leaves_owned_screen_and_remains_retryable () =
  scenario
    [ Setup "let screen = AlternateScreen::default();";
      Setup "let mut output = Vec::new();";
      Act "enter_with_mouse_enabled(&screen, &mut output, /*capture_mouse*/ \
      true).unwrap();";
      Setup "let mut writer = FailOnce { output, sequence: \
      b\"\\x1b[?1006l\\x1b[?1015l\\x1b[?1003l\\x1b[?1002l\\x1b[?1000l\",  \
      failed: false, };";
      Check "assert!(screen.leave(&mut writer).is_err());";
      Act "for sequence in [ b\"\\x1b[?1003l\", b\"\\x1b[?1002l\", \
      b\"\\x1b[?1000l\", b\"\\x1b[?1006l\", ] { ... }";
      Check "assert_eq!( ( screen.is_active(), \
      screen.mouse_active.load(Ordering::Relaxed) ), (false, true), );";
      Act "screen .restore(&mut writer, KeyboardRestore::ResetAfterExit) \
      .unwrap();";
      Setup "let mut terminal = vt100::Parser::new( /*rows*/ 24, /*cols*/ 80, \
      /*scrollback_len*/ 0, );";
      Act "terminal.process(&writer.output);";
      Check "assert_eq!( ( screen.is_active(), \
      screen.mouse_active.load(Ordering::Relaxed),  \
      terminal.screen().alternate_screen(),  \
      terminal.screen().mouse_protocol_mode(), ), (false, false, false,  \
      vt100::MouseProtocolMode::None), );" ]

(* src/tui/alternate_screen_tests.rs:465 *)
let pager_capture_restores_picker_input_without_a_screen_transition () =
  scenario
    [ Setup "let screen = AlternateScreen::default();";
      Setup "let mut output = Vec::new();";
      Setup "let mut terminal = vt100::Parser::new( /*rows*/ 12, /*cols*/ 40, \
      /*scrollback_len*/ 0, );";
      Act "enter_with_mouse_enabled(&screen, &mut output, /*capture_mouse*/ \
      false).unwrap();";
      Act "terminal.process(&std::mem::take(&mut output));";
      Check "assert_eq!( terminal.screen().mouse_protocol_mode(), \
      vt100::MouseProtocolMode::None );";
      Setup "let mut input = MouseCapture::Inherit;";
      Act "for requested in [MouseCapture::Enabled, MouseCapture::Disabled] { \
      ... }";
      Act "screen.leave(&mut output).unwrap();" ]

(* src/tui/alternate_screen_tests.rs:529 *)
let failed_pager_capture_setup_restores_requested_and_actual_picker_policy () =
  scenario
    [ Setup "let screen = AlternateScreen::default();";
      Setup "let mut output = Vec::new();";
      Act "enter_with_mouse_enabled(&screen, &mut output, /*capture_mouse*/ \
      false).unwrap();";
      Setup "let mut writer = FailOnce { output, sequence: \
      b\"\\x1b[?1000h\\x1b[?1002h\\x1b[?1003h\", failed: false, };";
      Setup "let mut input = MouseCapture::Inherit;";
      Setup "let error = input .apply( &screen, &mut writer, \
      MouseCapture::Enabled, /*owned*/ false, ) .unwrap_err();";
      Check "assert_eq!(error.to_string(), \"injected cleanup write failure\");";
      Check "assert!(input == MouseCapture::Inherit);";
      Check "assert!(writer.failed);";
      Check "assert!(!screen.mouse_active.load(Ordering::Relaxed));";
      Setup "let mut terminal = vt100::Parser::new( /*rows*/ 12, /*cols*/ 40, \
      /*scrollback_len*/ 0, );";
      Act "terminal.process(&writer.output);";
      Check "assert_eq!( ( terminal.screen().alternate_screen(), \
      terminal.screen().mouse_protocol_mode() ), (true,  \
      vt100::MouseProtocolMode::None) );";
      Check "assert!(writer.output.ends_with(b\"\\x1b[?1007h\"));";
      Act "screen.leave(&mut writer).unwrap();" ]

(* src/tui/alternate_screen_tests.rs:568 *)
let identical_default_request_retries_after_failed_fallback_cleanup () =
  scenario
    [ Act "struct PartialFailure { output: Vec<u8>, failed_setup: bool, \
      failed_cleanup: bool, } impl Write for PartialFailure { fn  \
      write(&mut self, bytes: &[u8]) -> Result<usize> { if bytes ==  \
      b\"\\x1b[?1000h\\x1b[?1002h\\x1b[?1003h\" && !self.failed_se...";
      Setup "let mut writer = PartialFailure { output: Vec::new(), \
      failed_setup: false, failed_cleanup: false, };";
      Act "enter_with_mouse_enabled(&screen, &mut writer, /*capture_mouse*/ \
      false).unwrap();";
      Setup "let mut input = MouseCapture::Inherit;";
      Setup "let result = input.apply( &screen, &mut writer, \
      MouseCapture::Enabled, /*owned*/ false, );";
      Check "assert_eq!(result.unwrap_err().to_string(), \"partial setup\");";
      Check "assert!(input == MouseCapture::Inherit);";
      Check "assert!(screen.mouse_active.load(Ordering::Relaxed));";
      Check "assert!(!screen.input_configured.load(Ordering::Relaxed));";
      Act "input .apply( &screen, &mut writer, MouseCapture::Inherit, \
      /*owned*/ false, ) .unwrap();";
      Check "assert!(!screen.mouse_active.load(Ordering::Relaxed));";
      Check "assert!(screen.input_configured.load(Ordering::Relaxed));";
      Setup "let mut terminal = vt100::Parser::new( /*rows*/ 12, /*cols*/ 40, \
      /*scrollback_len*/ 0, );";
      Act "terminal.process(&writer.output);";
      Check "assert_eq!( terminal.screen().mouse_protocol_mode(), \
      vt100::MouseProtocolMode::None );";
      Act "screen.leave(&mut writer).unwrap();" ]

(* src/tui/alternate_screen_tests.rs:569 *)
type partial_failure = {
  output : string;
  failed_setup : string;
  failed_cleanup : string;
}

let make_partial_failure ~output ~failed_setup ~failed_cleanup =
  { output; failed_setup; failed_cleanup }

(* ---- src/tui/event_stream.rs ---- *)

(* src/tui/event_stream.rs:751 *)
type fake_event_source = {
  rx : string;
  tx : string;
}

let make_fake_event_source ~rx ~tx =
  { rx; tx }

(* src/tui/event_stream.rs:756 *)
type fake_event_source_handle = {
  broker : string;
}

let make_fake_event_source_handle ~broker =
  { broker }

(* src/tui/event_stream.rs:797 *)
let make_stream () =
  scenario
    [ Act "TuiEventStream::new( broker, draw_rx, terminal_focused, \
      #[cfg(unix)] crate::tui::job_control::SuspendContext::new(),  \
      #[cfg(unix)] Arc::new(AtomicBool::new(false)), )" ]

(* src/tui/event_stream.rs:813 *)
type setup_state = string * string * string * string * string
let setup_state_detail = "type SetupState = ( Arc<EventBroker<FakeEventSource>>, \
      FakeEventSourceHandle, broadcast::Sender<()>,  \
      broadcast::Receiver<()>, Arc<AtomicBool>, )"

(* src/tui/event_stream.rs:833 *)
let wheel_scrolls_without_capture_but_queued_gestures_are_ignored () =
  scenario
    [ Act "use MouseEventKind as Kind;";
      Act "use crossterm::event::MouseButton::Left;";
      Setup "let mut reports = vec![ Kind::Down(Left), Kind::ScrollUp, \
      Kind::Drag(Left), Kind::ScrollDown, Kind::Up(Left), ];";
      Act "reports.retain(|kind| should_forward_mouse(*kind, \
      /*capture_disabled*/ true));";
      Check "assert_eq!(reports, [Kind::ScrollUp, Kind::ScrollDown]);" ]

(* src/tui/event_stream.rs:849 *)
let selection_escape_does_not_overtake_input () =
  scenario
    [ Act "use crossterm::event::KeyEventKind;";
      Act "use futures::FutureExt;";
      Setup "let (broker, handle, _draw_tx, draw_rx, focused) = setup();";
      Setup "let mut stream = make_stream(broker, draw_rx, focused);";
      Setup "let mut release = KeyEvent::from(KeyCode::Enter);";
      Act "release.kind = KeyEventKind::Release;";
      Setup "let escape = KeyEvent::from(KeyCode::Esc);";
      Act "handle.send(Ok(Event::Key(release)));";
      Act "handle.send(Ok(Event::Key(escape)));";
      Check "assert_eq!(stream.wait_for_selection_escape().now_or_never(), \
      Some(()));";
      Check "assert!(matches!(stream.next().await, Some(TuiEvent::Key(k)) if k \
      == release));";
      Act "for event in [ Event::Key(KeyCode::Enter.into()), \
      Event::Paste(\"draft\".into()), ] { ... }" ]

(* src/tui/event_stream.rs:882 *)
let canceling_a_download_preserves_other_input () =
  scenario
    [ Setup "let (broker, handle, _draw_tx, draw_rx, focused) = setup();";
      Setup "let mut stream = make_stream(broker, draw_rx, focused);";
      Setup "let key = KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE);";
      Act "handle.send(Ok(Event::Key(KeyEvent::new( KeyCode::Enter, \
      KeyModifiers::NONE, ))));";
      Act "handle.send(Ok(Event::Key(KeyCode::Tab.into())));";
      Act "for _ in 0..1100 { handle.send(Ok(Event::Key(key))); }";
      Act "handle.send(Ok(Event::Key(KeyEvent::new( KeyCode::Esc, \
      KeyModifiers::NONE, ))));";
      Act "stream .wait_for_cancel( |key| key.code == KeyCode::Esc, |key| \
      matches!(key.code, KeyCode::Enter | KeyCode::Tab), ) .await;";
      Check "for _ in 0..2 { assert!(matches!( stream.next_event(/*draw_only*/ \
      false).await, Some(TerminalInput::SelectMention) )); }";
      Check "for _ in 0..1100 { assert!(matches!(stream.next().await, \
      Some(TuiEvent::Key(k)) if k == key)); }" ]

(* src/tui/event_stream.rs:916 *)
let mouse_events_preserve_coordinates_and_do_not_consume_the_next_key () =
  scenario
    [ Setup "let (broker, handle, _draw_tx, draw_rx, terminal_focused) = \
      setup();";
      Setup "let mut stream = make_stream(broker, draw_rx, terminal_focused);";
      Setup "let expected = MouseEvent { kind: \
      MouseEventKind::Drag(crossterm::event::MouseButton::Left), column:  \
      123, row: 42, modifiers: KeyModifiers::SHIFT, };";
      Act "handle.send(Ok(Event::Mouse(expected)));";
      Act "match stream.next().await { ... }";
      Setup "let expected = KeyEvent::new(KeyCode::Char('a'), \
      KeyModifiers::NONE);";
      Act "handle.send(Ok(Event::Key(expected)));";
      Act "match stream.next().await { ... }" ]

(* src/tui/event_stream.rs:939 *)
let only_captured_divider_motion_is_coalesced_and_stops_at_input_boundaries () =
  scenario
    [ Setup "let (broker, handle, _draw_tx, draw_rx, terminal_focused) = \
      setup();";
      Setup "let mut stream = make_stream(broker, draw_rx, terminal_focused);";
      Setup "let left = crossterm::event::MouseButton::Left;";
      Setup "let mouse = |kind, column| MouseEvent { kind, column, row: 4, \
      modifiers: KeyModifiers::NONE, };";
      Setup "let drag = |column| mouse(MouseEventKind::Drag(left), column);";
      Act "for column in [8, 9] { handle.send(Ok(Event::Mouse(drag(column))))\
      ; }";
      Act "handle.send(Ok(Event::FocusLost));";
      Act "handle.send(Ok(Event::FocusGained));";
      Check "for column in [8, 9] { assert!(matches!(stream.next().await, \
      Some(TuiEvent::Mouse(m)) if m == drag(column))); }";
      Check "assert!(matches!(stream.next().await, Some(TuiEvent::FocusLost)));";
      Check "assert!(matches!(stream.next().await, \
      Some(TuiEvent::FocusGained)));";
      Check "assert!(matches!(stream.next().await, Some(TuiEvent::Mouse(m)) if \
      m == drag(10)));";
      Check "assert!(matches!(stream.next().await, Some(TuiEvent::Mouse(m)) if \
      m == drag(11)));";
      Check "assert!(matches!(stream.next().await, Some(TuiEvent::Mouse(m)) if \
      m == drag(13)));";
      Check "assert!(matches!(stream.next().await, Some(TuiEvent::FocusLost)));";
      Check "assert!(matches!(stream.next().await, Some(TuiEvent::Mouse(m)) if \
      m == drag(14)));";
      Check "assert!(matches!(stream.next().await, Some(TuiEvent::Mouse(m)) if \
      m == release));";
      Check "assert!(matches!(stream.next().await, Some(TuiEvent::Key(k)) if \
      k.code == KeyCode::Enter));" ]

(* src/tui/event_stream.rs:987 *)
let focus_lost_is_forwarded_and_updates_terminal_state () =
  scenario
    [ Setup "let (broker, handle, _draw_tx, draw_rx, terminal_focused) = \
      setup();";
      Setup "let mut stream = make_stream(broker, draw_rx, \
      terminal_focused.clone());";
      Act "handle.send(Ok(Event::FocusLost));";
      Check "assert!(matches!(stream.next().await, Some(TuiEvent::FocusLost)));";
      Check "assert!(!terminal_focused.load(Ordering::Relaxed));" ]

(* src/tui/event_stream.rs:998 *)
let focus_lost_consumed_by_startup_remains_visible_to_the_tui () =
  scenario
    [ Setup "let (broker, handle, _draw_tx, draw_rx, terminal_focused) = \
      setup();";
      Setup "let mut tui = crate::tui::test_support::make_test_tui().expect(\"t\
      est tui\");";
      Act "tui.terminal_focused = terminal_focused.clone();";
      Setup "let mut startup_events = make_stream(broker, draw_rx, \
      terminal_focused);";
      Check "assert!(tui.is_terminal_focused());";
      Act "handle.send(Ok(Event::FocusLost));";
      Check "assert!(matches!( startup_events.next().await, \
      Some(TuiEvent::FocusLost) ));";
      Check "assert!(!tui.is_terminal_focused());" ]

(* src/tui/event_stream.rs:1015 *)
let focus_gained_preserves_already_queued_key () =
  scenario
    [ Setup "let (broker, handle, _draw_tx, draw_rx, terminal_focused) = \
      setup();";
      Act "terminal_focused.store(false, Ordering::Relaxed);";
      Setup "let mut stream = make_stream(broker.clone(), draw_rx, \
      terminal_focused.clone());";
      Setup "let expected_key = KeyEvent::new(KeyCode::Char('f'), \
      KeyModifiers::NONE);";
      Act "handle.send(Ok(Event::FocusGained));";
      Act "handle.send(Ok(Event::Key(expected_key)));";
      Check "assert!(matches!(stream.next().await, \
      Some(TuiEvent::FocusGained)));";
      Check "assert!(terminal_focused.load(Ordering::Relaxed));";
      Check "assert!(matches!( &broker .state .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner) .source,  \
      EventBrokerState::Running(_) ));";
      Setup "let next = timeout(Duration::from_millis(/*millis*/ 100), \
      stream.next()) .await .expect(\"focus handling discarded an  \
      already queued key\");";
      Act "match next { ... }" ]

(* src/tui/event_stream.rs:1046 *)
let draw_and_key_events_yield_both () =
  scenario
    [ Setup "let (broker, handle, draw_tx, draw_rx, terminal_focused) = \
      setup();";
      Setup "let mut stream = make_stream(broker, draw_rx, terminal_focused);";
      Setup "let expected_key = KeyEvent::new(KeyCode::Char('a'), \
      KeyModifiers::NONE);";
      Setup "let _ = draw_tx.send(());";
      Act "handle.send(Ok(Event::Key(expected_key)));";
      Setup "let first = stream.next().await.unwrap();";
      Setup "let second = stream.next().await.unwrap();";
      Setup "let mut saw_draw = false;";
      Setup "let mut saw_key = false;";
      Act "for event in [first, second] { ... }";
      Check "assert!(saw_draw && saw_key, \"expected both draw and key \
      events\");" ]

(* src/tui/event_stream.rs:1076 *)
let lagged_draw_maps_to_draw () =
  scenario
    [ Setup "let (broker, _handle, draw_tx, draw_rx, terminal_focused) = \
      setup();";
      Setup "let mut stream = make_stream(broker, draw_rx.resubscribe(), \
      terminal_focused);";
      Setup "let _ = draw_tx.send(());";
      Setup "let _ = draw_tx.send(());";
      Setup "let first = stream.next().await;";
      Check "assert!(matches!(first, Some(TuiEvent::Draw)));" ]

(* src/tui/event_stream.rs:1089 *)
let resize_event_maps_to_resize () =
  scenario
    [ Setup "let (broker, handle, _draw_tx, draw_rx, terminal_focused) = \
      setup();";
      Setup "let mut stream = make_stream(broker, draw_rx, terminal_focused);";
      Act "handle.send(Ok(Event::Resize(80, 24)));";
      Setup "let next = stream.next().await;";
      Check "assert!(matches!( next, Some(TuiEvent::Resize(ratatui::layout::Siz\
      e { width: 80, height: 24 })) ));" ]

(* src/tui/event_stream.rs:1106 *)
let error_or_eof_ends_stream () =
  scenario
    [ Setup "let (broker, handle, _draw_tx, draw_rx, terminal_focused) = \
      setup();";
      Setup "let mut stream = make_stream(broker, draw_rx, terminal_focused);";
      Act "handle.send(Err(std::io::Error::other(\"boom\")));";
      Setup "let next = stream.next().await;";
      Check "assert!(next.is_none());" ]

(* src/tui/event_stream.rs:1117 *)
let resume_wakes_paused_stream () =
  scenario
    [ Setup "let (broker, handle, _draw_tx, draw_rx, terminal_focused) = \
      setup();";
      Setup "let mut stream = make_stream(broker.clone(), draw_rx, \
      terminal_focused);";
      Act "broker.pause_events();";
      Setup "let task = tokio::spawn(async move { stream.next().await });";
      Act "tokio::task::yield_now().await;";
      Act "broker.resume_events();";
      Setup "let expected_key = KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::NONE);";
      Act "handle.send(Ok(Event::Key(expected_key)));";
      Setup "let event = timeout(Duration::from_millis(100), task) .await \
      .expect(\"timed out waiting for resumed event\") .expect(\"join  \
      failed\");";
      Act "match event { ... }" ]

(* src/tui/event_stream.rs:1141 *)
let resume_wakes_pending_stream () =
  scenario
    [ Setup "let (broker, handle, _draw_tx, draw_rx, terminal_focused) = \
      setup();";
      Setup "let mut stream = make_stream(broker.clone(), draw_rx, \
      terminal_focused);";
      Setup "let task = tokio::spawn(async move { stream.next().await });";
      Act "tokio::task::yield_now().await;";
      Act "broker.pause_events();";
      Act "broker.resume_events();";
      Setup "let expected_key = KeyEvent::new(KeyCode::Char('p'), \
      KeyModifiers::NONE);";
      Act "handle.send(Ok(Event::Key(expected_key)));";
      Setup "let event = timeout(Duration::from_millis(100), task) .await \
      .expect(\"timed out waiting for resumed event\") .expect(\"join  \
      failed\");";
      Act "match event { ... }" ]

(* ---- src/tui/frame_rate_limiter.rs ---- *)

(* src/tui/frame_rate_limiter.rs:45 *)
let default_does_not_clamp () =
  scenario
    [ Setup "let t0 = Instant::now();";
      Setup "let limiter = FrameRateLimiter::default();";
      Check "assert_eq!(limiter.clamp_deadline(t0), t0);" ]

(* src/tui/frame_rate_limiter.rs:52 *)
let clamps_to_min_interval_since_last_emit () =
  scenario
    [ Setup "let t0 = Instant::now();";
      Setup "let mut limiter = FrameRateLimiter::default();";
      Check "assert_eq!(limiter.clamp_deadline(t0), t0);";
      Act "limiter.mark_emitted(t0);";
      Setup "let too_soon = t0 + Duration::from_millis(1);";
      Check "assert_eq!(limiter.clamp_deadline(too_soon), t0 + \
      MIN_FRAME_INTERVAL);" ]

(* ---- src/tui/frame_requester.rs ---- *)

(* src/tui/frame_requester.rs:67 *)
let test_dummy () =
  scenario
    [ Setup "let (tx, _rx) = mpsc::unbounded_channel();";
      Act "FrameRequester { frame_schedule_tx: tx, }" ]

(* src/tui/frame_requester.rs:152 *)
let test_channel () =
  scenario
    [ Setup "let (tx, rx) = mpsc::unbounded_channel();";
      Act "( FrameRequester { frame_schedule_tx: tx, }, rx, )" ]

(* src/tui/frame_requester.rs:164 *)
let test_schedule_frame_immediate_triggers_once () =
  scenario
    [ Setup "let (draw_tx, mut draw_rx) = broadcast::channel(16);";
      Setup "let requester = FrameRequester::new(draw_tx);";
      Act "requester.schedule_frame();";
      Act "time::advance(Duration::from_millis(1)).await;";
      Setup "let first = draw_rx .recv() .timeout(Duration::from_millis(50)) \
      .await .expect(\"timed out waiting for first draw\");";
      Check "assert!(first.is_ok(), \"broadcast closed unexpectedly\");";
      Setup "let second = draw_rx.recv().timeout(Duration::from_millis(20)).awa\
      it;";
      Check "assert!(second.is_err(), \"unexpected extra draw received\");" ]

(* src/tui/frame_requester.rs:187 *)
let test_schedule_frame_in_triggers_at_delay () =
  scenario
    [ Setup "let (draw_tx, mut draw_rx) = broadcast::channel(16);";
      Setup "let requester = FrameRequester::new(draw_tx);";
      Act "time::advance(Duration::from_secs(1)).await;";
      Act "requester.schedule_frame_in(Duration::from_millis(50));";
      Act "time::advance(Duration::from_millis(30)).await;";
      Setup "let early = draw_rx.recv().timeout(Duration::from_millis(10)).awai\
      t;";
      Check "assert!(early.is_err(), \"draw fired too early\");";
      Act "time::advance(Duration::from_millis(25)).await;";
      Setup "let first = draw_rx .recv() .timeout(Duration::from_millis(50)) \
      .await .expect(\"timed out waiting for scheduled draw\");";
      Check "assert!(first.is_ok(), \"broadcast closed unexpectedly\");";
      Setup "let second = draw_rx.recv().timeout(Duration::from_millis(20)).awa\
      it;";
      Check "assert!(second.is_err(), \"unexpected extra draw received\");" ]

(* src/tui/frame_requester.rs:215 *)
let test_coalesces_multiple_requests_into_single_draw () =
  scenario
    [ Setup "let (draw_tx, mut draw_rx) = broadcast::channel(16);";
      Setup "let requester = FrameRequester::new(draw_tx);";
      Act "for _ in 0..1_000 { requester.schedule_frame(); }";
      Act "time::advance(Duration::from_millis(1)).await;";
      Setup "let first = draw_rx .recv() .timeout(Duration::from_millis(50)) \
      .await .expect(\"timed out waiting for coalesced draw\");";
      Check "assert!(first.is_ok(), \"broadcast closed unexpectedly\");";
      Act "requester.schedule_frame_in(Duration::from_millis(50));";
      Setup "let early = draw_rx.recv().timeout(Duration::from_millis(20)).awai\
      t;";
      Check "assert!(early.is_err(), \"unexpected extra draw received\");";
      Act "draw_rx .recv() .timeout(Duration::from_millis(50)) .await \
      .expect(\"timed out waiting for the next batch\")  \
      .expect(\"broadcast closed unexpectedly\");" ]

(* src/tui/frame_requester.rs:248 *)
let test_coalesces_mixed_immediate_and_delayed_requests () =
  scenario
    [ Setup "let (draw_tx, mut draw_rx) = broadcast::channel(16);";
      Setup "let requester = FrameRequester::new(draw_tx);";
      Act "requester.schedule_frame_in(Duration::from_millis(100));";
      Act "requester.schedule_frame();";
      Act "time::advance(Duration::from_millis(1)).await;";
      Setup "let first = draw_rx .recv() .timeout(Duration::from_millis(50)) \
      .await .expect(\"timed out waiting for coalesced immediate  \
      draw\");";
      Check "assert!(first.is_ok(), \"broadcast closed unexpectedly\");";
      Setup "let second = draw_rx.recv().timeout(Duration::from_millis(120)).aw\
      ait;";
      Check "assert!(second.is_err(), \"unexpected extra draw received\");" ]

(* src/tui/frame_requester.rs:271 *)
let test_limits_draw_notifications_to_120fps () =
  scenario
    [ Setup "let (draw_tx, mut draw_rx) = broadcast::channel(16);";
      Setup "let requester = FrameRequester::new(draw_tx);";
      Act "requester.schedule_frame();";
      Act "time::advance(Duration::from_millis(1)).await;";
      Setup "let first = draw_rx .recv() .timeout(Duration::from_millis(50)) \
      .await .expect(\"timed out waiting for first draw\");";
      Check "assert!(first.is_ok(), \"broadcast closed unexpectedly\");";
      Act "requester.schedule_frame();";
      Act "time::advance(Duration::from_millis(1)).await;";
      Setup "let early = draw_rx.recv().timeout(Duration::from_millis(1)).await\
      ;";
      Check "assert!( early.is_err(), \"draw fired too early; expected max \
      120fps (min interval {MIN_FRAME_INTERVAL:?})\" );";
      Act "time::advance(MIN_FRAME_INTERVAL).await;";
      Setup "let second = draw_rx .recv() .timeout(Duration::from_millis(50)) \
      .await .expect(\"timed out waiting for second draw\");";
      Check "assert!(second.is_ok(), \"broadcast closed unexpectedly\");" ]

(* src/tui/frame_requester.rs:302 *)
let test_late_draw_still_limits_the_next_frame () =
  scenario
    [ Setup "let (draw_tx, mut draw_rx) = broadcast::channel(16);";
      Setup "let requester = FrameRequester::new(draw_tx);";
      Act "requester.schedule_frame();";
      Act "time::advance(MIN_FRAME_INTERVAL * 2).await;";
      Act "draw_rx .recv() .timeout(Duration::from_millis(50)) .await \
      .expect(\"timed out waiting for overdue draw\")  \
      .expect(\"broadcast closed unexpectedly\");";
      Act "requester.schedule_frame();";
      Act "draw_rx .recv() .timeout(Duration::from_millis(1)) .await \
      .expect_err(\"a late draw must not trigger a redraw burst\");";
      Act "time::advance(MIN_FRAME_INTERVAL).await;";
      Act "draw_rx .recv() .timeout(Duration::from_millis(50)) .await \
      .expect(\"timed out waiting for rate-limited draw\")  \
      .expect(\"broadcast closed unexpectedly\");" ]

(* src/tui/frame_requester.rs:332 *)
let test_rate_limit_clamps_early_delayed_requests () =
  scenario
    [ Setup "let (draw_tx, mut draw_rx) = broadcast::channel(16);";
      Setup "let requester = FrameRequester::new(draw_tx);";
      Act "requester.schedule_frame();";
      Act "time::advance(Duration::from_millis(1)).await;";
      Setup "let first = draw_rx .recv() .timeout(Duration::from_millis(50)) \
      .await .expect(\"timed out waiting for first draw\");";
      Check "assert!(first.is_ok(), \"broadcast closed unexpectedly\");";
      Act "requester.schedule_frame_in(Duration::from_millis(1));";
      Act "time::advance(MIN_FRAME_INTERVAL / 2).await;";
      Setup "let too_early = draw_rx.recv().timeout(Duration::from_millis(1)).a\
      wait;";
      Check "assert!( too_early.is_err(), \"draw fired too early; expected max \
      120fps (min interval {MIN_FRAME_INTERVAL:?})\" );";
      Act "time::advance(MIN_FRAME_INTERVAL).await;";
      Setup "let second = draw_rx .recv() .timeout(Duration::from_millis(50)) \
      .await .expect(\"timed out waiting for clamped draw\");";
      Check "assert!(second.is_ok(), \"broadcast closed unexpectedly\");" ]

(* src/tui/frame_requester.rs:364 *)
let test_rate_limit_does_not_delay_future_draws () =
  scenario
    [ Setup "let (draw_tx, mut draw_rx) = broadcast::channel(16);";
      Setup "let requester = FrameRequester::new(draw_tx);";
      Act "requester.schedule_frame();";
      Act "time::advance(Duration::from_millis(1)).await;";
      Setup "let first = draw_rx .recv() .timeout(Duration::from_millis(50)) \
      .await .expect(\"timed out waiting for first draw\");";
      Check "assert!(first.is_ok(), \"broadcast closed unexpectedly\");";
      Act "requester.schedule_frame_in(Duration::from_millis(50));";
      Act "time::advance(Duration::from_millis(48)).await;";
      Setup "let early = draw_rx.recv().timeout(Duration::from_millis(1)).await\
      ;";
      Check "assert!(early.is_err(), \"draw fired too early\");";
      Act "time::advance(Duration::from_millis(2)).await;";
      Setup "let second = draw_rx .recv() .timeout(Duration::from_millis(50)) \
      .await .expect(\"timed out waiting for delayed draw\");";
      Check "assert!(second.is_ok(), \"broadcast closed unexpectedly\");" ]

(* src/tui/frame_requester.rs:393 *)
let test_multiple_delayed_requests_coalesce_to_earliest () =
  scenario
    [ Setup "let (draw_tx, mut draw_rx) = broadcast::channel(16);";
      Setup "let requester = FrameRequester::new(draw_tx);";
      Act "requester.schedule_frame_in(Duration::from_millis(100));";
      Act "requester.schedule_frame_in(Duration::from_millis(20));";
      Act "requester.schedule_frame_in(Duration::from_millis(120));";
      Act "time::advance(Duration::from_millis(9)).await;";
      Setup "let early = draw_rx.recv().timeout(Duration::from_millis(10)).awai\
      t;";
      Check "assert!(early.is_err(), \"draw fired too early\");";
      Act "time::advance(Duration::from_millis(20)).await;";
      Setup "let first = draw_rx .recv() .timeout(Duration::from_millis(50)) \
      .await .expect(\"timed out waiting for earliest coalesced draw\");";
      Check "assert!(first.is_ok(), \"broadcast closed unexpectedly\");";
      Setup "let second = draw_rx.recv().timeout(Duration::from_millis(120)).aw\
      ait;";
      Check "assert!(second.is_err(), \"unexpected extra draw received\");" ]

(* ---- executable semantic pins ---- *)
(* tui/frame_rate_limiter.rs: 120 FPS clamp, MIN_FRAME_INTERVAL
   8_333_334 ns; first deadline unclamped, early deadlines
   clamped forward to last_emit + interval. *)
let min_frame_interval_ns = 8_333_334

type frame_rate_limiter = { last_emitted_ns : int option }

let clamp_deadline limiter requested_ns =
  match limiter.last_emitted_ns with
  | None -> requested_ns
  | Some last -> max requested_ns (last + min_frame_interval_ns)

let frame_rate_limiter_pin =
  clamp_deadline { last_emitted_ns = None } 1_000 = 1_000
  && clamp_deadline { last_emitted_ns = Some 0 } 1_000_000
     = min_frame_interval_ns
  && clamp_deadline { last_emitted_ns = Some 0 }
       (min_frame_interval_ns + 1)
     = min_frame_interval_ns + 1

let all_scenarios =
  [ refreshed_mouse_policy_applies_to_fullscreen_and_overlays ();
    alternate_scroll_is_restored_across_handoff_and_exit ();
    editor_handoff_balances_keyboard_stacks_if_editor_leaves_the_screen ();
    enter_with_mouse_enabled ();
    emergency_restore_cleans_up_alternate_screen_overlays ();
    cleanup_write_failure_does_not_pop_the_wrong_screen ();
    owned_overlay_promotion_and_handoff_balance_both_keyboard_stacks ();
    failed_mouse_encoding_setup_is_cleaned_up ();
    failed_mouse_cleanup_still_leaves_owned_screen_and_remains_retryable ();
    pager_capture_restores_picker_input_without_a_screen_transition ();
    failed_pager_capture_setup_restores_requested_and_actual_picker_policy ();
    identical_default_request_retries_after_failed_fallback_cleanup ();
    make_stream ();
    wheel_scrolls_without_capture_but_queued_gestures_are_ignored ();
    selection_escape_does_not_overtake_input ();
    canceling_a_download_preserves_other_input ();
    mouse_events_preserve_coordinates_and_do_not_consume_the_next_key ();
    only_captured_divider_motion_is_coalesced_and_stops_at_input_boundaries ();
    focus_lost_is_forwarded_and_updates_terminal_state ();
    focus_lost_consumed_by_startup_remains_visible_to_the_tui ();
    focus_gained_preserves_already_queued_key ();
    draw_and_key_events_yield_both ();
    lagged_draw_maps_to_draw ();
    resize_event_maps_to_resize ();
    error_or_eof_ends_stream ();
    resume_wakes_paused_stream ();
    resume_wakes_pending_stream ();
    default_does_not_clamp ();
    clamps_to_min_interval_since_last_emit ();
    test_dummy ();
    test_channel ();
    test_schedule_frame_immediate_triggers_once ();
    test_schedule_frame_in_triggers_at_delay ();
    test_coalesces_multiple_requests_into_single_draw ();
    test_coalesces_mixed_immediate_and_delayed_requests ();
    test_limits_draw_notifications_to_120fps ();
    test_late_draw_still_limits_the_next_frame ();
    test_rate_limit_clamps_early_delayed_requests ();
    test_rate_limit_does_not_delay_future_draws ();
    test_multiple_delayed_requests_coalesce_to_earliest () ]
