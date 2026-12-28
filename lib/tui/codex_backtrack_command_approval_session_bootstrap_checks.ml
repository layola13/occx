(* codex backtrack command approval session bootstrap checks: body transcription.
   Upstream: app backtrack, app command redaction, approval conversions and app-server session bootstrap/permissions tests
   at 52baeae (45 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: inputs, keys, widths,
   snapshot names and asserted text/styles follow
   upstream; executable semantic pins for the
   pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty
   shapes registered only, no replacement. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/app_backtrack.rs ---- *)

(* src/app_backtrack.rs:848 *)
let pending_select_exit_key_ends_on_completion_or_release () =
  scenario
    [ Setup "let key = crate::key_hint::KeyBinding::from_event(KeyCode::Enter.into());";
      Setup "let mut state = BacktrackState { pending_select_exit_key: Some((7, key)), \
            ..BacktrackState::default() };";
      Check "assert_eq!( state.finish_pending_select_exit_key( /*completed_id*/ 7, \
            /*select_mode_closed*/ false, ), None );";
      Check "assert_eq!(state.pending_select_exit_key, None);";
      Act "state.pending_select_exit_key = Some((8, key));";
      Act "state.observe_pending_select_exit_key(KeyEvent::new_with_kind( \
            KeyCode::Enter, crossterm::event::KeyModifiers::NONE, KeyEventKind::Release, \
            ));";
      Check "assert_eq!(state.pending_select_exit_key, None);";
      Act "state.pending_select_exit_key = Some((9, key));";
      Check "assert_eq!( state.finish_pending_select_exit_key( /*completed_id*/ 9, \
            /*select_mode_closed*/ true, ), Some(key) );";
      Check "assert_eq!(state.pending_select_exit_key, None);" ]

(* src/app_backtrack.rs:915 *)
let backtrack_revert_before_turn_id_resolves_first_and_later_prompts () =
  scenario
    [ Setup "let mut hidden = turn(\"hidden\", TurnStatus::Completed, /*user_messages*/ 1);";
      Setup "let ThreadItemPayload::UserMessage { content, .. } = &mut \
            hidden.items[0].payload else { unreachable!() };";
      Act "*content = vec![UserInput::Text { text: \"\\u{0007}\".into(), text_elements: \
            Vec::new(), }];";
      Setup "let mut turns = vec![ hidden, turn(\"turn-1\", TurnStatus::Completed, \
            /*user_messages*/ 1), turn( \"turn-compaction\", TurnStatus::Completed, \
            /*user_messages*/ 0, ), turn(\"turn-2\", TurnStatus::Completed, \
            /*user_messages*/ 1), ];";
      Check "assert_eq!( backtrack_revert_before_turn_id( MentionProjection::Unchanged, \
            &mut turns.clone(), &[], /*nth_user_message*/ 0, &mut \
            prompt(\"turn-1-prompt-0\"), ) .expect(\"first prompt should resolve\"), \
            \"turn-1\".to_string() );";
      Check "assert_eq!( backtrack_revert_before_turn_id( MentionProjection::Unchanged, \
            &mut turns, &[], /*nth_user_message*/ 1, &mut prompt(\"turn-2-prompt-0\"), ) \
            .expect(\"later prompt should resolve\"), \"turn-2\".to_string() );" ]

(* src/app_backtrack.rs:960 *)
let backtrack_revert_before_turn_id_rejects_mid_turn_steers () =
  scenario
    [ Setup "let mut turns = vec![turn( \"turn-1\", TurnStatus::Completed, \
            /*user_messages*/ 2, )];";
      Setup "let error = backtrack_revert_before_turn_id( MentionProjection::Unchanged, \
            &mut turns, &[], /*nth_user_message*/ 1, &mut prompt(\"turn-1-prompt-1\"), ) \
            .expect_err(\"a steer cannot be edited independently\");";
      Check "assert_eq!( error.to_string(), \"the selected prompt is a steer and cannot \
            be edited independently\" );" ]

(* src/app_backtrack.rs:983 *)
let backtrack_revert_skips_unloaded_prompts_after_a_late_item () =
  scenario
    [ Act "// The page contains a late item from the first turn, none of the // second, \
            and only the end of the third. The fourth repeats the second. let mut turns \
            = vec![ turn(\"first\", TurnStatus::Completed, /*user_messages*/ 1), \
            turn(\"second\", TurnStatus::Completed, /*user_messages*/ 1), \
            turn(\"third\", TurnStatus::Completed, ...";
      Act "turns[3].items = turns[1].items.clone();";
      Act "for index in [0, 2] { turns[index] .items \
            .push(ThreadItem::untimed(ThreadItemPayload::ContextCompaction { id: \
            \"last\".into(), })); }";
      Setup "let mut expected = turns[..3].to_vec();";
      Act "for turn in &mut expected { turn.items.remove(0); }";
      Act "// The fourth prompt arrived live after the TUI attached to the active turn. \
            let mut snapshot = expected.clone();";
      Act "snapshot.push(turn( \"fourth\", TurnStatus::InProgress, /*user_messages*/ 0, ));";
      Setup "let loaded = loaded_prompt_boundaries(&snapshot);";
      Check "assert_eq!( backtrack_revert_before_turn_id( MentionProjection::Unchanged, \
            &mut turns, &loaded, /*nth_user_message*/ 0, &mut \
            prompt(\"second-prompt-0\"), ) .expect(\"edit the visible copy\"), \
            \"fourth\" );";
      Check "assert_eq!(turns, expected);" ]

(* src/app_backtrack.rs:1027 *)
let backtrack_revert_partial_history_does_not_make_a_steer_editable () =
  scenario
    [ Setup "let mut turns = vec![turn( \"turn-1\", TurnStatus::Completed, \
            /*user_messages*/ 2, )];";
      Setup "let start_item = ( turns[0].id.clone(), \
            Some(turns[0].items[1].id().to_string()), );";
      Setup "let error = backtrack_revert_before_turn_id( MentionProjection::Unchanged, \
            &mut turns, &[start_item], /*nth_user_message*/ 0, &mut \
            prompt(\"turn-1-prompt-1\"), ) .expect_err(\"the loaded page starts \
            mid-turn\");";
      Check "assert_eq!( error.to_string(), \"the selected prompt is a steer and cannot \
            be edited independently\" );" ]

(* src/app_backtrack.rs:1052 *)
let backtrack_revert_before_turn_id_rejects_in_progress_and_missing_prompts () =
  scenario
    [ Setup "let mut turns = vec![turn( \"turn-1\", TurnStatus::InProgress, \
            /*user_messages*/ 1, )];";
      Check "assert_eq!( backtrack_revert_before_turn_id( MentionProjection::Unchanged, \
            &mut turns, &[], /*nth_user_message*/ 0, &mut prompt(\"turn-1-prompt-0\"), ) \
            .expect_err(\"in-progress prompt cannot be edited\") .to_string(), \"the \
            selected prompt belongs to a turn that is still in progress\" );";
      Check "assert_eq!( backtrack_revert_before_turn_id( MentionProjection::Unchanged, \
            &mut turns, &[], /*nth_user_message*/ 1, &mut prompt(\"missing prompt\"), ) \
            .expect_err(\"missing prompt cannot be edited\") .to_string(), \"the \
            selected prompt was not found in the persisted thread\" );";
      Setup "let mut completed_turns = vec![turn( \"turn-1\", TurnStatus::Completed, \
            /*user_messages*/ 1, )];";
      Check "assert_eq!( backtrack_revert_before_turn_id( MentionProjection::Unchanged, \
            &mut completed_turns, &[], /*nth_user_message*/ 0, &mut prompt(\"different \
            prompt\"), ) .expect_err(\"a stale transcript prompt cannot be edited\") \
            .to_string(), \"the selected transcript prompt no longer matches the \
            persisted thread\" );" ]

(* src/app_backtrack.rs:1104 *)
let backtrack_revert_before_turn_id_skips_hidden_review_prompts () =
  scenario
    [ Setup "let mut review_turn = turn( \"turn-review\", TurnStatus::Completed, \
            /*user_messages*/ 1, );";
      Act "review_turn.items.insert( /*index*/ 0, \
            ThreadItem::untimed(ThreadItemPayload::EnteredReviewMode { id: \
            \"review-start\".to_string(), review: \"changes against main\".to_string(), \
            }), );";
      Act "review_turn .items .push(ThreadItem::untimed(ThreadItemPayload::ExitedReviewM \
            ode { id: \"review-end\".to_string(), review: \"review \
            complete\".to_string(), }));";
      Setup "let mut turns = vec![ turn(\"turn-1\", TurnStatus::Completed, \
            /*user_messages*/ 1), review_turn, turn(\"turn-2\", TurnStatus::Completed, \
            /*user_messages*/ 1), ];";
      Check "assert_eq!( backtrack_revert_before_turn_id( MentionProjection::Unchanged, \
            &mut turns.clone(), &[], /*nth_user_message*/ 1, &mut \
            prompt(\"turn-2-prompt-0\"), ) .expect(\"the visible prompt after review \
            should resolve\"), \"turn-2\".to_string() );";
      Act "// This loaded page starts after the review marker, so its review prompt is \
            visible. let start_item = ( turns[1].id.clone(), \
            Some(turns[1].items[1].id().to_string()), );";
      Check "assert_eq!( backtrack_revert_before_turn_id( MentionProjection::Unchanged, \
            &mut turns, &[start_item], /*nth_user_message*/ 1, &mut \
            prompt(\"turn-2-prompt-0\"), ) .expect(\"ordinal must match the clipped \
            transcript\"), \"turn-2\" );" ]

(* src/app_backtrack.rs:1159 *)
let backtrack_revert_before_turn_id_skips_hidden_nested_review_prompts () =
  scenario
    [ Setup "let review_hint = \"current changes\";";
      Setup "let review_prompt = \"Review the current code changes (staged, unstaged, \
            and untracked files).\";";
      Setup "let review_turn = Turn { items: vec![ \
            ThreadItem::untimed(ThreadItemPayload::EnteredReviewMode { id: \
            \"review-start\".to_string(), review: review_hint.to_string(), }), \
            ThreadItem::untimed(ThreadItemPayload::ExitedReviewMode { id: \
            \"review-end\".to_string(), review: \"review complete\".to_string(), }), ], \
            ..turn( \"turn-rev...";
      Setup "let review_child_turn = Turn { items: (0..2) .map(|index| \
            ThreadItemPayload::UserMessage { id: format!(\"review-prompt-{index}\"), \
            client_id: None, content: vec![UserInput::Text { text: \
            review_prompt.to_string(), text_elements: Vec::new(), }], }) \
            .map(ThreadItem::untimed) .collect(), ..turn( \"turn-review-child\", TurnS...";
      Setup "let interrupted_steered_turn = Turn { items: \
            review_child_turn.items.clone(), completed_at: Some(1), ..turn( \
            \"turn-interrupted-steer\", TurnStatus::Interrupted, /*user_messages*/ 0, ) };";
      Check "assert!(!is_hidden_nested_review_turn( &review_turn, \
            &interrupted_steered_turn, ));";
      Setup "let mut turns = vec![ review_turn, review_child_turn, turn(\"turn-2\", \
            TurnStatus::Completed, /*user_messages*/ 1), ];";
      Check "assert_eq!( backtrack_revert_before_turn_id( MentionProjection::Unchanged, \
            &mut turns, &[], /*nth_user_message*/ 0, &mut prompt(\"turn-2-prompt-0\"), ) \
            .expect(\"the visible prompt after a nested review should resolve\"), \
            \"turn-2\".to_string() );" ]

(* src/app_backtrack.rs:1231 *)
let backtrack_matches_the_display_before_restoring_a_question_for_editing () =
  scenario
    [ Setup "let mut selected = turn(\"t\", TurnStatus::Completed, /*user_messages*/ 1);";
      Setup "let ThreadItemPayload::UserMessage { content, .. } = &mut \
            selected.items[0].payload else { unreachable!() };";
      Act "*content = vec![UserInput::Text { text: \
            r#\"<send_user_message_question_reply>{\"questionItemId\":\"a\",\"question\" \
            :\"Use $prompt?\",\"answer\":\"No, use \
            $other\"}</send_user_message_question_reply>\"#.into(), text_elements: \
            Vec::new(), }];";
      Setup "let mut visible = prompt(\"> Use $prompt?\\n\\nNo, use $other\");";
      Act "backtrack_revert_before_turn_id( MentionProjection::Unchanged, &mut \
            vec![selected], &[], /*nth_user_message*/ 0, &mut visible, ) .unwrap();";
      Check "assert_eq!(visible.text, \"> Re: Use $prompt?\\n\\nNo, use $other\");";
      Setup "let mentions = codex_skills::extract_tool_mentions(&visible.text);";
      Check "assert_eq!(mentions.plain_names().collect::<Vec<_>>(), [\"other\"]);" ]

(* src/app_backtrack.rs:1255 *)
let cloud_backtrack_restores_an_unannotated_desktop_plugin () =
  scenario
    [ Setup "let mut selected = turn(\"t\", TurnStatus::Completed, /*user_messages*/ 1);";
      Setup "let ThreadItemPayload::UserMessage { content, .. } = &mut \
            selected.items[0].payload else { unreachable!() };";
      Act "*content = vec![UserInput::Text { text: \"[@Team \
            Site](plugin://sites@custom)\".into(), text_elements: Vec::new(), }];";
      Setup "let mut visible = prompt(\"@Team Site\");";
      Act "visible.text_elements = vec![codex_protocol::user_input::TextElement::new( \
            (0..visible.text.len()).into(), Some(visible.text.clone()), )];";
      Act "backtrack_revert_before_turn_id( MentionProjection::Cloud { plugins_enabled: \
            true, }, &mut vec![selected], &[], /*nth_user_message*/ 0, &mut visible, ) \
            .unwrap();";
      Check "assert_eq!( visible.mention_bindings, vec![MentionBinding { sigil: '@', \
            mention: \"Team Site\".into(), path: \"plugin://sites@custom\".into(), }] );" ]

(* src/app_backtrack.rs:1290 *)
let backtrack_revert_before_turn_id_restores_canonical_mention_bindings () =
  scenario
    [ Setup "let mut selected_turn = turn(\"turn-2\", TurnStatus::Completed, \
            /*user_messages*/ 1);";
      Act "selected_turn.items = vec![ThreadItem::untimed(ThreadItemPayload::UserMessage \
            { id: \"selected-prompt\".to_string(), client_id: None, content: vec![ \
            UserInput::Text { text: \"use $skill @sample $google-calendar\".to_string(), \
            text_elements: Vec::new(), }, UserInput::Skill { name: \
            \"skill\".to_string(), path: PathBuf::from...";
      Setup "let mut turns = vec![ turn(\"turn-1\", TurnStatus::Completed, \
            /*user_messages*/ 1), selected_turn, ];";
      Setup "let mut selected_prompt = prompt(\"use $skill @sample $google-calendar\");";
      Check "assert_eq!( backtrack_revert_before_turn_id( MentionProjection::Unchanged, \
            &mut turns, &[], /*nth_user_message*/ 1, &mut selected_prompt, ) \
            .expect(\"the selected prompt should resolve\"), \"turn-2\".to_string() );";
      Check "assert_eq!( selected_prompt.mention_bindings, vec![ MentionBinding { sigil: \
            '$', mention: \"skill\".to_string(), path: \
            \"/tmp/skills/skill/SKILL.md\".to_string(), }, MentionBinding { sigil: '@', \
            mention: \"sample\".to_string(), path: \"plugin://sample@test\".to_string(), \
            }, MentionBinding { sigil: '$', mention: \"google-cale..." ]

(* src/app_backtrack.rs:1354 *)
let backtrack_target_requires_user_message () =
  scenario
    [ Setup "let mut cells: Vec<Arc<dyn HistoryCell>> = vec![ \
            Arc::new(AgentMessageCell::new( vec![Line::from(\"assistant\")], \
            /*is_first_line*/ true, )) as Arc<dyn HistoryCell>, \
            Arc::new(crate::history_cell::new_info_event( \"Context \
            compacted\".to_string(), /*hint*/ None, )) as Arc<dyn HistoryCell>, ];";
      Check "assert!(!has_backtrack_target(&cells));";
      Act "cells.push(Arc::new(UserHistoryCell { presentation: Default::default(), \
            message: \"hello\".to_string(), text_elements: Vec::new(), \
            local_image_paths: Vec::new(), remote_image_urls: Vec::new(), }) as Arc<dyn \
            HistoryCell>);";
      Check "assert!(has_backtrack_target(&cells));" ]

(* src/app_backtrack.rs:1380 *)
let backtrack_unavailable_info_message_snapshot () =
  scenario
    [ Setup "let cell = crate::history_cell::new_info_event( \
            NO_PREVIOUS_MESSAGE_TO_EDIT.to_string(), /*hint*/ None, );";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ 80)).join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(rendered);" ]

