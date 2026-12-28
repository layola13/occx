(* Request-user-input form checks: body transcription.
   Upstream: bottom_pane cluster (request_user_input/mod declarations 1-44)
   at 52baeae (44 declarations), as ordered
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

(* ---- src/bottom_pane/request_user_input/mod.rs ---- *)

(* src/bottom_pane/request_user_input/mod.rs:1544 *)
let expect_interrupt_only () =
  scenario
    [ Setup "let event = rx.try_recv().expect(\"expected interrupt \
      AppEvent\");";
      Setup "let AppEvent::CodexOp(op) = event else { panic!(\"expected \
      CodexOp\");";
      Act "};";
      Check "assert!(matches!(op, Op::Interrupt));";
      Check "assert!( rx.try_recv().is_err(), \"unexpected AppEvents \
      before interrupt completion\" );" ]

(* src/bottom_pane/request_user_input/mod.rs:1556 *)
let question_with_options () =
  scenario
    [ Act "ToolRequestUserInputQuestion { id: id.to_string(), \
      header: header.to_string(), question: \"Choose an \
      option.\".to_string(), is_other: false, is_secret: false, \
      options: Some(vec![ ToolRequestUserInputOption { label: \"Option \
      1\".to_string(), ..." ]

(* src/bottom_pane/request_user_input/mod.rs:1580 *)
let question_with_options_and_other () =
  scenario
    [ Act "ToolRequestUserInputQuestion { id: id.to_string(), \
      header: header.to_string(), question: \"Choose an \
      option.\".to_string(), is_other: true, is_secret: false, \
      options: Some(vec![ ToolRequestUserInputOption { label: \"Option \
      1\".to_string(), d ..." ]

(* src/bottom_pane/request_user_input/mod.rs:1604 *)
let question_with_wrapped_options () =
  scenario
    [ Act "ToolRequestUserInputQuestion { id: id.to_string(), \
      header: header.to_string(), question: \"Choose the next step for \
      this task.\".to_string(), is_other: false, is_secret: false, \
      options: Some(vec![ ToolRequestUserInputOption { label: \"Discu \
      ..." ]

(* src/bottom_pane/request_user_input/mod.rs:1634 *)
let question_with_very_long_option_text () =
  scenario
    [ Act "ToolRequestUserInputQuestion { id: id.to_string(), \
      header: header.to_string(), question: \"Choose one \
      option.\".to_string(), is_other: false, is_secret: false, \
      options: Some(vec![ ToolRequestUserInputOption { label: \"Job: \
      running/completed ..." ]

(* src/bottom_pane/request_user_input/mod.rs:1654 *)
let question_with_long_scroll_options () =
  scenario
    [ Act "ToolRequestUserInputQuestion { id: id.to_string(), \
      header: header.to_string(), question: \"Choose one option; each \
      hint is intentionally very long to test wrapped scrolling.\" \
      .to_string(), is_other: false, is_secret: false, options: Some( \
      ..." ]

(* src/bottom_pane/request_user_input/mod.rs:1685 *)
let question_without_options () =
  scenario
    [ Act "ToolRequestUserInputQuestion { id: id.to_string(), \
      header: header.to_string(), question: \"Share \
      details.\".to_string(), is_other: false, is_secret: false, \
      options: None, }" ]

(* src/bottom_pane/request_user_input/mod.rs:1696 *)
let request_event () =
  scenario
    [ Act "UserInputRequest { request_id: \
      RequestId::String(request_id.to_string()), thread_id: \
      ThreadId::from_string(\"00000000-0000-0000-0000-000000000001\").un \
      wrap(), questions, is_blocking: true, }" ]

(* src/bottom_pane/request_user_input/mod.rs:1708 *)
let expect_user_input_answer () =
  scenario
    [ Setup "let AppEvent::SubmitThreadOp { thread_id, op: \
      Op::UserInputAnswer { id, response }, } = event else { \
      panic!(\"expected thread-scoped UserInputAnswer event\");";
      Act "};";
      Act "(thread_id, id, response)" ]

(* src/bottom_pane/request_user_input/mod.rs:1721 *)
let request_event_with_auto_resolution () =
  scenario
    [ Setup "let mut request = request_event(request_id, questions);";
      Act "request.is_blocking = false;";
      Act "request" ]

(* src/bottom_pane/request_user_input/mod.rs:1746 *)
let render_snapshot_at () =
  scenario
    [ Setup "let mut buf = Buffer::empty(area);";
      Act "overlay.render_ui_at(area, &mut buf, now);";
      Act "snapshot_buffer(&buf)" ]

(* src/bottom_pane/request_user_input/mod.rs:1753 *)
let queued_requests_are_fifo () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \
      \"First\")]), tx, true, false, false, );";
      Act "overlay.try_consume_user_input_request(request_event( \
      \"turn-2\", vec![question_with_options(\"q2\", \"Second\")], ));";
      Act "overlay.try_consume_user_input_request(request_event( \
      \"turn-3\", vec![question_with_options(\"q3\", \"Third\")], ));";
      Act "overlay.submit_answers();";
      Check "assert_eq!( overlay.request.request_id, \
      RequestId::String(\"turn-2\".into()) );";
      Act "overlay.submit_answers();";
      Check "assert_eq!( overlay.request.request_id, \
      RequestId::String(\"turn-3\".into()) );" ]

