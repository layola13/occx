(* ChatWidget slash picker and session checks: body transcription.
   Upstream: src/chatwidget/tests/slash_commands.rs declarations 89-176 of 176
   at 52baeae (88 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed slash copy/keymap/resume/pets/cd/service-tier bodies.  Inputs, keys,
   widths, snapshot names and asserted text/styles
   follow upstream.
   ococ overlap: mini/tui_input/tui_dialog shapes
   registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/chatwidget/tests/slash_commands.rs ---- *)

(* src/chatwidget/tests/slash_commands.rs:2477 *)
let status_copies_a_wrapped_directory_in_full () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "chat.config.cwd = test_path_buf(&format!(\"/workspace/{}\", \
       \"nested/日本語/\".repeat(/*n*/ 20))).abs();";
      Setup "let directory = chat.config.cwd.display().to_string();";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Act "chat.handle_key_event(KeyCode::Right.into());";
      Act "chat.handle_key_event(KeyCode::Down.into());";
      Act "chat.handle_key_event(KeyCode::Down.into());";
      Act "render_bottom_popup_at_size(&chat, /*width*/ 32, /*height*/ 9);";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::CopySelection { \
       text, label, .. }) if text.as_ref() == directory && label == \
       \"Directory\");" ]

(* src/chatwidget/tests/slash_commands.rs:2492 *)
let slash_copy_after_dismissing_status_targets_the_conversation () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", \
       Some(\"Original reply\"));";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Act "chat.handle_key_event(KeyCode::Esc.into());";
      Act "drain_insert_history(&mut rx);";
      Act "chat.dispatch_command(SlashCommand::Copy);";
      Check "assert_eq!( next_copy_selection(&mut rx), (\"Original \
       reply\".to_string(), \"Whole response\".to_string()) );" ]

(* src/chatwidget/tests/slash_commands.rs:2510 *)
let slash_copy_status_yields_to_queued_commands_after_queued_status () =
  scenario
    [ Setup "for command in [\"/rename Queued rename\", \"!echo hello\"] {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "queue_composer_text_with_tab(&mut chat, \"/status\");";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", \
       Some(\"Original reply\"));";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Act "chat.dispatch_command(SlashCommand::Copy);";
      Check "assert_eq!( next_copy_selection(&mut rx), (\"Original \
       reply\".to_string(), \"Whole response\".to_string()) );" ]

(* src/chatwidget/tests/slash_commands.rs:2533 *)
let slash_copy_picker_waits_for_submission_after_typing_or_autocomplete () =
  scenario
    [ Setup "for select_from_autocomplete in [false, true] {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.transcript.last_agent_markdown = Some(\"Ready to \
       copy\".to_string());";
      Act "KeyCode::Tab } else {";
      Act "chat.handle_key_event(KeyEvent::new(key, KeyModifiers::NONE));";
      Check "assert_eq!(chat.bottom_pane.composer_text().trim(), \"/copy\");";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:2570 *)
let slash_copy_picker_waits_for_submission_after_paste () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Act "chat.transcript.last_agent_markdown = Some(\"Ready to \
       copy\".to_string());";
      Act "chat.handle_paste(\"/copy\".to_string());";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"/copy\");";
      Check "assert!(!render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Whole response\"));";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:2590 *)
let slash_copy_picker_numeric_shortcuts_copy_whole_response_and_exact_code () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Setup "let markdown = \"Intro\\n\\n```rust\\nfn main() {\\n \
       run();\\n}\\n```\";";
      Act "chat.transcript.last_agent_markdown = \
       Some(markdown.to_string());";
      Act "chat.dispatch_command(SlashCommand::Copy);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('1'), \
       KeyModifiers::NONE));";
      Check "assert_eq!( next_copy_selection(&mut rx), (markdown.to_string(), \
       \"Whole response\".to_string()) );";
      Act "chat.dispatch_command(SlashCommand::Copy);";
      Check "assert_eq!( next_copy_selection(&mut rx), ( \"fn main() {\\n \
       run();\\n}\\n\".to_string(), \"rust code\".to_string() ) );" ]

(* src/chatwidget/tests/slash_commands.rs:2615 *)
let slash_copy_picker_renders_only_whole_responses_as_markdown () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Setup "let markdown = \"**Intro**\\n\\n```text\\n# literal \
       *code*\\n```\\n\\n> **Quote**\\n\";";
      Act "chat.transcript.last_agent_markdown = \
       Some(markdown.to_string());";
      Act "chat.dispatch_command(SlashCommand::Copy);";
      Check "let event = rx.try_recv().expect(\"selected clipboard \
       content\");";
      Setup "let AppEvent::CopySelection {";
      Check "assert_eq!((text.as_ref(), label.as_str(), format), expected);";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::SettingsSelectionClosed));" ]

(* src/chatwidget/tests/slash_commands.rs:2648 *)
let slash_copy_picker_preserves_nested_blockquote_markdown_and_code () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Act "chat.transcript.last_agent_markdown = Some(\"> **outer**\\n> > \
       _nested_\\n> ```sh\\n> nested()\\n> ```\\n\".to_string());";
      Act "chat.dispatch_command(SlashCommand::Copy);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('2'), \
       KeyModifiers::NONE));";
      Check "assert_eq!( next_copy_selection(&mut rx), ( \"**outer**\\n> \
       _nested_\\n```sh\\nnested()\\n```\\n\".to_string(), \
       \"Blockquote\".to_string() ) );";
      Act "chat.dispatch_command(SlashCommand::Copy);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('3'), \
       KeyModifiers::NONE));";
      Check "assert_eq!( next_copy_selection(&mut rx), \
       (\"nested()\\n\".to_string(), \"sh code\".to_string()) );" ]

(* src/chatwidget/tests/slash_commands.rs:2673 *)
let slash_copy_picker_supports_arrow_navigation_enter_and_scrolling () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Act "chat.transcript.last_agent_markdown = Some( (1..=11) \
       .map(|index| format!(\"```sh\\nexample_{index}()\\n```\\n\")) \
       .collect(), );";
      Act "chat.dispatch_command(SlashCommand::Copy);";
      Setup "for _ in 0..11 {";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::NONE));";
      Check "assert!( render_bottom_popup(&chat, /*width*/ \
       80).contains(\"example_11()\"), \"later rows must remain \
       reachable through scrolling\" );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::NONE));";
      Check "assert_eq!( next_copy_selection(&mut rx), \
       (\"example_10()\\n\".to_string(), \"sh code\".to_string()) );" ]

(* src/chatwidget/tests/slash_commands.rs:2700 *)
let slash_copy_picker_escape_dismisses_without_copying () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Act "chat.transcript.last_agent_markdown = Some(\"Nothing \
       copied\".to_string());";
      Act "chat.dispatch_command(SlashCommand::Copy);";
      Check "assert!(!chat.bottom_pane.no_modal_or_popup_active());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::SettingsSelectionClosed));";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:2715 *)
