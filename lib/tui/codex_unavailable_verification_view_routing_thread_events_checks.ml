(* codex unavailable verification view routing thread events checks: body transcription.
   Upstream: app tests (unavailable commands, user verification routes, view routing, voice merge, worktree terminals and thread events)
   at 52baeae (80 declarations), as ordered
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

(* ---- src/app/tests/unavailable_commands_tests.rs ---- *)

(* src/app/tests/unavailable_commands_tests.rs:8 *)
let cloud_shell_command_reports_error_and_allows_next_prompt () =
  scenario
    [ Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(thread_id));";
      Act "app.app_server_target = AppServerTarget::Cloud;";
      Act "app.configure_test_thread_quiet(thread_id);";
      Check "assert!(matches!(ops.try_recv()?, Op::UserTurn { .. }));" ]

(* src/app/tests/unavailable_commands_tests.rs:60 *)
let unavailable_thread_routes_local_and_recovery_commands () =
  scenario
    [ Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Setup "let id = ThreadId::new();";
      Act "app.bind_thread_view(Some(id));";
      Act "app.bind_task_root(id);";
      Act "app.app_server_target = AppServerTarget::Remote {";
      Check "assert_eq!(" ]

(* src/app/tests/unavailable_commands_tests.rs:194 *)
let unavailable_thread_new_and_clear_start_a_writable_session () =
  scenario
    [ Act "for (command, activity) in [\"/new\", \"/clear\"]";
      Act ".into_iter()";
      Act ".flat_map(|command| [\"idle\", \"review\", \"mcp\"].map(|activity| (command, activity)))";
      Act "{";
      Setup "let (mut app, mut events, _) = make_test_app_with_channels().await;";
      Check "assert_ne!(new_id, id, \"{command}\");" ]

(* src/app/tests/unavailable_commands_tests.rs:263 *)
let argument_popup_tracks_thread_availability_before_the_next_key () =
  scenario
    [ Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let id = ThreadId::new();";
      Act "app.bind_thread_view(Some(id));";
      Act "app.bind_task_root(id);";
      Act "app.app_server_target = AppServerTarget::Remote {";
      Check "assert!(!app.chat_widget.no_modal_or_popup_active());" ]

(* ---- src/app/tests/user_verification_routes_tests.rs ---- *)

(* src/app/tests/user_verification_routes_tests.rs:4 *)
let user_verification_server_request () =
  scenario
    [ Act "thread_id: ThreadId,";
      Act "request_id: i64,";
      Act ") -> ServerRequest {";
      Act "ServerRequest::McpServerElicitationRequest {";
      Act "request_id: AppServerRequestId::Integer(request_id)," ]

(* src/app/tests/user_verification_routes_tests.rs:25 *)
let next_submitted_thread_op () =
  scenario
    [ Act "app_event_rx: &mut tokio::sync::mpsc::UnboundedReceiver<AppEvent>,";
      Act ") -> (ThreadId, Op) {";
      Act "time::timeout(std::time::Duration::from_secs(/*secs*/ 1), async {";
      Act "loop {";
      Act "match app_event_rx.recv().await {" ]

(* src/app/tests/user_verification_routes_tests.rs:42 *)
let inactive_thread_user_verification_replays_queued_request_once () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let primary_thread_id = ThreadId::new();";
      Setup "let side_thread_id = ThreadId::new();";
      Setup "let thread_id = ThreadId::new();";
      Setup "let mut request = user_verification_server_request(thread_id, /*request_id*/ 11);";
      Check "assert!(!app.chat_widget.has_active_view());" ]

(* src/app/tests/user_verification_routes_tests.rs:106 *)
let side_toggle_surfaces_pending_verification_from_an_inactive_thread () =
  scenario
    [ Setup "let check_return = async |hide: bool| -> Result<()> {";
      Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut app_server =";
      Act "crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref()).await?;";
      Setup "let primary = app_server.start_thread(&app.config).await?;";
      Check "assert_eq!(app.active_thread_id(), Some(side_thread_id));" ]

(* src/app/tests/user_verification_routes_tests.rs:172 *)
let discarding_side_cancels_verification_and_ignores_late_proof () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut app_server =";
      Act "crate::start_embedded_app_server_for_picker(app.chat_widget.config_ref()).await?;";
      Setup "let primary_thread_id = ThreadId::new();";
      Setup "let side_thread_id = ThreadId::new();";
      Check "assert!(attempt.cancelled.is_cancelled());" ]

(* src/app/tests/user_verification_routes_tests.rs:226 *)
let inactive_thread_user_verification_preserves_foreground_stream () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let foreground_thread_id = ThreadId::new();";
      Setup "let thread_id = ThreadId::new();";
      Act "app.bind_task_root(foreground_thread_id);";
      Act "app.bind_thread_view(Some(foreground_thread_id));";
      Check "assert!(app.chat_widget.has_active_agent_stream());" ]

(* src/app/tests/user_verification_routes_tests.rs:353 *)
let active_thread_user_verification_cancels_through_original_request () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let request = user_verification_server_request(thread_id, /*request_id*/ 12);";
      Setup "let ServerRequest::McpServerElicitationRequest { request_id, params } = request else {";
      Act "panic!(\"elicitation request\")";
      Check "assert_eq!(submitted_thread_id, thread_id);" ]

