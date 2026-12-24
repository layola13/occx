(* ChatWidget status-indicator and rate-limit checks: body transcription.
   Upstream: src/chatwidget/tests/status_and_layout.rs declarations 1-102 of 203
   at 52baeae (102 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed voice/status-line/pet/rate-limit/program-status bodies.  Inputs, keys,
   widths, snapshot names and asserted text/styles
   follow upstream.
   ococ overlap: mini/tui_input/tui_dialog shapes
   registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/chatwidget/tests/status_and_layout.rs ---- *)

(* src/chatwidget/tests/status_and_layout.rs:17 *)
let finalized_voice_transcript_renders_beside_the_streamed_cell () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.tui.animations = false;";
      Act "chat.update_realtime_footer();";
      Act "chat.on_realtime_transcript_delta(\"user\".into(), \"pick a \
       number\".into());";
      Act "if finalized {";
      Setup "let height = chat.desired_height(width);";
      Check "let mut terminal = Terminal::new(TestBackend::new(width, \
       height)).expect(\"create terminal\");";
      Check "terminal .draw(|frame| chat.render(frame.area(), \
       frame.buffer_mut())) .expect(\"render voice transcript\");";
      Snapshot "assert_chatwidget_snapshot!(snapshot, \
       normalized_backend_snapshot(terminal.backend()));" ]

(* src/chatwidget/tests/status_and_layout.rs:44 *)
let enable_test_ambient_pet () =
  scenario
    [ Act "chat.set_pet_image_support_for_tests(crate::pets::PetImageSupport::Supported( \
       crate::pets::ImageProtocol::Kitty, ));";
      Act "chat.install_test_ambient_pet_for_tests(/*animations_enabled*/ \
       false);" ]

(* src/chatwidget/tests/status_and_layout.rs:51 *)
let take_workspace_headline_request_id () =
  scenario
    [ Act "match rx.try_recv() {";
      Check "Ok(AppEvent::RefreshStatusLineWorkspaceHeadline { request_id }) \
       => request_id, event => panic!(\"expected workspace headline \
       refresh, got ..." ]

(* src/chatwidget/tests/status_and_layout.rs:62 *)
let token_count_none_resets_context_indicator () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let context_window = 13_000;";
      Setup "let pre_compact_tokens = 12_700;";
      Act "handle_token_count( &mut chat, \
       Some(make_token_info(pre_compact_tokens, context_window)), );";
      Check "assert_eq!(chat.bottom_pane.context_window_percent(), Some(30));";
      Act "handle_token_count(&mut chat, /*info*/ None);";
      Check "assert_eq!(chat.bottom_pane.context_window_percent(), None);" ]

(* src/chatwidget/tests/status_and_layout.rs:79 *)
let resumed_session_hides_unknown_token_usage_until_an_update_arrives () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Check "let mut terminal = \
       ratatui::Terminal::new(TestBackend::new(width, \
       height)).expect(\"create terminal\");";
      Setup "let rendered = normalized_backend_snapshot(terminal.backend());";
      Check "assert!(!rendered.contains(\"100% context left\"));";
      Snapshot "insta::assert_snapshot!( rendered .lines() .find(|line| \
       line.contains(\"context left\")) .map(str::trim) \
       .unwrap_or(\"(hidden)\"), @\"(hidden)\" );";
      Act "chat.refresh_status_line();";
      Act "handle_token_count( &mut chat, Some(make_token_info( \
       /*total_tokens*/ 12_700, /*context_window*/ 13_000, )), );";
      Check "assert_eq!( status_line_text(&chat), Some(\"Context 30% left · \
       Context 70% used · 0 in · 0 out\".to_string()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:125 *)
let app_server_cyber_policy_error_renders_dedicated_notice () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.6-sol\")).await;";
      Act "handle_error( &mut chat, \"server fallback message\", \
       Some(CodexErrorInfo::CyberPolicy), );";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 1);";
      Setup "let rendered = lines_to_single_string(&cells[0]);";
      Check "assert!(rendered.contains(\"This content can’t be shown\"));";
      Check "assert!(rendered.contains(\"We take extra care with some \
       cybersecurity requests\"));";
      Check "assert!(rendered.contains(\"Apply for Daybreak\"));";
      Check "assert!(!rendered.contains(\"server fallback message\"));" ]

(* src/chatwidget/tests/status_and_layout.rs:144 *)
let daybreak_refusal_offers_enable_for_the_next_turn () =
  scenario
    [ Setup "let (mut chat, mut events, mut ops) = \
       make_chatwidget_manual_with_auth( Some(\"gpt-5.6-sol\"), \
       /*has_chatgpt_account*/ true, ...";
      Act "chat.set_feature_enabled(Feature::CliDaybreak, /*enabled*/ \
       true);";
      Act "chat.thread_id = Some(thread_id);";
      Check "assert!(lines_to_single_string(&cells[0]).contains(\"Daybreak is \
       currently off\"));";
      Snapshot "assert_chatwidget_snapshot!( \"daybreak_refusal_enable_picker\", \
       render_bottom_popup(&chat, /*width*/ 80) );";
      Check "assert!(safety_recourse::render_failure(&mut chat, pending, \
       &error));";
      Setup "let cells = drain_insert_history(&mut events);";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());";
      Snapshot "assert_chatwidget_snapshot!( \"daybreak_refusal_parent_owned\", \
       normalize_snapshot_paths(format!( \"{}\\n{}\", ..." ]

(* src/chatwidget/tests/status_and_layout.rs:438 *)
let app_server_model_verification_renders_warning () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_model_verification( &mut chat, \
       vec![AppServerModelVerification::TrustedAccessForCyber], );";
      Setup "let cells = drain_insert_history_transcript(&mut rx);";
      Check "assert_eq!(cells.len(), 1);";
      Setup "let rendered = lines_to_single_string(&cells[0]);";
      Check "assert!(rendered.contains(\"multiple flags for possible \
       cybersecurity risk\"));";
      Check "assert!(rendered.contains(\"extra safety checks are on\"));";
      Check "assert!(rendered.contains(\"Trusted Access for Cyber\"));";
      Check "assert!(rendered.contains(\"https://chatgpt.com/cyber\"));" ]