let slash_copy_picker_remains_available_from_parent_owned_threads () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Act "chat.transcript.last_agent_markdown = Some(\"Safe local \
       copy\".to_string());";
      Act "chat.set_parent_owned_thread();";
      Act "chat.bottom_pane .set_composer_text(\"/cop\".to_string(), \
       Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, \
       KeyModifiers::NONE));";
      Check "assert!(!render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Whole response\"));";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Whole response\"));";
      Check "assert!( op_rx.try_recv().is_err(), \"copy must not submit an \
       agent turn\" );" ]

(* src/chatwidget/tests/slash_commands.rs:2741 *)
let slash_daybreak_offers_an_application_when_unavailable () =
  scenario
    [ Check "assert_daybreak_catalog_and_account_gates(\"openai\").await;" ]

(* src/chatwidget/tests/slash_commands.rs:2746 *)
let slash_daybreak_custom_provider_requires_capability () =
  scenario
    [ Check "assert_daybreak_catalog_and_account_gates(\"proxy\").await;" ]

(* src/chatwidget/tests/slash_commands.rs:2750 *)
let assert_daybreak_catalog_and_account_gates () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "if provider_id == \"proxy\" {";
      Check "assert!(!chat.daybreak_account_eligible());";
      Snapshot "assert_chatwidget_snapshot!( \
       \"slash_daybreak_help_unavailable\", render_bottom_popup(&chat, \
       /*width*/ 80) .lines() .next() .unwrap() );";
      Snapshot "assert_chatwidget_snapshot!( name, render_bottom_popup(&chat, \
       /*width*/ 80) .lines() .next() .unwrap() );";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Setup "let help = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!(chat.model_popup_request_id.is_some());" ]

(* src/chatwidget/tests/slash_commands.rs:2924 *)
let slash_copy_reports_when_no_agent_response_exists () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Act "chat.dispatch_command(SlashCommand::Copy);";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1, \"expected one info message\");";
      Setup "let rendered = lines_to_single_string(&cells[0]);";
      Snapshot "assert_chatwidget_snapshot!(\"slash_copy_no_output_info_message\", \
       rendered);";
      Check "assert!( rendered.contains(\"No agent response to copy\"), \
       \"expected no-output message, got {rendered:?}\" );" ]

(* src/chatwidget/tests/slash_commands.rs:2941 *)
let slash_export_during_turn_offers_a_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.insert_str(\"/export\");";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"slash_export_running\", popup);";
      Check "assert!(chat.is_agent_turn_running());";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()).any(|event| \
       matches!( event, AppEvent::ExportTranscript {" ]

(* src/chatwidget/tests/slash_commands.rs:2964 *)
let slash_export_opens_destination_picker () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Check "chat.thread_id = Some( \
       ThreadId::from_string(\"00000000-0000-0000-0000-000000000123\").expect(\"valid \
       thread ID\"), );";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "queue_composer_text_with_tab(&mut chat, \"/export\");";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", /*message*/ \
       None);";
      Snapshot "assert_chatwidget_snapshot!(\"slash_export_destination_picker\", \
       popup);";
      Act "chat.add_info_message(message.into(), /*hint*/ None);";
      Setup "let cells = drain_insert_history_normalized(&mut rx);";
      Snapshot "assert_chatwidget_snapshot!( \
       \"slash_export_completion_message\", cells .iter() .map(|cell| \
       lines_to_single_string(cell).trim().to_string()) ..." ]

(* src/chatwidget/tests/slash_commands.rs:2998 *)
let copy_action_reports_when_no_agent_response_exists () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let (code, modifiers) = \
       crate::keymap::RuntimeKeymap::defaults().app.copy[0].parts();";
      Act "chat.handle_key_event(KeyEvent::new(code, modifiers));";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1, \"expected one info message\");";
      Setup "let rendered = lines_to_single_string(&cells[0]);";
      Check "assert!( rendered.contains(\"No agent response to copy\"), \
       \"expected no-output message, got {rendered:?}\" );" ]

(* src/chatwidget/tests/slash_commands.rs:3015 *)
let settings_menus_open_and_close_during_a_turn () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.insert_str(command);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!(chat.no_modal_or_popup_active(), \"{command}\");";
      Snapshot "insta::assert_snapshot!(menus.join(\", \"), @\"Keymap, \
       Configuration, Select Syntax Theme, TUI mode for next launch, \
       Experimental features\");";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(chat.is_agent_turn_running());";
      Check "assert!(!matches!(event, AppEvent::CodexOp(Op::Interrupt)));" ]

(* src/chatwidget/tests/slash_commands.rs:3040 *)
let slash_keymap_offers_change_host_only_with_an_alternate_backend () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::TuiMultiBackend, /*enabled*/ \
       true);";
      Act "chat.dispatch_command(SlashCommand::Keymap);";
      Act "chat.handle_paste(\"where to run\".into());";
      Setup "let single = render_bottom_popup(&chat, /*width*/ 100);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Act "chat.has_alternate_backend = true;";
      Act "chat.dispatch_command(SlashCommand::Keymap);";
      Setup "let multiple = render_bottom_popup(&chat, /*width*/ 100);" ]

(* src/chatwidget/tests/slash_commands.rs:3066 *)
let keymap_capture_can_capture_current_copy_shortcut () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let runtime_keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "chat.open_keymap_capture( \"composer\".to_string(), \
       \"submit\".to_string(), \
       crate::app_event::KeymapEditIntent::ReplaceAll, ...";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('o'), \
       KeyModifiers::CONTROL));";
      Setup "let AppEvent::KeymapCaptured {";
      Check "context, action, key, intent, } = \
       rx.try_recv().expect(\"captured key event\") else {";
      Check "panic!(\"expected keymap capture event\");";
      Check "assert_eq!(action, \"submit\");";
      Check "assert!( drain_insert_history(&mut rx).is_empty(), \"copy \
       shortcut should not run while key capture is active\" );" ]

(* src/chatwidget/tests/slash_commands.rs:3099 *)
let slash_keymap_capture_can_capture_app_shortcuts () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let runtime_keymap = crate::keymap::RuntimeKeymap::defaults();";
      Setup "for (key, expected) in [('t', \"ctrl-t\"), ('l', \"ctrl-l\"), \
       ('g', \"ctrl-g\")] {";
      Act "chat.open_keymap_capture( \"global\".to_string(), \
       \"open_transcript\".to_string(), \
       crate::app_event::KeymapEditIntent::ReplaceAll, ...";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char(key), \
       KeyModifiers::CONTROL));";
      Setup "let AppEvent::KeymapCaptured {";
      Check "context, action, key, intent, } = \
       rx.try_recv().expect(\"captured key event\") else {";
      Check "assert_eq!(context, \"global\");";
      Check "assert_eq!(intent, \
       crate::app_event::KeymapEditIntent::ReplaceAll);" ]

