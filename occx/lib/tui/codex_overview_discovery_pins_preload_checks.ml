(* codex overview discovery pins preload checks: body transcription.
   Upstream: agents-overview discovery, cloud pins and preload tests
   at 52baeae (38 declarations), as ordered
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

(* ---- src/app/agents_overview_discovery_tests.rs ---- *)

(* src/app/agents_overview_discovery_tests.rs:39 *)
let rapid_search_edits_share_a_blocked_first_page () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().a \
      wait;";
      Setup "let owner = BackendId::new();";
      Act "app.bind_test_backend(owner);";
      Act "app.backend_registry.connect(&cloud);";
      Check "assert!(matches!(event, AppEvent::SearchAgentsOverview(..)));";
      Check "for character in ['l', 'p', 'h', 'a'] { view.handle_key_event( \
      KeyCode::Char(character).into()); let event = even...";
      Check "assert!( commands.try_recv().is_err(), \"search issued a dupli \
      cate page\" );";
      Snapshot "insta::assert_snapshot!(titles.join(\"\\n\"), @\"Alpha Alpha n \
      otes\");" ]

(* src/app/agents_overview_discovery_tests.rs:136 *)
let deferred_subagent_backfill_replays_parked_request () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let root_id = ThreadId::new();";
      Act "attach_thread(&mut app, root_id);";
      Act "app.bind_task_root(root_id);";
      Check "assert!( app.threads .overview .dispatched_requests .contains_ \
      key(&child_id) );";
      Check "let serve_backfill = async { let list = commands.recv().await. \
      expect(\"loaded thread list request\"); assert!(matc...";
      Check "assert!( app.threads .pending_app_server_requests .contains_se \
      rver_request(&request) );" ]

(* src/app/agents_overview_discovery_tests.rs:208 *)
let overview_refresh_grows_visible_history_and_preserves_the_show_more_cursor () =
  scenario
    [ Setup "let (client, mut commands, _events) = CloudClient::channel( 1) \
      ;";
      Setup "let handle = AppServerClient::Cloud(client).request_handle();";
      Check "for (history_limit, cursor, page) in pages { let range = page. \
      as_ref().map_or(0..0, |(range, _)| range.clone());...";
      Check "assert!(!discovery.has_more());" ]

(* src/app/agents_overview_discovery_tests.rs:289 *)
let overview_discovers_an_unopened_cloud_backend_and_finishes_its_pages () =
  scenario
    [ Act "Box::pin(open_discovered_cloud_thread(CloudOpen::Active)).awai \
      t" ]

(* src/app/agents_overview_discovery_tests.rs:294 *)
let stale_cloud_row_opens_archived_history_until_user_restores_it () =
  scenario
    [ Act "Box::pin(open_discovered_cloud_thread(CloudOpen::Archived)).aw \
      ait" ]

(* src/app/agents_overview_discovery_tests.rs:299 *)
let archived_cloud_recovery_notification_cannot_repeat_an_ambiguous_resume () =
  scenario
    [ Act "Box::pin(open_discovered_cloud_thread( CloudOpen::ResumeUnknow \
      nAfterUnarchive, )) .await" ]

(* src/app/agents_overview_discovery_tests.rs:306 *)
let open_discovered_cloud_thread () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().a \
      wait;";
      Act "crate::app::test_support::use_modal_agents_overview(&mut app);";
      Setup "let foreground = Box::pin(crate::start_embedded_app_server_for \
      _picker(&app.config)).await?;";
      Act "app.backend_registry = crate::app::backend_registry::BackendRe \
      gistry::new([cloud_owner].into());";
      Check "for ((id, name), offset) in local_ids .into_iter() .zip([\"New \
      er Local saved task\", \"Older Local saved task\"]) .z...";
      Check "let serve = tokio::spawn(async move { let mut list_calls = 0;  \
      let mut attached = false; let mut archived = scena...";
      Check "assert!(!app.agents_overview.initialized.contains(&cloud_owner \
      ));";
      Check "assert!(!app.agents_overview.visible_thread_ids.contains(&thre \
      ad_id));" ]

