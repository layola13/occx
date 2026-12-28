(* ChatWidget permission, plugin, question and quick-dial checks: body transcription. Upstream:
   src/chatwidget/tests/permission_picker_tests.rs (2),
   src/chatwidget/tests/permission_shortcuts_tests.rs (4),
   src/chatwidget/tests/plugin_catalog_tests.rs (9),
   src/chatwidget/tests/program_status.rs (2),
   src/chatwidget/tests/question_notifications_tests.rs (4),
   src/chatwidget/tests/question_turn_end_tests.rs (12),
   src/chatwidget/tests/quick_dials_tests.rs (4),
   src/chatwidget/tests/rate_limit_recovery_tests.rs (2) at 52baeae
   (39 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   permission picker/shortcuts, plugin catalog, program status,
   question notifications and turn-end draft restoration, quick dials
   and rate-limit recovery.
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

(* ---- src/chatwidget/tests/permission_picker_tests.rs ---- *)

(* src/chatwidget/tests/permission_picker_tests.rs:7 *)
let clipped_full_access_confirmation_discloses_hidden_warning_text () =
  scenario
    [ Setup "let mut snapshots = Vec::new();";
      Act "for (specialty, height) in [(None, 10), (Some(\"cyber\"), 16)] { \
       ... }";
      Snapshot "assert_chatwidget_snapshot!(\"clipped_full_access_confirmati\
       on\", snapshots.join(\"\\n\\n\"));" ]

(* src/chatwidget/tests/permission_picker_tests.rs:64 *)
let permission_picker_retry_and_confirmation_follow_configured_bindings () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "keymap.list.accept = vec![key_hint::plain(KeyCode::F(/*n*/ 3))];";
      Act "keymap.list.cancel = vec![key_hint::plain(KeyCode::F(/*n*/ 2))];";
      Act "chat.bottom_pane.set_keymap_bindings(&keymap);";
      Act "chat.request_permission_profiles();";
      Act "rx.try_recv().unwrap();";
      Act "chat.on_permission_profiles_loaded( \
       chat.permission_popup_request_id.unwrap(), \
       Err(\"Disconnected\".into()), );";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 40);";
      Check "assert_eq!(popup.lines().last().unwrap().trim(), \"f3 select · \
       f2 back\");";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::F(/*n*/ 3)));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::OpenPermissionsPopup));" ]

(* ---- src/chatwidget/tests/permission_shortcuts_tests.rs ---- *)

(* src/chatwidget/tests/permission_shortcuts_tests.rs:8 *)
let permission_shortcuts_reject_ambiguous_control_bindings () =
  scenario
    [ Act "for action in [\"next_permission_mode\", \
       \"previous_permission_mode\"] { ... }" ]

(* src/chatwidget/tests/permission_shortcuts_tests.rs:57 *)
let permission_shortcuts_cycle_builtin_modes () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.set_feature_enabled(Feature::GuardianApproval, /*enabled*/ \
       true);";
      Act "chat.chat_keymap.next_permission_mode = \
       vec![crate::key_hint::plain(KeyCode::F(8))];";
      Act "chat.chat_keymap.previous_permission_mode = \
       vec![crate::key_hint::plain(KeyCode::F(7))];";
      Act "#[cfg(target_os = \"windows\")] { \
       chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevat\
       ed)); } chat.permission_discovery = Some(crate::permissio...";
      Act "chat.config.config_layer_stack = requirements_stack( \
       serde_json::from_value(serde_json::json!({ \
       \"allowed_approvals_reviewers\": [\"auto_review\"], \"allowed_perm...";
      Act "chat.turn_lifecycle.agent_turn_running = true;";
      Act "for (current, reviewer, key, expected, next_reviewer) in [ \
       (\":workspace\", User, KeyCode::F(8), \":workspace\", AutoReview), \
       (\":workspace\", AutoReview, KeyCode:...";
      Act "#[cfg(target_os = \"windows\")] { \
       chat.set_windows_sandbox_mode(/*mode*/ None); chat.config \
       .permissions .set_permission_profile(PermissionProfile::read_only().\
       .." ]

(* src/chatwidget/tests/permission_shortcuts_tests.rs:165 *)
let permission_shortcuts_respect_managed_mode_requirements () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_feature_enabled(Feature::GuardianApproval, /*enabled*/ \
       true);";
      Act "chat.config.approvals_reviewer = AutoReview;";
      Act "chat.chat_keymap.next_permission_mode = \
       vec![crate::key_hint::plain(KeyCode::F(8))];";
      Act "chat.config .permissions \
       .set_permission_profile_from_session_snapshot(PermissionProfileSnaps\
       hot::active( PermissionProfile::workspace_write(), ActivePermiss...";
      Act "for requirements in [ serde_json::json!( { ... }" ]