(* ---- src/app_command_tests.rs ---- *)

(* src/app_command_tests.rs:8 *)
let realtime_offer_is_redacted_in_diagnostics_and_preserved_for_signaling () =
  scenario
    [ Setup "let thread_id = ThreadId::from_string(\"00000000-0000-0000-0000-00000000000 \
            1\").expect(\"valid thread id\");";
      Setup "let original_offer = \"v=0\\r\\na=ice-ufrag:private-user\\r\\na=ice-pwd:pri \
            vate-credential\\r\\n\".to_string();";
      Setup "let command = AppCommand::RealtimeConversationStart { thread_id, \
            attempt_id: 1, offer_sdp: original_offer.clone().into(), };";
      Check "assert_eq!( format!(\"{command:?}\"), format!( \"RealtimeConversationStart \
            {{ thread_id: {thread_id:?}, attempt_id: 1, offer_sdp: <redacted> }}\" ) );";
      Setup "let AppCommand::RealtimeConversationStart { offer_sdp, .. } = command else \
            { panic!(\"expected the start command\"); };";
      Check "assert_eq!(String::from(offer_sdp), original_offer);" ]

(* src/app_command_tests.rs:33 *)
let realtime_speech_is_redacted_in_diagnostics_and_preserved_for_signaling () =
  scenario
    [ Setup "let thread_id = ThreadId::from_string(\"00000000-0000-0000-0000-00000000000 \
            1\").expect(\"valid thread id\");";
      Setup "let original_text = \"Private spoken answer\".to_string();";
      Setup "let command = AppCommand::RealtimeConversationSpeech { thread_id, \
            attempt_id: 1, input_generation: 2, delivery_id: 3, text: \
            original_text.clone().into(), };";
      Check "assert!(!format!(\"{command:?}\").contains(&original_text));";
      Setup "let AppCommand::RealtimeConversationSpeech { text, .. } = command else { \
            panic!(\"expected the speech command\"); };";
      Check "assert_eq!(String::from(text), original_text);" ]