(* src/app/agents_overview_discovery_tests.rs:757 *)
let overview_cloud_search_filters_every_page_before_matching_titles () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().a \
      wait;";
      Setup "let owner = BackendId::new();";
      Act "app.bind_test_backend(owner);";
      Act "app.backend_registry.connect(&cloud);";
      Snapshot "insta::assert_snapshot!(titles.join(\"\\n\"), @\"CCA task Clou \
      d task\");" ]

(* src/app/agents_overview_discovery_tests.rs:842 *)
let attach_current_cloud_chat () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Act "attach_thread(app, thread_id);";
      Act "app.app_server_target = AppServerTarget::Cloud;";
      Check "assert!(app.backend_registry.observe(owner, thread_id));";
      Setup "let mut current = overview_thread( thread_id, None, \"Current  \
      Cloud chat\", ThreadStatus::Idle, );" ]

(* src/app/agents_overview_discovery_tests.rs:869 *)
let next_cloud_overview_list () =
  scenario
    [ Act "reject_cloud_pinned_list(commands).await;";
      Setup "let loaded = commands.recv().await.expect(\"Cloud loaded threa \
      ds\");";
      Check "assert!(matches!( loaded.operation, CloudOperation::Request(re \
      quest) if matches!(request.as_ref(), ClientRequest...";
      Act "loaded .response .send(Ok(Ok(json!({\"data\": [], \"nextCursor \
      \": null})))) .unwrap();" ]

(* src/app/agents_overview_discovery_tests.rs:885 *)
let overview_return_to_current_chat_cancels_the_cloud_list_and_allows_reopen () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().a \
      wait;";
      Setup "let owner = BackendId::new();";
      Act "crate::app::test_support::enable_side_retention(&mut app)?;";
      Act "app.local_settings.tui.animations = false;";
      Snapshot "for key in [KeyCode::Esc, KeyCode::Enter] { if key == KeyCode: \
      :Enter { crate::app::test_support::use_modal_agent..." ]

(* src/app/agents_overview_discovery_tests.rs:951 *)
let overview_recovers_a_cloud_task_after_a_missed_unarchive () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().a \
      wait;";
      Setup "let owner = BackendId::new();";
      Act "app.local_settings.tui.animations = false;";
      Act "tui.set_owned_screen( true)?;";
      Check "assert!(held_list.response.is_closed());";
      Check "assert!(matches!( read.operation, CloudOperation::Request(requ \
      est) if matches!(request.as_ref(), ClientRequest::...";
      Check "assert!(matches!( turns.operation, CloudOperation::Request(req \
      uest) if matches!(request.as_ref(), ClientRequest:...";
      Check "assert!(!screen.contains(\"Loading tasks\"));" ]

(* src/app/agents_overview_discovery_tests.rs:1110 *)
let resume_picker_cancels_a_held_cloud_show_more_page () =
  scenario
    [ Setup "let (mut app, _events, _) = make_test_app_with_channels().awai \
      t;";
      Setup "let owner = BackendId::new();";
      Act "app.app_server_target = AppServerTarget::Cloud;";
      Act "app.bind_test_backend(owner);";
      Check "assert_eq!(page, (vec![(row.clone(), false)], true));";
      Check "assert!(held_page.response.is_closed());";
      Check "assert!( matches!(list.operation, CloudOperation::Request(requ \
      est) if matches!(request.as_ref(), ClientRequest::..." ]

(* src/app/agents_overview_discovery_tests.rs:1164 *)
let navigation_without_an_unsubscribe_keeps_the_cloud_page () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let owner = BackendId::new();";
      Act "app.backend_registry.connect(&cloud);";
      Act "app.agents_overview.active_refresh = Some((request, owner));";
      Check "assert_eq!(app.agents_overview.active_refresh, Some((request,  \
      owner)));";
      Check "assert!(matches!( dropped.try_recv(), Err(tokio::sync::oneshot \
      ::error::TryRecvError::Empty) ));" ]

