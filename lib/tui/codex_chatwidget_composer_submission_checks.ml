(* ChatWidget composer submission checks: body transcription.
   Upstream: src/chatwidget/tests/composer_submission.rs at 52baeae
   (91 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: composer submit/queue/steer, paste and
   mention payloads, history recall and turn-start submission routing.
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

(* ---- src/chatwidget/tests/composer_submission.rs ---- *)

(* src/chatwidget/tests/composer_submission.rs:18 *)
let cloud_recovery_fills_an_earlier_gap_without_replacing_the_active_copy () =
  scenario
    [ Act "use crate::history_cell::UserHistoryCell;";
      Act "use codex_app_server_protocol::ThreadItem;";
      Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Check "assert_eq!(chat.queued_user_message_texts(), \
       [\"Repeat\"]);";
      Check "assert_eq!(chat.queued_user_message_texts(), \
       [\"Repeat\"]);";
      Check "assert!(chat.queued_user_message_texts().is_empty());";
      Check "assert_eq!(cell.completed_item_id.as_deref(), \
       Some(\"Gap\"));";
      Check "panic!(\"recovery inserted an unordered prompt\")";
      Check "assert_eq!(positions, expected);";
      Check "assert!(prompts.eq([\"Repeat\", \"Other\", \"Repeat\"]));" ]

(* src/chatwidget/tests/composer_submission.rs:245 *)
let cloud_recovery_settles_an_admitted_turn_before_its_stream_start () =
  scenario
    [ Setup "for (status, interrupted) in [ (TurnStatus::Completed, \
       false), (TurnStatus::InProgress, false), \
       (TurnStatus::InProgress, true), ] {";
      Setup "let running = status == TurnStatus::InProgress;";
      Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Check "assert_eq!(saved.input_turn_id.as_deref(), \
       Some(\"admitted\"));";
      Check "assert!(!chat.maybe_send_next_queued_input());";
      Check "assert_eq!( chat.queued_user_message_texts(), [\"next \
       prompt\", \"Queued behind the live turn\"]";
      Check "assert_eq!(chat.queued_user_message_texts(), [\"next \
       prompt\"]);";
      Snapshot "insta::assert_snapshot!(chat.composer_text_with_pending(), \
       @\"Queued behind the live turn\");";
      Check "assert!(!chat.maybe_send_next_queued_input());";
      Check "assert!(chat.queued_user_message_texts().is_empty());" ]

(* src/chatwidget/tests/composer_submission.rs:321 *)
let cloud_connection_keeps_the_editable_draft_until_its_session_arrives () =
  scenario
    [ Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let id = ThreadId::new();";
      Act "chat.begin_cloud_connection(id, /*thread_name*/ None);";
      Check "assert_matches!(chat.handle_key_event(alt_v), \
       KeyEventAction::None);";
      Snapshot "insta::assert_snapshot!(hint.trim(), @\"Connecting to \
       Cloud…\");";
      Check "assert!(chat.cloud_connection_pending());";
      Check "assert!(!chat.bottom_pane.question_editor().delivery_enabled);";
      Check "assert!(chat.bottom_pane.question_editor().delivery_enabled);";
      Check "assert!(!chat.cloud_connection_pending());";
      Act "next_submit_op(&mut ops);" ]

(* src/chatwidget/tests/composer_submission.rs:352 *)
let disconnected_tab_keeps_exact_exit_out_of_the_queue () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "chat.queue_user_message(\"already \
       queued\".to_string().into());";
      Act "chat.pause_for_disconnect();";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Act "chat.apply_external_edit(\"/exit\".into());";
      Act "chat.handle_restricted_key(KeyCode::Tab.into(), \
       RestrictedInputMode::Disconnected);";
      Check "assert_eq!(chat.queued_user_message_texts(), [\"already \
       queued\"]);";
      Check "assert_eq!(chat.composer_text_with_pending(), \"/exit\");" ]

(* src/chatwidget/tests/composer_submission.rs:365 *)
let reconnect_keeps_a_split_command_unselected_in_the_new_widget () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.apply_external_edit(\"/exit\".into());";
      Setup "for key in [KeyCode::End, KeyCode::Left, KeyCode::Left, \
       KeyCode::Down] {";
      Act "chat.handle_key_event(key.into());";
      Act "chat.handle_restricted_key(KeyCode::Null.into(), \
       RestrictedInputMode::Disconnected);";
      Setup "let mut input = \
       chat.capture_thread_input_state().expect(\"offline \
       draft\");";
      Act "input.reconnect_pending = true;";
      Setup "let (mut restored, _events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "restored.restore_reconnected_input(Some(input), &[]);";
      Check "assert_eq!( ( restored.composer_text_with_pending(), \
       restored.bottom_pane.composer_cursor() ), \
       (\"/exit\".to_owned(), \"/ex\".len())" ]

(* src/chatwidget/tests/composer_submission.rs:388 *)
let reconnect_keeps_a_dismissed_command_popup_closed () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.apply_external_edit(\"/config\".into());";
      Act "chat.handle_restricted_key(KeyCode::Esc.into(), \
       RestrictedInputMode::Disconnected);";
      Setup "let mut input = \
       chat.capture_thread_input_state().expect(\"offline \
       draft\");";
      Act "input.reconnect_pending = true;";
      Setup "let (mut restored, _events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "restored.restore_reconnected_input(Some(input), &[]);";
      Check "assert!(restored.bottom_pane.no_modal_or_popup_active());";
      Act "restored.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(restored.has_active_view());" ]

(* src/chatwidget/tests/composer_submission.rs:403 *)
let reconnect_queues_enter_and_resumes_ordinary_next_turn_submission () =
  scenario
    [ Setup "let (mut chat, mut events, _operations) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.codex_op_target = CodexOpTarget::AppEvent;";
      Act "chat.thread_stream_disconnected = true;";
      Check "assert_eq!(chat.queued_user_message_texts(), [\"queued \
       prompt\"]);";
      Check "assert!( !std::iter::from_fn(|| events.try_recv().ok()) \
       .any(|event| matches!(event, \
       AppEvent::CodexOp(AppCommand::UserTurn { .. })))";
      Snapshot "insta::assert_snapshot!(visible.join(\"\\n\"), @r\" ↳ \
       queued prompt › still editing \"); \
       chat.thread_stream_disconnected = false; \
       assert!(chat.maybe_send_next_queued_input(...";
      Check "assert_eq!( cloud_submission, \
       crate::app_command::CloudSubmissionIntent::StartIfIdle";
      Check "assert_eq!( items, vec![UserInput::Text { text: \"queued \
       prompt\".into(), text_elements: vec![] }]";
      Check "assert_eq!(sequence, [\"prompt\", \"submit\"]);" ]

(* src/chatwidget/tests/composer_submission.rs:462 *)
let alt_v_pastes_with_a_pager_remap_but_sends_with_a_queue_remap () =
  scenario
    [ Setup "let (mut chat, _events, mut operations) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let alt_v = KeyEvent::new(KeyCode::Char('v'), \
       KeyModifiers::ALT);";
      Setup "let config = toml::from_str(r#\"pager.mark_markdown = \
       \"alt-v\"\"#).unwrap();";
      Check "assert_matches!( chat.handle_key_event(alt_v), \
       KeyEventAction::PasteImage { .. }";
      Check "assert_matches!(chat.handle_key_event(alt_v), \
       KeyEventAction::None);";
      Check "panic!(\"expected the existing draft to be submitted\");";
      Check "assert_eq!( items, vec![UserInput::Text { text: \
       \"draft\".into(), text_elements: Vec::new(), }]";
      Check "assert_matches!(chat.handle_key_event(alt_v), \
       KeyEventAction::None);";
      Check "assert_eq!(chat.queued_user_message_texts(), [\"next\"]);" ]

(* src/chatwidget/tests/composer_submission.rs:497 *)
let composer_submission_sends_once_and_requests_latest () =
  scenario
    [ Setup "let (mut chat, mut events, mut operations) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let prompt = \"**send once**\";";
      Act "chat.apply_external_edit(prompt.to_string());";
      Setup "while events.try_recv().is_ok() {}";
      Check "assert_eq!( std::iter::from_fn(|| events.try_recv().ok()) \
       .filter(|event| matches!(event, \
       AppEvent::FollowTranscript)) .count(), 1";
      Check "panic!(\"expected submitted user turn\");";
      Check "assert_eq!( items, vec![UserInput::Text { text: \
       prompt.into(), text_elements: Vec::new(), }]";
      Check "assert!(operations.try_recv().is_err());";
      Check "assert_eq!(chat.composer_text_with_pending(), \"\");" ]

(* src/chatwidget/tests/composer_submission.rs:525 *)
let dot_composer_sends_expanded_paste_only_to_the_open_room () =
  scenario
    [ Setup "for key in [KeyCode::Tab, KeyCode::Enter] {";
      Setup "let (mut chat, mut events, mut operations) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dot_room = Some(\"review-room\".into());";
      Setup "let text = paste_hidden_shell_payload(&mut chat);";
      Act "chat.handle_key_event(KeyEvent::from(key));";
      Setup "let sends = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|e| match e { \
       AppEvent::Dot(crate::dot::Event::Send { room, draft, \
       retry, .. }) => Some((room, dr...";
      Check "assert_eq!(sends, vec![(\"review-room\".into(), text, \
       None)]);";
      Check "assert!(operations.try_recv().is_err());" ]

(* src/chatwidget/tests/composer_submission.rs:546 *)
let dot_reply_accepts_clipboard_and_file_images_with_a_text_only_coding_model () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut models = \
       chat.model_catalog.try_list_models().unwrap();";
      Setup "for model in &mut models {";
      Act "model .input_modalities .retain(|m| *m != \
       InputModality::Image);";
      Act "set_test_model_catalog(&mut chat, models);";
      Act "chat.dot_room = Some(\"review-room\".into());";
      Act "chat.sync_image_paste_enabled();";
      Check "assert_eq!(reply.unwrap().message_id, \"original\");";
      Check "assert_eq!(draft.local_images.len(), 2);";
      Check "assert!(!draft.text.contains(\"diagram.HEIF\"));" ]