(* ---- src/app_server_approval_conversions.rs ---- *)

(* src/app_server_approval_conversions.rs:41 *)
let absolute_path () =
  scenario
    [ Act "AbsolutePathBuf::try_from(PathBuf::from(path)).expect(\"path must be absolute\")" ]

(* src/app_server_approval_conversions.rs:46 *)
let converts_request_permissions_into_granted_permissions () =
  scenario
    [ Setup "let request = RequestPermissionProfile { network: \
            Some(AdditionalNetworkPermissions { enabled: Some(true), }), file_system: \
            Some(AdditionalFileSystemPermissions { read: \
            Some(vec![absolute_path(\"/tmp/read-only\").into()]), write: \
            Some(vec![absolute_path(\"/tmp/write\").into()]), glob_scan_max_depth: None, \
            entries: None,...";
      Setup "let request = CoreRequestPermissionProfile::try_from(request) .expect(\"API \
            paths should convert to native paths\");";
      Check "assert_eq!( granted_permission_profile_from_request(request), \
            GrantedPermissionProfile { network: Some(AdditionalNetworkPermissions { \
            enabled: Some(true), }), file_system: Some(AdditionalFileSystemPermissions { \
            read: Some(vec![absolute_path(\"/tmp/read-only\").into()]), write: \
            Some(vec![absolute_path(\"/tmp/write\").int..." ]

