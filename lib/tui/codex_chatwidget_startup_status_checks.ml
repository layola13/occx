(* ChatWidget startup/status checks: body transcription. Upstream:
   src/chatwidget/tests/sparkle_submission_tests.rs,
   src/chatwidget/tests/startup_submission_tests.rs,
   src/chatwidget/tests/status_command_tests.rs,
   src/chatwidget/tests/status_surface_command_tests.rs,
   src/chatwidget/tests/statusline_state_tests.rs at 52baeae (42
   declarations), as ordered setup/act/check/snapshot step scenarios
   over the already-transcribed bodies: sparkle submission, startup
   submission queueing/recall, status command rendering/refresh and
   statusline state.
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

(* ---- src/chatwidget/tests/sparkle_submission_tests.rs ---- *)

(* src/chatwidget/tests/sparkle_submission_tests.rs:11 *)
let ordinary_and_prepared_image_submissions_consume_the_sparkle_before_rendering () =
  scenario
    [ Setup "let image = UserInput::Image { image: ImageReference::Inline { \
       url: \
       \"data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR4...";
      Setup "let text = \"describe\";";
      Setup "let visible = |chat: &ChatWidget| { with_test_default_colors( \
       DefaultColors { fg: (230, 216, 255), bg: (36, 27, 53), }, || { \
       render_bottom_popup(ch...";
      Act "for prepared_images in [None, Some(vec![image])] { ... }";
      Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(Some(\"gpt-6-astra\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Check "assert_ne!( \
       chat.bottom_pane.composer_draft_snapshot().sparkle_draft, \
       untouched );";
      Check "assert!(!visible(&chat));";
      Setup "let Op::UserTurn { items, .. } = next_submit_op(&mut ops) else \
       { unreachable!(\"next_submit_op only returns UserTurn\") };";
      Check "assert_eq!(items, expected_items);" ]

(* ---- src/chatwidget/tests/startup_submission_tests.rs ---- *)

(* src/chatwidget/tests/startup_submission_tests.rs:7 *)
let host_switch_snapshot_preserves_buffered_typing () =
  scenario
    [ Act "for typed in [\"x\", \"several keys\"] { ... }";
      Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane.set_disable_paste_burst(/*disabled*/ false);";
      Act "chat.insert_str(\"draft \");";
      Act "for ch in typed.chars() { ... }";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));";
      Check "assert_eq!( chat.composer_draft_snapshot().text, \
       format!(\"draft {typed}\") );" ]

(* src/chatwidget/tests/startup_submission_tests.rs:23 *)
let initial_prompt_recall_precedes_cross_session_history () =
  scenario
    [ Act "for (prompt, recalled, submit_follow_up) in [(\"/goal\", \" \
       /goal\", false), (\"CURRENT_A\", \"CURRENT_A\", true)] { ... }";
      Setup "let (mut chat, mut events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.bottom_pane .set_history_metadata(thread_id, /*log_id*/ \
       7, /*entry_count*/ 1);";
      Act "chat.initial_user_message = \
       create_initial_user_message(Some(prompt.into()), Vec::new(), \
       Vec::new());";
      Setup "let AppEvent::LookupMessageHistoryEntry { thread_id: owner, \
       log_id, offset, } = events .try_recv() .expect(\"shared \
       history lookup after current pro...";
      Check "assert_eq!((owner, log_id, offset), (thread_id, 7, 0));";
      Act "chat.bottom_pane \
       .on_history_lookup_response(HistoryLookupResponse::Entry { \
       log_id, offset, entry: Some(\"FOREIGN_X\".into()), });";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"FOREIGN_X\");" ]

(* src/chatwidget/tests/startup_submission_tests.rs:108 *)
let initial_prompt_image_preparation_preserves_recall_metadata () =
  scenario
    [ Setup "let directory = tempfile::tempdir().unwrap();";
      Setup "let path = directory.path().join(\"image.png\");";
      Act "image::RgbImage::new(/*width*/ 1, /*height*/ 1) .save(&path) \
       .unwrap();";
      Setup "let placeholder = \"[Image #1]\";";
      Act "for (input, elements, recalled_text, placeholder_start) in [ ( \
       \"describe\", Vec::new(), \"describe [Image #1]\", \"describe \
       \".len(), ), ( \"[Image #1] d...";
      Setup "let (mut chat, mut events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Check "assert_matches!( events.try_recv(), \
       Ok(AppEvent::LookupMessageHistoryEntry { offset: 0, .. }) );";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Act "tokio::time::timeout(Duration::from_secs(10), async { loop { \
       if let AppEvent::ImagesPrepared(id) = \
       events.recv().await.unwrap() { chat.on_images_pr...";
      Check "assert_matches!(next_submit_op(&mut ops), Op::UserTurn { \
       items, .. } if items.iter().any(|item| matches!(item, \
       UserInput::Image { .. })));" ]

(* src/chatwidget/tests/startup_submission_tests.rs:207 *)
let initial_prompt_queued_before_session_is_recalled_once_after_dispatch () =
  scenario
    [ Setup "let (mut chat, mut events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.initial_user_message = Some(\"CURRENT_A\".into());";
      Act "chat.submit_initial_user_message_if_pending();";
      Check "assert_no_submit_op(&mut ops);";
      Check "assert_eq!(chat.queued_user_message_texts(), \
       vec![\"CURRENT_A\"]);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.handle_key_event(KeyCode::Up.into());";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"CURRENT_A\");";
      Act "chat.handle_key_event(KeyCode::Up.into());";
      Check "assert_matches!( events.try_recv(), \
       Ok(AppEvent::LookupMessageHistoryEntry { offset: 0, .. }) );" ]

(* src/chatwidget/tests/startup_submission_tests.rs:234 *)
let rejected_initial_prompt_is_not_recorded_in_recall_history () =
  scenario
    [ Setup "let (mut chat, mut events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.bottom_pane .set_history_metadata(thread_id, /*log_id*/ \
       7, /*entry_count*/ 1);";
      Act "// A disconnected submission channel rejects the initial \
       prompt synchronously. ops.close();";
      Act "chat.initial_user_message = Some(\"CURRENT_A\".into());";
      Check "assert_no_submit_op(&mut ops);";
      Act "while events.try_recv().is_ok() {}";
      Act "chat.handle_key_event(KeyCode::Up.into());";
      Check "assert_matches!( events.try_recv(), \
       Ok(AppEvent::LookupMessageHistoryEntry { offset: 0, .. }) );" ]

(* src/chatwidget/tests/startup_submission_tests.rs:255 *)
let startup_submission_waits_for_session_and_sends_exactly_once () =
  scenario
    [ Setup "let (mut source, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "source.bottom_pane.insert_str(\"confirmed before startup\");";
      Setup "let mut draft = \
       Some(source.bottom_pane.composer_draft_snapshot());";
      Setup "let mut confirmed = true;";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.restore_startup_input_when_ready(&mut draft, &mut \
       confirmed);";
      Check "assert_matches!(next_submit_op(&mut op_rx), Op::UserTurn { \
       items, .. } if items == vec![UserInput::Text { text: \
       \"confirmed before startup\".into(), ...";
      Act "chat.restore_startup_input_when_ready(&mut draft, &mut \
       confirmed);";
      Check "assert_no_submit_op(&mut op_rx);";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"\");" ]

(* src/chatwidget/tests/startup_submission_tests.rs:291 *)
let startup_submission_escape_restores_editing_without_submitting () =
  scenario
    [ Act "for rejected_startup in [false, true] { ... }";
      Setup "let (mut source, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "source.bottom_pane.insert_str(\"keep the draft\");";
      Act "source.bottom_pane.set_composer_cursor(/*cursor*/ 4);";
      Setup "let mut draft = \
       Some(source.bottom_pane.composer_draft_snapshot());";
      Setup "let mut confirmed = true;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.restore_startup_input_when_ready(&mut draft, &mut \
       confirmed);";
      Check "assert_eq!(chat.bottom_pane.composer_draft_snapshot(), \
       before);";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/startup_submission_tests.rs:324 *)
let startup_submission_waits_for_protected_view_and_preserves_paste_provenance () =
  scenario
    [ Act "for payload in [ \" !echo hi\\n# visible tail\".to_string(), \
       \"!echo hi\\n# visible tail\".to_string(), format!(\"!echo \
       {}\", \"x\".repeat(/*n*/ 1000)), ] { ..." ]

(* src/chatwidget/tests/startup_submission_tests.rs:370 *)
let startup_submission_edit_or_disconnect_cancels_without_losing_draft () =
  scenario
    [ Act "for action in [\"edit\", \"disconnect\", \"parent-owned\", \
       \"rejected-edit-undo\"] { ... }";
      Setup "let (mut source, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "source.bottom_pane.insert_str(\"confirmed draft\");";
      Setup "let mut draft = \
       Some(source.bottom_pane.composer_draft_snapshot());";
      Setup "let mut confirmed = true;";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.restore_startup_input_when_ready(&mut draft, &mut \
       confirmed);";
      Check "assert_eq!( chat.bottom_pane.composer_text(), if action != \
       \"edit\" { \"confirmed draft\" } else { \"confirmed draft \
       edited\" } );";
      Check "assert!(chat.input_queue.startup_submission.is_none());";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/startup_submission_tests.rs:411 *)
let startup_submission_does_not_confirm_merged_destination_text () =
  scenario
    [ Setup "let (mut source, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "source.bottom_pane.insert_str(\"startup draft\");";
      Setup "let mut draft = \
       Some(source.bottom_pane.composer_draft_snapshot());";
      Setup "let mut confirmed = true;";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane.insert_str(\"existing draft\");";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.restore_startup_input_when_ready(&mut draft, &mut \
       confirmed);";
      Check "assert_eq!( chat.bottom_pane.composer_text(), \"existing \
       draft\\nstartup draft\" );";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/startup_submission_tests.rs:428 *)
let voice_shortcut_cancels_startup_submission_before_app_dispatch () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut server = \
       Box::pin(crate::start_embedded_app_server_for_picker( \
       app.chat_widget.config_ref(), )) .await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.chat_widget.bottom_pane.insert_str(\"confirmed draft\");";
      Setup "let mut draft = \
       Some(app.chat_widget.bottom_pane.composer_draft_snapshot());";
      Act "app.chat_widget .bottom_pane .set_composer_text(String::new(), \
       Vec::new(), Vec::new());";
      Check "assert!(app.chat_widget.input_queue.startup_submission.is_none());";
      Check "assert_eq!( app.chat_widget.composer_text_with_pending(), \
       \"confirmed draft\" );";
      Act "server.shutdown().await?;";
      Act "Ok(())" ]

(* src/chatwidget/tests/startup_submission_tests.rs:459 *)
let connecting_task_steers_once_after_admission () =
  scenario
    [ Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let id = ThreadId::new();";
      Act "chat.app_event_tx = chat .app_event_tx \
       .for_widget(Some(crate::backend_id::BackendId::new()));";
      Setup "let login = std::sync::Arc::new(());";
      Act "chat.cloud_task_login = std::sync::Arc::downgrade(&login);";
      Act "chat.begin_cloud_connection(id, /*thread_name*/ None);";
      Act "chat.restore_startup_input_when_ready(&mut None, &mut false);";
      Act "next_submit_op(&mut ops);";
      Act "chat.restore_startup_input_when_ready(&mut None, &mut false);";
      Check "assert_no_submit_op(&mut ops);" ]

(* src/chatwidget/tests/startup_submission_tests.rs:480 *)
let cloud_pending_submission_waits_for_destination_and_protected_input_once () =
  scenario
    [ Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let backend = crate::backend_id::BackendId::new();";
      Setup "let destination = ThreadId::new();";
      Setup "let prompt = format!(\"{}end\", \"pasted text \".repeat(400));";
      Act "chat.handle_paste(prompt.clone());";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "chat.restore_rejected_user_message(&client_user_message_id, \
       \"Rejected for this test\".into());";
      Check "assert_eq!(chat.composer_text_with_pending(), prompt);";
      Act "chat.restore_startup_input_when_ready(&mut None, &mut false);";
      Check "assert_no_submit_op(&mut ops);" ]

(* ---- src/chatwidget/tests/status_command_tests.rs ---- *)

(* src/chatwidget/tests/status_command_tests.rs:13 *)
let status_command_renders_immediately_and_refreshes_rate_limits_for_chatgpt_auth () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Setup "let rendered = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!(rendered.contains(\"Session status\"));";
      Setup "let request_id = match rx.try_recv() { \
       Ok(AppEvent::RefreshRateLimits { origin: \
       RateLimitRefreshOrigin::StatusCommand { request_id }, }) => \
       request...";
      Act "chat.finish_status_rate_limit_refresh(request_id, Vec::new());";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"data not available yet\"));" ]

(* src/chatwidget/tests/status_command_tests.rs:32 *)
let status_command_refresh_updates_cached_limits_for_future_status_outputs () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.status_account_display = \
       Some(crate::status::StatusAccountDisplay::ChatGpt { email: \
       Some(\"user@example.com\".into()), plan: \
       Some(\"Plus\".into())...";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Check "assert!(report(&chat).copy_text().contains(\"(Plus)\"));";
      Setup "let first_request_id = match rx.try_recv() { \
       Ok(AppEvent::RefreshRateLimits { origin: \
       RateLimitRefreshOrigin::StatusCommand { request_id }, }) => \
       r...";
      Setup "let mut limits = snapshot(/*percent*/ 93.0);";
      Act "limits.plan_type = Some(PlanType::Pro);";
      Act "chat.finish_status_rate_limit_refresh(request_id, \
       vec![limits]);";
      Check "assert!(render_bottom_popup(&chat, /*width*/ 80).contains(\"7% \
       left\"));" ]

(* src/chatwidget/tests/status_command_tests.rs:89 *)
let status_command_renders_immediately_without_rate_limit_refresh () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// A custom provider can use the saved API key through the \
       OpenAI auth path. chat.config.model_provider_id = \
       \"custom\".into();";
      Act "chat.config .model_providers .insert(\"custom\".into(), \
       chat.config.model_provider.clone());";
      Act "chat.status_account_display = \
       Some(StatusAccountDisplay::ApiKey);";
      Act "chat.on_rolling_rate_limit_snapshot(snapshot(/*percent*/ \
       25.0));";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Check "assert!(report(&chat).copy_text().contains(\"75% left\"));";
      Check "assert!( !std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, AppEvent::RefreshRateLimits { .. \
       })), \"non-ChatGPT sessions should..." ]

(* src/chatwidget/tests/status_command_tests.rs:110 *)
let status_command_uses_catalog_default_reasoning_when_config_empty () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.config.model_reasoning_effort = None;";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Setup "let rendered = render_bottom_popup(&chat, /*width*/ 120);";
      Check "assert!( rendered.contains(\"GPT-5.5 (reasoning medium, \
       summaries auto)\"), \"expected /status to render the catalog \
       default reasoning effort, got: {r..." ]

(* src/chatwidget/tests/status_command_tests.rs:124 *)
let status_command_renders_native_and_foreign_instruction_sources () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let (foreign_source, foreign_display) = if cfg!(windows) { ( \
       PathUri::parse(\"file:///remote/AGENTS.md\").expect(\"POSIX \
       instruction source\"), \"/remot...";
      Act "chat.instruction_source_paths = vec![ \
       PathUri::from_abs_path(&chat.config.cwd.join(\"AGENTS.md\")), \
       foreign_source, ];";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Right));";
      Setup "let rendered = render_bottom_popup(&chat, /*width*/ 120);";
      Check "assert!( rendered.contains(&format!(\"AGENTS.md, \
       {foreign_display}\")), \"expected /status to show \
       native-relative and environment-native foreign path...";
      Check "assert!( !rendered.contains(\"Agents.md <none>\"), \"expected \
       /status to avoid stale <none> when app-server provided \
       instruction sources, got: {render..." ]

(* src/chatwidget/tests/status_command_tests.rs:157 *)
let status_command_overlapping_refreshes_finish_only_the_matching_report () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Setup "let first_request_id = match rx.try_recv() { \
       Ok(AppEvent::RefreshRateLimits { origin: \
       RateLimitRefreshOrigin::StatusCommand { request_id }, }) => \
       r...";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Setup "let second = report(&chat);";
      Check "assert_eq!(before, second.copy_text());";
      Check "pretty_assertions::assert_eq!(chat.pending_status_quota.len(), \
       1);";
      Act "chat.finish_status_rate_limit_refresh(second_request_id, \
       vec![snapshot(/*percent*/ 92.0)]);";
      Check "assert!(chat.pending_status_quota.is_empty());" ]

(* src/chatwidget/tests/status_command_tests.rs:190 *)
let account_update_rejects_stale_status_rate_limit_snapshots () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Setup "let request_id = match rx.try_recv() { \
       Ok(AppEvent::RefreshRateLimits { origin: \
       RateLimitRefreshOrigin::StatusCommand { request_id }, }) => \
       request...";
      Act "chat.update_account_state( /*status_account_display*/ None, \
       /*plan_type*/ None, /*has_chatgpt_account*/ true, \
       /*has_codex_backend_auth*/ true, );";
      Act "chat.finish_status_rate_limit_refresh(request_id, \
       vec![snapshot(/*percent*/ 92.0)]);";
      Check "assert!(chat.rate_limit_snapshots_by_limit_id.is_empty());" ]

(* src/chatwidget/tests/status_command_tests.rs:211 *)
let reopened_status_gets_pending_thread_usage_without_status_line () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let thread_id = \
       ThreadId::from_string(\"019fc8ab-1fb2-7000-8000-000000000001\").expect(\"valid \
       thread id\");";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Check "assert!(rendered.contains(\"120 input (25 cached) + 50 \
       output\"));";
      Check "assert!( rendered.find(\"Limits:\") < rendered.find(\"Thread \
       usage:\"), \"account limits should appear above the thread \
       usage group: {rendered}\" );";
      Setup "let thread_usage = rendered .lines() .skip_while(|line| \
       !line.contains(\"Thread usage:\")) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Snapshot "assert_chatwidget_snapshot!(\"status_command_estimated_thread_usage\", \
       thread_usage);" ]

(* src/chatwidget/tests/status_command_tests.rs:297 *)
let status_command_omits_thread_usage_for_unsupported_plans () =
  scenario
    [ Act "for plan_type in [ Some(PlanType::Enterprise), \
       Some(PlanType::Pro), Some(PlanType::Edu), \
       Some(PlanType::SelfServeBusinessUsageBased), Some(PlanType...";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.plan_type = plan_type;";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Setup "let rendered = report(&chat).copy_text();";
      Check "assert!(!rendered.contains(\"Thread usage\"));";
      Check "assert!( !std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, AppEvent::RefreshThreadUsage { .. \
       })), \"unsupported plan {plan_typ..." ]

(* src/chatwidget/tests/status_command_tests.rs:324 *)
let status_command_stays_visible_and_updates_after_thread_usage_retry () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Check "assert!(first.upgrade().is_none());";
      Setup "let retry_request_id = match rx.try_recv() { \
       Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => \
       request_id, event => panic!(\"expected thread us...";
      Check "assert!(chat.finish_thread_usage_refresh( thread_id, \
       retry_request_id, Ok(ThreadUsageOutcome::Available(ThreadUsage \
       { native_usage_usd_micros: None...";
      Check "assert!(report(&chat).copy_text().contains(\"50 credits · \
       ~$1.82\"));" ]

(* src/chatwidget/tests/status_command_tests.rs:368 *)
let status_command_renders_credits_and_breakdowns_without_usd_estimate () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Check "assert!(rendered.contains(\"100 input (20 cached) + 40 \
       output\"));";
      Check "assert!(!rendered.contains(\"~$\"));";
      Setup "let thread_usage = rendered .lines() .skip_while(|line| \
       !line.contains(\"Thread usage:\")) .collect::<Vec<_>>() \
       .join(\"\\n\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"status_command_estimated_thread_usage_without_usd\", \
       thread_usage );" ]

(* src/chatwidget/tests/status_command_tests.rs:429 *)
let status_command_drops_stale_usd_when_updated_usage_has_only_credits () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Setup "let refreshed = report(&chat).copy_text();";
      Check "assert!(refreshed.contains(\"50 credits\"));";
      Check "assert!(!refreshed.contains(\"~$1.82\"));" ]

(* src/chatwidget/tests/status_command_tests.rs:483 *)
let status_command_requests_thread_usage_for_remote_connection_metadata () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.update_account_state( /*status_account_display*/ None, \
       Some(PlanType::Business), /*has_chatgpt_account*/ false, \
       /*has_codex_backend_auth*/ tru...";
      Act "chat.remote_connection = \
       Some(crate::status::remote_connection::RemoteConnectionStatus \
       { address: \"wss://remote.example.com\".to_string(), version: \
       ...";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::RefreshThreadUsage \
       { .. }));" ]

(* src/chatwidget/tests/status_command_tests.rs:505 *)
let status_command_requests_thread_usage_with_backend_only_authentication () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.update_account_state( /*status_account_display*/ None, \
       Some(PlanType::Business), /*has_chatgpt_account*/ false, \
       /*has_codex_backend_auth*/ tru...";
      Check "assert!(!chat.has_chatgpt_account());";
      Check "assert!(chat.has_codex_backend_auth());";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::RefreshThreadUsage \
       { .. }));" ]

(* src/chatwidget/tests/status_command_tests.rs:522 *)
let account_change_dismisses_status_during_usage_refresh () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Check "assert!(chat.active_status.upgrade().is_none());";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());";
      Check "assert!(!chat.finish_thread_usage_refresh( thread_id, \
       request_id, Ok(ThreadUsageOutcome::Available(ThreadUsage { \
       native_usage_usd_micros: None, thr...";
      Check "assert!(drain_insert_history(&mut rx).is_empty());" ]

(* src/chatwidget/tests/status_command_tests.rs:559 *)
let thread_change_dismisses_status_during_usage_refresh () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.dispatch_command(SlashCommand::Status);";
      Check "assert!(!render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Session status\"));";
      Act "drain_insert_history(&mut rx);";
      Check "assert!(!chat.finish_thread_usage_refresh( thread_id, \
       request_id, Ok(ThreadUsageOutcome::Available(ThreadUsage { \
       native_usage_usd_micros: None, thr...";
      Check "assert!(drain_insert_history(&mut rx).is_empty());" ]

