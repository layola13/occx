(* codex overview rows details refresh checks: body transcription.
   Upstream: agents-overview rows, refresh, vim opening and details tests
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

(* ---- src/app/agents_overview_tests.rs ---- *)

(* src/app/agents_overview_tests.rs:21 *)
let make_test_app_with_chat () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());" ]

(* src/app/agents_overview_tests.rs:28 *)
let overview_worktree_creation_busy_state () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (tx, mut rx) = tokio::sync::mpsc::unbounded_channel();";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Act "app.agents_overview .view_state .lock() .unwrap() .creating_wo \
      rktree = true;";
      Check "for key in ['n', 'w', 'o', 'r', 'x', 'h', 'a'] { view.handle_k \
      ey_event(KeyCode::Char(key).into()); } assert!(rx....";
      Snapshot "insta::assert_snapshot!(normalize_agent_center_snapshot(render \
      _bottom_popup( &app.chat_widget, 80, )));" ]

(* src/app/agents_overview_tests.rs:54 *)
let overview_thread_colors_match_footer_and_respect_color_suppression () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let id = ThreadId::from_u128( 42);";
      Act "app.threads.overview.unread.extend([id, selected_id]);";
      Snapshot "for enabled in [true, false] { app.local_settings.tui.status_l \
      ine_use_colors = enabled; let mut thread = overvie..." ]

(* src/app/agents_overview_tests.rs:103 *)
let older_server_notice_is_visible_in_agents_overview () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.update_server_version_overview_notice(\"0.153.0\", Some(\" \
      0.152.1\"));";
      Setup "let view = app.agents_overview_view(Vec::new(), None);";
      Act "app.chat_widget.show_bottom_pane_view(Box::new(view));";
      Snapshot "insta::assert_snapshot!(rendered.lines().last().unwrap());" ]

(* src/app/agents_overview_tests.rs:113 *)
let server_version_overview_notice_updates_and_clears () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.update_server_version_overview_notice(\"0.153.0\", Some(\" \
      0.152.1\"));";
      Act "app.update_server_version_overview_notice(\"0.153.0\", Some(\" \
      0.151.0\"));";
      Setup "let view = app.agents_overview_view(Vec::new(), None);";
      Snapshot "insta::assert_snapshot!(rendered.lines().last().unwrap(), @\"  \
      Service v0.151.0 < Codex CLI v0.153.0\");";
      Check "assert!(!rendered.contains(\"Service v\"));" ]

(* src/app/agents_overview_tests.rs:130 *)
let older_server_notice_truncates_in_narrow_overview () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.update_server_version_overview_notice(\"0.153.0\", Some(\" \
      0.152.1\"));";
      Setup "let view = app.agents_overview_view(Vec::new(), None);";
      Act "app.chat_widget.show_bottom_pane_view(Box::new(view));";
      Snapshot "insta::assert_snapshot!( \"older_server_narrow_overview\", ren \
      der_bottom_popup(&app.chat_widget, 12) );" ]

(* src/app/agents_overview_tests.rs:181 *)
let overview_timestamp_const =
  "static OVERVIEW_TIMESTAMP: std::sync::LazyLock<i64> = std::syn \
   c::LazyLock::new(|| chrono::Utc::now().timestamp() - 120)"

(* src/app/agents_overview_tests.rs:184 *)
let overview_session_stub () =
  scenario
    [ Setup "let (client, commands, events) = CloudClient::channel( 1);";
      Setup "let session = AppServerSession::new(owner, AppServerClient::Cl \
      oud(client), mode);";
      Act "(session, commands, events)" ]

(* src/app/agents_overview_tests.rs:198 *)
let pin_only_refresh_restores_the_released_startup_task () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let owner = BackendId::new();";
      Act "app.threads.overview.unused_startup_thread = Some((owner, id)) \
      ;";
      Act "app.remove_agents_overview_thread(id);";
      Snapshot "insta::assert_snapshot!(format!(\"{titles:?}\"), @r#\"[\"Pinne \
      d launch task\"]\"#);" ]