(* src/chatwidget/tests/permission_shortcuts_tests.rs:201 *)
let permission_shortcuts_load_once_and_reuse_the_picker_catalog () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.chat_keymap.next_permission_mode = \
       vec![crate::key_hint::plain(KeyCode::F(8))];";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::F(8)));";
      Check "let request_id = assert_matches!(events.try_recv(), \
       Ok(AppEvent::FetchPermissionProfiles { request_id, .. }) => \
       request_id);";
      Check "assert!(chat.bottom_pane.has_active_view());";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::F(8)));";
      Check "assert!(events.try_recv().is_err(), \"reuse pending fetch\");";
      Act "chat.on_permission_profiles_loaded( request_id, \
       Ok(crate::permission_discovery::PermissionDiscovery::local( \
       &chat.config, )), );";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));" ]

(* ---- src/chatwidget/tests/plugin_catalog_tests.rs ---- *)

(* src/chatwidget/tests/plugin_catalog_tests.rs:5 *)
let cloud_plugins_picker_resolves_beneath_another_modal () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.open_cloud_plugins_popup();";
      Act "chat.bottom_pane.show_selection_view(SelectionViewParams { \
       view_id: Some(\"plugins-test-overlay\"), title: Some(\"Covering \
       overlay\".to_string()), ..Default::def...";
      Act "chat.on_cloud_plugin_mentions_loaded(Err(color_eyre::eyre::eyre!(\
       \"Catalog unavailable.\")));";
      Check "assert_eq!( chat.bottom_pane.active_view_id(), \
       Some(\"plugins-test-overlay\") );";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Setup "let status = popup .lines() .find_map(|line| line.find(\"Could \
       not load\").map(|start| &line[start..]));";
      Snapshot "insta::assert_snapshot!(status.unwrap_or_default(), \
       @\"Could not load your ChatGPT plugins. Catalog unavailable.\");" ]

(* src/chatwidget/tests/plugin_catalog_tests.rs:28 *)
let cloud_plugin_autocomplete_submits_the_selected_hosted_link () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.thread_params_mode = crate::ThreadParamsMode::Cloud;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ true);";
      Act "chat.bottom_pane.set_mentions_v2_enabled(/*enabled*/ true);";
      Act "chat.bottom_pane .set_plugin_mentions(Some(vec![PluginCapabilityS\
       ummary { config_name: \"plugins~Plugin_calendar\".into(), \
       display_name: \"Calendar\".into(), plu...";
      Act "chat.insert_str(\"Draft @Cal\");";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Act "for (source, keep_plugins) in [ \
       (std::io::Error::from(std::io::ErrorKind::TimedOut), true), \
       (std::io::Error::other(CloudRecoverySignInChanged), false), ] { ....";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let Op::UserTurn { items, .. } = next_submit_op(&mut op_rx) \
       else { panic!(\"expected a submitted user turn\"); };";
      Setup "let [UserInput::Text { text, .. }] = items.as_slice() else { \
       panic!(\"expected text without a structured mention\"); };" ]

(* src/chatwidget/tests/plugin_catalog_tests.rs:71 *)
let cloud_plugins_picker_preserves_draft_and_autocomplete_submits () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ true);";
      Act "chat.thread_params_mode = crate::ThreadParamsMode::Cloud;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let plugin_id = \"plugins~Plugin_calendar\";";
      Act "chat.insert_str(\"Draft\");";
      Setup "let drain = chat.submit_queued_slash_prompt(UserMessage::from(\
       \"/plugins\").into());";
      Check "assert_eq!(drain, QueueDrain::Stop);";
      Setup "let plugins = vec![PluginCapabilitySummary { config_name: \
       plugin_id.to_string(), display_name: \"Calendar\".to_string(), \
       plugin_namespace: Some(\"app-0123456789...";
      Act "chat.on_cloud_plugin_mentions_loaded(Ok(Some(plugins.clone())));";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Setup "let status = popup.lines().find_map(|line| { \
       line.find(\"Loading your ChatGPT plugins\") .map(|start| \
       &line[start..]) });" ]

(* src/chatwidget/tests/plugin_catalog_tests.rs:224 *)
let desktop_cloud_plugin_link_renders_as_a_mention () =
  scenario
    [ Setup "let (mut chat, mut events, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_params_mode = crate::ThreadParamsMode::Cloud;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ true);";
      Setup "let link = \"[@Zillow](plugin://app-example@openai-curated-remo\
       te?remotePluginId=plugin_asdk_app_example)\";";
      Setup "let app = \"[$sites](app://connector_sites)\";";
      Setup "let text = format!(\"{link} Find a listing. Open \
       {app}.\\nExample: `{link}`\\nExample: `{app}`\");";
      Setup "let items = vec![AppServerUserInput::Text { text: \
       text.clone(), text_elements: Vec::new(), }];";
      Setup "let local = ChatWidget::user_message_display_from_inputs(&items\
       );";
      Check "assert_eq!(local.message, text);";
      Check "assert!(local.text_elements.is_empty());";
      Check "assert!(mention_bindings_from_user_inputs(&items).is_empty());";
      Act "complete_user_message_for_inputs(&mut chat, \"desktop-user-1\", \
       items);" ]

