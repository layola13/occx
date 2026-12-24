(* ChatWidget slash queue and goal checks: body transcription.
   Upstream: src/chatwidget/tests/slash_commands.rs declarations 1-88 of 176
   at 52baeae (88 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed slash helper/queue/goal/usage/logout bodies.  Inputs, keys,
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

(* src/chatwidget/tests/slash_commands.rs:7 *)
let force_pet_image_support () =
  scenario
    [ Act "chat.set_pet_image_support_for_tests(crate::pets::PetImageSupport::Supported( \
       crate::pets::ImageProtocol::Kitty, ));" ]

(* src/chatwidget/tests/slash_commands.rs:13 *)
let force_tmux_pet_image_unsupported () =
  scenario
    [ Act "chat.set_pet_image_support_for_tests(crate::pets::PetImageSupport::Unsupported( \
       crate::pets::PetImageUnsupportedReason::RequiresVirtualPlacement, \
       ));" ]

(* src/chatwidget/tests/slash_commands.rs:19 *)
let force_terminal_pet_image_unsupported () =
  scenario
    [ Act "chat.set_pet_image_support_for_tests(crate::pets::PetImageSupport::Unsupported( \
       crate::pets::PetImageUnsupportedReason::Terminal, ));" ]

(* src/chatwidget/tests/slash_commands.rs:25 *)
let force_old_iterm2_pet_image_unsupported () =
  scenario
    [ Act "chat.set_pet_image_support_for_tests(crate::pets::PetImageSupport::Unsupported( \
       crate::pets::PetImageUnsupportedReason::UpgradeRequired, ));" ]

(* src/chatwidget/tests/slash_commands.rs:31 *)
let fast_tier_command () =
  scenario
    [ Act "ServiceTierCommand {";
      Act "id: ServiceTier::Fast.request_value().to_string(), name: \
       \"fast\".to_string(), description: \"Fastest inference with \
       increased plan usage\".to_string(), }" ]

(* src/chatwidget/tests/slash_commands.rs:39 *)
let complete_turn_with_message () =
  scenario
    [ Act "if let Some(message) = message {";
      Act "complete_assistant_message( chat, \
       &format!(\"{turn_id}-message\"), message, \
       Some(MessagePhase::FinalAnswer), );";
      Act "handle_turn_completed(chat, turn_id, /*duration_ms*/ None);" ]

(* src/chatwidget/tests/slash_commands.rs:51 *)
let submit_composer_text () =
  scenario
    [ Act "chat.bottom_pane .set_composer_text(text.to_string(), \
       Vec::new(), Vec::new());";
      Act "submit_current_composer(chat);" ]

(* src/chatwidget/tests/slash_commands.rs:57 *)
let submit_current_composer () =
  scenario
    [ Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));" ]

(* src/chatwidget/tests/slash_commands.rs:63 *)
let queue_composer_text_with_tab () =
  scenario
    [ Act "chat.bottom_pane .set_composer_text(text.to_string(), \
       Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, \
       KeyModifiers::NONE));" ]

(* src/chatwidget/tests/slash_commands.rs:69 *)
let queue_goal_with_large_paste () =
  scenario
    [ Act "chat.bottom_pane .set_composer_text(\"/goal \".to_string(), \
       Vec::new(), Vec::new());";
      Act "chat.handle_paste(paste);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, \
       KeyModifiers::NONE));" ]

(* src/chatwidget/tests/slash_commands.rs:76 *)
let recall_latest_after_clearing () =
  scenario
    [ Act "chat.bottom_pane .set_composer_text(String::new(), Vec::new(), \
       Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::NONE));";
      Act "chat.bottom_pane.composer_text()" ]

(* src/chatwidget/tests/slash_commands.rs:83 *)
let next_add_to_history_event () =
  scenario
    [ Act "loop {";
      Act "match rx.try_recv() {";
      Act "Ok(AppEvent::AppendMessageHistoryEntry { text, .. }) => return \
       text, Ok(_) => continue, Err(TryRecvError::Empty) => {";
      Check "panic!(\"expected AppendMessageHistoryEntry event but queue was \
       empty\") }";
      Act "Err(TryRecvError::Disconnected) => {";
      Check "panic!(\"expected AppendMessageHistoryEntry event but channel \
       closed\") }" ]

(* src/chatwidget/tests/slash_commands.rs:98 *)
let next_copy_selection () =
  scenario
    [ Setup "let selection = match rx.try_recv() {";
      Check "Ok(AppEvent::CopySelection { text, label, .. }) => \
       (text.to_string(), label), other => panic!(\"expected selected \
       clipboard content, got ...";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::SettingsSelectionClosed));";
      Act "selection" ]

(* src/chatwidget/tests/slash_commands.rs:110 *)
let service_tier_commands_and_saved_selection_respect_independent_speed_policy () =
  scenario
    [ Setup "for (fast_enabled, ultrafast_enabled) in [(false, true), (true, \
       false)] {";
      Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "preset.service_tiers = [\"priority\", \"ultrafast\"] \
       .into_iter() .map(|tier| \
       codex_protocol::openai_models::ModelServiceTier {";
      Act "preset.default_service_tier = Some(\"ultrafast\".to_string());";
      Act "chat.set_feature_enabled(Feature::FastMode, fast_enabled);";
      Check "assert_eq!( chat.current_service_tier(), \
       ultrafast_enabled.then_some(\"ultrafast\") );";
      Check "assert_eq!( chat.current_model_service_tier_commands() \
       .into_iter() .map(|tier| tier.id) .collect::<Vec<_>>(), vec![ if \
       ultrafast_enabled {";
      Setup "let snapshot_name = if ultrafast_enabled {";
      Snapshot "insta::assert_snapshot!( snapshot_name, \
       normalize_snapshot_paths(render_bottom_popup(&chat, /*width*/ \
       80)) );" ]

(* src/chatwidget/tests/slash_commands.rs:160 *)
let service_tier_commands_lowercase_catalog_names () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Check "let expected_description = preset .service_tiers .iter() \
       .find(|tier| tier.id == ServiceTier::Fast.request_value()) \
       .expect(\"fast tier\") ...";
      Check "preset .service_tiers .iter_mut() .find(|tier| tier.id == \
       ServiceTier::Fast.request_value()) .expect(\"fast tier\") .name \
       = \"Fast\".to_string();";
      Act "set_test_model_catalog(&mut chat, vec![preset]);";
      Check "assert_eq!( chat.current_model_service_tier_commands(), \
       vec![ServiceTierCommand {";
      Act "id: ServiceTier::Fast.request_value().to_string(), name: \
       \"fast\".to_string(), description: expected_description, }] );" ]

