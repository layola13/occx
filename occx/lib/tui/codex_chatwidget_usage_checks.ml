(* ChatWidget usage checks: body transcription. Upstream:
   src/chatwidget/tests/usage.rs, src/chatwidget/usage_notice_tests.rs
   at 52baeae (59 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies: usage overlay
   rendering, rate-limit/credit breakdowns and usage notices.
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

(* ---- src/chatwidget/tests/usage.rs ---- *)

(* src/chatwidget/tests/usage.rs:14 *)
let test_overlay_view_id = "usage-test-overlay"

(* src/chatwidget/tests/usage.rs:17 *)
let usage_menu_opens_analytics () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.remote_connection = \
       crate::status::remote_connection::remote_connection_status_value( \
       &crate::AppServerTarget::Cloud, /*server_version*/ None, );";
      Act "chat.dispatch_command(SlashCommand::Usage);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenAnalytics { \
       view: None }));";
      Act "chat.has_local_app_server = false;";
      Setup "let menu = \
       chat.usage_menu_params(chrono::Local::now().date_naive());";
      Check "assert!(menu.items[0].is_disabled);";
      Snapshot "insta::assert_snapshot!(menu.items[0].description.as_deref().unwrap(), \
       @\"Requires a local app server\");" ]

(* src/chatwidget/tests/usage.rs:34 *)
let hidden_member_usage_keeps_resets_and_quota_available () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Snapshot "crate::test_support::HIDE_MEMBER_USAGE.sync_scope((), || { \
       chat.dispatch_command(SlashCommand::Usage); let menu = \
       render_bottom_popup(&chat, /*widt..." ]

(* src/chatwidget/tests/usage.rs:61 *)
let detailed_reset_credits () =
  scenario
    [ Act "RateLimitResetCreditsSummary { available_count, credits: \
       Some(credits), }" ]

(* src/chatwidget/tests/usage.rs:71 *)
let reset_credit () =
  scenario
    [ Act "RateLimitResetCredit { id: id.to_string(), reset_type: \
       RateLimitResetType::CodexRateLimits, status: \
       RateLimitResetCreditStatus::Available, granted_..." ]

(* src/chatwidget/tests/usage.rs:83 *)
let reset_credit_with_title () =
  scenario
    [ Act "RateLimitResetCredit { title: Some(title.to_string()), \
       ..reset_credit(id, expires_at) }" ]

(* src/chatwidget/tests/usage.rs:90 *)
let expiry_timestamp () =
  scenario
    [ Act "chrono::Local .with_ymd_and_hms(2026, 6, day, hour, minute, 0) \
       .single() .expect(\"valid test timestamp\") .timestamp()" ]

(* src/chatwidget/tests/usage.rs:98 *)
let show_rate_limit_reset_confirmation_from_event () =
  scenario
    [ Setup "let Ok(AppEvent::OpenRateLimitResetConfirmation { \
       picker_request_id, confirmation_gate, credit_id, reset_title, \
       reset_detail, reset_description, })...";
      Check "assert!(chat.show_rate_limit_reset_confirmation( \
       picker_request_id, confirmation_gate, credit_id, reset_title, \
       reset_detail, reset_description, ));";
      Act "picker_request_id" ]

(* src/chatwidget/tests/usage.rs:125 *)
let reset_credit_options_use_generic_copy_when_backend_copy_is_missing () =
  scenario
    [ Setup "let mut credit = reset_credit(\"future-credit\", \
       /*expires_at*/ None);";
      Act "credit.reset_type = RateLimitResetType::Unknown;";
      Check "assert_eq!( reset_credit_options( \
       &detailed_reset_credits(/*available_count*/ 1, vec![credit],), \
       crate::clock_format::ClockFormat::TwentyFourHour )..." ]

(* src/chatwidget/tests/usage.rs:144 *)
let usage_command_opens_menu_when_reset_is_available_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let request_id = chat.start_rate_limit_reset_startup_check();";
      Check "assert!(chat.finish_rate_limit_reset_hint_refresh( request_id, \
       Vec::new(), Ok(reset_credits(/*available_count*/ 2)), ));";
      Act "chat.dispatch_command(SlashCommand::Usage);";
      Snapshot "assert_chatwidget_snapshot!( \"usage_command_menu\", \
       render_bottom_popup(&chat, /*width*/ 80) );";
      Snapshot "assert_chatwidget_snapshot!( \"usage_command_menu_narrow\", \
       render_bottom_popup(&chat, /*width*/ 40) );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenAnalytics { \
       view: None }));" ]

(* src/chatwidget/tests/usage.rs:169 *)
let usage_command_disables_reset_after_cached_zero_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let request_id = chat.start_rate_limit_reset_startup_check();";
      Check "assert!(chat.finish_rate_limit_reset_hint_refresh( request_id, \
       Vec::new(), Ok(reset_credits(/*available_count*/ 0)), ));";
      Act "chat.dispatch_command(SlashCommand::Usage);";
      Snapshot "assert_chatwidget_snapshot!( \
       \"usage_command_menu_without_resets\", \
       render_bottom_popup(&chat, /*width*/ 80) );";
      Check "assert_matches!( rx.try_recv(), Ok(AppEvent::RefreshRateLimits \
       { origin: RateLimitRefreshOrigin::UsageMenu { request_id: 1 } \
       }) );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenAnalytics { \
       view: None }));" ]

