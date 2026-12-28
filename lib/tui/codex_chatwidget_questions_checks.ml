(* ChatWidget questions checks: body transcription. Upstream:
   src/chatwidget/tests/questions_tests.rs at 52baeae (48 declarations),
   as ordered setup/act/check/snapshot step scenarios over the already-
   transcribed bodies: request-user-input questions, async question
   queueing, answering and turn-end handling.
   Inputs, keys, widths, snapshot names and asserted
   text/styles follow upstream.
   ococ overlap: mini/tui_input/tui_dialog shapes
   registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/chatwidget/tests/questions_tests.rs ---- *)

(* src/chatwidget/tests/questions_tests.rs:16 *)
let unavailable_send_keeps_answer_and_skip_remains_available () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.add_async_questions(\"message\", &questions());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.bottom_pane.handle_paste(\"discard\".into());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char(']'), \
       KeyModifiers::CONTROL));";
      Act "render_bottom_popup(&chat, /*width*/ 80);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char(']'), \
       KeyModifiers::CONTROL));";
      Check "assert_eq!(question_count(&chat), 0);";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Check "assert!(ops.try_recv().is_err());" ]

(* src/chatwidget/tests/questions_tests.rs:36 *)
let accepted_question_answer_uses_existing_delivery_and_keeps_main_draft () =
  scenario
    [ Act "for queued in [false, true] { ... }";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.bottom_pane .set_composer_text(\"main draft\".into(), \
       Vec::new(), Vec::new());";
      Act "chat.input_queue.suppress_queue_autosend = queued;";
      Act "chat.add_async_questions(\"message\", &questions());";
      Snapshot "insta::assert_snapshot!(\"queued_async_question_reply\", \
       preview);";
      Setup "let restored = \
       chat.pop_latest_queued_composer_state().unwrap();";
      Check "assert_eq!(restored.text, expected);";
      Check "assert!(op_rx.try_recv().is_err());" ]

(* src/chatwidget/tests/questions_tests.rs:81 *)
let async_question_answers_preserve_ambiguous_skill_selection_and_dismiss_remotely () =
  scenario
    [ Act "use codex_context_fragments::AnsweredQuestion;";
      Act "use codex_context_fragments::ContextualUserFragment;";
      Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let skill = SkillMetadata { name: \"route\".into(), \
       description: \"Choose a route\".into(), short_description: \
       None, interface: None, dependencies: Non...";
      Setup "let mut duplicate = skill.clone();";
      Setup "let (mut other, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "other.add_async_questions(\"message\", &questions());";
      Act "complete_user_message_for_inputs(&mut other, \"answer\", \
       items);";
      Check "assert_eq!(question_count(&other), 1);" ]

(* src/chatwidget/tests/questions_tests.rs:133 *)
let recalled_question_with_an_empty_title_cannot_queue_a_command () =
  scenario
    [ Act "use codex_context_fragments::AnsweredQuestion;";
      Act "use codex_context_fragments::ContextualUserFragment;";
      Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn\");";
      Setup "let reply = AnsweredQuestion::new(\"id\", \"\", \"/compact\") \
       .render() .expect_text();";
      Setup "let queued = \
       chat.input_queue.queued_user_messages.front().unwrap();";
      Check "assert_eq!(queued.text, \"> \\n\\n/compact\");";
      Check "assert_eq!(queued.action, QueuedInputAction::Plain);";
      Check "assert_no_submit_op(&mut ops);" ]

(* src/chatwidget/tests/questions_tests.rs:154 *)
let question_titles_never_attach_skills_on_send_completion_or_recall () =
  scenario
    [ Act "enum Path { Send, Complete, Recall, } for path in [Path::Send, \
       Path::Complete, Path::Recall] { let (mut chat, _rx, mut ops) = \
       make_chatwidget_manua..." ]

(* src/chatwidget/tests/questions_tests.rs:218 *)
let ordinary_follow_up_clears_unanswered_questions_after_accepted_input () =
  scenario
    [ Act "for queued in [false, true] { ... }";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.show_welcome_banner = false;";
      Act "chat.add_async_questions(\"old\", &questions());";
      Act "if queued { ... }";
      Act "chat.add_async_questions(\"old\", &questions());";
      Check "assert_eq!(question_count(&chat), 0);";
      Act "chat.add_async_questions(\"new\", &[question(\"New \
       question?\", /*options*/ None)]);";
      Check "assert_eq!(question_count(&chat), 1);" ]

(* src/chatwidget/tests/questions_tests.rs:260 *)
let local_shell_command_preserves_unanswered_questions () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.add_async_questions(\"old\", &questions());";
      Act "chat.bottom_pane .set_composer_text(\"!echo hi\".into(), \
       Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_eq!(question_count(&chat), 2);";
      Check "assert_matches!( op_rx.try_recv(), Ok(Op::RunUserShellCommand \
       { command }) if command == \"echo hi\" );" ]

(* src/chatwidget/tests/questions_tests.rs:276 *)
let queued_prompt_clears_questions_arriving_after_enqueue_when_it_starts () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "chat.add_async_questions(\"old\", &questions());";
      Act "chat.bottom_pane .set_composer_text(\"New prompt\".into(), \
       Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Check "assert_answer(op_rx.try_recv().unwrap(), \"New prompt\");";
      Check "assert_eq!(question_count(&chat), 0);";
      Act "chat.add_async_questions(\"late\", &questions());";
      Check "assert_eq!(question_count(&chat), 0);" ]

(* src/chatwidget/tests/questions_tests.rs:298 *)
let queued_question_answer_preserves_other_questions_on_delivery () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.input_queue.suppress_queue_autosend = true;";
      Act "chat.add_async_questions(\"old\", &questions()[..1]);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.bottom_pane.handle_paste(\"answer\".into());";
      Act "chat.input_queue.suppress_queue_autosend = false;";
      Check "assert!(chat.maybe_send_next_queued_input());";
      Check "assert_answer(op_rx.try_recv().unwrap(), \"> Which \
       way?\\n\\nanswer\");";
      Check "assert_eq!(question_count(&chat), 1);" ]

(* src/chatwidget/tests/questions_tests.rs:316 *)
let recovered_question_answers_preserve_other_questions () =
  scenario
    [ Act "for restore_thread in [false, true] { ... }";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "chat.add_async_questions(\"old\", &questions()[..1]);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.restore_thread_input_state( Some(state), \
       ThreadInputStateRestoreMode { preserve_in_flight_turn: false, \
       }, );";
      Check "assert!(chat.maybe_send_next_queued_input());";
      Check "assert_answer(op_rx.try_recv().unwrap(), \"> Which \
       way?\\n\\nanswer\");";
      Check "assert_eq!(question_count(&chat), 2);" ]

(* src/chatwidget/tests/questions_tests.rs:350 *)
let slash_and_mode_prompts_clear_unanswered_questions_after_delivery () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.add_async_questions(\"old\", &questions());";
      Act "chat.handle_composer_input_result( \
       InputResult::CommandWithArgs(SlashCommand::Plan, \"New \
       plan\".into(), Vec::new()), /*had_modal_or_popup*/ false, );";
      Check "assert_answer(op_rx.try_recv().unwrap(), \"New plan\");";
      Check "assert_eq!(question_count(&chat), 0);";
      Setup "let mode = \
       collaboration_modes::default_mask(chat.model_catalog.as_ref()).unwrap();";
      Act "chat.submit_user_message_with_mode(\"Implement\".to_string(), \
       mode);";
      Check "assert_answer(op_rx.try_recv().unwrap(), \"Implement\");";
      Check "assert_eq!(question_count(&chat), 0);" ]

(* src/chatwidget/tests/questions_tests.rs:370 *)
let accepted_review_clears_questions_but_rejected_review_preserves_them () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.add_async_questions(\"old\", &questions());";
      Act "chat.handle_composer_input_result( \
       InputResult::CommandWithArgs(SlashCommand::Review, \"check \
       this\".into(), Vec::new()), /*had_modal_or_popup*/ fals...";
      Check "assert_matches!( op_rx.try_recv(), Ok(Op::Review { target: \
       ReviewTarget::Custom { instructions } }) if instructions == \
       \"check this\" );";
      Check "assert_eq!(question_count(&chat), 0);";
      Act "chat.blocks_direct_input = true;";
      Act "chat.handle_composer_input_result( \
       InputResult::CommandWithArgs(SlashCommand::Review, \"try \
       again\".into(), Vec::new()), /*had_modal_or_popup*/ false...";
      Check "assert_eq!(question_count(&chat), 2);";
      Check "assert!(op_rx.try_recv().is_err());" ]

(* src/chatwidget/tests/questions_tests.rs:397 *)
let queued_model_slash_prompt_clears_questions_but_local_slash_command_does_not () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "chat.add_async_questions(\"old\", &questions());";
      Act "for text in [\"/model\", \"/goal clear\"] { ... }";
      Act "chat.handle_composer_input_result( InputResult::Queued { text: \
       text.into(), text_elements: Vec::new(), action: \
       QueuedInputAction::ParseSlash, pendi...";
      Check "assert!(op_rx.try_recv().is_err());";
      Act "chat.add_async_questions(\"new\", &questions());";
      Act "chat.handle_composer_input_result( InputResult::Queued { text: \
       \"/diff explain the change\".into(), text_elements: \
       Vec::new(), action: QueuedInputAct...";
      Check "assert_eq!(question_count(&chat), 0);" ]

(* src/chatwidget/tests/questions_tests.rs:440 *)
let rejected_synchronous_literal_prompt_keeps_questions () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.add_async_questions(\"old\", &questions());";
      Act "chat.set_model(\"\");";
      Act "chat.handle_composer_input_result( InputResult::Queued { text: \
       \"literal prompt\".into(), text_elements: Vec::new(), action: \
       QueuedInputAction::Liter...";
      Check "assert_eq!(question_count(&chat), 2);";
      Check "assert!(op_rx.try_recv().is_err());" ]

(* src/chatwidget/tests/questions_tests.rs:459 *)
let reconnect_preserves_buffered_question_answer_source () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.add_async_questions(\"old\", &questions());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.bottom_pane.handle_paste(\"answer\".into());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_eq!(question_count(&restored), 1);";
      Check "assert!(!restored.input_queue.recovered_queue);";
      Act "restored.handle_key_event(KeyCode::Enter.into());";
      Check "assert_answer(op_rx.try_recv().unwrap(), \"> Which \
       way?\\n\\nanswer\");" ]

(* src/chatwidget/tests/questions_tests.rs:506 *)
let blocked_follow_up_keeps_unanswered_questions () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.add_async_questions(\"old\", &questions());";
      Act "chat.set_model(\"\");";
      Act "chat.bottom_pane .set_composer_text(\"Blocked prompt\".into(), \
       Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_eq!(question_count(&chat), 2);";
      Check "assert!(op_rx.try_recv().is_err());" ]

(* src/chatwidget/tests/questions_tests.rs:520 *)
let disconnected_questions_remain_editable_without_sending () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.add_async_questions(\"message\", &questions());";
      Act "chat.pause_for_disconnect();";
      Act "chat.handle_restricted_key( KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT), RestrictedInputMode::Disconnected, );";
      Act "chat.bottom_pane.handle_paste(\"offline draft\".into());";
      Act "chat.handle_restricted_key( KeyEvent::from(KeyCode::Enter), \
       RestrictedInputMode::Disconnected, );";
      Check "assert_eq!(question_count(&chat), 2);";
      Check "assert!(op_rx.try_recv().is_err());";
      Act "chat.handle_restricted_key( KeyEvent::new(KeyCode::Char(']'), \
       KeyModifiers::CONTROL), RestrictedInputMode::Disconnected, );";
      Check "assert_eq!(question_count(&chat), 2);" ]

(* src/chatwidget/tests/questions_tests.rs:551 *)
let selected_answers_preserve_long_labels_and_reject_oversized_submissions () =
  scenario
    [ Act "for (length, snapshot) in [ (300, \"named_question\"), ( \
       codex_protocol::user_input::MAX_USER_INPUT_TEXT_CHARS, \
       \"oversized_question\", ), ] { ... }";
      Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let label = format!(\"{} but do not deploy\", \
       \"x\".repeat(length));";
      Act "chat.add_async_questions( \"message\", &[question(\"What \
       next?\", Some(vec![label.clone()]))], );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_eq!(question_count(&chat), saved);";
      Setup "let rendered = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "insta::assert_snapshot!(rendered.lines().find(|line| \
       line.contains(\"Answer too long\")).unwrap(), @\" Answer too \
       long; shorten it before sending\");" ]

(* src/chatwidget/tests/questions_tests.rs:588 *)
let question_inputs_support_vim_editing_and_search () =
  scenario
    [ Act "for (name, options) in [(\"single\", None), (\"other\", \
       Some(vec![\"Named\".to_string()]))] { ... }";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.show_welcome_banner = false;";
      Act "chat.bottom_pane.set_vim_enabled(/*enabled*/ true);";
      Act "chat.add_async_questions(\"message\", &[question(\"Which \
       way?\", options.clone())]);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_answer( op_rx.try_recv().unwrap(), \"> Which \
       way?\\n\\nalpha beta\\nalpha delta\", );";
      Snapshot "insta::assert_snapshot!( format!(\"question_vim_{name}\"), \
       format!(\"NORMAL\\n{normal}\\n\\nSEARCH\\n{search}\") );" ]

(* src/chatwidget/tests/questions_tests.rs:648 *)
let question_history_search_uses_updated_bindings () =
  scenario
    [ Act "for (binding, word) in [(\"f12\", \"earlier\"), (\"ctrl-x r\", \
       \"persistent\")] { ... }";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.bottom_pane .set_history_metadata(thread_id, /*log_id*/ \
       7, /*entry_count*/ 1);";
      Act "chat.bottom_pane.record_replayed_user_message_history( \
       crate::bottom_pane::HistoryEntry::with_pending_and_remote( \
       \"[Image #2]earlier answer\".into()...";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert!(op_rx.try_recv().is_err());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_answer( op_rx.try_recv().unwrap(), &format!(\"> Which \
       way?\\n\\n{word} answer\"), );" ]

(* src/chatwidget/tests/questions_tests.rs:714 *)
let question_editor_keeps_working_status_and_queued_messages_visible () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.bottom_pane .set_composer_text(\"main draft\".into(), \
       Vec::new(), Vec::new());";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"queued \
       follow-up\".to_string()).into());";
      Act "chat.refresh_pending_input_preview();";
      Act "chat.bottom_pane.set_status_line_enabled(/*enabled*/ false);";
      Setup "let completed = render_bottom_popup(&chat, /*width*/ 80);";
      Setup "let completed = completed.split(\"\\n\\n›\").next().unwrap();";
      Snapshot "insta::assert_snapshot!( \"questions_with_status_and_queue\", \
       format!(\"OPEN\\n{open}\\n\\nONLY QUESTIONS\\n{completed}\") \
       );" ]

(* src/chatwidget/tests/questions_tests.rs:747 *)
let async_questions_reject_blank_answers_but_allow_explicit_skip () =
  scenario
    [ Act "for options in [None, Some(vec![\"Named\".to_string()])] { ... \
       }";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.add_async_questions(\"message\", &[question(\"Which \
       way?\", options.clone())]);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "if options.is_some() { ... }";
      Check "assert!(op_rx.try_recv().is_err());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('5'), \
       KeyModifiers::CONTROL));";
      Check "assert_eq!(question_count(&chat), 0);";
      Check "assert!(op_rx.try_recv().is_err());" ]

(* src/chatwidget/tests/questions_tests.rs:770 *)
let open_questions () =
  scenario
    [ Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_agent_message_item_completed( AgentMessageItem { \
       file_environment: None, moderation: None, id: \
       \"review\".into(), content: Vec::new(), phase:...";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "render_bottom_popup(chat, /*width*/ 80);" ]

(* src/chatwidget/tests/questions_tests.rs:799 *)
let expanded_question_yields_mouse_to_terminal_for_links () =
  scenario
    [ Act "use crate::tui::MouseCapture::Disabled;";
      Act "use crate::tui::MouseCapture::Inherit;";
      Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let url = \
       \"https://example.com/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/r2/overview\";";
      Act "chat.add_async_questions(\"message\", &[question(url, \
       /*options*/ None)]);";
      Check "assert_eq!(chat.mouse_capture(/*owned_screen*/ true), \
       Inherit);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.open_warnings(&[]);";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       100).contains(url));";
      Check "assert_eq!(chat.mouse_capture(/*owned_screen*/ true), \
       Disabled);" ]

(* src/chatwidget/tests/questions_tests.rs:820 *)
let question_queue_key_does_not_steer_the_running_turn () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "open_questions(&mut chat, /*options*/ None);";
      Act "chat.on_task_started();";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.bottom_pane.handle_paste(\"kept\".into());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::ALT));";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert_eq!( crate::async_question_reply::display_text( \
       &chat.input_queue.queued_user_messages.front().unwrap().text ) \
       .unwrap(), \"> First?\\n\\nlater...";
      Check "assert_eq!(question_count(&chat), 0);";
      Check "assert!(ops.try_recv().is_err());" ]

(* src/chatwidget/tests/questions_tests.rs:848 *)
let reconfirming_or_skipping_a_queued_page_clears_its_queue_intent () =
  scenario
    [ Act "for skip in [false, true] { ... }";
      Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "open_questions(&mut chat, /*options*/ None);";
      Act "chat.on_task_started();";
      Act "chat.bottom_pane.handle_paste(\"first\".into());";
      Act "chat.handle_key_event(KeyCode::Tab.into());";
      Act "render_bottom_popup(&chat, /*width*/ 80);";
      Act "chat.handle_key_event(KeyCode::Char('1').into());";
      Setup "let expected = if skip { \"> Second?\\n\\nNext\" } else { \"> \
       First?\\n\\nfirst\\n\\n> Second?\\n\\nNext\" };";
      Check "assert_answer(ops.try_recv().unwrap(), expected);" ]

(* src/chatwidget/tests/questions_tests.rs:873 *)
let question_choices_deliver_digits_and_leading_letters () =
  scenario
    [ Act "for (key, text, expected) in [ ('2', \"\", \"First\"), ('j', \
       \"ust text\", \"just text\"), ('k', \"eep it\", \"keep it\"), \
       ] { ... }";
      Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "open_questions(&mut chat, Some(vec![\"First\".into(), \
       \"Second\".into()]));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Char(key)));";
      Act "if !text.is_empty() { ... }";
      Act "chat.bottom_pane.handle_paste(text.into());";
      Act "chat.bottom_pane.handle_paste(\"discard this\".into());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char(']'), \
       KeyModifiers::CONTROL));";
      Check "assert_answer(ops.try_recv().unwrap(), &format!(\"> \
       First?\\n\\n{expected}\"));";
      Check "assert_eq!(question_count(&chat), 0);" ]

(* src/chatwidget/tests/questions_tests.rs:905 *)
let rapid_choices_steer_once_and_recall_only_unconfirmed_answers () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "chat.bottom_pane.handle_paste(\"main draft\".into());";
      Act "open_questions(&mut chat, Some(vec![\"One\".into(), \
       \"Two\".into()]));";
      Act "chat.handle_key_event(KeyCode::Char('2').into());";
      Check "assert!(ops.try_recv().is_err());";
      Check "assert!(chat.enqueue_rejected_steer_by_id(Some(&client_user_message_id)));";
      Check "assert_eq!( \
       chat.pop_latest_queued_composer_state().unwrap().text, \"> \
       First?\\n\\nTwo\" );";
      Check "assert!(ops.try_recv().is_err());";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"main draft\");" ]

(* src/chatwidget/tests/questions_tests.rs:936 *)
let question_key_repeats_do_not_consume_another_question () =
  scenario
    [ Act "for key in [KeyCode::Enter, KeyCode::Char('1')] { ... }";
      Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "open_questions(&mut chat, Some(vec![\"First\".into()]));";
      Act "chat.handle_key_event(KeyEvent::from(key));";
      Check "assert!(ops.try_recv().is_err());";
      Act "// A second press before the next page paints cannot authorize \
       its unseen choice. chat.handle_key_event(KeyEvent::from(key));";
      Check "assert!(ops.try_recv().is_err());";
      Check "assert_eq!(question_count(&chat), 2);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_answer( ops.try_recv().unwrap(), \"> \
       First?\\n\\nFirst\\n\\n> Second?\\n\\nNext\", );" ]

(* src/chatwidget/tests/questions_tests.rs:960 *)
let question_queue_pop_becomes_an_ordinary_composer_draft_and_clears_questions_on_send () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "for text in [\"older\", \"newer\"] { ... }";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(text).into());";
      Act "open_questions(&mut chat, /*options*/ None);";
      Setup "let forward = KeyEvent::new(KeyCode::Up, KeyModifiers::ALT);";
      Act "chat.handle_key_event(forward);";
      Act "chat.handle_key_event(forward);";
      Check "assert_eq!(question_count(&chat), 0);";
      Check "assert!(!chat.bottom_pane.questions.as_ref().unwrap().expanded);";
      Check "assert!( !chat .bottom_pane .questions .as_ref() .unwrap() \
       .has_queued_messages );" ]

(* src/chatwidget/tests/questions_tests.rs:999 *)
let question_drafts_survive_navigation_and_snapshot_replay () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane .set_composer_text(\"main draft\".into(), \
       Vec::new(), Vec::new());";
      Act "open_questions(&mut chat, /*options*/ None);";
      Act "chat.bottom_pane.handle_paste(\"first draft\".into());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Char('2')));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::ALT));";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"first draft\"));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::ALT));";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"main draft\");" ]

(* src/chatwidget/tests/questions_tests.rs:1053 *)
let single_question_spacing_with_working_status () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.add_async_questions(\"single\", &[question(\"Only \
       question?\", /*options*/ None)]);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.bottom_pane.handle_paste(\"A typed answer\".into());";
      Setup "let rendered = \
       normalize_working_snapshot(render_bottom_popup(&chat, \
       /*width*/ 80));";
      Check "assert!(rows[question - 1].is_empty());";
      Check "assert_eq!(rows[question + 2].trim(), \"A typed answer\");";
      Check "assert!(rows[question + 3].is_empty());";
      Snapshot "insta::assert_snapshot!(\"single_question_working_spacing\", \
       rendered);" ]

(* src/chatwidget/tests/questions_tests.rs:1072 *)
let submitted_turn () =
  scenario
    [ Setup "let Op::UserTurn { client_user_message_id, items, .. } = op \
       else { panic!(\"user turn\") };";
      Act "(client_user_message_id, items)" ]

(* src/chatwidget/tests/questions_tests.rs:1084 *)
let assert_answer () =
  scenario
    [ Setup "let Op::UserTurn { items, .. } = op else { panic!(\"user \
       turn\") };";
      Setup "let mut items = items;";
      Act "if let [UserInput::Text { ... }";
      Act "text, ..";
      Check "assert_eq!( items, vec![UserInput::Text { text: \
       expected.into(), text_elements: Vec::new() }] );" ]

(* src/chatwidget/tests/questions_tests.rs:1109 *)
let questions_and_queued_messages_share_the_resolved_shortcut () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"queued\".to_string()).into());";
      Act "chat.refresh_pending_input_preview();";
      Setup "let forward_hint = \
       key_hint::shift(KeyCode::Left).display_label();";
      Setup "let backward_hint = \
       key_hint::shift(KeyCode::Right).display_label();";
      Check "assert!( render_bottom_popup(&chat, /*width*/ 100) \
       .contains(&format!(\"{forward_hint} edit last queued \
       message\")) );";
      Check "assert!(rendered.contains(&format!(\"{} main prompt\", \
       hint(KeyCode::Down))));";
      Check "assert!(rendered.contains(&format!(\"{} next question\", \
       hint(KeyCode::Up))));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Right, \
       KeyModifiers::SHIFT));";
      Check "assert!( render_bottom_popup(&chat, /*width*/ 100) \
       .contains(&format!(\"{} to answer\", hint(KeyCode::Up))) );" ]

(* src/chatwidget/tests/questions_tests.rs:1205 *)
let desktop_async_answer_dismisses_only_its_question_and_preserves_the_other_draft () =
  scenario
    [ Act "for replay_kind in [None, Some(ReplayKind::ThreadSnapshot)] { \
       ... }";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let questions = vec![ question(\"Same title?\", /*options*/ \
       None), question(\"Same title?\", /*options*/ None), ];";
      Act "chat.add_async_questions(\"questions\", &questions);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.bottom_pane .questions .as_mut() .unwrap() \
       .navigate(/*forward*/ true);";
      Act "// Removing the first question must not renumber the surviving \
       question's identity. let queued = \
       &chat.input_queue.queued_user_messages.front().unw...";
      Setup "let replies = \
       crate::async_question_reply::parse(queued).unwrap();";
      Check "assert_eq!( replies[0].question_item_id, \
       r#\"[\"request_user_input_async\",\"questions\",1]\"# );";
      Check "assert_eq!( \
       crate::async_question_reply::display_text(queued).unwrap(), \
       \"> Same title?\\n\\nMy draft for the second question\" );" ]

(* src/chatwidget/tests/questions_tests.rs:1288 *)
let async_question_markdown_matches_loaded_history () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let title = \"Keep `--verbose` for **failed** runs?\";";
      Setup "let item = AppServerThreadItemPayload::AgentMessage { \
       file_environment: None, moderation: None, id: \"ask\".into(), \
       text: format!(\"{title}\\n- Only fo...";
      Act "drain_insert_history(&mut rx);";
      Snapshot "crate::terminal_palette::with_test_default_colors( \
       crate::terminal_probe::DefaultColors { fg: (220, 220, 220), \
       bg: (20, 20, 20), }, || { chat.handl..." ]

(* src/chatwidget/tests/questions_tests.rs:1331 *)
let distinct_async_question_replies_with_identical_text_both_render () =
  scenario
    [ Act "use codex_context_fragments::AnsweredQuestion;";
      Act "use codex_context_fragments::ContextualUserFragment;";
      Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "drain_insert_history(&mut rx);";
      Act "for id in [\"first\", \"first\", \"second\"] { ... }";
      Setup "let items = [UserInput::Text { text: AnsweredQuestion::new(id, \
       \"Continue?\", \"Yes\") .render() .expect_text(), \
       text_elements: Vec::new(), }];";
      Act "chat.on_committed_user_message( &items, /*client_id*/ None, \
       /*from_replay*/ false, \"turn\", );";
      Setup "let history = drain_insert_history(&mut rx);";
      Check "assert_eq!(history.len(), 2);" ]

(* src/chatwidget/tests/questions_tests.rs:1353 *)
let interrupt_retry_of_a_settled_answer_leaves_follow_ups_queued () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "open_questions(&mut chat, /*options*/ None);";
      Act "chat.bottom_pane.handle_paste(\"local\".into());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "render_bottom_popup(&chat, /*width*/ 80);";
      Act "chat.on_interrupted_turn(TurnAbortReason::Interrupted);";
      Check "assert!(ops.try_recv().is_err());";
      Check "assert_eq!(chat.queued_user_message_texts(), [\"follow-up\"]);";
      Check "assert!(chat.input_queue.rejected_steers_queue.is_empty());" ]

(* src/chatwidget/tests/questions_tests.rs:1384 *)
let retried_question_answers_keep_separate_envelopes_and_order () =
  scenario
    [ Act "for interrupt in [false, true] { ... }";
      Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "chat.submit_user_message(UserMessage::from(\"before\"));";
      Act "chat.add_async_questions(\"message\", &questions());";
      Act "retried.push(text.clone());";
      Act "while let Some((message, _)) = \
       chat.pop_next_queued_user_message() { ... }";
      Act "retried.push(message.text.clone());";
      Check "assert_eq!(retried, original);" ]

(* src/chatwidget/tests/questions_tests.rs:1433 *)
let blocked_questions_never_recall_over_a_draft () =
  scenario
    [ Act "use crate::terminal_program_status::ProgramStatus;";
      Act "use crate::terminal_program_status::ProgramStatusKind;";
      Setup "let answer = KeyEvent::new(KeyCode::Left, \
       KeyModifiers::SHIFT);";
      Setup "let blocked = \
       ProgramStatus::Blocked(ProgramStatusKind::Question);";
      Act "for block in [ ChatWidget::set_parent_owned_thread as fn(&mut \
       ChatWidget), |chat| \
       chat.show_read_only_thread(ReadOnlyThread::Archived), |chat| \
       chat...";
      Act "chat.bottom_pane .set_composer_input_enabled(/*enabled*/ \
       false, /*placeholder*/ None)" ]

(* src/chatwidget/tests/questions_tests.rs:1478 *)
let archived_view_collapses_questions_and_retains_answers () =
  scenario
    [ Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.add_async_questions(\"message\", &questions());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.bottom_pane.handle_paste(\"kept answer\".into());";
      Check "assert!(!chat.no_modal_or_popup_active());";
      Act "chat.show_read_only_thread(ReadOnlyThread::Archived);";
      Act "questions.set_expanded(/*expanded*/ true);";
      Act "chat.read_only_thread = None;";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       100).contains(\"kept answer\"));";
      Check "assert_no_submit_op(&mut ops);" ]

(* src/chatwidget/tests/questions_tests.rs:1495 *)
let question_receipt_cannot_turn_visible_next_into_send () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Setup "let mut pages = questions();";
      Act "pages.push(question(\"Third?\", /*options*/ None));";
      Act "chat.add_async_questions(\"m\", &pages);";
      Setup "let view = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!( view.contains(\"second\") && view.contains(\"skip and \
       send\"), \"{view}\" );";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert_answer( next_submit_op(&mut ops), \"> Which \
       way?\\n\\nunfinished\\n\\n> Any details?\\n\\nsecond\", );" ]

(* src/chatwidget/tests/questions_tests.rs:1525 *)
let question_last_skip_obeys_send_lock_and_shows_queue_intent () =
  scenario
    [ Act "for queue in [false, true] { ... }";
      Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "chat.add_async_questions(\"m\", &questions());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Check "assert!(panel.contains(\"Nightly\") && panel.contains(hint), \
       \"{panel}\");";
      Act "chat.handle_key_event(skip);";
      Act "if queue { ... }";
      Check "assert_eq!( \
       chat.pop_latest_queued_composer_state().unwrap().text, \"> \
       Which way?\\n\\nLinux\" );" ]

(* src/chatwidget/tests/questions_tests.rs:1566 *)
let late_question_receipt_releases_one_follow_up () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.add_async_questions(\"message\", &questions()[..1]);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.handle_paste(\"North\".into());";
      Check "assert_no_submit_op(&mut ops);";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
       chat.thread_id.unwrap().to_string(), \"turn-1\".in...";
      Check "assert_answer(next_submit_op(&mut ops), \"ordinary \
       follow-up\");";
      Check "assert_no_submit_op(&mut ops);" ]

(* src/chatwidget/tests/questions_tests.rs:1602 *)
let interrupted_question_restores_only_unanswered_pages () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.add_async_questions(\"message\", &questions());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "for answer in [\"North\", \"Two\"] { ... }";
      Act "complete_user_message( &mut chat, \"remote\", \
       &crate::async_question_reply::render(&answers[1..]), );";
      Act "chat.on_interrupted_server_turn(TurnAbortReason::Interrupted, \
       \"turn-1\");";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"> Which \
       way?\\n\\nNorth\");";
      Check "assert_no_submit_op(&mut ops);" ]

(* src/chatwidget/tests/questions_tests.rs:1626 *)
let question_next_waits_for_a_new_frame_even_when_the_footer_is_clipped () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.add_async_questions(\"m\", &questions());";
      Setup "let next = KeyEvent::new(KeyCode::Up, KeyModifiers::ALT);";
      Act "chat.handle_key_event(next);";
      Act "chat.handle_paste(\"North\".into());";
      Setup "let panel = render_bottom_popup_at_size(&chat, /*width*/ 80, \
       /*height*/ 4);";
      Check "assert!( panel.contains(\"Second draft\") && \
       !panel.contains(\"enter send\"), \"{panel}\" );";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert_answer( next_submit_op(&mut ops), \"> Which \
       way?\\n\\nNorth\\n\\n> Any details?\\n\\nSecond draft\", );" ]

(* src/chatwidget/tests/questions_tests.rs:1656 *)
let question_footer_tracks_streaming_plan_delivery () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan).unwrap();";
      Act "chat.set_collaboration_mask(plan);";
      Act "chat.on_task_started();";
      Check "assert!(!chat.should_queue_question_answer());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char(']'), \
       KeyModifiers::CONTROL));";
      Check "assert_no_submit_op(&mut ops);";
      Check "assert_eq!( \
       chat.pop_latest_queued_composer_state().unwrap().text, \"> \
       Which way?\\n\\nNorth\" );" ]

let all_scenarios =
  [ unavailable_send_keeps_answer_and_skip_remains_available ();
    accepted_question_answer_uses_existing_delivery_and_keeps_main_draft ();
    async_question_answers_preserve_ambiguous_skill_selection_and_dismiss_remotely ();
    recalled_question_with_an_empty_title_cannot_queue_a_command ();
    question_titles_never_attach_skills_on_send_completion_or_recall ();
    ordinary_follow_up_clears_unanswered_questions_after_accepted_input ();
    local_shell_command_preserves_unanswered_questions ();
    queued_prompt_clears_questions_arriving_after_enqueue_when_it_starts ();
    queued_question_answer_preserves_other_questions_on_delivery ();
    recovered_question_answers_preserve_other_questions ();
    slash_and_mode_prompts_clear_unanswered_questions_after_delivery ();
    accepted_review_clears_questions_but_rejected_review_preserves_them ();
    queued_model_slash_prompt_clears_questions_but_local_slash_command_does_not ();
    rejected_synchronous_literal_prompt_keeps_questions ();
    reconnect_preserves_buffered_question_answer_source ();
    blocked_follow_up_keeps_unanswered_questions ();
    disconnected_questions_remain_editable_without_sending ();
    selected_answers_preserve_long_labels_and_reject_oversized_submissions ();
    question_inputs_support_vim_editing_and_search ();
    question_history_search_uses_updated_bindings ();
    question_editor_keeps_working_status_and_queued_messages_visible ();
    async_questions_reject_blank_answers_but_allow_explicit_skip ();
    open_questions ();
    expanded_question_yields_mouse_to_terminal_for_links ();
    question_queue_key_does_not_steer_the_running_turn ();
    reconfirming_or_skipping_a_queued_page_clears_its_queue_intent ();
    question_choices_deliver_digits_and_leading_letters ();
    rapid_choices_steer_once_and_recall_only_unconfirmed_answers ();
    question_key_repeats_do_not_consume_another_question ();
    question_queue_pop_becomes_an_ordinary_composer_draft_and_clears_questions_on_send ();
    question_drafts_survive_navigation_and_snapshot_replay ();
    single_question_spacing_with_working_status ();
    submitted_turn ();
    assert_answer ();
    questions_and_queued_messages_share_the_resolved_shortcut ();
    desktop_async_answer_dismisses_only_its_question_and_preserves_the_other_draft ();
    async_question_markdown_matches_loaded_history ();
    distinct_async_question_replies_with_identical_text_both_render ();
    interrupt_retry_of_a_settled_answer_leaves_follow_ups_queued ();
    retried_question_answers_keep_separate_envelopes_and_order ();
    blocked_questions_never_recall_over_a_draft ();
    archived_view_collapses_questions_and_retains_answers ();
    question_receipt_cannot_turn_visible_next_into_send ();
    question_last_skip_obeys_send_lock_and_shows_queue_intent ();
    late_question_receipt_releases_one_follow_up ();
    interrupted_question_restores_only_unanswered_pages ();
    question_next_waits_for_a_new_frame_even_when_the_footer_is_clipped ();
    question_footer_tracks_streaming_plan_delivery () ]