(* ---- src/app/tests/view_routing_tests.rs ---- *)

(* src/app/tests/view_routing_tests.rs:25 *)
let make_routed_test_app () =
  scenario
    [ Act "-> Result<(Box<App>, tui::Tui, mpsc::UnboundedReceiver<AppEvent>)> {";
      Setup "let mut app = make_test_app().await;";
      Setup "let mut tui = make_test_tui()?;";
      Setup "let (tx, events) = mpsc::unbounded_channel();";
      Act "app.app_event_tx = AppEventSender::for_app(tx);" ]

(* src/app/tests/view_routing_tests.rs:35 *)
let live_app () =
  scenario
    [ Act "Box<App>,";
      Act "tui::Tui,";
      Act "AppServerSession,";
      Act "mpsc::UnboundedReceiver<AppEvent>,";
      Act ")> {" ]

(* src/app/tests/view_routing_tests.rs:47 *)
let park_root () =
  scenario
    [ Act "app: &mut App,";
      Act "tui: &mut tui::Tui,";
      Act "key: ThreadKey,";
      Act ") -> Result<ThreadId> {";
      Act "app.bind_test_backend(key.backend_id);";
      Check "assert!(requests.contains_key(&child));" ]

(* src/app/tests/view_routing_tests.rs:73 *)
let navigation_releases_older_idle_roots_but_keeps_working_roots () =
  scenario
    [ Act "check_idle_root_eviction(/*retain_current*/ false).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn cold_open_releases_idle_roots_while_retaining_the_current_task() -> Result<()> {";
      Act "check_idle_root_eviction(/*retain_current*/ true).await" ]

(* src/app/tests/view_routing_tests.rs:78 *)
let cold_open_releases_idle_roots_while_retaining_the_current_task () =
  scenario
    [ Act "check_idle_root_eviction(/*retain_current*/ true).await";
      Act "}";
      Act "async fn check_idle_root_eviction(retain_current: bool) -> Result<()> {";
      Setup "let (mut receiver, _tui, mut server, _events) = Box::pin(live_app()).await?;";
      Setup "let owner = server.backend_id();" ]

(* src/app/tests/view_routing_tests.rs:82 *)
let check_idle_root_eviction () =
  scenario
    [ Setup "let (mut receiver, _tui, mut server, _events) = Box::pin(live_app()).await?;";
      Setup "let owner = server.backend_id();";
      Setup "let oldest = owner.thread(ThreadId::new());";
      Setup "let newest = owner.thread(ThreadId::new());";
      Setup "let running = owner.thread(ThreadId::new());";
      Check "assert!(app.reset_thread_event_state_for(Some(next)).await);" ]

(* src/app/tests/view_routing_tests.rs:217 *)
let connector_changes_invalidate_parked_views_on_their_backend () =
  scenario
    [ Act "use crate::backend_id::BackendId;";
      Setup "let mut app = make_test_app().await;";
      Setup "let mut tui = make_test_tui()?;";
      Setup "let key = BackendId::new().thread(ThreadId::new());";
      Setup "let child = park_root(&mut app, &mut tui, key).await?;";
      Check "assert_eq!(view.parked.is_some(), retained);" ]

(* src/app/tests/view_routing_tests.rs:251 *)
let invalidated_root_unsubscribes_only_after_its_child_and_request_finish () =
  scenario
    [ Act "use super::session_lifecycle_requests::recorded_params;";
      Act "use super::session_lifecycle_requests::start_recording_app_server;";
      Act "core_test_support::skip_if_no_network!(Ok(()));";
      Setup "let (mut app, mut tui, _events) = make_routed_test_app().await?;";
      Setup "let (mut server, requests, proxy) = start_recording_app_server(";
      Check "assert!(app.thread_views.get(key).is_none());" ]

(* src/app/tests/view_routing_tests.rs:338 *)
let add_parked_widget () =
  scenario
    [ Setup "let key = app.thread_view_key(ThreadId::new());";
      Setup "let widget = widget(app, tui);";
      Setup "let sender = widget.event_sender().clone();";
      Act "app.insert_attached_widget(key, widget, app.task_root);";
      Act "(key, sender)" ]

(* src/app/tests/view_routing_tests.rs:346 *)
let queued_updates () =
  scenario
    [ Setup "let updates = &app.thread_views.get(key).unwrap().focus_updates;";
      Act "updates.iter().filter(|event| include(event)).collect()";
      Act "}";
      Act "fn row(text: &str) -> AppEvent {";
      Setup "let line = Line::from(text.to_owned());" ]

(* src/app/tests/view_routing_tests.rs:365 *)
let callbacks_follow_the_original_widget_until_replaced () =
  scenario
    [ Setup "let (mut app, mut tui, mut server, mut events) = Box::pin(live_app()).await?;";
      Setup "let original = app.chat_widget.event_sender().clone();";
      Act "original.send(row(\"before binding\"));";
      Setup "let first = app.thread_view_key(ThreadId::new());";
      Act "app.bind_thread_view(Some(first.thread_id));";
      Check "assert!(app.thread_views.switch(second).is_some());" ]

