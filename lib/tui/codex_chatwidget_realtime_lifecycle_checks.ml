(* ChatWidget realtime lifecycle checks: body transcription. Upstream:
   src/chatwidget/realtime_tests.rs (9),
   src/chatwidget/realtime_tests/caption_replay.rs (8),
   src/chatwidget/realtime_tests/handoff_privacy.rs (13),
   src/chatwidget/realtime_tests/handoffs.rs (9),
   src/chatwidget/realtime_tests/lifecycle.rs (33) at 52baeae
   (72 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   realtime conversation lifecycle, caption replay, handoff
   privacy/routing and start/stop/reconnect handling.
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

(* ---- src/chatwidget/realtime_tests.rs ---- *)

(* src/chatwidget/realtime_tests.rs:39 *)
let commit_realtime_history_events () =
  scenario
    [ Setup "let mut forwarded = Vec::new();";
      Act "while let Ok(event) = events.try_recv() { ... }";
      Act "match event { ... }";
      Act "AppEvent::CommitRealtimeTranscriptHistory => forwarded.extend( \
       chat.take_realtime_transcript_history() .into_iter() \
       .map(AppEvent::InsertHistoryCel...";
      Act "for event in forwarded { ... }";
      Act "chat.app_event_tx.send(event);" ]

(* src/chatwidget/realtime_tests.rs:59 *)
let activate_voice () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Act "activate_voice_for_thread(chat, thread_id);";
      Act "thread_id" ]

(* src/chatwidget/realtime_tests.rs:65 *)
let start_voice_attempt_for_test () =
  scenario
    [ Act "chat.realtime_conversation.thread_id = Some(thread_id);";
      Act "chat.realtime_conversation.attempt_id = attempt_id;";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;" ]

(* src/chatwidget/realtime_tests.rs:75 *)
let activate_voice_for_thread () =
  scenario
    [ Setup "let active_since = \
       chat.app_event_tx.system_sleep.begin_active_session();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Active;";
      Act "chat.realtime_conversation.is_cloud_call = \
       chat.pending_cloud_turn_settings.is_some();";
      Act "chat.realtime_conversation.thread_id = Some(thread_id);";
      Act "chat.realtime_conversation.active_since = Some(active_since);";
      Act "chat.realtime_conversation.backend_started = true;";
      Act "chat.realtime_conversation.latest_input_was_voice = true;" ]

(* src/chatwidget/realtime_tests.rs:86 *)
let user_item () =
  scenario
    [ Act "ThreadItemPayload::UserMessage { id: format!(\"user-{text}\"), \
       client_id: None, content: vec![UserInput::Text { text: \
       text.to_string(), text_elements..." ]

(* src/chatwidget/realtime_tests.rs:97 *)
let agent_item () =
  scenario
    [ Act "ThreadItemPayload::AgentMessage { file_environment: None, \
       moderation: None, id: item_id.to_string(), text: \
       text.to_string(), phase, questions: None..." ]

(* src/chatwidget/realtime_tests.rs:111 *)
let start_item () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::ItemStarted(ItemStartedNotification::new \
       ( thread_id.to_string(), turn_id.to_string(), item, /*..." ]

(* src/chatwidget/realtime_tests.rs:123 *)
let complete_item () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification: \
       :new( thread_id.to_string(), turn_id.to_string(), item..." ]

(* src/chatwidget/realtime_tests.rs:141 *)
let finish_turn () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::TurnCompleted(TurnCompletedNotification { \
       thread_id: thread_id.to_string(), turn: Turn { id: t..." ]

(* ---- src/chatwidget/realtime_tests/caption_replay.rs ---- *)

(* src/chatwidget/realtime_tests/caption_replay.rs:8 *)
let replay_preserves_typed_updates_before_voice_steers_the_turn () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.replay_thread_turns( vec![Turn { id: \
       \"typed-then-voice\".into(), client_turn_id: None, \
       root_turn_id: None, items: vec![ ThreadItem::untimed(use..." ]

(* src/chatwidget/realtime_tests/caption_replay.rs:76 *)
let in_progress_voice_replay_restores_the_late_reasoning_guard () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Setup "let voice_request = \
       user_item(\"<realtime_delegation><input>question</input></re \
       altime_delegation>\");";
      Act "chat.replay_thread_turns( vec![Turn { id: \
       \"saved-voice-turn\".into(), client_turn_id: None, \
       root_turn_id: None, items: vec![ThreadItem::untimed(voic..." ]

(* src/chatwidget/realtime_tests/caption_replay.rs:144 *)
let accepted_voice_answer_with_only_an_old_caption_returns_to_history_on_close () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"accepted-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>question</input></re \
       altime_delegation>\"), );";
      Setup "let answer = agent_item(\"answer\", \"Accepted answer\", \
       Some(MessagePhase::FinalAnswer));";
      Check "assert!(!chat.has_pending_realtime_speech(delivery_id));";
      Act "chat.on_realtime_transcript_done(\"assistant\".into(), \
       \"Earlier speech\".into());";
      Check "assert_eq!(chat.realtime_conversation.pending_speech.len(), \
       1);";
      Act "chat.on_realtime_conversation_closed(Some(\"transport_closed \
       \".into()));";
      Act "chat.restore_undelivered_realtime_speech(delivery_id);";
      Check "assert_eq!(answers, 1);" ]

(* src/chatwidget/realtime_tests/caption_replay.rs:192 *)
let unrelated_caption_started_before_speech_queue_keeps_answer_fallback () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"answer-after-old-caption\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>question</input></re \
       altime_delegation>\"), );";
      Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \
       \"Unrelated \".into());";
      Act "finish_turn( &mut chat, thread_id, turn_id, vec![answer], \
       TurnStatus::Completed, );";
      Setup "let AppCommand::RealtimeConversationSpeech { delivery_id, .. } \
       = ops.try_recv().unwrap() else { panic!(\"completed voice turn \
       should queue speech\"); };";
      Act "while events.try_recv().is_ok() { ... }";
      Act "chat.accept_realtime_speech(delivery_id);";
      Check "assert_eq!(chat.realtime_conversation.pending_speech.len(), \
       1);";
      Setup "let restored = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) => Some( cell.disp..." ]

(* src/chatwidget/realtime_tests/caption_replay.rs:238 *)
let done_only_caption_cannot_retire_a_newer_voice_answer () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"done-only-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>question</input></re \
       altime_delegation>\"), );";
      Setup "let answer = agent_item(\"answer\", \"New answer\", \
       Some(MessagePhase::FinalAnswer));";
      Setup "let AppCommand::RealtimeConversationSpeech { delivery_id, .. } \
       = ops.try_recv().unwrap() else { panic!(\"completed voice turn \
       should queue speech\"); };";
      Act "while events.try_recv().is_ok() { ... }";
      Act "chat.accept_realtime_speech(delivery_id);";
      Check "assert!( chat.realtime_conversation \
       .assistant_transcript_generation .is_none() );";
      Check "assert_eq!(chat.realtime_conversation.pending_speech.len(), \
       1);";
      Setup "let restored = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) => Some( cell.disp..." ]

(* src/chatwidget/realtime_tests/caption_replay.rs:288 *)
let captioned_voice_answer_does_not_duplicate_on_close () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"captioned-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>question</input></re \
       altime_delegation>\"), );";
      Setup "let answer = agent_item( \"answer\", \"Captioned answer\", \
       Some(MessagePhase::FinalAnswer), );";
      Act "// A delta establishes which input generation owns the \
       completed caption. \
       chat.on_realtime_transcript_delta(\"assistant\".into(), \
       \"Captioned \".into());";
      Act "chat.on_realtime_transcript_done(\"assistant\".into(), \
       \"Captioned answer\".into());";
      Act "chat.accept_realtime_speech(delivery_id);";
      Act "chat.reset_realtime_conversation();";
      Act "chat.restore_undelivered_realtime_speech(delivery_id);";
      Snapshot "insta::assert_snapshot!(\"captioned_voice_answer_on_close\", \
       rendered.join(\"\\n\"));" ]

(* src/chatwidget/realtime_tests/caption_replay.rs:337 *)
let restored_partial_caption_accepts_late_completion_without_duplicate_history () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.local_settings.tui.animations = false;";
      Act "chat.restore_realtime_transcript_cells(VecDeque::from([ \
       super::super::RealtimeTranscriptRecord { role: \
       \"user\".into(), text: \"last \".into(), complet..." ]

(* src/chatwidget/realtime_tests/caption_replay.rs:378 *)
let empty_late_completion_discards_the_restored_partial () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.restore_realtime_transcript_cells(VecDeque::from([ \
       super::super::RealtimeTranscriptRecord { role: \
       \"user\".into(), text: \"unfinished\".into(), co..." ]

(* ---- src/chatwidget/realtime_tests/handoff_privacy.rs ---- *)

(* src/chatwidget/realtime_tests/handoff_privacy.rs:6 *)
let complete_stale_handoff () =
  scenario
    [ Setup "let turn_id = \"stale-turn\";";
      Act "start_item( chat, thread_id, turn_id, user_item(&format!( \
       \"<realtime_delegation><input>{question}</input></realtime_d \
       elegation>\" )), );";
      Setup "let answer = agent_item( \"stale-answer\", \"stale answer\", \
       Some(MessagePhase::FinalAnswer), );";
      Act "start_item(chat, thread_id, turn_id, answer.clone());";
      Act "complete_item(chat, thread_id, turn_id, answer.clone());";
      Act "finish_turn( chat, thread_id, turn_id, vec![answer], \
       TurnStatus::Completed, );" ]

(* src/chatwidget/realtime_tests/handoff_privacy.rs:33 *)
let typed_turn_remains_a_normal_text_response_while_voice_is_active () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"typed-turn\";";
      Act "chat.turn_lifecycle.last_turn_id = Some(turn_id.to_string());";
      Setup "let typed = user_item(\"pick a random number\");";
      Act "complete_item(&mut chat, thread_id, turn_id, typed);";
      Setup "let answer = agent_item(\"typed-answer\", \"73\", \
       Some(MessagePhase::FinalAnswer));";
      Act "start_item(&mut chat, thread_id, turn_id, answer.clone());";
      Act "complete_item(&mut chat, thread_id, turn_id, answer.clone());";
      Act "finish_turn( &mut chat, thread_id, turn_id, vec![answer], \
       TurnStatus::Completed, );";
      Check "assert!(matches!( chat.pending_notification.as_ref(), \
       Some(crate::chatwidget::Notification::AgentTurnComplete { \
       response" ]

(* src/chatwidget/realtime_tests/handoff_privacy.rs:70 *)
let typed_steering_restores_normal_output_for_an_existing_voice_item () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"shared-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>earlier \
       voice</input></realtime_delegation>\"), );";
      Setup "let answer = agent_item( \"shared-answer\", \"typed answer\", \
       Some(MessagePhase::FinalAnswer), );";
      Act "complete_item(&mut chat, thread_id, turn_id, answer.clone());";
      Act "finish_turn( &mut chat, thread_id, turn_id, vec![answer], \
       TurnStatus::Completed, );";
      Check "assert!(rendered.contains(\"typed answer\"), \"{rendered}\");";
      Check "assert!(!rendered.contains(\"private voice commentary\"), \
       \"{rendered}\");";
      Snapshot "insta::assert_snapshot!(\"typed_steering_keeps_voice_comment \
       ary_private\", rendered);";
      Check "assert!(ops.try_recv().is_err());" ]

(* src/chatwidget/realtime_tests/handoff_privacy.rs:125 *)
let newer_voice_steering_an_existing_typed_turn_is_spoken_once () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"shared-typed-turn\";";
      Act "start_item(&mut chat, thread_id, turn_id, user_item(\"typed \
       task\"));";
      Setup "let earlier_typed = agent_item(\"typed-item\", \"existing \
       typed work\", /*phase*/ None);";
      Setup "let delegation = \
       user_item(\"<realtime_delegation><input>spoken \
       follow-up</input></realtime_delegation>\");";
      Act "start_item(&mut chat, thread_id, turn_id, delegation.clone());";
      Act "complete_item(&mut chat, thread_id, turn_id, delegation);";
      Setup "let answer = agent_item( \"voice-item\", \"answer to the \
       spoken follow-up\", /*phase*/ None, );";
      Act "start_item(&mut chat, thread_id, turn_id, answer.clone());";
      Check "assert!(matches!( ops.try_recv(), \
       Ok(AppCommand::RealtimeConversationSpeech { text, .." ]

(* src/chatwidget/realtime_tests/handoff_privacy.rs:172 *)
let voice_handoff_preserves_started_typed_reasoning_but_hides_new_reasoning () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"mixed-reasoning-turn\";";
      Act "start_item(&mut chat, thread_id, turn_id, user_item(\"typed \
       task\"));";
      Act "start_item( &mut chat, thread_id, turn_id, \
       ThreadItemPayload::Reasoning { id: \"typed-reasoning\".into(), \
       summary: Vec::new(), content: Vec::new()," ]

(* src/chatwidget/realtime_tests/handoff_privacy.rs:274 *)
let voice_delegation_without_transcript_can_steer_an_existing_typed_turn () =
  scenario
    [ Setup "let (mut chat, _sender, _events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"shared-turn-without-transcript\";";
      Act "start_item( &mut chat, thread_id, turn_id, user_item(\"earlier \
       typed task\"), );";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>new spoken \
       request</input></realtime_delegation>\"), );";
      Setup "let answer = agent_item( \"voice-answer\", \"new spoken \
       answer\", Some(MessagePhase::FinalAnswer), );";
      Act "start_item(&mut chat, thread_id, turn_id, answer.clone());";
      Act "complete_item(&mut chat, thread_id, turn_id, answer.clone());";
      Act "finish_turn( &mut chat, thread_id, turn_id, vec![answer], \
       TurnStatus::Completed, );";
      Check "assert!(matches!( ops.try_recv(), \
       Ok(AppCommand::RealtimeConversationSpeech { text, .." ]

(* src/chatwidget/realtime_tests/handoff_privacy.rs:313 *)
let typed_agent_item_completes_visibly_after_voice_handoff () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"typed-then-voice\";";
      Act "start_item(&mut chat, thread_id, turn_id, user_item(\"typed \
       request\"));";
      Setup "let typed = agent_item( \"typed-commentary\", \"Visible typed \
       commentary\", Some(MessagePhase::Commentary), );";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>voice \
       request</input></realtime_delegation>\"), );";
      Act "complete_item(&mut chat, thread_id, turn_id, typed);";
      Setup "let private = agent_item( \"voice-commentary\", \"Hidden voice \
       commentary\", Some(MessagePhase::Commentary), );";
      Act "start_item(&mut chat, thread_id, turn_id, private.clone());";
      Act "complete_item(&mut chat, thread_id, turn_id, private);";
      Setup "let rendered = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) => Some( cell.disp..." ]

