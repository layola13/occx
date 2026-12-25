(* codex dots automation directory checks: body transcription.
   Upstream: dots automation, directory opt-in and parked-dot opening tests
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

(* ---- src/app/dots/automation_tests.rs ---- *)

(* src/app/dots/automation_tests.rs:44 *)
let untrusted_widget_does_not_discard_sibling_attachments () =
  scenario
    [ Setup "let mut forged = review(\"forged\");";
      Act "forged[\"messages\"][0][\"metadata\"][\"chatgpt_sdk\"][\"attri \
      bution_id\"] = json!(\"other\");";
      Setup "let mut failed = review(\"failed\");";
      Act "failed[\"messages\"][1][\"metadata\"][\"is_error\"] = json!(tr \
      ue);";
      Check "assert_eq!(content.automation_ids().count(), 1);";
      Check "assert!(content.has_files());" ]

(* src/app/dots/automation_tests.rs:88 *)
let show_card () =
  scenario
    [ Setup "let id = card().content.automation_ids().next().unwrap().clone \
      ();";
      Act "room.links.automations.labels.insert( id, Some(Label { title:  \
      \"Verify the build\".into(), status: \"Monitoring\".in..." ]

(* src/app/dots/automation_tests.rs:100 *)
let automation_labels_follow_the_room_and_refresh_both_views () =
  scenario
    [ Setup "let http = MockServer::start().await;";
      Setup "let (mut app, mut server, mut tui, mut events) = fixture(&http \
      ).await?;";
      Act "outgoing.account_user_id = Some(\"viewer\".into());";
      Act "room.append_new_messages([ message(0, \"Keep me posted.\", jso \
      n!([])), message(1, \"Two tasks\", json!([review(\"moni...";
      Check "assert_eq!(app.transcript_cells.len(), 2);";
      Check "for stale in [ Event::Automations(Uuid::new_v4(), job, labels. \
      clone()), Event::Automations(generation, Uuid::new...";
      Check "assert!(room.sync.read_task.is_some());";
      Check "assert_eq!(room.last_visible_message().unwrap().id, \"2\");" ]

(* src/app/dots/automation_tests.rs:236 *)
let mock_lookup () =
  scenario
    [ Act "Mock::given(method(\"GET\")).and(path(\"/tbo/dot\")) .respond_ \
      with(ResponseTemplate::new(200).set_body_json(json!({ ...";
      Act "Mock::given(method(\"GET\")) .and(path(\"/tbo/dot/automations \
      \")) .respond_with(ResponseTemplate::new(status).set_bo..." ]

(* src/app/dots/automation_tests.rs:253 *)
let an_embedded_task_can_supply_a_quote_without_fetching_the_parent () =
  scenario
    [ Setup "let http = MockServer::start().await;";
      Setup "let (mut app, mut server, mut tui, mut events) = fixture(&http \
      ).await?;";
      Act "room.append_new_messages([child(\"a\", \"dot-member\"), child( \
      \"b\", \"viewer\")]);";
      Act "app.paint_dot_messages(&mut tui, false);";
      Snapshot "insta::assert_snapshot!(quotes, @r\" In reply to dot · Verify  \
      the build In reply to you · Original message unavai..." ]

(* src/app/dots/automation_tests.rs:295 *)
let a_late_card_keeps_room_order_and_the_visible_read_target () =
  scenario
    [ Check "for card_first in [true, false] { let http = MockServer::start \
      ().await; let (mut app, server, mut tui, mut event..." ]

(* src/app/dots/automation_tests.rs:342 *)
let saved_task_replies_survive_reopening_without_replaying_a_send () =
  scenario
    [ Check "for on_page in [true, false] { for status in [200, 503, 403] { \
       let http = MockServer::start().await; let (mut ap..." ]

(* src/app/dots/automation_tests.rs:426 *)
let an_embedded_deletion_revokes_an_off_page_task_reply () =
  scenario
    [ Setup "let http = MockServer::start().await;";
      Setup "let (mut app, server, mut tui, _) = fixture(&http).await?;";
      Act "room.append_new_messages([card()]);";
      Act "show_card(room);";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"Dra \
      ft\");";
      Check "assert_eq!( app.chat_widget.dot_reply.as_ref().unwrap().previe \
      w_text(), \"Original message deleted\" );" ]

(* ---- src/app/dots/directory_tests.rs ---- *)

(* src/app/dots/directory_tests.rs:18 *)
let next_directory_event () =
  scenario
    [ Act "tokio::time::timeout(Duration::from_secs(10), async { loop { i \
      f let AppEvent::Dot(event) = events.recv().await.e..." ]

(* src/app/dots/directory_tests.rs:35 *)
let toggle_dots_off_and_on () =
  scenario
    [ Act "for enabled in [false, true] { app.config.features.set_enabled \
      (Feature::TuiDots, enabled)?; app.sync_dot_availab..." ]

(* src/app/dots/directory_tests.rs:48 *)
let rapid_opt_in_keeps_the_open_room_live_on_escape () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let (mut server, client) = super::tests::connect_fixture_dot(& \
      mut app).await?;";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Act "super::tests::install_fixture_dot(&mut app, &mut tui, client);";
      Check "assert!(app.chat_widget.opening_dot.is_none());";
      Check "assert_eq!(app.chat_widget.dot_room.as_deref(), Some(\"room\") \
      );";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"Uns \
      ent draft\");";
      Check "assert!( room.sync .poll .as_ref() .is_some_and(|poll| !poll.i \
      s_finished()) );" ]

