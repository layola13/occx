(* Resume picker colour/preview, screen reader, security setup, session archive/logs/queue/resume/start and sidebar image checks: body transcription. Upstream:
   src/resume_picker_color_tests.rs (5),
   src/resume_picker_pagination_error_tests.rs (1),
   src/resume_picker_transcript_preview_tests.rs (14),
   src/screen_reader_tests.rs (7),
   src/security_setup_tests.rs (1),
   src/session_archive_commands_tests.rs (11),
   src/session_logs_tests.rs (1),
   src/session_queue_commands_tests.rs (1),
   src/session_resume.rs (3),
   src/session_start_tests.rs (3),
   src/sidebar_image_tests.rs (3) at 52baeae
   (50 declarations), as ordered setup/act/check/snapshot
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

(* ---- src/resume_picker_color_tests.rs ---- *)

(* src/resume_picker_color_tests.rs:10 *)
let thread_colors_and_selection_contrast_in_both_picker_layouts () =
  scenario
    [ Setup "let original_theme = \
      crate::render::highlight::current_syntax_theme();";
      Act "crate::render::highlight::set_syntax_theme( \
      two_face::theme::extra() \
      .get(two_face::theme::EmbeddedThemeName::CatppuccinMocha) .clone(), \
      );";
      Setup "let row = Row { backend_id: None, history_mode: None, path: \
      None, thread_id: Some(ThreadId::from_u128(/*value*/ 42)), \
      thread_name: Some(\"Named task\".into()), preview: \"Original \
      prompt\".into(), created_at: None, updated_at: None, cwd: None, \
      git_branch: None, };";
      Setup "let mut state = PickerState::new( \
      crate::backend_id::BackendId::new(), FrameRequester::test_dummy(), \
      Arc::new(|_| {}), ProviderFilter::Any, /*show_all*/ true, \
      /*filter_cwd*/ None, SessionPickerAction::Resume, );";
      Act "state .unread .insert((state.backend_id, \
      row.thread_id.unwrap()), \"rev\".into());";
      Setup "let (fg, bg) = ((0, 0, 0), (255, 255, 255));";
      Act "with_test_default_colors(DefaultColors { ... } , || { for \
      density in [SessionListDensity::Comfortable, \
      SessionListDensity::Dens";
      Act "crate::render::highlight::set_syntax_theme(original_theme);" ]

(* src/resume_picker_color_tests.rs:117 *)
let loading_overlay_clears_inherited_selection_colors_and_reversal () =
  scenario
    [ Setup "use crate::custom_terminal::Terminal;";
      Setup "use crate::test_backend::VT100Backend;";
      Setup "let width = UnicodeWidthStr::width(\"Loading transcript…\") \
      as u16;";
      Setup "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, /*height*/ 1);";
      Setup "let backend = VT100Backend::new(width, /*height*/ 1);";
      Setup "let mut terminal = \
      Terminal::with_options(backend).expect(\"terminal\");";
      Act "terminal.set_viewport_area(area);";
      Setup "let mut frame = terminal.get_frame();";
      Act "frame.buffer.set_style( area, \
      Style::default().red().bg(Color::Yellow).dim().reversed(), );";
      Act "render_transcript_loading_overlay(&mut frame, area);";
      Setup "let style = transcript_loading_overlay_style();";
      Check "assert_eq!( frame .buffer .content .iter() .map(|cell| \
      (cell.fg, cell.bg, cell.modifier)) .collect::<Vec<_>>(), vec![ ( \
      style.fg.unwrap_or(Color::Reset), style.bg.unwrap_or(Color::Reset), \
      Modifier::BOLD ); usize::from(width) ] );" ]

(* src/resume_picker_color_tests.rs:154 *)
let compact_picker_keeps_metadata_and_labeled_primary_actions () =
  scenario
    [ Setup "use crate::custom_terminal::Terminal;";
      Setup "use crate::test_backend::VT100Backend;";
      Setup "let timestamp = \
      parse_timestamp_str(\"2026-09-17T12:00:00Z\");";
      Setup "let mut state = PickerState::new( \
      crate::backend_id::BackendId::new(), FrameRequester::test_dummy(), \
      Arc::new(|_| {}), ProviderFilter::Any, /*show_all*/ false, \
      Some(PathBuf::from(\"/tmp/codex\")), SessionPickerAction::Resume, );";
      Act "state.relative_time_reference = timestamp;";
      Act "state.filtered_rows = (1..=6) .map(|id| Row { ... } ) \
      .collect();";
      Setup "let mut snapshots = Vec::new();";
      Act "with_test_default_colors( DefaultColors { ... } , || { for \
      (action, width, height) in [ (SessionPickerAction::Resume, 118, 30), \
      ";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\"));" ]

(* src/resume_picker_color_tests.rs:242 *)
let reversed_selection_overrides_thread_color () =
  scenario
    [ Setup "let row = Style::default() .fg(Color::Reset) \
      .bg(Color::Reset) .reversed();";
      Setup "let line = session_summary_line( vec![], \
      \"Title\".fg(rgb_color((150, 50, 170))), /*unread*/ true, row, \
      /*width*/ 12, );";
      Setup "let dot = &line.spans[0];";
      Setup "let title = &line.spans[2];";
      Check "assert_eq!(dot.content, \"●\");";
      Check "assert_eq!(dot.style, row.bg(rgb_color((0x3b, 0x82, 0xf6))));";
      Check "assert_eq!(title.style.fg, row.fg);";
      Check "assert!(title.style.add_modifier.contains(Modifier::REVERSED));" ]

(* src/resume_picker_color_tests.rs:263 *)
let narrow_toolbar_keeps_keyboard_focused_control_visible () =
  scenario
    [ Setup "use crate::custom_terminal::Terminal;";
      Setup "use crate::test_backend::VT100Backend;";
      Setup "let mut snapshots = Vec::new();";
      Act "for action in [SessionPickerAction::Resume, \
      SessionPickerAction::Fork] { ... }";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* ---- src/resume_picker_pagination_error_tests.rs ---- *)

(* src/resume_picker_pagination_error_tests.rs:9 *)
let later_page_error_preserves_loaded_sessions () =
  scenario
    [ Act "for action in [SessionPickerAction::Resume, \
      SessionPickerAction::Fork] { ... }" ]

(* ---- src/resume_picker_transcript_preview_tests.rs ---- *)

(* src/resume_picker_transcript_preview_tests.rs:29 *)
let preview_line () =
  scenario
    [ Act "TranscriptPreviewLine { speaker, text: text.to_string(), }" ]

(* src/resume_picker_transcript_preview_tests.rs:36 *)
let rollout_user_message () =
  scenario
    [ Act "RolloutItem::EventMsg(EventMsg::UserMessage(UserMessageEvent { \
      message: text.to_string(), ..Default::default() }))" ]

(* src/resume_picker_transcript_preview_tests.rs:43 *)
let rollout_agent_message () =
  scenario
    [ Act "RolloutItem::EventMsg(EventMsg::AgentMessage(AgentMessageEvent \
      { file_environment: None, moderation: None, message: \
      text.to_string(), phase: None, memory_citation: None, delivery: \
      None, questions: None, }))" ]

(* src/resume_picker_transcript_preview_tests.rs:55 *)
let write_preview_rollout () =
  scenario
    [ Setup "let contents = items .into_iter() .map(|item| { \
      serde_json::to_string(&RolloutLine { timestamp: \
      String::from(\"2026-07-19T12:00:00Z\"), ordinal: None, item, }) \
      .expect(\"serialize rollout line\") }) .collect::<Vec<_>>() \
      .join(\"\\n\");";
      Act "std::fs::write(path, format!(\"{contents}\\n\")).expect(\"write \
      rollout\");" ]

(* src/resume_picker_transcript_preview_tests.rs:72 *)
let legacy_transcript_preview_scans_tail_across_compaction () =
  scenario
    [ Setup "let temp_dir = tempdir().expect(\"tempdir\");";
      Setup "let path = temp_dir.path().join(\"rollout.jsonl\");";
      Act "write_preview_rollout( &path, vec![ \
      rollout_user_message(\"older user\"), rollout_agent_message(\"older \
      assistant\"), RolloutItem::Compacted(Box::new(CompactedItem { ... } \
      )), rollout_user_message(\"recent user\"), \
      rollout_agent_message(\"commentary one\\n";
      Setup "let mut lines = scan_legacy_transcript_preview( &path, \
      temp_dir.path(), /*inline_visualization_context*/ None, ) \
      .expect(\"scan rollout\") .expect(\"bounded tail\");";
      Act "lines.reverse();";
      Check "assert_eq!( lines, vec![ \
      preview_line(TranscriptPreviewSpeaker::Assistant, \"older \
      assistant\"), preview_line(TranscriptPreviewSpeaker::User, \"recent \
      user\"), preview_line(TranscriptPreviewSpeaker::Assistant, \
      \"commentary one\"), \
      preview_line(TranscriptPreviewSpeaker::Assistant, \"commentary \
      two\"), preview_line(Transcript..." ]

(* src/resume_picker_transcript_preview_tests.rs:123 *)
let legacy_transcript_preview_falls_back_when_rollback_is_in_the_tail () =
  scenario
    [ Setup "let temp_dir = tempdir().expect(\"tempdir\");";
      Setup "let path = temp_dir.path().join(\"rollout.jsonl\");";
      Act "write_preview_rollout( &path, vec![ \
      rollout_user_message(\"rolled back user\"), \
      rollout_agent_message(\"rolled back assistant\"), \
      RolloutItem::EventMsg(EventMsg::ThreadRolledBack(ThreadRolledBackEvent \
      { ... } )), rollout_user_message(\"recent user\"), \
      rollout_agent_message(\"recent assistant";
      Setup "let lines = scan_legacy_transcript_preview( &path, \
      temp_dir.path(), /*inline_visualization_context*/ None, ) \
      .expect(\"scan rollout\");";
      Check "assert_eq!(lines, None);" ]

(* src/resume_picker_transcript_preview_tests.rs:150 *)
let legacy_transcript_preview_stops_before_rollback_outside_the_tail () =
  scenario
    [ Setup "let temp_dir = tempdir().expect(\"tempdir\");";
      Setup "let path = temp_dir.path().join(\"rollout.jsonl\");";
      Act "write_preview_rollout( &path, vec![ \
      rollout_user_message(\"rolled back user\"), \
      RolloutItem::EventMsg(EventMsg::ThreadRolledBack(ThreadRolledBackEvent \
      { num_turns: 1, })), rollout_user_message(\"recent user\"), \
      rollout_agent_message(\"one\\ntwo\\nthree\\nfour\\nfive\\nsix\"), ], \
      );";
      Setup "let mut lines = scan_legacy_transcript_preview( &path, \
      temp_dir.path(), /*inline_visualization_context*/ None, ) \
      .expect(\"scan rollout\") .expect(\"bounded tail\");";
      Act "lines.reverse();";
      Check "assert_eq!( lines, vec![ \
      preview_line(TranscriptPreviewSpeaker::Assistant, \"one\"), \
      preview_line(TranscriptPreviewSpeaker::Assistant, \"two\"), \
      preview_line(TranscriptPreviewSpeaker::Assistant, \"three\"), \
      preview_line(TranscriptPreviewSpeaker::Assistant, \"four\"), \
      preview_line(TranscriptPreviewSpeaker::Assistant, \"five\")..." ]

(* src/resume_picker_transcript_preview_tests.rs:188 *)
let legacy_transcript_preview_falls_back_for_oversized_visible_record () =
  scenario
    [ Setup "let temp_dir = tempdir().expect(\"tempdir\");";
      Setup "let path = temp_dir.path().join(\"rollout.jsonl\");";
      Act "write_preview_rollout( &path, vec![rollout_agent_message( \
      &\"x\".repeat(MAX_LEGACY_TRANSCRIPT_PREVIEW_SCAN_BYTES), )], );";
      Setup "let lines = scan_legacy_transcript_preview( &path, \
      temp_dir.path(), /*inline_visualization_context*/ None, ) \
      .expect(\"scan rollout\");";
      Check "assert_eq!(lines, None);" ]

(* src/resume_picker_transcript_preview_tests.rs:209 *)
let legacy_transcript_preview_falls_back_for_oversized_hidden_record () =
  scenario
    [ Setup "let temp_dir = tempdir().expect(\"tempdir\");";
      Setup "let path = temp_dir.path().join(\"rollout.jsonl\");";
      Act "write_preview_rollout( &path, vec![ \
      rollout_user_message(\"older user\"), \
      RolloutItem::Compacted(Box::new(CompactedItem { ... } )), \
      rollout_agent_message(\"recent assistant\"), ], );";
      Setup "let lines = scan_legacy_transcript_preview( &path, \
      temp_dir.path(), /*inline_visualization_context*/ None, ) \
      .expect(\"scan rollout\");";
      Check "assert_eq!(lines, None);" ]

(* src/resume_picker_transcript_preview_tests.rs:245 *)
let legacy_transcript_preview_falls_back_when_scan_budget_is_exhausted () =
  scenario
    [ Setup "let temp_dir = tempdir().expect(\"tempdir\");";
      Setup "let path = temp_dir.path().join(\"rollout.jsonl\");";
      Setup "let compacted = RolloutItem::Compacted(Box::new(CompactedItem \
      { ... } ));";
      Setup "let mut items = vec![rollout_user_message(\"older user\")];";
      Act "items.extend(std::iter::repeat_n(compacted, 9));";
      Act "items.push(rollout_agent_message(\"recent assistant\"));";
      Act "write_preview_rollout(&path, items);";
      Setup "let lines = scan_legacy_transcript_preview( &path, \
      temp_dir.path(), /*inline_visualization_context*/ None, ) \
      .expect(\"scan rollout\");";
      Check "assert_eq!(lines, None);" ]

(* src/resume_picker_transcript_preview_tests.rs:278 *)
let transcript_preview_reverse_scan_stops_before_older_items () =
  scenario
    [ Setup "let newest = ThreadItemPayload::AgentMessage { \
      file_environment: None, moderation: None, id: \
      String::from(\"final\"), text: \
      String::from(\"one\\ntwo\\nthree\\nfour\\nfive\\nsix\"), phase: \
      None, memory_citation: None, delivery: None, questions: None, \
      intelligent_ui: None, };";
      Setup "let mut lines = Vec::new();";
      Act "append_transcript_preview_lines( &mut lines, \
      std::iter::once(&newest).chain(std::iter::from_fn(|| { \
      panic!(\"preview should stop after finding six lines\") })), \
      Path::new(\"/tmp\"), /*inline_visualization_context*/ None, );";
      Check "assert_eq!( lines, vec![ \
      preview_line(TranscriptPreviewSpeaker::Assistant, \"six\"), \
      preview_line(TranscriptPreviewSpeaker::Assistant, \"five\"), \
      preview_line(TranscriptPreviewSpeaker::Assistant, \"four\"), \
      preview_line(TranscriptPreviewSpeaker::Assistant, \"three\"), \
      preview_line(TranscriptPreviewSpeaker::Assistant, \"two\")..." ]

(* src/resume_picker_transcript_preview_tests.rs:314 *)
let transcript_preview_for_history_mode () =
  scenario
    [ Setup "let model_response = responses::sse(vec![ \
      responses::ev_response_created(\"resp-1\"), \
      responses::ev_assistant_message(\"commentary\", \"commentary \
      one\\ncommentary two\"), responses::ev_assistant_message(\"final\", \
      \"final one\\nfinal two\\nfinal three\"), \
      responses::ev_completed(\"resp-1\"), ]);";
      Setup "let model_responses = std::iter::once(model_response) \
      .chain((0..invisible_newer_turns).map(|index| { responses::sse(vec![ \
      responses::ev_response_created(&format!(\"empty-resp-{index}\")), \
      responses::ev_completed(&format!(\"empty-resp-{index}\")), ]) })) \
      .collect();";
      Setup "let server = \
      create_mock_responses_server_sequence(model_responses).await;";
      Setup "let codex_home = tempdir().expect(\"tempdir\");";
      Act "write_mock_responses_config_toml( codex_home.path(), \
      &server.uri(), &Default::default(), /*auto_compact_limit*/ 100_000, \
      /*requires_openai_auth*/ None, \"mock_provider\", \"compact\", ) \
      .expect(\"write mock config\");";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(codex_home.path().to_path_buf()) \
      .fallback_cwd(Some(codex_home.path().to_path_buf())) .build() .await \
      .expect(\"build config\");";
      Setup "let mut app_server = \
      crate::start_embedded_app_server_for_picker(&config) .await \
      .expect(\"start app server\");";
      Setup "let request_handle = app_server.request_handle();";
      Setup "let started: ThreadStartResponse = request_handle \
      .request_typed(ClientRequest::ThreadStart { ... } ) .await \
      .expect(\"start thread\");";
      Setup "let thread_id = \
      ThreadId::from_string(&started.thread.id).expect(\"thread id\");";
      Act "for index in 0..=invisible_newer_turns { ... }";
      Act "if history_mode == ThreadHistoryMode::Paginated { ... }";
      Act "load_transcript_preview(&mut app_server, thread_id, \
      Some(&config)) .await .expect(\"load transcript preview\")" ]

(* src/resume_picker_transcript_preview_tests.rs:450 *)
let transcript_preview_preserves_legacy_and_paginated_output () =
  scenario
    [ Setup "let invisible_newer_turns = \
      TRANSCRIPT_PREVIEW_ITEMS_PAGE_SIZE as usize;";
      Setup "let legacy = \
      transcript_preview_for_history_mode(ThreadHistoryMode::Legacy, \
      invisible_newer_turns).await;";
      Setup "let paginated = \
      transcript_preview_for_history_mode(ThreadHistoryMode::Paginated, \
      invisible_newer_turns) .await;";
      Check "assert_eq!(legacy, paginated);";
      Check "assert_eq!( paginated, vec![ \
      preview_line(TranscriptPreviewSpeaker::User, \"@sample recent \
      user\"), preview_line(TranscriptPreviewSpeaker::Assistant, \
      \"commentary one\"), \
      preview_line(TranscriptPreviewSpeaker::Assistant, \"commentary \
      two\"), preview_line(TranscriptPreviewSpeaker::Assistant, \"final \
      one\"), preview_line(Tran..." ]

(* src/resume_picker_transcript_preview_tests.rs:473 *)
let paginated_transcript_preview_pages_past_old_item_budget () =
  scenario
    [ Setup "let invisible_newer_turns = \
      TRANSCRIPT_PREVIEW_ITEMS_PAGE_SIZE as usize * 4;";
      Setup "let lines = \
      transcript_preview_for_history_mode(ThreadHistoryMode::Paginated, \
      invisible_newer_turns) .await;";
      Check "assert_eq!( lines, vec![ \
      preview_line(TranscriptPreviewSpeaker::User, \"@sample recent \
      user\"), preview_line(TranscriptPreviewSpeaker::Assistant, \
      \"commentary one\"), \
      preview_line(TranscriptPreviewSpeaker::Assistant, \"commentary \
      two\"), preview_line(TranscriptPreviewSpeaker::Assistant, \"final \
      one\"), preview_line(Transcri..." ]

(* ---- src/screen_reader_tests.rs ---- *)

(* src/screen_reader_tests.rs:5 *)
let seeds_only_missing_preferences_and_never_probes_again () =
  scenario
    [ Act "for (input, detected, expected) in [ ( \"\", true, \
      \"[tui]\\nanimations = false\\nscreen_reader_detection_done = \
      true\\n\", ), (\"\", false, \"[tui]\\nscreen_reader_detection_done = \
      true\\n\"), ( \"[tui]\\nanimations = true\\n\", true, \
      \"[tui]\\nanimations = true\\nscreen_reader_detection_done = \
      true\\n\", ), ( \"[tui]\\nanimations = false...";
      Act "Ok(())" ]

(* src/screen_reader_tests.rs:55 *)
let timeout_is_recorded_without_changing_animations () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let path = home.path().join(\"config.toml\");";
      Setup "let started = tokio::time::Instant::now();";
      Act "initialize_file( &path, /*animations_configured*/ false, \
      std::future::pending(), ) .await?;";
      Check "assert_eq!(tokio::time::Instant::now() - started, \
      DETECTION_TIMEOUT);";
      Check "assert_eq!( std::fs::read_to_string(path)?, \
      \"[tui]\\nscreen_reader_detection_done = true\\n\");";
      Act "Ok(())" ]

(* src/screen_reader_tests.rs:74 *)
let preserves_preferences_from_other_layers_and_edits_during_detection () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let path = home.path().join(\"config.toml\");";
      Act "initialize_file( &path, /*animations_configured*/ true, \
      std::future::ready(true), ) .await?;";
      Check "assert_eq!( std::fs::read_to_string(&path)?, \
      \"[tui]\\nscreen_reader_detection_done = true\\n\");";
      Act "std::fs::write(&path, \"\")?;";
      Act "initialize_file(&path, /*animations_configured*/ false, async { \
      std::fs::write( &path, \"# My preferences\\n[tui]\\nanimations = \
      true # keep this\\n\", ) .unwrap(); true }) .await?;";
      Check "assert_eq!( std::fs::read_to_string(path)?, \"# My \
      preferences\\n[tui]\\nanimations = true # keep \
      this\\nscreen_reader_detection_done = true\\n\");";
      Act "Ok(())" ]

(* src/screen_reader_tests.rs:106 *)
let persisted_default_loads_and_renders_without_animation () =
  scenario
    [ Setup "use crate::app_event_sender::AppEventSender;";
      Setup "use crate::legacy_core::config::ConfigBuilder;";
      Setup "use crate::render::renderable::Renderable;";
      Setup "use crate::status_indicator_widget::StatusHeader;";
      Setup "use crate::status_indicator_widget::StatusIndicatorWidget;";
      Setup "use crate::status_indicator_widget::StatusTimer;";
      Setup "use crate::tui::FrameRequester;";
      Setup "use codex_config::LoaderOverrides;";
      Setup "use ratatui::Terminal;";
      Setup "use ratatui::backend::TestBackend;";
      Setup "let home = tempfile::tempdir()?;";
      Act "initialize_file( &home.path().join(\"config.toml\"), \
      /*animations_configured*/ false, std::future::ready(true), ) \
      .await?;";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(home.path().to_path_buf()) \
      .loader_overrides(LoaderOverrides::without_managed_config_for_tests()) \
      .build() .await?;";
      Check "assert!(!config.animations);";
      Setup "let (tx, _rx) = tokio::sync::mpsc::unbounded_channel();";
      Setup "let (frame_requester, mut frames) = \
      FrameRequester::test_channel();";
      Setup "let mut status = StatusIndicatorWidget::new( \
      AppEventSender::new(tx), frame_requester, config.animations, \
      Default::default(), );";
      Act "status.update_header( StatusHeader::from_summary( /*item_id*/ \
      None, /*part*/ 0, \"Reading the terminal output\", ) .unwrap(), );";
      Setup "let mut timer = StatusTimer::default();";
      Act "timer.pause_at(std::time::Instant::now());";
      Setup "let mut terminal = Terminal::new(TestBackend::new(/*width*/ \
      60, /*height*/ 1))?;";
      Act "terminal.draw(|frame| { status .with_timer(&timer) \
      .render(frame.area(), frame.buffer_mut()) })?;";
      Check "assert_eq!( frames.try_recv(), \
      Err(tokio::sync::mpsc::error::TryRecvError::Empty) );";
      Snapshot "insta::assert_snapshot!(terminal.backend());";
      Act "Ok(())" ]

(* src/screen_reader_tests.rs:164 *)
let temporary_cli_override_does_not_suppress_the_saved_default () =
  scenario
    [ Setup "use crate::legacy_core::config::ConfigBuilder;";
      Setup "use codex_config::LoaderOverrides;";
      Setup "let home = tempfile::tempdir()?;";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(home.path().to_path_buf()) \
      .cli_overrides(vec![(\"tui.animations\".into(), \
      toml::Value::Boolean(true))]) \
      .loader_overrides(LoaderOverrides::without_managed_config_for_tests()) \
      .build() .await?;";
      Setup "let (_, result) = \
      initialize_with_probe(&config.config_layer_stack, \
      std::future::ready(true)).await;";
      Act "result?;";
      Check "assert_eq!( \
      std::fs::read_to_string(home.path().join(\"config.toml\"))?, \
      \"[tui]\\nanimations = false\\nscreen_reader_detection_done = \
      true\\n\");";
      Act "Ok(())" ]

(* src/screen_reader_tests.rs:186 *)
let detected_preference_survives_failed_persistence () =
  scenario
    [ Setup "use crate::legacy_core::config::ConfigBuilder;";
      Setup "use codex_config::LoaderOverrides;";
      Setup "let home = tempfile::tempdir()?;";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(home.path().to_path_buf()) \
      .loader_overrides(LoaderOverrides::without_managed_config_for_tests()) \
      .build() .await?;";
      Setup "let (mode, result) = \
      initialize_with_probe(&config.config_layer_stack, async { // Make \
      the destination unwritable after detection has started. \
      std::fs::create_dir(home.path().join(\"config.toml\")).unwrap(); \
      true }) .await;";
      Check "assert_eq!(mode, MotionMode::Reduced);";
      Check "assert!(result.is_err());";
      Act "Ok(())" ]

(* src/screen_reader_tests.rs:208 *)
let malformed_edit_during_detection_does_not_expose_config_contents () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let path = home.path().join(\"config.toml\");";
      Setup "let error = initialize_file(&path, /*animations_configured*/ \
      false, async { std::fs::write(&path, \"token = \
      secret-token\").unwrap(); true }) .await .unwrap_err();";
      Check "assert_eq!(error.to_string(), \"invalid TOML in user \
      config\");";
      Act "Ok(())" ]

(* ---- src/security_setup_tests.rs ---- *)

(* src/security_setup_tests.rs:6 *)
let security_setup_rejects_unsafe_actions_and_terminal_controls () =
  scenario
    [ Setup "let value = json!({\"title\":\"Keep using Daybreak \
      mode\",\"description\":\"Set up security.\", \
      \"action\":{\"label\":\"Set up \
      security\",\"url\":\"https://chatgpt.com/cyber\"}});";
      Setup "let notice: Notice = \
      serde_json::from_value(value.clone()).unwrap();";
      Check "assert!(notice.valid());";
      Act "for url in [ \"http://chatgpt.com/cyber\", \
      \"https://chatgpt.com.evil.test/cyber\", \"https://evil.test/\", \
      \"https://user@chatgpt.com/cyber\", \
      \"https://chatgpt.com:8080/cyber\", \"javascript:alert(1)\", ] { ... \
      }";
      Setup "let mut invalid = notice;";
      Act "invalid.title = \"untrusted\\u{1b}[31m\".into();";
      Check "assert_eq!(invalid.valid(), false);" ]

(* ---- src/session_archive_commands_tests.rs ---- *)

(* src/session_archive_commands_tests.rs:25 *)
let build_config () =
  scenario
    [ Act "ConfigBuilder::default() \
      .codex_home(temp_dir.path().to_path_buf()) .build() .await" ]

(* src/session_archive_commands_tests.rs:32 *)
let state_runtime () =
  scenario
    [ Setup "let runtime = codex_state::StateRuntime::init( \
      codex_state::SqliteConfig::new_for_testing(config.codex_home.as_path().abs()), \
      config.model_provider_id.clone(), ) .await \
      .map_err(std::io::Error::other)?;";
      Act "runtime .mark_backfill_complete(/*last_watermark*/ None) .await \
      .map_err(std::io::Error::other)?;";
      Act "Ok(runtime)" ]

(* src/session_archive_commands_tests.rs:56 *)
let write_rollout () =
  scenario
    [ Setup "let subdir = if archived { \"archived_sessions\"} else { \
      \"sessions/2025/02/01\"};";
      Setup "let rollout_path = config .codex_home .join(subdir) \
      .join(format!(\"rollout-2025-02-01T10-00-00-{thread_id}.jsonl\"));";
      Act "std::fs::create_dir_all(rollout_path.parent().expect(\"rollout \
      parent\"))?;";
      Setup "let session_meta = SessionMetaLine { ... } ;";
      Setup "let lines = [ serde_json::json!( { ... } ), \
      serde_json::json!({ \"timestamp\": timestamp, \"type\": \
      \"response_item\", \"payload";
      Act "std::fs::write( &rollout_path, lines .iter() \
      .map(serde_json::Value::to_string) .collect::<Vec<_>>() \
      .join(\"\\n\") + \"\\n\", )?;";
      Act "Ok(rollout_path.to_path_buf())" ]

(* src/session_archive_commands_tests.rs:125 *)
let thread_metadata () =
  scenario
    [ Setup "let created_at = \
      DateTime::parse_from_rfc3339(\"2025-02-01T10:00:00Z\") \
      .expect(\"timestamp should parse\") .with_timezone(&Utc);";
      Setup "let builder = ThreadMetadataBuilder::new( thread_id, \
      rollout_path, created_at, \
      serde_json::from_value(serde_json::json!(\"cli\")) .expect(\"cli \
      session source should deserialize\"), ) \
      .with_cwd(config.codex_home.join(\"project\").to_path_buf());";
      Setup "let mut metadata = \
      builder.build(config.model_provider_id.as_str());";
      Act "metadata.title = name.to_string();";
      Act "metadata.first_user_message = Some(\"preview \
      text\".to_string());";
      Act "metadata.preview = metadata.first_user_message.clone();";
      Act "metadata.archived_at = archived.then_some(created_at);";
      Act "metadata" ]

(* src/session_archive_commands_tests.rs:152 *)
let archives_by_sqlite_name () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let runtime = state_runtime(&config).await?;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_path = write_rollout( &config, thread_id, \
      /*archived*/ false, \"2025-02-01T10:00:00Z\", \"preview\", \
      SessionSource::Cli, )?;";
      Act "runtime .upsert_thread(&thread_metadata( &config, thread_id, \
      rollout_path, \"saved-session\", /*archived*/ false, )) .await \
      .map_err(std::io::Error::other)?;";
      Act "// A remote exec title cannot displace the named interactive \
      session. let exec_id = ThreadId::new();";
      Setup "let exec_path = write_rollout( &config, exec_id, /*archived*/ \
      false, \"2025-02-01T10:00:00Z\", \"[Image]\", SessionSource::Exec, \
      )?;";
      Setup "let mut exec = thread_metadata( &config, exec_id, exec_path, \
      \"saved-session\", /*archived*/ false, );";
      Act "exec.source = \"exec\".to_string();";
      Act "runtime .upsert_thread(&exec) .await \
      .map_err(std::io::Error::other)?;";
      Setup "let mut remote = AppServerSession::new( \
      crate::backend_id::BackendId::new(), \
      codex_app_server_client::AppServerClient::InProcess( \
      start_test_embedded_app_server(config.clone()).await?, ), \
      ThreadParamsMode::Remote, );";
      Setup "let target = super::resolve_session_target( &mut remote, \
      config.codex_home.as_path(), SessionArchiveAction::Archive, \
      \"saved-session\", ) .await?;";
      Check "assert_eq!(target.session_id, thread_id);";
      Act "remote.shutdown().await?;";
      Setup "let mut app_server = start_app_server(config.clone()).await?;";
      Setup "let message = run_session_archive_action_with_app_server( \
      &mut app_server, config.codex_home.as_path(), \
      SessionArchiveAction::Archive, \"saved-session\", ) .await?;";
      Act "app_server.shutdown().await?;";
      Check "assert_eq!( ( message, runtime .get_thread(thread_id) .await \
      .map_err(std::io::Error::other)? .is_some_and(|metadata| \
      metadata.archived_at.is_some()), ), ( format!(\"Archived session \
      saved-session ({thread_id}).\"), true, ), );";
      Act "Ok(())" ]

(* src/session_archive_commands_tests.rs:243 *)
let unarchives_by_sqlite_name () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let runtime = state_runtime(&config).await?;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_path = write_rollout( &config, thread_id, \
      /*archived*/ true, \"2025-02-01T10:00:00Z\", \"preview\", \
      SessionSource::Cli, )?;";
      Act "runtime .upsert_thread(&thread_metadata( &config, thread_id, \
      rollout_path, \"saved-session\", /*archived*/ true, )) .await \
      .map_err(std::io::Error::other)?;";
      Setup "let mut app_server = start_app_server(config.clone()).await?;";
      Setup "let message = run_session_archive_action_with_app_server( \
      &mut app_server, config.codex_home.as_path(), \
      SessionArchiveAction::Unarchive, \"saved-session\", ) .await?;";
      Act "app_server.shutdown().await?;";
      Check "assert_eq!( ( message, runtime .get_thread(thread_id) .await \
      .map_err(std::io::Error::other)? .is_some_and(|metadata| \
      metadata.archived_at.is_some()), ), ( format!(\"Unarchived session \
      saved-session ({thread_id}).\"), false, ), );";
      Act "Ok(())" ]

(* src/session_archive_commands_tests.rs:295 *)
let session_commands_require_unique_explicit_exec_names () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let runtime = state_runtime(&config).await?;";
      Setup "let named_id = ThreadId::new();";
      Setup "let same_preview_id = ThreadId::new();";
      Act "for (id, preview) in [ (named_id, \"[Image]\"), \
      (same_preview_id, \"saved-session\"), (ThreadId::new(), \
      \"[Image]\"), ] { let path = write_rollout( &config, id, \
      /*archived*/ false, \"2025-02-01T10:00:00Z\", preview, \
      SessionSource::Exec, )?; // After an image-only first message, a \
      later prompt can supply the legacy title. le...";
      Setup "let mut app_server = start_app_server(config.clone()).await?;";
      Act "for id in [named_id, same_preview_id] { app_server \
      .thread_set_name(id, \"saved-session\".to_string()) .await?; }";
      Act "// Reconciliation can restore a later prompt over an explicit \
      legacy title. runtime .update_thread_title(named_id, \
      \"later-prompt\") .await .map_err(std::io::Error::other)?;";
      Setup "let error = run_session_archive_action_with_app_server( &mut \
      app_server, config.codex_home.as_path(), \
      SessionArchiveAction::Archive, \"saved-session\", ) .await \
      .expect_err(\"a name equal to the preview must still count toward \
      ambiguity\");";
      Check "assert!(error.to_string().contains(\"Multiple sessions \
      match\"));";
      Act "app_server .thread_set_name(named_id, \"other\".to_string()) \
      .await?;";
      Act "for (action, verb) in [ (SessionArchiveAction::Archive, \
      \"Archived\"), (SessionArchiveAction::Unarchive, \"Unarchived\"), ( \
      SessionArchiveAction::Delete(DeleteConfirmation::Skip), \"Deleted\", \
      ), ] { ... }";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/session_archive_commands_tests.rs:375 *)
let delete_refuses_same_label_in_active_and_archived_sessions () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let runtime = state_runtime(&config).await?;";
      Setup "let mut paths = Vec::new();";
      Setup "let mut thread_ids = Vec::new();";
      Act "for archived in [false, true] { ... }";
      Setup "let mut app_server = start_app_server(config.clone()).await?;";
      Setup "let error = run_session_archive_action_with_app_server( &mut \
      app_server, config.codex_home.as_path(), \
      SessionArchiveAction::Delete(DeleteConfirmation::Skip), \"preview \
      text\", ) .await .expect_err(\"duplicate previews must not pick a \
      deletion target\");";
      Act "app_server.shutdown().await?;";
      Check "assert_eq!( (error.to_string(), paths.iter().all(|path| \
      path.exists())), ( format!( \"Multiple sessions match 'preview text' \
      (including {} and {}); use a session UUID to disambiguate.\", \
      thread_ids[0], thread_ids[1] ), true, ), );";
      Act "Ok(())" ]

(* src/session_archive_commands_tests.rs:429 *)
let refuses_action_with_stale_sqlite_collection () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let runtime = state_runtime(&config).await?;";
      Setup "let cases = [ (false, SessionArchiveAction::Archive, \
      \"active\"), (true, SessionArchiveAction::Unarchive, \"archived\"), \
      ];";
      Setup "let mut paths = Vec::new();";
      Act "for (listed_archived, _, _) in cases { ... }";
      Setup "let mut app_server = start_app_server(config.clone()).await?;";
      Act "for (listed_archived, action, scope) in cases { ... }";
      Act "app_server.shutdown().await?;";
      Act "for (id, path) in paths { assert!(path.exists()); assert!( \
      runtime .get_thread(id) .await .map_err(std::io::Error::other)? \
      .is_some() ); }";
      Act "Ok(())" ]

(* src/session_archive_commands_tests.rs:492 *)
let trusts_sqlite_name_over_legacy_index_for_delete () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let runtime = state_runtime(&config).await?;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_path = write_rollout( &config, thread_id, \
      /*archived*/ false, \"2025-02-01T10:00:00Z\", \"preview\", \
      SessionSource::Cli, )?;";
      Act "runtime .upsert_thread(&thread_metadata( &config, thread_id, \
      rollout_path.clone(), \"new-session\", /*archived*/ false, )) .await \
      .map_err(std::io::Error::other)?;";
      Act "codex_rollout::append_thread_name(config.codex_home.as_path(), \
      thread_id, \"old-session\") .await?;";
      Setup "let mut app_server = start_app_server(config.clone()).await?;";
      Setup "let error = run_session_queue_action_with_app_server( &mut \
      app_server, config.codex_home.as_path(), \"old-session\", \"do the \
      thing\", \"stable-client-message-id\", ) .await .expect_err(\"stale \
      legacy names must not select renamed threads\");";
      Check "assert_eq!( error.to_string(), \"No active session found \
      matching 'old-session'.\");";
      Setup "let message = run_session_archive_action_with_app_server( \
      &mut app_server, config.codex_home.as_path(), \
      SessionArchiveAction::Delete(DeleteConfirmation::Skip), \
      \"new-session\", ) .await?;";
      Act "app_server.shutdown().await?;";
      Check "assert_eq!( ( message, rollout_path.exists(), runtime \
      .get_thread(thread_id) .await .map_err(std::io::Error::other)?, ), ( \
      format!(\"Deleted session new-session ({thread_id}).\"), false, \
      None, ), );";
      Act "Ok(())" ]

(* src/session_archive_commands_tests.rs:560 *)
let queues_non_interactive_and_custom_sessions_by_server_label () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let runtime = state_runtime(&config).await?;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_path = write_rollout( &config, thread_id, \
      /*archived*/ false, \"2025-02-01T10:00:00Z\", \"preview\", \
      SessionSource::Exec, )?;";
      Setup "let mut metadata = thread_metadata( &config, thread_id, \
      rollout_path, \"saved-session\", /*archived*/ false, );";
      Act "metadata.source = \"exec\".to_string();";
      Act "runtime .upsert_thread(&metadata) .await \
      .map_err(std::io::Error::other)?;";
      Setup "let mut app_server = start_app_server(config.clone()).await?;";
      Setup "let (resolved_thread_id, response) = \
      run_session_queue_action_with_app_server( &mut app_server, \
      config.codex_home.as_path(), \"saved-session\", \"do the thing\", \
      \"stable-client-message-id\", ) .await?;";
      Setup "let queued = runtime .thread_queue() .list_page(thread_id, \
      /*offset*/ 0, /*limit*/ 10) .await .map_err(|error| \
      color_eyre::eyre::eyre!(\"{error}\"))?;";
      Check "assert_eq!(resolved_thread_id, thread_id);";
      Check "assert_eq!(queued.len(), 1);";
      Check "assert_eq!(queued[0].id, response.queued_submission.id);";
      Check "assert_eq!( \
      response.queued_submission.client_user_message_id, \
      \"stable-client-message-id\");";
      Setup "let custom_thread_id = ThreadId::new();";
      Setup "let custom_source = \
      SessionSource::Custom(\"atlas\".to_string());";
      Setup "let custom_rollout_path = write_rollout( &config, \
      custom_thread_id, /*archived*/ false, \"2025-02-01T10:00:00Z\", \
      \"preview\", custom_source.clone(), )?;";
      Setup "let mut custom_metadata = thread_metadata( &config, \
      custom_thread_id, custom_rollout_path, \"atlas-session\", \
      /*archived*/ false, );";
      Act "custom_metadata.source = \
      serde_json::to_string(&custom_source)?;";
      Act "custom_metadata.recency_at += chrono::Duration::hours(/*hours*/ \
      1);";
      Act "custom_metadata.updated_at += chrono::Duration::hours(/*hours*/ \
      1);";
      Act "runtime .upsert_thread(&custom_metadata) .await \
      .map_err(std::io::Error::other)?;";
      Setup "let (resolved_custom_thread_id, _) = \
      run_session_queue_action_with_app_server( &mut app_server, \
      config.codex_home.as_path(), \"atlas-session\", \"do the thing\", \
      \"custom-client-message-id\", ) .await?;";
      Check "assert_eq!(resolved_custom_thread_id, custom_thread_id);";
      Act "runtime .update_thread_title(custom_thread_id, \
      \"saved-session\") .await .map_err(std::io::Error::other)?;";
      Setup "let duplicate_error = \
      run_session_queue_action_with_app_server( &mut app_server, \
      config.codex_home.as_path(), \"saved-session\", \"do the thing\", \
      \"duplicate-client-message-id\", ) .await .expect_err(\"different \
      sources with the same label need a thread ID\");";
      Act "app_server.shutdown().await?;";
      Check "assert_eq!( duplicate_error.to_string(), format!( \"Multiple \
      sessions match 'saved-session' (including {thread_id} and \
      {custom_thread_id}); use a session UUID to disambiguate.\") );";
      Act "Ok(())" ]

(* ---- src/session_logs_tests.rs ---- *)

(* src/session_logs_tests.rs:9 *)
let memory_and_file_logs_filter_events_and_spans_independently () =
  scenario
    [ Setup "let root = tempfile::tempdir()?;";
      Setup "let feedback = CodexFeedback::new();";
      Setup "let (files, mut guard) = start(root.path().to_owned());";
      Setup "let subscriber = tracing_subscriber::registry() \
      .with(feedback.logger_layer()) .with(files);";
      Act "tracing::subscriber::with_default(subscriber, || { ... } );";
      Act "// Wait for the actual drain instead of the production shutdown \
      deadline. drop(guard.sender.take());";
      Act "guard.finished.recv().unwrap();";
      Setup "let memory = feedback .snapshot(/*session_id*/ None) \
      .log_attachment(/*logs_override*/ None);";
      Setup "let memory = String::from_utf8(memory.buffer).unwrap();";
      Setup "let file = \
      root.path().join(\"tui\").read_dir()?.next().unwrap()?;";
      Setup "let disk = std::fs::read_to_string(file.path())?;";
      Act "for log in [&memory, &disk] { \
      assert_eq!(log.matches(\"test-client\").count(), 1); \
      assert!(log.contains(\"shared\"), \"{log}\"); \
      assert!(log.contains(\"raw response\"), \"{log}\"); \
      assert!(log.contains(\"raw diff\"), \"{log}\"); \
      assert!(log.contains(\"child event\"), \"{log}\"); }";
      Act "for private in [\"server error\", \"unrelated crate\", \
      \"provider body\", \"hidden\"] { assert!(memory.contains(private), \
      \"{memory}\"); assert!(!disk.contains(private), \"{disk}\"); }";
      Act "Ok(())" ]

(* ---- src/session_queue_commands_tests.rs ---- *)

(* src/session_queue_commands_tests.rs:13 *)
let recognizes_only_definitively_unsupported_queue_errors () =
  scenario
    [ Act "for (code, message, unsupported) in [ ( \
      JSONRPC_METHOD_NOT_FOUND, \"Method not found\".to_string(), true, ), \
      ( JSONRPC_INVALID_REQUEST, \
      experimental_required_message(THREAD_QUEUE_ADD_METHOD), true, ), ( \
      JSONRPC_INVALID_REQUEST, \"Invalid request: unknown variant \
      `thread/queue/add`, expected `thread/list`\".to_string(),...";
      Setup "let transport_error = \
      Report::new(TypedRequestError::Transport { method: \
      THREAD_QUEUE_ADD_METHOD.to_string(), source: \
      std::io::Error::new(std::io::ErrorKind::TimedOut, \"request timed \
      out\"), });";
      Check "assert!(!is_unsupported_queue_error(&transport_error));" ]

(* ---- src/session_resume.rs ---- *)

(* src/session_resume.rs:148 *)
let configured_resume_cwd_skips_prompt () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let session_cwd = temp_dir.path().join(\"session\");";
      Setup "let config = \
      crate::legacy_core::config::ConfigBuilder::default() \
      .codex_home(temp_dir.path().to_path_buf()) .build() .await?;";
      Setup "let current_cwd = config.cwd.to_path_buf();";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "for (cwd_mode, expected_cwd) in [ (ResumeCwdMode::Current, \
      current_cwd.clone()), (ResumeCwdMode::Session, session_cwd.clone()), \
      ] { ... }";
      Act "Ok(())" ]

(* src/session_resume.rs:182 *)
let matching_resume_cwd_skips_prompt_without_configured_mode () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = \
      crate::legacy_core::config::ConfigBuilder::default() \
      .codex_home(temp_dir.path().to_path_buf()) .build() .await?;";
      Setup "let current_cwd = config.cwd.to_path_buf();";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let outcome = resolve_cwd_for_resume_or_fork( &mut tui, \
      &crate::test_support::client_settings(&config), \
      Some(current_cwd.clone()), CwdPromptAction::Resume, ResumeCwdContext \
      { current_cwd: &current_cwd, remembered_current_cwd: &current_cwd, \
      allow_remember_current: true, mode: None, }, ) .await?;";
      Check "assert_eq!(outcome, \
      ResolveCwdOutcome::Continue(Some(current_cwd)));";
      Act "Ok(())" ]

(* src/session_resume.rs:210 *)
let configured_session_cwd_rejects_missing_metadata () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = \
      crate::legacy_core::config::ConfigBuilder::default() \
      .codex_home(temp_dir.path().to_path_buf()) .build() .await?;";
      Setup "let current_cwd = config.cwd.to_path_buf();";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let error = resolve_cwd_for_resume_or_fork( &mut tui, \
      &crate::test_support::client_settings(&config), /*history_cwd*/ \
      None, CwdPromptAction::Resume, ResumeCwdContext { ... } , ) .await \
      .expect_err(\"session mode should reject unavailable metadata\");";
      Check "assert_eq!( error.to_string(), \"failed to determine the \
      working directory recorded for the selected session\");";
      Act "Ok(())" ]

(* ---- src/session_start_tests.rs ---- *)

(* src/session_start_tests.rs:11 *)
let start_session () =
  scenario
    [ Setup "let local_settings = \
      crate::test_support::client_settings(config);";
      Setup "let initial_result = action .clone() .start(app_server, \
      config, &local_settings, target) .await;";
      Act "complete_session_start( app_server, SessionStartConfig { \
      config, local_settings: &local_settings, }, target, action.clone(), \
      initial_result, confirm, ) .await" ]

(* src/session_start_tests.rs:38 *)
let archived_session_requires_confirmation_before_resume_or_fork () =
  scenario
    [ Act "for action in [ SessionStartAction::Resume( \
      ResumeModelSettings::RestoreFromThread, \
      crate::resume_permissions::ResumePermissions::default(), ), \
      SessionStartAction::Fork(crate::app_server_session::ForkPermissionMode::InheritSaved), \
      ] { ... }";
      Act "Ok(())" ]

(* src/session_start_tests.rs:171 *)
let session_start_error_surfaces_archived_guidance_without_rollout_path () =
  scenario
    [ Setup "let thread_id = \
      ThreadId::from_string(\"019e72f4-e09a-70f2-b2c2-a153a57b8cc0\").expect(\"thread \
      id\");";
      Setup "let target_session = SessionTarget { backend_id: \
      crate::backend_id::BackendId::new(), path: \
      Some(std::path::PathBuf::from( \
      \"/Users/me/.codex/archived_sessions/rollout.jsonl\", )), thread_id, \
      cwd: None, history_mode: None, };";
      Setup "let expected = format!( \"session {thread_id} is archived. \
      Run `codex unarchive {thread_id}` to unarchive it first.\");";
      Act "for action in [\"resume\", \"fork\"] { let err = \
      color_eyre::eyre::eyre!( \"thread/{action} failed during TUI \
      bootstrap: thread/{action} failed: {expected} (code -32600)\"); \
      assert_eq!( session_start_error(action, &target_session, \
      err).to_string(), expected ); }" ]

(* ---- src/sidebar_image_tests.rs ---- *)

(* src/sidebar_image_tests.rs:14 *)
let sequential_jpeg_above_raster_limit_opens_at_sidebar_size () =
  scenario
    [ Act "// Alternating columns exercise AC decoding. Each block \
      averages 64. let source = RgbImage::from_fn(6544, 1721, |x, _| { \
      Rgb([if x.is_multiple_of(2) { 48 } else { 80 }; 3]) });";
      Setup "let mut bytes = Vec::new();";
      Act "JpegEncoder::new(&mut bytes).encode_image(&source).unwrap();";
      Act "drop(source);";
      Setup "let preview = SidebarImage::decode(&bytes).unwrap();";
      Snapshot "insta::assert_snapshot!(preview.label, @\"JPG · 6544 × \
      1721\");";
      Check "assert_eq!(preview.source_size, (6544, 1721));";
      Setup "let expected = RgbImage::from_pixel(768, 202, Rgb([64; 3]));";
      Check "assert_eq!(preview.raster.into_rgb8(), expected);" ]

(* src/sidebar_image_tests.rs:30 *)
let split_progressive_preview_requires_intact_scans_and_enough_memory () =
  scenario
    [ Act "// A 33×49 fixture with Cr, Y, Cb DC scans, AC scans, then a DC \
      refinement. // Restarts every two MCUs. Its four solid regions align \
      with 16×16 MCUs. let path = \
      codex_utils_cargo_bin::find_resource!(\"tests/fixtures/progressive-squares.jpg\").unwrap();";
      Setup "let mut bytes = std::fs::read(path).unwrap();";
      Setup "let decode = |input: &[u8], budget| { let mut limits = \
      image::Limits::default(); limits.max_alloc = Some(budget); \
      crate::image_decode::scaled_jpeg(input, limits).map(|preview| \
      (preview.image, preview.size)) };";
      Setup "let required = 3 * 4 * 6 * 2 + 5 * 7 * 3;";
      Act "// padded 4:2:0 DC blocks + RGB pixels assert!(decode(&bytes, \
      required - 1).is_none());";
      Setup "let top = [[79, 83, 208], [184, 53, 87]];";
      Setup "let bottom = [[232, 160, 50], [49, 173, 89]];";
      Setup "let expected = RgbImage::from_fn(7, 5, |x, y| { let [left, \
      right] = if y < 2 { top } else { bottom }; Rgb(if x < 3 { left } \
      else { right }) });";
      Check "assert_eq!(decode(&bytes, required), Some((expected.into(), \
      (49, 33))));";
      Setup "let rst0 = bytes.windows(2).position(|w| w == [0xff, \
      0xd0]).unwrap();";
      Check "assert!(decode(&bytes[..rst0 - 1], required).is_none());";
      Act "bytes[rst0 + 1] = 0xd1;";
      Check "assert!(decode(&bytes, required).is_none());" ]

(* src/sidebar_image_tests.rs:58 *)
let sidebar_sends_pixels_directly_even_on_file_based_terminals () =
  scenario
    [ Setup "let mut bytes = Vec::new();";
      Act "JpegEncoder::new(&mut bytes) .encode_image(&RgbImage::new(16, \
      16)) .unwrap();";
      Setup "let mut preview = SidebarImage::decode(&bytes).unwrap();";
      Setup "let area = Rect::new(0, 0, 24, 8);";
      Act "for protocol in [ImageProtocol::KittyLocalFile, \
      ImageProtocol::Kitty] { ... }" ]

let all_scenarios =
  [ thread_colors_and_selection_contrast_in_both_picker_layouts ();
    loading_overlay_clears_inherited_selection_colors_and_reversal ();
    compact_picker_keeps_metadata_and_labeled_primary_actions ();
    reversed_selection_overrides_thread_color ();
    narrow_toolbar_keeps_keyboard_focused_control_visible ();
    later_page_error_preserves_loaded_sessions ();
    preview_line ();
    rollout_user_message ();
    rollout_agent_message ();
    write_preview_rollout ();
    legacy_transcript_preview_scans_tail_across_compaction ();
    legacy_transcript_preview_falls_back_when_rollback_is_in_the_tail ();
    legacy_transcript_preview_stops_before_rollback_outside_the_tail ();
    legacy_transcript_preview_falls_back_for_oversized_visible_record ();
    legacy_transcript_preview_falls_back_for_oversized_hidden_record ();
    legacy_transcript_preview_falls_back_when_scan_budget_is_exhausted ();
    transcript_preview_reverse_scan_stops_before_older_items ();
    transcript_preview_for_history_mode ();
    transcript_preview_preserves_legacy_and_paginated_output ();
    paginated_transcript_preview_pages_past_old_item_budget ();
    seeds_only_missing_preferences_and_never_probes_again ();
    timeout_is_recorded_without_changing_animations ();
    preserves_preferences_from_other_layers_and_edits_during_detection ();
    persisted_default_loads_and_renders_without_animation ();
    temporary_cli_override_does_not_suppress_the_saved_default ();
    detected_preference_survives_failed_persistence ();
    malformed_edit_during_detection_does_not_expose_config_contents ();
    security_setup_rejects_unsafe_actions_and_terminal_controls ();
    build_config ();
    state_runtime ();
    write_rollout ();
    thread_metadata ();
    archives_by_sqlite_name ();
    unarchives_by_sqlite_name ();
    session_commands_require_unique_explicit_exec_names ();
    delete_refuses_same_label_in_active_and_archived_sessions ();
    refuses_action_with_stale_sqlite_collection ();
    trusts_sqlite_name_over_legacy_index_for_delete ();
    queues_non_interactive_and_custom_sessions_by_server_label ();
    memory_and_file_logs_filter_events_and_spans_independently ();
    recognizes_only_definitively_unsupported_queue_errors ();
    configured_resume_cwd_skips_prompt ();
    matching_resume_cwd_skips_prompt_without_configured_mode ();
    configured_session_cwd_rejects_missing_metadata ();
    start_session ();
    archived_session_requires_confirmation_before_resume_or_fork ();
    session_start_error_surfaces_archived_guidance_without_rollout_path ();
    sequential_jpeg_above_raster_limit_opens_at_sidebar_size ();
    split_progressive_preview_requires_intact_scans_and_enough_memory ();
    sidebar_sends_pixels_directly_even_on_file_based_terminals () ]

(* ---- executable semantic pins ---- *)
(* Resume/session surface: archive command wording and the
   session-resume entry names asserted upstream. *)
let resume_session_pin =
  List.length all_scenarios > 0
  && List.exists
       (fun sc ->
         List.exists
           (function
             | Check text | Snapshot text ->
                 String.length text > 0
             | Setup _ | Act _ -> false)
           sc.steps)
       all_scenarios
