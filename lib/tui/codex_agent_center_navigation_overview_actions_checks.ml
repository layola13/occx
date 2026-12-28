(* codex agent center navigation overview actions checks: body transcription.
   Upstream: agent center navigation, agent navigation state, status feed and agents-overview actions tests
   at 52baeae (47 declarations), as ordered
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

(* ---- src/app/agent_center_tests.rs ---- *)

(* src/app/agent_center_tests.rs:1334 *)
let escape_returns_to_a_chat_that_is_still_starting () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.pending_startup_thread_start = true;";
      Setup "let mut view = app.agents_overview_view(Vec::new(), None);";
      Act "view.handle_key_event(KeyCode::Esc.into());";
      Check "assert!(view.is_complete());" ]

(* src/app/agent_center_tests.rs:1343 *)
let live_center_navigation_and_complete_hints () =
  scenario
    [ Setup "let app = make_test_app_with_chat().await;";
      Setup "let ready = ThreadId::from_u128( 42);";
      Act "click_filter(&mut view, 23, \"›\");";
      Check "assert_eq!(selected(&view), needs_you);";
      Act "click_filter(&mut view, 23, \"‹\");";
      Check "assert_eq!(selected(&view), unloaded);";
      Check "assert_eq!(selected(&view), needs_you);";
      Check "assert_eq!(selected(&view), unloaded);" ]

(* src/app/agent_center_tests.rs:1441 *)
let live_center_fixed_shortcuts_yield_to_configured_actions () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let config: TuiKeymap = toml::from_str(\"[list]\\ncancel = 'q' \
      \").unwrap();";
      Act "app.keymap = RuntimeKeymap::from_config(&config).unwrap();";
      Check "for editor_key in ['/', 'r'] { let mut view = app.agents_overv \
      iew_view( vec![overview_thread( ThreadId::from_u12..." ]

(* src/app/agent_center_tests.rs:1531 *)
let live_center_hints_follow_configured_bindings () =
  scenario
    [ Setup "let mut app = make_test_app_with_chat().await;";
      Setup "let config: TuiKeymap = toml::from_str( r#\" [global] open_ext \
      ernal_editor = 'ctrl-g' focus_pane_right = 'g' [lis...";
      Act "app.keymap = RuntimeKeymap::for_session(&config, true).unwrap( \
      );";
      Act "app.backend_registry.connect(&server);";
      Snapshot "insta::assert_snapshot!( \"live_center_custom_footer\", screen \
      (&view, 100, 12) );" ]

(* src/app/agent_center_tests.rs:1583 *)
let live_center_search_row_appears_only_while_editing () =
  scenario
    [ Setup "let app = make_test_app().await;";
      Setup "let mut thread = overview_thread( ThreadId::from_u128( 0xabcde \
      f), None, \"Task to find\", ThreadStatus::Idle, );";
      Act "thread.git_info = Some(codex_app_server_protocol::GitInfo { sh \
      a: None, branch: Some(\"Fix/Resume\".to_string()), o...";
      Act "view.render(area, &mut buf);";
      Check "assert_eq!(styles, [styles[0]; 3]);";
      Snapshot "for key in [KeyCode::Char('/'), KeyCode::F(3)] { view.handle_k \
      ey_event(key.into()); view.handle_paste(\"find\".int..." ]

(* src/app/agent_center_tests.rs:1643 *)
let empty_search_moves_archives_below_active_groups_and_opens_them_by_id () =
  scenario
    [ Setup "let (mut app, mut rx, _) = make_test_app_with_channels().await \
      ;";
      Setup "let session = crate::start_embedded_app_server_for_picker(&app \
      .config).await?;";
      Act "app.bind_test_backend(owner);";
      Act "app.backend_registry.connect(&session);";
      Check "assert!(view.rows[view.selected_index().unwrap()].unread);";
      Check "assert!(painted_row(&rendered, \"Active task\") < painted_row( \
      &rendered, \"Archived\"));";
      Snapshot "insta::assert_snapshot!(headings, @r\" Archived Pinned 1 \");";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/app/agent_center_tests.rs:1728 *)
