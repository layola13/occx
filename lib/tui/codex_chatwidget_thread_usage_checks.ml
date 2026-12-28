(* ChatWidget thread-usage checks: body transcription. Upstream:
   src/chatwidget/thread_usage_tests.rs, src/chatwidget/transcript.rs,
   src/chatwidget/turn_lifecycle.rs at 52baeae (26 declarations), as
   ordered setup/act/check/snapshot step scenarios over the already-
   transcribed bodies: per-thread usage fetching/caching, transcript
   cell and turn-lifecycle helpers.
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

(* ---- src/chatwidget/thread_usage_tests.rs ---- *)

(* src/chatwidget/thread_usage_tests.rs:28 *)
let thread_usage_request_id () =
  scenario
    [ Act "match events.try_recv() { Ok(AppEvent::RefreshThreadUsage { \
       request_id, .. }) => request_id, event => panic!(\"expected a \
       thread usage request, got ..." ]

(* src/chatwidget/thread_usage_tests.rs:49 *)
let widget_with_pending_billing_read () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_chatgpt_account = true;";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.ensure_thread_usage_requested();";
      Setup "let request_id = thread_usage_request_id(&mut events);";
      Act "(chat, request_id)" ]

(* src/chatwidget/thread_usage_tests.rs:61 *)
let replacement_widget_rejects_a_previous_widgets_read_for_the_same_thread () =
  scenario
    [ Setup "let thread = ThreadId::new();";
      Setup "let (_, old_request) = \
       widget_with_pending_billing_read(thread).await;";
      Setup "let (mut replacement, current) = \
       widget_with_pending_billing_read(thread).await;";
      Check "assert!(!replacement.finish_thread_usage_refresh( thread, \
       old_request, Ok(ThreadUsageOutcome::Disabled) ));";
      Check "assert!(replacement.is_pending_thread_usage(thread, current));" ]

(* src/chatwidget/thread_usage_tests.rs:74 *)
let billing_prefers_a_known_quota_plan_in_either_reply_order () =
  scenario
    [ Act "for (account, quota_plan, expected) in [ (PlanType::Plus, \
       PlanType::Business, PlanType::Business), (PlanType::Unknown, \
       PlanType::Business, PlanType...";
      Act "for quota_first in [true, false] { ... }";
      Setup "let (mut chat, ..) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.status_account_display = \
       Some(crate::status::StatusAccountDisplay::ChatGpt { email: \
       None, plan: None, workspace: None, });";
      Setup "let quota = \
       serde_json::from_value(serde_json::json!({\"planType\": \
       quota_plan})).unwrap();";
      Setup "let account_read = |chat: &mut ChatWidget| { \
       chat.on_account_email_loaded( /*current_email*/ None, \
       /*current_workspace*/ None, account, ); };";
      Act "if quota_first { ... }";
      Act "chat.on_rate_limit_snapshot(Some(quota));";
      Act "account_read(&mut chat);";
      Check "assert_eq!(chat.current_plan_type(), Some(expected));" ]

(* src/chatwidget/thread_usage_tests.rs:108 *)
let pending_status_card_uses_the_corrected_plan_for_its_usage_reply () =
  scenario
    [ Setup "let mut rows = Vec::new();";
      Act "for (original_plan, corrected_plan, native_usage_usd_micros) \
       in [ (PlanType::Business, PlanType::Ent26, Some(1_800_000)), \
       (PlanType::Plus, PlanType...";
      Setup "let (mut chat, _, mut events, _) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread = ThreadId::new();";
      Act "chat.thread_id = Some(thread);";
      Act "chat.has_codex_backend_auth = true;";
      Setup "let card = render_bottom_popup(&chat, /*width*/ 90);";
      Setup "let row = card .lines() .map(str::trim) .find(|line| \
       line.starts_with(\"Thread usage:\")) .unwrap_or(\"<no thread \
       usage row>\");";
      Act "rows.push(format!(\"{original_plan:?} → {corrected_plan:?}: \
       {row}\"));";
      Snapshot "insta::assert_snapshot!(rows.join(\"\\n\"), @r\" Business → \
       Ent26: Thread usage: ~$1.80 Plus → Ent26: Thread usage: ~$1.80 \
       Unknown → HcConsumption: Thr..." ]

