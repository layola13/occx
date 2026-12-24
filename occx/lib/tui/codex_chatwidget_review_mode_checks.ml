(* ChatWidget review-mode checks: body transcription. Upstream:
   src/chatwidget/tests/review_mode.rs at 52baeae (45 declarations), as
   ordered setup/act/check/snapshot step scenarios over the already-
   transcribed bodies: code review entry, review target selection,
   review output rendering and exit.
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

(* ---- src/chatwidget/tests/review_mode.rs ---- *)

(* src/chatwidget/tests/review_mode.rs:8 *)
let interrupted_turn_restores_queued_messages_with_images_and_elements () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let first_placeholder = \"[Image #1]\";";
      Setup "let first_text = format!(\"{first_placeholder} first\");";
      Setup "let first_elements = vec![TextElement::new( \
       (0..first_placeholder.len()).into(), \
       Some(first_placeholder.to_string()), )];";
      Setup "let first_images = [PathBuf::from(\"/tmp/first.png\")];";
      Setup "let second_placeholder = \"[Image #1]\";";
      Setup "let third_start = second_start + second.len() + 1;";
      Setup "let expected_elements = vec![ TextElement::new( \
       (first_start..first_start + \"[Image #1]\".len()).into(), \
       Some(\"[Image #1]\".to_string()), ), TextElem...";
      Check "assert_eq!(chat.bottom_pane.composer_text_elements(), \
       expected_elements);";
      Check "assert_eq!( chat.bottom_pane.composer_local_image_paths(), \
       vec![ first_images[0].clone(), second_images[0].clone(), \
       existing_images[0].clone(), ] );" ]

(* src/chatwidget/tests/review_mode.rs:106 *)
let entered_review_mode_uses_request_hint () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_entered_review_mode(&mut chat, \"feature branch\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let banner = \
       lines_to_single_string(cells.last().expect(\"review \
       banner\"));";
      Check "assert_eq!(banner, \">> Code review started: feature branch \
       <<\\n\");";
      Check "assert!(chat.review.is_review_mode);" ]

(* src/chatwidget/tests/review_mode.rs:119 *)
let entered_review_mode_defaults_to_current_changes_banner () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_entered_review_mode(&mut chat, \"current changes\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let banner = \
       lines_to_single_string(cells.last().expect(\"review \
       banner\"));";
      Check "assert_eq!(banner, \">> Code review started: current changes \
       <<\\n\");";
      Check "assert!(chat.review.is_review_mode);" ]

(* src/chatwidget/tests/review_mode.rs:131 *)
let live_review_prompt_item_is_not_rendered () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_entered_review_mode(&mut chat, \"changes against \
       'main'\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1);";
      Check "assert!(lines_to_single_string(&cells[0]).contains(\"Code \
       review started\"));";
      Act "complete_user_message( &mut chat, \"review-prompt\", \"Review \
       the code changes against the base branch 'main'.\", );";
      Check "assert!(drain_insert_history(&mut rx).is_empty());" ]

(* src/chatwidget/tests/review_mode.rs:149 *)
let live_app_server_review_prompt_item_is_not_rendered () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let review_mode_item = \
       AppServerThreadItemPayload::EnteredReviewMode { id: \
       \"review-start\".to_string(), review: \"changes against \
       'main'\".to_string()...";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemStarted(ItemStartedNotification::new( \
       \"thread-1\".to_string(), \"turn-1\".to_string(), review...";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1);";
      Check "assert!(lines_to_single_string(&cells[0]).contains(\"Code \
       review started\"));";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
       \"thread-1\".to_string(), \"turn-1\".to_string(), re...";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
       \"thread-1\".to_string(), \"turn-1\".to_string(), Ap...";
      Check "assert!(drain_insert_history(&mut rx).is_empty());" ]

(* src/chatwidget/tests/review_mode.rs:203 *)
let steer_rejection_queues_review_follow_up_before_existing_queued_messages () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "handle_entered_review_mode(&mut chat, \"feature branch\");";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"queued later\").into());";
      Act "handle_turn_completed(&mut chat, \"turn-1\", /*duration_ms*/ \
       None);";
      Act "match next_submit_op(&mut op_rx) { Op::UserTurn { items, .. } \
       => assert_eq!( items, vec![UserInput::Text { text: \"review \
       follow-up one\\nreview foll...";
      Act "handle_turn_completed(&mut chat, \"turn-1\", /*duration_ms*/ \
       None);";
      Act "match next_submit_op(&mut op_rx) { Op::UserTurn { items, .. } \
       => assert_eq!( items, vec![UserInput::Text { text: \"queued \
       later\".to_string(), text_e..." ]

