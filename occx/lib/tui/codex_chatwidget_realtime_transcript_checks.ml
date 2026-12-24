(* ChatWidget realtime transcript checks: body transcription. Upstream:
   src/chatwidget/realtime_tests/speech_recovery.rs (16),
   src/chatwidget/realtime_tests/transcripts.rs (30) at 52baeae
   (46 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   speech recovery after interruption/failure and live/finalized
   realtime transcript rendering, ordering and consolidation.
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

(* ---- src/chatwidget/realtime_tests/speech_recovery.rs ---- *)

(* src/chatwidget/realtime_tests/speech_recovery.rs:6 *)
let history_text () =
  scenario
    [ Act "std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) if \
       !cell.as_any().is::<FinalMessa..." ]

(* src/chatwidget/realtime_tests/speech_recovery.rs:21 *)
let paraphrased_voice_answers_do_not_reappear_on_overflow_or_stop () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let mut last_exchange = String::new();";
      Act "for index in 0..=super::super::MAX_PENDING_SPEECH_DELIVERIES { \
       ... }";
      Setup "let turn_id = format!(\"turn-{index}\");";
      Setup "let AppCommand::RealtimeConversationSpeech { delivery_id, .. } \
       = ops.try_recv().unwrap() else { panic!(\"completed voice turn \
       should queue speech\"); };";
      Act "chat.accept_realtime_speech(delivery_id);";
      Setup "let spoken = format!(\"Spoken paraphrase {index}\");";
      Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \
       spoken.clone());";
      Check "assert!( !last_exchange.contains(\"Backend answer\"), \"old \
       backend answer appeared during turn {index}\" );";
      Snapshot "insta::assert_snapshot!(\"paraphrased_voice_recovery\", \
       rendered);" ]

(* src/chatwidget/realtime_tests/speech_recovery.rs:75 *)
let cloud_delegated_answer_stays_in_text_transcript () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.pending_cloud_turn_settings = Some(Default::default());";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"voice-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>question</input></re \
       altime_delegation>\"), );";
      Act "complete_item( &mut chat, thread_id, turn_id, agent_item( \
       \"commentary\", \"Private commentary\", \
       Some(MessagePhase::Commentary), ), );";
      Act "complete_item( &mut chat, thread_id, turn_id, \
       agent_item(\"answer\", \"Cloud answer\", \
       Some(MessagePhase::FinalAnswer)), );";
      Act "chat.handle_server_notification( \
       ServerNotification::TurnCompleted(TurnCompletedNotification { \
       thread_id: thread_id.to_string(), turn: Turn { id: t..." ]

(* src/chatwidget/realtime_tests/speech_recovery.rs:128 *)
let failed_speech_recovers_only_for_the_current_input () =
  scenario
    [ Act "for superseded in [false, true] { ... }" ]

(* src/chatwidget/realtime_tests/speech_recovery.rs:175 *)
let delayed_voice_transcript_preserves_unspoken_text_fallback () =
  scenario
    [ Act "for completed_before_transcript in [false, true] { ... }";
      Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"voice-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>question</input></re \
       altime_delegation>\"), );";
      Act "complete_item(&mut chat, thread_id, turn_id, answer.clone());";
      Act "chat.on_realtime_transcript_done(\"user\".into(), \
       \"question\".into());";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Act "while events.try_recv().is_ok() { ... }";
      Act "if !completed_before_transcript { ... }";
      Snapshot "insta::allow_duplicates! { \
       insta::assert_snapshot!(history_text(&mut events), @\"• \
       Current answer\"); } assert!(ops.try_recv().is_err());" ]

(* src/chatwidget/realtime_tests/speech_recovery.rs:212 *)
let queued_voice_answers_return_to_history_once_if_voice_closes_before_delivery () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let mut deliveries = Vec::new();";
      Act "for (turn_id, item_id, text) in [ (\"first-turn\", \
       \"first-answer\", \"First answer\"), (\"second-turn\", \
       \"second-answer\", \"Second answer\"), ] { ... }";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>question</input></re \
       altime_delegation>\"), );";
      Check "assert_eq!(chat.realtime_conversation.pending_speech.len(), \
       2);";
      Act "while events.try_recv().is_ok() { ... }";
      Act "chat.stop_realtime_conversation();";
      Act "chat.reset_realtime_conversation();";
      Check "assert_eq!( rendered .iter() .filter(|line| \
       line.contains(\"First answer\")) .count(), 1 );";
      Check "assert_eq!( rendered .iter() .filter(|line| \
       line.contains(\"Second answer\")) .count(), 1 );" ]

(* src/chatwidget/realtime_tests/speech_recovery.rs:278 *)
let pending_voice_answers_stay_bounded_without_restoring_old_inputs () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let mut oldest_delivery_id = None;";
      Act "for index in 0..=2 * \
       super::super::MAX_PENDING_SPEECH_DELIVERIES { ... }";
      Act "if index == super::super::MAX_PENDING_SPEECH_DELIVERIES + 1 { \
       ... }";
      Act "if index == 0 { ... }";
      Act "oldest_delivery_id = Some(delivery_id);";
      Check "assert_eq!( chat.realtime_conversation.pending_speech.len(), \
       super::super::MAX_PENDING_SPEECH_DELIVERIES );";
      Check "assert!(!chat.has_pending_realtime_speech(oldest_delivery_id \
       .unwrap()));";
      Check "assert!(ops.try_recv().is_err());";
      Check "assert_eq!( \
       chat.take_undelivered_realtime_speech_for_replay(), vec![( \
       thread_id, format!(\"t ... {last}\"), \
       Some(MessagePhase::FinalAnswer), ), )] );" ]