(* src/chatwidget/tests/composer_submission.rs:585 *)
let dot_composer_restores_rejected_image_drafts () =
  scenario
    [ Setup "let mut notices = Vec::new();";
      Setup "for local_count in [0, crate::dot::transport::MAX_IMAGES + \
       1] {";
      Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dot_room = Some(\"review-room\".into());";
      Act "if local_count == 0 {";
      Act "chat.set_remote_image_urls(vec![\"https://example.com/image.png\".into()]);";
      Setup "for i in 0..local_count {";
      Act "chat.bottom_pane \
       .attach_images([format!(\"photo-{i}.png\").into()]);";
      Check "assert_eq!(draft(&chat), before);";
      Snapshot "insta::assert_snapshot!(notices.join(\"\\n\"), @\" • \
       Attach this image from a local file to send it to your \
       Dot. • Send up to 10 images in one Dot message. \");" ]

(* src/chatwidget/tests/composer_submission.rs:620 *)
let dot_reply_composer_keeps_the_quote_separate_from_the_draft () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dot_room = Some(\"review-room\".into());";
      Setup "let mut target: crate::dot::transport::ReplyTo = \
       serde_json::from_value(serde_json::json!({ \"message_id\": \
       \"original\", \"message\": {\"content\": {\"text\": \
       \"Which change sho...";
      Act "target.composer_author = Some(\"Review Dot\".into());";
      Act "chat.dot_reply = Some(target);";
      Act "chat.apply_external_edit(\"Start with the \
       composer.\".into());";
      Setup "let rendered = render_bottom_popup(&chat, /*width*/ 56);";
      Snapshot "insta::assert_snapshot!(quote, @r\" ↪ Replying to Review \
       Dot Esc cancel Which change should we try first? \"); \
       chat.handle_key_event(KeyCode::Enter.into()); let \
       (draft,...";
      Check "assert_eq!( (draft.text.as_str(), \
       target.message_id.as_str()), (\"Start with the \
       composer.\", \"original\")";
      Check "assert!(chat.dot_reply.is_none());" ]

(* src/chatwidget/tests/composer_submission.rs:660 *)
let paste_hidden_shell_payload () =
  scenario
    [ Setup "let payload = format!(\"!echo {}\", \"x\".repeat(1000));";
      Act "chat.handle_paste(payload.clone());";
      Check "assert_eq!( chat.bottom_pane.composer_text(), \
       format!(\"[Pasted Content {} chars]\", payload.len())";
      Act "payload" ]

(* src/chatwidget/tests/composer_submission.rs:670 *)
let assert_hidden_shell_payload_is_literal () =
  scenario
    [ Act "match op {";
      Check "Ok(Op::UserTurn { items, .. }) => assert_eq!( items, \
       vec![UserInput::Text { text: payload, text_elements: \
       Vec::new(), }] ), other => panic!(\"expected hidden shell \
       payl..." ]

(* src/chatwidget/tests/composer_submission.rs:684 *)
let user_submission_does_not_commit_recap_loading_to_history () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.show_recap_loading();";
      Setup "while rx.try_recv().is_ok() {}";
      Act "chat.submit_user_message(UserMessage::from(\"Continue with \
       the task\"));";
      Setup "let mut saw_user_message = false;";
      Setup "while let Ok(event) = rx.try_recv() {";
      Act "if let AppEvent::InsertHistoryCell(cell) = event {";
      Check "assert!(!cell.as_any().is::<ThreadRecapLoadingCell>());";
      Check "assert!(saw_user_message);" ]

(* src/chatwidget/tests/composer_submission.rs:703 *)
let hidden_shell_paste_submits_literal_prompt () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let payload = paste_hidden_shell_payload(&mut chat);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "assert_hidden_shell_payload_is_literal(op_rx.try_recv(), \
       payload);" ]

(* src/chatwidget/tests/composer_submission.rs:714 *)
let hidden_shell_paste_recalled_from_history_submits_literal_prompt () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let payload = paste_hidden_shell_payload(&mut chat);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "assert_hidden_shell_payload_is_literal(op_rx.try_recv(), \
       payload.clone());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "handle_turn_completed(&mut chat, \"turn-1\", \
       /*duration_ms*/ None);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Up));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "assert_hidden_shell_payload_is_literal(op_rx.try_recv(), \
       payload);" ]

(* src/chatwidget/tests/composer_submission.rs:730 *)
let hidden_shell_paste_queued_during_turn_submits_literal_prompt () =
  scenario
    [ Setup "for key in [KeyCode::Tab, KeyCode::Enter] {";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Setup "let payload = paste_hidden_shell_payload(&mut chat);";
      Act "chat.handle_key_event(KeyEvent::new(key, \
       KeyModifiers::NONE));";
      Act "if key == KeyCode::Tab {";
      Snapshot "assert_chatwidget_snapshot!( \
       \"hidden_shell_paste_queued_preview\", \
       normalize_snapshot_paths(render_bottom_popup(&chat, \
       /*width*/ 80))";
      Act "handle_turn_completed(&mut chat, \"turn-1\", \
       /*duration_ms*/ None);";
      Act "assert_hidden_shell_payload_is_literal(op_rx.try_recv(), \
       payload);" ]

(* src/chatwidget/tests/composer_submission.rs:751 *)
let hidden_shell_paste_restored_by_queue_edit_submits_literal_prompt () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.chat_keymap.edit_queued_message = \
       vec![crate::key_hint::alt(KeyCode::Up)];";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Setup "let payload = paste_hidden_shell_payload(&mut chat);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "handle_turn_completed(&mut chat, \"turn-1\", \
       /*duration_ms*/ None);";
      Act "assert_hidden_shell_payload_is_literal(op_rx.try_recv(), \
       payload);" ]

(* src/chatwidget/tests/composer_submission.rs:767 *)
let hidden_shell_paste_restored_by_interrupt_submits_literal_prompt () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Setup "let payload = paste_hidden_shell_payload(&mut chat);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Act "chat.on_interrupted_turn(TurnAbortReason::Interrupted);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "assert_hidden_shell_payload_is_literal(op_rx.try_recv(), \
       payload);" ]

(* src/chatwidget/tests/composer_submission.rs:781 *)
let hidden_shell_paste_restored_after_image_rejection_submits_literal_prompt () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let current_model = chat.current_model().to_string();";
      Setup "let mut models = \
       chat.model_catalog.try_list_models().expect(\"model \
       catalog\");";
      Act "models .iter_mut() .find(|model| model.model == \
       current_model) .expect(\"current model\") \
       .input_modalities .retain(|modality| *modality != \
       InputModality::Image);";
      Act "set_test_model_catalog(&mut chat, models);";
      Act "chat.set_remote_image_urls(vec![Arc::from(\"https://example.com/image.png\")]);";
      Setup "let payload = paste_hidden_shell_payload(&mut chat);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "assert_hidden_shell_payload_is_literal(op_rx.try_recv(), \
       payload);" ]

(* src/chatwidget/tests/composer_submission.rs:804 *)
let hidden_shell_paste_restored_after_unavailable_model_submits_literal_prompt () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let model = chat.current_model().to_string();";
      Act "chat.set_model(\"\");";
      Setup "let payload = paste_hidden_shell_payload(&mut chat);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "chat.set_model(&model);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "assert_hidden_shell_payload_is_literal(op_rx.try_recv(), \
       payload);" ]

(* src/chatwidget/tests/composer_submission.rs:819 *)
let rejected_hidden_shell_paste_preserves_colliding_draft_paste () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let model = chat.current_model().to_string();";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Setup "let payload = paste_hidden_shell_payload(&mut chat);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Setup "let draft_payload = format!(\"draft {}\", \
       \"y\".repeat(1000));";
      Act "chat.handle_paste(draft_payload.clone());";
      Act "chat.set_model(\"\");";
      Act "assert_hidden_shell_payload_is_literal(op_rx.try_recv(), \
       format!(\"{payload}\\n{draft_payload}\"));" ]

(* src/chatwidget/tests/composer_submission.rs:845 *)
let hidden_shell_paste_queued_before_session_submits_literal_prompt () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_queue_submissions_until_session_configured(/*queue*/ \
       true);";
      Setup "let payload = paste_hidden_shell_payload(&mut chat);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.maybe_send_next_queued_input();";
      Act "assert_hidden_shell_payload_is_literal(op_rx.try_recv(), \
       payload);" ]

