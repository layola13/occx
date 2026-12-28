(* ChatWidget plan-mode checks: body transcription. Upstream:
   src/chatwidget/tests/plan_mode.rs at 52baeae (70 declarations), as
   ordered setup/act/check/snapshot step scenarios over the already-
   transcribed bodies: plan mode entry/exit, plan updates,
   implementation prompts and collaboration-mode switching.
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

(* ---- src/chatwidget/tests/plan_mode.rs ---- *)

(* src/chatwidget/tests/plan_mode.rs:5 *)
let paste_hidden_plan_shell_payload () =
  scenario
    [ Setup "let payload = format!(\"!echo {}\", \"x\".repeat(1000));";
      Act "chat.bottom_pane .set_composer_text(\"/plan \".to_string(), \
       Vec::new(), Vec::new());";
      Act "chat.handle_paste(payload.clone());";
      Check "assert_eq!( chat.bottom_pane.composer_text(), format!(\"/plan \
       [Pasted Content {} chars]\", payload.len()) );";
      Act "payload" ]

(* src/chatwidget/tests/plan_mode.rs:17 *)
let plan_test_session () =
  scenario
    [ Act "crate::session_state::ThreadSessionState { read_only_history: \
       false, thread_settings_confirmed: true, confirmed_permissions: \
       None, default_environm..." ]

(* src/chatwidget/tests/plan_mode.rs:47 *)
let assert_literal_plan_prompt () =
  scenario
    [ Act "match op { Ok(Op::UserTurn { items, collaboration_mode, .. }) \
       => { assert_eq!( items, vec![UserInput::Text { text: payload, \
       text_elements: Vec::new...";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       ModeKind::Plan);" ]

(* src/chatwidget/tests/plan_mode.rs:72 *)
let plan_draft_footer_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.set_token_info(Some(make_token_info( /*total_tokens*/ \
       50_000, /*context_window*/ 100_000, )));";
      Act "chat.bottom_pane .set_composer_text(\"make a \
       plan\".to_string(), Vec::new(), Vec::new());";
      Act "chat.pre_draw_tick();";
      Snapshot "assert_chatwidget_snapshot!( \"plan_draft_footer\", \
       normalize_snapshot_paths(render_bottom_popup(&chat, /*width*/ \
       80)) );" ]

(* src/chatwidget/tests/plan_mode.rs:88 *)
let plan_implementation_popup_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.on_plan_item_completed(\"- Step 1\\n- Step \
       2\\n\".to_string());";
      Act "chat.open_plan_implementation_prompt();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"plan_implementation_popup\", \
       popup);" ]

(* src/chatwidget/tests/plan_mode.rs:98 *)
let plan_implementation_popup_context_usage_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.set_token_info(Some(make_token_info( /*total_tokens*/ \
       90_000, /*context_window*/ 100_000, )));";
      Act "chat.on_plan_item_completed(\"- Step 1\\n- Step \
       2\\n\".to_string());";
      Act "chat.open_plan_implementation_prompt();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"plan_implementation_popup_context_usage\", \
       popup);" ]

(* src/chatwidget/tests/plan_mode.rs:111 *)
let plan_implementation_popup_yes_emits_submit_message_event () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.open_plan_implementation_prompt();";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::FollowTranscript));";
      Setup "let event = rx.try_recv().expect(\"expected AppEvent\");";
      Setup "let AppEvent::SubmitUserMessageWithMode { text, \
       collaboration_mode, } = event else { panic!(\"expected \
       SubmitUserMessageWithMode, got {event:?}\"); };";
      Check "assert_eq!( text, \
       plan_implementation::PLAN_IMPLEMENTATION_CODING_MESSAGE );";
      Check "assert_eq!(collaboration_mode.mode, Some(ModeKind::Default));" ]

(* src/chatwidget/tests/plan_mode.rs:134 *)
let plan_implementation_popup_clear_context_emits_clear_submit_event () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Setup "let plan_markdown = \"- Step 1\\n- Step 2\\n\";";
      Act "chat.on_plan_item_completed(plan_markdown.to_string());";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "chat.open_plan_implementation_prompt();";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let event = rx.try_recv().expect(\"expected AppEvent\");";
      Setup "let AppEvent::ImplementPlanInFreshSession { plan } = event \
       else { panic!(\"expected ImplementPlanInFreshSession, got \
       {event:?}\"); };";
      Check "assert_eq!(plan, plan_markdown);" ]