(* src/bottom_pane/request_user_input/mod.rs:1785 *)
let interrupt_discards_queued_requests_and_emits_interrupt () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \
      \"First\")]), tx, true, false, false, );";
      Act "overlay.try_consume_user_input_request(request_event( \
      \"call-2\", vec![question_with_options(\"q2\", \"Second\")], ));";
      Act "overlay.try_consume_user_input_request(request_event( \
      \"call-3\", vec![question_with_options(\"q3\", \"Third\")], ));";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Check "assert!(overlay.done, \"expected overlay to be done\");";
      Act "expect_interrupt_only(&mut rx);" ]

(* src/bottom_pane/request_user_input/mod.rs:1810 *)
let auto_resolution_absent_has_no_timer () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \
      \"First\")]), tx, true, false, false, );";
      Setup "let now = Instant::now();";
      Check "assert_eq!( overlay.auto_resolution_timing_at(now), \
      AutoResolutionTiming::Disabled );";
      Check "assert_eq!(overlay.auto_resolution_next_frame_delay_at(now \
      ), None);";
      Check "assert_eq!(overlay.auto_resolution_countdown_text_at(now), \
       None);" ]

(* src/bottom_pane/request_user_input/mod.rs:1830 *)
let nonblocking_question_auto_resolves_over_picker_after_typing_delay () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut request = request_event(\"turn-1\", \
      vec![question_with_options(\"q1\", \"First\")]);";
      Act "request.is_blocking = false;";
      Setup "let expected_thread_id = request.thread_id;";
      Setup "let mut pane = crate::bottom_pane::tests::test_pane(tx);";
      Act "pane.show_selection_view(crate::bottom_pane::SelectionView \
      Params { view_id: Some(\"picker\"), is_searchable: true, \
      ..crate::bottom_pane::SelectionViewParams::picker() });";
      Act "pane.handle_key_event(KeyCode::Char('a').into());";
      Act "pane.push_user_input_request(request);";
      Setup "let first_key = Instant::now() - Duration::from_millis( 500);";
      Act "pane.record_composer_activity_at(first_key);";
      Act "pane.handle_key_event(KeyCode::Char('b').into());";
      Act "pane.pre_draw_tick_at(first_key + Duration::from_secs(1));";
      Check "assert_eq!(pane.active_view_id(), Some(\"picker\"));";
      Setup "let idle = Instant::now() + Duration::from_secs(1);";
      Act "pane.pre_draw_tick_at(idle);";
      Check "assert_ne!(pane.active_view_id(), Some(\"picker\"));";
      Check "assert!(rx.try_recv().is_err());";
      Setup "let total_timeout = AUTO_RESOLUTION_HIDDEN_GRACE + \
      AUTO_RESOLUTION_VISIBLE_COUNTDOWN;";
      Act "pane.pre_draw_tick_at(idle + total_timeout);";
      Check "assert!(pane.has_active_view(), \"the picker should remain \
      open\");";
      Setup "let event = rx.try_recv().expect(\"expected \
      UserInputAnswer event\");";
      Setup "let (thread_id, id, response) = expect_user_input_answer(event);";
      Check "assert_eq!(thread_id, expected_thread_id);";
      Check "assert_eq!(id, RequestId::String(\"turn-1\".into()));";
      Check "assert_eq!(response.answers, HashMap::new());" ]

(* src/bottom_pane/request_user_input/mod.rs:1865 *)
let nonblocking_question_times_out_during_paste_capture () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut pane = crate::bottom_pane::tests::test_pane(tx);";
      Act "pane.handle_paste(\"draft\".into());";
      Setup "let mut request = request_event(\"turn-1\", \
      vec![question_with_options(\"q1\", \"First\")]);";
      Act "request.is_blocking = false;";
      Act "pane.push_user_input_request(request);";
      Act "pane.delayed_user_input.as_mut().unwrap().request_started_ \
      at = Instant::now() - AUTO_RESOLUTION_HIDDEN_GRACE - \
      AUTO_RESOLUTION_VISIBLE_COUNTDOWN;";
      Act "pane.flush_paste_burst_if_due();";
      Setup "let (_, _, response) = \
      expect_user_input_answer(rx.try_recv().unwrap());";
      Check "assert_eq!(response.answers, HashMap::new());";
      Check "assert!(!pane.has_active_view());";
      Check "assert_eq!(pane.composer_text_with_pending(), \"draft\");" ]