(* src/chatwidget/realtime_tests/handoff_privacy.rs:356 *)
let stale_voice_handoff_after_newer_typed_input_is_never_spoken () =
  scenario
    [ Setup "let (mut chat, _sender, _events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_done(\"user\".to_string(), \"How \
       are you doing\".to_string());";
      Act "chat.note_realtime_typed_input(\"what's the best pizza in new \
       york?\");";
      Act "complete_stale_handoff(&mut chat, thread_id, \"How are you \
       doing\");";
      Check "assert!(ops.try_recv().is_err());" ]

(* src/chatwidget/realtime_tests/handoff_privacy.rs:367 *)
let typed_submission_suppresses_old_speaker_audio () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.note_realtime_typed_input(\"typed correction\");";
      Setup "let generation = chat.realtime_conversation.input_generation;";
      Check "assert_eq!( \
       chat.realtime_conversation.speaker_suppression_generation, \
       Some(generation) );";
      Act "start_item( &mut chat, thread_id, \"typed-turn\", \
       user_item(\"typed correction\"), );";
      Check "assert_eq!( \
       chat.realtime_conversation.speaker_suppression_generation, \
       Some(chat.realtime_conversation.input_generation) );" ]

(* src/chatwidget/realtime_tests/handoff_privacy.rs:389 *)
let late_voice_transcript_after_typed_input_cannot_revive_a_stale_handoff () =
  scenario
    [ Setup "let (mut chat, _sender, _events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_delta(\"user\".to_string(), \"How \
       are \".to_string());";
      Act "chat.note_realtime_typed_input(\"what's the best pizza in new \
       york?\");";
      Act "chat.on_realtime_transcript_delta(\"user\".to_string(), \"you \
       doing\".to_string());";
      Act "chat.on_realtime_transcript_done(\"user\".to_string(), \"How \
       are you doing\".to_string());";
      Act "complete_stale_handoff(&mut chat, thread_id, \"How are you \
       doing\");";
      Check "assert!(!chat.realtime_conversation.latest_input_was_voice);";
      Check "assert!(ops.try_recv().is_err());" ]