(* src/chatwidget/tests/review_mode.rs:293 *)
let esc_with_review_queued_steers_shows_warning_and_does_not_interrupt () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "handle_entered_review_mode(&mut chat, \"feature branch\");";
      Setup "let _ = drain_insert_history_transcript(&mut rx);";
      Act "chat.input_queue .pending_steers \
       .push_back(pending_steer(\"review follow-up\"));";
      Check "assert_no_submit_op(&mut op_rx);";
      Setup "let cells = drain_insert_history_transcript(&mut rx);";
      Setup "let last = lines_to_single_string(cells.last().expect(\"review \
       warning\"));";
      Snapshot "assert_chatwidget_snapshot!(\"review_submission_warning_snapshot\", \
       last);" ]

(* src/chatwidget/tests/review_mode.rs:316 *)
let live_agent_message_renders_during_review_mode () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_entered_review_mode(&mut chat, \"current changes\");";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "complete_assistant_message( &mut chat, \"review-message\", \
       \"Review progress update\", /*phase*/ None, );";
      Setup "let inserted = drain_insert_history(&mut rx);";
      Check "assert_eq!(inserted.len(), 1);";
      Check "assert!(lines_to_single_string(&inserted[0]).contains(\"Review \
       progress update\"));" ]

(* src/chatwidget/tests/review_mode.rs:336 *)
let review_restores_context_window_indicator () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let context_window = 13_000;";
      Setup "let pre_review_tokens = 12_700;";
      Act "// ~30% remaining after subtracting baseline. let \
       review_tokens = 12_030;";
      Act "// ~97% remaining after subtracting baseline. \
       handle_token_count( &mut chat, \
       Some(make_token_info(pre_review_tokens, context_window)), );";
      Check "assert_eq!(chat.bottom_pane.context_window_percent(), \
       Some(30));";
      Act "handle_exited_review_mode(&mut chat);";
      Setup "let _ = drain_insert_history(&mut rx);";
      Check "assert_eq!(chat.bottom_pane.context_window_percent(), \
       Some(30));";
      Check "assert!(!chat.review.is_review_mode);" ]

(* src/chatwidget/tests/review_mode.rs:365 *)
let failed_turn_completion_preserves_queued_review_start () =
  scenario
    [ Act "const ERROR: &str = \"Selected model is at capacity. Please \
       try a different model.\";";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Check "assert!(chat.queue_user_message_with_options( \
       UserMessage::from(\"/review check regressions\"), \
       QueuedInputAction::ParseSlash, Vec::new(), ));";
      Act "handle_error(&mut chat, ERROR, \
       Some(CodexErrorInfo::ServerOverloaded));";
      Check "assert!(chat.input_queue.user_turn_pending_start);";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Act "chat.handle_server_notification( \
       ServerNotification::TurnCompleted(TurnCompletedNotification { \
       thread_id: chat.thread_id.map(|id| id.to_string()).u...";
      Check "assert!(chat.bottom_pane.is_task_running());" ]

(* src/chatwidget/tests/review_mode.rs:403 *)
let restore_thread_input_state_restores_pending_steers_without_downgrading_them () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let expected_compare_key = PendingSteerCompareKey { message: \
       \"hidden IDE context\\npending steer\".to_string(), \
       image_count: 0, };";
      Setup "let expected_pending = PendingSteer { client_id: \
       \"saved-submission\".to_string(), compare_key: \
       expected_compare_key, ..pending_steer(\"pending steer\"...";
      Setup "let mut rejected_steers_queue = VecDeque::new();";
      Act "rejected_steers_queue.push_back(UserMessage::from(\"already \
       rejected\"));";
      Setup "let mut queued_user_messages = VecDeque::new();";
      Act "queued_user_messages.push_back(UserMessage::from(\"queued \
       draft\").into());";
      Act "chat.restore_thread_input_state( Some(ThreadInputState { \
       provider_error: None, pending_thread_settings: None, \
       questions: None, initial_user_message...";
      Check "assert_eq!( chat.queued_user_message_texts(), vec![\"already \
       rejected\", \"queued draft\"] );";
      Check "assert_eq!( chat.input_queue.pending_steers, \
       VecDeque::from([expected_pending]) );" ]

