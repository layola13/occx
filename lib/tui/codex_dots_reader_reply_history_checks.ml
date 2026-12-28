(* codex dots reader reply history checks: body transcription.
   Upstream: dots reader, reply history and send reconciliation tests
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

(* ---- src/app/dots/reader_tests.rs ---- *)

(* src/app/dots/reader_tests.rs:387 *)
let dot_reply_history_404_rechecks_room_access_before_revoking () =
  scenario
    [ Act "use serde_json::json;";
      Act "use wiremock::Mock;";
      Check "for (status, parked) in [(200, false), (404, false), (404, tru \
      e), (500, false)] { let http = MockServer::start()..." ]

(* src/app/dots/reader_tests.rs:522 *)
let dot_reply_panel_keeps_room_and_draft_through_repeated_visits () =
  scenario
    [ Act "use crate::app::owned_transcript::tests::buffer_text;";
      Act "use crossterm::event::MouseButton::Left;";
      Setup "let mut app = make_test_app().await;";
      Setup "let (mut server, client) = connect_fixture_dot(&mut app).await \
      ?;";
      Check "assert!(tui.terminal.previous_buffer()[body].modifier.contains \
      (dim));";
      Check "assert!(frame(&tui).contains(\"Esc to navigate\"));";
      Check "assert!(app.dot_composer_focused());";
      Check "assert_eq!( app.chat_widget.composer_text_with_pending(), \"Pl \
      ease include the Xsetup steps\" );" ]

(* src/app/dots/reader_tests.rs:745 *)
let dot_replies_reader_renders_history_and_original_message_states () =
  scenario
    [ Act "use crate::dot::MessageAction;";
      Act "use ratatui::buffer::Buffer;";
      Setup "let mut app = make_test_app().await;";
      Setup "let (server, client) = connect_fixture_dot(&mut app).await?;";
      Snapshot "insta::assert_snapshot!(timestamps.replace_all(&screens.join( \
      \"\\n---\\n\"), \"[time]\"));";
      Check "assert_eq!( reader.history_state(), crate::pager_overlay::Tran \
      scriptHistoryState::LoadingOlder );";
      Check "assert!(app.overlay.is_none());" ]

(* src/app/dots/reader_tests.rs:852 *)
let pending_dot_open_respects_escape_and_account_changes () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.bind_thread_view(Some(ThreadId::new()));";
      Act "app.chat_widget.local_settings.tui.animations = false;";
      Setup "let mut server = crate::start_embedded_app_server_for_picker(& \
      app.config).await?;";
      Check "assert!(app.chat_widget.opening_dot.is_none());";
      Check "assert_eq!(generation(&app), first);";
      Snapshot "insta::assert_snapshot!(composer, @\" ◌ Summoning your Dot… Es \
      c to cancel › unfinished draft \");";
      Check "assert!(app.chat_widget.opening_dot.is_none());" ]

(* src/app/dots/reader_tests.rs:913 *)
let dot_header_sanitizes_display_and_copy_text () =
  scenario
    [ Setup "let header = crate::dot::cell::Header::new(\"\\x1b[31mJuniper \
      \\x1b[0m\\nroom\", None);";
      Check "assert_eq!( header.raw_lines(), vec![ratatui::text::Line::from \
      (\"Juniper room\")] );";
      Check "assert_eq!( header.display_lines( 64)[0].to_string(), \"● Juni \
      per room\" );" ]

(* src/app/dots/reader_tests.rs:926 *)
let dot_reconnect_targets_parked_coding_thread () =
  scenario
    [ Setup "let (mut app, mut events, _) = crate::app::tests::make_test_ap \
      p_with_channels().await;";
      Setup "let coding_thread = ThreadId::new();";
      Act "app.chat_widget.dot_room = Some(\"room\".into());";
      Check "assert_eq!(app.reconnect_thread_id(), None);";
      Act "app.app_server_target = AppServerTarget::LocalDaemon { allow_e \
      mbedded_fallback: true, endpoint: crate::resolve_r...";
      Check "while let Ok(event) = events.try_recv() { app.handle_event(&mu \
      t tui, &mut server, event).await?; } assert!(app.i...";
      Check "assert_eq!(app.reconnect_thread_id(), Some(coding_thread));";
      Check "assert_eq!(app.current_displayed_thread_id(), None);" ]

