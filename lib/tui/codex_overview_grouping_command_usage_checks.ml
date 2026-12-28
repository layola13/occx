(* codex overview grouping command usage checks: body transcription.
   Upstream: agents-overview grouping, command center, rename and usage tests
   at 52baeae (40 declarations), as ordered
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

(* ---- src/app/agents_overview_tests.rs ---- *)

(* src/app/agents_overview_tests.rs:2203 *)
let agents_overview_reasoning_uses_existing_events_and_expires_with_attachment () =
  scenario
    [ Setup "let mut app = make_test_app_with_chat().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "thread.preview.clear();";
      Act "app.threads .overview .threads .insert(thread_id, Some(thread. \
      clone()));";
      Snapshot "insta::with_settings!({snapshot_path => \"../snapshots\"}, { i \
      nsta::assert_snapshot!(\"agents_overview_live_activit...";
      Check "assert!(app.agents_overview.active_refresh.is_none());";
      Check "assert!( details .lines .iter() .any(|line| line.to_string().c \
      ontains(\"Checking cold-start regressions\")) );";
      Check "assert_eq!((details.lines, details.last_message), (Vec::new(), \
       None));" ]

(* src/app/agents_overview_tests.rs:2313 *)
let worktrees_overview_groups_by_project_or_directory () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels( \
      ).await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Setup "let root = tempfile::tempdir().unwrap();";
      Act "std::fs::create_dir_all(&admin).unwrap();";
      Check "for (heading, _) in &directory_headings[..2] { assert!(initial \
      .contains(&format!(\"{heading} 2\")), \"{initial}\"); ...";
      Check "assert_eq!(app.overview_selected_thread_id(), Some(selected));";
      Check "for (heading, _) in &directory_headings[..2] { assert!( direct \
      ory_popup.contains(&format!(\"{heading} 2\")), \"{dir...";
      Snapshot "insta::with_settings!({snapshot_path => \"../snapshots\"}, { i \
      nsta::assert_snapshot!( \"agents_overview_worktree_gr..." ]

(* src/app/agents_overview_tests.rs:2468 *)
let overview_directory_group_keys_normalize_aliases () =
  scenario
    [ Act "use super::super::agents_overview_view::directory_group_key;";
      Setup "let root = tempfile::tempdir().unwrap();";
      Setup "let checkout = root.path().join(\"checkout\");";
      Act "std::fs::create_dir(&checkout).unwrap();";
      Check "assert_eq!( directory_group_key(&checkout, true), directory_gr \
      oup_key(&alias, true), );";
      Check "assert_eq!(directory_group_key(&alias, worktrees_enabled), ali \
      as);" ]

(* src/app/agents_overview_tests.rs:2486 *)
let overview_model_grouping_shows_details_and_preserves_selection () =
  scenario
    [ Setup "let mut app = make_test_app_with_chat().await;";
      Setup "let threads = [ (\"Older task\", Some(\"model-a\"), 1), (\"Oth \
      er model\", Some(\"model-b\"), 2), (\"Recent task\", Some(\"m. \
      ..";
      Check "for _ in 0..3 { view.handle_key_event(KeyEvent::new(KeyCode::C \
      har('g'), KeyModifiers::CONTROL)); } assert_eq!( a...";
      Check "assert_eq!( view.rows[view.selected_index().unwrap()].thread_i \
      d, selected );";
      Check "for (key, expected) in [ (KeyCode::Up, 3), (KeyCode::Down, 1), \
       (KeyCode::Down, 2), (KeyCode::Down, 4), ] { view....";
      Snapshot "insta::assert_snapshot!( \"agents_overview_model_grouping\", r \
      ender_bottom_popup(&app.chat_widget, 100) .replace(&..." ]

(* src/app/agents_overview_tests.rs:2543 *)
let shared_overview_shows_only_root_sessions () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let first_root = ThreadId::from_string(\"00000000-0000-0000-00 \
      00-000000000101\").unwrap();";
      Act "attach_thread(&mut app, first_root);";
      Act "app.bind_task_root(first_root);";
      Check "assert_eq!( state.lock().unwrap().grouping, AgentsOverviewGrou \
      ping::Project );";
      Check "assert!(action_view.handle_paste(\"Repair authentication\".int \
      o()));";
      Check "assert!(matches!( event_rx.try_recv(), Ok(AppEvent::SearchAgen \
      tsOverview(..)) ));";
      Check "assert!( matches!(event_rx.try_recv(), Ok(AppEvent::SelectAgen \
      tsOverviewThread { thread_id }) if thread_id == se..." ]