(* src/app/agents_overview_tests.rs:244 *)
let refreshing_one_backends_pins_preserves_cross_backend_rank () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let local = BackendId::new();";
      Check "for (owner, pin) in [(local, local_pin), (cloud, cloud_pin), ( \
      local, local_pin)] { let request = Uuid::new_v4();..." ]

(* src/app/agents_overview_tests.rs:285 *)
let overview_opens_a_search_only_task_on_the_search_backend () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (client, _commands, _events) = CloudClient::channel( 1);";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Act "app.bind_test_backend(displayed.backend_id());";
      Check "assert!( app.backend_registry .observe(displayed.backend_id(), \
       collision) );";
      Check "assert_eq!( app.backend_registry.owner(collision), Some(displa \
      yed.backend_id()) );";
      Check "assert!(!app.threads.overview.search_matches.contains_key(&col \
      lision));";
      Check "assert!(!app.threads.overview.threads.contains_key(&hit));" ]

(* src/app/agents_overview_tests.rs:359 *)
let late_overview_page_only_refills_its_own_backend () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let displayed = BackendId::new();";
      Act "app.bind_test_backend(displayed);";
      Check "assert!(app.backend_registry.observe(displayed, id));";
      Act "app.threads.overview.threads.insert( id, Some(overview_thread( \
       id, None, \"Removed\", ThreadStatus::Idle, )), );";
      Check "for (owner, replacement) in [(other, ThreadId::new()), (displa \
      yed, id)] { let request_id = Uuid::new_v4(); let m..." ]

(* src/app/agents_overview_tests.rs:417 *)
let queued_overview_page_survives_a_focus_change () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.config.features.enable(Feature::TuiWorkspace)?;";
      Act "app.local_settings.transcript_mode = crate::transcript_mode::T \
      ranscriptMode::Owned;";
      Setup "let owner = BackendId::new();";
      Check "assert_eq!(page_owner, owner);";
      Check "assert_eq!(app.agents_overview.active_refresh, Some((page, own \
      er)));";
      Check "assert_eq!( app.agents_overview.pending_refresh_backends.front \
      (), Some(&owner) );";
      Check "assert!(app.agents_overview.refresh_show_more);" ]

(* src/app/agents_overview_tests.rs:494 *)
let cloud_inventory_polls_when_visible_and_detached () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (tx, mut rx) = tokio::sync::mpsc::unbounded_channel();";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Act "app.backend_registry.connect(&session);";
      Check "assert!(app.agents_overview.active_refresh.is_none());";
      Check "assert!(app.agents_overview.active_refresh.is_none());";
      Check "assert!(app.agents_overview.active_refresh_recent);";
      Check "assert!(app.agents_overview.active_refresh_recent);" ]

(* src/app/agents_overview_tests.rs:534 *)
let overview_keeps_rows_and_routes_actions_to_the_owner () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "crate::app::test_support::use_modal_agents_overview(&mut app);";
      Setup "let (mut displayed, mut commands, _events) = overview_session_ \
      stub(BackendId::new(), ThreadParamsMode::Cloud);";
      Act "remote.source = codex_app_server_protocol::SessionSource::Cust \
      om(\"codex-cloud-agent\".into());";
      Check "for (owner, reads, pins) in [ (displayed.backend_id(), local_r \
      eads, OverviewPins::default()), (remote_owner, rem...";
      Check "assert_eq!( app.agents_overview.pins_by_backend[&remote_owner] \
      .shared, SharedPins::Listed(Vec::new()) );";
      Check "assert!(!app.agents_overview.view_state.lock().unwrap().has_mo \
      re);";
      Check "assert_eq!(app.threads.overview.threads.len(), 2);" ]

