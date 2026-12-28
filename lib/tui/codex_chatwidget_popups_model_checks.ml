(* ChatWidget popups model checks: body transcription.
   Upstream: src/chatwidget/tests/popups_and_settings.rs at 52baeae
   (51 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: model/reasoning/service-tier popups, picker
   navigation and snapshot rendering (declarations 1-51 of 102).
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

(* src/chatwidget/tests/popups_and_settings.rs:18 *)
let experimental_mode_plan_is_ignored_on_startup () =
  scenario
    [ Setup "let codex_home = tempdir().expect(\"tempdir\");";
      Setup "let cfg = ConfigBuilder::default() \
       .codex_home(codex_home.path().to_path_buf()) \
       .cli_overrides(vec![ ( \
       \"features.collaboration_modes\".to_string(), \
       TomlValue::Boolean(t...";
      Act ".await .expect(\"config\");";
      Setup "let resolved_model = \
       get_model_offline_for_tests(cfg.model.as_deref());";
      Setup "let session_telemetry = test_session_telemetry(&cfg, \
       resolved_model.as_str());";
      Setup "let init = ChatWidgetInit {";
      Act "requires_openai_auth: true, local_settings: \
       crate::test_support::client_settings(&cfg), config: \
       cfg.clone(), frame_requester: \
       FrameRequester::test_dummy(), app_event_t...";
      Act "enhanced_keys_supported: false, has_chatgpt_account: \
       false, has_codex_backend_auth: false, model_catalog: \
       test_model_catalog(&cfg), feedback: \
       codex_feedback::CodexFeed...";
      Check "assert_eq!(chat.active_collaboration_mode_kind(), \
       ModeKind::Default);";
      Check "assert_eq!(chat.current_model(), resolved_model);" ]

(* src/chatwidget/tests/popups_and_settings.rs:66 *)
let plugins_popup_loading_state_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.add_plugins_output();";
      Check "let request_id = assert_matches!(rx.try_recv(), \
       Ok(AppEvent::CheckPlugins { request_id, .. }) => \
       request_id);";
      Check "assert!( popup.contains(\"Loading available plugins...\"), \
       \"expected /plugins to open in a loading state before the \
       marketplace arrives, got:\\n{popup}\"";
      Check "assert!(rx.try_recv().is_err());";
      Check "assert!(!chat.has_active_view());";
      Check "let cell = assert_matches!(rx.try_recv(), \
       Ok(AppEvent::InsertHistoryCell(cell)) => cell);";
      Check "assert!( \
       lines_to_single_string(&cell.display_lines(/*width*/ \
       80)).contains(\"Plugins are disabled.\")";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::SettingsSelectionClosed));" ]

(* src/chatwidget/tests/popups_and_settings.rs:112 *)
let marketplace_upgrade_loading_popup_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Act "chat.open_marketplace_upgrade_loading_popup(Some(\"debug\"));";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Setup "let upgrade_lines = popup .lines() .map(str::trim) \
       .filter(|line| line.contains(\"Upgrading\")) \
       .collect::<Vec<_>>() .join(\" | \");";
      Snapshot "insta::assert_snapshot!( upgrade_lines, @\"Upgrading debug \
       marketplace... | › Upgrading debug marketplace... This \
       updates when marketplace upgrade completes\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:132 *)
let marketplace_upgrade_failure_includes_backend_messages_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let cwd = chat.config.cwd.clone();";
      Act "chat.on_marketplace_upgrade_loaded( cwd.to_path_buf(), \
       Ok(MarketplaceUpgradeResponse { selected_marketplaces: \
       vec![\"debug\".to_string(), \"tools\".to_string()], \
       upgraded_...";
      Act "message: \"git ls-remote marketplace source failed with \
       status 128: authentication failed\".to_string(),";
      Act "MarketplaceUpgradeErrorInfo {";
      Act "marketplace_name: \"tools\".to_string(), message: \"failed \
       to validate upgraded marketplace root: marketplace root \
       does not contain a supported manifest\".to_string(),";
      Act "], }),";
      Setup "let rendered = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) \
       .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!( rendered.trim(), @\"■ Failed to \
       upgrade 2 marketplaces: debug: git ls-remote marketplace \
       source failed with status 128: authentication failed;..." ]

(* src/chatwidget/tests/popups_and_settings.rs:167 *)
let hooks_popup_shows_list_diagnostics () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let cwd = chat.config.cwd.clone();";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.on_hooks_loaded( HooksListTarget::Thread(thread_id), \
       Ok(HooksListEntry { cwd: cwd.to_path_buf(), hooks: \
       Vec::new(), warnings: vec![\"skipped invalid matcher for \
       Pr...";
      Act "}], }),";
      Setup "let popup = \
       normalize_snapshot_paths(render_bottom_popup(&chat, \
       /*width*/ 112));";
      Snapshot "assert_chatwidget_snapshot!(\"hooks_popup_shows_list_diagnostics\", \
       popup);" ]