(* src/app/agents_overview_tests.rs:2732 *)
let filtered_dashboard_actions_use_configured_shortcuts () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.chat_widget.toggle_vim_mode_and_notify();";
      Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.agents.search = Some(KeybindingsSpec::One(KeybindingSpe \
      c(\"f6\".to_string())));";
      Check "assert!(event_rx.try_recv().is_err());";
      Check "for (key, expected) in [('v', second), ('k', first), ('j', fir \
      st)] { view.handle_key_event(KeyCode::Char(key).in...";
      Check "assert!(view.handle_paste(\"Second task\".to_string()));";
      Check "assert!(matches!( event_rx.try_recv(), Ok(AppEvent::SearchAgen \
      tsOverview(..)) ));" ]

(* src/app/agents_overview_tests.rs:2822 *)
let failed_root_switch_keeps_background_requests_on_the_active_session () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.local_settings.tui.close_command_center_on_chat_switch = t \
      rue;";
      Setup "let mut app_server = crate::start_embedded_app_server_for_pick \
      er(app.chat_widget.config_ref()).await?;";
      Act "app.bind_task_root(ThreadId::new());";
      Check "assert!(app.agents_overview.workspace.is_open());";
      Check "assert!(app.workspace_center_owns_input());";
      Check "assert!(app.threads.overview.dispatched_requests.is_empty());" ]

(* src/app/agents_overview_tests.rs:2852 *)
let root_switch_preserves_vim_line_yank () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Act "trust_fixture_folders(&mut app);";
      Act "std::fs::write( app.local_settings.user_config_path.as_path(), \
       \"[tui]\\nresume_cwd = \\\"session\\\"\\n\", )?;";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server \
      _for_picker( app.chat_widget.config_ref(), )) .awa...";
      Check "for code in [KeyCode::Esc, KeyCode::Char('d'), KeyCode::Char(' \
      d')] { app.chat_widget .handle_key_event(KeyEvent:...";
      Check "assert_eq!(app.current_displayed_thread_id(), Some(target_thre \
      ad_id));";
      Check "assert!(app.agents_overview.workspace.is_open());";
      Check "assert!(!app.workspace_center_owns_input());" ]

(* src/app/agents_overview_tests.rs:2917 *)
let new_session_highlights_the_pending_task_until_the_real_row_is_ready () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Act "trust_fixture_folders(&mut app);";
      Act "app.local_settings.tui.animations = false;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui_with_siz \
      e(Size::new( 100, 24, ))?;";
      Check "assert_eq!(app.overview_selected_thread_id(), Some(previous_id \
      ));";
      Snapshot "insta::assert_snapshot!(task_lines(&tui), @\"› ○ Previous task \
      \");";
      Check "assert_eq!(app.overview_selected_thread_id(), Some(previous_id \
      ));";
      Check "assert!(chat.contains(tui.terminal.last_known_cursor_pos));" ]

(* src/app/agents_overview_tests.rs:3103 *)
let blank_release_rechecks_foreground_and_pins_after_a_slow_reply () =
  scenario
    [ Act "use crate::app::backend_sessions::BackendSessions;";
      Setup "let mut app = make_test_app().await;";
      Setup "let owner = BackendId::new();";
      Act "app.bind_test_backend(owner);";
      Check "for id in [pinned, reopened] { assert!(app.backend_registry.ob \
      serve(owner, id)); app.threads.overview.threads.in...";
      Check "assert!(app.threads.overview.pending_blank_releases.is_empty() \
      );";
      Check "assert_eq!( app.threads.overview.threads, HashMap::from([(pinn \
      ed, None), (reopened, None)]) );" ]

