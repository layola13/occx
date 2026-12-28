(* codex keymap setup onboarding auth checks: body transcription.
   Upstream: keymap_setup capture/debug/menu/picker 14, onboarding auth 19 + activation 1 + headless 4, bedrock 6, gateway 3, gcp 1
   at 52baeae (48 declarations), as ordered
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

(* ---- src/keymap_setup/capture_tests.rs ---- *)

(* src/keymap_setup/capture_tests.rs:64 *)
let chord_capture_instruction_snapshots () =
  scenario
    [ Setup "let (mut view, _rx) = capture_view();";
      Snapshot "insta::assert_snapshot!(capture_lines_at_width(&view, \
      /*width*/ 80), @r\" Remap Shortcut Action: Jump Top \
      list.jump_top Current: home Press the first key, then the \
      second. Esc cancels. \");";
      Act "view.handle_key_event(ctrl_key(KeyCode::Char('x')));";
      Snapshot "insta::assert_snapshot!(capture_lines_at_width(&view, \
      /*width*/ 80), @r\" Remap Shortcut Action: Jump Top \
      list.jump_top Current: home First key: ctrl-x. Press the \
      second key. Esc cancels. \");" ]

(* src/keymap_setup/capture_tests.rs:85 *)
let chord_capture_instructions_wrap_to_narrow_panes () =
  scenario
    [ Setup "let (mut view, _rx) = capture_view();";
      Snapshot "insta::assert_snapshot!(capture_lines_at_width(&view, \
      /*width*/ 24), @\" Remap Shortcut Action: Jump Top \
      list.jump_top Current: home Press the first key, then the \
      second. Esc cancels. \");";
      Check "assert_eq!(view.desired_height(/*width*/ 24), 9);";
      Act "view.handle_key_event(KeyEvent::new( KeyCode::F(/*n*/ 24), \
      KeyModifiers::CONTROL | KeyModifiers::ALT | \
      KeyModifiers::SHIFT, ));";
      Snapshot "insta::assert_snapshot!(capture_lines_at_width(&view, \
      /*width*/ 24), @\" Remap Shortcut Action: Jump Top \
      list.jump_top Current: home First key: ctrl- alt-shift-f24. \
      Press the second key. Esc cancels. \");";
      Check "assert_eq!(view.desired_height(/*width*/ 24), 10);" ]

(* src/keymap_setup/capture_tests.rs:120 *)
let captures_repeated_strokes_but_ignores_auto_repeat () =
  scenario
    [ Setup "let (mut view, mut rx) = capture_view();";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 25)));";
      Check "assert!(view.error_message.is_some());";
      Act "view.handle_key_event(ctrl_key(KeyCode::Char('x')));";
      Check "assert_eq!(view.error_message, None);";
      Act "view.handle_key_event(KeyEvent { kind: KeyEventKind::Repeat, \
      ..ctrl_key(KeyCode::Char('x')) });";
      Check "assert!(!view.is_complete());";
      Check "assert_eq!(view.first_stroke.as_deref(), Some(\"ctrl-x\"));";
      Check "assert!(rx.try_recv().is_err());";
      Act "view.handle_key_event(ctrl_key(KeyCode::Char('x')));";
      Setup "let AppEvent::KeymapCaptured { context, action, key, intent, } \
      = rx.try_recv().expect(\"completed chord capture event\") else \
      { panic!(\"expected a captured key chord\"); };";
      Check "assert_eq!(context, \"list\");";
      Check "assert_eq!(action, \"jump_top\");";
      Check "assert_eq!(key, \"ctrl-x ctrl-x\");";
      Check "assert_eq!(intent, KeymapEditIntent::AddAlternate);";
      Check "assert!(view.is_complete());" ]

(* src/keymap_setup/capture_tests.rs:155 *)
let modified_escape_is_captured_as_a_chord_stroke () =
  scenario
    [ Setup "let (mut canceled_view, mut canceled_events) = capture_view();";
      Act "canceled_view.handle_key_event(ctrl_key(KeyCode::Char('x')));";
      Act "canceled_view.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(canceled_view.is_complete());";
      Check "assert!(canceled_events.try_recv().is_err());";
      Setup "let ctrl_x = ctrl_key(KeyCode::Char('x'));";
      Setup "let ctrl_home = ctrl_key(KeyCode::Home);";
      Setup "let ctrl_esc = ctrl_key(KeyCode::Esc);";
      Setup "let alt_esc = KeyEvent::new(KeyCode::Esc, KeyModifiers::ALT);";
      Check "for (first, second, expected) in [ (ctrl_x, ctrl_esc, \"ctrl-x \
      ctrl-esc\"), (ctrl_x, alt_esc, \"ctrl-x alt-esc\"), (ctrl_esc, \
      ctrl_home, \"ctrl-esc ctrl-home\"), (alt_esc, ctrl_home, \
      \"alt-esc ctrl-home\"), ] { let (mut view, mut rx) = \
      capture_v..." ]

(* src/keymap_setup/capture_tests.rs:193 *)
let replacing_one_list_binding_with_chord_preserves_other_alternatives () =
  scenario
    [ Setup "let config = keymap_with_bindings( &TuiKeymap::default(), \
      \"list\", \"jump_top\", &[\"home\".to_string(), \"ctrl-x \
      home\".to_string()], ) .expect(\"list chord bindings\");";
      Setup "let runtime = \
      RuntimeKeymap::from_config(&config).expect(\"valid list key \
      chords\");";
      Setup "let params = build_keymap_replace_binding_menu_params( \
      \"list\".to_string(), \"jump_top\".to_string(), &runtime, );";
      Setup "let chord_item = params .items .iter() .find(|item| item.name \
      == \"home (key chord)\") .expect(\"replace-one chord capture \
      option\");";
      Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let sender = AppEventSender::new(tx);";
      Act "chord_item.actions[0](&sender);";
      Setup "let AppEvent::OpenKeymapCapture { context, action, intent, \
      capture_mode, } = rx.try_recv().expect(\"open replace-one \
      chord capture\") else { panic!(\"expected a chord capture \
      event\"); };";
      Check "assert_eq!(capture_mode, KeymapCaptureMode::Chord);";
      Check "assert_eq!( intent, KeymapEditIntent::ReplaceOne { old_key: \
      \"home\".to_string() } );";
      Setup "let outcome = keymap_with_edit( &config, &runtime, &context, \
      &action, \"ctrl-x ctrl-h\", &intent, ) .expect(\"replace one \
      binding with a key chord\");";
      Setup "let expected_bindings = vec![\"ctrl-x ctrl-h\".to_string(), \
      \"ctrl-x home\".to_string()];";
      Setup "let expected_keymap = keymap_with_bindings(&config, \"list\", \
      \"jump_top\", &expected_bindings) .expect(\"updated list key \
      chords\");";
      Act "RuntimeKeymap::from_config(&expected_keymap).expect(\"updated \
      list chord keymap is valid\");";
      Check "assert_eq!( outcome, KeymapEditOutcome::Updated { \
      keymap_config: Box::new(expected_keymap), bindings: \
      expected_bindings, message: \"Replaced `home` with `ctrl-x \
      ctrl-h` for `list.jump_top`.\".to_string(), } );" ]