(* src/chatwidget/realtime_tests/speech_recovery.rs:352 *)
let delegated_analysis_never_enters_history_on_completion_overflow_or_stop () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"private-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>question</input></re \
       altime_delegation>\"), );";
      Setup "let private_items = [ agent_item( \"analysis\", \"[ANALYSIS] \
       private thought\", /*phase*/ None, ), agent_item( \
       \"commentary\", \"private commentary\", Some...";
      Check "assert!(chat.realtime_conversation.pending_speech.is_empty() \
       );";
      Act "for index in 0..=super::super::MAX_PENDING_SPEECH_DELIVERIES { \
       ... }";
      Setup "let turn_id = format!(\"answer-turn-{index}\");";
      Act "start_item( &mut chat, thread_id, &turn_id, \
       user_item(\"<realtime_delegation><input>question</input></re \
       altime_delegation>\"), );";
      Setup "let answer = agent_item( &format!(\"answer-{index}\"), \
       &format!(\"Public answer {index}\"), \
       Some(MessagePhase::FinalAnswer), );";
      Act "while let Ok(event) = events.try_recv() { ... }" ]

(* src/chatwidget/realtime_tests/speech_recovery.rs:428 *)
let delegated_reasoning_never_enters_live_history () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"private-reasoning-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>question</input></re \
       altime_delegation>\"), );";
      Act "chat.config.show_raw_agent_reasoning = true;";
      Act "for notification in [ \
       ServerNotification::ReasoningSummaryPartAdded(ReasoningSumma \
       ryPartAddedNotification { thread_id: thread_id.to_string(), \
       turn_..." ]

(* src/chatwidget/realtime_tests/speech_recovery.rs:598 *)
let answer_exceeding_speech_budget_is_shown_in_full_instead () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"text-only-final-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>question</input></re \
       altime_delegation>\"), );";
      Act "while events.try_recv().is_ok() { ... }";
      Setup "let answer = agent_item(\"text-only-answer\", &text, \
       Some(MessagePhase::FinalAnswer));";
      Act "start_item(&mut chat, thread_id, turn_id, answer.clone());";
      Act "complete_item(&mut chat, thread_id, turn_id, answer.clone());";
      Check "assert!( ops.try_recv().is_err(), \"an over-budget answer must \
       not be clipped for speech\" );";
      Check "assert!(chat.realtime_conversation.pending_speech.is_empty() \
       );";
      Setup "let rendered = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) if !cell.as_any()...." ]

(* src/chatwidget/realtime_tests/speech_recovery.rs:651 *)
let oversized_delegated_answer_remains_in_normal_history () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"large-final-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>question</input></re \
       altime_delegation>\"), );";
      Setup "let answer = agent_item( \"large-answer\", &\"word \
       \".repeat(super::super::MAX_PENDING_SPEECH_ITEM_BYTES / 5), \
       Some(MessagePhase::FinalAnswer), );";
      Act "complete_item(&mut chat, thread_id, turn_id, answer.clone());";
      Act "finish_turn( &mut chat, thread_id, turn_id, vec![answer], \
       TurnStatus::Completed, );";
      Check "assert!(chat.realtime_conversation.pending_speech.is_empty() \
       );";
      Check "assert!(ops.try_recv().is_err());";
      Check "assert!(events.try_recv().is_ok());";
      Check "assert_eq!( chat.transcript.last_completed_agent_message, \
       Some((turn_id.to_string(), \"large-answer\".to_string())) );" ]

(* src/chatwidget/realtime_tests/speech_recovery.rs:686 *)
let final_item_that_grows_after_completion_is_not_queued_without_recovery () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"expanded-final-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>question</input></re \
       altime_delegation>\"), );";
      Setup "let short = agent_item(\"expanded-answer\", \"short\", \
       Some(MessagePhase::FinalAnswer));";
      Act "complete_item(&mut chat, thread_id, turn_id, short);";
      Setup "let expanded_text = \"word \
       \".repeat(super::super::MAX_PENDING_SPEECH_ITEM_BYTES / 5);";
      Setup "let expanded = agent_item( \"expanded-answer\", \
       &expanded_text, Some(MessagePhase::FinalAnswer), );";
      Check "assert!(chat.realtime_conversation.pending_speech.is_empty() \
       );";
      Check "assert!(ops.try_recv().is_err());";
      Setup "let recovered = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) => Some(cell.raw_..." ]

