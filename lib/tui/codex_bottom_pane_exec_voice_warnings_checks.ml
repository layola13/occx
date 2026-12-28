(* Bottom pane unified-exec footer, verification, voice and warnings checks: body transcription. Upstream:
   src/bottom_pane/unified_exec_footer.rs (3),
   src/bottom_pane/user_verification_tests.rs (11),
   src/bottom_pane/view_stack_tests.rs (2),
   src/bottom_pane/voice_strip_tests.rs (5),
   src/bottom_pane/warnings_view_tests.rs (6) at 52baeae
   (27 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   unified-exec footer, user verification prompts, view-stack
   presentation, voice strip and warnings view.
   Inputs, keys, widths, snapshot names and asserted
   text/styles follow upstream.
   ococ overlap: mini/tui_input/tui_dialog shapes
   registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/bottom_pane/unified_exec_footer.rs ---- *)

(* src/bottom_pane/unified_exec_footer.rs:91 *)
let desired_height_empty () =
  scenario
    [ Setup "let footer = UnifiedExecFooter::new();";
      Check "assert_eq!(footer.desired_height(/*width*/ 40), 0);" ]

(* src/bottom_pane/unified_exec_footer.rs:97 *)
let render_more_sessions () =
  scenario
    [ Setup "let mut footer = UnifiedExecFooter::new();";
      Act "footer.set_processes(vec![\"rg \\\"foo\\\" src\".to_string()]);";
      Setup "let width = 50;";
      Setup "let height = footer.desired_height(width);";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));";
      Act "footer.render(Rect::new(0, 0, width, height), &mut buf);";
      Snapshot "assert_snapshot!(\"render_more_sessions\", \
       format!(\"{buf:?}\"));" ]

(* src/bottom_pane/unified_exec_footer.rs:108 *)
let render_many_sessions () =
  scenario
    [ Setup "let mut footer = UnifiedExecFooter::new();";
      Act "footer.set_processes((0..123).map(|idx| format!(\"cmd \
       {idx}\")).collect());";
      Setup "let width = 50;";
      Setup "let height = footer.desired_height(width);";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));";
      Act "footer.render(Rect::new(0, 0, width, height), &mut buf);";
      Snapshot "assert_snapshot!(\"render_many_sessions\", \
       format!(\"{buf:?}\"));" ]

(* ---- src/bottom_pane/user_verification_tests.rs ---- *)

(* src/bottom_pane/user_verification_tests.rs:8 *)
let render_view_lines () =
  scenario
    [ Setup "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));";
      Act "view.render(Rect::new(0, 0, width, height), &mut buf);";
      Act "(0..buf.area.height) .map(|row| { (0..buf.area.width) .map(|col| \
       crate::terminal_hyperlinks::strip_osc8(buf[(col, row)].symbol())) \
       .collect::<String>() .trim..." ]

(* src/bottom_pane/user_verification_tests.rs:23 *)
let make_view () =
  scenario
    [ Act "make_view_for_request(UserVerificationRequest { environment_id: \
       None, title: \"Production deployment needs your \
       approval.\".to_string(), description: \"Approve..." ]

(* src/bottom_pane/user_verification_tests.rs:37 *)
let make_view_for_request () =
  scenario
    [ Setup "let (app_tx, _) = unbounded_channel();";
      Setup "let (decision_tx, decision_rx) = unbounded_channel();";
      Setup "let keymap = crate::keymap::RuntimeKeymap::defaults();";
      Setup "let view = UserVerificationView::new( request, \
       AppEventSender::new(app_tx), keymap.approval.clone(), \
       keymap.list.clone(), Box::new(move |decision| { let _ =...";
      Act "(view, decision_rx)" ]

(* src/bottom_pane/user_verification_tests.rs:59 *)
let prompt_snapshot () =
  scenario
    [ Setup "let (view, _app_rx) = make_view();";
      Snapshot "assert_snapshot!( \"user_verification_prompt\", \
       render_view_lines(&view, /*width*/ 80, \
       view.desired_height(/*width*/ 80)) );" ]

(* src/bottom_pane/user_verification_tests.rs:68 *)
let clipped_prompt_exposes_fullscreen_hint () =
  scenario
    [ Setup "let (view, _app_rx) = make_view();";
      Snapshot "assert_snapshot!( \"user_verification_narrow\", \
       render_view_lines(&view, /*width*/ 40, /*height*/ 8) );" ]