(* src/chatwidget/thread_usage_tests.rs:165 *)
let rolling_quota_cannot_restore_an_obsolete_billing_plan () =
  scenario
    [ Setup "let (mut chat, _, mut events, _) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread = ThreadId::new();";
      Act "chat.thread_id = Some(thread);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"estimated-thread-cost\".into()]);";
      Act "chat.status_account_display = \
       Some(crate::status::StatusAccountDisplay::ChatGpt { email: \
       None, plan: None, workspace: None, });";
      Setup "let rolling = \
       serde_json::from_value(serde_json::json!({\"planType\": \
       \"business\"})).unwrap();";
      Act "chat.on_rolling_rate_limit_snapshot(rolling);";
      Check "assert_eq!(chat.current_plan_type(), Some(PlanType::Plus));";
      Check "assert!(!chat.finish_thread_usage_refresh(thread, pending, \
       Ok(ThreadUsageOutcome::Disabled)));" ]

(* src/chatwidget/thread_usage_tests.rs:195 *)
let estimated_cost_formats_dollars_and_sub_cent_values () =
  scenario
    [ Check "assert_eq!( format_estimated_usd_micros(/*micros*/ 0), \
       Some(\"~$0.00\".to_string()) );";
      Check "assert_eq!( format_estimated_usd_micros(/*micros*/ 1), \
       Some(\"~$0.000001\".to_string()) );";
      Check "assert_eq!( format_estimated_usd_micros(/*micros*/ 400), \
       Some(\"~$0.0004\".to_string()) );";
      Check "assert_eq!( format_estimated_usd_micros(/*micros*/ 1_820_000), \
       Some(\"~$1.82\".to_string()) );";
      Check "assert_eq!( format_estimated_usd_micros(/*micros*/ 995_000), \
       Some(\"~$1.00\".to_string()) );";
      Check "assert_eq!(format_estimated_usd_micros(/*micros*/ -1), None);" ]

(* src/chatwidget/thread_usage_tests.rs:220 *)
let temporary_thread_usage_failures_have_bounded_retries () =
  scenario
    [ Setup "let (mut chat, _sender, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"estimated-thread-cost\".to_string()]);";
      Act "chat.thread_usage.retry_due_at = Some(Instant::now());";
      Act "chat.refresh_thread_usage_if_settlement_due();";
      Check "assert!(chat.thread_usage.retry_due_at.is_none());";
      Check "assert!(rx.try_recv().is_err(), \"retries must stop after the \
       bound\");" ]

(* src/chatwidget/thread_usage_tests.rs:252 *)
let status_report_survives_exhausted_billing_retries () =
  scenario
    [ Setup "let (mut chat, _sender, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"estimated-thread-cost\".to_string()]);";
      Check "assert!(first.upgrade().is_none());";
      Act "request_id = thread_usage_request_id(&mut rx);";
      Check "assert!(chat.finish_thread_usage_refresh( thread_id, \
       request_id, Ok(ThreadUsageOutcome::Available(thread_usage( \
       thread_id, /*estimated_usage_credit...";
      Check "assert!(render_bottom_popup(&chat, /*width*/ 90).contains(\"50 \
       credits · ~$2.10\"));" ]

(* src/chatwidget/thread_usage_tests.rs:297 *)
let status_report_updates_again_after_billing_settles () =
  scenario
    [ Act "for (selected_item, stale_credits_micros, stale_usd_micros) in \
       [ (\"estimated-thread-cost\", 40_000_000, 1_820_000), \
       (\"thread-credits\", 50_000_000, 1...";
      Setup "let (mut chat, _sender, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.refresh_thread_usage_if_settlement_due();";
      Setup "let request_id = thread_usage_request_id(&mut rx);";
      Check "assert!(chat.finish_thread_usage_refresh( thread_id, \
       request_id, Ok(ThreadUsageOutcome::Available(thread_usage( \
       thread_id, /*estimated_usage_credit...";
      Check "assert!(render_bottom_popup(&chat, /*width*/ 90).contains(\"50 \
       credits · ~$2.10\"));" ]

(* src/chatwidget/thread_usage_tests.rs:352 *)
let replayed_turn_completions_do_not_start_live_billing_refreshes () =
  scenario
    [ Act "for replay_kind in [ ReplayKind::ResumeInitialMessages, \
       ReplayKind::ThreadSnapshot, ] { ... }";
      Act "for (status, error) in [ (TurnStatus::Completed, None), \
       (TurnStatus::Interrupted, None), (TurnStatus::Failed, None), ( \
       TurnStatus::Failed, Some(Tur...";
      Act "misalignment: None, message: \"the replayed turn \
       failed\".to_string(), codex_error_info: \
       Some(CodexErrorInfo::ServerOverloaded), additional_details: \
       ..." ]

