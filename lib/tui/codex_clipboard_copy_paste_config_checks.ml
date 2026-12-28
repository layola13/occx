(* Clipboard copy/paste/config-panel checks: body transcription.
   Upstream: clipboard_copy routing 12, worker_test_support 3, worker 12, wsl 2; clipboard_paste macos 2, text 2, windows 1, wsl_image 2; config_panel 17
   at 52baeae (53 declarations), as ordered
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

(* ---- src/clipboard_copy/routing_tests.rs ---- *)

(* src/clipboard_copy/routing_tests.rs:16 *)
let local_tmux_preserves_native_html_when_terminal_silently_rejects_copy () =
  scenario
    [ Setup "let calls = RefCell::new(Vec::new());";
      Check "let result = copy_to_clipboard_with( \"**hello**\", \
      CopyFormat::Markdown, CopyEnvironment { terminal_copy: \
      ClipboardCopyMode::ClientBuffer, forwarded_x11: false, \
      wsl_session: false, }, |_| { \
      calls.borrow_mut().push(\"tmux\"); Ok(()) }, |_| p ...";
      Check "assert!(matches!(result, Ok(CopyOutcome::Copied(Some(_)))));";
      Check "assert_eq!(calls.into_inner(), vec![\"native\", \"tmux\"]);" ]

(* src/clipboard_copy/routing_tests.rs:47 *)
let copy_uses_osc52_when_tmux_fails_even_if_native_copy_succeeds () =
  scenario
    [ Setup "let calls = RefCell::new(Vec::new());";
      Check "let result = copy_to_clipboard_with( \"hello\", \
      CopyFormat::PlainText, CopyEnvironment { terminal_copy: \
      ClipboardCopyMode::ClientBuffer, forwarded_x11: false, \
      wsl_session: false, }, |_| { \
      calls.borrow_mut().push(\"tmux\"); Err(\"tmux unavaila ...";
      Check "assert!(matches!(result, Ok(CopyOutcome::Copied(Some(_)))));";
      Check "assert_eq!(calls.into_inner(), vec![\"native\", \"tmux\", \
      \"osc52\"]);" ]

(* src/clipboard_copy/routing_tests.rs:76 *)
let local_tmux_environment () =
  scenario
    [ Act "CopyEnvironment { terminal_copy: \
      ClipboardCopyMode::ClientBuffer, forwarded_x11: false, \
      wsl_session: false, }" ]

(* src/clipboard_copy/routing_tests.rs:85 *)
let terminal_only_copy_reports_the_send_result () =
  scenario
    [ Setup "let environment = CopyEnvironment { terminal_copy: \
      ClipboardCopyMode::PreferTerminal { client_buffer: false, \
      native_for_large_copies: false, }, forwarded_x11: false, \
      wsl_session: false, };";
      Check "for send in [Ok(()), Err(\"write failed\".to_string())] { let \
      result = copy_to_clipboard_with( \"hello\", \
      CopyFormat::Markdown, environment, |_| panic!(\"not in \
      tmux\"), |text| { assert_eq!(text, \"hello\"); send.clone() }, \
      |_, _| panic!(\"must n ..." ]

(* src/clipboard_copy/routing_tests.rs:115 *)
let oversized_dev_container_copy_can_keep_native_ownership_without_confirming_delivery () =
  scenario
    [ Setup "let environment = CopyEnvironment { terminal_copy: \
      ClipboardCopyMode::PreferTerminal { client_buffer: true, \
      native_for_large_copies: true, }, ..local_tmux_environment() \
      };";
      Check "for size in [OSC52_MAX_RAW_BYTES, OSC52_MAX_RAW_BYTES + 1] { \
      let text = \"x\".repeat(size); let result = \
      copy_to_clipboard_with( &text, CopyFormat::PlainText, \
      environment, |_| Ok(()), |_| panic!(\"no OSC 52 fallback \
      expected\"), |actual, _| ..." ]

(* src/clipboard_copy/routing_tests.rs:144 *)
let rex_selects_osc52_without_ssh_or_tmux () =
  scenario
    [ Check "assert_eq!( \
      ClipboardCopyMode::for_terminal(TerminalName::Rex), \
      ClipboardCopyMode::Osc52, );" ]

(* src/clipboard_copy/routing_tests.rs:152 *)
let osc52_forwarding_runs_even_when_native_copy_succeeds () =
  scenario
    [ Setup "let calls = RefCell::new(Vec::new());";
      Check "let result = copy_to_clipboard_with( \"hello\", \
      CopyFormat::PlainText, CopyEnvironment { terminal_copy: \
      ClipboardCopyMode::Osc52, forwarded_x11: false, wsl_session: \
      false, }, |_| panic!(\"forwarding should use OSC 52 \
      directly\"), |_| { calls ...";
      Check "assert!(matches!(result, Ok(CopyOutcome::Copied(Some(_)))));";
      Check "assert_eq!(calls.into_inner(), vec![\"native\", \"osc52\"]);" ]

(* src/clipboard_copy/routing_tests.rs:180 *)
let oversized_tmux_copy_preserves_native_copy () =
  scenario
    [ Check "for (size, expected_calls) in [ (OSC52_MAX_RAW_BYTES, \
      vec![\"native\", \"tmux\"]), (OSC52_MAX_RAW_BYTES + 1, \
      vec![\"native\", \"osc52\"]), ] { let text = \
      \"x\".repeat(size); let calls = RefCell::new(Vec::new()); let \
      result = copy_to_clipboard_with ..." ]

(* src/clipboard_copy/routing_tests.rs:213 *)
let empty_copy_reports_failure_without_touching_clipboards () =
  scenario
    [ Check "let result = copy_to_clipboard_with( \"\", \
      CopyFormat::PlainText, local_tmux_environment(), |_| \
      panic!(\"empty input must not reach tmux\"), |_| \
      panic!(\"empty input must not reach OSC 52\"), |_, _| \
      panic!(\"empty input must not reach the nativ ...";
      Snapshot "insta::assert_snapshot!(result.err().expect(\"empty selection \
      should fail\"));" ]

(* src/clipboard_copy/routing_tests.rs:227 *)
let confirmed_copy_without_new_lease_preserves_native_ownership () =
  scenario
    [ Setup "let mut lease = Some(ClipboardLease::test());";
      Check "assert_eq!( CopyOutcome::Copied(None).store(&mut lease), \
      CopyStatus::Confirmed );";
      Check "assert!(lease.is_some());" ]

(* src/clipboard_copy/routing_tests.rs:240 *)
let native_copy_keeps_text_and_html_available_after_the_write () =
  scenario
    [ Setup "let display = std::env::var_os(\"CODEX_TEST_X11_DISPLAY\") \
      .expect(\"set CODEX_TEST_X11_DISPLAY to the disposable \
      DISPLAY\");";
      Check "assert!(!display.is_empty());";
      Check "assert_eq!(std::env::var_os(\"DISPLAY\"), Some(display));";
      Check "assert!(std::env::var_os(\"WAYLAND_DISPLAY\").is_none());";
      Setup "let text = \"**hello**\";";
      Setup "let html = \"<strong>hello</strong>\";";
      Setup "let clipboard = arboard::Clipboard::new().unwrap();";
      Setup "let _lease = super::arboard_copy(clipboard, text, \
      Some(html)).unwrap();";
      Setup "let mut reader = arboard::Clipboard::new().unwrap();";
      Check "assert_eq!(reader.get_text().unwrap(), text);";
      Check "assert_eq!(reader.get().html().unwrap(), html);" ]

(* src/clipboard_copy/routing_tests.rs:259 *)
let screen_forwards_one_complete_osc52_across_bounded_passthrough_strings () =
  scenario
    [ Check "for text in [\"hello\", &\"世界\".repeat(500)] { let sequence = \
      super::osc52_sequence(text, \
      super::Osc52Target::ChunkedDcs).unwrap(); let chunks = \
      sequence .strip_prefix(\"\\x1bP\") .unwrap() \
      .strip_suffix(\"\\x1b\\\\\") .unwrap(); let mut forwarded = \
      ..." ]

(* ---- src/clipboard_copy/worker_test_support.rs ---- *)

(* src/clipboard_copy/worker_test_support.rs:15 *)
let memoryClipboard_decl = "pub(super) struct MemoryClipboard { clipboard: Arc<str>, primary: Arc<str>, responses: mpsc::Sender<Response>, pub(super) frames: FrameRequester, }"

(* src/clipboard_copy/worker_test_support.rs:23 *)
let in_memory () =
  scenario
    [ Setup "let (sender, responses) = mpsc::channel();";
      Setup "let mut worker = Self::default();";
      Act "worker.backend = Backend::InMemory(MemoryClipboard { \
      clipboard: Arc::default(), primary: Arc::default(), responses: \
      sender, frames, });";
      Act "worker.responses = Some(responses);";
      Act "worker" ]

(* src/clipboard_copy/worker_test_support.rs:36 *)
let copied_text () =
  scenario
    [ Check "let Backend::InMemory(clipboard) = &self.backend else { \
      panic!(\"expected an in-memory clipboard\"); };";
      Act "clipboard.text(source)" ]

(* ---- src/clipboard_copy/worker_tests.rs ---- *)

(* src/clipboard_copy/worker_tests.rs:17 *)
let test_tuis_paste_their_own_clipboard_and_primary_selections () =
  scenario
    [ Setup "let mut first = \
      crate::tui::test_support::make_test_tui().unwrap();";
      Setup "let mut second = \
      crate::tui::test_support::make_test_tui().unwrap();";
      Setup "let selection = crate::tui::SelectionCopy::on_select( true, \
      true, false, );";
      Check "for (tui, markdown, plain) in [ (&mut first, \"**café**\\n\", \
      \"café\\n\"), (&mut second, \"**other**\", \"other\"), ] { let \
      mut redraws = \
      crate::tui::test_support::record_frame_requests(tui); let \
      (result, _owner) = tui.copy_selection(markdown, Co ...";
      Check "for (source, expected) in [ (PasteSource::Clipboard, \
      \"**café**\\n\"), (PasteSource::Primary, \"café\\n\"), ] { let \
      _owner = first .clipboard .read_text(source, \
      first.frame_requester()) .unwrap() .unwrap(); \
      first.clipboard.poll(); assert_eq!( ..." ]

(* src/clipboard_copy/worker_tests.rs:51 *)
let cloud_config_completion_does_not_wait_for_the_clipboard () =
  scenario
    [ Act "use crate::app::test_support::ClipboardHandoff;";
      Act "use crate::app::test_support::wait_for_cloud_switch;";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().unwrap();";
      Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let (release, released) = mpsc::channel::<()>();";
      Act "tui.clipboard .start( tui.frame_requester(), |_, _, _| \
      unreachable!(\"read-only clipboard fixture\"), move || { move \
      |_| { released.recv().map_err(|error| error.to_string())?; \
      Ok(\"clipboard draft\".into()) } }, ) .unwrap();";
      Act "app.start_clipboard_text_paste( &mut tui, \
      PasteSource::Clipboard, Some(KeyCode::Char('v')), None, );";
      Check "assert!(tui.clipboard.is_busy());";
      Act "tokio::time::timeout( Duration::from_millis( 1), \
      wait_for_cloud_switch( &mut app, &mut tui, \
      std::future::ready(Ok::<(), std::convert::Infallible>(())), \
      tokio_stream::pending(), ClipboardHandoff::ContinueEditing, ), \
      ) .await .expect(\"Clou ...";
      Check "assert!(tui.clipboard.is_busy());";
      Act "release.send(()).unwrap();" ]

(* src/clipboard_copy/worker_tests.rs:96 *)
let blocked_copy_allows_overlay_exit_rejects_backlog_and_wakes_completion () =
  scenario
    [ Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().unwrap();";
      Setup "let (draws, mut draw_rx) = tokio::sync::broadcast::channel( \
      1);";
      Setup "let frames = FrameRequester::new(draws);";
      Setup "let (started, start_rx) = mpsc::channel();";
      Setup "let (release, released) = mpsc::channel();";
      Act "tui.clipboard .start( frames.clone(), move |text, format, \
      setup| { setup.begin_delivery().unwrap(); \
      started.send((text.to_owned(), format)).unwrap(); \
      released.recv().unwrap(); \
      (Ok(CopyOutcome::Copied(Some(ClipboardLease::test()))), None) \
      ...";
      Setup "let mut app = \
      Box::new(crate::app::test_support::make_test_app().await);";
      Setup "let (mut chat, tx, mut events, _ops) = \
      crate::chatwidget::tests::make_chatwidget_manual_with_sender().await;";
      Act "chat.handle_server_notification( \
      codex_app_server_protocol::ServerNotification::ItemCompleted( \
      codex_app_server_protocol::ItemCompletedNotification::new( \
      String::new(), \"turn-1\".into(), \
      codex_app_server_protocol::ThreadItemPayload::Agent ...";
      Act "app.chat_widget = chat;";
      Act "app.app_event_tx = tx;";
      Setup "let mut app_server = \
      crate::start_embedded_app_server_for_picker(&app.config) \
      .await .unwrap();";
      Act "app.handle_tui_event( &mut tui, &mut app_server, \
      TuiEvent::Key(KeyEvent::new(KeyCode::Char('o'), \
      KeyModifiers::CONTROL)), ) .await .unwrap();";
      Check "assert!(tui.clipboard.is_busy());";
      Act "while events.try_recv().is_ok() {}";
      Check "assert_eq!( start_rx .recv_timeout(Duration::from_secs( 5)) \
      .unwrap(), (\"café\\nsecond line\".into(), \
      CopyFormat::Markdown) );";
      Check "assert_eq!( tui.copy_transcript_selection(\"newer\", \
      CopyFormat::PlainText), Ok(CopyStatus::Busy) );";
      Check "assert!(tui.clipboard.poll().is_none());";
      Setup "let mut overlay = Overlay::new_transcript( \
      vec![Arc::new(PlainHistoryCell::new(vec![\"selected\".into()]))], RuntimeKeymap::defaults().pager.clone(), false, 1.0, false, );";
      Act "overlay .handle_event( &mut tui, \
      TuiEvent::Key(KeyEvent::new(KeyCode::Char('t'), \
      KeyModifiers::CONTROL)), ) .unwrap();";
      Check "assert!(overlay.is_done());";
      Act "drop(overlay);";
      Check "assert!(tui.clipboard.is_busy());";
      Act "app.handle_tui_event( &mut tui, &mut app_server, \
      TuiEvent::Key(KeyEvent::new(KeyCode::Char('v'), \
      KeyModifiers::CONTROL)), ) .await .unwrap();";
      Setup "let mut feedback = Vec::new();";
      Act "while let Ok(event) = events.try_recv() { if let \
      crate::app_event::AppEvent::InsertHistoryCell(cell) = event { \
      feedback.extend( cell.display_lines( 80) .iter() \
      .map(ToString::to_string), ); } }";
      Snapshot "insta::assert_snapshot!(\"image_paste_while_copy_is_busy\", \
      feedback.join(\"\\n\"));";
      Act "release.send(()).unwrap();";
      Act "tokio::time::timeout(Duration::from_secs( 5), draw_rx.recv()) \
      .await .unwrap() .unwrap();";
      Check "assert_eq!(tui.clipboard.poll(), Some(&(1, \
      Ok(CopyStatus::Confirmed))));";
      Check "assert!(!tui.clipboard.is_busy());";
      Check "assert!(start_rx.try_recv().is_err());" ]

(* src/clipboard_copy/worker_tests.rs:211 *)
let dropping_worker_does_not_wait_for_blocked_backend () =
  scenario
    [ Setup "let mut worker = ClipboardWorker::default();";
      Setup "let (started, start_rx) = mpsc::channel();";
      Setup "let (release, released) = mpsc::channel();";
      Setup "let (finished, finish_rx) = mpsc::channel();";
      Act "worker .start( FrameRequester::test_dummy(), move |_, _, _| { \
      started.send(()).unwrap(); released.recv().unwrap(); \
      finished.send(()).unwrap(); (Err(\"unavailable\".into()), \
      None) }, || |_| unreachable!(\"copy-only backend\"), ) \
      .unwrap();";
      Act "worker .copy( \"text\".into(), CopyFormat::PlainText, \
      FrameRequester::test_dummy(), ) .unwrap();";
      Act "start_rx .recv_timeout(Duration::from_secs( 5)) .unwrap();";
      Act "drop(worker);";
      Act "release.send(()).unwrap();";
      Act "finish_rx .recv_timeout(Duration::from_secs( 5)) .unwrap();" ]

(* src/clipboard_copy/worker_tests.rs:246 *)
let expired_setup_discards_delivery_and_keeps_worker_busy_until_it_returns () =
  scenario
    [ Check "for poll_before_release in [true, false] { let mut worker = \
      ClipboardWorker::default(); let (frames, mut scheduled) = \
      FrameRequester::test_channel(); let (started, start_rx) = \
      mpsc::channel(); let (release, released) = mpsc::channel(); l \
      ..." ]

(* src/clipboard_copy/worker_tests.rs:320 *)
let drop_waits_for_response_channel_disconnect () =
  scenario
    [ Setup "let (requests, _incoming) = mpsc::channel();";
      Setup "let (outgoing, responses) = mpsc::sync_channel( 0);";
      Setup "let mut worker = ClipboardWorker::default();";
      Act "worker.backend = Backend::Thread(requests);";
      Act "worker.responses = Some(responses);";
      Act "worker .copy( \"text\".into(), CopyFormat::PlainText, \
      FrameRequester::test_dummy(), ) .unwrap();";
      Setup "let cleanup = std::thread::spawn(move || { for _ in 0..2 { \
      outgoing .send(Response { result: Ok(CopyStatus::Confirmed), \
      terminal_sequence: None, }) .unwrap(); } });";
      Act "drop(worker);";
      Act "cleanup.join().unwrap();" ]

(* src/clipboard_copy/worker_tests.rs:350 *)
let delivery_claim_cannot_be_abandoned () =
  scenario
    [ Setup "let setup = CopySetup { phase: \
      Mutex::new(Setup::Pending(Instant::now() + SETUP_TIMEOUT)), \
      frames: FrameRequester::test_dummy(), owner: None, };";
      Check "assert_eq!(setup.begin_delivery(), Ok(()));";
      Check "assert!( !setup .phase .lock() .unwrap() \
      .timed_out(Instant::now() + SETUP_TIMEOUT) );";
      Check "assert_eq!(setup.begin_delivery(), Ok(()));" ]

(* src/clipboard_copy/worker_tests.rs:369 *)
let right_click_paste_uses_normal_input_and_discards_stale_reads () =
  scenario
    [ Act "use codex_config::types::RightClickPaste;";
      Act "use crossterm::event::MouseButton;";
      Act "use crossterm::event::MouseEvent;";
      Act "use crossterm::event::MouseEventKind;";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().unwrap();";
      Setup "let (started, start_rx) = mpsc::channel();";
      Setup "let (release, released) = mpsc::channel();";
      Act "tui.clipboard .start( tui.frame_requester(), |_, _, _| \
      unreachable!(\"no selection\"), move || { move |_| { \
      started.send(()).unwrap(); released.recv().unwrap(); \
      Ok(\"café\\r\\nsecond line\\n\".into()) } }, ) .unwrap();";
      Setup "let mut app = \
      Box::new(crate::app::test_support::make_test_app().await);";
      Act "app.local_settings.tui.right_click_paste = \
      RightClickPaste::On;";
      Setup "let mut server = \
      crate::start_embedded_app_server_for_picker(&app.config) \
      .await .unwrap();";
      Setup "let click = MouseEvent { kind: \
      MouseEventKind::Down(MouseButton::Right), column: 1, row: 1, \
      modifiers: KeyModifiers::NONE, };";
      Act "app.handle_tui_event(&mut tui, &mut server, \
      TuiEvent::Mouse(click)) .await .unwrap();";
      Check "assert!(!tui.clipboard.is_busy());";
      Setup "let ctrl_v = KeyCode::Char('v');";
      Setup "let shift_insert = KeyCode::Insert;";
      Check "for (shortcut, change, expected) in [ (None, \"none\", \"draft \
      café\\nsecond line\\n\"), (None, \"native\", \"draft \
      native\"), (None, \"edit\", \"replacement\"), (None, \
      \"disable\", \"draft \"), (Some(ctrl_v), \"none\", \"draft \
      café\\nsecond line\\n\"), (Some(s ..." ]

(* src/clipboard_copy/worker_tests.rs:586 *)
let expired_text_read_rejects_backlog_and_discards_late_completion () =
  scenario
    [ Setup "let mut worker = ClipboardWorker::default();";
      Setup "let (release, released) = mpsc::channel();";
      Act "worker .start( FrameRequester::test_dummy(), |_, _, _| \
      unreachable!(), move || { move |_| { released.recv().unwrap(); \
      Ok(\"late\".into()) } }, ) .unwrap();";
      Setup "let request = worker .read_text(PasteSource::Clipboard, \
      FrameRequester::test_dummy()) .unwrap() .unwrap();";
      Act "worker.pending_read.as_mut().unwrap().deadline = \
      Instant::now();";
      Act "worker.poll();";
      Check "assert_eq!( worker.take_text_result(), Some(Err(\"clipboard \
      read timed out\".into())) );";
      Check "assert!( worker .read_text(PasteSource::Clipboard, \
      FrameRequester::test_dummy()) .unwrap() .is_none() );";
      Act "release.send(()).unwrap();";
      Setup "let deadline = Instant::now() + SETUP_TIMEOUT;";
      Act "while worker.is_busy() && Instant::now() < deadline { \
      worker.poll(); std::thread::yield_now(); }";
      Check "assert!(!worker.is_busy());";
      Check "assert_eq!(worker.take_text_result(), None);";
      Act "worker.read_result = Some(( Instant::now(), \
      Arc::downgrade(&request), Ok(\"completed but no longer \
      current\".into()), ));";
      Check "assert_eq!( worker.take_text_result(), Some(Err(\"clipboard \
      read timed out\".into())) );" ]

(* src/clipboard_copy/worker_tests.rs:638 *)
let cloud_handoff_keeps_an_owned_clipboard_read_until_completion_or_input () =
  scenario
    [ Act "use crate::app::test_support::ClipboardHandoff;";
      Act "use codex_config::types::RightClickPaste;";
      Act "use crossterm::event::MouseButton;";
      Act "use crossterm::event::MouseEvent;";
      Act "use crossterm::event::MouseEventKind;";
      Setup "let shortcut = Some(KeyCode::Char('v'));";
      Check "for (shortcut, input) in [ (None, None), (shortcut, None), \
      (shortcut, Some(TuiEvent::FocusLost)), (shortcut, \
      Some(TuiEvent::Key(KeyCode::Enter.into()))), ] { let mut app = \
      crate::app::test_support::make_test_app().await; let mut tui = \
      cr ..." ]

(* src/clipboard_copy/worker_tests.rs:736 *)
let latest_primary_is_published_before_read_but_does_not_preempt_explicit_copy () =
  scenario
    [ Setup "let frames = FrameRequester::test_dummy();";
      Setup "let (requests, incoming) = mpsc::channel();";
      Setup "let (outgoing, responses) = mpsc::channel();";
      Setup "let mut worker = ClipboardWorker::default();";
      Act "worker.backend = Backend::Thread(requests);";
      Act "worker.responses = Some(responses);";
      Setup "let complete = || { outgoing .send(Response { result: \
      Ok(CopyStatus::Confirmed), terminal_sequence: None, }) \
      .unwrap(); };";
      Act "worker .copy(\"original\".into(), CopyFormat::PlainText, \
      frames.clone()) .unwrap();";
      Check "assert!(matches!(incoming.try_recv(), Ok(Request::Copy { .. \
      })));";
      Setup "let (result, _old) = worker.select( \"old\".into(), \
      CopyFormat::PlainText, CopyDestination::Primary, \
      frames.clone(), );";
      Check "assert_eq!(result, Ok(CopyStatus::Busy));";
      Setup "let (result, _latest) = worker.select( \"**visit the \
      café**\".into(), CopyFormat::Markdown, \
      CopyDestination::ClipboardAndPrimary(\"visit the \
      café\".into()), frames.clone(), );";
      Check "assert_eq!(result, Ok(CopyStatus::Busy));";
      Setup "let _read = worker .read_text(PasteSource::Primary, \
      frames.clone()) .unwrap() .unwrap();";
      Check "assert!( worker .read_text(PasteSource::Clipboard, \
      frames.clone()) .unwrap() .is_none() );";
      Check "assert!(incoming.try_recv().is_err());";
      Act "complete();";
      Check "assert_eq!(worker.poll(), Some(&(1, \
      Ok(CopyStatus::Confirmed))));";
      Check "assert_eq!( worker.copy(\"explicit\".into(), \
      CopyFormat::PlainText, frames.clone()), \
      Ok(CopyStatus::Pending(2)) );";
      Check "assert!( matches!(incoming.try_recv(), Ok(Request::Copy { \
      text, destination: CopyDestination::Clipboard, .. }) if \
      text.as_ref() == \"explicit\") );";
      Act "worker.advance(frames.clone());";
      Check "assert!(incoming.try_recv().is_err());";
      Act "complete();";
      Act "worker.poll();";
      Act "worker.advance(frames.clone());";
      Check "assert!( matches!(incoming.try_recv(), Ok(Request::Copy { \
      text, format: CopyFormat::PlainText, destination: \
      CopyDestination::Primary, .. }) if text.as_ref() == \"visit \
      the café\") );";
      Check "assert!(incoming.try_recv().is_err());";
      Act "complete();";
      Act "worker.poll();";
      Act "worker.advance(frames);";
      Check "let Ok(Request::Read { source: PasteSource::Primary, response, \
      .. }) = incoming.try_recv() else { panic!(\"one PRIMARY read \
      must follow the latest publication\"); };";
      Act "response.send(Ok(\"visit the café\".into())).unwrap();";
      Act "worker.poll();";
      Check "assert_eq!(worker.take_text_result(), Some(Ok(\"visit the \
      café\".into())));";
      Check "assert!(incoming.try_recv().is_err());";
      Act "drop(outgoing);" ]

(* src/clipboard_copy/worker_tests.rs:820 *)
let cancelling_owners_after_poll_drops_deferred_work_without_releasing_worker_early () =
  scenario
    [ Setup "let frames = FrameRequester::test_dummy();";
      Setup "let (requests, incoming) = mpsc::channel();";
      Setup "let (outgoing, responses) = mpsc::channel();";
      Setup "let mut worker = ClipboardWorker::default();";
      Act "worker.backend = Backend::Thread(requests);";
      Act "worker.responses = Some(responses);";
      Act "worker .copy(\"active\".into(), CopyFormat::PlainText, \
      frames.clone()) .unwrap();";
      Check "assert!(matches!(incoming.try_recv(), Ok(Request::Copy { .. \
      })));";
      Setup "let (_, selection) = worker.select( \"cancelled\".into(), \
      CopyFormat::PlainText, CopyDestination::Primary, \
      frames.clone(), );";
      Setup "let read = worker .read_text(PasteSource::Primary, \
      frames.clone()) .unwrap() .unwrap();";
      Act "worker.poll();";
      Act "drop(selection);";
      Act "drop(read);";
      Act "worker.advance(frames.clone());";
      Check "assert!(worker.is_busy());";
      Check "assert!(incoming.try_recv().is_err());";
      Act "outgoing .send(Response { result: Ok(CopyStatus::Confirmed), \
      terminal_sequence: None, }) .unwrap();";
      Act "worker.poll();";
      Act "worker.advance(frames.clone());";
      Check "assert!(!worker.is_busy());";
      Check "assert!(worker.take_text_result().is_none());";
      Check "assert!(incoming.try_recv().is_err());";
      Setup "let read = worker .read_text(PasteSource::Primary, \
      frames.clone()) .unwrap() .unwrap();";
      Check "let Ok(Request::Read { response, .. }) = incoming.try_recv() \
      else { panic!(\"an available read must start immediately\"); \
      };";
      Act "response .send(Ok(\"completed before validation\".into())) \
      .unwrap();";
      Act "worker.poll();";
      Act "drop(read);";
      Check "assert!(worker.take_text_result().is_none());";
      Setup "let (_, selection) = worker.select( \"cancelled during \
      setup\".into(), CopyFormat::PlainText, \
      CopyDestination::Primary, frames, );";
      Check "let Ok(Request::Copy { setup, .. }) = incoming.try_recv() else \
      { panic!(\"selection must reach the worker\"); };";
      Act "drop(selection);";
      Check "assert_eq!( setup.begin_delivery(), Err(\"selection ended \
      before clipboard delivery\".into()) );";
      Act "drop(outgoing);" ]

(* ---- src/clipboard_copy/wsl_tests.rs ---- *)

(* src/clipboard_copy/wsl_tests.rs:9 *)
let installed_adapter_receives_compatible_command_and_never_copies_expired_work () =
  scenario
    [ Act "use std::os::unix::fs::PermissionsExt;";
      Check "for (text, input) in [ (\"Clipboard latency\", \
      Some(\"Clipboard latency\")), (\"Bush hid the facts\", \
      Some(\"Bush hid the facts\\0\")), (\"é\", None), (\"line\\n\", \
      None), (\"nul\\0\", None), ] { \
      assert_eq!(super::clip_input(text).as_deref(), input, \"{te \
      ...";
      Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let root = dir.path().canonicalize().unwrap();";
      Setup "let executable = root.join(\"powershell.exe\");";
      Act "std::fs::write( &executable, r#\"#!/bin/sh [ \"$#\" -eq 3 ] && \
      [ \"$1\" = '-NoProfile' ] && [ \"$2\" = '-Command' ] || exit \
      46 [ \"$3\" = \"[Console]::InputEncoding = \
      [System.Text.Encoding]::UTF8; \\$ErrorActionPreference = \
      'Stop'; \\$text = [Consol ...";
      Act "std::fs::set_permissions(&executable, \
      std::fs::Permissions::from_mode(0o755)).unwrap();";
      Setup "let output = root.join(\"clipboard\");";
      Setup "let command = super::command(&executable, root.as_os_str());";
      Act "super::copy_with_writers( \"one line\", Instant::now() + \
      Duration::from_secs( 5), root.as_os_str(), Some(&executable), \
      Some(std::path::Path::new(\"/usr/bin/true\")), ) .await \
      .unwrap();";
      Check "assert_eq!(std::fs::read_to_string(&output).unwrap(), \"one \
      line\");";
      Setup "let error = super::copy_with_writers( \"one line\", \
      Instant::now(), root.as_os_str(), None, \
      Some(std::path::Path::new(\"/usr/bin/true\")), ) .await \
      .unwrap_err();";
      Check "assert!( error.contains(\"clip.exe\") && \
      error.contains(\"clipboard setup timed out\"), \"{error}\" );";
      Setup "let text = \" café 🦀\\r\\n\\t\".repeat( 32_768);";
      Setup "let status = write_command( command, &text, Instant::now() + \
      Duration::from_secs( 5), ) .await .unwrap();";
      Check "assert!(status.success(), \"{status}\");";
      Check "assert_eq!(std::fs::read_to_string(&output).unwrap(), text);";
      Setup "let command = super::command(&executable, root.as_os_str());";
      Check "assert_eq!( write_command(command, \"late\", \
      Instant::now()).await, Err(\"Windows clipboard writer timed \
      out\".into()) );";
      Check "assert_eq!(std::fs::read_to_string(output).unwrap(), text);" ]

(* src/clipboard_copy/wsl_tests.rs:79 *)
let stalled_input_and_stalled_exit_are_reaped_before_returning () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Check "for (stage, text, script) in [ ( \"input\", \"x\".repeat( \
      1_048_576), \"echo $$ > \\\"$1\\\"; exec sleep 30\", ), \
      (\"exit\", \"small\".into(), \"echo $$ > \\\"$1\\\"; exec \
      sleep 30\"), ( \"subprocess\", String::new(), \"sh -c 'echo $$ \
      > \\\"$1\\\"; exec sleep 30' ..." ]