(* src/chatwidget/realtime_tests/speech_recovery.rs:728 *)
let interrupted_voice_delegation_never_speaks_a_completed_item () =
  scenario
    [ Setup "let (mut chat, _sender, _events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let turn_id = \"interrupted-turn\";";
      Act "start_item( &mut chat, thread_id, turn_id, \
       user_item(\"<realtime_delegation><input>stop \
       me</input></realtime_delegation>\"), );";
      Setup "let answer = agent_item(\"answer\", \"Never say this\", \
       Some(MessagePhase::FinalAnswer));";
      Act "start_item(&mut chat, thread_id, turn_id, answer.clone());";
      Act "complete_item(&mut chat, thread_id, turn_id, answer.clone());";
      Act "finish_turn( &mut chat, thread_id, turn_id, vec![answer], \
       TurnStatus::Interrupted, );";
      Check "assert!(ops.try_recv().is_err());" ]

(* src/chatwidget/realtime_tests/speech_recovery.rs:753 *)
let replay_projects_the_delegated_request_without_internal_xml () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.replay_thread_item( user_item( \
       \"<realtime_delegation><input>show &lt;code&gt; &amp; \
       tests</input></realtime_delegation>\", ), \
       \"old-turn\".to_str...";
      Setup "let Ok(AppEvent::InsertHistoryCell(cell)) = events.try_recv() \
       else { panic!(\"a resumed voice delegation should preserve the \
       original user request\")...";
      Setup "let rendered = cell .display_lines(/*width*/ 80) .into_iter() \
       .map(|line| line.to_string()) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert!(rendered.contains(\"show <code> & tests\"));";
      Check "assert!(!rendered.contains(\"realtime_delegation\"));";
      Check "assert!(ops.try_recv().is_err());" ]

(* src/chatwidget/realtime_tests/speech_recovery.rs:778 *)
let locally_typed_delegation_shaped_text_keeps_its_normal_answer () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let typed_text = \"<realtime_delegation><input>explain this \
       xml</input></realtime_delegation>\";";
      Act "chat.note_realtime_typed_input(typed_text);";
      Setup "let turn_id = \"typed-xml-turn\";";
      Act "start_item(&mut chat, thread_id, turn_id, answer.clone());";
      Act "complete_item(&mut chat, thread_id, turn_id, answer.clone());";
      Act "finish_turn( &mut chat, thread_id, turn_id, vec![answer], \
       TurnStatus::Completed, );";
      Setup "let mut saw_answer = false;";
      Check "assert!(saw_answer);";
      Check "assert!(ops.try_recv().is_err());" ]

(* src/chatwidget/realtime_tests/speech_recovery.rs:812 *)
let new_user_input_invalidates_already_queued_voice_speech () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.realtime_conversation.attempt_id = 4;";
      Setup "let generation = chat.realtime_conversation.input_generation;";
      Check "assert!(chat.is_current_realtime_attempt(thread_id, \
       /*attempt_id*/ 4, generation));";
      Act "chat.note_realtime_typed_input(\"newer typed message\");";
      Check "assert!(!chat.is_current_realtime_attempt(thread_id, \
       /*attempt_id*/ 4, generation));";
      Act "chat.on_realtime_transcript_done(\"user\".to_string(), \"newer \
       spoken message\".to_string());";
      Check "assert!(!chat.is_current_realtime_attempt(thread_id, \
       /*attempt_id*/ 4, generation));" ]

(* ---- src/chatwidget/realtime_tests/transcripts.rs ---- *)

(* src/chatwidget/realtime_tests/transcripts.rs:6 *)
let seed_interleaved_partials () =
  scenario
    [ Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \
       \"First \".into());";
      Act "chat.on_realtime_transcript_delta(\"user\".into(), \
       \"Correction\".into());";
      Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \
       \"answer\".into());" ]

(* src/chatwidget/realtime_tests/transcripts.rs:13 *)
let interleaved_transcripts_keep_interrupted_speech_suppressed () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \"The \
       long answer\".into());";
      Act "chat.on_realtime_transcript_delta(\"user\".into(), \"Actually, \
       \".into());";
      Setup "let generation = chat.realtime_conversation.input_generation;";
      Check "assert_eq!( \
       chat.realtime_conversation.speaker_suppression_generation, \
       Some(generation) );";
      Act "chat.on_realtime_transcript_done(\"user\".into(), \"Actually, \
       make it short\".into());";
      Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \" and \
       going\".into());";
      Act "chat.on_realtime_transcript_done(\"assistant\".into(), \"The \
       long answer keeps going\".into());";
      Check "assert_eq!( \
       chat.realtime_conversation.speaker_suppression_generation, \
       Some(generation) );";
      Check "assert!( chat.realtime_conversation \
       .speaker_suppression_generation .is_none() );" ]

(* src/chatwidget/realtime_tests/transcripts.rs:42 *)
let delayed_user_transcript_suppresses_old_audio_after_microphone_mute () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \"Old \
       answer\".into());";
      Act "chat.realtime_conversation.microphone_muted = true;";
      Act "chat.on_realtime_transcript_delta(\"user\".into(), \
       \"Actually\".into());";
      Check "assert_eq!( ( chat.realtime_conversation.microphone_muted, \
       chat.realtime_conversation.speake ... \
       ome(chat.realtime_conversation.input_generation)) );" ]

