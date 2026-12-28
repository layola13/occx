(* codex key capture replacement startup checks: body transcription.
   Upstream: key-capture serialization, binding replacement and lib startup tests
   at 52baeae (32 declarations), as ordered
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

(* ---- src/keymap_setup.rs ---- *)

(* src/keymap_setup.rs:1816 *)
let key_capture_serializes_modifier_order_for_config () =
  scenario
    [ Setup "let event = KeyEvent::new( KeyCode::Char('K'), KeyModifiers::CONTR \
            OL | KeyModifiers::ALT | KeyModifiers::SUPER, );";
      Check "assert_eq!( key_event_to_config_key_spec(event), Ok(\"ctrl-alt-shi \
            ft-super-k\".to_string()) );" ]

(* src/keymap_setup.rs:1829 *)
let key_capture_serializes_special_keys () =
  scenario
    [ Check "assert_eq!( key_event_to_config_key_spec(KeyEvent::new(KeyCode::Pa \
            geDown, KeyModifiers::SHIFT)), Ok(\"shift-page-down\".to_string()) \
             );";
      Check "assert_eq!( key_event_to_config_key_spec(KeyEvent::from(KeyCode::B \
            ackTab)), Ok(\"shift-tab\".to_string()) );";
      Check "assert_eq!( key_event_to_config_key_spec(KeyEvent::new(KeyCode::Ta \
            b, KeyModifiers::SHIFT)), Ok(\"shift-tab\".to_string()) );" ]

(* src/keymap_setup.rs:1845 *)
let key_capture_serializes_function_keys_through_f24 () =
  scenario
    [ Check "assert_eq!( key_event_to_config_key_spec(KeyEvent::from(KeyCode::F \
            (13))), Ok(\"f13\".to_string()) );";
      Check "assert_eq!( key_event_to_config_key_spec(KeyEvent::from(KeyCode::F \
            (24))), Ok(\"f24\".to_string()) );";
      Check "assert_eq!( key_event_to_config_key_spec(KeyEvent::from(KeyCode::F \
            (25))), Err(\"Only function keys F1 through F24 can be stored in ` \
            tui.ke..." ]

(* src/keymap_setup.rs:1861 *)
let key_capture_serializes_c0_control_chars_as_ctrl_bindings () =
  scenario
    [ Check "assert_eq!( key_event_to_config_key_spec(KeyEvent::new( KeyCode::C \
            har('\\u{000a}'), KeyModifiers::NONE, )), Ok(\"ctrl-j\".to_string( \
            )) );";
      Check "assert_eq!( key_event_to_config_key_spec(KeyEvent::new( KeyCode::C \
            har('\\u{0015}'), KeyModifiers::NONE, )), Ok(\"ctrl-u\".to_string( \
            )) );";
      Check "assert_eq!( key_event_to_config_key_spec(KeyEvent::new( KeyCode::C \
            har('\\u{0010}'), KeyModifiers::NONE, )), Ok(\"ctrl-p\".to_string( \
            )) );" ]

(* src/keymap_setup.rs:1886 *)
let key_capture_serializes_minus_as_named_key () =
  scenario
    [ Check "assert_eq!( key_event_to_config_key_spec(KeyEvent::new(KeyCode::Ch \
            ar('-'), KeyModifiers::NONE)), Ok(\"minus\".to_string()) );";
      Check "assert_eq!( key_event_to_config_key_spec(KeyEvent::new(KeyCode::Ch \
            ar('-'), KeyModifiers::ALT)), Ok(\"alt-minus\".to_string()) );";
      Check "assert_eq!( key_event_to_config_key_spec(KeyEvent::new( KeyCode::C \
            har('-'), KeyModifiers::CONTROL | KeyModifiers::ALT, )), Ok(\"ctrl \
            -alt-m..." ]

(* src/keymap_setup.rs:1905 *)
let replacement_sets_single_binding () =
  scenario
    [ Setup "let keymap = keymap_with_replacement(&TuiKeymap::default(), \"comp \
            oser\", \"submit\", \"ctrl-enter\") .expect(\"replace binding\");";
      Check "assert_eq!( keymap.composer.submit, Some(KeybindingsSpec::One(Keyb \
            indingSpec( \"ctrl-enter\".to_string() ))) );" ]

(* src/keymap_setup.rs:1919 *)
let replace_all_collapses_multi_binding_to_single () =
  scenario
    [ Setup "let keymap = keymap_with_bindings( &TuiKeymap::default(), \"compos \
            er\", \"submit\", &[\"ctrl-enter\".to_string(), \"alt-shift-enter \
            \".to_string()...";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"runtime \
             keymap\");";
      Setup "let outcome = keymap_with_edit( &keymap, &runtime, \"composer\",  \
            \"submit\", \"ctrl-shift-enter\", &KeymapEditIntent::ReplaceAll, ) \
             .expect(\"re...";
      Check "let KeymapEditOutcome::Updated { keymap_config, bindings, .. } = o \
            utcome else { panic!(\"expected updated keymap\"); };";
      Check "assert_eq!(bindings, vec![\"ctrl-shift-enter\"]);";
      Check "assert_eq!( keymap_config.composer.submit, Some(KeybindingsSpec::O \
            ne(KeybindingSpec( \"ctrl-shift-enter\".to_string() ))) );" ]

(* src/keymap_setup.rs:1956 *)
let add_alternate_grows_single_binding () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let outcome = keymap_with_edit( &TuiKeymap::default(), &runtime,  \
            \"composer\", \"submit\", \"ctrl-enter\", &KeymapEditIntent::AddAl \
            ternate, ) ....";
      Check "let KeymapEditOutcome::Updated { keymap_config, bindings, .. } = o \
            utcome else { panic!(\"expected updated keymap\"); };";
      Check "assert_eq!(bindings, vec![\"enter\", \"ctrl-enter\"]);";
      Check "assert_eq!( keymap_config.composer.submit, Some(KeybindingsSpec::M \
            any(vec![ KeybindingSpec(\"enter\".to_string()), KeybindingSpec(\" \
            ctrl-ent..." ]

(* src/keymap_setup.rs:1987 *)
let add_alternate_grows_default_multi_binding () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let outcome = keymap_with_edit( &TuiKeymap::default(), &runtime,  \
            \"editor\", \"move_left\", \"ctrl-shift-b\", &KeymapEditIntent::Ad \
            dAlternate, ...";
      Check "let KeymapEditOutcome::Updated { keymap_config, bindings, .. } = o \
            utcome else { panic!(\"expected updated keymap\"); };";
      Check "assert_eq!(bindings, vec![\"left\", \"ctrl-b\", \"ctrl-shift-b\"]) \
            ;";
      Check "assert_eq!( keymap_config.editor.move_left, Some(KeybindingsSpec:: \
            Many(vec![ KeybindingSpec(\"left\".to_string()), KeybindingSpec(\" \
            ctrl-b\"...." ]

(* src/keymap_setup.rs:2019 *)
let add_alternate_preserves_super_default_binding () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let outcome = keymap_with_edit( &TuiKeymap::default(), &runtime,  \
            \"editor\", \"move_line_start\", \"f12\", &KeymapEditIntent::AddAl \
            ternate, ) ....";
      Check "let KeymapEditOutcome::Updated { bindings, .. } = outcome else { p \
            anic!(\"expected updated keymap\"); };";
      Check "assert_eq!(bindings, vec![\"home\", \"ctrl-a\", \"super-left\", \" \
            f12\"]);" ]

(* src/keymap_setup.rs:2038 *)
let add_alternate_duplicate_is_noop () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let outcome = keymap_with_edit( &TuiKeymap::default(), &runtime,  \
            \"composer\", \"submit\", \"enter\", &KeymapEditIntent::AddAlterna \
            te, ) .expec...";
      Check "assert_eq!( outcome, KeymapEditOutcome::Unchanged { message: \"No  \
            change: `composer.submit` already uses `enter`.\".to_string() } );" ]

(* src/keymap_setup.rs:2059 *)
let replace_one_preserves_other_bindings () =
  scenario
    [ Setup "let keymap = keymap_with_bindings( &TuiKeymap::default(), \"compos \
            er\", \"submit\", &[\"ctrl-enter\".to_string(), \"alt-shift-enter \
            \".to_string()...";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"runtime \
             keymap\");";
      Setup "let outcome = keymap_with_edit( &keymap, &runtime, \"composer\",  \
            \"submit\", \"ctrl-shift-enter\", &KeymapEditIntent::ReplaceOne {  \
            old_key: \"ct...";
      Check "let KeymapEditOutcome::Updated { keymap_config, bindings, .. } = o \
            utcome else { panic!(\"expected updated keymap\"); };";
      Check "assert_eq!(bindings, vec![\"ctrl-shift-enter\", \"alt-shift-enter \
            \"]);";
      Check "assert_eq!( keymap_config.composer.submit, Some(KeybindingsSpec::M \
            any(vec![ KeybindingSpec(\"ctrl-shift-enter\".to_string()), Keybin \
            dingSpe..." ]

(* src/keymap_setup.rs:2099 *)
let replace_one_deduplicates_replacement () =
  scenario
    [ Setup "let keymap = keymap_with_bindings( &TuiKeymap::default(), \"compos \
            er\", \"submit\", &[\"ctrl-enter\".to_string(), \"ctrl-shift-enter \
            \".to_string(...";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"runtime \
             keymap\");";
      Setup "let outcome = keymap_with_edit( &keymap, &runtime, \"composer\",  \
            \"submit\", \"ctrl-shift-enter\", &KeymapEditIntent::ReplaceOne {  \
            old_key: \"ct...";
      Check "let KeymapEditOutcome::Updated { keymap_config, bindings, .. } = o \
            utcome else { panic!(\"expected updated keymap\"); };";
      Check "assert_eq!(bindings, vec![\"ctrl-shift-enter\"]);";
      Check "assert_eq!( keymap_config.composer.submit, Some(KeybindingsSpec::O \
            ne(KeybindingSpec( \"ctrl-shift-enter\".to_string() ))) );" ]

(* src/keymap_setup.rs:2138 *)
let replace_one_rejects_stale_old_key () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Check "let err = keymap_with_edit( &TuiKeymap::default(), &runtime, \"com \
            poser\", \"submit\", \"ctrl-enter\", &KeymapEditIntent::ReplaceOne \
             { old_key:...";
      Check "assert!(err.contains(\"composer.submit\"));";
      Check "assert!(err.contains(\"alt-enter\"));" ]