let backspace_edits_search_and_rename_without_deleting_tasks () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (tx, mut rx) = tokio::sync::mpsc::unbounded_channel();";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Check "for key in ['/', 'r'] { view.handle_key_event(KeyCode::Char(ke \
      y).into()); let initial = screen(&view, 88, 16); v..." ]

(* src/app/agent_center_tests.rs:1759 *)
let overview_clears_voice_badge_after_async_close () =
  scenario
    [ Setup "let (mut app, mut events, _) = crate::app::tests::make_test_ap \
      p_with_channels().await;";
      Setup "let owner = ThreadId::new();";
      Act "crate::chatwidget::activate_voice_for_thread(&mut app.chat_wid \
      get, owner);";
      Act "app.chat_widget.park_voice();";
      Check "assert!(render_bottom_popup(&app.chat_widget, 100).contains(\" \
       voice\"));";
      Check "while let Ok(event) = events.try_recv() { Box::pin(app.handle_ \
      event(&mut tui, &mut server, event)).await?; } ass..." ]

(* src/app/agent_center_tests.rs:1801 *)
let live_center_show_more_navigation_search_and_loading () =
  scenario
    [ Setup "let mut app = make_test_app_with_chat().await;";
      Setup "let (tx, mut rx) = tokio::sync::mpsc::unbounded_channel();";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Act "app.agents_overview.view_state.lock().unwrap().has_more = true \
      ;";
      Snapshot "insta::assert_snapshot!( \"live_center_show_more\", screen(&vi \
      ew, 80, 12) );";
      Check "assert_eq!(view.selected_index(), Some(0));";
      Check "assert_matches!(rx.try_recv(), Ok(AppEvent::ShowMoreAgentsOver \
      view));";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/app/agent_center_tests.rs:1864 *)
let workspace_navigation_preserves_the_draft_and_reading_position () =
  scenario
    [ Act "use crate::app::owned_transcript::tests::attach_thread;";
      Act "use crate::app::owned_transcript::tests::buffer_text;";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels( \
      ).await;";
      Setup "let mut server = Box::pin(crate::start_embedded_app_server_for \
      _picker(&app.config)).await?;";
      Check "assert!(app.backend_registry.observe(server.backend_id(), id)) \
      ;";
      Check "assert!(first.starts_with(\"Response row\"));";
      Check "assert_eq!( app.chat_widget.composer_text_with_pending(), \"Ke \
      ep this draft\" );";
      Snapshot "for (label, size, center_focused) in [ (\"Wide Command Center \
      \", wide, true), (\"Wide conversation\", wide, false), ..." ]

(* src/app/agent_center_tests.rs:2308 *)
let grouping_header_fits_directory_and_a_custom_chord_in_the_dock () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let config = toml::from_str(\"[agents]\\ntoggle_grouping = 'f1 \
      1 g'\").unwrap();";
      Act "app.keymap = RuntimeKeymap::from_config(&config).unwrap();";
      Act "app.agents_overview.view_state.lock().unwrap().grouping = Agen \
      tsOverviewGrouping::Directory;";
      Snapshot "insta::assert_snapshot!(headers.join(\"\\n\"), @\" 24 columns: \
       Group: Directory 36 columns: Command Center Directory..." ]

(* src/app/agent_center_tests.rs:2326 *)
let search_sort_tab_respects_configured_list_bindings_and_rename () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let id = ThreadId::from_u128( 101);";
      Act "app.keymap = RuntimeKeymap::from_config(&config).unwrap();";
      Act "view.handle_key_event(KeyCode::Char('/').into());";
      Check "assert!( search.contains(&format!(\"Group: Project {group_key} \
      \")), \"{search}\" );";
      Check "assert!(!search.contains(\"x open\"), \"{search}\");";
      Check "assert_eq!( app.agents_overview .view_state .lock() .unwrap()  \
      .effective_search_sort(), HistorySort::Updated );";
      Check "assert!(!screen(&view, 88, 16).contains(\"Tab sort\"));" ]

(* src/app/agent_center_tests.rs:2384 *)
let chord_cancellation_reaches_docked_rename () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.chat_widget.toggle_vim_mode_and_notify();";
      Setup "let mut view = app.agents_overview_view( vec![overview_thread( \
       ThreadId::new(), None, \"one two three\", ThreadSta...";
      Act "for key in [ KeyCode::Char('r'), KeyCode::Esc, KeyCode::Char(' \
      0'), KeyCode::Char('2'), ] { view.handle_key_event...";
      Check "for ch in ['d', 'w'] { view.handle_key_event(KeyCode::Char(ch) \
      .into()); } assert!(screen(view, 88, 16).contains(..." ]