(* src/app/tests/view_routing_tests.rs:402 *)
let parked_editors_apply_account_updates_only_to_compatible_providers () =
  scenario
    [ Act "use codex_app_server_protocol::AccountUpdatedNotification;";
      Act "use codex_protocol::account::PlanType;";
      Setup "let (mut app, mut tui, server, _events) = Box::pin(live_app()).await?;";
      Setup "let compatible = server.backend_id().thread(ThreadId::new());";
      Setup "let external = server.backend_id().thread(ThreadId::new());";
      Check "assert_ne!(generation(&app), before);" ]

(* src/app/tests/view_routing_tests.rs:465 *)
let parked_tool_preserves_native_output_order () =
  scenario
    [ Act "use codex_app_server_protocol::DynamicToolCallOutputContentItem;";
      Act "use codex_app_server_protocol::DynamicToolCallStatus;";
      Setup "let (mut app, mut tui, mut server, mut events) = Box::pin(live_app()).await?;";
      Check "assert!(!tui.is_owned_screen());";
      Setup "let (main, agent) =" ]

(* src/app/tests/view_routing_tests.rs:534 *)
let parked_view_coalesces_refreshes_and_expires_navigation () =
  scenario
    [ Act "use AppEvent::RefreshStatusLineWorkspaceHeadline;";
      Setup "let (mut app, mut tui, mut server, mut events) = Box::pin(live_app()).await?;";
      Setup "let owner = server.backend_id();";
      Setup "let (key, sender) = add_parked_widget(&mut app, &mut tui);";
      Setup "let widget = &mut app.thread_views.get_mut(key).unwrap().chat_widget;";
      Check "assert_matches!(updates.as_slice(), [" ]

(* src/app/tests/view_routing_tests.rs:612 *)
let cloud_catalog () =
  scenario
    [ Setup "let skill = AccountSkill {";
      Act "name: name.into(),";
      Act "uri: Some(format!(\"skill://user/demo/{name}\")),";
      Act "description: None,";
      Act "plugin_name: None," ]

(* src/app/tests/view_routing_tests.rs:626 *)
let warm_cloud_editors_keep_their_own_plugin_picker_refresh () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudCommand;";
      Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_protocol::ClientRequest;";
      Check "assert!(" ]

(* src/app/tests/view_routing_tests.rs:741 *)
let parked_inventory_keeps_every_request_and_result () =
  scenario
    [ Act "use codex_app_server_protocol::McpServerStatusDetail::Full;";
      Act "use codex_app_server_protocol::McpServerStatusDetail::ToolsAndAuthOnly;";
      Setup "let (mut app, mut tui, mut server, mut events) = Box::pin(live_app()).await?;";
      Setup "let (key, sender) = add_parked_widget(&mut app, &mut tui);";
      Setup "let thread_id = Some(key.thread_id);";
      Check "assert_matches!(updates.as_slice(), [" ]

(* src/app/tests/view_routing_tests.rs:790 *)
let slow_cloud_login_hides_rows_until_the_same_check_finishes () =
  scenario
    [ Act "use crate::app::agents_overview::tests::overview_session_stub;";
      Setup "let (mut app, mut tui, mut events) = make_routed_test_app().await?;";
      Setup "let owner = crate::backend_id::BackendId::new();";
      Setup "let (mut server, _commands, _inbox) =";
      Act "overview_session_stub(owner, crate::ThreadParamsMode::Cloud);";
      Check "assert!(visible(&app));" ]

(* src/app/tests/view_routing_tests.rs:829 *)
let cloud_skill_lookup_survives_editor_replacement_and_stays_with_its_account () =
  scenario
    [ Act "use crate::app::agents_overview::tests::overview_session_stub;";
      Act "use crate::app::agents_overview_pins::PinError;";
      Act "use crate::app::backend_sessions::BackendSessions;";
      Act "use crate::backend_id::BackendId;";
      Act "use codex_app_server_protocol::AccountUpdatedNotification;";
      Check "assert_eq!(request(&app), request_id);" ]

(* src/app/tests/view_routing_tests.rs:999 *)
let widget_callbacks_preserve_connection_and_view_addresses () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut tui = make_test_tui()?;";
      Setup "let owner = crate::backend_id::BackendId::new();";
      Setup "let generation = Uuid::new_v4();";
      Act "app.backend_event_generations.insert(owner, generation);";
      Check "assert_matches!(app.accept_backend_completion(events.try_recv()?), Some(AppEvent::ThreadViewEvent { view_id, .. }) ..." ]

(* src/app/tests/view_routing_tests.rs:1023 *)
let parked_editors_revalidate_account_and_app_changes_on_their_backend () =
  scenario
    [ Act "use crate::app_event::ConnectorsSnapshot;";
      Act "use codex_app_server_protocol::AccountUpdatedNotification;";
      Act "use codex_app_server_protocol::AppListUpdatedNotification;";
      Setup "let (mut app, mut tui, mut server, mut events) = Box::pin(live_app()).await?;";
      Setup "let own = server.backend_id().thread(ThreadId::new());";
      Check "assert!(render_bottom_popup(&widget, /*width*/ 80).contains(\"Docs\"));" ]

(* src/app/tests/view_routing_tests.rs:1149 *)
let restoring_or_replacing_an_editor_recovers_undispatched_input_once () =
  scenario
    [ Act "for (prompt, replace) in [(\"!local prompt\", true), (\"/status\", true), (\"steer\", false)] {";
      Act "Box::pin(check_input_recovery(prompt, replace)).await?;";
      Act "}";
      Act "Ok(())";
      Act "}" ]

