(* Render-style occurrence semantics surface: second
   and final embodied chunk of the census opened in
   round seventy-four (new caliber, own sequence; not
   residual of the closed inline-test, attribute,
   key-code or AppEvent occurrence sequences, and not
   spliced onto their curves).  Census definition: every
   textual occurrence matching regex
   (?<![A-Za-z0-9_])(Style|Span|Modifier|Color)::([A-Za-z_]+)
   in .rs files under upstream codex-rs/tui (src + tests)
   at 52baeae, ordered by path components, then line,
   then column.  Denominator 1,348 occurrences in 218
   files across 45 kind::head pairs (Color 459, Style
   326, Modifier 289, Span 274).  Exclusions, by
   definition: method-chain styling (.fg/.bg/
   .add_modifier/.remove_modifier), Line/Paragraph/
   Layout/Constraint/Rect/Block/Alignment construction,
   and style values built without a named Style/Span/
   Modifier/Color head; textual matches inside comments
   or strings, and same-named local enums (e.g.
   Color::Primary), count as occurrences because the
   caliber is textual, like the AppEvent census.
   This chunk embodies occurrences 701..1,348
   (src/history_cell/spoken_artifacts.rs:108 Span::styled
   .. src/wrapping.rs:1674 Color::Red; Color 208, Span
   174, Style 136, Modifier 130; most frequent
   Style::default 118, Color::Reset 86, Span::from 83)
   across 94 files, each entry carrying source, line,
   kind, head and trimmed source line.  Embodied 1,348,
   residual 0 of 1,348; every one of the 45 kind::head
   pairs exhausted; the render-style occurrence census
   sequence is closed.  No cross-track sums; this ledger
   counts render/style branch occurrences only and says
   nothing about correctness, which the differential
   re-scan verifies.  ococ overlap registered only; no
   replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/history_cell/spoken_artifacts.rs", 108, "Span", "styled", ".push(Span::styled(content[end..].to_string(), style));");
  ("src/history_cell/spoken_artifacts.rs", 150, "Modifier", "UNDERLINED", "style.add_modifier(Modifier::UNDERLINED)");
  ("src/history_cell/spoken_artifacts.rs", 158, "Modifier", "UNDERLINED", "first.span_modifiers |= Modifier::UNDERLINED;");
  ("src/history_cell/tests.rs", 170, "Style", "default", "assert_eq!(line.style, Style::default());");
  ("src/history_cell/tests.rs", 172, "Style", "default", "assert_eq!(span.style, Style::default());");
  ("src/history_cell/tests.rs", 386, "Modifier", "DIM", "vec![Modifier::DIM; 12],");
  ("src/history_cell/tests.rs", 387, "Modifier", "DIM", "vec![Modifier::DIM | Modifier::UNDERLINED; 8],");
  ("src/history_cell/tests.rs", 387, "Modifier", "UNDERLINED", "vec![Modifier::DIM | Modifier::UNDERLINED; 8],");
  ("src/history_cell/tests.rs", 388, "Modifier", "DIM", "vec![Modifier::DIM; 19],");
  ("src/history_cell/tests.rs", 758, "Modifier", "BOLD", "assert!(command.style.add_modifier.contains(Modifier::BOLD));");
  ("src/history_cell/tests.rs", 1194, "Style", "default", "let paragraph = HyperlinkParagraph::new(&lines, Style::default());");
  ("src/inline_visualization_tests.rs", 424, "Style", "new", "assert_eq!(title_span.style, Style::new());");
  ("src/inline_visualization_tests.rs", 432, "Style", "new", "Style::new()");
  ("src/insert_history.rs", 369, "Span", "styled", "spans.push(Span::styled(");
  ("src/insert_history.rs", 479, "Color", "Reset", "let mut fg = Color::Reset;");
  ("src/insert_history.rs", 480, "Color", "Reset", "let mut bg = Color::Reset;");
  ("src/insert_history.rs", 481, "Modifier", "empty", "let mut last_modifier = Modifier::empty();");
  ("src/insert_history.rs", 483, "Modifier", "empty", "let mut modifier = Modifier::empty();");
  ("src/insert_history.rs", 494, "Color", "Reset", "let next_fg = span.style.fg.unwrap_or(Color::Reset);");
  ("src/insert_history.rs", 495, "Color", "Reset", "let next_bg = span.style.bg.unwrap_or(Color::Reset);");
  ("src/insert_history.rs", 686, "Span", "raw", "let mut mixed = HyperlinkLine::new(Line::from(vec![Span::raw(\"  \"), \"A①②③④⑤B\".red()]));");
  ("src/insert_history.rs", 705, "Color", "Red", "assert_eq!(row.line.spans.last().unwrap().style.fg, Some(Color::Red));");
  ("src/insert_history.rs", 778, "Span", "raw", "Span::raw(\"  │ \"),");
  ("src/insert_history.rs", 977, "Color", "Green", "line = line.style(Color::Green);");
  ("src/insert_history.rs", 986, "Color", "Default", "&& cell.fgcolor() != vt100::Color::Default");
  ("src/insert_history.rs", 1015, "Color", "Green", "line = line.style(Color::Green);");
  ("src/insert_history.rs", 1055, "Color", "Default", "cell.fgcolor() != vt100::Color::Default,");
  ("src/insert_history.rs", 1076, "Span", "styled", "Span::styled(\"1. \", ratatui::style::Style::default().fg(Color::LightBlue)),");
  ("src/insert_history.rs", 1076, "Style", "default", "Span::styled(\"1. \", ratatui::style::Style::default().fg(Color::LightBlue)),");
  ("src/insert_history.rs", 1076, "Color", "LightBlue", "Span::styled(\"1. \", ratatui::style::Style::default().fg(Color::LightBlue)),");
  ("src/insert_history.rs", 1077, "Span", "raw", "Span::raw(\"Hello world\"),");
  ("src/insert_history.rs", 1105, "Color", "Default", "cell.fgcolor() != vt100::Color::Default,");
  ("src/insert_history.rs", 1114, "Color", "Default", "vt100::Color::Default,");
  ("src/insert_history.rs", 1164, "Color", "Default", "cell.fgcolor() != vt100::Color::Default,");
  ("src/insert_history.rs", 1173, "Color", "Default", "vt100::Color::Default,");
  ("src/insert_history.rs", 1395, "Color", "Rgb", "assert_eq!(plain.fgcolor(), vt100::Color::Rgb(r, g, b));");
  ("src/insert_history.rs", 1496, "Style", "default", ".map(|line| line.style(ratatui::style::Style::default().bg(Color::Blue)))");
  ("src/insert_history.rs", 1496, "Color", "Blue", ".map(|line| line.style(ratatui::style::Style::default().bg(Color::Blue)))");
  ("src/insert_history.rs", 1546, "Color", "Default", "vt100::Color::Default,");
  ("src/insert_history.rs", 1554, "Color", "Default", "vt100::Color::Default,");
  ("src/key_hint.rs", 336, "Span", "styled", "Span::styled(binding.display_label(), key_hint_style())");
  ("src/key_hint.rs", 342, "Span", "styled", "Span::styled(hint.display_label(), key_hint_style())");
  ("src/key_hint.rs", 354, "Color", "Reset", "_ => Color::Reset,");
  ("src/key_hint.rs", 356, "Style", "default", "Style::default()");
  ("src/key_hint.rs", 366, "Span", "styled", "vec![Span::styled(label.to_owned(), key_hint_style())]");
  ("src/key_hint_label_tests.rs", 56, "Style", "default", "Style::default()");
  ("src/key_hint_label_tests.rs", 57, "Color", "Green", ".fg(Color::Green)");
  ("src/key_hint_label_tests.rs", 72, "Modifier", "BOLD", "vec![(crate::terminal_palette::rgb_color(key_rgb), Modifier::BOLD); keys.len()],");
  ("src/key_hint_label_tests.rs", 78, "Modifier", "empty", ".all(|cell| cell.modifier == Modifier::empty()),");
  ("src/line_truncation.rs", 9, "Style", "default", "span.styled_graphemes(Style::default())");
  ("src/line_truncation.rs", 50, "Style", "default", "for grapheme in span.styled_graphemes(Style::default()) {");
  ("src/line_truncation.rs", 60, "Span", "styled", "spans_out.push(Span::styled(prefix, span.style));");
  ("src/line_truncation.rs", 104, "Span", "styled", "spans.push(Span::styled(\"…\", ellipsis_style));");
  ("src/markdown_render/mermaid.rs", 67, "Style", "default", ".unwrap_or_else(|| Style::default().cyan());");
  ("src/markdown_render/mermaid.rs", 69, "Style", "default", ".unwrap_or_else(|| Style::default().dim());");
  ("src/markdown_render/mermaid.rs", 79, "Style", "default", "Role::Text => Style::default(),");
  ("src/markdown_render/mermaid.rs", 81, "Span", "styled", "Span::styled(span.text, style)");
  ("src/markdown_render/mermaid_tests.rs", 147, "Modifier", "DIM", ".contains(ratatui::style::Modifier::DIM)");
  ("src/markdown_render/question_preview.rs", 32, "Style", "default", "let mut style = Style::default();");
  ("src/markdown_render/question_preview.rs", 59, "Span", "styled", "line.push_span(Span::styled(code.into_string(), style.underlined()))");
  ("src/markdown_render/question_preview.rs", 63, "Span", "styled", "line.push_span(Span::styled(first.to_owned(), style.underlined()));");
  ("src/markdown_render/question_preview.rs", 78, "Span", "styled", "line.push_span(Span::styled(value.replace('\\n', \" \"), style));");
  ("src/markdown_render/table_key_value.rs", 155, "Span", "styled", "out.push(HyperlinkLine::new(Line::from(Span::styled(");
  ("src/markdown_render/table_key_value.rs", 182, "Span", "raw", "label.line.push_span(Span::raw(\" \".repeat(padding)));");
  ("src/markdown_render/table_key_value.rs", 259, "Span", "raw", "label.line.push_span(Span::raw(\" \"));");
  ("src/markdown_render/task_lists.rs", 23, "Span", "from", "context.prefix = vec![Span::from(\" \".repeat(Self::spans_display_width(marker)))];");
  ("src/markdown_render/web_links.rs", 72, "Span", "styled", "spans.push(Span::styled(grapheme.to_owned(), style));");
  ("src/markdown_render/web_links_tests.rs", 33, "Span", "styled", "Span::styled(\"https://example.com/a\", MarkdownStyles::default().link),");
  ("src/markdown_render/web_links_tests.rs", 35, "Span", "styled", "Span::styled(\"https://example.com/b\", MarkdownStyles::default().link),");
  ("src/markdown_render/web_links_tests.rs", 37, "Span", "styled", "Span::styled(\"https://example.com/c\", MarkdownStyles::default().link).bold(),");
  ("src/markdown_render/web_links_tests.rs", 47, "Style", "new", "Style::new().fg(accent_color()).underlined(),");
  ("src/markdown_render/web_links_tests.rs", 114, "Span", "styled", "Span::styled(\"label\", MarkdownStyles::default().link),");
  ("src/markdown_render/web_links_tests.rs", 118, "Span", "styled", "Span::styled(\"label\", MarkdownStyles::default().link),");
  ("src/markdown_render/web_links_tests.rs", 122, "Span", "styled", "Span::styled(\"label\", MarkdownStyles::default().link).bold(),");
  ("src/markdown_render/web_links_tests.rs", 126, "Span", "styled", "Span::styled(\"label\", MarkdownStyles::default().link).italic(),");
  ("src/markdown_render/web_links_tests.rs", 130, "Span", "styled", "Span::styled(\"<b>\", MarkdownStyles::default().link),");
  ("src/markdown_render/web_links_tests.rs", 134, "Span", "styled", "Span::styled(\"https://example.com\", MarkdownStyles::default().link),");
  ("src/markdown_render.rs", 278, "Style", "default", "..Style::default()");
  ("src/markdown_render.rs", 291, "Style", "new", "code: Style::new()");
  ("src/markdown_render.rs", 296, "Style", "new", "strikethrough: Style::new().crossed_out(),");
  ("src/markdown_render.rs", 297, "Style", "new", "ordered_list_marker: Style::new()");
  ("src/markdown_render.rs", 304, "Style", "new", "link: Style::new()");
  ("src/markdown_render.rs", 308, "Style", "new", "blockquote: Style::new()");
  ("src/markdown_render.rs", 727, "Style", "default", "current_line_style: Style::default(),");
  ("src/markdown_render.rs", 887, "Span", "from", "CodeBlockKind::Indented => Some(Span::from(\" \".repeat(4))),");
  ("src/markdown_render.rs", 1059, "Span", "styled", "self.push_line(Line::from(vec![Span::styled(content, heading_style)]));");
  ("src/markdown_render.rs", 1082, "Span", "from", "vec![Span::from(\"> \")],");
  ("src/markdown_render.rs", 1103, "Span", "styled", "self.push_local_link_label_span(Span::styled(line.to_string(), style));");
  ("src/markdown_render.rs", 1168, "Span", "from", "self.push_local_link_label_span(Span::from(code.into_string()).style(self.styles.code));");
  ("src/markdown_render.rs", 1173, "Span", "from", "self.push_span_to_table_cell(Span::from(code.into_string()).style(self.styles.code));");
  ("src/markdown_render.rs", 1178, "Span", "from", "let span = Span::from(code.into_string()).style(self.styles.code);");
  ("src/markdown_render.rs", 1189, "Span", "styled", "self.push_local_link_label_span(Span::styled(line.to_string(), style));");
  ("src/markdown_render.rs", 1203, "Span", "styled", "self.push_span_to_table_cell(Span::styled(line.to_string(), style));");
  ("src/markdown_render.rs", 1220, "Span", "styled", "self.push_span(Span::styled(line.to_string(), style));");
  ("src/markdown_render.rs", 1246, "Span", "styled", "self.push_span_to_table_cell(Span::styled(\" \".to_string(), style));");
  ("src/markdown_render.rs", 1323, "Span", "styled", "None => Some(vec![Span::styled(");
  ("src/markdown_render.rs", 1334, "Span", "styled", "Some(vec![Span::styled(");
  ("src/markdown_render.rs", 1347, "Span", "from", "vec![Span::from(\" \".repeat(indent_len))]");
  ("src/markdown_render.rs", 1789, "Style", "default", "Style::default(),");
  ("src/markdown_render.rs", 2095, "Span", "styled", "HyperlinkLine::new(Line::from(Span::styled(text, style)))");
  ("src/markdown_render.rs", 2136, "Span", "raw", "spans.push(Span::raw(\" \".repeat(TABLE_CELL_PADDING)));");
  ("src/markdown_render.rs", 2150, "Span", "raw", "spans.push(Span::raw(\" \".repeat(left_padding)));");
  ("src/markdown_render.rs", 2165, "Span", "raw", "spans.push(Span::raw(\" \".repeat(right_padding)));");
  ("src/markdown_render.rs", 2169, "Span", "raw", "spans.push(Span::raw(\" \".repeat(TABLE_CELL_PADDING)));");
  ("src/markdown_render.rs", 2173, "Span", "raw", "spans.push(Span::raw(\" \".repeat(TABLE_COLUMN_GAP)));");
  ("src/markdown_render.rs", 2270, "Span", "raw", "let span = Span::raw(std::mem::take(current_text));");
  ("src/markdown_render.rs", 2588, "Span", "styled", "let span = Span::styled(link.destination.clone(), self.styles.link);");
  ("src/markdown_render.rs", 2603, "Span", "styled", "self.push_link_target(Span::styled(display, style), &link.destination, link.source);");
  ("src/markdown_render.rs", 2953, "Span", "styled", "let span = self.style_link_label(Span::styled(text.to_string(), style));");
  ("src/markdown_render.rs", 3150, "Span", "styled", "Span::styled(\"block quote with \", styles.blockquote),");
  ("src/markdown_render.rs", 3151, "Span", "styled", "Span::styled(\"content\", styles.blockquote.patch(styles.strong)),");
  ("src/markdown_render.rs", 3152, "Span", "styled", "Span::styled(\" that should wrap nicely\", styles.blockquote),");
  ("src/markdown_render.rs", 3238, "Color", "Rgb", ".any(|s| matches!(s.style.fg, Some(ratatui::style::Color::Rgb(..))))");
  ("src/markdown_render.rs", 3310, "Style", "default", "Style::default(),");
  ("src/markdown_render_tests.rs", 284, "Span", "from", "Span::from(\"> \"),");
  ("src/markdown_render_tests.rs", 286, "Span", "from", "Span::from(\"first\"),");
  ("src/markdown_render_tests.rs", 290, "Span", "from", "Span::from(\"> \"),");
  ("src/markdown_render_tests.rs", 292, "Span", "from", "Span::from(\"second\"),");
  ("src/markdown_render_tests.rs", 775, "Span", "styled", "Span::styled(\"Inline code\", MarkdownStyles::default().code),");
  ("src/markdown_render_tests.rs", 894, "Style", "new", "assert_eq!(style, Style::new().fg(indexed_color(/*index*/ 16)).bold());");
  ("src/markdown_render_tests.rs", 909, "Style", "new", "Style::new().fg(indexed_color(/*index*/ 242))");
  ("src/markdown_render_tests.rs", 911, "Style", "default", "assert_eq!(span_style(&lines, \"now\"), Style::default());");
  ("src/markdown_render_tests.rs", 949, "Style", "new", "let rgb = Style::new().fg(rgb_color((24, 64, 24)));");
  ("src/markdown_render_tests.rs", 950, "Style", "new", "let indexed = |index| Style::new().fg(indexed_color(index));");
  ("src/markdown_render_tests.rs", 955, "Style", "new", "(None, level, Style::new().fg(Color::Reset).bold()),");
  ("src/markdown_render_tests.rs", 955, "Color", "Reset", "(None, level, Style::new().fg(Color::Reset).bold()),");
  ("src/markdown_render_tests.rs", 976, "Style", "default", "assert_eq!(span_style(&lines, \"normal\"), Style::default());");
  ("src/markdown_render_tests.rs", 1020, "Color", "Rgb", "assert!(matches!(raw.fg, Some(Color::Rgb(..))));");
  ("src/markdown_render_tests.rs", 1026, "Color", "Indexed", "assert!(matches!(header, Some(Color::Indexed(_))));");
  ("src/markdown_render_tests.rs", 1029, "Style", "new", "let code = Style::new().fg(Color::Reset).bold();");
  ("src/markdown_render_tests.rs", 1029, "Color", "Reset", "let code = Style::new().fg(Color::Reset).bold();");
  ("src/markdown_render_tests.rs", 1034, "Style", "new", "Style::new().fg(Color::Reset).underlined()");
  ("src/markdown_render_tests.rs", 1034, "Color", "Reset", "Style::new().fg(Color::Reset).underlined()");
  ("src/markdown_render_tests.rs", 1095, "Span", "styled", "Span::styled(\"src/main.rs\", code_style),");
  ("src/markdown_render_tests.rs", 1096, "Span", "styled", "Span::styled(\"src/lib.rs\", code_style),");
  ("src/markdown_render_tests.rs", 1100, "Style", "new", "assert_eq!(code_style, ratatui::style::Style::new().fg(accent_color()));");
  ("src/markdown_render_tests.rs", 1181, "Span", "styled", "Span::styled(\"code\", MarkdownStyles::default().code),");
  ("src/markdown_render_tests.rs", 1234, "Span", "styled", "Span::styled(");
  ("src/markdown_render_tests.rs", 1251, "Span", "styled", "Span::styled(\"codex\", MarkdownStyles::default().code),");
  ("src/markdown_render_tests.rs", 1255, "Span", "styled", "Span::styled(");
  ("src/markdown_render_tests.rs", 1356, "Span", "styled", "Span::styled(");
  ("src/markdown_render_tests.rs", 1390, "Span", "styled", "Span::styled(\"src/lib.rs\", MarkdownStyles::default().code),");
  ("src/markdown_render_tests.rs", 1416, "Span", "styled", "Span::styled(location, MarkdownStyles::default().code),");
  ("src/markdown_render_tests.rs", 1432, "Span", "styled", "Span::styled(");
  ("src/markdown_render_tests.rs", 1481, "Span", "styled", "Span::styled(");
  ("src/markdown_render_tests.rs", 2147, "Modifier", "BOLD", "assert!(text.lines[0].style.add_modifier.contains(Modifier::BOLD));");
  ("src/markdown_render_tests.rs", 2156, "Modifier", "DIM", ".contains(Modifier::DIM)");
  ("src/markdown_render_tests.rs", 2158, "Modifier", "BOLD", "assert!(!text.lines[2].style.add_modifier.contains(Modifier::BOLD));");
  ("src/markdown_render_tests.rs", 2368, "Modifier", "BOLD", "&& span.style.add_modifier.contains(Modifier::BOLD)");
  ("src/markdown_render_tests.rs", 2374, "Modifier", "UNDERLINED", ".any(|span| span.style.add_modifier.contains(Modifier::UNDERLINED))");
  ("src/markdown_stream.rs", 332, "Color", "LightBlue", ".any(|s| s.style.fg == Some(Color::LightBlue));");
  ("src/markdown_stream.rs", 620, "Color", "LightBlue", "Some(Color::LightBlue),");
  ("src/model_migration.rs", 91, "Span", "from", "let heading_text = Span::from(format!(");
  ("src/multi_agents.rs", 556, "Span", "from", "Span::from(id.to_string())");
  ("src/multi_agents.rs", 558, "Span", "from", "Span::from(\"agent\")");
  ("src/multi_agents.rs", 583, "Span", "from", "vec![Span::from(\" \").dim(), Span::from(details).magenta()]");
  ("src/multi_agents.rs", 583, "Span", "from", "vec![Span::from(\" \").dim(), Span::from(details).magenta()]");
  ("src/multi_agents.rs", 591, "Span", "from", "Some(Line::from(Span::from(truncate_text(");
  ("src/multi_agents.rs", 664, "Span", "from", "CollabAgentStatus::PendingInit => vec![Span::from(\"Pending init\").fg(accent_color())],");
  ("src/multi_agents.rs", 665, "Span", "from", "CollabAgentStatus::Running => vec![Span::from(\"Running\").fg(accent_color()).bold()],");
  ("src/multi_agents.rs", 668, "Span", "from", "CollabAgentStatus::Interrupted => vec![Span::from(\"Interrupted\").yellow()],");
  ("src/multi_agents.rs", 670, "Span", "from", "let mut spans = vec![Span::from(\"Completed\").green()];");
  ("src/multi_agents.rs", 677, "Span", "from", "spans.push(Span::from(\" - \").dim());");
  ("src/multi_agents.rs", 678, "Span", "from", "spans.push(Span::from(message_preview));");
  ("src/multi_agents.rs", 686, "Span", "from", "CollabAgentStatus::Shutdown => vec![Span::from(\"Shutdown\")],");
  ("src/multi_agents.rs", 687, "Span", "from", "CollabAgentStatus::NotFound => vec![Span::from(\"Not found\").red()],");
  ("src/multi_agents.rs", 692, "Span", "from", "let mut spans = vec![Span::from(\"Error\").red()];");
  ("src/multi_agents.rs", 698, "Span", "from", "spans.push(Span::from(\" - \").dim());");
  ("src/multi_agents.rs", 699, "Span", "from", "spans.push(Span::from(error_preview));");
  ("src/multi_agents.rs", 1017, "Modifier", "BOLD", "assert!(title.spans[2].style.add_modifier.contains(Modifier::BOLD));");
  ("src/multi_agents.rs", 1020, "Modifier", "DIM", "assert!(!title.spans[4].style.add_modifier.contains(Modifier::DIM));");
  ("src/multi_agents.rs", 1022, "Color", "Magenta", "assert_eq!(title.spans[6].style.fg, Some(Color::Magenta));");
  ("src/onboarding/auth.rs", 592, "Color", "Cyan", ".fg(Color::Cyan)");
  ("src/onboarding/auth.rs", 593, "Modifier", "DIM", ".add_modifier(Modifier::DIM)");
  ("src/onboarding/auth.rs", 596, "Style", "default", ".style(Style::default().add_modifier(Modifier::DIM))");
  ("src/onboarding/auth.rs", 596, "Modifier", "DIM", ".style(Style::default().add_modifier(Modifier::DIM))");
  ("src/onboarding/auth.rs", 800, "Color", "Green", ".fg(Color::Green)");
  ("src/onboarding/auth.rs", 818, "Color", "Cyan", "\"  Press \".fg(Color::Cyan),");
  ("src/onboarding/auth.rs", 820, "Color", "Cyan", "\" to continue\".fg(Color::Cyan),");
  ("src/onboarding/auth.rs", 833, "Color", "Green", ".fg(Color::Green)");
  ("src/onboarding/auth.rs", 844, "Color", "Green", "\"✓ API key configured\".fg(Color::Green).into(),");
  ("src/onboarding/auth.rs", 896, "Style", "default", ".border_style(Style::default().fg(Color::Cyan)),");
  ("src/onboarding/auth.rs", 896, "Color", "Cyan", ".border_style(Style::default().fg(Color::Cyan)),");
  ("src/onboarding/auth.rs", 1766, "Modifier", "DIM", "vec![Modifier::DIM; 47],");
  ("src/onboarding/auth.rs", 1767, "Modifier", "DIM", "vec![Modifier::DIM | Modifier::UNDERLINED; 10],");
  ("src/onboarding/auth.rs", 1767, "Modifier", "UNDERLINED", "vec![Modifier::DIM | Modifier::UNDERLINED; 10],");
  ("src/onboarding/auth.rs", 1774, "Modifier", "DIM", "vec![Modifier::DIM; 30],");
  ("src/onboarding/auth.rs", 1775, "Modifier", "DIM", "vec![Modifier::DIM | Modifier::UNDERLINED; 25],");
  ("src/onboarding/auth.rs", 1775, "Modifier", "UNDERLINED", "vec![Modifier::DIM | Modifier::UNDERLINED; 25],");
  ("src/onboarding/auth.rs", 1776, "Modifier", "DIM", "vec![Modifier::DIM; 6],");
  ("src/onboarding/auth.rs", 1868, "Color", "Cyan", "cell.fg = Color::Cyan;");
  ("src/onboarding/auth.rs", 1869, "Modifier", "UNDERLINED", "cell.modifier = Modifier::UNDERLINED;");
  ("src/onboarding/auth.rs", 1892, "Color", "Cyan", "cell.fg = Color::Cyan;");
  ("src/onboarding/auth.rs", 1893, "Modifier", "UNDERLINED", "cell.modifier = Modifier::UNDERLINED;");
  ("src/onboarding/onboarding_screen.rs", 490, "Color", "Reset", "let has_style = cell.fg != Color::Reset");
  ("src/onboarding/onboarding_screen.rs", 491, "Color", "Reset", "|| cell.bg != Color::Reset");
  ("src/onboarding/onboarding_screen.rs", 868, "Color", "Reset", "ratatui::crossterm::style::Color::Reset");
  ("src/onboarding/onboarding_screen.rs", 871, "Color", "Reset", "ratatui::crossterm::style::Color::Reset");
  ("src/onboarding/provider_setup.rs", 104, "Span", "raw", "let span = Span::raw(cell.to_owned());");
  ("src/oss_selection.rs", 229, "Color", "Green", "ProviderStatus::Running => (\"● Running\", Color::Green),");
  ("src/oss_selection.rs", 230, "Color", "Red", "ProviderStatus::NotRunning => (\"○ Not running\", Color::Red),");
  ("src/oss_selection.rs", 231, "Color", "Yellow", "ProviderStatus::Unknown => (\"? Unknown\", Color::Yellow),");
  ("src/pager_overlay/transcript.rs", 125, "Span", "from", "Span::from(\"/ \".repeat(area.width as usize / 2))");
  ("src/pager_overlay/transcript_tests.rs", 647, "Modifier", "REVERSED", ".filter(|cell| cell.modifier.contains(ratatui::style::Modifier::REVERSED))");
  ("src/pager_overlay/transcript_tests.rs", 1032, "Modifier", "REVERSED", ".filter(|cell| cell.modifier.contains(ratatui::style::Modifier::REVERSED))");
  ("src/pager_overlay.rs", 148, "Span", "from", "spans.push(Span::from(desc.to_string()));");
  ("src/pager_overlay.rs", 229, "Span", "from", "Span::from(\"/ \".repeat(area.width as usize / 2))");
  ("src/pager_overlay.rs", 282, "Span", "from", "Span::from(\"─\".repeat(sep_rect.width as usize))");
  ("src/pager_overlay.rs", 299, "Span", "from", "Span::from(pct_text)");
  ("src/recap/recap_tests.rs", 276, "Color", "Rgb", "let blue = vt100::Color::Rgb(155, 187, 187);");
  ("src/recap/recap_tests.rs", 277, "Color", "Rgb", "let white = vt100::Color::Rgb(255, 255, 255);");
  ("src/render/highlight.rs", 380, "Style", "default", ".map(|fg| Style::default().fg(fg))");
  ("src/render/highlight.rs", 537, "Color", "Indexed", "/// intentionally constructs `ratatui::style::Color::Indexed`.");
  ("src/render/highlight.rs", 566, "Color", "Rgb", "/// intentionally constructs `ratatui::style::Color::Rgb`.");
  ("src/render/highlight.rs", 587, "Style", "default", "let mut rt_style = Style::default();");
  ("src/render/highlight.rs", 597, "Modifier", "BOLD", "rt_style.add_modifier |= Modifier::BOLD;");
  ("src/render/highlight.rs", 726, "Span", "styled", "spans.push(Span::styled(text.to_string(), convert_style(style)));");
  ("src/render/highlight.rs", 730, "Span", "raw", "spans.push(Span::raw(String::new()));");
  ("src/render/highlight.rs", 951, "Modifier", "empty", "style.fg.is_some() || style.add_modifier != Modifier::empty(),");
  ("src/render/highlight.rs", 966, "Style", "default", "Style::default(),");
  ("src/render/highlight.rs", 1005, "Style", "default", ".any(|span| span.style != Style::default())");
  ("src/render/highlight.rs", 1062, "Modifier", "BOLD", "assert!(rt.add_modifier.contains(Modifier::BOLD));");
  ("src/render/highlight.rs", 1064, "Modifier", "ITALIC", "assert!(!rt.add_modifier.contains(Modifier::ITALIC));");
  ("src/render/highlight.rs", 1065, "Modifier", "UNDERLINED", "assert!(!rt.add_modifier.contains(Modifier::UNDERLINED));");
  ("src/render/highlight.rs", 1090, "Modifier", "UNDERLINED", "!rt.add_modifier.contains(Modifier::UNDERLINED),");
  ("src/rendered_selection.rs", 205, "Span", "styled", "spans.push(Span::styled(");
  ("src/resume_picker.rs", 2884, "Color", "Reset", "style.fg(readable_color_on(Color::Reset, style.bg))");
  ("src/resume_picker.rs", 3237, "Style", "default", "return Style::default()");
  ("src/resume_picker.rs", 3238, "Color", "Reset", ".fg(Color::Reset)");
  ("src/resume_picker.rs", 3239, "Color", "Reset", ".bg(Color::Reset)");
  ("src/resume_picker.rs", 3249, "Style", "default", "Style::default()");
  ("src/resume_picker.rs", 3251, "Color", "Reset", ".fg(readable_color_on(Color::Reset, Some(fill)))");
  ("src/resume_picker.rs", 3463, "Style", "default", "Style::default()");
  ("src/resume_picker.rs", 3533, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED)");
  ("src/resume_picker.rs", 3539, "Color", "Reset", "span.style.fg.unwrap_or(Color::Reset),");
  ("src/resume_picker.rs", 3603, "Style", "default", "Style::default()");
  ("src/resume_picker.rs", 3676, "Style", "default", "return Style::default();");
  ("src/resume_picker.rs", 3683, "Style", "default", "Style::default().bg(best_color(blend(overlay, bg, alpha)))");
  ("src/resume_picker.rs", 4098, "Style", "default", "..Style::default()");
  ("src/resume_picker.rs", 4107, "Style", "default", "Style::default()");
  ("src/resume_picker.rs", 4108, "Color", "Reset", ".fg(readable_color_on(Color::Reset, /*background*/ None))");
  ("src/resume_picker.rs", 4236, "Span", "from", "return vec![Span::from(msg).set_style(secondary_text_style()).italic()].into();");
  ("src/resume_picker_color_tests.rs", 59, "Style", "default", "buffer.set_style(area, Style::default().fg(rgb_color(fg)).bg(rgb_color(bg)));");
  ("src/resume_picker_color_tests.rs", 103, "Modifier", "BOLD", "title_cell.modifier.contains(Modifier::BOLD),");
  ("src/resume_picker_color_tests.rs", 104, "Modifier", "BOLD", "metadata.modifier.contains(Modifier::BOLD),");
  ("src/resume_picker_color_tests.rs", 129, "Style", "default", "Style::default().red().bg(Color::Yellow).dim().reversed(),");
  ("src/resume_picker_color_tests.rs", 129, "Color", "Yellow", "Style::default().red().bg(Color::Yellow).dim().reversed(),");
  ("src/resume_picker_color_tests.rs", 144, "Color", "Reset", "style.fg.unwrap_or(Color::Reset),");
  ("src/resume_picker_color_tests.rs", 145, "Color", "Reset", "style.bg.unwrap_or(Color::Reset),");
  ("src/resume_picker_color_tests.rs", 146, "Modifier", "BOLD", "Modifier::BOLD");
  ("src/resume_picker_color_tests.rs", 213, "Modifier", "DIM", "assert!(!progress[0].modifier.contains(Modifier::DIM));");
  ("src/resume_picker_color_tests.rs", 243, "Style", "default", "let row = Style::default()");
  ("src/resume_picker_color_tests.rs", 244, "Color", "Reset", ".fg(Color::Reset)");
  ("src/resume_picker_color_tests.rs", 245, "Color", "Reset", ".bg(Color::Reset)");
  ("src/resume_picker_color_tests.rs", 259, "Modifier", "REVERSED", "assert!(title.style.add_modifier.contains(Modifier::REVERSED));");
  ("src/resume_picker_color_tests.rs", 333, "Modifier", "DIM", ".all(|cell| !cell.modifier.contains(Modifier::DIM))");
  ("src/shimmer.rs", 60, "Style", "default", "Style::default()");
  ("src/shimmer.rs", 61, "Color", "Rgb", ".fg(Color::Rgb(r, g, b))");
  ("src/shimmer.rs", 62, "Modifier", "BOLD", ".add_modifier(Modifier::BOLD)");
  ("src/shimmer.rs", 67, "Span", "styled", "spans.push(Span::styled(ch.to_string(), style));");
  ("src/shimmer.rs", 75, "Style", "default", "Style::default().add_modifier(Modifier::DIM)");
  ("src/shimmer.rs", 75, "Modifier", "DIM", "Style::default().add_modifier(Modifier::DIM)");
  ("src/shimmer.rs", 77, "Style", "default", "Style::default()");
  ("src/shimmer.rs", 79, "Style", "default", "Style::default().add_modifier(Modifier::BOLD)");
  ("src/shimmer.rs", 79, "Modifier", "BOLD", "Style::default().add_modifier(Modifier::BOLD)");
  ("src/shortcut_help.rs", 42, "Span", "raw", ".map(|entry| Span::raw(&entry.key).width())");
  ("src/sidebar_chooser/file_list.rs", 13, "Style", "default", "(' ', Style::default(), crate::style::secondary_text_style())");
  ("src/sidebar_chooser.rs", 792, "Span", "styled", "let detail = Span::styled(detail, subtitle);");
  ("src/sidebar_chooser.rs", 842, "Style", "default", "let disabled = Style::default().dim();");
  ("src/sidebar_chooser.rs", 941, "Span", "styled", "Span::styled(");
  ("src/sidebar_chooser.rs", 946, "Span", "styled", "Span::styled(\"○\", if selected { style } else { secondary })");
  ("src/sidebar_tab_strip.rs", 129, "Color", "Reset", ".bg(Color::Reset)");
  ("src/sidebar_tab_strip.rs", 135, "Color", "Reset", "rest.fg.unwrap_or(Color::Reset),");
  ("src/sidebar_tab_strip.rs", 138, "Color", "Reset", "let hover = crate::style::hover_style(style(TabState::Absent).fg(Color::Reset));");
  ("src/sidebar_tab_strip.rs", 187, "Color", "Reset", ".bg(Color::Reset)");
  ("src/sidebar_tab_strip.rs", 191, "Color", "Reset", "crate::style::hover_style(normal.fg(Color::Reset))");
  ("src/startup_draft_layout.rs", 57, "Style", "default", "let paragraph = HyperlinkParagraph::new(&lines, Style::default());");
  ("src/startup_draft_layout.rs", 104, "Style", "default", "u16::try_from(HyperlinkParagraph::new(&lines, Style::default()).line_count(width))");
  ("src/startup_draft_tests.rs", 457, "Color", "Reset", "assert_eq!(rows[composer_row][80].bg, Color::Reset);");
  ("src/startup_draft_tests.rs", 462, "Color", "Reset", "assert_eq!(rows[composer_row + 1][80].bg, Color::Reset);");
  ("src/status/card.rs", 393, "Span", "from", "Span::from(total_fmt),");
  ("src/status/card.rs", 394, "Span", "from", "Span::from(\" total \"),");
  ("src/status/card.rs", 395, "Span", "from", "Span::from(\" (\").dim(),");
  ("src/status/card.rs", 396, "Span", "from", "Span::from(input_fmt).dim(),");
  ("src/status/card.rs", 397, "Span", "from", "Span::from(\" input\").dim(),");
  ("src/status/card.rs", 398, "Span", "from", "Span::from(\" + \").dim(),");
  ("src/status/card.rs", 399, "Span", "from", "Span::from(output_fmt).dim(),");
  ("src/status/card.rs", 400, "Span", "from", "Span::from(\" output\").dim(),");
  ("src/status/card.rs", 401, "Span", "from", "Span::from(\")\").dim(),");
  ("src/status/card.rs", 412, "Span", "from", "Span::from(format!(\"{percent}% left\")),");
  ("src/status/card.rs", 413, "Span", "from", "Span::from(\" (\").dim(),");
  ("src/status/card.rs", 414, "Span", "from", "Span::from(used_fmt).dim(),");
  ("src/status/card.rs", 415, "Span", "from", "Span::from(\" used / \").dim(),");
  ("src/status/card.rs", 416, "Span", "from", "Span::from(window_fmt).dim(),");
  ("src/status/card.rs", 417, "Span", "from", "Span::from(\")\").dim(),");
  ("src/status/card.rs", 432, "Span", "from", "vec![Span::from(\"not available for this account\").dim()],");
  ("src/status/card.rs", 442, "Span", "from", "vec![Span::from(if state.refreshing_rate_limits {");
  ("src/status/card.rs", 454, "Span", "from", "vec![Span::from(\"not available for this account\").dim()],");
  ("src/status/card.rs", 460, "Span", "from", "vec![Span::from(if state.refreshing_rate_limits {");
  ("src/status/card.rs", 497, "Span", "from", "Span::from(render_status_limit_progress_bar(percent_remaining)),");
  ("src/status/card.rs", 498, "Span", "from", "Span::from(\" \"),");
  ("src/status/card.rs", 499, "Span", "from", "Span::from(summary.clone()),");
  ("src/status/card.rs", 508, "Span", "from", "vec![Span::from(summary)]");
  ("src/status/card.rs", 517, "Span", "from", "let resets_span = Span::from(reset_text.clone()).dim();");
  ("src/status/card.rs", 519, "Span", "from", "inline_spans.push(Span::from(\" \").dim());");
  ("src/status/card.rs", 536, "Span", "from", "Span::from(wrapped.into_owned()).dim(),");
  ("src/status/card.rs", 554, "Span", "from", ".continuation(vec![Span::from(wrapped.into_owned()).dim()])");
  ("src/status/card.rs", 838, "Span", "from", "let mut model_spans = vec![Span::from(self.model_name.clone())];");
  ("src/status/card.rs", 840, "Span", "from", "model_spans.push(Span::from(\" (\").dim());");
  ("src/status/card.rs", 841, "Span", "from", "model_spans.push(Span::from(self.model_details.join(\", \")).dim());");
  ("src/status/card.rs", 842, "Span", "from", "model_spans.push(Span::from(\")\").dim());");
  ("src/status/card.rs", 859, "Span", "from", ".push(formatter.row(\"Model provider\", vec![Span::from(model_provider.clone())]));");
  ("src/status/card.rs", 863, "Span", "from", "vec![Span::from(directory_value)],");
  ("src/status/card.rs", 867, "Span", "from", ".push(formatter.row(\"Permissions\", vec![Span::from(self.permissions.clone())]));");
  ("src/status/card.rs", 869, "Span", "from", ".push(formatter.row(\"Agents.md\", vec![Span::from(self.agents_summary.clone())]));");
  ("src/status/card.rs", 873, "Span", "from", "session.push(formatter.row(\"Account\", vec![Span::from(account_value)]));");
  ("src/status/card.rs", 877, "Span", "from", ".push(formatter.row(\"ChatGPT workspace\", vec![Span::from(workspace.to_owned())]));");
  ("src/status/card.rs", 881, "Span", "from", "session.push(formatter.row(\"Thread name\", vec![Span::from(thread_name.to_string())]));");
  ("src/status/card.rs", 885, "Span", "from", ".push(formatter.row(\"Collaboration mode\", vec![Span::from(collab_mode.clone())]));");
  ("src/status/card.rs", 888, "Span", "from", "session.push(formatter.row(\"Session\", vec![Span::from(id.clone())]));");
  ("src/status/card.rs", 893, "Span", "from", "session.push(formatter.row(\"Forked from\", vec![Span::from(forked_from.clone())]));");
  ("src/status/format.rs", 122, "Span", "from", "all_spans.push(Span::from(self.value_indent.clone()).dim());");
  ("src/status/format.rs", 198, "Span", "from", "Span::from(buf).dim()");
  ("src/status_indicator_widget.rs", 275, "Span", "from", ".subsequent_indent(Line::from(Span::from(\" \".repeat(prefix_width)).dim()))");
  ("src/streaming/code_fence.rs", 115, "Span", "default", "line.spans.insert(/*index*/ 0, Span::default());");
  ("src/style/contrast.rs", 41, "Style", "default", "let fallback = Style::default()");
  ("src/style/contrast.rs", 42, "Color", "Reset", ".fg(Color::Reset)");
  ("src/style/contrast.rs", 43, "Color", "Reset", ".bg(Color::Reset)");
  ("src/style/contrast.rs", 57, "Color", "Rgb", "Color::Rgb(r, g, b) => Some((r, g, b)),");
  ("src/style/contrast.rs", 58, "Color", "Indexed", "Color::Indexed(index) if index >= 16 => Some(XTERM_COLORS[usize::from(index)]),");
  ("src/style/contrast.rs", 73, "Style", "default", "Style::default()");
  ("src/style/contrast.rs", 124, "Color", "Rgb", "if matches!(span.style.fg, Some(Color::Rgb(..))) {");
  ("src/style/contrast.rs", 129, "Color", "Rgb", "if matches!(fg, Color::Rgb(..))");
  ("src/style/contrast.rs", 156, "Color", "Reset", "let inherited = line.style.fg.filter(|fg| *fg != Color::Reset);");
  ("src/style/contrast.rs", 161, "Color", "Rgb", "let check_indexed = matches!(original, Some(Color::Rgb(..)))");
  ("src/style/contrast.rs", 188, "Color", "Rgb", "let literal = (check_indexed || matches!(span.style.fg, Some(Color::Rgb(..))))");
  ("src/style/contrast.rs", 194, "Color", "Rgb", "if let Some(fg @ Color::Rgb(..)) = span.style.fg {");
  ("src/style/contrast.rs", 209, "Color", "Reset", "span.style.fg = Some(if color == Color::Reset {");
  ("src/style/contrast.rs", 220, "Color", "Indexed", "Some(Color::Indexed(index @ 16..)) => span_colors[usize::from(index)] = true,");
  ("src/style/contrast.rs", 221, "Color", "Rgb", "Some(Color::Rgb(..) | Color::Reset) | None => {}");
  ("src/style/contrast.rs", 221, "Color", "Reset", "Some(Color::Rgb(..) | Color::Reset) | None => {}");
  ("src/style/contrast.rs", 231, "Modifier", "BOLD", "let cue = [Modifier::BOLD, Modifier::UNDERLINED, Modifier::ITALIC]");
  ("src/style/contrast.rs", 231, "Modifier", "UNDERLINED", "let cue = [Modifier::BOLD, Modifier::UNDERLINED, Modifier::ITALIC]");
  ("src/style/contrast.rs", 231, "Modifier", "ITALIC", "let cue = [Modifier::BOLD, Modifier::UNDERLINED, Modifier::ITALIC]");
  ("src/style/contrast.rs", 234, "Modifier", "REVERSED", ".unwrap_or(Modifier::REVERSED | Modifier::UNDERLINED);");
  ("src/style/contrast.rs", 234, "Modifier", "UNDERLINED", ".unwrap_or(Modifier::REVERSED | Modifier::UNDERLINED);");
  ("src/style/contrast.rs", 249, "Color", "Indexed", "matches!(color, Color::Indexed(index) if span_colors[usize::from(index)]);");
  ("src/style/contrast.rs", 251, "Color", "Reset", "|| color == Color::Reset");
  ("src/style/contrast.rs", 262, "Color", "Rgb", "let Color::Rgb(r, g, b) = color else {");
  ("src/style/contrast.rs", 267, "Color", "Reset", "return Color::Reset;");
  ("src/style/contrast.rs", 363, "Color", "Reset", ".map_or(Color::Reset, |(index, _)| indexed_color(index as u8)),");
  ("src/style/contrast.rs", 364, "Color", "Reset", "(Some(_), StdoutColorLevel::Ansi16 | StdoutColorLevel::Unknown) => Color::Reset,");
  ("src/style/contrast_tests.rs", 34, "Color", "Reset", "super::super::painted_prompt_style(Color::Reset),");
  ("src/style/contrast_tests.rs", 35, "Style", "default", "Style::default().bg(Color::Reset)");
  ("src/style/contrast_tests.rs", 35, "Color", "Reset", "Style::default().bg(Color::Reset)");
  ("src/style/contrast_tests.rs", 40, "Style", "default", "assert_eq!(style, Style::default().bg(style.bg.unwrap()));");
  ("src/style/contrast_tests.rs", 45, "Style", "default", "assert_eq!(draft_prompt_style(), Style::default());");
  ("src/style/contrast_tests.rs", 59, "Color", "Rgb", "(StdoutColorLevel::TrueColor, Some(Color::Rgb(r, g, b))) => (r, g, b),");
  ("src/style/contrast_tests.rs", 60, "Color", "Indexed", "(StdoutColorLevel::Ansi256, Some(Color::Indexed(index))) if index >= 16 => {");
  ("src/style/contrast_tests.rs", 70, "Style", "default", "Style::default()");
  ("src/style/contrast_tests.rs", 90, "Style", "default", "buffer.set_style(area, Style::default().dim());");
  ("src/style/contrast_tests.rs", 96, "Color", "Rgb", "Color::Rgb(r, g, b) => (r, g, b),");
  ("src/style/contrast_tests.rs", 97, "Color", "Indexed", "Color::Indexed(index) => XTERM_COLORS[usize::from(index)],");
  ("src/style/contrast_tests.rs", 110, "Modifier", "BOLD", "assert_eq!(cell.modifier, Modifier::BOLD);");
  ("src/style/contrast_tests.rs", 126, "Style", "default", "buffer.set_style(area, Style::default().red().bg(Color::Yellow).dim());");
  ("src/style/contrast_tests.rs", 126, "Color", "Yellow", "buffer.set_style(area, Style::default().red().bg(Color::Yellow).dim());");
  ("src/style/contrast_tests.rs", 134, "Color", "Reset", "Color::Reset,");
  ("src/style/contrast_tests.rs", 135, "Color", "Reset", "Color::Reset,");
  ("src/style/contrast_tests.rs", 136, "Modifier", "BOLD", "Modifier::BOLD | Modifier::REVERSED");
  ("src/style/contrast_tests.rs", 136, "Modifier", "REVERSED", "Modifier::BOLD | Modifier::REVERSED");
  ("src/style/contrast_tests.rs", 159, "Color", "Rgb", "Color::Rgb(r, g, b) => (r, g, b),");
  ("src/style/contrast_tests.rs", 160, "Color", "Indexed", "Color::Indexed(index) => XTERM_COLORS[usize::from(index)],");
  ("src/style/contrast_tests.rs", 188, "Color", "Rgb", "Color::Rgb(r, g, b) => (r, g, b),");
  ("src/style/contrast_tests.rs", 189, "Color", "Indexed", "Color::Indexed(index) => XTERM_COLORS[usize::from(index)],");
  ("src/style/contrast_tests.rs", 225, "Color", "Reset", "assert_eq!(expected[0][2..], [Color::Reset, Color::Reset]);");
  ("src/style/contrast_tests.rs", 225, "Color", "Reset", "assert_eq!(expected[0][2..], [Color::Reset, Color::Reset]);");
  ("src/style.rs", 36, "Color", "Blue", "(\"●\", (0x3b, 0x82, 0xf6), Color::Blue)");
  ("src/style.rs", 38, "Color", "DarkGray", "(\"○\", (128, 128, 128), Color::DarkGray)");
  ("src/style.rs", 46, "Modifier", "REVERSED", "let style = if row.add_modifier.contains(Modifier::REVERSED) {");
  ("src/style.rs", 51, "Span", "styled", "ratatui::text::Span::styled(symbol, style)");
  ("src/style.rs", 73, "Color", "Reset", "(_, StdoutColorLevel::Unknown) => Color::Reset,");
  ("src/style.rs", 74, "Color", "Green", "(StatusTone::Success, _) => Color::Green,");
  ("src/style.rs", 75, "Color", "Red", "(StatusTone::Failure, _) => Color::Red,");
  ("src/style.rs", 77, "Color", "Reset", "(StatusTone::Attention, _) if light || terminal_bg.is_none() => Color::Reset,");
  ("src/style.rs", 78, "Color", "Yellow", "(StatusTone::Attention, _) => Color::Yellow,");
  ("src/style.rs", 80, "Style", "default", "Style::default().fg(color).bold()");
  ("src/style.rs", 101, "Style", "default", "default_bg().map_or_else(Style::default, |bg| {");
  ("src/style.rs", 103, "Style", "default", "Style::default().bg(best_color(blend(");
  ("src/style.rs", 128, "Style", "default", "StdoutColorLevel::TrueColor => Style::default()");
  ("src/style.rs", 131, "Style", "default", "StdoutColorLevel::Ansi256 => Style::default()");
  ("src/style.rs", 134, "Style", "default", "StdoutColorLevel::Ansi16 | StdoutColorLevel::Unknown => Style::default(),");
  ("src/style.rs", 155, "Color", "Rgb", "if let Some(Color::Rgb(r, g, b)) = style.fg {");
  ("src/style.rs", 177, "Color", "Reset", "if accent == Color::Reset {");
  ("src/style.rs", 184, "Color", "Reset", "readable_color_on(Color::Reset, background)");
  ("src/style.rs", 192, "Color", "Reset", "None | Some(Color::Reset) => default_bg(),");
  ("src/style.rs", 199, "Color", "Rgb", "Color::Rgb(r, g, b) => Some((r, g, b)),");
  ("src/style.rs", 200, "Color", "Indexed", "Color::Indexed(index) if index >= 16 => {");
  ("src/style.rs", 210, "Color", "Rgb", "Color::Rgb(r, g, b) => Some((r, g, b)),");
  ("src/style.rs", 211, "Color", "Indexed", "Color::Indexed(index) if index >= 16 => {");
  ("src/style.rs", 214, "Color", "Reset", "Color::Reset => default_fg(),");
  ("src/style.rs", 217, "Color", "Reset", "preferred.map_or(Color::Reset, |preferred| {");
  ("src/style.rs", 230, "Color", "Reset", ".map_or(Color::Reset, |(fg, bg)| {");
  ("src/style.rs", 233, "Style", "default", "Style::default()");
  ("src/style.rs", 241, "Style", "default", "let base = Style::default().not_bold().not_reversed().not_underlined();");
  ("src/style.rs", 243, "Color", "Reset", "return base.fg(Color::Reset).bg(Color::Reset).dim();");
  ("src/style.rs", 243, "Color", "Reset", "return base.fg(Color::Reset).bg(Color::Reset).dim();");
  ("src/style.rs", 246, "Color", "Reset", "let foreground = default_fg().map_or(Color::Reset, |fg| {");
  ("src/style.rs", 262, "Color", "Reset", "if fill == Color::Reset || Some(fill) == style.bg {");
  ("src/style.rs", 266, "Color", "Reset", "style.fg.unwrap_or(Color::Reset),");
  ("src/style.rs", 290, "Color", "Rgb", "Color::Rgb(r, g, b) => Some((r, g, b)),");
  ("src/style.rs", 291, "Color", "Indexed", "Color::Indexed(index) => {");
  ("src/style.rs", 311, "Style", "default", "Style::default()");
  ("src/style.rs", 313, "Modifier", "DIM", ".remove_modifier(ratatui::style::Modifier::DIM)");
  ("src/style.rs", 323, "Style", "default", "Some(bg) => Style::default().bg(user_message_bg(bg)),");
  ("src/style.rs", 324, "Style", "default", "None => Style::default(),");
  ("src/style.rs", 330, "Style", "default", "let style = Style::default().bg(background);");
  ("src/style.rs", 331, "Color", "Reset", "if background != Color::Reset");
  ("src/style.rs", 342, "Style", "default", "Some(bg) => Style::default().bg(proposed_plan_bg(bg)),");
  ("src/style.rs", 343, "Style", "default", "None => Style::default(),");
  ("src/style.rs", 349, "Style", "default", "Style::default().fg(accent_color_for(terminal_bg)).bold()");
  ("src/style.rs", 367, "Style", "default", "return Style::default().dim();");
  ("src/style.rs", 371, "Style", "default", "StdoutColorLevel::TrueColor => Style::default().fg(rgb_color(separator_rgb)),");
  ("src/style.rs", 372, "Style", "default", "StdoutColorLevel::Ansi256 => Style::default().fg(best_color(separator_rgb)),");
  ("src/style.rs", 373, "Style", "default", "StdoutColorLevel::Ansi16 | StdoutColorLevel::Unknown => Style::default().dim(),");
  ("src/style.rs", 410, "Color", "Green", "(StatusTone::Success, Color::Green),");
  ("src/style.rs", 411, "Color", "Reset", "(StatusTone::Attention, Color::Reset),");
  ("src/style.rs", 412, "Color", "Red", "(StatusTone::Failure, Color::Red),");
  ("src/style.rs", 416, "Style", "default", "Style::default().fg(color).bold(),");
  ("src/style.rs", 423, "Style", "default", "Style::default().fg(Color::Yellow).bold(),");
  ("src/style.rs", 423, "Color", "Yellow", "Style::default().fg(Color::Yellow).bold(),");
  ("src/style.rs", 428, "Style", "default", "Style::default().fg(Color::Reset).bold(),");
  ("src/style.rs", 428, "Color", "Reset", "Style::default().fg(Color::Reset).bold(),");
  ("src/style.rs", 436, "Color", "Green", "(StatusTone::Success, Color::Green, Color::Green),");
  ("src/style.rs", 436, "Color", "Green", "(StatusTone::Success, Color::Green, Color::Green),");
  ("src/style.rs", 437, "Color", "Reset", "(StatusTone::Attention, Color::Reset, Color::Yellow),");
  ("src/style.rs", 437, "Color", "Yellow", "(StatusTone::Attention, Color::Reset, Color::Yellow),");
  ("src/style.rs", 438, "Color", "Red", "(StatusTone::Failure, Color::Red, Color::Red),");
  ("src/style.rs", 438, "Color", "Red", "(StatusTone::Failure, Color::Red, Color::Red),");
  ("src/style.rs", 443, "Style", "default", "Style::default().fg(expected).bold()");
  ("src/style.rs", 447, "Style", "default", "Style::default().fg(Color::Reset).bold()");
  ("src/style.rs", 447, "Color", "Reset", "Style::default().fg(Color::Reset).bold()");
  ("src/style.rs", 485, "Color", "Reset", "\"1\" => (StdoutColorLevel::Ansi16, Color::Reset),");
  ("src/style.rs", 486, "Color", "Reset", "\"0\" => (StdoutColorLevel::Unknown, Color::Reset),");
  ("src/style.rs", 494, "Style", "default", "Style::default().fg(expected_foreground).bold()");
  ("src/style.rs", 532, "Style", "default", "let expected = Style::default().dim();");
  ("src/summary_shimmer.rs", 41, "Span", "styled", "return vec![Span::styled(text.to_owned(), Style::default().dim())];");
  ("src/summary_shimmer.rs", 41, "Style", "default", "return vec![Span::styled(text.to_owned(), Style::default().dim())];");
  ("src/summary_shimmer.rs", 47, "Style", "default", "let style = Style::default().fg(rgb_color(blend(fg, bg, alpha as f32)));");
  ("src/summary_shimmer.rs", 48, "Span", "styled", "return vec![Span::styled(outgoing.clone(), style)];");
  ("src/summary_shimmer.rs", 54, "Span", "raw", "let width = span_width(&Span::raw(text)).min(columns) as f64;");
  ("src/summary_shimmer.rs", 79, "Style", "default", "let style = Style::default().fg(rgb_color(blend(fg, bg, alpha)));");
  ("src/summary_shimmer.rs", 80, "Span", "styled", "Span::styled(content, style)");
  ("src/summary_shimmer_tests.rs", 15, "Color", "Rgb", "Some(ratatui::style::Color::Rgb(level, _, _)) => level,");
  ("src/summary_shimmer_tests.rs", 148, "Span", "styled", "Span::styled(");
  ("src/summary_shimmer_tests.rs", 150, "Style", "default", "Style::default().fg(rgb_color((level, level, level))),");
  ("src/summary_shimmer_tests.rs", 178, "Span", "from", "vec![Span::from(text.to_owned())]");
  ("src/terminal_capabilities/terminal_probe.rs", 979, "Color", "from_osc_rgb", "match crossterm::style::Color::from_osc_rgb(payload)? {");
  ("src/terminal_capabilities/terminal_probe.rs", 980, "Color", "Rgb", "crossterm::style::Color::Rgb { r, g, b } => Some((r, g, b)),");
  ("src/terminal_hyperlinks/paragraph.rs", 30, "Style", "default", "HyperlinkParagraph::new(&self.0, Style::default()).render(area, buf);");
  ("src/terminal_hyperlinks/paragraph.rs", 34, "Style", "default", "HyperlinkParagraph::new(&self.0, Style::default()).line_count(width) as u16");
  ("src/terminal_hyperlinks/source.rs", 65, "Style", "default", "styles: vec![(0..end, Style::default())].into(),");
  ("src/terminal_hyperlinks/source.rs", 66, "Modifier", "empty", "span_modifiers: Modifier::empty(),");
  ("src/terminal_hyperlinks/source.rs", 67, "Style", "default", "line_style: Style::default(),");
  ("src/terminal_hyperlinks/source.rs", 68, "Style", "default", "span_style: Style::default(),");
  ("src/terminal_hyperlinks/source.rs", 108, "Span", "styled", "Span::styled(");
  ("src/terminal_hyperlinks.rs", 633, "Style", "default", "source.line_style = ratatui::style::Style::default();");
  ("src/terminal_hyperlinks.rs", 634, "Style", "default", "source.span_style = ratatui::style::Style::default();");
  ("src/terminal_hyperlinks.rs", 722, "Style", "default", "if logical.line_style != ratatui::style::Style::default() {");
  ("src/terminal_hyperlinks.rs", 1127, "Span", "styled", "out.push(Span::styled(content.to_string(), style));");
  ("src/terminal_hyperlinks.rs", 1223, "Color", "Cyan", "cell.fg == Color::Cyan && cell.modifier.contains(Modifier::UNDERLINED)");
  ("src/terminal_hyperlinks.rs", 1223, "Modifier", "UNDERLINED", "cell.fg == Color::Cyan && cell.modifier.contains(Modifier::UNDERLINED)");
  ("src/terminal_hyperlinks.rs", 1229, "Modifier", "UNDERLINED", "cell.modifier.contains(Modifier::UNDERLINED)");
  ("src/terminal_hyperlinks.rs", 1367, "Span", "from", "vec![Span::from(osc8_hyperlink(destination, destination))]");
  ("src/terminal_hyperlinks.rs", 1371, "Span", "from", "vec![Span::from(\"not linked\")]");
  ("src/terminal_hyperlinks.rs", 1455, "Style", "default", "HyperlinkParagraph::new(&[line], Style::default()).render(area, &mut buf);");
  ("src/terminal_hyperlinks.rs", 1493, "Style", "default", "HyperlinkParagraph::new(&lines, Style::default())");
  ("src/terminal_hyperlinks.rs", 1656, "Style", "default", "Style::default().add_modifier(Modifier::UNDERLINED),");
  ("src/terminal_hyperlinks.rs", 1656, "Modifier", "UNDERLINED", "Style::default().add_modifier(Modifier::UNDERLINED),");
  ("src/terminal_hyperlinks.rs", 1700, "Span", "from", "vec![Span::from(format!(");
  ("src/terminal_hyperlinks_tests.rs", 65, "Span", "from", "vec![Span::from(format!(");
  ("src/terminal_palette.rs", 8, "Color", "Rgb", "Color::Rgb(r, g, b)");
  ("src/terminal_palette.rs", 13, "Color", "Indexed", "Color::Indexed(index)");
  ("src/terminal_palette.rs", 44, "Color", "default", ".map_or_else(Color::default, |(i, _)| indexed_color(i as u8)),");
  ("src/terminal_palette.rs", 45, "Color", "default", "StdoutColorLevel::Ansi16 | StdoutColorLevel::Unknown => Color::default(),");
  ("src/terminal_palette.rs", 517, "Color", "Reset", "Color::Reset");
  ("src/theme_picker_model_tests.rs", 70, "Color", "Reset", ".all(|cell| cell.bg == ratatui::style::Color::Reset)");
  ("src/thread_color.rs", 78, "Color", "Reset", ".unwrap_or(Color::Reset)");
  ("src/thread_color_tests.rs", 69, "Color", "Reset", "Color::Reset");
  ("src/thread_label.rs", 31, "Span", "raw", "span_width(&Span::raw(self.prefix()))");
  ("src/tool_output.rs", 86, "Span", "styled", "bounded.push_span(Span::styled(prefix.to_owned(), span.style));");
  ("src/transcript_view/composer_gap.rs", 118, "Style", "default", "HyperlinkParagraph::new(std::slice::from_ref(hint), Style::default())");
  ("src/transcript_view/copy_mode_tests.rs", 74, "Modifier", "REVERSED", ".any(|cell| cell.modifier.contains(ratatui::style::Modifier::REVERSED))");
  ("src/transcript_view/copy_on_select_tests.rs", 73, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED)");
  ("src/transcript_view/copy_on_select_tests.rs", 124, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED)");
  ("src/transcript_view/diff_source_tests.rs", 56, "Style", "default", "HyperlinkParagraph::new(&lines, Style::default()).render(area, &mut expected);");
  ("src/transcript_view/disclosure.rs", 188, "Style", "default", "Style::default()");
  ("src/transcript_view/disclosure.rs", 191, "Modifier", "DIM", ".remove_modifier(Modifier::DIM),");
  ("src/transcript_view/disclosure.rs", 196, "Style", "default", "Style::default()");
  ("src/transcript_view/disclosure.rs", 201, "Style", "default", "buf.set_style(area, Style::default().underlined());");
  ("src/transcript_view/document.rs", 34, "Color", "Rgb", "Some(Color::Rgb(r, g, b)) => Some((r, g, b)),");
  ("src/transcript_view/document.rs", 44, "Color", "Reset", "if matches!(style.bg, None | Some(Color::Reset)) {");
  ("src/transcript_view/document.rs", 118, "Color", "Reset", "&& cell.fg == Color::Reset");
  ("src/transcript_view/document.rs", 133, "Modifier", "REVERSED", "cell.set_style(if style.add_modifier.contains(Modifier::REVERSED) {");
  ("src/transcript_view/dot_navigation.rs", 106, "Style", "default", "ratatui::style::Style::default().add_modifier(ratatui::style::Modifier::DIM),");
  ("src/transcript_view/dot_navigation.rs", 106, "Modifier", "DIM", "ratatui::style::Style::default().add_modifier(ratatui::style::Modifier::DIM),");
  ("src/transcript_view/dot_navigation.rs", 635, "Style", "default", "let rail_style = ratatui::style::Style::default()");
  ("src/transcript_view/dot_navigation.rs", 672, "Color", "Reset", "let badge = rail_style.bg(ratatui::style::Color::Reset).reversed();");
  ("src/transcript_view/input_tests.rs", 371, "Modifier", "REVERSED", "if cell.modifier.contains(Modifier::REVERSED) {");
  ("src/transcript_view/input_tests.rs", 373, "Modifier", "BOLD", "} else if cell.modifier.contains(Modifier::BOLD) && view.raw_link_at(point).is_some() {");
  ("src/transcript_view/input_tests.rs", 464, "Modifier", "UNDERLINED", "if cell.modifier.contains(Modifier::UNDERLINED) {");
  ("src/transcript_view/input_tests.rs", 650, "Modifier", "REVERSED", "hovered[find_hit].modifier.insert(Modifier::REVERSED);");
  ("src/transcript_view/input_tests.rs", 654, "Modifier", "UNDERLINED", "hovered[point].modifier.contains(Modifier::UNDERLINED),");
  ("src/transcript_view/input_tests.rs", 655, "Modifier", "REVERSED", "hovered[point].modifier.contains(Modifier::REVERSED),");
  ("src/transcript_view/input_tests.rs", 998, "Modifier", "REVERSED", "let focused = highlight[(x, y)].modifier.contains(Modifier::REVERSED);");
  ("src/transcript_view/markdown_copy_tests.rs", 369, "Modifier", "BOLD", "assert!(tail.style.add_modifier.contains(Modifier::BOLD));");
  ("src/transcript_view/prompt_header_tests.rs", 204, "Modifier", "REVERSED", ".filter(|cell| cell.modifier.contains(Modifier::REVERSED))");
  ("src/transcript_view/prompt_style_tests.rs", 19, "Style", "default", "let style = Style::default().green().on_dark_gray().italic();");
  ("src/transcript_view/prompt_style_tests.rs", 112, "Style", "default", "let style = Style::default().on_dark_gray();");
  ("src/transcript_view/search_footer.rs", 38, "Span", "styled", "spans.push(Span::styled(cell.symbol().to_string(), cell.style()));");
  ("src/transcript_view/search_tests.rs", 425, "Color", "Reset", "assert_ne!(background, ratatui::style::Color::Reset);");
  ("src/transcript_view/search_tests.rs", 1119, "Modifier", "REVERSED", "assert!(buffer[(0, 0)].modifier.contains(Modifier::REVERSED));");
  ("src/transcript_view/search_tests.rs", 1382, "Modifier", "REVERSED", ".map(|column| buffer[(column, 1)].modifier.contains(Modifier::REVERSED))");
  ("src/transcript_view/search_tests.rs", 2094, "Modifier", "REVERSED", "assert!(buffer[(7, 1)].modifier.contains(Modifier::REVERSED));");
  ("src/transcript_view/select_mode_tests.rs", 1264, "Modifier", "BOLD", "if cell.modifier.contains(Modifier::BOLD | Modifier::REVERSED) {");
  ("src/transcript_view/select_mode_tests.rs", 1264, "Modifier", "REVERSED", "if cell.modifier.contains(Modifier::BOLD | Modifier::REVERSED) {");
  ("src/transcript_view/select_mode_tests.rs", 1266, "Modifier", "REVERSED", "} else if cell.modifier.contains(Modifier::REVERSED) {");
  ("src/transcript_view/select_mode_tests.rs", 1564, "Modifier", "REVERSED", ".filter(|c| c.modifier.contains(ratatui::style::Modifier::REVERSED))");
  ("src/transcript_view/select_mode_tests.rs", 1708, "Modifier", "BOLD", "if span.style.add_modifier.contains(Modifier::BOLD) {");
  ("src/transcript_view/select_mode_tests.rs", 1763, "Modifier", "REVERSED", ".filter(|cell| cell.modifier.contains(ratatui::style::Modifier::REVERSED))");
  ("src/transcript_view/selection_tests.rs", 128, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED)");
  ("src/transcript_view/source_cell_tests.rs", 142, "Style", "default", "HyperlinkParagraph::new(&lines, Style::default()).render(area, &mut expected);");
  ("src/transcript_view/source_cell_tests.rs", 159, "Modifier", "ITALIC", "cell.modifier.remove(Modifier::ITALIC);");
  ("src/transcript_view/source_cell_tests.rs", 311, "Style", "default", "HyperlinkParagraph::new(&[line], Style::default()).render(area, &mut expected);");
  ("src/transcript_view/source_cell_tests.rs", 320, "Style", "default", "HyperlinkParagraph::new(&lines, Style::default()).render(area, &mut expected);");
  ("src/transcript_view/table_copy_tests.rs", 352, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED)");
  ("src/transcript_view/table_copy_tests.rs", 416, "Modifier", "REVERSED", "let selected = buffer[(x, row)].modifier.contains(Modifier::REVERSED);");
  ("src/transcript_view/text.rs", 1089, "Style", "default", "let mut highlight = Style::default().reversed();");
  ("src/transcript_view/text.rs", 1149, "Style", "default", ".set_style(Style::default().add_modifier(Modifier::REVERSED));");
  ("src/transcript_view/text.rs", 1149, "Modifier", "REVERSED", ".set_style(Style::default().add_modifier(Modifier::REVERSED));");
  ("src/transcript_view/text.rs", 1169, "Style", "default", "Style::default().underlined(),");
  ("src/transcript_view/text_logical.rs", 99, "Span", "styled", "Span::styled(");
  ("src/transcript_view/text_tabs.rs", 257, "Span", "styled", ".push(Span::styled(\" \".repeat(width), style));");
  ("src/transcript_view/text_tabs.rs", 275, "Span", "styled", "Span::styled(self.source.text[start..end].to_owned(), *style)");
  ("src/transcript_view/text_tabs.rs", 293, "Span", "raw", "crate::diff_render::wrap_styled_spans(&[Span::raw(text.to_owned())], width)");
  ("src/transcript_view/text_tabs_tests.rs", 62, "Color", "Green", "(Color::Green, Color::Magenta),");
  ("src/transcript_view/text_tabs_tests.rs", 62, "Color", "Magenta", "(Color::Green, Color::Magenta),");
  ("src/transcript_view/text_tabs_tests.rs", 69, "Modifier", "REVERSED", ".contains(Modifier::REVERSED))");
  ("src/transcript_view/text_tabs_tests.rs", 138, "Modifier", "REVERSED", "assert!((0..width).all(|column| buffer[(column, 0)].modifier.contains(Modifier::REVERSED)));");
  ("src/transcript_view/text_tests.rs", 129, "Color", "Cyan", "assert_eq!(buffer[(0, 0)].fg, Color::Cyan);");
  ("src/transcript_view/text_tests.rs", 159, "Modifier", "REVERSED", "let cues = Modifier::REVERSED | Modifier::UNDERLINED;");
  ("src/transcript_view/text_tests.rs", 159, "Modifier", "UNDERLINED", "let cues = Modifier::REVERSED | Modifier::UNDERLINED;");
  ("src/transcript_view/text_tests.rs", 167, "Modifier", "REVERSED", "assert_eq!(found[(column, 0)].modifier & cues, Modifier::REVERSED);");
  ("src/transcript_view/text_tests.rs", 187, "Modifier", "REVERSED", ".map(|column| buffer[(column, 0)].modifier.contains(Modifier::REVERSED))");
  ("src/transcript_view/text_tests.rs", 217, "Modifier", "REVERSED", ".filter(|&(x, y)| buffer[(x, y)].modifier.contains(Modifier::REVERSED))");
  ("src/transcript_view/text_tests.rs", 584, "Modifier", "REVERSED", "assert_eq!(cell.modifier.contains(Modifier::REVERSED), linked);");
  ("src/transcript_view.rs", 686, "Modifier", "REVERSED", "if cell.modifier.contains(Modifier::REVERSED) {");
  ("src/transcript_view.rs", 687, "Modifier", "BOLD", "cell.modifier.toggle(Modifier::BOLD);");
  ("src/transcript_view.rs", 688, "Modifier", "UNDERLINED", "cell.modifier.remove(Modifier::UNDERLINED);");
  ("src/transcript_view.rs", 690, "Modifier", "REVERSED", "cell.modifier.insert(Modifier::REVERSED);");
  ("src/transcript_view_tests.rs", 640, "Modifier", "DIM", ".contains(ratatui::style::Modifier::DIM)");
  ("src/transcript_view_tests.rs", 1620, "Modifier", "REVERSED", "newline.modifier.contains(Modifier::REVERSED),");
  ("src/transcript_view_tests.rs", 1624, "Color", "Red", "Color::Red,");
  ("src/tui/owned_screen_tests.rs", 392, "Style", "default", ".set_string(/*x*/ 25, /*y*/ 3, \"Ask Codex\", Style::default());");
  ("src/tui/palette_source.rs", 189, "Color", "Rgb", "color: Some(Color::Rgb { r, g, b }),");
  ("src/tui_panic_tests.rs", 178, "Style", "default", "frame.buffer_mut().set_string(0, 0, text, Style::default());");
  ("src/turn_tip.rs", 24, "Style", "default", "HyperlinkParagraph::new(std::slice::from_ref(&self.line), Style::default())");
  ("src/ui_tree/render/output_tests.rs", 102, "Style", "default", "cell.set_symbol(\"#\").set_style(Style::default().bold());");
  ("src/ui_tree/render/output_tests.rs", 105, "Style", "reset", "let plain = Style::reset().dim();");
  ("src/ui_tree/render/prepare.rs", 318, "Color", "Primary", "paint.foreground = paint.inline_code.then_some(Color::Primary);");
  ("src/ui_tree/render/prepare.rs", 419, "Modifier", "BOLD", ".remove_modifier(ratatui::style::Modifier::BOLD);");
  ("src/ui_tree/render/text.rs", 49, "Modifier", "UNDERLINED", "style = style.add_modifier(ratatui::style::Modifier::UNDERLINED);");
  ("src/ui_tree/render/text.rs", 227, "Span", "raw", "chunk.width_cells += span_width(&Span::raw(&*text));");
  ("src/ui_tree/render/text.rs", 566, "Span", "raw", "self.width_cells += span_width(&Span::raw(&*text));");
  ("src/ui_tree/render.rs", 507, "Modifier", "BOLD", "Modifier::BOLD,");
  ("src/ui_tree/render.rs", 509, "Modifier", "ITALIC", "(self.italic, Modifier::ITALIC),");
  ("src/ui_tree/render.rs", 510, "Modifier", "UNDERLINED", "(self.underline, Modifier::UNDERLINED),");
  ("src/ui_tree/theme.rs", 102, "Color", "Primary", "BadgeColor::Secondary => match self.resolve(Color::Primary) {");
  ("src/ui_tree/theme.rs", 106, "Color", "Accent", "BadgeColor::Info => match self.resolve(Color::Accent) {");
  ("src/ui_tree/theme.rs", 133, "Style", "default", "let base = Style::default()");
  ("src/ui_tree/theme.rs", 136, "Modifier", "BOLD", ".remove_modifier(ratatui::style::Modifier::BOLD | ratatui::style::Modifier::UNDERLINED);");
  ("src/ui_tree/theme.rs", 136, "Modifier", "UNDERLINED", ".remove_modifier(ratatui::style::Modifier::BOLD | ratatui::style::Modifier::UNDERLINED);");
  ("src/ui_tree/theme.rs", 151, "Color", "Surface", ".or_else(|| style::explicit_rgb(self.resolve(Color::Surface)))");
  ("src/ui_tree/visual_fixture_tests.rs", 528, "Color", "Reset", "if style != (Color::Reset, Color::Reset, Modifier::empty(), None) {");
  ("src/ui_tree/visual_fixture_tests.rs", 528, "Color", "Reset", "if style != (Color::Reset, Color::Reset, Modifier::empty(), None) {");
  ("src/ui_tree/visual_fixture_tests.rs", 528, "Modifier", "empty", "if style != (Color::Reset, Color::Reset, Modifier::empty(), None) {");
  ("src/ui_tree/visual_fixture_tests.rs", 533, "Color", "Reset", "(color != Color::Reset).then(|| color.to_string().to_ascii_lowercase())");
  ("src/ui_tree/visual_fixture_tests.rs", 580, "Style", "default", "buffer.set_string(0, row as u16, text, Style::default());");
  ("src/ui_tree/visual_fixture_tests.rs", 608, "Style", "default", "let mut style = Style::default();");
  ("src/ui_tree/visual_fixture_tests.rs", 616, "Modifier", "from_name", "style = style.add_modifier(Modifier::from_name(modifier).unwrap());");
  ("src/ui_tree/visual_fixture_tests.rs", 707, "Color", "Magenta", "guard[(x, y)].set_symbol(\"#\").set_fg(Color::Magenta);");
  ("src/ui_tree/visual_fixture_tests.rs", 1040, "Style", "default", "expected.set_string(0, 0, &row, Style::default());");
  ("src/ui_tree/visual_fixture_tests.rs", 1051, "Style", "default", "let style = Style::default().fg(Color::Red).add_modifier(Modifier::BOLD);");
  ("src/ui_tree/visual_fixture_tests.rs", 1051, "Color", "Red", "let style = Style::default().fg(Color::Red).add_modifier(Modifier::BOLD);");
  ("src/ui_tree/visual_fixture_tests.rs", 1051, "Modifier", "BOLD", "let style = Style::default().fg(Color::Red).add_modifier(Modifier::BOLD);");
  ("src/ui_tree/visual_fixture_tests.rs", 1118, "Style", "reset", "reused.render(area, theme, &mut plain, Some(Style::reset()));");
  ("src/ui_tree_tests.rs", 188, "Modifier", "BOLD", "assert_eq!(buf[(x, 0)].modifier.contains(Modifier::BOLD), x >= 6);");
  ("src/ui_tree_tests.rs", 249, "Modifier", "BOLD", ".contains(ratatui::style::Modifier::BOLD)");
  ("src/ui_tree_tests.rs", 450, "Color", "Cyan", "assert_eq!((cell.fg, cell.bg), (Color::Cyan, Color::Yellow));");
  ("src/ui_tree_tests.rs", 450, "Color", "Yellow", "assert_eq!((cell.fg, cell.bg), (Color::Cyan, Color::Yellow));");
  ("src/ui_tree_tests.rs", 451, "Modifier", "UNDERLINED", "assert_eq!(cell.modifier, Modifier::UNDERLINED);");
  ("src/ui_tree_tests.rs", 453, "Color", "Blue", "assert_eq!(buf[(4, 0)].bg, Color::Blue);");
  ("src/ui_tree_tests.rs", 455, "Color", "Cyan", "assert_eq!((last.fg, last.bg), (Color::Cyan, Color::Yellow));");
  ("src/ui_tree_tests.rs", 455, "Color", "Yellow", "assert_eq!((last.fg, last.bg), (Color::Cyan, Color::Yellow));");
  ("src/ui_tree_tests.rs", 456, "Modifier", "ITALIC", "assert_eq!(last.modifier, Modifier::ITALIC);");
  ("src/ui_tree_tests.rs", 681, "Color", "Blue", "assert_eq!(buffer[(5, 0)].bg, ratatui::style::Color::Blue);");
  ("src/ui_tree_tests.rs", 714, "Color", "Reset", "let reset = ratatui::style::Color::Reset;");
  ("src/ui_tree_tests.rs", 796, "Color", "BLACK", "..Color::BLACK");
  ("src/ui_tree_tests.rs", 810, "Style", "default", "Style::default()");
  ("src/ui_tree_tests.rs", 858, "Modifier", "BOLD", "(0, \"R\".to_owned(), Modifier::BOLD),");
  ("src/ui_tree_tests.rs", 859, "Modifier", "BOLD", "(1, \"e\\u{301}\".to_owned(), Modifier::BOLD),");
  ("src/ui_tree_tests.rs", 860, "Modifier", "UNDERLINED", "(2, osc8_hyperlink(url, \"👩‍💻\"), Modifier::UNDERLINED),");
  ("src/ui_tree_tests.rs", 861, "Modifier", "UNDERLINED", "(4, \"👩‍💻\".to_owned(), Modifier::UNDERLINED),");
  ("src/ui_tree_tests.rs", 862, "Modifier", "BOLD", "(6, \"\\u{600} \".to_owned(), Modifier::BOLD),");
  ("src/ui_tree_tests.rs", 863, "Modifier", "empty", "(8, \"x\".to_owned(), Modifier::empty()),");
  ("src/ui_tree_tests.rs", 864, "Modifier", "UNDERLINED", "(9, osc8_hyperlink(url, \"त\"), Modifier::UNDERLINED),");
  ("src/ui_tree_tests.rs", 865, "Modifier", "UNDERLINED", "(10, \"क्क\\u{301}\".to_owned(), Modifier::UNDERLINED),");
  ("src/ui_tree_tests.rs", 972, "Color", "Blue", "[Color::Blue, Color::Blue, Color::Reset]");
  ("src/ui_tree_tests.rs", 972, "Color", "Blue", "[Color::Blue, Color::Blue, Color::Reset]");
  ("src/ui_tree_tests.rs", 972, "Color", "Reset", "[Color::Blue, Color::Blue, Color::Reset]");
  ("src/ui_tree_tests.rs", 1082, "Modifier", "BOLD", "assert!(buf[(0, y)].modifier.contains(Modifier::BOLD));");
  ("src/ui_tree_tests.rs", 1293, "Color", "Red", "assert_eq!(buf[(0, 0)].bg, ratatui::style::Color::Red);");
  ("src/ui_tree_tests.rs", 1313, "Color", "Red", "assert_eq!(buf[(x, 0)].bg, ratatui::style::Color::Red);");
  ("src/ui_tree_tests.rs", 1333, "Color", "Red", "assert_eq!(cell.bg, ratatui::style::Color::Red);");
  ("src/ui_tree_tests.rs", 1650, "Color", "Yellow", "assert_eq!(buf[(0, y)].bg, ratatui::style::Color::Yellow);");
  ("src/ui_tree_tests.rs", 1651, "Color", "Reset", "assert_eq!(buf[(1, y)].bg, ratatui::style::Color::Reset);");
  ("src/ui_tree_tests.rs", 1664, "Color", "Red", "assert_eq!(buf[(0, y)].bg, ratatui::style::Color::Red);");
  ("src/ui_tree_tests.rs", 1665, "Color", "Reset", "assert_eq!(buf[(1, y)].bg, ratatui::style::Color::Reset);");
  ("src/ui_tree_tests.rs", 1706, "Color", "Red", "ratatui::style::Color::Red");
  ("src/ui_tree_tests.rs", 1708, "Color", "Reset", "ratatui::style::Color::Reset");
  ("src/ui_tree_tests.rs", 1754, "Color", "Reset", "assert_eq!(colors(\"#03000000\"), (Color::Reset, Color::Reset));");
  ("src/ui_tree_tests.rs", 1754, "Color", "Reset", "assert_eq!(colors(\"#03000000\"), (Color::Reset, Color::Reset));");
  ("src/ui_tree_tests.rs", 1839, "Color", "Red", ".all(|c| c.bg == ratatui::style::Color::Red)");
  ("src/ui_tree_tests.rs", 1881, "Color", "Red", "assert_eq!(buf[(4, 1)].bg, ratatui::style::Color::Red);");
  ("src/ui_tree_tests.rs", 1962, "Modifier", "UNDERLINED", "assert!(linked.modifier.contains(Modifier::UNDERLINED));");
  ("src/ui_tree_tests.rs", 1963, "Modifier", "UNDERLINED", "assert!(!plain.modifier.contains(Modifier::UNDERLINED));");
  ("src/ui_tree_tests.rs", 2195, "Color", "Red", "Color::Red,");
  ("src/ui_tree_tests.rs", 2196, "Color", "Reset", "Color::Reset,");
  ("src/ui_tree_tests.rs", 2197, "Color", "Reset", "Color::Reset,");
  ("src/ui_tree_tests.rs", 2198, "Color", "Reset", "Color::Reset,");
  ("src/ui_tree_tests.rs", 2199, "Color", "Red", "Color::Red");
  ("src/ui_tree_tests.rs", 2280, "Color", "Reset", "if x < 3 { Color::Reset } else { Color::Red }");
  ("src/ui_tree_tests.rs", 2280, "Color", "Red", "if x < 3 { Color::Reset } else { Color::Red }");
  ("src/wrapping.rs", 1033, "Span", "styled", ".map(|span| Span::styled(span.content, line.style.patch(span.style)))");
  ("src/wrapping.rs", 1099, "Span", "styled", ".map(|span| Span::styled(span.content, line.style.patch(span.style)))");
  ("src/wrapping.rs", 1174, "Span", "styled", ".map(|span| Span::styled(span.content, line.style.patch(span.style))),");
  ("src/wrapping.rs", 1563, "Color", "Red", "assert_eq!(out[0].spans[0].style.fg, Some(Color::Red));");
  ("src/wrapping.rs", 1673, "Color", "Red", "assert_eq!(out[0].spans[0].style.fg, Some(Color::Red));");
  ("src/wrapping.rs", 1674, "Color", "Red", "assert_eq!(out[1].spans[0].style.fg, Some(Color::Red));");
  ]

