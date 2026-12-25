(* codex daemon lookup live wrap auth checks: body transcription.
   Upstream: daemon target/session lookup, line truncation, live wrap and local ChatGPT auth tests
   at 52baeae (43 declarations), as ordered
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

(* ---- src/lib_tests.rs ---- *)

(* src/lib_tests.rs:818 *)
let default_daemon_auto_connect_skips_missing_socket () =
  scenario
    [ Setup "let codex_home = TempDir::new()?;";
      Check "assert!( maybe_probe_default_daemon_socket(codex_home.path())  \
       .await .is_none() );";
      Act "Ok(())" ]

(* src/lib_tests.rs:829 *)
let default_daemon_auto_connect_probes_socket_only () =
  scenario
    [ Setup "let codex_home = TempDir::new()?;";
      Setup "let socket_path = codex_app_server_client::app_server_control_ \
       socket_path(codex_home.path())?;";
      Setup "let parent = socket_path.as_path().parent().expect(\"socket pa \
       rent\");";
      Act "std::fs::create_dir_all(parent)?;";
      Check "assert!( maybe_probe_default_daemon_socket(codex_home.path())  \
       .await .is_none() );";
      Check "assert!(output.status.success());";
      Check "assert_eq!( maybe_probe_default_daemon_socket(codex_home.path( \
       )).await, expected );" ]

(* src/lib_tests.rs:874 *)
let app_server_target_for_launch_uses_local_daemon_for_default_socket () =
  scenario
    [ Setup "let socket_path = AbsolutePathBuf::relative_to_current_dir(\"c \
       odex.sock\")?;";
      Setup "let endpoint = RemoteAppServerEndpoint::UnixSocket";
      Act "socket_path: socket_path.clone(),";
      Act "for explicit in [false, true]";
      Check "assert_eq!( target, AppServerTarget::LocalDaemon { allow_embed \
       ded_fallback: !explicit, endpoint: endpoint.clone(), ...";
      Check "assert!(!target.uses_remote_workspace());";
      Check "assert_eq!(target.thread_params_mode(), ThreadParamsMode::Embe \
       dded);" ]

(* src/lib_tests.rs:902 *)
let app_server_target_for_launch_preserves_executor_selection () =
  scenario
    [ Setup "let socket_path = AbsolutePathBuf::relative_to_current_dir(\"c \
       odex.sock\")?;";
      Act "for executor in [\"none\", \"ws://127.0.0.1:4501\"]";
      Check "assert_eq!( app_server_target_for_launch( false, None, Some(so \
       cket_path.clone()), true, false, Some(std::ffi::OsStr...";
      Act "Ok(())" ]

(* src/lib_tests.rs:921 *)
let explicit_cloud_launch_skips_the_available_local_daemon () =
  scenario
    [ Setup "let socket = AbsolutePathBuf::relative_to_current_dir(\"defaul \
       t.sock\")?;";
      Setup "let target = app_server_target_for_launch( true, None, Some(so \
       cket), true, false, None, )?;";
      Check "assert_eq!(target, AppServerTarget::Cloud);";
      Act "Ok(())" ]

(* src/lib_tests.rs:936 *)
let app_server_target_for_launch_prefers_explicit_remote_endpoint () =
  scenario
    [ Setup "let explicit_endpoint = RemoteAppServerEndpoint::UnixSocket";
      Act "socket_path: AbsolutePathBuf::relative_to_current_dir(\"explic \
       it.sock\")?,";
      Setup "let target = app_server_target_for_launch( false, Some(explici \
       t_endpoint.clone()), Some(AbsolutePathBuf::relative_t...";
      Check "assert_eq!( target, AppServerTarget::Remote { endpoint: explic \
       it_endpoint, } );";
      Check "assert!(target.uses_remote_workspace());";
      Check "assert_eq!(target.thread_params_mode(), ThreadParamsMode::Remo \
       te);";
      Act "Ok(())" ]

(* src/lib_tests.rs:961 *)
let app_server_target_for_launch_skips_local_daemon_when_launch_config_is_not_replayable () =
  scenario
    [ Setup "let socket_path = AbsolutePathBuf::relative_to_current_dir(\"c \
       odex.sock\")?;";
      Setup "let target = app_server_target_for_launch( false, None, Some(s \
       ocket_path), false, false, None, )?;";
      Check "assert_eq!(target, AppServerTarget::Embedded);";
      Act "Ok(())" ]

(* src/lib_tests.rs:978 *)
let workload_identity_requires_an_embedded_app_server () =
  scenario
    [ Setup "let default_socket = AbsolutePathBuf::relative_to_current_dir( \
       \"default.sock\")?;";
      Check "assert_eq!( app_server_target_for_launch( false, None, Some(de \
       fault_socket), true, true, None, )?, AppServerTarget:...";
      Setup "let explicit_endpoint = RemoteAppServerEndpoint::UnixSocket";
      Act "socket_path: AbsolutePathBuf::relative_to_current_dir(\"explic \
       it.sock\")?,";
      Setup "let error = app_server_target_for_launch( false, Some(explicit \
       _endpoint), None, false, true, None, ) .expect_err(\"r...";
      Check "assert_eq!( error.to_string(), \"workload identity must be con \
       figured on the remote app-server host\" );";
      Act "Ok(())" ]

(* src/lib_tests.rs:1012 *)
let should_load_configured_environments_for_local_daemon () =
  scenario
    [ Setup "let target = AppServerTarget::LocalDaemon";
      Act "allow_embedded_fallback: true, endpoint: RemoteAppServerEndpoi \
       nt::UnixSocket";
      Act "socket_path: AbsolutePathBuf::relative_to_current_dir(\"codex. \
       sock\")?,";
      Act ",";
      Check "assert!(should_load_configured_environments( &LoaderOverrides: \
       :default(), &target, ));";
      Act "Ok(())" ]

(* src/lib_tests.rs:1028 *)
let latest_session_lookup_params_keep_local_filters_for_embedded_sessions () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let cwd = temp_dir.path().join(\"project\");";
      Setup "let params = latest_session_lookup_params( Some(Vec::new()), S \
       ome(cwd.as_path()), false, LatestSessionLookupMode::S...";
      Check "assert_eq!(params.model_providers, Some(vec![]));";
      Check "assert_eq!( params.cwd, Some(ThreadListCwdFilter::One(cwd.to_s \
       tring_lossy().to_string())) );";
      Check "assert!(params.use_state_db_only);";
      Check "assert!(!scan_params.use_state_db_only);" ]

(* src/lib_tests.rs:1058 *)
let latest_session_lookup_params_honor_explicit_provider () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let cwd = temp_dir.path().join(\"project\");";
      Setup "let params = latest_session_lookup_params( Some(vec![\"selecte \
       d-provider\".to_string()]), Some(cwd.as_path()), false,...";
      Check "assert_eq!( params.model_providers, Some(vec![\"selected-provi \
       der\".to_string()]) );";
      Check "assert_eq!( params.cwd, Some(ThreadListCwdFilter::One(cwd.to_s \
       tring_lossy().to_string())) );";
      Act "Ok(())" ]

(* src/lib_tests.rs:1080 *)
let latest_session_lookup_params_omit_local_filters_for_remote_sessions () =
  scenario
    [ Setup "let params = latest_session_lookup_params( Some(Vec::new()), N \
       one, false, LatestSessionLookupMode::StateDbOnly, );";
      Check "assert_eq!(params.model_providers, Some(vec![]));";
      Check "assert_eq!(params.cwd, None);";
      Act "Ok(())" ]

(* src/lib_tests.rs:1095 *)
let latest_session_lookup_params_can_include_non_interactive_sources () =
  scenario
    [ Setup "let params = latest_session_lookup_params( Some(Vec::new()), N \
       one, true, LatestSessionLookupMode::StateDbOnly, );";
      Check "assert_eq!( params.source_kinds, Some(vec![ ThreadSourceKind:: \
       Cli, ThreadSourceKind::VsCode, ThreadSourceKind::Exec...";
      Act "Ok(())" ]

(* src/lib_tests.rs:1116 *)
let latest_session_lookup_params_keep_explicit_cwd_filter_for_remote_sessions () =
  scenario
    [ Setup "let cwd = Path::new(\"repo/on/server\");";
      Setup "let params = latest_session_lookup_params( Some(Vec::new()), S \
       ome(cwd), false, LatestSessionLookupMode::StateDbOnly...";
      Check "assert_eq!(params.model_providers, Some(vec![]));";
      Check "assert_eq!( params.cwd, Some(ThreadListCwdFilter::One(String:: \
       from(\"repo/on/server\"))) );";
      Act "Ok(())" ]

(* src/lib_tests.rs:1136 *)
let latest_session_cwd_filter_respects_scope_options () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let remote_cwd = Path::new(\"repo/on/server\");";
      Setup "let local_filter = latest_session_cwd_filter( false, None, &co \
       nfig, false, );";
      Check "assert_eq!(local_filter, Some(config.cwd.as_path()));";
      Check "assert_eq!(show_all_filter, None);";
      Check "assert_eq!(remote_filter, Some(remote_cwd));" ]

(* src/lib_tests.rs:1163 *)
let fork_last_filters_latest_session_by_cwd_unless_show_all () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let project_cwd = temp_dir.path().join(\"project\");";
      Setup "let linked_cwd = temp_dir.path().join(\"linked-project\");";
      Setup "let other_cwd = temp_dir.path().join(\"other-project\");";
      Setup "let admin = project_cwd.join(\".git/worktrees/linked\");";
      Check "assert_eq!(scoped_target.thread_id, project_thread_id);";
      Check "assert_eq!(show_all_target.thread_id, other_thread_id);" ]

(* src/lib_tests.rs:1279 *)
let latest_session_lookup_falls_back_for_rollout_missing_from_state_db () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let project_cwd = temp_dir.path().join(\"project\");";
      Act "std::fs::create_dir_all(&project_cwd)?;";
      Setup "let config = ConfigBuilder::default() .codex_home(temp_dir.pat \
       h().to_path_buf()) .harness_overrides(ConfigOverrides...";
      Setup "let mut app_server = AppServerSession::new( crate::backend_id: \
       :BackendId::new(), codex_app_server_client::AppServer...";
      Setup "let thread_id = write_session_rollout( temp_dir.path(), \"2025 \
       -01-02T10-00-00\", \"2025-01-02T10:00:00Z\", \"legacy writ...";
      Check "assert_eq!(target.thread_id, thread_id);" ]

(* src/lib_tests.rs:1326 *)
let config_cwd_for_app_server_target_omits_cwd_for_remote_sessions () =
  scenario
    [ Setup "let remote_only_cwd = if cfg!(windows)";
      Act "Path::new(r\"C:\\definitely\\not\\local\\to\\this\\test\")";
      Act "Path::new(\"/definitely/not/local/to/this/test\")";
      Setup "let target = AppServerTarget::Remote";
      Act "endpoint: RemoteAppServerEndpoint::UnixSocket";
      Act "socket_path: AbsolutePathBuf::relative_to_current_dir(\"codex. \
       sock\")?,";
      Check "assert_eq!(config_cwd, None);" ]

(* src/lib_tests.rs:1352 *)
let config_cwd_for_app_server_target_canonicalizes_embedded_cli_cwd () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let target = AppServerTarget::Embedded;";
      Setup "let environment_manager = EnvironmentManager::default_for_test \
       s();";
      Setup "let config_cwd = config_cwd_for_app_server_target( Some(temp_d \
       ir.path()), &target, environment_manager .default_env...";
      Check "assert_eq!( config_cwd, Some(AbsolutePathBuf::from_absolute_pa \
       th(dunce::canonicalize( temp_dir.path() )?)?) );";
      Act "Ok(())" ]