(* src/chatwidget/realtime_tests/transcripts.rs:60 *)
let interleaved_transcripts_do_not_discard_the_interrupting_request () =
  scenario
    [ Setup "let (mut chat, _sender, _events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \"The \
       long answer\".into());";
      Act "chat.on_realtime_transcript_delta(\"user\".into(), \"Actually, \
       \".into());";
      Setup "let generation = chat.realtime_conversation.input_generation;";
      Act "chat.on_realtime_transcript_delta(\"user\".into(), \"make it \
       short\".into());";
      Act "chat.on_realtime_transcript_done(\"assistant\".into(), \"The \
       long answer keeps going\".into());";
      Act "chat.on_realtime_transcript_done(\"user\".into(), \"Actually, \
       make it short\".into());";
      Setup "let answer = agent_item( \"short-answer\", \"Short answer\", \
       Some(MessagePhase::FinalAnswer), );";
      Act "start_item(&mut chat, thread_id, turn_id, answer.clone());";
      Check "assert!(matches!( ops.try_recv(), \
       Ok(AppCommand::RealtimeConversationSpeech { input_generation, \
       text, .." ]

(* src/chatwidget/realtime_tests/transcripts.rs:101 *)
let completed_user_transcript_keeps_the_old_assistant_turn_suppressed () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \"Old \
       answer\".into());";
      Act "chat.on_realtime_transcript_done(\"user\".into(), \"Stop, I \
       have a correction\".into());";
      Setup "let generation = chat.realtime_conversation.input_generation;";
      Act "chat.on_realtime_transcript_done(\"assistant\".into(), \"Old \
       answer\".into());";
      Check "assert_eq!( \
       chat.realtime_conversation.speaker_suppression_generation, \
       Some(generation) );";
      Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \
       \"Go\".into());";
      Act "chat.on_realtime_transcript_done(\"assistant\".into(), \"Go \
       ahead\".into());";
      Check "assert!( chat.realtime_conversation \
       .speaker_suppression_generation .is_none() );" ]

(* src/chatwidget/realtime_tests/transcripts.rs:122 *)
let final_only_assistant_transcript_cannot_release_an_interruption () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.realtime_conversation.speaker_level = 1;";
      Act "chat.on_realtime_transcript_delta(\"user\".into(), \
       \"Stop\".into());";
      Setup "let generation = chat.realtime_conversation.input_generation;";
      Act "chat.on_realtime_transcript_done(\"user\".into(), \
       \"Stop\".into());";
      Act "chat.on_realtime_transcript_done(\"assistant\".into(), \"Late \
       old answer\".into());";
      Check "assert_eq!( \
       chat.realtime_conversation.speaker_suppression_generation, \
       Some(generation) );" ]

(* src/chatwidget/realtime_tests/transcripts.rs:139 *)
let transcript_deltas_track_the_current_speaker () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Active;";
      Setup "let owner = |chat: &ChatWidget| \
       chat.realtime_conversation.speaker_suppression_generation;";
      Act "chat.on_realtime_transcript_delta(\"user\".to_string(), \
       \"Hello \".to_string());";
      Act "chat.on_realtime_transcript_delta(\"user\".to_string(), \
       \"there\".to_string());";
      Check "assert_eq!( ( \
       chat.realtime_conversation.transcript_role.as_deref(), \
       chat.realtime_conversat ... nscript.as_str() ), \
       (Some(\"user\"), \"Hello there\") );";
      Check "assert!(owner(&chat).is_none());";
      Check "assert!(owner(&chat).is_none());";
      Check "assert_eq!( ( \
       chat.realtime_conversation.transcript_role.as_deref(), \
       chat.realtime_conversation.transcript.as_str() ), \
       (Some(\"assistant\"), \"Hi\") );";
      Check "assert_eq!(owner(&chat), Some(generation));";
      Check "assert!(owner(&chat).is_none());" ]

(* src/chatwidget/realtime_tests/transcripts.rs:196 *)
let reduced_motion_keeps_user_transcripts_hidden_until_finalized () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.local_settings.tui.animations = false;";
      Act "activate_voice(&mut chat);";
      Act "chat.update_realtime_footer();";
      Act "chat.on_realtime_transcript_delta(\"user\".to_string(), \"pick \
       a \".to_string());";
      Check "assert!(chat.active_cell_transcript_lines(/*width*/ \
       80).is_none());";
      Check "assert!(events.try_recv().is_err());";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Check "assert!(chat.active_cell_transcript_lines(/*width*/ \
       80).is_none());";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Check "assert!(events.try_recv().is_err());" ]

(* src/chatwidget/realtime_tests/transcripts.rs:225 *)
let unexpected_voice_close_preserves_partial_transcripts_once () =
  scenario
    [ Act "for (role, text) in [ (\"user\", \"Part of my request\"), \
       (\"assistant\", \"Part of the answer\"), ] { ... }";
      Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_delta(role.to_string(), \
       text.to_string());";
      Act "chat.on_realtime_conversation_closed(/*reason*/ None);";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Act "while let Ok(event) = events.try_recv() { ... }";
      Act "if let AppEvent::InsertHistoryCell(cell) = event { ... }";
      Check "assert_eq!(appearances, 1, \"{role} transcript should be \
       preserved once\");";
      Check "assert!(chat.active_cell_transcript_lines(/*width*/ \
       80).is_none());";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Inactive );" ]