(* src/chatwidget/tests/usage.rs:196 *)
let usage_menu_refresh_enables_newly_available_reset () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let request_id = chat.start_rate_limit_reset_startup_check();";
      Check "assert!(chat.finish_rate_limit_reset_hint_refresh( request_id, \
       Vec::new(), Ok(reset_credits(/*available_count*/ 0)), ));";
      Act "chat.dispatch_command(SlashCommand::Usage);";
      Check "assert_matches!( rx.try_recv(), Ok(AppEvent::RefreshRateLimits \
       { origin: RateLimitRefreshOrigin::UsageMenu { request_id: 1 } \
       }) );";
      Act "chat.finish_usage_menu_rate_limit_refresh( /*request_id*/ 1, \
       Vec::new(), Ok(reset_credits(/*available_count*/ 1)), );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::OpenRateLimitResetCredits));" ]

(* src/chatwidget/tests/usage.rs:225 *)
let usage_menu_refresh_failure_preserves_disabled_known_zero () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let request_id = chat.start_rate_limit_reset_startup_check();";
      Check "assert!(chat.finish_rate_limit_reset_hint_refresh( request_id, \
       Vec::new(), Ok(reset_credits(/*available_count*/ 0)), ));";
      Act "chat.dispatch_command(SlashCommand::Usage);";
      Check "assert_matches!( rx.try_recv(), Ok(AppEvent::RefreshRateLimits \
       { origin: RateLimitRefreshOrigin::UsageMenu { request_id: 1 } \
       }) );";
      Act "chat.finish_usage_menu_rate_limit_refresh( /*request_id*/ 1, \
       Vec::new(), Err(\"backend unavailable\".to_string()), );";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"None available\"));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenAnalytics { \
       view: None }));" ]

(* src/chatwidget/tests/usage.rs:254 *)
let account_update_invalidates_usage_menu_refresh_when_visible_state_is_unchanged () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let startup_request_id = \
       chat.start_rate_limit_reset_startup_check();";
      Check "assert!(chat.finish_rate_limit_reset_hint_refresh( \
       startup_request_id, Vec::new(), \
       Ok(reset_credits(/*available_count*/ 0)), ));";
      Act "chat.dispatch_command(SlashCommand::Usage);";
      Check "assert_matches!( rx.try_recv(), Ok(AppEvent::RefreshRateLimits \
       { origin: RateLimitRefreshOrigin::UsageMenu { request_id: 1 } \
       }) );";
      Act "chat.finish_usage_menu_rate_limit_refresh( /*request_id*/ 1, \
       vec![snapshot(/*percent*/ 92.0)], \
       Ok(reset_credits(/*available_count*/ 2)), );";
      Check "assert_eq!(chat.available_rate_limit_reset_credits, None);";
      Check "assert!(chat.rate_limit_snapshots_by_limit_id.is_empty());";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/usage.rs:287 *)
let usage_command_can_check_reset_availability_before_startup_refresh_finishes_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.start_rate_limit_reset_startup_check();";
      Act "chat.dispatch_command(SlashCommand::Usage);";
      Snapshot "assert_chatwidget_snapshot!( \
       \"usage_command_menu_before_reset_refresh\", \
       render_bottom_popup(&chat, /*width*/ 80) );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::OpenRateLimitResetCredits));" ]

(* src/chatwidget/tests/usage.rs:304 *)
let usage_command_can_check_reset_availability_for_workspace_accounts () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.dispatch_command(SlashCommand::Usage);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::OpenRateLimitResetCredits));" ]

(* src/chatwidget/tests/usage.rs:317 *)
let usage_menu_rate_limit_reset_entry_opens_reset_flow () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let request_id = chat.start_rate_limit_reset_startup_check();";
      Check "assert!(chat.finish_rate_limit_reset_hint_refresh( request_id, \
       Vec::new(), Ok(reset_credits(/*available_count*/ 2)), ));";
      Act "chat.dispatch_command(SlashCommand::Usage);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::OpenRateLimitResetCredits));" ]

(* src/chatwidget/tests/usage.rs:335 *)
let rate_limit_reset_popup_states_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let mut states = Vec::new();";
      Setup "let loading_request_id = \
       chat.show_rate_limit_reset_loading_popup();";
      Act "record_popup(&chat, &mut states);";
      Setup "let first_expiry = expiry_timestamp(/*day*/ 18, /*hour*/ 9, \
       /*minute*/ 39);";
      Act "record_popup(&chat, &mut states);";
      Check "assert!(chat.finish_post_consume_reset_credits_refresh( \
       success_request_id, Vec::new(), \
       Ok(reset_credits(/*available_count*/ 1)), ));";
      Act "record_popup(&chat, &mut states);";
      Snapshot "assert_chatwidget_snapshot!(\"rate_limit_reset_popup_states\", \
       states.join(\"\\n---\\n\"));" ]

(* src/chatwidget/tests/usage.rs:446 *)
let rate_limit_reset_picker_wraps_expiry_details_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.clock_format = \
       crate::clock_format::ClockFormat::TwelveHour;";
      Setup "let request_id = chat.show_rate_limit_reset_loading_popup();";
      Setup "let expiry = expiry_timestamp(/*day*/ 18, /*hour*/ 9, \
       /*minute*/ 39);";
      Check "assert!(chat.finish_rate_limit_reset_credits_refresh( \
       request_id, Vec::new(), Ok(detailed_reset_credits( \
       /*available_count*/ 2, vec![ reset_credit(...";
      Snapshot "assert_chatwidget_snapshot!( \
       \"rate_limit_reset_picker_narrow\", render_bottom_popup(&chat, \
       /*width*/ 44) );" ]