(* src/lib_tests.rs:1375 *)
let config_cwd_for_app_server_target_canonicalizes_local_daemon_cli_cwd () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let target = AppServerTarget::LocalDaemon";
      Act "allow_embedded_fallback: true, endpoint: RemoteAppServerEndpoi \
       nt::UnixSocket";
      Act "socket_path: AbsolutePathBuf::relative_to_current_dir(\"codex. \
       sock\")?,";
      Act ",";
      Setup "let environment_manager = EnvironmentManager::default_for_test \
       s();";
      Check "assert_eq!( config_cwd, Some(AbsolutePathBuf::from_absolute_pa \
       th(dunce::canonicalize( temp_dir.path() )?)?) );" ]

(* src/lib_tests.rs:1404 *)
let config_cwd_for_app_server_target_errors_for_missing_embedded_cli_cwd () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let missing = temp_dir.path().join(\"missing\");";
      Setup "let target = AppServerTarget::Embedded;";
      Setup "let environment_manager = EnvironmentManager::default_for_test \
       s();";
      Setup "let err = config_cwd_for_app_server_target( Some(&missing), &t \
       arget, environment_manager .default_environment() .is...";
      Check "assert_eq!(err.kind(), std::io::ErrorKind::NotFound);";
      Act "Ok(())" ]