(* src/keymap_setup.rs:2157 *)
let clear_removes_custom_binding () =
  scenario
    [ Setup "let keymap = keymap_with_replacement(&TuiKeymap::default(), \"comp \
            oser\", \"submit\", \"ctrl-enter\") .expect(\"replace binding\");";
      Check "assert_eq!(has_custom_binding(&keymap, \"composer\", \"submit\"),  \
            Ok(true));";
      Setup "let cleared = keymap_without_custom_binding(&keymap, \"composer\", \
             \"submit\").expect(\"clear binding\");";
      Check "assert_eq!(cleared.composer.submit, None);";
      Check "assert_eq!( has_custom_binding(&cleared, \"composer\", \"submit\") \
            , Ok(false) );" ]

(* src/keymap_setup.rs:2175 *)
let replacement_rejects_unknown_action () =
  scenario
    [ Check "let err = keymap_with_replacement(&TuiKeymap::default(), \"compose \
            r\", \"nope\", \"ctrl-enter\") .expect_err(\"unknown action\");";
      Check "assert!(err.contains(\"composer.nope\"));" ]

(* ---- src/lib_tests.rs ---- *)

(* src/lib_tests.rs:21 *)
let tui_startup_future_stays_bounded () =
  scenario
    [ Setup "let future = run_main( Cli::parse_from([\"codex\"]), Arg0DispatchP \
            aths::default(), LoaderOverrides::default(), /*explicit_remote_end \
            point*/...";
      Setup "let size = std::mem::size_of_val(&future);";
      Check "assert!(size < 64 * 1024, \"TUI startup future is {size} bytes\");" ]