(* src/keymap_setup/capture_tests.rs:260 *)
let physical_cancel_capture_warns_and_allows_another_list_key () =
  scenario
    [ Setup "let physical_cancel = KeyEvent { base_layout: Some(('c', \
      KeyModifiers::CONTROL)), ..ctrl_key(KeyCode::Char('с')) };";
      Snapshot "for (mode, first_stroke, expected) in [ \
      (KeymapCaptureMode::SingleKey, None, \"alt-j\"), \
      (KeymapCaptureMode::LeaderChord, None, \"leader alt-j\"), \
      (KeymapCaptureMode::Chord, None, \"alt-j alt-j\"), \
      (KeymapCaptureMode::Chord, Some(\"ctrl-x\"), \"c..." ]

(* src/keymap_setup/capture_tests.rs:317 *)
let capture_preserves_unicode_keys_without_a_list_cancellation_conflict () =
  scenario
    [ Check "for (context, base_layout, modifiers, expected) in [ ( \
      \"composer\", Some(('c', KeyModifiers::CONTROL)), \
      KeyModifiers::CONTROL, \"ctrl-с\", ), (\"list\", None, \
      KeyModifiers::CONTROL, \"ctrl-с\"), ( \"list\", Some(('d', \
      KeyModifiers::CONTROL)), Key..." ]

(* src/keymap_setup/capture_tests.rs:362 *)
let formatting_character_capture_keeps_the_view_open () =
  scenario
    [ Check "for ch in ['\\u{200b}', '\\u{202e}', '\\u{2066}', '\\u{feff}', \
      '\\u{e0001}'] { let (mut view, mut rx) = capture_view(); \
      view.capture_mode = KeymapCaptureMode::SingleKey; \
      view.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NON..." ]

(* ---- src/keymap_setup/debug.rs ---- *)

(* src/keymap_setup/debug.rs:137 *)
let show_delayed_hint_for_test () =
  scenario
    [ Act "self.opened_at = Instant::now() - MISSING_KEY_HINT_DELAY;" ]

(* ---- src/keymap_setup/menu_tests.rs ---- *)

(* src/keymap_setup/menu_tests.rs:13 *)
let child_menus () =
  scenario
    [ Act "fn child_menus(runtime: &RuntimeKeymap) -> [(&'static str, \
      SelectionViewParams); 3]" ]

(* src/keymap_setup/menu_tests.rs:50 *)
let render_menu () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, \
      /*height*/ 16, );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf);";
      Act "(0..area.height) .map(|y| { (0..area.width) .map(|x| buf[(x, \
      y)].symbol()) .collect::<String>() .trim_end() .to_owned() }) \
      .collect()" ]

(* src/keymap_setup/menu_tests.rs:68 *)
let child_menu_hints_and_actions_follow_configured_list_bindings () =
  scenario
    [ Setup "let mut runtime = RuntimeKeymap::defaults();";
      Act "runtime.list.accept = vec![key_hint::plain(KeyCode::F(/*n*/ \
      3))];";
      Act "runtime.list.cancel = vec![key_hint::plain(KeyCode::F(/*n*/ \
      2))];";
      Check "for (_, params) in child_menus(&runtime) { let (tx, mut rx) = \
      unbounded_channel(); let mut view = \
      ListSelectionView::new(params, AppEventSender::new(tx), \
      runtime.list.clone()); let rows = render_menu(&view); \
      assert_eq!(rows.last().unwrap...";
      Check "for (_, params) in child_menus(&runtime) { let (tx, mut rx) = \
      unbounded_channel(); let mut view = \
      ListSelectionView::new(params, AppEventSender::new(tx), \
      runtime.list.clone()); \
      view.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 2))); \
      ..." ]

(* src/keymap_setup/menu_tests.rs:101 *)
let disabled_reason_wraps_in_the_description_column () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let params = build_keymap_action_menu_params( \
      \"global\".to_string(), \"open_transcript\".to_string(), \
      &runtime, &TuiKeymap::default(), );";
      Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let view = ListSelectionView::new(params, \
      AppEventSender::new(tx), runtime.list.clone());";
      Setup "let width = 64;";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, width, \
      view.desired_height(width), );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf);";
      Setup "let rows = buf .content() .chunks(usize::from(width)) \
      .map(|row| { row.iter() .map(ratatui::buffer::Cell::symbol) \
      .collect::<String>() }) .collect::<Vec<_>>();";
      Setup "let y = rows .iter() .position(|row| row.contains(\"Remove \
      custom binding (disabled)\")) .expect(\"disabled action stays \
      visible\");";
      Setup "let reason_start = rows[y].find(\"No custom root \
      override\").unwrap();";
      Setup "let continuation_start = rows[y + 1].find(\"to \
      remove\").unwrap();";
      Check "assert_eq!( crate::width::display_width(&rows[y + \
      1][..continuation_start]), \
      crate::width::display_width(&rows[y][..reason_start]) );" ]

(* ---- src/keymap_setup/picker_tests.rs ---- *)

(* src/keymap_setup/picker_tests.rs:15 *)
let tabs_and_search_keep_production_picker_geometry_stable () =
  scenario
    [ Check "for width in [80, 40] { for height_limit in [u16::MAX, 16] { \
      let runtime = RuntimeKeymap::defaults(); let params = \
      build_keymap_picker_params(&runtime, &TuiKeymap::default()); \
      let tab_count = params.tabs.len(); let (tx, _rx) = \
      unbounded_..." ]

(* ---- src/onboarding/auth.rs ---- *)

(* src/onboarding/auth.rs:1349 *)
let production_length_auth_url_const =
  "const PRODUCTION_LENGTH_AUTH_URL: &str = concat!( \
      \"https://auth.openai.com/oauth/authorize?\", \
      \"response_type=code&\", \
      \"client_id=app_EMoamEEZ73f0CkXaXp7hrann&\", \
      \"redirect_uri=http%3A%2F%2Flocalhost%3A1455%2Fauth%2Fcallbac"

(* src/onboarding/auth.rs:1365 *)
let opens_login_browser_for_local_app_servers () =
  scenario
    [ Setup "let endpoint = RemoteAppServerEndpoint::UnixSocket { \
      socket_path: \
      AbsolutePathBuf::relative_to_current_dir(\"codex.sock\")?, };";
      Setup "let url = \"https://example.test/authorize\";";
      Check "for (target, expected) in [ (crate::AppServerTarget::Embedded, \
      true), ( crate::AppServerTarget::LocalDaemon { endpoint: \
      endpoint.clone(), allow_embedded_fallback: true, }, true, ), ( \
      crate::AppServerTarget::LocalDaemon { endpoint: endpoi...";
      Act "Ok(())" ]

(* src/onboarding/auth.rs:1408 *)
let login_can_complete_while_browser_is_opening () =
  scenario
    [ Setup "let (mut widget, _tmp) = widget_forced_chatgpt().await;";
      Setup "let sign_in_state = widget.sign_in_state.clone();";
      Setup "let request_frame = widget.request_frame.clone();";
      Act "show_chatgpt_login_in_browser( \
      &crate::AppServerTarget::Embedded, &sign_in_state, \
      &request_frame, ContinueInBrowserState { login_id: \
      \"login-1\".to_string(), auth_url: \
      \"https://example.test/authorize\".to_string(), }, |_| { \
      widget.on_accoun...";
      Check "assert!(matches!( &*sign_in_state.read().unwrap(), \
      SignInState::ChatGptSuccessMessage ));" ]