(* src/chatwidget/realtime_tests/handoff_privacy.rs:404 *)
let duplicate_delta_less_transcript_after_typed_input_cannot_revive_old_voice () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_done(\"user\".to_string(), \"old \
       question\".to_string());";
      Act "while events.try_recv().is_ok() { ... }";
      Act "chat.note_realtime_typed_input(\"newer typed question\");";
      Act "chat.on_realtime_transcript_done(\"user\".to_string(), \"old \
       question\".to_string());";
      Check "assert_eq!( chat.realtime_conversation.input_generation, \
       typed_generation );";
      Check "assert!(!chat.realtime_conversation.latest_input_was_voice);";
      Check "assert!(events.try_recv().is_err());";
      Act "complete_stale_handoff(&mut chat, thread_id, \"old \
       question\");";
      Check "assert!(ops.try_recv().is_err());" ]

(* src/chatwidget/realtime_tests/handoff_privacy.rs:426 *)
let stale_voice_handoff_longer_than_the_display_limit_cannot_be_revived () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let old_question = format!(\"{} final words\", \
       \"é\".repeat(600));";
      Act "chat.on_realtime_transcript_done(\"user\".to_string(), \
       old_question.clone());";
      Act "while events.try_recv().is_ok() { ... }";
      Setup "let typed_generation = \
       chat.realtime_conversation.input_generation;";
      Act "chat.on_realtime_transcript_done(\"user\".to_string(), \
       old_question.clone());";
      Check "assert_eq!( chat.realtime_conversation.input_generation, \
       typed_generation );";
      Check "assert!(!chat.realtime_conversation.latest_input_was_voice);";
      Check "assert!(events.try_recv().is_err());";
      Check "assert!(ops.try_recv().is_err());" ]

