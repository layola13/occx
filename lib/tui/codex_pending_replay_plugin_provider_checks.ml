(* codex pending replay plugin provider checks: body transcription.
   Upstream: pending interactive replay, platform side-return, plugin mentions and provider editor/list tests
   at 52baeae (42 declarations), as ordered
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

(* ---- src/app/pending_interactive_replay.rs ---- *)

(* src/app/pending_interactive_replay.rs:251 *)
let request_user_input_request () =
  scenario
    [ Act "ServerRequest::ToolRequestUserInput {";
      Act "request_id: AppServerRequestId::Integer(request_id),";
      Act "params: ToolRequestUserInputParams {" ]

(* src/app/pending_interactive_replay.rs:265 *)
let exec_approval_request () =
  scenario
    [ Act "call_id: &str,";
      Act "approval_id: Option<&str>,";
      Act "turn_id: &str," ]

(* src/app/pending_interactive_replay.rs:293 *)
let patch_approval_request () =
  scenario
    [ Act "ServerRequest::FileChangeRequestApproval {";
      Act "request_id: AppServerRequestId::Integer(3),";
      Act "params: FileChangeRequestApprovalParams {" ]

(* src/app/pending_interactive_replay.rs:353 *)
let request_resolved () =
  scenario
    [ Act "ServerNotification::ServerRequestResolved(ServerRequestResolvedNotification \
      {";
      Act "thread_id: \"thread-1\".to_string(),";
      Act "request_id," ]

(* src/app/pending_interactive_replay.rs:361 *)
let thread_event_snapshot_keeps_pending_request_user_input () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Setup "let request = request_user_input_request(/*request_id*/ 1, \
      \"call-1\");";
      Act "store.push_request(request);";
      Check "assert_eq!(snapshot.events.len(), 1);";
      Check "assert!(matches!(";
      Act "snapshot.events.first()," ]

(* src/app/pending_interactive_replay.rs:381 *)
let thread_event_snapshot_drops_resolved_request_user_input_after_user_answer () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Act "store.push_request(request_user_input_request(/*request_id*/ \
      1, \"call-1\"));";
      Act "store.note_outbound_op(&Op::UserInputAnswer {";
      Act "id: AppServerRequestId::Integer(1),";
      Setup "let snapshot = store.snapshot();";
      Check "assert!(" ]

(* src/app/pending_interactive_replay.rs:400 *)
let thread_event_snapshot_drops_resolved_request_user_input_after_server_resolution () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Act "store.push_request(request_user_input_request(/*request_id*/ \
      1, \"call-1\"));";
      Act "store.push_notification(request_resolved(AppServerRequestId::Integer(1)));";
      Setup "let snapshot = store.snapshot();";
      Check "assert!(";
      Act "snapshot.events.iter().all(|event| {" ]

(* src/app/pending_interactive_replay.rs:423 *)
let thread_event_snapshot_drops_resolved_exec_approval_after_outbound_approval_id () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Act "store.push_request(exec_approval_request(";
      Act "\"call-1\",";
      Act "Some(\"approval-1\"),";
      Setup "let snapshot = store.snapshot();";
      Check "assert!(" ]

(* src/app/pending_interactive_replay.rs:445 *)
let thread_event_snapshot_drops_resolved_exec_approval_after_server_resolution () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Act "store.push_request(exec_approval_request(";
      Act "\"call-1\",";
      Act "Some(\"approval-1\"),";
      Setup "let snapshot = store.snapshot();";
      Check "assert!(" ]

(* src/app/pending_interactive_replay.rs:472 *)
let thread_event_snapshot_drops_answered_request_user_input_for_multi_prompt_turn () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Act "store.push_request(request_user_input_request(/*request_id*/ \
      1, \"call-1\"));";
      Act "store.note_outbound_op(&Op::UserInputAnswer {";
      Act "id: AppServerRequestId::Integer(1),";
      Setup "let snapshot = store.snapshot();";
      Check "assert_eq!(snapshot.events.len(), 1);" ]

(* src/app/pending_interactive_replay.rs:499 *)
let answering_the_second_question_preserves_the_first_even_with_the_same_item_id () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Setup "let first = request_user_input_request(/*request_id*/ 1, \
      \"same\");";
      Act "store.push_request(first.clone());";
      Act "store.push_request(request_user_input_request(/*request_id*/ \
      2, \"same\"));";
      Act "store.note_outbound_op(&Op::UserInputAnswer {";
      Check "assert_eq!(snapshot.events.len(), 1);" ]