(* src/chatwidget/tests/status_and_layout.rs:456 *)
let context_indicator_shows_used_tokens_when_window_unknown () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(Some(\"unknown-model\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.config.model_auto_compact_token_limit = \
       Some(auto_compact_limit);";
      Act "total_tokens, ..TokenUsage::default() };";
      Act "total_token_usage: token_usage, last_token_usage: TokenUsage {";
      Check "assert_eq!(chat.bottom_pane.context_window_percent(), None);";
      Check "assert_eq!( state[\"thread\"][\"usage\"][\"context\"], \
       json!({\"used_tokens\": 40_000}) );";
      Setup "let state = \
       serde_json::to_value(chat.statusline_state()).unwrap();";
      Check "assert_eq!( state[\"thread\"][\"usage\"][\"context\"], \
       json!({\"context_window_size\": 68_000, \"used_tokens\": 40_000, \
       \"used_percentage\": 50}) );" ]

(* src/chatwidget/tests/status_and_layout.rs:507 *)
let token_usage_update_uses_runtime_context_window () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config.model_context_window = Some(1_000_000);";
      Act "handle_token_count( &mut chat, Some(make_token_info( \
       /*total_tokens*/ 0, /*context_window*/ 950_000, )), );";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::ContextWindowSize), \
       Some(\"950K window\".to_string()) );";
      Check "assert_eq!(chat.bottom_pane.context_window_percent(), \
       Some(100));";
      Act "chat.show_status(/*quota_request*/ None);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "let context_line = popup .lines() .find(|line| \
       line.contains(\"Context window\")) .expect(\"context window \
       line\");";
      Check "assert!( !context_line.contains(\"1M\"), \"expected /status to \
       avoid raw config context window, got: {context_line}\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:544 *)
let status_line_git_summary_items_render_values () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.status_line_git_summary = Some(StatusLineGitSummary {";
      Act "pull_request: Some(crate::branch_summary::StatusLinePullRequest \
       {";
      Act "number: 20_252, url: \
       \"https://github.com/openai/codex/pull/20252\".to_string(), }), \
       branch_change_stats: ...";
      Act "additions: 143, deletions: 22, }), });";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::PullRequestNumber), \
       Some(\"PR #20252\".to_string()) );";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::BranchChanges), \
       Some(\"+143 -22\".to_string()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:568 *)
let raw_output_status_line_value_only_shows_when_enabled () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::RawOutput), \
       None );";
      Act "chat.set_raw_output_mode(/*enabled*/ true);";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::RawOutput), \
       Some(\"raw output\".to_string()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:585 *)
let status_line_branch_changes_render_no_changes () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.status_line_git_summary = Some(StatusLineGitSummary {";
      Act "pull_request: None, branch_change_stats: \
       Some(crate::branch_summary::GitBranchDiffStats {";
      Act "additions: 0, deletions: 0, }), });";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::BranchChanges), \
       Some(\"No changes\".to_string()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:602 *)
let stale_status_line_git_summary_update_is_ignored () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "install_workspace_command_runner(&mut chat);";
      Act "chat.thread_id = Some(thread_id);";
      Act "settings.thread_settings.cwd = cwd.clone().into();";
      Snapshot "insta::assert_snapshot!(status_line_text(&chat).unwrap(), @\"PR \
       #42\");";
      Check "assert!(chat.status_line_git_summary.is_none());";
      Setup "let previous = chat .status_line_git_summary_pending .as_ref() \
       .unwrap() .abort_handle();";
      Check "assert!(chat.status_line_git_summary.is_none());";
      Check "assert!(chat.status_line_git_summary_pending.is_some());" ]

(* src/chatwidget/tests/status_and_layout.rs:674 *)
let raw_output_mode_can_change_without_inserting_notice () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_raw_output_mode(/*enabled*/ true);";
      Check "assert!(chat.raw_output_mode());";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Act "chat.set_raw_output_mode_and_notify(/*enabled*/ false);";
      Check "assert!(!chat.raw_output_mode());";
      Setup "let history = drain_insert_history(&mut rx) .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Check "assert!( history.contains(\"Raw output mode off: rich transcript \
       rendering restored.\"), \"expected raw output notice, got \
       {history:?}\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:697 *)
let flush_answer_stream_keeps_default_reflow_for_plain_text_tail () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let cwd = chat.config.cwd.to_path_buf();";
      Check "assert!(controller.push(\"plain response line\\n\"));";
      Act "while rx.try_recv().is_ok() {}";
      Setup "let mut saw_insert_history = false;";
      Act "match event {";
      Act "scrollback_reflow, deferred_history_cell, .. } => {";
      Check "assert!(deferred_history_cell.is_none());";
      Check "assert!( saw_insert_history, \"plain text should still insert \
       history before consolidation\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:745 *)
let flush_answer_stream_requests_scrollback_reflow_for_tables () =
  scenario
    [ Setup "for definition in [ None, Some(\"[ref]: \
       https://example.com\\n\"), Some(\"[ref]: https://example.com\"), \
       ] {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "controller.push(\"| Name | Notes |\\n\");";
      Check "assert!( controller.has_live_tail(), \"expected table holdback \
       to leave a live tail for this regression\", );";
      Act "controller.on_commit_tick_batch(usize::MAX);";
      Act "controller.on_commit_tick_batch(usize::MAX);";
      Setup "let mut saw_insert_history = false;";
      Check "assert_eq!( scrollback_reflow, \
       crate::app_event::ConsolidationScrollbackReflow::Required );";
      Check "assert!( !saw_insert_history, \"table rows should not be \
       inserted before canonical reflow\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:816 *)
let completed_plan_table_tail_skips_provisional_history_insert () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let cwd = chat.config.cwd.to_path_buf();";
      Act "controller.push(\"| Step | Owner |\\n\");";
      Check "assert!( controller.has_live_tail(), \"expected plan table \
       holdback to leave a live tail\", );";
      Act "chat.transcript.plan_delta_buffer = \"| Step | Owner |\\n| --- | \
       --- |\\n| Verify | Codex |\\n\".to_string();";
      Act "chat.on_plan_item_completed(String::new());";
      Setup "let mut rendered_plan = String::new();";
      Check "assert!( rendered_plan.contains('━'), \"expected completed plan \
       table to render with separators, got: {rendered_plan:?}\" );";
      Check "assert!( !saw_stream_plan, \"live plan table tail should not be \
       inserted provisionally\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:864 *)
let configured_pet_init () =
  scenario
    [ Setup "let (tx_raw, rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let (codex_home, cfg) = test_config().await;";
      Setup "let mut local_settings = \
       crate::test_support::client_settings(&cfg);";
      Act "local_settings.tui.pet = \
       Some(crate::pets::DEFAULT_PET_ID.to_string());";
      Act "crate::pets::write_test_pack(&cfg.codex_home);";
      Setup "let resolved_model = \
       get_model_offline_for_tests(cfg.model.as_deref());";
      Setup "let init = ChatWidgetInit {";
      Act "(codex_home, init, rx)" ]

(* src/chatwidget/tests/status_and_layout.rs:904 *)
let managed_pets_requirement_prevents_loading_a_saved_pet () =
  scenario
    [ Setup "let (_codex_home, mut init, _rx) = configured_pet_init().await;";
      Act "init.config.features = \
       crate::legacy_core::config::ManagedFeatures::from_configured_with_warnings( \
       init.config.features.get().clone(), ...";
      Setup "let mut chat = ChatWidget::new_with_app_event(init);";
      Check "assert!(!chat.set_feature_enabled(Feature::Pets, /*enabled*/ \
       true));";
      Check "assert!(chat.configured_pet_load_generation.is_none());";
      Check "assert!(chat.ambient_pet.is_none());";
      Check "assert_eq!( chat.local_settings.tui.pet.as_deref(), \
       Some(crate::pets::DEFAULT_PET_ID) );" ]

(* src/chatwidget/tests/status_and_layout.rs:928 *)
let configured_pet_load_is_deferred_until_after_construction () =
  scenario
    [ Setup "let (_codex_home, init, mut rx) = configured_pet_init().await;";
      Setup "let chat = ChatWidget::new_with_app_event(init);";
      Check "assert!(chat.ambient_pet.is_none());";
      Setup "let event = \
       tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ \
       30), rx.recv()) .await .unwrap() .unwrap();";
      Check "assert_matches!( event, AppEvent::ConfiguredPetLoaded { pet_id, \
       result, .. } => {";
      Check "assert_eq!(pet_id, crate::pets::DEFAULT_PET_ID);";
      Check "assert!(result.unwrap().is_some());" ]

(* src/chatwidget/tests/status_and_layout.rs:947 *)
let rate_limit_source_requires_account_auth_or_an_attached_gateway () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Check "assert_eq!(chat.rate_limit_source(), None);";
      Act "chat.requires_openai_auth = false;";
      Act "chat.has_chatgpt_account = false;";
      Act "name: \"Gateway\".to_owned(), ..Default::default() };";
      Act "provider.usage_url = \
       Some(\"https://gateway.example.com/v1/usage/me\".into());";
      Check "assert_eq!(chat.rate_limit_source(), None);";
      Setup "let thread_id = ThreadId::new();";
      Check "assert_eq!(chat.rate_limit_source(), None);" ]

(* src/chatwidget/tests/status_and_layout.rs:996 *)
let rate_limit_warnings_emit_thresholds () =
  scenario
    [ Setup "let mut state = RateLimitWarningState::default();";
      Setup "let plan = None;";
      Setup "let mut warnings: Vec<String> = Vec::new();";
      Act "warnings.extend(state.take_warnings(plan, Some(10.0), \
       Some(10079), Some(55.0), Some(299)));";
      Act "warnings.extend(state.take_warnings(plan, Some(55.0), \
       Some(10081), Some(10.0), Some(299)));";
      Act "warnings.extend(state.take_warnings(plan, Some(10.0), \
       Some(10081), Some(80.0), Some(299)));";
      Act "warnings.extend(state.take_warnings(plan, Some(80.0), \
       Some(10081), Some(10.0), Some(299)));";
      Act "warnings.extend(state.take_warnings(plan, Some(10.0), \
       Some(10081), Some(95.0), Some(299)));";
      Check "assert_eq!( warnings, vec![ String::from(\"Heads up, you have \
       less than 25% of your 5h limit left.\"), String::from(\"Heads \
       up, you have less than ..." ]

(* src/chatwidget/tests/status_and_layout.rs:1021 *)
let rate_limit_usage_warnings_early_threshold_is_scoped_and_deduplicated () =
  scenario
    [ Setup "for (plan_type, window_minutes, should_warn_early) in [ \
       (Some(PlanType::Plus), Some(300), true), (Some(PlanType::Team), \
       Some(299), true), ...";
      Setup "let (mut chat, mut rx, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "usage.plan_type = plan_type;";
      Check "assert!(drain_insert_history_transcript(&mut rx).is_empty());";
      Snapshot "insta::allow_duplicates! {";
      Snapshot "insta::assert_snapshot!(lines_to_single_string(&warnings.concat()), \
       @r\" ⚠ Heads up, you have less than 50% of your 5h limit left. \
       Run /status for ...";
      Check "assert!(drain_insert_history_transcript(&mut rx).is_empty());";
      Setup "for used_percent in [75, 90, 95] {";
      Check "assert!(drain_insert_history_transcript(&mut rx).is_empty());" ]

(* src/chatwidget/tests/status_and_layout.rs:1067 *)
let test_rate_limit_warnings_monthly () =
  scenario
    [ Setup "let mut state = RateLimitWarningState::default();";
      Setup "let mut warnings: Vec<String> = Vec::new();";
      Act "warnings.extend(state.take_warnings( /*plan_type*/ None, \
       Some(75.0), Some(43199), /*primary_used_percent*/ None, \
       /*primary_window_minutes*/ None, ));";
      Check "assert_eq!( warnings, vec![String::from( \"Heads up, you have \
       less than 25% of your monthly limit left.\", ),], \"expected one \
       warning per limit for ..." ]

(* src/chatwidget/tests/status_and_layout.rs:1088 *)
let rate_limit_duration_labels_only_render_supported_windows () =
  scenario
    [ Check "assert_eq!(get_limits_duration(2 * 60), None);";
      Check "assert_eq!(get_limits_duration(24 * 60).as_deref(), \
       Some(\"daily\"));";
      Check "assert_eq!( get_limits_duration(365 * 24 * 60).as_deref(), \
       Some(\"annual\") );" ]

(* src/chatwidget/tests/status_and_layout.rs:1098 *)
let test_rate_limit_warnings_use_generic_fallback_labels () =
  scenario
    [ Setup "let mut state = RateLimitWarningState::default();";
      Check "assert_eq!( state.take_warnings( /*plan_type*/ None, \
       /*secondary_used_percent*/ Some(75.0), \
       /*secondary_window_minutes*/ None, ..." ]

(* src/chatwidget/tests/status_and_layout.rs:1117 *)
let test_rate_limit_warnings_use_secondary_fallback_for_unsupported_window () =
  scenario
    [ Setup "let mut state = RateLimitWarningState::default();";
      Check "assert_eq!( state.take_warnings( /*plan_type*/ None, \
       /*secondary_used_percent*/ Some(75.0), \
       /*secondary_window_minutes*/ Some(2 * 60), ..." ]

(* src/chatwidget/tests/status_and_layout.rs:1135 *)
let status_line_uses_secondary_fallback_for_unsupported_window () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_rate_limit_snapshot(Some(RateLimitSnapshot {";
      Act "limit_id: None, limit_name: None, normal_model_slug: None, \
       primary: None, secondary: Some(RateLimitWindow {";
      Act "used_percent: 50, window_duration_mins: Some(2 * 60), resets_at: \
       None, }), credits: None, individual_limit: None, plan_type: \
       None, ...";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::WeeklyLimit), \
       Some(\"secondary usage 50% left\".to_string()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:1162 *)
let status_line_legacy_limit_items_prefer_matching_windows () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_rate_limit_snapshot(Some(RateLimitSnapshot {";
      Act "limit_id: None, limit_name: None, normal_model_slug: None, \
       primary: Some(RateLimitWindow {";
      Act "used_percent: 94, window_duration_mins: Some(7 * 24 * 60), \
       resets_at: None, }), secondary: Some(RateLimitWindow {";
      Act "used_percent: 40, window_duration_mins: Some(5 * 60), resets_at: \
       None, }), credits: None, individual_limit: None, plan_type: \
       None, ...";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::FiveHourLimit), \
       Some(\"5h 60% left\".to_string()) );";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::WeeklyLimit), \
       Some(\"weekly 6% left\".to_string()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:1197 *)
let status_line_shows_secondary_non_weekly_when_primary_is_weekly () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_rate_limit_snapshot(Some(RateLimitSnapshot {";
      Act "limit_id: None, limit_name: None, normal_model_slug: None, \
       primary: Some(RateLimitWindow {";
      Act "used_percent: 94, window_duration_mins: Some(7 * 24 * 60), \
       resets_at: None, }), secondary: Some(RateLimitWindow {";
      Act "used_percent: 35, window_duration_mins: Some(30 * 24 * 60), \
       resets_at: None, }), credits: None, individual_limit: None, \
       plan_type: None, ...";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::FiveHourLimit), \
       Some(\"monthly 65% left\".to_string()) );";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::WeeklyLimit), \
       Some(\"weekly 6% left\".to_string()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:1232 *)
let status_line_five_hour_item_omits_weekly_only_limit () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_rate_limit_snapshot(Some(RateLimitSnapshot {";
      Act "limit_id: None, limit_name: None, normal_model_slug: None, \
       primary: Some(RateLimitWindow {";
      Act "used_percent: 9, window_duration_mins: Some(7 * 24 * 60), \
       resets_at: None, }), secondary: None, credits: None, \
       individual_limit: None, plan_type: ...";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::FiveHourLimit), \
       None );";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::WeeklyLimit), \
       Some(\"weekly 91% left\".to_string()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:1263 *)
let status_line_single_monthly_primary_omits_weekly_limit_item () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_rate_limit_snapshot(Some(RateLimitSnapshot {";
      Act "limit_id: None, limit_name: None, normal_model_slug: None, \
       primary: Some(RateLimitWindow {";
      Act "used_percent: 35, window_duration_mins: Some(30 * 24 * 60), \
       resets_at: None, }), secondary: None, credits: None, \
       individual_limit: None, ...";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::FiveHourLimit), \
       Some(\"monthly 65% left\".to_string()) );";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::WeeklyLimit), \
       None );" ]

(* src/chatwidget/tests/status_and_layout.rs:1294 *)
let status_line_secondary_only_non_weekly_limit_omits_primary_limit_item () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_rate_limit_snapshot(Some(RateLimitSnapshot {";
      Act "limit_id: None, limit_name: None, normal_model_slug: None, \
       primary: None, secondary: Some(RateLimitWindow {";
      Act "used_percent: 35, window_duration_mins: Some(30 * 24 * 60), \
       resets_at: None, }), credits: None, individual_limit: None, \
       plan_type: None, ...";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::FiveHourLimit), \
       None );";
      Check "assert_eq!( \
       chat.status_line_value_for_item(crate::bottom_pane::StatusLineItem::WeeklyLimit), \
       Some(\"monthly 65% left\".to_string()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:1325 *)
let rate_limit_snapshot_keeps_prior_credits_when_missing_from_headers () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_rate_limit_snapshot(Some(RateLimitSnapshot {";
      Act "limit_id: None, limit_name: None, normal_model_slug: None, \
       primary: Some(RateLimitWindow {";
      Act "used_percent: 10, window_duration_mins: Some(60), resets_at: \
       Some(123), }), secondary: None, credits: Some(CreditsSnapshot {";
      Setup "let initial_balance = chat .rate_limit_snapshots_by_limit_id \
       .get(\"codex\") .and_then(|snapshot| snapshot.credits.as_ref()) \
       .and_then(|credits| ...";
      Check "assert_eq!(initial_balance, Some(\"17.5\"));";
      Act "limit_id: None, limit_name: None, normal_model_slug: None, \
       primary: Some(RateLimitWindow {";
      Check "let credits = display .credits .as_ref() .expect(\"credits \
       should persist when headers omit them\");";
      Check "assert_eq!( display.primary.as_ref().map(|window| \
       window.used_percent), Some(10.0) );" ]

(* src/chatwidget/tests/status_and_layout.rs:1390 *)
let rolling_rate_limit_snapshot_preserves_prior_individual_limit () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut usage_limits = snapshot(/*percent*/ 10.0);";
      Act "usage_limits.individual_limit = Some(SpendControlLimitSnapshot {";
      Act "unit: SpendControlUnit::Credit, limit: \"25000\".to_string(), \
       used: \"8000\".to_string(), remaining_percent: 68, resets_at: \
       1_800_000_000, });";
      Act "chat.on_rate_limit_snapshot(Some(usage_limits));";
      Check "let display = chat .rate_limit_snapshots_by_limit_id \
       .get(\"codex\") .expect(\"rate limits should be cached\");";
      Check "assert_eq!(individual_limit.details, \"8,000 of 25,000 credits \
       used\");";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 30.0)));";
      Check "assert!(display.individual_limit.is_none());" ]

(* src/chatwidget/tests/status_and_layout.rs:1424 *)
let rate_limit_snapshot_updates_and_retains_plan_type () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_rate_limit_snapshot(Some(RateLimitSnapshot {";
      Act "used_percent: 10, window_duration_mins: Some(60), resets_at: \
       None, }), secondary: Some(RateLimitWindow {";
      Check "assert_eq!(chat.plan_type, Some(PlanType::Plus));";
      Act "limit_id: None, limit_name: None, normal_model_slug: None, \
       primary: Some(RateLimitWindow {";
      Act "used_percent: 15, window_duration_mins: Some(300), resets_at: \
       Some(234), }), credits: None, individual_limit: None, plan_type: \
       ...";
      Check "assert_eq!(chat.plan_type, Some(PlanType::Pro));";
      Setup "let unknown = \
       serde_json::from_value(serde_json::json!({\"planType\": \
       \"unknown\"})).unwrap();";
      Check "assert_eq!(chat.plan_type, Some(PlanType::Pro));" ]

(* src/chatwidget/tests/status_and_layout.rs:1499 *)
let rate_limit_snapshots_keep_separate_entries_per_limit_id () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "limit_id: Some(\"codex\".to_string()), limit_name: \
       Some(\"codex\".to_string()), normal_model_slug: None, primary: \
       Some(RateLimitWindow {";
      Act "used_percent: 8, window_duration_mins: Some(10_080), resets_at: \
       None, }), credits: Some(CreditsSnapshot {";
      Act "chat.on_rate_limit_snapshot(Some(RateLimitSnapshot {";
      Setup "let state = \
       serde_json::to_value(chat.statusline_state()).unwrap();";
      Check "assert_eq!( state[\"account\"][\"rate_limits\"], \
       serde_json::json!([{";
      Check "assert_eq!(codex.primary.as_ref().map(|w| w.used_percent), \
       Some(20.0));";
      Check "assert!(other.credits.is_none());" ]

(* src/chatwidget/tests/status_and_layout.rs:1577 *)
let rate_limit_switch_prompt_skips_when_on_lower_cost_model () =
  scenario
    [ Setup "let (mut chat, _, _) = \
       make_chatwidget_manual(Some(NUDGE_MODEL_SLUG)).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 95.0)));";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Idle ));" ]

(* src/chatwidget/tests/status_and_layout.rs:1590 *)
let hidden_usage_limit_warnings_skip_history_footer_and_model_switch () =
  scenario
    [ Setup "let (mut chat, mut events, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "crate::test_support::HIDE_USAGE_LIMIT_WARNINGS.sync_scope((), || \
       {";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 95.0)));";
      Check "assert!(chat.usage_notice(/*width*/ 88).is_none());";
      Check "assert!(drain_insert_history_transcript(&mut \
       events).is_empty());";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Idle ));" ]

(* src/chatwidget/tests/status_and_layout.rs:1605 *)
let hidden_usage_limit_warnings_keep_tracking_monthly_usage () =
  scenario
    [ Setup "let (mut chat, mut events, _) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config.model_provider_id = \"gateway\".into();";
      Setup "let mut usage = snapshot(/*percent*/ 0.0);";
      Act "crate::test_support::HIDE_USAGE_LIMIT_WARNINGS.sync_scope((), || \
       {";
      Act "unit: SpendControlUnit::Usd, used: \"85.00\".into(), limit: \
       \"100.00\".into(), remaining_percent: 15, resets_at: \
       (chrono::Local::now() + ...";
      Check "assert!(chat.usage_notice(/*width*/ 88).is_none());";
      Check "assert!(drain_insert_history_transcript(&mut \
       events).is_empty());";
      Setup "let notice = chat.usage_notice(/*width*/ \
       88).unwrap().to_string();";
      Snapshot "insta::assert_snapshot!(notice, @\"⚠ monthly spend limit: 15% \
       left · /status\");" ]

(* src/chatwidget/tests/status_and_layout.rs:1627 *)
let provider_monthly_spend_warns_once_per_threshold_and_refreshes_the_notice () =
  scenario
    [ Setup "let (mut chat, mut events, _) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config.model_provider_id = \"gateway\".into();";
      Act "limit_id: Some(\"gateway\".into()), limit_name: \
       Some(\"Gateway\".into()), normal_model_slug: None, primary: \
       None, secondary: None, credits: None, ...";
      Check "assert_eq!(warnings.len(), usize::from(should_warn));";
      Snapshot "insta::assert_snapshot!(lines_to_single_string(&transcript), @\" \
       ⚠ Monthly spend is at 70% ($70.00 of $100.00 used). Run /status \
       for details. ⚠ ...";
      Snapshot "insta::assert_snapshot!(compact, @\"⚠ monthly spend <1% left\");";
      Check "assert!(drain_insert_history_transcript(&mut \
       events).is_empty());";
      Setup "let limit = usage.individual_limit.as_mut().unwrap();";
      Check "assert!(drain_insert_history_transcript(&mut \
       events).is_empty());" ]

(* src/chatwidget/tests/status_and_layout.rs:1736 *)
let custom_provider_warns_from_turn_without_rate_limit_switch_prompt () =
  scenario
    [ Setup "let (mut chat, mut rx, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.config.model_provider_id = \"custom\".into();";
      Act "usage.primary.as_mut().unwrap().window_duration_mins = \
       Some(10080);";
      Snapshot "insta::assert_snapshot!(lines_to_single_string(&warnings.concat()), \
       @r\" ⚠ Heads up, you have less than 5% of your weekly limit \
       left. \");";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Idle ));";
      Check "assert_eq!( chat.usage_notice(/*width*/ \
       160).unwrap().to_string(), notice );";
      Check "assert!(chat.usage_notice(/*width*/ 160).is_none());";
      Setup "let limits = status .lines() .filter(|line| \
       line.contains(\"limit:\")) .map(|line| line.trim_matches(['│', ' \
       '])) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(limits, @r\" Weekly limit: \
       [██████████████████░░] 90% left 5h limit: [████████████░░░░░░░░] \
       60% left \");" ]

(* src/chatwidget/tests/status_and_layout.rs:1784 *)
let rate_limit_switch_prompt_skips_non_codex_limit () =
  scenario
    [ Setup "let (mut chat, _, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "chat.on_rate_limit_snapshot(Some(RateLimitSnapshot {";
      Act "limit_id: Some(\"codex_other\".to_string()), limit_name: \
       Some(\"codex_other\".to_string()), normal_model_slug: None, \
       primary: Some(RateLimitWindow {";
      Act "used_percent: 95, window_duration_mins: Some(60), resets_at: \
       None, }), secondary: None, credits: None, individual_limit: \
       None, plan_type: None, ...";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Idle ));" ]

(* src/chatwidget/tests/status_and_layout.rs:1812 *)
let rate_limit_usage_warnings_follow_workspace_credit_flags () =
  scenario
    [ Setup "for (credits, should_warn) in [ ( CreditsSnapshot {";
      Act "has_credits: true, unlimited: false, balance: None, },";
      Act "has_credits: true, unlimited: false, balance: \
       Some(String::new()), },";
      Act "has_credits: true, unlimited: false, balance: \
       Some(\"0\".to_string()), },";
      Act "has_credits: true, unlimited: false, balance: \
       Some(\"not-a-number\".to_string()), },";
      Setup "let mut rate_limit_snapshot = snapshot(/*percent*/ 95.0);";
      Check "assert_eq!(!drain_insert_history(&mut rx).is_empty(), \
       should_warn);";
      Check "assert_eq!( matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Pending ), should_warn );";
      Check "assert_eq!(chat.rate_limit_warnings.primary_index > 0, \
       should_warn);" ]

(* src/chatwidget/tests/status_and_layout.rs:1891 *)
let rate_limit_usage_warnings_show_when_authoritative_snapshot_clears_credits () =
  scenario
    [ Setup "let (mut chat, mut rx, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Setup "let mut initial_snapshot = snapshot(/*percent*/ 0.0);";
      Act "initial_snapshot.credits = Some(CreditsSnapshot {";
      Act "has_credits: true, unlimited: false, balance: None, });";
      Act "chat.on_rate_limit_snapshot(Some(initial_snapshot));";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 95.0)));";
      Check "assert!( !drain_insert_history(&mut rx).is_empty(), \"an \
       authoritative snapshot without credits should clear stale credit \
       availability\" );";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Pending ));" ]

(* src/chatwidget/tests/status_and_layout.rs:1916 *)
let rate_limit_switch_prompt_clears_pending_when_workspace_credits_become_usable () =
  scenario
    [ Setup "let (mut chat, _, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 95.0)));";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Pending ));";
      Setup "let mut funded_snapshot = snapshot(/*percent*/ 95.0);";
      Act "funded_snapshot.credits = Some(CreditsSnapshot {";
      Act "has_credits: true, unlimited: false, balance: None, });";
      Act "chat.on_rate_limit_snapshot(Some(funded_snapshot));";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Idle ));" ]

(* src/chatwidget/tests/status_and_layout.rs:1941 *)
let rate_limit_switch_prompt_clears_when_account_usage_recovers () =
  scenario
    [ Setup "let (mut chat, _, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 0.0)));";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());";
      Act "chat.on_rolling_rate_limit_snapshot(snapshot(/*percent*/ 95.0));";
      Check "assert!(!chat.bottom_pane.no_modal_or_popup_active());";
      Snapshot "assert_chatwidget_snapshot!(\"rate_limit_switch_prompt_recovered\", \
       popup);";
      Setup "let RateLimitSwitchPromptState::Recovering { deadline, .. } = \
       chat.rate_limit_switch_prompt else {";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/status_and_layout.rs:1976 *)
let rate_limit_recovery_prompt_can_be_dismissed_manually () =
  scenario
    [ Setup "for key in [KeyCode::Enter, KeyCode::Esc] {";
      Setup "let (mut chat, _, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 95.0)));";
      Act "chat.maybe_show_pending_rate_limit_prompt();";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 0.0)));";
      Check "assert!(!chat.bottom_pane.no_modal_or_popup_active());";
      Act "chat.handle_key_event(KeyEvent::new(key, KeyModifiers::NONE));";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/status_and_layout.rs:1989 *)
let rate_limit_switch_prompt_dismisses_shown_when_workspace_credits_become_usable () =
  scenario
    [ Setup "let (mut chat, _, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Shown ));";
      Setup "let mut funded_snapshot = snapshot(/*percent*/ 95.0);";
      Act "has_credits: true, unlimited: false, balance: None, });";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Shown ));";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 0.0)));";
      Act "chat.maybe_show_pending_rate_limit_prompt();";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/status_and_layout.rs:2027 *)
let rate_limit_usage_warnings_preserve_workspace_limit_for_sparse_snapshots () =
  scenario
    [ Setup "for rate_limit_reached_type in [ \
       RateLimitReachedType::WorkspaceOwnerCreditsDepleted, \
       RateLimitReachedType::WorkspaceMemberCreditsDepleted, ...";
      Setup "let (mut chat, mut rx, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Setup "let mut blocked_snapshot = snapshot(/*percent*/ 0.0);";
      Act "blocked_snapshot.credits = Some(CreditsSnapshot {";
      Act "has_credits: true, unlimited: false, balance: None, });";
      Act "chat.on_rate_limit_snapshot(Some(blocked_snapshot));";
      Check "assert!( !drain_insert_history(&mut rx).is_empty(), \"an \
       explicit workspace hard stop should keep proactive usage \
       warnings enabled\" );";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Pending ));" ]

(* src/chatwidget/tests/status_and_layout.rs:2060 *)
let rate_limit_usage_warnings_keep_workspace_limit_after_rolling_credits () =
  scenario
    [ Setup "for rate_limit_reached_type in [ \
       RateLimitReachedType::WorkspaceOwnerCreditsDepleted, \
       RateLimitReachedType::WorkspaceMemberCreditsDepleted, ...";
      Setup "for credits in [ CreditsSnapshot {";
      Act "CreditsSnapshot {";
      Act "CreditsSnapshot {";
      Act "CreditsSnapshot {";
      Setup "let mut rolling_snapshot = snapshot(/*percent*/ 95.0);";
      Check "assert!( !drain_insert_history(&mut rx).is_empty(), \"usable \
       rolling workspace credits must not suppress an existing \
       workspace hard stop\" );";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Pending ));";
      Check "assert_eq!( chat.codex_rate_limit_reached_type, \
       Some(rate_limit_reached_type) );" ]

(* src/chatwidget/tests/status_and_layout.rs:2132 *)
let rate_limit_usage_warnings_keep_explicit_rolling_workspace_limit () =
  scenario
    [ Setup "for rate_limit_reached_type in [ \
       RateLimitReachedType::WorkspaceOwnerCreditsDepleted, \
       RateLimitReachedType::WorkspaceMemberCreditsDepleted, ...";
      Setup "for spend_control_reached in [None, Some(false)] {";
      Setup "let (mut chat, mut rx, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Setup "let mut rolling_snapshot = snapshot(/*percent*/ 95.0);";
      Act "has_credits: true, unlimited: false, balance: None, });";
      Act "rolling_snapshot.spend_control_reached = spend_control_reached;";
      Check "assert!( !drain_insert_history(&mut rx).is_empty(), \"an \
       explicit rolling workspace hard stop should keep proactive usage \
       warnings enabled\" );";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Pending ));";
      Check "assert_eq!( chat.codex_rate_limit_reached_type, \
       Some(rate_limit_reached_type) );" ]

