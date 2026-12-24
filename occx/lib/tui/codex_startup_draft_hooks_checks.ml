(* Slash command aliases, startup draft layout/submission, hooks review, orchestration, preflight, presentation and recovery checks: body transcription. Upstream:
   src/slash_command.rs (5),
   src/startup_draft.rs (1),
   src/startup_draft_layout_tests.rs (3),
   src/startup_draft_submission_tests.rs (5),
   src/startup_draft_tests.rs (27),
   src/startup_hooks_review.rs (7),
   src/startup_hooks_review_layout_tests.rs (1),
   src/startup_orchestration_tests.rs (3),
   src/startup_preflight_tests.rs (5),
   src/startup_presentation_tests.rs (3),
   src/startup_recovery_tests.rs (6) at 52baeae
   (66 declarations), as ordered setup/act/check/snapshot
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

(* ---- src/slash_command.rs ---- *)

(* src/slash_command.rs:394 *)
let stop_command_is_canonical_name () =
  scenario
    [ Check "assert_eq!(SlashCommand::Stop.command(), \"stop\");" ]

(* src/slash_command.rs:399 *)
let clean_alias_parses_to_stop_command () =
  scenario
    [ Check "assert_eq!(SlashCommand::from_str(\"clean\"), \
      Ok(SlashCommand::Stop));" ]

(* src/slash_command.rs:404 *)
let pet_alias_parses_to_pets_command () =
  scenario
    [ Check "assert_eq!(SlashCommand::Pets.command(), \"pets\");";
      Check "assert_eq!(SlashCommand::from_str(\"pet\"), \
      Ok(SlashCommand::Pets));" ]

(* src/slash_command.rs:410 *)
let certain_commands_are_available_during_task () =
  scenario
    [ Check "assert!(SlashCommand::Goal.available_during_task());";
      Check "assert!(SlashCommand::Ide.available_during_task());";
      Check "assert!(SlashCommand::Title.available_during_task());";
      Check "assert!(SlashCommand::Statusline.available_during_task());";
      Check "assert!(SlashCommand::Raw.available_during_task());";
      Check "assert!(SlashCommand::Raw.available_in_side_conversation());";
      Check "assert!(SlashCommand::Raw.supports_inline_args());";
      Check "assert!(SlashCommand::App.available_during_task());" ]

(* src/slash_command.rs:422 *)
let auto_review_command_is_approve () =
  scenario
    [ Check "assert_eq!(SlashCommand::AutoReview.command(), \"approve\");";
      Check "assert_eq!( SlashCommand::from_str(\"approve\"), \
      Ok(SlashCommand::AutoReview) );" ]

(* ---- src/startup_draft.rs ---- *)

(* src/startup_draft.rs:688 *)
let submission_tests_module = "mod submission_tests;"

(* ---- src/startup_draft_layout_tests.rs ---- *)

(* src/startup_draft_layout_tests.rs:6 *)
let owned_startup_keeps_the_live_bottom_geometry () =
  scenario
    [ Setup "let mut pump = \
      crate::startup_draft::tests::quiet_startup_test_pump();";
      Act "pump.bottom_pane.set_status_line_enabled(/*enabled*/ true);";
      Act "pump.bottom_pane .set_composer_text(\"first line\\nsecond \
      line\".into(), Vec::new(), Vec::new());";
      Act "pump.bottom_pane.set_footer_hint_override(Some(vec![ (\"Waiting \
      for startup\".into(), String::new()), (\"esc\".into(), \
      \"cancel\".into()), ]));";
      Setup "let layout = OwnedStartupLayout::new(&pump);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 48, \
      /*height*/ 16, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "layout.render(area, &mut buffer);";
      Setup "let frame = (area.y..area.bottom()) .map(|y| { \
      (area.x..area.right()) .map(|x| buffer[(x, y)].symbol()) \
      .collect::<String>() }) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!( \"owned_startup_layout\", \
      format!(\"cursor={:?}\\n{frame}\", layout.cursor_pos(area)) \
      .replace(crate::version::CODEX_CLI_VERSION, \"<VERSION>\") );" ]

(* src/startup_draft_layout_tests.rs:37 *)
let new_startup_decoration_tracks_draft_and_session_action () =
  scenario
    [ Setup "let mut pump = \
      crate::startup_draft::tests::quiet_startup_test_pump();";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
      /*height*/ 32, );";
      Setup "let mut blossom_visible = Vec::new();";
      Act "for (draft, action, pending) in [ (\"\", \
      StartupDraftSessionAction::New, false), (\"\", \
      StartupDraftSessionAction::New, false), (\"\", \
      StartupDraftSessionAction::New, false), (\"\", \
      StartupDraftSessionAction::New, true), (\"\", \
      StartupDraftSessionAction::Resume, false), (\"\", \
      StartupDraftSessionAction::Fork, false), (\"\", Star...";
      Check "assert_eq!( blossom_visible, [true, true, true, false, false, \
      false, true] );" ]

(* src/startup_draft_layout_tests.rs:72 *)
let configured_welcome_opt_out_disables_blossom_and_clicks () =
  scenario
    [ Setup "use clap::Parser;";
      Setup "use codex_config::LoaderOverrides;";
      Setup "use crossterm::event::KeyModifiers;";
      Setup "use crossterm::event::MouseButton;";
      Setup "use crossterm::event::MouseEvent;";
      Setup "use crossterm::event::MouseEventKind;";
      Setup "let codex_home = tempfile::tempdir()?;";
      Setup "let cli = crate::Cli::try_parse_from([\"codex\"])?;";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
      /*height*/ 44, );";
      Setup "let click = MouseEvent { kind: \
      MouseEventKind::Down(MouseButton::Left), column: 40, row: 22, \
      modifiers: KeyModifiers::NONE, };";
      Act "for (settings, enabled) in [ (\"\", true), \
      (\"[tui]\\nanimations = false\\n\", false), \
      (\"[tui.effects]\\nwelcome = false\\n\", false), ( \
      \"[tui]\\nanimations = false\\n[tui.effects]\\nwelcome = false\\n\", \
      false, ), ] { \
      std::fs::write(codex_home.path().join(\"config.toml\"), settings)?; \
      let presentation = crate::startup_presentation...";
      Act "Ok(())" ]

(* ---- src/startup_draft_submission_tests.rs ---- *)

(* src/startup_draft_submission_tests.rs:10 *)
let startup_enter_confirms_one_visible_draft_and_escape_cancels () =
  scenario
    [ Setup "let mut pump = tests::quiet_startup_test_pump();";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Act "pump.bottom_pane.insert_str(\"keep this startup draft\");";
      Setup "let draft = pump.bottom_pane.composer_draft_snapshot();";
      Act "for _ in 0..3 { pump.handle_event(&mut tui, \
      TuiEvent::Key(KeyEvent::from(KeyCode::Enter))) .expect(\"confirm \
      startup draft\"); }";
      Check "assert!(pump.submission_pending);";
      Check "assert_eq!(pump.bottom_pane.composer_draft_snapshot(), \
      draft);";
      Act "pump.handle_event(&mut tui, \
      TuiEvent::Key(KeyEvent::from(KeyCode::Esc))) .expect(\"cancel \
      startup submission\");";
      Check "assert!(!pump.take_submission_intent());";
      Check "assert_eq!(pump.bottom_pane.composer_draft_snapshot(), \
      draft);";
      Act "pump.handle_event(&mut tui, \
      TuiEvent::Key(KeyEvent::from(KeyCode::Enter))) .expect(\"confirm \
      again\");";
      Act "pump.handle_event(&mut tui, TuiEvent::Paste(\"with more \
      text\".into())) .expect(\"edit confirmed startup draft\");";
      Check "assert!(!pump.take_submission_intent());";
      Check "assert_eq!( pump.bottom_pane.composer_text(), \"keep this \
      startup draft with more text\");";
      Setup "let draft = pump.bottom_pane.composer_draft_snapshot();";
      Act "pump.session_action = \
      StartupDraftSessionAction::NewWhileRunning;";
      Act "pump.handle_event(&mut tui, \
      TuiEvent::Key(KeyEvent::from(KeyCode::Enter))) \
      .expect(\"command-center startup stays edit-only\");";
      Check "assert!(!pump.take_submission_intent());";
      Check "assert_eq!(pump.bottom_pane.composer_draft_snapshot(), \
      draft);";
      Act "pump.bottom_pane .set_composer_text(String::new(), Vec::new(), \
      Vec::new());";
      Act "pump.events = Box::pin(futures::stream::iter(['c', \
      'd'].map(|character| { TuiEvent::Key(KeyEvent::new( \
      KeyCode::Char(character), KeyModifiers::CONTROL, )) })));";
      Act "pump.flush_pending_events(&mut tui) .await \
      .expect(\"command-center startup survives cancellation during the \
      final input drain\");" ]