(* src/lib_tests.rs:33 *)
let build_config () =
  scenario
    [ Act "ConfigBuilder::default() .loader_overrides(LoaderOverrides::withou \
            t_managed_config_for_tests()) .codex_home(temp_dir.path().to_path_ \
            buf()..." ]

(* src/lib_tests.rs:42 *)
let cloud_startup_by_id_selects_the_unattached_thread () =
  scenario
    [ Setup "let home = TempDir::new()?;";
      Setup "let config = build_config(&home).await?;";
      Setup "let (client, commands, _events) = codex_app_server_client::CloudCl \
            ient::channel(/*capacity*/ 1);";
      Act "// An unattached Cloud client cannot serve metadata for this ID. d \
            rop(commands);";
      Setup "let backend = backend_id::BackendId::new();";
      Setup "let mut server = AppServerSession::new( backend, AppServerClient:: \
            Cloud(client), ThreadParamsMode::Cloud, );";
      Setup "let id = ThreadId::new();";
      Act "use resume_picker::SessionPickerAction;";
      Setup "let key = id.to_string();";
      Setup "let fork = lookup_startup_session_target(SessionPickerAction::Fork \
            , &mut server, &config, &key) .await? .expect(\"thread/fork resolv \
            es the...";
      Check "assert_eq!((fork.backend_id, fork.thread_id), (backend, id));";
      Setup "let target = lookup_startup_session_target(SessionPickerAction::Re \
            sume, &mut server, &config, &key) .await? .expect(\"thread/resume  \
            resolv...";
      Check "assert_eq!( ( target.backend_id, target.thread_id, target.path, ta \
            rget.cwd, target.history_mode ), (backend, id, None, None, None),  \
            );";
      Act "Ok(())" ]