(* src/app/tests/view_routing_tests.rs:1156 *)
let check_input_recovery () =
  scenario
    [ Setup "let mode = crate::chatwidget::ThreadInputStateRestoreMode {";
      Act "preserve_in_flight_turn: false,";
      Act "};";
      Setup "let (mut app, mut tui, mut server, mut events) = Box::pin(live_app()).await?;";
      Setup "let source = server.start_thread(&app.config).await?;";
      Check "assert!(!app.threads.overview.blank_sessions.contains_key(&id));" ]

(* src/app/tests/view_routing_tests.rs:1243 *)
let switching_as_a_turn_finishes_keeps_its_queued_side_command () =
  scenario
    [ Setup "let (mut app, mut tui, mut server, mut events) = Box::pin(live_app()).await?;";
      Setup "let source = server.start_thread(&app.config).await?;";
      Setup "let parent = source.session.thread_id;";
      Act "app.enqueue_primary_thread_session(source.session, source.turns)";
      Act ".await?;";
      Check "assert_eq!(app.active_thread_id(), Some(id));" ]

(* src/app/tests/view_routing_tests.rs:1293 *)
let detached_peer_keeps_callbacks_pages_and_the_active_command () =
  scenario
    [ Setup "let (mut app, mut tui, mut server, mut events) = Box::pin(live_app()).await?;";
      Setup "let parent = ThreadId::new();";
      Setup "let child = ThreadId::new();";
      Act "app.threads";
      Act ".side_threads";
      Check "assert_eq!(" ]

(* src/app/tests/view_routing_tests.rs:1392 *)
let stream_loss_stops_passive_turns_only_on_the_affected_backend () =
  scenario
    [ Setup "let (mut app, mut tui, server, _events) = Box::pin(live_app()).await?;";
      Act "app.bind_test_backend(server.backend_id());";
      Act "app.app_server_target = crate::AppServerTarget::Cloud;";
      Setup "let child = ThreadId::new();";
      Act "app.bind_thread_view(Some(child));";
      Check "assert_eq!(working(&app), [true, true]);" ]

(* src/app/tests/view_routing_tests.rs:1430 *)
let local_history_reads_keep_their_address_after_switching_backends () =
  scenario
    [ Setup "let (mut app, tui, server, mut events) = Box::pin(live_app()).await?;";
      Setup "let origin = crate::backend_id::BackendId::new();";
      Setup "let sender = app.app_event_tx.for_widget(Some(origin));";
      Act "while events.try_recv().is_ok() {}";
      Setup "let mut route = |event| {";
      Check "assert_matches!(route(entry), Some(AppEvent::LookupMessageHistoryEntry {thread_id, ..}) if thread_id == id);" ]

(* src/app/tests/view_routing_tests.rs:1462 *)
let parked_command_requires_full_history_when_its_completion_is_missing () =
  scenario
    [ Act "use crate::chatwidget::tests::helpers;";
      Act "use codex_app_server_protocol::CommandExecutionStatus;";
      Act "for (turn_status, full, deferred) in [";
      Act "(TurnStatus::Completed, false, false),";
      Act "(TurnStatus::Completed, true, false),";
      Check "assert_eq!(reattach, !full);" ]

(* src/app/tests/view_routing_tests.rs:1529 *)
let activation_presents_only_requests_still_pending_in_the_ledger () =
  scenario
    [ Act "for (resolved, reattach) in [(false, false), (true, false), (false, true), (true, true)] {";
      Setup "let (mut app, mut tui, mut server, _events) = Box::pin(live_app()).await?;";
      Setup "let mut started = server.start_thread(&app.config).await?;";
      Setup "let id = started.session.thread_id;";
      Act "app.enqueue_primary_thread_session(started.session.clone(), started.turns.clone())";
      Check "assert!(app.thread_views.switch(second).is_some());" ]

(* src/app/tests/view_routing_tests.rs:1570 *)
let gap_recovery_revalidates_requests_in_a_running_turn () =
  scenario
    [ Setup "let (mut app, _tui, mut server, _events) = Box::pin(live_app()).await?;";
      Act "app.bind_test_backend(server.backend_id());";
      Act "start_primary(&mut app, &mut server).await?;";
      Setup "let mut started = server.start_thread(&app.config).await?;";
      Setup "let id = started.session.thread_id;";
      Check "assert!(ledger.contains_server_request(&waiting));" ]

(* src/app/tests/view_routing_tests.rs:1616 *)
let activate_view () =
  scenario
    [ Check "assert!(app.thread_views.switch(key).is_some());";
      Act "app.bind_thread_view(Some(key.thread_id));";
      Act "app.resume_thread_view_events().await;";
      Act "}";
      Act "async fn assert_one_submission(" ]

(* src/app/tests/view_routing_tests.rs:1622 *)
let assert_one_submission () =
  scenario
    [ Act "app: &mut App,";
      Act "tui: &mut tui::Tui,";
      Act "server: &mut AppServerSession,";
      Act "events: &mut mpsc::UnboundedReceiver<AppEvent>,";
      Act ") -> Result<()> {";
      Check "assert_eq!(submissions, 1);" ]