(* src/chatwidget/tests/popups_and_settings.rs:191 *)
let plugins_popup_snapshot_shows_all_marketplaces_and_sorts_installed_then_name () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let response = plugins_test_response(vec![ \
       plugins_test_curated_marketplace(vec![ \
       plugins_test_summary( \"plugin-bravo\", \"bravo\", \
       Some(\"Bravo Search\"), Some(\"Search doc...";
      Act "\"plugin-alpha\", \"alpha\", Some(\"Alpha Sync\"), \
       Some(\"Already installed but disabled.\"), /*installed*/ \
       true, /*enabled*/ false, PluginInstallPolicy::Available, \
       ), plugins...";
      Act "/*enabled*/ false, \
       PluginInstallPolicy::InstalledByDefault, ), ]), \
       plugins_test_repo_marketplace(vec![plugins_test_summary( \
       \"plugin-hidden\", \"hidden\", Some(\"Hidden Rep...";
      Act ")]), ]);";
      Act "render_loaded_plugins_popup(&mut chat, response);";
      Check "assert!( popup.contains(\"Hidden Repo Plugin\"), \
       \"expected /plugins to include non-curated marketplaces, \
       got:\\n{popup}\"";
      Check "assert!( plugins_test_popup_row_position(&popup, \"Alpha \
       Sync\") < plugins_test_popup_row_position(&popup, \"Bravo \
       Search\") && plugins_test_popup_row_position(&popup, \
       \"Br...";
      Act "< plugins_test_popup_row_position(&popup, \"Starter\"), \
       \"expected /plugins rows to sort installed plugins first, \
       then alphabetically, got:\\n{popup}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:254 *)
let plugins_popup_keeps_loaded_marketplace_state_with_load_errors () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let mut response = \
       plugins_test_response(vec![plugins_test_curated_marketplace(Vec::new())]);";
      Act "response .marketplace_load_errors \
       .push(MarketplaceLoadErrorInfo { marketplace_path: \
       plugins_test_absolute_path(\"marketplaces/broken\"), \
       message: \"failed to load market...";
      Setup "let popup = render_loaded_plugins_popup(&mut chat, \
       response);";
      Check "assert!( popup.contains(\"No marketplace plugins \
       available\") && !popup.contains(\"Marketplace \
       unavailable\"), \"expected /plugins to keep the loaded \
       marketplace state, got..." ]

(* src/chatwidget/tests/popups_and_settings.rs:275 *)
let plugins_popup_truncates_long_descriptions_in_list_rows () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let response = \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       plugins_test_summary( \"plugin-alpha\", \"alpha\", \
       Some(\"Alpha\"), Some(\"Short description....";
      Act "\"plugin-verbose\", \"verbose\", Some(\"Verbose Plugin\"), \
       Some(\"This description keeps going and going until the \
       row would normally wrap.\"), /*installed*/ false, \
       /*enabled*...";
      Setup "let cwd = chat.config.cwd.to_path_buf();";
      Act "chat.on_plugins_loaded(cwd, Ok(response));";
      Act "chat.add_plugins_output();";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 70);";
      Snapshot "insta::assert_snapshot!( verbose_row, @\" [-] Verbose \
       Plugin Available · OpenAI Curated · This description k…\"";
      Check "assert!( !popup .contains(\"This description keeps going \
       and going until the row would normally wrap.\"), \
       \"expected the long plugin description to truncate instead \
       of wr..." ]

(* src/chatwidget/tests/popups_and_settings.rs:321 *)
let plugins_popup_add_marketplace_tab_opens_prompt_and_submits_source () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let cwd = chat.config.cwd.to_path_buf();";
      Check "assert!( popup.contains(\"Add a marketplace from a Git \
       repo or local root.\"), \"expected Add marketplace tab, \
       got:\\n{popup}\"";
      Check "other => panic!(\"expected OpenMarketplaceAddPrompt event, \
       got {other:?}\"),";
      Check "assert!( prompt.contains(\"owner/repo, git URL, or local \
       marketplace path\"), \"expected marketplace source prompt, \
       got:\\n{prompt}\"";
      Check "assert_eq!(source, \"owner/repo\");";
      Check "other => panic!(\"expected OpenMarketplaceAddLoading \
       event, got {other:?}\"),";
      Check "assert_eq!(event_cwd, cwd);";
      Check "other => panic!(\"expected FetchMarketplaceAdd event, got \
       {other:?}\")," ]

(* src/chatwidget/tests/popups_and_settings.rs:377 *)
let plugins_popup_upgrades_user_configured_git_marketplace_from_marketplace_tab () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let cwd = chat.config.cwd.to_path_buf();";
      Check "assert!( popup.contains(\"Repo Marketplace.\") && \
       popup.contains(\"⌃u upgrade\") && popup.contains(\"⌃r \
       remove\") && popup.contains(\"Debug Plugin\"), \"expected \
       upgradeable us...";
      Check "assert_eq!(marketplace_name, Some(\"repo\".to_string()));";
      Check "other => panic!(\"expected OpenMarketplaceUpgradeLoading \
       event, got {other:?}\"),";
      Check "assert_eq!(event_cwd, cwd);";
      Check "assert_eq!(marketplace_name, Some(\"repo\".to_string()));";
      Check "other => panic!(\"expected FetchMarketplaceUpgrade event, \
       got {other:?}\"),";
      Check "assert!( no_more_events.is_err(), \"expected no duplicate \
       marketplace upgrade events, got {no_more_events:?}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:446 *)
let marketplace_add_success_refreshes_to_new_marketplace_tab () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let cwd = chat.config.cwd.to_path_buf();";
      Setup "let marketplace_root = \
       plugins_test_absolute_path(\"marketplaces/debug\");";
      Setup "let marketplace_path = \
       plugins_test_absolute_path(\"marketplaces/debug/.agents/plugins/marketplace.json\");";
      Setup "let temp = tempdir().expect(\"tempdir\");";
      Check "assert!( !loading_popup.contains(\"owner/repo\"), \
       \"expected marketplace loading popup to avoid echoing the \
       source, got:\\n{loading_popup}\"";
      Check "assert!( popup.contains(\"Debug Marketplace installed \
       successfully.\") && popup.contains(\"⌃u upgrade\") && \
       popup.contains(\"⌃r remove\") && popup.contains(\"Debug \
       Plugin\"),...";
      Check "panic!(\"expected Debug Marketplace tab after reopening, \
       got:\\n{popup}\");";
      Check "assert!( reopened_popup.contains(\"Installed 0 of 1 Debug \
       Marketplace plugins.\") && \
       !reopened_popup.contains(\"installed successfully\"), \
       \"expected reopening the marketpl..." ]

(* src/chatwidget/tests/popups_and_settings.rs:540 *)
let plugins_popup_removes_user_configured_marketplace_flow () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let cwd = chat.config.cwd.to_path_buf();";
      Check "assert!( repo_tab.contains(\"Repo Marketplace.\") && \
       repo_tab.contains(\"⌃u upgrade\") && \
       repo_tab.contains(\"⌃r remove\") && \
       repo_tab.contains(\"Debug Plugin\"), \"expected re...";
      Check "assert!( confirmation.contains(\"Remove Repo Marketplace \
       marketplace?\") && confirmation.contains(\"Remove \
       marketplace\") && confirmation.contains(\"Back to \
       plugins\"), \"exp...";
      Check "Ok(AppEvent::OpenMarketplaceRemoveLoading { \
       marketplace_display_name, }) => marketplace_display_name, \
       other => panic!(\"expected OpenMarketplaceRemoveLoading \
       event, got...";
      Check "assert_eq!(marketplace_display_name, \"Repo \
       Marketplace\");";
      Check "assert_eq!(event_cwd, cwd);";
      Check "assert_eq!(marketplace_name, \"repo\");";
      Check "assert!( refreshed.contains(\"Browse plugins from \
       available marketplaces.\") && !refreshed.contains(\"Repo \
       Marketplace\") && !refreshed.contains(\"Debug Plugin\") && \
       !refres..." ]

(* src/chatwidget/tests/popups_and_settings.rs:651 *)
let plugin_detail_popup_snapshot_labels_personal_marketplace_as_local () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let marketplace_name = \"personal-marketplace\";";
      Setup "let personal_marketplace_path = AbsolutePathBuf::try_from( \
       dirs::home_dir() .expect(\"home directory\") \
       .join(\".agents/plugins/marketplace.json\"), ) \
       .expect(\"absolute pe...";
      Setup "let summary = plugins_test_summary( \"plugin-figma\", \
       \"figma\", Some(\"Figma\"), Some(\"Design handoff.\"), \
       /*installed*/ false, /*enabled*/ true, \
       PluginInstallPolicy::Availa...";
      Setup "let response = \
       plugins_test_response(vec![PluginMarketplaceEntry { name: \
       marketplace_name.to_string(), path: \
       Some(personal_marketplace_path.clone()), interface: \
       None,...";
      Setup "let cwd = chat.config.cwd.clone();";
      Act "chat.on_plugins_loaded(cwd.to_path_buf(), Ok(response));";
      Act "chat.add_plugins_output();";
      Snapshot "assert_chatwidget_snapshot!( \
       \"plugin_detail_popup_installable\", \
       strip_osc8_for_snapshot(&popup)" ]

(* src/chatwidget/tests/popups_and_settings.rs:703 *)
let plugins_popup_stays_disabled_when_feature_is_disabled () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       false);";
      Act "chat.add_plugins_output();";
      Check "assert!(!chat.has_active_view());";
      Setup "let rendered = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) \
       .collect::<Vec<_>>() .join(\"\\n\");";
      Check "assert!(rendered.contains(\"Plugins are disabled.\"), \
       \"{rendered}\");" ]