(* src/chatwidget/tests/review_mode.rs:466 *)
let identical_steer_receipts_only_acknowledge_the_matching_submission () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let pending = pending_steer(\"continue\");";
      Act "chat.input_queue.pending_steers.push_back(pending.clone());";
      Act "for (client_id, expected) in [ (\"older-submission\", \
       VecDeque::from([pending.clone()])), \
       (pending.client_id.as_str(), VecDeque::new()), ] { ... }";
      Act "chat.handle_thread_item( \
       AppServerThreadItemPayload::UserMessage { id: \
       client_id.to_string(), client_id: Some(client_id.to_string()), \
       content: vec!...";
      Check "assert_eq!(chat.input_queue.pending_steers, expected);" ]

(* src/chatwidget/tests/review_mode.rs:492 *)
let steer_enter_queues_while_plan_stream_is_active () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.on_task_started();";
      Check "assert_eq!( \
       chat.input_queue.queued_user_messages.front().unwrap().text, \
       \"queued submission\" );";
      Check "assert!(chat.input_queue.pending_steers.is_empty());";
      Check "assert_no_submit_op(&mut op_rx);";
      Check "assert!(drain_insert_history(&mut rx).is_empty());" ]

(* src/chatwidget/tests/review_mode.rs:519 *)
let steer_enter_uses_pending_steers_while_turn_is_running_without_streaming () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "chat.bottom_pane .set_composer_text(\"queued while \
       running\".to_string(), Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Check "assert!(chat.input_queue.pending_steers.is_empty());";
      Setup "let inserted = drain_insert_history(&mut rx);";
      Check "assert_eq!(inserted.len(), 1);";
      Check "assert!(lines_to_single_string(&inserted[0]).contains(\"queued \
       while running\"));" ]

(* src/chatwidget/tests/review_mode.rs:554 *)
let steer_enter_uses_pending_steers_while_final_answer_stream_is_active () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "// Keep the assistant stream open (no commit tick/finalize) to \
       model the repro window: // user presses Enter while the final \
       answer is still stream...";
      Act "chat.bottom_pane.set_composer_text( \"queued while \
       streaming\".to_string(), Vec::new(), Vec::new(), );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert!(chat.input_queue.pending_steers.is_empty());";
      Setup "let inserted = drain_insert_history(&mut rx);";
      Check "assert_eq!(inserted.len(), 1);";
      Check "assert!(lines_to_single_string(&inserted[0]).contains(\"queued \
       while streaming\"));" ]

(* src/chatwidget/tests/review_mode.rs:595 *)
let failed_pending_steer_submit_does_not_add_pending_preview () =
  scenario
    [ Setup "let (mut chat, mut rx, op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "drop(op_rx);";
      Act "chat.bottom_pane.set_composer_text( \"queued while \
       streaming\".to_string(), Vec::new(), Vec::new(), );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert!(chat.input_queue.pending_steers.is_empty());";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Check "assert!(drain_insert_history(&mut rx).is_empty());" ]

(* src/chatwidget/tests/review_mode.rs:614 *)
let item_completed_only_pops_front_pending_steer () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.input_queue .pending_steers \
       .push_back(pending_steer(\"first\"));";
      Act "chat.input_queue .pending_steers \
       .push_back(pending_steer(\"second\"));";
      Act "chat.refresh_pending_input_preview();";
      Act "complete_user_message(&mut chat, \"user-other\", \"other\");";
      Check "assert_eq!(chat.input_queue.pending_steers.len(), 2);";
      Check "assert_eq!( chat.input_queue .pending_steers .front() \
       .unwrap() .user_message .text, \"second\" );";
      Setup "let inserted = drain_insert_history(&mut rx);";
      Check "assert_eq!(inserted.len(), 1);";
      Check "assert!(lines_to_single_string(&inserted[0]).contains(\"first\"));" ]

(* src/chatwidget/tests/review_mode.rs:658 *)
let item_completed_pops_pending_steer_with_local_image_and_text_elements () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Setup "let temp = tempdir().expect(\"tempdir\");";
      Setup "let image_path = temp.path().join(\"pending-steer.png\");";
      Act "const TINY_PNG_BYTES: &[u8] = &[ 137, 80, 78, 71, 13, 10, 26, \
       10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, 0, 0, 0, 1, 8, 6, \
       0, 0, 0, 31, 21, 196, ...";
      Check "assert_eq!( stored_elements, \
       vec![TextElement::new((0..4).into(), \
       Some(\"note\".to_string()))] );";
      Check "assert_eq!(stored_images.len(), 1);";
      Check "assert!(stored_images[0].ends_with(\"pending-steer.png\"));";
      Check "assert!(stored_remote_image_urls.is_empty());" ]

