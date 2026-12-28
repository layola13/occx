(* codex multi agents named lookup oss checks: body transcription.
   Upstream: multi-agent, named-session lookup, npm registry and OSS provider picker tests
   at 52baeae (34 declarations), as ordered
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

(* ---- src/multi_agents.rs ---- *)

(* src/multi_agents.rs:719 *)
let interacted_sub_agent_activity_does_not_change_liveness () =
  scenario
    [ Setup "let item = ThreadItemPayload::SubAgentActivity";
      Act "model: None, reasoning_effort: None, id: \"activity-1\".to_str \
       ing(), kind: SubAgentActivityKind::Interacted, agent_th...";
      Check "assert_eq!(sub_agent_activity_display(&item), None);" ]

(* src/multi_agents.rs:733 *)
let completed_sub_agent_activity_stops_running_liveness () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let item = ThreadItemPayload::SubAgentActivity";
      Act "model: None, reasoning_effort: None, id: \"activity-1\".to_str \
       ing(), kind: SubAgentActivityKind::Completed, agent_thr...";
      Check "assert_eq!( sub_agent_activity_display(&item), Some(SubAgentAc \
       tivityDisplay { thread_id, agent_path: \"/root/child\"...." ]

(* src/multi_agents.rs:755 *)
let collab_events_snapshot () =
  scenario
    [ Setup "let sender_thread_id = ThreadId::from_string(\"00000000-0000-0 \
       000-0000-000000000001\") .expect(\"valid sender thread i...";
      Setup "let robie_id = ThreadId::from_string(\"00000000-0000-0000-0000 \
       -000000000002\") .expect(\"valid robie thread id\");";
      Setup "let bob_id = ThreadId::from_string(\"00000000-0000-0000-0000-0 \
       00000000003\") .expect(\"valid bob thread id\");";
      Setup "let spawn = tool_call_history_cell( &ThreadItemPayload::Collab \
       AgentToolCall { id: \"call-spawn\".to_string(), tool: C...";
      Setup "let send = tool_call_history_cell( &ThreadItemPayload::CollabA \
       gentToolCall { id: \"call-send\".to_string(), tool: Col...";
      Check "assert_eq!(targets, vec![(Some(robie_id), None), (Some(bob_id) \
       , None)]);";
      Snapshot "assert_snapshot!(\"collab_agent_transcript\", snapshot);" ]

(* src/multi_agents.rs:939 *)
let agent_shortcut_matches_option_arrow_word_motion_fallbacks_only_when_allowed () =
  scenario
    [ Check "assert!(previous_agent_shortcut_matches( KeyEvent::new(KeyCode \
       ::Left, KeyModifiers::ALT), false, ));";
      Check "assert!(next_agent_shortcut_matches( KeyEvent::new(KeyCode::Ri \
       ght, KeyModifiers::ALT), false, ));";
      Check "assert!(previous_agent_shortcut_matches( KeyEvent::new(KeyCode \
       ::Char('b'), KeyModifiers::ALT), true, ));";
      Check "assert!(next_agent_shortcut_matches( KeyEvent::new(KeyCode::Ch \
       ar('f'), KeyModifiers::ALT), true, ));";
      Check "assert!(!previous_agent_shortcut_matches( KeyEvent::new(KeyCod \
       e::Char('b'), KeyModifiers::ALT), false, ));";
      Check "assert!(!next_agent_shortcut_matches( KeyEvent::new(KeyCode::C \
       har('f'), KeyModifiers::ALT), false, ));" ]

(* src/multi_agents.rs:968 *)
let agent_shortcut_matches_option_arrows_only () =
  scenario
    [ Check "assert!(previous_agent_shortcut_matches( KeyEvent::new(KeyCode \
       ::Left, crossterm::event::KeyModifiers::ALT,), false ));";
      Check "assert!(next_agent_shortcut_matches( KeyEvent::new(KeyCode::Ri \
       ght, crossterm::event::KeyModifiers::ALT,), false ));";
      Check "assert!(!previous_agent_shortcut_matches( KeyEvent::new(KeyCod \
       e::Char('b'), crossterm::event::KeyModifiers::ALT,), ...";
      Check "assert!(!next_agent_shortcut_matches( KeyEvent::new(KeyCode::C \
       har('f'), crossterm::event::KeyModifiers::ALT,), fals..." ]