(* src/app/tests/view_routing_tests.rs:1644 *)
let closing_settings_before_switching_settles_only_the_original_queue () =
  scenario
    [ Act "for command in [\"/model\", \"/permissions\"] {";
      Setup "let (mut app, mut tui, mut server, mut events) = Box::pin(live_app()).await?;";
      Setup "let first = start_primary(&mut app, &mut server).await?;";
      Setup "let (second, _) = add_parked_widget(&mut app, &mut tui);";
      Setup "let prompt = \"after settings\";";
      Check "assert!(app.chat_widget.permission_popup_pending);" ]

(* src/app/tests/view_routing_tests.rs:1697 *)
let server_permission_confirmation_settles_its_editor_after_switching () =
  scenario
    [ Setup "let (mut app, mut tui, mut server, mut events) = Box::pin(live_app()).await?;";
      Setup "let first = start_primary(&mut app, &mut server).await?;";
      Setup "let destination = server.start_thread(&app.config).await?;";
      Setup "let second = app.thread_view_key(destination.session.thread_id);";
      Setup "let mut other = widget(&app, &mut tui);";
      Check "assert!(app.send_model_settings_update(&mut server, params).await);" ]

(* src/app/tests/view_routing_tests.rs:1738 *)
let parked_editor_keeps_accepted_permission_actions_in_order () =
  scenario
    [ Setup "let (mut app, mut tui, mut server, mut events) = Box::pin(live_app()).await?;";
      Setup "let first = start_primary(&mut app, &mut server).await?;";
      Setup "let (second, _) = add_parked_widget(&mut app, &mut tui);";
      Act "app.chat_widget.request_permission_profiles();";
      Setup "let request_id = loop {";
      Check "assert!(app.thread_views.switch(second).is_some());" ]

(* src/app/tests/view_routing_tests.rs:1827 *)
let history_search_uses_the_retained_editors_store_without_its_channel () =
  scenario
    [ Act "for replace_channel in [false, true] {";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut tui = make_test_tui()?;";
      Setup "let id = ThreadId::new();";
      Setup "let mut session = test_thread_session(id, app.config.cwd.to_path_buf());";
      Check "assert!(app.thread_views.switch(other).is_some());" ]

(* src/app/tests/view_routing_tests.rs:1893 *)
let invalidated_root_unsubscribes_after_its_child_finishes () =
  scenario
    [ Setup "let (mut app, mut tui, mut server, _events) = Box::pin(live_app()).await?;";
      Setup "let thread_id = server.start_thread(&app.config).await?.session.thread_id;";
      Setup "let owner = server.backend_id();";
      Setup "let key = owner.thread(thread_id);";
      Setup "let child = park_root(&mut app, &mut tui, key).await?;";
      Check "assert!(app.threads.parked_stores.contains_key(&key));" ]

(* src/app/tests/view_routing_tests.rs:1938 *)
let assert_unsubscribed () =
  scenario
    [ Act "use codex_app_server_protocol::ClientRequest;";
      Act "use codex_app_server_protocol::ThreadUnsubscribeParams;";
      Act "use codex_app_server_protocol::ThreadUnsubscribeResponse;";
      Act "use codex_app_server_protocol::ThreadUnsubscribeStatus;";
      Setup "let request = ClientRequest::ThreadUnsubscribe {";
      Check "assert_ne!(response.status, ThreadUnsubscribeStatus::Unsubscribed);" ]

(* src/app/tests/view_routing_tests.rs:1957 *)
let invalidated_root_survives_failed_unsubscribe_until_stream_replacement () =
  scenario
    [ Setup "let (mut app, mut tui, mut server, _events) = Box::pin(live_app()).await?;";
      Setup "let id = server.start_thread(&app.config).await?.session.thread_id;";
      Setup "let owner = server.backend_id();";
      Setup "let key = owner.thread(id);";
      Setup "let child = park_root(&mut app, &mut tui, key).await?;";
      Check "assert!(Arc::ptr_eq(" ]

(* src/app/tests/view_routing_tests.rs:1996 *)
let parked_image_links_use_the_originating_workspace () =
  scenario
    [ Act "use codex_utils_path_uri::LegacyAppPathString;";
      Setup "let dir = tempfile::tempdir()?;";
      Setup "let path = dir.path().join(\"local.png\");";
      Act "image::RgbaImage::new(1, 1).save(&path)?;";
      Act "for (origin, foreground, as_agent) in [";
      Check "assert!(app.route_thread_view_event(&tui, &server, event).is_none());" ]

(* ---- src/app/tests/voice_merge_tests.rs ---- *)

(* src/app/tests/voice_merge_tests.rs:29 *)
let probe_decl =
  "const PROBE: &str = \"CODEX_TEST_LOCAL_VOICE_SIGNALING\""

(* src/app/tests/voice_merge_tests.rs:30 *)
let ask_decl =
  "const ASK: &str = \"Read the verification file\""

(* src/app/tests/voice_merge_tests.rs:31 *)
let call_decl =
  "const CALL: &str = \"live_local_voice\""