(* src/chatwidget/tests/popups_and_settings.rs:717 *)
let plugin_detail_popup_collapses_blank_lines_and_preserves_wrapping () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let summary = plugins_test_summary( \"plugin-paragraphs\", \
       \"paragraphs\", Some(\"Paragraphs\"), Some(\"Description \
       rendering.\"), /*installed*/ true, /*enabled*/ true, \
       Plugin...";
      Check "assert!(description.lines().all(|line| !line.is_empty()), \
       \"{popup}\");";
      Check "assert_eq!( \
       description.lines().collect::<Vec<_>>().join(\" \"), \
       \"Work from your conversation. Find and summarize Jira \
       issues with full context. Supporting both read and...";
      Check "assert_eq!(description.lines().count(), 3, \"{popup}\");";
      Check "assert!(description.contains(\"Find and summarize Jira \
       issues with\\nfull context.\"));";
      Check "assert_eq!( &heights, expected, \"blank lines must not \
       increase popup height\"";
      Check "assert!(lines.iter().all(|line| !line.is_empty()), \
       \"{popup}\");";
      Check "assert_eq!(lines.join(\" \"), single_paragraph, \
       \"{popup}\");" ]

(* src/chatwidget/tests/popups_and_settings.rs:825 *)
let plugin_detail_popup_preserves_plain_text_and_dim_style () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let summary = plugins_test_summary( \"plugin-text\", \
       \"text\", Some(\"Text\"), /*description*/ None, \
       /*installed*/ false, /*enabled*/ true, \
       PluginInstallPolicy::Available,";
      Setup "let cwd = chat.config.cwd.to_path_buf();";
      Check "assert!( popup.contains(\"Literal **bold** *italic* \
       `code`.\"), \"{popup}\"";
      Check "assert!(popup.contains(\"[link](https://example.com).\"), \
       \"{popup}\");";
      Check "assert_eq!( \
       next_row.split_whitespace().collect::<String>(), \
       \"café日本語.\"";
      Check "assert!(link_row.contains(\"[link](https://example.com).\"), \
       \"{popup}\");";
      Check "assert!(cell.modifier.contains(ratatui::style::Modifier::DIM));";
      Check "assert!(!cell.modifier.intersects( \
       ratatui::style::Modifier::BOLD | \
       ratatui::style::Modifier::ITALIC ));" ]

(* src/chatwidget/tests/popups_and_settings.rs:901 *)
let plugin_detail_popup_preserves_description_fallbacks () =
  scenario
    [ Setup "for (detail, long, short, expected) in [ ( Some(\" Detail \
       text. \"), Some(\"Long fallback.\"), Some(\"Short \
       fallback.\"), Some(\"Detail text.\"), ), ( None, \
       Some(\"Long fallbac...";
      Act "(None, None, None, None), ( Some(\" \\r\\n \"), \
       Some(\"Long fallback.\"), Some(\"Short fallback.\"), None, \
       ), (None, Some(\"\"), Some(\"Short fallback.\"), None), ] \
       {";
      Setup "for installed in [false, true] {";
      Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let mut summary = plugins_test_summary( \
       \"plugin-fallback\", \"fallback\", Some(\"Fallback\"), \
       short, installed, /*enabled*/ true, \
       PluginInstallPolicy::Available,";
      Act "summary .interface .as_mut() .expect(\"interface\") \
       .long_description = long.map(str::to_string);";
      Check "assert_eq!( popup.contains(candidate), expected == \
       Some(candidate), \"{popup}\"";
      Check "assert!(popup.contains(\"Back to plugins\"), \"{popup}\");";
      Check "assert_eq!(popup.contains(\"Data shared\"), !installed, \
       \"{popup}\");" ]

(* src/chatwidget/tests/popups_and_settings.rs:969 *)
let plugin_detail_popup_long_description_keeps_actions_in_short_viewport () =
  scenario
    [ Setup "for width in [40, 100] {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let summary = plugins_test_summary( \"plugin-long\", \
       \"long\", Some(\"Long\"), /*description*/ None, \
       /*installed*/ false, /*enabled*/ true, \
       PluginInstallPolicy::Available,";
      Setup "let cwd = chat.config.cwd.to_path_buf();";
      Act "chat.on_plugins_loaded( cwd.clone(), \
       Ok(plugins_test_response(vec![ \
       plugins_test_curated_marketplace(vec![summary.clone()]), \
       ])),";
      Check "assert!(popup.contains(\"Back to plugins\"), \"{popup}\");";
      Check "assert!(popup.contains(\"Install plugin\"), \"{popup}\");";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::OpenPluginInstallLoading { .. }));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::FetchPluginInstall { .. }));" ]

(* src/chatwidget/tests/popups_and_settings.rs:1017 *)
let plugin_detail_popup_snapshot_shows_npm_source () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let mut summary = plugins_test_summary( \"plugin-figma\", \
       \"figma\", Some(\"Figma\"), Some(\"Design handoff.\"), \
       /*installed*/ false, /*enabled*/ true, \
       PluginInstallPolicy::Av...";
      Act "summary.source = PluginSource::Npm {";
      Act "package: \"@acme/figma-plugin\".to_string(), version: \
       Some(\"^1.2.0\".to_string()), registry: \
       Some(\"https://npm.example.com\".to_string()),";
      Setup "let response = \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       summary.clone(), ])]);";
      Setup "let cwd = chat.config.cwd.clone();";
      Act "chat.on_plugins_loaded(cwd.to_path_buf(), Ok(response));";
      Act "chat.add_plugins_output();";
      Snapshot "assert_chatwidget_snapshot!( \
       \"plugin_detail_popup_npm_source\", \
       strip_osc8_for_snapshot(&popup)" ]

(* src/chatwidget/tests/popups_and_settings.rs:1062 *)
let plugin_detail_popup_distinguishes_admin_installed_from_enabled () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let summary = plugins_test_summary( \"plugin-figma\", \
       \"figma\", Some(\"Figma\"), Some(\"Design handoff.\"), \
       /*installed*/ true, /*enabled*/ true, \
       PluginInstallPolicy::Install...";
      Setup "let response = \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       summary.clone(), ])]);";
      Setup "let cwd = chat.config.cwd.clone();";
      Act "chat.on_plugins_loaded(cwd.to_path_buf(), Ok(response));";
      Act "chat.add_plugins_output();";
      Check "assert!( popup.contains(\"Installed by admin\") && \
       !popup.contains(\"Uninstall plugin\") && \
       !popup.contains(\"Data shared with this app is subject to \
       the app's\"), \"expected...";
      Check "assert!( popup.contains(\"Enabled by Admin\") && \
       popup.contains(\"Install plugin\") && \
       !popup.contains(\"Installed by admin\"), \"expected an \
       unmaterialized default plugin to...";
      Snapshot "insta::assert_snapshot!( popup .lines() .find(|line| \
       line.contains(\"Figma ·\")) .expect(\"expected plugin \
       detail header\") .trim(), @\"Figma · Enabled by Admin · \
       ChatGPT M..." ]