(* src/lib_tests.rs:80 *)
let startup_account_errors_preserve_typed_diagnostics () =
  scenario
    [ Setup "let home = TempDir::new()?;";
      Setup "let config = build_config(&home).await?;";
      Setup "let (client, mut commands, _events) = codex_app_server_client::Clo \
            udClient::channel(/*capacity*/ 1);";
      Setup "let mut server = AppServerSession::new( backend_id::BackendId::new \
            (), AppServerClient::Cloud(client), ThreadParamsMode::Cloud, );";
      Setup "let mut messages = Vec::new();";
      Check "for reply in [ Ok(Err(codex_app_server_protocol::JSONRPCErrorError \
             { code: -32603, message: \"workspace routing discovery timed out \
            \".into(...";
      Snapshot "insta::assert_snapshot!(messages.join(\"\\n\"), @\" account/read f \
            ailed: workspace routing discovery timed out (code -32603) account \
            /read tra...";
      Act "Ok(())" ]

(* src/lib_tests.rs:117 *)
let server_account_requirement_controls_login_screen () =
  scenario
    [ Check "for requires_openai_auth in [false, true] { let home = TempDir::ne \
            w()?; std::fs::write( home.path().join(\"config.toml\"), format!(  \
            r#\" mod...";
      Act "Ok(())" ]

(* src/lib_tests.rs:157 *)
let provider_setup_wizards_require_eligible_onboarding () =
  scenario
    [ Setup "let shared_endpoint = RemoteAppServerEndpoint::WebSocket { websock \
            et_url: \"ws://127.0.0.1:4500/\".to_string(), auth_token: None, };";
      Setup "let enabled = \"[features]\\nbedrock_setup_wizard = true\\ngcp_set \
            up_wizard = true\\ngateway_setup_wizard = true\\n\";";
      Setup "let wizards = [ Feature::BedrockSetupWizard, Feature::GcpSetupWiza \
            rd, Feature::GatewaySetupWizard, ];";
      Setup "let defaults = wizards.map(Feature::default_enabled);";
      Check "for (label, config_toml, login_status, target, expected) in [ ( \" \
            provider defaults\", \"\", LoginStatus::NotAuthenticated, AppServe \
            rTarget::...";
      Setup "let home = TempDir::new()?;";
      Act "std::fs::write(home.path().join(\"config.toml\"), enabled)?;";
      Setup "let requirements = home.path().join(\"requirements.toml\");";
      Act "std::fs::write(&requirements, \"model_provider = 'openai'\")?;";
      Setup "let config = ConfigBuilder::default() .codex_home(home.path().to_p \
            ath_buf()) .loader_overrides(LoaderOverrides { system_requirements \
            _path...";
      Check "assert!(!should_show_provider_setup_wizard( LoginStatus::NotAuthen \
            ticated, /*requires_openai_auth*/ true, &config, &AppServerTarget: \
            :Embe...";
      Act "Ok(())" ]