(* src/app/dots/directory_tests.rs:76 *)
let opting_out_of_an_active_dot_keeps_the_unsent_draft () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let (mut server, client) = super::tests::connect_fixture_dot(& \
      mut app).await?;";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Act "super::tests::install_fixture_dot(&mut app, &mut tui, client);";
      Check "assert_ne!( app.threads.dots.room.as_ref().unwrap().reply_hist \
      ories[0].generation, reply_id );";
      Check "assert!(sync.observed.is_none() && sync.read_task.is_none());";
      Check "assert!(app.chat_widget.dot_room.is_none());";
      Check "assert_eq!( app.chat_widget.composer_text_with_pending(), \"Sa \
      ve for later\" );" ]

(* src/app/dots/directory_tests.rs:138 *)
let changing_login_after_a_cached_open_cannot_restore_the_previous_draft () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.config.features.enable(Feature::TuiDots)?;";
      Setup "let (mut server, client) = super::tests::connect_fixture_dot(& \
      mut app).await?;";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Check "assert!(loaded.initial.is_none());";
      Check "assert!(app.threads.dots.room.is_none());";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"cod \
      ing draft\");";
      Check "assert!(app.threads.dots.rows().is_empty());" ]

(* src/app/dots/directory_tests.rs:192 *)
let visible_directory_refreshes_after_account_switch_in_either_event_order () =
  scenario
    [ Setup "let http = MockServer::start().await;";
      Act "Mock::given(method(\"GET\")) .and(path(\"/tbo/primary\")) .res \
      pond_with(ResponseTemplate::new(200).set_body_json(jso...";
      Act "Mock::given(method(\"GET\")) .and(path(\"/tbo\")) .respond_wit \
      h(ResponseTemplate::new(200).set_body_json(json!({ \"it...";
      Setup "let mut old = crate::app::test_support::make_test_app().await;";
      Check "for identity_first in [true, false] { let mut app = crate::app \
      ::test_support::make_test_app().await; app.config...." ]

(* src/app/dots/directory_tests.rs:272 *)
let mock_shared_dot () =
  scenario
    [ Act "super::tests::mock_dot_account(http).await;";
      Setup "let shared = json!({\"id\":\"shared\", \"display_name\":\"Shar \
      ed Dot\", \"scope\":\"shared\"});";
      Setup "let room = Uuid::new_v4().to_string();";
      Act "for (endpoint, data) in [ (\"/tbo/primary\".into(), json!({\"p \
      rofile\":null})), (\"/tbo\".into(), json!({\"items\":[shar..." ]

