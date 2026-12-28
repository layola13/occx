(* Bottom pane view-stack, modal and approval-delay checks: body transcription.
   Upstream:
   src/bottom_pane/mod.rs (59) at 52baeae
   (59 declarations), as ordered setup/act/check/snapshot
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

(* ---- src/bottom_pane/mod.rs ---- *)

(* src/bottom_pane/mod.rs:100 *)
let question_tests_module = "mod question_tests; mod questions; mod request_user_input; mod status_line; mod status_line_setup; mod status_line_style; mod status_surface_preview; mod title_setup; pub(crate) mod user_verification;"

(* src/bottom_pane/mod.rs:3099 *)
let test_pane () =
  scenario
    [ Act "test_pane_with_disable_paste_burst(app_event_tx, \
      /*disable_paste_burst*/ false)" ]

(* src/bottom_pane/mod.rs:3104 *)
let clipboard_image_undo_preserves_buffered_typing () =
  scenario
    [ Setup "let (tx, _) = unbounded_channel();";
      Setup "let mut pane = test_pane(AppEventSender::new(tx));";
      Act "pane.composer.handle_key_event(KeyCode::Char('a').into());";
      Act "pane.prepare_composer_clipboard_paste();";
      Act "pane.attach_images([PathBuf::from(\"first.png\"), \
      PathBuf::from(\"second.png\")]);";
      Check "assert_eq!(pane.composer.current_text(), \"a[Image #1][Image \
      #2]\");";
      Act "pane.composer.handle_key_event(KeyCode::F(7).into());";
      Check "assert_eq!(pane.composer.current_text(), \"a\");";
      Check "assert!(pane.composer.local_image_paths().is_empty());" ]

(* src/bottom_pane/mod.rs:3116 *)
let test_pane_with_disable_paste_burst () =
  scenario
    [ Act "BottomPane::new(BottomPaneParams { app_event_tx, frame_requester: \
      FrameRequester::test_dummy(), has_input_focus: true, \
      enhanced_keys_supported: false, placeholder_text: \"Ask Codex to do \
      anything\".to_string(), disable_paste_burst, animati ... }" ]

(* src/bottom_pane/mod.rs:3133 *)
let exec_request () =
  scenario
    [ Act "ApprovalRequest::Exec(ExecApprovalRequest { kind: \
      Default::default(), thread_id: codex_protocol::ThreadId::new(), \
      thread_label: None, id: \"1\".to_string(), environment_id: None, \
      command: vec![\"echo\".into(), \"ok\".into()], reason: None, ava ... \
      }" ]

(* src/bottom_pane/mod.rs:3152 *)
let flush_buffered_typing_in_background_and_covering_editors () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let mut pane = test_pane(tx.clone());";
      Act "for ch in \"main draft\".chars() { \
      pane.handle_key_event(KeyEvent::from(KeyCode::Char(ch))); }";
      Check "assert!(pane.composer.is_in_paste_burst());";
      Setup "let request = UserInputRequest { request_id: \
      codex_app_server_protocol::RequestId::String(\"call\".into()), \
      thread_id: codex_protocol::ThreadId::new(), is_blocking: true, \
      questions: vec![codex_app_server_protocol::ToolRequestUserInputQuest \
      ... }";
      Setup "let mut covering = RequestUserInputOverlay::new_with_keymap( \
      request, tx, /*has_input_focus*/ true, /*enhanced_keys_supported*/ \
      false, /*disable_paste_burst*/ false, RuntimeKeymap::defaults(), );";
      Act "for ch in \"modal\".chars() { \
      covering.handle_key_event(KeyEvent::from(KeyCode::Char(ch))); }";
      Check "assert!(covering.is_in_paste_burst());";
      Act "pane.push_view(Box::new(covering));";
      Act "std::thread::sleep(paste_burst::PasteBurst::recommended_active_flush_delay());";
      Check "assert!(pane.flush_paste_burst_if_due());";
      Check "assert!(!pane.is_in_paste_burst());";
      Check "assert_eq!(pane.composer_text(), \"main draft\");" ]

(* src/bottom_pane/mod.rs:3193 *)
let inline_banner_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let mut pane = test_pane(AppEventSender::new(tx));";
      Act "pane.set_inline_banner(Some(ActionableBanner { title: \"Choose \
      how to continue working\".to_string(), description: \"A long \
      description wraps to fit the available terminal width.\\n\" \
      .repeat(/*n*/ 8), actions: vec![ SelectionItem { name: \"Op ... }";
      Setup "let width = 44;";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, width, \
      pane.desired_height(width), );";
      Snapshot "assert_snapshot!( \"inline_banner_wrapped_and_truncated\", \
      render_snapshot(&pane, area) );";
      Check "assert!(!pane.is_normal_backtrack_mode());";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(pane.is_normal_backtrack_mode());" ]

(* src/bottom_pane/mod.rs:3229 *)
let escape_closes_shortcut_help_before_inline_banner () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let mut pane = test_pane(AppEventSender::new(tx));";
      Act "pane.set_inline_banner(Some(ActionableBanner { title: \"Continue \
      working\".into(), description: \"Keep this notice while dismissing \
      shortcut help\".into(), ..Default::default() }));";
      Setup "let width = 80;";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, width, \
      pane.desired_height(width), );";
      Setup "let _ = render_snapshot(&pane, area);";
      Check "assert_eq!(pane.inline_banner_lifecycle(), (true, false));";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Char('?'), \
      KeyModifiers::NONE));";
      Check "assert!(pane.shortcut_overlay_visible());";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(!pane.shortcut_overlay_visible());";
      Check "assert_eq!(pane.inline_banner_lifecycle(), (true, false));";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert_eq!(pane.inline_banner_lifecycle(), (true, true));" ]

(* src/bottom_pane/mod.rs:3258 *)
let backend_banner_snapshots_and_numbered_actions () =
  scenario
    [ Act "for (kind, action, label) in [ (\"personal_limit\", \
      \"view_usage\", \"View usage\"), (\"workspace_member_credits\", \
      \"notify_owner\", \"Notify owner\"), ] { let banner = \
      crate::backend_banners::BackendBanner::parse(&serde_json::json!({ \
      \"banner_type\" ... }" ]

(* src/bottom_pane/mod.rs:3311 *)
type dismissible_view = { dismissible_view_id : string; dismissible_view_dismiss_exec_id : string; dismissible_view_complete : bool }