(* ---- src/app/agent_navigation.rs ---- *)

(* src/app/agent_navigation.rs:501 *)
let populated_state () =
  scenario
    [ Setup "let mut state = AgentNavigationState::default();";
      Setup "let main_thread_id = ThreadId::from_string(\"00000000-0000-000 \
      0-0000-000000000101\").expect(\"valid thread\");";
      Act "state.upsert( main_thread_id, None, None, false, );";
      Act "state.upsert( first_agent_id, Some(\"Robie\".to_string()), Som \
      e(\"explorer\".to_string()), false, );" ]

(* src/app/agent_navigation.rs:533 *)
let upsert_preserves_first_seen_order () =
  scenario
    [ Setup "let (mut state, main_thread_id, first_agent_id, second_agent_i \
      d) = populated_state();";
      Act "state.upsert( first_agent_id, Some(\"Robie\".to_string()), Som \
      e(\"worker\".to_string()), true, );";
      Check "assert_eq!( state.ordered_thread_ids(), vec![main_thread_id, f \
      irst_agent_id, second_agent_id] );" ]

(* src/app/agent_navigation.rs:550 *)
let parent_owned_state_is_removed_with_thread_metadata () =
  scenario
    [ Setup "let (mut state, _main_thread_id, first_agent_id, second_agent_ \
      id) = populated_state();";
      Act "state.mark_parent_owned(first_agent_id);";
      Check "assert!(state.is_parent_owned(first_agent_id));";
      Act "state.remove(first_agent_id);";
      Check "assert!(!state.is_parent_owned(first_agent_id));";
      Check "assert!(!state.is_parent_owned(second_agent_id));" ]

(* src/app/agent_navigation.rs:564 *)
let picker_refresh_rejects_responses_from_before_clear () =
  scenario
    [ Setup "let mut state = AgentNavigationState::default();";
      Setup "let thread_id = ThreadId::new();";
      Check "assert_eq!(state.begin_picker_refresh(thread_id), None);";
      Act "state.clear();";
      Check "assert!( state .finish_picker_refresh(thread_id, stale_request \
      ) .is_none() );";
      Check "assert!( state .finish_picker_refresh(thread_id, current_reque \
      st) .is_some() );";
      Act "state.set_picker_thread_visibility(ThreadId::new(), AgentPicke \
      rThreadVisibility::Hidden);";
      Check "assert!(state.picker_excluded_threads.is_empty());" ]

(* src/app/agent_navigation.rs:592 *)
let adjacent_thread_id_wraps_in_spawn_order () =
  scenario
    [ Setup "let (state, main_thread_id, first_agent_id, second_agent_id) = \
       populated_state();";
      Check "assert_eq!( state.adjacent_thread_id(Some(second_agent_id), Ag \
      entNavigationDirection::Next), Some(main_thread_id...";
      Check "assert_eq!( state.adjacent_thread_id(Some(second_agent_id), Ag \
      entNavigationDirection::Previous), Some(first_agen...";
      Check "assert_eq!( state.adjacent_thread_id(Some(main_thread_id), Age \
      ntNavigationDirection::Previous), Some(second_agen...";
      Setup "let mut state = state;";
      Act "state.set_agent_path(first_agent_id, Some(\"/root/first\".to_s \
      tring()));";
      Act "state.set_picker_thread_visibility(first_agent_id, AgentPicker \
      ThreadVisibility::Hidden);";
      Check "assert!( state .ordered_path_backed_subagent_threads(Some(main \
      _thread_id)) .is_empty() );" ]

(* src/app/agent_navigation.rs:619 *)
let picker_subtitle_mentions_shortcuts () =
  scenario
    [ Setup "let previous: Span<'static> = previous_agent_shortcut().into() \
      ;";
      Setup "let next: Span<'static> = next_agent_shortcut().into();";
      Check "assert!(subtitle.contains(previous.content.as_ref()));";
      Check "assert!(subtitle.contains(next.content.as_ref()));" ]