(* src/chatwidget/tests/review_mode.rs:665 *)
let tiny_png_bytes = [ 137; 80; 78; 71; 13; 10; 26; 10; 0; 0; 0; 13; 73; 72; 68; 82; 0; 0; 0; 1; 0; 0; 0; 1; 8; 6; 0; 0; 0; 31; 21; 196; 137; 0; 0; 0; 11; 73; 68; 65; 84; 120; 156; 99; 96; 0; 2; 0; 0; 5; 0; 1; 122; 94; 171; 63; 0; 0; 0; 0; 73; 69; 78; 68; 174; 66; 96; 130 ]

(* src/chatwidget/tests/review_mode.rs:744 *)
let steer_enter_during_final_stream_preserves_follow_up_prompts_in_order () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "// Simulate \"dead mode\" repro timing by keeping a \
       final-answer stream active while the // user submits multiple \
       follow-up prompts. chat.on_agent_me...";
      Act "chat.bottom_pane .set_composer_text(\"first \
       follow-up\".to_string(), Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert!(chat.input_queue.pending_steers.is_empty());";
      Setup "let second_insert = drain_insert_history(&mut rx);";
      Check "assert_eq!(second_insert.len(), 1);";
      Check "assert!(lines_to_single_string(&second_insert[0]).contains(\"second \
       follow-up\"));" ]

(* src/chatwidget/tests/review_mode.rs:829 *)
let manual_interrupt_restores_pending_steers_to_composer () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "chat.on_agent_message_delta( \"Final answer line \" \
       .to_string(), );";
      Act "chat.bottom_pane.set_composer_text( \"queued while \
       streaming\".to_string(), Vec::new(), Vec::new(), );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"queued while \
       streaming\");";
      Check "assert_no_submit_op(&mut op_rx);";
      Setup "let inserted = drain_insert_history(&mut rx);";
      Check "assert!( inserted .iter() .all(|cell| \
       !lines_to_single_string(cell).contains(\"queued while \
       streaming\")) );" ]

(* src/chatwidget/tests/review_mode.rs:874 *)
let esc_interrupt_sends_all_pending_steers_immediately_and_keeps_existing_draft () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "chat.on_agent_message_delta(\"Final answer \
       line\\n\".to_string());";
      Act "chat.bottom_pane .set_composer_text(\"first pending \
       steer\".to_string(), Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_eq!( \
       chat.input_queue.queued_user_messages.front().unwrap().text, \
       \"queued draft\" );";
      Setup "let inserted = drain_insert_history(&mut rx);";
      Check "assert!( inserted .iter() .any(|cell| \
       lines_to_single_string(cell).contains(\"first pending \
       steer\")) );";
      Check "assert!( inserted .iter() .any(|cell| \
       lines_to_single_string(cell).contains(\"second pending \
       steer\")) );" ]