(* src/app/dots/reader_tests.rs:953 *)
let ctrl_slash_cycles_through_docked_agents_and_recovers_from_dot_open_failure () =
  scenario
    [ Act "use crate::app::sidebar::PaneFocus;";
      Act "use crate::app::sidebar::SidebarContent;";
      Setup "let mut app = make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "for (result, remains_available) in [ (Err(anyhow::anyhow!(\"Do \
      t network unavailable\")), true), (Ok(None), false),..." ]

(* src/app/dots/reader_tests.rs:1012 *)
let mock_dot_account () =
  scenario
    [ Act "wiremock::Mock::given(wiremock::matchers::path(\"/wham/account \
      s/check\")) .respond_with( wiremock::ResponseTemplat..." ]

(* src/app/dots/reader_tests.rs:1023 *)
let seed_dot_login () =
  scenario
    [ Act "seed_dot_login_with_account(app, \"account\")" ]

(* src/app/dots/reader_tests.rs:1027 *)
let seed_dot_login_with_account () =
  scenario
    [ Act "seed_dot_membership(app, account, Some(\"membership\"))" ]

(* src/app/dots/reader_tests.rs:1031 *)
let seed_dot_membership () =
  scenario
    [ Act "use app_test_support::ChatGptAuthFixture;";
      Act "use app_test_support::write_chatgpt_auth;";
      Setup "let claims = json!({\"https://api.openai.com/auth\": { \"chatg \
      pt_account_id\": account, \"chatgpt_user_id\": \"viewer\",...";
      Setup "let token = URL_SAFE_NO_PAD.encode(claims.to_string());" ]

(* src/app/dots/reader_tests.rs:1057 *)
let finish_dot_open () =
  scenario
    [ Act "tokio::time::timeout(Duration::from_secs(10), async { while le \
      t Some(event) = events.recv().await { match event ..." ]

(* src/app/dots/reader_tests.rs:1089 *)
let connect_with_stable_fixture_login () =
  scenario
    [ Act "use codex_app_server_protocol::GetAuthStatusResponse;";
      Act "use codex_app_server_protocol::JSONRPCMessage;";
      Setup "let listener = tokio::net::TcpListener::bind(\"127.0.0.1:0\"). \
      await?;";
      Setup "let endpoint = crate::RemoteAppServerEndpoint::WebSocket { web \
      socket_url: format!(\"ws://{}\", listener.local_addr..." ]

(* src/app/dots/reader_tests.rs:1143 *)
let message_batch () =
  scenario
    [ Setup "let payload = serde_json::json!({\"message\": message});";
      Act "Batch { updates: vec![Update::Added(AddedMessage::from_payload \
      (&payload))], offsets: Default::default(), }" ]

(* src/app/dots/reader_tests.rs:1151 *)
let finish_dot_refresh () =
  scenario
    [ Act "loop { let event = next_directory_event(events, |e| { matches! \
      (e, Event::PageUpdated(..) | Event::Refreshed(..))..." ]

(* src/app/dots/reader_tests.rs:1174 *)
let deleted_dot_message_on_an_older_page_does_not_survive_reopening () =
  scenario
    [ Act "use chrono::TimeZone as _;";
      Act "use ratatui::buffer::Buffer;";
      Setup "let http = MockServer::start().await;";
      Setup "let mut app = make_test_app().await;";
      Check "assert_eq!(cached_ids, [\"keep\", \"newest\"]);";
      Check "assert!(text.contains(\"Still visible\"), \"{text}\");";
      Check "assert!(!text.contains(\"Deleted message\"), \"{text}\");";
      Snapshot "for items in [vec![message(\"keep\", 1, \"Edited message\")],  \
      vec![]] { let parked = items.is_empty(); Mock::given(m..." ]

(* src/app/dots/reader_tests.rs:1655 *)
let dot_open_drains_coding_output_and_pages_into_pager_selection () =
  scenario
    [ Act "use ratatui::buffer::Buffer;";
      Act "use ratatui::layout::Rect;";
      Setup "let mut app = make_test_app().await;";
      Setup "let (mut server, client) = connect_fixture_dot(&mut app).await \
      ?;";
      Check "assert_eq!(text, [\"Juniper\", \"Recent Dot message\"]);";
      Check "assert!(overlay.is_select_mode());";
      Check "assert_eq!( overlay.history_state(), TranscriptHistoryState::L \
      oadingBeginning );";
      Check "assert_eq!(overlay.history_state(), TranscriptHistoryState::Co \
      mplete);" ]

(* src/app/dots/reader_tests.rs:1789 *)
let dot_reply_quotes_follow_parent_visibility_and_confirmed_removal () =
  scenario
    [ Act "use crate::dot::MessageAction;";
      Act "use crate::dot::live::Batch;";
      Setup "let mut app = make_test_app().await;";
      Setup "let (server, client) = connect_fixture_dot(&mut app).await?;";
      Snapshot "for (author, deleted) in [(\"other\", false), (\"dot-member\", \
       true)] { parent.account_user_id = Some(author.into())...";
      Check "assert!( app.threads .dots .room .as_ref() .unwrap() .pending_ \
      sends .is_empty() );";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"My  \
      draft\");";
      Check "assert_eq!( app.chat_widget.dot_reply.as_ref().unwrap().previe \
      w_text(), \"Original message unavailable\" );" ]

(* src/app/dots/reader_tests.rs:1906 *)
let identical_failed_dot_sends_restore_one_draft_and_request_id_at_a_time () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (mut server, client) = connect_fixture_dot(&mut app).await \
      ?;";
      Act "app.app_event_tx = crate::app_event_sender::AppEventSender::ne \
      w(tx);";
      Act "install_fixture_dot(&mut app, &mut tui, client);";
      Check "while failed.len() < 2 || notices.len() < 2 { let event = toki \
      o::time::timeout(Duration::from_secs(10), events.r...";
      Snapshot "insta::assert_snapshot!(notices.join(\"\\n\"), @\" ■ Send fail \
      ed. Your message is back in the composer. ■ Send faile...";
      Check "for (index, request) in failed.into_iter().enumerate() { asser \
      t_eq!(app.chat_widget.composer_text_with_pending()..." ]

(* src/app/dots/reader_tests.rs:1984 *)
let delayed_dot_confirmation_only_clears_the_original_draft () =
  scenario
    [ Act "use crate::dot::transport::Page;";
      Setup "let mut app = make_test_app().await;";
      Setup "let (mut server, client) = connect_fixture_dot(&mut app).await \
      ?;";
      Act "app.app_event_tx = crate::app_event_sender::AppEventSender::ne \
      w(tx);";
      Snapshot "for (index, edit, submit_before_confirmation, older_page) in [ \
       (1, None, false, false), (2, Some(\"Edited draft\")..." ]

(* src/app/dots/reader_tests.rs:2149 *)
let submitted_dot_text_survives_switching_before_dispatch_and_failed_retry () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (mut server, client) = connect_fixture_dot(&mut app).await \
      ?;";
      Check "assert_ne!(origin, server.backend_id());";
      Act "app.app_event_tx = crate::app_event_sender::AppEventSender::fo \
      r_app(tx).for_backend(origin);";
      Act "install_fixture_dot(&mut app, &mut tui, client);";
      Check "assert_eq!(app.chat_widget.view_id().backend_id, Some(origin)) \
      ;";
      Check "assert!(app.chat_widget.composer_is_empty());";
      Check "let request = loop { let event = tokio::time::timeout(Duration \
      ::from_secs(10), events.recv()) .await? .expect(\"s..." ]

(* src/app/dots/reader_tests.rs:2400 *)
let identical_dot_sends_keep_distinct_ids_when_close_races_dispatch () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (mut server, client) = connect_fixture_dot(&mut app).await \
      ?;";
      Act "install_fixture_dot(&mut app, &mut tui, client);";
      Act "app.threads .dots .room .as_mut() .unwrap() .sends .push(async \
       move { let _ = hold.await; });";
      Check "assert!(app.restore_next_dot_send());";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"OK \
      \");";
      Check "assert_ne!( app.chat_widget.dot_retry_draft.as_ref().unwrap(). \
      request, first );";
      Check "assert_eq!(app.threads.dots.room.as_ref().unwrap().retries.len \
      (), 1);" ]

(* src/app/dots/reader_tests.rs:2465 *)
let queued_dot_send_rechecks_account_after_waiting () =
  scenario
    [ Act "use app_test_support::ChatGptAuthFixture;";
      Act "use app_test_support::write_chatgpt_auth;";
      Setup "let http = MockServer::start().await;";
      Setup "let mut app = make_test_app().await;";
      Check "loop { let event = tokio::time::timeout(Duration::from_secs(10 \
      ), events.recv()) .await? .expect(\"queued send com...";
      Check "assert_eq!( app.chat_widget.composer_text_with_pending(), \"or \
      iginal account only\" );";
      Check "assert_eq!(app.threads.dots.room.as_ref().unwrap().retries.len \
      (), 1);" ]

(* src/app/dots/reader_tests.rs:2534 *)
let live_dot_messages_render_before_history_and_reconcile_both_send_orders () =
  scenario
    [ Act "use serde_json::json;";
      Setup "let mut app = make_test_app().await;";
      Setup "let (server, client) = connect_fixture_dot(&mut app).await?;";
      Act "install_fixture_dot(&mut app, &mut tui, client);";
      Check "assert_eq!(rows(&app), [\"From Desktop\"]);";
      Check "assert_eq!(room.sync.observed.as_deref(), Some(\"desktop\"));";
      Check "assert!( room.sync.read_task.is_none(), \"catch up before mark \
      ing the tail read\" );";
      Check "for (second, text) in [(1, \"Push first\"), (2, \"Ack first\") \
      ] { let request = Uuid::new_v4(); let sent = incoming(..." ]

(* src/app/dots/reader_tests.rs:2628 *)
let dot_receipt_update_keeps_indexed_cells_correct_after_history_insertion () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (server, client) = connect_fixture_dot(&mut app).await?;";
      Act "install_fixture_dot(&mut app, &mut tui, client);";
      Act "app.transcript_cells.push(header.clone());";
      Check "assert!(Arc::ptr_eq(&app.transcript_cells[0], &header));";
      Check "assert!(Arc::ptr_eq(&app.transcript_cells[51], &unchanged));";
      Check "assert_eq!(rows, expected);";
      Check "assert_eq!( (last.message.id.as_str(), last.receipt.as_deref() \
      ), (\"101\", Some(\"Delivered\")) );" ]