(* src/chatwidget/realtime_tests/handoff_privacy.rs:449 *)
let new_voice_handoff_without_transcript_still_speaks_after_a_typed_turn () =
  scenario
    [ Setup "let (mut chat, _sender, _events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.note_realtime_typed_input(\"a previous typed question\");";
      Setup "let turn_id = \"new-voice-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>fresh spoken \
       request</input></realtime_delegation>\"), );";
      Setup "let answer = agent_item( \"answer\", \"The voice answer\", \
       Some(MessagePhase::FinalAnswer), );";
      Act "start_item(&mut chat, thread_id, turn_id, answer.clone());";
      Act "complete_item(&mut chat, thread_id, turn_id, answer.clone());";
      Act "finish_turn( &mut chat, thread_id, turn_id, vec![answer], \
       TurnStatus::Completed, );";
      Check "assert!(matches!( ops.try_recv(), \
       Ok(AppCommand::RealtimeConversationSpeech { text, .." ]

(* ---- src/chatwidget/realtime_tests/handoffs.rs ---- *)

(* src/chatwidget/realtime_tests/handoffs.rs:7 *)
let closing_voice_before_turn_completion_restores_the_delegated_answer_once () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"voice-turn-closing\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>the \
       answer?</input></realtime_delegation>\"), );";
      Setup "let answer = agent_item( \"final-answer\", \"The answer is \
       42.\", Some(MessagePhase::FinalAnswer), );";
      Check "assert!(events.try_recv().is_err());";
      Act "finish_turn( &mut chat, thread_id, turn_id, vec![answer], \
       TurnStatus::Completed, );";
      Setup "let mut visible_answers = 0;";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Check "assert_eq!(visible_answers, 1);";
      Check "assert!(ops.try_recv().is_err());" ]

(* src/chatwidget/realtime_tests/handoffs.rs:51 *)
let delegated_voice_work_speaks_only_the_completed_final_answer_once () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"voice-turn\";";
      Act "chat.turn_lifecycle.last_turn_id = Some(turn_id.to_string());";
      Setup "let delegation = user_item(\"<realtime_delegation><input>best \
       pizza?</input></realtime_delegation>\");";
      Act "start_item(&mut chat, thread_id, turn_id, commentary.clone());";
      Act "complete_item(&mut chat, thread_id, turn_id, commentary);";
      Setup "let first_final = agent_item(\"first-final\", \"Earlier \
       guess\", /*phase*/ None);";
      Act "start_item(&mut chat, thread_id, turn_id, \
       first_final.clone());";
      Act "complete_item(&mut chat, thread_id, turn_id, first_final);";
      Act "chat.handle_server_notification( \
       ServerNotification::AgentMessageDelta(AgentMessageDeltaNotif \
       ication { thread_id: thread_id.to_string(), turn_id: t..." ]

(* src/chatwidget/realtime_tests/handoffs.rs:122 *)
let delegation_started_before_peer_connection_keeps_its_voice_origin () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.realtime_conversation.backend_started = true;";
      Act "chat.realtime_conversation.webrtc_connected = false;";
      Setup "let delegation = \
       user_item(\"<realtime_delegation><input>spoken \
       question</input></realtime_delegation>\");";
      Act "start_item(&mut chat, thread_id, turn_id, delegation.clone());";
      Act "complete_item(&mut chat, thread_id, turn_id, delegation);";
      Act "chat.on_realtime_webrtc_connected(chat.realtime_conversation \
       .attempt_id, Ok(()));";
      Setup "let final_answer = agent_item( \"startup-final\", \"[FINAL] \
       Spoken answer\", /*phase*/ None, );";
      Check "assert!(matches!( ops.try_recv(), \
       Ok(AppCommand::RealtimeConversationSpeech { text, .." ]

(* src/chatwidget/realtime_tests/handoffs.rs:174 *)
let delegated_async_question_stays_local_and_expires_when_its_turn_ends () =
  scenario
    [ Setup "let (mut chat, _sender, _events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"question-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>choose</input></real \
       time_delegation>\"), );";
      Setup "let answer = ThreadItemPayload::AgentMessage { \
       file_environment: None, moderation: None, id: \
       \"question-answer\".into(), text: \"Which option?\".into()..." ]

(* src/chatwidget/realtime_tests/handoffs.rs:229 *)
let typed_turn_running_during_peer_connection_stays_typed () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.realtime_conversation.backend_started = true;";
      Act "chat.realtime_conversation.webrtc_connected = false;";
      Act "chat.turn_lifecycle.agent_turn_running = true;";
      Act "chat.turn_lifecycle.last_turn_id = \
       Some(\"typed-startup\".to_string());";
      Act "chat.on_realtime_webrtc_connected(chat.realtime_conversation \
       .attempt_id, Ok(()));";
      Check "assert!(!chat.realtime_conversation.latest_input_was_voice);";
      Check "assert!(matches!( \
       chat.realtime_conversation.turn_origins.get(\"typed-startup \
       \"), Some(super::super::RealtimeTurnOrigin::Typed { .." ]

(* src/chatwidget/realtime_tests/handoffs.rs:249 *)
let delegated_item_that_becomes_final_at_turn_completion_is_recoverable () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"changed-final-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>question</input></re \
       altime_delegation>\"), );";
      Setup "let analysis = agent_item( \"same-id\", \"[ANALYSIS] secret\", \
       Some(MessagePhase::Commentary), );";
      Act "finish_turn( &mut chat, thread_id, turn_id, \
       vec![final_answer], TurnStatus::Completed, );";
      Setup "let AppCommand::RealtimeConversationSpeech { delivery_id, \
       text, .. } = ops.try_recv().unwrap() else { panic!(\"changed \
       final should be delivered\"); };";
      Check "assert_eq!(text.as_str(), \"Public answer\");";
      Act "chat.restore_undelivered_realtime_speech(delivery_id);";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Check "assert!(!line.to_string().contains(\"secret\"));" ]