let count_kind kind =
  List.length
    (List.filter (fun (_, _, k, _, _) -> k = kind)
       embodied_entries)

let count_head kind head =
  List.length
    (List.filter
       (fun (_, _, k, h, _) -> k = kind && h = head)
       embodied_entries)

let distinct_files =
  List.sort_uniq String.compare
    (List.map (fun (path, _, _, _, _) -> path)
       embodied_entries)

(* Production deviations fixed this round.
   (1) Codex_interactive_session /goal handling against
   chatwidget/slash_dispatch.rs lines 949 and 1162-1175:
   trimmed = args.trim() is Rust Unicode White_Space trim
   and the control-word match is
   trimmed.to_ascii_lowercase(), but the replica trimmed
   with OCaml String.trim (ASCII whitespace only) and
   matched clear/pause case-sensitively, so an
   NBSP/ideographic-space-only /goal was accepted as a
   goal objective instead of falling through to the
   empty-args usage/status dispatch, Unicode padding
   survived in the objective, and /goal CLEAR or
   /goal Pause set a goal named CLEAR/Pause instead of
   clearing/pausing.  Now the args are trimmed via
   Codex_markdown_table_render.trim_whitespace and the
   control words compare after String.lowercase_ascii.
   (2) Codex_history_cell_variants.proposed_plan_lines
   against history_cell/plans.rs lines 162-168: an empty
   rendered body shows "(empty)"; the replica keyed that
   on OCaml String.trim, so an NBSP/ideographic-space-
   only plan markdown rendered as a blank body instead
   of "(empty)".  Now keyed on the Unicode trim.
   Negative probes pin each (empty-state journey).
   Working spinner, approval overlay and bottom-pane
   semantics untouched. *)