(* src/app/dots/reader_tests.rs:2702 *)
let dot_status_stays_by_the_draft_and_background_updates_stay_out_of_history () =
  scenario
    [ Act "use crate::dot::live::Activity;";
      Act "use crate::dot::live::Batch;";
      Setup "let mut app = make_test_app().await;";
      Setup "let (mut server, client) = connect_fixture_dot(&mut app).await \
      ?;";
      Check "assert_eq!(app.chat_widget.view_id(), &view);";
      Check "assert_eq!(app.chat_widget.capture_thread_input_state(), input \
      );";
      Check "assert_eq!(app.root_thread_id(), None);";
      Check "assert_eq!(app.threads.dots.origin, None);" ]

(* src/app/dots/reader_tests.rs:2881 *)
let dot_reaction_survives_an_older_read_until_a_fresh_read_reconciles_it () =
  scenario
    [ Setup "let http = wiremock::MockServer::start().await;";
      Act "wiremock::Mock::given(wiremock::matchers::method(\"POST\")) .r \
      espond_with( wiremock::ResponseTemplate::new(503).se...";
      Setup "let mut app = make_test_app().await;";
      Act "app.config.chatgpt_base_url = http.uri();";
      Check "while let Some(event) = events.recv().await { if let AppEvent: \
      :Dot(Event::ReactionFinished(id, attempt, delivery...";
      Check "assert_eq!( room.reply_histories[0].replies[&message.id].react \
      ions, expected.reactions );";
      Check "for incoming in [&message, &expected] { app.finish_dot_snapsho \
      t( &mut tui, generation, Ok(Snapshot { viewer: \"vi...";
      Check "for event in [ TuiEvent::Key(KeyCode::Char('+').into()), TuiEv \
      ent::Key(prefix), TuiEvent::FocusLost, TuiEvent::F..." ]