(* src/chatwidget/tests/usage.rs:470 *)
let rate_limit_reset_confirmation_uses_backend_copy_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let expiry = expiry_timestamp(/*day*/ 18, /*hour*/ 9, \
       /*minute*/ 39);";
      Setup "let mut credit = reset_credit_with_title(\"weekly-credit\", \
       Some(expiry), \"Full reset (Weekly + 5 hr)\");";
      Act "credit.description = Some(\"Reset your weekly and 5-hour usage \
       limits.\".to_string());";
      Setup "let request_id = chat.show_rate_limit_reset_loading_popup();";
      Check "assert!(chat.finish_rate_limit_reset_credits_refresh( \
       request_id, Vec::new(), Ok(detailed_reset_credits( \
       /*available_count*/ 1, vec![credit], )), ));";
      Setup "let Ok(AppEvent::OpenRateLimitResetConfirmation { \
       picker_request_id, confirmation_gate, credit_id, reset_title, \
       reset_detail, reset_description, })...";
      Check "assert_eq!( ( picker_request_id, credit_id.as_deref(), \
       reset_title.as_str(), reset_detail.as_deref(), \
       reset_description.as_str(), ), ( request_id, ...";
      Check "assert!(chat.show_rate_limit_reset_confirmation( \
       picker_request_id, confirmation_gate, credit_id, reset_title, \
       reset_detail, reset_description, ));";
      Snapshot "assert_chatwidget_snapshot!( \
       \"rate_limit_reset_confirmation\", render_bottom_popup(&chat, \
       /*width*/ 80) );" ]

(* src/chatwidget/tests/usage.rs:530 *)
let rate_limit_reset_confirmation_no_and_escape_return_to_picker () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let request_id = chat.show_rate_limit_reset_loading_popup();";
      Check "assert!(chat.finish_rate_limit_reset_credits_refresh( \
       request_id, Vec::new(), Ok(reset_credits(/*available_count*/ \
       1)), ));";
      Setup "let picker = render_bottom_popup(&chat, /*width*/ 80);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Act "show_rate_limit_reset_confirmation_from_event(&mut chat, &mut \
       rx);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_eq!(render_bottom_popup(&chat, /*width*/ 80), picker);";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/chatwidget/tests/usage.rs:559 *)
let reset_picker_allows_only_one_pending_confirmation () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let request_id = chat.show_rate_limit_reset_loading_popup();";
      Setup "let first_expiry = expiry_timestamp(/*day*/ 18, /*hour*/ 9, \
       /*minute*/ 39);";
      Check "assert!(chat.finish_rate_limit_reset_credits_refresh( \
       request_id, Vec::new(), Ok(detailed_reset_credits( \
       /*available_count*/ 2, vec![ reset_credit_...";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Act "show_rate_limit_reset_confirmation_from_event(&mut chat, &mut \
       rx);";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Second reset · Does not expire\"));" ]

(* src/chatwidget/tests/usage.rs:590 *)
let rate_limit_reset_picker_starts_with_soonest_expiries_and_keeps_all_rows_reachable () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let request_id = chat.show_rate_limit_reset_loading_popup();";
      Setup "let first_expiry = expiry_timestamp(/*day*/ 18, /*hour*/ 9, \
       /*minute*/ 39);";
      Setup "let credits = (0..9) .rev() .map(|index| { reset_credit( \
       &format!(\"credit-{index}\"), Some(first_expiry + \
       i64::from(index) * 86_400), ) }) .collect();";
      Check "assert!(chat.finish_rate_limit_reset_credits_refresh( \
       request_id, Vec::new(), \
       Ok(detailed_reset_credits(/*available_count*/ 9, credits)), \
       ));";
      Setup "let rendered = render_bottom_popup(&chat, /*width*/ 80);";
      Act "for _ in 0..8 { ... }";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::NONE));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::OpenRateLimitResetConfirmation { \
       picker_request_id, confirmation_gate: _, credit_id, \
       reset_title, rese..." ]

(* src/chatwidget/tests/usage.rs:639 *)
let rate_limit_reset_confirmation_can_use_reset () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let request_id = chat.show_rate_limit_reset_loading_popup();";
      Check "assert!(chat.finish_rate_limit_reset_credits_refresh( \
       request_id, Vec::new(), Ok(detailed_reset_credits( \
       /*available_count*/ 1, vec![reset_credit(\"...";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Act "show_rate_limit_reset_confirmation_from_event(&mut chat, &mut \
       rx);";
      Check "assert!(rx.try_recv().is_err());";
      Check "assert_eq!( \
       chat.start_rate_limit_reset_consumption(&idempotency_key), \
       None );";
      Check "assert!(!chat.finish_rate_limit_reset_consume( \
       consume_request_id, idempotency_key, credit_id, \
       Ok(consume_response( ConsumeAccountRateLimitResetCre...";
      Act "dismiss_popup(&mut chat);";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/usage.rs:688 *)
let rate_limit_reset_retry_reuses_idempotency_key () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let request_id = chat.show_rate_limit_reset_consuming_popup();";
      Check "assert!(!chat.finish_rate_limit_reset_consume( request_id, \
       \"stable-redeem-id\".to_string(), \
       Some(\"credit-1\".to_string()), Err(\"response \
       lost\".to_str...";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Setup "let Ok(AppEvent::ConsumeRateLimitResetCredit { \
       idempotency_key, credit_id, }) = rx.try_recv() else { \
       panic!(\"expected reset retry event\"); };";
      Check "assert_eq!( (idempotency_key.as_str(), credit_id.as_deref()), \
       (\"stable-redeem-id\", Some(\"credit-1\")) );";
      Check "assert_eq!(chat.start_rate_limit_reset_consumption(\"wrong-key\"), \
       None);";
      Check "assert!( \
       chat.start_rate_limit_reset_consumption(&idempotency_key) \
       .is_some() );" ]

