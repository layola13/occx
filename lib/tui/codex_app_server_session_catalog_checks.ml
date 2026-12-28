(* codex app server session catalog checks: body transcription.
   Upstream: app_server_session cloud_project 1, collaboration_catalog 1, external_agent_config 1, fs 1, fs/cloud_preview 1, fs_preview 3, history 4, models 8, network_policy 2, prompt_history 1, provider_selection 5, reasoning_defaults 2, rollout_history 10, thread_list 1, web_search 7, workspace_roots 4
   at 52baeae (52 declarations), as ordered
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

(* ---- src/app_server_session/cloud_project_tests.rs ---- *)

(* src/app_server_session/cloud_project_tests.rs:6 *)
let cloud_starts_use_each_requests_host_project_without_caching () =
  scenario
    [ Act "use super::AppServerSession;";
      Act "use super::ThreadParamsMode;";
      Act "use crate::legacy_core::config::ConfigBuilder;";
      Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_client::EnvironmentSelection;";
      Act "use codex_app_server_protocol::ClientRequest;";
      Act "use codex_app_server_protocol::JSONRPCErrorError;";
      Setup "let home = tempfile::tempdir().unwrap();";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(home.path().to_path_buf()) .build() .await .unwrap();";
      Setup "let local_settings = \
      crate::test_support::client_settings(&config);";
      Setup "let first = tempfile::tempdir().unwrap();";
      Setup "let second = tempfile::tempdir().unwrap();";
      Setup "let misleading = tempfile::tempdir().unwrap();";
      Check "for (directory, origin) in [ (first.path(), \
      \"git@github.com:org/first.git\"), (second.path(), \
      \"ssh://git@ssh.github.com:443/Org/Second.git\"), ( \
      misleading.path(), \
      \"https://example.com?target=@github.com/org/wrong\", ), ] { for \
      args in [ vec![\"init\", \"--quiet\"...";
      Setup "let nested = first.path().join(\"src\");";
      Act "std::fs::create_dir(&nested).unwrap();";
      Setup "let projectless = tempfile::tempdir().unwrap();";
      Setup "let (client, mut commands, _events) = \
      CloudClient::channel(/*capacity*/ 1);";
      Setup "let mut session = AppServerSession::new( \
      crate::backend_id::BackendId::new(), \
      AppServerClient::Cloud(client), ThreadParamsMode::Cloud, );";
      Setup "let worker = tokio::spawn(async move { for expected in [ \
      Some(\"first\"), Some(\"second\"), Some(\"saved\"), None, None, \
      None, None, ] { let command = commands.recv().await.unwrap(); \
      match (expected, command.operation) { ( Some(expected), \
      CloudOperation::StartThr...";
      Act "use super::CloudThreadStart::Project;";
      Check "for (mode, environment) in [ (ThreadParamsMode::Cloud, \
      Project(Some(nested.as_path()))), (ThreadParamsMode::Cloud, \
      Project(Some(second.path()))), (ThreadParamsMode::Cloud, \
      Saved(\"ws~asenvcfg_saved\".into())), (ThreadParamsMode::Cloud, \
      Project(Some(misleading..." ]

(* ---- src/app_server_session/collaboration_catalog_tests.rs ---- *)

(* src/app_server_session/collaboration_catalog_tests.rs:17 *)
let collaboration_catalog_is_optional_and_refetched_on_bootstrap () =
  scenario
    [ Check "for (initial_reply, launch_provider) in [ Some(json!({\"error\": \
      {\"code\": -32601, \"message\": \"Method not found\"}})), \
      Some(json!({\"error\": {\"code\": -32600, \"message\": \
      \"Experimental API unavailable\"}})), Some(json!({\"error\": \
      {\"code\": -32603, \"message\": \"Discove...";
      Act "Ok(())" ]

(* ---- src/app_server_session/external_agent_config_tests.rs ---- *)

(* src/app_server_session/external_agent_config_tests.rs:17 *)
let external_agent_config_migration_over_shared_transport () =
  scenario
    [ Check "for mode in [ThreadParamsMode::Embedded, ThreadParamsMode::Remote] \
      { let listener = TcpListener::bind(\"127.0.0.1:0\").await?; let \
      endpoint = crate::resolve_remote_addr(&format!(\"ws://{}\", \
      listener.local_addr()?))?; let server = tokio::spawn(async move { \
      let...";
      Act "Ok(())" ]

(* ---- src/app_server_session/fs.rs ---- *)

(* src/app_server_session/fs.rs:516 *)
let preview_tests_mod_decl =
  "mod preview_tests;"

(* ---- src/app_server_session/fs/cloud_preview_tests.rs ---- *)

(* src/app_server_session/fs/cloud_preview_tests.rs:8 *)
let links_use_the_original_computer_and_most_specific_workspace () =
  scenario
    [ Setup "let mut environment = MessageFileEnvironment { environment_id: \
      \"vm_A\".into(), cwd: \
      Some(LegacyAppPathString::from_string(\"/workspace/project\")), \
      workspace_roots: [\"/workspace\", \"/workspace/docs\", \"/other\"] \
      .map(LegacyAppPathString::from_string) .into(), };";
      Setup "let relative = AppServerPath::from_app_server(\"../docs/review \
      guide.md\");";
      Setup "let expected = ResolvedDocument { path: \
      PathUri::parse(\"file:///workspace/docs/review%20guide.md\")?, \
      cloud_root: Some(RegisteredPath::new( \"vm_A\".into(), \
      PathUri::parse(\"file:///workspace/docs\")?, )), };";
      Check "assert_eq!(resolve_cloud_path(&relative, &environment)?, \
      expected);";
      Check "for target in [ \"../../private\", \"/workspace-other/file\", \
      \"/workspace\", \"//host/share\", ] { assert!( \
      resolve_cloud_path(&AppServerPath::from_app_server(target), \
      &environment).is_err(), \"{target}\" ); }";
      Act "// Older messages sometimes only have roots. There is no implicit \
      choice of cwd. environment.cwd = None;";
      Check "assert!(resolve_cloud_path(&relative, &environment).is_err());";
      Setup "let absolute = \
      AppServerPath::from_app_server(\"/workspace/docs/review \
      guide.md\");";
      Check "assert_eq!(resolve_cloud_path(&absolute, &environment)?, \
      expected);";
      Act "environment.workspace_roots = \
      vec![LegacyAppPathString::from_string(\"/\")];";
      Check "assert!(resolve_cloud_path(&absolute, &environment).is_err());";
      Act "Ok(())" ]

(* ---- src/app_server_session/fs_preview_tests.rs ---- *)

(* src/app_server_session/fs_preview_tests.rs:15 *)
let snapshot_stops_at_the_first_byte_over_the_limit () =
  scenario
    [ Setup "let exact = tokio::io::repeat(0).take(MAX_SNAPSHOT_BYTES);";
      Check "assert_eq!( read_snapshot_bytes(exact).await?.len() as u64, \
      MAX_SNAPSHOT_BYTES );";
      Setup "let mut growing = tokio::io::repeat(0).take(MAX_SNAPSHOT_BYTES + \
      2);";
      Setup "let error = read_snapshot_bytes(&mut growing).await.unwrap_err();";
      Check "assert_eq!( error.downcast_ref::<ManualOpen>(), \
      Some(&ManualOpen::TooLarge) );";
      Check "assert_eq!(growing.limit(), 1);";
      Act "Ok(())" ]

(* src/app_server_session/fs_preview_tests.rs:33 *)
let remote_preview_validates_workspace_text_and_file_size () =
  scenario
    [ Setup "let listener = TcpListener::bind(\"127.0.0.1:0\").await?;";
      Setup "let endpoint = crate::resolve_remote_addr(&format!(\"ws://{}\", \
      listener.local_addr()?))?;";
      Setup "let source = ThreadId::new();";
      Setup "let text = \"\\tfirst\\r\\nsecond\\n\".repeat(80_000);";
      Setup "let responses = [ json!({\"result\": {\"dataBase64\": \
      STANDARD.encode(&text)}}), json!({\"error\": { \"code\": -32603, \
      \"message\": \"No such file or directory (os error 2)\", \"data\": \
      {\"detail\": \"private diagnostic marker\"} }}), \
      json!({\"result\": {\"dataBase64\": STANDARD...";
      Setup "let server = tokio::spawn(async move { let (stream, _) = \
      listener.accept().await?; let mut socket = \
      tokio_tungstenite::accept_async(stream).await?; let mut workspace \
      = \"/workspace\"; let mut responses = responses.into_iter(); let \
      metadata = |size: Option<u64...";
      Setup "let session = AppServerSession::new( BackendId::new(), \
      crate::connect_remote_app_server(endpoint).await?, \
      ThreadParamsMode::Remote, );";
      Setup "let path = AppServerPath::from_app_server(\"notes.md\");";
      Setup "let fs = session.file_system();";
      Act "#[cfg(windows)] { // Even a locally readable file must never be \
      treated as this remote workspace's file. let dir = \
      tempfile::tempdir()?; let local = dir.path().join(\"notes.md\"); \
      std::fs::write(&local, \"local only\")?; let uri = \
      PathUri::from_host_native_path...";
      Setup "let resolved_folder = fs.resolve_thread_file(source, \
      &folder).await?;";
      Snapshot "insta::assert_snapshot!(error.to_string(), @\"Folder previews \
      require a local workspace\");";
      Snapshot "insta::assert_snapshot!(error.to_string(), @\"Previews busy. Try \
      again.\");";
      Check "assert_eq!(read_image().await?, b\"image\");";
      Snapshot "insta::assert_snapshot!( \
      read_image().await.unwrap_err().to_string(), @\"This 114.7 MiB \
      file is too large to preview.\" );";
      Check "assert_eq!(read_image().await?, b\"image\");";
      Check "assert_eq!(read_image().await?, b\"image\");";
      Snapshot "insta::assert_snapshot!( \
      read_text().await.unwrap_err().to_string(), @\"This 96.0 MiB file \
      is too large to preview.\" );";
      Check "assert_eq!(read_text().await?, text);";
      Check "assert_eq!(method, \"fs/readFile\");";
      Check "assert_eq!( rpc_error, &JSONRPCErrorError { code: -32603, message: \
      \"No such file or directory (os error 2)\".into(), data: None, } \
      );";
      Check "assert!(!error.to_string().contains(\"private diagnostic \
      marker\"));";
      Check "for expected in [ \"Not a UTF-8 text file\", \"Not a text file\", \
      \"Workspace changed\", ] { let error = \
      read_text().await.unwrap_err(); \
      assert!(format!(\"{error:#}\").contains(expected), \"{error:#}\"); \
      }";
      Check "assert!(watch.is_err());" ]

(* src/app_server_session/fs_preview_tests.rs:272 *)
let windows_preview_pins_outlive_the_ui_timeout () =
  scenario
    [ Setup "let dir = tempfile::tempdir()?;";
      Setup "let path = dir.path().join(\"notes.txt\");";
      Setup "let moved = dir.path().join(\"moved.txt\");";
      Act "std::fs::write(&path, \"original\")?;";
      Setup "let uri = PathUri::from_host_native_path(&path)?;";
      Setup "let file = LocalFile::inspect(&uri).await.expect(\"text file\");";
      Setup "let handles = file.pin_text_preview(&uri).await.expect(\"pinned \
      file\");";
      Setup "let (release, pending) = tokio::sync::oneshot::channel();";
      Setup "let (finished, result) = tokio::sync::oneshot::channel();";
      Setup "let original = path.clone();";
      Setup "let (tab, changes) = tokio::sync::watch::channel(());";
      Setup "let preview = windows_preview::WindowsPreview::new(changes);";
      Setup "let read = preview.read_pinned(handles, async move { \
      pending.await?; let bytes = std::fs::read(original)?; \
      finished.send(bytes.clone()).unwrap(); Ok(bytes) });";
      Check "assert!( tokio::time::timeout(std::time::Duration::from_secs(5), \
      read) .await .is_err() );";
      Check "assert!(!preview.can_start());";
      Check "assert!(std::fs::rename(&path, &moved).is_err());";
      Act "release.send(()).unwrap();";
      Check "assert_eq!(result.await?, b\"original\");";
      Act "std::fs::rename(&path, &moved)?;";
      Check "assert!(preview.can_start());";
      Act "// A close after inspection but before the worker starts must skip \
      dispatch. drop(tab);";
      Setup "let error = preview .read_pinned(Vec::new(), async { \
      panic!(\"closed tab sent a read\") }) .await .unwrap_err();";
      Check "assert!(error.is::<windows_preview::PreviewError>());";
      Act "Ok(())" ]

(* ---- src/app_server_session/history_tests.rs ---- *)

(* src/app_server_session/history_tests.rs:10 *)
let cloud_history_overlaps_initial_pages_only_during_prepared_navigation () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_protocol::ClientRequest;";
      Act "use serde_json::json;";
      Setup "let (client, mut commands, _events) = \
      CloudClient::channel(/*capacity*/ 2);";
      Check "assert!(futures::poll!(&mut startup).is_pending());";
      Check "assert!(matches!(turns.operation, CloudOperation::Request(request) \
      if matches!(*request, ClientRequest::ThreadTurnsList { .. })));";
      Check "assert!(commands.try_recv().is_err());";
      Check "assert!(startup.await.is_err());";
      Check "assert!(commands.try_recv().is_err());";
      Check "assert!(futures::poll!(&mut load).is_pending());";
      Check "assert!(matches!(turns.operation, CloudOperation::Request(request) \
      if matches!(*request, ClientRequest::ThreadTurnsList { .. })));";
      Check "assert!(matches!(items.operation, CloudOperation::Request(request) \
      if matches!(*request, ClientRequest::ThreadItemsList { .. })));";
      Check "assert!(futures::poll!(&mut load).is_pending());";
      Check "assert_eq!(thread.turns[0].items[0].id(), \"reply\");";
      Check "assert!(session.has_older_history(id));";
      Check "assert_eq!(session.older_item_cursor(id), None);";
      Check "assert!(futures::poll!(&mut older).is_pending());";
      Check "assert!(matches!(request.operation, CloudOperation::Request(r) if \
      matches!(&*r, ClientRequest::ThreadTurnsList { params, .. } if \
      params.cursor.as_deref() == Some(\"older\"))));";
      Check "assert!(older.await?.is_empty());";
      Check "assert_eq!(thread.turns[0].items_view, \
      super::TurnItemsView::Summary);";
      Check "assert!(!session.has_older_history(id));";
      Check "for i in 1..=4 { let (cursor, check) = \
      session.begin_viewport_fill(id).unwrap(); assert_eq!(check, None); \
      let page = serde_json::from_value(json!({\"data\": [], \
      \"nextCursor\": i.to_string()}))?; session \
      .apply_older_history_page(id, &cursor, page, &mut thread...." ]

