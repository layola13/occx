(* ChatWidget reasoning, security, session-model and side checks: body transcription. Upstream:
   src/chatwidget/tests/reasoning_status_tests.rs (10),
   src/chatwidget/tests/replay_render_tests.rs (3),
   src/chatwidget/tests/review_picker_tests.rs (1),
   src/chatwidget/tests/security_setup_tests.rs (7),
   src/chatwidget/tests/session_model_selection_tests.rs (9),
   src/chatwidget/tests/side.rs (14),
   src/chatwidget/tests/skills_summary_tests.rs (1) at 52baeae
   (45 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   reasoning status, replay rendering, review picker, security setup,
   session model selection, side conversations and skills summary.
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

(* ---- src/chatwidget/tests/reasoning_status_tests.rs ---- *)

(* src/chatwidget/tests/reasoning_status_tests.rs:36 *)
let assert_heading () =
  scenario
    [ Setup "let row = chat.bottom_pane.status_widget_mut().unwrap();";
      Act "for &ms in times_ms { ... }" ]

(* src/chatwidget/tests/reasoning_status_tests.rs:45 *)
let finishes_the_visible_heading_when_the_next_heading_arrives_before_a_draw () =
  scenario
    [ Act "for chunks in [ &[\"ing files\", \"\\nRunning tests\"][..], \
       &[\"ing files\\nRunning tests\"], &[\"ing files\\nReading files\", \
       \" again\", \"\\nRunning tests\"], ] { ... }" ]

(* src/chatwidget/tests/reasoning_status_tests.rs:80 *)
let a_split_bold_opener_waits_for_the_heading_text () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "handle_agent_reasoning_started(&mut chat, \"first\");";
      Setup "let start = Instant::now();";
      Act "for (ms, chunk) in [(0, \"*\"), (32, \"*Reading files*\")] { ... }";
      Act "chat.restore_reasoning_status_header();";
      Act "delta(&mut chat, \"first\", \"*\");";
      Check "assert_heading(&mut chat, start, &[64], \"Working\");";
      Check "assert_heading(&mut chat, start, &[1000], \"Reading files\");" ]

(* src/chatwidget/tests/reasoning_status_tests.rs:97 *)
let reasoning_status_accepts_bold_text_with_a_plain_suffix () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemStarted(ItemStartedNotification::new( \
       \"thread-1\".into(), \"turn-1\".into(), AppServerThreadItemPayload...";
      Setup "let before_close = chat .bottom_pane .status_widget() \
       .unwrap() .header() .to_string();";
      Act "delta(&mut chat, \"reasoning\", \"**: running suite\");";
      Setup "let after_close = chat .bottom_pane .status_widget() .unwrap() \
       .header() .to_string();";
      Act "insta::assert_debug_snapshot!(vec![before_close, after_close], \
       @r###\" [ \"Working\", \"Checking tests: running suite\", ] \"###);" ]

(* src/chatwidget/tests/reasoning_status_tests.rs:136 *)
let reasoning_status_tracks_items_and_restores_after_tool_activity () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Setup "let mut headers = Vec::new();";
      Setup "let capture = |chat: &ChatWidget, headers: &mut Vec<String>| { \
       headers.push( chat.bottom_pane .status_widget() .expect(\"running \
       status\") .header() .to_string...";
      Act "handle_agent_reasoning_started(&mut chat, \"first\");";
      Act "delta(&mut chat, \"first\", \"**Researching backend\");";
      Act "capture(&chat, &mut headers);";
      Act "delta(&mut chat, \"first\", \" freshness**\");";
      Act "capture(&chat, &mut headers);";
      Act "complete(&mut chat, \"first\");";
      Act "delta(&mut chat, \"first\", \"**Late old header**\");";
      Act "capture(&chat, &mut headers);" ]

(* src/chatwidget/tests/reasoning_status_tests.rs:219 *)
let voice_handoff_preserves_typed_reasoning_and_ignores_private_items () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "handle_agent_reasoning_started(&mut chat, \"typed\");";
      Act "delta(&mut chat, \"typed\", \"**Checking repository**\");";
      Act "chat.remember_realtime_delegated_reasoning_turn(\"turn-1\");";
      Act "handle_agent_reasoning_started(&mut chat, \"private\");";
      Act "delta(&mut chat, \"private\", \"**Private voice reasoning**\");";
      Act "complete(&mut chat, \"private\");";
      Check "assert_eq!( chat.status_state.reasoning_item_id.as_deref(), \
       Some(\"typed\") );";
      Check "assert_eq!( chat.bottom_pane.status_widget().unwrap().header(),\
        \"Checking repository\" );";
      Act "delta(&mut chat, \"typed\", \"\\n**Verifying changes**\");";
      Check "assert_eq!( chat.bottom_pane.status_widget().unwrap().header(),\
        \"Verifying changes\" );" ]