(* src/chatwidget/tests/slash_commands.rs:189 *)
let slash_compact_eagerly_queues_follow_up_before_turn_start () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(SlashCommand::Compact);";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Act "match rx.try_recv() {";
      Act "Ok(AppEvent::CodexOp(Op::Compact)) => {}";
      Check "other => panic!(\"expected compact op to be submitted, got \
       {other:?}\"), }";
      Act "chat.bottom_pane.set_composer_text( \"queued before compact turn \
       start\".to_string(), Vec::new(), Vec::new(), );";
      Check "assert!(chat.input_queue.pending_steers.is_empty());";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:217 *)
let slash_recap_requests_generation_for_current_thread () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.dispatch_command(SlashCommand::Recap);";
      Check "assert_matches!( rx.try_recv(), Ok(AppEvent::GenerateRecap {";
      Act "thread_id: requested_thread_id, }) if requested_thread_id == \
       thread_id );" ]

(* src/chatwidget/tests/slash_commands.rs:234 *)
let queued_and_offline_dispatches_rank_the_next_slash_menu () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane .set_composer_text(\"/config\".into(), vec![], \
       vec![]);";
      Act "chat.handle_restricted_key( KeyCode::Enter.into(), \
       crate::bottom_pane::RestrictedInputMode::Disconnected, );";
      Act "chat.handle_key_event(KeyCode::Esc.into());";
      Setup "let select = |chat: &mut ChatWidget, input: &str| {";
      Act "chat.bottom_pane .set_composer_text(input.into(), vec![], \
       vec![]);";
      Check "assert_eq!( select(&mut chat, \"/\"), \
       InputResult::Command(SlashCommand::Config) );";
      Setup "for (input, expected) in [ (\"/\", SlashCommand::Statusline), \
       (\"/sta\", SlashCommand::Statusline), (\"/status\", \
       SlashCommand::Status), ] {";
      Check "assert_eq!(select(&mut chat, input), \
       InputResult::Command(expected));" ]

(* src/chatwidget/tests/slash_commands.rs:265 *)
let queued_goal_keeps_the_menu_after_catalog_refresh () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.handle_key_event(KeyCode::Esc.into());";
      Check "assert_eq!(chat.queued_user_message_texts(), [\"/goal\"]);";
      Check "assert_eq!(recall_latest_after_clearing(&mut chat), \"/goal\");";
      Setup "let model = persistent_model(&chat);";
      Act "chat.sync_model_commands();";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) .any(|event| \
       matches!(event, AppEvent::OpenThreadGoalMenu { .. })) );" ]

(* src/chatwidget/tests/slash_commands.rs:289 *)
let unavailable_queued_persistent_command_drains_next_prompt () =
  scenario
    [ Setup "for (command, side) in [(\"/persistent\", false), (\"/goal\", \
       true)] {";
      Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "set_test_model_catalog(&mut chat, vec![model]);";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "queue_composer_text_with_tab(&mut chat, command);";
      Act "if !side {";
      Setup "let Op::UserTurn { items, .. } = next_submit_op(&mut ops) else {";
      Check "assert_matches!(items.as_slice(), [UserInput::Text { text, .. }] \
       if text == \"next task\");" ]

(* src/chatwidget/tests/slash_commands.rs:312 *)
let queued_persistent_command_keeps_draft_images () =
  scenario
    [ Setup "for command in [\"/persistent\", \"/gooal\"] {";
      Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let model = persistent_model(&chat);";
      Act "set_test_model_catalog(&mut chat, vec![model]);";
      Setup "let image = Arc::from(\"https://example.com/draft.png\");";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);";
      Check "assert_eq!(chat.remote_image_urls(), vec![image]);";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()).any(|event| \
       matches!( event, AppEvent::SelectSessionModel {" ]

(* src/chatwidget/tests/slash_commands.rs:339 *)
let queued_review_waits_for_its_picker_before_running_later_commands () =
  scenario
    [ Setup "let (mut chat, mut rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.insert_str(text);";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"\");";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Select a review preset\"));";
      Act "chat.handle_key_event(KeyCode::Esc.into());";
      Setup "let mut compactions = 0;";
      Act "match event {";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"/\");" ]

(* src/chatwidget/tests/slash_commands.rs:386 *)
let queued_slash_compact_dispatches_after_active_turn () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "queue_composer_text_with_tab(&mut chat, \"/compact\");";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);";
      Check "assert_eq!( chat.input_queue .queued_user_messages .front() \
       .unwrap() .action, QueuedInputAction::ParseSlash );";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!( events .iter() .any(|event| matches!(event, \
       AppEvent::CodexOp(Op::Compact))), \"expected queued /compact to \
       submit compact op; events: ..." ]

(* src/chatwidget/tests/slash_commands.rs:417 *)
let queued_slash_review_with_args_dispatches_after_active_turn () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "queue_composer_text_with_tab(&mut chat, \"/review check \
       regressions\");";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", \
       Some(\"done\"));";
      Act "match op_rx.try_recv() {";
      Check "Ok(Op::Review { target }) => assert_eq!( target, \
       ReviewTarget::Custom {";
      Act "instructions: \"check regressions\".to_string(), }";
      Check "), other => panic!(\"expected queued /review to submit review \
       op, got {other:?}\"), }" ]

(* src/chatwidget/tests/slash_commands.rs:438 *)
let queued_slash_review_with_args_restores_for_edit () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "queue_composer_text_with_tab(&mut chat, \"/review check \
       regressions\");";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Check "assert_eq!( chat.bottom_pane.composer_text(), \"/review check \
       regressions\" );" ]

(* src/chatwidget/tests/slash_commands.rs:453 *)
let queued_bang_shell_dispatches_after_active_turn () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "queue_composer_text_with_tab(&mut chat, \"!echo hi\");";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);";
      Check "assert_eq!( chat.input_queue .queued_user_messages .front() \
       .unwrap() .action, QueuedInputAction::RunShell );";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));";
      Act "match op_rx.try_recv() {";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());" ]

(* src/chatwidget/tests/slash_commands.rs:482 *)
let queued_empty_bang_shell_reports_help_when_dequeued_and_drains_next_input () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "queue_composer_text_with_tab(&mut chat, \"!\");";
      Act "queue_composer_text_with_tab(&mut chat, \"hello after help\");";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Setup "let rendered = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "Op::UserTurn { items, .. } => assert_eq!( items, \
       vec![UserInput::Text {";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());" ]

(* src/chatwidget/tests/slash_commands.rs:519 *)
let queued_bang_shell_waits_for_user_shell_completion_before_next_input () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "queue_composer_text_with_tab(&mut chat, \"!echo hi\");";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", \
       Some(\"done\"));";
      Check "Ok(Op::RunUserShellCommand { command }) => assert_eq!(command, \
       \"echo hi\"), other => panic!(\"expected queued shell command \
       op, got {other:?}\"), }";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);";
      Setup "let begin = begin_exec_with_source( &mut chat, \
       \"user-shell-echo\", \"echo hi\", ExecCommandSource::UserShell, \
       );";
      Act "handle_turn_completed(&mut chat, \"turn-2\", /*duration_ms*/ \
       None);";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());" ]

