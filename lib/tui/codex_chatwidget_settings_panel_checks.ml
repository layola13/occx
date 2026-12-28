(* ChatWidget settings panel checks: body transcription.
   Upstream: src/chatwidget/tests/popups_and_settings.rs at 52baeae
   (51 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: settings/keymap/config panels, picker
   navigation and snapshot rendering (declarations 52-102 of 102).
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

(* ---- src/chatwidget/tests/popups_and_settings.rs ---- *)

(* src/chatwidget/tests/popups_and_settings.rs:3224 *)
let apps_refresh_failure_without_full_snapshot_falls_back_to_installed_apps () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.config .features .enable(Feature::Apps) \
       .expect(\"test config should allow feature update\");";
      Act "chat.bottom_pane.set_connectors_enabled(/*enabled*/ true);";
      Act "chat.on_connectors_loaded( Ok(ConnectorsSnapshot { \
       connectors: vec![AppInfo { id: \
       \"unit_test_apps_refresh_failure_fallback_connector\".to_string(), \
       name: \"Notion\".to_st...";
      Act "icon_dark_assets: None, distribution_channel: None, \
       branding: None, app_metadata: None, labels: None, \
       install_url: \
       Some(\"https://example.test/notion\".to_string()), is_...";
      Check "assert!( loading_popup.contains(\"Loading installed and \
       available apps...\"), \"expected /apps to keep showing \
       loading before the final result, got:\\n{loading_popup}\"";
      Check "assert_matches!( &chat.connectors.cache, \
       ConnectorsCacheState::Ready(snapshot) if \
       snapshot.connectors.len() == 1";
      Check "assert!( popup.contains(\"Installed 1 of 1 available \
       apps.\"), \"expected /apps to fall back to the installed \
       apps snapshot, got:\\n{popup}\"";
      Check "assert!( popup.contains(\"Installed · Press Enter to open \
       the app page\"), \"expected the fallback popup to behave \
       like the installed apps view, got:\\n{popup}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:3285 *)
let apps_popup_shows_disabled_status_for_installed_but_disabled_apps () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.config .features .enable(Feature::Apps) \
       .expect(\"test config should allow feature update\");";
      Act "chat.bottom_pane.set_connectors_enabled(/*enabled*/ true);";
      Act "chat.on_connectors_loaded( Ok(ConnectorsSnapshot { \
       connectors: vec![AppInfo { id: \
       \"connector_1\".to_string(), name: \"Notion\".to_string(), \
       description: Some(\"Workspace d...";
      Act "distribution_channel: None, branding: None, app_metadata: \
       None, labels: None, install_url: \
       Some(\"https://example.test/notion\".to_string()), \
       is_accessible: true, is_ena...";
      Act "chat.add_connectors_output();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!( popup.contains(\"Installed · Disabled · Press \
       Enter to open the app page\"), \"expected selected app \
       description to include disabled status, got:\\n{popup}\"";
      Check "assert!( popup.contains(\"enable/disable this app\"), \
       \"expected selected app description to mention \
       enable/disable action, got:\\n{popup}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:3330 *)
let apps_refresh_preserves_toggled_enabled_state () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.config .features .enable(Feature::Apps) \
       .expect(\"test config should allow feature update\");";
      Act "chat.bottom_pane.set_connectors_enabled(/*enabled*/ true);";
      Act "chat.on_connectors_loaded( Ok(ConnectorsSnapshot { \
       connectors: vec![AppInfo { id: \
       \"connector_1\".to_string(), name: \"Notion\".to_string(), \
       description: Some(\"Workspace d...";
      Act "distribution_channel: None, branding: None, app_metadata: \
       None, labels: None, install_url: \
       Some(\"https://example.test/notion\".to_string()), \
       is_accessible: true, is_ena...";
      Act "chat.update_connector_enabled(\"connector_1\", /*enabled*/ \
       false);";
      Act "chat.on_connectors_loaded( Ok(ConnectorsSnapshot { \
       connectors: vec![AppInfo { id: \
       \"connector_1\".to_string(), name: \"Notion\".to_string(), \
       description: Some(\"Workspace d...";
      Check "assert_matches!( &chat.connectors.cache, \
       ConnectorsCacheState::Ready(snapshot) if snapshot \
       .connectors .iter() .find(|connector| connector.id == \
       \"connector_1\") .is_som...";
      Check "assert!( popup.contains(\"Installed · Disabled · Press \
       Enter to open the app page\"), \"expected disabled status \
       to persist after reload, got:\\n{popup}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:3405 *)
let apps_popup_for_not_installed_app_uses_install_only_selected_description () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.config .features .enable(Feature::Apps) \
       .expect(\"test config should allow feature update\");";
      Act "chat.bottom_pane.set_connectors_enabled(/*enabled*/ true);";
      Act "chat.on_connectors_loaded( Ok(ConnectorsSnapshot { \
       connectors: vec![AppInfo { id: \
       \"connector_2\".to_string(), name: \"Linear\".to_string(), \
       description: Some(\"Project tra...";
      Act "distribution_channel: None, branding: None, app_metadata: \
       None, labels: None, install_url: \
       Some(\"https://example.test/linear\".to_string()), \
       is_accessible: false, is_en...";
      Act "chat.add_connectors_output();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!( popup.contains(\"Can be installed · Press Enter \
       to open the app page to install\"), \"expected selected \
       app description to be install-only for not-installed \
       apps...";
      Check "assert!( !popup.contains(\"enable/disable this app\"), \
       \"did not expect enable/disable text for not-installed \
       apps, got:\\n{popup}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:3450 *)
let experimental_features_popup_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let features = vec![ ExperimentalFeatureItem { key: \
       Feature::JsRepl.key().to_string(), writable: true, name: \
       \"JavaScript REPL\".to_string(), description: \"Enable a \
       pers...";
      Act "enabled: false,";
      Act "ExperimentalFeatureItem {";
      Act "key: Feature::ShellTool.key().to_string(), writable: true, \
       name: \"Shell tool\".to_string(), description: \"Allow the \
       model to run shell commands.\".to_string(), enabled:...";
      Act "ExperimentalFeatureItem {";
      Act "key: \"voice_conversations\".to_string(), writable: true, \
       name: \"Voice conversations\".to_string(), description: \
       \"Talk with Codex using /voice.\".to_string(), enabled: \
       false,";
      Act "];";
      Setup "let view = ExperimentalFeaturesView::new( features, \
       ThreadId::new(), /*catalog_rx*/ None, \
       chat.app_event_tx.clone(), \
       crate::keymap::RuntimeKeymap::default_list(),";
      Snapshot "assert_chatwidget_snapshot!(\"experimental_features_popup_configured_key_chords\", \
       popup);" ]

(* src/chatwidget/tests/popups_and_settings.rs:3513 *)
let experimental_features_cancel_discards_toggle () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut keymap = \
       crate::keymap::RuntimeKeymap::default_list();";
      Act "keymap.cancel = \
       vec![crate::key_hint::plain(KeyCode::F(2))];";
      Setup "let expected_feature = Feature::JsRepl;";
      Setup "let view = ExperimentalFeaturesView::new( \
       vec![ExperimentalFeatureItem { key: \
       expected_feature.key().to_string(), writable: true, name: \
       \"JavaScript REPL\".to_string(),...";
      Act "enabled: false, }], ThreadId::new(), /*catalog_rx*/ None, \
       chat.app_event_tx.clone(), keymap,";
      Act "chat.bottom_pane.show_view(Box::new(view));";
      Check "assert!( rx.try_recv().is_err(), \"expected no updates \
       until saving the popup\"";
      Check "assert!(!chat.has_active_view(), \"remapped cancel must \
       close\");";
      Check "assert!(rx.try_recv().is_err(), \"cancel must discard the \
       toggle\");" ]

(* src/chatwidget/tests/popups_and_settings.rs:3547 *)
let experimental_popup_loading_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.open_experimental_popup();";
      Check "assert!(!chat.has_active_view());";
      Check "let cell = assert_matches!(rx.try_recv(), \
       Ok(AppEvent::InsertHistoryCell(cell)) => cell);";
      Snapshot "insta::assert_snapshot!( \
       \"experimental_features_startup\", \
       lines_to_single_string(&cell.display_lines(/*width*/ 80))";
      Check "assert!(rx.try_recv().is_err());";
      Check "panic!(\"expected experimental discovery request\");";
      Check "assert!(response_tx.send(Ok(Vec::new())).is_err());";
      Check "assert!(!chat.has_active_view());";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/chatwidget/tests/popups_and_settings.rs:3573 *)
let experimental_popup_available_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.open_experimental_popup();";
      Setup "let AppEvent::FetchExperimentalFeatures { response_tx, .. \
       } = rx.try_recv().unwrap() else {";
      Check "panic!(\"expected experimental discovery request\");";
      Setup "let features = [ (\"network_proxy\", \"Network proxy\", \
       \"Apply network proxy restrictions to sandboxed sessions \
       that already have network access.\"), \
       (\"prevent_idle_sleep\",...";
      Act ".into_iter() .map(|(name, display_name, description)| \
       codex_app_server_protocol::ExperimentalFeature { name: \
       name.to_string(), stage: \
       codex_app_server_protocol::Experi...";
      Act "announcement: None, enabled: false, default_enabled: \
       false, }) .collect();";
      Act "response_tx.send(Ok(features)).unwrap();";
      Snapshot "assert_chatwidget_snapshot!(\"experimental_features_available_popup\", \
       popup);" ]

(* src/chatwidget/tests/popups_and_settings.rs:3602 *)
let feature_enable_prompts_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::MemoryTool, /*enabled*/ \
       false);";
      Act "chat.open_feature_enable_prompt(Feature::Collab);";
      Snapshot "assert_chatwidget_snapshot!( \
       \"multi_agent_enable_prompt\", render_bottom_popup(&chat, \
       /*width*/ 80)";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::EnableFeatureForNewThreads(Feature::Collab))";
      Act "chat.open_memories_popup();";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::EnableFeatureForNewThreads(Feature::MemoryTool))";
      Check "assert!(rx.try_recv().is_err());";
      Check "assert!(!chat.has_active_view());" ]