(* src/app_server_approval_conversions.rs:91 *)
let converts_request_permissions_into_canonical_granted_permissions () =
  scenario
    [ Setup "let request = RequestPermissionProfile { network: None, file_system: \
            Some(AdditionalFileSystemPermissions { read: None, write: None, \
            glob_scan_max_depth: None, entries: Some(vec![FileSystemSandboxEntry { path: \
            FileSystemPath::Special { value: FileSystemSpecialPath::Root, }, access: \
            FileSystemAccessMode::Write, }]), ...";
      Setup "let request = CoreRequestPermissionProfile::try_from(request) .expect(\"API \
            paths should convert to native paths\");";
      Check "assert_eq!( granted_permission_profile_from_request(request), \
            GrantedPermissionProfile { network: None, file_system: \
            Some(AdditionalFileSystemPermissions { read: None, write: None, \
            glob_scan_max_depth: None, entries: Some(vec![FileSystemSandboxEntry { path: \
            FileSystemPath::Special { value: FileSystemSpecialPath::Roo..." ]

(* ---- src/app_server_session.rs ---- *)

(* src/app_server_session.rs:4111 *)
let build_config () =
  scenario
    [ Act "ConfigBuilder::default() .codex_home(temp_dir.path().to_path_buf()) .build() \
            .await .expect(\"config should build\")" ]

(* src/app_server_session.rs:4120 *)
let picker_views_use_distinct_request_id_namespaces () =
  scenario
    [ Setup "let (client, _commands, _events) = \
            codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Setup "let mut session = AppServerSession::new( \
            crate::backend_id::BackendId::new(), AppServerClient::Cloud(client), \
            ThreadParamsMode::Cloud, );";
      Setup "let mut first = session.request_view();";
      Setup "let mut second = session.request_view();";
      Setup "let first_id = first.next_request_id();";
      Check "assert_ne!(session.next_request_id(), first_id);";
      Check "assert_ne!(first_id, second.next_request_id());" ]

(* src/app_server_session.rs:4137 *)
let picker_view_shutdown_preserves_live_event_stream () =
  scenario
    [ Setup "let (client, _commands, events) = \
            codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Setup "let backend_id = crate::backend_id::BackendId::new();";
      Setup "let mut session = AppServerSession::new( backend_id, \
            AppServerClient::Cloud(client), ThreadParamsMode::Cloud, );";
      Act "session.request_view().shutdown().await.unwrap();";
      Act "events .send(codex_app_server_client::AppServerEvent::Disconnected { message: \
            \"still live\".to_string(), }) .unwrap();";
      Setup "let event = session.next_event().await.unwrap();";
      Check "assert_eq!(event.backend_id, backend_id);";
      Check "assert!(matches!( event.event, \
            codex_app_server_client::AppServerEvent::Disconnected { .. } ));" ]

(* src/app_server_session.rs:4163 *)
let session_discards_ui_patches_and_keeps_text_before_routing () =
  scenario
    [ Act "use codex_app_server_protocol::AgentMessageDeltaNotification;";
      Setup "let (client, _commands, events) = \
            codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Setup "let mut session = AppServerSession::new( \
            crate::backend_id::BackendId::new(), AppServerClient::Cloud(client), \
            ThreadParamsMode::Cloud, );";
      Setup "let expected = AgentMessageDeltaNotification { thread_id: \
            ThreadId::new().to_string(), turn_id: \"turn\".into(), item_id: \
            \"answer\".into(), delta: \"Hello\".into(), delta_encoded: None, };";
      Setup "let send_delta = |text: &str| { let mut delta = expected.clone(); \
            delta.delta = text.into(); events \
            .send(AppServerEvent::ServerNotification(Box::new( \
            ServerNotification::AgentMessageDelta(delta), ))) .unwrap(); };";
      Act "send_delta(\"\");";
      Check "assert!(session.next_event().now_or_never().is_none());";
      Act "send_delta(\"Hello\");";
      Act "send_delta(\"\");";
      Act "drop(events);";
      Setup "let AppServerEvent::ServerNotification(notification) = \
            session.next_event().await.unwrap().event else { panic!(\"expected a \
            notification\"); };";
      Setup "let ServerNotification::AgentMessageDelta(delta) = *notification else { \
            panic!(\"expected a text delta\"); };";
      Check "assert_eq!(delta, expected);";
      Check "assert!(session.next_event().await.is_none());" ]

(* src/app_server_session.rs:4209 *)
let bootstrap_reuses_prefetched_account_without_another_account_read () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir()?;";
      Setup "let mut config = build_config(&codex_home).await;";
      Setup "let mut catalog = codex_models_manager::bundled_models_response()?;";
      Act "for model in &mut catalog.models { model.available_access_programs = \
            Some(crate::test_support::DAYBREAK_PROGRAMS.clone()); }";
      Act "config.model_catalog = Some(catalog);";
      Setup "let mut app_server = crate::start_embedded_app_server_for_picker(&config).a \
            wait?;";
      Setup "let next_request_id = app_server.next_request_id;";
      Setup "let account = GetAccountResponse { user_id: None, workspace_routing: None, \
            account: Some(Account::Chatgpt { email: \
            Some(\"teammate@openai.com\".to_string()), plan_type: \
            codex_protocol::account::PlanType::Plus, workspace_name: None, }), \
            requires_openai_auth: true, };";
      Setup "let bootstrap = app_server.bootstrap_with_account(&config, account).await?;";
      Check "assert_eq!(app_server.next_request_id, next_request_id + 2);";
      Check "assert_eq!( ( bootstrap.account_email.as_deref(), bootstrap.auth_mode, \
            bootstrap.plan_type, bootstrap.feedback_audience, \
            bootstrap.has_chatgpt_account, ), ( Some(\"teammate@openai.com\"), \
            Some(TelemetryAuthMode::Chatgpt), \
            Some(codex_protocol::account::PlanType::Plus), \
            FeedbackAudience::OpenAiEmployee, true, ) );";
      Act "// Account-specific catalog filtering at startup and before/after thread \
            creation. let models = bootstrap.available_models;";
      Check "assert!( models .iter() .any(|model| \
            model.available_access_programs.is_some()) );";
      Setup "let client_home = tempfile::tempdir()?;";
      Setup "let key = \"features.api_key_cyber_access_programs\";";
      Check "for (server_enabled, cli_override, forwarding_enabled) in [ (false, None, \
            false), (true, None, true), (false, Some(true), true), (true, Some(false), \
            false), ] { std::fs::write( codex_home.path().join(\"config.toml\"), \
            format!(\"[features]\\napi_key_cyber_access_programs = \
            {server_enabled}\\n\"), )?; let client_config = Co...";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/app_server_session.rs:4339 *)
let bootstrap_reads_account_when_no_prefetched_account_is_available () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir()?;";
      Setup "let config = build_config(&codex_home).await;";
      Setup "let mut app_server = crate::start_embedded_app_server_for_picker(&config).a \
            wait?;";
      Setup "let next_request_id = app_server.next_request_id;";
      Act "app_server.bootstrap(&config).await?;";
      Check "assert_eq!(app_server.next_request_id, next_request_id + 3);";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/app_server_session.rs:4353 *)