(* src/chatwidget/tests/usage.rs:719 *)
let no_credit_outcome_disables_reset_entry_in_usage_menu () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let startup_request_id = \
       chat.start_rate_limit_reset_startup_check();";
      Check "assert!(chat.finish_rate_limit_reset_hint_refresh( \
       startup_request_id, Vec::new(), \
       Ok(reset_credits(/*available_count*/ 1)), ));";
      Setup "let consume_request_id = \
       chat.show_rate_limit_reset_consuming_popup();";
      Check "assert!(!finish_reset_consume_outcome( &mut chat, \
       consume_request_id, \"redeem-1\", \
       ConsumeAccountRateLimitResetCreditOutcome::NoCredit, ));";
      Check "assert_eq!(chat.available_rate_limit_reset_credits, None);";
      Check "assert!( render_bottom_popup(&chat, /*width*/ \
       80).contains(\"That reset is no longer available.\") );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::OpenRateLimitResetCredits));" ]

(* src/chatwidget/tests/usage.rs:767 *)
let rate_limit_reset_redemption_cannot_be_dismissed_while_in_flight () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let request_id = chat.show_rate_limit_reset_consuming_popup();";
      Act "dismiss_popup(&mut chat);";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Using a reset...\"));";
      Check "assert!(finish_reset_consume_outcome( &mut chat, request_id, \
       \"redeem-123\", \
       ConsumeAccountRateLimitResetCreditOutcome::Reset, ));";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Refreshing...\"));";
      Check "assert!(chat.finish_post_consume_reset_credits_refresh( \
       request_id, Vec::new(), Ok(reset_credits(/*available_count*/ \
       1)), ));";
      Act "dismiss_popup(&mut chat);";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/usage.rs:794 *)
let rate_limit_reset_redemption_allows_ctrl_c_to_quit_while_in_flight () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_rate_limit_reset_consuming_popup();";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('c'), \
       KeyModifiers::CONTROL));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::Exit(ExitMode::ShutdownFirst)));";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Using a reset...\"));" ]

(* src/chatwidget/tests/usage.rs:805 *)
let already_redeemed_is_an_idempotent_success () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let request_id = chat.show_rate_limit_reset_consuming_popup();";
      Check "assert!(finish_reset_consume_outcome( &mut chat, request_id, \
       \"stable-redeem-id\", \
       ConsumeAccountRateLimitResetCreditOutcome::AlreadyRedeemed, \
       ));";
      Check "assert!(chat.finish_post_consume_reset_credits_refresh( \
       request_id, Vec::new(), Ok(reset_credits(/*available_count*/ \
       0)), ));";
      Check "assert!( render_bottom_popup(&chat, /*width*/ 80) \
       .contains(\"Usage reset. You have 0 usage limit resets \
       left.\") );" ]

(* src/chatwidget/tests/usage.rs:827 *)
let failed_post_consume_refresh_does_not_keep_stale_reset_count () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let startup_request_id = \
       chat.start_rate_limit_reset_startup_check();";
      Check "assert!(chat.finish_rate_limit_reset_hint_refresh( \
       startup_request_id, Vec::new(), \
       Ok(reset_credits(/*available_count*/ 2)), ));";
      Setup "let consume_request_id = \
       chat.show_rate_limit_reset_consuming_popup();";
      Check "assert!(finish_reset_consume_outcome( &mut chat, \
       consume_request_id, \"redeem-with-refresh-error\", \
       ConsumeAccountRateLimitResetCreditOutcome::Reset,...";
      Act "chat.dispatch_command(SlashCommand::Usage);";
      Setup "let rendered = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!(rendered.contains(\"Check availability\"));";
      Check "assert!(!rendered.contains(\"2 available\"));" ]

(* src/chatwidget/tests/usage.rs:858 *)
let account_change_invalidates_pending_reset_requests () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let request_id = chat.show_rate_limit_reset_loading_popup();";
      Act "chat.update_account_state( /*status_account_display*/ None, \
       /*plan_type*/ None, /*has_chatgpt_account*/ false, \
       /*has_codex_backend_auth*/ false, );";
      Check "assert!(!chat.finish_rate_limit_reset_credits_refresh( \
       request_id, Vec::new(), Ok(reset_credits(/*available_count*/ \
       2)), ));";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/usage.rs:877 *)
let clearing_pending_reset_hint_preserves_in_flight_redemption () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let consume_request_id = \
       chat.show_rate_limit_reset_consuming_popup();";
      Setup "let hint_request_id = \
       chat.start_rate_limit_reset_startup_check();";
      Check "assert!(chat.finish_rate_limit_reset_hint_refresh( \
       hint_request_id, Vec::new(), \
       Ok(reset_credits(/*available_count*/ 2)), ));";
      Act "chat.clear_pending_rate_limit_reset_hint();";
      Check "assert!(chat.pending_rate_limit_reset_hint().is_none());";
      Check "assert!(finish_reset_consume_outcome( &mut chat, \
       consume_request_id, \"redeem-after-rollback\", \
       ConsumeAccountRateLimitResetCreditOutcome::Reset, ));" ]