(* src/chatwidget/tests/plan_mode.rs:152 *)
let plan_implementation_clear_context_requires_default_mode_and_plan () =
  scenario
    [ Setup "let (chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Setup "let default_mask = \
       collaboration_modes::default_mode_mask(chat.model_catalog.as_ref()) \
       .expect(\"expected default collaboration mode\");";
      Setup "let params = plan_implementation::selection_view_params( \
       /*default_mask*/ None, Some(\"- Step\\n\"), \
       /*clear_context_usage_label*/ None, );";
      Check "assert_eq!( params.items[1].disabled_reason.as_deref(), \
       Some(plan_implementation::PLAN_IMPLEMENTATION_DEFAULT_UNAVAILABLE) \
       );";
      Setup "let params = plan_implementation::selection_view_params( \
       Some(default_mask.clone()), /*plan_markdown*/ None, \
       /*clear_context_usage_label*/ None, );";
      Check "assert_eq!( params.items[1].disabled_reason.as_deref(), \
       Some(plan_implementation::PLAN_IMPLEMENTATION_NO_APPROVED_PLAN) \
       );";
      Check "assert!(!params.items[1].actions.is_empty());";
      Check "assert_eq!( params.items[1].description.as_deref(), \
       Some(\"Fresh thread with this plan\") );";
      Setup "let params = plan_implementation::selection_view_params( \
       Some(default_mask), Some(\"- Step\\n\"), Some(\"89% used\"), \
       );";
      Check "assert_eq!( params.items[1].description.as_deref(), \
       Some(\"Start a fresh thread (current context: 89% used)\") );" ]

(* src/chatwidget/tests/plan_mode.rs:212 *)
let submit_user_message_with_mode_sets_coding_collaboration_mode () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let default_mode = \
       collaboration_modes::default_mode_mask(chat.model_catalog.as_ref()) \
       .expect(\"expected default collaboration mode\");";
      Act "chat.submit_user_message_with_mode(\"Implement the \
       plan.\".to_string(), default_mode);";
      Act "match next_submit_op(&mut op_rx) { Op::UserTurn { \
       collaboration_mode: Some(CollaborationMode { mode: \
       ModeKind::Default, .. }), .. } => {} other => ..." ]

(* src/chatwidget/tests/plan_mode.rs:237 *)
let reasoning_selection_in_plan_mode_opens_scope_prompt_event () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::plan_mask(chat.model_catalog.as_ref()) \
       .expect(\"expected plan collaboration mode\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Setup "let _ = drain_insert_history(&mut rx);";
      Snapshot "insta::assert_snapshot!(popup.trim_end().lines().last().unwrap().trim(), \
       @\"enter scope · s session · esc back\");";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let event = rx.try_recv().expect(\"expected AppEvent\");";
      Check "assert_matches!( event, AppEvent::OpenPlanReasoningScopePrompt \
       { model, effort: Some(_) } if model == \"gpt-5.5\" );" ]

(* src/chatwidget/tests/plan_mode.rs:268 *)
let reasoning_selection_in_plan_mode_without_effort_change_does_not_open_scope_prompt_event () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::plan_mask(chat.model_catalog.as_ref()) \
       .expect(\"expected plan collaboration mode\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "chat.open_reasoning_popup(preset);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::ApplyModelSelection { model, effort: Some(_) } if \
       model == \"gpt-5.5\" )), \"expected mo..." ]

(* src/chatwidget/tests/plan_mode.rs:296 *)
let reasoning_selection_in_plan_mode_matching_plan_effort_but_different_global_opens_scope_prompt () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::plan_mask(chat.model_catalog.as_ref()) \
       .expect(\"expected plan collaboration mode\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "chat.open_reasoning_popup(preset);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let event = rx.try_recv().expect(\"expected AppEvent\");";
      Check "assert_matches!( event, AppEvent::OpenPlanReasoningScopePrompt \
       { model, effort: Some(ReasoningEffortConfig::Medium) } if \
       model == \"gpt-5.5\" );" ]

(* src/chatwidget/tests/plan_mode.rs:327 *)
let reasoning_shortcut_in_plan_mode_updates_plan_override_without_prompt_or_persist () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::plan_mask(chat.model_catalog.as_ref()) \
       .expect(\"expected plan collaboration mode\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Setup "let _ = drain_insert_history(&mut rx);";
      Check "assert!( events .iter() .all(|event| !matches!(event, \
       AppEvent::OpenPlanReasoningScopePrompt { .. })), \"expected no \
       Plan reasoning scope prompt eve...";
      Check "assert!( events .iter() .all(|event| !matches!(event, \
       AppEvent::PersistPlanModeReasoningEffort(_))), \"expected no \
       Plan reasoning persistence event;...";
      Check "assert!( events .iter() .all(|event| !matches!(event, \
       AppEvent::PersistModelSelection { .. })), \"expected no global \
       model persistence event; events...";
      Check "assert!( events .iter() .all(|event| !matches!(event, \
       AppEvent::UpdateReasoningEffort(_))), \"expected no global \
       reasoning update event; events: {ev..." ]

(* src/chatwidget/tests/plan_mode.rs:374 *)
let advanced_reasoning_selection_in_plan_mode_uses_expected_scope () =
  scenario
    [ Act "for effort in [ReasoningEffortConfig::Ultra, \
       ReasoningEffortConfig::Max] { ... }";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::plan_mask(chat.model_catalog.as_ref()) \
       .expect(\"expected plan collaboration mode\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Act "if effort == ReasoningEffortConfig::Ultra { ... }";
      Check "assert!(events.iter().any(|event| matches!( event, \
       AppEvent::ApplyAdvancedReasoning { model, effort: \
       ReasoningEffortConfig::Ultra, } if model == \"g...";
      Check "assert!(events.iter().all(|event| !matches!( event, \
       AppEvent::OpenPlanReasoningScopePrompt { .. } | \
       AppEvent::PersistPlanModeReasoningEffort(_) | A..." ]

(* src/chatwidget/tests/plan_mode.rs:420 *)
let plan_mode_reasoning_override_is_marked_current_in_reasoning_popup () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::High));";
      Act "chat.set_plan_mode_reasoning_effort(Some(ReasoningEffortConfig::Low));";
      Setup "let plan_mask = \
       collaboration_modes::plan_mask(chat.model_catalog.as_ref()) \
       .expect(\"expected plan collaboration mode\");";
      Act "chat.open_reasoning_popup(preset);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!(popup.contains(\"Low (current)\"));";
      Check "assert!( !popup.contains(\"High (current)\"), \"expected Plan \
       override to drive current reasoning label, got: {popup}\" );" ]

(* src/chatwidget/tests/plan_mode.rs:443 *)
let reasoning_selection_in_plan_mode_model_switch_does_not_open_scope_prompt_event () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::plan_mask(chat.model_catalog.as_ref()) \
       .expect(\"expected plan collaboration mode\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Setup "let _ = drain_insert_history(&mut rx);";
      Act "chat.open_reasoning_popup(preset);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::ApplyModelSelection { model, effort: Some(_) } if \
       model == \"gpt-5.6-terra\" )), \"expec..." ]

(* src/chatwidget/tests/plan_mode.rs:469 *)
let plan_reasoning_scope_popup_all_modes_persists_global_and_plan_override () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.open_plan_reasoning_scope_prompt(\"gpt-5.5\".to_string(), \
       Some(ReasoningEffortConfig::High));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::UpdatePlanModeReasoningEffort(Some(ReasoningEffortConfig::High)) \
       )), \"expected plan o...";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::PersistPlanModeReasoningEffort(Some(ReasoningEffortConfig::High)) \
       )), \"expected updat...";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::PersistModelSelection { model, effort: \
       Some(ReasoningEffortConfig::High) } if model =..." ]

(* src/chatwidget/tests/plan_mode.rs:502 *)
let plan_mode_prompt_notification_uses_dedicated_type_name () =
  scenario
    [ Setup "let notification = Notification::PlanModePrompt { title: \
       PLAN_IMPLEMENTATION_TITLE.to_string(), };";
      Check "assert!(notification.allowed_for(&Notifications::Custom( \
       vec![\"plan-mode-prompt\".to_string(),] )));";
      Check "assert!(!notification.allowed_for(&Notifications::Custom(vec![ \
       \"approval-requested\".to_string(), ])));";
      Check "assert_eq!( notification.display(), format!(\"Plan mode \
       prompt: {PLAN_IMPLEMENTATION_TITLE}\") );" ]