(* src/chatwidget/tests/review_mode.rs:954 *)
let interrupted_steer_precedes_queued_follow_ups_after_parking () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.input_queue.pending_steers.push_back(PendingSteer { \
       admitted_turn_id: Some(\"turn-1\".into()), \
       ..pending_steer(\"retry the steer\") });";
      Check "assert!(chat.queue_user_message(\"queued follow-up\".into()));";
      Check "assert!(chat.maybe_send_next_queued_input());";
      Setup "let Op::UserTurn { items, .. } = next_submit_op(&mut op_rx) \
       else { unreachable!(\"expected the resumed editor to submit \
       the steer\"); };";
      Check "assert_eq!( items, [UserInput::Text { text: \"retry the \
       steer\".into(), text_elements: Vec::new(), }] );";
      Check "assert_eq!(chat.queued_user_message_texts(), [\"queued \
       follow-up\"]);" ]

(* src/chatwidget/tests/review_mode.rs:991 *)
let esc_with_pending_steers_overrides_agent_command_interrupt_behavior () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "chat.bottom_pane .set_composer_text(\"pending \
       steer\".to_string(), Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Act "match next_submit_op(&mut op_rx) { Op::UserTurn { .. } => {} \
       other => panic!(\"expected Op::UserTurn, got {other:?}\"), }";
      Act "chat.bottom_pane .set_composer_text(\"/subagents \
       \".to_string(), Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Act "next_interrupt_op(&mut op_rx);";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"/subagents \");" ]

(* src/chatwidget/tests/review_mode.rs:1013 *)
let manual_interrupt_restores_pending_steer_mention_bindings_to_composer () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "chat.on_agent_message_delta(\"Final answer \
       line\\n\".to_string());";
      Setup "let mention_bindings = vec![MentionBinding { sigil: '$', \
       mention: \"figma\".to_string(), path: \
       \"/tmp/skills/figma/SKILL.md\".to_string(), }];";
      Act "chat.bottom_pane.set_composer_text_with_mention_bindings( \
       \"please use $figma\".to_string(), vec![TextElement::new( \
       (11..17).into(), Some(\"$figma\".to...";
      Act "chat.on_interrupted_turn(TurnAbortReason::Interrupted);";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"please use \
       $figma\");";
      Check "assert_eq!(chat.bottom_pane.take_mention_bindings(), \
       mention_bindings);";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/review_mode.rs:1057 *)
let manual_interrupt_restores_pending_steers_before_queued_messages () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "chat.on_agent_message_delta( \"Final answer line \" \
       .to_string(), );";
      Act "chat.bottom_pane .set_composer_text(\"pending \
       steer\".to_string(), Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert!(chat.input_queue.pending_steers.is_empty());";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Check "assert_eq!( chat.bottom_pane.composer_text(), \"pending steer \
       queued draft\" );";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/review_mode.rs:1100 *)
let live_interruption_during_reconnect_leaves_outage_queue_intact () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.input_queue.pending_steers.extend([ PendingSteer { \
       admitted_turn_id: Some(\"turn-1\".into()), \
       ..pending_steer(\"interrupted steer\") }, PendingSte...";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"outage follow-up\").into());";
      Act "chat.thread_stream_disconnected = true;";
      Snapshot "insta::assert_snapshot!(chat.bottom_pane.composer_text(), @\" \
       interrupted steer keep this draft \");";
      Check "assert_eq!(chat.queued_user_message_texts(), [\"outage \
       follow-up\"]);";
      Check "assert_eq!( chat.input_queue .pending_steers .iter() \
       .map(|steer| steer.user_message.text.as_str()) \
       .collect::<Vec<_>>(), [\"other steer\"], );";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/review_mode.rs:1140 *)
let ctrl_c_shutdown_works_with_caps_lock () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('C'), \
       KeyModifiers::CONTROL));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::Exit(ExitMode::ShutdownFirst)));" ]

(* src/chatwidget/tests/review_mode.rs:1149 *)
let ctrl_c_interrupts_without_arming_quit_when_double_press_disabled () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), \
       KeyModifiers::CONTROL));";
      Act "next_interrupt_op(&mut op_rx);";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));";
      Check "assert!(!chat.bottom_pane.quit_shortcut_hint_visible());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), \
       KeyModifiers::CONTROL));";
      Act "next_interrupt_op(&mut op_rx);";
      Check "assert_matches!(rx.try_recv(), Err(TryRecvError::Empty));";
      Check "assert!(!chat.bottom_pane.quit_shortcut_hint_visible());" ]

(* src/chatwidget/tests/review_mode.rs:1167 *)
let ctrl_c_cleared_prompt_is_recoverable_via_history () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane.insert_str(\"draft message \");";
      Act "chat.bottom_pane \
       .attach_images([PathBuf::from(\"/tmp/preview.png\")]);";
      Setup "let placeholder = \"[Image #1]\";";
      Check "assert!( \
       chat.bottom_pane.composer_text().ends_with(placeholder), \
       \"expected placeholder {placeholder:?} in composer text\" );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), \
       KeyModifiers::CONTROL));";
      Check "assert!(restored_text.starts_with(\"draft message \"));";
      Check "assert!(!chat.bottom_pane.quit_shortcut_hint_visible());";
      Setup "let images = chat.bottom_pane.take_recent_submission_images();";
      Check "assert_eq!(vec![PathBuf::from(\"/tmp/preview.png\")], images);" ]

(* src/chatwidget/tests/review_mode.rs:1200 *)
let review_popup_custom_prompt_action_sends_event () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// Open the preset selection popup chat.open_review_popup();";
      Act "// Move selection down to the fourth item: \"Custom review \
       instructions\" \
       chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::NONE));";
      Act "// Activate \
       chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Act "if let AppEvent::OpenReviewCustomPrompt = ev { ... }";
      Act "found = true;";
      Act "break;";
      Check "assert!(found, \"expected OpenReviewCustomPrompt event to be \
       sent\");" ]

