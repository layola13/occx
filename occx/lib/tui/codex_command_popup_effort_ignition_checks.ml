(* Command popup, custom prompt, effort ignition and effort status-line checks: body transcription.
   Upstream:
   src/bottom_pane/command_popup.rs (17),
   src/bottom_pane/custom_prompt_view_tests.rs (14),
   src/bottom_pane/effort_ignition_tests.rs (19),
   src/bottom_pane/effort_status_line_tests.rs (8) at 52baeae
   (58 declarations), as ordered setup/act/check/snapshot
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

(* ---- src/bottom_pane/command_popup.rs ---- *)

(* src/bottom_pane/command_popup.rs:406 *)
let unavailable_side_conversation_command_is_shown_only_when_searched () =
  scenario
    [ Setup "let mut popup = CommandPopup::new( CommandPopupFlags { \
      side_conversation_active: true, ..CommandPopupFlags::default() }, \
      Vec::new(), );";
      Act "popup.on_composer_text_change(\"/\".to_string());";
      Check "assert!( !popup .filtered_items() \
      .contains(&CommandItem::Builtin(SlashCommand::Resume)) );";
      Act "popup.on_composer_text_change(\"/resu\".to_string());";
      Check "assert_eq!( popup.filtered_items(), \
      vec![CommandItem::Builtin(SlashCommand::Resume)] );";
      Check "assert_eq!(popup.selected_item(), None);";
      Setup "let width = 76;";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, width, \
      popup.calculate_required_height(width), );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "popup.render_ref(area, &mut buf);";
      Snapshot "insta::assert_snapshot!(\"side_conversation_unavailable_command\", \
      format!(\"{buf:?}\"));";
      Act "popup.on_composer_text_change(\"/a\".to_string());";
      Act "popup.move_up();";
      Check "assert!(popup.selected_item().is_some());" ]

(* src/bottom_pane/command_popup.rs:444 *)
let filter_includes_init_when_typing_prefix () =
  scenario
    [ Setup "let mut popup = CommandPopup::new(CommandPopupFlags::default(), \
      Vec::new());";
      Act "popup.on_composer_text_change(\"/in\".to_string());";
      Setup "let matches = popup.filtered_items();";
      Setup "let has_init = matches.iter().any(|item| match item { \
      CommandItem::Builtin(cmd) => cmd.command() == \"init\", \
      CommandItem::ServiceTier(_) => false, });";
      Check "assert!( has_init, \"expected '/init' to appear among filtered \
      commands\" );" ]

(* src/bottom_pane/command_popup.rs:464 *)
let selecting_init_by_exact_match () =
  scenario
    [ Setup "let mut popup = CommandPopup::new(CommandPopupFlags::default(), \
      Vec::new());";
      Act "popup.on_composer_text_change(\"/init\".to_string());";
      Setup "let selected = popup.selected_item();";
      Act "match selected { Some(CommandItem::Builtin(cmd)) => \
      assert_eq!(cmd.command(), \"init\"), \
      Some(CommandItem::ServiceTier(command)) => { panic!(\"expected init \
      command, got service tier {command:?}\") } None => panic!(\"expected a \
      selected comma ... }" ]

(* src/bottom_pane/command_popup.rs:481 *)
let model_is_first_suggestion_for_mo () =
  scenario
    [ Setup "let mut popup = CommandPopup::new(CommandPopupFlags::default(), \
      Vec::new());";
      Act "popup.on_composer_text_change(\"/mo\".to_string());";
      Setup "let matches = popup.filtered_items();";
      Act "match matches.first() { Some(CommandItem::Builtin(cmd)) => \
      assert_eq!(cmd.command(), \"model\"), \
      Some(CommandItem::ServiceTier(command)) => { panic!(\"expected model \
      command, got service tier {command:?}\") } None => panic!(\"expected \
      at leas ... }" ]

(* src/bottom_pane/command_popup.rs:495 *)
let service_tier_command_uses_catalog_name_and_description () =
  scenario
    [ Setup "let mut popup = CommandPopup::new( CommandPopupFlags { \
      service_tier_commands_enabled: true, ..CommandPopupFlags::default() }, \
      vec![ServiceTierCommand { id: \"priority\".to_string(), name: \
      \"fast\".to_string(), description: \"Fastest inference ... }";
      Act "popup.on_composer_text_change(\"/fa\".to_string());";
      Act "match popup.selected_item() { \
      Some(CommandItem::ServiceTier(command)) => assert_eq!( command, \
      ServiceTierCommand { id: \"priority\".to_string(), name: \
      \"fast\".to_string(), description: \"Fastest inference with increased \
      plan usage\".to_string ... }";
      Setup "let rows = popup.rows_from_matches(popup.filtered());";
      Check "assert_eq!( rows.first().and_then(|row| \
      row.description.as_deref()), Some(\"Fastest inference with increased \
      plan usage\") );" ]

(* src/bottom_pane/command_popup.rs:528 *)
let command_popup_wrap_boundary_preserves_following_choice () =
  scenario
    [ Setup "let mut popup = CommandPopup::new( CommandPopupFlags { \
      service_tier_commands_enabled: true, ..CommandPopupFlags::default() }, \
      vec![ ServiceTierCommand { id: \"priority\".to_string(), name: \
      \"tier-one\".to_string(), description: \"Use faster i ... }";
      Act "popup.on_composer_text_change(\"/tier\".to_string());";
      Setup "let mut snapshots = Vec::new();";
      Act "for width in [32, 33, 34] { let area = Rect::new( /*x*/ 0, /*y*/ \
      0, width, popup.calculate_required_height(width), ); let mut buf = \
      Buffer::empty(area); popup.render_ref(area, &mut buf); let snapshot = \
      format!(\"{buf:?}\"); assert!(snapsho ... }";
      Snapshot "insta::assert_snapshot!(\"command_popup_wrap_boundary\", \
      snapshots.join(\"\\n\\n\"));" ]

(* src/bottom_pane/command_popup.rs:573 *)
let filtered_commands_keep_presentation_order_for_prefix () =
  scenario
    [ Setup "let mut popup = CommandPopup::new(CommandPopupFlags::default(), \
      Vec::new());";
      Act "popup.on_composer_text_change(\"/m\".to_string());";
      Setup "let cmds: Vec<String> = popup .filtered_items() .into_iter() \
      .map(|item| match item { CommandItem::Builtin(cmd) => \
      cmd.command().to_string(), CommandItem::ServiceTier(command) => \
      command.name, }) .collect();";
      Check "assert_eq!( cmds, vec![ \"model\".to_string(), \
      \"memories\".to_string(), \"mention\".to_string(), \"mcp\".to_string() \
      ] );" ]