(* src/chatwidget/tests/composer_submission.rs:858 *)
let parent_owned_thread_blocks_all_direct_input_entry_points () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ \
       Some(\"gpt-5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "drain_insert_history(&mut rx);";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Act "chat.set_parent_owned_thread();";
      Check "assert_eq!(after, before);";
      Check "assert_eq!(chat.active_collaboration_mask, \
       collaboration_mode_before);";
      Check "assert_eq!(after, before);";
      Check "assert!(!chat.submit_op(AppCommand::compact()));";
      Act "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/composer_submission.rs:917 *)
let parent_owned_thread_blocks_settings_shortcuts () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ \
       Some(\"gpt-5.4\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::Medium));";
      Act "chat.set_parent_owned_thread();";
      Act "drain_insert_history(&mut rx);";
      Check "assert_eq!(chat.active_collaboration_mask, \
       collaboration_mode_before);";
      Check "assert_eq!(chat.current_reasoning_effort(), \
       reasoning_effort_before);";
      Check "assert!(events.iter().all(|event| !matches!( event, \
       AppEvent::SubmitThreadOp { .. } | AppEvent::UpdateModel(_) \
       | AppEvent::ApplyModelSelection { .. } | \
       AppEvent::Updat...";
      Snapshot "assert_chatwidget_snapshot!(\"parent_owned_thread_rejects_settings_shortcuts\", \
       rendered);" ]

(* src/chatwidget/tests/composer_submission.rs:963 *)
let disconnect_restores_initial_prompt_without_submitting_it () =
  scenario
    [ Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.initial_user_message = Some(\"CLI prompt\".into());";
      Act "chat.restore_user_message_to_composer(\"typed \
       draft\".into());";
      Act "chat.pause_for_disconnect();";
      Act "chat.submit_initial_user_message_if_pending();";
      Check "assert_eq!(chat.composer_text_with_pending(), \"CLI \
       prompt\\ntyped draft\");";
      Act "assert_no_submit_op(&mut ops);" ]

(* src/chatwidget/tests/composer_submission.rs:974 *)
let parent_owned_thread_restores_pending_initial_prompt () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ \
       Some(\"gpt-5\")).await;";
      Setup "let pending_prompt = \"keep this startup \
       prompt\".to_string();";
      Act "chat.initial_user_message = \
       Some(pending_prompt.clone().into());";
      Act "chat.set_parent_owned_thread();";
      Act "chat.submit_initial_user_message_if_pending();";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \
       pending_prompt);";
      Check "assert!(chat.initial_user_message.is_none());";
      Check "assert!(pending_draft.is_none());";
      Check "assert_eq!( chat.bottom_pane.composer_text(), \
       format!(\"{pending_prompt}\\ntyped during startup\")";
      Act "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/composer_submission.rs:1004 *)
let parent_owned_thread_preserves_queued_input_before_draining () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ \
       Some(\"gpt-5\")).await;";
      Setup "let queued_message = QueuedUserMessage {";
      Act "user_message: UserMessage::from(\"keep this queued \
       prompt\"), prepared_images: None, action: \
       QueuedInputAction::Plain, delivery: \
       MessageDelivery::Unsent, protect_draft_o...";
      Act "source: UserMessageSource::Prompt,";
      Setup "let history_record = \
       UserMessageHistoryRecord::UserMessageText;";
      Act "chat.input_queue .queued_user_messages \
       .push_back(queued_message.clone());";
      Check "assert!(!chat.maybe_send_next_queued_input());";
      Check "assert_eq!( chat.input_queue.queued_user_messages, \
       VecDeque::from([queued_message])";
      Check "assert_eq!( \
       chat.input_queue.queued_user_message_history_records, \
       VecDeque::from([history_record])";
      Act "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/composer_submission.rs:1038 *)
let handoff_image_survives_model_rejection_and_submission_failure () =
  scenario
    [ Setup "let (mut source, _events, mut source_ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "source.thread_id = Some(ThreadId::new());";
      Setup "let mut models = \
       source.model_catalog.try_list_models().unwrap();";
      Check "source .attach_clipboard_images( std::iter::once_with(|| \
       panic!(\"a rejected paste should not process the \
       batch\")), \
       crate::chatwidget::ClipboardPasteContext::Composer,...";
      Check "assert!(source.composer_draft_snapshot().local_images.is_empty());";
      Check "panic!(\"expected handoff image paste\");";
      Check "assert_eq!( draft.local_images, vec![LocalImageAttachment \
       { placeholder: \"[Image #1]\".into(), path, }],";
      Snapshot "insta::assert_snapshot!(source.bottom_pane.composer_text(), \
       @\"[Image #1]\");";
      Check "assert!(source.cloud_submission_pending());";
      Act "assert_no_submit_op(&mut destination_ops);" ]

(* src/chatwidget/tests/composer_submission.rs:1141 *)
let local_clipboard_image_does_not_turn_a_held_bang_into_a_shell_command () =
  scenario
    [ Setup "let (mut chat, _events, mut operations) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.bottom_pane.set_disable_paste_burst(/*disabled*/ \
       false);";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"\");";
      Check "assert_eq!(chat.bottom_pane.composer_recovery_snapshot().text, \
       \"!\");";
      Check "panic!(\"expected a clipboard image request\");";
      Check "assert_eq!(draft.text, \"[Image #1]!\\n\");";
      Check "assert_eq!(draft.command_prefix, \
       Some(CommandPrefixHandling::NO_SHELL));";
      Check "assert!( !matches!(op, Op::RunUserShellCommand { .. } | \
       Op::UserTurn { .. }), \"{op:?}\"";
      Act "]" ]

(* src/chatwidget/tests/composer_submission.rs:1200 *)
let submission_preserves_text_elements_and_local_images () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Check "assert_eq!(summary, None);";
      Check "other => panic!(\"expected Op::UserTurn, got {other:?}\"),";
      Check "assert_eq!(items.len(), 2);";
      Check "assert_eq!( items[0], UserInput::LocalImage { path: \
       local_images[0].clone(), detail: None,";
      Check "assert_eq!( items[1], UserInput::Text { text: \
       text.clone(), text_elements: \
       text_elements.clone().into_iter().map(Into::into).collect(),";
      Check "assert_eq!(stored_message, text);";
      Check "assert!(stored_remote_image_urls.is_empty());" ]

(* src/chatwidget/tests/composer_submission.rs:1294 *)
let submission_includes_configured_active_permission_profile () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Setup "let expected_permission_profile: PermissionProfile = \
       PermissionProfile::Managed {";
      Act "network: NetworkSandboxPolicy::Restricted, file_system: \
       ManagedFileSystemPermissions::Restricted {";
      Act "entries: vec![ FileSystemSandboxEntry { path: \
       FileSystemPath::Special { value: \
       FileSystemSpecialPath::Root,";
      Act "access: FileSystemAccessMode::Read, missing_path_behavior: \
       None,";
      Act "FileSystemSandboxEntry {";
      Check "active_permission_profile, .. } => \
       active_permission_profile, other => panic!(\"expected \
       Op::UserTurn, got {other:?}\"),";
      Check "assert_eq!( active_permission_profile, \
       Some(expected_active_permission_profile)" ]

(* src/chatwidget/tests/composer_submission.rs:1373 *)
let submission_omits_active_permission_profile_for_legacy_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Setup "let expected_permission_profile: PermissionProfile = \
       PermissionProfile::Managed {";
      Act "network: NetworkSandboxPolicy::Restricted, file_system: \
       ManagedFileSystemPermissions::Unrestricted,";
      Setup "let configured = crate::session_state::ThreadSessionState \
       {";
      Act "read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None, default_environment_cwd: \
       None, daybreak_enabled: false, windows_sandbox_host: c...";
      Act "thread_name: None, model: \"test-model\".to_string(), \
       model_provider_id: \"test-provider\".to_string(), \
       service_tier: None, approval_policy: \
       AskForApproval::Never, approva...";
      Check "active_permission_profile, .. } => \
       active_permission_profile, other => panic!(\"expected \
       Op::UserTurn, got {other:?}\"),";
      Check "assert_eq!(active_permission_profile, None);" ]

(* src/chatwidget/tests/composer_submission.rs:1427 *)
let submission_with_remote_and_local_images_keeps_local_placeholder_numbering () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"[Image #2] \
       submit mixed\");";
      Check "Op::UserTurn { items, .. } => items, other => \
       panic!(\"expected Op::UserTurn, got {other:?}\"),";
      Check "assert_eq!(items.len(), 3);";
      Check "assert_eq!( items[0], UserInput::Image { image: \
       ImageReference::Inline { url: Arc::clone(&remote_url),";
      Check "assert_eq!( items[1], UserInput::LocalImage { path: \
       local_images[0].clone(), detail: None,";
      Check "assert_eq!( items[2], UserInput::Text { text: \
       text.clone(), text_elements: \
       text_elements.clone().into_iter().map(Into::into).collect(),";
      Check "assert_eq!(stored_remote_image_urls, vec![remote_url]);" ]

(* src/chatwidget/tests/composer_submission.rs:1532 *)
let enter_with_only_remote_images_submits_user_turn () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"\");";
      Check "Op::UserTurn { items, summary, .. } => (items, summary), \
       other => panic!(\"expected Op::UserTurn, got {other:?}\"),";
      Check "assert_eq!( items, vec![UserInput::Image { image: \
       ImageReference::Inline { url: Arc::clone(&remote_url),";
      Check "assert_eq!( summary, \
       Some(codex_protocol::config_types::ReasoningSummary::Auto)";
      Check "assert!(chat.remote_image_urls().is_empty());";
      Check "assert_eq!(stored_message, String::new());";
      Check "assert_eq!(stored_remote_image_urls, vec![remote_url]);" ]

(* src/chatwidget/tests/composer_submission.rs:1609 *)
let shift_enter_with_only_remote_images_does_not_submit_user_turn () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Setup "let configured = crate::session_state::ThreadSessionState \
       {";
      Act "read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None, default_environment_cwd: \
       None, daybreak_enabled: false, windows_sandbox_host: c...";
      Act "thread_name: None, model: \"test-model\".to_string(), \
       model_provider_id: \"test-provider\".to_string(), \
       service_tier: None, approval_policy: \
       AskForApproval::Never, approva...";
      Act "cwd: test_path_buf(\"/home/user/project\").abs().into(), \
       runtime_workspace_roots: Vec::new(), \
       instruction_source_paths: Vec::new(), reasoning_effort: \
       Some(ReasoningEffor...";
      Act "chat.handle_thread_session(configured);";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"\");";
      Check "assert_eq!(chat.remote_image_urls(), vec![remote_url]);" ]

(* src/chatwidget/tests/composer_submission.rs:1655 *)
let enter_with_only_remote_images_does_not_submit_when_modal_is_active () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Setup "let configured = crate::session_state::ThreadSessionState \
       {";
      Act "read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None, default_environment_cwd: \
       None, daybreak_enabled: false, windows_sandbox_host: c...";
      Act "thread_name: None, model: \"test-model\".to_string(), \
       model_provider_id: \"test-provider\".to_string(), \
       service_tier: None, approval_policy: \
       AskForApproval::Never, approva...";
      Act "cwd: test_path_buf(\"/home/user/project\").abs().into(), \
       runtime_workspace_roots: Vec::new(), \
       instruction_source_paths: Vec::new(), reasoning_effort: \
       Some(ReasoningEffor...";
      Act "chat.handle_thread_session(configured);";
      Check "assert_eq!(chat.remote_image_urls(), vec![remote_url]);";
      Act "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/composer_submission.rs:1701 *)
let enter_with_only_remote_images_does_not_submit_when_input_disabled () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Setup "let configured = crate::session_state::ThreadSessionState \
       {";
      Act "read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None, default_environment_cwd: \
       None, daybreak_enabled: false, windows_sandbox_host: c...";
      Act "thread_name: None, model: \"test-model\".to_string(), \
       model_provider_id: \"test-provider\".to_string(), \
       service_tier: None, approval_policy: \
       AskForApproval::Never, approva...";
      Act "cwd: test_path_buf(\"/home/user/project\").abs().into(), \
       runtime_workspace_roots: Vec::new(), \
       instruction_source_paths: Vec::new(), reasoning_effort: \
       Some(ReasoningEffor...";
      Act "chat.handle_thread_session(configured);";
      Check "assert_eq!(chat.remote_image_urls(), vec![remote_url]);";
      Act "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/composer_submission.rs:1750 *)
let submission_prefers_selected_duplicate_skill_path () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Setup "let configured = crate::session_state::ThreadSessionState \
       {";
      Act "read_only_history: false, thread_settings_confirmed: true, \
       confirmed_permissions: None, default_environment_cwd: \
       None, daybreak_enabled: false, windows_sandbox_host: c...";
      Act "thread_name: None, model: \"test-model\".to_string(), \
       model_provider_id: \"test-provider\".to_string(), \
       service_tier: None, approval_policy: \
       AskForApproval::Never, approva...";
      Act "cwd: test_path_buf(\"/home/user/project\").abs().into(), \
       runtime_workspace_roots: Vec::new(), \
       instruction_source_paths: Vec::new(), reasoning_effort: \
       Some(ReasoningEffor...";
      Act "chat.handle_thread_session(configured);";
      Check "Op::UserTurn { items, .. } => items, other => \
       panic!(\"expected Op::UserTurn, got {other:?}\"),";
      Check "assert_eq!(selected_skill_paths, \
       vec![user_skill_path.to_path_buf()]);" ]