(* src/startup_draft_submission_tests.rs:54 *)
let startup_submission_honors_configured_submit_binding () =
  scenario
    [ Setup "let mut pump = tests::quiet_startup_test_pump();";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Setup "let config = toml::from_str( \"[composer]\\nsubmit = \
      \\\"ctrl-x s\\\"\\n[editor]\\ninsert_newline = \
      \\\"enter\\\"\\nmove_line_start = \\\"ctrl-x a\\\"\\n\") .unwrap();";
      Setup "let keymap = \
      crate::keymap::RuntimeKeymap::from_config(&config).unwrap();";
      Act "pump.bottom_pane.set_keymap_bindings(&keymap);";
      Act "pump.key_chords = keymap.chords.clone();";
      Act "for code in [ KeyCode::Char('a'), KeyCode::Char('b'), \
      KeyCode::Enter, KeyCode::Char('c'), ] { pump.handle_event(&mut tui, \
      TuiEvent::Key(KeyEvent::from(code))) .expect(\"rebound Enter inserts \
      one newline after a paste burst\"); }";
      Act "pump.bottom_pane.flush_composer_paste_burst();";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"ab\\nc\");";
      Act "pump.bottom_pane .set_composer_text(\"draft\".into(), \
      Vec::new(), Vec::new());";
      Act "for key in [ KeyEvent::new(KeyCode::Char('x'), \
      KeyModifiers::CONTROL), KeyEvent::from(KeyCode::Char('a')), ] { \
      pump.handle_event(&mut tui, TuiEvent::Key(key)) .expect(\"configured \
      editor chord\"); }";
      Check "assert_eq!(pump.bottom_pane.composer_cursor(), 0);";
      Act "pump.handle_event(&mut tui, \
      TuiEvent::Key(KeyEvent::from(KeyCode::Enter))) .expect(\"Enter does \
      not submit\");";
      Check "assert!(!pump.submission_pending);";
      Setup "let draft = pump.bottom_pane.composer_draft_snapshot();";
      Act "for key in [ KeyEvent::new(KeyCode::Char('x'), \
      KeyModifiers::CONTROL), KeyEvent::from(KeyCode::Char('s')), ] { \
      pump.handle_event(&mut tui, TuiEvent::Key(key)) .expect(\"configured \
      submit\"); }";
      Check "assert!(pump.take_submission_intent());";
      Check "assert_eq!(pump.into_draft(), draft);" ]

(* src/startup_draft_submission_tests.rs:101 *)
let startup_submission_accepts_enter_after_paste_ambiguity_expires () =
  scenario
    [ Setup "let mut pump = tests::quiet_startup_test_pump();";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Act "for ch in \"pasted draft\".chars() { pump.handle_event(&mut \
      tui, TuiEvent::Key(KeyEvent::from(KeyCode::Char(ch)))) .unwrap(); }";
      Act "tokio::time::advance(Duration::from_millis(80)).await;";
      Act "pump.handle_event(&mut tui, TuiEvent::Draw).unwrap();";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"pasted \
      draft\");";
      Act "pump.handle_event(&mut tui, \
      TuiEvent::Key(KeyEvent::from(KeyCode::Enter))) .expect(\"defer Enter \
      inside the paste window\");";
      Check "assert!(!pump.submission_pending);";
      Act "tokio::time::advance(Duration::from_millis(50)).await;";
      Act "pump.handle_event(&mut tui, \
      TuiEvent::Key(KeyEvent::from(KeyCode::Enter))) .expect(\"confirm \
      after the ambiguous paste has finished\");";
      Check "assert!(pump.take_submission_intent());";
      Check "assert_eq!(pump.into_draft().text, \"pasted draft\");" ]

(* src/startup_draft_submission_tests.rs:122 *)
let startup_submission_redirect_to_agents_preserves_only_editable_text () =
  scenario
    [ Act "for selection in [SessionSelection::AgentsOverview, \
      SessionSelection::Exit] { ... }" ]

(* src/startup_draft_submission_tests.rs:141 *)
let startup_submission_thread_change_preserves_only_editable_text () =
  scenario
    [ Setup "let mut pump = tests::quiet_startup_test_pump();";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Act "for destination in [ codex_protocol::ThreadId::new(), \
      codex_protocol::ThreadId::new(), ] { ... }";
      Check "assert!(!pump.take_submission_intent());";
      Check "assert_eq!(pump.into_draft().text, \"retained draft\");" ]

(* ---- src/startup_draft_tests.rs ---- *)

(* src/startup_draft_tests.rs:26 *)
let startup_test_pump () =
  scenario
    [ Setup "let (tx, rx) = unbounded_channel();";
      Setup "let mut blossom = \
      crate::empty_state_animation::EmptyStateAnimation::default();";
      Act "blossom.start_fresh();";
      Setup "let header = startup_session_header(/*cwd*/ None);";
      Act "StartupDraftPump { ... }" ]

(* src/startup_draft_tests.rs:58 *)
let quiet_startup_test_pump () =
  scenario
    [ Setup "let mut pump = startup_test_pump(std::iter::empty());";
      Act "pump.events = Box::pin(futures::stream::pending());";
      Act "pump" ]

(* src/startup_draft_tests.rs:64 *)
let startup_test_pump_with_input () =
  scenario
    [ Setup "let mut pump = \
      startup_test_pump(std::iter::once(TuiEvent::Paste(text.to_string())));";
      Act "pump.events = \
      Box::pin(pump.events.chain(futures::stream::pending()));";
      Act "pump" ]

(* src/startup_draft_tests.rs:71 *)
let new_session_composer_renders_edits_before_thread_start_finishes () =
  scenario
    [ Setup "let (finish_start, started) = \
      tokio::sync::oneshot::channel();";
      Setup "let mut pump = startup_test_pump( [ TuiEvent::Paste(\"draft \
      while opening\".into()), TuiEvent::Key(KeyCode::Enter.into()), ] \
      .into_iter(), );";
      Act "pump.session_action = \
      StartupDraftSessionAction::NewWhileRunning;";
      Act "pump.events = Box::pin( pump.events \
      .chain(futures::stream::once(async move { \
      finish_start.send(()).expect(\"release thread start\"); \
      TuiEvent::Draw })) .chain(futures::stream::pending()), );";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Act "StartupDraftPump::run_during_navigation(Some(&mut pump), &mut \
      tui, started) .await .expect(\"finish thread start\");";
      Setup "let frame = tui.terminal.previous_buffer();";
      Setup "let draft_line = frame .content() \
      .chunks(usize::from(frame.area.width)) .map(|row| { row.iter() \
      .map(ratatui::buffer::Cell::symbol) .collect::<String>() }) \
      .find(|row| row.contains(\"draft while opening\")) .expect(\"the \
      typed draft was visible while thread start was pending\");";
      Snapshot "insta::assert_snapshot!(draft_line.trim(), @\"› draft \
      while opening\");";
      Check "assert_eq!(pump.take_draft().text, \"draft while opening\");";
      Check "assert!(!pump.take_submission_intent());" ]

(* src/startup_draft_tests.rs:112 *)
let failed_new_session_drains_queued_enter_before_returning_the_draft () =
  scenario
    [ Setup "let mut pump = quiet_startup_test_pump();";
      Act "pump.session_action = \
      StartupDraftSessionAction::NewWhileRunning;";
      Act "pump.bottom_pane.insert_str(\"draft for the new thread\");";
      Setup "let (enter_polled, mut enter_was_polled) = \
      tokio::sync::oneshot::channel();";
      Act "pump.events = Box::pin(futures::stream::once(async move { \
      enter_polled.send(()).expect(\"observe the queued Enter\"); \
      TuiEvent::Key(KeyCode::Enter.into()) }));";
      Setup "let (mut old_chat, _events, _rx, _ops) = \
      crate::chatwidget::tests::make_chatwidget_manual_with_sender().await;";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Act "pump.handoff_after_navigation(&mut tui, &mut old_chat, \
      /*opened_new_session*/ false) .await;";
      Check "assert_eq!(enter_was_polled.try_recv(), Ok(()));";
      Setup "let frame = tui.terminal.previous_buffer();";
      Setup "let failure_hint = frame .content() \
      .chunks(usize::from(frame.area.width)) .map(|row| { row.iter() \
      .map(ratatui::buffer::Cell::symbol) .collect::<String>() }) \
      .find(|row| row.contains(\"New conversation did not open\")) \
      .expect(\"the failure frame was painted before the handoff \
      returned\");";
      Snapshot "insta::assert_snapshot!(failure_hint.trim(), @\"New \
      conversation did not open draft kept\");";
      Check "assert_eq!( old_chat.composer_text_with_pending(), \"draft \
      for the new thread\");" ]

(* src/startup_draft_tests.rs:148 *)
let new_session_handoff_keeps_delayed_raw_paste_newline () =
  scenario
    [ Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Act "for draw_before_newline in [false, true] { ... }" ]

(* src/startup_draft_tests.rs:188 *)
let startup_draft_renders_full_empty_and_multiline_composer_frames () =
  scenario
    [ Setup "let mut snapshots = Vec::new();";
      Act "for (label, width, text, session_action) in [ (\"empty\", 48, \
      \"\", StartupDraftSessionAction::New), (\"configured\", 48, \"\", \
      StartupDraftSessionAction::New), (\"resuming\", 48, \"\", \
      StartupDraftSessionAction::Resume), ( \"forking\", 48, \"draft while \
      loading\", StartupDraftSessionAction::Fork, ), ( \"multiline\", 48, \
      \"first start...";
      Snapshot "insta::assert_snapshot!(\"startup_draft_full_frames\", \
      snapshots.join(\"\\n---\\n\"));" ]