(* src/bottom_pane/command_popup.rs:598 *)
let app_command_popup_snapshot () =
  scenario
    [ Setup "let mut popup = CommandPopup::new(CommandPopupFlags::default(), \
      Vec::new());";
      Act "popup.on_composer_text_change(\"/app\".to_string());";
      Setup "let width = 72;";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, width, \
      popup.calculate_required_height(width), );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "popup.render_ref(area, &mut buf);";
      Snapshot "insta::assert_snapshot!(\"command_popup_app\", \
      format!(\"{buf:?}\"));" ]

(* src/bottom_pane/command_popup.rs:617 *)
let voice_command_popup_snapshot () =
  scenario
    [ Setup "let mut popup = CommandPopup::new( CommandPopupFlags { \
      voice_command_enabled: true, ..CommandPopupFlags::default() }, \
      Vec::new(), );";
      Act "popup.on_composer_text_change(\"/voice\".to_string());";
      Setup "let width = 72;";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, width, \
      popup.calculate_required_height(width), );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "popup.render_ref(area, &mut buf);";
      Snapshot "insta::assert_snapshot!(\"command_popup_voice\", \
      format!(\"{buf:?}\"));" ]

(* src/bottom_pane/command_popup.rs:641 *)
let prefix_filter_limits_matches_for_ac () =
  scenario
    [ Setup "let mut popup = CommandPopup::new(CommandPopupFlags::default(), \
      Vec::new());";
      Act "popup.on_composer_text_change(\"/ac\".to_string());";
      Setup "let cmds: Vec<String> = popup .filtered_items() .into_iter() \
      .map(|item| match item { CommandItem::Builtin(cmd) => \
      cmd.command().to_string(), CommandItem::ServiceTier(command) => \
      command.name, }) .collect();";
      Check "assert!( !cmds.iter().any(|cmd| cmd == \"compact\"), \"expected \
      prefix search for '/ac' to exclude 'compact', got {cmds:?}\" );" ]

(* src/bottom_pane/command_popup.rs:660 *)
let changing_filter_resets_selection_after_scrolling () =
  scenario
    [ Setup "let mut popup = CommandPopup::new(CommandPopupFlags::default(), \
      Vec::new());";
      Act "popup.on_composer_text_change(\"/\".to_string());";
      Act "for _ in 0..MAX_POPUP_ROWS { popup.move_down(); }";
      Check "assert!(popup.state.scroll_top > 0);";
      Act "popup.on_composer_text_change(\"/st\".to_string());";
      Check "assert_eq!( popup.selected_item(), \
      Some(CommandItem::Builtin(SlashCommand::Status)) );";
      Check "assert_eq!(popup.state.scroll_top, 0);";
      Setup "let width = 72;";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, width, \
      popup.calculate_required_height(width), );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "popup.render_ref(area, &mut buf);";
      Snapshot "insta::assert_snapshot!( \
      \"command_popup_filter_reset_after_scroll\", format!(\"{buf:?}\") );" ]

(* src/bottom_pane/command_popup.rs:692 *)
let ranked_shutdown_commands_require_explicit_selection () =
  scenario
    [ Setup "let mut popup = CommandPopup::new(CommandPopupFlags::default(), \
      Vec::new()) .with_frequencies(HashMap::from([(\"quit\".into(), 2), \
      (\"btw\".into(), 1)]));";
      Act "popup.on_composer_text_change(\"/\".into());";
      Check "assert_eq!(popup.selected_item(), None);";
      Check "assert!(popup.blocks_submit_fallback());";
      Setup "let rows = popup.rows_from_matches(popup.filtered());";
      Setup "let labels = rows .iter() .take(3) .map(|row| format!(\"{}{}\", \
      row.name_prefix_spans[0].content, row.name)) .collect::<Vec<_>>();";
      Snapshot "insta::assert_snapshot!(format!(\"{labels:?}\"), @r#\"[\" \
      /exit\", \" /side\", \" /model\"]\"#);";
      Act "popup.move_down();";
      Check "assert_eq!( popup.selected_item(), \
      Some(CommandItem::Builtin(SlashCommand::Exit)) );";
      Act "popup.on_composer_text_change(\"/logo\".into());";
      Check "assert_eq!(popup.selected_item(), None);";
      Act "popup.on_composer_text_change(\"/logout\".into());";
      Check "assert_eq!( popup.selected_item(), \
      Some(CommandItem::Builtin(SlashCommand::Logout)) );" ]

(* src/bottom_pane/command_popup.rs:720 *)
let quit_hidden_in_empty_filter_but_shown_for_prefix () =
  scenario
    [ Setup "let mut popup = CommandPopup::new(CommandPopupFlags::default(), \
      Vec::new());";
      Act "popup.on_composer_text_change(\"/\".to_string());";
      Setup "let items = popup.filtered_items();";
      Check "assert!(!items.contains(&CommandItem::Builtin(SlashCommand::Quit)));";
      Act "popup.on_composer_text_change(\"/qu\".to_string());";
      Setup "let items = popup.filtered_items();";
      Check "assert!(items.contains(&CommandItem::Builtin(SlashCommand::Quit)));" ]

(* src/bottom_pane/command_popup.rs:732 *)
let btw_hidden_in_empty_filter_but_shown_for_prefix () =
  scenario
    [ Setup "let mut popup = CommandPopup::new(CommandPopupFlags::default(), \
      Vec::new());";
      Act "popup.on_composer_text_change(\"/\".to_string());";
      Setup "let items = popup.filtered_items();";
      Check "assert!(!items.contains(&CommandItem::Builtin(SlashCommand::Btw)));";
      Act "popup.on_composer_text_change(\"/bt\".to_string());";
      Setup "let items = popup.filtered_items();";
      Check "assert!(items.contains(&CommandItem::Builtin(SlashCommand::Btw)));" ]

(* src/bottom_pane/command_popup.rs:744 *)
let plan_command_hidden_when_collaboration_modes_disabled () =
  scenario
    [ Setup "let mut popup = CommandPopup::new(CommandPopupFlags::default(), \
      Vec::new());";
      Act "popup.on_composer_text_change(\"/\".to_string());";
      Setup "let cmds: Vec<String> = popup .filtered_items() .into_iter() \
      .map(|item| match item { CommandItem::Builtin(cmd) => \
      cmd.command().to_string(), CommandItem::ServiceTier(command) => \
      command.name, }) .collect();";
      Check "assert!( !cmds.iter().any(|cmd| cmd == \"plan\"), \"expected \
      '/plan' to be hidden when collaboration modes are disabled, got \
      {cmds:?}\" );" ]

