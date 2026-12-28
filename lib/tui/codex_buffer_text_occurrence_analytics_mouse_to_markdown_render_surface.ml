(* Buffer-text occurrence semantics surface: first
   embodied chunk of a new census opened round
   eighty-one, after the widget-layout occurrence
   census closed round eighty; kept as its own
   sequence and not spliced onto the closed
   inline-test, attribute, key-code, AppEvent,
   render-style or widget-layout curves.  This is the
   ratatui buffer / text / geometry surface the
   widget-layout census explicitly excluded (it
   counted only Line/Paragraph/Layout/Constraint/
   Rect/Block/Alignment heads): every textual
   occurrence matching regex
   (?<![A-Za-z0-9_])(Text|Buffer|Frame|Borders|
   Direction|Margin|Position|Size)::([A-Za-z_]+)
   in .rs files under upstream codex-rs/tui
   (src + tests) at 52baeae, ordered by path
   components, then line, then column.
   Denominator 1,404 occurrences in 258 files across
   29 kind::head pairs (Buffer 686, Size 430,
   Text 116, Position 110, Direction 43, Frame 8,
   Margin 7, Borders 4).  Exclusions, by definition:
   Style/Span/Modifier/Color heads (closed
   render-style sequence), Line/Paragraph/Layout/
   Constraint/Rect/Block/Alignment heads (closed
   widget-layout sequence), KeyCode heads (closed
   key-code sequence), AppEvent heads (closed
   AppEvent sequence), method-chain construction
   without a named head, and values built without a
   named Text/Buffer/Frame/Borders/Direction/Margin/
   Position/Size head; textual matches inside
   comments or strings, qualified paths such as
   ratatui::text::Text::from, and same-named local
   types (Direction::Older/Newer, Position::Reading/
   Latest, Frame::Card/Text) count as occurrences
   because the caliber is textual.
   This chunk embodies occurrences 1..700
   (src/analytics/mouse.rs:23 Position::new ..
   src/markdown_render.rs:1817 Direction::Rtl;
   Buffer 369, Size 233, Text 59, Position 18,
   Direction 9, Margin 7, Borders 3, Frame 2; most
   frequent Buffer::empty 366, Size::new 232,
   Text::from 59) across 182 files, each entry
   carrying source, line, kind, head and trimmed
   source line, with the head ledger in
   codex_buffer_text_occurrence_census_registry.
   Embodied 700, residual 704 of 1,404; next
   occurrence src/markdown_render_tests.rs:146
   Text::default.
   No cross-track sums; this ledger counts buffer/
   text branch occurrences only and says nothing
   about correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/analytics/mouse.rs", 23, "Position", "new", "let point = Position::new(event.column, event.row);");
  ("src/analytics/plot.rs", 125, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(");
  ("src/analytics/styles_tests.rs", 57, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/analytics/styles_tests.rs", 161, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/analytics_tests.rs", 84, "Buffer", "empty", "view.render(empty, &mut ratatui::buffer::Buffer::empty(empty));");
  ("src/app/agent_center/render.rs", 71, "Margin", "new", ".inner(Margin::new(/*horizontal*/ 2, /*vertical*/ 0));");
  ("src/app/agent_center/render.rs", 153, "Margin", "new", "|area: Rect| area.inner(Margin::new(/*horizontal*/ 2, /*vertical*/ 0));");
  ("src/app/agent_center_tests.rs", 28, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/app/agent_center_tests.rs", 192, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/app/agent_center_tests.rs", 557, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/app/agent_center_tests.rs", 780, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/app/agent_center_tests.rs", 1379, "Position", "new", "view.click_row(ratatui::layout::Position::new(");
  ("src/app/agent_center_tests.rs", 1600, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/app/agent_center_tests.rs", 1851, "Position", "new", "view.click_row(ratatui::layout::Position::new(/*x*/ 6, retry));");
  ("src/app/agent_center_tests.rs", 1872, "Size", "new", "let wide = Size::new(/*width*/ 90, /*height*/ 14);");
  ("src/app/agent_center_tests.rs", 1921, "Size", "new", "let narrow = Size::new(50, 14);");
  ("src/app/agent_center_tests.rs", 2076, "Size", "new", "let three_panes = Size::new(185, 18);");
  ("src/app/agents_overview_action_progress_tests.rs", 88, "Size", "new", "tui::TuiEvent::Resize(ratatui::layout::Size::new(66, 20)),");
  ("src/app/agents_overview_action_progress_tests.rs", 117, "Size", "new", "ratatui::layout::Size::new(66, 20)");
  ("src/app/agents_overview_discovery_tests.rs", 892, "Size", "new", "let size = Size::new(/*width*/ 115, /*height*/ 12);");
  ("src/app/agents_overview_discovery_tests.rs", 959, "Size", "new", "let size = Size::new(/*width*/ 115, /*height*/ 12);");
  ("src/app/agents_overview_tests.rs", 2163, "Buffer", "empty", "let mut buffer = ratatui::buffer::Buffer::empty(area);");
  ("src/app/agents_overview_tests.rs", 2704, "Size", "new", "let screen_size = Size::new(/*width*/ 200, /*height*/ 24);");
  ("src/app/agents_overview_tests.rs", 2926, "Size", "new", "let mut tui = crate::tui::test_support::make_test_tui_with_size(Size::new(");
  ("src/app/agents_overview_tests.rs", 3003, "Size", "new", "app.render_chat_widget_frame(&mut tui, Size::new(/*width*/ 100, /*height*/ 24))?;");
  ("src/app/agents_overview_tests.rs", 3023, "Size", "new", "app.render_chat_widget_frame(&mut tui, Size::new(/*width*/ 100, /*height*/ 24))?;");
  ("src/app/agents_overview_tests.rs", 3042, "Size", "new", "app.render_chat_widget_frame(&mut tui, Size::new(/*width*/ 100, /*height*/ 24))?;");
  ("src/app/agents_overview_tests.rs", 3072, "Size", "new", "let size = Size::new(/*width*/ 100, /*height*/ 24);");
  ("src/app/agents_overview_tests.rs", 3093, "Size", "new", "let size = Size::new(width, /*height*/ 24);");
  ("src/app/agents_overview_tests.rs", 3173, "Size", "new", "let wide = Size::new(/*width*/ 100, /*height*/ 24);");
  ("src/app/agents_overview_tests.rs", 3724, "Buffer", "empty", "let mut buffer = ratatui::buffer::Buffer::empty(area);");
  ("src/app/composer_hints_tests.rs", 84, "Size", "new", "let size = Size::new(width, height);");
  ("src/app/composer_hints_tests.rs", 190, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 24))?;");
  ("src/app/composer_hints_tests.rs", 195, "Buffer", "empty", "let mut before = ratatui::buffer::Buffer::empty(area);");
  ("src/app/composer_hints_tests.rs", 212, "Buffer", "empty", "let mut after = ratatui::buffer::Buffer::empty(area);");
  ("src/app/composer_hints_tests.rs", 223, "Size", "new", "tui.screen_size_for_event(&TuiEvent::Resize(Size::new(");
  ("src/app/dots/automation_tests.rs", 176, "Buffer", "empty", "app.render_transcript(area, &mut ratatui::buffer::Buffer::empty(area));");
  ("src/app/dots/automation_tests.rs", 213, "Buffer", "empty", "let mut screen = ratatui::buffer::Buffer::empty(area);");
  ("src/app/dots/automation_tests.rs", 329, "Buffer", "empty", "app.render_transcript(area, &mut ratatui::buffer::Buffer::empty(area));");
  ("src/app/dots/images_tests.rs", 34, "Buffer", "empty", "&mut ratatui::buffer::Buffer::empty(area),");
  ("src/app/dots/reader_tests.rs", 535, "Size", "new", "let mut tui = crate::tui::test_support::make_test_tui_with_size(ratatui::layout::Size::new(");
  ("src/app/dots/reader_tests.rs", 648, "Size", "new", "let mut short = crate::tui::test_support::make_test_tui_with_size(ratatui::layout::Size::new(");
  ("src/app/dots/reader_tests.rs", 771, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/dots/reader_tests.rs", 811, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/dots/reader_tests.rs", 819, "Buffer", "empty", "let mut buffer = Buffer::empty(narrow);");
  ("src/app/dots/reader_tests.rs", 826, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/dots/reader_tests.rs", 1110, "Frame", "Text", "let Frame::Text(text) = frame else { continue };");
  ("src/app/dots/reader_tests.rs", 1126, "Frame", "Text", ".send(Frame::Text(");
  ("src/app/dots/reader_tests.rs", 1327, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/dots/reader_tests.rs", 1411, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/dots/reader_tests.rs", 1594, "Buffer", "empty", "let mut buffer = Buffer::empty(Rect::new(0, 0, 64, 8));");
  ("src/app/dots/reader_tests.rs", 1735, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/dots/reader_tests.rs", 2563, "Buffer", "empty", "app.render_transcript(area, &mut ratatui::buffer::Buffer::empty(area));");
  ("src/app/dots/reader_tests.rs", 3124, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/dots/reader_tests.rs", 3146, "Size", "new", "ratatui::layout::Size::new(/*width*/ 60, /*height*/ 12),");
  ("src/app/dots/reply_tests.rs", 18, "Size", "new", "let mut tui = crate::tui::test_support::make_test_tui_with_size(ratatui::layout::Size::new(");
  ("src/app/dots/reply_tests.rs", 458, "Size", "new", "ratatui::layout::Size::new(width, height),");
  ("src/app/dots/reply_tests.rs", 567, "Buffer", "empty", "let mut feedback = ratatui::buffer::Buffer::empty(area);");
  ("src/app/dots/reply_tests.rs", 601, "Size", "new", "let short = ratatui::layout::Size::new(/*width*/ 80, /*height*/ 9);");
  ("src/app/dots/reply_tests.rs", 643, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), cells);");
  ("src/app/dots/reply_tests.rs", 653, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/app/empty_state_animation_tests.rs", 43, "Size", "new", "let size = Size::new(/*width*/ 120, /*height*/ 44);");
  ("src/app/empty_state_animation_tests.rs", 95, "Size", "new", "let size = Size::new(/*width*/ 120, /*height*/ 64);");
  ("src/app/empty_state_animation_tests.rs", 182, "Size", "new", "let size = Size::new(/*width*/ 120, /*height*/ 44);");
  ("src/app/empty_state_animation_tests.rs", 217, "Size", "new", "let short = Size::new(/*width*/ 120, /*height*/ 12);");
  ("src/app/empty_state_animation_tests.rs", 253, "Size", "new", "let size = Size::new(/*width*/ 120, /*height*/ 44);");
  ("src/app/empty_state_animation_tests.rs", 279, "Size", "new", "let short = Size::new(/*width*/ 120, /*height*/ 8);");
  ("src/app/empty_state_animation_tests.rs", 298, "Size", "new", "let size = Size::new(/*width*/ 120, /*height*/ 44);");
  ("src/app/history_pagination_tests.rs", 98, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), cells);");
  ("src/app/input_ownership_tests.rs", 28, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 24))?;");
  ("src/app/link_hover.rs", 75, "Position", "new", "let point = Position::new(mouse.column, mouse.row);");
  ("src/app/link_hover.rs", 129, "Position", "new", "let point = Position::new(mouse.column, mouse.row);");
  ("src/app/link_hover.rs", 186, "Position", "BeforeHost", "let host = &url[url::Position::BeforeHost..url::Position::BeforePath];");
  ("src/app/link_hover.rs", 186, "Position", "BeforePath", "let host = &url[url::Position::BeforeHost..url::Position::BeforePath];");
  ("src/app/link_hover.rs", 191, "Position", "BeforeHost", "format!(\"{}://{}\", url.scheme(), &url[url::Position::BeforeHost..])");
  ("src/app/model_welcome_tests.rs", 22, "Size", "new", "let screen = Rect::from(Size::new(/*width*/ 84, /*height*/ 31));");
  ("src/app/model_welcome_tests.rs", 25, "Buffer", "empty", "let mut previous = Buffer::empty(screen);");
  ("src/app/model_welcome_tests.rs", 34, "Buffer", "empty", "let mut frame = Buffer::empty(screen);");
  ("src/app/model_welcome_tests.rs", 82, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/model_welcome_tests.rs", 155, "Size", "new", "let size = Size::new(width, tui.terminal.size()?.height);");
  ("src/app/model_welcome_tests.rs", 181, "Size", "new", "let mut tui = tui::test_support::make_test_tui_with_size(Size::new(width, /*height*/ 38))?;");
  ("src/app/model_welcome_tests.rs", 679, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 38);");
  ("src/app/native_history_tests.rs", 51, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/app/native_history_tests.rs", 234, "Size", "new", "ratatui::layout::Size::new(/*width*/ 80, /*height*/ 24).into(),");
  ("src/app/owned_transcript.rs", 653, "Margin", "new", "let mut body = sidebar.inner(ratatui::layout::Margin::new(1, 1));");
  ("src/app/owned_transcript.rs", 671, "Text", "from", "ratatui::text::Text::from(Line::from(vec![");
  ("src/app/owned_transcript.rs", 678, "Text", "from", "let mut text = ratatui::text::Text::from(message.clone());");
  ("src/app/owned_transcript_browsing_tests.rs", 34, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 16))?;");
  ("src/app/owned_transcript_browsing_tests.rs", 107, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 16))?;");
  ("src/app/owned_transcript_browsing_tests.rs", 112, "Buffer", "empty", "let mut before = Buffer::empty(area);");
  ("src/app/owned_transcript_browsing_tests.rs", 140, "Buffer", "empty", "let mut selected = Buffer::empty(area);");
  ("src/app/owned_transcript_browsing_tests.rs", 145, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 40, /*height*/ 12))?;");
  ("src/app/owned_transcript_browsing_tests.rs", 148, "Buffer", "empty", "let mut after = Buffer::empty(area);");
  ("src/app/owned_transcript_browsing_tests.rs", 175, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 16))?;");
  ("src/app/owned_transcript_browsing_tests.rs", 190, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 16))?;");
  ("src/app/owned_transcript_browsing_tests.rs", 237, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 12))?;");
  ("src/app/owned_transcript_browsing_tests.rs", 259, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/owned_transcript_browsing_tests.rs", 276, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/owned_transcript_browsing_tests.rs", 571, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 16);");
  ("src/app/owned_transcript_follow_tests.rs", 47, "Size", "new", "let size = Size::new(width, /*height*/ 12);");
  ("src/app/owned_transcript_follow_tests.rs", 96, "Size", "new", "let resized = Size::new(width, height);");
  ("src/app/owned_transcript_follow_tests.rs", 182, "Size", "new", "let size = Size::new(width, height);");
  ("src/app/owned_transcript_follow_tests.rs", 201, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 16);");
  ("src/app/owned_transcript_input_tests.rs", 36, "Size", "new", "app.render_owned_transcript(tui, Size::new(/*width*/ 80, /*height*/ 12))?;");
  ("src/app/owned_transcript_input_tests.rs", 103, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 12))?;");
  ("src/app/owned_transcript_input_tests.rs", 142, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 16);");
  ("src/app/owned_transcript_input_tests.rs", 207, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 12))?;");
  ("src/app/owned_transcript_input_tests.rs", 523, "Size", "new", "let size = Size::new(width, /*height*/ 12);");
  ("src/app/owned_transcript_input_tests.rs", 618, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 12);");
  ("src/app/owned_transcript_input_tests.rs", 659, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 12);");
  ("src/app/owned_transcript_input_tests.rs", 751, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 12);");
  ("src/app/owned_transcript_input_tests.rs", 806, "Size", "new", "let large = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/app/owned_transcript_input_tests.rs", 1040, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 12);");
  ("src/app/owned_transcript_tests.rs", 265, "Buffer", "empty", "let mut before = Buffer::empty(area);");
  ("src/app/owned_transcript_tests.rs", 281, "Buffer", "empty", "let mut after = Buffer::empty(area);");
  ("src/app/owned_transcript_tests.rs", 307, "Size", "new", "let size = Size::new(width, /*height*/ 12);");
  ("src/app/owned_transcript_tests.rs", 383, "Size", "new", "let size = Size::new(width, height);");
  ("src/app/owned_transcript_tests.rs", 429, "Size", "new", "let size = Size::new(/*width*/ 60, /*height*/ 24);");
  ("src/app/owned_transcript_tests.rs", 483, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/app/owned_transcript_tests.rs", 540, "Size", "new", "let size = Size::new(width, height);");
  ("src/app/owned_transcript_tests.rs", 577, "Buffer", "empty", "Buffer::empty(gap).content(),");
  ("src/app/owned_transcript_tests.rs", 628, "Size", "new", "let size = Size::new(/*width*/ 40, /*height*/ 12);");
  ("src/app/owned_transcript_tests.rs", 701, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 24))?;");
  ("src/app/owned_transcript_tests.rs", 737, "Size", "new", "let outer = Size::new(/*width*/ 36, /*height*/ 18);");
  ("src/app/owned_transcript_tests.rs", 932, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/app/owned_transcript_tests.rs", 976, "Size", "new", "app.render_chat_widget_frame(&mut tui, Size::new(/*width*/ 28, size.height))?;");
  ("src/app/owned_transcript_tests.rs", 1128, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 12);");
  ("src/app/owned_transcript_tests.rs", 1190, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 24))?;");
  ("src/app/owned_transcript_tests.rs", 1198, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 24))?;");
  ("src/app/owned_transcript_tests.rs", 1302, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 24))?;");
  ("src/app/owned_transcript_tests.rs", 1321, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 24))?;");
  ("src/app/owned_transcript_tests.rs", 1534, "Size", "new", ".set_screen_size_for_test(Size::new(size.width, size.height - 4));");
  ("src/app/owned_transcript_tests.rs", 1746, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 24))?;");
  ("src/app/owned_transcript_tests.rs", 1896, "Size", "new", "let size = Size::new(width, height);");
  ("src/app/owned_transcript_tests.rs", 2012, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 16);");
  ("src/app/owned_transcript_tests.rs", 2085, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 24))?;");
  ("src/app/owned_transcript_tests.rs", 2093, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(80, 24))?;");
  ("src/app/owned_transcript_tests.rs", 2179, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/app/owned_transcript_tests.rs", 2443, "Size", "new", ".resize(Size::new(backend_size.width, backend_size.height + 13))?;");
  ("src/app/owned_transcript_tests.rs", 2471, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/app/owned_transcript_tests.rs", 2500, "Size", "new", "let size = Size::new(/*width*/ 60, /*height*/ 24);");
  ("src/app/owned_transcript_tests.rs", 2574, "Size", "new", "let small = Size::new(/*width*/ 40, /*height*/ 10);");
  ("src/app/owned_transcript_tests.rs", 2620, "Size", "new", "let narrow = Size::new(/*width*/ 20, /*height*/ 24);");
  ("src/app/owned_transcript_tests.rs", 2665, "Size", "new", "let wide = Size::new(/*width*/ 60, /*height*/ 24);");
  ("src/app/owned_transcript_tests.rs", 2704, "Size", "new", "app.render_chat_widget_frame(&mut tui, Size::new(wide.width, height))?;");
  ("src/app/owned_transcript_tests.rs", 2720, "Size", "new", "let size = Size::new(/*width*/ 60, /*height*/ 12);");
  ("src/app/owned_transcript_tests.rs", 2821, "Position", "new", "Some(ratatui::layout::Position::new(");
  ("src/app/owned_transcript_tests.rs", 2917, "Size", "new", "let size = Size::new(/*width*/ 54, /*height*/ 12);");
  ("src/app/provider/editor_tests.rs", 55, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/app/recap_tests.rs", 946, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/resize_reflow_tests.rs", 29, "Size", "new", "let screen_size = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/app/resize_reflow_tests.rs", 56, "Size", "new", "let screen_size = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/app/resize_reflow_tests.rs", 108, "Size", "new", "app.update_visible_history_rows(Size::new(/*width*/ 80, /*height*/ 24));");
  ("src/app/resize_reflow_tests.rs", 110, "Size", "new", "app.update_visible_history_rows(Size::new(/*width*/ 80, /*height*/ 48));");
  ("src/app/resize_reflow_tests.rs", 139, "Size", "new", "app.update_visible_history_rows(Size::new(/*width*/ 80, /*height*/ 24));");
  ("src/app/sidebar_agent_status_tests.rs", 147, "Size", "new", "let screen = side_frame(&mut app, &mut tui, ratatui::layout::Size::new(width, 25))?;");
  ("src/app/sidebar_agent_status_tests.rs", 174, "Size", "new", "side_frame(&mut app, &mut tui, ratatui::layout::Size::new(120, 25))?;");
  ("src/app/sidebar_agent_status_tests.rs", 342, "Size", "new", "let size = Size::new(/*width*/ 210, /*height*/ 24);");
  ("src/app/sidebar_agent_status_tests.rs", 516, "Size", "new", "let mut tui = crate::tui::test_support::make_test_tui_with_size(Size::new(");
  ("src/app/sidebar_agent_status_tests.rs", 569, "Size", "new", "let size = Size::new(/*width*/ 210, /*height*/ 24);");
  ("src/app/sidebar_agent_status_tests.rs", 673, "Size", "new", "let screen = side_frame(&mut app, &mut tui, Size::new(140, 20))?;");
  ("src/app/sidebar_agent_status_tests.rs", 717, "Size", "new", "let screen = side_frame(&mut app, &mut tui, Size::new(180, 20))?;");
  ("src/app/sidebar_agent_status_tests.rs", 740, "Size", "new", "let screen = side_frame(&mut app, &mut tui, Size::new(/*width*/ 180, /*height*/ 8))?;");
  ("src/app/sidebar_agent_status_tests.rs", 760, "Size", "new", "side_frame(&mut app, &mut tui, Size::new(/*width*/ 180, /*height*/ 20))?;");
  ("src/app/sidebar_agent_status_tests.rs", 770, "Size", "new", "tui.screen_size_for_event(&TuiEvent::Resize(Size::new(180, 20)))?;");
  ("src/app/sidebar_agent_status_tests.rs", 773, "Size", "new", "let resize = side_frame(&mut app, &mut tui, Size::new(180, 20))?;");
  ("src/app/sidebar_agent_status_tests.rs", 788, "Size", "new", "let screen = side_frame(&mut app, &mut tui, Size::new(140, 20))?;");
  ("src/app/sidebar_agent_status_tests.rs", 803, "Size", "new", "let screen = side_frame(&mut app, &mut tui, Size::new(140, 20))?;");
  ("src/app/sidebar_agent_status_tests.rs", 874, "Size", "new", "let screen = side_frame(&mut app, &mut tui, Size::new(140, 20))?;");
  ("src/app/sidebar_agent_status_tests.rs", 907, "Size", "new", "let screen = side_frame(&mut app, &mut tui, Size::new(140, 20))?;");
  ("src/app/sidebar_agent_status_tests.rs", 935, "Size", "new", "let restored = side_frame(&mut app, &mut tui, Size::new(140, 20))?;");
  ("src/app/sidebar_agent_status_tests.rs", 971, "Size", "new", "let restored = side_frame(&mut app, &mut tui, Size::new(140, 20))?;");
  ("src/app/sidebar_close.rs", 26, "Margin", "new", "let body = area.inner(Margin::new(1, 0));");
  ("src/app/sidebar_document/cloud_tests.rs", 68, "Size", "new", "let size = Size::new(/*width*/ 120, /*height*/ 20);");
  ("src/app/sidebar_document/cloud_tests.rs", 143, "Buffer", "empty", "let mut buffer = ratatui::buffer::Buffer::empty(area);");
  ("src/app/sidebar_document/diff_tests.rs", 56, "Size", "new", "let wide = Size::new(/*width*/ 110, /*height*/ 12);");
  ("src/app/sidebar_document/diff_tests.rs", 57, "Size", "new", "let narrow = Size::new(/*width*/ 42, /*height*/ 12);");
  ("src/app/sidebar_document/diff_tests.rs", 160, "Size", "new", "let wide = Size::new(/*width*/ 120, /*height*/ 12);");
  ("src/app/sidebar_document/diff_tests.rs", 161, "Size", "new", "let narrow = Size::new(/*width*/ 34, /*height*/ 12);");
  ("src/app/sidebar_document/path_actions_tests.rs", 107, "Text", "from", "insta::assert_snapshot!(ratatui::text::Text::from(narrow).to_string(), @\"");
  ("src/app/sidebar_document/path_actions_tests.rs", 113, "Text", "from", "insta::assert_snapshot!(ratatui::text::Text::from(narrow).to_string(), @\"");
  ("src/app/sidebar_document/path_actions_tests.rs", 156, "Text", "from", "ratatui::text::Text::from(lines).to_string()");
  ("src/app/sidebar_document/path_actions_tests.rs", 228, "Text", "from", "insta::assert_snapshot!(ratatui::text::Text::from(lines).to_string(), @\"");
  ("src/app/sidebar_document/path_actions_tests.rs", 289, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/app/sidebar_document/path_actions_tests.rs", 423, "Text", "from", "insta::assert_snapshot!(ratatui::text::Text::from(lines).to_string(), @\"");
  ("src/app/sidebar_document.rs", 605, "Margin", "new", "let mut body = area.inner(ratatui::layout::Margin::new(1, 0));");
  ("src/app/sidebar_document.rs", 860, "Position", "new", "return Some(Position::new(body.x + column, footer_area.y));");
  ("src/app/sidebar_document.rs", 1474, "Position", "new", "panel.is_some_and(|area| area.contains(Position::new(mouse.column, mouse.row)));");
  ("src/app/sidebar_document_tests.rs", 127, "Size", "new", "let split = side_frame(&mut app, &mut tui, Size::new(140, 20))?;");
  ("src/app/sidebar_document_tests.rs", 166, "Size", "new", "let size = Size::new(/*width*/ 120, /*height*/ 12);");
  ("src/app/sidebar_document_tests.rs", 244, "Size", "new", "let error = side_frame(&mut app, &mut tui, Size::new(size.width, /*height*/ 24))?;");
  ("src/app/sidebar_document_tests.rs", 318, "Size", "new", "let screen = side_frame(&mut app, &mut tui, Size::new(/*width*/ 76, /*height*/ 12))?;");
  ("src/app/sidebar_document_tests.rs", 755, "Size", "new", "let source = side_frame(&mut app, &mut tui, Size::new(200, 15))?;");
  ("src/app/sidebar_document_tests.rs", 849, "Size", "new", "let image = side_frame(&mut app, &mut tui, Size::new(160, 15))?;");
  ("src/app/sidebar_document_tests.rs", 872, "Size", "new", "let _ = side_frame(&mut app, &mut tui, Size::new(160, 20))?;");
  ("src/app/sidebar_document_tests.rs", 932, "Size", "new", "let pointer = side_frame(&mut app, &mut tui, Size::new(200, 15))?;");
  ("src/app/sidebar_document_tests.rs", 987, "Size", "new", "let _ = side_frame(&mut app, &mut tui, Size::new(76, 12))?;");
  ("src/app/sidebar_document_tests.rs", 1006, "Size", "new", "side_frame(&mut app, &mut tui, Size::new(/*width*/ 33, /*height*/ 12))?;");
  ("src/app/sidebar_document_tests.rs", 1033, "Size", "new", "side_frame(&mut app, &mut tui, Size::new(/*width*/ 33, /*height*/ 12))?;");
  ("src/app/sidebar_document_tests.rs", 1167, "Size", "new", "side_frame(&mut app, &mut tui, Size::new(size.width, /*height*/ 30))?;");
  ("src/app/sidebar_document_tests.rs", 1259, "Size", "new", "let size = Size::new(/*width*/ 120, /*height*/ 24);");
  ("src/app/sidebar_document_tests.rs", 1429, "Text", "from", "ratatui::text::Text::from(open_error::lines(&path, &error, /*width*/ 24))");
  ("src/app/sidebar_document_tests.rs", 1500, "Text", "from", "ratatui::text::Text::from(open_error::lines(&windows_path, &unavailable, /*width*/ 38)),");
  ("src/app/sidebar_document_tests.rs", 1551, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/app/sidebar_files_tests.rs", 144, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/sidebar_files_tests.rs", 207, "Buffer", "empty", "let mut wide_buffer = Buffer::empty(wide);");
  ("src/app/sidebar_files_tests.rs", 295, "Buffer", "empty", "let mut edge_buffer = Buffer::empty(edge);");
  ("src/app/sidebar_files_tests.rs", 305, "Buffer", "empty", "let mut narrow_buffer = Buffer::empty(narrow_path);");
  ("src/app/sidebar_files_tests.rs", 475, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/sidebar_open_in_codex_tests.rs", 155, "Size", "new", "let size = Size::new(/*width*/ 120, /*height*/ 12);");
  ("src/app/sidebar_open_in_codex_tests.rs", 195, "Size", "new", "let narrow = Size::new(/*width*/ 80, /*height*/ size.height);");
  ("src/app/sidebar_windows_preview_tests.rs", 123, "Text", "from", "insta::assert_snapshot!(ratatui::text::Text::from(lines).to_string(), @\"");
  ("src/app/tests/agents_navigation_tests.rs", 65, "Size", "new", "let size = Size::new(/*width*/ 144, /*height*/ 30);");
  ("src/app/tests/conversation_width_tests.rs", 37, "Size", "new", "let size = Size::new(width, /*height*/ 28);");
  ("src/app/tests/conversation_width_tests.rs", 70, "Size", "new", "let size = Size::new(/*width*/ 120, /*height*/ 24);");
  ("src/app/tests/conversation_width_tests.rs", 171, "Size", "new", "let size = Size::new(width, height);");
  ("src/app/tests/conversation_width_tests.rs", 239, "Size", "new", "let size = Size::new(/*width*/ 130, /*height*/ 24);");
  ("src/app/tests/conversation_width_tests.rs", 281, "Size", "new", "let size = Size::new(/*width*/ 160, /*height*/ 24);");
  ("src/app/tests/conversation_width_tests.rs", 328, "Size", "new", "let size = Size::new(/*width*/ 120, /*height*/ 20);");
  ("src/app/tests/conversation_width_tests.rs", 345, "Size", "new", "let size = Size::new(/*width*/ 100, /*height*/ 24);");
  ("src/app/tests/external_writer_fork_tests.rs", 276, "Size", "new", "tui.terminal.last_known_screen_size = Size::new(/*width*/ 120, /*height*/ 40);");
  ("src/app/tests/key_chords.rs", 558, "Buffer", "empty", "ratatui::buffer::Buffer::empty(tui.shortcut_hud_area.expect(\"visible chord guide\"));");
  ("src/app/tests/key_chords.rs", 600, "Size", "new", "let narrow_size = ratatui::layout::Size::new(/*width*/ 36, /*height*/ 9);");
  ("src/app/tests/key_chords.rs", 609, "Size", "new", "let inline_size = ratatui::layout::Size::new(/*width*/ 36, /*height*/ 5);");
  ("src/app/tests/key_chords.rs", 1055, "Buffer", "empty", "let mut buffer = ratatui::buffer::Buffer::empty(area);");
  ("src/app/tests/key_chords.rs", 1434, "Size", "new", "ratatui::layout::Size::new(/*width*/ 80, /*height*/ 24),");
  ("src/app/tests/key_chords.rs", 1559, "Size", "new", "ratatui::layout::Size::new(/*width*/ 80, /*height*/ 12),");
  ("src/app/tests/key_chords.rs", 1599, "Size", "new", "ratatui::layout::Size::new(/*width*/ 80, /*height*/ 12),");
  ("src/app/tests/key_chords.rs", 1688, "Buffer", "empty", "overlay.render(area, &mut ratatui::buffer::Buffer::empty(area));");
  ("src/app/tests/key_chords.rs", 1719, "Buffer", "empty", "let mut buffer = ratatui::buffer::Buffer::empty(area);");
  ("src/app/tests/key_chords.rs", 1743, "Size", "new", "TuiEvent::Resize(ratatui::layout::Size::new(");
  ("src/app/tests/key_chords.rs", 1875, "Size", "new", "let size = ratatui::layout::Size::new(/*width*/ 120, /*height*/ 16);");
  ("src/app/tests/key_chords.rs", 1911, "Size", "new", "let size = ratatui::layout::Size::new(/*width*/ 185, /*height*/ 18);");
  ("src/app/tests/key_chords.rs", 2058, "Size", "new", "let size = ratatui::layout::Size::new(/*width*/ 165, /*height*/ 12);");
  ("src/app/tests/key_chords.rs", 2176, "Size", "new", "let size = ratatui::layout::Size::new(120, 12);");
  ("src/app/tests/key_chords.rs", 2229, "Size", "new", "ratatui::layout::Size::new(size.width, /*height*/ 24),");
  ("src/app/tests/key_chords.rs", 2281, "Size", "new", "let narrow = ratatui::layout::Size::new(/*width*/ 80, /*height*/ 12);");
  ("src/app/tests/key_chords.rs", 2365, "Size", "new", "let narrow = super::side_frame(&mut app, &mut tui, ratatui::layout::Size::new(30, 8))?;");
  ("src/app/tests/key_chords.rs", 2390, "Size", "new", "super::side_frame(&mut app, &mut tui, ratatui::layout::Size::new(30, 8))?");
  ("src/app/tests/key_chords.rs", 2409, "Size", "new", "let two_rows = ratatui::layout::Size::new(/*width*/ 120, /*height*/ 12);");
  ("src/app/tests/local_command_scroll_tests.rs", 27, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/local_command_scroll_tests.rs", 218, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/marketplace_upgrade_tests.rs", 87, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 16);");
  ("src/app/tests/new_session_tests.rs", 2940, "Text", "from", "assert_eq!(ratatui::text::Text::from(lines).to_string(), \"• One\");");
  ("src/app/tests/pagination_completion_tests.rs", 177, "Size", "new", "let size = Size::new(/*width*/ 120, /*height*/ 18);");
  ("src/app/tests/pagination_completion_tests.rs", 358, "Size", "new", "let size = ratatui::layout::Size::new(/*width*/ 80, /*height*/ 12);");
  ("src/app/tests/pagination_completion_tests.rs", 363, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/pagination_completion_tests.rs", 606, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/pagination_completion_tests.rs", 727, "Size", "new", "let restored = side_frame(&mut app, &mut tui, Size::new(/*width*/ 110, /*height*/ 10))?;");
  ("src/app/tests/patch_approval_tests.rs", 110, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/patch_approval_tests.rs", 163, "Size", "new", "let narrow = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/app/tests/realtime_handoff_e2e.rs", 256, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/recap_generation_tests.rs", 27, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/safety_buffering.rs", 526, "Text", "from", "ratatui::text::Text::from(lines).to_string()");
  ("src/app/tests/saved_chat_loading_tests.rs", 184, "Size", "new", "let size = Size::new(/*width*/ 208, /*height*/ 16);");
  ("src/app/tests/session_lifecycle_requests.rs", 3959, "Buffer", "empty", "&mut ratatui::buffer::Buffer::empty(area),");
  ("src/app/tests/session_lifecycle_requests.rs", 6832, "Size", "new", ".resize(Size::new(/*width*/ 80, /*height*/ 37))?;");
  ("src/app/tests/session_lifecycle_requests.rs", 8326, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/session_lifecycle_requests.rs", 8531, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/session_lifecycle_requests.rs", 8916, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/side_chat_policy_tests.rs", 219, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/side_chat_policy_tests.rs", 726, "Size", "new", "let size = Size::new(/*width*/ 48, /*height*/ 12);");
  ("src/app/tests/sidebar_chooser_hover_tests.rs", 33, "Size", "new", "let size = Size::new(/*width*/ 100, /*height*/ 18);");
  ("src/app/tests/sidebar_file_path_tests.rs", 80, "Size", "new", "let size = Size::new(/*width*/ 109, /*height*/ 12);");
  ("src/app/tests/sidebar_file_path_tests.rs", 304, "Size", "new", "let size = Size::new(/*width*/ 160, /*height*/ 24);");
  ("src/app/tests/sidebar_file_path_tests.rs", 351, "Size", "new", "let size = Size::new(/*width*/ 140, /*height*/ 18);");
  ("src/app/tests/sidebar_file_path_tests.rs", 414, "Size", "new", "let size = Size::new(/*width*/ 140, /*height*/ 18);");
  ("src/app/tests/sidebar_file_path_tests.rs", 499, "Buffer", "empty", "let mut focused = Buffer::empty(area);");
  ("src/app/tests/sidebar_file_path_tests.rs", 513, "Buffer", "empty", "let mut restored = Buffer::empty(area);");
  ("src/app/tests/startup_frame_tests.rs", 47, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/startup_frame_tests.rs", 132, "Size", "new", "let size = Size::new(/*width*/ 100, /*height*/ 24);");
  ("src/app/tests/startup_frame_tests.rs", 191, "Size", "new", "let size = Size::new(width, /*height*/ 20);");
  ("src/app/tests/startup_frame_tests.rs", 226, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 20))?;");
  ("src/app/tests/startup_frame_tests.rs", 229, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 20))?;");
  ("src/app/tests/startup_frame_tests.rs", 232, "Size", "new", "app.render_owned_transcript(&mut tui, Size::new(/*width*/ 80, /*height*/ 20))?;");
  ("src/app/tests/startup_warnings_tests.rs", 83, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/startup_warnings_tests.rs", 166, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/stream_animation_tests.rs", 62, "Size", "new", "let size = Size::new(/*width*/ 60, resized.height);");
  ("src/app/tests/streaming_interleave_e2e.rs", 179, "Text", "from", "let preview = ratatui::text::Text::from(lines).to_string();");
  ("src/app/tests/transcript_composer.rs", 162, "Buffer", "empty", "let mut buffer = ratatui::buffer::Buffer::empty(area);");
  ("src/app/tests/transcript_composer.rs", 401, "Buffer", "empty", "let mut buffer = ratatui::buffer::Buffer::empty(area);");
  ("src/app/tests/transcript_selection.rs", 38, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/transcript_selection.rs", 126, "Buffer", "empty", "overlay.render(area, &mut Buffer::empty(area));");
  ("src/app/tests/transcript_selection.rs", 203, "Buffer", "empty", "overlay.render(area, &mut Buffer::empty(area));");
  ("src/app/tests/transcript_selection.rs", 226, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests/turn_submission.rs", 603, "Size", "new", "let size = ratatui::layout::Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/app/tests.rs", 498, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/app/tests.rs", 3356, "Size", "new", "let size = Size::new(/*width*/ 208, /*height*/ 14);");
  ("src/app/tests.rs", 3357, "Size", "new", "let narrow = Size::new(/*width*/ 106, size.height);");
  ("src/app/tests.rs", 3502, "Size", "new", "side_frame(&mut app, &mut tui, Size::new(size.width, /*height*/ 10))?;");
  ("src/app/tests.rs", 4146, "Size", "new", "let pending = side_frame(&mut app, &mut tui, Size::new(120, 12))?;");
  ("src/app/tests.rs", 4155, "Size", "new", "let resize_size = Size::new(/*width*/ 120, /*height*/ 12);");
  ("src/app/tests.rs", 4435, "Size", "new", "let frame = side_frame(&mut app, &mut tui, Size::new(width, /*height*/ 18))?;");
  ("src/app/tests.rs", 4458, "Size", "new", "let size = Size::new(/*width*/ 100, /*height*/ 18);");
  ("src/app/tests.rs", 4558, "Size", "new", "let size = Size::new(width, /*height*/ 18);");
  ("src/app/tests.rs", 4754, "Size", "new", "side_frame(&mut app, &mut tui, Size::new(/*width*/ 99, /*height*/ 18))?;");
  ("src/app/tests.rs", 4765, "Size", "new", "side_frame(&mut app, &mut tui, Size::new(/*width*/ 99, /*height*/ 18))?;");
  ("src/app/tests.rs", 4876, "Size", "new", "let wide = Size::new(/*width*/ 300, /*height*/ 18);");
  ("src/app/tests.rs", 5031, "Size", "new", "let even = Size::new(/*width*/ 200, wide.height);");
  ("src/app/tests.rs", 5057, "Buffer", "empty", "ratatui::buffer::Buffer::empty(tui.shortcut_hud_area.expect(\"visible shortcut panel\"));");
  ("src/app/tests.rs", 5079, "Size", "new", "let compact = Size::new(/*width*/ 80, /*height*/ 6);");
  ("src/app/tests.rs", 5114, "Size", "new", "TuiEvent::Resize(Size::new(80, even.height)),");
  ("src/app/tests.rs", 5460, "Size", "new", "let narrow = Size::new(24, even.height);");
  ("src/app/tests.rs", 5540, "Size", "new", "side_frame(&mut app, &mut tui, Size::new(even.width, /*height*/ 10))?;");
  ("src/app/tests.rs", 5840, "Size", "new", "let even = Size::new(/*width*/ 180, /*height*/ 24);");
  ("src/app/tests.rs", 6822, "Size", "new", "let frame = side_frame(&mut app, &mut tui, Size::new(/*width*/ 80, /*height*/ 18))?;");
  ("src/app/tests.rs", 9052, "Size", "new", "let size = ratatui::layout::Size::new(/*width*/ 80, /*height*/ 12);");
  ("src/app/tests.rs", 9078, "Size", "new", "let size = Size::new(/*width*/ 64, /*height*/ 16);");
  ("src/app/tests.rs", 9091, "Buffer", "empty", "let mut buffer = ratatui::buffer::Buffer::empty(area);");
  ("src/app/tests.rs", 10326, "Size", "new", "ratatui::layout::Size::new(/*width*/ 118, /*height*/ 35),");
  ("src/app/tests.rs", 10327, "Size", "new", "ratatui::layout::Size::new(/*width*/ 118, /*height*/ 35),");
  ("src/app/tests.rs", 10332, "Size", "new", "ratatui::layout::Size::new(/*width*/ 118, /*height*/ 24),");
  ("src/app/tests.rs", 10333, "Size", "new", "ratatui::layout::Size::new(/*width*/ 118, /*height*/ 35),");
  ("src/app/tests.rs", 10344, "Size", "new", "let initial_size = ratatui::layout::Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/app/tests.rs", 10345, "Size", "new", "let resized_size = ratatui::layout::Size::new(/*width*/ 100, /*height*/ 24);");
  ("src/app/tests.rs", 11903, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/app/turn_tips_tests.rs", 220, "Size", "new", "let size = Size::new(width, height);");
  ("src/app/turn_tips_tests.rs", 293, "Size", "new", "let narrow = Size::new(/*width*/ 8, height);");
  ("src/app/turn_tips_tests.rs", 606, "Size", "new", "let size = Size::new(width, height);");
  ("src/app/turn_tips_tests.rs", 750, "Size", "new", "for viewport in [size, Size::new(/*width*/ 12, /*height*/ 12)] {");
  ("src/app/warning_notice_tests.rs", 27, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/app/warning_notice_tests.rs", 115, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/app/warnings_tests.rs", 28, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/app/warnings_tests.rs", 207, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/bottom_pane/app_link_view.rs", 1093, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/app_link_view.rs", 1416, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/approval_overlay/clipping_tests.rs", 45, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/approval_overlay/clipping_tests.rs", 74, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/approval_overlay.rs", 1199, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/approval_overlay.rs", 1531, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/approval_overlay.rs", 1874, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, 80, view.desired_height(/*width*/ 80)));");
  ("src/bottom_pane/approval_overlay.rs", 2181, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, 100, view.desired_height(/*width*/ 100)));");
  ("src/bottom_pane/approval_overlay.rs", 2425, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, 100, view.desired_height(/*width*/ 100)));");
  ("src/bottom_pane/async_questions/state_tests.rs", 394, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/async_questions/state_tests.rs", 404, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/async_questions/state_tests.rs", 458, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/async_questions/state_tests.rs", 586, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/blockquote_paste_tests.rs", 102, "Buffer", "empty", "composer.render(area, &mut Buffer::empty(area));");
  ("src/bottom_pane/chat_composer/blockquote_paste_tests.rs", 118, "Buffer", "empty", "composer.render(area, &mut Buffer::empty(area));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1008, "Buffer", "empty", "let mut buffer = ratatui::buffer::Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 70, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/footer_state_tests.rs", 41, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/footer_state_tests.rs", 85, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/history_search.rs", 1034, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/history_search.rs", 1055, "Buffer", "empty", "let mut accepted_buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/history_search.rs", 1083, "Buffer", "empty", "let mut prompt_buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/history_search.rs", 1097, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 49, "Buffer", "empty", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 96, "Size", "new", "let size = Size::new(width, height);");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 174, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 203, "Size", "new", "let size = Size::new(width, height);");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 19, "Buffer", "empty", "composer.render(area, &mut Buffer::empty(area));");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 34, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 43, "Buffer", "empty", "composer.render(area, &mut Buffer::empty(area));");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 72, "Buffer", "empty", "composer.render(area, &mut Buffer::empty(area));");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 98, "Buffer", "empty", "composer.render(area, &mut Buffer::empty(area));");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 134, "Buffer", "empty", "composer.render(area, &mut Buffer::empty(area));");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 172, "Buffer", "empty", "composer.render(area, &mut Buffer::empty(area));");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 199, "Buffer", "empty", "composer.render(shifted_area, &mut Buffer::empty(shifted_area));");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 250, "Buffer", "empty", "composer.render(area, &mut Buffer::empty(area));");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 279, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 309, "Buffer", "empty", "composer.render(area, &mut Buffer::empty(area));");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 76, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 90, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 95, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 56, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 89, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 248, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/sparkle_field.rs", 42, "Position", "new", "|| protected_area.is_some_and(|protected| protected.contains(Position::new(x, y)))");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 62, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 143, "Position", "new", ".all(|(x, y, _)| !protected.contains(Position::new(*x, *y))");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 1093, "Position", "new", ".all(|(x, y, _)| !textarea.contains(Position::new(*x, *y)))");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 56, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 101, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 492, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 647, "Buffer", "empty", "composer.render_status_surface(status, &mut Buffer::empty(area), options);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 650, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 679, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(/*x*/ 0, /*y*/ 0, width, area.bottom()));");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 878, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1100, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1210, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1281, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1317, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 315, "Buffer", "empty", "let mut buffer = ratatui::buffer::Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/warning_notice_tests.rs", 36, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer/warning_notice_tests.rs", 82, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer.rs", 4915, "Borders", "BOTTOM", "Borders::BOTTOM");
  ("src/bottom_pane/chat_composer.rs", 4917, "Borders", "TOP", "Borders::TOP | Borders::BOTTOM");
  ("src/bottom_pane/chat_composer.rs", 4917, "Borders", "BOTTOM", "Borders::TOP | Borders::BOTTOM");
  ("src/bottom_pane/chat_composer.rs", 5042, "Margin", "new", "Line::from(vec![placeholder]).render(textarea_rect.inner(Margin::new(0, 0)), buf);");
  ("src/bottom_pane/chat_composer.rs", 5184, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer.rs", 5197, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer.rs", 5216, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer.rs", 5272, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer.rs", 5312, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer.rs", 5565, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer.rs", 5587, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer.rs", 5657, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer.rs", 5752, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer.rs", 7920, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 143, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 172, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/command_popup.rs", 435, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/command_popup.rs", 560, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/command_popup.rs", 609, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/command_popup.rs", 634, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/command_popup.rs", 683, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 15, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 139, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 151, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/effort_ignition_tests.rs", 14, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/effort_ignition_tests.rs", 173, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/effort_ignition_tests.rs", 192, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/effort_ignition_tests.rs", 209, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/effort_ignition_tests.rs", 304, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(");
  ("src/bottom_pane/effort_status_line_tests.rs", 149, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/experimental_features_view_tests.rs", 38, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/experimental_features_view_tests.rs", 129, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/experimental_features_view_tests.rs", 233, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/experimental_features_view_tests.rs", 276, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/feedback_note_view_tests.rs", 8, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/feedback_note_view_tests.rs", 104, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/feedback_note_view_tests.rs", 145, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/feedback_note_view_tests.rs", 172, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/feedback_note_view_tests.rs", 186, "Buffer", "empty", "buf = Buffer::empty(area);");
  ("src/bottom_pane/feedback_note_view_tests.rs", 205, "Buffer", "empty", "let mut buf = Buffer::empty(narrow_area);");
  ("src/bottom_pane/feedback_view.rs", 353, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/file_search_popup.rs", 247, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/hooks_browser_render_tests.rs", 40, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/hooks_browser_view.rs", 789, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/hooks_browser_view.rs", 816, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/hooks_browser_view.rs", 921, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/list_selection_view.rs", 2263, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/list_selection_view.rs", 2411, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/list_selection_view.rs", 3635, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/list_selection_view.rs", 3694, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1954, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2820, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/memories_settings_view_tests.rs", 24, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 64, "Buffer", "empty", "let mut buffer = Buffer::empty(Rect::new(/*x*/ 0, /*y*/ 0, width, height));");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 83, "Buffer", "empty", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 146, "Buffer", "empty", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 192, "Buffer", "empty", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 226, "Buffer", "empty", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 266, "Buffer", "empty", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/bottom_pane/mod.rs", 3094, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/mod.rs", 3550, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/mod.rs", 3956, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/mod.rs", 4006, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/mod.rs", 4390, "Buffer", "empty", "let mut expected = Buffer::empty(area);");
  ("src/bottom_pane/mod.rs", 4391, "Buffer", "empty", "let mut actual = Buffer::empty(area);");
  ("src/bottom_pane/multi_select_picker.rs", 469, "Direction", "Up", "Direction::Up if actual_idx > 0 => actual_idx - 1,");
  ("src/bottom_pane/multi_select_picker.rs", 470, "Direction", "Down", "Direction::Down if actual_idx + 1 < len => actual_idx + 1,");
  ("src/bottom_pane/multi_select_picker.rs", 559, "Direction", "Up", "self.move_selected_item(Direction::Up);");
  ("src/bottom_pane/multi_select_picker.rs", 566, "Direction", "Down", "self.move_selected_item(Direction::Down);");
  ("src/bottom_pane/multi_select_picker.rs", 927, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/multi_select_picker.rs", 985, "Direction", "Down", "picker.move_selected_item(Direction::Down);");
  ("src/bottom_pane/multi_select_picker.rs", 996, "Direction", "Up", "picker.move_selected_item(Direction::Up);");
  ("src/bottom_pane/multi_select_picker.rs", 1144, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/multi_select_picker.rs", 1216, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/multi_select_picker.rs", 1223, "Direction", "Up", "picker.move_selected_item(Direction::Up);");
  ("src/bottom_pane/pending_input_preview.rs", 320, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/pending_input_preview.rs", 356, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/pending_input_preview.rs", 367, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 381, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 401, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 417, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 430, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 450, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 473, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 485, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 508, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 524, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_thread_approvals.rs", 95, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/questions_tests.rs", 147, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/bottom_pane/request_user_input/mod.rs", 1747, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/request_user_input/mod.rs", 1955, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/request_user_input/mod.rs", 3779, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/request_user_input/render.rs", 458, "Buffer", "empty", "let mut scratch = Buffer::empty(scratch_area);");
  ("src/bottom_pane/request_user_input/render_tests.rs", 29, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/scroll_state.rs", 9, "Position", "new", "if !event.modifiers.is_empty() || !area.contains(Position::new(event.column, event.row)) {");
  ("src/bottom_pane/selection_picker_tests.rs", 46, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/selection_popup_common.rs", 791, "Buffer", "empty", "let mut wrapped = Buffer::empty(area);");
  ("src/bottom_pane/selection_popup_common.rs", 801, "Buffer", "empty", "let mut single_line = Buffer::empty(area);");
  ("src/bottom_pane/selection_popup_common.rs", 843, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/selection_popup_common.rs", 919, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/selection_popup_common.rs", 953, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/selection_popup_common.rs", 1038, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/selection_popup_common.rs", 1116, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/selection_row_links_tests.rs", 23, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/selection_tabs_tests.rs", 11, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 130, "Text", "from", "let guide = ratatui::text::Text::from(lines(&props, /*width*/ 80)).to_string();");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 148, "Text", "from", "let guide = ratatui::text::Text::from(lines(&props, /*width*/ 80)).to_string();");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 282, "Text", "from", "let text = ratatui::text::Text::from(rendered.clone()).to_string();");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 296, "Text", "from", "ratatui::text::Text::from(super::guide_lines(&props, width, height)).to_string();");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 318, "Text", "from", "let text = ratatui::text::Text::from(lines(&props, /*width*/ 78)).to_string();");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 323, "Text", "from", "let text = ratatui::text::Text::from(lines(&props, /*width*/ 78)).to_string();");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 394, "Text", "from", "let list = ratatui::text::Text::from(lines(&props, /*width*/ 80)).to_string();");
  ("src/bottom_pane/skill_popup.rs", 479, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/skills_toggle_view.rs", 378, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/status_line_style.rs", 441, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/status_line_style.rs", 504, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/status_line_tests.rs", 27, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/status_line_tests.rs", 52, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/status_line_tests.rs", 80, "Buffer", "filled", "let mut buffer = Buffer::filled(");
  ("src/bottom_pane/status_line_tests.rs", 99, "Buffer", "empty", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/bottom_pane/status_line_tests.rs", 133, "Size", "new", "let height = status.height(Size::new(width, /*height*/ 2));");
  ("src/bottom_pane/status_line_tests.rs", 140, "Size", "new", "let bounds = Size::new(width, height);");
  ("src/bottom_pane/status_line_tests.rs", 173, "Size", "new", "let target = Size::new(width, height);");
  ("src/bottom_pane/status_line_tests.rs", 178, "Size", "new", "let measured = Size::new(measured_width, measured_height);");
  ("src/bottom_pane/status_line_tests.rs", 215, "Size", "new", "let (height, cold) = counted_layout(|| line.height(Size::new(80, 4)));");
  ("src/bottom_pane/status_line_tests.rs", 218, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, 90, 4));");
  ("src/bottom_pane/status_line_tests.rs", 227, "Size", "new", "let (_, resized) = counted_layout(|| line.height(Size::new(3, 4)));");
  ("src/bottom_pane/status_line_tests.rs", 229, "Size", "new", "let (_, restored) = counted_layout(|| line.height(Size::new(80, 4)));");
  ("src/bottom_pane/status_line_tests.rs", 231, "Size", "new", "let (_, reuse) = counted_layout(|| line.height(Size::new(80, 4)));");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 276, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/bottom_pane/textarea/editing_tests.rs", 41, "Buffer", "empty", "StatefulWidgetRef::render_ref(&&textarea, area, &mut Buffer::empty(area), &mut state);");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 40, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 129, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 280, "Buffer", "empty", "buf = Buffer::empty(area);");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 315, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 344, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/textarea/mouse.rs", 75, "Position", "new", ".contains(Position::new(event.column, event.row))");
  ("src/bottom_pane/textarea/mouse_tests.rs", 12, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 428, "Buffer", "empty", "let mut previous = Buffer::empty(area);");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 431, "Buffer", "empty", "let mut frame = Buffer::empty(area);");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 505, "Buffer", "empty", "let before = Buffer::empty(outer);");
  ("src/bottom_pane/textarea.rs", 4098, "Buffer", "empty", "let mut buf = Buffer::empty(small_area);");
  ("src/bottom_pane/textarea.rs", 4367, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, /*width*/ 8, /*height*/ 3));");
  ("src/bottom_pane/textarea.rs", 4440, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/textarea.rs", 4505, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/textarea.rs", 4613, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/textarea.rs", 4720, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/textarea.rs", 5003, "Buffer", "empty", "let mut buf = Buffer::empty(full_area);");
  ("src/bottom_pane/textarea.rs", 5018, "Buffer", "empty", "let mut sbuf = Buffer::empty(area);");
  ("src/bottom_pane/unified_exec_footer.rs", 102, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/unified_exec_footer.rs", 113, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/user_verification_tests.rs", 9, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/user_verification_tests.rs", 182, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/user_verification_tests.rs", 227, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/bottom_pane/view_stack_tests.rs", 76, "Buffer", "empty", "let mut stacked = Buffer::empty(area);");
  ("src/bottom_pane/voice_strip_tests.rs", 31, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/warnings_view_render.rs", 34, "Margin", "new", "let footer = footer.inner(Margin::new(/*horizontal*/ 2, /*vertical*/ 0));");
  ("src/bottom_pane/warnings_view_tests.rs", 36, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/warnings_view_tests.rs", 219, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/bottom_pane/warnings_view_tests.rs", 237, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/chatwidget/plugin_catalog.rs", 1017, "Text", "from", "let description = Text::from(");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 43, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 585, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/chatwidget/realtime_split_flap_tests.rs", 102, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/chatwidget/rendering_tests.rs", 61, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/chatwidget/rendering_tests.rs", 90, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/chatwidget/rendering_tests.rs", 326, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/chatwidget/rendering_tests.rs", 357, "Size", "new", "let size = ratatui::layout::Size::new(/*width*/ 44, /*height*/ 5);");
  ("src/chatwidget/statusline_reader_tests.rs", 71, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/chatwidget/tests/approval_requests.rs", 38, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/chatwidget/tests/approval_requests.rs", 132, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/chatwidget/tests/approval_requests.rs", 471, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/chatwidget/tests/dynamic_activity_tests.rs", 168, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/chatwidget/tests/exec_flow.rs", 2052, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/chatwidget/tests/exec_flow.rs", 2113, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/chatwidget/tests/helpers.rs", 1392, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/chatwidget/tests/helpers.rs", 1417, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 176, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 236, "Buffer", "empty", "let mut active = Buffer::empty(area);");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 244, "Buffer", "empty", "let mut inactive = Buffer::empty(area);");
  ("src/chatwidget/tests/mcp_startup.rs", 374, "Buffer", "empty", "let mut buffer = ratatui::buffer::Buffer::empty(area);");
  ("src/chatwidget/tests/permission_picker_tests.rs", 28, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/chatwidget/tests/permissions.rs", 1100, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/chatwidget/tests/popups_and_settings.rs", 864, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/chatwidget/tests/popups_and_settings.rs", 995, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 384, "Text", "from", "ratatui::text::Text::from(compact),");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 386, "Text", "from", "ratatui::text::Text::from(expanded),");
  ("src/chatwidget/tests/review_mode.rs", 1251, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/config_panel/config_panel_tests.rs", 55, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/config_panel/config_panel_tests.rs", 263, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/custom_terminal/tests/cursor_tests.rs", 9, "Size", "new", "let size = Size::new(/*width*/ 8, /*height*/ 3);");
  ("src/custom_terminal/tests/cursor_tests.rs", 45, "Size", "new", "let size = Size::new(/*width*/ 16, /*height*/ 1);");
  ("src/custom_terminal/tests/shading_tests.rs", 103, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/custom_terminal.rs", 252, "Buffer", "empty", "buffers: [Buffer::empty(Rect::ZERO), Buffer::empty(Rect::ZERO)],");
  ("src/custom_terminal.rs", 252, "Buffer", "empty", "buffers: [Buffer::empty(Rect::ZERO), Buffer::empty(Rect::ZERO)],");
  ("src/custom_terminal.rs", 745, "Size", "new", "return Ok(Size::new(size.ws_col, size.ws_row));");
  ("src/custom_terminal.rs", 1512, "Size", "new", "Size::new(/*width*/ 101, /*height*/ 31)");
  ("src/custom_terminal.rs", 1522, "Size", "new", "Size::new(/*width*/ 72, /*height*/ 31)");
  ("src/custom_terminal.rs", 1528, "Size", "new", "Size::new(/*width*/ 80, /*height*/ 24)");
  ("src/custom_terminal.rs", 1564, "Size", "new", "let size = Size::new(width, /*height*/ 4);");
  ("src/custom_terminal.rs", 1591, "Size", "new", "Size::new(/*width*/ 8, /*height*/ 4)");
  ("src/custom_terminal.rs", 1606, "Buffer", "empty", "let mut previous = Buffer::empty(area);");
  ("src/custom_terminal.rs", 1626, "Buffer", "empty", "let previous = Buffer::empty(area);");
  ("src/custom_terminal.rs", 1627, "Buffer", "empty", "let mut next = Buffer::empty(area);");
  ("src/custom_terminal.rs", 1655, "Buffer", "empty", "let mut previous = Buffer::empty(area);");
  ("src/custom_terminal.rs", 1656, "Buffer", "empty", "let mut next = Buffer::empty(area);");
  ("src/custom_terminal.rs", 1721, "Buffer", "with_lines", "let mut previous = Buffer::with_lines([text]);");
  ("src/custom_terminal.rs", 1722, "Buffer", "with_lines", "let mut next = Buffer::with_lines([text]);");
  ("src/custom_terminal.rs", 1743, "Buffer", "empty", "let mut previous = Buffer::empty(area);");
  ("src/custom_terminal.rs", 1744, "Buffer", "empty", "let mut next = Buffer::empty(area);");
  ("src/daemon_recovery_tests.rs", 41, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/diff_render.rs", 1320, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/diff_render.rs", 1391, "Text", "from", "Paragraph::new(Text::from(lines))");
  ("src/diff_render.rs", 1815, "Buffer", "empty", "let mut restored_buffer = Buffer::empty(area);");
  ("src/diff_render.rs", 1816, "Buffer", "empty", "let mut visible_buffer = Buffer::empty(area);");
  ("src/dot/dot_tests.rs", 61, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/dot/dot_tests.rs", 132, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/dot/dot_tests.rs", 157, "Buffer", "empty", "let mut clipped_buf = Buffer::empty(clipped);");
  ("src/dot/dot_tests.rs", 179, "Buffer", "empty", "view.render(resized, &mut Buffer::empty(resized), &cells);");
  ("src/dot/dot_tests.rs", 209, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/dot/dot_tests.rs", 213, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/dot/dot_tests.rs", 249, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/dot/dot_tests.rs", 290, "Buffer", "empty", "view.render(larger, &mut Buffer::empty(larger), &cells);");
  ("src/dot/dot_tests.rs", 324, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/dot/dot_tests.rs", 426, "Size", "new", "let size = ratatui::layout::Size::new(/*width*/ 76, /*height*/ 24);");
  ("src/dot/dot_tests.rs", 498, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/dot/dot_tests.rs", 519, "Buffer", "empty", "view.render(short, &mut Buffer::empty(short), &cells);");
  ("src/dot/dot_tests.rs", 528, "Buffer", "empty", "view.render(short, &mut Buffer::empty(short), &cells);");
  ("src/dot/dot_tests.rs", 530, "Buffer", "empty", "let mut reflowed = Buffer::empty(narrow);");
  ("src/dot/dot_tests.rs", 539, "Buffer", "empty", "view.render(short, &mut Buffer::empty(short), &cells);");
  ("src/dot/dot_tests.rs", 541, "Buffer", "empty", "view.render(narrow, &mut Buffer::empty(narrow), &cells);");
  ("src/dot/dot_tests.rs", 546, "Buffer", "empty", "view.render(short, &mut Buffer::empty(short), &labels);");
  ("src/dot/dot_tests.rs", 550, "Buffer", "empty", "view.render(short, &mut Buffer::empty(short), &cells);");
  ("src/dot/dot_tests.rs", 577, "Buffer", "empty", "let mut row = Buffer::empty(area);");
  ("src/dot/dot_tests.rs", 633, "Buffer", "empty", "let mut buffer = ratatui::buffer::Buffer::empty(area);");
  ("src/dot/irc_tests.rs", 27, "Text", "from", "Text::from(cell.display_lines(width))");
  ("src/dot/irc_tests.rs", 34, "Text", "from", "frames.push(Text::from(header.display_lines(/*width*/ 75)));");
  ("src/dot/irc_tests.rs", 62, "Text", "from", "let text = Text::from(cell.display_lines(/*width*/ 43)).to_string();");
  ("src/dot/transport_tests.rs", 163, "Text", "from", ".push(ratatui::text::Text::from(cell.display_lines(/*width*/ 31)).to_string());");
  ("src/empty_state_animation.rs", 116, "Position", "new", ".is_some_and(|stage| stage.contains(Position::new(mouse.column, mouse.row)))");
  ("src/empty_state_animation.rs", 141, "Size", "default", "self.measured_screen = Size::default();");
  ("src/empty_state_animation_tests.rs", 14, "Buffer", "empty", "let mut buffer = Buffer::empty(screen);");
  ("src/empty_state_animation_tests.rs", 53, "Buffer", "empty", "let mut buffer = Buffer::empty(screen);");
  ("src/empty_state_animation_tests.rs", 72, "Buffer", "empty", "let mut buffer = Buffer::empty(screen);");
  ("src/empty_state_animation_tests.rs", 206, "Buffer", "empty", "assert_eq!(buffer, Buffer::empty(screen));");
  ("src/empty_state_animation_tests.rs", 258, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/empty_state_animation_tests.rs", 286, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/empty_state_animation_tests.rs", 365, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/empty_state_animation_tests.rs", 400, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/empty_state_animation_tests.rs", 418, "Buffer", "empty", "assert_eq!(buffer, Buffer::empty(area));");
  ("src/empty_state_animation_tests.rs", 460, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/exec_cell/render.rs", 743, "Text", "from", "Paragraph::new(Text::from(vec![line.line.clone()]))");
  ("src/exec_cell/render.rs", 825, "Text", "from", "Paragraph::new(Text::from(vec![Self::output_ellipsis_line_with_prefix(");
  ("src/exec_cell/render.rs", 949, "Text", "from", "let full_screen_lines = Paragraph::new(Text::from(full_prefixed_output))");
  ("src/exec_cell/render.rs", 976, "Text", "from", "let rendered_rows = Paragraph::new(Text::from(lines.clone()))");
  ("src/exec_cell/render.rs", 979, "Text", "from", "let header_rows = Paragraph::new(Text::from(vec![lines[0].clone()]))");
  ("src/exec_cell/render.rs", 1394, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/external_agent_config_migration/mod.rs", 957, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/footer_selection_tests.rs", 29, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/footer_selection_tests.rs", 73, "Buffer", "empty", "let mut buffer = Buffer::empty(status.union(footer));");
  ("src/footer_selection_tests.rs", 126, "Size", "new", "&TuiEvent::Resize(ratatui::layout::Size::new(");
  ("src/footer_selection_tests.rs", 139, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/history_cell/base_tests.rs", 79, "Text", "from", "Text::from(vec![");
  ("src/history_cell/messages_tests.rs", 39, "Text", "from", "let rendered = ratatui::text::Text::from(visible_lines(lines)).to_string();");
  ("src/history_cell/messages_tests.rs", 100, "Text", "from", "ratatui::text::Text::from(visible_lines(lines))");
  ("src/history_cell/messages_tests.rs", 117, "Text", "from", "insta::assert_snapshot!(ratatui::text::Text::from(display));");
  ("src/history_cell/messages_tests.rs", 133, "Text", "from", "insta::assert_snapshot!(ratatui::text::Text::from(cell.display_lines(/*width*/ 40)));");
  ("src/history_cell/messages_tests.rs", 245, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/history_cell/messages_tests.rs", 297, "Text", "from", "let rendered = ratatui::text::Text::from(cell.display_lines(/*width*/ 80));");
  ("src/history_cell/mod.rs", 326, "Text", "from", "Paragraph::new(Text::from(self.display_lines_for_mode(width, mode)))");
  ("src/history_cell/notices.rs", 142, "Text", "from", "details: PrefixedWrappedHistoryCell::new(Text::from(lines), \"⚠ \".set_style(style), \"  \"),");
  ("src/history_cell/notices.rs", 370, "Text", "from", "let lines = prefix_lines(Text::from(message).lines, \"■ \".into(), \"\".into())");
  ("src/history_cell/patches_tests.rs", 43, "Text", "from", "Text::from(compact),");
  ("src/history_cell/patches_tests.rs", 44, "Text", "from", "Text::from(full)");
  ("src/history_cell/plans_tests.rs", 38, "Text", "from", "let rendered = ratatui::text::Text::from(plan.display_lines(/*width*/ 80));");
  ("src/history_cell/request_user_input_tests.rs", 49, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/history_cell/separators_tests.rs", 176, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/history_cell/session_transcript_tests.rs", 32, "Buffer", "empty", "let mut before = Buffer::empty(area);");
  ("src/history_cell/session_transcript_tests.rs", 58, "Buffer", "empty", "let mut after = Buffer::empty(area);");
  ("src/history_cell/session_transcript_tests.rs", 85, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/history_cell/tests.rs", 381, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/history_cell/tests.rs", 1164, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/history_cell/tests.rs", 1202, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/history_cell/tests.rs", 1767, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/history_cell/tests.rs", 2309, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/history_cell/tests.rs", 2450, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/history_cell/tests.rs", 2614, "Text", "from", "let expected_wrapped_height = Paragraph::new(Text::from(cell.display_lines(width)))");
  ("src/history_cell/tests.rs", 2626, "Buffer", "empty", "let mut buf = ratatui::buffer::Buffer::empty(area);");
  ("src/history_cell/tests.rs", 2969, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/inline_visualization_tests.rs", 497, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/inline_visualization_tests.rs", 509, "Buffer", "empty", "buffer = Buffer::empty(area);");
  ("src/keymap_setup/capture_tests.rs", 49, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/keymap_setup/menu_tests.rs", 54, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/keymap_setup/menu_tests.rs", 118, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/keymap_setup/picker_tests.rs", 44, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/keymap_setup.rs", 801, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/keymap_setup.rs", 809, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/keymap_setup.rs", 823, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/markdown_render/followups_tests.rs", 27, "Text", "from", "let rendered = Text::from(visible_lines(streamed.lines));");
  ("src/markdown_render/followups_tests.rs", 30, "Text", "from", "Text::from(visible_lines(render_markdown_agent_with_links_and_cwd(");
  ("src/markdown_render/followups_tests.rs", 87, "Text", "from", "Text::from(visible_lines(rendered)).to_string(),");
  ("src/markdown_render/followups_tests.rs", 125, "Text", "from", "Text::from(visible_lines(render_markdown_agent_with_links_and_cwd(");
  ("src/markdown_render/local_links.rs", 281, "Position", "AfterPath", "let path = PathUri::parse(&url[..url::Position::AfterPath]).ok()?;");
  ("src/markdown_render/preferences_tests.rs", 21, "Text", "from", "let text = Text::from(visible_lines(lines)).to_string();");
  ("src/markdown_render/preferences_tests.rs", 46, "Text", "from", "insta::assert_snapshot!(Text::from(visible_lines(lines)).to_string(), @\"Full review guide · Unsent review request\");");
  ("src/markdown_render/preferences_tests.rs", 151, "Text", "from", "Text::from(visible_lines(streamed.lines)).to_string(),");
  ("src/markdown_render/task_list_tests.rs", 37, "Text", "from", "Text::from(crate::terminal_hyperlinks::visible_lines(streamed.lines)),");
  ("src/markdown_render/web_links_tests.rs", 24, "Text", "from", "let text = Text::from(visible_lines(render(");
  ("src/markdown_render/web_links_tests.rs", 31, "Text", "from", "Text::from(Line::from(vec![");
  ("src/markdown_render/web_links_tests.rs", 65, "Text", "from", "Text::from(visible_lines(render(");
  ("src/markdown_render/web_links_tests.rs", 296, "Text", "from", "Text::from(visible_lines(render(markdown, /*width*/ 40, display)))");
  ("src/markdown_render.rs", 545, "Text", "from", "Text::from(visible_lines(render_markdown_lines_with_width_and_cwd(");
  ("src/markdown_render.rs", 1816, "Direction", "Mixed", ".find(|direction| *direction != Direction::Mixed)");
  ("src/markdown_render.rs", 1817, "Direction", "Rtl", "== Some(Direction::Rtl);");
  ]

let count_kind kind =
  List.fold_left
    (fun acc (_, _, k, _, _) ->
      if k = kind then acc + 1 else acc)
    0 embodied_entries

let count_head kind head =
  List.fold_left
    (fun acc (_, _, k, h, _) ->
      if k = kind && h = head then acc + 1 else acc)
    0 embodied_entries

let distinct_files =
  List.fold_left
    (fun acc (path, _, _, _, _) ->
      if List.mem path acc then acc else path :: acc)
    [] embodied_entries

(* Negative probes for the round eighty-one
   production fix.  Upstream clipboard_paste.rs
   lines 371-374: normalize_pasted_search_query is
   pasted.split_whitespace().join(" "), empty is
   None, and split_whitespace splits on Unicode
   White_Space.  Both replica copies deviated:
   Codex_list_selection_surface trimmed with OCaml
   String.trim (ASCII only) and split only on
   newlines, so tabs / repeated spaces survived in
   the search query and an NBSP/ideographic-space-
   only paste became a query instead of None;
   Codex_clipboard_editor split only on ASCII
   space/tab/newline/CR, so Unicode-whitespace-only
   paste likewise survived.  Both now use
   Codex_markdown_table_render.split_whitespace. *)
let pasted_search_query_pin =
  let nbsp = "\xc2\xa0" and ideo = "\xe3\x80\x80" in
  let module L = Codex_list_selection_surface in
  let module C = Codex_clipboard_editor in
  L.normalize_pasted_search_query
    ("  alpha\t\tbeta" ^ nbsp ^ "gamma" ^ ideo
   ^ "delta\n\n epsilon  ")
  = Some "alpha beta gamma delta epsilon"
  && L.normalize_pasted_search_query (nbsp ^ ideo ^ "\t ")
     = None
  && L.normalize_pasted_search_query "" = None
  && C.normalize_pasted_search_query
       (" alpha\n\tbeta\r\n gamma " ^ nbsp ^ "delta ")
     = Some "alpha beta gamma delta"
  && C.normalize_pasted_search_query (ideo ^ nbsp) = None

let buffer_text_analytics_mouse_markdown_render_pin =
  List.length embodied_entries = 700
  && count_kind "Buffer" = 369
  && count_kind "Size" = 233
  && count_kind "Text" = 59
  && count_kind "Position" = 18
  && count_kind "Direction" = 9
  && count_kind "Margin" = 7
  && count_kind "Borders" = 3
  && count_kind "Frame" = 2
  && List.length distinct_files = 182
  && count_head "Buffer" "empty" = 366
  && count_head "Size" "new" = 232
  && count_head "Text" "from" = 59
  && count_head "Position" "new" = 14
  && count_head "Margin" "new" = 7
  && (match embodied_entries with
      | (path, line, kind, head, _) :: _ ->
          path = "src/analytics/mouse.rs" && line = 23
          && kind = "Position" && head = "new"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, kind, head, _ ->
          path = "src/markdown_render.rs" && line = 1817
          && kind = "Direction" && head = "Rtl"
      | exception _ -> false)
  && pasted_search_query_pin