(* src/chatwidget/tests/popups_and_settings.rs:3632 *)
let memories_settings_popup_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::MemoryTool, /*enabled*/ \
       true);";
      Act "chat.config.memories.use_memories = true;";
      Act "chat.config.memories.generate_memories = false;";
      Act "chat.open_memories_popup();";
      Setup "let popup = \
       strip_osc8_for_snapshot(&render_bottom_popup(&chat, \
       /*width*/ 80));";
      Snapshot "assert_chatwidget_snapshot!(\"memories_settings_popup\", \
       popup);" ]

(* src/chatwidget/tests/popups_and_settings.rs:3645 *)
let memories_reset_confirmation_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::MemoryTool, /*enabled*/ \
       true);";
      Act "chat.config.memories.use_memories = true;";
      Act "chat.config.memories.generate_memories = false;";
      Act "chat.open_memories_popup();";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Choose how Codex uses\"));";
      Check "assert!(chat.no_modal_or_popup_active());" ]

(* src/chatwidget/tests/popups_and_settings.rs:3666 *)
let memories_settings_toggle_saves_on_enter () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::MemoryTool, /*enabled*/ \
       true);";
      Act "chat.config.memories.use_memories = true;";
      Act "chat.config.memories.generate_memories = false;";
      Act "chat.open_memories_popup();";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Char(' ')));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::UpdateMemorySettings { use_memories: true, \
       generate_memories: true, })" ]