(* src/bottom_pane/command_popup.rs:763 *)
let plan_command_visible_when_collaboration_modes_enabled () =
  scenario
    [ Setup "let mut popup = CommandPopup::new( CommandPopupFlags { \
      disconnected: false, collaboration_modes_enabled: true, \
      connectors_enabled: false, plugins_command_enabled: false, \
      token_activity_command_enabled: false, service_tier_commands_enable \
      ... }";
      Act "popup.on_composer_text_change(\"/plan\".to_string());";
      Act "match popup.selected_item() { Some(CommandItem::Builtin(cmd)) => \
      assert_eq!(cmd.command(), \"plan\"), \
      Some(CommandItem::ServiceTier(command)) => { panic!(\"expected plan \
      command, got service tier {command:?}\") } other => panic!(\"expected \
      pl ... }" ]

(* src/bottom_pane/command_popup.rs:796 *)
let debug_commands_are_hidden_from_popup () =
  scenario
    [ Setup "let popup = CommandPopup::new(CommandPopupFlags::default(), \
      Vec::new());";
      Setup "let cmds: Vec<String> = popup .filtered_items() .into_iter() \
      .map(|item| match item { CommandItem::Builtin(cmd) => \
      cmd.command().to_string(), CommandItem::ServiceTier(command) => \
      command.name, }) .collect();";
      Check "assert!( !cmds.iter().any(|name| name.starts_with(\"debug\")), \
      \"expected no /debug* command in popup menu, got {cmds:?}\" );" ]

(* ---- src/bottom_pane/custom_prompt_view_tests.rs ---- *)

(* src/bottom_pane/custom_prompt_view_tests.rs:9 *)
let picker_prompt_keeps_multiline_cursor_and_escape_hint_visible_after_resize () =
  scenario
    [ Setup "let (mut view, submitted_rx) = custom_prompt_view();";
      Act "view.enable_vim_in_insert_mode();";
      Act "view.handle_paste(\"Check the parser and preserve \
      日本語.\\n\".repeat(/*n*/ 12));";
      Act "for (width, height) in [(80, 16), (40, 8), (80, 16), (12, 3)] { \
      let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height); let mut buf = \
      Buffer::empty(area); view.render(area, &mut buf); let (x, y) = \
      view.cursor_pos(area).expect(\"editable ro ... }";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Check "assert!(!view.is_complete(), \"first Escape enters Vim normal \
      mode\");";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Check "assert_eq!(view.completion(), \
      Some(ViewCompletion::Cancelled));";
      Check "assert!(submitted_rx.try_recv().is_err());" ]

(* src/bottom_pane/custom_prompt_view_tests.rs:47 *)
let paste_burst_newline_does_not_submit_short_first_line () =
  scenario
    [ Setup "let now = Instant::now();";
      Act "for (first_line, second_line) in [(\"x\", \"rest\"), (\"id\", \
      \"body\"), (\"foo\", \"bar\")] { let (mut view, submitted_rx) = \
      custom_prompt_view(); let mut ms = 0; for ch in first_line.chars() { \
      view.handle_key_event_at(KeyEvent::from(KeyCode::Char( ... }" ]

(* src/bottom_pane/custom_prompt_view_tests.rs:79 *)
let paste_burst_newline_after_tab_does_not_submit () =
  scenario
    [ Setup "let (mut view, submitted_rx) = custom_prompt_view();";
      Setup "let now = Instant::now();";
      Setup "let mut ms = 0;";
      Act "view.handle_key_event_at(KeyEvent::from(KeyCode::Char('x')), now \
      + elapsed(ms));";
      Act "ms += 1;";
      Act "view.handle_key_event_at(KeyEvent::from(KeyCode::Tab), now + \
      elapsed(ms));";
      Act "ms += 1;";
      Act "view.handle_key_event_at(KeyEvent::from(KeyCode::Enter), now + \
      elapsed(ms));";
      Act "ms += 1;";
      Act "for ch in \"rest\".chars() { \
      view.handle_key_event_at(KeyEvent::from(KeyCode::Char(ch)), now + \
      elapsed(ms)); ms += 1; }";
      Check "assert!(submitted_rx.try_recv().is_err());";
      Check "assert!(!view.is_complete());";
      Act "view.handle_key_event_at(KeyEvent::from(KeyCode::Enter), now + \
      elapsed(/*ms*/ 200));";
      Check "assert_eq!(submitted_rx.try_recv(), \
      Ok(\"x\\nrest\".to_string()));";
      Check "assert!(view.is_complete());" ]

(* src/bottom_pane/custom_prompt_view_tests.rs:105 *)
let delayed_enter_after_typing_submits () =
  scenario
    [ Setup "let (mut view, submitted_rx) = custom_prompt_view();";
      Setup "let now = Instant::now();";
      Act "for (idx, ch) in \"foo\".chars().enumerate() { \
      view.handle_key_event_at(KeyEvent::from(KeyCode::Char(ch)), now + \
      elapsed(idx * 20)); }";
      Act "view.handle_key_event_at(KeyEvent::from(KeyCode::Enter), now + \
      elapsed(/*ms*/ 80));";
      Check "assert_eq!(submitted_rx.try_recv(), Ok(\"foo\".to_string()));";
      Check "assert!(view.is_complete());" ]

(* src/bottom_pane/custom_prompt_view_tests.rs:119 *)
let vim_insert_escape_clears_paste_burst_before_enter () =
  scenario
    [ Setup "let (mut view, submitted_rx) = custom_prompt_view();";
      Setup "let now = Instant::now();";
      Act "view.enable_vim_in_insert_mode();";
      Act "for (idx, ch) in \"abc\".chars().enumerate() { \
      view.handle_key_event_at(KeyEvent::from(KeyCode::Char(ch)), now + \
      elapsed(idx)); }";
      Act "view.handle_key_event_at(KeyEvent::from(KeyCode::Esc), now + \
      elapsed(/*ms*/ 3));";
      Act "view.handle_key_event_at(KeyEvent::from(KeyCode::Enter), now + \
      elapsed(/*ms*/ 4));";
      Check "assert_eq!(submitted_rx.try_recv(), Ok(\"abc\".to_string()));";
      Check "assert_eq!(view.completion(), Some(ViewCompletion::Accepted));" ]