let make_dismissible_view ~dismissible_view_id ~dismissible_view_dismiss_exec_id ~dismissible_view_complete =
  { dismissible_view_id; dismissible_view_dismiss_exec_id; dismissible_view_complete }

(* src/bottom_pane/mod.rs:3348 *)
let view_transition_key_guard_survives_an_intervening_modal () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut pane = test_pane(AppEventSender::new(tx_raw));";
      Setup "let activation_key = crate::key_hint::plain(KeyCode::F(11));";
      Act "pane.suppress_current_view_key_until_release( activation_key, \
      Instant::now(), ActivationKeySuppression::ViewTransition, );";
      Act "pane.push_view(Box::new(DismissibleView::default()));";
      Check "assert!(pane.consume_view_transition_key(activation_key, \
      KeyEventKind::Press));";
      Check "assert!(pane.consume_view_transition_key(activation_key, \
      KeyEventKind::Repeat));";
      Check "assert!(pane.consume_view_transition_key(activation_key, \
      KeyEventKind::Release));";
      Check "assert!(!pane.consume_view_transition_key(activation_key, \
      KeyEventKind::Press));";
      Act "pane.enhanced_keys_supported = true;";
      Act "pane.suppress_current_view_key_until_release( activation_key, \
      Instant::now(), ActivationKeySuppression::ViewTransition, );";
      Check "assert!(!pane.consume_view_transition_key(activation_key, \
      KeyEventKind::Press));" ]

(* src/bottom_pane/mod.rs:3376 *)
let transition_events_reach_a_view_covered_by_a_modal () =
  scenario
    [ Act "#[derive(Default)] struct CoveredEvents { press_seen: Cell<bool>, \
      release_seen: Cell<bool>, interrupted: Cell<bool>, }";
      Act "struct TrackingView(Rc<CoveredEvents>);";
      Act "impl Renderable for TrackingView { fn render(&self, _area: Rect, \
      _buf: &mut Buffer) {} fn desired_height(&self, _width: u16) -> u16 { 0 \
      } }";
      Act "impl BottomPaneView for TrackingView { fn \
      observe_key_event_while_covered( &mut self, _key_event: KeyEvent, \
      _activation_key: KeyBinding, ) { self.0.press_seen.set(true); } fn \
      handle_key_release(&mut self, _key_event: KeyEvent) { self.0.r ... }";
      Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut pane = test_pane(AppEventSender::new(tx_raw));";
      Setup "let events = Rc::new(CoveredEvents::default());";
      Act "pane.push_view(Box::new(TrackingView(events.clone())));";
      Act "pane.push_view(Box::new(DismissibleView::default()));";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Act "pane.handle_key_event(KeyEvent::new_with_kind( KeyCode::Enter, \
      KeyModifiers::NONE, KeyEventKind::Release, ));";
      Act "pane.handle_paste(\"pasted\".to_string());";
      Check "assert!(events.press_seen.get());";
      Check "assert!(events.release_seen.get());";
      Check "assert!(events.interrupted.get());" ]

(* src/bottom_pane/mod.rs:3378 *)
type covered_events = { covered_events_press_seen : bool; covered_events_release_seen : bool; covered_events_interrupted : bool }

let make_covered_events ~covered_events_press_seen ~covered_events_release_seen ~covered_events_interrupted =
  { covered_events_press_seen; covered_events_release_seen; covered_events_interrupted }

(* src/bottom_pane/mod.rs:3384 *)
type tracking_view = { tracking_view_render : bool; tracking_view_desired_height : bool }

let make_tracking_view ~tracking_view_render ~tracking_view_desired_height =
  { tracking_view_render; tracking_view_desired_height }

(* src/bottom_pane/mod.rs:3395 *)
let observe_key_event_while_covered () =
  scenario
    [ Act "self.0.press_seen.set(true);" ]

(* src/bottom_pane/mod.rs:3403 *)
let handle_key_release () =
  scenario
    [ Act "self.0.release_seen.set(true);" ]

(* src/bottom_pane/mod.rs:3407 *)
let interrupt_config_editor_transition () =
  scenario
    [ Act "self.0.interrupted.set(true);" ]

(* src/bottom_pane/mod.rs:3432 *)
type completing_view = { completing_view_id : string; completing_view_complete : bool }

let make_completing_view ~completing_view_id ~completing_view_complete =
  { completing_view_id; completing_view_complete }

(* src/bottom_pane/mod.rs:3462 *)
let ctrl_c_on_modal_consumes_without_showing_quit_hint () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let features = Features::with_defaults();";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.push_approval_request(exec_request(), &features);";
      Check "assert_eq!( pane.program_status_blocked_kind(), \
      Some(ProgramStatusKind::Permission) );";
      Check "assert_eq!(CancellationEvent::Handled, pane.on_ctrl_c());";
      Check "assert_eq!(pane.program_status_blocked_kind(), None);";
      Check "assert!(!pane.quit_shortcut_hint_visible());";
      Check "assert_eq!(CancellationEvent::NotHandled, pane.on_ctrl_c());" ]

(* src/bottom_pane/mod.rs:3489 *)
let ctrl_c_cancels_history_search_without_clearing_draft_or_showing_quit_hint () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.insert_str(\"draft\");";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Check "assert!(pane.composer.popup_active());";
      Check "assert_eq!(CancellationEvent::Handled, pane.on_ctrl_c());";
      Check "assert_eq!(pane.composer_text(), \"draft\");";
      Check "assert!(!pane.composer.popup_active());";
      Check "assert!(!pane.quit_shortcut_hint_visible());";
      Act "pane.insert_str(\" one two\");";
      Act "pane.composer.set_vim_enabled(/*enabled*/ true);";
      Act "for ch in \"02/foo\".chars() { \
      pane.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NONE)); }";
      Check "assert_eq!(CancellationEvent::Handled, pane.on_ctrl_c());";
      Check "assert_eq!(pane.composer_text(), \"draft one two\");";
      Check "assert!(!pane.composer.popup_active());";
      Act "for ch in \"dw\".chars() { \
      pane.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NONE)); }";
      Check "assert_eq!(pane.composer_text(), \"one two\");" ]

(* src/bottom_pane/mod.rs:3529 *)
let overlay_not_shown_above_approval_modal () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let features = Features::with_defaults();";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.push_approval_request(exec_request(), &features);";
      Setup "let area = Rect::new(0, 0, 60, 6);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "pane.render(area, &mut buf);";
      Setup "let mut r0 = String::new();";
      Act "for x in 0..area.width { r0.push(buf[(x, \
      0)].symbol().chars().next().unwrap_or(' ')); }";
      Check "assert!( !r0.contains(\"Working\"), \"overlay should not render \
      above modal\" );" ]