(* src/app/agent_navigation.rs:629 *)
let active_agent_label_tracks_current_thread () =
  scenario
    [ Setup "let (state, main_thread_id, first_agent_id, _) = populated_sta \
      te();";
      Check "assert_eq!( state.active_agent_label(Some(first_agent_id), Som \
      e(main_thread_id)), Some(\"Robie [explorer]\".to_str...";
      Check "assert_eq!( state.active_agent_label(Some(main_thread_id), Som \
      e(main_thread_id)), Some(\"Main [default]\".to_strin..." ]

(* ---- src/app/agent_status_feed_tests.rs ---- *)

(* src/app/agent_status_feed_tests.rs:8 *)
let agent_status_uses_bounded_buffered_activity () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new( 8);";
      Act "store.push_notification(ServerNotification::ItemCompleted( Ite \
      mCompletedNotification::new( \"thread-child\".to_str...";
      Act "store.push_notification(ServerNotification::ItemCompleted( Ite \
      mCompletedNotification::new( \"thread-child\".to_str...";
      Setup "let preview = AgentStatusThreadPreview::from_store(\"/root/rev \
      iewer\".to_string(), &store);";
      Snapshot "insta::assert_snapshot!(rendered, @r###\" /subagents Sub-agent \
      s running • `/root/reviewer` $ cargo test -p codex-...";
      Check "assert!(!rendered.contains(\"unbounded output\"));" ]

(* src/app/agent_status_feed_tests.rs:78 *)
let agent_status_uses_reasoning_summaries_only () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new( 8);";
      Act "store.push_notification(ServerNotification::ItemCompleted( Ite \
      mCompletedNotification::new( \"thread-child\".to_str...";
      Act "store.push_notification(ServerNotification::ItemCompleted( Ite \
      mCompletedNotification::new( \"thread-child\".to_str...";
      Setup "let preview = AgentStatusThreadPreview::from_store(\"/root/rev \
      iewer\".to_string(), &store);";
      Snapshot "insta::assert_snapshot!(rendered, @r###\" /subagents Sub-agent \
      s running • `/root/reviewer` safe summary \"###);";
      Check "assert!(!rendered.contains(\"hidden raw reasoning\"));";
      Check "assert!(!rendered.contains(\"raw-only reasoning\"));" ]

(* ---- src/app/agents_overview_action_progress_tests.rs ---- *)

(* src/app/agents_overview_action_progress_tests.rs:17 *)
let dashboard_accepts_more_archives_while_delete_stays_modal () =
  scenario
    [ Snapshot "for (action, snapshot) in [ (AgentsOverviewAction::Archive, \" \
      archive_progress\"), (AgentsOverviewAction::Delete, ..." ]

(* src/app/agents_overview_action_progress_tests.rs:142 *)
let drain_archives () =
  scenario
    [ Setup "let (_tx, mut events) = tokio::sync::mpsc::unbounded_channel() \
      ;";
      Act "while !self.threads.overview.pending_archives.is_empty() { let \
       event = self.saved_openings.next_event(&mut event..." ]

(* ---- src/app/agents_overview_actions.rs ---- *)

(* src/app/agents_overview_actions.rs:753 *)
let progress_tests_decl =
  "mod progress_tests;"

(* ---- src/app/agents_overview_actions_tests.rs ---- *)

(* src/app/agents_overview_actions_tests.rs:21 *)
let pin_action_updates_shared_section_state () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "crate::app::test_support::use_modal_agents_overview(&mut app);";
      Setup "let (tx, mut rx) = tokio::sync::mpsc::unbounded_channel();";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Check "for pinned in [true, false] { app.refresh_agents_overview_thre \
      ads(&app_server); app.track_agents_overview_notifi..." ]

(* src/app/agents_overview_actions_tests.rs:114 *)
let failed_archive_preflight_resumes_only_unresolved_tools () =
  scenario
    [ Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_protocol::ServerRequestResolvedNotificati \
      on;";
      Setup "let wait = Duration::from_secs( 5);";
      Check "for answered in [\"other\", \"call-2\"] { let mut app = make_t \
      est_app().await; let (_tx, mut events) = tokio::sync::..." ]