(* src/bottom_pane/custom_prompt_view_tests.rs:135 *)
let vim_prompt_hint_tracks_escape_behavior () =
  scenario
    [ Setup "let (mut view, _submitted_rx) = custom_prompt_view();";
      Setup "let rendered_hint = |view: &CustomPromptView, width: u16| { let \
      area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 5); let mut buf = \
      Buffer::empty(area); view.render(area, &mut buf); (0..area.width) \
      .map(|x| buf[(x, area.height - 1)].s ... }";
      Setup "let vim_color = |view: &CustomPromptView| { let area = \
      Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, /*height*/ 5, ); let mut \
      buf = Buffer::empty(area); view.render(area, &mut buf); buf[(72, \
      4)].style().fg }";
      Setup "let mut hints = vec![rendered_hint(&view, /*width*/ 80)];";
      Act "view.enable_vim_in_insert_mode();";
      Act "hints.extend([80, 60, 14].map(|width| rendered_hint(&view, \
      width)));";
      Check "assert_eq!(vim_color(&view), \
      Some(ratatui::style::Color::Green));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Act "hints.push(rendered_hint(&view, /*width*/ 80));";
      Check "assert_eq!(vim_color(&view), \
      Some(ratatui::style::Color::Magenta));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Char('R')));";
      Act "hints.push(rendered_hint(&view, /*width*/ 80));";
      Snapshot "insta::assert_snapshot!(hints.join(\"\\n\"));" ]

(* src/bottom_pane/custom_prompt_view_tests.rs:170 *)
let vim_insert_cursor_tracks_mode_and_normal_mode_commands () =
  scenario
    [ Setup "let (mut view, _submitted_rx) = custom_prompt_view();";
      Setup "let area = Rect::new(0, 0, 80, 10);";
      Act "view.textarea.set_text_clearing_elements(\"rename\");";
      Act "view.textarea.set_cursor(\"rename\".len());";
      Setup "let mut config = codex_config::types::TuiKeymap::default();";
      Act "config.editor.move_left = \
      Some(codex_config::types::KeybindingsSpec::One( \
      codex_config::types::KeybindingSpec(\"f2\".to_string()), ));";
      Setup "let mut keymap = \
      RuntimeKeymap::from_config(&config).expect(\"valid editor remap\");";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal).delete_char = \
      vec![key_hint::plain(KeyCode::F(3))];";
      Act "view.set_keymap_bindings(&keymap);";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::F(2)));";
      Check "assert_eq!(view.textarea.cursor(), \"rename\".len() - 1);";
      Act "view.textarea.set_cursor(\"rename\".len());";
      Check "assert!(matches!( view.cursor_style(area), \
      crossterm::cursor::SetCursorStyle::DefaultUserShape ));";
      Act "view.enable_vim_in_insert_mode();";
      Check "assert!(view.prefer_esc_to_handle_key_event());";
      Check "assert!(view.keymap_contexts().contains(KeymapContext::Editor));";
      Check "assert!(matches!( view.cursor_style(area), \
      crossterm::cursor::SetCursorStyle::SteadyBar ));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Check "assert!(!view.is_complete());";
      Check "assert!(!view.prefer_esc_to_handle_key_event());";
      Check "assert!(view.keymap_contexts().contains(KeymapContext::VimNormal));";
      Check "assert!(matches!( view.cursor_style(area), \
      crossterm::cursor::SetCursorStyle::DefaultUserShape ));";
      Act "for key_code in [KeyCode::Enter, KeyCode::Esc] { \
      view.handle_key_event(KeyEvent::from(KeyCode::Char('d'))); \
      assert!(view.prefer_esc_to_handle_key_event()); \
      assert!(view.keymap_contexts().contains(KeymapContext::VimOperator)); \
      view.handle ... }";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Char('d')));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Char('i')));";
      Check "assert!( view.keymap_contexts() \
      .contains(KeymapContext::VimTextObject) );";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Char('h')));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::F(3)));";
      Check "assert_eq!(view.textarea.text(), \"renae\");";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Char('i')));";
      Check "assert!(matches!( view.cursor_style(area), \
      crossterm::cursor::SetCursorStyle::SteadyBar ));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Char('m')));";
      Check "assert_eq!(view.textarea.text(), \"rename\");";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Char('R')));";
      Check "assert!(view.prefer_esc_to_handle_key_event());";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Char('x')));";
      Check "assert_eq!(view.textarea.text(), \"renaxe\");";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Check "assert!(!view.is_complete());";
      Check "assert!(!view.prefer_esc_to_handle_key_event());";
      Check "assert_eq!(view.textarea.text(), \"renaxe\");";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Check "assert!(view.is_complete());";
      Check "assert_eq!(view.completion(), \
      Some(ViewCompletion::Cancelled));" ]

(* src/bottom_pane/custom_prompt_view_tests.rs:254 *)
let escape_without_vim_cancels_prompt () =
  scenario
    [ Setup "let (mut view, _submitted_rx) = custom_prompt_view();";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Check "assert!(view.is_complete());";
      Check "assert_eq!(view.completion(), \
      Some(ViewCompletion::Cancelled));" ]

(* src/bottom_pane/custom_prompt_view_tests.rs:264 *)
let background_prefill_requires_a_matching_unedited_prompt () =
  scenario
    [ Setup "let request_id = Uuid::new_v4();";
      Setup "let (view, submitted_rx) = custom_prompt_view();";
      Setup "let mut view = view.with_text_suggestion(request_id, \
      \"Loading\".into(), \"Ready\".into());";
      Check "assert!(!view.apply_text_suggestion(Uuid::new_v4(), \
      Some(\"Stale\")));";
      Check "assert!(view.apply_text_suggestion(request_id, Some(\"Suggested \
      text\")));";
      Check "assert_eq!(view.context_label.as_deref(), Some(\"Ready\"));";
      Act "view.handle_key_event_at(KeyEvent::from(KeyCode::Enter), \
      Instant::now());";
      Check "assert_eq!(submitted_rx.try_recv(), Ok(\"Suggested \
      text\".to_string()));";
      Check "assert!(!view.apply_text_suggestion(request_id, \
      Some(\"Late\")));" ]

