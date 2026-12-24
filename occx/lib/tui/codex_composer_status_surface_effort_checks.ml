(* Composer status-surface, vim-search, warning, effort and enter checks: body transcription.
   Upstream:
   src/bottom_pane/chat_composer/status_surface_tests.rs (31),
   src/bottom_pane/chat_composer/test_support.rs (1),
   src/bottom_pane/chat_composer/vim_search_tests.rs (4),
   src/bottom_pane/chat_composer/warning_notice_tests.rs (4),
   src/bottom_pane/chat_composer_effort_tests.rs (7),
   src/bottom_pane/chat_composer_enter_tests.rs (3) at 52baeae
   (50 declarations), as ordered setup/act/check/snapshot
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

(* ---- src/bottom_pane/chat_composer/status_surface_tests.rs ---- *)

(* src/bottom_pane/chat_composer/status_surface_tests.rs:27 *)
let extension_status_line_clips_links_to_footer_layout () =
  scenario
    [ Setup "let mut composer = composer();";
      Setup "let tree: crate::ui_tree::UiTree = r#\"{ \"type\": \"row\", \
      \"props\": {\"gap\": 1}, \"children\": [ \"plain\", { \"type\": \
      \"row\", \"props\": {\"gap\": 1}, \"children\": [ \"·\", { \"type\": \
      \"link\", \"props\": { \"href\": \"https: \"PR #42\" ] } ] } ] }\"# \
      .parse() .unw ... }";
      Act "composer.set_status_line(Some(StatusLine::from(tree)));";
      Act "for separate_status_line in [false, true] { for width in [12, 40] \
      { let options = composer.resolve_render_options(ComposerRenderOptions \
      { separate_status_line, ..ComposerRenderOptions::default() }); let \
      area = Rect::new( /*x*/ 0, /*y*/ 0 ... }";
      Act "composer.set_active_agent_label(Some(\"bot\".to_string()));";
      Setup "let (output, _) = render(&composer, /*width*/ 40, /*footer*/ \
      None);";
      Check "assert!(output.contains(\"plain\"), \"{output}\");";
      Check "assert!(!output.contains(\"bot\"), \"{output}\");";
      Act "composer.set_status_line(/*status_line*/ None);";
      Setup "let agent_rows = [false, true].map(|unfocused| { let options = \
      ComposerRenderOptions { separate_status_line: true, unfocused, \
      ..Default::default() }; render_status(&composer, Rect::new(0, 0, 40, \
      8), options).1 });";
      Check "assert_eq!(agent_rows, [vec![\"bot\".to_string()], vec![]]);" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:94 *)
let render_status () =
  scenario
    [ Setup "let layout = composer.layout_with_options(area, options);";
      Setup "let status = layout.status;";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render_with_options(area, &mut buf, /*mask_char*/ None, \
      options);";
      Setup "let rows = (status.y..status.bottom()) .map(|y| { \
      (status.x..status.right()) .map(|x| buf[(x, y)].symbol()) \
      .collect::<String>() .trim() .to_owned() }) .collect();";
      Act "(buf, rows)" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:131 *)
let status_line_keeps_the_caret_anchored_while_typing () =
  scenario
    [ Setup "let mut composer = composer();";
      Setup "let options = ComposerRenderOptions { separate_status_line: \
      true, max_height: Some(5), ..Default::default() }";
      Setup "let mut rows = Vec::new();";
      Act "for key in [None, Some(KeyCode::Char('x')), \
      Some(KeyCode::Backspace)] { if let Some(key) = key { \
      composer.handle_key_event(KeyEvent::from(key)); } let height = \
      composer.desired_height_with_options(/*width*/ 48, options); let area \
      = Rect: ... }";
      Check "assert_eq!(rows, [1, 1, 1]);" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:151 *)
let extension_uses_the_full_width_after_resize () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.footer.show_warnings_key = None;";
      Setup "let tree: crate::ui_tree::UiTree = \
      r#\"{\"type\":\"row\",\"props\":{\"wrap\":\"wrap\",\"gap\":1},\"children\":[ \
      \"Ready\", \
      {\"type\":\"row\",\"props\":{\"gap\":1},\"children\":[\"PR\", \
      {\"type\":\"link\",\"props\":{\"href\":\"https: .parse() .unwrap();";
      Act "composer.set_status_line(Some(StatusLine::from(tree)));";
      Act "composer.set_collaboration_modes_enabled(/*enabled*/ true);";
      Setup "let linked_number: String = \"12345\" .chars() .map(|digit| \
      osc8_hyperlink(\"https: .collect();";
      Act "for fullscreen in [false, true] { for (width, mode, \
      expected_rows) in [ (16, None, 1), (15, None, if fullscreen { 3 } else \
      { 1 }), (16, None, 1), (27, Some(CollaborationModeIndicator::Plan), \
      1), (19, Some(CollaborationModeIndicator::Plan ... }" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:198 *)
let provider_status_and_hints_use_separate_rows () =
  scenario
    [ Setup "let mut composer = composer();";
      Setup "let tree: crate::ui_tree::UiTree = r#\"{ \"type\":\"row\", \
      \"props\":{\"wrap\":\"wrap\",\"gap\":2}, \"children\":[ \
      {\"type\":\"bold\",\"children\":[\"codex-internal\"]}, \
      {\"type\":\"text\",\"children\":[\"feat/statusline\"]}, \
      {\"type\":\"text\",\"children\":[\"Build 1042\"]}, ... }";
      Act "composer.set_status_line(Some(tree.into()));";
      Act "composer.set_collaboration_modes_enabled(/*enabled*/ true);";
      Act "composer.set_collaboration_mode_indicator(Some(CollaborationModeIndicator::Plan));";
      Setup "let options = ComposerRenderOptions { warning_count: 2, \
      ..Default::default() }";
      Setup "let frames = [22, 4].map(|height| { let area = Rect::new(0, 0, \
      84, height); let (buffer, _) = render_status(&composer, area, \
      options); let rect = \
      composer.footer.warning_notice_area.get().unwrap(); \
      assert_eq!(buffer[(rect.x, rect.y)].sym ... }";
      Snapshot "insta::assert_snapshot!(frames.join(\"\\n---\\n\"));" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:239 *)