(* src/chatwidget/tests/reasoning_status_tests.rs:248 *)
let reasoning_status_preserves_an_explicit_wait_and_restores_the_heading () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "chat.status_state .pending_guardian_review_status \
       .start_or_update(\"review-1\".to_string(), \"Checking a \
       command\".to_string());";
      Act "chat.set_status_header(\"Reviewing approval \
       request\".to_string());";
      Act "handle_agent_reasoning_started(&mut chat, \"first\");";
      Act "delta(&mut chat, \"first\", \"**Choosing the missing-data \
       fix**\");";
      Act "complete(&mut chat, \"first\");";
      Check "assert_eq!( chat.bottom_pane.status_widget().unwrap().header(),\
        \"Reviewing approval request\" );";
      Act "chat.status_state .pending_guardian_review_status \
       .finish(\"review-1\");";
      Act "chat.restore_reasoning_status_header();";
      Check "assert_eq!( chat.bottom_pane.status_widget().unwrap().header(),\
        \"Choosing the missing-data fix\" );" ]

(* src/chatwidget/tests/reasoning_status_tests.rs:273 *)
let reasoning_status_replay_retains_last_usable_heading () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "for (id, summary, expected) in [ ( \"first\", vec![\"**First \
       heading**\".to_string()], \"First heading\", ), ( \"second\", \
       vec![\"**Second heading**\".to_string()], \"S..." ]

(* src/chatwidget/tests/reasoning_status_tests.rs:303 *)
let reasoning_status_accepts_plain_lines_and_ignores_empty_sections () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "handle_agent_reasoning_started(&mut chat, \"first\");";
      Act "delta( &mut chat, \"first\", \"# Checking files\\n<!-- progress \
       -->\\nPreparing response\", );";
      Check "assert_eq!( chat.bottom_pane.status_widget().unwrap().header(),\
        \"Preparing response\" );";
      Act "complete(&mut chat, \"first\");";
      Act "handle_agent_reasoning_started(&mut chat, \"second\");";
      Act "delta(&mut chat, \"second\", \"<!-- no public update -->\");";
      Check "assert_eq!( chat.bottom_pane.status_widget().unwrap().header(),\
        \"Preparing response\" );";
      Act "delta(&mut chat, \"second\", \"\\n**Verifying results**\");";
      Check "assert_eq!( chat.bottom_pane.status_widget().unwrap().header(),\
        \"Verifying results\" );" ]

(* src/chatwidget/tests/reasoning_status_tests.rs:331 *)
let completed_reasoning_stays_in_expanded_transcript_for_live_and_replay () =
  scenario
    [ Setup "let mut renders = Vec::new();";
      Act "for replay in [false, true] { ... }";
      Check "assert_eq!(renders[0], renders[1]);";
      Snapshot "insta::assert_snapshot!(renders[0], @r\" Compact history: \
       Live status: The playback clock preserves elapsed time. Expanded \
       transcript: • Inspecting repository..." ]

(* ---- src/chatwidget/tests/replay_render_tests.rs ---- *)

(* src/chatwidget/tests/replay_render_tests.rs:7 *)
let completed_replay_preserves_messages_and_draft_across_reconstruction () =
  scenario
    [ Setup "let mut outputs = Vec::new();";
      Act "for _ in 0..2 { ... }";
      Check "assert_eq!(outputs[0], outputs[1]);";
      Snapshot "insta::assert_snapshot!(outputs[0].iter().map(ToString::to_s\
       tring).collect::<Vec<_>>().join(\"\\n\").trim(), @\" › Question • \
       First answer • Second answer \");" ]