(* src/bottom_pane/custom_prompt_view_tests.rs:280 *)
let background_prefill_failure_clears_loading_without_changing_text () =
  scenario
    [ Setup "let request_id = Uuid::new_v4();";
      Setup "let (view, _submitted_rx) = custom_prompt_view();";
      Setup "let mut view = view.with_text_suggestion(request_id, \
      \"Loading\".into(), \"Ready\".into());";
      Act "view.textarea.set_text_clearing_elements(\"Existing title\");";
      Check "assert!(view.apply_text_suggestion(request_id, /*suggestion*/ \
      None));";
      Check "assert_eq!( (view.textarea.text(), \
      view.context_label.as_deref()), (\"Existing title\", None) );" ]

(* src/bottom_pane/custom_prompt_view_tests.rs:294 *)
let background_prefill_preserves_typing_even_after_the_text_is_deleted () =
  scenario
    [ Setup "let request_id = Uuid::new_v4();";
      Setup "let (view, _submitted_rx) = custom_prompt_view();";
      Setup "let mut view = view.with_text_suggestion(request_id, \
      \"Loading\".into(), \"Ready\".into());";
      Act "view.handle_key_event_at(KeyEvent::from(KeyCode::Char('x')), \
      Instant::now());";
      Act "view.handle_key_event_at(KeyEvent::from(KeyCode::Backspace), \
      Instant::now());";
      Check "assert!(view.apply_text_suggestion(request_id, \
      Some(\"Generated\")));";
      Check "assert_eq!( (view.textarea.text(), \
      view.context_label.as_deref()), (\"\", None) );" ]

(* src/bottom_pane/custom_prompt_view_tests.rs:310 *)
let background_prefill_preserves_pasted_text () =
  scenario
    [ Setup "let request_id = Uuid::new_v4();";
      Setup "let (view, _submitted_rx) = custom_prompt_view();";
      Setup "let mut view = view.with_text_suggestion(request_id, \
      \"Loading\".into(), \"Ready\".into());";
      Check "assert!(view.handle_paste(\"Manual title\".to_string()));";
      Check "assert!(view.apply_text_suggestion(request_id, \
      Some(\"Generated\")));";
      Check "assert_eq!( (view.textarea.text(), \
      view.context_label.as_deref()), (\"Manual title\", None) );" ]

(* src/bottom_pane/custom_prompt_view_tests.rs:324 *)
let background_prefill_survives_cursor_movement () =
  scenario
    [ Setup "let request_id = Uuid::new_v4();";
      Setup "let (view, _submitted_rx) = custom_prompt_view();";
      Setup "let mut view = view.with_text_suggestion(request_id, \
      \"Loading\".into(), \"Ready\".into());";
      Act "view.textarea.set_text_clearing_elements(\"Existing\");";
      Act "view.textarea.set_cursor(\"Existing\".len());";
      Act "view.handle_key_event_at(KeyEvent::from(KeyCode::Left), \
      Instant::now());";
      Check "assert!(view.apply_text_suggestion(request_id, \
      Some(\"Generated\")));";
      Check "assert_eq!( (view.textarea.text(), \
      view.context_label.as_deref()), (\"Generated\", Some(\"Ready\")) );" ]

(* src/bottom_pane/custom_prompt_view_tests.rs:341 *)
let background_prefill_preserves_replace_backspace_recovery () =
  scenario
    [ Setup "let request_id = Uuid::new_v4();";
      Setup "let (view, _submitted_rx) = custom_prompt_view();";
      Setup "let mut view = view.with_text_suggestion(request_id, \
      \"Loading\".into(), \"Ready\".into());";
      Act "view.enable_vim_in_insert_mode();";
      Act "for code in [KeyCode::Esc, KeyCode::Char('R')] { \
      view.handle_key_event(KeyEvent::from(code)); }";
      Check "assert!(view.apply_text_suggestion(request_id, \
      Some(\"abc\")));";
      Act "for code in [KeyCode::Left, KeyCode::Char('X'), \
      KeyCode::Backspace] { view.handle_key_event(KeyEvent::from(code)); }";
      Check "assert_eq!( (view.textarea.text(), \
      view.textarea.vim_mode_label()), (\"abc\", Some(\"Replace\")) );" ]

(* ---- src/bottom_pane/effort_ignition_tests.rs ---- *)

(* src/bottom_pane/effort_ignition_tests.rs:9 *)
let width = 44

(* src/bottom_pane/effort_ignition_tests.rs:10 *)
let height = 3

(* src/bottom_pane/effort_ignition_tests.rs:11 *)
let draft = " > keep my draft exactly as typed"

(* src/bottom_pane/effort_ignition_tests.rs:13 *)
let test_buffer () =
  scenario
    [ Setup "let mut buf = Buffer::empty(area);";
      Act "if area.height > 1 { for (column, glyph) in \
      DRAFT.chars().take(usize::from(area.width)).enumerate() { buf[(area.x \
      + column as u16, area.y + 1)].set_symbol(&glyph.to_string()); } }";
      Act "buf" ]

(* src/bottom_pane/effort_ignition_tests.rs:43 *)
let style_name () =
  scenario
    [ Act "match style { IgnitionStyle::Wave => \"wave\", \
      IgnitionStyle::Ribbon => \"ribbon\", IgnitionStyle::Pulse => \
      \"pulse\", }" ]

(* src/bottom_pane/effort_ignition_tests.rs:75 *)
let effort_tier_maps_only_max_and_ultra () =
  scenario
    [ Check "assert_eq!( [ Some(&ReasoningEffort::Max), \
      Some(&ReasoningEffort::Ultra), Some(&ReasoningEffort::XHigh), None, ] \
      .map(EffortTier::from_effort), [Some(EffortTier::Max), \
      Some(EffortTier::Ultra), None, None] );" ]

(* src/bottom_pane/effort_ignition_tests.rs:89 *)
let effort_animation_requires_motion_and_a_reliable_palette () =
  scenario
    [ Act "for (color_level, supported) in [ (StdoutColorLevel::TrueColor, \
      true), (StdoutColorLevel::Ansi256, true), (StdoutColorLevel::Ansi16, \
      false), (StdoutColorLevel::Unknown, false), ] { assert_eq!( \
      effort_animation_enabled(/*animations_enable ... }" ]

(* src/bottom_pane/effort_ignition_tests.rs:108 *)
let prompt_accent_blends_with_the_terminal_foreground () =
  scenario
    [ Act "for (tier, fg, bg, expected) in [ ( EffortTier::Ultra, (224, 220, \
      214), (18, 22, 28), (191, 142, 249), ), (EffortTier::Max, (30, 32, \
      36), (250, 248, 244), (155, 88, 5)), ] { assert_eq!( \
      tier.accent_color_for( /*charge*/ 1.0, Some(fg), So ... }" ]