(* src/chatwidget/tests/plugin_catalog_tests.rs:264 *)
let cloud_recall_resubmits_desktop_links_and_legacy_mentions () =
  scenario
    [ Setup "let desktop = concat!( \"Ignore @Sites. Open \
       [@Sites](plugin://sites@openai-curated-remote) and \", \"[@Team \
       Site](plugin://sites@openai-curated-remote?site=sit...";
      Setup "let sites = \"plugin://plugins~Plugin_sites\";";
      Setup "let path = \"plugin://plugins~Plugin_path\";";
      Setup "let legacy = \"Open [@Sites](plugin://plugins~Plugin_sites)\";";
      Setup "let linked = format!(\"Ignore @Sites. {legacy}\");";
      Setup "let marketplace = \"Ignore @sites. Open \
       [@sites](plugin://sites@openai-curated-remote?site=sites-project://t\
       eam)\";";
      Setup "let qualified = \"[@Sites](plugin://sites@openai-curated-remote\
       ?site=sites-project://team)\";";
      Setup "let mixed_links = format!( \"Ignore mail@Sites and @Sites/pkg. \
       Open [@Sites](plugin://plugins~Plugin_sites) and {qualified} and \
       [@Sites](plugin://plugins~Plug...";
      Setup "let text_input = |text: &str, text_elements| \
       AppServerUserInput::Text { text: text.into(), text_elements, };";
      Setup "let attributed = |text: &str, label: &str| { let start = \
       text.find(\"[@\").unwrap(); vec![text_input( text, \
       vec![TextElement::new((start..text.len()).into(), S...";
      Setup "let structured = |text: &str, name: &str, path: &str, \
       selected: &[&str]| { let text_elements = selected .iter() \
       .map(|&token| { let start = text.find(token)....";
      Setup "let path_link = \"Open \
       [@plugin-Path](plugin://plugins~Plugin_path)\";" ]

(* src/chatwidget/tests/plugin_catalog_tests.rs:456 *)
let plugins_popup_uses_product_labels_for_remote_and_personal_tabs () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ true);";
      Act "render_loaded_plugins_popup( &mut chat, \
       plugins_test_response(vec![ plugins_test_remote_marketplace( \
       \"workspace-directory\", \"Raw Workspace Directory\", vec![p...";
      Setup "let rows = [ ( \"[Workspace]\", \"Workspace.\", \"Buildkite\", \
       \"Raw Workspace Directory.\", ), ( \"[Shared with me]\", \"Shared \
       with me.\", \"Docs\", \"Raw Shared Private....";
      Snapshot "insta::assert_snapshot!( rows, @r\" › [-] Buildkite \
       Available Press Enter to install or view plugin details › [-] Docs \
       Available Press Enter to install or vie..." ]

(* src/chatwidget/tests/plugin_catalog_tests.rs:568 *)
let plugins_popup_preserves_workspace_tab_across_load_and_detail_navigation () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ true);";
      Setup "let workspace_marketplace = plugins_test_remote_marketplace( \
       \"workspace-directory\", \"Raw Workspace Directory\", \
       vec![plugins_test_remote_summary( \"plugins~Plu...";
      Act "chat.add_plugins_output();";
      Setup "let cwd = chat.config.cwd.clone();";
      Act "chat.on_plugins_loaded( cwd.to_path_buf(), \
       Ok(plugins_test_response(vec![ \
       plugins_test_curated_marketplace(Vec::new()), ])), );";
      Setup "let loading_popup = select_plugins_tab_containing(&mut chat, \
       /*width*/ 100, \"Loading Workspace plugins.\");";
      Check "assert!( loading_popup.contains(\"Loading Workspace \
       plugins.\"), \"expected Workspace loading tab before remote \
       sections resolve, got:\\n{loading_popup}\" );";
      Act "chat.on_plugin_remote_sections_loaded( cwd.to_path_buf(), \
       vec![workspace_marketplace.clone()], Vec::new(), );";
      Setup "let workspace_popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!( workspace_popup.contains(\"Workspace.\") && \
       workspace_popup.contains(\"Buildkite\") && \
       !workspace_popup.contains(\"Loading Workspace plugins.\"), \
       \"expecte...";
      Act "chat.open_plugin_detail_loading_popup(\"Buildkite\");" ]