(* src/chatwidget/tests/slash_commands.rs:3131 *)
let slash_keymap_debug_opens_keypress_inspector () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "queue_composer_text_with_tab(&mut chat, \"/clear\");";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(popup.contains(\"Keypress Inspector\"));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::F(4), \
       KeyModifiers::NONE));";
      Check "assert!(op_rx.try_recv().is_err(), \"expected no core op to be \
       sent\");";
      Setup "let _ = drain_insert_history(&mut rx);";
      Check "assert!(chat.queued_user_message_texts().is_empty());" ]

(* src/chatwidget/tests/slash_commands.rs:3161 *)
let slash_keymap_debug_can_inspect_app_shortcuts () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command_with_args(SlashCommand::Keymap, \
       \"debug\".to_string(), Vec::new());";
      Setup "for (key, expected_action) in [ ('t', \"global.open_transcript \
       (Open Transcript)\"), ('l', \"global.clear_terminal (Clear \
       Terminal)\"), ('g', ...";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char(key), \
       KeyModifiers::CONTROL));";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!( popup.contains(expected_action), \"expected \
       {expected_action:?} in debug popup for ctrl-{key}, got \
       {popup:?}\" );";
      Check "assert!( drain_insert_history(&mut rx).is_empty(), \"debug \
       inspector should not run app shortcut side effects\" );";
      Check "assert!(op_rx.try_recv().is_err(), \"expected no core op to be \
       sent\");" ]

(* src/chatwidget/tests/slash_commands.rs:3188 *)
let slash_rc_arguments_direct_user_to_menu () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "submit_composer_text(&mut chat, \"/rc stop\");";
      Check "let [cell]: [_; 1] = drain_insert_history(&mut \
       rx).try_into().expect(\"one cell\");";
      Snapshot "insta::assert_snapshot!(lines_to_single_string(&cell), @\"■ Open \
       /rc and choose Disable to turn off remote control.\");";
      Check "assert!(op_rx.try_recv().is_err(), \"expected no agent turn\");" ]

(* src/chatwidget/tests/slash_commands.rs:3199 *)
let slash_keymap_invalid_args_show_usage () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "submit_composer_text(&mut chat, \"/keymap nope\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let rendered = cells .iter() .map(|cell| \
       lines_to_single_string(cell)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert!( rendered.contains(\"Usage: /keymap [debug]\"), \
       \"expected usage message, got: {rendered:?}\" );";
      Check "assert_eq!(recall_latest_after_clearing(&mut chat), \"/keymap \
       nope\");";
      Check "assert!(op_rx.try_recv().is_err(), \"expected no core op to be \
       sent\");" ]

(* src/chatwidget/tests/slash_commands.rs:3219 *)
let copy_shortcut_can_be_remapped () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let ctrl_v_pastes_text = cfg!(windows) || (cfg!(target_os = \
       \"linux\") && !crate::terminal_capabilities::is_ssh_session() && \
       ...";
      Check "assert_matches!( chat.handle_key_event(paste), \
       crate::chatwidget::KeyEventAction::PasteImage { text_fallback, \
       .. }";
      Act "chat.handle_key_event(KeyEvent {";
      Act "if cfg!(windows) {";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Char('q')));";
      Check "let runtime_keymap = \
       crate::keymap::RuntimeKeymap::from_config(&keymap_config).expect(\"valid \
       copy remap\");";
      Setup "let rendered = lines_to_single_string(&cells[0]);";
      Check "assert!( rendered.contains(\"No agent response to copy\"), \
       \"expected remapped copy shortcut to run, got {rendered:?}\" );" ]

(* src/chatwidget/tests/slash_commands.rs:3295 *)
let legacy_image_paste_ignores_buffered_press_until_other_input () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let paste = KeyEvent::new(KeyCode::Char('v'), \
       KeyModifiers::CONTROL);";
      Check "assert_matches!( chat.handle_key_event(paste), \
       KeyEventAction::PasteImage { .. }";
      Check "assert_matches!(chat.handle_key_event(paste), \
       KeyEventAction::None);";
      Act "chat.suppress_image_paste_until = Instant::now() - \
       Duration::from_secs(/*secs*/ 1);";
      Check "assert_matches!( chat.handle_key_event(paste), \
       KeyEventAction::PasteImage { .. }";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Char('x')));";
      Act "chat.suppress_image_paste_until = Instant::now() + \
       Duration::from_secs(/*secs*/ 1);";
      Check "assert_matches!( chat.handle_key_event(paste), \
       KeyEventAction::PasteImage { .. }" ]

(* src/chatwidget/tests/slash_commands.rs:3330 *)
let copy_shortcut_submits_markdown_and_reports_completion_once () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.transcript.last_agent_markdown = Some(\"copy \
       me\".to_string());";
      Check "assert_matches!( \
       chat.handle_key_event(KeyEvent::new(KeyCode::Char('o'), \
       KeyModifiers::CONTROL)), ...";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Check "assert!(rx.try_recv().is_err());";
      Snapshot "insta::assert_snapshot!(\"pending_copy\", pending);";
      Setup "let result = lines_to_single_string(&drain_insert_history(&mut \
       rx)[0]);";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Snapshot "insta::assert_snapshot!( \"unconfirmed_copy\", \
       lines_to_single_string(&drain_insert_history(&mut rx)[0]) );" ]

(* src/chatwidget/tests/slash_commands.rs:3362 *)
let slash_copy_state_is_preserved_during_running_task () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", \
       Some(\"Previous completed reply\"));";
      Act "chat.on_task_started();";
      Check "assert_eq!( chat.last_agent_markdown_text(), Some(\"Previous \
       completed reply\") );" ]

(* src/chatwidget/tests/slash_commands.rs:3375 *)
let slash_copy_uses_agent_message_item_when_turn_complete_omits_final_text () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "complete_assistant_message( &mut chat, \"msg-1\", \"Legacy item \
       final message\", /*phase*/ None, );";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "handle_turn_completed(&mut chat, \"turn-1\", /*duration_ms*/ \
       None);";
      Setup "let _ = drain_insert_history(&mut rx);";
      Check "assert_eq!( chat.last_agent_markdown_text(), Some(\"Legacy item \
       final message\") );";
      Check "assert_matches!( chat.pending_notification, \
       Some(Notification::AgentTurnComplete { ref response }) if \
       response == \"Legacy item final message\" );" ]

(* src/chatwidget/tests/slash_commands.rs:3400 *)
let agent_turn_complete_notification_does_not_reuse_stale_copy_source () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", \
       Some(\"Previous reply\"));";
      Act "chat.pending_notification = None;";
      Act "handle_turn_completed(&mut chat, \"turn-2\", /*duration_ms*/ \
       None);";
      Check "assert_matches!( chat.pending_notification, \
       Some(Notification::AgentTurnComplete { ref response }) if \
       response.is_empty() );" ]

(* src/chatwidget/tests/slash_commands.rs:3415 *)
let active_goal_without_follow_up_suppresses_agent_turn_complete_notification () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Act "chat.handle_server_notification( \
       ServerNotification::ThreadGoalUpdated( \
       codex_app_server_protocol::ThreadGoalUpdatedNotification {";
      Act "thread_id: \"thread-1\".to_string(), turn_id: None, goal: \
       codex_app_server_protocol::ThreadGoal {";
      Act "thread_id: \"thread-1\".to_string(), objective: \"finish the \
       benchmark\".to_string(), status: \
       codex_app_server_protocol::ThreadGoalStatus::Active, ...";
      Act "), /*replay_kind*/ None, );";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", Some(\"Still \
       working\"));";
      Check "assert_matches!(chat.pending_notification, None);" ]

