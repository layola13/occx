(* Terminal capabilities, hyperlinks, palette and title checks: body transcription. Upstream:
   src/terminal_capabilities_tests.rs (9),
   src/terminal_hyperlinks.rs (19),
   src/terminal_hyperlinks_tests.rs (5),
   src/terminal_palette.rs (7),
   src/terminal_title.rs (6) at 52baeae
   (46 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   inputs, keys, widths, snapshot names and asserted
   text/styles follow upstream; executable semantic pins
   for the pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty shapes
   registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/terminal_capabilities_tests.rs ---- *)

(* src/terminal_capabilities_tests.rs:12 *)
let ambiguous_width_requires_a_direct_console_and_a_complete_measurement () =
  scenario
    [ Setup "use crate::width::AmbiguousWidth;";
      Act "for terminal in [None, Some(TerminalName::VsCode)] { \
      assert_eq!( super::measured_ambiguous_width(terminal, || \
      unreachable!()), AmbiguousWidth::Narrow ); }";
      Setup "let terminal = Some(TerminalName::WindowsTerminal);";
      Act "for advance in [None, Some(1), Some(2), Some(4)] { assert_eq!( \
      super::measured_ambiguous_width(terminal, || advance), \
      AmbiguousWidth::Narrow ); }";
      Check "assert_eq!( super::measured_ambiguous_width(terminal, || \
      Some(3)), AmbiguousWidth::Wide );" ]

(* src/terminal_capabilities_tests.rs:35 *)
let program_resume_does_not_require_a_known_terminal_brand () =
  scenario
    [ Setup "let term = Some(\"xterm-256color\");";
      Setup "let terminal = terminal_info_for_test( TerminalName::Unknown, \
      /*multiplexer*/ None, /*term_program*/ None, term, );";
      Check "assert!(is_direct_local_terminal( &terminal, term, /*ssh*/ \
      false ));";
      Check "assert!(!is_direct_local_terminal( &terminal, term, /*ssh*/ \
      true ));" ]

(* src/terminal_capabilities_tests.rs:52 *)
let live_palette_requires_a_supported_direct_local_terminal () =
  scenario
    [ Setup "let term = \"xterm-256color\";";
      Setup "let focus_only = Some(LivePalette::FocusOnly);";
      Setup "let notifications = Some(LivePalette::Notifications);";
      Setup "let tmux = Some(Multiplexer::Tmux { version: None });";
      Setup "let zellij = Some(Multiplexer::Zellij { version: None });";
      Act "for (name, multiplexer, term, ssh, expected) in [ \
      (TerminalName::Ghostty, None, term, false, notifications), \
      (TerminalName::Rex, None, term, false, notifications), \
      (TerminalName::Kitty, None, term, false, notifications), \
      (TerminalName::Iterm2, None, term, false, notifications), \
      (TerminalName::Unknown, None, term, fa...";
      Setup "let term = Some(term);";
      Setup "let pane = terminal_info_for_test( TerminalName::Unknown, \
      /*multiplexer*/ None, Some(\"herdr\"), term, );";
      Check "assert_eq!(live_palette_for(&pane, term, /*ssh*/ false), \
      notifications);";
      Check "assert_eq!(live_palette_for(&pane, term, /*ssh*/ true), \
      None);" ]

(* src/terminal_capabilities_tests.rs:98 *)
let wsl_image_hint_avoids_altgr_when_the_terminal_probe_is_inconclusive () =
  scenario
    [ Setup "use super::keyboard_modes::VscodeDetection;";
      Setup "use crate::key_hint;";
      Setup "use crossterm::event::KeyCode;";
      Setup "let key = KeyCode::Char('v');";
      Act "for (host, hint) in [ (None, key_hint::ctrl(key)), \
      (Some(VscodeDetection::Other), key_hint::ctrl_alt(key)), \
      (Some(VscodeDetection::VsCode), key_hint::alt(key)), \
      (Some(VscodeDetection::Unknown), key_hint::alt(key)), ] { \
      assert_eq!(super::image_paste_shortcut_for(host), hint, \
      \"{host:?}\"); }" ]

(* src/terminal_capabilities_tests.rs:115 *)
let macos_wezterm_falls_back_for_files_only () =
  scenario
    [ Setup "let term = Some(\"xterm-256color\");";
      Setup "let terminal = terminal_info_for_test( TerminalName::WezTerm, \
      /*multiplexer*/ None, Some(\"WezTerm\"), term, );";
      Check "assert!(super::needs_macos_file_link_fallback(&terminal));";
      Check "assert!(matches!( super::web_link_display(&terminal, term), \
      super::WebLinkDisplay::LabelOnly ));" ]

(* src/terminal_capabilities_tests.rs:131 *)
let desktop_and_file_links_follow_the_current_pane () =
  scenario
    [ Setup "const CHILD: &str = \"CODEX_TEST_TERMINAL_FILES\";";
      Setup "let socket = (\"REX_SERVER\", \"unix:///tmp/rex.sock\");";
      Setup "let pane = Some(&super::FileLinkHost::Pane);";
      Setup "let host = codex_config::os_host_name() .filter(|name| name \
      != \"localhost\") .map(super::FileLinkHost::Named);";
      Setup "let named = host.as_ref();";
      Setup "let ghostty = (\"TERM_PROGRAM\", \"ghostty\");";
      Setup "let version = \"TERM_PROGRAM_VERSION\";";
      Setup "let fallback = if cfg!(target_os = \"macos\") { None } else { \
      named };";
      Setup "let cases = [ (&[socket, (\"TMUX\", \"session\")][..], false, \
      named), (&[socket, (\"HERDR_ENV\", \"1\")], false, named), \
      (&[(\"ZELLIJ\", \"1\")], false, named), (&[(\"TERM\", \
      \"screen-256color\")], false, named), ( &[(\"TMUX\", \"session\"), \
      (\"SSH_CLIENT\", \"client\")], false, named, ), (&[][..], true, \
      pane), (&[socket], true, pane), (&[...";
      Act "if let Ok(index) = std::env::var(CHILD) { let (env, expected, \
      links) = cases[index.parse::<usize>().unwrap()]; \
      assert_eq!(super::local_desktop_session(), expected, \"{env:?}\"); \
      assert_eq!(super::file_link_host().as_ref(), links, \"{env:?}\"); \
      return; }";
      Act "// Terminal identity is cached per process. for (index, (env, \
      _, _)) in cases.into_iter().enumerate() { let status = \
      std::process::Command::new(std::env::current_exe().unwrap()) .args([ \
      \"--exact\", \
      \"terminal_capabilities::tests::desktop_and_file_links_follow_the_current_pane\", \
      ]) .env_clear() .env(\"TERM_PROGRAM\", \"re..." ]

(* src/terminal_capabilities_tests.rs:132 *)
let child = "CODEX_TEST_TERMINAL_FILES"

(* src/terminal_capabilities_tests.rs:261 *)
let hc_clipboard_routing () =
  scenario
    [ Setup "use super::ClipboardCopyMode::ClientBuffer;";
      Setup "use super::ClipboardCopyMode::FallbackOsc52;";
      Setup "use super::ClipboardCopyMode::Osc52;";
      Setup "use super::ClipboardCopyMode::PreferTerminal;";
      Setup "const CHILD: &str = \"CODEX_TEST_HC_CLIPBOARD_CASE\";";
      Setup "let hc = (\"HC_TERMINAL_ID\", \"local\");";
      Setup "let empty = (\"HC_TERMINAL_ID\", \"\");";
      Setup "let wt = (\"WT_SESSION\", \"session\");";
      Setup "let cases = [ (&[][..], FallbackOsc52, false), (&[(\"TERM\", \
      \"xterm-256color\")], FallbackOsc52, false), (&[wt], FallbackOsc52, \
      false), (&[wt, (\"SSH_CONNECTION\", \"test\")], Osc52, true), \
      (&[empty], FallbackOsc52, false), (&[hc], Osc52, false), (&[empty, \
      (\"HERDR_ENV\", \"1\")], Osc52, false), (&[empty, (\"TERM_PROGRAM\", \
      \"rex...";
      Act "if let Ok(index) = std::env::var(CHILD) { let (env, mode, ssh) \
      = cases[index.parse::<usize>().unwrap()]; let capabilities = \
      super::ClipboardCapabilities::detect(); \
      assert_eq!(capabilities.copy_mode, mode); \
      assert_eq!(capabilities.forwarded_x11, ssh); \
      assert_eq!(super::is_ssh_session(), ssh); // Only the direct \
      Windo...";
      Act "// Terminal identity is cached per process. for (index, (env, \
      _, _)) in cases.into_iter().enumerate() { let status = \
      std::process::Command::new(std::env::current_exe().unwrap()) .args([ \
      \"--exact\", \"terminal_capabilities::tests::hc_clipboard_routing\", \
      ]) .env_clear() .env(\"DISPLAY\", \":synthetic\") .env(CHILD, \
      index.to..." ]

(* src/terminal_capabilities_tests.rs:267 *)
let child_terminal_capabilities_tests = "CODEX_TEST_HC_CLIPBOARD_CASE"

(* ---- src/terminal_hyperlinks.rs ---- *)

(* src/terminal_hyperlinks.rs:1258 *)
let regression_tests_module = "mod regression_tests;"

(* src/terminal_hyperlinks.rs:1268 *)
let terminal_links_exclude_devices_and_pipes () =
  scenario
    [ Act "for name in [r\"C:\\work\\NUL.txt\", \
      r\"\\\\server\\pipe\\status\"] { \
      assert_eq!(file_url(Path::new(name)), None); }" ]

(* src/terminal_hyperlinks.rs:1276 *)
let local_file_links_keep_drive_like_posix_directories_distinct () =
  scenario
    [ Act "for name in [\"C|\", \"C:\", \"c:\"] { let path = \
      std::path::PathBuf::from(format!(\"/{name}/work/chart.png\")); let \
      url = file_url(&path).unwrap(); let reopened = \
      url::Url::parse(url.as_str()) .unwrap() .to_file_path() .unwrap(); \
      assert_eq!(reopened, path); }" ]

(* src/terminal_hyperlinks.rs:1289 *)
let only_web_destinations_receive_osc8 () =
  scenario
    [ Check "assert!(osc8_hyperlink(\"https://example.com/a\", \
      \"a\").contains(\"\\x1b]8;;\"));";
      Check "assert_eq!(osc8_hyperlink(\"mailto:a@example.com\", \"a\"), \
      \"a\");";
      Check "assert_eq!( \
      osc8_hyperlink(\"https://example.com/\\u{7}safe\", \"a\"), \
      \"\\x1b]8;;https://example.com/safe\\x07a\\x1b]8;;\\x07\");";
      Check "assert_eq!( \
      strip_osc8(&osc8_hyperlink(\"https://example.com/a\", \"visible\")), \
      \"visible\");" ]

(* src/terminal_hyperlinks.rs:1303 *)
let discovers_punctuated_web_url_columns () =
  scenario
    [ Act "for text in [ \"See (https://example.com/a).\", \"See \
      (https://example.com/a)?\", ] { assert_eq!( web_links_in_text(text), \
      vec![TerminalHyperlink::web( /*columns*/ 5..26, \
      \"https://example.com/a\".to_string(), )] ); }" ]

(* src/terminal_hyperlinks.rs:1319 *)
let hyperlink_columns_follow_a_long_prefix_without_wrapping () =
  scenario
    [ Setup "let prefix = \"a\".repeat(65_536);";
      Setup "let destination = \"https://example.com/long-prefix\";";
      Setup "let text = format!(\"{prefix} {destination}\");";
      Check "assert_eq!( \
      HyperlinkLine::new(Line::from(text.clone())).width(), text.len() );";
      Check "assert_eq!( web_links_in_text(&text), \
      vec![TerminalHyperlink::web( /*columns*/ 65_537..65_537 + \
      destination.len(), destination.to_string(), )] );" ]

(* src/terminal_hyperlinks.rs:1338 *)
let preserves_balanced_parentheses_in_bare_web_urls () =
  scenario
    [ Act "for destination in [ \
      \"https://en.wikipedia.org/wiki/Function_(mathematics)\", \
      \"https://en.wikipedia.org/wiki/Function_(mathematics)?q=(alpha)?\", \
      ] { ... }" ]

(* src/terminal_hyperlinks.rs:1354 *)
let decorates_a_contiguous_web_link_with_one_osc8_pair () =
  scenario
    [ Setup "let destination = \"https://example.com/a/very/long/path\";";
      Setup "let line = HyperlinkLine { source: None, line: \
      Line::from(destination), hyperlinks: vec![TerminalHyperlink::web( \
      /*columns*/ 0..usize::from(destination.cell_width()), \
      destination.to_string(), )], };";
      Check "assert_eq!( decorate_spans(&line), \
      vec![Span::from(osc8_hyperlink(destination, destination))] );";
      Check "assert_eq!( \
      decorate_spans(&HyperlinkLine::new(Line::from(\"not linked\"))), \
      vec![Span::from(\"not linked\")] );" ]

(* src/terminal_hyperlinks.rs:1376 *)
let wrapping_maps_repeated_link_labels_by_source_position () =
  scenario
    [ Setup "let mut source = HyperlinkLine::new(Line::from(\"here \
      here\"));";
      Act "source.hyperlinks.push(TerminalHyperlink::web( /*columns*/ \
      5..9, \"https://example.com\".to_string(), ));";
      Setup "let wrapped = remap_wrapped_line(&source, \
      vec![Line::from(\"here here\")]);";
      Check "assert_eq!( wrapped[0].hyperlinks, \
      vec![TerminalHyperlink::web( /*columns*/ 5..9, \
      \"https://example.com\".to_string(), )] );" ]

(* src/terminal_hyperlinks.rs:1395 *)
let wrapping_maps_multiple_links_across_indented_unicode_lines () =
  scenario
    [ Setup "let text = \"alpha 😀here middle there end\";";
      Setup "let first_start = text.find(\"here\").expect(\"first link\");";
      Setup "let second_start = text.find(\"there\").expect(\"second \
      link\");";
      Setup "let first_column = \
      usize::from(text[..first_start].cell_width());";
      Setup "let second_column = \
      usize::from(text[..second_start].cell_width());";
      Setup "let mut source = HyperlinkLine::new(Line::from(text));";
      Act "source.hyperlinks.push(TerminalHyperlink::web( \
      first_column..first_column + usize::from(\"here\".cell_width()), \
      \"https://example.com/first\".to_string(), ));";
      Act "source.hyperlinks.push(TerminalHyperlink::web( \
      second_column..second_column + usize::from(\"there\".cell_width()), \
      \"https://example.com/second\".to_string(), ));";
      Setup "let wrapped = remap_wrapped_line( &source, vec![ \
      Line::from(\"alpha 😀here\"), Line::from(\"middle there end\"), ], );";
      Check "assert_eq!( wrapped, vec![ HyperlinkLine { ... } , \
      HyperlinkLine { source: None, line: Line::from(\"middle there \
      end\"), hyperlink" ]

(* src/terminal_hyperlinks.rs:1443 *)
let buffer_hyperlinks_follow_word_wrapping () =
  scenario
    [ Setup "let destination = \"https://example.com/path\";";
      Setup "let mut line = HyperlinkLine::new(Line::from(format!(\"See \
      {destination} now\")));";
      Act "line.hyperlinks.push(TerminalHyperlink::web( /*columns*/ 4..4 + \
      usize::from(destination.cell_width()), destination.to_string(), ));";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 18, \
      /*height*/ 4, );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "HyperlinkParagraph::new(&[line], Style::default()).render(area, \
      &mut buf);";
      Setup "let linked_text = area .positions() .filter_map(|position| { \
      let symbol = buf[position].symbol(); symbol \
      .contains(&format!(\"\\x1b]8;;{destination}\\x07\")) .then(|| \
      strip_osc8(symbol)) }) .collect::<String>();";
      Check "assert_eq!(linked_text, destination);" ]