(* src/app/agents_overview_discovery_tests.rs:1190 *)
let selecting_a_loaded_cloud_root_releases_an_in_flight_inventory_page () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let owner = BackendId::new();";
      Act "attach_current_cloud_chat(&mut app, &cloud, owner, \"codex_clo \
      ud\");";
      Check "assert!(store.has_parked_turn());";
      Act "app.threads.parked_stores.insert( key, super::backend_threads: \
      :ParkedSubscription::new(Arc::clone(&replay_store)...";
      Check "let (handoff, ()) = tokio::time::timeout(Duration::from_secs(5 \
      ), async { tokio::join!(app.begin_loaded_handoff(&...";
      Check "assert!(handoff.is_none());";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"sou \
      rce draft\");" ]

(* src/app/agents_overview_discovery_tests.rs:1239 *)
let failed_cloud_blank_release_waits_for_navigation () =
  scenario
    [ Act "use futures::FutureExt;";
      Setup "let mut app = make_test_app().await;";
      Setup "let owner = BackendId::new();";
      Act "app.bind_test_backend(owner);";
      Check "assert!(app.backend_registry.observe(owner, id));";
      Check "for result in [Err(std::io::Error::other(\"busy\")), Ok(Ok(jso \
      n!(null)))] { app.bind_task_root(ThreadId::new()); l..." ]

(* src/app/agents_overview_discovery_tests.rs:1287 *)
let cycling_from_a_blank_cloud_task_releases_its_page_before_unsubscribe () =
  scenario
    [ Setup "let (mut app, _events, _) = make_test_app_with_channels().awai \
      t;";
      Setup "let local_settings = app.backend_settings();";
      Act "app.app_server_target = AppServerTarget::Cloud;";
      Act "app.bind_test_backend(owner);";
      Check "assert!(app.backend_registry.observe(owner, id));";
      Check "assert!(matches!(loaded.operation, CloudOperation::Request(req \
      uest) if matches!(request.as_ref(), ClientRequest:...";
      Check "assert!(app.agents_overview.cloud_rows.contains(owner.thread(i \
      d)));";
      Check "let (switched, ()) = tokio::time::timeout(Duration::from_secs( \
       10), async { tokio::join!( Box::pin(app.start_new..." ]

(* src/app/agents_overview_discovery_tests.rs:1368 *)
let overview_local_enter_drops_the_displayed_cloud_list_before_detach () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().a \
      wait;";
      Setup "let mut local = Box::pin(crate::start_embedded_app_server_for_ \
      picker(&app.config)).await?;";
      Act "local .thread_inject_items(local_id, vec![saved_item]) .await? \
      ;";
      Act "local_row.cwd = local_session.cwd.into();";
      Check "for (owner, id, row) in [ (local_owner, local_id, local_row.cl \
      one()), (cloud_owner, cloud_id, cloud_row.clone())...";
      Check "assert_eq!(first_page, (vec![(cloud_row.clone(), false)], true \
      ));";
      Check "assert_eq!( (target.backend_id, target.thread_id), (local_owne \
      r, local_id) );";
      Check "let detach = async { held_list.response.closed().await; let co \
      mmand = commands.recv().await.expect(\"outgoing Clo..." ]

(* src/app/agents_overview_discovery_tests.rs:1548 *)
let enter_overview_thread () =
  scenario
    [ Act "tui.pause_events();";
      Setup "let index = app .agents_overview .visible_thread_ids .iter() . \
      position(|id| *id == expected) .unwrap();";
      Act "for _ in 0..app.agents_overview.visible_thread_ids.len() { if  \
      app .chat_widget .selected_index_for_present_view(...";
      Check "tokio::time::timeout(Duration::from_secs( 10), async { loop {  \
      if let AppEvent::SelectAgentsOverviewThread { thre..." ]