(* src/chatwidget/tests/replay_render_tests.rs:47 *)
let hidden_cloud_reply_preserves_only_this_turns_committed_notification () =
  scenario
    [ Setup "let deliver = |chat: &mut ChatWidget, turn: &str, id: &str, \
       text: &str, from_replay| { let item = AgentMessageItem { \
       file_environment: None, id: id.into(), c...";
      Setup "let notification = |chat: &mut ChatWidget| { \
       chat.on_task_complete( /*last_agent_message*/ None, /*completion*/ \
       None, /*from_replay*/ false, ); let Some(Noti...";
      Setup "let (mut local, _, _, _) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let mut turn = app_server_turn( \"current\", \
       AppServerTurnStatus::InProgress, /*duration_ms*/ None, /*error*/ \
       None, );";
      Act "turn.items .push(codex_app_server_protocol::ThreadItem::untimed( \
       AppServerThreadItemPayload::AgentMessage { file_environment: None, \
       id: \"legacy\".into(), text...";
      Act "local.replay_backend_thread_turns( vec![turn], \
       ReplayKind::ThreadSnapshot, &crate::AppServerTarget::Embedded, );";
      Check "assert_eq!(notification(&mut local), \"Legacy answer\");";
      Setup "let (mut chat, _, _, _) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.transcript.replayed_cloud_text = Some(Default::default());";
      Act "deliver(&mut chat, \"old\", \"reply\", \"Partial\", true);";
      Act "handle_turn_started(&mut chat, \"new\");";
      Act "deliver(&mut chat, \"old\", \"reply\", \"Final\", false);" ]

(* src/chatwidget/tests/replay_render_tests.rs:224 *)
let cloud_turn_start_separates_replies_when_completion_was_intercepted () =
  scenario
    [ Setup "let (mut chat, _, mut events, _) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.transcript.replayed_cloud_text = Some(Default::default());";
      Act "for (turn, item, delta) in [(\"restored\", \"first\", \
       \"Partial\"), (\"new\", \"second\", \"Next\")] { ... }";
      Check "assert_eq!( chat.streamed_answers()[\"second\"], \
       (\"new\".into(), \"Next\".into()) );";
      Check "assert_eq!( chat.flushed_cloud_replies().collect::<Vec<_>>(), \
       [(\"restored\", \"first\", \"Partial\")] );";
      Act "chat.flush_answer_stream_with_separator();";
      Setup "let rendered = drain_insert_history_transcript(&mut events) \
       .iter() .flatten() .map(ToString::to_string) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(rendered, @\" • Partial • Next \");" ]

(* ---- src/chatwidget/tests/review_picker_tests.rs ---- *)

(* src/chatwidget/tests/review_picker_tests.rs:7 *)
let review_picker_filtered_accept_and_cancel_preserve_parent_and_draft () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "keymap.list.accept = vec![key_hint::plain(KeyCode::F(/*n*/ 3))];";
      Act "keymap.list.cancel = vec![key_hint::plain(KeyCode::F(/*n*/ 2))];";
      Act "chat.bottom_pane.set_keymap_bindings(&keymap);";
      Act "chat.bottom_pane .set_composer_text(\"Keep this draft\".into(), \
       Vec::new(), Vec::new());";
      Act "chat.open_review_popup();";
      Act "for _ in 0..2 { ... }";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 3)));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::OpenReviewCommitPicker(_)));";
      Setup "let entries = vec![ CommitLogEntry { sha: \"1111111\".into(), \
       timestamp: 0, subject: \"First commit\".into(), }, CommitLogEntry { \
       sha: \"abcdef2\".into(), timestam...";
      Act "chat.show_review_commits(entries.clone());" ]

(* ---- src/chatwidget/tests/security_setup_tests.rs ---- *)

(* src/chatwidget/tests/security_setup_tests.rs:6 *)
let setup_notice () =
  scenario
    [ Act "serde_json::from_value(json!({ \"title\":\"Keep using Daybreak \
       mode\", \"description\":\"Set up Advanced Account Security with a \
       hardware security key by October 1...." ]

(* src/chatwidget/tests/security_setup_tests.rs:15 *)
let setup_identity () =
  scenario
    [ Act "Identity { account: \"account\".into(), user: \"user\".into(), }" ]