(* src/app/agents_overview_tests.rs:3134 *)
let root_switch_loads_local_preferences_from_disk () =
  scenario
    [ Act "use crate::app::owned_transcript::tests::mouse;";
      Act "use crate::app::test_support::side_frame;";
      Setup "let (mut app, mut events, _ops) = Box::pin(make_test_app_with_ \
      channels()).await;";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server \
      _for_picker( app.chat_widget.config_ref(), )) .awa...";
      Check "assert!(!app.agents_overview.workspace.is_open());";
      Check "assert_eq!(app.current_displayed_thread_id(), Some(target_thre \
      ad_id));";
      Check "assert_eq!(app.local_settings, expected);";
      Check "assert_eq!(app.chat_widget.local_settings, expected);" ]

(* src/app/agents_overview_tests.rs:3298 *)
let root_switch_preserves_idle_root_with_running_subagent () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "trust_fixture_folders(&mut app);";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server \
      _for_picker( app.chat_widget.config_ref(), )) .awa...";
      Act "app.enqueue_primary_thread_session(previous.session, previous. \
      turns) .await?;";
      Check "assert!( app.threads .overview .dispatched_requests .contains_ \
      key(&idle_child_id) );";
      Check "assert!(app.threads.overview.dispatched_requests[&idle_child_i \
      d].is_empty());";
      Check "assert_eq!(response.status, ThreadUnsubscribeStatus::Unsubscri \
      bed);" ]

(* src/app/agents_overview_tests.rs:3379 *)
let overview_resumes_without_reapplying_launch_permissions () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Act "trust_fixture_folders(&mut app);";
      Act "std::fs::write( app.config.codex_home.join(\"config.toml\"),  \
      \"[tui]\\nresume_cwd = \\\"session\\\"\\n\", )?;";
      Setup "let mut server_config = app.config.clone();";
      Check "for thread_id in thread_ids { app.runtime_approvals_reviewer_o \
      verride = Some(ApprovalsReviewer::AutoReview); app..." ]

(* src/app/agents_overview_tests.rs:3471 *)
let overview_cold_resume_honors_working_directory_selection () =
  scenario
    [ Snapshot "for (mode, cli_cwd, runtime_cwd) in [ (\"current\", false, fal \
      se), (\"session\", true, false), (\"session\", true, tru..." ]

(* src/app/agents_overview_tests.rs:3574 *)
let restored_server_permission_profile_survives_cd_without_turn_override () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let destination = app.config.codex_home.join(\"destination\");";
      Act "std::fs::create_dir(&destination)?;";
      Act "crate::legacy_core::config::set_project_trust_level( app.confi \
      g.codex_home.as_path(), &destination, codex_protoc...";
      Check "assert_eq!( app.chat_widget .config_ref() .permissions .effect \
      ive_permission_profile(), PermissionProfile::read_...";
      Check "assert_eq!( app.runtime_permission_profile_override .as_ref()  \
      .map(|profile| profile.turn_override), Some(Runtim...";
      Check "assert_eq!( App::turn_permissions_override_from_config( app.ch \
      at_widget.config_ref(), None, app.runtime_permissi...";
      Check "assert_eq!(app.chat_widget.config_ref().cwd, destination);" ]

(* src/app/agents_overview_tests.rs:3647 *)
let cancelling_resume_picker_preserves_command_center_state () =
  scenario
    [ Check "for primary_thread_id in [None, Some(ThreadId::new())] { let m \
      ut app = make_test_app().await; app.config.disable..." ]

(* src/app/agents_overview_tests.rs:3707 *)
let command_center_cursor_tracks_fixed_footer () =
  scenario
    [ Setup "let app = make_test_app().await;";
      Setup "let mut view = app.agents_overview_view( vec![overview_thread( \
       ThreadId::new(), None, \"Task\", ThreadStatus::Idle...";
      Check "for (key, label) in [('/', \"Search ›\"), ('r', \"Rename ›\")] \
       { view.handle_key_event(KeyCode::Esc.into()); view.ha..." ]

(* src/app/agents_overview_tests.rs:3746 *)
let empty_command_center_can_open_resume_picker () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (event_tx, mut event_rx) = tokio::sync::mpsc::unbounded_ch \
      annel();";
      Act "app.app_event_tx = crate::app_event_sender::AppEventSender::ne \
      w(event_tx);";
      Act "app.chat_widget.show_bottom_pane_view(Box::new(view));";
      Check "assert!(matches!( event_rx.try_recv(), Ok(AppEvent::OpenResume \
      Picker) ));";
      Snapshot "insta::with_settings!({snapshot_path => \"../snapshots\"}, { i \
      nsta::assert_snapshot!(\"agents_overview_empty_narrow..." ]