(* src/chatwidget/tests/status_and_layout.rs:2170 *)
let rate_limit_usage_warnings_keep_newly_reached_workspace_limit () =
  scenario
    [ Setup "for (limit_id, should_warn) in [(\"codex\", true), \
       (\"codex_other\", false)] {";
      Setup "let (mut chat, mut rx, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "initial_snapshot.credits = Some(CreditsSnapshot {";
      Act "initial_snapshot.spend_control_reached = Some(false);";
      Act "capped_snapshot.limit_id = Some(limit_id.to_string());";
      Check "assert_eq!(!drain_insert_history(&mut rx).is_empty(), \
       should_warn);";
      Check "assert_eq!( chat.codex_rate_limit_reached_type, \
       Some(RateLimitReachedType::WorkspaceMemberUsageLimitReached) );";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!(popup.contains(\"Request a limit increase from your \
       owner\"));" ]

(* src/chatwidget/tests/status_and_layout.rs:2218 *)
let rate_limit_usage_warnings_preserve_and_clear_spend_control_state () =
  scenario
    [ Setup "let (mut chat, mut rx, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "blocked_snapshot.credits = Some(CreditsSnapshot {";
      Act "blocked_snapshot.spend_control_reached = Some(true);";
      Check "assert_eq!(chat.codex_spend_control_reached, Some(true));";
      Setup "let mut recovered_snapshot = snapshot(/*percent*/ 95.0);";
      Act "has_credits: true, unlimited: false, balance: None, });";
      Check "assert_eq!(chat.codex_spend_control_reached, Some(false));";
      Check "assert_eq!( chat.codex_rate_limit_reached_type, \
       Some(RateLimitReachedType::WorkspaceMemberUsageLimitReached) );" ]

(* src/chatwidget/tests/status_and_layout.rs:2282 *)
let rolling_credits_preserve_depleted_workspace_error_routing () =
  scenario
    [ Setup "let (mut chat, mut rx, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "blocked_snapshot.rate_limit_reached_type = \
       Some(RateLimitReachedType::WorkspaceMemberCreditsDepleted);";
      Act "rolling_snapshot.credits = Some(CreditsSnapshot {";
      Act "rolling_snapshot.spend_control_reached = Some(false);";
      Check "assert!(!drain_insert_history(&mut rx).is_empty());";
      Check "assert_eq!( chat.codex_rate_limit_reached_type, \
       Some(RateLimitReachedType::WorkspaceMemberCreditsDepleted) );";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!( popup.contains(\"Ask your workspace owner to add \
       more\"), \"popup: {popup}\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:2322 *)
let rate_limit_usage_warnings_clear_workspace_limit_from_authoritative_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "blocked_snapshot.credits = Some(CreditsSnapshot {";
      Act "blocked_snapshot.rate_limit_reached_type = \
       Some(RateLimitReachedType::WorkspaceMemberUsageLimitReached);";
      Setup "let mut recovered_snapshot = snapshot(/*percent*/ 0.0);";
      Act "has_credits: true, unlimited: false, balance: None, });";
      Check "assert!( drain_insert_history(&mut rx).is_empty(), \"an \
       authoritative recovery should prevent sparse updates from \
       restoring a stale limit\" );";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Idle ));";
      Check "assert_eq!(chat.codex_rate_limit_reached_type, None);" ]

(* src/chatwidget/tests/status_and_layout.rs:2357 *)
let rate_limit_switch_prompt_shows_once_per_session () =
  scenario
    [ Setup "let (mut chat, _, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 90.0)));";
      Check "assert!( chat.rate_limit_warnings.primary_index >= 1, \"warnings \
       not emitted\" );";
      Act "chat.maybe_show_pending_rate_limit_prompt();";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Shown ));";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 95.0)));";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Shown ));" ]

(* src/chatwidget/tests/status_and_layout.rs:2380 *)
let account_update_clears_derived_usage_limit_state_and_prompt () =
  scenario
    [ Setup "let (mut chat, _, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let mut limits = snapshot(/*percent*/ 95.0);";
      Act "limits.rate_limit_reached_type = \
       Some(RateLimitReachedType::WorkspaceMemberUsageLimitReached);";
      Act "limits.spend_control_reached = Some(true);";
      Check "assert!(chat.rate_limit_warnings.primary_index > 0);";
      Act "chat.update_account_state( /*status_account_display*/ None, \
       /*plan_type*/ None, /*has_chatgpt_account*/ true, \
       /*has_codex_backend_auth*/ true, );";
      Check "assert_eq!(chat.rate_limit_warnings.secondary_index, 0);";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/status_and_layout.rs:2416 *)
let rate_limit_switch_prompt_respects_hidden_notice () =
  scenario
    [ Setup "let (mut chat, _, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "chat.local_settings.notices.hide_rate_limit_model_nudge = \
       Some(true);";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 95.0)));";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Idle ));" ]

(* src/chatwidget/tests/status_and_layout.rs:2430 *)
let rate_limit_switch_prompt_defers_until_task_complete () =
  scenario
    [ Setup "let (mut chat, _, _) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 90.0)));";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Pending ));";
      Act "chat.bottom_pane.set_task_running(/*running*/ false);";
      Act "chat.maybe_show_pending_rate_limit_prompt();";
      Check "assert!(matches!( chat.rate_limit_switch_prompt, \
       RateLimitSwitchPromptState::Shown ));" ]