(* src/bottom_pane/request_user_input/mod.rs:1883 *)
let auto_resolution_hides_timer_during_grace_period () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event_with_auto_resolution( \"turn-1\", \
      vec![question_with_options(\"q1\", \"First\")], ), tx, true, false, \
      false, );";
      Setup "let now = Instant::now();";
      Act "overlay.request_started_at = now;";
      Check "assert_eq!( overlay.auto_resolution_timing_at(now), \
      AutoResolutionTiming::HiddenGrace { remaining: \
      AUTO_RESOLUTION_HIDDEN_GRACE } );";
      Check "assert_eq!( overlay.auto_resolution_next_frame_delay_at(no \
      w), Some(AUTO_RESOLUTION_HIDDEN_GRACE) );";
      Check "assert!( !render_snapshot_at(&overlay, Rect::new(0, 0, \
      120, 16), now).contains(\"auto-resolves\") );" ]

(* src/bottom_pane/request_user_input/mod.rs:1914 *)
let auto_resolution_visible_countdown_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event_with_auto_resolution( \"turn-1\", vec![ \
      question_with_options(\"q1\", \"First\"), \
      question_with_options(\"q2\", \"Second\"), \
      question_with_options(\"q3\", \"Third\"), ], ), tx, true, false, ...";
      Setup "let now = Instant::now();";
      Act "overlay.request_started_at = now - AUTO_RESOLUTION_HIDDEN_GRACE;";
      Snapshot "insta::assert_snapshot!( \
      \"request_user_input_auto_resolution_countdown\", \
      render_snapshot_at(&overlay, Rect::new(0, 0, 120, 16), now) );" ]

(* src/bottom_pane/request_user_input/mod.rs:1940 *)
let auto_resolution_visible_countdown_is_red () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event_with_auto_resolution( \"turn-1\", \
      vec![question_with_options(\"q1\", \"First\")], ), tx, true, false, \
      false, );";
      Setup "let now = Instant::now();";
      Act "overlay.request_started_at = now - AUTO_RESOLUTION_HIDDEN_GRACE;";
      Setup "let area = Rect::new(0, 0, 120, 16);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "overlay.render_ui_at(area, &mut buf, now);";
      Setup "let rendered = snapshot_buffer(&buf);";
      Setup "let progress_line = rendered.lines().nth(1).expect(\"expect \
      ed progress line\");";
      Setup "let countdown = \"auto-resolves in 1m 00s\";";
      Setup "let countdown_byte_idx = progress_line .find(countdown) \
      .expect(\"expected countdown in progress line\");";
      Setup "let countdown_x = progress_line[..countdown_byte_idx].width();";
      Act "for offset in 0..countdown.width() { assert_eq!( \
      buf[((countdown_x + offset) as u16, 1)].style().fg, \
      Some(Color::Red) );";
      Act "} let prefix_byte_idx = progress_line .find(\"Question\") \
      .expect(\"expected question prefix in progress line\");";
      Setup "let prefix_x = progress_line[..prefix_byte_idx].width();";
      Check "assert_ne!(buf[(prefix_x as u16, 1)].style().fg, \
      Some(Color::Red));" ]

(* src/bottom_pane/request_user_input/mod.rs:1980 *)
let auto_resolution_expiry_emits_empty_answer () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event_with_auto_resolution( \"turn-1\", \
      vec![question_with_options(\"q1\", \"First\")], ), tx, true, false, \
      false, );";
      Setup "let now = Instant::now();";
      Setup "let total_timeout = AUTO_RESOLUTION_HIDDEN_GRACE + \
      AUTO_RESOLUTION_VISIBLE_COUNTDOWN;";
      Act "overlay.request_started_at = now - total_timeout;";
      Check "assert!(overlay.pre_draw_tick(now));";
      Check "assert!(overlay.done);";
      Setup "let event = rx.try_recv().expect(\"expected \
      UserInputAnswer event\");";
      Setup "let (thread_id, id, response) = expect_user_input_answer(event);";
      Check "assert_eq!(thread_id, overlay.request.thread_id);";
      Check "assert_eq!(id, RequestId::String(\"turn-1\".into()));";
      Check "assert_eq!(response.answers, HashMap::new());";
      Check "assert!(rx.try_recv().is_err(), \"history waits for a live \
      reply\");" ]

(* src/bottom_pane/request_user_input/mod.rs:2009 *)
let auto_resolution_key_interaction_snoozes_timer () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event_with_auto_resolution( \"turn-1\", \
      vec![question_with_options(\"q1\", \"First\")], ), tx, true, false, \
      false, );";
      Setup "let now = Instant::now();";
      Setup "let total_timeout = AUTO_RESOLUTION_HIDDEN_GRACE + \
      AUTO_RESOLUTION_VISIBLE_COUNTDOWN;";
      Act "overlay.request_started_at = now - AUTO_RESOLUTION_HIDDEN_GRACE;";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Check "assert_eq!( overlay.auto_resolution_timing_at(now + \
      total_timeout), AutoResolutionTiming::Disabled );";
      Check "assert!(!overlay.pre_draw_tick(now + total_timeout));";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/bottom_pane/request_user_input/mod.rs:2036 *)