(* src/chatwidget/realtime_tests/handoffs.rs:293 *)
let explicit_final_answer_can_explain_private_channel_markers () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"marker-final-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>explain \
       markers</input></realtime_delegation>\"), );";
      Setup "let answer = agent_item( \"marker-final\", \"[COMMENTARY] is a \
       label in the documentation.\", \
       Some(MessagePhase::FinalAnswer), );";
      Act "finish_turn( &mut chat, thread_id, turn_id, vec![answer], \
       TurnStatus::Completed, );";
      Setup "let AppCommand::RealtimeConversationSpeech { delivery_id, \
       text, .. } = ops.try_recv().expect(\"final answer should be \
       delivered\") else { panic!(\"exp...";
      Check "assert_eq!( text.as_str(), \"[COMMENTARY] is a label in the \
       documentation.\" );";
      Check "assert!(ops.try_recv().is_err());";
      Act "chat.restore_undelivered_realtime_speech(delivery_id);";
      Setup "let rendered = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) if !cell.as_any()...." ]

(* src/chatwidget/realtime_tests/handoffs.rs:349 *)
let newer_spoken_input_prevents_an_older_voice_turn_from_speaking () =
  scenario
    [ Setup "let (mut chat, _sender, _events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_delta(\"user\".to_string(), \
       \"first question\".to_string());";
      Act "chat.on_realtime_transcript_done(\"user\".to_string(), \"first \
       question\".to_string());";
      Setup "let old_turn_id = \"old-voice-turn\";";
      Setup "let old_answer = agent_item( \"old-answer\", \"answer to the \
       earlier question\", Some(MessagePhase::FinalAnswer), );";
      Act "start_item(&mut chat, thread_id, old_turn_id, \
       old_answer.clone());";
      Act "complete_item(&mut chat, thread_id, old_turn_id, \
       old_answer.clone());";
      Act "chat.on_realtime_transcript_delta(\"user\".to_string(), \
       \"newer question\".to_string());";
      Act "chat.on_realtime_transcript_done(\"user\".to_string(), \"newer \
       question\".to_string());";
      Check "assert!(ops.try_recv().is_err());" ]

(* src/chatwidget/realtime_tests/handoffs.rs:384 *)
let newer_voice_delegation_on_the_same_turn_speaks_only_its_own_answer () =
  scenario
    [ Setup "let (mut chat, _sender, _events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_done(\"user\".to_string(), \
       \"first\".to_string());";
      Setup "let turn_id = \"shared-voice-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>first \
       question</input></realtime_delegation>\"), );";
      Act "complete_item(&mut chat, thread_id, turn_id, old_answer);";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>newer \
       question</input></realtime_delegation>\"), );";
      Setup "let latest_answer = agent_item( \"latest-answer\", \"answer to \
       the newer question\", Some(MessagePhase::FinalAnswer), );";
      Act "start_item(&mut chat, thread_id, turn_id, \
       latest_answer.clone());";
      Act "complete_item(&mut chat, thread_id, turn_id, \
       latest_answer.clone());";
      Check "assert!(matches!( ops.try_recv(), \
       Ok(AppCommand::RealtimeConversationSpeech { text, .." ]

(* ---- src/chatwidget/realtime_tests/lifecycle.rs ---- *)

(* src/chatwidget/realtime_tests/lifecycle.rs:11 *)
let voice_cannot_start_in_a_side_conversation () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.set_side_conversation_active(/*active*/ true);";
      Act "chat.toggle_realtime_conversation();";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Setup "let Ok(AppEvent::InsertHistoryCell(cell)) = events.try_recv() \
       else { panic!(\"voice should report that side conversations \
       are unsupported\"); };";
      Check "assert!( cell.display_lines(/*width*/ 80) .iter() .any(|line| \
       line.to_string().contains(\"side conversations\")) );";
      Check "assert!(ops.try_recv().is_err());";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Inactive );" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:34 *)
let mute_during_startup_is_saved_before_the_offer_handle_exists () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.realtime_conversation.thread_id = Some(ThreadId::new());";
      Act "chat.toggle_realtime_microphone();";
      Check "assert!(chat.realtime_conversation.microphone_muted);";
      Check "assert!(events.try_recv().is_err());";
      Act "chat.toggle_realtime_microphone();";
      Check "assert!(!chat.realtime_conversation.microphone_muted);";
      Check "assert!(events.try_recv().is_err());" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:49 *)
let voice_cannot_start_on_a_parent_owned_thread () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.blocks_direct_input = true;";
      Act "chat.toggle_realtime_conversation();";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Inactive );";
      Check "assert!(matches!( events.try_recv(), \
       Ok(AppEvent::InsertHistoryCell(_)) ));" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:66 *)
let stopping_while_the_offer_is_pending_resets_the_session () =
  scenario
    [ Setup "let (mut chat, sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let (abort, _registration) = AbortHandle::new_pair();";
      Setup "let observed_abort = abort.clone();";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.realtime_conversation.startup_abort = Some(abort);";
      Setup "let (mut restored, _, _, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let callback = chat.app_event_tx.clone();";
      Act "chat.park_voice();";
      Act "callback.send(AppEvent::ResetTranscriptForThreadSwitch);";
      Check "assert!(events.try_recv().is_err());";
      Act "callback.send(AppEvent::RefreshRateLimits { origin: \
       crate::app_event::RateLimitRefreshOrigin::Recovery," ]

(* src/chatwidget/realtime_tests/lifecycle.rs:105 *)
let resetting_pending_voice_aborts_without_reporting_a_backend_session () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let (abort, _registration) = AbortHandle::new_pair();";
      Setup "let observed_abort = abort.clone();";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.realtime_conversation.thread_id = Some(ThreadId::new());";
      Act "chat.realtime_conversation.startup_abort = Some(abort);";
      Check "assert_eq!( ( chat.reset_realtime_conversation(), \
       chat.realtime_conversation.phase, observed ... (None, \
       RealtimeConversationPhase::Inactive, true) );" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:124 *)
let audio_failure_cancels_pending_voice_and_reports_the_device_error () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let (abort, _registration) = AbortHandle::new_pair();";
      Setup "let observed_abort = abort.clone();";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.realtime_conversation.startup_abort = Some(abort);";
      Act "chat.on_realtime_error( \"speaker stream failed: device \
       disconnected\".to_string(), \
       RealtimeFailureCause::AudioSession, );";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Setup "let cell = std::iter::from_fn(|| events.try_recv().ok()) \
       .find_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) => Some(cell), _ => None," ]

