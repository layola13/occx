(* Chat-composer footer, shell-mode and vim checks: body transcription.
   Upstream: src/bottom_pane/chat_composer.rs
   at 52baeae (47 declarations), as ordered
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

(* ---- src/bottom_pane/chat_composer.rs ---- *)

(* src/bottom_pane/chat_composer.rs:5111 *)
let effort_tests_module = "mod effort_tests;"

(* src/bottom_pane/chat_composer.rs:5115 *)
let enter_tests_module = "mod enter_tests;"

(* src/bottom_pane/chat_composer.rs:5164 *)
let parent_owned_thread_placeholder_snapshot () =
  scenario
    [ Act "snapshot_composer_state( \"parent_owned_thread_placeholder\", \
      false, ChatComposer::set_parent_owned_thread, );" ]

(* src/bottom_pane/chat_composer.rs:5173 *)
let composer_with_light_or_missing_palette () =
  scenario
    [ Setup "let colors = crate::terminal_probe::DefaultColors { fg: (0x55, \
      0x57, 0x53), bg: (0xff, 0xff, 0xff), };";
      Setup "let (mut composer, _rx) = new_test_composer();";
      Setup "let area = Rect::new( 0, 0, 48, 6, );";
      Check "crate::terminal_palette::with_test_default_colors(colors, || { \
      let mut buffer = Buffer::empty(area); composer.render(area, &mut \
      buffer); assert_eq!( buffer[(0, 1)].bg, \
      crate::terminal_palette::rgb_color((244, 244, 244)) ); \
      insta::assert_ ...";
      Check "crate::terminal_palette::with_test_default_colors( None, || { \
      composer.draft.textarea.insert_str(\"Explain \"); \
      composer.draft.textarea.insert_element(\"@file.rs\"); \
      composer.set_remote_image_urls(vec![Arc::from(\"https://example.com/image.pn \
      ..." ]

(* src/bottom_pane/chat_composer.rs:5204 *)
let footer_hint_row_is_separated_from_composer () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let area = Rect::new(0, 0, 40, 6);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render(area, &mut buf);";
      Setup "let row_to_string = |y: u16| { let mut row = String::new(); for x \
      in 0..area.width { row.push(buf[(x, \
      y)].symbol().chars().next().unwrap_or(' ')); } row };";
      Setup "let mut hint_row: Option<(u16, String)> = None;";
      Act "for y in 0..area.height { let row = row_to_string(y); if \
      row.contains(\"? for shortcuts\") { hint_row = Some((y, row)); \
      break; } } let (hint_row_idx, hint_row_contents) = \
      hint_row.expect(\"expected footer hint row to be rendered\");";
      Check "assert_eq!( hint_row_idx, area.height - 1, \"hint row should \
      occupy the bottom line: {hint_row_contents:?}\", );";
      Check "assert!( hint_row_idx > 0, \"expected a spacing row above the \
      footer hints\", );";
      Setup "let spacing_row = row_to_string(hint_row_idx - 1);";
      Check "assert_eq!( spacing_row.trim(), \"\", \"expected blank spacing \
      row above hints but saw: {spacing_row:?}\", );" ]