(* src/chatwidget/tests/slash_commands.rs:559 *)
let assert_cancelled_queued_menu_drains_next_input () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "queue_composer_text_with_tab(&mut chat, command);";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));";
      Act "chat.set_queue_autosend_suppressed(/*suppressed*/ false);";
      Act "match next_submit_op(&mut op_rx) {";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());" ]

(* src/chatwidget/tests/slash_commands.rs:613 *)
let queued_slash_menu_cancel_drains_next_input () =
  scenario
    [ Check "assert_cancelled_queued_menu_drains_next_input( \"/model\", \
       \"Select Model\", KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE), ) .await;";
      Check "assert_cancelled_queued_menu_drains_next_input( \"/permissions \
       \", \"Update Model Permissions\", \
       KeyEvent::new(KeyCode::Char('c'), ..." ]

(* src/chatwidget/tests/slash_commands.rs:629 *)
let queued_settings_selection_applies_before_next_input () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "preset.supported_reasoning_efforts.truncate(1);";
      Act "set_test_model_catalog(&mut chat, vec![preset]);";
      Act "queue_composer_text_with_tab(&mut chat, \"/model\");";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!( popup.contains(\"Select Model and Effort\"), \"expected \
       model menu to open; popup:\\n{popup}\" );";
      Check "Op::UserTurn { model, effort, .. } => assert_eq!( (model, \
       effort), (\"gpt-5.6-terra\".to_string(), Some(selected_effort)) \
       ), other => ...";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());" ]

(* src/chatwidget/tests/slash_commands.rs:682 *)
let queued_bare_rename_drains_next_input_after_name_update () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "queue_composer_text_with_tab(&mut chat, \"hello after rename\");";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);";
      Act "chat.handle_paste(\"Queued rename\".to_string());";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::CodexOp(Op::SetThreadName { name }) if name == \
       \"Queued rename\" )), \"expected rename ...";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());" ]

(* src/chatwidget/tests/slash_commands.rs:733 *)
let queued_inline_rename_does_not_drain_again_before_turn_started () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "queue_composer_text_with_tab(&mut chat, \"first after rename\");";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", \
       Some(\"done\"));";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::CodexOp(Op::SetThreadName { name }) if name == \
       \"Queued rename\" )), \"expected queued ...";
      Setup "let input_state = chat.capture_thread_input_state().unwrap();";
      Check "assert!(!chat.input_queue.user_turn_pending_start);";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());" ]

(* src/chatwidget/tests/slash_commands.rs:826 *)
let queued_unknown_slash_reports_error_when_dequeued () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Act "chat.set_local_worktree_operations(/*enabled*/ false);";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));";
      Act "lines_to_single_string(lines).contains(\"Unrecognized command \
       '/worktree'\") }));";
      Setup "let drain = \
       chat.submit_queued_slash_prompt(UserMessage::from(\"/worktree\").into());";
      Check "assert!(drain_insert_history(&mut rx).iter().any(|lines| {" ]

(* src/chatwidget/tests/slash_commands.rs:868 *)
let ctrl_d_quits_without_prompt () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('d'), \
       KeyModifiers::CONTROL));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::Exit(ExitMode::ShutdownFirst)));" ]

(* src/chatwidget/tests/slash_commands.rs:876 *)
let ctrl_d_with_modal_open_does_not_quit () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.open_approvals_popup();";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('d'), \
       KeyModifiers::CONTROL));";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:886 *)
let slash_init_does_not_depend_on_loaded_instruction_sources () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.instruction_source_paths = \
       vec![codex_utils_path_uri::PathUri::from_abs_path( \
       &chat.config.cwd.join(\"project-instructions.md\"), )];";
      Act "submit_composer_text(&mut chat, \"/init\");";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Check "assert_eq!(recall_latest_after_clearing(&mut chat), \"/init\");" ]

(* src/chatwidget/tests/slash_commands.rs:900 *)
let bare_slash_command_is_available_from_local_recall_after_dispatch () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "submit_composer_text(&mut chat, \"/diff\");";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::NONE));";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"/diff\");" ]

(* src/chatwidget/tests/slash_commands.rs:911 *)
let inline_slash_command_is_available_from_local_recall_after_dispatch () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "submit_composer_text(&mut chat, \"/rename Better title\");";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::NONE));";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"/rename Better \
       title\");" ]

(* src/chatwidget/tests/slash_commands.rs:922 *)
let goal_slash_command_with_extra_os_emits_set_goal_event () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_traditional_goals(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Setup "let command = \"/goooooooooooal --tokens 98.5K improve benchmark \
       coverage\";";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Setup "let AppEvent::SetThreadGoalDraft {";
      Check "assert_eq!(draft.objective, \"--tokens 98.5K improve benchmark \
       coverage\");";
      Check "assert_eq!(recall_latest_after_clearing(&mut chat), command);" ]

(* src/chatwidget/tests/slash_commands.rs:949 *)
let goal_slash_command_uses_plain_text_for_mentions () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_traditional_goals(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "sigil: '$', mention: \"figma\".to_string(), path: \
       \"app://figma\".to_string(), }], \
       crate::bottom_pane::CommandPrefixHandling::default(), );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Setup "let draft = next_goal_draft(&mut rx, thread_id);";
      Check "assert_eq!(draft.objective, \"use $figma for the mockup\");";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/slash_commands.rs:976 *)
let goal_slash_command_emits_attached_images () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_traditional_goals(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Check "std::fs::write(&local_image, b\"png bytes\").expect(\"write \
       local image\");";
      Act "chat.set_remote_image_urls(vec![Arc::clone(&remote_url)]);";
      Setup "let draft = next_goal_draft(&mut rx, thread_id);";
      Check "assert_eq!(draft.local_images.len(), 1);";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/slash_commands.rs:1013 *)
let persistent_model () =
  scenario
    [ Setup "let mut model = get_available_model(chat, \"gpt-5.5\");";
      Act "model .supported_reasoning_efforts .push(ReasoningEffortPreset {";
      Act "effort: ReasoningEffortConfig::Persistent, description: \
       \"Continue working\".into(), });";
      Act "model" ]

(* src/chatwidget/tests/slash_commands.rs:1025 *)
let persistent_commands_use_the_current_model_or_offer_only_eligible_models () =
  scenario
    [ Setup "for command in [\"/goal\", \"/persistent\"] {";
      Setup "for current_supports_persistent in [false, true] {";
      Act "chat.thread_id = Some(ThreadId::new());";
      Check "assert!(chat.on_models_loaded(request_id, Ok(models)));";
      Snapshot "assert_chatwidget_snapshot!(\"goal_persistent_command\", menu);";
      Snapshot "assert_chatwidget_snapshot!( \"persistent_model_picker\", \
       render_bottom_popup(&chat, /*width*/ 80) );";
      Setup "let selections: Vec<_> = std::iter::from_fn(|| \
       rx.try_recv().ok()) .filter_map(|event| match event {";
      Check "model, effort, service_tier, } => Some((model, effort, \
       service_tier)), AppEvent::OpenThreadGoalMenu { .. } => \
       panic!(\"unexpected goal menu\"), _ => ...";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/slash_commands.rs:1089 *)