(* src/chatwidget/tests/popups_and_settings.rs:3687 *)
let memories_reset_confirmation_sends_event_on_confirm () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::MemoryTool, /*enabled*/ \
       true);";
      Act "chat.config.memories.use_memories = true;";
      Act "chat.config.memories.generate_memories = false;";
      Act "chat.open_memories_popup();";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::ResetMemories));" ]

(* src/chatwidget/tests/popups_and_settings.rs:3703 *)
let model_selection_popup_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.open_model_popup();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"model_selection_popup\", \
       popup);" ]

(* src/chatwidget/tests/popups_and_settings.rs:3712 *)
let apply_model_list_response () =
  scenario
    [ Setup "let request_id = \
       chat.model_popup_request_id.expect(\"pending model \
       request\");";
      Check "assert!(chat.on_models_loaded(request_id, Ok(presets)));" ]

(* src/chatwidget/tests/popups_and_settings.rs:3718 *)
let model_picker_refresh_rejects_obsolete_and_unusable_replies () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let initial = \
       chat.model_catalog.try_list_models().unwrap();";
      Check "assert!(!chat.on_models_loaded(old_request, \
       Ok(refreshed.clone())));";
      Check "assert!(chat.model_popup_request_is_current(current_request));";
      Check "assert!(!chat.on_models_loaded(current_request, \
       Ok(refreshed.clone())));";
      Check "assert_eq!(chat.model_catalog.try_list_models().unwrap(), \
       initial);";
      Check "assert!(!chat.on_models_loaded(request_id, result));";
      Check "assert!(!chat.model_popup_request_is_current(request_id));";
      Check "assert_eq!(chat.model_catalog.try_list_models().unwrap(), \
       refreshed);" ]

(* src/chatwidget/tests/popups_and_settings.rs:3762 *)
let model_picker_refreshes_startup_catalog () =
  scenario
    [ Setup "for (explicit_all_models, hidden_startup) in [(false, \
       false), (true, false), (false, true)] {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let mut startup = vec![get_available_model(&chat, \
       \"gpt-5.5\")];";
      Setup "let mut refreshed = \
       chat.model_catalog.try_list_models().unwrap();";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, AppEvent::FetchModels { .. \
       }))";
      Check "assert!(chat.no_modal_or_popup_active());";
      Check "assert_eq!(chat.model_catalog.try_list_models().unwrap(), \
       refreshed);";
      Snapshot "insta::allow_duplicates! {";
      Act "render_bottom_popup(&chat, /*width*/ 80)" ]

(* src/chatwidget/tests/popups_and_settings.rs:3806 *)
let model_picker_queued_all_models_uses_refreshed_catalog () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let refreshed = \
       chat.model_catalog.try_list_models().unwrap();";
      Setup "let preset = get_available_model(&chat, \"gpt-5.5\");";
      Setup "let mut auto = preset.clone();";
      Act "auto.model = \"codex-auto-test\".to_string();";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FetchModels { \
       .. }));";
      Check "assert_eq!(chat.bottom_pane.active_view_id(), None);";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::OpenAllModelsPopup));";
      Snapshot "assert_chatwidget_snapshot!( \"model_selection_popup\", \
       render_bottom_popup(&chat, /*width*/ 80)" ]

(* src/chatwidget/tests/popups_and_settings.rs:3830 *)
let model_picker_refresh_preserves_highlight () =
  scenario
    [ Setup "for (remove_selected, reasoning_submenu, expected) in [ \
       (false, false, \"gpt-5.6-terra\"), (true, false, \
       \"gpt-5.5\"), (false, true, \"gpt-5.6-terra\"), (true, \
       true, \"gpt-5....";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let mut presets = vec![ get_available_model(&chat, \
       \"gpt-5.5\"), get_available_model(&chat, \
       \"gpt-5.6-terra\"), ];";
      Setup "for preset in &mut presets {";
      Act "preset.display_name = \"Shared display name\".to_string();";
      Check "assert_eq!(render_bottom_popup(&chat, /*width*/ 80), \
       before);";
      Snapshot "insta::allow_duplicates! {";
      Check "let selected = assert_matches!(rx.try_recv(), \
       Ok(AppEvent::OpenReasoningPopup { model }) => \
       model.model);";
      Check "assert_eq!(selected, expected);" ]

(* src/chatwidget/tests/popups_and_settings.rs:3879 *)
let model_picker_refreshes_service_tier_controls () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Act "chat.set_feature_enabled(Feature::FastMode, /*enabled*/ \
       true);";
      Act "chat.set_service_tier(Some(ServiceTier::Fast.request_value().to_string()));";
      Setup "let mut refreshed = \
       chat.model_catalog.try_list_models().unwrap();";
      Act "refreshed .iter_mut() .for_each(|model| \
       model.service_tiers.clear());";
      Act "chat.open_model_popup();";
      Check "assert_eq!(chat.current_service_tier(), None);";
      Snapshot "assert_chatwidget_snapshot!( \
       \"model_picker_refreshes_service_tier_controls\", \
       normalize_snapshot_paths(render_bottom_popup(&chat, \
       /*width*/ 80))" ]

(* src/chatwidget/tests/popups_and_settings.rs:3904 *)
let model_picker_refresh_preserves_dismissal_and_reasoning_submenu () =
  scenario
    [ Setup "for (dismiss, explicit_all_models, accept_reasoning) in [ \
       (true, false, false), (false, false, false), (false, true, \
       false), (false, false, true), (false, true, true),...";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::FetchModels { \
       .. }));";
      Check "let model = assert_matches!(rx.try_recv(), \
       Ok(AppEvent::OpenReasoningPopup { model }) => model);";
      Check "assert_eq!(chat.model_catalog.try_list_models().unwrap(), \
       refreshed);";
      Check "assert_eq!(render_bottom_popup(&chat, /*width*/ 80), \
       before);";
      Check "assert!(chat.no_modal_or_popup_active());";
      Snapshot "insta::allow_duplicates! {";
      Snapshot "assert_chatwidget_snapshot!( \"model_selection_popup\", \
       render_bottom_popup(&chat, /*width*/ 80)" ]