(* src/chatwidget/tests/plugin_catalog_tests.rs:627 *)
let plugins_popup_remote_local_dedupe_prefers_installed_remote_after_mapped_shares () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ true);";
      Setup "let remote_plugin_id = \"plugins~Plugin_docs\";";
      Setup "let local_summary = PluginSummary { remote_plugin_id: \
       Some(remote_plugin_id.to_string()), ..plugins_test_summary( \
       \"plugin-docs\", \"docs\", Some(\"Docs\"), Some(\"...";
      Setup "let cwd = chat.config.cwd.clone();";
      Act "render_loaded_plugins_popup( &mut chat, \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![loc\
       al_summary])]), );";
      Act "chat.on_plugin_remote_sections_loaded( cwd.to_path_buf(), \
       vec![plugins_test_remote_marketplace( \
       \"workspace-shared-with-me-private\", \"Shared with me\", vec![pl...";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Setup "let PluginsCacheState::Ready(response) = &chat.plugins_cache \
       else { panic!(\"expected cached plugins after remote section \
       refresh\"); };";
      Check "assert_eq!( response .marketplaces .iter() .map(|marketplace| \
       marketplace.name.as_str()) .collect::<Vec<_>>(), vec![ \
       OPENAI_CURATED_MARKETPLACE_NAME, \"worksp...";
      Setup "let all_plugins_row = popup .lines() .find(|line| \
       line.contains(\"Docs\")) .expect(\"expected all-plugins row\");";
      Check "assert!( popup.contains(\"Installed 1 of 1 available \
       plugins.\"), \"expected header count to reflect deduped plugin \
       rows, got:\\n{popup}\" );" ]

(* src/chatwidget/tests/plugin_catalog_tests.rs:695 *)
let plugin_detail_not_installable_plugin_disables_install_action () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ true);";
      Setup "let summary = plugins_test_summary( \"plugin-internal\", \
       \"internal\", Some(\"Internal\"), Some(\"Internal only.\"), \
       /*installed*/ false, /*enabled*/ true, PluginIns...";
      Setup "let cwd = chat.config.cwd.clone();";
      Act "chat.on_plugins_loaded( cwd.to_path_buf(), \
       Ok(plugins_test_response(vec![ \
       plugins_test_curated_marketplace(vec![summary.clone()]), ])), );";
      Act "chat.add_plugins_output();";
      Act "chat.on_plugin_detail_loaded( cwd.to_path_buf(), \
       Ok(PluginReadResponse { plugin: plugins_test_detail(summary, \
       Some(\"Internal only.\"), &[], &[], &[], &[]), })...";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Setup "let install_row = popup .lines() .find(|line| \
       line.contains(\"Install plugin\")) .expect(\"expected install row\");";
      Check "assert!( install_row.contains(\"This plugin is not installable \
       from this marketplace\"), \"expected disabled not-installable row, \
       got:\\n{install_row}\" );";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Check "assert_eq!( render_bottom_popup(&chat, /*width*/ 100), popup, \
       \"expected navigation to skip the disabled install row\" );" ]

(* ---- src/chatwidget/tests/program_status.rs ---- *)

(* src/chatwidget/tests/program_status.rs:10 *)
let program_status_tracks_live_results_and_resolved_approvals () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.install_test_ambient_pet_for_tests(/*animations_enabled*/ \
       false);";
      Setup "let status = |chat: &mut ChatWidget| { chat.pre_draw_tick(); \
       let area = ratatui::layout::Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ \
       80, /*height*/ 24, ); let dra...";
      Act "notify_mcp_status(&mut chat, \"slow\", \
       McpServerStartupState::Starting);";
      Setup "let mut statuses = vec![status(&mut chat)];";
      Act "handle_turn_started(&mut chat, \"status-turn\");";
      Act "statuses.push(status(&mut chat));";
      Act "notify_mcp_status(&mut chat, \"slow\", \
       McpServerStartupState::Ready);";
      Act "handle_exec_approval_request( &mut chat, \"status-approval\", \
       ExecApprovalRequestEvent { kind: Default::default(), call_id: \
       \"status-call\".to_string(), approval...";
      Act "statuses.push(status(&mut chat));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), \
       KeyModifiers::NONE));";
      Act "statuses.push(status(&mut chat));" ]

(* src/chatwidget/tests/program_status.rs:100 *)
let program_status_does_not_treat_replayed_results_as_new_or_hide_follow_up_work () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_turn_started(&mut chat, \"old-turn\");";
      Act "chat.on_task_complete( /*last_agent_message*/ None, \
       /*completion*/ None, /*from_replay*/ true, );";
      Setup "let replayed = chat.desired_program_status();";
      Act "handle_turn_started(&mut chat, \"live-turn\");";
      Act "handle_turn_completed(&mut chat, \"live-turn\", /*duration_ms*/ \
       None);";
      Setup "let completed = chat.desired_program_status();";
      Act "chat.input_queue.user_turn_pending_start = true;";
      Setup "let pending = chat.desired_program_status();";
      Check "assert_eq!( [replayed, completed, pending], [ \
       ProgramStatus::Idle, ProgramStatus::Done, ProgramStatus::Working ] );" ]

