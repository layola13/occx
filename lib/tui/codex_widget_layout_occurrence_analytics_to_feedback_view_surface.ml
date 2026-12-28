(* Widget-layout occurrence semantics surface: first
   embodied chunk of a new census opened round
   seventy-six (new caliber, own sequence; not residual
   of the closed inline-test, attribute, key-code,
   AppEvent or render-style occurrence sequences, and
   not spliced onto their curves).  This is the surface
   the render-style census explicitly excluded:
   widget construction / layout heads.  Census
   definition: every textual occurrence matching regex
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
   (.wrap/.alignment/.constraints/.split and friends
   without a named head), and widget values built
   without a named Line/Paragraph/Layout/Constraint/
   Rect/Block/Alignment head; textual matches inside
   comments or strings, and same-named local types
   (e.g. diff Line::Insert, Layout::text), count as
   occurrences because the caliber is textual, like
   the AppEvent and render-style censuses.
   This chunk embodies occurrences 1..700
   (src/analytics/activity_chart.rs:96 Line::default ..
   src/bottom_pane/feedback_view.rs:254 Line::from;
   Line 327, Rect 290, Paragraph 39, Constraint 29,
   Layout 11, Block 4, Alignment 0; most frequent
   Rect::new 270, Line::from 268, Line::default 56)
   across 139 files, each entry carrying source, line,
   kind, head and trimmed source line.  Embodied 700,
   residual 2,298 of 2,998; next occurrence
   src/bottom_pane/feedback_view.rs:255 Line::from.
   No cross-track sums; this ledger counts widget/
   layout branch occurrences only and says nothing
   about correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/analytics/activity_chart.rs", 96, "Line", "default", "lines.push(Line::default());");
  ("src/analytics/chart.rs", 182, "Line", "default", "lines.push(Line::default());");
  ("src/analytics/chart.rs", 274, "Line", "from", "Line::from(vec![");
  ("src/analytics/chart.rs", 282, "Line", "from", "remainder.map(|(label, value)| (Line::from(vec![\"… \".dim(), label.dim()]), value)),");
  ("src/analytics/chart.rs", 331, "Line", "default", "lines.resize(table_end, Line::default());");
  ("src/analytics/chat_panel.rs", 54, "Line", "default", "lines.push(Line::default());");
  ("src/analytics/chat_panel.rs", 213, "Line", "from", "let label = Line::from(format!(\"  {model}\").bold());");
  ("src/analytics/chat_panel.rs", 257, "Line", "default", "row.push(Line::default());");
  ("src/analytics/chat_panel.rs", 316, "Line", "default", "lines.push(Line::default());");
  ("src/analytics/chrome.rs", 175, "Line", "from", ".map(|line| Line::from(line.into_owned()))");
  ("src/analytics/controls.rs", 144, "Line", "from", "Line::from(vec![");
  ("src/analytics/controls.rs", 166, "Line", "from", "Line::from(vec![");
  ("src/analytics/controls.rs", 178, "Line", "from", "Line::from(vec![");
  ("src/analytics/controls.rs", 191, "Line", "from", "Line::from(vec![");
  ("src/analytics/controls.rs", 209, "Line", "default", "let mut plan_window = Line::default();");
  ("src/analytics/controls.rs", 229, "Line", "from", "let mut dashboard = Line::from(\"Dashboard\".bold());");
  ("src/analytics/controls.rs", 246, "Rect", "new", "Rect::new(");
  ("src/analytics/controls.rs", 261, "Rect", "new", "let hit = Rect::new(");
  ("src/analytics/controls.rs", 288, "Rect", "new", "Rect::new(area.x, area.bottom() - 1, area.width, /*height*/ 1),");
  ("src/analytics/dashboard.rs", 106, "Line", "default", "content.push(Line::default());");
  ("src/analytics/dashboard.rs", 130, "Line", "default", "content.push(Line::default());");
  ("src/analytics/dashboard.rs", 154, "Line", "default", "content.resize(inner_height, Line::default());");
  ("src/analytics/dashboard.rs", 157, "Line", "from", "Line::from(vec![");
  ("src/analytics/dashboard.rs", 185, "Line", "from", "let mut card = vec![Line::from(top), blank.clone()];");
  ("src/analytics/dashboard.rs", 193, "Line", "from", "Line::from(padded)");
  ("src/analytics/dashboard.rs", 216, "Line", "default", "lines.push(Line::default());");
  ("src/analytics/hints.rs", 92, "Line", "default", "let mut line = Line::default();");
  ("src/analytics/hints.rs", 98, "Line", "from", "let mut part = Line::from(separator.dim());");
  ("src/analytics/plan_panel.rs", 88, "Line", "default", "let mut lines = vec![heading.bold().into(), Line::default()];");
  ("src/analytics/plan_panel.rs", 205, "Line", "default", "lines.push(Line::default());");
  ("src/analytics/plot/annotations.rs", 146, "Line", "from", "&Line::from(label.set_style(style)),");
  ("src/analytics/plot/annotations.rs", 208, "Line", "from", "&Line::from(label),");
  ("src/analytics/plot/painting.rs", 126, "Line", "from", "&Line::from(label.set_style(secondary_style())),");
  ("src/analytics/plot.rs", 115, "Layout", "new", "let layout = Layout::new(days.len(), cursor, width, height, label_width, bands);");
  ("src/analytics/plot.rs", 125, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(");
  ("src/analytics/plot.rs", 140, "Line", "from", "Line::from(");
  ("src/analytics/render.rs", 26, "Line", "from", "Line::from(spans)");
  ("src/analytics/render.rs", 38, "Line", "default", "let mut line = columns(left, Line::default(), column_width + 4);");
  ("src/analytics/render.rs", 95, "Layout", "vertical", "let [title, tabs, rule, controls, body, hints] = Layout::vertical([");
  ("src/analytics/render.rs", 96, "Constraint", "Length", "Constraint::Length(1),");
  ("src/analytics/render.rs", 97, "Constraint", "Length", "Constraint::Length(1),");
  ("src/analytics/render.rs", 98, "Constraint", "Length", "Constraint::Length(1),");
  ("src/analytics/render.rs", 99, "Constraint", "Length", "Constraint::Length(if width >= 100 { 2 } else { 3 }),");
  ("src/analytics/render.rs", 100, "Constraint", "Min", "Constraint::Min(1),");
  ("src/analytics/render.rs", 101, "Constraint", "Length", "Constraint::Length(2),");
  ("src/analytics/render.rs", 109, "Line", "from", "let heading = Line::from(vec![");
  ("src/analytics/render.rs", 151, "Line", "from", "Line::from(\"─\".repeat(width)).dim().render(rule, buf);");
  ("src/analytics/render.rs", 164, "Line", "from", ".map(|line| Line::from(line.into_owned()))");
  ("src/analytics/render.rs", 186, "Line", "default", ".splice(0..0, std::iter::repeat_n(Line::default(), padding));");
  ("src/analytics/render.rs", 220, "Paragraph", "new", "Paragraph::new(lines)");
  ("src/analytics/render.rs", 226, "Paragraph", "new", "Paragraph::new(self.footer_lines(width, scrollable))");
  ("src/analytics/styles_tests.rs", 54, "Rect", "new", "let area = Rect::new(");
  ("src/analytics/styles_tests.rs", 160, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 30);");
  ("src/analytics/summary_panel.rs", 69, "Line", "default", "lines.push(Line::default());");
  ("src/analytics/summary_panel.rs", 122, "Line", "default", "let mut values = Line::default();");
  ("src/analytics/summary_panel.rs", 123, "Line", "default", "let mut labels = Line::default();");
  ("src/analytics/summary_panel.rs", 140, "Line", "default", "lines.extend([values, labels, Line::default()]);");
  ("src/analytics/summary_panel.rs", 145, "Line", "default", "lines.push(Line::default());");
  ("src/analytics/summary_panel.rs", 160, "Line", "default", "lines.push(Line::default());");
  ("src/analytics/summary_panel.rs", 186, "Line", "default", "let mut insights = vec![\"Activity insights\".bold().into(), Line::default()];");
  ("src/analytics/summary_panel.rs", 199, "Line", "default", "Line::default(),");
  ("src/analytics/summary_panel.rs", 256, "Line", "default", "lines.push(Line::default());");
  ("src/analytics/summary_panel.rs", 260, "Line", "default", "lines.push(Line::default());");
  ("src/analytics/task_panel.rs", 243, "Line", "default", "lines.push(Line::default());");
  ("src/analytics/task_panel.rs", 312, "Line", "default", "row.push(Line::default());");
  ("src/analytics/task_panel.rs", 352, "Line", "default", "row.push(Line::default());");
  ("src/analytics/task_panel.rs", 391, "Line", "default", "lines.push(Line::default());");
  ("src/analytics.rs", 130, "Rect", "default", "body_area: ratatui::layout::Rect::default(),");
  ("src/analytics.rs", 131, "Rect", "default", "report_area: ratatui::layout::Rect::default(),");
  ("src/analytics_tests.rs", 83, "Rect", "default", "let empty = ratatui::layout::Rect::default();");
  ("src/app/agent_center/hints.rs", 150, "Line", "default", "let mut lines = vec![\"Task shortcuts\".bold().into(), Line::default()];");
  ("src/app/agent_center/render.rs", 18, "Rect", "new", "Rect::new(");
  ("src/app/agent_center/render.rs", 73, "Layout", "horizontal", "Layout::horizontal([");
  ("src/app/agent_center/render.rs", 74, "Constraint", "Min", "Constraint::Min(46),");
  ("src/app/agent_center/render.rs", 75, "Constraint", "Length", "Constraint::Length(3),");
  ("src/app/agent_center/render.rs", 76, "Constraint", "Length", "Constraint::Length(38),");
  ("src/app/agent_center/render.rs", 80, "Rect", "default", "[body, Rect::default(), Rect::default()]");
  ("src/app/agent_center/render.rs", 80, "Rect", "default", "[body, Rect::default(), Rect::default()]");
  ("src/app/agent_center/render.rs", 106, "Paragraph", "new", "Paragraph::new(lines).scroll((top as u16, 0))");
  ("src/app/agent_center/render.rs", 234, "Rect", "new", "Rect::new(tabs.right() - hint_width, tabs.y, hint_width, tabs.height),");
  ("src/app/agent_center/rows.rs", 22, "Rect", "new", "let updated = Rect::new(");
  ("src/app/agent_center/rows.rs", 28, "Rect", "new", "let status = Rect::new(");
  ("src/app/agent_center/rows.rs", 35, "Rect", "new", "let title = Rect::new(title_x, area.y, status.x - gap - title_x, area.height);");
  ("src/app/agent_center/rows.rs", 233, "Line", "from", "Line::from(sort.label().dim())");
  ("src/app/agent_center/rows.rs", 324, "Line", "from", "line(Line::from(detail).style(style), rect, buf);");
  ("src/app/agent_center/rows.rs", 354, "Line", "from", "let icon = Line::from(vec![marker.into(), \" ◈\".fg(dot.color)]).style(style);");
  ("src/app/agent_center/rows.rs", 357, "Line", "from", "let mut name = Line::from(dot.name.clone()).style(style);");
  ("src/app/agent_center/rows.rs", 364, "Line", "from", "line(Line::from(dot.status).style(style), status, buf);");
  ("src/app/agent_center/rows.rs", 367, "Line", "from", "Line::from(age)");
  ("src/app/agent_center/rows.rs", 406, "Line", "from", "Line::from(format!(\"{marker}   {label}\")).style(style),");
  ("src/app/agent_center/rows.rs", 488, "Line", "from", "Line::from(if selected { \"›\" } else { \" \" }).style(style),");
  ("src/app/agent_center/rows.rs", 493, "Line", "from", "Line::from(dot),");
  ("src/app/agent_center/rows.rs", 494, "Rect", "new", "Rect::new(");
  ("src/app/agent_center/rows.rs", 512, "Rect", "new", "let badge = Rect::new(");
  ("src/app/agent_center/rows.rs", 519, "Line", "from", "line(Line::from(\"  voice\").style(style), badge, buf);");
  ("src/app/agent_center/rows.rs", 536, "Line", "from", "let task_title = Line::from(display_title(&task.thread).to_owned()).style(title_style);");
  ("src/app/agent_center/rows.rs", 545, "Line", "from", "line(Line::from(status).style(style), status_area, buf);");
  ("src/app/agent_center/rows.rs", 547, "Line", "from", "Line::from(task_age(task))");
  ("src/app/agent_center_tests.rs", 27, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/app/agent_center_tests.rs", 189, "Rect", "new", "let area = Rect::new(");
  ("src/app/agent_center_tests.rs", 554, "Rect", "new", "let area = Rect::new(");
  ("src/app/agent_center_tests.rs", 777, "Rect", "new", "let area = Rect::new(");
  ("src/app/agent_center_tests.rs", 1221, "Rect", "new", "view.cursor_pos(Rect::new(");
  ("src/app/agent_center_tests.rs", 1228, "Rect", "new", ".cursor_pos(Rect::new(");
  ("src/app/agent_center_tests.rs", 1272, "Rect", "default", "view.cursor_style(Rect::default()),");
  ("src/app/agent_center_tests.rs", 1292, "Rect", "default", "view.cursor_style(Rect::default()),");
  ("src/app/agent_center_tests.rs", 1597, "Rect", "new", "let area = Rect::new(");
  ("src/app/agent_center_tests.rs", 2080, "Rect", "new", "let middle = app.conversation_area(Rect::new(0, 0, 185, 18));");
  ("src/app/agents_overview_actions.rs", 57, "Paragraph", "new", "&Paragraph::new(word_wrap_lines(&self.0, usize::from(area.width))),");
  ("src/app/agents_overview_details.rs", 217, "Line", "default", "lines.push(Line::default());");
  ("src/app/agents_overview_details.rs", 222, "Line", "default", "lines.extend([Line::default(), \"Needs attention\".red().into()]);");
  ("src/app/agents_overview_details.rs", 250, "Line", "default", "lines.push(Line::default());");
  ("src/app/agents_overview_discovery_tests.rs", 1213, "Rect", "new", "let source_viewport = ratatui::layout::Rect::new(0, 3, 80, 20);");
  ("src/app/agents_overview_errors.rs", 12, "Paragraph", "new", "&Paragraph::new(word_wrap_lines(&self.0, usize::from(area.width))),");
  ("src/app/agents_overview_errors.rs", 41, "Line", "from", "Line::from(title.unwrap_or(\"Unable to complete action\").bold()),");
  ("src/app/agents_overview_errors.rs", 42, "Line", "from", "Line::from(message.clone().dim()),");
  ("src/app/agents_overview_loading.rs", 101, "Line", "from", ".map(|line| Line::from(line.into_owned().bold()))");
  ("src/app/agents_overview_loading.rs", 103, "Paragraph", "new", "frame.render_widget_ref(&Paragraph::new(lines), frame.area());");
  ("src/app/agents_overview_tests.rs", 2162, "Rect", "new", "ratatui::layout::Rect::new(/*x*/ 0, /*y*/ 0, /*width*/ 96, height);");
  ("src/app/agents_overview_tests.rs", 2634, "Line", "from", "Line::from(\"Previous session status\"),");
  ("src/app/agents_overview_tests.rs", 2700, "Line", "from", "crate::history_cell::PlainHistoryCell::new(vec![ratatui::text::Line::from(");
  ("src/app/agents_overview_tests.rs", 3723, "Rect", "new", "ratatui::layout::Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 24);");
  ("src/app/agents_overview_usage_tests.rs", 128, "Line", "default", "Line::default(),");
  ("src/app/agents_overview_view.rs", 726, "Line", "from", "Line::from(vec![");
  ("src/app/agents_overview_view.rs", 733, "Line", "from", "Line::from(vec![");
  ("src/app/agents_overview_view.rs", 744, "Line", "from", "let title = Line::from(Span::styled(");
  ("src/app/agents_overview_view.rs", 749, "Line", "from", "Line::from(\"Task details\".bold()),");
  ("src/app/agents_overview_view.rs", 750, "Line", "default", "Line::default(),");
  ("src/app/agents_overview_view.rs", 752, "Line", "from", "Line::from(vec![dot, \" \".into(), status.into()]),");
  ("src/app/agents_overview_view.rs", 753, "Line", "default", "Line::default(),");
  ("src/app/agents_overview_view.rs", 756, "Line", "default", "Line::default(),");
  ("src/app/agents_overview_view.rs", 757, "Line", "from", "Line::from(\"Project\".dim()),");
  ("src/app/agents_overview_view.rs", 758, "Line", "from", "Line::from(row.thread.cwd.to_string()),");
  ("src/app/agents_overview_view.rs", 767, "Line", "default", "lines.push(Line::default());");
  ("src/app/agents_overview_view.rs", 788, "Line", "default", "lines.extend([Line::default(), Line::from(\"Prompt\".dim())]);");
  ("src/app/agents_overview_view.rs", 788, "Line", "from", "lines.extend([Line::default(), Line::from(\"Prompt\".dim())]);");
  ("src/app/agents_overview_view.rs", 809, "Line", "default", "Line::default(),");
  ("src/app/agents_overview_view.rs", 836, "Paragraph", "new", "Paragraph::new(visible_lines(lines.clone())).render(area, buf);");
  ("src/app/cloud_open.rs", 108, "Line", "from", "self.reader.browsing_footer = Some(Line::from(footer).dim());");
  ("src/app/composer_hints_tests.rs", 192, "Rect", "new", "let area = Rect::new(");
  ("src/app/config_panel_tests.rs", 263, "Rect", "new", "ratatui::layout::Rect::new(");
  ("src/app/conversation_workspace.rs", 69, "Layout", "horizontal", "let [center, _, conversation] = Layout::horizontal([");
  ("src/app/conversation_workspace.rs", 70, "Constraint", "Length", "Constraint::Length((f64::from(width) * fraction).round() as u16),");
  ("src/app/conversation_workspace.rs", 71, "Constraint", "Length", "Constraint::Length(GUTTER_WIDTH),");
  ("src/app/conversation_workspace.rs", 72, "Constraint", "Min", "Constraint::Min(MIN_CHAT_WIDTH),");
  ("src/app/conversation_workspace.rs", 216, "Rect", "new", ".then(|| Rect::new(center.right(), center.y, GUTTER_WIDTH, center.height))");
  ("src/app/daemon_menu.rs", 17, "Paragraph", "new", "&Paragraph::new(word_wrap_lines(&self.0, usize::from(area.width))),");
  ("src/app/daemon_menu.rs", 57, "Line", "from", "let mut header = vec![Line::from(\"Daemon\".bold()), Line::from(status.dim())];");
  ("src/app/daemon_menu.rs", 57, "Line", "from", "let mut header = vec![Line::from(\"Daemon\".bold()), Line::from(status.dim())];");
  ("src/app/daemon_menu.rs", 72, "Line", "from", "header.push(Line::from(error.to_owned().dim()));");
  ("src/app/daemon_menu.rs", 75, "Line", "from", "header.push(Line::from(guidance.dim()));");
  ("src/app/daemon_menu.rs", 150, "Line", "from", "Line::from(\"Restart background server?\".bold()),");
  ("src/app/daemon_menu.rs", 151, "Line", "from", "Line::from(\"Active or queued work in other chats may be interrupted.\"),");
  ("src/app/daemon_menu.rs", 152, "Line", "from", "Line::from(\"Codex will reconnect automatically.\"),");
  ("src/app/daemon_menu.rs", 192, "Line", "from", "let mut header = vec![Line::from(\"Update daemon and exit Codex?\".bold())];");
  ("src/app/daemon_menu.rs", 193, "Line", "from", "header.extend(explanation.lines().map(|line| Line::from(line.to_owned())));");
  ("src/app/daemon_menu_tests.rs", 149, "Rect", "new", "let area = Rect::new(0, 0, 120, 30);");
  ("src/app/dots/automation_tests.rs", 175, "Rect", "new", "let area = ratatui::layout::Rect::new(0, 0, 80, 20);");
  ("src/app/dots/automation_tests.rs", 328, "Rect", "new", "let area = ratatui::layout::Rect::new(0, 0, 80, 20);");
  ("src/app/dots/images_tests.rs", 30, "Rect", "new", "let area = ratatui::layout::Rect::new(0, 0, 80, 80);");
  ("src/app/dots/panel.rs", 49, "Rect", "new", "let room = Rect::new(area.x, area.y, width, available - height);");
  ("src/app/dots/panel.rs", 50, "Rect", "new", "let replies = Rect::new(area.x, room.bottom(), area.width, height);");
  ("src/app/dots/panel.rs", 65, "Rect", "new", "let divider = Rect::new(area.x, replies.top(), width, /*height*/ 1);");
  ("src/app/dots/panel.rs", 69, "Rect", "new", "Rect::new(area.x, divider.bottom(), width, height - 1)");
  ("src/app/dots/panel.rs", 73, "Rect", "new", "Rect::new(area.x, area.y, width, available)");
  ("src/app/dots/panel.rs", 84, "Rect", "new", "let composer = Rect::new(area.x, body.bottom(), area.width, height);");
  ("src/app/dots/reader_tests.rs", 761, "Rect", "new", "let area = Rect::new(0, 0, 64, 10);");
  ("src/app/dots/reader_tests.rs", 818, "Rect", "new", "let narrow = Rect::new(0, 0, 48, 10);");
  ("src/app/dots/reader_tests.rs", 918, "Line", "from", "vec![ratatui::text::Line::from(\"Juniper room\")]");
  ("src/app/dots/reader_tests.rs", 1326, "Rect", "new", "let area = Rect::new(0, 0, 64, 8);");
  ("src/app/dots/reader_tests.rs", 1594, "Rect", "new", "let mut buffer = Buffer::empty(Rect::new(0, 0, 64, 8));");
  ("src/app/dots/reader_tests.rs", 1734, "Rect", "new", "let area = Rect::new(0, 0, 64, 16);");
  ("src/app/dots/reader_tests.rs", 2562, "Rect", "new", "let area = ratatui::layout::Rect::new(0, 0, 80, 10);");
  ("src/app/dots/reader_tests.rs", 3122, "Rect", "new", "let area = Rect::new(0, 0, 60, 2);");
  ("src/app/dots/reply_tests.rs", 566, "Rect", "new", "let area = ratatui::layout::Rect::new(0, 0, 80, 1);");
  ("src/app/dots/reply_tests.rs", 637, "Rect", "new", "let area = Rect::new(0, 0, 80, 10);");
  ("src/app/event_dispatch/legacy.rs", 1633, "Line", "from", "Line::from(vec![\"• \".dim(), \"Sandbox ready\".into()]),");
  ("src/app/event_dispatch/legacy.rs", 1634, "Line", "from", "Line::from(vec![");
  ("src/app/event_dispatch.rs", 891, "Line", "from", "body.lines().map(|line| ratatui::text::Line::from(line.to_owned())).collect(),");
  ("src/app/event_dispatch.rs", 2185, "Line", "from", "lines.push(Line::from(vec![");
  ("src/app/event_dispatch.rs", 2189, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/app/event_dispatch.rs", 2192, "Line", "from", "lines.push(Line::from(vec![\"Reason: \".into(), reason.italic()]));");
  ("src/app/event_dispatch.rs", 2193, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/app/event_dispatch.rs", 2198, "Line", "from", "lines.push(Line::from(vec![");
  ("src/app/event_dispatch.rs", 2204, "Paragraph", "new", "vec![Box::new(Paragraph::new(lines).wrap(Wrap { trim: false }))],");
  ("src/app/event_dispatch.rs", 2211, "Paragraph", "new", "let paragraph = Paragraph::new(vec![");
  ("src/app/event_dispatch.rs", 2212, "Line", "from", "Line::from(vec![\"Server: \".into(), request.server_name.bold()]),");
  ("src/app/event_dispatch.rs", 2213, "Line", "from", "Line::from(\"\"),");
  ("src/app/event_dispatch.rs", 2214, "Line", "from", "Line::from(request.message),");
  ("src/app/history_pagination_tests.rs", 92, "Rect", "new", "let area = Rect::new(");
  ("src/app/link_hover.rs", 434, "Rect", "new", "destination.map(|url| (Rect::new(start, point.y, column - start, /*height*/ 1), url))");
  ("src/app/misalignment_policy.rs", 27, "Line", "from", "lines.push(Line::from(\"Continuation request (quoted)\").bold());");
  ("src/app/misalignment_policy.rs", 29, "Line", "from", "lines.push(Line::from(format!(\"{message:?}\")));");
  ("src/app/misalignment_policy.rs", 30, "Line", "default", "lines.push(Line::default());");
  ("src/app/model_welcome.rs", 446, "Line", "from", "Line::from(parts).left_aligned()");
  ("src/app/model_welcome.rs", 454, "Rect", "new", "let target = Rect::new(row.x, row.y, hint.width() as u16, /*height*/ 1);");
  ("src/app/model_welcome.rs", 461, "Rect", "new", "let action = Rect::new(area.right() - width, area.y, width, /*height*/ 1);");
  ("src/app/model_welcome.rs", 481, "Rect", "new", "|width, y, height| Rect::new(area.x + (area.width - width) / 2, y, width, height);");
  ("src/app/model_welcome_tests.rs", 22, "Rect", "from", "let screen = Rect::from(Size::new(/*width*/ 84, /*height*/ 31));");
  ("src/app/model_welcome_tests.rs", 26, "Rect", "new", "let free = Rect::new(/*x*/ 0, /*y*/ 4, screen.width, /*height*/ 21);");
  ("src/app/model_welcome_tests.rs", 32, "Rect", "new", "let sky = Rect::new(origin.x, origin.y + 3, origin.width, /*height*/ 15);");
  ("src/app/model_welcome_tests.rs", 80, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/app/model_welcome_tests.rs", 438, "Line", "from", "assert_eq!(usize::from(hit.x), Line::from(\"✶ GPT-6.3 Astra · \").width());");
  ("src/app/owned_transcript.rs", 655, "Rect", "new", "let footer = Rect::new(");
  ("src/app/owned_transcript.rs", 671, "Line", "from", "ratatui::text::Text::from(Line::from(vec![");
  ("src/app/owned_transcript.rs", 690, "Paragraph", "new", "ratatui::widgets::Paragraph::new(text)");
  ("src/app/owned_transcript.rs", 832, "Rect", "new", "let area = Rect::new(header.right() - 4, header.y, 3, 1);");
  ("src/app/owned_transcript.rs", 953, "Line", "from", "ratatui::text::Line::from(\"Selecting text · esc cancel\")");
  ("src/app/owned_transcript.rs", 1092, "Rect", "new", "let mut bottom_area = Rect::new(");
  ("src/app/owned_transcript.rs", 1105, "Rect", "new", "let mut transcript_area = Rect::new(");
  ("src/app/owned_transcript.rs", 1202, "Rect", "new", "Rect::new(");
  ("src/app/owned_transcript.rs", 1267, "Line", "from", "Line::from(heading).dim().render(");
  ("src/app/owned_transcript.rs", 1331, "Paragraph", "new", "Paragraph::new(text).render(bottom_area, frame.buffer);");
  ("src/app/owned_transcript_browsing_tests.rs", 109, "Rect", "new", "let area = Rect::new(");
  ("src/app/owned_transcript_browsing_tests.rs", 251, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 8);");
  ("src/app/owned_transcript_browsing_tests.rs", 273, "Rect", "new", "let area = Rect::new(");
  ("src/app/owned_transcript_follow_tests.rs", 70, "Rect", "new", "let area = Rect::new(");
  ("src/app/owned_transcript_input_tests.rs", 707, "Rect", "new", "let area = Rect::new(");
  ("src/app/owned_transcript_tests.rs", 262, "Rect", "new", "let area = Rect::new(");
  ("src/app/owned_transcript_tests.rs", 570, "Rect", "new", "let gap = Rect::new(/*x*/ 0, bottom.y, width, /*height*/ 1);");
  ("src/app/owned_transcript_tests.rs", 734, "Rect", "new", "let area = Rect::new(");
  ("src/app/owned_transcript_tests.rs", 752, "Rect", "new", "let neighbor = Rect::new(/*x*/ 4, /*y*/ 9, image.columns, image.rows);");
  ("src/app/owned_transcript_tests.rs", 849, "Rect", "from", "for pos in Rect::from(outer)");
  ("src/app/owned_transcript_tests.rs", 2455, "Rect", "from", "assert_eq!(buffer.area, Rect::from(backend_size));");
  ("src/app/owned_transcript_tests.rs", 2857, "Rect", "new", "let area = Rect::new(start.x, start.y, columns, /*height*/ 1);");
  ("src/app/provider/editor.rs", 175, "Line", "from", "let mut lines = word_wrap_lines([Line::from(title.bold())], wrap_width);");
  ("src/app/provider/editor.rs", 176, "Line", "default", "lines.push(Line::default());");
  ("src/app/provider/editor.rs", 199, "Line", "from", "let mut line = Line::from(label);");
  ("src/app/provider/editor.rs", 203, "Line", "default", "line = Line::default();");
  ("src/app/provider/editor.rs", 214, "Rect", "new", "let area = Rect::new(x, lines.len() as u16, width.saturating_sub(x), 1);");
  ("src/app/provider/editor.rs", 232, "Line", "default", "lines.push(Line::default());");
  ("src/app/provider/editor.rs", 240, "Line", "from", "lines.extend([\"* Required\", hint].map(|text| Line::from(text.dim())));");
  ("src/app/provider/editor.rs", 243, "Line", "from", "lines.push(Line::from(vec![");
  ("src/app/provider/editor.rs", 248, "Line", "from", "lines.push(Line::from(vec![");
  ("src/app/provider/editor.rs", 262, "Paragraph", "new", "paragraph: Paragraph::new(lines).wrap(Wrap { trim: false }),");
  ("src/app/provider/editor_tests.rs", 43, "Rect", "default", "form.cursor_style(Rect::default()),");
  ("src/app/provider/editor_tests.rs", 54, "Rect", "new", "let area = Rect::new(2, 4, 12, 24);");
  ("src/app/provider.rs", 398, "Line", "from", "let mut lines = vec![Line::from(provider.name.clone().bold()), Line::default()];");
  ("src/app/provider.rs", 398, "Line", "default", "let mut lines = vec![Line::from(provider.name.clone().bold()), Line::default()];");
  ("src/app/provider.rs", 400, "Line", "from", "lines.push(Line::from(vec![");
  ("src/app/recap_tests.rs", 940, "Rect", "new", "let area = Rect::new(");
  ("src/app/recap_tests.rs", 947, "Paragraph", "new", "Paragraph::new(lines).render(area, &mut buffer);");
  ("src/app/resize_reflow.rs", 107, "Line", "from", "display.insert(/*index*/ 0, HyperlinkLine::new(Line::from(\"\")));");
  ("src/app/resize_reflow.rs", 695, "Line", "from", "reflowed_lines.push(HyperlinkLine::new(Line::from(\"\")));");
  ("src/app/resize_reflow.rs", 733, "Line", "from", "let notice = Line::from(format!(");
  ("src/app/resize_reflow_tests.rs", 9, "Line", "from", "Arc::new(PlainHistoryCell::new(vec![Line::from(format!(");
  ("src/app/side_pane.rs", 203, "Layout", "vertical", "Layout::vertical([Constraint::Length(1), Constraint::Fill(1)]).areas(area)");
  ("src/app/side_pane.rs", 203, "Constraint", "Length", "Layout::vertical([Constraint::Length(1), Constraint::Fill(1)]).areas(area)");
  ("src/app/side_pane.rs", 203, "Constraint", "Fill", "Layout::vertical([Constraint::Length(1), Constraint::Fill(1)]).areas(area)");
  ("src/app/side_pane.rs", 235, "Layout", "horizontal", "Layout::horizontal([Constraint::Fill(1), Constraint::Length(child_width)])");
  ("src/app/side_pane.rs", 235, "Constraint", "Fill", "Layout::horizontal([Constraint::Fill(1), Constraint::Length(child_width)])");
  ("src/app/side_pane.rs", 235, "Constraint", "Length", "Layout::horizontal([Constraint::Fill(1), Constraint::Length(child_width)])");
  ("src/app/side_pane.rs", 459, "Rect", "from", "TuiEvent::Resize(size) if Rect::from(*size) == viewport => return Ok(false),");
  ("src/app/side_pane.rs", 580, "Rect", "new", "let status_area = Rect::new(area.x, transcript.bottom(), area.width, height);");
  ("src/app/side_pane.rs", 625, "Rect", "new", "let text_area = Rect::new(");
  ("src/app/sidebar.rs", 898, "Rect", "new", "(!pane.is_empty()).then(|| Rect::new(x, pane.y, side_pane::GAP, pane.height))");
  ("src/app/sidebar.rs", 935, "Rect", "default", "[Rect::default(), area]");
  ("src/app/sidebar_close.rs", 31, "Line", "from", "Line::from(\"Resize to review · Esc to cancel\").render(body, buf);");
  ("src/app/sidebar_close.rs", 35, "Line", "from", "Line::from(line).render(row, buf);");
  ("src/app/sidebar_close.rs", 39, "Rect", "new", "Rect::new(body.x, y, 8, 1).intersection(area),");
  ("src/app/sidebar_close.rs", 40, "Rect", "new", "Rect::new(body.x.saturating_add(10), y, accept.len() as u16, 1).intersection(area),");
  ("src/app/sidebar_close.rs", 48, "Line", "from", "Line::from(label).style(style).render(button, buf);");
  ("src/app/sidebar_document/cloud_tests.rs", 140, "Rect", "new", "let area = Rect::new(");
  ("src/app/sidebar_document/footer.rs", 82, "Paragraph", "new", "Paragraph::new(lines).render(Rect::new(body.x, body.bottom(), body.width, height), buf);");
  ("src/app/sidebar_document/footer.rs", 82, "Rect", "new", "Paragraph::new(lines).render(Rect::new(body.x, body.bottom(), body.width, height), buf);");
  ("src/app/sidebar_document/image_actions.rs", 46, "Line", "from", "Line::from(line).centered().render(");
  ("src/app/sidebar_document/image_actions.rs", 61, "Rect", "new", "let target = Rect::new(x, y, BUTTON_WIDTH, 1);");
  ("src/app/sidebar_document/image_actions.rs", 73, "Line", "from", "Line::from(title).centered().render(target, buf);");
  ("src/app/sidebar_document/open_error.rs", 93, "Line", "from", "let mut lines = crate::wrapping::word_wrap_lines([Line::from(heading)], width);");
  ("src/app/sidebar_document/open_error.rs", 94, "Line", "default", "lines.push(Line::default());");
  ("src/app/sidebar_document/open_error.rs", 107, "Line", "from", ".map(|part| Line::from(part.into_owned()).bold()),");
  ("src/app/sidebar_document/open_error.rs", 117, "Line", "from", "lines.push(Line::from(part.into_owned()).set_style(style::secondary_text_style()));");
  ("src/app/sidebar_document/open_error.rs", 121, "Line", "default", "lines.push(Line::default());");
  ("src/app/sidebar_document/open_error.rs", 125, "Line", "from", ".map(|line| Line::from(line.into_owned())),");
  ("src/app/sidebar_document/path_actions.rs", 351, "Rect", "new", "let target = Rect::new(x, y + index as u16, span.end - span.start, 1);");
  ("src/app/sidebar_document/path_actions.rs", 385, "Line", "from", "Some(Line::from(message).style(crate::style::secondary_text_style()))");
  ("src/app/sidebar_document/path_actions_tests.rs", 101, "Rect", "new", "Rect::new(0, 0, 34, 5),");
  ("src/app/sidebar_document/path_actions_tests.rs", 132, "Rect", "new", "Rect::new(0, 0, 34, 5),");
  ("src/app/sidebar_document/path_actions_tests.rs", 151, "Rect", "new", "Rect::new(2, 3, 96, 4),");
  ("src/app/sidebar_document/path_actions_tests.rs", 180, "Rect", "new", "assert_eq!(actions.targets[0], (open, Rect::new(2, 6, width, 1)));");
  ("src/app/sidebar_document/path_actions_tests.rs", 223, "Rect", "new", "Rect::new(0, 0, 34, 5),");
  ("src/app/sidebar_document/path_actions_tests.rs", 288, "Rect", "new", "let area = Rect::new(2, 4, width, height);");
  ("src/app/sidebar_document/path_actions_tests.rs", 364, "Rect", "new", "Rect::new(8, 10, 21, 1)");
  ("src/app/sidebar_document/path_actions_tests.rs", 368, "Rect", "new", "Rect::new(8, 12, 21, 1)");
  ("src/app/sidebar_document/path_actions_tests.rs", 418, "Rect", "new", "Rect::new(0, 0, 45, 3),");
  ("src/app/sidebar_document.rs", 733, "Line", "from", "Line::from(vec![");
  ("src/app/sidebar_document.rs", 744, "Line", "default", "lines.insert(0, Line::default());");
  ("src/app/sidebar_document.rs", 746, "Paragraph", "new", "Paragraph::new(lines).render(body, buf);");
  ("src/app/sidebar_document.rs", 840, "Rect", "new", "(gap_height > 0).then(|| Rect::new(body.x, content.bottom(), body.width, 1));");
  ("src/app/sidebar_document.rs", 851, "Line", "from", "Line::from(\"Refreshing…\".dim()).render(gap, buf);");
  ("src/app/sidebar_document.rs", 855, "Rect", "new", "Rect::new(body.x, content.bottom() + gap_height, body.width, height);");
  ("src/app/sidebar_document.rs", 856, "Paragraph", "new", "Paragraph::new(text).render(footer_area, buf);");
  ("src/app/sidebar_document_tests.rs", 1474, "Line", "to_string", ".map(Line::to_string)");
  ("src/app/sidebar_document_tests.rs", 1546, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 8);");
  ("src/app/sidebar_files_tests.rs", 141, "Rect", "new", "let area = Rect::new(");
  ("src/app/sidebar_files_tests.rs", 149, "Line", "default", "Line::default(),");
  ("src/app/sidebar_files_tests.rs", 204, "Rect", "new", "let wide = Rect::new(");
  ("src/app/sidebar_files_tests.rs", 222, "Line", "default", "Line::default(),");
  ("src/app/sidebar_files_tests.rs", 269, "Line", "default", "Line::default(),");
  ("src/app/sidebar_files_tests.rs", 292, "Rect", "new", "let edge = Rect::new(");
  ("src/app/sidebar_files_tests.rs", 302, "Rect", "new", "let narrow_path = Rect::new(");
  ("src/app/sidebar_files_tests.rs", 317, "Line", "default", "Line::default(),");
  ("src/app/sidebar_files_tests.rs", 412, "Rect", "new", "let area = Rect::new(");
  ("src/app/sidebar_files_tests.rs", 480, "Line", "from", "Line::from(\"enter open\"),");
  ("src/app/sidebar_loading.rs", 159, "Rect", "default", "..Rect::default()");
  ("src/app/tests/agents_navigation_tests.rs", 101, "Line", "from", ".add_plain_history_lines(vec![Line::from(\"Agent thread note\")]);");
  ("src/app/tests/conversation_width_tests.rs", 9, "Rect", "new", "let wide = Rect::new(");
  ("src/app/tests/conversation_width_tests.rs", 19, "Rect", "new", "let inset = Rect::new(");
  ("src/app/tests/conversation_width_tests.rs", 184, "Line", "from", ".set_status_line(Some(Line::from(status).into()));");
  ("src/app/tests/key_chords.rs", 1052, "Rect", "new", "let area = ratatui::layout::Rect::new(");
  ("src/app/tests/key_chords.rs", 1678, "Rect", "new", "let area = ratatui::layout::Rect::new(");
  ("src/app/tests/local_command_scroll_tests.rs", 15, "Line", "from", ".map(|index| Line::from(format!(\"older {index}\")))");
  ("src/app/tests/local_command_scroll_tests.rs", 24, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/local_command_scroll_tests.rs", 215, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/pagination_completion_tests.rs", 362, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, size.width, bottom.y);");
  ("src/app/tests/pagination_completion_tests.rs", 603, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/patch_approval_tests.rs", 109, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/app/tests/realtime_handoff_e2e.rs", 253, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/recap_generation_tests.rs", 24, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/session_lifecycle_requests.rs", 3956, "Rect", "new", "let area = ratatui::layout::Rect::new(0, 0, 80, 20);");
  ("src/app/tests/session_lifecycle_requests.rs", 8323, "Rect", "new", "let area = ratatui::layout::Rect::new(");
  ("src/app/tests/session_lifecycle_requests.rs", 8528, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/session_lifecycle_requests.rs", 8912, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/session_lifecycle_requests.rs", 11739, "Line", "from", ".add_plain_history_lines(vec![Line::from(\"Previous queued history\")]);");
  ("src/app/tests/side_chat_policy_tests.rs", 213, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/sidebar_file_path_tests.rs", 476, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/sidebar_file_path_tests.rs", 482, "Rect", "default", "focused: Rect::default(),");
  ("src/app/tests/sidebar_file_path_tests.rs", 484, "Rect", "default", "tab_strip: Rect::default(),");
  ("src/app/tests/startup_frame_tests.rs", 43, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/startup_warnings_tests.rs", 80, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/startup_warnings_tests.rs", 163, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/thread_usage.rs", 29, "Rect", "new", "tui.terminal.set_viewport_area(Rect::new(");
  ("src/app/tests/thread_usage.rs", 113, "Rect", "new", "tui.terminal.set_viewport_area(Rect::new(");
  ("src/app/tests/thread_usage.rs", 164, "Line", "from", "Box::new(PlainHistoryCell::new(vec![Line::from(");
  ("src/app/tests/transcript_composer.rs", 50, "Line", "from", "vec![Line::from(text)],");
  ("src/app/tests/transcript_composer.rs", 159, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/transcript_composer.rs", 398, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/transcript_selection.rs", 35, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/transcript_selection.rs", 123, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/transcript_selection.rs", 196, "Rect", "new", "let area = Rect::new(");
  ("src/app/tests/view_routing_tests.rs", 352, "Line", "from", "let line = Line::from(text.to_owned());");
  ("src/app/tests.rs", 471, "Line", "from", "vec![Line::from(\"active cell\")]");
  ("src/app/tests.rs", 475, "Line", "from", "vec![Line::from(\"active cell\")]");
  ("src/app/tests.rs", 497, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, desired_height);");
  ("src/app/tests.rs", 5710, "Rect", "new", "let strip = side_pane::split_layout(&app, &tui, Rect::new(0, 0, even.width, 1)).unwrap();");
  ("src/app/tests.rs", 5711, "Rect", "new", "assert_eq!(strip.divider_area(), Some(Rect::new(target, 0, 1, 1)));");
  ("src/app/tests.rs", 8921, "Line", "from", "vec![Line::from(text.to_string())],");
  ("src/app/tests.rs", 9090, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, size.width, size.height);");
  ("src/app/tests.rs", 9701, "Line", "from", "Arc::new(PlainHistoryCell::new(vec![Line::from(text.into())])) as Arc<dyn HistoryCell>");
  ("src/app/tests.rs", 9821, "Line", "from", "app.deferred_history_lines = vec![Line::from(\"Previous pending history\").into()];");
  ("src/app/tests.rs", 9823, "Line", "from", "tui.insert_history_lines(vec![Line::from(\"Previous pending history\")]);");
  ("src/app/tests.rs", 9825, "Line", "from", ".add_plain_history_lines(vec![Line::from(\"Previous queued history\")]);");
  ("src/app/tests.rs", 9982, "Line", "from", "tui.insert_history_lines(vec![Line::from(\"Previous conversation\")]);");
  ("src/app/tests.rs", 10000, "Line", "from", "let deferred = vec![Line::from(\"Pending history\").into()];");
  ("src/app/tests.rs", 10039, "Line", "from", "app.deferred_history_lines = vec![Line::from(\"Buffered scrollback\").into()];");
  ("src/app/tests.rs", 10120, "Line", "from", "vec![Line::from(format!(\"line {index}\")).into()],");
  ("src/app/tests.rs", 10161, "Line", "from", "vec![Line::from(\"latest user question\").into()],");
  ("src/app/tests.rs", 10205, "Line", "from", "vec![Line::from(r#\"::git-stage{cwd=\"/tmp\"}\"#)],");
  ("src/app/tests.rs", 10240, "Line", "from", "vec![Line::from(\"stale streamed table tail\")],");
  ("src/app/tests.rs", 10250, "Line", "from", "vec![Line::from(\"stale streamed table tail\").into()],");
  ("src/app/tests.rs", 10933, "Line", "from", "vec![Line::from(text.to_string())],");
  ("src/app/tests.rs", 13287, "Line", "from", "app.deferred_history_lines = vec![Line::from(\"stale buffered line\").into()];");
  ("src/app/thread_goal_actions.rs", 537, "Rect", "new", "terminal.set_viewport_area(Rect::new(0, height - 1, width, 1));");
  ("src/app.rs", 1833, "Rect", "default", "let mut rendered_area = Rect::default();");
  ("src/app_backtrack/prompt_navigation.rs", 54, "Line", "from", "let mut line = Line::from(label.fg(crate::style::accent_color()));");
  ("src/app_backtrack.rs", 1357, "Line", "from", "vec![Line::from(\"assistant\")],");
  ("src/bottom_pane/actionable_banner.rs", 95, "Rect", "new", "Rect::new(content.x, y, content.width, /*height*/ 1),");
  ("src/bottom_pane/actionable_banner.rs", 164, "Line", "from", ".map(|line| Line::from(line.to_owned().bold()))");
  ("src/bottom_pane/actionable_banner.rs", 169, "Line", "from", ".map(|line| Line::from(line.to_owned())),");
  ("src/bottom_pane/app_link_view.rs", 508, "Line", "from", "lines.push(Line::from(line.into_owned().italic()));");
  ("src/bottom_pane/app_link_view.rs", 510, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/bottom_pane/app_link_view.rs", 518, "Line", "from", "lines.push(Line::from(self.title.clone().bold()));");
  ("src/bottom_pane/app_link_view.rs", 526, "Line", "from", "lines.push(Line::from(line.into_owned().dim()));");
  ("src/bottom_pane/app_link_view.rs", 530, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/bottom_pane/app_link_view.rs", 535, "Line", "from", "lines.push(Line::from(line.into_owned()));");
  ("src/bottom_pane/app_link_view.rs", 537, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/bottom_pane/app_link_view.rs", 541, "Line", "from", "lines.push(Line::from(\"URL\".dim()));");
  ("src/bottom_pane/app_link_view.rs", 543, "Line", "from", "lines.push(Line::from(line.into_owned()));");
  ("src/bottom_pane/app_link_view.rs", 545, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/bottom_pane/app_link_view.rs", 551, "Line", "from", "lines.push(Line::from(line.into_owned()));");
  ("src/bottom_pane/app_link_view.rs", 558, "Line", "from", "lines.push(Line::from(line.into_owned()));");
  ("src/bottom_pane/app_link_view.rs", 565, "Line", "from", "lines.push(Line::from(line.into_owned()));");
  ("src/bottom_pane/app_link_view.rs", 569, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/bottom_pane/app_link_view.rs", 586, "Line", "from", "lines.push(Line::from(");
  ("src/bottom_pane/app_link_view.rs", 600, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/bottom_pane/app_link_view.rs", 611, "Line", "from", "lines.push(Line::from(line.into_owned()));");
  ("src/bottom_pane/app_link_view.rs", 617, "Line", "from", "lines.push(Line::from(line.into_owned()));");
  ("src/bottom_pane/app_link_view.rs", 625, "Line", "from", "lines.push(Line::from(line.into_owned()));");
  ("src/bottom_pane/app_link_view.rs", 628, "Line", "from", "lines.push(Line::from(line.into_owned()));");
  ("src/bottom_pane/app_link_view.rs", 635, "Line", "from", "lines.push(Line::from(line.into_owned()));");
  ("src/bottom_pane/app_link_view.rs", 641, "Line", "from", "lines.push(Line::from(line.into_owned()));");
  ("src/bottom_pane/app_link_view.rs", 645, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/bottom_pane/app_link_view.rs", 646, "Line", "from", "lines.push(Line::from(vec![");
  ("src/bottom_pane/app_link_view.rs", 656, "Line", "from", "let url_line = Line::from(vec![");
  ("src/bottom_pane/app_link_view.rs", 722, "Line", "from", "Line::from(spans)");
  ("src/bottom_pane/app_link_view.rs", 875, "Paragraph", "new", "let content_rows = Paragraph::new(content_lines)");
  ("src/bottom_pane/app_link_view.rs", 880, "Paragraph", "new", "let hint_rows = Paragraph::new(self.hint_line())");
  ("src/bottom_pane/app_link_view.rs", 891, "Block", "default", "Block::default()");
  ("src/bottom_pane/app_link_view.rs", 896, "Paragraph", "new", "let hint = Paragraph::new(self.hint_line())");
  ("src/bottom_pane/app_link_view.rs", 900, "Layout", "vertical", "let [content_area, actions_area, hint_area] = Layout::vertical([");
  ("src/bottom_pane/app_link_view.rs", 901, "Constraint", "Fill", "Constraint::Fill(1),");
  ("src/bottom_pane/app_link_view.rs", 902, "Constraint", "Length", "Constraint::Length(actions_height),");
  ("src/bottom_pane/app_link_view.rs", 903, "Constraint", "Length", "Constraint::Length(hint_height),");
  ("src/bottom_pane/app_link_view.rs", 910, "Paragraph", "new", "Paragraph::new(lines)");
  ("src/bottom_pane/app_link_view.rs", 1415, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/app_link_view.rs", 1676, "Rect", "new", "Rect::new(0, 0, 72, view.desired_height(/*width*/ 72))");
  ("src/bottom_pane/app_link_view.rs", 1705, "Rect", "new", "Rect::new(0, 0, 72, view.desired_height(/*width*/ 72))");
  ("src/bottom_pane/app_link_view.rs", 1735, "Rect", "new", "Rect::new(0, 0, 72, view.desired_height(/*width*/ 72))");
  ("src/bottom_pane/app_link_view.rs", 1765, "Rect", "new", "Rect::new(0, 0, 72, view.desired_height(/*width*/ 72))");
  ("src/bottom_pane/app_link_view.rs", 1797, "Rect", "new", "Rect::new(0, 0, 72, view.desired_height(/*width*/ 72))");
  ("src/bottom_pane/apply_patch_header.rs", 13, "Line", "from", "header.push(Line::from(vec![");
  ("src/bottom_pane/apply_patch_header.rs", 20, "Line", "from", "header.push(Line::from(\"\"));");
  ("src/bottom_pane/apply_patch_header.rs", 28, "Line", "from_iter", "header.push(Line::from_iter([");
  ("src/bottom_pane/apply_patch_header.rs", 53, "Line", "from", "header.push(Line::from(vec![");
  ("src/bottom_pane/apply_patch_header.rs", 60, "Line", "from_iter", "header.push(Line::from_iter([");
  ("src/bottom_pane/approval_overlay/clipping_tests.rs", 44, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/bottom_pane/approval_overlay/clipping_tests.rs", 68, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/approval_overlay.rs", 335, "Paragraph", "new", "Paragraph::new(title.bold())");
  ("src/bottom_pane/approval_overlay.rs", 338, "Line", "from", "Line::from(\"\").into(),");
  ("src/bottom_pane/approval_overlay.rs", 702, "Line", "from", "Line::from(spans)");
  ("src/bottom_pane/approval_overlay.rs", 739, "Line", "from", "header.push(Line::from(vec![");
  ("src/bottom_pane/approval_overlay.rs", 743, "Line", "from", "header.push(Line::from(\"\"));");
  ("src/bottom_pane/approval_overlay.rs", 746, "Line", "from", "header.push(Line::from(vec![");
  ("src/bottom_pane/approval_overlay.rs", 750, "Line", "from", "header.push(Line::from(\"\"));");
  ("src/bottom_pane/approval_overlay.rs", 753, "Line", "from", "header.push(Line::from(vec![\"Reason: \".into(), reason.clone().italic()]));");
  ("src/bottom_pane/approval_overlay.rs", 754, "Line", "from", "header.push(Line::from(\"\"));");
  ("src/bottom_pane/approval_overlay.rs", 759, "Line", "from", "header.push(Line::from(vec![");
  ("src/bottom_pane/approval_overlay.rs", 763, "Line", "from", "header.push(Line::from(\"\"));");
  ("src/bottom_pane/approval_overlay.rs", 783, "Line", "from", "header.push(Line::from(vec![");
  ("src/bottom_pane/approval_overlay.rs", 787, "Line", "from", "header.push(Line::from(\"\"));");
  ("src/bottom_pane/approval_overlay.rs", 790, "Line", "from", "header.push(Line::from(vec![");
  ("src/bottom_pane/approval_overlay.rs", 794, "Line", "from", "header.push(Line::from(\"\"));");
  ("src/bottom_pane/approval_overlay.rs", 797, "Line", "from", "header.push(Line::from(vec![\"Reason: \".into(), reason.clone().italic()]));");
  ("src/bottom_pane/approval_overlay.rs", 798, "Line", "from", "header.push(Line::from(\"\"));");
  ("src/bottom_pane/approval_overlay.rs", 801, "Line", "from", "header.push(Line::from(vec![");
  ("src/bottom_pane/approval_overlay.rs", 812, "Line", "from", "lines.push(Line::from(vec![");
  ("src/bottom_pane/approval_overlay.rs", 816, "Line", "from", "lines.push(Line::from(\"\"));");
  ("src/bottom_pane/approval_overlay.rs", 819, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/approval_overlay.rs", 827, "Line", "from", "Line::from(\"\"),");
  ("src/bottom_pane/approval_overlay.rs", 828, "Line", "from", "Line::from(request.message.clone()),");
  ("src/bottom_pane/approval_overlay.rs", 1199, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));");
  ("src/bottom_pane/approval_overlay.rs", 1200, "Rect", "new", "view.render(Rect::new(0, 0, width, height), &mut buf);");
  ("src/bottom_pane/approval_overlay.rs", 1530, "Rect", "new", "let area = Rect::new(0, 0, 32, header.desired_height(/*width*/ 32));");
  ("src/bottom_pane/approval_overlay.rs", 1874, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, 80, view.desired_height(/*width*/ 80)));");
  ("src/bottom_pane/approval_overlay.rs", 1876, "Rect", "new", "Rect::new(0, 0, 80, view.desired_height(/*width*/ 80)),");
  ("src/bottom_pane/approval_overlay.rs", 2181, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, 100, view.desired_height(/*width*/ 100)));");
  ("src/bottom_pane/approval_overlay.rs", 2183, "Rect", "new", "Rect::new(0, 0, 100, view.desired_height(/*width*/ 100)),");
  ("src/bottom_pane/approval_overlay.rs", 2425, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(0, 0, 100, view.desired_height(/*width*/ 100)));");
  ("src/bottom_pane/approval_overlay.rs", 2427, "Rect", "new", "Rect::new(0, 0, 100, view.desired_height(/*width*/ 100)),");
  ("src/bottom_pane/async_questions/input.rs", 78, "Rect", "new", "Rect::new(");
  ("src/bottom_pane/async_questions/input.rs", 96, "Rect", "new", "let named_area = Rect::new(area.x, area.y, area.width, input.y.saturating_sub(area.y));");
  ("src/bottom_pane/async_questions/input.rs", 98, "Rect", "new", "let margin = Rect::new(");
  ("src/bottom_pane/async_questions/input.rs", 105, "Line", "from", "Line::from(if usize::from(margin.width) < prefix.width() {");
  ("src/bottom_pane/async_questions/layout.rs", 97, "Rect", "new", "let rows = Rect::new(area.x, y, area.width, height);");
  ("src/bottom_pane/async_questions/mod.rs", 161, "Line", "from", "Line::from(vec![\"Questions\".bold(), format!(\" · {count}\").dim()])");
  ("src/bottom_pane/async_questions/options.rs", 130, "Rect", "new", "(&lines[line - start]).render(Rect::new(area.x, y, area.width, 1), buf);");
  ("src/bottom_pane/async_questions/render.rs", 30, "Rect", "new", "let width = menu_surface_inset(Rect::new(/*x*/ 0, /*y*/ 0, width, u16::MAX)).width;");
  ("src/bottom_pane/async_questions/render.rs", 52, "Paragraph", "new", "Paragraph::new(self.progress(usize::from(content_area.width)))");
  ("src/bottom_pane/async_questions/render.rs", 67, "Rect", "new", "let footer_area = Rect::new(");
  ("src/bottom_pane/async_questions/render.rs", 82, "Line", "from", "Line::from(mode).right_aligned().render(");
  ("src/bottom_pane/async_questions/render.rs", 83, "Rect", "new", "Rect::new(");
  ("src/bottom_pane/async_questions/render.rs", 99, "Paragraph", "new", "Paragraph::new(lines).render(footer_area, buf);");
  ("src/bottom_pane/async_questions/render.rs", 162, "Line", "from", "tips.extend(option_tip.map(Line::from));");
  ("src/bottom_pane/async_questions/render.rs", 184, "Line", "default", "let mut line = Line::default();");
  ("src/bottom_pane/async_questions/state_tests.rs", 393, "Rect", "new", "let area = Rect::new(0, 0, 6, 4);");
  ("src/bottom_pane/async_questions/state_tests.rs", 403, "Rect", "new", "let area = Rect::new(0, 0, 8, 4);");
  ("src/bottom_pane/async_questions/state_tests.rs", 455, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/async_questions/state_tests.rs", 585, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 137, "Line", "from", "composer.set_status_line(Some(Line::from(\"model · project\").into()));");
  ("src/bottom_pane/chat_composer/blockquote_paste_tests.rs", 99, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/composer_layout.rs", 45, "Rect", "new", "inset_footer_hint_area(Rect::new(0, 0, width, self.status_budget(available))).as_size()");
  ("src/bottom_pane/chat_composer/composer_layout.rs", 128, "Layout", "vertical", "let [shortcuts, composer, footer] = Layout::vertical([");
  ("src/bottom_pane/chat_composer/composer_layout.rs", 129, "Constraint", "Max", "Constraint::Max(above_input),");
  ("src/bottom_pane/chat_composer/composer_layout.rs", 130, "Constraint", "Min", "Constraint::Min(3 + voice_rows),");
  ("src/bottom_pane/chat_composer/composer_layout.rs", 131, "Constraint", "Length", "Constraint::Length(footer_hint_height),");
  ("src/bottom_pane/chat_composer/composer_layout.rs", 137, "Layout", "vertical", "let [mut composer, mut popup, footer] = Layout::vertical([");
  ("src/bottom_pane/chat_composer/composer_layout.rs", 138, "Constraint", "Min", "Constraint::Min(3 + voice_rows),");
  ("src/bottom_pane/chat_composer/composer_layout.rs", 139, "Constraint", "Max", "Constraint::Max(above_input),");
  ("src/bottom_pane/chat_composer/composer_layout.rs", 140, "Constraint", "Length", "Constraint::Length(footer_hint_height),");
  ("src/bottom_pane/chat_composer/composer_layout.rs", 147, "Layout", "vertical", "let [composer, popup] = Layout::vertical([");
  ("src/bottom_pane/chat_composer/composer_layout.rs", 148, "Constraint", "Min", "Constraint::Min(3 + voice_rows),");
  ("src/bottom_pane/chat_composer/composer_layout.rs", 149, "Constraint", "Max", "Constraint::Max(footer_hint_height),");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1006, "Rect", "new", "let area = ratatui::layout::Rect::new(0, 0, 40, 4);");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 67, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/footer_state.rs", 376, "Rect", "new", ".desired_rows(super::passive_hints::hint_area(Rect::new(0, 0, width, 1)).width);");
  ("src/bottom_pane/chat_composer/footer_state.rs", 414, "Line", "default", "let mut shortcuts = Line::default();");
  ("src/bottom_pane/chat_composer/footer_state.rs", 447, "Paragraph", "new", "Paragraph::new(text).render(hint_area, buf);");
  ("src/bottom_pane/chat_composer/footer_state_tests.rs", 21, "Line", "from", "composer.set_status_line(Some(Line::from(\"MODEL STATUS\").into()));");
  ("src/bottom_pane/chat_composer/footer_state_tests.rs", 35, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/footer_state_tests.rs", 69, "Line", "from", "Line::from(\"Find: needle\"),");
  ("src/bottom_pane/chat_composer/footer_state_tests.rs", 70, "Line", "from", "Line::from(\"Enter next · Esc close\"),");
  ("src/bottom_pane/chat_composer/footer_state_tests.rs", 84, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/bottom_pane/chat_composer/footer_state_tests.rs", 114, "Line", "from", "Line::from(\"Find: needle\"),");
  ("src/bottom_pane/chat_composer/footer_state_tests.rs", 115, "Line", "from", "Line::from(\"Ctrl+C copy · Esc clear selection\"),");
  ("src/bottom_pane/chat_composer/footer_state_tests.rs", 138, "Line", "from", "Line::from(\"Find: needle\"),");
  ("src/bottom_pane/chat_composer/footer_state_tests.rs", 139, "Line", "from", "Line::from(\"Enter next · Esc close\"),");
  ("src/bottom_pane/chat_composer/history_search.rs", 402, "Line", "from", "let mut line = Line::from(vec![");
  ("src/bottom_pane/chat_composer/history_search.rs", 532, "Line", "from", "let prompt_width = Line::from(\"reverse-i-search: \").width() as u16;");
  ("src/bottom_pane/chat_composer/history_search.rs", 534, "Line", "from", "u16::try_from(Line::from(search.display_query()).width()).unwrap_or(u16::MAX);");
  ("src/bottom_pane/chat_composer/history_search.rs", 1030, "Rect", "new", "let area = Rect::new(0, 0, 60, 8);");
  ("src/bottom_pane/chat_composer/inline_input.rs", 150, "Rect", "new", "let query_area = Rect::new(");
  ("src/bottom_pane/chat_composer/inline_input.rs", 179, "Rect", "new", "Rect::new(area.x, area.bottom(), area.width, /*height*/ 1),");
  ("src/bottom_pane/chat_composer/inline_input.rs", 186, "Rect", "new", "Rect::new(area.x, area.bottom(), area.width, /*height*/ 1),");
  ("src/bottom_pane/chat_composer/inline_input.rs", 192, "Rect", "new", "Rect::new(area.x, area.bottom(), area.width, /*height*/ 1),");
  ("src/bottom_pane/chat_composer/inline_input.rs", 211, "Line", "from", "Line::from(self.placeholder_text.as_str().dim()).render(area, buf);");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 49, "Rect", "new", "let mut buffer = Buffer::empty(Rect::new(");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 58, "Rect", "new", "let area = Rect::new(/*x*/ 0, size.height - height, size.width, height);");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 60, "Line", "from", "Line::from(format!(\"Transcript row {y:02}: behind the menu\").magenta())");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 61, "Rect", "new", ".render(Rect::new(/*x*/ 0, y, size.width, /*height*/ 1), &mut buffer);");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 168, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 31, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 69, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 95, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 131, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 169, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 195, "Rect", "new", "let shifted_area = Rect::new(");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 247, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 306, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/passive_hints.rs", 229, "Rect", "new", "let rect = Rect::new(*x - u16::from(inset), y, *cells as u16, 1);");
  ("src/bottom_pane/chat_composer/passive_hints.rs", 255, "Line", "from", "let mut line = Line::from(key.spans());");
  ("src/bottom_pane/chat_composer/passive_hints.rs", 291, "Line", "from", "hints.add(Vim, self.vim_mode_indicator_span().map(Line::from));");
  ("src/bottom_pane/chat_composer/passive_hints.rs", 315, "Line", "from", "[Line::from(\"IDE context\".cyan()), Line::from(\"IDE\".cyan())],");
  ("src/bottom_pane/chat_composer/passive_hints.rs", 315, "Line", "from", "[Line::from(\"IDE context\".cyan()), Line::from(\"IDE\".cyan())],");
  ("src/bottom_pane/chat_composer/passive_hints.rs", 352, "Line", "from", "[Line::from(agent.clone().set_style(secondary_text_style()))],");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 62, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 40, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 83, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 242, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/sparkle.rs", 406, "Rect", "new", "let protected = Rect::new(");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 54, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 126, "Rect", "new", "let protected = Rect::new(");
  ("src/bottom_pane/chat_composer/status_surface.rs", 37, "Line", "from", "Some(Line::from(spans))");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 21, "Line", "from", "Line::from(\"MODEL · ~/project · Context 20% used\").into(),");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 50, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 89, "Rect", "new", "render_status(&composer, Rect::new(0, 0, 40, 8), options).1");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 144, "Rect", "new", "let area = Rect::new(0, 5 - height, 48, height);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 181, "Rect", "new", "let (buffer, rows) = render_status(&composer, Rect::new(0, 0, width, height), options);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 219, "Rect", "new", "let area = Rect::new(0, 0, 84, height);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 263, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, /*width*/ 7, height);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 285, "Rect", "new", "render_status(&composer, Rect::new(0, 0, 48, 12), Default::default()).1,");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 294, "Rect", "new", "let area = Rect::new(0, 0, 7, 14);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 327, "Rect", "new", "let (buffer, rows) = render_status(&composer, Rect::new(0, 0, 40, height), options);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 393, "Rect", "new", "let area = Rect::new(0, 0, 32, height);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 415, "Rect", "new", "let with_popup = composer.layout_with_options(Rect::new(0, 0, 32, 9), options);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 420, "Rect", "new", "let hints_only = composer.layout_with_options(Rect::new(0, 0, 32, 8), options);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 443, "Rect", "new", "let area = Rect::new(0, 0, 32, 4);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 486, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 520, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 556, "Rect", "new", "Rect::new(0, 0, 18, 20),");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 590, "Line", "from", "composer.set_status_line(Some(Line::from(\"build ready\").into()));");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 591, "Rect", "new", "let area = Rect::new(0, 0, 16, 14);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 600, "Line", "from", "composer.set_status_line(Some(Line::from(\"tests green\").into()));");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 620, "Line", "from", "Line::from(\"build ready tests passed deploy queued\").into(),");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 627, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 678, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 8, width, height);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 679, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(/*x*/ 0, /*y*/ 0, width, area.bottom()));");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 699, "Line", "from", "let mut line = Line::from(key_hint::key_label_spans(\"ctrl+o t/f4\"));");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 733, "Line", "from", "text: Line::from(vec![\"New activity · \".dim(), \"enter/esc latest\".into()]).into(),");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 811, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 876, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, 3 + rows);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 919, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1071, "Rect", "new", "let area = Rect::new(/*x*/ 3, 80 - height, width, height);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1099, "Rect", "new", "let area = Rect::new(/*x*/ 3, /*y*/ 5, /*width*/ 40, height);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1191, "Line", "from", "Line::from(\"Find: needle\"),");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1192, "Line", "from", "Line::from(\"Enter next · Esc close\"),");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1204, "Rect", "new", "let area = Rect::new(0, 0, 48, height);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1244, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1252, "Rect", "new", "let (buf, rows) = render_status(&composer, Rect::new(0, 0, 80, 5), options);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1280, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1311, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 313, "Rect", "new", "let area = ratatui::layout::Rect::new(0, 0, 100, 4);");
  ("src/bottom_pane/chat_composer/warning_notice.rs", 49, "Line", "from", "if budget < Line::from(format!(\"⚠ {}\", options.warning_count)).width() as u16 {");
  ("src/bottom_pane/chat_composer/warning_notice.rs", 54, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/warning_notice.rs", 83, "Line", "from", "let mut full = Line::from(vec![");
  ("src/bottom_pane/chat_composer/warning_notice.rs", 91, "Line", "from", "let mut compact = Line::from(vec![");
  ("src/bottom_pane/chat_composer/warning_notice.rs", 99, "Line", "from", "Line::from(vec![\"⚠ \".into(), Span::styled(count.to_string(), accent)]).style(secondary);");
  ("src/bottom_pane/chat_composer/warning_notice_tests.rs", 19, "Line", "from", "composer.set_status_line(Some(Line::from(\"MODEL · ~/project\").into()));");
  ("src/bottom_pane/chat_composer/warning_notice_tests.rs", 30, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/warning_notice_tests.rs", 79, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer/warning_notice_tests.rs", 112, "Line", "from", "text: Line::from(\"Find: needle\").into(),");
  ("src/bottom_pane/chat_composer/warning_notice_tests.rs", 160, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 1);");
  ("src/bottom_pane/chat_composer.rs", 1528, "Line", "default", "Line::default()");
  ("src/bottom_pane/chat_composer.rs", 3238, "Line", "from", "Line::from(");
  ("src/bottom_pane/chat_composer.rs", 3776, "Line", "from", ".map(|_| Line::from(vec![Span::from(\"Shell mode\").light_red()]))");
  ("src/bottom_pane/chat_composer.rs", 4751, "Rect", "new", "Rect::new(");
  ("src/bottom_pane/chat_composer.rs", 4908, "Block", "default", "let mut block = Block::default().style(style);");
  ("src/bottom_pane/chat_composer.rs", 4937, "Paragraph", "new", "Paragraph::new(");
  ("src/bottom_pane/chat_composer.rs", 5042, "Line", "from", "Line::from(vec![placeholder]).render(textarea_rect.inner(Margin::new(0, 0)), buf);");
  ("src/bottom_pane/chat_composer.rs", 5074, "Rect", "new", "let protected = Rect::new(");
  ("src/bottom_pane/chat_composer.rs", 5180, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer.rs", 5215, "Rect", "new", "let area = Rect::new(0, 0, 40, 6);");
  ("src/bottom_pane/chat_composer.rs", 5269, "Line", "from", "composer.show_footer_flash(Line::from(\"FLASH\"), Duration::from_secs(10));");
  ("src/bottom_pane/chat_composer.rs", 5271, "Rect", "new", "let area = Rect::new(0, 0, 60, 6);");
  ("src/bottom_pane/chat_composer.rs", 5307, "Line", "from", "composer.show_footer_flash(Line::from(\"FLASH\"), Duration::from_secs(10));");
  ("src/bottom_pane/chat_composer.rs", 5311, "Rect", "new", "let area = Rect::new(0, 0, 60, 6);");
  ("src/bottom_pane/chat_composer.rs", 5499, "Line", "from", "Line::from(\"gpt-5.4 high fast · ~/code/codex-1 · Context 0% used\").into(),");
  ("src/bottom_pane/chat_composer.rs", 5517, "Line", "from", "Line::from(\"gpt-5.4 high fast · ~/code/codex-1 · Context 0% used\").into(),");
  ("src/bottom_pane/chat_composer.rs", 5536, "Rect", "new", "let area = Rect::new(0, 0, 40, 5);");
  ("src/bottom_pane/chat_composer.rs", 5560, "Line", "from", "Line::from(\"gpt-5.4 high fast · ~/code/codex-1 · Context 0% used\").into(),");
  ("src/bottom_pane/chat_composer.rs", 5564, "Rect", "new", "let area = Rect::new(0, 0, 100, 9);");
  ("src/bottom_pane/chat_composer.rs", 5586, "Rect", "new", "let area = Rect::new(0, 0, 40, 5);");
  ("src/bottom_pane/chat_composer.rs", 5656, "Rect", "new", "let area = Rect::new(0, 0, 40, 5);");
  ("src/bottom_pane/chat_composer.rs", 5751, "Rect", "new", "let area = Rect::new(0, 0, 40, 6);");
  ("src/bottom_pane/chat_composer.rs", 6638, "Rect", "default", "let area = Rect::default();");
  ("src/bottom_pane/chat_composer.rs", 7919, "Rect", "new", "let area = Rect::new(0, 0, 40, 5);");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 10, "Line", "from", "composer.set_status_line(Some(Line::from(\"gpt-5.4 high · main\").into()));");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 90, "Line", "from", "composer.set_status_line(Some(Line::from(\"gpt-5.4 high · main\").into()));");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 126, "Line", "from", "composer.set_status_line(Some(Line::from(\"gpt-5.4 high · main\").into()));");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 135, "Line", "from", "composer.set_status_line(Some(Line::from(\"gpt-5.4 ultra · main\").into()));");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 138, "Line", "from", ".show_flash(Line::from(\"saved\"), Duration::from_secs(/*secs*/ 1));");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 140, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 159, "Line", "from", "composer.set_status_line(Some(Line::from(\"gpt-5.4 high · feature-branch\").into()));");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 169, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/cloud_feedback_consent.rs", 107, "Paragraph", "new", "Paragraph::new(vec![");
  ("src/bottom_pane/cloud_feedback_consent.rs", 108, "Line", "from", "Line::from(\"Share Cloud history with OpenAI?\".bold()),");
  ("src/bottom_pane/cloud_feedback_consent.rs", 109, "Line", "from", "Line::from(");
  ("src/bottom_pane/cloud_feedback_consent.rs", 133, "Line", "from", "Line::from(\"Resize to review Cloud history sharing\").render(area, buf);");
  ("src/bottom_pane/cloud_feedback_consent.rs", 141, "Rect", "new", "let body = Rect::new(area.x + 2, area.y + padding, width, rows);");
  ("src/bottom_pane/cloud_feedback_consent.rs", 146, "Rect", "new", "let choices = Rect::new(area.x, top, area.width, area.bottom() - top);");
  ("src/bottom_pane/cloud_feedback_consent.rs", 151, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/cloud_feedback_consent.rs", 157, "Rect", "new", ".render(Rect::new(body.x, area.bottom() - 1, width, 1), buf);");
  ("src/bottom_pane/command_popup.rs", 429, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/command_popup.rs", 554, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/command_popup.rs", 603, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/command_popup.rs", 628, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/command_popup.rs", 677, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/custom_prompt_view/picker.rs", 18, "Line", "from", "let mut lines = vec![Line::from(self.title.as_str().bold())];");
  ("src/bottom_pane/custom_prompt_view/picker.rs", 20, "Line", "from", "lines.push(Line::from(context.as_str().fg(accent_color())));");
  ("src/bottom_pane/custom_prompt_view/picker.rs", 22, "Paragraph", "new", "Paragraph::new(lines).wrap(Wrap { trim: false })");
  ("src/bottom_pane/custom_prompt_view/picker.rs", 75, "Block", "default", "Block::default()");
  ("src/bottom_pane/custom_prompt_view/picker.rs", 83, "Paragraph", "new", "Paragraph::new(self.placeholder.as_str().dim()).render(areas.input, buf);");
  ("src/bottom_pane/custom_prompt_view/picker.rs", 85, "Line", "from", "Line::from(\"›\".fg(accent_color())).render(");
  ("src/bottom_pane/custom_prompt_view/picker.rs", 101, "Line", "from", "let hint = Line::from(vec![");
  ("src/bottom_pane/custom_prompt_view/picker.rs", 107, "Line", "from", "let vim_mode = self.textarea.vim_mode_indicator_span().map(Line::from);");
  ("src/bottom_pane/custom_prompt_view/picker.rs", 108, "Paragraph", "new", "Paragraph::new(hint.clone()).render(areas.footer, buf);");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 14, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 138, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 5);");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 148, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 172, "Rect", "new", "let area = Rect::new(0, 0, 80, 10);");
  ("src/bottom_pane/effort_ignition_tests.rs", 55, "Rect", "new", "protected: Rect::new(");
  ("src/bottom_pane/effort_ignition_tests.rs", 166, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/effort_ignition_tests.rs", 191, "Rect", "default", "let area = Rect::default();");
  ("src/bottom_pane/effort_ignition_tests.rs", 207, "Rect", "default", "..Rect::default()");
  ("src/bottom_pane/effort_ignition_tests.rs", 240, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, WIDTH, HEIGHT);");
  ("src/bottom_pane/effort_ignition_tests.rs", 269, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, WIDTH, HEIGHT);");
  ("src/bottom_pane/effort_ignition_tests.rs", 303, "Rect", "new", "let area = Rect::new(/*x*/ 2, /*y*/ 4, width, height);");
  ("src/bottom_pane/effort_ignition_tests.rs", 304, "Rect", "new", "let mut buf = Buffer::empty(Rect::new(");
  ("src/bottom_pane/effort_ignition_tests.rs", 326, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, WIDTH, HEIGHT);");
  ("src/bottom_pane/effort_status_line.rs", 225, "Line", "from", "truncate_line_to_width(Line::from(spans), width)");
  ("src/bottom_pane/effort_status_line_tests.rs", 96, "Line", "from", "let previous = HyperlinkLine::from(Line::from(vec![\"模型 \".cyan(), \"👩‍💻 main\".underlined()]));");
  ("src/bottom_pane/effort_status_line_tests.rs", 97, "Line", "from", "let current = HyperlinkLine::from(Line::from(vec![");
  ("src/bottom_pane/effort_status_line_tests.rs", 132, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/effort_status_line_tests.rs", 214, "Line", "from", "let previous = HyperlinkLine::from(Line::from(vec![\"gpt-5.4 high\".cyan(), \" · main\".dim()]));");
  ("src/bottom_pane/effort_status_line_tests.rs", 215, "Line", "from", "let max = HyperlinkLine::from(Line::from(vec![\"gpt-5.4 max\".cyan(), \" · main\".dim()]));");
  ("src/bottom_pane/effort_status_line_tests.rs", 216, "Line", "from", "let ultra = HyperlinkLine::from(Line::from(vec![\"gpt-5.4 ultra\".cyan(), \" · main\".dim()]));");
  ("src/bottom_pane/experimental_features_view.rs", 104, "Paragraph", "new", "Paragraph::new(Line::from(\"Experimental features\".bold())).wrap(Wrap { trim: false }),");
  ("src/bottom_pane/experimental_features_view.rs", 104, "Line", "from", "Paragraph::new(Line::from(\"Experimental features\".bold())).wrap(Wrap { trim: false }),");
  ("src/bottom_pane/experimental_features_view.rs", 111, "Paragraph", "new", "header.push(Paragraph::new(Line::from(line.into_owned().dim())).wrap(Wrap { trim: false }));");
  ("src/bottom_pane/experimental_features_view.rs", 111, "Line", "from", "header.push(Paragraph::new(Line::from(line.into_owned().dim())).wrap(Wrap { trim: false }));");
  ("src/bottom_pane/experimental_features_view.rs", 127, "Line", "from", "Line::from(\"Saving… Closing this popup will not cancel the write.\")");
  ("src/bottom_pane/experimental_features_view.rs", 129, "Line", "from", "Line::from(\"Selections retained. Save to retry, or cancel to close.\")");
  ("src/bottom_pane/experimental_features_view.rs", 391, "Layout", "vertical", "let [content_area, footer_area] = Layout::vertical([");
  ("src/bottom_pane/experimental_features_view.rs", 392, "Constraint", "Fill", "Constraint::Fill(1),");
  ("src/bottom_pane/experimental_features_view.rs", 393, "Constraint", "Length", "Constraint::Length(hint_lines.len() as u16),");
  ("src/bottom_pane/experimental_features_view.rs", 397, "Block", "default", "Block::default()");
  ("src/bottom_pane/experimental_features_view.rs", 428, "Paragraph", "new", "Paragraph::new(hint_lines).dim().render(hint_area, buf);");
  ("src/bottom_pane/experimental_features_view.rs", 461, "Line", "from", "Line::from(spans)");
  ("src/bottom_pane/experimental_features_view_tests.rs", 32, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/experimental_features_view_tests.rs", 123, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/experimental_features_view_tests.rs", 227, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/experimental_features_view_tests.rs", 270, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/feedback_note_view.rs", 272, "Paragraph", "new", "Paragraph::new(line.clone()).render(");
  ("src/bottom_pane/feedback_note_view.rs", 293, "Paragraph", "new", "Paragraph::new(Line::from(vec![gutter()])).render(");
  ("src/bottom_pane/feedback_note_view.rs", 293, "Line", "from", "Paragraph::new(Line::from(vec![gutter()])).render(");
  ("src/bottom_pane/feedback_note_view.rs", 325, "Paragraph", "new", "Paragraph::new(Line::from(placeholder.dim())).render(textarea_rect, buf);");
  ("src/bottom_pane/feedback_note_view.rs", 325, "Line", "from", "Paragraph::new(Line::from(placeholder.dim())).render(textarea_rect, buf);");
  ("src/bottom_pane/feedback_note_view.rs", 342, "Paragraph", "new", "Paragraph::new(Line::from(vec![");
  ("src/bottom_pane/feedback_note_view.rs", 342, "Line", "from", "Paragraph::new(Line::from(vec![");
  ("src/bottom_pane/feedback_note_view.rs", 375, "Paragraph", "new", "Paragraph::new(hints).render(");
  ("src/bottom_pane/feedback_note_view.rs", 425, "Line", "from", "lines.push(Line::from(vec![");
  ("src/bottom_pane/feedback_note_view.rs", 431, "Line", "from", "Some(FeedbackAudience::External) => lines.push(Line::from(vec![");
  ("src/bottom_pane/feedback_note_view.rs", 448, "Line", "from", ".initial_indent(Line::from(gutter()))");
  ("src/bottom_pane/feedback_note_view.rs", 449, "Line", "from", ".subsequent_indent(Line::from(gutter())),");
  ("src/bottom_pane/feedback_note_view_tests.rs", 7, "Rect", "new", "let area = Rect::new(0, 0, width, height);");
  ("src/bottom_pane/feedback_note_view_tests.rs", 98, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/feedback_note_view_tests.rs", 136, "Rect", "new", "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);");
  ("src/bottom_pane/feedback_note_view_tests.rs", 169, "Rect", "new", "let area = Rect::new(");
  ("src/bottom_pane/feedback_note_view_tests.rs", 199, "Rect", "new", "let narrow_area = Rect::new(");
  ("src/bottom_pane/feedback_view.rs", 66, "Line", "from", "let mut lines = vec![Line::from(match issue_url.as_ref() {");
  ("src/bottom_pane/feedback_view.rs", 78, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/feedback_view.rs", 83, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/feedback_view.rs", 87, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/feedback_view.rs", 98, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/feedback_view.rs", 103, "Line", "from", "Line::from(vec![");
  ("src/bottom_pane/feedback_view.rs", 113, "Line", "from", "Line::from(vec![\"  Thread ID: \".into(), thread_id.to_string().bold()]),");
  ("src/bottom_pane/feedback_view.rs", 121, "Line", "from", "lines.push(Line::from(vec![");
  ("src/bottom_pane/feedback_view.rs", 248, "Line", "from", "Line::from(\"Include logs and session history?\".bold()).into(),");
  ("src/bottom_pane/feedback_view.rs", 249, "Line", "from", "Line::from(\"\").into(),");
  ("src/bottom_pane/feedback_view.rs", 250, "Paragraph", "new", "Paragraph::new(disclosure)");
  ("src/bottom_pane/feedback_view.rs", 254, "Line", "from", "Line::from(vec![\"  • \".into(), \"codex-logs.log\".into()]).into(),");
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
   Codex_history_cell_variants against
   history_cell/request_user_input.rs lines 200-213
   (split_request_user_input_answer) and 83-118/155-176
   (display/raw lines): upstream splits per answer
   entry -- an entry with the exact prefix
   "user_note: " becomes the note (last such entry
   wins, note text untrimmed), every other entry is an
   option verbatim; a secret question renders a single
   masked answer line and no note/options.  The replica
   instead searched for the marker as a suffix inside
   one string, trimmed the option part with OCaml
   String.trim, never applied the split in
   request_user_input_lines (so a user_note entry
   rendered as an answer), and masked once per answer.
   Now split_answer takes the entry list, lines apply
   it (a pre-separated note field still renders when
   no user_note entry is present), and secret renders
   one masked line.  Negative probes pin suffix-marker
   non-splitting, untrimmed note, last-note-wins,
   Unicode padding kept verbatim, and secret masking.
   Working spinner, approval overlay and bottom-pane
   semantics untouched. *)
let request_user_input_note_pin =
  let nbsp = "\xc2\xa0" in
  Codex_history_cell_variants.split_answer
    [ "yes"; "user_note:  hi " ]
  = ([ "yes" ], Some " hi ")
  && Codex_history_cell_variants.split_answer
       [ "yes user_note: hi" ]
     = ([ "yes user_note: hi" ], None)
  && Codex_history_cell_variants.split_answer
       [ "user_note: first"; nbsp ^ "opt" ^ nbsp;
         "user_note: second" ]
     = ([ nbsp ^ "opt" ^ nbsp ], Some "second")
  && Codex_history_cell_variants.split_answer [] = ([], None)
  &&
  let lines =
    Codex_history_cell_variants.request_user_input_lines
      { Codex_history_cell_variants.questions =
          [ { Codex_history_cell_variants.question = "q";
              answers = [ "yes"; "user_note: because" ];
              note = None; secret = false };
            { Codex_history_cell_variants.question = "s";
              answers = [ "a"; "user_note: hidden" ];
              note = None; secret = true } ];
        interrupted = false }
  in
  List.mem "      answer: yes" lines
  && List.mem "      note: because" lines
  && not (List.mem "      answer: user_note: because" lines)
  && List.filter (fun l -> l = "      answer: ******") lines
     |> List.length = 1
  && not (List.mem "      note: hidden" lines)

let widget_layout_analytics_feedback_view_pin =
  List.length embodied_entries = 700
  && count_kind "Line" = 327
  && count_kind "Rect" = 290
  && count_kind "Paragraph" = 39
  && count_kind "Constraint" = 29
  && count_kind "Layout" = 11
  && count_kind "Block" = 4
  && count_kind "Alignment" = 0
  && List.length distinct_files = 139
  && count_head "Rect" "new" = 270
  && count_head "Line" "from" = 268
  && count_head "Line" "default" = 56
  && (match embodied_entries with
      | (path, line, kind, head, _) :: _ ->
          path = "src/analytics/activity_chart.rs"
          && line = 96 && kind = "Line" && head = "default"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, kind, head, _ ->
          path = "src/bottom_pane/feedback_view.rs"
          && line = 254 && kind = "Line" && head = "from"
      | exception _ -> false)
  && request_user_input_note_pin
