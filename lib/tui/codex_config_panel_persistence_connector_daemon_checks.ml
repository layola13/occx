(* codex config panel persistence connector daemon checks: body transcription.
   Upstream: config panel, config persistence, connector mentions and daemon menu tests
   at 52baeae (39 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: inputs, keys, widths,
   snapshot names and asserted text/styles follow
   upstream; executable semantic pins for the
   pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty
   shapes registered only, no replacement. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/app/config_panel_tests.rs ---- *)

(* src/app/config_panel_tests.rs:15 *)
let open_effects_editor () =
  scenario
    [ Setup "let handoff = ConfigEditorHandoff::new( ConfigEditor::Effects, \
       crate::key_hint::plain(KeyCode::Enter), );";
      Act "handoff.mark_activation_inactive();";
      Act "app.chat_widget.open_config_editor( handoff, crate::config_pan \
      el::ResumeCurrentAvailability::Available, );" ]

(* src/app/config_panel_tests.rs:28 *)
let reasoning_summary_saves_explicit_auto_for_new_chats () =
  scenario
    [ Act "use codex_protocol::config_types::ReasoningSummary;";
      Setup "let mut app = Box::pin(make_test_app()).await;";
      Setup "let profile = tempfile::tempdir()?;";
      Act "std::fs::write(&path, \"\")?;";
      Check "assert_eq!( app.chat_widget.config_panel_reasoning_summary, So \
      me((server.backend_id(), None)) );";
      Check "assert!( !std::fs::read_to_string(&app.local_settings.user_con \
      fig_path) .unwrap_or_default() .contains(\"model_re...";
      Check "assert_eq!(saved[\"model_reasoning_summary\"].as_str(), Some( \
      \"auto\"));";
      Check "assert_eq!( app.chat_widget.config_ref().model_reasoning_summa \
      ry, current );" ]

(* src/app/config_panel_tests.rs:102 *)
let next_config_preference () =
  scenario
    [ Setup "let AppEvent::SaveConfigPreference(preference) = rx.try_recv() \
      ? else { panic!(\"expected config preference save\")...";
      Act "Ok(preference)" ]

(* src/app/config_panel_tests.rs:110 *)
let config_toggle_save_uses_host_config_and_applies_live_while_offline () =
  scenario
    [ Setup "let root = tempfile::tempdir()?;";
      Setup "let home = root.path().join(\"home\");";
      Act "std::fs::create_dir_all(&home)?;";
      Act "for (cwd, auto_recap) in [(&local_cwd, false), (&session_cwd,  \
      true)] { std::fs::create_dir_all(cwd.join(\".codex\"...";
      Check "assert!(!config.tui_auto_recap);";
      Check "assert!(app.chat_widget.is_in_paste_burst());";
      Check "assert_eq!( ( app.local_settings.tui.auto_recap, app.chat_widg \
      et.local_settings.tui.auto_recap, app.chat_widget....";
      Check "assert!(!app.chat_widget.is_in_paste_burst());" ]

(* src/app/config_panel_tests.rs:230 *)
let command_center_auto_close_saves_and_applies_immediately () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = crate::app::tests::make_test \
      _app_with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.chat_widget.open_config_panel();";
      Act "app.chat_widget.handle_key_event(KeyCode::Char('/').into());";
      Check "for enabled in [true, false] { app.chat_widget.handle_key_even \
      t(KeyCode::Enter.into()); let preference = next_co..." ]

(* src/app/config_panel_tests.rs:257 *)
let mouse_scroll_speed_save_updates_local_settings_and_config_file () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.save_config_preference(&mut tui, ConfigPreference::MouseSc \
      rollSpeed(1.5)) .await;";
      Act "app.prepare_conversation( ratatui::layout::Rect::new( 0, 0, 80 \
      , 24, ), None, &tui.frame_requester(), );";
      Check "assert_eq!( ( saved[\"tui\"][\"mouse_scroll_speed\"].as_float( \
      ), app.local_settings.tui.mouse_scroll_speed, app.chat..." ]