(* src/app_server_session/history_tests.rs:121 *)
let cloud_history_surfaces_item_error_when_scope_closes_between_polls () =
  scenario
    [ Act "use codex_app_server_client::PreparedResumeEnded;";
      Act "use codex_app_server_client::TypedRequestError;";
      Setup "let (reply, pending) = tokio::sync::oneshot::channel();";
      Setup "let items = async { pending.await.unwrap() };";
      Setup "let turns = async { reply .send(Err(color_eyre::eyre::eyre!(\"item \
      failed\"))) .unwrap(); \
      Err(color_eyre::Report::new(TypedRequestError::Transport { method: \
      \"thread/turns/list\".into(), source: \
      std::io::Error::other(PreparedResumeEnded), }) .wrap_err(\"turn \
      pag...";
      Setup "let error = super::join_initial_pages(items, \
      turns).await.unwrap_err();";
      Check "assert_eq!(error.to_string(), \"item failed\");" ]

(* src/app_server_session/history_tests.rs:142 *)
let advancing_cursor_rejects_repeated_cursors () =
  scenario
    [ Setup "let mut seen_cursors = HashSet::new();";
      Check "assert_eq!( advancing_cursor( /*current*/ None, \
      Some(\"first\".to_string()), &mut seen_cursors, ), \
      Some(\"first\".to_string()) );";
      Check "assert_eq!( advancing_cursor(Some(\"first\"), \
      Some(\"second\".to_string()), &mut seen_cursors,), \
      Some(\"second\".to_string()) );";
      Check "assert_eq!( advancing_cursor(Some(\"second\"), \
      Some(\"first\".to_string()), &mut seen_cursors,), None );";
      Check "assert_eq!( advancing_cursor(Some(\"second\"), /*next*/ None, &mut \
      seen_cursors), None );" ]

