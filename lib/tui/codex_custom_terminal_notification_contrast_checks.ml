(* Custom terminal cursor/shading, notifications, reactive edits, sidebar file and style contrast checks: body transcription. Upstream:
   src/custom_terminal/tests/cursor_tests.rs (8),
   src/custom_terminal/tests/shading_tests.rs (5),
   src/notifications/mod.rs (4),
   src/notifications/osc.rs (5),
   src/reactive/edits_tests.rs (2),
   src/sidebar_file/linux_tests.rs (3),
   src/sidebar_file/macos_tests.rs (3),
   src/sidebar_file/windows_tests.rs (4),
   src/style/contrast_tests.rs (7) at 52baeae
   (41 declarations), as ordered setup/act/check/snapshot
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

(* ---- src/custom_terminal/tests/cursor_tests.rs ---- *)

(* src/custom_terminal/tests/cursor_tests.rs:8 *)
let message_text_survives_a_double_width_bullet () =
  scenario
    [ Setup "let size = Size::new(/*width*/ 8, /*height*/ 3);";
      Setup "let mut terminal = Terminal::with_options(CaptureBackend::new(size\
      .width, size.height)).unwrap();";
      Act "terminal.set_viewport_area(size.into());";
      Act "terminal .draw(|frame| Paragraph::new(\"\\n\\n \
      兩份\").render(size.into(), frame.buffer_mut())) .unwrap();";
      Act "terminal .draw(|frame| { let lines = [\"我會\", \"3月\", \
      \"兩份\"].map(|text| Line::from(vec![\"• \".dim(), text.into()]));  \
      Paragraph::new(Vec::from(lines)).render(size.into(),  \
      frame.buffer_mut()); }) .unwrap();";
      Setup "let output = terminal.backend().output();";
      Setup "let screens = [&output, &output.replace('•', \"🔵\")].map(|text| { \
      let mut parser = vt100::Parser::new(size.height, size.width,  \
      /*scrollback_len*/ 0); parser.process(text.as_bytes());  \
      parser.screen().contents() });";
      Snapshot "assert_snapshot!(screens.join(\"\\n\"), @r\" • 我會 • 3月 • 兩份 🔵我會 \
      🔵3月 🔵兩份 \");" ]

(* src/custom_terminal/tests/cursor_tests.rs:44 *)
let emoji_redraw_keeps_sidebar_titles_and_resize_guides_in_their_columns () =
  scenario
    [ Setup "let size = Size::new(/*width*/ 16, /*height*/ 1);";
      Setup "let mut terminal = Terminal::with_options(VT100Backend::new(size.w\
      idth, size.height)).unwrap();";
      Act "terminal.set_viewport_area(size.into());";
      Setup "let [cloud_first, coffee_first] = [\"☁️☕️ Task…\", \"☕️☁️ \
      Task…\"];";
      Setup "let mut screens = Vec::new();";
      Act "for (title, divider) in [ (\"Research\", 11), (cloud_first, 11), \
      (\"\", 11), (coffee_first, 1), (coffee_first, 3), (cloud_first,  \
      3), (coffee_first, 11), ] { ... }";
      Snapshot "assert_snapshot!(screens.join(\"\\n\"), @r\" Research │ ☁️ ☕️ \
      Task… │ │ │☁️ Task… ☕️☁️│ Task… ☁️ │ Task… ☕️☁️ Task… │ \");" ]

(* src/custom_terminal/tests/cursor_tests.rs:82 *)
let terminal_draw_keeps_intermediate_cursor_positions_hidden () =
  scenario
    [ Setup "let mut terminal = Terminal::with_options(CaptureBackend::new(/*wi\
      dth*/ 12, /*height*/ 2)).expect(\"terminal\");";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 12, /*height*/ \
      2, );";
      Setup "let cursor = (1, 4);";
      Act "terminal.set_viewport_area(area);";
      Setup "let mut parser = vt100::Parser::new(/*rows*/ 2, /*cols*/ 12, \
      /*scrollback_len*/ 0);";
      Act "for (index, (marker, show_cursor)) in [ (\"x\", true), (\"y\", \
      true), (\"y\", true), (\"\", false), (\"z\", true), ] .into_iter()  \
      .enumerate() { ... }" ]