(* src/chatwidget/tests/slash_commands.rs:3444 *)
let queued_follow_up_suppresses_agent_turn_complete_notification () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.queue_user_message(\"Continue\".into());";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", Some(\"Still \
       working\"));";
      Check "assert_matches!(chat.pending_notification, None);";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Check "assert_matches!(next_submit_op(&mut op_rx), Op::UserTurn { .. \
       });" ]

(* src/chatwidget/tests/slash_commands.rs:3458 *)
let queued_menu_slash_keeps_agent_turn_complete_notification () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "queue_composer_text_with_tab(&mut chat, \"/model\");";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", \
       Some(\"Done\"));";
      Check "assert_matches!( chat.pending_notification, \
       Some(Notification::AgentTurnComplete { ref response }) if \
       response == \"Done\" );";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Select Model\"));";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:3475 *)
let slash_stop_submits_background_terminal_cleanup () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(SlashCommand::Stop);";
      Check "assert_matches!(op_rx.try_recv(), \
       Ok(Op::CleanBackgroundTerminals));";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1, \"expected cleanup confirmation \
       message\");";
      Setup "let rendered = lines_to_single_string(&cells[0]);";
      Check "assert!( rendered.contains(\"Stopping all background \
       terminals.\"), \"expected cleanup confirmation, got \
       {rendered:?}\" );" ]

(* src/chatwidget/tests/slash_commands.rs:3491 *)
let slash_clear_requests_ui_clear_when_idle () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(SlashCommand::Clear);";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::ClearUi { name: None \
       }));" ]

(* src/chatwidget/tests/slash_commands.rs:3500 *)
let session_commands_can_leave_a_running_thread_but_preserve_pending_input () =
  scenario
    [ Setup "for command in [\"/new\", \"/new named\", \"/resume named\", \
       \"/clear\", \"/fork\"] {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.input_queue.user_turn_pending_start = true;";
      Act "chat.insert_str(command);";
      Check "assert_eq!(chat.bottom_pane.composer_text(), command);";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"\");";
      Check "assert_matches!( (command, rx.try_recv().unwrap()), (\"/new\", \
       AppEvent::NewSession { name: None }) | (\"/new named\", \
       AppEvent::NewSession { name: ..." ]

(* src/chatwidget/tests/slash_commands.rs:3525 *)
let slash_new_with_name_requests_named_session () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane .set_composer_text(\"/new Add User \
       \".to_string(), Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Check "assert_matches!( rx.try_recv(), Ok(AppEvent::NewSession {";
      Act "name: Some(name) }) if name == \"Add User\" );" ]

(* src/chatwidget/tests/slash_commands.rs:3543 *)
let slash_clear_with_name_requests_named_session () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.bottom_pane .set_composer_text(\"/clear Add User \
       \".to_string(), Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Check "assert_matches!( rx.try_recv(), Ok(AppEvent::ClearUi {";
      Act "name: Some(name) }) if name == \"Add User\" );" ]

(* src/chatwidget/tests/slash_commands.rs:3563 *)
let slash_clear_after_ctrl_c_keeps_stashed_draft_recallable () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.bottom_pane .set_history_metadata(thread_id, /*log_id*/ 1, \
       /*entry_count*/ 0);";
      Check "assert_eq!(next_add_to_history_event(&mut rx), \"ok\");";
      Setup "let stashed_draft = \"explain why history recall lost this \
       draft\";";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), \
       KeyModifiers::CONTROL));";
      Act "chat.bottom_pane .set_composer_text(\"/clear\".to_string(), \
       Vec::new(), Vec::new());";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"ok\");" ]

(* src/chatwidget/tests/slash_commands.rs:3596 *)
let bare_plan_and_init_wait_for_a_separate_turn_and_keep_draft_images () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Setup "let image = Arc::from(\"https://example.com/next.png\");";
      Act "chat.set_remote_image_urls(vec![Arc::clone(&image)]);";
      Setup "for command in [\"/plan\", \"/init\"] {";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"\");";
      Check "assert_eq!(chat.remote_image_urls(), [image]);";
      Check "assert_matches!(next_submit_op(&mut op_rx), Op::UserTurn { \
       items, .. }" ]

(* src/chatwidget/tests/slash_commands.rs:3616 *)
let interrupted_commands_keep_the_following_draft_separate () =
  scenario
    [ Setup "for command in [ \"/init\", \"/plan\", \"/plan inspect\", \
       \"/compact\", \"/review\", \"/review changes\", ] {";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Act "handle_turn_interrupted(&mut chat, \"turn-1\");";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"keep this \
       note\");";
      Check "assert_matches!(next_submit_op(&mut op_rx), Op::UserTurn { \
       items, .. }";
      Check "assert_eq!(chat.queued_user_message_texts(), [command]);" ]

(* src/chatwidget/tests/slash_commands.rs:3643 *)
let running_session_actions_require_explicit_confirmation () =
  scenario
    [ Setup "for command in [SlashCommand::Delete, SlashCommand::Logout] {";
      Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(format!(\"slash_{}_running\", \
       command.command()), popup);";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));";
      Act "render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/slash_commands.rs:3669 *)
let slash_archive_cancellation_keeps_task_running () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Setup "for key in [ KeyEvent::from(KeyCode::Enter), \
       KeyEvent::from(KeyCode::Esc), KeyEvent::new(KeyCode::Char('c'), \
       KeyModifiers::CONTROL), ] {";
      Act "chat.dispatch_command(SlashCommand::Archive);";
      Act "render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!(chat.bottom_pane.has_active_view());";
      Act "kind: KeyEventKind::Repeat, ..key }));";
      Check "assert!(chat.queued_prompt_needs_draw());";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:3699 *)
let slash_memory_maintenance_reports_stubbed_feature () =
  scenario
    [ Setup "for command in [SlashCommand::MemoryDrop, \
       SlashCommand::MemoryUpdate] {";
      Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(command);";
      Check "let event = rx.try_recv().expect(\"expected unsupported-feature \
       error\");";
      Act "match event {";
      Act "AppEvent::InsertHistoryCell(cell) => {";
      Setup "let rendered = \
       lines_to_single_string(&cell.display_lines(/*width*/ 80));";
      Check "other => panic!(\"expected InsertHistoryCell error, got \
       {other:?}\"), }";
      Check "assert!( op_rx.try_recv().is_err(), \"expected no memory op to \
       be sent\" );" ]

(* src/chatwidget/tests/slash_commands.rs:3721 *)
let slash_mcp_requests_inventory_via_app_server () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.dispatch_command(SlashCommand::Mcp);";
      Check "assert!(active_blob(&chat).contains(\"Loading MCP inventory\"));";
      Check "assert_matches!( rx.try_recv(), Ok(AppEvent::FetchMcpInventory {";
      Act "detail: McpServerStatusDetail::ToolsAndAuthOnly, thread_id: \
       Some(actual_thread_id) }) if actual_thread_id == thread_id );";
      Check "assert!(op_rx.try_recv().is_err(), \"expected no core op to be \
       sent\");" ]

