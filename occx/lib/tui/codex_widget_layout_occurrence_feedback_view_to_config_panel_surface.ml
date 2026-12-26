(* Widget-layout occurrence semantics surface: second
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
   This chunk embodies occurrences 701..1,400
   (src/bottom_pane/feedback_view.rs:255 Line::from ..
   src/config_panel/config_panel_tests.rs:49 Rect::new;
   Rect 295, Line 293, Paragraph 63, Constraint 29,
   Layout 14, Block 6, Alignment 0; most frequent
   Rect::new 294, Line::from 262, Paragraph::new 63)
   across 104 files, each entry carrying source, line,
   kind, head and trimmed source line.  Embodied 1,400,
   residual 1,598 of 2,998; next occurrence
   src/config_panel/config_panel_tests.rs:257 Rect::new.
   No cross-track sums; this ledger counts widget/
   layout branch occurrences only and says nothing
   about correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/bottom_pane/feedback_view.rs", 255, "Line", "from", "Line::from(vec![\"  • \".into(), \"client-logs.txt (if available)\".into()]).into(),");
  ("src/bottom_pane/feedback_view.rs", 256, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/feedback_view.rs", 261, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/feedback_view.rs", 266, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/feedback_view.rs", 271, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/feedback_view.rs", 280, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/feedback_view.rs", 290, "Line", "from", "header_lines.push(Line::from(vec![\"  • \".into(), name.into()]).into());");
  ("src/bottom_pane/feedback_view.rs", 293, "Line", "from", "header_lines.push(Line::from(vec![\"  • \".into(), filename.into()]).into());");
  ("src/bottom_pane/feedback_view.rs", 297, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/feedback_view.rs", 305, "Line", "from", "header_lines.push(Line::from(\"\").into());");
  ("src/bottom_pane/feedback_view.rs", 306, "Line", "from", "header_lines.push(Line::from(\"Connectivity diagnostics\".bold()).into());");
  ("src/bottom_pane/feedback_view.rs", 309, "Line", "from", ".push(Line::from(vec![\"  - \".into(), diagnostic.headline.clone().into()]).into());");
  ("src/bottom_pane/feedback_view.rs", 311, "Line", "from", "header_lines.push(Line::from(vec![\"    - \".dim(), detail.clone().into()]).into());");
  ("src/bottom_pane/feedback_view.rs", 352, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/file_search_popup.rs", 139, "Line", "from", "Line::from(parent.to_string_lossy().into_owned()),");
  ("src/bottom_pane/file_search_popup.rs", 241, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/footer.rs", 154, "Line", "from", "let mut line = Line::from(self.label(/*show_cycle_hint*/ false).magenta());");
  ("src/bottom_pane/footer.rs", 243, "Paragraph", "new", "Paragraph::new(prefix_lines(");
  ("src/bottom_pane/footer.rs", 271, "Paragraph", "new", "Paragraph::new(prefix_lines(");
  ("src/bottom_pane/footer.rs", 311, "Line", "from", "let mut line = Line::from(\"\");");
  ("src/bottom_pane/footer.rs", 598, "Line", "from", "Some(Line::from(vec![Span::from(label).magenta()]))");
  ("src/bottom_pane/footer.rs", 609, "Line", "from", "let ide_context_indicator = ide_context_active.then(|| Line::from(vec![\"IDE context\".cyan()]));");
  ("src/bottom_pane/footer.rs", 630, "Line", "default", "let mut line = Line::default();");
  ("src/bottom_pane/footer.rs", 778, "Line", "from", "vec![Line::from(\"reverse-i-search: \").set_style(secondary_text_style())]");
  ("src/bottom_pane/footer.rs", 852, "Line", "default", "let mut line = Line::default();");
  ("src/bottom_pane/footer.rs", 926, "Line", "from", "Line::from(spans)");
  ("src/bottom_pane/footer.rs", 930, "Line", "from", "let mut line = Line::from(key.spans());");
  ("src/bottom_pane/footer.rs", 938, "Line", "from", "let mut line = Line::from(esc.spans());");
  ("src/bottom_pane/footer.rs", 942, "Line", "from", "let mut line = Line::from(esc.spans());");
  ("src/bottom_pane/footer.rs", 953, "Line", "from", "return Line::from(vec![");
  ("src/bottom_pane/footer.rs", 960, "Line", "from", "return Line::from(vec![");
  ("src/bottom_pane/footer.rs", 965, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/footer.rs", 1049, "Rect", "new", "let area = Rect::new(0, 0, f.area().width, height);");
  ("src/bottom_pane/footer.rs", 1527, "Line", "from", "status_line_value: Some(Line::from(\"Status line content\".to_string()).into()),");
  ("src/bottom_pane/footer.rs", 1543, "Line", "from", "status_line_value: Some(Line::from(\"Status line content\".to_string()).into()),");
  ("src/bottom_pane/footer.rs", 1559, "Line", "from", "status_line_value: Some(Line::from(\"Status line content\".to_string()).into()),");
  ("src/bottom_pane/footer.rs", 1651, "Line", "from", "Line::from(");
  ("src/bottom_pane/footer.rs", 1694, "Line", "from", "status_line_value: Some(Line::from(\"Status line content\".to_string()).into()),");
  ("src/bottom_pane/footer.rs", 1713, "Line", "from", "status_line_value: Some(Line::from(");
  ("src/bottom_pane/hook_status.rs", 25, "Line", "from", "truncate_line_with_ellipsis_if_overflow(Line::from(spans).dim(), usize::from(area.width))");
  ("src/bottom_pane/hooks_browser_render.rs", 28, "Line", "from", "let line = Line::from(format!(");
  ("src/bottom_pane/hooks_browser_render.rs", 64, "Rect", "new", "let row_area = Rect::new(");
  ("src/bottom_pane/hooks_browser_render.rs", 70, "Paragraph", "new", "Paragraph::new(line.clone())");
  ("src/bottom_pane/hooks_browser_render.rs", 107, "Paragraph", "new", "let header_height = Paragraph::new(header)");
  ("src/bottom_pane/hooks_browser_render.rs", 119, "Layout", "vertical", "Layout::vertical([Constraint::Fill(1), Constraint::Length(1)]).areas(area);");
  ("src/bottom_pane/hooks_browser_render.rs", 119, "Constraint", "Fill", "Layout::vertical([Constraint::Fill(1), Constraint::Length(1)]).areas(area);");
  ("src/bottom_pane/hooks_browser_render.rs", 119, "Constraint", "Length", "Layout::vertical([Constraint::Fill(1), Constraint::Length(1)]).areas(area);");
  ("src/bottom_pane/hooks_browser_render.rs", 132, "Paragraph", "new", "let header = Paragraph::new(header).wrap(Wrap { trim: false });");
  ("src/bottom_pane/hooks_browser_render.rs", 136, "Layout", "vertical", "Layout::vertical([Constraint::Length(header_height), Constraint::Fill(1)])");
  ("src/bottom_pane/hooks_browser_render.rs", 136, "Constraint", "Length", "Layout::vertical([Constraint::Length(header_height), Constraint::Fill(1)])");
  ("src/bottom_pane/hooks_browser_render.rs", 136, "Constraint", "Fill", "Layout::vertical([Constraint::Length(header_height), Constraint::Fill(1)])");
  ("src/bottom_pane/hooks_browser_render.rs", 139, "Rect", "new", "let body = Rect::new(area.x, body.y, area.width, body.height);");
  ("src/bottom_pane/hooks_browser_render.rs", 144, "Paragraph", "new", "Paragraph::new(\"  No hooks installed for this event.\")");
  ("src/bottom_pane/hooks_browser_render.rs", 153, "Layout", "vertical", "Layout::vertical([Constraint::Length(list_height), Constraint::Fill(1)])");
  ("src/bottom_pane/hooks_browser_render.rs", 153, "Constraint", "Length", "Layout::vertical([Constraint::Length(list_height), Constraint::Fill(1)])");
  ("src/bottom_pane/hooks_browser_render.rs", 153, "Constraint", "Fill", "Layout::vertical([Constraint::Length(list_height), Constraint::Fill(1)])");
  ("src/bottom_pane/hooks_browser_render.rs", 169, "Line", "from", "crate::terminal_hyperlinks::annotate_web_urls_in_line(Line::from(vec![");
  ("src/bottom_pane/hooks_browser_render.rs", 226, "Line", "from", "Line::from(format!(\"{}…\", last_span.content)),");
  ("src/bottom_pane/hooks_browser_render_tests.rs", 31, "Line", "from", "let row = Line::from(vec![");
  ("src/bottom_pane/hooks_browser_render_tests.rs", 37, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/hooks_browser_view.rs", 316, "Line", "from", "lines.push(Line::from(header));");
  ("src/bottom_pane/hooks_browser_view.rs", 353, "Line", "from", "Line::from(row_line).style(selection_style())");
  ("src/bottom_pane/hooks_browser_view.rs", 355, "Line", "from", "Line::from(row_line)");
  ("src/bottom_pane/hooks_browser_view.rs", 385, "Line", "default", "lines.push(Line::default());");
  ("src/bottom_pane/hooks_browser_view.rs", 389, "Line", "default", "lines.push(Line::default());");
  ("src/bottom_pane/hooks_browser_view.rs", 395, "Line", "default", "lines.push(Line::default());");
  ("src/bottom_pane/hooks_browser_view.rs", 436, "Line", "from", "let mut line = Line::from(vec![");
  ("src/bottom_pane/hooks_browser_view.rs", 569, "Line", "from", "let footer = Line::from(spans);");
  ("src/bottom_pane/hooks_browser_view.rs", 788, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/hooks_browser_view.rs", 815, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/hooks_browser_view.rs", 918, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/list_selection_view.rs", 488, "Line", "from", "let title = params.title.map(|title| Line::from(title.bold()));");
  ("src/bottom_pane/list_selection_view.rs", 489, "Line", "from", "let subtitle = params.subtitle.map(|subtitle| Line::from(subtitle.dim()));");
  ("src/bottom_pane/list_selection_view.rs", 493, "Paragraph", "new", "Paragraph::new(title.into_iter().chain(subtitle).collect::<Vec<_>>())");
  ("src/bottom_pane/list_selection_view.rs", 1135, "Line", "default", "lines.resize(height.max(lines.len()), Line::default());");
  ("src/bottom_pane/list_selection_view.rs", 1146, "Line", "from", ".map(|description| Line::from(description.clone()).dim())");
  ("src/bottom_pane/list_selection_view.rs", 1159, "Line", "from", ".map(|description| wrap(Line::from(description).dim()).len())");
  ("src/bottom_pane/list_selection_view.rs", 1163, "Line", "default", "lines.resize(height.max(lines.len()), Line::default());");
  ("src/bottom_pane/list_selection_view.rs", 1774, "Layout", "vertical", "Layout::vertical([Constraint::Fill(1), Constraint::Length(footer_rows)]).areas(area);");
  ("src/bottom_pane/list_selection_view.rs", 1774, "Constraint", "Fill", "Layout::vertical([Constraint::Fill(1), Constraint::Length(footer_rows)]).areas(area);");
  ("src/bottom_pane/list_selection_view.rs", 1774, "Constraint", "Length", "Layout::vertical([Constraint::Fill(1), Constraint::Length(footer_rows)]).areas(area);");
  ("src/bottom_pane/list_selection_view.rs", 1779, "Block", "default", "ratatui::widgets::Block::default()");
  ("src/bottom_pane/list_selection_view.rs", 1789, "Rect", "new", "Rect::new(");
  ("src/bottom_pane/list_selection_view.rs", 1845, "Line", "from", "Line::from(\"Resize to review\").render(outer_content_area, buf);");
  ("src/bottom_pane/list_selection_view.rs", 1851, "Layout", "vertical", "Layout::vertical([Constraint::Fill(1), Constraint::Length(1)]).areas(header_area);");
  ("src/bottom_pane/list_selection_view.rs", 1851, "Constraint", "Fill", "Layout::vertical([Constraint::Fill(1), Constraint::Length(1)]).areas(header_area);");
  ("src/bottom_pane/list_selection_view.rs", 1851, "Constraint", "Length", "Layout::vertical([Constraint::Fill(1), Constraint::Length(1)]).areas(header_area);");
  ("src/bottom_pane/list_selection_view.rs", 1859, "Line", "from", "Line::from(spans).dim().render(elision_area, buf);");
  ("src/bottom_pane/list_selection_view.rs", 1890, "Line", "from", "Line::from(mode).right_aligned().render(search_area, buf);");
  ("src/bottom_pane/list_selection_view.rs", 1893, "Line", "from", "Line::from(query_span).render(field, buf);");
  ("src/bottom_pane/list_selection_view.rs", 1901, "Line", "from", "Line::from(vec![label.cyan().bold(), query_span]).render(search_area, buf);");
  ("src/bottom_pane/list_selection_view.rs", 1909, "Line", "from", "Line::from(query_span).render(search_area, buf);");
  ("src/bottom_pane/list_selection_view.rs", 1944, "Rect", "new", "Rect::new(");
  ("src/bottom_pane/list_selection_view.rs", 1961, "Rect", "new", "let side_area = Rect::new(side_x, content_area.y, sw, content_area.height);");
  ("src/bottom_pane/list_selection_view.rs", 1972, "Rect", "new", "Rect::new(");
  ("src/bottom_pane/list_selection_view.rs", 1983, "Rect", "new", "Rect::new(");
  ("src/bottom_pane/list_selection_view.rs", 1995, "Rect", "new", "let clear_area = Rect::new(");
  ("src/bottom_pane/list_selection_view.rs", 2006, "Layout", "vertical", "let [note_area, hint_area] = Layout::vertical([");
  ("src/bottom_pane/list_selection_view.rs", 2007, "Constraint", "Length", "Constraint::Length(note_height),");
  ("src/bottom_pane/list_selection_view.rs", 2008, "Constraint", "Length", "Constraint::Length(hint_height),");
  ("src/bottom_pane/list_selection_view.rs", 2040, "Paragraph", "new", "Paragraph::new(hint_lines).dim().render(hint_area, buf);");
  ("src/bottom_pane/list_selection_view.rs", 2262, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/list_selection_view.rs", 2410, "Rect", "new", "let area = Rect::new(0, 0, 120, 35);");
  ("src/bottom_pane/list_selection_view.rs", 2440, "Line", "from", "let footer_note = Line::from(vec![");
  ("src/bottom_pane/list_selection_view.rs", 3634, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/list_selection_view.rs", 3693, "Rect", "new", "let area = Rect::new(0, 20, width, height);");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1097, "Line", "from", "tips.push(Line::from(");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1430, "Line", "from", "Some(Line::from(format!(\"option {selected}/{total}\").dim()))");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1454, "Line", "from", "let line = Line::from(spans).dim();");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1455, "Paragraph", "new", "Paragraph::new(line).render(");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1470, "Rect", "new", "let outer = Rect::new(0, 0, width, u16::MAX);");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1542, "Line", "from", "Line::from(format!(\"{base} ({unanswered} required unanswered)\").dim())");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1544, "Line", "from", "Line::from(base.dim())");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1547, "Line", "from", "Line::from(\"No fields\".dim())");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1549, "Paragraph", "new", "Paragraph::new(progress_line).render(progress_area, buf);");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1827, "Line", "width", "Line::width,");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2299, "Rect", "new", "let area = Rect::new(0, 0, width, overlay.desired_height(width));");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2462, "Rect", "new", "Rect::new(");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2819, "Rect", "new", "let area = Rect::new(0, 0, 40, 20);");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2871, "Rect", "new", "render_snapshot(&overlay, Rect::new(0, 0, 120, 16))");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2902, "Rect", "new", "render_snapshot(&overlay, Rect::new(0, 0, 120, 16))");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2925, "Rect", "new", "render_snapshot(&overlay, Rect::new(0, 0, 120, 16))");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2953, "Rect", "new", "render_snapshot(&overlay, Rect::new(0, 0, 120, 16))");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2983, "Rect", "new", "render_snapshot(&overlay, Rect::new(0, 0, 120, 16))");
  ("src/bottom_pane/mcp_server_elicitation.rs", 3036, "Rect", "new", "render_snapshot(&overlay, Rect::new(0, 0, 120, 16))");
  ("src/bottom_pane/memories_settings_view.rs", 104, "Line", "from", "docs_link: Line::from(vec![");
  ("src/bottom_pane/memories_settings_view.rs", 122, "Paragraph", "new", "header.push(Paragraph::new(Line::from(\"Memories\".bold())).wrap(Wrap { trim: false }));");
  ("src/bottom_pane/memories_settings_view.rs", 122, "Line", "from", "header.push(Paragraph::new(Line::from(\"Memories\".bold())).wrap(Wrap { trim: false }));");
  ("src/bottom_pane/memories_settings_view.rs", 124, "Paragraph", "new", "Paragraph::new(Line::from(");
  ("src/bottom_pane/memories_settings_view.rs", 124, "Line", "from", "Paragraph::new(Line::from(");
  ("src/bottom_pane/memories_settings_view.rs", 136, "Paragraph", "new", "Paragraph::new(Line::from(\"Reset all memories?\".bold())).wrap(Wrap { trim: false }),");
  ("src/bottom_pane/memories_settings_view.rs", 136, "Line", "from", "Paragraph::new(Line::from(\"Reset all memories?\".bold())).wrap(Wrap { trim: false }),");
  ("src/bottom_pane/memories_settings_view.rs", 139, "Paragraph", "new", "Paragraph::new(Line::from(");
  ("src/bottom_pane/memories_settings_view.rs", 139, "Line", "from", "Paragraph::new(Line::from(");
  ("src/bottom_pane/memories_settings_view.rs", 366, "Layout", "vertical", "let [content_area, footer_area] = Layout::vertical([");
  ("src/bottom_pane/memories_settings_view.rs", 367, "Constraint", "Fill", "Constraint::Fill(1),");
  ("src/bottom_pane/memories_settings_view.rs", 368, "Constraint", "Length", "Constraint::Length(hint_lines.len() as u16),");
  ("src/bottom_pane/memories_settings_view.rs", 372, "Block", "default", "Block::default()");
  ("src/bottom_pane/memories_settings_view.rs", 395, "Layout", "vertical", "Layout::vertical([Constraint::Fill(1), Constraint::Length(docs_height)])");
  ("src/bottom_pane/memories_settings_view.rs", 395, "Constraint", "Fill", "Layout::vertical([Constraint::Fill(1), Constraint::Length(docs_height)])");
  ("src/bottom_pane/memories_settings_view.rs", 395, "Constraint", "Length", "Layout::vertical([Constraint::Fill(1), Constraint::Length(docs_height)])");
  ("src/bottom_pane/memories_settings_view.rs", 426, "Paragraph", "new", "Paragraph::new(hint_lines).dim().render(hint_area, buf);");
  ("src/bottom_pane/memories_settings_view.rs", 467, "Line", "from", "Line::from(spans)");
  ("src/bottom_pane/memories_settings_view_tests.rs", 18, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/mentions_v2/footer.rs", 29, "Line", "from", "let line = Line::from(spans);");
  ("src/bottom_pane/mentions_v2/render.rs", 78, "Line", "from", "Line::from(\"Mentions\".bold()),");
  ("src/bottom_pane/mentions_v2/render.rs", 79, "Line", "from", "Line::from(\"Files, directories, plugins, skills and tasks\".dim()),");
  ("src/bottom_pane/mentions_v2/render.rs", 110, "Line", "from", "Line::from(query.to_owned().dim()),");
  ("src/bottom_pane/mentions_v2/render.rs", 147, "Line", "from", "Line::from(vec![\"  \".into(), empty_message.italic()]).render(area, buf);");
  ("src/bottom_pane/mentions_v2/render.rs", 245, "Line", "from", "let line = Line::from(spans);");
  ("src/bottom_pane/mentions_v2/render.rs", 260, "Line", "from", "let primary = Line::from(primary_spans(row, base_style));");
  ("src/bottom_pane/mentions_v2/render.rs", 269, "Line", "from", "Line::from(spans)");
  ("src/bottom_pane/mentions_v2/render.rs", 332, "Line", "from", "return Some(Line::from(spans));");
  ("src/bottom_pane/mentions_v2/render.rs", 338, "Line", "from", ".map(|description| Line::from(description.to_string().set_style(dim_style)))");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 64, "Rect", "new", "let mut buffer = Buffer::empty(Rect::new(/*x*/ 0, /*y*/ 0, width, height));");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 83, "Rect", "new", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 146, "Rect", "new", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 192, "Rect", "new", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 226, "Rect", "new", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 266, "Rect", "new", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/bottom_pane/mod.rs", 3213, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/mod.rs", 3238, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/mod.rs", 3282, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/mod.rs", 3549, "Rect", "new", "let area = Rect::new(0, 0, 60, 6);");
  ("src/bottom_pane/mod.rs", 3851, "Rect", "new", "Rect::new(");
  ("src/bottom_pane/mod.rs", 3955, "Rect", "new", "let area = Rect::new(0, 0, 40, 6);");
  ("src/bottom_pane/mod.rs", 4005, "Rect", "new", "let area = Rect::new(0, 0, 40, 6);");
  ("src/bottom_pane/mod.rs", 4085, "Rect", "new", "let area = Rect::new(0, 0, 30, height);");
  ("src/bottom_pane/mod.rs", 4112, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/mod.rs", 4141, "Rect", "new", "let area = Rect::new(0, 0, width, after);");
  ("src/bottom_pane/mod.rs", 4177, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/mod.rs", 4210, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/mod.rs", 4242, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/mod.rs", 4273, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/mod.rs", 4384, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/mod.rs", 4411, "Rect", "new", "let area = Rect::new(0, 0, width, pane.desired_height(width));");
  ("src/bottom_pane/mod.rs", 4446, "Rect", "new", "let frame = render_snapshot(&pane, Rect::new(0, 0, 80, 8));");
  ("src/bottom_pane/mod.rs", 4568, "Rect", "new", "let frame = render_snapshot(&pane, Rect::new(0, 0, 26, 8));");
  ("src/bottom_pane/mod.rs", 4588, "Rect", "new", "let frame = render_snapshot(&pane, Rect::new(0, 0, width, height));");
  ("src/bottom_pane/mod.rs", 4606, "Rect", "new", "let clipped = render_snapshot(&pane, Rect::new(0, 0, width, short));");
  ("src/bottom_pane/mod.rs", 4627, "Rect", "new", "let frame = render_snapshot(&pane, Rect::new(0, 0, 80, 8));");
  ("src/bottom_pane/mod.rs", 4873, "Rect", "new", "let area = Rect::new(0, 0, 40, pane.desired_height(/*width*/ 40).max(2));");
  ("src/bottom_pane/multi_select_picker.rs", 632, "Layout", "vertical", "Layout::vertical([Constraint::Fill(1), Constraint::Length(footer_height)]).areas(area);");
  ("src/bottom_pane/multi_select_picker.rs", 632, "Constraint", "Fill", "Layout::vertical([Constraint::Fill(1), Constraint::Length(footer_height)]).areas(area);");
  ("src/bottom_pane/multi_select_picker.rs", 632, "Constraint", "Length", "Layout::vertical([Constraint::Fill(1), Constraint::Length(footer_height)]).areas(area);");
  ("src/bottom_pane/multi_select_picker.rs", 634, "Block", "default", "Block::default()");
  ("src/bottom_pane/multi_select_picker.rs", 653, "Line", "from", "Line::from(query_span).render(search_area, buf);");
  ("src/bottom_pane/multi_select_picker.rs", 672, "Layout", "vertical", "Layout::vertical([Constraint::Length(1), Constraint::Length(hint_height)])");
  ("src/bottom_pane/multi_select_picker.rs", 672, "Constraint", "Length", "Layout::vertical([Constraint::Length(1), Constraint::Length(hint_height)])");
  ("src/bottom_pane/multi_select_picker.rs", 672, "Constraint", "Length", "Layout::vertical([Constraint::Length(1), Constraint::Length(hint_height)])");
  ("src/bottom_pane/multi_select_picker.rs", 686, "Paragraph", "new", "Paragraph::new(hint_lines).dim().render(hint_area, buf);");
  ("src/bottom_pane/multi_select_picker.rs", 698, "Line", "from", "///     .on_preview(|items| Some(Line::from(\"Preview\")))");
  ("src/bottom_pane/multi_select_picker.rs", 827, "Paragraph", "new", "header.push(Paragraph::new(self.title.bold()).wrap(Wrap { trim: false }));");
  ("src/bottom_pane/multi_select_picker.rs", 829, "Paragraph", "new", "header.push(Paragraph::new(subtitle.dim()).wrap(Wrap { trim: false }));");
  ("src/bottom_pane/multi_select_picker.rs", 866, "Line", "from", "footer_hint: Line::from(instructions),");
  ("src/bottom_pane/multi_select_picker.rs", 926, "Rect", "new", "let area = Rect::new(0, 0, width, view.desired_height(width));");
  ("src/bottom_pane/multi_select_picker.rs", 1143, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, /*width*/ 80, height);");
  ("src/bottom_pane/multi_select_picker.rs", 1199, "Line", "from", "Some(Line::from(");
  ("src/bottom_pane/multi_select_picker.rs", 1210, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/pending_input_preview.rs", 83, "Line", "from", "std::iter::once(Line::from(spans)),");
  ("src/bottom_pane/pending_input_preview.rs", 84, "Line", "from", "RtOptions::new(width as usize).subsequent_indent(Line::from(\"  \".dim())),");
  ("src/bottom_pane/pending_input_preview.rs", 109, "Line", "from", "Self::push_section_header(&mut lines, width, Line::from(header));");
  ("src/bottom_pane/pending_input_preview.rs", 118, "Line", "from", ".map(|line| Line::from(line.to_owned().dim())),");
  ("src/bottom_pane/pending_input_preview.rs", 120, "Line", "from", ".initial_indent(Line::from(\"  ↳ \".dim()))");
  ("src/bottom_pane/pending_input_preview.rs", 121, "Line", "from", ".subsequent_indent(Line::from(\"    \")),");
  ("src/bottom_pane/pending_input_preview.rs", 123, "Line", "from", "Self::push_truncated_preview_lines(&mut lines, wrapped, Line::from(\"    …\".dim()));");
  ("src/bottom_pane/pending_input_preview.rs", 129, "Line", "from", "lines.push(HyperlinkLine::new(Line::from(\"\")));");
  ("src/bottom_pane/pending_input_preview.rs", 142, "Line", "from", ".map(|line| Line::from(line.to_owned().dim())),");
  ("src/bottom_pane/pending_input_preview.rs", 144, "Line", "from", ".initial_indent(Line::from(\"  ↳ \".dim()))");
  ("src/bottom_pane/pending_input_preview.rs", 145, "Line", "from", ".subsequent_indent(Line::from(\"    \")),");
  ("src/bottom_pane/pending_input_preview.rs", 147, "Line", "from", "Self::push_truncated_preview_lines(&mut lines, wrapped, Line::from(\"    …\".dim()));");
  ("src/bottom_pane/pending_input_preview.rs", 153, "Line", "from", "lines.push(HyperlinkLine::new(Line::from(\"\")));");
  ("src/bottom_pane/pending_input_preview.rs", 162, "Line", "from", ".map(|line| Line::from(line.to_owned().dim().italic())),");
  ("src/bottom_pane/pending_input_preview.rs", 164, "Line", "from", ".initial_indent(Line::from(\"  ↳ \".dim()))");
  ("src/bottom_pane/pending_input_preview.rs", 165, "Line", "from", ".subsequent_indent(Line::from(\"    \")),");
  ("src/bottom_pane/pending_input_preview.rs", 170, "Line", "from", "Line::from(\"    …\".dim().italic()),");
  ("src/bottom_pane/pending_input_preview.rs", 179, "Line", "from", "let mut hint = Line::from(\"    \");");
  ("src/bottom_pane/pending_input_preview.rs", 319, "Rect", "new", "let area = Rect::new(0, 0, 32, queue.desired_height(/*width*/ 32));");
  ("src/bottom_pane/pending_input_preview.rs", 355, "Rect", "new", "let area = Rect::new(0, 0, width, queue.desired_height(width));");
  ("src/bottom_pane/pending_input_preview.rs", 367, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 368, "Rect", "new", "queue.render(Rect::new(0, 0, width, height), &mut buf);");
  ("src/bottom_pane/pending_input_preview.rs", 381, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 382, "Rect", "new", "queue.render(Rect::new(0, 0, width, height), &mut buf);");
  ("src/bottom_pane/pending_input_preview.rs", 401, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 402, "Rect", "new", "queue.render(Rect::new(0, 0, width, height), &mut buf);");
  ("src/bottom_pane/pending_input_preview.rs", 417, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 418, "Rect", "new", "queue.render(Rect::new(0, 0, width, height), &mut buf);");
  ("src/bottom_pane/pending_input_preview.rs", 430, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 431, "Rect", "new", "queue.render(Rect::new(0, 0, width, height), &mut buf);");
  ("src/bottom_pane/pending_input_preview.rs", 450, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 451, "Rect", "new", "queue.render(Rect::new(0, 0, width, height), &mut buf);");
  ("src/bottom_pane/pending_input_preview.rs", 473, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 474, "Rect", "new", "queue.render(Rect::new(0, 0, width, height), &mut buf);");
  ("src/bottom_pane/pending_input_preview.rs", 485, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 486, "Rect", "new", "queue.render(Rect::new(0, 0, width, height), &mut buf);");
  ("src/bottom_pane/pending_input_preview.rs", 508, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 509, "Rect", "new", "queue.render(Rect::new(0, 0, width, height), &mut buf);");
  ("src/bottom_pane/pending_input_preview.rs", 524, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_input_preview.rs", 525, "Rect", "new", "queue.render(Rect::new(0, 0, width, height), &mut buf);");
  ("src/bottom_pane/pending_thread_approvals.rs", 48, "Line", "from", "std::iter::once(Line::from(format!(\"Approval needed in {thread}\"))),");
  ("src/bottom_pane/pending_thread_approvals.rs", 50, "Line", "from", ".initial_indent(Line::from(vec![\"  \".into(), \"!\".red().bold(), \" \".into()]))");
  ("src/bottom_pane/pending_thread_approvals.rs", 51, "Line", "from", ".subsequent_indent(Line::from(\"    \")),");
  ("src/bottom_pane/pending_thread_approvals.rs", 57, "Line", "from", "lines.push(Line::from(\"    ...\".dim().italic()));");
  ("src/bottom_pane/pending_thread_approvals.rs", 61, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/pending_thread_approvals.rs", 69, "Paragraph", "new", "Paragraph::new(lines).into()");
  ("src/bottom_pane/pending_thread_approvals.rs", 95, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/pending_thread_approvals.rs", 96, "Rect", "new", "widget.render(Rect::new(0, 0, width, height), &mut buf);");
  ("src/bottom_pane/picker_rows.rs", 101, "Rect", "new", "Rect::new(");
  ("src/bottom_pane/picker_style.rs", 63, "Line", "from", "Line::from(symbol)");
  ("src/bottom_pane/picker_style.rs", 65, "Rect", "new", ".render(Rect::new(area.x, y, /*width*/ 1, /*height*/ 1), buf);");
  ("src/bottom_pane/popup_consts.rs", 18, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/questions.rs", 138, "Line", "from", "hint = Line::from(key.spans());");
  ("src/bottom_pane/questions.rs", 161, "Line", "default", "lines.push(Line::default());");
  ("src/bottom_pane/questions.rs", 166, "Line", "from", "let mut option = Line::from(format!(\"  {number}. \"));");
  ("src/bottom_pane/questions.rs", 172, "Line", "from", "lines.push(Line::from(format!(\"     … {remaining} more options\").dim()));");
  ("src/bottom_pane/questions.rs", 183, "Line", "default", "lines.push(Line::default());");
  ("src/bottom_pane/questions.rs", 217, "Paragraph", "new", "Paragraph::new(lines).render(inner, buf);");
  ("src/bottom_pane/questions.rs", 222, "Rect", "new", "let inner = menu_surface_inset(Rect::new(0, 0, width, u16::MAX));");
  ("src/bottom_pane/questions_tests.rs", 48, "Rect", "new", "let area = Rect::new(0, 0, 48, pane.desired_height(/*width*/ 48));");
  ("src/bottom_pane/questions_tests.rs", 146, "Rect", "new", "let area = Rect::new(0, 0, 48, bottom.desired_height(/*width*/ 48));");
  ("src/bottom_pane/questions_tests.rs", 205, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/questions_tests.rs", 234, "Rect", "new", "super::tests::render_snapshot(&bottom, Rect::new(0, 0, 48, height))");
  ("src/bottom_pane/request_user_input/mod.rs", 604, "Line", "from", "tips.push(Line::from(");
  ("src/bottom_pane/request_user_input/mod.rs", 681, "Line", "width", "Line::width,");
  ("src/bottom_pane/request_user_input/mod.rs", 1909, "Rect", "new", "!render_snapshot_at(&overlay, Rect::new(0, 0, 120, 16), now).contains(\"auto-resolves\")");
  ("src/bottom_pane/request_user_input/mod.rs", 1935, "Rect", "new", "render_snapshot_at(&overlay, Rect::new(0, 0, 120, 16), now)");
  ("src/bottom_pane/request_user_input/mod.rs", 1954, "Rect", "new", "let area = Rect::new(0, 0, 120, 16);");
  ("src/bottom_pane/request_user_input/mod.rs", 3416, "Rect", "new", "let area = Rect::new(0, 0, 120, 16);");
  ("src/bottom_pane/request_user_input/mod.rs", 3439, "Rect", "new", "let area = Rect::new(0, 0, 120, 16);");
  ("src/bottom_pane/request_user_input/mod.rs", 3456, "Rect", "new", "let area = Rect::new(0, 0, 120, 10);");
  ("src/bottom_pane/request_user_input/mod.rs", 3486, "Rect", "new", "let sections = overlay.layout_sections(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/request_user_input/mod.rs", 3507, "Rect", "new", "let content_area = menu_surface_inset(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/request_user_input/mod.rs", 3583, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/request_user_input/mod.rs", 3603, "Rect", "new", "let area = Rect::new(0, 0, 120, 18);");
  ("src/bottom_pane/request_user_input/mod.rs", 3626, "Rect", "new", "let rendered = render_snapshot(&overlay, Rect::new(0, 0, 80, 20));");
  ("src/bottom_pane/request_user_input/mod.rs", 3654, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/request_user_input/mod.rs", 3706, "Rect", "new", "let area = Rect::new(0, 0, 120, 12);");
  ("src/bottom_pane/request_user_input/mod.rs", 3758, "Rect", "new", "let area = Rect::new(0, 0, 80, 10);");
  ("src/bottom_pane/request_user_input/mod.rs", 3778, "Rect", "new", "let area = Rect::new(0, 0, 40, 18);");
  ("src/bottom_pane/request_user_input/mod.rs", 3816, "Rect", "new", "let area = Rect::new(0, 0, 120, 10);");
  ("src/bottom_pane/request_user_input/mod.rs", 3839, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/request_user_input/mod.rs", 3874, "Rect", "new", "let area = Rect::new(0, 0, 120, 10);");
  ("src/bottom_pane/request_user_input/mod.rs", 3894, "Rect", "new", "let area = Rect::new(0, 0, 120, 10);");
  ("src/bottom_pane/request_user_input/mod.rs", 3917, "Rect", "new", "let area = Rect::new(0, 0, 120, 15);");
  ("src/bottom_pane/request_user_input/mod.rs", 3941, "Rect", "new", "let area = Rect::new(0, 0, 120, 12);");
  ("src/bottom_pane/request_user_input/mod.rs", 3967, "Rect", "new", "let area = Rect::new(0, 0, 80, 12);");
  ("src/bottom_pane/request_user_input/render.rs", 73, "Rect", "new", "let outer = Rect::new(0, 0, width, u16::MAX);");
  ("src/bottom_pane/request_user_input/render.rs", 138, "Line", "from", "title_line: Line::from(super::UNANSWERED_CONFIRM_TITLE.bold()),");
  ("src/bottom_pane/request_user_input/render.rs", 139, "Line", "from", "subtitle_line: Line::from(subtitle.dim()),");
  ("src/bottom_pane/request_user_input/render.rs", 166, "Rect", "new", "let outer = Rect::new(0, 0, width, u16::MAX);");
  ("src/bottom_pane/request_user_input/render.rs", 198, "Paragraph", "new", "Paragraph::new(line).render(");
  ("src/bottom_pane/request_user_input/render.rs", 249, "Paragraph", "new", "Paragraph::new(line).render(");
  ("src/bottom_pane/request_user_input/render.rs", 291, "Line", "from", "Line::from(vec![label.dim(), \" · \".dim(), suffix])");
  ("src/bottom_pane/request_user_input/render.rs", 293, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/request_user_input/render.rs", 299, "Line", "from", "Line::from(self.progress_prefix_text().dim())");
  ("src/bottom_pane/request_user_input/render.rs", 305, "Paragraph", "new", "Paragraph::new(progress_line).render(sections.progress_area, buf);");
  ("src/bottom_pane/request_user_input/render.rs", 364, "Line", "from", "Some(Line::from(format!(\"option {selected}/{total}\").dim()))");
  ("src/bottom_pane/request_user_input/render.rs", 386, "Line", "from", "let line = Line::from(spans).dim();");
  ("src/bottom_pane/request_user_input/render.rs", 394, "Paragraph", "new", "Paragraph::new(line).render(row_area, buf);");
  ("src/bottom_pane/request_user_input/render.rs", 457, "Rect", "new", "let scratch_area = Rect::new(0, 0, area.width, area.height);");
  ("src/bottom_pane/request_user_input/render.rs", 494, "Line", "from", "return Line::from(Vec::<Span<'static>>::new());");
  ("src/bottom_pane/request_user_input/render.rs", 504, "Line", "from", "return Line::from(ellipsis);");
  ("src/bottom_pane/request_user_input/render.rs", 548, "Line", "from", "return Line::from(ellipsis);");
  ("src/bottom_pane/request_user_input/render.rs", 587, "Line", "from", "Line::from(spans_out).style(line_style)");
  ("src/bottom_pane/request_user_input/render_tests.rs", 13, "Line", "from", "let line = Line::from(\"abｶﾞ tail\");");
  ("src/bottom_pane/request_user_input/render_tests.rs", 17, "Line", "from", "Line::from(vec![Span::raw(\"ab\"), Span::raw(\"…\")])");
  ("src/bottom_pane/request_user_input/render_tests.rs", 24, "Line", "from", "Line::from(vec![\"ab\".bold(), \"ｶﾞ\".cyan(), \" tail\".dim()]),");
  ("src/bottom_pane/request_user_input/render_tests.rs", 25, "Line", "from", "Line::from(vec![\"xy\".bold(), \"ﾊﾟ\".magenta(), \" tail\".dim()]),");
  ("src/bottom_pane/request_user_input/render_tests.rs", 28, "Rect", "new", "let area = Rect::new(0, 0, 5, 2);");
  ("src/bottom_pane/request_user_input/render_tests.rs", 31, "Paragraph", "new", "Paragraph::new(lines.to_vec()).render(area, &mut buf);");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 41, "Rect", "new", "Rect::new(0, 0, width, overlay.desired_height(width))");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 128, "Rect", "new", "let area = Rect::new(0, 0, width, overlay.desired_height(width));");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 226, "Rect", "new", "let area = Rect::new(0, 0, 40, 11);");
  ("src/bottom_pane/selection_picker_layout.rs", 50, "Rect", "new", "let rect = Rect::new(area.x, y, area.width, height);");
  ("src/bottom_pane/selection_picker_tests.rs", 45, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/bottom_pane/selection_popup_common.rs", 118, "Block", "default", "Block::default()");
  ("src/bottom_pane/selection_popup_common.rs", 134, "Line", "from", ".initial_indent(Line::from(\"\"))");
  ("src/bottom_pane/selection_popup_common.rs", 135, "Line", "from", ".subsequent_indent(Line::from(\"\"));");
  ("src/bottom_pane/selection_popup_common.rs", 168, "Line", "from", "line_width(&Line::from(spans))");
  ("src/bottom_pane/selection_popup_common.rs", 212, "Line", "from", "line_width(&Line::from(row.name_prefix_spans.clone()))");
  ("src/bottom_pane/selection_popup_common.rs", 403, "Line", "from", "Line::from(empty_message.dim().italic()).render(area, buf);");
  ("src/bottom_pane/selection_popup_common.rs", 579, "Line", "from", "Line::from(empty_message.dim().italic()).render(area, buf);");
  ("src/bottom_pane/selection_popup_common.rs", 790, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/bottom_pane/selection_popup_common.rs", 842, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/bottom_pane/selection_popup_common.rs", 918, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 20, /*height*/ 2);");
  ("src/bottom_pane/selection_popup_common.rs", 932, "Rect", "new", "let row_area = Rect::new(area.x, area.y + row_index as u16, area.width, 1);");
  ("src/bottom_pane/selection_popup_common.rs", 934, "Paragraph", "new", "ratatui::widgets::Paragraph::new(line),");
  ("src/bottom_pane/selection_popup_common.rs", 952, "Rect", "new", "let area = Rect::new(0, 0, 9, 2);");
  ("src/bottom_pane/selection_popup_common.rs", 1035, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/selection_popup_common.rs", 1115, "Rect", "new", "let area = Rect::new(0, 0, 16, 1);");
  ("src/bottom_pane/selection_row_layout.rs", 126, "Line", "from", "let name_prefix_width = line_width(&Line::from(row.name_prefix_spans.clone()));");
  ("src/bottom_pane/selection_row_layout.rs", 160, "Line", "from", "let name_width = name_prefix_width + line_width(&Line::from(name_spans.clone()));");
  ("src/bottom_pane/selection_row_layout.rs", 180, "Line", "from", "Line::from(spans)");
  ("src/bottom_pane/selection_row_links.rs", 95, "Line", "from", ".initial_indent(Line::from(\"\"))");
  ("src/bottom_pane/selection_row_links.rs", 96, "Line", "from", ".subsequent_indent(Line::from(\" \".repeat(name_wrap_indent)));");
  ("src/bottom_pane/selection_row_links.rs", 99, "Line", "from", "let desc_options = RtOptions::new(right_width).initial_indent(Line::from(\"\"));");
  ("src/bottom_pane/selection_row_links.rs", 134, "Line", "from", "let mut line = HyperlinkLine::new(Line::from(spans));");
  ("src/bottom_pane/selection_row_links.rs", 156, "Line", "from", ".initial_indent(Line::from(\"\"))");
  ("src/bottom_pane/selection_row_links.rs", 157, "Line", "from", ".subsequent_indent(Line::from(\" \".repeat(continuation_indent)));");
  ("src/bottom_pane/selection_row_links_tests.rs", 22, "Rect", "new", "let area = Rect::new(0, 0, 48, if single_line { 1 } else { 12 });");
  ("src/bottom_pane/selection_tabs.rs", 54, "Line", "from", ".map(|label| Line::from(*label).width() + 2)");
  ("src/bottom_pane/selection_tabs.rs", 76, "Rect", "new", "let tab = Rect::new(x, area.y, /*width*/ 1, /*height*/ 1);");
  ("src/bottom_pane/selection_tabs.rs", 77, "Line", "from", "Line::from(\"‹\").dim().render(tab, buf);");
  ("src/bottom_pane/selection_tabs.rs", 84, "Line", "from", "let line = Line::from(format!(\" {} \", labels[idx]));");
  ("src/bottom_pane/selection_tabs.rs", 91, "Rect", "new", "let tab = Rect::new(x, area.y, width, /*height*/ 1);");
  ("src/bottom_pane/selection_tabs.rs", 97, "Rect", "new", "let tab = Rect::new(");
  ("src/bottom_pane/selection_tabs.rs", 103, "Line", "from", "Line::from(\"›\").dim().render(tab, buf);");
  ("src/bottom_pane/selection_tabs_tests.rs", 10, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 1);");
  ("src/bottom_pane/shortcut_hud.rs", 73, "Line", "default", "let mut lines = vec![Line::default()];");
  ("src/bottom_pane/shortcut_hud.rs", 93, "Line", "width", "Line::width,");
  ("src/bottom_pane/shortcut_hud.rs", 134, "Line", "from", "let mut title = Line::from(self.title.as_str().bold());");
  ("src/bottom_pane/shortcut_hud.rs", 166, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/shortcut_hud.rs", 174, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/shortcut_hud.rs", 215, "Paragraph", "new", "Paragraph::new(commands).render(command_area, buf);");
  ("src/bottom_pane/shortcut_hud.rs", 229, "Rect", "new", "let content_width = menu_surface_inset(Rect::new(");
  ("src/bottom_pane/shortcut_hud.rs", 251, "Line", "default", "column.push(Line::default());");
  ("src/bottom_pane/shortcut_hud.rs", 279, "Line", "default", "let mut line = Line::default();");
  ("src/bottom_pane/shortcut_hud.rs", 303, "Paragraph", "new", "Paragraph::new(lines).render(area, buf);");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 184, "Line", "from", "let mut line = Line::from(\"│ \".set_style(frame)).style(panel);");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 206, "Line", "default", "let mut lane = Line::default();");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 239, "Line", "default", "lines.push(framed(Line::default(), panel, frame, geometry));");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 253, "Line", "from", "let mut lines = vec![Line::from(format!(\"┌{rail}┐\").set_style(frame))];");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 385, "Line", "from", "lines.push(Line::from(format!(\"├{rail}┤\").set_style(frame)));");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 392, "Line", "from", "lines.push(Line::from(format!(\"└{rail}┘\").set_style(frame)));");
  ("src/bottom_pane/shortcut_overlay.rs", 371, "Line", "from", "let mut heading = Line::from(\"Keyboard shortcuts\".bold());");
  ("src/bottom_pane/shortcut_overlay.rs", 458, "Line", "from", "result.push(Line::from(");
  ("src/bottom_pane/shortcut_overlay.rs", 504, "Line", "default", "result.push(Line::default());");
  ("src/bottom_pane/shortcut_overlay.rs", 509, "Line", "default", "result.push(Line::default());");
  ("src/bottom_pane/shortcut_overlay.rs", 515, "Line", "default", "let mut line = Line::default();");
  ("src/bottom_pane/shortcut_overlay.rs", 523, "Line", "from", "line = Line::from(key_hint::plain(KeyCode::Esc).spans());");
  ("src/bottom_pane/shortcut_overlay.rs", 531, "Line", "from", "[Line::from(vec![");
  ("src/bottom_pane/shortcut_overlay.rs", 548, "Line", "from", "lines.push(Line::from(\"… resize to see all\").dim());");
  ("src/bottom_pane/shortcut_overlay.rs", 552, "Paragraph", "new", "Paragraph::new(lines).render(area, buf);");
  ("src/bottom_pane/skill_popup.rs", 372, "Layout", "vertical", "Layout::vertical([Constraint::Length(area.height - 1), Constraint::Length(1)])");
  ("src/bottom_pane/skill_popup.rs", 372, "Constraint", "Length", "Layout::vertical([Constraint::Length(area.height - 1), Constraint::Length(1)])");
  ("src/bottom_pane/skill_popup.rs", 372, "Constraint", "Length", "Layout::vertical([Constraint::Length(area.height - 1), Constraint::Length(1)])");
  ("src/bottom_pane/skill_popup.rs", 400, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/skill_popup.rs", 478, "Rect", "new", "let area = Rect::new(0, 0, width, popup.calculate_required_height(width));");
  ("src/bottom_pane/skills_toggle_view.rs", 67, "Paragraph", "new", "Paragraph::new(Line::from(\"Enable/Disable Skills\".bold())).wrap(Wrap { trim: false }),");
  ("src/bottom_pane/skills_toggle_view.rs", 67, "Line", "from", "Paragraph::new(Line::from(\"Enable/Disable Skills\".bold())).wrap(Wrap { trim: false }),");
  ("src/bottom_pane/skills_toggle_view.rs", 70, "Paragraph", "new", "Paragraph::new(Line::from(");
  ("src/bottom_pane/skills_toggle_view.rs", 70, "Line", "from", "Paragraph::new(Line::from(");
  ("src/bottom_pane/skills_toggle_view.rs", 292, "Layout", "vertical", "let [content_area, footer_area] = Layout::vertical([");
  ("src/bottom_pane/skills_toggle_view.rs", 293, "Constraint", "Fill", "Constraint::Fill(1),");
  ("src/bottom_pane/skills_toggle_view.rs", 294, "Constraint", "Length", "Constraint::Length(hint_lines.len() as u16),");
  ("src/bottom_pane/skills_toggle_view.rs", 298, "Block", "default", "Block::default()");
  ("src/bottom_pane/skills_toggle_view.rs", 318, "Line", "from", "Line::from(query_span).render(search_area, buf);");
  ("src/bottom_pane/skills_toggle_view.rs", 338, "Paragraph", "new", "Paragraph::new(hint_lines).dim().render(hint_area, buf);");
  ("src/bottom_pane/skills_toggle_view.rs", 377, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/status_line.rs", 104, "Line", "from", "Self::from(Line::from(text))");
  ("src/bottom_pane/status_line.rs", 211, "Line", "default", "let mut prefix = Line::default().style(line.style);");
  ("src/bottom_pane/status_line_style.rs", 438, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/status_line_style.rs", 501, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/status_line_tests.rs", 24, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/status_line_tests.rs", 51, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 1);");
  ("src/bottom_pane/status_line_tests.rs", 77, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/status_line_tests.rs", 81, "Rect", "new", "Rect::new(");
  ("src/bottom_pane/status_line_tests.rs", 99, "Rect", "new", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/bottom_pane/status_line_tests.rs", 218, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, 90, 4));");
  ("src/bottom_pane/status_line_tests.rs", 220, "Rect", "new", "line.render(Rect::new(1, 0, 80, 1), &mut buf, StatusLineFocus::Focused);");
  ("src/bottom_pane/status_line_tests.rs", 221, "Rect", "new", "line.render(Rect::new(4, 1, 80, 1), &mut buf, StatusLineFocus::Unfocused);");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 33, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 86, "Rect", "new", "let hidden_area = Rect::new(");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 92, "Rect", "new", "let visible_area = Rect::new(");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 180, "Rect", "new", "let footer_only_area = Rect::new(");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 206, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 237, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 275, "Rect", "new", "let area = Rect::new(0, 0, 40, pane.desired_height(/*width*/ 40));");
  ("src/bottom_pane/tests/picker_hint_tests.rs", 27, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/tests/picker_hint_tests.rs", 48, "Line", "from", "Some(Line::from(\"custom controls\")),");
  ("src/bottom_pane/tests/picker_hint_tests.rs", 49, "Line", "from", "Some(Line::from(\"custom controls\")),");
  ("src/bottom_pane/tests/picker_hint_tests.rs", 51, "Line", "default", "(true, Some(Line::default()), Some(Line::default())),");
  ("src/bottom_pane/tests/picker_hint_tests.rs", 51, "Line", "default", "(true, Some(Line::default()), Some(Line::default())),");
  ("src/bottom_pane/tests/picker_hint_tests.rs", 56, "Line", "from", "Some(Line::from(\"custom controls\")),");
  ("src/bottom_pane/tests/picker_hint_tests.rs", 57, "Line", "from", "Some(Line::from(\"custom controls\")),");
  ("src/bottom_pane/textarea/editing_tests.rs", 37, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/textarea/hyperlinks.rs", 106, "Line", "from", "let mut annotated = HyperlinkLine::new(Line::from(visible.into_owned()));");
  ("src/bottom_pane/textarea/hyperlinks.rs", 121, "Rect", "new", "Rect::new(area.x, area.y + row as u16, area.width, /*height*/ 1);");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 39, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 126, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 312, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 341, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/textarea/mouse_tests.rs", 31, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/textarea/mouse_tests.rs", 89, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/textarea/mouse_tests.rs", 117, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/textarea/mouse_tests.rs", 142, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/textarea/mouse_tests.rs", 214, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/textarea/mouse_tests.rs", 237, "Rect", "new", "render(&t, Rect::new(0, 0, 20, 1), &mut state);");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1135, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 8, /*height*/ 2);");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1282, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 3, /*height*/ 4);");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 29, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 8, /*height*/ 2);");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 40, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 4, /*height*/ 3);");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 83, "Rect", "new", "let area = Rect::new(0, 0, width, /*height*/ 2);");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 150, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 4, /*height*/ 3);");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 177, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 4, /*height*/ 2);");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 224, "Rect", "new", "let area = Rect::new(0, 0, width, t.desired_height(width));");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 274, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 4, /*height*/ 2);");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 347, "Line", "from", "adaptive_wrap_lines([Line::from(text)], RtOptions::new(usize::from(width)))");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 399, "Rect", "new", "let area = Rect::new(0, 0, width, text.len() as u16 + 1);");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 427, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 9, /*height*/ 1);");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 474, "Rect", "new", "let area = Rect::new(1, 0, width, /*height*/ 3);");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 504, "Rect", "new", "let outer = Rect::new(0, 0, /*width*/ 4, /*height*/ 2);");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 509, "Rect", "new", "Rect::new(0, 0, /*width*/ 3, /*height*/ 2),");
  ("src/bottom_pane/textarea.rs", 244, "Rect", "default", "rendered_area: Cell::new(Rect::default()),");
  ("src/bottom_pane/textarea.rs", 2538, "Rect", "new", "buf.set_style(Rect::new(area.x, y, area.width, 1), base_style);");
  ("src/bottom_pane/textarea.rs", 2782, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 8, /*height*/ 1);");
  ("src/bottom_pane/textarea.rs", 4080, "Rect", "new", "let area = Rect::new(0, 0, 6, 10); // width 6 -> wraps words");
  ("src/bottom_pane/textarea.rs", 4092, "Rect", "new", "let small_area = Rect::new(0, 0, 6, 1);");
  ("src/bottom_pane/textarea.rs", 4110, "Rect", "new", "let area = Rect::new(2, 3, /*width*/ 4, /*height*/ 2);");
  ("src/bottom_pane/textarea.rs", 4121, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 4, /*height*/ 3);");
  ("src/bottom_pane/textarea.rs", 4138, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 4, /*height*/ 3);");
  ("src/bottom_pane/textarea.rs", 4157, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 5, /*height*/ 3);");
  ("src/bottom_pane/textarea.rs", 4177, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 4, /*height*/ 2);");
  ("src/bottom_pane/textarea.rs", 4206, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 4, /*height*/ 3);");
  ("src/bottom_pane/textarea.rs", 4226, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 4, /*height*/ 5);");
  ("src/bottom_pane/textarea.rs", 4234, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 4, /*height*/ 4);");
  ("src/bottom_pane/textarea.rs", 4276, "Rect", "new", "let area = Rect::new(0, 0, width, expected_height);");
  ("src/bottom_pane/textarea.rs", 4290, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 5, /*height*/ 2);");
  ("src/bottom_pane/textarea.rs", 4309, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 10, /*height*/ 2);");
  ("src/bottom_pane/textarea.rs", 4327, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 4, /*height*/ 3);");
  ("src/bottom_pane/textarea.rs", 4341, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 4, /*height*/ 2);");
  ("src/bottom_pane/textarea.rs", 4365, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 4, /*height*/ 3);");
  ("src/bottom_pane/textarea.rs", 4367, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, /*width*/ 8, /*height*/ 3));");
  ("src/bottom_pane/textarea.rs", 4369, "Rect", "new", "buf.set_style(Rect::new(4, 0, /*width*/ 4, /*height*/ 3), protected_style);");
  ("src/bottom_pane/textarea.rs", 4390, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 4, /*height*/ 3);");
  ("src/bottom_pane/textarea.rs", 4426, "Rect", "new", "t.cursor_pos(Rect::new(0, 0, /*width*/ 0, /*height*/ 1)),");
  ("src/bottom_pane/textarea.rs", 4430, "Rect", "new", "t.cursor_pos(Rect::new(0, 0, /*width*/ 1, /*height*/ 0)),");
  ("src/bottom_pane/textarea.rs", 4438, "Rect", "new", "let area = Rect::new(0, 0, 20, 1);");
  ("src/bottom_pane/textarea.rs", 4504, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 5, /*height*/ 2);");
  ("src/bottom_pane/textarea.rs", 4534, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/textarea.rs", 4572, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 4, /*height*/ 2);");
  ("src/bottom_pane/textarea.rs", 4590, "Rect", "new", "let area = Rect::new(0, 0, /*width*/ 2, /*height*/ 3);");
  ("src/bottom_pane/textarea.rs", 4610, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/textarea.rs", 4632, "Rect", "new", "let area = Rect::new(2, 5, 20, 3);");
  ("src/bottom_pane/textarea.rs", 4651, "Rect", "new", "let small_area = Rect::new(0, 0, wrap_width, 2);");
  ("src/bottom_pane/textarea.rs", 4666, "Rect", "new", "let area = Rect::new(0, 0, wrap_width, 3);");
  ("src/bottom_pane/textarea.rs", 4688, "Rect", "new", "let area = Rect::new(0, 0, 4, 10);");
  ("src/bottom_pane/textarea.rs", 4693, "Rect", "new", "let small_area = Rect::new(0, 0, 4, 1);");
  ("src/bottom_pane/textarea.rs", 4718, "Rect", "new", "let area = Rect::new(0, 0, 4, 2);");
  ("src/bottom_pane/textarea.rs", 4999, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/textarea.rs", 5002, "Rect", "new", "let full_area = Rect::new(0, 0, width, total_lines.max(1));");
  ("src/bottom_pane/title_setup.rs", 211, "Line", "from", "return Some(Line::from(preview));");
  ("src/bottom_pane/title_setup.rs", 233, "Line", "from", "Some(Line::from(preview))");
  ("src/bottom_pane/unified_exec_footer.rs", 66, "Line", "from", "vec![Line::from(truncated.dim())]");
  ("src/bottom_pane/unified_exec_footer.rs", 76, "Paragraph", "new", "Paragraph::new(self.render_lines(area.width)).render(area, buf);");
  ("src/bottom_pane/unified_exec_footer.rs", 102, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/unified_exec_footer.rs", 103, "Rect", "new", "footer.render(Rect::new(0, 0, width, height), &mut buf);");
  ("src/bottom_pane/unified_exec_footer.rs", 113, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/unified_exec_footer.rs", 114, "Rect", "new", "footer.render(Rect::new(0, 0, width, height), &mut buf);");
  ("src/bottom_pane/user_verification.rs", 274, "Line", "from", "header.push(Line::from(\"\"));");
  ("src/bottom_pane/user_verification.rs", 282, "Line", "from", "lines.push(Line::from(vec![");
  ("src/bottom_pane/user_verification.rs", 286, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/bottom_pane/user_verification.rs", 289, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/user_verification.rs", 297, "Line", "from", "Line::from(\"\"),");
  ("src/bottom_pane/user_verification.rs", 298, "Line", "from", "Line::from(request.description.clone()),");
  ("src/bottom_pane/user_verification.rs", 305, "Paragraph", "new", "view.push(Paragraph::new(\"Waiting for verification…\".bold()).wrap(Wrap { trim: false }));");
  ("src/bottom_pane/user_verification.rs", 306, "Line", "from", "view.push(Line::from(\"\"));");
  ("src/bottom_pane/user_verification.rs", 308, "Line", "from", "view.push(Line::from(\"\"));");
  ("src/bottom_pane/user_verification.rs", 310, "Paragraph", "new", "Paragraph::new(accept_cancel_hint_line(");
  ("src/bottom_pane/user_verification_tests.rs", 9, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/user_verification_tests.rs", 10, "Rect", "new", "view.render(Rect::new(0, 0, width, height), &mut buf);");
  ("src/bottom_pane/user_verification_tests.rs", 181, "Rect", "new", "let area = Rect::new(0, 0, 30, view.desired_height(/*width*/ 30));");
  ("src/bottom_pane/user_verification_tests.rs", 226, "Rect", "new", "let area = Rect::new(0, 0, 40, 12);");
  ("src/bottom_pane/view_stack.rs", 24, "Rect", "new", "Rect::new(");
  ("src/bottom_pane/view_stack.rs", 96, "Rect", "new", "self.area(Rect::new(/*x*/ 0, /*y*/ 0, width, u16::MAX))");
  ("src/bottom_pane/view_stack_tests.rs", 62, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/bottom_pane/voice_strip.rs", 98, "Line", "from", "let mut status = Line::from(vec![\"voice \".dim(), marker, activity]);");
  ("src/bottom_pane/voice_strip.rs", 129, "Line", "from", "status = Line::from(vec![\"voice\".dim()]);");
  ("src/bottom_pane/voice_strip.rs", 145, "Paragraph", "new", "Paragraph::new(status).render(Rect::new(area.x, area.y, area.width, /*height*/ 1), buf);");
  ("src/bottom_pane/voice_strip.rs", 145, "Rect", "new", "Paragraph::new(status).render(Rect::new(area.x, area.y, area.width, /*height*/ 1), buf);");
  ("src/bottom_pane/voice_strip.rs", 170, "Paragraph", "new", "Paragraph::new(Line::from(meters))");
  ("src/bottom_pane/voice_strip.rs", 170, "Line", "from", "Paragraph::new(Line::from(meters))");
  ("src/bottom_pane/voice_strip.rs", 171, "Rect", "new", ".render(Rect::new(area.x, area.y + 1, area.width, /*height*/ 1), buf);");
  ("src/bottom_pane/voice_strip_tests.rs", 30, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 2);");
  ("src/bottom_pane/warnings_view_render.rs", 26, "Layout", "vertical", "Layout::vertical([Constraint::Min(0), Constraint::Length(1)]).areas(area);");
  ("src/bottom_pane/warnings_view_render.rs", 26, "Constraint", "Min", "Layout::vertical([Constraint::Min(0), Constraint::Length(1)]).areas(area);");
  ("src/bottom_pane/warnings_view_render.rs", 26, "Constraint", "Length", "Layout::vertical([Constraint::Min(0), Constraint::Length(1)]).areas(area);");
  ("src/bottom_pane/warnings_view_render.rs", 28, "Layout", "vertical", "let [header, _, body] = Layout::vertical([");
  ("src/bottom_pane/warnings_view_render.rs", 29, "Constraint", "Length", "Constraint::Length(1),");
  ("src/bottom_pane/warnings_view_render.rs", 30, "Constraint", "Length", "Constraint::Length(u16::from(content.height > 2)),");
  ("src/bottom_pane/warnings_view_render.rs", 31, "Constraint", "Min", "Constraint::Min(0),");
  ("src/bottom_pane/warnings_view_render.rs", 45, "Line", "from", "Line::from(title.bold()).render(header, buf);");
  ("src/bottom_pane/warnings_view_tests.rs", 35, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/bottom_pane/warnings_view_tests.rs", 218, "Rect", "new", "let area = Rect::new(0, 0, 32, 9);");
  ("src/bottom_pane/warnings_view_tests.rs", 236, "Rect", "new", "let area = Rect::new(0, 0, 32, 5);");
  ("src/chatwidget/clipboard.rs", 188, "Line", "from", "Ok(status) => Line::from(status.message(\"selection\").dim()),");
  ("src/chatwidget/clipboard.rs", 189, "Line", "from", "Err(error) => Line::from(format!(\"Copy failed: {error}\").red()),");
  ("src/chatwidget/connectors.rs", 271, "Paragraph", "new", "let header = Paragraph::new(vec![");
  ("src/chatwidget/connectors.rs", 272, "Line", "from", "Line::from(\"Apps\".bold()),");
  ("src/chatwidget/connectors.rs", 273, "Line", "from", "Line::from(\"Use $ to insert an installed app into your prompt.\".dim()),");
  ("src/chatwidget/connectors.rs", 274, "Line", "from", "Line::from(format!(\"Installed {installed} of {total} available apps.\").dim()),");
  ("src/chatwidget/goal_menu.rs", 87, "Line", "from", "Line::from(\"Goal\".bold()),");
  ("src/chatwidget/goal_menu.rs", 88, "Line", "from", "Line::from(vec![");
  ("src/chatwidget/goal_menu.rs", 92, "Line", "from", "Line::from(vec![\"Objective: \".dim(), goal.objective.clone().into()]),");
  ("src/chatwidget/goal_menu.rs", 93, "Line", "from", "Line::from(vec![");
  ("src/chatwidget/goal_menu.rs", 97, "Line", "from", "Line::from(vec![");
  ("src/chatwidget/goal_menu.rs", 103, "Line", "from", "lines.push(Line::from(vec![");
  ("src/chatwidget/goal_menu.rs", 117, "Line", "default", "lines.push(Line::default());");
  ("src/chatwidget/goal_menu.rs", 118, "Line", "from", "lines.push(Line::from(command_hint.dim()));");
  ("src/chatwidget/interaction.rs", 573, "Line", "default", ".show_footer_flash(Line::default(), Duration::ZERO);");
  ("src/chatwidget/misalignment_policy.rs", 169, "Paragraph", "new", "Paragraph::new(vec![");
  ("src/chatwidget/misalignment_policy.rs", 170, "Line", "from", "Line::from(if review.is_some() { \"Chat paused as a precaution\" } else { MISALIGNMENT_POLICY_TITLE }).bold(),");
  ("src/chatwidget/misalignment_policy.rs", 171, "Line", "from", "Line::from(if review.is_some() {");
  ("src/chatwidget/model_popups.rs", 63, "Line", "from", "let mut header = vec![Line::from(title.bold())];");
  ("src/chatwidget/model_popups.rs", 65, "Line", "from", "header.push(Line::from(subtitle.dim()));");
  ("src/chatwidget/model_popups.rs", 91, "Paragraph", "new", "Box::new(Paragraph::new(header).wrap(Wrap { trim: false }))");
  ("src/chatwidget/model_popups.rs", 99, "Line", "from", "return Some(Line::from(warning.red()));");
  ("src/chatwidget/model_popups.rs", 695, "Line", "from", "let header = self.model_picker_header(vec![Line::from(");
  ("src/chatwidget/model_popups.rs", 755, "Line", "from", "Line::from(\"Advanced Reasoning\".bold()),");
  ("src/chatwidget/model_popups.rs", 756, "Line", "from", "Line::from(\"⚠ Consumes usage limits faster\".cyan()),");
  ("src/chatwidget/permission_popups.rs", 234, "Paragraph", "new", "Paragraph::new(vec![");
  ("src/chatwidget/permission_popups.rs", 235, "Line", "from", "Line::from(\"Auto-review Denials\".bold()),");
  ("src/chatwidget/permission_popups.rs", 236, "Line", "from", "Line::from(\"Select a denied action to approve.\".dim()),");
  ("src/chatwidget/permission_popups.rs", 439, "Line", "from", "let title_line = Line::from(\"Enable full access?\").bold();");
  ("src/chatwidget/permission_popups.rs", 447, "Line", "default", "Line::default(),");
  ("src/chatwidget/permission_popups.rs", 448, "Line", "from", "Line::from(");
  ("src/chatwidget/permission_popups.rs", 451, "Line", "default", "Line::default(),");
  ("src/chatwidget/permission_popups.rs", 452, "Line", "from", "Line::from(vec![");
  ("src/chatwidget/permission_popups.rs", 459, "Line", "from", "vec![Line::from(vec![");
  ("src/chatwidget/permission_popups.rs", 466, "Paragraph", "new", "let header = Paragraph::new(");
  ("src/chatwidget/pets_tests.rs", 87, "Rect", "new", "let area = ratatui::layout::Rect::new(");
  ("src/chatwidget/plugin_catalog.rs", 293, "Line", "from", "lines.push(Line::from(\"Plugins\".bold()));");
  ("src/chatwidget/plugin_catalog.rs", 300, "Line", "from", "lines.push(Line::from(self.loading_text.as_str().dim()));");
  ("src/chatwidget/plugin_catalog.rs", 304, "Line", "from", "lines.push(Line::from(shimmer_text(");
  ("src/chatwidget/plugin_catalog.rs", 309, "Line", "from", "lines.push(Line::from(self.loading_text.as_str().dim()));");
  ("src/chatwidget/plugin_catalog.rs", 313, "Line", "from", "lines.push(Line::from(note.as_str().dim()));");
  ("src/chatwidget/plugin_catalog.rs", 316, "Paragraph", "new", "Paragraph::new(lines).render(area, buf);");
  ("src/chatwidget/plugin_catalog.rs", 330, "Paragraph", "new", "Paragraph::new(self.line.clone())");
  ("src/chatwidget/plugin_catalog.rs", 337, "Paragraph", "new", "Paragraph::new(self.line.clone())");
  ("src/chatwidget/plugin_catalog.rs", 392, "Paragraph", "new", "let header = Paragraph::new(vec![");
  ("src/chatwidget/plugin_catalog.rs", 393, "Line", "from", "Line::from(\"Plugins\".bold()),");
  ("src/chatwidget/plugin_catalog.rs", 394, "Line", "from", "Line::from(format!(\"Remove {marketplace_display_name} marketplace?\").dim()),");
  ("src/chatwidget/plugin_catalog.rs", 395, "Line", "from", "Line::from(\"This removes the configured marketplace from Codex.\".dim()),");
  ("src/chatwidget/plugin_catalog.rs", 408, "Line", "from", "footer_hint: Some(Line::from(vec![");
  ("src/chatwidget/plugin_catalog.rs", 993, "Paragraph", "new", "ratatui::widgets::Paragraph::new(Line::from(\"Plugins\".bold()))");
  ("src/chatwidget/plugin_catalog.rs", 993, "Line", "from", "ratatui::widgets::Paragraph::new(Line::from(\"Plugins\".bold()))");
  ("src/chatwidget/plugin_catalog.rs", 997, "Paragraph", "new", "ratatui::widgets::Paragraph::new(Line::from(");
  ("src/chatwidget/plugin_catalog.rs", 997, "Line", "from", "ratatui::widgets::Paragraph::new(Line::from(");
  ("src/chatwidget/plugin_catalog.rs", 1004, "Line", "from", "line: Line::from(vec![");
  ("src/chatwidget/plugin_catalog.rs", 1021, "Line", "from", ".map(|line| Line::from(line.to_string()))");
  ("src/chatwidget/plugin_catalog.rs", 1025, "Paragraph", "new", "ratatui::widgets::Paragraph::new(description.dim())");
  ("src/chatwidget/plugin_catalog.rs", 1325, "Line", "from", "Line::from(hints.join(\" · \"))");
  ("src/chatwidget/plugin_catalog.rs", 1330, "Line", "from", "Line::from(\"esc close\")");
  ("src/chatwidget/plugin_catalog.rs", 1335, "Paragraph", "new", "Paragraph::new(vec![");
  ("src/chatwidget/plugin_catalog.rs", 1336, "Line", "from", "Line::from(\"Plugins\".bold()),");
  ("src/chatwidget/plugin_catalog.rs", 1337, "Line", "from", "Line::from(subtitle.dim()),");
  ("src/chatwidget/plugin_catalog.rs", 1338, "Line", "from", "Line::from(count_line.dim()),");
  ("src/chatwidget/plugins.rs", 945, "Paragraph", "new", "ratatui::widgets::Paragraph::new(Line::from(\"Plugins\".bold()))");
  ("src/chatwidget/plugins.rs", 945, "Line", "from", "ratatui::widgets::Paragraph::new(Line::from(\"Plugins\".bold()))");
  ("src/chatwidget/plugins.rs", 949, "Paragraph", "new", "ratatui::widgets::Paragraph::new(Line::from(");
  ("src/chatwidget/plugins.rs", 949, "Line", "from", "ratatui::widgets::Paragraph::new(Line::from(");
  ("src/chatwidget/plugins.rs", 955, "Paragraph", "new", "ratatui::widgets::Paragraph::new(Line::from(");
  ("src/chatwidget/plugins.rs", 955, "Line", "from", "ratatui::widgets::Paragraph::new(Line::from(");
  ("src/chatwidget/plugins.rs", 961, "Paragraph", "new", "ratatui::widgets::Paragraph::new(Line::from(status_label.dim()))");
  ("src/chatwidget/plugins.rs", 961, "Line", "from", "ratatui::widgets::Paragraph::new(Line::from(status_label.dim()))");
  ("src/chatwidget/quick_dials.rs", 18, "Paragraph", "new", "&Paragraph::new(word_wrap_lines(&self.0, usize::from(area.width))),");
  ("src/chatwidget/quick_dials.rs", 485, "Line", "from", "std::iter::once(Line::from(format!(\"{action} preset {slot}?\").bold()))");
  ("src/chatwidget/quick_dials.rs", 489, "Line", "from", ".map(|line| Line::from(line.to_string().dim())),");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 37, "Rect", "new", "let area = Rect::new(");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 584, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, /*width*/ 47, height);");
  ("src/chatwidget/realtime_split_flap_tests.rs", 16, "Line", "from", "vec![Line::from(vec![Span::raw(\"› \"), Span::raw(self.0.clone())])]");
  ("src/chatwidget/realtime_split_flap_tests.rs", 20, "Line", "from", "vec![Line::from(self.0.clone())]");
  ("src/chatwidget/realtime_split_flap_tests.rs", 99, "Rect", "new", "let area = Rect::new(");
  ("src/chatwidget/realtime_split_flap_tests.rs", 103, "Paragraph", "new", "Paragraph::new(visible_lines(lines)).render(area, &mut buffer);");
  ("src/chatwidget/rendering.rs", 28, "Line", "from", "Line::from(environment.clone()),");
  ("src/chatwidget/rendering.rs", 50, "Rect", "new", "let card = Rect::new(area.x, area.y, area.width, card_height.min(area.height));");
  ("src/chatwidget/rendering.rs", 52, "Block", "default", "Block::default().style(crate::style::user_message_style()),");
  ("src/chatwidget/rendering.rs", 59, "Paragraph", "new", "Renderable::render(&Paragraph::new(card_lines), content, buf);");
  ("src/chatwidget/rendering.rs", 62, "Rect", "new", "let footer = Rect::new(");
  ("src/chatwidget/rendering.rs", 69, "Paragraph", "new", "&Paragraph::new(self.footer_lines(footer.width)),");
  ("src/chatwidget/rendering.rs", 97, "Line", "from", "&[Line::from(vec![\"🔒  \".into(), title.bold()])],");
  ("src/chatwidget/rendering.rs", 101, "Line", "from", "vec![Line::from(self.widget.provider_error_message(error).dim())];");
  ("src/chatwidget/rendering.rs", 108, "Line", "from", "description.push(Line::from(");
  ("src/chatwidget/rendering.rs", 148, "Line", "from", "&[Line::from(reason.message().dim())],");
  ("src/chatwidget/rendering.rs", 217, "Line", "from", "&[Line::from(spans).style(crate::style::footer_hint_label_style())],");
  ("src/chatwidget/rendering.rs", 413, "Paragraph", "new", "RenderableItem::Owned(Box::new(Paragraph::new(Line::from(vec![");
  ("src/chatwidget/rendering.rs", 413, "Line", "from", "RenderableItem::Owned(Box::new(Paragraph::new(Line::from(vec![");
  ("src/chatwidget/rendering.rs", 441, "Paragraph", "new", "Paragraph::new(\"Forking conversation…\".dim()).inset(Insets::tlbr(");
  ("src/chatwidget/rendering.rs", 518, "Line", "from", "RenderableItem::Owned(Box::new(NewBackendControl(Line::from(spans), environment)))");
  ("src/chatwidget/rendering.rs", 688, "Rect", "new", "Rect::new(");
  ("src/chatwidget/rendering_tests.rs", 21, "Line", "from", ".map(|row| Line::from(format!(\"frame {frame} row {row}\")))");
  ("src/chatwidget/rendering_tests.rs", 60, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/chatwidget/rendering_tests.rs", 82, "Rect", "new", "let area = Rect::new(");
  ("src/chatwidget/rendering_tests.rs", 323, "Rect", "new", "let area = Rect::new(");
  ("src/chatwidget/rendering_tests.rs", 364, "Rect", "new", "terminal.set_viewport_area(Rect::new(");
  ("src/chatwidget/safety_buffering.rs", 20, "Paragraph", "new", "&Paragraph::new(word_wrap_lines(&self.0, usize::from(area.width))),");
  ("src/chatwidget/safety_buffering.rs", 203, "Line", "from", "let mut header = vec![Line::from(SAFETY_BUFFERING_HEADER).bold()];");
  ("src/chatwidget/safety_buffering.rs", 205, "Line", "from", "header.push(Line::from(SAFETY_BUFFERING_MESSAGE_WITH_RETRY).dim());");
  ("src/chatwidget/safety_buffering.rs", 245, "Line", "from", "footer_note: Some(Line::from(SAFETY_BUFFERING_FOOTER).dim()),");
  ("src/chatwidget/safety_buffering.rs", 246, "Line", "default", "footer_hint: Some(Line::default()),");
  ("src/chatwidget/safety_buffering.rs", 280, "Line", "default", "Line::default(),");
  ("src/chatwidget/safety_buffering.rs", 282, "Line", "default", "Line::default(),");
  ("src/chatwidget/safety_buffering.rs", 285, "Line", "default", "footer_hint: Some(Line::default()),");
  ("src/chatwidget/status_view.rs", 209, "Line", "from", "let title = Line::from(vec![\">_ \".fg(accent_color()), \"Session status\".bold()]);");
  ("src/chatwidget/status_view.rs", 212, "Line", "from", "let info = message.unwrap_or_else(|| Line::from(format!(\"v{CODEX_CLI_VERSION}\").dim()));");
  ("src/chatwidget/status_view.rs", 356, "Rect", "new", "let row = Rect::new(inner.x, y, inner.width, 1);");
  ("src/chatwidget/status_view.rs", 365, "Rect", "new", "Rect::new(inner.right(), body_y, gutter_width, height)");
  ("src/chatwidget/status_view.rs", 367, "Rect", "new", "Rect::new(inner.right(), inner.y, gutter_width, inner.height)");
  ("src/chatwidget/status_view.rs", 387, "Rect", "new", "let footer = Rect::new(inner.x, inner.bottom() - 1, inner.width, 1);");
  ("src/chatwidget/statusline_reader_tests.rs", 68, "Rect", "new", "let area = Rect::new(");
  ("src/chatwidget/tests/approval_requests.rs", 37, "Rect", "new", "let area = Rect::new(0, 0, 80, chat.desired_height(/*width*/ 80));");
  ("src/chatwidget/tests/approval_requests.rs", 131, "Rect", "new", "let area = Rect::new(0, 0, 80, chat.desired_height(/*width*/ 80));");
  ("src/chatwidget/tests/approval_requests.rs", 470, "Rect", "new", "let area = Rect::new(0, 0, 80, chat.desired_height(/*width*/ 80));");
  ("src/chatwidget/tests/completion_styling_tests.rs", 276, "Line", "from", ".map(|line| Line::from(line.to_owned()))");
  ("src/chatwidget/tests/config_errors_tests.rs", 15, "Rect", "new", "term.set_viewport_area(ratatui::layout::Rect::new(0, 0, width, height));");
  ("src/chatwidget/tests/dynamic_activity_tests.rs", 162, "Rect", "new", "let area = Rect::new(");
  ("src/chatwidget/tests/dynamic_activity_tests.rs", 169, "Paragraph", "new", "Paragraph::new(lines).render(area, &mut buffer);");
  ("src/chatwidget/tests/exec_flow.rs", 981, "Line", "from", ".map(|line| Line::from(line.to_owned()))");
  ("src/chatwidget/tests/exec_flow.rs", 1484, "Rect", "new", "let viewport = Rect::new(0, 0, width, height);");
  ("src/chatwidget/tests/exec_flow.rs", 2051, "Rect", "new", "let area = Rect::new(0, 0, 80, 12);");
  ("src/chatwidget/tests/exec_flow.rs", 2112, "Rect", "new", "let area = Rect::new(0, 0, 80, chat.desired_height(/*width*/ 80));");
  ("src/chatwidget/tests/guardian.rs", 305, "Rect", "new", "let viewport = Rect::new(0, vt_height - ui_height - 1, width, ui_height);");
  ("src/chatwidget/tests/guardian.rs", 364, "Rect", "new", "let viewport = Rect::new(0, vt_height - ui_height - 1, width, ui_height);");
  ("src/chatwidget/tests/guardian.rs", 450, "Rect", "new", "let viewport = Rect::new(0, vt_height - ui_height - 1, width, ui_height);");
  ("src/chatwidget/tests/guardian.rs", 521, "Rect", "new", "let viewport = Rect::new(0, vt_height - ui_height - 1, width, ui_height);");
  ("src/chatwidget/tests/guardian.rs", 640, "Rect", "new", "let viewport = Rect::new(0, vt_height - ui_height - 1, width, ui_height);");
  ("src/chatwidget/tests/guardian.rs", 721, "Rect", "new", "let viewport = Rect::new(0, vt_height - ui_height - 1, width, ui_height);");
  ("src/chatwidget/tests/helpers.rs", 1391, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/chatwidget/tests/helpers.rs", 1416, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/chatwidget/tests/history_replay.rs", 1625, "Line", "from", "Some(&Line::from(vec![");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 175, "Rect", "new", "let area = Rect::new(0, 0, 80, chat.bottom_pane.desired_height(/*width*/ 80));");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 235, "Rect", "new", "let area = Rect::new(0, 0, 80, chat.bottom_pane.desired_height(/*width*/ 80));");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 243, "Rect", "new", "let area = Rect::new(0, 0, 80, chat.bottom_pane.desired_height(/*width*/ 80));");
  ("src/chatwidget/tests/mcp_startup.rs", 371, "Rect", "new", "let area = Rect::new(");
  ("src/chatwidget/tests/mcp_startup.rs", 629, "Rect", "new", "let viewport = Rect::new(0, vt_height - ui_height - 1, width, ui_height);");
  ("src/chatwidget/tests/permission_picker_tests.rs", 27, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, /*width*/ 40, height);");
  ("src/chatwidget/tests/permissions.rs", 1099, "Rect", "new", "let area = Rect::new(0, 0, 40, 24);");
  ("src/chatwidget/tests/popups_and_settings.rs", 858, "Rect", "new", "let area = Rect::new(");
  ("src/chatwidget/tests/popups_and_settings.rs", 994, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 12);");
  ("src/chatwidget/tests/program_status.rs", 15, "Rect", "new", "let area = ratatui::layout::Rect::new(");
  ("src/chatwidget/tests/review_mode.rs", 1250, "Rect", "new", "let area = ratatui::layout::Rect::new(0, 0, width, height);");
  ("src/chatwidget/tests/review_mode.rs", 1658, "Rect", "new", "term.set_viewport_area(Rect::new(0, height - desired_height, width, desired_height));");
  ("src/chatwidget/tests/slash_commands.rs", 4720, "Rect", "new", "term.set_viewport_area(Rect::new(0, height - desired_height, width, desired_height));");
  ("src/chatwidget/tests/status_and_layout.rs", 23, "Line", "from", "vec![Line::from(\"Agent answer arriving\").into()],");
  ("src/chatwidget/tests/status_and_layout.rs", 2897, "Rect", "new", "let viewport = Rect::new(0, vt_height - ui_height - 1, width, ui_height);");
  ("src/chatwidget/tests/status_and_layout.rs", 3216, "Line", "from", "line: Line::from(\"  └ Tip: Try /help.\").into(),");
  ("src/chatwidget/tests/status_and_layout.rs", 3412, "Rect", "new", "let area = Rect::new(");
  ("src/chatwidget/tests/status_and_layout.rs", 3448, "Rect", "new", "let terminal_area = Rect::new(");
  ("src/chatwidget/tests/status_and_layout.rs", 3516, "Rect", "new", "terminal.set_viewport_area(Rect::new(");
  ("src/chatwidget/tests/status_and_layout.rs", 3625, "Rect", "new", "let area = ratatui::layout::Rect::new(0, 0, 80, 7);");
  ("src/chatwidget/tests/status_and_layout.rs", 3705, "Rect", "new", "let screen = Rect::new(");
  ("src/chatwidget/tests/status_and_layout.rs", 3708, "Rect", "new", "let short = Rect::new(");
  ("src/chatwidget/tests/status_and_layout.rs", 3812, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/chatwidget/tests/status_and_layout.rs", 3828, "Rect", "new", "let compact = Rect::new(");
  ("src/chatwidget/tests/status_and_layout.rs", 6929, "Rect", "new", "let viewport = Rect::new(0, vt_height - ui_height - 1, width, ui_height);");
  ("src/chatwidget/tests/status_and_layout.rs", 6965, "Rect", "new", "term.set_viewport_area(Rect::new(0, height - 1, width, 1));");
  ("src/chatwidget/tests/status_and_layout.rs", 7046, "Rect", "new", "term.set_viewport_area(Rect::new(0, height - desired_height, width, desired_height));");
  ("src/chatwidget/tests/usage.rs", 1027, "Line", "from", "chat.transcript.active_cell = Some(Box::new(PlainHistoryCell::new(vec![Line::from(");
  ("src/chatwidget/transcript_export.rs", 76, "Paragraph", "new", "Paragraph::new(vec![");
  ("src/chatwidget/transcript_export.rs", 77, "Line", "from", "Line::from(\"Export conversation\".bold()),");
  ("src/chatwidget/transcript_export.rs", 78, "Line", "from", "Line::from(description.dim()),");
  ("src/chatwidget/usage.rs", 629, "Line", "from", "Line::from(spans)");
  ("src/chatwidget/usage_notice.rs", 109, "Line", "from", "let compact = Line::from(format!(\"⚠ {label} {remaining} left\"));");
  ("src/chatwidget/usage_notice.rs", 117, "Line", "from", "Line::from(format!(\"{summary}{reset}{hint}\")),");
  ("src/chatwidget/usage_notice.rs", 118, "Line", "from", "Line::from(format!(\"{summary}{hint}\")),");
  ("src/chatwidget/usage_notice.rs", 119, "Line", "from", "Line::from(summary),");
  ("src/chatwidget/usage_notice_tests.rs", 97, "Line", "from", "Line::from(format!(\"⚠ 5h limit: 8% left{expected} · /status\"))");
  ("src/chatwidget/usage_notice_tests.rs", 126, "Line", "from", "Line::from(format!(\"⚠ 5h limit: {remaining} left · /status\")).style(if bold {");
  ("src/chatwidget.rs", 1197, "Line", "from", "Line::from(vec![");
  ("src/config_panel/config_panel_tests.rs", 49, "Rect", "new", "let area = Rect::new(");
  ]

let count_kind kind =
  List.fold_left
    (fun acc (_, _, k, _, _) -> if k = kind then acc + 1 else acc)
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
   Codex_slash_dispatch_surface against
   chatwidget/slash_dispatch.rs lines 838, 949,
   1030/1058 and 1418-1420, plus chatwidget.rs lines
   185-188 (normalize_thread_name): every args/name
   trim there is Rust str::trim (Unicode White_Space).
   The replica used OCaml String.trim (ASCII whitespace
   only) at all six sites -- prepared-args emptiness
   and trimmed value, /mcp login name emptiness and
   value, /rename name, live dispatch emptiness, and
   queued trimmed_rest -- so an NBSP/ideographic-space
   -only /model argument was dispatched as a model
   name instead of falling through to the bare picker,
   Unicode padding survived in model/rename/mcp-login
   values, and an NBSP-only mcp login name started a
   login instead of the usage error.  Now all six use
   Codex_markdown_table_render.trim_whitespace.
   Negative probes pin empty-args fallthrough, padded
   model/rename values and the mcp login gate.
   Working spinner, approval overlay and bottom-pane
   semantics untouched. *)
let slash_dispatch_unicode_trim_pin =
  let module D = Codex_slash_dispatch_surface in
  let nbsp = "\xc2\xa0" in
  let ideo = "\xe3\x80\x80" in
  let fresh_state () : D.dispatch_state =
    { D.active_side_conversation = false;
      thread_id = Some "thread-1"; is_task_running = false;
      turn_running_or_admitted = false;
      agent_turn_running = false; is_review_mode = false;
      read_only_history = false; ephemeral = false;
      has_pending_submission = false;
      pending_image_submission = false;
      blocks_direct_input = false; persistent_turn = false;
      user_turn_pending_or_running = false;
      composer_local_images = []; remote_image_urls = [];
      has_queued_follow_up = false;
      mcp_startup_pending = false;
      user_turn_pending_start = false;
      suppress_queue_autosend = false; composer_text = "";
      composer_vim_enabled = false; pets_enabled = true;
      daybreak_feature_enabled = false;
      daybreak_enabled = false;
      goals_feature_enabled = true;
      plugins_feature_enabled = false;
      persistent_mode_available = false;
      session_configured = true;
      permission_popup_pending = false;
      wait_for_picker = false; recovered_queue = false;
      modal_or_popup_active = false;
      active_view_is_status = false;
      usage_command_available = true;
      member_usage_hidden = false;
      requires_openai_auth = false;
      quota_source_is_account = false; effects = [] }
  in
  let host : D.dispatch_host =
    { D.selected_model = "gpt"; model_requires_daybreak = false;
      daybreak_account_eligible = false;
      daybreak_availability = None;
      collaboration_modes_enabled = true;
      plan_mask_available = true; session_cwd = "/tmp";
      rollout_path = None; rate_limit_source_present = false;
      thread_params_cloud = false; init_prompt = "init";
      goal_usage = "Usage: /goal";
      parent_owned_input_message = "";
      compaction_header = ""; compaction_details = "" }
  in
  let prepared args : D.prepared_slash_command_args =
    { D.prepared_args = args; prepared_text_elements = [];
      prepared_pending_pastes = []; prepared_local_images = [];
      prepared_remote_image_urls = [];
      prepared_mention_bindings = [];
      prepared_source = D.Source_live }
  in
  let run name args =
    let state = fresh_state () in
    D.dispatch_prepared_command_with_args state host
      (D.command name) (prepared args);
    state.D.effects
  in
  let empty_model = run "model" (nbsp ^ ideo) in
  List.mem "open_model_popup" empty_model
  && not
       (List.exists
          (fun e ->
            String.length e >= 26
            && String.sub e 0 26 = "handle_model_command_args:")
          empty_model)
  && List.mem "handle_model_command_args:gpt"
       (run "model" (nbsp ^ "gpt" ^ ideo))
  && List.mem "set_thread_name:hi"
       (run "rename" (ideo ^ "hi" ^ nbsp))
  && List.mem "start_mcp_login:srv:thread-1"
       (run "mcp" ("login " ^ nbsp ^ "srv" ^ ideo))
  && List.mem
       "error:Usage: /mcp [verbose | login <name> \
        [--environment <id>]]"
       (run "mcp" ("login " ^ nbsp ^ ideo))

let widget_layout_feedback_view_config_panel_pin =
  List.length embodied_entries = 700
  && count_kind "Rect" = 295
  && count_kind "Line" = 293
  && count_kind "Paragraph" = 63
  && count_kind "Constraint" = 29
  && count_kind "Layout" = 14
  && count_kind "Block" = 6
  && count_kind "Alignment" = 0
  && List.length distinct_files = 104
  && count_head "Rect" "new" = 294
  && count_head "Line" "from" = 262
  && count_head "Paragraph" "new" = 63
  && (match embodied_entries with
      | (path, line, kind, head, _) :: _ ->
          path = "src/bottom_pane/feedback_view.rs"
          && line = 255 && kind = "Line" && head = "from"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, kind, head, _ ->
          path = "src/config_panel/config_panel_tests.rs"
          && line = 49 && kind = "Rect" && head = "new"
      | exception _ -> false)
  && slash_dispatch_unicode_trim_pin