(* src/chatwidget/tests/status_and_layout.rs:2450 *)
let rate_limit_switch_prompt_popup_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 92.0)));";
      Act "chat.maybe_show_pending_rate_limit_prompt();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"rate_limit_switch_prompt_popup\", \
       popup);" ]

(* src/chatwidget/tests/status_and_layout.rs:2462 *)
let workspace_member_credits_depleted_prompts_and_sends_credits () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut limits = snapshot(/*percent*/ 100.0);";
      Act "limits.rate_limit_reached_type = \
       Some(RateLimitReachedType::WorkspaceMemberCreditsDepleted);";
      Act "chat.on_rate_limit_snapshot(Some(limits));";
      Act "chat.on_rate_limit_error( RateLimitErrorKind::Generic, \"Usage \
       limit reached.\".to_string(), );";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 90);";
      Snapshot "assert_chatwidget_snapshot!(\"workspace_member_credits_depleted_prompt\", \
       popup);";
      Setup "let event = next_send_add_credits_nudge_email_event(&mut rx);";
      Check "assert_eq!(event, AddCreditsNudgeCreditType::Credits);" ]

(* src/chatwidget/tests/status_and_layout.rs:2481 *)
let workspace_member_usage_limit_prompts_and_sends_usage_limit () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut limits = snapshot(/*percent*/ 100.0);";
      Act "limits.rate_limit_reached_type = \
       Some(RateLimitReachedType::WorkspaceMemberUsageLimitReached);";
      Setup "let popup = \
       crate::test_support::HIDE_USAGE_LIMIT_WARNINGS.sync_scope((), || \
       {";
      Act "chat.on_rate_limit_snapshot(Some(limits));";
      Act "chat.on_rate_limit_error( RateLimitErrorKind::UsageLimit, \
       \"Usage limit reached.\".to_string(), );";
      Snapshot "assert_chatwidget_snapshot!(\"workspace_member_usage_limit_prompt\", \
       popup);";
      Setup "let event = next_send_add_credits_nudge_email_event(&mut rx);";
      Check "assert_eq!(event, AddCreditsNudgeCreditType::UsageLimit);" ]