(* src/onboarding/auth.rs:1436 *)
let widget_forced_chatgpt () =
  scenario
    [ Setup "let codex_home = TempDir::new().unwrap();";
      Setup "let codex_home_path = codex_home.path().to_path_buf();";
      Act "// Embedded startup can refresh cloud config using the host's \
      workload identity. let loader_overrides = LoaderOverrides { \
      ignore_managed_requirements: true, managed_config_path: \
      Some(codex_home_path.join(\"managed_config.toml\")), \
      ..Loader...";
      Setup "let config = ConfigBuilder::default() \
      .loader_overrides(loader_overrides.clone()) \
      .codex_home(codex_home_path.clone()) .build() .await \
      .unwrap();";
      Setup "let mut auth_config = config.auth_config();";
      Setup "let client = \
      InProcessAppServerClient::start(InProcessClientStartArgs { \
      required_human_approval: true, arg0_paths: \
      Arg0DispatchPaths::default(), config: Arc::new(config), \
      cli_overrides: Vec::new(), loader_overrides, strict_config: \
      false,...";
      Act "auth_config.forced_login_method = \
      Some(ForcedLoginMethod::Chatgpt);";
      Setup "let widget = AuthModeWidget { request_frame: \
      FrameRequester::test_dummy(), highlighted_mode: \
      SignInOption::ChatGpt, activation_key_guard: None, error: \
      Arc::new(RwLock::new(None)), sign_in_state: \
      Arc::new(RwLock::new(SignInState::PickMode...";
      Act "(widget, codex_home)" ]

(* src/onboarding/auth.rs:1502 *)
let api_key_entry_snapshots () =
  scenario
    [ Setup "let (mut widget, _tmp) = widget_forced_chatgpt().await;";
      Act "widget.auth_config.forced_login_method = None;";
      Act "*widget.sign_in_state.write().unwrap() = \
      SignInState::ApiKeyEntry(ApiKeyInputState::default());";
      Snapshot "for (name, width) in [(\"api_key_entry\", 80), \
      (\"api_key_entry_narrow\", 40)] { let height = 14; let area = \
      Rect::new(/*x*/ 0, /*y*/ 0, width, height); let mut terminal = \
      crate::custom_terminal::Terminal::with_options( \
      crate::test_backend::..." ]

(* src/onboarding/auth.rs:1525 *)
let api_key_flow_disabled_when_chatgpt_forced () =
  scenario
    [ Setup "let (mut widget, _tmp) = widget_forced_chatgpt().await;";
      Act "widget.start_api_key_entry();";
      Check "assert_eq!( widget.error_message().as_deref(), \
      Some(API_KEY_DISABLED_MESSAGE) );";
      Check "assert!(matches!( &*widget.sign_in_state.read().unwrap(), \
      SignInState::PickMode ));" ]

(* src/onboarding/auth.rs:1541 *)
let bedrock_option_requires_feature_and_api_login_permission () =
  scenario
    [ Setup "let (mut widget, codex_home) = widget_forced_chatgpt().await;";
      Act "widget.auth_config.forced_login_method = None;";
      Check "assert_eq!( widget.displayed_sign_in_options(), vec![ \
      SignInOption::ChatGpt, SignInOption::DeviceCode, \
      SignInOption::OtherMethods, ] );";
      Act "std::fs::write( codex_home.path().join(\"config.toml\"), \
      \"model_provider = \
      \\\"openai\\\"\\n[features]\\nbedrock_setup_wizard = \
      true\\n\", ) .unwrap();";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(codex_home.path().to_path_buf()) .build() .await \
      .unwrap();";
      Act "widget.bedrock_setup_enabled = \
      crate::should_show_provider_setup_wizard( widget.login_status, \
      /*requires_openai_auth*/ true, &config, \
      &widget.app_server_target, Feature::BedrockSetupWizard, );";
      Act "widget.handle_key_event(KeyCode::Char('3').into());";
      Check "assert_eq!( widget.displayed_sign_in_options(), \
      vec![SignInOption::ApiKey, SignInOption::Bedrock] );";
      Act "widget.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Act "widget.move_highlight(/*delta*/ 1);";
      Setup "let area = Rect::new(0, 0, 76, 19);";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "widget.render_pick_mode(area, &mut buffer);";
      Setup "let mut rows = (area.top()..area.bottom()) .map(|row| { \
      (area.left()..area.right()) .map(|column| buffer[(column, \
      row)].symbol()) .collect::<String>() .trim_end() .to_string() \
      }) .collect::<Vec<_>>();";
      Act "while rows.last().is_some_and(String::is_empty) { rows.pop(); \
      }";
      Snapshot "insta::assert_snapshot!(rows.join(\"\\n\"), @r###\" Choose how \
      you want to use Codex. > 1. Sign in with ChatGPT Usage \
      included with Plus, Pro, Business, and Enterprise plans 2. \
      Sign in with Device Code Sign in from another device with a \
      one-...";
      Act "widget.auth_config.forced_login_method = \
      Some(ForcedLoginMethod::Chatgpt);";
      Check "assert_eq!( widget.displayed_sign_in_options(), \
      vec![SignInOption::ChatGpt, SignInOption::DeviceCode] );" ]

(* src/onboarding/auth.rs:1616 *)
let saving_api_key_is_blocked_when_chatgpt_forced () =
  scenario
    [ Setup "let (mut widget, _tmp) = widget_forced_chatgpt().await;";
      Act "widget.save_api_key(\"sk-test\".to_string());";
      Check "assert_eq!( widget.error_message().as_deref(), \
      Some(API_KEY_DISABLED_MESSAGE) );";
      Check "assert!(matches!( &*widget.sign_in_state.read().unwrap(), \
      SignInState::PickMode ));";
      Check "assert_eq!(widget.login_status, \
      LoginStatus::NotAuthenticated);" ]

(* src/onboarding/auth.rs:1633 *)
let existing_non_oauth_chatgpt_login_counts_as_signed_in () =
  scenario
    [ Check "for auth_mode in [AuthMode::ChatgptAuthTokens, \
      AuthMode::PersonalAccessToken] { let (mut widget, _tmp) = \
      widget_forced_chatgpt().await; widget.login_status = \
      LoginStatus::AuthMode(auth_mode); let handled = \
      widget.handle_existing_chatgpt_..." ]

(* src/onboarding/auth.rs:1649 *)
let cancel_active_attempt_resets_browser_login_state () =
  scenario
    [ Setup "let (widget, _tmp) = widget_forced_chatgpt().await;";
      Act "*widget.error.write().unwrap() = Some(\"still logging \
      in\".to_string());";
      Act "*widget.sign_in_state.write().unwrap() = \
      SignInState::ChatGptContinueInBrowser(ContinueInBrowserState { \
      login_id: \"login-1\".to_string(), auth_url: \
      \"https://auth.example.com\".to_string(), });";
      Act "widget.cancel_active_attempt();";
      Check "assert_eq!(widget.error_message(), None);";
      Check "assert!(matches!( &*widget.sign_in_state.read().unwrap(), \
      SignInState::PickMode ));" ]

(* src/onboarding/auth.rs:1668 *)
let cancel_active_attempt_notifies_device_code_login () =
  scenario
    [ Setup "let (widget, _tmp) = widget_forced_chatgpt().await;";
      Act "*widget.error.write().unwrap() = Some(\"still logging \
      in\".to_string());";
      Act "*widget.sign_in_state.write().unwrap() = \
      SignInState::ChatGptDeviceCode(ContinueWithDeviceCodeState::ready( \
      \"request-1\".to_string(), \"login-1\".to_string(), \
      \"https://chatgpt.com/device\".to_string(), \
      \"ABCD-EFGH\".to_string(), ));";
      Act "widget.cancel_active_attempt();";
      Check "assert_eq!(widget.error_message(), None);";
      Check "assert!(matches!( &*widget.sign_in_state.read().unwrap(), \
      SignInState::PickMode ));" ]