(* src/multi_agents.rs:988 *)
let title_styles_nickname_and_role () =
  scenario
    [ Setup "let sender_thread_id = ThreadId::from_string(\"00000000-0000-0 \
       000-0000-000000000001\") .expect(\"valid sender thread i...";
      Setup "let robie_id = ThreadId::from_string(\"00000000-0000-0000-0000 \
       -000000000002\") .expect(\"valid robie thread id\");";
      Check "assert_eq!(title.spans[2].content.as_ref(), \"Robie\");";
      Check "assert_eq!(title.spans[2].style.fg, Some(accent_color()));";
      Check "assert!(title.spans[2].style.add_modifier.contains(Modifier::B \
       OLD));";
      Check "assert_eq!(title.spans[4].content.as_ref(), \"[explorer]\");";
      Check "assert_eq!(title.spans[4].style.fg, None);" ]

(* src/multi_agents.rs:1026 *)
let collab_resume_interrupted_snapshot () =
  scenario
    [ Act "use CollabAgentToolCallStatus::Completed;";
      Act "use CollabAgentToolCallStatus::Failed;";
      Setup "let cell = resume_cell(Completed, CollabAgentStatus::Interrupt \
       ed);";
      Snapshot "assert_snapshot!(\"collab_resume_interrupted\", cell_to_text(& \
       cell));";
      Setup "let missing = resume_cell(Failed, CollabAgentStatus::NotFound) \
       ;";
      Check "assert_eq!(missing.tool_call_labels(), [\"Failed to resume age \
       nt\"]);" ]

(* src/multi_agents.rs:1035 *)
let resume_cell () =
  scenario
    [ Setup "let sender_thread_id = ThreadId::from_string(\"00000000-0000-0 \
       000-0000-000000000001\") .expect(\"valid sender thread i...";
      Setup "let robie_id = ThreadId::from_string(\"00000000-0000-0000-0000 \
       -000000000002\") .expect(\"valid robie thread id\");";
      Act "tool_call_history_cell( &ThreadItemPayload::CollabAgentToolCal \
       l { id: \"call-resume\".to_string(), tool: CollabAgentT..." ]

(* src/multi_agents.rs:1072 *)
let metadata_for () =
  scenario
    [ Act "if thread_id == robie_id";
      Act "AgentMetadata";
      Act "agent_nickname: Some(\"Robie\".to_string()), agent_role: Some( \
       \"explorer\".to_string()),";
      Act "else if thread_id == bob_id";
      Act "AgentMetadata";
      Act "agent_nickname: Some(\"Bob\".to_string()), agent_role: Some(\" \
       worker\".to_string()),";
      Act "AgentMetadata::default()" ]

(* src/multi_agents.rs:1088 *)
let cell_to_text () =
  scenario
    [ Act "cell.display_lines( 200) .iter() .map(line_to_text) .collect:: \
       <Vec<_>>() .join(\"\\n\")" ]

(* src/multi_agents.rs:1096 *)
let line_to_text () =
  scenario
    [ Act "line.spans .iter() .map(|span| span.content.as_ref()) .collect \
       ::<Vec<_>>() .join(\"\")" ]

(* ---- src/named_session_lookup_tests.rs ---- *)

(* src/named_session_lookup_tests.rs:32 *)
let build_config () =
  scenario
    [ Act "ConfigBuilder::default() .codex_home(temp_dir.path().to_path_b \
       uf()) .build() .await" ]

(* src/named_session_lookup_tests.rs:39 *)
let state_runtime () =
  scenario
    [ Setup "let runtime = codex_state::StateRuntime::init( codex_state::Sq \
       liteConfig::new_for_testing(config.codex_home.as_path...";
      Act "runtime .mark_backfill_complete( None) .await .map_err(std::io \
       ::Error::other)?;";
      Act "Ok(runtime)" ]

(* src/named_session_lookup_tests.rs:53 *)
let lookup_name () =
  scenario
    [ Setup "let mut app_server = AppServerSession::new( crate::backend_id: \
       :BackendId::new(), codex_app_server_client::AppServer...";
      Setup "let target = lookup( &mut app_server, config.codex_home.as_pat \
       h(), name, collections, &[resume_source_kinds( false)...";
      Act "app_server.shutdown().await?;";
      Act "Ok(target)" ]