let status_rows_respect_host_budget_and_yield_to_the_draft () =
  scenario
    [ Setup "let mut composer = composer();";
      Setup "let tree: crate::ui_tree::UiTree = \
      r#\"\"one\\ntwo\\nthree\\nfour\\nfive\"\"#.parse().unwrap();";
      Act "composer.set_status_line(Some(StatusLine::from(tree)));";
      Act "composer.set_text_content(\"a\\nb\\nc\".into(), Vec::new(), \
      Vec::new());";
      Act "composer.move_cursor_to_end();";
      Act "for separate_status_line in [false, true] { for (height, \
      fullscreen) in [ (7, \"one\\ntwo…\"), (9, \"one\\ntwo…\"), (10, \
      \"one\\ntwo\\nthre…\"), (13, \"one\\ntwo\\nthre…\"), (14, \
      \"one\\ntwo\\nthree\\nfour…\"), ] { let options = \
      ComposerRenderOptions { sep ... }";
      Act "composer.set_collaboration_modes_enabled(/*enabled*/ true);";
      Act "composer.set_collaboration_mode_indicator(Some(CollaborationModeIndicator::Plan));";
      Check "assert_eq!( render_status(&composer, Rect::new(0, 0, 48, 12), \
      Default::default()).1, [\"one…\"] );";
      Act "composer.set_collaboration_mode_indicator(/*indicator*/ None);";
      Setup "let options = ComposerRenderOptions { separate_status_line: \
      true, max_height: Some(14), ..Default::default() }";
      Setup "let area = Rect::new(0, 0, 7, 14);";
      Check "assert_eq!( render_status(&composer, area, options).1, \
      [\"one\", \"two\", \"three\", \"four…\"] );";
      Setup "let tree: crate::ui_tree::UiTree = \
      r#\"\"x\\ny\"\"#.parse().unwrap();";
      Act "composer.set_status_line(Some(StatusLine::from(tree)));";
      Check "assert_eq!(render_status(&composer, area, options).1, [\"x\", \
      \"y\"]);";
      Check "assert_eq!( composer.footer_hint_height(/*width*/ 7, \
      ComposerRenderOptions::default()), 0 );";
      Act "composer.show_footer_flash(\"Copied\".into(), \
      Duration::from_secs(/*secs*/ 3));";
      Check "assert_eq!( composer.footer_hint_height(/*width*/ 7, \
      ComposerRenderOptions::default()), 1 );" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:314 *)
let sidebar_focus_keeps_dim_extension_status_rows () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.insert_str(\"draft\");";
      Setup "let tree: crate::ui_tree::UiTree = \
      r#\"\"one\\ntwo\\nthree\\nfour\"\"#.parse().unwrap();";
      Act "composer.set_status_line(Some(tree.into()));";
      Setup "let frames = [false, true, false].map(|unfocused| { let options \
      = ComposerRenderOptions { separate_status_line: true, warning_count: \
      usize::from(unfocused), unfocused, ..Default::default() }; let height \
      = composer.desired_height_with_opt ... }";
      Snapshot "insta::assert_snapshot!(frames.join(\"\\n---\\n\"), @\" one \
      two three four --- one two three… --- one two three four \");" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:360 *)
let thumbnails_fit_after_basic_footer_rows_and_before_extra_status () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.attach_image(PathBuf::from(\"preview.png\"));";
      Act "composer.insert_str(\"draft\");";
      Setup "let tree: crate::ui_tree::UiTree = \
      r#\"\"one\\ntwo\\nthree\\nfour\"\"#.parse().unwrap();";
      Act "composer.set_status_line(Some(tree.into()));";
      Act "composer.set_collaboration_mode_indicator(Some(CollaborationModeIndicator::Plan));";
      Setup "let previews = \
      crate::transcript_image::composer::ComposerImages::for_terminal( \
      crate::pets::ImageProtocol::Kitty, /*cell_size*/ None, /*previous*/ \
      None, &crate::tui::FrameRequester::test_dummy(), ) .unwrap();";
      Setup "let mut frames = Vec::new();";
      Act "for (fullscreen, cap, expected) in [ (true, 4, (0, 0, 1)), (true, \
      5, (0, 1, 1)), (true, 6, (0, 1, 1)), (true, 8, (0, 1, 1)), (true, 9, \
      (4, 1, 1)), (true, 10, (4, 2, 1)), (false, 8, (0, 1, 1)), (false, 9, \
      (4, 1, 1)), ] { let options = Com ... }";
      Snapshot "insta::assert_snapshot!(frames.join(\"\\n\\n\"));";
      Setup "let options = ComposerRenderOptions { image_previews: \
      Some(&previews), ..Default::default() }";
      Act "composer.popups.active = \
      ActivePopup::File(FileSearchPopup::new());";
      Setup "let with_popup = composer.layout_with_options(Rect::new(0, 0, \
      32, 9), options);";
      Check "assert!(with_popup.popup.height > 0);";
      Check "assert_eq!(with_popup.thumbnails.height, 0);";
      Act "composer.popups.active = ActivePopup::None;";
      Act "composer.set_status_line(/*status_line*/ None);";
      Setup "let hints_only = composer.layout_with_options(Rect::new(0, 0, \
      32, 8), options);";
      Check "assert_eq!( ( hints_only.thumbnails.height, \
      hints_only.status.height, hints_only.footer.height ), (4, 0, 1) );";
      Act "composer.insert_str(\"\\nsecond line\");";
      Setup "let search = TranscriptFooter { text: \"Find: abc\".into(), \
      cursor_column: Some(9), focus: TranscriptFocus::Keyboard, }";
      Act "for separate_status_line in [false, true] { let options = \
      ComposerRenderOptions { separate_status_line, image_previews: \
      Some(&previews), footer: Some(&search), ..Default::default() }; let \
      area = Rect::new(0, 0, 32, 4); let layout = compo ... }" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:462 *)
let extension_status_paints_with_the_current_theme_at_the_same_width () =
  scenario
    [ Setup "use crate::render::highlight::current_syntax_theme;";
      Setup "use crate::render::highlight::set_syntax_theme;";
      Setup "use ratatui::style::Color;";
      Setup "use syntect::highlighting::Color as ThemeColor;";
      Setup "let mut composer = composer();";
      Setup "let content: crate::ui_tree::UiTree = \
      r#\"{\"type\":\"text\",\"props\":{\"color\":\"primary\"},\"children\":[\"λ\"]}\"# \
      .parse() .unwrap();";
      Act "composer.set_status_line(Some(StatusLine::from(content)));";
      Setup "let previous = current_syntax_theme();";
      Setup "let colors = [1, 2].map(|index| { let mut theme = \
      previous.clone(); theme.settings.foreground = Some(ThemeColor { r: \
      index, g: 0, b: 0, a: 0, }); set_syntax_theme(theme); let options = \
      ComposerRenderOptions::default(); let width = 24; le ... }";
      Act "set_syntax_theme(previous);";
      Check "assert_eq!(colors, [Color::Red, Color::Green]);" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:506 *)
let extension_status_keeps_its_rows_when_effort_changes () =
  scenario
    [ Setup "let mut composer = composer();";
      Setup "let tree: crate::ui_tree::UiTree = \
      r#\"\"one\\ntwo\\nthree\"\"#.parse().unwrap();";
      Act "composer.set_status_line(Some(StatusLine::from(tree)));";
      Act "composer.set_active_reasoning_effort_baseline(/*effort*/ None);";
      Act "composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::Max), /*animations_enabled*/ true, );";
      Act "for separate_status_line in [false, true] { let options = \
      ComposerRenderOptions { separate_status_line, ..Default::default() }; \
      let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 7, /*height*/ 12, ); \
      assert_eq!( render_status(&composer, a ... }" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:535 *)
let native_status_wraps_links_within_the_host_budget () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.set_collaboration_modes_enabled(/*enabled*/ true);";
      Setup "let url = \"https:";
      Setup "let mut status = HyperlinkLine::from(\"لا \");";
      Act "status.push_span( \"PR #42 build green deploy ready all unit \
      tests passed release queued\".underlined(), Some(url), );";
      Act "composer.set_status_line(Some(status.into()));";
      Setup "let mut frames = Vec::new();";
      Act "composer.footer.toggle_shortcuts_key = None;";
      Act "for (fullscreen, mode, status_height) in [ (true, None, 4), \
      (true, Some(CollaborationModeIndicator::Plan), 3), (false, None, 2), \
      (false, Some(CollaborationModeIndicator::Plan), 1), ] { \
      composer.set_collaboration_mode_indicator(mode); let ... }";
      Snapshot "insta::assert_snapshot!(frames.join(\"\\n---\\n\"));" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:588 *)