(* src/chatwidget/tests/review_mode.rs:1226 *)
let review_commit_picker_shows_subjects_without_timestamps () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// Open the Review presets parent popup. \
       chat.open_review_popup();";
      Act "// Show commit picker with synthetic entries. let entries = \
       vec![ CommitLogEntry { sha: \"1111111deadbeef\".to_string(), \
       timestamp: 0, subject: \"Add ...";
      Act "chat.show_review_commits(entries);";
      Act "// Render the bottom pane and inspect the lines for subjects \
       and absence of time words. let width = 72;";
      Setup "let height = chat.desired_height(width);";
      Check "assert!( blob.contains(\"Add new feature X\"), \"expected \
       subject in output\" );";
      Check "assert!(blob.contains(\"Fix bug Y\"), \"expected subject in \
       output\");";
      Act "// Ensure no relative-time phrasing is present. let lowered = \
       blob.to_lowercase();";
      Check "assert!( !lowered.contains(\"ago\") && !lowered.contains(\" \
       second\") && !lowered.contains(\" minute\") && \
       !lowered.contains(\" hour\") && !lowered.contain..." ]

(* src/chatwidget/tests/review_mode.rs:1288 *)
let custom_prompt_submit_sends_review_op () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_review_custom_prompt();";
      Act "// Paste prompt text via ChatWidget handler, then submit \
       chat.handle_paste(\" please audit dependencies \
       \".to_string());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Act "// Expect AppEvent::CodexOp(Op::Review { .. }) with trimmed \
       prompt let evt = rx.try_recv().expect(\"expected one app \
       event\");";
      Act "match evt { AppEvent::CodexOp(Op::Review { target }) => { \
       assert_eq!( target, ReviewTarget::Custom { instructions: \
       \"please audit dependencies\".to_s..." ]

(* src/chatwidget/tests/review_mode.rs:1313 *)
let custom_prompt_enter_empty_does_not_send () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_review_custom_prompt();";
      Act "// Enter without any text \
       chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "// No AppEvent::CodexOp should be sent \
       assert!(rx.try_recv().is_err(), \"no app event should be \
       sent\");" ]

(* src/chatwidget/tests/review_mode.rs:1327 *)
let interrupt_exec_marks_failed_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// Begin a long-running command so we have an active exec cell \
       with a spinner. begin_exec(&mut chat, \"call-int\", \"sleep \
       1\");";
      Act "// Simulate the task being aborted (as if ESC was pressed), \
       which should // cause the active exec cell to be finalized as \
       failed and flushed. handl...";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert!( !cells.is_empty(), \"expected finalized exec cell to \
       be inserted into history\" );";
      Act "// The first inserted cell should be the finalized exec; \
       snapshot its text. let exec_blob = \
       lines_to_single_string(&cells[0]);";
      Snapshot "assert_chatwidget_snapshot!(\"interrupt_exec_marks_failed\", \
       exec_blob);" ]

(* src/chatwidget/tests/review_mode.rs:1350 *)
let interrupted_turn_error_message_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// Simulate an in-progress task so the widget is in a running \
       state. handle_turn_started(&mut chat, \"turn-1\");";
      Act "// Abort the turn (like pressing Esc) and drain inserted \
       history. handle_turn_interrupted(&mut chat, \"turn-1\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert!( !cells.is_empty(), \"expected notice to be inserted \
       after interruption\" );";
      Setup "let last = cells.last().unwrap();";
      Setup "let line = last.last().unwrap();";
      Check "assert_eq!( line.spans .iter() .map(|span| \
       line.style.patch(span.style)) .collect::<Vec<_>>(), \
       vec![crate::style::secondary_text_style(); line.span...";
      Setup "let last = lines_to_single_string(last);";
      Snapshot "assert_chatwidget_snapshot!(\"interrupted_turn_error_message\", \
       last);" ]

(* src/chatwidget/tests/review_mode.rs:1378 *)
let interrupted_turn_after_goal_budget_limited_uses_budget_message_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Act "chat.handle_server_notification( \
       codex_app_server_protocol::ServerNotification::TurnStarted( \
       codex_app_server_protocol::TurnStartedNotification { t...";
      Act "chat.handle_server_notification( \
       codex_app_server_protocol::ServerNotification::ThreadGoalUpdated( \
       codex_app_server_protocol::ThreadGoalUpdatedNoti...";
      Act "chat.handle_server_notification( \
       codex_app_server_protocol::ServerNotification::TurnCompleted( \
       codex_app_server_protocol::TurnCompletedNotification...";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let last = lines_to_single_string(cells.last().unwrap());";
      Snapshot "assert_chatwidget_snapshot!(\"interrupted_turn_goal_budget_limited_message\", \
       last);" ]