let persistent_toggle_restores_supported_effort_and_goal_only_enables () =
  scenario
    [ Setup "for prior in [ReasoningEffortConfig::High, \
       ReasoningEffortConfig::Ultra] {";
      Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "model.default_reasoning_effort = ReasoningEffortConfig::Medium;";
      Act "set_test_model_catalog(&mut chat, vec![model]);";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::Persistent));";
      Snapshot "assert_chatwidget_snapshot!(\"disable_persistent_command\", \
       menu);";
      Check "assert_eq!(chat.remote_image_urls(), vec![image]);";
      Setup "let expected = if prior == ReasoningEffortConfig::High {";
      Check "assert_eq!(selections, vec![(\"gpt-5.5\".to_string(), \
       Some(expected))]);" ]

(* src/chatwidget/tests/slash_commands.rs:1128 *)
let persistent_turn_footer_tracks_work_and_sleep () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::Persistent));";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.refresh_goal_status_indicator_for_time_tick();";
      Act "id: \"clock\".into(), duration_ms: 1000, });";
      Setup "let sleeping = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert_matches!(next_submit_op(&mut ops), Op::UserTurn { items, \
       .. }";
      Snapshot "assert_chatwidget_snapshot!( \"persistent_footer\", \
       normalize_snapshot_paths([working, sleeping, \
       idle].join(\"\\n\\n\")) );" ]

(* src/chatwidget/tests/slash_commands.rs:1158 *)
let blocked_model_selection_keeps_goal_creation () =
  scenario
    [ Setup "for provider_changed in [false, true] {";
      Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Setup "let model = persistent_model(&chat);";
      Act "if provider_changed {";
      Act "chat.sync_model_commands();";
      Act "chat.set_model(crate::model_catalog::LUNA_RESERVE_MODEL);";
      Check "assert!(std::iter::from_fn(|| rx.try_recv().ok()).any(|event| {" ]

(* src/chatwidget/tests/slash_commands.rs:1180 *)
let persistent_catalog_rejects_saved_goal_objectives () =
  scenario
    [ Setup "let (mut chat, mut rx, mut ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let model = persistent_model(&chat);";
      Act "set_test_model_catalog(&mut chat, vec![model]);";
      Act "chat.local_settings.tui.quick_dials.insert( \"1\".into(), \
       codex_config::types::QuickDial {";
      Act "input: \"/goal improve benchmark coverage\".into(), label: None, \
       },";
      Act "chat.recall_quick_dial(/*slot*/ 1);";
      Check "assert_matches!(ops.try_recv(), Err(TryRecvError::Empty));";
      Snapshot "insta::assert_snapshot!(lines_to_single_string(&drain_insert_history(&mut \
       rx)[0]), @\"■ Preset 1 was not sent. Use /goal to enable \
       persistent mode, ..." ]

(* src/chatwidget/tests/slash_commands.rs:1199 *)
let persistent_catalog_preserves_typed_goal_text () =
  scenario
    [ Setup "for queued in [false, true] {";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Act "set_test_model_catalog(&mut chat, vec![model]);";
      Act "if queued {";
      Setup "let Op::UserTurn { items, .. } = next_submit_op(&mut op_rx) else \
       {";
      Check "assert_matches!(items.as_slice(), [UserInput::Text { text: sent, \
       .. }] if sent == text);";
      Check "assert_eq!(chat.bottom_pane.composer_text(), format!(\" \
       {text}\"));";
      Check "assert_eq!(recall_latest_after_clearing(&mut chat), \" /GOAL \
       clear\");" ]

(* src/chatwidget/tests/slash_commands.rs:1245 *)
let bare_goal_slash_command_drains_pending_submission_state () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Act "chat.thread_id = Some(thread_id);";
      Act "hidden.show_in_picker = false;";
      Check "assert_eq!( \
       crate::bottom_pane::slash_commands::find_builtin_command( \
       \"persistent\", chat.builtin_command_flags() ), None );";
      Setup "let local_image = PathBuf::from(\"/tmp/goal-menu-local.png\");";
      Act "chat.bottom_pane .set_composer_text(\"/goal\".to_string(), \
       Vec::new(), vec![local_image]);";
      Check "assert_matches!( rx.try_recv(), Ok(AppEvent::OpenThreadGoalMenu \
       { thread_id: opened }) if opened == thread_id );";
      Check "assert!(chat.bottom_pane.composer_local_image_paths().is_empty());" ]

(* src/chatwidget/tests/slash_commands.rs:1280 *)
let goal_control_slash_commands_emit_goal_events () =
  scenario
    [ Setup "let cases = [ (\"/goal clear\", None), (\"/goal pause\", \
       Some(AppThreadGoalStatus::Paused)), (\"/goal resume\", \
       Some(AppThreadGoalStatus::Active)), ];";
      Setup "for (command, status) in cases {";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Act "chat.thread_id = Some(thread_id);";
      Act "set_test_model_catalog(&mut chat, vec![model]);";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Check "assert_eq!(actual_status, status);";
      Setup "let AppEvent::ClearThreadGoal {";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"xx\");" ]

(* src/chatwidget/tests/slash_commands.rs:1336 *)
let goal_control_slash_command_without_thread_shows_full_usage () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Act "submit_composer_text(&mut chat, \"/goal pause\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1, \"expected goal usage message\");";
      Snapshot "insta::assert_snapshot!( lines_to_single_string(&cells[0]), @\"• \
       Usage: /goal [<objective>|clear|edit|pause|resume] The session \
       must start before ..." ]

(* src/chatwidget/tests/slash_commands.rs:1351 *)
let goal_edit_slash_command_opens_goal_editor () =
  scenario
    [ Setup "for thread_id in [Some(ThreadId::new()), None] {";
      Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Act "chat.thread_id = thread_id;";
      Act "submit_composer_text(&mut chat, \"/goal edit\");";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));";
      Setup "let AppEvent::OpenThreadGoalEditor {";
      Check "panic!(\"expected OpenThreadGoalEditor, got {event:?}\");";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/slash_commands.rs:1373 *)
let queued_goal_slash_command_emits_set_goal_event_after_thread_starts () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_traditional_goals(&mut chat);";
      Setup "let command = \"/goal improve benchmark coverage\";";
      Act "submit_composer_text(&mut chat, command);";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);";
      Act "chat.thread_id = Some(thread_id);";
      Setup "let draft = next_goal_draft(&mut rx, thread_id);";
      Check "assert_eq!(draft.objective, \"improve benchmark coverage\");";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/slash_commands.rs:1392 *)