let native_wrap_tracks_agent_label_and_content_changes_at_the_same_width () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.set_status_line(Some(Line::from(\"build \
      ready\").into()));";
      Setup "let area = Rect::new(0, 0, 16, 14);";
      Act "composer.footer.toggle_shortcuts_key = None;";
      Act "for agent in [\"frontend\", \"backend\"] { \
      composer.set_active_agent_label(Some(agent.into())); assert_eq!( \
      render_status(&composer, area, Default::default()).1, [\"build ready \
      ·\", agent] ); }";
      Act "composer.set_status_line(Some(Line::from(\"tests \
      green\").into()));";
      Check "assert_eq!( render_status(&composer, area, \
      Default::default()).1, [\"tests green ·\", \"backend\"] );";
      Setup "let wide = Rect { width: 36, ..area }";
      Check "assert_eq!( render_status(&composer, wide, \
      Default::default()).1, [\"tests green · backend\"] );";
      Check "assert_eq!( render_status(&composer, area, \
      Default::default()).1, [\"tests green ·\", \"backend\"] );" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:617 *)
let native_effort_transition_restores_wrapping_after_its_final_frame () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.set_status_line(Some( Line::from(\"build ready tests \
      passed deploy queued\").into(), ));";
      Act "composer.set_active_reasoning_effort_baseline(/*effort*/ None);";
      Act "composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::Max), /*animations_enabled*/ true, );";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 14, \
      /*height*/ 20, );";
      Act "for separate_status_line in [false, true] { let options = \
      ComposerRenderOptions { separate_status_line, ..Default::default() }; \
      assert_eq!(render_status(&composer, area, options).1.len(), 1); }";
      Setup "let options = ComposerRenderOptions { separate_status_line: \
      true, ..Default::default() }";
      Setup "let status = composer.layout_with_options(area, \
      options).status;";
      Check "assert_eq!(status.height, 1);";
      Setup "let (requester, mut frames) = FrameRequester::test_channel();";
      Act "composer.set_frame_requester(requester);";
      Act "tokio::time::advance(Duration::from_secs(/*secs*/ 10)).await;";
      Act "composer.render_status_surface(status, &mut Buffer::empty(area), \
      options);";
      Act "frames.try_recv().expect(\"final paint requests a redraw\");";
      Setup "let wrapped = composer.layout_with_options(area, \
      options).status;";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render_status_surface(wrapped, &mut buf, options);";
      Check "assert!(wrapped.height > 1);";
      Check "assert!(frame(&buf).contains(\"tests\"));";
      Check "assert!(frames.try_recv().is_err());" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:665 *)
let render_with_height () =
  scenario
    [ Setup "let options = \
      composer.resolve_render_options(ComposerRenderOptions { \
      separate_status_line: true, command_popup_placement: \
      CommandPopupPlacement::Overlay, footer, \
      ..ComposerRenderOptions::default() });";
      Setup "let height = height.unwrap_or_else(|| \
      composer.desired_height_with_options(width, options));";
      Setup "let area = Rect::new(/*x*/ 0, /*y*/ 8, width, height);";
      Setup "let mut buf = Buffer::empty(Rect::new(/*x*/ 0, /*y*/ 0, width, \
      area.bottom()));";
      Act "composer.render_with_options(area, &mut buf, /*mask_char*/ None, \
      options);";
      Setup "let text = buf .content .chunks(usize::from(width)) .map(|row| \
      { row.iter() .map(ratatui::buffer::Cell::symbol) .collect::<String>() \
      .trim_end() .to_string() }) .collect::<Vec<_>>() .join(\"\\n\");";
      Act "(text, composer.cursor_pos_with_options(area, options))" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:697 *)
let passive_activity_keeps_shortcuts_only_when_the_complete_hint_fits () =
  scenario
    [ Setup "let mut composer = composer();";
      Setup "let mut line = Line::from(key_hint::key_label_spans(\"ctrl+o \
      t/f4\"));";
      Act "line.push_span(\" inspect activity\".dim());";
      Setup "let mut footer = TranscriptFooter { text: line.into(), \
      cursor_column: None, focus: TranscriptFocus::Passive, }";
      Act "for (width, expected) in [ (80, \"ctrl+o t/f4 inspect activity · \
      ? shortcuts\"), (40, \"ctrl+o t/f4 inspect activity\"), ] { let (text, \
      _) = render(&composer, width, Some(&footer)); \
      assert_eq!(text.lines().last().map(str::trim), Some(expecte ... }";
      Act "footer.focus = TranscriptFocus::Keyboard;";
      Setup "let (text, _) = render(&composer, /*width*/ 80, \
      Some(&footer));";
      Check "assert_eq!( text.lines().last().map(str::trim), Some(\"ctrl+o \
      t/f4 inspect activity\") );";
      Act "footer.focus = TranscriptFocus::Passive;";
      Act "composer.footer.toggle_shortcuts_key = None;";
      Setup "let (text, _) = render(&composer, /*width*/ 80, \
      Some(&footer));";
      Check "assert_eq!( text.lines().last().map(str::trim), Some(\"ctrl+o \
      t/f4 inspect activity\") );" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:729 *)
let paging_keeps_the_persistent_timer_on_one_row () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.set_ide_context_active(/*active*/ true);";
      Setup "let footer = TranscriptFooter { text: Line::from(vec![\"New \
      activity · \".dim(), \"enter/esc latest\".into()]).into(), \
      cursor_column: None, focus: TranscriptFocus::Passive, }";
      Setup "let width = 83;";
      Act "for seconds in [292, 293] { \
      composer.set_goal_status_indicator(Some(GoalStatusIndicator::Persistent \
      { elapsed_secs: Some(seconds), })); let (text, _) = render(&composer, \
      width, Some(&footer)); let row = text.lines().last().unwrap(); asse \
      ... }";
      Setup "let (latest, _) = render(&composer, width, /*footer*/ None);";
      Setup "let row = latest.lines().last().unwrap();";
      Check "assert!(row.ends_with(\"Persistent (4m 53s) | IDE context\"), \
      \"{row}\");";
      Check "assert_eq!(crate::width::AmbiguousWidth::Wide.measure(row), \
      row.len());" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:761 *)
let fullscreen_plan_indicator_keeps_the_cycle_hint_when_it_fits () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.set_collaboration_modes_enabled(/*enabled*/ true);";
      Act "composer.set_collaboration_mode_indicator(Some(CollaborationModeIndicator::Plan));";
      Setup "let (wide, _) = render(&composer, /*width*/ 100, /*footer*/ \
      None);";
      Check "assert!( wide.contains(\"Plan mode (⇧tab to cycle)\"), \"idle \
      fullscreen must explain how to leave Plan mode: {wide}\" );";
      Snapshot "insta::assert_snapshot!(\"fullscreen_plan_cycle_hint\", \
      wide);";
      Setup "let mut status = HyperlinkLine::from(\"project · \");";
      Act "status.push_span(\"PR #42\".underlined(), Some(\"https:";
      Act "composer.set_status_line(Some(status.into()));";
      Act "composer.set_active_agent_label(Some(\"reviewer\".to_string()));";
      Setup "let (narrow, _) = render(&composer, /*width*/ 37, /*footer*/ \
      None);";
      Check "assert!( strip_osc8(&narrow).contains(\"project · PR #42 · \
      reviewer\"), \"{narrow}\" );";
      Check "assert!( narrow.lines().last().unwrap().contains(\"Plan \
      mode\"), \"{narrow}\" );";
      Act "composer.set_active_agent_label(/*active_agent_label*/ None);";
      Act "composer.set_task_running(/*running*/ true);";
      Setup "let (running, _) = render(&composer, /*width*/ 100, /*footer*/ \
      None);";
      Check "assert!(running.contains(\"Plan mode\"), \"{running}\");";
      Check "assert!(!running.contains(\"⇧tab\"), \"{running}\");";
      Act "composer.set_task_running(/*running*/ false);";
      Setup "let footer = TranscriptFooter { text: \"Search: \
      verify\".into(), cursor_column: Some(8), focus: \
      TranscriptFocus::Keyboard, }";
      Setup "let (search, _) = render(&composer, /*width*/ 100, \
      Some(&footer));";
      Check "assert!(search.contains(\"Search: verify\"), \"{search}\");";
      Check "assert!(search.contains(\"Plan mode\"), \"{search}\");";
      Check "assert!(!search.contains(\"⇧tab\"), \"{search}\");";
      Act "composer.set_status_line(/*status_line*/ None);";
      Act "for separate_status_line in [false, true] { let options = \
      ComposerRenderOptions { separate_status_line, ..Default::default() }; \
      let width = 20; let area = Rect::new( 0, 0, width, \
      composer.desired_height_with_options(width, options), ); l ... }";
      Setup "let (empty_wide, _) = render(&composer, /*width*/ 100, \
      /*footer*/ None);";
      Check "assert!( empty_wide.contains(\"Plan mode (⇧tab to cycle)\"), \
      \"{empty_wide}\" );";
      Act "composer.set_input_enabled(/*enabled*/ false, /*placeholder*/ \
      None);";
      Setup "let (read_only, _) = render(&composer, /*width*/ 100, \
      /*footer*/ None);";
      Check "assert!( read_only.lines().last().unwrap().contains(\"Plan \
      mode\"), \"{read_only}\" );";
      Act "composer.set_input_enabled(/*enabled*/ true, /*placeholder*/ \
      None);";
      Act "composer.set_parent_owned_thread();";
      Setup "let (parent_owned, _) = render(&composer, /*width*/ 100, \
      /*footer*/ None);";
      Check "assert!( parent_owned.lines().last().unwrap().contains(\"Plan \
      mode\"), \"{parent_owned}\" );" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:849 *)
let footer_layout_in_fullscreen_and_scrollback () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.command_center_enabled = true;";
      Act "composer.set_vim_enabled(/*enabled*/ true);";
      Act "composer.set_collaboration_modes_enabled(/*enabled*/ true);";
      Act "composer.set_collaboration_mode_indicator(Some(CollaborationModeIndicator::Plan));";
      Act "composer.footer.ide_context_active = true;";
      Act "composer.set_status_line(Some(\"Build ready\".into()));";
      Setup "let mut frames = Vec::new();";
      Act "for (fullscreen, width, rows, drafting) in [ (true, 120, 2, \
      false), (true, 60, 2, false), (true, 31, 3, false), (true, 31, 3, \
      true), (true, 31, 2, true), (false, 31, 4, true), (false, 31, 1, \
      true), ] { if drafting && !composer.is_task_ru ... }";
      Snapshot "insta::assert_snapshot!(frames.join(\"\\n---\\n\"));" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:908 *)