(* src/chatwidget/tests/popups_and_settings.rs:3958 *)
let model_picker_refresh_dismisses_empty_choices () =
  scenario
    [ Setup "for (explicit_all_models, reasoning_submenu, \
       routing_refresh) in [ (false, false, false), (true, false, \
       false), (false, true, false), (true, true, false), (false, \
       fals...";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Check "assert!(!chat.model_catalog.models().is_empty());";
      Check "assert!(chat.model_catalog.models().is_empty());";
      Check "assert_eq!(render_bottom_popup(&chat, /*width*/ 80), \
       before);";
      Check "assert_eq!(chat.bottom_pane.active_view_id(), None);";
      Check "let cell = assert_matches!(rx.try_recv(), \
       Ok(AppEvent::InsertHistoryCell(cell)) => cell);";
      Snapshot "insta::allow_duplicates! {";
      Snapshot "insta::assert_snapshot!( \
       lines_to_single_string(&cell.display_lines(/*width*/ 80)), \
       @\"• No additional models are available right now.\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:4010 *)
let skills_menu_default_mentions_shortcut_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.open_skills_menu();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"skills_menu_default_mentions_shortcut\", \
       popup);" ]

(* src/chatwidget/tests/popups_and_settings.rs:4019 *)
let model_picker_hides_show_in_picker_false_models_from_cache () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"test-visible-model\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let preset = |slug: &str, show_in_picker: bool| \
       ModelPreset {";
      Act "id: slug.to_string(), model: slug.to_string(), \
       display_name: slug.to_string(), description: \
       format!(\"{slug} description\"), model_specialty: None, \
       default_reasoning_eff...";
      Act "description: \"medium\".to_string(), }], \
       supports_personality: false, additional_speed_tiers: \
       Vec::new(), service_tiers: Vec::new(), \
       default_service_tier: None, availabl...";
      Act "availability_nux: None, supported_in_api: true, \
       input_modalities: default_input_modalities(),";
      Act "chat.open_model_popup_with_presets(vec![ \
       preset(\"test-visible-model\", true), \
       preset(\"test-hidden-model\", false), ]);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!( popup.contains(\"test-visible-model\"), \
       \"expected visible model to appear in picker:\\n{popup}\"";
      Check "assert!( !popup.contains(\"test-hidden-model\"), \
       \"expected hidden model to be excluded from \
       picker:\\n{popup}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:4064 *)