(* src/app/pending_interactive_replay.rs:519 *)
let thread_event_snapshot_drops_resolved_patch_approval_after_outbound_approval () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Act "store.push_request(patch_approval_request(\"call-1\", \
      \"turn-1\"));";
      Act "store.note_outbound_op(&Op::PatchApproval {";
      Act "id: \"call-1\".to_string(),";
      Setup "let snapshot = store.snapshot();";
      Check "assert!(" ]

(* src/app/pending_interactive_replay.rs:536 *)
let thread_event_snapshot_drops_pending_approvals_when_turn_completes () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Act "store.push_request(exec_approval_request(";
      Act "\"exec-call-1\",";
      Act "Some(\"approval-1\"),";
      Setup "let snapshot = store.snapshot();";
      Check "assert!(snapshot.events.iter().all(|event| {" ]

(* src/app/pending_interactive_replay.rs:561 *)
let thread_event_snapshot_drops_resolved_elicitation_after_outbound_resolution () =
  scenario
    [ Setup "let request_id = \
      AppServerRequestId::String(\"request-1\".to_string());";
      Setup "for response in [";
      Act "Op::ResolveElicitation {";
      Act "server_name: \"server-1\".to_string(),";
      Act "request_id: request_id.clone(),";
      Check "assert_eq!(store.snapshot().events.len(), 1);" ]

(* src/app/pending_interactive_replay.rs:600 *)
let thread_event_store_reports_pending_thread_approvals () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Check "assert_eq!(store.has_pending_thread_approvals(), false);";
      Act "store.push_request(exec_approval_request(";
      Act "\"call-1\", /*approval_id*/ None, \"turn-1\",";
      Check "assert_eq!(store.has_pending_thread_approvals(), true);";
      Act "store.note_outbound_op(&Op::ExecApproval {" ]

(* src/app/pending_interactive_replay.rs:620 *)
let request_user_input_does_not_count_as_pending_thread_approval () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Act "store.push_request(request_user_input_request(/*request_id*/ \
      1, \"call-1\"));";
      Check "assert_eq!(store.has_pending_thread_approvals(), false);" ]

(* src/app/pending_interactive_replay.rs:628 *)
let thread_event_snapshot_drops_pending_requests_when_thread_closes () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Act "store.push_request(exec_approval_request(";
      Act "\"call-1\", /*approval_id*/ None, \"turn-1\",";
      Act "store.push_notification(thread_closed());";
      Check "assert!(store.snapshot().events.iter().all(|event| {" ]

(* ---- src/app/platform_actions.rs ---- *)

(* src/app/platform_actions.rs:279 *)
let side_return_shortcuts_match_ctrl_c_and_ctrl_d () =
  scenario
    [ Check "assert!(side_return_shortcut_matches(KeyEvent::new(";
      Act "KeyCode::Char('c'),";
      Act "KeyModifiers::CONTROL,";
      Check "assert!(side_return_shortcut_matches(KeyEvent::new(";
      Act "KeyCode::Char('C'),";
      Check "assert!(side_return_shortcut_matches(KeyEvent::new(" ]

(* ---- src/app/plugin_mentions.rs ---- *)

(* src/app/plugin_mentions.rs:137 *)
let plugin_mentions_use_installed_summaries_and_gui_eligibility () =
  scenario
    [ Setup "let active = plugin_summary(\"active\");";
      Setup "let active_shared = shared_plugin_summary(\"active-shared\");";
      Act "disabled_by_admin.availability = \
      PluginAvailability::DisabledByAdmin;";
      Act "disabled.enabled = false;";
      Act "uninstalled.installed = false;";
      Check "assert_eq!(" ]

(* src/app/plugin_mentions.rs:178 *)
let cloud_mentions_bind_remote_ids_and_normalize_dotted_names () =
  scenario
    [ Setup "let mut plugin = plugin_summary(\"active\");";
      Act "plugin.name = \"active.plugin\".to_string();";
      Setup "let mode = crate::ThreadParamsMode::Cloud;";
      Check ".expect(\"installed account plugin should be mentionable\");";
      Check "assert_eq!(";
      Act "(mention.config_name, mention.plugin_namespace)," ]