let active_side_action_keeps_plan_expanded_on_the_other_row () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.set_collaboration_mode_indicator(Some(CollaborationModeIndicator::Plan));";
      Act "composer.set_side_conversation_active(/*active*/ true);";
      Setup "let label = \"Side from main thread · ctrl+/ to switch · ctrl+c \
      to close\";";
      Act "composer.set_side_conversation_context_label(Some(label.to_string()));";
      Setup "let options = ComposerRenderOptions { separate_status_line: \
      true, warning_count: 2, ..Default::default() }";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 63, \
      /*height*/ 6, );";
      Setup "let (buf, _) = render_status(&composer, area, options);";
      Setup "let text = frame(&buf);";
      Setup "let mut rows = text.lines().rev().map(|row| \
      row.trim_matches('|').trim());";
      Check "assert_eq!(rows.next(), Some(label));";
      Check "assert!(rows.next().unwrap().contains(\"Plan mode (⇧tab to \
      cycle)\"));" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:930 *)
let saved_side_shortcuts_follow_input_availability () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.set_side_conversation_active(/*active*/ true);";
      Setup "let saved = \"Side 1/1 from main · ctrl+/ to cycle · ctrl+c to \
      stop & leave\";";
      Act "composer.set_side_conversation_context_label(Some(saved.to_string()));";
      Act "composer.set_restricted_input_mode(Some(RestrictedInputMode::Disconnected));";
      Act "composer.set_footer_hint_override(Some(vec![(\"ctrl+c\".into(), \
      \"quit\".into())]));";
      Setup "let (text, _) = render(&composer, /*width*/ 120, /*footer*/ \
      None);";
      Check "assert!(text.contains(\"quit\"));";
      Check "assert!(text.contains(\"Side 1/1 from main\"));";
      Check "assert!(!text.contains(\"to cycle\"));";
      Check "assert!(!text.contains(\"stop & leave\"));";
      Act "composer.set_restricted_input_mode(/*mode*/ None);";
      Act "composer.set_footer_hint_override(Some(vec![(\"Connecting to \
      Cloud…\".into(), String::new())]));";
      Setup "let (text, _) = render(&composer, /*width*/ 120, /*footer*/ \
      None);";
      Check "assert!(text.contains(\"Side 1/1 from main\"));";
      Check "assert!(!text.contains(\"to cycle\"));";
      Check "assert!(!text.contains(\"stop & leave\"));";
      Act "composer.set_footer_hint_override(/*items*/ None);";
      Act "composer.set_restricted_input_mode(Some(RestrictedInputMode::UnavailableThread));";
      Setup "let (text, _) = render(&composer, /*width*/ 120, /*footer*/ \
      None);";
      Check "assert!(text.contains(saved));";
      Act "composer.set_restricted_input_mode(/*mode*/ None);";
      Act "composer.set_disable_paste_burst(/*disabled*/ false);";
      Setup "let now = std::time::Instant::now();";
      Act "composer.handle_input_basic_with_time(KeyCode::Char('x').into(), \
      now);";
      Check "assert!(composer.prepare_typing_preview(now));";
      Setup "let (text, _) = render(&composer, /*width*/ 120, /*footer*/ \
      None);";
      Check "assert!(text.contains(\"to cycle\"));";
      Check "assert!(!text.contains(\"stop & leave\"));" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:966 *)