(* src/chatwidget/tests/plan_mode.rs:520 *)
let open_plan_implementation_prompt_sets_pending_notification () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.local_settings.tui.notification_settings.notifications = \
       Notifications::Custom(vec![\"plan-mode-prompt\".to_string()]);";
      Act "chat.open_plan_implementation_prompt();";
      Check "assert_matches!( chat.pending_notification, \
       Some(Notification::PlanModePrompt { ref title }) if title == \
       PLAN_IMPLEMENTATION_TITLE );" ]

(* src/chatwidget/tests/plan_mode.rs:534 *)
let open_plan_reasoning_scope_prompt_sets_pending_notification () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.local_settings.tui.notification_settings.notifications = \
       Notifications::Custom(vec![\"plan-mode-prompt\".to_string()]);";
      Act "chat.open_plan_reasoning_scope_prompt(\"gpt-5.5\".to_string(), \
       Some(ReasoningEffortConfig::High));";
      Check "assert_matches!( chat.pending_notification, \
       Some(Notification::PlanModePrompt { ref title }) if title == \
       PLAN_MODE_REASONING_SCOPE_TITLE );" ]

(* src/chatwidget/tests/plan_mode.rs:548 *)
let agent_turn_complete_does_not_override_pending_plan_mode_prompt_notification () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.open_plan_implementation_prompt();";
      Act "chat.notify(Notification::AgentTurnComplete { response: \
       \"done\".to_string(), });";
      Check "assert_matches!( chat.pending_notification, \
       Some(Notification::PlanModePrompt { ref title }) if title == \
       PLAN_IMPLEMENTATION_TITLE );" ]

(* src/chatwidget/tests/plan_mode.rs:563 *)
let request_user_input_notification_overrides_pending_agent_turn_complete_notification () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.notify(Notification::AgentTurnComplete { response: \
       \"done\".to_string(), });";
      Act "chat.handle_request_user_input_now(crate::bottom_pane::UserInputRequest \
       { request_id: \
       codex_app_server_protocol::RequestId::String(\"call-1\".to_stri...";
      Check "assert_matches!( chat.pending_notification, \
       Some(Notification::PlanModePrompt { ref title }) if title == \
       \"Reasoning scope\" );" ]

(* src/chatwidget/tests/plan_mode.rs:593 *)
let delayed_user_input_notifies_and_is_discarded_on_disconnect () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.local_settings.tui.notification_settings.notifications = \
       Notifications::Custom(vec![\"plan-mode-prompt\".to_string()]);";
      Act "chat.handle_paste(\"draft\".to_string());";
      Act "chat.open_terminal_title_setup();";
      Act "chat.handle_request_user_input_now(crate::bottom_pane::UserInputRequest \
       { request_id: \
       codex_app_server_protocol::RequestId::String(\"call-1\".to_stri...";
      Check "assert_matches!( chat.pending_notification, \
       Some(Notification::PlanModePrompt { ref title }) if title == \
       \"Reasoning scope\" );";
      Act "chat.pause_for_disconnect();";
      Check "assert!(!chat.has_pending_protected_request());";
      Check "assert!(chat.active_view_accepts_input_when_disconnected());";
      Check "assert_eq!(chat.composer_text_with_pending(), \"draft\");" ]

(* src/chatwidget/tests/plan_mode.rs:629 *)
let plan_reasoning_scope_popup_mentions_selected_reasoning () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.set_plan_mode_reasoning_effort(Some(ReasoningEffortConfig::Low));";
      Act "chat.open_plan_reasoning_scope_prompt( \
       \"gpt-5.5\".to_string(), Some(ReasoningEffortConfig::Medium), \
       );";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!(popup.contains(\"Choose where to apply medium \
       reasoning.\"));";
      Check "assert!(popup.contains(\"Always use medium reasoning in Plan \
       mode\"));";
      Check "assert!(popup.contains(\"Apply to Plan mode override\"));";
      Check "assert!(popup.contains(\"Apply to global default and Plan mode \
       override\"));";
      Check "assert!( popup .split_whitespace() .collect::<String>() \
       .contains(\"user-chosenPlanoverride(low)\") );" ]

(* src/chatwidget/tests/plan_mode.rs:651 *)
let plan_reasoning_scope_popup_mentions_built_in_plan_default_when_no_override () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.open_plan_reasoning_scope_prompt( \
       \"gpt-5.5\".to_string(), Some(ReasoningEffortConfig::Medium), \
       );";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!( popup .split_whitespace() .collect::<String>() \
       .contains(\"built-inPlandefault(medium)\") );" ]

(* src/chatwidget/tests/plan_mode.rs:668 *)
let plan_reasoning_scope_popup_plan_only_does_not_update_all_modes_reasoning () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.open_plan_reasoning_scope_prompt(\"gpt-5.5\".to_string(), \
       Some(ReasoningEffortConfig::High));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!(events.iter().any(|event| matches!( event, \
       AppEvent::PersistPlanModeReasoningEffort(Some(ReasoningEffortConfig::High)) \
       )));";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::UpdatePlanModeReasoningEffort(Some(ReasoningEffortConfig::High)) \
       )), \"expected plan-o...";
      Check "assert!( events .iter() .all(|event| !matches!(event, \
       AppEvent::UpdateReasoningEffort(_))), \"did not expect \
       all-modes reasoning update; events: {ev..." ]

(* src/chatwidget/tests/plan_mode.rs:695 *)
let submit_user_message_with_mode_errors_when_mode_changes_during_running_turn () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.on_task_started();";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Check "assert_matches!(op_rx.try_recv(), Err(TryRecvError::Empty));";
      Setup "let rendered = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) \
       .collect::<Vec<_>>() .join(\"\\n\");";
      Check "assert!( rendered.contains(\"Cannot switch collaboration mode \
       while a turn is running.\"), \"expected running-turn error \
       message, got: {rendered:?}\" );" ]

(* src/chatwidget/tests/plan_mode.rs:723 *)
let submit_user_message_blocks_when_thread_model_is_unavailable () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_model(\"\");";
      Act "chat.bottom_pane .set_composer_text(\"hello\".to_string(), \
       Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_no_submit_op(&mut op_rx);";
      Setup "let rendered = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) \
       .collect::<Vec<_>>() .join(\"\\n\");";
      Check "assert!( rendered.contains(\"Thread model is unavailable.\"), \
       \"expected unavailable-model error, got: {rendered:?}\" );" ]

(* src/chatwidget/tests/plan_mode.rs:745 *)
let submit_user_message_with_mode_allows_same_mode_during_running_turn () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask.clone());";
      Act "chat.on_task_started();";
      Act "chat.submit_user_message_with_mode(\"Continue \
       planning.\".to_string(), plan_mask);";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       ModeKind::Plan);";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Act "match next_submit_op(&mut op_rx) { Op::UserTurn { \
       collaboration_mode: Some(CollaborationMode { mode: \
       ModeKind::Plan, .. }), .. } => {} other => { p..." ]

(* src/chatwidget/tests/plan_mode.rs:774 *)
let submit_user_message_with_mode_submits_when_plan_stream_is_not_active () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Setup "let default_mode = \
       collaboration_modes::default_mask(chat.model_catalog.as_ref()) \
       .expect(\"expected default collaboration mode\");";
      Act "chat.submit_user_message_with_mode(\"Implement the \
       plan.\".to_string(), default_mode);";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       expected_mode);";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Act "match next_submit_op(&mut op_rx) { Op::UserTurn { \
       collaboration_mode: Some(CollaborationMode { mode, .. }), .. } \
       => assert_eq!(mode, expected_mode)..." ]

(* src/chatwidget/tests/plan_mode.rs:803 *)
let plan_implementation_popup_skips_replayed_turn_complete () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.replay_thread_turns( vec![AppServerTurn { id: \
       \"turn-1\".to_string(), client_turn_id: None, root_turn_id: \
       None, items_view: codex_app_server_pro...";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!( !popup.contains(PLAN_IMPLEMENTATION_TITLE), \
       \"expected no plan popup for replayed turn, got {popup:?}\" );" ]

(* src/chatwidget/tests/plan_mode.rs:846 *)
let plan_implementation_popup_shows_once_when_replay_precedes_live_turn_complete () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.on_task_started();";
      Act "chat.on_plan_delta(\"- Step 1\\n- Step 2\\n\".to_string());";
      Act "complete_assistant_message( &mut chat, \"msg-plan-live-2\", \
       \"Plan details\", Some(MessagePhase::FinalAnswer), );";
      Act "handle_turn_completed(&mut chat, \"live-turn-complete-2\", \
       /*duration_ms*/ None);";
      Setup "let duplicate_popup = render_bottom_popup(&chat, /*width*/ \
       80);";
      Check "assert!( !duplicate_popup.contains(PLAN_IMPLEMENTATION_TITLE), \
       \"expected no prompt for duplicate live completion, got \
       {duplicate_popup:?}\" );" ]

(* src/chatwidget/tests/plan_mode.rs:926 *)
let plan_implementation_popup_skips_when_messages_queued () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.queue_user_message(\"Queued message\".into());";
      Act "chat.on_task_complete( Some(\"Plan details\".to_string()), \
       /*completion*/ None, /*from_replay*/ false, );";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!( !popup.contains(PLAN_IMPLEMENTATION_TITLE), \
       \"expected no plan popup with queued messages, got {popup:?}\" \
       );" ]

(* src/chatwidget/tests/plan_mode.rs:949 *)
let plan_implementation_popup_skips_without_proposed_plan () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.on_task_started();";
      Act "chat.on_plan_update(UpdatePlanArgs { explanation: None, plan: \
       vec![PlanItemArg { step: \"First\".to_string(), status: \
       StepStatus::Pending, }], });";
      Act "chat.on_task_complete( /*last_agent_message*/ None, \
       /*completion*/ None, /*from_replay*/ false, );";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!( !popup.contains(PLAN_IMPLEMENTATION_TITLE), \
       \"expected no plan popup without proposed plan output, got \
       {popup:?}\" );" ]

(* src/chatwidget/tests/plan_mode.rs:976 *)
let plan_implementation_popup_shows_after_proposed_plan_output () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.on_task_started();";
      Act "chat.on_plan_delta(\"- Step 1\\n- Step 2\\n\".to_string());";
      Act "chat.on_plan_item_completed(\"- Step 1\\n- Step \
       2\\n\".to_string());";
      Act "chat.on_task_complete( /*last_agent_message*/ None, \
       /*completion*/ None, /*from_replay*/ false, );";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!( popup.contains(PLAN_IMPLEMENTATION_TITLE), \"expected \
       plan popup after proposed plan output, got {popup:?}\" );" ]

(* src/chatwidget/tests/plan_mode.rs:998 *)
let plan_implementation_popup_skips_when_steer_follows_proposed_plan () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "complete_user_message(&mut chat, \"user-1\", \"Please \
       continue.\");";
      Act "chat.on_task_complete( /*last_agent_message*/ None, \
       /*completion*/ None, /*from_replay*/ false, );";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!( !popup.contains(PLAN_IMPLEMENTATION_TITLE), \
       \"expected no plan popup after a steer follows the plan, got \
       {popup:?}\" );" ]

(* src/chatwidget/tests/plan_mode.rs:1041 *)
let plan_implementation_popup_shows_after_new_plan_follows_steer () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.on_task_started();";
      Act "chat.on_plan_item_completed( \"- Revised plan \" .to_string(), \
       );";
      Act "chat.on_task_complete( /*last_agent_message*/ None, \
       /*completion*/ None, /*from_replay*/ false, );";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!( popup.contains(PLAN_IMPLEMENTATION_TITLE), \"expected \
       plan popup after a newer plan follows the steer, got \
       {popup:?}\" );" ]

(* src/chatwidget/tests/plan_mode.rs:1088 *)
let plan_implementation_popup_skips_when_rate_limit_prompt_pending () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.on_task_started();";
      Act "chat.on_task_complete( /*last_agent_message*/ None, \
       /*completion*/ None, /*from_replay*/ false, );";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!( popup.contains(\"Approaching rate limits\"), \
       \"expected rate limit popup, got {popup:?}\" );";
      Check "assert!( !popup.contains(PLAN_IMPLEMENTATION_TITLE), \
       \"expected plan popup to be skipped, got {popup:?}\" );" ]

(* src/chatwidget/tests/plan_mode.rs:1121 *)
let plan_completion_restores_status_indicator_after_streaming_plan_output () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.on_task_started();";
      Check "assert_eq!(chat.bottom_pane.status_indicator_visible(), true);";
      Check "assert_eq!(chat.bottom_pane.is_task_running(), true);";
      Act "chat.on_plan_item_completed(\"- Step 1\\n\".to_string());";
      Check "assert_eq!(chat.bottom_pane.status_indicator_visible(), true);";
      Check "assert_eq!(chat.bottom_pane.is_task_running(), true);" ]

(* src/chatwidget/tests/plan_mode.rs:1145 *)
let unterminated_plan_delta_does_not_redraw_unchanged_stream_tail () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.on_plan_delta(\"| Step | Owner |\\n\".to_string());";
      Check "assert!(chat.active_cell_is_stream_tail());";
      Act "chat.frame_requester = frame_requester;";
      Act "chat.on_plan_delta(\"| partial\".to_string());";
      Check "assert_eq!(chat.transcript.active_cell_revision, revision);";
      Check "assert!(matches!( draw_rx.try_recv(), \
       Err(tokio::sync::mpsc::error::TryRecvError::Empty) ));" ]

(* src/chatwidget/tests/plan_mode.rs:1167 *)
let submit_user_message_queues_while_compaction_turn_is_running () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.handle_server_notification( \
       ServerNotification::TurnStarted(TurnStartedNotification { \
       thread_id: thread_id.to_string(), turn: AppServerTurn { ...";
      Act "chat.submit_user_message(UserMessage::from(\"queued while \
       compacting\"));";
      Check "assert_eq!(chat.input_queue.pending_steers.len(), 1);";
      Check "assert!(chat.input_queue.pending_steers.is_empty());";
      Check "assert_eq!( chat.queued_user_message_texts(), vec![\"queued \
       while compacting\"] );";
      Act "chat.handle_server_notification( \
       ServerNotification::TurnCompleted(TurnCompletedNotification { \
       thread_id: thread_id.to_string(), turn: AppServerTur...";
      Act "match next_submit_op(&mut op_rx) { Op::UserTurn { items, .. } \
       => assert_eq!( items, vec![UserInput::Text { text: \"queued \
       while compacting\".to_strin..." ]

(* src/chatwidget/tests/plan_mode.rs:1249 *)
let install_plugin () =
  scenario
    [ Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ true);";
      Act "chat.bottom_pane \
       .set_plugin_mentions(Some(vec![codex_plugin::PluginCapabilitySummary \
       { config_name: id.to_string(), display_name: \"Sample \
       Plugin\"...." ]

(* src/chatwidget/tests/plan_mode.rs:1264 *)
let local_plugin_selection_survives_unparseable_links () =
  scenario
    [ Act "for (prefix, label) in [ (\"@sample Compare [@ref]( and \", \
       \"sample\"), (\"\", \"sample.tool\"), ] { ... }";
      Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let id = format!(\"{label}@test\");";
      Act "install_plugin(&mut chat, &id);";
      Setup "let path = format!(\"plugin://{id}\");";
      Act "chat.submit_user_message(UserMessage { text_elements: \
       vec![TextElement::new( (prefix.len()..text.len()).into(), \
       Some(format!(\"@{label}\")), )], text...";
      Setup "let Op::UserTurn { items, .. } = next_submit_op(&mut ops) else \
       { panic!(\"expected Op::UserTurn\"); };";
      Check "assert_eq!(mention_bindings_from_user_inputs(&items), \
       vec![binding]);";
      Check "assert_eq!( &items[1..], &[UserInput::Mention { name: \"Sample \
       Plugin\".into(), path }] );" ]

(* src/chatwidget/tests/plan_mode.rs:1305 *)
let oversized_plugin_link_preserves_draft_and_pauses_follow_ups () =
  scenario
    [ Setup "let plugin = UserMessage { text: \"$sample\".to_string(), \
       local_images: Vec::new(), remote_image_urls: Vec::new(), \
       text_elements: vec![TextElement::n...";
      Setup "let limit = \
       codex_protocol::user_input::MAX_USER_INPUT_TEXT_CHARS;";
      Act "for prefix in [\"! \", \" /new \", \" /xyz \", \"/plan ! \", \
       \"/plan /new \"] { ... }";
      Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "install_plugin(&mut chat, \"sample@test\");";
      Check "assert!(draft.text == original.text);";
      Check "assert_eq!(draft.command_prefix, original.command_prefix);";
      Check "assert_eq!(draft.text_elements, original.text_elements);";
      Check "assert_eq!(draft.mention_bindings, plugin.mention_bindings);" ]

(* src/chatwidget/tests/plan_mode.rs:1354 *)
let recalled_local_plugin_mentions_send_links_for_installed_plugins () =
  scenario
    [ Setup "let (mut chat, mut events, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.bottom_pane .set_history_metadata(thread_id, /*log_id*/ \
       1, /*entry_count*/ 1);";
      Act "install_plugin(&mut chat, \"sample@test\");";
      Setup "let saved = \"$sample or \
       [$sample](plugin://sample@test)-based\";";
      Check "assert_eq!(cell.message, \"$sample or $sample-based\");";
      Setup "let visible = TextElement::new((11..18).into(), \
       Some(\"$sample\".into()));";
      Check "assert_eq!(cell.text_elements, vec![visible]);";
      Check "assert!(std::iter::from_fn(|| \
       events.try_recv().ok()).any(|event| { matches!(event, \
       AppEvent::AppendMessageHistoryEntry { text, .. } if text == \
       sav..." ]

(* src/chatwidget/tests/plan_mode.rs:1411 *)
let enter_submits_when_plan_stream_is_not_active () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.on_task_started();";
      Act "chat.bottom_pane .set_composer_text(\"submitted \
       immediately\".to_string(), Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert!(chat.input_queue.queued_user_messages.is_empty());";
      Act "match next_submit_op(&mut op_rx) { Op::UserTurn { .. } => {} \
       other => panic!(\"expected Op::UserTurn, got {other:?}\"), }" ]

(* src/chatwidget/tests/plan_mode.rs:1432 *)
let collab_mode_shift_tab_cycles_only_when_idle () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let initial = chat.current_collaboration_mode().clone();";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::BackTab));";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       ModeKind::Plan);";
      Check "assert_eq!(chat.current_collaboration_mode(), &initial);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::BackTab));";
      Act "chat.on_task_started();";
      Setup "let before = chat.active_collaboration_mode_kind();";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::BackTab));";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), before);" ]

(* src/chatwidget/tests/plan_mode.rs:1451 *)
let mode_switch_surfaces_model_change_notification_when_effective_model_changes () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let default_model = chat.current_model().to_string();";
      Setup "let mut plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mode\");";
      Act "plan_mask.model = Some(\"gpt-5.6-luna\".to_string());";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.set_collaboration_mask(default_mask);";
      Setup "let default_messages = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) \
       .collect::<Vec<_>>() .join(\"\\n\");";
      Setup "let expected_default_message = format!(\"Model changed to \
       {default_model} default for Default mode.\");";
      Check "assert!( default_messages.contains(&expected_default_message), \
       \"expected Default-mode model switch notice, got: \
       {default_messages:?}\" );" ]

(* src/chatwidget/tests/plan_mode.rs:1490 *)
let mode_switch_surfaces_reasoning_change_notification_when_model_stays_same () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.6-terra\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::High));";
      Setup "let plan_mask = \
       collaboration_modes::plan_mask(chat.model_catalog.as_ref()) \
       .expect(\"expected plan collaboration mode\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Setup "let plan_messages = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) \
       .collect::<Vec<_>>() .join(\"\\n\");";
      Check "assert!( plan_messages.contains(\"Model changed to \
       gpt-5.6-terra medium for Plan mode.\"), \"expected \
       reasoning-change notice in Plan mode, got: {plan..." ]