(* src/app/config_panel_tests.rs:286 *)
let effects_editor_refresh_preserves_pending_toggles () =
  scenario
    [ Setup "let (mut app, mut rx, _ops) = crate::app::tests::make_test_app \
      _with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.local_settings.tui.animations = false;";
      Act "app.chat_widget.local_settings.tui.animations = false;";
      Snapshot "insta::assert_snapshot!( \"effects_picker_after_animation_save \
      \", render_bottom_popup(&app.chat_widget, 80) );";
      Check "assert_eq!( third_preference, ConfigPreference::Toggle { setti \
      ng: ConfigToggle::Animations, enabled: true, } );";
      Check "assert!(app.chat_widget.config_panel_tui.animations);" ]

(* src/app/config_panel_tests.rs:322 *)
let effects_editor_preserves_pending_stars_while_disabled () =
  scenario
    [ Setup "let (mut app, mut rx, _ops) = crate::app::tests::make_test_app \
      _with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.local_settings.tui.animations = true;";
      Act "app.local_settings.tui.effects.starfield = true;";
      Check "assert_eq!( animations_off, ConfigPreference::Toggle { setting \
      : ConfigToggle::Animations, enabled: false, } );";
      Check "for _ in 0..3 { let preference = next_config_preference(&mut r \
      x)?; app.save_config_preference(&mut tui, preferen...";
      Check "assert_eq!( next_config_preference(&mut rx)?, ConfigPreference \
      ::Toggle { setting: ConfigToggle::ComposerStars, e..." ]

(* src/app/config_panel_tests.rs:372 *)
let effects_editor_reset_clears_pending_toggle_state () =
  scenario
    [ Setup "let (mut app, mut rx, _ops) = crate::app::tests::make_test_app \
      _with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.local_settings.tui.animations = true;";
      Act "app.local_settings.tui.effects.starfield = true;";
      Check "assert!(!app.chat_widget.config_panel_tui.effects.starfield);";
      Check "assert_eq!( next_config_preference(&mut rx)?, ConfigPreference \
      ::Toggle { setting: ConfigToggle::ComposerStars, e..." ]

(* src/app/config_panel_tests.rs:404 *)
let notification_test_delay_rejects_cancelled_and_rescheduled_timers () =
  scenario
    [ Setup "let (mut app, mut rx, _ops) = crate::app::tests::make_test_app \
      _with_channels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_notification_settings( codex_config::types::Notificati \
      onMethod::Bel, codex_config::types::NotificationCo...";
      Act "app.chat_widget.open_config_panel();";
      Check "assert!(matches!( rx.try_recv().expect(\"test notification act \
      ion\"), AppEvent::TestConfigNotification ));";
      Check "assert!(rx.try_recv().is_err());";
      Check "assert!(rx.try_recv().is_err());";
      Check "assert!(rx.try_recv().is_err());" ]

(* ---- src/app/config_persistence.rs ---- *)

(* src/app/config_persistence.rs:1498 *)
let update_reasoning_effort_updates_collaboration_mode () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.chat_widget .set_reasoning_effort(Some(ReasoningEffortConf \
      ig::Medium));";
      Act "app.on_update_reasoning_effort(Some(ReasoningEffortConfig::Hig \
      h));";
      Check "assert_eq!( app.chat_widget.current_reasoning_effort(), Some(R \
      easoningEffortConfig::High) );";
      Check "assert_eq!( app.config.model_reasoning_effort, Some(ReasoningE \
      ffortConfig::High) );" ]

(* src/app/config_persistence.rs:1516 *)
let conversation_reasoning_uses_compatible_default_for_new_threads () =
  scenario
    [ Check "for (configured_effort, expected_default_effort) in [ (Reasoni \
      ngEffortConfig::Low, ReasoningEffortConfig::Low), ..." ]