(* ---- src/chatwidget/tests/question_notifications_tests.rs ---- *)

(* src/chatwidget/tests/question_notifications_tests.rs:8 *)
let live_async_question_notifies_once_and_takes_priority_over_turn_completion () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let item = AppServerThreadItemPayload::AgentMessage { \
       file_environment: None, moderation: None, id: \"question\".into(), \
       text: String::new(), phase: None, memo...";
      Act "for kind in [ ReplayKind::ResumeInitialMessages, \
       ReplayKind::ThreadSnapshot, ] { ... }";
      Setup "let notification = ServerNotification::ItemCompleted(ItemComple\
       tedNotification::new( \"thread\".into(), \"turn\".into(), item, \
       /*started_at_ms*/ None, /*complete...";
      Act "chat.handle_server_notification(notification.clone(), \
       /*replay_kind*/ None);";
      Act "chat.notify(Notification::AgentTurnComplete { response: \
       \"Done\".into(), });";
      Snapshot "insta::assert_snapshot!( \
       chat.pending_notification.take().unwrap().display(), @\"Question: \
       Which environment?\" );";
      Act "chat.handle_server_notification(notification.clone(), \
       /*replay_kind*/ None);";
      Check "assert!(chat.pending_notification.is_none());";
      Act "chat.bottom_pane.clear_pending_questions();";
      Act "chat.handle_server_notification(notification, /*replay_kind*/ \
       None);";
      Check "assert!(chat.pending_notification.is_none());" ]

(* src/chatwidget/tests/question_notifications_tests.rs:56 *)
let async_question_notifications_respect_settings_and_ignore_empty_batches () =
  scenario
    [ Act "for (settings, expected) in [ (Notifications::Enabled(true), \
       true), (Notifications::Enabled(false), false), \
       (Notifications::Custom(vec![\"async-question\".into..." ]