(* src/terminal_hyperlinks.rs:1470 *)
let buffer_hyperlinks_follow_scrolled_wrapped_rows () =
  scenario
    [ Setup "let hidden_destination = \"https://example.com/hidden\";";
      Setup "let visible_destination = \"https://example.com/visible\";";
      Setup "let trailing_destination = \"https://example.com/trailing\";";
      Setup "let mut hidden = HyperlinkLine::new(Line::default());";
      Act "hidden.push_span(\"hidden\".into(), Some(hidden_destination));";
      Setup "let mut visible = HyperlinkLine::new(Line::from(\"prefix \
      \"));";
      Act "visible.push_span(\"visible-link\".into(), \
      Some(visible_destination));";
      Setup "let mut trailing = HyperlinkLine::new(Line::default());";
      Act "trailing.push_span(\"trailing\".into(), \
      Some(trailing_destination));";
      Setup "let lines = vec![hidden, visible, trailing];";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 8, \
      /*height*/ 2, );";
      Setup "let backend = \
      crate::test_backend::VT100Backend::new(area.width, area.height);";
      Setup "let mut terminal = \
      crate::custom_terminal::Terminal::with_options(backend).expect(\"terminal\");";
      Act "terminal.set_viewport_area(area);";
      Act "terminal .draw(|frame| { ... } ) .expect(\"render scrolled \
      hyperlinks\");";
      Snapshot "insta::assert_snapshot!( \
      \"buffer_hyperlinks_follow_scrolled_wrapped_rows\", \
      terminal.backend() );" ]