(* src/app/config_persistence.rs:1552 *)
let conversation_reasoning_keeps_previous_default_for_ultra_only_model () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.config.model = Some(\"gpt-5.5\".to_string());";
      Act "app.config.model_reasoning_effort = Some(ReasoningEffortConfig \
      ::Low);";
      Setup "let mut preset = app .model_catalog .try_list_models() .expect \
      (\"model catalog is infallible\") .into_iter() .find...";
      Check "assert_eq!(default_effort, None);";
      Check "assert_eq!(app.chat_widget.current_model(), \"ultra-only\");";
      Check "assert_eq!( app.chat_widget.current_reasoning_effort(), Some(R \
      easoningEffortConfig::Ultra) );";
      Check "assert_eq!( ( new_thread_config.model.as_deref(), new_thread_c \
      onfig.model_reasoning_effort.clone(), ), (Some(\"gp..." ]

(* src/app/config_persistence.rs:1594 *)
let conversation_reasoning_updates_active_plan_without_changing_plan_default () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.config.model_reasoning_effort = Some(ReasoningEffortConfig \
      ::Low);";
      Act "app.config.plan_mode_reasoning_effort = Some(ReasoningEffortCo \
      nfig::High);";
      Setup "let default_effort = app.on_apply_advanced_reasoning(\"gpt-5.5 \
      \", ReasoningEffortConfig::Ultra);";
      Check "assert_eq!(default_effort, Some(ReasoningEffortConfig::Low));";
      Check "assert_eq!( app.chat_widget.current_reasoning_effort(), Some(R \
      easoningEffortConfig::Ultra) );";
      Check "assert_eq!( app.chat_widget.current_reasoning_effort(), Some(R \
      easoningEffortConfig::Ultra) );";
      Check "assert_eq!( app.chat_widget.current_reasoning_effort(), Some(R \
      easoningEffortConfig::Ultra) );" ]

(* src/app/config_persistence.rs:1638 *)
let leaving_conversation_ultra_in_default_clears_the_ephemeral_plan_effort () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.config.model_reasoning_effort = Some(ReasoningEffortConfig \
      ::Low);";
      Act "app.config.plan_mode_reasoning_effort = Some(ReasoningEffortCo \
      nfig::High);";
      Check "assert_eq!( app.chat_widget.current_reasoning_effort(), Some(R \
      easoningEffortConfig::Medium) );";
      Check "assert_eq!( app.config.plan_mode_reasoning_effort, Some(Reason \
      ingEffortConfig::High) );" ]

(* src/app/config_persistence.rs:1663 *)
let leaving_conversation_ultra_in_plan_clears_the_ephemeral_default_effort () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.config.model_reasoning_effort = Some(ReasoningEffortConfig \
      ::Low);";
      Act "app.config.plan_mode_reasoning_effort = Some(ReasoningEffortCo \
      nfig::High);";
      Check "assert_eq!( app.chat_widget.current_reasoning_effort(), Some(R \
      easoningEffortConfig::Medium) );";
      Check "assert_eq!( app.config.model_reasoning_effort, Some(ReasoningE \
      ffortConfig::Low) );" ]

(* src/app/config_persistence.rs:1690 *)
let resume_model_settings_preserves_only_explicit_model_overrides () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Check "assert_eq!( app.resume_model_settings(&app.config), crate::app \
      _server_session::ResumeModelSettings::RestoreFromT...";
      Setup "let profile_path = test_path_buf(\"/tmp/work.config.toml\").ab \
      s();";
      Check "for (key, expected) in [ ( \"model\", crate::app_server_sessio \
      n::ResumeModelSettings::Launch { model: Some(\"value\"...";
      Check "assert_eq!( app.resume_model_settings(&app.config), crate::app \
      _server_session::ResumeModelSettings::RestoreFromT...";
      Act "app.config.config_layer_stack = ConfigLayerStack::new( vec![ C \
      onfigLayerEntry::new( ConfigLayerSource::SessionFl...";
      Check "assert_eq!(launch.effort, None);";
      Check "for settings in [ super::resume_model_settings_for_overrides(  \
      &app.config, &app.harness_overrides, Some(&launch)..." ]

(* src/app/config_persistence.rs:1811 *)
let refresh_in_memory_config_from_disk_loads_latest_apps_state () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Check "assert_eq!(app_enabled_in_effective_config(&app.config, &app_i \
      d), None);";
      Act "ConfigEditsBuilder::for_config(&app.config) .with_edits([ Conf \
      igEdit::SetPath { segments: vec![\"apps\".to_string(...";
      Check "assert_eq!(app_enabled_in_effective_config(&app.config, &app_i \
      d), None);";
      Check "assert_eq!( app_enabled_in_effective_config(&app.config, &app_ \
      id), Some(false) );" ]