(* src/app/agents_overview_discovery_tests.rs:1598 *)
let cloud_pins_keep_all_pages_without_a_local_source_query () =
  scenario
    [ Act "use codex_app_server_protocol::ThreadStatus::Idle;";
      Setup "let (cloud, mut commands, _events) = overview_session_stub(Bac \
      kendId::new(), ThreadParamsMode::Cloud);";
      Setup "let handle = cloud.request_handle();";
      Check "let pages = async { for (row, cursor, next) in [ (&rows[0], No \
      ne, Some(\"more\")), (&rows[1], Some(\"more\"), None),...";
      Check "assert_eq!(pins.unwrap().unwrap(), rows.map(|row| (row, false) \
      ));" ]

(* src/app/agents_overview_discovery_tests.rs:1632 *)
let reject_cloud_pinned_list () =
  scenario
    [ Setup "let command = commands.recv().await.expect(\"Cloud pinned thre \
      ads\");";
      Check "assert!(matches!( command.operation, CloudOperation::Request(r \
      equest) if matches!(request.as_ref(), ClientReques...";
      Act "command .response .send(Ok(Err(cloud_pinned_list_error()))) .u \
      nwrap();" ]

(* src/app/agents_overview_discovery_tests.rs:1646 *)
let cloud_pinned_list_error () =
  scenario
    [ Act "JSONRPCErrorError { code: -32601, message: \"Thread sections a \
      re not enabled.\".to_string(), data: None, }" ]

(* src/app/agents_overview_discovery_tests.rs:1654 *)
let next_cloud_page () =
  scenario
    [ Setup "let command = commands.recv().await.expect(\"Cloud inventory p \
      age\");";
      Setup "let CloudOperation::Request(request) = &command.operation else \
       { panic!(\"expected a Cloud request\"); };";
      Check "assert_eq!(params.sort_key, Some(ThreadSortKey::UpdatedAt));";
      Check "assert_eq!(params.cursor.as_deref(), cursor);";
      Check "assert_eq!(params.source_kinds, Some(Vec::new()));";
      Check "assert_eq!( params.originators.as_deref(), Some([\"codex_cloud \
      \".to_string(), \"codex_work_cca\".to_string()].as_sli...";
      Act "command" ]

(* src/app/agents_overview_discovery_tests.rs:1676 *)
let overview_parked_lifecycle_reseeds_and_ignores_the_canceled_page () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().a \
      wait;";
      Setup "let parked_owner = BackendId::new();";
      Act "app.backend_registry.connect(&parked);";
      Act "app.backend_registry.observe(parked_owner, archived_id);";
      Check "assert_ne!(replacement_request.unwrap().0, canceled_id);";
      Check "assert!(!overview.visible_thread_ids.contains(&archived_id));";
      Check "assert_eq!(app.agents_overview.active_refresh, replacement_req \
      uest);";
      Check "assert!(!app.threads.overview.threads.contains_key(&archived_i \
      d));" ]

(* src/app/agents_overview_discovery_tests.rs:1906 *)
let overview_show_more_refills_archived_rows_and_retries_without_losing_rows () =
  scenario
    [ Act "check_discovery( false).await?;";
      Act "check_discovery( true).await" ]