let cloud_bootstrap_waits_for_the_thread_to_supply_its_model () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir()?;";
      Setup "let mut config = build_config(&codex_home).await;";
      Act "config.model = Some(\"local-only-model\".to_string());";
      Setup "let (client, mut commands, _events) = \
            codex_app_server_client::CloudClient::channel(/*capacity*/ 3);";
      Setup "let mut app_server = AppServerSession::new( \
            crate::backend_id::BackendId::new(), AppServerClient::Cloud(client), \
            ThreadParamsMode::Cloud, );";
      Setup "let account = GetAccountResponse { user_id: None, account: \
            Some(Account::Chatgpt { email: Some(\"teammate@openai.com\".to_string()), \
            plan_type: codex_protocol::account::PlanType::Plus, workspace_name: None, \
            }), requires_openai_auth: true, workspace_routing: None, };";
      Setup "let (bootstrap, ()) = tokio::join!(app_server.bootstrap_with_account(&confi \
            g, account), async { for _ in 0..2 { let command = \
            commands.recv().await.expect(\"bootstrap request\"); let \
            codex_app_server_client::CloudOperation::Request(request) = \
            command.operation else { panic!(\"expected bootstrap request\") }; let \
            result ...";
      Setup "let bootstrap = bootstrap?;";
      Check "assert_eq!(bootstrap.default_model, None);";
      Check "assert!(bootstrap.available_models.is_empty());";
      Act "Ok(())" ]

(* src/app_server_session.rs:4406 *)
let bootstrap_empty_catalog_reports_configuration_error () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir()?;";
      Setup "let mut config = build_config(&codex_home).await;";
      Act "config.model = None;";
      Act "config.model_catalog = Some(codex_protocol::openai_models::ModelsResponse::de \
            fault());";
      Setup "let mut app_server = crate::start_embedded_app_server_for_picker(&config).a \
            wait?;";
      Setup "let error = app_server .bootstrap(&config) .await .err() \
            .expect(\"bootstrap requires a model\");";
      Snapshot "insta::assert_snapshot!(error.to_string(), @\"No models are available. \
            Set `model` explicitly or check your model catalog configuration.\");";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/app_server_session.rs:4443 *)
let api_model_with_upgrade_retirement_at () =
  scenario
    [ Act "ApiModel { id: \"model-id\".to_string(), model: \
            \"current-model\".to_string(), upgrade: \
            Some(\"replacement-model\".to_string()), upgrade_info: \
            Some(codex_app_server_protocol::ModelUpgradeInfo { model: \
            \"replacement-model\".to_string(), upgrade_copy: None, model_link: None, \
            migration_markdown: None, retirement_at, }), availa..." ]

(* src/app_server_session.rs:4474 *)
let model_preset_from_api_model_preserves_upgrade_retirement_at () =
  scenario
    [ Setup "let retirement_at = chrono::DateTime::parse_from_rfc3339(\"2030-01-01T00:00 \
            :00Z\") .expect(\"valid RFC 3339 timestamp\") .with_timezone(&chrono::Utc);";
      Setup "let expected_upgrade = |retirement_at| { Some(ModelUpgrade { id: \
            \"replacement-model\".to_string(), migration_config_key: \
            \"current-model\".to_string(), model_link: None, upgrade_copy: None, \
            migration_markdown: None, retirement_at, }) };";
      Check "assert_eq!( vec![ model_preset_from_api_model(api_model_with_upgrade_retire \
            ment_at(Some( retirement_at.timestamp(), ))) .upgrade, \
            model_preset_from_api_model(api_model_with_upgrade_retirement_at( \
            /*retirement_at*/ None, )) .upgrade, \
            model_preset_from_api_model(api_model_with_upgrade_retirement_at(Some(i64::M \
            AX))) .u..." ]

(* src/app_server_session.rs:4511 *)
let app_server_rate_limit_snapshots_deduplicates_top_level_limit_from_map () =
  scenario
    [ Setup "let response = GetAccountRateLimitsResponse { ordinary_usage_allowed: None, \
            account_id: None, rate_limit_upsell: None, rate_limits: \
            rate_limit_snapshot(\"codex\"), rate_limits_by_limit_id: \
            Some(HashMap::from([ (\"codex\".to_string(), \
            rate_limit_snapshot(\"codex\")), (\"other\".to_string(), \
            rate_limit_snapshot(\"other\")), ]))...";
      Setup "let snapshots = app_server_rate_limit_snapshots(response);";
      Check "assert_eq!( snapshots .iter() .map(|snapshot| snapshot.limit_id.as_deref()) \
            .collect::<Vec<_>>(), vec![Some(\"codex\"), Some(\"other\")] );" ]

(* src/app_server_session.rs:4536 *)
let thread_settings_update_compat_detects_unsupported_errors () =
  scenario
    [ Setup "let cases = [ (JSONRPC_METHOD_NOT_FOUND, \"method not found\", true), ( \
            JSONRPC_INVALID_REQUEST, \"thread/settings/update requires experimentalApi \
            capability\", true, ), ( JSONRPC_INVALID_REQUEST, \"Invalid request: unknown \
            variant `thread/settings/update`\", true, ), (JSONRPC_INVALID_REQUEST, \
            \"invalid thread id\", false), ];";
      Check "for (code, message, expected) in cases { let source = JSONRPCErrorError { \
            code, data: None, message: message.to_string(), }; assert_eq!( \
            is_method_unsupported(&source, THREAD_SETTINGS_UPDATE_METHOD), expected, \
            \"{message}\" ); }" ]

(* src/app_server_session.rs:4567 *)
let history_pagination_compat_detects_unsupported_server_fields () =
  scenario
    [ Setup "let cases = [ (JSONRPC_INVALID_PARAMS, \"unknown field `historyMode`\", \
            true), ( JSONRPC_INVALID_REQUEST, \"thread/resume.excludeTurns requires \
            experimentalApi capability\", true, ), ( JSONRPC_INVALID_REQUEST, \
            \"thread/fork.excludeTurns requires experimentalApi capability\", true, ), ( \
            JSONRPC_METHOD_NOT_FOUND, \"unknown m...";
      Check "for (code, message, expected) in cases { let source = JSONRPCErrorError { \
            code, data: None, message: message.to_string(), }; assert_eq!( \
            is_history_pagination_unsupported(&source), expected, \"{message}\" ); }" ]

(* src/app_server_session.rs:4619 *)
let ephemeral_thread_start_does_not_request_paginated_history () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let mut config = build_config(&temp_dir).await;";
      Act "config.ephemeral = true;";
      Setup "let params = thread_start_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Embedded), &config, \
            ThreadParamsMode::Embedded, /*remote_cwd_override*/ None, \
            /*session_start_source*/ None, );";
      Check "assert_eq!(params.ephemeral, Some(true));";
      Check "assert_eq!(params.history_mode, None);" ]