(* src/onboarding/auth.rs:1690 *)
let collect_osc8_chars () =
  scenario
    [ Setup "let open = format!(\"\\x1B]8;;{url}\\x07\");";
      Setup "let close = \"\\x1B]8;;\\x07\";";
      Setup "let mut chars = String::new();";
      Act "for y in area.top()..area.bottom() { for x in \
      area.left()..area.right() { let sym = buf[(x, y)].symbol(); if \
      let Some(rest) = sym.strip_prefix(open.as_str()) && let \
      Some(ch) = rest.strip_suffix(close) { chars.push_str(ch); } } \
      }";
      Act "chars" ]

(* src/onboarding/auth.rs:1708 *)
let continue_in_browser_preserves_long_link_and_footer_at_narrow_width () =
  scenario
    [ Setup "let runtime = tokio::runtime::Runtime::new().unwrap();";
      Setup "let (widget, _tmp) = \
      runtime.block_on(widget_forced_chatgpt());";
      Act "widget.set_animations_suppressed(/*suppressed*/ true);";
      Act "*widget.sign_in_state.write().unwrap() = \
      SignInState::ChatGptContinueInBrowser(ContinueInBrowserState { \
      login_id: \"login-1\".to_string(), auth_url: \
      PRODUCTION_LENGTH_AUTH_URL.to_string(), });";
      Setup "let width = 44;";
      Setup "let height = 30;";
      Setup "let area = Rect::new(0, 0, width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "widget.render_ref(area, &mut buf);";
      Setup "let found = collect_osc8_chars(&buf, area, \
      PRODUCTION_LENGTH_AUTH_URL);";
      Check "assert_eq!( found, PRODUCTION_LENGTH_AUTH_URL, \"OSC 8 \
      hyperlink should cover the full URL\" );";
      Setup "let mut terminal = \
      crate::custom_terminal::Terminal::with_options( \
      crate::test_backend::VT100Backend::new(width, height), ) \
      .expect(\"terminal\");";
      Act "terminal.set_viewport_area(area);";
      Act "terminal .draw(|frame| widget.render_ref(area, \
      frame.buffer_mut())) .expect(\"draw\");";
      Setup "let contents = terminal.backend().to_string();";
      Snapshot "insta::assert_snapshot!(\"continue_in_browser_narrow_long_url\", \
      contents);";
      Check "assert!(contents.contains(\"On a remote or headless \
      machine?\"));";
      Check "assert!(contents.contains(\"Press esc to cancel\"));" ]

(* src/onboarding/auth.rs:1747 *)
let chatgpt_success_message_renders_osc8_hyperlinks () =
  scenario
    [ Setup "let runtime = tokio::runtime::Runtime::new().unwrap();";
      Setup "let (widget, _tmp) = \
      runtime.block_on(widget_forced_chatgpt());";
      Setup "let area = Rect::new(0, 0, 80, 12);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "widget.render_chatgpt_success_message(area, &mut buf);";
      Check "assert_eq!( collect_osc8_chars(&buf, area, \
      \"https://developers.openai.com/codex/security\"), \"Codex \
      docs\" );";
      Check "assert_eq!( collect_osc8_chars(&buf, area, \
      \"https://chatgpt.com/#settings\"), \"training data \
      preferences\" );";
      Check "assert_eq!( (0..57).map(|x| buf[(x, \
      3)].modifier).collect::<Vec<_>>(), [ vec![Modifier::DIM; 47], \
      vec![Modifier::DIM | Modifier::UNDERLINED; 10], ] .concat() );";
      Check "assert_eq!( (0..61).map(|x| buf[(x, \
      9)].modifier).collect::<Vec<_>>(), [ vec![Modifier::DIM; 30], \
      vec![Modifier::DIM | Modifier::UNDERLINED; 25], \
      vec![Modifier::DIM; 6], ] .concat() );";
      Setup "let visible = (area.top()..area.bottom()) .map(|y| { let row = \
      (area.left()..area.right()) .map(|x| buf[(x, y)].symbol()) \
      .collect::<String>(); \
      crate::terminal_hyperlinks::strip_osc8(&row) .trim_end() \
      .to_string() }) .collect::<Vec<_>>()...";
      Snapshot "insta::assert_snapshot!(visible, @r###\" ✓ Signed in with your \
      ChatGPT account You're in control Learn about permissions and \
      approvals in the Codex docs Codex can make mistakes Review the \
      code it writes and commands it runs Included with ..." ]

(* src/onboarding/auth.rs:1809 *)
let auth_widget_suppresses_animations_when_device_code_is_visible () =
  scenario
    [ Setup "let runtime = tokio::runtime::Runtime::new().unwrap();";
      Setup "let (widget, _tmp) = \
      runtime.block_on(widget_forced_chatgpt());";
      Act "*widget.sign_in_state.write().unwrap() = \
      SignInState::ChatGptDeviceCode(ContinueWithDeviceCodeState::ready( \
      \"request-1\".to_string(), \"login-1\".to_string(), \
      \"https://chatgpt.com/device\".to_string(), \
      \"ABCD-EFGH\".to_string(), ));";
      Check "assert_eq!(widget.should_suppress_animations(), true);" ]

(* src/onboarding/auth.rs:1824 *)
let auth_widget_suppresses_animations_while_requesting_device_code () =
  scenario
    [ Setup "let runtime = tokio::runtime::Runtime::new().unwrap();";
      Setup "let (widget, _tmp) = \
      runtime.block_on(widget_forced_chatgpt());";
      Act "*widget.sign_in_state.write().unwrap() = \
      SignInState::ChatGptDeviceCode( \
      ContinueWithDeviceCodeState::pending(\"request-1\".to_string()), \
      );";
      Check "assert_eq!(widget.should_suppress_animations(), true);" ]

(* src/onboarding/auth.rs:1835 *)
let device_code_login_completion_advances_to_success_message () =
  scenario
    [ Setup "let (mut widget, _tmp) = widget_forced_chatgpt().await;";
      Act "*widget.sign_in_state.write().unwrap() = \
      SignInState::ChatGptDeviceCode(ContinueWithDeviceCodeState::ready( \
      \"request-1\".to_string(), \"login-1\".to_string(), \
      \"https://chatgpt.com/device\".to_string(), \
      \"ABCD-EFGH\".to_string(), ));";
      Act "widget.on_account_login_completed(AccountLoginCompletedNotification \
      { login_id: Some(\"login-1\".to_string()), success: true, \
      error: None, onboarding_entrypoint: None, });";
      Check "assert!(matches!( &*widget.sign_in_state.read().unwrap(), \
      SignInState::ChatGptSuccessMessage ));" ]

(* src/onboarding/auth.rs:1859 *)
let mark_url_hyperlink_wraps_cyan_underlined_cells () =
  scenario
    [ Setup "let url = \"https://example.com\";";
      Setup "let area = Rect::new(0, 0, 20, 1);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "// Manually write some cyan+underlined characters to simulate \
      a rendered URL. for (i, ch) in \"example\".chars().enumerate() \
      { let cell = &mut buf[(i as u16, 0)]; \
      cell.set_symbol(&ch.to_string()); cell.fg = Color::Cyan; \
      cell.modifier = Mod...";
      Act "mark_url_hyperlink(&mut buf, area, url);";
      Act "// Each cyan+underlined cell should now carry the OSC 8 \
      wrapper. let found = collect_osc8_chars(&buf, area, url);";
      Check "assert_eq!(found, \"example\");";
      Check "// The plain \"X\" cell should be untouched. \
      assert_eq!(buf[(7, 0)].symbol(), \"X\");" ]