(* src/chatwidget/tests/status_and_layout.rs:2501 *)
let sparse_rate_limit_snapshot_preserves_member_limit_type_for_error_prompt () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut usage_limits = snapshot(/*percent*/ 100.0);";
      Act "usage_limits.rate_limit_reached_type = \
       Some(RateLimitReachedType::WorkspaceMemberUsageLimitReached);";
      Act "chat.on_rate_limit_snapshot(Some(usage_limits));";
      Act "rolling_limits.rate_limit_reached_type = None;";
      Act "chat.on_rate_limit_error( RateLimitErrorKind::UsageLimit, \
       \"Usage limit reached.\".to_string(), );";
      Check "assert!( popup.contains(\"Request a limit increase from your \
       owner\"), \"popup: {popup}\" );";
      Setup "let event = next_send_add_credits_nudge_email_event(&mut rx);";
      Check "assert_eq!(event, AddCreditsNudgeCreditType::UsageLimit);" ]

(* src/chatwidget/tests/status_and_layout.rs:2528 *)
let usage_limit_error_remaps_stale_member_credits_state_to_usage_limit_prompt () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut limits = snapshot(/*percent*/ 100.0);";
      Act "limits.rate_limit_reached_type = \
       Some(RateLimitReachedType::WorkspaceMemberCreditsDepleted);";
      Act "chat.on_rate_limit_snapshot(Some(limits));";
      Act "chat.on_rate_limit_error( RateLimitErrorKind::UsageLimit, \
       \"Usage limit reached.\".to_string(), );";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!( popup.contains(\"Request a limit increase from your \
       owner\"), \"popup: {popup}\" );";
      Setup "let event = next_send_add_credits_nudge_email_event(&mut rx);";
      Check "assert_eq!(event, AddCreditsNudgeCreditType::UsageLimit);" ]

(* src/chatwidget/tests/status_and_layout.rs:2550 *)
let workspace_owner_limit_states_do_not_prompt_for_owner_nudge () =
  scenario
    [ Setup "for (limit_type, error_kind) in [ ( \
       RateLimitReachedType::WorkspaceOwnerCreditsDepleted, \
       RateLimitErrorKind::Generic, ), ( ...";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut limits = snapshot(/*percent*/ 100.0);";
      Act "limits.rate_limit_reached_type = Some(limit_type);";
      Act "chat.on_rate_limit_snapshot(Some(limits));";
      Act "chat.on_rate_limit_error(error_kind, \"Usage limit \
       reached.\".to_string());";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 90);";
      Check "assert!(!popup.contains(\"workspace owner\"));";
      Check "assert_no_owner_nudge_or_rate_limit_refresh(&mut rx);" ]

(* src/chatwidget/tests/status_and_layout.rs:2578 *)
let workspace_owner_limit_states_render_state_specific_messages () =
  scenario
    [ Setup "let cases = [ ( \
       RateLimitReachedType::WorkspaceOwnerCreditsDepleted, \
       RateLimitErrorKind::Generic, \"You're out of credits. Your \
       workspace is out of ...";
      Setup "let mut rendered_cases = Vec::new();";
      Setup "for (limit_type, error_kind, expected) in cases {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut limits = snapshot(/*percent*/ 100.0);";
      Act "limits.rate_limit_reached_type = Some(limit_type);";
      Setup "let rendered = drain_insert_history(&mut rx) .into_iter() \
       .map(|lines| lines_to_single_string(&lines)) \
       .collect::<String>();";
      Check "assert!(rendered.contains(expected), \"rendered: {rendered}\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"workspace_owner_limit_state_messages\", \
       rendered_cases.join(\"\\n---\\n\") );" ]

