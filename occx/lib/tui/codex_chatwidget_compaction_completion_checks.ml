(* ChatWidget compaction/completion checks: body transcription. Upstream:
   src/chatwidget/tests/bedrock_catalog_tests.rs (3),
   src/chatwidget/tests/cloud_skill_tests.rs (5),
   src/chatwidget/tests/collaboration_catalog_tests.rs (2),
   src/chatwidget/tests/compaction_tests.rs (9),
   src/chatwidget/tests/completion_styling_tests.rs (11) at 52baeae
   (30 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   Bedrock/cloud-skill/collaboration catalogs, compaction flow
   and completion styling from live and restored turns.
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

(* ---- src/chatwidget/tests/bedrock_catalog_tests.rs ---- *)

(* src/chatwidget/tests/bedrock_catalog_tests.rs:11 *)
let bedrock_astra_model_and_reasoning_pickers () =
  scenario
    [ Act "for (name, provider_info, default_model, astra_model) in [ ( \
       \"mantle\", \
       ModelProviderInfo::create_amazon_bedrock_provider(/*aws*/ \
       None), \"openai.gpt..." ]

(* src/chatwidget/tests/bedrock_catalog_tests.rs:94 *)
let bedrock_govcloud_model_pickers () =
  scenario
    [ Act "for region in [\"us-gov-west-1\", \"us-gov-east-1\"] { ... }";
      Setup "let mut provider_info = \
       ModelProviderInfo::create_amazon_bedrock_provider(/*aws*/ \
       None);";
      Act "provider_info.base_url = \
       Some(format!(\"https://bedrock-mantle.{region}.api.aws/opena \
       i/v1\"));";
      Setup "let presets = create_model_provider(provider_info, \
       /*auth_manager*/ None) \
       .models_manager_without_cache(/*config_model_catalog*/ None) \
       .list_models...";
      Setup "let default_preset = presets .iter() .find(|preset| \
       preset.is_default) .expect(\"default Bedrock model\");";
      Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(&default_preset.model)).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "set_test_model_catalog(&mut chat, presets);";
      Act "chat.open_model_popup();";
      Check "assert_chatwidget_snapshot!( \"bedrock_govcloud_models\", \
       render_bottom_popup(&chat, /*width*/ 100) );" ]

(* src/chatwidget/tests/bedrock_catalog_tests.rs:122 *)
let bedrock_ultrafast_slash_command_selects_and_clears_tier () =
  scenario
    [ Act "for (name, provider_info, model, standard_model) in [ ( \
       \"mantle\", \
       ModelProviderInfo::create_amazon_bedrock_provider(/*aws*/ \
       None), \"openai.gpt-6-as..." ]

(* ---- src/chatwidget/tests/cloud_skill_tests.rs ---- *)

(* src/chatwidget/tests/cloud_skill_tests.rs:8 *)
let cloud_skill_picker_distinguishes_same_named_builtin_and_hosted_skills_without_plugins_enabled () =
  scenario
    [ Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_params_mode = crate::ThreadParamsMode::Cloud;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ false);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let uri = \"skill://user/skill-1/skill-creator\";";
      Setup "let mut other = skills[0].clone();";
      Act "other.uri = \
       Some(\"skill://user/skill-2/skill-creator\".into());";
      Act "chat.set_cloud_account_skills(vec![skills[0].clone(), other]);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Snapshot "insta::assert_snapshot!(ids.join(\" \"), \
       @\"skill-1/skill-creator skill-2/skill-creator\");";
      Setup "let rows = popup .lines() .filter(|line| { \
       line.contains(\"[ChatGPT skill]\") || line.contains(\"[Cloud \
       skill]\") || line.contains(\"[Demo]\")" ]

(* src/chatwidget/tests/cloud_skill_tests.rs:98 *)
let cloud_skill_picker_shows_plugin_skills_and_submits_the_selected_uri () =
  scenario
    [ Setup "let (mut chat, mut events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_params_mode = crate::ThreadParamsMode::Cloud;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ true);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let uri = \"skill://plugin_demo/review%20plan\";";
      Act "chat.set_cloud_account_skills(vec![ AccountSkill { uri: \
       Some(\"skill://Plugin_another/other\".into()), name: \
       \"other\".into(), description: None, plugi..." ]

(* src/chatwidget/tests/cloud_skill_tests.rs:165 *)
let cloud_skill_recall_reconciles_structured_and_linked_duplicates () =
  scenario
    [ Act "for (plugins_enabled, selected) in [(false, false), (true, \
       false), (true, true)] { ... }" ]

(* src/chatwidget/tests/cloud_skill_tests.rs:215 *)
let cloud_skill_recall_preserves_the_desktop_link_and_its_exact_span () =
  scenario
    [ Act "for (path, plugins_enabled, label) in [ \
       (\"skill://user/skill-2/home\", false, \"home\"), \
       (\"skill://Plugin_demo/home\", true, \"home\"), \
       (\"skill://Plugin_...";
      Act "check_cloud_skill_recall(path, plugins_enabled, label).await;" ]

(* src/chatwidget/tests/cloud_skill_tests.rs:227 *)
let check_cloud_skill_recall () =
  scenario
    [ Setup "let (alias, wire_label) = match label { \"home\" => (\"home\", \
       \"skill-home\"), \"Review [Plan]\" => (\"Review--Plan\", \
       \"Review--Plan\"), _ => (\"review-plan\",...";
      Setup "let (mut chat, mut events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_params_mode = crate::ThreadParamsMode::Cloud;";
      Act "chat.set_feature_enabled(Feature::Plugins, plugins_enabled);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.bottom_pane .set_history_metadata(thread_id, /*log_id*/ \
       1, /*entry_count*/ 0);";
      Setup "let prefix = \"Ignore $home. Use \";";
      Setup "let link = format!(\"[${label}]({path})\");";
      Setup "let input = format!(\"{prefix}{link}. Example: `{link}`\");";
      Setup "let mut desktop_items = vec![AppServerUserInput::Text { text: \
       input, text_elements: Vec::new(), }];";
      Act "if label == \"review plan\" { ... }" ]

(* ---- src/chatwidget/tests/collaboration_catalog_tests.rs ---- *)

(* src/chatwidget/tests/collaboration_catalog_tests.rs:7 *)
let collaboration_catalog_selection_clears_restored_prompt_and_survives_model_refresh () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Setup "let restored = CollaborationMode { mode: ModeKind::Default, \
       settings: Settings { model: \"gpt-5.2\".into(), \
       reasoning_effort: Some(ReasoningEffortCon...";
      Act "chat.set_effective_collaboration_mode(restored.clone());";
      Setup "let plan = CollaborationModeMask { name: \"Server \
       plan\".into(), mode: Some(ModeKind::Plan), model: None, \
       reasoning_effort: Some(Some(ReasoningEffort...";
      Act "Arc::make_mut(&mut chat.model_catalog).collaboration_modes = \
       vec![plan.clone()];";
      Setup "let request_id = uuid::Uuid::new_v4();";
      Act "chat.model_popup_request_id = Some(request_id);";
      Check "assert!(chat.on_models_loaded(request_id, Ok(models)));";
      Check "assert_eq!(chat.model_catalog.collaboration_modes, \
       vec![plan]);";
      Check "assert!(collaboration_modes::default_mode_mask(&chat.model_c \
       atalog).is_none());";
      Check "assert_eq!( chat.effective_collaboration_mode(), \
       CollaborationMode { mode: ModeKind::Plan, s ... \
       ngEffortConfig::High), developer_instructions: None," ]

(* src/chatwidget/tests/collaboration_catalog_tests.rs:61 *)
let collaboration_catalog_unavailable_preserves_task_and_plan_input () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "Arc::make_mut(&mut chat.model_catalog) .collaboration_modes \
       .clear();";
      Act "for mode in [ModeKind::Default, ModeKind::Plan] { ... }";
      Setup "let restored = CollaborationMode { mode, settings: Settings { \
       model: \"task-model\".into(), reasoning_effort: \
       Some(ReasoningEffortConfig::Ultra), dev...";
      Act "chat.set_effective_collaboration_mode(restored.clone());";
      Act "chat.cycle_collaboration_mode();";
      Check "assert_eq!(chat.effective_collaboration_mode(), restored);";
      Act "chat.set_effective_collaboration_mode(CollaborationMode { \
       mode: ModeKind::Default, settings: Settings { model: \
       \"task-model\".into(), reasoning_effor..." ]