(* src/terminal_hyperlinks.rs:1517 *)
let buffer_hyperlinks_follow_wrapped_wide_glyphs () =
  scenario
    [ Setup "let destination = \"https://example.com/wide\";";
      Setup "let mut line = HyperlinkLine::new(Line::from(\"前文 \"));";
      Act "line.push_span(\"漢字漢字\".into(), Some(destination));";
      Act "line.push_span(\"後文\".into(), /*destination*/ None);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 6, \
      /*height*/ 4, );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "Paragraph::new(Text::from(line.line.clone())) .wrap(Wrap { \
      trim: false }) .render(area, &mut buf);";
      Act "mark_buffer_hyperlinks(&mut buf, area, &[line], /*scroll_rows*/ \
      0);";
      Setup "let linked_text = area .positions() .filter_map(|position| { \
      let symbol = buf[position].symbol(); symbol \
      .contains(&format!(\"\\x1b]8;;{destination}\\x07\")) .then(|| \
      strip_osc8(symbol)) }) .collect::<String>();";
      Check "assert_eq!(linked_text, \"漢字漢字\");" ]

(* src/terminal_hyperlinks.rs:1545 *)
let buffer_hyperlinks_follow_wrapped_halfwidth_dakuten () =
  scenario
    [ Setup "let destination = \"https://example.com/dakuten\";";
      Setup "let mut line = HyperlinkLine::new(Line::from(\"ｶﾞ \"));";
      Act "line.push_span(\"ﾊﾟlink\".into(), Some(destination));";
      Act "line.push_span(\"tail\".into(), /*destination*/ None);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 5, \
      /*height*/ 4, );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "Paragraph::new(Text::from(line.line.clone())) .wrap(Wrap { \
      trim: false }) .render(area, &mut buf);";
      Act "mark_buffer_hyperlinks(&mut buf, area, &[line], /*scroll_rows*/ \
      0);";
      Setup "let linked_text = area .positions() .filter_map(|position| { \
      let symbol = buf[position].symbol(); symbol \
      .contains(&format!(\"\\x1b]8;;{destination}\\x07\")) .then(|| \
      strip_osc8(symbol)) }) .collect::<String>();";
      Check "assert_eq!(linked_text, \"ﾊﾟlink\");" ]