let persistent_goal_prompt_validates_paste_before_queueing () =
  scenario
    [ Setup "let (mut chat, mut rx, mut ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Act "set_test_model_catalog(&mut chat, vec![model]);";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Act "chat.bottom_pane .set_composer_text(\"/goal\".into(), \
       Vec::new(), Vec::new());";
      Check "assert_eq!( chat.input_queue.queued_user_messages[0].action, \
       QueuedInputAction::Literal );";
      Setup "let Op::UserTurn { items, .. } = next_submit_op(&mut ops) else {";
      Check "assert_eq!(next_add_to_history_event(&mut rx), \" /goal \
       clear\");" ]

(* src/chatwidget/tests/slash_commands.rs:1426 *)
let queued_goal_slash_command_preserves_large_paste () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "enable_traditional_goals(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);";
      Act "chat.sync_model_commands();";
      Setup "let draft = next_goal_draft(&mut rx, thread_id);";
      Check "assert_eq!(draft.pending_pastes[0].1, paste);";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/slash_commands.rs:1451 *)
let queued_goal_slash_command_restores_large_paste_for_edit () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_traditional_goals(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "queue_goal_with_large_paste(&mut chat, paste.clone());";
      Check "assert_eq!(chat.bottom_pane.composer_pending_pastes()[0].1, \
       paste);";
      Setup "let draft = next_goal_draft(&mut rx, thread_id);";
      Check "assert_eq!(draft.pending_pastes[0].1, paste);";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/slash_commands.rs:1473 *)
let interrupt_disambiguates_same_sized_goal_pastes () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_traditional_goals(&mut chat);";
      Act "queue_goal_with_large_paste(&mut chat, first);";
      Act "chat.handle_paste(second.clone());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::NONE));";
      Setup "let remaining = chat.bottom_pane.composer_pending_pastes();";
      Check "assert_eq!(remaining.len(), 1);";
      Check "assert_eq!(remaining[0].1, second);";
      Check "assert!(chat.bottom_pane.composer_text().contains(&remaining[0].0));" ]

(* src/chatwidget/tests/slash_commands.rs:1496 *)
let queued_goal_slash_command_preserves_current_draft_metadata () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_traditional_goals(&mut chat);";
      Setup "let command = \"/goal improve benchmark coverage\";";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));";
      Act "chat.set_remote_image_urls(vec![Arc::clone(&remote_url)]);";
      Act "chat.thread_id = Some(thread_id);";
      Setup "let _ = next_goal_draft(&mut rx, thread_id);";
      Check "assert_no_submit_op(&mut op_rx);";
      Check "assert_eq!( chat.bottom_pane.composer_local_image_paths(), \
       vec![local_image] );" ]

(* src/chatwidget/tests/slash_commands.rs:1534 *)
let restored_queued_goal_slash_command_emits_set_goal_event () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_traditional_goals(&mut chat);";
      Setup "let command = \"/goal improve benchmark coverage\";";
      Check "let input_state = chat .capture_thread_input_state() \
       .expect(\"expected queued input state\");";
      Act "enable_traditional_goals(&mut restored_chat);";
      Act "preserve_in_flight_turn: true, },";
      Act "restored_chat.thread_id = Some(thread_id);";
      Setup "let _ = next_goal_draft(&mut restored_rx, thread_id);";
      Check "assert_no_submit_op(&mut restored_op_rx);" ]

(* src/chatwidget/tests/slash_commands.rs:1562 *)
let merged_history_record_preserves_raw_text_and_rebased_elements () =
  scenario
    [ Setup "let first = UserMessage {";
      Act "text: \"Ask $figma\".to_string(), local_images: Vec::new(), \
       remote_image_urls: Vec::new(), text_elements: \
       vec![TextElement::new((4..10).into(), ...";
      Act "sigil: '$', mention: \"figma\".to_string(), path: \
       \"app://figma\".to_string(), }], };";
      Setup "let second = UserMessage::from(\"internal prompt\");";
      Setup "let (_message, history_record) = \
       merge_user_messages_with_history_record(vec![ (first, \
       UserMessageHistoryRecord::UserMessageText), ( second, ...";
      Act "text: \"/goal inspect [Image #1]\".to_string(), text_elements: \
       vec![TextElement::new( (14..24).into(), Some(\"[Image \
       #1]\".to_string()), )], }), ), ]);";
      Check "assert_eq!( history_record, \
       UserMessageHistoryRecord::Override(UserMessageHistoryOverride {";
      Act "text: \"Ask $figma\\n/goal inspect [Image #1]\".to_string(), \
       text_elements: vec![ TextElement::new((4..10).into(), \
       Some(\"$figma\".to_string())), ..." ]

(* src/chatwidget/tests/slash_commands.rs:1603 *)
let merged_history_record_remaps_override_image_placeholders () =
  scenario
    [ Setup "let first_placeholder = \"[Image #1]\";";
      Setup "let second_placeholder = \"[Image #1]\";";
      Setup "let first = UserMessage {";
      Act "text: format!(\"first {first_placeholder}\"), local_images: \
       vec![LocalImageAttachment {";
      Act "text: format!(\"internal {second_placeholder}\"), local_images: \
       vec![LocalImageAttachment {";
      Setup "let (message, history_record) = \
       merge_user_messages_with_history_record(vec![ (first, \
       UserMessageHistoryRecord::UserMessageText), ( second, ...";
      Check "assert_eq!(message.text, \"first [Image #1]\\ninternal [Image \
       #2]\");";
      Check "assert_eq!( message .local_images .iter() .map(|image| \
       image.placeholder.as_str()) .collect::<Vec<_>>(), vec![\"[Image \
       #1]\", \"[Image #2]\"] );";
      Check "assert_eq!( history_record, \
       UserMessageHistoryRecord::Override(UserMessageHistoryOverride {" ]

(* src/chatwidget/tests/slash_commands.rs:1676 *)
let interrupted_merged_message_history_encodes_mentions_once () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_agent_message_delta(\"Final answer \
       line\\n\".to_string());";
      Act "chat.bottom_pane.set_composer_text_with_mention_bindings( \
       text.to_string(), Vec::new(), Vec::new(), vec![MentionBinding {";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "panic!(\"expected text item, got {items:?}\");";
      Setup "let [ UserInput::Text {";
      Check "panic!(\"expected resubmitted text item, got {items:?}\");";
      Check "assert_eq!(next_add_to_history_event(&mut rx), encoded);" ]

(* src/chatwidget/tests/slash_commands.rs:1735 *)
let slash_rename_prefills_existing_thread_name () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_name = Some(\"Current project title\".to_string());";
      Act "chat.dispatch_command(SlashCommand::Rename);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"slash_rename_prefilled_prompt\", \
       popup);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::CodexOp(Op::SetThreadName { name })) if name == \
       \"Current project title\" );" ]