(* src/chatwidget/tests/slash_commands.rs:3740 *)
let slash_mcp_verbose_requests_full_inventory_via_app_server () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "submit_composer_text(&mut chat, \"/mcp verbose\");";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Check "assert!(active_blob(&chat).contains(\"Loading MCP inventory\"));";
      Check "assert_matches!( rx.try_recv(), Ok(AppEvent::FetchMcpInventory {";
      Act "detail: McpServerStatusDetail::Full, thread_id: \
       Some(actual_thread_id) }) if actual_thread_id == thread_id );";
      Check "assert!(op_rx.try_recv().is_err(), \"expected no core op to be \
       sent\");" ]

(* src/chatwidget/tests/slash_commands.rs:3760 *)
let slash_mcp_login_targets_the_active_thread () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "if let Some(prefix) = prefix {";
      Setup "let AppEvent::FetchMcpServerNames { request_id, .. } = \
       rx.try_recv().unwrap() else {";
      Check "panic!() };";
      Act "chat.on_mcp_server_names(request_id, Some(vec![args.into()]));";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));";
      Act "} else {";
      Check "assert!(op_rx.try_recv().is_err(), \"expected no core op to be \
       sent\");" ]

(* src/chatwidget/tests/slash_commands.rs:3804 *)
let slash_mcp_login_tab_preserves_collapsed_paste () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Setup "let paste = format!(\"login sample-files{}\", \" \
       \".repeat(1024));";
      Act "chat.bottom_pane.set_task_running(running);";
      Setup "let collapsed = chat.bottom_pane.composer_text();";
      Check "assert_ne!(collapsed, expanded);";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/slash_commands.rs:3833 *)
let slash_mcp_invalid_args_show_usage () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "submit_composer_text(&mut chat, \"/mcp full\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let rendered = cells .iter() .map(|cell| \
       lines_to_single_string(cell)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert!( rendered.contains(\"Usage: /mcp [verbose | login <name> \
       [--environment <id>]]\"), \"expected usage message, got: \
       {rendered:?}\" );";
      Check "assert_eq!(recall_latest_after_clearing(&mut chat), \"/mcp \
       full\");";
      Check "assert!(op_rx.try_recv().is_err(), \"expected no core op to be \
       sent\");" ]

(* src/chatwidget/tests/slash_commands.rs:3853 *)
let slash_memories_opens_memory_menu () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::MemoryTool, /*enabled*/ true);";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.dispatch_command(SlashCommand::Memories);";
      Check "assert!(render_bottom_popup(&chat, /*width*/ 80).contains(\"Use \
       memories\"));";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));";
      Check "assert!(op_rx.try_recv().is_err(), \"expected no core op to be \
       sent\");" ]

(* src/chatwidget/tests/slash_commands.rs:3866 *)
let slash_resume_opens_picker_while_mcp_startup_is_running () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.dispatch_command(SlashCommand::Resume);";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenResumePicker));";
      Act "chat.turn_lifecycle.admitted_turn_id = Some(\"missing\".into());";
      Act "chat.pause_unavailable_thread();";
      Act "chat.dispatch_command(SlashCommand::Resume);";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenResumePicker));" ]

(* src/chatwidget/tests/slash_commands.rs:3881 *)
let slash_import_opens_claude_code_import_picker () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(SlashCommand::Import);";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::OpenExternalAgentConfigMigration) );" ]

(* src/chatwidget/tests/slash_commands.rs:3893 *)
let slash_archive_confirmation_requests_current_thread_archive () =
  scenario
    [ Setup "for running in [false, true] {";
      Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Check "assert!(chat.bottom_pane.has_active_view());";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Char('2')));";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"slash_archive_running_confirmation_popup\", \
       popup);";
      Snapshot "assert_chatwidget_snapshot!(\"slash_archive_confirmation_popup\", \
       popup);";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::ArchiveCurrentThread));" ]

(* src/chatwidget/tests/slash_commands.rs:3925 *)
let slash_delete_confirmation_requests_current_thread_delete () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(SlashCommand::Delete);";
      Check "assert!(chat.bottom_pane.has_active_view());";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"slash_delete_confirmation_command_center\", \
       popup);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::DeleteCurrentThread));" ]

(* src/chatwidget/tests/slash_commands.rs:3938 *)
let slash_resume_with_arg_requests_named_session_while_mcp_startup_is_running () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.bottom_pane.set_composer_text( \"/resume \
       my-saved-thread\".to_string(), Vec::new(), Vec::new(), );";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::ResumeSessionByIdOrName(id_or_name)) if id_or_name \
       == \"my-saved-thread\" );";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:3958 *)
let disabling_pets_hides_the_command_and_blocks_typed_and_queued_aliases () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane .set_composer_text(\"/pe\".to_string(), \
       Vec::new(), Vec::new());";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"/pets\"));";
      Act "chat.set_feature_enabled(Feature::Pets, /*enabled*/ false);";
      Snapshot "assert_chatwidget_snapshot!( \"slash_pets_disabled\", \
       normalize_snapshot_paths(render_bottom_popup(&chat, /*width*/ \
       80)) );";
      Act "chat.bottom_pane .set_composer_text(input.to_string(), \
       Vec::new(), Vec::new());";
      Check "assert!( drain_insert_history(&mut rx) .iter() .any(|lines| \
       lines_to_single_string(lines).contains(\"Unrecognized \
       command\")) );";
      Setup "let drain = \
       chat.submit_queued_slash_prompt(UserMessage::from(\"/pet \
       off\").into());";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:3994 *)
let slash_pets_opens_picker () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "force_pet_image_support(&mut chat);";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.dispatch_command(SlashCommand::Pets);";
      Check "assert!(chat.bottom_pane.has_active_view());";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"slash_pets_picker\", popup);" ]

(* src/chatwidget/tests/slash_commands.rs:4010 *)
let slash_pets_with_arg_selects_named_pet () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "force_pet_image_support(&mut chat);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.bottom_pane .set_composer_text(\"/pets \
       chefito\".to_string(), Vec::new(), Vec::new());";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Setup "let request = chat.show_pet_selection_loading_popup();";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::ResumeQueuedInput(_)));";
      Check "assert!(chat.queued_user_message_texts().is_empty());" ]

(* src/chatwidget/tests/slash_commands.rs:4039 *)
let slash_pet_disable_aliases_work_on_unsupported_terminal () =
  scenario
    [ Setup "for input in [\"/pets disable\", \"/pet hide\"] {";
      Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "force_tmux_pet_image_unsupported(&mut chat);";
      Act "chat.bottom_pane .set_composer_text(input.to_string(), \
       Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::PetDisabled));";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:4056 *)
let slash_pets_in_tmux_shows_notice_and_preserves_draft () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "force_tmux_pet_image_unsupported(&mut chat);";
      Act "chat.bottom_pane .set_composer_text(\"Keep this \
       draft\".to_string(), Vec::new(), Vec::new());";
      Act "chat.dispatch_command(SlashCommand::Pets);";
      Check "assert!(chat.bottom_pane.has_active_view());";
      Snapshot "assert_chatwidget_snapshot!( \"slash_pets_unavailable_tmux_40\", \
       render_bottom_popup(&chat, /*width*/ 40), );";
      Setup "let rendered = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert!(rendered.contains(\"outside tmux\"));";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"Keep this \
       draft\");" ]