(* src/chatwidget/tests/status_command_tests.rs:592 *)
let status_modal_selects_and_copies_fields_through_an_active_turn () =
  scenario
    [ Act "use crate::clipboard_copy::CopyFormat;";
      Act "use crate::clipboard_copy::CopyStatus;";
      Setup "let (mut chat, mut events, mut ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Setup "let id = \"019fc8ab-1fb2-7000-8000-000000000001\";";
      Act "chat.thread_id = Some(ThreadId::from_string(id).unwrap());";
      Act "chat.thread_name = Some(\"Investigate request \
       status\".into());";
      Act "chat.finish_clipboard( &(2, Err(\"late error\".into())), \
       /*composer_visible*/ false, );";
      Check "assert!(!render(&chat, 80).contains(\"late error\"));";
      Check "assert!(drain_insert_history(&mut events).is_empty());";
      Check "assert!(ops.try_recv().is_err());" ]

(* src/chatwidget/tests/status_command_tests.rs:705 *)
let status_modal_fits_the_tallest_tab_and_scrolls_only_in_a_short_pane () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.config.cwd = test_path_buf(\"/tmp/project\").abs();";
      Act "chat.thread_name = Some( \"Investigate why the task queue \
       pauses when a client reconnects and how to resume pending work \
       without starting duplicate ...";
      Act "chat.insert_str(\"/status\");";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Setup "let overview = render_bottom_popup(&chat, /*width*/ 32);";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Act "chat.handle_key_event(KeyCode::Esc.into());";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());";
      Check "assert!( !std::iter::from_fn(|| \
       events.try_recv().ok()).any(|event| matches!( event, \
       AppEvent::FollowTranscript | AppEvent::InsertHistoryCell(_) | \
       ..." ]