(* src/chatwidget/tests/usage.rs:900 *)
let rate_limit_reset_load_result_updates_popup_beneath_overlay () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let request_id = chat.show_rate_limit_reset_loading_popup();";
      Act "show_usage_test_overlay(&mut chat);";
      Check "assert!(chat.finish_rate_limit_reset_credits_refresh( \
       request_id, Vec::new(), Ok(reset_credits(/*available_count*/ \
       2)), ));";
      Check "assert_eq!( chat.bottom_pane.active_view_id(), \
       Some(TEST_OVERLAY_VIEW_ID) );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Check "assert!(render_bottom_popup(&chat, /*width*/ 80).contains(\"2 \
       usage limit resets available.\"));" ]

(* src/chatwidget/tests/usage.rs:920 *)
let rate_limit_reset_success_updates_popup_beneath_overlay () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let request_id = chat.show_rate_limit_reset_consuming_popup();";
      Act "show_usage_test_overlay(&mut chat);";
      Check "assert!(finish_reset_consume_outcome( &mut chat, request_id, \
       \"redeem-covered\", \
       ConsumeAccountRateLimitResetCreditOutcome::Reset, ));";
      Check "assert!(chat.finish_post_consume_reset_credits_refresh( \
       request_id, Vec::new(), Ok(reset_credits(/*available_count*/ \
       1)), ));";
      Check "assert_eq!( chat.bottom_pane.active_view_id(), \
       Some(TEST_OVERLAY_VIEW_ID) );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Check "assert!( render_bottom_popup(&chat, /*width*/ 80) \
       .contains(\"Usage reset. You have 1 usage limit reset left.\") \
       );" ]

(* src/chatwidget/tests/usage.rs:949 *)
let account_change_dismisses_reset_popup_beneath_overlay () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let request_id = chat.show_rate_limit_reset_loading_popup();";
      Check "assert!(chat.finish_rate_limit_reset_credits_refresh( \
       request_id, Vec::new(), Ok(reset_credits(/*available_count*/ \
       1)), ));";
      Check "assert!(chat.show_rate_limit_reset_confirmation( request_id, \
       Arc::new(AtomicBool::new(true)), /*credit_id*/ None, \"Full \
       reset\".to_string(), /*reset...";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::NONE));";
      Check "assert_eq!( \
       chat.start_rate_limit_reset_consumption(&idempotency_key), \
       None );";
      Check "assert_eq!( chat.bottom_pane.active_view_id(), \
       Some(TEST_OVERLAY_VIEW_ID) );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/usage.rs:1003 *)
let startup_check_shows_available_reset_hint_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let hint_request_id = \
       chat.start_rate_limit_reset_startup_check();";
      Check "assert!(chat.finish_rate_limit_reset_hint_refresh( \
       hint_request_id, Vec::new(), \
       Ok(reset_credits(/*available_count*/ 2)), ));";
      Setup "let rendered = lines_to_single_string( &chat \
       .pending_rate_limit_reset_hint() .expect(\"pending reset \
       hint\") .display_lines(/*width*/ 80), );";
      Snapshot "assert_chatwidget_snapshot!(\"rate_limit_reset_available_hint\", \
       rendered);" ]

(* src/chatwidget/tests/usage.rs:1023 *)
let startup_reset_hint_waits_for_active_output_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let hint_request_id = \
       chat.start_rate_limit_reset_startup_check();";
      Act "chat.transcript.active_cell = \
       Some(Box::new(PlainHistoryCell::new(vec![Line::from( \"active \
       tool\", )])));";
      Check "assert!(chat.finish_rate_limit_reset_hint_refresh( \
       hint_request_id, Vec::new(), \
       Ok(reset_credits(/*available_count*/ 2)), ));";
      Check "assert!(chat.usage_history_insertion_blocked());";
      Snapshot "assert_chatwidget_snapshot!( \
       \"rate_limit_reset_hint_waits_for_active_output\", \
       lines_to_single_string( &chat \
       .active_cell_transcript_lines(/*width*/...";
      Act "chat.flush_active_cell();";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::InsertHistoryCell(_)));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::CommitPendingUsageOutput));" ]

(* src/chatwidget/tests/usage.rs:1055 *)
let opening_rate_limit_reset_flow_invalidates_in_flight_startup_hint () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let hint_request_id = \
       chat.start_rate_limit_reset_startup_check();";
      Act "chat.show_rate_limit_reset_loading_popup();";
      Check "assert!(!chat.finish_rate_limit_reset_hint_refresh( \
       hint_request_id, Vec::new(), \
       Ok(reset_credits(/*available_count*/ 2)), ));";
      Check "assert!(chat.pending_rate_limit_reset_hint().is_none());" ]

(* src/chatwidget/tests/usage.rs:1071 *)
let starting_rate_limit_reset_redemption_clears_deferred_startup_hint () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let hint_request_id = \
       chat.start_rate_limit_reset_startup_check();";
      Check "assert!(chat.finish_rate_limit_reset_hint_refresh( \
       hint_request_id, Vec::new(), \
       Ok(reset_credits(/*available_count*/ 2)), ));";
      Check "assert!(chat.pending_rate_limit_reset_hint().is_some());";
      Act "chat.show_rate_limit_reset_consuming_popup();";
      Check "assert!(chat.pending_rate_limit_reset_hint().is_none());" ]

(* src/chatwidget/tests/usage.rs:1088 *)
let startup_check_omits_reset_hint_when_none_are_available () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let hint_request_id = \
       chat.start_rate_limit_reset_startup_check();";
      Check "assert!(chat.finish_rate_limit_reset_hint_refresh( \
       hint_request_id, Vec::new(), \
       Ok(reset_credits(/*available_count*/ 0)), ));";
      Check "assert!(chat.pending_rate_limit_reset_hint().is_none());" ]