(* src/terminal_hyperlinks.rs:1573 *)
let forced_width_hyperlinks_render_wide_and_halfwidth_cells_snapshot () =
  scenario
    [ Setup "let destination = \"https://example.com/rendered\";";
      Setup "let mut line = HyperlinkLine::new(Line::from(\"prefix \"));";
      Act "line.push_span(\"漢字 ｶﾞ\".into(), Some(destination));";
      Act "line.push_span(\"tail\".into(), /*destination*/ None);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 14, \
      /*height*/ 3, );";
      Setup "let backend = \
      crate::test_backend::VT100Backend::new(area.width, area.height);";
      Setup "let mut terminal = \
      crate::custom_terminal::Terminal::with_options(backend).expect(\"terminal\");";
      Act "terminal.set_viewport_area(area);";
      Act "terminal .draw(|frame| { \
      Paragraph::new(Text::from(line.line.clone())) .wrap(Wrap { trim: \
      false }) .render(area, frame.buffer_mut()); mark_buffer_hyperlinks( \
      frame.buffer_mut(), area, &[line.clone()], /*scroll_rows*/ 0, ); }) \
      .expect(\"render hyperlinks\");";
      Snapshot "insta::assert_snapshot!( \
      \"forced_width_hyperlinks_render_wide_and_halfwidth_cells\", \
      terminal.backend() );" ]

