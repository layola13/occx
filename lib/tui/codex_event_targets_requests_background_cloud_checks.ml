(* codex event targets requests background cloud checks: body transcription.
   Upstream: app-server event targets, request resolution, background requests, cloud opening and composer hints tests
   at 52baeae (37 declarations), as ordered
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

(* ---- src/app/app_server_event_targets.rs ---- *)

(* src/app/app_server_event_targets.rs:261 *)
let test_thread_settings () =
  scenario
    [ Act "ThreadSettings { disabled_plugin_ids: Vec::new(), environments \
      : None, cwd: test_path_buf(\"/tmp/thread-settings\")..." ]

(* src/app/app_server_event_targets.rs:291 *)
let warning_notifications_without_threads_are_global () =
  scenario
    [ Setup "let notification = ServerNotification::Warning(WarningNotifica \
      tion { thread_id: None, message: \"warning\".to_stri...";
      Setup "let target = server_notification_thread_target(&notification);";
      Check "assert_eq!(target, ServerNotificationThreadTarget::Global);" ]

(* src/app/app_server_event_targets.rs:303 *)
let warning_notifications_route_to_threads_when_thread_id_is_present () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let notification = ServerNotification::Warning(WarningNotifica \
      tion { thread_id: Some(thread_id.to_string()), mes...";
      Check "assert_eq!(target, ServerNotificationThreadTarget::Thread(thre \
      ad_id));" ]

(* src/app/app_server_event_targets.rs:316 *)
let guardian_warning_notifications_route_to_threads () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let notification = ServerNotification::GuardianWarning(Guardia \
      nWarningNotification { thread_id: thread_id.to_str...";
      Check "assert_eq!(target, ServerNotificationThreadTarget::Thread(thre \
      ad_id));" ]

(* src/app/app_server_event_targets.rs:329 *)
let mcp_startup_notifications_route_to_threads () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let notification = ServerNotification::McpServerStatusUpdated( \
      McpServerStatusUpdatedNotification { environment_i...";
      Check "assert_eq!(target, ServerNotificationThreadTarget::Thread(thre \
      ad_id));" ]

(* src/app/app_server_event_targets.rs:348 *)
let mcp_startup_notifications_without_threads_are_app_scoped () =
  scenario
    [ Setup "let notification = ServerNotification::McpServerStatusUpdated( \
      McpServerStatusUpdatedNotification { environment_i...";
      Setup "let target = server_notification_thread_target(&notification);";
      Check "assert_eq!(target, ServerNotificationThreadTarget::AppScoped);" ]

(* src/app/app_server_event_targets.rs:366 *)
let thread_settings_updated_notifications_route_to_threads () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let notification = ServerNotification::ThreadSettingsUpdated(T \
      hreadSettingsUpdatedNotification { thread_id: thre...";
      Check "assert_eq!(target, ServerNotificationThreadTarget::Thread(thre \
      ad_id));" ]

(* src/app/app_server_event_targets.rs:380 *)
let thread_attachment_updated_notifications_route_to_threads () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let notification = ServerNotification::ThreadAttachmentUpdated \
      (ThreadAttachmentUpdatedNotification { thread_id: ...";
      Check "assert_eq!(target, ServerNotificationThreadTarget::Thread(thre \
      ad_id));" ]

(* ---- src/app/app_server_requests.rs ---- *)

(* src/app/app_server_requests.rs:673 *)
let resolves_exec_approval_through_app_server_request_id () =
  scenario
    [ Setup "let mut pending = PendingAppServerRequests::default();";
      Setup "let request = ServerRequest::CommandExecutionRequestApproval { \
       request_id: AppServerRequestId::Integer(41), para...";
      Check "assert_eq!(pending.note_server_request(&request), None);";
      Check "assert_eq!(resolution.request_id, AppServerRequestId::Integer( \
      41));";
      Check "assert_eq!(resolution.result, json!({ \"decision\": \"accept\" \
       }));" ]

(* src/app/app_server_requests.rs:716 *)
let colliding_approvals_resolve_only_on_their_own_thread () =
  scenario
    [ Setup "let approvals = [ ( \"item/commandExecution/requestApproval\", \
       Op::ExecApproval { id: \"shared-id\".to_string(), tur...";
      Check "for (method, op) in approvals { let mut pending = PendingAppSe \
      rverRequests::default(); let thread_ids = [ codex_..." ]

(* src/app/app_server_requests.rs:794 *)
let rejects_permissions_with_paths_that_cannot_be_localized () =
  scenario
    [ Setup "let mut pending = PendingAppServerRequests::default();";
      Setup "let request_id = AppServerRequestId::Integer(7);";
      Check "assert_eq!( pending.note_server_request(&ServerRequest::Permis \
      sionsRequestApproval { request_id: request_id.clon..." ]

(* src/app/app_server_requests.rs:842 *)
let resolves_permissions_and_user_input_through_app_server_request_id () =
  scenario
    [ Setup "let mut pending = PendingAppServerRequests::default();";
      Setup "let read_path = if cfg!(windows) { r\"C:\\tmp\\read-only\" } e \
      lse { \"/tmp/read-only\" };";
      Check "assert_eq!(pending.note_server_request(&permission( 7)), None) \
      ;";
      Check "assert_eq!(pending.note_server_request(&permission( 9)), None) \
      ;";
      Check "assert!( pending .resolve_notification(\"thread-1\", &AppServe \
      rRequestId::Integer(9)) .is_some() );";
      Check "assert_eq!( pending.note_server_request(&ServerRequest::ToolRe \
      questUserInput { request_id: AppServerRequestId::I...";
      Check "assert_eq!(permissions.request_id, AppServerRequestId::Integer \
      (7));" ]

(* src/app/app_server_requests.rs:988 *)
let correlates_mcp_elicitation_server_request_with_resolution () =
  scenario
    [ Setup "let mut pending = PendingAppServerRequests::default();";
      Check "assert_eq!( pending.note_server_request(&ServerRequest::McpSer \
      verElicitationRequest { request_id: AppServerReque...";
      Setup "let resolution = pending .take_resolution( \"thread-1\", &Op:: \
      ResolveElicitation { server_name: \"example\".to_strin...";
      Check "assert_eq!(resolution.request_id, AppServerRequestId::Integer( \
      12));";
      Check "assert_eq!( resolution.result, json!({ \"action\": \"accept\", \
       \"content\": { \"answer\": \"yes\" }, \"_meta\": { \"source\" \
      : ..." ]

(* src/app/app_server_requests.rs:1040 *)
let does_not_mark_chatgpt_auth_refresh_as_unsupported () =
  scenario
    [ Setup "let mut pending = PendingAppServerRequests::default();";
      Check "assert_eq!( pending.note_server_request(&ServerRequest::Chatgp \
      tAuthTokensRefresh { request_id: AppServerRequestI..." ]

(* src/app/app_server_requests.rs:1056 *)
let resolves_patch_approval_through_app_server_request_id () =
  scenario
    [ Setup "let mut pending = PendingAppServerRequests::default();";
      Check "assert_eq!( pending.note_server_request(&ServerRequest::FileCh \
      angeRequestApproval { request_id: AppServerRequest...";
      Setup "let resolution = pending .take_resolution( \"thread-1\", &Op:: \
      PatchApproval { id: \"patch-1\".to_string(), decision:...";
      Check "assert_eq!(resolution.request_id, AppServerRequestId::Integer( \
      13));";
      Check "assert_eq!(resolution.result, json!({ \"decision\": \"cancel\" \
       }));" ]

(* src/app/app_server_requests.rs:1089 *)
let resolve_notification_returns_resolved_exec_request () =
  scenario
    [ Setup "let mut pending = PendingAppServerRequests::default();";
      Setup "let thread_id = codex_protocol::ThreadId::new().to_string();";
      Check "assert_eq!( pending.note_server_request(&ServerRequest::Comman \
      dExecutionRequestApproval { request_id: AppServerR...";
      Check "assert_eq!( pending.resolve_notification( &thread_id.replace(' \
      -', \"\"), &AppServerRequestId::Integer(41) ), Some(...";
      Check "assert_eq!( pending.resolve_notification(&thread_id, &AppServe \
      rRequestId::Integer(41)), None );" ]

(* src/app/app_server_requests.rs:1137 *)
let resolve_notification_returns_resolved_mcp_request () =
  scenario
    [ Setup "let mut pending = PendingAppServerRequests::default();";
      Check "assert_eq!( pending.note_server_request(&ServerRequest::McpSer \
      verElicitationRequest { request_id: AppServerReque...";
      Check "assert_eq!( pending.resolve_notification(\"thread-1\", &AppSer \
      verRequestId::Integer(12)), Some(ResolvedThreadAppSe..." ]

(* src/app/app_server_requests.rs:1175 *)
let resolve_notification_returns_resolved_user_input_request_id () =
  scenario
    [ Setup "let mut pending = PendingAppServerRequests::default();";
      Act "pending.note_server_request(&ServerRequest::ToolRequestUserInp \
      ut { request_id: AppServerRequestId::Integer(8), p...";
      Check "assert_eq!( pending.resolve_notification(\"thread-1\", &AppSer \
      verRequestId::Integer(8)), Some(ResolvedThreadAppSer..." ]

(* ---- src/app/background_requests.rs ---- *)

(* src/app/background_requests.rs:1539 *)
let fetch_thread_usage_uses_app_server_auth_after_persisted_account_changes () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let server = wiremock::MockServer::start().await;";
      Act "app.config.chatgpt_base_url = server.uri();";
      Act "app.cli_kv_overrides = vec![( \"chatgpt_base_url\".to_string() \
      , toml::Value::String(server.uri()), )];";
      Check "assert_eq!( fetch_thread_usage(app_server.request_handle(), th \
      read_id) .await .expect(\"read thread usage through..." ]

(* src/app/background_requests.rs:1625 *)
let test_absolute_path () =
  scenario
    [ Act "AbsolutePathBuf::try_from(PathBuf::from(path)).expect(\"absolu \
      te test path\")" ]

(* src/app/background_requests.rs:1630 *)
let marketplace_add_source_for_request_resolves_relative_local_paths () =
  scenario
    [ Setup "let cwd = if cfg!(windows) { PathBuf::from(r\"C:\\workspace\\p \
      roject\") } else { PathBuf::from(\"/workspace/project\") };";
      Setup "let resolved = marketplace_add_source_for_request(&cwd, \"./ma \
      rketplace\".to_string());";
      Check "assert!(std::path::Path::new(&resolved).is_absolute());";
      Check "assert_eq!(resolved, cwd.join(\"marketplace\").display().to_st \
      ring());";
      Check "assert_eq!( marketplace_add_source_for_request(&cwd, \"./marke \
      tplace#main\".to_string()), format!(\"{}#main\", cwd.j...";
      Check "assert_eq!( marketplace_add_source_for_request(&cwd, \"owner/r \
      epo\".to_string()), \"owner/repo\" );";
      Check "assert_eq!( marketplace_add_source_for_request(&cwd, \"~/marke \
      tplace\".to_string()), \"~/marketplace\" );" ]

(* src/app/background_requests.rs:1655 *)
let hide_cli_only_plugin_marketplaces_removes_openai_bundled () =
  scenario
    [ Setup "let mut response = PluginListResponse { marketplaces: vec![ Pl \
      uginMarketplaceEntry { name: \"openai-bundled\".to_s...";
      Act "hide_cli_only_plugin_marketplaces(&mut response);";
      Check "assert_eq!( response.marketplaces, vec![PluginMarketplaceEntry \
       { name: \"openai-curated\".to_string(), path: Some(..." ]

(* src/app/background_requests.rs:1689 *)
let plugin_location_request_params_select_exactly_one_location () =
  scenario
    [ Setup "let local_path = test_absolute_path(\"/marketplaces/local\");";
      Check "assert_eq!( PluginLocation::Local { marketplace_path: local_pa \
      th.clone() } .into_request_params(), (Some(local_p...";
      Check "assert_eq!( PluginLocation::Remote { marketplace_name: \"works \
      pace-directory\".to_string() } .into_request_params(..." ]

(* src/app/background_requests.rs:1709 *)
let plugin_remote_section_error_message_adds_concrete_next_steps () =
  scenario
    [ Setup "let cases = [ ( \"Workspace\", \"chatgpt authentication requir \
      ed for remote plugin catalog\", \"Sign in to ChatGPT, t...";
      Check "for (label, err, next_step) in cases { assert_eq!( plugin_remo \
      te_section_error_message(label, err), format!(\"{er..." ]

(* src/app/background_requests.rs:1762 *)
let plugin_sharing_disabled_remote_section_error_targets_shared_with_me () =
  scenario
    [ Check "assert_eq!( plugin_sharing_disabled_remote_section_error(), Pl \
      uginRemoteSectionError { section_id: \"shared-with-..." ]

(* src/app/background_requests.rs:1775 *)
let mcp_inventory_omits_thread_id_for_closed_agent_thread () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(thread_id));";
      Act "app.agents_mut().upsert( thread_id, None, None, false, );";
      Check "assert_eq!( app.mcp_inventory_request_thread_id(Some(thread_id \
      )), Some(thread_id) );";
      Check "assert_eq!(app.mcp_inventory_request_thread_id(Some(thread_id) \
      ), None);" ]

(* src/app/background_requests.rs:1795 *)
let build_feedback_params_includes_thread_id_and_rollout_path () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let rollout_path = PathBuf::from(\"/tmp/rollout.jsonl\");";
      Check "assert_eq!(params.classification, \"safety_check\");";
      Check "assert_eq!(params.reason, Some(\"needs follow-up\".to_string() \
      ));";
      Check "assert_eq!(params.thread_id, Some(thread_id.to_string()));";
      Check "assert_eq!( params .tags .as_ref() .and_then(|tags| tags.get( \
      \"turn_id\")) .map(String::as_str), Some(\"turn-123\") );";
      Check "assert_eq!(params.include_logs, true);" ]

(* src/app/background_requests.rs:1825 *)
let build_feedback_params_omits_rollout_path_without_logs () =
  scenario
    [ Setup "let params = build_feedback_params( None, Some(PathBuf::from( \
      \"/tmp/rollout.jsonl\")), FeedbackCategory::GoodResul...";
      Check "assert_eq!(params.classification, \"good_result\");";
      Check "assert_eq!(params.reason, None);";
      Check "assert_eq!(params.thread_id, None);";
      Check "assert_eq!(params.tags, None);";
      Check "assert_eq!(params.include_logs, false);" ]

(* ---- src/app/cloud_environments_tests.rs ---- *)

(* src/app/cloud_environments_tests.rs:10 *)
let cloud_environment_picker_shows_default_and_saved_choice () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().a \
      wait;";
      Setup "let source = crate::backend_id::BackendId::new().thread(codex_ \
      protocol::ThreadId::new());";
      Act "app.chat_widget .show_selection_view(cloud_environment_picker( \
      Ok(vec![saved.clone()]), source));";
      Snapshot "insta::assert_snapshot!(rows.join(\"\\n\"), @\" Cloud environm \
      ent Default Use the default environment with the curre...";
      Act "for key in \"rust\".chars().map(KeyCode::Char) { app.chat_widg \
      et.handle_key_event(key.into()); } app.chat_widget.h...";
      Check "assert_eq!(selection, Some((source, Some(saved))));" ]

(* src/app/cloud_environments_tests.rs:50 *)
let dismissing_cloud_environment_loading_keeps_the_draft () =
  scenario
    [ Setup "let (mut app, _, _) = make_test_app_with_channels().await;";
      Act "app.chat_widget.apply_external_edit(\"draft\".into());";
      Act "app.chat_widget.show_selection_view(loading_view());";
      Setup "let view = cloud_environment_picker( Ok(Vec::new()), crate::ba \
      ckend_id::BackendId::new().thread(codex_protocol::...";
      Check "assert!( !app.chat_widget .replace_selection_view_if_present(L \
      OADING_VIEW_ID, view) );";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"dra \
      ft\");" ]

(* ---- src/app/cloud_open_tests.rs ---- *)

(* src/app/cloud_open_tests.rs:22 *)
let cached_history_is_scrollable_and_back_discards_preparation () =
  scenario
    [ Setup "let (mut app, _events, mut operations) = make_test_app_with_ch \
      annels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.begin_cloud_open(&mut tui, target.clone(), \"Release notes \
      \".into())?;";
      Act "opening.update_history(cached, &app.config, &app.keymap.pager) \
      ;";
      Check "assert!(frame.contains(\"Saved reply 80\"));";
      Check "assert!(!frame.contains(\"Saved reply 1\\n\"));";
      Snapshot "insta::assert_snapshot!(frame.lines().last().unwrap().trim(),  \
      @\"Esc back · Opening Release notes…\");";
      Check "assert!(opening.reader.navigate_pager(KeyCode::Home.into()));" ]

(* src/app/cloud_open_tests.rs:95 *)
let committing_finishes_adoption_even_when_back_arrives () =
  scenario
    [ Setup "let (mut app, _events, mut operations) = make_test_app_with_ch \
      annels().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.begin_cloud_open(&mut tui, target(), \"Release notes\".int \
      o())?;";
      Act "opening.set_phase(Phase::Committing);";
      Check "assert_eq!( app.wait_for_cloud_open(&mut tui, std::future::rea \
      dy(Ok(42)), events) .await?, 42 );";
      Snapshot "insta::assert_snapshot!(frame.lines().last().unwrap().trim(),  \
      @\"Connecting to Cloud thread…\");";
      Check "assert!(operations.try_recv().is_err());" ]

(* ---- src/app/cloud_task_reads_tests.rs ---- *)

(* src/app/cloud_task_reads_tests.rs:19 *)
let cloud_task_reads_require_both_a_device_selection_and_a_retained_message () =
  scenario
    [ Check "for mode in [ThreadHistoryMode::Paginated, ThreadHistoryMode:: \
      Legacy] { let create_rollout = match mode { Thread..." ]

(* ---- src/app/composer_hints_tests.rs ---- *)

(* src/app/composer_hints_tests.rs:20 *)
let usage_notice_preserves_composer_geometry_on_recovery () =
  scenario
    [ Setup "let mut snapshots = Vec::new();";
      Snapshot "for (width, height, running, queued, used_percent) in [ (80, 1 \
      0, false, false, 92), (80, 12, true, false, 98), (...";
      Act "Ok(())" ]

(* src/app/composer_hints_tests.rs:129 *)
let usage_notice_yields_to_interactions_and_blocking_banners () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.local_settings.tui.show_tooltips = true;";
      Setup "let hint = app.composer_hint( 80);";
      Act "app.chat_widget .on_rate_limit_snapshot(Some(quota( 92)));";
      Check "assert!(notice.is_some());";
      Check "assert_ne!(notice, hint);";
      Check "assert_eq!(app.composer_hint( 80), None);";
      Check "assert_eq!(app.composer_hint( 80), notice);" ]

(* src/app/composer_hints_tests.rs:180 *)
let escape_closes_shortcut_help_before_transcript_backtracking () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut server = Box::pin(crate::start_embedded_app_server_for \
      _picker(&app.config)).await?;";
      Act "tui.set_owned_screen( true)?;";
      Act "app.transcript_cells = vec![Arc::new(crate::history_cell::Plai \
      nHistoryCell::new( (0..60) .map(|row| format!(\"res...";
      Check "assert!(app.should_handle_backtrack_esc(escape));";
      Check "assert!(app.chat_widget.shortcut_overlay_visible());";
      Check "assert!(!app.should_handle_backtrack_esc(escape));";
      Check "assert!(!app.should_reject_side_backtrack_esc(escape));" ]