(* src/lib_tests.rs:1425 *)
let config_cwd_for_app_server_target_omits_cwd_for_remote_exec_server () =
  scenario
    [ Setup "let remote_only_cwd = if cfg!(windows)";
      Act "Path::new(r\"C:\\definitely\\not\\local\\to\\this\\test\")";
      Check "assert_eq!( backend_preference_local_cwd(remote_only_cwd, &tar \
       get, &environment_manager), std::env::current_dir().o...";
      Check "assert_eq!( backend_preference_local_cwd( remote_only_cwd, &ta \
       rget, &EnvironmentManager::default_for_tests(), ), So...";
      Check "assert_eq!(config_cwd, None);";
      Check "assert!(!projectless::has_only_local_environments( &environmen \
       t_manager ));";
      Check "assert!(projectless::has_only_local_environments( &Environment \
       Manager::default_for_tests() ));" ]

(* src/lib_tests.rs:1488 *)
let embedded_app_server_supports_thread_start_rpc () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let app_server = start_test_embedded_app_server(config).await? \
       ;";
      Setup "let response: ThreadStartResponse = app_server .request_typed( \
       ClientRequest::ThreadStart { request_id: RequestId::I...";
      Check "assert!(!response.thread.id.is_empty());";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/lib_tests.rs:1509 *)