(* src/terminal_hyperlinks.rs:1608 *)
let buffer_hyperlinks_preserve_visible_cell_width_for_ratatui_diff () =
  scenario
    [ Setup "let destination = \"https://example.com/dakuten\";";
      Setup "let mut line = HyperlinkLine::new(Line::from(\"ｶﾞ tail\"));";
      Act "line.hyperlinks.push(TerminalHyperlink::web( /*columns*/ 0..2, \
      destination.to_string(), ));";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 7, \
      /*height*/ 1, );";
      Setup "let previous = Buffer::with_lines([\"\"]);";
      Setup "let mut next = Buffer::empty(area);";
      Act "Paragraph::new(Text::from(line.line.clone())).render(area, &mut \
      next);";
      Act "mark_buffer_hyperlinks(&mut next, area, &[line], \
      /*scroll_rows*/ 0);";
      Check "assert_eq!(next[(0, 0)].cell_width(), 2);";
      Check "assert!(matches!( next[(0, 0)].diff_option, \
      CellDiffOption::ForcedWidth(width) if width.get() == 2 ));";
      Check "assert_eq!( previous .diff_iter(&next) .map(|(x, _, cell)| \
      (x, strip_osc8(cell.symbol()))) .collect::<Vec<_>>(), vec![ (0, \
      \"ｶﾞ\".to_string()), (3, \"t\".to_string()), (4, \"a\".to_string()), \
      (5, \"i\".to_string()), (6, \"l\".to_string()), ] );" ]

(* src/terminal_hyperlinks.rs:1645 *)
let matching_hyperlinks_preserve_visible_cell_width_for_ratatui_diff () =
  scenario
    [ Setup "let destination = \"https://example.com/dakuten\";";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 7, \
      /*height*/ 1, );";
      Setup "let previous = Buffer::with_lines([\"\"]);";
      Setup "let mut next = Buffer::empty(area);";
      Act "next.set_string( /*x*/ 0, /*y*/ 0, \"ｶﾞ tail\", \
      Style::default().add_modifier(Modifier::UNDERLINED), );";
      Act "mark_underlined_hyperlink(&mut next, area, destination);";
      Check "assert_eq!(next[(0, 0)].cell_width(), 2);";
      Check "assert!(matches!( next[(0, 0)].diff_option, \
      CellDiffOption::ForcedWidth(width) if width.get() == 2 ));";
      Check "assert_eq!( previous .diff_iter(&next) .map(|(x, _, cell)| \
      (x, strip_osc8(cell.symbol()))) .collect::<Vec<_>>(), vec![ (0, \
      \"ｶﾞ\".to_string()), (2, \"\".to_string()), (3, \"t\".to_string()), \
      (4, \"a\".to_string()), (5, \"i\".to_string()), (6, \
      \"l\".to_string()), ] );" ]

(* src/terminal_hyperlinks.rs:1683 *)
let trusted_file_destination_receives_osc8_without_enabling_plain_file_links () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"temp \
      directory\");";
      Setup "let file_url = \
      Url::from_file_path(temp_dir.path().join(\"viewer.html\")) \
      .expect(\"test path should convert to file URL\");";
      Setup "let mut link = TerminalHyperlink::web( /*columns*/ 0..4, \
      \"https://codex.invalid/viewer\".to_string(), );";
      Act "link.retarget_to_trusted_file(&file_url);";
      Setup "let line = HyperlinkLine { source: None, line: \
      Line::from(\"view\"), hyperlinks: vec![link], };";
      Check "assert_eq!( decorate_spans(&line), vec![Span::from(format!( \
      \"\\x1b]8;;{file_url}\\x07view\\x1b]8;;\\x07\"))] );";
      Check "assert_eq!(osc8_hyperlink(file_url.as_str(), \"view\"), \
      \"view\");" ]

