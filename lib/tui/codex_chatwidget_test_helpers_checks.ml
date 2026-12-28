(* ChatWidget test helpers checks: body transcription.
   Upstream: src/chatwidget/tests/helpers.rs at 52baeae
   (102 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: test config/project paths, chatwidget
   constructors, event/history draining, snapshot normalization and
   assertion helpers.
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

(* ---- src/chatwidget/tests/helpers.rs ---- *)

(* src/chatwidget/tests/helpers.rs:10 *)
let assert_pending_steers_unadmitted () =
  scenario
    [ Setup "for steer in &input.pending_steers {";
      Check "assert_eq!(steer.admitted_turn_id, None);" ]

(* src/chatwidget/tests/helpers.rs:16 *)
let test_config () =
  scenario
    [ Setup "let codex_home = tempfile::Builder::new() \
       .prefix(\"chatwidget-tests-\") .tempdir() \
       .expect(\"tempdir\");";
      Setup "let mut config = \
       Config::load_default_with_cli_overrides_for_codex_home( \
       codex_home.path().to_path_buf(), Vec::new(), ) .await \
       .expect(\"config\");";
      Act "config.model = Some(\"gpt-5.6-sol\".to_string());";
      Act "config.codex_home = codex_home.path().abs();";
      Act "config.sqlite = \
       codex_state::SqliteConfig::new_for_testing(codex_home.path().abs());";
      Act "config.log_dir = codex_home.path().join(\"log\");";
      Act "config.cwd = \
       PathBuf::from(test_path_display(\"/tmp/project\")).abs();";
      Act "config.config_layer_stack = ConfigLayerStack::default();";
      Act "config.startup_warnings.clear();";
      Act "(codex_home, config)" ]

(* src/chatwidget/tests/helpers.rs:39 *)
let test_project_path () =
  scenario
    [ Act "PathBuf::from(test_path_display(\"/tmp/project\"))" ]

(* src/chatwidget/tests/helpers.rs:43 *)
let truncated_path_variants () =
  scenario
    [ Setup "let chars: Vec<char> = path.chars().collect();";
      Act "(1..chars.len()) .map(|len| \
       chars[..len].iter().collect::<String>()) .collect()" ]

(* src/chatwidget/tests/helpers.rs:51 *)
let normalize_working_snapshot () =
  scenario
    [ Setup "let text = normalize_snapshot_paths(text) .replace(\"◦ \
       Working\", \"• Working\") .replace(\"◦ Wor…\", \"• \
       Wor…\");";
      Act "regex_lite::Regex::new(r\"Working \\((?:\\d+h )?(?:\\d+m \
       )?\\d+s\") .expect(\"valid working timer pattern\") \
       .replace_all(&text, \"Working (0s\") .into_owned()" ]

(* src/chatwidget/tests/helpers.rs:61 *)
let normalize_snapshot_paths () =
  scenario
    [ Setup "let mut text = text.into();";
      Setup "for unix_path in [\"/tmp/project\", \"/tmp/hooks.json\"] {";
      Setup "let platform_path = test_path_display(unix_path);";
      Act "if platform_path != unix_path {";
      Act "text = text.replace(&platform_path, unix_path);";
      Act "text = text.replace(\"/tmp/project\\\\\", \
       \"/tmp/project/\");";
      Setup "let platform_test_cwd = \
       test_path_display(\"/tmp/project\");";
      Act "if platform_test_cwd == \"/tmp/project\" {";
      Act "text } else {";
      Act "text" ]

(* src/chatwidget/tests/helpers.rs:93 *)
let normalize_agent_center_snapshot () =
  scenario
    [ Act "text.as_ref() .split('\\n') .map(|line| { let quoted = \
       line .strip_prefix('\"') .and_then(|line| \
       line.strip_suffix('\"'));";
      Setup "let content = quoted.unwrap_or(line);";
      Setup "let normalized = content .split('│') .map(|pane| { let mut \
       normalized = pane.to_owned(); for unix_path in \
       [\"/tmp/second-project\", \"/tmp/project\", \"/project\"] \
       { let win...";
      Act ".replace(&windows_path.replace('\\\\', \"/\"), unix_path);";
      Act "if normalized.trim() == r\"C:\\\" || normalized.trim() == \
       \"C:/\" {";
      Act "normalized = normalized.replace(normalized.trim(), \"/\");";
      Setup "let padding = pane.len().saturating_sub(normalized.len());";
      Act "normalized.push_str(&\" \".repeat(padding));";
      Act "normalized }) .collect::<Vec<_>>() .join(\"│\");";
      Act "}) .collect::<Vec<_>>() .join(\"\\n\")" ]

(* src/chatwidget/tests/helpers.rs:132 *)
let normalized_backend_snapshot () =
  scenario
    [ Setup "let platform_test_cwd = \
       test_path_display(\"/tmp/project\");";
      Setup "let rendered = format!(\"{value}\");";
      Act "if platform_test_cwd == \"/tmp/project\" {";
      Act "return rendered;";
      Act "rendered .lines() .map(|line| { if let Some(content) = \
       line .strip_prefix('\"') .and_then(|line| \
       line.strip_suffix('\"')) {";
      Setup "let width = content.chars().count();";
      Setup "let normalized = normalize_snapshot_paths(content);";
      Act "format!(\"\\\"{normalized:width$}\\\"\") } else {";
      Act "normalize_snapshot_paths(line)";
      Act "}) .collect::<Vec<_>>() .join(\"\\n\")" ]

(* src/chatwidget/tests/helpers.rs:158 *)
let invalid_value () =
  scenario
    [ Act "ConstraintError::InvalidValue {";
      Act "field_name: \"<unknown>\", candidate: candidate.into(), \
       allowed: allowed.into(), requirement_source: \
       RequirementSource::Unknown," ]

(* src/chatwidget/tests/helpers.rs:189 *)
let test_session_telemetry () =
  scenario
    [ Setup "let model_info = \
       construct_model_info_offline_for_tests(model, \
       &config.to_models_manager_config());";
      Act "SessionTelemetry::new( ThreadId::new(), model, \
       model_info.slug.as_str(), /*account_id*/ None, \
       /*account_email*/ None, /*auth_mode*/ None, \
       \"test_originator\".to_string()..." ]

(* src/chatwidget/tests/helpers.rs:206 *)
let test_model_catalog () =
  scenario
    [ Act "Arc::new( ModelCatalog::new( \
       crate::test_support::TEST_MODEL_PRESETS.clone(), \
       Some(config.model_provider_id.clone()), ) \
       .with_collaboration_modes( codex_models_manager..." ]

(* src/chatwidget/tests/helpers.rs:219 *)
let make_chatwidget_manual () =
  scenario
    [ Act "make_chatwidget_manual_with_auth( model_override, \
       /*has_chatgpt_account*/ false, /*has_codex_backend_auth*/ \
       false, FrameRequester::test_dummy(), ) .await" ]

(* src/chatwidget/tests/helpers.rs:235 *)
let make_chatwidget_manual_with_auth () =
  scenario
    [ Setup "let (tx_raw, rx) = unbounded_channel::<AppEvent>();";
      Setup "let app_event_tx = AppEventSender::new(tx_raw);";
      Setup "let (op_tx, op_rx) = unbounded_channel::<Op>();";
      Setup "let (codex_home, mut cfg) = test_config().await;";
      Setup "let resolved_model = model_override .map(str::to_owned) \
       .unwrap_or_else(|| \
       get_model_offline_for_tests(cfg.model.as_deref()));";
      Act "if let Some(model) = model_override {";
      Act "cfg.model = Some(model.to_string());";
      Setup "let session_telemetry = test_session_telemetry(&cfg, \
       resolved_model.as_str());";
      Setup "let model_catalog = test_model_catalog(&cfg);";
      Act "(widget, rx, op_rx)" ]

(* src/chatwidget/tests/helpers.rs:290 *)
let set_active_cell () =
  scenario
    [ Act "chat.transcript.active_cell = Some(cell);" ]

(* src/chatwidget/tests/helpers.rs:296 *)
let next_submit_op () =
  scenario
    [ Act "loop {";
      Act "match op_rx.try_recv() {";
      Check "Ok(op @ Op::UserTurn { .. }) => return op, Ok(_) => \
       continue, Err(TryRecvError::Empty) => panic!(\"expected a \
       submit op but queue was empty\"), \
       Err(TryRecvError::Disconn..." ]

(* src/chatwidget/tests/helpers.rs:307 *)
let next_interrupt_op () =
  scenario
    [ Act "loop {";
      Act "match op_rx.try_recv() {";
      Check "Ok(Op::Interrupt) => return, Ok(_) => continue, \
       Err(TryRecvError::Empty) => panic!(\"expected interrupt op \
       but queue was empty\"), Err(TryRecvError::Disconnected) => \
       pan..." ]

(* src/chatwidget/tests/helpers.rs:318 *)
let assert_no_submit_op () =
  scenario
    [ Setup "while let Ok(op) = op_rx.try_recv() {";
      Check "assert!( !matches!(op, Op::UserTurn { .. }), \"unexpected \
       submit op: {op:?}\"" ]

(* src/chatwidget/tests/helpers.rs:327 *)
let set_chatgpt_auth () =
  scenario
    [ Act "chat.has_chatgpt_account = true;";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.model_catalog = test_model_catalog(&chat.config);" ]

(* src/chatwidget/tests/helpers.rs:333 *)
let enable_traditional_goals () =
  scenario
    [ Setup "let model = get_available_model(chat, \"gpt-5.5\");";
      Act "set_test_model_catalog(chat, vec![model]);";
      Act "chat.sync_model_commands();";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ \
       true);" ]

(* src/chatwidget/tests/helpers.rs:340 *)
let set_test_model_catalog () =
  scenario
    [ Act "chat.model_catalog = Arc::new(ModelCatalog::new( models, \
       Some(chat.config.model_provider_id.clone()), ));" ]

(* src/chatwidget/tests/helpers.rs:347 *)
let test_model_info () =
  scenario
    [ Setup "let mut service_tiers = Vec::new();";
      Act "if supports_fast_mode {";
      Act "service_tiers.push(json!({ \"id\": \
       ServiceTier::Fast.request_value(), \"name\": \"fast\", \
       \"description\": \"Fastest inference with increased plan \
       usage\" }));";
      Act "serde_json::from_value(json!({ \"slug\": slug, \
       \"display_name\": slug, \"description\": format!(\"{slug} \
       description\"), \"default_reasoning_level\": \"medium\", \
       \"supported_reason...";
      Act "\"supported_in_api\": true, \"priority\": priority, \
       \"additional_speed_tiers\": [], \"service_tiers\": \
       service_tiers, \"default_service_tier\": null, \
       \"availability_nux\": null, \"...";
      Act "\"apply_patch_tool_type\": null, \"truncation_policy\": \
       {\"mode\": \"bytes\", \"limit\": 10_000},";
      Act "\"supports_image_detail_original\": false, \
       \"context_window\": 272_000, \
       \"experimental_supported_tools\": [], })) .expect(\"valid \
       model info\")" ]

(* src/chatwidget/tests/helpers.rs:383 *)
let set_fast_mode_test_catalog () =
  scenario
    [ Act "set_fast_mode_test_catalog_for_models(chat, \"gpt-5.4\", \
       \"gpt-5.2\");" ]

(* src/chatwidget/tests/helpers.rs:387 *)
let set_fast_mode_test_catalog_for_models () =
  scenario
    [ Setup "let models: Vec<ModelPreset> = ModelsResponse {";
      Act "models: vec![ test_model_info( fast_model, /*priority*/ 0, \
       /*supports_fast_mode*/ true, ), test_model_info( \
       standard_model, /*priority*/ 1, /*supports_fast_mode*/ \
       fals...";
      Act ".models .into_iter() .map(Into::into) .collect();";
      Act "Arc::make_mut(&mut chat.model_catalog).set_models(models);" ]

(* src/chatwidget/tests/helpers.rs:412 *)
let make_chatwidget_manual_with_sender () =
  scenario
    [ Setup "let (widget, rx, op_rx) = \
       boxed_future!(make_chatwidget_manual(/*model_override*/ \
       None)).await;";
      Setup "let app_event_tx = \
       widget.app_event_tx.new_scope(widget.app_event_tx.channel());";
      Act "(widget, app_event_tx, rx, op_rx)" ]

(* src/chatwidget/tests/helpers.rs:423 *)
let drain_insert_history () =
  scenario
    [ Act "drain_insert_history_with(rx, |cell| \
       cell.display_lines(/*width*/ 80))" ]

(* src/chatwidget/tests/helpers.rs:429 *)
let drain_insert_history_normalized () =
  scenario
    [ Act "drain_insert_history_with(rx, |cell| { \
       cell.display_lines(/*width*/ 80) .into_iter() .map(|mut \
       line| { if \
       cell.as_any().is::<history_cell::FinalMessageSeparator>() \
       { l...";
      Act "line }) .collect() })" ]

(* src/chatwidget/tests/helpers.rs:445 *)
let drain_insert_history_transcript () =
  scenario
    [ Act "drain_insert_history_with(rx, |cell| { \
       cell.transcript_lines(/*width*/ 80) .into_iter() .map(|mut \
       line| { if \
       cell.as_any().is::<history_cell::FinalMessageSeparator>()...";
      Act "line }) .collect() })" ]

(* src/chatwidget/tests/helpers.rs:462 *)
let drain_insert_history_transcript_normalized () =
  scenario
    [ Act "drain_insert_history_with(rx, |cell| { \
       cell.transcript_lines(/*width*/ 80) .into_iter() .map(|mut \
       line| { if \
       cell.as_any().is::<history_cell::FinalMessageSeparator>()...";
      Act "line }) .collect() })" ]

(* src/chatwidget/tests/helpers.rs:478 *)
let drain_insert_history_with () =
  scenario
    [ Setup "let mut out = Vec::new();";
      Setup "while let Ok(ev) = rx.try_recv() {";
      Act "if let AppEvent::InsertHistoryCell(cell) = ev {";
      Setup "let mut lines = render(cell.as_ref());";
      Act "if !cell.is_stream_continuation() && !out.is_empty() && \
       !lines.is_empty() {";
      Act "lines.insert(0, \"\".into());";
      Act "out.push(lines)";
      Act "out" ]

(* src/chatwidget/tests/helpers.rs:495 *)
let lines_to_single_string () =
  scenario
    [ Setup "let mut s = String::new();";
      Setup "for line in lines {";
      Setup "for span in &line.spans {";
      Act "s.push_str(&span.content);";
      Act "s.push('\\n');";
      Act "s" ]

(* src/chatwidget/tests/helpers.rs:510 *)
let make_token_info () =
  scenario
    [ Act "fn usage(total_tokens: i64) -> TokenUsage {";
      Act "TokenUsage {";
      Act "total_tokens, ..TokenUsage::default()";
      Act "TokenUsageInfo {";
      Act "total_token_usage: usage(total_tokens), last_token_usage: \
       usage(total_tokens), model_context_window: \
       Some(context_window)," ]

(* src/chatwidget/tests/helpers.rs:529 *)
let token_usage_breakdown () =
  scenario
    [ Act "codex_app_server_protocol::TokenUsageBreakdown {";
      Act "total_tokens: usage.total_tokens, input_tokens: \
       usage.input_tokens, cached_input_tokens: \
       usage.cached_input_tokens, cache_write_input_tokens: \
       usage.cache_write_input_t..." ]

(* src/chatwidget/tests/helpers.rs:540 *)
let handle_token_count () =
  scenario
    [ Act "match info {";
      Act "Some(info) => {";
      Act "chat.handle_server_notification( \
       ServerNotification::ThreadTokenUsageUpdated( \
       codex_app_server_protocol::ThreadTokenUsageUpdatedNotification \
       { thread_id: thread_id(cha...";
      Act "token_usage: codex_app_server_protocol::ThreadTokenUsage {";
      Act "total: token_usage_breakdown(info.total_token_usage), \
       last: token_usage_breakdown(info.last_token_usage), \
       model_context_window: info.model_context_window,";
      Act "), /*replay_kind*/ None,";
      Act "None => chat.set_token_info(/*info*/ None)," ]

(* src/chatwidget/tests/helpers.rs:566 *)
let handle_error () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::Error(ErrorNotification { error: \
       AppServerTurnError { misalignment: None, message: \
       message.into(), codex_error_inf...";
      Act "will_retry: false, thread_id: thread_id(chat), turn_id: \
       chat .turn_lifecycle .last_turn_id .clone() \
       .unwrap_or_else(|| \"turn-1\".to_string()), }), \
       /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:591 *)
let handle_stream_error () =
  scenario
    [ Act "handle_stream_error_with_replay(chat, message, \
       additional_details, /*replay_kind*/ None);" ]

(* src/chatwidget/tests/helpers.rs:599 *)
let handle_stream_error_with_replay () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::Error(ErrorNotification { error: \
       AppServerTurnError { misalignment: None, message: \
       message.into(), codex_error_inf...";
      Act "will_retry: true, thread_id: thread_id(chat), turn_id: \
       chat .turn_lifecycle .last_turn_id .clone() \
       .unwrap_or_else(|| \"turn-1\".to_string()), }), \
       replay_kind," ]

(* src/chatwidget/tests/helpers.rs:625 *)
let handle_warning () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::Warning(WarningNotification { \
       thread_id: Some(thread_id(chat)), message: message.into(), \
       }), /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:635 *)
let handle_model_verification () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::ModelVerification(ModelVerificationNotification \
       { thread_id: thread_id(chat), turn_id: chat \
       .turn_lifecycle .last_..." ]

(* src/chatwidget/tests/helpers.rs:653 *)
let start_agent_message () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::ItemStarted(ItemStartedNotification::new( \
       thread_id(chat), \"turn-1\".into(), \
       AppServerThreadItemPayload::AgentMessa...";
      Act "delivery: None, questions: None, intelligent_ui: None,";
      Act "/*started_at_ms*/ 0, )), /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:675 *)
let handle_agent_message_delta () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::AgentMessageDelta( \
       codex_app_server_protocol::AgentMessageDeltaNotification { \
       thread_id: thread_id(chat), turn_id:...";
      Act "delta: delta.into(), delta_encoded: None,";
      Act "), /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:694 *)
let handle_agent_reasoning_started () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::ItemStarted(ItemStartedNotification::new( \
       thread_id(chat), chat.turn_lifecycle .last_turn_id \
       .clone() .unwrap_or_e...";
      Act "content: Vec::new(),";
      Act "/*started_at_ms*/ 0, )), /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:713 *)
let handle_agent_reasoning_delta () =
  scenario
    [ Act "if chat.status_state.reasoning_item_id.is_none() {";
      Act "handle_agent_reasoning_started(chat, \"reasoning-1\");";
      Act "chat.handle_server_notification( \
       ServerNotification::ReasoningSummaryTextDelta(ReasoningSummaryTextDeltaNotification \
       { thread_id: thread_id(chat), turn_id: chat .turn_...";
      Act "delta: delta.into(), summary_index: 0, }), /*replay_kind*/ \
       None," ]

(* src/chatwidget/tests/helpers.rs:733 *)
let handle_agent_reasoning_final () =
  scenario
    [ Act "if chat.status_state.reasoning_item_id.is_none() {";
      Act "handle_agent_reasoning_started(chat, \"reasoning-1\");";
      Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
       thread_id(chat), chat.turn_lifecycle .last_turn_id \
       .clone() .unwrap_...";
      Act "summary: Vec::new(), content: Vec::new(),";
      Act "/*started_at_ms*/ None, /*completed_at_ms*/ 0, )), \
       /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:756 *)
let handle_entered_review_mode () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::ItemStarted(ItemStartedNotification::new( \
       thread_id(chat), chat.turn_lifecycle .last_turn_id \
       .clone() .unwrap_or_e...";
      Act "review: review.into(),";
      Act "/*started_at_ms*/ 0, )), /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:774 *)
let replay_entered_review_mode () =
  scenario
    [ Act "chat.replay_thread_item( \
       AppServerThreadItemPayload::EnteredReviewMode { id: \
       \"review-start\".to_string(), review: review.into(),";
      Act "\"turn-1\".to_string(), ReplayKind::ThreadSnapshot," ]

(* src/chatwidget/tests/helpers.rs:785 *)
let handle_exited_review_mode () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
       thread_id(chat), chat.turn_lifecycle .last_turn_id \
       .clone() .unwrap_...";
      Act "review: String::new(),";
      Act "/*started_at_ms*/ None, /*completed_at_ms*/ 0, )), \
       /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:804 *)
let handle_exec_approval_request () =
  scenario
    [ Act "chat.on_exec_approval_request(id.into(), event);" ]

(* src/chatwidget/tests/helpers.rs:812 *)
let handle_apply_patch_approval_request () =
  scenario
    [ Act "chat.on_apply_patch_approval_request(id.into(), event);" ]

(* src/chatwidget/tests/helpers.rs:820 *)
let handle_patch_apply_begin () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::ItemStarted(ItemStartedNotification::new( \
       thread_id(chat), turn_id.into(), \
       AppServerThreadItemPayload::FileChange...";
      Act "), status: AppServerPatchApplyStatus::InProgress,";
      Act "/*started_at_ms*/ 0, )), /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:843 *)
let handle_patch_apply_end () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
       thread_id(chat), turn_id.into(), \
       AppServerThreadItemPayload::FileCha...";
      Act "), status,";
      Act "/*started_at_ms*/ None, /*completed_at_ms*/ 0, )), \
       /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:868 *)
let handle_view_image_tool_call () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
       thread_id(chat), \"turn-1\".to_string(), \
       AppServerThreadItemPayload::I...";
      Act "/*started_at_ms*/ None, /*completed_at_ms*/ 0, )), \
       /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:889 *)
let handle_image_generation_end () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
       thread_id(chat), \"turn-1\".to_string(), \
       AppServerThreadItemPayload::I...";
      Act "image: GeneratedImageRef::Inline {";
      Act "result: Arc::default(),";
      Act "transparent_background: None, failure: None, \
       saved_path_uri: saved_path .as_ref() .map(|path| \
       Box::new(crate::test_support::local_image_uri(path.as_path()))), \
       saved_pa...";
      Act "generation_id: None, image_metadata: Default::default(), \
       }), /*started_at_ms*/ None, /*completed_at_ms*/ 0, )), \
       /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:926 *)
let replay_user_message_inputs () =
  scenario
    [ Act "chat.replay_thread_item( \
       AppServerThreadItemPayload::UserMessage { id: \
       item_id.to_string(), client_id: None, content,";
      Act "\"turn-1\".to_string(), replay_kind," ]

(* src/chatwidget/tests/helpers.rs:943 *)
let replay_user_message_text () =
  scenario
    [ Act "replay_user_message_inputs( chat, item_id, \
       vec![AppServerUserInput::Text { text: text.into(), \
       text_elements: Vec::new(), }], replay_kind," ]

(* src/chatwidget/tests/helpers.rs:960 *)
let replay_agent_message () =
  scenario
    [ Act "chat.replay_thread_item( \
       AppServerThreadItemPayload::AgentMessage { \
       file_environment: None, moderation: None, id: \
       item_id.to_string(), text: text.into(), phase: Some(M...";
      Act "\"turn-1\".to_string(), replay_kind," ]

(* src/chatwidget/tests/helpers.rs:983 *)
let replay_turn_started () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::TurnStarted(TurnStartedNotification { \
       thread_id: thread_id(chat), turn: app_server_turn( \
       \"turn-1\", AppServerTurnSt..." ]

(* src/chatwidget/tests/helpers.rs:998 *)
let replay_agent_message_delta () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::AgentMessageDelta( \
       codex_app_server_protocol::AgentMessageDeltaNotification { \
       thread_id: thread_id(chat), turn_id:...";
      Act "), Some(replay_kind)," ]

(* src/chatwidget/tests/helpers.rs:1018 *)
let begin_exec_with_source () =
  scenario
    [ Setup "let command = vec![\"bash\".to_string(), \
       \"-lc\".to_string(), raw_cmd.to_string()];";
      Setup "let command_actions = \
       codex_shell_command::parse_command::parse_command(&command) \
       .into_iter() .map(|parsed| \
       AppServerCommandAction::from_core_with_cwd(parsed, \
       &chat.c...";
      Setup "let item = AppServerThreadItemPayload::CommandExecution {";
      Act "model_context: None, sandbox_type: None, \
       executor_environment_id: None, id: call_id.to_string(), \
       command: \
       codex_shell_command::parse_command::shlex_join(&command), \
       cwd...";
      Act "status: AppServerCommandExecutionStatus::InProgress, \
       command_actions, aggregated_output: None, exit_code: None, \
       duration_ms: None,";
      Act "handle_exec_begin(chat, item.clone());";
      Act "item" ]

(* src/chatwidget/tests/helpers.rs:1052 *)
let begin_unified_exec_startup () =
  scenario
    [ Setup "let command = vec![\"bash\".to_string(), \
       \"-lc\".to_string(), raw_cmd.to_string()];";
      Setup "let item = AppServerThreadItemPayload::CommandExecution {";
      Act "model_context: None, sandbox_type: None, \
       executor_environment_id: None, id: call_id.to_string(), \
       command: \
       codex_shell_command::parse_command::shlex_join(&command), \
       cwd...";
      Act "source: ExecCommandSource::UnifiedExecStartup, status: \
       AppServerCommandExecutionStatus::InProgress, \
       command_actions: Vec::new(), aggregated_output: None, \
       exit_code: No...";
      Act "handle_exec_begin(chat, item.clone());";
      Act "item" ]

(* src/chatwidget/tests/helpers.rs:1080 *)
let handle_exec_begin () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::ItemStarted(ItemStartedNotification::new( \
       thread_id(chat), chat.turn_lifecycle .last_turn_id \
       .clone() .unwrap_or_e..." ]

(* src/chatwidget/tests/helpers.rs:1095 *)
let terminal_interaction () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::TerminalInteraction( \
       codex_app_server_protocol::TerminalInteractionNotification \
       { thread_id: thread_id(chat), turn...";
      Act "process_id: process_id.to_string(), stdin: \
       stdin.to_string(),";
      Act "), /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:1119 *)
let complete_assistant_message () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
       chat.thread_id.map(|id| \
       id.to_string()).unwrap_or_default(), \"turn-1...";
      Act "id: item_id.to_string(), text: text.to_string(), phase, \
       memory_citation: None, delivery: None, questions: None, \
       intelligent_ui: None,";
      Act "/*started_at_ms*/ None, /*completed_at_ms*/ 0, )), \
       /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:1147 *)
let pending_steer () =
  scenario
    [ Act "PendingSteer {";
      Act "client_id: \"test-submission\".to_string(), \
       admitted_turn_id: None, retry_on_interrupt: false, \
       needs_confirmation: false, optimistically_rendered: false, \
       user_message: U...";
      Act "compare_key: PendingSteerCompareKey {";
      Act "message: text.to_string(), image_count: 0," ]

(* src/chatwidget/tests/helpers.rs:1164 *)
let complete_user_message () =
  scenario
    [ Act "complete_user_message_for_inputs( chat, item_id, \
       vec![UserInput::Text { text: text.to_string(), \
       text_elements: Vec::new(), }]," ]

(* src/chatwidget/tests/helpers.rs:1175 *)
let complete_user_message_for_inputs () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
       chat.thread_id.map(|id| \
       id.to_string()).unwrap_or_default(), \"turn-1...";
      Act "content,";
      Act "/*started_at_ms*/ None, /*completed_at_ms*/ 0, )), \
       /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:1196 *)
let app_server_turn () =
  scenario
    [ Act "AppServerTurn {";
      Act "id: turn_id.to_string(), client_turn_id: None, \
       root_turn_id: None, items_view: \
       codex_app_server_protocol::TurnItemsView::Full, items: \
       Vec::new(), status, error, starte..." ]

(* src/chatwidget/tests/helpers.rs:1216 *)
let handle_turn_started () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::TurnStarted(TurnStartedNotification { \
       thread_id: chat.thread_id.map(|id| \
       id.to_string()).unwrap_or_default(), turn...";
      Act "), }), /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:1231 *)
let handle_turn_completed () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::TurnCompleted(TurnCompletedNotification \
       { thread_id: chat.thread_id.map(|id| \
       id.to_string()).unwrap_or_default(),...";
      Act "}), /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:1250 *)
let handle_turn_interrupted () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::TurnCompleted(TurnCompletedNotification \
       { thread_id: chat.thread_id.map(|id| \
       id.to_string()).unwrap_or_default(),...";
      Act "), }), /*replay_kind*/ None," ]

(* src/chatwidget/tests/helpers.rs:1265 *)
let handle_budget_limited_turn () =
  scenario
    [ Act "chat.turn_lifecycle.mark_budget_limited(turn_id.to_string());";
      Act "handle_turn_interrupted(chat, turn_id);" ]

(* src/chatwidget/tests/helpers.rs:1270 *)
let begin_exec () =
  scenario
    [ Act "begin_exec_with_source(chat, call_id, raw_cmd, \
       ExecCommandSource::Agent)" ]

(* src/chatwidget/tests/helpers.rs:1278 *)
let end_exec () =
  scenario
    [ Setup "let aggregated = if stderr.is_empty() {";
      Act "stdout.to_string() } else {";
      Act "format!(\"{stdout}{stderr}\")";
      Setup "let AppServerThreadItemPayload::CommandExecution {";
      Act "id, command, cwd, process_id, plugin_id, script_path, \
       source, command_actions, .. } = begin_item else {";
      Check "panic!(\"expected command execution item\");";
      Act "handle_exec_end( chat, \
       AppServerThreadItemPayload::CommandExecution { \
       model_context: None, sandbox_type: None, \
       executor_environment_id: None, id, command, cwd, \
       process...";
      Act "} else {";
      Act "AppServerCommandExecutionStatus::Failed";
      Act "command_actions, aggregated_output: \
       (!aggregated.is_empty()).then_some(aggregated), exit_code: \
       Some(exit_code), duration_ms: Some(5)," ]

(* src/chatwidget/tests/helpers.rs:1330 *)
let handle_exec_end () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
       thread_id(chat), chat.turn_lifecycle .last_turn_id \
       .clone() .unwrap_..." ]

(* src/chatwidget/tests/helpers.rs:1346 *)
let active_blob () =
  scenario
    [ Setup "let lines = chat .transcript .active_cell .as_ref() \
       .expect(\"active cell present\") .display_lines(/*width*/ \
       80);";
      Act "lines_to_single_string(&lines)" ]

(* src/chatwidget/tests/helpers.rs:1356 *)
let expire_quiet_hook_linger () =
  scenario
    [ Act "if let Some(cell) = chat.active_hook_cell.as_mut() {";
      Act "cell.expire_quiet_runs_now_for_test();";
      Act "chat.pre_draw_tick();" ]

(* src/chatwidget/tests/helpers.rs:1363 *)
let reveal_running_hooks () =
  scenario
    [ Act "if let Some(cell) = chat.active_hook_cell.as_mut() {";
      Act "cell.reveal_running_runs_now_for_test();";
      Act "chat.pre_draw_tick();" ]

(* src/chatwidget/tests/helpers.rs:1370 *)
let reveal_running_hooks_after_delayed_redraw () =
  scenario
    [ Act "if let Some(cell) = chat.active_hook_cell.as_mut() {";
      Act "cell.reveal_running_runs_after_delayed_redraw_for_test();";
      Act "chat.pre_draw_tick();" ]

(* src/chatwidget/tests/helpers.rs:1377 *)
let get_available_model () =
  scenario
    [ Setup "let models = chat .model_catalog .try_list_models() \
       .expect(\"models lock available\");";
      Check "models .iter() .find(|&preset| preset.model == model) \
       .cloned() .unwrap_or_else(|| panic!(\"{model} preset not \
       found\"))" ]

(* src/chatwidget/tests/helpers.rs:1389 *)
let render_bottom_first_row () =
  scenario
    [ Setup "let height = chat.desired_height(width);";
      Setup "let area = Rect::new(0, 0, width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "chat.render(area, &mut buf);";
      Setup "for y in 0..area.height {";
      Setup "let mut row = String::new();";
      Setup "for x in 0..area.width {";
      Setup "let s = buf[(x, y)].symbol();";
      Act "if s.is_empty() {";
      Act "String::new()" ]

(* src/chatwidget/tests/helpers.rs:1411 *)
let render_bottom_popup () =
  scenario
    [ Act "render_bottom_popup_at_size(chat, width, \
       chat.desired_height(width))" ]

(* src/chatwidget/tests/helpers.rs:1415 *)
let render_bottom_popup_at_size () =
  scenario
    [ Setup "let area = Rect::new(0, 0, width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "chat.render(area, &mut buf);";
      Setup "let mut lines: Vec<String> = (0..area.height) .map(|row| { \
       let mut line = String::new(); for col in 0..area.width { \
       let symbol = buf[(area.x + col, area.y + row)].symb...";
      Act "line.trim_end().to_string() }) .collect();";
      Setup "while lines.first().is_some_and(|line| \
       line.trim().is_empty()) {";
      Act "lines.remove(0);";
      Setup "while lines.last().is_some_and(|line| \
       line.trim().is_empty()) {";
      Act "lines.pop();";
      Act "lines.join(\"\\n\")" ]

(* src/chatwidget/tests/helpers.rs:1445 *)
let strip_osc8_for_snapshot () =
  scenario
    [ Setup "let bytes = text.as_bytes();";
      Setup "let mut stripped = String::with_capacity(text.len());";
      Setup "let mut i = 0;";
      Setup "while i < bytes.len() {";
      Act "if bytes[i..].starts_with(b\"\\x1B]8;;\") {";
      Act "i += 5;";
      Setup "while i < bytes.len() {";
      Act "if bytes[i] == b'\\x07' {";
      Act "i += 1;";
      Act "stripped" ]

(* src/chatwidget/tests/helpers.rs:1479 *)
let plugins_test_absolute_path () =
  scenario
    [ Act "std::env::temp_dir() .join(\"codex-plugin-menu-tests\") \
       .join(path) .abs()" ]

(* src/chatwidget/tests/helpers.rs:1486 *)
let plugins_test_personal_marketplace_path () =
  scenario
    [ Act "dirs::home_dir() .expect(\"home directory should be \
       available\") .join(\".agents/plugins/marketplace.json\") \
       .abs()" ]

(* src/chatwidget/tests/helpers.rs:1493 *)
let plugins_test_interface () =
  scenario
    [ Act "PluginInterface {";
      Act "display_name: display_name.map(str::to_string), \
       short_description: short_description.map(str::to_string), \
       long_description: long_description.map(str::to_string), \
       devel...";
      Act "terms_of_service_url: None, default_prompt: None, \
       brand_color: None, composer_icon: None, composer_icon_url: \
       None, logo: None, logo_dark: None, logo_url: None, \
       logo_ur..." ]

(* src/chatwidget/tests/helpers.rs:1521 *)
let plugins_test_summary () =
  scenario
    [ Act "PluginSummary {";
      Act "id: id.to_string(), remote_plugin_id: None, version: None, \
       local_version: None, name: name.to_string(), \
       share_context: None, source: PluginSource::Local {";
      Act "path: \
       plugins_test_absolute_path(&format!(\"plugins/{name}\")),";
      Act "installed, installed_at: None, enabled, install_policy, \
       install_policy_source: None, \
       must_show_installation_interstitial: None, auth_policy: \
       PluginAuthPolicy::OnInstal...";
      Act "interface: Some(plugins_test_interface( display_name, \
       description, /*long_description*/ None, )), keywords: \
       Vec::new()," ]

(* src/chatwidget/tests/helpers.rs:1559 *)
let plugins_test_remote_summary () =
  scenario
    [ Act "PluginSummary {";
      Act "id: remote_plugin_id.to_string(), remote_plugin_id: \
       Some(remote_plugin_id.to_string()), version: None, \
       local_version: None, name: name.to_string(), \
       share_context: None...";
      Act "install_policy_source: None, \
       must_show_installation_interstitial: None, auth_policy: \
       PluginAuthPolicy::OnInstall, availability: \
       PluginAvailability::Available, disabled...";
      Act "description, /*long_description*/ None, )), keywords: \
       Vec::new()," ]

(* src/chatwidget/tests/helpers.rs:1593 *)
let plugins_test_remote_marketplace () =
  scenario
    [ Act "PluginMarketplaceEntry {";
      Act "name: name.to_string(), path: None, interface: \
       Some(MarketplaceInterface { display_name: \
       Some(display_name.to_string()), }), plugins," ]

(* src/chatwidget/tests/helpers.rs:1608 *)
let plugins_test_curated_marketplace () =
  scenario
    [ Act "PluginMarketplaceEntry {";
      Act "name: OPENAI_CURATED_MARKETPLACE_NAME.to_string(), path: \
       Some(plugins_test_absolute_path(\"marketplaces/chatgpt\")), \
       interface: Some(MarketplaceInterface { display_name:..." ]

(* src/chatwidget/tests/helpers.rs:1621 *)
let plugins_test_repo_marketplace () =
  scenario
    [ Act "PluginMarketplaceEntry {";
      Act "name: \"repo\".to_string(), path: \
       Some(plugins_test_absolute_path(\"marketplaces/repo\")), \
       interface: Some(MarketplaceInterface { display_name: \
       Some(\"Repo Marketplace\".to_..." ]

(* src/chatwidget/tests/helpers.rs:1632 *)
let plugins_test_response () =
  scenario
    [ Act "PluginListResponse {";
      Act "marketplaces, marketplace_load_errors: Vec::new(), \
       featured_plugin_ids: Vec::new()," ]

(* src/chatwidget/tests/helpers.rs:1642 *)
let render_loaded_plugins_popup () =
  scenario
    [ Setup "let cwd = chat.config.cwd.clone();";
      Setup "let remote_marketplaces = response .marketplaces .iter() \
       .filter(|marketplace| marketplace.path.is_none()) \
       .cloned() .collect();";
      Act "response .marketplaces .retain(|marketplace| \
       marketplace.path.is_some());";
      Setup "let response_for_refresh = response.clone();";
      Act "chat.on_plugins_loaded(cwd.to_path_buf(), Ok(response));";
      Act "chat.add_plugins_output();";
      Act "chat.on_plugins_loaded(cwd.to_path_buf(), \
       Ok(response_for_refresh));";
      Act "chat.on_plugin_remote_sections_loaded(cwd.to_path_buf(), \
       remote_marketplaces, Vec::new());";
      Act "render_bottom_popup(chat, /*width*/ 100)" ]

(* src/chatwidget/tests/helpers.rs:1664 *)
let plugins_test_detail () =
  scenario
    [ Act "PluginDetail {";
      Act "onboarding_skill: None, marketplace_name: \"ChatGPT \
       Marketplace\".to_string(), marketplace_path: \
       Some(plugins_test_absolute_path(\"marketplaces/chatgpt\")), \
       summary, share...";
      Act "name: (*name).to_string(), description: format!(\"{name} \
       description\"), short_description: None, interface: None, \
       path: Some(plugins_test_absolute_path(&format!(\"skills...";
      Act "(0..*handler_count).map(move |handler_index| { \
       codex_app_server_protocol::PluginHookSummary { key: \
       format!(\"plugin:{event_index}:{handler_index}\"), \
       event_name: *event_...";
      Act "}) }) .collect(), apps: apps .iter() .map(|name| \
       AppSummary {";
      Act "id: format!(\"{name}-id\"), name: (*name).to_string(), \
       description: Some(format!(\"{name} app\")), install_url: \
       Some(format!(\"https://example.test/{name}\")), category: \
       Non...";
      Act "scheduled_tasks: None," ]

(* src/chatwidget/tests/helpers.rs:1718 *)
let plugins_test_remote_detail () =
  scenario
    [ Act "PluginDetail {";
      Act "onboarding_skill: None, marketplace_name: \
       marketplace_name.to_string(), marketplace_path: None, \
       summary, share_url: None, description: \
       description.map(str::to_string),...";
      Act "scheduled_tasks: None," ]

(* src/chatwidget/tests/helpers.rs:1739 *)
let plugins_test_popup_row_position () =
  scenario
    [ Check "popup .find(needle) .unwrap_or_else(|| panic!(\"expected \
       popup to contain {needle}: {popup}\"))" ]

(* src/chatwidget/tests/helpers.rs:1745 *)
let select_plugins_tab_containing () =
  scenario
    [ Setup "for _ in 0..8 {";
      Setup "let popup = render_bottom_popup(chat, width);";
      Act "if popup.contains(visible_text) {";
      Act "return popup;";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Right));";
      Setup "let popup = render_bottom_popup(chat, width);";
      Check "panic!(\"expected plugins tab containing {visible_text:?}, \
       got:\\n{popup}\");" ]

(* src/chatwidget/tests/helpers.rs:1762 *)
let type_plugins_search_query () =
  scenario
    [ Setup "for ch in query.chars() {";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));" ]

(* src/chatwidget/tests/helpers.rs:1768 *)
let handle_hook_started () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::HookStarted(AppServerHookStartedNotification \
       { thread_id: thread_id(chat), turn_id: None, run, }), \
       /*replay_kind*/..." ]

(* src/chatwidget/tests/helpers.rs:1779 *)
let handle_hook_completed () =
  scenario
    [ Act "chat.handle_server_notification( \
       ServerNotification::HookCompleted(AppServerHookCompletedNotification \
       { thread_id: thread_id(chat), turn_id: None, run, }), \
       /*replay_ki..." ]

(* src/chatwidget/tests/helpers.rs:1831 *)
let assert_hook_events () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "handle_hook_started( &mut chat, hook_run( run_id, \
       event_name, \
       codex_app_server_protocol::HookRunStatus::Running, \
       status_message, Vec::new(), ),";
      Check "assert!( drain_insert_history(&mut rx).is_empty(), \"hook \
       start should update the live hook cell instead of writing \
       history\"";
      Act "reveal_running_hooks(&mut chat);";
      Setup "let width = 100;";
      Setup "let height = chat.desired_height(width);";
      Setup "let mut terminal = \
       ratatui::Terminal::new(ratatui::backend::TestBackend::new(width, \
       height)) .expect(\"create terminal\");";
      Check "assert!( running .lines() .any(|line| \
       line.contains(\"Working\") && \
       line.contains(status_message)), \"hook start should render \
       its status in the activity row: {running}\"";
      Check "assert_eq!(combined, \"↳ Hook · Heads up from the \
       hook\\n\");" ]

(* src/chatwidget/tests/helpers.rs:1899 *)
let normalize_completion_timestamps () =
  scenario
    [ Act "if \
       !cell.as_any().is::<history_cell::FinalMessageSeparator>() \
       {";
      Act "return value.to_string();";
      Act "static COMPLETION_FOOTER: \
       std::sync::LazyLock<regex_lite::Regex> = \
       std::sync::LazyLock::new( || { \
       regex_lite::Regex::new(r\"(?m)^(?P<indent>[ \
       \\t]*)(?P<duration>Worked f...";
      Act ".expect(\"valid completion footer pattern\")";
      Act "COMPLETION_FOOTER .replace_all(&value.to_string(), \
       |captures: &regex_lite::Captures<'_>| { let indent = \
       &captures[\"indent\"]; let padding = \
       &captures[\"padding\"]; let du...";
      Act "format!(\"{indent}{duration}[completion time]{padding}\") \
       }) .into_owned()" ]

(* src/chatwidget/tests/helpers.rs:1906 *)
let completion_footer_pattern =
  "(?m)^(?P<indent>[ \\t]*)(?P<duration>Worked for (?:<1s|(?:[0-9]+h )?(?:[0-9]+m )?[0-9]+s) • )?(?:[A-Z][a-z]{2} [0-9]{1,2}(?:, [0-9]{4})? at )?[0-9]{1,2}:[0-9]{2}(?: (?:AM|PM))?(?P<padding>[ \\t]*)$"

let all_scenarios =
  [ assert_pending_steers_unadmitted ();
    test_config ();
    test_project_path ();
    truncated_path_variants ();
    normalize_working_snapshot ();
    normalize_snapshot_paths ();
    normalize_agent_center_snapshot ();
    normalized_backend_snapshot ();
    invalid_value ();
    test_session_telemetry ();
    test_model_catalog ();
    make_chatwidget_manual ();
    make_chatwidget_manual_with_auth ();
    set_active_cell ();
    next_submit_op ();
    next_interrupt_op ();
    assert_no_submit_op ();
    set_chatgpt_auth ();
    enable_traditional_goals ();
    set_test_model_catalog ();
    test_model_info ();
    set_fast_mode_test_catalog ();
    set_fast_mode_test_catalog_for_models ();
    make_chatwidget_manual_with_sender ();
    drain_insert_history ();
    drain_insert_history_normalized ();
    drain_insert_history_transcript ();
    drain_insert_history_transcript_normalized ();
    drain_insert_history_with ();
    lines_to_single_string ();
    make_token_info ();
    token_usage_breakdown ();
    handle_token_count ();
    handle_error ();
    handle_stream_error ();
    handle_stream_error_with_replay ();
    handle_warning ();
    handle_model_verification ();
    start_agent_message ();
    handle_agent_message_delta ();
    handle_agent_reasoning_started ();
    handle_agent_reasoning_delta ();
    handle_agent_reasoning_final ();
    handle_entered_review_mode ();
    replay_entered_review_mode ();
    handle_exited_review_mode ();
    handle_exec_approval_request ();
    handle_apply_patch_approval_request ();
    handle_patch_apply_begin ();
    handle_patch_apply_end ();
    handle_view_image_tool_call ();
    handle_image_generation_end ();
    replay_user_message_inputs ();
    replay_user_message_text ();
    replay_agent_message ();
    replay_turn_started ();
    replay_agent_message_delta ();
    begin_exec_with_source ();
    begin_unified_exec_startup ();
    handle_exec_begin ();
    terminal_interaction ();
    complete_assistant_message ();
    pending_steer ();
    complete_user_message ();
    complete_user_message_for_inputs ();
    app_server_turn ();
    handle_turn_started ();
    handle_turn_completed ();
    handle_turn_interrupted ();
    handle_budget_limited_turn ();
    begin_exec ();
    end_exec ();
    handle_exec_end ();
    active_blob ();
    expire_quiet_hook_linger ();
    reveal_running_hooks ();
    reveal_running_hooks_after_delayed_redraw ();
    get_available_model ();
    render_bottom_first_row ();
    render_bottom_popup ();
    render_bottom_popup_at_size ();
    strip_osc8_for_snapshot ();
    plugins_test_absolute_path ();
    plugins_test_personal_marketplace_path ();
    plugins_test_interface ();
    plugins_test_summary ();
    plugins_test_remote_summary ();
    plugins_test_remote_marketplace ();
    plugins_test_curated_marketplace ();
    plugins_test_repo_marketplace ();
    plugins_test_response ();
    render_loaded_plugins_popup ();
    plugins_test_detail ();
    plugins_test_remote_detail ();
    plugins_test_popup_row_position ();
    select_plugins_tab_containing ();
    type_plugins_search_query ();
    handle_hook_started ();
    handle_hook_completed ();
    assert_hook_events ();
    normalize_completion_timestamps () ]