(* src/onboarding/auth.rs:1885 *)
let mark_url_hyperlink_sanitizes_control_chars () =
  scenario
    [ Setup "let area = Rect::new(0, 0, 10, 1);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "// One cyan+underlined cell to mark. let cell = &mut buf[(0, \
      0)];";
      Act "cell.set_symbol(\"a\");";
      Act "cell.fg = Color::Cyan;";
      Act "cell.modifier = Modifier::UNDERLINED;";
      Act "// URL contains ESC and BEL that could break the OSC 8 \
      sequence. let malicious_url = \
      \"https://evil.com/\\x1B]8;;\\x07injected\";";
      Act "mark_url_hyperlink(&mut buf, area, malicious_url);";
      Setup "let sym = buf[(0, 0)].symbol().to_string();";
      Act "// The sanitized URL retains `]` (printable) but strips ESC \
      and BEL. let sanitized = \"https://evil.com/]8;;injected\";";
      Check "assert!( sym.contains(sanitized), \"symbol should contain \
      sanitized URL, got: {sym:?}\" );";
      Check "// The injected close-sequence must not survive: \\x1B and \
      \\x07 are gone. assert!( \
      !sym.contains(\"\\x1B]8;;\\x07injected\"), \"symbol must not \
      contain raw control chars from URL\" );" ]

(* ---- src/onboarding/auth/activation_key_tests.rs ---- *)

(* src/onboarding/auth/activation_key_tests.rs:9 *)
let held_enter_requires_a_fresh_confirmation_to_save_a_prefilled_api_key () =
  scenario
    [ Setup "let (mut widget, _home) = \
      tests::widget_forced_chatgpt().await;";
      Act "widget.auth_config.forced_login_method = None;";
      Setup "let enter = |kind| KeyEvent::new_with_kind(KeyCode::Enter, \
      KeyModifiers::NONE, kind);";
      Act "widget.handle_key_event(KeyCode::Up.into());";
      Act "widget.handle_key_event(enter(KeyEventKind::Press));";
      Act "widget.handle_key_event(enter(KeyEventKind::Repeat));";
      Act "widget.handle_key_event(enter(KeyEventKind::Press));";
      Act "widget.handle_key_event(KeyCode::Down.into());";
      Act "widget.handle_key_event(enter(KeyEventKind::Repeat));";
      Check "assert_eq!(widget.highlighted_mode, SignInOption::ApiKey);";
      Check "assert!(matches!( *widget.sign_in_state.read().unwrap(), \
      SignInState::PickMode ));";
      Act "widget.handle_key_event(enter(KeyEventKind::Release));";
      Act "widget.handle_key_event(enter(KeyEventKind::Press));";
      Act "{ let mut state = widget.sign_in_state.write().unwrap(); let \
      SignInState::ApiKeyEntry(input) = &mut *state else { \
      panic!(\"expected API key entry\"); }; input.value = \
      \"test-api-key\".into(); input.prepopulated_from_env = true; }";
      Setup "let (request_frame, mut frames) = \
      FrameRequester::test_channel();";
      Act "widget.request_frame = request_frame;";
      Check "assert_eq!( frames.try_recv(), \
      Err(tokio::sync::mpsc::error::TryRecvError::Empty) );";
      Check "assert!(matches!( *widget.sign_in_state.read().unwrap(), \
      SignInState::ApiKeyConfigured ));" ]

(* ---- src/onboarding/auth/headless_chatgpt_login.rs ---- *)

(* src/onboarding/auth/headless_chatgpt_login.rs:221 *)
let pending_device_code_state () =
  scenario
    [ Act "Arc::new(RwLock::new(SignInState::ChatGptDeviceCode( \
      ContinueWithDeviceCodeState::pending(request_id.to_string()), \
      )))" ]

(* src/onboarding/auth/headless_chatgpt_login.rs:228 *)
let device_code_attempt_matches_only_for_matching_request_id () =
  scenario
    [ Setup "let state = \
      SignInState::ChatGptDeviceCode(ContinueWithDeviceCodeState::pending( \
      \"request-1\".to_string(), ));";
      Check "assert_eq!(device_code_attempt_matches(&state, \"request-1\"), \
      true);";
      Check "assert_eq!(device_code_attempt_matches(&state, \"request-2\"), \
      false);";
      Check "assert_eq!( \
      device_code_attempt_matches(&SignInState::PickMode, \
      \"request-1\"), false );" ]

(* src/onboarding/auth/headless_chatgpt_login.rs:242 *)
let set_device_code_state_for_active_attempt_updates_only_when_active () =
  scenario
    [ Setup "let request_frame = crate::tui::FrameRequester::test_dummy();";
      Setup "let sign_in_state = pending_device_code_state(\"request-1\");";
      Check "assert_eq!( set_device_code_state_for_active_attempt( \
      &sign_in_state, &request_frame, \"request-1\", \
      ContinueWithDeviceCodeState::ready( \"request-1\".to_string(), \
      \"login-1\".to_string(), \
      \"https://example.com/device\".to_string(), \"ABCD-EFGH\"....";
      Check "assert!(matches!( &*sign_in_state.read().unwrap(), \
      SignInState::ChatGptDeviceCode(state) if state.login_id() == \
      Some(\"login-1\") ));";
      Setup "let sign_in_state = pending_device_code_state(\"request-2\");";
      Check "assert_eq!( set_device_code_state_for_active_attempt( \
      &sign_in_state, &request_frame, \"request-1\", \
      ContinueWithDeviceCodeState::ready( \"request-1\".to_string(), \
      \"login-1\".to_string(), \
      \"https://example.com/device\".to_string(), \"ABCD-EFGH\"....";
      Check "assert!(matches!( &*sign_in_state.read().unwrap(), \
      SignInState::ChatGptDeviceCode(state) if \
      state.login_id.is_none() ));" ]

(* src/onboarding/auth/headless_chatgpt_login.rs:287 *)
let set_device_code_error_for_active_attempt_updates_only_when_active () =
  scenario
    [ Setup "let request_frame = crate::tui::FrameRequester::test_dummy();";
      Setup "let error = Arc::new(RwLock::new(None));";
      Setup "let sign_in_state = pending_device_code_state(\"request-1\");";
      Check "assert_eq!( set_device_code_error_for_active_attempt( \
      &sign_in_state, &request_frame, &error, \"request-1\", \
      \"device code unavailable\".to_string(), ), true );";
      Check "assert!(matches!( &*sign_in_state.read().unwrap(), \
      SignInState::PickMode ));";
      Check "assert_eq!( error.read().unwrap().as_deref(), Some(\"device \
      code unavailable\") );";
      Setup "let error = Arc::new(RwLock::new(None));";
      Setup "let sign_in_state = pending_device_code_state(\"request-2\");";
      Check "assert_eq!( set_device_code_error_for_active_attempt( \
      &sign_in_state, &request_frame, &error, \"request-1\", \
      \"device code unavailable\".to_string(), ), false );";
      Check "assert!(matches!( &*sign_in_state.read().unwrap(), \
      SignInState::ChatGptDeviceCode(_) ));";
      Check "assert_eq!(*error.read().unwrap(), None);" ]