(* src/chatwidget/tests/composer_submission.rs:1840 *)
let plugin_mention_does_not_suppress_same_name_skill () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Act "chat.bottom_pane \
       .set_plugin_mentions(Some(vec![PluginCapabilitySummary { \
       config_name: \
       \"app-0123456789abcdef0123456789abcdef@test\".to_string(), \
       display_name: \"foo\".to_...";
      Act "app_connector_ids: Vec::new(), }]));";
      Setup "let skill_path = \
       test_path_buf(\"/tmp/foo/SKILL.md\").abs();";
      Check "panic!(\"expected Op::UserTurn\");";
      Check "assert_eq!( items, vec![ UserInput::Text { text: \
       format!(\"{link} $foo\"), text_elements: vec![ \
       TextElement::new((0..link.len()).into(), \
       Some(\"@foo\".into())).into(), ],";
      Check "assert_eq!(draft.text_elements.len(), \
       draft.mention_bindings.len());";
      Check "assert_eq!(selected, expected);" ]

(* src/chatwidget/tests/composer_submission.rs:1939 *)
let blocked_image_restore_preserves_mention_bindings () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let placeholder = \"[Image #1]\";";
      Setup "let text = format!(\"{placeholder} check $file\");";
      Setup "let text_elements = vec![TextElement::new( \
       (0..placeholder.len()).into(), \
       Some(placeholder.to_string()), )];";
      Setup "let local_images = vec![LocalImageAttachment { \
       placeholder: placeholder.to_string(), path: \
       PathBuf::from(\"/tmp/blocked.png\"), }];";
      Check "assert_eq!(chat.bottom_pane.composer_text(), text);";
      Check "assert_eq!(chat.bottom_pane.composer_text_elements(), \
       expected_elements);";
      Check "assert_eq!( chat.bottom_pane.composer_local_image_paths(), \
       vec![local_images[0].path.clone()],";
      Check "assert_eq!(chat.bottom_pane.take_mention_bindings(), \
       mention_bindings);";
      Check "assert!( warning.contains(\"does not support image \
       inputs\"), \"expected image warning, got: {warning:?}\"" ]

(* src/chatwidget/tests/composer_submission.rs:1994 *)
let blocked_image_restore_with_remote_images_keeps_local_placeholder_mapping () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let first_placeholder = \"[Image #2]\";";
      Setup "let second_placeholder = \"[Image #3]\";";
      Setup "let text = format!(\"{first_placeholder} \
       first\\n{second_placeholder} second\");";
      Setup "let second_start = \
       text.find(second_placeholder).expect(\"second \
       placeholder\");";
      Setup "let text_elements = vec![ TextElement::new( \
       (0..first_placeholder.len()).into(), \
       Some(first_placeholder.to_string()), ), TextElement::new( \
       (second_start..second_start...";
      Check "assert_eq!(chat.bottom_pane.composer_text(), text);";
      Check "assert_eq!(chat.bottom_pane.composer_text_elements(), \
       text_elements);";
      Check "assert_eq!(chat.bottom_pane.composer_local_images(), \
       local_images);";
      Check "assert_eq!(chat.remote_image_urls(), remote_image_urls);" ]

(* src/chatwidget/tests/composer_submission.rs:2038 *)
let draft_handoffs_preserve_literal_and_shell_bang () =
  scenario
    [ Setup "for text in [ \"!echo literal\", \"!echo literal\\nsecond \
       line\", \" !echo literal\", ] {";
      Setup "let (mut source, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "source.bottom_pane.insert_str(&format!(\"x{text}\"));";
      Check "assert_eq!(draft.text, text);";
      Check "assert_eq!(draft.command_prefix, \
       Some(CommandPrefixHandling::NO_SHELL));";
      Check "assert!(source.cloud_submission_pending());";
      Check "assert_eq!(chat.bottom_pane.composer_draft_snapshot(), \
       draft);";
      Check "assert_eq!(draft.command_prefix, \
       Some(CommandPrefixHandling::default()));";
      Check "assert!(!source.cloud_submission_pending());";
      Check "assert_matches!(ops.try_recv(), Ok(Op::RunUserShellCommand \
       { command }) if command == \"pwd\");" ]

(* src/chatwidget/tests/composer_submission.rs:2096 *)
let startup_draft_handoff_preserves_cursor_and_large_paste () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let paste = \"x\".repeat(/*n*/ 1_001);";
      Act "chat.bottom_pane.handle_paste(paste);";
      Act "chat.bottom_pane.insert_str(\" tail\");";
      Act "chat.bottom_pane.set_composer_cursor(/*cursor*/ 0);";
      Setup "let startup_draft = \
       chat.bottom_pane.composer_draft_snapshot();";
      Act "chat.bottom_pane .set_composer_text(String::new(), \
       Vec::new(), Vec::new());";
      Check "assert_eq!(chat.bottom_pane.composer_draft_snapshot(), \
       startup_draft);";
      Check "assert!(chat.bottom_pane.composer_is_empty());";
      Check "assert_eq!(restored, startup_draft);" ]

(* src/chatwidget/tests/composer_submission.rs:2118 *)
let startup_draft_handoff_merges_existing_prompt_images_and_large_pastes () =
  scenario
    [ Setup "let (mut startup_chat, _startup_rx, _startup_op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let startup_paste = \"x\".repeat(/*n*/ 1_001);";
      Act "startup_chat.bottom_pane.handle_paste(startup_paste.clone());";
      Act "startup_chat.bottom_pane.insert_str(\" startup draft\");";
      Act "startup_chat.bottom_pane.set_composer_cursor(/*cursor*/ \
       0);";
      Setup "let startup_draft = \
       startup_chat.bottom_pane.composer_draft_snapshot();";
      Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Check "assert_eq!( ( restored.text, restored.cursor, \
       restored.pending_pastes, restored.local_images, ), ( \
       format!( \"{}\\n{existing_placeholder} #2 startup draft\", \
       existing_dra...";
      Check "assert_eq!(undone, existing_draft);";
      Check "assert_eq!(redone, merged);" ]

(* src/chatwidget/tests/composer_submission.rs:2183 *)
let startup_draft_handoff_rebases_cursor_around_colliding_large_pastes () =
  scenario
    [ Setup "for (cursor_marker, expected_added_bytes) in [(\"é\", 0), \
       (\" 中 \", 3), (\" tail\", 6)] {";
      Setup "let (mut startup_chat, _startup_rx, _startup_op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "startup_chat.bottom_pane.insert_str(\"é\");";
      Act "startup_chat .bottom_pane .handle_paste(\"x\".repeat(/*n*/ \
       1_001));";
      Act "startup_chat.bottom_pane.insert_str(\" 中 \");";
      Act "startup_chat .bottom_pane .handle_paste(\"y\".repeat(/*n*/ \
       1_002));";
      Act "startup_chat.bottom_pane.insert_str(\" tail\");";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \
       expected_text);";
      Check "assert_eq!(chat.bottom_pane.composer_cursor(), \
       expected_cursor);";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \
       expected_edited_text);" ]

(* src/chatwidget/tests/composer_submission.rs:2228 *)
let startup_draft_handoff_preserves_cleared_history_across_session_configuration () =
  scenario
    [ Setup "for configure_before_restore in [false, true] {";
      Setup "let (mut startup_chat, _startup_rx, _startup_op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "for text in [\"first startup draft\", \"second startup \
       draft\"] {";
      Act "startup_chat .bottom_pane \
       .set_composer_text(text.to_string(), Vec::new(), \
       Vec::new());";
      Act "startup_chat.bottom_pane.on_ctrl_c();";
      Setup "let paste = \"x\".repeat(/*n*/ 1_001);";
      Check "assert!(pending_draft.is_none());";
      Check "assert!(chat.bottom_pane.composer_is_empty());";
      Check "assert_eq!( ( restored.text, restored.text_elements, \
       restored.pending_pastes ), ( placeholder.clone(), \
       vec![TextElement::new( (0..placeholder.len()).into(), \
       Some(place...";
      Check "assert_eq!(chat.bottom_pane.composer_text(), expected);" ]

(* src/chatwidget/tests/composer_submission.rs:2290 *)
let startup_draft_handoff_keeps_vim_insert_mode_for_nonempty_drafts () =
  scenario
    [ Setup "for (text, expected) in [(\"draft\", \"draftx\"), (\"\", \
       \"\")] {";
      Setup "let (mut startup_chat, _startup_rx, _startup_op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "startup_chat.bottom_pane.insert_str(text);";
      Setup "let startup_draft = \
       startup_chat.bottom_pane.composer_draft_snapshot();";
      Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.tui.vim_mode_default = true;";
      Act "chat.bottom_pane.set_vim_enabled(/*enabled*/ true);";
      Act "chat.restore_startup_draft(startup_draft);";
      Act "chat.bottom_pane \
       .handle_key_event(KeyEvent::new(KeyCode::Char('x'), \
       KeyModifiers::NONE));";
      Check "assert_eq!(chat.bottom_pane.composer_text(), expected);" ]

(* src/chatwidget/tests/composer_submission.rs:2311 *)
let startup_draft_handoff_syncs_file_search_with_restored_interior_cursor () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let text = \"inspect @src before continuing\";";
      Setup "let cursor = text.find(\" before\").expect(\"file token \
       has trailing text\");";
      Act "chat.bottom_pane .set_composer_text(text.to_string(), \
       Vec::new(), Vec::new());";
      Act "chat.bottom_pane.set_composer_cursor(cursor);";
      Setup "let startup_draft = \
       chat.bottom_pane.composer_draft_snapshot();";
      Act "chat.bottom_pane .set_composer_text(String::new(), \
       Vec::new(), Vec::new());";
      Check "assert_eq!(chat.bottom_pane.composer_draft_snapshot(), \
       startup_draft);";
      Check "assert!(!chat.bottom_pane.no_modal_or_popup_active());";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, \
       AppEvent::StartFileSearch(query) if query == \"src\"))" ]

(* src/chatwidget/tests/composer_submission.rs:2334 *)
let startup_draft_file_search_waits_for_protected_view_and_enabled_input () =
  scenario
    [ Setup "let (mut startup_chat, _startup_rx, _startup_op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "startup_chat .bottom_pane .set_composer_text(\"inspect \
       @src\".to_string(), Vec::new(), Vec::new());";
      Setup "let mut pending_draft = \
       Some(startup_chat.bottom_pane.composer_draft_snapshot());";
      Check "assert!(chat.has_active_view());";
      Check "assert!(pending_draft.is_some());";
      Check "assert!(rx.try_recv().is_err());";
      Check "assert!(!chat.has_active_view());";
      Check "assert!(pending_draft.is_some());";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) \
       .all(|event| !matches!(event, \
       AppEvent::StartFileSearch(_)))";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, \
       AppEvent::StartFileSearch(query) if query == \"src\"))" ]

(* src/chatwidget/tests/composer_submission.rs:2374 *)
let queued_restore_with_remote_images_keeps_local_placeholder_mapping () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let first_placeholder = \"[Image #2]\";";
      Setup "let second_placeholder = \"[Image #3]\";";
      Setup "let text = format!(\"{first_placeholder} \
       first\\n{second_placeholder} second\");";
      Setup "let second_start = \
       text.find(second_placeholder).expect(\"second \
       placeholder\");";
      Check "assert_eq!(chat.bottom_pane.composer_text(), text);";
      Check "assert_eq!(chat.bottom_pane.composer_cursor(), \
       text.len());";
      Check "assert_eq!(chat.bottom_pane.composer_text_elements(), \
       text_elements);";
      Check "assert_eq!(chat.bottom_pane.composer_local_images(), \
       local_images);";
      Check "assert_eq!(chat.remote_image_urls(), remote_image_urls);" ]