let oversized_goal_yields_to_an_eligible_whole_hint_with_status_disabled () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.set_status_line_enabled(/*enabled*/ false);";
      Act "composer.set_context_window(Some(100), /*used_tokens*/ None);";
      Setup "let (text, _) = render(&composer, /*width*/ 18, /*footer*/ \
      None);";
      Check "assert_eq!(text.lines().last().map(str::trim), Some(\"? for \
      shortcuts\"));";
      Setup "let (text, _) = render(&composer, /*width*/ 20, /*footer*/ \
      None);";
      Check "assert_eq!( text.lines().last().map(str::trim), Some(\"100% \
      context left\") );";
      Act "composer.set_context_window_hidden(/*hidden*/ true);";
      Act "composer.set_goal_status_indicator(Some(GoalStatusIndicator::Paused));";
      Setup "let (text, _) = render(&composer, /*width*/ 18, /*footer*/ \
      None);";
      Check "assert_eq!(text.lines().last().map(str::trim), Some(\"? for \
      shortcuts\"));";
      Setup "let options = ComposerRenderOptions { separate_status_line: \
      true, ..Default::default() }";
      Check "assert_eq!(composer.footer_hint_height(/*width*/ 18, options), \
      1);";
      Act "composer.set_input_enabled(/*enabled*/ false, /*placeholder*/ \
      None);";
      Check "assert_eq!(composer.footer_hint_height(/*width*/ 18, options), \
      0);";
      Setup "let (text, _) = render(&composer, /*width*/ 80, /*footer*/ \
      None);";
      Check "assert_eq!( text.lines().last().map(str::trim), Some(\"Goal \
      paused (/goal resume)\") );" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:997 *)
let shortcut_help_stays_above_the_prompt_and_bottom_status () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), \
      KeyModifiers::NONE));";
      Act "for (width, height, extra_prompt_rows, snapshot) in [ (130, None, \
      0, Some(\"shortcut_help_above_wide\")), (40, None, 0, \
      Some(\"shortcut_help_above_narrow\")), (80, Some(24), 2, \
      Some(\"shortcut_help_above_80x24\")), (80, Some(12), 0, None), ] { ... \
      }" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:1052 *)
let shortcut_help_keeps_bottom_anchored_composer_status_and_cursor_stable () =
  scenario
    [ Setup "let (width, available_height) = (40, 12);";
      Setup "let mut composer = composer();";
      Setup "let mut geometry = Vec::new();";
      Act "for event in [ None, Some(KeyEvent::new(KeyCode::Char('?'), \
      KeyModifiers::NONE)), Some(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE)), ] { if let Some(event) = event { \
      composer.handle_key_event(event); } let options = composer.resolve_ \
      ... }";
      Check "assert_eq!(geometry, vec![geometry[0]; 3]);" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:1089 *)
let shortcut_help_keeps_input_and_close_hint_visible_when_height_is_tiny () =
  scenario
    [ Act "for status_enabled in [true, false] { let mut composer = \
      composer(); composer.set_status_line_enabled(status_enabled); \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), \
      KeyModifiers::NONE)); let options = composer.resolve_rende ... }" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:1125 *)
let shortcut_help_close_row_uses_runtime_binding_and_narrow_fallback () =
  scenario
    [ Setup "let chord = Some(key_hint::ShortcutHint::Chord { prefix: \
      key_hint::ctrl(KeyCode::Char('x')), completion: \
      key_hint::KeyBinding::new( KeyCode::F(12), KeyModifiers::CONTROL | \
      KeyModifiers::SHIFT | KeyModifiers::ALT, ), });";
      Act "for (width, binding, expected) in [ (80, chord, \"⌃x ⌃⇧⌥f12 / esc \
      close\"), (22, chord, \"esc close\"), (80, None, \"esc close\"), ] { \
      let mut composer = composer(); \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), \
      KeyModifiers::NON ... }" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:1154 *)
let status_survives_hints_feedback_and_queue () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.set_collaboration_mode_indicator(Some(CollaborationModeIndicator::Plan));";
      Setup "let mut states = Vec::new();";
      Act "states.push(render(&composer, /*width*/ 64, /*footer*/ None).0);";
      Act "composer.footer.mode = \
      FooterMode::ShortcutOverlay(Default::default());";
      Act "composer.show_footer_flash(\"Copied selection\".into(), \
      Duration::from_secs(/*secs*/ 3));";
      Act "states.push(render(&composer, /*width*/ 64, /*footer*/ None).0);";
      Act "composer.footer.flash = None;";
      Act "composer.footer.mode = FooterMode::ComposerEmpty;";
      Act "composer.set_footer_hint_override(Some(vec![(\"Ctrl+X\".into(), \
      \"waiting for chord\".into())]));";
      Act "states.push(render(&composer, /*width*/ 64, /*footer*/ None).0);";
      Act "composer.set_footer_hint_override(/*items*/ None);";
      Act "composer.set_text_content(\"Continue the task\".into(), \
      Vec::new(), Vec::new());";
      Act "composer.set_task_running(/*running*/ true);";
      Act "states.push(render(&composer, /*width*/ 64, /*footer*/ None).0);";
      Act "for popup in [ ActivePopup::File(FileSearchPopup::new()), \
      ActivePopup::Skill(SkillPopup::new(Vec::new())), ] { \
      composer.popups.active = popup; let (text, _) = render(&composer, \
      /*width*/ 64, /*footer*/ None); assert!(text.contains(\"MODEL ... }";
      Act "for state in &states { assert_eq!(state.matches(\"Plan \
      mode\").count(), 1); assert!(state.contains(\"MODEL · ~/project · \
      Context 20% used\")); }";
      Snapshot "insta::assert_snapshot!(\"persistent_status_and_messages\", \
      states.join(\"\\n---\\n\"));" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:1187 *)
let transcript_search_keeps_status_and_query_cursor () =
  scenario
    [ Setup "let composer = composer();";
      Setup "let footer = TranscriptFooter { text: vec![ Line::from(\"Find: \
      needle\"), Line::from(\"Enter next · Esc close\"), ] .into(), \
      cursor_column: Some(8), focus: TranscriptFocus::Keyboard, }";
      Setup "let options = ComposerRenderOptions { separate_status_line: \
      true, footer: Some(&footer), ..Default::default() }";
      Act "for (height, status_rows, hint_rows) in [(4, 0, 1), (5, 0, 2), \
      (6, 1, 2)] { let area = Rect::new(0, 0, 48, height); let layout = \
      composer.layout_with_options(area, options); assert_eq!( \
      (layout.status.height, layout.footer.height), (stat ... }" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:1221 *)
let input_history_search_uses_the_final_row () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.begin_history_search();";
      Setup "let (text, cursor) = render(&composer, /*width*/ 48, /*footer*/ \
      None);";
      Check "assert_eq!( cursor.map(|(_, y)| y), Some(text.lines().count() \
      as u16 - 1) );" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:1232 *)
let slash_suggestions_take_space_before_status_expands () =
  scenario
    [ Setup "let mut composer = composer();";
      Setup "let tree: crate::ui_tree::UiTree = \
      r#\"\"one\\ntwo\\nthree\\nfour\"\"#.parse().unwrap();";
      Act "composer.set_status_line(Some(tree.into()));";
      Act "for ch in ['/', 'm'] { \
      composer.handle_key_event(KeyEvent::from(KeyCode::Char(ch))); }";
      Setup "let options = ComposerRenderOptions { separate_status_line: \
      true, command_popup_placement: CommandPopupPlacement::AboveComposer, \
      ..Default::default() }";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
      /*height*/ 7, );";
      Setup "let (buf, rows) = render_status(&composer, area, options);";
      Check "assert_eq!(rows, [\"one…\"]);";
      Snapshot "insta::assert_snapshot!(frame(&buf));";
      Act "composer.set_status_line(Some(\"OK\".into()));";
      Setup "let (buf, rows) = render_status(&composer, Rect::new(0, 0, 80, \
      5), options);";
      Check "assert_eq!(rows, [\"OK\"]);";
      Check "assert!(frame(&buf).contains(\"/model\"));" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:1258 *)