(* src/app_server_session/history_tests.rs:167 *)
let owned_initial_history_stops_after_viewport_or_scan_budget () =
  scenario
    [ Setup "let home = \
      codex_utils_absolute_path::AbsolutePathBuf::current_dir().unwrap();";
      Setup "let mut local_settings = LocalSettings::from_layers(&home, \
      &Default::default()).unwrap();";
      Act "local_settings.transcript_mode = TranscriptMode::Owned;";
      Act "local_settings.tui.terminal_resize_reflow_max_rows = Some(0);";
      Setup "let budget = HistoryLoadBudget::new( \
      HistoryHydrationScope::Initial, Some(&local_settings), \
      /*terminal_height*/ 10, );";
      Check "assert_eq!( [ budget.next_page_size(/*rendered_rows*/ 0, \
      /*scanned_items*/ 0), budget.next_page_size(/*rendered_rows*/ 29, \
      /*scanned_items*/ 10), budget.next_page_size(/*rendered_rows*/ 30, \
      /*scanned_items*/ 11), budget.next_page_size(/*rendered_rows*/ 0, \
      /...";
      Act "// Recovery remains bounded even when terminal scrollback is \
      unlimited. local_settings.transcript_mode = \
      TranscriptMode::Terminal;";
      Setup "let recovery = HistoryLoadBudget::new( \
      HistoryHydrationScope::CloudRecovery { anchor: None, \
      streamed_turns: &[], known_items: None, require_complete: false, \
      scan_beyond_viewport: false, }, Some(&local_settings), \
      /*terminal_height*/ 10, );";
      Check "assert_eq!((recovery.rows, recovery.items), (budget.rows, \
      budget.items));";
      Setup "let prepared = |scope| HistoryLoadBudget::new(scope, \
      Some(&local_settings), /*terminal_height*/ 10);";
      Setup "let preload = prepared(HistoryHydrationScope::VisibleCloud);";
      Setup "let manual = prepared(HistoryHydrationScope::PreparedCloud);";
      Check "assert_eq!((preload.rows, preload.items), (budget.rows, \
      budget.items));";
      Check "assert_eq!((manual.rows, manual.items), (None, None));";
      Setup "let complete = HistoryLoadBudget::new( \
      HistoryHydrationScope::Complete, /*local_settings*/ None, \
      /*terminal_height*/ 10, );";
      Check "assert_eq!( complete.next_page_size(/*rendered_rows*/ 10_000, \
      /*scanned_items*/ 10_000), Some(100), );";
      Setup "let without_settings = HistoryLoadBudget::new( \
      HistoryHydrationScope::Initial, /*local_settings*/ None, \
      /*terminal_height*/ 10, );";
      Check "assert_eq!( without_settings.items, \
      Some(super::HISTORY_ITEM_PAGE_LIMIT as usize) );" ]

(* ---- src/app_server_session/models_tests.rs ---- *)

(* src/app_server_session/models_tests.rs:15 *)
let model_catalog_prefetch_and_refresh_use_server_discovery () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let config = crate::legacy_core::config::ConfigBuilder::default() \
      .codex_home(home.path().to_path_buf()) .build() .await?;";
      Setup "let model = json!({ \"id\": \"cloud-model\", \"model\": \
      \"cloud-model\", \"displayName\": \"Cloud Model\", \
      \"description\": \"A model supplied by the connected server\", \
      \"hidden\": false, \"supportedReasoningEfforts\": \
      [{\"reasoningEffort\": \"medium\", \"description\": \
      \"Medium\"}],...";
      Setup "let preset = \
      model_preset_from_api_model(serde_json::from_value(model.clone())?);";
      Check "for (mode, error_code) in [ (ThreadParamsMode::Cloud, None), \
      (ThreadParamsMode::Remote, None), (ThreadParamsMode::Embedded, \
      None), (ThreadParamsMode::Cloud, Some(-32601)), \
      (ThreadParamsMode::Cloud, Some(-32600)), \
      (ThreadParamsMode::Remote, Some(-32601)), (T...";
      Act "Ok(())" ]

(* src/app_server_session/models_tests.rs:138 *)
let startup_keeps_discovered_models_on_page_failure_or_repeated_cursor () =
  scenario
    [ Setup "let cwd = \
      codex_utils_absolute_path::AbsolutePathBuf::current_dir().unwrap();";
      Setup "let model = json!({ \"id\": \"first\", \"model\": \"first\", \
      \"displayName\": \"First\", \"description\": \"\", \"hidden\": \
      false, \"supportedReasoningEfforts\": [], \
      \"defaultReasoningEffort\": \"medium\", \"isDefault\": true, \
      \"availableAccessPrograms\": {\"cyber\": [\"standard\"]} });";
      Setup "let first_page = json!({\"data\": [model], \"nextCursor\": \
      \"more\"});";
      Check "for second_page in [ Err(JSONRPCErrorError { code: -32603, \
      message: \"second page unavailable\".into(), data: None, }), \
      Ok(first_page.clone()), ] { let (client, mut commands, _events) = \
      CloudClient::channel(/*capacity*/ 1); let client = \
      AppServerClient::Cloud..." ]

(* src/app_server_session/models_tests.rs:190 *)
let refresh_deadline_preserves_the_best_available_catalog () =
  scenario
    [ Setup "let mut previous = \
      crate::test_support::TEST_MODEL_PRESETS[0].clone();";
      Act "previous.available_access_programs = \
      Some(serde_json::from_value(json!({\"cyber\": \
      [\"standard\"]})).unwrap());";
      Check "for (cached, retained) in [(false, false), (true, false), (true, \
      true)] { let (client, mut commands, _events) = \
      CloudClient::channel(/*capacity*/ 1); let mut session = \
      AppServerSession::new( BackendId::new(), \
      AppServerClient::Cloud(client), ThreadParamsMode..." ]

(* src/app_server_session/models_tests.rs:246 *)
let later_pages_supply_hidden_model_programs_for_the_requested_provider () =
  scenario
    [ Act "use codex_protocol::turn_input::CyberAccessProgram;";
      Check "for (target, next) in [ (\"hidden\", Some(\"page-three\")), \
      (\"hidden\", Some(\"page-two\")), (\"absent\", None), ] { let \
      (client, mut commands, _events) = \
      CloudClient::channel(/*capacity*/ 1); let client = \
      AppServerClient::Cloud(client); let handle = client.request_..." ]

(* src/app_server_session/models_tests.rs:331 *)
let background_discovery_never_falls_back_to_the_default_provider () =
  scenario
    [ Check "for supports_selector in [false, true] { let (client, mut \
      commands, _events) = CloudClient::channel(/*capacity*/ 1); let \
      client = AppServerClient::Cloud(client); let handle = \
      client.request_handle(); let lookup = list_models( &handle, \
      RequestId::Integer(1),..." ]

(* src/app_server_session/models_tests.rs:375 *)
let only_hosts_with_scoped_discovery_can_verify_a_custom_provider () =
  scenario
    [ Check "for version in [None, Some(\"unknown\"), Some(\"0.168.0\")] { \
      assert!(!supports_model_provider_selector(version)); }";
      Check "assert!(supports_model_provider_selector(Some(\"0.169.0\")));" ]

(* src/app_server_session/models_tests.rs:383 *)
let legacy_servers_and_failed_discovery_keep_the_startup_catalog_unscoped () =
  scenario
    [ Setup "let cwd = \
      codex_utils_absolute_path::AbsolutePathBuf::current_dir().unwrap();";
      Check "for (mode, version, error) in [ (ThreadParamsMode::Remote, \
      Some(\"0.168.0\"), None), (ThreadParamsMode::Embedded, \
      Some(\"0.168.0\"), None), (ThreadParamsMode::Remote, None, None), \
      (ThreadParamsMode::Remote, Some(\"0.169.0\"), Some(-32601)), \
      (ThreadParamsMode::Rem..." ]

(* src/app_server_session/models_tests.rs:459 *)
let account_update_invalidates_all_providers_including_request_views () =
  scenario
    [ Act "use codex_app_server_client::AppServerEvent;";
      Act "use codex_app_server_protocol::AccountUpdateReason;";
      Act "use codex_app_server_protocol::AccountUpdatedNotification;";
      Act "use codex_app_server_protocol::AuthMode;";
      Act "use codex_app_server_protocol::ServerNotification;";
      Setup "let (client, _commands, events) = \
      CloudClient::channel(/*capacity*/ 1);";
      Setup "let mut session = AppServerSession::new( BackendId::new(), \
      AppServerClient::Cloud(client), ThreadParamsMode::Remote, );";
      Setup "let models = crate::test_support::TEST_MODEL_PRESETS.clone();";
      Act "session.catalogs = crate::model_catalog::ProviderCatalogs::new( \
      Some(\"openai\".into()), models.clone(), /*definition*/ None, );";
      Setup "let view = session.request_view();";
      Act "session.catalogs.insert( Some(\"gateway\".into()), models.clone(), \
      /*definition*/ None, );";
      Check "assert_eq!(&*view.models_for_provider(\"gateway\"), models);";
      Act "events .send(AppServerEvent::ServerNotification(Box::new( \
      ServerNotification::AccountUpdated(AccountUpdatedNotification { \
      reason: Some(AccountUpdateReason::WorkspaceRoutingReady), \
      auth_mode: Some(AuthMode::Chatgpt), plan_type: None, }), ))) \
      .unwrap();";
      Act "session.next_event().await.expect(\"account event\");";
      Check "assert!(session.models_for_provider(\"openai\").is_empty());";
      Check "assert!(view.models_for_provider(\"gateway\").is_empty());" ]

(* ---- src/app_server_session/network_policy_tests.rs ---- *)