(* src/app/agents_overview_discovery_tests.rs:1911 *)
let check_discovery () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let rows: Vec<_> = (0..24) .map(|index| { let mut thread = ove \
      rview_thread( ThreadId::new(), None, &format!(\"Tas...";
      Act "reopened_pin.updated_at = rows[0].updated_at + 11;";
      Act "reopened_pin.recency_at = Some(reopened_pin.updated_at);";
      Check "let server = tokio::spawn(async move { let (stream, _) = liste \
      ner.accept().await?; let mut socket = tokio_tungst...";
      Check "if mixed_sources { let Some(AppEvent::AgentsOverviewThreadsLoa \
      ded { request_id, result }) = rx.recv().await else...";
      Check "assert!( !app.agents_overview .view_state .lock() .unwrap() .r \
      efresh_failed );";
      Check "assert_eq!(app.threads.overview.threads.len(), 10);" ]

(* src/app/agents_overview_discovery_tests.rs:2534 *)
let query_changes_keep_known_archives_out_of_delayed_dashboard_pages () =
  scenario
    [ Act "use crate::app::agents_overview_discovery::HistoryCursor;";
      Act "use crate::app::agents_overview_discovery::HistorySearch;";
      Setup "let mut app = make_test_app().await;";
      Setup "let session = crate::start_embedded_app_server_for_picker(&app \
      .config).await?;";
      Check "assert!(app.threads.overview.archived_threads.contains(&id));";
      Check "assert!(app.threads.overview.search_matches.is_empty());";
      Check "assert!(app.threads.overview.archived_threads.contains(&id));";
      Check "assert!(!app.threads.overview.threads.contains_key(&id));" ]

(* src/app/agents_overview_discovery_tests.rs:2656 *)
let finish_history_search () =
  scenario
    [ Act "while app .agents_overview .view_state .lock() .unwrap() .hist \
      ory .as_ref() .is_some_and(|s| s.loading) { let ev..." ]

(* src/app/agents_overview_discovery_tests.rs:2680 *)
let relevance_reranks_on_show_more_without_paging_again_for_a_visible_pin () =
  scenario
    [ Setup "let (mut app, mut events, _) = make_test_app_with_channels().a \
      wait;";
      Setup "let owner = BackendId::new();";
      Act "app.bind_test_backend(owner);";
      Act "app.backend_registry.connect(&cloud);";
      Check "for (cursor, data, next) in [ (None, &rows[..10], Some(\"next \
      \")), (Some(\"next\"), &rows[10..], None), ] { let serv...";
      Check "assert_eq!(opened, Some(newer));" ]

(* src/app/agents_overview_discovery_tests.rs:2792 *)
let next_open () =
  scenario
    [ Act "tokio::time::timeout(Duration::from_secs( 5), commands.recv()) \
       .await .ok() .flatten()" ]

(* src/app/agents_overview_discovery_tests.rs:2801 *)
let revealed_cloud_tasks_share_a_cap_and_prioritize_explicit_opens () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let owner = BackendId::new();";
      Act "app.app_server_target = AppServerTarget::Cloud;";
      Act "app.bind_test_backend(owner);";
      Check "assert!(ids.iter().all(register));";
      Check "assert!(subscribed(&app, 9) && !subscribed(&app, 10));";
      Check "while let Some(open) = next_open(&mut commands).await { held.p \
      ush(open); } assert_eq!(held.len(), 10);";
      Check "assert!(subscribed(&app, 126) && !subscribed(&app, 127) && sub \
      scribed(&app, 128));" ]

(* src/app/agents_overview_discovery_tests.rs:2877 *)
let cloud_preload_response () =
  scenario
    [ Act "json!({ \"thread\": row, \"model\": \"gpt-5.5\", \"modelProvid \
      er\": row.model_provider, \"cwd\": row.cwd, \"approvalPolicy\" \
      ..." ]

(* src/app/agents_overview_discovery_tests.rs:2886 *)
let full_cloud_list_checks_which_running_turns_the_worker_kept () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let owner = BackendId::new();";
      Act "app.app_server_target = AppServerTarget::Cloud;";
      Act "app.bind_test_backend(owner);";
      Check "for key in keys { assert!(app.backend_registry.observe(owner,  \
      key.thread_id)); } let hosts = &mut BackendSession...";
      Check "for &key in &keys[..128] { app.agents_overview.view().revealed \
      _threads.push(key); app.update_cloud_rows(tui, hos...";
      Check "assert!( matches!(select.operation, CloudOperation::SelectLoad \
      edThread(key) if key == id.to_string()) );";
      Check "assert!(!app.chat_widget.cloud_connection_pending());" ]

(* src/app/agents_overview_discovery_tests.rs:2995 *)
let filtering_out_stalled_cloud_tasks_releases_their_open_slots () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let owner = BackendId::new();";
      Act "app.app_server_target = AppServerTarget::Cloud;";
      Act "app.bind_test_backend(owner);";
      Check "let mut keys: [_; 33] = std::array::from_fn(|_| { let id = Thr \
      eadId::new(); assert!(app.backend_registry.observe...";
      Check "let mut show = async |visible: &[_], focus| { app.bind_thread_ \
      view(focus); if let Some(id) = focus { app.chat_wi...";
      Check "assert_eq!(held.len(), 32);";
      Check "assert!(show(&keys, None).await.is_empty());" ]