(* src/startup_draft_tests.rs:267 *)
let ssh_fallback_renders_inline_startup () =
  scenario
    [ Setup "let pump = startup_test_pump(std::iter::empty());";
      Setup "let owned_layout = \
      super::layout::OwnedStartupLayout::new(&pump);";
      Setup "let mut frames = Vec::new();";
      Act "for prefer_inline_screen in [false, true] { ... }";
      Snapshot "insta::assert_snapshot!( \"ssh_startup\", frames \
      .join(\"\\n---\\n\") .replace(crate::version::CODEX_CLI_VERSION, \
      \"<VERSION>\") );" ]

(* src/startup_draft_tests.rs:324 *)
let startup_draft_clears_loading_status_when_starting_fresh () =
  scenario
    [ Setup "let mut snapshots = Vec::new();";
      Setup "let render_frame = |pump: &StartupDraftPump| { ... } ;";
      Act "for (label, initial_screen, session_action) in [ ( \"resume \
      lookup fallback\", StartupDraftInitialScreen::Composer, \
      StartupDraftSessionAction::Resume, ), ( \"fork lookup fallback\", \
      StartupDraftInitialScreen::Composer, \
      StartupDraftSessionAction::Fork, ), ( \"resume picker \
      cancellation\", StartupDraftInitialScreen::Session...";
      Snapshot "insta::assert_snapshot!( \
      \"startup_draft_fresh_session_transitions\", \
      snapshots.join(\"\\n---\\n\") );" ]

(* src/startup_draft_tests.rs:413 *)
let first_startup_frame_caps_the_draft_without_resizing_the_viewport () =
  scenario
    [ Setup "use ratatui::layout::Size;";
      Setup "use ratatui::style::Color;";
      Setup "let size = Size::new(/*width*/ 164, /*height*/ 57);";
      Setup "let draft = format!(\"{}last startup word\", \"draft \
      \".repeat(15));";
      Setup "let colors = crate::terminal_probe::DefaultColors { fg: (225, \
      225, 225), bg: (32, 37, 49), };";
      Act "crate::terminal_palette::with_test_default_colors(colors, || { \
      let composer_bg = crate::style::user_message_bg(colors.bg); let mut \
      snapshots = Vec::new(); for (mode, owned) in [(\"inline\", false), \
      (\"owned\", true)] { let mut tui = \
      crate::tui::test_support::make_test_tui_with_size(size)?; \
      tui.terminal.ambiguous_width =..." ]

(* src/startup_draft_tests.rs:487 *)
let startup_draft_hydrates_its_header_without_moving_the_composer () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"create \
      temporary Codex home\");";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(codex_home.path().to_path_buf()) .build() .await \
      .expect(\"build startup configuration\");";
      Setup "let mut pump = startup_test_pump(std::iter::empty());";
      Setup "let width = 80;";
      Setup "let initial_height = startup_draft_renderable(&pump.header, \
      &pump.bottom_pane, pump.session_action) .desired_height(width);";
      Check "assert_eq!(pump.header.raw_lines()[2].to_string(), \
      \"directory: loading\");";
      Act "pump.apply_settings( \
      &crate::test_support::client_settings(&config), \
      config.cwd.as_path(), );";
      Setup "let expected_directory = \
      crate::history_cell::SessionHeaderHistoryCell::format_directory_inner( \
      config.cwd.as_path(), /*max_width*/ None, );";
      Check "assert_eq!( pump.header.raw_lines()[2].to_string(), \
      format!(\"directory: {expected_directory}\") );";
      Check "assert_eq!( startup_draft_renderable(&pump.header, \
      &pump.bottom_pane, pump.session_action) .desired_height(width), \
      initial_height );" ]

(* src/startup_draft_tests.rs:521 *)
let startup_draft_preserves_literal_text_without_popups_or_startup_actions () =
  scenario
    [ Setup "let mut pump = startup_test_pump(std::iter::empty());";
      Act "for character in \"/quit @src $skill /tmp/image.png\".chars() { \
      handle_startup_draft_key( &mut pump.bottom_pane, \
      KeyEvent::new(KeyCode::Char(character), KeyModifiers::NONE), ) \
      .expect(\"preserve literal startup text\"); }";
      Act "pump.bottom_pane.flush_composer_paste_burst();";
      Setup "let expected = \"/quit @src $skill /tmp/image.png\";";
      Check "assert_eq!(pump.bottom_pane.composer_text(), expected);";
      Act "for key in [ KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE), \
      KeyEvent::new_with_kind(KeyCode::Enter, KeyModifiers::NONE, \
      KeyEventKind::Repeat), KeyEvent::new(KeyCode::Tab, \
      KeyModifiers::NONE), KeyEvent::new(KeyCode::Char('v'), \
      KeyModifiers::CONTROL), KeyEvent::new(KeyCode::Char('v'), \
      KeyModifiers::ALT), KeyEvent:...";
      Check "assert_eq!(pump.bottom_pane.composer_text(), expected);";
      Check "assert!(pump.bottom_pane.composer_local_images().is_empty());";
      Check "assert!(pump.bottom_pane.no_modal_or_popup_active());";
      Check "assert!(pump.app_event_rx.try_recv().is_err());" ]

(* src/startup_draft_tests.rs:556 *)
let startup_draft_preserves_control_cancellation_and_forward_deletion () =
  scenario
    [ Setup "let mut pump = startup_test_pump(std::iter::empty());";
      Act "for character in \"abc\".chars() { handle_startup_draft_key( \
      &mut pump.bottom_pane, KeyEvent::new(KeyCode::Char(character), \
      KeyModifiers::NONE), ) .expect(\"buffer startup text before \
      Ctrl+D\"); }";
      Check "assert!(pump.bottom_pane.is_in_paste_burst());";
      Act "handle_startup_draft_key( &mut pump.bottom_pane, \
      KeyEvent::new(KeyCode::Left, KeyModifiers::NONE), ) .expect(\"move \
      inside the startup draft\");";
      Act "handle_startup_draft_key( &mut pump.bottom_pane, \
      KeyEvent::new(KeyCode::Char('d'), KeyModifiers::CONTROL), ) \
      .expect(\"delete the character under the cursor\");";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"ab\");";
      Setup "let ctrl_c = KeyEvent::new(KeyCode::Char('c'), \
      KeyModifiers::CONTROL);";
      Act "handle_startup_draft_key(&mut pump.bottom_pane, ctrl_c) \
      .expect(\"clear nonempty startup draft before cancelling\");";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"\");";
      Act "handle_startup_draft_key( &mut pump.bottom_pane, \
      KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE), ) \
      .expect(\"hold a startup character before cancellation\");";
      Act "handle_startup_draft_key(&mut pump.bottom_pane, ctrl_c) \
      .expect(\"clear the held character instead of cancelling startup\");";
      Act "for key in [ ctrl_c, KeyEvent::new(KeyCode::Char('\\u{3}'), \
      KeyModifiers::NONE), KeyEvent::new(KeyCode::Char('\\u{4}'), \
      KeyModifiers::NONE), ] { ... }" ]

(* src/startup_draft_tests.rs:603 *)
let startup_draft_preserves_multiline_editing_without_submitting () =
  scenario
    [ Setup "let mut pump = startup_test_pump(std::iter::empty());";
      Act "pump.bottom_pane.insert_str(\"first\");";
      Act "for key in [ KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::SHIFT), KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::ALT), KeyEvent::new(KeyCode::Char('j'), \
      KeyModifiers::CONTROL), KeyEvent::new(KeyCode::Char('\\n'), \
      KeyModifiers::NONE), ] { ... }";
      Act "pump.bottom_pane.flush_composer_paste_burst();";
      Act "handle_startup_draft_key( &mut pump.bottom_pane, \
      KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE), ) \
      .expect(\"ignore startup submission\");";
      Act "pump.bottom_pane.insert_str(\"second\");";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \
      \"first\\n\\n\\n\\nsecond\");";
      Check "assert!(pump.app_event_rx.try_recv().is_err());" ]

(* src/startup_draft_tests.rs:628 *)
let startup_draft_preserves_non_bracketed_multiline_pastes_without_submitting () =
  scenario
    [ Setup "let payload = \"有几个问题:\\n问:\\nfirst line\\n\\nsecond \
      line\\nthird line\";";
      Setup "let events = payload.chars().map(|character| { \
      TuiEvent::Key(KeyEvent::new( if character == '\\n' { KeyCode::Enter \
      } else { KeyCode::Char(character) }, KeyModifiers::NONE, )) });";
      Setup "let mut pump = startup_test_pump(events);";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Act "pump.flush_pending_events(&mut tui) .await .expect(\"preserve \
      multiline non-bracketed paste\");";
      Check "assert!(!pump.submission_pending);";
      Check "assert_eq!(pump.bottom_pane.composer_text(), payload);";
      Check "assert!(pump.app_event_rx.try_recv().is_err());";
      Act "pump.handle_event( &mut tui, \
      TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)), ) \
      .expect(\"ignore standalone Enter after the paste finishes\");";
      Check "assert_eq!(pump.bottom_pane.composer_text(), payload);";
      Check "assert!(pump.app_event_rx.try_recv().is_err());" ]