(* src/app_server_session/network_policy_tests.rs:13 *)
let shared_clients_observe_server_rules_and_revocation () =
  scenario
    [ Setup "let (client, mut requests, events) = \
      CloudClient::channel(/*capacity*/ 1);";
      Setup "let mut session = AppServerSession::new( \
      crate::backend_id::BackendId::new(), \
      AppServerClient::Cloud(client), ThreadParamsMode::Remote, );";
      Setup "let local = \
      serde_json::from_value(json!({\"network\":{\"domains\": { \
      \"chatgpt.com\": \"allow\", \"us.chatgpt.com\": \"allow\", \
      \"example.com\": \"deny\" }}})) .unwrap();";
      Setup "let network = NetworkPolicy::new(Some(&local));";
      Setup "let policy = network.policy();";
      Setup "let hosts = [ \"https://chatgpt.com\", \"https://us.chatgpt.com\", \
      \"https://example.com\", ];";
      Setup "let access = || hosts.map(|host| \
      policy.acquire(&host.parse().unwrap()).err());";
      Setup "let denied = Some(NetworkPolicyDenied::Destination);";
      Setup "let unavailable = Some(NetworkPolicyDenied::Unavailable);";
      Act "// Leave the first request unanswered. Only the retry can restore \
      access. let refresh = \
      tokio::spawn(network.refresh(session.request_handle()));";
      Setup "let _unanswered = requests.recv().await.unwrap();";
      Setup "let mut reply = async |requirements| { let command = \
      requests.recv().await.unwrap(); let response = \
      json!({\"requirements\": requirements}); \
      command.response.send(Ok(Ok(response))).unwrap(); };";
      Setup "let rules = json!({\"application\": {\"network\": { \"enabled\": \
      true, \"domains\": {\"chatgpt.com\": \"allow\", \
      \"us.chatgpt.com\": \"deny\", \"example.com\": \"allow\"} }}});";
      Check "assert_eq!(access(), [unavailable; 3]);";
      Act "tokio::time::timeout(Duration::from_secs(10), \
      reply(serde_json::Value::Null)) .await .expect(\"retry after \
      policy timeout\");";
      Act "refresh.await.unwrap();";
      Check "assert_eq!(access(), [None, None, denied]);";
      Act "session.network_policy = Some(network);";
      Check "assert_eq!(access(), [None, denied, denied]);";
      Check "assert_eq!(permit.check(), Ok(()));";
      Check "assert_eq!(access(), [unavailable; 3]);";
      Check "assert_eq!(access(), [None, None, denied]);";
      Check "assert!(session.next_event().await.is_none());";
      Check "assert_eq!(access(), [unavailable; 3]);" ]

(* src/app_server_session/network_policy_tests.rs:86 *)
let missing_application_rules_do_not_grant_access () =
  scenario
    [ Setup "let network = NetworkPolicy::new(/*rules*/ None);";
      Check "assert_eq!(network.destinations(json!({\"requirements\": {}})), \
      None);";
      Check "assert_eq!( network.destinations(json!({\"requirements\": \
      {\"application\": null}})), Some(DestinationPolicy::Unrestricted) \
      );" ]

(* ---- src/app_server_session/prompt_history_tests.rs ---- *)

(* src/app_server_session/prompt_history_tests.rs:11 *)
let lifecycle_metadata_uses_local_prompt_history () =
  scenario
    [ Setup "let local_home = tempfile::tempdir()?;";
      Setup "let local_config = ConfigBuilder::default() \
      .codex_home(local_home.path().to_path_buf()) .build() .await?;";
      Setup "let local_settings = \
      crate::test_support::client_settings(&local_config);";
      Setup "let history_config = \
      HistoryConfig::new(local_settings.codex_home.clone(), \
      &local_settings.history);";
      Act "codex_message_history::append_entry(\"local prompt\", \
      ThreadId::new(), &history_config).await?;";
      Setup "let (log_id, entry_count) = \
      codex_message_history::history_metadata(&history_config).await;";
      Setup "let expected = Some(MessageHistoryMetadata { log_id, entry_count, \
      });";
      Check "assert_eq!(entry_count, 1);";
      Check "for mode in [ThreadParamsMode::Embedded, ThreadParamsMode::Remote] \
      { let server_home = tempfile::tempdir()?; let mut config = \
      ConfigBuilder::default() \
      .codex_home(server_home.path().to_path_buf()) .build() .await?; \
      crate::legacy_core::config::set_project_tr...";
      Act "Ok(())" ]

(* ---- src/app_server_session/provider_selection_tests.rs ---- *)

(* src/app_server_session/provider_selection_tests.rs:9 *)
let starts_and_forks_use_server_provider_unless_explicitly_selected () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Act "write_provider_config(home.path())?;";
      Setup "let server_config = ConfigBuilder::default() \
      .codex_home(home.path().to_path_buf()) .build() .await?;";
      Setup "let client_config = ConfigBuilder::default() \
      .codex_home(home.path().to_path_buf()) \
      .harness_overrides(ConfigOverrides { model_provider: \
      Some(\"client-provider\".into()), ..Default::default() }) .build() \
      .await?;";
      Setup "let local_settings = \
      crate::test_support::client_settings(&client_config);";
      Setup "let parent = crate::tests::write_session_rollout( home.path(), \
      \"2025-01-02T10-00-00\", \"2025-01-02T10:00:00Z\", \"Server \
      history\", \"server-provider\", server_config.cwd.as_path(), )?;";
      Setup "let mut server = \
      crate::start_embedded_app_server_for_picker(&server_config).await?;";
      Check "assert_eq!( crate::lookup_session_target_with_app_server( \
      crate::resume_picker::SessionPickerAction::Resume, &mut server, \
      &client_config, \"Server history\" ) .await? .unwrap() .thread_id, \
      parent );";
      Setup "let resumed = server .resume_thread( &local_settings, \
      client_config.clone(), parent, ResumeModelSettings::Launch { \
      model: None, effort: None, }, ) .await?;";
      Check "assert_eq!(resumed.session.model_provider_id, \
      \"server-provider\");";
      Check "for explicit in [false, true] { server.model_provider_override = \
      explicit.then(|| \"client-provider\".to_string()); let expected = \
      if explicit { \"client-provider\" } else { \"server-provider\" }; \
      let started = server.start_thread(&client_config).await?; let \
      fork...";
      Act "server.model_provider_override = None;";
      Setup "let path = home.path().join(\"config.toml\");";
      Setup "let updated = std::fs::read_to_string(&path)?.replacen( \
      \"model_provider = \\\"server-provider\\\"\", \"model_provider = \
      \\\"client-provider\\\"\", 1, );";
      Act "std::fs::write(path, updated)?;";
      Check "assert_eq!( server.history_model_provider(&client_config).await?, \
      Some(\"client-provider\".into()) );";
      Check "assert_eq!( server .start_thread(&client_config) .await? .session \
      .model_provider_id, \"client-provider\" );";
      Act "// A fork of the active session preserves its provider even if \
      launch defaults differ. server.model_provider_override = \
      Some(\"client-provider\".into());";
      Setup "let forked = server .fork_thread_at( &local_settings, \
      server_config, /*parent_permissions*/ None, parent, \
      /*last_turn_id*/ None, /*before_turn_id*/ None, \
      ForkGoalContinuation::StartIfIdle, /*selected_profile*/ None, ) \
      .await?;";
      Check "assert_eq!(forked.session.model_provider_id, \"server-provider\");";
      Act "server.shutdown().await?;";
      Act "Ok(())" ]