(* src/app/tests/voice_merge_tests.rs:34 *)
let local_voice_merge_delegation () =
  scenario
    [ Act "core_test_support::skip_if_no_network!(Ok(()));";
      Act "if let Ok(url) = std::env::var(PROBE) {";
      Act "return Box::pin(run_tui(&url)).await;";
      Act "}";
      Setup "let gateway = MockServer::start().await;";
      Check "assert_eq!(" ]

(* src/app/tests/voice_merge_tests.rs:175 *)
let run_tui () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let marker = format!(\"verified-{}\", uuid::Uuid::new_v4());";
      Setup "let workspace = tempfile::tempdir()?;";
      Setup "let file = workspace.path().join(\"verification.txt\");";
      Act "std::fs::write(&file, &marker)?;";
      Check "assert!(LiveCall::for_thread(&app.config, &server, &thread, || false).is_none());" ]

(* ---- src/app/tests/worktree_background_terminals_tests.rs ---- *)

(* src/app/tests/worktree_background_terminals_tests.rs:7 *)
let old_local_daemon_worktree_error_suggests_update () =
  scenario
    [ Setup "let thread_id = ThreadId::from_string(\"123e4567-e89b-12d3-a456-426614174000\")?;";
      Setup "let target = AppServerTarget::LocalDaemon {";
      Act "allow_embedded_fallback: true,";
      Act "endpoint: crate::RemoteAppServerEndpoint::UnixSocket {";
      Act "socket_path: AbsolutePathBuf::relative_to_current_dir(\"codex.sock\")?,";
      Snapshot "insta::assert_snapshot!(" ]

(* ---- src/app/thread_event_buffer_tests.rs ---- *)

(* src/app/thread_event_buffer_tests.rs:16 *)
let turn_started_notification () =
  scenario
    [ Act "ServerNotification::TurnStarted(TurnStartedNotification {";
      Act "thread_id: thread_id.to_string(),";
      Act "turn: Turn {";
      Act "id: turn_id.to_string(),";
      Act "client_turn_id: None," ]

(* src/app/thread_event_buffer_tests.rs:34 *)
let exec_approval_request () =
  scenario
    [ Act "thread_id: ThreadId,";
      Act "turn_id: &str,";
      Act "item_id: &str,";
      Act "approval_id: Option<&str>,";
      Act ") -> ServerRequest {" ]

(* src/app/thread_event_buffer_tests.rs:64 *)
let thread_event_store_coalesces_only_adjacent_matching_agent_message_deltas () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let mut store = ThreadEventStore::new(/*capacity*/ 6);";
      Setup "let delta = |turn_id: &str, item_id: &str, text: &str| {";
      Act "ServerNotification::AgentMessageDelta(AgentMessageDeltaNotification {";
      Act "thread_id: thread_id.to_string(),";
      Check "assert_eq!(" ]

(* ---- src/app/thread_events.rs ---- *)

(* src/app/thread_events.rs:1108 *)
let test_thread_session () =
  scenario
    [ Act "ThreadSessionState {";
      Act "read_only_history: false,";
      Act "thread_settings_confirmed: true,";
      Act "confirmed_permissions: None,";
      Act "default_environment_cwd: None," ]

(* src/app/thread_events.rs:1138 *)
let test_turn () =
  scenario
    [ Act "Turn {";
      Act "id: turn_id.to_string(),";
      Act "client_turn_id: None,";
      Act "root_turn_id: None,";
      Act "items_view: codex_app_server_protocol::TurnItemsView::Full," ]

(* src/app/thread_events.rs:1153 *)
let turn_started_notification_1153 () =
  scenario
    [ Act "ServerNotification::TurnStarted(TurnStartedNotification {";
      Act "thread_id: thread_id.to_string(),";
      Act "turn: Turn {";
      Act "started_at: Some(0),";
      Act "..test_turn(turn_id, TurnStatus::InProgress, Vec::new())" ]

(* src/app/thread_events.rs:1163 *)
let turn_completed_notification () =
  scenario
    [ Act "thread_id: ThreadId,";
      Act "turn_id: &str,";
      Act "status: TurnStatus,";
      Act ") -> ServerNotification {";
      Act "ServerNotification::TurnCompleted(TurnCompletedNotification {" ]

(* src/app/thread_events.rs:1178 *)
let hook_started_notification () =
  scenario
    [ Act "ServerNotification::HookStarted(HookStartedNotification {";
      Act "thread_id: thread_id.to_string(),";
      Act "turn_id: Some(turn_id.to_string()),";
      Act "run: AppServerHookRunSummary {";
      Act "id: \"user-prompt-submit:0:/tmp/hooks.json\".to_string()," ]

(* src/app/thread_events.rs:1201 *)
let hook_completed_notification () =
  scenario
    [ Act "ServerNotification::HookCompleted(HookCompletedNotification {";
      Act "thread_id: thread_id.to_string(),";
      Act "turn_id: Some(turn_id.to_string()),";
      Act "run: AppServerHookRunSummary {";
      Act "id: \"user-prompt-submit:0:/tmp/hooks.json\".to_string()," ]

(* src/app/thread_events.rs:1233 *)
let exec_approval_request_1233 () =
  scenario
    [ Act "thread_id: ThreadId,";
      Act "turn_id: &str,";
      Act "item_id: &str,";
      Act "approval_id: Option<&str>,";
      Act ") -> ServerRequest {" ]