(* src/app/dots/directory_tests.rs:310 *)
let park_shared_dot () =
  scenario
    [ Act "app.config.chatgpt_base_url = http.uri();";
      Act "super::tests::seed_dot_login(app);";
      Setup "let server = crate::start_embedded_app_server_for_picker(&app. \
      config).await?;";
      Setup "let client = Client::connect(&app.config, &server.request_hand \
      le()) .await .expect(\"connect with fixture login\");" ]

(* src/app/dots/directory_tests.rs:347 *)
let selecting_a_parked_dot_keeps_the_sidebar_open_by_default () =
  scenario
    [ Setup "let http = MockServer::start().await;";
      Setup "let key = mock_shared_dot(&http).await;";
      Act "crate::app::test_support::enable_side_retention(&mut app)?;";
      Act "tui.set_owned_screen( true)?;";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"Dot \
       draft\");";
      Check "assert!(app.agents_overview.workspace.is_open());";
      Check "assert!(!app.workspace_center_owns_input());" ]

(* src/app/dots/directory_tests.rs:370 *)
let cycling_to_a_parked_dot_keeps_a_later_command_center_open () =
  scenario
    [ Setup "let http = MockServer::start().await;";
      Setup "let key = mock_shared_dot(&http).await;";
      Act "app.local_settings.tui.close_command_center_on_chat_switch = t \
      rue;";
      Act "crate::app::test_support::enable_side_retention(&mut app)?;";
      Check "assert!(app.cycle_dot(&mut tui, &mut server).await?);";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"Dot \
       draft\");";
      Check "assert!(app.workspace_center_owns_input());" ]

(* src/app/dots/directory_tests.rs:391 *)
let a_pending_dot_cannot_dismiss_a_reopened_command_center () =
  scenario
    [ Setup "let http = MockServer::start().await;";
      Setup "let key = mock_shared_dot(&http).await;";
      Act "app.local_settings.tui.close_command_center_on_chat_switch = t \
      rue;";
      Act "app.local_settings.tui.keymap = toml::from_str(\"[list]\\ncanc \
      el = 'f7'\")?;";
      Check "assert!(!app.agents_overview.workspace.is_open());";
      Check "assert!(app.workspace_center_owns_input());";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"Dot \
       draft\");";
      Check "assert!(app.workspace_center_owns_input());" ]

(* src/app/dots/directory_tests.rs:421 *)
let queued_cached_dot_open_survives_personal_token_rotation () =
  scenario
    [ Act "queued_dot_result_survives_rotation( false).await" ]

(* src/app/dots/directory_tests.rs:426 *)
let queued_dot_directory_survives_personal_token_rotation () =
  scenario
    [ Act "queued_dot_result_survives_rotation( true).await" ]

(* src/app/dots/directory_tests.rs:430 *)
let queued_dot_result_survives_rotation () =
  scenario
    [ Setup "let http = MockServer::start().await;";
      Setup "let key = mock_shared_dot(&http).await;";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Act "room.client .snapshot(&room.profile, None) .await .expect(\"ve \
      rify personal viewer\");";
      Check "let event = if discover { app.discover_dot_for_agents(&server) \
      ; next_directory_event(&mut events, |e| matches!(e...";
      Check "if discover { assert_eq!(room.input, draft); assert!(!app.thre \
      ads.dots.rows().is_empty()); } else { let presente..." ]

(* src/app/dots/directory_tests.rs:478 *)
let parked_dot_requires_fresh_access_after_opt_in () =
  scenario
    [ Setup "let http = MockServer::start().await;";
      Setup "let key = mock_shared_dot(&http).await;";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Check "assert!(app.cycle_dot(&mut tui, &mut server).await?);";
      Check "assert!(matches!(&stale, Event::Loaded(_, Ok(Some(room))) if r \
      oom.initial.is_none()));";
      Act "toggle_dots_off_and_on(&mut app)?;";
      Check "assert!(app.cycle_dot(&mut tui, &mut server).await?);";
      Check "assert!(app.chat_widget.dot_room.is_none());" ]

(* src/app/dots/directory_tests.rs:526 *)
let interrupted_cached_presentation_leaves_safely_on_escape_or_denial () =
  scenario
    [ Setup "let http = MockServer::start().await;";
      Setup "let key = mock_shared_dot(&http).await;";
      Check "for cancel in [true, false] { let mut app = crate::app::test_s \
      upport::make_test_app().await; let mut tui = crate..." ]