(* src/app_server_session/provider_selection_tests.rs:117 *)
let selected_profile_provider_is_explicit () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let profile_path = \
      AbsolutePathBuf::try_from(home.path().join(\"selected.config.toml\"))?;";
      Act "std::fs::write(&profile_path, \"model_provider = \
      \\\"openai\\\"\\n\")?;";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(home.path().to_path_buf()) \
      .loader_overrides(codex_config::LoaderOverrides { \
      user_config_path: Some(profile_path), user_config_profile: \
      Some(\"selected\".parse()?), \
      ..codex_config::LoaderOverrides::without_man...";
      Check "assert_eq!( provider_selection::explicit_provider(&config), \
      Some(\"openai\".into()) );";
      Setup "let mut server = \
      crate::start_embedded_app_server_for_picker(&config).await?;";
      Check "assert_eq!(server.client_provider_override_for_new_chats(&config), \
      None);";
      Act "server.thread_params_mode = ThreadParamsMode::Remote;";
      Check "assert_eq!( \
      server.client_provider_override_for_new_chats(&config), \
      Some(\"openai\".into()) );";
      Act "server.thread_params_mode = ThreadParamsMode::Cloud;";
      Check "assert_eq!(server.client_provider_override_for_new_chats(&config), \
      None);";
      Act "server.shutdown().await?;";
      Act "Ok(())" ]

(* src/app_server_session/provider_selection_tests.rs:148 *)
let required_provider_overrides_oss_history_selection () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Act "std::fs::write( home.path().join(\"requirements.toml\"), \
      \"model_provider = 'openai'\", )?;";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(home.path().to_path_buf()) .loader_overrides( \
      codex_config::LoaderOverrides::with_managed_config_path_for_tests( \
      home.path().join(\"managed_config.toml\"), ), ) \
      .harness_overrides(ConfigOverrides { model_provi...";
      Setup "let mut server = \
      crate::start_embedded_app_server_for_picker(&config).await?;";
      Act "server.model_provider_override = Some(\"ollama\".into());";
      Check "assert_eq!(config.model_provider_id, \"openai\");";
      Check "assert_eq!( \
      server.client_provider_override_for_new_chats(&config), \
      Some(\"openai\".into()) );";
      Check "assert_eq!( server.history_model_provider(&config).await?, \
      Some(\"openai\".into()) );";
      Act "server.shutdown().await?;";
      Act "Ok(())" ]

(* src/app_server_session/provider_selection_tests.rs:182 *)
let write_provider_config () =
  scenario
    [ Act "std::fs::write( home.join(\"config.toml\"), r#\" model_provider = \
      \"server-provider\" model = \"gpt-5.4\" \
      [model_providers.server-provider] name = \"Server provider\" \
      base_url = \"http://127.0.0.1:9/v1\" wire_api = \"responses\" \
      requires_openai_auth = false [model_provi...";
      Act "Ok(())" ]

(* src/app_server_session/provider_selection_tests.rs:204 *)
let resume_discovers_and_reopens_the_saved_gateway () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Act "write_provider_config(home.path())?;";
      Setup "let original = ConfigBuilder::default() \
      .codex_home(home.path().to_path_buf()) .build() .await?;";
      Setup "let parent = crate::tests::write_session_rollout( home.path(), \
      \"2025-01-02T10-00-00\", \"2025-01-02T10:00:00Z\", \"Old provider \
      history\", \"server-provider\", original.cwd.as_path(), )?;";
      Setup "let path = home.path().join(\"config.toml\");";
      Setup "let updated = std::fs::read_to_string(&path)?.replacen( \
      \"model_provider = \\\"server-provider\\\"\", \"model_provider = \
      \\\"client-provider\\\"\", 1, );";
      Act "std::fs::write(path, updated)?;";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(home.path().to_path_buf()) .build() .await?;";
      Setup "let local_settings = \
      crate::test_support::client_settings(&config);";
      Setup "let mut server = \
      crate::start_embedded_app_server_for_picker(&config).await?;";
      Setup "let named = crate::lookup_session_target_with_app_server( \
      crate::resume_picker::SessionPickerAction::Resume, &mut server, \
      &config, \"Old provider history\", ) .await? \
      .expect(\"old-provider thread by name\");";
      Setup "let latest = crate::lookup_latest_session_target_with_app_server( \
      crate::resume_picker::SessionPickerAction::Resume, &mut server, \
      &config, /*cwd_filter*/ None, /*include_non_interactive*/ false, ) \
      .await? .expect(\"old-provider thread via --last\");";
      Check "assert_eq!((named.thread_id, latest.thread_id), (parent, parent));";
      Check "assert!( crate::lookup_session_target_with_app_server( \
      crate::resume_picker::SessionPickerAction::Fork, &mut server, \
      &config, \"Old provider history\", ) .await? .is_none() );";
      Check "assert!( crate::lookup_latest_session_target_with_app_server( \
      crate::resume_picker::SessionPickerAction::Fork, &mut server, \
      &config, /*cwd_filter*/ None, /*include_non_interactive*/ false, ) \
      .await? .is_none() );";
      Setup "let resumed = server .resume_thread( &local_settings, \
      config.clone(), parent, ResumeModelSettings::RestoreFromThread, ) \
      .await?;";
      Check "assert_eq!(resumed.session.model_provider_id, \
      \"server-provider\");";
      Check "assert_eq!( server .start_thread(&config) .await? .session \
      .model_provider_id, \"client-provider\" );";
      Act "server.shutdown().await?;";
      Act "Ok(())" ]

(* ---- src/app_server_session/reasoning_defaults_tests.rs ---- *)

(* src/app_server_session/reasoning_defaults_tests.rs:17 *)
let reasoning_defaults_reach_responses () =
  scenario
    [ Setup "let concurrent = json!({\"reasoning_summary_delivery\": \
      \"sequential_cutoff\"});";
      Check "for (settings, summary, stream_options, mode) in [ ( \"\", \
      json!(\"auto\"), concurrent.clone(), ThreadParamsMode::Embedded, \
      ), ( \"[features]\\nconcurrent_reasoning_summaries = false\", \
      json!(\"auto\"), json!(null), ThreadParamsMode::Embedded, ), ( \
      \"model_reasoning_...";
      Act "Ok(())" ]

(* src/app_server_session/reasoning_defaults_tests.rs:211 *)
let reasoning_summary_default_preserves_websocket_prewarm () =
  scenario
    [ Setup "let websocket = responses::start_websocket_server(vec![vec![ vec![ \
      responses::ev_response_created(\"warmup\"), \
      responses::ev_completed(\"warmup\"), ], vec![ \
      responses::ev_response_created(\"first\"), \
      responses::ev_completed(\"first\"), ], ]]) .await;";
      Setup "let home = tempfile::tempdir()?;";
      Setup "let base_url = websocket.uri();";
      Act "std::fs::write( home.path().join(\"config.toml\"), format!( r#\" \
      model = \"gpt-5.5\" model_provider = \"reasoning-test\" \
      [model_providers.reasoning-test] name = \"OpenAI\" base_url = \
      \"{base_url}/v1\" wire_api = \"responses\" supports_websockets = \
      true \"# ), )?;";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(home.path().to_path_buf()) .build() .await?;";
      Setup "let template = thread_start_params_from_config( \
      crate::app_server_session::LaunchOverrides::for_session( &config, \
      ThreadParamsMode::Embedded, ), &config, \
      ThreadParamsMode::Embedded, /*remote_cwd_override*/ None, \
      /*session_start_source*/ None, );";
      Check "assert_eq!( template .config .as_ref() .and_then(|config| \
      config.get(\"model_reasoning_summary\")), None, );";
      Setup "let listener = \
      tokio::net::TcpListener::bind(\"127.0.0.1:0\").await?;";
      Setup "let endpoint = crate::resolve_remote_addr(&format!(\"ws://{}\", \
      listener.local_addr()?))?;";
      Setup "let daemon = tokio::spawn(async move { let (stream, _) = \
      listener.accept().await?; let mut socket = \
      tokio_tungstenite::accept_async(stream).await?; while let \
      Some(Ok(Message::Text(text))) = socket.next().await { let \
      JSONRPCMessage::Request(request) = serde_...";
      Setup "let mut daemon_session = AppServerSession::new( \
      crate::backend_id::BackendId::new(), \
      crate::connect_remote_app_server(endpoint).await?, \
      ThreadParamsMode::Embedded, );";
      Check "assert!(daemon_session.start_thread(&config).await.is_err());";
      Setup "let daemon_params = daemon.await??.expect(\"thread/start \
      params\");";
      Check "assert_eq!( \
      daemon_params[\"config\"][\"model_reasoning_summary\"], \
      json!(null) );";
      Act "daemon_session.shutdown().await?;";
      Setup "let mut app_server = \
      crate::start_embedded_app_server_for_picker(&config).await?;";
      Setup "let started = app_server.start_thread(&config).await?;";
      Setup "let warmup = tokio::time::timeout( \
      std::time::Duration::from_secs(/*secs*/ 30), \
      websocket.wait_for_request(/*connection_index*/ 0, \
      /*request_index*/ 0), ) .await?;";
      Check "assert_eq!(warmup.body_json()[\"reasoning\"][\"summary\"], \
      \"auto\");";
      Act "app_server .turn_start( started.session.thread_id, \"user\", \
      \"tui-user-message\".to_string(), vec![UserInput::Text { text: \
      \"hello\".to_string(), text_elements: Vec::new(), }], \
      config.cwd.to_path_buf(), /*approval_policy*/ None, \
      /*approvals_reviewer*/ None, Turn...";
      Setup "let first = tokio::time::timeout( \
      std::time::Duration::from_secs(/*secs*/ 30), \
      websocket.wait_for_request(/*connection_index*/ 0, \
      /*request_index*/ 1), ) .await?;";
      Setup "let first = first.body_json();";
      Check "assert_eq!( ( first[\"reasoning\"][\"summary\"].clone(), \
      first[\"previous_response_id\"].clone() ), (json!(\"auto\"), \
      json!(\"warmup\")), );";
      Act "app_server.shutdown().await?;" ]

(* ---- src/app_server_session/rollout_history_tests.rs ---- *)

(* src/app_server_session/rollout_history_tests.rs:17 *)
let build_config () =
  scenario
    [ Act "ConfigBuilder::default() \
      .codex_home(temp_dir.path().to_path_buf()) .build() .await \
      .expect(\"config should build\")" ]

(* src/app_server_session/rollout_history_tests.rs:26 *)
let remote_resume_restores_saved_server_profile_without_permission_overrides () =
  scenario
    [ Act "// The embedded server and client load full configurations on the \
      same test thread. const TEST_STACK_SIZE_BYTES: usize = 16 * 1024 * \
      1024;";
      Act "std::thread::Builder::new() \
      .name(\"tui-resume-permissions\".into()) \
      .stack_size(TEST_STACK_SIZE_BYTES) .spawn(|| { \
      tokio::runtime::Builder::new_current_thread() .enable_all() \
      .build()? \
      .block_on(crate::boxed_future!(resume_with_saved_server_profile())) \
      })? ...." ]

(* src/app_server_session/rollout_history_tests.rs:28 *)
let test_stack_size_bytes_const =
  "const TEST_STACK_SIZE_BYTES: usize = 16 * 1024 * 1024"

(* src/app_server_session/rollout_history_tests.rs:42 *)
let resume_with_saved_server_profile () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Act "std::fs::write( home.path().join(\"config.toml\"), \
      \"default_permissions = \
      \\\":workspace\\\"\\n[permissions.server-only]\\nextends = \
      \\\":read-only\\\"\\n\", )?;";
      Setup "let config = build_config(&home).await;";
      Setup "let overrides = crate::legacy_core::config::ConfigOverrides { \
      sandbox_mode: \
      Some(codex_protocol::config_types::SandboxMode::ReadOnly), \
      approval_policy: \
      Some(codex_protocol::protocol::AskForApproval::OnRequest), \
      ..Default::default() };";
      Setup "let client_config = ConfigBuilder::default() \
      .loader_overrides(codex_config::LoaderOverrides::without_managed_config_for_tests()) \
      .codex_home(home.path().to_path_buf()) .cli_overrides(vec![( \
      \"default_permissions\".to_string(), \":workspace\".into(), )]) \
      .harne...";
      Setup "let thread_id = ThreadId::from_string( &create_fake_rollout( \
      home.path(), \"2025-01-05T12-00-00\", \"2025-01-05T12:00:00Z\", \
      \"Saved user message\", Some(config.model_provider_id.as_str()), \
      /*git_info*/ None, ) .expect(\"create source rollout\"), )?;";
      Setup "let mut server = \
      crate::start_embedded_app_server_for_picker(&config).await?;";
      Act "server.thread_params_mode = ThreadParamsMode::Remote;";
      Setup "let local_settings = \
      crate::test_support::client_settings(&client_config);";
      Setup "let initial = server .resume_thread( &local_settings, \
      client_config.clone(), thread_id, \
      ResumeModelSettings::RestoreFromThread, ) .await?;";
      Check "assert_eq!( initial .session .active_permission_profile \
      .map(|profile| profile.id), Some(\":workspace\".to_string()) );";
      Act "server \
      .thread_settings_update(codex_app_server_protocol::ThreadSettingsUpdateParams \
      { thread_id: thread_id.to_string(), permissions: \
      Some(\"server-only\".into()), approval_policy: \
      Some(codex_app_server_protocol::AskForApproval::Never), \
      approvals_reviewer: So...";
      Act "tokio::time::timeout(std::time::Duration::from_secs(5), async { \
      loop { if let \
      Some(codex_app_server_client::AppServerEvent::ServerNotification(notification)) \
      = server.next_event().await.map(|event| event.event) && let \
      codex_app_server_protocol::ServerNotifi...";
      Act "server.shutdown().await?;";
      Setup "let mut server = \
      crate::start_embedded_app_server_for_picker(&config).await?;";
      Check "for mode in [ThreadParamsMode::Embedded, ThreadParamsMode::Remote] \
      { server.thread_params_mode = mode; let resumed = server \
      .resume_thread_with_permission_overrides( &local_settings, \
      client_config.clone(), thread_id, \
      ResumeModelSettings::RestoreFromThread,...";
      Setup "let choices = \
      crate::resume_permissions::ForkPermissions::from_overrides(&client_config, \
      &overrides)?;";
      Setup "let explicit_fork = server .fork_thread_with_permission_mode( \
      &local_settings, client_config, thread_id, \
      ForkPermissionMode::Launch(choices), ) .await?;";
      Check "assert_eq!( explicit_fork.session.approval_policy, \
      codex_app_server_protocol::AskForApproval::OnRequest );";
      Check "assert_eq!( explicit_fork.session.permission_profile, \
      codex_protocol::models::PermissionProfile::read_only() );";
      Act "server.shutdown().await?;";
      Setup "let extra = tempfile::tempdir()?;";
      Check "assert_eq!( err.to_string(), format!( \"The app server did not \
      confirm --add-dir {}.\", extra.path().display() ) );";
      Check "assert!( !resumed .session .permission_profile \
      .file_system_sandbox_policy() \
      .can_write_local_path_with_cwd(extra.path(), config.cwd.as_path()) \
      );" ]

(* src/app_server_session/rollout_history_tests.rs:239 *)
let viewing_thread_reads_history_without_resuming_it () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir()?;";
      Setup "let config = build_config(&codex_home).await;";
      Setup "let thread_id = ThreadId::from_string( &create_fake_rollout( \
      codex_home.path(), \"2025-01-05T12-00-00\", \
      \"2025-01-05T12:00:00Z\", \"Saved user message\", \
      Some(config.model_provider_id.as_str()), /*git_info*/ None, ) \
      .expect(\"create source rollout\"), )?;";
      Setup "let mut app_server = \
      crate::start_embedded_app_server_for_picker(&config).await?;";
      Setup "let next_request_id = app_server.next_request_id;";
      Setup "let (viewed, notice) = app_server .read_thread_for_viewing( \
      &config, &crate::test_support::client_settings(&config), \
      thread_id, ) .await?;";
      Check "assert_eq!(notice, None);";
      Check "assert_eq!(viewed.session.thread_id, thread_id);";
      Check "assert!(!viewed.turns.is_empty());";
      Check "assert!(!viewed.blocks_direct_input);";
      Check "assert!(app_server.next_request_id > next_request_id);";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/app_server_session/rollout_history_tests.rs:273 *)
let only_active_writer_failures_offer_read_only_view () =
  scenario
    [ Setup "let conflict = color_eyre::eyre::eyre!(\"thread already has an \
      active writer (code -32600)\");";
      Setup "let unrelated = color_eyre::eyre::eyre!(\"thread not found (code \
      -32600)\");";
      Check "assert!(crate::app_server_session::is_active_writer_error(&conflict));";
      Check "assert!(!crate::app_server_session::is_active_writer_error( \
      &unrelated ));" ]

(* src/app_server_session/rollout_history_tests.rs:283 *)
let legacy_resume_preserves_history_mode_after_picker_server_replacement () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = build_config(&codex_home).await;";
      Setup "let thread_id = ThreadId::from_string( &create_fake_rollout( \
      codex_home.path(), \"2025-01-05T12-00-00\", \
      \"2025-01-05T12:00:00Z\", \"Saved user message\", \
      Some(config.model_provider_id.as_str()), /*git_info*/ None, ) \
      .expect(\"create source rollout\"), )?;";
      Setup "let mut picker_app_server = \
      crate::start_embedded_app_server_for_picker(&config).await?;";
      Setup "let history_mode = picker_app_server .thread_read(thread_id, \
      /*include_turns*/ false) .await? .history_mode;";
      Act "picker_app_server.shutdown().await?;";
      Setup "let mut app_server = \
      crate::start_embedded_app_server_for_picker(&config).await?;";
      Act "app_server.remember_thread_history_mode(thread_id, history_mode);";
      Setup "let next_request_id = app_server.next_request_id;";
      Setup "let resumed = app_server .resume_thread( \
      &crate::test_support::client_settings(&config), config, thread_id, \
      ResumeModelSettings::RestoreFromThread, ) .await?;";
      Check "assert_eq!(app_server.next_request_id, next_request_id + 2);";
      Check "assert!(!resumed.turns.is_empty());";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/app_server_session/rollout_history_tests.rs:323 *)
let cached_legacy_resume_revalidates_history_across_migration_settings () =
  scenario
    [ Check "for (startup_enabled, workspace_enabled) in [(false, false), \
      (false, true), (true, false), (true, true)] { let codex_home = \
      tempfile::tempdir().expect(\"tempdir\"); // Keep the large setup \
      futures off the test thread's stack. let config = \
      Box::pin(build_confi...";
      Act "Ok(())" ]

(* src/app_server_session/rollout_history_tests.rs:387 *)
let rollout_maintenance_contention_disables_cached_legacy_resume_shortcut () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = build_config(&codex_home).await;";
      Setup "let thread_id = ThreadId::from_string( \
      &create_fake_paginated_rollout( codex_home.path(), \
      \"2025-01-05T12-00-00\", \"2025-01-05T12:00:00Z\", \"Saved \
      paginated user message\", Some(config.model_provider_id.as_str()), \
      /*git_info*/ None, ) .expect(\"create paginated...";
      Setup "let mut app_server = \
      crate::start_embedded_app_server_for_picker(&config).await?;";
      Act "app_server.remember_thread_history_mode(thread_id, \
      ThreadHistoryMode::Legacy);";
      Setup "let _maintenance_guard = \
      codex_rollout::try_acquire_rollout_maintenance_lock(codex_home.path())? \
      .expect(\"acquire rollout maintenance lock\");";
      Setup "let next_request_id = app_server.next_request_id;";
      Setup "let resumed = app_server .resume_thread( \
      &crate::test_support::client_settings(&config), config, thread_id, \
      ResumeModelSettings::RestoreFromThread, ) .await?;";
      Check "assert_eq!(app_server.next_request_id, next_request_id + 4);";
      Check "assert_eq!(resumed.session.thread_id, thread_id);";
      Check "assert_eq!( app_server .history_pagination .get(&thread_id) \
      .map(|state| state.history_mode), \
      Some(ThreadHistoryMode::Paginated) );";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/app_server_session/rollout_history_tests.rs:432 *)
let stale_legacy_history_mode_is_revalidated_before_resume () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"tempdir\");";
      Setup "let config = build_config(&codex_home).await;";
      Setup "let local_settings = \
      crate::test_support::client_settings(&config);";
      Setup "let thread_id = ThreadId::from_string( \
      &create_fake_paginated_rollout( codex_home.path(), \
      \"2025-01-05T12-00-00\", \"2025-01-05T12:00:00Z\", \"Saved \
      paginated user message\", Some(config.model_provider_id.as_str()), \
      /*git_info*/ None, ) .expect(\"create paginated...";
      Setup "let mut app_server = \
      crate::start_embedded_app_server_for_picker(&config).await?;";
      Act "app_server.remember_thread_history_mode(thread_id, \
      ThreadHistoryMode::Legacy);";
      Setup "let next_request_id = app_server.next_request_id;";
      Setup "let resumed = app_server .resume_thread( &local_settings, \
      config.clone(), thread_id, ResumeModelSettings::RestoreFromThread, \
      ) .await?;";
      Check "assert_eq!(resumed.session.thread_id, thread_id);";
      Check "assert!(app_server.next_request_id >= next_request_id + 4);";
      Check "assert_eq!( app_server .history_pagination .get(&thread_id) \
      .map(|state| state.history_mode), \
      Some(ThreadHistoryMode::Paginated) );";
      Setup "let missing_thread_id = ThreadId::new();";
      Act "app_server.remember_thread_history_mode(missing_thread_id, \
      ThreadHistoryMode::Legacy);";
      Setup "let next_request_id = app_server.next_request_id;";
      Check "assert!( app_server .resume_thread( &local_settings, config, \
      missing_thread_id, ResumeModelSettings::RestoreFromThread ) .await \
      .is_err() );";
      Check "assert_eq!(app_server.next_request_id, next_request_id + 2);";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* ---- src/app_server_session/thread_list_tests.rs ---- *)