(* src/chatwidget/tests/status_command_tests.rs:754 *)
let status_modal_yields_shortcuts_to_custom_tab_keys () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "keymap.list.move_right = vec![ \
       key_hint::plain(KeyCode::Char('i')), \
       key_hint::plain(KeyCode::Char('u')), ];";
      Act "keymap.list.move_left = \
       vec![key_hint::plain(KeyCode::Char('c'))];";
      Act "keymap.list.move_down = \
       vec![key_hint::plain(KeyCode::Char('n'))];";
      Act "chat.handle_key_event(KeyCode::Char('n').into());";
      Check "assert!(render_bottom_popup(&chat, /*width*/ 80).contains(\"y \
       copy\"));";
      Act "chat.handle_key_event(KeyCode::Char('y').into());";
      Check "assert_matches!(events.try_recv(), Ok(AppEvent::CopySelection \
       { label, .. }) if label == \"Model\");" ]

(* src/chatwidget/tests/status_command_tests.rs:796 *)
let quota_selection_follows_its_bucket_and_window_when_the_report_changes () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let mut extra = snapshot(/*percent*/ 10.0);";
      Act "extra.limit_id = Some(\"extra\".into());";
      Act "chat.on_rate_limit_snapshot(Some(extra));";
      Setup "let request = uuid::Uuid::new_v4();";
      Act "chat.finish_status_rate_limit_refresh(request, vec![single]);";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(events.try_recv().is_err());";
      Check "assert!(!render_bottom_popup(&chat, /*width*/ \
       80).contains(\"enter copy\"));" ]