(* src/bottom_pane/chat_composer.rs:5258 *)
let footer_flash_overrides_footer_hint_override () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_footer_hint_override(Some(vec![(\"K\".to_string(), \
      \"label\".to_string())]));";
      Act "composer.show_footer_flash(Line::from(\"FLASH\"), \
      Duration::from_secs(10));";
      Setup "let area = Rect::new(0, 0, 60, 6);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render(area, &mut buf);";
      Setup "let mut bottom_row = String::new();";
      Check "for x in 0..area.width { bottom_row.push( buf[(x, area.height - \
      1)] .symbol() .chars() .next() .unwrap_or(' '), ); } assert!( \
      bottom_row.contains(\"FLASH\"), \"expected flash content to render \
      in footer row, saw: {bottom_row:?}\", );";
      Check "assert!( !bottom_row.contains(\"K label\"), \"expected flash to \
      override hint override, saw: {bottom_row:?}\", );" ]

(* src/bottom_pane/chat_composer.rs:5296 *)
let footer_flash_expires_and_falls_back_to_hint_override () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_footer_hint_override(Some(vec![(\"K\".to_string(), \
      \"label\".to_string())]));";
      Act "composer.show_footer_flash(Line::from(\"FLASH\"), \
      Duration::from_secs(10));";
      Act "composer.footer.flash.as_mut().unwrap().expires_at = Instant::now() \
      - Duration::from_secs(1);";
      Setup "let area = Rect::new(0, 0, 60, 6);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render(area, &mut buf);";
      Setup "let mut bottom_row = String::new();";
      Check "for x in 0..area.width { bottom_row.push( buf[(x, area.height - \
      1)] .symbol() .chars() .next() .unwrap_or(' '), ); } assert!( \
      bottom_row.contains(\"K label\"), \"expected hint override to \
      render after flash expired, saw: {bottom_row:?}\", );";
      Check "assert!( !bottom_row.contains(\"FLASH\"), \"expected expired \
      flash to be hidden, saw: {bottom_row:?}\", );" ]

(* src/bottom_pane/chat_composer.rs:5335 *)
let snapshot_composer_state_with_width () =
  scenario
    [ Act "use ratatui::Terminal;";
      Act "use ratatui::backend::TestBackend;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, \
      enhanced_keys_supported, \"Ask Codex to do anything\".to_string(), \
      false, );";
      Act "setup(&mut composer);";
      Setup "let footer_props = composer.footer_props();";
      Setup "let footer_lines = footer_height(&footer_props, width);";
      Setup "let height = footer_lines + 8;";
      Setup "let mut terminal = Terminal::new(TestBackend::new(width, \
      height)).unwrap();";
      Act "terminal .draw(|f| composer.render(f.area(), f.buffer_mut())) \
      .unwrap();";
      Check "insta::assert_snapshot!(name, terminal.backend());" ]

(* src/bottom_pane/chat_composer.rs:5366 *)
let snapshot_composer_state () =
  scenario
    [ Act "snapshot_composer_state_with_width( name, 100, \
      enhanced_keys_supported, setup, );" ]

(* src/bottom_pane/chat_composer.rs:5379 *)
let footer_mode_snapshots () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Act "snapshot_composer_state( \"footer_mode_shortcut_overlay\", true, \
      |composer| { composer.set_esc_backtrack_hint( true); let _ = \
      composer .handle_key_event(KeyEvent::new(KeyCode::Char('?'), \
      KeyModifiers::NONE)); }, );";
      Act "snapshot_composer_state( \
      \"footer_mode_shortcut_overlay_queue_submissions\", true, \
      |composer| { composer.set_queue_submissions( true); let _ = \
      composer .handle_key_event(KeyEvent::new(KeyCode::Char('?'), \
      KeyModifiers::NONE)); }, );";
      Act "snapshot_composer_state( \"footer_mode_ctrl_c_quit\", true, \
      |composer| { composer.show_quit_shortcut_hint( \
      key_hint::ctrl(KeyCode::Char('c')), true, ); }, );";
      Act "snapshot_composer_state( \"footer_mode_ctrl_c_then_esc_hint\", \
      true, |composer| { composer.show_quit_shortcut_hint( \
      key_hint::ctrl(KeyCode::Char('c')), true, ); let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NO ...";
      Act "snapshot_composer_state( \"footer_mode_esc_hint_from_overlay\", \
      true, |composer| { let _ = composer \
      .handle_key_event(KeyEvent::new(KeyCode::Char('?'), \
      KeyModifiers::NONE)); let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Esc, Key ...";
      Act "snapshot_composer_state( \"footer_mode_esc_hint_backtrack\", true, \
      |composer| { composer.set_esc_backtrack_hint( true); let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE)); }, );";
      Act "snapshot_composer_state( \
      \"footer_mode_overlay_then_external_esc_hint\", true, |composer| { \
      let _ = composer \
      .handle_key_event(KeyEvent::new(KeyCode::Char('?'), \
      KeyModifiers::NONE)); composer.set_esc_backtrack_hint( true); }, \
      );";
      Act "snapshot_composer_state( \"footer_mode_hidden_while_typing\", true, \
      |composer| { type_chars_humanlike(composer, &['h']); }, );";
      Act "snapshot_composer_state( \"footer_mode_history_search\", true, \
      |composer| { composer .history \
      .record_local_submission(HistoryEntry::new(\"cargo \
      test\".to_string())); let _ = composer \
      .handle_key_event(KeyEvent::new(KeyCode::Char('r'), KeyMo ...";
      Act "snapshot_composer_state( \
      \"footer_mode_history_search_unavailable\", true, |composer| { \
      composer.set_text_content(\"draft\".to_string(), Vec::new(), \
      Vec::new()); composer.begin_history_search(); for ch in ['g', 'i', \
      't'] { let _ = composer . ...";
      Act "snapshot_composer_state( \
      \"footer_mode_shell_command_absorbs_bang\", true, |composer| { \
      composer.set_status_line_enabled( true); \
      composer.set_status_line(Some( Line::from(\"gpt-5.4 high fast · \
      ~/code/codex-1 · Context 0% used\").into(), ));  ...";
      Act "snapshot_composer_state( \
      \"footer_mode_shell_command_escape_exits_empty_mode\", true, \
      |composer| { composer.set_status_line_enabled( true); \
      composer.set_status_line(Some( Line::from(\"gpt-5.4 high fast · \
      ~/code/codex-1 · Context 0% used\").i ..." ]

(* src/bottom_pane/chat_composer.rs:5526 *)
let shell_command_cursor_uses_absorbed_prefix () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let area = Rect::new(0, 0, 40, 5);";
      Act "composer.set_text_content(\"!git\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.move_cursor_to_end();";
      Check "assert_eq!(composer.cursor_pos(area), Some((5, 1)));";
      Act "composer.set_text_content(\"! git\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.move_cursor_to_end();";
      Check "assert_eq!(composer.cursor_pos(area), Some((6, 1)));" ]

(* src/bottom_pane/chat_composer.rs:5548 *)
let shell_command_uses_shell_accent_style () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_status_line_enabled( true);";
      Act "composer.set_status_line(Some( Line::from(\"gpt-5.4 high fast · \
      ~/code/codex-1 · Context 0% used\").into(), ));";
      Act "composer.set_text_content(\"!git status\".to_string(), Vec::new(), \
      Vec::new());";
      Setup "let area = Rect::new(0, 0, 100, 9);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render(area, &mut buf);";
      Setup "let prompt_cell = &buf[(0, 1)];";
      Check "assert_eq!(prompt_cell.symbol(), \"!\");";
      Check "assert_eq!(prompt_cell.style().fg, Some(Color::LightRed));";
      Setup "let footer_y = area.height - 1;";
      Setup "let footer_text = (0..area.width) .map(|x| buf[(x, \
      footer_y)].symbol().chars().next().unwrap_or(' ')) \
      .collect::<String>();";
      Setup "let shell_label_x = footer_text .find(\"Shell mode\") \
      .expect(\"expected shell mode footer label\");";
      Check "assert_eq!( buf[(shell_label_x as u16, footer_y)].style().fg, \
      Some(Color::LightRed) );" ]

(* src/bottom_pane/chat_composer.rs:5585 *)
let plugin_mention_foreground_color () =
  scenario
    [ Setup "let area = Rect::new(0, 0, 40, 5);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render(area, &mut buf);";
      Setup "let textarea_row = 1;";
      Setup "let row_text = (0..area.width) .map(|x| { buf[(x, textarea_row)] \
      .symbol() .chars() .next() .unwrap_or(' ') }) \
      .collect::<String>();";
      Setup "let mention_x = row_text .find(\"@sample\") .expect(\"expected \
      plugin mention in composer row\");";
      Act "buf[(mention_x as u16, textarea_row)].style().fg" ]

(* src/bottom_pane/chat_composer.rs:5607 *)
let plugin_at_mentions_use_plugin_accent_style () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content_with_mention_bindings( \"@sample \
      plugin\".to_string(), Vec::new(), Vec::new(), vec![MentionBinding \
      { sigil: '@', mention: \"sample\".to_string(), path: \
      \"plugin://sample@test\".to_string(), }], );";
      Check "assert_eq!( plugin_mention_foreground_color(&composer), \
      Some(Color::Magenta) );" ]

(* src/bottom_pane/chat_composer.rs:5635 *)
let plugin_at_mentions_render_with_plugin_accent_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content_with_mention_bindings( \"@sample \
      plugin\".to_string(), Vec::new(), Vec::new(), vec![MentionBinding \
      { sigil: '@', mention: \"sample\".to_string(), path: \
      \"plugin://sample@test\".to_string(), }], );";
      Setup "let area = Rect::new(0, 0, 40, 5);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render(area, &mut buf);";
      Setup "let textarea_row = 1;";
      Setup "let mut text = String::new();";
      Setup "let mut magenta = String::new();";
      Check "for x in 0..area.width { let cell = &buf[(x, textarea_row)]; \
      text.push(cell.symbol().chars().next().unwrap_or(' ')); \
      magenta.push(if cell.style().fg == Some(Color::Magenta) { '^' } \
      else { ' ' }); } while text.ends_with(' ') { text.pop(); ..." ]

(* src/bottom_pane/chat_composer.rs:5686 *)
let recalled_plugin_at_mentions_keep_plugin_accent_style () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content_with_mention_bindings( \"@sample \
      @sample\".to_string(), Vec::new(), Vec::new(), vec![MentionBinding \
      { sigil: '@', mention: \"sample\".to_string(), path: \
      \"plugin://sample@test\".to_string(), }], );";
      Setup "let selected = composer.current_text_elements();";
      Act "composer.draft.textarea.add_element_range(8..15).unwrap();";
      Check "assert_eq!(composer.current_text_elements(), selected);";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::Submitted { .. }));";
      Act "composer.set_text_content(String::new(), Vec::new(), Vec::new());";
      Setup "let (_, needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Check "assert!(needs_redraw);";
      Check "assert_eq!( plugin_mention_foreground_color(&composer), \
      Some(Color::Magenta) );" ]

(* src/bottom_pane/chat_composer.rs:5726 *)
let status_line_hyperlink_marks_pr_number_cells () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let url = \"https://github.com/openai/codex/pull/20252\";";
      Act "composer.set_status_line_enabled( true);";
      Act "composer.set_status_line( \
      crate::bottom_pane::status_line_from_segments( [( \
      crate::bottom_pane::status_line_setup::StatusLineItem::PullRequestNumber, \
      \"PR #20252\".to_string(), )], false, None, Some(url), ) \
      .map(Into::into), );";
      Setup "let area = Rect::new(0, 0, 40, 6);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render(area, &mut buf);";
      Setup "let marked_cells = (area.top()..area.bottom()) .flat_map(|y| \
      (area.left()..area.right()).map(move |x| (x, y))) .filter(|&(x, \
      y)| buf[(x, y)].symbol().contains(url)) .count();";
      Check "assert_eq!(marked_cells, \"PR #20252\".chars().count());" ]