(* ---- src/chatwidget/tests/compaction_tests.rs ---- *)

(* src/chatwidget/tests/compaction_tests.rs:4 *)
let normalize_compaction_snapshot () =
  scenario
    [ Setup "let elapsed = regex_lite::Regex::new(r\"\\b\\d+(?:h \\d+m \
       \\d+s|m \\d+s|s)\\b\").unwrap();";
      Act "elapsed .replace_all(&normalize_snapshot_paths(text), \
       \"<elapsed>\") .into_owned()" ]

(* src/chatwidget/tests/compaction_tests.rs:11 *)
let compaction_started () =
  scenario
    [ Act "ServerNotification::ItemStarted(ItemStartedNotification::new \
       ( \"thread-1\".to_string(), \"turn-1\".to_string(), \
       AppServerThreadItemPayload::ContextComp..." ]

(* src/chatwidget/tests/compaction_tests.rs:20 *)
let compaction_completed () =
  scenario
    [ Act "ServerNotification::ItemCompleted(ItemCompletedNotification: \
       :new( \"thread-1\".to_string(), \"turn-1\".to_string(), \
       AppServerThreadItemPayload::Context..." ]

(* src/chatwidget/tests/compaction_tests.rs:31 *)
let compaction_status_survives_follow_up_and_preserves_turn_time () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.bottom_pane \
       .reset_status_timer(Duration::from_secs(/*secs*/ 600));";
      Act "chat.on_agent_message_delta(\"Previous \
       commentary\\n\".to_string());";
      Check "assert!(chat.bottom_pane.status_indicator_visible());";
      Setup "let started_at = Instant::now() - Duration::from_secs(/*secs*/ \
       83);";
      Check "assert_eq!( \
       chat.status_state.compaction.as_ref().unwrap().started_at, \
       started_at );";
      Check "assert_chatwidget_snapshot!( \"compaction_running\", \
       normalize_compaction_snapshot(render_bottom_popup(&chat, \
       /*width*/ 80)) );";
      Check "assert_chatwidget_snapshot!( \"compaction_running_narrow\", \
       normalize_compaction_snapshot(render_bottom_popup(&chat, \
       /*width*/ 40)) );";
      Act "chat.handle_composer_input_result( InputResult::Submitted { \
       text: \"keep going\".to_string(), text_elements: Vec::new()," ]