(* src/app_server_session.rs:4637 *)
let cloud_start_resume_and_turn_leave_settings_server_owned () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let mut config = build_config(&temp_dir).await;";
      Act "config.base_instructions = Some(\"local base instructions\".to_string());";
      Act "config.developer_instructions = Some(\"local developer \
            instructions\".to_string());";
      Act "config.daybreak_enabled = true;";
      Act "config.ephemeral = true;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let (client, mut commands, _events) = \
            codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Setup "let request_handle = AppServerClient::Cloud(client).request_handle();";
      Setup "let mut launch_choices = StartupLaunchChoices::default();";
      Act "launch_choices.model = Some(\"explicit-model\".to_string());";
      Act "launch_choices.effort = Some(serde_json::json!(\"high\"));";
      Setup "let local_settings = crate::test_support::client_settings(&config);";
      Setup "let (start, sent_params) = tokio::join!( start_thread_with_request_handle( \
            request_handle.clone(), &local_settings, config.clone(), \
            ThreadParamsMode::Cloud, Some(std::path::PathBuf::from(\"/local/workspace\") \
            ), ThreadToolTransport::Dynamic, launch_choices.clone(), ), async { let \
            command = commands.recv().await.expect(...";
      Setup "let _ = start.expect_err(\"recording response should stop startup\");";
      Act "launch_choices.cloud_environment = Some( \
            codex_app_server_client::EnvironmentSelection::Saved(\"ws~asenvcfg_saved\".i \
            nto()), );";
      Setup "let (selected_start, selection) = tokio::join!( \
            start_thread_with_request_handle( request_handle, &local_settings, \
            config.clone(), ThreadParamsMode::Cloud, /*remote_cwd_override*/ None, \
            ThreadToolTransport::Dynamic, launch_choices, ), async { let command = \
            commands.recv().await.expect(\"selected Cloud startup\"); let ...";
      Setup "let _ = selected_start.expect_err(\"recording response should stop startup\");";
      Check "assert_eq!( selection, (\"ws~asenvcfg_saved\".to_string(), \
            sent_params.clone()) );";
      Act "config.model = Some(\"local-config-model\".to_string());";
      Check "assert_eq!( thread_start_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Cloud), &config, \
            ThreadParamsMode::Cloud, /*remote_cwd_override*/ None, \
            /*session_start_source*/ None, ), ThreadStartParams { service_name: \
            Some(\"codex_cloud\".into()), ..Default::default() } );";
      Setup "let resume = thread_resume_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Cloud), config, \
            thread_id, ThreadParamsMode::Cloud, \
            Some(std::path::Path::new(\"/local/workspace\")), \
            ResumeModelSettings::Launch { model: None, effort: None, }, \
            crate::resume_permissions::ResumePermissions::CURRENT_...";
      Check "assert_eq!( sent_params, ThreadStartParams { service_name: \
            Some(\"codex_cloud\".into()), model: Some(\"explicit-model\".to_string()), \
            ..Default::default() } );";
      Check "assert_eq!( resume, ThreadResumeParams { thread_id: thread_id.to_string(), \
            ..ThreadResumeParams::default() } );";
      Setup "let (client, mut commands, _events) = \
            codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Setup "let mut app_server = AppServerSession::new( \
            crate::backend_id::BackendId::new(), AppServerClient::Cloud(client), \
            ThreadParamsMode::Cloud, );";
      Setup "let client_user_message_id = \"local-message-id\".to_string();";
      Setup "let input = vec![UserInput::Text { text: \"hello from the \
            TUI\".to_string(), text_elements: Vec::new(), }];";
      Setup "let output_schema = serde_json::json!({\"type\": \"string\"});";
      Setup "let (turn, sent_params) = tokio::join!( app_server.turn_start( thread_id, \
            \"user\", client_user_message_id.clone(), input.clone(), \
            test_path_buf(\"/local/workspace\"), \
            Some(codex_app_server_protocol::AskForApproval::Never), \
            Some(codex_app_server_protocol::ApprovalsReviewer::User), \
            TurnPermissionsOverride::ActiveProfile(...";
      Setup "let _ = turn.expect_err(\"recording response should stop turn start\");";
      Check "assert_eq!( sent_params, TurnStartParams { thread_id: \
            thread_id.to_string(), client_user_message_id: Some(client_user_message_id), \
            input, turn_trigger: Some(\"user\".to_string()), output_schema: \
            Some(output_schema), cyber_access_program: \
            Some(CyberAccessProgram::DaybreakBlue.into()), ..TurnStartParams::default() \
            } );" ]

(* src/app_server_session.rs:4846 *)
let shared_thread_start_preserves_explicit_session_overrides () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir()?;";
      Setup "let workspace = codex_home.path().join(\"workspace\");";
      Act "std::fs::create_dir(&workspace)?;";
      Act "std::fs::write( codex_home.path().join(\"config.toml\"), \"sandbox_mode = \
            \\\"workspace-write\\\"\\n[sandbox_workspace_write]\\nnetwork_access = \
            true\\n\", )?;";
      Setup "let server_config = build_config(&codex_home).await;";
      Setup "let config = ConfigBuilder::default() \
            .codex_home(codex_home.path().to_path_buf()) \
            .harness_overrides(ConfigOverrides { cwd: Some(workspace.clone()), \
            ..ConfigOverrides::default() }) .cli_overrides(vec![ ( \
            \"suppress_unstable_features_warning\".to_string(), \
            toml::Value::Boolean(true), ), ( \"features.multi_agent_mode\".t...";
      Setup "let params = thread_start_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Remote), &config, \
            ThreadParamsMode::Remote, /*remote_cwd_override*/ None, \
            /*session_start_source*/ None, );";
      Setup "let overrides = params.config.unwrap_or_default();";
      Check "assert_eq!( ( overrides.get(\"features\").cloned(), \
            overrides.get(\"sandbox_workspace_write\").cloned(), \
            overrides.get(\"instructions\").cloned(), \
            overrides.get(\"suppress_unstable_features_warning\").cloned(), ), ( \
            Some(serde_json::json!({ \"multi_agent_mode\": true })), \
            Some(serde_json::json!({ \"network_access\": false })), ...";
      Check "for mode in [ThreadParamsMode::Embedded, ThreadParamsMode::Remote] { let \
            mut app_server = crate::start_embedded_app_server_for_picker(&server_config) \
            .await?; app_server.thread_params_mode = mode; \
            app_server.remote_cwd_override = Some(workspace.clone()); let started = \
            app_server.start_thread(&config).await?; let expe...";
      Act "Ok(())" ]