(* src/app/config_persistence.rs:1852 *)
let refresh_in_memory_config_from_disk_keeps_cloud_requirements_for_thread_transitions () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config = config;";
      Act "app.cloud_config_bundle = cloud_config_bundle;";
      Check "let assert_cloud_requirements = |app: &App| { let config = &ap \
      p.config; assert_eq!( config .config_layer_stack ....";
      Check "assert_cloud_requirements(&app);";
      Check "assert_eq!(app_enabled_in_effective_config(&app.config, app_id \
      ), None);";
      Check "assert_eq!( app_enabled_in_effective_config(&app.config, app_i \
      d), Some(false) );" ]

(* src/app/config_persistence.rs:1910 *)
let new_session_and_config_rebuilds_keep_the_live_application_network_policy () =
  scenario
    [ Act "use codex_http_client::ClientRouteClass;";
      Act "use codex_http_client::DestinationPolicy;";
      Setup "let mut app = make_test_app().await;";
      Setup "let codex_home = tempdir()?;";
      Check "assert!(controller.publish(controller.policy().revision(), den \
      ied.clone()));";
      Check "for config in [&app.config, &new_config, &permission_config] { \
       assert_eq!(config.application_network_policy, con...";
      Check "assert!(matches!( client.get(server.uri()).send().await, Err(H \
      ttpError::Policy(NetworkPolicyDenied::Destination)...";
      Check "assert!(server.received_requests().await.unwrap().is_empty());" ]

(* src/app/config_persistence.rs:1982 *)
let refresh_in_memory_config_from_disk_best_effort_keeps_current_config_on_error () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Act "std::fs::write(codex_home.path().join(\"config.toml\"), \"[bro \
      ken\")?;";
      Check "assert_eq!(app.config, original_config);" ]

(* src/app/config_persistence.rs:1998 *)
let refresh_in_memory_config_from_disk_uses_active_chat_widget_cwd () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let original_cwd = app.config.cwd.clone();";
      Act "app.configure_test_session(crate::session_state::ThreadSession \
      State { read_only_history: false, thread_settings_...";
      Check "assert_eq!(app.chat_widget.config_ref().cwd.to_path_buf(), nex \
      t_cwd);";
      Check "assert_eq!(app.config.cwd, original_cwd);";
      Act "std::fs::write(app.config.codex_home.join(\"config.toml\"), \" \
      \")?;";
      Check "assert_eq!(candidate.0.cwd.to_path_buf(), next_cwd);";
      Check "assert_eq!(app.config.cwd.to_path_buf(), next_cwd);" ]

(* src/app/config_persistence.rs:2071 *)
let refresh_in_memory_config_from_disk_updates_live_widget_preferences () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut expected_widget_settings = app.chat_widget.local_setti \
      ngs.clone();";
      Act "expected_widget_settings.tui.terminal_resize_reflow_max_rows = \
       Some(9000);";
      Act "expected_widget_settings.tui.session_picker_view = Some(codex_ \
      config::types::SessionPickerViewMode::Comfortable);";
      Check "assert_eq!( app.local_settings.terminal_resize_reflow().max_ro \
      ws, crate::legacy_core::config::TerminalResizeRefl...";
      Check "assert_eq!( app.local_settings.tui.session_picker_view, Some(c \
      odex_config::types::SessionPickerViewMode::Comfort...";
      Check "assert_eq!(app.local_settings.tui.theme.as_deref(), Some(\"dra \
      cula\"));";
      Check "assert_eq!(app.chat_widget.local_settings, expected_widget_set \
      tings);" ]