(* src/chatwidget/tests/popups_and_settings.rs:1131 *)
let plugins_popup_remote_row_opens_remote_detail () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let popup = render_loaded_plugins_popup( &mut chat, \
       plugins_test_response(vec![PluginMarketplaceEntry { name: \
       \"workspace-directory\".to_string(), path: None, \
       interface:...";
      Check "assert!( remote_row.contains(\"Available\") && \
       remote_row.contains(\"Press Enter to install or view \
       plugin details\"), \"expected remote plugin row to be \
       viewable, got:\\n{r...";
      Check "assert_eq!(plugin_display_name, \"Calendar\");";
      Check "other => panic!(\"expected OpenPluginDetailLoading event, \
       got {other:?}\"),";
      Check "assert_eq!(params.marketplace_path, None);";
      Check "assert_eq!( params.remote_marketplace_name, \
       Some(\"workspace-directory\".to_string())";
      Check "assert_eq!(params.plugin_name, \
       \"plugins~Plugin_calendar\");";
      Check "other => panic!(\"expected FetchPluginDetail event, got \
       {other:?}\")," ]

(* src/chatwidget/tests/popups_and_settings.rs:1187 *)
let plugin_detail_unmaterialized_default_uses_remote_install_path () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let summary = PluginSummary {";
      Check "assert!( popup.contains(\"Install plugin\") && \
       popup.contains(\"Install this plugin now\"), \"expected \
       remote detail to offer install, got:\\n{popup}\"";
      Check "assert_eq!(plugin_display_name, \"Linear\");";
      Check "other => panic!(\"expected OpenPluginInstallLoading event, \
       got {other:?}\"),";
      Check "assert_eq!(marketplace_name, \
       \"workspace-shared-with-me-private\");";
      Check "assert_eq!(plugin_name, \"plugins~Plugin_linear\");";
      Check "assert_eq!(plugin_display_name, \"Linear\");";
      Check "other => panic!(\"expected remote FetchPluginInstall \
       event, got {other:?}\")," ]

(* src/chatwidget/tests/popups_and_settings.rs:1267 *)
let plugin_detail_remote_uninstall_uses_remote_plugin_id () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let summary = plugins_test_remote_summary( \
       \"plugins~Plugin_linear\", \"linear\", Some(\"Linear\"), \
       Some(\"Issue tracking.\"), /*installed*/ true,";
      Setup "let cwd = chat.config.cwd.clone();";
      Act "chat.on_plugins_loaded( cwd.to_path_buf(), \
       Ok(plugins_test_response(vec![ \
       plugins_test_remote_marketplace( \
       \"workspace-shared-with-me-private\", \"Shared with me\", \
       vec![s...";
      Check "assert_eq!(plugin_display_name, \"Linear\");";
      Check "other => panic!(\"expected OpenPluginUninstallLoading \
       event, got {other:?}\"),";
      Check "assert_eq!(plugin_id, \"plugins~Plugin_linear\");";
      Check "assert_eq!(plugin_display_name, \"Linear\");";
      Check "other => panic!(\"expected remote FetchPluginUninstall \
       event, got {other:?}\")," ]

(* src/chatwidget/tests/popups_and_settings.rs:1327 *)
let plugin_detail_remote_without_remote_id_disables_uninstall_action () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let summary = PluginSummary {";
      Act "source: PluginSource::Remote, ..plugins_test_summary( \
       \"linear@workspace-shared-with-me-private\", \"linear\", \
       Some(\"Linear\"), Some(\"Issue tracking.\"), /*installed*/ \
       true,...";
      Setup "let cwd = chat.config.cwd.clone();";
      Act "chat.on_plugins_loaded( cwd.to_path_buf(), \
       Ok(plugins_test_response(vec![ \
       plugins_test_remote_marketplace( \
       \"workspace-shared-with-me-private\", \"Shared with me\", \
       vec![s...";
      Act "chat.add_plugins_output();";
      Act "chat.on_plugin_detail_loaded( cwd.to_path_buf(), \
       Ok(PluginReadResponse { plugin: \
       plugins_test_remote_detail( \
       \"workspace-shared-with-me-private\", summary, \
       Some(\"Install...";
      Check "assert!( popup.contains(\"This remote plugin did not \
       provide an uninstall identity\") && \
       !popup.contains(\"Remove this plugin now\"), \"expected \
       missing remote ID to disabl...";
      Check "assert_eq!( render_bottom_popup(&chat, /*width*/ 120), \
       popup, \"expected navigation to skip the disabled \
       uninstall row\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:1382 *)
let plugin_detail_popup_shows_local_share_context_as_read_only_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let summary = PluginSummary {";
      Act "share_context: Some(PluginShareContext { remote_plugin_id: \
       \"plugins~Plugin_docs\".to_string(), remote_version: \
       Some(\"7\".to_string()), discoverability: \
       Some(PluginShareD...";
      Act "creator_account_user_id: None, creator_name: Some(\"Test \
       User\".to_string()), share_principals: None, \
       can_publish_to_workspace: None, }), \
       ..plugins_test_summary( \"plugin...";
      Act ")";
      Setup "let response = \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       summary.clone(), ])]);";
      Setup "let cwd = chat.config.cwd.clone();";
      Act "chat.on_plugins_loaded(cwd.to_path_buf(), Ok(response));";
      Snapshot "assert_chatwidget_snapshot!( \
       \"plugin_detail_popup_local_share_read_only\", \
       strip_osc8_for_snapshot(&popup)" ]

(* src/chatwidget/tests/popups_and_settings.rs:1425 *)
let plugin_detail_popup_shows_admin_disabled_status_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let summary = PluginSummary {";
      Act "availability: PluginAvailability::DisabledByAdmin, \
       ..plugins_test_summary( \"plugin-admin-blocked\", \
       \"admin-blocked\", Some(\"Admin Blocked\"), Some(\"Blocked \
       by policy.\"),...";
      Setup "let response = \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       summary.clone(), ])]);";
      Setup "let cwd = chat.config.cwd.clone();";
      Act "chat.on_plugins_loaded(cwd.to_path_buf(), Ok(response));";
      Snapshot "insta::assert_snapshot!( status_row, @\" Admin Blocked · \
       Disabled by admin · ChatGPT Marketplace\"";
      Check "assert!( popup.contains(\"This plugin is disabled by your \
       workspace admin\") && !popup.contains(\"Install this \
       plugin now\"), \"expected admin-disabled detail to block \
       inst...";
      Check "assert!( rx.try_recv().is_err(), \"expected no action \
       after rendering disabled install state\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:1477 *)
let plugins_popup_admin_disabled_installed_plugin_has_no_toggle_hint () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let summary = PluginSummary {";
      Act "availability: PluginAvailability::DisabledByAdmin, \
       ..plugins_test_summary( \"plugin-admin-blocked\", \
       \"admin-blocked\", Some(\"Admin Blocked\"), Some(\"Blocked \
       by policy.\"),...";
      Act "render_loaded_plugins_popup( &mut chat, \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![summary])]),";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 120);";
      Snapshot "assert_chatwidget_snapshot!(\"plugins_popup_admin_disabled_installed\", \
       popup);";
      Check "assert!( popup.contains(\"[!] Admin Blocked\") && \
       popup.contains(\"Disabled\") && popup.contains(\"Press \
       Enter to view plugin details\") && \
       !popup.contains(\"Disabled by admi...";
      Check "assert!( rx.try_recv().is_err(), \"tab should not toggle \
       admin-disabled installed plugins\"";
      Check "assert_eq!(after, before);" ]

(* src/chatwidget/tests/popups_and_settings.rs:1521 *)
let plugins_popup_admin_disabled_available_plugin_has_view_only_hint () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let summary = PluginSummary {";
      Act "availability: PluginAvailability::DisabledByAdmin, \
       ..plugins_test_summary( \"plugin-admin-blocked\", \
       \"admin-blocked\", Some(\"Admin Blocked\"), Some(\"Blocked \
       by policy.\"),...";
      Act "render_loaded_plugins_popup( &mut chat, \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![summary])]),";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Setup "let admin_blocked_row = popup .lines() .find(|line| \
       line.contains(\"Admin Blocked\")) .expect(\"expected \
       admin-disabled plugin row\");";
      Check "assert!( admin_blocked_row.contains(\"Press Enter to view \
       plugin details\") && !admin_blocked_row.contains(\"install \
       or view\"), \"expected admin-disabled available plugin..." ]

(* src/chatwidget/tests/popups_and_settings.rs:1555 *)
let plugins_popup_remote_section_fallback_states_when_remote_plugin_disabled_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Act "chat.set_feature_enabled(Feature::RemotePlugin, \
       /*enabled*/ false);";
      Setup "let select_tab_containing = |chat: &mut ChatWidget, \
       visible_text: &str| -> String {";
      Setup "for _ in 0..8 {";
      Setup "let popup = render_bottom_popup(chat, /*width*/ 100);";
      Check "panic!(\"expected plugins tab containing {visible_text:?}, \
       got:\\n{popup}\");";
      Check "assert!( !loaded_popup.contains(\"Shared with me\"), \
       \"expected empty shared section to stay hidden, \
       got:\\n{loaded_popup}\"";
      Snapshot "insta::assert_snapshot!( [ \
       remote_section_state(&curated_loading_popup), \
       remote_section_state(&workspace_loading_popup), \
       remote_section_state(&shared_loading_popup), r...";
      Act "\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:1662 *)
let plugins_popup_remote_detail_tracks_physical_and_policy_install_state () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let remote_plugin_id = \"plugins~Plugin_docs\";";
      Check "assert!( popup.contains(\"Installed 1 of 1 available \
       plugins.\") && all_plugins_row.contains(\"Installed\") && \
       !all_plugins_row.contains(\"Available\"), \"expected \
       installed...";
      Check "assert!( installed_popup.contains(\"Showing 1 installed \
       plugins.\") && installed_popup.contains(\"Docs\"), \
       \"expected installed remote duplicate in the Installed \
       tab, got:\\...";
      Check "assert_eq!(plugin_display_name, \"Docs\");";
      Check "other => panic!(\"expected OpenPluginDetailLoading event, \
       got {other:?}\"),";
      Check "assert_eq!(params.marketplace_path, None);";
      Check "assert_eq!( params.remote_marketplace_name, \
       Some(remote_marketplace_name.to_string())";
      Check "other => panic!(\"expected FetchPluginDetail event, got \
       {other:?}\")," ]

(* src/chatwidget/tests/popups_and_settings.rs:1809 *)
let plugin_detail_error_popup_skips_disabled_row_numbering () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let response = \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       plugins_test_summary( \"plugin-figma\", \"figma\", \
       Some(\"Figma\"), Some(\"Design handoff.\"),...";
      Setup "let cwd = chat.config.cwd.clone();";
      Act "chat.on_plugins_loaded(cwd.to_path_buf(), Ok(response));";
      Act "chat.add_plugins_output();";
      Act "chat.on_plugin_detail_loaded( cwd.to_path_buf(), \
       Err(\"Failed to load plugin details.\".to_string()),";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Snapshot "assert_chatwidget_snapshot!(\"plugin_detail_error_popup\", \
       popup);" ]

(* src/chatwidget/tests/popups_and_settings.rs:1837 *)
let plugins_popup_refresh_preserves_selected_row_position () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let initial = \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       plugins_test_summary( \"plugin-notion\", \"notion\", \
       Some(\"Notion\"), Some(\"Workspace docs.\"...";
      Act "\"plugin-slack\", \"slack\", Some(\"Slack\"), Some(\"Team \
       chat.\"), /*installed*/ false, /*enabled*/ true, \
       PluginInstallPolicy::Available, ), ])]);";
      Act "render_loaded_plugins_popup(&mut chat, initial);";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Check "assert!( before.contains(\"› [-] Slack\"), \"expected \
       Slack to be selected before refresh, got:\\n{before}\"";
      Check "assert!( after.contains(\"› [-] Notion\"), \"expected \
       refresh to preserve the selected row position, \
       got:\\n{after}\"";
      Check "assert!( after.contains(\"Airtable\"), \"expected \
       refreshed popup to include the updated plugin list, \
       got:\\n{after}\"";
      Check "assert!( after.contains(\"Slack\"), \"expected refreshed \
       popup to include the updated plugin list, got:\\n{after}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:1918 *)
let plugins_popup_refreshes_installed_counts_after_install () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let initial = \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       plugins_test_summary( \"plugin-calendar\", \"calendar\", \
       Some(\"Calendar\"), Some(\"Schedule m...";
      Act "\"plugin-drive\", \"drive\", Some(\"Drive\"), \
       Some(\"Document access.\"), /*installed*/ true, \
       /*enabled*/ true, PluginInstallPolicy::Available, ), ])]);";
      Setup "let before = render_loaded_plugins_popup(&mut chat, \
       initial);";
      Check "assert!( before.contains(\"Installed 1 of 2 available \
       plugins.\"), \"expected initial installed count before \
       refresh, got:\\n{before}\"";
      Check "assert!( before.contains(\"Available\"), \"expected \
       pre-install popup copy before refresh, got:\\n{before}\"";
      Setup "let refreshed = \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       plugins_test_summary( \"plugin-calendar\", \"calendar\", \
       Some(\"Calendar\"), Some(\"Schedule...";
      Check "assert!( after.contains(\"Installed 2 of 2 available \
       plugins.\"), \"expected /plugins to refresh installed \
       counts after install, got:\\n{after}\"";
      Check "assert!( after.contains(\"Installed Tab to disable; Enter \
       view details\"), \"expected refreshed selected row copy to \
       reflect the installed plugin state, got:\\n{after}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:1987 *)
let plugins_popup_toggle_keys_preserve_search_and_selection () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let cwd = chat.config.cwd.to_path_buf();";
      Check "assert_eq!(event_cwd, cwd);";
      Check "assert_eq!(plugin_id, \"plugin-drive\");";
      Check "assert!(!enabled);";
      Check "other => panic!(\"expected SetPluginEnabled event, got \
       {other:?}\"),";
      Check "assert_eq!(event_cwd, cwd);";
      Check "assert_eq!(plugin_id, \"plugin-drive\");";
      Check "assert_eq!(render_bottom_popup(&chat, /*width*/ 100), \
       loading);" ]

(* src/chatwidget/tests/popups_and_settings.rs:2082 *)
let plugins_popup_hides_tab_toggle_hint_when_tab_is_configured () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "keymap.list.move_down = \
       vec![crate::key_hint::plain(KeyCode::Tab)];";
      Act "chat.bottom_pane.set_keymap_bindings(&keymap);";
      Setup "let popup = render_loaded_plugins_popup( &mut chat, \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       plugins_test_summary( \"plugin-drive\", \"drive\", So...";
      Act "), ])]),";
      Snapshot "assert_chatwidget_snapshot!(\"plugins_popup_custom_tab_binding_hides_toggle_hint\", \
       popup);";
      Check "assert!( popup.contains(\"Installed Press Enter to view \
       plugin details\") && !popup.contains(\"Tab to disable\") \
       && !popup.contains(\"tab toggle\"), \"expected configured \
       Tab..." ]

(* src/chatwidget/tests/popups_and_settings.rs:2114 *)
let plugins_popup_space_on_uninstalled_row_does_not_start_search () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Act "render_loaded_plugins_popup( &mut chat, \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       plugins_test_summary( \"plugin-calendar\", \"calendar\", \
       Some(\"Ca...";
      Act "), plugins_test_summary( \"plugin-drive\", \"drive\", \
       Some(\"Drive\"), Some(\"Document access.\"), /*installed*/ \
       false, /*enabled*/ true, PluginInstallPolicy::Available, \
       ), ])]),";
      Setup "while rx.try_recv().is_ok() {}";
      Setup "let before = render_bottom_popup(&chat, /*width*/ 100);";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char(' '), \
       KeyModifiers::NONE));";
      Setup "let after = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!( rx.try_recv().is_err(), \"did not expect Space on \
       an uninstalled plugin to emit an event\"";
      Check "assert_eq!(after, before);" ]

