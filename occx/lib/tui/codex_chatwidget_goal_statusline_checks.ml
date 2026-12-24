(* ChatWidget goal/statusline checks: body transcription. Upstream:
   src/chatwidget/clipboard_tests.rs (1),
   src/chatwidget/goal_status.rs (9),
   src/chatwidget/input_queue.rs (2),
   src/chatwidget/interrupts.rs (5),
   src/chatwidget/pets_tests.rs (6),
   src/chatwidget/read_only.rs (1),
   src/chatwidget/reasoning_shortcuts.rs (6),
   src/chatwidget/skills.rs (4),
   src/chatwidget/slash_command_args_tests.rs (2),
   src/chatwidget/status_state.rs (2),
   src/chatwidget/statusline_contract_tests.rs (2),
   src/chatwidget/statusline_reader_tests.rs (21),
   src/chatwidget/statusline_state.rs (1) at 52baeae
   (62 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   clipboard image jobs, goal status/usage, input queue, interrupt
   prompt resolution, pet loading, read-only external-writer notice,
   reasoning shortcuts, skills, slash-command arguments, guardian/
   retry status state and the statusline reader/contract.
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

(* ---- src/chatwidget/clipboard_tests.rs ---- *)

(* src/chatwidget/clipboard_tests.rs:19 *)
let image_job_typing_submission_timeout_and_stale_completion () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let hint = |chat: &ChatWidget| { let view = \
       render_bottom_popup(chat, /*width*/ 80); \
       view.lines().last().unwrap().trim().to_owned() };";
      Act "chat.apply_external_edit(\"before \".into());";
      Setup "let deadline = Instant::now() + Duration::from_secs(/*secs*/ \
       30);";
      Setup "let action = chat.handle_paste(String::new());";
      Check "assert_eq!(context, ClipboardPasteContext::EmptyPaste);";
      Check "assert!(chat.bottom_pane.can_preview_link());";
      Setup "let staged = \
       tempfile::NamedTempFile::new().unwrap().into_temp_path();";
      Setup "let discarded_path = staged.to_path_buf();";
      Check "assert_eq!(chat.composer_text_with_pending(), \"new draft\");";
      Check "assert!(accepted_paths.iter().all(|path| !path.exists()));" ]

(* ---- src/chatwidget/goal_status.rs ---- *)

(* src/chatwidget/goal_status.rs:119 *)
let active_goal_usage_prefers_token_budget () =
  scenario
    [ Check "assert_eq!( active_goal_usage( Some(50_000), /*tokens_used*/ \
       12_500, /*time_used_seconds*/ 90 ), Some(\"12.5K / \
       50K\".to_string()) );" ]

(* src/chatwidget/goal_status.rs:131 *)
let active_goal_usage_reports_time_without_budget () =
  scenario
    [ Check "assert_eq!( active_goal_usage( /*token_budget*/ None, \
       /*tokens_used*/ 12_500, /*time_used_seconds*/ 120, ), \
       Some(\"2m\".to_string()) );" ]

(* src/chatwidget/goal_status.rs:142 *)
let stopped_goal_budget_usage_reports_budgeted_tokens () =
  scenario
    [ Check "assert_eq!( stopped_goal_budget_usage(Some(50_000), \
       /*tokens_used*/ 63_876), Some(\"63.9K / 50K \
       tokens\".to_string()) );" ]

(* src/chatwidget/goal_status.rs:150 *)
let stopped_goal_budget_usage_omits_unbudgeted_usage () =
  scenario
    [ Check "assert_eq!( stopped_goal_budget_usage(/*token_budget*/ None, \
       /*tokens_used*/ 12_500), None );" ]

(* src/chatwidget/goal_status.rs:158 *)
let completed_goal_usage_reports_tokens_when_budgeted () =
  scenario
    [ Check "assert_eq!( completed_goal_usage( Some(50_000), \
       /*tokens_used*/ 40_000, /*time_used_seconds*/ 120, ), \"40K \
       tokens\".to_string() );" ]

(* src/chatwidget/goal_status.rs:170 *)
let completed_goal_usage_reports_time_without_token_budget () =
  scenario
    [ Check "assert_eq!( completed_goal_usage( /*token_budget*/ None, \
       /*tokens_used*/ 40_000, /*time_used_seconds*/ 36_720, ), \"10h \
       12m\".to_string() );" ]

(* src/chatwidget/goal_status.rs:181 *)
let active_goal_status_includes_current_turn_elapsed_time () =
  scenario
    [ Setup "let observed_at = Instant::now();";
      Setup "let state = active_goal_state(observed_at, \
       /*time_used_seconds*/ 60);";
      Check "assert_eq!( state.indicator( observed_at + \
       Duration::from_secs(60), Some(observed_at - Durat ... \
       tusIndicator::Active { usage: Some(\"2m\".to_string())" ]

(* src/chatwidget/goal_status.rs:197 *)
let active_goal_status_does_not_count_idle_time_before_turn_start () =
  scenario
    [ Setup "let observed_at = Instant::now();";
      Setup "let active_turn_started_at = observed_at + \
       Duration::from_secs(120);";
      Setup "let state = active_goal_state(observed_at, \
       /*time_used_seconds*/ 60);";
      Check "assert_eq!( state.indicator( active_turn_started_at + \
       Duration::from_secs(60), Some(active_t ... \
       tusIndicator::Active { usage: Some(\"2m\".to_string())" ]

(* src/chatwidget/goal_status.rs:213 *)
let active_goal_state () =
  scenario
    [ Act "GoalStatusState::new( AppThreadGoal { thread_id: \
       \"thread\".to_string(), objective: \"do the \
       thing\".to_string(), status: AppThreadGoalStatus::Active,..." ]

(* ---- src/chatwidget/input_queue.rs ---- *)

(* src/chatwidget/input_queue.rs:201 *)
let preview_keeps_queue_categories_separate () =
  scenario
    [ Setup "let mut state = InputQueueState::default();";
      Act "state .queued_user_messages \
       .push_back(UserMessage::from(\"queued\").into());";
      Act "state .rejected_steers_queue \
       .push_back(UserMessage::from(\"rejected\"));";
      Act "state.pending_steers.push_back(PendingSteer { client_id: \
       \"test-submission\".to_string(), admitted_turn_id: None, \
       retry_on_interrupt: false, needs_co..." ]

(* src/chatwidget/input_queue.rs:235 *)
let clear_resets_all_input_queues () =
  scenario
    [ Setup "let mut state = InputQueueState::default();";
      Act "state .queued_user_messages \
       .push_back(UserMessage::from(\"queued\").into());";
      Act "state .rejected_steers_queue \
       .push_back(UserMessage::from(\"rejected\"));";
      Act "state.user_turn_pending_start = true;";
      Act "state.submit_pending_steers_after_interrupt = true;";
      Check "assert!(state.queued_user_messages.is_empty());";
      Check "assert!(state.queued_user_message_history_records.is_empty() \
       );";
      Check "assert!(!state.user_turn_pending_start);";
      Check "assert!(state.rejected_steers_queue.is_empty());";
      Check "assert!(state.rejected_steer_history_records.is_empty());";
      Check "assert!(!state.submit_pending_steers_after_interrupt);" ]

(* ---- src/chatwidget/interrupts.rs ---- *)

(* src/chatwidget/interrupts.rs:198 *)
let exec_approval () =
  scenario
    [ Act "ExecApprovalRequestEvent { kind: Default::default(), call_id: \
       call_id.to_string(), approval_id: \
       approval_id.map(str::to_string), turn_id: \"turn\".to..." ]

(* src/chatwidget/interrupts.rs:216 *)
let command_execution () =
  scenario
    [ Act "ThreadItemPayload::CommandExecution { model_context: None, \
       sandbox_type: None, executor_environment_id: None, id: \
       call_id.to_string(), command: \"tr..." ]

(* src/chatwidget/interrupts.rs:237 *)
let remove_resolved_prompt_removes_matching_user_input_only () =
  scenario
    [ Setup "let mut manager = InterruptManager::new();";
      Act "manager.push_user_input(user_input(\"call-a\"));";
      Act "manager.push_user_input(user_input(\"call-b\"));";
      Check "assert!(manager.has_pending_prompt());";
      Check "assert!( \
       manager.remove_resolved_prompt(&ResolvedAppServerRequest::Us \
       erInput { request_id: \
       AppServerRequestId::String(\"call-b\".to_string())," ]

(* src/chatwidget/interrupts.rs:267 *)
let remove_resolved_prompt_matches_exec_approval_id () =
  scenario
    [ Setup "let mut manager = InterruptManager::new();";
      Act "manager.push_exec_approval(exec_approval(\"call\", \
       Some(\"approval\")));";
      Check "assert!( \
       !manager.remove_resolved_prompt(&ResolvedAppServerRequest::E \
       xecApproval { thread_id: \"thread-1\".to_string(), id: \
       \"call\".to_string()," ]

(* src/chatwidget/interrupts.rs:289 *)
let remove_resolved_prompt_keeps_lifecycle_events () =
  scenario
    [ Setup "let mut manager = InterruptManager::new();";
      Act "manager.push_item_started(command_execution(\"call\"));";
      Check "assert!(!manager.has_pending_prompt());";
      Check "assert!( \
       !manager.remove_resolved_prompt(&ResolvedAppServerRequest::E \
       xecApproval { thread_id: \"thread-1\".to_string(), id: \
       \"call\".to_string()," ]

(* ---- src/chatwidget/pets_tests.rs ---- *)

(* src/chatwidget/pets_tests.rs:6 *)
let pet_load_without_runtime_sends_completion_event () =
  scenario
    [ Setup "let (tx, mut rx) = tokio::sync::mpsc::unbounded_channel();";
      Setup "let app_event_tx = AppEventSender::new(tx);";
      Act "spawn_pet_load( async { Ok::<Option<crate::pets::AmbientPet>, \
       String>(None)" ]

(* src/chatwidget/pets_tests.rs:30 *)
let configured_pet_loads_are_scoped_across_widget_replacements () =
  scenario
    [ Setup "let (mut replaced_chat, _replaced_tx, mut replaced_rx, \
       _replaced_op_rx) = \
       crate::chatwidget::tests::make_chatwidget_manual_with_sender \
       ().await;";
      Setup "let (mut chat, _tx, mut rx, _op_rx) = \
       crate::chatwidget::tests::make_chatwidget_manual_with_sender \
       ().await;";
      Setup "let codex_home = tempfile::tempdir().unwrap();";
      Act "replaced_chat.local_settings.codex_home = \
       AbsolutePathBuf::from_absolute_path(codex_home.path()).expec \
       t(\"absolute temporary path\");";
      Act "chat.local_settings.codex_home = \
       AbsolutePathBuf::from_absolute_path(codex_home.path()).expec \
       t(\"absolute temporary path\");";
      Setup "let AppEvent::ConfiguredPetLoaded { generation: \
       replaced_generation, .. } = replaced_event else { \
       panic!(\"expected configured pet completion\"); };";
      Act "chat.set_tui_pet(/*pet*/ Some(pet_id.clone()));";
      Check "assert_eq!(loaded_pet_id, pet_id);";
      Check "assert!(!chat.finish_configured_pet_load( replaced_generation, \
       pet_id.clone(), /*result*/ Ok(None), ));";
      Check "assert!(chat.finish_configured_pet_load( generation, pet_id, \
       /*result*/ Ok(Some(crate::pets: ... ster.clone(), \
       /*animations_enabled*/ false, ))), ));";
      Check "assert!( chat.ambient_pet_draw(area, area.bottom(), \
       /*shortcut_hud_area*/ None) .is_some() );" ]

(* src/chatwidget/pets_tests.rs:97 *)
let shared_pet_load_uses_cached_builtin_assets () =
  scenario
    [ Setup "let (chat, _tx, _rx, _op_rx) = \
       crate::chatwidget::tests::make_chatwidget_manual_with_sender \
       ().await;";
      Setup "let codex_home = tempfile::tempdir().unwrap();";
      Act "crate::pets::write_test_pack(codex_home.path());";
      Act "crate::pets::load_pet_with_assets( \
       crate::pets::DEFAULT_PET_ID.to_string(), \
       AbsolutePathBuf::from_absolute_path(codex_home.path()).expec \
       t(\"absolute...";
      Check "assert!( codex_home .path() .join(\"cache\") \
       .join(\"tui-pets\") .join(\"frame-cache\") \
       .join(crate::pets::DEFAULT_PET_ID) .is_dir() );" ]

(* src/chatwidget/pets_tests.rs:125 *)
let stale_pet_preview_completion_keeps_current_preview () =
  scenario
    [ Setup "let (mut chat, _tx, _rx, _op_rx) = \
       crate::chatwidget::tests::make_chatwidget_manual_with_sender \
       ().await;";
      Act "chat.pet_picker_preview_request_id = Some(2);";
      Act "chat.pet_picker_preview_pet = \
       Some(crate::pets::test_ambient_pet( \
       chat.frame_requester.clone(), /*animations_enabled*/ false, \
       ));";
      Act "chat.finish_pet_picker_preview_load(/*request_id*/ 1, \
       Err(\"stale preview\".to_string()));";
      Check "assert!(chat.pet_picker_preview_pet.is_some());";
      Check "assert_eq!(chat.pet_picker_preview_request_id, Some(2));" ]

(* src/chatwidget/pets_tests.rs:141 *)
let stale_pet_selection_completion_keeps_current_loading_popup () =
  scenario
    [ Setup "let (mut chat, _tx, _rx, _op_rx) = \
       crate::chatwidget::tests::make_chatwidget_manual_with_sender \
       ().await;";
      Setup "let (mut previous_chat, _, _, _) = \
       crate::chatwidget::tests::make_chatwidget_manual_with_sender \
       ().await;";
      Setup "let stale_request_id = \
       previous_chat.show_pet_selection_loading_popup();";
      Setup "let current_request_id = \
       chat.show_pet_selection_loading_popup();";
      Check "assert!(!chat.finish_pet_selection_loading_popup(stale_reque \
       st_id));";
      Check "assert_eq!( chat.bottom_pane.active_view_id(), \
       Some(crate::chatwidget::PET_SELECTION_LOADING_VIEW_ID) );";
      Check "assert!(chat.finish_pet_selection_loading_popup(current_requ \
       est_id));";
      Check "assert_eq!(chat.bottom_pane.active_view_id(), None);" ]

(* src/chatwidget/pets_tests.rs:159 *)
let reloading_pet_policy_hides_the_pet_and_discards_pending_selection () =
  scenario
    [ Setup "let (mut chat, _tx, _rx, _op_rx) = \
       crate::chatwidget::tests::make_chatwidget_manual_with_sender \
       ().await;";
      Act "chat.install_test_ambient_pet_for_tests(/*animations_enabled \
       */ false);";
      Setup "let selected = chat.local_settings.tui.pet.clone();";
      Check "assert!(chat.ambient_pet_wrap_reserved_cols() > 0);";
      Setup "let request_id = chat.show_pet_selection_loading_popup();";
      Check "assert_eq!(chat.bottom_pane.active_view_id(), None);";
      Check "assert_eq!(chat.ambient_pet_wrap_reserved_cols(), 0);";
      Check "assert!(chat.ambient_pet.is_none());";
      Check "assert_eq!(chat.local_settings.tui.pet, selected);";
      Act "config.features.enable(Feature::Pets).unwrap();";
      Check "assert!(!chat.finish_pet_selection_loading_popup(request_id) \
       );" ]

(* ---- src/chatwidget/read_only.rs ---- *)

(* src/chatwidget/read_only.rs:82 *)
let show_external_writer_thread () =
  scenario
    [ Act "self.show_read_only_thread(ReadOnlyThread::ExternalWriter);" ]

(* ---- src/chatwidget/reasoning_shortcuts.rs ---- *)

(* src/chatwidget/reasoning_shortcuts.rs:200 *)
let next_reasoning_effort_raises_from_default_anchor () =
  scenario
    [ Setup "let choices = vec![ ReasoningEffortConfig::Low, \
       ReasoningEffortConfig::Medium, ReasoningEffortConfig::High, \
       ReasoningEffortConfig::XHigh, ];";
      Check "assert_eq!( next_reasoning_effort( &choices, \
       Some(ReasoningEffortConfig::Medium), ReasoningS ... \
       tion::Raise, ), Some(ReasoningEffortConfig::High) );" ]

(* src/chatwidget/reasoning_shortcuts.rs:219 *)
let next_reasoning_effort_lowers_from_default_anchor () =
  scenario
    [ Setup "let choices = vec![ ReasoningEffortConfig::Low, \
       ReasoningEffortConfig::Medium, ReasoningEffortConfig::High, ];";
      Check "assert_eq!( next_reasoning_effort( &choices, \
       Some(ReasoningEffortConfig::Medium), ReasoningS ... \
       ction::Lower, ), Some(ReasoningEffortConfig::Low) );" ]

(* src/chatwidget/reasoning_shortcuts.rs:237 *)
let next_reasoning_effort_does_not_infer_position_for_unsupported_current () =
  scenario
    [ Setup "let choices = vec![ReasoningEffortConfig::Low, \
       ReasoningEffortConfig::High];";
      Check "assert_eq!( ( next_reasoning_effort( &choices, \
       Some(ReasoningEffortConfig::Medium), Reasonin ... \
       oningShortcutDirection::Lower, ), ), (None, None) );" ]

(* src/chatwidget/reasoning_shortcuts.rs:258 *)
let next_reasoning_effort_uses_advertised_order_for_custom_levels () =
  scenario
    [ Setup "let custom_effort = \
       ReasoningEffortConfig::Custom(\"future\".to_string());";
      Setup "let choices = vec![ ReasoningEffortConfig::High, \
       ReasoningEffortConfig::Low, custom_effort.clone(), ];";
      Check "assert_eq!( ( next_reasoning_effort( &choices, \
       Some(ReasoningEffortConfig::High), ReasoningS ... \
       Config::Low), Some(ReasoningEffortConfig::Low), ) );" ]

(* src/chatwidget/reasoning_shortcuts.rs:287 *)
let next_reasoning_effort_clamps_at_bounds () =
  scenario
    [ Setup "let choices = vec![ ReasoningEffortConfig::Low, \
       ReasoningEffortConfig::Medium, ReasoningEffortConfig::High, ];";
      Check "assert_eq!( next_reasoning_effort( &choices, \
       Some(ReasoningEffortConfig::Low), \
       ReasoningShortcutDirection::Lower, ), None );";
      Check "assert_eq!( next_reasoning_effort( &choices, \
       Some(ReasoningEffortConfig::High), \
       ReasoningShortcutDirection::Raise, ), None );" ]

(* src/chatwidget/reasoning_shortcuts.rs:313 *)
let next_reasoning_effort_single_option_is_noop () =
  scenario
    [ Setup "let choices = vec![ReasoningEffortConfig::High];";
      Check "assert_eq!( next_reasoning_effort( &choices, \
       Some(ReasoningEffortConfig::High), \
       ReasoningShortcutDirection::Raise, ), None );";
      Check "assert_eq!( next_reasoning_effort( &choices, \
       Some(ReasoningEffortConfig::High), \
       ReasoningShortcutDirection::Lower, ), None );" ]

(* ---- src/chatwidget/skills.rs ---- *)

(* src/chatwidget/skills.rs:454 *)
let question_quotes_are_inert_but_answers_can_still_mention_skills () =
  scenario
    [ Setup "let text = \"> Re: Use $prompt?\\n\\nNo, use $other\\n\\n> Re: \
       Use [$hidden](app://app)?\\n\\n$yes\";";
      Setup "let mentions = collect_tool_mentions(text, &HashMap::new());";
      Check "assert_eq!( mentions.names, \
       HashSet::from([\"other\".to_string(), \"yes\".to_string()]) );";
      Check "assert!(mentions.linked_paths.is_empty());" ]

(* src/chatwidget/skills.rs:466 *)
let question_mentions_cannot_cross_answers_or_come_from_a_title () =
  scenario
    [ Setup "let text = r#\"<send_user_message_question_reply> \
       [{\"questionItemId\":\"$id\",\"question\":\"Use \
       $prompt?\",\"answer\":\"[$ref]\"}, \
       {\"questionItemId\":\"b\",\"ques...";
      Setup "let mentions = collect_tool_mentions(text, &HashMap::new());";
      Check "assert_eq!(mentions.names, \
       HashSet::from([\"ref\".to_string()]));";
      Check "assert_eq!( mentions.linked_paths, \
       HashMap::from([(\"ok\".to_string(), \
       \"app://chosen\".to_string())]) );" ]

(* src/chatwidget/skills.rs:480 *)
let find_app_mentions_requires_accessible_enabled_apps_for_slugs () =
  scenario
    [ Setup "let apps = vec![ app(\"google_drive\", \"Google Drive\"), \
       AppInfo { is_accessible: false, ..app(\"arabica_uae\", \"% \
       Arabica UAE\") }, AppInfo { is_enabled...";
      Setup "let mentions = collect_tool_mentions(\"$google-drive \
       $arabica-uae $linear\", &HashMap::new());";
      Check "assert_eq!( find_app_mentions(&mentions, &apps, \
       &HashSet::new()), vec![apps[0].clone()] );" ]

(* src/chatwidget/skills.rs:501 *)
let find_app_mentions_requires_accessible_enabled_apps_for_bound_paths () =
  scenario
    [ Setup "let apps = vec![ app(\"google_drive\", \"Google Drive\"), \
       AppInfo { is_accessible: false, ..app(\"arabica_uae\", \"% \
       Arabica UAE\") }, AppInfo { is_enabled...";
      Setup "let mention_paths = HashMap::from([ \
       (\"google-drive\".to_string(), \
       \"app://google_drive\".to_string()), \
       (\"arabica-uae\".to_string(), \"app://arabica_uae\"...";
      Setup "let mentions = collect_tool_mentions(\"$google-drive \
       $arabica-uae $linear\", &mention_paths);";
      Check "assert_eq!( find_app_mentions(&mentions, &apps, \
       &HashSet::new()), vec![apps[0].clone()] );" ]

(* ---- src/chatwidget/slash_command_args_tests.rs ---- *)

(* src/chatwidget/slash_command_args_tests.rs:5 *)
let parses_positional_values_switches_and_quoted_arguments () =
  scenario
    [ Setup "let parsed = parse( \"'team review' item --reviewer user \
       --speed=fast --clear --no-colors -- --literal\", \
       &[\"--reviewer\", \"--speed\"], &[\"--clear\"], &...";
      Check "assert_eq!( parsed, ParsedCommandArgs { positionals: \
       vec![\"team review\".into(), \"item\".into( ... (), value: \
       NamedArgumentValue::Value(\"user\".into())," ]

(* src/chatwidget/slash_command_args_tests.rs:44 *)
let rejects_invalid_named_arguments () =
  scenario
    [ Act "for (args, expected) in [ ( \"--reviewer\", \"Command setting \
       `--reviewer` requires a value.\", ), ( \"--clear=yes\", \
       \"Command setting `--clear` does not...";
      Check "assert_eq!( parse(args, &[\"--reviewer\"], &[\"--clear\"], \
       &[\"colors\"]), Err(expected.to_string()) );" ]

(* ---- src/chatwidget/status_state.rs ---- *)

(* src/chatwidget/status_state.rs:168 *)
let guardian_status_aggregates_parallel_reviews () =
  scenario
    [ Setup "let mut state = PendingGuardianReviewStatus::default();";
      Act "state.start_or_update(\"a\".to_string(), \
       \"first\".to_string());";
      Act "state.start_or_update(\"b\".to_string(), \
       \"second\".to_string());";
      Check "assert_eq!( state.status_indicator_state(), \
       Some(StatusIndicatorState { header: \"Reviewing 2 ... \
       first\\n• second\".to_string()), details_max_lines: 4," ]

(* src/chatwidget/status_state.rs:184 *)
let retry_status_header_is_taken_once () =
  scenario
    [ Setup "let mut state = StatusState::default();";
      Act "state.current_status.header = \"Thinking\".to_string();";
      Act "state.remember_retry_status_header();";
      Check "assert_eq!( state.take_retry_status_header(), \
       Some(\"Thinking\".to_string()) );";
      Check "assert_eq!(state.take_retry_status_header(), None);" ]

(* ---- src/chatwidget/statusline_contract_tests.rs ---- *)

(* src/chatwidget/statusline_contract_tests.rs:17 *)
let ui_extensions_reference_in_statusline_skill () =
  scenario
    [ Setup "let output = tempfile::tempdir()?;";
      Act "if let Some(destination) = \
       std::env::var_os(\"UPDATE_UI_EXTENSIONS_REFERENCES\") { ... }";
      Act "std::fs::write( \
       Path::new(&destination).join(\"statusline.d.ts\"), \
       generate_reference(output.path())?, )?;";
      Act "return Ok(());";
      Setup "let home = \
       AbsolutePathBuf::try_from(output.path().to_path_buf())?;";
      Setup "let references = \
       codex_skills::system_cache_root_dir(&home).join(\"create-sta \
       tusline/references\");";
      Setup "let reference = \
       std::fs::read_to_string(references.join(\"statusline.d.ts\") \
       .as_path())?;";
      Check "assert_eq!( reference.replace(\"\\r\\n\", \"\\n\"), \
       generate_reference(output.path())?, \"run `just \
       write-ui-extensions-versioning`\", );";
      Act "// Providers use the version in each snapshot to look up \
       features in this manifest. let manifest = \
       std::fs::read_to_string(references.join(\"ui-exte...";
      Check "assert_eq!(manifest[\"version\"], UI_EXTENSIONS_VERSION);";
      Act "Ok(())" ]

(* src/chatwidget/statusline_contract_tests.rs:45 *)
let generate_reference () =
  scenario
    [ Act "StatuslineState::export_all_to(output)?;";
      Setup "let mut generated = \
       std::fs::read_to_string(output.join(\"statusline.d.ts\"))?;";
      Act "generated.push('\\n');";
      Act "// Item IDs use the same display serialization as the native \
       field editor. let items = StatusLineItem::iter() .map(|item| \
       serde_json::to_string(&it...";
      Act "writeln!( generated, \"export type StatuslineItemId = {};\", \
       items.join(\" | \") )?;";
      Act "writeln!(generated, \"export {}\", RateLimitWindow::decl())?;";
      Act "// Keep the bundled reference self-contained for providers \
       that copy this file. generated.push('\\n');";
      Act "generated.push_str(&crate::ui_tree::typescript::reference(ou \
       tput)?);";
      Setup "let mut generated = generated .lines() .map(str::trim_end) \
       .collect::<Vec<_>>() .join(\"\\n\");";
      Act "generated.push('\\n');";
      Act "Ok(generated)" ]

(* ---- src/chatwidget/statusline_reader_tests.rs ---- *)

(* src/chatwidget/statusline_reader_tests.rs:29 *)
let statusline_resource_requires_one_matching_json_text_item () =
  scenario
    [ Setup "let uri = \"ui://provider/footer\";";
      Setup "let content = |value| \
       serde_json::from_value::<McpResourceContent>(value).unwrap() \
       ;";
      Setup "let text = |mime: &str, body: &str| \
       content(json!({\"uri\":uri, \"mimeType\":mime, \"text\":body" ]

(* src/chatwidget/statusline_reader_tests.rs:57 *)
let read_events () =
  scenario
    [ Act "std::iter::from_fn(|| rx.try_recv().ok()) .filter_map(|event| \
       match event { AppEvent::StatuslineRead(read) => Some(read), _ \
       => None," ]

(* src/chatwidget/statusline_reader_tests.rs:78 *)
let custom_statusline_requests_headline_and_billing_with_no_native_items () =
  scenario
    [ Setup "let (mut chat, _, mut rx, _) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread = ThreadId::new();";
      Act "chat.thread_id = Some(thread);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = \
       Some(codex_protocol::account::PlanType::Business);";
      Act "chat.local_settings.tui.status_line = Some(Vec::new());";
      Act "chat.local_settings.tui.terminal_title = Some(Vec::new());";
      Act "chat.local_settings.tui.status_line_provider = \
       Some(Box::new(StatusLineSelection::Mcp(StatusLineProviderId { \
       server: \"fixture\".into(), tool: \"line\"..." ]

(* src/chatwidget/statusline_reader_tests.rs:104 *)
let statusline_reader_waits_for_the_displayed_thread_and_keeps_its_result () =
  scenario
    [ Setup "let (mut chat, _, mut rx, _) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let server = \
       crate::start_embedded_app_server_for_picker(&chat.config) \
       .await .unwrap();";
      Setup "let selected = \
       Box::new(StatusLineSelection::Mcp(StatusLineProviderId { \
       server: \"fixture\".into(), tool: \"line\".into()," ]

(* src/chatwidget/statusline_reader_tests.rs:227 *)
type reader = {
  collector : string;
  metrics : string;
  chat : string;
  owner : string;
  events : string;
  requests : string;
}

let make_reader ~collector ~metrics ~chat ~owner ~events ~requests =
  { collector; metrics; chat; owner; events; requests }

(* src/chatwidget/statusline_reader_tests.rs:295 *)
let resolve_on () =
  scenario
    [ Setup "let (ClientRequest::ConfigRead { .." ]

(* src/chatwidget/statusline_reader_tests.rs:333 *)
let assert_idle () =
  scenario
    [ Check "assert!( read_events(&mut self.events).is_empty(), \
       \"unexpected reader event\" );";
      Check "assert!( self.requests.try_recv().is_err(), \"unexpected \
       app-server request\" );" ]

(* src/chatwidget/statusline_reader_tests.rs:345 *)
let respond () =
  scenario
    [ Act "reply .send(Ok(Ok( \
       json!({\"contents\":[{\"uri\":URI,\"mimeType\":\"application \
       /json\",\"text\":text" ]

(* src/chatwidget/statusline_reader_tests.rs:360 *)
let statusline_debounces_changed_input_and_refreshes_unchanged_input () =
  scenario
    [ Setup "let mut reader = Reader::new().await;";
      Act "reader.resolve().await;";
      Setup "let first = reader.read(URI).await;";
      Act "reader.chat.set_model(\"intermediate-model\");";
      Act "reader.chat.recheck_statusline_input(&reader.owner).await;";
      Act "advance(/*millis*/ 299).await;";
      Act "reader.chat.recheck_statusline_input(&reader.owner).await;";
      Act "respond(first, r#\"\"ready\"\"#);";
      Act "reader.dispatch().await;";
      Check "assert_eq!(footer(&reader.chat).as_deref(), Some(\"ready\"));";
      Setup "let (ClientRequest::McpResourceRead { params, .." ]

(* src/chatwidget/statusline_reader_tests.rs:403 *)
let statusline_invalid_content_stops_immediately () =
  scenario
    [ Setup "let mut reader = Reader::new().await;";
      Act "reader.resolve().await;";
      Act "respond(reader.read(URI).await, r#\"\"last good\"\"#);";
      Act "reader.dispatch().await;";
      Act "advance(/*millis*/ 1_000).await;";
      Check "assert_eq!(footer(&reader.chat).as_deref(), Some(\"last \
       good\"));";
      Act "reader.dispatch().await;";
      Check "assert_eq!(failed.elapsed(), Duration::ZERO);";
      Snapshot "insta::assert_snapshot!(footer(&reader.chat).unwrap(), \
       @\"Status line failed · /statusline\");";
      Check "assert!(!reader.chat.provider_needs_snapshot());";
      Check "assert_eq!( reader.collector.snapshot(), [\"provider_failed \
       kind=error 1\", \"provider_started 1\"] );" ]

(* src/chatwidget/statusline_reader_tests.rs:428 *)
let statusline_transport_error_stops_immediately () =
  scenario
    [ Setup "let mut reader = Reader::new().await;";
      Act "reader.resolve().await;";
      Setup "let resolved = Instant::now();";
      Setup "let reply = reader.read(URI).await;";
      Check "assert_eq!(resolved.elapsed(), Duration::ZERO);";
      Act "reply .send(Err(std::io::Error::other( \"PRIVATE provider \
       error and account data\", ))) .unwrap();";
      Act "reader.dispatch().await;";
      Check "assert_eq!(failed.elapsed(), Duration::ZERO);";
      Check "assert_eq!( footer(&reader.chat).as_deref(), Some(\"Status \
       line failed · /statusline\") );";
      Act "advance(/*millis*/ 60_000).await;";
      Act "reader.assert_idle();" ]

(* src/chatwidget/statusline_reader_tests.rs:451 *)
let statusline_retries_server_errors_with_the_latest_input () =
  scenario
    [ Setup "let mut reader = Reader::new().await;";
      Act "reader.resolve().await;";
      Setup "let reply = reader.read(URI).await;";
      Act "reply .send(Ok(Err(JSONRPCErrorError { code: -32603, message: \
       \"provider failed\".into(), data: None," ]

(* src/chatwidget/statusline_reader_tests.rs:483 *)
let statusline_returning_to_a_thread_fetches_fresh_state_and_discards_its_old_reply () =
  scenario
    [ Setup "let mut reader = Reader::new().await;";
      Setup "let original = reader.chat.thread_id.unwrap();";
      Act "reader.resolve().await;";
      Setup "let old = reader.read(URI).await;";
      Act "reader.chat.thread_id = Some(ThreadId::new());";
      Act "reader.chat.refresh_status_line();";
      Act "reader.dispatch().await;";
      Setup "let returned = Instant::now();";
      Check "assert_eq!(returned.elapsed(), Duration::ZERO);";
      Check "assert_eq!(footer(&reader.chat).as_deref(), Some(\"fresh \
       footer\"));";
      Setup "let late = \
       json!({\"contents\":[{\"uri\":URI,\"mimeType\":\"application \
       /json\",\"text\":\"\\\"old footer\\\"\"" ]

(* src/chatwidget/statusline_reader_tests.rs:519 *)
let statusline_deadline_wins_when_a_late_reply_is_already_queued () =
  scenario
    [ Setup "let mut reader = Reader::new().await;";
      Act "reader.resolve().await;";
      Setup "let reply = reader.read(URI).await;";
      Act "// Queue the reply beyond the deadline before letting the \
       reader poll either future. let mut late = \
       std::pin::pin!(tokio::time::advance(Duration::f...";
      Check "assert!(futures::poll!(&mut late).is_pending());";
      Act "late.await;";
      Act "reader.assert_idle();";
      Act "advance(/*millis*/ 1000).await;";
      Act "respond(reader.read(URI).await, r#\"\"retried\"\"#);";
      Act "reader.dispatch().await;";
      Check "assert_eq!(footer(&reader.chat).as_deref(), \
       Some(\"retried\"));" ]

(* src/chatwidget/statusline_reader_tests.rs:536 *)
let statusline_hung_read_is_not_retried_while_outstanding () =
  scenario
    [ Setup "let mut reader = Reader::new().await;";
      Act "reader.resolve().await;";
      Setup "let held = reader.read(URI).await;";
      Setup "let started = Instant::now();";
      Act "advance(/*millis*/ 5000).await;";
      Check "assert!(!held.is_closed());";
      Check "assert!(!held.is_closed());";
      Act "advance(/*millis*/ 1).await;";
      Check "assert!(held.is_closed());";
      Check "assert_eq!( footer(&reader.chat).as_deref(), Some(\"Status \
       line timed out · /statusline\") );";
      Act "reader.assert_idle();" ]

(* src/chatwidget/statusline_reader_tests.rs:560 *)
let statusline_timeouts_retry_after_late_replies_during_backoff () =
  scenario
    [ Setup "let mut reader = Reader::new().await;";
      Act "reader.resolve().await;";
      Setup "let mut held = reader.read(URI).await;";
      Setup "let first = Instant::now();";
      Act "for delay in [1000, 2000] { ... }";
      Check "assert!(!held.is_closed());";
      Setup "let started = Instant::now();";
      Act "held = reader.read(URI).await;";
      Check "assert_eq!(started.elapsed(), Duration::ZERO);";
      Check "assert_eq!( footer(&reader.chat).as_deref(), Some(\"Status \
       line timed out · /statusline\") );";
      Check "assert_eq!( reader.collector.snapshot(), [\"provider_failed \
       kind=timeout 1\", \"provider_started 1\"] );" ]

(* src/chatwidget/statusline_reader_tests.rs:599 *)
let statusline_startup_timeout_stops_before_the_first_read () =
  scenario
    [ Setup "let mut reader = Reader::new().await;";
      Setup "let (ClientRequest::ConfigRead { .." ]

(* src/chatwidget/statusline_reader_tests.rs:625 *)
let statusline_hung_retry_reports_the_remaining_startup_deadline () =
  scenario
    [ Setup "let mut reader = Reader::new().await;";
      Setup "let started = Instant::now();";
      Setup "let (_, first) = reader.request().await;";
      Act "first .send(Err(std::io::Error::other(\"private config \
       error\"))) .unwrap();";
      Act "advance(/*millis*/ 2_000).await;";
      Act "reader .chat .statusline_read .as_ref() .unwrap() \
       .server_ready(\"fixture\");";
      Setup "let (ClientRequest::ConfigRead { .." ]

(* src/chatwidget/statusline_reader_tests.rs:652 *)
let statusline_uses_builtin_in_cloud_and_resumes_the_saved_provider_on_return () =
  scenario
    [ Setup "let mut reader = Reader::new().await;";
      Act "reader.resolve().await;";
      Setup "let pending = reader.read(URI).await;";
      Setup "let local_thread = reader.chat.thread_id;";
      Setup "let cloud_thread = ThreadId::new();";
      Check "assert!(pending.is_closed());";
      Act "reader.assert_idle();";
      Check "assert_eq!(footer(&reader.chat), \
       Some(cloud_thread.to_string()));";
      Act "reader.chat.thread_params_mode = ThreadParamsMode::Embedded;";
      Act "reader.chat.thread_id = local_thread;";
      Check "assert_eq!(footer(&reader.chat).as_deref(), Some(\"Local \
       provider\"));" ]

(* src/chatwidget/statusline_reader_tests.rs:679 *)
let statusline_changing_provider_or_reconnecting_discards_the_previous_read () =
  scenario
    [ Setup "enum Change { Provider, Connection, } let mut reader = \
       Reader::new().await;";
      Act "reader.resolve().await;";
      Setup "let mut held = reader.read(URI).await;";
      Act "for change in [Change::Provider, Change::Connection] { ... }" ]

(* src/chatwidget/statusline_reader_tests.rs:737 *)
let statusline_explicit_reselection_restarts_a_failed_reader () =
  scenario
    [ Setup "let mut reader = Reader::new().await;";
      Act "reader.resolve().await;";
      Act "respond(reader.read(URI).await, \"{\");";
      Act "reader.dispatch().await;";
      Act "reader.chat.refresh_status_line();";
      Check "assert_eq!( footer(&reader.chat).as_deref(), Some(\"Status \
       line failed · /statusline\") );";
      Act "reader.chat.thread_id = thread;";
      Act "reader.chat.refresh_status_line();";
      Act "reader.dispatch().await;";
      Check "assert_eq!(footer(&reader.chat).as_deref(), \
       Some(\"restored\"));";
      Check "assert_eq!( reader.collector.snapshot(), [\"provider_failed \
       kind=error 1\", \"provider_started 2\"] );" ]

(* ---- src/chatwidget/statusline_state.rs ---- *)

(* src/chatwidget/statusline_state.rs:396 *)
let contract_tests_module =
  "#[path = \"statusline_contract_tests.rs\"] mod contract_tests;"

let all_scenarios =
  [ image_job_typing_submission_timeout_and_stale_completion ();
    active_goal_usage_prefers_token_budget ();
    active_goal_usage_reports_time_without_budget ();
    stopped_goal_budget_usage_reports_budgeted_tokens ();
    stopped_goal_budget_usage_omits_unbudgeted_usage ();
    completed_goal_usage_reports_tokens_when_budgeted ();
    completed_goal_usage_reports_time_without_token_budget ();
    active_goal_status_includes_current_turn_elapsed_time ();
    active_goal_status_does_not_count_idle_time_before_turn_start ();
    active_goal_state ();
    preview_keeps_queue_categories_separate ();
    clear_resets_all_input_queues ();
    exec_approval ();
    command_execution ();
    remove_resolved_prompt_removes_matching_user_input_only ();
    remove_resolved_prompt_matches_exec_approval_id ();
    remove_resolved_prompt_keeps_lifecycle_events ();
    pet_load_without_runtime_sends_completion_event ();
    configured_pet_loads_are_scoped_across_widget_replacements ();
    shared_pet_load_uses_cached_builtin_assets ();
    stale_pet_preview_completion_keeps_current_preview ();
    stale_pet_selection_completion_keeps_current_loading_popup ();
    reloading_pet_policy_hides_the_pet_and_discards_pending_selection ();
    show_external_writer_thread ();
    next_reasoning_effort_raises_from_default_anchor ();
    next_reasoning_effort_lowers_from_default_anchor ();
    next_reasoning_effort_does_not_infer_position_for_unsupported_current ();
    next_reasoning_effort_uses_advertised_order_for_custom_levels ();
    next_reasoning_effort_clamps_at_bounds ();
    next_reasoning_effort_single_option_is_noop ();
    question_quotes_are_inert_but_answers_can_still_mention_skills ();
    question_mentions_cannot_cross_answers_or_come_from_a_title ();
    find_app_mentions_requires_accessible_enabled_apps_for_slugs ();
    find_app_mentions_requires_accessible_enabled_apps_for_bound_paths ();
    parses_positional_values_switches_and_quoted_arguments ();
    rejects_invalid_named_arguments ();
    guardian_status_aggregates_parallel_reviews ();
    retry_status_header_is_taken_once ();
    ui_extensions_reference_in_statusline_skill ();
    generate_reference ();
    statusline_resource_requires_one_matching_json_text_item ();
    read_events ();
    custom_statusline_requests_headline_and_billing_with_no_native_items ();
    statusline_reader_waits_for_the_displayed_thread_and_keeps_its_result ();
    resolve_on ();
    assert_idle ();
    respond ();
    statusline_debounces_changed_input_and_refreshes_unchanged_input ();
    statusline_invalid_content_stops_immediately ();
    statusline_transport_error_stops_immediately ();
    statusline_retries_server_errors_with_the_latest_input ();
    statusline_returning_to_a_thread_fetches_fresh_state_and_discards_its_old_reply ();
    statusline_deadline_wins_when_a_late_reply_is_already_queued ();
    statusline_hung_read_is_not_retried_while_outstanding ();
    statusline_timeouts_retry_after_late_replies_during_backoff ();
    statusline_startup_timeout_stops_before_the_first_read ();
    statusline_hung_retry_reports_the_remaining_startup_deadline ();
    statusline_uses_builtin_in_cloud_and_resumes_the_saved_provider_on_return ();
    statusline_changing_provider_or_reconnecting_discards_the_previous_read ();
    statusline_explicit_reselection_restarts_a_failed_reader () ]