let auto_resolution_paste_interaction_snoozes_timer () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event_with_auto_resolution( \"turn-1\", \
      vec![question_with_options(\"q1\", \"First\")], ), tx, true, false, \
      false, );";
      Setup "let now = Instant::now();";
      Setup "let total_timeout = AUTO_RESOLUTION_HIDDEN_GRACE + \
      AUTO_RESOLUTION_VISIBLE_COUNTDOWN;";
      Act "overlay.request_started_at = now - AUTO_RESOLUTION_HIDDEN_GRACE;";
      Check "assert!(overlay.handle_paste(\"notes\".to_string()));";
      Check "assert_eq!( overlay.auto_resolution_timing_at(now + \
      total_timeout), AutoResolutionTiming::Disabled );";
      Check "assert!(!overlay.pre_draw_tick(now + total_timeout));";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/bottom_pane/request_user_input/mod.rs:2063 *)
let auto_resolution_resets_for_queued_request () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event_with_auto_resolution( \"turn-1\", \
      vec![question_with_options(\"q1\", \"First\")], ), tx, true, false, \
      false, );";
      Act "overlay.try_consume_user_input_request(request_event_with_ \
      auto_resolution( \"turn-2\", vec![question_with_options(\"q2\", \
      \"Second\")], ));";
      Setup "let now = Instant::now();";
      Setup "let total_timeout = AUTO_RESOLUTION_HIDDEN_GRACE + \
      AUTO_RESOLUTION_VISIBLE_COUNTDOWN;";
      Act "overlay.request_started_at = now - total_timeout;";
      Check "assert!(overlay.pre_draw_tick(now));";
      Check "assert_eq!( overlay.request.request_id, \
      RequestId::String(\"turn-2\".into()) );";
      Check "assert!(!overlay.auto_resolution_snoozed);";
      Check "assert_eq!( overlay.auto_resolution_timing_at(now), \
      AutoResolutionTiming::HiddenGrace { remaining: \
      AUTO_RESOLUTION_HIDDEN_GRACE } );";
      Check "assert!(!overlay.done);";
      Check "assert!(rx.try_recv().is_ok());" ]

(* src/bottom_pane/request_user_input/mod.rs:2124 *)
let resolved_current_request_advances_to_next_same_turn_prompt () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"call-1\", vec![question_without_options(\"q1\", \
      \"First\")]), tx, true, false, false, );";
      Act "overlay.try_consume_user_input_request(request_event( \
      \"call-2\", vec![question_without_options(\"q2\", \"Second\")], ));";
      Act "for ch in \"private answer\".chars() { \
      overlay.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));";
      Act "} assert!(overlay.is_in_paste_burst());";
      Check "assert!( overlay.dismiss_app_server_request(&ResolvedAppSe \
      rverRequest::UserInput { request_id: \
      RequestId::String(\"call-1\".to_string()), }) );";
      Act "overlay.composer.flush_pending_input();";
      Check "assert_eq!(overlay.composer.current_text(), \"\");";
      Check "assert!(!overlay.done, \"newer same-turn prompt should \
      stay pending\");";
      Check "assert_eq!( overlay.request.request_id, \
      RequestId::String(\"call-2\".into()) );";
      Check "assert_eq!(overlay.request.questions[0].id, \"q2\");";
      Check "assert!( rx.try_recv().is_err(), \"dismissing a stale \
      request should not emit an interrupt or answer\" );" ]

(* src/bottom_pane/request_user_input/mod.rs:2163 *)
let resolved_queued_request_removes_only_that_prompt () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"call-1\", vec![question_with_options(\"q1\", \
      \"First\")]), tx, true, false, false, );";
      Act "overlay.try_consume_user_input_request(request_event( \
      \"call-2\", vec![question_with_options(\"q2\", \"Second\")], ));";
      Act "overlay.try_consume_user_input_request(request_event( \
      \"call-3\", vec![question_with_options(\"q3\", \"Third\")], ));";
      Check "assert!( overlay.dismiss_app_server_request(&ResolvedAppSe \
      rverRequest::UserInput { request_id: \
      RequestId::String(\"call-2\".to_string()), }) );";
      Check "assert_eq!( overlay.request.request_id, \
      RequestId::String(\"call-1\".into()) );";
      Check "assert!( rx.try_recv().is_err(), \"dismissing a stale \
      queued request should not emit an event\" );";
      Act "overlay.submit_answers();";
      Check "assert_eq!( overlay.request.request_id, \
      RequestId::String(\"call-3\".into()) );";
      Check "assert_eq!(overlay.request.questions[0].id, \"q3\");";
      Check "assert!( rx.try_recv().is_ok(), \"submitting the \
      still-current prompt should emit an answer\" );" ]

(* src/bottom_pane/request_user_input/mod.rs:2208 *)
let options_can_submit_empty_when_unanswered () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \"Pick \
      one\")]), tx, true, false, false, );";
      Act "overlay.submit_answers();";
      Setup "let event = rx.try_recv().expect(\"expected AppEvent\");";
      Setup "let (thread_id, id, response) = expect_user_input_answer(event);";
      Check "assert_eq!(thread_id, overlay.request.thread_id);";
      Check "assert_eq!(id, RequestId::String(\"turn-1\".into()));";
      Setup "let answer = response.answers.get(\"q1\").expect(\"answer \
      missing\");";
      Check "assert_eq!(answer.answers, Vec::<String>::new());" ]