(* src/chatwidget/tests/security_setup_tests.rs:23 *)
let security_setup_preserves_draft_action_and_dismissal_across_widgets () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(Some(\"test-model-a\")).await;";
      Act "chat.show_security_setup(setup_identity(), setup_notice());";
      Setup "let rendered = normalize_snapshot_paths(render_bottom_popup(&ch\
       at, /*width*/ 70));";
      Snapshot "insta::assert_snapshot!(\"security_setup_banner\", rendered);";
      Setup "let (mut replacement, mut events, _ops) = \
       make_chatwidget_manual(Some(\"test-model-a\")).await;";
      Act "chat.app_event_tx .voice_only .store(/*val*/ true, \
       std::sync::atomic::Ordering::Relaxed);";
      Act "replacement.inherit_security_setup(&mut chat);";
      Act "chat = replacement;";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       70).contains(\"Set up security\"));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('1'), \
       KeyModifiers::NONE));";
      Check "assert!( matches!(events.try_recv(), \
       Ok(AppEvent::OpenUrlInBrowser { url }) if url == \
       \"https://chatgpt.com/cyber\") );";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       70).contains(\"Set up security\"));" ]

(* src/chatwidget/tests/security_setup_tests.rs:69 *)
let security_setup_dismissal_survives_usage_banner_replacement () =
  scenario
    [ Act "for dismiss_security in [true, false] { ... }" ]

(* src/chatwidget/tests/security_setup_tests.rs:126 *)
let security_setup_after_cutoff_wraps_in_narrow_terminal () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(\"test-model-a\")).await;";
      Setup "let mut notice = setup_notice();";
      Act "notice.title = \"Set up security for Daybreak mode\".into();";
      Act "notice.description = \"Set up Advanced Account Security with a \
       hardware security key. Already Persona-verified? Add your key \
       before October 15 to skip re-veri...";
      Act "chat.show_security_setup(setup_identity(), notice);";
      Snapshot "insta::assert_snapshot!( \"security_setup_after_cutoff\", \
       normalize_snapshot_paths(render_bottom_popup(&chat, /*width*/ 48)) );" ]

(* src/chatwidget/tests/security_setup_tests.rs:139 *)
let security_setup_after_persona_grace_wraps_in_narrow_terminal () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(\"test-model-a\")).await;";
      Setup "let mut notice = setup_notice();";
      Act "notice.title = \"Set up security for Daybreak mode\".into();";
      Act "notice.description = \"Set up Advanced Account Security with a \
       hardware security key. Verify each new hardware security key with \
       Persona. You can keep using C...";
      Act "chat.show_security_setup(setup_identity(), notice);";
      Snapshot "insta::assert_snapshot!( \
       \"security_setup_after_persona_grace\", \
       normalize_snapshot_paths(render_bottom_popup(&chat, /*width*/ 48)) );" ]

(* src/chatwidget/tests/security_setup_tests.rs:152 *)
let security_setup_respects_applicable_backend_banner () =
  scenario
    [ Act "for state in [\"visible\", \"dismissed\", \"another-model\"] { \
       ... }" ]

(* ---- src/chatwidget/tests/session_model_selection_tests.rs ---- *)

(* src/chatwidget/tests/session_model_selection_tests.rs:6 *)
let existing_thread_picker_saves_only_a_model_switch () =
  scenario
    [ Setup "let (mut chat, mut rx, _) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.open_reasoning_popup(get_available_model(&chat, \
       \"gpt-5.5\"));";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "insta::assert_snapshot!(popup.trim_end().lines().last().unwr\
       ap().trim(), @\"enter session · esc back\");";
      Act "while rx.try_recv().is_ok() {}";
      Act "chat.handle_key_event(KeyCode::Down.into());";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert_matches!(rx.try_recv().unwrap(), \
       AppEvent::SelectSessionModel { .. });";
      Act "chat.open_reasoning_popup(get_available_model(&chat, \
       \"gpt-5.6-terra\"));";
      Act "while rx.try_recv().is_ok() {}";
      Act "chat.handle_key_event(KeyCode::Enter.into());" ]

(* src/chatwidget/tests/session_model_selection_tests.rs:24 *)
let session_model_selection_accepts_final_choices_without_saving () =
  scenario
    [ Act "check_session_selection(/*alternate_provider*/ false).await;" ]

(* src/chatwidget/tests/session_model_selection_tests.rs:29 *)
let enter_on_an_alternate_provider_only_changes_the_session () =
  scenario
    [ Act "check_session_selection(/*alternate_provider*/ true).await;" ]

(* src/chatwidget/tests/session_model_selection_tests.rs:33 *)
let check_session_selection () =
  scenario
    [ Act "for picker in [ \"auto\", \"single\", \"default_only\", \
       \"reasoning\", \"max\", \"ultra\", ] { ... }" ]

(* src/chatwidget/tests/session_model_selection_tests.rs:120 *)
let session_model_selection_notifies_the_original_task_after_each_final_astra_choice () =
  scenario
    [ Act "for picker in [\"model\", \"reasoning\", \"advanced\"] { ... }" ]

(* src/chatwidget/tests/session_model_selection_tests.rs:170 *)
let model_settings_only_command_accepts_the_current_hidden_model () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(/*model_override*/ Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "preset.show_in_picker = false;";
      Act "set_test_model_catalog(&mut chat, vec![preset]);";
      Act "chat.handle_model_command_args(\"--reasoning high --speed \
       standard\");";
      Check "assert_matches!(events.try_recv(), \
       Ok(AppEvent::SelectSessionModel { model, effort: \
       Some(ReasoningEffortConfig::High), service_tier: \
       Some(service_tier), }) i...";
      Act "while events.try_recv().is_ok() {}";
      Act "chat.handle_model_command_args(\"gpt-5.5 --reasoning=high\");";
      Check "assert!( std::iter::from_fn(|| \
       events.try_recv().ok()).all(|event| !matches!( event, \
       AppEvent::SelectSessionModel { .. } | \
       AppEvent::AstraSelectedFromModelPi..." ]

(* src/chatwidget/tests/session_model_selection_tests.rs:197 *)
let model_speed_completion_and_submission_follow_the_target_model () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Act "Arc::make_mut(&mut chat.model_catalog).models_mut()[1] \
       .service_tiers .push(codex_protocol::openai_models::ModelServiceTier\
        { id: \"flex\".into(), name: \"Flex\"...";
      Act "chat.set_feature_enabled(Feature::FastMode, /*enabled*/ true);";
      Act "chat.bottom_pane .set_composer_text(\"/model --speed=\".into(), \
       vec![], vec![]);";
      Setup "let popup = normalize_snapshot_paths(render_bottom_popup(&chat,\
        /*width*/ 60));";
      Act "chat.handle_model_command_args(\"--speed=flex\");";
      Setup "let errors = drain_insert_history(&mut events);";
      Setup "let error = lines_to_single_string(&errors[0]);";
      Snapshot "insta::assert_snapshot!(\"model_speed_choices\", \
       format!(\"{popup}\\n{error}\"));";
      Act "chat.bottom_pane .set_composer_text(\"/model gpt-5.2 \
       --speed=f\".into(), vec![], vec![]);" ]