(* src/app/config_persistence.rs:2112 *)
let overridden_disabled_guardian_does_not_apply_auto_review_companions () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let original_policy = app.config.permissions.approval_policy.v \
      alue();";
      Act "app.sync_feature_state_from_effective_config( &effective_confi \
      g, &[(Feature::GuardianApproval, true)], );";
      Check "assert!(!app.config.features.enabled(Feature::GuardianApproval \
      ));";
      Check "assert!( !app.chat_widget .config_ref() .features .enabled(Fea \
      ture::GuardianApproval) );";
      Check "assert_eq!(app.config.approvals_reviewer, ApprovalsReviewer::U \
      ser);";
      Check "assert_eq!( app.chat_widget.config_ref().approvals_reviewer, A \
      pprovalsReviewer::User );";
      Check "assert_eq!( app.config.permissions.approval_policy.value(), or \
      iginal_policy );" ]

(* src/app/config_persistence.rs:2152 *)
let new_thread_keeps_live_settings_after_failed_reload () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let server = crate::start_embedded_app_server_for_picker(&app. \
      config).await?;";
      Act "app.config.codex_home = home.path().to_path_buf().abs();";
      Act "std::fs::write(&config_path, \"[tui]\\ntheme = 'dracula'\\n\") \
      ?;";
      Check "assert_eq!(settings, app.local_settings);" ]

(* src/app/config_persistence.rs:2171 *)
let rebuild_config_for_resume_or_fallback_uses_current_config_on_same_cwd_error () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.sync_tui_theme_selection(\"dracula\".to_string());";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Check "assert_eq!(resume_config, (current_config, app.local_settings. \
      clone()));" ]

(* src/app/config_persistence.rs:2193 *)
let rebuild_config_for_resume_or_fallback_errors_when_cwd_changes () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Act "std::fs::write(codex_home.path().join(\"config.toml\"), \"[bro \
      ken\")?;";
      Check "assert!(result.is_err());" ]

(* src/app/config_persistence.rs:2214 *)
let sync_tui_theme_selection_updates_chat_widget_config_copy () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.sync_tui_theme_selection(\"dracula\".to_string());";
      Check "assert_eq!(app.local_settings.tui.theme.as_deref(), Some(\"dra \
      cula\"));";
      Check "assert_eq!( app.chat_widget.local_settings.tui.theme.as_deref( \
      ), Some(\"dracula\") );";
      Check "assert_eq!( app.chat_widget.config_panel_tui.theme.as_deref(), \
       Some(\"dracula\") );" ]

(* src/app/config_persistence.rs:2231 *)
let replacement_preserves_live_local_settings_and_server_auth_requirement () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.sync_tui_theme_selection(\"dracula\".to_string());";
      Act "app.chat_widget.requires_openai_auth = false;";
      Check "assert_eq!(replacement.local_settings, app.local_settings);";
      Check "assert!(!replacement.requires_openai_auth);";
      Check "assert_eq!( crate::markdown_render::render_markdown_text(sourc \
      e).to_string(), source );" ]

(* src/app/config_persistence.rs:2259 *)
let sync_tui_pet_selection_updates_chat_widget_config_copy () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.sync_tui_pet_selection(\"chefito\".to_string());";
      Check "assert_eq!(app.local_settings.tui.pet.as_deref(), Some(\"chefi \
      to\"));";
      Check "assert_eq!( app.chat_widget.local_settings.tui.pet.as_deref(), \
       Some(\"chefito\") );" ]

(* src/app/config_persistence.rs:2272 *)
let sync_tui_pet_disabled_updates_chat_widget_config_copy () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.sync_tui_pet_disabled();";
      Check "assert_eq!( app.local_settings.tui.pet.as_deref(), Some(crate: \
      :pets::DISABLED_PET_ID) );";
      Check "assert_eq!( app.chat_widget.local_settings.tui.pet.as_deref(), \
       Some(crate::pets::DISABLED_PET_ID) );" ]

(* ---- src/app/connector_mentions_tests.rs ---- *)

(* src/app/connector_mentions_tests.rs:13 *)
let mockresponses_decl =
  "enum MockResponses { FirstBatchFails, Unsupported }"