(* src/bottom_pane/chat_composer.rs:5763 *)
let deleting_prefix_keeps_bang_literal_on_submission () =
  scenario
    [ Check "for disable_paste_burst in [false, true] { for should_queue in \
      [false, true] { let (mut composer, _rx) = new_test_composer(); \
      composer.set_disable_paste_burst(disable_paste_burst); \
      composer.set_task_running(should_queue); type_chars_huma ..." ]

(* src/bottom_pane/chat_composer.rs:5803 *)
let deleting_prefix_keeps_bang_editable_snapshot () =
  scenario
    [ Act "snapshot_composer_state_with_width( \
      \"deleting_prefix_keeps_bang_literal\", 60, false, |composer| { \
      composer.set_disable_paste_burst( true); \
      composer.handle_paste(\"Yes! I agree.\".to_owned()); \
      composer.handle_key_event(KeyEvent::new(KeyCode ...";
      Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.handle_paste(\"Yes! I agree.\".to_owned());";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Home, \
      KeyModifiers::NONE));";
      Check "for _ in 0..4 { \
      composer.handle_key_event(KeyEvent::new(KeyCode::Delete, \
      KeyModifiers::NONE)); } assert_eq!(composer.current_text(), \" I \
      agree.\");";
      Check "assert!(!composer.draft.is_bash_mode);" ]

(* src/bottom_pane/chat_composer.rs:5828 *)
let esc_exits_empty_shell_mode () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "type_chars_humanlike(&mut composer, &['!']);";
      Check "assert!(composer.draft.is_bash_mode);";
      Check "assert_eq!(composer.current_text(), \"!\");";
      Setup "let (result, needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::None));";
      Check "assert!(needs_redraw);";
      Check "assert!(!composer.draft.is_bash_mode);";
      Check "assert_eq!(composer.current_text(), \"\");" ]

(* src/bottom_pane/chat_composer.rs:5857 *)
let esc_keeps_shell_mode_when_paste_burst_flushes_pending_text () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "type_chars_humanlike(&mut composer, &['!']);";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('g'), \
      KeyModifiers::NONE));";
      Check "assert!(composer.is_in_paste_burst());";
      Check "assert_eq!(composer.current_text(), \"!\");";
      Setup "let (result, needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::None));";
      Check "assert!(needs_redraw);";
      Check "assert!(composer.draft.is_bash_mode);";
      Check "assert_eq!(composer.current_text(), \"!g\");" ]

