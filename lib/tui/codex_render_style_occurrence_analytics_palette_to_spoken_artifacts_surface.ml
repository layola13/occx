(* Render-style occurrence semantics surface: first
   embodied chunk of a new census opened in round
   seventy-four (new caliber, own sequence; not residual
   of the closed inline-test, attribute, key-code or
   AppEvent occurrence sequences, and not spliced onto
   their curves).  Census definition: every textual
   occurrence matching regex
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
   This chunk embodies occurrences 1..700
   (src/analytics/activity_chart/palette.rs:79
   Style::default ..
   src/history_cell/spoken_artifacts.rs:103
   Modifier::UNDERLINED; Color 251, Style 190, Modifier
   159, Span 100; most frequent Style::default 180,
   Color::Reset 62, Span::from 55) across 125 files,
   each entry carrying source, line, kind, head and
   trimmed source line.  Embodied 700, residual 648 of
   1,348; next occurrence
   src/history_cell/spoken_artifacts.rs:108 Span::styled.
   No cross-track sums; this ledger counts render/style
   branch occurrences only and says nothing about
   correctness, which the differential re-scan verifies.
   ococ overlap registered only; no replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/analytics/activity_chart/palette.rs", 79, "Style", "default", "Style::default().fg(best_color_for_level(color, color_level))");
  ("src/analytics/activity_chart/palette.rs", 81, "Style", "default", "let bar_style = Style::default().fg(best_color_for_level(");
  ("src/analytics/activity_chart/palette.rs", 93, "Style", "default", "let empty_style = Style::default().dim();");
  ("src/analytics/activity_chart/palette.rs", 144, "Color", "Rgb", "Color::Rgb(r, g, b) => Some((r, g, b)),");
  ("src/analytics/activity_chart/palette_tests.rs", 38, "Style", "default", "let active_style = Style::default().fg(rgb_color((100, 200, 50))).bold();");
  ("src/analytics/activity_chart/palette_tests.rs", 69, "Style", "default", "let active_style = Style::default().fg(rgb_color((0, 95, 135))).bold();");
  ("src/analytics/activity_chart/palette_tests.rs", 92, "Style", "default", "let active_style = Style::default().fg(Color::Magenta).bold();");
  ("src/analytics/activity_chart/palette_tests.rs", 92, "Color", "Magenta", "let active_style = Style::default().fg(Color::Magenta).bold();");
  ("src/analytics/activity_chart/palette_tests.rs", 100, "Style", "default", "assert_eq!(palette.for_level(/*level*/ 0), Style::default().dim());");
  ("src/analytics/activity_chart/palette_tests.rs", 110, "Style", "default", "let active_style = Style::default().fg(Color::Cyan).bold();");
  ("src/analytics/activity_chart/palette_tests.rs", 110, "Color", "Cyan", "let active_style = Style::default().fg(Color::Cyan).bold();");
  ("src/analytics/activity_chart/palette_tests.rs", 123, "Modifier", "BOLD", ".contains(Modifier::BOLD)");
  ("src/analytics/activity_chart/palette_tests.rs", 132, "Style", "default", "let active_style = Style::default().fg(Color::Blue).bold();");
  ("src/analytics/activity_chart/palette_tests.rs", 132, "Color", "Blue", "let active_style = Style::default().fg(Color::Blue).bold();");
  ("src/analytics/activity_chart/palette_tests.rs", 140, "Style", "default", "assert_eq!(palette.for_level(/*level*/ 0), Style::default().dim());");
  ("src/analytics/activity_chart.rs", 90, "Span", "styled", "spans.push(Span::styled(palette.glyph(view, levels[index]), style));");
  ("src/analytics/activity_chart.rs", 116, "Style", "default", ".unwrap_or_else(|| Style::default().green())");
  ("src/analytics/activity_chart.rs", 120, "Style", "default", "foreground_style_for_scopes(&[\"comment\"]).unwrap_or_else(|| Style::default().dim())");
  ("src/analytics/activity_chart.rs", 127, "Span", "styled", "return Span::styled(");
  ("src/analytics/activity_chart.rs", 136, "Span", "styled", "Span::styled(");
  ("src/analytics/activity_chart.rs", 152, "Span", "styled", "let mut spans = vec![Span::styled(\"   Less \", label_style())];");
  ("src/analytics/activity_chart.rs", 157, "Span", "styled", "spans.push(Span::styled(");
  ("src/analytics/activity_chart.rs", 162, "Span", "styled", "spans.push(Span::styled(\" More\", label_style()));");
  ("src/analytics/activity_chart.rs", 184, "Span", "styled", "return Span::styled(\"   No token activity in the last 12 months\", label_style()).into();");
  ("src/analytics/activity_chart.rs", 187, "Span", "styled", "Span::styled(format!(\"   {lead}\"), label_style()),");
  ("src/analytics/activity_chart.rs", 188, "Span", "styled", "Span::styled(super::data::compact_amount(peak as f64), numeric_style()),");
  ("src/analytics/activity_chart.rs", 214, "Span", "styled", "Span::styled(cells.into_iter().collect::<String>(), label_style()),");
  ("src/analytics/dashboard_tests.rs", 27, "Modifier", "BOLD", "assert!(focused_title.style.add_modifier.contains(Modifier::BOLD));");
  ("src/analytics/plot/annotations.rs", 39, "Style", "default", ".set_style(Style::default().dim());");
  ("src/analytics/plot/annotations.rs", 123, "Style", "default", "let selected = Style::default().bold().not_dim();");
  ("src/analytics/plot/annotations.rs", 130, "Style", "default", "Style::default().dim()");
  ("src/analytics/plot/painting.rs", 91, "Style", "default", "cell.set_style(Style::default().reversed());");
  ("src/analytics/plot/painting.rs", 110, "Style", "default", ".set_style(Style::default().dim());");
  ("src/analytics/plot.rs", 142, "Span", "styled", ".map(|cell| Span::styled(cell.symbol().to_owned(), cell.style()))");
  ("src/analytics/plot_tests.rs", 304, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED),");
  ("src/analytics/styles.rs", 16, "Color", "Cyan", "[Color::Cyan, Color::Magenta, Color::Green, Color::Reset]");
  ("src/analytics/styles.rs", 16, "Color", "Magenta", "[Color::Cyan, Color::Magenta, Color::Green, Color::Reset]");
  ("src/analytics/styles.rs", 16, "Color", "Green", "[Color::Cyan, Color::Magenta, Color::Green, Color::Reset]");
  ("src/analytics/styles.rs", 16, "Color", "Reset", "[Color::Cyan, Color::Magenta, Color::Green, Color::Reset]");
  ("src/analytics/styles.rs", 20, "Span", "styled", "Span::styled(text.into(), accent_style())");
  ("src/analytics/styles.rs", 29, "Style", "default", "return Style::default().dim();");
  ("src/analytics/styles.rs", 33, "Style", "default", "Style::default().fg(best_color(blend(fg, bg, /*alpha*/ 0.70)))");
  ("src/analytics/styles.rs", 35, "Style", "default", "_ => Style::default().dim(),");
  ("src/analytics/styles_tests.rs", 78, "Modifier", "BOLD", "assert!(heading.modifier.contains(Modifier::BOLD));");
  ("src/analytics/styles_tests.rs", 81, "Color", "Reset", "assert_eq!(marker.bg, Color::Reset);");
  ("src/analytics/styles_tests.rs", 82, "Modifier", "BOLD", "assert!(marker.modifier.contains(Modifier::BOLD));");
  ("src/analytics/styles_tests.rs", 93, "Color", "White", "if cell.fg == Color::White {");
  ("src/analytics/styles_tests.rs", 96, "Modifier", "BOLD", "assert_eq!(cell.modifier, Modifier::BOLD);");
  ("src/analytics/styles_tests.rs", 100, "Color", "Rgb", "Color::Rgb(r, g, b) => (r, g, b),");
  ("src/analytics/styles_tests.rs", 101, "Color", "White", "Color::White => (255, 255, 255),");
  ("src/analytics/styles_tests.rs", 102, "Color", "Black", "Color::Black => (0, 0, 0),");
  ("src/analytics/styles_tests.rs", 103, "Color", "Reset", "Color::Reset => colors.fg,");
  ("src/analytics/styles_tests.rs", 107, "Color", "Rgb", "Color::Rgb(r, g, b) => (r, g, b),");
  ("src/analytics/styles_tests.rs", 108, "Color", "White", "Color::White => (255, 255, 255),");
  ("src/analytics/styles_tests.rs", 109, "Color", "Black", "Color::Black => (0, 0, 0),");
  ("src/analytics/styles_tests.rs", 110, "Color", "Reset", "Color::Reset => colors.bg,");
  ("src/app/agent_center/render.rs", 347, "Span", "styled", "Span::styled(glyph, accent_style()),");
  ("src/app/agent_center/render.rs", 349, "Span", "styled", "Span::styled(label, secondary_text_style()),");
  ("src/app/agent_center/render.rs", 371, "Style", "default", ".set_style(Style::default().dim());");
  ("src/app/agent_center/rows.rs", 116, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED)");
  ("src/app/agent_center/rows.rs", 311, "Style", "default", "Style::default().dim()");
  ("src/app/agent_center/rows.rs", 349, "Style", "default", "Style::default()");
  ("src/app/agent_center/rows.rs", 386, "Style", "default", "Style::default()");
  ("src/app/agent_center/rows.rs", 474, "Style", "default", "Style::default()");
  ("src/app/agent_center/rows.rs", 535, "Span", "from", "let prefix = Span::from(prefix);");
  ("src/app/agent_center_tests.rs", 204, "Modifier", "REVERSED", "assert!(label.modifier.contains(ratatui::style::Modifier::REVERSED));");
  ("src/app/agent_center_tests.rs", 277, "Color", "DarkGray", "color: ratatui::style::Color::DarkGray,");
  ("src/app/agent_center_tests.rs", 2132, "Modifier", "BOLD", ".contains(ratatui::style::Modifier::BOLD);");
  ("src/app/agent_message_consolidation.rs", 95, "Style", "default", ".styled_graphemes(Style::default())");
  ("src/app/agent_message_consolidation.rs", 96, "Style", "default", ".eq(line.line.styled_graphemes(Style::default()))");
  ("src/app/agents_overview_view.rs", 544, "Style", "default", "Style::default().fg(crate::thread_color::thread_color(thread_id))");
  ("src/app/agents_overview_view.rs", 546, "Style", "default", "Style::default()");
  ("src/app/agents_overview_view.rs", 744, "Span", "styled", "let title = Line::from(Span::styled(");
  ("src/app/daemon_menu_tests.rs", 194, "Color", "Rgb", "ratatui::style::Color::Rgb(r, g, b) => vt100::Color::Rgb(r, g, b),");
  ("src/app/daemon_menu_tests.rs", 194, "Color", "Rgb", "ratatui::style::Color::Rgb(r, g, b) => vt100::Color::Rgb(r, g, b),");
  ("src/app/daemon_menu_tests.rs", 195, "Color", "Reset", "ratatui::style::Color::Reset => vt100::Color::Default,");
  ("src/app/daemon_menu_tests.rs", 195, "Color", "Default", "ratatui::style::Color::Reset => vt100::Color::Default,");
  ("src/app/dots/directory.rs", 83, "Color", "DarkGray", "color: activity.map_or(Color::DarkGray, Activity::color),");
  ("src/app/dots/panel.rs", 66, "Span", "from", "ratatui::text::Span::from(\"─\".repeat(usize::from(width)))");
  ("src/app/dots/reader_tests.rs", 588, "Modifier", "DIM", "let dim = ratatui::style::Modifier::DIM;");
  ("src/app/dots/reply_tests.rs", 658, "Modifier", "REVERSED", "assert!(buf[hit].modifier.contains(Modifier::REVERSED));");
  ("src/app/link_hover.rs", 440, "Modifier", "REVERSED", "if !cell.modifier.contains(Modifier::REVERSED)");
  ("src/app/model_welcome/star.rs", 35, "Style", "default", "let base = Style::default().fg(Color::Reset);");
  ("src/app/model_welcome/star.rs", 35, "Color", "Reset", "let base = Style::default().fg(Color::Reset);");
  ("src/app/model_welcome/star.rs", 39, "Color", "Cyan", "StdoutColorLevel::Ansi16 => base.fg(Color::Cyan),");
  ("src/app/model_welcome_tests.rs", 98, "Color", "Reset", "assert_ne!(cell.fg, ratatui::style::Color::Reset);");
  ("src/app/owned_transcript_input_tests.rs", 468, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED)");
  ("src/app/owned_transcript_tests.rs", 1602, "Modifier", "REVERSED", ".filter(|cell| cell.modifier.contains(ratatui::style::Modifier::REVERSED))");
  ("src/app/owned_transcript_tests.rs", 2313, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED)");
  ("src/app/owned_transcript_tests.rs", 2883, "Modifier", "REVERSED", "hovered_cell.modifier.remove(Modifier::REVERSED);");
  ("src/app/owned_transcript_tests.rs", 2886, "Modifier", "REVERSED", "if pointer == start && hover[start].modifier.contains(Modifier::REVERSED) {");
  ("src/app/recap_tests.rs", 692, "Modifier", "ITALIC", ".contains(Modifier::ITALIC | Modifier::DIM)");
  ("src/app/recap_tests.rs", 692, "Modifier", "DIM", ".contains(Modifier::ITALIC | Modifier::DIM)");
  ("src/app/recap_tests.rs", 793, "Modifier", "ITALIC", ".contains(Modifier::ITALIC | Modifier::DIM)");
  ("src/app/recap_tests.rs", 793, "Modifier", "DIM", ".contains(Modifier::ITALIC | Modifier::DIM)");
  ("src/app/recap_tests.rs", 925, "Modifier", "DIM", ".contains(ratatui::style::Modifier::DIM)");
  ("src/app/side_pane.rs", 663, "Style", "default", "ratatui::style::Style::default().dim()");
  ("src/app/sidebar_agent_status_tests.rs", 597, "Modifier", "DIM", ".contains(ratatui::style::Modifier::DIM),");
  ("src/app/sidebar_agent_status_tests.rs", 820, "Modifier", "DIM", ".contains(ratatui::style::Modifier::DIM),");
  ("src/app/sidebar_document/diff_tests.rs", 72, "Color", "Red", "(\"-const\", ratatui::style::Color::Red),");
  ("src/app/sidebar_document/diff_tests.rs", 73, "Color", "Green", "(\"+const\", ratatui::style::Color::Green),");
  ("src/app/sidebar_document.rs", 734, "Span", "styled", "ratatui::text::Span::styled(glyph, crate::style::accent_style()),");
  ("src/app/sidebar_document_tests.rs", 509, "Modifier", "REVERSED", ".filter(|cell| cell.modifier.contains(Modifier::REVERSED))");
  ("src/app/sidebar_document_tests.rs", 777, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED),");
  ("src/app/sidebar_document_tests.rs", 780, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED),");
  ("src/app/sidebar_document_tests.rs", 1586, "Color", "Reset", "if fg == Color::Reset && bg.is_none() {");
  ("src/app/sidebar_document_tests.rs", 1587, "Color", "Reset", "assert_ne!(cell.fg, Color::Reset);");
  ("src/app/sidebar_document_tests.rs", 1591, "Modifier", "REVERSED", "assert!(!cell.modifier.contains(Modifier::REVERSED));");
  ("src/app/tests/conversation_width_tests.rs", 206, "Modifier", "DIM", "let muted = buffer[(start + 2, y)].modifier.contains(Modifier::DIM);");
  ("src/app/tests/session_lifecycle_requests.rs", 8337, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED)");
  ("src/app/tests/startup_warnings_tests.rs", 177, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED)");
  ("src/app/tests/transcript_selection.rs", 49, "Modifier", "REVERSED", ".filter(|cell| cell.modifier.contains(ratatui::style::Modifier::REVERSED))");
  ("src/app/tests/transcript_selection.rs", 231, "Modifier", "REVERSED", ".filter(|cell| cell.modifier.contains(ratatui::style::Modifier::REVERSED))");
  ("src/app/tests.rs", 4927, "Modifier", "BOLD", "style.add_modifier.contains(ratatui::style::Modifier::BOLD),");
  ("src/app/tests.rs", 5097, "Modifier", "BOLD", "cell.modifier.contains(ratatui::style::Modifier::BOLD)");
  ("src/bottom_pane/actionable_banner.rs", 143, "Color", "Reset", "let foreground = default_fg().map(best_color).unwrap_or(Color::Reset);");
  ("src/bottom_pane/actionable_banner.rs", 147, "Style", "default", "Style::default().fg(foreground),");
  ("src/bottom_pane/approval_overlay.rs", 772, "Span", "from", "first.spans.insert(0, Span::from(\"$ \"));");
  ("src/bottom_pane/async_questions/state_tests.rs", 219, "Modifier", "BOLD", ".filter(|cell| cell.modifier.contains(Modifier::BOLD))");
  ("src/bottom_pane/async_questions/state_tests.rs", 260, "Modifier", "DIM", "assert_eq!(buffer[(input.x + offset, input.y)].modifier, Modifier::DIM);");
  ("src/bottom_pane/async_questions/state_tests.rs", 361, "Modifier", "REVERSED", ".any(|cell| cell.modifier.contains(Modifier::REVERSED))");
  ("src/bottom_pane/async_questions/state_tests.rs", 658, "Modifier", "ITALIC", "assert!(cell.modifier.contains(Modifier::ITALIC));");
  ("src/bottom_pane/chat_composer/history_search.rs", 423, "Span", "from", "Span::from(key_hint::plain(key))");
  ("src/bottom_pane/chat_composer/history_search.rs", 977, "Color", "Cyan", "assert_eq!(query_style.fg, Some(ratatui::style::Color::Cyan));");
  ("src/bottom_pane/chat_composer/history_search.rs", 984, "Modifier", "BOLD", "assert!(enter_style.add_modifier.contains(Modifier::BOLD));");
  ("src/bottom_pane/chat_composer/history_search.rs", 985, "Modifier", "DIM", "assert!(enter_style.sub_modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/chat_composer/history_search.rs", 988, "Modifier", "DIM", "assert!(accept_style.add_modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/chat_composer/history_search.rs", 991, "Modifier", "DIM", "assert!(separator_style.add_modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/chat_composer/history_search.rs", 998, "Modifier", "BOLD", "assert!(esc_style.add_modifier.contains(Modifier::BOLD));");
  ("src/bottom_pane/chat_composer/history_search.rs", 999, "Modifier", "DIM", "assert!(esc_style.sub_modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1002, "Modifier", "DIM", "assert!(cancel_style.add_modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1041, "Modifier", "REVERSED", "assert!(modifier.contains(Modifier::REVERSED));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1042, "Modifier", "BOLD", "assert!(modifier.contains(Modifier::BOLD));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1048, "Modifier", "REVERSED", ".contains(Modifier::REVERSED)");
  ("src/bottom_pane/chat_composer/history_search.rs", 1062, "Modifier", "REVERSED", "assert!(!modifier.contains(Modifier::REVERSED));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1063, "Modifier", "BOLD", "assert!(!modifier.contains(Modifier::BOLD));");
  ("src/bottom_pane/chat_composer/history_search.rs", 1088, "Modifier", "REVERSED", ".contains(Modifier::REVERSED);");
  ("src/bottom_pane/chat_composer/history_search.rs", 1105, "Modifier", "BOLD", "modifiers.contains(Modifier::BOLD),");
  ("src/bottom_pane/chat_composer/history_search.rs", 1106, "Modifier", "REVERSED", "modifiers.contains(Modifier::REVERSED)");
  ("src/bottom_pane/chat_composer/inline_input.rs", 201, "Style", "new", ".map(|range| (range, Style::new().reversed().bold()))");
  ("src/bottom_pane/chat_composer/inline_input.rs", 207, "Style", "default", "Style::default(),");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 285, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED)");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 53, "Color", "Cyan", "(None, \"I\", \"[\", Color::Cyan),");
  ("src/bottom_pane/chat_composer/sparkle_field.rs", 48, "Color", "Rgb", "let Color::Rgb(r, g, b) = cell.bg else {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 196, "Color", "Rgb", "(Color::Rgb(fr, fg, fb), Color::Rgb(br, bg, bb)) => {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 196, "Color", "Rgb", "(Color::Rgb(fr, fg, fb), Color::Rgb(br, bg, bb)) => {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 336, "Modifier", "DIM", ".contains(ratatui::style::Modifier::DIM)");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 502, "Color", "Red", "assert_eq!(colors, [Color::Red, Color::Green]);");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 502, "Color", "Green", "assert_eq!(colors, [Color::Red, Color::Green]);");
  ("src/bottom_pane/chat_composer/warning_notice.rs", 85, "Span", "styled", "Span::styled(format!(\"{count} warning{plural}\"), accent),");
  ("src/bottom_pane/chat_composer/warning_notice.rs", 93, "Span", "styled", "Span::styled(count.to_string(), accent),");
  ("src/bottom_pane/chat_composer/warning_notice.rs", 99, "Span", "styled", "Line::from(vec![\"⚠ \".into(), Span::styled(count.to_string(), accent)]).style(secondary);");
  ("src/bottom_pane/chat_composer/warning_notice_tests.rs", 83, "Style", "default", "buffer.set_style(area, Style::default().dim());");
  ("src/bottom_pane/chat_composer/warning_notice_tests.rs", 89, "Modifier", "DIM", "assert!(!cell.modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/chat_composer.rs", 3139, "Style", "default", "Some((snapshot.range, Style::default().fg(Color::Magenta)))");
  ("src/bottom_pane/chat_composer.rs", 3139, "Color", "Magenta", "Some((snapshot.range, Style::default().fg(Color::Magenta)))");
  ("src/bottom_pane/chat_composer.rs", 3776, "Span", "from", ".map(|_| Line::from(vec![Span::from(\"Shell mode\").light_red()]))");
  ("src/bottom_pane/chat_composer.rs", 4912, "Color", "Reset", "if gray != Color::Reset {");
  ("src/bottom_pane/chat_composer.rs", 4950, "Span", "from", "Span::from(\"!\").light_red().bold()");
  ("src/bottom_pane/chat_composer.rs", 4991, "Style", "default", "Style::default().add_modifier(Modifier::REVERSED | Modifier::BOLD);");
  ("src/bottom_pane/chat_composer.rs", 4991, "Modifier", "REVERSED", "Style::default().add_modifier(Modifier::REVERSED | Modifier::BOLD);");
  ("src/bottom_pane/chat_composer.rs", 4991, "Modifier", "BOLD", "Style::default().add_modifier(Modifier::REVERSED | Modifier::BOLD);");
  ("src/bottom_pane/chat_composer.rs", 5010, "Style", "default", "Style::default(),");
  ("src/bottom_pane/chat_composer.rs", 5041, "Span", "from", "let placeholder = Span::from(text).dim();");
  ("src/bottom_pane/chat_composer.rs", 5100, "Style", "default", "buf.set_style(composer_rect, Style::default().dim());");
  ("src/bottom_pane/chat_composer.rs", 5570, "Color", "LightRed", "assert_eq!(prompt_cell.style().fg, Some(Color::LightRed));");
  ("src/bottom_pane/chat_composer.rs", 5581, "Color", "LightRed", "Some(Color::LightRed)");
  ("src/bottom_pane/chat_composer.rs", 5630, "Color", "Magenta", "Some(Color::Magenta)");
  ("src/bottom_pane/chat_composer.rs", 5666, "Color", "Magenta", "magenta.push(if cell.style().fg == Some(Color::Magenta) {");
  ("src/bottom_pane/chat_composer.rs", 5721, "Color", "Magenta", "Some(Color::Magenta)");
  ("src/bottom_pane/chat_composer.rs", 7922, "Color", "Cyan", "assert_eq!(buf[(2, 1)].style().fg, Some(Color::Cyan));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 159, "Color", "Green", "assert_eq!(vim_color(&view), Some(ratatui::style::Color::Green));");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 163, "Color", "Magenta", "assert_eq!(vim_color(&view), Some(ratatui::style::Color::Magenta));");
  ("src/bottom_pane/effort_ignition.rs", 127, "Color", "Yellow", "Self::Max => Color::Yellow,");
  ("src/bottom_pane/effort_ignition.rs", 128, "Color", "Magenta", "Self::Ultra => Color::Magenta,");
  ("src/bottom_pane/effort_ignition.rs", 149, "Style", "default", "let mut style = Style::default().add_modifier(Modifier::BOLD);");
  ("src/bottom_pane/effort_ignition.rs", 149, "Modifier", "BOLD", "let mut style = Style::default().add_modifier(Modifier::BOLD);");
  ("src/bottom_pane/effort_ignition.rs", 153, "Span", "styled", "Span::styled(self.prompt_glyph(), style)");
  ("src/bottom_pane/effort_ignition_styles.rs", 57, "Color", "default", "if color != Color::default() {");
  ("src/bottom_pane/effort_ignition_styles.rs", 81, "Color", "default", "if color != Color::default() {");
  ("src/bottom_pane/effort_ignition_styles.rs", 84, "Style", "default", ".set_style(Style::default().fg(color).add_modifier(Modifier::BOLD));");
  ("src/bottom_pane/effort_ignition_styles.rs", 84, "Modifier", "BOLD", ".set_style(Style::default().fg(color).add_modifier(Modifier::BOLD));");
  ("src/bottom_pane/effort_ignition_tests.rs", 32, "Color", "Reset", "if buf[(column, row)].bg == Color::Reset {");
  ("src/bottom_pane/effort_ignition_tests.rs", 142, "Color", "Indexed", "Some(Color::Indexed(_))");
  ("src/bottom_pane/effort_ignition_tests.rs", 148, "Color", "Yellow", "Some(Color::Yellow),");
  ("src/bottom_pane/effort_ignition_tests.rs", 153, "Color", "Magenta", "Some(Color::Magenta),");
  ("src/bottom_pane/effort_ignition_tests.rs", 170, "Color", "Yellow", "(EffortTier::Max, \"›\", Color::Yellow),");
  ("src/bottom_pane/effort_ignition_tests.rs", 171, "Color", "Magenta", "(EffortTier::Ultra, \"»\", Color::Magenta),");
  ("src/bottom_pane/effort_ignition_tests.rs", 184, "Modifier", "BOLD", "assert!(prompt.style().add_modifier.contains(Modifier::BOLD));");
  ("src/bottom_pane/effort_status_line.rs", 57, "Color", "Yellow", "Self::Max => Color::Yellow,");
  ("src/bottom_pane/effort_status_line.rs", 58, "Color", "Magenta", "Self::Ultra => Color::Magenta,");
  ("src/bottom_pane/effort_status_line.rs", 136, "Span", "raw", ".insert(/*index*/ 0, Span::raw(\" \".repeat(offset)));");
  ("src/bottom_pane/effort_status_line.rs", 206, "Span", "raw", "let mut spans = vec![Span::raw(\" \".repeat(left_padding))];");
  ("src/bottom_pane/effort_status_line.rs", 209, "Style", "default", "let mut style = Style::default().add_modifier(Modifier::BOLD);");
  ("src/bottom_pane/effort_status_line.rs", 209, "Modifier", "BOLD", "let mut style = Style::default().add_modifier(Modifier::BOLD);");
  ("src/bottom_pane/effort_status_line.rs", 219, "Span", "styled", "spans.push(Span::styled(letter.to_string(), style));");
  ("src/bottom_pane/effort_status_line.rs", 221, "Span", "raw", "spans.push(Span::raw(\" \".repeat(*gap)));");
  ("src/bottom_pane/effort_status_line.rs", 238, "Color", "Rgb", "if matches!(style.fg, Some(color) if !matches!(color, Color::Rgb(..))) {");
  ("src/bottom_pane/effort_status_line.rs", 240, "Modifier", "DIM", "style.add_modifier |= Modifier::DIM;");
  ("src/bottom_pane/effort_status_line.rs", 249, "Modifier", "DIM", "style.add_modifier |= Modifier::DIM;");
  ("src/bottom_pane/effort_status_line.rs", 254, "Color", "Rgb", "Some(Color::Rgb(r, g, b)) => (r, g, b),");
  ("src/bottom_pane/effort_status_line.rs", 267, "Color", "default", "style.fg = Some(if color == Color::default() {");
  ("src/bottom_pane/effort_status_line.rs", 273, "Modifier", "DIM", "style.add_modifier |= Modifier::DIM;");
  ("src/bottom_pane/effort_status_line_tests.rs", 166, "Color", "Cyan", "Color::Cyan,");
  ("src/bottom_pane/effort_status_line_tests.rs", 167, "Color", "Green", "Color::Green,");
  ("src/bottom_pane/effort_status_line_tests.rs", 168, "Color", "Magenta", "Color::Magenta,");
  ("src/bottom_pane/effort_status_line_tests.rs", 171, "Style", "default", "let mut style = Style::default().fg(color);");
  ("src/bottom_pane/effort_status_line_tests.rs", 179, "Modifier", "DIM", "assert!(style.add_modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/file_search_popup.rs", 269, "Modifier", "BOLD", ".filter(|cell| cell.modifier.contains(ratatui::style::Modifier::BOLD))");
  ("src/bottom_pane/footer.rs", 598, "Span", "from", "Some(Line::from(vec![Span::from(label).magenta()]))");
  ("src/bottom_pane/footer.rs", 954, "Span", "from", "Span::from(format!(\"{percent}% context left\")).set_style(secondary_text_style()),");
  ("src/bottom_pane/footer.rs", 961, "Span", "from", "Span::from(format!(\"{used_fmt} used\")).set_style(secondary_text_style()),");
  ("src/bottom_pane/footer.rs", 966, "Span", "from", "Span::from(\"100% context left\").set_style(secondary_text_style()),");
  ("src/bottom_pane/footer.rs", 984, "Color", "Red", "assert_eq!(line.spans[1].style.fg, Some(ratatui::style::Color::Red));");
  ("src/bottom_pane/hooks_browser_render.rs", 158, "Style", "default", "ratatui::style::Style::default(),");
  ("src/bottom_pane/hooks_browser_render.rs", 219, "Span", "width", ".map(ratatui::prelude::Span::width)");
  ("src/bottom_pane/hooks_browser_render_tests.rs", 25, "Style", "default", "let style = Style::default()");
  ("src/bottom_pane/hooks_browser_render_tests.rs", 26, "Color", "Reset", ".fg(Color::Reset)");
  ("src/bottom_pane/hooks_browser_render_tests.rs", 27, "Color", "Reset", ".bg(Color::Reset)");
  ("src/bottom_pane/hooks_browser_render_tests.rs", 47, "Modifier", "REVERSED", ".map(|cell| (cell.fg, cell.bg, cell.modifier.contains(Modifier::REVERSED)))");
  ("src/bottom_pane/hooks_browser_render_tests.rs", 49, "Color", "Reset", "vec![(Color::Reset, Color::Reset, true); usize::from(area.width)]");
  ("src/bottom_pane/hooks_browser_render_tests.rs", 49, "Color", "Reset", "vec![(Color::Reset, Color::Reset, true); usize::from(area.width)]");
  ("src/bottom_pane/hooks_browser_render_tests.rs", 51, "Modifier", "DIM", "assert!(buf[(7, 0)].modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/hooks_browser_render_tests.rs", 52, "Modifier", "DIM", "assert!(!buf[(10, 0)].modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/hooks_browser_render_tests.rs", 80, "Style", "default", "assert_eq!(span.style, Style::default(), \"{}\", span.content);");
  ("src/bottom_pane/hooks_browser_view.rs", 321, "Span", "from", "Span::from(format!(");
  ("src/bottom_pane/hooks_browser_view.rs", 325, "Span", "from", "Span::from(format!(\"{:<COUNT_COLUMN_WIDTH$}\", row.installed)),");
  ("src/bottom_pane/hooks_browser_view.rs", 326, "Span", "from", "Span::from(format!(\"{:<COUNT_COLUMN_WIDTH$}\", row.active)),");
  ("src/bottom_pane/hooks_browser_view.rs", 329, "Span", "from", "let review_count = Span::from(format!(\"{:<COUNT_COLUMN_WIDTH$}\", row.needs_review));");
  ("src/bottom_pane/hooks_browser_view.rs", 336, "Span", "from", "row_line.push(Span::from(event_description(row.event_name)));");
  ("src/bottom_pane/hooks_browser_view.rs", 957, "Modifier", "BOLD", "&& style.add_modifier.contains(Modifier::BOLD)");
  ("src/bottom_pane/hooks_browser_view.rs", 997, "Modifier", "BOLD", ".contains(ratatui::style::Modifier::BOLD)");
  ("src/bottom_pane/hooks_browser_view.rs", 1051, "Modifier", "DIM", "assert!(buf[(7, y)].modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/hooks_browser_view.rs", 1052, "Modifier", "DIM", "assert!(!buf[(10, y)].modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/hooks_browser_view.rs", 1198, "Color", "Yellow", "Some(Color::Yellow)");
  ("src/bottom_pane/hooks_browser_view.rs", 1212, "Color", "Yellow", "Some(Color::Yellow)");
  ("src/bottom_pane/list_selection_view.rs", 1193, "Style", "reset", ".set_style(ratatui::style::Style::reset());");
  ("src/bottom_pane/list_selection_view.rs", 1212, "Color", "Reset", "buf[(x, y)].set_bg(ratatui::style::Color::Reset);");
  ("src/bottom_pane/list_selection_view.rs", 2400, "Style", "default", "style: Style::default().bg(Color::Blue),");
  ("src/bottom_pane/list_selection_view.rs", 2400, "Color", "Blue", "style: Style::default().bg(Color::Blue),");
  ("src/bottom_pane/list_selection_view.rs", 2424, "Color", "Blue", "Some(Color::Blue),");
  ("src/bottom_pane/list_selection_view.rs", 3640, "Style", "default", ".set_style(Style::default().bg(Color::Red));");
  ("src/bottom_pane/list_selection_view.rs", 3640, "Color", "Red", ".set_style(Style::default().bg(Color::Red));");
  ("src/bottom_pane/list_selection_view.rs", 3648, "Color", "Reset", "assert_eq!(style.fg, Some(Color::Reset));");
  ("src/bottom_pane/list_selection_view.rs", 3649, "Color", "Reset", "assert_eq!(style.bg, Some(Color::Reset));");
  ("src/bottom_pane/list_selection_view.rs", 3650, "Color", "Reset", "assert_eq!(style.underline_color, Some(Color::Reset));");
  ("src/bottom_pane/list_selection_view.rs", 3658, "Color", "Reset", "assert_eq!(cell.style().bg, Some(Color::Reset));");
  ("src/bottom_pane/list_selection_view.rs", 3699, "Style", "default", ".set_style(Style::default().bg(Color::Red));");
  ("src/bottom_pane/list_selection_view.rs", 3699, "Color", "Red", ".set_style(Style::default().bg(Color::Red));");
  ("src/bottom_pane/list_selection_view.rs", 3706, "Color", "Reset", "assert_eq!(cell.style().bg, Some(Color::Reset));");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1385, "Style", "default", "ratatui::style::Style::default()");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1387, "Style", "default", "ratatui::style::Style::default().fg(crate::style::accent_color())");
  ("src/bottom_pane/mentions_v2/render.rs", 207, "Style", "default", "let base_style = Style::default();");
  ("src/bottom_pane/mentions_v2/render.rs", 208, "Style", "default", "let dim_style = Style::default().dim();");
  ("src/bottom_pane/mentions_v2/render.rs", 278, "Color", "Cyan", "base_style.fg(Color::Cyan)");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 112, "Color", "Reset", "style.fg.unwrap_or(Color::Reset),");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 113, "Color", "Reset", "style.bg.unwrap_or(Color::Reset),");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 132, "Color", "Reset", "cell.bg == Color::Reset");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 136, "Color", "Reset", ".unwrap_or(Color::Reset)");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 200, "Modifier", "BOLD", ".contains(ratatui::style::Modifier::BOLD)");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 233, "Modifier", "BOLD", ".filter(|cell| cell.modifier.contains(ratatui::style::Modifier::BOLD))");
  ("src/bottom_pane/picker_style.rs", 28, "Style", "default", "let fallback = Style::default()");
  ("src/bottom_pane/picker_style.rs", 29, "Color", "Reset", ".fg(Color::Reset)");
  ("src/bottom_pane/picker_style.rs", 30, "Color", "Reset", ".bg(Color::Reset)");
  ("src/bottom_pane/picker_style.rs", 42, "Color", "Reset", "if fill == Color::Reset {");
  ("src/bottom_pane/picker_style.rs", 45, "Style", "default", "Style::default()");
  ("src/bottom_pane/picker_style.rs", 46, "Color", "Reset", ".fg(crate::style::readable_color_on(Color::Reset, Some(fill)))");
  ("src/bottom_pane/questions.rs", 107, "Style", "default", "Style::default()");
  ("src/bottom_pane/questions.rs", 110, "Color", "Reset", "ratatui::style::Color::Reset,");
  ("src/bottom_pane/questions_tests.rs", 150, "Color", "Reset", "assert_ne!(fill, ratatui::style::Color::Reset);");
  ("src/bottom_pane/request_user_input/mod.rs", 1969, "Color", "Red", "Some(Color::Red)");
  ("src/bottom_pane/request_user_input/mod.rs", 1976, "Color", "Red", "assert_ne!(buf[(prefix_x as u16, 1)].style().fg, Some(Color::Red));");
  ("src/bottom_pane/request_user_input/render.rs", 311, "Style", "default", "ratatui::style::Style::default()");
  ("src/bottom_pane/request_user_input/render.rs", 313, "Style", "default", "ratatui::style::Style::default().fg(crate::style::accent_color())");
  ("src/bottom_pane/request_user_input/render.rs", 562, "Span", "styled", "spans_out.push(Span::styled(truncated, span.style));");
  ("src/bottom_pane/request_user_input/render.rs", 585, "Span", "styled", "spans_out.push(Span::styled(ellipsis, ellipsis_style));");
  ("src/bottom_pane/request_user_input/render_tests.rs", 17, "Span", "raw", "Line::from(vec![Span::raw(\"ab\"), Span::raw(\"…\")])");
  ("src/bottom_pane/request_user_input/render_tests.rs", 17, "Span", "raw", "Line::from(vec![Span::raw(\"ab\"), Span::raw(\"…\")])");
  ("src/bottom_pane/selection_picker_tests.rs", 221, "Color", "Reset", "PickerSurface::Terminal => Color::Reset,");
  ("src/bottom_pane/selection_popup_common.rs", 250, "Modifier", "DIM", "let secondary = span.style.add_modifier.contains(Modifier::DIM);");
  ("src/bottom_pane/selection_popup_common.rs", 254, "Modifier", "REVERSED", "if selected.add_modifier.contains(Modifier::REVERSED) {");
  ("src/bottom_pane/selection_popup_common.rs", 930, "Modifier", "BOLD", "assert!(name.style.add_modifier.contains(Modifier::BOLD));");
  ("src/bottom_pane/selection_popup_common.rs", 1013, "Style", "default", "Style::default()");
  ("src/bottom_pane/selection_popup_common.rs", 1014, "Color", "Reset", ".fg(Color::Reset)");
  ("src/bottom_pane/selection_popup_common.rs", 1015, "Color", "Reset", ".bg(Color::Reset)");
  ("src/bottom_pane/selection_popup_common.rs", 1074, "Modifier", "BOLD", "Modifier::BOLD");
  ("src/bottom_pane/selection_popup_common.rs", 1075, "Modifier", "UNDERLINED", "| Modifier::UNDERLINED");
  ("src/bottom_pane/selection_popup_common.rs", 1076, "Modifier", "REVERSED", "| (selected.add_modifier & Modifier::REVERSED),");
  ("src/bottom_pane/selection_popup_common.rs", 1077, "Modifier", "BOLD", "Modifier::BOLD");
  ("src/bottom_pane/selection_popup_common.rs", 1078, "Modifier", "ITALIC", "| Modifier::ITALIC");
  ("src/bottom_pane/selection_popup_common.rs", 1079, "Modifier", "REVERSED", "| (selected.add_modifier & Modifier::REVERSED),");
  ("src/bottom_pane/selection_popup_common.rs", 1080, "Modifier", "REVERSED", "selected.add_modifier & Modifier::REVERSED,");
  ("src/bottom_pane/selection_popup_common.rs", 1085, "Modifier", "REVERSED", "if selected.add_modifier.contains(Modifier::REVERSED) {");
  ("src/bottom_pane/selection_popup_common.rs", 1086, "Color", "Reset", "Color::Reset");
  ("src/bottom_pane/selection_popup_common.rs", 1088, "Color", "Green", "Color::Green");
  ("src/bottom_pane/selection_popup_common.rs", 1125, "Modifier", "BOLD", "assert!(style.add_modifier.contains(Modifier::BOLD));");
  ("src/bottom_pane/selection_tabs_tests.rs", 14, "Style", "default", "Style::default().red().bg(Color::Yellow).underlined().dim(),");
  ("src/bottom_pane/selection_tabs_tests.rs", 14, "Color", "Yellow", "Style::default().red().bg(Color::Yellow).underlined().dim(),");
  ("src/bottom_pane/selection_tabs_tests.rs", 49, "Modifier", "BOLD", "assert_eq!(cell.modifier, Modifier::BOLD);");
  ("src/bottom_pane/selection_tabs_tests.rs", 78, "Color", "Reset", "Color::Reset,");
  ("src/bottom_pane/selection_tabs_tests.rs", 79, "Color", "Reset", "Color::Reset,");
  ("src/bottom_pane/selection_tabs_tests.rs", 80, "Modifier", "BOLD", "Modifier::BOLD | Modifier::UNDERLINED");
  ("src/bottom_pane/selection_tabs_tests.rs", 80, "Modifier", "UNDERLINED", "Modifier::BOLD | Modifier::UNDERLINED");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 78, "Style", "default", "let terminal_default = Style::default().bg(Color::Reset);");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 78, "Color", "Reset", "let terminal_default = Style::default().bg(Color::Reset);");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 90, "Color", "Reset", "Color::Reset => {");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 93, "Color", "Indexed", "Color::Indexed(_) => {");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 119, "Style", "default", "let panel = Style::default().bg(panel_fill);");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 124, "Style", "default", "let cap = Style::default()");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 130, "Style", "default", "Style::default()");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 208, "Span", "raw", "let width = Span::raw(&label).width() + 4;");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 362, "Color", "Reset", "assert_eq!(panel, Some(ratatui::style::Color::Reset));");
  ("src/bottom_pane/status_line.rs", 154, "Style", "reset", "(focus == StatusLineFocus::Unfocused).then(|| Style::reset().dim());");
  ("src/bottom_pane/status_line.rs", 196, "Style", "reset", "line.line.style = Style::reset().dim();");
  ("src/bottom_pane/status_line.rs", 198, "Style", "default", "span.style = Style::default();");
  ("src/bottom_pane/status_line.rs", 223, "Span", "styled", "prefix.push_span(Span::styled(&span.content[..end], span.style));");
  ("src/bottom_pane/status_line_style.rs", 105, "Color", "Cyan", "Self::Model | Self::State | Self::Metadata | Self::Mode => Color::Cyan,");
  ("src/bottom_pane/status_line_style.rs", 106, "Color", "Green", "Self::Path | Self::Usage | Self::Progress => Color::Green,");
  ("src/bottom_pane/status_line_style.rs", 107, "Color", "Magenta", "Self::Branch | Self::Limit | Self::Thread => Color::Magenta,");
  ("src/bottom_pane/status_line_style.rs", 156, "Style", "default", "Style::default().fg(thread_color(thread_id))");
  ("src/bottom_pane/status_line_style.rs", 161, "Style", "default", ".unwrap_or_else(|| Style::default().fg(accent.fallback_color())),");
  ("src/bottom_pane/status_line_style.rs", 167, "Color", "Reset", "let foreground = style.fg.unwrap_or(Color::Reset);");
  ("src/bottom_pane/status_line_style.rs", 169, "Color", "Rgb", "&& matches!(foreground, Color::Rgb(..) | Color::Indexed(16..))");
  ("src/bottom_pane/status_line_style.rs", 169, "Color", "Indexed", "&& matches!(foreground, Color::Rgb(..) | Color::Indexed(16..))");
  ("src/bottom_pane/status_line_style.rs", 179, "Span", "styled", "line.push_span(Span::styled(text, style.underlined()), pull_request_url);");
  ("src/bottom_pane/status_line_style.rs", 181, "Span", "styled", "line.line.push_span(Span::styled(text, style));");
  ("src/bottom_pane/status_line_style.rs", 198, "Color", "Rgb", "Color::Rgb(r, g, b) => {");
  ("src/bottom_pane/status_line_style.rs", 200, "Color", "Rgb", "Color::Rgb(");
  ("src/bottom_pane/status_line_style.rs", 206, "Color", "LightRed", "Color::LightRed => Color::Red,");
  ("src/bottom_pane/status_line_style.rs", 206, "Color", "Red", "Color::LightRed => Color::Red,");
  ("src/bottom_pane/status_line_style.rs", 207, "Color", "LightGreen", "Color::LightGreen => Color::Green,");
  ("src/bottom_pane/status_line_style.rs", 207, "Color", "Green", "Color::LightGreen => Color::Green,");
  ("src/bottom_pane/status_line_style.rs", 208, "Color", "LightYellow", "Color::LightYellow => Color::Yellow,");
  ("src/bottom_pane/status_line_style.rs", 208, "Color", "Yellow", "Color::LightYellow => Color::Yellow,");
  ("src/bottom_pane/status_line_style.rs", 209, "Color", "LightBlue", "Color::LightBlue => Color::Blue,");
  ("src/bottom_pane/status_line_style.rs", 209, "Color", "Blue", "Color::LightBlue => Color::Blue,");
  ("src/bottom_pane/status_line_style.rs", 210, "Color", "LightMagenta", "Color::LightMagenta => Color::Magenta,");
  ("src/bottom_pane/status_line_style.rs", 210, "Color", "Magenta", "Color::LightMagenta => Color::Magenta,");
  ("src/bottom_pane/status_line_style.rs", 211, "Color", "LightCyan", "Color::LightCyan => Color::Cyan,");
  ("src/bottom_pane/status_line_style.rs", 211, "Color", "Cyan", "Color::LightCyan => Color::Cyan,");
  ("src/bottom_pane/status_line_style.rs", 212, "Color", "White", "Color::White => Color::Gray,");
  ("src/bottom_pane/status_line_style.rs", 212, "Color", "Gray", "Color::White => Color::Gray,");
  ("src/bottom_pane/status_line_style.rs", 213, "Color", "Reset", "Color::Reset");
  ("src/bottom_pane/status_line_style.rs", 214, "Color", "Black", "| Color::Black");
  ("src/bottom_pane/status_line_style.rs", 215, "Color", "Red", "| Color::Red");
  ("src/bottom_pane/status_line_style.rs", 216, "Color", "Green", "| Color::Green");
  ("src/bottom_pane/status_line_style.rs", 217, "Color", "Yellow", "| Color::Yellow");
  ("src/bottom_pane/status_line_style.rs", 218, "Color", "Blue", "| Color::Blue");
  ("src/bottom_pane/status_line_style.rs", 219, "Color", "Magenta", "| Color::Magenta");
  ("src/bottom_pane/status_line_style.rs", 220, "Color", "Cyan", "| Color::Cyan");
  ("src/bottom_pane/status_line_style.rs", 221, "Color", "Gray", "| Color::Gray");
  ("src/bottom_pane/status_line_style.rs", 222, "Color", "DarkGray", "| Color::DarkGray");
  ("src/bottom_pane/status_line_style.rs", 223, "Color", "Indexed", "| Color::Indexed(_) => color,");
  ("src/bottom_pane/status_line_style.rs", 272, "Color", "Cyan", "assert_eq!(line.spans[0].style.fg, Some(Color::Cyan));");
  ("src/bottom_pane/status_line_style.rs", 273, "Modifier", "DIM", "assert!(!line.spans[0].style.add_modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/status_line_style.rs", 274, "Color", "Green", "assert_eq!(line.spans[2].style.fg, Some(Color::Green));");
  ("src/bottom_pane/status_line_style.rs", 275, "Modifier", "DIM", "assert!(!line.spans[2].style.add_modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/status_line_style.rs", 276, "Color", "Magenta", "assert_eq!(line.spans[4].style.fg, Some(Color::Magenta));");
  ("src/bottom_pane/status_line_style.rs", 277, "Modifier", "DIM", "assert!(!line.spans[4].style.add_modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/status_line_style.rs", 291, "Style", "default", "StatusLineAccent::Model => Some(Style::default().red()),");
  ("src/bottom_pane/status_line_style.rs", 298, "Color", "Red", "assert_eq!(line.spans[0].style.fg, Some(Color::Red));");
  ("src/bottom_pane/status_line_style.rs", 299, "Modifier", "DIM", "assert!(!line.spans[0].style.add_modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/status_line_style.rs", 301, "Color", "Green", "assert_eq!(line.spans[2].style.fg, Some(Color::Green));");
  ("src/bottom_pane/status_line_style.rs", 302, "Modifier", "DIM", "assert!(!line.spans[2].style.add_modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/status_line_style.rs", 338, "Style", "default", "|_| Some(Style::default().fg(Color::Rgb(255, 0, 0))),");
  ("src/bottom_pane/status_line_style.rs", 338, "Color", "Rgb", "|_| Some(Style::default().fg(Color::Rgb(255, 0, 0))),");
  ("src/bottom_pane/status_line_style.rs", 346, "Color", "Rgb", "Color::Rgb(228, 11, 11),");
  ("src/bottom_pane/status_line_style.rs", 350, "Modifier", "DIM", "assert!(!line.spans[0].style.add_modifier.contains(Modifier::DIM));");
  ("src/bottom_pane/status_line_style.rs", 364, "Style", "default", "|_| Some(Style::default().red()),");
  ("src/bottom_pane/status_line_style.rs", 433, "Style", "default", "Some(Style::default().fg(crate::terminal_palette::rgb_color(rgb)))");
  ("src/bottom_pane/status_line_style.rs", 498, "Color", "Reset", "vec![Some(Color::Reset); line.spans.len()]");
  ("src/bottom_pane/status_line_tests.rs", 151, "Modifier", "ITALIC", ".filter(|cell| cell.modifier.contains(Modifier::ITALIC))");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 317, "Style", "default", "let highlight = Style::default().fg(Color::Magenta);");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 317, "Color", "Magenta", "let highlight = Style::default().fg(Color::Magenta);");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 323, "Style", "default", "Style::default(),");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 332, "Color", "Magenta", ".all(|(column, row, _, _)| { buf[(*column, *row)].fg == Color::Magenta })");
  ("src/bottom_pane/textarea/mouse_tests.rs", 184, "Modifier", "REVERSED", "if cell.modifier.contains(Modifier::REVERSED) {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 512, "Style", "default", "Style::default().bg(Color::Blue),");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 512, "Color", "Blue", "Style::default().bg(Color::Blue),");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 517, "Color", "Blue", "assert_eq!(frame[(2, 0)].bg, Color::Blue);");
  ("src/bottom_pane/textarea.rs", 2459, "Style", "default", "Style::default(),");
  ("src/bottom_pane/textarea.rs", 2478, "Style", "default", "Style::default(),");
  ("src/bottom_pane/textarea.rs", 2486, "Style", "default", "self.render_lines(area, buf, &lines, visible, Style::default(), &[]);");
  ("src/bottom_pane/textarea.rs", 2532, "Color", "Cyan", "let element_style = base_style.fg(Color::Cyan);");
  ("src/bottom_pane/textarea.rs", 2623, "Style", "default", "Style::default(),");
  ("src/bottom_pane/textarea.rs", 4368, "Style", "default", "let protected_style = Style::default().fg(Color::Red);");
  ("src/bottom_pane/textarea.rs", 4368, "Color", "Red", "let protected_style = Style::default().fg(Color::Red);");
  ("src/bottom_pane/textarea.rs", 4386, "Style", "default", "vec![(0..9, Style::default().fg(Color::Magenta))]");
  ("src/bottom_pane/textarea.rs", 4386, "Color", "Magenta", "vec![(0..9, Style::default().fg(Color::Magenta))]");
  ("src/bottom_pane/textarea.rs", 4399, "Style", "default", "Style::default().fg(Color::Red),");
  ("src/bottom_pane/textarea.rs", 4399, "Color", "Red", "Style::default().fg(Color::Red),");
  ("src/bottom_pane/textarea.rs", 4405, "Style", "default", "Style::default(),");
  ("src/bottom_pane/textarea.rs", 4441, "Style", "default", "let highlight_style = Style::default().add_modifier(ratatui::style::Modifier::REVERSED);");
  ("src/bottom_pane/textarea.rs", 4441, "Modifier", "REVERSED", "let highlight_style = Style::default().add_modifier(ratatui::style::Modifier::REVERSED);");
  ("src/bottom_pane/textarea.rs", 4447, "Style", "default", "Style::default(),");
  ("src/bottom_pane/textarea.rs", 4456, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED)");
  ("src/bottom_pane/textarea.rs", 4462, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED)");
  ("src/bottom_pane/textarea.rs", 4468, "Modifier", "REVERSED", ".contains(ratatui::style::Modifier::REVERSED)");
  ("src/bottom_pane/textarea.rs", 4619, "Style", "default", "Style::default(),");
  ("src/bottom_pane/voice_strip.rs", 159, "Color", "Cyan", "Color::Cyan,");
  ("src/bottom_pane/voice_strip.rs", 167, "Color", "Magenta", "Color::Magenta,");
  ("src/bottom_pane/voice_strip.rs", 193, "Style", "new", "let style = Style::new().fg(if height == 0 { Color::DarkGray } else { color });");
  ("src/bottom_pane/voice_strip.rs", 193, "Color", "DarkGray", "let style = Style::new().fg(if height == 0 { Color::DarkGray } else { color });");
  ("src/bottom_pane/voice_strip.rs", 194, "Span", "styled", "spans.push(Span::styled(");
  ("src/bottom_pane/voice_strip_tests.rs", 61, "Color", "Red", "assert_eq!(buffer[(7, 0)].fg, Color::Red);");
  ("src/bottom_pane/voice_strip_tests.rs", 62, "Color", "Cyan", "assert_eq!(buffer[(7, 1)].fg, Color::Cyan);");
  ("src/bottom_pane/voice_strip_tests.rs", 63, "Color", "Magenta", "assert_eq!(buffer[(22, 1)].fg, Color::Magenta);");
  ("src/bottom_pane/voice_strip_tests.rs", 93, "Color", "Red", "assert_ne!(buffer[(7, 0)].fg, Color::Red);");
  ("src/bottom_pane/voice_strip_tests.rs", 97, "Color", "Red", "assert_eq!(buffer[(7, 0)].fg, Color::Red);");
  ("src/bottom_pane/voice_strip_tests.rs", 121, "Color", "DarkGray", "assert_eq!(buffer[(7, 1)].fg, Color::DarkGray);");
  ("src/bottom_pane/voice_strip_tests.rs", 122, "Color", "Magenta", "assert_eq!(buffer[(22, 1)].fg, Color::Magenta);");
  ("src/bottom_pane/voice_strip_tests.rs", 123, "Color", "Red", "assert_ne!(buffer[(7, 0)].fg, Color::Red);");
  ("src/bottom_pane/voice_strip_tests.rs", 136, "Color", "DarkGray", "assert_eq!(buffer[(7, 1)].fg, Color::DarkGray);");
  ("src/bottom_pane/voice_strip_tests.rs", 137, "Color", "Magenta", "assert_eq!(buffer[(22, 1)].fg, Color::Magenta);");
  ("src/chatwidget/plugin_catalog.rs", 409, "Span", "from", "Span::from(key_hint::plain(KeyCode::Enter)),");
  ("src/chatwidget/plugin_catalog.rs", 412, "Span", "from", "Span::from(key_hint::plain(KeyCode::Esc)),");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 46, "Color", "Red", "assert!(buffer.content.iter().all(|cell| cell.bg != Color::Red));");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 53, "Color", "Red", "assert_eq!(marker.fg, Color::Red);");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 54, "Color", "Red", "assert_ne!(marker.bg, Color::Red);");
  ("src/chatwidget/realtime_split_flap.rs", 146, "Style", "new", "let board_style = Style::new().bg(Color::Black).fg(Color::Gray);");
  ("src/chatwidget/realtime_split_flap.rs", 146, "Color", "Black", "let board_style = Style::new().bg(Color::Black).fg(Color::Gray);");
  ("src/chatwidget/realtime_split_flap.rs", 146, "Color", "Gray", "let board_style = Style::new().bg(Color::Black).fg(Color::Gray);");
  ("src/chatwidget/realtime_split_flap.rs", 192, "Color", "DarkGray", "style = style.fg(Color::DarkGray);");
  ("src/chatwidget/realtime_split_flap.rs", 195, "Color", "Cyan", "Color::Cyan");
  ("src/chatwidget/realtime_split_flap.rs", 197, "Color", "Magenta", "Color::Magenta");
  ("src/chatwidget/realtime_split_flap.rs", 203, "Color", "Cyan", "style = style.fg(span.style.fg.unwrap_or(Color::Cyan));");
  ("src/chatwidget/realtime_split_flap.rs", 205, "Color", "Magenta", "style = style.fg(Color::Magenta);");
  ("src/chatwidget/realtime_split_flap.rs", 216, "Span", "styled", "line.line.spans.push(Span::styled(text, style));");
  ("src/chatwidget/realtime_split_flap.rs", 235, "Span", "styled", "line.line.spans.push(Span::styled(");
  ("src/chatwidget/realtime_split_flap.rs", 237, "Color", "DarkGray", "board_style.fg(Color::DarkGray),");
  ("src/chatwidget/realtime_split_flap.rs", 244, "Span", "styled", ".push(Span::styled(\" \".repeat(padding), board_style));");
  ("src/chatwidget/realtime_split_flap_tests.rs", 16, "Span", "raw", "vec![Line::from(vec![Span::raw(\"› \"), Span::raw(self.0.clone())])]");
  ("src/chatwidget/realtime_split_flap_tests.rs", 16, "Span", "raw", "vec![Line::from(vec![Span::raw(\"› \"), Span::raw(self.0.clone())])]");
  ("src/chatwidget/realtime_split_flap_tests.rs", 105, "Color", "Black", "assert!(buffer.content.iter().all(|tile| tile.bg == Color::Black));");
  ("src/chatwidget/realtime_split_flap_tests.rs", 106, "Color", "Cyan", "assert_eq!(buffer[(0, 0)].fg, Color::Cyan);");
  ("src/chatwidget/realtime_split_flap_tests.rs", 112, "Color", "Cyan", "(\"user\", MotionMode::Animated, Some(Color::Cyan)),");
  ("src/chatwidget/realtime_split_flap_tests.rs", 113, "Color", "Magenta", "(\"assistant\", MotionMode::Animated, Some(Color::Magenta)),");
  ("src/chatwidget/realtime_split_flap_tests.rs", 141, "Color", "Gray", "(motion_mode == MotionMode::Animated).then_some(Color::Gray)");
  ("src/chatwidget/realtime_tests/transcripts.rs", 750, "Color", "Red", "assert_eq!(marker.style.fg, Some(ratatui::style::Color::Red));");
  ("src/chatwidget/realtime_tests/transcripts.rs", 755, "Modifier", "BOLD", ".contains(ratatui::style::Modifier::BOLD)");
  ("src/chatwidget/rendering.rs", 135, "Span", "styled", "Span::styled(key, crate::style::accent_style()),");
  ("src/chatwidget/rendering.rs", 619, "Style", "default", "let paragraph = HyperlinkParagraph::new(&lines, Style::default());");
  ("src/chatwidget/rendering_tests.rs", 254, "Color", "Reset", "assert_ne!(frame[(0, 1)].bg, ratatui::style::Color::Reset);");
  ("src/chatwidget/rendering_tests.rs", 260, "Modifier", "BOLD", "ratatui::style::Modifier::BOLD");
  ("src/chatwidget/rendering_tests.rs", 263, "Modifier", "empty", "assert_eq!(frame[(5, 5)].modifier, ratatui::style::Modifier::empty());");
  ("src/chatwidget/tests/exec_flow.rs", 267, "Color", "Red", "(\" (exit 1)\".to_string(), Some(ratatui::style::Color::Red)),");
  ("src/chatwidget/tests/exec_flow.rs", 269, "Color", "Red", "(\" (exit 2)\".to_string(), Some(ratatui::style::Color::Red)),");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 193, "Modifier", "DIM", "!copy.modifier.contains(ratatui::style::Modifier::DIM),");
  ("src/chatwidget/tests/popups_and_settings.rs", 889, "Modifier", "DIM", "assert!(cell.modifier.contains(ratatui::style::Modifier::DIM));");
  ("src/chatwidget/tests/popups_and_settings.rs", 891, "Modifier", "BOLD", "ratatui::style::Modifier::BOLD | ratatui::style::Modifier::ITALIC");
  ("src/chatwidget/tests/popups_and_settings.rs", 891, "Modifier", "ITALIC", "ratatui::style::Modifier::BOLD | ratatui::style::Modifier::ITALIC");
  ("src/chatwidget/tests/side.rs", 380, "Color", "Reset", "style.fg.unwrap_or(ratatui::style::Color::Reset),");
  ("src/custom_terminal/tests/cursor_tests.rs", 64, "Style", "default", "buf.set_string(0, 0, title, Style::default());");
  ("src/custom_terminal/tests/cursor_tests.rs", 107, "Style", "default", "buffer.set_string(0, 0, \"anchor\", Style::default());");
  ("src/custom_terminal/tests/cursor_tests.rs", 109, "Style", "default", "buffer.set_string(10, 1, marker, Style::default());");
  ("src/custom_terminal/tests/cursor_tests.rs", 148, "Style", "default", "buffer.set_string(0, 0, \"transcript\", Style::default());");
  ("src/custom_terminal/tests/cursor_tests.rs", 149, "Style", "default", "buffer.set_string(10, 1, marker, Style::default());");
  ("src/custom_terminal/tests/cursor_tests.rs", 195, "Style", "default", ".style(Style::default().bg(rgb_color((80, 80, 80))).bold())");
  ("src/custom_terminal/tests/cursor_tests.rs", 207, "Color", "Rgb", "assert_eq!(cell.bgcolor(), vt100::Color::Rgb(80, 80, 80));");
  ("src/custom_terminal/tests/cursor_tests.rs", 235, "Style", "default", "buffer.set_string(0, 0, \"中x界\", Style::default().bg(Color::Blue));");
  ("src/custom_terminal/tests/cursor_tests.rs", 235, "Color", "Blue", "buffer.set_string(0, 0, \"中x界\", Style::default().bg(Color::Blue));");
  ("src/custom_terminal/tests/cursor_tests.rs", 268, "Style", "default", ".style(Style::default().bg(Color::Blue))");
  ("src/custom_terminal/tests/cursor_tests.rs", 268, "Color", "Blue", ".style(Style::default().bg(Color::Blue))");
  ("src/custom_terminal/tests/shading_tests.rs", 21, "Style", "default", ".style(Style::default().bg(indexed_color(/*index*/ 238)))");
  ("src/custom_terminal/tests/shading_tests.rs", 31, "Color", "Idx", ".filter(|cell| cell.bgcolor() == vt100::Color::Idx(238))");
  ("src/custom_terminal/tests/shading_tests.rs", 42, "Style", "default", "let style = Style::default().bg(bg);");
  ("src/custom_terminal/tests/shading_tests.rs", 65, "Style", "default", "let shaded = Style::default().bg(indexed_color(/*index*/ 238));");
  ("src/custom_terminal/tests/shading_tests.rs", 66, "Style", "default", "let reversed = Style::default().bold().reversed();");
  ("src/custom_terminal/tests/shading_tests.rs", 92, "Style", "default", "let style = Style::default().reversed();");
  ("src/custom_terminal.rs", 801, "Color", "Reset", "|| cell.bg != Color::Reset");
  ("src/custom_terminal.rs", 802, "Modifier", "empty", "|| cell.modifier != Modifier::empty()");
  ("src/custom_terminal.rs", 838, "Modifier", "REVERSED", "let visible_on_blank = Modifier::REVERSED");
  ("src/custom_terminal.rs", 839, "Modifier", "UNDERLINED", ".union(Modifier::UNDERLINED)");
  ("src/custom_terminal.rs", 840, "Modifier", "SLOW_BLINK", ".union(Modifier::SLOW_BLINK)");
  ("src/custom_terminal.rs", 841, "Modifier", "RAPID_BLINK", ".union(Modifier::RAPID_BLINK)");
  ("src/custom_terminal.rs", 842, "Modifier", "CROSSED_OUT", ".union(Modifier::CROSSED_OUT);");
  ("src/custom_terminal.rs", 844, "Color", "Reset", "|cell: &Cell| cell.bg != Color::Reset || cell.modifier.intersects(visible_on_blank);");
  ("src/custom_terminal.rs", 930, "Color", "Reset", "let mut fg = Color::Reset;");
  ("src/custom_terminal.rs", 931, "Color", "Reset", "let mut bg = Color::Reset;");
  ("src/custom_terminal.rs", 932, "Modifier", "empty", "let mut modifier = Modifier::empty();");
  ("src/custom_terminal.rs", 987, "Modifier", "empty", "modifier = Modifier::empty();");
  ("src/custom_terminal.rs", 988, "Color", "Reset", "fg = Color::Reset;");
  ("src/custom_terminal.rs", 989, "Color", "Reset", "bg = Color::Reset;");
  ("src/custom_terminal.rs", 1003, "Color", "Reset", "SetForegroundColor(crossterm::style::Color::Reset),");
  ("src/custom_terminal.rs", 1004, "Color", "Reset", "SetBackgroundColor(crossterm::style::Color::Reset),");
  ("src/custom_terminal.rs", 1023, "Modifier", "REVERSED", "if removed.contains(Modifier::REVERSED) {");
  ("src/custom_terminal.rs", 1026, "Modifier", "BOLD", "let intensity = Modifier::BOLD | Modifier::DIM;");
  ("src/custom_terminal.rs", 1026, "Modifier", "DIM", "let intensity = Modifier::BOLD | Modifier::DIM;");
  ("src/custom_terminal.rs", 1033, "Modifier", "ITALIC", "if removed.contains(Modifier::ITALIC) {");
  ("src/custom_terminal.rs", 1036, "Modifier", "UNDERLINED", "if removed.contains(Modifier::UNDERLINED) {");
  ("src/custom_terminal.rs", 1039, "Modifier", "CROSSED_OUT", "if removed.contains(Modifier::CROSSED_OUT) {");
  ("src/custom_terminal.rs", 1042, "Modifier", "SLOW_BLINK", "if removed.contains(Modifier::SLOW_BLINK) || removed.contains(Modifier::RAPID_BLINK) {");
  ("src/custom_terminal.rs", 1042, "Modifier", "RAPID_BLINK", "if removed.contains(Modifier::SLOW_BLINK) || removed.contains(Modifier::RAPID_BLINK) {");
  ("src/custom_terminal.rs", 1046, "Modifier", "REVERSED", "if added.contains(Modifier::REVERSED) {");
  ("src/custom_terminal.rs", 1049, "Modifier", "BOLD", "if added.contains(Modifier::BOLD) {");
  ("src/custom_terminal.rs", 1052, "Modifier", "ITALIC", "if added.contains(Modifier::ITALIC) {");
  ("src/custom_terminal.rs", 1055, "Modifier", "UNDERLINED", "if added.contains(Modifier::UNDERLINED) {");
  ("src/custom_terminal.rs", 1058, "Modifier", "DIM", "if added.contains(Modifier::DIM) {");
  ("src/custom_terminal.rs", 1061, "Modifier", "CROSSED_OUT", "if added.contains(Modifier::CROSSED_OUT) {");
  ("src/custom_terminal.rs", 1064, "Modifier", "SLOW_BLINK", "if added.contains(Modifier::SLOW_BLINK) {");
  ("src/custom_terminal.rs", 1067, "Modifier", "RAPID_BLINK", "if added.contains(Modifier::RAPID_BLINK) {");
  ("src/custom_terminal.rs", 1607, "Style", "default", "previous.set_string(0, 0, \"-\", Style::default());");
  ("src/custom_terminal.rs", 1608, "Style", "default", "previous.set_string(0, 1, \"中\", Style::default());");
  ("src/custom_terminal.rs", 1613, "Style", "default", "next.set_string(0, 0, \"\\\\\", Style::default());");
  ("src/custom_terminal.rs", 1658, "Style", "default", "previous.set_string(0, 0, before, Style::default());");
  ("src/custom_terminal.rs", 1659, "Style", "default", "next.set_string(0, 0, after, Style::default());");
  ("src/custom_terminal.rs", 1749, "Style", "default", "Style::default()");
  ("src/custom_terminal.rs", 1750, "Color", "Blue", ".bg(Color::Blue)");
  ("src/custom_terminal.rs", 1751, "Modifier", "UNDERLINED", ".add_modifier(Modifier::UNDERLINED),");
  ("src/custom_terminal.rs", 1753, "Style", "default", "next.set_string(0, 0, \"a tail\", Style::default());");
  ("src/diff_render.rs", 886, "Color", "Reset", "span.style.fg.unwrap_or(Color::Reset),");
  ("src/diff_render.rs", 889, "Modifier", "DIM", ".remove_modifier(Modifier::DIM);");
  ("src/diff_render.rs", 896, "Color", "Reset", "content_style.fg.unwrap_or(Color::Reset),");
  ("src/diff_render.rs", 1097, "Style", "default", ".map_or_else(Style::default, |bg| Style::default().bg(bg)),");
  ("src/diff_render.rs", 1097, "Style", "default", ".map_or_else(Style::default, |bg| Style::default().bg(bg)),");
  ("src/diff_render.rs", 1100, "Style", "default", ".map_or_else(Style::default, |bg| Style::default().bg(bg)),");
  ("src/diff_render.rs", 1100, "Style", "default", ".map_or_else(Style::default, |bg| Style::default().bg(bg)),");
  ("src/diff_render.rs", 1101, "Style", "default", "DiffLineType::Context => Style::default(),");
  ("src/diff_render.rs", 1106, "Style", "default", "Style::default()");
  ("src/diff_render.rs", 1131, "Color", "Black", "DiffColorLevel::Ansi16 => Color::Black,");
  ("src/diff_render.rs", 1159, "Style", "default", "Style::default().fg(light_gutter_fg(color_level))");
  ("src/diff_render.rs", 1162, "Style", "default", "Style::default().fg(light_gutter_fg(color_level))");
  ("src/diff_render.rs", 1164, "Style", "default", "(DiffTheme::Light, DiffLineType::Insert, Some(level)) => Style::default()");
  ("src/diff_render.rs", 1167, "Style", "default", "(DiffTheme::Light, DiffLineType::Delete, Some(level)) => Style::default()");
  ("src/diff_render.rs", 1183, "Style", "default", "DiffTheme::Light => Style::default().fg(Color::Green),");
  ("src/diff_render.rs", 1183, "Color", "Green", "DiffTheme::Light => Style::default().fg(Color::Green),");
  ("src/diff_render.rs", 1195, "Style", "default", "DiffTheme::Light => Style::default().fg(Color::Red),");
  ("src/diff_render.rs", 1195, "Color", "Red", "DiffTheme::Light => Style::default().fg(Color::Red),");
  ("src/diff_render.rs", 1217, "Style", "default", "(_, DiffColorLevel::Ansi16, _) => Style::default().fg(Color::Green),");
  ("src/diff_render.rs", 1217, "Color", "Green", "(_, DiffColorLevel::Ansi16, _) => Style::default().fg(Color::Green),");
  ("src/diff_render.rs", 1219, "Style", "default", "| (DiffTheme::Light, DiffColorLevel::Ansi256, Some(bg)) => Style::default().bg(bg),");
  ("src/diff_render.rs", 1222, "Style", "default", "Style::default().fg(Color::Green).bg(bg)");
  ("src/diff_render.rs", 1222, "Color", "Green", "Style::default().fg(Color::Green).bg(bg)");
  ("src/diff_render.rs", 1225, "Style", "default", "| (DiffTheme::Light, DiffColorLevel::Ansi256, None) => Style::default(),");
  ("src/diff_render.rs", 1227, "Style", "default", "| (DiffTheme::Dark, DiffColorLevel::Ansi256, None) => Style::default().fg(Color::Green),");
  ("src/diff_render.rs", 1227, "Color", "Green", "| (DiffTheme::Dark, DiffColorLevel::Ansi256, None) => Style::default().fg(Color::Green),");
  ("src/diff_render.rs", 1241, "Style", "default", "(_, DiffColorLevel::Ansi16, _) => Style::default().fg(Color::Red),");
  ("src/diff_render.rs", 1241, "Color", "Red", "(_, DiffColorLevel::Ansi16, _) => Style::default().fg(Color::Red),");
  ("src/diff_render.rs", 1243, "Style", "default", "| (DiffTheme::Light, DiffColorLevel::Ansi256, Some(bg)) => Style::default().bg(bg),");
  ("src/diff_render.rs", 1246, "Style", "default", "Style::default().fg(Color::Red).bg(bg)");
  ("src/diff_render.rs", 1246, "Color", "Red", "Style::default().fg(Color::Red).bg(bg)");
  ("src/diff_render.rs", 1249, "Style", "default", "| (DiffTheme::Light, DiffColorLevel::Ansi256, None) => Style::default(),");
  ("src/diff_render.rs", 1251, "Style", "default", "| (DiffTheme::Dark, DiffColorLevel::Ansi256, None) => Style::default().fg(Color::Red),");
  ("src/diff_render.rs", 1251, "Color", "Red", "| (DiffTheme::Dark, DiffColorLevel::Ansi256, None) => Style::default().fg(Color::Red),");
  ("src/diff_render.rs", 1256, "Style", "default", "Style::default().add_modifier(Modifier::DIM)");
  ("src/diff_render.rs", 1256, "Modifier", "DIM", "Style::default().add_modifier(Modifier::DIM)");
  ("src/diff_render.rs", 1292, "Color", "Reset", "RtSpan::from(\" reset\").fg(Color::Reset),");
  ("src/diff_render.rs", 1322, "Modifier", "DIM", "assert!(!buffer[(3, 0)].modifier.contains(Modifier::DIM));");
  ("src/diff_render.rs", 1323, "Modifier", "DIM", "assert!(!buffer[(3, 1)].modifier.contains(Modifier::DIM));");
  ("src/diff_render.rs", 1338, "Color", "Green", "assert_eq!(style.fg, Some(Color::Green));");
  ("src/diff_render.rs", 1349, "Color", "Red", "assert_eq!(style.fg, Some(Color::Red));");
  ("src/diff_render.rs", 1360, "Color", "Green", "assert_eq!(add_sign.fg, Some(Color::Green));");
  ("src/diff_render.rs", 1368, "Color", "Red", "assert_eq!(del_sign.fg, Some(Color::Red));");
  ("src/diff_render.rs", 1897, "Style", "default", "Style::default().bg(rgb_color(DARK_TC_ADD_LINE_BG_RGB))");
  ("src/diff_render.rs", 1904, "Style", "default", "Style::default().bg(rgb_color(DARK_TC_DEL_LINE_BG_RGB))");
  ("src/diff_render.rs", 1931, "Style", "default", "Style::default().bg(indexed_color(DARK_256_ADD_LINE_BG_IDX))");
  ("src/diff_render.rs", 1938, "Style", "default", "Style::default().bg(indexed_color(DARK_256_DEL_LINE_BG_IDX))");
  ("src/diff_render.rs", 1965, "Style", "default", "Style::default().bg(rgb_color((1, 2, 3)))");
  ("src/diff_render.rs", 1969, "Style", "default", "Style::default().bg(rgb_color((4, 5, 6)))");
  ("src/diff_render.rs", 1991, "Style", "default", "Style::default()");
  ("src/diff_render.rs", 2016, "Style", "default", "Style::default().bg(indexed_color(/*index*/ 22))");
  ("src/diff_render.rs", 2020, "Style", "default", "Style::default().bg(indexed_color(DARK_256_DEL_LINE_BG_IDX))");
  ("src/diff_render.rs", 2049, "Style", "default", "Style::default()");
  ("src/diff_render.rs", 2056, "Style", "default", "Style::default()");
  ("src/diff_render.rs", 2064, "Style", "default", "Style::default().fg(Color::Black)");
  ("src/diff_render.rs", 2064, "Color", "Black", "Style::default().fg(Color::Black)");
  ("src/diff_render.rs", 2072, "Style", "default", "Style::default().fg(Color::Black)");
  ("src/diff_render.rs", 2072, "Color", "Black", "Style::default().fg(Color::Black)");
  ("src/diff_render.rs", 2084, "Style", "default", "Style::default()");
  ("src/diff_render.rs", 2088, "Style", "default", "Style::default()");
  ("src/diff_render.rs", 2099, "Style", "default", "Style::default().bg(rgb_color(LIGHT_TC_ADD_LINE_BG_RGB))");
  ("src/diff_render.rs", 2106, "Style", "default", "Style::default().bg(rgb_color(LIGHT_TC_DEL_LINE_BG_RGB))");
  ("src/diff_render.rs", 2114, "Style", "default", "Style::default()");
  ("src/diff_render.rs", 2124, "Style", "default", "Style::default()");
  ("src/diff_render.rs", 2154, "Style", "default", "Style::default()");
  ("src/diff_render.rs", 2160, "Style", "default", "Style::default()");
  ("src/diff_render.rs", 2188, "Color", "Rgb", ".any(|s| matches!(s.style.fg, Some(ratatui::style::Color::Rgb(..))))");
  ("src/diff_render.rs", 2227, "Color", "Rgb", ".filter(|span| matches!(span.style.fg, Some(ratatui::style::Color::Rgb(..))))");
  ("src/diff_render.rs", 2257, "Color", "Rgb", ".all(|span| !matches!(span.style.fg, Some(ratatui::style::Color::Rgb(..))))");
  ("src/diff_render.rs", 2281, "Color", "Rgb", ".any(|s| matches!(s.style.fg, Some(ratatui::style::Color::Rgb(..))))");
  ("src/diff_render.rs", 2329, "Style", "default", "let style_a = Style::default().fg(Color::Red);");
  ("src/diff_render.rs", 2329, "Color", "Red", "let style_a = Style::default().fg(Color::Red);");
  ("src/diff_render.rs", 2330, "Style", "default", "let style_b = Style::default().fg(Color::Blue);");
  ("src/diff_render.rs", 2330, "Color", "Blue", "let style_b = Style::default().fg(Color::Blue);");
  ("src/diff_render.rs", 2352, "Style", "default", "let style = Style::default().fg(Color::Green);");
  ("src/diff_render.rs", 2352, "Color", "Green", "let style = Style::default().fg(Color::Green);");
  ("src/diff_render.rs", 2367, "Style", "default", "let style = Style::default().fg(Color::Green);");
  ("src/diff_render.rs", 2367, "Color", "Green", "let style = Style::default().fg(Color::Green);");
  ("src/diff_render.rs", 2465, "Color", "Rgb", "if let Some(ratatui::style::Color::Rgb(..)) = span.style.fg {");
  ("src/diff_render.rs", 2520, "Color", "Rgb", ".any(|s| matches!(s.style.fg, Some(ratatui::style::Color::Rgb(..))))");
  ("src/diff_render.rs", 2571, "Color", "Rgb", "assert!(matches!(expected_style.fg, Some(Color::Rgb(..))));");
  ("src/diff_render.rs", 2572, "Modifier", "DIM", "assert_eq!(actual_style, expected_style.remove_modifier(Modifier::DIM));");
  ("src/dot/cell.rs", 38, "Color", "DarkGray", "let color = self.activity.map_or(Color::DarkGray, Activity::color);");
  ("src/dot/dot_tests.rs", 104, "Modifier", "DIM", ".all(|cell| cell.modifier.contains(Modifier::DIM))");
  ("src/dot/dot_tests.rs", 155, "Modifier", "REVERSED", "assert!(nick.modifier.contains(ratatui::style::Modifier::REVERSED));");
  ("src/dot/dot_tests.rs", 165, "Modifier", "DIM", ".contains(ratatui::style::Modifier::DIM)");
  ("src/dot/live.rs", 66, "Color", "Green", "Self::Idle => Color::Green,");
  ("src/dot/live.rs", 67, "Color", "Cyan", "Self::Working => Color::Cyan,");
  ("src/dot/live.rs", 68, "Color", "Yellow", "Self::Waiting => Color::Yellow,");
  ("src/dot/live.rs", 69, "Color", "Red", "Self::Failed => Color::Red,");
  ("src/empty_state_animation_tests.rs", 314, "Color", "Reset", ".all(|cell| cell.fg == ratatui::style::Color::Reset)");
  ("src/exec_cell/compact.rs", 122, "Modifier", "DIM", "span.style = span.style.add_modifier(Modifier::DIM);");
  ("src/exec_cell/live_output_tests.rs", 163, "Style", "reset", "let base = ratatui::style::Style::reset();");
  ("src/exec_cell/live_output_tests.rs", 185, "Style", "reset", "let base = ratatui::style::Style::reset();");
  ("src/exec_cell/render.rs", 189, "Modifier", "DIM", "span.style = span.style.add_modifier(Modifier::DIM);");
  ("src/exec_cell/render.rs", 605, "Span", "from", "Span::from(layout.command_continuation.initial_prefix).dim(),");
  ("src/exec_cell/render.rs", 606, "Span", "from", "Span::from(layout.command_continuation.subsequent_prefix).dim(),");
  ("src/exec_cell/render.rs", 623, "Span", "from", "Span::from(layout.output_block.initial_prefix).dim(),");
  ("src/exec_cell/render.rs", 624, "Span", "from", "Span::from(layout.output_block.subsequent_prefix),");
  ("src/exec_cell/render.rs", 645, "Span", "from", "Span::from(layout.output_block.initial_prefix).dim(),");
  ("src/exec_cell/render.rs", 646, "Span", "from", "Span::from(layout.output_block.subsequent_prefix),");
  ("src/exec_cell/render.rs", 664, "Span", "from", "Span::from(layout.output_block.initial_prefix).dim(),");
  ("src/exec_cell/render.rs", 665, "Span", "from", "Span::from(layout.output_block.subsequent_prefix),");
  ("src/exec_cell/render.rs", 673, "Span", "from", "Span::from(layout.output_block.subsequent_prefix).dim(),");
  ("src/exec_cell/render.rs", 946, "Span", "from", "Span::from(layout.output_block.initial_prefix).dim(),");
  ("src/exec_cell/render.rs", 947, "Span", "from", "Span::from(layout.output_block.subsequent_prefix),");
  ("src/external_agent_config_migration/mod.rs", 978, "Modifier", "DIM", "buf[(2, y)].modifier.contains(ratatui::style::Modifier::DIM),");
  ("src/external_agent_config_migration/render.rs", 168, "Style", "default", "buf.set_style(action_areas[idx + 1], Style::default().dim());");
  ("src/external_agent_config_migration/source.rs", 185, "Span", "from", "let label = Span::from(format!(\"{prefix} {}. {}\", index + 1, source.label()));");
  ("src/footer_selection_tests.rs", 83, "Color", "DarkGray", "buffer[padding].bg = ratatui::style::Color::DarkGray;");
  ("src/footer_selection_tests.rs", 93, "Color", "DarkGray", "assert_eq!(buffer[padding].bg, ratatui::style::Color::DarkGray);");
  ("src/history_cell/approvals.rs", 62, "Span", "from", "Span::from(snippet).dim(),");
  ("src/history_cell/approvals.rs", 81, "Span", "from", "Span::from(target).dim(),");
  ("src/history_cell/approvals.rs", 89, "Span", "from", "let snippet = Span::from(exec_snippet(&proposed_execpolicy_amendment.command)).dim();");
  ("src/history_cell/approvals.rs", 107, "Span", "from", "Span::from(snippet).dim(),");
  ("src/history_cell/approvals.rs", 126, "Span", "from", "Span::from(target).dim(),");
  ("src/history_cell/approvals.rs", 145, "Span", "from", "Span::from(target).dim(),");
  ("src/history_cell/approvals.rs", 154, "Span", "from", "Span::from(target).dim(),");
  ("src/history_cell/approvals.rs", 163, "Span", "from", "let snippet = Span::from(snippet).dim();");
  ("src/history_cell/approvals.rs", 198, "Span", "from", "Span::from(target).dim(),");
  ("src/history_cell/approvals.rs", 209, "Span", "from", "Span::from(snippet).dim(),");
  ("src/history_cell/approvals.rs", 226, "Span", "from", "Span::from(target).dim(),");
  ("src/history_cell/approvals.rs", 237, "Span", "from", "Span::from(snippet).dim(),");
  ("src/history_cell/approvals.rs", 254, "Span", "from", "Span::from(target).dim(),");
  ("src/history_cell/approvals.rs", 290, "Span", "from", "summary.push(Span::from(files[0].clone()).dim());");
  ("src/history_cell/approvals.rs", 293, "Span", "from", "summary.push(Span::from(files.len().to_string()).dim());");
  ("src/history_cell/approvals.rs", 309, "Span", "from", "Span::from(summary).dim(),");
  ("src/history_cell/approvals.rs", 322, "Span", "from", "summary.push(Span::from(files[0].clone()).dim());");
  ("src/history_cell/approvals.rs", 325, "Span", "from", "summary.push(Span::from(files.len().to_string()).dim());");
  ("src/history_cell/approvals.rs", 341, "Span", "from", "Span::from(summary).dim(),");
  ("src/history_cell/async_questions.rs", 49, "Style", "new", "let accent = Style::new().fg(accent_color_on(/*background*/ None));");
  ("src/history_cell/async_questions.rs", 64, "Span", "styled", "Span::styled(\"? \", accent),");
  ("src/history_cell/base_tests.rs", 36, "Style", "new", "let restyled = lines[0].clone().style(Style::new().on_blue());");
  ("src/history_cell/hook_cell.rs", 576, "Modifier", "DIM", "assert!(lines[0].spans[0].style.add_modifier.contains(Modifier::DIM));");
  ("src/history_cell/hook_cell.rs", 577, "Style", "default", "assert_eq!(lines[0].spans[1].style, Style::default());");
  ("src/history_cell/hook_cell.rs", 727, "Color", "Red", "assert_eq!(lines[0].spans[0].style.fg, Some(Color::Red));");
  ("src/history_cell/hook_cell.rs", 732, "Modifier", "BOLD", ".contains(Modifier::BOLD)");
  ("src/history_cell/mcp.rs", 496, "Style", "default", "docs_line.style(Style::default().add_modifier(Modifier::DIM)),");
  ("src/history_cell/mcp.rs", 496, "Modifier", "DIM", "docs_line.style(Style::default().add_modifier(Modifier::DIM)),");
  ("src/history_cell/mcp.rs", 543, "Style", "default", "Some(McpServerConnectionStatus::NotStarted) => (\"not started\", Style::default().dim()),");
  ("src/history_cell/mcp.rs", 544, "Style", "default", "Some(McpServerConnectionStatus::Disabled) => (\"disabled\", Style::default().dim()),");
  ("src/history_cell/mcp.rs", 545, "Style", "default", "Some(McpServerConnectionStatus::Cancelled) => (\"cancelled\", Style::default().dim()),");
  ("src/history_cell/mcp.rs", 556, "Style", "default", "None => (\"unknown\", Style::default().dim()),");
  ("src/history_cell/mcp_tests.rs", 60, "Style", "default", "(\"cancelled\", Style::default().dim()),");
  ("src/history_cell/mcp_tests.rs", 62, "Style", "default", "(\"deferred\", Style::default().dim()),");
  ("src/history_cell/mcp_tests.rs", 63, "Style", "default", "(\"disabled\", Style::default().dim()),");
  ("src/history_cell/mcp_tests.rs", 66, "Style", "default", "(\"unknown\", Style::default().dim()),");
  ("src/history_cell/mcp_tests.rs", 127, "Style", "default", "let neutral = Style::default().dim();");
  ("src/history_cell/messages.rs", 88, "Span", "from", "spans.push(Span::from(segment.to_string()));");
  ("src/history_cell/messages.rs", 91, "Span", "styled", "spans.push(Span::styled(segment.to_string(), element_style));");
  ("src/history_cell/messages.rs", 100, "Span", "from", "spans.push(Span::from(segment.to_string()));");
  ("src/history_cell/messages.rs", 118, "Color", "Indexed", "Some(Color::Indexed(index)) => index < 16,");
  ("src/history_cell/messages.rs", 119, "Color", "Rgb", "Some(Color::Rgb(..) | Color::Reset) | None => false,");
  ("src/history_cell/messages.rs", 119, "Color", "Reset", "Some(Color::Rgb(..) | Color::Reset) | None => false,");
  ("src/history_cell/messages.rs", 122, "Color", "Reset", "if accent == Color::Reset || unresolved_background {");
  ("src/history_cell/messages.rs", 410, "Style", "default", "let summary_style = Style::default().dim().italic();");
  ("src/history_cell/messages_tests.rs", 16, "Modifier", "BOLD", "for (text, modifier) in [(\"testing\", Modifier::BOLD), (\"hello\", Modifier::ITALIC)] {");
  ("src/history_cell/messages_tests.rs", 16, "Modifier", "ITALIC", "for (text, modifier) in [(\"testing\", Modifier::BOLD), (\"hello\", Modifier::ITALIC)] {");
  ("src/history_cell/messages_tests.rs", 229, "Color", "Red", "assert_eq!(marker.style.fg, Some(Color::Red));");
  ("src/history_cell/messages_tests.rs", 230, "Modifier", "BOLD", "assert!(marker.style.add_modifier.contains(Modifier::BOLD));");
  ("src/history_cell/messages_tests.rs", 239, "Color", "Red", ".any(|span| span.content == \"› \" && span.style.fg != Some(Color::Red))");
  ("src/history_cell/messages_tests.rs", 380, "Modifier", "UNDERLINED", "span.content == \"src/lib.rs:42\" && span.style.add_modifier.contains(Modifier::UNDERLINED)");
  ("src/history_cell/messages_tests.rs", 393, "Modifier", "UNDERLINED", "&& span.style.add_modifier.contains(Modifier::UNDERLINED)");
  ("src/history_cell/messages_tests.rs", 460, "Modifier", "UNDERLINED", "span.content == \"src\\\\lib.rs:42\" && span.style.add_modifier.contains(Modifier::UNDERLINED)");
  ("src/history_cell/mod.rs", 381, "Style", "default", "let paragraph = HyperlinkParagraph::new(&hyperlink_lines, Style::default());");
  ("src/history_cell/patches.rs", 138, "Modifier", "DIM", "span.style = span.style.add_modifier(Modifier::DIM);");
  ("src/history_cell/plans.rs", 290, "Style", "default", "StepStatus::Completed => (\"✔ \", Style::default().crossed_out().dim()),");
  ("src/history_cell/plans.rs", 291, "Style", "default", "StepStatus::InProgress => (\"□ \", Style::default().fg(accent_color()).bold()),");
  ("src/history_cell/plans.rs", 292, "Style", "default", "StepStatus::Pending => (\"□ \", Style::default().dim()),");
  ("src/history_cell/plans.rs", 329, "Style", "default", "StepStatus::Completed => (\"✔ \", Style::default().crossed_out().dim()),");
  ("src/history_cell/plans.rs", 330, "Style", "default", "StepStatus::InProgress => (\"□ \", Style::default().fg(accent_color()).bold()),");
  ("src/history_cell/plans.rs", 331, "Style", "default", "StepStatus::Pending => (\"□ \", Style::default().dim()),");
  ("src/history_cell/request_user_input.rs", 52, "Style", "default", "Style::default(),");
  ("src/history_cell/request_user_input.rs", 69, "Style", "default", "source.span_style = Style::default();");
  ("src/history_cell/request_user_input.rs", 85, "Style", "default", "Style::default().fg(accent_color()),");
  ("src/history_cell/request_user_input.rs", 98, "Style", "default", "Style::default().fg(accent_color()),");
  ("src/history_cell/request_user_input.rs", 106, "Style", "default", "Style::default().fg(accent_color()),");
  ("src/history_cell/request_user_input.rs", 112, "Style", "default", "Style::default().fg(accent_color()),");
  ("src/history_cell/request_user_input.rs", 126, "Style", "default", "Style::default().fg(accent_color()),");
  ("src/history_cell/request_user_input.rs", 189, "Span", "from", "let line = HyperlinkLine::new(Line::from(Span::from(text.to_string()).set_style(style)));");
  ("src/history_cell/separators_tests.rs", 187, "Color", "Reset", "vec![(Color::Reset, Color::Reset, Modifier::DIM); text_width]");
  ("src/history_cell/separators_tests.rs", 187, "Color", "Reset", "vec![(Color::Reset, Color::Reset, Modifier::DIM); text_width]");
  ("src/history_cell/separators_tests.rs", 187, "Modifier", "DIM", "vec![(Color::Reset, Color::Reset, Modifier::DIM); text_width]");
  ("src/history_cell/session.rs", 29, "Span", "from", "spans.push(Span::from(\"│ \").dim());");
  ("src/history_cell/session.rs", 32, "Span", "from", "spans.push(Span::from(\" \".repeat(content_width - used_width)).dim());");
  ("src/history_cell/session.rs", 34, "Span", "from", "spans.push(Span::from(\" │\").dim());");
  ("src/history_cell/spoken_artifacts.rs", 93, "Span", "styled", "line.line.spans.push(Span::styled(content, style));");
  ("src/history_cell/spoken_artifacts.rs", 99, "Span", "styled", ".push(Span::styled(content[..start].to_string(), style));");
  ("src/history_cell/spoken_artifacts.rs", 101, "Span", "styled", "line.line.spans.push(Span::styled(");
  ("src/history_cell/spoken_artifacts.rs", 103, "Modifier", "UNDERLINED", "style.add_modifier(Modifier::UNDERLINED),");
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