(* src/terminal_hyperlinks.rs:1708 *)
let trusted_workspace_files_require_confined_regular_inert_sources () =
  scenario
    [ Setup "let workspace = tempfile::tempdir().expect(\"workspace\");";
      Setup "let source_directory = workspace.path().join(\"src\");";
      Act "std::fs::create_dir(&source_directory).expect(\"source \
      directory\");";
      Act "std::fs::write(source_directory.join(\"safe.rs\"), \"fn safe() \
      {}\").expect(\"source\");";
      Act "std::fs::write(source_directory.join(\"run.py\"), \
      \"print('no')\").expect(\"script\");";
      Act "std::fs::write(source_directory.join(\".hidden.rs\"), \
      \"hidden\").expect(\"hidden\");";
      Act "std::fs::create_dir(source_directory.join(\"directory.rs\")).expect(\"directory\");";
      Setup "let file = TrustedWorkspaceFile::validate(workspace.path(), \
      \"src/safe.rs\") .expect(\"workspace source should be trusted\");";
      Setup "let windows_file = \
      TrustedWorkspaceFile::validate(workspace.path(), \"src\\\\safe.rs\") \
      .expect(\"relative Windows separators should be trusted\");";
      Check "assert_eq!(file.0, windows_file.0);";
      Setup "let link = \
      TerminalHyperlink::trusted_workspace_file(/*columns*/ 0..11, file);";
      Check "assert!(link.destination.starts_with(\"file://\"));";
      Check "assert_eq!(osc8_hyperlink(&link.destination, \"safe.rs\"), \
      \"safe.rs\");";
      Act "for candidate in [ \"../safe.rs\", \"src/../src/safe.rs\", \
      \"/src/safe.rs\", \"src\\\\\\\\safe.rs\", \"src\\\\..\\\\safe.rs\", \
      \"\\\\src\\\\safe.rs\", \"\\\\\\\\server\\\\share\\\\safe.rs\", \
      \"C:\\\\src\\\\safe.rs\", \"file://src/safe.rs\", \
      \"src/safe.rs\\u{7}\", \"src/.hidden.rs\", \"src/missing.rs\", \
      \"src/directory.rs\", \"src/run.py\", ] { ... }";
      Setup "#[cfg(unix)] { ... }" ]

(* ---- src/terminal_hyperlinks_tests.rs ---- *)

(* src/terminal_hyperlinks_tests.rs:5 *)
let oversized_destinations_remain_plain_text () =
  scenario
    [ Setup "let prefix = \"https://example.com/\";";
      Setup "let destination = format!( \"{prefix}{}\", \
      \"a\".repeat(MAX_HYPERLINK_DESTINATION_BYTES - prefix.len()) );";
      Check "assert_eq!(web_destination(&destination), \
      Some(destination.clone()));";
      Setup "let oversized = format!(\"{destination}é\");";
      Check "assert_eq!(web_destination(&oversized), None);";
      Check "assert_eq!(osc8_hyperlink(&oversized, \"visible\"), \
      \"visible\");";
      Act "// Explicit Markdown links can reach the cell marker without \
      bare-URL detection. let line = HyperlinkLine { source: None, line: \
      Line::from(\"visible\"), hyperlinks: \
      vec![TerminalHyperlink::web(/*columns*/ 0..7, oversized)], };";
      Setup "let mut buf = Buffer::with_lines([\"visible\"]);";
      Setup "let expected = buf.clone();";
      Setup "let area = buf.area;";
      Act "mark_buffer_hyperlinks(&mut buf, area, &[line], /*scroll_rows*/ \
      0);";
      Check "assert_eq!(buf, expected);";
      Setup "let file = format!(\"file:///{}\", \"%20\".repeat(3000));";
      Act "mark_hyperlink_cells(&mut buf, area, &file);";
      Check "assert_eq!(buf, expected);" ]

(* src/terminal_hyperlinks_tests.rs:33 *)
let discovers_many_web_urls_with_incremental_columns () =
  scenario
    [ Setup "let destination = \"https://x.io\";";
      Setup "let token = format!(\"👩‍💻 ({destination}).\\u{2003}\");";
      Setup "let text = token.repeat(/*n*/ 50_000);";
      Setup "let expected = (0..50_000) .map(|index| { let start = index * \
      display_width(&token) + 4; TerminalHyperlink::web(start..start + \
      destination.len(), destination.to_string()) }) .collect::<Vec<_>>();";
      Check "assert_eq!(web_links_in_text(&text), expected);" ]

(* src/terminal_hyperlinks_tests.rs:47 *)
let trims_long_runs_of_unmatched_closing_delimiters () =
  scenario
    [ Setup "let destination = \"https://example.com/a_(b)[c]{d}<e>\";";
      Setup "let text = format!(\"{destination}{}\", \")]}>\".repeat(/*n*/ \
      50_000));";
      Check "assert_eq!( web_links_in_text(&text), \
      vec![TerminalHyperlink::web( /*columns*/ 0..destination.len(), \
      destination.to_string(), )] );" ]

