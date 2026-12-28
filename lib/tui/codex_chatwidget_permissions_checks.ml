(* ChatWidget permissions checks: body transcription.
   Upstream: src/chatwidget/tests/permissions.rs at 52baeae
   (56 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: approval/permissions popups, sandbox and
   network policy selection, guardian review and permission shortcut
   routing.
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

(* ---- src/chatwidget/tests/permissions.rs ---- *)

(* src/chatwidget/tests/permissions.rs:17 *)
let remote_windows_agent_permission_uses_server_selection () =
  scenario
    [ Setup "let preset = builtin_approval_presets() .into_iter() \
       .find(|preset| preset.id == \"auto\") .expect(\"Agent \
       preset\");";
      Setup "let (mut chat, mut events, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.windows_sandbox_host = \
       crate::app::WindowsSandboxHost::Remote;";
      Act "chat.windows_sandbox_config.mode = \
       Some(WindowsSandboxSetupMode::Elevated);";
      Setup "let actions = chat.permission_mode_actions( &preset, \
       \"Agent\".to_string(), ApprovalsReviewer::User, \
       /*profile_selection*/ None, /*return_to_permissions*/ \
       false,";
      Act "actions[0](&chat.app_event_tx);";
      Check "assert!(matches!(events.try_recv(), \
       Ok(AppEvent::CodexOp(_))));";
      Check "assert!(matches!( events.try_recv(), \
       Ok(AppEvent::UpdateAskForApprovalPolicy(_)) ));" ]

(* src/chatwidget/tests/permissions.rs:41 *)
let diff_profile_requires_a_matching_local_daemon_workspace () =
  scenario
    [ Act "use crate::branch_summary::PullRequestLookup;";
      Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_permission_profile_from_session_snapshot(PermissionProfileSnapshot::active( \
       PermissionProfile::read_only(), \
       ActivePermissionProfile::new(\"project\"), )) .unwra...";
      Check "assert_eq!(chat.diff_permission_profile(), None);";
      Check "assert_eq!(chat.diff_permission_profile(), None);";
      Check "assert_eq!(chat.diff_permission_profile().as_deref(), \
       Some(\"project\"));";
      Check "assert_eq!( chat.pull_request_lookup(), \
       PullRequestLookup::Profile(\"project\".into())";
      Check "assert_eq!(chat.diff_permission_profile(), None);";
      Check "assert_eq!(chat.diff_permission_profile(), None);";
      Check "assert_eq!(chat.pull_request_lookup(), \
       PullRequestLookup::Skip);" ]

(* src/chatwidget/tests/permissions.rs:118 *)
let permission_discovery_uses_server_catalog_for_remote_custom_selection () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config.explicit_permission_profile_mode = false;";
      Act "chat.set_permission_profile_from_session_snapshot(PermissionProfileSnapshot::active( \
       PermissionProfile::workspace_write(), \
       ActivePermissionProfile::new(\":workspace\"),...";
      Setup "let mut discovery = Discovery::local(&chat.config);";
      Act "discovery .profiles \
       .push(codex_app_server_protocol::PermissionProfileSummary \
       { id: \"server-only\".to_string(), description: \
       Some(\"Description from the connected server...";
      Act "discovery.requirements = Some( \
       serde_json::from_value(serde_json::json!({ \
       \"allowedApprovalsReviewers\": [\"user\"], \
       \"allowedPermissionProfiles\": {\":workspace\": true, \
       \"ser...";
      Act "chat.config.config_layer_stack = \
       requirements_stack(codex_config::ConfigRequirementsToml { \
       allowed_sandbox_modes: \
       Some(vec![codex_config::SandboxModeRequirement::ReadO...";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.open_permissions_popup();";
      Check "assert!(matches!( rx.try_recv().expect(\"server profile \
       selection\"), \
       AppEvent::SelectPermissionProfile(PermissionProfileSelection \
       { profile_id, .. }) if profile_id == \"..." ]

(* src/chatwidget/tests/permissions.rs:169 *)
let permissions_command_waits_for_covering_modal_before_selecting_profile () =
  scenario
    [ Setup "let (mut chat, mut events, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.select_permission_profile(BUILT_IN_PERMISSION_PROFILE_READ_ONLY);";
      Check "let request_id = assert_matches!( events.try_recv(), \
       Ok(AppEvent::FetchPermissionProfiles { request_id, .. }) \
       => request_id";
      Act "chat.bottom_pane.show_selection_view(SelectionViewParams { \
       view_id: Some(\"other-modal\"), title: Some(\"Other \
       modal\".to_string()), ..Default::default() });";
      Act "chat.on_permission_profiles_loaded(request_id, \
       Ok(Discovery::local(&chat.config)));";
      Check "assert_eq!(chat.bottom_pane.active_view_id(), \
       Some(\"other-modal\"));";
      Check "assert!(events.try_recv().is_err());";
      Check "assert_matches!( events.try_recv(), \
       Ok(AppEvent::SelectPermissionProfile(PermissionProfileSelection \
       { profile_id, .. })) if profile_id == \
       BUILT_IN_PERMISSION_PROFILE_R...";
      Check "assert_matches!(events.try_recv(), \
       Ok(AppEvent::SettingsSelectionClosed));" ]

(* src/chatwidget/tests/permissions.rs:199 *)
let cancelled_permissions_command_does_not_apply_after_later_modal () =
  scenario
    [ Setup "let (mut chat, mut events, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"follow-up\").into());";
      Act "chat.select_permission_profile(BUILT_IN_PERMISSION_PROFILE_READ_ONLY);";
      Check "let request_id = assert_matches!( events.try_recv(), \
       Ok(AppEvent::FetchPermissionProfiles { request_id, .. }) \
       => request_id";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Check "assert_matches!(events.try_recv(), \
       Ok(AppEvent::SettingsSelectionClosed));";
      Check "assert!(chat.input_queue.recovered_queue);";
      Check "assert_matches!(events.try_recv(), \
       Ok(AppEvent::SettingsSelectionClosed));";
      Check "assert!( events.try_recv().is_err(), \"cancelled profile \
       must not apply\"" ]

(* src/chatwidget/tests/permissions.rs:230 *)
let permissions_command_preserves_full_access_confirmation () =
  scenario
    [ Setup "let (mut chat, mut events, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::GuardianApproval, \
       /*enabled*/ true);";
      Check "let (preset, return_to_permissions, profile_selection) = \
       assert_matches!( events.try_recv(), \
       Ok(AppEvent::OpenFullAccessConfirmation { preset, \
       return_to_permissions, p...";
      Check "assert_matches!(events.try_recv(), \
       Ok(AppEvent::SettingsSelectionClosed));";
      Check "assert_matches!(events.try_recv(), \
       Ok(AppEvent::OpenPermissionsPopup));";
      Check "assert_matches!(events.try_recv(), \
       Ok(AppEvent::SettingsSelectionClosed));";
      Check "assert!(chat.inline_permission_profile_selection_pending());";
      Check "assert_matches!(events.try_recv(), \
       Ok(AppEvent::SettingsSelectionClosed));";
      Check "assert!(events.try_recv().is_err());" ]

(* src/chatwidget/tests/permissions.rs:276 *)
let permissions_command_rejects_disabled_profile () =
  scenario
    [ Setup "let (mut chat, mut events, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut discovery = Discovery::local(&chat.config);";
      Act "discovery.requirements = Some( \
       serde_json::from_value(serde_json::json!({ \
       \"allowedPermissionProfiles\": \
       {BUILT_IN_PERMISSION_PROFILE_READ_ONLY: false} })) \
       .unwrap(),";
      Act "chat.permission_discovery = Some(discovery);";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"follow-up\").into());";
      Act "chat.dispatch_command_with_args( \
       SlashCommand::Permissions, \
       BUILT_IN_PERMISSION_PROFILE_READ_ONLY.to_string(), \
       Vec::new(),";
      Check "let cell = assert_matches!(events.try_recv(), \
       Ok(AppEvent::InsertHistoryCell(cell)) => cell);";
      Snapshot "insta::assert_snapshot!( \
       \"permissions_command_disabled_profile\", \
       lines_to_single_string(&cell.display_lines(/*width*/ 80))";
      Check "assert_matches!(events.try_recv(), \
       Ok(AppEvent::SettingsSelectionClosed));";
      Check "assert!(chat.input_queue.recovered_queue);" ]

(* src/chatwidget/tests/permissions.rs:306 *)
let permissions_command_rejects_unknown_profile () =
  scenario
    [ Setup "let (mut chat, mut events, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.permission_discovery = \
       Some(Discovery::local(&chat.config));";
      Act "chat.dispatch_command_with_args( \
       SlashCommand::Permissions, \
       \"unknown-profile\".to_string(), Vec::new(),";
      Check "let cell = assert_matches!(events.try_recv(), \
       Ok(AppEvent::InsertHistoryCell(cell)) => cell);";
      Snapshot "insta::assert_snapshot!( \
       \"permissions_command_unknown_profile\", \
       lines_to_single_string(&cell.display_lines(/*width*/ 80))";
      Check "assert_matches!(events.try_recv(), \
       Ok(AppEvent::SettingsSelectionClosed));" ]

(* src/chatwidget/tests/permissions.rs:325 *)
let invalidating_inline_permission_discovery_recovers_queued_input () =
  scenario
    [ Setup "let (mut chat, mut events, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"follow-up\").into());";
      Act "chat.select_permission_profile(BUILT_IN_PERMISSION_PROFILE_READ_ONLY);";
      Check "let request_id = assert_matches!( events.try_recv(), \
       Ok(AppEvent::FetchPermissionProfiles { request_id, .. }) \
       => request_id";
      Act "chat.invalidate_permission_discovery();";
      Check "assert_matches!(events.try_recv(), \
       Ok(AppEvent::SettingsSelectionClosed));";
      Check "assert!(chat.input_queue.recovered_queue);";
      Act "chat.on_permission_profiles_loaded(request_id, \
       Ok(Discovery::local(&chat.config)));";
      Check "assert!(events.try_recv().is_err());" ]

(* src/chatwidget/tests/permissions.rs:346 *)
let inline_permission_discovery_retry_preserves_profile_id () =
  scenario
    [ Setup "let (mut chat, mut events, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.select_permission_profile(\"server-only\");";
      Check "let request_id = assert_matches!( events.try_recv(), \
       Ok(AppEvent::FetchPermissionProfiles { request_id, .. }) \
       => request_id";
      Act "chat.on_permission_profiles_loaded( request_id, \
       Err(\"Failed to load permissions: \
       disconnected\".to_string()),";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_matches!( events.try_recv(), \
       Ok(AppEvent::ResolvePermissionProfile { profile_id }) if \
       profile_id == \"server-only\"";
      Check "assert_eq!( chat.bottom_pane.active_view_id(), \
       Some(\"permission-profiles\")";
      Check "assert!(events.try_recv().is_err());" ]

(* src/chatwidget/tests/permissions.rs:373 *)
let permission_discovery_discards_stale_results_and_preserves_covering_modal () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config.explicit_permission_profile_mode = true;";
      Act "chat.open_permissions_popup();";
      Check "assert!(!chat.bottom_pane.has_active_view());";
      Check "assert!(chat.permission_popup_request_is_current(second));";
      Check "assert!(!chat.bottom_pane.has_active_view());";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, \
       AppEvent::SettingsSelectionClosed)), \"an invalidated menu \
       must settle the input hold\"";
      Check "assert!(chat.bottom_pane.has_active_view());";
      Check "assert!(!chat.bottom_pane.has_active_view());";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, \
       AppEvent::SettingsSelectionClosed)), \"resolving the \
       covering request must release the p..." ]