(* src/bottom_pane/mod.rs:3564 *)
let approval_request_shows_immediately_without_recent_typing () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let features = Features::with_defaults();";
      Setup "let mut pane = test_pane(tx);";
      Act "pane.push_approval_request(exec_request(), &features);";
      Check "assert_eq!(pane.view_stack.len(), 1);";
      Check "assert!(pane.delayed_approval_requests.is_empty());" ]

(* src/bottom_pane/mod.rs:3577 *)
let approval_request_is_delayed_after_recent_typing () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let features = Features::with_defaults();";
      Act "for source in [ \"composer\", \"warning open\", \"warning \
      navigation\", \"warning paste\", ] { let mut pane = \
      test_pane(tx.clone()); match source { \"warning open\" => \
      pane.show_warnings( Vec::new(), Default::default(), \
      /*daemon_restart_hint_at*/ ... }" ]

(* src/bottom_pane/mod.rs:3641 *)
let continued_typing_resets_delayed_approval_idle_deadline () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let features = Features::with_defaults();";
      Setup "let mut pane = test_pane(tx);";
      Setup "let first_activity = Instant::now();";
      Act "pane.last_composer_activity_at = Some(first_activity);";
      Act "pane.push_approval_request(exec_request(), &features);";
      Setup "let continued_activity = first_activity + \
      Duration::from_millis(/*millis*/ 750);";
      Act "pane.record_composer_activity_at(continued_activity);";
      Act "pane.pre_draw_tick_at(first_activity + \
      PROMPT_TYPING_IDLE_DELAY);";
      Check "assert!(pane.view_stack.is_empty());";
      Check "assert_eq!(pane.delayed_approval_requests.len(), 1);";
      Act "pane.pre_draw_tick_at(continued_activity + \
      PROMPT_TYPING_IDLE_DELAY);";
      Check "assert_eq!(pane.view_stack.len(), 1);";
      Check "assert!(pane.delayed_approval_requests.is_empty());" ]

(* src/bottom_pane/mod.rs:3663 *)
let typed_approval_shortcuts_during_delay_stay_in_composer () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let features = Features::with_defaults();";
      Setup "let mut pane = test_pane_with_disable_paste_burst(tx, \
      /*disable_paste_burst*/ true);";
      Act "pane.last_composer_activity_at = Some(Instant::now());";
      Act "pane.push_approval_request(exec_request(), &features);";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Char('y'), \
      KeyModifiers::NONE));";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Char('a'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(pane.composer_text(), \"ya\");";
      Check "assert!(pane.view_stack.is_empty());";
      Check "assert_eq!(pane.delayed_approval_requests.len(), 1);";
      Act "pane.handle_restricted_key( KeyEvent::new(KeyCode::Null, \
      KeyModifiers::NONE), RestrictedInputMode::Disconnected, );";
      Act "pane.pre_draw_tick_at(Instant::now() + \
      PROMPT_TYPING_IDLE_DELAY);";
      Act "pane.handle_paste(\" kept\".into());";
      Check "assert_eq!(pane.composer_text(), \"ya kept\");";
      Check "assert!(pane.view_stack.is_empty());";
      Act "while let Ok(event) = rx.try_recv() { assert!( !matches!(event, \
      AppEvent::SubmitThreadOp { .. }), \"delayed approval shortcut should \
      not submit an approval: {event:?}\" ); }" ]

(* src/bottom_pane/mod.rs:3694 *)
let delayed_approval_shortcut_works_after_idle_deadline () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let features = Features::with_defaults();";
      Setup "let mut pane = test_pane(tx);";
      Setup "let now = Instant::now();";
      Act "pane.last_composer_activity_at = Some(now);";
      Act "pane.push_approval_request(exec_request(), &features);";
      Act "pane.pre_draw_tick_at(now + PROMPT_TYPING_IDLE_DELAY);";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Char('y'), \
      KeyModifiers::NONE));";
      Setup "let mut approval_decision = None;";
      Act "while let Ok(event) = rx.try_recv() { if let \
      AppEvent::SubmitThreadOp { op: Op::ExecApproval { decision, .. }, .. } \
      = event { approval_decision = Some(decision); } }";
      Check "assert_eq!( approval_decision, \
      Some(CommandExecutionApprovalDecision::Accept) );" ]

(* src/bottom_pane/mod.rs:3723 *)
let dismiss_app_server_request_prunes_delayed_approval () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let features = Features::with_defaults();";
      Setup "let mut pane = test_pane(tx);";
      Setup "let now = Instant::now();";
      Act "pane.last_composer_activity_at = Some(now);";
      Setup "let request = exec_request();";
      Setup "let thread_id = request.thread_id();";
      Act "pane.push_approval_request(request, &features);";
      Check "assert_eq!( pane.program_status_blocked_kind(), \
      Some(ProgramStatusKind::Permission) );";
      Check "assert!( \
      pane.dismiss_app_server_request(&ResolvedAppServerRequest::ExecApproval \
      { thread_id: thread_id.to_string(), id: \"1\".to_string(), }) );";
      Check "assert!(pane.delayed_approval_requests.is_empty());";
      Check "assert_eq!(pane.program_status_blocked_kind(), None);";
      Act "pane.pre_draw_tick_at(now + PROMPT_TYPING_IDLE_DELAY);";
      Check "assert!(pane.view_stack.is_empty());" ]

(* src/bottom_pane/mod.rs:3752 *)
let dismiss_app_server_request_removes_matching_buried_view () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = test_pane(tx);";
      Act "pane.push_view(Box::new(DismissibleView { id: Some(\"buried\"), \
      dismiss_exec_id: Some(\"request-1\"), complete: false, }));";
      Act "pane.push_view(Box::new(DismissibleView { id: Some(\"top\"), \
      dismiss_exec_id: None, complete: false, }));";
      Check "assert!( \
      pane.dismiss_app_server_request(&ResolvedAppServerRequest::ExecApproval \
      { thread_id: \"thread-1\".to_string(), id: \"request-1\".to_string(), \
      }) );";
      Check "assert_eq!(pane.view_stack.len(), 1);";
      Check "assert_eq!( pane.view_stack.last().and_then(|view| \
      view.view_id()), Some(\"top\") );" ]