(* src/startup_draft_tests.rs:661 *)
let startup_draft_preserves_deferred_paste_newlines_across_handoff () =
  scenario
    [ Setup "let (event_tx, event_rx) = unbounded_channel();";
      Setup "let mut pump = startup_test_pump(std::iter::empty());";
      Act "pump.events = \
      Box::pin(tokio_stream::wrappers::UnboundedReceiverStream::new( \
      event_rx, ));";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Act "for character in \"first line\".chars() { pump.handle_event( \
      &mut tui, TuiEvent::Key(KeyEvent::new(KeyCode::Char(character), \
      KeyModifiers::NONE)), ) .expect(\"buffer the first non-bracketed \
      paste line\"); }";
      Act "pump.handle_event( &mut tui, \
      TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)), ) \
      .expect(\"defer an ambiguous paste newline\");";
      Check "assert!(pump.pending_paste_newline.is_some());";
      Setup "let continuation = tokio::spawn(async move { \
      tokio::time::sleep(std::time::Duration::from_millis(/*millis*/ \
      10)).await; event_tx .send(TuiEvent::Key(KeyEvent::new( \
      KeyCode::Char('s'), KeyModifiers::NONE, ))) .expect(\"continue the \
      paste during handoff\"); });";
      Act "pump.flush_pending_paste_newline(&mut tui) .await \
      .expect(\"finish the deferred paste before startup handoff\");";
      Act "continuation.await.expect(\"join the paste continuation\");";
      Check "assert_eq!(pump.into_draft().text, \"first line\\ns\");" ]

(* src/startup_draft_tests.rs:701 *)
let startup_draft_does_not_turn_a_standalone_enter_into_a_newline_at_handoff () =
  scenario
    [ Setup "let (_event_tx, event_rx) = unbounded_channel();";
      Setup "let mut pump = startup_test_pump(std::iter::empty());";
      Act "pump.events = \
      Box::pin(tokio_stream::wrappers::UnboundedReceiverStream::new( \
      event_rx, ));";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Act "for character in \"first line\".chars() { pump.handle_event( \
      &mut tui, TuiEvent::Key(KeyEvent::new(KeyCode::Char(character), \
      KeyModifiers::NONE)), ) .expect(\"buffer startup typing\"); }";
      Act "pump.handle_event( &mut tui, \
      TuiEvent::Key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)), ) \
      .expect(\"keep standalone startup Enter provisional\");";
      Check "assert!(pump.pending_paste_newline.is_some());";
      Act "pump.flush_pending_paste_newline(&mut tui) .await \
      .expect(\"discard standalone Enter after its lookahead expires\");";
      Check "assert_eq!(pump.into_draft().text, \"first line\");" ]

(* src/startup_draft_tests.rs:731 *)
let startup_draft_allows_local_editor_shortcuts_without_startup_actions () =
  scenario
    [ Setup "let mut pump = startup_test_pump(std::iter::empty());";
      Act "pump.bottom_pane.insert_str(\"first second\");";
      Act "for (key, expected_cursor) in [ ( \
      KeyEvent::new(KeyCode::Char('b'), KeyModifiers::ALT), \"first \
      \".len(), ), (KeyEvent::new(KeyCode::Char('a'), \
      KeyModifiers::CONTROL), 0), ( KeyEvent::new(KeyCode::Char('e'), \
      KeyModifiers::CONTROL), \"first second\".len(), ), ] { ... }";
      Act "handle_startup_draft_key( &mut pump.bottom_pane, \
      KeyEvent::new(KeyCode::Char('w'), KeyModifiers::CONTROL), ) \
      .expect(\"delete the previous word\");";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"first \");";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Setup "let editor = Arc::make_mut(&mut keymap.editor);";
      Act "editor.move_line_start = \
      vec![crate::key_hint::ctrl(KeyCode::Char('z'))];";
      Act "editor.move_line_end = \
      vec![crate::key_hint::ctrl(KeyCode::Char('v'))];";
      Act "editor.move_left = \
      vec![crate::key_hint::ctrl(KeyCode::Char('s'))];";
      Act "editor.insert_newline = \
      vec![crate::key_hint::plain(KeyCode::Enter)];";
      Act "keymap.composer.submit = \
      vec![crate::key_hint::ctrl(KeyCode::Char('s'))];";
      Act "pump.bottom_pane.set_keymap_bindings(&keymap);";
      Act "handle_startup_draft_key( &mut pump.bottom_pane, \
      KeyEvent::new(KeyCode::Char('z'), KeyModifiers::CONTROL), ) \
      .expect(\"use a configured editor movement\");";
      Check "assert_eq!(pump.bottom_pane.composer_cursor(), 0);";
      Act "handle_startup_draft_key( &mut pump.bottom_pane, \
      KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE), ) .expect(\"honor \
      Enter rebound to local newline editing\");";
      Check "assert_eq!(pump.bottom_pane.composer_cursor(), 1);";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"\\nfirst \");";
      Act "for key in [ KeyEvent::new(KeyCode::Char('v'), \
      KeyModifiers::CONTROL), KeyEvent::new(KeyCode::Char('\\u{16}'), \
      KeyModifiers::NONE), KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL), KeyEvent::new(KeyCode::Char('\\u{12}'), \
      KeyModifiers::NONE), KeyEvent::new(KeyCode::Char('s'), \
      KeyModifiers::CONTROL), KeyEvent::...";
      Act "keymap.composer.submit = \
      vec![crate::key_hint::plain(KeyCode::Char('s'))];";
      Act "keymap.composer.queue = \
      vec![crate::key_hint::plain(KeyCode::Char('q'))];";
      Act "keymap.composer.history_search_previous = \
      vec![crate::key_hint::plain(KeyCode::Char('r'))];";
      Act "pump.bottom_pane.set_keymap_bindings(&keymap);";
      Act "for character in ['s', 'q', 'r'] { handle_startup_draft_key( \
      &mut pump.bottom_pane, KeyEvent::new(KeyCode::Char(character), \
      KeyModifiers::NONE), ) .expect(\"ignore configured plain composer \
      actions\"); }";
      Check "assert_eq!(pump.bottom_pane.composer_cursor(), 1);";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"\\nfirst \");";
      Check "assert!(pump.app_event_rx.try_recv().is_err());" ]

(* src/startup_draft_tests.rs:809 *)
let startup_draft_preserves_windows_altgr_text_input () =
  scenario
    [ Setup "let mut pump = startup_test_pump(std::iter::empty());";
      Act "pump.bottom_pane.insert_str(\"first\");";
      Act "pump.pending_paste_newline = Some((tokio::time::Instant::now(), \
      \"\\n\".to_string()));";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Act "pump.handle_event( &mut tui, TuiEvent::Key(KeyEvent::new( \
      KeyCode::Char('@'), KeyModifiers::CONTROL | KeyModifiers::ALT, )), ) \
      .expect(\"preserve printable AltGr input\");";
      Act "pump.bottom_pane.flush_composer_paste_burst();";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"first\\n@\");" ]

(* src/startup_draft_tests.rs:827 *)
let startup_draft_applies_paste_burst_preferences_without_losing_buffered_input () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"create \
      temporary Codex home\");";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(codex_home.path().to_path_buf()) .build() .await \
      .expect(\"build startup configuration\");";
      Setup "let mut settings = \
      crate::test_support::client_settings(&config);";
      Setup "let mut pump = startup_test_pump(std::iter::empty());";
      Act "handle_startup_draft_key( &mut pump.bottom_pane, \
      KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE), ) \
      .expect(\"buffer input before startup configuration loads\");";
      Check "assert!(pump.bottom_pane.is_in_paste_burst());";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"\");";
      Act "settings.tui.disable_paste_burst = Some(true);";
      Act "pump.apply_settings(&settings, config.cwd.as_path());";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"a\");";
      Check "assert!(!pump.bottom_pane.is_in_paste_burst());";
      Act "handle_startup_draft_key( &mut pump.bottom_pane, \
      KeyEvent::new(KeyCode::Char('b'), KeyModifiers::NONE), ) \
      .expect(\"insert text immediately when paste detection is \
      disabled\");";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"ab\");";
      Check "assert!(!pump.bottom_pane.is_in_paste_burst());";
      Act "settings.tui.disable_paste_burst = Some(false);";
      Act "pump.apply_settings(&settings, config.cwd.as_path());";
      Act "handle_startup_draft_key( &mut pump.bottom_pane, \
      KeyEvent::new(KeyCode::Char('c'), KeyModifiers::NONE), ) \
      .expect(\"restore paste detection after a later configuration \
      change\");";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"ab\");";
      Check "assert!(pump.bottom_pane.is_in_paste_burst());";
      Act "settings.tui.disable_paste_burst = Some(true);";
      Act "pump.apply_settings(&settings, config.cwd.as_path());";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"abc\");";
      Check "assert!(!pump.bottom_pane.is_in_paste_burst());";
      Check "assert!(pump.app_event_rx.try_recv().is_err());" ]