(* src/chatwidget/tests/composer_submission.rs:2419 *)
let restored_message_preserves_existing_composer_draft_and_attachments () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let retry_image = PathBuf::from(\"/tmp/retry.png\");";
      Setup "let draft_image = PathBuf::from(\"/tmp/draft.png\");";
      Setup "let paste_placeholder = \"[Pasted Content 5 chars]\";";
      Setup "let draft_text = format!(\"[Image #1] {paste_placeholder} \
       draft\");";
      Act "chat.bottom_pane.set_composer_text( draft_text, \
       vec![TextElement::new( (0..\"[Image #1]\".len()).into(), \
       Some(\"[Image #1]\".to_string()), )], \
       vec![draft_image.clone()],";
      Act "chat.bottom_pane \
       .set_composer_pending_pastes(vec![(paste_placeholder.to_string(), \
       \"hello\".to_string())]);";
      Check "assert_eq!( chat.bottom_pane.composer_text(), \
       format!(\"[Image #1] retry prompt\\n[Image #2] \
       {paste_placeholder} draft\")";
      Check "assert_eq!( chat.bottom_pane.composer_local_image_paths(), \
       vec![retry_image, draft_image]";
      Check "assert_eq!( chat.bottom_pane.composer_pending_pastes(), \
       vec![(paste_placeholder.to_string(), \
       \"hello\".to_string())]" ]

(* src/chatwidget/tests/composer_submission.rs:2465 *)
let interrupted_turn_restore_keeps_active_mode_for_resubmission () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::plan_mask(chat.model_catalog.as_ref()) \
       .expect(\"expected plan collaboration mode\");";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"Implement \
       the plan.\");";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       expected_mode);";
      Check "collaboration_mode: Some(CollaborationMode { mode, .. }), \
       .. } => assert_eq!(mode, expected_mode), other => {";
      Check "panic!(\"expected Op::UserTurn with active mode, got \
       {other:?}\")";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       expected_mode);" ]

(* src/chatwidget/tests/composer_submission.rs:2511 *)
let remap_placeholders_uses_attachment_labels () =
  scenario
    [ Setup "let placeholder_one = \"[Image #1]\";";
      Setup "let placeholder_two = \"[Image #2]\";";
      Setup "let text = format!(\"{placeholder_two} before \
       {placeholder_one}\");";
      Setup "let elements = vec![ TextElement::new( \
       (0..placeholder_two.len()).into(), \
       Some(placeholder_two.to_string()), ), TextElement::new( \
       (\"[Image #2] before \".len()..\"[Image...";
      Setup "let attachments = vec![ LocalImageAttachment { \
       placeholder: placeholder_one.to_string(), path: \
       PathBuf::from(\"/tmp/one.png\"),";
      Act "LocalImageAttachment {";
      Check "assert_eq!(remapped.text, \"[Image #4] before [Image \
       #3]\");";
      Check "assert_eq!( remapped.text_elements, vec![ \
       TextElement::new( (0..\"[Image #4]\".len()).into(), \
       Some(\"[Image #4]\".to_string()), ), TextElement::new( \
       (\"[Image #4] before \"....";
      Check "assert_eq!( remapped.local_images, vec![ \
       LocalImageAttachment { placeholder: \"[Image \
       #3]\".to_string(), path: PathBuf::from(\"/tmp/one.png\"),";
      Check "assert_eq!( remapped.remote_image_urls, \
       vec![Arc::<str>::from(\"https://example.com/a.png\")]" ]

(* src/chatwidget/tests/composer_submission.rs:2580 *)
let remap_placeholders_uses_byte_ranges_when_placeholder_missing () =
  scenario
    [ Setup "let placeholder_one = \"[Image #1]\";";
      Setup "let placeholder_two = \"[Image #2]\";";
      Setup "let text = format!(\"{placeholder_two} before \
       {placeholder_one}\");";
      Setup "let elements = vec![ \
       TextElement::new((0..placeholder_two.len()).into(), \
       /*placeholder*/ None), TextElement::new( (\"[Image #2] \
       before \".len()..\"[Image #2] before [Imag...";
      Setup "let attachments = vec![ LocalImageAttachment { \
       placeholder: placeholder_one.to_string(), path: \
       PathBuf::from(\"/tmp/one.png\"),";
      Act "LocalImageAttachment {";
      Check "assert_eq!(remapped.text, \"[Image #4] before [Image \
       #3]\");";
      Check "assert_eq!( remapped.text_elements, vec![ \
       TextElement::new( (0..\"[Image #4]\".len()).into(), \
       Some(\"[Image #4]\".to_string()), ), TextElement::new( \
       (\"[Image #4] before \"....";
      Check "assert_eq!( remapped.local_images, vec![ \
       LocalImageAttachment { placeholder: \"[Image \
       #3]\".to_string(), path: PathBuf::from(\"/tmp/one.png\"),";
      Act "]" ]

(* src/chatwidget/tests/composer_submission.rs:2642 *)
let empty_enter_during_task_does_not_queue () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());" ]

(* src/chatwidget/tests/composer_submission.rs:2655 *)
let interrupted_history () =
  scenario
    [ Setup "let mut saw_prompt = false;";
      Setup "let mut history = Vec::new();";
      Setup "while let Ok(event) = rx.try_recv() {";
      Act "if let AppEvent::InsertHistoryCell(cell) = event {";
      Act "if let Some(cell) = \
       cell.as_any().downcast_ref::<UserHistoryCell>() {";
      Check "assert_eq!(cell.message, prompt);";
      Act "saw_prompt = true;";
      Act "history.push(lines_to_single_string(&cell.display_lines(/*width*/ \
       80)));";
      Check "assert!( history.contains(\"Conversation interrupted\"), \
       \"expected normal interruption notice, got {history:?}\"";
      Act "(saw_prompt, history)" ]

(* src/chatwidget/tests/composer_submission.rs:2679 *)
let output_free_esc_interrupt_keeps_prompt_and_opens_blank_composer () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let prompt = \"revise this prompt\";";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.submit_user_message(UserMessage::from(prompt));";
      Check "assert_matches!(next_submit_op(&mut op_rx), Op::UserTurn { \
       .. });";
      Check "assert!(chat.bottom_pane.should_interrupt_running_task(esc));";
      Check "assert_eq!(cell.message, prompt);";
      Check "Err(error) => panic!(\"expected Esc interrupt command, got \
       {error:?}\"),";
      Check "assert!(saw_prompt || prompt_after_interrupt);";
      Check "assert!(chat.bottom_pane.composer_is_empty());" ]

(* src/chatwidget/tests/composer_submission.rs:2715 *)
let output_free_ctrl_c_interrupt_keeps_prompt_and_opens_blank_composer () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let prompt = \"revise this prompt\";";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.submit_user_message(UserMessage::from(prompt));";
      Check "assert_matches!(next_submit_op(&mut op_rx), Op::UserTurn { \
       .. });";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), \
       KeyModifiers::CONTROL));";
      Check "assert!(saw_prompt);";
      Check "assert!(chat.bottom_pane.composer_is_empty());";
      Snapshot "insta::assert_snapshot!( \
       \"output_free_ctrl_c_interrupt_keeps_prompt_and_blank_composer\", \
       format!( \
       \"history:\\n{interrupted_history}\\ncomposer:\\n{}\", \
       chat.bottom_pane.co..." ]

(* src/chatwidget/tests/composer_submission.rs:2741 *)
let pending_steer_esc_does_not_steal_vim_insert_escape () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let esc = KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE);";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Check "assert!(chat.should_handle_vim_insert_escape(esc));";
      Check "assert!(!chat.should_handle_vim_insert_escape(esc));";
      Check "assert_eq!(chat.input_queue.pending_steers.len(), 1);";
      Check "assert!(!chat.input_queue.submit_pending_steers_after_interrupt);";
      Check "assert!(op_rx.try_recv().is_err());";
      Check "other => panic!(\"expected Op::Interrupt, got \
       {other:?}\"),";
      Check "assert!(chat.input_queue.submit_pending_steers_after_interrupt);" ]

(* src/chatwidget/tests/composer_submission.rs:2770 *)
let pending_steer_interrupt_uses_remapped_binding () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "keymap.chat.interrupt_turn = \
       vec![crate::key_hint::plain(KeyCode::F(12))];";
      Act "chat.chat_keymap = keymap.chat.clone();";
      Act "chat.bottom_pane.set_keymap_bindings(&keymap);";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Check "assert!(!chat.input_queue.submit_pending_steers_after_interrupt);";
      Check "assert!(op_rx.try_recv().is_err());";
      Check "other => panic!(\"expected Op::Interrupt, got \
       {other:?}\"),";
      Check "assert!(chat.input_queue.submit_pending_steers_after_interrupt);" ]