(* src/bottom_pane/mod.rs:3782 *)
let cancel_vim_count_targets_the_focused_prompt () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut pane = test_pane(AppEventSender::new(tx));";
      Act "pane.set_vim_enabled(/*enabled*/ true);";
      Act "pane.composer .set_text_content(\"one two three\".to_owned(), \
      Vec::new(), Vec::new());";
      Act "for code in [KeyCode::Esc, KeyCode::Char('0'), \
      KeyCode::Char('2')] { pane.handle_key_event(code.into()); }";
      Setup "let submitted = \
      Arc::new(std::sync::Mutex::new(String::new()));";
      Setup "let result = submitted.clone();";
      Act "pane.show_text_prompt(custom_prompt_view::CustomPromptView::new( \
      \"Rename\".to_owned(), \"Name\".to_owned(), \"one two \
      three\".to_owned(), /*context_label*/ None, Box::new(move |text| \
      *result.lock().unwrap() = text), ));";
      Act "for code in [KeyCode::Esc, KeyCode::Char('0'), \
      KeyCode::Char('2')] { pane.handle_key_event(code.into()); }";
      Act "pane.cancel_vim_count();";
      Act "for code in [KeyCode::Char('d'), KeyCode::Char('w'), \
      KeyCode::Enter] { pane.handle_key_event(code.into()); }";
      Check "assert_eq!(*submitted.lock().unwrap(), \"two three\");";
      Act "for ch in ['d', 'w'] { \
      pane.handle_key_event(KeyCode::Char(ch).into()); }";
      Check "assert_eq!(pane.composer.current_text(), \"three\");";
      Act "pane.handle_key_event(KeyCode::Char('2').into());";
      Act "pane.key_chord_pending = true;";
      Act "pane.show_text_prompt(custom_prompt_view::CustomPromptView::new( \
      \"Rename\".to_owned(), \"Name\".to_owned(), String::new(), \
      /*context_label*/ None, Box::new(|_| {}), ));";
      Setup "let _ = \
      pane.composer.handle_key_event(KeyCode::Char('x').into());";
      Check "assert_eq!(pane.composer.current_text(), \"hree\");" ]

(* src/bottom_pane/mod.rs:3827 *)
let apply_text_suggestion_updates_matching_prompt_beneath_an_overlay () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = test_pane(tx);";
      Setup "let request_id = uuid::Uuid::new_v4();";
      Setup "let prompt = custom_prompt_view::CustomPromptView::new( \
      \"Rename thread\".to_string(), \"Type a name\".to_string(), \
      /*initial_text*/ String::new(), /*context_label*/ None, Box::new(|_| \
      {}), ) .with_text_suggestion(request_id, \"Loading\".to_st ... }";
      Act "pane.show_text_prompt(prompt);";
      Act "pane.push_view(Box::new(CompletingView { id: Some(\"overlay\"), \
      complete: false, }));";
      Check "assert!(pane.apply_text_suggestion(request_id, Some(\"Fix login \
      timeout\")));";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Setup "let rendered = render_snapshot( &pane, Rect::new( /*x*/ 0, \
      /*y*/ 0, /*width*/ 80, /*height*/ 8, ), );";
      Check "assert!(rendered.contains(\"Fix login timeout\"));";
      Check "assert!(rendered.contains(\"Ready\"));";
      Check "assert!(!rendered.contains(\"Loading\"));" ]

(* src/bottom_pane/mod.rs:3862 *)
let dismiss_app_server_request_returns_false_when_no_view_matches () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = test_pane(tx);";
      Act "pane.push_view(Box::new(DismissibleView { id: Some(\"first\"), \
      dismiss_exec_id: Some(\"other-request\"), complete: false, }));";
      Act "pane.push_view(Box::new(DismissibleView { id: Some(\"second\"), \
      dismiss_exec_id: None, complete: false, }));";
      Check "assert!( \
      !pane.dismiss_app_server_request(&ResolvedAppServerRequest::ExecApproval \
      { thread_id: \"thread-1\".to_string(), id: \"request-1\".to_string(), \
      }) );";
      Check "assert_eq!(pane.view_stack.len(), 2);";
      Check "assert_eq!( pane.view_stack.last().and_then(|view| \
      view.view_id()), Some(\"second\") );" ]

(* src/bottom_pane/mod.rs:3892 *)
let completing_top_view_preserves_underlying_view () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = test_pane(tx);";
      Act "pane.push_view(Box::new(DismissibleView { id: \
      Some(\"underlying\"), dismiss_exec_id: None, complete: false, }));";
      Act "pane.push_view(Box::new(CompletingView { id: Some(\"top\"), \
      complete: false, }));";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!(pane.view_stack.len(), 1);";
      Check "assert_eq!( pane.view_stack.last().and_then(|view| \
      view.view_id()), Some(\"underlying\") );" ]

(* src/bottom_pane/mod.rs:3917 *)
let composer_shown_after_denied_while_task_running () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let features = Features::with_defaults();";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_task_running(/*running*/ true);";
      Act "pane.push_approval_request(exec_request(), &features);";
      Setup "use crossterm::event::KeyCode;";
      Setup "use crossterm::event::KeyEvent;";
      Setup "use crossterm::event::KeyModifiers;";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Char('n'), \
      KeyModifiers::NONE));";
      Check "assert!( pane.view_stack.is_empty(), \"no active modal view \
      after denial\" );";
      Act "std::thread::sleep(Duration::from_millis(120));";
      Setup "let area = Rect::new(0, 0, 40, 6);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "pane.render(area, &mut buf);";
      Setup "let mut row0 = String::new();";
      Act "for x in 0..area.width { row0.push(buf[(x, \
      0)].symbol().chars().next().unwrap_or(' ')); }";
      Check "assert!( row0.contains(\"Working\"), \"expected Working header \
      after denial on row 0: {row0:?}\" );";
      Setup "let mut found_composer = false;";
      Act "for y in 1..area.height { let mut row = String::new(); for x in \
      0..area.width { row.push(buf[(x, \
      y)].symbol().chars().next().unwrap_or(' ')); } if row.contains(\"Ask \
      Codex\") { found_composer = true; break; } }";
      Check "assert!( found_composer, \"expected composer visible under \
      status line\" );" ]