(* src/app_server_session/thread_list_tests.rs:13 *)
let thread_list_preserves_filters_and_retries_only_legacy_cwd_errors () =
  scenario
    [ Setup "let legacy_message = \"invalid type: sequence, expected a \
      string\";";
      Check "for (code, message, retry) in [ (0, \"\", false), (-32600, \
      legacy_message, true), (-32602, legacy_message, true), (-32603, \
      legacy_message, false), (-32602, \"invalid cursor\", false), ] { \
      let listener = TcpListener::bind(\"127.0.0.1:0\").await?; let \
      endpoint = cr...";
      Act "Ok(())" ]

(* ---- src/app_server_session/web_search_tests.rs ---- *)

(* src/app_server_session/web_search_tests.rs:9 *)
let request_overrides () =
  scenario
    [ Act "LaunchOverrides::capture( &config.config_layer_stack, \
      config.features.get(), mode, config.bypass_hook_trust, ) \
      .into_request()" ]

(* src/app_server_session/web_search_tests.rs:23 *)
let search_overrides_respect_launch_origins () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Check "for (settings, flags, expected) in [ (\"\", \"prefer_search_mcp = \
      true\", None), (\"\", \"prefer_search_mcp = false\", None), ( \
      \"web_search = 'disabled'\", \"web_search_request = \
      true\\nweb_search_cached = true\\nweb_search = true\", None, ), \
      (\"[features]\\nweb_search_re...";
      Act "Ok(())" ]