(* src/chatwidget/tests/session_model_selection_tests.rs:237 *)
let session_model_selection_hides_conflicting_shortcut () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Setup "let mut config = codex_config::types::TuiKeymap::default();";
      Act "config.list.accept = \
       Some(codex_config::types::KeybindingsSpec::One( \
       codex_config::types::KeybindingSpec(\"s\".into()), ));";
      Setup "let keymap = RuntimeKeymap::from_config(&config).expect(\"valid\
        list keymap\");";
      Act "chat.bottom_pane.set_keymap_bindings(&keymap);";
      Setup "let preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "chat.open_reasoning_popup(preset);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!(!popup.contains(\"s session\"), \"{popup}\");";
      Act "while rx.try_recv().is_ok() {}";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Char('s')));";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, AppEvent::ApplyModelSelection { .. })) \
       );" ]

(* src/chatwidget/tests/session_model_selection_tests.rs:258 *)
let unconfirmed_provider_switch_blocks_cached_choices_in_old_and_new_chats () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Setup "let original = ThreadId::new();";
      Act "chat.thread_id = Some(original);";
      Setup "let backend = crate::backend_id::BackendId::new();";
      Act "Arc::make_mut(&mut chat.model_catalog).backend = Some(backend);";
      Act "chat.handle_model_command_args(\"gpt-5.5\");";
      Check "assert!( std::iter::from_fn(|| \
       events.try_recv().ok()).any(|event| matches!( event, \
       AppEvent::ScopedModelPicker { backend: origin, thread_id: Some(id), \
       .. }...";
      Setup "let model = get_available_model(&chat, \"gpt-5.5\");";
      Act "chat.open_model_popup();";
      Setup "let request = chat.model_popup_request_id.expect(\"catalog \
       request\");";
      Act "chat.open_reasoning_popup(model.clone());";
      Act "*chat.model_catalog().provider_write.lock().await = \
       crate::model_catalog::ProviderChange::Unconfirmed;" ]