(* src/bottom_pane/mod.rs:3986 *)
let status_indicator_visible_during_command_execution () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_task_running(/*running*/ true);";
      Setup "let area = Rect::new(0, 0, 40, 6);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "pane.render(area, &mut buf);";
      Setup "let bufs = snapshot_buffer(&buf);";
      Check "assert!(bufs.contains(\"• Working\"), \"expected Working \
      header\");";
      Act "pane.reset_status_timer(Duration::from_secs(/*secs*/ 42));";
      Act "pane.hide_status_indicator();";
      Act "pane.pause_status_timer_for_modal();";
      Setup "let paused = pane.status_timer.elapsed_at(Instant::now());";
      Act "pane.ensure_status_indicator();";
      Snapshot "assert_snapshot!( \"status_timer_survives_hidden_row\", \
      render_snapshot(&pane, area) );";
      Check "assert_eq!( pane.status_timer .elapsed_at(Instant::now() + \
      Duration::from_secs(/*secs*/ 10)), paused );";
      Act "pane.resume_status_timer_after_modal();";
      Check "assert!( pane.status_timer .elapsed_at(Instant::now() + \
      Duration::from_secs(/*secs*/ 10)) >= paused + \
      Duration::from_secs(/*secs*/ 10) );";
      Act "pane.set_task_running(/*running*/ false);";
      Act "pane.set_task_running(/*running*/ true);";
      Check "assert!(pane.status_timer.elapsed_at(Instant::now()) < \
      paused);" ]

(* src/bottom_pane/mod.rs:4038 *)
let turn_start_keeps_an_outstanding_approval_paused () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut pane = test_pane(AppEventSender::new(tx));";
      Act "pane.set_task_running(/*running*/ true);";
      Act "pane.push_approval_request(exec_request(), \
      &Features::default());";
      Act "pane.hide_status_indicator();";
      Act "pane.set_task_running(/*running*/ true);";
      Act "pane.reset_status_timer(Duration::ZERO);";
      Act "pane.ensure_status_indicator();";
      Setup "let later = Instant::now() + Duration::from_secs(/*secs*/ \
      120);";
      Check "assert_eq!(pane.status_timer.elapsed_at(later), \
      Duration::ZERO);";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(pane.no_modal_or_popup_active());";
      Check "assert!( pane.status_timer .elapsed_at(Instant::now() + \
      Duration::from_secs(/*secs*/ 10)) >= Duration::from_secs(/*secs*/ 10) \
      );" ]

(* src/bottom_pane/mod.rs:4061 *)
let status_and_composer_fill_height_without_bottom_padding () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_task_running(/*running*/ true);";
      Setup "let height = pane.desired_height(/*width*/ 30);";
      Check "assert!( height >= 3, \"expected at least 3 rows to render \
      spacer, status, and composer; got {height}\" );";
      Setup "let area = Rect::new(0, 0, 30, height);";
      Snapshot "assert_snapshot!( \
      \"status_and_composer_fill_height_without_bottom_padding\", \
      render_snapshot(&pane, area) );" ]

(* src/bottom_pane/mod.rs:4093 *)
let status_only_snapshot () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_task_running(/*running*/ true);";
      Setup "let width = 48;";
      Setup "let height = pane.desired_height(width);";
      Setup "let area = Rect::new(0, 0, width, height);";
      Snapshot "assert_snapshot!(\"status_only_snapshot\", \
      render_snapshot(&pane, area));" ]

(* src/bottom_pane/mod.rs:4117 *)
let unified_exec_summary_does_not_increase_height_when_status_visible () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_task_running(/*running*/ true);";
      Setup "let width = 120;";
      Setup "let before = pane.desired_height(width);";
      Act "pane.set_unified_exec_processes(vec![\"sleep 5\".to_string()]);";
      Setup "let after = pane.desired_height(width);";
      Check "assert_eq!(after, before);";
      Setup "let area = Rect::new(0, 0, width, after);";
      Setup "let rendered = render_snapshot(&pane, area);";
      Check "assert!(rendered.contains(\"background terminal running · /ps \
      to view\"));" ]

(* src/bottom_pane/mod.rs:4147 *)
let status_with_details_and_queued_messages_snapshot () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_task_running(/*running*/ true);";
      Act "pane.update_status( \"Working\".to_string(), Some(\"First detail \
      line\\nSecond detail line\".to_string()), \
      StatusDetailsCapitalization::CapitalizeFirst, \
      STATUS_DETAILS_DEFAULT_MAX_LINES, );";
      Act "pane.set_pending_input_preview( vec![\"Queued follow-up \
      question\".to_string()], Vec::new(), Vec::new(), );";
      Setup "let width = 48;";
      Setup "let height = pane.desired_height(width);";
      Setup "let area = Rect::new(0, 0, width, height);";
      Snapshot "assert_snapshot!( \
      \"status_with_details_and_queued_messages_snapshot\", \
      render_snapshot(&pane, area) );" ]

(* src/bottom_pane/mod.rs:4185 *)
let queued_messages_visible_when_status_hidden_snapshot () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_task_running(/*running*/ true);";
      Act "pane.set_pending_input_preview( vec![\"Queued follow-up \
      question\".to_string()], Vec::new(), Vec::new(), );";
      Act "pane.hide_status_indicator();";
      Setup "let width = 48;";
      Setup "let height = pane.desired_height(width);";
      Setup "let area = Rect::new(0, 0, width, height);";
      Snapshot "assert_snapshot!( \
      \"queued_messages_visible_when_status_hidden_snapshot\", \
      render_snapshot(&pane, area) );" ]

(* src/bottom_pane/mod.rs:4218 *)
let status_and_queued_messages_snapshot () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_task_running(/*running*/ true);";
      Act "pane.set_pending_input_preview( vec![\"Queued follow-up \
      question\".to_string()], Vec::new(), Vec::new(), );";
      Setup "let width = 48;";
      Setup "let height = pane.desired_height(width);";
      Setup "let area = Rect::new(0, 0, width, height);";
      Snapshot "assert_snapshot!( \"status_and_queued_messages_snapshot\", \
      render_snapshot(&pane, area) );" ]