(* src/app/agents_overview_tests.rs:3769 *)
let resuming_active_session_closes_command_center () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(thread_id));";
      Act "app.bind_task_root(thread_id);";
      Check "assert!(matches!( app.apply_resume_picker_selection( &mut tui, \
       &mut server, SessionSelection::Resume(SessionTarg...";
      Check "assert_eq!( app.chat_widget .selected_index_for_present_view(A \
      GENTS_OVERVIEW_VIEW_ID), None );" ]

(* src/app/agents_overview_tests.rs:3804 *)
let resume_failure_keeps_command_center_available () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let view = app.agents_overview_view(Vec::new(), None);";
      Act "app.chat_widget.show_bottom_pane_view(Box::new(view));";
      Act "app.add_session_picker_error(\"The session is unavailable.\".t \
      o_string());";
      Snapshot "insta::with_settings!({snapshot_path => \"../snapshots\"}, { i \
      nsta::assert_snapshot!(\"agents_overview_resume_error...";
      Check "assert_eq!(render_bottom_popup(&app.chat_widget, 96), before);" ]

(* src/app/agents_overview_tests.rs:3819 *)
let resume_round_trip_preserves_input_and_dispatches_idle_queue () =
  scenario
    [ Act "check_resume_round_trip(ResumeRoundTrip::CompleteWhileAway).aw \
      ait" ]

(* src/app/agents_overview_tests.rs:3824 *)
let resume_round_trip_drains_buffered_completion_without_sending_on_other_thread () =
  scenario
    [ Act "check_resume_round_trip(ResumeRoundTrip::BufferCompletion).awa \
      it" ]

(* src/app/agents_overview_tests.rs:3830 *)
let resume_round_trip_keeps_buffered_esc_retry_on_original_thread () =
  scenario
    [ Act "check_resume_round_trip(ResumeRoundTrip::BufferInterruption).a \
      wait" ]

(* src/app/agents_overview_tests.rs:3835 *)
let resumeroundtrip_decl =
  "enum ResumeRoundTrip { CompleteWhileAway, BufferCompletion, Bu \
   fferInterruption }"

(* src/app/agents_overview_tests.rs:3841 *)
let check_resume_round_trip () =
  scenario
    [ Act "use codex_app_server_protocol::RequestId;";
      Act "use codex_app_server_protocol::TurnStartParams;";
      Setup "let requests_before_return = if interrupted { 1 } else { 2 };";
      Setup "let steer_text = \"Steer for the first task\";";
      Check "for target in targets.iter().chain(&targets) { if round_trip ! \
      = ResumeRoundTrip::CompleteWhileAway && expected_s...";
      Check "if let Some(release) = release { let outgoing = targets[0].thr \
      ead_id; assert_eq!( app.threads.input_states[&app....";
      Check "while let Ok(event) = events.try_recv() { assert!(!matches!( e \
      vent, AppEvent::CodexOp(AppCommand::UserTurn { .. ...";
      Check "assert_eq!(app.active_thread_id(), Some(targets[0].thread_id)) \
      ;" ]

(* src/app/agents_overview_tests.rs:3851 *)
let wait_for_turn_status () =
  scenario
    [ Act "tokio::time::timeout(Duration::from_secs( 5), async { loop { l \
      et thread = server.thread_read(outgoing, true).awa..." ]

(* src/app/agents_overview_tests.rs:4180 *)
let command_center_handles_resume_failure_and_success () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Act "trust_fixture_folders(&mut app);";
      Act "std::fs::write( app.config.codex_home.join(\"config.toml\"),  \
      \"[tui]\\nresume_cwd = \\\"current\\\"\\n\", )?;";
      Setup "let timestamp = \"2025-01-05T12-00-00\";";
      Check "assert!(matches!( Box::pin(app.apply_resume_picker_selection(  \
      &mut tui, &mut server, SessionSelection::Resume(Se...";
      Check "assert!( app.chat_widget .selected_index_for_present_view(AGEN \
      TS_OVERVIEW_VIEW_ID) .is_some() );";
      Check "assert!( render_bottom_popup(&app.chat_widget, 96).contains(\" \
      Unable to resume session\") );";
      Check "assert!(matches!( Box::pin(app.apply_resume_picker_selection(  \
      &mut tui, &mut server, SessionSelection::Resume(Se..." ]