(* src/terminal_hyperlinks_tests.rs:60 *)
let decorated_hyperlinks_preserve_joined_emoji_columns () =
  scenario
    [ Setup "let destination = \"https://example.test/👩‍💻/path\";";
      Setup "let line = annotate_web_urls_in_line(Line::from(format!(\"👩‍💻 \
      {destination} tail\")));";
      Check "assert_eq!( decorate_spans(&line), vec![Span::from(format!( \
      \"👩‍💻 {} tail\", osc8_hyperlink(destination, destination) ))] );" ]

(* src/terminal_hyperlinks_tests.rs:73 *)
let source_wrapping_clips_a_cursor_sentinel_at_the_input_boundary () =
  scenario
    [ Setup "let destination = \"https://example.test/pull/9410\";";
      Setup "let text = format!(\"› [configuration \
      editor]({destination})\");";
      Setup "let source = \
      annotate_web_urls_in_line(Line::from(text.clone()));";
      Setup "let mut wrapped = \
      crate::wrapping::word_wrap_line_with_source(&source.line, \
      text.len());";
      Act "wrapped.last_mut().expect(\"wrapped line\").range.end += 1;";
      Setup "let actual = remap_source_wrapped_line(&source, wrapped);";
      Setup "let mut expected = source;";
      Act "expected.source = \
      Some(LogicalLineSource::from_line(&expected.line));";
      Check "assert!(lines_with_sources_eq(&actual, &[expected]));" ]

(* ---- src/terminal_palette.rs ---- *)

(* src/terminal_palette.rs:95 *)
type test_palette = string * string

let test_palette_detail = "type TestPalette = (Option<DefaultColors>, StdoutColorLevel)"

(* src/terminal_palette.rs:99 *)
let test_palette_terminal_palette = "static TEST_PALETTE: std::cell::Cell<Option<TestPalette>> = const { std::cell::Cell::new(None) }"

(* src/terminal_palette.rs:115 *)
let with_test_default_colors () =
  scenario
    [ Act "with_test_palette(colors.into().map(DefaultColors::from), \
      render)" ]

(* src/terminal_palette.rs:123 *)
let with_test_palette () =
  scenario
    [ Act "with_test_palette_for_level(colors, \
      StdoutColorLevel::TrueColor, render)" ]

(* src/terminal_palette.rs:128 *)
let with_test_palette_for_level () =
  scenario
    [ Setup "struct Restore(Option<TestPalette>);";
      Setup "impl Drop for Restore { fn drop(&mut self) { \
      TEST_PALETTE.set(self.0); } }";
      Setup "let _restore = Restore(TEST_PALETTE.replace(Some((colors, \
      level))));";
      Act "render()" ]

(* src/terminal_palette.rs:506 *)
let best_color_uses_truecolor_without_quantization () =
  scenario
    [ Check "assert_eq!( best_color_for_color_level((12, 34, 56), \
      StdoutColorLevel::TrueColor), rgb_color((12, 34, 56)) );" ]

(* src/terminal_palette.rs:514 *)
let best_color_resets_for_ansi16 () =
  scenario
    [ Check "assert_eq!( best_color_for_color_level((12, 34, 56), \
      StdoutColorLevel::Ansi16), Color::Reset );" ]

(* ---- src/terminal_title.rs ---- *)

(* src/terminal_title.rs:218 *)
let sanitizes_terminal_title () =
  scenario
    [ Setup "let sanitized = sanitize_terminal_title( \"Project\\t|\\nWorking\\x1b\\x07\\u{009D}\\u{009C} \
      | Thread \", TitleEncoding::Unicode, );";
      Check "assert_eq!(sanitized, \"Project | Working | Thread\");" ]

(* src/terminal_title.rs:227 *)
let strips_invisible_format_chars_from_terminal_title () =
  scenario
    [ Setup "let sanitized = sanitize_terminal_title( \
      \"Pro\\u{202E}j\\u{2066}e\\u{200F}c\\u{061C}t\\u{200B} \
      \\u{FEFF}T\\u{2060}itle\", TitleEncoding::Unicode, );";
      Check "assert_eq!(sanitized, \"Project Title\");" ]

(* src/terminal_title.rs:236 *)
let truncates_terminal_title () =
  scenario
    [ Setup "let input = \"a\".repeat(MAX_TERMINAL_TITLE_CHARS + 10);";
      Setup "let sanitized = sanitize_terminal_title(&input, \
      TitleEncoding::Unicode);";
      Check "assert_eq!(sanitized.len(), MAX_TERMINAL_TITLE_CHARS);" ]

(* src/terminal_title.rs:243 *)
let truncation_prefers_visible_char_over_pending_space () =
  scenario
    [ Setup "let input = format!(\"{} b\", \
      \"a\".repeat(MAX_TERMINAL_TITLE_CHARS - 1));";
      Setup "let sanitized = sanitize_terminal_title(&input, \
      TitleEncoding::Unicode);";
      Check "assert_eq!(sanitized.len(), MAX_TERMINAL_TITLE_CHARS);";
      Check "assert_eq!(sanitized.chars().last(), Some('b'));" ]