(* src/bottom_pane/request_user_input/mod.rs:2229 *)
let enter_commits_default_selection_on_last_option_question () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \"Pick \
      one\")]), tx, true, false, false, );";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let event = rx.try_recv().expect(\"expected AppEvent\");";
      Setup "let (_, _, response) = expect_user_input_answer(event);";
      Setup "let answer = response.answers.get(\"q1\").expect(\"answer \
      missing\");";
      Check "assert_eq!(answer.answers, vec![\"Option 1\".to_string()]);" ]

(* src/bottom_pane/request_user_input/mod.rs:2248 *)
let enter_commits_default_selection_on_non_last_option_question () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_with_options(\"q1\", \
      \"Pick one\"), question_with_options(\"q2\", \"Pick two\"), ], ), tx, \
      true, false, false, );";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_eq!(overlay.current_index(), 1);";
      Setup "let first_answer = &overlay.answers[0];";
      Check "assert!(first_answer.answer_committed);";
      Check "assert_eq!(first_answer.options_state.selected_idx, Some(0));";
      Check "assert!( rx.try_recv().is_err(), \"unexpected AppEvent \
      before full submission\" );";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let event = rx.try_recv().expect(\"expected AppEvent\");";
      Setup "let (_, _, response) = expect_user_input_answer(event);";
      Setup "let mut expected = HashMap::new();";
      Act "expected.insert( \"q1\".to_string(), \
      ToolRequestUserInputAnswer { answers: vec![\"Option \
      1\".to_string()], }, );";
      Act "expected.insert( \"q2\".to_string(), \
      ToolRequestUserInputAnswer { answers: vec![\"Option \
      1\".to_string()], }, );";
      Check "assert_eq!(response.answers, expected);" ]

(* src/bottom_pane/request_user_input/mod.rs:2294 *)
let number_keys_select_and_submit_options_only_after_typing_pauses () =
  scenario
    [ Act "for (vim, edit) in [ (false, KeyCode::F(12)), (true, \
      KeyCode::F(12)), (false, KeyCode::End), ] { let (tx, mut rx) = \
      test_sender();";
      Setup "let mut pane = crate::bottom_pane::tests::test_pane(tx);";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Setup "let f12 = vec![crate::key_hint::plain(KeyCode::F(12))];";
      Act "if edit == KeyCode::End { pane.handle_paste(\"Phase \".into());";
      Act "pane.handle_key_event(KeyCode::Home.into());";
      Act "} else if vim { std::sync::Arc::make_mut(&mut \
      keymap.vim_normal).substitute_char = f12;";
      Act "pane.handle_paste(\"Phase x\".into());";
      Act "pane.set_vim_enabled( true);";
      Act "pane.handle_key_event(KeyCode::Char('$').into());";
      Act "} else { std::sync::Arc::make_mut(&mut \
      keymap.editor).delete_backward_word = f12;";
      Act "pane.handle_paste(\"Phase two\".into());";
      Act "} pane.set_keymap_bindings(&keymap);";
      Setup "let first_key = Instant::now() - Duration::from_millis( 500);";
      Act "pane.record_composer_activity_at(first_key);";
      Act "pane.push_user_input_request(request_event( \"turn-1\", \
      vec![question_with_options(\"q1\", \"Pick one\")], ));";
      Act "pane.handle_key_event(edit.into());";
      Act "pane.pre_draw_tick_at(first_key + Duration::from_secs(1));";
      Check "assert!(!pane.has_active_view());";
      Act "pane.handle_key_event(KeyEvent::from(KeyCode::Char('2')));";
      Setup "let last_key = pane.last_composer_activity_at.unwrap();";
      Act "pane.flush_pending_composer_input();";
      Check "assert_eq!(pane.composer_text_with_pending(), \"Phase 2\");";
      Check "assert!(rx.try_recv().is_err());";
      Act "pane.pre_draw_tick_at(last_key + Duration::from_secs(1));";
      Act "pane.handle_key_event(KeyEvent::from(KeyCode::Char('2')));";
      Setup "let event = rx.try_recv().expect(\"expected AppEvent\");";
      Setup "let (_, _, response) = expect_user_input_answer(event);";
      Setup "let answer = response.answers.get(\"q1\").expect(\"answer \
      missing\");";
      Check "assert_eq!(answer.answers, vec![\"Option 2\".to_string()]);";
      Check "assert_eq!(pane.composer_text_with_pending(), \"Phase 2\");";
      Act "}" ]

(* src/bottom_pane/request_user_input/mod.rs:2344 *)
let numbered_question_waits_for_pending_chord_after_idle_deadline () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut pane = crate::bottom_pane::tests::test_pane(tx);";
      Act "pane.show_selection_view(crate::bottom_pane::SelectionView \
      Params { view_id: Some(\"picker\"), \
      ..crate::bottom_pane::SelectionViewParams::picker() });";
      Act "pane.key_chord_reset_requested = false;";
      Act "pane.key_chord_pending = true;";
      Setup "let request = request_event(\"turn-1\", \
      vec![question_with_options(\"q1\", \"Pick one\")]);";
      Act "pane.push_user_input_request(request.clone());";
      Check "assert!( pane.dismiss_app_server_request(&ResolvedAppServe \
      rRequest::UserInput { request_id: request.request_id.clone(), \
      }) );";
      Check "assert!(!pane.key_chord_reset_requested);";
      Act "pane.push_user_input_request(request);";
      Setup "let idle = Instant::now() + Duration::from_secs(2);";
      Act "pane.pre_draw_tick_at(idle);";
      Check "assert_eq!(pane.active_view_id(), Some(\"picker\"));";
      Act "pane.key_chord_pending = false;";
      Act "pane.pre_draw_tick_at(idle);";
      Check "assert_ne!(pane.active_view_id(), Some(\"picker\"));" ]