(* src/named_session_lookup_tests.rs:81 *)
let upsert_thread () =
  scenario
    [ Act "runtime .upsert_thread(&metadata) .await .map_err(std::io::Err \
       or::other)" ]

(* src/named_session_lookup_tests.rs:91 *)
let thread_metadata () =
  scenario
    [ Setup "let created_at = chrono::DateTime::parse_from_rfc3339(\"2025-0 \
       2-01T10:00:00Z\") .expect(\"timestamp should parse\") .wi...";
      Setup "let builder = ThreadMetadataBuilder::new( thread_id, rollout_p \
       ath, created_at, serde_json::from_value(serde_json::j...";
      Setup "let mut metadata = builder.build(config.model_provider_id.as_s \
       tr());";
      Act "metadata.title = title.to_string();";
      Act "metadata.first_user_message = Some(\"preview text\".to_string( \
       ));";
      Act "metadata.preview = metadata.first_user_message.clone();";
      Act "metadata" ]

(* src/named_session_lookup_tests.rs:115 *)
let write_rollout () =
  scenario
    [ Setup "let rollout_path = config .codex_home .join(\"sessions/2025/02 \
       /01\") .join(format!(\"rollout-2025-02-01T10-00-00-{thre...";
      Act "std::fs::create_dir_all(rollout_path.parent().expect(\"rollout \
        parent\"))?;";
      Setup "let session_meta = SessionMetaLine";
      Act "meta: SessionMeta";
      Act "session_id: thread_id.into(), id: thread_id, timestamp: timest \
       amp.to_string(), cwd: config.codex_home.join(\"project...";
      Act ", git: None,";
      Setup "let lines = [ serde_json::json!({ \"timestamp\": timestamp, \" \
       type\": \"session_meta\", \"payload\": session_meta, }), serd. \
       .." ]

(* src/named_session_lookup_tests.rs:181 *)
let resolves_name_and_preview_from_server_list () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let runtime = state_runtime(&config).await?;";
      Setup "let named_id = ThreadId::new();";
      Setup "let named_path = write_rollout( &config, named_id, \"2025-02-0 \
       1T10:00:00Z\", \"preview text\", SessionSource::Cli, Thre...";
      Act "upsert_thread( &runtime, thread_metadata(&config, named_id, na \
       med_path, \"saved-session\"), ) .await?;";
      Check "assert_eq!( ( named.map(|thread| thread.id), preview.map(|thre \
       ad| thread.id), switched_provider.map(|thread| thread..." ]

(* src/named_session_lookup_tests.rs:280 *)
let paginated_exec_names_require_agreement_with_the_index () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let runtime = state_runtime(&config).await?;";
      Setup "let id = ThreadId::new();";
      Check "assert_eq!( resolve(\"later-prompt\").await.unwrap_err().to_st \
       ring(), expected );";
      Check "assert_eq!(resolve(name).await.unwrap_err().to_string(), expec \
       ted);";
      Check "assert_eq!( resolve(\"later-prompt\").await?.map(|thread| thre \
       ad.id), Some(id.to_string()) );" ]

(* src/named_session_lookup_tests.rs:337 *)
let rejects_duplicate_labels_across_server_pages () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let runtime = state_runtime(&config).await?;";
      Setup "let mut relevant_ids = Vec::new();";
      Act "for index in 0..102";
      Check "assert_eq!( error.to_string(), format!( \"Multiple sessions ma \
       tch 'same-label' (including {} and {}); use a session ...";
      Check "assert_eq!( unique.map(|thread| thread.id), Some(relevant_ids[ \
       1].to_string()) );" ]

(* src/named_session_lookup_tests.rs:410 *)
let skips_stale_listed_thread_before_valid_label () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let runtime = state_runtime(&config).await?;";
      Setup "let stale_id = ThreadId::new();";
      Setup "let stale_path = write_rollout( &config, stale_id, \"2025-02-0 \
       1T10:00:00Z\", \"same-label\", SessionSource::Cli, Thread...";
      Act "upsert_thread( &runtime, thread_metadata(&config, stale_id, st \
       ale_path.clone(), \"same-label\"), ) .await?;";
      Check "assert_eq!(found.map(|thread| thread.id), Some(valid_id.to_str \
       ing()));" ]