(* src/chatwidget/tests/status_and_layout.rs:2615 *)
let gateway_spend_limit_keeps_guidance_despite_stale_workspace_state () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut limits = snapshot(/*percent*/ 100.0);";
      Act "limits.rate_limit_reached_type = \
       Some(RateLimitReachedType::WorkspaceOwnerUsageLimitReached);";
      Act "chat.on_rate_limit_snapshot(Some(limits));";
      Act "handle_error( &mut chat, \"Ask in \\x1b[31m#ai-access\\x1b[0m or \
       visit https://example.com/budget?team=a&b=2\\nThen request \
       access.\", ...";
      Check "let mut terminal = Terminal::new(TestBackend::new(/*width*/ 80, \
       /*height*/ 2)).expect(\"terminal\");";
      Act "while let Ok(event) = rx.try_recv() {";
      Check "terminal .draw(|frame| cell.render(frame.area(), \
       frame.buffer_mut())) .expect(\"render gateway error\");";
      Snapshot "insta::assert_snapshot!(terminal.backend().to_string(), @r#\" \
       \"■ Ask in #ai-access or visit \
       https://example.com/budget?team=a&b=2 \" \"Then request ..." ]

(* src/chatwidget/tests/status_and_layout.rs:2643 *)
let academic_researchers_usage_limit_renders_admin_guidance () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let error = codex_protocol::error::UsageLimitReachedError {";
      Act "plan_type: Some(codex_protocol::auth::PlanType::Known( \
       codex_protocol::auth::KnownPlan::Sci, )), resets_at: None, \
       limit_window_minutes: None, ...";
      Act "chat.on_rate_limit_error(RateLimitErrorKind::UsageLimit, \
       error.to_string());";
      Snapshot "insta::assert_snapshot!( drain_insert_history(&mut rx) \
       .into_iter() .map(|lines| lines_to_single_string(&lines)) \
       .collect::<String>(), @\"■ You’ve ..." ]

(* src/chatwidget/tests/status_and_layout.rs:2666 *)
let missing_rate_limit_reached_type_does_not_prompt_or_refresh () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 100.0)));";
      Act "chat.on_rate_limit_error( RateLimitErrorKind::UsageLimit, \
       \"Usage limit reached.\".to_string(), );";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 90);";
      Check "assert!(!popup.contains(\"workspace owner\"));";
      Check "assert_no_owner_nudge_or_rate_limit_refresh(&mut rx);" ]

(* src/chatwidget/tests/status_and_layout.rs:2680 *)
let workspace_owner_nudge_default_no_dismisses_without_sending () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut limits = snapshot(/*percent*/ 100.0);";
      Act "limits.rate_limit_reached_type = \
       Some(RateLimitReachedType::WorkspaceMemberCreditsDepleted);";
      Act "chat.on_rate_limit_snapshot(Some(limits));";
      Act "chat.on_rate_limit_error( RateLimitErrorKind::Generic, \"Usage \
       limit reached.\".to_string(), );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_no_owner_nudge_or_rate_limit_refresh(&mut rx);" ]

(* src/chatwidget/tests/status_and_layout.rs:2696 *)
let workspace_owner_nudge_reappears_after_dismissing_no () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut limits = snapshot(/*percent*/ 100.0);";
      Act "limits.rate_limit_reached_type = \
       Some(RateLimitReachedType::WorkspaceMemberUsageLimitReached);";
      Act "chat.on_rate_limit_snapshot(Some(limits));";
      Act "chat.on_rate_limit_error( RateLimitErrorKind::UsageLimit, \
       \"Usage limit reached.\".to_string(), );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_no_owner_nudge_or_rate_limit_refresh(&mut rx);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!( popup.contains(\"Request a limit increase from your \
       owner\"), \"popup: {popup}\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:2721 *)
let workspace_owner_credits_nudge_completion_renders_feedback () =
  scenario
    [ Setup "let cases = [ ( Ok(AddCreditsNudgeEmailStatus::Sent), \
       \"Workspace owner notified.\", ), ( \
       Ok(AddCreditsNudgeEmailStatus::CooldownActive), \"Workspace ...";
      Setup "let mut rendered_cases = Vec::new();";
      Setup "for (result, expected) in cases {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Check "let request_id = chat \
       .start_add_credits_nudge_email_request(AddCreditsNudgeCreditType::Credits) \
       .expect(\"start notification\");";
      Act "chat.finish_add_credits_nudge_email_request(request_id, result);";
      Setup "let rendered = drain_insert_history(&mut rx) .into_iter() \
       .map(|lines| lines_to_single_string(&lines)) \
       .collect::<String>();";
      Check "assert!(rendered.contains(expected), \"rendered: {rendered}\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"workspace_owner_credits_nudge_completion_feedback\", \
       rendered_cases.join(\"\\n---\\n\") );" ]

(* src/chatwidget/tests/status_and_layout.rs:2759 *)
let workspace_owner_usage_limit_nudge_completion_renders_feedback () =
  scenario
    [ Setup "let cases = [ ( Ok(AddCreditsNudgeEmailStatus::Sent), \"Limit \
       increase requested.\", ), ( \
       Ok(AddCreditsNudgeEmailStatus::CooldownActive), \"A limit ...";
      Setup "let mut rendered_cases = Vec::new();";
      Setup "for (result, expected) in cases {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Check "let request_id = chat \
       .start_add_credits_nudge_email_request(AddCreditsNudgeCreditType::UsageLimit) \
       .expect(\"start notification\");";
      Setup "let rendered = drain_insert_history(&mut rx) .into_iter() \
       .map(|lines| lines_to_single_string(&lines)) \
       .collect::<String>();";
      Check "assert!(rendered.contains(expected), \"rendered: {rendered}\");";
      Check "assert!( \
       chat.start_add_credits_nudge_email_request(AddCreditsNudgeCreditType::Credits) \
       .is_some() );";
      Snapshot "assert_chatwidget_snapshot!( \
       \"workspace_owner_usage_limit_nudge_completion_feedback\", \
       rendered_cases.join(\"\\n---\\n\") );" ]

(* src/chatwidget/tests/status_and_layout.rs:2804 *)
let next_send_add_credits_nudge_email_event () =
  scenario
    [ Act "while let Ok(event) = rx.try_recv() {";
      Act "if let AppEvent::SendAddCreditsNudgeEmail { credit_type } = \
       event {";
      Act "return credit_type;";
      Check "panic!(\"expected SendAddCreditsNudgeEmail app event\");" ]

(* src/chatwidget/tests/status_and_layout.rs:2815 *)
let assert_no_owner_nudge_or_rate_limit_refresh () =
  scenario
    [ Act "while let Ok(event) = rx.try_recv() {";
      Check "assert!( !matches!( event, AppEvent::SendAddCreditsNudgeEmail { \
       .. } | AppEvent::RefreshRateLimits { .. }";
      Act "), \"unexpected event: {event:?}\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:2830 *)
let streaming_final_answer_keeps_task_running_state () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "start_agent_message(&mut chat, \"\", \
       Some(MessagePhase::FinalAnswer));";
      Act "chat.on_commit_tick();";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Setup "let narrow = hook_status_frame(&chat, /*width*/ 26);";
      Snapshot "assert_chatwidget_snapshot!(\"streaming_final_answer_narrow\", \
       narrow);";
      Check "assert_eq!( \
       chat.input_queue.queued_user_messages.front().unwrap().text, \
       \"queued submission\" );";
      Check "assert!(!chat.bottom_pane.quit_shortcut_hint_visible());" ]

(* src/chatwidget/tests/status_and_layout.rs:2866 *)
let single_line_answer_keeps_working_until_turn_completion_snapshot () =
  scenario
    [ Setup "for (phase, snapshot) in [ ( MessagePhase::FinalAnswer, \
       \"single_line_final_answer_after_turn_completion\", ), ( \
       MessagePhase::PartialAnswer, ...";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "complete_user_message(&mut chat, \"user-1\", \"count to 1\");";
      Check "assert!(chat.bottom_pane.is_task_running());";
      Act "if final_answer {";
      Check "assert!(!chat.bottom_pane.status_indicator_visible());";
      Setup "for lines in history {";
      Check "terminal .draw(|frame| chat.render(frame.area(), \
       frame.buffer_mut())) .expect(\"draw final answer\");";
      Snapshot "assert_chatwidget_snapshot!( snapshot, \
       normalize_snapshot_paths(terminal.backend().vt100().screen().contents()) \
       );" ]

(* src/chatwidget/tests/status_and_layout.rs:2919 *)
let ctrl_c_interrupt_pauses_active_goal_turn () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = start_active_goal_turn(&mut chat);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), \
       KeyModifiers::CONTROL));";
      Act "next_interrupt_op(&mut op_rx);";
      Check "assert_goal_paused_event(&mut rx, thread_id);" ]

(* src/chatwidget/tests/status_and_layout.rs:2930 *)
let program_status_stays_working_when_input_acknowledges_an_active_goal () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = start_active_goal_turn(&mut chat);";
      Setup "let mut statuses = vec![chat.desired_program_status()];";
      Act "chat.on_task_complete( /*last_agent_message*/ None, \
       /*completion*/ None, /*from_replay*/ false, );";
      Act "statuses.push(chat.desired_program_status());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('x'), \
       KeyModifiers::NONE));";
      Act "statuses.push(chat.desired_program_status());";
      Act "statuses.push(chat.desired_program_status());";
      Check "assert_eq!( statuses, [ ProgramStatus::Working, \
       ProgramStatus::Working, ProgramStatus::Working, \
       ProgramStatus::Done, ProgramStatus::Idle, ] );" ]

(* src/chatwidget/tests/status_and_layout.rs:2961 *)
let esc_interrupt_pauses_active_goal_turn () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_welcome_banner = false;";
      Setup "let thread_id = start_active_goal_turn(&mut chat);";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::CodexOp(Op::Interrupt)));";
      Act "update_thread_goal(&mut chat, thread_id, \
       AppThreadGoalStatus::Paused);";
      Check "let mut terminal = \
       ratatui::Terminal::new(TestBackend::new(width, \
       height)).expect(\"terminal\");";
      Check "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw goal paused footer\");";
      Setup "let snapshot = normalized_backend_snapshot(terminal.backend());";
      Snapshot "assert_chatwidget_snapshot!(\"esc_interrupt_goal_paused_footer\", \
       snapshot);" ]