(* ---- src/chatwidget/tests/side.rs ---- *)

(* src/chatwidget/tests/side.rs:8 *)
let suppressed_interrupted_turn_notice_skips_history_warning () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_interrupted_turn_notice_mode(InterruptedTurnNoticeMode::\
       Suppress);";
      Act "chat.on_task_started();";
      Act "chat.on_agent_message_delta(\"partial output\".to_string());";
      Act "chat.on_interrupted_turn(TurnAbortReason::Interrupted);";
      Setup "let inserted = drain_insert_history(&mut rx);";
      Check "assert!( inserted.iter().all(|cell| { let rendered = \
       lines_to_single_string(cell); !rendered.contains(\"Conversation \
       interrupted\") && !rendered.contains(\"Mode..." ]

(* src/chatwidget/tests/side.rs:28 *)
let assert_side_rename_rejected () =
  scenario
    [ Setup "let event = rx .try_recv() .expect(\"expected side \
       conversation rename error\");";
      Act "match event { AppEvent::InsertHistoryCell(cell) => { let \
       rendered = lines_to_single_string(&cell.display_lines(/*width*/ \
       80)); assert!( rendered.contains(\"Si...";
      Check "assert!(rx.try_recv().is_err(), \"expected no follow-up \
       events\");";
      Check "assert!(op_rx.try_recv().is_err(), \"expected no rename op\");" ]

(* src/chatwidget/tests/side.rs:50 *)
let slash_rename_is_rejected_for_side_threads () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_thread_rename_block_message( \"Side conversations are \
       ephemeral and cannot be renamed.\".to_string(), );";
      Act "chat.dispatch_command(SlashCommand::Rename);";
      Check "assert_side_rename_rejected(&mut rx, &mut op_rx);" ]

(* src/chatwidget/tests/side.rs:61 *)
let slash_rename_with_args_is_rejected_for_side_threads () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_thread_rename_block_message( \"Side conversations are \
       ephemeral and cannot be renamed.\".to_string(), );";
      Act "chat.dispatch_command_with_args(SlashCommand::Rename, \
       \"investigate\".to_string(), Vec::new());";
      Check "assert_side_rename_rejected(&mut rx, &mut op_rx);" ]

(* src/chatwidget/tests/side.rs:72 *)
let slash_commands_without_side_flag_are_rejected_for_side_threads () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_side_conversation_active(/*active*/ true);";
      Act "chat.dispatch_command(SlashCommand::Review);";
      Setup "let event = rx .try_recv() .expect(\"expected side \
       conversation slash command error\");";
      Act "match event { AppEvent::InsertHistoryCell(cell) => { let \
       rendered = lines_to_single_string(&cell.display_lines(/*width*/ \
       80)); assert!( rendered.contains( \"'...";
      Check "assert!(rx.try_recv().is_err(), \"expected no follow-up \
       events\");";
      Check "assert!(op_rx.try_recv().is_err(), \"expected no review op\");";
      Act "chat.bottom_pane .set_composer_text(\"/fork\".into(), \
       Vec::new(), Vec::new());";
      Setup "let images = vec![Arc::from(\"https://example.com/image.png\")];";
      Act "chat.bottom_pane.set_remote_image_urls(images.clone());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));" ]

(* src/chatwidget/tests/side.rs:109 *)
let slash_side_is_rejected_for_side_threads () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_side_conversation_active(/*active*/ true);";
      Act "chat.dispatch_command(SlashCommand::Side);";
      Setup "let event = rx .try_recv() .expect(\"expected side \
       conversation slash command error\");";
      Act "match event { AppEvent::InsertHistoryCell(cell) => { let \
       rendered = lines_to_single_string(&cell.display_lines(/*width*/ \
       80)); assert!( rendered.contains( \"'...";
      Check "assert!(rx.try_recv().is_err(), \"expected no follow-up \
       events\");";
      Check "assert!( op_rx.try_recv().is_err(), \"expected no side \
       conversation op\" );" ]