(* src/named_session_lookup_tests.rs:480 *)
let verifies_name_uniqueness_across_server_pages () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = build_config(&temp_dir).await?;";
      Setup "let runtime = state_runtime(&config).await?;";
      Check "assert!(matches!( target .unwrap_err() .downcast_ref::<super:: \
       AmbiguousSessionName>(), Some(super::AmbiguousSession...";
      Check "assert_eq!(target?.unwrap().thread_id, thread_id);";
      Check "assert_eq!( found .expect_err(\"timestamp-only cursors cannot  \
       prove uniqueness\") .to_string(), format!( \"Cannot veri...";
      Check "assert_eq!(found?, Some(listed.clone()));" ]

(* ---- src/npm_registry.rs ---- *)

(* src/npm_registry.rs:75 *)
let version_json () =
  scenario
    [ Act "serde_json::json!({ \"dist\": { \"integrity\": format!(\"sha51 \
       2-{version}\"), \"tarball\": format!(\"https://registry.npmjs. \
       ..." ]

(* src/npm_registry.rs:84 *)
let package_info () =
  scenario
    [ Setup "let mut versions = serde_json::Map::new();";
      Act "versions.insert(github_latest.to_string(), version_json(github \
       _latest));";
      Act "serde_json::from_value(serde_json::json!({ \"dist-tags\": { \" \
       latest\": npm_latest }, \"versions\": serde_json::Value::Ob..." ]

(* src/npm_registry.rs:96 *)
let ready_version_requires_latest_dist_tag_and_root_dist () =
  scenario
    [ Setup "let latest = \"1.2.3\";";
      Setup "let package_info = package_info(latest, latest);";
      Act "ensure_version_ready(&package_info, latest).expect(\"npm packa \
       ge is ready\");" ]

(* src/npm_registry.rs:104 *)
let ready_version_rejects_stale_latest_dist_tag () =
  scenario
    [ Setup "let package_info = package_info(\"1.2.3\", \"1.2.2\");";
      Setup "let err = ensure_version_ready(&package_info, \"1.2.3\") .expe \
       ct_err(\"npm latest dist-tag must match GitHub latest\");";
      Check "assert!( err.to_string().contains(\"latest dist-tag\"), \"erro \
       r should name stale latest dist-tag: {err}\" );" ]

(* src/npm_registry.rs:116 *)
let ready_version_rejects_missing_root_dist () =
  scenario
    [ Setup "let package_info: NpmPackageInfo = serde_json::from_value(serd \
       e_json::json!({ \"dist-tags\": { \"latest\": \"1.2.3\" }, \".. \
       .";
      Setup "let err = ensure_version_ready(&package_info, \"1.2.3\") .expe \
       ct_err(\"root package must have dist metadata\");";
      Check "assert!( err.to_string().contains(\"missing dist metadata\"),  \
       \"error should name missing dist metadata: {err}\" );" ]

(* ---- src/oss_selection.rs ---- *)

(* src/oss_selection.rs:399 *)
let ctrl_h_l_move_provider_selection () =
  scenario
    [ Setup "let mut widget = OssSelectionWidget::new(ProviderStatus::Unkno \
       wn, ProviderStatus::Unknown);";
      Check "assert_eq!(widget.selected_option, 0);";
      Act "widget.handle_key_event(KeyEvent::new(KeyCode::Char('l'), KeyM \
       odifiers::CONTROL));";
      Check "assert_eq!(widget.selected_option, 1);";
      Act "widget.handle_key_event(KeyEvent::new(KeyCode::Char('h'), KeyM \
       odifiers::CONTROL));";
      Check "assert_eq!(widget.selected_option, 0);" ]

(* src/oss_selection.rs:410 *)
let localhost_probe_succeeds_with_invalid_inherited_ca_bundle () =
  scenario
    [ Act "const CHILD_ENV: &str = \"CODEX_OSS_SELECTION_INVALID_CA_TEST_ \
       CHILD\";";
      Act "if std::env::var_os(CHILD_ENV).is_none()";
      Setup "let temp_dir = tempfile::tempdir().expect(\"temporary director \
       y should be created\");";
      Setup "let invalid_ca_path = temp_dir.path().join(\"invalid-ca.pem\") \
       ;";
      Act "std::fs::write(&invalid_ca_path, \"not a PEM certificate\") .e \
       xpect(\"invalid CA fixture should be written\");";
      Check "assert!( output.status.success(), \"localhost probe failed wit \
       h invalid {ca_env}\\nstdout:\\n{}\\nstderr:\\n{}\", String:...";
      Check "assert!( check_port_status(&client, server.address().port()) . \
       await .expect(\"localhost provider probe should comple..." ]