(* src/chatwidget/tests/usage.rs:1102 *)
let startup_check_shows_reset_hint_for_workspace_account_with_credit () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.plan_type = Some(PlanType::Business);";
      Setup "let hint_request_id = \
       chat.start_rate_limit_reset_startup_check();";
      Check "assert!(chat.finish_rate_limit_reset_hint_refresh( \
       hint_request_id, Vec::new(), \
       Ok(reset_credits(/*available_count*/ 2)), ));";
      Check "assert!(chat.pending_rate_limit_reset_hint().is_some());";
      Check "assert_eq!(chat.available_rate_limit_reset_credits, Some(2));" ]

(* src/chatwidget/tests/usage.rs:1117 *)
let consume_response () =
  scenario
    [ Act "ConsumeAccountRateLimitResetCreditResponse { outcome }" ]

(* src/chatwidget/tests/usage.rs:1123 *)
let finish_reset_consume_outcome () =
  scenario
    [ Act "chat.finish_rate_limit_reset_consume( request_id, \
       idempotency_key.to_string(), /*credit_id*/ None, \
       Ok(consume_response(outcome)), )" ]

(* src/chatwidget/tests/usage.rs:1137 *)
let record_popup () =
  scenario
    [ Act "states.push(render_bottom_popup(chat, /*width*/ 80));" ]

(* src/chatwidget/tests/usage.rs:1141 *)
let dismiss_popup () =
  scenario
    [ Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));" ]

(* src/chatwidget/tests/usage.rs:1145 *)
let show_usage_test_overlay () =
  scenario
    [ Act "chat.bottom_pane.show_selection_view(SelectionViewParams { \
       view_id: Some(TEST_OVERLAY_VIEW_ID), title: Some(\"Covering \
       overlay\".to_string()), items:..." ]

(* ---- src/chatwidget/usage_notice_tests.rs ---- *)

(* src/chatwidget/usage_notice_tests.rs:22 *)
let notice_time () =
  scenario
    [ Act "Local .with_ymd_and_hms( /*year*/ 2026, /*month*/ 9, /*day*/ \
       20, /*hour*/ 12, /*min*/ 0, /*sec*/ 0, ) .single() .unwrap()" ]

(* src/chatwidget/usage_notice_tests.rs:33 *)
let notice_details_fit_without_truncating_the_warning () =
  scenario
    [ Setup "let now = notice_time();";
      Setup "let mut primary = snapshot(/*used_percent*/ \
       92).primary.unwrap();";
      Act "primary.resets_at = Some((now + \
       chrono::Duration::hours(/*hours*/ 1)).timestamp());";
      Act "for (name, state, widths) in [ ( \"usage_notice_widths\", \
       UsageNoticeState { ... }";
      Act "primary: Some(primary), ..Default::default()" ]

(* src/chatwidget/usage_notice_tests.rs:77 *)
let notice_shows_only_valid_future_reset_times () =
  scenario
    [ Setup "let now = notice_time();";
      Setup "let mut state = UsageNoticeState { primary: \
       snapshot(/*used_percent*/ 92).primary, ..Default::default() };";
      Act "for (reset, expected) in [ (None, \"\"), (Some(now.timestamp() \
       - 1), \"\"), (Some(now.timestamp()), \"\"), (Some(i64::MAX), \
       \"\"), ( Some((now + chrono::Du...";
      Act "state.primary.as_mut().unwrap().resets_at = reset;";
      Check "assert_eq!( state.line(/*width*/ 160, now, \
       ClockFormat::TwentyFourHour), Some( Line::from(format!(\"⚠ 5h \
       limit: 8% left{expected} · /status\")) .styl..." ]

(* src/chatwidget/usage_notice_tests.rs:105 *)
let notice_emphasis_tracks_utilization_without_claiming_a_hard_stop () =
  scenario
    [ Act "for (used, remaining, bold) in [ (89, \"11%\", false), (90, \
       \"10%\", true), (94, \"6%\", true), (95, \"only 5%\", true), \
       (100, \"only <1%\", true), (101, \"on...";
      Setup "let state = UsageNoticeState { primary: \
       snapshot(used).primary, ..Default::default() };";
      Setup "let style = crate::style::warning_notice_style();";
      Check "assert_eq!( state.line( /*width*/ 80, notice_time(), \
       ClockFormat::TwentyFourHour ), Some( Line::from(format!(\"⚠ 5h \
       limit: {remaining} left · /statu..." ]

(* src/chatwidget/usage_notice_tests.rs:137 *)
let notice_uses_existing_plan_and_window_thresholds () =
  scenario
    [ Act "for (plan, minutes, used, visible) in [ (Some(PlanType::Plus), \
       Some(300), 49, false), (Some(PlanType::Plus), Some(300), 50, \
       true), (Some(PlanType::...";
      Setup "let mut state = UsageNoticeState::default();";
      Setup "let mut update = snapshot(used);";
      Act "update.primary.as_mut().unwrap().window_duration_mins = \
       minutes;";
      Act "state.update(&update, RateLimitSnapshotSource::AccountUsage, \
       plan);";
      Check "assert_eq!( state.current(), visible.then(|| \
       (update.primary.unwrap(), false)), \"plan={plan:?}, \
       minutes={minutes:?}, used={used}\", );" ]