(* src/chatwidget/tests/plan_mode.rs:1511 *)
let plan_slash_command_switches_to_plan_mode () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let initial = chat.current_collaboration_mode().clone();";
      Act "chat.dispatch_command(SlashCommand::Plan);";
      Act "while let Ok(event) = rx.try_recv() { ... }";
      Check "assert!( matches!(event, AppEvent::InsertHistoryCell(_)), \
       \"plan should not emit a non-history app event: {event:?}\" );";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       ModeKind::Plan);";
      Check "assert_eq!(chat.current_collaboration_mode(), &initial);" ]

(* src/chatwidget/tests/plan_mode.rs:1529 *)
let queued_plan_applies_to_the_next_prompt_without_steering_the_current_turn () =
  scenario
    [ Act "for command in [\"/plan\", \"/plan check releases\"] { ... }";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.insert_str(command);";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert_no_submit_op(&mut op_rx);";
      Act "handle_turn_completed(&mut chat, \"turn-1\", /*duration_ms*/ \
       None);";
      Check "assert_literal_plan_prompt( &chat, Ok(next_submit_op(&mut \
       op_rx)), \"check releases\".into(), );";
      Check "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/plan_mode.rs:1552 *)
let rejected_queued_plan_does_not_submit_the_following_prompt () =
  scenario
    [ Act "for command in [\"/plan\", \"/plan inspect this\"] { ... }";
      Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Act "chat.insert_str(command);";
      Act "if command == \"/plan\" { ... }";
      Check "assert_eq!(chat.composer_draft_snapshot(), draft);";
      Check "assert!(!chat.maybe_send_next_queued_input());";
      Check "assert_no_submit_op(&mut op_rx);";
      Check "assert_eq!(chat.queued_user_message_texts(), vec![\"later\"]);" ]

(* src/chatwidget/tests/plan_mode.rs:1583 *)
let queued_plan_retries_literal_prompt_after_image_failure_or_cancel () =
  scenario
    [ Act "for cancel in [false, true] { ... }";
      Setup "let (mut chat, mut rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.snapshot_local_images = true;";
      Act "handle_turn_started(&mut chat, \"turn\");";
      Act "chat.insert_str(\"/plan !echo example \");";
      Act "chat.handle_key_event(KeyCode::Backspace.into());";
      Check "assert_eq!( chat.bottom_pane.composer_text().trim_end(), \
       \"/plan !echo example\" );";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert_literal_plan_prompt(&chat, Ok(next_submit_op(&mut \
       ops)), \"!echo example\".into());" ]

(* src/chatwidget/tests/plan_mode.rs:1618 *)
let plan_slash_command_with_args_submits_prompt_in_plan_mode () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Act "chat.handle_thread_session(plan_test_session(ThreadId::new()));";
      Act "chat.bottom_pane .set_composer_text(\"/plan build the \
       plan\".to_string(), Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let items = match next_submit_op(&mut op_rx) { Op::UserTurn { \
       items, .. } => items, other => panic!(\"expected Op::UserTurn, \
       got {other:?}\"), };";
      Check "assert_eq!(items.len(), 1);";
      Check "assert_eq!( items[0], UserInput::Text { text: \"build the \
       plan\".to_string(), text_elements: Vec::new(), } );";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       ModeKind::Plan);" ]

(* src/chatwidget/tests/plan_mode.rs:1644 *)
let plan_slash_command_with_hidden_shell_paste_submits_literal_prompt () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let payload = paste_hidden_plan_shell_payload(&mut chat);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_literal_plan_prompt(&chat, op_rx.try_recv(), payload);" ]

(* src/chatwidget/tests/plan_mode.rs:1655 *)
let plan_slash_command_with_hidden_shell_paste_rejected_image_remains_literal () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let current_model = chat.current_model().to_string();";
      Setup "let mut models = \
       chat.model_catalog.try_list_models().expect(\"model \
       catalog\");";
      Act "models .iter_mut() .find(|model| model.model == current_model) \
       .expect(\"current model\") .input_modalities \
       .retain(|modality| *modality != InputModa...";
      Act "Arc::make_mut(&mut chat.model_catalog).set_models(models);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "chat.set_remote_image_urls(Vec::new());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_literal_plan_prompt(&chat, op_rx.try_recv(), payload);" ]

(* src/chatwidget/tests/plan_mode.rs:1678 *)
let plan_slash_command_with_hidden_shell_paste_unavailable_model_remains_literal () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let model = chat.current_model().to_string();";
      Act "chat.set_model(\"\");";
      Setup "let payload = paste_hidden_plan_shell_payload(&mut chat);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "chat.set_model(&model);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_literal_plan_prompt(&chat, op_rx.try_recv(), payload);" ]

(* src/chatwidget/tests/plan_mode.rs:1693 *)
let plan_slash_command_with_hidden_shell_paste_queued_during_turn_submits_literal_prompt () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Setup "let payload = paste_hidden_plan_shell_payload(&mut chat);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Tab, \
       KeyModifiers::NONE));";
      Check "assert_eq!( chat.input_queue .queued_user_messages .front() \
       .unwrap() .action, QueuedInputAction::ParseSlash );";
      Act "handle_turn_completed(&mut chat, \"turn-1\", /*duration_ms*/ \
       None);";
      Check "assert_literal_plan_prompt(&chat, op_rx.try_recv(), payload);" ]