(* ---- src/clipboard_paste/macos_tests.rs ---- *)

(* src/clipboard_paste/macos_tests.rs:24 *)
let tiff_item_precedes_later_png () =
  scenario
    [ Setup "let tiff = item(ns_string!(\"public.tiff\"), b\"owned by \
      arboard\");";
      Setup "let png = item( ns_string!(\"public.png\"), \
      &encoded(ImageFormat::Png, 2), );";
      Setup "let items = NSArray::from_retained_slice(&[tiff, png]);";
      Check "assert_eq!(first_image(&items), None);" ]

(* src/clipboard_paste/macos_tests.rs:35 *)
let jpeg_item_precedes_later_png () =
  scenario
    [ Setup "let text = item(ns_string!(\"public.utf8-plain-text\"), \
      b\"text\");";
      Setup "let jpeg = item( ns_string!(\"public.jpeg\"), \
      &encoded(ImageFormat::Jpeg, 3), );";
      Setup "let png = item( ns_string!(\"public.png\"), \
      &encoded(ImageFormat::Png, 2), );";
      Setup "let items = NSArray::from_retained_slice(&[text, jpeg, png]);";
      Check "assert_eq!( first_image(&items), Some(DynamicImage::new_rgb8( \
      3, 1)) );" ]

(* ---- src/clipboard_paste/text_tests.rs ---- *)