(* ---- src/chatwidget/tests/status_surface_command_tests.rs ---- *)

(* src/chatwidget/tests/status_surface_command_tests.rs:6 *)
let dispatch_inline () =
  scenario
    [ Act "chat.dispatch_command_with_args(command, args.to_string(), \
       Vec::new());";
      Act "std::iter::from_fn(|| events.try_recv().ok()).collect()" ]

(* src/chatwidget/tests/status_surface_command_tests.rs:16 *)
let rendered_history () =
  scenario
    [ Act "events .into_iter() .filter_map(|event| match event { \
       AppEvent::InsertHistoryCell(cell) => { \
       Some(lines_to_single_string(&cell.display_lines(/*widt..." ]

(* src/chatwidget/tests/status_surface_command_tests.rs:29 *)
let built_in_statusline_accepts_a_second_enter () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.restore_user_message_to_composer(\"/statusline\".into());";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert!( std::iter::from_fn(|| events.try_recv().ok()) \
       .any(|event| matches!(event, AppEvent::StatusLineSetup { .. \
       })) );" ]

(* src/chatwidget/tests/status_surface_command_tests.rs:41 *)
let inline_status_surface_commands_are_session_only_and_atomic () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Setup "let saved_tui = chat.config_panel_tui.clone();";
      Act "super::status_surface_previews::cache_rate_limit_snapshot(&mut \
       chat);";
      Setup "let title_events = dispatch_inline( &mut chat, &mut events, \
       SlashCommand::Title, \"model-name monthly-limit\", );";
      Check "assert_eq!( chat.local_settings.tui.terminal_title, \
       Some(vec![\"model\".into(), \"five-hour-limit\".into()]) );";
      Check "assert!(matches!( title_events.as_slice(), \
       [AppEvent::SettingsSelectionClosed] ));";
      Check "assert_eq!( ( chat.local_settings.tui.status_line.clone(), \
       chat.local_settings.tui.status_line_use_colors, ), \
       (Some(vec![\"model\".into(), \"reasoning...";
      Act "dispatch_inline(&mut chat, &mut events, SlashCommand::Title, \
       \"--clear\");";
      Act "dispatch_inline( &mut chat, &mut events, \
       SlashCommand::Statusline, \"--clear --no-colors\", );";
      Check "assert_eq!( ( chat.local_settings.tui.terminal_title.clone(), \
       chat.local_settings.tui.status_line.clone(), \
       chat.local_settings.tui.status_line_use_..." ]