(* src/app/agents_overview_tests.rs:4255 *)
let command_center_attach_conflict_opens_read_only_and_retries () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Act "crate::app::test_support::use_modal_agents_overview(&mut app);";
      Act "trust_fixture_folders(&mut app);";
      Setup "let mut owner = Box::pin(crate::start_embedded_app_server_for_ \
      picker(&app.config)).await?;";
      Check "assert!( matches!(event, AppEvent::SelectAgentsOverviewThread  \
      { thread_id: id } if id == thread_id) );";
      Check "assert_eq!(app.chat_widget.thread_id(), Some(thread_id));";
      Check "assert!(app.chat_widget.is_external_writer_view());";
      Check "assert_eq!( app.threads.thread_event_channels[&thread_id].atta \
      chment(), ThreadEventAttachment::ExternalWriter );" ]

(* src/app/agents_overview_tests.rs:4497 *)
let command_center_refresh_failure_is_inline_and_clears_on_success () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let server = Box::pin(crate::start_embedded_app_server_for_pic \
      ker(&app.config)).await?;";
      Act "view.handle_key_event(KeyCode::Char('/').into());";
      Act "view.handle_paste(\"Keep searching\".into());";
      Check "for result in [ Err(\"unavailable\".into()), Ok(AgentsOverview \
      ThreadRefresh { cleared_unread: Vec::new(), threads:...";
      Snapshot "insta::assert_snapshot!(notice, @r\" Error loading tasks \");";
      Check "assert_eq!(render_bottom_popup(&app.chat_widget, 48), before);" ]

(* src/app/agents_overview_tests.rs:4554 *)
let next_rename_result () =
  scenario
    [ Act "tokio::time::timeout(std::time::Duration::from_secs( 10), asyn \
      c { loop { let event = events.recv().await.expect(..." ]

(* src/app/agents_overview_tests.rs:4570 *)
let command_center_and_chat_share_pending_renames () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().a \
      wait;";
      Setup "let owner = BackendId::new();";
      Act "app.backend_registry.observe(owner, id);";
      Act "attach_thread(&mut app, id);";
      Check "assert!(fallback.as_mut().now_or_never().is_none());";
      Check "assert!(requests.try_recv().is_err());";
      Check "assert_eq!(fallback.now_or_never(), Some(()));";
      Snapshot "insta::assert_snapshot!(selected_title, @\"› ○ Latest edit\");" ]

(* src/app/agents_overview_tests.rs:4655 *)
let delayed_rename_error_follows_its_thread () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().a \
      wait;";
      Setup "let thread_id = ThreadId::new();";
      Act "attach_thread(&mut app, thread_id);";
      Act "app.rename_thread(&mut server, thread_id, \"Draft\".into(), Re \
      nameOrigin::Chat);";
      Check "assert_eq!(app.chat_widget.thread_name().as_deref(), Some(\"Dr \
      aft\"));";
      Check "for id in [ThreadId::new(), thread_id, thread_id] { attach_thr \
      ead(&mut app, id); app.restore_thread_rename(); le...";
      Snapshot "while let Ok(event) = events.try_recv() { if let AppEvent::Ins \
      ertHistoryCell(cell) = event { for line in cell.di..." ]

(* src/app/agents_overview_tests.rs:4686 *)
let command_center_action_failures_remain_visible () =
  scenario
    [ Setup "let (mut app, mut events, _) = Box::pin(make_test_app_with_cha \
      nnels()).await;";
      Setup "let mut server = Box::pin(crate::start_embedded_app_server_for \
      _picker(&app.config)).await?;";
      Act "app.chat_widget.show_bottom_pane_view(Box::new(view));";
      Check "for (event, expected) in [ ( AppEvent::SelectAgentsOverviewThr \
      ead { thread_id }, \"is unavailable\", ), ( AppEvent...";
      Act "Box::pin(app.handle_event( &mut tui, &mut server, AppEvent::Se \
      lectAgentsOverviewThread { thread_id }, )) .await?;";
      Check "assert!(rendered.contains(\"Unable to complete action\"), \"{r \
      endered}\");";
      Check "assert!(rendered.contains(\"is no longer available\"), \"{rend \
      ered}\");" ]