(* src/chatwidget/usage_notice_tests.rs:161 *)
let most_constrained_window_wins_with_primary_tie_break () =
  scenario
    [ Setup "let mut state = UsageNoticeState::default();";
      Setup "let mut update = snapshot(/*used_percent*/ 90);";
      Act "update.secondary = Some(RateLimitWindow { used_percent: 95, \
       window_duration_mins: Some(10080), resets_at: Some(2000), });";
      Act "for primary_used in [90, 95, 100] { ... }";
      Act "update.primary.as_mut().unwrap().used_percent = primary_used;";
      Act "state.update( &update, RateLimitSnapshotSource::AccountUsage, \
       /*plan_type*/ None, );";
      Setup "let expected = if primary_used < 95 { \
       (update.secondary.clone().unwrap(), true) } else { \
       (update.primary.clone().unwrap(), false) };";
      Check "assert_eq!(state.current(), Some(expected));" ]

(* src/chatwidget/usage_notice_tests.rs:186 *)
let sparse_updates_preserve_metadata_until_confirmed_recovery () =
  scenario
    [ Setup "let mut state = UsageNoticeState::default();";
      Setup "let initial = snapshot(/*used_percent*/ 92);";
      Act "state.update( &initial, RateLimitSnapshotSource::AccountUsage, \
       /*plan_type*/ None, );";
      Setup "let mut sparse = snapshot(/*used_percent*/ 94);";
      Act "sparse.primary.as_mut().unwrap().window_duration_mins = None;";
      Act "sparse.primary.as_mut().unwrap().resets_at = None;";
      Act "state.update( &healthy, \
       RateLimitSnapshotSource::RollingUpdate, /*plan_type*/ None, );";
      Check "assert_eq!(state.current(), Some((expected, false)));";
      Act "state.update( &healthy, RateLimitSnapshotSource::AccountUsage, \
       /*plan_type*/ None, );";
      Check "assert_eq!(state.current(), None);" ]

(* src/chatwidget/usage_notice_tests.rs:228 *)
let authoritative_reads_replace_windows_and_metadata () =
  scenario
    [ Setup "let mut state = UsageNoticeState { primary: \
       snapshot(/*used_percent*/ 92).primary, secondary: \
       snapshot(/*used_percent*/ 95).primary, ..Default::def...";
      Setup "let mut update = snapshot(/*used_percent*/ 80);";
      Act "update.primary.as_mut().unwrap().window_duration_mins = None;";
      Act "update.primary.as_mut().unwrap().resets_at = None;";
      Act "state.update( &update, RateLimitSnapshotSource::AccountUsage, \
       /*plan_type*/ None, );";
      Check "assert_eq!(state.current(), Some((update.primary.unwrap(), \
       false)));";
      Setup "let mut empty = snapshot(/*used_percent*/ 0);";
      Act "empty.primary = None;";
      Act "state.update( &empty, RateLimitSnapshotSource::AccountUsage, \
       /*plan_type*/ None, );";
      Check "assert_eq!(state.current(), None);" ]

(* src/chatwidget/usage_notice_tests.rs:254 *)
let usable_credits_suppress_notices_and_survive_sparse_updates () =
  scenario
    [ Act "for (has_credits, unlimited) in [(true, false), (false, true)] \
       { ... }";
      Setup "let mut state = UsageNoticeState::default();";
      Setup "let mut funded = snapshot(/*used_percent*/ 92);";
      Act "funded.credits = Some(CreditsSnapshot { has_credits, \
       unlimited, balance: None, });";
      Act "state.update( &funded, RateLimitSnapshotSource::AccountUsage, \
       /*plan_type*/ None, );";
      Setup "let sparse = snapshot(/*used_percent*/ 96);";
      Act "state.update( &sparse, RateLimitSnapshotSource::RollingUpdate, \
       /*plan_type*/ None, );";
      Check "assert_eq!(state.current(), None);";
      Act "state.update( &sparse, RateLimitSnapshotSource::AccountUsage, \
       /*plan_type*/ None, );";
      Check "assert_eq!(state.current(), Some((sparse.primary.unwrap(), \
       false)));" ]

(* src/chatwidget/usage_notice_tests.rs:285 *)
let notice_redraws_when_only_limit_blockers_change () =
  scenario
    [ Setup "let (frame_requester, mut draw_rx) = \
       FrameRequester::test_channel();";
      Setup "let (mut chat, _, _, _) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.frame_requester = frame_requester;";
      Act "chat.local_settings.tui.status_line = Some(Vec::new());";
      Act "chat.local_settings.tui.terminal_title = Some(Vec::new());";
      Setup "let low = snapshot(/*used_percent*/ 92);";
      Act "while draw_rx.try_recv().is_ok() {}";
      Act "chat.on_rate_limit_snapshot(/*snapshot*/ None);";
      Check "assert_eq!(chat.usage_notice(/*width*/ 80), notice);";
      Check "assert!(draw_rx.try_recv().is_ok());" ]

(* src/chatwidget/usage_notice_tests.rs:320 *)
let overlapping_reads_keep_older_success_when_newer_read_fails () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "set_chatgpt_auth(&mut app.chat_widget);";
      Setup "let mut session = \
       Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let low = snapshot(/*used_percent*/ 92);";
      Setup "let healthy = snapshot(/*used_percent*/ 10);";
      Act "app.handle_event( &mut tui, &mut session, \
       AppEvent::RateLimitsLoaded { request_id, origin: \
       origin(request_id), hard_stop_generation: 0, source: Rat...";
      Check "assert_eq!(app.chat_widget.usage_notice_state.current(), \
       expected);";
      Act "session.shutdown().await?;";
      Act "Ok(())" ]