(* src/chatwidget/tests/status_surface_command_tests.rs:149 *)
let session_status_surface_overrides_follow_thread_state_and_editor_saves () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "dispatch_inline( &mut chat, &mut events, SlashCommand::Title, \
       \"model reasoning\", );";
      Act "dispatch_inline( &mut chat, &mut events, \
       SlashCommand::Statusline, \"current-dir --no-colors\", );";
      Act "chat.preview_terminal_title(vec![TerminalTitleItem::AppName]);";
      Setup "let state = chat .capture_thread_input_state() \
       .expect(\"thread input state\");";
      Act "chat.cancel_terminal_title_setup();";
      Setup "let mut saved_tui = restored.local_settings.tui.clone();";
      Act "saved_tui.status_line_use_colors = true;";
      Act "restored.apply_config_preference( ConfigPreference::Toggle { \
       setting: ConfigToggle::StatusLineColors, enabled: true, }, \
       &saved_tui, );";
      Check "assert_eq!( restored.status_surface_overrides, \
       StatusSurfaceOverrides { status_line: \
       Some(vec![\"reasoning\".into()]), ..Default::default() } );" ]

(* ---- src/chatwidget/tests/statusline_state_tests.rs ---- *)

(* src/chatwidget/tests/statusline_state_tests.rs:11 *)
let statusline_state_projects_the_displayed_settings () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Setup "let id = ThreadId::new();";
      Setup "let mut session = configured_thread_session(id);";
      Act "session.model = \"gpt-5.5\".into();";
      Act "session.thread_name = Some(\"Saved carts\".into());";
      Setup "let expected_cwd = session.cwd.to_path_buf();";
      Check "assert_eq!( \
       serde_json::to_value(chat.statusline_state()).unwrap(), \
       json!({ \"account\": {\"rate_limits\": []}, \"app\": { \
       \"cli_version\": CODEX_CLI_VERSI...";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::Custom(\"default\".into())));";
      Setup "let state = \
       serde_json::to_value(chat.statusline_state()).unwrap();";
      Check "assert_eq!(state[\"thread\"][\"model\"][\"reasoning_level\"], \
       \"default\");" ]