(* src/startup_draft_tests.rs:876 *)
let startup_draft_applies_super_editor_keymap_without_inserting_pending_newline () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"create \
      temporary Codex home\");";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(codex_home.path().to_path_buf()) .build() .await \
      .expect(\"build startup configuration\");";
      Setup "let mut settings = \
      crate::test_support::client_settings(&config);";
      Act "settings.tui.vim_mode_default = true;";
      Act "settings.tui.keymap.editor.move_line_start = \
      Some(codex_config::types::KeybindingsSpec::One( \
      codex_config::types::KeybindingSpec(\"super-z\".to_string()), ));";
      Setup "let mut pump = startup_test_pump(std::iter::empty());";
      Act "pump.bottom_pane.insert_str(\"draft\");";
      Act "pump.apply_settings(&settings, config.cwd.as_path());";
      Check "assert!(!pump.bottom_pane.composer_is_vim_enabled());";
      Act "handle_startup_draft_key( &mut pump.bottom_pane, \
      KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE), ) \
      .expect(\"insert ordinary text despite the configured Vim mode\");";
      Act "pump.bottom_pane.flush_composer_paste_burst();";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"draftx\");";
      Act "pump.pending_paste_newline = Some((tokio::time::Instant::now(), \
      \"\\n\".to_string()));";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Act "pump.handle_event( &mut tui, \
      TuiEvent::Key(KeyEvent::new(KeyCode::Char('z'), \
      KeyModifiers::SUPER)), ) .expect(\"honor a configured safe editor \
      shortcut\");";
      Act "pump.bottom_pane.flush_composer_paste_burst();";
      Check "assert_eq!(pump.bottom_pane.composer_cursor(), 0);";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"draftx\");";
      Act "settings.tui.keymap.composer.history_search_previous = \
      Some(codex_config::types::KeybindingsSpec::One( \
      codex_config::types::KeybindingSpec(\"f12 h\".into()), ));";
      Act "settings.tui.keymap.editor.move_line_end = \
      Some(codex_config::types::KeybindingsSpec::One( \
      codex_config::types::KeybindingSpec(\"f12 e\".into()), ));";
      Act "pump.apply_settings(&settings, config.cwd.as_path());";
      Act "tokio::time::pause();";
      Act "pump.handle_event(&mut tui, \
      TuiEvent::Key(KeyCode::F(12).into())) .expect(\"begin startup \
      chord\");";
      Act "tokio::time::advance(crate::keymap::CHORD_REVEAL_DELAY).await;";
      Act "pump.handle_event(&mut tui, TuiEvent::Draw) .expect(\"show \
      startup-safe actions\");";
      Setup "let mut panel = \
      Buffer::empty(tui.shortcut_hud_area.expect(\"startup shortcut \
      guide\"));";
      Act "for pos in panel.area.positions() { panel[pos] = \
      tui.terminal.previous_buffer()[pos].clone(); }";
      Setup "let text = panel .content() \
      .chunks(usize::from(panel.area.width)) .map(|row| { row.iter() \
      .map(ratatui::buffer::Cell::symbol) .collect::<String>() .trim_end() \
      .to_owned() }) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(\"startup_draft_safe_chord_guide\", \
      text);";
      Act "pump.handle_event(&mut tui, \
      TuiEvent::Key(KeyCode::Char('e').into())) .expect(\"complete startup \
      editor chord\");";
      Check "assert_eq!(pump.bottom_pane.composer_cursor(), \
      \"draftx\".len());";
      Act "tokio::time::resume();";
      Act "pump.handle_event(&mut tui, \
      TuiEvent::Key(KeyEvent::from(KeyCode::Enter))) .expect(\"confirm \
      draft\");";
      Act "pump.apply_settings(&settings, config.cwd.as_path());";
      Check "assert!(pump.submission_pending);";
      Act "settings.tui.keymap.composer.submit = \
      Some(codex_config::types::KeybindingsSpec::Many(Vec::new()));";
      Act "pump.apply_settings(&settings, config.cwd.as_path());";
      Check "assert!(!pump.submission_pending);";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"draftx\");" ]

(* src/startup_draft_tests.rs:956 *)
let startup_draft_waits_for_onboarding_before_accepting_input () =
  scenario
    [ Setup "let mut composer_pump = \
      startup_test_pump(std::iter::empty());";
      Setup "let mut composer_tui = \
      crate::tui::test_support::make_test_tui().expect(\"create composer \
      test terminal\");";
      Act "composer_pump .redraw_if_visible(&mut composer_tui) \
      .expect(\"draw the composer when no protected screen is expected\");";
      Check "assert!(!composer_tui.terminal.viewport_area.is_empty());";
      Act "drop(composer_tui);";
      Setup "let mut pump = startup_test_pump( [ \
      TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), \
      KeyModifiers::NONE)), TuiEvent::Paste(\"not a draft\".to_string()), \
      TuiEvent::Draw, ] .into_iter(), );";
      Setup "let codex_home = tempfile::tempdir().expect(\"create an \
      existing custom Codex home\");";
      Act "std::fs::write(codex_home.path().join(\"history.jsonl\"), \"\") \
      .expect(\"create existing startup history\");";
      Setup "let system_config_path = \
      codex_utils_absolute_path::AbsolutePathBuf::from_absolute_path( \
      codex_home.path().join(\"system.toml\"), ) .expect(\"resolve missing \
      system configuration\");";
      Act "pump.initial_screen = if \
      crate::startup_preflight::should_delay_startup_composer_for_first_login( \
      codex_home.path(), Ok(system_config_path), || Ok(false), |name| \
      (name == \"CODEX_HOME\").then(|| \
      codex_home.path().as_os_str().to_os_string()), ) { ... } else { \
      StartupDraftInitialScreen::Composer };";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Act "pump.redraw_if_visible(&mut tui) .expect(\"keep the composer \
      hidden until onboarding finishes\");";
      Act "pump.flush_pending_events(&mut tui) .await .expect(\"ignore \
      input before onboarding owns the screen\");";
      Check "assert!(pump.bottom_pane.composer_is_empty());";
      Check "assert!(tui.terminal.viewport_area.is_empty());";
      Setup "let hidden_area = tui.terminal.viewport_area;";
      Setup "let mut frames = format!( \"before onboarding: hidden ({}x{} \
      viewport)\", hidden_area.width, hidden_area.height );";
      Act "pump.show(&mut tui) .expect(\"show the composer after \
      onboarding finishes\");";
      Check "assert!(!tui.terminal.viewport_area.is_empty());";
      Setup "let area = tui.terminal.viewport_area;";
      Setup "let renderable = startup_draft_renderable(&pump.header, \
      &pump.bottom_pane, pump.session_action);";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "renderable.render(area, &mut buffer);";
      Setup "let visible_frame = (area.top()..area.bottom()) .map(|row| { \
      (area.left()..area.right()) .map(|column| buffer[(column, \
      row)].symbol()) .collect::<String>() .trim_end() .to_string() }) \
      .collect::<Vec<_>>() .join(\"\\n\") \
      .replace(crate::version::CODEX_CLI_VERSION, \"<VERSION>\");";
      Act "drop(renderable);";
      Act "frames.push_str(&format!(\"\\n---\\nafter \
      onboarding:\\n{visible_frame}\"));";
      Snapshot "insta::assert_snapshot!(\"startup_draft_onboarding_transition\", \
      frames);";
      Act "pump.handle_event( &mut tui, \
      TuiEvent::Key(KeyEvent::new(KeyCode::Char('y'), \
      KeyModifiers::NONE)), ) .expect(\"edit the composer after onboarding \
      finishes\");";
      Act "pump.bottom_pane.flush_composer_paste_burst();";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"y\");" ]

(* src/startup_draft_tests.rs:1038 *)
let startup_draft_allows_cancellation_before_onboarding_appears () =
  scenario
    [ Act "for character in ['c', 'd'] { ... }" ]

(* src/startup_draft_tests.rs:1056 *)
let startup_draft_waits_for_session_picker_before_accepting_input () =
  scenario
    [ Setup "let mut pump = startup_test_pump( [ \
      TuiEvent::Key(KeyEvent::new(KeyCode::Char('x'), \
      KeyModifiers::NONE)), TuiEvent::Paste(\"not a draft\".to_string()), \
      TuiEvent::Draw, ] .into_iter(), );";
      Act "pump.initial_screen = StartupDraftInitialScreen::SessionPicker;";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Act "pump.flush_pending_events(&mut tui) .await .expect(\"ignore \
      input before the session picker owns the screen\");";
      Check "assert!(pump.bottom_pane.composer_is_empty());";
      Check "assert!(tui.terminal.viewport_area.is_empty());";
      Act "pump.show(&mut tui) .expect(\"show the composer after a session \
      is selected\");";
      Check "assert!(!tui.terminal.viewport_area.is_empty());";
      Act "pump.handle_event( &mut tui, \
      TuiEvent::Key(KeyEvent::new(KeyCode::Char('y'), \
      KeyModifiers::NONE)), ) .expect(\"edit the composer after the \
      session picker exits\");";
      Act "pump.bottom_pane.flush_composer_paste_burst();";
      Check "assert_eq!(pump.bottom_pane.composer_text(), \"y\");";
      Setup "let ctrl_c = TuiEvent::Key(KeyEvent::new(KeyCode::Char('c'), \
      KeyModifiers::CONTROL));";
      Act "pump.handle_event(&mut tui, ctrl_c.clone()) .expect(\"clear the \
      visible startup draft before cancelling\");";
      Check "assert!(pump.bottom_pane.composer_is_empty());";
      Setup "let error = pump .handle_event(&mut tui, ctrl_c) \
      .expect_err(\"cancel the visible startup composer\");";
      Check "assert!(super::StartupCancelled::matches(&error));" ]