(* src/terminal_title.rs:251 *)
let writes_osc_title_with_bel_terminator () =
  scenario
    [ Setup "let mut out = String::new();";
      Act "SetWindowTitle(\"hello\".to_string()) .write_ansi(&mut out) \
      .expect(\"encode terminal title\");";
      Check "assert_eq!(out, \"\\x1b]0;hello\\x07\");" ]

(* src/terminal_title.rs:260 *)
let screen_title_stays_ascii_across_activity_and_user_named_fields () =
  scenario
    [ Setup "let title = \"☁️ ● ⠇ | ě[31m thread \\u{202e}\\x07| 日本語 ćafé \
      \";";
      Setup "let screen = sanitize_terminal_title(title, \
      TitleEncoding::Ascii);";
      Setup "let unicode = sanitize_terminal_title(title, \
      TitleEncoding::Unicode);";
      Check "assert!(screen.is_ascii());";
      Snapshot "insta::assert_snapshot!( format!(\"Screen: \
      {screen}\\nDirect: {unicode}\"), @r#\"Screen: ? * | | ?[31m thread | \
      ??? ?af? Direct: ☁️ ● ⠇ | ě[31m thread | 日本語 ćafé \"# );";
      Check "assert_eq!( sanitize_terminal_title(\"日本語\", \
      TitleEncoding::Ascii), \"???\");";
      Check "assert_eq!( \
      sanitize_terminal_title(\"\\x07\\x1b\\u{202E}\\u{FEFF}\", \
      TitleEncoding::Ascii), \"\");" ]

let all_scenarios =
  [ ambiguous_width_requires_a_direct_console_and_a_complete_measurement ();
    program_resume_does_not_require_a_known_terminal_brand ();
    live_palette_requires_a_supported_direct_local_terminal ();
    wsl_image_hint_avoids_altgr_when_the_terminal_probe_is_inconclusive ();
    macos_wezterm_falls_back_for_files_only ();
    desktop_and_file_links_follow_the_current_pane ();
    hc_clipboard_routing ();
    terminal_links_exclude_devices_and_pipes ();
    local_file_links_keep_drive_like_posix_directories_distinct ();
    only_web_destinations_receive_osc8 ();
    discovers_punctuated_web_url_columns ();
    hyperlink_columns_follow_a_long_prefix_without_wrapping ();
    preserves_balanced_parentheses_in_bare_web_urls ();
    decorates_a_contiguous_web_link_with_one_osc8_pair ();
    wrapping_maps_repeated_link_labels_by_source_position ();
    wrapping_maps_multiple_links_across_indented_unicode_lines ();
    buffer_hyperlinks_follow_word_wrapping ();
    buffer_hyperlinks_follow_scrolled_wrapped_rows ();
    buffer_hyperlinks_follow_wrapped_wide_glyphs ();
    buffer_hyperlinks_follow_wrapped_halfwidth_dakuten ();
    forced_width_hyperlinks_render_wide_and_halfwidth_cells_snapshot ();
    buffer_hyperlinks_preserve_visible_cell_width_for_ratatui_diff ();
    matching_hyperlinks_preserve_visible_cell_width_for_ratatui_diff ();
    trusted_file_destination_receives_osc8_without_enabling_plain_file_links ();
    trusted_workspace_files_require_confined_regular_inert_sources ();
    oversized_destinations_remain_plain_text ();
    discovers_many_web_urls_with_incremental_columns ();
    trims_long_runs_of_unmatched_closing_delimiters ();
    decorated_hyperlinks_preserve_joined_emoji_columns ();
    source_wrapping_clips_a_cursor_sentinel_at_the_input_boundary ();
    with_test_default_colors ();
    with_test_palette ();
    with_test_palette_for_level ();
    best_color_uses_truecolor_without_quantization ();
    best_color_resets_for_ansi16 ();
    sanitizes_terminal_title ();
    strips_invisible_format_chars_from_terminal_title ();
    truncates_terminal_title ();
    truncation_prefers_visible_char_over_pending_space ();
    writes_osc_title_with_bel_terminator ();
    screen_title_stays_ascii_across_activity_and_user_named_fields () ]

(* ---- executable semantic pins ---- *)
(* terminal_title.rs sanitization/truncation/OSC and the
   palette test-cell shape, over the production bodies. *)
let terminal_title_pin =
  let module T = Codex_terminal_title_status in
  T.sanitize_terminal_title
    "  Project\t|\nWorking\x1b\x07\xc2\x9d\xc2\x9c |  Thread  "
    T.Unicode
  = "Project | Working | Thread"
  && String.length
       (T.sanitize_terminal_title
          (String.make (T.max_terminal_title_chars + 10) 'a')
          T.Unicode)
     = T.max_terminal_title_chars
  && T.set_window_title_ansi "hello" = "\x1b]0;hello\x07"
  && T.sanitize_terminal_title
       "\xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e" T.Ascii
     = "???"