(* src/chatwidget/tests/permissions.rs:424 *)
let permission_discovery_failure_can_retry_and_empty_catalog_keeps_current_profile () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config.explicit_permission_profile_mode = true;";
      Act "chat.set_permission_profile_from_session_snapshot(PermissionProfileSnapshot::active( \
       PermissionProfile::workspace_write(), \
       ActivePermissionProfile::new(\"current-profil...";
      Act "chat.open_permissions_popup();";
      Setup "let request_id = \
       chat.permission_popup_request_id.unwrap();";
      Act "rx.try_recv().unwrap();";
      Act "chat.on_permission_profiles_loaded( request_id, \
       Err(\"Failed to load permissions: \
       disconnected\".to_string()),";
      Snapshot "assert_chatwidget_snapshot!( \
       \"permission_discovery_failure\", \
       render_bottom_popup(&chat, /*width*/ 80)";
      Check "assert!(matches!(rx.try_recv(), \
       Ok(AppEvent::OpenPermissionsPopup)));";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/chatwidget/tests/permissions.rs:459 *)
let app_server_workspace_write_profile () =
  scenario
    [ Act "PermissionProfile::Managed {";
      Act "network: NetworkSandboxPolicy::Restricted, file_system: \
       ManagedFileSystemPermissions::Restricted {";
      Act "entries: vec![ FileSystemSandboxEntry { path: \
       FileSystemPath::Special { value: \
       FileSystemSpecialPath::Root,";
      Act "access: FileSystemAccessMode::Read, missing_path_behavior: \
       None,";
      Act "FileSystemSandboxEntry {";
      Act "path: FileSystemPath::Special {";
      Act "value: FileSystemSpecialPath::ProjectRoots { subpath: None \
       },";
      Act "access: FileSystemAccessMode::Write, \
       missing_path_behavior: None,";
      Act "FileSystemSandboxEntry {";
      Act "], glob_scan_max_depth: None," ]