(* src/bottom_pane/chat_composer.rs:5887 *)
let footer_collapse_snapshots () =
  scenario
    [ Act "fn setup_collab_footer( composer: &mut ChatComposer, \
      context_percent: i64, indicator: \
      Option<CollaborationModeIndicator>, ) { \
      composer.set_collaboration_modes_enabled( true); \
      composer.set_collaboration_mode_indicator(indicator); composer ...";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_empty_mode_cycle_with_context\", 60, true, \
      |composer| { setup_collab_footer( composer, 100, None, ); }, );";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_empty_mode_cycle_without_context\", 44, true, \
      |composer| { setup_collab_footer( composer, 100, None, ); }, );";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_empty_mode_only\", 26, true, |composer| { \
      setup_collab_footer( composer, 100, None, ); }, );";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_plan_empty_full\", 120, true, |composer| { \
      setup_collab_footer( composer, 100, \
      Some(CollaborationModeIndicator::Plan), ); }, );";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_plan_empty_mode_cycle_with_context\", 60, true, \
      |composer| { setup_collab_footer( composer, 100, \
      Some(CollaborationModeIndicator::Plan), ); }, );";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_plan_empty_mode_cycle_without_context\", 44, \
      true, |composer| { setup_collab_footer( composer, 100, \
      Some(CollaborationModeIndicator::Plan), ); }, );";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_plan_empty_mode_only\", 26, true, |composer| { \
      setup_collab_footer( composer, 100, \
      Some(CollaborationModeIndicator::Plan), ); }, );";
      Act "snapshot_composer_state_with_width( \"footer_collapse_queue_full\", \
      120, true, |composer| { setup_collab_footer( composer, 98, None, \
      ); composer.set_task_running( true); \
      composer.set_text_content(\"Test\".to_string(), Vec::new(), \
      Vec::new()) ...";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_queue_short_with_context\", 50, true, |composer| \
      { setup_collab_footer( composer, 98, None, ); \
      composer.set_task_running( true); \
      composer.set_text_content(\"Test\".to_string(), Vec::new() ...";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_queue_message_without_context\", 40, true, \
      |composer| { setup_collab_footer( composer, 98, None, ); \
      composer.set_task_running( true); \
      composer.set_text_content(\"Test\".to_string(), Vec:: ...";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_queue_short_without_context\", 30, true, \
      |composer| { setup_collab_footer( composer, 98, None, ); \
      composer.set_task_running( true); \
      composer.set_text_content(\"Test\".to_string(), Vec::ne ...";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_queue_mode_only\", 20, true, |composer| { \
      setup_collab_footer( composer, 98, None, ); \
      composer.set_task_running( true); \
      composer.set_text_content(\"Test\".to_string(), Vec::new(), \
      Vec::ne ...";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_plan_queue_full\", 120, true, |composer| { \
      setup_collab_footer( composer, 98, \
      Some(CollaborationModeIndicator::Plan), ); \
      composer.set_task_running( true); composer.set_text_content(\"Tes \
      ...";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_plan_queue_short_with_context\", 50, true, \
      |composer| { setup_collab_footer( composer, 98, \
      Some(CollaborationModeIndicator::Plan), ); \
      composer.set_task_running( true); composer.set_text ...";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_plan_queue_message_without_context\", 40, true, \
      |composer| { setup_collab_footer( composer, 98, \
      Some(CollaborationModeIndicator::Plan), ); \
      composer.set_task_running( true); composer.set ...";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_plan_queue_short_without_context\", 30, true, \
      |composer| { setup_collab_footer( composer, 98, \
      Some(CollaborationModeIndicator::Plan), ); \
      composer.set_task_running( true); composer.set_t ...";
      Act "snapshot_composer_state_with_width( \
      \"footer_collapse_plan_queue_mode_only\", 20, true, |composer| { \
      setup_collab_footer( composer, 98, \
      Some(CollaborationModeIndicator::Plan), ); \
      composer.set_task_running( true); composer.set_text_content( ..." ]

(* src/bottom_pane/chat_composer.rs:5888 *)
let setup_collab_footer () =
  scenario
    [ Act "composer.set_collaboration_modes_enabled( true);";
      Act "composer.set_collaboration_mode_indicator(indicator);";
      Act "composer.set_context_window(Some(context_percent), None);" ]

(* src/bottom_pane/chat_composer.rs:6126 *)
let esc_hint_stays_hidden_with_draft_content () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "type_chars_humanlike(&mut composer, &['d']);";
      Check "assert!(!composer.is_empty());";
      Check "assert_eq!(composer.current_text(), \"d\");";
      Check "assert_eq!(composer.footer.mode, FooterMode::ComposerEmpty);";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.footer.mode, FooterMode::ComposerEmpty);";
      Check "assert!(!composer.footer.esc_backtrack_hint);" ]

(* src/bottom_pane/chat_composer.rs:6155 *)
let empty_vim_insert_escape_enters_normal_without_esc_hint () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_vim_enabled( true);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), \
      KeyModifiers::NONE));";
      Check "assert!(composer.is_empty());";
      Check "assert_eq!(composer.vim_mode_indicator_span(), \
      Some(\"INSERT\".green()));";
      Setup "let (result, needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::None));";
      Check "assert!(needs_redraw);";
      Check "assert!(composer.is_empty());";
      Check "assert_eq!(composer.vim_mode_indicator_span(), \
      Some(\"NORMAL\".magenta()));";
      Check "assert_eq!(composer.footer.mode, FooterMode::ComposerEmpty);";
      Check "assert!(!composer.footer.esc_backtrack_hint);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Char('R'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.vim_mode_indicator_span(), \
      Some(\"REPLACE\".cyan()));";
      Act "snapshot_composer_state( \"vim_replace_mode\", true, |composer| { \
      composer.set_vim_enabled( true); \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('R'), \
      KeyModifiers::NONE)); \
      composer.handle_paste(\"x\".repeat(LARGE_PASTE_CHAR_THRESHOL ...";
      Act "composer.insert_str(\"ok\");";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::Submitted { .. }));";
      Check "assert_eq!(composer.current_text(), \"\");";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.vim_mode_indicator_span(), \
      Some(\"NORMAL\".magenta()));" ]