let server_overloaded_error_does_not_switch_models () =
  scenario
    [ Setup "let (mut chat, mut rx, mut op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "chat.set_model(\"gpt-5.2\");";
      Setup "while rx.try_recv().is_ok() {}";
      Setup "while op_rx.try_recv().is_ok() {}";
      Act "handle_error( &mut chat, \"server overloaded\", \
       Some(CodexErrorInfo::ServerOverloaded),";
      Setup "while let Ok(event) = rx.try_recv() {";
      Act "if let AppEvent::UpdateModel(model) = event {";
      Check "assert_eq!( model, \"gpt-5.2\", \"did not expect model \
       switch on server-overloaded error\"";
      Setup "while let Ok(event) = op_rx.try_recv() {";
      Check "assert!( model.is_none(), \"did not expect \
       OverrideTurnContext model update on server-overloaded \
       error\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:4096 *)
let model_reasoning_selection_popup_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::High));";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "preset.supported_reasoning_efforts.insert( 2, \
       ReasoningEffortPreset { effort: \
       ReasoningEffortConfig::Max, description: \"Maximum \
       available reasoning\".to_string(),";
      Act "preset .supported_reasoning_efforts \
       .push(ReasoningEffortPreset { effort: \
       ReasoningEffortConfig::Ultra, description: \"Ultra \
       reasoning\".to_string(), });";
      Act "preset .supported_reasoning_efforts \
       .push(ReasoningEffortPreset { effort: \
       ReasoningEffortConfig::Persistent, description: \"Continue \
       working until put to sleep\".to_stri...";
      Act "chat.open_reasoning_popup(preset);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"model_reasoning_selection_popup\", \
       popup);" ]

(* src/chatwidget/tests/popups_and_settings.rs:4129 *)
let model_advanced_reasoning_selection_popup_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::Ultra));";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "preset.supported_reasoning_efforts.extend([ \
       ReasoningEffortPreset { effort: \
       ReasoningEffortConfig::Ultra, description: \"Ultra \
       reasoning\".to_string(),";
      Act "ReasoningEffortPreset {";
      Act "effort: ReasoningEffortConfig::Max, description: \"Maximum \
       available reasoning\".to_string(),";
      Act "]);";
      Act "chat.open_advanced_reasoning_popup(preset);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"model_advanced_reasoning_selection_popup\", \
       popup);" ]

(* src/chatwidget/tests/popups_and_settings.rs:4151 *)
let model_reasoning_selection_popup_applies_custom_effort () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Setup "let custom_effort = \
       ReasoningEffortConfig::Custom(\"future\".to_string());";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::XHigh));";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "preset .supported_reasoning_efforts \
       .push(ReasoningEffortPreset { effort: \
       custom_effort.clone(), description: \"Maximum available \
       reasoning\".to_string(), });";
      Act "chat.open_reasoning_popup(preset);";
      Setup "while rx.try_recv().is_ok() {}";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_eq!( selected_effort_events, \
       vec![(\"gpt-5.5\".to_string(), Some(custom_effort))]" ]

(* src/chatwidget/tests/popups_and_settings.rs:4181 *)
let select_ultra_with_multi_agent_thread_limit () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.config .multi_agent_v2 \
       .max_concurrent_threads_per_session = max_threads;";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::High));";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "preset.default_reasoning_effort = \
       ReasoningEffortConfig::High;";
      Act "preset.supported_reasoning_efforts = vec![ \
       ReasoningEffortPreset { effort: \
       ReasoningEffortConfig::High, description: \"High \
       reasoning\".to_string(),";
      Act "ReasoningEffortPreset {";
      Act "effort: ReasoningEffortConfig::Ultra, description: \"Ultra \
       reasoning\".to_string(),";
      Act "];";
      Act "(selected_ultra, warnings)" ]

(* src/chatwidget/tests/popups_and_settings.rs:4234 *)
let ultra_reasoning_selection_warns_for_high_multi_agent_concurrency () =
  scenario
    [ Setup "let (selected_ultra, warnings) = \
       select_ultra_with_multi_agent_thread_limit(/*max_threads*/ \
       8).await;";
      Check "assert!(selected_ultra);";
      Check "assert_eq!(warnings.len(), 1);";
      Snapshot "assert_chatwidget_snapshot!( \
       \"ultra_reasoning_selection_high_multi_agent_concurrency_warning\", \
       &warnings[0]" ]

(* src/chatwidget/tests/popups_and_settings.rs:4247 *)
let ultra_reasoning_selection_skips_warning_below_threshold () =
  scenario
    [ Setup "let below_threshold = \
       select_ultra_with_multi_agent_thread_limit(/*max_threads*/ \
       7).await;";
      Check "assert_eq!(below_threshold, (true, Vec::new()));" ]

(* src/chatwidget/tests/popups_and_settings.rs:4254 *)
let max_reasoning_selection_persists_model_selection () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::High));";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "preset.supported_reasoning_efforts = \
       vec![ReasoningEffortPreset { effort: \
       ReasoningEffortConfig::Max, description: \"Maximum \
       reasoning\".to_string(), }];";
      Act "chat.open_advanced_reasoning_popup(preset);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!(events.iter().any(|event| matches!( event, \
       AppEvent::ApplyModelSelection { model, effort: \
       Some(ReasoningEffortConfig::Max), } if model == \
       \"gpt-5.5\" )));";
      Check "assert!( events .iter() .all(|event| !matches!(event, \
       AppEvent::ApplyAdvancedReasoning { .. }))" ]

(* src/chatwidget/tests/popups_and_settings.rs:4281 *)
let assert_reasoning_shortcuts_update_effort () =
  scenario
    [ Setup "for key_event in key_events {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::Medium));";
      Act "chat.handle_key_event(key_event);";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!( events .iter() .all(|event| !matches!(event, \
       AppEvent::UpdateModel(_))), \"did not expect model update \
       event for {key_event:?}; events: {events:?}\"";
      Check "assert!( events.iter().any(|event| matches!( event, \
       AppEvent::UpdateReasoningEffort(Some(effort)) if effort == \
       &expected_effort )), \"expected reasoning update event \
       fo...";
      Check "assert!( events .iter() .all(|event| !matches!(event, \
       AppEvent::PersistModelSelection { .. })), \"expected no \
       model persistence event for {key_event:?}; events: \
       {events..." ]

(* src/chatwidget/tests/popups_and_settings.rs:4316 *)
let reasoning_up_shortcuts_raise_reasoning_effort () =
  scenario
    [ Act "assert_reasoning_shortcuts_update_effort( [ \
       KeyEvent::new(KeyCode::Char('.'), KeyModifiers::ALT), \
       KeyEvent::new(KeyCode::Up, KeyModifiers::SHIFT), ], \
       ReasoningEffortCo..." ]

(* src/chatwidget/tests/popups_and_settings.rs:4328 *)
let reasoning_down_shortcuts_lower_reasoning_effort () =
  scenario
    [ Act "assert_reasoning_shortcuts_update_effort( [ \
       KeyEvent::new(KeyCode::Char(','), KeyModifiers::ALT), \
       KeyEvent::new(KeyCode::Down, KeyModifiers::SHIFT), ], \
       ReasoningEffort..." ]

(* src/chatwidget/tests/popups_and_settings.rs:4340 *)
let reasoning_shortcut_clears_armed_quit_shortcut () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::Medium));";
      Act "chat.arm_quit_shortcut(key_hint::ctrl(KeyCode::Char('c')));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('.'), \
       KeyModifiers::ALT));";
      Check "assert!(!chat.bottom_pane.quit_shortcut_hint_visible());";
      Check "assert!(chat.quit_shortcut_expires_at.is_none());";
      Check "assert!(chat.quit_shortcut_key.is_none());";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!( events .iter() .all(|event| !matches!(event, \
       AppEvent::Exit(_))), \"did not expect reasoning shortcut \
       to quit; events: {events:?}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:4361 *)
let reasoning_shortcut_is_ignored_with_model_popup_open () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::Medium));";
      Act "chat.open_model_popup();";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('.'), \
       KeyModifiers::ALT));";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!( events .iter() .all(|event| !matches!(event, \
       AppEvent::UpdateReasoningEffort(_))), \"did not expect \
       reasoning update while popup is active; events: \
       {events:?}\"";
      Check "assert!( events .iter() .all(|event| !matches!(event, \
       AppEvent::PersistModelSelection { .. })), \"did not expect \
       model persistence while popup is active; events: {event..." ]