(* src/app_server_session/web_search_tests.rs:67 *)
let web_search_overrides_preserve_explicit_legacy_choices () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Check "for (settings, expected) in [ (\"[features]\\nweb_search_request = \
      true\", \"live\"), ( \"[features]\\nweb_search_cached = \
      true\\nweb_search_request = true\", \"cached\", ), \
      (\"[features]\\nweb_search = true\", \"live\"), ( \
      \"[features]\\nweb_search = true\\nweb_search_reques...";
      Act "Ok(())" ]

(* src/app_server_session/web_search_tests.rs:108 *)
let embedded_legacy_search_honors_shared_feature_requirements () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let requirements_path = home.path().join(\"requirements.toml\");";
      Check "for (requirements, flags, embedded_mode, remote_mode) in [ ( \
      \"web_search_request = false\", \"web_search_request = true\", \
      None, \"live\", ), ( \"web_search_cached = true\", \
      \"web_search_request = true\", None, \"live\", ), ( \
      \"web_search_request = true\", \"web_search_r...";
      Act "Ok(())" ]

(* src/app_server_session/web_search_tests.rs:168 *)
let legacy_search_disables_keep_indexed_default_implicit () =
  scenario
    [ Setup "let client_home = tempfile::tempdir()?;";
      Setup "let server_home = tempfile::tempdir()?;";
      Setup "let profile = \
      AbsolutePathBuf::from_absolute_path(client_home.path().join(\"work.config.toml\"))?;";
      Check "for (selected_profile, enabled) in [(false, false), (false, true), \
      (true, false), (true, true)] { for flags in [ \"\", \"web_search = \
      false\", \"web_search_cached = false\", \"web_search_request = \
      false\", ] { let settings = \
      format!(\"[features]\\nweb_search_indexed_...";
      Act "Ok(())" ]