(* src/chatwidget/tests/permissions.rs:503 *)
let requirements_stack () =
  scenario
    [ Setup "let mut requirements_with_sources = \
       codex_config::ConfigRequirementsWithSources::default();";
      Act "requirements_with_sources \
       .merge_unset_fields(RequirementSource::Unknown, \
       requirements_toml.clone());";
      Setup "let requirements = \
       codex_config::ConfigRequirements::try_from(requirements_with_sources) \
       .expect(\"windows sandbox requirements\");";
      Act "ConfigLayerStack::new(Vec::new(), requirements, \
       requirements_toml) .expect(\"test config layer stack\")" ]

(* src/chatwidget/tests/permissions.rs:517 *)
let approvals_selection_popup_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::GuardianApproval, \
       /*enabled*/ false);";
      Act "chat.open_approvals_popup();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "insta::with_settings!({ snapshot_suffix => \"windows\" }, \
       { \
       assert_chatwidget_snapshot!(\"approvals_selection_popup\", \
       popup); });";
      Snapshot "assert_chatwidget_snapshot!(\"approvals_selection_popup\", \
       popup);" ]

(* src/chatwidget/tests/permissions.rs:533 *)
let profile_permissions_selection_popup_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config.explicit_permission_profile_mode = true;";
      Act "chat.config .permissions \
       .set_permission_profile_from_session_snapshot(PermissionProfileSnapshot::active( \
       PermissionProfile::workspace_write(), \
       ActivePermissionProfile...";
      Act "chat.open_permission_profiles_popup(Discovery::local(&chat.config));";
      Snapshot "assert_chatwidget_snapshot!( \
       \"profile_permissions_selection_popup\", \
       render_bottom_popup(&chat, /*width*/ 80)" ]

(* src/chatwidget/tests/permissions.rs:553 *)
let profile_permissions_selection_popup_with_disallowed_full_access_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config.explicit_permission_profile_mode = true;";
      Act "chat.config.config_layer_stack = \
       requirements_stack(codex_config::ConfigRequirementsToml { \
       allowed_sandbox_modes: Some(vec![ \
       codex_config::SandboxModeRequirement::Read...";
      Setup "let mut discovery = Discovery::local(&chat.config);";
      Act "discovery .profiles .iter_mut() .find(|profile| profile.id \
       == \":danger-full-access\") .unwrap() .allowed = false;";
      Act "chat.open_permission_profiles_popup(discovery);";
      Snapshot "assert_chatwidget_snapshot!( \
       \"profile_permissions_selection_popup_with_disallowed_full_access\", \
       render_bottom_popup(&chat, /*width*/ 80)" ]

(* src/chatwidget/tests/permissions.rs:580 *)
let profile_permissions_selection_popup_with_custom_profiles_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config.explicit_permission_profile_mode = true;";
      Act "chat.config.custom_permission_profiles = vec![ \
       PermissionProfileCatalogEntry { id: \
       \"locked-down\".to_string(), description: Some(\"Inspect \
       and patch only approved worksp...";
      Act "PermissionProfileCatalogEntry {";
      Act "id: \"web-enabled\".to_string(), description: \
       Some(\"Workspace profile with network \
       access.\".to_string()), allowed: false,";
      Act "];";
      Act "chat.config .permissions \
       .set_permission_profile_from_session_snapshot(PermissionProfileSnapshot::active( \
       PermissionProfile::workspace_write(), \
       ActivePermissionProfile...";
      Act "chat.open_permission_profiles_popup(Discovery::local(&chat.config));";
      Snapshot "assert_chatwidget_snapshot!( \
       \"profile_permissions_selection_popup_with_custom_profiles\", \
       render_bottom_popup(&chat, /*width*/ 80)" ]

(* src/chatwidget/tests/permissions.rs:612 *)
let profile_permissions_selection_emits_named_profile_event_only () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));";
      Act "chat.config.explicit_permission_profile_mode = true;";
      Act "chat.config .permissions \
       .set_permission_profile_from_session_snapshot(PermissionProfileSnapshot::active( \
       PermissionProfile::workspace_write(), \
       ActivePermissionProfile...";
      Act "chat.open_permission_profiles_popup(Discovery::local(&chat.config));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_eq!(events.len(), 1);";
      Check "assert!(chat.try_select_permission_profile( \
       &Discovery::local(&chat.config), \":ask-for-approval\", \
       /*requested_approval_policy*/ None, /*requested_reviewer*/ \
       None, ));";
      Check "assert!(matches!( event, \
       AppEvent::SelectPermissionProfile(PermissionProfileSelection \
       { profile_id, approval_policy: \
       Some(AskForApproval::OnRequest), approvals_reviewe...";
      Act "));" ]

(* src/chatwidget/tests/permissions.rs:655 *)
let profile_permissions_selection_emits_active_custom_profile () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config.explicit_permission_profile_mode = true;";
      Act "chat.config.custom_permission_profiles = \
       vec![PermissionProfileCatalogEntry { id: \
       \"locked-down\".to_string(), description: None, allowed: \
       true, }];";
      Act "chat.config .permissions \
       .set_permission_profile_from_session_snapshot(PermissionProfileSnapshot::active( \
       PermissionProfile::workspace_write(), \
       ActivePermissionProfile...";
      Act "chat.open_permission_profiles_popup(Discovery::local(&chat.config));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert_eq!(events.len(), 1);";
      Check "assert!(matches!( &events[0], \
       AppEvent::SelectPermissionProfile(PermissionProfileSelection \
       { profile_id, approval_policy: None, approvals_reviewer: \
       None, display_label..." ]

(* src/chatwidget/tests/permissions.rs:688 *)
let profile_permissions_selection_emits_auto_review_mode_event () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));";
      Act "chat.config.explicit_permission_profile_mode = true;";
      Act "chat.config .permissions \
       .set_permission_profile_from_session_snapshot(PermissionProfileSnapshot::active( \
       PermissionProfile::workspace_write(), \
       ActivePermissionProfile...";
      Act "chat.open_permission_profiles_popup(Discovery::local(&chat.config));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Check "assert_eq!(events.len(), 1);";
      Check "assert!(chat.try_select_permission_profile( \
       &Discovery::local(&chat.config), \":approve-for-me\", \
       /*requested_approval_policy*/ None, /*requested_reviewer*/ \
       None, ));";
      Check "assert!(matches!( event, \
       AppEvent::SelectPermissionProfile(PermissionProfileSelection \
       { profile_id, approval_policy: \
       Some(AskForApproval::OnRequest), approvals_reviewe...";
      Act "));" ]

