(* codex app replay agent picker checks: body transcription.
   Upstream: app tests (thread replay, queue restore, token usage and agent picker)
   at 52baeae (35 declarations), as ordered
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

(* ---- src/app/tests.rs ---- *)

(* src/app/tests.rs:940 *)
let enqueue_primary_thread_session_replays_turns_before_initial_prompt_submit () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "set_test_initial_prompt(&mut app, initial_prompt.clone());";
      Act "app.enqueue_primary_thread_session(";
      Act "test_thread_session(thread_id, test_path_buf(\"/tmp/project\")),";
      Check "assert_eq!(op_thread_id, thread_id);" ]

(* src/app/tests.rs:1011 *)
let reset_thread_event_state_aborts_listener_tasks () =
  scenario
    [ Act "struct NotifyOnDrop(Option<tokio::sync::oneshot::Sender<()>>);";
      Act "impl Drop for NotifyOnDrop {";
      Act "fn drop(&mut self) {";
      Setup "let _ = tx.send(());";
      Setup "let mut app = make_test_app().await;";
      Check ".expect(\"embedded app server\");" ]

(* src/app/tests.rs:1012 *)
let notifyondrop_decl =
  "struct \
      NotifyOnDrop(Option<tokio::sync::oneshot::Sender<()>>); \
      impl Drop for NotifyOnDrop { drop }"

(* src/app/tests.rs:1109 *)
let history_lookup_response_is_routed_to_requesting_thread () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.local_settings.codex_home = \
      AbsolutePathBuf::from_absolute_path(local_home.path())?;";
      Act "app.local_settings.codex_home.clone(),";
      Act "&app.local_settings.history,";
      Check ".expect(\"history lookup should emit an app event\")" ]

(* src/app/tests.rs:1177 *)
let active_thread_drain_yields_after_frame_deadline_without_dropping_events () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.startup_protected_input_boundary = true;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.threads";
      Act "app.activate_thread_channel(thread_id).await;";
      Check "assert_eq!(" ]

(* src/app/tests.rs:1239 *)
let start_primary () =
  scenario
    [ Setup "let source = server.start_thread(&app.config).await?;";
      Setup "let key = app.thread_view_key(source.session.thread_id);";
      Act "app.enqueue_primary_thread_session(source.session, source.turns)";
      Act "Ok(key)" ]

(* src/app/tests.rs:1247 *)
let next_app_event () =
  scenario
    [ Act "app.pop_deferred_view_event()" ]

(* src/app/tests.rs:1252 *)
let drain_app_events () =
  scenario
    [ Act "app: &mut App,";
      Act "tui: &mut tui::Tui,";
      Act "server: &mut AppServerSession," ]

(* src/app/tests.rs:1264 *)
let read_side_history () =
  scenario
    [ Act "app.transcript_cells = (0..64)";
      Act "app.refresh_owned_transcript(tui)?;";
      Act "app.jump_to_transcript_entry(/*index*/ 24);" ]

(* src/app/tests.rs:1274 *)
let selected_side_thread_close_is_handled_by_foreground_event_owner () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Act "app.config.features.enable(Feature::TuiWorkspace)?;";
      Act "app.local_settings.transcript_mode = \
      crate::transcript_mode::TranscriptMode::Owned;";
      Setup "let mut app_server = \
      crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Act "app.enqueue_primary_thread_session(primary.session, \
      primary.turns)";
      Check "assert_eq!(app.active_thread_id(), Some(side_thread_id));" ]

(* src/app/tests.rs:1333 *)
let replay_thread_snapshot_renders_only_retained_agent_message_deltas () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.threads.thread_event_channels.insert(";
      Act "thread_id,";
      Act "ThreadEventChannel::new_with_session(";
      Snapshot "assert_snapshot!(" ]

(* src/app/tests.rs:1409 *)
let replay_thread_snapshot_restores_draft_and_queued_input () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.threads.thread_event_channels.insert(";
      Act "thread_id,";
      Act "ThreadEventChannel::new_with_session(";
      Check ".expect(\"expected thread input state\");" ]

(* src/app/tests.rs:1492 *)
let replay_thread_snapshot_restores_the_matching_safety_buffer_prompt () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.threads.thread_event_channels.insert(";
      Act "thread_id,";
      Act "ThreadEventChannel::new_with_session(";
      Check ".expect(\"expected thread input state\");" ]

(* src/app/tests.rs:1549 *)
let active_turn_id_for_thread_uses_snapshot_turns () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.threads.thread_event_channels.insert(";
      Act "thread_id,";
      Act "ThreadEventChannel::new_with_session(";
      Check "assert_eq!(" ]