(* src/app/dots/reader_tests.rs:3015 *)
let install_fixture_dot () =
  scenario
    [ Act "app.config.features.enable(Feature::TuiDots).unwrap();";
      Setup "let init = app.chatwidget_init_for_forked_or_resumed_thread( t \
      ui, app.config.clone(), None, );";
      Act "app.replace_chat_widget(ChatWidget::new_for_dot(init, \"room\" \
      .into(), \"Juniper\"));" ]

(* src/app/dots/reader_tests.rs:3053 *)
let connect_fixture_dot () =
  scenario
    [ Act "app.config.chatgpt_base_url = \"http://127.0.0.1:1\".into();";
      Setup "let server = crate::start_embedded_app_server_for_picker(&app. \
      config).await?;";
      Setup "let client = Client::connect(&app.config, &server.request_hand \
      le()) .await .expect(\"connect with fixture login\");";
      Act "Ok((server, client))" ]

(* src/app/dots/reader_tests.rs:3063 *)
let only_visible_room_files_request_a_preview_and_stale_results_are_ignored () =
  scenario
    [ Act "use crate::history_cell::HistoryRenderMode;";
      Act "use ratatui::buffer::Buffer;";
      Setup "let mut app = make_test_app().await;";
      Setup "let http = MockServer::start().await;";
      Check "assert!(app.transcript_view.visible_dot_files().is_empty());";
      Check "assert!(app.transcript_view.visible_dot_files().is_empty());";
      Check "assert!(before.contains(\"Attachment\"), \"{before}\");";
      Check "assert!(app.transcript_view.visible_dot_files().is_empty());" ]