(* src/app/composer_hints_tests.rs:247 *)
let shortcut_guide_yields_modifier_input_after_paste () =
  scenario
    [ Act "use crate::chatwidget::tests::helpers::normalize_snapshot_path \
      s;";
      Act "use crate::chatwidget::tests::helpers::render_bottom_popup;";
      Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut server = Box::pin(crate::start_embedded_app_server_for \
      _picker(&app.config)).await?;";
      Check "for key in [KeyCode::Char('?'), KeyCode::Tab] { app.handle_tui \
      _event(&mut tui, &mut server, TuiEvent::Key(key.in...";
      Check "assert!(app.chat_widget.shortcut_guide_is_keyboard());";
      Check "assert!(app.shortcut_guide_owns_input(&tui));";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"dra \
      ft\");" ]

let all_scenarios =
  [ test_thread_settings ();
    warning_notifications_without_threads_are_global ();
    warning_notifications_route_to_threads_when_thread_id_is_present ();
    guardian_warning_notifications_route_to_threads ();
    mcp_startup_notifications_route_to_threads ();
    mcp_startup_notifications_without_threads_are_app_scoped ();
    thread_settings_updated_notifications_route_to_threads ();
    thread_attachment_updated_notifications_route_to_threads ();
    resolves_exec_approval_through_app_server_request_id ();
    colliding_approvals_resolve_only_on_their_own_thread ();
    rejects_permissions_with_paths_that_cannot_be_localized ();
    resolves_permissions_and_user_input_through_app_server_request_id ();
    correlates_mcp_elicitation_server_request_with_resolution ();
    does_not_mark_chatgpt_auth_refresh_as_unsupported ();
    resolves_patch_approval_through_app_server_request_id ();
    resolve_notification_returns_resolved_exec_request ();
    resolve_notification_returns_resolved_mcp_request ();
    resolve_notification_returns_resolved_user_input_request_id ();
    fetch_thread_usage_uses_app_server_auth_after_persisted_account_changes ();
    test_absolute_path ();
    marketplace_add_source_for_request_resolves_relative_local_paths ();
    hide_cli_only_plugin_marketplaces_removes_openai_bundled ();
    plugin_location_request_params_select_exactly_one_location ();
    plugin_remote_section_error_message_adds_concrete_next_steps ();
    plugin_sharing_disabled_remote_section_error_targets_shared_with_me ();
    mcp_inventory_omits_thread_id_for_closed_agent_thread ();
    build_feedback_params_includes_thread_id_and_rollout_path ();
    build_feedback_params_omits_rollout_path_without_logs ();
    cloud_environment_picker_shows_default_and_saved_choice ();
    dismissing_cloud_environment_loading_keeps_the_draft ();
    cached_history_is_scrollable_and_back_discards_preparation ();
    committing_finishes_adoption_even_when_back_arrives ();
    cloud_task_reads_require_both_a_device_selection_and_a_retained_message ();
    usage_notice_preserves_composer_geometry_on_recovery ();
    usage_notice_yields_to_interactions_and_blocking_banners ();
    escape_closes_shortcut_help_before_transcript_backtracking ();
    shortcut_guide_yields_modifier_input_after_paste () ]