(* src/chatwidget/thread_usage_tests.rs:419 *)
let replayed_errors_do_not_start_live_billing_refreshes () =
  scenario
    [ Act "for replay_kind in [ ReplayKind::ResumeInitialMessages, \
       ReplayKind::ThreadSnapshot, ] { ... }";
      Setup "let (mut chat, _sender, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(PlanType::Business);";
      Check "assert!( !std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, AppEvent::RefreshThreadUsage { .. \
       })), \"{replay_kind:?} error repl...";
      Check "assert!(!chat.thread_usage.replaying_turn_completion);";
      Act "chat.handle_server_notification(notification, /*replay_kind*/ \
       None);";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, AppEvent::RefreshThreadUsage { .. \
       })), \"a later live error must sti..." ]

(* src/chatwidget/thread_usage_tests.rs:471 *)
let transient_zero_cost_preserves_fresh_credits_and_breakdowns () =
  scenario
    [ Setup "let (mut chat, _sender, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.local_settings.tui.status_line = Some(vec![ \
       \"thread-credits\".to_string(), \
       \"estimated-thread-cost\".to_string(), ]);";
      Check "assert_eq!( chat.estimated_thread_usage(), Some(&ThreadUsage { \
       estimated_usage_usd_micros: Some(1_820_000), ..fresh_usage }) \
       );";
      Check "assert_eq!( chat.status_line_text(), Some(\"50 credits · \
       ~$1.82\".to_string()) );";
      Check "assert_eq!( chat.last_terminal_title, Some(\"50 credits | \
       ~$1.82\".to_string()) );";
      Check "assert!(chat.thread_usage.settlement_refresh_due_at.is_some());" ]

(* src/chatwidget/thread_usage_tests.rs:539 *)
let transient_zero_credits_preserves_credits_only_estimates () =
  scenario
    [ Setup "let (mut chat, _sender, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"thread-credits\".to_string()]);";
      Check "assert_eq!(chat.estimated_thread_usage(), \
       Some(&previous_usage));";
      Check "assert_eq!(chat.status_line_text(), Some(\"46 \
       credits\".to_string()));";
      Check "assert_eq!(chat.last_terminal_title, Some(\"46 \
       credits\".to_string()));";
      Check "assert!(chat.thread_usage.settlement_refresh_due_at.is_some());" ]

(* src/chatwidget/thread_usage_tests.rs:590 *)
let cost_settlement_waits_for_new_or_missing_usd_estimates () =
  scenario
    [ Act "for (plan_type, previous_usd_micros, stale_usd_micros) in [ \
       (PlanType::Business, Some(1_820_000), Some(1_820_000)), \
       (PlanType::Business, None, None...";
      Setup "let (mut chat, _sender, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let [previous_usage, stale_usage, settled_usage] = [ \
       (40_000_000, previous_usd_micros), (50_000_000, \
       stale_usd_micros), (50_000_000, Some(2_100_000...";
      Setup "let previous_credits_micros = \
       previous_usage.estimated_usage_credits_micros;";
      Act "chat.thread_id = Some(thread_id);";
      Check "assert_eq!(chat.status_line_text(), \
       Some(\"~$2.10\".to_string()));";
      Check "assert_eq!(chat.thread_usage.settlement_baseline_credits_micros, \
       None);";
      Check "assert_eq!(chat.thread_usage.settlement_baseline_usd_micros, \
       None);";
      Check "assert_eq!(chat.thread_usage.settlement_refresh_due_at, None);" ]

(* src/chatwidget/thread_usage_tests.rs:671 *)
let credits_only_settlement_completes_without_usd_estimates () =
  scenario
    [ Setup "let (mut chat, _sender, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.local_settings.tui.terminal_title = \
       Some(vec![\"thread-credits\".to_string()]);";
      Check "assert_eq!(chat.last_terminal_title, Some(\"50 \
       credits\".to_string()));";
      Check "assert_eq!(chat.thread_usage.settlement_baseline_credits_micros, \
       None);";
      Check "assert_eq!(chat.thread_usage.settlement_baseline_usd_micros, \
       None);";
      Check "assert_eq!(chat.thread_usage.settlement_refresh_due_at, None);" ]