(* src/chatwidget/tests/popups_and_settings.rs:2155 *)
let plugins_popup_space_with_active_search_does_not_toggle_installed_plugin () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Act "render_loaded_plugins_popup( &mut chat, \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       plugins_test_summary( \"plugin-calendar\", \"calendar\", \
       Some(\"Ca...";
      Act "), plugins_test_summary( \"plugin-drive\", \"drive\", \
       Some(\"Drive\"), Some(\"Document access.\"), /*installed*/ \
       true, /*enabled*/ true, PluginInstallPolicy::Available, ), \
       ])]),";
      Setup "while rx.try_recv().is_ok() {}";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "type_plugins_search_query(&mut chat, \"dr\");";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char(' '), \
       KeyModifiers::NONE));";
      Check "assert!( rx.try_recv().is_err(), \"did not expect Space \
       with an active plugin search to emit a toggle event\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:2195 *)
let plugins_popup_search_filters_visible_rows_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Act "render_loaded_plugins_popup( &mut chat, \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       plugins_test_summary( \"plugin-calendar\", \"calendar\", \
       Some(\"Ca...";
      Act "), plugins_test_summary( \"plugin-slack\", \"slack\", \
       Some(\"Slack\"), Some(\"Team chat.\"), /*installed*/ \
       false, /*enabled*/ true, PluginInstallPolicy::Available, \
       ), plugins_...";
      Act "/*enabled*/ true, PluginInstallPolicy::Available, ), ])]),";
      Act "type_plugins_search_query(&mut chat, \"sla\");";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Snapshot "assert_chatwidget_snapshot!(\"plugins_popup_search_filtered\", \
       popup);";
      Check "assert!( !popup.contains(\"Calendar\") && \
       !popup.contains(\"Drive\"), \"expected search to leave \
       only matching rows visible, got:\\n{popup}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:2243 *)