(* src/chatwidget/tests/status_and_layout.rs:2983 *)
let request_user_input_interrupt_pauses_active_goal_turn () =
  scenario
    [ Setup "for key_event in [ KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE), KeyEvent::new(KeyCode::Char('c'), \
       KeyModifiers::CONTROL), ] {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = start_active_goal_turn(&mut chat);";
      Act "chat.handle_request_user_input_now(crate::bottom_pane::UserInputRequest \
       {";
      Act "request_id: \
       codex_app_server_protocol::RequestId::String(\"call-1\".to_string()), \
       thread_id, questions: Vec::new(), is_blocking: true, });";
      Act "chat.handle_key_event(key_event);";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::CodexOp(Op::Interrupt)));";
      Check "assert_goal_paused_event(&mut rx, thread_id);" ]

(* src/chatwidget/tests/status_and_layout.rs:3004 *)
let start_active_goal_turn () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Act "chat.thread_id = Some(thread_id);";
      Act "update_thread_goal(chat, thread_id, \
       AppThreadGoalStatus::Active);";
      Act "chat.on_task_started();";
      Act "thread_id" ]

(* src/chatwidget/tests/status_and_layout.rs:3013 *)
let update_thread_goal () =
  scenario
    [ Setup "let mut goal = test_thread_goal( status, /*token_budget*/ \
       Some(50_000), /*tokens_used*/ 40_000, );";
      Setup "let thread_id = thread_id.to_string();";
      Act "goal.thread_id = thread_id.clone();";
      Act "chat.handle_server_notification( \
       ServerNotification::ThreadGoalUpdated( \
       codex_app_server_protocol::ThreadGoalUpdatedNotification {";
      Act "thread_id, turn_id: None, goal, },";
      Act "), /*replay_kind*/ None, );" ]

(* src/chatwidget/tests/status_and_layout.rs:3037 *)
let assert_goal_paused_event () =
  scenario
    [ Check "assert_matches!( rx.try_recv(), Ok(AppEvent::SetThreadGoalStatus \
       {";
      Act "thread_id: event_thread_id, status: AppThreadGoalStatus::Paused, \
       }) if event_thread_id == thread_id );" ]

(* src/chatwidget/tests/status_and_layout.rs:3051 *)
let unphased_stream_keeps_activity_visible_until_turn_completion () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "handle_agent_message_delta(&mut chat, whitespace);";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Check "assert!(chat.bottom_pane.status_indicator_visible());";
      Setup "let footer = |chat: &ChatWidget, width| {";
      Snapshot "assert_chatwidget_snapshot!(\"streaming_interrupt_hint\", \
       hints.join(\"\\n\"));";
      Snapshot "assert_chatwidget_snapshot!( \"paused_unphased_message\", \
       hook_status_frame(&chat, /*width*/ 60) );";
      Check "assert!(!chat.bottom_pane.status_indicator_visible());" ]

(* src/chatwidget/tests/status_and_layout.rs:3117 *)
let stop_hook_retry_restores_working_after_final_answer () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "id: \"prompt-1\".into(), fragments: \
       vec![codex_app_server_protocol::HookPromptFragment {";
      Act "/*started_at_ms*/ None, /*completed_at_ms*/ 0, ));";
      Snapshot "assert_chatwidget_snapshot!( \"stop_hook_retry_working\", \
       hook_status_frame(&chat, /*width*/ 60) );";
      Setup "let replay = ReplayKind::ThreadSnapshot;";
      Check "assert!(!chat.bottom_pane.status_indicator_visible());";
      Check "assert!(chat.bottom_pane.status_indicator_visible());";
      Check "assert!(!chat.bottom_pane.status_indicator_visible());" ]

(* src/chatwidget/tests/status_and_layout.rs:3155 *)
let final_answer_completion_restores_status_indicator_for_pending_steer () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Check "assert_eq!(chat.bottom_pane.status_indicator_visible(), true);";
      Act "chat.on_commit_tick();";
      Act "chat.on_agent_message_delta(\"Long output line \
       2\\n\".to_string());";
      Act "drain_insert_history(&mut rx);";
      Setup "let items = match next_submit_op(&mut op_rx) {";
      Check "assert_eq!( items, vec![UserInput::Text {";
      Check "assert_eq!(chat.bottom_pane.is_task_running(), true);" ]

(* src/chatwidget/tests/status_and_layout.rs:3214 *)
let streaming_status_frame () =
  scenario
    [ Setup "let tip = with_tip.then(|| crate::turn_tip::TurnTip {";
      Act "line: Line::from(\" └ Tip: Try /help.\").into(), rendered: \
       Default::default(), });";
      Act "if let Some(row) = chat.bottom_pane.status_widget_mut() {";
      Act "row.prepare_frame(now);";
      Setup "let view = chat.as_renderable_with_options( \
       crate::bottom_pane::ComposerRenderOptions {";
      Act "working_tip: tip.as_ref(), ..Default::default() },";
      Act "/*backdrop_right_inset*/ 0, std::iter::empty(), );";
      Setup "let mut terminal = Terminal::new(TestBackend::new(width, \
       view.desired_height(width))).unwrap();";
      Act "normalized_backend_snapshot(terminal.backend())" ]

(* src/chatwidget/tests/status_and_layout.rs:3239 *)
let commentary_keeps_working_through_next_command () =
  scenario
    [ Setup "for with_tip in [false, true] {";
      Setup "for (initial, phase) in [ (\"\", None), (\"Checking\", None), \
       (\"\", Some(MessagePhase::Commentary)), (\"Checking\", \
       Some(MessagePhase::Commentary)), ] {";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.bottom_pane \
       .reset_status_timer(Duration::from_secs(/*secs*/ 49));";
      Check "assert!( frame.contains(\"Working (49s • esc to interrupt)\"), \
       \"{frame}\" );";
      Act "frame };";
      Check "assert!( lines_to_single_string(&drain_insert_history(&mut \
       rx).concat()) .contains(\"Checking files.\") );";
      Setup "let more = \"Checking the rest.\\n\";";
      Check "assert!(!chat.bottom_pane.status_indicator_visible());" ]

(* src/chatwidget/tests/status_and_layout.rs:3314 *)
let long_answer_keeps_working_until_turn_completion () =
  scenario
    [ Setup "for with_tip in [false, true] {";
      Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Setup "let now = Instant::now();";
      Setup "let frame = streaming_status_frame(&mut chat, now, with_tip);";
      Check "assert!(frame.contains(\"Working\"), \"{frame}\");";
      Check "assert_eq!(frame.matches(\"esc to interrupt\").count(), 1);";
      Act "handle_turn_completed(&mut chat, \"turn-1\", /*duration_ms*/ \
       None);";
      Check "assert!(!streaming_status_frame(&mut chat, now, \
       with_tip).contains(\"to interrupt\"));" ]

(* src/chatwidget/tests/status_and_layout.rs:3341 *)
let final_answer_phase_after_queue_drain_keeps_working () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "handle_agent_message_delta(&mut chat, \"Done.\\n\");";
      Act "chat.on_commit_tick();";
      Check "assert!(!drain_insert_history(&mut rx).is_empty());";
      Check "assert!(chat.stream_controllers_idle());";
      Check "assert!(chat.bottom_pane.status_indicator_visible());";
      Act "chat.on_commit_tick();";
      Check "assert!(chat.bottom_pane.is_task_running());" ]

(* src/chatwidget/tests/status_and_layout.rs:3358 *)
let ui_snapshots_small_heights_idle () =
  scenario
    [ Setup "let (chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "for h in [1u16, 2, 3] {";
      Setup "let name = format!(\"chat_small_idle_h{h}\");";
      Check "let mut terminal = Terminal::new(TestBackend::new(40, \
       h)).expect(\"create terminal\");";
      Check "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw chat idle\");";
      Snapshot "assert_chatwidget_snapshot!(name, \
       normalized_backend_snapshot(terminal.backend()));" ]

(* src/chatwidget/tests/status_and_layout.rs:3374 *)
let ui_small_heights_hide_running_state () =
  scenario
    [ Setup "let (idle_chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "handle_agent_reasoning_delta(&mut chat, \"**Thinking**\");";
      Setup "for h in [1u16, 2, 3] {";
      Check "let mut idle_terminal = Terminal::new(TestBackend::new(40, \
       h)).expect(\"create idle terminal\");";
      Check "idle_terminal .draw(|f| idle_chat.render(f.area(), \
       f.buffer_mut())) .expect(\"draw idle chat\");";
      Check "let mut terminal = Terminal::new(TestBackend::new(40, \
       h)).expect(\"create terminal\");";
      Check "assert_eq!( normalized_backend_snapshot(terminal.backend()), \
       normalized_backend_snapshot(idle_terminal.backend()), );" ]

(* src/chatwidget/tests/status_and_layout.rs:3400 *)
let ambient_pet_stays_hidden_until_a_pet_is_selected () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_pet_image_support_for_tests(crate::pets::PetImageSupport::Supported( \
       crate::pets::ImageProtocol::Kitty, ));";
      Check "assert!(chat.ambient_pet.is_none());";
      Act "crate::pets::write_test_pack(&chat.config.codex_home);";
      Act "chat.set_tui_pet(Some(\"codex\".to_string()));";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 60, /*height*/ \
       20, );";
      Check "assert_eq!(draw.columns, 9);";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Check "assert_eq!( \
       draw_with_status.y.saturating_add(draw_with_status.rows), \
       area.bottom().saturating_sub(/*rhs*/ 1) );" ]

(* src/chatwidget/tests/status_and_layout.rs:3441 *)
let ambient_pet_screen_bottom_anchor_uses_terminal_bottom () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_test_ambient_pet(&mut chat);";
      Setup "let terminal_area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
       /*height*/ 24, );";
      Setup "let composer_bottom_y = 20;";
      Check "let default_draw = chat .ambient_pet_draw( terminal_area, \
       composer_bottom_y, /*shortcut_hud_area*/ None, ) \
       .expect(\"composer-anchored pet draw ...";
      Check "assert_eq!(default_draw.y, 14);";
      Act "chat.local_settings.tui.pet_anchor = TuiPetAnchor::ScreenBottom;";
      Check "let screen_bottom_draw = chat .ambient_pet_draw( terminal_area, \
       composer_bottom_y, /*shortcut_hud_area*/ None, ) \
       .expect(\"screen-bottom anchored ...";
      Check "assert_eq!(screen_bottom_draw.y, 18);" ]