(* src/chatwidget/tests/side.rs:138 *)
let side_aliases_are_rejected_during_review_mode () =
  scenario
    [ Act "for (command, name) in [(SlashCommand::Side, \"side\"), \
       (SlashCommand::Btw, \"btw\")] { ... }" ]

(* src/chatwidget/tests/side.rs:169 *)
let slash_btw_is_rejected_before_the_session_starts () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(SlashCommand::Btw);";
      Setup "let event = rx .try_recv() .expect(\"expected pre-session btw \
       conversation error\");";
      Act "match event { AppEvent::InsertHistoryCell(cell) => { let \
       rendered = lines_to_single_string(&cell.display_lines(/*width*/ \
       80)); assert!( rendered.contains(\"'/...";
      Check "assert!(rx.try_recv().is_err(), \"expected no follow-up \
       events\");";
      Check "assert!( op_rx.try_recv().is_err(), \"expected no side \
       conversation op\" );" ]

(* src/chatwidget/tests/side.rs:195 *)
let submit_user_message_as_plain_user_turn_does_not_run_shell_commands () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.submit_user_message_as_plain_user_turn(\"!echo \
       hello\".into());";
      Setup "let expected = vec![UserInput::Text { text: \"!echo \
       hello\".to_string(), text_elements: Vec::new(), }];";
      Check "assert_matches!(op_rx.try_recv(), Ok(Op::UserTurn { items, .. \
       }) if items == expected);";
      Setup "let client_id = chat .input_queue \
       .pending_user_message_client_id .clone() .expect(\"pending side \
       question\");";
      Act "chat.restore_rejected_user_message(&client_id, \"Daybreak \
       required\".into());";
      Setup "let draft = chat.bottom_pane.composer_draft_snapshot();";
      Check "assert_eq!(draft.text, \"!echo hello\");";
      Check "assert_eq!(draft.command_prefix, \
       Some(CommandPrefixHandling::NO_SHELL));";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert_matches!(op_rx.try_recv(), Ok(Op::UserTurn { items, .. \
       }) if items == expected);" ]

(* src/chatwidget/tests/side.rs:221 *)
let side_aliases_without_args_start_empty_side_conversations () =
  scenario
    [ Act "for input in [\"/side\", \"/btw\"] { ... }" ]

(* src/chatwidget/tests/side.rs:250 *)
let side_aliases_request_forked_questions_while_task_running () =
  scenario
    [ Act "for input in [\"/side explore the codebase\", \"/btw explore the \
       codebase\"] { ... }" ]

(* src/chatwidget/tests/side.rs:303 *)
let side_context_label_preserves_status_line_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"model-name\".to_string()]);";
      Act "chat.refresh_status_line();";
      Act "chat.set_side_conversation_active(/*active*/ true);";
      Act "chat.set_side_conversation_context_label(Some( \"Side from main \
       thread · ctrl+/ to switch · ctrl+c to close\".to_string(), ));";
      Setup "let width = 80;";
      Setup "let height = chat.desired_height(width);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(width, \
       height)).expect(\"create terminal\");";
      Act "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw side conversation footer\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"side_context_label_preserves_status_line\", terminal.backend() );" ]

(* src/chatwidget/tests/side.rs:326 *)
let side_context_label_shows_parent_status_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "chat.set_side_conversation_active(/*active*/ true);";
      Act "chat.set_side_conversation_context_label(Some( \"Side from main \
       thread · main needs input · ctrl+/ to switch · ctrl+c to \
       close\".to_string(), ));";
      Setup "let width = 80;";
      Setup "let height = chat.desired_height(width);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(width, \
       height)).expect(\"create terminal\");";
      Act "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw side conversation footer\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"side_context_label_shows_parent_status\", \
       normalized_backend_snapshot(terminal.backend()) );" ]