(* src/chatwidget/realtime_tests/transcripts.rs:257 *)
let interleaved_partial_transcripts_survive_voice_close () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "seed_interleaved_partials(&mut chat);";
      Act "chat.on_realtime_conversation_closed(/*reason*/ None);";
      Act "chat.on_realtime_transcript_done(\"user\".into(), \
       \"Correction\".into());";
      Act "chat.on_realtime_transcript_done(\"assistant\".into(), \"First \
       answer\".into());";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Setup "let rendered = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) => Some( cell.disp..." ]

(* src/chatwidget/realtime_tests/transcripts.rs:286 *)
let interleaved_partials_transfer_once_on_thread_switch () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "seed_interleaved_partials(&mut chat);";
      Setup "let cells = chat.take_realtime_transcript_cells_for_replay();";
      Setup "let rendered = cells .iter() .map(|record| \
       record.text.as_str()) .collect::<String>();";
      Check "assert_eq!(cells.len(), 2);";
      Check "assert_eq!(rendered.matches(\"Correction\").count(), 1);";
      Check "assert_eq!(rendered.matches(\"First answer\").count(), 1);";
      Check "assert!(chat.take_realtime_transcript_cells_for_replay().is_ \
       empty());" ]

(* src/chatwidget/realtime_tests/transcripts.rs:303 *)
let intentional_stop_preserves_both_interleaved_partials_once () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "seed_interleaved_partials(&mut chat);";
      Act "chat.stop_realtime_conversation();";
      Act "chat.on_realtime_conversation_closed(/*reason*/ None);";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Setup "let rendered = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) => Some( cell.disp..." ]

(* src/chatwidget/realtime_tests/transcripts.rs:330 *)
let stopping_voice_keeps_the_complete_late_final_caption () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \
       \"First \".into());";
      Act "chat.finish_realtime_partial_transcripts();";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Stopping;";
      Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \"and \
       last\".into());";
      Act "chat.on_realtime_transcript_done(\"assistant\".into(), \"First \
       and last\".into());";
      Act "chat.on_realtime_conversation_closed(Some(\"requested\".into \
       ()));";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Setup "let rendered = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) => Some( cell.disp..." ]

(* src/chatwidget/realtime_tests/transcripts.rs:361 *)
let separate_late_finals_with_a_shared_prefix_keep_both_full_captions () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Stopping;";
      Act "chat.on_realtime_transcript_done(\"assistant\".into(), \
       \"Hello\".into());";
      Act "chat.on_realtime_transcript_done(\"assistant\".into(), \"Hello \
       again\".into());";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Setup "let captions = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) => Some( cell.disp..." ]

(* src/chatwidget/realtime_tests/transcripts.rs:385 *)
let direct_reset_preserves_both_partial_speakers_for_replay () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \
       \"First \".into());";
      Act "chat.on_realtime_transcript_delta(\"user\".into(), \
       \"Correction\".into());";
      Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \
       \"answer\".into());";
      Act "chat.reset_realtime_conversation();";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Setup "let records = \
       chat.take_realtime_transcript_cells_for_replay();";
      Check "assert_eq!( records .into_iter() .map(|record| (record.role, \
       record.text)) .collect::<Vec<_> ... stant\".to_string(), \
       \"First answer\".to_string()) ] );";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Setup "let rendered = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) => Some( cell.disp..." ]

(* src/chatwidget/realtime_tests/transcripts.rs:423 *)
let stopping_voice_preserves_the_live_transcript_once () =
  scenario
    [ Act "for command in [\"/voice\", \"/voice stop\"] { ... }";
      Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.local_settings.tui.animations = true;";
      Act "activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_done(\"user\".to_string(), \
       \"Earlier question\".to_string());";
      Act "chat.on_realtime_conversation_closed(/*reason*/ None);";
      Act "chat.stop_realtime_conversation();";
      Check "assert_eq!( chat.realtime_conversation.phase, \
       RealtimeConversationPhase::Inactive );";
      Check "assert!(chat.active_cell_transcript_key().is_none());";
      Check "assert!(cell.transcript_animation_tick().is_none());";
      Snapshot "insta::allow_duplicates! { \
       insta::assert_snapshot!(rendered.join(\"\\n\"), @r\" › Earlier \
       question • Earlier answer • Answer in progress \"); }" ]

(* src/chatwidget/realtime_tests/transcripts.rs:477 *)
let transcript_completion_waits_for_normal_agent_stream_consolidation () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.on_agent_message_delta(\"normal typed \
       output\".to_string());";
      Act "chat.on_realtime_transcript_done(\"assistant\".to_string(), \
       \"voice output\".to_string());";
      Act "chat.on_realtime_transcript_delta( \"assistant\".to_string(), \
       \"unfinished voice output\".to_string(), );";
      Check "assert_eq!(chat.realtime_conversation.pending_history_cells. \
       len(), 2);";
      Check "assert!( cell.display_lines(/*width*/ 80) .iter() .all(|line| \
       !line.to_string().contains(\"voice output\")) );";
      Act "chat.note_stream_consolidation_completed();";
      Act "chat.flush_realtime_transcript_history();";
      Setup "let mut rendered = Vec::new();";
      Check "assert_eq!( rendered, [ \"• normal typed output\", \"• voice \
       output\", \"• unfinished voice output\" ] );" ]