(* src/app/plugin_mentions.rs:195 *)
let shared_plugin_summary () =
  scenario
    [ Act "PluginSummary {";
      Act "share_context: Some(PluginShareContext {";
      Act "remote_plugin_id: format!(\"plugins~{name}\")," ]

(* src/app/plugin_mentions.rs:211 *)
let plugin_summary () =
  scenario
    [ Act "PluginSummary {";
      Act "id: format!(\"{name}@server-marketplace\"),";
      Act "remote_plugin_id: Some(format!(\"plugins~{name}\"))," ]

(* ---- src/app/provider/editor_tests.rs ---- *)

(* src/app/provider/editor_tests.rs:29 *)
let clearing_configured_url_keeps_the_form_open_until_corrected () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.chat_widget.toggle_vim_mode_and_notify();";
      Setup "let mut provider = gateway(GatewayAuth::EnvironmentVariable {";
      Act "env_key: \"TEAM_KEY\".into(),";
      Act "provider.name = \"Team\\ngateway\".into();";
      Check "assert!(form.prefer_esc_to_handle_key_event());" ]

(* src/app/provider/editor_tests.rs:97 *)
let hidden_gateway_settings_stay_out_of_rename_patch () =
  scenario
    [ Setup "let mut provider = gateway(GatewayAuth::ExternallyConfigured {";
      Act "env_key: Some(\"EXTERNAL\".into()),";
      Act "provider.base_url = None;";
      Setup "let mut draft = Draft::new(Some(provider), &[]);";
      Check "assert_eq!(draft.fields(), vec![(Field::Name, Some(\"Team\"))]);";
      Act "draft.changes.insert(Field::Name, \"Renamed\".into());" ]

(* src/app/provider/editor_tests.rs:112 *)
let entering_a_key_for_a_legacy_gateway_prompts_for_its_address () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut provider = gateway(GatewayAuth::None);";
      Act "provider.base_url = None;";
      Act "&app,";
      Act "Draft::new(Some(provider), &[]),";
      Snapshot "insta::assert_snapshot!(render_bottom_popup(chat, \
      /*width*/ 72), @r\"" ]

(* src/app/provider/editor_tests.rs:147 *)
let cloud_provider_edits_preserve_credentials () =
  scenario
    [ Setup "let mut provider = gateway(GatewayAuth::None);";
      Act "provider.id = \"amazon-bedrock-runtime\".into();";
      Act "provider.settings = ProviderSettings::Bedrock {";
      Act "profile: None,";
      Setup "let mut bedrock = Draft::new(Some(provider.clone()), &[]);";
      Check "assert_eq!(bedrock.fields(), vec![(Field::Region, None)]);" ]

(* ---- src/app/provider_tests.rs ---- *)

(* src/app/provider_tests.rs:30 *)
let next_provider_event () =
  scenario
    [ Act "loop {";
      Check "if let AppEvent::Provider(event) = \
      rx.recv().await.expect(\"open event channel\") {";
      Act "return event;" ]

(* src/app/provider_tests.rs:39 *)
let loading_survives_initial_attachment_and_refreshes_under_an_overlay () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Setup "let mut tui = make_test_tui()?;";
      Act "app.chat_widget.open_config_panel();";
      Act "ConfigEditor::ModelProviders,";
      Act "crate::key_hint::plain(KeyCode::Enter),";
      Check "assert!(app.chat_widget.thread_id().is_none());" ]

(* src/app/provider_tests.rs:102 *)
let provider_views_show_reported_endpoints_and_ids_outside_the_catalog () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Setup "let mut tui = make_test_tui()?;";
      Act "id: \"openai\".into(),";
      Act "name: \"OpenAI\".into(),";
      Act "can_edit: false,";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/provider_tests.rs:162 *)
let space_saves_once_retries_and_preserves_the_current_chat () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Setup "let mut tui = make_test_tui()?;";
      Act "std::fs::write(";
      Act "app.config.codex_home.join(\"config.toml\"),";
      Act "r#\"model_providers.gateway = { name = \"Example \
      Gateway\", base_url = \"http://127.0.0.1:9/v1\" }\"#,";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/provider_tests.rs:301 *)