(* src/clipboard_paste/text_tests.rs:6 *)
let text_preserves_whitespace_and_rejects_late_or_oversized_reads () =
  scenario
    [ Setup "let deadline = Instant::now() + Duration::from_secs( 5);";
      Check "assert_eq!( validate(\" café\\r\\n\\t\".into(), deadline), \
      Ok(\" café\\r\\n\\t\".into()) );";
      Check "assert!(validate(\"late\".into(), Instant::now()).is_err());";
      Check "assert!(validate(\"x\".repeat(MAX_USER_INPUT_TEXT_CHARS + 1), \
      deadline).is_err());" ]

(* src/clipboard_paste/text_tests.rs:18 *)
let command_drains_large_output_and_bounds_waiting () =
  scenario
    [ Act "use std::process::Stdio;";
      Setup "let mut child = tokio::process::Command::new(\"sh\") .args([ \
      \"-c\", r#\"read -r request; printf '\\001\\000\\002\\000'; \
      head -c 131072 /dev/zero | tr '\\000' x; printf '\\n'; read -r \
      request; printf '\\010\\000\\000\\000 café\\r\\n'\"#, ]) \
      .stdin(Stdio:: ...";
      Setup "let deadline = Instant::now() + Duration::from_secs( 5);";
      Check "assert_eq!( read_command(&mut child, deadline).await, \
      Ok(format!(\"{}\\n\", \"x\".repeat( 131072))) );";
      Check "assert_eq!( read_command(&mut child, deadline).await, Ok(\" \
      café\\r\\n\".into()) );";
      Setup "let mut child = tokio::process::Command::new(\"sh\") \
      .args([\"-c\", \"exec sleep 10\"]) .stdin(Stdio::piped()) \
      .stdout(Stdio::piped()) .kill_on_drop( true) .spawn() \
      .unwrap();";
      Check "assert_eq!( read_command( &mut child, Instant::now() + \
      Duration::from_millis( 20) ) .await, Err(\"clipboard read \
      timed out\".into()) );" ]