(* src/chatwidget/tests/plan_mode.rs:1714 *)
let plan_slash_command_with_hidden_shell_paste_queued_before_session_submits_literal_prompt () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let payload = paste_hidden_plan_shell_payload(&mut chat);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "chat.queue_user_message(UserMessage::from(\"queued \
       follow-up\"));";
      Act "chat.finish_mcp_startup();";
      Check "assert_eq!( chat.queued_user_message_texts(), \
       vec![format!(\"/plan {payload}\"), \"queued \
       follow-up\".to_string()] );";
      Act "chat.handle_thread_session(plan_test_session(ThreadId::new()));";
      Check "assert_literal_plan_prompt(&chat, Ok(next_submit_op(&mut \
       op_rx)), payload);" ]

(* src/chatwidget/tests/plan_mode.rs:1731 *)
let rejected_initial_image_does_not_submit_later_queued_prompt () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let current_model = chat.current_model().to_string();";
      Setup "let mut models = \
       chat.model_catalog.try_list_models().expect(\"model \
       catalog\");";
      Act "models .iter_mut() .find(|model| model.model == current_model) \
       .expect(\"current model\") .input_modalities \
       .retain(|modality| *modality != InputModa...";
      Act "Arc::make_mut(&mut chat.model_catalog).set_models(models);";
      Setup "let mut initial_message = UserMessage::from(\"initial \
       prompt\");";
      Act "chat.handle_thread_session(session);";
      Check "assert_no_submit_op(&mut op_rx);";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"initial \
       prompt\");";
      Check "assert_eq!( chat.queued_user_message_texts(), vec![\"queued \
       follow-up\".to_string()] );" ]