(* src/chatwidget/tests/review_mode.rs:1448 *)
let direct_budget_limited_turn_uses_budget_message_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "handle_budget_limited_turn(&mut chat, \"turn-1\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let last = lines_to_single_string(cells.last().unwrap());";
      Snapshot "assert_chatwidget_snapshot!(\"direct_budget_limited_turn_message\", \
       last);" ]

(* src/chatwidget/tests/review_mode.rs:1460 *)
let budget_limited_turn_restores_queued_input_without_submitting () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"follow-up after budget \
       stop\").into());";
      Act "chat.refresh_pending_input_preview();";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "handle_budget_limited_turn(&mut chat, \"turn-1\");";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Check "assert_eq!( chat.bottom_pane.composer_text(), \"follow-up \
       after budget stop\" );";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/review_mode.rs:1480 *)
let interrupted_turn_pending_steers_message_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.input_queue .pending_steers \
       .push_back(pending_steer(\"steer 1\"));";
      Act "chat.input_queue.submit_pending_steers_after_interrupt = true;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "handle_turn_interrupted(&mut chat, \"turn-1\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let info = cells .iter() .map(|cell| \
       lines_to_single_string(cell)) .find(|line| \
       line.contains(\"Model interrupted to submit steer \
       instructions.\")) ....";
      Snapshot "assert_chatwidget_snapshot!(\"interrupted_turn_pending_steers_message\", \
       info);" ]

(* src/chatwidget/tests/review_mode.rs:1502 *)
let last_steer_receipt_arrives_between_esc_and_interrupt () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.apply_external_edit(\"correction\".into());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "next_submit_op(&mut op_rx);";
      Check "assert_no_submit_op(&mut op_rx);";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1);";
      Snapshot "insta::assert_snapshot!(lines_to_single_string(&cells[0]), \
       @\"• Interrupted. Send a follow-up to continue.\");" ]

(* src/chatwidget/tests/review_mode.rs:1525 *)
let review_custom_prompt_escape_navigates_back_then_dismisses () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// Open the Review presets parent popup. \
       chat.open_review_popup();";
      Act "// Open the custom prompt submenu (child view) directly. \
       chat.show_review_custom_prompt();";
      Act "// Verify child view is on top. let header = \
       render_bottom_first_row(&chat, /*width*/ 60);";
      Check "assert!( header.contains(\"Custom review instructions\"), \
       \"expected custom prompt view header: {header:?}\" );";
      Act "// Esc once: child view closes, parent (review presets) \
       remains. chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Setup "let header = render_bottom_first_row(&chat, /*width*/ 60);";
      Check "assert!( header.contains(\"Select a review preset\"), \
       \"expected to return to parent review popup: {header:?}\" );";
      Act "// Esc again: parent closes; back to normal composer state. \
       chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Check "assert!( chat.is_normal_backtrack_mode(), \"expected to be \
       back in normal composer mode\" );" ]

(* src/chatwidget/tests/review_mode.rs:1560 *)
let review_branch_picker_escape_navigates_back_then_dismisses () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// Open the Review presets parent popup. \
       chat.open_review_popup();";
      Act "// Open the branch picker submenu (child view). Using a temp \
       cwd with no git repo is fine. let cwd = std::env::temp_dir();";
      Act "chat.show_review_branch_picker(&cwd).await;";
      Act "// Verify child view header. let header = \
       render_bottom_first_row(&chat, /*width*/ 60);";
      Check "assert!( header.contains(\"Select a base branch\"), \"expected \
       branch picker header: {header:?}\" );";
      Setup "let header = render_bottom_first_row(&chat, /*width*/ 60);";
      Check "assert!( header.contains(\"Select a review preset\"), \
       \"expected to return to parent review popup: {header:?}\" );";
      Act "// Esc again: parent closes; back to normal composer state. \
       chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Check "assert!( chat.is_normal_backtrack_mode(), \"expected to be \
       back in normal composer mode\" );" ]

(* src/chatwidget/tests/review_mode.rs:1594 *)
let enter_submits_steer_while_review_is_running () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "handle_entered_review_mode(&mut chat, \"current changes\");";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "chat.bottom_pane.set_composer_text( \"Steer submitted while \
       /review was running.\".to_string(), Vec::new(), Vec::new(), );";
      Check "assert_eq!(chat.input_queue.pending_steers.len(), 1);";
      Check "assert_eq!( chat.input_queue .pending_steers .front() \
       .unwrap() .user_message .text, \"Steer submitted while /review \
       was running.\" );";
      Act "match next_submit_op(&mut op_rx) { Op::UserTurn { items, .. } \
       => assert_eq!( items, vec![UserInput::Text { text: \"Steer \
       submitted while /review was...";
      Check "assert!(drain_insert_history(&mut rx).is_empty());" ]