(* ---- src/onboarding/bedrock_tests.rs ---- *)

(* src/onboarding/bedrock_tests.rs:6 *)
let gov_cloud_guidance_requires_acknowledgement () =
  scenario
    [ Setup "let mut state = BedrockState::guidance();";
      Snapshot "insta::assert_snapshot!(\"gov_cloud_warning\", \
      render_visible(&state));";
      Check "assert!(!state.handle_guidance_key_event(&KeyEvent::new_with_kind( \
      KeyCode::Enter, KeyModifiers::NONE, KeyEventKind::Repeat, )));";
      Check "assert!(state.handle_guidance_key_event(&KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE)));";
      Setup "let area = Rect::new(0, 0, 72, 24);";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "state.render(area, &mut buffer, /*error*/ None);";
      Check "assert!( buffer .content .iter() .any(|cell| \
      cell.symbol().contains(GOV_CLOUD_GUIDANCE_URL)) );" ]

(* src/onboarding/bedrock_tests.rs:28 *)
let gov_cloud_guidance_scrolls_in_short_panes () =
  scenario
    [ Setup "let mut state = BedrockState::guidance();";
      Setup "let area = Rect::new(0, 0, 24, 6);";
      Setup "let initial = render_visible_at(&state, area);";
      Snapshot "insta::assert_snapshot!(\"gov_cloud_warning_short\", initial);";
      Check "// Even a one-row disclosure viewport must expose every line \
      and the link. for height in [6, 2] { let area = Rect::new(0, \
      0, 24, height); let mut seen = String::new(); for _ in 0..20 { \
      let mut buffer = Buffer::empty(area); state.render(a...";
      Act "state.handle_guidance_key_event(&KeyEvent::new(KeyCode::Down, \
      KeyModifiers::NONE));";
      Act "render_visible(&state);";
      Check "assert_eq!(render_visible_at(&state, area), initial);" ]

(* src/onboarding/bedrock_tests.rs:62 *)
let render_visible () =
  scenario
    [ Act "render_visible_at(state, Rect::new(0, 0, 72, 24))" ]

(* src/onboarding/bedrock_tests.rs:66 *)
let render_visible_at () =
  scenario
    [ Setup "let mut buffer = Buffer::empty(area);";
      Act "state.render(area, &mut buffer, /*error*/ None);";
      Setup "let mut rows = (area.top()..area.bottom()) .map(|row| { \
      (area.left()..area.right()) .map(|column| { \
      crate::terminal_hyperlinks::strip_osc8(buffer[(column, \
      row)].symbol()) }) .collect::<String>() .trim_end() \
      .to_string() }) .collect::<Vec...";
      Act "while rows.last().is_some_and(String::is_empty) { rows.pop(); \
      }";
      Act "rows.join(\"\\n\")" ]

(* src/onboarding/bedrock_tests.rs:87 *)
let discovery_prioritizes_profiles_and_groups_other_sign_in_methods () =
  scenario
    [ Setup "let discovering = \
      BedrockState::discovering(RequestId::Integer(1));";
      Snapshot "insta::assert_snapshot!(render_visible(&discovering), @r###\" \
      > Set up Amazon Bedrock Checking for existing AWS \
      credentials... \"###);";
      Setup "let mut configuring = discovering;";
      Act "configuring.view = \
      BedrockView::Configuring(RequestId::Integer(2));";
      Snapshot "insta::assert_snapshot!(render_visible(&configuring), @r###\" \
      > Set up Amazon Bedrock Setting up Amazon Bedrock... Press esc \
      to go back \"###);";
      Check "assert!( configuring \
      .handle_key_event(&KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE)) .is_none() );";
      Check "assert!(matches!( configuring.view, \
      BedrockView::Methods(BedrockMethodList::Detected) ));";
      Setup "let profile = BedrockAwsProfile { name: \
      \"engineering\".to_string(), region: \
      Some(\"us-east-2\".to_string()), };";
      Setup "let environment = BedrockEnvironmentCredential { \
      credential_type: AwsCredentialType::AccessKeys, region: \
      Some(\"us-west-2\".to_string()), };";
      Check "for (profiles, environment_credentials, expected) in [ ( \
      vec![profile.clone()], vec![environment.clone()], vec![ \
      BedrockMethod::Profile(0), BedrockMethod::Environment, \
      BedrockMethod::OtherMethods, ], ), ( vec![ profile.clone(), \
      BedrockAw...";
      Setup "let mut profile_and_bearer = \
      BedrockState::discovered(BedrockDiscoverResponse { profiles: \
      vec![profile.clone()], environment_credentials: \
      vec![BedrockEnvironmentCredential { credential_type: \
      AwsCredentialType::BedrockApiKey, region: Some...";
      Check "assert_eq!( profile_and_bearer.methods(), vec![ \
      BedrockMethod::Profile(0), BedrockMethod::Environment, \
      BedrockMethod::OtherMethods, ] );";
      Snapshot "insta::assert_snapshot!(render_visible(&profile_and_bearer), \
      @r###\" > Set up Amazon Bedrock AWS profile detected: \
      engineering Region: us-east-2 > 1. Continue with engineering \
      Use your existing AWS credentials 2. Continue with detected \
      cr...";
      Act "profile_and_bearer.select_method(BedrockMethod::OtherMethods);";
      Check "assert_eq!( profile_and_bearer.methods(), vec![ \
      BedrockMethod::ManualProfile, BedrockMethod::AccessKeys, \
      BedrockMethod::EnvironmentInstructions, BedrockMethod::ApiKey, \
      ] );";
      Snapshot "insta::assert_snapshot!(render_visible(&profile_and_bearer), \
      @r\" > Set up Amazon Bedrock Choose how you authenticate with \
      AWS. > 1. AWS profile Use AWS SSO or a named profile 2. AWS \
      access keys Enter an access key ID and secret access ke...";
      Snapshot "insta::assert_snapshot!(render_visible(&profile_state), \
      @r###\" > Set up Amazon Bedrock AWS profile detected: \
      engineering Region: us-east-2 > 1. Continue with engineering \
      Use your existing AWS credentials 2. Other AWS sign-in methods \
      Use ...";
      Snapshot "insta::assert_snapshot!(render_visible(&multiple_profiles), \
      @r###\" > Set up Amazon Bedrock Choose an AWS profile. > 1. \
      engineering us-east-2 2. production us-west-2 3. Other AWS \
      sign-in methods Use another profile, access keys, environme...";
      Snapshot "insta::assert_snapshot!(render_visible(&environment_state), \
      @r###\" > Set up Amazon Bedrock AWS credentials detected in \
      the server environment. > 1. Continue with detected \
      credentials 2. Other AWS sign-in methods Press enter to \
      continue P...";
      Snapshot "insta::assert_snapshot!(render_visible(&empty_state), @r\" > \
      Set up Amazon Bedrock No AWS credentials found. Choose how you \
      authenticate with AWS. > 1. AWS profile Use AWS SSO or a named \
      profile 2. AWS access keys Enter an access key ID a...";
      Check "assert!(visible.contains(\"Other AWS sign-in methods\"));";
      Check "assert!(visible.contains(\"Press enter to continue\"));" ]