(* src/app/agents_overview_tests.rs:4773 *)
let overview_fork_preserves_an_open_side_conversation () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Setup "let side = ThreadId::new();";
      Act "app.bind_thread_view(Some(side));";
      Act "app.threads.side_threads.insert( side, super::super::side::Sid \
      eThreadState::new(ThreadId::new()), );";
      Check "assert_eq!(app.current_displayed_thread_id(), Some(side));";
      Check "assert!(app.threads.side_threads.contains_key(&side));";
      Check "assert!(!app.chat_widget.fork_in_progress);";
      Check "assert_eq!(server.next_request_id(), RequestId::Integer(reques \
      t + 1));" ]

(* src/app/agents_overview_tests.rs:4806 *)
let overview_fork_keeps_idle_source_input_queued () =
  scenario
    [ Check "for cached_primary in [false, true] { let (app, mut events, _) \
       = make_test_app_with_channels().await; let mut ap..." ]

(* src/app/agents_overview_tests.rs:4934 *)
let trust_fixture_folders () =
  scenario
    [ Setup "let projects = serde_json::json!({ test_path_buf(\"/\").displa \
      y().to_string(): {\"trust_level\": \"trusted\"}, app.con...";
      Act "app.cli_kv_overrides.push(( \"projects\".into(), toml::Value:: \
      try_from(projects).expect(\"trust fixture\"), ));" ]

(* src/app/agents_overview_tests.rs:4949 *)
let overview_grouping_persists_across_config_reloads () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = crate::app::tests::make_test \
      _app_with_channels().await;";
      Setup "let home = tempfile::tempdir()?;";
      Act "std::fs::write(&config_path, \"[tui]\\nanimations = false\\n\" \
      )?;";
      Act "app.local_settings.user_config_path = AbsolutePathBuf::try_fro \
      m(config_path.clone())?;";
      Check "for (selected, persisted) in [ ( AgentsOverviewGrouping::Direc \
      tory, PersistedAgentsOverviewGrouping::Project, ),...";
      Check "assert_eq!( app.agents_overview.view_state.lock().unwrap().gro \
      uping, AgentsOverviewGrouping::Status );";
      Check "assert_eq!( app.local_settings.tui.agents_overview_grouping, P \
      ersistedAgentsOverviewGrouping::Status );";
      Check "assert!( render_bottom_popup(&app.chat_widget, 100) .contains( \
      \"Failed to save Command Center grouping\") );" ]

(* src/app/agents_overview_tests.rs:5031 *)
let command_center_new_actions_use_selection_and_leave_metadata_text_alone () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (tx, mut rx) = tokio::sync::mpsc::unbounded_channel();";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Act "app.backend_registry.connect(&server);";
      Check "assert!(rx.try_recv().is_err());";
      Check "for grouping_index in 0..3 { view.handle_key_event(KeyCode::Ch \
      ar('n').into()); assert!( matches!(rx.try_recv(), ...";
      Check "for character in \"nwogrxfhap\".chars() { view.handle_key_even \
      t(KeyCode::Char(character).into()); } assert!(rx.try...";
      Check "assert!( matches!(rx.try_recv(), Ok(AppEvent::RenameAgentsOver \
      viewThread { name, .. }) if name.ends_with(\"nwogrx..." ]

(* ---- src/app/agents_overview_usage_tests.rs ---- *)

(* src/app/agents_overview_usage_tests.rs:14 *)
let selected_usage_is_cached_and_account_changes_discard_old_results () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let app_server = crate::start_embedded_app_server_for_picker(& \
      app.config).await?;";
      Act "app.bind_test_backend(app_server.backend_id());";
      Act "attach_thread(&mut app, ThreadId::new());";
      Check "assert_eq!( app.agents_overview.pending_usage, Some((thread_id \
      , request_id)) );";
      Check "assert_eq!(app.agents_overview.pending_usage, None);";
      Check "for (credits, cost, expected_credits) in [(0, 200_000, 3_400_0 \
      00), (5_000_000, 0, 5_000_000)] { let mut settleme...";
      Check "assert_eq!( app.threads.overview.usage[&selected].tokens, Some \
      (tokens.clone()) );" ]

