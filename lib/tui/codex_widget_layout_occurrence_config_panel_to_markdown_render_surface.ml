(* Widget-layout occurrence semantics surface: third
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
   This chunk embodies occurrences 1,401..2,100
   (src/config_panel/config_panel_tests.rs:257 Rect::new
   .. src/markdown_render_tests.rs:765 Line::from_iter;
   Line 486, Rect 104, Paragraph 53, Layout 30,
   Alignment 18, Constraint 9, Block 0; most frequent
   Line::from 350, Rect::new 100, Line::from_iter 59)
   across 75 files, each entry carrying source, line,
   kind, head and trimmed source line.  Embodied 2,100,
   residual 898 of 2,998; next occurrence
   src/markdown_render_tests.rs:773 Line::from_iter.
   No cross-track sums; this ledger counts widget/
   layout branch occurrences only and says nothing
   about correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/config_panel/config_panel_tests.rs", 257, "Rect", "new", "let area = Rect::new(");
  ("src/config_panel/render.rs", 413, "Paragraph", "new", "&Paragraph::new(word_wrap_lines(&self.0, usize::from(area.width))),");
  ("src/config_panel/render.rs", 427, "Line", "from", "Line::from(\"Configuration\".bold()),");
  ("src/config_panel/render.rs", 428, "Line", "from", "Line::from(subtitle.dim()),");
  ("src/custom_terminal/tests/cursor_tests.rs", 15, "Paragraph", "new", ".draw(|frame| Paragraph::new(\"\\n\\n  \xe5\x85\xa9\xe4\xbb\xbd\").render(size.into(), frame.buffer_mut()))");
  ("src/custom_terminal/tests/cursor_tests.rs", 20, "Line", "from", "[\"\xe6\x88\x91\xe6\x9c\x83\", \"3\xe6\x9c\x88\", \"\xe5\x85\xa9\xe4\xbb\xbd\"].map(|text| Line::from(vec![\"\xe2\x80\xa2 \".dim(), text.into()]));");
  ("src/custom_terminal/tests/cursor_tests.rs", 21, "Paragraph", "new", "Paragraph::new(Vec::from(lines)).render(size.into(), frame.buffer_mut());");
  ("src/custom_terminal/tests/cursor_tests.rs", 85, "Rect", "new", "let area = Rect::new(");
  ("src/custom_terminal/tests/cursor_tests.rs", 139, "Rect", "new", "let area = Rect::new(");
  ("src/custom_terminal/tests/cursor_tests.rs", 174, "Rect", "new", "let area = Rect::new(");
  ("src/custom_terminal/tests/cursor_tests.rs", 194, "Paragraph", "new", "Paragraph::new(\"ab  cd  ef\")");
  ("src/custom_terminal/tests/cursor_tests.rs", 222, "Rect", "new", "let area = Rect::new(");
  ("src/custom_terminal/tests/cursor_tests.rs", 253, "Rect", "new", "let area = Rect::new(");
  ("src/custom_terminal/tests/cursor_tests.rs", 267, "Paragraph", "new", "Paragraph::new(\"x\")");
  ("src/custom_terminal/tests/cursor_tests.rs", 288, "Rect", "new", "terminal.set_viewport_area(Rect::new(");
  ("src/custom_terminal/tests/cursor_tests.rs", 311, "Rect", "default", "terminal.set_viewport_area(Rect::default());");
  ("src/custom_terminal/tests/shading_tests.rs", 10, "Rect", "new", "let area = Rect::new(");
  ("src/custom_terminal/tests/shading_tests.rs", 20, "Paragraph", "new", "Paragraph::new(text)");
  ("src/custom_terminal/tests/shading_tests.rs", 41, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 1);");
  ("src/custom_terminal/tests/shading_tests.rs", 73, "Rect", "new", "let area = Rect::new(/*x*/ 5, /*y*/ 2, exposed.end, /*height*/ 1);");
  ("src/custom_terminal/tests/shading_tests.rs", 89, "Rect", "new", "let area = Rect::new(");
  ("src/custom_terminal/tests/shading_tests.rs", 104, "Paragraph", "new", "Paragraph::new(text).style(style).render(area, &mut buf);");
  ("src/custom_terminal.rs", 252, "Rect", "ZERO", "buffers: [Buffer::empty(Rect::ZERO), Buffer::empty(Rect::ZERO)],");
  ("src/custom_terminal.rs", 252, "Rect", "ZERO", "buffers: [Buffer::empty(Rect::ZERO), Buffer::empty(Rect::ZERO)],");
  ("src/custom_terminal.rs", 258, "Rect", "new", "viewport_area: Rect::new(");
  ("src/custom_terminal.rs", 1157, "Rect", "new", "terminal.set_viewport_area(Rect::new(");
  ("src/custom_terminal.rs", 1171, "Line", "from", "Line::from(text).render(");
  ("src/custom_terminal.rs", 1172, "Rect", "new", "Rect::new(");
  ("src/custom_terminal.rs", 1181, "Rect", "new", "area: Rect::new(");
  ("src/custom_terminal.rs", 1242, "Rect", "new", "area: Rect::new(");
  ("src/custom_terminal.rs", 1369, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/custom_terminal.rs", 1393, "Paragraph", "new", "Paragraph::new(vec![");
  ("src/custom_terminal.rs", 1394, "Line", "from", "Line::from(\"probe-08 clean words\"),");
  ("src/custom_terminal.rs", 1395, "Line", "from", "Line::from(\"probe-09 clean words\"),");
  ("src/custom_terminal.rs", 1411, "Rect", "new", "let inline = Rect::new(/*x*/ 0, /*y*/ 3, size.width, /*height*/ 6);");
  ("src/custom_terminal.rs", 1416, "Paragraph", "new", "Paragraph::new(vec![");
  ("src/custom_terminal.rs", 1417, "Line", "from", "Line::from(\" Resume a previous session\"),");
  ("src/custom_terminal.rs", 1418, "Line", "default", "Line::default(),");
  ("src/custom_terminal.rs", 1419, "Line", "from", "Line::from(\" Type to search\".dim()),");
  ("src/custom_terminal.rs", 1432, "Paragraph", "new", "Paragraph::new(vec![");
  ("src/custom_terminal.rs", 1433, "Line", "default", "Line::default(),");
  ("src/custom_terminal.rs", 1434, "Line", "default", "Line::default(),");
  ("src/custom_terminal.rs", 1435, "Line", "from", "Line::from(vec![\"\xe2\x80\xba\".bold(), \" \".into(), \"/resume\".dim()]),");
  ("src/custom_terminal.rs", 1447, "Paragraph", "new", "Paragraph::new(vec![");
  ("src/custom_terminal.rs", 1448, "Line", "default", "Line::default(),");
  ("src/custom_terminal.rs", 1449, "Line", "default", "Line::default(),");
  ("src/custom_terminal.rs", 1450, "Line", "from", "Line::from(vec![");
  ("src/custom_terminal.rs", 1547, "Rect", "new", "terminal.set_viewport_area(Rect::new(");
  ("src/custom_terminal.rs", 1550, "Line", "from", "crate::insert_history::insert_history_lines(&mut terminal, vec![Line::from(\"history\")])");
  ("src/custom_terminal.rs", 1565, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, size.width, size.height);");
  ("src/custom_terminal.rs", 1569, "Paragraph", "new", "Paragraph::new(\"alpha beta\")");
  ("src/custom_terminal.rs", 1603, "Rect", "new", "let area = Rect::new(");
  ("src/custom_terminal.rs", 1625, "Rect", "new", "let area = Rect::new(0, 0, 3, 2);");
  ("src/custom_terminal.rs", 1653, "Rect", "new", "let area = Rect::new(0, 0, 10, 1);");
  ("src/custom_terminal.rs", 1675, "Paragraph", "new", ".draw(|frame| Paragraph::new(text).render(area, frame.buffer_mut()))");
  ("src/custom_terminal.rs", 1689, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/custom_terminal.rs", 1696, "Paragraph", "new", "Paragraph::new(vec![");
  ("src/custom_terminal.rs", 1697, "Line", "from", "Line::from(vec![\"  \".into(), auth_url.as_str().cyan().underlined()]),");
  ("src/custom_terminal.rs", 1742, "Rect", "new", "let area = Rect::new(0, 0, 7, 1);");
  ("src/custom_terminal.rs", 1774, "Rect", "new", "terminal.set_viewport_area(Rect::new(");
  ("src/cwd_prompt.rs", 179, "Line", "from", "Some(Line::from(\"Failed to save working directory preference.\").red())");
  ("src/cwd_prompt.rs", 292, "Paragraph", "new", "Paragraph::new(format!(\"Working directory \xc2\xb7 {action_verb}\").bold())");
  ("src/cwd_prompt.rs", 298, "Paragraph", "new", "Paragraph::new(format!(");
  ("src/cwd_prompt.rs", 331, "Paragraph", "new", "Paragraph::new(Line::from(vec![");
  ("src/cwd_prompt.rs", 331, "Line", "from", "Paragraph::new(Line::from(vec![");
  ("src/daemon_recovery.rs", 145, "Line", "from", "header.push(Line::from(");
  ("src/daemon_recovery.rs", 153, "Paragraph", "new", "header.push(Paragraph::new(issue.reason.clone()).wrap(Wrap { trim: false }));");
  ("src/daemon_recovery.rs", 155, "Paragraph", "new", "header.push(Paragraph::new(");
  ("src/daemon_recovery.rs", 158, "Line", "from", "header.push(Line::from(");
  ("src/daemon_recovery.rs", 163, "Line", "from", "header.push(Line::from(format!(\"  {name} = {enabled}\").dim()));");
  ("src/daemon_recovery.rs", 167, "Line", "from", "header.push(Line::from(format!(\"  and {count} more\").dim()));");
  ("src/daemon_recovery_tests.rs", 35, "Rect", "new", "let area = Rect::new(");
  ("src/diff_render.rs", 334, "Paragraph", "new", "Paragraph::new(visible_lines(lines)).render(area, buf);");
  ("src/diff_render.rs", 355, "Paragraph", "new", "rows.push(Box::new(Paragraph::new(path).wrap(Wrap { trim: false })));");
  ("src/diff_render.rs", 574, "Line", "Insert", "diffy::Line::Insert(t)");
  ("src/diff_render.rs", 575, "Line", "Delete", "| diffy::Line::Delete(t)");
  ("src/diff_render.rs", 576, "Line", "Context", "| diffy::Line::Context(t) => t,");
  ("src/diff_render.rs", 581, "Line", "Insert", "diffy::Line::Insert(_) => {");
  ("src/diff_render.rs", 585, "Line", "Delete", "diffy::Line::Delete(_) => {");
  ("src/diff_render.rs", 589, "Line", "Context", "diffy::Line::Context(_) => {");
  ("src/diff_render.rs", 634, "Line", "Insert", "diffy::Line::Insert(text)");
  ("src/diff_render.rs", 635, "Line", "Delete", "| diffy::Line::Delete(text)");
  ("src/diff_render.rs", 636, "Line", "Context", "| diffy::Line::Context(text) => *text,");
  ("src/diff_render.rs", 648, "Line", "Context", ".filter(|(_, line)| !matches!(line, diffy::Line::Context(_)))");
  ("src/diff_render.rs", 666, "Line", "Insert", "diffy::Line::Insert(text) => {");
  ("src/diff_render.rs", 691, "Line", "Delete", "diffy::Line::Delete(text) => {");
  ("src/diff_render.rs", 716, "Line", "Context", "diffy::Line::Context(text) => {");
  ("src/diff_render.rs", 788, "Line", "Insert", "diffy::Line::Insert(_) => (a + 1, d),");
  ("src/diff_render.rs", 789, "Line", "Delete", "diffy::Line::Delete(_) => (a, d + 1),");
  ("src/diff_render.rs", 790, "Line", "Context", "diffy::Line::Context(_) => (a, d),");
  ("src/diff_render.rs", 1317, "Rect", "new", "let area = Rect::new(");
  ("src/diff_render.rs", 1321, "Paragraph", "new", "Paragraph::new(lines).render(area, &mut buffer);");
  ("src/diff_render.rs", 1391, "Paragraph", "new", "Paragraph::new(Text::from(lines))");
  ("src/diff_render.rs", 1809, "Rect", "new", "let area = Rect::new(");
  ("src/diff_render.rs", 1817, "Paragraph", "new", "Paragraph::new(restored).render(area, &mut restored_buffer);");
  ("src/diff_render.rs", 1818, "Paragraph", "new", "Paragraph::new(visible).render(area, &mut visible_buffer);");
  ("src/dot/cell.rs", 34, "Line", "from", "vec![Line::from(self.name.clone())]");
  ("src/dot/cell.rs", 61, "Line", "from", "let mut line = Line::from(\" \".repeat(super::irc::clock_width(area.width)));");
  ("src/dot/dot_tests.rs", 60, "Rect", "new", "let area = Rect::new(0, 0, width, widget.desired_height(width));");
  ("src/dot/dot_tests.rs", 131, "Rect", "new", "let area = Rect::new(0, 0, 40, 8);");
  ("src/dot/dot_tests.rs", 156, "Rect", "new", "let clipped = Rect::new(0, 0, 40, 2);");
  ("src/dot/dot_tests.rs", 178, "Rect", "new", "let resized = Rect::new(0, 0, width, area.height);");
  ("src/dot/dot_tests.rs", 207, "Rect", "new", "let area = Rect::new(0, 0, 28, 5);");
  ("src/dot/dot_tests.rs", 248, "Rect", "new", "let area = Rect::new(0, 0, 28, 6);");
  ("src/dot/dot_tests.rs", 289, "Rect", "new", "let larger = Rect::new(0, 0, 40, 7);");
  ("src/dot/dot_tests.rs", 323, "Rect", "new", "let area = Rect::new(0, 0, 42, 20);");
  ("src/dot/dot_tests.rs", 497, "Rect", "new", "let area = Rect::new(3, 2, 42, 12);");
  ("src/dot/dot_tests.rs", 518, "Rect", "new", "let short = Rect::new(3, 2, 42, 3);");
  ("src/dot/dot_tests.rs", 525, "Rect", "new", "assert_eq!(visible, [(Rect::new(9, 2, 10, 2), 2)]);");
  ("src/dot/dot_tests.rs", 529, "Rect", "new", "let narrow = Rect::new(0, 0, 18, 3);");
  ("src/dot/dot_tests.rs", 576, "Rect", "new", "let area = Rect::new(0, 0, 42, 1);");
  ("src/dot/dot_tests.rs", 632, "Rect", "new", "let area = ratatui::layout::Rect::new(0, 0, 42, 6);");
  ("src/dot/irc.rs", 170, "Line", "from", ".map(|line| Line::from(line.to_owned()))");
  ("src/dot/irc.rs", 302, "Line", "from", ".map(|line| HyperlinkLine::new(Line::from(line.to_string())))");
  ("src/dot/irc.rs", 339, "Line", "from", ".map(|line| HyperlinkLine::new(Line::from(line.into_owned().dim()))),");
  ("src/dot/irc.rs", 415, "Line", "from", ".map(|line| HyperlinkLine::new(Line::from(line.into_owned().dim()))),");
  ("src/dot/irc.rs", 425, "Line", "from", "before.insert(0, HyperlinkLine::new(Line::from(clock.clone().dim())));");
  ("src/dot/reactions.rs", 43, "Paragraph", "new", "*self.header.borrow_mut() = Paragraph::new(vec![");
  ("src/dot/reactions.rs", 44, "Line", "from", "Line::from(\"React to message\".bold()),");
  ("src/dot/reactions.rs", 45, "Line", "from", "Line::from(preview.dim()),");
  ("src/dot/replies.rs", 131, "Line", "from", "Line::from(format!(\"\xe2\x86\xaa Replying to {author}\").bold()),");
  ("src/dot/replies.rs", 136, "Line", "from", "Line::from(self.target.preview_text().fg(crate::style::accent_color())),");
  ("src/dot/replies.rs", 139, "Paragraph", "new", "ratatui::widgets::Paragraph::new(vec![heading, preview]).render(area, buf);");
  ("src/dot/replies.rs", 160, "Line", "from", "Line::from(vec![");
  ("src/dot/replies.rs", 180, "Line", "from", "Some(exchange_link(cell, Line::from(label.dim())))");
  ("src/dot/session_chip.rs", 13, "Line", "from", "let label = truncate_line_with_ellipsis_if_overflow(Line::from(title.to_owned()), title_width);");
  ("src/dot/session_chip.rs", 14, "Line", "from", "let mut line = Line::from(icon.dim());");
  ("src/dot/session_chip.rs", 20, "Line", "from", "Line::from(status.to_owned().dim()),");
  ("src/empty_state_animation.rs", 239, "Rect", "new", "let mut stage = Rect::new(");
  ("src/empty_state_animation_tests.rs", 11, "Rect", "new", "let screen = Rect::new(");
  ("src/empty_state_animation_tests.rs", 17, "Rect", "new", "let free = Rect::new(");
  ("src/empty_state_animation_tests.rs", 35, "Rect", "new", "Some(Rect::new(");
  ("src/empty_state_animation_tests.rs", 41, "Rect", "new", "let free = Rect::new(screen.x, /*y*/ 20, screen.width, /*height*/ 24);");
  ("src/empty_state_animation_tests.rs", 52, "Rect", "new", "let screen = Rect::new(/*x*/ 7, /*y*/ 3, width, height);");
  ("src/empty_state_animation_tests.rs", 69, "Rect", "new", "let screen = Rect::new(");
  ("src/empty_state_animation_tests.rs", 255, "Rect", "new", "let area = Rect::new(");
  ("src/empty_state_animation_tests.rs", 275, "Rect", "new", "let area = Rect::new(");
  ("src/empty_state_animation_tests.rs", 357, "Rect", "new", "let area = Rect::new(");
  ("src/empty_state_animation_tests.rs", 392, "Rect", "new", "let area = Rect::new(");
  ("src/empty_state_animation_tests.rs", 396, "Rect", "default", "for hidden_area in [area, Rect::default()] {");
  ("src/empty_state_animation_tests.rs", 446, "Rect", "new", "let area = Rect::new(");
  ("src/exec_cell/compact.rs", 127, "Line", "from", "lines.push(clipped_line(Line::from(\"  \xe2\x94\x94 (no output)\".dim()), width));");
  ("src/exec_cell/render.rs", 369, "Line", "from", "Line::from(vec![Self::output_ellipsis_text(omitted).dim()])");
  ("src/exec_cell/render.rs", 375, "Line", "from", "Line::from(vec![");
  ("src/exec_cell/render.rs", 488, "Line", "from", "let line = Line::from(line);");
  ("src/exec_cell/render.rs", 489, "Line", "from", "let initial_indent = Line::from(vec![title.fg(accent_color()), \" \".into()]);");
  ("src/exec_cell/render.rs", 534, "Line", "from", "Line::from(vec![bullet.clone(), \" \".into()])");
  ("src/exec_cell/render.rs", 536, "Line", "from", "Line::from(vec![bullet.clone(), \" \".into(), title.bold(), \" \".into()])");
  ("src/exec_cell/render.rs", 574, "Line", "from", "Line::from(layout.command_continuation.subsequent_prefix);");
  ("src/exec_cell/render.rs", 614, "Line", "from", "vec![Line::from(\"(no output)\".dim()).into()]");
  ("src/exec_cell/render.rs", 644, "Line", "from", "vec![Line::from(\"(no output)\".dim()).into()],");
  ("src/exec_cell/render.rs", 672, "Line", "from", "Some(Line::from(");
  ("src/exec_cell/render.rs", 710, "Paragraph", "wrap", "/// occupies after `Paragraph::wrap`), not logical lines. Each line's");
  ("src/exec_cell/render.rs", 711, "Paragraph", "line_count", "/// row cost is computed via `Paragraph::line_count` at the given");
  ("src/exec_cell/render.rs", 743, "Paragraph", "new", "Paragraph::new(Text::from(vec![line.line.clone()]))");
  ("src/exec_cell/render.rs", 817, "Line", "from", "Line::from(vec![format!(\"\xe2\x80\xa6 +{omitted} {noun}\").dim()])");
  ("src/exec_cell/render.rs", 825, "Paragraph", "new", "Paragraph::new(Text::from(vec![Self::output_ellipsis_line_with_prefix(");
  ("src/exec_cell/render.rs", 949, "Paragraph", "new", "let full_screen_lines = Paragraph::new(Text::from(full_prefixed_output))");
  ("src/exec_cell/render.rs", 976, "Paragraph", "new", "let rendered_rows = Paragraph::new(Text::from(lines.clone()))");
  ("src/exec_cell/render.rs", 979, "Paragraph", "new", "let header_rows = Paragraph::new(Text::from(vec![lines[0].clone()]))");
  ("src/exec_cell/render.rs", 1014, "Line", "from", "Line::from(\"  \xe2\x94\x94 short\"),");
  ("src/exec_cell/render.rs", 1015, "Line", "from", "Line::from(\"    this-is-a-very-long-token-that-wraps-many-rows\"),");
  ("src/exec_cell/render.rs", 1016, "Line", "from", "Line::from(format!(");
  ("src/exec_cell/render.rs", 1020, "Line", "from", "Line::from(\"    tail\"),");
  ("src/exec_cell/render.rs", 1028, "Line", "from", "Some(Line::from(\"    \".dim())),");
  ("src/exec_cell/render.rs", 1218, "Line", "from", "let mut lines = vec![Line::from(\"  \xe2\x94\x94 start\")];");
  ("src/exec_cell/render.rs", 1219, "Line", "from", "lines.extend(std::iter::repeat_n(Line::from(\"    \"), 26));");
  ("src/exec_cell/render.rs", 1220, "Line", "from", "lines.push(Line::from(\"    end\"));");
  ("src/exec_cell/render.rs", 1393, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 16);");
  ("src/exec_cell/transcript.rs", 53, "Line", "from", "Line::from(\"\xe2\x9c\x93\".green().bold())");
  ("src/exec_cell/transcript.rs", 55, "Line", "from", "Line::from(vec![");
  ("src/exec_cell/transcript_tests.rs", 55, "Line", "to_string", ".map(Line::to_string)");
  ("src/exec_cell/transcript_tests.rs", 60, "Line", "to_string", ".map(Line::to_string)");
  ("src/exec_cell/transcript_tests.rs", 79, "Line", "from", "expected_raw.push(Line::from(\"\"));");
  ("src/external_agent_config_migration/flow_tests.rs", 190, "Line", "from", "Line::from(EXTERNAL_AGENT_CONFIG_MIGRATION_NO_ITEMS_MESSAGE),");
  ("src/external_agent_config_migration/flow_tests.rs", 191, "Line", "from", "Line::from(EXTERNAL_AGENT_CONFIG_IMPORT_IN_PROGRESS_MESSAGE),");
  ("src/external_agent_config_migration/flow_tests.rs", 225, "Line", "from", "Line::from(vec![");
  ("src/external_agent_config_migration/flow_tests.rs", 230, "Line", "from", "Line::from(vec![");
  ("src/external_agent_config_migration/flow_tests.rs", 234, "Line", "from", "Line::from(vec![\"  \".into(), \"Importing:\".cyan().bold()]),");
  ("src/external_agent_config_migration/flow_tests.rs", 235, "Line", "from", "Line::from(vec![");
  ("src/external_agent_config_migration/flow_tests.rs", 241, "Line", "from", "Line::from(vec![");
  ("src/external_agent_config_migration/flow_tests.rs", 249, "Line", "from", "Line::from(vec![");
  ("src/external_agent_config_migration/flow_tests.rs", 257, "Line", "from", "Line::from(vec![");
  ("src/external_agent_config_migration/flow_tests.rs", 265, "Line", "from", "Line::from(vec![");
  ("src/external_agent_config_migration/flow_tests.rs", 273, "Line", "from", "Line::from(vec![");
  ("src/external_agent_config_migration/flow_tests.rs", 287, "Line", "from", "Line::from(vec![");
  ("src/external_agent_config_migration/flow_tests.rs", 295, "Line", "from", "Line::from(vec![\"  \".into(), \"Results by type:\".cyan().bold()]),");
  ("src/external_agent_config_migration/flow_tests.rs", 296, "Line", "from", "Line::from(vec![");
  ("src/external_agent_config_migration/flow_tests.rs", 304, "Line", "from", "Line::from(vec![");
  ("src/external_agent_config_migration/flow_tests.rs", 312, "Line", "from", "Line::from(vec![");
  ("src/external_agent_config_migration/flow_tests.rs", 320, "Line", "from", "Line::from(vec![");
  ("src/external_agent_config_migration/mod.rs", 323, "Line", "from", "Line::from(format!(");
  ("src/external_agent_config_migration/mod.rs", 332, "Line", "from", "lines.push(Line::from(format!(");
  ("src/external_agent_config_migration/mod.rs", 592, "Line", "from", "Some(cwd) => Line::from(vec![");
  ("src/external_agent_config_migration/mod.rs", 596, "Line", "from", "None => Line::from(\"Home\".bold()),");
  ("src/external_agent_config_migration/mod.rs", 623, "Line", "from", "line: Line::from(format!(");
  ("src/external_agent_config_migration/mod.rs", 632, "Line", "from", "line: Line::from(format!(\"      {}\", group.description)),");
  ("src/external_agent_config_migration/mod.rs", 637, "Line", "from", "line: Line::from(if count_summary.is_empty() {");
  ("src/external_agent_config_migration/mod.rs", 658, "Line", "from", "line: Line::from(\"\"),");
  ("src/external_agent_config_migration/mod.rs", 671, "Line", "from", "line: Line::from(vec![");
  ("src/external_agent_config_migration/mod.rs", 684, "Line", "from", "line: Line::from(format!(\"      {}\", Self::display_description(&item.item))),");
  ("src/external_agent_config_migration/mod.rs", 690, "Line", "from", "line: Line::from(format!(\"      {details}\")),");
  ("src/external_agent_config_migration/mod.rs", 845, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, 0, width, height));");
  ("src/external_agent_config_migration/mod.rs", 956, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 30);");
  ("src/external_agent_config_migration/render.rs", 86, "Line", "from", "Line::from(\"Bring over supported setup from another coding agent.\"),");
  ("src/external_agent_config_migration/render.rs", 87, "Line", "from", "Line::from(\"Codex may add files to your current project folder.\"),");
  ("src/external_agent_config_migration/render.rs", 88, "Line", "from", "Line::from(\"Your existing setup will not be changed.\"),");
  ("src/external_agent_config_migration/render.rs", 91, "Line", "from", "Line::from(\"Choose items to import.\"),");
  ("src/external_agent_config_migration/render.rs", 92, "Line", "from", "Line::from(\"Codex may add files to your current project folder.\"),");
  ("src/external_agent_config_migration/render.rs", 93, "Line", "from", "Line::from(\"Your existing setup will not be changed.\"),");
  ("src/external_agent_config_migration/render.rs", 113, "Layout", "vertical", "] = Layout::vertical([");
  ("src/external_agent_config_migration/render.rs", 114, "Constraint", "Length", "Constraint::Length(1),");
  ("src/external_agent_config_migration/render.rs", 115, "Constraint", "Length", "Constraint::Length(intro_height),");
  ("src/external_agent_config_migration/render.rs", 116, "Constraint", "Length", "Constraint::Length(error_height),");
  ("src/external_agent_config_migration/render.rs", 117, "Constraint", "Length", "Constraint::Length(list_height),");
  ("src/external_agent_config_migration/render.rs", 118, "Constraint", "Length", "Constraint::Length(1),");
  ("src/external_agent_config_migration/render.rs", 119, "Constraint", "Length", "Constraint::Length(actions_height),");
  ("src/external_agent_config_migration/render.rs", 120, "Constraint", "Length", "Constraint::Length(1),");
  ("src/external_agent_config_migration/render.rs", 121, "Constraint", "Fill", "Constraint::Fill(1),");
  ("src/external_agent_config_migration/render.rs", 129, "Line", "from", "let heading = Line::from(vec![\"> \".into(), title.bold()]);");
  ("src/external_agent_config_migration/render.rs", 132, "Paragraph", "new", "Paragraph::new(intro_lines)");
  ("src/external_agent_config_migration/render.rs", 137, "Paragraph", "new", "Paragraph::new(error.clone().red().to_string())");
  ("src/external_agent_config_migration/render.rs", 145, "Layout", "vertical", "let action_areas = Layout::vertical(std::iter::repeat_n(");
  ("src/external_agent_config_migration/render.rs", 146, "Constraint", "Length", "Constraint::Length(1),");
  ("src/external_agent_config_migration/render.rs", 160, "Paragraph", "new", "Paragraph::new(actions_intro)");
  ("src/external_agent_config_migration/render.rs", 173, "Line", "from", "MigrationView::Summary => Line::from(vec![");
  ("src/external_agent_config_migration/render.rs", 184, "Line", "from", "MigrationView::Customize if self.focus == FocusArea::Actions => Line::from(vec![");
  ("src/external_agent_config_migration/render.rs", 195, "Line", "from", "MigrationView::Customize => Line::from(vec![");
  ("src/external_agent_config_migration/source.rs", 169, "Paragraph", "new", "column.push(Paragraph::new(\"Choose an import source\".bold()).wrap(Wrap { trim: false }));");
  ("src/external_agent_config_migration/source.rs", 172, "Paragraph", "new", "Paragraph::new(\"Select the app whose setup you want to import.\".dim())");
  ("src/external_agent_config_migration/source.rs", 187, "Line", "from", "Line::from(label).style(crate::bottom_pane::selection_style())");
  ("src/external_agent_config_migration/source.rs", 189, "Line", "from", "Line::from(label)");
  ("src/external_agent_config_migration/source.rs", 194, "Line", "from", "Line::from(vec![");
  ("src/footer_hint.rs", 31, "Line", "from", "Line::from(spans)");
  ("src/footer_hint.rs", 163, "Line", "default", "let mut line = Line::default();");
  ("src/footer_selection_tests.rs", 26, "Rect", "new", "let area = Rect::new(");
  ("src/footer_selection_tests.rs", 30, "Line", "from", "Line::from(vec![");
  ("src/footer_selection_tests.rs", 54, "Line", "from", "Line::from(\"  changed \xc2\xb7 40%\").render(area, &mut buffer);");
  ("src/footer_selection_tests.rs", 69, "Rect", "new", "let status = Rect::new(");
  ("src/footer_selection_tests.rs", 136, "Rect", "new", "let area = Rect::new(");
  ("src/history_cell/approvals.rs", 261, "Line", "from", "Line::from(summary),");
  ("src/history_cell/approvals.rs", 298, "Line", "from", "Line::from(summary),");
  ("src/history_cell/approvals.rs", 305, "Line", "from", "let line = Line::from(vec![");
  ("src/history_cell/approvals.rs", 330, "Line", "from", "Line::from(summary),");
  ("src/history_cell/approvals.rs", 337, "Line", "from", "let line = Line::from(vec![");
  ("src/history_cell/approvals.rs", 349, "Line", "from", "lines: vec![Line::from(message.fg(accent_color()))],");
  ("src/history_cell/base.rs", 186, "Line", "default", "lines.push(Line::default());");
  ("src/history_cell/base.rs", 222, "Line", "from", "out.push(Line::from(\"\"));");
  ("src/history_cell/base.rs", 270, "Line", "from", "out.push(Line::from(\"\"));");
  ("src/history_cell/base_tests.rs", 10, "Line", "from", "let styled = Line::from(vec![");
  ("src/history_cell/base_tests.rs", 29, "Line", "from", "Line::from(vec![");
  ("src/history_cell/base_tests.rs", 43, "Line", "from", "Line::from(vec![");
  ("src/history_cell/base_tests.rs", 80, "Line", "from", "Line::from(\"repeated text\"),");
  ("src/history_cell/base_tests.rs", 81, "Line", "from", "Line::from(\"repeated text\"),");
  ("src/history_cell/computer_activity.rs", 196, "Line", "from", "&Line::from(header),");
  ("src/history_cell/delivered_prompt.rs", 95, "Line", "from", "std::iter::once(Line::from(self.heading.clone()))");
  ("src/history_cell/delivered_prompt.rs", 99, "Line", "from", ".map(|line| Line::from(line.to_owned())),");
  ("src/history_cell/dynamic.rs", 149, "Line", "from", "let mut line = Line::from(vec![");
  ("src/history_cell/dynamic.rs", 164, "Line", "from", "Some(output) if output.is_empty() => vec![Line::from(\"(no output)\".dim())],");
  ("src/history_cell/dynamic.rs", 170, "Line", "from", "None => vec![Line::from(\"(output unavailable)\".dim())],");
  ("src/history_cell/dynamic.rs", 224, "Line", "from", "Line::from(text_preview)");
  ("src/history_cell/exec.rs", 66, "Line", "from", "let header = Line::from(header_spans);");
  ("src/history_cell/exec.rs", 77, "Line", "from", ".map(|line| Line::from(line.to_string()))");
  ("src/history_cell/exec.rs", 83, "Line", "from", ".initial_indent(Line::from(\"  \xe2\x94\x94 \".dim()))");
  ("src/history_cell/exec.rs", 84, "Line", "from", ".subsequent_indent(Line::from(\"    \".dim())),");
  ("src/history_cell/exec.rs", 98, "Line", "from", "out.push(Line::from(format!(");
  ("src/history_cell/exec.rs", 102, "Line", "from", "out.push(Line::from(\"Waited for background terminal\"));");
  ("src/history_cell/exec.rs", 112, "Line", "from", "out.push(Line::from(format!(");
  ("src/history_cell/exec.rs", 116, "Line", "from", "out.push(Line::from(\"Interacted with background terminal\"));");
  ("src/history_cell/exec.rs", 188, "Line", "from", "out.push(Line::from(prefix.dim()));");
  ("src/history_cell/exec.rs", 226, "Line", "from", "out.push(Line::from(chunk_prefix.dim()));");
  ("src/history_cell/exec.rs", 248, "Line", "from", "out.push(Line::from(prefix.dim()));");
  ("src/history_cell/mcp.rs", 209, "Line", "from", "Line::from(self.compact_tool_name().fg(accent_color()))");
  ("src/history_cell/mcp.rs", 217, "Line", "from", "let mut compact_header = Line::from(compact_spans.clone());");
  ("src/history_cell/mcp.rs", 232, "Line", "from", "lines.push(mcp_header_line(Line::from(compact_spans)));");
  ("src/history_cell/mcp.rs", 296, "Line", "from", "preview.push_line(Line::from(segment.dim()));");
  ("src/history_cell/mcp.rs", 298, "Line", "from", "let line = Line::from(segment.to_owned().dim());");
  ("src/history_cell/mcp.rs", 315, "Line", "from", "preview.push_line(Line::from(segment.dim()));");
  ("src/history_cell/mcp.rs", 317, "Line", "from", "let line = Line::from(segment.to_owned().dim());");
  ("src/history_cell/mcp.rs", 428, "Line", "from", "let mut lines = vec![Line::from(format!(");
  ("src/history_cell/mcp.rs", 441, "Line", "from", "Err(err) => lines.push(Line::from(format!(\"Error: {err}\"))),");
  ("src/history_cell/mcp.rs", 460, "Line", "from", "let mut source = LogicalLineSource::from_line(&Line::from(");
  ("src/history_cell/mcp.rs", 483, "Line", "from", "let mut docs_line = HyperlinkLine::new(Line::from(\"    See the \"));");
  ("src/history_cell/mcp.rs", 642, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/history_cell/mcp.rs", 693, "Line", "from", "vec![Line::from(\"Loading MCP inventory...\")]");
  ("src/history_cell/mcp_preview.rs", 53, "Line", "from", "Line::from(vec![");
  ("src/history_cell/mcp_preview.rs", 132, "Line", "from", "Line::from(vec![");
  ("src/history_cell/mcp_tests.rs", 495, "Line", "from", "Line::from(\"Called node_repl.js({\\\"title\\\":\\\"Inspect results\\\"})\"),");
  ("src/history_cell/mcp_tests.rs", 496, "Line", "from", "Line::from(\"Script completed\"),");
  ("src/history_cell/mcp_tests.rs", 497, "Line", "from", "Line::from(\"Output:\"),");
  ("src/history_cell/mcp_tests.rs", 498, "Line", "from", "Line::from(\"image-side output\"),");
  ("src/history_cell/mcp_tests.rs", 499, "Line", "from", "Line::from(\"Script completed\"),");
  ("src/history_cell/mcp_tests.rs", 500, "Line", "from", "Line::from(\"Output:\"),");
  ("src/history_cell/mcp_tests.rs", 501, "Line", "from", "Line::from(\"unknown-side output\"),");
  ("src/history_cell/messages.rs", 103, "Line", "from", "Line::from(line_text.to_string()).style(style)");
  ("src/history_cell/messages.rs", 105, "Line", "from", "Line::from(spans).style(style)");
  ("src/history_cell/messages.rs", 228, "Line", "from", ".map(|label| Line::from(label).style(element_style)),");
  ("src/history_cell/messages.rs", 271, "Line", "from", "let mut lines = vec![HyperlinkLine::new(Line::from(\"\").style(style))];");
  ("src/history_cell/messages.rs", 279, "Line", "from", "lines.push(HyperlinkLine::new(Line::from(\"\").style(style)));");
  ("src/history_cell/messages.rs", 283, "Line", "from", "lines.push(HyperlinkLine::new(Line::from(\"\").style(style)));");
  ("src/history_cell/messages.rs", 302, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/history_cell/messages.rs", 304, "Line", "from", "lines.extend(image_labels.map(Line::from));");
  ("src/history_cell/messages.rs", 328, "Line", "from", ".map(|line| Line::from(line.to_owned()).style(style))");
  ("src/history_cell/messages.rs", 547, "Line", "from", "let mut subsequent_indent = Line::from(\"  \");");
  ("src/history_cell/messages.rs", 723, "Line", "default", "line.line = Line::default().style(line.line.style);");
  ("src/history_cell/messages.rs", 745, "Line", "default", "vec![HyperlinkLine::new(Line::default())],");
  ("src/history_cell/messages_tests.rs", 222, "Line", "from", "assert_eq!(typed.raw_lines(), vec![Line::from(message)]);");
  ("src/history_cell/messages_tests.rs", 231, "Line", "from", "assert_eq!(spoken.raw_lines(), vec![Line::from(message)]);");
  ("src/history_cell/messages_tests.rs", 234, "Line", "from", "vec![Line::from(message)]");
  ("src/history_cell/messages_tests.rs", 242, "Rect", "new", "let area = Rect::new(");
  ("src/history_cell/messages_tests.rs", 249, "Paragraph", "new", "Paragraph::new(lines).render(area, &mut buf);");
  ("src/history_cell/messages_tests.rs", 282, "Line", "from", "vec![Line::from(\"cached\")]");
  ("src/history_cell/messages_tests.rs", 335, "Line", "from", "vec![Line::from(source)]");
  ("src/history_cell/messages_tests.rs", 382, "Line", "from", "assert_eq!(spoken.raw_lines(), vec![Line::from(markdown)]);");
  ("src/history_cell/messages_tests.rs", 450, "Line", "from", "assert_eq!(spoken.raw_lines(), vec![Line::from(markdown)]);");
  ("src/history_cell/mod.rs", 178, "Line", "from", ".map(|line| Line::from(line.to_string()))");
  ("src/history_cell/mod.rs", 191, "Line", "from", "Line::from(text)");
  ("src/history_cell/mod.rs", 200, "Paragraph", "wrap", "/// height implementations use `Paragraph::wrap` to account for lines");
  ("src/history_cell/mod.rs", 204, "Paragraph", "line_count", "/// `Paragraph::line_count` captures.");
  ("src/history_cell/mod.rs", 316, "Paragraph", "line_count", "/// The default delegates to `Paragraph::line_count` with");
  ("src/history_cell/mod.rs", 326, "Paragraph", "new", "Paragraph::new(Text::from(self.display_lines_for_mode(width, mode)))");
  ("src/history_cell/notices.rs", 80, "Line", "from", "Line::from(\"Update available!\"),");
  ("src/history_cell/notices.rs", 81, "Line", "from", "Line::from(format!(\"{CODEX_CLI_VERSION} -> {}\", self.latest_version)),");
  ("src/history_cell/notices.rs", 82, "Line", "from", "Line::from(update_instruction),");
  ("src/history_cell/notices.rs", 83, "Line", "from", "Line::from(\"\"),");
  ("src/history_cell/notices.rs", 84, "Line", "from", "Line::from(\"See full release notes:\"),");
  ("src/history_cell/notices.rs", 85, "Line", "from", "Line::from(\"https://github.com/openai/codex/releases/latest\"),");
  ("src/history_cell/notices.rs", 124, "Line", "from", "let mut lines = vec![Line::from(notice.message.set_style(style))];");
  ("src/history_cell/notices.rs", 126, "Line", "from", "lines.push(Line::from(");
  ("src/history_cell/notices.rs", 129, "Line", "from", "lines.push(Line::from(");
  ("src/history_cell/notices.rs", 233, "Line", "from", "let body = Line::from(vec![\"  \".into(), self.message().dim()]);");
  ("src/history_cell/notices.rs", 266, "Line", "from", "let mut lines = vec![Line::from(self.title), Line::from(self.message())];");
  ("src/history_cell/notices.rs", 266, "Line", "from", "let mut lines = vec![Line::from(self.title), Line::from(self.message())];");
  ("src/history_cell/notices.rs", 270, "Line", "from", ".map(|(label, target)| Line::from(format!(\"{label}: {target}\"))),");
  ("src/history_cell/notices.rs", 326, "Line", "from", "let detail_line = Line::from(details.clone().dim());");
  ("src/history_cell/notices.rs", 335, "Line", "from", "let mut lines = vec![Line::from(self.summary.clone())];");
  ("src/history_cell/notices.rs", 358, "Line", "from", "Line::from(\"\xe2\x96\xa0 Conversation interrupted - use /feedback if something went wrong\")");
  ("src/history_cell/notices.rs", 372, "Line", "red", ".map(Line::red)");
  ("src/history_cell/notices.rs", 411, "Line", "from", "vec![Line::from(\"Generating conversation recap...\")]");
  ("src/history_cell/notices.rs", 464, "Line", "italic", "let mut body = body.into_iter().map(Line::italic).collect::<Vec<_>>();");
  ("src/history_cell/notices.rs", 465, "Line", "from", "let prefix = Line::from(vec![\"  \".into(), \"\xe2\x86\xb3 \".dim(), \"Recap: \".bold()]).italic();");
  ("src/history_cell/notices.rs", 470, "Line", "from", "Line::from(vec![\"\xe2\x86\xb3 \".dim(), \"Recap:\".bold()]).italic(),");
  ("src/history_cell/notices.rs", 505, "Line", "from", "let mut lines = vec![Line::from(RECAP_HEADING)];");
  ("src/history_cell/patches.rs", 129, "Line", "from", "let mut lines = vec![Line::from(\"\xe2\x9c\x98 Failed to apply patch\".magenta().bold()).into()];");
  ("src/history_cell/patches.rs", 151, "Line", "from", "let mut lines = vec![Line::from(\"Failed to apply patch\")];");
  ("src/history_cell/patches.rs", 160, "Line", "from", "lines.push(Line::from(\"\xe2\x9c\x98 Failed to apply patch\".magenta().bold()));");
  ("src/history_cell/patches.rs", 246, "Line", "from", "let mut line = HyperlinkLine::new(Line::from(vec![");
  ("src/history_cell/patches.rs", 260, "Line", "from", "vec![Line::from(format!(\"Viewed image {}\", self.path_label))]");
  ("src/history_cell/patches.rs", 426, "Line", "from", "let mut line = HyperlinkLine::from(Line::from(\"  Generated image\".dim()));");
  ("src/history_cell/patches_tests.rs", 152, "Line", "from", "vec![Line::from(format!(\"Viewed image {path}\"))]");
  ("src/history_cell/patches_tests.rs", 199, "Line", "from", "std::iter::once(Line::from(\"Failed to apply patch\"))");
  ("src/history_cell/patches_tests.rs", 200, "Line", "from", ".chain(diagnostics.lines().map(|line| Line::from(line.to_owned())))");
  ("src/history_cell/plans.rs", 153, "Line", "from", "HyperlinkLine::new(Line::from(\" \")),");
  ("src/history_cell/plans.rs", 156, "Line", "from", "let mut plan_lines = vec![HyperlinkLine::new(Line::from(\" \"))];");
  ("src/history_cell/plans.rs", 167, "Line", "from", "body.push(HyperlinkLine::new(Line::from(\"(empty)\".dim().italic())));");
  ("src/history_cell/plans.rs", 170, "Line", "from", "plan_lines.push(HyperlinkLine::new(Line::from(\" \")));");
  ("src/history_cell/plans.rs", 259, "Line", "from", "Line::from(step).width() + 6 > usize::from(width)");
  ("src/history_cell/plans.rs", 275, "Line", "from", "Line::from(vec![");
  ("src/history_cell/plans.rs", 296, "Line", "from", "Line::from(vec![");
  ("src/history_cell/plans.rs", 306, "Line", "from", "Line::from(\"  \xe2\x94\x94 (no steps provided)\".dim()),");
  ("src/history_cell/plans.rs", 320, "Line", "from", "let note = HyperlinkLine::new(Line::from(text.to_string().dim().italic()));");
  ("src/history_cell/plans.rs", 337, "Line", "from", "let step = HyperlinkLine::new(Line::from(text.to_string().set_style(step_style)));");
  ("src/history_cell/plans.rs", 359, "Line", "from", "indented_lines.push(HyperlinkLine::new(Line::from(");
  ("src/history_cell/plans.rs", 381, "Line", "from", "let mut lines = vec![Line::from(\"Updated Plan\")];");
  ("src/history_cell/plans.rs", 391, "Line", "from", "lines.push(Line::from(\"(no steps provided)\"));");
  ("src/history_cell/plans.rs", 394, "Line", "from", "lines.push(Line::from(format!(\"{status:?}: {step}\")));");
  ("src/history_cell/plans_tests.rs", 23, "Line", "from", "vec![Line::from(\"cached\")]");
  ("src/history_cell/request_user_input.rs", 148, "Line", "from", "let mut lines = vec![Line::from(format!(\"Questions {answered}/{total} answered\"))];");
  ("src/history_cell/request_user_input.rs", 150, "Line", "from", "lines.push(Line::from(\"(interrupted)\"));");
  ("src/history_cell/request_user_input.rs", 153, "Line", "from", "lines.push(Line::from(question.question.clone()));");
  ("src/history_cell/request_user_input.rs", 160, "Line", "from", "lines.push(Line::from(\"answer: ******\"));");
  ("src/history_cell/request_user_input.rs", 166, "Line", "from", ".map(|option| Line::from(format!(\"answer: {option}\"))),");
  ("src/history_cell/request_user_input.rs", 169, "Line", "from", "lines.push(Line::from(format!(\"note: {note}\")));");
  ("src/history_cell/request_user_input.rs", 173, "Line", "from", "lines.push(Line::from(\"(unanswered)\"));");
  ("src/history_cell/request_user_input.rs", 189, "Line", "from", "let line = HyperlinkLine::new(Line::from(Span::from(text.to_string()).set_style(style)));");
  ("src/history_cell/request_user_input.rs", 191, "Line", "from", ".initial_indent(Line::from(vec![initial_prefix]))");
  ("src/history_cell/request_user_input.rs", 192, "Line", "from", ".subsequent_indent(Line::from(vec![subsequent_prefix]));");
  ("src/history_cell/request_user_input_tests.rs", 43, "Rect", "new", "let area = Rect::new(");
  ("src/history_cell/request_user_input_tests.rs", 50, "Paragraph", "new", "Paragraph::new(lines).render(area, &mut buffer);");
  ("src/history_cell/search.rs", 119, "Line", "from", "let mut line = Line::from(header.bold());");
  ("src/history_cell/search.rs", 143, "Line", "from", "let mut line = Line::from(vec![bullet, \" \".into()]);");
  ("src/history_cell/search_tests.rs", 57, "Line", "from", "assert_eq!(cell.raw_lines(), vec![Line::from(full.clone())]);");
  ("src/history_cell/search_tests.rs", 78, "Line", "from", "vec![Line::from(\"Searched the web for old query\")]");
  ("src/history_cell/search_tests.rs", 94, "Line", "from", "vec![Line::from(\"Searched the web for first query, second query\")]");
  ("src/history_cell/separators.rs", 164, "Line", "from", ".map(|line| Line::from(line.into_owned()).dim())");
  ("src/history_cell/separators.rs", 172, "Line", "from", ".map(|label| vec![Line::from(label)])");
  ("src/history_cell/separators_tests.rs", 111, "Line", "from", "vec![Line::from(cell.label(next_year).unwrap())]");
  ("src/history_cell/separators_tests.rs", 173, "Rect", "new", "let area = Rect::new(");
  ("src/history_cell/separators_tests.rs", 200, "Line", "from", "assert_eq!(cell.raw_lines(), vec![Line::from(\"2:32 PM\")]);");
  ("src/history_cell/session.rs", 35, "Line", "from", "out.push(Line::from(spans));");
  ("src/history_cell/session.rs", 88, "Line", "from", "vec![Line::from(format!(\"Tip: {}\", self.tip))]");
  ("src/history_cell/session.rs", 243, "Line", "from", "Line::from(\"\"),");
  ("src/history_cell/session.rs", 244, "Line", "from", "Line::from(vec![");
  ("src/history_cell/session.rs", 249, "Line", "from", "Line::from(vec![");
  ("src/history_cell/session.rs", 254, "Line", "from", "Line::from(vec![");
  ("src/history_cell/session.rs", 259, "Line", "from", "Line::from(vec![");
  ("src/history_cell/session.rs", 264, "Line", "from", "Line::from(vec![");
  ("src/history_cell/session.rs", 387, "Line", "default", "Line::default(),");
  ("src/history_cell/session.rs", 388, "Line", "from", "Line::from(title),");
  ("src/history_cell/session.rs", 389, "Line", "from", "Line::from(vec![");
  ("src/history_cell/session.rs", 396, "Line", "from", "lines.push(Line::from(vec![");
  ("src/history_cell/session.rs", 409, "Line", "from", "Line::from(format!(\"OpenAI Codex (v{})\", self.version)),");
  ("src/history_cell/session.rs", 410, "Line", "from", "Line::from(format!(");
  ("src/history_cell/session.rs", 417, "Line", "from", "Line::from(format!(");
  ("src/history_cell/session.rs", 423, "Line", "from", "lines.push(Line::from(\"permissions: YOLO mode\"));");
  ("src/history_cell/session_transcript_tests.rs", 27, "Rect", "new", "let area = Rect::new(");
  ("src/history_cell/session_transcript_tests.rs", 71, "Rect", "new", "let area = Rect::new(");
  ("src/history_cell/tests.rs", 338, "Line", "from", "Box::new(PlainHistoryCell::new(vec![Line::from(\"/status\")])),");
  ("src/history_cell/tests.rs", 339, "Line", "from", "Box::new(WebHyperlinkHistoryCell::new(vec![Line::from(destination)])),");
  ("src/history_cell/tests.rs", 380, "Rect", "new", "let area = Rect::new(0, 0, 80, 6);");
  ("src/history_cell/tests.rs", 1087, "Line", "default", "let cell = AgentMessageCell::new(vec![Line::default()], /*is_first_line*/ false);");
  ("src/history_cell/tests.rs", 1088, "Line", "from", "assert_eq!(cell.transcript_lines(/*width*/ 80), vec![Line::from(\"  \")]);");
  ("src/history_cell/tests.rs", 1093, "Line", "from", "let summary = Line::from(vec![");
  ("src/history_cell/tests.rs", 1117, "Line", "from", "let cell = PrefixedWrappedHistoryCell::new(Line::from(url_like), \"\xe2\x9c\x94 \".green(), \"  \");");
  ("src/history_cell/tests.rs", 1150, "Line", "from", "Line::from(url_like),");
  ("src/history_cell/tests.rs", 1163, "Rect", "new", "let area = Rect::new(0, 0, width, wrapped_height);");
  ("src/history_cell/tests.rs", 1201, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, wrapped_height);");
  ("src/history_cell/tests.rs", 1766, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/history_cell/tests.rs", 2306, "Rect", "new", "let area = Rect::new(");
  ("src/history_cell/tests.rs", 2310, "Paragraph", "new", "Paragraph::new(cell.display_lines(area.width)).render(area, &mut buffer);");
  ("src/history_cell/tests.rs", 2449, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/history_cell/tests.rs", 2614, "Paragraph", "new", "let expected_wrapped_height = Paragraph::new(Text::from(cell.display_lines(width)))");
  ("src/history_cell/tests.rs", 2625, "Rect", "new", "let area = Rect::new(0, 0, width, wrapped_height);");
  ("src/history_cell/tests.rs", 2895, "Line", "from", "Line::from(\"1. Correctness issue: server tool-search completions are rejected.\"),");
  ("src/history_cell/tests.rs", 2896, "Line", "default", "Line::default(),");
  ("src/history_cell/tests.rs", 2897, "Line", "from", "Line::from(");
  ("src/history_cell/tests.rs", 2968, "Rect", "new", "let area = Rect::new(0, 0, 40, 6);");
  ("src/history_cell/tests.rs", 2972, "Line", "from", "Line::from(\"STALE ROW 1\"),");
  ("src/history_cell/tests.rs", 2973, "Line", "from", "Line::from(\"STALE ROW 2\"),");
  ("src/history_cell/tests.rs", 2974, "Line", "from", "Line::from(\"STALE ROW 3\"),");
  ("src/history_cell/tests.rs", 2975, "Line", "from", "Line::from(\"STALE ROW 4\"),");
  ("src/history_cell/tests.rs", 2979, "Line", "from", "let second: Box<dyn HistoryCell> = Box::new(PlainHistoryCell::new(vec![Line::from(\"fresh\")]));");
  ("src/history_cell/tests.rs", 3039, "Line", "from", "vec![Line::from(\"line 1\")],");
  ("src/history_cell/tests.rs", 3043, "Line", "from", "vec![Line::from(\"line 2\")],");
  ("src/history_cell/tests.rs", 3047, "Line", "from", "vec![Line::from(\"line 3\")],");
  ("src/inline_visualization_tests.rs", 494, "Rect", "new", "let area = Rect::new(");
  ("src/insert_history.rs", 378, "Line", "from", "Line::from(spans).style(line.style)");
  ("src/insert_history.rs", 428, "Line", "from", "line: Line::from(merged_spans),");
  ("src/insert_history.rs", 535, "Line", "from", "let source = [HyperlinkLine::new(Line::from(text.to_owned()))];");
  ("src/insert_history.rs", 619, "Rect", "new", "term.set_viewport_area(Rect::new(0, 0, /*width*/ 8, /*height*/ 1));");
  ("src/insert_history.rs", 686, "Line", "from", "let mut mixed = HyperlinkLine::new(Line::from(vec![Span::raw(\"  \"), \"A\xe2\x91\xa0\xe2\x91\xa1\xe2\x91\xa2\xe2\x91\xa3\xe2\x91\xa4B\".red()]));");
  ("src/insert_history.rs", 715, "Line", "from", "let source = [HyperlinkLine::new(Line::from(long_url))];");
  ("src/insert_history.rs", 756, "Line", "from", "let source = HyperlinkLine::new(Line::from(format!(\"report: {url}\")));");
  ("src/insert_history.rs", 777, "Line", "from", "let mut source = HyperlinkLine::new(Line::from(vec![");
  ("src/insert_history.rs", 828, "Rect", "new", "term.set_viewport_area(Rect::new(0, height - 2, width, 2));");
  ("src/insert_history.rs", 831, "Line", "from", "let lines = (0..500).map(|i| Line::from(format!(\"row {i}\"))).collect();");
  ("src/insert_history.rs", 885, "Line", "from", "let mut line = crate::terminal_hyperlinks::annotate_web_urls_in_line(Line::from(vec![");
  ("src/insert_history.rs", 889, "Line", "from", "let mut safe = crate::terminal_hyperlinks::annotate_web_urls_in_line(Line::from(vec![");
  ("src/insert_history.rs", 972, "Rect", "new", "let viewport = Rect::new(0, height - 1, width, 1);");
  ("src/insert_history.rs", 976, "Line", "from", "let mut line: Line<'static> = Line::from(vec![\"> \".into(), \"Hello world\".into()]);");
  ("src/insert_history.rs", 1007, "Rect", "new", "let viewport = Rect::new(0, height - 1, width, 1);");
  ("src/insert_history.rs", 1011, "Line", "from", "let mut line: Line<'static> = Line::from(vec![");
  ("src/insert_history.rs", 1071, "Rect", "new", "let viewport = Rect::new(0, height - 1, width, 1);");
  ("src/insert_history.rs", 1075, "Line", "from", "let line: Line<'static> = Line::from(vec![");
  ("src/insert_history.rs", 1140, "Rect", "new", "let viewport = ratatui::layout::Rect::new(0, height - 1, width, 1);");
  ("src/insert_history.rs", 1186, "Rect", "new", "let viewport = Rect::new(0, height - 1, width, 1);");
  ("src/insert_history.rs", 1190, "Line", "from", "let line: Line<'static> = Line::from(vec![\"  \xe2\x94\x82 \".into(), url.into()]);");
  ("src/insert_history.rs", 1212, "Rect", "new", "let viewport = Rect::new(0, height - 1, width, 1);");
  ("src/insert_history.rs", 1217, "Line", "from", "let line: Line<'static> = Line::from(vec![\"  \xe2\x94\x82 \".into(), url_like.into()]);");
  ("src/insert_history.rs", 1441, "Rect", "new", "term.set_viewport_area(Rect::new(");
  ("src/insert_history.rs", 1478, "Rect", "new", "term.set_viewport_area(Rect::new(");
  ("src/insert_history.rs", 1566, "Rect", "new", "let viewport = Rect::new(0, height - 1, width, 1);");
  ("src/insert_history.rs", 1570, "Line", "from", "let line: Line<'static> = Line::from(vec![");
  ("src/insert_history.rs", 1596, "Rect", "new", "let viewport = Rect::new(");
  ("src/insert_history.rs", 1604, "Line", "from", "let line: Line<'static> = Line::from(vec![");
  ("src/insert_history.rs", 1629, "Rect", "new", "let viewport = Rect::new(");
  ("src/insert_history.rs", 1637, "Line", "from", "let line = Line::from(");
  ("src/insert_history.rs", 1661, "Rect", "new", "let viewport = Rect::new(0, height - 1, width, 1);");
  ("src/insert_history.rs", 1664, "Line", "from", "let line = Line::from(\"alpha beta gamma delta epsilon zeta\");");
  ("src/insert_history.rs", 1687, "Rect", "new", "let viewport = Rect::new(");
  ("src/insert_history.rs", 1695, "Line", "from", "let line = Line::from(\"raw-start-aaaaaaaaaaaaaaaaaaaaaaaa-tail-must-remain\");");
  ("src/insert_history.rs", 1727, "Rect", "new", "term.set_viewport_area(Rect::new(");
  ("src/insert_history.rs", 1731, "Line", "from", "let line = Line::from(format!(\"raw-start-{}tail-must-remain\", \"a\".repeat(130)));");
  ("src/insert_history.rs", 1766, "Rect", "new", "let viewport = Rect::new(0, height - 1, width, 1);");
  ("src/insert_history.rs", 1769, "Line", "from", "let filler_line: Line<'static> = Line::from(vec![");
  ("src/insert_history.rs", 1776, "Line", "from", "let url_line: Line<'static> = Line::from(vec![\"  \xe2\x94\x82 \".into(), url_like.into()]);");
  ("src/insert_history.rs", 1806, "Rect", "new", "term.set_viewport_area(Rect::new(0, 0, width, 1));");
  ("src/insert_history.rs", 1809, "Line", "from", "insert_history_lines(&mut term, vec![Line::from(prompt)]).expect(\"insert prompt line\");");
  ("src/insert_history.rs", 1813, "Line", "from", "let url_line: Line<'static> = Line::from(vec![\"\xe2\x80\xa2 \".into(), long_url.into()]);");
  ("src/key_hint_label_tests.rs", 55, "Paragraph", "new", "Paragraph::new(hint).style(");
  ("src/keymap_setup/capture.rs", 75, "Line", "from", "Line::from(\"Remap Shortcut\".bold()),");
  ("src/keymap_setup/capture.rs", 76, "Line", "from", "Line::from(vec![");
  ("src/keymap_setup/capture.rs", 82, "Line", "from", "Line::from(vec![");
  ("src/keymap_setup/capture.rs", 104, "Line", "from", ".map(|line| Line::from(line.into_owned().dim())),");
  ("src/keymap_setup/capture.rs", 108, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/keymap_setup/capture.rs", 115, "Line", "from", ".map(|line| Line::from(line.into_owned().red())),");
  ("src/keymap_setup/capture.rs", 126, "Paragraph", "new", "Paragraph::new(self.lines(content_area.width)).render(content_area, buf);");
  ("src/keymap_setup/capture_tests.rs", 43, "Rect", "new", "let area = Rect::new(");
  ("src/keymap_setup/debug.rs", 65, "Line", "from", "Line::from(\"Keypress Inspector\".bold()),");
  ("src/keymap_setup/debug.rs", 66, "Line", "from", "Line::from(");
  ("src/keymap_setup/debug.rs", 78, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/keymap_setup/debug.rs", 79, "Line", "from", "lines.push(Line::from(\"Waiting for a keypress...\".cyan()));");
  ("src/keymap_setup/debug.rs", 83, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/keymap_setup/debug.rs", 84, "Line", "from", "lines.push(Line::from(vec![");
  ("src/keymap_setup/debug.rs", 90, "Line", "from", "lines.push(Line::from(vec![");
  ("src/keymap_setup/debug.rs", 112, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/keymap_setup/debug.rs", 113, "Line", "from", "lines.push(Line::from(\"Assigned actions:\".dim()));");
  ("src/keymap_setup/debug.rs", 115, "Line", "from", "lines.push(Line::from(\"  none\".dim()));");
  ("src/keymap_setup/debug.rs", 144, "Paragraph", "new", "Paragraph::new(self.lines(area.width)).render(area, buf);");
  ("src/keymap_setup/debug.rs", 216, "Line", "from", ".map(|line| Line::from(line.into_owned().dim())),");
  ("src/keymap_setup/menu_tests.rs", 51, "Rect", "new", "let area = Rect::new(");
  ("src/keymap_setup/menu_tests.rs", 112, "Rect", "new", "let area = Rect::new(");
  ("src/keymap_setup/picker.rs", 459, "Line", "from", "header.push(Line::from(\"Keymap\".bold()));");
  ("src/keymap_setup/picker.rs", 460, "Line", "from", "header.push(Line::from(description.dim()));");
  ("src/keymap_setup/picker.rs", 461, "Line", "from", "header.push(Line::from(summary.dim()));");
  ("src/keymap_setup/picker_tests.rs", 43, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/keymap_setup.rs", 176, "Line", "from", "Line::from(\"Edit Shortcut\".bold()),");
  ("src/keymap_setup.rs", 177, "Line", "from", "Line::from(vec![label.bold(), \" \xc2\xb7 \".dim(), context_label.dim()]),");
  ("src/keymap_setup.rs", 178, "Line", "from", "Line::from(vec![");
  ("src/keymap_setup.rs", 184, "Line", "from", "Line::from(vec![");
  ("src/keymap_setup.rs", 188, "Line", "from", "Line::from(description.to_string().dim()),");
  ("src/keymap_setup.rs", 335, "Paragraph", "new", "header: Box::new(Paragraph::new(header).wrap(Wrap { trim: false })),");
  ("src/keymap_setup.rs", 336, "Line", "from", "footer_note: Some(Line::from(vec![");
  ("src/keymap_setup.rs", 355, "Line", "from", "Line::from(\"Replace Binding\".bold()),");
  ("src/keymap_setup.rs", 356, "Line", "from", "Line::from(vec![");
  ("src/keymap_setup.rs", 361, "Line", "from", "Line::from(\"Choose the binding to replace.\".dim()),");
  ("src/keymap_setup.rs", 404, "Paragraph", "new", "header: Box::new(Paragraph::new(header).wrap(Wrap { trim: false })),");
  ("src/keymap_setup.rs", 429, "Paragraph", "new", "Paragraph::new(vec![");
  ("src/keymap_setup.rs", 430, "Line", "from", "Line::from(\"Shortcut Conflict\".bold()),");
  ("src/keymap_setup.rs", 431, "Line", "from", "Line::from(format!(\"{context}.{action} cannot use `{key}`.\").dim()),");
  ("src/keymap_setup.rs", 432, "Line", "from", "Line::from(error.red()),");
  ("src/keymap_setup.rs", 800, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/keymap_setup.rs", 808, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/keymap_setup.rs", 822, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/line_truncation.rs", 20, "Line", "from", "return Line::from(Vec::<Span<'static>>::new());");
  ("src/line_truncation.rs", 84, "Line", "from", "return Line::from(Vec::<Span<'static>>::new());");
  ("src/line_truncation_tests.rs", 8, "Line", "from", "let line = Line::from(\"ab\xef\xbd\xb6\xef\xbe\x9ec\");");
  ("src/line_truncation_tests.rs", 13, "Line", "from", "Line::from(\"ab\")");
  ("src/line_truncation_tests.rs", 17, "Line", "from", "Line::from(\"ab\xef\xbd\xb6\xef\xbe\x9e\")");
  ("src/markdown_render/math/render/structured.rs", 73, "Layout", "width", ".map(Layout::width)");
  ("src/markdown_render/math/render/structured.rs", 77, "Layout", "text", "let mut base = Layout::text(format!(\"{symbol:^width$}\"));");
  ("src/markdown_render/math/render/structured.rs", 126, "Layout", "text", "Some(Layout::text(format!(\"({base}){marker}{{{annotation}}}\")))");
  ("src/markdown_render/math/render/structured.rs", 192, "Layout", "text", "Some(Layout::text(format!(\"({})\", rows.join(\"; \"))))");
  ("src/markdown_render/math/render/structured.rs", 204, "Layout", "text", "Some(Layout::text(text?))");
  ("src/markdown_render/math/render.rs", 123, "Layout", "text", "let mut result = Layout::text(\"\");");
  ("src/markdown_render/math/render.rs", 211, "Layout", "text", "Some(Layout::text(");
  ("src/markdown_render/math/render.rs", 218, "Layout", "text", "Some(Layout::text(\" \"))");
  ("src/markdown_render/math/render.rs", 221, "Layout", "text", "ch => Some(Layout::text(ch.to_string())),");
  ("src/markdown_render/math/render.rs", 233, "Layout", "text", "',' | ';' | ':' | ' ' => Some(Layout::text(\" \")),");
  ("src/markdown_render/math/render.rs", 234, "Layout", "text", "'!' => Some(Layout::text(\"\")),");
  ("src/markdown_render/math/render.rs", 235, "Layout", "text", "'%' => Some(Layout::text(\"%\")),");
  ("src/markdown_render/math/render.rs", 236, "Layout", "text", "'{' => Some(Layout::text(\"{\")),");
  ("src/markdown_render/math/render.rs", 237, "Layout", "text", "'}' => Some(Layout::text(\"}\")),");
  ("src/markdown_render/math/render.rs", 238, "Layout", "text", "'|' => Some(Layout::text(\"\xe2\x80\x96\")),");
  ("src/markdown_render/math/render.rs", 257, "Layout", "text", "return Some(Layout::text(format!(");
  ("src/markdown_render/math/render.rs", 292, "Layout", "text", "Some(Layout::text(format!(\"\xe2\x88\x9a({})\", radicand.single()?)))");
  ("src/markdown_render/math/render.rs", 305, "Layout", "text", "Some(Layout::text(text))");
  ("src/markdown_render/math/render.rs", 325, "Layout", "text", "Some(Layout::text(format!(\"{text}{accent}\")))");
  ("src/markdown_render/math/render.rs", 338, "Layout", "text", "Some(Layout::text(text))");
  ("src/markdown_render/math/render.rs", 343, "Layout", "text", "'.' => Some(Layout::text(\"\")),");
  ("src/markdown_render/math/render.rs", 344, "Layout", "text", "ch @ ('(' | ')' | '[' | ']' | '|') => Some(Layout::text(ch.to_string())),");
  ("src/markdown_render/math/render.rs", 345, "Layout", "text", "'<' => Some(Layout::text(\"\xe2\x9f\xa8\")),");
  ("src/markdown_render/math/render.rs", 346, "Layout", "text", "'>' => Some(Layout::text(\"\xe2\x9f\xa9\")),");
  ("src/markdown_render/math/render.rs", 356, "Layout", "text", "delimiter(name).map(Layout::text)");
  ("src/markdown_render/math/render.rs", 361, "Layout", "text", "\"quad\" | \"qquad\" => Some(Layout::text(\" \")),");
  ("src/markdown_render/math/render.rs", 363, "Layout", "text", "Some(Layout::text(name))");
  ("src/markdown_render/math/render.rs", 365, "Layout", "text", "_ => symbol(name).map(Layout::text),");
  ("src/markdown_render/mermaid.rs", 57, "Line", "from", ".map(|line| Line::from(line.into_owned().dim()))");
  ("src/markdown_render/mermaid.rs", 73, "Line", "from", "Line::from(");
  ("src/markdown_render/question_preview.rs", 33, "Line", "default", "let mut line = Line::default();");
  ("src/markdown_render/table_key_value.rs", 155, "Line", "from", "out.push(HyperlinkLine::new(Line::from(Span::styled(");
  ("src/markdown_render/table_key_value.rs", 185, "Line", "raw", "HyperlinkLine::new(Line::raw(\" \".repeat(value_indent)))");
  ("src/markdown_render/table_key_value.rs", 226, "Line", "from", "join_lines(HyperlinkLine::new(Line::from(prefix)), line)");
  ("src/markdown_render/table_key_value.rs", 256, "Line", "default", "let mut label = HyperlinkLine::new(Line::default());");
  ("src/markdown_render/table_key_value.rs", 307, "Line", "default", "return vec![HyperlinkLine::new(Line::default())];");
  ("src/markdown_render/table_key_value.rs", 323, "Line", "default", "wrapped.push(HyperlinkLine::new(Line::default()));");
  ("src/markdown_render/web_links.rs", 30, "Line", "from", "let mut line = HyperlinkLine::new(Line::from(span));");
  ("src/markdown_render/web_links_tests.rs", 31, "Line", "from", "Text::from(Line::from(vec![");
  ("src/markdown_render/web_links_tests.rs", 53, "Line", "from", "Line::from(vec![");
  ("src/markdown_render/web_links_tests.rs", 142, "Line", "from", "line: Line::from(label),");
  ("src/markdown_render.rs", 389, "Line", "default", "self.lines.push(HyperlinkLine::new(Line::default()));");
  ("src/markdown_render.rs", 414, "Line", "default", "self.lines.push(HyperlinkLine::new(Line::default()));");
  ("src/markdown_render.rs", 827, "Line", "from", "self.push_line(Line::from(\"\xe2\x80\x94\xe2\x80\x94\xe2\x80\x94\"));");
  ("src/markdown_render.rs", 840, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 864, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 904, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 924, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 944, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 983, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 1027, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 1046, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 1059, "Line", "from", "self.push_line(Line::from(vec![Span::styled(content, heading_style)]));");
  ("src/markdown_render.rs", 1114, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 1139, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 1144, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 1148, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 1161, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 1213, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 1217, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 1236, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 1255, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 1260, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 1432, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 1466, "Alignment", "None", "Alignment::None => \"---\",");
  ("src/markdown_render.rs", 1467, "Alignment", "Left", "Alignment::Left => \":---\",");
  ("src/markdown_render.rs", 1468, "Alignment", "Center", "Alignment::Center => \":---:\",");
  ("src/markdown_render.rs", 1469, "Alignment", "Right", "Alignment::Right => \"---:\",");
  ("src/markdown_render.rs", 2095, "Line", "from", "HyperlinkLine::new(Line::from(Span::styled(text, style)))");
  ("src/markdown_render.rs", 2145, "Alignment", "Left", "Alignment::Left | Alignment::None => (0, remaining),");
  ("src/markdown_render.rs", 2145, "Alignment", "None", "Alignment::Left | Alignment::None => (0, remaining),");
  ("src/markdown_render.rs", 2146, "Alignment", "Center", "Alignment::Center => (remaining / 2, remaining - (remaining / 2)),");
  ("src/markdown_render.rs", 2147, "Alignment", "Right", "Alignment::Right => (remaining, 0),");
  ("src/markdown_render.rs", 2177, "Line", "from", "let mut out_line = HyperlinkLine::new(Line::from(spans).style(row_style));");
  ("src/markdown_render.rs", 2189, "Alignment", "Left", "Alignment::Left | Alignment::None => 0,");
  ("src/markdown_render.rs", 2189, "Alignment", "None", "Alignment::Left | Alignment::None => 0,");
  ("src/markdown_render.rs", 2190, "Alignment", "Center", "Alignment::Center => remaining / 2,");
  ("src/markdown_render.rs", 2191, "Alignment", "Right", "Alignment::Right => remaining,");
  ("src/markdown_render.rs", 2221, "Line", "from", "out.push(HyperlinkLine::new(Line::from(");
  ("src/markdown_render.rs", 2229, "Line", "default", "let mut out = HyperlinkLine::new(Line::default());");
  ("src/markdown_render.rs", 2332, "Alignment", "Left", "Alignment::Left => \":---\",");
  ("src/markdown_render.rs", 2333, "Alignment", "Center", "Alignment::Center => \":---:\",");
  ("src/markdown_render.rs", 2334, "Alignment", "Right", "Alignment::Right => \"---:\",");
  ("src/markdown_render.rs", 2335, "Alignment", "None", "Alignment::None => \"---\",");
  ("src/markdown_render.rs", 2351, "Line", "default", "return vec![HyperlinkLine::new(Line::default())];");
  ("src/markdown_render.rs", 2367, "Line", "default", "wrapped.push(HyperlinkLine::new(Line::default()));");
  ("src/markdown_render.rs", 2652, "Line", "from", "let mut line = HyperlinkLine::new(Line::from(span));");
  ("src/markdown_render.rs", 2802, "Line", "from_iter", "line.line = Line::from_iter(spans);");
  ("src/markdown_render.rs", 2857, "Line", "from", "line.line = Line::from(spans);");
  ("src/markdown_render.rs", 2906, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 2936, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 2961, "Line", "default", "let mut annotated = HyperlinkLine::new(Line::default());");
  ("src/markdown_render.rs", 2970, "Line", "from", "HyperlinkLine::new(Line::from(span))");
  ("src/markdown_render.rs", 2984, "Line", "default", "self.push_output_line(HyperlinkLine::new(Line::default()));");
  ("src/markdown_render.rs", 2986, "Line", "default", "self.push_line(Line::default());");
  ("src/markdown_render.rs", 3149, "Line", "from", "Line::from(vec![");
  ("src/markdown_render.rs", 3265, "Line", "from", "cell.push_annotated(Line::from(\"first line\").into(), &[]);");
  ("src/markdown_render.rs", 3267, "Line", "from", "cell.push_annotated(Line::from(\"second line\").into(), &[]);");
  ("src/markdown_render.rs", 3298, "Line", "from", "cell.push_annotated(Line::from(\"last\").into(), &[]);");
  ("src/markdown_render.rs", 3309, "Alignment", "None", "&[Alignment::None, Alignment::None],");
  ("src/markdown_render.rs", 3309, "Alignment", "None", "&[Alignment::None, Alignment::None],");
  ("src/markdown_render.rs", 3324, "Line", "from", "cell.push_annotated(Line::from(text.to_string()).into(), &[]);");
  ("src/markdown_render_tests.rs", 179, "Line", "from_iter", "Line::from_iter([\"# \".bold().underlined(), \"Heading 1\".bold().underlined()]),");
  ("src/markdown_render_tests.rs", 180, "Line", "default", "Line::default(),");
  ("src/markdown_render_tests.rs", 181, "Line", "from_iter", "Line::from_iter([\"## \".bold(), \"Heading 2\".bold()]),");
  ("src/markdown_render_tests.rs", 182, "Line", "default", "Line::default(),");
  ("src/markdown_render_tests.rs", 183, "Line", "from_iter", "Line::from_iter([\"### \".bold().italic(), \"Heading 3\".bold().italic()]),");
  ("src/markdown_render_tests.rs", 184, "Line", "default", "Line::default(),");
  ("src/markdown_render_tests.rs", 185, "Line", "from_iter", "Line::from_iter([\"#### \".italic(), \"Heading 4\".italic()]),");
  ("src/markdown_render_tests.rs", 186, "Line", "default", "Line::default(),");
  ("src/markdown_render_tests.rs", 187, "Line", "from_iter", "Line::from_iter([\"##### \".italic(), \"Heading 5\".italic()]),");
  ("src/markdown_render_tests.rs", 188, "Line", "default", "Line::default(),");
  ("src/markdown_render_tests.rs", 189, "Line", "from_iter", "Line::from_iter([\"###### \".italic(), \"Heading 6\".italic()]),");
  ("src/markdown_render_tests.rs", 198, "Line", "from_iter", "let expected = Text::from(Line::from_iter([\"> \", \"Blockquote\"]).green());");
  ("src/markdown_render_tests.rs", 230, "Line", "from_iter", "Line::from_iter([\"> \", \"Blockquote 1\"]).green(),");
  ("src/markdown_render_tests.rs", 231, "Line", "default", "Line::default(),");
  ("src/markdown_render_tests.rs", 232, "Line", "from_iter", "Line::from_iter([\"> \", \"Blockquote 2\"]).green(),");
  ("src/markdown_render_tests.rs", 243, "Line", "from_iter", "Line::from_iter([\"> \", \"one\"]).green(),");
  ("src/markdown_render_tests.rs", 244, "Line", "from_iter", "Line::from_iter([\"> \"]).green(),");
  ("src/markdown_render_tests.rs", 245, "Line", "from_iter", "Line::from_iter([\"> \", \"two\"]).green(),");
  ("src/markdown_render_tests.rs", 246, "Line", "from_iter", "Line::from_iter([\"> \"]).green(),");
  ("src/markdown_render_tests.rs", 247, "Line", "from_iter", "Line::from_iter([\"> \", \"three\"]).green(),");
  ("src/markdown_render_tests.rs", 258, "Line", "from_iter", "Line::from_iter([\"> \", \"Level 1\"]).green(),");
  ("src/markdown_render_tests.rs", 259, "Line", "from_iter", "Line::from_iter([\"> \"]).green(),");
  ("src/markdown_render_tests.rs", 260, "Line", "from_iter", "Line::from_iter([\"> \", \"> \", \"Level 2\"]).green(),");
  ("src/markdown_render_tests.rs", 271, "Line", "from_iter", "Line::from_iter([\"> \", \"\xe2\x80\xa2 \", \"item 1\"]).green(),");
  ("src/markdown_render_tests.rs", 272, "Line", "from_iter", "Line::from_iter([\"> \", \"\xe2\x80\xa2 \", \"item 2\"]).green(),");
  ("src/markdown_render_tests.rs", 283, "Line", "from_iter", "Line::from_iter(vec![");
  ("src/markdown_render_tests.rs", 289, "Line", "from_iter", "Line::from_iter(vec![");
  ("src/markdown_render_tests.rs", 305, "Line", "from_iter", "Line::from_iter([\"> \", \"\xe2\x80\xa2 \", \"parent\"]).green(),");
  ("src/markdown_render_tests.rs", 306, "Line", "from_iter", "Line::from_iter([\"> \", \"  \", \"> \", \"child\"]).green(),");
  ("src/markdown_render_tests.rs", 512, "Line", "from_iter", "Line::from_iter([");
  ("src/markdown_render_tests.rs", 518, "Line", "from_iter", "Line::from_iter([\"> \"]).green(),");
  ("src/markdown_render_tests.rs", 519, "Line", "from_iter", "Line::from_iter([\"> \", \"in blockquote\"]).green(),");
  ("src/markdown_render_tests.rs", 605, "Line", "from_iter", "let expected = Text::from_iter([Line::from_iter([\"\xe2\x80\xa2 \", \"List item 1\"])]);");
  ("src/markdown_render_tests.rs", 614, "Line", "from_iter", "Line::from_iter([\"\xe2\x80\xa2 \", \"List item 1\"]),");
  ("src/markdown_render_tests.rs", 615, "Line", "from_iter", "Line::from_iter([\"\xe2\x80\xa2 \", \"List item 2\"]),");
  ("src/markdown_render_tests.rs", 624, "Line", "from_iter", "Line::from_iter([\"1. \".light_blue(), \"List item 1\".into()]),");
  ("src/markdown_render_tests.rs", 625, "Line", "from_iter", "Line::from_iter([\"2. \".light_blue(), \"List item 2\".into()]),");
  ("src/markdown_render_tests.rs", 642, "Line", "from_iter", "Line::from_iter([\"\xe2\x80\xa2 \", \"List item 1\"]),");
  ("src/markdown_render_tests.rs", 643, "Line", "from_iter", "Line::from_iter([\"    \xe2\x80\xa2 \", \"Nested list item 1\"]),");
  ("src/markdown_render_tests.rs", 660, "Line", "from_iter", "Line::from_iter([\"3. \".light_blue(), \"First\".into()]),");
  ("src/markdown_render_tests.rs", 661, "Line", "from_iter", "Line::from_iter([\"4. \".light_blue(), \"Second\".into()]),");
  ("src/markdown_render_tests.rs", 672, "Line", "from_iter", "Line::from_iter([\"1. \".light_blue(), \"Outer\".into()]),");
  ("src/markdown_render_tests.rs", 673, "Line", "from_iter", "Line::from_iter([\"    \xe2\x80\xa2 \", \"Inner A\"]),");
  ("src/markdown_render_tests.rs", 674, "Line", "from_iter", "Line::from_iter([\"    \xe2\x80\xa2 \", \"Inner B\"]),");
  ("src/markdown_render_tests.rs", 675, "Line", "default", "Line::default(),");
  ("src/markdown_render_tests.rs", 676, "Line", "from_iter", "Line::from_iter([\"2. \".light_blue(), \"Next\".into()]),");
  ("src/markdown_render_tests.rs", 687, "Line", "from_iter", "Line::from_iter([\"\xe2\x80\xa2 \", \"Outer\"]),");
  ("src/markdown_render_tests.rs", 688, "Line", "from_iter", "Line::from_iter([\"    1. \".light_blue(), \"One\".into()]),");
  ("src/markdown_render_tests.rs", 689, "Line", "from_iter", "Line::from_iter([\"    2. \".light_blue(), \"Two\".into()]),");
  ("src/markdown_render_tests.rs", 690, "Line", "default", "Line::default(),");
  ("src/markdown_render_tests.rs", 691, "Line", "from_iter", "Line::from_iter([\"\xe2\x80\xa2 \", \"Last\"]),");
  ("src/markdown_render_tests.rs", 701, "Line", "from_iter", "Line::from_iter([\"1. \".light_blue(), \"First paragraph\".into()]),");
  ("src/markdown_render_tests.rs", 702, "Line", "default", "Line::default(),");
  ("src/markdown_render_tests.rs", 703, "Line", "from_iter", "Line::from_iter([\"   \", \"Second paragraph of same item\"]),");
  ("src/markdown_render_tests.rs", 704, "Line", "default", "Line::default(),");
  ("src/markdown_render_tests.rs", 705, "Line", "from_iter", "Line::from_iter([\"2. \".light_blue(), \"Next item\".into()]),");
  ("src/markdown_render_tests.rs", 716, "Line", "from_iter", "Line::from_iter([\"\xe2\x80\xa2 \", \"item line1\"]),");
  ("src/markdown_render_tests.rs", 717, "Line", "from_iter", "Line::from_iter([\"  \", \"item line2\"]),");
  ("src/markdown_render_tests.rs", 728, "Line", "from_iter", "Line::from_iter([\"1. \".light_blue(), \"A\".into()]),");
  ("src/markdown_render_tests.rs", 729, "Line", "from_iter", "Line::from_iter([\"    \xe2\x80\xa2 \", \"B\"]),");
  ("src/markdown_render_tests.rs", 730, "Line", "from_iter", "Line::from_iter([\"        1. \".light_blue(), \"C\".into()]),");
  ("src/markdown_render_tests.rs", 731, "Line", "default", "Line::default(),");
  ("src/markdown_render_tests.rs", 732, "Line", "from_iter", "Line::from_iter([\"2. \".light_blue(), \"D\".into()]),");
  ("src/markdown_render_tests.rs", 742, "Line", "from_iter", "Line::from_iter([\"1. \".light_blue(), \"First\".into()]),");
  ("src/markdown_render_tests.rs", 743, "Line", "from_iter", "Line::from_iter([\"2. \".light_blue(), \"Second\".into()]),");
  ("src/markdown_render_tests.rs", 753, "Line", "from_iter", "Line::from_iter([\"1. \".light_blue(), \"Tight\".into()]),");
  ("src/markdown_render_tests.rs", 754, "Line", "from_iter", "Line::from_iter([\"2. \".light_blue(), \"Loose\".into()]),");
  ("src/markdown_render_tests.rs", 764, "Line", "from_iter", "Line::from_iter([\"1. \".light_blue(), \"Foo\".into()]),");
  ("src/markdown_render_tests.rs", 765, "Line", "from_iter", "Line::from_iter([\"   \", \"Bar\"]),");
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

(* Production deviation fixed this round in
   Codex_onboarding_auth_surface against
   onboarding/auth.rs lines 942 and 986: the API-key
   confirm trim and the paste trim are Rust str::trim
   (Unicode White_Space).  The replica used OCaml
   String.trim (ASCII whitespace only) at both sites,
   so an NBSP/ideographic-space-only key was saved
   instead of reporting "API key cannot be empty", a
   Unicode-only paste was accepted into the field, and
   Unicode padding survived into the saved credential.
   Now both use
   Codex_markdown_table_render.trim_whitespace.
   Negative probes pin the empty-key gate, the padded
   saved value, the rejected Unicode-only paste and
   trimmed paste append/replace.  Working spinner,
   approval overlay and bottom-pane semantics
   untouched. *)
let onboarding_api_key_unicode_trim_pin =
  let module A = Codex_onboarding_auth_surface in
  let module C = Codex_keymap_chord_context_surface in
  let nbsp = "\xc2\xa0" in
  let ideo = "\xe3\x80\x80" in
  let fresh value prepopulated : A.auth_mode_widget =
    { A.highlighted_mode = A.Option_api_key;
      activation_guard = None; error = None;
      sign_in_state =
        A.Api_key_entry
          { A.api_key_value = value;
            prepopulated_from_env = prepopulated };
      login_status = A.Not_authenticated;
      app_server_target_remote = false;
      api_login_allowed = true;
      chatgpt_login_allowed = true;
      bedrock_setup_enabled = false;
      gcp_setup_enabled = false;
      gateway_setup_enabled = false;
      gateway_text_entry_active = None;
      animations_enabled = false;
      animations_suppressed = false; frame_requests = 0;
      effects = [] }
  in
  let enter : C.key_event =
    { C.event_code = C.Enter; event_modifiers = 0;
      event_kind = `Press }
  in
  let confirm widget =
    let saved = ref None in
    let handled =
      A.handle_api_key_entry_key_event
        ~is_cancel:(fun _ -> false)
        ~is_confirm:(fun _ -> true)
        ~save_api_key:(fun _ key -> saved := Some key)
        widget enter
    in
    (handled, !saved)
  in
  let value_of widget =
    match widget.A.sign_in_state with
    | A.Api_key_entry state -> state.A.api_key_value
    | _ -> "<not-entry>"
  in
  let empty_widget = fresh (nbsp ^ ideo) false in
  let empty_handled, empty_saved = confirm empty_widget in
  let padded_handled, padded_saved =
    confirm (fresh (nbsp ^ "sk-test" ^ ideo) false)
  in
  let paste_widget = fresh "sk-" false in
  let unicode_paste =
    A.handle_api_key_entry_paste paste_widget (nbsp ^ ideo)
  in
  let padded_paste =
    A.handle_api_key_entry_paste paste_widget
      (nbsp ^ "pasted" ^ ideo)
  in
  let prepop_widget = fresh "sk-env" true in
  let prepop_paste =
    A.handle_api_key_entry_paste prepop_widget
      (ideo ^ "sk-new" ^ nbsp)
  in
  empty_handled && empty_saved = None
  && empty_widget.A.error
     = Some "API key cannot be empty"
  && padded_handled && padded_saved = Some "sk-test"
  && not unicode_paste && padded_paste
  && value_of paste_widget = "sk-pasted"
  && prepop_paste && value_of prepop_widget = "sk-new"

let widget_layout_config_panel_markdown_render_pin =
  List.length embodied_entries = 700
  && count_kind "Line" = 486
  && count_kind "Rect" = 104
  && count_kind "Paragraph" = 53
  && count_kind "Layout" = 30
  && count_kind "Alignment" = 18
  && count_kind "Constraint" = 9
  && count_kind "Block" = 0
  && List.length distinct_files = 75
  && count_head "Line" "from" = 350
  && count_head "Rect" "new" = 100
  && count_head "Line" "from_iter" = 59
  && (match embodied_entries with
      | (path, line, kind, head, _) :: _ ->
          path = "src/config_panel/config_panel_tests.rs"
          && line = 257 && kind = "Rect" && head = "new"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, kind, head, _ ->
          path = "src/markdown_render_tests.rs"
          && line = 765 && kind = "Line"
          && head = "from_iter"
      | exception _ -> false)
  && onboarding_api_key_unicode_trim_pin