(* src/chatwidget/tests/permissions.rs:732 *)
let permissions_command_selects_auto_review_mode () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));";
      Act "chat.config.explicit_permission_profile_mode = true;";
      Act "chat.set_feature_enabled(Feature::GuardianApproval, \
       /*enabled*/ true);";
      Act "chat.permission_discovery = \
       Some(Discovery::local(&chat.config));";
      Act "chat.select_permission_profile( \":workspace \
       --approval-policy on-request --reviewer auto_review\",";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::SelectPermissionProfile(PermissionProfileSelection \
       { profile_id, approval_policy: \
       Some(AskForApproval::OnRequest), approva..." ]

(* src/chatwidget/tests/permissions.rs:758 *)
let permissions_command_restores_quoted_profile_and_complete_settings () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let granular = AskForApproval::Granular {";
      Act "sandbox_approval: false, rules: true, skill_approval: \
       false, request_permissions: true, mcp_elicitations: false,";
      Act "chat.config.custom_permission_profiles = \
       vec![PermissionProfileCatalogEntry { id: \"team \
       review\".to_string(), description: None, allowed: true, \
       }];";
      Act "chat.permission_discovery = \
       Some(Discovery::local(&chat.config));";
      Setup "let policy = \
       serde_json::to_string(&granular).expect(\"granular policy \
       serializes\");";
      Act "chat.select_permission_profile(&format!( \"'team review' \
       --approval-policy='{policy}' --reviewer user\" ));";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::SelectPermissionProfile(PermissionProfileSelection \
       { profile_id, approval_policy: Some(actual_policy), \
       approvals_reviewer:...";
      Act "&& actual_policy == granular" ]

(* src/chatwidget/tests/permissions.rs:793 *)
let permissions_command_rejects_unavailable_auto_review_and_settles_input () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::GuardianApproval, \
       /*enabled*/ false);";
      Act "chat.permission_discovery = \
       Some(Discovery::local(&chat.config));";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"follow-up\").into());";
      Act "chat.select_permission_profile(\":workspace \
       --reviewer=auto_review\");";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!( events .iter() .all(|event| !matches!(event, \
       AppEvent::SelectPermissionProfile(_)))";
      Check "assert!( events .iter() .any(|event| matches!(event, \
       AppEvent::SettingsSelectionClosed))";
      Check "assert!(chat.input_queue.recovered_queue);" ]

(* src/chatwidget/tests/permissions.rs:818 *)
let invalid_permissions_arguments_settle_suppressed_input () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.input_queue .queued_user_messages \
       .push_back(UserMessage::from(\"follow-up\").into());";
      Act "chat.set_queue_autosend_suppressed(/*suppressed*/ true);";
      Act "chat.select_permission_profile(\":workspace \
       --reviewer=bogus\");";
      Check "assert!(chat.input_queue.recovered_queue);";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, \
       AppEvent::SettingsSelectionClosed))" ]

(* src/chatwidget/tests/permissions.rs:835 *)
let profile_permissions_full_access_always_opens_confirmation () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config.explicit_permission_profile_mode = true;";
      Act "chat.set_feature_enabled(Feature::GuardianApproval, \
       /*enabled*/ false);";
      Act "chat.local_settings.notices.hide_full_access_warning = \
       Some(true);";
      Act "chat.open_permission_profiles_popup(Discovery::local(&chat.config));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Up));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_eq!(events.len(), 1);";
      Check "assert!(matches!( &events[0], \
       AppEvent::OpenFullAccessConfirmation { preset, \
       return_to_permissions: true, profile_selection: \
       Some(PermissionProfileSelection { profile_...";
      Act "display_label, }), } if preset.id == \"full-access\" && \
       profile_id == \
       BUILT_IN_PERMISSION_PROFILE_DANGER_FULL_ACCESS && \
       display_label == \"Full Access\" ));" ]

(* src/chatwidget/tests/permissions.rs:867 *)
let approvals_selection_popup_snapshot_windows_degraded_sandbox () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.windows_sandbox_local_server = true;";
      Act "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));";
      Act "chat.open_approvals_popup();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!( popup.contains(\"Ask for approval (non-admin \
       sandbox)\"), \"expected degraded sandbox label in \
       approvals popup: {popup}\"";
      Check "assert!( popup.contains(\"/setup-default-sandbox\"), \
       \"expected setup hint in approvals popup: {popup}\"";
      Check "assert!( popup.contains(\"non-admin sandbox\"), \"expected \
       degraded sandbox note in approvals popup: {popup}\"";
      Check "assert!(chat.builtin_command_flags().allow_elevate_sandbox);";
      Check "assert!(!chat.builtin_command_flags().allow_elevate_sandbox);" ]

(* src/chatwidget/tests/permissions.rs:895 *)
let preset_matching_accepts_workspace_write_with_extra_roots () =
  scenario
    [ Setup "let preset = builtin_approval_presets() .into_iter() \
       .find(|p| p.id == \"auto\") .expect(\"auto preset \
       exists\");";
      Setup "let current_profile = \
       app_server_workspace_write_profile(test_path_buf(\"/tmp/extra\").abs());";
      Setup "let cwd = test_path_buf(\"/tmp/project\").abs();";
      Check "assert!( ChatWidget::preset_matches_current( \
       AskForApproval::OnRequest, &current_profile, \
       cwd.as_path(), &preset ), \"WorkspaceWrite with extra \
       roots should still match...";
      Check "assert!( !ChatWidget::preset_matches_current( \
       AskForApproval::Never, &current_profile, cwd.as_path(), \
       &preset ), \"approval mismatch should prevent matching the \
       preset\"" ]

(* src/chatwidget/tests/permissions.rs:924 *)
let preset_matching_does_not_treat_non_cwd_writable_profile_as_read_only () =
  scenario
    [ Setup "let preset = builtin_approval_presets() .into_iter() \
       .find(|p| p.id == \"read-only\") .expect(\"read-only \
       preset exists\");";
      Setup "let current_profile: PermissionProfile = \
       PermissionProfile::Managed {";
      Act "network: NetworkSandboxPolicy::Restricted, file_system: \
       ManagedFileSystemPermissions::Restricted {";
      Act "entries: vec![ FileSystemSandboxEntry { path: \
       FileSystemPath::Special { value: \
       FileSystemSpecialPath::Root,";
      Act "access: FileSystemAccessMode::Read, missing_path_behavior: \
       None,";
      Act "FileSystemSandboxEntry {";
      Act "path: FileSystemPath::Path {";
      Act "path: test_path_buf(\"/tmp/writable\").abs().into(),";
      Act "access: FileSystemAccessMode::Write, \
       missing_path_behavior: None,";
      Check "assert!( !ChatWidget::preset_matches_current( \
       AskForApproval::OnRequest, &current_profile, \
       cwd.as_path(), &preset ), \"profiles with any writable \
       root should not be cla..." ]

(* src/chatwidget/tests/permissions.rs:965 *)
let full_access_confirmation_popup_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let preset = builtin_approval_presets() .into_iter() \
       .find(|preset| preset.id == \"full-access\") \
       .expect(\"full access preset\");";
      Act "chat.open_full_access_confirmation( preset, \
       /*return_to_permissions*/ false, /*profile_selection*/ \
       None,";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"full_access_confirmation_popup\", \
       popup);" ]

(* src/chatwidget/tests/permissions.rs:982 *)
let windows_auto_mode_prompt_requests_enabling_sandbox_feature () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let preset = builtin_approval_presets() .into_iter() \
       .find(|preset| preset.id == \"auto\") .expect(\"auto \
       preset\");";
      Act "chat.open_windows_sandbox_enable_prompt(preset, \
       /*profile_selection*/ None);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 120);";
      Check "assert!( popup.contains(\"requires Administrator \
       permissions\"), \"expected auto mode prompt to mention \
       Administrator permissions, popup: {popup}\"";
      Check "assert!( popup.contains(\"Use non-admin sandbox\"), \
       \"expected auto mode prompt to include non-admin fallback \
       option, popup: {popup}\"" ]

(* src/chatwidget/tests/permissions.rs:1003 *)
let startup_prompts_for_windows_sandbox_when_agent_requested () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let cwd = tempfile::tempdir().unwrap();";
      Act "chat.config = \
       crate::legacy_core::config::ConfigBuilder::default() \
       .codex_home(chat.config.codex_home.to_path_buf()) \
       .loader_overrides(codex_config::LoaderOverrides::w...";
      Act "cwd: Some(cwd.path().to_path_buf()), ..Default::default() \
       }) .build() .await .unwrap();";
      Check "assert!(chat.config.config_layer_stack.is_projectless());";
      Check "assert!( popup.contains(\"requires Administrator \
       permissions\"), \"expected startup prompt to mention \
       Administrator permissions: {popup}\"";
      Check "assert!( popup.contains(\"Set up default sandbox\"), \
       \"expected startup prompt to offer default sandbox setup: \
       {popup}\"";
      Check "assert!( popup.contains(\"Use non-admin sandbox\"), \
       \"expected startup prompt to offer non-admin fallback: \
       {popup}\"";
      Check "assert!( popup.contains(\"Quit\"), \"expected startup \
       prompt to offer quit action: {popup}\"";
      Check "assert_eq!(preset.approval, approval);" ]