let plugins_popup_search_matches_plugin_descriptions () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Act "render_loaded_plugins_popup( &mut chat, \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       plugins_test_summary( \"plugin-calendar\", \"calendar\", \
       Some(\"Ca...";
      Act "), plugins_test_summary( \"plugin-drive\", \"drive\", \
       Some(\"Drive\"), Some(\"Document access.\"), /*installed*/ \
       false, /*enabled*/ true, PluginInstallPolicy::Available, \
       ), ])]),";
      Act "type_plugins_search_query(&mut chat, \"document\");";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!( popup.contains(\"Drive\") && \
       !popup.contains(\"Calendar\"), \"expected plugin search to \
       match descriptions, got:\\n{popup}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:2281 *)
let plugins_popup_installed_tab_filters_rows_and_clears_search () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Act "render_loaded_plugins_popup( &mut chat, \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       plugins_test_summary( \"plugin-calendar\", \"calendar\", \
       Some(\"Ca...";
      Act "), plugins_test_summary( \"plugin-slack\", \"slack\", \
       Some(\"Slack\"), Some(\"Team chat.\"), /*installed*/ \
       false, /*enabled*/ true, PluginInstallPolicy::Available, \
       ), ])]),";
      Act "type_plugins_search_query(&mut chat, \"sla\");";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Right));";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!( popup.contains(\"Installed plugins.\") && \
       popup.contains(\"Showing 1 installed plugins.\"), \
       \"expected Installed tab header, got:\\n{popup}\"";
      Check "assert!( popup.contains(\"Calendar\") && \
       !popup.contains(\"Slack\"), \"expected Installed tab to \
       show only installed plugins, got:\\n{popup}\"";
      Check "assert!( !popup.contains(\"sla\"), \"expected tab switch \
       to clear search query, got:\\n{popup}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:2328 *)
let plugins_popup_openai_curated_tab_omits_marketplace_in_rows () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Act "render_loaded_plugins_popup( &mut chat, \
       plugins_test_response(vec![ \
       plugins_test_curated_marketplace(vec![plugins_test_summary( \
       \"plugin-calendar\", \"calendar\", Some(\"Ca...";
      Act ")]), \
       plugins_test_repo_marketplace(vec![plugins_test_summary( \
       \"plugin-repo\", \"repo\", Some(\"Repo Plugin\"), \
       Some(\"Repo-only plugin.\"), /*installed*/ false, \
       /*enabled*/ t...";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Right));";
      Act "chat.handle_key_event(KeyEvent::from(KeyCode::Right));";
      Setup "let popup = render_bottom_popup(&chat, /*width*/ 100);";
      Check "assert!( popup.contains(\"OpenAI Curated marketplace.\"), \
       \"expected OpenAI Curated tab header, got:\\n{popup}\"";
      Check "assert!( popup.contains(\"Calendar\") && \
       !popup.contains(\"Repo Plugin\"), \"expected OpenAI \
       Curated tab to show only official marketplace plugins, \
       got:\\n{popup}\"";
      Check "assert!( !popup.contains(\"ChatGPT Marketplace ·\"), \
       \"expected marketplace-specific rows to omit marketplace \
       labels, got:\\n{popup}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:2375 *)
