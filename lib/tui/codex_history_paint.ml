(* History-cell styled painting bodies.
   Upstream: history_cell/*.rs (non-test) at 52baeae: per
   cell fn, the ordered styled-painting lines verbatim
   (Span/Line construction, fg/bg/bold/dim/italic/
   underlined/reversed, prefix/bullet, set_string/set_span/
   set_line into ratatui Buffer) with verbatim wording.
   Cell display order/strings: codex_history_display;
   span/line model: codex_style; cell substrate + diff:
   codex_buffer / codex_buffer_grapheme_diff (grapheme set_stringn).
   ococ reuse: tui_message markdown/diff kernel + mini
   scrollback model at wiring; codex cell painting wording/
   styles are codex surface, transcribed new (lion
   criterion). CONTRACT section 6: no dune dep. *)

(* (file, fn, ordered verbatim painting lines) *)
let paint_bodies : (string * string * string list) list = [
  ("history_cell/activity_details.rs", "lines_after", [
    "lines.insert(/*index*/ 0, HyperlinkLine::from(\"\"));";
  ]);
  ("history_cell/approvals.rs", "new_approval_decision_cell", [
    "\"approved\".bold(),";
    "Span::from(snippet).dim(),";
    "\" this time\".bold(),";
    "\"approved\".bold(),";
    "\" this time\".bold(),";
    "\"approved\".bold(),";
    "Span::from(target).dim(),";
    "\" this time\".bold(),";
    "let snippet = Span::from(exec_snippet(&proposed_execpolicy_amendment.command)).dim();";
    "\"approved\".bold(),";
    "\"approved\".bold(),";
    "Span::from(snippet).dim(),";
    "\" every time this session\".bold(),";
    "\"approved\".bold(),";
    "\" every time this session\".bold(),";
    "\"approved\".bold(),";
    "Span::from(target).dim(),";
    "\" every time this session\".bold(),";
    "\"persisted\".bold(),";
    "Span::from(target).dim(),";
    "\"denied\".bold(),";
    "Span::from(target).dim(),";
    "let snippet = Span::from(snippet).dim();";
    "\"did not approve\".bold(),";
    "\"denied\".bold(),";
    "\"did not approve\".bold(),";
    "vec![\"Request \".into(), \"denied\".bold()]";
    "\"did not approve\".bold(),";
    "Span::from(target).dim(),";
    "\"timed out\".bold(),";
    "Span::from(snippet).dim(),";
    "\"timed out\".bold(),";
    "\"timed out\".bold(),";
    "Span::from(target).dim(),";
    "\"canceled\".bold(),";
    "Span::from(snippet).dim(),";
    "\"canceled\".bold(),";
    "\"canceled\".bold(),";
    "Span::from(target).dim(),";
    "Line::from(summary),";
  ]);
  ("history_cell/approvals.rs", "new_guardian_denied_patch_request", [
    "\"denied\".bold(),";
    "summary.push(Span::from(files[0].clone()).dim());";
    "summary.push(Span::from(files.len().to_string()).dim());";
    "Line::from(summary),";
  ]);
  ("history_cell/approvals.rs", "new_guardian_denied_action_request", [
    "let line = Line::from(vec![";
    "\"denied\".bold(),";
    "Span::from(summary).dim(),";
  ]);
  ("history_cell/approvals.rs", "new_guardian_timed_out_patch_request", [
    "\"timed out\".bold(),";
    "summary.push(Span::from(files[0].clone()).dim());";
    "summary.push(Span::from(files.len().to_string()).dim());";
    "Line::from(summary),";
  ]);
  ("history_cell/approvals.rs", "new_guardian_timed_out_action_request", [
    "let line = Line::from(vec![";
    "\"timed out\".bold(),";
    "Span::from(summary).dim(),";
  ]);
  ("history_cell/approvals.rs", "new_review_status_line", [
    "lines: vec![Line::from(message.fg(accent_color()))],";
  ]);
  ("history_cell/async_questions.rs", "title_ranges", [
    "let Some(after_title) = rest.strip_prefix(title) else {";
    ".strip_prefix(\"- \")";
    ".and_then(|s| s.strip_prefix(&option))";
  ]);
  ("history_cell/async_questions.rs", "render", [
    "let accent = Style::new().fg(accent_color_on(/*background*/ None));";
    "lines.push(HyperlinkLine::default());";
    "lines.extend(prefix_hyperlink_lines(";
    "Span::styled(\"? \", accent),";
    "lines.push(HyperlinkLine::default());";
    "lines.extend(prefix_hyperlink_lines(";
  ]);
  ("history_cell/async_replies.rs", "render", [
    "let surface = history_prompt_style();";
    "let accent = accent_color_on(surface.bg);";
    "lines.push(HyperlinkLine::default().style(surface));";
    "question.push(HyperlinkLine::default());";
    "retain_initial_prefix(&mut caption, \"Re: \");";
    "let caption = prefix_hyperlink_lines(caption, \"↪ \".fg(accent).not_dim(), \"  \".into());";
    "let style = surface.fg(accent).dim().patch(row.line.style);";
    ".map(HyperlinkLine::from)";
    "lines.push(HyperlinkLine::default().style(surface));";
    "lines.extend(prefix_hyperlink_lines(answer, \"  \".into(), \"  \".into()));";
  ]);
  ("history_cell/base.rs", "new", [
    "initial_prefix: impl Into<Line<'static>>,";
    "subsequent_prefix: impl Into<Line<'static>>,";
    "initial_prefix: initial_prefix.into(),";
    "subsequent_prefix: subsequent_prefix.into(),";
  ]);
  ("history_cell/base.rs", "display_hyperlink_lines", [
    ".initial_indent(self.initial_prefix.clone())";
    ".subsequent_indent(self.subsequent_prefix.clone());";
  ]);
  ("history_cell/base.rs", "live_raw_lines", [
    "lines.push(Line::default());";
  ]);
  ("history_cell/base.rs", "compact_hyperlink_lines", [
    "out.push(HyperlinkLine::from(\"\"));";
  ]);
  ("history_cell/base.rs", "display_lines", [
    "out.push(Line::from(\"\"));";
  ]);
  ("history_cell/base.rs", "display_hyperlink_lines", [
    "out.push(HyperlinkLine::from(\"\"));";
  ]);
  ("history_cell/base.rs", "transcript_hyperlink_lines", [
    "out.push(HyperlinkLine::from(\"\"));";
  ]);
  ("history_cell/base.rs", "raw_lines", [
    "out.push(Line::from(\"\"));";
  ]);
  ("history_cell/computer_activity.rs", "preview", [
    "let (prefix, rest, _) = take_prefix_by_width(&normalized, width);";
    "prefix";
    "let (prefix, _, _) = take_prefix_by_width(&normalized, width.saturating_sub(1));";
    "format!(\"{prefix}…\")";
  ]);
  ("history_cell/computer_activity.rs", "error_preview", [
    "text.strip_prefix(\"Script error:\")";
  ]);
  ("history_cell/computer_activity.rs", "compact_hyperlink_lines", [
    "&& let Some(prefix) = line.spans.first_mut()";
    "*prefix = \"  └ \".dim();";
  ]);
  ("history_cell/computer_activity.rs", "display_lines", [
    "let bullet = active";
    ".unwrap_or_else(|| \"•\".dim());";
    "bullet,";
    "label.bold(),";
    "format!(\" · {count} {unit}\").dim(),";
    "&Line::from(header),";
    "let row = if failed { summary.red() } else { summary.dim() };";
    "let prefix = if row_index + 1 == visible && (hidden == 0 || active.is_some()) {";
    "lines.push(vec![prefix.dim(), row].into());";
    "lines.push(vec![\"  └ \".dim(), summary.dim()].into());";
  ]);
  ("history_cell/delivered_prompt.rs", "render_lines", [
    "&[HyperlinkLine::from(self.heading.clone())],";
    ".initial_indent(\"• \".dim().into())";
    "prefix_hyperlink_lines(";
  ]);
  ("history_cell/delivered_prompt.rs", "raw_lines", [
    "std::iter::once(Line::from(self.heading.clone()))";
    ".map(|line| Line::from(line.to_owned())),";
  ]);
  ("history_cell/dynamic.rs", "header", [
    "(\"•\".red().bold(), \"Interrupted\")";
    "DynamicToolCallStatus::InProgress => (\"•\".dim(), \"Calling\"),";
    "DynamicToolCallStatus::Failed => (\"•\".red().bold(), \"Failed\"),";
    "let mut line = Line::from(vec![";
    "verb.bold(),";
    "self.name.clone().fg(accent_color()),";
    "line.push_span(format!(\" · {duration_ms}ms\").dim());";
  ]);
  ("history_cell/dynamic.rs", "output_lines", [
    "Some(output) if output.is_empty() => vec![Line::from(\"(no output)\".dim())],";
    "None => vec![Line::from(\"(output unavailable)\".dim())],";
  ]);
  ("history_cell/dynamic.rs", "compact_hyperlink_lines", [
    "Line::from(text_preview)";
    "format!(\"  … {skip} earlier lines hidden\").dim().into(),";
    "if index == 0 { \"  └ \" } else { \"    \" }.dim(),";
    "lines.push(clipped_line(line.dim(), width));";
  ]);
  ("history_cell/dynamic.rs", "transcript_hyperlink_lines", [
    ".initial_indent(\"  └ \".dim().into())";
  ]);
  ("history_cell/exec.rs", "transcript_hyperlink_lines", [
    "vec![\"• Waited for background terminal\".bold()]";
    "vec![\"↳ \".dim(), \"Interacted with background terminal\".bold()]";
    "header_spans.push(\" · \".dim());";
    "header_spans.push(command.clone().dim());";
    "let header = Line::from(header_spans);";
    ".map(|line| Line::from(line.to_string()))";
    ".initial_indent(Line::from(\"  └ \".dim()))";
    ".subsequent_indent(Line::from(\"    \".dim())),";
  ]);
  ("history_cell/exec.rs", "raw_lines", [
    "out.push(Line::from(format!(";
    "out.push(Line::from(\"Waited for background terminal\"));";
    "out.push(Line::from(format!(";
    "out.push(Line::from(\"Interacted with background terminal\"));";
  ]);
  ("history_cell/exec.rs", "display_lines", [
    "out.push(vec![\"Background terminals\".bold()].into());";
    "out.push(\"  • No background terminals running.\".italic().into());";
    "let prefix = \"  • \";";
    "let prefix_width = display_width(prefix);";
    "if wrap_width <= prefix_width {";
    "out.push(Line::from(prefix.dim()));";
    "let budget = wrap_width.saturating_sub(prefix_width);";
    "let (_, remainder, _) = take_prefix_by_width(&snippet, budget);";
    "let (truncated, _, _) = take_prefix_by_width(&snippet, available);";
    "prefix.dim(),";
    "truncated.fg(accent_color()),";
    "truncation_suffix.dim(),";
    "let (truncated, _, _) = take_prefix_by_width(&snippet, budget);";
    "out.push(vec![prefix.dim(), truncated.fg(accent_color())].into());";
    "let chunk_prefix_first = \"    ↳ \";";
    "let chunk_prefix_next = \"      \";";
    "let chunk_prefix = if idx == 0 {";
    "chunk_prefix_first";
    "chunk_prefix_next";
    "let chunk_prefix_width = display_width(chunk_prefix);";
    "if wrap_width <= chunk_prefix_width {";
    "out.push(Line::from(chunk_prefix.dim()));";
    "let budget = wrap_width.saturating_sub(chunk_prefix_width);";
    "let (truncated, remainder, _) = take_prefix_by_width(chunk, budget);";
    "let (shorter, _, _) = take_prefix_by_width(chunk, available);";
    "vec![chunk_prefix.dim(), shorter.dim(), truncation_suffix.dim()].into(),";
    "out.push(vec![chunk_prefix.dim(), truncated.dim()].into());";
    "if wrap_width <= prefix_width {";
    "out.push(Line::from(prefix.dim()));";
    "let budget = wrap_width.saturating_sub(prefix_width);";
    "let (truncated, _, _) = take_prefix_by_width(&more_text, budget);";
    "out.push(vec![prefix.dim(), truncated.dim()].into());";
  ]);
  ("history_cell/hook_cell.rs", "output_lines", [
    "first_line.spans.insert(/*index*/ 0, \"↳ Hook · \".dim());";
    "hook_completed_bullet(*status),";
  ]);
  ("history_cell/hook_cell.rs", "hook_completed_bullet", [
    "fn hook_completed_bullet(status: HookRunStatus) -> Span<'static> {";
    "HookRunStatus::Completed => \"•\".green().bold(),";
    "HookRunStatus::Blocked | HookRunStatus::Failed | HookRunStatus::Stopped => \"•\".red().bold(),";
  ]);
  ("history_cell/hook_cell.rs", "completed_hook_system_message_uses_dim_provenance_and_hides_context", [
    "assert!(lines[0].spans[0].style.add_modifier.contains(Modifier::DIM));";
    "assert_eq!(lines[0].spans[1].style, Style::default());";
  ]);
  ("history_cell/hook_cell.rs", "unsuccessful_hooks_use_bold_red_bullets_and_actionable_details", [
    "fn unsuccessful_hooks_use_bold_red_bullets_and_actionable_details() {";
    ".add_modifier";
    ".contains(Modifier::BOLD)";
  ]);
  ("history_cell/hook_cell.rs", "completed_stop_hook_multiline_system_message_prefixes_first_line_only", [
    "fn completed_stop_hook_multiline_system_message_prefixes_first_line_only() {";
  ]);
  ("history_cell/mcp.rs", "render_hyperlink_lines", [
    "let bullet = match status {";
    "Some(true) => \"•\".green().bold(),";
    "Some(false) => \"•\".red().bold(),";
    ".unwrap_or_else(|| \"•\".dim()),";
    "Line::from(self.compact_tool_name().fg(accent_color()))";
    "let mut compact_spans = vec![bullet.clone(), \" \".into()];";
    "compact_spans.extend([header_text.bold(), \" \".into()]);";
    "let mut compact_header = Line::from(compact_spans.clone());";
    "lines.push(mcp_header_line(Line::from(compact_spans)));";
    "adaptive_wrap_hyperlink_lines(&[HyperlinkLine::new(invocation_line)], opts);";
    "lines.extend(prefix_hyperlink_lines(";
    "\"  └ \".dim(),";
    "let initial_prefix = if inline_invocation {";
    "\"  └ \".dim()";
    "lines.extend(prefix_hyperlink_lines(";
    "initial_prefix,";
  ]);
  ("history_cell/mcp.rs", "render_detail_lines", [
    "let marker = HyperlinkLine::new(\"Returned image\".dim().into());";
    "preview.push_line(Line::from(segment.dim()));";
    "let line = Line::from(segment.to_owned().dim());";
    "&[HyperlinkLine::new(line)],";
    "preview.push_line(Line::from(segment.dim()));";
    "let line = Line::from(segment.to_owned().dim());";
    "&[HyperlinkLine::new(line)],";
  ]);
  ("history_cell/mcp.rs", "raw_lines", [
    "let mut lines = vec![Line::from(format!(";
    "Err(err) => lines.push(Line::from(format!(\"Error: {err}\"))),";
  ]);
  ("history_cell/mcp.rs", "mcp_header_line", [
    "let mut source = LogicalLineSource::from_line(&Line::from(";
    "source.prefix_bytes = line";
    "let mut line = HyperlinkLine::new(line);";
  ]);
  ("history_cell/mcp.rs", "empty_mcp_output", [
    "let mut docs_line = HyperlinkLine::new(Line::from(\"    See the \"));";
    "\"MCP docs\".underlined(),";
    "HyperlinkLine::new(\"/mcp\".magenta().into()),";
    "HyperlinkLine::from(\"\"),";
    "HyperlinkLine::new(vec![\"🔌  \".into(), \"MCP Tools\".bold()].into()),";
    "HyperlinkLine::from(\"\"),";
    "HyperlinkLine::new(\"  • No MCP servers configured.\".italic().into()),";
    "docs_line.style(Style::default().add_modifier(Modifier::DIM)),";
  ]);
  ("history_cell/mcp.rs", "new_mcp_tools_output_from_statuses", [
    "vec![\"🔌  \".into(), \"MCP Tools\".bold()].into(),";
    "lines.push(\"  • No MCP tools available.\".italic().into());";
    "Some(McpServerConnectionStatus::NotStarted) => (\"not started\", Style::default().dim()),";
    "Some(McpServerConnectionStatus::Disabled) => (\"disabled\", Style::default().dim()),";
    "Some(McpServerConnectionStatus::Cancelled) => (\"cancelled\", Style::default().dim()),";
    "None => (\"unknown\", Style::default().dim()),";
    "\"  • \".set_style(style),";
    "name.bold(),";
    "label.set_style(style),";
    "format!(\" ({count} {unit})\").dim(),";
    "spans.push(format!(\"({})\", resource.uri).dim());";
    "spans.push(format!(\"({})\", template.uri_template).dim());";
    "lines.push(Line::from(\"\"));";
    "lines.push(\"  Use /mcp verbose for tools and resources.\".dim().into());";
  ]);
  ("history_cell/mcp.rs", "display_lines", [
    ".unwrap_or_else(|| \"•\".dim()),";
    "\"Loading MCP inventory\".bold(),";
    "\"…\".dim(),";
  ]);
  ("history_cell/mcp.rs", "raw_lines", [
    "vec![Line::from(\"Loading MCP inventory...\")]";
  ]);
  ("history_cell/mcp.rs", "format_mcp_invocation", [
    "invocation.server.as_str().fg(accent_color()),";
    "invocation.tool.as_str().fg(accent_color()),";
    "args_str.dim(),";
    "invocation_spans.push(format!(\" (environment {environment_id})\").dim());";
  ]);
  ("history_cell/mcp_preview.rs", "compact_mcp_lines", [
    "Some(true) => (\"•\".green().bold(), \"Called\"),";
    "Some(false) => (\"•\".red().bold(), \"Failed\"),";
    ".unwrap_or_else(|| \"•\".dim()),";
    "Line::from(vec![";
    "verb.bold(),";
    "self.compact_tool_name().fg(accent_color()),";
    "let (prefix, rest, _) = take_prefix_by_width(bounded, usize::from(width) + 1);";
    "let mut detail = prefix.to_owned();";
    "Line::from(vec![";
    "if index == 0 { \"  └ \" } else { \"    \" }.dim(),";
    "detail.dim(),";
  ]);
  ("history_cell/mcp_result.rs", "decode_mcp_image", [
    "let base64_data = if let Some(data_url) = data.strip_prefix(\"data:\") {";
  ]);
  ("history_cell/messages.rs", "build_user_message_lines_with_elements", [
    "spans.push(Span::from(segment.to_string()));";
    "spans.push(Span::styled(segment.to_string(), element_style));";
    "spans.push(Span::from(segment.to_string()));";
    "Line::from(line_text.to_string()).style(style)";
    "Line::from(spans).style(style)";
  ]);
  ("history_cell/messages.rs", "user_message_element_style", [
    "style.fg(accent)";
  ]);
  ("history_cell/messages.rs", "display_hyperlink_lines", [
    ".map(HyperlinkLine::resolve_span_styles)";
  ]);
  ("history_cell/messages.rs", "transcript_hyperlink_lines", [
    "let style = history_prompt_style();";
    "let element_style = user_message_element_style(style, accent_color_on(style.bg));";
    ".map(|label| Line::from(label).style(element_style)),";
    "\"› \".red().bold()";
    "\"› \".bold().dim()";
    "prefix_hyperlink_lines(body, marker, \"  \".into()),";
    "let mut lines = vec![HyperlinkLine::new(Line::from(\"\").style(style))];";
    "lines.extend(prefix_hyperlink_lines(";
    "lines.push(HyperlinkLine::new(Line::from(\"\").style(style)));";
    "lines.push(HyperlinkLine::new(Line::from(\"\").style(style)));";
  ]);
  ("history_cell/messages.rs", "raw_lines", [
    "lines.push(Line::from(\"\"));";
    "lines.extend(image_labels.map(Line::from));";
  ]);
  ("history_cell/messages.rs", "wrap_user_message", [
    "let element_style = user_message_element_style(style, accent_color_on(style.bg));";
    ".map(|line| Line::from(line.to_owned()).style(style))";
  ]);
  ("history_cell/messages.rs", "lines", [
    "let summary_style = Style::default().dim().italic();";
    ".map(|span| span.patch_style(summary_style))";
    ".initial_indent(\"• \".dim().into())";
  ]);
  ("history_cell/messages.rs", "transcript_hyperlink_lines", [
    "\"• \".dim().into()";
    "let mut subsequent_indent = Line::from(\"  \");";
    ".extend(crate::insert_history::leading_whitespace_prefix(&line.line).spans);";
  ]);
  ("history_cell/messages.rs", "normalize_whitespace_only_hyperlink_lines", [
    "line.line = Line::default().style(line.line.style);";
    "source.prefix_bytes = 0;";
  ]);
  ("history_cell/messages.rs", "render_lines", [
    "return prefix_hyperlink_lines(";
    "vec![HyperlinkLine::new(Line::default())],";
    "\"• \".dim(),";
    "// \" \" prefix prepended below.";
    "prefix_hyperlink_lines(lines, \"• \".dim(), \"  \".into())";
  ]);
  ("history_cell/messages.rs", "transcript_hyperlink_lines", [
    "let lines = prefix_hyperlink_lines(";
    "\"• \".dim()";
  ]);
  ("history_cell/messages.rs", "split_reasoning_summary_parts", [
    "let header_end = part.strip_prefix(\"**\").and_then(|after_open| {";
    "if let Some(after_open) = content.strip_prefix(\"**\")";
  ]);
  ("history_cell/mod.rs", "raw_lines_from_source", [
    ".map(|line| Line::from(line.to_string()))";
  ]);
  ("history_cell/mod.rs", "plain_lines", [
    "Line::from(text)";
  ]);
  ("history_cell/mod.rs", "render", [
    "let paragraph = HyperlinkParagraph::new(&hyperlink_lines, Style::default());";
  ]);
  ("history_cell/notices.rs", "display_lines", [
    "update_action.command_str().fg(accent_color()),";
    ".fg(accent_color())";
    ".underlined(),";
    "\"✨\\u{200A}\".bold().fg(accent_color()),";
    "\"Update available!\".bold().fg(accent_color()),";
    "format!(\"{CODEX_CLI_VERSION} -> {}\", self.latest_version).bold(),";
    ".fg(accent_color())";
    ".underlined(),";
  ]);
  ("history_cell/notices.rs", "raw_lines", [
    "Line::from(\"Update available!\"),";
    "Line::from(format!(\"{CODEX_CLI_VERSION} -> {}\", self.latest_version)),";
    "Line::from(update_instruction),";
    "Line::from(\"\"),";
    "Line::from(\"See full release notes:\"),";
    "Line::from(\"https://github.com/openai/codex/releases/latest\"),";
  ]);
  ("history_cell/notices.rs", "new_warning_event", [
    "message.set_style(style),";
    "\"⚠ \".set_style(style),";
  ]);
  ("history_cell/notices.rs", "new_server_version_warning", [
    "let mut lines = vec![Line::from(notice.message.set_style(style))];";
    "lines.push(Line::from(";
    "\"Use /daemon to manage the local background server.\".fg(accent_color()),";
    "lines.push(Line::from(";
    "\"Updating may interrupt active or queued work.\".set_style(style),";
    "details: PrefixedWrappedHistoryCell::new(Text::from(lines), \"⚠ \".set_style(style), \"  \"),";
  ]);
  ("history_cell/notices.rs", "display_hyperlink_lines", [
    "let mut lines = vec![HyperlinkLine::new(";
    "vec![\"ⓘ \".fg(accent_color()), self.title.bold()].into(),";
    "let body = Line::from(vec![\"  \".into(), self.message().dim()]);";
    "format!(\"  {label}: \").dim(),";
    "url.fg(accent_color()).underlined(),";
  ]);
  ("history_cell/notices.rs", "raw_lines", [
    "let mut lines = vec![Line::from(self.title), Line::from(self.message())];";
    ".map(|(label, target)| Line::from(format!(\"{label}: {target}\"))),";
  ]);
  ("history_cell/notices.rs", "transcript_lines", [
    "lines.push(vec![\"⚠ \".red().bold(), self.summary.clone().red()].into());";
    "let detail_line = Line::from(details.clone().dim());";
  ]);
  ("history_cell/notices.rs", "raw_lines", [
    "let mut lines = vec![Line::from(self.summary.clone())];";
  ]);
  ("history_cell/notices.rs", "new_info_event", [
    "let mut line = vec![\"• \".dim(), message.into()];";
  ]);
  ("history_cell/notices.rs", "display_lines", [
    "Line::from(\"■ Conversation interrupted - use /feedback if something went wrong\")";
  ]);
  ("history_cell/notices.rs", "new_error_event", [
    "let lines = prefix_lines(Text::from(message).lines, \"■ \".into(), \"\".into())";
    ".map(Line::red)";
  ]);
  ("history_cell/notices.rs", "display_lines", [
    ".unwrap_or_else(|| \"•\".dim()),";
    "\"Generating conversation recap\".bold(),";
    "\"…\".dim(),";
  ]);
  ("history_cell/notices.rs", "raw_lines", [
    "vec![Line::from(\"Generating conversation recap...\")]";
  ]);
  ("history_cell/notices.rs", "display_hyperlink_lines", [
    "body.extend(prefix_lines(";
    "\"Next: \".bold().fg(accent_color()),";
    "let mut body = body.into_iter().map(Line::italic).collect::<Vec<_>>();";
    "let prefix = Line::from(vec![\"  \".into(), \"↳ \".dim(), \"Recap: \".bold()]).italic();";
    "let mut options = if wrap_width <= prefix.width() {";
    "Line::from(vec![\"↳ \".dim(), \"Recap:\".bold()]).italic(),";
    ".subsequent_indent(\" \".repeat(prefix.width()).into())";
    ".initial_indent(prefix)";
    "let line = HyperlinkLine::new(line);";
    "let style = line.line.style.dim();";
  ]);
  ("history_cell/notices.rs", "raw_lines", [
    "let mut lines = vec![Line::from(RECAP_HEADING)];";
  ]);
  ("history_cell/patches.rs", "transcript_hyperlink_lines", [
    "let mut lines = vec![Line::from(\"✘ Failed to apply patch\".magenta().bold()).into()];";
    "span.style = span.style.add_modifier(Modifier::DIM);";
    ".initial_indent(\"  └ \".dim().into())";
  ]);
  ("history_cell/patches.rs", "raw_lines", [
    "let mut lines = vec![Line::from(\"Failed to apply patch\")];";
  ]);
  ("history_cell/patches.rs", "display_lines", [
    "lines.push(Line::from(\"✘ Failed to apply patch\".magenta().bold()));";
    "include_prefix: true,";
  ]);
  ("history_cell/patches.rs", "display_lines", [
    "\"• \".dim(),";
    "\"Viewed image \".bold(),";
    "self.filename.replace(['\\n', '\\r', '\\t'], \" \").dim(),";
  ]);
  ("history_cell/patches.rs", "transcript_hyperlink_lines", [
    "let mut line = HyperlinkLine::new(Line::from(vec![";
    "\"Viewed image \".bold(),";
    "self.path_label.clone().dim(),";
    ".initial_indent(\"• \".dim().into())";
  ]);
  ("history_cell/patches.rs", "raw_lines", [
    "vec![Line::from(format!(\"Viewed image {}\", self.path_label))]";
  ]);
  ("history_cell/patches.rs", "new_image_generation_call", [
    "vec![\"✗ \".red().bold(), \"Image generation failed\".bold()].into()";
    "vec![\"• \".dim(), \"Generated Image:\".bold()].into()";
    "let mut lines: Vec<Line<'static>> = vec![heading, vec![\"  └ \".dim(), detail.dim()].into()];";
    "lines.push(vec![\"  └ \".dim(), \"Saved to: \".dim(), saved_path.into()].into());";
  ]);
  ("history_cell/patches.rs", "compact_hyperlink_lines", [
    "let mut line = HyperlinkLine::from(Line::from(\"  Generated image\".dim()));";
  ]);
  ("history_cell/plans.rs", "render_lines", [
    "HyperlinkLine::new(vec![\"• \".dim(), \"Proposed Plan\".bold()].into()),";
    "HyperlinkLine::new(Line::from(\" \")),";
    "let mut plan_lines = vec![HyperlinkLine::new(Line::from(\" \"))];";
    "body.push(HyperlinkLine::new(Line::from(\"(empty)\".dim().italic())));";
    "plan_lines.extend(prefix_hyperlink_lines(body, \"  \".into(), \"  \".into()));";
    "plan_lines.push(HyperlinkLine::new(Line::from(\" \")));";
  ]);
  ("history_cell/plans.rs", "activity_disclosure", [
    "Line::from(step).width() + 6 > usize::from(width)";
  ]);
  ("history_cell/plans.rs", "compact_hyperlink_lines", [
    "Line::from(vec![";
    "\"• \".dim(),";
    "\"Updated Plan\".bold(),";
    "format!(\" · {completed}/{total} complete\").dim(),";
    "StepStatus::Completed => (\"✔ \", Style::default().crossed_out().dim()),";
    "StepStatus::InProgress => (\"□ \", Style::default().fg(accent_color()).bold()),";
    "StepStatus::Pending => (\"□ \", Style::default().dim()),";
    "Line::from(vec![";
    "if index == 0 { \"  └ \" } else { \"    \" }.dim(),";
    "marker.set_style(style),";
    "step.set_style(style),";
    "Line::from(\"  └ (no steps provided)\".dim()),";
  ]);
  ("history_cell/plans.rs", "display_hyperlink_lines", [
    "let note = HyperlinkLine::new(Line::from(text.to_string().dim().italic()));";
    "StepStatus::Completed => (\"✔ \", Style::default().crossed_out().dim()),";
    "StepStatus::InProgress => (\"□ \", Style::default().fg(accent_color()).bold()),";
    "StepStatus::Pending => (\"□ \", Style::default().dim()),";
    "let step = HyperlinkLine::new(Line::from(text.to_string().set_style(step_style)));";
    "crate::terminal_hyperlinks::retain_initial_prefix(&mut wrapped, box_str);";
    "let mut lines = vec![HyperlinkLine::new(";
    "vec![\"• \".dim(), \"Updated Plan\".bold()].into(),";
    "indented_lines.push(HyperlinkLine::new(Line::from(";
    "\"(no steps provided)\".dim().italic(),";
    "lines.extend(prefix_hyperlink_lines(";
    "\"  └ \".dim(),";
  ]);
  ("history_cell/plans.rs", "raw_lines", [
    "let mut lines = vec![Line::from(\"Updated Plan\")];";
    "lines.push(Line::from(\"(no steps provided)\"));";
    "lines.push(Line::from(format!(\"{status:?}: {step}\")));";
  ]);
  ("history_cell/request_user_input.rs", "display_hyperlink_lines", [
    "let mut header = vec![\"•\".dim(), \" \".into(), \"Questions\".bold()];";
    "header.push(format!(\" {answered}/{total} answered\").dim());";
    "header.push(\" (interrupted)\".fg(accent_color()));";
    "let mut lines = vec![HyperlinkLine::new(header.into())];";
    "let mut question_lines = wrap_with_prefix(";
    "Style::default(),";
    "last.line.spans.push(suffix.dim());";
    "logical.spans.push(suffix.dim());";
    "source.span_style = Style::default();";
    "lines.extend(wrap_with_prefix(";
    "\"    answer: \".dim(),";
    "\"            \".dim(),";
    "Style::default().fg(accent_color()),";
    "lines.extend(wrap_with_prefix(";
    "\"    answer: \".dim(),";
    "\"            \".dim(),";
    "Style::default().fg(accent_color()),";
    "\"    note: \".dim(),";
    "\"          \".dim(),";
    "Style::default().fg(accent_color()),";
    "\"    answer: \".dim(),";
    "\"            \".dim(),";
    "Style::default().fg(accent_color()),";
    "lines.extend(wrap_with_prefix(&note, width, label, continuation, style));";
    "lines.extend(wrap_with_prefix(";
    "\"  ↳ \".fg(accent_color()),";
    "\"    \".dim(),";
    "Style::default().fg(accent_color()),";
  ]);
  ("history_cell/request_user_input.rs", "raw_lines", [
    "let mut lines = vec![Line::from(format!(\"Questions {answered}/{total} answered\"))];";
    "lines.push(Line::from(\"(interrupted)\"));";
    "lines.push(Line::from(question.question.clone()));";
    "lines.push(Line::from(\"answer: ******\"));";
    ".map(|option| Line::from(format!(\"answer: {option}\"))),";
    "lines.push(Line::from(format!(\"note: {note}\")));";
    "lines.push(Line::from(\"(unanswered)\"));";
  ]);
  ("history_cell/request_user_input.rs", "wrap_with_prefix", [
    "fn wrap_with_prefix(";
    "initial_prefix: Span<'static>,";
    "subsequent_prefix: Span<'static>,";
    "let label = initial_prefix.content.trim_start_matches(' ').to_owned();";
    "let line = HyperlinkLine::new(Line::from(Span::from(text.to_string()).set_style(style)));";
    ".initial_indent(Line::from(vec![initial_prefix]))";
    ".subsequent_indent(Line::from(vec![subsequent_prefix]));";
    "crate::terminal_hyperlinks::retain_initial_prefix(&mut wrapped, &label);";
  ]);
  ("history_cell/request_user_input.rs", "split_request_user_input_answer", [
    "if let Some(note_text) = entry.strip_prefix(\"user_note: \") {";
  ]);
  ("history_cell/search.rs", "summary", [
    "let mut line = Line::from(header.bold());";
  ]);
  ("history_cell/search.rs", "display_lines", [
    "let bullet = if self.completed {";
    "\"•\".dim()";
    ".unwrap_or_else(|| \"•\".dim())";
    "let mut line = Line::from(vec![bullet, \" \".into()]);";
  ]);
  ("history_cell/search.rs", "transcript_lines", [
    "PrefixedWrappedHistoryCell::new(self.summary(), vec![\"• \".dim()], \"  \").display_lines(width)";
  ]);
  ("history_cell/search.rs", "transcript_hyperlink_lines", [
    "PrefixedWrappedHistoryCell::new(self.summary(), vec![\"• \".dim()], \"  \")";
  ]);
  ("history_cell/separators.rs", "display_lines", [
    ".map(|line| Line::from(line.into_owned()).dim())";
  ]);
  ("history_cell/separators.rs", "raw_lines", [
    ".map(|label| vec![Line::from(label)])";
  ]);
  ("history_cell/session.rs", "with_border_with_inner_width", [
    "out.push(vec![format!(\"╭{}╮\", \"─\".repeat(border_inner_width)).dim()].into());";
    "spans.push(Span::from(\"│ \").dim());";
    "spans.push(Span::from(\" \".repeat(content_width - used_width)).dim());";
    "spans.push(Span::from(\" │\").dim());";
    "out.push(Line::from(spans));";
    "out.push(vec![format!(\"╰{}╯\", \"─\".repeat(border_inner_width)).dim()].into());";
  ]);
  ("history_cell/session.rs", "codex_title", [
    "\">_ \".fg(accent_color()),";
    "\"OpenAI Codex\".bold(),";
    "format!(\" (v{version})\").dim(),";
  ]);
  ("history_cell/session.rs", "display_hyperlink_lines", [
    "prefix_hyperlink_lines(lines, indent.into(), indent.into())";
  ]);
  ("history_cell/session.rs", "raw_lines", [
    "vec![Line::from(format!(\"Tip: {}\", self.tip))]";
  ]);
  ("history_cell/session.rs", "fullscreen_session_lines", [
    "lines.push(HyperlinkLine::from(\"\"));";
  ]);
  ("history_cell/session.rs", "is_session_history_prefix_cell", [
    "pub(crate) fn is_session_history_prefix_cell(cell: &dyn HistoryCell) -> bool {";
  ]);
  ("history_cell/session.rs", "new_session_info", [
    "\"model changed:\".magenta().bold().into(),";
  ]);
  ("history_cell/session.rs", "getting_started", [
    ".dim()";
    "Line::from(\"\"),";
    "Line::from(vec![";
    "\" - create an AGENTS.md file with instructions for Codex\".dim(),";
    "Line::from(vec![";
    "\" - show current session configuration\".dim(),";
    "Line::from(vec![";
    "\" - choose what Codex is allowed to do\".dim(),";
    "Line::from(vec![";
    "\" - choose what model and reasoning effort to use\".dim(),";
    "Line::from(vec![";
    "\" - review any changes and find issues\".dim(),";
  ]);
  ("history_cell/session.rs", "display_lines", [
    "Line::default(),";
    "Line::from(title),";
    "Line::from(vec![";
    ".dim(),";
    "lines.push(Line::from(vec![";
    "\"  permissions: \".dim(),";
    "\"YOLO mode\".magenta().bold(),";
  ]);
  ("history_cell/session.rs", "raw_lines", [
    "Line::from(format!(\"OpenAI Codex (v{})\", self.version)),";
    "Line::from(format!(";
    "Line::from(format!(";
    "lines.push(Line::from(\"permissions: YOLO mode\"));";
  ]);
  ("history_cell/spoken_artifacts.rs", "annotate_spoken_artifacts", [
    "let start = byte_start.max(source.prefix_bytes);";
    "let end = byte_end.min(source.prefix_bytes + source.range.len());";
    "source.range.start + start - source.prefix_bytes";
    "..source.range.start + end - source.prefix_bytes,";
    "line.line.spans.push(Span::styled(content, style));";
    ".push(Span::styled(content[..start].to_string(), style));";
    "line.line.spans.push(Span::styled(";
    "style.add_modifier(Modifier::UNDERLINED),";
    ".push(Span::styled(content[end..].to_string(), style));";
    "style.add_modifier(Modifier::UNDERLINED)";
    "first.span_modifiers |= Modifier::UNDERLINED;";
  ]);
]

let paint_fn_count = 111

let paint_of_file f =
  List.filter_map
    (fun (file, name, _) -> if file = f then Some name else None)
    paint_bodies

let paint_body name =
  List.find_map
    (fun (_, n, lines) -> if n = name then Some lines else None)
    paint_bodies
