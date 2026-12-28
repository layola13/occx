(* Widget-layout occurrence semantics surface: fifth
   and final embodied chunk of the census opened round
   seventy-six (new caliber, own sequence; not residual
   of the closed inline-test, attribute, key-code,
   AppEvent or render-style occurrence sequences, and
   not spliced onto their curves).  Census definition:
   every textual occurrence matching regex
   (?<![A-Za-z0-9_])(Line|Paragraph|Layout|Constraint|
   Rect|Block|Alignment)::([A-Za-z_]+) in .rs files
   under upstream codex-rs/tui (src + tests) at
   52baeae, ordered by path components, then line, then
   column.  Denominator 2,998 occurrences in 443 files
   across 35 kind::head pairs (Line 1,510, Rect 1,094,
   Paragraph 221, Constraint 79, Layout 57, Alignment
   25, Block 12).  Exclusions, by definition: Style/
   Span/Modifier/Color heads (closed render-style
   sequence), method-chain widget styling/layout
   without a named head, and widget values built
   without a named Line/Paragraph/Layout/Constraint/
   Rect/Block/Alignment head; textual matches inside
   comments or strings, and same-named local types,
   count as occurrences because the caliber is textual.
   This chunk embodies occurrences 2,801..2,998
   (src/transcript_view/text_tests.rs:179 Rect::new ..
   tests/suite/vt100_live_commit.rs:10 Rect::new;
   Rect 112, Line 78, Paragraph 8; most frequent
   Rect::new 103, Line::from 75, Paragraph::new 8)
   across 25 files, each entry carrying source, line,
   kind, head and trimmed source line.  Embodied
   2,998, residual 0 of 2,998; the widget-layout
   occurrence sequence is closed.
   No cross-track sums; this ledger counts widget/
   layout branch occurrences only and says nothing
   about correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/transcript_view/text_tests.rs", 179, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/text_tests.rs", 202, "Rect", "new", "let area = Rect::new(/*x*/ 2, /*y*/ 1, width, /*height*/ 9);");
  ("src/transcript_view/text_tests.rs", 227, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/text_tests.rs", 245, "Line", "default", "let mut line = HyperlinkLine::new(Line::default().right_aligned());");
  ("src/transcript_view/text_tests.rs", 295, "Line", "from", "let mut source = HyperlinkLine::new(Line::from(\"alpha \".green()));");
  ("src/transcript_view/text_tests.rs", 320, "Rect", "new", "let narrow_area = Rect::new(");
  ("src/transcript_view/text_tests.rs", 355, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/text_tests.rs", 462, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/text_tests.rs", 565, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/turn_details.rs", 74, "Line", "from", "let line = Line::from(format!(\"      {label}\")).dim();");
  ("src/transcript_view/turn_tip.rs", 55, "Rect", "new", "(self.tail_visible && !self.visible.is_empty() && y < area.bottom()).then_some(Rect::new(");
  ("src/transcript_view.rs", 187, "Rect", "default", "loading_area: Rect::default(),");
  ("src/transcript_view.rs", 198, "Rect", "default", "area: Rect::default(),");
  ("src/transcript_view.rs", 199, "Rect", "default", "rows_area: Rect::default(),");
  ("src/transcript_view.rs", 437, "Line", "from", "crate::footer_hint::first_fitting_line(labels.map(Line::from), area.width);");
  ("src/transcript_view.rs", 463, "Rect", "new", "body = Rect::new(area.x, area.y + 1, area.width, area.height - 1);");
  ("src/transcript_view.rs", 475, "Rect", "new", "let header_area = Rect::new(area.x, area.y, area.width, /*height*/ 1);");
  ("src/transcript_view.rs", 621, "Rect", "new", "Rect::new(");
  ("src/transcript_view.rs", 683, "Rect", "positions", "for point in areas.iter().copied().flat_map(Rect::positions) {");
  ("src/transcript_view.rs", 749, "Rect", "new", "area: Rect::new(");
  ("src/transcript_view_tests.rs", 58, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/transcript_view_tests.rs", 89, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view_tests.rs", 496, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, /*width*/ 20, rows);");
  ("src/transcript_view_tests.rs", 1208, "Line", "from", ".map(|row| Line::from(format!(\"version {version} row {row}\")))");
  ("src/transcript_view_tests.rs", 1640, "Rect", "new", "let area = Rect::new(");
  ("src/tui/inline_image_history_tests.rs", 51, "Rect", "new", "area: Rect::new(/*x*/ 0, y, /*width*/ 2, /*height*/ 1),");
  ("src/tui/inline_image_history_tests.rs", 60, "Rect", "new", "let viewport = Rect::new(");
  ("src/tui/inline_image_history_tests.rs", 67, "Line", "from", "Line::from(\"unsent [Image #1]\").render(");
  ("src/tui/inline_image_history_tests.rs", 68, "Rect", "new", "Rect::new(");
  ("src/tui/inline_image_history_tests.rs", 99, "Line", "from", ".map(|index| Line::from(format!(\"streamed response {index}\")))");
  ("src/tui/inline_image_history_tests.rs", 134, "Line", "from", "Line::from(\"unsent [Image #1]\").render(");
  ("src/tui/inline_image_history_tests.rs", 135, "Rect", "new", "Rect::new(");
  ("src/tui/inline_image_history_tests.rs", 166, "Line", "from", "lines: plain_hyperlink_lines(vec![Line::from(\"streamed response\")]),");
  ("src/tui/inline_image_history_tests.rs", 183, "Rect", "new", "let viewport = Rect::new(");
  ("src/tui/inline_image_history_tests.rs", 198, "Rect", "new", "let viewport = Rect::new(");
  ("src/tui/inline_image_history_tests.rs", 217, "Rect", "new", "let viewport = Rect::new(");
  ("src/tui/inline_image_history_tests.rs", 244, "Rect", "new", "Rect::new(");
  ("src/tui/inline_image_history_tests.rs", 250, "Rect", "new", "Rect::new(");
  ("src/tui/inline_image_history_tests.rs", 256, "Rect", "new", "Rect::new(");
  ("src/tui/job_control.rs", 134, "Rect", "new", "let viewport = Rect::new(");
  ("src/tui/job_control.rs", 227, "Rect", "from", "terminal.set_viewport_area(Rect::from(screen_size));");
  ("src/tui/owned_screen_tests.rs", 77, "Rect", "new", "let inline = Rect::new(");
  ("src/tui/owned_screen_tests.rs", 122, "Rect", "new", "let area = Rect::new(");
  ("src/tui/owned_screen_tests.rs", 191, "Rect", "from", "let owned = Rect::from(Size::new(/*width*/ 80, /*height*/ 24));");
  ("src/tui/owned_screen_tests.rs", 239, "Rect", "from", "(true, Rect::from(resumed), Some(inline)),");
  ("src/tui/owned_screen_tests.rs", 261, "Rect", "default", "super::job_control::PreparedResumeAction::RealignViewport(Rect::default())");
  ("src/tui/scrollback_tests.rs", 65, "Rect", "new", "terminal.set_viewport_area(Rect::new(");
  ("src/tui/scrollback_tests.rs", 93, "Line", "from", "vec![Line::from(\"new-history-row\")],");
  ("src/tui/scrollback_tests.rs", 125, "Rect", "new", "terminal.set_viewport_area(Rect::new(");
  ("src/tui/scrollback_tests.rs", 185, "Rect", "new", "terminal.set_viewport_area(Rect::new(");
  ("src/tui/size_monitor_tests.rs", 146, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, size.width, size.height);");
  ("src/tui/size_monitor_tests.rs", 150, "Paragraph", "new", "Paragraph::new(\"alpha beta\")");
  ("src/tui.rs", 222, "Rect", "new", "Rect::new(");
  ("src/tui.rs", 252, "Line", "from", "tui.insert_history_lines(vec![Line::from(\"committed stream line\")]);");
  ("src/tui.rs", 1402, "Rect", "new", "self.terminal.set_viewport_area(ratatui::layout::Rect::new(");
  ("src/tui_panic_tests.rs", 148, "Rect", "new", "tui.terminal.set_viewport_area(Rect::new(");
  ("src/ui_tree/generated_tests.rs", 60, "Rect", "new", "let larger = Rect::new(0, 0, area.width, area.height + 4);");
  ("src/ui_tree/generated_tests.rs", 92, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/ui_tree/render/output.rs", 131, "Rect", "new", "mark_hyperlink_cells(buf, Rect::new(x, row.y, cells, 1), href);");
  ("src/ui_tree/render/output_tests.rs", 64, "Rect", "new", "let area = Rect::new(0, 0, 10, 2);");
  ("src/ui_tree/render/output_tests.rs", 94, "Rect", "new", "let original = Rect::new(0, 0, 4, 1);");
  ("src/ui_tree/render/output_tests.rs", 99, "Rect", "new", "let area = Rect::new(2, 1, 4, 1);");
  ("src/ui_tree/render/output_tests.rs", 100, "Rect", "new", "let mut actual = Buffer::empty(Rect::new(0, 0, 8, 3));");
  ("src/ui_tree/render/output_tests.rs", 123, "Rect", "new", "let area = Rect::new(0, 0, 4, 1);");
  ("src/ui_tree/visual_fixture_tests.rs", 259, "Rect", "new", "let mut buffer = Buffer::empty(Rect::new(0, 0, 1, 1));");
  ("src/ui_tree/visual_fixture_tests.rs", 269, "Rect", "new", "let mut buffer = Buffer::empty(Rect::new(0, 0, 2, 1));");
  ("src/ui_tree/visual_fixture_tests.rs", 279, "Rect", "new", "let mut buffer = Buffer::empty(Rect::new(0, 0, 1, 2));");
  ("src/ui_tree/visual_fixture_tests.rs", 403, "Rect", "new", "let expected = expected_buffer(&id, Rect::new(0, 0, width, height), &variant);");
  ("src/ui_tree/visual_fixture_tests.rs", 646, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/ui_tree/visual_fixture_tests.rs", 698, "Rect", "new", "let viewport = Rect::new(2, 1, actual.area.width, actual.area.height);");
  ("src/ui_tree/visual_fixture_tests.rs", 699, "Rect", "new", "let surround = Rect::new(0, 0, viewport.right() + 2, viewport.bottom() + 1);");
  ("src/ui_tree/visual_fixture_tests.rs", 718, "Rect", "new", "let blank = Buffer::empty(Rect::new(0, 0, 1, 1));");
  ("src/ui_tree/visual_fixture_tests.rs", 728, "Rect", "new", "let mut actual = Buffer::empty(Rect::new(0, 0, 1, 1));");
  ("src/ui_tree/visual_fixture_tests.rs", 949, "Rect", "new", "let area = Rect::new(0, 0, width, reference_height);");
  ("src/ui_tree/visual_fixture_tests.rs", 955, "Rect", "new", "let shorter = Rect::new(0, 0, width, height);");
  ("src/ui_tree/visual_fixture_tests.rs", 989, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/ui_tree/visual_fixture_tests.rs", 1009, "Rect", "new", "let alternate = Rect::new(0, 0, width + 2, height + 1);");
  ("src/ui_tree/visual_fixture_tests.rs", 1038, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/ui_tree/visual_fixture_tests.rs", 1058, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/ui_tree/visual_fixture_tests.rs", 1090, "Rect", "new", "let alternate = Rect::new(0, 0, area.width + 2, area.height + 1);");
  ("src/ui_tree/visual_fixture_tests.rs", 1094, "Rect", "new", "Rect::new(0, 0, area.width, alternate.height),");
  ("src/ui_tree_tests.rs", 183, "Rect", "new", "let area = Rect::new(0, 0, 11, 1);");
  ("src/ui_tree_tests.rs", 195, "Rect", "new", "let area = Rect::new(0, 0, 1, 1);");
  ("src/ui_tree_tests.rs", 241, "Rect", "new", "let area = Rect::new(0, 0, 18, 1);");
  ("src/ui_tree_tests.rs", 422, "Rect", "new", "let area = Rect::new(0, 0, 6, 1);");
  ("src/ui_tree_tests.rs", 519, "Rect", "new", "let area = Rect::new(");
  ("src/ui_tree_tests.rs", 660, "Rect", "new", "let area = Rect::new(");
  ("src/ui_tree_tests.rs", 697, "Rect", "new", "let area = Rect::new(");
  ("src/ui_tree_tests.rs", 802, "Rect", "new", "let area = Rect::new(");
  ("src/ui_tree_tests.rs", 847, "Rect", "new", "let area = Rect::new(");
  ("src/ui_tree_tests.rs", 887, "Rect", "from", "let area = Rect::from((ratatui::layout::Position::ORIGIN, bounds));");
  ("src/ui_tree_tests.rs", 966, "Rect", "new", "let area = Rect::new(0, 0, 3, 3);");
  ("src/ui_tree_tests.rs", 1074, "Rect", "new", "let area = Rect::new(0, 0, 8, 4);");
  ("src/ui_tree_tests.rs", 1274, "Rect", "new", "let area = Rect::new(0, 0, 8, 2);");
  ("src/ui_tree_tests.rs", 1302, "Rect", "new", "let area = Rect::new(0, 0, 8, 1);");
  ("src/ui_tree_tests.rs", 1322, "Rect", "new", "let area = Rect::new(0, 0, 8, 1);");
  ("src/ui_tree_tests.rs", 1492, "Rect", "new", "let area = Rect::new(");
  ("src/ui_tree_tests.rs", 1639, "Rect", "new", "let area = Rect::new(0, 0, 2, 2);");
  ("src/ui_tree_tests.rs", 1660, "Rect", "new", "let area = Rect::new(0, 0, 2, 6);");
  ("src/ui_tree_tests.rs", 1686, "Rect", "new", "let area = Rect::new(0, 0, 8, 4);");
  ("src/ui_tree_tests.rs", 1728, "Rect", "new", "let area = Rect::new(0, 0, 1, 1);");
  ("src/ui_tree_tests.rs", 1764, "Rect", "new", "let area = Rect::new(0, 0, width, 1);");
  ("src/ui_tree_tests.rs", 1833, "Rect", "new", "let area = Rect::new(0, 0, 8, 1);");
  ("src/ui_tree_tests.rs", 1878, "Rect", "new", "let area = Rect::new(0, 0, 8, 3);");
  ("src/ui_tree_tests.rs", 1933, "Rect", "new", "let area = Rect::new(0, 0, 6, 1);");
  ("src/ui_tree_tests.rs", 1956, "Rect", "new", "let area = Rect::new(0, 0, 8, 1);");
  ("src/ui_tree_tests.rs", 1982, "Rect", "new", "let area = Rect::new(0, 0, 3, 1);");
  ("src/ui_tree_tests.rs", 2052, "Rect", "new", "let area = Rect::new(0, 0, 3, 1);");
  ("src/ui_tree_tests.rs", 2189, "Rect", "new", "let area = Rect::new(0, 0, 4, 3);");
  ("src/ui_tree_tests.rs", 2242, "Rect", "new", "let area = Rect::new(0, 0, 4, 2);");
  ("src/ui_tree_tests.rs", 2273, "Rect", "new", "let area = Rect::new(0, 0, 8, 2);");
  ("src/unarchive_prompt.rs", 172, "Paragraph", "new", "Paragraph::new(\"This conversation is archived\".bold())");
  ("src/unarchive_prompt.rs", 178, "Paragraph", "new", "Paragraph::new(Line::from(self.thread_id.to_string()).dim())");
  ("src/unarchive_prompt.rs", 178, "Line", "from", "Paragraph::new(Line::from(self.thread_id.to_string()).dim())");
  ("src/unarchive_prompt.rs", 198, "Paragraph", "new", "Paragraph::new(Line::from(vec![");
  ("src/unarchive_prompt.rs", 198, "Line", "from", "Paragraph::new(Line::from(vec![");
  ("src/unarchive_prompt_tests.rs", 113, "Paragraph", "new", "Paragraph::new(\"$ codex fork saved-session\"),");
  ("src/unarchive_prompt_tests.rs", 114, "Rect", "new", "Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 1),");
  ("src/unarchive_prompt_tests.rs", 116, "Rect", "new", "frame.render_widget_ref(&screen, Rect::new(/*x*/ 0, /*y*/ 2, width, height));");
  ("src/unarchive_prompt_tests.rs", 144, "Rect", "new", "let original = Rect::new(");
  ("src/unarchive_prompt_tests.rs", 170, "Rect", "new", "let original = Rect::new(");
  ("src/unarchive_prompt_tests.rs", 182, "Rect", "new", "Rect::new(");
  ("src/update_prompt.rs", 221, "Paragraph", "new", "Paragraph::new(Line::from(vec![");
  ("src/update_prompt.rs", 221, "Line", "from", "Paragraph::new(Line::from(vec![");
  ("src/update_prompt.rs", 236, "Paragraph", "new", "Paragraph::new(Line::from(vec![");
  ("src/update_prompt.rs", 236, "Line", "from", "Paragraph::new(Line::from(vec![");
  ("src/update_prompt.rs", 261, "Paragraph", "new", "Paragraph::new(Line::from(vec![");
  ("src/update_prompt.rs", 261, "Line", "from", "Paragraph::new(Line::from(vec![");
  ("src/width.rs", 148, "Line", "from", "assert_eq!(line_width(&Line::from(text)), 65_536);");
  ("src/width.rs", 157, "Line", "from", "let line = Line::from(\"ab\226\145\160\226\145\160\");");
  ("src/width.rs", 168, "Line", "from", "let line = Line::from(format!(\"https://example.co/{cluster}1234567890123456789\"));");
  ("src/wrapping.rs", 911, "Line", "default", "initial_indent: Line::default(),");
  ("src/wrapping.rs", 912, "Line", "default", "subsequent_indent: Line::default(),");
  ("src/wrapping.rs", 1390, "Line", "from", "LineInput::Owned(Line::from(self))");
  ("src/wrapping.rs", 1396, "Line", "from", "LineInput::Owned(Line::from(self))");
  ("src/wrapping.rs", 1402, "Line", "from", "LineInput::Owned(Line::from(self))");
  ("src/wrapping.rs", 1408, "Line", "from", "LineInput::Owned(Line::from(self))");
  ("src/wrapping.rs", 1414, "Line", "from", "LineInput::Owned(Line::from(self))");
  ("src/wrapping.rs", 1518, "Line", "from", "let line = Line::from(\"hello\");");
  ("src/wrapping.rs", 1548, "Line", "from", "let line = Line::from(\"hello world\");");
  ("src/wrapping.rs", 1557, "Line", "from", "let line = Line::from(vec![\"hello \".red(), \"world\".into()]);");
  ("src/wrapping.rs", 1573, "Line", "from", ".initial_indent(Line::from(\"- \"))");
  ("src/wrapping.rs", 1574, "Line", "from", ".subsequent_indent(Line::from(\"  \"));");
  ("src/wrapping.rs", 1575, "Line", "from", "let line = Line::from(\"hello world foo\");");
  ("src/wrapping.rs", 1590, "Line", "from", ".initial_indent(Line::from(\"\"))");
  ("src/wrapping.rs", 1591, "Line", "from", ".subsequent_indent(Line::from(\"    \"));");
  ("src/wrapping.rs", 1592, "Line", "from", "let line = Line::from(\"hello world foobar\");");
  ("src/wrapping.rs", 1602, "Line", "from", "let line = Line::from(\"\");");
  ("src/wrapping.rs", 1610, "Line", "from", "let line = Line::from(\"   hello\");");
  ("src/wrapping.rs", 1618, "Line", "from", "let line = Line::from(\"hello   world\");");
  ("src/wrapping.rs", 1628, "Line", "from", "let line = Line::from(\"supercalifragilistic\");");
  ("src/wrapping.rs", 1636, "Line", "from", "let line = Line::from(\"hello-world\");");
  ("src/wrapping.rs", 1646, "Line", "from", ".initial_indent(Line::from(\">>>>\"))");
  ("src/wrapping.rs", 1647, "Line", "from", ".subsequent_indent(Line::from(\"--\"));");
  ("src/wrapping.rs", 1648, "Line", "from", "let line = Line::from(\"hello\");");
  ("src/wrapping.rs", 1658, "Line", "from", "let line = Line::from(\"\240\159\152\128\240\159\152\128\240\159\152\128\");");
  ("src/wrapping.rs", 1668, "Line", "from", "let line = Line::from(vec![\"abcd\".red()]);");
  ("src/wrapping.rs", 1682, "Line", "from", ".initial_indent(Line::from(\"- \"))");
  ("src/wrapping.rs", 1683, "Line", "from", ".subsequent_indent(Line::from(\"  \"));");
  ("src/wrapping.rs", 1685, "Line", "from", "let lines = vec![Line::from(\"hello world\"), Line::from(\"foo bar baz\")];");
  ("src/wrapping.rs", 1685, "Line", "from", "let lines = vec![Line::from(\"hello world\"), Line::from(\"foo bar baz\")];");
  ("src/wrapping.rs", 1699, "Line", "from", "let lines = vec![Line::from(\"hello\"), Line::from(\"world!\")];");
  ("src/wrapping.rs", 1699, "Line", "from", "let lines = vec![Line::from(\"hello\"), Line::from(\"world!\")];");
  ("src/wrapping.rs", 1707, "Line", "from", "let lines = [Line::from(\"hello world\"), Line::from(\"foo bar baz\")];");
  ("src/wrapping.rs", 1707, "Line", "from", "let lines = [Line::from(\"hello world\"), Line::from(\"foo bar baz\")];");
  ("src/wrapping.rs", 1732, "Line", "from", "let line = Line::from(sample);");
  ("src/wrapping.rs", 1750, "Line", "from", "let line = Line::from(");
  ("src/wrapping.rs", 1807, "Line", "from", "let line = Line::from(vec![");
  ("src/wrapping.rs", 1818, "Line", "from", "let line = Line::from(\"see https://example.com/path for details\");");
  ("src/wrapping.rs", 1824, "Line", "from", "let line = Line::from(vec![\"  \226\148\130 \".into(), \"https://example.com/path\".into()]);");
  ("src/wrapping.rs", 1830, "Line", "from", "let line = Line::from(\"1. https://example.com/path\");");
  ("src/wrapping.rs", 1847, "Line", "from", "let line = Line::from(\"example.test/a-very-long-path-with-many-segments-and-query?x=1&y=2\");");
  ("src/wrapping.rs", 1858, "Line", "from", "let line = Line::from(\"a_very_long_token_without_spaces_to_force_wrapping\");");
  ("src/wrapping.rs", 1868, "Line", "from", "let line = Line::from(");
  ("src/wrapping.rs", 1882, "Line", "from", "let line = Line::from(vec![");
  ("src/wrapping.rs", 1893, "Line", "from", "Line::from(\"see\".red()),");
  ("src/wrapping.rs", 1894, "Line", "from", "Line::from(vec![\"https://exa\".cyan(), \"mple.com/path\".magenta()]),");
  ("src/wrapping.rs", 1895, "Line", "from", "Line::from(\"now\".green()),");
  ("src/wrapping.rs", 1903, "Line", "from", "let line = Line::from(format!(\"see https://ex.com {long_non_url}\"));");
  ("src/wrapping.rs", 1920, "Line", "from", "let line = Line::from(\"      abcdefgh https://x.co\");");
  ("src/wrapping.rs", 1935, "Line", "from", "let line = Line::from(\"abcdefghijklmnopqrst https://x.co\");");
  ("src/wrapping.rs", 1954, "Line", "from", "let line = Line::from(\"\239\189\182\239\190\158\239\190\138\239\190\159tail https://x.co\");");
  ("src/wrapping.rs", 1963, "Line", "from", "let line = Line::from(\"\239\189\182\239\190\158 https://x.co\");");
  ("src/wrapping_reuse_tests.rs", 15, "Line", "from", "let line = Line::from(\"one two three\");");
  ("src/wrapping_reuse_tests.rs", 24, "Line", "from", "(Line::from(\"one\"), 0..3),");
  ("src/wrapping_reuse_tests.rs", 25, "Line", "from", "(Line::from(\"two\"), 4..7),");
  ("src/wrapping_reuse_tests.rs", 26, "Line", "from", "(Line::from(\"three\"), 8..13),");
  ("src/wrapping_reuse_tests.rs", 98, "Line", "from", "let line = Line::from(vec![text.bold(), \" suffix\".cyan()]).italic();");
  ("src/wrapping_reuse_tests.rs", 100, "Line", "from", ".initial_indent(Line::from(initial.red()))");
  ("src/wrapping_reuse_tests.rs", 101, "Line", "from", ".subsequent_indent(Line::from(subsequent.green()))");
  ("tests/suite/vt100_history.rs", 44, "Rect", "new", "let area = Rect::new(");
  ("tests/suite/vt100_history.rs", 58, "Rect", "new", "let area = Rect::new(");
  ("tests/suite/vt100_history.rs", 90, "Rect", "new", "let area = Rect::new(");
  ("tests/suite/vt100_history.rs", 109, "Rect", "new", "let area = Rect::new(");
  ("tests/suite/vt100_history.rs", 122, "Rect", "new", "let area = Rect::new(");
  ("tests/suite/vt100_history.rs", 135, "Rect", "new", "let area = Rect::new(");
  ("tests/suite/vt100_history.rs", 152, "Rect", "new", "let area = Rect::new(");
  ("tests/suite/vt100_live_commit.rs", 10, "Rect", "new", "let area = Rect::new(");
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

(* Negative probes for the round eighty production
   fixes.  Upstream thread_transcript.rs line 355
   drops blank reasoning text on text.trim() (Rust
   Unicode White_Space), transcript_view/copy_mode.rs
   lines 349-356 normalize with str::trim_end per line
   then trim(), chatwidget/provider_error.rs line 12
   filters a configured provider name on
   name.trim().is_empty(), and
   chatwidget/review_popups.rs lines 148-153 trim the
   custom review prompt the same way; the replica used
   OCaml String.trim / ASCII trim_end, so NBSP/
   ideographic-space-only reasoning text produced a
   cell, copy-mode matching kept Unicode padding,
   an NBSP-only provider name shadowed the id, and an
   NBSP-only review prompt started a review.  Now all
   use Codex_markdown_table_render.trim_whitespace /
   trim_end_whitespace; padded-but-nonblank values
   stay verbatim where upstream keeps them. *)
let unicode_trim_gates_pin =
  let nbsp = "\xc2\xa0" and ideo = "\xe3\x80\x80" in
  let module T =
    Codex_thread_copy_tabs_palette_selection_surface
  in
  let module W =
    Codex_warnings_hooks_queue_provider_review_surface
  in
  T.reasoning_text ~summary_text:(nbsp ^ ideo)
    ~visibility:T.Reasoning_hidden ~content:[]
  = None
  && T.reasoning_text
       ~summary_text:(nbsp ^ "think" ^ ideo)
       ~visibility:T.Reasoning_hidden ~content:[]
     = Some (nbsp ^ "think" ^ ideo)
  && T.normalize_copy_text
       (nbsp ^ "code" ^ ideo ^ "\nline" ^ nbsp)
     = "code\nline"
  && W.provider_display_name
       ~configured_name:(Some (nbsp ^ ideo)) ~id:"prov"
     = "prov"
  && W.provider_display_name
       ~configured_name:(Some (nbsp ^ "Name" ^ ideo))
       ~id:"prov"
     = nbsp ^ "Name" ^ ideo
  && W.show_review_custom_prompt_plan (nbsp ^ ideo)
     = `Ignore_empty
  && W.show_review_custom_prompt_plan
       (nbsp ^ "check auth" ^ ideo)
     = `Review_custom "check auth"

let widget_layout_transcript_view_vt100_pin =
  List.length embodied_entries = 198
  && count_kind "Rect" = 112
  && count_kind "Line" = 78
  && count_kind "Paragraph" = 8
  && count_kind "Constraint" = 0
  && count_kind "Layout" = 0
  && count_kind "Alignment" = 0
  && count_kind "Block" = 0
  && List.length distinct_files = 25
  && count_head "Rect" "new" = 103
  && count_head "Line" "from" = 75
  && count_head "Paragraph" "new" = 8
  && (match embodied_entries with
      | (path, line, kind, head, _) :: _ ->
          path = "src/transcript_view/text_tests.rs"
          && line = 179 && kind = "Rect" && head = "new"
      | [] -> false)
  && (match List.nth embodied_entries 197 with
      | path, line, kind, head, _ ->
          path = "tests/suite/vt100_live_commit.rs"
          && line = 10 && kind = "Rect" && head = "new"
      | exception _ -> false)
  && unicode_trim_gates_pin