(* src/app/connector_mentions_tests.rs:18 *)
let load_mock_mentions () =
  scenario
    [ Setup "let listener = TcpListener::bind(\"127.0.0.1:0\").await?;";
      Setup "let websocket_url = format!(\"ws://{}\", listener.local_addr() \
      ?);";
      Check "let server = tokio::spawn(async move { let (stream, _) = liste \
      ner.accept().await?; let mut websocket = accept_as...";
      Act "client.shutdown().await?;";
      Act "Ok((snapshot, server.await??))" ]

(* src/app/connector_mentions_tests.rs:138 *)
let installed_connector_mentions_read_callable_apps_in_bounded_thread_scoped_batches () =
  scenario
    [ Setup "let (snapshot, read_batches) = load_mock_mentions(MockResponse \
      s::FirstBatchFails).await?;";
      Check "assert_eq!(read_batches, vec![100, 3]);";
      Check "assert_eq!(snapshot.connectors.len(), 105);";
      Check "assert!(snapshot.connectors[103..].iter().all(|app| !app.is_en \
      abled));";
      Setup "let selected_apps = snapshot .connectors .iter() .filter(|app| \
       [\"app-000\", \"app-100\", \"app-102\"].contains(&app.i...";
      Check "assert_eq!( selected_apps, [\"Connector app-100\", \"Runtime 0 \
      00\", \"app-102\"] );";
      Act "Ok(())" ]

(* src/app/connector_mentions_tests.rs:158 *)
let installed_connector_mentions_fall_back_for_legacy_app_servers () =
  scenario
    [ Setup "let (snapshot, read_batches) = load_mock_mentions(MockResponse \
      s::Unsupported).await?;";
      Check "assert!(read_batches.is_empty());";
      Check "assert_eq!( snapshot.connectors, serde_json::from_value::<Vec< \
      AppInfo>>(json!([ { \"id\": \"installed\", \"name\": \"In...";
      Act "Ok(())" ]

(* ---- src/app/daemon_menu_tests.rs ---- *)

(* src/app/daemon_menu_tests.rs:10 *)
let daemon_version_notice_preserves_manual_update_guidance () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.app_server_target = AppServerTarget::LocalDaemon { allow_e \
      mbedded_fallback: true, endpoint: crate::RemoteApp...";
      Setup "let view = app.agents_overview_view(Vec::new(), None);";
      Act "app.chat_widget.show_bottom_pane_view(Box::new(view));";
      Snapshot "for (client, server, comparison) in [ (\"0.155.0-alpha.23\",  \
      \"0.155.0-alpha.22\", \"older than\"), (\"0.155.0-alpha.23..." ]

(* src/app/daemon_menu_tests.rs:66 *)
let daemon_menu_is_read_only_and_confirmation_can_cancel_or_handoff () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (chat, _, mut rx, _) = make_chatwidget_manual_with_sender( \
      ).await;";
      Act "app.chat_widget = chat;";
      Act "std::fs::create_dir(package.path().join(\"bin\")).unwrap();";
      Snapshot "insta::assert_snapshot!(overview.lines().find(|line| line.cont \
      ains(\"Service v\")).unwrap().trim(), @\"Service v0.1...";
      Check "assert!(matches!( rx.try_recv().unwrap(), AppEvent::ConfirmDae \
      monRestart ));";
      Check "crate::terminal_palette::with_test_default_colors( crate::term \
      inal_probe::DefaultColors { fg: (229, 229, 229), b...";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/app/daemon_menu_tests.rs:297 *)
let unavailable_daemon_menu_offers_guidance_without_update_actions () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.daemon_cli_executable = Some(AbsolutePathBuf::from_absolut \
      e_path(std::env::current_exe().unwrap()).unwrap());";
      Setup "let (chat, _, mut rx, _) = make_chatwidget_manual_with_sender( \
      ).await;";
      Act "app.chat_widget = chat;";
      Snapshot "insta::assert_snapshot!( \"daemon_remote_guidance\", render_bo \
      ttom_popup(&app.chat_widget, 80) );";
      Check "assert!(rx.try_recv().is_err());";
      Check "assert_eq!(app.pending_update_action, None);" ]