(* src/app/agents_overview_tests.rs:768 *)
let overview_show_more_schedules_both_backends () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let [ (first, _first_commands, _first_events), (second, _secon \
      d_commands, _second_events), ] = [(); 2].map(|()| ...";
      Act "for session in [&first, &second] { let owner = session.backend \
      _id(); app.backend_registry.connect(session); app....";
      Act "app.chat_widget.show_bottom_pane_view(Box::new(view));";
      Check "assert!(app.agents_overview.active_refresh.is_some());";
      Check "assert_eq!(app.agents_overview.pending_refresh_backends.len(), \
       1);";
      Check "assert_eq!(app.agents_overview.show_more_backends.len(), 1);";
      Check "for displayed in [waiting, active] { let pin = Uuid::new_v4(); \
       app.agents_overview.pending_pin_change = Some((pi..." ]

(* src/app/agents_overview_tests.rs:833 *)
let overview_hides_show_more_when_only_paginated_backend_disconnects () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (client, _commands, _events) = CloudClient::channel( 1);";
      Act "app.backend_registry.connect(&session);";
      Act "app.agents_overview .discovery .insert(owner, Default::default \
      ());";
      Check "assert!(app.backend_registry.request_handle(owner).is_none());";
      Check "assert!(!app.agents_overview.has_more(&app.backend_registry));";
      Check "assert!(!app.agents_overview.view_state.lock().unwrap().has_mo \
      re);";
      Check "assert!(app.agents_overview.active_refresh.is_none());" ]

(* src/app/agents_overview_tests.rs:861 *)
let overview_right_opens_current_or_highlighted_task () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (tx, mut rx) = tokio::sync::mpsc::unbounded_channel();";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Act "app.bind_task_root(current);";
      Check "assert!( matches!(rx.try_recv(), Ok(AppEvent::SelectAgentsOver \
      viewThread { thread_id }) if thread_id == current) );";
      Check "assert!(!app.chat_widget.no_modal_or_popup_active());";
      Check "assert!( matches!(rx.try_recv(), Ok(AppEvent::SelectAgentsOver \
      viewThread { thread_id }) if thread_id == other) );";
      Check "assert!(!app.chat_widget.no_modal_or_popup_active());" ]

(* src/app/agents_overview_tests.rs:901 *)
let assert_docked_vim_open_guard () =
  scenario
    [ Act "use crossterm::event::KeyEventKind;";
      Act "view.dock_id = Some(Uuid::new_v4());";
      Setup "let key = KeyCode::Char('l');";
      Setup "let held = KeyEvent::new_with_kind(key, KeyModifiers::NONE, Ke \
      yEventKind::Repeat);";
      Check "assert!(app.chat_widget.consume_view_transition_key_event(held \
      ));";
      Check "assert!(!app.chat_widget.consume_view_transition_key_event(oth \
      er));" ]

(* src/app/agents_overview_tests.rs:918 *)
let single_task_overview () =
  scenario
    [ Setup "let task = overview_thread( id, None, \"Task\", ThreadStatus:: \
      Idle, );";
      Act "app.agents_overview_view(vec![task], Some(id))" ]

(* src/app/agents_overview_tests.rs:929 *)
let overview_vim_l_opens_highlighted_task () =
  scenario
    [ Snapshot "for vim in [false, true] { let mut app = make_test_app().await \
      ; if vim { app.chat_widget.toggle_vim_mode_and_not..." ]

(* src/app/agents_overview_tests.rs:966 *)
let overview_hide_preserves_vim_navigation_and_explicit_bindings () =
  scenario
    [ Check "for (vim, hide, rename, pressed, expected) in [ (true, None, N \
      one, 'h', true), (true, None, None, 'H', false), (..." ]

(* src/app/agents_overview_tests.rs:1008 *)
let overview_vim_l_preserves_rename_and_offline_state () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.chat_widget.toggle_vim_mode_and_notify();";
      Setup "let (tx, mut rx) = tokio::sync::mpsc::unbounded_channel();";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Check "assert_eq!(app.agents_overview.view().input.text(), \"Taskl\") \
      ;";
      Check "assert!(rx.try_recv().is_err());";
      Check "assert_docked_vim_open_guard(&mut app, &mut view);";
      Check "assert!(matches!( rx.try_recv(), Ok(AppEvent::SelectAgentsOver \
      viewThread { .. }) ));" ]