let model_discovery_warnings_are_visible_and_failure_is_once_per_switch () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Act "app.configure_test_thread_quiet(ThreadId::new());";
      Setup "let catalog = app.chat_widget.model_catalog();";
      Act "catalog.select_default_for_test(\"gateway\");";
      Act "catalog.select_default_for_test(\"openai\");";
      Snapshot "insta::assert_snapshot!(warnings.join(\"\\n\"), @r\"" ]

(* src/app/provider_tests.rs:325 *)
let provider_switch_uses_the_gateway_default_for_new_chats () =
  scenario
    [ Act "use crate::app::session_lifecycle::FreshSessionStart;";
      Act "use codex_app_server_protocol::CustomGatewaySettingsParams;";
      Act "use codex_app_server_protocol::ModelProviderConfigWriteParams;";
      Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Setup "let mut tui = make_test_tui()?;";
      Check "assert_eq!(config.model.as_deref(), Some(\"previous-model\"));" ]

(* src/app/provider_tests.rs:550 *)
let provider_switch_uses_only_the_current_file_catalog () =
  scenario
    [ Setup "let (mut app, _events, _ops) = \
      make_test_app_with_channels().await;";
      Setup "let file = \
      app.config.codex_home.as_path().join(\"project.json\");";
      Act "std::fs::write(";
      Act "&file,";
      Act "serde_json::to_vec(&provider_catalog(\"project-model\")?)?,";
      Check "assert_eq!(started.session.model, \"project-model\");" ]

(* src/app/provider_tests.rs:618 *)
let provider_fallback_requires_a_missing_pin_and_a_reliable_default () =
  scenario
    [ Setup "let (app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "stock.is_default = true;";
      Act "no_default.is_default = false;";
      Act "blank.model = \" \".into();";
      Check "assert_eq!(fallback.as_ref(), expected);" ]

(* src/app/provider_tests.rs:653 *)
let provider_switch_preserves_aliases_when_discovery_is_inconclusive () =
  scenario
    [ Setup "let (app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "server.catalogs.bootstrap_provider = Some(\"gateway\".into());";
      Act "std::fs::write(&catalog_path, serde_json::to_vec(&catalog)?)?;";
      Act "std::fs::write(";
      Check "assert_eq!((bundled.model, bundled.provider_warning), \
      (None, None));" ]

(* src/app/provider_tests.rs:763 *)
let only_ambiguous_write_failures_invalidate_the_model_catalog () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_protocol::JSONRPCErrorError;";
      Setup "let rejected = Ok(Err(JSONRPCErrorError {";
      Setup "let overridden = Ok(Ok(serde_json::json!({";
      Check "let command = commands.recv().await.expect(\"config write\");" ]

(* src/app/provider_tests.rs:844 *)
let last_model_request () =
  scenario
    [ Act "std::iter::from_fn(|| events.try_recv().ok())";
      Act "AppEvent::FetchModels { request_id } => Some(request_id),";
      Act "_ => None,";
      Check ".expect(\"model request\")" ]

(* src/app/provider_tests.rs:855 *)
let endpoint_edits_expire_unscoped_models_and_pending_requests () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Setup "let models = app.model_catalog.default_models();";
      Act "app.chat_widget";
      Act "app.chat_widget.refresh_account_scoped_models();";
      Act "app.chat_widget.cancel_provider_model_requests(\"gateway\");";
      Check "assert!(!app.chat_widget.on_models_loaded(stale, Ok(models)));" ]

(* src/app/provider_tests.rs:872 *)
let endpoint_edits_invalidate_models_only_if_they_may_have_committed () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_protocol::CustomGatewaySettingsParams;";
      Setup "let provider = ModelProviderSummary {";
      Setup "let params = ModelProviderConfigWriteParams {";
      Check "assert!(" ]

(* src/app/provider_tests.rs:1001 *)
let unsupported_list_method_explains_server_compatibility () =
  scenario
    [ Setup "for (code, message) in [";
      Act "(-32601, \"Method not found\"),";
      Act "-32600,";
      Act "\"Invalid request: unknown variant `modelProvider/list`\",";
      Setup "let error = TypedRequestError::Server {";
      Check "assert_eq!(" ]

(* src/app/provider_tests.rs:1025 *)
let list_opened_before_first_attachment_shows_the_attached_provider () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Setup "let mut tui = make_test_tui()?;";
      Act "app.chat_widget.show_selection_view(view);";
      Act "handle(&mut app, &mut tui, &server, event);";
      Act "handle(";
      Check "assert!(" ]