let slash_popup_preserves_footer_and_selection_style () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut composer = ChatComposer::new( /*has_input_focus*/ true, \
      AppEventSender::new(tx), /*enhanced_keys_supported*/ false, \"Ask \
      Codex to do anything\".to_string(), /*disable_paste_burst*/ true, );";
      Act "composer.set_status_line_enabled(/*enabled*/ true);";
      Act "composer.set_status_line(Some(\"model · high · fast\".into()));";
      Act "for ch in ['/', 'm'] { \
      composer.handle_key_event(KeyEvent::from(KeyCode::Char(ch))); }";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Down, \
      KeyModifiers::NONE));";
      Act "for (width, clipped) in [(80, false), (32, false), (80, true)] { \
      let height = if clipped { 6 } else { composer.desired_height(width) }; \
      let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height); let mut buf = \
      Buffer::empty(area); composer.re ... }";
      Setup "let footer = TranscriptFooter { text: \"transcript \
      status\".into(), cursor_column: None, focus: TranscriptFocus::Passive, \
      }";
      Setup "let options = \
      composer.resolve_render_options(ComposerRenderOptions { footer: \
      Some(&footer), ..Default::default() });";
      Check "assert!(options.footer.is_some());";
      Setup "let width = 80;";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, width, \
      composer.desired_height_with_options(width, options), );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render_with_options(area, &mut buf, /*mask_char*/ None, \
      options);";
      Setup "let footer_text: String = (0..width) .map(|x| buf[(x, \
      area.bottom() - 1)].symbol()) .collect();";
      Check "assert!(footer_text.contains(\"transcript status\"));" ]

(* src/bottom_pane/chat_composer/status_surface_tests.rs:1326 *)
let activity_shortcut_help_follows_runtime_binding () =
  scenario
    [ Setup "let mut snapshots = Vec::new();";
      Act "for configured in [ serde_json::json!(\"f4\"), \
      serde_json::json!(\"ctrl-x t\"), serde_json::json!([]), ] { let config \
      = serde_json::from_value(serde_json::json!({ \"global\": \
      {\"focus_activity\": configured} })) .unwrap(); let keymap = crate::ke \
      ... }";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n---\\n\"));" ]

(* ---- src/bottom_pane/chat_composer/test_support.rs ---- *)

(* src/bottom_pane/chat_composer/test_support.rs:27 *)
let new_test_composer () =
  scenario
    [ Setup "let (tx, rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Act "( ChatComposer::new( /*has_input_focus*/ true, sender, \
      /*enhanced_keys_supported*/ false, \"Ask Codex to do \
      anything\".to_string(), /*disable_paste_burst*/ false, ), rx, )" ]

(* ---- src/bottom_pane/chat_composer/vim_search_tests.rs ---- *)

(* src/bottom_pane/chat_composer/vim_search_tests.rs:16 *)
let fresh_vim_draft_records_typing_after_submission () =
  scenario
    [ Act "snapshot_composer_state_with_width( \"vim_fresh_draft\", \
      /*width*/ 40, /*enhanced_keys_supported*/ false, |composer| { \
      composer.set_disable_paste_burst(/*disabled*/ true); for entry in \
      [KeyCode::Char('i'), KeyCode::Esc] { composer.set_text ... }" ]

(* src/bottom_pane/chat_composer/vim_search_tests.rs:41 *)
let backspace_cancels_empty_vim_search () =
  scenario
    [ Act "snapshot_composer_state_with_width( \"vim_search_cancelled\", \
      /*width*/ 40, /*enhanced_keys_supported*/ false, |composer| { for text \
      in [\"\", \"draft\"] { composer.set_text_content(text.into(), \
      Vec::new(), Vec::new()); composer.set_vim_enable ... }" ]

(* src/bottom_pane/chat_composer/vim_search_tests.rs:74 *)
let vim_search_query_edits_and_paste_preserve_the_draft () =
  scenario
    [ Act "snapshot_composer_state_with_width( \"vim_composer_search\", \
      /*width*/ 40, /*enhanced_keys_supported*/ false, |composer| { \
      composer.set_text_content(\"a g\\u{301}g b हि gg\".into(), Vec::new(), \
      Vec::new()); composer.set_vim_enabled(/*enabled* ... }" ]

(* src/bottom_pane/chat_composer/vim_search_tests.rs:116 *)
let empty_vim_normal_slash_opens_commands () =
  scenario
    [ Act "snapshot_composer_state_with_width( \"vim_empty_normal_slash\", \
      /*width*/ 60, /*enhanced_keys_supported*/ false, |composer| { \
      composer.set_vim_enabled(/*enabled*/ true); \
      type_chars_humanlike(composer, &['/']); assert_eq!(composer.current_t \
      ... }" ]

(* ---- src/bottom_pane/chat_composer/warning_notice_tests.rs ---- *)

(* src/bottom_pane/chat_composer/warning_notice_tests.rs:57 *)
let warning_notice_styles () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.set_text_content(\"keep this draft\".into(), Vec::new(), \
      Vec::new());";
      Setup "let styled = crate::terminal_palette::with_test_default_colors( \
      crate::terminal_probe::DefaultColors { fg: (222, 222, 222), bg: (16, \
      16, 16), }, || render(&composer, /*width*/ 80, /*count*/ 3), );";
      Snapshot "insta::assert_debug_snapshot!(\"warning_notice_styles\", \
      styled);" ]

(* src/bottom_pane/chat_composer/warning_notice_tests.rs:71 *)
let light_warning_notice_clears_inherited_dimming () =
  scenario
    [ Act "crate::terminal_palette::with_test_default_colors( \
      crate::terminal_probe::DefaultColors { fg: (30, 30, 30), bg: (255, \
      255, 255), }, || { let composer = composer(); let area = Rect::new( \
      /*x*/ 0, /*y*/ 0, /*width*/ 20, /*height*/ 1, ); le ... }" ]

(* src/bottom_pane/chat_composer/warning_notice_tests.rs:102 *)
let warning_notice_respects_shortcuts_and_interactive_hints () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.footer.show_warnings_key = \
      Some(crate::key_hint::plain(KeyCode::F(12)).into());";
      Check "assert!(text(&render(&composer, /*width*/ 64, /*count*/ \
      2)).contains(\"f12 to view\"));";
      Act "composer.footer.show_warnings_key = None;";
      Check "assert!( text(&render(&composer, /*width*/ 64, /*count*/ 2)) \
      .contains(\"⚠ 2 warnings · /warnings to view\") );";
      Setup "let interactive = TranscriptFooter { text: Line::from(\"Find: \
      needle\").into(), cursor_column: Some(6), focus: \
      TranscriptFocus::Keyboard, }";
      Setup "let options = \
      composer.resolve_render_options(ComposerRenderOptions { warning_count: \
      2, footer: Some(&interactive), ..Default::default() });";
      Check "assert!(!composer.show_warning_notice(options));";
      Setup "let passive = ComposerRenderOptions { warning_count: 2, \
      ..Default::default() }";
      Act "composer.begin_history_search();";
      Check "assert!(!composer.show_warning_notice(passive));";
      Act "composer.history_search = None;";
      Act "composer.set_footer_hint_override(Some(vec![(\"Ctrl+X\".into(), \
      \"pending chord\".into())]));";
      Check "assert!(!composer.show_warning_notice(passive));";
      Act "composer.set_footer_hint_override(/*items*/ None);";
      Check "assert!(composer.show_warning_notice(passive));";
      Act "composer.set_text_content(\"/\".into(), Vec::new(), Vec::new());";
      Act "composer.sync_popups();";
      Check "assert!(!composer.show_warning_notice(passive));" ]

(* src/bottom_pane/chat_composer/warning_notice_tests.rs:139 *)
let warnings_yield_to_queue_controls_and_complete_navigation_hints () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.set_text_content(\"queued draft\".into(), Vec::new(), \
      Vec::new());";
      Act "composer.set_task_running(/*running*/ true);";
      Check "assert_eq!( render(&composer, /*width*/ 32, /*count*/ 4), \
      render(&composer, /*width*/ 32, /*count*/ 0), );";
      Act "composer.set_task_running(/*running*/ false);";
      Setup "let footer = TranscriptFooter { text: \"esc latest\".into(), \
      cursor_column: None, focus: TranscriptFocus::Passive, }";
      Setup "let options = \
      composer.resolve_render_options(ComposerRenderOptions { footer: \
      Some(&footer), warning_count: 4, separate_status_line: true, \
      ..Default::default() });";
      Act "for width in [12, 20] { let area = Rect::new(/*x*/ 0, /*y*/ 0, \
      width, /*height*/ 1); let notice = \
      composer.warning_notice_layout(area, options); \
      assert_eq!(notice.is_some(), width > 12); if let Some((warning, _)) = \
      notice { assert!(warni ... }" ]

(* ---- src/bottom_pane/chat_composer_effort_tests.rs ---- *)

(* src/bottom_pane/chat_composer_effort_tests.rs:7 *)
let effort_composer_baseline_repeat_and_lowering_do_not_replay () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_status_line_enabled(/*enabled*/ true);";
      Act "composer.set_status_line(Some(Line::from(\"gpt-5.4 high · \
      main\").into()));";
      Check "assert!(composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::Ultra), /*animations_enabled*/ true, ));";
      Check "assert!(composer.effort_ignition.is_none());";
      Check "assert!(!composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::Ultra), /*animations_enabled*/ true, ));";
      Check "assert!(composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::Max), /*animations_enabled*/ true, ));";
      Check "assert!(composer.effort_ignition.is_some());";
      Check "assert!(composer.effort_animation_style.is_some());";
      Check "assert!(composer.effort_status_line_transition.is_some());";
      Check "assert!(composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::Ultra), /*animations_enabled*/ true, ));";
      Check "assert!(composer.effort_ignition.is_some());";
      Check "assert!(composer.effort_status_line_transition.is_some());";
      Check "assert!(composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::Medium), /*animations_enabled*/ true, ));";
      Check "assert!(composer.effort_ignition.is_none());";
      Check "assert!(composer.effort_status_line_transition.is_none());" ]