(* src/bottom_pane/chat_composer.rs:6206 *)
let slash_opens_command_popup_in_vim_insert_mode () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), true, );";
      Act "composer.set_vim_enabled( true);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), \
      KeyModifiers::NONE));";
      Setup "let (result, needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('/'), \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::None));";
      Check "assert!(needs_redraw);";
      Check "assert_eq!(composer.draft.textarea.text(), \"/\");";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"/\".len());";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::Command(_)));";
      Check "assert_eq!(composer.vim_mode_indicator_span(), \
      Some(\"INSERT\".green()));" ]

(* src/bottom_pane/chat_composer.rs:6235 *)
let slash_command_dispatches_after_vim_insert_slash () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), true, );";
      Act "composer.set_vim_enabled( true);";
      Check "for ch in ['i', '/', 'd', 'i', 'f', 'f'] { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NONE)); } assert_eq!(composer.draft.textarea.text(), \
      \"/diff\");";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::Command(_)));";
      Setup "let (result, needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(needs_redraw);";
      Check "assert!(composer.is_empty());";
      Check "assert_eq!(composer.vim_mode_indicator_span(), \
      Some(\"INSERT\".green()));";
      Check "assert!(matches!(result, \
      InputResult::Command(SlashCommand::Diff)));" ]

(* src/bottom_pane/chat_composer.rs:6267 *)
let inline_slash_command_dispatch_resets_vim_mode_to_insert () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), true, );";
      Act "composer.set_collaboration_modes_enabled( true);";
      Act "composer.set_vim_enabled( true);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), \
      KeyModifiers::NONE));";
      Act "composer.set_text_content(\"/plan investigate this\".to_string(), \
      Vec::new(), Vec::new());";
      Act "composer.popups.active = ActivePopup::None;";
      Setup "let (result, needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(needs_redraw);";
      Check "assert_eq!(composer.vim_mode_indicator_span(), \
      Some(\"INSERT\".green()));";
      Check "match result { InputResult::CommandWithArgs(cmd, args, \
      text_elements) => { assert_eq!(cmd, SlashCommand::Plan); \
      assert_eq!(args, \"investigate this\"); \
      assert!(text_elements.is_empty()); } _ => panic!(\"expected \
      CommandWithArgs\"), } compose ...";
      Check "for code in [KeyCode::Char('x'), KeyCode::Esc, \
      KeyCode::Char('.')] { \
      composer.handle_key_event(KeyEvent::new(code, \
      KeyModifiers::NONE)); } assert_eq!(composer.current_text(), \
      \"xx\");" ]

(* src/bottom_pane/chat_composer.rs:6310 *)
let bang_enters_shell_mode_in_vim_normal_mode () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), true, );";
      Act "composer.set_vim_enabled( true);";
      Setup "let (result, needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('!'), \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::None));";
      Check "assert!(needs_redraw);";
      Check "assert!(composer.draft.is_bash_mode);";
      Check "assert_eq!(composer.current_text(), \"!\");";
      Check "assert_eq!(composer.draft.textarea.text(), \"\");";
      Check "assert_eq!(composer.vim_mode_indicator_span(), \
      Some(\"INSERT\".green()));" ]

(* src/bottom_pane/chat_composer.rs:6338 *)
let shell_command_can_be_typed_after_vim_normal_bang () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), true, );";
      Act "composer.set_vim_enabled( true);";
      Check "for ch in ['!', 'e', 'c', 'h', 'o'] { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NONE)); } assert!(composer.draft.is_bash_mode);";
      Check "assert_eq!(composer.current_text(), \"!echo\");";
      Check "assert_eq!(composer.draft.textarea.text(), \"echo\");";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));" ]

(* src/bottom_pane/chat_composer.rs:6365 *)
let base_footer_mode_tracks_empty_state_after_quit_hint_expires () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "type_chars_humanlike(&mut composer, &['d']);";
      Act "composer \
      .show_quit_shortcut_hint(key_hint::ctrl(KeyCode::Char('c')), \
      true);";
      Act "composer.footer.quit_shortcut_expires_at = Some(Instant::now() - \
      std::time::Duration::from_secs(1));";
      Check "assert_eq!(composer.footer_mode(), FooterMode::ComposerHasDraft);";
      Act "composer.set_text_content(String::new(), Vec::new(), Vec::new());";
      Check "assert_eq!(composer.footer_mode(), FooterMode::ComposerEmpty);" ]

(* src/bottom_pane/chat_composer.rs:6391 *)
let clear_for_ctrl_c_records_cleared_draft () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "for ch in \"draft text\".chars() { \
      composer.handle_key_event(KeyEvent::from(KeyCode::Char(ch))); } \
      tokio::time::advance(PasteBurst::recommended_active_flush_delay()).await;";
      Check "assert!(composer.flush_paste_burst_if_due());";
      Check "assert_eq!(composer.clear_for_ctrl_c(), Some(\"draft \
      text\".to_string()));";
      Act "composer.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "composer.flush_pending_paste_burst();";
      Check "assert!(composer.is_empty());";
      Check "assert_eq!( composer.history.navigate_up(&composer.app_event_tx), \
      Some(HistoryEntry::new(\"draft text\".to_string())) );" ]