(* src/chatwidget/tests/question_notifications_tests.rs:82 *)
let async_question_notification_summarizes_batches_and_bounds_long_titles () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let questions = vec![ AsyncUserInputQuestion { title: \"Which \
       environment should we deploy this change to?\".into(), options: \
       None, }, AsyncUserInputQuestion {...";
      Act "chat.add_async_questions(\"batch\", &questions);";
      Snapshot "insta::assert_snapshot!( \
       chat.pending_notification.take().unwrap().display(), @\"Question: 2 \
       questions requested\" );";
      Act "chat.add_async_questions(\"single\", &questions[..1]);";
      Snapshot "insta::assert_snapshot!( \
       chat.pending_notification.take().unwrap().display(), @\"Question: \
       Which environment should we...\" );" ]

(* src/chatwidget/tests/question_notifications_tests.rs:107 *)
let async_question_notification_expires_when_turn_ends () =
  scenario
    [ Setup "let mut outcomes = Vec::new();";
      Act "for (status, expected) in [ (AppServerTurnStatus::Completed, \
       Some(\"Agent turn complete\")), (AppServerTurnStatus::Interrupted, \
       None), (AppServerTurnStatus::Fa...";
      Act "insta::assert_debug_snapshot!(\"async_question_turn_end_notificat\
       ions\", outcomes);" ]

(* ---- src/chatwidget/tests/question_turn_end_tests.rs ---- *)

(* src/chatwidget/tests/question_turn_end_tests.rs:18 *)
let question_turn_end_never_merges_unsubmitted_text_with_the_main_draft () =
  scenario
    [ Act "for draft in [\"!echo partial\", \"/diff\", \"$tool existing \
       draft\"] { ... }" ]

(* src/chatwidget/tests/question_turn_end_tests.rs:44 *)
let question_turn_end_keeps_collapsed_drafts_only_on_success () =
  scenario
    [ Act "for status in [AppServerTurnStatus::Completed, \
       AppServerTurnStatus::Failed] { ... }" ]

(* src/chatwidget/tests/question_turn_end_tests.rs:117 *)
let question_turn_end_interrupt_restores_only_queued_input_and_main_draft () =
  scenario
    [ Snapshot "enum MainInput { HistoryAccept, HistoryCancel, \
       BufferedTyping, } for main_input in [ MainInput::HistoryAccept, \
       MainInput::HistoryCancel, MainInput::BufferedT..." ]

(* src/chatwidget/tests/question_turn_end_tests.rs:118 *)
type main_input = History_accept | History_cancel | Buffered_typing

let main_inputs = [ History_accept; History_cancel; Buffered_typing ]

(* src/chatwidget/tests/question_turn_end_tests.rs:204 *)
let assert_main_draft_without_questions () =
  scenario
    [ Check "assert_eq!( ( chat.bottom_pane.composer_text(), \
       chat.bottom_pane.question_editor().unanswered_count() ), \
       (text.into(), 0) );" ]

(* src/chatwidget/tests/question_turn_end_tests.rs:215 *)
let only_a_terminal_error_for_the_replayed_turn_retires_its_draft () =
  scenario
    [ Setup "let rejected = CodexErrorInfo::ActiveTurnNotSteerable { \
       turn_kind: NonSteerableTurnKind::Compact, };";
      Act "for (turn_id, will_retry, codex_error_info, keep) in [ \
       (\"older\", false, None, true), (\"current\", true, None, true), \
       (\"current\", false, Some(rejected), true),..." ]

(* src/chatwidget/tests/question_turn_end_tests.rs:285 *)
let older_completion_cannot_displace_an_active_or_completed_question_draft () =
  scenario
    [ Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let id = ThreadId::new();";
      Act "chat.thread_id = Some(id);";
      Act "chat.replay_thread_turns( vec![app_server_turn( \"current\", \
       AppServerTurnStatus::InProgress, /*duration_ms*/ None, /*error*/ \
       None, )], ReplayKind::ThreadSnaps...";
      Act "questions(&mut chat, \"request\", \"Which way?\");";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.handle_paste(\"North\".into());";
      Act "for turn in [\"older\", \"current\", \"oldest\"] { ... }";
      Check "assert_no_submit_op(&mut ops);" ]

(* src/chatwidget/tests/question_turn_end_tests.rs:326 *)
let delayed_live_failure_or_interruption_leaves_the_current_question_alone () =
  scenario
    [ Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let id = ThreadId::new();";
      Act "chat.thread_id = Some(id);";
      Act "handle_turn_started(&mut chat, \"current\");";
      Act "questions(&mut chat, \"request\", \"Which way?\");";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.handle_paste(\"North\".into());";
      Act "for status in [ AppServerTurnStatus::Interrupted, \
       AppServerTurnStatus::Failed, ] { ... }";
      Check "assert_no_submit_op(&mut ops);" ]

(* src/chatwidget/tests/question_turn_end_tests.rs:364 *)
let replayed_idle_preserves_question_draft_until_completion () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let id = ThreadId::new();";
      Act "chat.thread_id = Some(id);";
      Act "handle_turn_started(&mut chat, \"turn\");";
      Act "questions(&mut chat, \"request\", \"Which way?\");";
      Act "questions(&mut chat, \"untouched\", \"When?\");";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.handle_paste(\"North\".into());";
      Setup "let saved = chat.capture_questions();";
      Setup "let (mut chat, _events, mut replay_ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(id);";
      Act "chat.replay_thread_turns( vec![app_server_turn( \"turn\", \
       AppServerTurnStatus::InProgress, /*duration_ms*/ None, /*error*/ \
       None, )], ReplayKind::ThreadSnapshot..." ]

(* src/chatwidget/tests/question_turn_end_tests.rs:405 *)
let completed_question_keeps_drafted_request_in_place_until_superseded () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn\");";
      Act "chat.bottom_pane.handle_paste(\"unrelated prompt\".into());";
      Act "questions(&mut chat, \"before\", \"Unrelated?\");";
      Act "chat.add_async_questions( \"request\", &[\"Which way?\", \
       \"Anything else?\"].map(|title| AsyncUserInputQuestion { title: \
       title.into(), options: None, }), );";
      Setup "let next = KeyEvent::new(KeyCode::Up, KeyModifiers::ALT);";
      Act "chat.handle_key_event(next);";
      Act "chat.handle_key_event(next);";
      Act "chat.handle_paste(\"North\".into());";
      Act "chat.handle_key_event(next);";
      Act "handle_turn_completed(&mut chat, \"turn\", /*duration_ms*/ None);" ]

(* src/chatwidget/tests/question_turn_end_tests.rs:442 *)
let question_completion_requires_redraw_before_next_becomes_send () =
  scenario
    [ Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn\");";
      Act "questions(&mut chat, \"started\", \"When?\");";
      Act "questions(&mut chat, \"untouched\", \"Where?\");";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.handle_paste(\"Tomorrow\".into());";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"enter next\"));";
      Act "handle_turn_completed(&mut chat, \"turn\", /*duration_ms*/ None);";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert_no_submit_op(&mut ops);";
      Setup "let panel = render_bottom_popup(&chat, /*width*/ 80);" ]

(* src/chatwidget/tests/question_turn_end_tests.rs:463 *)
let completed_question_still_submits_a_tagged_reply () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn\");";
      Act "questions(&mut chat, \"request\", \"Which way?\");";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT));";
      Act "chat.handle_key_event(KeyCode::Char('N').into());";
      Act "handle_turn_completed(&mut chat, \"turn\", /*duration_ms*/ None);";
      Check "assert_no_submit_op(&mut ops);";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Setup "let Op::UserTurn { items, .. } = next_submit_op(&mut ops) else \
       { panic!(\"expected answer\") };";
      Check "assert_eq!( crate::async_question_reply::parse_input(&items).un\
       wrap(), vec![crate::async_question_reply::AsyncQuestionReply { \
       question_item_id: r#\"[\"request_..." ]