(* src/chatwidget/tests/review_mode.rs:1634 *)
let review_queues_user_messages_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "handle_entered_review_mode(&mut chat, \"current changes\");";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "chat.submit_user_message(UserMessage::from( \"Steer submitted \
       while /review was running.\".to_string(), ));";
      Setup "let desired_height = chat.desired_height(width).min(height);";
      Act "term.set_viewport_area(Rect::new(0, height - desired_height, \
       width, desired_height));";
      Act "term.draw(|f| { chat.render(f.area(), f.buffer_mut()); }) \
       .unwrap();";
      Snapshot "assert_chatwidget_snapshot!( \
       \"review_queues_user_messages_snapshot\", \
       normalize_snapshot_paths(term.backend().vt100().screen().contents()) \
       );" ]

let all_scenarios =
  [ interrupted_turn_restores_queued_messages_with_images_and_elements ();
    entered_review_mode_uses_request_hint ();
    entered_review_mode_defaults_to_current_changes_banner ();
    live_review_prompt_item_is_not_rendered ();
    live_app_server_review_prompt_item_is_not_rendered ();
    steer_rejection_queues_review_follow_up_before_existing_queued_messages ();
    esc_with_review_queued_steers_shows_warning_and_does_not_interrupt ();
    live_agent_message_renders_during_review_mode ();
    review_restores_context_window_indicator ();
    failed_turn_completion_preserves_queued_review_start ();
    restore_thread_input_state_restores_pending_steers_without_downgrading_them ();
    identical_steer_receipts_only_acknowledge_the_matching_submission ();
    steer_enter_queues_while_plan_stream_is_active ();
    steer_enter_uses_pending_steers_while_turn_is_running_without_streaming ();
    steer_enter_uses_pending_steers_while_final_answer_stream_is_active ();
    failed_pending_steer_submit_does_not_add_pending_preview ();
    item_completed_only_pops_front_pending_steer ();
    item_completed_pops_pending_steer_with_local_image_and_text_elements ();
    steer_enter_during_final_stream_preserves_follow_up_prompts_in_order ();
    manual_interrupt_restores_pending_steers_to_composer ();
    esc_interrupt_sends_all_pending_steers_immediately_and_keeps_existing_draft ();
    interrupted_steer_precedes_queued_follow_ups_after_parking ();
    esc_with_pending_steers_overrides_agent_command_interrupt_behavior ();
    manual_interrupt_restores_pending_steer_mention_bindings_to_composer ();
    manual_interrupt_restores_pending_steers_before_queued_messages ();
    live_interruption_during_reconnect_leaves_outage_queue_intact ();
    ctrl_c_shutdown_works_with_caps_lock ();
    ctrl_c_interrupts_without_arming_quit_when_double_press_disabled ();
    ctrl_c_cleared_prompt_is_recoverable_via_history ();
    review_popup_custom_prompt_action_sends_event ();
    review_commit_picker_shows_subjects_without_timestamps ();
    custom_prompt_submit_sends_review_op ();
    custom_prompt_enter_empty_does_not_send ();
    interrupt_exec_marks_failed_snapshot ();
    interrupted_turn_error_message_snapshot ();
    interrupted_turn_after_goal_budget_limited_uses_budget_message_snapshot ();
    direct_budget_limited_turn_uses_budget_message_snapshot ();
    budget_limited_turn_restores_queued_input_without_submitting ();
    interrupted_turn_pending_steers_message_snapshot ();
    last_steer_receipt_arrives_between_esc_and_interrupt ();
    review_custom_prompt_escape_navigates_back_then_dismisses ();
    review_branch_picker_escape_navigates_back_then_dismisses ();
    enter_submits_steer_while_review_is_running ();
    review_queues_user_messages_snapshot () ]