(* src/chatwidget/tests/slash_commands.rs:1753 *)
let slash_rename_requests_and_prefills_an_editable_title_suggestion () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_name = Some(\"Current project title\".to_string());";
      Snapshot "assert_chatwidget_snapshot!(\"slash_rename_suggestion_loading\", \
       popup);";
      Check "assert_eq!(requested_thread_id, thread_id);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"slash_rename_suggestion_prefilled\", \
       popup);";
      Check "assert_eq!(chat.thread_name.as_deref(), Some(\"Current project \
       title\"));";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::CodexOp(Op::SetThreadName { name })) if name == \
       \"Fix login timeout\" );" ]

(* src/chatwidget/tests/slash_commands.rs:1790 *)
let slash_rename_preserves_manual_edits_when_suggestion_arrives () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.dispatch_command(SlashCommand::Rename);";
      Act "Ok(AppEvent::SuggestThreadName {";
      Check "assert_eq!(requested_thread_id, thread_id);";
      Act "chat.handle_paste(\"My own title\".to_string());";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!(popup.contains(\"My own title\"));";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::CodexOp(Op::SetThreadName { name })) if name == \
       \"My own title\" );" ]

(* src/chatwidget/tests/slash_commands.rs:1825 *)
let slash_rename_without_existing_thread_name_starts_empty () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(SlashCommand::Rename);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!(popup.contains(\"Name thread\"));";
      Check "assert!(popup.contains(\"Type a name and press Enter\"));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:1840 *)
let usage_error_slash_command_is_available_from_local_recall () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "submit_composer_text(&mut chat, \"/raw maybe\");";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let rendered = cells .iter() .map(|cell| \
       lines_to_single_string(cell)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert!( rendered.contains(\"Usage: /raw [on|off]\"), \"expected \
       usage message, got: {rendered:?}\" );";
      Check "assert_eq!(recall_latest_after_clearing(&mut chat), \"/raw \
       maybe\");" ]

(* src/chatwidget/tests/slash_commands.rs:1861 *)
let signed_out_usage_command_reports_chatgpt_login_requirement () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "submit_composer_text(&mut chat, \"/usage\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let rendered = cells .iter() .map(|cell| \
       lines_to_single_string(cell)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"signed_out_usage_command_reports_chatgpt_login_requirement\", \
       rendered );";
      Check "assert_eq!(recall_latest_after_clearing(&mut chat), \"/usage\");" ]

(* src/chatwidget/tests/slash_commands.rs:1880 *)
let signed_out_usage_command_with_args_reports_chatgpt_login_requirement () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "submit_composer_text(&mut chat, \"/usage weekly\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let rendered = cells .iter() .map(|cell| \
       lines_to_single_string(cell)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert!( rendered.contains(\"Sign in with ChatGPT to use \
       /usage.\"), \"expected ChatGPT login requirement, got: \
       {rendered:?}\" );";
      Check "assert_eq!(recall_latest_after_clearing(&mut chat), \"/usage \
       weekly\");" ]

(* src/chatwidget/tests/slash_commands.rs:1899 *)
let usage_command_with_invalid_view_reports_usage_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "submit_composer_text(&mut chat, \"/usage monthly\");";
      Setup "let rendered = drain_insert_history(&mut rx) .iter() .map(|cell| \
       lines_to_single_string(cell)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Snapshot "assert_chatwidget_snapshot!(\"usage_command_with_invalid_view_reports_usage\", \
       rendered);";
      Check "assert_eq!(recall_latest_after_clearing(&mut chat), \"/usage \
       monthly\");" ]

(* src/chatwidget/tests/slash_commands.rs:1915 *)
let usage_views_open_the_requested_summary_mode () =
  scenario
    [ Setup "for (argument, expected) in [ (\"daily\", \
       TokenActivityView::Daily), (\"weekly\", \
       TokenActivityView::Weekly), (\"cumulative\", ...";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "submit_composer_text(&mut chat, &format!(\"/usage \
       {argument}\"));";
      Setup "let view = std::iter::from_fn(|| \
       rx.try_recv().ok()).find_map(|event| match event {";
      Act "AppEvent::OpenAnalytics { view } => view, _ => None, });";
      Check "assert_eq!(view, Some(expected));" ]

(* src/chatwidget/tests/slash_commands.rs:1934 *)
let usage_command_tracks_account_changes_in_the_open_picker () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual_with_auth( /*model_override*/ None, \
       /*has_chatgpt_account*/ false, ...";
      Act "chat.bottom_pane .set_composer_text(\"/us\".into(), vec![], \
       vec![]);";
      Check "assert!(chat.no_modal_or_popup_active());";
      Act "chat.bottom_pane .set_composer_text(\"/\".into(), vec![], \
       vec![]);";
      Act "chat.bottom_pane.set_disable_paste_burst(/*disabled*/ true);";
      Snapshot "assert_chatwidget_snapshot!( \"usage_command_chatgpt_picker\", \
       normalize_snapshot_paths(render_bottom_popup(&chat, /*width*/ \
       80)) );";
      Check "assert!(chat.no_modal_or_popup_active());";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/slash_commands.rs:1973 *)
let usage_command_follows_the_active_provider_with_a_chatgpt_login () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual_with_auth( /*model_override*/ None, \
       /*has_chatgpt_account*/ true, ...";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "name: \"Gateway\".into(), usage_url: \
       Some(\"https://gateway.example.com/v1/usage/me\".into()), \
       ..Default::default() },";
      Check "assert!(!chat.no_modal_or_popup_active());";
      Snapshot "assert_chatwidget_snapshot!( \"usage_command_gateway_picker\", \
       normalize_snapshot_paths(render_bottom_popup(&chat, /*width*/ \
       80)) );";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert!(chat.no_modal_or_popup_active());";
      Act "chat.set_model_provider(\"openai\");";
      Check "assert!(chat.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/slash_commands.rs:2019 *)
let usage_command_on_a_chatgpt_gateway_opens_account_analytics_without_resets () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.config.model_providers.insert( \"gateway\".into(), \
       codex_model_provider_info::ModelProviderInfo {";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Redeem reset\"));";
      Act "crate::test_support::HIDE_MEMBER_USAGE.sync_scope((), || {";
      Check "assert!(chat.pending_rate_limit_reset_hint().is_none());";
      Snapshot "assert_chatwidget_snapshot!( \
       \"usage_command_chatgpt_gateway_menu\", \
       render_bottom_popup(&chat, /*width*/ 80) );";
      Setup "let mut views = Vec::new();";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/slash_commands.rs:2083 *)
let usage_command_on_a_gateway_without_login_suggests_status () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.requires_openai_auth = false;";
      Act "chat.set_model_provider(\"gateway\");";
      Act "submit_composer_text(&mut chat, \"/usage\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1);";
      Snapshot "assert_chatwidget_snapshot!( \
       \"usage_command_gateway_unavailable\", \
       lines_to_single_string(&cells[0]) );";
      Check "assert!(chat.no_modal_or_popup_active());";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/slash_commands.rs:2100 *)
let unrecognized_slash_command_is_not_added_to_local_recall () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "submit_composer_text(&mut chat, \"/does-not-exist\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let rendered = cells .iter() .map(|cell| \
       lines_to_single_string(cell)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert!( rendered.contains(\"Unrecognized command \
       '/does-not-exist'\"), \"expected unrecognized-command message, \
       got: {rendered:?}\" );";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \
       \"/does-not-exist\");";
      Check "assert_eq!(recall_latest_after_clearing(&mut chat), \"\");" ]

(* src/chatwidget/tests/slash_commands.rs:2120 *)
let unavailable_slash_command_is_available_from_local_recall () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::Persistent));";
      Act "handle_turn_started(&mut chat, \"turn\");";
      Setup "for text in [ \"/init\", \"/plan inspect\", \"/compact\", \
       \"/review changes\", \"/review\", ] {";
      Act "chat.bottom_pane .set_composer_text(text.into(), Vec::new(), \
       Vec::new());";
      Check "assert_eq!(chat.bottom_pane.composer_text(), text);";
      Setup "let rendered = cells .iter() .map(|cell| \
       lines_to_single_string(cell)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert!( rendered.contains(\"'/review' is disabled while a task \
       is in progress.\"), \"expected disabled-command message, got: \
       {rendered:?}\" );";
      Check "assert_eq!(recall_latest_after_clearing(&mut chat), \
       \"/review\");" ]