(* ---- src/clipboard_paste/windows_tests.rs ---- *)

(* src/clipboard_paste/windows_tests.rs:7 *)
let dibv5_preserves_pixels_and_respects_allocation_limits () =
  scenario
    [ Setup "let mut header = [0; BMP_HEADER + V5_HEADER];";
      Setup "let dib = &mut header[BMP_HEADER..];";
      Act "for (offset, value) in [ (0, 124u32), (4, 1), (8, 2), (12, 1 | \
      (32 << 16)), (16, 3), (20, 8), (40, 0x00ff0000), (44, \
      0x0000ff00), (48, 0x000000ff), (52, 0xff000000), ] { \
      dib[offset..offset + 4].copy_from_slice(&value.to_le_bytes()); \
      }";
      Setup "let masks = dib[40..52].to_vec();";
      Check "assert!(matches!( decode_bitmap(header.to_vec(), \
      image::Limits::default()), \
      Some(Err(PasteImageError::ImageReadFailed(_))) ));";
      Setup "let pixels = [3, 2, 1, 255, 6, 5, 4, 128];";
      Check "for data in [ pixels.to_vec(), [&pixels[..], &[0; \
      12]].concat(), [&masks[..], &pixels].concat(), ] { let bmp = \
      [&header[..], &data].concat(); let mut limits = \
      image::Limits::default(); limits.max_alloc = Some(7); \
      assert!(matches!( decode ..." ]