(* src/bottom_pane/user_verification_tests.rs:77 *)
let waiting_snapshot_and_duplicate_approval_suppression () =
  scenario
    [ Setup "let (mut view, mut app_rx) = make_view();";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Snapshot "assert_snapshot!( \"user_verification_waiting\", \
       render_view_lines(&view, /*width*/ 80, \
       view.desired_height(/*width*/ 80)) );";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_eq!( app_rx.try_recv().expect(\"approval\"), \
       UserVerificationDecision::Verify );";
      Check "assert!(app_rx.try_recv().is_err());";
      Check "assert!(!view.is_complete());" ]

(* src/bottom_pane/user_verification_tests.rs:94 *)
let cancellation_is_available_before_and_during_verification () =
  scenario
    [ Act "for state in [ UserVerificationState::Prompt, \
       UserVerificationState::Waiting, ] { ... }" ]

(* src/bottom_pane/user_verification_tests.rs:117 *)
let resolved_request_dismisses_the_matching_waiting_view () =
  scenario
    [ Setup "let (mut view, _app_rx) = make_view();";
      Act "view.state = UserVerificationState::Waiting;";
      Check "assert!( !view.dismiss_app_server_request(&ResolvedAppServerReq\
       uest::McpElicitation { server_name: \"other\".to_string(), \
       request_id: RequestId::Integer(12) }) );";
      Check "assert!( view.dismiss_app_server_request(&ResolvedAppServerRequ\
       est::McpElicitation { server_name: \"deployments\".to_string(), \
       request_id: RequestId::Integer(1...";
      Check "assert!(view.is_complete());" ]

(* src/bottom_pane/user_verification_tests.rs:136 *)
let full_screen_request_is_available_before_and_during_verification () =
  scenario
    [ Act "for state in [ UserVerificationState::Prompt, \
       UserVerificationState::Waiting, ] { ... }" ]

(* src/bottom_pane/user_verification_tests.rs:160 *)
let long_url_tokens_remain_visible_in_a_narrow_verification_prompt () =
  scenario
    [ Setup "let (mut view, _) = make_view_for_request(UserVerificationReque\
       st { environment_id: None, title: \"Approve \
       https://example.com/production/release/candidate?\"....";
      Snapshot "assert_snapshot!( \"user_verification_long_urls\", \
       render_view_lines(&view, /*width*/ 30, \
       view.desired_height(/*width*/ 30)) );";
      Setup "let urls = [ \"https://example.com/production/release/candidate\
       ?\", \"https://example.com/production/critical-release-candidate\", \
       ];";
      Act "for waiting in [false, true] { ... }" ]

(* src/bottom_pane/user_verification_tests.rs:208 *)
let full_screen_pager_reaches_the_end_of_a_long_request () =
  scenario
    [ Setup "let (view, _) = make_view_for_request(UserVerificationRequest \
       { environment_id: None, title: \"Approve release?\".to_string(), \
       description: format!( \"{}Final a...";
      Setup "let mut pager = crate::pager_overlay::StaticOverlay::with_rende\
       rables( vec![prompt_header(&view.request)], \"USER \
       VERIFICATION\".to_string(), crate::keymap::Ru...";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let area = Rect::new(0, 0, 40, 12);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "pager.render(area, &mut buf);";
      Act "pager.handle_event( &mut tui, \
       crate::tui::TuiEvent::Key(KeyEvent::new(KeyCode::End, \
       KeyModifiers::NONE)), )?;";
      Act "pager.render(area, &mut buf);";
      Snapshot "assert_snapshot!(\"user_verification_full_screen_bottom\", \
       format!(\"{buf:?}\"));";
      Act "Ok(())" ]

(* ---- src/bottom_pane/view_stack_tests.rs ---- *)

(* src/bottom_pane/view_stack_tests.rs:8 *)
type test_pane = { presentation : string }

let make_test_pane ~presentation = { presentation }

(* Renderable: Inline fills "."; otherwise top row "D";
   desired_height 3; cursor at area origin; SteadyBar. *)
let test_pane_symbol pane ~is_top =
  if pane.presentation = "Inline" then "."
  else if is_top then "D" else " "

let test_pane_desired_height = 3
let test_pane_cursor_style = "SteadyBar"

(* src/bottom_pane/view_stack_tests.rs:45 *)
let centered_dialog_retains_backdrop_and_routes_cursor () =
  scenario
    [ Setup "let backdrop = TestPane { presentation: \
       ViewPresentation::Inline, };";
      Setup "let dialog = TestPane { presentation: \
       super::super::SelectionViewParams::confirmation().presentation, };";
      Setup "let overlay = DialogOverlay { backdrop: \
       RenderableItem::Borrowed(&backdrop), dialog: CenteredView(&dialog), \
       };";
      Setup "let mut snapshots = Vec::new();";
      Act "for (width, height, expected_cursor) in [(80, 9, (4, 3)), (24, \
       7, (2, 2)), (12, 2, (2, 0))] { ... }";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\"));" ]

(* ---- src/bottom_pane/voice_strip_tests.rs ---- *)

(* src/bottom_pane/voice_strip_tests.rs:8 *)
let active_strip () =
  scenario
    [ Act "VoiceStrip::new( VoiceStripState { mute_hint: \
       crate::keymap::RuntimeKeymap::defaults() .chat .voice_mute_hint(), \
       phase: VoiceStripPhase::Active, microphone_l..." ]

(* src/bottom_pane/voice_strip_tests.rs:49 *)
let active_dashboard_preserves_live_colors_controls_and_width () =
  scenario
    [ Setup "let mut strip = active_strip();";
      Act "strip.state.progress = false;";
      Setup "let (actual, buffer) = rows(&strip, /*width*/ 47);";
      Check "assert_eq!(buffer[(45, 0)].symbol(), \"p\");";
      Check "assert_eq!(buffer[(46, 0)].symbol(), \" \");";
      Check "assert!(actual.starts_with(\" voice \"));";
      Check "assert!(actual.lines().nth(1).unwrap().starts_with(\" mic \"));";
      Snapshot "insta::assert_snapshot!(actual, @\" voice ● listening f9 \
       mute /voice stop mic ▆▅▄▃▂▁ codex ▁▃▄▅▆█ \");";
      Check "assert_eq!(buffer[(7, 0)].fg, Color::Red);";
      Check "assert_eq!(buffer[(7, 1)].fg, Color::Cyan);";
      Check "assert_eq!(buffer[(22, 1)].fg, Color::Magenta);";
      Check "assert!(actual.contains(\"/voice stop\"));" ]

(* src/bottom_pane/voice_strip_tests.rs:84 *)
let connecting_and_muted_indicators_follow_actual_capture () =
  scenario
    [ Setup "let mut strip = active_strip();";
      Act "strip.state.phase = VoiceStripPhase::Connecting;";
      Act "strip.state.activity = \"connecting\";";
      Act "strip.state.microphone_live = false;";
      Act "strip.state.animations = false;";
      Setup "let (connecting, buffer) = rows(&strip, /*width*/ 45);";
      Check "assert!(connecting.contains(\"voice ◌ connecting\"));";
      Check "assert!(!connecting.contains(\"f9 mute\"));";
      Check "assert_ne!(buffer[(7, 0)].fg, Color::Red);";
      Act "strip.state.microphone_live = true;";
      Setup "let (_, buffer) = rows(&strip, /*width*/ 45);";
      Check "assert_eq!(buffer[(7, 0)].symbol(), \"◌\");" ]

(* src/bottom_pane/voice_strip_tests.rs:127 *)
let waveform_preserves_real_sample_order_width_and_channel_colors () =
  scenario
    [ Setup "let mut strip = active_strip();";
      Setup "let (history, _) = rows(&strip, /*width*/ 45);";
      Check "assert!(history.ends_with(\"mic ▆▅▄▃▂▁ codex ▁▃▄▅▆█\"));";
      Setup "let (clipped, _) = rows(&strip, /*width*/ 22);";
      Check "assert!(clipped.ends_with(\"mic ▃▂▁ codex ▅▆█\"));";
      Act "strip.state.microphone_history = vec![0, 0];";
      Setup "let (silent, buffer) = rows(&strip, /*width*/ 45);";
      Check "assert!(silent.contains(\"mic ▁▁▁▁▁▁ codex ▁▃▄▅▆█\"));";
      Check "assert_eq!(buffer[(7, 1)].fg, Color::DarkGray);";
      Check "assert_eq!(buffer[(22, 1)].fg, Color::Magenta);" ]

(* src/bottom_pane/voice_strip_tests.rs:141 *)
let voice_controls_follow_configured_mute_binding_and_unbinding () =
  scenario
    [ Setup "let mut strip = active_strip();";
      Setup "let mut layouts = Vec::new();";
      Act "for (binding, expected) in [ (\"'f8'\", \"f8 mute\"), (\"'ctrl-x \
       m'\", \"⌃x m mute\"), (\"[]\", \"/voice mute\"), ] { ... }";
      Snapshot "insta::assert_snapshot!(layouts.join(\"\\n\\n\"));" ]

(* ---- src/bottom_pane/warnings_view_tests.rs ---- *)

(* src/bottom_pane/warnings_view_tests.rs:53 *)
let warning_pages_copy_only_the_current_diagnostic () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let mut view = WarningsView::new( entries(), Arc::default(), \
       RuntimeKeymap::from_config(&toml::from_str(\"[list]\\nmove_right = \
       'x'\").unwrap()).unwrap(), AppEv...";
      Setup "let (code, modifiers) = \
       RuntimeKeymap::defaults().app.copy[0].parts();";
      Act "for (navigation, index) in [(KeyCode::Char('x'), 1), \
       (KeyCode::Left, 0)] { ... }";
      Check "assert!(key(&mut view, KeyCode::Esc));" ]

(* src/bottom_pane/warnings_view_tests.rs:76 *)
let warning_pages_wrap_and_scroll_long_diagnostics () =
  scenario
    [ Setup "let (tx, _) = unbounded_channel();";
      Setup "let mut data = entries();";
      Act "data[0].details = format!( \"Long diagnostic 日本語\\n{}\\nEND OF \
       DIAGNOSTIC\", \"Details retained in full, including remediation \
       instructions.\\n\".repeat(/*n*/ 20) );";
      Setup "let mut view = WarningsView::new( data, Arc::default(), \
       RuntimeKeymap::defaults(), AppEventSender::new(tx), );";
      Snapshot "insta::assert_snapshot!(\"warnings_narrow\", draw(&view, \
       /*width*/ 40, /*height*/ 9));";
      Act "key(&mut view, KeyCode::PageDown);";
      Check "assert!(!draw(&view, /*width*/ 40, /*height*/ \
       9).contains(\"Long diagnostic\"));";
      Act "key(&mut view, KeyCode::End);";
      Check "assert!(draw(&view, /*width*/ 40, /*height*/ 9).contains(\"END \
       OF DIAGNOSTIC\"));";
      Act "key(&mut view, KeyCode::Right);";
      Check "assert!(draw(&view, /*width*/ 40, /*height*/ \
       9).contains(\"Unknown setting\"));";
      Act "key(&mut view, KeyCode::Left);" ]

(* src/bottom_pane/warnings_view_tests.rs:101 *)
let scroll_hint_tracks_wheel_and_keys_across_wrapped_rows () =
  scenario
    [ Setup "let (tx, _) = unbounded_channel();";
      Setup "let mut data = entries();";
      Act "data[0].details = \"word \".repeat(/*n*/ 160);";
      Setup "let keymap = RuntimeKeymap::from_config(&toml::from_str(\"[list\
       ]\\nmove_down = 'z'\").unwrap()).unwrap();";
      Setup "let mut view = WarningsView::new(data, Arc::default(), keymap, \
       AppEventSender::new(tx));";
      Setup "let height = view.desired_height(/*width*/ 84);";
      Setup "let wheel = MouseEvent { kind: MouseEventKind::ScrollDown, \
       column: 2, row: 3, modifiers: KeyModifiers::NONE, };";
      Check "assert!(draw(&view, /*width*/ 84, height).ends_with(\" · z \
       scroll\"));";
      Act "for row in [1, height - 1] { ... }";
      Act "key(&mut view, KeyCode::Char('z'));";
      Check "assert!(draw(&view, /*width*/ 84, height).ends_with(\" · ↑/z \
       scroll\"));";
      Check "assert!(view.scroll_mouse(wheel));" ]

(* src/bottom_pane/warnings_view_tests.rs:133 *)
let warnings_dismiss_only_drawn_pages_after_navigation_skips_a_frame () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let mut data = entries();";
      Act "data.push(WarningEntry { id: \
       WarningId::Message(\"later\".into()), source: \"Startup\".into(), \
       details: \"Not yet viewed\".into(), });";
      Setup "let mut view = WarningsView::new( data, Arc::default(), \
       RuntimeKeymap::defaults(), AppEventSender::new(tx), );";
      Check "assert!(draw(&view, /*width*/ 80, /*height*/ 12).contains(\"1 \
       of 3\"));";
      Check "assert!(!key(&mut view, KeyCode::Right));";
      Check "assert!(!key(&mut view, KeyCode::Right));";
      Check "assert!(draw(&view, /*width*/ 80, /*height*/ 12).contains(\"3 \
       of 3\"));";
      Act "key(&mut view, KeyCode::Left);";
      Check "assert!(key(&mut view, KeyCode::F(2)));";
      Act "view.close();";
      Setup "let Ok(AppEvent::UpdateWarnings { dismissed, .. }) = \
       rx.try_recv() else { panic!(\"expected warning decisions\"); };" ]

(* src/bottom_pane/warnings_view_tests.rs:171 *)
let warnings_keep_current_and_next_without_dismissing_unvisited_pages () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let mut data = entries();";
      Act "data.push(WarningEntry { id: \
       WarningId::Message(\"later\".into()), source: \"Startup\".into(), \
       details: \"Not yet viewed\".into(), });";
      Setup "let expected = vec![data[1].clone()];";
      Setup "let keymap = RuntimeKeymap::from_config( \
       &toml::from_str(\"[list]\\nmove_up = 'up'\\ncancel = \
       'k'\").unwrap(), ) .unwrap();";
      Setup "let mut view = WarningsView::new(data, Arc::default(), keymap, \
       AppEventSender::new(tx));";
      Check "assert!(!key(&mut view, KeyCode::Char('k')));";
      Setup "let screen = draw(&view, /*width*/ 80, /*height*/ 12);";
      Check "assert!(screen.contains(\"2 of 3\"));";
      Check "assert!(screen.contains(\"⌃c dismiss & close\"));";
      Setup "let repeat = KeyEvent::new_with_kind(KeyCode::Char('k'), \
       KeyModifiers::NONE, KeyEventKind::Repeat);";
      Check "assert!(!view.handle_key(repeat));" ]

(* src/bottom_pane/warnings_view_tests.rs:207 *)
let warning_links_preserve_destinations_when_wrapped_and_scrolled () =
  scenario
    [ Setup "let url = \"https://github.com/openai/codex/pull/12345?diff=spl\
       it\";";
      Setup "let (tx, _) = unbounded_channel();";
      Setup "let mut data = entries();";
      Act "data[0].details = format!(\"Review {url} before continuing.\");";
      Setup "let mut view = WarningsView::new( data, Arc::default(), \
       RuntimeKeymap::defaults(), AppEventSender::new(tx), );";
      Setup "let area = Rect::new(0, 0, 32, 9);";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "view.render(area, &mut buffer);";
      Setup "let linked = buffer .content .iter() .filter(|cell| \
       cell.symbol().contains(\"\\x1b]8;;\")) .map(|cell| { \
       assert!(cell.symbol().starts_with(&format!(\"\\x1b]8;;{ur...";
      Check "assert_eq!(linked, url);";
      Snapshot "insta::assert_snapshot!( \"warnings_wrapped_url\", \
       draw(&view, /*width*/ 32, /*height*/ 9) );";
      Act "key(&mut view, KeyCode::Down);" ]

let all_scenarios =
  [ desired_height_empty ();
    render_more_sessions ();
    render_many_sessions ();
    render_view_lines ();
    make_view ();
    make_view_for_request ();
    prompt_snapshot ();
    clipped_prompt_exposes_fullscreen_hint ();
    waiting_snapshot_and_duplicate_approval_suppression ();
    cancellation_is_available_before_and_during_verification ();
    resolved_request_dismisses_the_matching_waiting_view ();
    full_screen_request_is_available_before_and_during_verification ();
    long_url_tokens_remain_visible_in_a_narrow_verification_prompt ();
    full_screen_pager_reaches_the_end_of_a_long_request ();
    centered_dialog_retains_backdrop_and_routes_cursor ();
    active_strip ();
    active_dashboard_preserves_live_colors_controls_and_width ();
    connecting_and_muted_indicators_follow_actual_capture ();
    waveform_preserves_real_sample_order_width_and_channel_colors ();
    voice_controls_follow_configured_mute_binding_and_unbinding ();
    warning_pages_copy_only_the_current_diagnostic ();
    warning_pages_wrap_and_scroll_long_diagnostics ();
    scroll_hint_tracks_wheel_and_keys_across_wrapped_rows ();
    warnings_dismiss_only_drawn_pages_after_navigation_skips_a_frame ();
    warnings_keep_current_and_next_without_dismissing_unvisited_pages ();
    warning_links_preserve_destinations_when_wrapped_and_scrolled () ]