(* src/app/thread_events.rs:1263 *)
let thread_event_store_tracks_active_turn_lifecycle () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Check "assert_eq!(store.active_turn_id(), None);";
      Setup "let thread_id = ThreadId::new();";
      Act "store.push_notification(turn_started_notification(thread_id, \"turn-1\"));";
      Check "assert_eq!(store.active_turn_id(), Some(\"turn-1\"));" ]

(* src/app/thread_events.rs:1287 *)
let thread_event_store_preserves_recap_progress_across_replay () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Act "store.set_turns(vec![";
      Act "test_turn(\"turn-1\", TurnStatus::Completed, Vec::new()),";
      Act "test_turn(\"turn-2\", TurnStatus::Failed, Vec::new()),";
      Check "assert_eq!(" ]

(* src/app/thread_events.rs:1319 *)
let revert_invalidates_feedback_until_a_fresh_turn_or_snapshot () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Act "store.set_turns(vec![test_turn(\"b\", TurnStatus::Completed, vec![])]);";
      Setup "let revert = ServerNotification::ThreadReverted(";
      Act "codex_app_server_protocol::ThreadRevertedNotification {";
      Check "assert_eq!(store.feedback_turn_id(Some(\"b\")), None);" ]

(* src/app/thread_events.rs:1342 *)
let thread_event_store_restores_active_turn_from_snapshot_turns () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let session = test_thread_session(thread_id, test_path_buf(\"/tmp/project\"));";
      Setup "let turns = vec![";
      Act "test_turn(\"turn-1\", TurnStatus::Completed, Vec::new()),";
      Act "test_turn(\"turn-2\", TurnStatus::InProgress, Vec::new()),";
      Check "assert_eq!(store.active_turn_id(), Some(\"turn-2\"));" ]

(* src/app/thread_events.rs:1392 *)
let thread_event_store_clear_active_turn_id_resets_cached_turn () =
  scenario
    [ Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Setup "let thread_id = ThreadId::new();";
      Act "store.push_notification(turn_started_notification(thread_id, \"turn-1\"));";
      Act "store.clear_active_turn_id();";
      Check "assert_eq!(store.active_turn_id(), None);" ]

(* src/app/thread_events.rs:1403 *)
let mcp_tool_call_progress_replays_only_the_last_live_update_after_a_thread_switch () =
  scenario
    [ Setup "let thread = ThreadId::new();";
      Setup "let mut store = ThreadEventStore::new(/*capacity*/ 4);";
      Setup "let item = |status: &str, result: Option<&str>| {";
      Act "serde_json::from_value(serde_json::json!({";
      Act "\"type\": \"mcpToolCall\", \"id\": \"query\", \"server\": \"warehouse\", \"tool\": \"query\",";
      Check "assert_eq!(messages(&store), [\"Finishing\"]);" ]

(* src/app/thread_events.rs:1489 *)
let thread_event_store_skips_large_replay_irrelevant_notifications () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let mut store = ThreadEventStore::new(/*capacity*/ 2);";
      Act "store.push_notification(turn_started_notification(thread_id, \"turn-1\"));";
      Setup "let approval = exec_approval_request(";
      Act "thread_id,";
      Check "assert_eq!(store.pending_replay_requests(), [approval]);" ]

(* src/app/thread_events.rs:1549 *)
let thread_event_store_rebase_preserves_resolved_request_state () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Act "store.push_request(exec_approval_request(";
      Act "thread_id,";
      Act "\"turn-approval\",";
      Check "assert!(snapshot.events.is_empty());" ]

(* src/app/thread_events.rs:1573 *)
let preloaded_failure_waits_for_its_history_page () =
  scenario
    [ Act "use codex_app_server_protocol::TurnItemsView;";
      Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Setup "let mut failure = test_turn(\"failed\", TurnStatus::Failed, vec![]);";
      Act "failure.error =";
      Act "Some(serde_json::from_value(serde_json::json!({\"message\":\"failure\"})).unwrap());";
      Check "assert_eq!(store.snapshot().turns, [failure.clone()]);" ]

(* src/app/thread_events.rs:1591 *)
let refresh_retains_live_questions_without_replaying_their_text () =
  scenario
    [ Setup "let mut expected = serde_json::json!({";
      Act "\"method\": \"item/completed\", \"params\": {";
      Act "\"threadId\": \"thread\", \"turnId\": \"turn\", \"completedAtMs\": 20,";
      Act "\"contentTokenCount\": null,";
      Act "\"item\": {";
      Check "assert_eq!(serde_json::to_value(actual).unwrap(), expected);" ]

(* src/app/thread_events.rs:1629 *)
let thread_event_store_rebase_preserves_hook_notifications () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let mut store = ThreadEventStore::new(/*capacity*/ 8);";
      Act "store.push_notification(hook_started_notification(thread_id, \"turn-hook\"));";
      Act "store.push_notification(hook_completed_notification(thread_id, \"turn-hook\"));";
      Act "store.rebase_buffer_after_session_refresh();";
      Check "assert_eq!(" ]

(* src/app/thread_events.rs:1660 *)
let thread_event_store_rebase_preserves_mcp_startup_notifications () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let notification = ServerNotification::McpServerStatusUpdated(";
      Act "codex_app_server_protocol::McpServerStatusUpdatedNotification {";
      Act "environment_id: None,";
      Act "thread_id: Some(thread_id.to_string()),";
      Check "assert_eq!(" ]