(* src/custom_terminal/tests/cursor_tests.rs:136 *)
let terminal_draw_repaints_the_cursor_anchor_only_when_its_style_needs_restoring () =
  scenario
    [ Setup "let mut terminal = Terminal::with_options(CaptureBackend::new(/*wi\
      dth*/ 12, /*height*/ 2)).expect(\"terminal\");";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 12, /*height*/ \
      2, );";
      Act "terminal.set_viewport_area(area);";
      Setup "let render = |terminal: &mut Terminal<CaptureBackend>, marker| { \
      terminal.backend_mut().output.clear(); terminal .draw(|frame| {  \
      let buffer = frame.buffer_mut(); buffer.set_string(0, 0,  \
      \"transcript\", Style::default()); buffer.set_string(...";
      Setup "let first = render(&mut terminal, \"x\");";
      Check "assert!(first.contains(\"\\x1b[1;1H\"));";
      Setup "let next = render(&mut terminal, \"y\");";
      Check "assert!(next.contains(\"\\x1b[2;11H\"));";
      Check "assert!(!next.contains(\"\\x1b[1;1H\"));";
      Act "terminal.invalidate_cursor_state();";
      Setup "let restored = render(&mut terminal, \"y\");";
      Check "assert!(restored.contains(\"\\x1b[1;1H\"));";
      Setup "let unchanged = render(&mut terminal, \"y\");";
      Check "assert!(!unchanged.contains(\"\\x1b[1;1H\"));" ]

(* src/custom_terminal/tests/cursor_tests.rs:171 *)
let terminal_draw_repairs_styled_anchor_on_cursor_only_frames () =
  scenario
    [ Setup "let mut terminal = Terminal::with_options(CaptureBackend::new(/*wi\
      dth*/ 12, /*height*/ 2)).expect(\"terminal\");";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 1, /*width*/ 12, /*height*/ \
      1, );";
      Act "terminal.set_viewport_area(area);";
      Act "terminal .set_cursor_style(SetCursorStyle::SteadyBar) .unwrap();";
      Setup "let mut frames = Vec::new();";
      Setup "let mut parser = vt100::Parser::new(/*rows*/ 2, /*cols*/ 12, \
      /*scrollback_len*/ 0);";
      Act "for (x, style) in [ (1, SetCursorStyle::DefaultUserShape), (4, \
      SetCursorStyle::DefaultUserShape), (3, SetCursorStyle::SteadyBar),  \
      (1, SetCursorStyle::SteadyBlock), ] { ... }";
      Snapshot "assert_snapshot!(\"cursor_style_styled_frames\", \
      frames.join(\"\\n\"));" ]

(* src/custom_terminal/tests/cursor_tests.rs:219 *)
let terminal_draw_repairs_owned_wide_hyperlink_after_skipped_glyphs () =
  scenario
    [ Setup "let mut terminal = Terminal::with_options(CaptureBackend::new(/*wi\
      dth*/ 8, /*height*/ 1)).expect(\"terminal\");";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 8, /*height*/ 1, \
      );";
      Act "terminal.set_viewport_area(area);";
      Act "terminal .set_cursor_style(SetCursorStyle::SteadyBar) .unwrap();";
      Setup "let mut frames = Vec::new();";
      Act "for _ in 0..2 { ... }";
      Snapshot "assert_snapshot!(\"cursor_style_owned_wide_frames\", \
      frames.join(\"\\n\"));" ]

(* src/custom_terminal/tests/cursor_tests.rs:250 *)
let terminal_draw_repairs_single_column_without_scrolling () =
  scenario
    [ Setup "let mut terminal = Terminal::with_options(CaptureBackend::new(/*wi\
      dth*/ 1, /*height*/ 1)).expect(\"terminal\");";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 1, /*height*/ 1, \
      );";
      Act "terminal.set_viewport_area(area);";
      Act "terminal .set_cursor_style(SetCursorStyle::SteadyBar) .unwrap();";
      Setup "let mut frames = Vec::new();";
      Setup "let mut parser = vt100::Parser::new(/*rows*/ 1, /*cols*/ 1, \
      /*scrollback_len*/ 1);";
      Act "for _ in 0..3 { ... }";
      Act "parser.screen_mut().set_scrollback(/*rows*/ 1);";
      Check "assert_eq!(parser.screen().scrollback(), 0);";
      Snapshot "assert_snapshot!(\"cursor_style_single_column_frames\", \
      frames.join(\"\\n\"));" ]

(* src/custom_terminal/tests/cursor_tests.rs:284 *)
let terminal_draw_omits_cursor_style_without_an_owned_glyph () =
  scenario
    [ Setup "let mut terminal = Terminal::with_options(CaptureBackend::new(/*wi\
      dth*/ 2, /*height*/ 1)).expect(\"terminal\");";
      Act "for width in [0, 2] { ... }";
      Act "terminal.set_viewport_area(Rect::default());";
      Act "terminal.backend_mut().output.clear();";
      Act "terminal.draw(|_| {}).expect(\"hide cursor\");";
      Check "assert_eq!( terminal.backend().output(), \
      \"\\x1b[39m\\x1b[49m\\x1b[0m\\x1b[?25l\" );" ]

(* ---- src/custom_terminal/tests/shading_tests.rs ---- *)