let resume_picker_loads_complete_paginated_and_legacy_transcripts () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let mut local_settings = crate::test_support::client_settings( \
       &config);";
      Act "local_settings.tui.terminal_resize_reflow_max_rows = Some(2);";
      Check "assert!( started .turns .iter() .flat_map(Turn::item_payloads) \
        .any(|item| { matches!( item, codex_app_server_proto...";
      Check "assert!(!preview.is_empty());";
      Check "assert!(cells.len() > 100);" ]

(* src/lib_tests.rs:1627 *)
let embedded_app_server_start_failure_is_returned () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let result = start_embedded_app_server_with( Arg0DispatchPaths \
       ::default(), config, Vec::new(), LoaderOverrides::def...";
      Setup "let err = match result";
      Act "Ok(_) => panic!(\"startup failure should be returned\"), Err(e \
       rr) => err,";
      Check "assert!( err.to_string() .contains(\"failed to start embedded  \
       app server\"), \"error should preserve the embedded app ...";
      Act "Ok(())" ]

(* src/lib_tests.rs:1657 *)
let embedded_state_db_failure_is_typed_for_cli_recovery () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let mut config = build_config(&temp_dir).await?;";
      Setup "let parent = temp_dir.path().join(\"blocked\");";
      Act "std::fs::write(&parent, \"occupied\")?;";
      Setup "let sqlite = codex_state::SqliteConfig::new_for_testing(parent \
       .join(\"child\").as_path().abs());";
      Check "assert_eq!( startup_error.state_db_path(), sqlite.state_db_pat \
       h().as_path() );";
      Check "assert!( startup_error .detail() .contains(\"failed to initial \
       ize state runtime\"), \"startup error should preserve th..." ]