(* src/chatwidget/tests/plan_mode.rs:1761 *)
let collaboration_modes_defaults_to_code_on_startup () =
  scenario
    [ Setup "let chat = make_startup_chat_with_cli_overrides(vec![( \
       \"features.collaboration_modes\".to_string(), \
       TomlValue::Boolean(true), )]) .await;";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       ModeKind::Default);";
      Check "assert_eq!( chat.current_model(), \
       get_model_offline_for_tests(chat.config.model.as_deref()) );" ]

(* src/chatwidget/tests/plan_mode.rs:1775 *)
let vim_mode_default_disabled_starts_composer_in_insert_mode () =
  scenario
    [ Setup "let chat = \
       make_startup_chat_with_cli_overrides(Vec::new()).await;";
      Check "assert!(!chat.bottom_pane.composer_is_vim_enabled());" ]

(* src/chatwidget/tests/plan_mode.rs:1781 *)
let vim_mode_default_enabled_starts_composer_in_insert_mode () =
  scenario
    [ Setup "let chat = make_startup_chat_with_cli_overrides(vec![( \
       \"tui.vim_mode_default\".to_string(), \
       TomlValue::Boolean(true), )]) .await;";
      Check "assert!(chat.bottom_pane.composer_is_vim_enabled());";
      Check "assert!(chat.composer_is_empty());";
      Setup "let mut chat = chat;";
      Setup "let empty_startup_draft = \
       chat.bottom_pane.composer_draft_snapshot();";
      Act "chat.restore_startup_draft(empty_startup_draft);";
      Act "chat.handle_key_event(KeyCode::Right.into());";
      Act "chat.handle_key_event(KeyCode::Esc.into());";
      Act "chat.handle_key_event(KeyCode::Char('.').into());";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"xx\");" ]