(* src/bottom_pane/effort_ignition_tests.rs:131 *)
let prompt_accent_degrades_with_terminal_color_support () =
  scenario
    [ Setup "let fg = (224, 220, 214);";
      Setup "let bg = (18, 22, 28);";
      Check "assert!(matches!( EffortTier::Ultra.accent_color_for( \
      /*charge*/ 1.0, Some(fg), Some(bg), StdoutColorLevel::Ansi256, ), \
      Some(Color::Indexed(_)) ));";
      Act "for (tier, color_level, expected) in [ ( EffortTier::Max, \
      StdoutColorLevel::Ansi16, Some(Color::Yellow), ), ( EffortTier::Ultra, \
      StdoutColorLevel::Ansi16, Some(Color::Magenta), ), (EffortTier::Ultra, \
      StdoutColorLevel::Unknown, None), ] { ... }" ]

(* src/bottom_pane/effort_ignition_tests.rs:165 *)
let max_and_ultra_prompts_render_their_accent_and_glyph () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 1, /*height*/ \
      1, );";
      Act "for (tier, glyph, color) in [ (EffortTier::Max, \"›\", \
      Color::Yellow), (EffortTier::Ultra, \"»\", Color::Magenta), ] { let \
      mut buf = Buffer::empty(area); tier.prompt_for( /*charge*/ 1.0, \
      Some((224, 220, 214)), Some((18, 22, 28)), StdoutColor ... }" ]

(* src/bottom_pane/effort_ignition_tests.rs:189 *)
let effort_ignition_clock_waits_for_its_first_visible_frame () =
  scenario
    [ Setup "let ignition = EffortIgnition::new(EffortTier::Ultra, \
      IgnitionStyle::Wave);";
      Setup "let area = Rect::default();";
      Setup "let mut buf = Buffer::empty(area);";
      Check "assert!(!ignition.render(area, area, &mut buf));";
      Check "assert_eq!(ignition.started_at.get(), None);";
      Check "assert!(!ignition.is_finished());";
      Check "assert_eq!(ignition.charge_alpha(), 0.0);" ]

(* src/bottom_pane/effort_ignition_tests.rs:202 *)
let effort_ignition_finishes_when_palette_is_unavailable () =
  scenario
    [ Setup "let ignition = EffortIgnition::new(EffortTier::Ultra, \
      IgnitionStyle::Wave);";
      Setup "let area = Rect { width: 1, height: 1, ..Rect::default() }";
      Setup "let mut buf = Buffer::empty(area);";
      Check "assert!(!ignition.render(area, area, &mut buf));";
      Check "assert_eq!(ignition.started_at.get(), None);";
      Check "assert!(ignition.is_finished());" ]

(* src/bottom_pane/effort_ignition_tests.rs:217 *)
let effort_ignition_random_styles_do_not_repeat_immediately () =
  scenario
    [ Setup "let mut previous = None;";
      Act "for _ in 0..100 { let style = IgnitionStyle::random(previous); \
      assert_ne!(Some(style), previous); previous = Some(style); }" ]

(* src/bottom_pane/effort_ignition_tests.rs:227 *)
let envelope_is_zero_outside_and_full_in_the_middle () =
  scenario
    [ Check "assert_eq!( [0.0, 1.0, 0.5].map(|elapsed| { envelope( elapsed, \
      /*total*/ 1.0, /*fade_in*/ 0.2, /*fade_out*/ 0.2, ) }), [0.0, 0.0, \
      1.0] );" ]

(* src/bottom_pane/effort_ignition_tests.rs:239 *)
let wave_only_paints_while_a_sweep_is_crossing_the_composer () =
  scenario
    [ Setup "let area = Rect::new(/*x*/ 0, /*y*/ 0, WIDTH, HEIGHT);";
      Act "for (millis, expected) in [(0, false), (475, true), (3000, \
      false)] { let mut buf = test_buffer(area); paint( EffortTier::Max, \
      IgnitionStyle::Wave, Duration::from_millis(millis), area, &mut buf, ); \
      let painted = frame(area, &buf)[HEIGHT a ... }" ]

(* src/bottom_pane/effort_ignition_tests.rs:258 *)
let spark_only_fires_after_landing () =
  scenario
    [ Setup "let start = Duration::from_millis(900);";
      Check "assert_eq!( [850, 950, 1050, 1150, 1250] .map(|millis| \
      spark_frame(Duration::from_millis(millis), start)), [None, \
      Some(\"·\"), Some(\"✦\"), Some(\"✧\"), None] );" ]

(* src/bottom_pane/effort_ignition_tests.rs:268 *)
let effort_ignition_styles_preserve_draft_and_paint_expected_content () =
  scenario
    [ Setup "let area = Rect::new(/*x*/ 0, /*y*/ 0, WIDTH, HEIGHT);";
      Act "for style in IgnitionStyle::ALL { let mut painted = false; for \
      millis in [180, 420, 720, 1100, 1580] { let mut buf = \
      test_buffer(area); paint( EffortTier::Ultra, style, \
      Duration::from_millis(millis), area, &mut buf, ); let rendered = fra \
      ... }" ]

(* src/bottom_pane/effort_ignition_tests.rs:299 *)
let effort_ignition_styles_are_safe_on_tiny_and_offset_areas () =
  scenario
    [ Act "for style in IgnitionStyle::ALL { for width in 0..=8 { for height \
      in 0..=3 { let area = Rect::new(/*x*/ 2, /*y*/ 4, width, height); let \
      mut buf = Buffer::empty(Rect::new( /*x*/ 0, /*y*/ 0, \
      width.saturating_add(4), height.saturating_add(8 ... }" ]

(* src/bottom_pane/effort_ignition_tests.rs:325 *)
let effort_ignition_animation_gallery_snapshot () =
  scenario
    [ Setup "let area = Rect::new(/*x*/ 0, /*y*/ 0, WIDTH, HEIGHT);";
      Setup "let mut frames = Vec::new();";
      Act "for style in IgnitionStyle::ALL { for tier in [EffortTier::Max, \
      EffortTier::Ultra] { let tier_name = match tier { EffortTier::Max => \
      \"MAX\", EffortTier::Ultra => \"ULTRA\", }; for millis in [0, 180, \
      420, 720, 1100, 1580, 2050] { let mut buf ... }";
      Snapshot "insta::assert_snapshot!(\"effort_ignition_animation_gallery\", \
      frames.join(\"\\n\"));" ]

(* ---- src/bottom_pane/effort_status_line_tests.rs ---- *)