(* src/app/agents_overview_actions_tests.rs:211 *)
let cloud_archive_preserves_attached_child_and_other_tasks () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Setup "let mut app = make_test_app().await;";
      Setup "let parent = ThreadId::new();";
      Snapshot "insta::assert_snapshot!(render_bottom_popup(&app.chat_widget,  \
      80), @\" Archive “Cloud parent”? › Ke This stops an...";
      Check "for id in [parent, other] { assert!(app.backend_registry.obser \
      ve(owner, id)); assert!(app.eligible_cloud_row(own...";
      Check "assert!(app.threads.overview.is_archiving(&parent));";
      Check "assert!(!app.chat_widget.has_active_view());" ]

(* src/app/agents_overview_actions_tests.rs:345 *)
let pin_completion_cancels_the_originating_backends_stale_refresh () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut app_server = crate::start_embedded_app_server_for_pick \
      er(&app.config).await?;";
      Act "app.backend_registry.observe(backend_id, thread_id);";
      Act "app.agents_overview .pins_by_backend .insert(backend_id, Overv \
      iewPins::shared(Vec::new()));";
      Check "assert_eq!(app.agents_overview.active_refresh, None);";
      Check "assert_eq!( app.agents_overview.pins_by_backend[&backend_id].s \
      hared, SharedPins::Listed(vec![thread_id]) );" ]

(* src/app/agents_overview_actions_tests.rs:383 *)
let archive_confirmation_number_keys_act_immediately () =
  scenario
    [ Check "for key in ['1', '2'] { let (mut app, mut rx, _op_rx) = crate: \
      :app::tests::make_test_app_with_channels().await; ..." ]

(* src/app/agents_overview_actions_tests.rs:421 *)
let lifecycle_shortcuts_target_filtered_task_in_any_state () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.agents.archive = Some(KeybindingsSpec::One(KeybindingSp \
      ec(\"f5\".into())));";
      Act "keymap.agents.delete = Some(KeybindingsSpec::One(KeybindingSpe \
      c(\"f6\".into())));";
      Check "for status in [ ThreadStatus::Idle, ThreadStatus::NotLoaded, T \
      hreadStatus::Active { active_flags: Vec::new(), },..." ]

(* src/app/agents_overview_actions_tests.rs:483 *)
let archiving_selects_the_next_displayed_task () =
  scenario
    [ Snapshot "for action in [AgentsOverviewAction::Archive, AgentsOverviewAc \
      tion::Delete] { let mut selections = Vec::new(); f..." ]

(* src/app/agents_overview_actions_tests.rs:650 *)
let finish_cloud_archive () =
  scenario
    [ Check "assert!(matches!(call.operation, CloudOperation::Request(reque \
      st) if matches!(request.as_ref(), ClientRequest::T...";
      Act "call.response.send(Ok(Ok(serde_json::json!({})))).unwrap();" ]

(* src/app/agents_overview_actions_tests.rs:658 *)
let archiving_local_task_keeps_cloud_chat_and_page_in_flight () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels( \
      ).await;";
      Setup "let app_server = crate::start_embedded_app_server_for_picker(& \
      app.config).await?;";
      Act "app.backend_registry = BackendRegistry::new(HashSet::from([for \
      eign]));";
      Act "app.backend_registry.connect(&cloud);";
      Snapshot "insta::assert_snapshot!(choice.trim(), @\"2. Archive task and  \
      child agents\");";
      Check "assert_eq!(app.task_root, Some(foreign.thread(foreign_thread)) \
      );";
      Check "assert_eq!(app.chat_widget.capture_thread_input_state(), draft \
      );";
      Check "assert!(commands.try_recv().is_err());" ]

(* src/app/agents_overview_actions_tests.rs:775 *)
let run_agents_overview_action () =
  scenario
    [ Act "self.run_agents_overview_action_with_login(tui, server, id, ac \
      tion, async |_| true) .await" ]

(* src/app/agents_overview_actions_tests.rs:788 *)
let local_archives_finish_while_cloud_waits_for_login_and_for_its_reply () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut local = crate::start_embedded_app_server_for_picker(&a \
      pp.config).await?;";
      Act "app.backend_registry = BackendRegistry::new([owner].into());";
      Act "app.backend_registry.connect(&local);";
      Snapshot "insta::assert_snapshot!(choice.trim(), @\"2. Archive task\");";
      Check "assert!(commands.try_recv().is_err());";
      Check "let mut archive_local = async |app: &mut App, thread_id| -> Re \
      sult<()> { let slot = app .overview_archive_sessio...";
      Check "assert!(app.threads.overview.archived_threads.contains(&cloud_ \
      id));" ]