(* src/chatwidget/tests/plan_mode.rs:1800 *)
let make_startup_chat_with_cli_overrides () =
  scenario
    [ Setup "let codex_home = tempdir().expect(\"tempdir\");";
      Setup "let cfg = ConfigBuilder::default() \
       .codex_home(codex_home.path().to_path_buf()) \
       .cli_overrides(cli_overrides) .build() .await \
       .expect(\"config\");";
      Setup "let resolved_model = \
       get_model_offline_for_tests(cfg.model.as_deref());";
      Setup "let session_telemetry = test_session_telemetry(&cfg, \
       resolved_model.as_str());";
      Setup "let init = ChatWidgetInit { requires_openai_auth: true, \
       local_settings: crate::test_support::client_settings(&cfg), \
       config: cfg.clone(), frame_requ...";
      Act "ChatWidget::new_with_app_event(init)" ]

(* src/chatwidget/tests/plan_mode.rs:1839 *)
let set_model_updates_active_collaboration_mask () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.6-terra\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.set_model(\"gpt-5.6-luna\");";
      Check "assert_eq!(chat.current_model(), \"gpt-5.6-luna\");";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       ModeKind::Plan);" ]

(* src/chatwidget/tests/plan_mode.rs:1853 *)
let set_reasoning_effort_updates_active_collaboration_mask () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.6-terra\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.set_reasoning_effort(/*effort*/ None);";
      Check "assert_eq!( chat.current_reasoning_effort(), \
       Some(ReasoningEffortConfig::Medium) );";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       ModeKind::Plan);" ]

(* src/chatwidget/tests/plan_mode.rs:1870 *)
let set_reasoning_effort_does_not_override_active_plan_override () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.6-terra\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Act "chat.set_plan_mode_reasoning_effort(Some(ReasoningEffortConfig::High));";
      Setup "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::Low));";
      Check "assert_eq!( chat.current_reasoning_effort(), \
       Some(ReasoningEffortConfig::High) );";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       ModeKind::Plan);" ]