(* src/chatwidget/tests/status_and_layout.rs:3474 *)
let ambient_pet_can_be_disabled () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_tui_pet(Some(crate::pets::DISABLED_PET_ID.to_string()));";
      Check "assert!(chat.ambient_pet.is_none());" ]

(* src/chatwidget/tests/status_and_layout.rs:3483 *)
let added_history_uses_pet_adjusted_terminal_width () =
  scenario
    [ Act "impl HistoryCell for WidthCell {";
      Act "fn display_lines(&self, width: u16) -> Vec<Line<'static>> {";
      Act "if width == u16::MAX {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Check "assert_eq!(width.load(std::sync::atomic::Ordering::Relaxed), \
       69);";
      Setup "for lines in drain_insert_history(&mut rx) {";
      Check "crate::insert_history::insert_history_lines(&mut terminal, \
       lines) .expect(\"insert history lines\");";
      Snapshot "insta::assert_snapshot!(terminal.backend().vt100().screen().contents().trim(), \
       @r\" active response width-sensitive history \");";
      Check "assert_eq!(width.load(std::sync::atomic::Ordering::Relaxed), 0);" ]

(* src/chatwidget/tests/status_and_layout.rs:3485: struct WidthCell(std::sync::Arc<std::sync::atomic::AtomicU16>); *)
type width_cell = { recorded_width : int ref }
let make_width_cell ~recorded_width = { recorded_width }

(* src/chatwidget/tests/status_and_layout.rs:3538 *)
let ambient_pet_reserves_history_wrap_width () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_test_ambient_pet(&mut chat);";
      Check "assert_eq!(chat.history_wrap_width(/*width*/ 80), 69);";
      Act "chat.set_tui_pet(Some(crate::pets::DISABLED_PET_ID.to_string()));";
      Check "assert_eq!(chat.history_wrap_width(/*width*/ 80), 80);" ]

(* src/chatwidget/tests/status_and_layout.rs:3551 *)
let ambient_pet_reduces_stream_width_and_composer_text_width () =
  scenario
    [ Setup "let (mut with_pet, _with_pet_rx, _with_pet_op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_test_ambient_pet(&mut with_pet);";
      Act "with_pet.last_rendered_width.set(Some(80));";
      Act "disabled.set_tui_pet(Some(crate::pets::DISABLED_PET_ID.to_string()));";
      Check "assert_eq!( stream_width_with_pet, \
       crate::width::usable_content_width(/*total_width*/ 69, \
       /*reserved_cols*/ 2) );";
      Setup "let draft = \"Minim commodo esse elit Lorem exercitation elit \
       ipsum proident labore. Esse culpa aliqua\" .to_string();";
      Act "disabled .bottom_pane .set_composer_text(draft, Vec::new(), \
       Vec::new());";
      Check "let mut disabled_terminal = \
       Terminal::new(TestBackend::new(/*width*/ 80, /*height*/ \
       8)).expect(\"create terminal\");";
      Check "assert!(!row_tail_is_blank(&disabled_row, /*start_col*/ 69));" ]

let all_scenarios =
  [ finalized_voice_transcript_renders_beside_the_streamed_cell ();
    enable_test_ambient_pet ();
    take_workspace_headline_request_id ();
    token_count_none_resets_context_indicator ();
    resumed_session_hides_unknown_token_usage_until_an_update_arrives ();
    app_server_cyber_policy_error_renders_dedicated_notice ();
    daybreak_refusal_offers_enable_for_the_next_turn ();
    app_server_model_verification_renders_warning ();
    context_indicator_shows_used_tokens_when_window_unknown ();
    token_usage_update_uses_runtime_context_window ();
    status_line_git_summary_items_render_values ();
    raw_output_status_line_value_only_shows_when_enabled ();
    status_line_branch_changes_render_no_changes ();
    stale_status_line_git_summary_update_is_ignored ();
    raw_output_mode_can_change_without_inserting_notice ();
    flush_answer_stream_keeps_default_reflow_for_plain_text_tail ();
    flush_answer_stream_requests_scrollback_reflow_for_tables ();
    completed_plan_table_tail_skips_provisional_history_insert ();
    configured_pet_init ();
    managed_pets_requirement_prevents_loading_a_saved_pet ();
    configured_pet_load_is_deferred_until_after_construction ();
    rate_limit_source_requires_account_auth_or_an_attached_gateway ();
    rate_limit_warnings_emit_thresholds ();
    rate_limit_usage_warnings_early_threshold_is_scoped_and_deduplicated ();
    test_rate_limit_warnings_monthly ();
    rate_limit_duration_labels_only_render_supported_windows ();
    test_rate_limit_warnings_use_generic_fallback_labels ();
    test_rate_limit_warnings_use_secondary_fallback_for_unsupported_window ();
    status_line_uses_secondary_fallback_for_unsupported_window ();
    status_line_legacy_limit_items_prefer_matching_windows ();
    status_line_shows_secondary_non_weekly_when_primary_is_weekly ();
    status_line_five_hour_item_omits_weekly_only_limit ();
    status_line_single_monthly_primary_omits_weekly_limit_item ();
    status_line_secondary_only_non_weekly_limit_omits_primary_limit_item ();
    rate_limit_snapshot_keeps_prior_credits_when_missing_from_headers ();
    rolling_rate_limit_snapshot_preserves_prior_individual_limit ();
    rate_limit_snapshot_updates_and_retains_plan_type ();
    rate_limit_snapshots_keep_separate_entries_per_limit_id ();
    rate_limit_switch_prompt_skips_when_on_lower_cost_model ();
    hidden_usage_limit_warnings_skip_history_footer_and_model_switch ();
    hidden_usage_limit_warnings_keep_tracking_monthly_usage ();
    provider_monthly_spend_warns_once_per_threshold_and_refreshes_the_notice ();
    custom_provider_warns_from_turn_without_rate_limit_switch_prompt ();
    rate_limit_switch_prompt_skips_non_codex_limit ();
    rate_limit_usage_warnings_follow_workspace_credit_flags ();
    rate_limit_usage_warnings_show_when_authoritative_snapshot_clears_credits ();
    rate_limit_switch_prompt_clears_pending_when_workspace_credits_become_usable ();
    rate_limit_switch_prompt_clears_when_account_usage_recovers ();
    rate_limit_recovery_prompt_can_be_dismissed_manually ();
    rate_limit_switch_prompt_dismisses_shown_when_workspace_credits_become_usable ();
    rate_limit_usage_warnings_preserve_workspace_limit_for_sparse_snapshots ();
    rate_limit_usage_warnings_keep_workspace_limit_after_rolling_credits ();
    rate_limit_usage_warnings_keep_explicit_rolling_workspace_limit ();
    rate_limit_usage_warnings_keep_newly_reached_workspace_limit ();
    rate_limit_usage_warnings_preserve_and_clear_spend_control_state ();
    rolling_credits_preserve_depleted_workspace_error_routing ();
    rate_limit_usage_warnings_clear_workspace_limit_from_authoritative_snapshot ();
    rate_limit_switch_prompt_shows_once_per_session ();
    account_update_clears_derived_usage_limit_state_and_prompt ();
    rate_limit_switch_prompt_respects_hidden_notice ();
    rate_limit_switch_prompt_defers_until_task_complete ();
    rate_limit_switch_prompt_popup_snapshot ();
    workspace_member_credits_depleted_prompts_and_sends_credits ();
    workspace_member_usage_limit_prompts_and_sends_usage_limit ();
    sparse_rate_limit_snapshot_preserves_member_limit_type_for_error_prompt ();
    usage_limit_error_remaps_stale_member_credits_state_to_usage_limit_prompt ();
    workspace_owner_limit_states_do_not_prompt_for_owner_nudge ();
    workspace_owner_limit_states_render_state_specific_messages ();
    gateway_spend_limit_keeps_guidance_despite_stale_workspace_state ();
    academic_researchers_usage_limit_renders_admin_guidance ();
    missing_rate_limit_reached_type_does_not_prompt_or_refresh ();
    workspace_owner_nudge_default_no_dismisses_without_sending ();
    workspace_owner_nudge_reappears_after_dismissing_no ();
    workspace_owner_credits_nudge_completion_renders_feedback ();
    workspace_owner_usage_limit_nudge_completion_renders_feedback ();
    next_send_add_credits_nudge_email_event ();
    assert_no_owner_nudge_or_rate_limit_refresh ();
    streaming_final_answer_keeps_task_running_state ();
    single_line_answer_keeps_working_until_turn_completion_snapshot ();
    ctrl_c_interrupt_pauses_active_goal_turn ();
    program_status_stays_working_when_input_acknowledges_an_active_goal ();
    esc_interrupt_pauses_active_goal_turn ();
    request_user_input_interrupt_pauses_active_goal_turn ();
    start_active_goal_turn ();
    update_thread_goal ();
    assert_goal_paused_event ();
    unphased_stream_keeps_activity_visible_until_turn_completion ();
    stop_hook_retry_restores_working_after_final_answer ();
    final_answer_completion_restores_status_indicator_for_pending_steer ();
    streaming_status_frame ();
    commentary_keeps_working_through_next_command ();
    long_answer_keeps_working_until_turn_completion ();
    final_answer_phase_after_queue_drain_keeps_working ();
    ui_snapshots_small_heights_idle ();
    ui_small_heights_hide_running_state ();
    ambient_pet_stays_hidden_until_a_pet_is_selected ();
    ambient_pet_screen_bottom_anchor_uses_terminal_bottom ();
    ambient_pet_can_be_disabled ();
    added_history_uses_pet_adjusted_terminal_width ();
    ambient_pet_reserves_history_wrap_width ();
    ambient_pet_reduces_stream_width_and_composer_text_width () ]