(* ---- src/clipboard_paste/wsl_image_tests.rs ---- *)

(* src/clipboard_paste/wsl_image_tests.rs:8 *)
let interrupted_reads_reap_the_provider () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Check "for cause in [PasteImageError::TimedOut, \
      PasteImageError::Cancelled] { let path = \
      dir.path().join(cause.to_string()); let cancel = \
      CancellationToken::new(); let mut command = \
      tokio::process::Command::new(\"/bin/sh\"); command \
      .args([\"-c\", ..." ]

(* src/clipboard_paste/wsl_image_tests.rs:41 *)
let binary_output_is_complete_or_rejected_at_the_limit () =
  scenario
    [ Setup "let file = tempfile::NamedTempFile::new().unwrap();";
      Setup "let bytes = (0..=255_u8).cycle().take(16 * \
      1024).collect::<Vec<_>>();";
      Act "std::fs::write(file.path(), &bytes).unwrap();";
      Setup "let read = async |limit| { let mut command = \
      tokio::process::Command::new(\"cat\"); \
      command.arg(file.path()); let deadline = Instant::now() + \
      Duration::from_secs( 5); read_command(command, deadline, \
      &CancellationToken::new(), limit).await };";
      Setup "let size = bytes.len() as u64;";
      Check "assert_eq!(read(size).await.unwrap(), Some(bytes));";
      Check "assert!(matches!( read(size - 1).await, \
      Err(PasteImageError::IoError(_)) ));" ]

(* ---- src/config_panel/config_panel_tests.rs ---- *)

(* src/config_panel/config_panel_tests.rs:26 *)
let status_const = "const STATUS: ConfigPanelStatus = ConfigPanelStatus { transcript_mode: crate::transcript_mode::TranscriptMode::Owned, workspace_enabled: true, copy_on_select: true, right_click_paste: Ok(false), custom_notification_filters: false, reasoning_summary: Ok(None), };"

(* src/config_panel/config_panel_tests.rs:70 *)
let config_panel_renders_each_group_at_a_stable_height () =
  scenario
    [ Setup "let (mut panel, _rx) = panel();";
      Setup "let height = panel.desired_height( 140);";
      Check "for section in ConfigSection::ALL { \
      assert_eq!(panel.picker.active_tab_id(), \
      Some(section.title())); assert_eq!(panel.desired_height( 140), \
      height); let narrow_height = panel.desired_height( 50); panel \
      .picker .handle_key_event(KeyEvent: ..." ]