(* src/lib_tests.rs:1688 *)
let embedded_start_rebuilds_a_corrupt_logs_database () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let mut config = build_config(&temp_dir).await?;";
      Setup "let sqlite_home = temp_dir.path().join(\"sqlite-home\");";
      Act "std::fs::create_dir_all(&sqlite_home)?;";
      Setup "let sqlite = codex_state::SqliteConfig::new_for_testing(sqlite \
       _home.as_path().abs());";
      Check "assert!(logs_db_path.is_file());";
      Check "assert_eq!(std::fs::read(backup)?, b\"not a sqlite database\") \
       ;" ]

(* src/lib_tests.rs:1711 *)
let config_rebuild_changes_trust_defaults_with_cwd () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let codex_home = temp_dir.path().to_path_buf();";
      Setup "let trusted = temp_dir.path().join(\"trusted\");";
      Setup "let untrusted = temp_dir.path().join(\"untrusted\");";
      Act "std::fs::create_dir_all(&trusted)?;";
      Check "assert_eq!( AskForApproval::from(trusted_config.permissions.ap \
       proval_policy.value()), AskForApproval::OnRequest );";
      Check "assert_eq!( AskForApproval::from(untrusted_config.permissions. \
       approval_policy.value()), AskForApproval::UnlessTrust..." ]

(* src/lib_tests.rs:1777 *)
let theme_warning_uses_final_config () =
  scenario
    [ Act "use crate::render::highlight::validate_theme_name;";
      Setup "let temp_dir = TempDir::new()?;";
      Setup "let initial_config = build_config(&temp_dir).await?;";
      Check "assert!(initial_config.tui_theme.is_none());";
      Setup "let mut config = build_config(&temp_dir).await?;";
      Check "assert_eq!( config.startup_warnings.len(), 1, \"warning from f \
       inal config's invalid theme should be present\" );";
      Check "assert!( config.startup_warnings[0].contains(\"bogus-theme\"), \
        \"warning should reference the final config's theme nam..." ]

(* ---- src/line_truncation_tests.rs ---- *)

(* src/line_truncation_tests.rs:7 *)
let halfwidth_sound_marks_stay_with_their_grapheme_when_truncated () =
  scenario
    [ Setup "let line = Line::from(\"abｶﾞc\");";
      Check "assert_eq!(line_width(&line), 5);";
      Check "assert_eq!( truncate_line_to_width(line.clone(), 3), Line::fro \
       m(\"ab\") );";
      Check "assert_eq!( truncate_line_to_width(line, 4), Line::from(\"abｶﾞ \
       \") );" ]

(* ---- src/live_wrap.rs ---- *)

(* src/live_wrap.rs:201 *)
let rows_do_not_exceed_width_ascii () =
  scenario
    [ Setup "let mut rb = RowBuilder::new( 10);";
      Act "rb.push_fragment(\"hello whirl this is a test\");";
      Setup "let rows = rb.rows().to_vec();";
      Check "assert_eq!( rows, vec![ Row { text: \"hello whir\".to_string() \
       , explicit_break: false }, Row { text: \"l this is \".to_..." ]

(* src/live_wrap.rs:221 *)
let rows_do_not_exceed_width_emoji_cjk () =
  scenario
    [ Setup "let mut rb = RowBuilder::new( 6);";
      Act "rb.push_fragment(\"😀😀 你好\");";
      Setup "let rows = rb.rows().to_vec();";
      Check "assert_eq!( rows, vec![Row { text: \"😀😀 \".to_string(), explic \
       it_break: false }] );" ]

(* src/live_wrap.rs:239 *)
let halfwidth_sound_marks_stay_with_their_grapheme_when_wrapping () =
  scenario
    [ Check "assert_eq!( take_prefix_by_width(\"abｶﾞc\", 3), (\"ab\".to_str \
       ing(), \"ｶﾞc\", 2) );";
      Check "assert_eq!( take_prefix_by_width(\"abｶﾞc\", 4), (\"abｶﾞ\".to_s \
       tring(), \"c\", 4) );";
      Setup "let mut row_builder = RowBuilder::new( 1);";
      Act "row_builder.push_fragment(\"ｶﾞx\");";
      Check "assert_eq!(row_builder.rows()[0].text, \"ｶﾞ\");" ]