(* src/chatwidget/tests/composer_submission.rs:2796 *)
let interrupted_reopened_steer_keeps_its_receipt_while_parked () =
  scenario
    [ Setup "for newer in [false, true] {";
      Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let id = ThreadId::new();";
      Act "chat.thread_id = Some(id);";
      Act "chat.thread_params_mode = crate::ThreadParamsMode::Cloud;";
      Check "assert_eq!( \
       chat.input_queue.submit_pending_steers_after_interrupt, \
       newer";
      Check "assert_eq!(chat.maybe_send_next_queued_input(), newer);";
      Check "assert_matches!(next_submit_op(&mut ops), Op::UserTurn { \
       items, .. } if matches!(items.as_slice(), [UserInput::Text \
       { text, .. }] if text == \"new steer\"));";
      Check "assert_eq!(chat.composer_text_with_pending(), \"draft\");";
      Check "assert!(chat.queued_user_message_texts().is_empty());" ]

(* src/chatwidget/tests/composer_submission.rs:2845 *)
let cloud_interrupt_retries_only_the_discarded_steer_after_handoff () =
  scenario
    [ Setup "for receipt in [ \"absent\", \"interrupt after \
       reconnect\", \"remote interrupt after reconnect\", \"saved \
       after reconnect\", \"saved\", \"held\", \"merged\", \"one \
       held\", \"legacy sav...";
      Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.input_queue.pending_steers.push_back(PendingSteer { \
       client_id: \"steer-1\".into(), admitted_turn_id: match \
       receipt { \"other turn\" => Some(\"turn-2\".into()), \
       \"unknown...";
      Check "assert!(chat.needs_cloud_receipt_scan());";
      Check "assert_eq!(chat.queued_user_message_texts(), [\"change \
       direction\"]);";
      Check "assert_matches!(next_submit_op(&mut ops), Op::UserTurn { \
       items, .. } if matches!(items.as_slice(), [UserInput::Text \
       { text, .. }] if text == expected));";
      Check "assert_eq!(chat.queued_user_message_texts(), [\"change \
       direction\"]);";
      Check "assert!(chat.queued_user_message_texts().is_empty(), \
       \"{receipt}\");" ]

(* src/chatwidget/tests/composer_submission.rs:2981 *)
let cloud_follow_up_returns_to_draft_when_either_interrupt_succeeds () =
  scenario
    [ Setup "for interrupted in [\"first\", \"second\"] {";
      Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.thread_stream_disconnected = true;";
      Act "chat.queue_user_message(\"before both \
       interrupts\".to_owned().into());";
      Setup "let mut turns = Vec::new();";
      Check "assert_eq!(chat.composer_text_with_pending(), \"before \
       both interrupts\");";
      Check "assert_eq!(chat.queued_user_message_texts(), [\"after both \
       interrupts\"]);";
      Check "assert!(chat.input_queue.recovered_queue);";
      Act "assert_no_submit_op(&mut ops);" ]

(* src/chatwidget/tests/composer_submission.rs:3016 *)
let rejected_cloud_follow_up_keeps_the_new_draft_separate () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_params_mode = crate::ThreadParamsMode::Cloud;";
      Act "chat.input_queue.pending_user_message_client_id = \
       Some(\"A\".into());";
      Check "assert_eq!(chat.composer_draft_snapshot(), before);";
      Check "assert_eq!(chat.queued_user_message_texts(), \
       [\"!first\"]);";
      Check "assert_eq!(queued.delivery, MessageDelivery::Unsent);";
      Check "assert!(queued.has_literal_prefix_on_recall());";
      Check "assert!(chat.input_queue.recovered_queue);";
      Check "assert!(!chat.maybe_send_next_queued_input());";
      Check "assert!(chat.capture_thread_input_state().unwrap().recovered_queue);" ]

(* src/chatwidget/tests/composer_submission.rs:3043 *)
let resumed_steers_reconcile_by_client_id_and_hold_unmatched_admissions () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.input_queue.pending_steers = VecDeque::from([ \
       PendingSteer { client_id: \"confirmed\".into(), \
       admitted_turn_id: Some(\"finished\".into()), \
       ..pending_steer(\"same text\")";
      Check "assert_eq!( chat.queued_user_message_texts(), vec![\"same \
       text\", \"next draft\"]";
      Check "assert_eq!( \
       chat.input_queue.queued_user_messages[0].delivery, \
       MessageDelivery::Unconfirmed(Some(\"unmatched\".into()))";
      Check "assert!(!chat.maybe_send_next_queued_input());";
      Check "assert_eq!(chat.input_queue.pending_steers.len(), 2);";
      Check "assert_eq!(queued, [\"same text\", \"next draft\"]);";
      Check "assert!(chat.input_queue.has_unconfirmed_messages());";
      Check "assert_eq!(chat.composer_text_with_pending(), \"next \
       draft\");" ]

(* src/chatwidget/tests/composer_submission.rs:3137 *)
let restore_thread_input_state_applies_running_state_policy () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::PreventIdleSleep, \
       /*enabled*/ true);";
      Check "assert!(chat.turn_lifecycle.agent_turn_running);";
      Check "assert!(chat.turn_lifecycle.sleep_inhibitor.is_turn_running());";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Check "assert!(chat.input_queue.user_turn_pending_start);";
      Check "assert!(chat.input_queue.submit_pending_steers_after_interrupt);";
      Check "assert!(captured_input_state.submit_pending_steers_after_interrupt);";
      Check "assert_eq!(chat.safety_buffering_prompt, None);" ]

(* src/chatwidget/tests/composer_submission.rs:3278 *)
let default_shortcuts_edit_most_recent_queued_message () =
  scenario
    [ Setup "for key in [ KeyEvent::new(KeyCode::Left, \
       KeyModifiers::SHIFT), KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT), ] {";
      Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Setup "for message in [\"first queued\", \"second queued\"] {";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(message.to_string()).into());";
      Act "chat.refresh_pending_input_preview();";
      Act "chat.handle_key_event(key);";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"second \
       queued\");";
      Check "assert_eq!(chat.queued_user_message_texts(), vec![\"first \
       queued\"]);" ]

(* src/chatwidget/tests/composer_submission.rs:3300 *)
let unbound_queued_message_edit_does_not_fall_back_to_alt_up () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut config = \
       codex_config::types::TuiKeymap::default();";
      Act "config.chat.edit_queued_message = \
       Some(codex_config::types::KeybindingsSpec::Many(Vec::new()));";
      Setup "let keymap = \
       RuntimeKeymap::from_config(&config).expect(\"valid unbound \
       queued edit\");";
      Act "chat.apply_keymap_update(config, &keymap);";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"queued\".to_string()).into());";
      Check "assert!(!render_bottom_popup(&chat, /*width*/ \
       100).contains(\"edit last queued message\"));";
      Check "assert!(chat.bottom_pane.composer_text().is_empty());";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), \
       1);" ]