(* src/chatwidget/tests/permissions.rs:1066 *)
let startup_windows_sandbox_prompt_blocks_disallowed_unelevated_fallback () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_windows_sandbox_mode(/*mode*/ None);";
      Act "chat.windows_sandbox_config.requirements = \
       Some(Some(vec![WindowsSandboxSetupMode::Elevated]));";
      Act "chat.maybe_prompt_windows_sandbox_enable(/*show_now*/ \
       true);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 120);";
      Check "assert!( popup.contains(\"Your organization requires the \
       default Codex agent sandbox\"), \"expected required \
       sandbox prompt copy: {popup}\"";
      Check "assert!( !popup.contains(\"Use non-admin sandbox\"), \
       \"expected required sandbox prompt to hide non-admin \
       fallback: {popup}\"" ]

(* src/chatwidget/tests/permissions.rs:1086 *)
let windows_sandbox_help_links_keep_complete_wrapped_destinations () =
  scenario
    [ Setup "let url = \"https://developers.openai.com/codex/windows\";";
      Setup "for fallback in [false, true] {";
      Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let preset = builtin_approval_presets() .into_iter() \
       .find(|preset| preset.id == \"auto\") .unwrap();";
      Act "if fallback {";
      Act "chat.open_windows_sandbox_fallback_prompt(preset, \
       /*profile_selection*/ None);";
      Act "} else {";
      Check "let linked = buf .content .iter() .filter(|cell| \
       cell.symbol().contains(\"\\x1b]8;;\")) .map(|cell| { \
       assert!(cell.symbol().starts_with(&format!(\"\\x1b]8;;{url}\\x07\"))); \
       c...";
      Check "assert_eq!(linked, url);";
      Snapshot "insta::assert_snapshot!(\"windows_sandbox_wrapped_help_url\", \
       visible);" ]

(* src/chatwidget/tests/permissions.rs:1129 *)
let windows_sandbox_required_enable_prompt_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.windows_sandbox_config.requirements = \
       Some(Some(vec![WindowsSandboxSetupMode::Elevated]));";
      Setup "let preset = builtin_approval_presets() .into_iter() \
       .find(|preset| preset.id == \"auto\") .expect(\"auto \
       preset\");";
      Act "chat.open_windows_sandbox_enable_prompt(preset, \
       /*profile_selection*/ None);";
      Snapshot "assert_chatwidget_snapshot!( \
       \"windows_sandbox_required_enable_prompt\", \
       render_bottom_popup(&chat, /*width*/ 120)" ]

(* src/chatwidget/tests/permissions.rs:1147 *)
let windows_sandbox_required_enable_prompt_reopens_on_cancel_when_unelevated_allowed () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.windows_sandbox_config.mode = \
       Some(WindowsSandboxSetupMode::Elevated);";
      Act "chat.windows_sandbox_config.requirements = Some(Some(vec![ \
       WindowsSandboxSetupMode::Elevated, \
       WindowsSandboxSetupMode::Unelevated, ]));";
      Setup "let preset = builtin_approval_presets() .into_iter() \
       .find(|preset| preset.id == \"auto\") .expect(\"auto \
       preset\");";
      Act "chat.open_windows_sandbox_enable_prompt(preset, \
       /*profile_selection*/ None);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Check "assert!(matches!( rx.try_recv(), \
       Ok(AppEvent::OpenWindowsSandboxEnablePrompt { .. }) ));" ]

(* src/chatwidget/tests/permissions.rs:1170 *)
let fragmented_terminal_response_cannot_select_non_admin_windows_sandbox () =
  scenario
    [ Setup "for use_fallback_prompt in [false, true] {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let preset = builtin_approval_presets() .into_iter() \
       .find(|preset| preset.id == \"auto\") .expect(\"auto \
       preset\");";
      Act "if use_fallback_prompt {";
      Act "chat.open_windows_sandbox_fallback_prompt(preset, \
       /*profile_selection*/ None);";
      Act "} else {";
      Act "chat.open_windows_sandbox_enable_prompt(preset, \
       /*profile_selection*/ None);";
      Check "assert!( !matches!( rx.try_recv(), \
       Ok(AppEvent::BeginWindowsSandboxLegacySetup { .. }) ), \"a \
       fragmented terminal response must not choose the non-admin \
       sandbox\"";
      Check "assert!(chat.has_active_view());";
      Check "assert!(matches!( rx.try_recv(), \
       Ok(AppEvent::BeginWindowsSandboxLegacySetup { .. }) ));" ]

(* src/chatwidget/tests/permissions.rs:1205 *)
let windows_sandbox_setup_starts_a_fresh_status_clock () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane \
       .reset_status_timer(Duration::from_secs(/*secs*/ 125));";
      Act "chat.show_windows_sandbox_setup_status();";
      Setup "let setup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!(setup.contains(\"Setting up sandbox\"));";
      Check "assert!(setup.contains(\"(0s\"));";
      Snapshot "assert_chatwidget_snapshot!( \
       \"windows_sandbox_setup_fresh_clock\", \
       setup.replace(&chat.config.cwd.display().to_string(), \
       \"[CWD]\")";
      Act "chat.clear_windows_sandbox_setup_status();";
      Check "assert!(working.contains(\"Working\"));";
      Check "assert!(!working.contains(\"Setting up sandbox\"));" ]

