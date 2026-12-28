(* Widget-layout occurrence semantics surface: fourth
   embodied chunk of the census opened round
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
   This chunk embodies occurrences 2,101..2,800
   (src/markdown_render_tests.rs:773 Line::from_iter
   .. src/transcript_view/text_tests.rs:153 Rect::new;
   Line 326, Rect 293, Paragraph 58, Constraint 12,
   Alignment 7, Layout 2, Block 2; most frequent
   Rect::new 287, Line::from 254, Paragraph::new 58)
   across 104 files, each entry carrying source, line,
   kind, head and trimmed source line.  Embodied 2,800,
   residual 198 of 2,998; next occurrence
   src/transcript_view/text_tests.rs:179 Rect::new.
   No cross-track sums; this ledger counts widget/
   layout branch occurrences only and says nothing
   about correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/markdown_render_tests.rs", 773, "Line", "from_iter", "let expected = Line::from_iter([");
  ("src/markdown_render_tests.rs", 862, "Rect", "new", "let area = Rect::new(0, 0, 36, 1);");
  ("src/markdown_render_tests.rs", 940, "Rect", "new", "let area = Rect::new(0, 0, 80, 1);");
  ("src/markdown_render_tests.rs", 1114, "Line", "from", "Text::from(Line::from(\"Strong\".bold()))");
  ("src/markdown_render_tests.rs", 1123, "Line", "from", "Text::from(Line::from(\"Emphasis\".italic()))");
  ("src/markdown_render_tests.rs", 1131, "Line", "from", "Text::from(Line::from(\"Strikethrough\".crossed_out()))");
  ("src/markdown_render_tests.rs", 1139, "Line", "from_iter", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1150, "Line", "from_iter", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1174, "Line", "from_iter", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1231, "Line", "from_iter", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1249, "Line", "from_iter", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1353, "Line", "from_iter", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1387, "Line", "from_iter", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1413, "Line", "from_iter", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1429, "Line", "from_iter", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1474, "Line", "from_iter", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1494, "Line", "from_iter", "let expected = Text::from(Line::from_iter([");
  ("src/markdown_render_tests.rs", 1684, "Line", "from_iter", "Line::from_iter([\"\", \"first\"]),");
  ("src/markdown_render_tests.rs", 1685, "Line", "from_iter", "Line::from_iter([\"\", \"second\"]),");
  ("src/markdown_render_tests.rs", 1695, "Line", "from_iter", "Line::from_iter([\"    \", \"function greet() {\"]),");
  ("src/markdown_render_tests.rs", 1696, "Line", "from_iter", "Line::from_iter([\"    \", \"  console.log(\\\"Hi\\\");\"]),");
  ("src/markdown_render_tests.rs", 1697, "Line", "from_iter", "Line::from_iter([\"    \", \"}\"]),");
  ("src/markdown_render_tests.rs", 1986, "Line", "from_iter", "Line::from_iter([\"1. \".light_blue(), \"First\".into()]),");
  ("src/markdown_render_tests.rs", 1987, "Line", "from_iter", "Line::from_iter([\"    \xe2\x80\xa2 \", \"Second level\"]),");
  ("src/markdown_render_tests.rs", 1988, "Line", "from_iter", "Line::from_iter([\"        1. \".light_blue(), \"Third level (ordered)\".into()]),");
  ("src/markdown_render_tests.rs", 1989, "Line", "from_iter", "Line::from_iter([\"            \xe2\x80\xa2 \", \"Fourth level (bullet)\"]),");
  ("src/markdown_render_tests.rs", 1990, "Line", "from_iter", "Line::from_iter([");
  ("src/markdown_render_tests.rs", 2002, "Line", "from_iter", "let expected: Text = Line::from_iter([\"Hello \", \"<span>\", \"world\", \"</span>\", \"!\"]).into();");
  ("src/markdown_render_tests.rs", 2011, "Line", "from_iter", "Line::from_iter([\"<div>\"]),");
  ("src/markdown_render_tests.rs", 2012, "Line", "from_iter", "Line::from_iter([\"  <span>hi</span>\"]),");
  ("src/markdown_render_tests.rs", 2013, "Line", "from_iter", "Line::from_iter([\"</div>\"]),");
  ("src/markdown_render_tests.rs", 2023, "Line", "from_iter", "Line::from_iter([\"1. \".light_blue(), \"Foo\".into()]),");
  ("src/markdown_render_tests.rs", 2024, "Line", "from_iter", "Line::from_iter([\"   \", \"<i>\", \"Bar\", \"</i>\"]),");
  ("src/markdown_render_tests.rs", 2035, "Line", "from_iter", "Line::from_iter([\"\xe2\x80\xa2 \", \"Item\"]),");
  ("src/markdown_render_tests.rs", 2036, "Line", "default", "Line::default(),");
  ("src/markdown_render_tests.rs", 2037, "Line", "from_iter", "Line::from_iter([\"  \", \"<em>\", \"continued\", \"</em>\"]),");
  ("src/markdown_render_tests.rs", 2072, "Line", "from_iter", "Line::from_iter([\"1. \".light_blue(), \"Intro\".into()]),");
  ("src/markdown_render_tests.rs", 2073, "Line", "default", "Line::default(),");
  ("src/markdown_render_tests.rs", 2074, "Line", "from_iter", "Line::from_iter([\"   \", \"More details about intro\"]),");
  ("src/markdown_render_tests.rs", 2085, "Line", "from_iter", "Line::from_iter([\"1. \".light_blue(), \"A\".into()]),");
  ("src/markdown_render_tests.rs", 2086, "Line", "from_iter", "Line::from_iter([\"    \xe2\x80\xa2 \", \"B\"]),");
  ("src/markdown_render_tests.rs", 2087, "Line", "default", "Line::default(),");
  ("src/markdown_render_tests.rs", 2088, "Line", "from_iter", "Line::from_iter([\"      \", \"Continuation for B\"]),");
  ("src/markdown_render_tests.rs", 2089, "Line", "default", "Line::default(),");
  ("src/markdown_render_tests.rs", 2090, "Line", "from_iter", "Line::from_iter([\"2. \".light_blue(), \"C\".into()]),");
  ("src/model_migration.rs", 97, "Line", "from", "description_line = Line::from(migration_copy.clone());");
  ("src/model_migration.rs", 101, "Line", "from", ".map(Line::from)");
  ("src/model_migration.rs", 103, "Line", "from", "Line::from(format!(");
  ("src/model_migration.rs", 111, "Line", "from", "content.push(Line::from(format!(");
  ("src/model_migration.rs", 114, "Line", "from", "content.push(Line::from(\"\"));");
  ("src/model_migration.rs", 118, "Line", "from", "content.push(Line::from(vec![");
  ("src/model_migration.rs", 122, "Line", "from", "content.push(Line::from(\"\"));");
  ("src/model_migration.rs", 125, "Line", "from", "content.push(Line::from(\"\"));");
  ("src/model_migration.rs", 129, "Line", "from", "content.push(Line::from(format!(");
  ("src/model_migration.rs", 268, "Paragraph", "new", "Paragraph::new(Line::from(self.copy.heading.clone()))");
  ("src/model_migration.rs", 268, "Line", "from", "Paragraph::new(Line::from(self.copy.heading.clone()))");
  ("src/model_migration.rs", 272, "Line", "from", "body.push(Line::from(\"\"));");
  ("src/model_migration.rs", 308, "Paragraph", "new", "Paragraph::new(Line::from(hints))");
  ("src/model_migration.rs", 308, "Line", "from", "Paragraph::new(Line::from(hints))");
  ("src/model_migration.rs", 351, "Paragraph", "new", "Paragraph::new(line.clone())");
  ("src/model_migration.rs", 370, "Paragraph", "new", "Paragraph::new(line)");
  ("src/model_migration.rs", 431, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, width, height));");
  ("src/model_migration.rs", 463, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, 65, 22));");
  ("src/model_migration.rs", 562, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, 40, 16));");
  ("src/multi_agents.rs", 520, "Line", "from", "Line::from(vec![\"\xe2\x80\xa2 \".dim(), title.into().bold()]).into()");
  ("src/multi_agents.rs", 547, "Line", "default", "let mut line = HyperlinkLine::new(Line::default());");
  ("src/multi_agents.rs", 591, "Line", "from", "Some(Line::from(Span::from(truncate_text(");
  ("src/onboarding/auth/headless_chatgpt_login.rs", 135, "Line", "from", "lines.push(Line::from(vec![");
  ("src/onboarding/auth/headless_chatgpt_login.rs", 142, "Line", "from", "lines.push(Line::from(vec![\"  \".into(), user_code.cyan().bold()]));");
  ("src/onboarding/auth/headless_chatgpt_login.rs", 157, "Line", "from", "lines.push(Line::from(vec![");
  ("src/onboarding/auth/headless_chatgpt_login.rs", 162, "Paragraph", "new", "Paragraph::new(lines)");
  ("src/onboarding/auth.rs", 559, "Line", "from", "Line::from(vec![");
  ("src/onboarding/auth.rs", 563, "Line", "from", "Line::from(vec![");
  ("src/onboarding/auth.rs", 582, "Line", "from", "Line::from(vec![");
  ("src/onboarding/auth.rs", 591, "Line", "from", "Line::from(format!(\"     {description}\"))");
  ("src/onboarding/auth.rs", 595, "Line", "from", "Line::from(format!(\"     {description}\"))");
  ("src/onboarding/auth.rs", 688, "Line", "from", "lines.push(Line::from(vec![");
  ("src/onboarding/auth.rs", 694, "Line", "from", "lines.push(Line::from(vec![");
  ("src/onboarding/auth.rs", 706, "Paragraph", "new", "if Paragraph::new(lines.clone())");
  ("src/onboarding/auth.rs", 713, "Paragraph", "new", "Paragraph::new(lines)");
  ("src/onboarding/auth.rs", 739, "Line", "from", "lines.push(Line::from(vec![");
  ("src/onboarding/auth.rs", 748, "Line", "from", "lines.push(Line::from(vec![");
  ("src/onboarding/auth.rs", 753, "Line", "from", "lines.push(Line::from(vec![");
  ("src/onboarding/auth.rs", 766, "Line", "from", "lines.push(Line::from(vec![");
  ("src/onboarding/auth.rs", 771, "Paragraph", "new", "Paragraph::new(lines)");
  ("src/onboarding/auth.rs", 784, "Line", "from", "HyperlinkLine::new(Line::from(\"  Learn about permissions and approvals in the \").dim());");
  ("src/onboarding/auth.rs", 790, "Line", "from", "HyperlinkLine::new(Line::from(\"  Your plan's rate limits and \").dim());");
  ("src/onboarding/auth.rs", 817, "Line", "from", "HyperlinkLine::new(Line::from(vec![");
  ("src/onboarding/auth.rs", 824, "Paragraph", "new", "Paragraph::new(visible_lines(lines.clone()))");
  ("src/onboarding/auth.rs", 837, "Paragraph", "new", "Paragraph::new(lines)");
  ("src/onboarding/auth.rs", 849, "Paragraph", "new", "Paragraph::new(lines)");
  ("src/onboarding/auth.rs", 855, "Layout", "vertical", "let [intro_area, input_area, footer_area] = Layout::vertical([");
  ("src/onboarding/auth.rs", 856, "Constraint", "Min", "Constraint::Min(4),");
  ("src/onboarding/auth.rs", 857, "Constraint", "Length", "Constraint::Length(3),");
  ("src/onboarding/auth.rs", 858, "Constraint", "Min", "Constraint::Min(2),");
  ("src/onboarding/auth.rs", 863, "Line", "from", "Line::from(vec![");
  ("src/onboarding/auth.rs", 880, "Paragraph", "new", "Paragraph::new(intro_lines)");
  ("src/onboarding/auth.rs", 887, "Line", "from", "Line::from(state.value.clone())");
  ("src/onboarding/auth.rs", 889, "Paragraph", "new", "Paragraph::new(content_line)");
  ("src/onboarding/auth.rs", 892, "Block", "default", "Block::default()");
  ("src/onboarding/auth.rs", 901, "Line", "from", "Line::from(vec![");
  ("src/onboarding/auth.rs", 906, "Line", "from", "Line::from(vec![");
  ("src/onboarding/auth.rs", 916, "Paragraph", "new", "Paragraph::new(footer_lines)");
  ("src/onboarding/auth.rs", 1271, "Line", "from", "let mut lines = vec![Line::from(title.bold())];");
  ("src/onboarding/auth.rs", 1273, "Line", "from", "lines.push(Line::from(url.clone().cyan().underlined()));");
  ("src/onboarding/auth.rs", 1275, "Line", "from", "lines.push(Line::from(\"Press Ctrl+C to quit.\".dim()));");
  ("src/onboarding/auth.rs", 1276, "Paragraph", "new", "Paragraph::new(lines)");
  ("src/onboarding/auth.rs", 1284, "Paragraph", "new", "Paragraph::new(vec![");
  ("src/onboarding/auth.rs", 1285, "Line", "from", "Line::from(message.clone().red()),");
  ("src/onboarding/auth.rs", 1286, "Line", "from", "Line::from(\"Press Enter to retry or Ctrl+C to quit.\".dim()),");
  ("src/onboarding/auth.rs", 1292, "Paragraph", "new", "Paragraph::new(\"\xe2\x9c\x93 Custom provider configured\".green())");
  ("src/onboarding/auth.rs", 1297, "Paragraph", "new", "Paragraph::new(\"\xe2\x9c\x93 Google Cloud Vertex AI configured\".green())");
  ("src/onboarding/auth.rs", 1302, "Paragraph", "new", "Paragraph::new(\"\xe2\x9c\x93 Amazon Bedrock configured\".green())");
  ("src/onboarding/auth.rs", 1510, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/onboarding/auth.rs", 1578, "Rect", "new", "let area = Rect::new(0, 0, 76, 19);");
  ("src/onboarding/auth.rs", 1720, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/onboarding/auth.rs", 1750, "Rect", "new", "let area = Rect::new(0, 0, 80, 12);");
  ("src/onboarding/auth.rs", 1861, "Rect", "new", "let area = Rect::new(0, 0, 20, 1);");
  ("src/onboarding/auth.rs", 1886, "Rect", "new", "let area = Rect::new(0, 0, 10, 1);");
  ("src/onboarding/bedrock.rs", 356, "Line", "from", "Line::from(vec![\"> \".into(), \"Set up Amazon Bedrock\".bold()]),");
  ("src/onboarding/bedrock.rs", 363, "Line", "from", "lines.push(Line::from(vec![");
  ("src/onboarding/bedrock.rs", 456, "Line", "from", "lines.push(Line::from(vec![");
  ("src/onboarding/bedrock.rs", 469, "Line", "from", "footer.push(Line::from(vec![");
  ("src/onboarding/bedrock.rs", 476, "Line", "from", "footer.push(Line::from(vec![");
  ("src/onboarding/bedrock.rs", 494, "Line", "from", "footer.push(Line::from(vec![");
  ("src/onboarding/bedrock.rs", 506, "Paragraph", "new", "Paragraph::new(lines).render(area, buf);");
  ("src/onboarding/bedrock.rs", 552, "Paragraph", "new", "Paragraph::new(lines)");
  ("src/onboarding/bedrock.rs", 555, "Paragraph", "new", "Paragraph::new(footer).render(footer_area, buf);");
  ("src/onboarding/bedrock_tests.rs", 16, "Rect", "new", "let area = Rect::new(0, 0, 72, 24);");
  ("src/onboarding/bedrock_tests.rs", 30, "Rect", "new", "let area = Rect::new(0, 0, 24, 6);");
  ("src/onboarding/bedrock_tests.rs", 36, "Rect", "new", "let area = Rect::new(0, 0, 24, height);");
  ("src/onboarding/bedrock_tests.rs", 63, "Rect", "new", "render_visible_at(state, Rect::new(0, 0, 72, 24))");
  ("src/onboarding/bedrock_tests.rs", 351, "Rect", "new", "let area = Rect::new(0, 0, 72, 10);");
  ("src/onboarding/bedrock_tests.rs", 362, "Rect", "new", "let narrow_area = Rect::new(0, 0, 24, 12);");
  ("src/onboarding/gateway.rs", 122, "Line", "from", "Self::Loading(_) => Widget::render(Line::from(\"Loading gateways\xe2\x80\xa6\".dim()), area, buf),");
  ("src/onboarding/gateway.rs", 125, "Line", "from", "Widget::render(Line::from(\"Saving gateway settings\xe2\x80\xa6\".dim()), area, buf)");
  ("src/onboarding/gateway_tests.rs", 14, "Rect", "new", "let area = Rect::new(0, 0, 72, height);");
  ("src/onboarding/gcp.rs", 94, "Line", "from", "vec![Line::from(vec![");
  ("src/onboarding/gcp.rs", 118, "Paragraph", "new", "Paragraph::new(word_wrap_lines(lines, usize::from(area.width))).render(");
  ("src/onboarding/gcp.rs", 125, "Paragraph", "new", "Paragraph::new(footer).render(");
  ("src/onboarding/gcp_tests.rs", 40, "Rect", "new", "Rect::new(0, 0, 76, 8),");
  ("src/onboarding/gcp_tests.rs", 61, "Rect", "new", "snapshot(&widget, \"gcp_sign_in_menu\", Rect::new(0, 0, 76, 21));");
  ("src/onboarding/gcp_tests.rs", 63, "Rect", "new", "snapshot(&widget, \"gcp_sign_in_menu_short\", Rect::new(0, 0, 76, 8));");
  ("src/onboarding/gcp_tests.rs", 66, "Rect", "new", "let area = Rect::new(0, 0, 76, 12);");
  ("src/onboarding/gcp_tests.rs", 150, "Rect", "new", "snapshot(&widget, \"gcp_setup_error_narrow\", Rect::new(0, 0, 40, 18));");
  ("src/onboarding/onboarding_screen.rs", 514, "Rect", "new", "let scratch_area = Rect::new(0, 0, width, max_h);");
  ("src/onboarding/provider_setup.rs", 79, "Line", "from", "let mut line = Line::from(label.to_owned());");
  ("src/onboarding/trust_directory.rs", 62, "Paragraph", "new", "Paragraph::new(if self.restricted && self.existing_task {");
  ("src/onboarding/trust_directory.rs", 116, "Paragraph", "new", "Paragraph::new(error.to_string())");
  ("src/onboarding/trust_directory.rs", 124, "Line", "from", "let mut hints = Line::from(vec![");
  ("src/onboarding/trust_directory.rs", 141, "Line", "from", "let quit = Line::from(vec![\" \xc2\xb7 \".dim(), keys::QUIT[1].into(), \" quit\".dim()]);");
  ("src/onboarding/trust_directory.rs", 149, "Paragraph", "new", "Paragraph::new(hints)");
  ("src/onboarding/trust_directory.rs", 157, "Paragraph", "new", "Paragraph::new(");
  ("src/onboarding/trust_directory.rs", 179, "Paragraph", "new", "let paragraph = Paragraph::new(text.clone()).wrap(Wrap { trim: false });");
  ("src/onboarding/trust_directory.rs", 185, "Line", "from", "Line::from(center_truncate_path(&text, usize::from(width)))");
  ("src/onboarding/trust_directory.rs", 195, "Line", "from", "RenderableItem::Owned(Box::new(Line::from(\"  Folder access\".bold()))),");
  ("src/onboarding/welcome.rs", 118, "Rect", "new", "let stage = Rect::new(area.x, area.y, ANIMATION_WIDTH, ANIMATION_HEIGHT);");
  ("src/onboarding/welcome.rs", 132, "Line", "default", "let mut lines: Vec<Line> = vec![Line::default(); usize::from(logo_rows)];");
  ("src/onboarding/welcome.rs", 133, "Line", "from", "lines.push(Line::from(vec![");
  ("src/onboarding/welcome.rs", 140, "Paragraph", "new", "Paragraph::new(lines)");
  ("src/onboarding/welcome.rs", 179, "Rect", "new", "let area = Rect::new(0, 0, MIN_ANIMATION_WIDTH, MIN_ANIMATION_HEIGHT);");
  ("src/onboarding/welcome.rs", 197, "Rect", "new", "let area = Rect::new(0, 0, MIN_ANIMATION_WIDTH, MIN_ANIMATION_HEIGHT - 1);");
  ("src/onboarding/welcome.rs", 214, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/oss_selection.rs", 68, "Line", "from", "label: Line::from(vec![\"L\".underlined(), \"M Studio\".into()]),");
  ("src/oss_selection.rs", 74, "Line", "from", "label: Line::from(vec![\"O\".underlined(), \"llama\".into()]),");
  ("src/oss_selection.rs", 213, "Paragraph", "new", "Paragraph::new(\"Select an open-source provider\".bold())");
  ("src/oss_selection.rs", 219, "Paragraph", "new", "Paragraph::new(\"Choose a local AI server for this session.\".dim())");
  ("src/oss_selection.rs", 244, "Paragraph", "new", "Paragraph::new(self.select_options[self.selected_option].description.dim())");
  ("src/oss_selection.rs", 251, "Paragraph", "new", "Paragraph::new(Line::from(vec![");
  ("src/oss_selection.rs", 251, "Line", "from", "Paragraph::new(Line::from(vec![");
  ("src/pager_overlay/scrolling.rs", 20, "Rect", "new", "let visible_area = Rect::new(area.x, area.y, area.width, copy_height);");
  ("src/pager_overlay/scrolling.rs", 25, "Rect", "new", "let mut tall_buf = Buffer::empty(Rect::new(");
  ("src/pager_overlay/scrolling_tests.rs", 20, "Line", "from", "Line::from(vec![");
  ("src/pager_overlay/scrolling_tests.rs", 25, "Line", "default", "Line::default(),");
  ("src/pager_overlay/scrolling_tests.rs", 26, "Line", "from", "Line::from(\"last \xe6\xbc\xa2\xe5\xad\x97 \xef\xbd\xb6\xef\xbe\x9e row\".red()),");
  ("src/pager_overlay/scrolling_tests.rs", 29, "Paragraph", "new", "let paragraph = || Paragraph::new(Text::from(lines.clone())).wrap(Wrap { trim: false });");
  ("src/pager_overlay/scrolling_tests.rs", 44, "Rect", "new", "let area = Rect::new(x, y, width, visible_height);");
  ("src/pager_overlay/scrolling_tests.rs", 45, "Rect", "new", "let canvas = Rect::new(/*x*/ 0, /*y*/ 0, area.right(), area.bottom());");
  ("src/pager_overlay/scrolling_tests.rs", 50, "Rect", "new", "Rect::new(/*x*/ 0, /*y*/ 0, width, offset + expected_height);");
  ("src/pager_overlay/scrolling_tests.rs", 86, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript.rs", 93, "Rect", "default", "content_area: Rect::default(),");
  ("src/pager_overlay/transcript.rs", 124, "Rect", "new", "let header = Rect::new(area.x, area.y, area.width, area.height.min(/*other*/ 1));");
  ("src/pager_overlay/transcript.rs", 146, "Rect", "new", "let status = Rect::new(");
  ("src/pager_overlay/transcript.rs", 163, "Rect", "new", "let hints = Rect::new(area.x, status.bottom(), area.width, /*height*/ 2).intersection(area);");
  ("src/pager_overlay/transcript.rs", 178, "Line", "from", "let notice = Line::from(notice.clone()).dim();");
  ("src/pager_overlay/transcript.rs", 186, "Paragraph", "new", "Paragraph::new(footer.text).render(");
  ("src/pager_overlay/transcript.rs", 187, "Rect", "new", "Rect::new(status.x, status.y, status.width, /*height*/ 3).intersection(area),");
  ("src/pager_overlay/transcript.rs", 192, "Line", "from", "Line::from(notice.as_str()).dim().render(status, buf);");
  ("src/pager_overlay/transcript.rs", 556, "Line", "from", "self.browsing_footer = Some(Line::from(\"Replies \xc2\xb7 Esc back\"));");
  ("src/pager_overlay/transcript.rs", 893, "Rect", "new", "let first = Rect::new(area.x, area.y, area.width, /*height*/ 1).intersection(area);");
  ("src/pager_overlay/transcript.rs", 895, "Rect", "new", "let second = Rect::new(area.x, first.bottom(), area.width, /*height*/ 1).intersection(area);");
  ("src/pager_overlay/transcript_tests.rs", 36, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 52, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 131, "Rect", "new", "let area = Rect::new(0, 0, 48, 8);");
  ("src/pager_overlay/transcript_tests.rs", 132, "Rect", "new", "let status = Rect::new(0, 4, 48, 1);");
  ("src/pager_overlay/transcript_tests.rs", 163, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 176, "Rect", "new", "let narrow = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 225, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 235, "Rect", "new", "let status = Rect::new(/*x*/ 0, /*y*/ 8, area.width, /*height*/ 1);");
  ("src/pager_overlay/transcript_tests.rs", 278, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 311, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 368, "Rect", "new", "let content_and_status = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 422, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 444, "Rect", "new", "let content = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 477, "Line", "from", "lines: vec![Line::from(\"recent\")],");
  ("src/pager_overlay/transcript_tests.rs", 509, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 556, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 559, "Rect", "new", "let content = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 562, "Rect", "new", "let content_and_status = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 633, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 656, "Line", "from", "lines: vec![Line::from(\"recent transcript\")],");
  ("src/pager_overlay/transcript_tests.rs", 658, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 683, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 755, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 772, "Line", "from", "lines: vec![Line::from(\"recent\")],");
  ("src/pager_overlay/transcript_tests.rs", 785, "Line", "from", "lines: vec![Line::from(\"older\")],");
  ("src/pager_overlay/transcript_tests.rs", 788, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 831, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 848, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 875, "Line", "from", "lines: vec![Line::from(\"alpha\")],");
  ("src/pager_overlay/transcript_tests.rs", 897, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 951, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 975, "Line", "from", "lines: vec![Line::from(format!(\"line{i}\"))],");
  ("src/pager_overlay/transcript_tests.rs", 985, "Line", "from", "lines: vec![Line::from(\"consolidated\")],");
  ("src/pager_overlay/transcript_tests.rs", 1002, "Line", "from", "lines: vec![Line::from(format!(\"line{i}\"))],");
  ("src/pager_overlay/transcript_tests.rs", 1015, "Line", "from", "lines: vec![Line::from(\"consolidated\")],");
  ("src/pager_overlay/transcript_tests.rs", 1024, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 1050, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 1131, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 1146, "Line", "from", ".map(|index| Line::from(format!(\"line {index}\")))");
  ("src/pager_overlay/transcript_tests.rs", 1180, "Rect", "new", "Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 1186, "Rect", "new", "Rect::new(");
  ("src/pager_overlay/transcript_tests.rs", 1211, "Rect", "new", "let area = Rect::new(");
  ("src/pager_overlay.rs", 151, "Paragraph", "new", "Paragraph::new(vec![Line::from(spans).dim()]).render(area, buf);");
  ("src/pager_overlay.rs", 151, "Line", "from", "Paragraph::new(vec![Line::from(spans).dim()]).render(area, buf);");
  ("src/pager_overlay.rs", 255, "Rect", "new", "let draw_area = Rect::new(area.x, area.y + top as u16, area.width, draw_height);");
  ("src/pager_overlay.rs", 280, "Rect", "new", "let sep_rect = Rect::new(full_area.x, sep_y, full_area.width, /*height*/ 1);");
  ("src/pager_overlay.rs", 301, "Rect", "new", ".render(Rect::new(pct_x, sep_rect.y, pct_w, /*height*/ 1), buf);");
  ("src/pager_overlay.rs", 447, "Paragraph", "new", "let paragraph = Paragraph::new(Text::from(lines)).wrap(Wrap { trim: false });");
  ("src/pager_overlay.rs", 468, "Rect", "new", "let line1 = Rect::new(area.x, area.y, area.width, 1);");
  ("src/pager_overlay.rs", 469, "Rect", "new", "let line2 = Rect::new(area.x, area.y.saturating_add(1), area.width, 1);");
  ("src/pager_overlay.rs", 483, "Rect", "new", "let top = Rect::new(area.x, area.y, area.width, top_h);");
  ("src/pager_overlay.rs", 484, "Rect", "new", "let bottom = Rect::new(area.x, area.y + top_h, area.width, Self::HINTS_HEIGHT);");
  ("src/pager_overlay.rs", 531, "Line", "from", ".map(|i| Line::from(format!(\"{label}{i}\")))");
  ("src/pager_overlay.rs", 534, "Paragraph", "new", "Box::new(Paragraph::new(text)) as Box<dyn Renderable>");
  ("src/pets/ambient.rs", 127, "Rect", "new", "Rect::new(self.x, self.y, self.columns, self.rows)");
  ("src/pets/preview.rs", 129, "Line", "from", "let mut lines = vec![Line::from(title.bold())];");
  ("src/pets/preview.rs", 131, "Line", "from", "lines.push(Line::from(body.dim()));");
  ("src/pets/preview.rs", 133, "Paragraph", "new", "Paragraph::new(lines)");
  ("src/pets/preview.rs", 146, "Rect", "new", "Rect::new(area.x, y, area.width, height)");
  ("src/pets/preview.rs", 157, "Rect", "new", "Rect::new(");
  ("src/pets/preview.rs", 162, "Rect", "new", "Rect::new(");
  ("src/render/highlight.rs", 748, "Line", "from", "line_spans.into_iter().map(Line::from).collect()");
  ("src/render/highlight.rs", 754, "Line", "from", "code.lines().map(|l| Line::from(l.to_string())).collect();");
  ("src/render/highlight.rs", 756, "Line", "from", "result.push(Line::from(String::new()));");
  ("src/render/highlight.rs", 773, "Line", "from", ".map(|line| Line::from(line.to_string()))");
  ("src/render/highlight.rs", 1016, "Line", "from", "vec![Line::from(command), Line::from(\"\"), Line::from(\"echo done\")]");
  ("src/render/highlight.rs", 1016, "Line", "from", "vec![Line::from(command), Line::from(\"\"), Line::from(\"echo done\")]");
  ("src/render/highlight.rs", 1016, "Line", "from", "vec![Line::from(command), Line::from(\"\"), Line::from(\"echo done\")]");
  ("src/render/highlight.rs", 1285, "Line", "from", "vec![Line::from(code)]");
  ("src/render/highlight_streaming.rs", 81, "Line", "from", ".map(|line| Line::from(line.to_string()))");
  ("src/render/highlight_streaming.rs", 107, "Line", "from", "rendered.push(Line::from(highlighted_line_spans(ranges)));");
  ("src/render/line_utils.rs", 73, "Line", "from", "Line::from(spans).style(l.style)");
  ("src/render/renderable.rs", 197, "Rect", "new", "let child_area = Rect::new(area.x, y, area.width, child.desired_height(area.width))");
  ("src/render/renderable.rs", 220, "Rect", "new", "let child_area = Rect::new(area.x, y, area.width, child.desired_height(area.width))");
  ("src/render/renderable.rs", 235, "Rect", "new", "let child_area = Rect::new(area.x, y, area.width, child.desired_height(area.width))");
  ("src/render/renderable.rs", 361, "Rect", "new", "let child_area = Rect::new(area.x, y, area.width, size);");
  ("src/render/renderable.rs", 380, "Rect", "new", "self.allocate(Rect::new(0, 0, width, u16::MAX))");
  ("src/render/renderable.rs", 452, "Rect", "new", "let child_area = Rect::new(");
  ("src/render/renderable_tests.rs", 33, "Rect", "new", "let allocated = flex.allocate(Rect::new(");
  ("src/render/renderable_tests.rs", 62, "Rect", "new", "let allocated = flex.allocate(Rect::new(");
  ("src/render/renderable_tests.rs", 96, "Rect", "new", "let area = Rect::new(");
  ("src/rendered_selection.rs", 214, "Line", "from", "Line::from(spans)");
  ("src/resume_picker/layout.rs", 33, "Layout", "vertical", "let [header, _, toolbar, _, search, _, list, footer] = Layout::vertical([");
  ("src/resume_picker/layout.rs", 34, "Constraint", "Length", "Constraint::Length(1),");
  ("src/resume_picker/layout.rs", 35, "Constraint", "Length", "Constraint::Length(u16::from(gaps >= 3)),");
  ("src/resume_picker/layout.rs", 36, "Constraint", "Length", "Constraint::Length(1),");
  ("src/resume_picker/layout.rs", 37, "Constraint", "Length", "Constraint::Length(u16::from(gaps >= 2)),");
  ("src/resume_picker/layout.rs", 38, "Constraint", "Length", "Constraint::Length(1),");
  ("src/resume_picker/layout.rs", 39, "Constraint", "Length", "Constraint::Length(u16::from(gaps >= 1)),");
  ("src/resume_picker/layout.rs", 40, "Constraint", "Min", "Constraint::Min(area.height.saturating_sub(fixed_chrome_rows + gaps)),");
  ("src/resume_picker/layout.rs", 41, "Constraint", "Length", "Constraint::Length(4),");
  ("src/resume_picker/layout.rs", 62, "Rect", "new", "Rect::new(");
  ("src/resume_picker/layout.rs", 69, "Line", "from", "frame.render_widget_ref(&Line::from(state.action.title().bold()), chrome(header));");
  ("src/resume_picker/layout.rs", 74, "Rect", "new", "let list = Rect::new(");
  ("src/resume_picker/sources_tests.rs", 782, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, 80, 1));");
  ("src/resume_picker.rs", 789, "Rect", "from", "let list_height = usize::from(layout::areas(Rect::from(size)).list.height);");
  ("src/resume_picker.rs", 838, "Rect", "from", "usize::from(layout::areas(Rect::from(screen_size)).list.height);");
  ("src/resume_picker.rs", 2738, "Line", "from", "return Line::from(truncate_text(error, usize::from(width)).red());");
  ("src/resume_picker.rs", 2916, "Rect", "new", "let separator = Rect::new(area.x, area.y, area.width, 1);");
  ("src/resume_picker.rs", 2929, "Rect", "new", "frame.render_widget_ref(&line, Rect::new(area.x, y, area.width, 1));");
  ("src/resume_picker.rs", 2943, "Line", "from", "frame.render_widget_ref(&Line::from(separator.dim()), area);");
  ("src/resume_picker.rs", 2947, "Rect", "new", "let percent_area = Rect::new(");
  ("src/resume_picker.rs", 2954, "Line", "from", "&Line::from(progress_label.set_style(secondary_text_style())),");
  ("src/resume_picker.rs", 3049, "Line", "default", "return vec![line, Line::default()];");
  ("src/resume_picker.rs", 3195, "Line", "default", "Line::default()");
  ("src/resume_picker.rs", 3211, "Rect", "new", "let overlay = Rect::new(");
  ("src/resume_picker.rs", 3226, "Rect", "new", "let line = Rect::new(");
  ("src/resume_picker.rs", 3232, "Line", "from", "frame.render_widget_ref(&Line::from(message.bold()), line);");
  ("src/resume_picker.rs", 3348, "Rect", "new", "let content_area = Rect::new(");
  ("src/resume_picker.rs", 3359, "Rect", "new", "Rect::new(area.x, area.y, area.width, 1),");
  ("src/resume_picker.rs", 3383, "Rect", "new", "frame.render_widget_ref(&line, Rect::new(area.x, y, area.width, 1));");
  ("src/resume_picker.rs", 3402, "Rect", "new", "let rect = Rect::new(area.x, y, area.width, 1);");
  ("src/resume_picker.rs", 3413, "Rect", "new", "Rect::new(");
  ("src/resume_picker.rs", 4046, "Line", "from", "Line::from(line.text.clone()),");
  ("src/resume_picker.rs", 4081, "Line", "from", "Line::from(spans).style(line.style)");
  ("src/resume_picker.rs", 4214, "Line", "from", "Line::from(");
  ("src/resume_picker.rs", 4223, "Line", "from", "return Line::from(\"Could not load sessions. Switch to All to see other backends.\".red());");
  ("src/resume_picker.rs", 4437, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, width, 4));");
  ("src/resume_picker.rs", 4461, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, width, height));");
  ("src/resume_picker.rs", 4777, "Rect", "new", "terminal.set_viewport_area(Rect::new(");
  ("src/resume_picker.rs", 5371, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, width, height));");
  ("src/resume_picker.rs", 5557, "Line", "to_string", ".map(Line::to_string)");
  ("src/resume_picker.rs", 5992, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, width, height));");
  ("src/resume_picker.rs", 6208, "Rect", "new", "let area = Rect::new(");
  ("src/resume_picker.rs", 6594, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, width, 1));");
  ("src/resume_picker.rs", 6678, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, width, 3));");
  ("src/resume_picker.rs", 6850, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, 80, 2));");
  ("src/resume_picker.rs", 6920, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, width, height));");
  ("src/resume_picker.rs", 6978, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, width, height));");
  ("src/resume_picker.rs", 7033, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, width, height));");
  ("src/resume_picker.rs", 7085, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, width, height));");
  ("src/resume_picker_color_tests.rs", 52, "Rect", "new", "let area = Rect::new(");
  ("src/resume_picker_color_tests.rs", 62, "Rect", "new", "Rect::new(/*x*/ 0, y as u16, /*width*/ 40, /*height*/ 1),");
  ("src/resume_picker_color_tests.rs", 122, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 1);");
  ("src/resume_picker_color_tests.rs", 199, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/resume_picker_color_tests.rs", 301, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/shortcut_help.rs", 59, "Line", "width", ".map(|group| group.iter().map(Line::width).max().unwrap_or(/*default*/ 0))");
  ("src/shortcut_help.rs", 67, "Line", "default", "right.push(Line::default());");
  ("src/shortcut_help.rs", 76, "Line", "default", "result.push(Line::default());");
  ("src/shortcut_help.rs", 88, "Line", "default", "let mut line = Line::default();");
  ("src/sidebar_chooser/file_list.rs", 19, "Line", "from", "Line::from(format!(\"{marker} {symbol} {}\", filename_label(name, width))).style(fill)");
  ("src/sidebar_chooser/file_list.rs", 111, "Line", "from", "Line::from(title).bold().render(header, buf);");
  ("src/sidebar_chooser/file_list.rs", 119, "Line", "styled", "Line::styled(label, crate::style::secondary_text_style()).render(row, buf);");
  ("src/sidebar_chooser.rs", 43, "Rect", "new", "Rect::new(area.x + 1, y, area.width.saturating_sub(3), 1)");
  ("src/sidebar_chooser.rs", 47, "Line", "from", "let full = Line::from(full);");
  ("src/sidebar_chooser.rs", 51, "Line", "from", "Line::from(\"\xe2\x86\x90/\xe2\x86\x92 resize \xc2\xb7 Enter/Esc done\").dim()");
  ("src/sidebar_chooser.rs", 343, "Line", "from", "SidebarTab::Document(id) => Line::from(document_title(id, width)),");
  ("src/sidebar_chooser.rs", 344, "Line", "from", "SidebarTab::Subagents => Line::from(middle_label(");
  ("src/sidebar_chooser.rs", 360, "Line", "from", "tabs.label_style.render(Line::from(name), width)");
  ("src/sidebar_chooser.rs", 620, "Rect", "new", "Rect::new(row.x + range.start, row.y, range.end - range.start, 1),");
  ("src/sidebar_chooser.rs", 670, "Line", "from", "lines.extend([Line::from(\"File path\").bold(), Line::default()]);");
  ("src/sidebar_chooser.rs", 670, "Line", "default", "lines.extend([Line::from(\"File path\").bold(), Line::default()]);");
  ("src/sidebar_chooser.rs", 674, "Line", "from", "lines.extend(path.into_iter().skip(top).take(visible).map(Line::from));");
  ("src/sidebar_chooser.rs", 675, "Paragraph", "new", "ratatui::widgets::Paragraph::new(lines).render(body, buf);");
  ("src/sidebar_chooser.rs", 732, "Rect", "new", "Rect::new(");
  ("src/sidebar_chooser.rs", 744, "Line", "from", "paint(2, Line::from(\"Open in sidebar\").bold());");
  ("src/sidebar_chooser.rs", 750, "Line", "from", "paint(offset, Line::from(text).dim());");
  ("src/sidebar_chooser.rs", 766, "Line", "from", "Line::from(vec![");
  ("src/sidebar_chooser.rs", 773, "Line", "from", "Discovery::Failed(error) => paint(3, Line::from(error.as_str().red())),");
  ("src/sidebar_chooser.rs", 774, "Line", "from", "Discovery::Idle if tabs.files_loading => paint(3, Line::from(\"Loading older files\xe2\x80\xa6\").dim()),");
  ("src/sidebar_chooser.rs", 797, "Line", "from", "Line::from(vec![format!(\"{title:<pad$}\").into(), detail]).style(fill),");
  ("src/sidebar_chooser.rs", 800, "Line", "from", "paint(y, Line::from(title).style(fill));");
  ("src/sidebar_chooser.rs", 801, "Line", "from", "paint(y + 1, Line::from(vec![\"    \".into(), detail]).style(fill));");
  ("src/sidebar_chooser.rs", 808, "Line", "from", "Line::from(format!(\"Side chats  {total}\")).style(secondary),");
  ("src/sidebar_chooser.rs", 815, "Line", "from", "Line::from(format!(\"Subagents  {total}\")).style(secondary),");
  ("src/sidebar_chooser.rs", 831, "Line", "from", "paint(y, Line::from(format!(\"{group}  {total}\")).style(secondary));");
  ("src/sidebar_chooser.rs", 859, "Line", "from", "Line::from(format!(\"    {status}\")).style(subtitle),");
  ("src/sidebar_chooser.rs", 872, "Line", "from", "Line::from(format!(\"{marker}   {label}\")).style(fill),");
  ("src/sidebar_chooser.rs", 900, "Line", "from", "Line::from(vec![");
  ("src/sidebar_chooser.rs", 912, "Line", "from", "Line::from(format!(\"    {directory}\")).style(subtitle),");
  ("src/sidebar_chooser.rs", 958, "Line", "from", "Line::from(title),");
  ("src/sidebar_chooser.rs", 966, "Line", "from", ".render(Line::from(title), width.saturating_sub(4))");
  ("src/sidebar_chooser.rs", 970, "Line", "from", "let line = Line::from(spans).style(fill);");
  ("src/sidebar_chooser.rs", 983, "Line", "from", "let line = Line::from(format!(\"    {preview}\")).style(subtitle);");
  ("src/sidebar_chooser.rs", 996, "Line", "from", "Line::from(glyph)");
  ("src/sidebar_chooser.rs", 998, "Rect", "new", ".render(Rect::new(area.right() - 2, y, 1, 1), buf);");
  ("src/sidebar_image.rs", 95, "Line", "from", "Line::from(self.label.as_str()).dim().render(area, buf);");
  ("src/sidebar_image.rs", 104, "Rect", "new", "let body = Rect::new(area.x, area.y.saturating_add(1), area.width, rows);");
  ("src/sidebar_image.rs", 163, "Rect", "new", "area: Rect::new(");
  ("src/sidebar_image_tests.rs", 64, "Rect", "new", "let area = Rect::new(0, 0, 24, 8);");
  ("src/sidebar_tab_strip.rs", 59, "Rect", "new", "let rect = |offset, width| Rect::new(area.x + offset, area.y, width, height);");
  ("src/sidebar_tab_strip.rs", 159, "Line", "from", "Line::from(\" \xc3\x97 \").style(tab_style(id)).render(rect, buf);");
  ("src/sidebar_tab_strip.rs", 167, "Line", "from", "Line::from(glyph).style(arrow).render(rect, buf)");
  ("src/sidebar_tab_strip.rs", 204, "Line", "from", "Line::from(text).style(style).render(area, buf);");
  ("src/startup_draft_layout_tests.rs", 16, "Rect", "new", "let area = Rect::new(");
  ("src/startup_draft_layout_tests.rs", 39, "Rect", "new", "let area = Rect::new(");
  ("src/startup_draft_layout_tests.rs", 81, "Rect", "new", "let area = Rect::new(");
  ("src/startup_draft_tests.rs", 233, "Rect", "new", "let area = Rect::new(");
  ("src/startup_draft_tests.rs", 292, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/startup_draft_tests.rs", 330, "Rect", "new", "let area = Rect::new(");
  ("src/startup_hooks_review.rs", 253, "Line", "from", "header.push(Line::from(\"Hooks need review\".bold()));");
  ("src/startup_hooks_review.rs", 254, "Paragraph", "new", "header.push(Paragraph::new(Line::from(count_line).yellow()).wrap(Wrap { trim: false }));");
  ("src/startup_hooks_review.rs", 254, "Line", "from", "header.push(Paragraph::new(Line::from(count_line).yellow()).wrap(Wrap { trim: false }));");
  ("src/startup_hooks_review.rs", 256, "Paragraph", "new", "Paragraph::new(Line::from(");
  ("src/startup_hooks_review.rs", 256, "Line", "from", "Paragraph::new(Line::from(");
  ("src/startup_hooks_review.rs", 262, "Paragraph", "new", "header.push(Paragraph::new(Line::from(error.to_string()).red()).wrap(Wrap { trim: false }));");
  ("src/startup_hooks_review.rs", 262, "Line", "from", "header.push(Paragraph::new(Line::from(error.to_string()).red()).wrap(Wrap { trim: false }));");
  ("src/startup_hooks_review.rs", 264, "Line", "from", "header.push(Line::from(\"Trusting hooks...\".dim()));");
  ("src/startup_hooks_review.rs", 329, "Rect", "new", "let view_area = Rect::new(");
  ("src/startup_hooks_review.rs", 420, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/status/card.rs", 503, "Line", "from", "let value_spans = if line_width(&Line::from(full_value_spans.clone()))");
  ("src/status/card.rs", 511, "Line", "from", "let base_line = Line::from(base_spans.clone());");
  ("src/status/card.rs", 522, "Line", "from", "if line_width(&Line::from(inline_spans.clone())) <= available_inner_width {");
  ("src/status/card.rs", 523, "Line", "from", "lines.push(Line::from(inline_spans));");
  ("src/status/card.rs", 561, "Line", "from", "lines.push(Line::from(");
  ("src/status/card.rs", 824, "Line", "from", "Line::from(\"Local background server\")");
  ("src/status/card.rs", 830, "Line", "from", "Line::from(spans)");
  ("src/status/card.rs", 908, "Line", "from", "if line_width(&Line::from(spans.clone())) + bar.chars().count() < value_width {");
  ("src/status/card.rs", 937, "Line", "from", "[Line::from(title)],");
  ("src/status/card.rs", 940, "Line", "default", "rendered.push(Line::default());");
  ("src/status/card.rs", 945, "Line", "from", "Line::from(vec![");
  ("src/status/card.rs", 960, "Line", "default", "rendered.push(Line::default());");
  ("src/status/format.rs", 38, "Line", "default", "lines: vec![Line::default()],");
  ("src/status/format.rs", 101, "Line", "from", "lines: vec![Line::from(self.full_spans(label, spans))],");
  ("src/status/format.rs", 124, "Line", "from", "Line::from(all_spans)");
  ("src/status/thread_usage.rs", 141, "Line", "from", "rows.push(formatter.wrapped_row(label, Line::from(value), value_width));");
  ("src/status_indicator_widget/effects_tests.rs", 17, "Line", "from", "Line::from(self.header_spans(now, /*columns*/ 80)).to_string()");
  ("src/status_indicator_widget.rs", 274, "Line", "from", ".initial_indent(Line::from(DETAILS_PREFIX.dim()))");
  ("src/status_indicator_widget.rs", 275, "Line", "from", ".subsequent_indent(Line::from(Span::from(\" \".repeat(prefix_width)).dim()))");
  ("src/status_indicator_widget.rs", 358, "Line", "from", "Line::from(spans),");
  ("src/status_indicator_widget.rs", 381, "Line", "from", "let mut header = Line::from(spans);");
  ("src/status_indicator_widget.rs", 390, "Line", "from", "Line::from(vec![DETAILS_PREFIX.dim(), message.clone().dim()]),");
  ("src/status_indicator_widget.rs", 429, "Paragraph", "new", "Paragraph::new(Text::from(self.lines(area.width))).render(area, buf);");
  ("src/status_indicator_widget.rs", 484, "Rect", "new", "let area = Rect::new(0, 0, 80, 1);");
  ("src/streaming/controller.rs", 929, "Line", "from", "out_lines.push(HyperlinkLine::new(Line::from(\" \")));");
  ("src/streaming/controller.rs", 934, "Line", "from", "plan_lines.push(HyperlinkLine::new(Line::from(\" \")));");
  ("src/streaming/controller.rs", 938, "Line", "from", "plan_lines.push(HyperlinkLine::new(Line::from(\" \")));");
  ("src/streaming/controller.rs", 1123, "Line", "from", "ctrl.core.render.lines = vec![Line::from(\"tail line\").into()];");
  ("src/streaming/controller.rs", 1136, "Line", "from", "ctrl.core.render.lines = vec![Line::from(\"tail line\").into()];");
  ("src/streaming/controller.rs", 1884, "Line", "from", "Line::from(plain.chars().skip(2).collect::<String>())");
  ("src/streaming/controller_preview_tests.rs", 18, "Line", "from", "Line::from(\"Before\"),");
  ("src/streaming/controller_preview_tests.rs", 44, "Line", "from", "Line::from(\"\xe2\x80\xa6\"),");
  ("src/streaming/controller_preview_tests.rs", 50, "Line", "from", "vec![Line::from(\"\xe2\x80\xa6\"), Line::from(\"after.\")]");
  ("src/streaming/controller_preview_tests.rs", 50, "Line", "from", "vec![Line::from(\"\xe2\x80\xa6\"), Line::from(\"after.\")]");
  ("src/streaming/controller_preview_tests.rs", 65, "Line", "to_string", ".map(Line::to_string)");
  ("src/streaming/controller_preview_tests.rs", 70, "Line", "from", "assert_eq!(rendered.first(), Some(&Line::from(\"\xe2\x80\xa6\")));");
  ("src/streaming/controller_preview_tests.rs", 93, "Line", "from", "vec![Line::from(\"Before Open after.\")],");
  ("src/streaming/controller_preview_tests.rs", 110, "Line", "from", "vec![Line::from(\"[unfinished Inspect\")]");
  ("src/streaming/controller_preview_tests.rs", 147, "Line", "from", "Line::from(\"Type ` then\"),");
  ("src/streaming/controller_preview_tests.rs", 235, "Line", "from", "vec![Line::from(prefix)]");
  ("src/streaming/controller_preview_tests.rs", 240, "Line", "from", "vec![Line::from(prefix)],");
  ("src/streaming/controller_preview_tests.rs", 471, "Line", "from", "assert_eq!(preview.first(), Some(&Line::from(\"\xe2\x80\xa6\")));");
  ("src/streaming/controller_preview_tests.rs", 474, "Line", "to_string", ".map(Line::to_string)");
  ("src/streaming/controller_preview_tests.rs", 494, "Line", "to_string", "insta::assert_debug_snapshot!(lines.iter().map(Line::to_string).collect::<Vec<_>>(), @r#\"");
  ("src/streaming/controller_preview_tests.rs", 507, "Line", "from", "vec![Line::from(\"prose after code\")],");
  ("src/streaming/controller_preview_tests.rs", 522, "Line", "from", "Line::from(\"City\"),");
  ("src/streaming/controller_preview_tests.rs", 536, "Line", "from", "assert_eq!(tail.last(), Some(&Line::from(\"prose after the table\")));");
  ("src/streaming/mod.rs", 125, "Line", "from", "state.enqueue(vec![HyperlinkLine::new(Line::from(\"one\"))]);");
  ("src/streaming/mod.rs", 128, "Line", "from", "assert_eq!(drained, vec![HyperlinkLine::new(Line::from(\"one\"))]);");
  ("src/streaming/prose_preview.rs", 114, "Line", "from", ".map(|line| HyperlinkLine::new(Line::from(line.into_owned())))");
  ("src/streaming/prose_preview.rs", 118, "Line", "from", "lines.insert(0, HyperlinkLine::new(Line::from(\"\xe2\x80\xa6\")));");
  ("src/streaming/render.rs", 276, "Line", "default", "self.lines.push(HyperlinkLine::new(Line::default()));");
  ("src/style/contrast_tests.rs", 86, "Rect", "new", "let area = Rect::new(");
  ("src/style/contrast_tests.rs", 91, "Line", "from", "Line::from(\"\xe2\x80\xba resume\")");
  ("src/style/contrast_tests.rs", 122, "Rect", "new", "let area = Rect::new(");
  ("src/style/contrast_tests.rs", 127, "Line", "from", "Line::from(\"\xe2\x80\xba\")");
  ("src/summary_shimmer_tests.rs", 107, "Line", "from", "let label = ratatui::text::Line::from(spans).to_string();");
  ("src/terminal_hyperlinks/bidi.rs", 266, "Line", "default", "let mut visual = HyperlinkLine::new(Line::default().style(line.line.style));");
  ("src/terminal_hyperlinks/paragraph.rs", 49, "Paragraph", "new", "paragraph: Paragraph::new(Text::from(visible_lines_ref(lines)))");
  ("src/terminal_hyperlinks/paragraph.rs", 88, "Rect", "new", "line.render(Rect::new(area.x, area.y + row as u16, area.width, 1), buf);");
  ("src/terminal_hyperlinks/paragraph.rs", 112, "Paragraph", "new", "Paragraph::new(line_to_borrowed(&self.line)).render(area, buf);");
  ("src/terminal_hyperlinks/paragraph.rs", 128, "Rect", "new", "Rect::new(area.x + start, area.y, end.saturating_sub(start), 1),");
  ("src/terminal_hyperlinks/source.rs", 72, "Line", "default", "continuation_indent: Line::default(),");
  ("src/terminal_hyperlinks/source.rs", 101, "Line", "from", "Line::from(");
  ("src/terminal_hyperlinks.rs", 532, "Line", "from", "Self::new(Line::from(text))");
  ("src/terminal_hyperlinks.rs", 538, "Line", "from", "Self::new(Line::from(text))");
  ("src/terminal_hyperlinks.rs", 585, "Line", "from", "line.line = Line::from(spans).style(line.line.style);");
  ("src/terminal_hyperlinks.rs", 1152, "Paragraph", "new", "Paragraph::new(Text::from(line_to_borrowed(&line.line))).wrap(Wrap { trim: false });");
  ("src/terminal_hyperlinks.rs", 1160, "Rect", "new", "let layout_area = Rect::new(");
  ("src/terminal_hyperlinks.rs", 1185, "Line", "from", "Line::from(text.trim_end().to_string())");
  ("src/terminal_hyperlinks.rs", 1325, "Line", "from", "HyperlinkLine::new(Line::from(text.clone())).width(),");
  ("src/terminal_hyperlinks.rs", 1358, "Line", "from", "line: Line::from(destination),");
  ("src/terminal_hyperlinks.rs", 1370, "Line", "from", "decorate_spans(&HyperlinkLine::new(Line::from(\"not linked\"))),");
  ("src/terminal_hyperlinks.rs", 1377, "Line", "from", "let mut source = HyperlinkLine::new(Line::from(\"here here\"));");
  ("src/terminal_hyperlinks.rs", 1383, "Line", "from", "let wrapped = remap_wrapped_line(&source, vec![Line::from(\"here here\")]);");
  ("src/terminal_hyperlinks.rs", 1401, "Line", "from", "let mut source = HyperlinkLine::new(Line::from(text));");
  ("src/terminal_hyperlinks.rs", 1414, "Line", "from", "Line::from(\"  alpha \xf0\x9f\x98\x80here\"),");
  ("src/terminal_hyperlinks.rs", 1415, "Line", "from", "Line::from(\"    middle there end\"),");
  ("src/terminal_hyperlinks.rs", 1424, "Line", "from", "line: Line::from(\"  alpha \xf0\x9f\x98\x80here\"),");
  ("src/terminal_hyperlinks.rs", 1432, "Line", "from", "line: Line::from(\"    middle there end\"),");
  ("src/terminal_hyperlinks.rs", 1445, "Line", "from", "let mut line = HyperlinkLine::new(Line::from(format!(\"See {destination} now\")));");
  ("src/terminal_hyperlinks.rs", 1450, "Rect", "new", "let area = Rect::new(");
  ("src/terminal_hyperlinks.rs", 1475, "Line", "default", "let mut hidden = HyperlinkLine::new(Line::default());");
  ("src/terminal_hyperlinks.rs", 1477, "Line", "from", "let mut visible = HyperlinkLine::new(Line::from(\"prefix \"));");
  ("src/terminal_hyperlinks.rs", 1479, "Line", "default", "let mut trailing = HyperlinkLine::new(Line::default());");
  ("src/terminal_hyperlinks.rs", 1483, "Rect", "new", "let area = Rect::new(");
  ("src/terminal_hyperlinks.rs", 1519, "Line", "from", "let mut line = HyperlinkLine::new(Line::from(\"\xe5\x89\x8d\xe6\x96\x87 \"));");
  ("src/terminal_hyperlinks.rs", 1522, "Rect", "new", "let area = Rect::new(");
  ("src/terminal_hyperlinks.rs", 1527, "Paragraph", "new", "Paragraph::new(Text::from(line.line.clone()))");
  ("src/terminal_hyperlinks.rs", 1547, "Line", "from", "let mut line = HyperlinkLine::new(Line::from(\"\xef\xbd\xb6\xef\xbe\x9e \"));");
  ("src/terminal_hyperlinks.rs", 1550, "Rect", "new", "let area = Rect::new(");
  ("src/terminal_hyperlinks.rs", 1555, "Paragraph", "new", "Paragraph::new(Text::from(line.line.clone()))");
  ("src/terminal_hyperlinks.rs", 1575, "Line", "from", "let mut line = HyperlinkLine::new(Line::from(\"prefix \"));");
  ("src/terminal_hyperlinks.rs", 1579, "Rect", "new", "let area = Rect::new(");
  ("src/terminal_hyperlinks.rs", 1589, "Paragraph", "new", "Paragraph::new(Text::from(line.line.clone()))");
  ("src/terminal_hyperlinks.rs", 1610, "Line", "from", "let mut line = HyperlinkLine::new(Line::from(\"\xef\xbd\xb6\xef\xbe\x9e tail\"));");
  ("src/terminal_hyperlinks.rs", 1615, "Rect", "new", "let area = Rect::new(");
  ("src/terminal_hyperlinks.rs", 1621, "Paragraph", "new", "Paragraph::new(Text::from(line.line.clone())).render(area, &mut next);");
  ("src/terminal_hyperlinks.rs", 1647, "Rect", "new", "let area = Rect::new(");
  ("src/terminal_hyperlinks.rs", 1694, "Line", "from", "line: Line::from(\"view\"),");
  ("src/terminal_hyperlinks_tests.rs", 19, "Line", "from", "line: Line::from(\"visible\"),");
  ("src/terminal_hyperlinks_tests.rs", 62, "Line", "from", "let line = annotate_web_urls_in_line(Line::from(format!(\"\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb {destination} tail\")));");
  ("src/terminal_hyperlinks_tests.rs", 76, "Line", "from", "let source = annotate_web_urls_in_line(Line::from(text.clone()));");
  ("src/theme_picker.rs", 229, "Line", "from", "let first_line = wrapped.into_iter().next().unwrap_or_else(|| Line::from(\"\"));");
  ("src/theme_picker.rs", 231, "Rect", "new", "Rect::new(area.x.saturating_add(left_pad), y, render_width, 1),");
  ("src/theme_picker.rs", 419, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/theme_picker_model_tests.rs", 60, "Rect", "new", "let area = Rect::new(");
  ("src/thread_label.rs", 48, "Line", "from", "Self::Cloud => self.render(Line::from(title.to_owned()), width).to_string(),");
  ("src/thread_links_tests.rs", 30, "Line", "default", "let mut line = HyperlinkLine::new(Line::default());");
  ("src/tool_output.rs", 80, "Line", "default", "let mut bounded = Line::default().style(line.style);");
  ("src/tool_output_tests.rs", 13, "Line", "from", "lines.into_iter().map(Line::from),");
  ("src/tool_output_tests.rs", 34, "Line", "default", "let lines = vec![\"first\".red().into(), Line::default(), \"last\".dim().into()];");
  ("src/tool_output_tests.rs", 44, "Line", "from", "let line = Line::from(\"one   two three four five\".red());");
  ("src/tool_output_tests.rs", 72, "Line", "from", "Line::from(text.red()),");
  ("src/tool_output_tests.rs", 95, "Line", "default", "std::iter::repeat_n(Line::default(), /*n*/ 100_000).inspect(|_| rendered += 1),");
  ("src/tool_output_tests.rs", 111, "Line", "from", "Line::from(vec![\"e\".red(), marks.clone().dim(), marks.clone().blue()]),");
  ("src/tool_output_tests.rs", 117, "Line", "from", "let expected_line = Line::from(vec![");
  ("src/tool_output_tests.rs", 226, "Line", "from", "[Line::from(text)],");
  ("src/transcript_image/composer.rs", 144, "Rect", "new", "let tile = Rect::new(x, area.y, WIDTH, HEIGHT);");
  ("src/transcript_image/composer.rs", 154, "Paragraph", "new", "Paragraph::new(attachment.placeholder.as_str())");
  ("src/transcript_view/activity_tests.rs", 18, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, /*width*/ 32, height);");
  ("src/transcript_view/composer_gap.rs", 100, "Rect", "new", "let target = Rect::new(");
  ("src/transcript_view/composer_gap.rs", 114, "Alignment", "Left", "Some(Alignment::Left) => area.x,");
  ("src/transcript_view/composer_gap.rs", 117, "Rect", "new", "let target = Rect::new(x, area.y, width, /*height*/ 1);");
  ("src/transcript_view/composer_gap.rs", 156, "Line", "from", "let line = first_fitting_line(labels.map(Line::from), width);");
  ("src/transcript_view/composer_gap_tests.rs", 28, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/composer_gap_tests.rs", 98, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 1);");
  ("src/transcript_view/composer_gap_tests.rs", 124, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/composer_gap_tests.rs", 154, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/composer_gap_tests.rs", 218, "Rect", "new", "Some(Rect::new(");
  ("src/transcript_view/composer_gap_tests.rs", 221, "Rect", "new", "Some(Rect::new(");
  ("src/transcript_view/composer_gap_tests.rs", 224, "Rect", "new", "Some(Rect::new(");
  ("src/transcript_view/copy_mode_tests.rs", 378, "Rect", "new", "let area = ratatui::layout::Rect::new(");
  ("src/transcript_view/diff_source_tests.rs", 52, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/disclosure.rs", 182, "Rect", "new", "Rect::new(");
  ("src/transcript_view/disclosure.rs", 225, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/disclosure.rs", 569, "Line", "from", "Line::from(spans)");
  ("src/transcript_view/disclosure.rs", 583, "Line", "from", "Line::from(spans)");
  ("src/transcript_view/document.rs", 95, "Rect", "new", "let text = Rect::new(area.x + gutter, area.y, area.width - gutter, area.height);");
  ("src/transcript_view/document.rs", 106, "Line", "from", "Line::from(line.to_string())");
  ("src/transcript_view/document.rs", 109, "Rect", "new", ".render(Rect::new(area.x, y, digits, /*height*/ 1), buf);");
  ("src/transcript_view/dot_navigation.rs", 69, "Rect", "new", "self.measured_dot_frame = Some(self.begin_frame(Rect::new(0, 0, width, cap), cells));");
  ("src/transcript_view/dot_navigation.rs", 599, "Line", "from", "let mut line = Line::from(text);");
  ("src/transcript_view/follow_control.rs", 31, "Rect", "new", "let target = Rect::new(");
  ("src/transcript_view/follow_control.rs", 49, "Paragraph", "new", "Paragraph::new(label).style(style).render(target, buf);");
  ("src/transcript_view/follow_control_tests.rs", 16, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 4);");
  ("src/transcript_view/follow_control_tests.rs", 19, "Rect", "new", "Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 3),");
  ("src/transcript_view/follow_control_tests.rs", 24, "Rect", "new", "Some(Rect::new(");
  ("src/transcript_view/follow_control_tests.rs", 109, "Rect", "new", "let gap = Rect::new(");
  ("src/transcript_view/follow_control_tests.rs", 187, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/follow_control_tests.rs", 192, "Rect", "new", "Rect::new(");
  ("src/transcript_view/follow_control_tests.rs", 199, "Rect", "new", "Some(Rect::new(");
  ("src/transcript_view/follow_control_tests.rs", 318, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(");
  ("src/transcript_view/follow_control_tests.rs", 345, "Rect", "new", "let short = Rect::new(");
  ("src/transcript_view/follow_control_tests.rs", 374, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, /*width*/ 120, height);");
  ("src/transcript_view/footer.rs", 36, "Line", "from", "Line::from(format!(\"Copy {}\", mode.label.to_lowercase())).bold(),");
  ("src/transcript_view/footer.rs", 238, "Line", "from", "Line::from(spans)");
  ("src/transcript_view/footer.rs", 242, "Line", "from", "Line::from(spans)");
  ("src/transcript_view/footer.rs", 244, "Line", "from", "Line::from(\"New activity\").dim()");
  ("src/transcript_view/footer.rs", 248, "Line", "from", "Line::from(spans)");
  ("src/transcript_view/footer.rs", 288, "Line", "from", "return Line::from(spans);");
  ("src/transcript_view/footer.rs", 294, "Line", "from", "return Line::from(spans);");
  ("src/transcript_view/footer.rs", 321, "Line", "from", "Line::from(spans)");
  ("src/transcript_view/footer.rs", 413, "Line", "from", "Line::from(spans)");
  ("src/transcript_view/footer_tests.rs", 117, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/footer_tests.rs", 451, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/footer_tests.rs", 533, "Rect", "new", "let hidden = Rect::new(");
  ("src/transcript_view/footer_tests.rs", 581, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/footer_tests.rs", 588, "Paragraph", "new", "Paragraph::new(footer.text).render(area, &mut buffer);");
  ("src/transcript_view/history_scroll.rs", 6, "Constraint", "Length", "use ratatui::layout::Constraint::Length;");
  ("src/transcript_view/history_scroll.rs", 35, "Paragraph", "new", "let mut label = Paragraph::new(message).centered().dim();");
  ("src/transcript_view/history_scroll.rs", 37, "Block", "bordered", "label = label.block(Block::bordered());");
  ("src/transcript_view/input.rs", 215, "Rect", "new", "let area = Rect::new(self.area.x, y, self.area.width, /*height*/ 1);");
  ("src/transcript_view/input_tests.rs", 18, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/input_tests.rs", 68, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/input_tests.rs", 122, "Rect", "new", "let area = Rect::new(/*x*/ 2, /*y*/ 1, width, /*height*/ 8);");
  ("src/transcript_view/input_tests.rs", 264, "Rect", "positions", ".flat_map(Rect::positions)");
  ("src/transcript_view/input_tests.rs", 324, "Rect", "positions", ".flat_map(Rect::positions)");
  ("src/transcript_view/input_tests.rs", 358, "Rect", "positions", ".flat_map(Rect::positions)");
  ("src/transcript_view/input_tests.rs", 451, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/layout.rs", 86, "Line", "from", "if Line::from(format!(\"{label}{hint}\")).width() + indent <= usize::from(width) {");
  ("src/transcript_view/layout_tests.rs", 217, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/layout_tests.rs", 305, "Rect", "new", "let area = Rect::new(0, 0, 48, 12);");
  ("src/transcript_view/layout_tests.rs", 352, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/layout_tests.rs", 436, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/layout_tests.rs", 508, "Rect", "new", "let short = Rect::new(");
  ("src/transcript_view/layout_tests.rs", 581, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/layout_tests.rs", 675, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/layout_tests.rs", 779, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/markdown_copy_tests.rs", 25, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/markdown_copy_tests.rs", 464, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/markdown_copy_tests.rs", 480, "Rect", "new", "let narrow = Rect::new(");
  ("src/transcript_view/markdown_copy_tests.rs", 666, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/markdown_copy_tests.rs", 701, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/markdown_element_copy_tests.rs", 204, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/mutations_tests.rs", 15, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 2);");
  ("src/transcript_view/mutations_tests.rs", 164, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/prompt_header.rs", 59, "Line", "from", "Line::from(vec![");
  ("src/transcript_view/prompt_header_tests.rs", 109, "Rect", "new", "let mut expected = Buffer::empty(Rect::new(");
  ("src/transcript_view/prompt_style_tests.rs", 23, "Line", "from", "HyperlinkLine::new(Line::from(\"\").style(style)),");
  ("src/transcript_view/prompt_style_tests.rs", 24, "Line", "from", "HyperlinkLine::new(Line::from(vec![\"A\".bold(), \"\xe7\x95\x8c\".cyan()]).style(style)),");
  ("src/transcript_view/prompt_style_tests.rs", 25, "Line", "from", "HyperlinkLine::new(Line::from(\"\").style(style)),");
  ("src/transcript_view/prompt_style_tests.rs", 29, "Rect", "new", "let outer = Rect::new(");
  ("src/transcript_view/prompt_style_tests.rs", 32, "Rect", "new", "let viewport = Rect::new(");
  ("src/transcript_view/prompt_style_tests.rs", 40, "Rect", "new", "Rect::new(");
  ("src/transcript_view/prompt_style_tests.rs", 72, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/prompt_style_tests.rs", 113, "Line", "from", "let mut line = HyperlinkLine::new(Line::from(\"ab\").right_aligned().style(style));");
  ("src/transcript_view/prompt_style_tests.rs", 118, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/right_click_copy_tests.rs", 55, "Rect", "new", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/transcript_view/right_click_copy_tests.rs", 59, "Rect", "new", "Rect::new(");
  ("src/transcript_view/right_click_copy_tests.rs", 66, "Rect", "new", "Some(Rect::new(");
  ("src/transcript_view/search.rs", 761, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_footer.rs", 15, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 1);");
  ("src/transcript_view/search_footer.rs", 18, "Line", "from", "Line::from(\"Find: \").dim().render(");
  ("src/transcript_view/search_footer.rs", 19, "Rect", "new", "Rect::new(/*x*/ 0, /*y*/ 0, prefix_width, /*height*/ 1),");
  ("src/transcript_view/search_footer.rs", 22, "Rect", "new", "let query_area = Rect::new(");
  ("src/transcript_view/search_footer.rs", 41, "Line", "from", "Some((Line::from(spans), cursor_column))");
  ("src/transcript_view/search_tests.rs", 75, "Rect", "new", "let area = Rect::new(0, 0, 60, 8);");
  ("src/transcript_view/search_tests.rs", 145, "Rect", "new", "let area = Rect::new(0, 0, 60, 12);");
  ("src/transcript_view/search_tests.rs", 176, "Rect", "new", "let wide = Rect::new(0, 0, 40, 8);");
  ("src/transcript_view/search_tests.rs", 179, "Rect", "new", "let small = Rect::new(0, 0, 40, 2);");
  ("src/transcript_view/search_tests.rs", 212, "Rect", "new", "let area = Rect::new(0, 0, 50, 8);");
  ("src/transcript_view/search_tests.rs", 245, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 267, "Rect", "new", "let area = Rect::new(0, 0, 88, 6);");
  ("src/transcript_view/search_tests.rs", 294, "Rect", "new", "let area = Rect::new(0, 0, 60, 6);");
  ("src/transcript_view/search_tests.rs", 344, "Rect", "new", "let area = Rect::new(0, 0, 60, 12);");
  ("src/transcript_view/search_tests.rs", 391, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 472, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 544, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, /*width*/ 6, height);");
  ("src/transcript_view/search_tests.rs", 562, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 610, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 656, "Rect", "new", "area: Rect::new(");
  ("src/transcript_view/search_tests.rs", 692, "Rect", "new", "area: Rect::new(");
  ("src/transcript_view/search_tests.rs", 741, "Rect", "new", "area: Rect::new(");
  ("src/transcript_view/search_tests.rs", 761, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 821, "Rect", "new", "area: Rect::new(");
  ("src/transcript_view/search_tests.rs", 869, "Rect", "new", "area: Rect::new(");
  ("src/transcript_view/search_tests.rs", 930, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 976, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 1086, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 1139, "Rect", "new", "area: Rect::new(");
  ("src/transcript_view/search_tests.rs", 1228, "Rect", "new", "area: Rect::new(");
  ("src/transcript_view/search_tests.rs", 1274, "Rect", "new", "area: Rect::new(");
  ("src/transcript_view/search_tests.rs", 1347, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 1465, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 1581, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 1647, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 1749, "Rect", "new", "area: Rect::new(");
  ("src/transcript_view/search_tests.rs", 1798, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 1885, "Rect", "new", "area: Rect::new(");
  ("src/transcript_view/search_tests.rs", 1916, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 2047, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 2105, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/search_tests.rs", 2199, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/select_mode.rs", 677, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/select_mode_tests.rs", 17, "Line", "from", ".map(|line| Line::from((*line).to_owned()))");
  ("src/transcript_view/select_mode_tests.rs", 22, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/select_mode_tests.rs", 583, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/select_mode_tests.rs", 593, "Rect", "new", "let parked_area = Rect::new(");
  ("src/transcript_view/select_mode_tests.rs", 603, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/select_mode_tests.rs", 750, "Rect", "new", "let narrow = Rect::new(");
  ("src/transcript_view/select_mode_tests.rs", 1130, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/select_mode_tests.rs", 1137, "Paragraph", "new", "Paragraph::new(footer.text).render(area, &mut footer_buffer);");
  ("src/transcript_view/selection.rs", 1003, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/selection_tests.rs", 111, "Line", "from", "lines.into_iter().map(Line::from).collect(),");
  ("src/transcript_view/selection_tests.rs", 115, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/selection_tests.rs", 283, "Line", "from", ".map(|line| Line::from((*line).to_owned()))");
  ("src/transcript_view/selection_tests.rs", 295, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/transcript_view/source_cell_tests.rs", 140, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 64);");
  ("src/transcript_view/source_cell_tests.rs", 204, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/source_cell_tests.rs", 236, "Rect", "new", "let wide_area = Rect::new(");
  ("src/transcript_view/source_cell_tests.rs", 255, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/source_cell_tests.rs", 294, "Line", "from", "let line = HyperlinkLine::new(Line::from(vec![");
  ("src/transcript_view/source_cell_tests.rs", 307, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/source_cell_tests.rs", 318, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 30);");
  ("src/transcript_view/table_copy_tests.rs", 335, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/text.rs", 348, "Line", "default", "Line::default(),");
  ("src/transcript_view/text.rs", 355, "Line", "from", "Line::from(format!(\"{}{label}\", \" \".repeat(indent))).dim(),");
  ("src/transcript_view/text.rs", 361, "Line", "from", "Line::from(format!(\"      {command}\")).dim(),");
  ("src/transcript_view/text.rs", 407, "Line", "default", "Line::default(),");
  ("src/transcript_view/text.rs", 843, "Rect", "new", "Rect::new(area.x, area.y + screen_row, area.width, /*height*/ 1);");
  ("src/transcript_view/text.rs", 861, "Paragraph", "new", "Paragraph::new(text).render(row_area, buf);");
  ("src/transcript_view/text.rs", 900, "Alignment", "Left", "Some(Alignment::Left)");
  ("src/transcript_view/text.rs", 902, "Alignment", "Right", "(column >= row.first_column + width).then_some(Alignment::Right)");
  ("src/transcript_view/text.rs", 1163, "Rect", "new", "Rect::new(");
  ("src/transcript_view/text.rs", 1317, "Line", "default", "logical.initial_indent = Line::default();");
  ("src/transcript_view/text.rs", 1318, "Line", "default", "logical.subsequent_indent = Line::default();");
  ("src/transcript_view/text.rs", 1372, "Alignment", "Left", "let first_column = match line.line.alignment.unwrap_or(Alignment::Left) {");
  ("src/transcript_view/text.rs", 1373, "Alignment", "Left", "Alignment::Left => 0,");
  ("src/transcript_view/text.rs", 1374, "Alignment", "Center", "Alignment::Center => (columns / 2).saturating_sub(text_width / 2),");
  ("src/transcript_view/text.rs", 1375, "Alignment", "Right", "Alignment::Right => columns.saturating_sub(text_width),");
  ("src/transcript_view/text_logical.rs", 39, "Line", "default", "line: HyperlinkLine::new(Line::default().style(line.line.style)),");
  ("src/transcript_view/text_logical.rs", 106, "Line", "from", "Line::from(spans).style(line.style)");
  ("src/transcript_view/text_tabs.rs", 193, "Line", "from", "&& adaptive_wrap_line_with_source(&Line::from(text), RtOptions::new(first_width))");
  ("src/transcript_view/text_tabs.rs", 268, "Line", "from", "Line::from(");
  ("src/transcript_view/text_tabs.rs", 286, "Line", "from", "adaptive_wrap_line_to_width(&Line::from(text), RtOptions::new(width))");
  ("src/transcript_view/text_tabs_tests.rs", 16, "Line", "from", "let mut line = HyperlinkLine::new(Line::from(\"\\ttabs:\\t\".green()));");
  ("src/transcript_view/text_tabs_tests.rs", 22, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/text_tabs_tests.rs", 79, "Line", "from", "let mut line = HyperlinkLine::new(Line::from(\"abcdefghi\\t\".green()));");
  ("src/transcript_view/text_tabs_tests.rs", 84, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/text_tabs_tests.rs", 128, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, layout.row_count() as u16);");
  ("src/transcript_view/text_tabs_tests.rs", 150, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/text_tabs_tests.rs", 163, "Line", "from", "let mut line = HyperlinkLine::new(Line::from(\"abcde\\tX\\tY\"));");
  ("src/transcript_view/text_tabs_tests.rs", 173, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/text_tests.rs", 54, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/text_tests.rs", 89, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/text_tests.rs", 121, "Line", "from", "let mut line = HyperlinkLine::new(Line::from(\"read \".green()));");
  ("src/transcript_view/text_tests.rs", 124, "Rect", "new", "let area = Rect::new(");
  ("src/transcript_view/text_tests.rs", 153, "Rect", "new", "let area = Rect::new(0, 0, 40, 1);");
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

(* Negative probes for the round seventy-nine
   production fixes.  Upstream
   terminal_visualization_instructions.rs line 23
   gates the append on existing.trim() (Rust Unicode
   White_Space) and chatwidget/misalignment_policy.rs
   lines 20 and 78-80 gate the steer continuation
   message and the detailed explanation the same way,
   and chatwidget/startup_submission.rs lines 84-88
   gate startup restore on model().trim().is_empty();
   the replica used OCaml String.trim (ASCII only), so
   an NBSP/ideographic-space-only existing instruction
   was kept and appended to instead of standing alone,
   NBSP-only steer/explanation text was accepted
   instead of filtered, and an NBSP-only model let a
   queued startup submission flush.  Now all four use
   Codex_markdown_table_render.trim_whitespace. *)
let unicode_trim_gates_pin =
  let nbsp = "\xc2\xa0" and ideo = "\xe3\x80\x80" in
  let module R = Codex_root_startup_thread_usage_surface in
  let module M =
    Codex_startup_misalignment_warnings_surface
  in
  let viz existing =
    R.with_terminal_visualization_instructions_plan
      ~enabled:true ~existing
  in
  let review steer =
    { M.review_thread_id = "thread-1";
      review_turn_id = "turn-1";
      details =
        { M.detailed_explanation = Some "explanation";
          steer_message = steer };
      identity = 0 }
  in
  let violation_for explanation =
    fst
      (M.on_misalignment_error ~current:None
         ~last_turn_id:None ~thread_id:(Some "thread-1")
         ~turn_id:(Some "turn-1")
         ~details:
           (Some
              { M.detailed_explanation = explanation;
                steer_message = Some "steer" })
         ~realtime_running:false)
  in
  let review_present = function
    | Some { M.review = Some _; _ } -> true
    | _ -> false
  in
  let draft =
    { M.text = "hello"; command_prefix = None;
      text_elements = []; local_images = [];
      remote_image_urls = []; mention_bindings = [];
      pending_pastes = [] }
  in
  let ready model =
    { M.submission =
        Some { M.draft; target = M.Target_startup };
      blocks_direct_input = false; composer_empty = true;
      composer_pending_pastes = false;
      cloud_connection_pending = false;
      thread_stream_disconnected = false;
      read_only = false; cloud_login_alive = true;
      view_backend = None; thread_id = None;
      session_configured = true; model;
      composer_input_enabled = true;
      protected_input = false; plan_streaming = false;
      user_turn_pending_or_running = false;
      user_turn_pending_start = false;
      submissions_paused = false;
      rate_limit_recovery_pending = false;
      recovered_queue = false;
      unconfirmed_messages = false;
      completion_can_yield_focus = false;
      pending_cloud_thread = None; current_draft = draft }
  in
  let flush model =
    let st, effects, _ =
      M.restore_startup_input_when_ready (ready model)
        ~pending_draft:None ~pending_submission:false
        ~draft_restored:false
    in
    (st.M.submission, effects)
  in
  let blocked_submission, blocked_effects =
    flush (nbsp ^ ideo)
  in
  let flushed_submission, flushed_effects = flush "gpt" in
  viz (Some (nbsp ^ ideo))
  = Some R.terminal_visualization_instructions
  && viz (Some (nbsp ^ "keep" ^ ideo))
     = Some
         (nbsp ^ "keep" ^ ideo ^ "\n\n"
          ^ R.terminal_visualization_instructions)
  && viz None
     = Some R.terminal_visualization_instructions
  && R.with_terminal_visualization_instructions_plan
       ~enabled:false ~existing:(Some (nbsp ^ ideo))
     = Some (nbsp ^ ideo)
  && M.continuation_message (review (Some (nbsp ^ ideo)))
     = None
  && M.continuation_message
       (review (Some (nbsp ^ "steer" ^ ideo)))
     = Some (nbsp ^ "steer" ^ ideo)
  && not (review_present (violation_for (Some (nbsp ^ ideo))))
  && review_present (violation_for (Some "explanation"))
  && blocked_submission <> None && blocked_effects = []
  && flushed_submission = None
  && List.mem (M.Prepare_submission true) flushed_effects

let widget_layout_markdown_render_transcript_view_pin =
  List.length embodied_entries = 700
  && count_kind "Line" = 326
  && count_kind "Rect" = 293
  && count_kind "Paragraph" = 58
  && count_kind "Constraint" = 12
  && count_kind "Alignment" = 7
  && count_kind "Layout" = 2
  && count_kind "Block" = 2
  && List.length distinct_files = 104
  && count_head "Rect" "new" = 287
  && count_head "Line" "from" = 254
  && count_head "Paragraph" "new" = 58
  && (match embodied_entries with
      | (path, line, kind, head, _) :: _ ->
          path = "src/markdown_render_tests.rs"
          && line = 773 && kind = "Line"
          && head = "from_iter"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, kind, head, _ ->
          path = "src/transcript_view/text_tests.rs"
          && line = 153 && kind = "Rect" && head = "new"
      | exception _ -> false)
  && unicode_trim_gates_pin