(* src/bottom_pane/mod.rs:4250 *)
let remote_images_render_above_composer_text () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_remote_image_urls(vec![ Arc::from(\"https: \
      Arc::from(\"data:image/png;base64,aGVsbG8=\"), ]);";
      Check "assert_eq!(pane.composer_text(), \"\");";
      Setup "let width = 48;";
      Setup "let height = pane.desired_height(width);";
      Setup "let area = Rect::new(0, 0, width, height);";
      Setup "let snapshot = render_snapshot(&pane, area);";
      Check "assert!(snapshot.contains(\"[Image #1]\"));";
      Check "assert!(snapshot.contains(\"[Image #2]\"));" ]

(* src/bottom_pane/mod.rs:4280 *)
let drain_pending_submission_state_clears_remote_image_urls () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_remote_image_urls(vec![Arc::from(\"https:";
      Check "assert_eq!(pane.remote_image_urls().len(), 1);";
      Act "pane.drain_pending_submission_state();";
      Check "assert!(pane.remote_image_urls().is_empty());" ]

(* src/bottom_pane/mod.rs:4304 *)
let esc_with_skill_popup_does_not_interrupt_task () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_task_running(/*running*/ true);";
      Act "pane.insert_str(\"$\");";
      Check "assert!( pane.composer.popup_active(), \"expected skill popup \
      after typing `$`\" );";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Act "while let Ok(ev) = rx.try_recv() { assert!( !matches!(ev, \
      AppEvent::CodexOp(Op::Interrupt)), \"expected Esc to not send \
      Op::Interrupt when dismissing skill popup\" ); }";
      Check "assert!( !pane.composer.popup_active(), \"expected Esc to \
      dismiss skill popup\" );" ]

(* src/bottom_pane/mod.rs:4353 *)
let esc_dismisses_slash_command_popup_without_interrupting_task () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_task_running(/*running*/ true);";
      Act "pane.insert_str(\"/rev\");";
      Check "assert!( pane.composer.popup_active(), \"expected command popup \
      after typing `/rev`\" );";
      Setup "let overlay = \
      pane.as_renderable_with_options(ComposerRenderOptions { \
      command_popup_placement: CommandPopupPlacement::Overlay, \
      ..Default::default() });";
      Setup "let inline = pane.as_renderable();";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 60, \
      inline.desired_height(/*width*/ 60), );";
      Setup "let mut expected = Buffer::empty(area);";
      Setup "let mut actual = Buffer::empty(area);";
      Act "inline.render(area, &mut expected);";
      Act "overlay.render(area, &mut actual);";
      Check "assert_eq!(overlay.desired_height(/*width*/ 60), area.height);";
      Check "assert_eq!(actual, expected);";
      Check "assert_eq!(overlay.cursor_pos(area), inline.cursor_pos(area));";
      Act "drop((overlay, inline));";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Act "while let Ok(ev) = rx.try_recv() { assert!( !matches!(ev, \
      AppEvent::CodexOp(Op::Interrupt)), \"expected Esc to not send \
      Op::Interrupt while command popup is active\" ); }";
      Check "assert!(!pane.composer.popup_active());";
      Check "assert_eq!(pane.composer_text(), \"/rev\");";
      Setup "let width = 60;";
      Setup "let area = Rect::new(0, 0, width, pane.desired_height(width));";
      Snapshot "assert_snapshot!( \"slash_command_popup_dismissed\", \
      render_snapshot(&pane, area) );";
      Act "pane.insert_str(\"i\");";
      Check "assert!(pane.composer.popup_active());" ]

(* src/bottom_pane/mod.rs:4422 *)
let esc_with_agent_command_without_popup_does_not_interrupt_task () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_task_running(/*running*/ true);";
      Act "pane.insert_str(\"/subagents \");";
      Check "assert!( !pane.composer.popup_active(), \"expected command \
      popup to be hidden after entering `/subagents `\" );";
      Setup "let frame = render_snapshot(&pane, Rect::new(0, 0, 80, 8));";
      Check "assert!( frame.contains(\"Working\") && !frame.contains(\"esc \
      to interrupt\"), \"{frame}\" );";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Act "while let Ok(ev) = rx.try_recv() { assert!( !matches!(ev, \
      AppEvent::CodexOp(Op::Interrupt)), \"expected Esc to not send \
      Op::Interrupt while typing `/subagents`\" ); }";
      Check "assert_eq!(pane.composer_text(), \"/subagents \");" ]

(* src/bottom_pane/mod.rs:4464 *)
let esc_release_after_dismissing_agent_picker_does_not_interrupt_task () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_task_running(/*running*/ true);";
      Act "pane.show_selection_view(SelectionViewParams { title: \
      Some(\"Agents\".to_string()), items: vec![SelectionItem { name: \
      \"Main\".to_string(), ..Default::default() }], ..Default::default() \
      });";
      Act "pane.handle_key_event(KeyEvent::new_with_kind( KeyCode::Esc, \
      KeyModifiers::NONE, KeyEventKind::Press, ));";
      Act "pane.handle_key_event(KeyEvent::new_with_kind( KeyCode::Esc, \
      KeyModifiers::NONE, KeyEventKind::Release, ));";
      Act "while let Ok(ev) = rx.try_recv() { assert!( !matches!(ev, \
      AppEvent::CodexOp(Op::Interrupt)), \"expected Esc release after \
      dismissing agent picker to not interrupt\" ); }";
      Check "assert!( pane.no_modal_or_popup_active(), \"expected Esc press \
      to dismiss the agent picker\" );" ]

(* src/bottom_pane/mod.rs:4513 *)
let esc_interrupts_running_task_when_no_popup () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_task_running(/*running*/ true);";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!( matches!(rx.try_recv(), \
      Ok(AppEvent::CodexOp(Op::Interrupt))), \"expected Esc to send \
      Op::Interrupt while a task is running\" );";
      Act "pane.hide_status_indicator();";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(matches!( rx.try_recv(), \
      Ok(AppEvent::CodexOp(Op::Interrupt)) ));" ]

(* src/bottom_pane/mod.rs:4546 *)
let narrow_status_keeps_the_complete_vim_interrupt_hint () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let mut pane = test_pane(AppEventSender::new(tx));";
      Act "pane.set_task_running(/*running*/ true);";
      Act "pane.set_vim_enabled(/*enabled*/ true);";
      Act "pane.handle_key_event(KeyCode::Insert.into());";
      Setup "let mut rows = Vec::new();";
      Act "for (label, context) in [ (\"Working\", None), (\"Checking the \
      repository\", Some(\"1 background terminal\")), (\"日本語の長い見出し\", None), \
      ] { pane.status_widget_mut() .unwrap() \
      .update_inline_message(context.map(str::to_string)); \
      pane.update_status( ... }";
      Snapshot "assert_snapshot!(\"narrow_vim_status_interrupt_hint\", \
      rows.join(\"\\n\"));" ]

