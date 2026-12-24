(* Hooks browser, elicitation consent, memories settings and mentions checks: body transcription.
   Upstream:
   src/bottom_pane/hooks_browser_render_tests.rs (2),
   src/bottom_pane/hooks_browser_view.rs (30),
   src/bottom_pane/mcp_server_elicitation_consent_tests.rs (1),
   src/bottom_pane/memories_settings_view_tests.rs (1),
   src/bottom_pane/mentions_v2/render_tests.rs (6),
   src/bottom_pane/mentions_v2/search_catalog.rs (4) at 52baeae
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

(* ---- src/bottom_pane/hooks_browser_render_tests.rs ---- *)

(* src/bottom_pane/hooks_browser_render_tests.rs:24 *)
let wide_titles_preserve_reverse_video_selection_and_dim_index () =
  scenario
    [ Setup "let style = Style::default() .fg(Color::Reset) \
      .bg(Color::Reset) .bold() .not_dim() .reversed();";
      Setup "let row = Line::from(vec![ \"› [x] \".into(), \" 1\".dim(), \" \
      检查 🦀 shell commands\".into(), ]) .style(style);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, \
      /*height*/ 1, );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "render_line_rows(area, &mut buf, vec![row], ScrollState::new());";
      Check "assert_eq!( buf.content .iter() .map(|cell| (cell.fg, cell.bg, \
      cell.modifier.contains(Modifier::REVERSED))) .collect::<Vec<_>>(), \
      vec![(Color::Reset, Color::Reset, true); usize::from(area.width)] );";
      Check "assert!(buf[(7, 0)].modifier.contains(Modifier::DIM));";
      Check "assert!(!buf[(10, 0)].modifier.contains(Modifier::DIM));";
      Check "assert_eq!(buf[(10, 0)].symbol(), \"检\");" ]

(* src/bottom_pane/hooks_browser_render_tests.rs:57 *)
let wrapped_hook_command_preserves_the_complete_url_destination () =
  scenario
    [ Setup "let url = \"https:";
      Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut url_hook = hook( \"path:review\", \
      HookEventName::PreToolUse, HookSource::User, /*plugin_id*/ None, \
      &format!(\"curl {url}\"), /*enabled*/ true, /*is_managed*/ false, \
      /*display_order*/ 0, );";
      Act "url_hook.source_path = test_path_buf(\"/tmp/h.json\").abs();";
      Setup "let mut view = HooksBrowserView::new( vec![url_hook], \
      Vec::new(), Vec::new(), AppEventSender::new(tx_raw), );";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "for detail in view.detail_lines(HookEventName::PreToolUse, \
      /*width*/ 40) { for span in detail.line.spans { assert_eq!(span.style, \
      Style::default(), \"{}\", span.content); } }";
      Setup "let buf = render_buffer(&view, /*width*/ 44);";
      Setup "let linked = buf .content .iter() .filter(|cell| \
      cell.symbol().contains(\"\\x1b]8;;\")) .map(|cell| { \
      assert!(cell.symbol().starts_with(&format!(\"\\x1b]8;;{url}\\x07\"))); \
      crate::terminal_hyperlinks::strip_osc8(cell.symbol()) }) \
      .collect::<Str ... }";
      Check "assert_eq!( linked, \"https: );";
      Setup "let ellipses = buf .content .iter() .filter(|cell| \
      crate::terminal_hyperlinks::strip_osc8(cell.symbol()) == \"…\") \
      .map(ratatui::buffer::Cell::symbol) .collect::<Vec<_>>();";
      Check "assert_eq!(ellipses, vec![\"…\"]);";
      Snapshot "assert_snapshot!( \"hooks_browser_wrapped_url\", \
      render_lines(&view, /*width*/ 44) );" ]

(* ---- src/bottom_pane/hooks_browser_view.rs ---- *)

(* src/bottom_pane/hooks_browser_view.rs:813 *)
let render_buffer () =
  scenario
    [ Setup "let height = view.desired_height(width);";
      Setup "let area = Rect::new(0, 0, width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf);";
      Act "buf" ]

(* src/bottom_pane/hooks_browser_view.rs:902 *)
let renders_event_browser () =
  scenario
    [ Setup "let mut view = view();";
      Snapshot "assert_snapshot!(\"hooks_browser_events\", \
      render_lines(&view, /*width*/ 112));";
      Act "view.state.selected_idx = Some(view.event_rows().len() - 1);";
      Snapshot "assert_snapshot!( \"hooks_browser_model_requests\", \
      render_lines(&view, /*width*/ 112), );";
      Act "view.keymap.accept.clear();";
      Check "assert!(!render_lines(&view, /*width*/ 112).contains(\"enter \
      details\"));" ]

(* src/bottom_pane/hooks_browser_view.rs:915 *)
let compact_hooks_keep_the_last_event_and_selection_visible () =
  scenario
    [ Setup "let mut view = view();";
      Act "view.state.selected_idx = Some(view.event_rows().len() - 1);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, \
      /*height*/ 16, );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf);";
      Setup "let text = (0..area.height) .map(|y| { (0..area.width) .map(|x| \
      buf[(x, y)].symbol()) .collect::<String>() .trim_end() .to_owned() }) \
      .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(text);";
      Setup "let selected_y = text .lines() .position(|line| \
      line.starts_with(\"› \")) .unwrap() as u16;";
      Check "assert_eq!(buf[(0, selected_y)].bg, \
      selection_style().bg.unwrap());";
      Check "assert_eq!(buf[(39, selected_y)].bg, \
      selection_style().bg.unwrap());";
      Check "assert!(text.contains(\"Interrupt\"));";
      Check "assert!(text.contains(\"Active/Installed\"));" ]

(* src/bottom_pane/hooks_browser_view.rs:945 *)
let selected_event_rows_use_the_shared_selection_style () =
  scenario
    [ Setup "let view = view();";
      Setup "let buf = render_buffer(&view, /*width*/ 112);";
      Setup "let expected = selection_style();";
      Setup "let selected_cell = buf .content .iter() .find(|cell| { let \
      style = cell.style(); cell.symbol() == \"P\" && style.fg == \
      expected.fg && style.add_modifier.contains(Modifier::BOLD) }) \
      .expect(\"selected event row should use the shared accent ... }";
      Check "assert_eq!(selected_cell.style().fg, expected.fg);" ]

(* src/bottom_pane/hooks_browser_view.rs:965 *)
let renders_event_browser_with_review_column_when_needed () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut untrusted_hook = hook( \"path:untrusted\", \
      HookEventName::PreToolUse, HookSource::User, /*plugin_id*/ None, \
      \"/tmp/pre-tool-use-check.sh\", /*enabled*/ false, /*is_managed*/ \
      false, /*display_order*/ 0, );";
      Act "untrusted_hook.trust_status = HookTrustStatus::Untrusted;";
      Setup "let view = HooksBrowserView::new( vec![untrusted_hook], \
      Vec::new(), Vec::new(), AppEventSender::new(tx_raw), );";
      Snapshot "assert_snapshot!( \
      \"hooks_browser_events_with_review_column\", render_lines(&view, \
      /*width*/ 112) );";
      Check "assert_eq!( view.event_table_lines()[1].spans[3].style.fg, \
      selection_style().fg );";
      Check "assert!( view.event_table_lines()[1].spans[3] .style \
      .add_modifier .contains(ratatui::style::Modifier::BOLD) );" ]

(* src/bottom_pane/hooks_browser_view.rs:1002 *)
let renders_event_browser_with_issues () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let view = HooksBrowserView::new( Vec::new(), vec![\"skipped \
      invalid matcher for PreToolUse\".to_string()], vec![HookErrorInfo { \
      path: test_path_buf(\"/tmp/hooks.json\"), message: \"failed to parse \
      hooks config\".to_string(), }], AppEventSende ... }";
      Snapshot "assert_snapshot!( \"hooks_browser_events_with_issues\", \
      render_lines(&view, /*width*/ 112) );" ]

(* src/bottom_pane/hooks_browser_view.rs:1021 *)
let renders_handler_browser_with_details () =
  scenario
    [ Setup "let mut view = view();";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Snapshot "assert_snapshot!(\"hooks_browser_handlers\", \
      render_lines(&view, /*width*/ 112));" ]

(* src/bottom_pane/hooks_browser_view.rs:1028 *)
let renders_handler_status_messages_with_blank_fallback () =
  scenario
    [ Setup "let mut view = view();";
      Act "view.entry.hooks[0].status_message = Some(\" 检查 🦀 shell commands \
      \".to_string());";
      Act "view.entry.hooks[1].status_message = Some(\" \\t\\n \
      \".to_string());";
      Act "view.entry.hooks[2].event_name = HookEventName::PreToolUse;";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Snapshot "assert_snapshot!( \"hooks_browser_status_messages\", \
      render_lines(&view, /*width*/ 112) );";
      Act "for (fg, bg) in [ ((230, 230, 230), (18, 20, 30)), ((32, 32, 32), \
      (255, 255, 255)), ] { \
      crate::terminal_palette::with_test_default_colors( \
      crate::terminal_probe::DefaultColors { fg, bg }, || { let buf = \
      render_buffer(&view, /*width*/ 112 ... }" ]

(* src/bottom_pane/hooks_browser_view.rs:1068 *)
let renders_mcp_tool_handler_with_server_and_tool_details () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut configured_hook = hook( \"plugin:security-scanner\", \
      HookEventName::PreToolUse, HookSource::Plugin, \
      Some(\"security-tools@openai-curated\"), \"\", /*enabled*/ true, \
      /*is_managed*/ false, /*display_order*/ 0, );";
      Act "configured_hook.handler = HookHandlerMetadata::McpTool { server: \
      \"scanner\".to_string(), tool: \"scan_file\".to_string(), }";
      Setup "let mut view = HooksBrowserView::new( vec![configured_hook], \
      Vec::new(), Vec::new(), AppEventSender::new(tx_raw), );";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Snapshot "assert_snapshot!( \"hooks_browser_mcp_tool_handler\", \
      render_lines(&view, /*width*/ 112) );" ]

(* src/bottom_pane/hooks_browser_view.rs:1100 *)
let renders_handler_additional_context_limit () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut configured_hook = hook( \"path:context-limit\", \
      HookEventName::PreToolUse, HookSource::User, /*plugin_id*/ None, \
      \"/tmp/pre-tool-use.sh\", /*enabled*/ true, /*is_managed*/ false, \
      /*display_order*/ 0, );";
      Act "configured_hook.additional_context_limit = Some(0);";
      Setup "let mut view = HooksBrowserView::new( vec![configured_hook], \
      Vec::new(), Vec::new(), AppEventSender::new(tx_raw), );";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Snapshot "assert_snapshot!( \
      \"hooks_browser_additional_context_limit\", render_lines(&view, \
      /*width*/ 112) );" ]

(* src/bottom_pane/hooks_browser_view.rs:1129 *)
let renders_untrusted_enabled_handler_as_inactive () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut untrusted_hook = hook( \"path:untrusted\", \
      HookEventName::PreToolUse, HookSource::User, /*plugin_id*/ None, \
      \"~/bin/untrusted.sh\", /*enabled*/ true, /*is_managed*/ false, \
      /*display_order*/ 0, );";
      Act "untrusted_hook.trust_status = HookTrustStatus::Untrusted;";
      Setup "let HookHandlerMetadata::Command { r#async, .. }";
      Act "= &mut untrusted_hook.handler else { panic!(\"expected command \
      hook\"); }";
      Act "*r#async = true;";
      Setup "let mut view = HooksBrowserView::new( vec![untrusted_hook], \
      Vec::new(), Vec::new(), AppEventSender::new(tx_raw), );";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Snapshot "assert_snapshot!( \
      \"hooks_browser_untrusted_enabled_handler\", render_lines(&view, \
      /*width*/ 112) );" ]

(* src/bottom_pane/hooks_browser_view.rs:1161 *)
let review_needed_handler_rows_use_warning_color () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut untrusted_hook = hook( \"path:untrusted\", \
      HookEventName::PreToolUse, HookSource::User, /*plugin_id*/ None, \
      \"~/bin/untrusted.sh\", /*enabled*/ false, /*is_managed*/ false, \
      /*display_order*/ 1, );";
      Act "untrusted_hook.trust_status = HookTrustStatus::Untrusted;";
      Setup "let mut view = HooksBrowserView::new( vec![ hook( \
      \"path:trusted\", HookEventName::PreToolUse, HookSource::User, \
      /*plugin_id*/ None, \"~/bin/trusted.sh\", /*enabled*/ true, \
      /*is_managed*/ false, /*display_order*/ 0, ), untrusted_hook, ], \
      Vec...";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_eq!( view.handler_row_lines(HookEventName::PreToolUse, \
      /*width*/ 112)[1] .style .fg, Some(Color::Yellow) );" ]

(* src/bottom_pane/hooks_browser_view.rs:1203 *)
let review_needed_handler_header_uses_warning_color () =
  scenario
    [ Check "assert_eq!( HooksBrowserView::handler_header_lines( \
      HookEventName::PreToolUse, /*review_needed_count*/ 1, )[1] .spans[0] \
      .style .fg, Some(Color::Yellow) );" ]

(* src/bottom_pane/hooks_browser_view.rs:1217 *)
let renders_managed_handler_without_toggle_hint () =
  scenario
    [ Setup "let mut view = view();";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Snapshot "assert_snapshot!( \"hooks_browser_managed_handler\", \
      render_lines(&view, /*width*/ 112) );" ]

(* src/bottom_pane/hooks_browser_view.rs:1228 *)
let renders_selected_managed_handler () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut view = HooksBrowserView::new( vec![ hook( \
      \"path:managed-1\", HookEventName::PreToolUse, HookSource::System, \
      /*plugin_id*/ None, \"/enterprise/hooks/pre-tool-use-1.sh\", \
      /*enabled*/ true, /*is_managed*/ true, /*display_order*/ 0, ),...";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Snapshot "assert_snapshot!( \
      \"hooks_browser_selected_managed_handler\", render_lines(&view, \
      /*width*/ 112) );" ]

(* src/bottom_pane/hooks_browser_view.rs:1266 *)
let renders_scrolled_handler_window () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let hooks = (0..MAX_POPUP_ROWS + 3) .map(|idx| { let mut hook = \
      hook( &format!(\"path:hook-{idx}\"), HookEventName::PreToolUse, \
      HookSource::User, /*plugin_id*/ None, \
      &format!(\"/tmp/hook-{idx}.sh\"), /*enabled*/ true, /*is_managed*/ \
      false, i ... }";
      Setup "let mut view = HooksBrowserView::new(hooks, Vec::new(), \
      Vec::new(), AppEventSender::new(tx_raw));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "for _ in 0..MAX_POPUP_ROWS + 1 { \
      view.handle_key_event(KeyEvent::from(KeyCode::Down)); }";
      Snapshot "assert_snapshot!( \"hooks_browser_scrolled_handlers\", \
      render_lines(&view, /*width*/ 112) );";
      Check "assert_eq!( view.selected_hook(HookEventName::PreToolUse) \
      .map(|hook| hook.key.as_str()), Some(\"path:hook-9\") );" ]

(* src/bottom_pane/hooks_browser_view.rs:1304 *)
let renders_command_details_with_three_line_cap () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut capped_command_hook = hook( \"path:long-command\", \
      HookEventName::PreToolUse, HookSource::User, /*plugin_id*/ None, \"one \
      two three four five six seven eight nine ten eleven twelve thirteen \
      fourteen fifteen sixteen seventeen eightee...";
      Act "capped_command_hook.source_path = \
      test_path_buf(\"/tmp/h.json\").abs();";
      Act "capped_command_hook.status_message = Some(\"Check shell commands \
      before allowing them to execute\".to_string());";
      Setup "let mut view = HooksBrowserView::new( \
      vec![capped_command_hook], Vec::new(), Vec::new(), \
      AppEventSender::new(tx_raw), );";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Snapshot "assert_snapshot!( \"hooks_browser_capped_command_details\", \
      render_lines(&view, /*width*/ 44) );" ]

(* src/bottom_pane/hooks_browser_view.rs:1333 *)
let renders_empty_handler_browser_message () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut view = HooksBrowserView::new( Vec::new(), Vec::new(), \
      Vec::new(), AppEventSender::new(tx_raw), );";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Snapshot "assert_snapshot!( \"hooks_browser_empty_handlers\", \
      render_lines(&view, /*width*/ 112) );" ]

(* src/bottom_pane/hooks_browser_view.rs:1350 *)
let managed_hooks_count_as_active () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let view = HooksBrowserView::new( vec![hook( \"path:managed\", \
      HookEventName::PreToolUse, HookSource::System, /*plugin_id*/ None, \
      \"/enterprise/hooks/pre-tool-use-check.sh\", /*enabled*/ true, \
      /*is_managed*/ true, /*display_order*/ 0, )], Ve...";
      Setup "let rows = view.event_rows();";
      Setup "let pre_tool_use = rows .into_iter() .find(|row| row.event_name \
      == HookEventName::PreToolUse) .expect(\"pre tool use row\");";
      Check "assert_eq!(pre_tool_use.installed, 1);";
      Check "assert_eq!(pre_tool_use.active, 1);" ]

(* src/bottom_pane/hooks_browser_view.rs:1379 *)
let review_needed_hooks_are_not_active () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut untrusted_hook = hook( \"path:untrusted\", \
      HookEventName::PreToolUse, HookSource::User, /*plugin_id*/ None, \
      \"/tmp/pre-tool-use-check.sh\", /*enabled*/ true, /*is_managed*/ \
      false, /*display_order*/ 0, );";
      Act "untrusted_hook.trust_status = HookTrustStatus::Untrusted;";
      Setup "let view = HooksBrowserView::new( vec![untrusted_hook], \
      Vec::new(), Vec::new(), AppEventSender::new(tx_raw), );";
      Setup "let rows = view.event_rows();";
      Setup "let pre_tool_use = rows .into_iter() .find(|row| row.event_name \
      == HookEventName::PreToolUse) .expect(\"pre tool use row\");";
      Check "assert_eq!(pre_tool_use.installed, 1);";
      Check "assert_eq!(pre_tool_use.active, 0);";
      Check "assert_eq!(pre_tool_use.needs_review, 1);" ]

(* src/bottom_pane/hooks_browser_view.rs:1411 *)
let review_needed_event_is_selected_by_default () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut untrusted_hook = hook( \"path:untrusted\", \
      HookEventName::PermissionRequest, HookSource::User, /*plugin_id*/ \
      None, \"/tmp/permission-request-check.sh\", /*enabled*/ false, \
      /*is_managed*/ false, /*display_order*/ 0, );";
      Act "untrusted_hook.trust_status = HookTrustStatus::Untrusted;";
      Setup "let view = HooksBrowserView::new( vec![untrusted_hook], \
      Vec::new(), Vec::new(), AppEventSender::new(tx_raw), );";
      Check "assert_eq!( view.selected_event(), \
      Some(HookEventName::PermissionRequest) );" ]

(* src/bottom_pane/hooks_browser_view.rs:1438 *)
let renders_review_needed_handler () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut untrusted_hook = hook( \"path:untrusted\", \
      HookEventName::PreToolUse, HookSource::User, /*plugin_id*/ None, \
      \"/tmp/pre-tool-use-check.sh\", /*enabled*/ false, /*is_managed*/ \
      false, /*display_order*/ 0, );";
      Act "untrusted_hook.trust_status = HookTrustStatus::Untrusted;";
      Setup "let mut view = HooksBrowserView::new( vec![untrusted_hook], \
      Vec::new(), Vec::new(), AppEventSender::new(tx_raw), );";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Snapshot "assert_snapshot!( \"hooks_browser_review_needed_handler\", \
      render_lines(&view, /*width*/ 112) );" ]

(* src/bottom_pane/hooks_browser_view.rs:1465 *)
let assert_unmanaged_toggle_key () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut view = HooksBrowserView::new( vec![hook( \
      \"plugin:superpowers\", HookEventName::PreToolUse, HookSource::Plugin, \
      Some(\"superpowers@openai-curated\"), \"hooks/pre-tool-use-check.sh\", \
      /*enabled*/ true, /*is_managed*/ false, /*display_or...";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "view.handle_key_event(KeyEvent::from(key_code));";
      Act "match rx.try_recv().expect(\"toggle event\") { \
      AppEvent::SetHookEnabled { key, enabled } => { assert_eq!(key, \
      \"plugin:superpowers\"); assert!(!enabled); } other => \
      panic!(\"expected hook toggle event, got {other:?}\"), }" ]

(* src/bottom_pane/hooks_browser_view.rs:1495 *)
let toggle_keys_toggle_unmanaged_handler () =
  scenario
    [ Act "for key_code in [KeyCode::Char(' '), KeyCode::Enter] { \
      assert_unmanaged_toggle_key(key_code); }" ]

(* src/bottom_pane/hooks_browser_view.rs:1502 *)
let space_does_not_toggle_managed_handler () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut view = HooksBrowserView::new( vec![hook( \
      \"path:managed\", HookEventName::PreToolUse, HookSource::System, \
      /*plugin_id*/ None, \"/enterprise/hooks/pre-tool-use-check.sh\", \
      /*enabled*/ true, /*is_managed*/ true, /*display_order*/ 0, )]...";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Char(' ')));";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/bottom_pane/hooks_browser_view.rs:1526 *)
let trust_key_trusts_review_needed_handler_without_changing_enablement () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut untrusted_hook = hook( \"path:untrusted\", \
      HookEventName::PreToolUse, HookSource::User, /*plugin_id*/ None, \
      \"/tmp/pre-tool-use-check.sh\", /*enabled*/ false, /*is_managed*/ \
      false, /*display_order*/ 0, );";
      Act "untrusted_hook.trust_status = HookTrustStatus::Untrusted;";
      Setup "let current_hash = untrusted_hook.current_hash.clone();";
      Setup "let mut view = HooksBrowserView::new( vec![untrusted_hook], \
      Vec::new(), Vec::new(), AppEventSender::new(tx_raw), );";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Char('t')));";
      Act "match rx.try_recv().expect(\"trust event\") { AppEvent::TrustHook \
      { key, current_hash: hash_to_trust, } => { assert_eq!(key, \
      \"path:untrusted\"); assert_eq!(hash_to_trust, current_hash); } other \
      => panic!(\"expected hook trust event, got {oth ... }" ]

(* src/bottom_pane/hooks_browser_view.rs:1562 *)
let trust_key_preserves_disabled_modified_handler () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut modified_hook = hook( \"path:modified\", \
      HookEventName::PreToolUse, HookSource::User, /*plugin_id*/ None, \
      \"/tmp/pre-tool-use-check.sh\", /*enabled*/ false, /*is_managed*/ \
      false, /*display_order*/ 0, );";
      Act "modified_hook.trust_status = HookTrustStatus::Modified;";
      Setup "let current_hash = modified_hook.current_hash.clone();";
      Setup "let mut view = HooksBrowserView::new( vec![modified_hook], \
      Vec::new(), Vec::new(), AppEventSender::new(tx_raw), );";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Char('t')));";
      Setup "let hook = view.entry.hooks.first().expect(\"trusted hook\");";
      Check "assert!(!hook.enabled);";
      Check "assert_eq!(hook.trust_status, HookTrustStatus::Trusted);";
      Act "match rx.try_recv().expect(\"trust event\") { AppEvent::TrustHook \
      { key, current_hash: hash_to_trust, } => { assert_eq!(key, \
      \"path:modified\"); assert_eq!(hash_to_trust, current_hash); } other \
      => panic!(\"expected hook trust event, got {othe ... }" ]

(* src/bottom_pane/hooks_browser_view.rs:1601 *)
let trust_key_on_event_page_trusts_all_review_needed_hooks () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut untrusted_hook = hook( \"path:untrusted\", \
      HookEventName::PreToolUse, HookSource::User, /*plugin_id*/ None, \
      \"/tmp/pre-tool-use-check.sh\", /*enabled*/ false, /*is_managed*/ \
      false, /*display_order*/ 0, );";
      Act "untrusted_hook.trust_status = HookTrustStatus::Untrusted;";
      Setup "let mut modified_hook = hook( \"path:modified\", \
      HookEventName::Stop, HookSource::User, /*plugin_id*/ None, \
      \"/tmp/stop-check.sh\", /*enabled*/ false, /*is_managed*/ false, \
      /*display_order*/ 1, );";
      Act "modified_hook.trust_status = HookTrustStatus::Modified;";
      Setup "let mut view = HooksBrowserView::new( vec![ untrusted_hook, \
      modified_hook, hook( \"path:trusted\", HookEventName::PreToolUse, \
      HookSource::User, /*plugin_id*/ None, \"/tmp/trusted.sh\", /*enabled*/ \
      true, /*is_managed*/ false, /*display_order*...";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Char('t')));";
      Check "assert_eq!( view.entry .hooks .iter() .map(|hook| \
      hook.trust_status) .collect::<Vec<_>>(), vec![ \
      HookTrustStatus::Trusted, HookTrustStatus::Trusted, \
      HookTrustStatus::Trusted, ] );";
      Act "match rx.try_recv().expect(\"trust event\") { \
      AppEvent::TrustHooks { updates } => assert_eq!( updates, vec![ \
      HookTrustUpdate { key: \"path:untrusted\".to_string(), current_hash: \
      \"sha256:current\".to_string(), }, HookTrustUpdate { key: \"path:m ... \
      }";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/bottom_pane/hooks_browser_view.rs:1679 *)
let escape_returns_to_the_selected_event () =
  scenario
    [ Setup "let mut view = view();";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Check "assert_eq!(view.page, HooksBrowserPage::Events);";
      Check "assert_eq!( view.selected_event(), \
      Some(HookEventName::PermissionRequest) );" ]

(* src/bottom_pane/hooks_browser_view.rs:1693 *)
let esc_routes_through_the_view () =
  scenario
    [ Check "assert!(view().prefer_esc_to_handle_key_event());" ]

(* ---- src/bottom_pane/mcp_server_elicitation_consent_tests.rs ---- *)

(* src/bottom_pane/mcp_server_elicitation_consent_tests.rs:12 *)
let text_fields_cannot_accept_through_ambiguous_control_bindings () =
  scenario
    [ Act "for action in [\"submit\", \"queue\"] { let ambiguous = \
      toml::from_str(&format!(\"[composer]\\n{action} = \
      'ctrl-с'\")).unwrap(); \
      assert!(RuntimeKeymap::from_config(&ambiguous).is_err()); let config = \
      toml::from_str(&format!(\"[composer]\\n{action ... }" ]

(* ---- src/bottom_pane/memories_settings_view_tests.rs ---- *)

(* src/bottom_pane/memories_settings_view_tests.rs:6 *)
let reset_confirmation_keeps_both_choices_at_wrap_boundary () =
  scenario
    [ Setup "let (app_tx, _app_rx) = \
      tokio::sync::mpsc::unbounded_channel();";
      Setup "let mut view = MemoriesSettingsView::new( /*use_memories*/ \
      true, /*generate_memories*/ true, AppEventSender::new(app_tx), \
      crate::keymap::RuntimeKeymap::default_list(), );";
      Act "view.open_reset_confirmation();";
      Setup "let mut snapshots = Vec::new();";
      Act "for width in [68, 69, 70, 71, 72] { let area = Rect::new( /*x*/ \
      0, /*y*/ 0, width, view.desired_height(width), ); let mut buffer = \
      Buffer::empty(area); view.render(area, &mut buffer); let text = buffer \
      .content .chunks(usize::from(width) ... }";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* ---- src/bottom_pane/mentions_v2/render_tests.rs ---- *)

(* src/bottom_pane/mentions_v2/render_tests.rs:56 *)
let live_picker_frame_snapshots () =
  scenario
    [ Setup "let rows = rows();";
      Act "for (name, width, height, selected) in [ (\"wide\", 80, \
      POPUP_HEIGHT, 0), (\"narrow_scrolled\", 40, POPUP_HEIGHT, rows.len() - \
      1), (\"short\", 40, 7, rows.len() - 1), (\"one_row\", 40, 1, \
      rows.len() - 1), ] { let mut buffer = Buffer::empty(Rect: ... }" ]

(* src/bottom_pane/mentions_v2/render_tests.rs:82 *)
let selection_covers_the_row_and_empty_filter_clears_previous_results () =
  scenario
    [ Setup "let mut buffer = Buffer::empty(Rect::new( /*x*/ 0, /*y*/ 0, \
      /*width*/ 80, POPUP_HEIGHT, ));";
      Act "render_popup( buffer.area, &mut buffer, &rows(), &ScrollState { \
      selected_idx: Some(0), scroll_top: 0, }, \"no matches\", \
      SearchMode::Results, \"\", );";
      Setup "let selected_y = (0..buffer.area.height) .find(|y| buffer[(0, \
      *y)].symbol() == \"›\") .expect(\"selected result\");";
      Setup "let selected_styles = (0..buffer.area.width) .map(|x| { let \
      cell = &buffer[(x, selected_y)]; (cell.fg, cell.bg, cell.modifier) }) \
      .collect::<Vec<_>>();";
      Setup "let style = selection_style();";
      Setup "let expected = ( style.fg.unwrap_or(Color::Reset), \
      style.bg.unwrap_or(Color::Reset), style.add_modifier, );";
      Check "assert_eq!( selected_styles, vec![expected; \
      usize::from(buffer.area.width)] );";
      Act "render_popup( buffer.area, &mut buffer, &[], &ScrollState::new(), \
      \"loading...\", SearchMode::FilesystemOnly, \"new-query\", );";
      Snapshot "insta::assert_snapshot!(\"empty_filter\", text(&buffer));";
      Check "assert!(buffer.content.iter().all(|cell| { cell.bg == \
      Color::Reset || cell.bg == \
      crate::bottom_pane::picker_style::active_tab_style() .bg \
      .unwrap_or(Color::Reset) }));" ]

(* src/bottom_pane/mentions_v2/render_tests.rs:141 *)
let filesystem_columns_use_terminal_cell_widths () =
  scenario
    [ Setup "let rows = rows() .into_iter() .filter(|row| row.mention_type \
      == MentionType::File) .collect::<Vec<_>>();";
      Setup "let mut buffer = Buffer::empty(Rect::new( /*x*/ 0, /*y*/ 0, \
      /*width*/ 60, /*height*/ 2, ));";
      Act "render_rows( buffer.area, &mut buffer, &rows, \
      &ScrollState::new(), \"no matches\", );";
      Setup "let columns = (0..buffer.area.height) .map(|y| { \
      (0..buffer.area.width - 3) .find(|x| { (0..4) .map(|offset| buffer[(*x \
      + offset, y)].symbol()) .collect::<String>() == \"src/\" }) \
      .expect(\"parent path\") }) .collect::<Vec<_>>();";
      Check "assert_eq!(columns, vec![12, 12]);" ]

(* src/bottom_pane/mentions_v2/render_tests.rs:172 *)
let fuzzy_matches_preserve_graphemes_when_truncated () =
  scenario
    [ Setup "let mut plugin = rows().remove(0);";
      Act "plugin.display_name = \"👩‍💻abcdef\".to_string();";
      Act "plugin.description = None;";
      Act "plugin.match_indices = Some(vec![2, 3]);";
      Setup "let path = \"👩‍💻abcdef/f\";";
      Setup "let file = SearchResult { display_name: path.to_string(), \
      description: None, mention_type: MentionType::File, label_style: \
      ThreadLabelStyle::Plain, selection: Selection::File { path: \
      path.into(), full_path: path.into(), }, match_indices: ... }";
      Setup "let mut rendered = Vec::new();";
      Act "for (row, width, bold_cells) in [(plugin, 13, &[2][..]), (file, \
      17, &[5, 7][..])] { let mut buffer = Buffer::empty(Rect::new( /*x*/ 0, \
      /*y*/ 0, width, /*height*/ 1, )); render_rows(buffer.area, &mut \
      buffer, &[row], &ScrollState::new(), \" ... }";
      Snapshot "insta::assert_snapshot!(rendered.join(\"\\n\"), @\" 👩‍💻… \
      Plugin f 👩‍💻a… File \");" ]

(* src/bottom_pane/mentions_v2/render_tests.rs:212 *)
let parent_path_highlight_after_joined_emoji () =
  scenario
    [ Setup "let path = \"👩‍💻notes/report_beta.rs\";";
      Setup "let row = SearchResult { display_name: path.to_string(), \
      description: None, mention_type: MentionType::File, label_style: \
      ThreadLabelStyle::Plain, selection: Selection::File { path: \
      path.into(), full_path: path.into(), }, match_indices: ... }";
      Setup "let mut buffer = Buffer::empty(Rect::new( /*x*/ 0, /*y*/ 0, \
      /*width*/ 60, /*height*/ 1, ));";
      Act "render_rows(buffer.area, &mut buffer, &[row], \
      &ScrollState::new(), \"\");";
      Setup "let bold: String = buffer .content .iter() .filter(|cell| \
      cell.modifier.contains(ratatui::style::Modifier::BOLD)) \
      .map(ratatui::buffer::Cell::symbol) .collect();";
      Snapshot "insta::assert_snapshot!(bold, @\"notes/\");" ]

(* src/bottom_pane/mentions_v2/render_tests.rs:240 *)
let long_mentions_leave_room_for_distinguishing_parent_paths () =
  scenario
    [ Setup "let mut rows = rows();";
      Act "rows[0].display_name = \"Long off-screen plugin name \
      \".repeat(/*n*/ 16);";
      Act "for name in [ \"src/界.rs\", \"tests/界.rs\", \
      \"deep/a_very_long_filename_that_exceeds_the_column.rs\", ] { \
      rows.push(SearchResult { display_name: name.to_string(), description: \
      None, mention_type: MentionType::File, label_style: ThreadLabelStyl \
      ... }";
      Setup "let first_file = rows.len() - 3;";
      Act "for (name, width) in [ (\"bounded_filesystem_columns_narrow\", \
      40), (\"bounded_filesystem_columns_wide\", 80), ] { let mut buffer = \
      Buffer::empty(Rect::new( /*x*/ 0, /*y*/ 0, width, /*height*/ 3, )); \
      render_rows( buffer.area, &mut buffer, &r ... }" ]

(* ---- src/bottom_pane/mentions_v2/search_catalog.rs ---- *)

(* src/bottom_pane/mentions_v2/search_catalog.rs:271 *)
let cloud_task_mention_matches_the_original_title_and_inserts_safe_text () =
  scenario
    [ Setup "let tasks = [ThreadLabelStyle::Plain, \
      ThreadLabelStyle::Cloud].map(|label_style| TaskMention { thread_id: \
      format!(\"{label_style:?}\"), title: \"Budget$50\".into(), \
      label_style, cwd: String::new(), });";
      Setup "let candidates = build_search_catalog(/*skills*/ None, \
      /*plugins*/ None, &tasks);";
      Setup "let mut popup = super::super::MentionV2Popup::new(candidates, \
      \"Budget\");";
      Act "popup.move_down();";
      Act "popup.set_query(\"Budget$50\");";
      Check "assert_eq!( popup.selected(), Some(Selection::Tool { \
      insert_text: \"@Budget＄50\".into(), path: Some(\"thread: }) );" ]

(* src/bottom_pane/mentions_v2/search_catalog.rs:293 *)
let plugin_mention_name_uses_display_segments_when_they_match_plugin_name () =
  scenario
    [ Check "assert_eq!( plugin_mention_name(\"mcp-search\", \"MCP \
      Search\"), \"MCP-Search\" );";
      Check "assert_eq!( plugin_mention_name(\"google_calendar\", \"Google \
      Calendar\"), \"Google_Calendar\" );";
      Check "assert_eq!( plugin_mention_name( \
      \"app-6a6b12e06c5c8191ac5d5252fa5f92c8\", \
      \"app_6a6b12e06c5c8191ac5d5252fa5f92c8\" ), \
      \"app-6a6b12e06c5c8191ac5d5252fa5f92c8\" );" ]

(* src/bottom_pane/mentions_v2/search_catalog.rs:312 *)
let generated_app_mentions_use_bounded_display_names () =
  scenario
    [ Setup "let plugin_name = \"app-6a6b12e06c5c8191ac5d5252fa5f92c8\";";
      Act "for display_name in [\"Postman\", \"foo-bar_baz\", \
      &\"a\".repeat(64)] { assert_eq!(plugin_mention_name(plugin_name, \
      display_name), display_name); }";
      Act "for display_name in [ \"\", \"Foo Bar\", \"Café\", \"PATH\", \
      \"XDG_CONFIG_HOME\", &\"a\".repeat(65), ] { assert_eq!( \
      plugin_mention_name(plugin_name, display_name), \
      \"App-6a6b12e06c5c8191ac5d5252fa5f92c8\" ); }" ]

(* src/bottom_pane/mentions_v2/search_catalog.rs:333 *)
let plugin_mention_name_falls_back_to_title_cased_plugin_name () =
  scenario
    [ Check "assert_eq!(plugin_mention_name(\"sample\", \"Sample Plugin\"), \
      \"Sample\");";
      Check "assert_eq!( plugin_mention_name(\"browser-use\", \"Browser \
      Use\"), \"Browser-Use\" );";
      Act "for (plugin_name, expected) in [ (\"1vault\", \"1vault\"), \
      (\"app-short\", \"App-Short\"), ( \
      \"app-6a6b12e06c5c8191ac5d5252fa5f92cg\", \
      \"App-6a6b12e06c5c8191ac5d5252fa5f92cg\", ), ( \
      \"app-6A6B12E06C5C8191AC5D5252FA5F92C8\", \"App-6A6B12E06C5C8191AC5D52 \
      ... }" ]

let all_scenarios =
  [ wide_titles_preserve_reverse_video_selection_and_dim_index ();
    wrapped_hook_command_preserves_the_complete_url_destination ();
    render_buffer ();
    renders_event_browser ();
    compact_hooks_keep_the_last_event_and_selection_visible ();
    selected_event_rows_use_the_shared_selection_style ();
    renders_event_browser_with_review_column_when_needed ();
    renders_event_browser_with_issues ();
    renders_handler_browser_with_details ();
    renders_handler_status_messages_with_blank_fallback ();
    renders_mcp_tool_handler_with_server_and_tool_details ();
    renders_handler_additional_context_limit ();
    renders_untrusted_enabled_handler_as_inactive ();
    review_needed_handler_rows_use_warning_color ();
    review_needed_handler_header_uses_warning_color ();
    renders_managed_handler_without_toggle_hint ();
    renders_selected_managed_handler ();
    renders_scrolled_handler_window ();
    renders_command_details_with_three_line_cap ();
    renders_empty_handler_browser_message ();
    managed_hooks_count_as_active ();
    review_needed_hooks_are_not_active ();
    review_needed_event_is_selected_by_default ();
    renders_review_needed_handler ();
    assert_unmanaged_toggle_key ();
    toggle_keys_toggle_unmanaged_handler ();
    space_does_not_toggle_managed_handler ();
    trust_key_trusts_review_needed_handler_without_changing_enablement ();
    trust_key_preserves_disabled_modified_handler ();
    trust_key_on_event_page_trusts_all_review_needed_hooks ();
    escape_returns_to_the_selected_event ();
    esc_routes_through_the_view ();
    text_fields_cannot_accept_through_ambiguous_control_bindings ();
    reset_confirmation_keeps_both_choices_at_wrap_boundary ();
    live_picker_frame_snapshots ();
    selection_covers_the_row_and_empty_filter_clears_previous_results ();
    filesystem_columns_use_terminal_cell_widths ();
    fuzzy_matches_preserve_graphemes_when_truncated ();
    parent_path_highlight_after_joined_emoji ();
    long_mentions_leave_room_for_distinguishing_parent_paths ();
    cloud_task_mention_matches_the_original_title_and_inserts_safe_text ();
    plugin_mention_name_uses_display_segments_when_they_match_plugin_name ();
    generated_app_mentions_use_bounded_display_names ();
    plugin_mention_name_falls_back_to_title_cased_plugin_name () ]

(* ---- executable semantic pins ---- *)
let hooks_mentions_pin =
  List.length all_scenarios = 44
  && List.exists
       (fun sc ->
         List.exists
           (function
             | Check _ | Snapshot _ -> true
             | Setup _ | Act _ -> false)
           sc.steps)
       all_scenarios