(* src/bottom_pane/chat_composer.rs:6410 *)
let clear_for_ctrl_c_preserves_pending_paste_history_entry () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let large = \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 5);";
      Act "composer.handle_paste(large.clone());";
      Setup "let char_count = large.chars().count();";
      Setup "let placeholder = format!(\"[Pasted Content {char_count} \
      chars]\");";
      Check "assert_eq!(composer.draft.textarea.text(), placeholder);";
      Check "assert_eq!( composer.draft.pending_pastes, \
      vec![(placeholder.clone(), large.clone())] );";
      Act "composer.clear_for_ctrl_c();";
      Check "assert!(composer.is_empty());";
      Setup "let history_entry = composer .history \
      .navigate_up(&composer.app_event_tx) .expect(\"expected history \
      entry\");";
      Setup "let text_elements = vec![TextElement::new( \
      (0..placeholder.len()).into(), Some(placeholder.clone()), )];";
      Check "assert_eq!( history_entry, HistoryEntry::with_pending( \
      placeholder.clone(), text_elements, Vec::new(), \
      vec![(placeholder.clone(), large.clone())] ) );";
      Act "composer.apply_history_entry(history_entry);";
      Check "assert_eq!(composer.draft.textarea.text(), placeholder);";
      Check "assert_eq!( composer.draft.pending_pastes, \
      vec![(placeholder.clone(), large)] );";
      Check "assert_eq!( composer.draft.textarea.element_payloads(), \
      vec![placeholder] );";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Submitted { text, text_elements, } => \
      { assert_eq!(text, \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 5)); \
      assert!(text_elements.is_empty()); } _ => panic!(\"expected \
      Submitted\"), }" ]

(* src/bottom_pane/chat_composer.rs:6511 *)
let vim_mode_resets_to_insert_after_submission () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_steer_enabled( true);";
      Act "composer.set_vim_enabled( true);";
      Check "assert!(composer.draft.textarea.is_vim_enabled());";
      Check "assert_eq!(composer.vim_mode_indicator_span(), \
      Some(\"NORMAL\".magenta()));";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), \
      KeyModifiers::NONE));";
      Act "composer.set_text_content(\"h\".to_string(), Vec::new(), \
      Vec::new());";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(composer.draft.textarea.is_vim_enabled());";
      Check "assert_eq!(composer.vim_mode_indicator_span(), \
      Some(\"INSERT\".green()));";
      Check "assert!(composer.is_empty());";
      Check "match result { InputResult::Submitted { text, .. } => \
      assert_eq!(text, \"h\"), _ => panic!(\"expected Submitted\"), }" ]

(* src/bottom_pane/chat_composer.rs:6546 *)
let vim_mode_resets_to_insert_after_queued_submission () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_steer_enabled( true);";
      Act "composer.set_task_running( true);";
      Act "composer.set_vim_enabled( true);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), \
      KeyModifiers::NONE));";
      Act "composer.set_text_content(\"queued\".to_string(), Vec::new(), \
      Vec::new());";
      Setup "let (result, _) = composer.handle_submission( true);";
      Check "assert_eq!(composer.vim_mode_indicator_span(), \
      Some(\"INSERT\".green()));";
      Check "assert!(composer.is_empty());";
      Check "match result { InputResult::Queued { text, .. } => \
      assert_eq!(text, \"queued\"), _ => panic!(\"expected Queued\"), }" ]

(* src/bottom_pane/chat_composer.rs:6577 *)
let vim_mode_stays_insert_after_suppressed_submission () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_steer_enabled( true);";
      Act "composer.set_vim_enabled( true);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), \
      KeyModifiers::NONE));";
      Act "composer.set_text_content(\"/not-a-command\".to_string(), \
      Vec::new(), Vec::new());";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::None));";
      Check "assert_eq!(composer.draft.textarea.text(), \"/not-a-command\");";
      Check "assert_eq!(composer.vim_mode_indicator_span(), \
      Some(\"INSERT\".green()));" ]

(* src/bottom_pane/chat_composer.rs:6605 *)
let esc_switches_vim_insert_to_normal () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_vim_enabled( true);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), \
      KeyModifiers::NONE));";
      Act "composer.set_text_content(\"hey\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer .draft .textarea \
      .set_cursor(composer.draft.textarea.text().len());";
      Check "assert_eq!(composer.vim_mode_indicator_span(), \
      Some(\"INSERT\".green()));";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"hey\".len());";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.vim_mode_indicator_span(), \
      Some(\"NORMAL\".magenta()));";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"he\".len());" ]

(* src/bottom_pane/chat_composer.rs:6636 *)
let vim_cursor_style_tracks_draft_and_search_focus () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Setup "let area = Rect::default();";
      Setup "let default = SetCursorStyle::DefaultUserShape;";
      Check "assert_eq!(composer.cursor_style(area), default);";
      Act "composer.set_vim_enabled( true);";
      Check "assert_eq!(composer.cursor_style(area), \
      SetCursorStyle::SteadyBlock);";
      Setup "let unfocused = ComposerRenderOptions { unfocused: true, \
      ..Default::default() };";
      Check "assert_eq!(composer.cursor_style_with_options(unfocused), \
      default);";
      Act "composer.set_text_content(\"hey\".into(), Vec::new(), Vec::new());";
      Setup "let styles = [ KeyCode::Char('i'), KeyCode::Esc, \
      KeyCode::Char('/'), KeyCode::Esc, KeyCode::Char('R'), \
      KeyCode::Esc, ] .map(|key| { \
      composer.handle_key_event(key.into()); format!(\"{key:?} -> \
      {:?}\", composer.cursor_style(area)) });";
      Check "insta::assert_snapshot!(styles.join(\"\\n\"), @\" Char('i') -> \
      SteadyBar Esc -> SteadyBlock Char('/') -> DefaultUserShape Esc -> \
      SteadyBlock Char('R') -> DefaultUserShape Esc -> SteadyBlock \");";
      Act "composer.set_vim_enabled( false);";
      Check "assert_eq!(composer.cursor_style(area), default);" ]