(* src/chatwidget/tests/slash_commands.rs:4085 *)
let slash_pets_with_arg_on_unsupported_terminal_shows_notice_without_selection () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "force_tmux_pet_image_unsupported(&mut chat);";
      Act "chat.bottom_pane .set_composer_text(\"/pets \
       chefito\".to_string(), Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert!(chat.bottom_pane.has_active_view());";
      Check "assert!( render_bottom_popup(&chat, /*width*/ 80) \
       .contains(\"Pets are unavailable in this tmux pane.\") );";
      Setup "let rendered = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:4116 *)
let slash_pets_on_unsupported_terminal_shows_terminal_warning () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "force_terminal_pet_image_unsupported(&mut chat);";
      Act "chat.dispatch_command(SlashCommand::Pets);";
      Check "assert!(chat.bottom_pane.has_active_view());";
      Check "assert!( render_bottom_popup(&chat, /*width*/ 80) \
       .contains(\"Pets aren’t available in this terminal.\") );";
      Setup "let cells = drain_insert_history_transcript(&mut rx);";
      Setup "let rendered = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert!(rendered.contains(\"Pets aren’t available in this \
       terminal.\"));";
      Check "assert!(rendered.contains(\"Kitty graphics or Sixel support\"));" ]

(* src/chatwidget/tests/slash_commands.rs:4139 *)
let slash_pets_on_old_iterm2_shows_upgrade_warning () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "force_old_iterm2_pet_image_unsupported(&mut chat);";
      Act "chat.dispatch_command(SlashCommand::Pets);";
      Check "assert!(chat.bottom_pane.has_active_view());";
      Check "assert!(render_bottom_popup(&chat, /*width*/ 80).contains(\"Pets \
       require iTerm2 3.6 or newer.\"));";
      Setup "let cells = drain_insert_history_transcript(&mut rx);";
      Setup "let rendered = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert!(rendered.contains(\"Pets require iTerm2 3.6 or \
       newer.\"));";
      Check "assert!(rendered.contains(\"Upgrade iTerm2 to use terminal \
       pets.\"));" ]

(* src/chatwidget/tests/slash_commands.rs:4158 *)
let slash_fork_requests_current_fork () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(SlashCommand::Fork);";
      Check "assert_matches!( rx.try_recv(), Ok(AppEvent::ForkCurrentSession \
       { name: None }) );" ]

(* src/chatwidget/tests/slash_commands.rs:4170 *)
let slash_fork_with_name_requests_named_fork () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.bottom_pane .set_composer_text(\"/fork Add User \
       \".to_string(), Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Check "assert_matches!( rx.try_recv(), Ok(AppEvent::ForkCurrentSession \
       {";
      Act "name: Some(name) }) if name == \"Add User\" );" ]

(* src/chatwidget/tests/slash_commands.rs:4190 *)
let slash_app_requests_desktop_handoff () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.dispatch_command(SlashCommand::App);";
      Check "assert_matches!( rx.try_recv(), Ok(AppEvent::OpenDesktopThread {";
      Act "thread_id: actual_thread_id, }) if actual_thread_id == thread_id \
       );" ]

(* src/chatwidget/tests/slash_commands.rs:4206 *)
let slash_app_without_thread_id_shows_starting_error () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(SlashCommand::App);";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1, \"expected app startup error\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"slash_app_without_thread_id_shows_starting_error\", \
       lines_to_single_string(&cells[0]) );" ]

(* src/chatwidget/tests/slash_commands.rs:4220 *)
let slash_pwd_and_cwd_alias_display_current_working_directory_from_composer () =
  scenario
    [ Setup "let mut output = Vec::new();";
      Setup "for (command, side) in [(\"/pwd\", false), (\"/cwd\", true), \
       (\"/pwd x\", false)] {";
      Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "if side {";
      Check "chat.current_cwd = \
       PathUri::try_from(LegacyAppPathString::from_string(r\"D:\\workspace\\remote\")) \
       .expect(\"absolute server path\");";
      Act "chat.bottom_pane.set_task_running(!side);";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));";
      Check "let [cell]: [_; 1] = drain_insert_history(&mut \
       rx).try_into().expect(\"one cell\");";
      Snapshot "insta::assert_snapshot!(output.join(\"\"), @r\" • Current \
       working directory: /tmp/project • Current working directory: \
       D:\\workspace\\remote ■ Usage: ..." ]

(* src/chatwidget/tests/slash_commands.rs:4246 *)
let slash_cd_changes_current_session_after_replay_and_defaults_to_home () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_name = Some(\"Completed task\".to_string());";
      Act "chat.replay_thread_turns(vec![turn], \
       ReplayKind::ResumeInitialMessages);";
      Check "assert!(!chat.can_change_working_directory(ThreadId::new()));";
      Act "chat.bottom_pane .set_composer_text(\"/cd\".to_string(), \
       Vec::new(), Vec::new());";
      Setup "for expected in [\"/tmp\", \"~\"] {";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:4277 *)
let rejected_queued_cd_drains_following_input () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "queue_composer_text_with_tab(&mut chat, \"/cd /tmp\");";
      Act "queue_composer_text_with_tab(&mut chat, \"follow-up\");";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", /*message*/ \
       None);";
      Check "assert_matches!(next_submit_op(&mut op_rx), Op::UserTurn { .. \
       });";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Check "assert!(!matches!(event, AppEvent::ChangeWorkingDirectory { .. \
       }));" ]

(* src/chatwidget/tests/slash_commands.rs:4292 *)
let slash_cd_rejects_pending_input_and_unsupported_session_ownership () =
  scenario
    [ Setup "let mut errors = Vec::new();";
      Setup "for state in \"new active pending queued steer side owned \
       ephemeral mcp exec exec-no-id\".split(' ') {";
      Act "chat.thread_id = (state != \"new\").then_some(thread_id);";
      Act "match state {";
      Check "assert!(state != \"mcp\" || \
       chat.transcript.active_cell.is_some());";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));";
      Setup "let output = \
       lines_to_single_string(&cell.display_lines(/*width*/ 200));";
      Check "assert!(rx.try_recv().is_err(), \"{state}\");";
      Snapshot "insta::assert_snapshot!(errors.concat(), @r\" ■ The session must \
       start before you can change its working directory. ■ Changing \
       directories requires ..." ]

(* src/chatwidget/tests/slash_commands.rs:4343 *)
let slash_rollout_displays_current_path () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let rollout_path = \
       PathBuf::from(\"/tmp/codex-test-rollout.jsonl\");";
      Act "chat.current_rollout_path = Some(rollout_path.clone());";
      Act "chat.dispatch_command(SlashCommand::Rollout);";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1, \"expected info message for rollout \
       path\");";
      Setup "let rendered = lines_to_single_string(&cells[0]);";
      Check "assert!( rendered.contains(&rollout_path.display().to_string()), \
       \"expected rollout path to be shown: {rendered}\" );" ]