(* src/oss_selection.rs:411 *)
let child_env_const =
  "const CHILD_ENV: &str = \"CODEX_OSS_SELECTION_INVALID_CA_TEST_ \
   CHILD\""

(* src/oss_selection.rs:462 *)
let presentation_tests_decl =
  "mod presentation_tests;"

(* ---- src/oss_selection_tests.rs ---- *)

(* src/oss_selection_tests.rs:9 *)
let provider_picker_snapshots () =
  scenario
    [ Act "for (name, lmstudio, ollama, width, height, selected) in [ (  \
       \"oss_providers_stopped\", ProviderStatus::NotRunning, P...";
      Setup "let mut widget = OssSelectionWidget::new(lmstudio, ollama);";
      Act "widget.selected_option = selected;";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(width, heig \
       ht)).expect(\"terminal\");";
      Act "terminal .draw(|frame| frame.render_widget_ref(&widget, frame. \
       area())) .expect(\"draw\");";
      Snapshot "insta::assert_snapshot!(name, terminal.backend());" ]

(* src/oss_selection_tests.rs:55 *)
let navigation_wraps_without_confirming () =
  scenario
    [ Act "for event in [ KeyEvent::new(KeyCode::Up, KeyModifiers::NONE), \
        KeyEvent::new(KeyCode::Down, KeyModifiers::NONE), Ke...";
      Setup "let mut widget = OssSelectionWidget::new(ProviderStatus::Runni \
       ng, ProviderStatus::Running);";
      Check "assert_eq!(widget.handle_key_event(event), None);";
      Check "assert_eq!((widget.selected_option, widget.is_complete()), (1, \
        false));";
      Check "assert_eq!(widget.handle_key_event(event), None);";
      Check "assert_eq!((widget.selected_option, widget.is_complete()), (0, \
        false));" ]

(* src/oss_selection_tests.rs:71 *)
let shortcuts_select_the_provider_even_when_unavailable () =
  scenario
    [ Act "for (key, provider) in [ ('1', LMSTUDIO_OSS_PROVIDER_ID), ('2' \
       , OLLAMA_OSS_PROVIDER_ID), ]";
      Setup "let mut widget = OssSelectionWidget::new(ProviderStatus::NotRu \
       nning, ProviderStatus::NotRunning);";
      Check "assert_eq!( widget.handle_key_event(KeyEvent::new(KeyCode::Cha \
       r(key), KeyModifiers::NONE)), Some(provider.to_string...";
      Check "assert!(widget.is_complete());" ]

let all_scenarios =
  [ interacted_sub_agent_activity_does_not_change_liveness ();
    completed_sub_agent_activity_stops_running_liveness ();
    collab_events_snapshot ();
    agent_shortcut_matches_option_arrow_word_motion_fallbacks_only_when_allowed ();
    agent_shortcut_matches_option_arrows_only ();
    title_styles_nickname_and_role ();
    collab_resume_interrupted_snapshot ();
    resume_cell ();
    metadata_for ();
    cell_to_text ();
    line_to_text ();
    build_config ();
    state_runtime ();
    lookup_name ();
    upsert_thread ();
    thread_metadata ();
    write_rollout ();
    resolves_name_and_preview_from_server_list ();
    paginated_exec_names_require_agreement_with_the_index ();
    rejects_duplicate_labels_across_server_pages ();
    skips_stale_listed_thread_before_valid_label ();
    verifies_name_uniqueness_across_server_pages ();
    version_json ();
    package_info ();
    ready_version_requires_latest_dist_tag_and_root_dist ();
    ready_version_rejects_stale_latest_dist_tag ();
    ready_version_rejects_missing_root_dist ();
    ctrl_h_l_move_provider_selection ();
    localhost_probe_succeeds_with_invalid_inherited_ca_bundle ();
    provider_picker_snapshots ();
    navigation_wraps_without_confirming ();
    shortcuts_select_the_provider_even_when_unavailable () ]