(* src/chatwidget/realtime_tests/lifecycle.rs:158 *)
let cloud_stop_finishes_if_the_peer_closes_before_the_stop_reply () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.pending_cloud_turn_settings = Some(Default::default());";
      Act "activate_voice(&mut chat);";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Stopping;";
      Act "// Backend switching binds the incoming Local workspace before \
       parking this call. chat.pending_cloud_turn_settings = None;";
      Act "while events.try_recv().is_ok() { ... }";
      Act "chat.on_realtime_conversation_closed(Some(\"transport_closed \
       \".into()));";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Inactive );";
      Check "assert!(chat.may_receive_realtime_transcripts());";
      Check "assert!( super::speech_recovery::history_text(&mut events) \
       .contains(\"Voice conversation ended: transport_closed\") );" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:180 *)
let voice_waits_for_the_previous_session_to_close_before_restarting () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Stopping;";
      Act "chat.toggle_realtime_conversation();";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Stopping );";
      Act "chat.on_realtime_conversation_closed(/*reason*/ \
       Some(\"requested\".into()));";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Inactive );" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:198 *)
let canceled_offer_is_ignored_after_a_new_start_attempt () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.realtime_conversation.attempt_id = 2;";
      Act "chat.on_realtime_webrtc_offer_created( ThreadId::new(), \
       /*attempt_id*/ 1, Err(RealtimeWebrtcStartupFailure { message: \
       \"superseded failure\".into(),..." ]

(* src/chatwidget/realtime_tests/lifecycle.rs:223 *)
let voice_startup_failure_preserves_the_specific_error () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.realtime_conversation.attempt_id = 1;";
      Act "chat.on_realtime_webrtc_offer_created( ThreadId::new(), \
       /*attempt_id*/ 1, Err(RealtimeWebrtcStartupFailure { message: \
       \"voice package unavailable\".i..." ]

(* src/chatwidget/realtime_tests/lifecycle.rs:255 *)
let previous_terminals_close_on_shared_thread_does_not_cancel_local_offer () =
  scenario
    [ Setup "let (mut chat, _, _, _) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.start_realtime_conversation(thread_id, /*is_cloud_call*/ \
       false);";
      Setup "let close = ServerNotification::ThreadRealtimeClosed( \
       codex_app_server_protocol::ThreadRealtimeClosedNotification { \
       thread_id: thread_id.to_string(..." ]

(* src/chatwidget/realtime_tests/lifecycle.rs:281 *)
let cloud_connection_replacement_can_end_a_call_before_started () =
  scenario
    [ Setup "let (mut chat, _, _, _) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "start_voice_attempt_for_test(&mut chat, thread_id, \
       /*attempt_id*/ 1);";
      Act "chat.realtime_conversation.is_cloud_call = true;";
      Setup "let _attaching = chat.begin_cloud_realtime_attachment();";
      Act "chat.on_realtime_conversation_closed(Some(\"requested\".into \
       ()));";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Inactive );" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:295 *)
let queued_provider_answer_is_rejected_before_takeover_wakeup_is_handled () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "start_voice_attempt_for_test(&mut chat, thread_id, \
       /*attempt_id*/ 1);";
      Act "chat.realtime_conversation.session_lock = \
       Some(SessionLock::observe( thread_id, \
       chat.app_event_tx.clone(), async { \
       Ok(Box::pin(std::future::pending..." ]

(* src/chatwidget/realtime_tests/lifecycle.rs:314 *)
let takeover_stops_the_original_thread_and_explains_why () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.realtime_conversation.session_lock = \
       Some(SessionLock::observe( thread_id, \
       chat.app_event_tx.clone(), async { \
       Ok(Box::pin(std::future::pending..." ]

(* src/chatwidget/realtime_tests/lifecycle.rs:341 *)
let voice_becomes_active_only_after_backend_and_current_peer_are_ready () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.realtime_conversation.attempt_id = 2;";
      Act "chat.on_realtime_webrtc_connected(/*attempt_id*/ 1, Ok(()));";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Starting );";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Starting );";
      Act "chat.on_realtime_conversation_started();";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Active );";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Setup "let Ok(AppEvent::InsertHistoryCell(cell)) = events.try_recv() \
       else { panic!(\"voice start should insert its history \
       banner\"); };";
      Snapshot "insta::assert_snapshot!( \"voice_start_banner\", \
       cell.display_lines(/*width*/ 80) .into_iter() ... \
       ine.to_string()) .collect::<Vec<_>>() .join(\"\\n\") );" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:378 *)
let voice_close_history_distinguishes_system_sleep () =
  scenario
    [ Setup "let mut cases = Vec::new();";
      Act "for (name, reason) in [ (\"normal\", \"transport_closed\"), \
       (\"system sleep\", \"requested\"), ] { ... }";
      Setup "let (mut chat, _, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "while events.try_recv().is_ok() { ... }";
      Act "chat.on_realtime_conversation_closed(Some(reason.into()));";
      Check "assert!(!chat.realtime_conversation_is_running());";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Setup "let lines = drain_insert_history(&mut events);";
      Setup "let rendered = lines .iter() .flatten() \
       .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(\"voice_ended_message\", \
       cases.join(\"\\n\\n\"));" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:411 *)
let system_sleep_stop_error_accounts_for_old_close_in_either_order () =
  scenario
    [ Act "for reason in [None, Some(\"transport_closed\")] { ... }";
      Act "for close_first in [true, false] { ... }";
      Setup "let (mut chat, _, _, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "publish(&chat.app_event_tx.system_sleep);";
      Act "chat.on_realtime_conversation_closed(reason.map(str::to_owne \
       d));";
      Act "chat.on_realtime_stop_request_error(\"stop failed\".into());";
      Check "assert!(chat.waiting_for_sleep_stop());";
      Act "if close_first { ... }";
      Act "chat.on_realtime_stop_request_error(\"stop failed\".into());";
      Check "assert!(!chat.realtime_conversation_is_running());" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:435 *)
let sleep_stop_recovers_when_cleanup_fails_or_never_reports_a_close () =
  scenario
    [ Act "for failure in [\"rejected\", \"async\", \"silent\", \
       \"history_recovery_required\"] { ... }" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:492 *)
let realtime_error_observed_before_sleep_remains_visible_if_dispatched_after_sleep () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "while events.try_recv().is_ok() { ... }";
      Setup "let error = ServerNotification::ThreadRealtimeError( \
       codex_app_server_protocol::ThreadRealtimeErrorNotification { \
       thread_id: chat.thread_id().unwra..." ]

(* src/chatwidget/realtime_tests/lifecycle.rs:519 *)
let voice_waits_for_peer_when_backend_starts_first () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.realtime_conversation.attempt_id = 2;";
      Act "chat.on_realtime_conversation_started();";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Starting );";
      Act "chat.on_realtime_webrtc_connected(/*attempt_id*/ 2, Ok(()));";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Active );" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:538 *)
let startup_retry_waits_for_closed_then_uses_a_fresh_attempt_and_preserves_mute () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.realtime_conversation.attempt_id = 0;";
      Act "chat.realtime_conversation.microphone_muted = true;";
      Act "chat.on_realtime_webrtc_connected( /*attempt_id*/ 0, \
       Err(codex_realtime_webrtc::ConnectionError::NegotiationTimed \
       Out), );";
      Check "assert!( matches!(ops.try_recv().unwrap(), \
       AppCommand::RealtimeConversationStop { thread_id: id" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:616 *)