(* src/custom_terminal/tests/shading_tests.rs:9 *)
let shaded_spaces_survive_narrowing_a_shaded_row () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, /*height*/ \
      1, );";
      Setup "let mut terminal = Terminal::with_options(VT100Backend::new(area.w\
      idth, area.height)).unwrap();";
      Act "terminal.set_viewport_area(area);";
      Act "for (width, text) in [(area.width, \"\"), (28, \"Show the two demo \
      files.\")] { ... }";
      Setup "let screen = terminal.backend().vt100().screen();";
      Setup "let shaded = (0..area.width) .map(|x| screen.cell(/*row*/ 0, \
      x).unwrap()) .filter(|cell| cell.bgcolor() ==  \
      vt100::Color::Idx(238)) .map(vt100::Cell::contents)  \
      .collect::<String>();";
      Snapshot "assert_snapshot!(format!(\"[{shaded}]\"), @\"[Show the two demo \
      files. ]\");" ]

(* src/custom_terminal/tests/shading_tests.rs:38 *)
let scrolling_a_shaded_heading_over_a_wide_glyph_repaints_the_exposed_space () =
  scenario
    [ Setup "let bg = indexed_color(/*index*/ 238);";
      Act "for width in [14, 40] { ... }" ]

(* src/custom_terminal/tests/shading_tests.rs:64 *)
let wide_overlap_repaints_each_exposed_styled_space () =
  scenario
    [ Setup "let shaded = Style::default().bg(indexed_color(/*index*/ 238));";
      Setup "let reversed = Style::default().bold().reversed();";
      Act "for (old, new, style, exposed) in [ (\" 界ﾞ\", \"文\", shaded, \
      2..4), (\" 界\", \"文ﾞ\", shaded, 3..4), (\" 界\", \"文\", reversed,  \
      2..3), ] { ... }" ]

(* src/custom_terminal/tests/shading_tests.rs:88 *)
let wide_overlap_does_not_repaint_inside_the_next_glyph () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 4, /*height*/ 1, \
      );";
      Setup "let style = Style::default().reversed();";
      Setup "let old = styled_row(area, \" 界ﾞ\", style);";
      Setup "let new = styled_row(area, \"文中\", style);";
      Check "assert!( !diff_buffers(&old, &new) .iter() .any(|cmd| \
      matches!(cmd, DrawCommand::Put { x: 3, .. })) );" ]

(* src/custom_terminal/tests/shading_tests.rs:102 *)
let styled_row () =
  scenario
    [ Setup "let mut buf = Buffer::empty(area);";
      Act "Paragraph::new(text).style(style).render(area, &mut buf);";
      Act "buf" ]

(* ---- src/notifications/mod.rs ---- *)

(* src/notifications/mod.rs:65 *)
let test_terminal () =
  scenario
    [ Act "TerminalInfo { backend: None, name, term_program: None, version: \
      None, term: None, multiplexer: None, }" ]

(* src/notifications/mod.rs:77 *)
let selects_explicit_notification_method () =
  scenario
    [ Act "for method in [ NotificationMethod::Osc9, \
      NotificationMethod::Osc777, NotificationMethod::Bel, ] { ... }" ]

(* src/notifications/mod.rs:88 *)
let supports_osc9_for_supported_terminals () =
  scenario
    [ Act "for (name, limit) in [ (TerminalName::Ghostty, 255), \
      (TerminalName::Iterm2, usize::MAX), (TerminalName::Kitty,  \
      usize::MAX), (TerminalName::WarpTerminal, usize::MAX),  \
      (TerminalName::WezTerm, usize::MAX), ] { ... }" ]

(* src/notifications/mod.rs:102 *)
let supports_osc9_for_unsupported_terminals () =
  scenario
    [ Act "for name in [ TerminalName::AppleTerminal, \
      TerminalName::Alacritty, TerminalName::Dumb,  \
      TerminalName::GnomeTerminal, TerminalName::Konsole,  \
      TerminalName::Unknown, TerminalName::VsCode, TerminalName::Vte,  \
      TerminalName::WindowsTerminal, ]..." ]

(* ---- src/notifications/osc.rs ---- *)

(* src/notifications/osc.rs:103 *)
let post_notification_writes_plain_osc9_sequence () =
  scenario
    [ Setup "let message = \"a\".repeat(2048);";
      Setup "let mut ansi = String::new();";
      Setup "let command = PostNotification { protocol: OscProtocol::Osc9, \
      message: &message, max_body_bytes: usize::MAX, dcs_passthrough:  \
      false, };";
      Act "command .write_ansi(&mut ansi) .expect(\"OSC 9 command should \
      format\");";
      Check "assert_eq!(ansi, format!(\"\\u{1b}]9;{message}\\u{7}\"));" ]

(* src/notifications/osc.rs:121 *)
let long_approval_in_ghostty_fits_the_notification_body () =
  scenario
    [ Setup "let prefix = format!(\"Approval requested: {}\", \
      \"a\".repeat(231));";
      Setup "let message = format!(\"{prefix}🦀{}\", \"b\".repeat(2048));";
      Act "for (protocol, expected) in [ (OscProtocol::Osc9, \
      format!(\"\\x1b]9; { ... }" ]