(* src/live_wrap.rs:255 *)
let fragmentation_invariance_long_token () =
  scenario
    [ Setup "let s = \"ABCDEFGHIJKLMNOPQRSTUVWXYZ\";";
      Setup "let mut rb_all = RowBuilder::new( 7);";
      Act "rb_all.push_fragment(s);";
      Setup "let all_rows = rb_all.rows().to_vec();";
      Setup "let mut rb_chunks = RowBuilder::new( 7);";
      Act "for i in (0..s.len()).step_by(3)";
      Check "assert_eq!(all_rows, chunk_rows);" ]

(* src/live_wrap.rs:272 *)
let newline_splits_rows () =
  scenario
    [ Setup "let mut rb = RowBuilder::new( 10);";
      Act "rb.push_fragment(\"hello\\nworld\");";
      Setup "let rows = rb.display_rows();";
      Check "assert!(rows.iter().any(|r| r.explicit_break));";
      Check "assert_eq!(rows[0].text, \"hello\");";
      Check "assert!(rows.iter().any(|r| r.text.starts_with(\"world\")));" ]

(* src/live_wrap.rs:283 *)
let rewrap_on_width_change () =
  scenario
    [ Setup "let mut rb = RowBuilder::new( 10);";
      Act "rb.push_fragment(\"abcdefghijK\");";
      Check "assert!(!rb.rows().is_empty());";
      Act "rb.set_width( 5);";
      Act "for r in rb.rows()";
      Check "assert!(r.width() <= 5);" ]

(* ---- src/local_chatgpt_auth.rs ---- *)

(* src/local_chatgpt_auth.rs:77 *)
let fake_jwt () =
  scenario
    [ Act "alg: &'static str, typ: &'static str,";
      Setup "let header = Header";
      Act "alg: \"none\", typ: \"JWT\",";
      Setup "let payload = json!({ \"email\": email, \"https://api.openai.c \
       om/auth\": { \"chatgpt_account_id\": account_id, \"chatgpt_p.. \
       .";
      Setup "let encode = |bytes: &[u8]| base64::engine::general_purpose::U \
       RL_SAFE_NO_PAD.encode(bytes);";
      Setup "let header_b64 = encode(&serde_json::to_vec(&header).expect(\" \
       serialize header\"));";
      Setup "let payload_b64 = encode(&serde_json::to_vec(&payload).expect( \
       \"serialize payload\"));" ]

(* src/local_chatgpt_auth.rs:102 *)
let write_chatgpt_auth () =
  scenario
    [ Setup "let id_token = fake_jwt(\"user@example.com\", \"workspace-1\", \
        plan_type);";
      Setup "let access_token = fake_jwt(\"user@example.com\", \"workspace- \
       1\", plan_type);";
      Setup "let auth = AuthDotJson";
      Act "auth_mode: Some(AuthMode::Chatgpt), openai_api_key: None, toke \
       ns: Some(TokenData { id_token: codex_login::token_dat...";
      Act "save_auth( codex_home, &auth, AuthCredentialsStoreMode::File,  \
       AuthKeyringBackendKind::default(), ) .expect(\"chatgpt..." ]

(* src/local_chatgpt_auth.rs:133 *)
let loads_local_chatgpt_auth_from_managed_auth () =
  scenario
    [ Setup "let codex_home = TempDir::new().expect(\"tempdir\");";
      Act "write_chatgpt_auth(codex_home.path(), \"business\");";
      Setup "let auth = load_local_chatgpt_auth( codex_home.path(), AuthCre \
       dentialsStoreMode::File, Some(&[\"workspace-1\".to_stri...";
      Check "assert_eq!(auth.chatgpt_account_id, \"workspace-1\");";
      Check "assert_eq!(auth.chatgpt_plan_type.as_deref(), Some(\"business \
       \"));";
      Check "assert!(!auth.access_token.is_empty());" ]