(* src/app/provider_tests.rs:1065 *)
let adding_a_custom_provider_saves_to_the_server_and_preserves_the_default () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Setup "let mut tui = make_test_tui()?;";
      Act "std::fs::write(";
      Act "app.config.codex_home.join(\"config.toml\"),";
      Act "r#\"model_providers.seed = { name = \"Existing\", env_key \
      = \"CATALOG_KEY\" }\"#,";
      Snapshot "insta::assert_snapshot!(\"editable_provider_details\", \
      terminal.backend());" ]

let all_scenarios =
  [ request_user_input_request ();
    exec_approval_request ();
    patch_approval_request ();
    request_resolved ();
    thread_event_snapshot_keeps_pending_request_user_input ();
    thread_event_snapshot_drops_resolved_request_user_input_after_user_answer ();
    thread_event_snapshot_drops_resolved_request_user_input_after_server_resolution ();
    thread_event_snapshot_drops_resolved_exec_approval_after_outbound_approval_id ();
    thread_event_snapshot_drops_resolved_exec_approval_after_server_resolution ();
    thread_event_snapshot_drops_answered_request_user_input_for_multi_prompt_turn ();
    answering_the_second_question_preserves_the_first_even_with_the_same_item_id ();
    thread_event_snapshot_drops_resolved_patch_approval_after_outbound_approval ();
    thread_event_snapshot_drops_pending_approvals_when_turn_completes ();
    thread_event_snapshot_drops_resolved_elicitation_after_outbound_resolution ();
    thread_event_store_reports_pending_thread_approvals ();
    request_user_input_does_not_count_as_pending_thread_approval ();
    thread_event_snapshot_drops_pending_requests_when_thread_closes ();
    side_return_shortcuts_match_ctrl_c_and_ctrl_d ();
    plugin_mentions_use_installed_summaries_and_gui_eligibility ();
    cloud_mentions_bind_remote_ids_and_normalize_dotted_names ();
    shared_plugin_summary ();
    plugin_summary ();
    clearing_configured_url_keeps_the_form_open_until_corrected ();
    hidden_gateway_settings_stay_out_of_rename_patch ();
    entering_a_key_for_a_legacy_gateway_prompts_for_its_address ();
    cloud_provider_edits_preserve_credentials ();
    next_provider_event ();
    loading_survives_initial_attachment_and_refreshes_under_an_overlay ();
    provider_views_show_reported_endpoints_and_ids_outside_the_catalog ();
    space_saves_once_retries_and_preserves_the_current_chat ();
    model_discovery_warnings_are_visible_and_failure_is_once_per_switch ();
    provider_switch_uses_the_gateway_default_for_new_chats ();
    provider_switch_uses_only_the_current_file_catalog ();
    provider_fallback_requires_a_missing_pin_and_a_reliable_default ();
    provider_switch_preserves_aliases_when_discovery_is_inconclusive ();
    only_ambiguous_write_failures_invalidate_the_model_catalog ();
    last_model_request ();
    endpoint_edits_expire_unscoped_models_and_pending_requests ();
    endpoint_edits_invalidate_models_only_if_they_may_have_committed ();
    unsupported_list_method_explains_server_compatibility ();
    list_opened_before_first_attachment_shows_the_attached_provider ();
    adding_a_custom_provider_saves_to_the_server_and_preserves_the_default () ]

(* ---- executable semantic pins ---- *)
let pending_replay_plugin_provider_pin =
  let module P = Codex_analytics_agent_panels in
  P.side_return_shortcut_matches ~code:"c" ~ctrl:true
    ~kind:"Press"
  && P.side_return_shortcut_matches ~code:"D" ~ctrl:true
       ~kind:"Press"
  && not
       (P.side_return_shortcut_matches ~code:"c" ~ctrl:true
          ~kind:"Release")
  && not
       (P.side_return_shortcut_matches ~code:"x" ~ctrl:true
          ~kind:"Press")
  && (let module S = Codex_app_state in
      not
        (S.plugin_eligible_for_mentions ~installed:true
           ~enabled:true ~availability:"DisabledByAdmin")
      && S.plugin_mention_description
           ~short_description:(Some "  Tools  ")
           ~marketplace_name:"Market"
         = Some "Tools")