(* src/notifications/osc.rs:146 *)
let post_notification_writes_tmux_dcs_wrapped_osc9_sequence () =
  scenario
    [ Setup "let mut ansi = String::new();";
      Setup "let command = PostNotification { protocol: OscProtocol::Osc9, \
      message: \"done\", max_body_bytes: usize::MAX, dcs_passthrough:  \
      true, };";
      Act "command .write_ansi(&mut ansi) .expect(\"OSC 9 command should \
      format\");";
      Check "assert_eq!(ansi, \"\\u{1b}Ptmux;\\u{1b}\\u{1b}]9;done\\u{7}\\u{1b}\
      \\\\\");" ]

(* src/notifications/osc.rs:163 *)
let post_notification_keeps_control_characters_out_of_osc9_body () =
  scenario
    [ Setup "let mut ansi = String::new();";
      Setup "let command = PostNotification { protocol: OscProtocol::Osc9, \
      message: \"before\\x07\\x1bafter\", max_body_bytes: usize::MAX,  \
      dcs_passthrough: true, };";
      Act "command .write_ansi(&mut ansi) .expect(\"OSC 9 command should \
      format\");";
      Check "assert_eq!( ansi, \"\\u{1b}Ptmux;\\u{1b}\\u{1b}]9;before \
      after\\u{7}\\u{1b}\\\\\" );" ]

(* src/notifications/osc.rs:183 *)
let osc777_sends_title_and_plain_text_body_directly_and_through_tmux () =
  scenario
    [ Setup "let mut sequences = Vec::new();";
      Act "for dcs_passthrough in [false, true] { ... }";
      Snapshot "insta::assert_debug_snapshot!(sequences, @r#\" [ \
      \"\\u{1b}]777;notify;Codex;Approval requested: cargo test； git  \
      clean -fd\\u{1b}\\\\\", \"\\u{1b}Ptmux;\\u{1b}\\u{1b}]777;notify;C \
      odex;Approval requested: cargo test； git clean  \
      -fd\\u{1b}\\u{1b}\\\\\\u{1b}..." ]

(* ---- src/reactive/edits_tests.rs ---- *)

(* src/reactive/edits_tests.rs:16 *)
let superseded_errors_stay_hidden_and_the_latest_error_restores_confirmed_state () =
  scenario
    [ Setup "let (frames, redraws) = FrameRequester::test_channel();";
      Setup "let mut edits = Edits::new(Some(\"original\"), frames, \
      /*previous*/ None);";
      Setup "let (notify, mut rx) = receipts();";
      Setup "let (release, blocked) = oneshot::channel();";
      Act "edits.set( \"first\", |_| async { blocked.await.unwrap(); \
      Err(\"superseded\".into()) }, notify.clone(), );";
      Act "edits.set(\"latest\", |_| async { Err(\"offline\".into()) }, \
      notify);";
      Act "edits.observe(Some(\"from another client\"));";
      Check "assert_eq!(edits.value(), Some(&\"latest\"));";
      Check "assert_eq!(redraws.len(), 2);";
      Act "release.send(()).unwrap();";
      Check "assert_eq!(edits.finish(rx.recv().await.unwrap()), None);";
      Check "assert_eq!(edits.value(), Some(&\"latest\"));";
      Check "assert_eq!( edits.finish(rx.recv().await.unwrap()), \
      Some(Err((\"latest\", \"offline\".into()))) );";
      Check "assert_eq!(edits.value(), Some(&\"from another client\"));";
      Check "assert_eq!(redraws.len(), 3);" ]

(* src/reactive/edits_tests.rs:46 *)
let title_rollback_respects_server_updates_and_delayed_echoes () =
  scenario
    [ Setup "let success = Some(Ok(()));";
      Setup "let failure = Some(Err(\"offline\"));";
      Act "for (second, before, after, expected) in [ (None, &[\"first\", \
      \"newer\"][..], &[][..], \"newer\"), (failure, &[\"first\",  \
      \"newer\"], &[], \"newer\"), (failure, &[\"automatic\"],  \
      &[\"first\"], \"first\"), (success, &[\"first\"], &[],  \
      \"latest\"), (success, &..." ]

(* ---- src/sidebar_file/linux_tests.rs ---- *)

(* src/sidebar_file/linux_tests.rs:9 *)
let portal_failure_requests_fallback_but_user_cancellation_does_not () =
  scenario
    [ Setup "let signal = zbus::Message::signal(\"/request\", \
      \"org.freedesktop.portal.Request\", \"Response\")?;";
      Act "for (code, expected) in [ (0u32, Ok(())), (1, Ok(())), (2, \
      Err(\"Desktop could not open file\")), ] { ... }";
      Check "assert_eq!(portal_outcome(&signal.build(&\"invalid\")?), \
      Err(UNAVAILABLE));";
      Act "Ok(())" ]