(* src/chatwidget/tests/permissions.rs:1227 *)
let required_windows_sandbox_setup_defers_configured_initial_prompt () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let initial_prompt = \"fix required sandbox \
       startup\".to_string();";
      Act "chat.windows_sandbox_config.mode = \
       Some(WindowsSandboxSetupMode::Elevated);";
      Act "chat.windows_sandbox_config.requirements = Some(Some(vec![ \
       WindowsSandboxSetupMode::Elevated, \
       WindowsSandboxSetupMode::Unelevated, ]));";
      Act "chat.initial_user_message = \
       create_initial_user_message(Some(initial_prompt.clone()), \
       Vec::new(), Vec::new());";
      Act "chat.handle_thread_session(crate::session_state::ThreadSessionState \
       { read_only_history: false, thread_settings_confirmed: \
       true, confirmed_permissions: None, default_e...";
      Check "assert!(chat.initial_user_message.is_some());";
      Check "assert!( !matches!(op, Op::UserTurn { .. }), \"required \
       sandbox setup should hold the configured initial prompt\"";
      Check "panic!(\"expected initial prompt submission after setup is \
       no longer required\");";
      Check "assert_eq!( items, vec![UserInput::Text { text: \
       initial_prompt, text_elements: Vec::new(), }]" ]

(* src/chatwidget/tests/permissions.rs:1292 *)
let mixed_executors_restore_required_sandbox_prompt_without_submitting () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.windows_sandbox_local_server = true;";
      Check "assert!(chat.initial_user_message.is_some());";
      Check "assert_eq!(chat.composer_text_with_pending(), \"\");";
      Check "assert!(op_rx.try_recv().is_err());";
      Check "panic!(\"expected initial prompt submission after \
       unrestricted policy loads\");";
      Check "assert_eq!( items, vec![UserInput::Text { text: \"review \
       this\".to_string(), text_elements: Vec::new(), }]";
      Check "assert_eq!(chat.composer_text_with_pending(), \"review \
       this\");";
      Act "assert_no_submit_op(&mut op_rx);" ]

(* src/chatwidget/tests/permissions.rs:1329 *)
let windows_sandbox_required_fallback_prompt_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.windows_sandbox_config.requirements = \
       Some(Some(vec![WindowsSandboxSetupMode::Elevated]));";
      Setup "let preset = builtin_approval_presets() .into_iter() \
       .find(|preset| preset.id == \"auto\") .expect(\"auto \
       preset\");";
      Act "chat.open_windows_sandbox_fallback_prompt(preset, \
       /*profile_selection*/ None);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 120);";
      Snapshot "assert_chatwidget_snapshot!(\"windows_sandbox_required_fallback_prompt\", \
       popup);" ]

(* src/chatwidget/tests/permissions.rs:1346 *)
let startup_does_not_prompt_for_windows_sandbox_when_not_requested () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_windows_sandbox_mode(/*mode*/ None);";
      Act "chat.maybe_prompt_windows_sandbox_enable(/*show_now*/ \
       false);";
      Check "assert!( chat.bottom_pane.no_modal_or_popup_active(), \
       \"expected no startup sandbox NUX popup when startup \
       trigger is false\"" ]

(* src/chatwidget/tests/permissions.rs:1359 *)
let approvals_popup_shows_disabled_presets () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.config.permissions.approval_policy = \
       Constrained::new( AskForApproval::OnRequest.to_core(), \
       |candidate| match AskForApproval::from(*candidate) { \
       AskForApproval::O...";
      Act ")),";
      Act ") .expect(\"construct constrained approval policy\");";
      Act "chat.open_approvals_popup();";
      Setup "let width = 80;";
      Setup "let height = chat.desired_height(width);";
      Setup "let mut terminal = \
       ratatui::Terminal::new(VT100Backend::new(width, \
       height)).expect(\"create terminal\");";
      Check "assert!( collapsed.contains(\"(disabled)\"), \"disabled \
       preset label should be shown\"";
      Check "assert!( collapsed.contains(\"this message should be \
       printed in the description\"), \"disabled preset reason \
       should be shown\"" ]

(* src/chatwidget/tests/permissions.rs:1396 *)
let approvals_popup_navigation_skips_disabled () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::GuardianApproval, \
       /*enabled*/ false);";
      Act "chat.config.permissions.approval_policy = \
       Constrained::new( AskForApproval::OnRequest.to_core(), \
       |candidate| match AskForApproval::from(*candidate) { \
       AskForApproval::O...";
      Check "let disabled_shortcut = disabled_shortcut \
       .unwrap_or_else(|| panic!(\"expected at least one disabled \
       selection row: {popup}\"));";
      Check "assert!( !selected_disabled, \"navigation should skip \
       disabled rows: {popup}\"";
      Check "assert!( screen.contains(\"Update Model Permissions\"), \
       \"popup should remain open after selecting a disabled \
       entry\"";
      Check "assert!( op_rx.try_recv().is_err(), \"no actions should be \
       dispatched yet\"";
      Check "assert!(rx.try_recv().is_err(), \"no history should be \
       emitted\");";
      Check "assert!( app_events.iter().any(|ev| matches!( ev, \
       AppEvent::CodexOp(Op::OverrideTurnContext { \
       approval_policy: Some(AskForApproval::OnRequest), .. }) \
       )), \"enter should...";
      Check "assert!( !app_events.iter().any(|ev| matches!( ev, \
       AppEvent::CodexOp(Op::OverrideTurnContext { \
       approval_policy: Some(AskForApproval::Never), .. }) )), \
       \"disabled preset..." ]

(* src/chatwidget/tests/permissions.rs:1492 *)
let permissions_selection_emits_history_cell_when_selection_changes () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));";
      Act "chat.set_feature_enabled(Feature::GuardianApproval, \
       /*enabled*/ true);";
      Act "chat.open_permissions_popup();";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!( cells.len(), 1, \"expected one permissions \
       selection history cell\"";
      Setup "let rendered = lines_to_single_string(&cells[0]);";
      Check "assert!( rendered.contains(\"Permissions updated to\"), \
       \"expected permissions selection history message, got: \
       {rendered}\"" ]

(* src/chatwidget/tests/permissions.rs:1517 *)
let permissions_selection_history_snapshot_after_mode_switch () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));";
      Act "chat.set_feature_enabled(Feature::GuardianApproval, \
       /*enabled*/ false);";
      Act "chat.open_permissions_popup();";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let (preset, return_to_permissions, profile_selection) = \
       std::iter::from_fn(|| rx.try_recv().ok()) \
       .find_map(|event| match event { \
       AppEvent::OpenFullAccessConfirmation...";
      Check "assert_eq!(cells.len(), 1, \"expected one mode-switch \
       history cell\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"permissions_selection_history_after_mode_switch\", \
       lines_to_single_string(&cells[0])" ]

(* src/chatwidget/tests/permissions.rs:1553 *)
let permissions_selection_history_snapshot_full_access_to_default () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.windows_sandbox_local_server = true;";
      Act "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));";
      Act "chat.config .permissions .approval_policy \
       .set(AskForApproval::Never.to_core()) .expect(\"set \
       approval policy\");";
      Act "chat.config .permissions \
       .set_permission_profile(PermissionProfile::Disabled) \
       .expect(\"set permission profile\");";
      Act "chat.open_permissions_popup();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 120);";
      Check "assert_eq!(cells.len(), 1, \"expected one mode-switch \
       history cell\");";
      Snapshot "insta::with_settings!({ snapshot_suffix => \"windows\" }, \
       { assert_chatwidget_snapshot!( \
       \"permissions_selection_history_full_access_to_default\", \
       lines_to_single_string(&...";
      Snapshot "assert_chatwidget_snapshot!( \
       \"permissions_selection_history_full_access_to_default\", \
       lines_to_single_string(&cells[0])" ]