(* src/app/agents_overview_tests.rs:1032 *)
let overview_vim_l_respects_list_and_vim_remaps () =
  scenario
    [ Check "for remap in [ \"[list]\\nmove_right = 'f6'\", \"[vim_normal] \
      \\nmove_right = 'right'\", ] { let mut app = make_test_ap..." ]

(* src/app/agents_overview_tests.rs:1050 *)
let overview_right_preserves_editors_and_offline_state () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.config.disable_paste_burst = true;";
      Setup "let (tx, mut rx) = tokio::sync::mpsc::unbounded_channel();";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Check "assert!( app.agents_overview .view_state .lock() .unwrap() .re \
      name_target .is_some() );";
      Check "assert!(!view.is_complete());";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/app/agents_overview_tests.rs:1089 *)
let overview_thread () =
  scenario
    [ Act "Thread { originator: None, environments: None, id: thread_id.t \
      o_string(), extra: None, project_id: None, daybrea..." ]

(* src/app/agents_overview_tests.rs:1142 *)
let shared_overview_keeps_rows_and_replays_changes_over_stale_reads () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().a \
      wait;";
      Setup "let mut app_server = crate::start_embedded_app_server_for_pick \
      er(&app.config).await?;";
      Act "app.agents_overview.active_refresh = Some((request_id, app_ser \
      ver.backend_id()));";
      Check "for notification in [ ServerNotification::ThreadNameUpdated(Th \
      readNameUpdatedNotification { thread_id: retained....";
      Act "retained_thread.preview = \"Fresh preview from the read\".to_s \
      tring();";
      Check "assert_eq!(app.threads.overview.threads, expected);";
      Check "assert_eq!(app.agents_overview.refill_count(app_server.backend \
      _id()), 0);";
      Check "assert_eq!(app.threads.overview.threads, expected);" ]

(* src/app/agents_overview_tests.rs:1392 *)
let shared_overview_seeds_once_and_retains_locally_resumed_history () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "crate::app::test_support::use_modal_agents_overview(&mut app);";
      Act "trust_fixture_folders(&mut app);";
      Setup "let mut ids = Vec::new();";
      Check "assert_eq!(retained, expected);";
      Check "assert!(app.threads.overview.last_messages.is_empty());";
      Check "assert_eq!(thread.status, ThreadStatus::NotLoaded);";
      Check "assert_eq!(visible, expected);" ]

(* src/app/agents_overview_tests.rs:1599 *)
let finish_overview_refresh () =
  scenario
    [ Check "tokio::time::timeout(Duration::from_secs(10), async { loop { i \
      f let AppEvent::AgentsOverviewThreadsLoaded { requ..." ]

(* src/app/agents_overview_tests.rs:1624 *)
let overview_restores_unarchived_session_without_search () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().a \
      wait;";
      Act "crate::app::test_support::enable_side_retention(&mut app)?;";
      Setup "let id = ThreadId::from_string( &app_test_support::create_fake \
      _rollout( &app.config.codex_home, \"2025-01-05T12-0...";
      Act "app.open_agents_overview(&server);";
      Check "assert_eq!(app.agents_overview.visible_thread_ids, [id]);";
      Check "assert!(app.agents_overview.visible_thread_ids.is_empty());";
      Check "assert_eq!(app.agents_overview.visible_thread_ids, [id]);";
      Snapshot "insta::assert_snapshot!(screen, @r\" Command Center by Project \
       ⌃g All 1 Needs you 0 › ───────────────────────────..." ]

(* src/app/agents_overview_tests.rs:1691 *)
let delayed_activity_restores_a_hidden_startup_task_on_either_backend () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().a \
      wait;";
      Setup "let server = crate::start_embedded_app_server_for_picker(&app. \
      config).await?;";
      Act "app.open_agents_overview(&server);";
      Act "finish_overview_refresh(&mut app, &server, &mut events).await;";
      Snapshot "for (displayed, notification) in [ (BackendId::new(), pin), (o \
      wner, turn), (BackendId::new(), rename), (owner, u..." ]