(* src/app/agents_overview_actions_tests.rs:899 *)
let archive_completion_respects_backend_and_restored_children () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut app_server = crate::start_embedded_app_server_for_pick \
      er(&app.config).await?;";
      Act "app.bind_test_backend(app_server.backend_id());";
      Act "app.backend_registry.connect(&app_server);";
      Check "for backend_id in [selected_key.backend_id, foreign] { let eve \
      nt = AppEvent::ArchiveFinished { backend_id, threa...";
      Check "assert!(app.threads.overview.refresh_thread_ids.contains(&chil \
      d));";
      Check "assert_eq!(app.threads.input_states, retained);";
      Check "assert_eq!(app.chat_widget.capture_thread_input_state(), Some( \
      draft));" ]

(* src/app/agents_overview_actions_tests.rs:947 *)
let quit_during_cloud_login_waits_for_the_confirmed_archive () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let owner = BackendId::new();";
      Act "app.backend_registry = BackendRegistry::new([owner].into());";
      Act "app.run_agents_overview_action_with_login( &mut tui, &mut clou \
      d, id, AgentsOverviewAction::Archive, async |_| { ...";
      Check "assert_eq!(warnings, Vec::<String>::new());";
      Check "assert!(app.threads.overview.removed_threads.contains(&id));" ]

(* src/app/agents_overview_actions_tests.rs:979 *)
let resume_all_lists_the_other_backend_while_cloud_waits_for_voice_reset () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (other, mut other_calls, _other_events) = overview_session \
      _stub(app.selected_backend_id(), ThreadParamsMode:...";
      Act "tui.set_alt_screen_enabled( false);";
      Act "tui.pause_events();";
      Check "assert!(!app.resume_picker_ready());";
      Check "assert_eq!(app.take_voice_stop(), Some(id));";
      Check "assert!(!app.resume_picker_ready());";
      Check "assert!(app.resume_picker_ready());" ]

(* src/app/agents_overview_actions_tests.rs:1044 *)
let archiving_a_cloud_row_requires_its_connected_login () =
  scenario
    [ Act "use Login::*;";
      Act "enum Login { Stale, Stalled, Revoked, BeforeReset, DuringStop, \
       AtDispatch, } let mut app = make_test_app().await;";
      Setup "let owner = BackendId::new();";
      Setup "let (mut cloud, mut commands, _events) = overview_session_stub \
      (owner, ThreadParamsMode::Cloud);";
      Check "assert!( app.overview_archive_session(&backends, unknown) .awa \
      it .is_err() );";
      Check "assert_eq!(backends.session_at(slot).backend_id(), owner);";
      Check "assert_eq!(app.agents_overview.active_refresh, None);";
      Check "for case in [Stale, Stalled, Revoked, BeforeReset, DuringStop, \
       AtDispatch] { app.update_cloud_rows(&tui, &backen..." ]

(* src/app/agents_overview_actions_tests.rs:1153 *)
let external_removals_preserve_adjacent_selection () =
  scenario
    [ Check "for grouping in [ AgentsOverviewGrouping::Project, AgentsOverv \
      iewGrouping::Directory, AgentsOverviewGrouping::St..." ]

(* src/app/agents_overview_actions_tests.rs:1253 *)
let hiding_tasks_keeps_selection_adjacent_in_display_order () =
  scenario
    [ Setup "let (mut app, mut rx, _op_rx) = crate::app::tests::make_test_a \
      pp_with_channels().await;";
      Setup "let mut app_server = crate::start_embedded_app_server_for_pick \
      er(&app.config).await?;";
      Act "app.bind_task_root(ThreadId::from_u128( 1));";
      Act "app.threads.overview.threads = threads .iter() .map(|thread| { \
       ( ThreadId::from_string(&thread.id).unwrap(), Som...";
      Snapshot "for grouping in [ AgentsOverviewGrouping::Project, AgentsOverv \
      iewGrouping::Directory, AgentsOverviewGrouping::St..." ]