(* src/chatwidget/tests/popups_and_settings.rs:4385 *)
let reasoning_up_shortcuts_reach_max_in_default_and_plan_modes () =
  scenario
    [ Setup "for plan_mode in [false, true] {";
      Setup "for key in [ KeyEvent::new(KeyCode::Char('.'), \
       KeyModifiers::ALT), KeyEvent::new(KeyCode::Up, \
       KeyModifiers::SHIFT), ] {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.show_welcome_banner = false;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"model-with-reasoning\".to_string()]);";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "preset .supported_reasoning_efforts \
       .push(ReasoningEffortPreset { effort: \
       ReasoningEffortConfig::Max, description: \"Maximum \
       reasoning\".to_string(), });";
      Act "if plan_mode {";
      Snapshot "assert_chatwidget_snapshot!(\"reasoning_shortcut_max_footer\", \
       snapshot);" ]

(* src/chatwidget/tests/popups_and_settings.rs:4464 *)
let reasoning_up_shortcut_does_not_silently_enter_ultra () =
  scenario
    [ Setup "for (model, model_path) in [ (\"gpt-5.5\", \"All models → \
       gpt-5.5\"), (\"codex-auto-test\", \"codex-auto-test\"), ] \
       {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "preset.id = model.to_string();";
      Act "preset.model = model.to_string();";
      Act "preset.display_name = model.to_string();";
      Check "assert!(events.iter().all(|event| !matches!( event, \
       AppEvent::UpdateReasoningEffort(_) | \
       AppEvent::ApplyAdvancedReasoning { .. } )));";
      Snapshot "insta::allow_duplicates! {";
      Snapshot "insta::assert_snapshot!( \
       messages.join(\"\").replace(model_path, \"<model path>\"), \
       @\"• Ultra is available under /model → <model path> → More \
       reasoning…\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:4515 *)
let reasoning_down_shortcut_can_leave_advanced_effort () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "preset.supported_reasoning_efforts.extend([ \
       ReasoningEffortPreset { effort: \
       ReasoningEffortConfig::Ultra, description: \"Ultra \
       reasoning\".to_string(),";
      Act "ReasoningEffortPreset {";
      Act "effort: ReasoningEffortConfig::Max, description: \"Maximum \
       reasoning\".to_string(),";
      Act "]);";
      Act "set_test_model_catalog(&mut chat, vec![preset]);";
      Check "assert!(events.iter().any(|event| matches!( event, \
       AppEvent::UpdateReasoningEffort(Some(effort)) if effort == \
       &expected )));";
      Check "assert!( events .iter() .all(|event| !matches!(event, \
       AppEvent::PersistModelSelection { .. }))" ]

(* src/chatwidget/tests/popups_and_settings.rs:4552 *)
let reasoning_popup_shows_extra_high_with_space () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Setup "let preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "chat.open_reasoning_popup(preset);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 120);";
      Check "assert!( popup.contains(\"Extra high\"), \"expected popup \
       to include 'Extra high'; popup: {popup}\"";
      Check "assert!( !popup.contains(\"Extrahigh\"), \"expected popup \
       not to include 'Extrahigh'; popup: {popup}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:4572 *)