(* src/bottom_pane/mod.rs:4576 *)
let clipped_steer_preview_keeps_the_status_interrupt_hint () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let mut pane = test_pane(AppEventSender::new(tx));";
      Act "pane.set_task_running(/*running*/ true);";
      Act "pane.set_pending_input_preview(Vec::new(), vec![\"Go \
      ahead\".into()], Vec::new());";
      Act "pane.status_timer.pause_at(Instant::now());";
      Act "pane.status_timer.reset(Duration::ZERO);";
      Setup "let width = 36;";
      Setup "let full = pane.desired_height(width);";
      Setup "let status_only = pane.composer.desired_height(width) + 1;";
      Setup "let short = status_only + 2;";
      Act "for height in [short, full, status_only, full, short] { let frame \
      = render_snapshot(&pane, Rect::new(0, 0, width, height)); assert_eq!( \
      frame.contains(\"Messages to be submitted\"), height != status_only, \
      \"{frame}\" ); let status = frame.li ... }";
      Setup "let clipped = render_snapshot(&pane, Rect::new(0, 0, width, \
      short));";
      Snapshot "assert_snapshot!( \"clipped_steer_preview\", clipped \
      .lines() .map(str::trim_end) .collect::<Vec<_>>() .join(\"\\n\") );" ]

(* src/bottom_pane/mod.rs:4618 *)
let remapped_interrupt_turn_uses_configured_key_including_agent_drafts () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = test_pane(tx);";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "keymap.chat.interrupt_turn = \
      vec![crate::key_hint::plain(KeyCode::F(12))];";
      Act "pane.set_keymap_bindings(&keymap);";
      Act "pane.set_task_running(/*running*/ true);";
      Act "pane.insert_str(\"/subagents \");";
      Setup "let frame = render_snapshot(&pane, Rect::new(0, 0, 80, 8));";
      Check "assert!(frame.contains(\"f12 to interrupt\"), \"{frame}\");";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!( rx.try_recv().is_err(), \"expected Esc to remain local \
      after remapping interruption\" );";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::F(12), \
      KeyModifiers::NONE));";
      Check "assert!( matches!(rx.try_recv(), \
      Ok(AppEvent::CodexOp(Op::Interrupt))), \"expected configured key to \
      interrupt while `/subagents` is being edited\" );";
      Act "pane.hide_status_indicator();";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::F(12), \
      KeyModifiers::NONE));";
      Check "assert!(matches!( rx.try_recv(), \
      Ok(AppEvent::CodexOp(Op::Interrupt)) ));" ]

(* src/bottom_pane/mod.rs:4651 *)
let selection_view_esc_respects_remapped_list_cancel () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = test_pane(tx);";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "keymap.list.cancel = \
      vec![crate::key_hint::plain(KeyCode::Char('q'))];";
      Act "pane.set_keymap_bindings(&keymap);";
      Act "pane.show_selection_view(SelectionViewParams { title: \
      Some(\"Agents\".to_string()), items: vec![SelectionItem { name: \
      \"Main\".to_string(), ..Default::default() }], on_cancel: \
      Some(Box::new(|tx: &_| { tx.send(AppEvent::OpenApprovalsPopup); } ... \
      }";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(pane.active_view().is_some());";
      Check "assert!(rx.try_recv().is_err());";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Char('q'), \
      KeyModifiers::NONE));";
      Check "assert!(pane.no_modal_or_popup_active());";
      Check "assert!(matches!(rx.try_recv(), \
      Ok(AppEvent::OpenApprovalsPopup)));" ]

(* src/bottom_pane/mod.rs:4682 *)
let esc_routes_to_handle_key_event_when_requested () =
  scenario
    [ Act "#[derive(Default)] struct EscRoutingView { on_ctrl_c_calls: \
      Rc<Cell<usize>>, handle_calls: Rc<Cell<usize>>, }";
      Act "impl Renderable for EscRoutingView { fn render(&self, _area: \
      Rect, _buf: &mut Buffer) {} fn desired_height(&self, _width: u16) -> \
      u16 { 0 } }";
      Act "impl BottomPaneView for EscRoutingView { fn handle_key_event(&mut \
      self, _key_event: KeyEvent) { self.handle_calls \
      .set(self.handle_calls.get().saturating_add(1)); } fn on_ctrl_c(&mut \
      self) -> CancellationEvent { self.on_ctrl_c_calls .set ... }";
      Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Setup "let on_ctrl_c_calls = Rc::new(Cell::new(0));";
      Setup "let handle_calls = Rc::new(Cell::new(0));";
      Act "pane.push_view(Box::new(EscRoutingView { on_ctrl_c_calls: \
      Rc::clone(&on_ctrl_c_calls), handle_calls: Rc::clone(&handle_calls), \
      }));";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert_eq!(on_ctrl_c_calls.get(), 0);";
      Check "assert_eq!(handle_calls.get(), 1);" ]

(* src/bottom_pane/mod.rs:4684 *)
type esc_routing_view = { esc_routing_view_on_ctrl_c_calls : int; esc_routing_view_handle_calls : int }

let make_esc_routing_view ~esc_routing_view_on_ctrl_c_calls ~esc_routing_view_handle_calls =
  { esc_routing_view_on_ctrl_c_calls; esc_routing_view_handle_calls }

(* src/bottom_pane/mod.rs:4742 *)
let release_events_are_ignored_for_active_view () =
  scenario
    [ Act "#[derive(Default)] struct CountingView { handle_calls: \
      Rc<Cell<usize>>, }";
      Act "impl Renderable for CountingView { fn render(&self, _area: Rect, \
      _buf: &mut Buffer) {} fn desired_height(&self, _width: u16) -> u16 { 0 \
      } }";
      Act "impl BottomPaneView for CountingView { fn handle_key_event(&mut \
      self, _key_event: KeyEvent) { self.handle_calls \
      .set(self.handle_calls.get().saturating_add(1)); } }";
      Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Setup "let handle_calls = Rc::new(Cell::new(0));";
      Act "pane.push_view(Box::new(CountingView { handle_calls: \
      Rc::clone(&handle_calls), }));";
      Act "pane.handle_key_event(KeyEvent::new_with_kind( KeyCode::Down, \
      KeyModifiers::NONE, KeyEventKind::Press, ));";
      Act "pane.handle_key_event(KeyEvent::new_with_kind( KeyCode::Down, \
      KeyModifiers::NONE, KeyEventKind::Release, ));";
      Check "assert_eq!(handle_calls.get(), 1);" ]

(* src/bottom_pane/mod.rs:4744 *)
type counting_view = { counting_view_handle_calls : int }

let make_counting_view ~counting_view_handle_calls =
  { counting_view_handle_calls }