(* src/chatwidget/realtime_tests/transcripts.rs:527 *)
let transcript_handoff_moves_deferred_repeats_and_partial_once () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.local_settings.tui.animations = false;";
      Act "activate_voice(&mut chat);";
      Act "chat.on_agent_message_delta(\"ordinary stream\".to_string());";
      Act "for _ in 0..super::super::MAX_PENDING_TRANSCRIPT_CELLS { ... }";
      Check "assert_eq!( \
       chat.realtime_conversation.pending_history_cells.len(), \
       super::super::MAX_PENDING_TRANSCRIPT_CELLS );";
      Check "assert_eq!(cells.len(), \
       super::super::MAX_PENDING_TRANSCRIPT_CELLS + 1);";
      Check "assert!(chat.take_realtime_transcript_cells_for_replay().is_ \
       empty());";
      Act "chat.restore_realtime_transcript_cells(cells);";
      Act "chat.finalize_completed_assistant_message(\"ordinary stream\", \
       /*phase*/ None);";
      Setup "let rendered = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) => Some( cell.tran..." ]

(* src/chatwidget/realtime_tests/transcripts.rs:579 *)
let dropped_deferred_captions_do_not_return_on_thread_replacement () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.on_agent_message_delta(\"ordinary stream\".to_string());";
      Act "for index in 0..(super::super::MAX_PENDING_TRANSCRIPT_CELLS + \
       2) { ... }";
      Act "chat.on_realtime_transcript_done(\"assistant\".into(), \
       format!(\"caption {index}\"));";
      Check "assert_eq!( \
       chat.realtime_conversation.pending_history_cells.len(), \
       super::super::MAX_PENDING_TRANSCRIPT_CELLS );";
      Setup "let records = \
       chat.take_realtime_transcript_cells_for_replay();";
      Check "assert_eq!(records.len(), \
       super::super::MAX_PENDING_TRANSCRIPT_CELLS);";
      Check "assert_eq!( records.front().map(|record| \
       record.text.as_str()), Some(\"caption 2\") );";
      Check "assert_eq!( records.back().map(|record| record.text.as_str()), \
       Some(\"caption 33\") );" ]

(* src/chatwidget/realtime_tests/transcripts.rs:604 *)
let transcripts_are_preserved_while_the_peer_is_connecting () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.realtime_conversation.backend_started = true;";
      Act "chat.on_realtime_transcript_delta(\"assistant\".to_string(), \
       \"Hello\".to_string());";
      Check "assert_eq!( ( \
       chat.realtime_conversation.transcript_role.as_deref(), \
       chat.realtime_conversat ... nscript.as_str(), ), \
       (Some(\"assistant\"), \"Hello\") );";
      Act "chat.on_realtime_transcript_done(\"assistant\".to_string(), \
       \"Hello there\".to_string());";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Setup "let Ok(AppEvent::InsertHistoryCell(cell)) = events.try_recv() \
       else { panic!(\"voice should preserve transcripts received \
       before the peer connects\"); };";
      Check "assert!( cell.display_lines(/*width*/ 80) .iter() .any(|line| \
       line.to_string().contains(\"Hello there\")) );";
      Check "assert_eq!( ( chat.realtime_conversation.phase, \
       chat.realtime_conversation.transcript_role.a ... , \
       (RealtimeConversationPhase::Starting, None, \"\") );" ]

(* src/chatwidget/realtime_tests/transcripts.rs:641 *)
let transcript_deltas_keep_a_bounded_utf8_suffix () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Active;";
      Act "chat.on_realtime_transcript_delta(\"user\".to_string(), \
       \"é\".repeat(600));";
      Act "chat.on_realtime_transcript_delta(\"user\".to_string(), \
       \"done\".to_string());";
      Check "assert_eq!( chat.realtime_conversation.transcript, \
       format!(\"{}done\", \"é\".repeat(510)) );" ]

(* src/chatwidget/realtime_tests/transcripts.rs:655 *)
let completed_transcript_is_added_to_history_and_clears_the_caption () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Active;";
      Act "chat.on_realtime_transcript_delta(\"assistant\".to_string(), \
       \"Hello\".to_string());";
      Act "chat.on_realtime_transcript_done(\"assistant\".to_string(), \
       \"Hello there\".to_string());";
      Act "chat.on_realtime_transcript_done(\"user\".to_string(), \"Can \
       you hear me?\".to_string());";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Act "while let Ok(event) = events.try_recv() { ... }";
      Act "if let AppEvent::InsertHistoryCell(cell) = event { ... }";
      Act "rendered.extend( cell.display_lines(/*width*/ 80) .into_iter() \
       .map(|line| line.to_string()), );";
      Check "assert_eq!( ( \
       chat.realtime_conversation.transcript_role.as_deref(), \
       chat.realtime_conversation.transcript.as_str(), ), (None, \
       \"\") );";
      Snapshot "insta::assert_snapshot!(rendered.join(\"\\n\"));" ]