(* src/startup_draft_tests.rs:1096 *)
let startup_draft_allows_cancellation_before_session_picker_appears () =
  scenario
    [ Setup "let mut pump = \
      startup_test_pump(std::iter::once(TuiEvent::Key(KeyEvent::new( \
      KeyCode::Char('c'), KeyModifiers::CONTROL, ))));";
      Act "pump.initial_screen = StartupDraftInitialScreen::SessionPicker;";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Setup "let error = pump .flush_pending_events(&mut tui) .await \
      .expect_err(\"cancel startup before the session picker appears\");";
      Check "assert!(super::StartupCancelled::matches(&error));" ]

(* src/startup_draft_tests.rs:1112 *)
let startup_draft_flushes_large_event_backlogs_without_submitting_or_retaining_app_events () =
  scenario
    [ Setup "let events = (0..=1024).map(|_| TuiEvent::Draw).chain([ \
      TuiEvent::Key(KeyEvent::new(KeyCode::Char('!'), \
      KeyModifiers::NONE)), TuiEvent::Key(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE)), TuiEvent::Paste(\"\\u{1b}[31m last\\r\\nline \
      \".to_string()), TuiEvent::Key(KeyEvent::new(KeyCode::Char('@'), \
      KeyModifiers::NONE))...";
      Setup "let mut pump = startup_test_pump(events);";
      Act "pump.bottom_pane.insert_str(\"trusted\");";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Act "pump.flush_pending_events(&mut tui) .await .expect(\"flush safe \
      startup input\");";
      Check "assert!(pump.app_event_rx.try_recv().is_err());";
      Setup "let draft = pump.into_draft();";
      Check "assert_eq!(draft.text, \"trusted! last\\nline @s\");";
      Check "assert_eq!(draft.cursor, draft.text.len() - 1);";
      Check "assert!(draft.local_images.is_empty());" ]

(* src/startup_draft_tests.rs:1136 *)
let startup_draft_preserves_large_pastes_without_attaching_images () =
  scenario
    [ Setup "let pasted = \"x\".repeat(/*n*/ 1_100);";
      Setup "let mut pump = \
      startup_test_pump(std::iter::once(TuiEvent::Paste(pasted.clone())));";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui().expect(\"create test \
      terminal\");";
      Act "pump.flush_pending_events(&mut tui) .await .expect(\"preserve \
      large startup paste\");";
      Setup "let draft = pump.into_draft();";
      Check "assert_eq!(draft.pending_pastes, vec![(draft.text.clone(), \
      pasted)]);";
      Check "assert_eq!(draft.cursor, draft.text.len());";
      Check "assert!(draft.local_images.is_empty());" ]

(* ---- src/startup_hooks_review.rs ---- *)

(* src/startup_hooks_review.rs:443 *)
let bypass_hook_trust_suppresses_startup_review () =
  scenario
    [ Check "assert!(!review_is_needed(/*bypass_hook_trust*/ true, \
      &entry()));" ]

(* src/startup_hooks_review.rs:448 *)
let untrusted_hooks_need_review_without_bypass () =
  scenario
    [ Check "assert!(review_is_needed(/*bypass_hook_trust*/ false, \
      &entry()));" ]

(* src/startup_hooks_review.rs:453 *)
let fragmented_terminal_response_cannot_grant_startup_hook_trust () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let keymap = RuntimeKeymap::defaults();";
      Setup "let mut view = selection_view( &entry(), /*trust_all_error*/ \
      None, /*trusting_all*/ false, AppEventSender::new(tx_raw), &keymap, \
      );";
      Act "// A delayed OSC reply can lose its escape prefix in the \
      protected-screen input drain. for character in \
      \"20;rgb:2222/ffff/ffff\".chars() { \
      view.handle_key_event(KeyEvent::new(KeyCode::Char(character), \
      KeyModifiers::NONE)); assert_ne!( selected_choice(&mut view), \
      Some(StartupHooksReviewSelection::TrustAllAndContinue)...";
      Check "assert_eq!(view.selected_index(), Some(1));";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!( selected_choice(&mut view), \
      Some(StartupHooksReviewSelection::TrustAllAndContinue) );" ]

(* src/startup_hooks_review.rs:482 *)
let non_trust_startup_hook_shortcuts_remain_immediate () =
  scenario
    [ Setup "let keymap = RuntimeKeymap::defaults();";
      Act "for (shortcut, expected) in [ ('1', \
      StartupHooksReviewSelection::ReviewHooks), ('3', \
      StartupHooksReviewSelection::ContinueWithoutTrusting), ] { ... }" ]

(* src/startup_hooks_review.rs:503 *)
let renders_prompt () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let keymap = RuntimeKeymap::defaults();";
      Setup "let view = selection_view( &entry(), /*trust_all_error*/ \
      None, /*trusting_all*/ false, AppEventSender::new(tx_raw), &keymap, \
      );";
      Snapshot "assert_snapshot!( \"startup_hooks_review_prompt\", \
      render_lines(&view, /*width*/ 40) );" ]

(* src/startup_hooks_review.rs:521 *)
let renders_prompt_with_trust_error () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let keymap = RuntimeKeymap::defaults();";
      Setup "let view = selection_view( &entry(), Some( \"Failed to trust \
      hooks: config/batchWrite failed in TUI: Invalid configuration: \
      features.fast_mode=true is not supported; allowed set \
      [fast_mode=false]\", ), /*trusting_all*/ false, \
      AppEventSender::new(tx_raw), &keymap, );";
      Snapshot "assert_snapshot!( \
      \"startup_hooks_review_prompt_with_trust_error\", \
      render_lines(&view, /*width*/ 62) );" ]

(* src/startup_hooks_review.rs:541 *)
let picker_progress_blocks_selection () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut view = selection_view( &entry(), /*trust_all_error*/ \
      None, /*trusting_all*/ true, AppEventSender::new(tx_raw), \
      &RuntimeKeymap::defaults(), );";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!(selected_choice(&mut view), None);";
      Snapshot "assert_snapshot!( \"startup_hooks_picker_progress_40\", \
      render_lines(&view, /*width*/ 40) );" ]

(* ---- src/startup_hooks_review_layout_tests.rs ---- *)

(* src/startup_hooks_review_layout_tests.rs:13 *)
let physical_ctrl_c_cannot_confirm_startup_hook_trust_through_layout_binding () =
  scenario
    [ Setup "let ambiguous = toml::from_str(\"[list]\\naccept = \
      'ctrl-с'\").unwrap();";
      Check "assert!(RuntimeKeymap::from_config(&ambiguous).is_err());";
      Setup "let config = toml::from_str(\"[list]\\naccept = \
      'alt-y'\").unwrap();";
      Setup "let keymap = RuntimeKeymap::from_config(&config).unwrap();";
      Act "for (code, base_layout, modifiers, expected) in [ ( 'с', \
      Some(('c', KeyModifiers::CONTROL)), KeyModifiers::CONTROL, \
      Some(StartupHooksReviewSelection::ContinueWithoutTrusting), ), ('с', \
      None, KeyModifiers::CONTROL, None), ( 'y', None, KeyModifiers::ALT, \
      Some(StartupHooksReviewSelection::TrustAllAndContinue), ), ( 'c'..." ]

(* ---- src/startup_orchestration_tests.rs ---- *)

(* src/startup_orchestration_tests.rs:15 *)
let websocket_credentials_and_payloads_are_not_recorded_even_at_trace () =
  scenario
    [ Setup "static RECORDED: Mutex<Vec<u8>> = Mutex::new(Vec::new());";
      Act "for apply_filter in [false, true] { ... }" ]

(* src/startup_orchestration_tests.rs:16 *)
let recorded = "static RECORDED: Mutex<Vec<u8>> = Mutex::new(Vec::new())"

(* src/startup_orchestration_tests.rs:64 *)
let embedded_override_classification_needs_no_wizard_auth () =
  scenario
    [ Setup "let overrides = [(\"web_search\".into(), \
      toml::Value::String(\"live\".into()))];";
      Setup "let excluded = |kv: &[_]| { daemon_startup::config_exclusion( \
      kv, &LoaderOverrides::default(), /*strict_config*/ false, \
      /*bypass_hook_trust*/ false, ) .is_some() };";
      Setup "let mut eligibility = DaemonEligibility { excluded: \
      excluded(&overrides), overrides_block_discovery: \
      excluded(&overrides) && !excluded(&[]), \
      overrides_may_block_auto_start: false, wizard_possible: false, };";
      Check "assert_eq!(eligibility.override_label(\"in_process\"), \
      \"discovery_only\");";
      Act "eligibility.overrides_may_block_auto_start = true;";
      Check "assert_eq!(eligibility.override_label(\"in_process\"), \
      \"auto_start\");";
      Act "eligibility.wizard_possible = true;";
      Check "assert!(!eligibility.needs_wizard_auth());";
      Check "assert_eq!( eligibility.override_label(\"in_process\"), \
      \"auto_start_unknown\");";
      Check "assert_eq!(eligibility.override_label(\"unconfirmed\"), \
      \"none\");" ]

(* ---- src/startup_preflight_tests.rs ---- *)