(* src/bottom_pane/mod.rs:4797 *)
let paste_completion_clears_stacked_views_and_restores_composer_input () =
  scenario
    [ Act "#[derive(Default)] struct BlockingView { handle_calls: \
      Rc<Cell<usize>>, }";
      Act "impl Renderable for BlockingView { fn render(&self, _area: Rect, \
      _buf: &mut Buffer) {} fn desired_height(&self, _width: u16) -> u16 { 0 \
      } }";
      Act "impl BottomPaneView for BlockingView { fn handle_key_event(&mut \
      self, _key_event: KeyEvent) { self.handle_calls \
      .set(self.handle_calls.get().saturating_add(1)); } }";
      Act "#[derive(Default)] struct PasteCompletesView { complete: bool, }";
      Act "impl Renderable for PasteCompletesView { fn render(&self, _area: \
      Rect, _buf: &mut Buffer) {} fn desired_height(&self, _width: u16) -> \
      u16 { 0 } }";
      Act "impl BottomPaneView for PasteCompletesView { fn handle_paste(&mut \
      self, _pasted: String) -> bool { self.complete = true; true } fn \
      is_complete(&self) -> bool { self.complete } }";
      Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut pane = BottomPane::new(BottomPaneParams { app_event_tx: \
      tx, frame_requester: FrameRequester::test_dummy(), has_input_focus: \
      true, enhanced_keys_supported: false, placeholder_text: \"Ask Codex to \
      do anything\".to_string(), disable_p ... }";
      Act "pane.set_composer_input_enabled(/*enabled*/ false, \
      /*placeholder*/ None);";
      Setup "let lower_view_handle_calls = Rc::new(Cell::new(0));";
      Act "pane.push_view(Box::new(BlockingView { handle_calls: \
      Rc::clone(&lower_view_handle_calls), }));";
      Act "pane.push_view(Box::new(PasteCompletesView::default()));";
      Check "assert!(!pane.handle_paste(String::new()));";
      Check "assert!( pane.view_stack.is_empty(), \"paste completion should \
      tear down the active modal flow\" );";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Down, \
      KeyModifiers::NONE));";
      Setup "let area = Rect::new(0, 0, 40, pane.desired_height(/*width*/ \
      40).max(2));";
      Check "assert!(pane.cursor_pos(area).is_some());";
      Check "assert_eq!(lower_view_handle_calls.get(), 0);" ]

(* src/bottom_pane/mod.rs:4799 *)
type blocking_view = { blocking_view_handle_calls : int }

let make_blocking_view ~blocking_view_handle_calls =
  { blocking_view_handle_calls }

(* src/bottom_pane/mod.rs:4819 *)
type paste_completes_view = { paste_completes_view_complete : bool }

let make_paste_completes_view ~paste_completes_view_complete =
  { paste_completes_view_complete }

let all_scenarios =
  [ test_pane ();
    clipboard_image_undo_preserves_buffered_typing ();
    test_pane_with_disable_paste_burst ();
    exec_request ();
    flush_buffered_typing_in_background_and_covering_editors ();
    inline_banner_snapshot ();
    escape_closes_shortcut_help_before_inline_banner ();
    backend_banner_snapshots_and_numbered_actions ();
    view_transition_key_guard_survives_an_intervening_modal ();
    transition_events_reach_a_view_covered_by_a_modal ();
    observe_key_event_while_covered ();
    handle_key_release ();
    interrupt_config_editor_transition ();
    ctrl_c_on_modal_consumes_without_showing_quit_hint ();
    ctrl_c_cancels_history_search_without_clearing_draft_or_showing_quit_hint ();
    overlay_not_shown_above_approval_modal ();
    approval_request_shows_immediately_without_recent_typing ();
    approval_request_is_delayed_after_recent_typing ();
    continued_typing_resets_delayed_approval_idle_deadline ();
    typed_approval_shortcuts_during_delay_stay_in_composer ();
    delayed_approval_shortcut_works_after_idle_deadline ();
    dismiss_app_server_request_prunes_delayed_approval ();
    dismiss_app_server_request_removes_matching_buried_view ();
    cancel_vim_count_targets_the_focused_prompt ();
    apply_text_suggestion_updates_matching_prompt_beneath_an_overlay ();
    dismiss_app_server_request_returns_false_when_no_view_matches ();
    completing_top_view_preserves_underlying_view ();
    composer_shown_after_denied_while_task_running ();
    status_indicator_visible_during_command_execution ();
    turn_start_keeps_an_outstanding_approval_paused ();
    status_and_composer_fill_height_without_bottom_padding ();
    status_only_snapshot ();
    unified_exec_summary_does_not_increase_height_when_status_visible ();
    status_with_details_and_queued_messages_snapshot ();
    queued_messages_visible_when_status_hidden_snapshot ();
    status_and_queued_messages_snapshot ();
    remote_images_render_above_composer_text ();
    drain_pending_submission_state_clears_remote_image_urls ();
    esc_with_skill_popup_does_not_interrupt_task ();
    esc_dismisses_slash_command_popup_without_interrupting_task ();
    esc_with_agent_command_without_popup_does_not_interrupt_task ();
    esc_release_after_dismissing_agent_picker_does_not_interrupt_task ();
    esc_interrupts_running_task_when_no_popup ();
    narrow_status_keeps_the_complete_vim_interrupt_hint ();
    clipped_steer_preview_keeps_the_status_interrupt_hint ();
    remapped_interrupt_turn_uses_configured_key_including_agent_drafts ();
    selection_view_esc_respects_remapped_list_cancel ();
    esc_routes_to_handle_key_event_when_requested ();
    release_events_are_ignored_for_active_view ();
    paste_completion_clears_stacked_views_and_restores_composer_input () ]

(* ---- executable semantic pins ---- *)
let bottom_pane_stack_pin =
  List.length all_scenarios = 50
  && question_tests_module
     = "mod question_tests; mod questions; mod request_user_input; mod status_line; mod status_line_setup; mod status_line_style; mod status_surface_preview; mod title_setup; pub(crate) mod user_verification;"
  && (make_dismissible_view ~dismissible_view_id:"a" ~dismissible_view_dismiss_exec_id:"b" ~dismissible_view_complete:false)
       .dismissible_view_id
     = "a"
  && (make_covered_events ~covered_events_press_seen:true ~covered_events_release_seen:false
        ~covered_events_interrupted:false)
       .covered_events_press_seen
  && (make_esc_routing_view ~esc_routing_view_on_ctrl_c_calls:1 ~esc_routing_view_handle_calls:2)
       .esc_routing_view_on_ctrl_c_calls
     = 1