(* src/chatwidget/tests/slash_commands.rs:2152 *)
let no_op_stub_slash_command_is_available_from_local_recall () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "submit_composer_text(&mut chat, \"/debug-m-drop\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let rendered = cells .iter() .map(|cell| \
       lines_to_single_string(cell)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert!( rendered.contains(\"Memory maintenance\"), \"expected \
       stub message, got: {rendered:?}\" );";
      Check "assert_eq!(recall_latest_after_clearing(&mut chat), \
       \"/debug-m-drop\");" ]

(* src/chatwidget/tests/slash_commands.rs:2171 *)
let slash_exit_aliases_request_exit () =
  scenario
    [ Setup "for command in [SlashCommand::Quit, SlashCommand::Exit] {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(command);";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::Exit(ExitMode::ShutdownFirst)));" ]

(* src/chatwidget/tests/slash_commands.rs:2180 *)
let slash_logout_requests_app_server_logout () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(SlashCommand::Logout);";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::Logout));" ]

(* src/chatwidget/tests/slash_commands.rs:2189 *)
let slash_copy_state_tracks_turn_complete_final_reply () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", Some(\"Final \
       reply **markdown**\"));";
      Check "assert_eq!( chat.last_agent_markdown_text(), Some(\"Final reply \
       **markdown**\") );" ]

(* src/chatwidget/tests/slash_commands.rs:2201 *)
let slash_copy_picker_uses_completed_commentary_during_active_turn () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", \
       Some(\"Previous final response\"));";
      Act "handle_turn_started(&mut chat, \"active\");";
      Setup "let current_thread_id = chat.thread_id.map(|id| \
       id.to_string()).unwrap_or_default();";
      Act "file_environment: None, moderation: None, id: \
       \"active-commentary\".to_string(), text: commentary.to_string(), \
       phase: ...";
      Act "while rx.try_recv().is_ok() {}";
      Snapshot "insta::assert_snapshot!(render_bottom_popup(&chat, /*width*/ \
       80));";
      Check "assert_eq!( next_copy_selection(&mut rx), \
       (commentary.to_string(), \"Whole response\".to_string(),) );" ]

(* src/chatwidget/tests/slash_commands.rs:2240 *)
let slash_copy_state_tracks_plan_item_completion () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
       String::new(), \"turn-1\".to_string(), ...";
      Act "/*started_at_ms*/ None, /*completed_at_ms*/ 0, )), \
       /*replay_kind*/ None, );";
      Check "assert_eq!(chat.last_agent_markdown_text(), \
       Some(plan_text.as_str()));";
      Act "chat.dispatch_command(SlashCommand::Copy);";
      Check "assert_eq!( next_copy_selection(&mut rx), (plan_text, \"Whole \
       response\".to_string()) );";
      Setup "let _ = drain_insert_history(&mut rx);";
      Check "assert_eq!( next_copy_selection(&mut rx), (\"echo hi \
       \\n\".to_string(), \"sh code\".to_string()) );" ]

(* src/chatwidget/tests/slash_commands.rs:2299 *)
let slash_copy_picker_preserves_completed_source_whitespace_and_hides_directives () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Setup "let source = concat!( \"Intro \
       ::git-push{cwd=\\\"/repo\\\"}\\r\\n\\r\\n\", \
       \"```powershell\\r\\nWrite-Output value \\r\\nWrite-Output \
       done\\t\\r\\n```\\r\\n\\r\\n\", \"> ...";
      Act "complete_turn_with_message(&mut chat, \"turn-1\", Some(source));";
      Act "while rx.try_recv().is_ok() {}";
      Setup "for (key, expected, label) in [ ( '1', \
       \"Intro\\n\\n```powershell\\nWrite-Output value \\nWrite-Output \
       done\\t\\n```\\n\\n> Keep **formatting** \\n> > ...";
      Check "assert_eq!( render_bottom_popup(&chat, /*width*/ 100) \
       .matches(\"Blockquote\") .count(), 1 );";
      Check "assert_eq!( next_copy_selection(&mut rx), (expected.to_string(), \
       label.to_string()) );";
      Check "assert_eq!( ( chat.transcript.last_agent_markdown.as_deref(), \
       chat.transcript.last_agent_source.as_deref() ), (None, None) );" ]

(* src/chatwidget/tests/slash_commands.rs:2353 *)
let slash_copy_picker_defers_queued_input_until_selection_or_cancellation_settles () =
  scenario
    [ Setup "for queued in [\"/new\", \"/clear\", \"follow-up prompt\"] {";
      Setup "for close_key in [KeyCode::Enter, KeyCode::Esc] {";
      Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"active\");";
      Act "chat.dispatch_command(SlashCommand::Copy);";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), 1);";
      Check "assert_eq!( next_copy_selection(&mut rx), ( \"Previous \
       response\".to_string(), \"Whole response\".to_string() ) );";
      Check "assert_matches!(next_submit_op(&mut op_rx), Op::UserTurn { \
       items, .. } if items == vec![UserInput::Text { text: \
       queued.to_string(), text_elements: ..." ]