(* src/chatwidget/thread_usage_tests.rs:707 *)
let combined_billing_surfaces_wait_for_credits_and_cost () =
  scenario
    [ Act "for (status_line_item, title_item) in [ (\"thread-credits\", \
       \"estimated-thread-cost\"), (\"estimated-thread-cost\", \
       \"thread-credits\"), ] { ... }";
      Setup "let (mut chat, _sender, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(PlanType::Business);";
      Check "assert!(chat.finish_thread_usage_refresh( thread_id, \
       request_id, Ok(ThreadUsageOutcome::Available(thread_usage( \
       thread_id, /*estimated_usage_credit...";
      Check "assert_eq!(chat.thread_usage.settlement_baseline_credits_micros, \
       None);";
      Check "assert_eq!(chat.thread_usage.settlement_baseline_usd_micros, \
       None);";
      Check "assert_eq!(chat.thread_usage.settlement_refresh_due_at, None);" ]

(* src/chatwidget/thread_usage_tests.rs:764 *)
let billing_surfaces_render_for_every_supported_enterprise_plan () =
  scenario
    [ Act "for plan_type in [ PlanType::Business, \
       PlanType::EnterpriseCbpUsageBased, \
       PlanType::EnterpriseCbpAutomation, PlanType::Ent26, ] { ... }";
      Setup "let (mut chat, _sender, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(plan_type);";
      Snapshot "insta::assert_snapshot!(usage_row, @\" Thread usage: \
       ~$0.75\");";
      Act "continue;";
      Check "assert_eq!( chat.status_line_text(), Some(\"5.2 credits · \
       ~$0.21\".to_string()) );";
      Check "assert_eq!( chat.last_terminal_title, Some(\"5.2 credits | \
       ~$0.21\".to_string()) );" ]

(* src/chatwidget/thread_usage_tests.rs:837 *)
let early_draw_rearms_thread_usage_retry_after_immediate_redraw () =
  scenario
    [ Setup "let (mut chat, _sender, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"estimated-thread-cost\".to_string()]);";
      Check "assert!(scheduled.iter().any(|deadline| *deadline < \
       retry_due_at));";
      Act "chat.pre_draw_tick();";
      Setup "let rearmed = std::iter::from_fn(|| frame_rx.try_recv().ok()) \
       .find(|deadline| *deadline >= retry_due_at) .expect(\"the \
       immediate redraw must re-arm...";
      Check "assert!(rearmed.duration_since(retry_due_at) < \
       Duration::from_secs(/*secs*/ 1));" ]

(* src/chatwidget/thread_usage_tests.rs:875 *)
let unchanged_thread_usage_has_bounded_settlement_refreshes () =
  scenario
    [ Setup "let (mut chat, _sender, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"estimated-thread-cost\".to_string()]);";
      Act "chat.refresh_thread_usage_if_settlement_due();";
      Check "assert!(chat.thread_usage.settlement_refresh_due_at.is_none());";
      Check "assert!( chat.thread_usage .settlement_baseline_credits_micros \
       .is_none() );";
      Check "assert!(rx.try_recv().is_err(), \"settlement polling must \
       stop\");" ]

(* src/chatwidget/thread_usage_tests.rs:937 *)
let early_draw_rearms_thread_usage_settlement_after_immediate_redraw () =
  scenario
    [ Setup "let (mut chat, _sender, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"estimated-thread-cost\".to_string()]);";
      Check "assert!( scheduled .iter() .any(|deadline| *deadline < \
       settlement_due_at) );";
      Act "chat.pre_draw_tick();";
      Setup "let rearmed = std::iter::from_fn(|| frame_rx.try_recv().ok()) \
       .find(|deadline| *deadline >= settlement_due_at) .expect(\"the \
       immediate redraw must r...";
      Check "assert!(rearmed.duration_since(settlement_due_at) < \
       Duration::from_secs(/*secs*/ 1));" ]

(* src/chatwidget/thread_usage_tests.rs:1000 *)
let thread_usage_settlement_requires_request_started_after_turn_completion () =
  scenario
    [ Setup "let (mut chat, _sender, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"estimated-thread-cost\".to_string()]);";
      Setup "let settlement_request_id = match rx.try_recv() { \
       Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => \
       request_id, event => panic!(\"expected anot...";
      Check "assert!(chat.finish_thread_usage_refresh( thread_id, \
       settlement_request_id, \
       Ok(ThreadUsageOutcome::Available(ThreadUsage { \
       native_usage_usd_micros:...";
      Check "assert_eq!(chat.thread_usage.settlement_baseline_credits_micros, \
       None);";
      Check "assert_eq!(chat.thread_usage.settlement_refresh_due_at, None);" ]