(* src/sidebar_file/linux_tests.rs:26 *)
let file_descriptor_stays_bound_to_the_observed_file () =
  scenario
    [ Setup "let dir = tempfile::tempdir()?;";
      Setup "let path = dir.path().join(\"notes #1.txt\");";
      Setup "let uri = PathUri::from_host_native_path(&path)?;";
      Act "std::fs::write(&path, \"one\")?;";
      Setup "let file = LocalFile::inspect(&uri).await.expect(\"file\");";
      Setup "let mut guard = GuardedFile::open(&path, \
      file).expect(\"descriptor\");";
      Setup "let changes = AsyncFd::new(guard.changes)?;";
      Setup "let moved = dir.path().join(\"moved\");";
      Act "std::fs::rename(&path, &moved)?;";
      Setup "let _event = tokio::time::timeout(Duration::from_secs(2), \
      changes.readable()).await??;";
      Act "std::fs::write(&path, \"two\")?;";
      Setup "let mut text = String::new();";
      Act "guard.file.read_to_string(&mut text)?;";
      Check "assert_eq!(text, \"one\");";
      Check "assert_eq!(GuardedFile::open(&path, file).err(), Some(CHANGED));";
      Setup "let alias = dir.path().join(\"alias.txt\");";
      Act "symlink(&moved, &alias)?;";
      Setup "let original = LocalFile::inspect(&PathUri::from_host_native_path(\
      moved)?) .await .expect(\"moved\");";
      Check "assert_eq!(GuardedFile::open(&alias, original).err(), \
      Some(CHANGED));";
      Act "Ok(())" ]

(* src/sidebar_file/linux_tests.rs:52 *)
let moving_a_resolved_ancestor_invalidates_the_guard_but_sibling_edits_do_not () =
  scenario
    [ Setup "let dir = tempfile::tempdir()?;";
      Setup "let output = dir.path().join(\"output\");";
      Setup "let alias = dir.path().join(\"current\");";
      Act "std::fs::create_dir_all(output.join(\"assets\"))?;";
      Act "symlink(&output, &alias)?;";
      Setup "let path = alias.join(\"assets/image #1.txt\");";
      Act "std::fs::write(&path, \"original\")?;";
      Setup "let uri = PathUri::from_host_native_path(&path)?;";
      Check "assert_eq!( events.read(&mut buf).unwrap_err().kind(), \
      std::io::ErrorKind::WouldBlock );";
      Check "assert!(events.read(&mut buf)? > 0);";
      Check "assert_eq!(text, \"original\");";
      Check "assert_eq!(std::fs::read_to_string(path)?, \"replacement\");" ]

(* ---- src/sidebar_file/macos_tests.rs ---- *)

(* src/sidebar_file/macos_tests.rs:8 *)
let transcript_viewers_include_system_safari_but_exclude_project_apps () =
  scenario
    [ Setup "let safari = Path::new(\"/System/Volumes/Preboot/Cryptexes/App/Sys\
      tem/Applications/Safari.app\");";
      Check "assert!(installed_viewer(safari));";
      Check "assert!(!installed_viewer(Path::new( \
      \"/tmp/project/Applications/Safari.app\" )));" ]

(* src/sidebar_file/macos_tests.rs:17 *)
let transcript_clicks_recheck_files_before_open_or_reveal () =
  scenario
    [ Act "use std::os::unix::fs::PermissionsExt;";
      Act "use std::os::unix::fs::symlink;";
      Setup "let dir = tempfile::tempdir()?;";
      Setup "let path = dir.path().join(\"report #1.html\");";
      Setup "let uri = PathUri::from_host_native_path(&path)?;";
      Act "std::fs::write(&path, \"<title>Report</title>\")?;";
      Setup "let file = LocalFile::inspect_transcript(&uri, \
      Action::OpenBrowser) .await .unwrap();";
      Check "assert_eq!( LocalFile::inspect_transcript(&uri, \
      Action::OpenDefault).await, None );";
      Check "assert_eq!( LocalFile::inspect_transcript(&uri, \
      Action::OpenBrowser).await, None );";
      Check "assert!( file.open_command(Action::OpenBrowser, &uri, || false) \
      .is_err() );";
      Check "assert_eq!( LocalFile::inspect_transcript(&alias, \
      Action::OpenDefault).await, None );";
      Check "assert_eq!(command.get_args().next().unwrap(), \"-R\");" ]

