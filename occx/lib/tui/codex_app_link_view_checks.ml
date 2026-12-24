(* App-link view checks: body transcription.
   Upstream: src/bottom_pane/app_link_view.rs
   at 52baeae (26 declarations), as ordered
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

(* ---- src/bottom_pane/app_link_view.rs ---- *)

(* src/bottom_pane/app_link_view.rs:950 *)
let suggestion_target () =
  scenario
    [ Act "AppLinkElicitationTarget { thread_id: \
      ThreadId::try_from(\"00000000-0000-0000-0000-000000000001\") \
      .expect(\"valid thread id\"), server_name: \
      \"codex_apps\".to_string(), request_id: \
      AppServerRequestId::String(\"request-1\".to_string()), }" ]

(* src/bottom_pane/app_link_view.rs:959 *)
let generic_url_target () =
  scenario
    [ Act "AppLinkElicitationTarget { thread_id: \
      ThreadId::try_from(\"00000000-0000-0000-0000-000000000002\") \
      .expect(\"valid thread id\"), server_name: \
      \"payments\".to_string(), request_id: \
      AppServerRequestId::String(\"request-2\".to_string()), }" ]

(* src/bottom_pane/app_link_view.rs:968 *)
let auth_url_request () =
  scenario
    [ Act "codex_app_server_protocol::McpServerElicitationRequest::Url { meta: \
      Some(serde_json::json!({ \"_codex_apps\": { \
      \"connector_auth_failure\": { \"is_auth_failure\": true, \
      \"connector_id\": \"connector_calendar\", \"connector_name\": \
      \"Google Calendar\", ..." ]

(* src/bottom_pane/app_link_view.rs:986 *)
let codex_apps_auth_url_elicitation_builds_auth_app_link_params () =
  scenario
    [ Setup "let target = suggestion_target();";
      Setup "let request = \
      auth_url_request(\"https://chatgpt.com/apps/google-calendar/connector_calendar\");";
      Setup "let params = AppLinkViewParams::from_url_app_server_request( \
      target.thread_id, &target.server_name, None, \
      target.request_id.clone(), &request, ) .expect(\"expected auth app \
      link params\");";
      Check "assert_eq!(params.app_id, \"connector_calendar\");";
      Check "assert_eq!(params.title, \"Google Calendar\");";
      Check "assert_eq!( params.url, \
      \"https://chatgpt.com/apps/google-calendar/connector_calendar\" );";
      Check "assert_eq!(params.suggestion_type, \
      Some(AppLinkSuggestionType::Auth));";
      Check "assert_eq!(params.elicitation_target, Some(target));" ]

(* src/bottom_pane/app_link_view.rs:1011 *)
let non_codex_apps_url_elicitation_builds_generic_app_link_params () =
  scenario
    [ Setup "let target = generic_url_target();";
      Setup "let request = \
      codex_app_server_protocol::McpServerElicitationRequest::Url { \
      meta: None, message: \"Review the payment details to \
      continue.\".to_string(), url: \
      \"https://payments.example/checkout/123\".to_string(), \
      elicitation_id: \"payment-12 ...";
      Setup "let params = AppLinkViewParams::from_url_app_server_request( \
      target.thread_id, &target.server_name, None, \
      target.request_id.clone(), &request, ) .expect(\"expected generic \
      URL app link params\");";
      Check "assert_eq!( params, AppLinkViewParams { app_id: \
      \"payment-123\".to_string(), title: \"Action \
      required\".to_string(), description: Some(\"Server: \
      payments\".to_string()), instructions: \"Complete the requested \
      action in your browser, then return ..." ]

(* src/bottom_pane/app_link_view.rs:1048 *)
let codex_apps_auth_url_elicitation_rejects_untrusted_urls () =
  scenario
    [ Setup "let target = suggestion_target();";
      Check "for url in [ \
      \"http://chatgpt.com/apps/google-calendar/connector_calendar\", \
      \"https://user:pass@chatgpt.com/apps/google-calendar/connector_calendar\", \
      \"https://chatgpt.com.evil.example/apps/google-calendar/connector_calendar\", \
      \"https://evil ..." ]

(* src/bottom_pane/app_link_view.rs:1069 *)
let generic_url_elicitation_rejects_untrusted_urls () =
  scenario
    [ Setup "let target = generic_url_target();";
      Check "for url in [ \"http://payments.example/checkout/123\", \
      \"https://user:pass@payments.example/checkout/123\", ] { let \
      request = \
      codex_app_server_protocol::McpServerElicitationRequest::Url { \
      meta: None, message: \"Review the payment details to c ..." ]

(* src/bottom_pane/app_link_view.rs:1118 *)
let installed_app_has_toggle_action () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = AppLinkView::new( AppLinkViewParams { app_id: \
      \"connector_1\".to_string(), title: \"Notion\".to_string(), \
      description: None, instructions: \"Manage app\".to_string(), url: \
      \"https://example.test/notion\".to_string(), is_installed: tru ...";
      Check "assert_eq!( view.action_labels(), vec![\"Manage on ChatGPT\", \
      \"Disable app\", \"Back\"] );" ]

(* src/bottom_pane/app_link_view.rs:1144 *)
let regular_app_link_does_not_require_terminal_title_action () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = AppLinkView::new( AppLinkViewParams { app_id: \
      \"connector_1\".to_string(), title: \"Notion\".to_string(), \
      description: None, instructions: \"Manage app\".to_string(), url: \
      \"https://example.test/notion\".to_string(), is_installed: tru ...";
      Check "assert!(!view.terminal_title_requires_action());" ]

(* src/bottom_pane/app_link_view.rs:1167 *)
let tool_suggestion_requires_terminal_title_action () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = AppLinkView::new( AppLinkViewParams { app_id: \
      \"connector_google_calendar\".to_string(), title: \"Google \
      Calendar\".to_string(), description: Some(\"Plan events and \
      schedules.\".to_string()), instructions: \"Enable this app to use \
      it ...";
      Check "assert!(view.terminal_title_requires_action());" ]

(* src/bottom_pane/app_link_view.rs:1190 *)
let horizontal_list_keys_move_action_selection () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = AppLinkView::new( AppLinkViewParams { app_id: \
      \"connector_1\".to_string(), title: \"Notion\".to_string(), \
      description: None, instructions: \"Manage app\".to_string(), url: \
      \"https://example.test/notion\".to_string(), is_installed: ...";
      Check "assert_eq!(view.selected_action, 0);";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('l'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!(view.selected_action, 1);";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('h'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!(view.selected_action, 0);" ]

(* src/bottom_pane/app_link_view.rs:1217 *)
let remapped_horizontal_list_keys_control_action_selection () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut list_keymap = \
      crate::keymap::RuntimeKeymap::default_list();";
      Act "list_keymap.move_left = vec![key_hint::plain(KeyCode::Char('x'))];";
      Act "list_keymap.move_right = vec![key_hint::plain(KeyCode::Char('z'))];";
      Setup "let mut view = AppLinkView::new_with_keymap( AppLinkViewParams { \
      app_id: \"connector_1\".to_string(), title: \
      \"Notion\".to_string(), description: None, instructions: \"Manage \
      app\".to_string(), url: \
      \"https://example.test/notion\".to_string(), i ...";
      Check "assert_eq!(view.selected_action, 0);";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('l'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(view.selected_action, 0);";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Right, \
      KeyModifiers::NONE));";
      Check "assert_eq!(view.selected_action, 0);";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('z'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(view.selected_action, 1);";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('h'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(view.selected_action, 1);";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Left, \
      KeyModifiers::NONE));";
      Check "assert_eq!(view.selected_action, 1);";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('x'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(view.selected_action, 0);" ]

(* src/bottom_pane/app_link_view.rs:1258 *)
let toggle_action_sends_set_app_enabled_and_updates_label () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = AppLinkView::new( AppLinkViewParams { app_id: \
      \"connector_1\".to_string(), title: \"Notion\".to_string(), \
      description: None, instructions: \"Manage app\".to_string(), url: \
      \"https://example.test/notion\".to_string(), is_installed: ...";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('2'), \
      KeyModifiers::NONE));";
      Check "match rx.try_recv() { Ok(AppEvent::SetAppEnabled { id, enabled }) \
      => { assert_eq!(id, \"connector_1\"); assert!(!enabled); } \
      Ok(other) => panic!(\"unexpected app event: {other:?}\"), Err(err) \
      => panic!(\"missing app event: {err}\"), } assert_e ..." ]

(* src/bottom_pane/app_link_view.rs:1295 *)
let generic_url_elicitation_resolves_without_connector_refresh () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let target = generic_url_target();";
      Setup "let request = \
      codex_app_server_protocol::McpServerElicitationRequest::Url { \
      meta: None, message: \"Review the payment details to \
      continue.\".to_string(), url: \
      \"https://payments.example/checkout/123\".to_string(), \
      elicitation_id: \"payment-12 ...";
      Setup "let params = AppLinkViewParams::from_url_app_server_request( \
      target.thread_id, &target.server_name, None, \
      target.request_id.clone(), &request, ) .expect(\"expected generic \
      URL app link params\");";
      Setup "let mut view = AppLinkView::new(params, tx);";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match rx.try_recv() { Ok(AppEvent::OpenUrlInBrowser { url }) => { \
      assert_eq!(url, \"https://payments.example/checkout/123\"); } \
      Ok(other) => panic!(\"unexpected app event: {other:?}\"), Err(err) \
      => panic!(\"missing app event: {err}\"), } asser ...";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match rx.try_recv() { Ok(AppEvent::SubmitThreadOp { thread_id, op \
      }) => { assert_eq!(thread_id, target.thread_id); assert_eq!( op, \
      Op::ResolveElicitation { server_name: \"payments\".to_string(), \
      request_id: AppServerRequestId::String(\"requ ...";
      Check "assert!(view.is_complete());" ]

(* src/bottom_pane/app_link_view.rs:1348 *)
let install_confirmation_does_not_split_long_url_like_token_without_scheme () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let url_like = \
      \"example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890\";";
      Setup "let mut view = AppLinkView::new( AppLinkViewParams { app_id: \
      \"connector_1\".to_string(), title: \"Notion\".to_string(), \
      description: None, instructions: \"Manage app\".to_string(), url: \
      url_like.to_string(), is_installed: true, is_enabled: tr ...";
      Act "view.screen = AppLinkScreen::InstallConfirmation;";
      Setup "let rendered: Vec<String> = view .content_lines( 40) .into_iter() \
      .map(|line| { line.spans .into_iter() .map(|span| \
      span.content.into_owned()) .collect::<String>() }) .collect();";
      Check "assert_eq!( rendered .iter() .filter(|line| \
      line.contains(url_like)) .count(), 1, \"expected full URL-like \
      token in one rendered line, got: {rendered:?}\" );" ]

(* src/bottom_pane/app_link_view.rs:1392 *)
let install_confirmation_render_keeps_url_tail_visible_when_narrow () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let url = \
      \"https://example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890/artifacts/reports/performance/summary/detail/with/a/very/long/path/tail42\";";
      Setup "let mut view = AppLinkView::new( AppLinkViewParams { app_id: \
      \"connector_1\".to_string(), title: \"Notion\".to_string(), \
      description: None, instructions: \"Manage app\".to_string(), url: \
      url.to_string(), is_installed: true, is_enabled: true, s ...";
      Act "view.screen = AppLinkScreen::InstallConfirmation;";
      Setup "let width: u16 = 36;";
      Setup "let height = view.desired_height(width);";
      Setup "let area = Rect::new(0, 0, width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf);";
      Setup "let rendered_blob = (0..area.height) .map(|y| { (0..area.width) \
      .map(|x| { let symbol = buf[(x, y)].symbol(); if symbol.is_empty() \
      { ' ' } else { crate::terminal_hyperlinks::strip_osc8(symbol) \
      .chars() .next() .unwrap_or(' ') } }) .colle ...";
      Check "assert!( rendered_blob.contains(\"tail42\"), \"expected wrapped \
      setup URL tail to remain visible in narrow pane, \
      got:\\n{rendered_blob}\" );" ]

(* src/bottom_pane/app_link_view.rs:1445 *)
let install_tool_suggestion_resolves_elicitation_after_confirmation () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = AppLinkView::new( AppLinkViewParams { app_id: \
      \"connector_google_calendar\".to_string(), title: \"Google \
      Calendar\".to_string(), description: Some(\"Plan events and \
      schedules.\".to_string()), instructions: \"Install this app in y \
      ...";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match rx.try_recv() { Ok(AppEvent::OpenUrlInBrowser { url }) => { \
      assert_eq!(url, \
      \"https://example.test/google-calendar\".to_string()); } Ok(other) \
      => panic!(\"unexpected app event: {other:?}\"), Err(err) => \
      panic!(\"missing app event: {err} ...";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match rx.try_recv() { Ok(AppEvent::RefreshConnectors { \
      force_refetch }) => { assert!(force_refetch); } Ok(other) => \
      panic!(\"unexpected app event: {other:?}\"), Err(err) => \
      panic!(\"missing app event: {err}\"), } match rx.try_recv() { \
      Ok(App ..." ]

(* src/bottom_pane/app_link_view.rs:1503 *)
let declined_tool_suggestion_resolves_elicitation_decline () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = AppLinkView::new( AppLinkViewParams { app_id: \
      \"connector_google_calendar\".to_string(), title: \"Google \
      Calendar\".to_string(), description: None, instructions: \"Install \
      this app in your browser, then return here.\".to_string( ...";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('2'), \
      KeyModifiers::NONE));";
      Check "match rx.try_recv() { Ok(AppEvent::SubmitThreadOp { thread_id, op \
      }) => { assert_eq!(thread_id, suggestion_target().thread_id); \
      assert_eq!( op, Op::ResolveElicitation { server_name: \
      \"codex_apps\".to_string(), request_id: AppServerRequestI ..." ]

(* src/bottom_pane/app_link_view.rs:1545 *)
let enable_tool_suggestion_resolves_elicitation_after_enable () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = AppLinkView::new( AppLinkViewParams { app_id: \
      \"connector_google_calendar\".to_string(), title: \"Google \
      Calendar\".to_string(), description: Some(\"Plan events and \
      schedules.\".to_string()), instructions: \"Enable this app to us \
      ...";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('2'), \
      KeyModifiers::NONE));";
      Check "match rx.try_recv() { Ok(AppEvent::SetAppEnabled { id, enabled }) \
      => { assert_eq!(id, \"connector_google_calendar\"); \
      assert!(enabled); } Ok(other) => panic!(\"unexpected app event: \
      {other:?}\"), Err(err) => panic!(\"missing app event: {err}\" ..." ]

(* src/bottom_pane/app_link_view.rs:1595 *)
let resolved_tool_suggestion_dismisses_matching_view () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = AppLinkView::new( AppLinkViewParams { app_id: \
      \"connector_google_calendar\".to_string(), title: \"Google \
      Calendar\".to_string(), description: Some(\"Plan events and \
      schedules.\".to_string()), instructions: \"Enable this app to us \
      ...";
      Check "assert!( \
      view.dismiss_app_server_request(&ResolvedAppServerRequest::McpElicitation \
      { server_name: \"codex_apps\".to_string(), request_id: \
      AppServerRequestId::String(\"request-1\".to_string()), }) );";
      Check "assert!(view.is_complete());" ]

(* src/bottom_pane/app_link_view.rs:1624 *)
let resolved_tool_suggestion_ignores_non_matching_request () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = AppLinkView::new( AppLinkViewParams { app_id: \
      \"connector_google_calendar\".to_string(), title: \"Google \
      Calendar\".to_string(), description: Some(\"Plan events and \
      schedules.\".to_string()), instructions: \"Enable this app to us \
      ...";
      Check "assert!( \
      !view.dismiss_app_server_request(&ResolvedAppServerRequest::McpElicitation \
      { server_name: \"other_server\".to_string(), request_id: \
      AppServerRequestId::String(\"request-1\".to_string()), }) );";
      Check "assert!(!view.is_complete());" ]

(* src/bottom_pane/app_link_view.rs:1653 *)
let install_suggestion_with_reason_snapshot () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = AppLinkView::new( AppLinkViewParams { app_id: \
      \"connector_google_calendar\".to_string(), title: \"Google \
      Calendar\".to_string(), description: Some(\"Plan events and \
      schedules.\".to_string()), instructions: \"Install this app in \
      your  ...";
      Check "assert_snapshot!( \
      \"app_link_view_install_suggestion_with_reason\", render_snapshot( \
      &view, Rect::new(0, 0, 72, view.desired_height( 72)) ) );" ]

(* src/bottom_pane/app_link_view.rs:1682 *)
let enable_suggestion_with_reason_snapshot () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = AppLinkView::new( AppLinkViewParams { app_id: \
      \"connector_google_calendar\".to_string(), title: \"Google \
      Calendar\".to_string(), description: Some(\"Plan events and \
      schedules.\".to_string()), instructions: \"Enable this app to use \
      it ...";
      Check "assert_snapshot!( \
      \"app_link_view_enable_suggestion_with_reason\", render_snapshot( \
      &view, Rect::new(0, 0, 72, view.desired_height( 72)) ) );" ]

(* src/bottom_pane/app_link_view.rs:1711 *)
let auth_suggestion_with_reason_snapshot () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let view = AppLinkView::new( AppLinkViewParams { app_id: \
      \"connector_google_calendar\".to_string(), title: \"Google \
      Calendar\".to_string(), description: None, instructions: \"Sign in \
      to this app in your browser, then return here.\".to_string() ...";
      Check "assert_snapshot!( \"app_link_view_auth_suggestion_with_reason\", \
      render_snapshot( &view, Rect::new(0, 0, 72, view.desired_height( \
      72)) ) );" ]

(* src/bottom_pane/app_link_view.rs:1741 *)
let generic_url_elicitation_snapshot () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let target = generic_url_target();";
      Setup "let request = \
      codex_app_server_protocol::McpServerElicitationRequest::Url { \
      meta: None, message: \"Review the payment details to \
      continue.\".to_string(), url: \
      \"https://payments.example/checkout/123\".to_string(), \
      elicitation_id: \"payment-12 ...";
      Setup "let params = AppLinkViewParams::from_url_app_server_request( \
      target.thread_id, &target.server_name, Some(\"env-b\"), \
      target.request_id.clone(), &request, ) .expect(\"expected generic \
      URL app link params\");";
      Setup "let view = AppLinkView::new(params, tx);";
      Check "assert_snapshot!( \"app_link_view_generic_url_elicitation\", \
      render_snapshot( &view, Rect::new(0, 0, 72, view.desired_height( \
      72)) ) );" ]

(* src/bottom_pane/app_link_view.rs:1771 *)
let generic_url_elicitation_confirmation_snapshot () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let target = generic_url_target();";
      Setup "let request = \
      codex_app_server_protocol::McpServerElicitationRequest::Url { \
      meta: None, message: \"Enter code ABCD-1234 to confirm the \
      payment.\".to_string(), url: \
      \"https://payments.example/checkout/123\".to_string(), \
      elicitation_id: \"payme ...";
      Setup "let params = AppLinkViewParams::from_url_app_server_request( \
      target.thread_id, &target.server_name, None, \
      target.request_id.clone(), &request, ) .expect(\"expected generic \
      URL app link params\");";
      Setup "let mut view = AppLinkView::new(params, tx);";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_snapshot!( \
      \"app_link_view_generic_url_elicitation_confirmation\", \
      render_snapshot( &view, Rect::new(0, 0, 72, view.desired_height( \
      72)) ) );" ]

let all_scenarios =
  [ suggestion_target ();
    generic_url_target ();
    auth_url_request ();
    codex_apps_auth_url_elicitation_builds_auth_app_link_params ();
    non_codex_apps_url_elicitation_builds_generic_app_link_params ();
    codex_apps_auth_url_elicitation_rejects_untrusted_urls ();
    generic_url_elicitation_rejects_untrusted_urls ();
    installed_app_has_toggle_action ();
    regular_app_link_does_not_require_terminal_title_action ();
    tool_suggestion_requires_terminal_title_action ();
    horizontal_list_keys_move_action_selection ();
    remapped_horizontal_list_keys_control_action_selection ();
    toggle_action_sends_set_app_enabled_and_updates_label ();
    generic_url_elicitation_resolves_without_connector_refresh ();
    install_confirmation_does_not_split_long_url_like_token_without_scheme ();
    install_confirmation_render_keeps_url_tail_visible_when_narrow ();
    install_tool_suggestion_resolves_elicitation_after_confirmation ();
    declined_tool_suggestion_resolves_elicitation_decline ();
    enable_tool_suggestion_resolves_elicitation_after_enable ();
    resolved_tool_suggestion_dismisses_matching_view ();
    resolved_tool_suggestion_ignores_non_matching_request ();
    install_suggestion_with_reason_snapshot ();
    enable_suggestion_with_reason_snapshot ();
    auth_suggestion_with_reason_snapshot ();
    generic_url_elicitation_snapshot ();
    generic_url_elicitation_confirmation_snapshot () ]

(* ---- executable semantic pins ---- *)
(* External-url validation (app_link_view.rs): https,
   host, no credentials, ChatGPT host gate. *)
let app_link_view_pin =
  let module A = Codex_bottom_pane_request_input in
  A.validate_external_url
    "https://chatgpt.com/apps/google-calendar/connector_calendar"
    ~require_chatgpt_host:true
  <> None
  && A.validate_external_url "https://example.com/x"
       ~require_chatgpt_host:true
     = None
  && A.validate_external_url "https://example.com/x"
       ~require_chatgpt_host:false
     <> None
  && A.validate_external_url "http://chatgpt.com/x"
       ~require_chatgpt_host:false
     = None
  && A.validate_external_url "https://user:pw@chatgpt.com/x"
       ~require_chatgpt_host:false
     = None
  && A.is_allowed_chatgpt_auth_host "Sub.ChatGPT.com"
  && not (A.is_allowed_chatgpt_auth_host "evilchatgpt.com")