(* src/chatwidget/tests/composer_submission.rs:3321 *)
let queued_message_edit_hint_displays_configured_chords () =
  scenario
    [ Act "use codex_config::types::KeybindingSpec;";
      Act "use codex_config::types::KeybindingsSpec;";
      Act "use codex_config::types::TuiKeymap;";
      Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.chat.edit_queued_message = \
       Some(KeybindingsSpec::One(KeybindingSpec( \"ctrl-x \
       up\".to_string(), )));";
      Setup "let keymap = \
       RuntimeKeymap::from_config(&config).expect(\"valid queued \
       edit chord\");";
      Act "chat.apply_keymap_update(config, &keymap);";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"queued\".to_string()).into());";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       100).contains(&format!( \"{} edit last queued message\", \
       hint.display_label() )));" ]

(* src/chatwidget/tests/composer_submission.rs:3352 *)
let enqueueing_history_prompt_multiple_times_is_stable () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.bottom_pane .set_composer_text(\"repeat \
       me\".to_string(), Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Setup "for _ in 0..3 {";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::NONE));";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"repeat \
       me\");";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), \
       3);";
      Check "assert_eq!(message.text, \"repeat me\");" ]

(* src/chatwidget/tests/composer_submission.rs:3380 *)
let submit_user_message_ignores_inaccessible_app_mentions_from_bindings () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.config .features .enable(Feature::Apps) \
       .expect(\"test config should allow feature update\");";
      Act "chat.on_connectors_loaded( Ok(ConnectorsSnapshot { \
       connectors: vec![AppInfo { id: \
       \"arabica_uae\".to_string(), name: \"% Arabica \
       UAE\".to_string(), description: Some(\"Dire...";
      Act "distribution_channel: None, branding: None, app_metadata: \
       None, labels: None, install_url: \
       Some(\"https://example.test/arabica\".to_string()), \
       is_accessible: false, is_e...";
      Act "chat.submit_user_message(UserMessage { text: \
       \"$arabica-uae\".to_string(), local_images: Vec::new(), \
       remote_image_urls: Vec::new(), text_elements: Vec::new(), \
       mention_bi...";
      Act "}], });";
      Check "Op::UserTurn { items, .. } => items, other => \
       panic!(\"expected Op::UserTurn, got {other:?}\"),";
      Check "assert_eq!( items, vec![UserInput::Text { text: \
       \"$arabica-uae\".to_string(), text_elements: Vec::new(), \
       }]" ]

(* src/chatwidget/tests/composer_submission.rs:3438 *)
let user_message_display_from_inputs_matches_flattened_user_message_shape () =
  scenario
    [ Setup "let local_image = PathBuf::from(\"/tmp/local.png\");";
      Setup "let rendered = \
       ChatWidget::user_message_display_from_inputs(&[ \
       UserInput::Text { text: \"hello \".to_string(), \
       text_elements: vec![TextElement::new((0..5).into(), \
       /*plac...";
      Act "UserInput::Image {";
      Act "image: ImageReference::Inline {";
      Act "url: Arc::from(\"https://example.com/remote.png\"),";
      Act "detail: None,";
      Act "UserInput::LocalImage {";
      Act "path: local_image.clone(), detail: None,";
      Check "assert_eq!( rendered, \
       ChatWidget::user_message_display_from_parts( \"hello \
       world\".to_string(), vec![ TextElement::new((0..5).into(), \
       Some(\"hello\".to_string())), TextEle...";
      Act ")" ]

(* src/chatwidget/tests/composer_submission.rs:3484 *)
let user_message_display_from_inputs_hides_prompt_context () =
  scenario
    [ Setup "let raw_message = \"# Context from my IDE setup:\\n\\n## \
       Active file: src/lib.rs\\n\\n## My request for \
       Codex:\\nAsk $figma\";";
      Setup "let mention_start = \
       raw_message.find(\"$figma\").expect(\"mention in raw \
       message\");";
      Setup "let rendered = \
       ChatWidget::user_message_display_from_inputs(&[UserInput::Text \
       { text: raw_message.to_string(), text_elements: vec![ \
       TextElement::new( (mention_start..m...";
      Check "assert_eq!( rendered, \
       ChatWidget::user_message_display_from_parts( \"Ask \
       $figma\".to_string(), \
       vec![TextElement::new((4..10).into(), \
       Some(\"$figma\".to_string()))], Vec::n..." ]

(* src/chatwidget/tests/composer_submission.rs:3510 *)
let task_and_plugin_mentions_with_same_name_keep_prompt_order () =
  scenario
    [ Setup "let task = \"[@same](thread://task-123)\";";
      Setup "let items = [ UserInput::Text { text: format!(\"{task} \
       @same\"), text_elements: [0..task.len(), task.len() + \
       1..task.len() + 6] .into_iter() .map(|range| \
       TextElement::ne...";
      Act "UserInput::Mention {";
      Check "assert_eq!( mention_bindings_from_user_inputs(&items), \
       [\"thread://task-123\", \"plugin://same@test\"].map(|path| \
       MentionBinding { sigil: '@', mention: \
       \"same\".to_string(),...";
      Check "assert_eq!( \
       mention_bindings_from_user_inputs(&split_items), \
       mention_bindings_from_user_inputs(&items)";
      Check "assert_eq!( \
       ChatWidget::user_message_display_from_inputs(&replay).message, \
       \"@same @same\"";
      Check "assert_eq!( recalled_mentions(&replay), ( \
       vec![MentionBinding { sigil: '@', mention: \
       \"same\".into(), path: \"thread://task-123\".into(), }], \
       vec![TextElement::new((6..11)...";
      Check "assert_eq!( recalled_mentions(&ambiguous), ( \
       vec![MentionBinding { sigil: '@', mention: \
       \"same\".into(), path: \"plugin://other@test\".into(), }], \
       vec![TextElement::new((1...";
      Check "assert_eq!( \
       mention_bindings_from_user_inputs(&linked_items), [ ('@', \
       \"same\", \"thread://task-123\"), ('@', \"same\", \
       \"thread://task-456\"), ('@', \"same\", \
       \"plugin://plugins...";
      Act "sigil, mention: mention.into(), path: path.into() })" ]

(* src/chatwidget/tests/composer_submission.rs:3642 *)
let task_mention_submission_and_transcript_preserve_the_visible_title () =
  scenario
    [ Act "use crate::ThreadParamsMode;";
      Setup "let mut local_transcript = None;";
      Setup "let local = \"thread://task-123\";";
      Setup "let cloud = \"thread://cloud/task-123\";";
      Check "panic!(\"expected user turn\");";
      Check "assert!(matches!(items.as_slice(), [UserInput::Text { \
       text, .. }] if text == \"Inspect @Review database \
       migration\"));";
      Check "assert!(matches!(items.as_slice(), [UserInput::Text { \
       text, .. }] if text.contains(\"MUST call `read_thread`\") \
       && text.contains(\"\\\"threadId\\\":\\\"task-123\\\"\") && \
       text.end...";
      Check "assert_eq!( mention_bindings_from_user_inputs(&items), if \
       path == cloud { Vec::new() } else { vec![MentionBinding { \
       sigil: '@', mention: title.to_string(), path: path....";
      Check "assert_eq!(Some(rendered), local_transcript);";
      Act "local_transcript = Some(rendered);" ]

(* src/chatwidget/tests/composer_submission.rs:3718 *)
let switching_task_hosts_keeps_only_the_supported_reference_at_its_original_position () =
  scenario
    [ Act "use crate::ThreadParamsMode;";
      Setup "let cloud_id = ThreadId::new();";
      Setup "let cloud = format!(\"thread://cloud/{cloud_id}\");";
      Check "panic!(\"expected user turn\");";
      Check "panic!(\"expected only a text input\");";
      Check "assert!(wire.ends_with(&expected), \"{wire}\");";
      Check "assert!( \
       codex_skills::extract_tool_mentions_with_sigil(wire, '@') \
       .paths() .all(|path| !path.starts_with(\"plugin://\"))";
      Check "panic!(\"expected only the supported reference\");";
      Check "assert_eq!( \
       &wire[element.byte_range.start..element.byte_range.end], \
       format!(\"[@Match]({second})\")";
      Check "assert_eq!( history.mentions, [LinkedMention { sigil: '@', \
       mention: \"Match\".into(), path: local.into() }]" ]

(* src/chatwidget/tests/composer_submission.rs:3833 *)
let committed_user_message_with_hidden_prompt_context_renders_local_images () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let local_image = \
       PathBuf::from(\"/tmp/context-image.png\");";
      Setup "let raw_message = \"# Context from my IDE setup:\\n\\n## \
       Active file: src/lib.rs\\n\\n## My request for \
       Codex:\\n\";";
      Act "complete_user_message_for_inputs( &mut chat, \"user-1\", \
       vec![ UserInput::Text { text: raw_message.to_string(), \
       text_elements: Vec::new(),";
      Act "UserInput::LocalImage {";
      Act "path: local_image.clone(), detail: None,";
      Act "],";
      Setup "let mut user_cell = None;";
      Check "assert_eq!(message, \"\");";
      Check "assert_eq!(local_images, vec![local_image]);" ]

(* src/chatwidget/tests/composer_submission.rs:3870 *)
let interrupt_restores_queued_messages_into_composer () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"first \
       queued\".to_string()).into());";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"second \
       queued\".to_string()).into());";
      Act "chat.input_queue.recovered_queue = true;";
      Check "assert_eq!( chat.bottom_pane.composer_text(), \"first \
       queued\\nsecond queued\"";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Check "assert!(!chat.input_queue.recovered_queue);";
      Check "assert!( op_rx.try_recv().is_err(), \"unexpected outbound \
       op after interrupt\"";
      Setup "let _ = drain_insert_history(&mut rx);" ]

(* src/chatwidget/tests/composer_submission.rs:3908 *)
let interrupt_prepends_queued_messages_before_existing_composer_text () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.bottom_pane .set_composer_text(\"current \
       draft\".to_string(), Vec::new(), Vec::new());";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"first \
       queued\".to_string()).into());";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"second \
       queued\".to_string()).into());";
      Act "chat.refresh_pending_input_preview();";
      Check "assert_eq!( chat.bottom_pane.composer_text(), \"first \
       queued\\nsecond queued\\ncurrent draft\"";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Check "assert!( op_rx.try_recv().is_err(), \"unexpected outbound \
       op after interrupt\"";
      Setup "let _ = drain_insert_history(&mut rx);" ]

(* src/chatwidget/tests/composer_submission.rs:3939 *)
let reconnect_resumes_unsent_input_and_reconciles_confirmed_submissions () =
  scenario
    [ Setup "for pending_start in [false, true] {";
      Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Check "assert_eq!(saved_source, UserMessageSource::Prompt);";
      Check "assert!(restored.turn_lifecycle.agent_turn_running);";
      Check "assert!(restored.input_queue.pending_steers.is_empty());";
      Check "assert!(!restored.input_queue.submit_pending_steers_after_interrupt);";
      Check "assert_eq!(restored.maybe_send_next_queued_input(), \
       confirmed);";
      Check "assert_matches!(next_submit_op(&mut ops), Op::UserTurn { \
       items, .. } if items == vec![UserInput::Text { text: \
       \"follow-up\".into(), text_elements: Vec::new(), }]);";
      Act "input = restored.capture_thread_input_state();" ]

(* src/chatwidget/tests/composer_submission.rs:4047 *)
let reconnect_keeps_queue_paused_after_pending_compact () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.prepare_local_op_submission(&AppCommand::Compact);";
      Act "chat.queue_user_message(\"follow-up\".into());";
      Act "chat.pause_for_disconnect();";
      Setup "let mut input = chat.capture_thread_input_state();";
      Act "input.as_mut().unwrap().reconnect_pending = true;";
      Check "assert!(!chat.maybe_send_next_queued_input());";
      Check "assert_eq!(chat.queued_user_message_texts(), \
       vec![\"follow-up\"]);";
      Act "assert_no_submit_op(&mut ops);" ]

(* src/chatwidget/tests/composer_submission.rs:4064 *)
let image_submission_is_portable_for_new_turns_and_steers () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let path = dir.path().join(\"image.png\");";
      Setup "let pixels = image::RgbImage::from_pixel( /*width*/ 3000, \
       /*height*/ 2, image::Rgb([12, 34, 56]),";
      Check "assert!( \
       chat.submit_user_message_with_shell_escape_policy( \
       message, ShellEscapePolicy::Disallow ) .is_none()";
      Check "panic!(\"local image must be portable on the wire\");";
      Check "assert_eq!( \
       (image::load_from_memory(&bytes).unwrap().to_rgb8(), \
       detail), (pixels.clone(), &None)";
      Check "assert_eq!(rendered.len(), 1);";
      Check "assert!(chat.input_queue.pending_steers.is_empty());";
      Check "assert_eq!(replayed, rendered);";
      Act "drain_insert_history(&mut rx);" ]

(* src/chatwidget/tests/composer_submission.rs:4211 *)
let image_preparation_failure_restores_full_input_without_submitting () =
  scenario
    [ Setup "for (running, oversized) in [(false, false), (true, \
       false), (false, true)] {";
      Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Check "assert!( op_rx.try_recv().is_err(), \"preparation failure \
       must not emit an operation\"";
      Check "assert_eq!( ( restored.text, restored.text_elements, \
       restored.local_images, restored.remote_image_urls, \
       restored.mention_bindings ), ( draft.text, \
       draft.text_elements,...";
      Check "assert_eq!(chat.turn_lifecycle.agent_turn_running, \
       running);";
      Check "assert!(!chat.input_queue.user_turn_pending_start);";
      Check "assert_eq!(chat.input_queue.pending_steers, \
       pending_steers);";
      Check "assert!(drain_insert_history(&mut \
       rx).iter().flatten().any(|line| { \
       line.to_string().contains(if oversized { \"32 MiB\" } else \
       { \"Failed to prepare image:\" }) }));";
      Check "assert_matches!(next_submit_op(&mut op_rx), Op::UserTurn { \
       .. });" ]

(* src/chatwidget/tests/composer_submission.rs:4332 *)
let image_preparation_keeps_input_responsive_and_preserves_pending_input () =
  scenario
    [ Setup "for scenario in [ \"thread_switch\", \
       \"rate_limit_recovery\", \"cloud_loss\", \"model_change\", \
       \"disconnect\", \"interrupt\", \"parent_owned\", \
       \"external_writer\", \"escape\", \"ctrl_c...";
      Act "tokio::runtime::Builder::new_current_thread() \
       .enable_all() .max_blocking_threads(/*val*/ 1) .build() \
       .unwrap() .block_on(async { let (mut chat, mut rx, mut \
       ops) = mak...";
      Setup "let dir = tempfile::tempdir().unwrap();";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"x\");";
      Check "assert_eq!(chat.input_queue.queued_user_messages.len(), \
       1);";
      Check "assert!(!chat.maybe_send_next_queued_input());";
      Check "assert_eq!( chat.input_queue .queued_user_messages .iter() \
       .map(|queued| queued.user_message.clone()) \
       .collect::<Vec<_>>(), vec![message, \
       UserMessage::from(\"x\")],";
      Check "assert!(chat.maybe_send_next_queued_input());";
      Check "assert_matches!(next_submit_op(&mut ops), Op::UserTurn { \
       items, .. } if matches!(items.first(), \
       Some(UserInput::Image { .. })));";
      Act "});" ]

(* src/chatwidget/tests/composer_submission.rs:4502 *)
let archived_view_preserves_pending_steer_when_interrupt_arrives () =
  scenario
    [ Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Setup "let mut steer = pending_steer(\"pending steer\");";
      Act "steer.admitted_turn_id = Some(\"turn-1\".into());";
      Act "chat.input_queue.pending_steers.push_back(steer.clone());";
      Act "chat.input_queue.submit_pending_steers_after_interrupt = \
       true;";
      Act "chat.restore_user_message_to_composer(\"retained \
       draft\".into());";
      Check "assert_eq!(saved.pending_steers, VecDeque::from([steer]));";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"retained \
       draft\");";
      Act "assert_no_submit_op(&mut ops);" ]

(* src/chatwidget/tests/composer_submission.rs:4521 *)
let archived_view_preserves_initial_prompt_and_dismisses_search () =
  scenario
    [ Setup "for vim in [false, true] {";
      Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.initial_user_message = Some(\"CLI prompt\".into());";
      Act "chat.restore_user_message_to_composer(\"typed \
       draft\".into());";
      Act "chat.bottom_pane.set_vim_enabled(vim);";
      Act "chat.handle_key_event(if vim { \
       KeyEvent::new(KeyCode::Char('/'), KeyModifiers::NONE) } \
       else { KeyEvent::new(KeyCode::Char('r'), \
       KeyModifiers::CONTROL) });";
      Check "assert!(!chat.no_modal_or_popup_active());";
      Check "assert!(chat.no_modal_or_popup_active());";
      Check "assert_eq!(chat.composer_text_with_pending(), \"CLI \
       prompt\\ntyped draft\");";
      Act "assert_no_submit_op(&mut ops);" ]

(* src/chatwidget/tests/composer_submission.rs:4542 *)
let provider_error_recovers_only_the_rejected_steer () =
  scenario
    [ Setup "let (mut chat, _events, mut operations) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut accepted = pending_steer(\"Focus on the \
       backend\");";
      Act "accepted.client_id = \"accepted\".into();";
      Setup "let mut rejected = pending_steer(\"Also add tests\");";
      Act "rejected.client_id = \"rejected\".into();";
      Act "chat.input_queue .pending_steers \
       .extend([accepted.clone(), rejected.clone()]);";
      Check "assert_eq!(chat.input_queue.pending_steers, \
       VecDeque::from([accepted]));";
      Check "assert_eq!( chat.input_queue.rejected_steers_queue, \
       VecDeque::from([rejected.user_message])";
      Check "assert!(chat.input_queue.suppress_queue_autosend);";
      Check "assert!(operations.try_recv().is_err());" ]

(* src/chatwidget/tests/composer_submission.rs:4570 *)
let provider_error_recovers_the_rejected_initial_prompt () =
  scenario
    [ Setup "let (mut chat, _events, mut operations) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.submit_user_message(UserMessage::from(\"Keep this \
       prompt\"));";
      Setup "let Op::UserTurn {";
      Act "client_user_message_id, .. } = next_submit_op(&mut \
       operations) else {";
      Check "panic!(\"expected user turn\");";
      Act "chat.show_provider_error( \
       codex_app_server_protocol::ModelProviderError::ModelProviderNotConfigured \
       { model_provider: \"old-provider\".into(),";
      Check "assert_eq!(chat.queued_user_message_texts(), vec![\"Keep \
       this prompt\"]);";
      Check "assert!(!chat.input_queue.user_turn_pending_start);";
      Check "assert!(operations.try_recv().is_err());" ]

let all_scenarios =
  [ cloud_recovery_fills_an_earlier_gap_without_replacing_the_active_copy ();
    cloud_recovery_settles_an_admitted_turn_before_its_stream_start ();
    cloud_connection_keeps_the_editable_draft_until_its_session_arrives ();
    disconnected_tab_keeps_exact_exit_out_of_the_queue ();
    reconnect_keeps_a_split_command_unselected_in_the_new_widget ();
    reconnect_keeps_a_dismissed_command_popup_closed ();
    reconnect_queues_enter_and_resumes_ordinary_next_turn_submission ();
    alt_v_pastes_with_a_pager_remap_but_sends_with_a_queue_remap ();
    composer_submission_sends_once_and_requests_latest ();
    dot_composer_sends_expanded_paste_only_to_the_open_room ();
    dot_reply_accepts_clipboard_and_file_images_with_a_text_only_coding_model ();
    dot_composer_restores_rejected_image_drafts ();
    dot_reply_composer_keeps_the_quote_separate_from_the_draft ();
    paste_hidden_shell_payload ();
    assert_hidden_shell_payload_is_literal ();
    user_submission_does_not_commit_recap_loading_to_history ();
    hidden_shell_paste_submits_literal_prompt ();
    hidden_shell_paste_recalled_from_history_submits_literal_prompt ();
    hidden_shell_paste_queued_during_turn_submits_literal_prompt ();
    hidden_shell_paste_restored_by_queue_edit_submits_literal_prompt ();
    hidden_shell_paste_restored_by_interrupt_submits_literal_prompt ();
    hidden_shell_paste_restored_after_image_rejection_submits_literal_prompt ();
    hidden_shell_paste_restored_after_unavailable_model_submits_literal_prompt ();
    rejected_hidden_shell_paste_preserves_colliding_draft_paste ();
    hidden_shell_paste_queued_before_session_submits_literal_prompt ();
    parent_owned_thread_blocks_all_direct_input_entry_points ();
    parent_owned_thread_blocks_settings_shortcuts ();
    disconnect_restores_initial_prompt_without_submitting_it ();
    parent_owned_thread_restores_pending_initial_prompt ();
    parent_owned_thread_preserves_queued_input_before_draining ();
    handoff_image_survives_model_rejection_and_submission_failure ();
    local_clipboard_image_does_not_turn_a_held_bang_into_a_shell_command ();
    submission_preserves_text_elements_and_local_images ();
    submission_includes_configured_active_permission_profile ();
    submission_omits_active_permission_profile_for_legacy_snapshot ();
    submission_with_remote_and_local_images_keeps_local_placeholder_numbering ();
    enter_with_only_remote_images_submits_user_turn ();
    shift_enter_with_only_remote_images_does_not_submit_user_turn ();
    enter_with_only_remote_images_does_not_submit_when_modal_is_active ();
    enter_with_only_remote_images_does_not_submit_when_input_disabled ();
    submission_prefers_selected_duplicate_skill_path ();
    plugin_mention_does_not_suppress_same_name_skill ();
    blocked_image_restore_preserves_mention_bindings ();
    blocked_image_restore_with_remote_images_keeps_local_placeholder_mapping ();
    draft_handoffs_preserve_literal_and_shell_bang ();
    startup_draft_handoff_preserves_cursor_and_large_paste ();
    startup_draft_handoff_merges_existing_prompt_images_and_large_pastes ();
    startup_draft_handoff_rebases_cursor_around_colliding_large_pastes ();
    startup_draft_handoff_preserves_cleared_history_across_session_configuration ();
    startup_draft_handoff_keeps_vim_insert_mode_for_nonempty_drafts ();
    startup_draft_handoff_syncs_file_search_with_restored_interior_cursor ();
    startup_draft_file_search_waits_for_protected_view_and_enabled_input ();
    queued_restore_with_remote_images_keeps_local_placeholder_mapping ();
    restored_message_preserves_existing_composer_draft_and_attachments ();
    interrupted_turn_restore_keeps_active_mode_for_resubmission ();
    remap_placeholders_uses_attachment_labels ();
    remap_placeholders_uses_byte_ranges_when_placeholder_missing ();
    empty_enter_during_task_does_not_queue ();
    interrupted_history ();
    output_free_esc_interrupt_keeps_prompt_and_opens_blank_composer ();
    output_free_ctrl_c_interrupt_keeps_prompt_and_opens_blank_composer ();
    pending_steer_esc_does_not_steal_vim_insert_escape ();
    pending_steer_interrupt_uses_remapped_binding ();
    interrupted_reopened_steer_keeps_its_receipt_while_parked ();
    cloud_interrupt_retries_only_the_discarded_steer_after_handoff ();
    cloud_follow_up_returns_to_draft_when_either_interrupt_succeeds ();
    rejected_cloud_follow_up_keeps_the_new_draft_separate ();
    resumed_steers_reconcile_by_client_id_and_hold_unmatched_admissions ();
    restore_thread_input_state_applies_running_state_policy ();
    default_shortcuts_edit_most_recent_queued_message ();
    unbound_queued_message_edit_does_not_fall_back_to_alt_up ();
    queued_message_edit_hint_displays_configured_chords ();
    enqueueing_history_prompt_multiple_times_is_stable ();
    submit_user_message_ignores_inaccessible_app_mentions_from_bindings ();
    user_message_display_from_inputs_matches_flattened_user_message_shape ();
    user_message_display_from_inputs_hides_prompt_context ();
    task_and_plugin_mentions_with_same_name_keep_prompt_order ();
    task_mention_submission_and_transcript_preserve_the_visible_title ();
    switching_task_hosts_keeps_only_the_supported_reference_at_its_original_position ();
    committed_user_message_with_hidden_prompt_context_renders_local_images ();
    interrupt_restores_queued_messages_into_composer ();
    interrupt_prepends_queued_messages_before_existing_composer_text ();
    reconnect_resumes_unsent_input_and_reconciles_confirmed_submissions ();
    reconnect_keeps_queue_paused_after_pending_compact ();
    image_submission_is_portable_for_new_turns_and_steers ();
    image_preparation_failure_restores_full_input_without_submitting ();
    image_preparation_keeps_input_responsive_and_preserves_pending_input ();
    archived_view_preserves_pending_steer_when_interrupt_arrives ();
    archived_view_preserves_initial_prompt_and_dismisses_search ();
    provider_error_recovers_only_the_rejected_steer ();
    provider_error_recovers_the_rejected_initial_prompt () ]