(* src/app_server_session.rs:4946 *)
let thread_start_params_include_cwd_for_embedded_sessions () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = ConfigBuilder::default() \
            .codex_home(temp_dir.path().to_path_buf()) \
            .harness_overrides(ConfigOverrides { default_permissions: \
            Some(BUILT_IN_PERMISSION_PROFILE_WORKSPACE.to_string()), \
            ..ConfigOverrides::default() }) .build() .await .expect(\"config should \
            build\");";
      Setup "let params = thread_start_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Embedded), &config, \
            ThreadParamsMode::Embedded, /*remote_cwd_override*/ None, \
            /*session_start_source*/ None, );";
      Check "assert_eq!(params.cwd, Some(config.cwd.to_string_lossy().to_string()));";
      Check "assert_eq!( params.runtime_workspace_roots, \
            Some(LegacyAppPathString::from_abs_paths(&config.workspace_roots)) );";
      Check "assert_eq!(params.sandbox, None);";
      Check "assert_eq!( params.permissions, config .permissions \
            .active_permission_profile() .map(permission_profile_id_from_active_profile) );";
      Check "assert_eq!(params.model_provider, None);";
      Check "assert_eq!(params.thread_source, Some(ThreadSource::User));";
      Check "assert_eq!(params.dynamic_tools, None);" ]

(* src/app_server_session.rs:4985 *)
let thread_start_params_can_mark_clear_source () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = build_config(&temp_dir).await;";
      Setup "let params = thread_start_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Embedded), &config, \
            ThreadParamsMode::Embedded, /*remote_cwd_override*/ None, \
            Some(ThreadStartSource::Clear), );";
      Check "assert_eq!(params.session_start_source, Some(ThreadStartSource::Clear));" ]

(* src/app_server_session.rs:5001 *)
let embedded_turn_permissions_use_active_profile_selection () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace/project\").abs();";
      Setup "let active_permission_profile = \
            ActivePermissionProfile::new(BUILT_IN_PERMISSION_PROFILE_WORKSPACE);";
      Setup "let expected_permissions = permission_profile_id_from_active_profile(active \
            _permission_profile.clone());";
      Setup "let (sandbox_policy, permissions) = turn_permissions_overrides( \
            TurnPermissionsOverride::ActiveProfile(active_permission_profile), \
            cwd.as_path(), ) .expect(\"active permission profile should be supported\");";
      Check "assert_eq!(sandbox_policy, None);";
      Check "assert_eq!(permissions, Some(expected_permissions));" ]

(* src/app_server_session.rs:5019 *)
let embedded_turn_permissions_select_profile_id_only () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace/project\").abs();";
      Setup "let active_permission_profile = \
            ActivePermissionProfile::new(BUILT_IN_PERMISSION_PROFILE_WORKSPACE);";
      Setup "let (sandbox_policy, permissions) = turn_permissions_overrides( \
            TurnPermissionsOverride::ActiveProfile(active_permission_profile), \
            cwd.as_path(), ) .expect(\"active permission profile should be supported\");";
      Check "assert_eq!(sandbox_policy, None);";
      Check "assert_eq!( permissions, Some(BUILT_IN_PERMISSION_PROFILE_WORKSPACE.to_stri \
            ng()) );" ]

(* src/app_server_session.rs:5038 *)
let turn_permissions_preserve_thread_permissions_without_override () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace/project\").abs();";
      Setup "let (sandbox_policy, permissions) = \
            turn_permissions_overrides(TurnPermissionsOverride::Preserve, cwd.as_path()) \
            .expect(\"preserving permissions should be supported\");";
      Check "assert_eq!(sandbox_policy, None);";
      Check "assert_eq!(permissions, None);" ]

(* src/app_server_session.rs:5050 *)
let legacy_turn_permissions_project_to_sandbox_when_explicitly_overridden () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace/project\").abs();";
      Setup "let (sandbox_policy, permissions) = turn_permissions_overrides( \
            TurnPermissionsOverride::LegacySandbox(PermissionProfile::read_only()), \
            cwd.as_path(), ) .expect(\"read-only permission profile should be supported\");";
      Check "assert_eq!( sandbox_policy, \
            Some(codex_app_server_protocol::SandboxPolicy::ReadOnly { network_access: \
            false }) );";
      Check "assert_eq!(permissions, None);" ]

(* src/app_server_session.rs:5069 *)
let legacy_turn_permissions_preserve_workspace_write () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace/project\").abs();";
      Setup "let (sandbox_policy, permissions) = turn_permissions_overrides( \
            TurnPermissionsOverride::LegacySandbox(PermissionProfile::workspace_write()) \
            , cwd.as_path(), ) .expect(\"workspace-write permission profile should be \
            supported\");";
      Check "assert_eq!( sandbox_policy, \
            Some(codex_app_server_protocol::SandboxPolicy::WorkspaceWrite { \
            writable_roots: Vec::new(), network_access: false, exclude_tmpdir_env_var: \
            false, exclude_slash_tmp: false, }) );";
      Check "assert_eq!(permissions, None);" ]

(* src/app_server_session.rs:5091 *)
let legacy_turn_permissions_reject_non_cwd_write_roots () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace/project\").abs();";
      Setup "let extra_root = test_path_buf(\"/workspace/extra\").abs();";
      Setup "let permission_profile = PermissionProfile::Managed { network: \
            NetworkSandboxPolicy::Restricted, file_system: \
            ManagedFileSystemPermissions::Restricted { entries: vec![ \
            FileSystemSandboxEntry { path: FileSystemPath::Special { value: \
            FileSystemSpecialPath::Root, }, access: FileSystemAccessMode::Read, \
            missing_path_beha...";
      Setup "let error = turn_permissions_overrides( \
            TurnPermissionsOverride::LegacySandbox(permission_profile), cwd.as_path(), ) \
            .expect_err(\"non-cwd write roots must not grant cwd write access\");";
      Check "assert_eq!( error.to_string(), \"the selected permission profile cannot be \
            safely represented by the legacy app-server sandbox policy; select a named \
            or legacy-compatible permission profile\" );" ]

(* src/app_server_session.rs:5130 *)
let legacy_turn_permissions_reject_restrictions_lost_by_projection () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace/project\").abs();";
      Setup "let docs = test_path_buf(\"/workspace/project/docs\").abs();";
      Check "for (path, access) in [ ( FileSystemPath::Path { path: docs.clone().into(), \
            }, FileSystemAccessMode::Read, ), ( FileSystemPath::Path { path: docs.into() \
            }, FileSystemAccessMode::Deny, ), ( FileSystemPath::GlobPattern { pattern: \
            \"**/*.secret\".to_string(), }, FileSystemAccessMode::Deny, ), ] { let mut \
            permission_profi..." ]