let startup_retry_is_cancelled_while_waiting_for_backend_close () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.on_realtime_webrtc_connected( /*attempt_id*/ 0, \
       Err(codex_realtime_webrtc::ConnectionError::NegotiationTimed \
       Out), );";
      Act "chat.toggle_realtime_conversation();";
      Act "chat.on_realtime_conversation_closed(Some(\"transport_closed \
       \".into()));";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Stopping );";
      Act "chat.on_realtime_conversation_closed(Some(\"requested\".into \
       ()));";
      Check "assert_eq!( ( chat.realtime_conversation.phase, \
       chat.realtime_conversation.attempt_id ), \
       (RealtimeConversationPhase::Inactive, 0) );" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:640 *)
let watch_session_lock () =
  scenario
    [ Setup "let (activate, activated) = tokio::sync::oneshot::channel();";
      Setup "let observer = SessionLock::observe( thread_id, \
       chat.app_event_tx.clone(), async { Ok(Box::pin(async { \
       Ok(activated.await?)" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:655 *)
let already_locked_session_prevents_microphone_startup () =
  scenario
    [ Setup "let (chat, _, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let observer = SessionLock::observe( ThreadId::new(), \
       chat.app_event_tx.clone(), async { Ok(Box::pin(async { Ok(())" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:672 *)
let session_lock_stops_a_parked_call_and_ignores_its_late_notice_after_restart () =
  scenario
    [ Setup "let (mut chat, _, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let (observer, activate) = watch_session_lock(&chat, \
       thread_id);";
      Setup "let (opened, microphone) = tokio::sync::oneshot::channel();";
      Act "observer.start_media(move |registration| { let _ = \
       opened.send(registration);" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:716 *)
let session_lock_during_retry_cleanup_keeps_the_microphone_off () =
  scenario
    [ Setup "let (mut chat, _, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let first_attempt = chat.realtime_conversation.attempt_id;";
      Setup "let (observer, activate) = watch_session_lock(&chat, \
       thread_id);";
      Act "chat.realtime_conversation.session_lock = Some(observer);";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.on_realtime_webrtc_connected( first_attempt, \
       Err(codex_realtime_webrtc::ConnectionError::NegotiationTimed \
       Out), );";
      Check "assert_eq!( ops.try_recv().unwrap(), \
       AppCommand::RealtimeConversationStop { thread_id" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:761 *)
let startup_transport_close_before_peer_timeout_retries_once_and_ignores_old_result () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.realtime_conversation.attempt_id = 0;";
      Act "// The close can also overtake the backend's started \
       notification. chat.realtime_conversation.backend_started = \
       false;";
      Act "chat.on_realtime_conversation_closed(Some(\"transport_closed \
       \".into()));";
      Setup "let retry_attempt = chat.realtime_conversation.attempt_id;";
      Check "assert_ne!(retry_attempt, 0);";
      Check "assert_eq!( ( chat.realtime_conversation.phase, \
       chat.realtime_conversation.startup_retry, ch ... arting, \
       super::super::StartupRetry::Used, true, ) );";
      Check "assert!( ops.try_recv().is_err(), \"closed backend needs no \
       extra stop\" );";
      Setup "let rendered = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) => Some( cell.disp..." ]

(* src/chatwidget/realtime_tests/lifecycle.rs:831 *)
let startup_retry_never_retries_twice_or_retries_other_errors_or_active_sessions () =
  scenario
    [ Act "for (phase, budget, error) in [ ( \
       RealtimeConversationPhase::Starting, \
       super::super::StartupRetry::Used, \
       codex_realtime_webrtc::ConnectionError::Ne..." ]

(* src/chatwidget/realtime_tests/lifecycle.rs:869 *)
let failure_cleanup_does_not_attribute_stop_to_the_user () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "// A local failure initiates backend cleanup; its \
       acknowledgement is still \"requested\". \
       chat.realtime_conversation.phase = RealtimeConversationPhas...";
      Act "chat.realtime_conversation.failure_recorded = true;";
      Act "chat.on_realtime_error( format!( \"Failed to connect voice \
       mode: {}\", \
       codex_realtime_webrtc::ConnectionError::AudioDevices ), \
       RealtimeFailureCause::...";
      Act "chat.on_realtime_conversation_closed(Some(\"requested\".into \
       ()));";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Inactive );";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Setup "let rendered = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) => Some( cell.disp..." ]

(* src/chatwidget/realtime_tests/lifecycle.rs:904 *)
let acknowledged_stop_releases_voice_even_without_a_close_notification () =
  scenario
    [ Setup "let (mut chat, _, _, _) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.realtime_conversation.call = \
       Some(codex_realtime_webrtc::VoiceCall::new( \
       std::env::temp_dir().join(\"voice.lock\"), ));";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Stopping;";
      Act "chat.realtime_stop_submitted();";
      Check "assert!(chat.realtime_conversation.call.is_none());";
      Act "// Leaving the old terminal must not submit another stop by \
       thread ID. \
       assert!(chat.reset_realtime_conversation().is_none());" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:918 *)
let local_live_stop_waits_for_attachment_rejection_in_either_order () =
  scenario
    [ Act "for stop_first in [true, false] { ... }" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:957 *)
let local_live_attachment_that_succeeds_during_stop_still_waits_for_close () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Stopping;";
      Act "chat.realtime_conversation.live_attachment = \
       Some(super::super::LiveAttachment::Pending);";
      Act "chat.realtime_stop_submitted();";
      Act "chat.on_realtime_conversation_started();";
      Act "chat.on_realtime_error(\"connection lost\".into(), \
       RealtimeFailureCause::Backend);";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Stopping );";
      Act "chat.on_realtime_conversation_closed(Some(\"requested\".into \
       ()));";
      Check "assert!(!chat.realtime_conversation_is_running());" ]