(* src/startup_preflight_tests.rs:7 *)
let startup_delays_composer_for_homes_without_authentication_state () =
  scenario
    [ Setup "let temporary_directory = TempDir::new()?;";
      Setup "let codex_home = \
      temporary_directory.path().join(\"codex-home\");";
      Setup "let system_config_path = \
      AbsolutePathBuf::from_absolute_path(temporary_directory.path().join(\"system.toml\"))?;";
      Check "assert!(should_delay_startup_composer_for_first_login( \
      &codex_home, Ok(system_config_path.clone()), || Ok(false), |_| None, \
      ));";
      Check "assert!(should_delay_startup_composer_for_first_login( \
      &codex_home, Ok(system_config_path.clone()), || Ok(false), |name| \
      (name == codex_login::CODEX_ACCESS_TOKEN_ENV_VAR).then(|| \"\".into()), \
      ));";
      Act "std::fs::create_dir_all(codex_home.join(\"tmp\").join(\"arg0\"))?;";
      Check "assert!(should_delay_startup_composer_for_first_login( \
      &codex_home, Ok(system_config_path.clone()), || Ok(false), |_| None, \
      ));";
      Setup "let helper_directory = codex_home .join(\"tmp\") \
      .join(\"arg0\") .join(\"codex-arg0-session\");";
      Act "std::fs::create_dir(&helper_directory)?;";
      Act "std::fs::write(helper_directory.join(\"apply_patch\"), \"\")?;";
      Check "assert!(should_delay_startup_composer_for_first_login( \
      &codex_home, Ok(system_config_path.clone()), || Ok(false), |_| None, \
      ));";
      Check "assert!(should_delay_startup_composer_for_first_login( \
      &codex_home, Ok(system_config_path.clone()), || Ok(false), |name| \
      (name == \"CODEX_HOME\").then(|| \"/custom/home\".into()), ));";
      Check "assert!(!should_delay_startup_composer_for_first_login( \
      &codex_home, Ok(system_config_path.clone()), || Ok(false), |name| { \
      (name == codex_login::CODEX_ACCESS_TOKEN_ENV_VAR).then(|| \
      \"access-token\".into()) }, ));";
      Act "for disabled_credential in [ \
      codex_login::OPENAI_API_KEY_ENV_VAR, \
      codex_login::CODEX_API_KEY_ENV_VAR, ] { \
      assert!(should_delay_startup_composer_for_first_login( &codex_home, \
      Ok(system_config_path.clone()), || Ok(false), |name| (name == \
      disabled_credential).then(|| \"disabled-key\".into()), )); }";
      Act "for existing_state in [\"history.jsonl\", \"log\", \
      \"sessions\"] { ... }";
      Check "assert!(should_delay_startup_composer_for_first_login( \
      &codex_home, Ok(system_config_path.clone()), || Ok(false), |name| \
      (name == \"CODEX_HOME\").then(|| \"/custom/home\".into()), ));";
      Check "assert!(!should_delay_startup_composer_for_first_login( \
      &codex_home, Ok(system_config_path.clone()), || panic!(\"process \
      credentials should not probe managed configuration\"), |name| match \
      name { ... } , ));";
      Act "for existing_state in [\"auth.json\", \"config.toml\", \
      \"environments.toml\"] { ... }";
      Setup "let daemon_directory = \
      codex_home.join(\"app-server-control\");";
      Act "std::fs::create_dir(&daemon_directory)?;";
      Check "assert!(should_delay_startup_composer_for_first_login( \
      &codex_home, Ok(system_config_path.clone()), || Ok(false), |_| None, \
      ));";
      Act "std::fs::write(daemon_directory.join(\"app-server-control.sock\"), \
      \"\")?;";
      Check "assert!(!should_delay_startup_composer_for_first_login( \
      &codex_home, Ok(system_config_path.clone()), || \
      panic!(\"daemon-owned homes should not probe managed \
      configuration\"), |_| None, ));";
      Act "std::fs::remove_file(daemon_directory.join(\"app-server-control.sock\"))?;";
      Act "std::fs::remove_dir(daemon_directory)?;";
      Setup "let additional_temporary_state = \
      codex_home.join(\"tmp\").join(\"other\");";
      Act "std::fs::write(&additional_temporary_state, \"\")?;";
      Check "assert!(should_delay_startup_composer_for_first_login( \
      &codex_home, Ok(system_config_path.clone()), || Ok(false), |_| None, \
      ));";
      Setup "let invalid_home = \
      temporary_directory.path().join(\"invalid-home\");";
      Act "std::fs::write(&invalid_home, \"not a directory\")?;";
      Check "assert!(!should_delay_startup_composer_for_first_login( \
      &invalid_home, Ok(system_config_path), || Ok(false), |_| None, ));";
      Act "Ok(())" ]

(* src/startup_preflight_tests.rs:152 *)
let startup_keeps_composer_when_home_state_cannot_be_confirmed () =
  scenario
    [ Setup "let temporary_directory = TempDir::new()?;";
      Setup "let codex_home = \
      temporary_directory.path().join(\"codex-home\");";
      Setup "let system_config_path = \
      AbsolutePathBuf::from_absolute_path(temporary_directory.path().join(\"system.toml\"))?;";
      Act "std::fs::create_dir(&codex_home)?;";
      Check "assert!(should_delay_startup_composer_for_first_login( \
      &codex_home, Ok(system_config_path), || Ok(false), |_| None, ));";
      Setup "#[cfg(unix)] { ... }";
      Act "Ok(())" ]

(* src/startup_preflight_tests.rs:193 *)
let startup_keeps_composer_for_workload_identity_markers () =
  scenario
    [ Setup "let temporary_directory = TempDir::new()?;";
      Setup "let codex_home = \
      temporary_directory.path().join(\"codex-home\");";
      Setup "let system_config_path = \
      AbsolutePathBuf::from_absolute_path(temporary_directory.path().join(\"system.toml\"))?;";
      Act "for marker in [ \
      codex_protocol::shell_environment::OPENAI_FEDERATION_RULE_ID_ENV_VAR, \
      codex_protocol::shell_environment::OPENAI_IDENTITY_TOKEN_FILE_ENV_VAR, \
      ] { ... }";
      Setup "#[cfg(unix)] { ... }";
      Act "Ok(())" ]

(* src/startup_preflight_tests.rs:231 *)
let startup_keeps_composer_when_system_configuration_is_possible () =
  scenario
    [ Setup "let temporary_directory = TempDir::new()?;";
      Setup "let codex_home = \
      temporary_directory.path().join(\"codex-home\");";
      Setup "let system_config_path = \
      AbsolutePathBuf::from_absolute_path(temporary_directory.path().join(\"system.toml\"))?;";
      Check "assert!(!should_delay_startup_composer_for_first_login( \
      &codex_home, Err(std::io::Error::other( \"system configuration path \
      is unavailable\")), || Ok(false), |_| None, ));";
      Setup "#[cfg(unix)] { ... }";
      Act "std::fs::write(system_config_path.as_path(), \"model_provider = \
      'local'\")?;";
      Check "assert!(!should_delay_startup_composer_for_first_login( \
      &codex_home, Ok(system_config_path), || Ok(false), |_| None, ));";
      Act "Ok(())" ]

(* src/startup_preflight_tests.rs:269 *)
let startup_keeps_composer_when_managed_configuration_is_possible () =
  scenario
    [ Setup "let temporary_directory = TempDir::new()?;";
      Setup "let codex_home = \
      temporary_directory.path().join(\"codex-home\");";
      Setup "let system_config_path = \
      AbsolutePathBuf::from_absolute_path(temporary_directory.path().join(\"system.toml\"))?;";
      Check "assert!(!should_delay_startup_composer_for_first_login( \
      &codex_home, Ok(system_config_path.clone()), || Ok(true), |_| None, \
      ));";
      Check "assert!(!should_delay_startup_composer_for_first_login( \
      &codex_home, Ok(system_config_path), || Err(std::io::Error::other( \
      \"managed configuration is inaccessible\")), |_| None, ));";
      Act "Ok(())" ]

(* ---- src/startup_presentation_tests.rs ---- *)

(* src/startup_presentation_tests.rs:9 *)
let selected_profile_controls_submit_before_the_first_frame () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Act "std::fs::write( home.path().join(\"config.toml\"), \
      \"disable_paste_burst = false\\n\", )?;";
      Setup "let selected = \
      AbsolutePathBuf::from_absolute_path(home.path().join(\"work.config.toml\"))?;";
      Setup "let cli = Cli::try_parse_from([\"codex\"])?;";
      Act "for (submit, expected_bindings) in [ (\"[]\", Vec::new()), \
      (\"\\\"f12\\\"\", vec![crate::key_hint::plain(KeyCode::F(12))]), ] { \
      std::fs::write( &selected, // Presentation must not compile the \
      local execution profile. format!( \"default_permissions = \
      \\\"server-only\\\"\\ndisable_paste_burst = \
      true\\n[permissions.server-only]\\nexte...";
      Act "Ok(())" ]

(* src/startup_presentation_tests.rs:55 *)
let first_frame_respects_screen_and_status_line_overrides () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Act "for (config, args, expected) in [ (\"\", vec![\"codex\"], \
      (true, true, true)), (\"[tui]\\n\", vec![\"codex\"], (true, true, \
      true)), (\"\", vec![\"codex\", \"--no-alt-screen\"], (false, false, \
      true)), ( \"[tui]\\nfullscreen_transcript = true\\n\", \
      vec![\"codex\"], (true, true, true), ), ( \
      \"[tui]\\nfullscreen_transcript = true\\n\", vec![\"co...";
      Act "Ok(())" ]