(* ---- src/app/agents_overview_pins_tests.rs ---- *)

(* src/app/agents_overview_pins_tests.rs:20 *)
let cloud_device_pins_keep_order_and_scope_after_search () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let file = pin_file(home.path(), (\"alice\", \"work\"));";
      Check "for id in [first, second, first] { save_device_pin(&file, id,  \
      true)?; } for viewer in [(\"bob\", \"work\"), (\"alice\"...";
      Act "pins.read_device(file.clone()).await?;";
      Check "assert_eq!(pins.target(shared), None);";
      Check "assert_eq!(pins.target(first), Some(PinTarget::Device));";
      Act "pins.shared = SharedPins::Disabled;";
      Check "assert_eq!(pins.target(shared), Some(PinTarget::Device));" ]

(* src/app/agents_overview_pins_tests.rs:83 *)
let unpin_retries_only_device_cleanup_after_cloud_succeeds () =
  scenario
    [ Act "use crate::app_event::AppEvent;";
      Act "use crate::chatwidget::tests::helpers::render_bottom_popup;";
      Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "assert!(app.backend_registry.observe(owner, id));";
      Check "assert!(matches!(command.operation, CloudOperation::Request(re \
      quest) if matches!(request.as_ref(), ClientRequest...";
      Check "assert_eq!(pins.target(id), Some(PinTarget::Device));";
      Check "assert_eq!(read_ids(&file)?, vec![id]);" ]

(* src/app/agents_overview_pins_tests.rs:153 *)
let inventory_retries_slow_pins_and_rechecks_cached_rows () =
  scenario
    [ Setup "let [slow, waiting, cached] = std::array::from_fn(|_| ThreadId \
      ::new());";
      Setup "let stalled = [slow].into_iter().chain((0..7).map(|_| ThreadId \
      ::new()));";
      Act "row.originator = Some(\"codex_cloud\".into());";
      Act "device .resolve([cached].into(), &mut threads, &mut page, refr \
      esh_all, stall) .await;";
      Check "assert_eq!(start.elapsed(), Duration::from_secs( 2));";
      Check "assert_eq!(requests, device.ids[..8]);";
      Check "assert_eq!(threads, OverviewThreads::from(expected));";
      Check "assert_eq!(requests.len(), 8);" ]

(* ---- src/app/agents_overview_preload_tests.rs ---- *)

(* src/app/agents_overview_preload_tests.rs:14 *)
let preview_is_scoped_to_owner_and_thread_and_discarded_on_discovery_reset () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let owner = BackendId::new();";
      Act "resource.ready().await.unwrap();";
      Check "assert_eq!(checked.snapshot(), None);";
      Check "assert!(checked.ready().await.is_err());";
      Check "assert_eq!(checked.snapshot(), None);";
      Act "target.backend_id = other_owner;";
      Check "assert!(preview(&app, &target).is_none());" ]