(* src/bottom_pane/request_user_input/mod.rs:2372 *)
let vim_keys_move_option_selection () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \"Pick \
      one\")]), tx, true, false, false, );";
      Setup "let answer = overlay.current_answer().expect(\"answer \
      missing\");";
      Check "assert_eq!(answer.options_state.selected_idx, Some(0));";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('j')));";
      Setup "let answer = overlay.current_answer().expect(\"answer \
      missing\");";
      Check "assert_eq!(answer.options_state.selected_idx, Some(1));";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('k')));";
      Setup "let answer = overlay.current_answer().expect(\"answer \
      missing\");";
      Check "assert_eq!(answer.options_state.selected_idx, Some(0));" ]

(* src/bottom_pane/request_user_input/mod.rs:2394 *)
let typing_in_options_does_not_open_notes () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_with_options(\"q1\", \
      \"Pick one\"), question_with_options(\"q2\", \"Pick two\"), ], ), tx, \
      true, false, false, );";
      Check "assert_eq!(overlay.current_index(), 0);";
      Check "assert_eq!(overlay.notes_ui_visible(), false);";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('x')));";
      Check "assert_eq!(overlay.current_index(), 0);";
      Check "assert_eq!(overlay.notes_ui_visible(), false);";
      Check "assert!(matches!(overlay.focus, Focus::Options));";
      Check "assert_eq!(overlay.composer.current_text_with_pending(), \"\");" ]

(* src/bottom_pane/request_user_input/mod.rs:2420 *)
let h_l_move_between_questions_in_options () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_with_options(\"q1\", \
      \"Pick one\"), question_with_options(\"q2\", \"Pick two\"), ], ), tx, \
      true, false, false, );";
      Check "assert_eq!(overlay.current_index(), 0);";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('l')));";
      Check "assert_eq!(overlay.current_index(), 1);";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('h')));";
      Check "assert_eq!(overlay.current_index(), 0);" ]

(* src/bottom_pane/request_user_input/mod.rs:2444 *)
let left_right_move_between_questions_in_options () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_with_options(\"q1\", \
      \"Pick one\"), question_with_options(\"q2\", \"Pick two\"), ], ), tx, \
      true, false, false, );";
      Check "assert_eq!(overlay.current_index(), 0);";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Right));";
      Check "assert_eq!(overlay.current_index(), 1);";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Left));";
      Check "assert_eq!(overlay.current_index(), 0);" ]

(* src/bottom_pane/request_user_input/mod.rs:2468 *)
let horizontal_list_keys_move_between_questions_in_options () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_with_options(\"q1\", \
      \"Pick one\"), question_with_options(\"q2\", \"Pick two\"), ], ), tx, \
      true, false, false, );";
      Check "assert_eq!(overlay.current_index(), 0);";
      Act "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('l'), \
       KeyModifiers::CONTROL));";
      Check "assert_eq!(overlay.current_index(), 1);";
      Act "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('h'), \
       KeyModifiers::CONTROL));";
      Check "assert_eq!(overlay.current_index(), 0);" ]

(* src/bottom_pane/request_user_input/mod.rs:2492 *)
let options_notes_focus_hides_question_navigation_tip () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_with_options(\"q1\", \
      \"Pick one\"), question_with_options(\"q2\", \"Pick two\"), ], ), tx, \
      true, false, false, );";
      Setup "let tips = overlay.footer_tips();";
      Setup "let tip_texts = tips.iter().map(ToString::to_string).colle \
      ct::<Vec<_>>();";
      Check "assert_eq!( tip_texts, vec![ \"tab to add notes\", \"enter \
      to submit answer\", \"←/→ to navigate questions\", \"esc to \
      interrupt\", ] );";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Setup "let tips = overlay.footer_tips();";
      Setup "let tip_texts = tips.iter().map(ToString::to_string).colle \
      ct::<Vec<_>>();";
      Check "assert_eq!( tip_texts, vec![\"tab or esc to clear notes\", \
      \"enter to submit answer\",] );" ]