(* src/lib_tests.rs:320 *)
let write_session_rollout () =
  scenario
    [ Setup "let uuid = Uuid::new_v4();";
      Setup "let uuid_str = uuid.to_string();";
      Setup "let thread_id = ThreadId::from_string(&uuid_str)?;";
      Setup "let year = &filename_ts[0..4];";
      Setup "let month = &filename_ts[5..7];";
      Setup "let day = &filename_ts[8..10];";
      Setup "let rollout_path = codex_home .join(\"sessions\") .join(year) .joi \
            n(month) .join(day) .join(format!(\"rollout-{filename_ts}-{uuid_st \
            r}.jsonl...";
      Setup "let parent = rollout_path .parent() .ok_or_else(|| color_eyre::eyr \
            e::eyre!(\"rollout path is missing a parent directory\"))?;";
      Act "std::fs::create_dir_all(parent)?;";
      Setup "let session_meta = codex_protocol::protocol::SessionMeta { session \
            _id: thread_id.into(), id: thread_id, timestamp: meta_rfc3339.to_s \
            tring...";
      Setup "let session_meta = serde_json::to_value(codex_protocol::protocol:: \
            SessionMetaLine { meta: session_meta, git: None, })?;";
      Setup "let lines = [ serde_json::json!({ \"timestamp\": meta_rfc3339, \"t \
            ype\": \"session_meta\", \"payload\": session_meta, }) .to_string( \
            ), serde_json...";
      Act "std::fs::write(&rollout_path, lines.join(\"\\n\") + \"\\n\")?;";
      Setup "let updated_at = chrono::DateTime::parse_from_rfc3339(meta_rfc3339 \
            )?.with_timezone(&chrono::Utc);";
      Setup "let times = std::fs::FileTimes::new().set_modified(updated_at.into \
            ());";
      Act "std::fs::OpenOptions::new() .append(true) .open(rollout_path)? .se \
            t_times(times)?;";
      Act "Ok(thread_id)" ]

(* src/lib_tests.rs:401 *)
let startup_removes_legacy_tui_log_file () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let legacy_log_dir = temp_dir.path().join(\"log\");";
      Act "std::fs::create_dir_all(&legacy_log_dir)?;";
      Setup "let legacy_log = legacy_log_dir.join(TUI_LOG_FILE_NAME);";
      Act "std::fs::write(&legacy_log, \"legacy log\")?;";
      Act "remove_legacy_tui_log_file(temp_dir.path());";
      Check "assert!(!legacy_log.exists());";
      Act "Ok(())" ]

(* src/lib_tests.rs:415 *)
let startup_services_use_final_cloud_managed_http_policy () =
  scenario
    [ Check "for (configured_respect_system_proxy, managed_respect_system_proxy \
            ) in [(true, false), (false, true)] { let codex_home = TempDir::ne \
            w()?;...";
      Act "Ok(())" ]

(* src/lib_tests.rs:485 *)
let start_test_embedded_app_server () =
  scenario
    [ Act "start_embedded_app_server( Arg0DispatchPaths::default(), config, V \
            ec::new(), LoaderOverrides::default(), /*strict_config*/ false, Cl \
            oudCo..." ]

(* src/lib_tests.rs:504 *)
let startup_resume_rejects_guardian_thread () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let thread_id = write_session_rollout( temp_dir.path(), \"2025-01- \
            05T12-00-00\", \"2025-01-05T12:00:00Z\", \"Guardian review\", &con \
            fig.model_p...";
      Setup "let rollout_path = temp_dir .path() .join(\"sessions/2025/01/05\") \
             .join(format!(\"rollout-2025-01-05T12-00-00-{thread_id}.jsonl\")) \
            ;";
      Setup "let rollout = std::fs::read_to_string(&rollout_path)?;";
      Setup "let (meta, history) = rollout.split_once('\\n').expect(\"rollout h \
            as metadata\");";
      Setup "let mut meta: serde_json::Value = serde_json::from_str(meta)?;";
      Act "meta[\"payload\"][\"source\"] = serde_json::json!({\"subagent\": { \
            \"other\": \"guardian\"}});";
      Act "meta[\"payload\"][\"parent_thread_id\"] = serde_json::json!(\"0000 \
            0000-0000-0000-0000-000000000001\");";
      Act "std::fs::write(&rollout_path, format!(\"{meta}\\n{history}\"))?;";
      Setup "let mut app_server = start_app_server_for_picker( crate::backend_i \
            d::BackendId::new(), &config, &AppServerTarget::Embedded, Vec::new \
            (), L...";
      Check "let error = session_resume::validate_resume_target(&mut app_server \
            , thread_id) .await .expect_err(\"Guardian resume should be reject \
            ed\");";
      Snapshot "insta::assert_snapshot!(error.to_string(), @\" Cannot resume a Gua \
            rdian review thread. Resume its parent session instead: codex resu \
            me 000...";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/lib_tests.rs:547 *)