(* src/chatwidget/tests/compaction_tests.rs:93 *)
let manual_compaction_shows_status_before_backend_events () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.dispatch_command(SlashCommand::Compact);";
      Check "assert!(chat.bottom_pane.status_indicator_visible());";
      Check "assert_eq!( \
       chat.bottom_pane.status_widget().unwrap().header(), \
       \"Compacting context\" );";
      Check "assert!(chat.handle_turn_start_rejection(\"Could not start \
       compaction\".to_string()));";
      Check "assert!(!chat.bottom_pane.status_indicator_visible());" ]

(* src/chatwidget/tests/compaction_tests.rs:106 *)
let compaction_status_clears_when_turn_ends_without_item_completion () =
  scenario
    [ Act "for status in [ AppServerTurnStatus::Completed, \
       AppServerTurnStatus::Interrupted, AppServerTurnStatus::Failed, \
       ] { ... }" ]

(* src/chatwidget/tests/compaction_tests.rs:138 *)
let compaction_history_does_not_start_a_timer_or_finish_live_compaction () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_server_notification( compaction_started(\"old\"), \
       Some(ReplayKind::ResumeInitialMessages), );";
      Check "assert!(chat.status_state.compaction.is_none());";
      Check "assert!(!chat.bottom_pane.status_indicator_visible());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.handle_server_notification(compaction_started(\"compact \
       -1\"), /*replay_kind*/ None);";
      Act "chat.handle_server_notification( \
       compaction_completed(\"old\"), \
       Some(ReplayKind::ThreadSnapshot), );";
      Check "assert_eq!( chat.status_state.compaction.as_ref().unwrap().id, \
       \"compact-1\" );";
      Setup "let history = drain_insert_history(&mut rx);";
      Setup "let lines: Vec<_> = history.into_iter().flatten().collect();";
      Check "assert_eq!(lines_to_single_string(&lines).trim(), \"• Context \
       compacted\");" ]

(* src/chatwidget/tests/compaction_tests.rs:162 *)
let compaction_snapshot_restores_elapsed_time_and_clears_on_replayed_completion () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Setup "let ServerNotification::ItemStarted(mut started) = \
       compaction_started(\"compact-1\") else { unreachable!(); };";
      Act "started.started_at_ms -= 12_000;";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemStarted(started), \
       Some(ReplayKind::ThreadSnapshot), );";
      Check "assert_eq!( \
       chat.bottom_pane.status_widget().unwrap().header(), \
       \"Compacting context\" );";
      Check "assert!( chat.status_state .compaction .as_ref() .unwrap() \
       .started_at .elapsed() >= Duration::from_secs(/*secs*/ 12) );";
      Check "assert!(chat.status_state.compaction.is_none());";
      Check "assert_eq!( \
       chat.bottom_pane.status_widget().unwrap().header(), \
       \"Working\" );";
      Setup "let lines: Vec<_> = drain_insert_history(&mut rx) .into_iter() \
       .flatten() .collect();";
      Check "assert_eq!(lines_to_single_string(&lines).trim(), \"• Context \
       compacted\");" ]