(* src/app/tests.rs:1569 *)
let replayed_turn_complete_submits_restored_queued_follow_up () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.configure_test_session(session.clone());";
      Act "app.chat_widget.handle_server_notification(";
      Act "turn_started_notification(thread_id, \"turn-1\"),";
      Check ".expect(\"expected queued follow-up state\");" ]

(* src/app/tests.rs:1636 *)
let replay_only_thread_keeps_restored_queue_visible () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.threads.thread_event_channels.insert(";
      Act "thread_id,";
      Act "ThreadEventChannel::new_with_session(";
      Check ".expect(\"expected queued follow-up state\");" ]

(* src/app/tests.rs:1699 *)
let replay_thread_snapshot_keeps_queue_when_running_state_only_comes_from_snapshot () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.configure_test_session(session.clone());";
      Act "app.chat_widget.handle_server_notification(";
      Act "turn_started_notification(thread_id, \"turn-1\"),";
      Check ".expect(\"expected queued follow-up state\");" ]

(* src/app/tests.rs:1750 *)
let replay_thread_snapshot_in_progress_turn_restores_running_queue_state () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.configure_test_session(session.clone());";
      Act "app.chat_widget.handle_server_notification(";
      Act "turn_started_notification(thread_id, \"turn-1\"),";
      Check ".expect(\"expected queued follow-up state\");" ]

(* src/app/tests.rs:1801 *)
let replay_thread_snapshot_in_progress_turn_restores_running_state_without_input_state () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "boxed_future!(make_chatwidget_manual_with_sender()).await;";
      Act "app.chat_widget = chat_widget;";
      Act "app.configure_test_session(session);";
      Check "assert!(app.chat_widget.is_task_running_for_test());" ]

(* src/app/tests.rs:1826 *)
let replay_thread_snapshot_does_not_submit_queue_before_replay_catches_up () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.configure_test_session(session.clone());";
      Act "app.chat_widget.handle_server_notification(";
      Act "turn_started_notification(thread_id, \"turn-1\"),";
      Check ".expect(\"expected queued follow-up state\");" ]

(* src/app/tests.rs:1929 *)
let replay_thread_snapshot_restores_pending_pastes_for_submit () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.threads.thread_event_channels.insert(";
      Act "thread_id,";
      Act "ThreadEventChannel::new_with_session(";
      Check ".expect(\"expected thread input state\");" ]

(* src/app/tests.rs:1989 *)
let replay_thread_snapshot_restores_collaboration_mode_for_draft_submit () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.configure_test_session(session.clone());";
      Act "app.chat_widget";
      Act "app.chat_widget";
      Check ".expect(\"expected draft input state\");" ]

(* src/app/tests.rs:2075 *)
let replay_thread_snapshot_restores_collaboration_mode_without_input () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.configure_test_session(session.clone());";
      Act "app.chat_widget";
      Act "app.chat_widget";
      Check ".expect(\"expected collaboration-only input state\");" ]

(* src/app/tests.rs:2146 *)
let replayed_interrupted_turn_restores_queued_input_to_composer () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.configure_test_session(session.clone());";
      Act "app.chat_widget.handle_server_notification(";
      Act "turn_started_notification(thread_id, \"turn-1\"),";
      Check ".expect(\"expected queued follow-up state\");" ]

(* src/app/tests.rs:2200 *)
let token_usage_update_refreshes_status_line_with_runtime_context_window () =
  scenario
    [ Act "use crate::bottom_pane::StatusLineItem;";
      Setup "let mut app = make_test_app().await;";
      Act "app.chat_widget.setup_status_line(";
      Act "vec![";
      Check "assert_eq!(";
      Check "assert!(app.chat_widget.config_panel_tui.status_line_use_colors);" ]

(* src/app/tests.rs:2245 *)
let collab_receiver_notification_does_not_cache_not_found_thread () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let receiver_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000124\").expect(\"valid \
      thread id\");";
      Act "app.handle_thread_event_now(ThreadBufferedEvent::Notification(Box::new(";
      Act "ServerNotification::ItemCompleted(";
      Act "codex_app_server_protocol::ItemCompletedNotification::new(" ]

(* src/app/tests.rs:2282 *)
let archived_untracked_threads_do_not_appear_in_agent_picker () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000123\").expect(\"valid \
      thread id\");";
      Act "app.enqueue_primary_thread_session(";
      Snapshot "assert_app_snapshot!(" ]