(* src/app/dots/reader_tests.rs:3279 *)
let reconnect_retains_the_publication_identity_of_a_replaced_image () =
  scenario
    [ Act "use serde_json::json;";
      Act "use std::time::Duration;";
      Setup "let mut app = make_test_app().await;";
      Setup "let http = MockServer::start().await;";
      Snapshot "for _ in 0..2 { if let Some(original) = published.first() { im \
      age::RgbImage::from_pixel(8, 8, image::Rgb([255, 0...";
      Check "assert_ne!(replacement, published[0]);";
      Check "assert!(app.restore_next_dot_send());";
      Check "assert!(app.threads.dots.room.as_ref().unwrap().retries.is_emp \
      ty());" ]

(* ---- src/app/dots/replies_tests.rs ---- *)

(* src/app/dots/replies_tests.rs:9 *)
let reply_refresh_reaches_a_displaced_message_after_a_gap_or_cursor_expiry () =
  scenario
    [ Setup "let page = |range: std::ops::RangeInclusive<u8>, text| { let i \
      tems: Vec<_> = range.map(|n| json!({ \"id\": n.to_st...";
      Setup "let receive = |history: &mut ReplyThreadHistory, page| { for m \
      essage in history.receive(Ok(page)) { history .rep...";
      Check "for gap in [true, false] { let mut history = ReplyThreadHistor \
      y::new(\"root\".into()); history.open( None); assert..." ]

(* ---- src/app/dots/reply_tests.rs ---- *)

(* src/app/dots/reply_tests.rs:55 *)
let conversation_only_returns_from_dot_navigation_without_typing_a_held_key () =
  scenario
    [ Setup "let (mut app, mut server, mut tui) = fixture( true).await?;";
      Act "app.enhanced_keys_supported = true;";
      Act "app.local_settings.tui.keymap = toml::from_str(\"[global]\\nhi \
      de_all_sidebars = ['leader o', 'leader ctrl-/', 'lea...";
      Setup "let ctrl = |ch| KeyEvent::new(KeyCode::Char(ch), KeyModifiers: \
      :CONTROL);";
      Check "for stroke in [ctrl('x'), plus, plus] { Box::pin(app.handle_tu \
      i_event(&mut tui, &mut server, TuiEvent::Key(strok...";
      Check "assert!( !app.chat_widget .active_view_is(crate::dot::reaction \
      s::PICKER_ID) );";
      Check "for (suffix, pane_open) in [ (KeyCode::Char('o').into(), true) \
      , (ctrl('7'), true), (ctrl('/'), false), ] { if pa..." ]

(* src/app/dots/reply_tests.rs:115 *)
let a_draw_during_an_edit_keeps_copy_and_reply_on_the_focused_message () =
  scenario
    [ Act "use crate::clipboard_copy::worker::PasteSource;";
      Setup "let (mut app, mut server, mut tui) = fixture( true).await?;";
      Act "app.dot_message_action(&mut tui, MessageAction::Exchange(\"9\" \
      .into()));";
      Setup "let room = app.threads.dots.room.as_ref().unwrap();";
      Check "for event in [ TuiEvent::Draw, key('c'), key(':'), TuiEvent::P \
      aste(\"rocket\".into()), ] { Box::pin(app.handle_tui...";
      Check "assert!( screen.contains(\"After edit\") && screen.contains(\" \
      🚀\") && !screen.contains(\"Before edit\"), \"{screen}\" );";
      Check "assert_eq!( ( tui.clipboard.copied_text(PasteSource::Clipboard \
      ), addressed.as_str() ), (\"After edit\", \"target\") );" ]

