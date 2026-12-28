(* codex onboarding screen trust exec checks: body transcription.
   Upstream: onboarding screen 8, trust_directory 10, welcome 4, exec_cell live_output 8 + render 15 + transcript 2
   at 52baeae (47 declarations), as ordered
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

(* ---- src/onboarding/onboarding_screen.rs ---- *)

(* src/onboarding/onboarding_screen.rs:1070 *)
let folder_disconnect_wins_over_queued_enter () =
  scenario
    [ Setup "let enter = super::TuiEvent::Key(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Setup "let event = super::folder_input(std::future::ready(()), \
      std::future::ready(Some(enter))).await;";
      Check "assert!(event.is_break());" ]

(* src/onboarding/onboarding_screen.rs:1078 *)
let suppresses_printable_quit_key_during_api_key_entry () =
  scenario
    [ Setup "let suppressed = suppress_quit_while_typing( \
      KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE), \
      TextEntryContext { active: true, has_text: true, }, );";
      Check "assert!(suppressed);" ]

(* src/onboarding/onboarding_screen.rs:1090 *)
let does_not_suppress_printable_quit_key_when_api_key_input_is_empty () =
  scenario
    [ Setup "let suppressed = suppress_quit_while_typing( \
      KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE), \
      TextEntryContext { active: true, has_text: false, }, );";
      Check "assert!(!suppressed);" ]

(* src/onboarding/onboarding_screen.rs:1102 *)
let does_not_suppress_control_quit_key_during_api_key_entry () =
  scenario
    [ Setup "let suppressed = suppress_quit_while_typing( \
      KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL), \
      TextEntryContext { active: true, has_text: true, }, );";
      Check "assert!(!suppressed);" ]

(* src/onboarding/onboarding_screen.rs:1114 *)
let does_not_suppress_when_not_in_api_key_entry () =
  scenario
    [ Setup "let suppressed = suppress_quit_while_typing( \
      KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE), \
      TextEntryContext { active: false, has_text: true, }, );";
      Check "assert!(!suppressed);" ]

(* src/onboarding/onboarding_screen.rs:1126 *)
let buffered_enter_is_discarded_when_trust_step_becomes_active () =
  scenario
    [ Setup "let mut onboarding_screen = OnboardingScreen { request_frame: \
      FrameRequester::test_dummy(), steps: \
      vec![Step::TrustDirectory(TrustDirectoryWidget { restricted: \
      false, existing_task: false, cancel: \
      super::super::trust_directory::TrustCanc...";
      Setup "let mut buffered_keys = vec![KeyEvent::from(KeyCode::Enter)];";
      Setup "let mut trust_step_was_active = false;";
      Setup "let mut drain_count = 0;";
      Act "discard_pending_input_on_trust_step_transition( \
      &onboarding_screen, &mut trust_step_was_active, |_| { \
      drain_count += 1; buffered_keys.clear(); Ok(()) }, ) \
      .expect(\"discard buffered trust input\");";
      Act "for key in buffered_keys { \
      onboarding_screen.handle_key_event(key); }";
      Check "assert!(onboarding_screen.is_trust_step_active());";
      Setup "let Step::TrustDirectory(widget) = &onboarding_screen.steps[0] \
      else { panic!(\"trust step should remain present\"); };";
      Check "assert_eq!(widget.selection, None);";
      Check "assert_eq!(widget.highlighted, \
      TrustDirectorySelection::Trust);";
      Setup "let mut navigation_keys = vec![KeyEvent::from(KeyCode::Down)];";
      Act "discard_pending_input_on_trust_step_transition( \
      &onboarding_screen, &mut trust_step_was_active, |_| { \
      drain_count += 1; navigation_keys.clear(); Ok(()) }, ) \
      .expect(\"retain fresh trust navigation\");";
      Check "assert_eq!(drain_count, 1);";
      Act "onboarding_screen.handle_key_event(navigation_keys.remove(0));";
      Setup "let Step::TrustDirectory(widget) = &onboarding_screen.steps[0] \
      else { panic!(\"trust step should remain present\"); };";
      Check "assert_eq!(widget.highlighted, TrustDirectorySelection::Quit);";
      Act "onboarding_screen.handle_key_event(KeyEvent::new(KeyCode::Char('q'), \
      KeyModifiers::NONE));";
      Check "assert!(onboarding_screen.should_exit());" ]

(* src/onboarding/onboarding_screen.rs:1192 *)
let restricted_acceptance_and_cancellation_do_not_persist_trust () =
  scenario
    [ Check "for key in [KeyCode::Enter, KeyCode::Esc] { let mut screen = \
      OnboardingScreen { request_frame: \
      FrameRequester::test_dummy(), steps: \
      vec![Step::TrustDirectory(TrustDirectoryWidget { restricted: \
      true, existing_task: false, cancel: super::s..." ]

(* src/onboarding/onboarding_screen.rs:1224 *)
let trust_persistence_failure_keeps_trust_step_in_progress () =
  scenario
    [ Setup "let mut onboarding_screen = OnboardingScreen { request_frame: \
      FrameRequester::test_dummy(), steps: \
      vec![Step::TrustDirectory(TrustDirectoryWidget { restricted: \
      false, existing_task: false, cancel: \
      super::super::trust_directory::TrustCanc...";
      Setup "let persisted = persist_selected_trust(&mut onboarding_screen, \
      /*request_handle*/ None).await;";
      Check "assert!(!persisted);";
      Setup "let Step::TrustDirectory(widget) = &onboarding_screen.steps[0] \
      else { panic!(\"trust step should remain present\"); };";
      Check "assert_eq!(widget.selection, None);";
      Check "assert_eq!(widget.get_step_state(), \
      super::StepState::InProgress);";
      Check "assert!( widget .error .as_deref() .is_some_and(|error| \
      error.contains(\"app server unavailable\")) );" ]

(* ---- src/onboarding/trust_directory.rs ---- *)

(* src/onboarding/trust_directory.rs:308 *)
let release_event_does_not_change_selection () =
  scenario
    [ Setup "let mut widget = TrustDirectoryWidget { restricted: false, \
      existing_task: false, cancel: TrustCancelAction::Quit, cwd: \
      PathBuf::from(\".\"), trust_target: PathBuf::from(\".\"), \
      show_windows_create_sandbox_hint: false, should_quit: false, \
      sel...";
      Setup "let release = KeyEvent { kind: KeyEventKind::Release, \
      ..KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE) };";
      Act "widget.handle_key_event(release);";
      Check "assert_eq!(widget.selection, None);";
      Setup "let repeat = KeyEvent::new_with_kind(KeyCode::Enter, \
      KeyModifiers::NONE, KeyEventKind::Repeat);";
      Act "widget.handle_key_event(repeat);";
      Check "assert_eq!(widget.selection, None);";
      Setup "let press = KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE);";
      Act "widget.handle_key_event(press);";
      Check "assert!(widget.should_quit);" ]

(* src/onboarding/trust_directory.rs:340 *)
let fragmented_terminal_response_cannot_grant_directory_trust () =
  scenario
    [ Setup "let mut widget = widget(/*error*/ None);";
      Act "widget.highlighted = TrustDirectorySelection::Quit;";
      Check "// The prefix may have been consumed by the protected-screen \
      input drain, leaving the // numeric OSC slot as the first key \
      delivered after the trust prompt becomes active. for character \
      in \"10;rgb:ffff/ffff/ffff\".chars() { widget.handle_...";
      Check "assert_eq!(widget.highlighted, \
      TrustDirectorySelection::Trust);";
      Act "widget.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!(widget.selection, \
      Some(TrustDirectorySelection::Trust));" ]

(* src/onboarding/trust_directory.rs:358 *)
let renders_snapshot_for_git_repo () =
  scenario
    [ Setup "let mut widget = widget(/*error*/ None);";
      Act "widget.cwd = PathBuf::from(r\"C:\\Example\\Project\");";
      Act "widget.trust_target = widget.cwd.clone();";
      Act "widget.show_windows_create_sandbox_hint = true;";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(/*width*/ \
      70, /*height*/ 14)).expect(\"terminal\");";
      Act "terminal .draw(|f| (&widget).render_ref(f.area(), \
      f.buffer_mut())) .expect(\"draw\");";
      Setup "let screen = terminal.backend().to_string();";
      Snapshot "insta::assert_snapshot!(screen.lines().map(str::trim_end).join(\"\\n\"));" ]

(* src/onboarding/trust_directory.rs:375 *)
let distinct_trust_targets_remain_visible () =
  scenario
    [ Check "for (cwd, target) in [ (r\"C:\\Example\\Project\\nested\", \
      r\"c:\\example\\project\"), (r\"C:\\Example\\Project\", \
      r\"c:\\example\\project\"), (\"/workspace/Project\", \
      \"/workspace/project\"), ] { let mut widget = widget(/*error*/ \
      None); widget.cwd = cwd.int..." ]

(* src/onboarding/trust_directory.rs:394 *)
let directory_change_consent_can_keep_current_directory () =
  scenario
    [ Setup "let mut widget = widget(/*error*/ None);";
      Act "widget.cancel = TrustCancelAction::CurrentTask;";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(/*width*/ \
      70, /*height*/ 18)).expect(\"terminal\");";
      Act "terminal .draw(|f| (&widget).render_ref(f.area(), \
      f.buffer_mut())) .expect(\"draw\");";
      Snapshot "insta::assert_snapshot!(terminal.backend());";
      Act "widget.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(widget.should_quit());" ]

(* src/onboarding/trust_directory.rs:408 *)
let renders_snapshot_for_remote_git_subdirectory () =
  scenario
    [ Setup "let widget = TrustDirectoryWidget { restricted: false, \
      existing_task: false, cancel: \
      TrustCancelAction::StartupOverview, cwd: \
      PathBuf::from(\"/srv/remote/project/nested\"), trust_target: \
      PathBuf::from(\"/srv/remote/project\"), ..widget(/*err...";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(/*width*/ \
      70, /*height*/ 18)).expect(\"terminal\");";
      Act "terminal .draw(|f| (&widget).render_ref(f.area(), \
      f.buffer_mut())) .expect(\"draw\");";
      Snapshot "insta::assert_snapshot!( terminal .backend() .to_string() \
      .lines() .map(str::trim_end) .collect::<Vec<_>>() \
      .join(\"\\n\") );" ]

(* src/onboarding/trust_directory.rs:436 *)
let renders_restricted_folder () =
  scenario
    [ Snapshot "for existing_task in [false, true] { let widget = \
      TrustDirectoryWidget { restricted: true, existing_task, \
      cancel: TrustCancelAction::AgentsOverview, ..widget(/*error*/ \
      None) }; let mut terminal = \
      Terminal::new(VT100Backend::new(/*width*/..." ]

(* src/onboarding/trust_directory.rs:458 *)
let renders_snapshot_for_trust_error () =
  scenario
    [ Setup "let widget = widget(Some( \"Failed to set trust for \
      /workspace/project: config/batchWrite failed in TUI: Invalid \
      configuration: features.fast_mode=true is not supported; \
      allowed set [fast_mode=false]\" .to_string(), ));";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(/*width*/ \
      70, /*height*/ 22)).expect(\"terminal\");";
      Act "terminal .draw(|f| (&widget).render_ref(f.area(), \
      f.buffer_mut())) .expect(\"draw\");";
      Snapshot "insta::assert_snapshot!(terminal.backend());" ]

(* src/onboarding/trust_directory.rs:474 *)
let picker_wraps_paths_and_restricted_actions () =
  scenario
    [ Setup "let widget = TrustDirectoryWidget { restricted: true, cancel: \
      TrustCancelAction::AgentsOverview, cwd: \
      PathBuf::from(\"/workspace/project/long-nested-folder\"), \
      ..widget(/*error*/ None) };";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(/*width*/ \
      40, /*height*/ 24)).expect(\"terminal\");";
      Act "terminal .draw(|frame| (&widget).render_ref(frame.area(), \
      frame.buffer_mut())) .expect(\"draw\");";
      Snapshot "insta::assert_snapshot!(\"folder_picker_restricted_40x24\", \
      terminal.backend());" ]

(* src/onboarding/trust_directory.rs:490 *)
let long_paths_keep_disclosure_and_choices_visible () =
  scenario
    [ Setup "let trust_target: PathBuf = std::iter::once(\"workspace\") \
      .chain(std::iter::repeat_n(\"nested-checkout\", /*count*/ 60)) \
      .chain([\"repository\"]) .collect();";
      Snapshot "for (subdirectory, height, snapshot) in [ (false, 13, \
      \"long_checkout_40x13\"), (true, 17, \
      \"long_repository_root_40x17\"), (true, 16, \
      \"only_repository_root_fits_40x16\"), ] { let widget = \
      TrustDirectoryWidget { cwd: if subdirectory { trust_t..." ]

(* ---- src/onboarding/welcome.rs ---- *)

(* src/onboarding/welcome.rs:162 *)
let row_containing () =
  scenario
    [ Act "(0..buf.area.height).find(|&y| { let mut row = String::new(); \
      for x in 0..buf.area.width { row.push_str(buf[(x, \
      y)].symbol()); } row.contains(needle) })" ]

(* src/onboarding/welcome.rs:173 *)
let welcome_renders_animation_on_first_draw () =
  scenario
    [ Setup "let widget = WelcomeWidget::new( /*is_logged_in*/ false, \
      FrameRequester::test_dummy(), /*animations_enabled*/ true, );";
      Setup "let area = Rect::new(0, 0, MIN_ANIMATION_WIDTH, \
      MIN_ANIMATION_HEIGHT);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "(&widget).render_ref(area, &mut buf);";
      Setup "let welcome_row = row_containing(&buf, \"Welcome\");";
      Check "assert_eq!(welcome_row, Some(ANIMATION_HEIGHT + 1));";
      Act "widget.handle_draw_event(&TuiEvent::FocusLost, /*focused*/ \
      false);";
      Act "(&widget).render_ref(area, &mut buf);";
      Check "assert_eq!(row_containing(&buf, \"Welcome\"), welcome_row);" ]

(* src/onboarding/welcome.rs:191 *)
let welcome_skips_animation_below_height_breakpoint () =
  scenario
    [ Setup "let widget = WelcomeWidget::new( /*is_logged_in*/ false, \
      FrameRequester::test_dummy(), /*animations_enabled*/ true, );";
      Setup "let area = Rect::new(0, 0, MIN_ANIMATION_WIDTH, \
      MIN_ANIMATION_HEIGHT - 1);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "(&widget).render_ref(area, &mut buf);";
      Setup "let welcome_row = row_containing(&buf, \"Welcome\");";
      Check "assert_eq!(welcome_row, Some(0));" ]

(* src/onboarding/welcome.rs:206 *)
let welcome_logo_layout () =
  scenario
    [ Setup "let (width, height) = (160, 48);";
      Setup "let widget = WelcomeWidget::new( /*is_logged_in*/ false, \
      FrameRequester::test_dummy(), /*animations_enabled*/ true, );";
      Act "// The first focused draw shows the intact logo at exactly \
      zero elapsed time. let area = Rect::new(/*x*/ 0, /*y*/ 0, \
      width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "(&widget).render_ref(area, &mut buf);";
      Setup "let visible = (0..height) .map(|y| { (0..width) .map(|x| \
      buf[(x, y)].symbol()) .collect::<String>() .trim_end() \
      .to_owned() }) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(format!(\"welcome_logo_{width}x{height}\"), \
      visible.trim_end());" ]

(* ---- src/exec_cell/live_output_tests.rs ---- *)

(* src/exec_cell/live_output_tests.rs:9 *)
let keeps_all_short_lines_and_chunk_boundaries_within_the_live_byte_budget () =
  scenario
    [ Setup "let mut output = LiveCommandOutput::default();";
      Act "for line in 1..=500 { output.push_str(&format!(\"line \
      {line}\\n\")); }";
      Act "for chunk in [\"hell\", \"o\\r\", \"\\n\\nwor\", \"ld\"] { \
      output.push_str(chunk); }";
      Setup "let expected: Vec<_> = (1..=500) .map(|line| format!(\"line \
      {line}\")) .chain([\"hello\".to_string(), String::new(), \
      \"world\".to_string()]) .collect();";
      Check "assert_eq!(output.total_lines(), expected.len());";
      Check "assert_eq!(output.retained_lines(), expected.len());";
      Check "assert_eq!( output.transcript_lines().collect::<Vec<_>>(), \
      expected.iter().map(String::as_str).collect::<Vec<_>>() );" ]

(* src/exec_cell/live_output_tests.rs:32 *)
let switches_to_bounded_storage_after_the_byte_budget_and_preserves_split_crlf () =
  scenario
    [ Setup "let mut output = LiveCommandOutput::default();";
      Setup "let line = \"x\".repeat(LIVE_COMMAND_OUTPUT_MAX_BYTES);";
      Act "output.push_str(&line);";
      Check "assert_eq!(output.transcript_lines().next().expect(\"full \
      line\"), line);";
      Act "output.push_str(\"y\");";
      Setup "let line = output.transcript_lines().next().expect(\"bounded \
      line\");";
      Check "assert!(line.contains(\"bytes omitted\"));";
      Check "assert!(line.ends_with(\"xy\"));";
      Check "for carriage_returns in [\"\\r\", \"\\r\\r\"] { let body = \
      \"x\".repeat(LIVE_COMMAND_OUTPUT_MAX_BYTES - \
      carriage_returns.len()); let mut contiguous = \
      LiveCommandOutput::default(); \
      contiguous.push_str(&format!(\"{body}{carriage_returns}\\n\")); \
      let m..." ]

(* src/exec_cell/live_output_tests.rs:70 *)
let truncated_ansi_sequence_does_not_hide_the_retained_tail () =
  scenario
    [ Setup "let mut output = LiveCommandOutput::default();";
      Setup "let prefix = \"x\".repeat(LIVE_COMMAND_OUTPUT_LINE_HEAD_BYTES \
      - 2);";
      Setup "let osc = format!(\"{prefix}\\x1b]0;{}\\x07visible-tail\", \
      \"hidden\".repeat(4_000));";
      Act "output.push_str(&osc);";
      Setup "let line = output.lines().next().expect(\"partial line\");";
      Setup "let rendered = ansi_escape_line(line.as_ref()) .spans \
      .into_iter() .map(|span| span.content.into_owned()) \
      .collect::<String>();";
      Check "assert!(rendered.contains(\"bytes omitted\"), \"{rendered}\");";
      Check "assert!(rendered.ends_with(\"visible-tail\"), \"{rendered}\");";
      Check "assert_eq!( \
      output.transcript_lines().next().expect(\"transcript line\"), \
      osc );" ]

(* src/exec_cell/live_output_tests.rs:92 *)
let bounds_long_no_newline_output_and_preserves_utf8_head_and_tail () =
  scenario
    [ Setup "let mut output = LiveCommandOutput::default();";
      Setup "let chunk = \"🦀\".repeat(1024);";
      Act "for _ in 0..600 { output.push_str(&chunk); }";
      Setup "let line = output.lines().next().expect(\"partial line\");";
      Setup "let retained_bytes = LIVE_COMMAND_OUTPUT_LINE_HEAD_BYTES + \
      LIVE_COMMAND_OUTPUT_LINE_TAIL_BYTES - \
      LIVE_COMMAND_OUTPUT_LINE_HEAD_BYTES % \"🦀\".len() - \
      LIVE_COMMAND_OUTPUT_LINE_TAIL_BYTES % \"🦀\".len();";
      Check "assert_eq!(output.total_lines(), 1);";
      Check "assert_eq!(output.retained_lines(), 1);";
      Check "assert!(line.starts_with(\"🦀🦀🦀\"));";
      Check "assert!(line.ends_with(\"🦀🦀🦀\"));";
      Check "assert!(line.contains(&format!( \"... {} bytes omitted ...\", \
      600 * chunk.len() - retained_bytes )));";
      Check "assert!(line.len() < LIVE_COMMAND_OUTPUT_MAX_BYTES);" ]

(* src/exec_cell/live_output_tests.rs:116 *)
let retained_output_stays_within_the_live_byte_budget () =
  scenario
    [ Setup "let mut output = LiveCommandOutput::default();";
      Setup "let body = \"output \".repeat(4_000);";
      Act "for line in 1..=180 { output.push_str(&format!(\"head-{line} \
      {body} tail-{line}\\n\")); }";
      Act "output.push_str(&format!(\"partial-head {body} \
      partial-tail\"));";
      Setup "let lines: Vec<_> = output.lines().collect();";
      Check "assert_eq!(output.total_lines(), 181);";
      Check "assert_eq!(output.retained_lines(), 101);";
      Check "assert!(lines.first().expect(\"head \
      line\").starts_with(\"head-1 \"));";
      Check "assert!(lines[50].starts_with(\"head-131 \"));";
      Check "assert!(lines.last().expect(\"tail line\").ends_with(\" \
      partial-tail\"));";
      Check "assert_eq!( \
      output.transcript_lines().nth(50).expect(\"omission line\"), \
      \"… +80 lines\" );";
      Check "assert!(lines.iter().map(|line| line.len()).sum::<usize>() <= \
      LIVE_COMMAND_OUTPUT_MAX_BYTES);" ]

(* src/exec_cell/live_output_tests.rs:138 *)
let progress_redraws_agree_across_chunks_and_the_live_byte_limit () =
  scenario
    [ Check "for prefix in [String::new(), \
      \"x\".repeat(LIVE_COMMAND_OUTPUT_MAX_BYTES)] { let mut output \
      = LiveCommandOutput::default(); output.push_str(&prefix); \
      output.push_str(\"\\n\"); for (chunk, expected) in [ \
      (\"abcdef\\r\", \"abcdef\"), (\"XY\", \"XYcdef\"..." ]

(* src/exec_cell/live_output_tests.rs:173 *)
let overwritten_colors_do_not_consume_the_preview_budget () =
  scenario
    [ Setup "let raw = \"\\x1b[31m.\\x1b[39m\\r\".repeat(1100) + \"Done!\";";
      Setup "let mut live = LiveCommandOutput::default();";
      Act "live.push_str(&raw);";
      Setup "let mut pending = super::PendingLine::default();";
      Act "pending.push_str(&raw);";
      Setup "let ps = \
      crate::exec_cell::plain_output_text(pending.render());";
      Setup "let completed = \
      crate::exec_cell::CommandOutput::new(/*exit_code*/ 0, raw);";
      Check "assert_eq!(ps, \"Done!\");";
      Check "for row in [live.lines().next(), completed.lines().next()] { \
      let line = ansi_escape_line(&row.expect(\"progress row\")); \
      let base = ratatui::style::Style::reset(); \
      assert_eq!(line.to_string(), \"Done!\"); \
      assert!(line.styled_graphemes(base)...." ]

(* src/exec_cell/live_output_tests.rs:192 *)
let long_redraw_overwrites_columns_before_abbreviating_the_row () =
  scenario
    [ Setup "let mut output = LiveCommandOutput::default();";
      Act "output.push_str(&\"x\".repeat(LIVE_COMMAND_OUTPUT_MAX_BYTES));";
      Act "output.push_str(\"\\n\");";
      Act "output.push_str(&\"x\".repeat(15_000));";
      Act "output.push_str(&format!(\"\\r{}\\rabc\\rXY\\r\\n\", \
      \"y\".repeat(12_000)));";
      Setup "let mut expected = LiveCommandOutput::default();";
      Act "expected.push_str(\"XYc\");";
      Act "expected.push_str(&\"y\".repeat(11_997));";
      Act "expected.push_str(&\"x\".repeat(3_000));";
      Check "assert_eq!(output.lines().next_back(), \
      expected.lines().next_back());" ]

(* ---- src/exec_cell/render.rs ---- *)

(* src/exec_cell/render.rs:903 *)
let render_line_text () =
  scenario
    [ Act "line.spans .iter() .map(|span| span.content.as_ref()) \
      .collect::<String>()" ]

(* src/exec_cell/render.rs:911 *)
let user_shell_output_is_limited_by_screen_lines () =
  scenario
    [ Setup "let long_url_like = format!( \
      \"https://example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890/{}\", \
      \"very-long-segment-\".repeat(120), );";
      Setup "let aggregated_output = \
      format!(\"{long_url_like}\\n{long_url_like}\\n\");";
      Act "// Baseline: how many screen lines would we get if we simply \
      wrapped // all logical lines without any truncation? let \
      output = CommandOutput::new(/*exit_code*/ 0, \
      aggregated_output);";
      Setup "let width = 20;";
      Setup "let layout = EXEC_DISPLAY_LAYOUT;";
      Setup "let raw_output = output_lines( Some(&output), \
      OutputLinesParams { // Large enough to include all logical \
      lines without // triggering the ellipsis in `output_lines`. \
      line_limit: 100, only_err: false, include_angle_pipe: false, \
      include_pre...";
      Setup "let output_wrap_width = layout.output_block.wrap_width(width);";
      Setup "let output_opts = \
      RtOptions::new(output_wrap_width).word_splitter(WordSplitter::NoHyphenation);";
      Setup "let mut full_wrapped_output: Vec<Line<'static>> = Vec::new();";
      Act "for line in &raw_output.lines { push_owned_lines( \
      &adaptive_wrap_line(line, output_opts.clone()), &mut \
      full_wrapped_output, ); }";
      Setup "let full_prefixed_output = prefix_lines( full_wrapped_output, \
      Span::from(layout.output_block.initial_prefix).dim(), \
      Span::from(layout.output_block.subsequent_prefix), );";
      Setup "let full_screen_lines = \
      Paragraph::new(Text::from(full_prefixed_output)) .wrap(Wrap { \
      trim: false }) .line_count(width);";
      Check "// Sanity check: this scenario should produce more screen \
      lines than // the user shell per-call limit when no truncation \
      is applied. If // this ever fails, the test no longer \
      exercises the regression. assert!( full_screen_lines > \
      USER_SH...";
      Setup "let call = ExecCall { call_id: \"call-id\".to_string(), \
      command: vec![\"bash\".into(), \"-lc\".into(), \"echo \
      long\".into()], parsed: Vec::new(), output: Some(output), \
      source: ExecCommandSource::UserShell, start_time: None, \
      duration: None, inter...";
      Setup "let cell = ExecCell::new(call, /*animations_enabled*/ false);";
      Act "// Use a narrow width so each logical line wraps into many \
      on-screen lines. let lines = cell.display_lines(width);";
      Check "// Regression guard: previously this scenario could render \
      hundreds of // wrapped rows because truncation happened before \
      final viewport // wrapping. The row-aware truncation now caps \
      visible output rows. assert!( output_screen_rows <= U...";
      Check "assert!( contains_ellipsis, \"expected truncated output to \
      include an ellipsis line\" );";
      Check "assert!( normalized.contains(&transcript_hint()), \"expected \
      truncated output to advertise transcript shortcut, got \
      {normalized}\" );" ]

(* src/exec_cell/render.rs:1012 *)
let truncate_lines_middle_keeps_omitted_count_in_line_units () =
  scenario
    [ Setup "let lines = vec![ Line::from(\" └ short\"), Line::from(\" \
      this-is-a-very-long-token-that-wraps-many-rows\"), \
      Line::from(format!( \" {}\", \
      ExecCell::output_ellipsis_text(/*omitted*/ 4) )), \
      Line::from(\" tail\"), ];";
      Setup "let truncated = ExecCell::truncate_lines_middle( \
      &plain_hyperlink_lines(lines), /*max_rows*/ 2, /*width*/ 80, \
      Some(4), Some(Line::from(\" \".dim())), );";
      Setup "let rendered: Vec<String> = visible_lines(truncated) .iter() \
      .map(render_line_text) .collect();";
      Check "assert!( rendered .iter() .any(|line| line.contains(\"… +6 \
      lines (⌃t to view transcript)\")), \"expected omitted hint to \
      count hidden lines (not wrapped rows), got: {rendered:?}\" );" ]

(* src/exec_cell/render.rs:1044 *)
let output_lines_ellipsis_includes_transcript_hint () =
  scenario
    [ Setup "let output = CommandOutput::new( /*exit_code*/ 0, \
      (1..=7).map(|n| n.to_string()).join(\"\\n\"), );";
      Setup "let rendered: Vec<String> = output_lines( Some(&output), \
      OutputLinesParams { line_limit: 2, only_err: false, \
      include_angle_pipe: false, include_prefix: false, }, ) .lines \
      .iter() .map(render_line_text) .collect();";
      Check "assert_eq!( rendered, vec![\"1\", \"2\", \"… +3 lines (⌃t to \
      view transcript)\", \"6\", \"7\",] );" ]

(* src/exec_cell/render.rs:1071 *)
let output_lines_handles_newline_dense_output_without_materializing_every_line () =
  scenario
    [ Setup "let output = CommandOutput::new(/*exit_code*/ 0, \
      \"\\n\".repeat(100_000));";
      Setup "let rendered = output_lines( Some(&output), OutputLinesParams \
      { line_limit: 5, only_err: false, include_angle_pipe: false, \
      include_prefix: false, }, );";
      Check "assert_eq!(rendered.lines.len(), 11);";
      Check "assert_eq!(rendered.omitted, Some(99_990));" ]

(* src/exec_cell/render.rs:1089 *)
let streamed_output_renders_head_tail_previews () =
  scenario
    [ Setup "let mut cell = new_active_exec_command( \
      \"call-id\".to_string(), vec![\"bash\".into(), \"-lc\".into(), \
      \"echo output\".into()], Vec::new(), ExecCommandSource::Agent, \
      /*interaction_input*/ None, /*animations_enabled*/ false, );";
      Check "for line in 1..=160 { assert!(cell.append_output(\"call-id\", \
      &format!(\"line {line}\\n\"))); }";
      Setup "let output = cell.group.calls[0] .output .as_ref() \
      .expect(\"streamed output\");";
      Setup "let agent = output_lines( Some(output), OutputLinesParams { \
      line_limit: TOOL_CALL_MAX_LINES, only_err: false, \
      include_angle_pipe: false, include_prefix: false, }, );";
      Check "assert_eq!(agent.lines.len(), 11);";
      Check "assert_eq!(agent.omitted, Some(150));";
      Check "assert_eq!(render_line_text(&agent.lines[0]), \"line 1\");";
      Check "assert_eq!(render_line_text(&agent.lines[10]), \"line 160\");";
      Setup "let user_shell = output_lines( Some(output), OutputLinesParams \
      { line_limit: USER_SHELL_TOOL_CALL_MAX_LINES, only_err: false, \
      include_angle_pipe: false, include_prefix: false, }, );";
      Check "assert_eq!(user_shell.lines.len(), 101);";
      Check "assert_eq!(user_shell.omitted, Some(60));";
      Check "assert_eq!(render_line_text(&user_shell.lines[0]), \"line \
      1\");";
      Check "assert_eq!(render_line_text(&user_shell.lines[100]), \"line \
      160\");" ]

(* src/exec_cell/render.rs:1136 *)
let truncated_live_output_preview_and_transcript_snapshot () =
  scenario
    [ Setup "let mut cell = new_active_exec_command( \
      \"call-id\".to_string(), vec![\"bash\".into(), \"-lc\".into(), \
      \"echo output\".into()], Vec::new(), ExecCommandSource::Agent, \
      /*interaction_input*/ None, /*animations_enabled*/ false, );";
      Setup "let hidden = \"\\x1b[2m\".repeat(300_000);";
      Setup "let output = format!( \"\\x1b[31mhead error that wraps onto \
      the next row\\x1b[0m{hidden}\\x1b[32mtail output that also \
      wraps\\x1b[0m\" );";
      Check "assert!(cell.append_output(\"call-id\", &output));";
      Setup "let preview = cell.display_lines(/*width*/ 60);";
      Act "cell.group.calls[0].start_time = None;";
      Act "cell.mark_failed();";
      Setup "let compact = \
      visible_lines(cell.compact_hyperlink_lines(/*width*/ 60));";
      Setup "let transcript = cell.transcript_lines(/*width*/ 60);";
      Snapshot "insta::assert_debug_snapshot!( \
      \"truncated_live_output_preview_and_transcript\", (preview, \
      compact, transcript) );" ]

(* src/exec_cell/render.rs:1164 *)
let powershell_skill_read_snapshot () =
  scenario
    [ Setup "let command = vec![ \"powershell.exe\".to_string(), \
      \"-Command\".to_string(), r\"Get-Content \
      C:\\skills\\demo\\SKILL.md\".to_string(), ];";
      Setup "let parsed = \
      codex_shell_command::parse_command::parse_command(&command);";
      Setup "let cell = new_active_exec_command( \"call-id\".to_string(), \
      command, parsed, ExecCommandSource::Agent, \
      /*interaction_input*/ None, /*animations_enabled*/ false, );";
      Setup "let rendered = cell .display_lines(/*width*/ 80) .iter() \
      .map(render_line_text) .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(rendered, @r\" • Exploring └ Read \
      SKILL.md \");" ]

(* src/exec_cell/render.rs:1192 *)
let command_truncation_ellipsis_does_not_include_transcript_hint () =
  scenario
    [ Setup "let truncated = ExecCell::limit_lines_from_start( &[ \
      HyperlinkLine::from(\"first\"), \
      HyperlinkLine::from(\"second\"), \
      HyperlinkLine::from(\"third\"), ], /*keep*/ 2, );";
      Setup "let rendered: Vec<String> = visible_lines(truncated) .iter() \
      .map(render_line_text) .collect();";
      Check "assert_eq!( rendered, vec![ \"first\".to_string(), \
      \"second\".to_string(), \"… +1 line\".to_string(), ] );" ]

(* src/exec_cell/render.rs:1217 *)
let truncate_lines_middle_does_not_truncate_blank_prefixed_output_lines () =
  scenario
    [ Setup "let mut lines = vec![Line::from(\" └ start\")];";
      Act "lines.extend(std::iter::repeat_n(Line::from(\" \"), 26));";
      Act "lines.push(Line::from(\" end\"));";
      Setup "let truncated = ExecCell::truncate_lines_middle( \
      &plain_hyperlink_lines(lines.clone()), /*max_rows*/ 28, \
      /*width*/ 80, /*omitted_hint*/ None, /*ellipsis_prefix*/ None, \
      );";
      Check "assert_eq!(visible_lines(truncated), lines);" ]

(* src/exec_cell/render.rs:1234 *)
let command_display_does_not_split_long_url_token () =
  scenario
    [ Setup "let url = \
      \"http://example.com/long-url-with-dashes-wider-than-terminal-window/blah-blah-blah-text/more-gibberish-text\";";
      Setup "let call = ExecCall { call_id: \"call-id\".to_string(), \
      command: vec![\"bash\".into(), \"-lc\".into(), format!(\"echo \
      {url}\")], parsed: Vec::new(), output: None, source: \
      ExecCommandSource::UserShell, start_time: None, duration: \
      None, interactio...";
      Setup "let cell = ExecCell::new(call, /*animations_enabled*/ false);";
      Setup "let rendered: Vec<String> = cell .display_lines(/*width*/ 36) \
      .iter() .map(|line| { line.spans .iter() .map(|span| \
      span.content.as_ref()) .collect::<String>() }) .collect();";
      Check "assert_eq!( rendered.iter().filter(|line| \
      line.contains(url)).count(), 1, \"expected full URL in one \
      rendered line, got: {rendered:?}\" );" ]

(* src/exec_cell/render.rs:1268 *)
let active_command_without_animations_is_stable () =
  scenario
    [ Setup "let call = ExecCall { call_id: \"call-id\".to_string(), \
      command: vec![\"bash\".into(), \"-lc\".into(), \"echo \
      done\".into()], parsed: Vec::new(), output: None, source: \
      ExecCommandSource::Agent, start_time: Some(Instant::now()), \
      duration: None, i...";
      Setup "let cell = ExecCell::new(call, /*animations_enabled*/ false);";
      Setup "let first: Vec<String> = cell .display_lines(/*width*/ 80) \
      .iter() .map(render_line_text) .collect();";
      Setup "let second: Vec<String> = cell .display_lines(/*width*/ 80) \
      .iter() .map(render_line_text) .collect();";
      Check "assert_eq!(first, second);";
      Check "assert_eq!(first, vec![\"• Running echo done\".to_string()]);" ]

(* src/exec_cell/render.rs:1297 *)
let exploring_display_does_not_split_long_url_like_search_query () =
  scenario
    [ Setup "let url_like = \
      \"example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890/artifacts/reports/performance/summary/detail/with/a/very/long/path\";";
      Setup "let call = ExecCall { call_id: \"call-id\".to_string(), \
      command: vec![\"bash\".into(), \"-lc\".into(), \"rg \
      foo\".into()], parsed: vec![ParsedCommand::Search { cmd: \
      format!(\"rg {url_like}\"), query: Some(url_like.to_string()), \
      path: None, }], out...";
      Setup "let cell = ExecCell::new(call, /*animations_enabled*/ false);";
      Setup "let rendered: Vec<String> = cell .display_lines(/*width*/ 36) \
      .iter() .map(|line| { line.spans .iter() .map(|span| \
      span.content.as_ref()) .collect::<String>() }) .collect();";
      Check "assert_eq!( rendered .iter() .filter(|line| \
      line.contains(url_like)) .count(), 1, \"expected full URL-like \
      query in one rendered line, got: {rendered:?}\" );" ]

(* src/exec_cell/render.rs:1337 *)
let output_display_does_not_split_long_url_like_token_without_scheme () =
  scenario
    [ Setup "let url = \
      \"example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890/artifacts/reports/performance/summary/detail/session_id=abc123def456ghi789jkl012mno345pqr678\";";
      Setup "let call = ExecCall { call_id: \"call-id\".to_string(), \
      command: vec![\"bash\".into(), \"-lc\".into(), \"echo \
      done\".into()], parsed: Vec::new(), output: \
      Some(CommandOutput::new(/*exit_code*/ 0, url.to_string())), \
      source: ExecCommandSource::User...";
      Setup "let cell = ExecCell::new(call, /*animations_enabled*/ false);";
      Setup "let rendered: Vec<String> = cell .display_lines(/*width*/ 36) \
      .iter() .map(|line| { line.spans .iter() .map(|span| \
      span.content.as_ref()) .collect::<String>() }) .collect();";
      Check "assert_eq!( rendered.iter().filter(|line| \
      line.contains(url)).count(), 1, \"expected full URL-like token \
      in one rendered line, got: {rendered:?}\" );" ]

(* src/exec_cell/render.rs:1371 *)
let transcript_view_renders_wrapped_url_like_rows_without_clipping () =
  scenario
    [ Setup "let url = \
      \"https://example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890/artifacts/reports/performance/summary/detail/with/a/very/long/path/that/keeps/going/for/testing/purposes\";";
      Setup "let call = ExecCall { call_id: \"call-id\".to_string(), \
      command: vec![\"bash\".into(), \"-lc\".into(), \"echo \
      done\".into()], parsed: Vec::new(), output: \
      Some(CommandOutput::new(/*exit_code*/ 0, url.to_string())), \
      source: ExecCommandSource::Agen...";
      Setup "let cell = ExecCell::new(call, /*animations_enabled*/ false);";
      Setup "let width: u16 = 36;";
      Setup "let logical_height = cell.transcript_lines(width).len();";
      Setup "let cells: Vec<std::sync::Arc<dyn HistoryCell>> = \
      vec![std::sync::Arc::new(cell)];";
      Setup "let mut view = \
      crate::transcript_view::TranscriptView::default();";
      Act "view.set_presentation( /*detailed*/ true, \
      crate::history_cell::HistoryRenderMode::Rich, );";
      Setup "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 16);";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "view.render(area, &mut buffer, &cells);";
      Setup "let rendered = buffer .content() .chunks(usize::from(width)) \
      .map(|row| { row.iter() .map(ratatui::buffer::Cell::symbol) \
      .collect::<String>() .trim() .to_string() }) .filter(|row| \
      !row.is_empty()) .collect::<Vec<_>>();";
      Check "assert!( rendered.len() > logical_height, \"expected the \
      transcript viewport to wrap URL-like rows, got: {rendered:?}\" \
      );";
      Check "assert!( rendered.concat().contains(url), \"expected the \
      complete URL, got: {rendered:?}\" );" ]

(* ---- src/exec_cell/transcript_tests.rs ---- *)

(* src/exec_cell/transcript_tests.rs:15 *)
let completed_read () =
  scenario
    [ Setup "let command = vec![\"cat\".to_owned(), name.to_owned()];";
      Setup "let parsed = \
      codex_shell_command::parse_command::parse_command(&command);";
      Act "ExecCell::new( ExecCall { call_id: name.to_owned(), command, \
      parsed, output: Some(CommandOutput::new(/*exit_code*/ 0, \
      output.to_owned())), source: \
      CommandExecutionSource::UnifiedExecStartup, start_time: None, \
      duration: Some(Duration::fro..." ]

(* src/exec_cell/transcript_tests.rs:34 *)
let raw_grouped_history_retains_terminal_input_and_omits_reasoning () =
  scenario
    [ Setup "let mut group = completed_read(\"first.txt\", \"first \
      output\");";
      Act "group .group \
      .push_detail(Arc::from(new_reasoning_summary_block( \
      vec![\"Inspecting the next file\".to_owned()], \
      Path::new(\".\"), ) as Box<dyn HistoryCell>));";
      Act "group .group \
      .push_detail(Arc::new(new_unified_exec_interaction( Some(\"cat \
      first.txt\".to_owned()), \"continue\\n\".to_owned(), )));";
      Act "group .append_completed(completed_read(\"second.txt\", \
      \"second output\")) .expect(\"adjacent reads stay grouped\");";
      Setup "let raw = group .raw_lines() .iter() .map(Line::to_string) \
      .collect::<Vec<_>>();";
      Setup "let rich = group .transcript_lines(/*width*/ 80) .iter() \
      .map(Line::to_string) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(format!(\"Rich\\n{rich}\\n\\nRaw\\n{}\", \
      raw.join(\"\\n\")));";
      Setup "let mut earlier = completed_read(\"earlier.txt\", \"earlier \
      output\");";
      Act "earlier .group \
      .push_detail(Arc::from(new_reasoning_summary_block( \
      vec![\"Inspect the first file\".to_owned()], Path::new(\".\"), \
      ) as Box<dyn HistoryCell>));";
      Act "earlier .group \
      .push_detail(Arc::new(new_unified_exec_interaction( Some(\"cat \
      earlier.txt\".to_owned()), \"next\\n\".to_owned(), )));";
      Setup "let mut expected_raw = earlier.raw_lines();";
      Act "expected_raw.push(Line::from(\"\"));";
      Act "expected_raw.extend(group.raw_lines());";
      Setup "let mut expected_rich = \
      earlier.transcript_hyperlink_lines(/*width*/ 80);";
      Act "expected_rich.push(HyperlinkLine::from(\"\"));";
      Act "expected_rich.extend(group.transcript_hyperlink_lines(/*width*/ \
      80));";
      Act "group.prepend(earlier);";
      Check "assert_eq!(group.raw_lines(), expected_raw);";
      Check "assert_eq!( group.transcript_hyperlink_lines(/*width*/ 80), \
      expected_rich );" ]

let all_scenarios =
  [ folder_disconnect_wins_over_queued_enter ();
    suppresses_printable_quit_key_during_api_key_entry ();
    does_not_suppress_printable_quit_key_when_api_key_input_is_empty ();
    does_not_suppress_control_quit_key_during_api_key_entry ();
    does_not_suppress_when_not_in_api_key_entry ();
    buffered_enter_is_discarded_when_trust_step_becomes_active ();
    restricted_acceptance_and_cancellation_do_not_persist_trust ();
    trust_persistence_failure_keeps_trust_step_in_progress ();
    release_event_does_not_change_selection ();
    fragmented_terminal_response_cannot_grant_directory_trust ();
    renders_snapshot_for_git_repo ();
    distinct_trust_targets_remain_visible ();
    directory_change_consent_can_keep_current_directory ();
    renders_snapshot_for_remote_git_subdirectory ();
    renders_restricted_folder ();
    renders_snapshot_for_trust_error ();
    picker_wraps_paths_and_restricted_actions ();
    long_paths_keep_disclosure_and_choices_visible ();
    row_containing ();
    welcome_renders_animation_on_first_draw ();
    welcome_skips_animation_below_height_breakpoint ();
    welcome_logo_layout ();
    keeps_all_short_lines_and_chunk_boundaries_within_the_live_byte_budget ();
    switches_to_bounded_storage_after_the_byte_budget_and_preserves_split_crlf ();
    truncated_ansi_sequence_does_not_hide_the_retained_tail ();
    bounds_long_no_newline_output_and_preserves_utf8_head_and_tail ();
    retained_output_stays_within_the_live_byte_budget ();
    progress_redraws_agree_across_chunks_and_the_live_byte_limit ();
    overwritten_colors_do_not_consume_the_preview_budget ();
    long_redraw_overwrites_columns_before_abbreviating_the_row ();
    render_line_text ();
    user_shell_output_is_limited_by_screen_lines ();
    truncate_lines_middle_keeps_omitted_count_in_line_units ();
    output_lines_ellipsis_includes_transcript_hint ();
    output_lines_handles_newline_dense_output_without_materializing_every_line ();
    streamed_output_renders_head_tail_previews ();
    truncated_live_output_preview_and_transcript_snapshot ();
    powershell_skill_read_snapshot ();
    command_truncation_ellipsis_does_not_include_transcript_hint ();
    truncate_lines_middle_does_not_truncate_blank_prefixed_output_lines ();
    command_display_does_not_split_long_url_token ();
    active_command_without_animations_is_stable ();
    exploring_display_does_not_split_long_url_like_search_query ();
    output_display_does_not_split_long_url_like_token_without_scheme ();
    transcript_view_renders_wrapped_url_like_rows_without_clipping ();
    completed_read ();
    raw_grouped_history_retains_terminal_input_and_omits_reasoning () ]

(* ---- executable semantic pins ---- *)
let onboarding_trust_exec_pin =
  let module E = Codex_exec_cell_render in
  let big = String.make (E.live_command_output_max_bytes + 1) 'x' in
  let o = E.live_output_push E.live_output_new (big ^ "\n") in
  let o =
    List.fold_left
      (fun acc i ->
        E.live_output_push acc (Printf.sprintf "line-%d\n" i))
      o
      (List.init 120 (fun i -> i + 1))
  in
  E.live_output_total_lines o = 121
  && E.live_output_retained_lines o = 100
  && E.live_output_omitted o = 21
  && List.length (E.live_output_lines o) = 100
  && List.nth (E.live_output_transcript_lines o) 50
     = "\xe2\x80\xa6 +21 lines"
  && (let module O = Codex_onboarding_auth_trust in
      O.min_animation_height = 41 && O.min_animation_width = 64)