(* src/chatwidget/usage_notice_tests.rs:384 *)
let rolling_updates_invalidate_only_reads_already_started () =
  scenario
    [ Setup "let (mut chat, _, _, _) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let mut low = snapshot(/*used_percent*/ 50);";
      Act "low.plan_type = Some(PlanType::Plus);";
      Setup "let healthy = snapshot(/*used_percent*/ 10);";
      Act "chat.start_usage_notice_read(/*request_id*/ 1);";
      Act "chat.on_rolling_rate_limit_snapshot(low.clone());";
      Act "stale.plan_type = Some(PlanType::Pro);";
      Act "// A legacy response can include the same quota both at the \
       top level and in its map. for _ in 0..2 { \
       chat.on_rate_limit_snapshot(Some(stale.clone(...";
      Act "chat.on_rate_limit_snapshot(Some(healthy));";
      Check "assert_eq!(chat.usage_notice_state.current(), None);" ]

(* src/chatwidget/usage_notice_tests.rs:411 *)
let notice_follows_threads_and_clears_on_account_change () =
  scenario
    [ Setup "let (mut previous, _, _, _) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let low = snapshot(/*used_percent*/ 92);";
      Act "previous.on_rate_limit_snapshot(Some(low.clone()));";
      Act "previous.start_usage_notice_read(/*request_id*/ 1);";
      Act "previous.on_rolling_rate_limit_snapshot(low.clone());";
      Setup "let (mut chat, _, _, _) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.on_rate_limit_snapshot(/*snapshot*/ None);";
      Check "assert_eq!( chat.usage_notice_state.current(), \
       Some((low.primary.unwrap(), false)) );";
      Act "chat.update_account_state( /*status_account_display*/ None, \
       /*plan_type*/ None, /*has_chatgpt_account*/ true, \
       /*has_codex_backend_auth*/ true, );";
      Check "assert_eq!(chat.usage_notice_state.current(), None);" ]

let all_scenarios =
  [ usage_menu_opens_analytics ();
    hidden_member_usage_keeps_resets_and_quota_available ();
    detailed_reset_credits ();
    reset_credit ();
    reset_credit_with_title ();
    expiry_timestamp ();
    show_rate_limit_reset_confirmation_from_event ();
    reset_credit_options_use_generic_copy_when_backend_copy_is_missing ();
    usage_command_opens_menu_when_reset_is_available_snapshot ();
    usage_command_disables_reset_after_cached_zero_snapshot ();
    usage_menu_refresh_enables_newly_available_reset ();
    usage_menu_refresh_failure_preserves_disabled_known_zero ();
    account_update_invalidates_usage_menu_refresh_when_visible_state_is_unchanged ();
    usage_command_can_check_reset_availability_before_startup_refresh_finishes_snapshot ();
    usage_command_can_check_reset_availability_for_workspace_accounts ();
    usage_menu_rate_limit_reset_entry_opens_reset_flow ();
    rate_limit_reset_popup_states_snapshot ();
    rate_limit_reset_picker_wraps_expiry_details_snapshot ();
    rate_limit_reset_confirmation_uses_backend_copy_snapshot ();
    rate_limit_reset_confirmation_no_and_escape_return_to_picker ();
    reset_picker_allows_only_one_pending_confirmation ();
    rate_limit_reset_picker_starts_with_soonest_expiries_and_keeps_all_rows_reachable ();
    rate_limit_reset_confirmation_can_use_reset ();
    rate_limit_reset_retry_reuses_idempotency_key ();
    no_credit_outcome_disables_reset_entry_in_usage_menu ();
    rate_limit_reset_redemption_cannot_be_dismissed_while_in_flight ();
    rate_limit_reset_redemption_allows_ctrl_c_to_quit_while_in_flight ();
    already_redeemed_is_an_idempotent_success ();
    failed_post_consume_refresh_does_not_keep_stale_reset_count ();
    account_change_invalidates_pending_reset_requests ();
    clearing_pending_reset_hint_preserves_in_flight_redemption ();
    rate_limit_reset_load_result_updates_popup_beneath_overlay ();
    rate_limit_reset_success_updates_popup_beneath_overlay ();
    account_change_dismisses_reset_popup_beneath_overlay ();
    startup_check_shows_available_reset_hint_snapshot ();
    startup_reset_hint_waits_for_active_output_snapshot ();
    opening_rate_limit_reset_flow_invalidates_in_flight_startup_hint ();
    starting_rate_limit_reset_redemption_clears_deferred_startup_hint ();
    startup_check_omits_reset_hint_when_none_are_available ();
    startup_check_shows_reset_hint_for_workspace_account_with_credit ();
    consume_response ();
    finish_reset_consume_outcome ();
    record_popup ();
    dismiss_popup ();
    show_usage_test_overlay ();
    notice_time ();
    notice_details_fit_without_truncating_the_warning ();
    notice_shows_only_valid_future_reset_times ();
    notice_emphasis_tracks_utilization_without_claiming_a_hard_stop ();
    notice_uses_existing_plan_and_window_thresholds ();
    most_constrained_window_wins_with_primary_tie_break ();
    sparse_updates_preserve_metadata_until_confirmed_recovery ();
    authoritative_reads_replace_windows_and_metadata ();
    usable_credits_suppress_notices_and_survive_sparse_updates ();
    notice_redraws_when_only_limit_blockers_change ();
    overlapping_reads_keep_older_success_when_newer_read_fails ();
    rolling_updates_invalidate_only_reads_already_started ();
    notice_follows_threads_and_clears_on_account_change () ]