(* src/chatwidget/tests/side.rs:347 *)
let side_context_label_shows_hidden_side_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"model-name\".to_string()]);";
      Act "chat.refresh_status_line();";
      Setup "let label = \"ctrl+/ for side\";";
      Act "chat.set_side_conversation_context_label(Some(label.to_string()));";
      Setup "let width = 80;";
      Setup "let height = chat.desired_height(width);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(width, \
       height)).expect(\"create terminal\");";
      Act "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw hidden side conversation footer\");";
      Setup "let hint = terminal .backend() .buffer() .content() \
       .windows(label.len()) .find(|cells| { cells .iter() \
       .map(ratatui::buffer::Cell::symbol) .collect::<String...";
      Setup "let key_style = crate::key_hint::ctrl(KeyCode::Char('/')).spans\
       ()[0].style;" ]

(* ---- src/chatwidget/tests/skills_summary_tests.rs ---- *)

(* src/chatwidget/tests/skills_summary_tests.rs:8 *)
let manage_skills_summary_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let initial = [false, false, true];";
      Act "chat.skills_all = initial .iter() .enumerate() .map(|(index, \
       &enabled)| SkillMetadata { name: format!(\"skill-{index}\"), \
       description: \"Summary fixture\".to_str...";
      Act "drain_insert_history(&mut rx);";
      Setup "let mut summaries = Vec::new();";
      Act "for (name, current) in [ (\"enable\", [true, true, true]), \
       (\"disable\", [false, false, false]), (\"mixed\", [true, true, \
       false]), (\"no changes\", initial), ] { ... }";
      Snapshot "assert_chatwidget_snapshot!(\"manage_skills_summary\", \
       summaries.join(\"\\n\"));" ]

let all_scenarios =
  [ assert_heading ();
    finishes_the_visible_heading_when_the_next_heading_arrives_before_a_draw ();
    a_split_bold_opener_waits_for_the_heading_text ();
    reasoning_status_accepts_bold_text_with_a_plain_suffix ();
    reasoning_status_tracks_items_and_restores_after_tool_activity ();
    voice_handoff_preserves_typed_reasoning_and_ignores_private_items ();
    reasoning_status_preserves_an_explicit_wait_and_restores_the_heading ();
    reasoning_status_replay_retains_last_usable_heading ();
    reasoning_status_accepts_plain_lines_and_ignores_empty_sections ();
    completed_reasoning_stays_in_expanded_transcript_for_live_and_replay ();
    completed_replay_preserves_messages_and_draft_across_reconstruction ();
    hidden_cloud_reply_preserves_only_this_turns_committed_notification ();
    cloud_turn_start_separates_replies_when_completion_was_intercepted ();
    review_picker_filtered_accept_and_cancel_preserve_parent_and_draft ();
    setup_notice ();
    setup_identity ();
    security_setup_preserves_draft_action_and_dismissal_across_widgets ();
    security_setup_dismissal_survives_usage_banner_replacement ();
    security_setup_after_cutoff_wraps_in_narrow_terminal ();
    security_setup_after_persona_grace_wraps_in_narrow_terminal ();
    security_setup_respects_applicable_backend_banner ();
    existing_thread_picker_saves_only_a_model_switch ();
    session_model_selection_accepts_final_choices_without_saving ();
    enter_on_an_alternate_provider_only_changes_the_session ();
    check_session_selection ();
    session_model_selection_notifies_the_original_task_after_each_final_astra_choice ();
    model_settings_only_command_accepts_the_current_hidden_model ();
    model_speed_completion_and_submission_follow_the_target_model ();
    session_model_selection_hides_conflicting_shortcut ();
    unconfirmed_provider_switch_blocks_cached_choices_in_old_and_new_chats ();
    suppressed_interrupted_turn_notice_skips_history_warning ();
    assert_side_rename_rejected ();
    slash_rename_is_rejected_for_side_threads ();
    slash_rename_with_args_is_rejected_for_side_threads ();
    slash_commands_without_side_flag_are_rejected_for_side_threads ();
    slash_side_is_rejected_for_side_threads ();
    side_aliases_are_rejected_during_review_mode ();
    slash_btw_is_rejected_before_the_session_starts ();
    submit_user_message_as_plain_user_turn_does_not_run_shell_commands ();
    side_aliases_without_args_start_empty_side_conversations ();
    side_aliases_request_forked_questions_while_task_running ();
    side_context_label_preserves_status_line_snapshot ();
    side_context_label_shows_parent_status_snapshot ();
    side_context_label_shows_hidden_side_snapshot ();
    manage_skills_summary_snapshot () ]