(* src/bottom_pane/chat_composer_effort_tests.rs:43 *)
let extension_content_skips_the_effort_transition_in_both_directions () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_status_line_enabled(/*enabled*/ true);";
      Act "composer.set_status_line(Some(\"native\".into()));";
      Act "composer.set_active_reasoning_effort_baseline(Some(&ReasoningEffort::High));";
      Act "composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::Max), /*animations_enabled*/ true, );";
      Check "assert!(composer.effort_status_line_transition.is_some());";
      Setup "let tree: crate::ui_tree::UiTree = \
      r#\"\"extension\"\"#.parse().unwrap();";
      Act "composer.set_status_line(Some(tree.into()));";
      Check "assert!(composer.effort_status_line_transition.is_none());";
      Act "composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::Ultra), /*animations_enabled*/ true, );";
      Act "composer.set_status_line(Some(\"native\".into()));";
      Check "assert!(composer.effort_status_line_transition.is_none());" ]

(* src/bottom_pane/chat_composer_effort_tests.rs:67 *)
let effort_transition_does_not_queue_a_missing_outgoing_status_line () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_status_line_enabled(/*enabled*/ true);";
      Act "composer.set_status_line(/*status_line*/ None);";
      Act "composer.set_task_running(/*running*/ true);";
      Act "composer.set_text_content(\"queued draft\".to_string(), \
      Vec::new(), Vec::new());";
      Act "composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::High), /*animations_enabled*/ true, );";
      Check "assert!(composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::Ultra), /*animations_enabled*/ true, ));";
      Check "assert!(composer.effort_ignition.is_some());";
      Check "assert!(composer.effort_status_line_transition.is_none());" ]

(* src/bottom_pane/chat_composer_effort_tests.rs:87 *)
let effort_composer_restored_baseline_and_reduced_motion_do_not_start () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_status_line_enabled(/*enabled*/ true);";
      Act "composer.set_status_line(Some(Line::from(\"gpt-5.4 high · \
      main\").into()));";
      Act "composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::High), /*animations_enabled*/ false, );";
      Check "assert!(composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::Ultra), /*animations_enabled*/ false, ));";
      Check "assert_eq!(composer.effort_tier, Some(EffortTier::Ultra));";
      Check "assert!(composer.effort_ignition.is_none());";
      Check "assert_eq!(composer.effort_animation_style, None);";
      Check "assert!(composer.effort_status_line_transition.is_none());";
      Check "assert!(composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::Max), /*animations_enabled*/ true, ));";
      Check "assert!(composer.effort_ignition.is_some());";
      Check "assert!(composer.effort_status_line_transition.is_some());";
      Act "composer.set_active_reasoning_effort_baseline(Some(&ReasoningEffort::Max));";
      Check "assert_eq!(composer.effort_tier, Some(EffortTier::Max));";
      Check "assert!(composer.effort_ignition.is_none());";
      Check "assert!(composer.effort_status_line_transition.is_none());";
      Check "assert!(!composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::Max), /*animations_enabled*/ true, ));";
      Check "assert!(composer.effort_ignition.is_none());";
      Check "assert!(composer.effort_status_line_transition.is_none());" ]

(* src/bottom_pane/chat_composer_effort_tests.rs:123 *)
let effort_transition_never_replaces_a_footer_flash () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_status_line_enabled(/*enabled*/ true);";
      Act "composer.set_status_line(Some(Line::from(\"gpt-5.4 high · \
      main\").into()));";
      Act "composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::High), /*animations_enabled*/ true, );";
      Act "composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::Ultra), /*animations_enabled*/ true, );";
      Act "composer.set_status_line(Some(Line::from(\"gpt-5.4 ultra · \
      main\").into()));";
      Act "composer .footer .show_flash(Line::from(\"saved\"), \
      Duration::from_secs(/*secs*/ 1));";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 60, \
      /*height*/ 6, );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render(area, &mut buf);";
      Setup "let footer = (0..area.width) .map(|column| buf[(column, \
      area.bottom() - 1)].symbol()) .collect::<String>();";
      Check "assert!(footer.contains(\"saved\"));";
      Check "assert!(!footer.contains(\"U L T R A\"));" ]