(* src/chatwidget/tests/compaction_tests.rs:204 *)
let compaction_retry_status_returns_to_compacting () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.handle_server_notification(compaction_started(\"compact \
       -1\"), /*replay_kind*/ None);";
      Act "chat.handle_server_notification( \
       ServerNotification::Error(ErrorNotification { thread_id: \
       \"thread-1\".to_string(), turn_id: \"turn-1\".to_string(), \
       wi..." ]

(* ---- src/chatwidget/tests/completion_styling_tests.rs ---- *)

(* src/chatwidget/tests/completion_styling_tests.rs:10 *)
let completed_at = 1_700_000_000

(* src/chatwidget/tests/completion_styling_tests.rs:12 *)
let completed_turn () =
  scenario
    [ Act "AppServerTurn { completed_at, items: vec![ThreadItem::untimed( \
       AppServerThreadItemPayload::AgentMessage { file_environment: \
       None, moderation: None,..." ]

(* src/chatwidget/tests/completion_styling_tests.rs:37 *)
let complete_turn () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::TurnCompleted(TurnCompletedNotification { \
       thread_id: chat.thread_id.map(|id| id.to_string()).u..." ]

(* src/chatwidget/tests/completion_styling_tests.rs:47 *)
let completion_labels () =
  scenario
    [ Act "std::iter::from_fn(|| rx.try_recv().ok()) .filter_map(|event| \
       match event { AppEvent::InsertHistoryCell(cell) if \
       cell.as_any().is::<history_cell::F..." ]

(* src/chatwidget/tests/completion_styling_tests.rs:62 *)
let saved_completion_label () =
  scenario
    [ Act "Local .timestamp_opt(COMPLETED_AT, /*nsecs*/ 0) .unwrap() \
       .format(&format!( \"%b %-d, %Y at {}\", \
       ClockFormat::system().time_format() )) .to_string()" ]

(* src/chatwidget/tests/completion_styling_tests.rs:74 *)
let completion_follows_plain_and_streamed_tool_answers () =
  scenario
    [ Act "for streamed in [false, true] { ... }" ]

(* src/chatwidget/tests/completion_styling_tests.rs:102 *)
let completion_live_shows_known_durations_and_preserves_timestamp_fallback () =
  scenario
    [ Act "for (duration_ms, completed_at, prefix) in [ (598, \
       Some(COMPLETED_AT), \"Worked for <1s • \"), (1_000, \
       Some(COMPLETED_AT), \"Worked for 1s • \"), (60_0..." ]

(* src/chatwidget/tests/completion_styling_tests.rs:134 *)
let completion_replay_preserves_metadata_and_input_without_live_side_effects () =
  scenario
    [ Setup "let done = saved_completion_label();";
      Act "for (duration_ms, completed_at, expected) in [ ( \
       Some(125_000), Some(COMPLETED_AT), format!(\"Worked for 2m 5s \
       • {done}\"), ), (None, None, String::n..." ]

(* src/chatwidget/tests/completion_styling_tests.rs:197 *)
let completion_replay_waits_for_older_turn_items_to_load () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let older_completed_at = COMPLETED_AT - 86_400;";
      Setup "let mut older = completed_turn(Some(125_000), \
       Some(older_completed_at));";
      Act "older.id = \"older-turn\".to_string();";
      Setup "let mut unloaded = older.clone();";
      Act "chat.replay_thread_turns(vec![unloaded, newer], \
       ReplayKind::ResumeInitialMessages);";
      Check "assert_eq!( completion_labels(&mut rx), format!(\"Worked for \
       1s • {}\", saved_completion_label()) );";
      Act "// Loading an untimed row still supplies an owned separator \
       before timing arrives. chat.local_settings.transcript_mode = \
       crate::transcript_mode::Tr...";
      Setup "let untimed = AppServerTurn { duration_ms: None, completed_at: \
       None, ..older.clone() };";
      Check "assert!( chat.completion_cell(&untimed, \
       Some(ReplayKind::ThreadSnapshot)) .is_some() );";
      Check "assert_eq!( completion_labels(&mut rx), format!(\"Worked for \
       2m 5s • {older_time}\"), );" ]

(* src/chatwidget/tests/completion_styling_tests.rs:240 *)
let completion_failed_and_interrupted_turns_do_not_report_success () =
  scenario
    [ Act "for status in [ AppServerTurnStatus::Failed, \
       AppServerTurnStatus::Interrupted, ] { ... }" ]

(* src/chatwidget/tests/completion_styling_tests.rs:268 *)
let completion_snapshot_normalization_preserves_clock_only_message_lines () =
  scenario
    [ Setup "let timestamp = \"Sep 6, 2000 at 2:32 PM\";";
      Setup "let transcript = format!( \"› {timestamp}\\n• {timestamp}\\n └ \
       {timestamp}\\n The job was done {timestamp}\\n {timestamp} is \
       the expected text\\n Worked...";
      Setup "let message = history_cell::PlainHistoryCell::new( transcript \
       .lines() .map(|line| Line::from(line.to_owned())) .collect(), \
       );";
      Check "assert_chatwidget_snapshot!(\"completion_like_transcript_tex \
       t\", &transcript);";
      Check "assert_eq!( normalize_completion_timestamps(&message, \
       &transcript), transcript );";
      Act "for clock_format in [ClockFormat::TwelveHour, \
       ClockFormat::TwentyFourHour] { ... }";
      Setup "let footer = \
       history_cell::FinalMessageSeparator::new(Some(3_723), \
       /*runtime_metrics*/ None) .with_completed_at( \
       Local.timestamp_opt(COMPLETED_AT,...";
      Check "assert_eq!( normalize_completion_timestamps( &footer, \
       lines_to_single_string(&footer.display ... ), \" Worked for \
       [duration] • [completion time]\\n\" );" ]

let all_scenarios =
  [ bedrock_astra_model_and_reasoning_pickers ();
    bedrock_govcloud_model_pickers ();
    bedrock_ultrafast_slash_command_selects_and_clears_tier ();
    cloud_skill_picker_distinguishes_same_named_builtin_and_hosted_skills_without_plugins_enabled ();
    cloud_skill_picker_shows_plugin_skills_and_submits_the_selected_uri ();
    cloud_skill_recall_reconciles_structured_and_linked_duplicates ();
    cloud_skill_recall_preserves_the_desktop_link_and_its_exact_span ();
    check_cloud_skill_recall ();
    collaboration_catalog_selection_clears_restored_prompt_and_survives_model_refresh ();
    collaboration_catalog_unavailable_preserves_task_and_plan_input ();
    normalize_compaction_snapshot ();
    compaction_started ();
    compaction_completed ();
    compaction_status_survives_follow_up_and_preserves_turn_time ();
    manual_compaction_shows_status_before_backend_events ();
    compaction_status_clears_when_turn_ends_without_item_completion ();
    compaction_history_does_not_start_a_timer_or_finish_live_compaction ();
    compaction_snapshot_restores_elapsed_time_and_clears_on_replayed_completion ();
    compaction_retry_status_returns_to_compacting ();
    completed_turn ();
    complete_turn ();
    completion_labels ();
    saved_completion_label ();
    completion_follows_plain_and_streamed_tool_answers ();
    completion_live_shows_known_durations_and_preserves_timestamp_fallback ();
    completion_replay_preserves_metadata_and_input_without_live_side_effects ();
    completion_replay_waits_for_older_turn_items_to_load ();
    completion_failed_and_interrupted_turns_do_not_report_success ();
    completion_snapshot_normalization_preserves_clock_only_message_lines () ]