(* src/app/dots/directory_tests.rs:570 *)
let embedded_shared_dot_open_preserves_dock_until_success () =
  scenario
    [ Act "use crate::app::test_support::enable_side_retention;";
      Setup "let http = MockServer::start().await;";
      Setup "let room = mock_shared_dot(&http).await;";
      Act "enable_side_retention(&mut app)?;";
      Check "assert!(matches!(event, Event::Loaded(_, Ok(None))));";
      Check "assert_eq!(app.threads.dots.rows()[0].id, \"shared\");";
      Check "assert!(app.threads.dots.primary_id.is_none());";
      Check "for cancel in [false, true] { app.handle_workspace_key(&mut tu \
      i, &mut server, KeyCode::Enter.into()) .await; ass..." ]

(* src/app/dots/directory_tests.rs:709 *)
let paged_discovery_lists_shared_dots_without_opening_their_rooms () =
  scenario
    [ Setup "let http = MockServer::start().await;";
      Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.config.chatgpt_base_url = http.uri();";
      Act "super::tests::seed_dot_login(&app);";
      Check "assert!(app.threads.dots.directory.discovery == Discovery::Idl \
      e);";
      Check "loop { let event = tokio::time::timeout(Duration::from_secs(10 \
      ), events.recv()) .await .expect(\"timed out waitin...";
      Check "assert_eq!( rows.iter() .map(|row| ( row.name.as_str(), row.pr \
      imary, row.shared, row.status, row.updated_at.is_s...";
      Check "assert_eq!( http.received_requests() .await .unwrap() .iter()  \
      .filter(|req| req.url.path().starts_with(\"/messagi..." ]

(* ---- src/app/dots/history_tests.rs ---- *)

(* src/app/dots/history_tests.rs:10 *)
let receipt_tracks_the_latest_outgoing_message () =
  scenario
    [ Setup "let message = |id: &str, request: &str, second: u8| -> Arc<Mes \
      sage> { serde_json::from_value(json!({ \"id\": id, \"...";
      Setup "let local_a = message(\"local:a\", \"a\", 1);";
      Check "for (history, pending, expected) in [ ( vec![], vec![local_a.c \
      lone().into(), local_b.into()], [(\"local:a\", None)...";
      Check "assert_eq!(rows[0].1.as_deref(), Some(\"Read\"));" ]

(* ---- src/app/dots/images_tests.rs ---- *)

(* src/app/dots/images_tests.rs:8 *)
let a_late_download_failure_cannot_erase_a_recovered_upload () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let (server, client) = connect_fixture_dot(&mut app).await?;";
      Act "tui.set_owned_screen( true)?;";
      Act "install_fixture_dot(&mut app, &mut tui, client);";
      Check "assert_eq!(*cache.deadlines[\"id\"].borrow(), Some(retry));";
      Check "assert_eq!(cached.name.as_deref(), Some(\"chart.png\"));";
      Check "assert_eq!( room.previews.names, HashMap::from([(\"id\".into() \
      , Arc::from(\"chart.png\"))]) );" ]

(* ---- src/app/dots/reader_tests.rs ---- *)

(* src/app/dots/reader_tests.rs:30 *)
let looking_up_new_dot_tasks_does_not_postpone_refreshing_known_tasks () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (mut server, client) = connect_fixture_dot(&mut app).await \
      ?;";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Act "install_fixture_dot(&mut app, &mut tui, client);";
      Check "assert!(room.links.resolved.contains_key(&new));";
      Check "assert_eq!(room.links.resolved[&known].state, \"Running\");";
      Check "assert_eq!(room.links.last_refresh, Some(last_refresh));";
      Check "loop { if let AppEvent::Dot(Event::Links(_, _, links)) = tokio \
      ::time::timeout(Duration::from_secs(10), events.re..." ]

(* src/app/dots/reader_tests.rs:100 *)
let closing_dot_cancels_task_status_lookups () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (mut server, client) = connect_fixture_dot(&mut app).await \
      ?;";
      Act "install_fixture_dot(&mut app, &mut tui, client);";
      Act "room.links.job = Some((lookup, job));";
      Check "assert!(room.links.job.is_none());";
      Check "assert!(room.links.resolved.is_empty());" ]