(* src/chatwidget/tests/statusline_state_tests.rs:59 *)
let statusline_totals_use_the_reported_token_breakdown () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "chat.handle_thread_session(configured_thread_session(ThreadId::new()));";
      Setup "let mut info = helpers::make_token_info(/*total_tokens*/ 15, \
       /*context_window*/ 100_000);";
      Act "info.total_token_usage = TokenUsage { input_tokens: 110, \
       cached_input_tokens: 60, cache_write_input_tokens: 10, \
       output_tokens: 20, total_tokens: 13...";
      Act "helpers::handle_token_count(&mut chat, Some(info.clone()));";
      Setup "let state = \
       serde_json::to_value(chat.statusline_state()).unwrap();";
      Act "for (report, has_total) in [ (info, false), // The cache \
       counts exceed total input. ( helpers::make_token_info( \
       /*total_tokens*/ 100_000, /*context...";
      Act "helpers::handle_token_count(&mut chat, Some(report));";
      Setup "let state = \
       serde_json::to_value(chat.statusline_state()).unwrap();";
      Check "assert_eq!(state[\"thread\"][\"usage\"].get(\"total\").is_some(), \
       has_total);" ]

(* src/chatwidget/tests/statusline_state_tests.rs:103 *)
let statusline_context_uses_the_footer_window_and_percentage () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "chat.handle_thread_session(configured_thread_session(ThreadId::new()));";
      Act "chat.config.model_context_window = Some(80_000);";
      Act "helpers::handle_token_count(&mut chat, /*info*/ None);";
      Setup "let state = \
       serde_json::to_value(chat.statusline_state()).unwrap();";
      Check "assert_eq!( state[\"thread\"][\"usage\"][\"context\"], \
       json!({\"context_window_size\": 80_000}) );";
      Act "info.total_token_usage.total_tokens = 220_000;";
      Act "helpers::handle_token_count(&mut chat, Some(info));";
      Setup "let state = \
       serde_json::to_value(chat.statusline_state()).unwrap();";
      Check "assert_eq!( state[\"thread\"][\"usage\"][\"context\"], json!({ \
       \"context_window_size\": 100_000, \"used_tokens\": 56_000, \
       \"used_percentage\": 50 }) );" ]