(* src/bottom_pane/chat_composer_effort_tests.rs:154 *)
let effort_transition_keeps_the_full_footer_row () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_status_line_enabled(/*enabled*/ true);";
      Act "composer.set_collaboration_modes_enabled(/*enabled*/ true);";
      Act "composer.set_collaboration_mode_indicator(Some(CollaborationModeIndicator::Plan));";
      Act "composer.set_status_line(Some(Line::from(\"gpt-5.4 high · \
      feature-branch\").into()));";
      Act "composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::High), /*animations_enabled*/ true, );";
      Act "composer.set_active_reasoning_effort( \
      Some(&ReasoningEffort::Ultra), /*animations_enabled*/ true, );";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 36, \
      /*height*/ 6, );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render(area, &mut buf);";
      Setup "let rows = [area.bottom() - 2, area.bottom() - 1].map(|y| { \
      (0..area.width) .map(|column| buf[(column, y)].symbol()) \
      .collect::<String>() .trim_end() .to_owned() });";
      Snapshot "insta::assert_snapshot!( \
      \"effort_transition_keeps_the_full_footer_row\", rows.join(\"\\n\") \
      );" ]

(* src/bottom_pane/chat_composer_effort_tests.rs:188 *)
let ultra_accent_upgrades_prompt_glyph () =
  scenario
    [ Act "snapshot_composer_state_with_width( \
      \"ultra_accent_upgrades_prompt_glyph\", /*width*/ 60, \
      /*enhanced_keys_supported*/ false, |composer| { \
      composer.set_active_reasoning_effort( Some(&ReasoningEffort::Ultra), \
      /*animations_enabled*/ true, ); ... }" ]

(* ---- src/bottom_pane/chat_composer_enter_tests.rs ---- *)

(* src/bottom_pane/chat_composer_enter_tests.rs:16 *)
let enter_expires_paste_state_without_a_ui_tick () =
  scenario
    [ Act "for vim_enabled in [false, true] { for parent_owned in [false, \
      true] { for text in [\"x\", \"hi\"] { let (mut composer, _rx) = \
      new_test_composer(); composer.set_vim_enabled(vim_enabled); \
      composer.draft.textarea.enter_vim_insert_mode(); if pa ... }" ]

(* src/bottom_pane/chat_composer_enter_tests.rs:59 *)
let slow_first_draw_keeps_a_queued_paste_newline_and_later_enter_submits () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Setup "let start = Instant::now();";
      Act "composer.handle_input_basic_with_time(KeyCode::Char('x').into(), \
      start);";
      Check "assert!(composer.prepare_typing_preview(start));";
      Setup "let painted = start + Duration::from_millis(20);";
      Act "composer.finish_typing_preview(painted);";
      Check "assert!(!composer.prepare_typing_preview(painted));";
      Check "assert_eq!( \
      composer.handle_submission_with_time(/*should_queue*/ false, painted), \
      (InputResult::None, true) );";
      Act "composer.handle_input_basic_with_time(KeyCode::Char('y').into(), \
      painted);";
      Check "assert_eq!( composer.handle_submission_with_time( \
      /*should_queue*/ false, painted + Duration::from_secs(1) ), ( \
      InputResult::Submitted { text: \"x\\ny\".to_string(), text_elements: \
      Vec::new() }, true ) );" ]

(* src/bottom_pane/chat_composer_enter_tests.rs:88 *)
let plain_enter_submits_expired_vim_insert_input () =
  scenario
    [ Act "snapshot_composer_state_with_width( \
      \"vim_enter_after_expired_paste\", /*width*/ 60, \
      /*enhanced_keys_supported*/ true, |composer| { \
      composer.set_vim_enabled(/*enabled*/ true); \
      composer.draft.textarea.enter_vim_insert_mode(); let typed_at = ... }" ]

let all_scenarios =
  [ extension_status_line_clips_links_to_footer_layout ();
    render_status ();
    status_line_keeps_the_caret_anchored_while_typing ();
    extension_uses_the_full_width_after_resize ();
    provider_status_and_hints_use_separate_rows ();
    status_rows_respect_host_budget_and_yield_to_the_draft ();
    sidebar_focus_keeps_dim_extension_status_rows ();
    thumbnails_fit_after_basic_footer_rows_and_before_extra_status ();
    extension_status_paints_with_the_current_theme_at_the_same_width ();
    extension_status_keeps_its_rows_when_effort_changes ();
    native_status_wraps_links_within_the_host_budget ();
    native_wrap_tracks_agent_label_and_content_changes_at_the_same_width ();
    native_effort_transition_restores_wrapping_after_its_final_frame ();
    render_with_height ();
    passive_activity_keeps_shortcuts_only_when_the_complete_hint_fits ();
    paging_keeps_the_persistent_timer_on_one_row ();
    fullscreen_plan_indicator_keeps_the_cycle_hint_when_it_fits ();
    footer_layout_in_fullscreen_and_scrollback ();
    active_side_action_keeps_plan_expanded_on_the_other_row ();
    saved_side_shortcuts_follow_input_availability ();
    oversized_goal_yields_to_an_eligible_whole_hint_with_status_disabled ();
    shortcut_help_stays_above_the_prompt_and_bottom_status ();
    shortcut_help_keeps_bottom_anchored_composer_status_and_cursor_stable ();
    shortcut_help_keeps_input_and_close_hint_visible_when_height_is_tiny ();
    shortcut_help_close_row_uses_runtime_binding_and_narrow_fallback ();
    status_survives_hints_feedback_and_queue ();
    transcript_search_keeps_status_and_query_cursor ();
    input_history_search_uses_the_final_row ();
    slash_suggestions_take_space_before_status_expands ();
    slash_popup_preserves_footer_and_selection_style ();
    activity_shortcut_help_follows_runtime_binding ();
    new_test_composer ();
    fresh_vim_draft_records_typing_after_submission ();
    backspace_cancels_empty_vim_search ();
    vim_search_query_edits_and_paste_preserve_the_draft ();
    empty_vim_normal_slash_opens_commands ();
    warning_notice_styles ();
    light_warning_notice_clears_inherited_dimming ();
    warning_notice_respects_shortcuts_and_interactive_hints ();
    warnings_yield_to_queue_controls_and_complete_navigation_hints ();
    effort_composer_baseline_repeat_and_lowering_do_not_replay ();
    extension_content_skips_the_effort_transition_in_both_directions ();
    effort_transition_does_not_queue_a_missing_outgoing_status_line ();
    effort_composer_restored_baseline_and_reduced_motion_do_not_start ();
    effort_transition_never_replaces_a_footer_flash ();
    effort_transition_keeps_the_full_footer_row ();
    ultra_accent_upgrades_prompt_glyph ();
    enter_expires_paste_state_without_a_ui_tick ();
    slow_first_draw_keeps_a_queued_paste_newline_and_later_enter_submits ();
    plain_enter_submits_expired_vim_insert_input () ]

(* ---- executable semantic pins ---- *)
let status_surface_pin =
  List.length all_scenarios = 50
  && Codex_composer.max_popup_rows = 8