(* src/chatwidget/realtime_tests/lifecycle.rs:973 *)
let takeover_during_attachment_frees_voice_controls_without_a_close () =
  scenario
    [ Setup "let (mut chat, _, _, _) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.realtime_conversation.thread_id = Some(ThreadId::new());";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Stopping;";
      Act "chat.realtime_conversation.taken_over = true;";
      Act "chat.realtime_stop_submitted();";
      Check "assert!(!chat.realtime_conversation_is_running());" ]

let all_scenarios =
  [ commit_realtime_history_events ();
    activate_voice ();
    start_voice_attempt_for_test ();
    activate_voice_for_thread ();
    user_item ();
    agent_item ();
    start_item ();
    complete_item ();
    finish_turn ();
    replay_preserves_typed_updates_before_voice_steers_the_turn ();
    in_progress_voice_replay_restores_the_late_reasoning_guard ();
    accepted_voice_answer_with_only_an_old_caption_returns_to_history_on_close ();
    unrelated_caption_started_before_speech_queue_keeps_answer_fallback ();
    done_only_caption_cannot_retire_a_newer_voice_answer ();
    captioned_voice_answer_does_not_duplicate_on_close ();
    restored_partial_caption_accepts_late_completion_without_duplicate_history ();
    empty_late_completion_discards_the_restored_partial ();
    complete_stale_handoff ();
    typed_turn_remains_a_normal_text_response_while_voice_is_active ();
    typed_steering_restores_normal_output_for_an_existing_voice_item ();
    newer_voice_steering_an_existing_typed_turn_is_spoken_once ();
    voice_handoff_preserves_started_typed_reasoning_but_hides_new_reasoning ();
    voice_delegation_without_transcript_can_steer_an_existing_typed_turn ();
    typed_agent_item_completes_visibly_after_voice_handoff ();
    stale_voice_handoff_after_newer_typed_input_is_never_spoken ();
    typed_submission_suppresses_old_speaker_audio ();
    late_voice_transcript_after_typed_input_cannot_revive_a_stale_handoff ();
    duplicate_delta_less_transcript_after_typed_input_cannot_revive_old_voice ();
    stale_voice_handoff_longer_than_the_display_limit_cannot_be_revived ();
    new_voice_handoff_without_transcript_still_speaks_after_a_typed_turn ();
    closing_voice_before_turn_completion_restores_the_delegated_answer_once ();
    delegated_voice_work_speaks_only_the_completed_final_answer_once ();
    delegation_started_before_peer_connection_keeps_its_voice_origin ();
    delegated_async_question_stays_local_and_expires_when_its_turn_ends ();
    typed_turn_running_during_peer_connection_stays_typed ();
    delegated_item_that_becomes_final_at_turn_completion_is_recoverable ();
    explicit_final_answer_can_explain_private_channel_markers ();
    newer_spoken_input_prevents_an_older_voice_turn_from_speaking ();
    newer_voice_delegation_on_the_same_turn_speaks_only_its_own_answer ();
    voice_cannot_start_in_a_side_conversation ();
    mute_during_startup_is_saved_before_the_offer_handle_exists ();
    voice_cannot_start_on_a_parent_owned_thread ();
    stopping_while_the_offer_is_pending_resets_the_session ();
    resetting_pending_voice_aborts_without_reporting_a_backend_session ();
    audio_failure_cancels_pending_voice_and_reports_the_device_error ();
    cloud_stop_finishes_if_the_peer_closes_before_the_stop_reply ();
    voice_waits_for_the_previous_session_to_close_before_restarting ();
    canceled_offer_is_ignored_after_a_new_start_attempt ();
    voice_startup_failure_preserves_the_specific_error ();
    previous_terminals_close_on_shared_thread_does_not_cancel_local_offer ();
    cloud_connection_replacement_can_end_a_call_before_started ();
    queued_provider_answer_is_rejected_before_takeover_wakeup_is_handled ();
    takeover_stops_the_original_thread_and_explains_why ();
    voice_becomes_active_only_after_backend_and_current_peer_are_ready ();
    voice_close_history_distinguishes_system_sleep ();
    system_sleep_stop_error_accounts_for_old_close_in_either_order ();
    sleep_stop_recovers_when_cleanup_fails_or_never_reports_a_close ();
    realtime_error_observed_before_sleep_remains_visible_if_dispatched_after_sleep ();
    voice_waits_for_peer_when_backend_starts_first ();
    startup_retry_waits_for_closed_then_uses_a_fresh_attempt_and_preserves_mute ();
    startup_retry_is_cancelled_while_waiting_for_backend_close ();
    watch_session_lock ();
    already_locked_session_prevents_microphone_startup ();
    session_lock_stops_a_parked_call_and_ignores_its_late_notice_after_restart ();
    session_lock_during_retry_cleanup_keeps_the_microphone_off ();
    startup_transport_close_before_peer_timeout_retries_once_and_ignores_old_result ();
    startup_retry_never_retries_twice_or_retries_other_errors_or_active_sessions ();
    failure_cleanup_does_not_attribute_stop_to_the_user ();
    acknowledged_stop_releases_voice_even_without_a_close_notification ();
    local_live_stop_waits_for_attachment_rejection_in_either_order ();
    local_live_attachment_that_succeeds_during_stop_still_waits_for_close ();
    takeover_during_attachment_frees_voice_controls_without_a_close () ]