let plugins_popup_refresh_preserves_duplicate_marketplace_tab_by_path () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Setup "let response = plugins_test_response(vec![ \
       PluginMarketplaceEntry { name: \"duplicate\".to_string(), \
       path: Some(plugins_test_absolute_path( \
       \"marketplaces/home/marketplac...";
      Act "}), plugins: vec![plugins_test_summary( \"plugin-home\", \
       \"home\", Some(\"Home Plugin\"), Some(\"Home marketplace \
       plugin.\"), /*installed*/ false, /*enabled*/ true, \
       PluginInst...";
      Act "PluginMarketplaceEntry {";
      Act "name: \"duplicate\".to_string(), path: \
       Some(plugins_test_absolute_path( \
       \"marketplaces/repo/marketplace.json\", )), interface: \
       Some(MarketplaceInterface { display_name: So...";
      Act "\"repo\", Some(\"Repo Plugin\"), Some(\"Repo marketplace \
       plugin.\"), /*installed*/ false, /*enabled*/ true, \
       PluginInstallPolicy::Available, )],";
      Act "]);";
      Check "assert!( popup.contains(\"Duplicate Marketplace (2/2).\"), \
       \"expected refresh to preserve the second duplicate \
       marketplace tab, got:\\n{popup}\"";
      Check "assert!( popup.contains(\"Repo Plugin\") && \
       !popup.contains(\"Home Plugin\"), \"expected second \
       duplicate marketplace rows after refresh, got:\\n{popup}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:2446 *)
let plugins_popup_search_no_matches_and_backspace_restores_results () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::Plugins, /*enabled*/ \
       true);";
      Act "render_loaded_plugins_popup( &mut chat, \
       plugins_test_response(vec![plugins_test_curated_marketplace(vec![ \
       plugins_test_summary( \"plugin-calendar\", \"calendar\", \
       Some(\"Ca...";
      Act "), plugins_test_summary( \"plugin-slack\", \"slack\", \
       Some(\"Slack\"), Some(\"Team chat.\"), /*installed*/ \
       false, /*enabled*/ true, PluginInstallPolicy::Available, \
       ), ])]),";
      Act "type_plugins_search_query(&mut chat, \"zzz\");";
      Setup "let no_matches = render_bottom_popup(&chat, /*width*/ \
       100);";
      Check "assert!( no_matches.contains(\"zzz\"), \"expected popup to \
       show the typed search query, got:\\n{no_matches}\"";
      Check "assert!( no_matches.contains(\"no matches\"), \"expected \
       popup to render the no-matches UX, got:\\n{no_matches}\"";
      Check "assert!( restored.contains(\"Calendar\") && \
       restored.contains(\"Slack\"), \"expected clearing the \
       query to restore the plugin rows, got:\\n{restored}\"";
      Check "assert!( !restored.contains(\"no matches\"), \"did not \
       expect the no-matches state after clearing the query, \
       got:\\n{restored}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:2502 *)
let apps_popup_stays_loading_until_final_snapshot_updates () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.config .features .enable(Feature::Apps) \
       .expect(\"test config should allow feature update\");";
      Check "assert!( chat.connectors.prefetch_in_flight, \"expected \
       /apps to trigger a forced connectors refresh\"";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::FetchConnectorsList { force_refetch, .. }) if \
       force_refetch";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::FetchInstalledConnectorMentions { \
       force_refresh, .. }) if force_refresh";
      Check "assert!( before.contains(\"Loading installed and available \
       apps...\"), \"expected /apps to stay in the loading state \
       until the full list arrives, got:\\n{before}\"";
      Check "assert!( after.contains(\"Installed 2 of 2 available \
       apps.\"), \"expected refreshed apps popup snapshot, \
       got:\\n{after}\"";
      Check "assert!( after.contains(\"Linear\"), \"expected refreshed \
       popup to include new connector, got:\\n{after}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:2611 *)
let apps_notification_update_excludes_inaccessible_apps_from_mentions () =
  scenario
    [ Setup "let (mut chat, _rx, mut op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "set_chatgpt_auth(&mut chat);";
      Check "assert!(chat.connectors_for_mentions().is_none());";
      Check "assert!( popup.contains(\"Google Drive\"), \"expected \
       callable installed apps to appear in the mention popup, \
       got:\\n{popup}\"";
      Check "assert!( !popup.contains(\"% Arabica UAE\"), \"directory \
       accessibility must not make an app callable, \
       got:\\n{popup}\"";
      Check "assert_matches!( next_submit_op(&mut op_rx), Op::UserTurn \
       { items, .. } if matches!(items.as_slice(), [ \
       UserInput::Text { .. }, UserInput::Mention { name, path }, \
       ] if...";
      Check "assert_matches!(&chat.connectors.cache, \
       ConnectorsCacheState::Uninitialized);";
      Check "assert!(auth_popup.contains(\"Already installed\") && \
       auth_popup.contains(\"Continue\"));";
      Snapshot "assert_chatwidget_snapshot!(\"apps_mentions_only_callable_installed\", \
       snapshot);" ]

(* src/chatwidget/tests/popups_and_settings.rs:2734 *)
let apps_installed_mentions_revoke_access_and_reject_stale_account_results () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "set_chatgpt_auth(&mut chat);";
      Check "assert!(chat.connectors.installed_app_ids.contains(connector_id));";
      Check "assert_eq!(chat.connectors_for_mentions(), \
       Some([].as_slice()));";
      Check "assert_eq!( chat.connectors_for_mentions(), \
       Some(snapshot.connectors.as_slice())";
      Check "assert_eq!(chat.connectors_for_mentions(), \
       Some([].as_slice()));";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::FetchInstalledConnectorMentions { \
       force_refresh, .. }) if force_refresh == enabled";
      Check "assert_ne!(chat.connector_scope_generation(), generation);";
      Check "assert_ne!( chat.connector_scope_generation(), \
       replacement.connector_scope_generation()" ]