let goal_plan_trim_pin =
  let nbsp = "\xc2\xa0" in
  let ideo = "\xe3\x80\x80" in
  Codex_markdown_table_render.trim_whitespace
    (nbsp ^ ideo)
  = ""
  && String.lowercase_ascii
       (Codex_markdown_table_render.trim_whitespace
          (ideo ^ "CLEAR" ^ nbsp))
     = "clear"
  && String.lowercase_ascii
       (Codex_markdown_table_render.trim_whitespace
          (nbsp ^ "Pause" ^ ideo))
     = "pause"
  && Codex_history_cell_variants.proposed_plan_lines
       { Codex_history_cell_variants.plan_markdown =
           nbsp ^ ideo;
         cwd = "." }
     = [ "\xe2\x80\xa2 Proposed Plan"; "  (empty)" ]

let render_style_spoken_artifacts_wrapping_pin =
  List.length embodied_entries = 648
  && count_kind "Color" = 208
  && count_kind "Span" = 174
  && count_kind "Style" = 136
  && count_kind "Modifier" = 130
  && List.length distinct_files = 94
  && count_head "Style" "default" = 118
  && count_head "Color" "Reset" = 86
  && count_head "Span" "from" = 83
  && (match embodied_entries with
      | (path, line, kind, head, _) :: _ ->
          path = "src/history_cell/spoken_artifacts.rs"
          && line = 108 && kind = "Span" && head = "styled"
      | [] -> false)
  && (match List.nth embodied_entries 647 with
      | path, line, kind, head, _ ->
          path = "src/wrapping.rs" && line = 1674
          && kind = "Color" && head = "Red"
      | exception _ -> false)
  && goal_plan_trim_pin