(* src/chatwidget/tests/slash_commands.rs:4360 *)
let slash_rollout_handles_missing_path () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(SlashCommand::Rollout);";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!( cells.len(), 1, \"expected info message explaining \
       missing path\" );";
      Setup "let rendered = lines_to_single_string(&cells[0]);";
      Check "assert!( rendered.contains(\"not available\"), \"expected \
       missing rollout path message: {rendered}\" );" ]

(* src/chatwidget/tests/slash_commands.rs:4379 *)
let fast_slash_command_updates_and_persists_local_service_tier () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Act "chat.set_feature_enabled(Feature::FastMode, /*enabled*/ true);";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "submit_composer_text(&mut chat, \"/fast\");";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::CodexOp(Op::OverrideTurnContext {";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::PersistServiceTierSelection {";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:4413 *)
let fast_keybinding_toggle_uses_same_events_as_fast_slash_command () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Act "chat.set_feature_enabled(Feature::FastMode, /*enabled*/ true);";
      Act "chat.toggle_fast_mode_from_ui();";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::CodexOp(Op::OverrideTurnContext {";
      Act "service_tier: Some(Some(service_tier)), .. }) if service_tier == \
       ServiceTier::Fast.request_value() )), \"expected fast-mode \
       override app event; ...";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::PersistServiceTierSelection {";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:4446 *)
let fast_keybinding_toggle_requires_feature_and_idle_surface () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Act "chat.set_feature_enabled(Feature::FastMode, /*enabled*/ false);";
      Check "assert!(!chat.can_toggle_fast_mode_from_keybinding());";
      Act "chat.set_feature_enabled(Feature::FastMode, /*enabled*/ true);";
      Check "assert!(chat.can_toggle_fast_mode_from_keybinding());";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Check "assert!(!chat.can_toggle_fast_mode_from_keybinding());" ]

(* src/chatwidget/tests/slash_commands.rs:4461 *)
let user_turn_carries_service_tier_after_fast_toggle () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "set_chatgpt_auth(&mut chat);";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Act "chat.set_feature_enabled(Feature::FastMode, /*enabled*/ true);";
      Setup "let _events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "Op::UserTurn {";
      Check "other => panic!(\"expected Op::UserTurn with fast service tier, \
       got {other:?}\"), }" ]

(* src/chatwidget/tests/slash_commands.rs:4486 *)
let user_turn_preserves_flex_without_catalog_support () =
  scenario
    [ Setup "for fast_mode_enabled in [false, true] {";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Check "let mut models = \
       chat.model_catalog.try_list_models().expect(\"test catalog\");";
      Act "model.service_tiers.clear();";
      Act "set_test_model_catalog(&mut chat, models);";
      Act "chat.set_service_tier(Some(ServiceTier::Flex.request_value().to_string()));";
      Setup "let Op::UserTurn { service_tier, .. } = next_submit_op(&mut \
       op_rx) else {";
      Check "panic!(\"expected a user turn\");";
      Check "assert_eq!( service_tier, \
       Some(Some(ServiceTier::Flex.request_value().to_string())) );" ]

(* src/chatwidget/tests/slash_commands.rs:4519 *)
let model_switch_recomputes_catalog_default_service_tier () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Check "let mut models = \
       chat.model_catalog.try_list_models().expect(\"test catalog\");";
      Act "default_model.default_service_tier = \
       Some(ServiceTier::Fast.request_value().to_string());";
      Check "assert_eq!(chat.current_service_tier(), None);";
      Act "chat.set_model(\"gpt-5.2\");";
      Act "chat.bottom_pane .set_composer_text(\"hello\".to_string(), \
       Vec::new(), Vec::new());";
      Check "other => panic!(\"expected Op::UserTurn with default service \
       tier override, got {other:?}\"), }" ]

(* src/chatwidget/tests/slash_commands.rs:4560 *)
let queued_fast_slash_applies_before_next_queued_message () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "queue_composer_text_with_tab(&mut chat, \"hello after fast\");";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::CodexOp(Op::OverrideTurnContext {";
      Check "items, service_tier: Some(Some(service_tier)), .. } if \
       service_tier == ServiceTier::Fast.request_value() => assert_eq!( \
       items, vec![UserInput::Text {";
      Check "text: \"hello after fast\".to_string(), text_elements: \
       Vec::new(), }] ), other => panic!(\"expected queued message to \
       submit with fast tier, got ..." ]

(* src/chatwidget/tests/slash_commands.rs:4602 *)
let user_turn_sends_standard_override_after_fast_is_turned_off () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Act "chat.handle_service_tier_command_dispatch(fast_tier_command());";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::CodexOp(Op::OverrideTurnContext {";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::PersistServiceTierSelection {";
      Act "chat.bottom_pane .set_composer_text(\"hello\".to_string(), \
       Vec::new(), Vec::new());";
      Check "other => panic!(\"expected Op::UserTurn with default service \
       tier override, got {other:?}\"), }" ]

(* src/chatwidget/tests/slash_commands.rs:4648 *)
let raw_slash_command_toggles_and_accepts_on_off_args () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(SlashCommand::Raw);";
      Check "assert!(chat.raw_output_mode());";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!( events .iter() .any(|event| matches!(event, \
       AppEvent::RawOutputModeChanged { enabled: true })) );";
      Check "assert!(!chat.raw_output_mode());";
      Act "chat.dispatch_command_with_args(SlashCommand::Raw, \
       \"on\".to_string(), Vec::new());";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!( events .iter() .any(|event| matches!(event, \
       AppEvent::RawOutputModeChanged { enabled: true })) );" ]

(* src/chatwidget/tests/slash_commands.rs:4680 *)
let raw_slash_command_reports_usage_for_invalid_arg () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command_with_args(SlashCommand::Raw, \
       \"status\".to_string(), Vec::new());";
      Check "assert!(!chat.raw_output_mode());";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let rendered = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert!( rendered.contains(\"Usage: /raw [on|off]\"), \"expected \
       raw usage error, got {rendered:?}\" );" ]

(* src/chatwidget/tests/slash_commands.rs:4699 *)
let compact_queues_user_messages_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.submit_user_message(UserMessage::from( \"Steer submitted \
       while /compact was running.\".to_string(), ));";
      Act "turn_kind: NonSteerableTurnKind::Compact, }), );";
      Check "let mut term = \
       crate::custom_terminal::Terminal::with_options(backend).expect(\"terminal\");";
      Setup "let desired_height = chat.desired_height(width).min(height);";
      Act "term.draw(|f| {";
      Snapshot "assert_chatwidget_snapshot!( \
       \"compact_queues_user_messages_snapshot\", \
       normalize_snapshot_paths(term.backend().vt100().screen().contents()) \
       );" ]

(* src/chatwidget/tests/slash_commands.rs:4732 *)
let transcript_copy_feedback_stays_in_the_footer_without_history_or_interrupts () =
  scenario
    [ Setup "let (mut chat, mut events, mut operations) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let _ = drain_insert_history(&mut events);";
      Act "chat.show_selection_copy_result(Ok(crate::clipboard_copy::CopyStatus::Confirmed));";
      Check "assert_eq!(drain_insert_history(&mut events).len(), 0);";
      Snapshot "insta::assert_snapshot!( \"transcript_copy_success\", \
       normalize_snapshot_paths(render_bottom_popup(&chat, /*width*/ \
       80)) );";
      Check "assert_eq!(drain_insert_history(&mut events).len(), 0);";
      Act "chat.open_warnings(&[Arc::new(history_cell::new_warning_event( \
       \"selected café\".into(), ))]);";
      Check "assert!(operations.try_recv().is_err());";
      Snapshot "insta::assert_snapshot!( \"transcript_copy_failure\", \
       normalize_snapshot_paths(render_bottom_popup(&chat, /*width*/ \
       80)) );" ]

(* src/chatwidget/tests/slash_commands.rs:4763 *)
let owned_copy_guard_defers_queued_input_until_released () =
  scenario
    [ Setup "for queued in [\"/new\", \"/clear\", \"follow-up prompt\"] {";
      Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Owned;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"active\");";
      Setup "let guard = std::iter::from_fn(|| rx.try_recv().ok()) \
       .find_map(|event| match event {";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);";
      Check "assert!(!matches!( event, AppEvent::NewSession { .. } | \
       AppEvent::ClearUi { .. }";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());" ]

let all_scenarios =
  [ status_copies_a_wrapped_directory_in_full ();
    slash_copy_after_dismissing_status_targets_the_conversation ();
    slash_copy_status_yields_to_queued_commands_after_queued_status ();
    slash_copy_picker_waits_for_submission_after_typing_or_autocomplete ();
    slash_copy_picker_waits_for_submission_after_paste ();
    slash_copy_picker_numeric_shortcuts_copy_whole_response_and_exact_code ();
    slash_copy_picker_renders_only_whole_responses_as_markdown ();
    slash_copy_picker_preserves_nested_blockquote_markdown_and_code ();
    slash_copy_picker_supports_arrow_navigation_enter_and_scrolling ();
    slash_copy_picker_escape_dismisses_without_copying ();
    slash_copy_picker_remains_available_from_parent_owned_threads ();
    slash_daybreak_offers_an_application_when_unavailable ();
    slash_daybreak_custom_provider_requires_capability ();
    assert_daybreak_catalog_and_account_gates ();
    slash_copy_reports_when_no_agent_response_exists ();
    slash_export_during_turn_offers_a_snapshot ();
    slash_export_opens_destination_picker ();
    copy_action_reports_when_no_agent_response_exists ();
    settings_menus_open_and_close_during_a_turn ();
    slash_keymap_offers_change_host_only_with_an_alternate_backend ();
    keymap_capture_can_capture_current_copy_shortcut ();
    slash_keymap_capture_can_capture_app_shortcuts ();
    slash_keymap_debug_opens_keypress_inspector ();
    slash_keymap_debug_can_inspect_app_shortcuts ();
    slash_rc_arguments_direct_user_to_menu ();
    slash_keymap_invalid_args_show_usage ();
    copy_shortcut_can_be_remapped ();
    legacy_image_paste_ignores_buffered_press_until_other_input ();
    copy_shortcut_submits_markdown_and_reports_completion_once ();
    slash_copy_state_is_preserved_during_running_task ();
    slash_copy_uses_agent_message_item_when_turn_complete_omits_final_text ();
    agent_turn_complete_notification_does_not_reuse_stale_copy_source ();
    active_goal_without_follow_up_suppresses_agent_turn_complete_notification ();
    queued_follow_up_suppresses_agent_turn_complete_notification ();
    queued_menu_slash_keeps_agent_turn_complete_notification ();
    slash_stop_submits_background_terminal_cleanup ();
    slash_clear_requests_ui_clear_when_idle ();
    session_commands_can_leave_a_running_thread_but_preserve_pending_input ();
    slash_new_with_name_requests_named_session ();
    slash_clear_with_name_requests_named_session ();
    slash_clear_after_ctrl_c_keeps_stashed_draft_recallable ();
    bare_plan_and_init_wait_for_a_separate_turn_and_keep_draft_images ();
    interrupted_commands_keep_the_following_draft_separate ();
    running_session_actions_require_explicit_confirmation ();
    slash_archive_cancellation_keeps_task_running ();
    slash_memory_maintenance_reports_stubbed_feature ();
    slash_mcp_requests_inventory_via_app_server ();
    slash_mcp_verbose_requests_full_inventory_via_app_server ();
    slash_mcp_login_targets_the_active_thread ();
    slash_mcp_login_tab_preserves_collapsed_paste ();
    slash_mcp_invalid_args_show_usage ();
    slash_memories_opens_memory_menu ();
    slash_resume_opens_picker_while_mcp_startup_is_running ();
    slash_import_opens_claude_code_import_picker ();
    slash_archive_confirmation_requests_current_thread_archive ();
    slash_delete_confirmation_requests_current_thread_delete ();
    slash_resume_with_arg_requests_named_session_while_mcp_startup_is_running ();
    disabling_pets_hides_the_command_and_blocks_typed_and_queued_aliases ();
    slash_pets_opens_picker ();
    slash_pets_with_arg_selects_named_pet ();
    slash_pet_disable_aliases_work_on_unsupported_terminal ();
    slash_pets_in_tmux_shows_notice_and_preserves_draft ();
    slash_pets_with_arg_on_unsupported_terminal_shows_notice_without_selection ();
    slash_pets_on_unsupported_terminal_shows_terminal_warning ();
    slash_pets_on_old_iterm2_shows_upgrade_warning ();
    slash_fork_requests_current_fork ();
    slash_fork_with_name_requests_named_fork ();
    slash_app_requests_desktop_handoff ();
    slash_app_without_thread_id_shows_starting_error ();
    slash_pwd_and_cwd_alias_display_current_working_directory_from_composer ();
    slash_cd_changes_current_session_after_replay_and_defaults_to_home ();
    rejected_queued_cd_drains_following_input ();
    slash_cd_rejects_pending_input_and_unsupported_session_ownership ();
    slash_rollout_displays_current_path ();
    slash_rollout_handles_missing_path ();
    fast_slash_command_updates_and_persists_local_service_tier ();
    fast_keybinding_toggle_uses_same_events_as_fast_slash_command ();
    fast_keybinding_toggle_requires_feature_and_idle_surface ();
    user_turn_carries_service_tier_after_fast_toggle ();
    user_turn_preserves_flex_without_catalog_support ();
    model_switch_recomputes_catalog_default_service_tier ();
    queued_fast_slash_applies_before_next_queued_message ();
    user_turn_sends_standard_override_after_fast_is_turned_off ();
    raw_slash_command_toggles_and_accepts_on_off_args ();
    raw_slash_command_reports_usage_for_invalid_arg ();
    compact_queues_user_messages_snapshot ();
    transcript_copy_feedback_stays_in_the_footer_without_history_or_interrupts ();
    owned_copy_guard_defers_queued_input_until_released () ]