(* src/sidebar_file/macos_tests.rs:63 *)
let finder_reveals_the_previewed_file_without_opening_it () =
  scenario
    [ Setup "let dir = tempfile::tempdir()?;";
      Setup "let path = dir.path().join(\"report #1.html\");";
      Act "std::fs::write(&path, \"original\")?;";
      Setup "let uri = PathUri::from_host_native_path(&path)?;";
      Setup "let file = LocalFile::inspect(&uri).await.expect(\"local file\");";
      Check "assert_eq!(file.viewer, None);";
      Setup "let command = file.open_command(Action::Reveal, &uri, || \
      false).unwrap();";
      Setup "let reference = NSURL::from_file_path(&path) .unwrap() \
      .fileReferenceURL() .unwrap() .absoluteString() .unwrap()  \
      .to_string();";
      Check "assert_eq!(command.get_program(), \"/usr/bin/open\");";
      Check "assert_eq!( command.get_args().collect::<Vec<_>>(), [\"-R\", \
      \"--\", &reference] );";
      Check "assert_eq!( file.open_command(Action::Reveal, &uri, || true) \
      .unwrap_err(), \"Request canceled\" );";
      Act "std::fs::rename(&path, dir.path().join(\"original.html\"))?;";
      Act "std::fs::write(&path, \"replacement\")?;";
      Check "assert_eq!( file.open_command(Action::Reveal, &uri, || false) \
      .unwrap_err(), \"File changed. Reopen preview.\" );";
      Act "Ok(())" ]

(* ---- src/sidebar_file/windows_tests.rs ---- *)

(* src/sidebar_file/windows_tests.rs:9 *)
let transcript_handoff_pins_documents_and_parents_until_canceled () =
  scenario
    [ Setup "let directory = tempfile::tempdir()?;";
      Setup "let parent = directory.path().join(\"reports\");";
      Setup "let moved = directory.path().join(\"moved\");";
      Act "std::fs::create_dir(&parent)?;";
      Act "for (name, action) in [ (\"report #1.html\", Action::OpenBrowser), \
      (\"report #1.pdf\", Action::OpenDefault), ] { ... }";
      Act "std::fs::rename(&parent, moved)" ]

(* src/sidebar_file/windows_tests.rs:38 *)
let desktop_handle_excludes_writes_and_replacement_during_dispatch () =
  scenario
    [ Setup "let directory = tempfile::tempdir()?;";
      Setup "let path = directory.path().join(\"notes.txt\");";
      Setup "let replacement = directory.path().join(\"new.txt\");";
      Act "std::fs::write(&path, \"first\")?;";
      Act "std::fs::write(&replacement, \"second\")?;";
      Setup "let (_, guard) = inspect(&path).expect(\"regular file\");";
      Check "assert!(std::fs::OpenOptions::new().write(true).open(&path).is_err\
      ());";
      Check "assert!(std::fs::rename(&replacement, &path).is_err());";
      Act "drop(guard);";
      Act "std::fs::rename(&replacement, &path)" ]

(* src/sidebar_file/windows_tests.rs:52 *)
let preview_holds_parents_and_file_until_the_server_read_finishes () =
  scenario
    [ Setup "let root = tempfile::tempdir()?;";
      Setup "let parent = root.path().join(\"docs\");";
      Setup "let moved = root.path().join(\"moved\");";
      Act "std::fs::create_dir(&parent)?;";
      Setup "let path = parent.join(\"release notes.txt\");";
      Setup "let uri = PathUri::from_host_native_path(&path)?;";
      Act "std::fs::write(&path, \"original\")?;";
      Setup "let file = inspect(&path).expect(\"text\").0;";
      Check "assert_eq!(std::fs::read_to_string(&path)?, \"original\");";
      Check "assert!(std::fs::rename(&parent, &moved).is_err());";
      Check "assert!(std::fs::write(&path, \"changed\").is_err());";
      Check "assert!(junction.status.success(), \"mklink /J failed: \
      {junction:?}\");";
      Check "assert_eq!(std::fs::read_to_string(&path)?, \"original\");";
      Check "assert!(file.pin_text_preview(&uri).await.is_none());";
      Check "assert!(file.pin_text_preview(&uri).await.is_none());" ]

(* src/sidebar_file/windows_tests.rs:84 *)
let preview_rejects_oversize_and_reveal_only_files () =
  scenario
    [ Setup "let root = tempfile::tempdir()?;";
      Act "for (name, size) in [ (\"large.txt\", (8 << 20) + 1), \
      (\"large.html\", (8 << 20) + 1), (\"script.cmd\", 20), ] { ... }";
      Act "Ok(())" ]

(* ---- src/style/contrast_tests.rs ---- *)

(* src/style/contrast_tests.rs:12 *)
let painted_prompts_pair_known_colors_with_each_fill () =
  scenario
    [ Act "use crate::style::draft_prompt_style;";
      Act "use crate::style::history_prompt_style;";
      Act "use crate::terminal_palette::DefaultColors;";
      Act "use crate::terminal_palette::with_test_palette;";
      Setup "let mut snapshots = Vec::new();";
      Act "for (fg, bg) in [ ((30, 30, 30), (255, 255, 255)), ((238, 238, \
      238), (16, 16, 16)), ((221, 221, 221), (85, 85, 85)), ] { ... }";
      Act "with_test_palette(/*colors*/ None, || { \
      assert_eq!(draft_prompt_style(), Style::default()); assert_eq!(  \
      history_prompt_style(), super::super::history_prompt_fallback(Stdo \
      utColorLevel::TrueColor) ); });";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\"));" ]