(* src/chatwidget/tests/permissions.rs:1595 *)
let permissions_selection_emits_history_cell_when_current_is_selected () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));";
      Act "chat.config .permissions .approval_policy \
       .set(AskForApproval::OnRequest.to_core()) .expect(\"set \
       approval policy\");";
      Act "chat.config .permissions \
       .set_permission_profile(PermissionProfile::workspace_write()) \
       .expect(\"set permission profile\");";
      Act "chat.open_permissions_popup();";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!( cells.len(), 1, \"expected history cell even \
       when selecting current permissions\"";
      Setup "let rendered = lines_to_single_string(&cells[0]);";
      Check "assert!( rendered.contains(\"Permissions updated to\"), \
       \"expected permissions update history message, got: \
       {rendered}\"" ]

(* src/chatwidget/tests/permissions.rs:1628 *)
let permissions_selection_hides_auto_review_when_feature_disabled () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));";
      Act "chat.set_feature_enabled(Feature::GuardianApproval, \
       /*enabled*/ false);";
      Act "chat.open_permissions_popup();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 120);";
      Check "assert!( !popup.contains(\"Approve for me\"), \"expected \
       Approve for me to stay hidden until the feature is \
       enabled: {popup}\"";
      Check "assert!(!chat.try_select_permission_profile( \
       &Discovery::local(&chat.config), \":approve-for-me\", \
       /*requested_approval_policy*/ None, /*requested_reviewer*/ \
       None, ));";
      Check "let cell = assert_matches!(rx.try_recv(), \
       Ok(AppEvent::InsertHistoryCell(cell)) => cell);";
      Snapshot "insta::assert_snapshot!(lines_to_single_string(&cell.display_lines(/*width*/ \
       120)), @\"■ Approve for me is unavailable. Run \
       `/permissions` to see available profiles.\");" ]

(* src/chatwidget/tests/permissions.rs:1653 *)
let permissions_selection_hides_auto_review_when_feature_disabled_even_if_auto_review_is_active () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));";
      Act "chat.set_feature_enabled(Feature::GuardianApproval, \
       /*enabled*/ false);";
      Act "chat.config.approvals_reviewer = \
       ApprovalsReviewer::AutoReview;";
      Act "chat.config .permissions .approval_policy \
       .set(AskForApproval::OnRequest.to_core()) .expect(\"set \
       approval policy\");";
      Act "chat.config .permissions \
       .set_permission_profile(PermissionProfile::workspace_write()) \
       .expect(\"set permission profile\");";
      Act "chat.open_permissions_popup();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 120);";
      Check "assert!( !popup.contains(\"Approve for me\"), \"expected \
       Approve for me to stay hidden when the feature is \
       disabled: {popup}\"" ]

(* src/chatwidget/tests/permissions.rs:1682 *)
let permissions_selection_marks_auto_review_current_after_session_configured () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));";
      Setup "let _ = chat .config .features \
       .set_enabled(Feature::GuardianApproval, /*enabled*/ true);";
      Act "chat.handle_thread_session(crate::session_state::ThreadSessionState \
       { read_only_history: false, thread_settings_confirmed: \
       true, confirmed_permissions: None, default_e...";
      Act "thread_id: ThreadId::new(), forked_from_id: None, \
       fork_parent_title: None, thread_name: None, model: \
       \"gpt-test\".to_string(), model_provider_id: \
       \"test-provider\".to_stri...";
      Act "permission_profile: PermissionProfile::workspace_write(), \
       active_permission_profile: None, cwd: \
       test_project_path().abs().into(), runtime_workspace_roots: \
       Vec::new(),...";
      Act "network_proxy: None, rollout_path: Some(PathBuf::new()), \
       });";
      Act "chat.open_permissions_popup();";
      Act "chat.on_permission_profiles_loaded( \
       chat.permission_popup_request_id.unwrap(), \
       Ok(Discovery::local(&chat.config)),";
      Check "assert!( popup.contains(\"Approve for me (current)\"), \
       \"expected Approve for me to be current after \
       SessionConfigured sync: {popup}\"" ]

(* src/chatwidget/tests/permissions.rs:1736 *)
let permissions_selection_marks_auto_review_current_with_custom_workspace_write_details () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));";
      Setup "let _ = chat .config .features \
       .set_enabled(Feature::GuardianApproval, /*enabled*/ true);";
      Setup "let extra_root = \
       test_path_buf(\"/tmp/guardian-approvals-extra\").abs();";
      Setup "let cwd = test_project_path().abs();";
      Setup "let permission_profile = \
       app_server_workspace_write_profile(extra_root);";
      Act "chat.handle_thread_session(crate::session_state::ThreadSessionState \
       { read_only_history: false, thread_settings_confirmed: \
       true, confirmed_permissions: None, default_e...";
      Act "thread_id: ThreadId::new(), forked_from_id: None, \
       fork_parent_title: None, thread_name: None, model: \
       \"gpt-test\".to_string(), model_provider_id: \
       \"test-provider\".to_stri...";
      Act "permission_profile, active_permission_profile: None, cwd: \
       cwd.into(), runtime_workspace_roots: Vec::new(), \
       instruction_source_paths: Vec::new(), reasoning_effort: \
       None...";
      Check "assert!( popup.contains(\"Approve for me (current)\"), \
       \"expected Approve for me to be current even with custom \
       workspace-write details: {popup}\"" ]

(* src/chatwidget/tests/permissions.rs:1793 *)
let permissions_selection_can_disable_auto_review () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));";
      Act "chat.set_feature_enabled(Feature::GuardianApproval, \
       /*enabled*/ true);";
      Act "chat.config .permissions .approval_policy \
       .set(AskForApproval::OnRequest.to_core()) .expect(\"set \
       approval policy\");";
      Act "chat.config .permissions \
       .set_permission_profile(PermissionProfile::workspace_write()) \
       .expect(\"set permission profile\");";
      Act "chat.set_approvals_reviewer(ApprovalsReviewer::AutoReview);";
      Act "chat.open_permissions_popup();";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Up));";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::UpdateApprovalsReviewer(ApprovalsReviewer::User) \
       )), \"expected selecting Ask for approval from Approve \
       fo...";
      Check "assert!( !events .iter() .any(|event| matches!(event, \
       AppEvent::UpdateFeatureFlags { .. })), \"expected \
       permissions selection to leave feature flags unchanged: \
       {events:?}\"" ]