(* src/chatwidget/tests/popups_and_settings.rs:2800 *)
let apps_refresh_failure_keeps_existing_full_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.config .features .enable(Feature::Apps) \
       .expect(\"test config should allow feature update\");";
      Act "chat.bottom_pane.set_connectors_enabled(/*enabled*/ true);";
      Setup "let notion_id = \
       \"unit_test_apps_refresh_failure_connector_1\";";
      Setup "let linear_id = \
       \"unit_test_apps_refresh_failure_connector_2\";";
      Setup "let full_connectors = vec![ AppInfo { id: \
       notion_id.to_string(), name: \"Notion\".to_string(), \
       description: Some(\"Workspace docs\".to_string()), \
       logo_url: None, logo_url_...";
      Act "app_metadata: None, labels: None, install_url: \
       Some(\"https://example.test/notion\".to_string()), \
       is_accessible: true, is_enabled: true, \
       plugin_display_names: Vec::new(),";
      Check "assert_matches!( &chat.connectors.cache, \
       ConnectorsCacheState::Ready(snapshot) if \
       snapshot.connectors == full_connectors";
      Check "assert!( popup.contains(\"Installed 1 of 2 available \
       apps.\"), \"expected previous full snapshot to be \
       preserved, got:\\n{popup}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:2895 *)
let apps_popup_preserves_selected_app_across_refresh () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.config .features .enable(Feature::Apps) \
       .expect(\"test config should allow feature update\");";
      Act "chat.bottom_pane.set_connectors_enabled(/*enabled*/ true);";
      Act "chat.on_connectors_loaded( Ok(ConnectorsSnapshot { \
       connectors: vec![ AppInfo { id: \"notion\".to_string(), \
       name: \"Notion\".to_string(), description: \
       Some(\"Workspace docs\"...";
      Act "distribution_channel: None, branding: None, app_metadata: \
       None, labels: None, install_url: \
       Some(\"https://example.test/notion\".to_string()), \
       is_accessible: true, is_ena...";
      Act "AppInfo {";
      Check "assert!( before.contains(\"› Slack\"), \"expected Slack to \
       be selected before refresh, got:\\n{before}\"";
      Check "assert!( after.contains(\"› Slack\"), \"expected Slack to \
       stay selected after refresh, got:\\n{after}\"";
      Check "assert!( !after.contains(\"› Notion\"), \"did not expect \
       selection to reset to Notion after refresh, \
       got:\\n{after}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:3025 *)
let apps_refresh_failure_with_cached_snapshot_triggers_pending_force_refetch () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.config .features .enable(Feature::Apps) \
       .expect(\"test config should allow feature update\");";
      Act "chat.bottom_pane.set_connectors_enabled(/*enabled*/ true);";
      Act "chat.connectors.prefetch_in_flight = true;";
      Act "chat.connectors.force_refetch_pending = true;";
      Setup "let full_connectors = vec![AppInfo { id: \
       \"unit_test_apps_refresh_failure_pending_connector\".to_string(), \
       name: \"Notion\".to_string(), description: \
       Some(\"Workspace docs\"...";
      Check "assert!(chat.connectors.prefetch_in_flight);";
      Check "assert!(!chat.connectors.force_refetch_pending);";
      Check "assert_matches!( &chat.connectors.cache, \
       ConnectorsCacheState::Ready(snapshot) if \
       snapshot.connectors == full_connectors" ]

(* src/chatwidget/tests/popups_and_settings.rs:3071 *)
let apps_popup_keeps_existing_full_snapshot_while_partial_refresh_loads () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "set_chatgpt_auth(&mut chat);";
      Act "chat.config .features .enable(Feature::Apps) \
       .expect(\"test config should allow feature update\");";
      Act "chat.bottom_pane.set_connectors_enabled(/*enabled*/ true);";
      Setup "let full_connectors = vec![ AppInfo { id: \
       \"unit_test_connector_1\".to_string(), name: \
       \"Notion\".to_string(), description: Some(\"Workspace \
       docs\".to_string()), logo_url: N...";
      Act "branding: None, app_metadata: None, labels: None, \
       install_url: \
       Some(\"https://example.test/notion\".to_string()), \
       is_accessible: true, is_enabled: true, plugin_display_n...";
      Act "AppInfo {";
      Check "assert_matches!( &chat.connectors.cache, \
       ConnectorsCacheState::Ready(snapshot) if \
       snapshot.connectors == full_connectors";
      Check "assert!( popup.contains(\"Installed 1 of 2 available \
       apps.\"), \"expected popup to keep the last full snapshot \
       while partial refresh loads, got:\\n{popup}\"";
      Check "assert!( !popup.contains(\"Hidden OpenAI\"), \"expected \
       popup to ignore partial refresh rows until the full list \
       arrives, got:\\n{popup}\"" ]

(* src/chatwidget/tests/popups_and_settings.rs:3183 *)
let apps_popup_replaces_loading_state_after_initial_refresh_failure () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "set_chatgpt_auth(&mut chat);";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Loading apps...\"));";
      Check "assert_matches!(rx.try_recv(), \
       Ok(AppEvent::FetchConnectorsList { .. }));";
      Check "assert_matches!( rx.try_recv(), \
       Ok(AppEvent::FetchInstalledConnectorMentions { .. })";
      Check "assert!(!popup.contains(\"Loading apps...\"), \
       \"{popup}\");";
      Check "assert!(!popup.contains(\"403 Forbidden\"), \"{popup}\");";
      Check "assert!(popup.contains(\"Failed to load apps.\"), \
       \"{popup}\");";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(\"Loading apps...\"));" ]

let all_scenarios =
  [ experimental_mode_plan_is_ignored_on_startup ();
    plugins_popup_loading_state_snapshot ();
    marketplace_upgrade_loading_popup_snapshot ();
    marketplace_upgrade_failure_includes_backend_messages_snapshot ();
    hooks_popup_shows_list_diagnostics ();
    plugins_popup_snapshot_shows_all_marketplaces_and_sorts_installed_then_name ();
    plugins_popup_keeps_loaded_marketplace_state_with_load_errors ();
    plugins_popup_truncates_long_descriptions_in_list_rows ();
    plugins_popup_add_marketplace_tab_opens_prompt_and_submits_source ();
    plugins_popup_upgrades_user_configured_git_marketplace_from_marketplace_tab ();
    marketplace_add_success_refreshes_to_new_marketplace_tab ();
    plugins_popup_removes_user_configured_marketplace_flow ();
    plugin_detail_popup_snapshot_labels_personal_marketplace_as_local ();
    plugins_popup_stays_disabled_when_feature_is_disabled ();
    plugin_detail_popup_collapses_blank_lines_and_preserves_wrapping ();
    plugin_detail_popup_preserves_plain_text_and_dim_style ();
    plugin_detail_popup_preserves_description_fallbacks ();
    plugin_detail_popup_long_description_keeps_actions_in_short_viewport ();
    plugin_detail_popup_snapshot_shows_npm_source ();
    plugin_detail_popup_distinguishes_admin_installed_from_enabled ();
    plugins_popup_remote_row_opens_remote_detail ();
    plugin_detail_unmaterialized_default_uses_remote_install_path ();
    plugin_detail_remote_uninstall_uses_remote_plugin_id ();
    plugin_detail_remote_without_remote_id_disables_uninstall_action ();
    plugin_detail_popup_shows_local_share_context_as_read_only_snapshot ();
    plugin_detail_popup_shows_admin_disabled_status_snapshot ();
    plugins_popup_admin_disabled_installed_plugin_has_no_toggle_hint ();
    plugins_popup_admin_disabled_available_plugin_has_view_only_hint ();
    plugins_popup_remote_section_fallback_states_when_remote_plugin_disabled_snapshot ();
    plugins_popup_remote_detail_tracks_physical_and_policy_install_state ();
    plugin_detail_error_popup_skips_disabled_row_numbering ();
    plugins_popup_refresh_preserves_selected_row_position ();
    plugins_popup_refreshes_installed_counts_after_install ();
    plugins_popup_toggle_keys_preserve_search_and_selection ();
    plugins_popup_hides_tab_toggle_hint_when_tab_is_configured ();
    plugins_popup_space_on_uninstalled_row_does_not_start_search ();
    plugins_popup_space_with_active_search_does_not_toggle_installed_plugin ();
    plugins_popup_search_filters_visible_rows_snapshot ();
    plugins_popup_search_matches_plugin_descriptions ();
    plugins_popup_installed_tab_filters_rows_and_clears_search ();
    plugins_popup_openai_curated_tab_omits_marketplace_in_rows ();
    plugins_popup_refresh_preserves_duplicate_marketplace_tab_by_path ();
    plugins_popup_search_no_matches_and_backspace_restores_results ();
    apps_popup_stays_loading_until_final_snapshot_updates ();
    apps_notification_update_excludes_inaccessible_apps_from_mentions ();
    apps_installed_mentions_revoke_access_and_reject_stale_account_results ();
    apps_refresh_failure_keeps_existing_full_snapshot ();
    apps_popup_preserves_selected_app_across_refresh ();
    apps_refresh_failure_with_cached_snapshot_triggers_pending_force_refetch ();
    apps_popup_keeps_existing_full_snapshot_while_partial_refresh_loads ();
    apps_popup_replaces_loading_state_after_initial_refresh_failure () ]