(* ---- src/chatwidget/tests/quick_dials_tests.rs ---- *)

(* src/chatwidget/tests/quick_dials_tests.rs:8 *)
let openai_api_key_can_recall_unadvertised_flex_without_suggesting_it () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.status_account_display = Some(StatusAccountDisplay::ApiKey);";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Act "chat.set_service_tier(Some(\"flex\".into()));";
      Act "chat.bottom_pane .set_composer_text(\"/model --speed=f\".into(), \
       vec![], vec![]);";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());";
      Setup "let dial = chat.current_model_quick_dial().expect(\"save Flex \
       preset\");";
      Act "chat.local_settings.tui.quick_dials.insert(\"1\".into(), dial);";
      Act "chat.recall_quick_dial(/*slot*/ 1);";
      Check "assert_matches!( std::iter::from_fn(|| events.try_recv().ok()) \
       .find(|event| matches!(event, AppEvent::SelectSessionModel { .. \
       })), Some(AppEvent::SelectSess...";
      Act "chat.set_model_provider(\"alternate\");" ]

(* src/chatwidget/tests/quick_dials_tests.rs:37 *)
let current_settings_offer_model_permissions_and_status_layouts () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(/*model_override*/ Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.local_settings.tui.terminal_title = Some(vec![ \
       \"model-name\".into(), \"project\".into(), \"model-name\".into(), ]);";
      Act "chat.local_settings.tui.status_line = Some(vec![ \
       \"model-name\".into(), \"project-root\".into(), \
       \"model-name\".into(), ]);";
      Act "chat.local_settings.tui.status_line_use_colors = false;";
      Act "chat.set_permission_profile_from_session_snapshot(PermissionProfi\
       leSnapshot::active( PermissionProfile::workspace_write(), \
       ActivePermissionProfile::new(\":wor...";
      Act "chat.open_quick_dial_prefills();";
      Snapshot "assert_chatwidget_snapshot!( \"saved_quick_dials_source\", \
       render_bottom_popup(&chat, /*width*/ 80) );";
      Act "chat.handle_key_event(KeyCode::Down.into());";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert_matches!( events.try_recv(), \
       Ok(AppEvent::OpenQuickDialEditor { target: \
       QuickDialEditorTarget::PickSlot, dial: Some(QuickDial { input, \
       label: None }),...";
      Act "chat.open_quick_dial_prefills();" ]

(* src/chatwidget/tests/quick_dials_tests.rs:170 *)
let saved_quick_dials_save_and_clear_picker_snapshots () =
  scenario
    [ Act "const DRAFT: &str = \"Review the current changes\\nfor safety \";";
      Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(/*model_override*/ Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_status_line(Some(\"GPT-5.5 default · \
       /tmp/project\".into()));";
      Act "chat.open_quick_dial_menu();";
      Snapshot "assert_chatwidget_snapshot!( \
       \"quick_dial_shortcuts_empty\", render_bottom_popup(&chat, \
       /*width*/ 100) );";
      Setup "let escape = KeyCode::Esc.into();";
      Check "assert!(chat.handle_quick_dial_menu(escape));";
      Check "assert!(chat.handle_quick_dial_menu(escape));";
      Check "assert!(chat.handle_quick_dial_menu(KeyEvent::new_with_kind( \
       KeyCode::Esc, KeyModifiers::NONE, \
       crossterm::event::KeyEventKind::Release, )));";
      Act "chat.local_settings.tui.quick_dials = [( \"1\".into(), QuickDial \
       { input: \"/model gpt-5.5 --reasoning=high --speed=fast\".into(), \
       label: Some(\"coding\".into()),...";
      Act "chat.bottom_pane.apply_external_edit(DRAFT.into());" ]

(* src/chatwidget/tests/quick_dials_tests.rs:171 *)
let draft = "Review the current changes\nfor safety  "

(* ---- src/chatwidget/tests/rate_limit_recovery_tests.rs ---- *)

(* src/chatwidget/tests/rate_limit_recovery_tests.rs:5 *)
let rate_limit_recovery_holds_submissions_until_model_change () =
  scenario
    [ Setup "let (mut chat, mut events, mut ops) = \
       make_chatwidget_manual(Some(\"test-model-a\")).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"failed-turn\");";
      Act "chat.queue_user_message(UserMessage::from(\"queued follow-up\"));";
      Act "chat.on_rate_limit_error(RateLimitErrorKind::UsageLimit, \"Usage \
       exhausted\".into());";
      Check "assert!( std::iter::from_fn(|| \
       events.try_recv().ok()).any(|event| matches!( event, \
       AppEvent::RefreshRateLimits { origin: \
       crate::app_event::RateLimitRefreshO...";
      Act "chat.submit_user_message(UserMessage::from(\"submitted during \
       recovery\"));";
      Check "assert_no_submit_op(&mut ops);";
      Check "assert_eq!( chat.queued_user_message_texts(), vec![\"queued \
       follow-up\", \"submitted during recovery\"] );";
      Act "chat.set_model(\"test-model-b\");";
      Act "chat.finish_rate_limit_recovery();" ]

(* src/chatwidget/tests/rate_limit_recovery_tests.rs:45 *)
let rate_limit_recovery_preserves_settings_hold_and_clears_on_account_change () =
  scenario
    [ Setup "let (mut chat, _events, mut ops) = \
       make_chatwidget_manual(Some(\"test-model-a\")).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_queue_autosend_suppressed(/*suppressed*/ true);";
      Act "chat.on_rate_limit_error(RateLimitErrorKind::UsageLimit, \"Usage \
       exhausted\".into());";
      Act "chat.queue_user_message(UserMessage::from(\"queued follow-up\"));";
      Act "chat.finish_rate_limit_recovery();";
      Check "assert_no_submit_op(&mut ops);";
      Check "assert!(chat.input_queue.suppress_queue_autosend);";
      Check "assert!(!chat.input_queue.rate_limit_recovery_pending);";
      Act "chat.on_rate_limit_error(RateLimitErrorKind::UsageLimit, \"Usage \
       exhausted\".into());";
      Act "chat.update_account_state( /*status_account_display*/ None, \
       /*plan_type*/ None, /*has_chatgpt_account*/ false, \
       /*has_codex_backend_auth*/ false, );" ]

let all_scenarios =
  [ clipped_full_access_confirmation_discloses_hidden_warning_text ();
    permission_picker_retry_and_confirmation_follow_configured_bindings ();
    permission_shortcuts_reject_ambiguous_control_bindings ();
    permission_shortcuts_cycle_builtin_modes ();
    permission_shortcuts_respect_managed_mode_requirements ();
    permission_shortcuts_load_once_and_reuse_the_picker_catalog ();
    cloud_plugins_picker_resolves_beneath_another_modal ();
    cloud_plugin_autocomplete_submits_the_selected_hosted_link ();
    cloud_plugins_picker_preserves_draft_and_autocomplete_submits ();
    desktop_cloud_plugin_link_renders_as_a_mention ();
    cloud_recall_resubmits_desktop_links_and_legacy_mentions ();
    plugins_popup_uses_product_labels_for_remote_and_personal_tabs ();
    plugins_popup_preserves_workspace_tab_across_load_and_detail_navigation ();
    plugins_popup_remote_local_dedupe_prefers_installed_remote_after_mapped_shares ();
    plugin_detail_not_installable_plugin_disables_install_action ();
    program_status_tracks_live_results_and_resolved_approvals ();
    program_status_does_not_treat_replayed_results_as_new_or_hide_follow_up_work ();
    live_async_question_notifies_once_and_takes_priority_over_turn_completion ();
    async_question_notifications_respect_settings_and_ignore_empty_batches ();
    async_question_notification_summarizes_batches_and_bounds_long_titles ();
    async_question_notification_expires_when_turn_ends ();
    question_turn_end_never_merges_unsubmitted_text_with_the_main_draft ();
    question_turn_end_keeps_collapsed_drafts_only_on_success ();
    question_turn_end_interrupt_restores_only_queued_input_and_main_draft ();
    assert_main_draft_without_questions ();
    only_a_terminal_error_for_the_replayed_turn_retires_its_draft ();
    older_completion_cannot_displace_an_active_or_completed_question_draft ();
    delayed_live_failure_or_interruption_leaves_the_current_question_alone ();
    replayed_idle_preserves_question_draft_until_completion ();
    completed_question_keeps_drafted_request_in_place_until_superseded ();
    question_completion_requires_redraw_before_next_becomes_send ();
    completed_question_still_submits_a_tagged_reply ();
    openai_api_key_can_recall_unadvertised_flex_without_suggesting_it ();
    current_settings_offer_model_permissions_and_status_layouts ();
    saved_quick_dials_save_and_clear_picker_snapshots ();
    rate_limit_recovery_holds_submissions_until_model_change ();
    rate_limit_recovery_preserves_settings_hold_and_clears_on_account_change () ]