(* src/chatwidget/tests/plan_mode.rs:1888 *)
let collab_mode_applies_default_preset () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.bottom_pane .set_composer_text(\"hello\".to_string(), \
       Vec::new(), Vec::new());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "match next_submit_op(&mut op_rx) { Op::UserTurn { \
       collaboration_mode: Some(CollaborationMode { mode: \
       ModeKind::Default, .. }), .. } => {} other => ...";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       ModeKind::Default);";
      Check "assert_eq!(chat.current_collaboration_mode().mode, \
       ModeKind::Default);" ]

(* src/chatwidget/tests/plan_mode.rs:1914 *)
let plan_update_renders_history_cell () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let update = UpdatePlanArgs { explanation: Some(\"Adapting \
       plan\".to_string()), plan: vec![ PlanItemArg { step: \"Explore \
       codebase\".into(), status: St...";
      Act "chat.on_plan_update(update);";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert!(!cells.is_empty(), \"expected plan update cell to be \
       sent\");";
      Setup "let blob = lines_to_single_string(cells.last().unwrap());";
      Check "assert!( blob.contains(\"Updated Plan\"), \"missing plan \
       header: {blob:?}\" );";
      Check "assert!(blob.contains(\"Explore codebase\"));";
      Check "assert!(blob.contains(\"Implement feature\"));";
      Check "assert!(blob.contains(\"Write tests\"));" ]

let all_scenarios =
  [ paste_hidden_plan_shell_payload ();
    plan_test_session ();
    assert_literal_plan_prompt ();
    plan_draft_footer_snapshot ();
    plan_implementation_popup_snapshot ();
    plan_implementation_popup_context_usage_snapshot ();
    plan_implementation_popup_yes_emits_submit_message_event ();
    plan_implementation_popup_clear_context_emits_clear_submit_event ();
    plan_implementation_clear_context_requires_default_mode_and_plan ();
    submit_user_message_with_mode_sets_coding_collaboration_mode ();
    reasoning_selection_in_plan_mode_opens_scope_prompt_event ();
    reasoning_selection_in_plan_mode_without_effort_change_does_not_open_scope_prompt_event ();
    reasoning_selection_in_plan_mode_matching_plan_effort_but_different_global_opens_scope_prompt ();
    reasoning_shortcut_in_plan_mode_updates_plan_override_without_prompt_or_persist ();
    advanced_reasoning_selection_in_plan_mode_uses_expected_scope ();
    plan_mode_reasoning_override_is_marked_current_in_reasoning_popup ();
    reasoning_selection_in_plan_mode_model_switch_does_not_open_scope_prompt_event ();
    plan_reasoning_scope_popup_all_modes_persists_global_and_plan_override ();
    plan_mode_prompt_notification_uses_dedicated_type_name ();
    open_plan_implementation_prompt_sets_pending_notification ();
    open_plan_reasoning_scope_prompt_sets_pending_notification ();
    agent_turn_complete_does_not_override_pending_plan_mode_prompt_notification ();
    request_user_input_notification_overrides_pending_agent_turn_complete_notification ();
    delayed_user_input_notifies_and_is_discarded_on_disconnect ();
    plan_reasoning_scope_popup_mentions_selected_reasoning ();
    plan_reasoning_scope_popup_mentions_built_in_plan_default_when_no_override ();
    plan_reasoning_scope_popup_plan_only_does_not_update_all_modes_reasoning ();
    submit_user_message_with_mode_errors_when_mode_changes_during_running_turn ();
    submit_user_message_blocks_when_thread_model_is_unavailable ();
    submit_user_message_with_mode_allows_same_mode_during_running_turn ();
    submit_user_message_with_mode_submits_when_plan_stream_is_not_active ();
    plan_implementation_popup_skips_replayed_turn_complete ();
    plan_implementation_popup_shows_once_when_replay_precedes_live_turn_complete ();
    plan_implementation_popup_skips_when_messages_queued ();
    plan_implementation_popup_skips_without_proposed_plan ();
    plan_implementation_popup_shows_after_proposed_plan_output ();
    plan_implementation_popup_skips_when_steer_follows_proposed_plan ();
    plan_implementation_popup_shows_after_new_plan_follows_steer ();
    plan_implementation_popup_skips_when_rate_limit_prompt_pending ();
    plan_completion_restores_status_indicator_after_streaming_plan_output ();
    unterminated_plan_delta_does_not_redraw_unchanged_stream_tail ();
    submit_user_message_queues_while_compaction_turn_is_running ();
    install_plugin ();
    local_plugin_selection_survives_unparseable_links ();
    oversized_plugin_link_preserves_draft_and_pauses_follow_ups ();
    recalled_local_plugin_mentions_send_links_for_installed_plugins ();
    enter_submits_when_plan_stream_is_not_active ();
    collab_mode_shift_tab_cycles_only_when_idle ();
    mode_switch_surfaces_model_change_notification_when_effective_model_changes ();
    mode_switch_surfaces_reasoning_change_notification_when_model_stays_same ();
    plan_slash_command_switches_to_plan_mode ();
    queued_plan_applies_to_the_next_prompt_without_steering_the_current_turn ();
    rejected_queued_plan_does_not_submit_the_following_prompt ();
    queued_plan_retries_literal_prompt_after_image_failure_or_cancel ();
    plan_slash_command_with_args_submits_prompt_in_plan_mode ();
    plan_slash_command_with_hidden_shell_paste_submits_literal_prompt ();
    plan_slash_command_with_hidden_shell_paste_rejected_image_remains_literal ();
    plan_slash_command_with_hidden_shell_paste_unavailable_model_remains_literal ();
    plan_slash_command_with_hidden_shell_paste_queued_during_turn_submits_literal_prompt ();
    plan_slash_command_with_hidden_shell_paste_queued_before_session_submits_literal_prompt ();
    rejected_initial_image_does_not_submit_later_queued_prompt ();
    collaboration_modes_defaults_to_code_on_startup ();
    vim_mode_default_disabled_starts_composer_in_insert_mode ();
    vim_mode_default_enabled_starts_composer_in_insert_mode ();
    make_startup_chat_with_cli_overrides ();
    set_model_updates_active_collaboration_mask ();
    set_reasoning_effort_updates_active_collaboration_mask ();
    set_reasoning_effort_does_not_override_active_plan_override ();
    collab_mode_applies_default_preset ();
    plan_update_renders_history_cell () ]