let startup_resume_and_fork_use_configured_or_explicit_cwd () =
  scenario
    [ Setup "let backend_id = crate::backend_id::BackendId::new();";
      Check "for (action, configured_mode, has_explicit_cwd, expected_directory \
            ) in [ (CwdPromptAction::Resume, \"current\", false, \"launch\"),  \
            (CwdPromp...";
      Act "Ok(())" ]

(* src/lib_tests.rs:678 *)
let startup_remote_current_cwd_without_override_is_rejected () =
  scenario
    [ Setup "let backend_id = crate::backend_id::BackendId::new();";
      Setup "let temp_dir = TempDir::new()?;";
      Act "std::fs::write( temp_dir.path().join(\"config.toml\"), \"[tui]\\nr \
            esume_cwd = \\\"current\\\"\\n\", )?;";
      Setup "let config = ConfigBuilder::default() .codex_home(temp_dir.path(). \
            to_path_buf()) .loader_overrides(LoaderOverrides::without_managed_ \
            confi...";
      Setup "let mut tui = tui::test_support::make_test_tui()?;";
      Check "let error = resolve_startup_resume_or_fork_cwd( backend_id, &mut t \
            ui, config.cwd.as_path(), &crate::test_support::client_settings(&c \
            onfig...";
      Check "assert_eq!( error.to_string(), \"`tui.resume_cwd = \\\"current\\\" \
            ` requires `--cd` when using a remote workspace\" );";
      Setup "let explicit = resolve_startup_resume_or_fork_cwd( backend_id, &mu \
            t tui, config.cwd.as_path(), &crate::test_support::client_settings \
            (&con...";
      Check "assert!( matches!(explicit, ResolveCwdOutcome::Continue(Some(cwd)) \
             if cwd == config.cwd.as_path()) );";
      Act "Ok(())" ]

(* src/lib_tests.rs:741 *)
let startup_session_cwd_without_metadata_is_rejected () =
  scenario
    [ Setup "let backend_id = crate::backend_id::BackendId::new();";
      Setup "let temp_dir = TempDir::new()?;";
      Act "std::fs::write( temp_dir.path().join(\"config.toml\"), \"[tui]\\nr \
            esume_cwd = \\\"session\\\"\\n\", )?;";
      Setup "let config = ConfigBuilder::default() .codex_home(temp_dir.path(). \
            to_path_buf()) .loader_overrides(LoaderOverrides::without_managed_ \
            confi...";
      Setup "let mut tui = tui::test_support::make_test_tui()?;";
      Check "let error = resolve_startup_resume_or_fork_cwd( backend_id, &mut t \
            ui, config.cwd.as_path(), &crate::test_support::client_settings(&c \
            onfig...";
      Check "assert_eq!( error.to_string(), \"failed to determine the working d \
            irectory recorded for the selected session\" );";
      Act "Ok(())" ]

(* src/lib_tests.rs:783 *)
let alternate_screen_respects_terminal_compatibility_and_overrides () =
  scenario
    [ Check "for prefer_inline_screen in [false, true] { for (mode, expected) i \
            n [ (AltScreenMode::Auto, !prefer_inline_screen), (AltScreenMode:: \
            Alway..." ]

(* src/lib_tests.rs:804 *)
let session_target_display_label_falls_back_to_thread_id () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let target = crate::resume_picker::SessionTarget { backend_id: cra \
            te::backend_id::BackendId::new(), path: None, thread_id, cwd: None \
            , his...";
      Check "assert_eq!(target.display_label(), format!(\"thread {thread_id}\") \
            );" ]