let single_reasoning_option_skips_selection () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let single_effort = vec![ReasoningEffortPreset { effort: \
       ReasoningEffortConfig::High, description: \"Greater \
       reasoning depth for complex or ambiguous \
       problems\".to_strin...";
      Setup "let preset = ModelPreset {";
      Act "id: \"model-with-single-reasoning\".to_string(), model: \
       \"model-with-single-reasoning\".to_string(), display_name: \
       \"model-with-single-reasoning\".to_string(), \
       description:...";
      Act "supports_personality: false, additional_speed_tiers: \
       Vec::new(), service_tiers: Vec::new(), \
       default_service_tier: None, available_access_programs: \
       None, is_default: fa...";
      Act "input_modalities: default_input_modalities(),";
      Act "chat.open_reasoning_popup(preset);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Check "assert!( !popup.contains(\"Select Reasoning Level\"), \
       \"expected reasoning selection popup to be skipped\"";
      Check "assert!( events .iter() .any(|ev| matches!(ev, \
       AppEvent::ApplyModelSelection { effort: Some(effort), .. } \
       if *effort == ReasoningEffortConfig::High)), \"expected \
       reason..." ]

(* src/chatwidget/tests/popups_and_settings.rs:4622 *)
let advanced_only_reasoning_option_requires_explicit_selection () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "preset.default_reasoning_effort = \
       ReasoningEffortConfig::Ultra;";
      Act "preset.supported_reasoning_efforts = \
       vec![ReasoningEffortPreset { effort: \
       ReasoningEffortConfig::Ultra, description: \"Ultra \
       reasoning\".to_string(), }];";
      Act "chat.open_reasoning_popup(preset);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"advanced_only_reasoning_selection_popup\", \
       popup);";
      Setup "let events = std::iter::from_fn(|| \
       rx.try_recv().ok()).collect::<Vec<_>>();";
      Check "assert!(events.iter().all(|event| !matches!( event, \
       AppEvent::UpdateReasoningEffort(_) | \
       AppEvent::ApplyAdvancedReasoning { .. } | \
       AppEvent::PersistModelSelection { ....." ]

(* src/chatwidget/tests/popups_and_settings.rs:4644 *)
let auto_model_advertising_advanced_effort_opens_reasoning_picker () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let mut preset = get_available_model(&chat, \
       \"gpt-5.6-terra\");";
      Act "preset.id = \"codex-auto-test\".to_string();";
      Act "preset.model = \"codex-auto-test\".to_string();";
      Act "preset.display_name = \"codex-auto-test\".to_string();";
      Act "preset.default_reasoning_effort = \
       ReasoningEffortConfig::Medium;";
      Act "preset .supported_reasoning_efforts \
       .push(ReasoningEffortPreset { effort: \
       ReasoningEffortConfig::Ultra, description: \"Ultra \
       reasoning\".to_string(), });";
      Act "chat.open_model_popup_with_presets(vec![preset]);";
      Check "assert!(events.iter().all(|event| !matches!( event, \
       AppEvent::UpdateReasoningEffort(_) | \
       AppEvent::ApplyAdvancedReasoning { .. } | \
       AppEvent::PersistModelSelection { .....";
      Check "assert!( events .iter() .any(|event| matches!(event, \
       AppEvent::OpenReasoningPopup { .. }))" ]

(* src/chatwidget/tests/popups_and_settings.rs:4676 *)
let feedback_selection_popup_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane .set_composer_text(\"/feedback\".into(), \
       Vec::new(), Vec::new());";
      Snapshot "assert_chatwidget_snapshot!( \
       \"feedback_command_suggestion\", \
       normalize_snapshot_paths(render_bottom_popup(&chat, \
       /*width*/ 80))";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()) \
       .any(|event| matches!(event, AppEvent::OpenFeedback))";
      Act "chat.open_feedback(crate::ThreadParamsMode::Embedded, \
       /*share*/ None);";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"feedback_selection_popup\", \
       popup);" ]

(* src/chatwidget/tests/popups_and_settings.rs:4697 *)
let cloud_feedback_requires_rendering_each_disclosure_page_before_sharing () =
  scenario
    [ Setup "let (mut chat, mut events, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let id = ThreadId::new();";
      Act "chat.thread_id = Some(id);";
      Act "chat.open_feedback_consent( /*share*/ None, \
       crate::app_event::FeedbackCategory::Bug, \
       crate::ThreadParamsMode::Cloud,";
      Setup "let mut pages = Vec::new();";
      Setup "for _ in 0..3 {";
      Setup "for code in [ KeyCode::Enter, KeyCode::Char('1'), \
       KeyCode::PageDown, KeyCode::PageDown, ] {";
      Act "chat.handle_key_event(code.into());";
      Check "assert!(!chat.no_modal_or_popup_active());";
      Check "assert!( std::iter::from_fn(|| \
       events.try_recv().ok()).any(|event| matches!( event, \
       AppEvent::OpenFeedbackNote { consent: \
       crate::app_event::FeedbackConsent::CloudHisto..." ]

(* src/chatwidget/tests/popups_and_settings.rs:4734 *)
let feedback_stops_before_collecting_a_note_when_no_destination_is_available () =
  scenario
    [ Act "use crate::ThreadParamsMode;";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = None;";
      Act "chat.open_feedback(ThreadParamsMode::Cloud, /*share*/ \
       None);";
      Act "chat.config.feedback_enabled = false;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.open_feedback(ThreadParamsMode::Cloud, /*share*/ \
       None);";
      Act "chat.open_feedback(ThreadParamsMode::Remote, /*share*/ \
       None);";
      Check "assert!(chat.bottom_pane.no_modal_or_popup_active());";
      Snapshot "insta::assert_snapshot!(messages.trim(), @\" • Open a \
       Cloud thread to send feedback. • Feedback uploads are \
       disabled, and saving a ZIP requires a local app server. • \
       Fe..." ]

(* src/chatwidget/tests/popups_and_settings.rs:4757 *)
let feedback_upload_consent_popup_snapshot () =
  scenario
    [ Act "use crate::app_event::FeedbackConsent;";
      Act "use crate::app_event::FeedbackDestination;";
      Setup "let (mut chat, mut rx, _) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let target = crate::app_event::FeedbackShareTarget {";
      Act "thread_id: ThreadId::new(), turn_id: \"turn-1\".into(), \
       share: \
       codex_app_server_protocol::FeedbackModelRequestShare {";
      Act "user_id: \"user\".into(), chatgpt_account_id: \
       \"workspace\".into(),";
      Act "chat.open_feedback(crate::ThreadParamsMode::Embedded, \
       Some(target.clone()));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::OpenFeedbackConsent { share: Some(pin), .. }) \
       if pin == target);";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::OpenFeedbackNote { consent: \
       FeedbackConsent::NoteOnly, share: None, .. })";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::SubmitFeedback \
       { consent: FeedbackConsent::SessionLogs, destination: \
       FeedbackDestination::OpenAi(Some(pin)), .. }) if pin =..." ]