(* src/local_chatgpt_auth.rs:150 *)
let rejects_missing_local_auth () =
  scenario
    [ Setup "let codex_home = TempDir::new().expect(\"tempdir\");";
      Setup "let err = load_local_chatgpt_auth( codex_home.path(), AuthCred \
       entialsStoreMode::File, None, ) .expect_err(\"missing ...";
      Check "assert_eq!(err, \"no local auth available\");" ]

(* src/local_chatgpt_auth.rs:164 *)
let rejects_api_key_auth () =
  scenario
    [ Setup "let codex_home = TempDir::new().expect(\"tempdir\");";
      Act "save_auth( codex_home.path(), &AuthDotJson { auth_mode: Some(A \
       uthMode::ApiKey), openai_api_key: Some(\"sk-test\".to_s...";
      Setup "let err = load_local_chatgpt_auth( codex_home.path(), AuthCred \
       entialsStoreMode::File, None, ) .expect_err(\"api key ...";
      Check "assert_eq!(err, \"local auth is not a ChatGPT login\");" ]

(* src/local_chatgpt_auth.rs:194 *)
let prefers_managed_auth_over_external_ephemeral_tokens () =
  scenario
    [ Setup "let codex_home = TempDir::new().expect(\"tempdir\");";
      Act "write_chatgpt_auth(codex_home.path(), \"business\");";
      Act "login_with_chatgpt_auth_tokens( codex_home.path(), &fake_jwt( \
       \"user@example.com\", \"workspace-2\", \"enterprise\"), \"wor. \
       ..";
      Setup "let auth = load_local_chatgpt_auth( codex_home.path(), AuthCre \
       dentialsStoreMode::File, Some(&[\"workspace-1\".to_stri...";
      Check "assert_eq!(auth.chatgpt_account_id, \"workspace-1\");";
      Check "assert_eq!(auth.chatgpt_plan_type.as_deref(), Some(\"business \
       \"));" ]

(* src/local_chatgpt_auth.rs:217 *)
let preserves_usage_based_plan_type_wire_name () =
  scenario
    [ Setup "let codex_home = TempDir::new().expect(\"tempdir\");";
      Act "write_chatgpt_auth(codex_home.path(), \"self_serve_business_us \
       age_based\");";
      Setup "let auth = load_local_chatgpt_auth( codex_home.path(), AuthCre \
       dentialsStoreMode::File, Some(&[\"workspace-1\".to_stri...";
      Check "assert_eq!( auth.chatgpt_plan_type.as_deref(), Some(\"self_ser \
       ve_business_usage_based\") );" ]