(* src/app/agents_overview_tests.rs:1811 *)
let hidden_system_thread_does_not_refresh_shared_overview () =
  scenario
    [ Act "check_hidden_thread_does_not_refresh_shared_overview(\"system \
      \").await;" ]

(* src/app/agents_overview_tests.rs:1816 *)
let hidden_title_thread_does_not_refresh_shared_overview () =
  scenario
    [ Act "check_hidden_thread_does_not_refresh_shared_overview(\"thread_ \
      title\").await;" ]

(* src/app/agents_overview_tests.rs:1820 *)
let check_hidden_thread_does_not_refresh_shared_overview () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let app_server = crate::start_embedded_app_server_for_picker(a \
      pp.chat_widget.config_ref()) .await .expect(\"embed...";
      Act "app.chat_widget.show_bottom_pane_view(Box::new(view));";
      Act "app.agents_overview.active_refresh = Some((request_id, app_ser \
      ver.backend_id()));";
      Check "assert_eq!( ( app.agents_overview.active_refresh.map(|(id, _)| \
       id), app.agents_overview .pending_refresh_backend...";
      Check "assert!( !app.threads .thread_event_channels .contains_key(&hi \
      dden_thread_id) );";
      Check "assert!( !app.threads .overview .dispatched_requests .contains \
      _key(&hidden_thread_id) );";
      Check "assert_eq!( ( app.agents_overview.active_refresh.map(|(id, _)| \
       id), app.agents_overview .pending_refresh_backend..." ]

(* src/app/agents_overview_tests.rs:1921 *)
let agents_overview_details_show_available_attention () =
  scenario
    [ Setup "let mut app = make_test_app_with_chat().await;";
      Setup "let app_server = crate::start_embedded_app_server_for_picker(& \
      app.config).await?;";
      Act "threads[0].name = None;";
      Act "threads[2].name = None;";
      Snapshot "insta::with_settings!({snapshot_path => \"../snapshots\"}, { i \
      nsta::assert_snapshot!(\"agents_overview_attention\", ...";
      Check "assert!(!rendered.contains(\"Which dependency version\"));";
      Check "assert!(rendered.contains(\"Waiting for approval.\"));";
      Check "assert!(app.threads.thread_event_channels.is_empty());" ]

(* src/app/agents_overview_tests.rs:2034 *)
let reasoning_delta () =
  scenario
    [ Act "ServerNotification::ReasoningSummaryTextDelta(ReasoningSummary \
      TextDeltaNotification { thread_id: thread_id.to_st..." ]

(* src/app/agents_overview_tests.rs:2045 *)
let agents_overview_details_render_markdown () =
  scenario
    [ Setup "let mut app = make_test_app_with_chat().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "thread.preview = \"Review **parser** and `token` handling.\".i \
      nto();";
      Act "app.threads .overview .threads .insert(thread_id, Some(thread. \
      clone()));";
      Snapshot "insta::assert_snapshot!( \"agents_overview_markdown\", normali \
      ze_agent_center_snapshot(&cached) );";
      Check "assert_eq!(terminal.backend().to_string(), cached);";
      Check "assert_eq!( app.threads .overview .last_messages .get(&thread_ \
      id) .map(String::as_str), Some(message) );" ]

(* src/app/agents_overview_tests.rs:2144 *)
let agents_overview_preview_links_survive_wrapping_and_clipping () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "thread.preview = \"[Prompt](https://example.com/prompt)\".into \
      ();";
      Act "app.threads.overview.last_messages.insert( thread_id, format!( \
      \"Opened [a pull request with a label that wraps ac...";
      Snapshot "for height in [40, 22] { let area = ratatui::layout::Rect::new \
      ( 0, 0, 96, height); let mut buffer = ratatui::buf..." ]