(* src/onboarding/bedrock_tests.rs:385 *)
let credential_entries_share_region_and_keep_aws_secrets_hidden () =
  scenario
    [ Check "for (profiles, environment_credentials, method) in [ ( \
      vec![BedrockAwsProfile { name: \"engineering\".to_string(), \
      region: None, }], Vec::new(), BedrockMethod::Profile(0), ), ( \
      Vec::new(), vec![BedrockEnvironmentCredential { \
      credential_typ...";
      Setup "let mut access_keys = \
      BedrockState::discovered(BedrockDiscoverResponse { profiles: \
      Vec::new(), environment_credentials: Vec::new(), });";
      Act "access_keys.view = BedrockView::AccessKeyEntry { values: [ \
      \"AKIAEXAMPLE\".into(), \"secret-value\".into(), \
      \"session-value\".into(), ], selected_field: 1, };";
      Setup "let visible = render_visible(&access_keys);";
      Snapshot "insta::assert_snapshot!(visible, @r###\" > Set up Amazon \
      Bedrock Enter your AWS access keys. AWS access key ID: \
      AKIAEXAMPLE > AWS secret access key: •••••••••••e AWS session \
      token (optional): ••••••••••••• Press enter to continue Press \
      es...";
      Check "assert!(visible.contains(\"AKIAEXAMPLE\"));";
      Check "assert!(visible.contains(\"AWS secret access key: \
      •••••••••••e\"));";
      Check "assert!(!visible.contains(\"secret-value\"));";
      Check "assert!(!visible.contains(\"session-value\"));";
      Act "access_keys.handle_key_event(&KeyEvent::new(KeyCode::Char('x'), \
      KeyModifiers::NONE));";
      Check "assert!(render_visible(&access_keys).contains(\"AWS secret \
      access key: ••••••••••••x\"));";
      Act "access_keys.handle_key_event(&KeyEvent::new(KeyCode::Down, \
      KeyModifiers::NONE));";
      Setup "let visible = render_visible(&access_keys);";
      Snapshot "insta::assert_snapshot!(visible, @r###\" > Set up Amazon \
      Bedrock Enter your AWS access keys. AWS access key ID: \
      AKIAEXAMPLE AWS secret access key: ••••••••••••• > AWS session \
      token (optional): ••••••••••••e Press enter to continue Press \
      e...";
      Check "assert!(!visible.contains(\"secret-value\"));";
      Check "assert!(!visible.contains(\"session-value\"));";
      Check "assert_eq!( \
      access_keys.active_input_mut().unwrap().value().as_deref(), \
      Some(\"bedrock-api-key\") );";
      Snapshot "insta::assert_snapshot!(visible, @r###\" > Set up Amazon \
      Bedrock Enter your Amazon Bedrock API key. Bedrock API key: \
      ••••••••••••••y Press enter to continue Press esc to go back \
      \"###);";
      Check "assert!(!visible.contains(\"bedrock-api-key\"));";
      Check "assert!(render_visible(&access_keys).contains(\"Bedrock API \
      key: •••••••••••••••z\"));";
      Snapshot "insta::assert_snapshot!(render_visible(&access_keys), @r###\" \
      > Set up Amazon Bedrock Enter the name of your AWS profile. \
      AWS profile: engineering Press enter to continue Press esc to \
      go back \"###);";
      Snapshot "insta::assert_snapshot!(render_visible(&access_keys), @r###\" \
      > Set up Amazon Bedrock Enter the AWS Region to use with \
      Amazon Bedrock. AWS Region: us-west-1 Press enter to continue \
      Press esc to go back \"###);" ]

(* ---- src/onboarding/gateway_tests.rs ---- *)

(* src/onboarding/gateway_tests.rs:33 *)
let select_a_saved_gateway_during_sign_in () =
  scenario
    [ Setup "let (mut widget, home) = \
      super::tests::widget_forced_chatgpt().await;";
      Act "widget.auth_config.forced_login_method = None;";
      Act "widget.bedrock_setup_enabled = true;";
      Act "widget.gcp_setup_enabled = true;";
      Act "widget.gateway_setup_enabled = true;";
      Act "widget.handle_key_event(KeyCode::Char('3').into());";
      Snapshot "insta::assert_snapshot!(\"gateway_sign_in_menu\", \
      screen(&widget, /*height*/ 8));";
      Act "widget.handle_key_event(KeyCode::Char('4').into());";
      Act "widget.advance_gateway_request().await;";
      Snapshot "insta::assert_snapshot!(\"gateway_empty_picker\", \
      screen(&widget, /*height*/ 8));";
      Act "widget.handle_key_event(KeyCode::Esc.into());";
      Setup "let managed = home.path().join(\"managed_config.toml\");";
      Act "std::fs::write(&managed, \"model_provider = 'openai'\")?;";
      Act "widget.handle_key_event(KeyCode::Char('4').into());";
      Act "widget.advance_gateway_request().await;";
      Setup "let error = screen(&widget, /*height*/ 8);";
      Check "assert!(error.contains(\"configuration policy\"));";
      Snapshot "insta::assert_snapshot!(\"gateway_load_error\", error);";
      Snapshot "insta::assert_snapshot!(\"gateway_saved_picker\", \
      screen(&widget, /*height*/ 8));";
      Check "assert!(matches!(widget.get_step_state(), \
      StepState::Complete));";
      Snapshot "insta::assert_snapshot!(screen(&widget, /*height*/ 4), @\"✓ \
      Custom provider configured\");";
      Check "assert_eq!(saved[\"model_provider\"].as_str(), \
      Some(\"office\"));" ]

(* src/onboarding/gateway_tests.rs:79 *)
let create_highlights_the_saved_gateway_until_explicitly_selected () =
  scenario
    [ Setup "let (mut widget, home) = \
      super::tests::widget_forced_chatgpt().await;";
      Act "widget.auth_config.forced_login_method = None;";
      Act "widget.bedrock_setup_enabled = true;";
      Act "widget.gcp_setup_enabled = true;";
      Act "widget.gateway_setup_enabled = true;";
      Act "write_provider( &widget.app_server_request_handle, \
      codex_app_server_protocol::ModelProviderConfigWriteParams { \
      settings: \
      ProviderSettingsPatch::CustomGateway(CustomGatewaySettingsParams \
      { name: Some(\"Office\".into()), base_url: Some(Some(...";
      Act "widget.handle_key_event(KeyCode::Char('3').into());";
      Act "widget.handle_key_event(KeyCode::Char('4').into());";
      Act "widget.advance_gateway_request().await;";
      Act "widget.handle_key_event(KeyCode::Down.into());";
      Act "widget.handle_key_event(KeyCode::Enter.into());";
      Snapshot "insta::assert_snapshot!(screen(&widget, /*height*/ 12), @r\" \
      Create a custom provider or gateway › Name* Team gateway Base \
      URL* https://gateway.example/v1 API key variable $TEAM_API_KEY \
      Save * Required Enter the environment variable name ...";
      Act "widget.handle_paste(\"Team\\r\\nga\\tteway\".into());";
      Act "widget.handle_key_event(KeyCode::Down.into());";
      Act "widget.handle_paste(\"https://team.example.test/v1?\".into());";
      Act "widget.handle_key_event(KeyCode::Down.into());";
      Snapshot "insta::assert_snapshot!(\"gateway_save_focused_short\", \
      screen(&widget, /*height*/ 4));";
      Snapshot "insta::assert_snapshot!(\"gateway_save_error_short\", \
      screen(&widget, /*height*/ 4));";
      Snapshot "insta::assert_snapshot!(\"gateway_validation_retry\", \
      screen(&widget, /*height*/ 8));";
      Check "assert_eq!(widget.error_message(), None);";
      Check "assert!(matches!(widget.get_step_state(), \
      StepState::InProgress));";
      Snapshot "insta::assert_snapshot!(\"gateway_created_picker\", \
      screen(&widget, /*height*/ 8));" ]