(* ---- executable semantic pins ---- *)
(* Multi-agent shortcuts and liveness, npm readiness,
   and the OSS provider picker key handling (wrap
   without confirming, shortcuts select even when
   unavailable, ctrl-h/ctrl-l move, Press only). *)
let multi_agents_named_lookup_oss_pin =
  let module A = Codex_app_agent_navigation_workspace in
  let module K = Codex_key in
  let alt code = { K.code; K.modifiers = K.alt } in
  A.previous_agent_shortcut_matches ~macos:false
    ~allow_word_motion_fallback:false ~kind:`Press
    (alt K.Left)
  && A.next_agent_shortcut_matches ~macos:false
       ~allow_word_motion_fallback:false ~kind:`Press
       (alt K.Right)
  && not
       (A.previous_agent_shortcut_matches ~macos:false
          ~allow_word_motion_fallback:true ~kind:`Press
          (alt (K.Char 'b')))
  && A.previous_agent_shortcut_matches ~macos:true
       ~allow_word_motion_fallback:true ~kind:`Press
       (alt (K.Char 'b'))
  && not
       (A.previous_agent_shortcut_matches ~macos:true
          ~allow_word_motion_fallback:false ~kind:`Press
          (alt (K.Char 'b')))
  && not
       (A.next_agent_shortcut_matches ~macos:true
          ~allow_word_motion_fallback:true ~kind:`Release
          (alt K.Right))
  && A.sub_agent_activity_display
       ~kind:A.Activity_interacted
       ~agent_thread_id:"00000000-0000-0000-0000-000000000002"
       ~agent_path:"/root/child"
     = None
  && (match
        A.sub_agent_activity_display ~kind:A.Activity_completed
          ~agent_thread_id:"00000000-0000-0000-0000-000000000002"
          ~agent_path:"/root/child"
      with
      | Some d -> not d.A.activity_is_running_hint
      | None -> false)
  && (match
        A.sub_agent_activity_display ~kind:A.Activity_started
          ~agent_thread_id:"{00000000-0000-0000-0000-000000000002}"
          ~agent_path:"/root/child"
      with
      | Some d ->
          d.A.activity_is_running_hint
          && d.A.activity_thread_id
             = "00000000-0000-0000-0000-000000000002"
      | None -> false)
  && A.sub_agent_activity_display ~kind:A.Activity_started
       ~agent_thread_id:"not-a-uuid" ~agent_path:"/root/child"
     = None
  && (let module N =
        Codex_gitdiff_npm_renderable_screenreader_inventory_sleep_surface
      in
      let info latest =
        { N.npi_dist_tags = [ ("latest", latest) ];
          N.npi_versions =
            [ ( "1.2.3",
                { N.npvi_dist =
                    Some
                      { N.npd_tarball = Some "https://x.tgz";
                        N.npd_integrity = Some "sha512-x" } } )
            ] }
      in
      N.ensure_version_ready (info "1.2.3") " 1.2.3 " = Ok ()
      && Result.is_error (N.ensure_version_ready (info "1.2.2") "1.2.3")
      && Result.is_error
           (N.ensure_version_ready
              { N.npi_dist_tags = [ ("latest", "1.2.3") ];
                N.npi_versions =
                  [ ("1.2.3", { N.npvi_dist = None }) ] }
              "1.2.3"))
  && (let module O =
        Codex_named_session_osc_gateway_oss_projectless_surface
      in
      let press state code modifiers =
        O.oss_handle_key_event state ~kind:`Press
          { K.code; K.modifiers }
      in
      let state = O.oss_selection_new () in
      press state (K.Char 'l') K.ctrl = None
      && state.O.oss_selected_option = 1
      && press state (K.Char 'h') K.ctrl = None
      && state.O.oss_selected_option = 0
      && press state K.Up K.no_mods = None
      && state.O.oss_selected_option = 1
      && not (O.oss_is_complete state)
      && (let state = O.oss_selection_new () in
          press state (K.Char '2') K.no_mods = Some "ollama"
          && O.oss_is_complete state)
      && (let state = O.oss_selection_new () in
          O.oss_handle_key_event state ~kind:`Release
            { K.code = K.Char '2'; K.modifiers = K.no_mods }
          = None
          && not (O.oss_is_complete state))
      && (let state = O.oss_selection_new () in
          press state K.Esc K.no_mods = Some "lmstudio"))