(* src/startup_presentation_tests.rs:109 *)
let bootstrap_precedes_motion_but_first_frame_respects_it () =
  scenario
    [ Setup "use crate::motion::MotionMode;";
      Setup "let home = tempfile::tempdir()?;";
      Setup "let cli = Cli::try_parse_from([\"codex\"])?;";
      Setup "let config = home.path().join(\"config.toml\");";
      Setup "let overrides = LoaderOverrides { ignore_project_config: \
      true, ..LoaderOverrides::without_managed_config_for_tests() };";
      Act "std::fs::write(&config, \"[tui]\\nanimations = true\\n\")?;";
      Setup "let presentation = load( &cli, home.path(), \
      overrides.clone(), Vec::new(), /*config_cwd*/ None, async { // The \
      bootstrap snapshot must already have been read when we wait for \
      motion. std::fs::write(&config, \"[invalid\")?; \
      tokio::task::yield_now().await; Ok(MotionMode::Reduced) }, ) \
      .await?;";
      Check "assert_eq!( ( presentation.local_settings.tui.animations, \
      presentation.screen.welcome_motion ), (false, MotionMode::Reduced) \
      );";
      Setup "let invalid = load( &cli, home.path(), overrides, Vec::new(), \
      /*config_cwd*/ None, async { panic!(\"invalid config must not wait \
      for motion\") }, ) .await;";
      Check "assert!(invalid.is_err());";
      Act "Ok(())" ]

(* ---- src/startup_recovery_tests.rs ---- *)

(* src/startup_recovery_tests.rs:28 *)
let draft_cleanup_preserves_the_hint_until_chat_or_stderr_takes_it () =
  scenario
    [ Act "scope(async { remember_migration_hint(\"migration\".into()); \
      remember(snapshot(\"unsent\")); clear(); \
      assert_eq!(take_migration_hint().as_deref(), Some(\"migration\")); \
      assert_eq!(take_migration_hint(), None); }) .await;" ]

(* src/startup_recovery_tests.rs:40 *)
let recovery_keeps_edits_and_pastes_after_chatwidget_handoff () =
  scenario
    [ Act "for destination in [\"\", \"existing draft\\n\"] { scope(async \
      { let (mut chat, _sender, _rx, _op_rx) = \
      crate::chatwidget::tests::make_chatwidget_manual_with_sender().await; \
      let draft = snapshot(\"startup draft\"); remember(draft.clone()); \
      chat.handle_paste(destination.trim_end().to_string()); let mut \
      pending = Some(draft)..." ]

(* src/startup_recovery_tests.rs:66 *)
let recovery_after_handoff_preserves_pending_vim_replace_key () =
  scenario
    [ Act "scope(async { let (mut chat, _sender, _rx, _op_rx) = \
      crate::chatwidget::tests::make_chatwidget_manual_with_sender().await; \
      let mut draft = snapshot(\"abcd\"); draft.cursor = 0; \
      remember(draft.clone()); let mut pending = Some(draft); let mut \
      confirmed = false; chat.restore_startup_input_when_ready(&mut \
      pending, &mut co..." ]

(* src/startup_recovery_tests.rs:95 *)
let recovery_refresh_stops_after_submission_or_startup_completion () =
  scenario
    [ Act "scope(async { ... } ) .await;" ]

(* src/startup_recovery_tests.rs:151 *)
let recovery_keeps_buffered_input_on_exit_or_queued_submission () =
  scenario
    [ Act "for queue in [false, true] { scope(async { let (mut chat, \
      _sender, _rx, _op_rx) = \
      crate::chatwidget::tests::make_chatwidget_manual_with_sender().await; \
      let draft = snapshot(\"startup draft\"); remember(draft.clone()); \
      let mut pending = Some(draft); let mut confirmed = false; \
      chat.restore_startup_input_when_ready(&mut..." ]

(* src/startup_recovery_tests.rs:184 *)
let recovery_uses_pending_pastes_from_the_actual_queued_result () =
  scenario
    [ Act "scope(async { ... } ) .await;" ]

let all_scenarios =
  [ stop_command_is_canonical_name ();
    clean_alias_parses_to_stop_command ();
    pet_alias_parses_to_pets_command ();
    certain_commands_are_available_during_task ();
    auto_review_command_is_approve ();
    owned_startup_keeps_the_live_bottom_geometry ();
    new_startup_decoration_tracks_draft_and_session_action ();
    configured_welcome_opt_out_disables_blossom_and_clicks ();
    startup_enter_confirms_one_visible_draft_and_escape_cancels ();
    startup_submission_honors_configured_submit_binding ();
    startup_submission_accepts_enter_after_paste_ambiguity_expires ();
    startup_submission_redirect_to_agents_preserves_only_editable_text ();
    startup_submission_thread_change_preserves_only_editable_text ();
    startup_test_pump ();
    quiet_startup_test_pump ();
    startup_test_pump_with_input ();
    new_session_composer_renders_edits_before_thread_start_finishes ();
    failed_new_session_drains_queued_enter_before_returning_the_draft ();
    new_session_handoff_keeps_delayed_raw_paste_newline ();
    startup_draft_renders_full_empty_and_multiline_composer_frames ();
    ssh_fallback_renders_inline_startup ();
    startup_draft_clears_loading_status_when_starting_fresh ();
    first_startup_frame_caps_the_draft_without_resizing_the_viewport ();
    startup_draft_hydrates_its_header_without_moving_the_composer ();
    startup_draft_preserves_literal_text_without_popups_or_startup_actions ();
    startup_draft_preserves_control_cancellation_and_forward_deletion ();
    startup_draft_preserves_multiline_editing_without_submitting ();
    startup_draft_preserves_non_bracketed_multiline_pastes_without_submitting ();
    startup_draft_preserves_deferred_paste_newlines_across_handoff ();
    startup_draft_does_not_turn_a_standalone_enter_into_a_newline_at_handoff ();
    startup_draft_allows_local_editor_shortcuts_without_startup_actions ();
    startup_draft_preserves_windows_altgr_text_input ();
    startup_draft_applies_paste_burst_preferences_without_losing_buffered_input ();
    startup_draft_applies_super_editor_keymap_without_inserting_pending_newline ();
    startup_draft_waits_for_onboarding_before_accepting_input ();
    startup_draft_allows_cancellation_before_onboarding_appears ();
    startup_draft_waits_for_session_picker_before_accepting_input ();
    startup_draft_allows_cancellation_before_session_picker_appears ();
    startup_draft_flushes_large_event_backlogs_without_submitting_or_retaining_app_events ();
    startup_draft_preserves_large_pastes_without_attaching_images ();
    bypass_hook_trust_suppresses_startup_review ();
    untrusted_hooks_need_review_without_bypass ();
    fragmented_terminal_response_cannot_grant_startup_hook_trust ();
    non_trust_startup_hook_shortcuts_remain_immediate ();
    renders_prompt ();
    renders_prompt_with_trust_error ();
    picker_progress_blocks_selection ();
    physical_ctrl_c_cannot_confirm_startup_hook_trust_through_layout_binding ();
    websocket_credentials_and_payloads_are_not_recorded_even_at_trace ();
    embedded_override_classification_needs_no_wizard_auth ();
    startup_delays_composer_for_homes_without_authentication_state ();
    startup_keeps_composer_when_home_state_cannot_be_confirmed ();
    startup_keeps_composer_for_workload_identity_markers ();
    startup_keeps_composer_when_system_configuration_is_possible ();
    startup_keeps_composer_when_managed_configuration_is_possible ();
    selected_profile_controls_submit_before_the_first_frame ();
    first_frame_respects_screen_and_status_line_overrides ();
    bootstrap_precedes_motion_but_first_frame_respects_it ();
    draft_cleanup_preserves_the_hint_until_chat_or_stderr_takes_it ();
    recovery_keeps_edits_and_pastes_after_chatwidget_handoff ();
    recovery_after_handoff_preserves_pending_vim_replace_key ();
    recovery_refresh_stops_after_submission_or_startup_completion ();
    recovery_keeps_buffered_input_on_exit_or_queued_submission ();
    recovery_uses_pending_pastes_from_the_actual_queued_result () ]

(* ---- executable semantic pins ---- *)
(* slash_command.rs: stop is canonical, clean -> Stop,
   pet -> Pets, approve -> AutoReview; Goal/Ide/Title/
   Statusline/Raw/App run during a task. *)
let slash_alias_pin =
  let find name =
    List.find_opt
      (fun (c : Codex_slash.command) ->
        c.command = name || List.mem name c.aliases)
      Codex_slash.all
  in
  (match find "clean" with
   | Some c -> c.command = "stop" && c.variant = "Stop"
   | None -> false)
  && (match find "pet" with
      | Some c -> c.command = "pets"
      | None -> false)
  && (match find "approve" with
      | Some c -> c.variant = "AutoReview"
      | None -> false)
  && List.for_all
       (fun name ->
         match find name with
         | Some c -> c.during_task = Codex_slash.Run
         | None -> false)
       [ "goal"; "ide"; "title"; "statusline"; "raw"; "app" ]