let all_scenarios =
  [ ordinary_and_prepared_image_submissions_consume_the_sparkle_before_rendering ();
    host_switch_snapshot_preserves_buffered_typing ();
    initial_prompt_recall_precedes_cross_session_history ();
    initial_prompt_image_preparation_preserves_recall_metadata ();
    initial_prompt_queued_before_session_is_recalled_once_after_dispatch ();
    rejected_initial_prompt_is_not_recorded_in_recall_history ();
    startup_submission_waits_for_session_and_sends_exactly_once ();
    startup_submission_escape_restores_editing_without_submitting ();
    startup_submission_waits_for_protected_view_and_preserves_paste_provenance ();
    startup_submission_edit_or_disconnect_cancels_without_losing_draft ();
    startup_submission_does_not_confirm_merged_destination_text ();
    voice_shortcut_cancels_startup_submission_before_app_dispatch ();
    connecting_task_steers_once_after_admission ();
    cloud_pending_submission_waits_for_destination_and_protected_input_once ();
    status_command_renders_immediately_and_refreshes_rate_limits_for_chatgpt_auth ();
    status_command_refresh_updates_cached_limits_for_future_status_outputs ();
    status_command_renders_immediately_without_rate_limit_refresh ();
    status_command_uses_catalog_default_reasoning_when_config_empty ();
    status_command_renders_native_and_foreign_instruction_sources ();
    status_command_overlapping_refreshes_finish_only_the_matching_report ();
    account_update_rejects_stale_status_rate_limit_snapshots ();
    reopened_status_gets_pending_thread_usage_without_status_line ();
    status_command_omits_thread_usage_for_unsupported_plans ();
    status_command_stays_visible_and_updates_after_thread_usage_retry ();
    status_command_renders_credits_and_breakdowns_without_usd_estimate ();
    status_command_drops_stale_usd_when_updated_usage_has_only_credits ();
    status_command_requests_thread_usage_for_remote_connection_metadata ();
    status_command_requests_thread_usage_with_backend_only_authentication ();
    account_change_dismisses_status_during_usage_refresh ();
    thread_change_dismisses_status_during_usage_refresh ();
    status_modal_selects_and_copies_fields_through_an_active_turn ();
    status_modal_fits_the_tallest_tab_and_scrolls_only_in_a_short_pane ();
    status_modal_yields_shortcuts_to_custom_tab_keys ();
    quota_selection_follows_its_bucket_and_window_when_the_report_changes ();
    dispatch_inline ();
    rendered_history ();
    built_in_statusline_accepts_a_second_enter ();
    inline_status_surface_commands_are_session_only_and_atomic ();
    session_status_surface_overrides_follow_thread_state_and_editor_saves ();
    statusline_state_projects_the_displayed_settings ();
    statusline_totals_use_the_reported_token_breakdown ();
    statusline_context_uses_the_footer_window_and_percentage () ]