(* src/bottom_pane/request_user_input/mod.rs:2529 *)
let freeform_shows_ctrl_p_and_ctrl_n_question_navigation_tip () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_with_options(\"q1\", \
      \"Area\"), question_without_options(\"q2\", \"Goal\"), ], ), tx, \
      true, false, false, );";
      Act "overlay.move_question( true);";
      Setup "let tips = overlay.footer_tips();";
      Setup "let tip_texts = tips.iter().map(ToString::to_string).colle \
      ct::<Vec<_>>();";
      Check "assert_eq!( tip_texts, vec![ \"enter to submit all\", \"⌃p / \
      ⌃n change question\", \"esc to interrupt\", ] );" ]

(* src/bottom_pane/request_user_input/mod.rs:2559 *)
let freeform_footer_shows_configured_submit_binding () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "keymap.composer.submit = \
      vec![crate::key_hint::ctrl(KeyCode::Char('j'))];";
      Setup "let overlay = RequestUserInputOverlay::new_with_keymap( \
      request_event(\"turn-1\", vec![question_without_options(\"q1\", \
      \"Notes\")]), tx, true, false, false, keymap, );";
      Setup "let tips = overlay.footer_tips();";
      Setup "let tip_texts = tips.iter().map(ToString::to_string).colle \
      ct::<Vec<_>>();";
      Check "assert_eq!(tip_texts, vec![\"⌃j to submit answer\", \"esc to \
      interrupt\"]);" ]

(* src/bottom_pane/request_user_input/mod.rs:2578 *)
let freeform_footer_displays_configured_chords_without_internal_dispatch_keys () =
  scenario
    [ Act "for (specs, expected_tips) in [ ( \
      KeybindingsSpec::One(KeybindingSpec(\"ctrl-x \
      enter\".to_string())), vec![\"⌃x enter to submit answer\", \"esc to \
      interrupt\"], ), ( KeybindingsSpec::Many(vec![ \
      KeybindingSpec(\"ctrl-enter\".to_string()), Keybind ...";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.composer.submit = Some(specs);";
      Setup "let keymap = RuntimeKeymap::from_config(&config).expect(\"v \
      alid submit keymap\");";
      Setup "let overlay = RequestUserInputOverlay::new_with_keymap( \
      request_event(\"turn-1\", vec![question_without_options(\"q1\", \
      \"Notes\")]), tx, true, false, false, keymap, );";
      Setup "let tips = overlay.footer_tips();";
      Check "assert_eq!( tips.iter().map(ToString::to_string).collect:: \
      <Vec<_>>(), expected_tips );";
      Act "}" ]

(* src/bottom_pane/request_user_input/mod.rs:2621 *)
let request_user_input_uses_remapped_interrupt_binding_while_notes_are_visible () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "keymap.chat.interrupt_turn = \
      vec![crate::key_hint::plain(KeyCode::F(12))];";
      Setup "let mut overlay = RequestUserInputOverlay::new_with_keymap \
      ( request_event(\"turn-1\", vec![question_with_options(\"q1\", \
      \"Pick one\")]), tx, true, false, false, keymap, );";
      Setup "let answer = overlay.current_answer_mut().expect(\"answer \
      missing\");";
      Act "answer.options_state.selected_idx = Some(0);";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Setup "let tips = overlay.footer_tips();";
      Setup "let tip_texts = tips.iter().map(ToString::to_string).colle \
      ct::<Vec<_>>();";
      Check "assert_eq!( tip_texts, vec![ \"tab or esc to clear notes\", \
      \"enter to submit answer\", \"f12 to interrupt\", ] );";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::F(12)));";
      Check "assert_eq!(overlay.done, true);";
      Act "expect_interrupt_only(&mut rx);" ]

(* src/bottom_pane/request_user_input/mod.rs:2655 *)
let tab_opens_notes_when_option_selected () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \"Pick \
      one\")]), tx, true, false, false, );";
      Setup "let answer = overlay.current_answer_mut().expect(\"answer \
      missing\");";
      Act "answer.options_state.selected_idx = Some(1);";
      Check "assert_eq!(overlay.notes_ui_visible(), false);";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Check "assert_eq!(overlay.notes_ui_visible(), true);";
      Check "assert!(matches!(overlay.focus, Focus::Notes));" ]

(* src/bottom_pane/request_user_input/mod.rs:2674 *)
let switching_to_options_resets_notes_focus_when_notes_hidden () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_without_options(\"q1\", \
      \"Notes\"), question_with_options(\"q2\", \"Pick one\"), ], ), tx, \
      true, false, false, );";
      Check "assert!(matches!(overlay.focus, Focus::Notes));";
      Act "overlay.move_question( true);";
      Check "assert!(matches!(overlay.focus, Focus::Options));";
      Check "assert_eq!(overlay.notes_ui_visible(), false);" ]