(* src/config_panel/config_panel_tests.rs:95 *)
let effects_picker_groups_animation_settings () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let keymap = RuntimeKeymap::default_list();";
      Setup "let mut view = ListSelectionView::new( \
      effects(&Tui::default(), &keymap), AppEventSender::new(tx), \
      keymap, );";
      Snapshot "insta::assert_snapshot!(\"effects_picker\", render(&view, \
      80));";
      Act "view.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(!view.is_complete());";
      Check "assert!(matches!( rx.try_recv().expect(\"save animation \
      event\"), \
      AppEvent::SaveConfigPreference(ConfigPreference::Toggle { \
      setting: ConfigToggle::Animations, enabled: true, }) ));";
      Act "view.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(matches!( rx.try_recv().expect(\"save animation \
      event\"), \
      AppEvent::SaveConfigPreference(ConfigPreference::Toggle { \
      setting: ConfigToggle::Animations, enabled: false, }) ));" ]

(* src/config_panel/config_panel_tests.rs:125 *)
let deselect_after_copy_requires_effective_copy_on_select () =
  scenario
    [ Setup "let (mut panel, mut rx) = self::panel();";
      Act "panel.handle_key_event(KeyCode::Left.into());";
      Act "panel.handle_key_event(KeyCode::Char('/').into());";
      Check "assert!(panel.handle_paste(\"deselect after \
      copy\".to_string()));";
      Act "panel.update_config_panel(&ConfigPanelUpdate { tui: \
      Tui::default(), keymap: RuntimeKeymap::default_list(), status: \
      ConfigPanelStatus { copy_on_select: false, ..STATUS }, notice: \
      None, });";
      Snapshot "insta::assert_snapshot!( \"deselect_after_copy_unavailable\", \
      render(&panel, 50) );";
      Act "panel.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(rx.try_recv().is_err());";
      Setup "let (mut panel, mut rx) = self::panel();";
      Act "panel.handle_key_event(KeyCode::Left.into());";
      Act "panel.handle_key_event(KeyCode::Char('/').into());";
      Check "assert!(panel.handle_paste(\"deselect after \
      copy\".to_string()));";
      Act "panel.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(matches!( rx.try_recv().expect(\"save toggle event\"), \
      AppEvent::SaveConfigPreference(ConfigPreference::Toggle { \
      setting: ConfigToggle::CopyOnSelectClearSelection, enabled: \
      true, }) ));" ]

(* src/config_panel/config_panel_tests.rs:161 *)
let notification_controls_render_dependency_states_and_condition_picker () =
  scenario
    [ Setup "let panel_with_notifications = |notifications, \
      custom_notification_filters| { let (tx, _rx) = \
      unbounded_channel(); let mut tui = Tui::default(); \
      tui.notification_settings.notifications = notifications; \
      ConfigPanel::new( &tui, AppEventSen ...";
      Setup "let mut panel = panel_with_notifications( \
      Notifications::Enabled(true), true, );";
      Act "panel.handle_key_event(KeyCode::Right.into());";
      Snapshot "insta::assert_snapshot!(\"config_notifications_custom\", \
      render(&panel, 100));";
      Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let keymap = RuntimeKeymap::default_list();";
      Setup "let picker = ListSelectionView::new( \
      notification_condition(&Tui::default(), &keymap), \
      AppEventSender::new(tx), keymap, );";
      Snapshot "insta::assert_snapshot!( \
      \"config_notification_condition_choice\", render(&picker, 100) \
      );";
      Setup "let mut panel = panel_with_notifications( \
      Notifications::Enabled(false), false, );";
      Act "panel.handle_key_event(KeyCode::Right.into());";
      Act "panel.handle_key_event(KeyCode::Down.into());";
      Snapshot "insta::assert_snapshot!(\"config_notifications_off\", \
      render(&panel, 100));" ]