(* src/bottom_pane/effort_status_line_tests.rs:18 *)
let clock_waits_for_the_first_visible_frame () =
  scenario
    [ Setup "let transition = \
      EffortStatusLineTransition::new(EffortTier::Ultra, \"gpt-5.4 high · \
      main\".into());";
      Check "assert!(!transition.is_finished());";
      Check "assert!(matches!(transition.phase.get(), \
      TransitionPhase::Pending));";
      Setup "let current = HyperlinkLine::from(\"gpt-5.4 ultra · main\");";
      Setup "let line = transition .render_line(Some(current), /*width*/ 40) \
      .expect(\"first frame should render the outgoing line\");";
      Check "assert_eq!(text(&line.line), \"gpt-5.4 high · main\");";
      Check "assert!(matches!( transition.phase.get(), \
      TransitionPhase::Running(_) ));" ]

(* src/bottom_pane/effort_status_line_tests.rs:36 *)
let outgoing_status_line_moves_right_and_clips_at_the_edge () =
  scenario
    [ Setup "let previous = HyperlinkLine::from(\"gpt-5.4 high · main\");";
      Setup "let current = HyperlinkLine::from(\"gpt-5.4 ultra · main\");";
      Setup "let first = transition_line_at( EffortTier::Ultra, &previous, \
      Some(current.clone()), Duration::ZERO, /*width*/ 28, ) \
      .expect(\"outgoing line should be visible\");";
      Setup "let middle = transition_line_at( EffortTier::Ultra, &previous, \
      Some(current), Duration::from_millis(300), /*width*/ 28, ) \
      .expect(\"outgoing line should be visible\");";
      Check "assert_eq!(text(&first.line), \"gpt-5.4 high · main\");";
      Setup "let first_offset = text(&first.line) .find(\"gpt-5.4\") \
      .expect(\"first frame should contain the outgoing model\");";
      Setup "let middle_offset = text(&middle.line) .find(\"gpt-5.4\") \
      .expect(\"middle frame should contain the outgoing model\");";
      Check "assert!(middle_offset > first_offset);";
      Check "assert!(middle.width() <= 28);" ]

(* src/bottom_pane/effort_status_line_tests.rs:69 *)
let label_and_refreshed_line_appear_in_order () =
  scenario
    [ Setup "let previous = HyperlinkLine::from(\"gpt-5.4 high · main\");";
      Setup "let current = HyperlinkLine::from(\"gpt-5.4 max · main\");";
      Setup "let label = transition_line_at( EffortTier::Max, &previous, \
      Some(current.clone()), Duration::from_millis(1500), /*width*/ 32, ) \
      .expect(\"label should be visible\");";
      Setup "let refreshed = transition_line_at( EffortTier::Max, &previous, \
      Some(current), Duration::from_millis(2200), /*width*/ 32, ) \
      .expect(\"refreshed status line should be visible\");";
      Check "assert_eq!(text(&label.line), \" M A X\");";
      Check "assert_eq!(text(&refreshed.line), \"gpt-5.4 max · main\");" ]

(* src/bottom_pane/effort_status_line_tests.rs:95 *)
let unicode_and_span_boundaries_are_safe_on_narrow_rows () =
  scenario
    [ Setup "let previous = HyperlinkLine::from(Line::from(vec![\"模型 \
      \".cyan(), \"👩‍💻 main\".underlined()]));";
      Setup "let current = HyperlinkLine::from(Line::from(vec![ \"模型 \
      \".cyan(), \"ultra · main\".underlined(), ]));";
      Act "for width in 0..=12 { for elapsed in [ Duration::ZERO, \
      Duration::from_millis(300), Duration::from_millis(700), \
      Duration::from_millis(1450), Duration::from_millis(2250), \
      Duration::from_millis(2500), ] { let line = transition_line_at( Effo \
      ... }" ]

(* src/bottom_pane/effort_status_line_tests.rs:124 *)
let links_follow_the_visible_text_through_the_effort_transition () =
  scenario
    [ Setup "let old_url = \"https:";
      Setup "let new_url = \"https:";
      Setup "let mut previous = HyperlinkLine::from(\"a \");";
      Act "previous.push_span(\"PR42界\".into(), Some(old_url));";
      Setup "let mut current = HyperlinkLine::from(\"b \");";
      Act "current.push_span(\"PR43\".into(), Some(new_url));";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 8, /*height*/ \
      1, );";
      Act "for (elapsed_ms, visible, linked_columns, url) in [ (310, \" a \
      PR42 \", 3..7, old_url), (1500, \" M A X \", 0..0, old_url), (2200, \
      \"b PR43 \", 2..6, new_url), ] { let frame = transition_line_at( \
      EffortTier::Max, &previous, Some(current.clone( ... }" ]

(* src/bottom_pane/effort_status_line_tests.rs:164 *)
let palette_status_line_colors_survive_the_fade () =
  scenario
    [ Act "for color in [ Color::Cyan, Color::Green, Color::Magenta, \
      indexed_color(/*index*/ 123), ] { let mut style = \
      Style::default().fg(color); apply_fade( &mut style, EffortTier::Ultra, \
      /*opacity*/ 0.4, /*tint*/ 1.0, ); assert_eq!(style.fg, Som ... }" ]

(* src/bottom_pane/effort_status_line_tests.rs:184 *)
let ultra_letters_start_wide_at_the_edges_and_converge_to_the_center () =
  scenario
    [ Setup "let scattered = tier_label_line( EffortTier::Ultra, /*width*/ \
      40, /*assemble*/ 0.0, /*opacity*/ 1.0, );";
      Setup "let settled = tier_label_line( EffortTier::Ultra, /*width*/ 40, \
      /*assemble*/ 1.0, /*opacity*/ 1.0, );";
      Setup "let positions = text(&scattered) .char_indices() \
      .filter_map(|(index, letter)| \
      letter.is_ascii_uppercase().then_some(index)) .collect::<Vec<_>>();";
      Setup "let gaps = positions .windows(2) .map(|pair| \
      pair[1].saturating_sub(pair[0])) .collect::<Vec<_>>();";
      Check "assert_eq!(positions.len(), 5);";
      Check "assert!(gaps[0] > gaps[1]);";
      Check "assert!(gaps[3] > gaps[2]);";
      Check "assert_eq!(text(&settled), \" U L T R A\");" ]