(* src/style/contrast_tests.rs:55 *)
let prompt_fallback_preserves_contrast_at_each_color_level () =
  scenario
    [ Act "for level in [StdoutColorLevel::TrueColor, \
      StdoutColorLevel::Ansi256] { ... }";
      Act "for level in [StdoutColorLevel::Ansi16, StdoutColorLevel::Unknown] \
      { ... }" ]

(* src/style/contrast_tests.rs:76 *)
let selection_text_stays_readable_after_palette_conversion () =
  scenario
    [ Act "for background in [ (255, 255, 255), (245, 240, 220), (130, 130, \
      130), super::super::CHATGPT_BLUE_100, (132, 184, 248), (18, 20,  \
      30), ] { ... }" ]

(* src/style/contrast_tests.rs:116 *)
let selection_uses_terminal_defaults_without_a_known_palette () =
  scenario
    [ Act "for (background, level) in [ (None, StdoutColorLevel::TrueColor), \
      (Some((255, 255, 255)), StdoutColorLevel::Ansi16), (Some((255,  \
      255, 255)), StdoutColorLevel::Unknown), ] { ... }" ]

(* src/style/contrast_tests.rs:143 *)
let foreground_meets_minimum_after_palette_conversion () =
  scenario
    [ Act "for background in [ (255, 255, 255), (245, 240, 220), (130, 130, \
      130), (18, 20, 30), ] { ... }" ]

(* src/style/contrast_tests.rs:173 *)
let shaded_surface_contrast_uses_its_rendered_palette_background () =
  scenario
    [ Act "for background in [ (255, 255, 255), (225, 220, 205), (130, 130, \
      130), (95, 95, 95), (18, 20, 30), ] { ... }" ]

(* src/style/contrast_tests.rs:198 *)
let repeated_colors_follow_palette_changes_and_remain_bounded () =
  scenario
    [ Setup "let preferred = (95, 175, 255);";
      Setup "let backgrounds = [None, Some((24, 24, 24)), Some((245, 245, \
      245))];";
      Setup "let levels = [ StdoutColorLevel::TrueColor, \
      StdoutColorLevel::Ansi256, StdoutColorLevel::Ansi16,  \
      StdoutColorLevel::Unknown, ];";
      Setup "let expected = backgrounds.map(|background| levels.map(|level| \
      foreground(preferred, background, level)));";
      Act "for index in 0..MAX_CACHED_FOREGROUNDS * 2 { ... }";
      Check "assert_ne!(expected[1][0], expected[2][0]);";
      Check "assert_eq!(expected[0][0], rgb_color(preferred));";
      Check "assert_eq!(expected[0][2..], [Color::Reset, Color::Reset]);" ]

(* ---- executable semantic pins ---- *)
(* notifications/mod.rs + osc.rs assertions, executed against
   Codex_notifications: explicit method wins (incl. Osc777),
   OSC 9 only for ghostty/iterm2/kitty/warp/wezterm, ghostty
   body cap 255, control chars (incl. C1) become spaces, ';'
   becomes fullwidth only under OSC 777, tmux DCS wrapping. *)
let notification_method_pin =
  let open Codex_notifications in
  List.for_all
    (fun m ->
      backend_method (detect_backend ~method_:m ~terminal:"unknown"
                        ~in_tmux:false)
      = m)
    [ Notify_osc9; Notify_osc777; Notify_bel ]
  && detect_backend ~method_:Notify_auto ~terminal:"alacritty"
       ~in_tmux:true
     = Bel
  && detect_backend ~method_:Notify_auto ~terminal:"ghostty"
       ~in_tmux:false
     = Osc Osc9

let notification_capability_pin =
  let open Codex_notifications in
  List.for_all supports_osc9
    [ "ghostty"; "iterm2"; "kitty"; "warp"; "wezterm" ]
  && List.for_all
       (fun t -> not (supports_osc9 t))
       [ "apple_terminal"; "alacritty"; "dumb"; "gnome_terminal";
         "konsole"; "unknown"; "vscode"; "vte"; "windows_terminal" ]
  && notification_max_body_bytes "ghostty" = 255
  && notification_max_body_bytes "kitty" = max_int

let osc_sequence_pin =
  let open Codex_notifications in
  let plain =
    { protocol = Osc9; max_body_bytes = max_int;
      dcs_passthrough = false }
  in
  osc_sequence plain (String.make 2048 'a')
  = "\x1b]9;" ^ String.make 2048 'a' ^ "\x07"
  && osc_sequence { plain with dcs_passthrough = true } "done"
     = "\x1bPtmux;\x1b\x1b]9;done\x07\x1b\\"
  && osc_sequence { plain with dcs_passthrough = true }
       "before\x07\x1bafter"
     = "\x1bPtmux;\x1b\x1b]9;before  after\x07\x1b\\"
  && osc_sequence
       { protocol = Osc777; max_body_bytes = max_int;
         dcs_passthrough = false }
       "cargo test; git clean\x07\x1b\xc2\x9c-fd"
     = "\x1b]777;notify;Codex;cargo test\xef\xbc\x9b git clean   -fd\x1b\\"