(* src/chatwidget/thread_usage_tests.rs:1094 *)
let deselecting_billing_surfaces_cancels_polling_and_preserves_status_cache () =
  scenario
    [ Setup "let (mut chat, _sender, mut rx, _op_rx) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"estimated-thread-cost\".to_string()]);";
      Check "assert_eq!( chat.estimated_thread_usage(), Some(&ThreadUsage { \
       native_usage_usd_micros: None, thread_id: \
       thread_id.to_string(), estimated_usage_cre...";
      Check "assert!(!chat.finish_thread_usage_refresh( thread_id, \
       settlement_request_id, \
       Ok(ThreadUsageOutcome::Available(ThreadUsage { \
       native_usage_usd_micros...";
      Act "chat.refresh_thread_usage_if_settlement_due();";
      Check "assert!(rx.try_recv().is_err(), \"deselected billing must not \
       poll\");" ]

(* ---- src/chatwidget/transcript.rs ---- *)

(* src/chatwidget/transcript.rs:193 *)
let active_cell_revision_wraps () =
  scenario
    [ Setup "let mut state = TranscriptState { active_cell_revision: \
       u64::MAX, ..TranscriptState::default() };";
      Act "state.bump_active_cell_revision();";
      Check "assert_eq!(state.active_cell_revision, 0);" ]

(* ---- src/chatwidget/turn_lifecycle.rs ---- *)

(* src/chatwidget/turn_lifecycle.rs:197 *)
let start_and_finish_update_running_state () =
  scenario
    [ Setup "let mut state = TurnLifecycleState::new(/*prevent_idle_sleep*/ \
       false);";
      Act "state.start(Instant::now());";
      Check "assert!(state.agent_turn_running);";
      Check "assert!(state.goal_status_active_turn_started_at.is_some());";
      Check "assert!(state.sleep_inhibitor.is_turn_running());";
      Act "state.finish();";
      Check "assert!(!state.agent_turn_running);";
      Check "assert!(state.goal_status_active_turn_started_at.is_none());";
      Check "assert!(!state.sleep_inhibitor.is_turn_running());" ]

(* src/chatwidget/turn_lifecycle.rs:212 *)
let budget_limited_turn_ids_are_consumed () =
  scenario
    [ Setup "let mut state = TurnLifecycleState::new(/*prevent_idle_sleep*/ \
       false);";
      Act "state.mark_budget_limited(\"turn-1\".to_string());";
      Check "assert!(state.take_budget_limited(\"turn-1\"));";
      Check "assert!(!state.take_budget_limited(\"turn-1\"));" ]

let all_scenarios =
  [ thread_usage_request_id ();
    widget_with_pending_billing_read ();
    replacement_widget_rejects_a_previous_widgets_read_for_the_same_thread ();
    billing_prefers_a_known_quota_plan_in_either_reply_order ();
    pending_status_card_uses_the_corrected_plan_for_its_usage_reply ();
    rolling_quota_cannot_restore_an_obsolete_billing_plan ();
    estimated_cost_formats_dollars_and_sub_cent_values ();
    temporary_thread_usage_failures_have_bounded_retries ();
    status_report_survives_exhausted_billing_retries ();
    status_report_updates_again_after_billing_settles ();
    replayed_turn_completions_do_not_start_live_billing_refreshes ();
    replayed_errors_do_not_start_live_billing_refreshes ();
    transient_zero_cost_preserves_fresh_credits_and_breakdowns ();
    transient_zero_credits_preserves_credits_only_estimates ();
    cost_settlement_waits_for_new_or_missing_usd_estimates ();
    credits_only_settlement_completes_without_usd_estimates ();
    combined_billing_surfaces_wait_for_credits_and_cost ();
    billing_surfaces_render_for_every_supported_enterprise_plan ();
    early_draw_rearms_thread_usage_retry_after_immediate_redraw ();
    unchanged_thread_usage_has_bounded_settlement_refreshes ();
    early_draw_rearms_thread_usage_settlement_after_immediate_redraw ();
    thread_usage_settlement_requires_request_started_after_turn_completion ();
    deselecting_billing_surfaces_cancels_polling_and_preserves_status_cache ();
    active_cell_revision_wraps ();
    start_and_finish_update_running_state ();
    budget_limited_turn_ids_are_consumed () ]