(* Production deviations fixed this round, in
   Codex_center_pins_usage_plugins_provider_ratelimit_
   surface against app/plugin_mentions.rs lines 104/115/
   119 and app/provider/editor.rs line 110: display name,
   description/marketplace fallback and the provider-form
   displayed-value comparison trimmed with OCaml
   String.trim (ASCII whitespace only) where upstream
   uses Rust str::trim (Unicode White_Space, via
   Codex_markdown_table_render.trim_whitespace), so an
   NBSP/ideographic-space-only plugin name or description
   was shown instead of falling back, Unicode padding
   survived in rendered labels, and a provider form whose
   original differed only by Unicode padding reported a
   spurious change (empty-state / error-state journey:
   blank labels and phantom dirty forms).  Negative
   probes pin each.  Working spinner, approval overlay
   and bottom-pane semantics untouched. *)
let plugin_provider_trim_pin =
  let nbsp = "\xc2\xa0" in
  let ideo = "\xe3\x80\x80" in
  let module C =
    Codex_center_pins_usage_plugins_provider_ratelimit_surface
  in
  C.plugin_mention_display_name
    ~interface_name:(Some (nbsp ^ ideo)) ~name:"fallback"
  = "fallback"
  && C.plugin_mention_display_name
       ~interface_name:(Some (ideo ^ "hi" ^ nbsp))
       ~name:"fallback"
     = "hi"
  && C.plugin_mention_description
       ~short_description:(Some (nbsp ^ ideo))
       ~marketplace_name:(ideo ^ "market" ^ nbsp)
     = Some "market"
  && C.plugin_mention_description
       ~short_description:None
       ~marketplace_name:(nbsp ^ ideo)
     = None
  && C.provider_form_change
       ~original:(Some (nbsp ^ "value" ^ ideo))
       ~value:"value"
     = None
  && C.provider_form_change
       ~original:(Some (nbsp ^ ideo)) ~value:""
     = None
  && C.provider_form_change
       ~original:(Some "value") ~value:"other"
     = Some "other"

let render_style_analytics_spoken_artifacts_pin =
  List.length embodied_entries = 700
  && count_kind "Color" = 251
  && count_kind "Style" = 190
  && count_kind "Modifier" = 159
  && count_kind "Span" = 100
  && List.length distinct_files = 125
  && count_head "Style" "default" = 180
  && count_head "Color" "Reset" = 62
  && count_head "Span" "from" = 55
  && (match embodied_entries with
      | (path, line, kind, head, _) :: _ ->
          path = "src/analytics/activity_chart/palette.rs"
          && line = 79 && kind = "Style" && head = "default"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, kind, head, _ ->
          path = "src/history_cell/spoken_artifacts.rs"
          && line = 103 && kind = "Modifier"
          && head = "UNDERLINED"
      | exception _ -> false)
  && plugin_provider_trim_pin