(* src/app/thread_events.rs:1690 *)
let buffered_voice_handoff_retains_only_preexisting_typed_reasoning () =
  scenario
    [ Setup "let thread_id = ThreadId::new().to_string();";
      Setup "let turn_id = \"mixed-reasoning-turn\".to_string();";
      Setup "let mut store = ThreadEventStore::new(/*capacity*/ 16);";
      Setup "let typed = ThreadItemPayload::Reasoning {";
      Act "id: \"typed-reasoning\".into(),";
      Check "assert_eq!(retained, vec![\"Typed tail\", \"Typed tail\"]);" ]

let all_scenarios =
  [ cloud_shell_command_reports_error_and_allows_next_prompt ();
    unavailable_thread_routes_local_and_recovery_commands ();
    unavailable_thread_new_and_clear_start_a_writable_session ();
    argument_popup_tracks_thread_availability_before_the_next_key ();
    user_verification_server_request ();
    next_submitted_thread_op ();
    inactive_thread_user_verification_replays_queued_request_once ();
    side_toggle_surfaces_pending_verification_from_an_inactive_thread ();
    discarding_side_cancels_verification_and_ignores_late_proof ();
    inactive_thread_user_verification_preserves_foreground_stream ();
    active_thread_user_verification_cancels_through_original_request ();
    make_routed_test_app ();
    live_app ();
    park_root ();
    navigation_releases_older_idle_roots_but_keeps_working_roots ();
    cold_open_releases_idle_roots_while_retaining_the_current_task ();
    check_idle_root_eviction ();
    connector_changes_invalidate_parked_views_on_their_backend ();
    invalidated_root_unsubscribes_only_after_its_child_and_request_finish ();
    add_parked_widget ();
    queued_updates ();
    callbacks_follow_the_original_widget_until_replaced ();
    parked_editors_apply_account_updates_only_to_compatible_providers ();
    parked_tool_preserves_native_output_order ();
    parked_view_coalesces_refreshes_and_expires_navigation ();
    cloud_catalog ();
    warm_cloud_editors_keep_their_own_plugin_picker_refresh ();
    parked_inventory_keeps_every_request_and_result ();
    slow_cloud_login_hides_rows_until_the_same_check_finishes ();
    cloud_skill_lookup_survives_editor_replacement_and_stays_with_its_account ();
    widget_callbacks_preserve_connection_and_view_addresses ();
    parked_editors_revalidate_account_and_app_changes_on_their_backend ();
    restoring_or_replacing_an_editor_recovers_undispatched_input_once ();
    check_input_recovery ();
    switching_as_a_turn_finishes_keeps_its_queued_side_command ();
    detached_peer_keeps_callbacks_pages_and_the_active_command ();
    stream_loss_stops_passive_turns_only_on_the_affected_backend ();
    local_history_reads_keep_their_address_after_switching_backends ();
    parked_command_requires_full_history_when_its_completion_is_missing ();
    activation_presents_only_requests_still_pending_in_the_ledger ();
    gap_recovery_revalidates_requests_in_a_running_turn ();
    activate_view ();
    assert_one_submission ();
    closing_settings_before_switching_settles_only_the_original_queue ();
    server_permission_confirmation_settles_its_editor_after_switching ();
    parked_editor_keeps_accepted_permission_actions_in_order ();
    history_search_uses_the_retained_editors_store_without_its_channel ();
    invalidated_root_unsubscribes_after_its_child_finishes ();
    assert_unsubscribed ();
    invalidated_root_survives_failed_unsubscribe_until_stream_replacement ();
    parked_image_links_use_the_originating_workspace ();
    local_voice_merge_delegation ();
    run_tui ();
    old_local_daemon_worktree_error_suggests_update ();
    turn_started_notification ();
    exec_approval_request ();
    thread_event_store_coalesces_only_adjacent_matching_agent_message_deltas ();
    test_thread_session ();
    test_turn ();
    turn_started_notification_1153 ();
    turn_completed_notification ();
    hook_started_notification ();
    hook_completed_notification ();
    exec_approval_request_1233 ();
    thread_event_store_tracks_active_turn_lifecycle ();
    thread_event_store_preserves_recap_progress_across_replay ();
    revert_invalidates_feedback_until_a_fresh_turn_or_snapshot ();
    thread_event_store_restores_active_turn_from_snapshot_turns ();
    thread_event_store_clear_active_turn_id_resets_cached_turn ();
    mcp_tool_call_progress_replays_only_the_last_live_update_after_a_thread_switch ();
    thread_event_store_skips_large_replay_irrelevant_notifications ();
    thread_event_store_rebase_preserves_resolved_request_state ();
    preloaded_failure_waits_for_its_history_page ();
    refresh_retains_live_questions_without_replaying_their_text ();
    thread_event_store_rebase_preserves_hook_notifications ();
    thread_event_store_rebase_preserves_mcp_startup_notifications ();
    buffered_voice_handoff_retains_only_preexisting_typed_reasoning () ]

(* ---- executable semantic pins ---- *)
let unavailable_verification_view_routing_thread_events_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && List.for_all (fun d -> d <> "")
       [ probe_decl; ask_decl; call_decl ]