(* src/app/agents_overview_tests.rs:2194 *)
let agents_overview_markdown_preview_preserves_layout_and_bounds () =
  scenario
    [ Setup "let text = format!(\"a\\r\\n\\t\\u{1b}{}\", \"界\".repeat(600)) \
      ;";
      Check "assert_eq!( super::super::agents_overview_details::preview_mar \
      kdown(&text), format!(\"a\\n\\t{}\", \"界\".repeat(509)) );" ]

let all_scenarios =
  [ make_test_app_with_chat ();
    overview_worktree_creation_busy_state ();
    overview_thread_colors_match_footer_and_respect_color_suppression ();
    older_server_notice_is_visible_in_agents_overview ();
    server_version_overview_notice_updates_and_clears ();
    older_server_notice_truncates_in_narrow_overview ();
    overview_session_stub ();
    pin_only_refresh_restores_the_released_startup_task ();
    refreshing_one_backends_pins_preserves_cross_backend_rank ();
    overview_opens_a_search_only_task_on_the_search_backend ();
    late_overview_page_only_refills_its_own_backend ();
    queued_overview_page_survives_a_focus_change ();
    cloud_inventory_polls_when_visible_and_detached ();
    overview_keeps_rows_and_routes_actions_to_the_owner ();
    overview_show_more_schedules_both_backends ();
    overview_hides_show_more_when_only_paginated_backend_disconnects ();
    overview_right_opens_current_or_highlighted_task ();
    assert_docked_vim_open_guard ();
    single_task_overview ();
    overview_vim_l_opens_highlighted_task ();
    overview_hide_preserves_vim_navigation_and_explicit_bindings ();
    overview_vim_l_preserves_rename_and_offline_state ();
    overview_vim_l_respects_list_and_vim_remaps ();
    overview_right_preserves_editors_and_offline_state ();
    overview_thread ();
    shared_overview_keeps_rows_and_replays_changes_over_stale_reads ();
    shared_overview_seeds_once_and_retains_locally_resumed_history ();
    finish_overview_refresh ();
    overview_restores_unarchived_session_without_search ();
    delayed_activity_restores_a_hidden_startup_task_on_either_backend ();
    hidden_system_thread_does_not_refresh_shared_overview ();
    hidden_title_thread_does_not_refresh_shared_overview ();
    check_hidden_thread_does_not_refresh_shared_overview ();
    agents_overview_details_show_available_attention ();
    reasoning_delta ();
    agents_overview_details_render_markdown ();
    agents_overview_preview_links_survive_wrapping_and_clipping ();
    agents_overview_markdown_preview_preserves_layout_and_bounds () ]

(* ---- executable semantic pins ---- *)
let overview_rows_details_refresh_pin =
  let module D = Codex_app_agents_overview_actions_discovery in
  let module G = Codex_app_agents_overview_rows_grouping in
  D.is_overview_root ~ephemeral:false ~attached_to:None
    ~parent:None ~source_is_thread_spawn:false
  && not (D.is_overview_root ~ephemeral:false
            ~attached_to:None ~parent:(Some "p")
            ~source_is_thread_spawn:false)
  && D.supports_pinning ~is_root:true ~cloud:false
       ~source:"Cli" ~originator:None ~cloud_originators:[]
  && not (D.supports_pinning ~is_root:true ~cloud:false
            ~source:"SubAgent" ~originator:None
            ~cloud_originators:[])
  && G.grouping_persisted G.Group_directory = None
  && G.grouping_persisted G.Group_model = Some "model"
  && G.grouping_of_config "directory" = G.Group_project
  && G.directory_group_key_plan ~worktrees_enabled:true
       ~canonical:(Some "/real") ~cwd:"/alias" = "/real"
  && G.directory_group_key_plan ~worktrees_enabled:false
       ~canonical:(Some "/real") ~cwd:"/alias" = "/alias"
  && G.workspace_workers_to_spawn ~queue_len:9 ~workers:3 = 1
  && D.detail_attention_wording `Needs_attention
     = "Needs attention"