(* src/app/dots/reader_tests.rs:139 *)
let dot_reader_searches_and_jumps_to_a_reply_outside_room_history () =
  scenario
    [ Act "use crate::dot::MessageAction;";
      Act "use crate::pager_overlay::TranscriptHistoryState;";
      Setup "let mut app = make_test_app().await;";
      Setup "let (mut server, client) = connect_fixture_dot(&mut app).await \
      ?;";
      Check "for _ in 0..5 { app.handle_backtrack_overlay_event(&mut tui, & \
      mut server, TuiEvent::Draw)?; if state(&app) == Tr...";
      Check "assert!(matches!(&app.overlay, Some(Overlay::Transcript(o)) if \
       !o.is_dot_exchange()));";
      Check "for event in [ Event::Older(generation, Ok(history)), page(&re \
      cent, Some(\"recent\")), page(&older, None), ] { ass...";
      Check "assert_eq!(tasks.collect::<Vec<_>>(), [task]);" ]

(* src/app/dots/reader_tests.rs:295 *)
let dot_reply_read_login_change_forgets_visible_and_parked_rooms () =
  scenario
    [ Act "use serde_json::json;";
      Check "for parked in [false, true] { let mut app = make_test_app().aw \
      ait; let (mut server, client) = connect_fixture_do..." ]

let all_scenarios =
  [ untrusted_widget_does_not_discard_sibling_attachments ();
    show_card ();
    automation_labels_follow_the_room_and_refresh_both_views ();
    mock_lookup ();
    an_embedded_task_can_supply_a_quote_without_fetching_the_parent ();
    a_late_card_keeps_room_order_and_the_visible_read_target ();
    saved_task_replies_survive_reopening_without_replaying_a_send ();
    an_embedded_deletion_revokes_an_off_page_task_reply ();
    next_directory_event ();
    toggle_dots_off_and_on ();
    rapid_opt_in_keeps_the_open_room_live_on_escape ();
    opting_out_of_an_active_dot_keeps_the_unsent_draft ();
    changing_login_after_a_cached_open_cannot_restore_the_previous_draft ();
    visible_directory_refreshes_after_account_switch_in_either_event_order ();
    mock_shared_dot ();
    park_shared_dot ();
    selecting_a_parked_dot_keeps_the_sidebar_open_by_default ();
    cycling_to_a_parked_dot_keeps_a_later_command_center_open ();
    a_pending_dot_cannot_dismiss_a_reopened_command_center ();
    queued_cached_dot_open_survives_personal_token_rotation ();
    queued_dot_directory_survives_personal_token_rotation ();
    queued_dot_result_survives_rotation ();
    parked_dot_requires_fresh_access_after_opt_in ();
    interrupted_cached_presentation_leaves_safely_on_escape_or_denial ();
    embedded_shared_dot_open_preserves_dock_until_success ();
    paged_discovery_lists_shared_dots_without_opening_their_rooms ();
    receipt_tracks_the_latest_outgoing_message ();
    a_late_download_failure_cannot_erase_a_recovered_upload ();
    looking_up_new_dot_tasks_does_not_postpone_refreshing_known_tasks ();
    closing_dot_cancels_task_status_lookups ();
    dot_reader_searches_and_jumps_to_a_reply_outside_room_history ();
    dot_reply_read_login_change_forgets_visible_and_parked_rooms () ]

(* ---- executable semantic pins ---- *)
let dots_automation_directory_pin =
  let module D = Codex_dots_images_account_links_sending_surface in
  D.max_previews = 64
  && D.dot_is_active ~has_room:true ~feature_enabled:true
  && not (D.dot_is_active ~has_room:true
            ~feature_enabled:false)
  && D.embedded_task_gate ~has_parent_content:true
       ~deleted:false ~author_is_member:true
       ~has_automation_ids:true ~verifying:false
  && not (D.embedded_task_gate ~has_parent_content:true
            ~deleted:true ~author_is_member:true
            ~has_automation_ids:true ~verifying:false)
  && D.refresh_interval_secs = 30