(* src/chatwidget/realtime_tests/transcripts.rs:686 *)
let completed_transcript_preserves_the_other_speakers_caption () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Active;";
      Act "chat.on_realtime_transcript_delta(\"assistant\".to_string(), \
       \"Still speaking\".to_string());";
      Act "chat.on_realtime_transcript_done(\"user\".to_string(), \
       \"Interruption\".to_string());";
      Check "assert_eq!( ( \
       chat.realtime_conversation.transcript_role.as_deref(), \
       chat.realtime_conversat ... s_str(), ), (Some(\"assistant\"), \
       \"Still speaking\") );" ]

(* src/chatwidget/realtime_tests/transcripts.rs:703 *)
let live_voice_split_flap_animates_without_changing_final_history () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.local_settings.tui.animations = true;";
      Act "activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_delta(\"assistant\".to_string(), \
       \"gate 73\".to_string());";
      Setup "let Some(cell) = \
       chat.realtime_conversation.live_transcript_cell.as_ref() else \
       { panic!(\"live voice transcripts should have an animation \
       cell\"); };";
      Check "assert_eq!(cell.raw_lines()[0].to_string(), \"gate 73\");";
      Check "assert!( chat.active_cell_transcript_key() .is_some_and(|key| \
       { key.animation_tick.is_some()" ]

(* src/chatwidget/realtime_tests/transcripts.rs:736 *)
let spoken_user_transcript_preserves_red_chevron_and_canonical_history () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_delta(\"user\".to_string(), \" \
       hello\".to_string());";
      Setup "let marker = chat .realtime_conversation .live_transcript_cell \
       .as_ref() .unwrap() .display_lines(/*width*/ 32) .into_iter() \
       .flat_map(|line| line....";
      Check "assert_eq!(marker.style.fg, Some(ratatui::style::Color::Red));";
      Check "assert!( marker .style .add_modifier \
       .contains(ratatui::style::Modifier::BOLD) );";
      Check "assert_eq!(chat.realtime_conversation.transcript, \" hello \
       world\");";
      Act "chat.on_realtime_transcript_done(\"user\".to_string(), \" \
       hello world\".to_string());";
      Act "commit_realtime_history_events(&mut chat, &mut events);";
      Check "assert!(cell.as_any().is::<crate::history_cell::UserHistoryC \
       ell>());";
      Check "assert!( cell.display_lines(/*width*/ 32) .iter() .any(|line| \
       line.to_string() == \"› hello world\") );" ]

(* src/chatwidget/realtime_tests/transcripts.rs:776 *)
let quiet_voice_turns_accept_audio_before_assistant_captions () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "for user_delta in [Some(\"First question\"), None, \
       Some(\"Third question\")] { ... }";
      Act "if let Some(delta) = user_delta { ... }";
      Act "chat.on_realtime_transcript_delta(\"user\".into(), \
       delta.into());";
      Check "assert_eq!( \
       chat.realtime_conversation.speaker_suppression_generation, \
       None );";
      Act "chat.on_realtime_transcript_done(\"user\".into(), \
       \"Question\".into());";
      Act "// Audio can arrive before captions: keep the helper accepting \
       it now. assert_eq!( \
       chat.realtime_conversation.speaker_suppression_generation, \
       None );";
      Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \
       \"Answer\".into());";
      Act "chat.on_realtime_transcript_done(\"assistant\".into(), \
       \"Answer\".into());" ]

(* src/chatwidget/realtime_tests/transcripts.rs:799 *)
let new_voice_turn_interrupts_uncaptioned_queued_speech () =
  scenario
    [ Act "use super::super::PendingRealtimeSpeech;";
      Act "use super::super::PendingSpeechState;";
      Act "for (state, captioned, expected) in [ \
       (PendingSpeechState::Queued(1), false, Some(1)), \
       (PendingSpeechState::Accepted, false, Some(1)), \
       (PendingSpee..." ]

(* src/chatwidget/realtime_tests/transcripts.rs:830 *)
let completed_user_caption_stays_visible_until_history_commit () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.local_settings.tui.animations = false;";
      Act "chat.on_realtime_transcript_delta(\"user\".into(), \"Keep \
       these words visible\".into());";
      Act "chat.on_realtime_transcript_done(\"user\".into(), \"Keep these \
       words visible.\".into());";
      Snapshot "insta::assert_snapshot!(visible.iter().map(ToString::to_stri \
       ng).collect::<Vec<_>>().join(\"\\n\"), @r\" › Keep these words \
       visible. \");";
      Check "assert!(chat.active_cell_transcript_key().is_some());";
      Act "// Streaming output can postpone insertion, but must not \
       postpone display. chat.on_agent_message_delta(\"An earlier \
       answer\".into());";
      Check "assert!(chat.take_realtime_transcript_history().is_empty());";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Keep these words visible.\"));";
      Setup "let history = std::iter::from_fn(|| events.try_recv().ok()) \
       .filter_map(|event| { if let AppEvent::InsertHistoryCell(cell) \
       = event { Some(cell)" ]