(* src/chatwidget/tests/popups_and_settings.rs:4814 *)
let feedback_good_result_consent_popup_includes_connectivity_diagnostics_filename () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.show_selection_view(crate::bottom_pane::feedback_consent_params( \
       /*share*/ None, \
       crate::app_event::FeedbackCategory::GoodResult, \
       chat.current_rollout_path.clone()...";
      Act "/*can_save*/ true, \
       &codex_feedback::FeedbackDiagnostics::new(vec![codex_feedback::FeedbackDiagnostic \
       { headline: \"Proxy environment variables are set and may \
       affect co...";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 80);";
      Snapshot "assert_chatwidget_snapshot!(\"feedback_good_result_consent_popup\", \
       popup);" ]

(* src/chatwidget/tests/popups_and_settings.rs:4836 *)
let reasoning_popup_escape_returns_to_model_popup () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.open_model_popup();";
      Setup "let preset = get_available_model(&chat, \"gpt-5.5\");";
      Act "chat.open_reasoning_popup(preset);";
      Setup "let before_escape = render_bottom_popup(&chat, /*width*/ \
       80);";
      Check "assert!(before_escape.contains(\"Select Reasoning \
       Level\"));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Check "assert!(after_escape.contains(\"Select Model\"));";
      Check "assert!(!after_escape.contains(\"Select Reasoning \
       Level\"));" ]

(* src/chatwidget/tests/popups_and_settings.rs:4855 *)
let account_change_dismisses_the_previous_app_directory_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.on_connectors_loaded( Ok(ConnectorsSnapshot { \
       connectors: vec![serde_json::from_str( \
       r#\"{\"id\":\"previous-account\",\"name\":\"Previous \
       Account App\",\"isAccessible\":true...";
      Act "chat.add_connectors_output();";
      Setup "let before = render_bottom_popup(&chat, /*width*/ 80);";
      Act "chat.update_account_state( /*status_account_display*/ \
       None, /*plan_type*/ None, /*has_chatgpt_account*/ true, \
       /*has_codex_backend_auth*/ true,";
      Setup "let after = \
       normalize_snapshot_paths(render_bottom_popup(&chat, \
       /*width*/ 80));";
      Snapshot "assert_chatwidget_snapshot!( \
       \"connector_scope_invalidation\", format!(\"Before account \
       change:\\n{before}\\n\\nAfter account change:\\n{after}\")" ]

let all_scenarios =
  [ apps_refresh_failure_without_full_snapshot_falls_back_to_installed_apps ();
    apps_popup_shows_disabled_status_for_installed_but_disabled_apps ();
    apps_refresh_preserves_toggled_enabled_state ();
    apps_popup_for_not_installed_app_uses_install_only_selected_description ();
    experimental_features_popup_snapshot ();
    experimental_features_cancel_discards_toggle ();
    experimental_popup_loading_snapshot ();
    experimental_popup_available_snapshot ();
    feature_enable_prompts_snapshot ();
    memories_settings_popup_snapshot ();
    memories_reset_confirmation_snapshot ();
    memories_settings_toggle_saves_on_enter ();
    memories_reset_confirmation_sends_event_on_confirm ();
    model_selection_popup_snapshot ();
    apply_model_list_response ();
    model_picker_refresh_rejects_obsolete_and_unusable_replies ();
    model_picker_refreshes_startup_catalog ();
    model_picker_queued_all_models_uses_refreshed_catalog ();
    model_picker_refresh_preserves_highlight ();
    model_picker_refreshes_service_tier_controls ();
    model_picker_refresh_preserves_dismissal_and_reasoning_submenu ();
    model_picker_refresh_dismisses_empty_choices ();
    skills_menu_default_mentions_shortcut_snapshot ();
    model_picker_hides_show_in_picker_false_models_from_cache ();
    server_overloaded_error_does_not_switch_models ();
    model_reasoning_selection_popup_snapshot ();
    model_advanced_reasoning_selection_popup_snapshot ();
    model_reasoning_selection_popup_applies_custom_effort ();
    select_ultra_with_multi_agent_thread_limit ();
    ultra_reasoning_selection_warns_for_high_multi_agent_concurrency ();
    ultra_reasoning_selection_skips_warning_below_threshold ();
    max_reasoning_selection_persists_model_selection ();
    assert_reasoning_shortcuts_update_effort ();
    reasoning_up_shortcuts_raise_reasoning_effort ();
    reasoning_down_shortcuts_lower_reasoning_effort ();
    reasoning_shortcut_clears_armed_quit_shortcut ();
    reasoning_shortcut_is_ignored_with_model_popup_open ();
    reasoning_up_shortcuts_reach_max_in_default_and_plan_modes ();
    reasoning_up_shortcut_does_not_silently_enter_ultra ();
    reasoning_down_shortcut_can_leave_advanced_effort ();
    reasoning_popup_shows_extra_high_with_space ();
    single_reasoning_option_skips_selection ();
    advanced_only_reasoning_option_requires_explicit_selection ();
    auto_model_advertising_advanced_effort_opens_reasoning_picker ();
    feedback_selection_popup_snapshot ();
    cloud_feedback_requires_rendering_each_disclosure_page_before_sharing ();
    feedback_stops_before_collecting_a_note_when_no_destination_is_available ();
    feedback_upload_consent_popup_snapshot ();
    feedback_good_result_consent_popup_includes_connectivity_diagnostics_filename ();
    reasoning_popup_escape_returns_to_model_popup ();
    account_change_dismisses_the_previous_app_directory_snapshot () ]