(* ---- executable semantic pins ---- *)
let event_targets_requests_background_cloud_pin =
  let module T = Codex_app_event_link_provider_surface in
  let module B = Codex_app_background_requests_catalog in
  let parse id = if id = "bad" then None else Some id in
  T.server_notification_thread_target ~kind:"Warning"
    ~thread_id:None ~parse_thread_id:parse = T.Global
  && T.server_notification_thread_target ~kind:"Warning"
       ~thread_id:(Some "t1") ~parse_thread_id:parse
     = T.Thread "t1"
  && T.server_notification_thread_target
       ~kind:"McpServerStatusUpdated" ~thread_id:None
       ~parse_thread_id:parse = T.App_scoped
  && T.server_notification_thread_target
       ~kind:"GuardianWarning" ~thread_id:(Some "bad")
       ~parse_thread_id:parse = T.Invalid_thread_id "bad"
  && B.marketplace_add_source_for_request
       ~cwd:"/workspace/project" "./marketplace"
     = "/workspace/project/marketplace"
  && B.marketplace_add_source_for_request
       ~cwd:"/workspace/project" "./marketplace#main"
     = "/workspace/project/marketplace#main"
  && B.marketplace_add_source_for_request
       ~cwd:"/workspace/project" "owner/repo" = "owner/repo"
  && B.marketplace_add_source_for_request
       ~cwd:"/workspace/project" "~/marketplace"
     = "~/marketplace"
  && B.plugin_error_message ~label:"Workspace"
       ~error:"chatgpt authentication required for remote \
               plugin catalog"
     = "chatgpt authentication required for remote plugin \
        catalog Sign in to ChatGPT, then try loading this \
        section again"
  && B.plugin_error_message ~label:"Workspace"
       ~error:"plugin disabled by admin"
     = "plugin disabled by admin Ask a workspace admin to \
        confirm plugin access"
  && B.plugin_error_message ~label:"Workspace"
       ~error:"something else" = "something else"
  && B.hide_cli_marketplaces
       [ "openai-bundled"; "openai-curated" ]
     = [ "openai-curated" ]
  && B.mcp_inventory_thread_plan ~is_active:true
       ~agent_closed:false
  && not (B.mcp_inventory_thread_plan ~is_active:true
            ~agent_closed:true)