(* src/app_server_session.rs:5187 *)
let remote_turn_permissions_preserve_active_profile_selection () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace/project\").abs();";
      Setup "let active_permission_profile = ActivePermissionProfile::new(\"strict\");";
      Setup "let expected_permissions = permission_profile_id_from_active_profile(active \
            _permission_profile.clone());";
      Setup "let (sandbox_policy, permissions) = turn_permissions_overrides( \
            TurnPermissionsOverride::ActiveProfile(active_permission_profile), \
            cwd.as_path(), ) .expect(\"active permission profile should be supported\");";
      Check "assert_eq!(sandbox_policy, None);";
      Check "assert_eq!(permissions, Some(expected_permissions));" ]

(* src/app_server_session.rs:5204 *)
let thread_lifecycle_params_omit_local_paths_for_remote_sessions () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = build_config(&temp_dir).await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let expected_sandbox = sandbox_mode_from_permission_profile( \
            &config.permissions.effective_permission_profile(), config.cwd.as_path(), );";
      Setup "let start = thread_start_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Remote), &config, \
            ThreadParamsMode::Remote, /*remote_cwd_override*/ None, \
            /*session_start_source*/ None, );";
      Setup "let resume = thread_resume_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Remote), \
            config.clone(), thread_id, ThreadParamsMode::Remote, /*remote_cwd_override*/ \
            None, ResumeModelSettings::Launch { model: None, effort: None, }, \
            crate::resume_permissions::ResumePermissions::CURRENT_CONFIG, );";
      Setup "let fork = thread_fork_params_from_config( \
            LaunchOverrides::for_session(&config, ThreadParamsMode::Remote), config, \
            thread_id, ThreadParamsMode::Remote, /*remote_cwd_override*/ None, );";
      Check "assert_eq!(start.cwd, None);";
      Check "assert_eq!(resume.cwd, None);";
      Check "assert_eq!(fork.cwd, None);";
      Check "assert_eq!(start.runtime_workspace_roots, None);";
      Check "assert_eq!(resume.runtime_workspace_roots, None);";
      Check "assert_eq!(fork.runtime_workspace_roots, None);";
      Check "assert_eq!(start.model_provider, None);";
      Check "assert_eq!(resume.model_provider, None);";
      Check "assert_eq!(fork.model_provider, None);";
      Check "assert_eq!(start.sandbox, expected_sandbox);";
      Check "assert_eq!(resume.sandbox, None);";
      Check "assert_eq!(resume.approval_policy, None);";
      Check "assert_eq!(resume.approvals_reviewer, None);";
      Check "assert_eq!(fork.sandbox, expected_sandbox);";
      Check "assert_eq!(start.permissions, None);";
      Check "assert_eq!(resume.permissions, None);";
      Check "assert_eq!(fork.permissions, None);";
      Check "assert_eq!(start.thread_source, Some(ThreadSource::User));";
      Check "assert_eq!(fork.thread_source, Some(ThreadSource::User));" ]

let all_scenarios =
  [ pending_select_exit_key_ends_on_completion_or_release ();
    backtrack_revert_before_turn_id_resolves_first_and_later_prompts ();
    backtrack_revert_before_turn_id_rejects_mid_turn_steers ();
    backtrack_revert_skips_unloaded_prompts_after_a_late_item ();
    backtrack_revert_partial_history_does_not_make_a_steer_editable ();
    backtrack_revert_before_turn_id_rejects_in_progress_and_missing_prompts ();
    backtrack_revert_before_turn_id_skips_hidden_review_prompts ();
    backtrack_revert_before_turn_id_skips_hidden_nested_review_prompts ();
    backtrack_matches_the_display_before_restoring_a_question_for_editing ();
    cloud_backtrack_restores_an_unannotated_desktop_plugin ();
    backtrack_revert_before_turn_id_restores_canonical_mention_bindings ();
    backtrack_target_requires_user_message ();
    backtrack_unavailable_info_message_snapshot ();
    realtime_offer_is_redacted_in_diagnostics_and_preserved_for_signaling ();
    realtime_speech_is_redacted_in_diagnostics_and_preserved_for_signaling ();
    absolute_path ();
    converts_request_permissions_into_granted_permissions ();
    converts_request_permissions_into_canonical_granted_permissions ();
    build_config ();
    picker_views_use_distinct_request_id_namespaces ();
    picker_view_shutdown_preserves_live_event_stream ();
    session_discards_ui_patches_and_keeps_text_before_routing ();
    bootstrap_reuses_prefetched_account_without_another_account_read ();
    bootstrap_reads_account_when_no_prefetched_account_is_available ();
    cloud_bootstrap_waits_for_the_thread_to_supply_its_model ();
    bootstrap_empty_catalog_reports_configuration_error ();
    api_model_with_upgrade_retirement_at ();
    model_preset_from_api_model_preserves_upgrade_retirement_at ();
    app_server_rate_limit_snapshots_deduplicates_top_level_limit_from_map ();
    thread_settings_update_compat_detects_unsupported_errors ();
    history_pagination_compat_detects_unsupported_server_fields ();
    ephemeral_thread_start_does_not_request_paginated_history ();
    cloud_start_resume_and_turn_leave_settings_server_owned ();
    shared_thread_start_preserves_explicit_session_overrides ();
    thread_start_params_include_cwd_for_embedded_sessions ();
    thread_start_params_can_mark_clear_source ();
    embedded_turn_permissions_use_active_profile_selection ();
    embedded_turn_permissions_select_profile_id_only ();
    turn_permissions_preserve_thread_permissions_without_override ();
    legacy_turn_permissions_project_to_sandbox_when_explicitly_overridden ();
    legacy_turn_permissions_preserve_workspace_write ();
    legacy_turn_permissions_reject_non_cwd_write_roots ();
    legacy_turn_permissions_reject_restrictions_lost_by_projection ();
    remote_turn_permissions_preserve_active_profile_selection ();
    thread_lifecycle_params_omit_local_paths_for_remote_sessions () ]

(* ---- executable semantic pins ---- *)
(* realtime payload redaction in diagnostics and the
   backtrack preview-key plan behind the revert scenarios. *)
let backtrack_command_approval_session_bootstrap_pin =
  Codex_app_command_sender_surface.realtime_sdp_debug "v=0 secret"
  = "<redacted>"
  && Codex_app_command_sender_surface.realtime_speech_text_debug
       "hello"
     = "<redacted>"
  && Codex_welcome_provider_recap_resume_backtrack_surface
     .handle_backtrack_preview_key_plan ~kind:"Press"
       ~code:"Enter" ~modifiers_empty:true
       ~open_transcript_pressed:false
       ~pager_bound_navigation:false ~has_base_id:true
       ~offline:false ~has_overlay:false
     = `Confirm_backtrack
  && Codex_welcome_provider_recap_resume_backtrack_surface
     .handle_backtrack_preview_key_plan ~kind:"Press"
       ~code:"Enter" ~modifiers_empty:true
       ~open_transcript_pressed:false
       ~pager_bound_navigation:false ~has_base_id:true
       ~offline:true ~has_overlay:false
     = `Handled