(* src/bottom_pane/chat_composer.rs:6677 *)
let clear_for_ctrl_c_preserves_image_draft_state () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let path = PathBuf::from(\"example.png\");";
      Act "composer.attach_image(path.clone());";
      Setup "let placeholder = local_image_label_text( 1);";
      Act "composer.clear_for_ctrl_c();";
      Check "assert!(composer.is_empty());";
      Setup "let history_entry = composer .history \
      .navigate_up(&composer.app_event_tx) .expect(\"expected history \
      entry\");";
      Setup "let text_elements = vec![TextElement::new( \
      (0..placeholder.len()).into(), Some(placeholder.clone()), )];";
      Check "assert_eq!( history_entry, HistoryEntry::with_pending( \
      placeholder.clone(), text_elements, vec![path.clone()], Vec::new() \
      ) );";
      Act "composer.apply_history_entry(history_entry);";
      Check "assert_eq!(composer.draft.textarea.text(), placeholder);";
      Check "assert_eq!(composer.local_image_paths(), vec![path]);";
      Check "assert_eq!( composer.draft.textarea.element_payloads(), \
      vec![placeholder] );" ]

(* src/bottom_pane/chat_composer.rs:6723 *)
let clear_for_ctrl_c_preserves_remote_offset_image_labels () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let remote_image_url = \
      Arc::from(\"https://example.com/one.png\");";
      Act "composer.set_remote_image_urls(vec![Arc::clone(&remote_image_url)]);";
      Setup "let text = \"[Image #2] draft\".to_string();";
      Setup "let text_elements = vec![TextElement::new( (0..\"[Image \
      #2]\".len()).into(), Some(\"[Image #2]\".to_string()), )];";
      Setup "let local_image_path = PathBuf::from(\"/tmp/local-draft.png\");";
      Act "composer.set_text_content(text, text_elements, \
      vec![local_image_path.clone()]);";
      Setup "let expected_text = composer.current_text();";
      Setup "let expected_elements = composer.text_elements();";
      Check "assert_eq!(expected_text, \"[Image #2] draft\");";
      Check "assert_eq!( expected_elements[0].placeholder(&expected_text), \
      Some(\"[Image #2]\") );";
      Check "assert_eq!(composer.clear_for_ctrl_c(), \
      Some(expected_text.clone()));";
      Check "assert_eq!( composer.history.navigate_up(&composer.app_event_tx), \
      Some(HistoryEntry::with_pending_and_remote( expected_text, \
      expected_elements, vec![local_image_path], Vec::new(), \
      vec![remote_image_url], )) );" ]

(* src/bottom_pane/chat_composer.rs:6765 *)
let apply_history_entry_preserves_local_placeholders_after_remote_prefix () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let remote_image_url = \
      Arc::from(\"https://example.com/one.png\");";
      Setup "let local_image_path = PathBuf::from(\"/tmp/local-draft.png\");";
      Act "composer.apply_history_entry(HistoryEntry::with_pending_and_remote( \
      \"[Image #2] draft\".to_string(), vec![TextElement::new( \
      (0..\"[Image #2]\".len()).into(), Some(\"[Image \
      #2]\".to_string()), )], vec![local_image_path.clone()], \
      Vec::new(), ve ...";
      Setup "let restored_text = composer.current_text();";
      Check "assert_eq!(restored_text, \"[Image #2] draft\");";
      Setup "let restored_elements = composer.text_elements();";
      Check "assert_eq!(restored_elements.len(), 1);";
      Check "assert_eq!( restored_elements[0].placeholder(&restored_text), \
      Some(\"[Image #2]\") );";
      Check "assert_eq!(composer.local_image_paths(), vec![local_image_path]);";
      Check "assert_eq!(composer.remote_image_urls(), vec![remote_image_url]);" ]

(* src/bottom_pane/chat_composer.rs:6804 *)
let question_mark_only_toggles_on_first_char () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let (result, needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(result, InputResult::None);";
      Check "assert!(needs_redraw, \"toggling overlay should request \
      redraw\");";
      Check "assert!(composer.shortcut_overlay_visible());";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.footer.mode, FooterMode::ComposerEmpty);";
      Act "type_chars_humanlike(&mut composer, &['h']);";
      Check "assert_eq!(composer.draft.textarea.text(), \"h\");";
      Check "assert_eq!(composer.footer_mode(), FooterMode::ComposerHasDraft);";
      Setup "let (result, needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(result, InputResult::None);";
      Check "assert!(needs_redraw, \"typing should still mark the view \
      dirty\");";
      Setup "let _ = flush_after_paste_burst(&mut composer);";
      Check "assert_eq!(composer.draft.textarea.text(), \"h?\");";
      Check "assert_eq!(composer.footer.mode, FooterMode::ComposerEmpty);";
      Check "assert_eq!(composer.footer_mode(), FooterMode::ComposerHasDraft);" ]

(* src/bottom_pane/chat_composer.rs:6844 *)
let shift_question_mark_toggles_shortcut_overlay_when_empty () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_steer_enabled(true);";
      Setup "let (result, needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), \
      KeyModifiers::SHIFT));";
      Check "assert_eq!(result, InputResult::None);";
      Check "assert!(needs_redraw, \"toggling overlay should request \
      redraw\");";
      Check "assert!(composer.shortcut_overlay_visible());" ]

(* src/bottom_pane/chat_composer.rs:6870 *)
let question_mark_does_not_toggle_during_paste_burst () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer .draft .paste_burst \
      .begin_with_retro_grabbed(String::new(), Instant::now());";
      Check "for ch in ['h', 'i', '?', 't', 'h', 'e', 'r', 'e'] { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NONE)); } assert!(composer.is_in_paste_burst());";
      Check "assert_eq!(composer.draft.textarea.text(), \"\");";
      Setup "let _ = flush_after_paste_burst(&mut composer);";
      Check "assert_eq!(composer.draft.textarea.text(), \"hi?there\");";
      Check "assert!(!composer.shortcut_overlay_visible());" ]