(* src/app/daemon_menu_tests.rs:326 *)
let managed_policy_removes_daemon_update_actions () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.daemon_cli_executable = Some(AbsolutePathBuf::from_absolut \
      e_path(std::env::current_exe().unwrap()).unwrap());";
      Act "app.open_daemon_menu(Some( \"Daemon updates are disabled by ma \
      naged policy (features.daemon_updates = false).\", ));";
      Snapshot "insta::assert_snapshot!( \"daemon_updates_disabled\", render_b \
      ottom_popup(&app.chat_widget, 80) );" ]

let all_scenarios =
  [ open_effects_editor ();
    reasoning_summary_saves_explicit_auto_for_new_chats ();
    next_config_preference ();
    config_toggle_save_uses_host_config_and_applies_live_while_offline ();
    command_center_auto_close_saves_and_applies_immediately ();
    mouse_scroll_speed_save_updates_local_settings_and_config_file ();
    effects_editor_refresh_preserves_pending_toggles ();
    effects_editor_preserves_pending_stars_while_disabled ();
    effects_editor_reset_clears_pending_toggle_state ();
    notification_test_delay_rejects_cancelled_and_rescheduled_timers ();
    update_reasoning_effort_updates_collaboration_mode ();
    conversation_reasoning_uses_compatible_default_for_new_threads ();
    conversation_reasoning_keeps_previous_default_for_ultra_only_model ();
    conversation_reasoning_updates_active_plan_without_changing_plan_default ();
    leaving_conversation_ultra_in_default_clears_the_ephemeral_plan_effort ();
    leaving_conversation_ultra_in_plan_clears_the_ephemeral_default_effort ();
    resume_model_settings_preserves_only_explicit_model_overrides ();
    refresh_in_memory_config_from_disk_loads_latest_apps_state ();
    refresh_in_memory_config_from_disk_keeps_cloud_requirements_for_thread_transitions ();
    new_session_and_config_rebuilds_keep_the_live_application_network_policy ();
    refresh_in_memory_config_from_disk_best_effort_keeps_current_config_on_error ();
    refresh_in_memory_config_from_disk_uses_active_chat_widget_cwd ();
    refresh_in_memory_config_from_disk_updates_live_widget_preferences ();
    overridden_disabled_guardian_does_not_apply_auto_review_companions ();
    new_thread_keeps_live_settings_after_failed_reload ();
    rebuild_config_for_resume_or_fallback_uses_current_config_on_same_cwd_error ();
    rebuild_config_for_resume_or_fallback_errors_when_cwd_changes ();
    sync_tui_theme_selection_updates_chat_widget_config_copy ();
    replacement_preserves_live_local_settings_and_server_auth_requirement ();
    sync_tui_pet_selection_updates_chat_widget_config_copy ();
    sync_tui_pet_disabled_updates_chat_widget_config_copy ();
    load_mock_mentions ();
    installed_connector_mentions_read_callable_apps_in_bounded_thread_scoped_batches ();
    installed_connector_mentions_fall_back_for_legacy_app_servers ();
    daemon_version_notice_preserves_manual_update_guidance ();
    daemon_menu_is_read_only_and_confirmation_can_cancel_or_handoff ();
    unavailable_daemon_menu_offers_guidance_without_update_actions ();
    managed_policy_removes_daemon_update_actions () ]

(* ---- executable semantic pins ---- *)
let config_panel_persistence_connector_daemon_pin =
  let module C = Codex_app_config_persistence_permissions in
  C.clear_ephemeral_plan_plan ~new_is_ultra:false
    ~current_is_ultra:true ~plan_is_ultra:false
  && not (C.clear_ephemeral_plan_plan ~new_is_ultra:false
            ~current_is_ultra:true ~plan_is_ultra:true)
  && C.clear_ephemeral_default_plan ~new_is_ultra:false
       ~plan_is_ultra:true ~default_is_ultra:false
  && C.resume_model_plan ~accepted_migration:false
       ~harness_model:false ~launch_model:false
       ~launch_effort:false ~harness_provider:false
       ~launch_provider:false = C.Resume_restore_thread
  && C.reasoning_label None = "default"
  && C.reasoning_label (Some "high") = "high"
  && C.memory_edits_plan ~use_changed:true
       ~generate_changed:true
     = [ C.memories_use_key; C.memories_generate_key ]