let all_scenarios =
  [ key_capture_serializes_modifier_order_for_config ();
    key_capture_serializes_special_keys ();
    key_capture_serializes_function_keys_through_f24 ();
    key_capture_serializes_c0_control_chars_as_ctrl_bindings ();
    key_capture_serializes_minus_as_named_key ();
    replacement_sets_single_binding ();
    replace_all_collapses_multi_binding_to_single ();
    add_alternate_grows_single_binding ();
    add_alternate_grows_default_multi_binding ();
    add_alternate_preserves_super_default_binding ();
    add_alternate_duplicate_is_noop ();
    replace_one_preserves_other_bindings ();
    replace_one_deduplicates_replacement ();
    replace_one_rejects_stale_old_key ();
    clear_removes_custom_binding ();
    replacement_rejects_unknown_action ();
    tui_startup_future_stays_bounded ();
    build_config ();
    cloud_startup_by_id_selects_the_unattached_thread ();
    startup_account_errors_preserve_typed_diagnostics ();
    server_account_requirement_controls_login_screen ();
    provider_setup_wizards_require_eligible_onboarding ();
    write_session_rollout ();
    startup_removes_legacy_tui_log_file ();
    startup_services_use_final_cloud_managed_http_policy ();
    start_test_embedded_app_server ();
    startup_resume_rejects_guardian_thread ();
    startup_resume_and_fork_use_configured_or_explicit_cwd ();
    startup_remote_current_cwd_without_override_is_rejected ();
    startup_session_cwd_without_metadata_is_rejected ();
    alternate_screen_respects_terminal_compatibility_and_overrides ();
    session_target_display_label_falls_back_to_thread_id () ]

(* ---- executable semantic pins ---- *)
(* Key-capture serialization (modifier order, special
   keys, F1..F24, C0 control chars as ctrl chords, minus
   as a named key), binding replacement edits, and the
   alternate-screen startup decision. *)
let key_capture_replacement_startup_pin =
  let module S = Codex_keymap_setup_capture_surface in
  let spec code modifiers =
    S.key_event_to_config_key_spec { S.code; S.modifiers }
  in
  let mods ctrl alt shift super_ =
    { S.ctrl; S.alt; S.shift; S.super_; other = false }
  in
  spec (S.Char 'K') (mods true true false true)
  = Ok "ctrl-alt-shift-super-k"
  && spec S.Page_down (mods false false true false)
     = Ok "shift-page-down"
  && spec S.Back_tab S.no_modifiers = Ok "shift-tab"
  && spec (S.F 24) S.no_modifiers = Ok "f24"
  && spec (S.F 25) S.no_modifiers
     = Error
         "Only function keys F1 through F24 can be stored in \
          `tui.keymap`."
  && spec (S.Char '\n') S.no_modifiers = Ok "ctrl-j"
  && spec (S.Char '\x15') S.no_modifiers = Ok "ctrl-u"
  && spec (S.Char '\x10') S.no_modifiers = Ok "ctrl-p"
  && spec (S.Char '-') S.no_modifiers = Ok "minus"
  && spec (S.Char '-') (mods false true false false) = Ok "alt-minus"
  && (let config =
        [ (("composer", "submit"), None);
          (("composer", "queue"), Some [ "tab" ]) ]
      in
      (match
         S.keymap_with_edit config
           ~current_bindings:[ "enter" ] ~context:"composer"
           ~action:"submit" ~key:"ctrl-enter"
           ~intent:S.Replace_all
       with
       | Ok (S.Updated (next, bindings, message)) ->
           bindings = [ "ctrl-enter" ]
           && message = "Remapped `composer.submit` to `ctrl-enter`."
           && S.binding_slot next "composer" "submit"
              = Some (Some [ "ctrl-enter" ])
       | _ -> false)
      && (match
            S.keymap_with_edit config
              ~current_bindings:[ "enter" ] ~context:"composer"
              ~action:"submit" ~key:"enter"
              ~intent:S.Add_alternate
          with
          | Ok (S.Unchanged message) ->
              message
              = "No change: `composer.submit` already uses `enter`."
          | _ -> false)
      && Result.is_error
           (S.keymap_with_bindings config "composer" "nope"
              [ "enter" ]))
  && Codex_terminal.determine_alt_screen_mode ~no_alt_screen:false
       Codex_terminal.Alt_auto ~prefer_inline_screen:false
  && not
       (Codex_terminal.determine_alt_screen_mode
          ~no_alt_screen:false Codex_terminal.Alt_auto
          ~prefer_inline_screen:true)
  && Codex_terminal.determine_alt_screen_mode ~no_alt_screen:false
       Codex_terminal.Alt_always ~prefer_inline_screen:true
  && not
       (Codex_terminal.determine_alt_screen_mode ~no_alt_screen:true
          Codex_terminal.Alt_always ~prefer_inline_screen:false)