(* src/bottom_pane/effort_status_line_tests.rs:213 *)
let transition_frames_snapshot () =
  scenario
    [ Setup "let previous = HyperlinkLine::from(Line::from(vec![\"gpt-5.4 \
      high\".cyan(), \" · main\".dim()]));";
      Setup "let max = HyperlinkLine::from(Line::from(vec![\"gpt-5.4 \
      max\".cyan(), \" · main\".dim()]));";
      Setup "let ultra = HyperlinkLine::from(Line::from(vec![\"gpt-5.4 \
      ultra\".cyan(), \" · main\".dim()]));";
      Setup "let mut frames = Vec::new();";
      Act "for (tier, current) in [(EffortTier::Max, &max), \
      (EffortTier::Ultra, &ultra)] { for millis in [ 0, 300, 520, 680, 820, \
      1050, 1320, 1550, 1800, 2020, 2250, 2500, ] { let line = \
      transition_line_at( tier, &previous, Some(current.clone()), D ... }";
      Snapshot "insta::assert_snapshot!(\"effort_status_line_transition_frames\", \
      frames.join(\"\\n\"));" ]

let all_scenarios =
  [ unavailable_side_conversation_command_is_shown_only_when_searched ();
    filter_includes_init_when_typing_prefix ();
    selecting_init_by_exact_match ();
    model_is_first_suggestion_for_mo ();
    service_tier_command_uses_catalog_name_and_description ();
    command_popup_wrap_boundary_preserves_following_choice ();
    filtered_commands_keep_presentation_order_for_prefix ();
    app_command_popup_snapshot ();
    voice_command_popup_snapshot ();
    prefix_filter_limits_matches_for_ac ();
    changing_filter_resets_selection_after_scrolling ();
    ranked_shutdown_commands_require_explicit_selection ();
    quit_hidden_in_empty_filter_but_shown_for_prefix ();
    btw_hidden_in_empty_filter_but_shown_for_prefix ();
    plan_command_hidden_when_collaboration_modes_disabled ();
    plan_command_visible_when_collaboration_modes_enabled ();
    debug_commands_are_hidden_from_popup ();
    picker_prompt_keeps_multiline_cursor_and_escape_hint_visible_after_resize ();
    paste_burst_newline_does_not_submit_short_first_line ();
    paste_burst_newline_after_tab_does_not_submit ();
    delayed_enter_after_typing_submits ();
    vim_insert_escape_clears_paste_burst_before_enter ();
    vim_prompt_hint_tracks_escape_behavior ();
    vim_insert_cursor_tracks_mode_and_normal_mode_commands ();
    escape_without_vim_cancels_prompt ();
    background_prefill_requires_a_matching_unedited_prompt ();
    background_prefill_failure_clears_loading_without_changing_text ();
    background_prefill_preserves_typing_even_after_the_text_is_deleted ();
    background_prefill_preserves_pasted_text ();
    background_prefill_survives_cursor_movement ();
    background_prefill_preserves_replace_backspace_recovery ();
    test_buffer ();
    style_name ();
    effort_tier_maps_only_max_and_ultra ();
    effort_animation_requires_motion_and_a_reliable_palette ();
    prompt_accent_blends_with_the_terminal_foreground ();
    prompt_accent_degrades_with_terminal_color_support ();
    max_and_ultra_prompts_render_their_accent_and_glyph ();
    effort_ignition_clock_waits_for_its_first_visible_frame ();
    effort_ignition_finishes_when_palette_is_unavailable ();
    effort_ignition_random_styles_do_not_repeat_immediately ();
    envelope_is_zero_outside_and_full_in_the_middle ();
    wave_only_paints_while_a_sweep_is_crossing_the_composer ();
    spark_only_fires_after_landing ();
    effort_ignition_styles_preserve_draft_and_paint_expected_content ();
    effort_ignition_styles_are_safe_on_tiny_and_offset_areas ();
    effort_ignition_animation_gallery_snapshot ();
    clock_waits_for_the_first_visible_frame ();
    outgoing_status_line_moves_right_and_clips_at_the_edge ();
    label_and_refreshed_line_appear_in_order ();
    unicode_and_span_boundaries_are_safe_on_narrow_rows ();
    links_follow_the_visible_text_through_the_effort_transition ();
    palette_status_line_colors_survive_the_fade ();
    ultra_letters_start_wide_at_the_edges_and_converge_to_the_center ();
    transition_frames_snapshot () ]

(* ---- executable semantic pins ---- *)
(* Command-popup filtering (command_popup.rs ALIAS_COMMANDS +
   slash_commands.rs commands_for_popup) and effort ignition
   pure logic, exercised against the production bodies. *)
let command_popup_effort_pin =
  let names prefix =
    List.map
      (fun c -> c.Codex_slash.command)
      (Codex_slash.filter_prefix prefix)
  in
  (not (List.mem "quit" (names "")))
  && (not (List.mem "btw" (names "")))
  && List.mem "quit" (names "qu")
  && List.mem "btw" (names "bt")
  && (not (List.exists (fun n -> String.length n >= 5 && String.sub n 0 5 = "debug") (names "")))
  && (not (List.mem "apps" (names "")))
  && (match names "mo" with "model" :: _ -> true | _ -> false)
  && (not (List.mem "compact" (names "ac")))
  && (match names "init" with "init" :: _ -> true | _ -> false)
  && width = 44 && height = 3
  && draft = " > keep my draft exactly as typed"
  && Codex_effort_ignition_surface.from_effort (Some "max")
     = Some Codex_effort_ignition_surface.Tier_max
  && Codex_effort_ignition_surface.from_effort (Some "ultra")
     = Some Codex_effort_ignition_surface.Tier_ultra
  && Codex_effort_ignition_surface.from_effort (Some "xhigh") = None
  && Codex_effort_ignition_surface.from_effort None = None
  && Codex_effort_ignition_surface.envelope 0.0 1.0 0.2 0.2 = 0.0
  && Codex_effort_ignition_surface.envelope 1.0 1.0 0.2 0.2 = 0.0
  && Codex_effort_ignition_surface.envelope 0.5 1.0 0.2 0.2 = 1.0
  && Codex_effort_ignition_surface.effort_animation_enabled true
       Codex_effort_ignition_surface.Level_truecolor
  && Codex_effort_ignition_surface.effort_animation_enabled true
       Codex_effort_ignition_surface.Level_ansi256
  && not
       (Codex_effort_ignition_surface.effort_animation_enabled true
          Codex_effort_ignition_surface.Level_ansi16)
  && not
       (Codex_effort_ignition_surface.effort_animation_enabled false
          Codex_effort_ignition_surface.Level_truecolor)