(* src/app_server_session/web_search_tests.rs:225 *)
let local_indexed_default_preserves_remote_legacy_search_disable () =
  scenario
    [ Setup "let client_home = tempfile::tempdir()?;";
      Setup "let server_home = tempfile::tempdir()?;";
      Act "std::fs::write( client_home.path().join(\"config.toml\"), \
      \"[features]\\nweb_search_indexed_default = true\", )?;";
      Act "std::fs::write( server_home.path().join(\"config.toml\"), \
      \"web_search = 'live'\", )?;";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(client_home.path().to_path_buf()) \
      .cli_overrides(vec![( \"features.web_search_request\".to_string(), \
      toml::Value::Boolean(false), )]) \
      .loader_overrides(codex_config::LoaderOverrides::without_managed_config_for...";
      Setup "let overrides = request_overrides(&config, \
      ThreadParamsMode::Remote).unwrap_or_default();";
      Check "assert_eq!( overrides, \
      std::collections::HashMap::from([(\"web_search\".to_string(), \
      serde_json::json!(\"cached\"))]), );";
      Setup "let forwarded = ConfigBuilder::default() \
      .codex_home(server_home.path().to_path_buf()) .cli_overrides( \
      overrides .into_iter() .map(|(key, value)| Ok((key, \
      toml::Value::try_from(value)?))) .collect::<Result<_>>()?, ) \
      .loader_overrides(codex_config::LoaderOve...";
      Check "assert_eq!(forwarded.web_search_mode.value(), \
      WebSearchMode::Cached);";
      Check "assert!(forwarded.web_search_mode_was_explicit);";
      Act "Ok(())" ]

(* src/app_server_session/web_search_tests.rs:267 *)
let legacy_search_disables_preserve_server_policy_with_indexed_default () =
  scenario
    [ Setup "let client_home = tempfile::tempdir()?;";
      Setup "let server_home = tempfile::tempdir()?;";
      Setup "let requirements_path = \
      server_home.path().join(\"requirements.toml\");";
      Check "for enabled in [false, true] { let config = \
      ConfigBuilder::default() \
      .codex_home(client_home.path().to_path_buf()) .cli_overrides( \
      toml::from_str::<toml::Table>(&format!( \
      \"[features]\\nweb_search_indexed_default = \
      {enabled}\\nweb_search_request = false\" ))? ....";
      Act "Ok(())" ]

(* ---- src/app_server_session/workspace_roots_tests.rs ---- *)

(* src/app_server_session/workspace_roots_tests.rs:12 *)
let thread_start_preserves_foreign_workspace_and_writable_roots () =
  scenario
    [ Act "use codex_protocol::permissions::FileSystemAccessMode;";
      Act "use codex_protocol::permissions::FileSystemSandboxEntry;";
      Setup "let temp = tempfile::tempdir()?;";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(temp.path().to_path_buf()) .build() .await?;";
      Setup "let (cwd, workspace, writable) = if cfg!(windows) { (\"/repo\", \
      \"/workspaces/shared\", \"/output\") } else { (r\"D:\\repo\", \
      r\"D:\\workspaces\\shared\", r\"E:\\output\") };";
      Setup "let id = ThreadId::new();";
      Setup "let response = serde_json::from_value(serde_json::json!({ \
      \"thread\": { \"id\": id, \"sessionId\": id, \"preview\": \"\", \
      \"ephemeral\": false, \"modelProvider\": \"openai\", \
      \"createdAt\": 0, \"updatedAt\": 0, \"status\": { \"type\": \
      \"idle\" }, \"cwd\": cwd, \"cliVersion\": \"test\", \"s...";
      Setup "let path_uri = |text: &str| \
      PathUri::try_from(LegacyAppPathString::from_string(text));";
      Setup "let (started, _) = started_thread_from_start_response( response, \
      &crate::test_support::client_settings(&config), &config, \
      ThreadParamsMode::Remote, path_uri(cwd)?, ) .await?;";
      Check "assert_eq!(started.session.cwd, path_uri(cwd)?);";
      Check "assert_eq!( started.session.runtime_workspace_roots, \
      vec![path_uri(workspace)?] );";
      Setup "let (mut chat, _sender, _events, _commands) = \
      crate::chatwidget::tests::helpers::make_chatwidget_manual_with_sender().await;";
      Act "chat.handle_thread_session(started.session);";
      Setup "let policy = \
      chat.config_ref().permissions.file_system_sandbox_policy();";
      Check "for root in [workspace, writable] { \
      assert!(policy.entries.contains(&FileSystemSandboxEntry::new( \
      path_uri(root)?.into(), FileSystemAccessMode::Write, ))); }";
      Act "Ok(())" ]

(* src/app_server_session/workspace_roots_tests.rs:66 *)
let remote_workspace_roots_survive_start_turn_resume_and_fork () =
  scenario
    [ Setup "const TEST_STACK_SIZE_BYTES: usize = 16 * 1024 * 1024;";
      Snapshot "std::thread::Builder::new() \
      .name(\"remote-workspace-roots\".to_string()) \
      .stack_size(TEST_STACK_SIZE_BYTES) .spawn(|| { let runtime = \
      tokio::runtime::Builder::new_current_thread() .enable_all() \
      .build()?; runtime.block_on(async { let model_server = \
      responses..." ]

(* src/app_server_session/workspace_roots_tests.rs:67 *)
let test_stack_size_bytes_const_2 =
  "const TEST_STACK_SIZE_BYTES: usize = 16 * 1024 * 1024"

(* src/app_server_session/workspace_roots_tests.rs:310 *)
let embedded_lifecycle_requests_preserve_constrained_profile_and_workspace_roots () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let requirements = home.path().join(\"requirements.toml\");";
      Act "std::fs::write( &requirements, r#\"allowed_sandbox_modes = \
      [\"read-only\", \"workspace-write\"]\"#, )?;";
      Act "std::fs::write( home.path().join(\"config.toml\"), r#\" \
      default_permissions = \"dev\" approval_policy = \"on-request\" \
      [permissions.dev.filesystem] \":root\" = \"write\" \
      \":workspace_roots\" = \"deny\" \"#, )?;";
      Setup "let overrides = ConfigOverrides { default_permissions: \
      Some(\"dev\".into()), additional_writable_roots: \
      vec![home.path().to_path_buf()], ..Default::default() };";
      Setup "let config = ConfigBuilder::default() \
      .codex_home(home.path().to_path_buf()) \
      .loader_overrides(codex_config::LoaderOverrides { \
      system_requirements_path: Some(requirements), \
      ..codex_config::LoaderOverrides::without_managed_config_for_tests() \
      }) .harness_over...";
      Setup "let expected = \
      Some(LegacyAppPathString::from_abs_paths(&config.workspace_roots));";
      Check "assert_eq!(config.permissions.active_permission_profile(), None);";
      Setup "let thread_id = ThreadId::new();";
      Setup "let start = thread_start_params_from_config( \
      crate::app_server_session::LaunchOverrides::for_session( &config, \
      ThreadParamsMode::Embedded, ), &config, \
      ThreadParamsMode::Embedded, /*remote_cwd_override*/ None, \
      /*session_start_source*/ None, );";
      Setup "let resume = thread_resume_params_from_config( \
      crate::app_server_session::LaunchOverrides::for_session( &config, \
      ThreadParamsMode::Embedded, ), config.clone(), thread_id, \
      ThreadParamsMode::Embedded, /*remote_cwd_override*/ None, \
      ResumeModelSettings::Restore...";
      Setup "let fork = thread_fork_params_from_config( \
      crate::app_server_session::LaunchOverrides::for_session( &config, \
      ThreadParamsMode::Embedded, ), config, thread_id, \
      ThreadParamsMode::Embedded, /*remote_cwd_override*/ None, );";
      Check "for (sandbox, permissions) in [ (start.sandbox, \
      start.permissions), (resume.sandbox, resume.permissions), \
      (fork.sandbox, fork.permissions), ] { assert_eq!((sandbox, \
      permissions.as_deref()), (None, Some(\"dev\"))); }";
      Check "assert_eq!( [ start.runtime_workspace_roots, \
      resume.runtime_workspace_roots, fork.runtime_workspace_roots ], \
      [expected.clone(), None, expected] );";
      Act "Ok(())" ]

let all_scenarios =
  [ cloud_starts_use_each_requests_host_project_without_caching ();
    collaboration_catalog_is_optional_and_refetched_on_bootstrap ();
    external_agent_config_migration_over_shared_transport ();
    links_use_the_original_computer_and_most_specific_workspace ();
    snapshot_stops_at_the_first_byte_over_the_limit ();
    remote_preview_validates_workspace_text_and_file_size ();
    windows_preview_pins_outlive_the_ui_timeout ();
    cloud_history_overlaps_initial_pages_only_during_prepared_navigation ();
    cloud_history_surfaces_item_error_when_scope_closes_between_polls ();
    advancing_cursor_rejects_repeated_cursors ();
    owned_initial_history_stops_after_viewport_or_scan_budget ();
    model_catalog_prefetch_and_refresh_use_server_discovery ();
    startup_keeps_discovered_models_on_page_failure_or_repeated_cursor ();
    refresh_deadline_preserves_the_best_available_catalog ();
    later_pages_supply_hidden_model_programs_for_the_requested_provider ();
    background_discovery_never_falls_back_to_the_default_provider ();
    only_hosts_with_scoped_discovery_can_verify_a_custom_provider ();
    legacy_servers_and_failed_discovery_keep_the_startup_catalog_unscoped ();
    account_update_invalidates_all_providers_including_request_views ();
    shared_clients_observe_server_rules_and_revocation ();
    missing_application_rules_do_not_grant_access ();
    lifecycle_metadata_uses_local_prompt_history ();
    starts_and_forks_use_server_provider_unless_explicitly_selected ();
    selected_profile_provider_is_explicit ();
    required_provider_overrides_oss_history_selection ();
    write_provider_config ();
    resume_discovers_and_reopens_the_saved_gateway ();
    reasoning_defaults_reach_responses ();
    reasoning_summary_default_preserves_websocket_prewarm ();
    build_config ();
    remote_resume_restores_saved_server_profile_without_permission_overrides ();
    resume_with_saved_server_profile ();
    viewing_thread_reads_history_without_resuming_it ();
    only_active_writer_failures_offer_read_only_view ();
    legacy_resume_preserves_history_mode_after_picker_server_replacement ();
    cached_legacy_resume_revalidates_history_across_migration_settings ();
    rollout_maintenance_contention_disables_cached_legacy_resume_shortcut ();
    stale_legacy_history_mode_is_revalidated_before_resume ();
    thread_list_preserves_filters_and_retries_only_legacy_cwd_errors ();
    request_overrides ();
    search_overrides_respect_launch_origins ();
    web_search_overrides_preserve_explicit_legacy_choices ();
    embedded_legacy_search_honors_shared_feature_requirements ();
    legacy_search_disables_keep_indexed_default_implicit ();
    local_indexed_default_preserves_remote_legacy_search_disable ();
    legacy_search_disables_preserve_server_policy_with_indexed_default ();
    thread_start_preserves_foreign_workspace_and_writable_roots ();
    remote_workspace_roots_survive_start_turn_resume_and_fork ();
    embedded_lifecycle_requests_preserve_constrained_profile_and_workspace_roots () ]

(* ---- executable semantic pins ---- *)
(* app_server_session/history.rs advancing_cursor /
   recovery_cursor: current and next cursors are both
   recorded, a repeated next cursor stops paging, and
   recovery marks the history incomplete exactly when a
   continuation was offered but rejected. *)
let advancing_cursor current next seen =
  let seen =
    match current with
    | Some cursor ->
        if List.mem cursor seen then seen else cursor :: seen
    | None -> seen
  in
  match next with
  | Some cursor when not (List.mem cursor seen) ->
      (Some cursor, cursor :: seen)
  | _ -> (None, seen)

let app_server_session_catalog_pin =
  let first, seen = advancing_cursor None (Some "first") [] in
  let second, seen =
    advancing_cursor (Some "first") (Some "second") seen
  in
  let repeated, seen =
    advancing_cursor (Some "second") (Some "first") seen
  in
  let ended, _ =
    advancing_cursor (Some "second") None seen
  in
  first = Some "first" && second = Some "second"
  && repeated = None && ended = None
