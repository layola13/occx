(* Tui windows console, input-session, key-sequence and startup-handoff checks: body transcription. Upstream:
   src/tui/windows_console_tests.rs (12),
   src/tui/windows_input_session_tests.rs (16),
   src/tui/windows_key_sequence_tests.rs (9),
   src/tui/windows_startup_handoff_tests.rs (7) at 52baeae
   (44 declarations), as ordered setup/act/check/snapshot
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

(* ---- src/tui/windows_console_tests.rs ---- *)

(* src/tui/windows_console_tests.rs:40 *)
let child_env = "CODEX_TUI_CONSOLE_TEST_CHILD"

(* src/tui/windows_console_tests.rs:42 *)
let console_mode () =
  scenario
    [ Setup "let mut mode = 0;";
      Setup "let result = unsafe { GetConsoleMode(input.as_raw_handle(), &mut \
      mode) };";
      Check "assert_ne!(result, 0, \"{}\", std::io::Error::last_os_error());";
      Act "mode" ]

(* src/tui/windows_console_tests.rs:50 *)
let run_console_test () =
  scenario
    [ Setup "let output = Command::new(std::env::current_exe().expect(\"test \
      binary\")) .args([ \"--exact\",  \
      &format!(\"tui::windows_console_tests::{test}\"), \"--nocapture\",  \
      ]) .env(CHILD_ENV, child) .creation_flags(CREATE_NEW_CONSOLE)  \
      .output() .expect(\"r...";
      Setup "let stdout = String::from_utf8(output.stdout).unwrap();";
      Check "assert!( output.status.success() && stdout.contains(\"1 passed\"), \
      \"stdout: {stdout}\\nstderr: {}\",  \
      String::from_utf8_lossy(&output.stderr), );";
      Act "stdout" ]

(* src/tui/windows_console_tests.rs:70 *)
let private_console () =
  scenario
    [ Act "if std::env::var_os(CHILD_ENV).is_none() { run_console_test(test, \
      /*child*/ \"default\"); return None; }";
      Setup "let input = OpenOptions::new() .read(true) .write(true) \
      .open(\"CONIN$\") .expect(\"open console input\");";
      Act "Some(input)" ]

(* src/tui/windows_console_tests.rs:85 *)
let release_probe_preserves_console_input () =
  scenario
    [ Setup "let Some(input) = private_console(\"release_probe_preserves_consol\
      e_input\") else { return; };";
      Setup "let handle = input.as_raw_handle();";
      Setup "let mut release = INPUT_RECORD { EventType: KEY_EVENT as u16, \
      ..Default::default() };";
      Act "release.Event.KeyEvent.wRepeatCount = 1;";
      Act "release.Event.KeyEvent.wVirtualKeyCode = u16::from(b'X');";
      Act "release.Event.KeyEvent.uChar.UnicodeChar = u16::from(b'x');";
      Setup "let mut press = release;";
      Act "press.Event.KeyEvent.bKeyDown = 1;";
      Setup "let focus = INPUT_RECORD { EventType: FOCUS_EVENT as u16, \
      ..Default::default() };";
      Check "assert!(release_may_be_queued(INVALID_HANDLE_VALUE));";
      Act "for (record, expected) in [(release, true), (press, false), \
      (focus, false)] { ... }" ]

(* src/tui/windows_console_tests.rs:125 *)
let mouse_capture_restores_console_mode_and_encoding () =
  scenario
    [ Setup "let Some(input) = private_console(\"mouse_capture_restores_console\
      _mode_and_encoding\") else { return; };";
      Setup "let initial_mode = console_mode(&input) & !ENABLE_MOUSE_INPUT;";
      Setup "let result = unsafe { SetConsoleMode(input.as_raw_handle(), \
      initial_mode) };";
      Check "assert_ne!(result, 0, \"{}\", std::io::Error::last_os_error());";
      Setup "let original_mode = console_mode(&input);";
      Check "assert_eq!(original_mode & ENABLE_MOUSE_INPUT, 0);";
      Setup "let screen = AlternateScreen::default();";
      Setup "let mut output = Vec::new();";
      Setup "let mut terminal = vt100::Parser::new( /*rows*/ 24, /*cols*/ 80, \
      /*scrollback_len*/ 0, );";
      Act "screen .configure_input(&mut output, /*capture_mouse*/ true) \
      .unwrap();";
      Act "terminal.process(&std::mem::take(&mut output));";
      Check "assert_ne!(console_mode(&input) & ENABLE_MOUSE_INPUT, 0);";
      Check "assert_eq!( terminal.screen().mouse_protocol_encoding(), \
      vt100::MouseProtocolEncoding::Sgr, );";
      Act "screen .configure_input(&mut output, /*capture_mouse*/ false) \
      .unwrap();";
      Act "terminal.process(&output);";
      Check "assert_eq!( ( console_mode(&input), \
      terminal.screen().mouse_protocol_encoding() ), (original_mode,  \
      vt100::MouseProtocolEncoding::Default), );" ]

(* src/tui/windows_console_tests.rs:164 *)
type input_console = {
  input : string;
  original : string;
}

let make_input_console ~input ~original =
  { input; original }

(* src/tui/windows_console_tests.rs:223 *)
let assert_batch_decoded () =
  scenario
    [ Setup "let mut pending = 0;";
      Check "assert_ne!( unsafe { GetNumberOfConsoleInputEvents(self.input.as_r\
      aw_handle(), &mut pending) }, 0 );";
      Check "assert_eq!(pending, 0, \"Crossterm must own the rest of the input \
      batch\");" ]

(* src/tui/windows_console_tests.rs:242 *)
let next_input () =
  scenario
    [ Act "tokio::time::timeout(Duration::from_secs(/*secs*/ 2), async { loop \
      { match events.next().await.expect(\"TUI input stream ended\") {  \
      TuiEvent::Key(key) => break Event::Key(key), TuiEvent::Paste(text)  \
      => break Event::Paste(text), _ => {} } }..." ]

(* src/tui/windows_console_tests.rs:257 *)
let fullscreen_editor_restores_vt_after_mouse_release () =
  scenario
    [ Setup "let Some(console) = InputConsole::new(\"fullscreen_editor_restores\
      _vt_after_mouse_release\") else { return; };";
      Setup "let handle = console.input.as_raw_handle();";
      Setup "let mut tui = super::test_support::make_test_tui().unwrap();";
      Act "for original in [0x98, 0x298] { ... }" ]

(* src/tui/windows_console_tests.rs:291 *)
let editor_handoff_preserves_partial_paste_and_discards_queued_enter () =
  scenario
    [ Setup "let test = \"editor_handoff_preserves_partial_paste_and_discards_q\
      ueued_enter\";";
      Setup "let Ok(report) = std::env::var(CHILD_ENV) else { for (case, \
      restore) in [(\"1\", 'l'), (\"2\", 'l'), (\"vt:1\", 'h'),  \
      (\"vt:2\", 'l')] { let output = run_console_test(test, case); let  \
      (first, rest) = output.split_once(\"editor started\").unwrap();...";
      Setup "let console = InputConsole::new(test).unwrap();";
      Setup "let (original, report) = match report.strip_prefix(\"vt:\") { \
      Some(report) => (0x298, report), None => (0x98, report.as_str()),  \
      };";
      Check "assert_ne!( unsafe { SetConsoleMode(console.input.as_raw_handle(), \
      original) }, 0 );";
      Act "super::windows_console::set_input_record_mode().unwrap();";
      Act "console.inject(&format!(\"\\x1b[?2004;1$y\\x1b[?9001;{report}$y\")\
      );";
      Act "super::windows_console::negotiate_framed_paste();";
      Check "assert_ne!(framed_mode & ENABLE_VIRTUAL_TERMINAL_INPUT, 0);";
      Check "assert_eq!(next_input(&mut events).await, \
      Event::Key(open_editor));";
      Check "assert_eq!(result.unwrap_err().kind(), \
      std::io::ErrorKind::TimedOut);";
      Check "assert_eq!(console_mode(&console.input), framed_mode);";
      Check "assert!(super::windows_console::framed_paste_enabled());";
      Check "assert_eq!( next_input(&mut events).await, \
      Event::Paste(\"first\\nlast\".to_string()) );";
      Check "assert_eq!( next_input(&mut events).await, \
      Event::Key(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE))  \
      );";
      Check "assert_eq!(next_input(&mut events).await, \
      Event::Key(open_editor));";
      Check "assert!(tui.is_alt_screen_active());";
      Check "assert!(super::ALTERNATE_SCREEN.is_mouse_active());";
      Check "assert_eq!(result, InputResult::None, \"stale Enter submitted the \
      draft\");";
      Check "assert_eq!(composer.current_text(), \"edited!\");";
      Check "assert_eq!(text, \"edited!\");" ]

(* src/tui/windows_console_tests.rs:431 *)
let startup_handoff_tests_module = "#[path = \"windows_startup_handoff_tests.rs\"] mod \
      startup_handoff_tests;"

(* ---- src/tui/windows_input_session_tests.rs ---- *)

(* src/tui/windows_input_session_tests.rs:19 *)
type win32_input_mode =
  | Enabled
  | Disabled
let win32_input_mode_variants = [ Enabled; Disabled ]

(* src/tui/windows_input_session_tests.rs:25 *)
let vt_input = 0x298

(* src/tui/windows_input_session_tests.rs:27 *)
let start_framed () =
  scenario
    [ Act "session.begin(Some(mode), out).unwrap();";
      Check "assert!(session.prepare_for_probe(Some(input_record_mode(mode)), \
      out));";
      Act "session.enable(reporting, out, || Ok(())).unwrap();" ]

(* src/tui/windows_input_session_tests.rs:54 *)
let exit_restores_reporting_for_the_original_input_reader () =
  scenario
    [ Act "for (initial_mode, expected_mode, expected_output) in [ (VT_INPUT, \
      0x2d8, b\"\\x1b[?9001h\\x1b[?9001h\"), (NATIVE, 0xd8,  \
      b\"\\x1b[?9001h\\x1b[?9001l\"), ] { ... }" ]

(* src/tui/windows_input_session_tests.rs:70 *)
let repeated_setup_keeps_the_first_settings_until_release () =
  scenario
    [ Setup "let mut session = InputSession::new();";
      Act "for (original, interim, expected) in [(NATIVE, VT_INPUT, 0xd8), \
      (VT_INPUT, NATIVE, 0x2d8)] { ... }" ]

(* src/tui/windows_input_session_tests.rs:95 *)
let failed_picker_reactivation_rolls_back_the_first_reporting_target () =
  scenario
    [ Act "for (initial_mode, reported) in [(NATIVE, Enabled), (VT_INPUT, \
      Disabled)] { ... }" ]

(* src/tui/windows_input_session_tests.rs:122 *)
let native_session_does_not_change_unprobed_reporting () =
  scenario
    [ Setup "let mut session = InputSession::new();";
      Setup "let mut out = Vec::new();";
      Check "assert!(!session.prepare_for_probe(/*mode*/ None, &mut out));";
      Act "session .enable(Disabled, &mut out, || unreachable!()) .unwrap();";
      Setup "let mode = session.reader_mode(VT_INPUT);";
      Check "assert_eq!(mode, NATIVE);";
      Setup "let mode = finish(&mut session, &mut out, mode);";
      Check "assert_eq!(mode, VT_INPUT);";
      Check "assert_eq!(session.reader_mode(mode), mode);";
      Check "assert!(out.is_empty());" ]

(* src/tui/windows_input_session_tests.rs:140 *)
let late_poll_does_not_restore_mouse_capture_as_the_parent_mode () =
  scenario
    [ Act "for (before_capture, expected) in [ (Some(VT_INPUT), VT_INPUT), \
      (Some(NATIVE), NATIVE), (None, VT_INPUT), ] { ... }" ]

(* src/tui/windows_input_session_tests.rs:161 *)
let failed_console_restore_still_restores_reporting_once () =
  scenario
    [ Setup "let mut session = InputSession::new();";
      Setup "let mut out = Vec::new();";
      Act "start_framed(&mut session, NATIVE, Disabled, &mut out);";
      Setup "let result = session.restore( &mut out, /*handoff*/ None, \
      /*mouse_active*/ false, |_| Err(io::ErrorKind::PermissionDenied.in \
      to()), );";
      Check "assert_eq!(result.unwrap_err().kind(), \
      io::ErrorKind::PermissionDenied);";
      Check "assert_eq!(out, b\"\\x1b[?9001h\\x1b[?9001l\");";
      Check "assert_eq!(finish(&mut session, &mut out, VT_INPUT), NATIVE);";
      Check "assert_eq!(out, b\"\\x1b[?9001h\\x1b[?9001l\");" ]

(* src/tui/windows_input_session_tests.rs:179 *)
let picker_reentry_keeps_original_modes_after_both_restores_fail () =
  scenario
    [ Setup "let mut session = InputSession::new();";
      Setup "let mut out = Vec::new();";
      Act "start_framed(&mut session, NATIVE, Disabled, &mut out);";
      Setup "let result = session.restore( &mut &mut [][..], \
      Some(TerminalHandoff::Picker), /*mouse_active*/ false, |_|  \
      Err(io::ErrorKind::PermissionDenied.into()), );";
      Check "assert_eq!(result.unwrap_err().kind(), \
      io::ErrorKind::PermissionDenied);";
      Act "start_framed(&mut session, VT_INPUT, Enabled, &mut out);";
      Check "assert_eq!(finish(&mut session, &mut out, VT_INPUT), NATIVE);";
      Check "assert_eq!(out, b\"\\x1b[?9001h\\x1b[?9001h\\x1b[?9001h\\x1b[?9001\
      l\");" ]

(* src/tui/windows_input_session_tests.rs:198 *)
type reporting_output = {
  bytes : string;
  fail_flush : string;
}

let make_reporting_output ~bytes ~fail_flush =
  { bytes; fail_flush }

(* src/tui/windows_input_session_tests.rs:217 *)
let failed_reactivation_keeps_modifier_reports_until_the_next_editor () =
  scenario
    [ Act "use TerminalHandoff::KeepScreen;";
      Act "use TerminalHandoff::Picker;";
      Setup "let on = b\"\\x1b[?9001h\";";
      Setup "let off = b\"\\x1b[?9001l\";";
      Setup "let editor = Some(KeepScreen);";
      Act "for (first, reported, during_handoff, on_exit) in [ (editor, \
      Enabled, off, on), (editor, Disabled, off, off), (Some(Picker),  \
      Enabled, on, on), ] { ... }" ]

(* src/tui/windows_input_session_tests.rs:267 *)
let incomplete_cleanup_rechecks_vt_after_mouse_release () =
  scenario
    [ Act "for mouse_active in [false, true] { ... }" ]

(* src/tui/windows_input_session_tests.rs:295 *)
let failed_enable_rollback_is_retried_without_selecting_framed_input () =
  scenario
    [ Setup "let mut session = InputSession::new();";
      Act "session.begin(Some(NATIVE), &mut io::sink()).unwrap();";
      Setup "let mut bytes = [0; 8];";
      Setup "let result = session.enable(Disabled, &mut &mut bytes[..], || { \
      Err(io::ErrorKind::PermissionDenied.into()) });";
      Check "assert_eq!(result.unwrap_err().kind(), \
      io::ErrorKind::PermissionDenied);";
      Check "assert_eq!(&bytes, b\"\\x1b[?9001h\");";
      Check "assert_eq!(session.reader_mode(VT_INPUT), NATIVE);";
      Setup "let mut out = Vec::new();";
      Act "finish(&mut session, &mut out, NATIVE);";
      Check "assert_eq!(out, b\"\\x1b[?9001l\");" ]

(* src/tui/windows_input_session_tests.rs:312 *)
let failed_enable_flush_restores_the_probed_mode_before_returning () =
  scenario
    [ Setup "let mut session = InputSession::new();";
      Setup "let mut out = ReportingOutput { fail_flush: true, \
      ..Default::default() };";
      Act "session.begin(Some(VT_INPUT), &mut out).unwrap();";
      Setup "let result = session.enable(Disabled, &mut out, || { \
      unreachable!(\"the reader must stay in record mode\") });";
      Check "assert_eq!(result.unwrap_err().kind(), io::ErrorKind::BrokenPipe);";
      Check "assert_eq!(out.bytes, b\"\\x1b[?9001h\\x1b[?9001l\");";
      Act "finish(&mut session, &mut out, NATIVE);";
      Check "assert_eq!(out.bytes, b\"\\x1b[?9001h\\x1b[?9001l\");" ]

(* src/tui/windows_input_session_tests.rs:329 *)
let rolled_back_enabled_reports_are_suspended_for_the_next_editor () =
  scenario
    [ Setup "let mut session = InputSession::new();";
      Setup "let mut out = ReportingOutput { fail_flush: true, \
      ..Default::default() };";
      Act "session.begin(Some(VT_INPUT), &mut out).unwrap();";
      Setup "let result = session.enable(Enabled, &mut out, || unreachable!());";
      Check "assert_eq!(result.unwrap_err().kind(), io::ErrorKind::BrokenPipe);";
      Check "assert_eq!(out.bytes, b\"\\x1b[?9001h\\x1b[?9001h\");";
      Setup "let editor = Some(TerminalHandoff::KeepScreen);";
      Act "out.bytes.clear();";
      Act "session .restore(&mut out, editor, /*mouse_active*/ false, |_| \
      Ok(())) .unwrap();";
      Check "assert_eq!(out.bytes, b\"\\x1b[?9001l\");";
      Act "session.begin(Some(NATIVE), &mut out).unwrap();";
      Check "assert_eq!(out.bytes, b\"\\x1b[?9001l\\x1b[?9001h\");";
      Check "assert_eq!(finish(&mut session, &mut out, NATIVE), VT_INPUT);";
      Check "assert_eq!(out.bytes, b\"\\x1b[?9001l\\x1b[?9001h\\x1b[?9001h\");" ]

(* ---- src/tui/windows_key_sequence_tests.rs ---- *)

(* src/tui/windows_key_sequence_tests.rs:30 *)
let repeated_mappings_decode_with_or_without_key_releases () =
  scenario
    [ Setup "let expected = Event::Key(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::SHIFT));";
      Setup "let presses = keys(\"\\u{1b}[13;2u\\u{1b}[13;2u\");";
      Check "assert_eq!(decoded(presses.clone()).await, vec![expected.clone(); \
      2]);";
      Setup "let records = presses .into_iter() .flat_map(|event| { let \
      Event::Key(key) = event else { unreachable!() }; [  \
      Event::Key(key), Event::Key(KeyEvent { kind:  \
      KeyEventKind::Release, ..key }), ] }) .collect();";
      Check "assert_eq!(decoded(records).await, vec![expected; 2]);" ]

(* src/tui/windows_key_sequence_tests.rs:53 *)
let fragmented_mapping_waits_without_leaking_escape () =
  scenario
    [ Setup "let (tx, rx) = tokio::sync::mpsc::unbounded_channel();";
      Setup "let mut stream = WindowsKeySequence::new(UnboundedReceiverStream::\
      new(rx));";
      Setup "let events = keys(\"\\u{1b}[13;2u\");";
      Act "for event in &events[..6] { ... }";
      Act "tx.send(Ok(events[6].clone())).unwrap();";
      Check "assert_eq!( stream.next().await.unwrap().unwrap(), \
      Event::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::SHIFT)) );" ]

(* src/tui/windows_key_sequence_tests.rs:70 *)
let delayed_poll_consumes_queued_suffix_without_waiting_for_more_input () =
  scenario
    [ Act "for suffix in [\"[13;2u\", \"[13;\"] { ... }" ]

(* src/tui/windows_key_sequence_tests.rs:99 *)
let continuously_ready_mappings_yield_one_newline_at_a_time () =
  scenario
    [ Setup "let events = keys(\"\\u{1b}[13;2u\").into_iter().cycle();";
      Setup "let mut stream = WindowsKeySequence::new(tokio_stream::iter(events\
      .map(Ok)));";
      Act "for _ in 0..2 { ... }" ]

(* src/tui/windows_key_sequence_tests.rs:111 *)
let standalone_escape_and_partial_prefix_wake_at_fixed_deadline () =
  scenario
    [ Act "for text in [\"\\u { ... }" ]

(* src/tui/windows_key_sequence_tests.rs:136 *)
let literal_text_paste_native_keys_and_failed_prefixes_are_unchanged () =
  scenario
    [ Setup "let mut events = keys(\"literal [13;2u\\u{1b}[13;3u\\u{1b}[x\");";
      Act "events.extend([ Event::Paste(\"literal \
      \\u{1b}[13;2u\".to_string()), Event::Key(KeyEvent::new(KeyCode::En \
      ter, KeyModifiers::NONE)), Event::Key(KeyEvent::new(KeyCode::Enter \
      , KeyModifiers::SHIFT)), Event::Key(KeyEvent::new(KeyCode::Char('j \
      '),...";
      Check "assert_eq!(decoded(events.clone()).await, events);";
      Act "for interrupt in [ Event::Resize(80, 24), Event::FocusLost, \
      Event::Paste(\"[13;2u\".to_string()), ] { ... }" ]

(* src/tui/windows_key_sequence_tests.rs:168 *)
let mismatch_can_start_another_mapping_and_eof_replays_partial_input () =
  scenario
    [ Setup "let mut expected = keys(\"\\u{1b}[1\");";
      Act "expected.push(Event::Key(KeyEvent::new( KeyCode::Enter, \
      KeyModifiers::SHIFT, )));";
      Act "expected.extend(keys(\"\\u{1b}[\"));";
      Check "assert_eq!(decoded(keys(\"\\u{1b}[1\\u{1b}[13;2u\\u{1b}[\")).await\
      , expected);" ]

(* src/tui/windows_key_sequence_tests.rs:179 *)
let errors_follow_pending_input_and_do_not_keep_partial_state () =
  scenario
    [ Setup "let mut events: Vec<_> = keys(\"\\u{1b}[\").into_iter().map(Ok).co\
      llect();";
      Act "events.push(Err(std::io::Error::other(\"input failed\")));";
      Act "events.extend(keys(\"13;2u\").into_iter().map(Ok));";
      Setup "let mut stream = WindowsKeySequence::new(tokio_stream::iter(events\
      ));";
      Act "for event in keys(\"\\u{1b}[\") { \
      assert_eq!(stream.next().await.unwrap().unwrap(), event); }";
      Check "assert_eq!( stream.next().await.unwrap().unwrap_err().to_string(), \
      \"input failed\" );";
      Check "assert_eq!( stream.map(Result::unwrap).collect::<Vec<_>>().await, \
      keys(\"13;2u\") );" ]

(* src/tui/windows_key_sequence_tests.rs:198 *)
let mapped_shift_enter_renders_newlines_in_the_composer () =
  scenario
    [ Act "use crate::app_event::AppEvent;";
      Act "use crate::app_event_sender::AppEventSender;";
      Act "use crate::bottom_pane::ChatComposer;";
      Act "use crate::bottom_pane::InputResult;";
      Act "use crate::render::renderable::Renderable;";
      Act "use ratatui::Terminal;";
      Act "use ratatui::backend::TestBackend;";
      Setup "let (tx, _rx) = tokio::sync::mpsc::unbounded_channel::<AppEvent>()\
      ;";
      Setup "let mut composer = ChatComposer::new( /*has_input_focus*/ true, \
      AppEventSender::new(tx), /*enhanced_keys_supported*/ false, \"Ask  \
      Codex to do anything\".to_string(), /*disable_paste_burst*/ true,  \
      );";
      Act "for event in decoded(keys(\"first line\\u { ... }";
      Check "assert_eq!(composer.current_text(), \"first line\\n\\nsecond line \
      [13;2u\");";
      Setup "let mut terminal = Terminal::new(TestBackend::new(/*width*/ 60, \
      /*height*/ 9)).unwrap();";
      Act "terminal .draw(|frame| composer.render(frame.area(), \
      frame.buffer_mut())) .unwrap();";
      Snapshot "insta::assert_snapshot!(\"windows_mapped_shift_enter\", \
      terminal.backend());" ]

(* ---- src/tui/windows_startup_handoff_tests.rs ---- *)

(* src/tui/windows_startup_handoff_tests.rs:16 *)
let read_keys () =
  scenario
    [ Setup "let settle = tokio::time::sleep(Duration::from_millis(millis));";
      Act "draft.run_until(tui, settle).await.unwrap();";
      Act "draft.flush_pending_events(tui).await.unwrap();" ]

(* src/tui/windows_startup_handoff_tests.rs:22 *)
let startup_pump () =
  scenario
    [ Act "StartupDraftPump::new( tui, StartupDraftInitialScreen::Composer, \
      StartupDraftSessionAction::New, )" ]

(* src/tui/windows_startup_handoff_tests.rs:31 *)
let provider_confirmation_cannot_submit_the_startup_draft () =
  scenario
    [ Setup "let Some(console) = InputConsole::framed( \
      \"startup_handoff_tests::provider_confirmation_cannot_submit_the_s \
      tartup_draft\", ) else { return; };";
      Setup "let mut tui = make_test_tui().unwrap();";
      Setup "let mut draft = startup_pump(&tui);";
      Act "console.inject(\"\\x1b[200~draft\\x1b[201~\");";
      Act "read_keys(&mut tui, &mut draft, /*millis*/ 150).await;";
      Check "assert!(!draft.take_submission_intent());";
      Setup "let confirmation = draft .with_picker(&mut tui, || async { \
      discard_pending_terminal_input()?; console.inject(\"\\r\\r\"); let  \
      timeout = Duration::from_secs(/*secs*/ 1);  \
      assert!(crossterm::event::prepare_windows_input_handoff(timeout)?) \
      ; loop...";
      Check "assert_eq!(confirmation, KeyCode::Enter);";
      Act "read_keys(&mut tui, &mut draft, /*millis*/ 150).await;";
      Check "assert!( !draft.take_submission_intent(), \"picker confirmation \
      submitted the startup draft\" );";
      Act "console.inject(\"z\");";
      Act "read_keys(&mut tui, &mut draft, /*millis*/ 100).await;";
      Check "assert_eq!(draft.take_draft().text, \"draftz\");" ]

(* src/tui/windows_startup_handoff_tests.rs:72 *)
let picker_waits_for_a_paste_in_progress () =
  scenario
    [ Setup "let Some(console) = InputConsole::framed(\"startup_handoff_tests::\
      picker_waits_for_a_paste_in_progress\") else { return; };";
      Setup "let mut tui = make_test_tui().unwrap();";
      Setup "let mut draft = startup_pump(&tui);";
      Act "console.inject(\"\\x1b[200~first\\n\");";
      Setup "let (result, ()) = tokio::join!(biased; draft.with_picker(&mut \
      tui, || async { discard_pending_terminal_input() }), async {  \
      console.inject(\"last\\x1b[201~x\") }, );";
      Act "result.unwrap();";
      Check "assert!(!draft.take_submission_intent());";
      Check "assert_eq!(draft.take_draft().text, \"first\\nlastx\");" ]

(* src/tui/windows_startup_handoff_tests.rs:92 *)
let picker_preserves_a_paste_decoded_after_the_draft_flush () =
  scenario
    [ Setup "let Some(console) = InputConsole::framed( \
      \"startup_handoff_tests::picker_preserves_a_paste_decoded_after_th \
      e_draft_flush\", ) else { return; };";
      Setup "let mut tui = make_test_tui().unwrap();";
      Setup "let mut draft = startup_pump(&tui);";
      Act "tui.pause_events();";
      Act "console.inject(\"\\x1b[200~queued draft\\x1b[201~\");";
      Check "assert!( crossterm::event::prepare_windows_input_handoff(Duration:\
      :from_secs(/*secs*/ 1)).unwrap() );";
      Act "console.assert_batch_decoded();";
      Check "assert_eq!( tui.pause_for_handoff(TerminalHandoff::Picker) \
      .unwrap_err() .kind(), io::ErrorKind::WouldBlock );";
      Act "draft .with_picker(&mut tui, || async { \
      discard_pending_terminal_input() }) .await .unwrap();";
      Check "assert!(!draft.take_submission_intent());";
      Check "assert_eq!(draft.take_draft().text, \"queued draft\");" ]

(* src/tui/windows_startup_handoff_tests.rs:122 *)
let unfinished_paste_cannot_open_the_picker () =
  scenario
    [ Setup "let Some(console) = InputConsole::framed(\"startup_handoff_tests::\
      unfinished_paste_cannot_open_the_picker\") else { return; };";
      Setup "let mut tui = make_test_tui().unwrap();";
      Setup "let mut draft = startup_pump(&tui);";
      Act "console.inject(\"\\x1b[200~first\\n\");";
      Act "tokio::time::pause();";
      Setup "let (result, ()): (io::Result<()>, ()) = tokio::join!(biased; \
      draft.with_picker(&mut tui, || async { panic!(\"picker received a  \
      partial paste\") }), tokio::time::advance(Duration::from_secs(/*se \
      cs*/ 31)), );";
      Act "tokio::time::resume();";
      Setup "let error = result.unwrap_err();";
      Check "assert_eq!(error.kind(), io::ErrorKind::TimedOut);";
      Snapshot "insta::assert_snapshot!(error.to_string(), @\"Timed out waiting \
      for terminal input to finish. Restart Codex and paste after  \
      startup.\");";
      Act "console.inject(\"last\\x1b[201~\");";
      Act "read_keys(&mut tui, &mut draft, /*millis*/ 100).await;";
      Check "assert_eq!(draft.take_draft().text, \"first\\nlast\");" ]

(* src/tui/windows_startup_handoff_tests.rs:146 *)
let picker_honors_escape_cancelling_an_earlier_submission () =
  scenario
    [ Setup "let Some(console) = InputConsole::framed( \
      \"startup_handoff_tests::picker_honors_escape_cancelling_an_earlie \
      r_submission\", ) else { return; };";
      Setup "let mut tui = make_test_tui().unwrap();";
      Setup "let mut draft = startup_pump(&tui);";
      Act "console.inject(\"\\x1b[200~draft\\x1b[201~\\r\");";
      Act "read_keys(&mut tui, &mut draft, /*millis*/ 150).await;";
      Check "assert!(draft.take_submission_intent());";
      Act "console.inject(\"\\r\");";
      Act "read_keys(&mut tui, &mut draft, /*millis*/ 50).await;";
      Act "tui.pause_events();";
      Act "console.inject(\"\\x1b\");";
      Check "assert!( crossterm::event::prepare_windows_input_handoff(Duration:\
      :from_secs(/*secs*/ 1)).unwrap() );";
      Act "draft .with_picker(&mut tui, || async { \
      discard_pending_terminal_input() }) .await .unwrap();";
      Check "assert!(!draft.take_submission_intent());";
      Check "assert_eq!(draft.take_draft().text, \"draft\");" ]

(* ---- executable semantic pins ---- *)
(* windows input-session mode/const and console child marker. *)
let windows_input_pin =
  vt_input = 0x298
  && win32_input_mode_variants = [ Enabled; Disabled ]
  && child_env = "CODEX_TUI_CONSOLE_TEST_CHILD"
  && startup_handoff_tests_module
     = "#[path = \"windows_startup_handoff_tests.rs\"] mod startup_handoff_tests;"

let all_scenarios =
  [ console_mode ();
    run_console_test ();
    private_console ();
    release_probe_preserves_console_input ();
    mouse_capture_restores_console_mode_and_encoding ();
    assert_batch_decoded ();
    next_input ();
    fullscreen_editor_restores_vt_after_mouse_release ();
    editor_handoff_preserves_partial_paste_and_discards_queued_enter ();
    start_framed ();
    exit_restores_reporting_for_the_original_input_reader ();
    repeated_setup_keeps_the_first_settings_until_release ();
    failed_picker_reactivation_rolls_back_the_first_reporting_target ();
    native_session_does_not_change_unprobed_reporting ();
    late_poll_does_not_restore_mouse_capture_as_the_parent_mode ();
    failed_console_restore_still_restores_reporting_once ();
    picker_reentry_keeps_original_modes_after_both_restores_fail ();
    failed_reactivation_keeps_modifier_reports_until_the_next_editor ();
    incomplete_cleanup_rechecks_vt_after_mouse_release ();
    failed_enable_rollback_is_retried_without_selecting_framed_input ();
    failed_enable_flush_restores_the_probed_mode_before_returning ();
    rolled_back_enabled_reports_are_suspended_for_the_next_editor ();
    repeated_mappings_decode_with_or_without_key_releases ();
    fragmented_mapping_waits_without_leaking_escape ();
    delayed_poll_consumes_queued_suffix_without_waiting_for_more_input ();
    continuously_ready_mappings_yield_one_newline_at_a_time ();
    standalone_escape_and_partial_prefix_wake_at_fixed_deadline ();
    literal_text_paste_native_keys_and_failed_prefixes_are_unchanged ();
    mismatch_can_start_another_mapping_and_eof_replays_partial_input ();
    errors_follow_pending_input_and_do_not_keep_partial_state ();
    mapped_shift_enter_renders_newlines_in_the_composer ();
    read_keys ();
    startup_pump ();
    provider_confirmation_cannot_submit_the_startup_draft ();
    picker_waits_for_a_paste_in_progress ();
    picker_preserves_a_paste_decoded_after_the_draft_flush ();
    unfinished_paste_cannot_open_the_picker ();
    picker_honors_escape_cancelling_an_earlier_submission () ]