(* src/chatwidget/tests/slash_commands.rs:2410 *)
let slash_copy_picker_previews_whole_response_code_blocks_and_blockquotes () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.transcript_mode = \
       crate::transcript_mode::TranscriptMode::Terminal;";
      Act "chat.transcript.last_agent_markdown = Some( \
       \"Overview\\n\\n```python\\nprint('first')\\nprint('second')\\n```\\n\\n> \
       Important quote\\n\\n```sh\\necho ...";
      Act "chat.dispatch_command(SlashCommand::Copy);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Setup "for expected in [ \"1. Whole response\", \"Overview\", \"2. \
       python code\", \"print('first')\", \"3. Blockquote\", \
       \"Important quote\", \"4. sh code\", \"echo ...";
      Check "assert!(popup.contains(expected), \"expected {expected:?} in \
       {popup}\");";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));" ]

(* src/chatwidget/tests/slash_commands.rs:2437 *)
let status_copies_the_open_report_from_any_tab () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Setup "let session_id = \"00000000-0000-0000-0000-000000000123\";";
      Check "chat.thread_id = \
       Some(ThreadId::from_string(session_id).expect(\"valid thread \
       ID\"));";
      Act "chat.config.cwd = test_path_buf(\"/workspace\").abs();";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Check "assert_eq!(label, \"Whole status\");";
      Snapshot "assert_chatwidget_snapshot!( \"slash_copy_whole_status\", \
       whole_status .replace(&directory, \"[[workspace]]\") ...";
      Setup "for _ in 0..2 {";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));" ]

let all_scenarios =
  [ force_pet_image_support ();
    force_tmux_pet_image_unsupported ();
    force_terminal_pet_image_unsupported ();
    force_old_iterm2_pet_image_unsupported ();
    fast_tier_command ();
    complete_turn_with_message ();
    submit_composer_text ();
    submit_current_composer ();
    queue_composer_text_with_tab ();
    queue_goal_with_large_paste ();
    recall_latest_after_clearing ();
    next_add_to_history_event ();
    next_copy_selection ();
    service_tier_commands_and_saved_selection_respect_independent_speed_policy ();
    service_tier_commands_lowercase_catalog_names ();
    slash_compact_eagerly_queues_follow_up_before_turn_start ();
    slash_recap_requests_generation_for_current_thread ();
    queued_and_offline_dispatches_rank_the_next_slash_menu ();
    queued_goal_keeps_the_menu_after_catalog_refresh ();
    unavailable_queued_persistent_command_drains_next_prompt ();
    queued_persistent_command_keeps_draft_images ();
    queued_review_waits_for_its_picker_before_running_later_commands ();
    queued_slash_compact_dispatches_after_active_turn ();
    queued_slash_review_with_args_dispatches_after_active_turn ();
    queued_slash_review_with_args_restores_for_edit ();
    queued_bang_shell_dispatches_after_active_turn ();
    queued_empty_bang_shell_reports_help_when_dequeued_and_drains_next_input ();
    queued_bang_shell_waits_for_user_shell_completion_before_next_input ();
    assert_cancelled_queued_menu_drains_next_input ();
    queued_slash_menu_cancel_drains_next_input ();
    queued_settings_selection_applies_before_next_input ();
    queued_bare_rename_drains_next_input_after_name_update ();
    queued_inline_rename_does_not_drain_again_before_turn_started ();
    queued_unknown_slash_reports_error_when_dequeued ();
    ctrl_d_quits_without_prompt ();
    ctrl_d_with_modal_open_does_not_quit ();
    slash_init_does_not_depend_on_loaded_instruction_sources ();
    bare_slash_command_is_available_from_local_recall_after_dispatch ();
    inline_slash_command_is_available_from_local_recall_after_dispatch ();
    goal_slash_command_with_extra_os_emits_set_goal_event ();
    goal_slash_command_uses_plain_text_for_mentions ();
    goal_slash_command_emits_attached_images ();
    persistent_model ();
    persistent_commands_use_the_current_model_or_offer_only_eligible_models ();
    persistent_toggle_restores_supported_effort_and_goal_only_enables ();
    persistent_turn_footer_tracks_work_and_sleep ();
    blocked_model_selection_keeps_goal_creation ();
    persistent_catalog_rejects_saved_goal_objectives ();
    persistent_catalog_preserves_typed_goal_text ();
    bare_goal_slash_command_drains_pending_submission_state ();
    goal_control_slash_commands_emit_goal_events ();
    goal_control_slash_command_without_thread_shows_full_usage ();
    goal_edit_slash_command_opens_goal_editor ();
    queued_goal_slash_command_emits_set_goal_event_after_thread_starts ();
    persistent_goal_prompt_validates_paste_before_queueing ();
    queued_goal_slash_command_preserves_large_paste ();
    queued_goal_slash_command_restores_large_paste_for_edit ();
    interrupt_disambiguates_same_sized_goal_pastes ();
    queued_goal_slash_command_preserves_current_draft_metadata ();
    restored_queued_goal_slash_command_emits_set_goal_event ();
    merged_history_record_preserves_raw_text_and_rebased_elements ();
    merged_history_record_remaps_override_image_placeholders ();
    interrupted_merged_message_history_encodes_mentions_once ();
    slash_rename_prefills_existing_thread_name ();
    slash_rename_requests_and_prefills_an_editable_title_suggestion ();
    slash_rename_preserves_manual_edits_when_suggestion_arrives ();
    slash_rename_without_existing_thread_name_starts_empty ();
    usage_error_slash_command_is_available_from_local_recall ();
    signed_out_usage_command_reports_chatgpt_login_requirement ();
    signed_out_usage_command_with_args_reports_chatgpt_login_requirement ();
    usage_command_with_invalid_view_reports_usage_snapshot ();
    usage_views_open_the_requested_summary_mode ();
    usage_command_tracks_account_changes_in_the_open_picker ();
    usage_command_follows_the_active_provider_with_a_chatgpt_login ();
    usage_command_on_a_chatgpt_gateway_opens_account_analytics_without_resets ();
    usage_command_on_a_gateway_without_login_suggests_status ();
    unrecognized_slash_command_is_not_added_to_local_recall ();
    unavailable_slash_command_is_available_from_local_recall ();
    no_op_stub_slash_command_is_available_from_local_recall ();
    slash_exit_aliases_request_exit ();
    slash_logout_requests_app_server_logout ();
    slash_copy_state_tracks_turn_complete_final_reply ();
    slash_copy_picker_uses_completed_commentary_during_active_turn ();
    slash_copy_state_tracks_plan_item_completion ();
    slash_copy_picker_preserves_completed_source_whitespace_and_hides_directives ();
    slash_copy_picker_defers_queued_input_until_selection_or_cancellation_settles ();
    slash_copy_picker_previews_whole_response_code_blocks_and_blockquotes ();
    status_copies_the_open_report_from_any_tab () ]