let osc_ghostty_truncation_pin =
  let open Codex_notifications in
  let prefix = "Approval requested: " ^ String.make 231 'a' in
  let message = prefix ^ "\xf0\x9f\xa6\x80" ^ String.make 2048 'b' in
  osc_sequence
    { protocol = Osc9; max_body_bytes = 255; dcs_passthrough = false }
    message
  = "\x1b]9;" ^ prefix ^ "\xe2\x80\xa6\x07"
  && osc_sequence
       { protocol = Osc777; max_body_bytes = 255;
         dcs_passthrough = false }
       message
     = "\x1b]777;notify;Codex;" ^ prefix ^ "\xe2\x80\xa6\x1b\\"

(* style/contrast.rs: MIN_TEXT_CONTRAST and WCAG ratio. *)
let min_text_contrast = 4.5

let contrast_luminance (r, g, b) =
  let channel v =
    let value = float_of_int v /. 255.0 in
    if value <= 0.04045 then value /. 12.92
    else ((value +. 0.055) /. 1.055) ** 2.4
  in
  0.2126 *. channel r +. 0.7152 *. channel g +. 0.0722 *. channel b

let contrast_ratio a b =
  let la = contrast_luminance a and lb = contrast_luminance b in
  (max la lb +. 0.05) /. (min la lb +. 0.05)

let contrast_pin =
  contrast_ratio (0, 0, 0) (255, 255, 255) >= min_text_contrast
  && contrast_ratio (30, 30, 30) (255, 255, 255) >= min_text_contrast
  && contrast_ratio (221, 221, 221) (255, 255, 255) < min_text_contrast

let all_scenarios =
  [ message_text_survives_a_double_width_bullet ();
    emoji_redraw_keeps_sidebar_titles_and_resize_guides_in_their_columns ();
    terminal_draw_keeps_intermediate_cursor_positions_hidden ();
    terminal_draw_repaints_the_cursor_anchor_only_when_its_style_needs_restoring ();
    terminal_draw_repairs_styled_anchor_on_cursor_only_frames ();
    terminal_draw_repairs_owned_wide_hyperlink_after_skipped_glyphs ();
    terminal_draw_repairs_single_column_without_scrolling ();
    terminal_draw_omits_cursor_style_without_an_owned_glyph ();
    shaded_spaces_survive_narrowing_a_shaded_row ();
    scrolling_a_shaded_heading_over_a_wide_glyph_repaints_the_exposed_space ();
    wide_overlap_repaints_each_exposed_styled_space ();
    wide_overlap_does_not_repaint_inside_the_next_glyph ();
    styled_row ();
    test_terminal ();
    selects_explicit_notification_method ();
    supports_osc9_for_supported_terminals ();
    supports_osc9_for_unsupported_terminals ();
    post_notification_writes_plain_osc9_sequence ();
    long_approval_in_ghostty_fits_the_notification_body ();
    post_notification_writes_tmux_dcs_wrapped_osc9_sequence ();
    post_notification_keeps_control_characters_out_of_osc9_body ();
    osc777_sends_title_and_plain_text_body_directly_and_through_tmux ();
    superseded_errors_stay_hidden_and_the_latest_error_restores_confirmed_state ();
    title_rollback_respects_server_updates_and_delayed_echoes ();
    portal_failure_requests_fallback_but_user_cancellation_does_not ();
    file_descriptor_stays_bound_to_the_observed_file ();
    moving_a_resolved_ancestor_invalidates_the_guard_but_sibling_edits_do_not ();
    transcript_viewers_include_system_safari_but_exclude_project_apps ();
    transcript_clicks_recheck_files_before_open_or_reveal ();
    finder_reveals_the_previewed_file_without_opening_it ();
    transcript_handoff_pins_documents_and_parents_until_canceled ();
    desktop_handle_excludes_writes_and_replacement_during_dispatch ();
    preview_holds_parents_and_file_until_the_server_read_finishes ();
    preview_rejects_oversize_and_reveal_only_files ();
    painted_prompts_pair_known_colors_with_each_fill ();
    prompt_fallback_preserves_contrast_at_each_color_level ();
    selection_text_stays_readable_after_palette_conversion ();
    selection_uses_terminal_defaults_without_a_known_palette ();
    foreground_meets_minimum_after_palette_conversion ();
    shaded_surface_contrast_uses_its_rendered_palette_background ();
    repeated_colors_follow_palette_changes_and_remain_bounded () ]