(* src/app/dots/reply_tests.rs:176 *)
let nested_quote_refreshes_when_only_its_child_is_loaded () =
  scenario
    [ Setup "let (mut app, mut server, mut tui) = fixture( true).await?;";
      Act "app.threads.dots.room.as_mut().unwrap().messages.truncate(1);";
      Act "app.dot_message_action(&mut tui, MessageAction::Exchange(\"0\" \
      .into()));";
      Setup "let room = app.threads.dots.room.as_ref().unwrap();";
      Check "assert!(app.chat_widget.dot_reply.is_none());";
      Check "assert!(!screen.contains(\"Before edit\"), \"{screen}\");";
      Check "assert!(screen.contains(\"Original message deleted\"), \"{scre \
      en}\");";
      Snapshot "insta::assert_snapshot!(quotes.join(\"\\n\"), @r\" · Original  \
      message unavailable · Original message unavailable · O..." ]

let all_scenarios =
  [ dot_reply_history_404_rechecks_room_access_before_revoking ();
    dot_reply_panel_keeps_room_and_draft_through_repeated_visits ();
    dot_replies_reader_renders_history_and_original_message_states ();
    pending_dot_open_respects_escape_and_account_changes ();
    dot_header_sanitizes_display_and_copy_text ();
    dot_reconnect_targets_parked_coding_thread ();
    ctrl_slash_cycles_through_docked_agents_and_recovers_from_dot_open_failure ();
    mock_dot_account ();
    seed_dot_login ();
    seed_dot_login_with_account ();
    seed_dot_membership ();
    finish_dot_open ();
    connect_with_stable_fixture_login ();
    message_batch ();
    finish_dot_refresh ();
    deleted_dot_message_on_an_older_page_does_not_survive_reopening ();
    dot_open_drains_coding_output_and_pages_into_pager_selection ();
    dot_reply_quotes_follow_parent_visibility_and_confirmed_removal ();
    identical_failed_dot_sends_restore_one_draft_and_request_id_at_a_time ();
    delayed_dot_confirmation_only_clears_the_original_draft ();
    submitted_dot_text_survives_switching_before_dispatch_and_failed_retry ();
    identical_dot_sends_keep_distinct_ids_when_close_races_dispatch ();
    queued_dot_send_rechecks_account_after_waiting ();
    live_dot_messages_render_before_history_and_reconcile_both_send_orders ();
    dot_receipt_update_keeps_indexed_cells_correct_after_history_insertion ();
    dot_status_stays_by_the_draft_and_background_updates_stay_out_of_history ();
    dot_reaction_survives_an_older_read_until_a_fresh_read_reconciles_it ();
    install_fixture_dot ();
    connect_fixture_dot ();
    only_visible_room_files_request_a_preview_and_stale_results_are_ignored ();
    reconnect_retains_the_publication_identity_of_a_replaced_image ();
    reply_refresh_reaches_a_displaced_message_after_a_gap_or_cursor_expiry ();
    conversation_only_returns_from_dot_navigation_without_typing_a_held_key ();
    a_draw_during_an_edit_keeps_copy_and_reply_on_the_focused_message ();
    nested_quote_refreshes_when_only_its_child_is_loaded () ]

(* ---- executable semantic pins ---- *)
let dots_reader_reply_history_pin =
  let module D = Codex_dots_images_account_links_sending_surface in
  D.pending_message_id "abc" = "local:abc"
  && D.dot_send_cancelled_error = "Dot send cancelled"
  && D.reply_target_unavailable_message
     = "Reply target unavailable. Choose another message or \
        press Esc to clear the reply."
  && D.request_dot_previews_gate ~active:true
       ~room_matches:true ~visible_source:`Visible
  && not (D.request_dot_previews_gate ~active:true
            ~room_matches:false ~visible_source:`Visible)