(* src/chatwidget/realtime_tests/transcripts.rs:872 *)
let animated_interleaved_captions_keep_settled_words_visible () =
  scenario
    [ Setup "let words = \"Keep these words visible\";";
      Setup "let mut settled = Vec::new();";
      Act "for (first, second) in [(\"user\", \"assistant\"), \
       (\"assistant\", \"user\")] { ... }";
      Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(words));";
      Check "assert!(key.animation_tick.is_some());";
      Act "tokio::time::sleep(std::time::Duration::from_millis(/*millis \
       */ 750)).await;";
      Setup "let overlay = chat.active_cell_transcript_lines(/*width*/ \
       80).unwrap();";
      Check "assert_eq!(history.len(), 2);";
      Snapshot "insta::assert_snapshot!(settled.join(\"\\n\"), @\" user first: \
       › Keep these words visible please ... Other speaker. • Keep \
       these words visible please \");" ]

(* src/chatwidget/realtime_tests/transcripts.rs:928 *)
let empty_interleaved_caption_completion_invalidates_overlay () =
  scenario
    [ Act "for phase in [ RealtimeConversationPhase::Active, \
       RealtimeConversationPhase::Stopping, ] { ... }";
      Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.local_settings.tui.animations = false;";
      Act "chat.on_realtime_transcript_delta(\"assistant\".into(), \
       \"Discard this caption\".into());";
      Act "chat.realtime_conversation.phase = phase;";
      Setup "let previous_key = chat.active_cell_transcript_key().unwrap();";
      Act "chat.on_realtime_transcript_done(\"assistant\".into(), \
       String::new());";
      Check "assert_ne!(Some(previous_key), \
       chat.active_cell_transcript_key());";
      Check "assert!(chat.active_cell_transcript_lines(/*width*/ \
       80).is_none());";
      Check "assert_eq!(chat.realtime_conversation.transcript, \"Keep this \
       caption\");" ]

let all_scenarios =
  [ history_text ();
    paraphrased_voice_answers_do_not_reappear_on_overflow_or_stop ();
    cloud_delegated_answer_stays_in_text_transcript ();
    failed_speech_recovers_only_for_the_current_input ();
    delayed_voice_transcript_preserves_unspoken_text_fallback ();
    queued_voice_answers_return_to_history_once_if_voice_closes_before_delivery ();
    pending_voice_answers_stay_bounded_without_restoring_old_inputs ();
    delegated_analysis_never_enters_history_on_completion_overflow_or_stop ();
    delegated_reasoning_never_enters_live_history ();
    answer_exceeding_speech_budget_is_shown_in_full_instead ();
    oversized_delegated_answer_remains_in_normal_history ();
    final_item_that_grows_after_completion_is_not_queued_without_recovery ();
    interrupted_voice_delegation_never_speaks_a_completed_item ();
    replay_projects_the_delegated_request_without_internal_xml ();
    locally_typed_delegation_shaped_text_keeps_its_normal_answer ();
    new_user_input_invalidates_already_queued_voice_speech ();
    seed_interleaved_partials ();
    interleaved_transcripts_keep_interrupted_speech_suppressed ();
    delayed_user_transcript_suppresses_old_audio_after_microphone_mute ();
    interleaved_transcripts_do_not_discard_the_interrupting_request ();
    completed_user_transcript_keeps_the_old_assistant_turn_suppressed ();
    final_only_assistant_transcript_cannot_release_an_interruption ();
    transcript_deltas_track_the_current_speaker ();
    reduced_motion_keeps_user_transcripts_hidden_until_finalized ();
    unexpected_voice_close_preserves_partial_transcripts_once ();
    interleaved_partial_transcripts_survive_voice_close ();
    interleaved_partials_transfer_once_on_thread_switch ();
    intentional_stop_preserves_both_interleaved_partials_once ();
    stopping_voice_keeps_the_complete_late_final_caption ();
    separate_late_finals_with_a_shared_prefix_keep_both_full_captions ();
    direct_reset_preserves_both_partial_speakers_for_replay ();
    stopping_voice_preserves_the_live_transcript_once ();
    transcript_completion_waits_for_normal_agent_stream_consolidation ();
    transcript_handoff_moves_deferred_repeats_and_partial_once ();
    dropped_deferred_captions_do_not_return_on_thread_replacement ();
    transcripts_are_preserved_while_the_peer_is_connecting ();
    transcript_deltas_keep_a_bounded_utf8_suffix ();
    completed_transcript_is_added_to_history_and_clears_the_caption ();
    completed_transcript_preserves_the_other_speakers_caption ();
    live_voice_split_flap_animates_without_changing_final_history ();
    spoken_user_transcript_preserves_red_chevron_and_canonical_history ();
    quiet_voice_turns_accept_audio_before_assistant_captions ();
    new_voice_turn_interrupts_uncaptioned_queued_speech ();
    completed_user_caption_stays_visible_until_history_commit ();
    animated_interleaved_captions_keep_settled_words_visible ();
    empty_interleaved_caption_completion_invalidates_overlay () ]