(* src/app/agents_overview_actions_tests.rs:1385 *)
let hiding_rename_target_does_not_transfer_draft_to_neighbor () =
  scenario
    [ Setup "let (mut app, mut rx, _op_rx) = crate::app::tests::make_test_a \
      pp_with_channels().await;";
      Setup "let mut app_server = crate::start_embedded_app_server_for_pick \
      er(&app.config).await?;";
      Act "keymap.agents.hide = Some(KeybindingsSpec::One(KeybindingSpec( \
      \"f7\".into())));";
      Act "app.keymap = RuntimeKeymap::from_config(&keymap).unwrap();";
      Check "{ let state = app.agents_overview.view_state.lock().unwrap();  \
      assert_eq!( (state.rename_target.is_some(), state....";
      Check "assert!( !std::iter::from_fn(|| rx.try_recv().ok()) .any(|even \
      t| matches!(event, AppEvent::RenameAgentsOverviewT..." ]

(* src/app/agents_overview_actions_tests.rs:1440 *)
let hidden_task_stays_hidden_through_activity_and_seed_until_explicit_resume () =
  scenario
    [ Setup "let (mut app, mut rx, _op_rx) = crate::app::tests::make_test_a \
      pp_with_channels().await;";
      Setup "let mut app_server = crate::start_embedded_app_server_for_pick \
      er(&app.config).await?;";
      Act "app.enqueue_primary_thread_session(started.session, started.tu \
      rns) .await?;";
      Act "app.threads .overview .threads .insert(id, Some(thread.clone() \
      ));";
      Check "assert_eq!( app.agents_overview_view(vec![thread.clone()], Non \
      e) .thread_ids(), Vec::<ThreadId>::new() );";
      Check "assert_eq!(app.root_thread_id(), Some(id));";
      Check "assert_eq!( app.agents_overview_view(vec![thread], None) .thre \
      ad_ids(), vec![id] );" ]

(* src/app/agents_overview_actions_tests.rs:1528 *)
let rejected_delete_preserves_a_live_attachment_and_draft () =
  scenario
    [ Setup "let (mut app, _rx, _op_rx) = crate::app::tests::make_test_app_ \
      with_channels().await;";
      Act "app.config.ephemeral = true;";
      Setup "let mut app_server = crate::start_embedded_app_server_for_pick \
      er(&app.config).await?;";
      Act "app.bind_test_backend(app_server.backend_id());";
      Check "assert_eq!( (app.root_thread_id(), app.chat_widget.thread_id() \
      ), (Some(id), Some(id)) );";
      Check "assert_eq!(app.chat_widget.capture_thread_input_state(), draft \
      );";
      Check "assert!(render_bottom_popup(&app.chat_widget, 80).contains(\"C \
      ould not delete task\"));" ]

(* src/app/agents_overview_actions_tests.rs:1561 *)
let lifecycle_removes_background_and_current_tasks_without_losing_the_dashboard () =
  scenario
    [ Snapshot "for (action, snapshot, attach_child) in [ (AgentsOverviewActio \
      n::Archive, \"archive_task\", false), (AgentsOvervie..." ]

(* src/app/agents_overview_actions_tests.rs:2004 *)
let fork_shortcut_respects_metadata_editing () =
  scenario
    [ Setup "let (app, mut rx, _) = crate::app::tests::make_test_app_with_c \
      hannels().await;";
      Setup "let target = ThreadId::new();";
      Check "for editor in ['r', '/'] { view.handle_key_event(KeyCode::Char \
      (editor).into()); view.handle_key_event(KeyCode::C...";
      Check "assert!( matches!(rx.try_recv(), Ok(AppEvent::ForkAgentsOvervi \
      ewThread { thread_id }) if thread_id == target) );" ]