(* src/app/agents_overview_usage_tests.rs:315 *)
let incomplete_billing_groups_do_not_display_partial_token_totals () =
  scenario
    [ Setup "let estimate: ThreadUsage = serde_json::from_value(serde_json: \
      :json!({ \"threadId\": \"thread\", \"estimatedUsageCred...";
      Setup "let mut usage = AgentsOverviewUsage::default();";
      Act "usage.estimate = Some(estimate);";
      Check "assert_eq!(text, vec![\"Tokens: 30 out\", \"Est. usage: 0 cred \
      its\"]);" ]

let all_scenarios =
  [ agents_overview_reasoning_uses_existing_events_and_expires_with_attachment ();
    worktrees_overview_groups_by_project_or_directory ();
    overview_directory_group_keys_normalize_aliases ();
    overview_model_grouping_shows_details_and_preserves_selection ();
    shared_overview_shows_only_root_sessions ();
    filtered_dashboard_actions_use_configured_shortcuts ();
    failed_root_switch_keeps_background_requests_on_the_active_session ();
    root_switch_preserves_vim_line_yank ();
    new_session_highlights_the_pending_task_until_the_real_row_is_ready ();
    blank_release_rechecks_foreground_and_pins_after_a_slow_reply ();
    root_switch_loads_local_preferences_from_disk ();
    root_switch_preserves_idle_root_with_running_subagent ();
    overview_resumes_without_reapplying_launch_permissions ();
    overview_cold_resume_honors_working_directory_selection ();
    restored_server_permission_profile_survives_cd_without_turn_override ();
    cancelling_resume_picker_preserves_command_center_state ();
    command_center_cursor_tracks_fixed_footer ();
    empty_command_center_can_open_resume_picker ();
    resuming_active_session_closes_command_center ();
    resume_failure_keeps_command_center_available ();
    resume_round_trip_preserves_input_and_dispatches_idle_queue ();
    resume_round_trip_drains_buffered_completion_without_sending_on_other_thread ();
    resume_round_trip_keeps_buffered_esc_retry_on_original_thread ();
    check_resume_round_trip ();
    wait_for_turn_status ();
    command_center_handles_resume_failure_and_success ();
    command_center_attach_conflict_opens_read_only_and_retries ();
    command_center_refresh_failure_is_inline_and_clears_on_success ();
    next_rename_result ();
    command_center_and_chat_share_pending_renames ();
    delayed_rename_error_follows_its_thread ();
    command_center_action_failures_remain_visible ();
    overview_fork_preserves_an_open_side_conversation ();
    overview_fork_keeps_idle_source_input_queued ();
    trust_fixture_folders ();
    overview_grouping_persists_across_config_reloads ();
    command_center_new_actions_use_selection_and_leave_metadata_text_alone ();
    selected_usage_is_cached_and_account_changes_discard_old_results ();
    incomplete_billing_groups_do_not_display_partial_token_totals () ]

(* ---- executable semantic pins ---- *)
let overview_grouping_command_usage_pin =
  let module D = Codex_app_agents_overview_actions_discovery in
  D.usage_lines_of_groups ~tokens:None
    ~groups:[ (Some 100, Some 10); (None, Some 20) ]
    ~credits_micros:(Some 0) ~native_usd_plan:false
    ~native_micros:None ~estimated_micros:None
    ~member_usage_hidden:false
  = [ "Tokens: 30 out"; "Est. usage: 0 credits" ]
  && D.usage_lines_of_groups ~tokens:(Some (1500, 20))
       ~groups:[] ~credits_micros:None ~native_usd_plan:false
       ~native_micros:None ~estimated_micros:None
       ~member_usage_hidden:false
     = [ "Tokens: 1.5K in \xc2\xb7 20 out" ]
  && D.usage_lines_of_groups ~tokens:None ~groups:[]
       ~credits_micros:(Some (-1)) ~native_usd_plan:false
       ~native_micros:None ~estimated_micros:None
       ~member_usage_hidden:false = []
  && String.length (D.preview_truncate
                      (String.make 600 'x')) = 512