(* src/chatwidget/tests/permissions.rs:1832 *)
let permissions_selection_sends_approvals_reviewer_in_override_turn_context () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));";
      Act "chat.set_feature_enabled(Feature::GuardianApproval, \
       /*enabled*/ true);";
      Act "chat.config .permissions .approval_policy \
       .set(AskForApproval::OnRequest.to_core()) .expect(\"set \
       approval policy\");";
      Act "chat.config .permissions \
       .set_permission_profile(PermissionProfile::workspace_write()) \
       .expect(\"set permission profile\");";
      Act "chat.set_approvals_reviewer(ApprovalsReviewer::User);";
      Check "assert!( popup .lines() .any(|line| \
       line.contains(\"(current)\") && line.contains('›')), \
       \"expected permissions popup to open with the current \
       preset selected: {popup}\"";
      Check "assert!( popup .lines() .any(|line| \
       line.contains(\"Approve for me\") && line.contains('›')), \
       \"expected one Down from Ask for approval to select \
       Approve for me: {popup}\"";
      Check "assert_eq!( op, Op::OverrideTurnContext { cwd: None, \
       approval_policy: Some(AskForApproval::OnRequest), \
       approvals_reviewer: Some(ApprovalsReviewer::AutoReview), \
       permiss...";
      Check "assert_eq!( active_permission_profile_update, \
       ActivePermissionProfile::new(BUILT_IN_PERMISSION_PROFILE_WORKSPACE)" ]

(* src/chatwidget/tests/permissions.rs:1910 *)
let permissions_full_access_history_cell_emitted_only_after_confirmation () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));";
      Act "chat.set_feature_enabled(Feature::GuardianApproval, \
       /*enabled*/ false);";
      Act "chat.open_permissions_popup();";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Check "assert!( cells_before_confirmation.is_empty(), \"did not \
       expect history cell before confirming full access\"";
      Check "assert!( popup.contains(\"Enable full access?\"), \
       \"expected full access confirmation popup, got: {popup}\"";
      Check "assert_eq!( total_history_cells, 1, \"expected one full \
       access history cell total\"";
      Check "assert!( rendered.contains(\"Permissions updated to Full \
       Access\"), \"expected full access update history message, \
       got: {rendered}\"" ]

(* src/chatwidget/tests/permissions.rs:1975 *)
let windows_sandbox_unelevated_policy_hides_admin_setup () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.windows_sandbox_config.requirements = \
       Some(Some(vec![WindowsSandboxSetupMode::Unelevated]));";
      Act "chat.open_windows_sandbox_enable_prompt( \
       builtin_approval_presets() .into_iter() .find(|preset| \
       preset.id == \"auto\") .expect(\"auto preset\"), \
       /*profile_selection*/ None,";
      Snapshot "assert_chatwidget_snapshot!( \
       \"windows_sandbox_unelevated_policy\", \
       render_bottom_popup(&chat, /*width*/ 100)";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert!(matches!( rx.try_recv(), \
       Ok(AppEvent::BeginWindowsSandboxLegacySetup { .. }) ));" ]

let all_scenarios =
  [ remote_windows_agent_permission_uses_server_selection ();
    diff_profile_requires_a_matching_local_daemon_workspace ();
    permission_discovery_uses_server_catalog_for_remote_custom_selection ();
    permissions_command_waits_for_covering_modal_before_selecting_profile ();
    cancelled_permissions_command_does_not_apply_after_later_modal ();
    permissions_command_preserves_full_access_confirmation ();
    permissions_command_rejects_disabled_profile ();
    permissions_command_rejects_unknown_profile ();
    invalidating_inline_permission_discovery_recovers_queued_input ();
    inline_permission_discovery_retry_preserves_profile_id ();
    permission_discovery_discards_stale_results_and_preserves_covering_modal ();
    permission_discovery_failure_can_retry_and_empty_catalog_keeps_current_profile ();
    app_server_workspace_write_profile ();
    requirements_stack ();
    approvals_selection_popup_snapshot ();
    profile_permissions_selection_popup_snapshot ();
    profile_permissions_selection_popup_with_disallowed_full_access_snapshot ();
    profile_permissions_selection_popup_with_custom_profiles_snapshot ();
    profile_permissions_selection_emits_named_profile_event_only ();
    profile_permissions_selection_emits_active_custom_profile ();
    profile_permissions_selection_emits_auto_review_mode_event ();
    permissions_command_selects_auto_review_mode ();
    permissions_command_restores_quoted_profile_and_complete_settings ();
    permissions_command_rejects_unavailable_auto_review_and_settles_input ();
    invalid_permissions_arguments_settle_suppressed_input ();
    profile_permissions_full_access_always_opens_confirmation ();
    approvals_selection_popup_snapshot_windows_degraded_sandbox ();
    preset_matching_accepts_workspace_write_with_extra_roots ();
    preset_matching_does_not_treat_non_cwd_writable_profile_as_read_only ();
    full_access_confirmation_popup_snapshot ();
    windows_auto_mode_prompt_requests_enabling_sandbox_feature ();
    startup_prompts_for_windows_sandbox_when_agent_requested ();
    startup_windows_sandbox_prompt_blocks_disallowed_unelevated_fallback ();
    windows_sandbox_help_links_keep_complete_wrapped_destinations ();
    windows_sandbox_required_enable_prompt_snapshot ();
    windows_sandbox_required_enable_prompt_reopens_on_cancel_when_unelevated_allowed ();
    fragmented_terminal_response_cannot_select_non_admin_windows_sandbox ();
    windows_sandbox_setup_starts_a_fresh_status_clock ();
    required_windows_sandbox_setup_defers_configured_initial_prompt ();
    mixed_executors_restore_required_sandbox_prompt_without_submitting ();
    windows_sandbox_required_fallback_prompt_snapshot ();
    startup_does_not_prompt_for_windows_sandbox_when_not_requested ();
    approvals_popup_shows_disabled_presets ();
    approvals_popup_navigation_skips_disabled ();
    permissions_selection_emits_history_cell_when_selection_changes ();
    permissions_selection_history_snapshot_after_mode_switch ();
    permissions_selection_history_snapshot_full_access_to_default ();
    permissions_selection_emits_history_cell_when_current_is_selected ();
    permissions_selection_hides_auto_review_when_feature_disabled ();
    permissions_selection_hides_auto_review_when_feature_disabled_even_if_auto_review_is_active ();
    permissions_selection_marks_auto_review_current_after_session_configured ();
    permissions_selection_marks_auto_review_current_with_custom_workspace_write_details ();
    permissions_selection_can_disable_auto_review ();
    permissions_selection_sends_approvals_reviewer_in_override_turn_context ();
    permissions_full_access_history_cell_emitted_only_after_confirmation ();
    windows_sandbox_unelevated_policy_hides_admin_setup () ]