let all_scenarios =
  [ default_daemon_auto_connect_skips_missing_socket ();
    default_daemon_auto_connect_probes_socket_only ();
    app_server_target_for_launch_uses_local_daemon_for_default_socket ();
    app_server_target_for_launch_preserves_executor_selection ();
    explicit_cloud_launch_skips_the_available_local_daemon ();
    app_server_target_for_launch_prefers_explicit_remote_endpoint ();
    app_server_target_for_launch_skips_local_daemon_when_launch_config_is_not_replayable ();
    workload_identity_requires_an_embedded_app_server ();
    should_load_configured_environments_for_local_daemon ();
    latest_session_lookup_params_keep_local_filters_for_embedded_sessions ();
    latest_session_lookup_params_honor_explicit_provider ();
    latest_session_lookup_params_omit_local_filters_for_remote_sessions ();
    latest_session_lookup_params_can_include_non_interactive_sources ();
    latest_session_lookup_params_keep_explicit_cwd_filter_for_remote_sessions ();
    latest_session_cwd_filter_respects_scope_options ();
    fork_last_filters_latest_session_by_cwd_unless_show_all ();
    latest_session_lookup_falls_back_for_rollout_missing_from_state_db ();
    config_cwd_for_app_server_target_omits_cwd_for_remote_sessions ();
    config_cwd_for_app_server_target_canonicalizes_embedded_cli_cwd ();
    config_cwd_for_app_server_target_canonicalizes_local_daemon_cli_cwd ();
    config_cwd_for_app_server_target_errors_for_missing_embedded_cli_cwd ();
    config_cwd_for_app_server_target_omits_cwd_for_remote_exec_server ();
    embedded_app_server_supports_thread_start_rpc ();
    resume_picker_loads_complete_paginated_and_legacy_transcripts ();
    embedded_app_server_start_failure_is_returned ();
    embedded_state_db_failure_is_typed_for_cli_recovery ();
    embedded_start_rebuilds_a_corrupt_logs_database ();
    config_rebuild_changes_trust_defaults_with_cwd ();
    theme_warning_uses_final_config ();
    halfwidth_sound_marks_stay_with_their_grapheme_when_truncated ();
    rows_do_not_exceed_width_ascii ();
    rows_do_not_exceed_width_emoji_cjk ();
    halfwidth_sound_marks_stay_with_their_grapheme_when_wrapping ();
    fragmentation_invariance_long_token ();
    newline_splits_rows ();
    rewrap_on_width_change ();
    fake_jwt ();
    write_chatgpt_auth ();
    loads_local_chatgpt_auth_from_managed_auth ();
    rejects_missing_local_auth ();
    rejects_api_key_auth ();
    prefers_managed_auth_over_external_ephemeral_tokens ();
    preserves_usage_based_plan_type_wire_name () ]

(* ---- executable semantic pins ---- *)
(* Live wrap / truncation: halfwidth sound marks stay
   with their grapheme (width 2 together), rows hard-wrap
   at the target, fragmentation does not change rows,
   newline flushes an explicit row, set_width rewraps. *)
let daemon_lookup_live_wrap_auth_pin =
  let module W = Codex_width_line_truncation in
  let halfwidth = "ab\xef\xbd\xb6\xef\xbe\x9ec" in
  W.take_prefix_by_width halfwidth 3 = ("ab", "\xef\xbd\xb6\xef\xbe\x9ec", 2)
  && W.take_prefix_by_width halfwidth 4
     = ("ab\xef\xbd\xb6\xef\xbe\x9e", "c", 4)
  && W.line_width [ { W.text = halfwidth; W.style = "" } ] = 5
  && W.truncate_line_to_width
       [ { W.text = halfwidth; W.style = "" } ] 3
     = [ { W.text = "ab"; W.style = "" } ]
  && W.truncate_line_to_width
       [ { W.text = halfwidth; W.style = "" } ] 4
     = [ { W.text = "ab\xef\xbd\xb6\xef\xbe\x9e"; W.style = "" } ]
  && (let rb = W.row_builder_new 10 in
      W.push_fragment rb "hello whirl this is a test";
      List.map (fun r -> r.W.text) rb.W.rows
      = [ "hello whir"; "l this is " ])
  && (let rb = W.row_builder_new 1 in
      W.push_fragment rb "\xef\xbd\xb6\xef\xbe\x9ex";
      (List.hd rb.W.rows).W.text = "\xef\xbd\xb6\xef\xbe\x9e")
  && (let all = W.row_builder_new 7 in
      W.push_fragment all "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
      let chunks = W.row_builder_new 7 in
      List.iter (W.push_fragment chunks)
        [ "ABC"; "DEF"; "GHI"; "JKL"; "MNO"; "PQR"; "STU";
          "VWX"; "YZ" ];
      all.W.rows = chunks.W.rows)
  && (let rb = W.row_builder_new 10 in
      W.push_fragment rb "hello\nworld";
      let rows = W.display_rows rb in
      (List.hd rows).W.text = "hello"
      && (List.hd rows).W.explicit_break
      && List.exists
           (fun r -> String.starts_with ~prefix:"world" r.W.text)
           rows)
  && (let rb = W.row_builder_new 10 in
      W.push_fragment rb "abcdefghijK";
      W.set_width rb 5;
      rb.W.rows <> []
      && List.for_all (fun r -> W.row_width r <= 5) rb.W.rows)