(* src/bottom_pane/chat_composer.rs:6904 *)
let set_connector_mentions_refreshes_open_mention_popup () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_connectors_enabled( true);";
      Act "composer.set_text_content(\"$\".to_string(), Vec::new(), \
      Vec::new());";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));";
      Setup "let connectors = vec![AppInfo { id: \"connector_1\".to_string(), \
      name: \"Notion\".to_string(), description: Some(\"Workspace \
      docs\".to_string()), logo_url: None, logo_url_dark: None, \
      icon_assets: None, icon_dark_assets: None, distribution_chan ...";
      Act "composer.set_connector_mentions(Some(ConnectorsSnapshot { \
      connectors }));";
      Setup "let ActivePopup::Skill(popup) = &composer.popups.active else { \
      panic!(\"expected mention popup to open after connectors \
      update\"); };";
      Setup "let mention = popup .selected_mention() .expect(\"expected \
      connector mention to be selected\");";
      Check "assert_eq!(mention.insert_text, \"$notion\".to_string());";
      Check "assert_eq!(mention.path, \
      Some(\"app://connector_1\".to_string()));" ]

(* src/bottom_pane/chat_composer.rs:6948 *)
let set_connector_mentions_skips_disabled_connectors () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_connectors_enabled( true);";
      Act "composer.set_text_content(\"$\".to_string(), Vec::new(), \
      Vec::new());";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));";
      Setup "let connectors = vec![AppInfo { id: \"connector_1\".to_string(), \
      name: \"Notion\".to_string(), description: Some(\"Workspace \
      docs\".to_string()), logo_url: None, logo_url_dark: None, \
      icon_assets: None, icon_dark_assets: None, distribution_chan ...";
      Act "composer.set_connector_mentions(Some(ConnectorsSnapshot { \
      connectors }));";
      Check "assert!( matches!(composer.popups.active, ActivePopup::None), \
      \"disabled connectors should not appear in the mention popup\" );" ]

(* src/bottom_pane/chat_composer.rs:6988 *)
let set_plugin_mentions_refreshes_open_mention_popup () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content(\"$\".to_string(), Vec::new(), \
      Vec::new());";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));";
      Act "composer.set_plugin_mentions(Some(vec![PluginCapabilitySummary { \
      config_name: \"sample@test\".to_string(), display_name: \"Sample \
      Plugin\".to_string(), plugin_namespace: None, description: None, \
      has_skills: true, mcp_server_names: vec![\"samp ...";
      Setup "let ActivePopup::Skill(popup) = &composer.popups.active else { \
      panic!(\"expected mention popup to open after plugin update\"); };";
      Setup "let mention = popup .selected_mention() .expect(\"expected plugin \
      mention to be selected\");";
      Check "assert_eq!(mention.insert_text, \"$sample\".to_string());";
      Check "assert_eq!(mention.path, \
      Some(\"plugin://sample@test\".to_string()));" ]

let all_scenarios =
  [ parent_owned_thread_placeholder_snapshot ();
    composer_with_light_or_missing_palette ();
    footer_hint_row_is_separated_from_composer ();
    footer_flash_overrides_footer_hint_override ();
    footer_flash_expires_and_falls_back_to_hint_override ();
    snapshot_composer_state_with_width ();
    snapshot_composer_state ();
    footer_mode_snapshots ();
    shell_command_cursor_uses_absorbed_prefix ();
    shell_command_uses_shell_accent_style ();
    plugin_mention_foreground_color ();
    plugin_at_mentions_use_plugin_accent_style ();
    plugin_at_mentions_render_with_plugin_accent_snapshot ();
    recalled_plugin_at_mentions_keep_plugin_accent_style ();
    status_line_hyperlink_marks_pr_number_cells ();
    deleting_prefix_keeps_bang_literal_on_submission ();
    deleting_prefix_keeps_bang_editable_snapshot ();
    esc_exits_empty_shell_mode ();
    esc_keeps_shell_mode_when_paste_burst_flushes_pending_text ();
    footer_collapse_snapshots ();
    setup_collab_footer ();
    esc_hint_stays_hidden_with_draft_content ();
    empty_vim_insert_escape_enters_normal_without_esc_hint ();
    slash_opens_command_popup_in_vim_insert_mode ();
    slash_command_dispatches_after_vim_insert_slash ();
    inline_slash_command_dispatch_resets_vim_mode_to_insert ();
    bang_enters_shell_mode_in_vim_normal_mode ();
    shell_command_can_be_typed_after_vim_normal_bang ();
    base_footer_mode_tracks_empty_state_after_quit_hint_expires ();
    clear_for_ctrl_c_records_cleared_draft ();
    clear_for_ctrl_c_preserves_pending_paste_history_entry ();
    vim_mode_resets_to_insert_after_submission ();
    vim_mode_resets_to_insert_after_queued_submission ();
    vim_mode_stays_insert_after_suppressed_submission ();
    esc_switches_vim_insert_to_normal ();
    vim_cursor_style_tracks_draft_and_search_focus ();
    clear_for_ctrl_c_preserves_image_draft_state ();
    clear_for_ctrl_c_preserves_remote_offset_image_labels ();
    apply_history_entry_preserves_local_placeholders_after_remote_prefix ();
    question_mark_only_toggles_on_first_char ();
    shift_question_mark_toggles_shortcut_overlay_when_empty ();
    question_mark_does_not_toggle_during_paste_burst ();
    set_connector_mentions_refreshes_open_mention_popup ();
    set_connector_mentions_skips_disabled_connectors ();
    set_plugin_mentions_refreshes_open_mention_popup () ]

(* ---- executable semantic pins ---- *)
(* Composer shell prefix + clear-for-ctrl-c draft
   handling (chat_composer.rs footer/shell tests). *)
let composer_footer_shell_pin =
  let module C = Codex_composer in
  let c = C.create () in
  let c = { c with C.editor = Codex_textarea.of_text "!echo hi" } in
  (match C.submit c with
   | C.Result (_, C.Submitted s) -> s = "!echo hi"
   | _ -> false)
  && C.placeholder = "Ask Codex to do anything"