(* src/onboarding/gateway_tests.rs:184 *)
let gateway_oauth_displays_the_browser_link_and_retry_action () =
  scenario
    [ Setup "let (widget, _home) = \
      super::tests::widget_forced_chatgpt().await;";
      Act "*widget.sign_in_state.write().unwrap() = \
      SignInState::GatewayOAuth { provider_id: \"office\".into(), \
      url: None, };";
      Snapshot "insta::assert_snapshot!(screen(&widget, /*height*/ 1), \
      @\"Starting gateway sign-in…\");";
      Act "*widget.sign_in_state.write().unwrap() = \
      SignInState::GatewayOAuth { provider_id: \"office\".into(), \
      url: Some(\"https://office.example.test/authorize\".into()), \
      };";
      Snapshot "insta::assert_snapshot!(\"gateway_oauth_browser\", \
      screen(&widget, /*height*/ 4));";
      Act "*widget.sign_in_state.write().unwrap() = \
      SignInState::GatewayOAuthFailed { provider_id: \
      \"office\".into(), message: \"Gateway sign-in \
      expired.\".into(), };";
      Snapshot "insta::assert_snapshot!(\"gateway_oauth_failed\", \
      screen(&widget, /*height*/ 4));" ]

(* ---- src/onboarding/gcp_tests.rs ---- *)

(* src/onboarding/gcp_tests.rs:17 *)
let gcp_menu_gating_and_setup_flow () =
  scenario
    [ Setup "let (mut widget, home) = \
      super::tests::widget_forced_chatgpt().await;";
      Act "widget.auth_config.forced_login_method = None;";
      Act "widget.handle_sign_in_option(SignInOption::Gcp);";
      Check "assert!(matches!( &*widget.sign_in_state.read().unwrap(), \
      SignInState::PickMode ));";
      Snapshot "let snapshot = |widget: &AuthModeWidget, name: &str, area: \
      Rect| { let mut terminal = \
      crate::custom_terminal::Terminal::with_options( \
      crate::test_backend::VT100Backend::new(area.width, \
      area.height), ) .unwrap(); terminal.set_viewport_are...";
      Act "snapshot( &widget, \
      \"sign_in_menu_short_without_cloud_wizards\", Rect::new(0, 0, \
      76, 8), );";
      Setup "let press = |key| KeyEvent::new(key, KeyModifiers::NONE);";
      Act "widget.gcp_setup_enabled = \
      Feature::GcpSetupWizard.default_enabled();";
      Act "widget.handle_key_event(press(KeyCode::Char('3')));";
      Check "assert_eq!( widget.displayed_sign_in_options(), \
      vec![SignInOption::ApiKey, SignInOption::Gcp] );";
      Act "widget.bedrock_setup_enabled = true;";
      Act "widget.handle_key_event(KeyEvent::new_with_kind( \
      KeyCode::Char('3'), KeyModifiers::NONE, KeyEventKind::Repeat, \
      ));";
      Check "assert_eq!(widget.highlighted_mode, SignInOption::ApiKey);";
      Check "assert!(matches!( *widget.sign_in_state.read().unwrap(), \
      SignInState::PickMode ));";
      Act "snapshot(&widget, \"gcp_sign_in_menu\", Rect::new(0, 0, 76, \
      21));";
      Act "widget.handle_key_event(press(KeyCode::Up));";
      Check "assert_eq!(widget.highlighted_mode, \
      SignInOption::OtherMethods);";
      Check "assert_eq!( widget.displayed_sign_in_options(), \
      vec![SignInOption::ChatGpt, SignInOption::DeviceCode] );";
      Check "assert!(matches!( &*widget.sign_in_state.read().unwrap(), \
      SignInState::PickMode ));";
      Check "assert!(matches!( &*widget.sign_in_state.read().unwrap(), \
      SignInState::ChatGptDeviceCode(_) ));";
      Check "assert_eq!(widget.highlighted_mode, SignInOption::ApiKey);";
      Check "assert_eq!(widget.highlighted_mode, SignInOption::Gcp);" ]

let all_scenarios =
  [ chord_capture_instruction_snapshots ();
    chord_capture_instructions_wrap_to_narrow_panes ();
    captures_repeated_strokes_but_ignores_auto_repeat ();
    modified_escape_is_captured_as_a_chord_stroke ();
    replacing_one_list_binding_with_chord_preserves_other_alternatives ();
    physical_cancel_capture_warns_and_allows_another_list_key ();
    capture_preserves_unicode_keys_without_a_list_cancellation_conflict ();
    formatting_character_capture_keeps_the_view_open ();
    show_delayed_hint_for_test ();
    child_menus ();
    render_menu ();
    child_menu_hints_and_actions_follow_configured_list_bindings ();
    disabled_reason_wraps_in_the_description_column ();
    tabs_and_search_keep_production_picker_geometry_stable ();
    opens_login_browser_for_local_app_servers ();
    login_can_complete_while_browser_is_opening ();
    widget_forced_chatgpt ();
    api_key_entry_snapshots ();
    api_key_flow_disabled_when_chatgpt_forced ();
    bedrock_option_requires_feature_and_api_login_permission ();
    saving_api_key_is_blocked_when_chatgpt_forced ();
    existing_non_oauth_chatgpt_login_counts_as_signed_in ();
    cancel_active_attempt_resets_browser_login_state ();
    cancel_active_attempt_notifies_device_code_login ();
    collect_osc8_chars ();
    continue_in_browser_preserves_long_link_and_footer_at_narrow_width ();
    chatgpt_success_message_renders_osc8_hyperlinks ();
    auth_widget_suppresses_animations_when_device_code_is_visible ();
    auth_widget_suppresses_animations_while_requesting_device_code ();
    device_code_login_completion_advances_to_success_message ();
    mark_url_hyperlink_wraps_cyan_underlined_cells ();
    mark_url_hyperlink_sanitizes_control_chars ();
    held_enter_requires_a_fresh_confirmation_to_save_a_prefilled_api_key ();
    pending_device_code_state ();
    device_code_attempt_matches_only_for_matching_request_id ();
    set_device_code_state_for_active_attempt_updates_only_when_active ();
    set_device_code_error_for_active_attempt_updates_only_when_active ();
    gov_cloud_guidance_requires_acknowledgement ();
    gov_cloud_guidance_scrolls_in_short_panes ();
    render_visible ();
    render_visible_at ();
    discovery_prioritizes_profiles_and_groups_other_sign_in_methods ();
    credential_entries_share_region_and_keep_aws_secrets_hidden ();
    select_a_saved_gateway_during_sign_in ();
    create_highlights_the_saved_gateway_until_explicitly_selected ();
    gateway_oauth_displays_the_browser_link_and_retry_action ();
    gcp_menu_gating_and_setup_flow () ]

(* ---- executable semantic pins ---- *)
let keymap_setup_onboarding_auth_pin =
  let module O = Codex_onboarding_auth_trust in
  O.welcome_shows_animation ~width:64 ~height:41
    ~animations_enabled:true
  && not
       (O.welcome_shows_animation ~width:63 ~height:41
          ~animations_enabled:true)
  && not
       (O.welcome_shows_animation ~width:64 ~height:40
          ~animations_enabled:true)
  && O.onboarding_key_action "ctrl-c" = Some `Quit
  && O.api_key_disabled_message = "API key login is disabled."
