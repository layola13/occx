(* Buffer-text occurrence semantics surface: second
   and final embodied chunk of the census opened
   round eighty-one, after the widget-layout
   occurrence census closed round eighty; kept as
   its own sequence and not spliced onto the closed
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
   This chunk embodies occurrences 701..1,404
   (src/markdown_render_tests.rs:146 Text::default
   .. src/ui_tree_tests.rs:2422 Size::new; Buffer
   317, Size 197, Position 92, Text 57, Direction
   34, Frame 6, Borders 1, Margin 0; most frequent
   Buffer::empty 313, Size::new 192,
   Position::Reading 56) across 76 files, each entry
   carrying source, line, kind, head and trimmed
   source line, with the head ledger in
   codex_buffer_text_occurrence_census_registry.
   Embodied 1,404, residual 0 of 1,404; sequence
   closed.
   No cross-track sums; this ledger counts buffer/
   text branch occurrences only and says nothing
   about correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/markdown_render_tests.rs", 146, "Text", "default", "assert_eq!(render_markdown_text(\"\"), Text::default());");
  ("src/markdown_render_tests.rs", 153, "Text", "from", "Text::from(\"Hello, world!\")");
  ("src/markdown_render_tests.rs", 161, "Text", "from_iter", "Text::from_iter([\"Hello\", \"World\"])");
  ("src/markdown_render_tests.rs", 169, "Text", "from_iter", "Text::from_iter([\"Paragraph 1\", \"\", \"Paragraph 2\"])");
  ("src/markdown_render_tests.rs", 178, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 198, "Text", "from", "let expected = Text::from(Line::from_iter([\"> \", \"Blockquote\"]).green());");
  ("src/markdown_render_tests.rs", 229, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 242, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 257, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 270, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 282, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 304, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 605, "Text", "from_iter", "let expected = Text::from_iter([Line::from_iter([\"\xe2\x80\xa2 \", \"List item 1\"])]);");
  ("src/markdown_render_tests.rs", 613, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 623, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 641, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 659, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 671, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 686, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 700, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 715, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 727, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 741, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 752, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 763, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 864, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/markdown_render_tests.rs", 960, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/markdown_render_tests.rs", 1114, "Text", "from", "Text::from(Line::from(\"Strong\".bold()))");
  ("src/markdown_render_tests.rs", 1123, "Text", "from", "Text::from(Line::from(\"Emphasis\".italic()))");
  ("src/markdown_render_tests.rs", 1131, "Text", "from", "Text::from(Line::from(\"Strikethrough\".crossed_out()))");
  ("src/markdown_render_tests.rs", 1139, "Text", "from", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1150, "Text", "from", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1174, "Text", "from", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1231, "Text", "from", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1249, "Text", "from", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1353, "Text", "from", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1387, "Text", "from", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1413, "Text", "from", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1429, "Text", "from", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1474, "Text", "from", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1494, "Text", "from", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1683, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 1694, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 1985, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 2010, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 2022, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 2034, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 2071, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/markdown_render_tests.rs", 2084, "Text", "from_iter", "let expected = Text::from_iter([");
  ("src/onboarding/auth.rs", 894, "Borders", "ALL", ".borders(Borders::ALL)");
  ("src/onboarding/auth.rs", 1579, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/onboarding/auth.rs", 1721, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/onboarding/auth.rs", 1751, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/onboarding/auth.rs", 1862, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/onboarding/auth.rs", 1887, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/onboarding/bedrock_tests.rs", 17, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/onboarding/bedrock_tests.rs", 39, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/onboarding/bedrock_tests.rs", 67, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/onboarding/bedrock_tests.rs", 352, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/onboarding/bedrock_tests.rs", 363, "Buffer", "empty", "let mut narrow_buffer = Buffer::empty(narrow_area);");
  ("src/onboarding/onboarding_screen.rs", 515, "Buffer", "empty", "let mut scratch = Buffer::empty(scratch_area);");
  ("src/onboarding/welcome.rs", 180, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/onboarding/welcome.rs", 198, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/onboarding/welcome.rs", 215, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/pager_overlay/scrolling.rs", 25, "Buffer", "empty", "let mut tall_buf = Buffer::empty(Rect::new(");
  ("src/pager_overlay/scrolling_tests.rs", 29, "Text", "from", "let paragraph = || Paragraph::new(Text::from(lines.clone())).wrap(Wrap { trim: false });");
  ("src/pager_overlay/scrolling_tests.rs", 46, "Buffer", "empty", "let mut expected = Buffer::empty(canvas);");
  ("src/pager_overlay/scrolling_tests.rs", 47, "Buffer", "empty", "let mut actual = Buffer::empty(canvas);");
  ("src/pager_overlay/scrolling_tests.rs", 51, "Buffer", "empty", "let mut full = Buffer::empty(full_area);");
  ("src/pager_overlay/scrolling_tests.rs", 89, "Buffer", "empty", "let mut actual = Buffer::empty(area);");
  ("src/pager_overlay/scrolling_tests.rs", 90, "Buffer", "empty", "let mut expected = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 40, "Buffer", "empty", "overlay.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 65, "Buffer", "empty", "remapped.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 78, "Buffer", "empty", "find.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 89, "Buffer", "empty", "custom.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 100, "Buffer", "empty", "enter.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 109, "Buffer", "empty", "ordinary.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 133, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 166, "Buffer", "empty", "overlay.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 168, "Buffer", "empty", "let mut before = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 173, "Buffer", "empty", "let mut after = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 179, "Buffer", "empty", "let mut resized = Buffer::empty(narrow);");
  ("src/pager_overlay/transcript_tests.rs", 228, "Buffer", "empty", "overlay.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 233, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 281, "Buffer", "empty", "overlay.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 283, "Buffer", "empty", "let mut initial = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 291, "Buffer", "empty", "overlay.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 293, "Buffer", "empty", "let mut restored = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 314, "Buffer", "empty", "overlay.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 316, "Buffer", "empty", "overlay.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 318, "Size", "new", "tui.terminal.resize(Size::new(area.width, area.height))?;");
  ("src/pager_overlay/transcript_tests.rs", 334, "Buffer", "empty", "let mut before = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 343, "Buffer", "empty", "let mut repainted = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 363, "Buffer", "empty", "let mut after = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 382, "Buffer", "empty", "overlay.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 398, "Buffer", "empty", "let mut after = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 425, "Buffer", "empty", "let mut before = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 442, "Buffer", "empty", "let mut after = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 513, "Buffer", "empty", "overlay.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 566, "Buffer", "empty", "let mut initial = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 571, "Buffer", "empty", "let mut pending = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 597, "Buffer", "empty", "let mut complete = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 636, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 640, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 670, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 688, "Buffer", "empty", "let mut frame = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 758, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 791, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 834, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 851, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 901, "Buffer", "empty", "overlay.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 911, "Buffer", "empty", "overlay.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 954, "Buffer", "empty", "let mut actual = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 955, "Buffer", "empty", "let mut expected = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 1027, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 1054, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 1153, "Buffer", "empty", "expected.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 1154, "Buffer", "empty", "actual.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 1173, "Buffer", "empty", "let mut expected_buffer = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 1174, "Buffer", "empty", "let mut actual_buffer = Buffer::empty(area);");
  ("src/pager_overlay/transcript_tests.rs", 1214, "Buffer", "empty", "overlay.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay/transcript_tests.rs", 1228, "Buffer", "empty", "overlay.render(area, &mut Buffer::empty(area));");
  ("src/pager_overlay.rs", 447, "Text", "from", "let paragraph = Paragraph::new(Text::from(lines)).wrap(Wrap { trim: false });");
  ("src/pager_overlay.rs", 529, "Text", "from", "let text = Text::from(");
  ("src/recap/player.rs", 175, "Frame", "Opening", "terminal.draw(Frame::Opening(status), drawn_at, animations, hint)?;");
  ("src/recap/player.rs", 244, "Frame", "Card", "visible &= terminal.draw(Frame::Card(film, index), time, animations, hint)?;");
  ("src/recap/player.rs", 276, "Frame", "Card", "let end = Frame::Card(film, film.cards.len() - 1);");
  ("src/recap/player.rs", 424, "Frame", "Opening", "Frame::Opening(loading) => {");
  ("src/recap/player.rs", 448, "Frame", "Card", "Frame::Card(film, index) if fits => {");
  ("src/recap/player.rs", 478, "Frame", "Card", "Frame::Card(..) => {");
  ("src/render/renderable_tests.rs", 99, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/rendered_selection.rs", 102, "Position", "new", ".any(|area| area.contains(Position::new(event.column, event.row)))");
  ("src/rendered_selection.rs", 132, "Position", "new", "let position = Position::new(event.column, event.row);");
  ("src/rendered_selection.rs", 149, "Buffer", "empty", "let mut surface = Buffer::empty(area);");
  ("src/resume_picker.rs", 6158, "Size", "new", "tui.defer_screen_size(Size::new(80, 24));");
  ("src/resume_picker.rs", 6211, "Buffer", "empty", "let mut buffer = ratatui::buffer::Buffer::empty(area);");
  ("src/resume_picker_color_tests.rs", 58, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/sidebar_image_tests.rs", 69, "Buffer", "empty", "&mut Buffer::empty(area),");
  ("src/startup_draft_layout_tests.rs", 19, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/startup_draft_layout_tests.rs", 57, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/startup_draft_layout_tests.rs", 119, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/startup_draft_tests.rs", 239, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/startup_draft_tests.rs", 293, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/startup_draft_tests.rs", 336, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/startup_draft_tests.rs", 417, "Size", "new", "let size = Size::new(/*width*/ 164, /*height*/ 57);");
  ("src/startup_draft_tests.rs", 923, "Buffer", "empty", "let mut panel = Buffer::empty(tui.shortcut_hud_area.expect(\"startup shortcut guide\"));");
  ("src/startup_draft_tests.rs", 1011, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/startup_hooks_review.rs", 421, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/status_indicator_widget.rs", 429, "Text", "from", "Paragraph::new(Text::from(self.lines(area.width))).render(area, buf);");
  ("src/status_indicator_widget.rs", 487, "Buffer", "empty", ".render(area, &mut Buffer::empty(area));");
  ("src/style/contrast_tests.rs", 89, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/style/contrast_tests.rs", 125, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/terminal_hyperlinks/paragraph.rs", 49, "Text", "from", "paragraph: Paragraph::new(Text::from(visible_lines_ref(lines)))");
  ("src/terminal_hyperlinks.rs", 1152, "Text", "from", "Paragraph::new(Text::from(line_to_borrowed(&line.line))).wrap(Wrap { trim: false });");
  ("src/terminal_hyperlinks.rs", 1166, "Buffer", "empty", "let mut layout = Buffer::empty(layout_area);");
  ("src/terminal_hyperlinks.rs", 1453, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/terminal_hyperlinks.rs", 1525, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/terminal_hyperlinks.rs", 1527, "Text", "from", "Paragraph::new(Text::from(line.line.clone()))");
  ("src/terminal_hyperlinks.rs", 1553, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/terminal_hyperlinks.rs", 1555, "Text", "from", "Paragraph::new(Text::from(line.line.clone()))");
  ("src/terminal_hyperlinks.rs", 1589, "Text", "from", "Paragraph::new(Text::from(line.line.clone()))");
  ("src/terminal_hyperlinks.rs", 1618, "Buffer", "with_lines", "let previous = Buffer::with_lines([\"       \"]);");
  ("src/terminal_hyperlinks.rs", 1619, "Buffer", "empty", "let mut next = Buffer::empty(area);");
  ("src/terminal_hyperlinks.rs", 1621, "Text", "from", "Paragraph::new(Text::from(line.line.clone())).render(area, &mut next);");
  ("src/terminal_hyperlinks.rs", 1650, "Buffer", "with_lines", "let previous = Buffer::with_lines([\"       \"]);");
  ("src/terminal_hyperlinks.rs", 1651, "Buffer", "empty", "let mut next = Buffer::empty(area);");
  ("src/terminal_hyperlinks_tests.rs", 22, "Buffer", "with_lines", "let mut buf = Buffer::with_lines([\"visible\"]);");
  ("src/terminal_size_telemetry.rs", 38, "Size", "new", "let size = crossterm::terminal::window_size().map(|size| Size::new(size.columns, size.rows));");
  ("src/terminal_size_telemetry.rs", 41, "Size", "new", "let size = crossterm::terminal::size().map(|(width, height)| Size::new(width, height));");
  ("src/test_backend.rs", 111, "Size", "new", "Ok(Size::new(cols, rows))");
  ("src/theme_picker.rs", 420, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/theme_picker_model_tests.rs", 63, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/activity_tests.rs", 19, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), cells);");
  ("src/transcript_view/composer_gap_tests.rs", 31, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/composer_gap_tests.rs", 99, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/composer_gap_tests.rs", 127, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/composer_gap_tests.rs", 157, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/copy_mode.rs", 311, "Position", "Reading", "self.position = Position::Reading(Anchor {");
  ("src/transcript_view/copy_mode_tests.rs", 381, "Buffer", "empty", "let mut buffer = ratatui::buffer::Buffer::empty(area);");
  ("src/transcript_view/diff_source_tests.rs", 55, "Buffer", "empty", "let mut expected = Buffer::empty(area);");
  ("src/transcript_view/diff_source_tests.rs", 57, "Buffer", "empty", "let mut actual = Buffer::empty(area);");
  ("src/transcript_view/disclosure.rs", 91, "Position", "Reading", "&& let Position::Reading(anchor) = self.position");
  ("src/transcript_view/disclosure.rs", 106, "Position", "Reading", "self.position = Position::Reading(Anchor {");
  ("src/transcript_view/disclosure.rs", 443, "Position", "Reading", "if let Position::Reading(anchor) = &mut self.position {");
  ("src/transcript_view/disclosure.rs", 541, "Position", "Reading", "self.position = Position::Reading(anchor);");
  ("src/transcript_view/document.rs", 66, "Position", "Reading", "if let Position::Reading(anchor) = position.0");
  ("src/transcript_view/document.rs", 69, "Position", "Reading", "self.position = Position::Reading(Anchor {");
  ("src/transcript_view/dot_navigation.rs", 101, "Position", "Latest", "if position == Position::Latest {");
  ("src/transcript_view/dot_navigation.rs", 115, "Position", "Reading", "let Position::Reading(anchor) = self.position else {");
  ("src/transcript_view/dot_navigation.rs", 130, "Position", "Reading", "let Position::Reading(mut anchor) = self.position else {");
  ("src/transcript_view/dot_navigation.rs", 154, "Position", "Reading", "self.position = Position::Reading(anchor);");
  ("src/transcript_view/follow_control_tests.rs", 17, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/transcript_view/follow_control_tests.rs", 112, "Buffer", "empty", "let mut buffer = Buffer::empty(gap);");
  ("src/transcript_view/follow_control_tests.rs", 118, "Buffer", "empty", "assert_eq!(buffer, Buffer::empty(gap));");
  ("src/transcript_view/follow_control_tests.rs", 190, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/follow_control_tests.rs", 318, "Buffer", "empty", "let mut buf = Buffer::empty(Rect::new(");
  ("src/transcript_view/follow_control_tests.rs", 348, "Buffer", "empty", "view.render(short, &mut Buffer::empty(short), &cells);");
  ("src/transcript_view/follow_control_tests.rs", 351, "Buffer", "empty", "view.render(short, &mut Buffer::empty(short), &cells);");
  ("src/transcript_view/follow_control_tests.rs", 375, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/footer_tests.rs", 120, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/footer_tests.rs", 456, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/transcript_view/footer_tests.rs", 536, "Buffer", "empty", "view.render(hidden, &mut Buffer::empty(hidden), &cells);");
  ("src/transcript_view/footer_tests.rs", 587, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/input_tests.rs", 32, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/input_tests.rs", 76, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/input_tests.rs", 123, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/input_tests.rs", 245, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/input_tests.rs", 283, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/input_tests.rs", 345, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/input_tests.rs", 365, "Buffer", "empty", "let mut buf = Buffer::empty(view.area);");
  ("src/transcript_view/input_tests.rs", 404, "Buffer", "empty", "view.render(view.area, &mut Buffer::empty(view.area), &cells);");
  ("src/transcript_view/input_tests.rs", 454, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/input_tests.rs", 501, "Buffer", "empty", "let mut buf = Buffer::empty(view.area);");
  ("src/transcript_view/input_tests.rs", 534, "Buffer", "empty", "let mut mux = Buffer::empty(view.area);");
  ("src/transcript_view/input_tests.rs", 559, "Buffer", "empty", "view.render(view.area, &mut Buffer::empty(view.area), &cells);");
  ("src/transcript_view/input_tests.rs", 620, "Buffer", "empty", "let mut idle = Buffer::empty(area);");
  ("src/transcript_view/input_tests.rs", 692, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/input_tests.rs", 806, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/input_tests.rs", 844, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/input_tests.rs", 992, "Buffer", "empty", "let mut highlight = Buffer::empty(area);");
  ("src/transcript_view/layout_tests.rs", 220, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/transcript_view/layout_tests.rs", 306, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/transcript_view/layout_tests.rs", 355, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/transcript_view/layout_tests.rs", 448, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/transcript_view/layout_tests.rs", 512, "Buffer", "empty", "view.render(short, &mut Buffer::empty(short), &cells);");
  ("src/transcript_view/layout_tests.rs", 584, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/transcript_view/layout_tests.rs", 678, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/transcript_view/layout_tests.rs", 782, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/transcript_view/markdown_copy_tests.rs", 28, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/markdown_copy_tests.rs", 467, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/markdown_copy_tests.rs", 483, "Buffer", "empty", "view.render(narrow, &mut Buffer::empty(narrow), &cells);");
  ("src/transcript_view/markdown_copy_tests.rs", 670, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/markdown_copy_tests.rs", 705, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/markdown_element_copy_tests.rs", 207, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/mutations.rs", 59, "Position", "Reading", "Position::Reading(anchor) if range.contains(&self.resolve(cells, anchor)) => {");
  ("src/transcript_view/mutations.rs", 73, "Position", "Reading", "self.position = Position::Reading(remap(");
  ("src/transcript_view/mutations.rs", 105, "Position", "Reading", "Position::Reading(anchor) => Some(anchor.key),");
  ("src/transcript_view/mutations.rs", 106, "Position", "Latest", "Position::Latest => None,");
  ("src/transcript_view/mutations.rs", 149, "Position", "Reading", "|| matches!(self.position, Position::Reading(anchor)");
  ("src/transcript_view/mutations.rs", 183, "Position", "Reading", "if let Position::Reading(anchor) = self.position");
  ("src/transcript_view/mutations_tests.rs", 16, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/mutations_tests.rs", 53, "Position", "Reading", "let Position::Reading(anchor) = view.position else {");
  ("src/transcript_view/mutations_tests.rs", 58, "Position", "Reading", "assert_eq!(view.position, Position::Reading(anchor));");
  ("src/transcript_view/mutations_tests.rs", 64, "Position", "Reading", "Position::Reading(Anchor {");
  ("src/transcript_view/mutations_tests.rs", 167, "Buffer", "empty", "let mut before = Buffer::empty(area);");
  ("src/transcript_view/mutations_tests.rs", 174, "Buffer", "empty", "let mut after = Buffer::empty(area);");
  ("src/transcript_view/mutations_tests.rs", 198, "Position", "Reading", "Position::Reading(Anchor {");
  ("src/transcript_view/prompt_header_tests.rs", 109, "Buffer", "empty", "let mut expected = Buffer::empty(Rect::new(");
  ("src/transcript_view/prompt_header_tests.rs", 246, "Position", "Latest", "assert_eq!(view.position, Position::Latest);");
  ("src/transcript_view/prompt_style_tests.rs", 35, "Buffer", "empty", "let mut actual = Buffer::empty(outer);");
  ("src/transcript_view/prompt_style_tests.rs", 38, "Buffer", "empty", "let mut expected = Buffer::empty(outer);");
  ("src/transcript_view/prompt_style_tests.rs", 78, "Buffer", "empty", "let mut actual = Buffer::empty(area);");
  ("src/transcript_view/prompt_style_tests.rs", 80, "Buffer", "empty", "let mut expected = Buffer::empty(area);");
  ("src/transcript_view/prompt_style_tests.rs", 121, "Buffer", "empty", "let mut actual = Buffer::empty(area);");
  ("src/transcript_view/prompt_style_tests.rs", 125, "Buffer", "empty", "let mut expected = Buffer::empty(area);");
  ("src/transcript_view/right_click_copy_tests.rs", 55, "Buffer", "empty", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/transcript_view/search.rs", 95, "Position", "default", "saved_position: Position::default(),");
  ("src/transcript_view/search.rs", 230, "Direction", "Newer", "self.next_search_match(cells, Direction::Newer);");
  ("src/transcript_view/search.rs", 233, "Direction", "Older", "self.next_search_match(cells, Direction::Older);");
  ("src/transcript_view/search.rs", 248, "Position", "Latest", "self.position = Position::Latest;");
  ("src/transcript_view/search.rs", 266, "Position", "Reading", "&& let Position::Reading(anchor) = self.search.saved_position");
  ("src/transcript_view/search.rs", 290, "Position", "Reading", "let Position::Reading(anchor) = position else {");
  ("src/transcript_view/search.rs", 371, "Direction", "Newer", "Direction::Newer");
  ("src/transcript_view/search.rs", 373, "Direction", "Older", "Direction::Older");
  ("src/transcript_view/search.rs", 390, "Direction", "Newer", "let offset = if direction == Direction::Newer {");
  ("src/transcript_view/search.rs", 455, "Position", "Latest", "self.position = Position::Latest;");
  ("src/transcript_view/search.rs", 622, "Direction", "Older", "self.start_search_scan(cells, Direction::Older);");
  ("src/transcript_view/search.rs", 705, "Position", "Reading", "if let Position::Reading(anchor) = self.position {");
  ("src/transcript_view/search.rs", 707, "Position", "Reading", "self.position = Position::Reading(Anchor {");
  ("src/transcript_view/search.rs", 725, "Direction", "Older", "direction: Direction::Older,");
  ("src/transcript_view/search.rs", 733, "Direction", "Older", "direction: Direction::Older,");
  ("src/transcript_view/search.rs", 781, "Direction", "Older", "&& direction == Direction::Older");
  ("src/transcript_view/search.rs", 787, "Direction", "Older", "Direction::Older => found.anchor.offset,");
  ("src/transcript_view/search.rs", 788, "Direction", "Newer", "Direction::Newer => found.end,");
  ("src/transcript_view/search.rs", 796, "Direction", "Newer", "if direction == Direction::Newer");
  ("src/transcript_view/search.rs", 850, "Position", "Reading", "self.position = Position::Reading(");
  ("src/transcript_view/search.rs", 874, "Direction", "Older", "Direction::Older => count.saturating_sub(/*rhs*/ 1),");
  ("src/transcript_view/search.rs", 875, "Direction", "Newer", "Direction::Newer => 0,");
  ("src/transcript_view/search.rs", 879, "Direction", "Older", "Direction::Older => usize::MAX,");
  ("src/transcript_view/search.rs", 880, "Direction", "Newer", "Direction::Newer => 0,");
  ("src/transcript_view/search.rs", 901, "Direction", "Older", "Direction::Older => window.start > 0,");
  ("src/transcript_view/search.rs", 902, "Direction", "Newer", "Direction::Newer => window.end < text_len,");
  ("src/transcript_view/search.rs", 906, "Direction", "Older", "Direction::Older => cursor.anchor.offset.saturating_sub(SCAN_BYTES),");
  ("src/transcript_view/search.rs", 907, "Direction", "Newer", "Direction::Newer => cursor.anchor.offset.saturating_add(SCAN_BYTES),");
  ("src/transcript_view/search.rs", 920, "Direction", "Older", "Direction::Older if self.search.page_start == Some(cursor.anchor.key) => None,");
  ("src/transcript_view/search.rs", 921, "Direction", "Older", "Direction::Older => cursor.anchor.index.checked_sub(/*rhs*/ 1),");
  ("src/transcript_view/search.rs", 922, "Direction", "Newer", "Direction::Newer => (cursor.anchor.index + 1");
  ("src/transcript_view/search.rs", 931, "Direction", "Older", "offset: if cursor.direction == Direction::Older {");
  ("src/transcript_view/search.rs", 940, "Direction", "Older", "None if cursor.direction == Direction::Older");
  ("src/transcript_view/search.rs", 1028, "Direction", "Older", "Direction::Older => {");
  ("src/transcript_view/search.rs", 1032, "Direction", "Newer", "Direction::Newer => {");
  ("src/transcript_view/search.rs", 1051, "Direction", "Older", "Direction::Older => folded.rfind(query),");
  ("src/transcript_view/search.rs", 1052, "Direction", "Newer", "Direction::Newer => folded.find(query),");
  ("src/transcript_view/search_footer.rs", 16, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/search_presentation.rs", 27, "Position", "Reading", "self.position = Position::Reading(anchor);");
  ("src/transcript_view/search_presentation.rs", 61, "Position", "Reading", "self.position = Position::Reading(Anchor {");
  ("src/transcript_view/search_tests.rs", 80, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 108, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 128, "Buffer", "empty", "raw.render(area, &mut Buffer::empty(area), &earlier);");
  ("src/transcript_view/search_tests.rs", 134, "Buffer", "empty", "raw.render(area, &mut Buffer::empty(area), &cells[..1]);");
  ("src/transcript_view/search_tests.rs", 147, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 177, "Buffer", "empty", "view.render(wide, &mut Buffer::empty(wide), &cells);");
  ("src/transcript_view/search_tests.rs", 180, "Buffer", "empty", "let mut buf = Buffer::empty(small);");
  ("src/transcript_view/search_tests.rs", 213, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 227, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 248, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 268, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 296, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 349, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 355, "Position", "Reading", "assert!(matches!(view.position, Position::Reading(anchor) if anchor.index == 0));");
  ("src/transcript_view/search_tests.rs", 395, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 415, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 476, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 480, "Buffer", "empty", "let mut found = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 552, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 572, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 584, "Buffer", "empty", "let mut selected_frame = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 639, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 659, "Position", "Reading", "position: Position::Reading(Anchor {");
  ("src/transcript_view/search_tests.rs", 702, "Buffer", "empty", "let mut resized = Buffer::empty(view.area);");
  ("src/transcript_view/search_tests.rs", 781, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 803, "Direction", "Newer", "find_literal(text, \"caf\xc3\xa9\", Direction::Newer),");
  ("src/transcript_view/search_tests.rs", 804, "Direction", "Older", "find_literal(text, \"[x].*\", Direction::Older),");
  ("src/transcript_view/search_tests.rs", 805, "Direction", "Newer", "find_literal(text, \"i\\u{307}\", Direction::Newer),");
  ("src/transcript_view/search_tests.rs", 806, "Direction", "Older", "find_literal(text, \"missing\", Direction::Older),");
  ("src/transcript_view/search_tests.rs", 943, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 956, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 986, "Buffer", "empty", "let mut before = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 1003, "Buffer", "empty", "let mut after = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 1116, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 1172, "Direction", "Older", "(before.anchor, Direction::Older)");
  ("src/transcript_view/search_tests.rs", 1378, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 1469, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 1502, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 1667, "Buffer", "empty", "let mut found = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 1764, "Buffer", "empty", "let mut found = Buffer::empty(view.area);");
  ("src/transcript_view/search_tests.rs", 1767, "Buffer", "empty", "let mut reading = Buffer::empty(view.area);");
  ("src/transcript_view/search_tests.rs", 1775, "Position", "Latest", "(false, Position::Latest)");
  ("src/transcript_view/search_tests.rs", 1778, "Buffer", "empty", "let mut compact = Buffer::empty(view.area);");
  ("src/transcript_view/search_tests.rs", 1781, "Buffer", "empty", "view.render(view.area, &mut Buffer::empty(view.area), &cells);");
  ("src/transcript_view/search_tests.rs", 1786, "Buffer", "empty", "let mut restored = Buffer::empty(view.area);");
  ("src/transcript_view/search_tests.rs", 1803, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 1816, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 1826, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 1837, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 1879, "Position", "Latest", "assert_eq!(view.position, Position::Latest);");
  ("src/transcript_view/search_tests.rs", 1934, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 1951, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 2057, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 2091, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 2113, "Position", "Latest", "Position::Latest,");
  ("src/transcript_view/search_tests.rs", 2114, "Position", "Reading", "Position::Reading(Anchor {");
  ("src/transcript_view/search_tests.rs", 2123, "Buffer", "empty", "let mut before = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 2138, "Buffer", "empty", "let mut loading = Buffer::empty(area);");
  ("src/transcript_view/search_tests.rs", 2202, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/search_tests.rs", 2206, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/select_mode.rs", 207, "Position", "Latest", "if self.position == Position::Latest {");
  ("src/transcript_view/select_mode.rs", 265, "Position", "Latest", "if self.position == Position::Latest {");
  ("src/transcript_view/select_mode.rs", 641, "Position", "Latest", "&& matches!(self.position, Position::Latest)");
  ("src/transcript_view/select_mode.rs", 646, "Position", "Reading", "self.position = Position::Reading(Anchor { index, ..cursor });");
  ("src/transcript_view/select_mode_tests.rs", 25, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/select_mode_tests.rs", 85, "Position", "Reading", "assert!(matches!(view.position, Position::Reading(_)));");
  ("src/transcript_view/select_mode_tests.rs", 586, "Buffer", "empty", "let mut shrunk = Buffer::empty(area);");
  ("src/transcript_view/select_mode_tests.rs", 596, "Buffer", "empty", "let mut parked = Buffer::empty(parked_area);");
  ("src/transcript_view/select_mode_tests.rs", 600, "Buffer", "empty", "let mut active = Buffer::empty(parked_area);");
  ("src/transcript_view/select_mode_tests.rs", 607, "Buffer", "empty", "let mut narrowed = Buffer::empty(area);");
  ("src/transcript_view/select_mode_tests.rs", 643, "Position", "Latest", "assert_eq!(view.position, Position::Latest);");
  ("src/transcript_view/select_mode_tests.rs", 753, "Buffer", "empty", "view.render(narrow, &mut Buffer::empty(narrow), &cells);");
  ("src/transcript_view/select_mode_tests.rs", 755, "Buffer", "empty", "view.render(narrow, &mut Buffer::empty(narrow), &cells);");
  ("src/transcript_view/select_mode_tests.rs", 1136, "Buffer", "empty", "let mut footer_buffer = Buffer::empty(area);");
  ("src/transcript_view/selection.rs", 425, "Position", "Latest", "self.position = Position::Latest;");
  ("src/transcript_view/selection.rs", 429, "Position", "Latest", "if self.position == Position::Latest {");
  ("src/transcript_view/selection.rs", 432, "Position", "Reading", "if let Position::Reading(anchor) = self.position {");
  ("src/transcript_view/selection.rs", 446, "Position", "Reading", "self.position = Position::Reading(Anchor {");
  ("src/transcript_view/selection.rs", 870, "Position", "Latest", "self.position = Position::Latest;");
  ("src/transcript_view/selection.rs", 931, "Position", "Reading", "self.position = Position::Reading(next);");
  ("src/transcript_view/selection.rs", 1093, "Position", "Reading", "self.position = Position::Reading(Anchor {");
  ("src/transcript_view/selection_tests.rs", 119, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/selection_tests.rs", 296, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/selection_tests.rs", 352, "Position", "Reading", "Position::Reading(Anchor { row_bias: 1, .. })");
  ("src/transcript_view/snapshot.rs", 32, "Position", "Reading", "let (Some(snapshot), Position::Reading(anchor)) = (&self.held_reading, self.position)");
  ("src/transcript_view/snapshot.rs", 49, "Position", "Reading", "self.position = Position::Reading(Anchor {");
  ("src/transcript_view/snapshot.rs", 131, "Position", "Reading", "if matches!(self.position, Position::Reading(_)) && self.snapshot().is_none() {");
  ("src/transcript_view/snapshot.rs", 165, "Position", "Reading", "let Position::Reading(anchor) = self.position else {");
  ("src/transcript_view/snapshot.rs", 203, "Position", "Reading", "self.position = Position::Reading(Anchor { index, ..anchor });");
  ("src/transcript_view/source_cell_tests.rs", 141, "Buffer", "empty", "let mut expected = Buffer::empty(area);");
  ("src/transcript_view/source_cell_tests.rs", 153, "Buffer", "empty", "let mut actual = Buffer::empty(area);");
  ("src/transcript_view/source_cell_tests.rs", 210, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/source_cell_tests.rs", 213, "Buffer", "empty", "let mut restored_buffer = Buffer::empty(area);");
  ("src/transcript_view/source_cell_tests.rs", 239, "Buffer", "empty", "view.render(wide_area, &mut Buffer::empty(wide_area), &cells);");
  ("src/transcript_view/source_cell_tests.rs", 252, "Buffer", "empty", "let mut wide_buffer = Buffer::empty(wide_area);");
  ("src/transcript_view/source_cell_tests.rs", 258, "Buffer", "empty", "let mut actual = Buffer::empty(area);");
  ("src/transcript_view/source_cell_tests.rs", 267, "Buffer", "empty", "let mut expected = Buffer::empty(area);");
  ("src/transcript_view/source_cell_tests.rs", 284, "Buffer", "empty", "let mut restored = Buffer::empty(wide_area);");
  ("src/transcript_view/source_cell_tests.rs", 310, "Buffer", "empty", "let mut expected = Buffer::empty(area);");
  ("src/transcript_view/source_cell_tests.rs", 312, "Buffer", "empty", "let mut actual = Buffer::empty(area);");
  ("src/transcript_view/source_cell_tests.rs", 319, "Buffer", "empty", "let mut expected = Buffer::empty(area);");
  ("src/transcript_view/source_cell_tests.rs", 321, "Buffer", "empty", "let mut actual = Buffer::empty(area);");
  ("src/transcript_view/table_copy_tests.rs", 338, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/text_tabs_tests.rs", 25, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/text_tabs_tests.rs", 87, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/text_tabs_tests.rs", 108, "Buffer", "empty", "let mut restored_buffer = Buffer::empty(area);");
  ("src/transcript_view/text_tabs_tests.rs", 129, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/text_tabs_tests.rs", 153, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/text_tabs_tests.rs", 176, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/text_tests.rs", 58, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/text_tests.rs", 66, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/transcript_view/text_tests.rs", 92, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/text_tests.rs", 127, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/text_tests.rs", 156, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/transcript_view/text_tests.rs", 182, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/text_tests.rs", 203, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/text_tests.rs", 230, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/text_tests.rs", 323, "Buffer", "empty", "let mut original_buffer = Buffer::empty(narrow_area);");
  ("src/transcript_view/text_tests.rs", 324, "Buffer", "empty", "let mut restored_buffer = Buffer::empty(narrow_area);");
  ("src/transcript_view/text_tests.rs", 358, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/text_tests.rs", 465, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view/text_tests.rs", 571, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/transcript_view.rs", 185, "Position", "Latest", "position: Position::Latest,");
  ("src/transcript_view.rs", 248, "Position", "Reading", "let Position::Reading(anchor) = self.position else {");
  ("src/transcript_view.rs", 315, "Position", "Latest", "&& self.position != Position::Latest");
  ("src/transcript_view.rs", 372, "Position", "Reading", "&& let Position::Reading(mut anchor) = self.position");
  ("src/transcript_view.rs", 380, "Position", "Reading", "self.position = Position::Reading(anchor);");
  ("src/transcript_view.rs", 414, "Position", "Reading", "&& matches!(self.position, Position::Reading(_));");
  ("src/transcript_view.rs", 455, "Position", "Reading", "} else if matches!(self.position, Position::Reading(_))");
  ("src/transcript_view.rs", 699, "Position", "Reading", "|| !matches!(self.position, Position::Reading(_))");
  ("src/transcript_view.rs", 918, "Position", "Latest", "self.select_mode.is_none() && self.selection.is_none() && self.position == Position::Latest");
  ("src/transcript_view.rs", 945, "Position", "Reading", "self.position = Position::Reading(Anchor {");
  ("src/transcript_view.rs", 958, "Position", "Latest", "self.position = Position::Latest;");
  ("src/transcript_view.rs", 1020, "Position", "Latest", "self.position = Position::Latest;");
  ("src/transcript_view.rs", 1063, "Position", "Reading", "self.position = Position::Reading(Anchor {");
  ("src/transcript_view.rs", 1077, "Position", "Reading", "self.position = Position::Reading(Anchor {");
  ("src/transcript_view.rs", 1165, "Position", "Latest", "Position::Latest => self.bottom_start(cells),");
  ("src/transcript_view.rs", 1166, "Position", "Reading", "Position::Reading(anchor) => {");
  ("src/transcript_view.rs", 1171, "Position", "Reading", "self.position = Position::Reading(Anchor {");
  ("src/transcript_view_tests.rs", 59, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view_tests.rs", 93, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view_tests.rs", 497, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/transcript_view_tests.rs", 596, "Position", "Reading", "let Position::Reading(anchor) = view.position else {");
  ("src/transcript_view_tests.rs", 825, "Position", "Latest", "(TranscriptHistoryState::LoadingOlder, Position::Latest),");
  ("src/transcript_view_tests.rs", 866, "Position", "Latest", "assert_eq!(view.position, Position::Latest);");
  ("src/transcript_view_tests.rs", 902, "Position", "Latest", "Position::Latest,");
  ("src/transcript_view_tests.rs", 912, "Position", "Latest", "(Position::Latest, selected),");
  ("src/transcript_view_tests.rs", 1166, "Position", "Reading", "let Position::Reading(anchor) = view.position else {");
  ("src/transcript_view_tests.rs", 1170, "Position", "Reading", "assert_eq!(view.position, Position::Reading(anchor));");
  ("src/transcript_view_tests.rs", 1643, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/transcript_view_tests.rs", 2201, "Position", "Reading", "matches!(view.position, Position::Reading(anchor) if anchor.key == EntryKey::cell(cells.last().unwrap()))");
  ("src/tui/inline_image_history_tests.rs", 29, "Size", "new", "Size::new(/*width*/ 32, /*height*/ 8),");
  ("src/tui/inline_image_history_tests.rs", 30, "Position", "new", "Position::new(/*x*/ 0, /*y*/ 0),");
  ("src/tui/inline_image_history_tests.rs", 226, "Buffer", "empty", "&mut ratatui::buffer::Buffer::empty(viewport),");
  ("src/tui/link_pointer_tests.rs", 138, "Size", "new", "TuiEvent::Resize(ratatui::layout::Size::new(");
  ("src/tui/owned_screen_tests.rs", 132, "Buffer", "empty", "view.render(area, &mut Buffer::empty(area), &cells);");
  ("src/tui/owned_screen_tests.rs", 178, "Size", "new", ".apply(&mut tui, Size::new(/*width*/ 80, /*height*/ 24))");
  ("src/tui/owned_screen_tests.rs", 191, "Size", "new", "let owned = Rect::from(Size::new(/*width*/ 80, /*height*/ 24));");
  ("src/tui/owned_screen_tests.rs", 229, "Size", "new", "let resumed = Size::new(/*width*/ 100, /*height*/ 30);");
  ("src/tui/owned_screen_tests.rs", 368, "Size", "new", "let wide = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/tui/owned_screen_tests.rs", 378, "Size", "new", "let narrow = Size::new(/*width*/ 40, /*height*/ 24);");
  ("src/tui/screen_size_tests.rs", 11, "Size", "new", "let cached = Size::new(/*width*/ 120, /*height*/ 40);");
  ("src/tui/screen_size_tests.rs", 14, "Size", "new", "let resized = Size::new(/*width*/ 100, /*height*/ 30);");
  ("src/tui/screen_size_tests.rs", 35, "Size", "new", "let resize_size = Size::new(/*width*/ 120, /*height*/ 40);");
  ("src/tui/screen_size_tests.rs", 59, "Size", "new", "let resize_size = Size::new(backend_size.width, backend_size.height + 13);");
  ("src/tui/screen_size_tests.rs", 85, "Size", "new", ".resize(Size::new(backend_size.width + 16, backend_size.height))");
  ("src/tui/screen_size_tests.rs", 99, "Size", "new", "tui.terminal.last_known_screen_size = Size::new(/*width*/ 120, /*height*/ 40);");
  ("src/tui/scrollback.rs", 68, "Position", "new", "terminal.clear_after_position(Position::new(/*x*/ 0, viewport_top))?;");
  ("src/tui/scrollback_tests.rs", 155, "Size", "new", "Size::new(width, height),");
  ("src/tui/scrollback_tests.rs", 209, "Position", "new", "let cursor = Position::new(/*x*/ 7, /*y*/ 5);");
  ("src/tui/scrollback_tests.rs", 218, "Size", "new", "Size::new(width, height),");
  ("src/tui/scrollback_tests.rs", 257, "Size", "new", "let screen_size = Size::new(/*width*/ 24, /*height*/ 6);");
  ("src/tui/scrollback_tests.rs", 258, "Position", "new", "let cursor = Position::new(/*x*/ 7, /*y*/ 5);");
  ("src/tui/scrollback_tests.rs", 296, "Size", "new", "Size::new(width, height),");
  ("src/tui/scrollback_tests.rs", 315, "Position", "new", "let cursor = Position::new(/*x*/ 7, /*y*/ 5);");
  ("src/tui/scrollback_tests.rs", 324, "Size", "new", "Size::new(/*width*/ 24, /*height*/ 6),");
  ("src/tui/size_monitor.rs", 63, "Size", "new", "crossterm::terminal::window_size().map(|size| Size::new(size.columns, size.rows));");
  ("src/tui/size_monitor_tests.rs", 108, "Size", "new", "let initial = Size::new(/*width*/ 12, /*height*/ 4);");
  ("src/tui/size_monitor_tests.rs", 109, "Size", "new", "let resized = Size::new(/*width*/ 8, /*height*/ 4);");
  ("src/tui/size_monitor_tests.rs", 161, "Size", "new", "let initial = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/tui/size_monitor_tests.rs", 162, "Size", "new", "let newer = Size::new(/*width*/ 100, /*height*/ 30);");
  ("src/tui/size_monitor_tests.rs", 185, "Size", "new", "let initial = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/tui/size_monitor_tests.rs", 190, "Size", "new", "Ok(Size::new(/*width*/ 0, /*height*/ 0)),");
  ("src/tui/size_monitor_tests.rs", 205, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/tui/size_monitor_tests.rs", 233, "Size", "new", "let initial = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/tui/size_monitor_tests.rs", 234, "Size", "new", "let resized = Size::new(/*width*/ 40, /*height*/ 12);");
  ("src/tui/size_monitor_tests.rs", 258, "Size", "new", "let initial = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/tui/size_monitor_tests.rs", 266, "Size", "new", ".send((Ok(Size::new(/*width*/ 40, /*height*/ 12)), None))");
  ("src/tui/size_monitor_tests.rs", 288, "Size", "new", "let size = Size::new(/*width*/ 80, /*height*/ 24);");
  ("src/tui/test_support.rs", 22, "Size", "new", "make_test_tui_with_size(Size::new(/*width*/ 80, /*height*/ 24))");
  ("src/tui.rs", 1606, "Position", "new", "let clear_position = Position::new(/*x*/ 0, previous_area.y.min(area.y));");
  ("src/ui_tree/generated_tests.rs", 55, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/ui_tree/render/output_tests.rs", 21, "Size", "new", "let layout = tree.layout(Size::new(120, 4));");
  ("src/ui_tree/render/output_tests.rs", 32, "Size", "new", "let layout = tree.layout(Size::new(30, 1));");
  ("src/ui_tree/render/output_tests.rs", 63, "Size", "new", "let bounds = Size::new(10, 3);");
  ("src/ui_tree/render/output_tests.rs", 68, "Buffer", "empty", "let mut cells = Buffer::empty(area);");
  ("src/ui_tree/render/output_tests.rs", 75, "Buffer", "empty", "let mut fresh = Buffer::empty(area);");
  ("src/ui_tree/render/output_tests.rs", 95, "Buffer", "empty", "let mut linked = Buffer::empty(original);");
  ("src/ui_tree/render/output_tests.rs", 100, "Buffer", "empty", "let mut actual = Buffer::empty(Rect::new(0, 0, 8, 3));");
  ("src/ui_tree/render/output_tests.rs", 111, "Buffer", "empty", "let mut restored = Buffer::empty(original);");
  ("src/ui_tree/render/output_tests.rs", 126, "Buffer", "empty", "let mut before = Buffer::empty(area);");
  ("src/ui_tree/render/output_tests.rs", 127, "Buffer", "empty", "let mut after = Buffer::empty(area);");
  ("src/ui_tree/render.rs", 217, "Size", "default", "return Size::default();");
  ("src/ui_tree/render.rs", 222, "Size", "default", "return Size::default();");
  ("src/ui_tree/render.rs", 267, "Size", "new", "let mut measured = Size::new(0, total.min(height) as u16);");
  ("src/ui_tree/visual_fixture_tests.rs", 259, "Buffer", "empty", "let mut buffer = Buffer::empty(Rect::new(0, 0, 1, 1));");
  ("src/ui_tree/visual_fixture_tests.rs", 269, "Buffer", "empty", "let mut buffer = Buffer::empty(Rect::new(0, 0, 2, 1));");
  ("src/ui_tree/visual_fixture_tests.rs", 279, "Buffer", "empty", "let mut buffer = Buffer::empty(Rect::new(0, 0, 1, 2));");
  ("src/ui_tree/visual_fixture_tests.rs", 570, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/ui_tree/visual_fixture_tests.rs", 647, "Buffer", "empty", "let mut actual = Buffer::empty(area);");
  ("src/ui_tree/visual_fixture_tests.rs", 700, "Buffer", "empty", "let mut guard = Buffer::empty(surround);");
  ("src/ui_tree/visual_fixture_tests.rs", 704, "Position", "new", "if viewport.contains(Position::new(x, y)) {");
  ("src/ui_tree/visual_fixture_tests.rs", 718, "Buffer", "empty", "let blank = Buffer::empty(Rect::new(0, 0, 1, 1));");
  ("src/ui_tree/visual_fixture_tests.rs", 728, "Buffer", "empty", "let mut actual = Buffer::empty(Rect::new(0, 0, 1, 1));");
  ("src/ui_tree/visual_fixture_tests.rs", 944, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/ui_tree/visual_fixture_tests.rs", 991, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/ui_tree/visual_fixture_tests.rs", 1039, "Buffer", "empty", "let mut expected = Buffer::empty(area);");
  ("src/ui_tree/visual_fixture_tests.rs", 1059, "Buffer", "empty", "let mut expected = Buffer::empty(area);");
  ("src/ui_tree/visual_fixture_tests.rs", 1070, "Buffer", "empty", "let mut fresh = Buffer::empty(expected.area);");
  ("src/ui_tree/visual_fixture_tests.rs", 1085, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 69, "Size", "new", "assert_eq!(painted_rows(&row, Size::new(4, 1)), [expected]);");
  ("src/ui_tree_tests.rs", 108, "Size", "new", "insta::assert_snapshot!(painted_rows(&node, Size::new(40, 1)).join(\"\\n\"), @\"run printf  '%s'        `ok` now\");");
  ("src/ui_tree_tests.rs", 110, "Size", "new", "assert_eq!(narrow.measure(Size::new(5, 2)), Size::new(5, 2));");
  ("src/ui_tree_tests.rs", 110, "Size", "new", "assert_eq!(narrow.measure(Size::new(5, 2)), Size::new(5, 2));");
  ("src/ui_tree_tests.rs", 111, "Size", "new", "assert_eq!(painted_rows(&narrow, Size::new(5, 2)), [\"foo\", \"bar\"]);");
  ("src/ui_tree_tests.rs", 120, "Size", "new", "painted_rows(&node, Size::new(8, 2)),");
  ("src/ui_tree_tests.rs", 123, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(17, 1)), [\"last run  pending\"]);");
  ("src/ui_tree_tests.rs", 131, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(7, 2)), [\"ci-#12-\", \"#34567\"]);");
  ("src/ui_tree_tests.rs", 141, "Size", "new", "painted_rows(&node, Size::new(8, 2)),");
  ("src/ui_tree_tests.rs", 149, "Size", "new", "painted_rows(&node, Size::new(8, 3)),");
  ("src/ui_tree_tests.rs", 160, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(4, 2)), [\"a  b\"]);");
  ("src/ui_tree_tests.rs", 161, "Size", "new", "let bounds = Size::new(3, 2);");
  ("src/ui_tree_tests.rs", 163, "Size", "new", "assert_eq!(node.measure(bounds), Size::new(2, 2));");
  ("src/ui_tree_tests.rs", 176, "Size", "new", "let bounds = Size::new(width, 11);");
  ("src/ui_tree_tests.rs", 185, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 199, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 230, "Size", "new", "painted_rows(&mixed, Size::new(8, 2)),");
  ("src/ui_tree_tests.rs", 238, "Size", "new", "let bounds = Size::new(width, 20);");
  ("src/ui_tree_tests.rs", 243, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 245, "Buffer", "empty", "assert_eq!(buf[(2, 0)].style(), Buffer::empty(area)[(2, 0)].style());");
  ("src/ui_tree_tests.rs", 259, "Size", "new", "insta::assert_snapshot!(painted_rows(&node, Size::new(5, 3)).join(\"\\n\"), @\"aa bb\\ncc d\xe2\x80\xa6\\nok\");");
  ("src/ui_tree_tests.rs", 261, "Size", "new", "painted_rows(&node, Size::new(8, 3)),");
  ("src/ui_tree_tests.rs", 264, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(5, 1)), [\"aa b\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 265, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(3, 2)), [\"aa\", \"bb\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 267, "Size", "new", "assert_eq!(painted_rows(&word, Size::new(4, 3)), [\"1234\", \"567\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 269, "Size", "new", "assert_eq!(painted_rows(&job, Size::new(3, 2)), [\"job\", \"-1\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 294, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(3, 1)), [\"X\xe2\x80\xa6\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 295, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(3, 2)), [\"X\xe2\x80\xa6B\", \"C\"]);");
  ("src/ui_tree_tests.rs", 296, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(4, 2)), [\"X YB\", \"C\"]);");
  ("src/ui_tree_tests.rs", 305, "Size", "new", "let bounds = Size::new(3, 3);");
  ("src/ui_tree_tests.rs", 306, "Size", "new", "assert_eq!(node.measure(bounds), Size::new(2, 1));");
  ("src/ui_tree_tests.rs", 322, "Size", "new", "assert_eq!(painted_rows(&row, Size::new(9, 1)), [\"A  B\"]);");
  ("src/ui_tree_tests.rs", 325, "Size", "new", "assert_eq!(painted_rows(&block, Size::new(9, 3)), [\"A\", \"B\"]);");
  ("src/ui_tree_tests.rs", 331, "Size", "new", "let bounds = Size::new(5, 4);");
  ("src/ui_tree_tests.rs", 342, "Size", "new", "painted_rows(&tree(row.clone()), Size::new(2, 3)),");
  ("src/ui_tree_tests.rs", 360, "Size", "new", "let bounds = Size::new(8, 3);");
  ("src/ui_tree_tests.rs", 397, "Size", "new", "painted_rows(&node, Size::new(width, 4)),");
  ("src/ui_tree_tests.rs", 403, "Size", "new", "assert_eq!(painted_rows(&clipped, Size::new(5, 1)), [\"abcd\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 446, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 522, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 540, "Size", "new", "assert_eq!(painted_rows(&tree(json!(\"\xef\xbd\xb6\xef\xbe\x9e\")), Size::new(2, 1)), [\"\xef\xbd\xb6\xef\xbe\x9e\"]);");
  ("src/ui_tree_tests.rs", 547, "Size", "new", "assert_eq!(painted_rows(&row, Size::new(width, 1)), [expected]);");
  ("src/ui_tree_tests.rs", 550, "Size", "new", "assert_eq!(painted_rows(&wide, Size::new(4, 1)), [\"a\xe7\x95\x8c\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 573, "Buffer", "with_lines", "let expected = Buffer::with_lines([expected]);");
  ("src/ui_tree_tests.rs", 574, "Buffer", "empty", "let mut buf = Buffer::empty(expected.area);");
  ("src/ui_tree_tests.rs", 588, "Size", "new", "assert_eq!(painted_rows(&invisible, Size::new(1, 1)), [\"\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 593, "Size", "new", "assert_eq!(painted_rows(&tree, Size::new(4, 1)), [\"ok \xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 601, "Size", "new", "painted_rows(&text, Size::new(MAX_TEXT_BYTES as u16, 1)),");
  ("src/ui_tree_tests.rs", 663, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 673, "Buffer", "empty", "let mut buffer = Buffer::empty(clipped);");
  ("src/ui_tree_tests.rs", 700, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 807, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 828, "Size", "new", "painted_rows(&node, Size::new(40, 1)),");
  ("src/ui_tree_tests.rs", 850, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 881, "Size", "new", "painted_rows(&node, Size::new(10, 1)),");
  ("src/ui_tree_tests.rs", 887, "Position", "ORIGIN", "let area = Rect::from((ratatui::layout::Position::ORIGIN, bounds));");
  ("src/ui_tree_tests.rs", 888, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 923, "Size", "new", "assert_eq!(node.measure(Size::new(4, 8)), Size::new(4, 4));");
  ("src/ui_tree_tests.rs", 923, "Size", "new", "assert_eq!(node.measure(Size::new(4, 8)), Size::new(4, 4));");
  ("src/ui_tree_tests.rs", 925, "Size", "new", "assert_eq!(wide.measure(Size::new(3, 1)), Size::new(2, 1));");
  ("src/ui_tree_tests.rs", 925, "Size", "new", "assert_eq!(wide.measure(Size::new(3, 1)), Size::new(2, 1));");
  ("src/ui_tree_tests.rs", 926, "Size", "new", "assert_eq!(painted_rows(&wide, Size::new(3, 1)), [\"a\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 933, "Size", "new", "let bounds = Size::new(3, 5);");
  ("src/ui_tree_tests.rs", 935, "Size", "new", "assert_eq!(spaced.measure(bounds), Size::new(2, 4));");
  ("src/ui_tree_tests.rs", 944, "Size", "new", "assert_eq!(painted_rows(&compact, Size::new(8, 1)), [\"ab cd ef\"]);");
  ("src/ui_tree_tests.rs", 967, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 982, "Size", "new", "let bounds = Size::new(1, 2);");
  ("src/ui_tree_tests.rs", 986, "Size", "new", "assert_eq!(painted_rows(&tree(nested.clone()), Size::new(1, 1)), [\"A\"]);");
  ("src/ui_tree_tests.rs", 1000, "Size", "new", "let wide = Size::new(20, 4);");
  ("src/ui_tree_tests.rs", 1001, "Size", "new", "assert_eq!(node.measure(wide), Size::new(10, 3));");
  ("src/ui_tree_tests.rs", 1008, "Size", "new", "painted_rows(&node, Size::new(7, 5)),");
  ("src/ui_tree_tests.rs", 1014, "Size", "new", "assert_eq!(painted_rows(&clipped, Size::new(5, 3)), [\"a\", \"\", \"\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 1023, "Size", "new", "let rows = painted_rows(&node, Size::new(10, 5));");
  ("src/ui_tree_tests.rs", 1036, "Size", "new", "assert_eq!(nulls.measure(Size::new(10, 4)), Size::default());");
  ("src/ui_tree_tests.rs", 1036, "Size", "default", "assert_eq!(nulls.measure(Size::new(10, 4)), Size::default());");
  ("src/ui_tree_tests.rs", 1042, "Size", "new", "let bounds = Size::new(8, 6);");
  ("src/ui_tree_tests.rs", 1077, "Size", "new", "assert_eq!(full.measure(bounds), Size::new(2, 4));");
  ("src/ui_tree_tests.rs", 1079, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 1101, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(3, 3)), [\"a\", \"\", \"b\"]);");
  ("src/ui_tree_tests.rs", 1102, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(8, 2)), [\"a  b\"]);");
  ("src/ui_tree_tests.rs", 1112, "Size", "new", "painted_rows(&node, Size::new(7, 3)),");
  ("src/ui_tree_tests.rs", 1119, "Size", "new", "assert_eq!(painted_rows(&clipped, Size::new(3, 3)), [\"ab\xe2\x80\xa6\", \"\", \"  \xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 1127, "Size", "new", "let text = painted_rows(&node, Size::new(20, 2));");
  ("src/ui_tree_tests.rs", 1165, "Size", "new", "let wide = Size::new(20, 2);");
  ("src/ui_tree_tests.rs", 1166, "Size", "new", "assert_eq!(node.measure(wide), Size::new(20, 1));");
  ("src/ui_tree_tests.rs", 1168, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(13, 2)), [\"\xe7\x95\x8c git 75% 2k\"]);");
  ("src/ui_tree_tests.rs", 1170, "Size", "new", "painted_rows(&node, Size::new(12, 3)),");
  ("src/ui_tree_tests.rs", 1183, "Size", "new", "painted_rows(&node, Size::new(8, 3))");
  ("src/ui_tree_tests.rs", 1207, "Size", "new", "let bounds = Size::new(8, 1);");
  ("src/ui_tree_tests.rs", 1211, "Size", "new", "painted_rows(&node, Size::new(8, 3)),");
  ("src/ui_tree_tests.rs", 1222, "Size", "new", "[row, outer].map(|row| painted_rows(&tree(row), Size::new(10, 1)).join(\"\\n\"))");
  ("src/ui_tree_tests.rs", 1235, "Size", "new", "let size = Size::new(5, 2);");
  ("src/ui_tree_tests.rs", 1236, "Size", "default", "assert_eq!(row(json!(\"\\n\")).measure(size), Size::default());");
  ("src/ui_tree_tests.rs", 1239, "Size", "new", "Size::new(0, 1)");
  ("src/ui_tree_tests.rs", 1242, "Size", "new", "painted_rows(&row(json!(\"abcdef\")), Size::new(3, 1)),");
  ("src/ui_tree_tests.rs", 1247, "Size", "new", "painted_rows(&link, Size::new(7, 1)),");
  ("src/ui_tree_tests.rs", 1267, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(5, 1)), [\"\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 1268, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(5, 2)), [\"\", \"\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 1284, "Size", "new", "Size::new(0, 1)");
  ("src/ui_tree_tests.rs", 1286, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 1309, "Size", "new", "assert_eq!(node.measure(area.as_size()), Size::new(expected, 1));");
  ("src/ui_tree_tests.rs", 1310, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 1328, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 1355, "Size", "new", "painted_rows(&node, Size::new(8, 3)),");
  ("src/ui_tree_tests.rs", 1364, "Size", "new", "let size = Size::new(12, 1);");
  ("src/ui_tree_tests.rs", 1374, "Size", "new", "let bounds = Size::new(10, 1);");
  ("src/ui_tree_tests.rs", 1402, "Size", "new", "insta::assert_snapshot!(painted_rows(&node, Size::new(14, 1)).join(\"\\n\"), @\"A  B C  D E  F\");");
  ("src/ui_tree_tests.rs", 1414, "Size", "new", "(Size::new(6, 2), vec![(\">12345\", 1..6), (\" 67\", 1..3)]),");
  ("src/ui_tree_tests.rs", 1415, "Size", "new", "(Size::new(4, 2), vec![(\">12\xe2\x80\xa6\", 1..3), (\" 67\", 1..3)]),");
  ("src/ui_tree_tests.rs", 1416, "Size", "new", "(Size::new(6, 1), vec![(\">1234\xe2\x80\xa6\", 1..5)]),");
  ("src/ui_tree_tests.rs", 1437, "Size", "new", "painted_rows(&node, Size::new(10, 4)),");
  ("src/ui_tree_tests.rs", 1452, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(6, 2)), [\"aa-  !\", \"bb\"]);");
  ("src/ui_tree_tests.rs", 1471, "Size", "new", "let lines = painted_rows(&node, Size::new(width, 4));");
  ("src/ui_tree_tests.rs", 1495, "Buffer", "empty", "let mut buffer = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 1520, "Size", "new", "painted_rows(&node, Size::new(10, 3)),");
  ("src/ui_tree_tests.rs", 1535, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(2, 3)), expected);");
  ("src/ui_tree_tests.rs", 1554, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(width, 2)), expected);");
  ("src/ui_tree_tests.rs", 1563, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(8, 1)), [\"abcde\xe2\x80\xa6 !\"]);");
  ("src/ui_tree_tests.rs", 1564, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(3, 1)), [\"\xe2\x80\xa6 !\"]);");
  ("src/ui_tree_tests.rs", 1565, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(1, 1)), [\"\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 1575, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(5, 1)), [\"   ok\"]);");
  ("src/ui_tree_tests.rs", 1576, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(2, 1)), [\"ok\"]);");
  ("src/ui_tree_tests.rs", 1587, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(1, 3)), [\"A\", \"\"]);");
  ("src/ui_tree_tests.rs", 1600, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(1, 1)), [\"A\"]);");
  ("src/ui_tree_tests.rs", 1614, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(4, 1)), [\" \xe7\x95\x8c\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 1615, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(4, 2)), [\"  \xe7\x95\x8c\", \"1234\"]);");
  ("src/ui_tree_tests.rs", 1627, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(4, 1)), [\" \xe7\x95\x8c\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 1640, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 1661, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 1680, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(4, 2)), [\"  A\", \"\"]);");
  ("src/ui_tree_tests.rs", 1681, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(4, 1)), [\"  A\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 1701, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 1740, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 1765, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 1784, "Size", "new", "assert_eq!(node.prepare().measure(Size::new(8, 3)), Size::default());");
  ("src/ui_tree_tests.rs", 1784, "Size", "default", "assert_eq!(node.prepare().measure(Size::new(8, 3)), Size::default());");
  ("src/ui_tree_tests.rs", 1802, "Size", "new", "insta::assert_snapshot!(painted_rows(&node, Size::new(10, 3)).join(\"\\n\"), @\"A    B   C\");");
  ("src/ui_tree_tests.rs", 1803, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(7, 3)), [\"A  B  C\"]);");
  ("src/ui_tree_tests.rs", 1804, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(4, 3)), [\"A  B\", \"\", \"   C\"]);");
  ("src/ui_tree_tests.rs", 1806, "Size", "new", "assert_eq!(painted_rows(&row, Size::new(8, 1)), [\"ab   \xe7\x95\x8c\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 1814, "Size", "new", "painted_rows(&tree(col.clone()), Size::new(8, 8)),");
  ("src/ui_tree_tests.rs", 1819, "Size", "new", "painted_rows(&row, Size::new(8, 6)),");
  ("src/ui_tree_tests.rs", 1822, "Size", "new", "assert_eq!(painted_rows(&row, Size::new(8, 3)), [\"A1\", \" 2\", \" 3\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 1825, "Size", "new", "assert_eq!(painted_rows(&huge, Size::new(8, 3)), [\"A1\", \"\", \"\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 1834, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 1847, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(2, 1)), [\"\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 1848, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(3, 1)), [\"\xe7\x95\x8c\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 1857, "Size", "new", "painted_rows(&node, Size::new(2, 6)),");
  ("src/ui_tree_tests.rs", 1868, "Size", "new", "painted_rows(&node, Size::new(2, 6)),");
  ("src/ui_tree_tests.rs", 1879, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 1888, "Size", "new", "insta::assert_snapshot!(painted_rows(&node,Size::new(6,3)).join(\"\\n\"), @\"A ok B\");");
  ("src/ui_tree_tests.rs", 1889, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(4, 3)), [\"A\", \" ok\", \"B\"]);");
  ("src/ui_tree_tests.rs", 1893, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(7, 1)), [\"a a b c\"]);");
  ("src/ui_tree_tests.rs", 1897, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(3, 1)), [\"  X\"]);");
  ("src/ui_tree_tests.rs", 1934, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 1957, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 1983, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 2053, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 2073, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(5, 1)), [\"A\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 2074, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(6, 1)), [\"A ok B\"]);");
  ("src/ui_tree_tests.rs", 2076, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(8, 1)), [\" A B\"]);");
  ("src/ui_tree_tests.rs", 2088, "Size", "new", "assert_eq!(painted_rows(&footer, Size::new(width, 1)), [expected]);");
  ("src/ui_tree_tests.rs", 2089, "Size", "new", "assert_eq!(painted_rows(&clamped, Size::new(width, 2)), [expected]);");
  ("src/ui_tree_tests.rs", 2096, "Size", "new", "assert_eq!(painted_rows(&tree(badge.clone()), Size::new(3, 1)), [\" \xe7\x95\x8c\"]);");
  ("src/ui_tree_tests.rs", 2098, "Size", "new", "assert_eq!(painted_rows(&row, Size::new(4, 1)), [\"A \xe7\x95\x8c\"]);");
  ("src/ui_tree_tests.rs", 2099, "Size", "new", "assert_eq!(painted_rows(&row, Size::new(3, 1)), [\"A\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 2114, "Size", "new", "assert_eq!(painted_rows(&list, Size::new(8, 3)), expected);");
  ("src/ui_tree_tests.rs", 2127, "Size", "new", "painted_rows(&list, Size::new(10, 4)),");
  ("src/ui_tree_tests.rs", 2146, "Size", "new", "insta::assert_snapshot!(painted_rows(&list, Size::new(9, 2)).join(\"\\n\"), @\" \xe2\x80\xa2 a    c\\n   b    d\");");
  ("src/ui_tree_tests.rs", 2156, "Size", "new", "assert_eq!(painted_rows(&row, Size::new(width, 2)), [expected, \"d\"]);");
  ("src/ui_tree_tests.rs", 2162, "Size", "new", "painted_rows(&row, Size::new(8, 2)),");
  ("src/ui_tree_tests.rs", 2178, "Size", "new", "painted_rows(&list, Size::new(10, 5)),");
  ("src/ui_tree_tests.rs", 2190, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 2232, "Size", "new", "assert_eq!(painted_rows(&list, Size::new(8, 3)), expected);");
  ("src/ui_tree_tests.rs", 2243, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 2256, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(7, 1)), [\"1.  ok\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 2274, "Buffer", "empty", "let mut buf = Buffer::empty(area);");
  ("src/ui_tree_tests.rs", 2299, "Size", "new", "assert_eq!(painted_rows(&group, Size::new(7, 1)), [\"\xe2\x97\x8f\xe2\x97\x8b\xe2\x97\x8c\xe2\x86\x91\xe2\x86\x93\xe2\x86\x90\xe2\x86\x92\"]);");
  ("src/ui_tree_tests.rs", 2302, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(4, 2)), [\"AB\", \"</>\"]);");
  ("src/ui_tree_tests.rs", 2305, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(3, 1)), [\"AB\xe2\x86\x92\"]);");
  ("src/ui_tree_tests.rs", 2312, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(12, 1)), [expected]);");
  ("src/ui_tree_tests.rs", 2340, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(4, 1)), [\"A\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 2341, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(5, 1)), [\"A</>B\"]);");
  ("src/ui_tree_tests.rs", 2344, "Size", "new", "assert_eq!(painted_rows(&node, Size::new(3, 1)), [\"\xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 2346, "Size", "new", "assert_eq!(painted_rows(&badge, Size::new(5, 1)), [\" A \xe2\x80\xa6\"]);");
  ("src/ui_tree_tests.rs", 2347, "Size", "new", "assert_eq!(painted_rows(&badge, Size::new(6, 1)), [\" A </>\"]);");
  ("src/ui_tree_tests.rs", 2403, "Size", "new", "let (size, visits) = super::render::counted_layout(|| tree.measure(Size::new(20, 3)));");
  ("src/ui_tree_tests.rs", 2422, "Size", "new", "let (size, visits) = super::render::counted_layout(|| tree.measure(Size::new(4, 3)));");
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

(* Negative probes for the round eighty-two
   production fix.  Upstream async_question_reply.rs
   lines 71 and 75: parse first trims the whole text
   and then trims the request after the last IDE
   context marker, both Rust str::trim (Unicode
   White_Space).  The replica strip_ide_prefix in
   Codex_startup_reply_reasoning_model_usage_surface
   used OCaml String.trim (ASCII only) for both, so
   NBSP/ideographic-space padding kept the IDE
   prefix from matching at all and survived around
   the extracted request and around plain text.
   Both now use
   Codex_markdown_table_render.trim_whitespace. *)
let strip_ide_prefix_unicode_trim_pin =
  let nbsp = "\xc2\xa0" and ideo = "\xe3\x80\x80" in
  let module S =
    Codex_startup_reply_reasoning_model_usage_surface
  in
  S.strip_ide_prefix
    (nbsp ^ "# Context from my IDE setup:\nOpen files"
   ^ "\n## My request for Codex:\n" ^ ideo
   ^ "answer envelope" ^ nbsp)
  = Some "answer envelope"
  && S.strip_ide_prefix (ideo ^ "plain" ^ nbsp)
     = Some "plain"
  && S.strip_ide_prefix (nbsp ^ ideo) = Some ""
  && S.strip_ide_prefix
       "# Context from my IDE setup:\nno marker"
     = None

let buffer_text_markdown_render_ui_tree_pin =
  List.length embodied_entries = 704
  && count_kind "Buffer" = 317
  && count_kind "Size" = 197
  && count_kind "Position" = 92
  && count_kind "Text" = 57
  && count_kind "Direction" = 34
  && count_kind "Frame" = 6
  && count_kind "Borders" = 1
  && count_kind "Margin" = 0
  && List.length distinct_files = 76
  && count_head "Buffer" "empty" = 313
  && count_head "Size" "new" = 192
  && count_head "Position" "Reading" = 56
  && count_head "Text" "from_iter" = 30
  && count_head "Position" "Latest" = 25
  && (match embodied_entries with
      | (path, line, kind, head, _) :: _ ->
          path = "src/markdown_render_tests.rs"
          && line = 146 && kind = "Text"
          && head = "default"
      | [] -> false)
  && (match List.nth embodied_entries 703 with
      | path, line, kind, head, _ ->
          path = "src/ui_tree_tests.rs" && line = 2422
          && kind = "Size" && head = "new"
      | exception _ -> false)
  && strip_ide_prefix_unicode_trim_pin