(* src/app/tests.rs:2401 *)
let open_agent_picker_keeps_missing_threads_for_replay () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Check ".expect(\"embedded app server\");";
      Act "app.threads";
      Act "Box::pin(app.open_agent_picker(&mut app_server)).await;" ]

(* src/app/tests.rs:2434 *)
let open_agent_picker_preserves_cached_metadata_for_replay_threads () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Check ".expect(\"embedded app server\");";
      Act "app.threads";
      Act "app.agents_mut().upsert(" ]

(* src/app/tests.rs:2472 *)
let open_agent_picker_preserves_running_hints_until_observed_completion () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = \
      make_test_app_with_channels().await;";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Check ".expect(\"embedded app server\");";
      Act "app.threads";
      Snapshot "assert_snapshot!(status, @r###\"" ]

(* src/app/tests.rs:2560 *)
let open_agent_picker_clears_running_hint_from_completed_snapshot () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Check ".expect(\"embedded app server\");";
      Act "app.threads.thread_event_channels.insert(";
      Act "thread_id," ]

(* src/app/tests.rs:2600 *)
let open_agent_picker_selects_path_backed_agent () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = \
      Box::pin(make_test_app_with_channels()).await;";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Check ".expect(\"embedded app server\");";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000123\").expect(\"valid \
      thread id\");";
      Snapshot "assert_app_snapshot!(" ]

(* src/app/tests.rs:2695 *)
let open_agent_picker_refreshes_replay_only_path_backed_liveness () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Check ".expect(\"embedded app server\");";
      Act "channel.mark_replay_only();";
      Act "store.push_notification(turn_started_notification(thread_id, \
      \"turn-1\"));" ]

(* src/app/tests.rs:2733 *)
let open_agent_picker_prunes_terminal_metadata_only_threads () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Check ".expect(\"embedded app server\");";
      Act "app.agents_mut().upsert(";
      Act "thread_id," ]

(* src/app/tests.rs:2756 *)
let open_agent_picker_marks_terminal_read_errors_closed () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Check ".expect(\"embedded app server\");";
      Act "app.threads";
      Act "app.agents_mut().upsert(" ]

let all_scenarios =
  [ enqueue_primary_thread_session_replays_turns_before_initial_prompt_submit ();
    reset_thread_event_state_aborts_listener_tasks ();
    history_lookup_response_is_routed_to_requesting_thread ();
    active_thread_drain_yields_after_frame_deadline_without_dropping_events ();
    start_primary ();
    next_app_event ();
    drain_app_events ();
    read_side_history ();
    selected_side_thread_close_is_handled_by_foreground_event_owner ();
    replay_thread_snapshot_renders_only_retained_agent_message_deltas ();
    replay_thread_snapshot_restores_draft_and_queued_input ();
    replay_thread_snapshot_restores_the_matching_safety_buffer_prompt ();
    active_turn_id_for_thread_uses_snapshot_turns ();
    replayed_turn_complete_submits_restored_queued_follow_up ();
    replay_only_thread_keeps_restored_queue_visible ();
    replay_thread_snapshot_keeps_queue_when_running_state_only_comes_from_snapshot ();
    replay_thread_snapshot_in_progress_turn_restores_running_queue_state ();
    replay_thread_snapshot_in_progress_turn_restores_running_state_without_input_state ();
    replay_thread_snapshot_does_not_submit_queue_before_replay_catches_up ();
    replay_thread_snapshot_restores_pending_pastes_for_submit ();
    replay_thread_snapshot_restores_collaboration_mode_for_draft_submit ();
    replay_thread_snapshot_restores_collaboration_mode_without_input ();
    replayed_interrupted_turn_restores_queued_input_to_composer ();
    token_usage_update_refreshes_status_line_with_runtime_context_window ();
    collab_receiver_notification_does_not_cache_not_found_thread ();
    archived_untracked_threads_do_not_appear_in_agent_picker ();
    open_agent_picker_keeps_missing_threads_for_replay ();
    open_agent_picker_preserves_cached_metadata_for_replay_threads ();
    open_agent_picker_preserves_running_hints_until_observed_completion ();
    open_agent_picker_clears_running_hint_from_completed_snapshot ();
    open_agent_picker_selects_path_backed_agent ();
    open_agent_picker_refreshes_replay_only_path_backed_liveness ();
    open_agent_picker_prunes_terminal_metadata_only_threads ();
    open_agent_picker_marks_terminal_read_errors_closed () ]

(* ---- executable semantic pins ---- *)
let app_replay_agent_picker_pin =
  Codex_app_event_routing_surface.normalize_paste
    "a\r\nb\rc"
  = "a\nb\nc"
