(* Status-line / banner checks: body transcription.
   Upstream: bottom_pane cluster (status_line_setup 15, status_line_style 10 (incl. const CHILD), status_line_tests 6, tests/actionable_banner_tests 6, tests/picker_hint_tests 2)
   at 52baeae (39 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: inputs, keys, widths,
   snapshot names and asserted text/styles follow
   upstream; executable semantic pins for the
   pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty
   shapes registered only, no replacement. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/bottom_pane/status_line_setup.rs ---- *)

(* src/bottom_pane/status_line_setup.rs:468 *)
let configured_aliases_keep_their_first_position () =
  scenario
    [ Setup "let configured = [\"project\", \"model-name\", \
      \"project-name\", \"invalid\"].map(str::to_string);";
      Setup "let rows = StatusSurfacePreviewData::default().picker_item \
      s( Some(&configured), StatusLineItem::description, |item| \
      Some(item.preview_item()), );";
      Setup "let enabled = rows .iter() .filter(|row| row.enabled) \
      .map(|row| row.id.as_str()) .collect::<Vec<_>>();";
      Check "assert_eq!(enabled, [\"project-name\", \"model\"]);";
      Check "assert_eq!( rows.iter().filter(|row| row.id == \
      \"project-name\").count(), 1 );" ]

(* src/bottom_pane/status_line_setup.rs:488 *)
let context_used_accepts_context_usage_legacy_id () =
  scenario
    [ Check "assert_eq!(StatusLineItem::ContextUsed.to_string(), \
      \"context-used\");";
      Check "assert_eq!( \"context-used\".parse::<StatusLineItem>(), \
      Ok(StatusLineItem::ContextUsed) );";
      Check "assert_eq!( \"context-usage\".parse::<StatusLineItem>(), \
      Ok(StatusLineItem::ContextUsed) );" ]

(* src/bottom_pane/status_line_setup.rs:501 *)
let context_remaining_is_selectable_id () =
  scenario
    [ Check "assert_eq!( \"context-remaining\".parse::<StatusLineItem>(), \
       Ok(StatusLineItem::ContextRemaining) );";
      Check "assert_eq!( StatusLineItem::ContextRemaining.to_string(), \
      \"context-remaining\" );" ]

(* src/bottom_pane/status_line_setup.rs:513 *)
let thread_usage_items_are_independently_selectable () =
  scenario
    [ Check "assert_eq!( \"thread-credits\".parse::<StatusLineItem>(), \
      Ok(StatusLineItem::ThreadCredits) );";
      Check "assert_eq!( \"estimated-thread-cost\".parse::<StatusLineItem \
      >(), Ok(StatusLineItem::EstimatedThreadCost) );" ]

(* src/bottom_pane/status_line_setup.rs:525 *)
let project_name_is_canonical_and_accepts_legacy_ids () =
  scenario
    [ Check "assert_eq!(StatusLineItem::ProjectRoot.to_string(), \
      \"project-name\");";
      Check "assert_eq!( \"project-name\".parse::<StatusLineItem>(), \
      Ok(StatusLineItem::ProjectRoot) );";
      Check "assert_eq!( \"project\".parse::<StatusLineItem>(), \
      Ok(StatusLineItem::ProjectRoot) );";
      Check "assert_eq!( \"project-root\".parse::<StatusLineItem>(), \
      Ok(StatusLineItem::ProjectRoot) );" ]

(* src/bottom_pane/status_line_setup.rs:542 *)
let model_is_canonical_and_accepts_model_name_legacy_id () =
  scenario
    [ Check "assert_eq!(StatusLineItem::ModelName.to_string(), \"model\");";
      Check "assert_eq!( \"model\".parse::<StatusLineItem>(), \
      Ok(StatusLineItem::ModelName) );";
      Check "assert_eq!( \"model-name\".parse::<StatusLineItem>(), \
      Ok(StatusLineItem::ModelName) );" ]

(* src/bottom_pane/status_line_setup.rs:555 *)
let reasoning_is_selectable_id () =
  scenario
    [ Check "assert_eq!(StatusLineItem::Reasoning.to_string(), \
      \"reasoning\");";
      Check "assert_eq!( \"reasoning\".parse::<StatusLineItem>(), \
      Ok(StatusLineItem::Reasoning) );" ]

(* src/bottom_pane/status_line_setup.rs:564 *)
let run_state_is_canonical_and_accepts_status_legacy_id () =
  scenario
    [ Check "assert_eq!(StatusLineItem::Status.to_string(), \"run-state\");";
      Check "assert_eq!( \"run-state\".parse::<StatusLineItem>(), \
      Ok(StatusLineItem::Status) );";
      Check "assert_eq!( \"status\".parse::<StatusLineItem>(), \
      Ok(StatusLineItem::Status) );" ]

(* src/bottom_pane/status_line_setup.rs:577 *)
let git_summary_items_are_selectable_ids () =
  scenario
    [ Check "assert_eq!( \"pull-request-number\".parse::<StatusLineItem>( \
      ), Ok(StatusLineItem::PullRequestNumber) );";
      Check "assert_eq!( \"branch-changes\".parse::<StatusLineItem>(), \
      Ok(StatusLineItem::BranchChanges) );" ]

(* src/bottom_pane/status_line_setup.rs:589 *)
let parse_status_line_items_accepts_title_only_variants () =
  scenario
    [ Setup "let items = [\"run-state\", \"task-progress\"] .into_iter() \
      .map(str::parse::<StatusLineItem>) .collect::<Result<Vec<_>, \
      _>>();";
      Check "assert_eq!( items, Ok(vec![StatusLineItem::Status, \
      StatusLineItem::TaskProgress,]) );" ]

(* src/bottom_pane/status_line_setup.rs:601 *)
let preview_fills_missing_runtime_values_with_placeholders () =
  scenario
    [ Setup "let preview_data = StatusSurfacePreviewData::from_iter([ \
      ( StatusLineItem::ModelName.preview_item(), \
      \"gpt-5\".to_string(), ), ( \
      StatusLineItem::ThreadTitle.preview_item(), \"Roadmap \
      cleanup\".to_string(), ), ]);";
      Setup "let preview = preview_data.status_line_for_items( [ \
      StatusLineItem::ModelName, StatusLineItem::GitBranch, \
      StatusLineItem::ThreadTitle, ], true, );";
      Check "assert_eq!( preview.unwrap().line.to_string(), \"gpt-5 · \
      feat/awesome-feature · Roadmap cleanup\" );" ]

(* src/bottom_pane/status_line_setup.rs:627 *)
let picker_previews_the_pr_link_and_preserves_the_color_preference () =
  scenario
    [ Setup "let url = \"https://example.com/pr/42\";";
      Act "for use_theme_colors in [false, true] { let (tx, mut rx) \
      = unbounded_channel();";
      Setup "let mut preview = StatusSurfacePreviewData::from_iter([( \
      StatusLineItem::PullRequestNumber.preview_item(), \"PR #42\", )]);";
      Act "preview.pull_request_url = Some(url.to_owned());";
      Setup "let mut view = StatusLineSetupView::new( \
      Some(&[StatusLineItem::PullRequestNumber.to_string()]), \
      use_theme_colors, StatuslineProviderActions::Hidden, preview, \
      AppEventSender::new(tx), \
      crate::keymap::RuntimeKeymap::default_list(), );";
      Setup "let output = render_lines(&view, 80);";
      Check "assert!(output.contains(&crate::terminal_hyperlinks::osc8_ \
      hyperlink(url, \"P\")));";
      Act "view.handle_key_event(crossterm::event::KeyCode::Enter.into());";
      Check "assert!(matches!( rx.try_recv(), \
      Ok(AppEvent::StatusLineSetup { use_theme_colors: saved, .. }) \
      if saved == use_theme_colors ));";
      Act "}" ]

(* src/bottom_pane/status_line_setup.rs:655 *)
let setup_view_snapshot_uses_runtime_preview_values () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let view = StatusLineSetupView::new( Some(&[ \
      StatusLineItem::ModelName.to_string(), \
      StatusLineItem::CurrentDir.to_string(), \
      StatusLineItem::GitBranch.to_string(), ]), true, \
      StatuslineProviderActions::Hidden, \
      StatusSurfacePreviewData::fro ...";
      Snapshot "assert_snapshot!(render_lines(&view, 72));" ]

(* src/bottom_pane/status_line_setup.rs:691 *)
let setup_view_snapshot_includes_thread_usage_items () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let view = StatusLineSetupView::new( Some(&[ \
      StatusLineItem::ThreadCredits.to_string(), \
      StatusLineItem::EstimatedThreadCost.to_string(), ]), true, \
      StatuslineProviderActions::Hidden, \
      StatusSurfacePreviewData::from_iter([ ( StatusLineItem: ...";
      Snapshot "assert_snapshot!(render_lines(&view, 100));" ]

(* src/bottom_pane/status_line_setup.rs:718 *)
let setup_view_snapshot_includes_hostname () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let view = StatusLineSetupView::new( Some(&[ \
      StatusLineItem::Hostname.to_string(), \
      StatusLineItem::CurrentDir.to_string(), ]), true, \
      StatuslineProviderActions::Hidden, \
      StatusSurfacePreviewData::from_iter([ ( \
      StatusLineItem::Hostname.prev ...";
      Snapshot "assert_snapshot!( render_lines(&view, 100) .lines() \
      .map(str::trim_end) .collect::<Vec<_>>() .join(\"\\n\") );" ]

(* ---- src/bottom_pane/status_line_style.rs ---- *)

(* src/bottom_pane/status_line_style.rs:256 *)
let status_line_segments_preserve_order_and_plain_text () =
  scenario
    [ Setup "let line = status_line_from_segments_with_resolver( [ \
      (StatusLineItem::ModelName, \"gpt-5\".to_string()), \
      (StatusLineItem::CurrentDir, \"/repo\".to_string()), \
      (StatusLineItem::GitBranch, \"main\".to_string()), ], true, None, \
      None, |_| None, ) ...";
      Check "assert_eq!(line_text(&line), \"gpt-5 · /repo · main\");";
      Check "assert_eq!(line.spans[0].style.fg, Some(Color::Cyan));";
      Check "assert!(!line.spans[0].style.add_modifier.contains(Modifie \
      r::DIM));";
      Check "assert_eq!(line.spans[2].style.fg, Some(Color::Green));";
      Check "assert!(!line.spans[2].style.add_modifier.contains(Modifie \
      r::DIM));";
      Check "assert_eq!(line.spans[4].style.fg, Some(Color::Magenta));";
      Check "assert!(!line.spans[4].style.add_modifier.contains(Modifie \
      r::DIM));" ]

(* src/bottom_pane/status_line_style.rs:281 *)
let status_line_segments_use_secondary_separators_and_theme_styles_first () =
  scenario
    [ Setup "let line = status_line_from_segments_with_resolver( [ \
      (StatusLineItem::ModelName, \"gpt-5\".to_string()), \
      (StatusLineItem::ContextUsed, \"Context 12% used\".to_string()), \
      ], true, None, None, |accent| match accent { \
      StatusLineAccent::Model = ...";
      Check "assert_eq!(line.spans[0].style.fg, Some(Color::Red));";
      Check "assert!(!line.spans[0].style.add_modifier.contains(Modifie \
      r::DIM));";
      Check "assert_eq!(line.spans[1].style, secondary_text_style());";
      Check "assert_eq!(line.spans[2].style.fg, Some(Color::Green));";
      Check "assert!(!line.spans[2].style.add_modifier.contains(Modifie \
      r::DIM));" ]

(* src/bottom_pane/status_line_style.rs:306 *)
let thread_usage_items_share_an_accent_and_secondary_separator () =
  scenario
    [ Setup "let line = status_line_from_segments_with_resolver( [ \
      (StatusLineItem::ThreadCredits, \"5.2 credits\".to_string()), \
      (StatusLineItem::EstimatedThreadCost, \"~$0.21\".to_string()), ], \
      true, None, None, |_| None, ) .expect(\"thread usage status ...";
      Check "assert_eq!(line_text(&line), \"5.2 credits · ~$0.21\");";
      Check "assert_eq!(line.spans[0].style, line.spans[2].style);";
      Check "assert_eq!(line.spans[1].style, secondary_text_style());" ]

(* src/bottom_pane/status_line_style.rs:327 *)
let status_line_segments_soften_rgb_theme_styles_without_dimming_text () =
  scenario
    [ Setup "let colors = crate::terminal_probe::DefaultColors { fg: \
      (255, 255, 255), bg: (0, 0, 0), };";
      Act "crate::terminal_palette::with_test_default_colors(colors, \
      || { let line = status_line_from_segments_with_resolver( \
      [(StatusLineItem::ModelName, \"gpt-5\".to_string())], true, None, \
      None, |_| Some(Style::default().fg(Color::Rgb(255, 0, 0))) ..." ]

(* src/bottom_pane/status_line_style.rs:355 *)
let status_line_segments_can_disable_theme_colors () =
  scenario
    [ Setup "let line = status_line_from_segments_with_resolver( [ \
      (StatusLineItem::ModelName, \"gpt-5\".to_string()), \
      (StatusLineItem::ContextUsed, \"Context 12% used\".to_string()), \
      ], false, None, None, |_| Some(Style::default().red()), ) \
      .expect(\"sta ...";
      Check "assert_eq!(line_text(&line), \"gpt-5 · Context 12% used\");";
      Check "assert_eq!(line.spans[0].style, secondary_text_style());";
      Check "assert_eq!(line.spans[1].style, secondary_text_style());";
      Check "assert_eq!(line.spans[2].style, secondary_text_style());" ]

(* src/bottom_pane/status_line_style.rs:376 *)
let pull_request_number_uses_link_style () =
  scenario
    [ Setup "let line = status_line_from_segments_with_resolver( \
      [(StatusLineItem::PullRequestNumber, \"PR #20252\".to_string())], \
      false, None, None, |_| None, ) .expect(\"status line\") .line;";
      Check "assert_eq!(line.spans[0].style, \
      secondary_text_style().underlined());" ]

(* src/bottom_pane/status_line_style.rs:391 *)
let status_line_segments_return_none_when_empty () =
  scenario
    [ Check "assert_eq!( status_line_from_segments_with_resolver( \
      Vec::<(StatusLineItem, String)>::new(), true, None, None, |_| \
      None, ), None );" ]

(* src/bottom_pane/status_line_style.rs:405 *)
let light_status_line_corrects_pale_custom_theme_colors () =
  scenario
    [ Setup "use ratatui::buffer::Buffer;";
      Setup "use ratatui::layout::Rect;";
      Setup "use ratatui::widgets::Widget;";
      Setup "let colors = crate::terminal_probe::DefaultColors { fg: \
      (30, 30, 30), bg: (255, 255, 255), };";
      Act "crate::terminal_palette::with_test_default_colors(colors, \
      || { let line = status_line_from_segments_with_resolver( [ \
      (StatusLineItem::ModelName, \"gpt-5\".to_string()), \
      (StatusLineItem::CurrentDir, \"~/code\".to_string()), ( \
      StatusLineItem:: ..." ]

(* src/bottom_pane/status_line_style.rs:448 *)
let status_line_theme_colors_at_limited_color_depths () =
  scenario
    [ Setup "use ratatui::buffer::Buffer;";
      Setup "use ratatui::layout::Rect;";
      Setup "use ratatui::widgets::Widget;";
      Setup "const CHILD: &str = \"CODEX_STATUS_LINE_COLOR_TEST_CHILD\";";
      Setup "let Ok(level) = std::env::var(CHILD) else { for level in \
      [\"0\", \"1\"] { let output = \
      std::process::Command::new(std::env::current_exe().unwrap()) \
      .args([ \"--exact\", \"bottom_pane::status_line_style::tests::statu \
      s_line_theme_colors_at_limite ...";
      Check "assert!( output.status.success(), \"level {level}: \
      {}\\n{}\", String::from_utf8_lossy(&output.stdout), \
      String::from_utf8_lossy(&output.stderr) );";
      Act "} return;";
      Act "};";
      Setup "let theme = crate::render::highlight::resolve_theme_by_nam \
      e( \"coldark-dark\", None, ) .unwrap();";
      Act "crate::render::highlight::set_syntax_theme(theme);";
      Setup "let line = status_line_from_segments( [ \
      (StatusLineItem::ModelName, \"gpt-5\".to_string()), \
      (StatusLineItem::CurrentDir, \"~/code\".to_string()), \
      (StatusLineItem::UsedTokens, \"12k tokens\".to_string()), ], \
      true, None, None, ) .expect(\"status ...";
      Act "if level == \"0\" { assert_eq!( line.spans .iter() \
      .map(|span| span.style.fg) .collect::<Vec<_>>(), \
      vec![Some(Color::Reset); line.spans.len()] );";
      Act "} else { let area = Rect::new( 0, 0, 30, 1, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "line.render(area, &mut buffer);";
      Snapshot "insta::assert_snapshot!(format!(\"{buffer:?}\"), @r###\" \
      Buffer { area: Rect { x: 0, y: 0, width: 30, height: 1 }, \
      content: [ \"gpt-5 · ~/code · 12k tokens \", ], styles: [ x: 0, \
      y: 0, fg: Cyan, bg: Reset, underline: Reset, modifier: NONE, x: \
      ...";
      Act "}" ]

(* src/bottom_pane/status_line_style.rs:453 *)
let child = "CODEX_STATUS_LINE_COLOR_TEST_CHILD"

(* ---- src/bottom_pane/status_line_tests.rs ---- *)

(* src/bottom_pane/status_line_tests.rs:16 *)
let clipped_links_keep_their_cells_after_a_halfwidth_katakana_grapheme () =
  scenario
    [ Setup "let project_url = \"https://example.com/project\";";
      Setup "let pr_url = \"https://example.com/pr/42\";";
      Setup "let mut line = HyperlinkLine::default();";
      Act "line.push_span(\"ｶﾞ\".into(), Some(project_url));";
      Act "line.push_span(\" · \".into(), None);";
      Act "line.push_span(\"PR #42\".into(), Some(pr_url));";
      Setup "let area = Rect::new( 0, 0, 10, 1, );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "StatusLine::from(line).render(area, &mut buf, \
      StatusLineFocus::Focused);";
      Check "assert_eq!(buf[(0, 0)].symbol(), \
      osc8_hyperlink(project_url, \"ｶﾞ\"));";
      Act "for (x, ch) in (2..5).zip(\" · \".chars()) { \
      assert_eq!(buf[(x, 0)].symbol(), ch.to_string());";
      Act "} for (x, ch) in (5..9).zip(\"PR #\".chars()) { assert_eq!( \
      buf[(x, 0)].symbol(), osc8_hyperlink(pr_url, &ch.to_string()) );";
      Act "} assert_eq!(buf[(9, 0)].symbol(), \"…\");" ]

(* src/bottom_pane/status_line_tests.rs:43 *)
let arabic_prefix_keeps_link_on_the_painted_cells_at_exact_fit_and_overflow () =
  scenario
    [ Setup "let url = \"https://example.com/pr/42\";";
      Setup "let mut line = HyperlinkLine::from(\"لا · \");";
      Act "line.push_span(\"PR #42\".into(), Some(url));";
      Check "assert_eq!(line.width(), 11);";
      Setup "let content = StatusLine::from(line);";
      Act "for (width, visible_link) in [(11, \"PR #42\"), (10, \"PR \
      #\")] { let area = Rect::new( 0, 0, width, 1);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "content.render(area, &mut buf, StatusLineFocus::Focused);";
      Check "assert_eq!(buf[(4, 0)].symbol(), \" \");";
      Act "for (x, ch) in (5..width).zip(visible_link.chars()) { \
      assert_eq!(buf[(x, 0)].symbol(), osc8_hyperlink(url, \
      &ch.to_string()));";
      Act "} if width < 11 { assert_eq!(buf[(width - 1, 0)].symbol(), \"…\");";
      Act "} }" ]

(* src/bottom_pane/status_line_tests.rs:65 *)
let prepared_tree_paints_only_the_footer_viewport () =
  scenario
    [ Setup "use crate::terminal_hyperlinks::strip_osc8;";
      Setup "let url = \"https://example.com/build\";";
      Setup "let tree: UiTree = serde_json::json!({ \
      \"type\":\"link\",\"props\":{\"href\":url},\"children\":[\"ok\\nlarge \
      build\\na\\nb\\nc\\nd\"] }) .to_string() .parse() .unwrap();";
      Setup "let prepared = StatusLine::from(tree);";
      Setup "let area = Rect::new( 1, 1, 6, 4, );";
      Setup "let mut buffer = Buffer::filled( Rect::new( 0, 0, 8, 7, \
      ), Cell::new(\".\"), );";
      Act "prepared.render(area, &mut buffer, StatusLineFocus::Focused);";
      Setup "let rows: Vec<String> = buffer .content .chunks(8) \
      .map(|row| row.iter().map(|cell| \
      strip_osc8(cell.symbol())).collect()) .collect();";
      Snapshot "insta::assert_snapshot!(rows.join(\"\\n\"));";
      Check "assert_eq!(buffer[(1, 4)].symbol(), osc8_hyperlink(url, \"a\"));";
      Check "assert_eq!(buffer[(2, 4)].symbol(), \"…\");" ]

(* src/bottom_pane/status_line_tests.rs:110 *)
let bundled_provider_fields_reflow_on_resize () =
  scenario
    [ Setup "let tree: UiTree = serde_json::json!({ \"type\": \"row\", \
      \"props\": {\"gap\": 1, \"rowGap\": 0, \"wrap\": \"wrap\"}, \"children\": [ \
      {\"type\": \"text\", \"props\": {\"color\": \"status-model\"}, \
      \"children\": [\"Codex\"]}, {\"type\": \"italic\", \"children\": \
      [\"running\"] ...";
      Setup "let fresh = || StatusLine::from(tree.clone());";
      Setup "let status = fresh();";
      Act "for (width, expected) in [ (7, \"Codex\\nrunning\"), (12, \
      \"Codex\\nrunning\"), (13, \"Codex running\"), (12, \
      \"Codex\\nrunning\"), ] { let height = \
      status.height(Size::new(width, 2));";
      Check "assert_eq!( usize::from(height), \
      expected.lines().count(), \"width {width}\" );";
      Setup "let bounds = Size::new(width, height);";
      Setup "let buffer = render(&status, bounds);";
      Check "assert_eq!(buffer, render(&fresh(), bounds), \"width {width}\");";
      Setup "let columns = usize::from(width);";
      Act "for (row, label) in buffer.content.chunks_exact(columns).z \
      ip(expected.lines()) { let text = \
      row.iter().map(Cell::symbol).collect::<String>();";
      Check "assert_eq!(text, format!(\"{label:<columns$}\"), \"width \
      {width}\");";
      Act "} let italic = buffer .content .iter() .filter(|cell| \
      cell.modifier.contains(Modifier::ITALIC)) .map(Cell::symbol) \
      .collect::<String>();";
      Check "assert_eq!(italic, \"running\", \"width {width}\");";
      Act "}" ]

(* src/bottom_pane/status_line_tests.rs:159 *)
let extension_statusline_resize_and_measurement_agree_with_fresh_paint () =
  scenario
    [ Setup "let tree: UiTree = serde_json::json!({ \"type\": \"col\", \
      \"props\": {\"gap\": 1}, \"children\": [ {\"type\": \"text\", \"props\": \
      {\"maxLines\": 2}, \"children\": [\"a界 widened text\"]}, {\"type\": \
      \"link\", \"props\": {\"href\": \"https://example.com/build\"}, \"child \
      ...";
      Setup "let fresh = || StatusLine::from(tree.clone());";
      Setup "let reused = fresh();";
      Act "for width in [3, 8, 16] { for height in 1..=4 { let \
      target = Size::new(width, height);";
      Setup "let expected = render(&fresh(), target);";
      Setup "let expected_height = fresh().height(target);";
      Act "for measured_width in [width, width + 1] { for \
      measured_height in 1..=4 { let measured = \
      Size::new(measured_width, measured_height);";
      Setup "let _ = reused.height(measured);";
      Check "assert_eq!( render(&reused, target), expected, \"measure \
      {measured:?} → paint {target:?}\" );";
      Check "assert_eq!( render(&reused, measured), render(&fresh(), \
      measured), \"resize {target:?} → {measured:?}\" );";
      Check "assert_eq!( reused.height(target), expected_height, \
      \"resize {measured:?} → {target:?}\" );";
      Check "assert_eq!( render(&reused, target), expected, \"resize \
      {measured:?} → {target:?}\" );";
      Act "} } } }" ]

(* src/bottom_pane/status_line_tests.rs:207 *)
let extension_uses_measured_geometry_across_paint_focus_and_origin_changes () =
  scenario
    [ Setup "use crate::ui_tree::counted_layout;";
      Setup "let content: UiTree = \
      serde_json::json!({\"type\":\"bold\",\"children\":[\"ready\"]}) \
      .to_string() .parse() .unwrap();";
      Setup "let line = StatusLine::from(content);";
      Setup "let (height, cold) = counted_layout(|| \
      line.height(Size::new(80, 4)));";
      Check "assert_eq!(height, 1);";
      Check "assert!(cold > 0);";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, 90, 4));";
      Setup "let (_, visits) = counted_layout(|| { \
      line.render(Rect::new(1, 0, 80, 1), &mut buf, \
      StatusLineFocus::Focused); line.render(Rect::new(4, 1, 80, 1), \
      &mut buf, StatusLineFocus::Unfocused); });";
      Check "assert_eq!(visits, 0);";
      Check "assert_eq!(buf[(1, 0)].symbol(), \"r\");";
      Check "assert_eq!(buf[(4, 1)].symbol(), \"r\");";
      Check "assert_ne!(buf[(1, 0)].modifier, buf[(4, 1)].modifier);";
      Setup "let (_, resized) = counted_layout(|| \
      line.height(Size::new(3, 4)));";
      Check "assert!(resized > 0);";
      Setup "let (_, restored) = counted_layout(|| \
      line.height(Size::new(80, 4)));";
      Check "assert!(restored > 0);";
      Setup "let (_, reuse) = counted_layout(|| \
      line.height(Size::new(80, 4)));";
      Check "assert_eq!(reuse, 0);" ]

(* ---- src/bottom_pane/tests/actionable_banner_tests.rs ---- *)

(* src/bottom_pane/tests/actionable_banner_tests.rs:6 *)
let promoted_banner_uses_picker_hints_and_preserves_the_draft () =
  scenario
    [ Setup "let width = 40;";
      Act "for confirm in [false, true] { let (tx, mut rx) = \
      unbounded_channel();";
      Setup "let mut pane = test_pane(AppEventSender::new(tx));";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "keymap.list.accept = vec![crate::key_hint::plain(KeyCode::F( 3))];";
      Act "keymap.list.cancel = vec![crate::key_hint::plain(KeyCode::F( 2))];";
      Act "pane.set_keymap_bindings(&keymap);";
      Act "pane.set_composer_text(\"draft in progress\".into(), \
      Vec::new(), Vec::new());";
      Act "pane.handle_key_event(KeyEvent::from(KeyCode::Left));";
      Setup "let draft = pane.composer.draft_snapshot();";
      Act "pane.show_actionable_banner(ActionableBanner { title: \
      \"Usage limit reached\".into(), description: \"Review your usage \
      or keep working with another model.\".into(), actions: \
      vec![SelectionItem { name: \"View usage\".into(), \
      dismiss_on_select: ...";
      Setup "let area = Rect::new( 0, 0, width, \
      pane.desired_height(width), );";
      Setup "let rendered = render_snapshot(&pane, area);";
      Check "assert!(rendered.contains(\"View usage\"), \"{rendered}\");";
      Check "assert!(rendered.contains(\"f3 select · f2 back\"), \
      \"{rendered}\");";
      Snapshot "if confirm { assert_snapshot!(format!(\"promoted_action_ban \
      ner_{width}\"), rendered);";
      Act "} assert_eq!(pane.composer.draft_snapshot(), draft);";
      Setup "let key = if confirm { KeyCode::F( 3) } else { KeyCode::F( 2) };";
      Act "pane.handle_key_event(KeyEvent::from(key));";
      Check "assert!(pane.view_stack.is_empty());";
      Check "assert_eq!(pane.composer.draft_snapshot(), draft);";
      Act "if confirm { assert!( matches!(rx.try_recv(), \
      Ok(AppEvent::OpenUrlInBrowser { url }) if url == \
      \"https://example.com/usage\") );";
      Act "} assert!(rx.try_recv().is_err());";
      Act "}" ]

(* src/bottom_pane/tests/actionable_banner_tests.rs:66 *)
let hidden_banner_preserves_input_before_render_and_after_resize () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let mut pane = test_pane_with_disable_paste_burst( \
      AppEventSender::new(tx), true, );";
      Act "pane.set_inline_banner(Some(ActionableBanner { title: \
      \"Usage limit reached\".into(), actions: vec![SelectionItem { \
      name: \"View usage\".into(), actions: vec![Box::new(|tx| { \
      tx.send(AppEvent::OpenUrlInBrowser { url: \
      \"https://example.com/usa ...";
      Setup "let width = 70;";
      Setup "let hidden_area = Rect::new( 0, 0, width, \
      pane.composer.desired_height(width), );";
      Setup "let visible_area = Rect::new( 0, 0, width, \
      pane.desired_height(width), );";
      Act "for (render_hidden, composer_gap) in [ (false, None), \
      (true, None), (true, \
      Some(super::super::ComposerGap::default())), ] { if \
      render_hidden { let renderable = \
      pane.as_renderable_with_options(ComposerRenderOptions { \
      composer_gap: compose ...";
      Setup "let rendered = render_snapshot(&renderable, hidden_area);";
      Check "assert!(!rendered.contains(\"View usage\"));";
      Act "} pane.handle_key_event(KeyEvent::new(KeyCode::Char('1'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(pane.composer_text(), \"1\");";
      Check "assert!(rx.try_recv().is_err());";
      Act "pane.set_composer_text(String::new(), Vec::new(), Vec::new());";
      Check "assert!(pane.is_normal_backtrack_mode());";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Setup "let rendered = { let renderable = \
      pane.as_renderable_with_options(ComposerRenderOptions { \
      composer_gap: composer_gap.as_ref(), ..Default::default() });";
      Act "render_snapshot( &renderable, Rect { height: \
      renderable.desired_height(width), ..visible_area }, ) };";
      Snapshot "if composer_gap.is_some() { \
      assert_snapshot!(\"actionable_banner_with_composer_gap\", \
      rendered);";
      Act "} assert!(rendered.contains(\"View usage\"));";
      Check "assert!(!pane.is_normal_backtrack_mode());";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Char('1'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(pane.composer_text(), \"\");";
      Check "assert!( matches!(rx.try_recv(), \
      Ok(AppEvent::OpenUrlInBrowser { url }) if url == \
      \"https://example.com/usage\") );";
      Act "} pane.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(pane.is_normal_backtrack_mode());";
      Check "assert!(!render_snapshot(&pane, \
      visible_area).contains(\"View usage\"));" ]

(* src/bottom_pane/tests/actionable_banner_tests.rs:153 *)
let partially_clipped_banner_preserves_hidden_action_shortcuts () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let mut pane = test_pane_with_disable_paste_burst( \
      AppEventSender::new(tx), true, );";
      Act "pane.set_inline_banner(Some(ActionableBanner { title: \
      \"Usage limit reached\".into(), arrow_navigation: true, actions: \
      vec![ SelectionItem { name: \"Keep working\".into(), \
      ..Default::default() }, SelectionItem { name: \"View \
      usage\".into(), ac ...";
      Setup "let width = 70;";
      Setup "let footer_only_area = Rect::new( 0, 0, width, \
      pane.composer.desired_height(width) + 1, );";
      Setup "let rendered = render_snapshot(&pane, footer_only_area);";
      Check "assert!(rendered.contains(\"Keep working\"));";
      Check "assert!(!rendered.contains(\"View usage\"));";
      Check "assert!(!pane.handle_inline_banner_key(KeyCode::Down.into()));";
      Check "assert!(!pane.handle_inline_banner_key(KeyCode::Enter.into()));";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Char('2'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(pane.composer_text(), \"2\");";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/bottom_pane/tests/actionable_banner_tests.rs:198 *)
let banner_hidden_during_task_waits_for_redraw_before_accepting_dismissal () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let mut pane = test_pane(AppEventSender::new(tx));";
      Act "pane.set_inline_banner(Some(ActionableBanner { title: \
      \"Usage limit reached\".into(), ..Default::default() }));";
      Setup "let width = 70;";
      Setup "let area = Rect::new( 0, 0, width, \
      pane.desired_height(width), );";
      Check "assert!(render_snapshot(&pane, area).contains(\"Usage \
      limit reached\"));";
      Act "pane.set_task_running( true);";
      Check "assert!(!render_snapshot(&pane, area).contains(\"Usage \
      limit reached\"));";
      Act "pane.set_task_running( false);";
      Check "assert!(pane.is_normal_backtrack_mode());";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(render_snapshot(&pane, area).contains(\"Usage \
      limit reached\"));";
      Check "assert!(!pane.is_normal_backtrack_mode());" ]

(* src/bottom_pane/tests/actionable_banner_tests.rs:224 *)
let information_banner_preserves_input_and_honors_dismissal () =
  scenario
    [ Act "for dismissal in [BannerDismissal::Persistent, \
      BannerDismissal::Dismissible] { let (tx, _rx) = \
      unbounded_channel();";
      Setup "let mut pane = test_pane_with_disable_paste_burst( \
      AppEventSender::new(tx), true, );";
      Act "pane.set_inline_banner(Some(ActionableBanner { title: \
      \"Usage limit reached\".into(), description: \"You can change \
      models or request more usage.\".into(), dismissal, \
      ..Default::default() }));";
      Setup "let area = Rect::new( 0, 0, 70, pane.desired_height( 70), );";
      Setup "let rendered = render_snapshot(&pane, area);";
      Check "assert!(!rendered.contains(\"no matches\"));";
      Check "assert!(!rendered.contains(\"Press a number\"));";
      Check "assert_eq!( rendered.contains(\"esc to dismiss\"), \
      dismissal == BannerDismissal::Dismissible );";
      Snapshot "if dismissal == BannerDismissal::Persistent { \
      assert_snapshot!(\"information_banner_persistent\", rendered);";
      Snapshot "} else { assert_snapshot!(\"information_banner_dismissible\" \
      , rendered);";
      Act "} pane.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert_eq!( render_snapshot(&pane, area).contains(\"Usage \
      limit reached\"), dismissal == BannerDismissal::Persistent );";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Char('1'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(pane.composer_text(), \"1\");";
      Act "}" ]

(* src/bottom_pane/tests/actionable_banner_tests.rs:266 *)
let banner_copy_preserves_wrapped_url_destinations () =
  scenario
    [ Setup "let url = \"https://github.com/openai/codex/pull/12345?diff \
      =split\";";
      Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let mut pane = test_pane(AppEventSender::new(tx));";
      Act "pane.set_inline_banner(Some(ActionableBanner { title: \
      \"Review the release\".into(), description: format!(\"Open {url} \
      before continuing.\"), ..Default::default() }));";
      Setup "let area = Rect::new(0, 0, 40, pane.desired_height( 40));";
      Setup "let mut buf = ratatui::buffer::Buffer::empty(area);";
      Act "pane.render(area, &mut buf);";
      Setup "let linked = buf .content .iter() .filter(|cell| \
      cell.symbol().contains(\"\\x1b]8;;\")) .map(|cell| { \
      assert!(cell.symbol().starts_with(&format!(\"\\x1b]8;;{url}\\x07\")) \
      ); crate::terminal_hyperlinks::strip_osc8(cell.symbol()) }) \
      .collect::<Str ...";
      Check "assert_eq!(linked, url);";
      Setup "let visible = buf .content \
      .chunks(usize::from(area.width)) .map(|row| { row.iter() \
      .map(|cell| crate::terminal_hyperlinks::strip_osc8(cell.symbol() \
      )) .collect::<String>() }) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(\"banner_wrapped_url\", visible);" ]

(* ---- src/bottom_pane/tests/picker_hint_tests.rs ---- *)

(* src/bottom_pane/tests/picker_hint_tests.rs:7 *)
let popup_hints_follow_configured_bindings () =
  scenario
    [ Act "for (name, params) in [ (\"default\", \
      SelectionViewParams::default()), (\"picker\", \
      SelectionViewParams::picker()), ] { let (tx, _rx) = \
      unbounded_channel();";
      Setup "let mut pane = test_pane(AppEventSender::new(tx));";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "keymap.list.accept = vec![crate::key_hint::plain(KeyCode::F( 3))];";
      Act "keymap.list.cancel = vec![crate::key_hint::plain(KeyCode::F( 2))];";
      Act "pane.set_keymap_bindings(&keymap);";
      Act "pane.show_selection_view(SelectionViewParams { title: \
      Some(\"Choose an action\".into()), items: vec![SelectionItem { \
      name: \"Continue\".into(), ..Default::default() }], ..params });";
      Setup "let width = 60;";
      Setup "let area = Rect::new( 0, 0, width, \
      pane.desired_height(width), );";
      Setup "let rendered = render_snapshot(&pane, area);";
      Snapshot "assert_snapshot!(format!(\"popup_hint_{name}\"), rendered);";
      Check "assert!(rendered.contains(\"f3 select · f2 back\"), \
      \"{rendered}\");";
      Act "pane.handle_key_event(KeyEvent::from(KeyCode::F( 2)));";
      Check "assert!(pane.view_stack.is_empty());";
      Act "}" ]

(* src/bottom_pane/tests/picker_hint_tests.rs:42 *)
let custom_and_noncancelable_popup_hints_keep_their_policy () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let pane = test_pane(AppEventSender::new(tx));";
      Act "for (allow_cancel, supplied, expected) in [ ( true, \
      Some(Line::from(\"custom controls\")), Some(Line::from(\"custom \
      controls\")), ), (true, Some(Line::default()), \
      Some(Line::default())), (false, None, None), (false, \
      Some(popup_consts::standa ...";
      Act "pane.apply_standard_popup_hint(&mut params);";
      Check "assert_eq!(params.footer_hint, expected);";
      Act "}" ]

let all_scenarios =
  [ configured_aliases_keep_their_first_position ();
    context_used_accepts_context_usage_legacy_id ();
    context_remaining_is_selectable_id ();
    thread_usage_items_are_independently_selectable ();
    project_name_is_canonical_and_accepts_legacy_ids ();
    model_is_canonical_and_accepts_model_name_legacy_id ();
    reasoning_is_selectable_id ();
    run_state_is_canonical_and_accepts_status_legacy_id ();
    git_summary_items_are_selectable_ids ();
    parse_status_line_items_accepts_title_only_variants ();
    preview_fills_missing_runtime_values_with_placeholders ();
    picker_previews_the_pr_link_and_preserves_the_color_preference ();
    setup_view_snapshot_uses_runtime_preview_values ();
    setup_view_snapshot_includes_thread_usage_items ();
    setup_view_snapshot_includes_hostname ();
    status_line_segments_preserve_order_and_plain_text ();
    status_line_segments_use_secondary_separators_and_theme_styles_first ();
    thread_usage_items_share_an_accent_and_secondary_separator ();
    status_line_segments_soften_rgb_theme_styles_without_dimming_text ();
    status_line_segments_can_disable_theme_colors ();
    pull_request_number_uses_link_style ();
    status_line_segments_return_none_when_empty ();
    light_status_line_corrects_pale_custom_theme_colors ();
    status_line_theme_colors_at_limited_color_depths ();
    clipped_links_keep_their_cells_after_a_halfwidth_katakana_grapheme ();
    arabic_prefix_keeps_link_on_the_painted_cells_at_exact_fit_and_overflow ();
    prepared_tree_paints_only_the_footer_viewport ();
    bundled_provider_fields_reflow_on_resize ();
    extension_statusline_resize_and_measurement_agree_with_fresh_paint ();
    extension_uses_measured_geometry_across_paint_focus_and_origin_changes ();
    promoted_banner_uses_picker_hints_and_preserves_the_draft ();
    hidden_banner_preserves_input_before_render_and_after_resize ();
    partially_clipped_banner_preserves_hidden_action_shortcuts ();
    banner_hidden_during_task_waits_for_redraw_before_accepting_dismissal ();
    information_banner_preserves_input_and_honors_dismissal ();
    banner_copy_preserves_wrapped_url_destinations ();
    popup_hints_follow_configured_bindings ();
    custom_and_noncancelable_popup_hints_keep_their_policy () ]

(* ---- executable semantic pins ---- *)
(* Status-line canonical ids/aliases and the child
   env marker, against production. *)
let status_line_banner_pin =
  let module I = Codex_status_items in
  let canon id =
    Option.map (fun i -> i.I.id) (I.of_id id)
  in
  I.canonical_enabled_ids
    [ "project"; "model-name"; "project-name"; "invalid" ]
  = [ "project-name"; "model" ]
  && canon "context-usage" = Some "context-used"
  && canon "context-remaining" = Some "context-remaining"
  && canon "project-root" = Some "project-name"
  && canon "model-name" = Some "model"
  && canon "status" = Some "run-state"
  && canon "session-id" = Some "thread-id"
  && canon "thread-credits" = Some "thread-credits"
  && canon "estimated-thread-cost"
     = Some "estimated-thread-cost"
  && canon "pull-request-number"
     = Some "pull-request-number"
  && canon "branch-changes" = Some "branch-changes"
  && canon "task-progress" = Some "task-progress"
  && canon "invalid" = None
  && I.default_ids
     = [ "model-with-reasoning"; "current-dir"; "thread-name" ]
  && child = "CODEX_STATUS_LINE_COLOR_TEST_CHILD"