let all_scenarios =
  [ rapid_search_edits_share_a_blocked_first_page ();
    deferred_subagent_backfill_replays_parked_request ();
    overview_refresh_grows_visible_history_and_preserves_the_show_more_cursor ();
    overview_discovers_an_unopened_cloud_backend_and_finishes_its_pages ();
    stale_cloud_row_opens_archived_history_until_user_restores_it ();
    archived_cloud_recovery_notification_cannot_repeat_an_ambiguous_resume ();
    open_discovered_cloud_thread ();
    overview_cloud_search_filters_every_page_before_matching_titles ();
    attach_current_cloud_chat ();
    next_cloud_overview_list ();
    overview_return_to_current_chat_cancels_the_cloud_list_and_allows_reopen ();
    overview_recovers_a_cloud_task_after_a_missed_unarchive ();
    resume_picker_cancels_a_held_cloud_show_more_page ();
    navigation_without_an_unsubscribe_keeps_the_cloud_page ();
    selecting_a_loaded_cloud_root_releases_an_in_flight_inventory_page ();
    failed_cloud_blank_release_waits_for_navigation ();
    cycling_from_a_blank_cloud_task_releases_its_page_before_unsubscribe ();
    overview_local_enter_drops_the_displayed_cloud_list_before_detach ();
    enter_overview_thread ();
    cloud_pins_keep_all_pages_without_a_local_source_query ();
    reject_cloud_pinned_list ();
    cloud_pinned_list_error ();
    next_cloud_page ();
    overview_parked_lifecycle_reseeds_and_ignores_the_canceled_page ();
    overview_show_more_refills_archived_rows_and_retries_without_losing_rows ();
    check_discovery ();
    query_changes_keep_known_archives_out_of_delayed_dashboard_pages ();
    finish_history_search ();
    relevance_reranks_on_show_more_without_paging_again_for_a_visible_pin ();
    next_open ();
    revealed_cloud_tasks_share_a_cap_and_prioritize_explicit_opens ();
    cloud_preload_response ();
    full_cloud_list_checks_which_running_turns_the_worker_kept ();
    filtering_out_stalled_cloud_tasks_releases_their_open_slots ();
    cloud_device_pins_keep_order_and_scope_after_search ();
    unpin_retries_only_device_cleanup_after_cloud_succeeds ();
    inventory_retries_slow_pins_and_rechecks_cached_rows ();
    preview_is_scoped_to_owner_and_thread_and_discarded_on_discovery_reset () ]

(* ---- executable semantic pins ---- *)
let overview_discovery_pins_preload_pin =
  let module D = Codex_app_agents_overview_actions_discovery in
  D.dedupe_rows [ "a"; "b"; "a"; "c"; "b" ] = [ "a"; "b"; "c" ]
  && D.merge_batch_order [ (1, "a"); (3, "b"); (3, "c") ]
     = [ (3, "c"); (3, "b"); (1, "a") ]
  && D.batch_timestamp ~search_timestamp:(Some 9)
       ~recency_at:(Some 5) ~updated_at:2 = 9
  && D.batch_timestamp ~search_timestamp:None
       ~recency_at:None ~updated_at:2 = 2
  && D.matches_query ~title:"Fix Bug" ~name:"" ~cwd:"/tmp/x"
       ~query:"bug"
  && not (D.matches_query ~title:"Fix" ~name:"" ~cwd:"/tmp"
            ~query:"bug")
  && D.apply_search_page_plan ~page_search_id:3
       ~current_search_id:3
  && not (D.apply_search_page_plan ~page_search_id:2
            ~current_search_id:3)
  && D.pinned_cursor_plan ~seen:[ "c1" ] "c1"
     = Error D.repeated_cursor_wording
  && D.pin_ids ~shared:(D.Shared_listed [ "s" ])
       ~visible_device:[ "d" ] = [ "s"; "d" ]
  && D.update_ids [ "a" ] "b" ~pinned:true = [ "a"; "b" ]
  && D.update_ids [ "a"; "b" ] "a" ~pinned:false = [ "b" ]
  && D.bind_cloud_preview_plan ~key_matches:true
       ~has_preview:true
  && not (D.bind_cloud_preview_plan ~key_matches:false
            ~has_preview:true)