(* src/bottom_pane/request_user_input/mod.rs:2698 *)
let switching_from_freeform_with_text_resets_focus_and_keeps_last_option_empty () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_without_options(\"q1\", \
      \"Notes\"), question_with_options(\"q2\", \"Pick one\"), ], ), tx, \
      true, false, false, );";
      Act "overlay .composer .set_text_content(\"freeform \
      notes\".to_string(), Vec::new(), Vec::new());";
      Act "overlay.composer.move_cursor_to_end();";
      Act "overlay.move_question( true);";
      Check "assert!(matches!(overlay.focus, Focus::Options));";
      Check "assert_eq!(overlay.notes_ui_visible(), false);";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert!(overlay.confirm_unanswered_active());";
      Check "assert!( rx.try_recv().is_err(), \"unexpected AppEvent \
      before confirmation submit\" );";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('1')));";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let event = rx.try_recv().expect(\"expected AppEvent\");";
      Setup "let (_, _, response) = expect_user_input_answer(event);";
      Setup "let answer = response.answers.get(\"q1\").expect(\"answer \
      missing\");";
      Check "assert_eq!(answer.answers, Vec::<String>::new());";
      Setup "let answer = response.answers.get(\"q2\").expect(\"answer \
      missing\");";
      Check "assert_eq!(answer.answers, vec![\"Option 1\".to_string()]);" ]

(* src/bottom_pane/request_user_input/mod.rs:2742 *)
let esc_in_notes_mode_without_options_interrupts () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_without_options(\"q1\", \
      \"Notes\")]), tx, true, false, false, );";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Check "assert_eq!(overlay.done, true);";
      Act "expect_interrupt_only(&mut rx);" ]

let all_scenarios =
  [ expect_interrupt_only ();
    question_with_options ();
    question_with_options_and_other ();
    question_with_wrapped_options ();
    question_with_very_long_option_text ();
    question_with_long_scroll_options ();
    question_without_options ();
    request_event ();
    expect_user_input_answer ();
    request_event_with_auto_resolution ();
    render_snapshot_at ();
    queued_requests_are_fifo ();
    interrupt_discards_queued_requests_and_emits_interrupt ();
    auto_resolution_absent_has_no_timer ();
    nonblocking_question_auto_resolves_over_picker_after_typing_delay ();
    nonblocking_question_times_out_during_paste_capture ();
    auto_resolution_hides_timer_during_grace_period ();
    auto_resolution_visible_countdown_snapshot ();
    auto_resolution_visible_countdown_is_red ();
    auto_resolution_expiry_emits_empty_answer ();
    auto_resolution_key_interaction_snoozes_timer ();
    auto_resolution_paste_interaction_snoozes_timer ();
    auto_resolution_resets_for_queued_request ();
    resolved_current_request_advances_to_next_same_turn_prompt ();
    resolved_queued_request_removes_only_that_prompt ();
    options_can_submit_empty_when_unanswered ();
    enter_commits_default_selection_on_last_option_question ();
    enter_commits_default_selection_on_non_last_option_question ();
    number_keys_select_and_submit_options_only_after_typing_pauses ();
    numbered_question_waits_for_pending_chord_after_idle_deadline ();
    vim_keys_move_option_selection ();
    typing_in_options_does_not_open_notes ();
    h_l_move_between_questions_in_options ();
    left_right_move_between_questions_in_options ();
    horizontal_list_keys_move_between_questions_in_options ();
    options_notes_focus_hides_question_navigation_tip ();
    freeform_shows_ctrl_p_and_ctrl_n_question_navigation_tip ();
    freeform_footer_shows_configured_submit_binding ();
    freeform_footer_displays_configured_chords_without_internal_dispatch_keys ();
    request_user_input_uses_remapped_interrupt_binding_while_notes_are_visible ();
    tab_opens_notes_when_option_selected ();
    switching_to_options_resets_notes_focus_when_notes_hidden ();
    switching_from_freeform_with_text_resets_focus_and_keeps_last_option_empty ();
    esc_in_notes_mode_without_options_interrupts () ]

(* ---- executable semantic pins ---- *)
(* Placeholder selection, submit advance/all and the
   footer submit tip, against production. *)
let request_user_input_form_pin =
  let module R = Codex_bottom_pane_request_input in
  R.notes_placeholder_for ~has_options:true
    ~selected_option:false
  = "Select an option to add notes"
  && R.notes_placeholder_for ~has_options:true
       ~selected_option:true
     = "Add notes"
  && R.notes_placeholder_for ~has_options:false
       ~selected_option:false
     = "Type your answer (optional)"
  && R.other_option_label = "None of the above"
  && R.other_option_description
     = "Optionally, add details in notes (tab)"
  && R.request_min_composer_height = 3
  && R.request_submit ~is_last:false
     = `Advance_to_next_question
  && R.request_submit ~is_last:true = `Submit_all
  && R.request_typing_focus R.Focus_options = R.Focus_notes
  && R.submit_tip_label ~question_count:1
       ~is_last_question:true
     = "to submit answer"
  && R.submit_tip_label ~question_count:3
       ~is_last_question:false
     = "to submit answer"
  && R.submit_tip_label ~question_count:3
       ~is_last_question:true
     = "to submit all"