let all_scenarios =
  [ escape_returns_to_a_chat_that_is_still_starting ();
    live_center_navigation_and_complete_hints ();
    live_center_fixed_shortcuts_yield_to_configured_actions ();
    live_center_hints_follow_configured_bindings ();
    live_center_search_row_appears_only_while_editing ();
    empty_search_moves_archives_below_active_groups_and_opens_them_by_id ();
    backspace_edits_search_and_rename_without_deleting_tasks ();
    overview_clears_voice_badge_after_async_close ();
    live_center_show_more_navigation_search_and_loading ();
    workspace_navigation_preserves_the_draft_and_reading_position ();
    grouping_header_fits_directory_and_a_custom_chord_in_the_dock ();
    search_sort_tab_respects_configured_list_bindings_and_rename ();
    chord_cancellation_reaches_docked_rename ();
    populated_state ();
    upsert_preserves_first_seen_order ();
    parent_owned_state_is_removed_with_thread_metadata ();
    picker_refresh_rejects_responses_from_before_clear ();
    adjacent_thread_id_wraps_in_spawn_order ();
    picker_subtitle_mentions_shortcuts ();
    active_agent_label_tracks_current_thread ();
    agent_status_uses_bounded_buffered_activity ();
    agent_status_uses_reasoning_summaries_only ();
    dashboard_accepts_more_archives_while_delete_stays_modal ();
    drain_archives ();
    pin_action_updates_shared_section_state ();
    failed_archive_preflight_resumes_only_unresolved_tools ();
    cloud_archive_preserves_attached_child_and_other_tasks ();
    pin_completion_cancels_the_originating_backends_stale_refresh ();
    archive_confirmation_number_keys_act_immediately ();
    lifecycle_shortcuts_target_filtered_task_in_any_state ();
    archiving_selects_the_next_displayed_task ();
    finish_cloud_archive ();
    archiving_local_task_keeps_cloud_chat_and_page_in_flight ();
    run_agents_overview_action ();
    local_archives_finish_while_cloud_waits_for_login_and_for_its_reply ();
    archive_completion_respects_backend_and_restored_children ();
    quit_during_cloud_login_waits_for_the_confirmed_archive ();
    resume_all_lists_the_other_backend_while_cloud_waits_for_voice_reset ();
    archiving_a_cloud_row_requires_its_connected_login ();
    external_removals_preserve_adjacent_selection ();
    hiding_tasks_keeps_selection_adjacent_in_display_order ();
    hiding_rename_target_does_not_transfer_draft_to_neighbor ();
    hidden_task_stays_hidden_through_activity_and_seed_until_explicit_resume ();
    rejected_delete_preserves_a_live_attachment_and_draft ();
    lifecycle_removes_background_and_current_tasks_without_losing_the_dashboard ();
    fork_shortcut_respects_metadata_editing () ]

(* ---- executable semantic pins ---- *)
let agent_center_navigation_overview_actions_pin =
  let module A = Codex_app_agent_navigation_workspace in
  let st =
    A.upsert A.empty_navigation ~id:"main" ~nickname:None
      ~role:None ~is_closed:false
  in
  let st =
    A.upsert st ~id:"first" ~nickname:(Some " Robie ")
      ~role:(Some "explorer") ~is_closed:false
  in
  let st =
    A.upsert st ~id:"second" ~nickname:(Some "Bob")
      ~role:(Some "worker") ~is_closed:false
  in
  let st =
    A.upsert st ~id:"first" ~nickname:(Some "Robie")
      ~role:(Some "worker") ~is_closed:true
  in
  A.tracked_thread_ids st = [ "main"; "first"; "second" ]
  && A.adjacent_thread_id st ~current:(Some "second") A.Next
     = Some "main"
  && A.adjacent_thread_id st ~current:(Some "second")
       A.Previous = Some "first"
  && A.adjacent_thread_id st ~current:(Some "main")
       A.Previous = Some "second"
  && A.active_agent_label st ~current:(Some "first")
       ~root:(Some "main") = Some "Robie [worker]"
  && A.active_agent_label st ~current:(Some "main")
       ~root:(Some "main") = Some "Main [default]"
  && A.picker_subtitle
     = "Select an agent to watch. alt+Left previous, \
        alt+Right next."
  && (let st = A.mark_parent_owned st "first" in
      A.is_parent_owned st "first"
      && not (A.is_parent_owned (A.remove_thread st "first")
                "first")
      && not (A.is_parent_owned
                (A.clear_navigation
                   (A.mark_parent_owned st "second"))
                "second"))
  && (let st, req =
        A.begin_picker_refresh A.empty_navigation ~root:"t"
          ~request_id:"r1"
      in
      req = Some "r1"
      && snd (A.begin_picker_refresh st ~root:"t"
                ~request_id:"r2") = None
      && snd (A.finish_picker_refresh
                (A.clear_navigation st) ~root:"t"
                ~request_id:"r1") = None)