(* src/config_panel/config_panel_tests.rs:205 *)
let search_finds_settings_across_groups_and_preserves_the_selected_group () =
  scenario
    [ Setup "let (mut panel, mut rx) = panel();";
      Act "panel.handle_key_event(KeyEvent::from(KeyCode::Char('/')));";
      Check "assert!(panel.handle_paste(\"notify when\".to_string()));";
      Snapshot "insta::assert_snapshot!(\"config_global_search\", \
      render(&panel, 100));";
      Act "panel.handle_key_event(KeyEvent::from(KeyCode::Right));";
      Check "assert_eq!(panel.picker.active_tab_id(), \
      Some(\"Notifications\"));";
      Check "assert_eq!(panel.picker.search_query(), Some(\"notify \
      when\"));";
      Act "panel.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Check "assert_eq!(panel.picker.active_tab_id(), \
      Some(\"Notifications\"));";
      Check "assert_eq!(panel.picker.search_query(), None);";
      Act "panel.handle_key_event(KeyEvent::from(KeyCode::Char('/')));";
      Check "assert!(panel.handle_paste(\"composer stars\".to_string()));";
      Act "panel.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!( rx.try_recv().expect(\"open editor event\"), \
      AppEvent::OpenConfigEditor(handoff) if handoff.editor == \
      ConfigEditor::Effects ));";
      Check "assert!(rx.try_recv().is_err());";
      Check "assert!(!panel.is_complete());" ]

(* src/config_panel/config_panel_tests.rs:231 *)
let on_demand_search_preserves_printable_list_bindings () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let mut keymap = RuntimeKeymap::default_list();";
      Act "keymap.accept = \
      vec![crate::key_hint::plain(KeyCode::Char('t'))];";
      Act "keymap.cancel = \
      vec![crate::key_hint::plain(KeyCode::Char('h'))];";
      Setup "let mut panel = ConfigPanel::new( &Tui::default(), \
      AppEventSender::new(tx), keymap.clone(), STATUS, );";
      Act "panel.handle_key_event(KeyEvent::from(KeyCode::Char('t')));";
      Check "assert!(matches!( rx.try_recv().expect(\"configured accept \
      binding\"), AppEvent::OpenConfigEditor(handoff) if \
      handoff.editor == ConfigEditor::Theme ));";
      Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let mut panel = ConfigPanel::new(&Tui::default(), \
      AppEventSender::new(tx), keymap, STATUS);";
      Act "panel.handle_key_event(KeyEvent::from(KeyCode::Char('/')));";
      Act "for character in \"theme\".chars() { \
      panel.handle_key_event(KeyEvent::from(KeyCode::Char(character))); }";
      Check "assert_eq!(panel.picker.search_query(), Some(\"theme\"));";
      Setup "let area = Rect::new( 0, 0, 84, panel.desired_height( 84), );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "panel.render(area, &mut buffer);";
      Check "assert!(panel.cursor_pos(area).is_some());";
      Check "assert!(render(&panel, 84).contains(\"enter open · esc clear \
      search\"));";
      Act "panel.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert!(matches!( rx.try_recv().expect(\"open theme editor \
      event\"), AppEvent::OpenConfigEditor(handoff) if \
      handoff.editor == ConfigEditor::Theme ));" ]

(* src/config_panel/config_panel_tests.rs:275 *)
let search_matches_displayed_values () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let mut panel = ConfigPanel::new( &Tui { theme: \
      Some(\"Dracula\".to_string()), ..Default::default() }, \
      AppEventSender::new(tx), RuntimeKeymap::default_list(), \
      STATUS, );";
      Act "panel.handle_key_event(KeyEvent::from(KeyCode::Char('/')));";
      Check "assert!(panel.handle_paste(\"Dracula\".to_string()));";
      Act "panel.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert!(matches!( rx.try_recv().expect(\"open displayed theme \
      editor event\"), AppEvent::OpenConfigEditor(handoff) if \
      handoff.editor == ConfigEditor::Theme ));" ]

(* src/config_panel/config_panel_tests.rs:296 *)
let session_picker_layout_uses_editor_handoff_and_saves_choice () =
  scenario
    [ Setup "let (mut panel, mut rx) = panel();";
      Act "for _ in 0..3 { panel.handle_key_event(KeyCode::Right.into()); \
      }";
      Act "panel.handle_key_event(KeyCode::Char('/').into());";
      Check "assert!(panel.handle_paste(\"session picker \
      layout\".to_string()));";
      Act "panel.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(matches!( rx.try_recv().expect(\"open editor event\"), \
      AppEvent::OpenConfigEditor(handoff) if handoff.editor == \
      ConfigEditor::SessionPickerLayout ));";
      Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let keymap = RuntimeKeymap::default_list();";
      Setup "let mut picker = ListSelectionView::new( \
      session_picker_layout(&Tui::default(), &keymap), \
      AppEventSender::new(tx), keymap, );";
      Snapshot "insta::assert_snapshot!( \
      \"config_session_picker_layout_choice\", render(&picker, 100) \
      );";
      Act "picker.handle_key_event(KeyCode::Down.into());";
      Act "picker.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(matches!( rx.try_recv().expect(\"save choice event\"), \
      AppEvent::SaveConfigPreference(ConfigPreference::SessionPickerLayout( SessionPickerViewMode::Comfortable, )) ));" ]

(* src/config_panel/config_panel_tests.rs:333 *)
let reasoning_summary_picker_saves_explicit_auto () =
  scenario
    [ Act "use codex_protocol::config_types::ReasoningSummary;";
      Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let keymap = RuntimeKeymap::default_list();";
      Setup "let backend = crate::backend_id::BackendId::new();";
      Setup "let mut picker = ListSelectionView::new( reasoning_summary( \
      None, backend, &keymap), AppEventSender::new(tx), keymap, );";
      Snapshot "insta::assert_snapshot!( \"config_reasoning_summary_choice\", \
      render(&picker, 100) );";
      Act "picker.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(matches!( rx.try_recv().expect(\"save choice event\"), \
      AppEvent::SaveReasoningSummary { backend: saved_backend, \
      summary: ReasoningSummary::Auto } if saved_backend == backend \
      ));" ]

(* src/config_panel/config_panel_tests.rs:356 *)
let mouse_scroll_speed_picker_preserves_a_custom_value_and_saves_a_preset () =
  scenario
    [ Setup "let (mut panel, mut rx) = panel();";
      Act "panel.handle_key_event(KeyCode::Char('/').into());";
      Check "assert!(panel.handle_paste(\"mouse scroll \
      speed\".to_string()));";
      Act "panel.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(matches!( rx.try_recv().expect(\"open editor event\"), \
      AppEvent::OpenConfigEditor(handoff) if handoff.editor == \
      ConfigEditor::MouseScrollSpeed ));";
      Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let keymap = RuntimeKeymap::default_list();";
      Setup "let tui = Tui { mouse_scroll_speed: Some(1.75), \
      ..Default::default() };";
      Setup "let mut picker = ListSelectionView::new( \
      mouse_scroll_speed(&tui, &keymap), AppEventSender::new(tx), \
      keymap, );";
      Snapshot "insta::assert_snapshot!( \"config_mouse_scroll_speed_choice\", \
      render(&picker, 80) );";
      Act "picker.handle_key_event(KeyCode::Down.into());";
      Act "picker.handle_key_event(KeyCode::Enter.into());";
      Check "let AppEvent::SaveConfigPreference(preference) = \
      rx.try_recv().expect(\"save choice event\") else { \
      panic!(\"expected config preference save\"); };";
      Check "assert_eq!(preference, \
      ConfigPreference::MouseScrollSpeed(2.0));" ]

(* src/config_panel/config_panel_tests.rs:392 *)
let copy_on_select_uses_editor_handoff_and_saves_choice () =
  scenario
    [ Setup "let (mut panel, mut rx) = panel();";
      Act "for _ in 0..4 { panel.handle_key_event(KeyCode::Right.into()); \
      }";
      Act "panel.handle_key_event(KeyCode::Char('/').into());";
      Check "assert!(panel.handle_paste(\"copy on select\".to_string()));";
      Act "panel.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(matches!( rx.try_recv().expect(\"open editor event\"), \
      AppEvent::OpenConfigEditor(handoff) if handoff.editor == \
      ConfigEditor::CopyOnSelect ));";
      Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let keymap = RuntimeKeymap::default_list();";
      Setup "let mut picker = ListSelectionView::new( \
      copy_on_select(&Tui::default(), &keymap), \
      AppEventSender::new(tx), keymap, );";
      Snapshot "insta::assert_snapshot!( \"config_copy_on_select_choice\", \
      render(&picker, 100) );";
      Act "picker.handle_key_event(KeyCode::Down.into());";
      Act "picker.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(matches!( rx.try_recv().expect(\"save choice event\"), \
      AppEvent::SaveConfigPreference(ConfigPreference::CopyOnSelect(CopyOnSelect::Always)) ));" ]

(* src/config_panel/config_panel_tests.rs:426 *)
let unavailable_right_click_paste_remains_editable () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let mut panel = ConfigPanel::new( &Tui { right_click_paste: \
      RightClickPaste::On, ..Tui::default() }, \
      AppEventSender::new(tx), RuntimeKeymap::default_list(), \
      ConfigPanelStatus { transcript_mode: \
      crate::transcript_mode::TranscriptMode::Ter ...";
      Check "assert!(!panel.settings.iter().any(|row| matches!( row.label, \
      \"Collapse turn details\" | \"Auto-close Command Center\" )));";
      Act "for _ in 0..4 { panel.handle_key_event(KeyCode::Right.into()); \
      }";
      Act "panel.handle_key_event(KeyCode::Down.into());";
      Act "panel.handle_key_event(KeyCode::Down.into());";
      Snapshot "insta::assert_snapshot!( \
      \"config_right_click_paste_unavailable\", render(&panel, 140) \
      );";
      Act "panel.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(matches!( rx.try_recv().expect(\"open editor event\"), \
      AppEvent::OpenConfigEditor(handoff) if handoff.editor == \
      ConfigEditor::RightClickPaste ));";
      Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let keymap = RuntimeKeymap::default_list();";
      Setup "let mut picker = ListSelectionView::new( \
      right_click_paste(&Tui::default(), &keymap), \
      AppEventSender::new(tx), keymap, );";
      Snapshot "insta::assert_snapshot!( \"config_right_click_paste_choice\", \
      render(&picker, 100) );";
      Act "picker.handle_key_event(KeyCode::Down.into());";
      Act "picker.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(matches!( rx.try_recv().expect(\"save choice event\"), \
      AppEvent::SaveConfigPreference(ConfigPreference::RightClickPaste(RightClickPaste::On)) ));" ]

(* src/config_panel/config_panel_tests.rs:481 *)
let resume_directory_disables_current_without_remote_cwd_override () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let keymap = RuntimeKeymap::default_list();";
      Setup "let mut picker = ListSelectionView::new( resume_directory( \
      &Tui::default(), &keymap, \
      ResumeCurrentAvailability::RequiresCwdOverride, ), \
      AppEventSender::new(tx), keymap, );";
      Snapshot "insta::assert_snapshot!( \"config_resume_directory_remote\", \
      render(&picker, 100) );";
      Act "picker.handle_key_event(KeyCode::Down.into());";
      Act "picker.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(matches!( rx.try_recv().expect(\"save resume directory \
      event\"), \
      AppEvent::SaveConfigPreference(ConfigPreference::ResumeDirectory(Some( ResumeCwdMode::Session, ))) ));" ]

(* src/config_panel/config_panel_tests.rs:509 *)
let refresh_preserves_search_and_updates_visible_state () =
  scenario
    [ Setup "let (mut panel, mut rx) = panel();";
      Act "panel.handle_key_event(KeyEvent::from(KeyCode::Char('/')));";
      Check "assert!(panel.handle_paste(\"tips\".to_string()));";
      Act "panel.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!( rx.try_recv().expect(\"save toggle event\"), \
      AppEvent::SaveConfigPreference(ConfigPreference::Toggle { \
      setting: ConfigToggle::Tips, enabled: true, }) ));";
      Check "assert!(panel.saving);";
      Setup "let mut keymap = RuntimeKeymap::default_list();";
      Act "keymap.move_left.clear();";
      Act "keymap.move_right.clear();";
      Act "panel.update_config_panel(&ConfigPanelUpdate { tui: Tui { \
      show_tooltips: true, ..Default::default() }, keymap, status: \
      STATUS, notice: Some(\"Test sent · check terminal/system \
      settings\".to_string()), });";
      Check "assert_eq!(panel.picker.search_query(), Some(\"tips\"));";
      Check "assert!(!panel.saving);";
      Act "panel.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!( rx.try_recv().expect(\"immediate second \
      press saves again\"), \
      AppEvent::SaveConfigPreference(ConfigPreference::Toggle { \
      setting: ConfigToggle::Tips, enabled: false, }) ));";
      Snapshot "insta::assert_snapshot!(render(&panel, 140));" ]

(* src/config_panel/config_panel_tests.rs:549 *)
let config_panel_wraps_complete_save_error () =
  scenario
    [ Setup "let (mut panel, _rx) = panel();";
      Act "panel.update_config_panel(&ConfigPanelUpdate { tui: \
      Tui::default(), keymap: RuntimeKeymap::default_list(), status: \
      STATUS, notice: Some( \"Failed to save status line settings: \
      permission denied while writing config.toml\" .to_string(), ), \
      });";
      Snapshot "insta::assert_snapshot!(render(&panel, 50));" ]

(* src/config_panel/config_panel_tests.rs:565 *)
let editor_handoff_blocks_input_until_acknowledged () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let mut keymap = RuntimeKeymap::default_list();";
      Act "keymap.accept = \
      vec![crate::key_hint::plain(KeyCode::BackTab)];";
      Setup "let mut panel = ConfigPanel::new(&Tui::default(), \
      AppEventSender::new(tx), keymap, STATUS);";
      Act "panel.handle_key_event(KeyEvent::from(KeyCode::Char('/')));";
      Check "assert!(panel.handle_paste(\"terminal title\".to_string()));";
      Act "panel.handle_key_event(KeyEvent::new(KeyCode::BackTab, \
      KeyModifiers::SHIFT));";
      Check "let AppEvent::OpenConfigEditor(handoff) = \
      rx.try_recv().expect(\"open editor event\") else { \
      panic!(\"expected config editor handoff\"); };";
      Check "assert_eq!( (handoff.editor, handoff.activation_key), ( \
      ConfigEditor::TerminalTitle, \
      crate::key_hint::plain(KeyCode::BackTab) ) );";
      Setup "let activated_at = handoff.active_at().expect(\"active \
      handoff\");";
      Act "panel.handle_key_event(KeyEvent::new_with_kind( KeyCode::Tab, \
      KeyModifiers::NONE, KeyEventKind::Repeat, ));";
      Check "assert!( handoff .active_at() .is_some_and(|seen_at| seen_at > \
      activated_at) );";
      Act "panel.handle_key_release(KeyEvent::new_with_kind( \
      KeyCode::Tab, KeyModifiers::NONE, KeyEventKind::Release, ));";
      Check "assert_eq!(handoff.active_at(), None);";
      Act "panel.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert_eq!(panel.on_ctrl_c(), CancellationEvent::Handled);";
      Check "assert!(!panel.handle_paste(\" ignored\".to_string()));";
      Check "assert!(!panel.is_complete());";
      Check "assert!(rx.try_recv().is_err());";
      Act "panel.update_config_panel(&ConfigPanelUpdate { tui: \
      Tui::default(), keymap: RuntimeKeymap::default_list(), status: \
      STATUS, notice: None, });";
      Act "panel.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(rx.try_recv().is_err());";
      Act "panel.config_editor_opened();";
      Act "panel.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!( rx.try_recv().expect(\"reopened editor \
      event\"), AppEvent::OpenConfigEditor(handoff) if \
      handoff.editor == ConfigEditor::TerminalTitle ));" ]

let all_scenarios =
  [ local_tmux_preserves_native_html_when_terminal_silently_rejects_copy ();
    copy_uses_osc52_when_tmux_fails_even_if_native_copy_succeeds ();
    local_tmux_environment ();
    terminal_only_copy_reports_the_send_result ();
    oversized_dev_container_copy_can_keep_native_ownership_without_confirming_delivery ();
    rex_selects_osc52_without_ssh_or_tmux ();
    osc52_forwarding_runs_even_when_native_copy_succeeds ();
    oversized_tmux_copy_preserves_native_copy ();
    empty_copy_reports_failure_without_touching_clipboards ();
    confirmed_copy_without_new_lease_preserves_native_ownership ();
    native_copy_keeps_text_and_html_available_after_the_write ();
    screen_forwards_one_complete_osc52_across_bounded_passthrough_strings ();
    in_memory ();
    copied_text ();
    test_tuis_paste_their_own_clipboard_and_primary_selections ();
    cloud_config_completion_does_not_wait_for_the_clipboard ();
    blocked_copy_allows_overlay_exit_rejects_backlog_and_wakes_completion ();
    dropping_worker_does_not_wait_for_blocked_backend ();
    expired_setup_discards_delivery_and_keeps_worker_busy_until_it_returns ();
    drop_waits_for_response_channel_disconnect ();
    delivery_claim_cannot_be_abandoned ();
    right_click_paste_uses_normal_input_and_discards_stale_reads ();
    expired_text_read_rejects_backlog_and_discards_late_completion ();
    cloud_handoff_keeps_an_owned_clipboard_read_until_completion_or_input ();
    latest_primary_is_published_before_read_but_does_not_preempt_explicit_copy ();
    cancelling_owners_after_poll_drops_deferred_work_without_releasing_worker_early ();
    installed_adapter_receives_compatible_command_and_never_copies_expired_work ();
    stalled_input_and_stalled_exit_are_reaped_before_returning ();
    tiff_item_precedes_later_png ();
    jpeg_item_precedes_later_png ();
    text_preserves_whitespace_and_rejects_late_or_oversized_reads ();
    command_drains_large_output_and_bounds_waiting ();
    dibv5_preserves_pixels_and_respects_allocation_limits ();
    interrupted_reads_reap_the_provider ();
    binary_output_is_complete_or_rejected_at_the_limit ();
    config_panel_renders_each_group_at_a_stable_height ();
    effects_picker_groups_animation_settings ();
    deselect_after_copy_requires_effective_copy_on_select ();
    notification_controls_render_dependency_states_and_condition_picker ();
    search_finds_settings_across_groups_and_preserves_the_selected_group ();
    on_demand_search_preserves_printable_list_bindings ();
    search_matches_displayed_values ();
    session_picker_layout_uses_editor_handoff_and_saves_choice ();
    reasoning_summary_picker_saves_explicit_auto ();
    mouse_scroll_speed_picker_preserves_a_custom_value_and_saves_a_preset ();
    copy_on_select_uses_editor_handoff_and_saves_choice ();
    unavailable_right_click_paste_remains_editable ();
    resume_directory_disables_current_without_remote_cwd_override ();
    refresh_preserves_search_and_updates_visible_state ();
    config_panel_wraps_complete_save_error ();
    editor_handoff_blocks_input_until_acknowledged () ]

(* ---- executable semantic pins ---- *)
(* OSC 52 sequence construction (clipboard_copy
   routing/worker tests): direct payload is
   ESC ] 52 ; c ; base64 BEL, the raw-byte cap is
   100_000, screen chunking keeps every DCS chunk
   within 252 payload bytes. *)
let clipboard_config_pin =
  let module C = Codex_clipboard_editor in
  C.osc52_sequence "hi" C.Direct = Ok "\x1b]52;c;aGk=\x07"
  && C.osc52_max_raw_bytes = 100_000
  && (match
        C.osc52_sequence (String.make 100_001 'a') C.Direct
      with
      | Error _ -> true
      | Ok _ -> false)
  && (match C.osc52_sequence (String.make 500 'x') C.Chunked_dcs with
      | Ok s -> String.length s > 500
      | Error _ -> false)
