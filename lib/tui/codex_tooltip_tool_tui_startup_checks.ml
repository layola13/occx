(* Tool output, tooltips, transcript image/reflow, tui panic and startup checks: body transcription. Upstream:
   src/tool_output_tests.rs (8),
   src/tooltips.rs (14),
   src/transcript_image_tests.rs (2),
   src/transcript_reflow.rs (1),
   src/tui.rs (9),
   src/tui_panic_tests.rs (6),
   src/tui_startup_tests.rs (7) at 52baeae
   (47 declarations), as ordered setup/act/check/snapshot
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

(* ---- src/tool_output_tests.rs ---- *)

(* src/tool_output_tests.rs:6 *)
let preview_caps_wrapped_output_and_counts_hidden_logical_lines () =
  scenario
    [ Setup "let lines = [ \"first\", \
      \"https://example.test/a/very/long/path/that/exceeds/the/preview\", \
      \"last\", ];";
      Setup "let preview = visible_lines(tool_output_hyperlink_preview( \
      lines.into_iter().map(Line::from), /*width*/ 16, /*total_lines*/ 10, \
      ));";
      Check "assert_eq!(preview.len(), PREVIEW_LINES + 1);";
      Check "assert!( preview[..PREVIEW_LINES] .iter() .all(|line| \
      line.width() <= 16) );";
      Snapshot "insta::assert_snapshot!( preview .iter() \
      .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\") );" ]

(* src/tool_output_tests.rs:33 *)
let preview_preserves_short_output_and_blank_lines () =
  scenario
    [ Setup "let lines = vec![\"first\".red().into(), Line::default(), \
      \"last\".dim().into()];";
      Setup "let mut preview = ToolOutputPreview::new(/*width*/ 40, \
      /*omitted*/ 0);";
      Act "for line in lines.clone() { preview.push_line(line); }";
      Check "assert_eq!(visible_lines(preview.finish_hyperlink_lines()), \
      lines);" ]

(* src/tool_output_tests.rs:43 *)
let preview_preserves_hyperlinks_and_original_logical_source () =
  scenario
    [ Setup "let line = Line::from(\"one two three four five\".red());";
      Setup "let source = LogicalLineSource::from_line(&line);";
      Setup "let destination = \
      \"https://example.test/original\".to_owned();";
      Setup "let mut preview = ToolOutputPreview::new(/*width*/ 6, \
      /*omitted*/ 0);";
      Act "preview.push_hyperlink_line(HyperlinkLine { line, hyperlinks: \
      vec![TerminalHyperlink::web( /*columns*/ 0..24, destination.clone(), \
      )], source: Some(source.clone()), });";
      Setup "let preview = preview.finish_hyperlink_lines();";
      Check "assert_eq!( preview[..PREVIEW_LINES] .iter() .map(|line| ( \
      line.line.clone(), line.hyperlinks.clone(), line.source.clone() )) \
      .collect::<Vec<_>>(), [(\"one\", 0..3), (\"two\", 6..9), (\"three\", \
      10..15)] .into_iter() .map(|(text, range)| { ... } ) \
      .collect::<Vec<_>>(), );";
      Check "assert_eq!( ( preview[PREVIEW_LINES].source.clone(), \
      preview[PREVIEW_LINES].hyperlinks.clone() ), (None, Vec::new()), );" ]

(* src/tool_output_tests.rs:92 *)
let preview_counts_newline_dense_output () =
  scenario
    [ Setup "let mut rendered = 0;";
      Setup "let preview = visible_lines(tool_output_hyperlink_preview( \
      std::iter::repeat_n(Line::default(), /*n*/ 100_000).inspect(|_| \
      rendered += 1), /*width*/ 40, /*total_lines*/ 100_000, ));";
      Check "assert_eq!(rendered, PREVIEW_LINES);";
      Check "assert_eq!( \
      preview.iter().map(ToString::to_string).collect::<Vec<_>>(), [\"\", \
      \"\", \"\", \"+99997 lines (⌃t to view transcript)\"], );" ]

(* src/tool_output_tests.rs:107 *)
let preview_caps_combining_text_across_styled_spans () =
  scenario
    [ Setup "let marks = \"\\u{301}\".repeat(MAX_PREVIEW_LINE_BYTES / 4);";
      Setup "let preview = tool_output_hyperlink_preview( [ \
      Line::from(vec![\"e\".red(), marks.clone().dim(), \
      marks.clone().blue()]), \"later\".into(), ], /*width*/ 80, \
      /*total_lines*/ 2, );";
      Setup "let expected_line = Line::from(vec![ \"e\".red(), \
      marks.clone().dim(), marks[..marks.len() - 2].blue(), ]);";
      Check "assert_eq!( preview[0].source, \
      Some(LogicalLineSource::from_line(&expected_line)), );";
      Check "assert_eq!( visible_lines(preview), vec![ expected_line, \"+2 \
      lines (⌃t to view transcript)\".dim().into() ], );" ]

(* src/tool_output_tests.rs:136 *)
let command_preview_matches_streamed_and_completed_output () =
  scenario
    [ Setup "use crate::exec_cell::CommandOutput;";
      Setup "use crate::exec_cell::new_active_exec_command;";
      Setup "use crate::history_cell::HistoryCell;";
      Setup "use codex_app_server_protocol::CommandExecutionSource;";
      Setup "use std::time::Duration;";
      Setup "let mut cell = new_active_exec_command( \
      \"call-preview\".into(), vec![\"bash\".into(), \"-lc\".into(), \
      \"echo output\".into()], Vec::new(), CommandExecutionSource::Agent, \
      /*interaction_input*/ None, /*animations_enabled*/ false, );";
      Setup "let output = \
      \"first\\nsecond\\nthird\\nupdating\\r\\x1b[Kfourth\\r\\nfifth\\n\";";
      Act "cell.append_output(\"call-preview\", output);";
      Setup "let live = cell.display_lines(/*width*/ 80);";
      Act "cell.complete_call( \"call-preview\", \
      CommandOutput::new(/*exit_code*/ 0, output.into()), Duration::ZERO, \
      );";
      Setup "let completed = cell.display_lines(/*width*/ 80);";
      Check "assert_eq!(&live[1..], &completed[1..]);";
      Snapshot "insta::assert_snapshot!(format!( \
      \"history:\\n{}\\n\\ncompact:\\n{}\\n\\ntranscript:\\n{}\", \
      completed .iter() .map(ToString::to_string) .collect::<Vec<_>>() \
      .join(\"\\n\"), visible_lines(cell.compact_hyperlink_lines(/*width*/ \
      80)) .iter() .map(ToString::to_string) .collect::<Vec<_>>() \
      .join(\"\\n\"), cell.transcript_lines(/*width..." ]

(* src/tool_output_tests.rs:182 *)
let command_preview_links_every_fragment_of_a_bare_url () =
  scenario
    [ Setup "use crate::exec_cell::CommandOutput;";
      Setup "use crate::exec_cell::new_active_exec_command;";
      Setup "use crate::history_cell::HistoryCell;";
      Setup "use codex_app_server_protocol::CommandExecutionSource;";
      Setup "use std::time::Duration;";
      Setup "let mut cell = new_active_exec_command( \
      \"call-preview\".into(), vec![\"bash\".into(), \"-lc\".into(), \
      \"echo output\".into()], Vec::new(), \
      CommandExecutionSource::UnifiedExecStartup, /*interaction_input*/ \
      None, /*animations_enabled*/ false, );";
      Setup "let url = \
      \"https://example.test/reports/alpha-bravo-charlie-delta-echo-foxtrot\";";
      Act "cell.complete_call( \"call-preview\", \
      CommandOutput::new(/*exit_code*/ 0, url.into()), Duration::ZERO, );";
      Setup "let rows = cell.display_hyperlink_lines(/*width*/ 40);";
      Setup "let mut fragments = Vec::new();";
      Act "for row in rows { for link in row.hyperlinks { \
      assert_eq!(link.terminal_destination().as_deref(), Some(url)); \
      fragments.push( row.line .to_string() .chars() \
      .skip(link.columns.start) .take(link.columns.len()) \
      .collect::<String>(), ); } }";
      Check "assert!(fragments.len() > 1);";
      Check "assert_eq!(fragments.concat(), url);" ]

(* src/tool_output_tests.rs:223 *)
let bounded_preview_does_not_invent_a_destination_for_a_partial_url () =
  scenario
    [ Setup "let text = format!(\"https://example.test/{}\", \
      \"a\".repeat(200));";
      Setup "let rows = tool_output_hyperlink_preview( [Line::from(text)], \
      /*width*/ 40, /*total_lines*/ 1, );";
      Check "assert!(rows.iter().all(|row| row.hyperlinks.is_empty()));" ]

(* ---- src/tooltips.rs ---- *)

(* src/tooltips.rs:385 *)
let random_tooltip_returns_some_tip_when_available () =
  scenario
    [ Setup "let mut rng = StdRng::seed_from_u64(42);";
      Check "assert!(pick_tooltip(&mut rng, \
      &TuiKeymap::default()).is_some());" ]

(* src/tooltips.rs:391 *)
let random_tooltip_is_reproducible_with_seed () =
  scenario
    [ Setup "let expected = { let mut rng = StdRng::seed_from_u64(7); \
      pick_tooltip(&mut rng, &TuiKeymap::default()) };";
      Setup "let mut rng = StdRng::seed_from_u64(7);";
      Check "assert_eq!(expected, pick_tooltip(&mut rng, \
      &TuiKeymap::default()));" ]

(* src/tooltips.rs:402 *)
let desktop_app_tips_render_at_narrow_width () =
  scenario
    [ Setup "let cwd = std::env::current_dir().unwrap();";
      Act "for (platform, tip) in [ (\"macos\", MACOS_APP_TOOLTIP), \
      (\"windows\", WINDOWS_APP_TOOLTIP), (\"linux\", LINUX_APP_TOOLTIP), \
      ] { ... }" ]

(* src/tooltips.rs:419 *)
let desktop_app_tooltip_uses_supported_platform_launcher () =
  scenario
    [ Setup "let tooltip = TOOLTIPS .iter() .copied() .find(|tip| \
      tip.contains(\"desktop app\"));";
      Act "if linux_app_tooltip(LinuxDesktopSession::current()).is_some() \
      { ... } else if IS_MACOS { let tooltip = tooltip.expect(\"macOS \
      should advertise the desk" ]

(* src/tooltips.rs:441 *)
let linux_desktop_app_tooltip_requires_graphical_native_session () =
  scenario
    [ Check "assert_eq!( linux_app_tooltip(LinuxDesktopSession { \
      has_display: true, is_wsl: false, }), Some(LINUX_APP_TOOLTIP) );";
      Check "assert_eq!( linux_app_tooltip(LinuxDesktopSession { \
      has_display: false, is_wsl: false, }), None );";
      Check "assert_eq!( linux_app_tooltip(LinuxDesktopSession { \
      has_display: true, is_wsl: true, }), None );" ]

(* src/tooltips.rs:467 *)
let plans_use_platform_app_tip () =
  scenario
    [ Act "for plan in [ Some(PlanType::Free), Some(PlanType::Go), \
      Some(PlanType::Plus), Some(PlanType::Pro), None, ] { ... }" ]

(* src/tooltips.rs:488 *)
let announcement_tip_toml_picks_last_matching () =
  scenario
    [ Setup "let toml = r#\"[[announcements]] content = \"first\"from_date \
      = \"2000-01-01\"[[announcements]] content = \"latest match\"version_regex \
      = \".*\"target_app = \"cli\"[[announcements]] content = \"should not \
      match\"to_date = \"2000-01-01\"\"#;";
      Check "assert_eq!( Some(\"latest match\".to_string()), \
      AnnouncementTips::parse(toml).and_then(|tips| tips.select(/*plan*/ \
      None)) );";
      Setup "let toml = r#\"[[announcements]] content = \"first\"from_date \
      = \"2000-01-01\"target_app = \"cli\"[[announcements]] content = \
      \"latest match\"version_regex = \".*\"[[announcements]] content = \
      \"should not match\"to_date = \"2000-01-01\"\"#;";
      Check "assert_eq!( Some(\"latest match\".to_string()), \
      AnnouncementTips::parse(toml).and_then(|tips| tips.select(/*plan*/ \
      None)) );" ]

(* src/tooltips.rs:531 *)
let announcement_tip_toml_picks_no_match () =
  scenario
    [ Setup "let toml = r#\"[[announcements]] content = \"first\"from_date \
      = \"2000-01-01\"to_date = \"2000-01-05\"[[announcements]] content = \
      \"latest match\"version_regex = \"invalid_version_name\"[[announcements]] \
      content = \"should not match either \"target_app = \"vsce\"\"#;";
      Check "assert_eq!( None, \
      AnnouncementTips::parse(toml).and_then(|tips| tips.select(/*plan*/ \
      None)) );" ]

(* src/tooltips.rs:554 *)
let announcement_tip_toml_bad_deserialization () =
  scenario
    [ Setup "let toml = r#\"[[announcements]] content = 123 from_date = \
      \"2000-01-01\"\"#;";
      Check "assert_eq!( None, \
      AnnouncementTips::parse(toml).and_then(|tips| tips.select(/*plan*/ \
      None)) );" ]

(* src/tooltips.rs:568 *)
let announcement_tip_toml_parse_comments () =
  scenario
    [ Setup "let toml = r#\"# Example announcement tips for Codex TUI. # \
      Each [[announcements]] entry is evaluated in order; the last \
      matching one is shown. # Dates are UTC, formatted as YYYY-MM-DD. The \
      from_date is inclusive and the to_date is exclusive. # version_regex \
      matches against the CLI version (env!(\"CARGO_PKG_VERSION\")...";
      Check "assert_eq!( Some(\"This is a test \
      announcement\".to_string()), \
      AnnouncementTips::parse(toml).and_then(|tips| tips.select(/*plan*/ \
      None)) );" ]

(* src/tooltips.rs:596 *)
let announcement_tip_toml_matches_target_plan_type () =
  scenario
    [ Setup "let toml = r#\"[[announcements]] content = \"all plans\"[[announcements]] \
      content = \"pro announcement\"target_plan_types = [\"pro\", \
      \"enterprise\"] [[announcements]] content = \"free announcement\"target_plan_types \
      = [\"free\"] \"#;";
      Setup "let tips = AnnouncementTips::parse(toml).unwrap();";
      Check "assert_eq!( Some(\"pro announcement\".to_string()), \
      tips.select(Some(PlanType::Pro)) );";
      Check "assert_eq!( Some(\"free announcement\".to_string()), \
      tips.select(Some(PlanType::Free)) );";
      Check "assert_eq!( Some(\"all plans\".to_string()), \
      tips.select(Some(PlanType::Plus)) );";
      Check "assert_eq!(Some(\"all plans\".to_string()), \
      tips.select(/*plan*/ None));" ]

(* src/tooltips.rs:627 *)
let announcement_tip_toml_rejects_unknown_target_plan_type () =
  scenario
    [ Setup "let toml = r#\"[[announcements]] content = \"all plans\"[[announcements]] \
      content = \"typo announcement\"target_plan_types = [\"prp\"] \"#;";
      Check "assert_eq!( Some(\"all plans\".to_string()), \
      AnnouncementTips::parse(toml).and_then(|tips| \
      tips.select(Some(PlanType::Unknown))) );" ]

(* src/tooltips.rs:644 *)
let announcement_tip_toml_matches_target_os () =
  scenario
    [ Setup "let toml = r#\"[[announcements]] content = \"linux \
      announcement\"target_oses = [\"linux\"] [[announcements]] content = \
      \"macos announcement\"target_oses = [\"macos\"] [[announcements]] \
      content = \"windows announcement\"target_oses = [\"windows\"] \"#;";
      Setup "let expected = if cfg!(target_os = \"macos\") { \"macos \
      announcement\"} else if cfg!(target_os = \"windows\") { \"windows \
      announcement\"} else { \"linux announcement\"};";
      Check "assert_eq!( Some(expected.to_string()), \
      AnnouncementTips::parse(toml).and_then(|tips| tips.select(/*plan*/ \
      None)) );" ]

(* src/tooltips.rs:673 *)
let announcement_tip_toml_rejects_unknown_target_os () =
  scenario
    [ Setup "let toml = r#\"[[announcements]] content = \"all operating \
      systems\"[[announcements]] content = \"typo announcement\"target_oses \
      = [\"amiga\"] \"#;";
      Check "assert_eq!( Some(\"all operating systems\".to_string()), \
      AnnouncementTips::parse(toml).and_then(|tips| tips.select(/*plan*/ \
      None)) );" ]

(* ---- src/transcript_image_tests.rs ---- *)

(* src/transcript_image_tests.rs:8 *)
let padding_keeps_fitted_pixels_at_their_original_scale () =
  scenario
    [ Setup "let pixel = |x, y| image::Rgba([x as u8, y as u8, 42, 255]);";
      Setup "let toolbar = RgbaImage::from_fn(/*width*/ 299, /*height*/ \
      37, pixel);";
      Setup "let expected = RgbaImage::from_fn(/*width*/ 300, /*height*/ \
      52, |x, y| { *toolbar .get_pixel_checked(x, y) \
      .unwrap_or(&image::Rgba([0; 4])) });";
      Check "assert_eq!( pad_to_cells(toolbar, /*cell_width*/ 12, \
      /*cell_height*/ 26), expected );" ]

(* src/transcript_image_tests.rs:23 *)
let sixel_output_fits_wide_images_within_the_original_encoding_budget () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let path = dir.path().join(\"image.png\");";
      Setup "let load = |columns| { PreparedImage::load_for_cells( \
      &local::ImageFile::at(&path).unwrap(), columns, \
      ImageProtocol::Sixel, PreviewKind::Generated, /*cell_size*/ \
      Some((10, 20)), ) .unwrap() .image };";
      Setup "let source = RgbaImage::from_fn( /*width*/ 300, /*height*/ \
      37, |x, y| image::Rgba([x as u8, y as u8, 42, 255]), );";
      Act "source.save(&path).unwrap();";
      Setup "let image = load(30);";
      Check "assert_eq!((image.columns, image.rows), (30, 2));";
      Check "assert_eq!(image.pixels, source);";
      Check "assert_eq!(load(20).pixels.dimensions(), (200, 25));";
      Act "for (width, height) in [(600, 74), (900, 42), (720, 320)] { \
      RgbaImage::new(width, height).save(&path).unwrap(); let (w, h) = \
      load(48).pixels.dimensions(); assert!(w * h <= 160 * 80); assert!(w \
      * h.div_ceil(6) <= 160 * 14); }" ]

(* ---- src/transcript_reflow.rs ---- *)

(* src/transcript_reflow.rs:114 *)
let set_due_for_test () =
  scenario
    [ Act "self.pending_until = Some(Instant::now() - \
      Duration::from_millis(1));" ]

(* ---- src/tui.rs ---- *)

(* src/tui.rs:91 *)
let panic_tests_module = "mod panic_tests;"

(* src/tui.rs:98 *)
let startup_tests_module = "mod startup_tests;"

(* src/tui.rs:163 *)
let unfocused_notification_condition_is_suppressed_when_focused () =
  scenario
    [ Check "assert!(!should_emit_notification( \
      NotificationCondition::Unfocused, /*terminal_focused*/ true ));" ]

(* src/tui.rs:171 *)
let always_notification_condition_emits_when_focused () =
  scenario
    [ Check "assert!(should_emit_notification( \
      NotificationCondition::Always, /*terminal_focused*/ true ));" ]

(* src/tui.rs:179 *)
let windows_console_input_modes_preserve_original_vt_input_state () =
  scenario
    [ Setup "let input_record_mode = \
      super::windows_console::input_record_mode(/*mode*/ 0x398);";
      Check "assert_eq!(input_record_mode, 0x198);";
      Check "assert_eq!( super::windows_console::restored_input_mode( \
      input_record_mode, \
      super::windows_console::VirtualTerminalInput::Enabled, ), 0x398 );";
      Check "assert_eq!( super::windows_console::restored_input_mode( \
      /*mode*/ 0x198, \
      super::windows_console::VirtualTerminalInput::Disabled, ), 0x198 );" ]

(* src/tui.rs:199 *)
let unfocused_notification_condition_emits_when_unfocused () =
  scenario
    [ Check "assert!(should_emit_notification( \
      NotificationCondition::Unfocused, /*terminal_focused*/ false ));" ]

(* src/tui.rs:207 *)
let first_viewport_change_clears_from_new_viewport_when_old_viewport_is_empty () =
  scenario
    [ Setup "let width = 12;";
      Setup "let height = 4;";
      Setup "let backend = VT100Backend::new(width, height);";
      Setup "let mut terminal = \
      CustomTerminal::with_options_and_cursor_position(backend, Position { \
      x: 0, y: 1 }) .expect(\"terminal\");";
      Act "write!( terminal.backend_mut(), \"shell line\\r\\nstale \
      cells\\r\\nmore stale\") .expect(\"prefill terminal\");";
      Act "clear_for_viewport_change( &mut terminal, Rect::new( /*x*/ 0, \
      /*y*/ 1, /*width*/ width, /*height*/ height - 1, ), ) \
      .expect(\"clear transition\");";
      Setup "let rows: Vec<String> = terminal .backend() .vt100() \
      .screen() .rows(/*start*/ 0, width) .collect();";
      Check "assert!( rows[0].contains(\"shell line\"), \"expected content \
      before the viewport to remain visible, rows: {rows:?}\");";
      Check "assert!( !rows.iter().skip(1).any(|row| \
      row.contains(\"stale\")), \"expected stale cells inside the new \
      viewport to be cleared, rows: {rows:?}\");" ]

(* src/tui.rs:248 *)
let inserting_history_lines_schedules_a_draw () =
  scenario
    [ Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"test tui\");";
      Setup "let mut draw_rx = tui.draw_tx.subscribe();";
      Act "tui.insert_history_lines(vec![Line::from(\"committed stream \
      line\")]);";
      Act "tokio::time::advance(std::time::Duration::from_millis(20)).await;";
      Check "assert!(matches!( \
      tokio::time::timeout(std::time::Duration::from_millis(50), \
      draw_rx.recv()).await, Ok(Ok(())) ));" ]

(* src/tui.rs:804 *)
let pending_history_lines_for_test () =
  scenario
    [ Act "self.pending_history_lines .iter() .flat_map(|batch| \
      batch.lines.iter().cloned()) .collect()" ]

(* ---- src/tui_panic_tests.rs ---- *)

(* src/tui_panic_tests.rs:14 *)
let before_panic = "\x1b]1337;codex-before-panic\x07"

(* src/tui_panic_tests.rs:15 *)
let before_recovery = "\x1b]1337;codex-before-recovery\x07"

(* src/tui_panic_tests.rs:16 *)
let before_visible_frame = "\x1b]1337;codex-before-visible-frame\x07"

(* src/tui_panic_tests.rs:17 *)
let after_visible_frame = "\x1b]1337;codex-after-visible-frame\x07"

(* src/tui_panic_tests.rs:20 *)
let caught_panic_rehides_cursor_before_repainting_and_restores_its_shape () =
  scenario
    [ Setup "let mut master = -1;";
      Setup "let mut slave = -1;";
      Setup "let mut size = libc::winsize { ws_row: 24, ws_col: 80, \
      ws_xpixel: 0, ws_ypixel: 0, };";
      Act "// SAFETY: openpty initializes both file descriptors and reads \
      the supplied window size. let result = unsafe { libc::openpty( &mut \
      master, &mut slave, std::ptr::null_mut(), std::ptr::null_mut(), \
      std::ptr::addr_of_mut!(size), ) };";
      Check "assert!( result == 0, \"open test PTY: {}\", \
      std::io::Error::last_os_error() );";
      Act "// SAFETY: a successful openpty call returned two owned file \
      descriptors. let mut master = unsafe { File::from_raw_fd(master) };";
      Act "// SAFETY: the slave descriptor is distinct from the master and \
      is likewise newly owned. let slave = unsafe { \
      File::from_raw_fd(slave) };";
      Act "master .write_all(b\"\\x1b[<51;2;56M\\n\") .expect(\"queue \
      mouse report\");";
      Setup "let child = \
      Command::new(std::env::current_exe().expect(\"current test \
      binary\")) .args([ \"--exact\", \
      \"tui::panic_tests::caught_panic_pty_child\", \"--ignored\", \
      \"--nocapture\", ]) .env(\"CODEX_TUI_CAUGHT_PANIC_PTY_CHILD\", \
      \"1\") .stdin(Stdio::from(slave.try_clone().expect(\"clone PTY \
      slave\"))) .stdout(Stdio::from(slave)) .std...";
      Setup "let reader = std::thread::spawn(move || { let mut output = \
      Vec::new(); let mut buffer = [0; 4096]; loop { match \
      master.read(&mut buffer) { Ok(0) => break, Ok(read) => \
      output.extend_from_slice(&buffer[..read]), Err(err) if err.kind() == \
      std::io::ErrorKind::Interrupted => {} // Linux reports EIO when the \
      last PTY slav...";
      Setup "let child = child .wait_with_output() .expect(\"wait for \
      caught panic child\");";
      Setup "let output = reader.join().expect(\"read caught panic \
      terminal output\");";
      Setup "let output = String::from_utf8_lossy(&output);";
      Check "assert!( child.status.success(), \"child stderr: \
      {}\\nterminal: {output}\", String::from_utf8_lossy(&child.stderr) );";
      Setup "let (_, output) = \
      output.split_once(BEFORE_PANIC).expect(\"before panic\");";
      Setup "let (hook, output) = \
      output.split_once(BEFORE_RECOVERY).expect(\"before recovery\");";
      Setup "let (hidden, output) = output \
      .split_once(BEFORE_VISIBLE_FRAME) .expect(\"before visible frame\");";
      Setup "let (visible, _) = output .split_once(AFTER_VISIBLE_FRAME) \
      .expect(\"after visible frame\");";
      Setup "let cursor_move = \
      regex_lite::Regex::new(r\"\\x1b\\[[0-9]+;[0-9]+H\").expect(\"cursor \
      move regex\");";
      Check "assert!( hook.contains(\"\\x1b[0 q\") && \
      hook.contains(\"\\x1b[?25h\"), \"panic hook did not reset and show \
      the cursor\");";
      Check "assert!( hidden.find(\"\\x1b[?25l\").expect(\"hide after \
      panic\") < cursor_move .find(hidden) .expect(\"repaint cursor \
      movement\") .start(), \"repaint moved a visible cursor\");";
      Check "assert!( !hidden.contains(\"\\x1b[?25h\"), \"hidden frame \
      exposed the cursor\");";
      Check "assert!( visible.find(\"\\x1b[6 q\").expect(\"restore steady \
      bar\") < visible.find(\"\\x1b[?25h\").expect(\"show restored \
      cursor\") );";
      Setup "let cursor_commands = \
      regex_lite::Regex::new(r\"\\x1b\\[\\?25[hl]|\\x1b\\[[0-9] \
      q|\\x1b\\[[0-9]+;[0-9]+H\") .expect(\"cursor command regex\");";
      Setup "let phases = [ (\"panic hook\", hook), (\"hidden repaint\", \
      hidden), (\"visible frame\", visible), ] .map(|(name, bytes)| { let \
      commands = cursor_commands .find_iter(bytes) .map(|m| \
      m.as_str().escape_debug().to_string()) .collect::<Vec<_>>(); \
      format!(\"{name}: {}\", commands.join(\"\")) });";
      Snapshot "insta::assert_snapshot!(\"caught_panic_cursor_commands\", \
      phases.join(\"\\n\"));" ]

(* src/tui_panic_tests.rs:141 *)
let caught_panic_pty_child () =
  scenario
    [ Act "if \
      std::env::var_os(\"CODEX_TUI_CAUGHT_PANIC_PTY_CHILD\").is_none() { \
      return; }";
      Act "super::set_modes().expect(\"set terminal modes\");";
      Act "super::set_panic_hook();";
      Setup "let mut tui = \
      super::test_support::make_test_tui().expect(\"create TUI\");";
      Act "tui.terminal.set_viewport_area(Rect::new( /*x*/ 0, /*y*/ 0, \
      /*width*/ 12, /*height*/ 2, ));";
      Act "draw(&mut tui, \"before panic\", Some((4, 1))).expect(\"draw \
      initial visible cursor\");";
      Act "draw(&mut tui, \"before panic\", /*cursor*/ None).expect(\"hide \
      initial cursor\");";
      Act "mark(BEFORE_PANIC).expect(\"mark before panic\");";
      Check "assert!(std::panic::catch_unwind(|| panic!(\"simulate caught \
      startup panic\")).is_err());";
      Act "mark(BEFORE_RECOVERY).expect(\"mark before recovery\");";
      Act "tui.recover_after_caught_panic() .expect(\"recover TUI after \
      panic\");";
      Act "draw(&mut tui, \"after panic\", /*cursor*/ None).expect(\"draw \
      recovered hidden cursor\");";
      Act "mark(BEFORE_VISIBLE_FRAME).expect(\"mark before visible \
      frame\");";
      Act "draw(&mut tui, \"after panic\", Some((4, 1))).expect(\"draw \
      recovered visible cursor\");";
      Act "mark(AFTER_VISIBLE_FRAME).expect(\"mark after visible frame\");";
      Check "assert!(super::terminal_input_is_readable().expect(\"caught \
      panic preserves pending input\"));";
      Setup "let events = tui.event_broker.clone();";
      Setup "let unwind = \
      std::panic::catch_unwind(std::panic::AssertUnwindSafe(move || { let \
      _guard = crate::TerminalRestoreGuard { active: true, events: \
      Some(events), }; panic!(\"unwind the terminal owner\"); }));";
      Check "assert!(unwind.is_err());";
      Check "assert!(!super::terminal_input_is_readable().expect(\"check \
      shell input after unwind\"));" ]

(* ---- src/tui_startup_tests.rs ---- *)

(* src/tui_startup_tests.rs:18 *)
let startup_input_child_test = "tui::startup_tests::startup_typeahead_pty_child"

(* src/tui_startup_tests.rs:19 *)
let paste_boundary = "\x1b[201~\x1b[12;3R"

(* src/tui_startup_tests.rs:20 *)
let unread_action = "1\r"

(* src/tui_startup_tests.rs:23 *)
let startup_preserves_typeahead_and_discards_buffered_action_key_after_first_draw () =
  scenario
    [ Setup "let mut master = -1;";
      Setup "let mut slave = -1;";
      Setup "let mut size = libc::winsize { ws_row: 24, ws_col: 80, \
      ws_xpixel: 0, ws_ypixel: 0, };";
      Act "// Safety: `openpty` initializes the two file descriptors and \
      reads the supplied size. assert_eq!( unsafe { libc::openpty( &mut \
      master, &mut slave, std::ptr::null_mut(), std::ptr::null_mut(), \
      std::ptr::addr_of_mut!(size), ) }, 0, \"failed to create a test pty: \
      {}\", std::io::Error::last_os_error() );";
      Act "// Safety: `openpty` returned owned descriptors on success. let \
      mut master = unsafe { File::from_raw_fd(master) };";
      Act "// Safety: `openpty` returned owned descriptors on success. let \
      slave = unsafe { File::from_raw_fd(slave) };";
      Act "// Queue canonical-mode typeahead before raw mode. Reinserting \
      the old startup `tcflush` // drops this input before the bounded \
      probe can preserve it. master .write_all(b\"helo\\x7Flo\\x04\") \
      .expect(\"queue typeahead\");";
      Setup "let signals = tempfile::tempdir().expect(\"create pty \
      synchronization directory\");";
      Setup "let draft_ready = signals.path().join(\"draft-ready\");";
      Setup "let draft_queued = signals.path().join(\"draft-queued\");";
      Setup "let handoff_ready = signals.path().join(\"handoff-ready\");";
      Setup "let handoff_queued = signals.path().join(\"handoff-queued\");";
      Setup "let action_ready = signals.path().join(\"action-ready\");";
      Setup "let action_queued = signals.path().join(\"action-queued\");";
      Setup "let fresh_ready = signals.path().join(\"fresh-ready\");";
      Setup "let fresh_queued = signals.path().join(\"fresh-queued\");";
      Setup "let boundary_ready = signals.path().join(\"boundary-ready\");";
      Setup "let boundary_consumed = \
      signals.path().join(\"boundary-consumed\");";
      Setup "let control_ready = signals.path().join(\"control-ready\");";
      Setup "let control_queued = signals.path().join(\"control-queued\");";
      Setup "let mut child = \
      Command::new(std::env::current_exe().expect(\"current test \
      binary\")) .arg(\"--exact\") .arg(STARTUP_INPUT_CHILD_TEST) \
      .arg(\"--ignored\") .arg(\"--nocapture\") \
      .env(\"CODEX_TUI_STARTUP_INPUT_PTY_DIR\", signals.path()) \
      .stdin(Stdio::from(slave.try_clone().expect(\"clone pty slave\"))) \
      .stdout(Stdio::from(slave))...";
      Setup "let mut output = master.try_clone().expect(\"clone pty output \
      reader\");";
      Setup "let output_reader = std::thread::spawn(move || { ... } );";
      Setup "let result = (|| -> Result<(), String> { \
      wait_for_file(&draft_ready)?; // Warp emits Cmd+Left, Cmd+Right, and \
      Cmd+Backspace using these Kitty protocol // sequences: CSI 1;9D, CSI \
      1;9C, and CSI 127;9u. master \
      .write_all(b\"abc\\r\\x1b[DZ\\x1b[C\\x1b[127;9umiddle\\x1b[1;9DL\\x1b[1;9CR\") \
      .map_err(|err| format!(\"failed to queu...";
      Act "if result.is_err() { let _ = child.kill(); }";
      Setup "let status = child.wait().expect(\"wait for startup input pty \
      child\");";
      Setup "let output = output_reader.join().expect(\"join pty output \
      reader\");";
      Setup "let mut stderr = String::new();";
      Act "child .stderr .take() .expect(\"child stderr\") \
      .read_to_string(&mut stderr) .expect(\"read child stderr\");";
      Check "assert!( result.is_ok() && status.success(), \"startup input \
      pty child failed: {}\\n{stderr}\\n{}\", result .err() \
      .unwrap_or_else(|| \"child exited unsuccessfully\".to_string()), \
      String::from_utf8_lossy(&output) );" ]

(* src/tui_startup_tests.rs:199 *)
let startup_typeahead_pty_child () =
  scenario
    [ Setup "let Some(signals) = \
      std::env::var_os(\"CODEX_TUI_STARTUP_INPUT_PTY_DIR\") else { return; \
      };";
      Setup "let signals = PathBuf::from(signals);";
      Setup "let initialized_terminal = \
      crate::tui::init().expect(\"initialize startup terminal\");";
      Setup "let terminal_restore_guard = \
      crate::TerminalRestoreGuard::new();";
      Setup "let mut startup_draft = \
      crate::startup_draft::StartupDraft::new( initialized_terminal, \
      terminal_restore_guard, \
      crate::startup_draft::StartupDraftInitialScreen::Composer, \
      crate::startup_draft::StartupDraftSessionAction::New, \
      crate::startup_draft::StartupScreen { ... } , ) .expect(\"initialize \
      the real startup composer\");";
      Setup "let mut typeahead = Vec::new();";
      Act "for _ in 0..5 { ... }";
      Check "assert_eq!( typeahead, vec![ KeyCode::Char('h'), \
      KeyCode::Char('e'), KeyCode::Char('l'), KeyCode::Char('l'), \
      KeyCode::Char('o'), ] );";
      Act "if crossterm::event::poll(Duration::ZERO).expect(\"poll the \
      canonical-mode EOF\") { // Canonical EOF does not have the same \
      decoded representation on every Unix platform. \
      crossterm::event::read().expect(\"read the canonical-mode EOF\"); }";
      Act "crossterm::event::buffer_input(b\"\\x1b\").expect(\"buffer an \
      incomplete escape sequence\");";
      Act "crossterm::event::buffer_input(b\"[A\").expect(\"complete the \
      buffered escape sequence\");";
      Check "assert!(crossterm::event::poll(Duration::from_secs(/*secs*/ \
      1)).expect(\"poll split arrow\"));";
      Check "assert!(matches!( crossterm::event::read().expect(\"read \
      split arrow\"), Event::Key(key) if key.code == KeyCode::Up ));";
      Act "std::fs::write(signals.join(\"draft-ready\"), \
      []).expect(\"signal editable startup composer\");";
      Setup "let draft_queued = signals.join(\"draft-queued\");";
      Setup "let startup_result = startup_draft .run_until(async { ... } ) \
      .await .expect(\"edit the real composer while startup work is \
      pending\");";
      Check "assert_eq!(startup_result, \"startup completed\");";
      Setup "let (mut tui, mut terminal_restore_guard, mut startup_draft) \
      = startup_draft.into_parts();";
      Act "std::fs::write(signals.join(\"handoff-ready\"), \
      []).expect(\"signal startup terminal handoff\");";
      Setup "let handoff_queued = signals.join(\"handoff-queued\");";
      Act "startup_draft .run_until(&mut tui, async { while \
      !handoff_queued.exists() { \
      tokio::time::sleep(Duration::from_millis(/*millis*/ 10)).await; } \
      tokio::time::sleep(Duration::from_millis(/*millis*/ 100)).await; }) \
      .await .expect(\"keep the real composer editable after terminal \
      ownership transfers\");";
      Act "startup_draft .flush_pending_events(&mut tui) .await \
      .expect(\"flush real startup terminal input\");";
      Act "tui.pause_events();";
      Setup "let draft = startup_draft.into_draft();";
      Check "assert_eq!( draft.text, \"LmiddleR!\", \"startup Enter must \
      not submit the draft\");";
      Check "assert_eq!(draft.cursor, 8, \"startup cursor edits must \
      survive handoff\");";
      Check "assert!(draft.local_images.is_empty());";
      Act "tui.draw(u16::MAX, |_| {}).expect(\"draw actionable screen\");";
      Act "// This fixture does not answer the startup color queries. \
      Complete them before // checking ordinary Escape timing, then arm a \
      separate short budget below. \
      crossterm::event::buffer_input(b\"\\x1b]10;unsupported\\x07\\x1b]11;unsupported\\x07\") \
      .expect(\"complete the initial startup color replies\");";
      Act "crossterm::event::buffer_input(b\"\\x1b\").expect(\"buffer a \
      standalone escape\");";
      Setup "let escape_started_at = Instant::now();";
      Check "assert!( \
      crossterm::event::poll(Duration::from_millis(/*millis*/ 250)) \
      .expect(\"poll the standalone escape\") );";
      Check "assert!(matches!( crossterm::event::read().expect(\"read the \
      standalone escape\"), Event::Key(key) if key.code == KeyCode::Esc \
      ));";
      Check "assert!(escape_started_at.elapsed() < \
      Duration::from_millis(/*millis*/ 250));";
      Act "// A missing startup color can extend Escape beyond the normal \
      20 ms. Transition // retries must let its deadline expire without \
      quarantining it until another key. \
      crossterm::event::buffer_input_with_pending_color_replies( \
      b\"\\x1b\", crossterm::event::PendingColorReplies { foreground: \
      false, background: true, }, Durat...";
      Check "assert!( tui.discard_pending_input_after_thread_transition() \
      .is_pending() );";
      Setup "let transition_deadline = Instant::now() + \
      Duration::from_secs(/*secs*/ 1);";
      Act "while tui .discard_pending_input_after_thread_transition() \
      .is_pending() { assert!( Instant::now() < transition_deadline, \
      \"startup Escape stranded the input transition\"); }";
      Act "crossterm::event::buffer_input(b\"q\").expect(\"buffer fresh \
      input after grace expiry\");";
      Check "assert!( \
      crossterm::event::poll(Duration::from_millis(/*millis*/ 100)) \
      .expect(\"fresh key after transition\") );";
      Check "assert!( matches!(crossterm::event::read().expect(\"read \
      fresh transition key\"), Event::Key(key) if key.code == \
      KeyCode::Char('q')) );";
      Act "// Focus changes buffered alongside typeahead must still reach \
      the app in order. \
      crossterm::event::buffer_input(b\"\\x1b[O\\r\\x1b[I\\x1b\") \
      .expect(\"buffer focus changes, Enter and Escape\");";
      Check "assert!( tui.discard_pending_input_after_thread_transition() \
      .is_ready() );";
      Act "crossterm::event::buffer_input(b\"x\").expect(\"buffer fresh \
      input\");";
      Setup "let mut events = tui .event_stream() .filter(|event| \
      !matches!(event, TuiEvent::Draw | TuiEvent::Resize(_)));";
      Check "assert!(matches!(events.next().await, \
      Some(TuiEvent::FocusLost)));";
      Check "assert!(!tui.is_terminal_focused());";
      Check "assert!(matches!(events.next().await, \
      Some(TuiEvent::FocusGained)));";
      Check "assert!(tui.is_terminal_focused());";
      Check "assert!( matches!(events.next().await, \
      Some(TuiEvent::Key(key)) if key.code == KeyCode::Char('x')) );";
      Act "// Hold the boundary open past the drain deadline. An Enter \
      behind the delayed // paste terminator still belongs to the old \
      screen, but the next edit is fresh. \
      crossterm::event::buffer_input(b\"\\x1b[200~unfinished\").expect(\"begin \
      a paste\");";
      Check "assert!( tui.discard_pending_input_after_thread_transition() \
      .is_pending() );";
      Act "// The final draw must sample geometry even if a resize was \
      consumed during a retry. let old_size = tui \
      .screen_size_for_event(&TuiEvent::Resume) .expect(\"sample initial \
      size\");";
      Setup "let resized = libc::winsize { ws_row: old_size.height, \
      ws_col: old_size.width + 1, ws_xpixel: 0, ws_ypixel: 0, };";
      Act "// Safety: stdin is the child PTY and resized is valid for this \
      ioctl. assert_eq!( unsafe { libc::ioctl(libc::STDIN_FILENO, \
      libc::TIOCSWINSZ, &resized) }, 0 );";
      Act "crossterm::event::buffer_input(b\"\\x1b[201~\\r\\x1b[O\").expect(\"finish \
      paste and queue Enter\");";
      Check "assert!( tui.discard_pending_input_after_thread_transition() \
      .is_ready() );";
      Check "assert_eq!( tui.screen_size_for_event(&TuiEvent::Draw) \
      .expect(\"size after drain\") .width, resized.ws_col );";
      Check "assert!(matches!(events.next().await, \
      Some(TuiEvent::FocusLost)));";
      Act "crossterm::event::buffer_input(b\"z\").expect(\"buffer fresh \
      post-timeout input\");";
      Check "assert!( matches!(events.next().await, \
      Some(TuiEvent::Key(key)) if key.code == KeyCode::Char('z')) );";
      Act "tui.pause_events();";
      Act "for suffix in [\"y\", \"1\"] { ... }";
      Act "crossterm::event::buffer_input(b\"y\\x1b[200~unfinished\") \
      .expect(\"buffer action key and incomplete bracketed paste before \
      the security screen\");";
      Act "std::fs::write(signals.join(\"action-ready\"), \
      []).expect(\"signal actionable screen\");";
      Act "wait_for_file(&signals.join(\"action-queued\")).expect(\"wait \
      for the buffered action key\");";
      Act "tui.discard_pending_input_before_interactive_screen() \
      .expect(\"discard buffered action key\");";
      Check "assert!( \
      !crossterm::event::poll(Duration::from_millis(/*millis*/ 50)) \
      .expect(\"poll discarded action key\"), \"buffered action key was \
      delivered after the first draw\");";
      Act "std::fs::write(signals.join(\"fresh-ready\"), \
      []).expect(\"signal fresh input readiness\");";
      Act "wait_for_file(&signals.join(\"fresh-queued\")).expect(\"wait \
      for the fresh input\");";
      Check "assert!(crossterm::event::poll(Duration::from_secs(/*secs*/ \
      1)).expect(\"poll fresh key\"));";
      Check "assert!(matches!( crossterm::event::read().expect(\"read \
      fresh key\"), Event::Key(key) if key.code == KeyCode::Char('n') ));";
      Act "crossterm::event::buffer_input(b\"\\x1b[200~unfinished\") \
      .expect(\"buffer bracketed paste before an unread action \
      boundary\");";
      Check "assert_eq!( \
      crossterm::event::discard_buffered_input().expect(\"quarantine \
      unfinished paste\"), \
      crossterm::event::InputDiscardStatus::BracketedPasteInProgress );";
      Act "std::fs::write(signals.join(\"boundary-ready\"), \
      []).expect(\"signal paste-boundary readiness\");";
      Act "wait_for_unread_input(PASTE_BOUNDARY);";
      Act "// Allow both Unix readers to consume the queued boundary \
      before the next action. assert!( \
      !crossterm::event::poll(Duration::from_millis(/*millis*/ 50)) \
      .expect(\"poll a completed paste with unread input\") );";
      Check "assert_eq!( \
      crossterm::event::discard_buffered_input().expect(\"discard \
      completed paste boundary\"), \
      crossterm::event::InputDiscardStatus::Complete );";
      Act "std::fs::write(signals.join(\"boundary-consumed\"), \
      []).expect(\"signal completed paste boundary\");";
      Act "wait_for_unread_input(UNREAD_ACTION);";
      Act "tui.discard_pending_input_before_interactive_screen() \
      .expect(\"discard actionable unread input after the paste \
      boundary\");";
      Check "assert!( \
      !crossterm::event::poll(Duration::from_millis(/*millis*/ 50)) \
      .expect(\"poll discarded unread action\"), \"actionable input queued \
      after the paste boundary survived the security drain\");";
      Act "crossterm::event::buffer_input(b\"\\x1b]10;unfinished\") \
      .expect(\"buffer an unfinished control sequence before the security \
      screen\");";
      Check "assert_eq!( \
      crossterm::event::discard_buffered_input().expect(\"quarantine \
      unfinished control sequence\"), \
      crossterm::event::InputDiscardStatus::ControlSequenceInProgress );";
      Act "std::fs::write(signals.join(\"control-ready\"), \
      []).expect(\"signal control-sequence readiness\");";
      Act "wait_for_file(&signals.join(\"control-queued\")).expect(\"wait \
      for the control sequence\");";
      Act "tui.discard_pending_input_before_interactive_screen() \
      .expect(\"discard delayed control-sequence payload\");";
      Check "assert!( \
      !crossterm::event::poll(Duration::from_millis(/*millis*/ 50)) \
      .expect(\"poll discarded control-sequence payload\"), \
      \"control-sequence payload survived the security drain\");";
      Act "crossterm::event::buffer_input(b\"\\x1b\") .expect(\"buffer an \
      ambiguous escape before the security screen\");";
      Setup "let err = tui \
      .discard_pending_input_before_interactive_screen() .expect_err(\"an \
      unresolved escape at a protected boundary must fail closed\");";
      Check "assert_eq!(err.kind(), std::io::ErrorKind::TimedOut);";
      Act "terminal_restore_guard .restore() .expect(\"restore terminal \
      after startup draft handoff\");" ]

(* src/tui_startup_tests.rs:499 *)
let wait_for_unread_input () =
  scenario
    [ Setup "let started_at = Instant::now();";
      Act "loop { let mut pending: libc::c_int = 0; // Safety: stdin is \
      the child PTY and FIONREAD writes a single int. assert_eq!( unsafe { \
      libc::ioctl(libc::STDIN_FILENO, libc::FIONREAD, &mut pending) }, 0, \
      \"query unread PTY input: {}\", std::io::Error::last_os_error() ); \
      if usize::try_from(pending).is_ok_and(|count| count >=..." ]

(* src/tui_startup_tests.rs:521 *)
let wait_for_file () =
  scenario
    [ Setup "let started_at = Instant::now();";
      Act "while !path.exists() { if started_at.elapsed() >= \
      Duration::from_secs(/*secs*/ 5) { return Err(format!(\"timed out \
      waiting for {}\", path.display())); } \
      std::thread::sleep(Duration::from_millis(/*millis*/ 10)); }";
      Act "Ok(())" ]

let all_scenarios =
  [ preview_caps_wrapped_output_and_counts_hidden_logical_lines ();
    preview_preserves_short_output_and_blank_lines ();
    preview_preserves_hyperlinks_and_original_logical_source ();
    preview_counts_newline_dense_output ();
    preview_caps_combining_text_across_styled_spans ();
    command_preview_matches_streamed_and_completed_output ();
    command_preview_links_every_fragment_of_a_bare_url ();
    bounded_preview_does_not_invent_a_destination_for_a_partial_url ();
    random_tooltip_returns_some_tip_when_available ();
    random_tooltip_is_reproducible_with_seed ();
    desktop_app_tips_render_at_narrow_width ();
    desktop_app_tooltip_uses_supported_platform_launcher ();
    linux_desktop_app_tooltip_requires_graphical_native_session ();
    plans_use_platform_app_tip ();
    announcement_tip_toml_picks_last_matching ();
    announcement_tip_toml_picks_no_match ();
    announcement_tip_toml_bad_deserialization ();
    announcement_tip_toml_parse_comments ();
    announcement_tip_toml_matches_target_plan_type ();
    announcement_tip_toml_rejects_unknown_target_plan_type ();
    announcement_tip_toml_matches_target_os ();
    announcement_tip_toml_rejects_unknown_target_os ();
    padding_keeps_fitted_pixels_at_their_original_scale ();
    sixel_output_fits_wide_images_within_the_original_encoding_budget ();
    set_due_for_test ();
    unfocused_notification_condition_is_suppressed_when_focused ();
    always_notification_condition_emits_when_focused ();
    windows_console_input_modes_preserve_original_vt_input_state ();
    unfocused_notification_condition_emits_when_unfocused ();
    first_viewport_change_clears_from_new_viewport_when_old_viewport_is_empty ();
    inserting_history_lines_schedules_a_draw ();
    pending_history_lines_for_test ();
    caught_panic_rehides_cursor_before_repainting_and_restores_its_shape ();
    caught_panic_pty_child ();
    startup_preserves_typeahead_and_discards_buffered_action_key_after_first_draw ();
    startup_typeahead_pty_child ();
    wait_for_unread_input ();
    wait_for_file () ]

(* ---- executable semantic pins ---- *)
(* tui panic/startup child markers and paste boundary. *)
let tui_startup_pin =
  startup_input_child_test
  = "tui::startup_tests::startup_typeahead_pty_child"
  && paste_boundary = "\x1b[201~\x1b[12;3R"
  && unread_action = "1\r"
