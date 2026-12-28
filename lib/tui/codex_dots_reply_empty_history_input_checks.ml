(* codex dots reply empty history input checks: body transcription.
   Upstream: dots replies, empty-state animation, experimental features, history pagination, input ownership and loaded threads tests
   at 52baeae (43 declarations), as ordered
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

(* ---- src/app/dots/reply_tests.rs ---- *)

(* src/app/dots/reply_tests.rs:232 *)
let uninterrupted_dot_replies_keep_the_exchange_accessible () =
  scenario
    [ Act "use crate::app::owned_transcript::tests::mouse;";
      Act "use crossterm::event::MouseButton::Left;";
      Setup "let mut app = make_test_app().await;";
      Setup "let (mut server, client) = connect_fixture_dot(&mut app).await \
      ?;";
      Check "assert!(room.find_message(\"widget\").is_some());";
      Snapshot "for events in [ vec![mouse(Down(Left), x, y), mouse(Up(Left),  \
      x, y)], vec![ TuiEvent::Key(KeyEvent::new(KeyCode:..." ]

(* src/app/dots/reply_tests.rs:397 *)
let hidden_dot_rows_stay_out_of_replies_and_read_targets () =
  scenario
    [ Setup "let (mut app, server, mut tui) = fixture( true).await?;";
      Setup "let room = app.threads.dots.room.as_mut().unwrap();";
      Act "room.messages.truncate(6);";
      Act "for i in [0, 3] { Arc::make_mut(&mut room.messages[i]).content \
       = serde_json::from_value(json!({ \"text\":\" \\u{1b}[...";
      Check "assert_eq!(room.last_visible_message().unwrap().id, \"4\");";
      Check "assert_eq!(app.transcript_cells.len(), 2);";
      Check "for id in [\"2\", \"3\", \"5\"] { app.dot_message_action(&mut  \
      tui, MessageAction::Reply(id.into())); assert!(app.chat_...";
      Snapshot "insta::assert_snapshot!(replies, @r\" dot │ Question 1? dot │  \
      📎 notes.md \");" ]

(* src/app/dots/reply_tests.rs:448 *)
let opened_reply_stays_selected_after_scrolling_into_the_panel () =
  scenario
    [ Setup "let mut screens = Vec::new();";
      Snapshot "for (owned, width, height) in [ (true, 80, 18), (true, 80, 16) \
      , (true, 46, 9), (false, 80, 18), ] { let (mut app..." ]

(* src/app/dots/reply_tests.rs:531 *)
let replies_composer_copies_a_dragged_selection_on_explicit_request () =
  scenario
    [ Act "use crate::app::owned_transcript::tests::mouse;";
      Act "use crossterm::event::MouseButton::Left;";
      Setup "let draft = \"hello world\";";
      Check "for right_click in [false, true] { let (mut app, mut server, m \
      ut tui) = fixture( true).await?; app.local_setting..." ]

(* src/app/dots/reply_tests.rs:582 *)
let editing_replies_in_a_short_terminal_hides_room_thumbnails () =
  scenario
    [ Act "use crate::dot::MessageAction;";
      Act "use crate::dot::transport::Attachment;";
      Setup "let (mut app, mut server, mut tui) = fixture( true).await?;";
      Setup "let room = app.threads.dots.room.as_mut().unwrap();";
      Check "assert_eq!(tui.retained_images.len(), 1);";
      Check "assert!(app.dot_composer_focused());";
      Check "assert!(tui.retained_images.is_empty());" ]

(* src/app/dots/reply_tests.rs:615 *)
let sixel_geometry_changes_keep_dot_find_in_place_and_the_draft_intact () =
  scenario
    [ Act "use crate::dot::transport::Attachment;";
      Act "use crate::dot::transport::Preview;";
      Setup "let (mut app, server, mut tui) = fixture( true).await?;";
      Setup "let room = app.threads.dots.room.as_mut().unwrap();";
      Check "for size in [Some((8, 16)), None, Some((12, 24))] { view.set_d \
      ot_test_size(size); let height = view.dot_content_..." ]

(* src/app/dots/reply_tests.rs:685 *)
let replies_keep_quotes_to_earlier_replies_but_not_the_root () =
  scenario
    [ Setup "let (mut app, mut server, mut tui) = fixture( true).await?;";
      Setup "let room = app.threads.dots.room.as_mut().unwrap();";
      Act "room.messages.truncate(3);";
      Act "for message in &mut room.messages[1..] { Arc::make_mut(message \
      ).reply_to = Some(serde_json::from_value(json!({ \"...";
      Snapshot "for event in [ TuiEvent::Draw, TuiEvent::Key(KeyEvent::new(Key \
      Code::Char('x'), KeyModifiers::CONTROL)), TuiEvent..." ]

(* src/app/dots/reply_tests.rs:802 *)
let consecutive_escape_returns_from_inline_replies_and_room_reader () =
  scenario
    [ Setup "let (mut app, mut server, mut tui) = fixture( false).await?;";
      Check "for event in [ TuiEvent::Draw, TuiEvent::Key(KeyEvent::new(Key \
      Code::Char('x'), KeyModifiers::CONTROL)), TuiEvent..." ]

(* src/app/dots/reply_tests.rs:827 *)
let returning_from_replies_preserves_the_accepted_find_hit () =
  scenario
    [ Setup "let (mut app, mut server, mut tui) = fixture( false).await?;";
      Check "for event in [ TuiEvent::Draw, TuiEvent::Key(KeyCode::F(3).int \
      o()), TuiEvent::Paste(\"Question\".into()), TuiEvent..." ]

(* src/app/dots/reply_tests.rs:854 *)
let enter_on_the_original_in_replies_keeps_the_reader_and_hints () =
  scenario
    [ Setup "let (mut app, mut server, mut tui) = fixture( true).await?;";
      Check "for event in [ TuiEvent::Draw, TuiEvent::Key(KeyEvent::new(Key \
      Code::Char('x'), KeyModifiers::CONTROL)), TuiEvent..." ]

(* ---- src/app/dots/sending_tests.rs ---- *)

(* src/app/dots/sending_tests.rs:8 *)
let ready_correction_waits_for_original_but_another_room_does_not () =
  scenario
    [ Setup "let mut room = SendQueue::default();";
      Setup "let mut other_room = SendQueue::default();";
      Act "room.push(async move { wait_for_original.await.unwrap(); first \
      .send(\"original\").unwrap(); });";
      Act "room.push(async move { wait_for_correction.await.unwrap(); sec \
      ond.send(\"correction\").unwrap(); });";
      Check "assert_eq!(received.recv().await, Some(\"other room\"));";
      Check "assert!(received.try_recv().is_err());";
      Check "assert_eq!(received.recv().await, Some(\"original\"));";
      Check "assert_eq!(received.recv().await, Some(\"correction\"));" ]

(* ---- src/app/empty_state_animation_tests.rs ---- *)

(* src/app/empty_state_animation_tests.rs:8 *)
let has_blossom () =
  scenario
    [ Act "text(crate::custom_terminal::test_support::last_rendered_buffe \
      r( &tui.terminal, )) .chars() .any(|ch| ('\\u{2801}..." ]

(* src/app/empty_state_animation_tests.rs:40 *)
let fresh_logo_returns_only_to_the_ordinary_composer () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.local_settings.tui.animations = true;";
      Setup "let size = Size::new( 120, 44);";
      Act "tui.set_owned_screen( true)?;";
      Check "assert!(has_blossom(&tui));";
      Check "assert!(!has_blossom(&tui));";
      Check "assert_eq!(tui.terminal.last_known_cursor_pos, cursor);";
      Check "assert!(has_blossom(&tui));" ]

(* src/app/empty_state_animation_tests.rs:91 *)
let non_startup_history_dismisses_logo_until_a_new_thread () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.local_settings.tui.animations = true;";
      Setup "let size = Size::new( 120, 64);";
      Act "tui.set_owned_screen( true)?;";
      Check "assert!(has_blossom(&tui));";
      Check "assert!(app.chat_widget.finish_rate_limit_reset_hint_refresh(  \
      request, Vec::new(), Ok(codex_app_server_protocol:...";
      Check "assert!(app.chat_widget.empty_state_composer().is_some());";
      Check "assert!(has_blossom(&tui));" ]

(* src/app/empty_state_animation_tests.rs:179 *)
let empty_state_animation_preserves_header_cursor_and_footer () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.local_settings.tui.animations = true;";
      Setup "let size = Size::new( 120, 44);";
      Act "tui.set_owned_screen( true)?;";
      Check "assert!(!has_blossom(&tui));";
      Check "assert_eq!(draw(&mut app, &mut tui, size)?, before_bottom);";
      Check "assert!(has_blossom(&tui));";
      Check "assert_eq!(tui.terminal.last_known_cursor_pos, cursor);" ]

(* src/app/empty_state_animation_tests.rs:250 *)
let submitting_a_draft_dismisses_logo_even_after_clear () =
  scenario
    [ Setup "let (mut app, _events, _ops) = crate::app::tests::make_test_ap \
      p_with_channels().await;";
      Act "app.local_settings.tui.animations = true;";
      Setup "let size = Size::new( 120, 44);";
      Act "tui.set_owned_screen( true)?;";
      Check "assert!(has_blossom(&tui));";
      Check "assert!(has_blossom(&tui));";
      Check "assert!(text(drafting).contains(\"first prompt\"));";
      Check "assert!(has_blossom(&tui));" ]

(* src/app/empty_state_animation_tests.rs:291 *)
let empty_state_animation_survives_plain_transcript_clicks () =
  scenario
    [ Act "use crossterm::event::MouseButton;";
      Act "use crossterm::event::MouseEvent;";
      Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let size = Size::new( 120, 44);";
      Check "for (kind, column, visible) in [ (MouseEventKind::Down(MouseBu \
      tton::Left), 4, true), (MouseEventKind::Up(MouseBu...";
      Check "assert!(!has_blossom(&tui));";
      Check "assert!(has_blossom(&tui));" ]

(* ---- src/app/experimental_features_tests.rs ---- *)

(* src/app/experimental_features_tests.rs:8 *)
let start_feature_server () =
  scenario
    [ Setup "let loader = LoaderOverrides { user_config_path: Some(selected \
      .clone()), user_config_profile: Some(\"work\".parse(...";
      Setup "let config = ConfigBuilder::default() .codex_home(home.to_path \
      _buf()) .loader_overrides(loader.clone()) .build()...";
      Act "Ok((server, started))" ]

(* src/app/experimental_features_tests.rs:49 *)
let experimental_features_use_selected_server_profile_and_preserve_task_settings () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let selected = AbsolutePathBuf::from_absolute_path(home.path() \
      .join(\"work.config.toml\"))?;";
      Act "std::fs::write(home.path().join(\"config.toml\"), \"# unselect \
      ed\\n\")?;";
      Act "std::fs::write(&selected, \"[features]\\nnetwork_proxy = true \
      \\n\")?;";
      Check "assert!(retry_rx.await?.unwrap_err().contains(\"still in progr \
      ess\"));";
      Check "assert!(matches!(events.try_recv()?, AppEvent::InsertHistoryCe \
      ll(_)));";
      Check "assert_eq!(result.warning, None);";
      Check "assert_eq!( catalog_rx .await? .map_err(|error| color_eyre::ey \
      re::eyre!(error))?, result.features );" ]

(* src/app/experimental_features_tests.rs:165 *)
let statusline_honors_server_requirements_over_conflicting_settings () =
  scenario
    [ Setup "let (app, _events, _ops) = make_test_app_with_channels().await \
      ;";
      Check "for required in [false, true] { let home = tempfile::tempdir() \
      ?; let selected = AbsolutePathBuf::from_absolute_p..." ]

(* src/app/experimental_features_tests.rs:204 *)
let statusline_distinguishes_managed_config_from_an_identical_user_setting () =
  scenario
    [ Setup "let (app, _events, _ops) = make_test_app_with_channels().await \
      ;";
      Setup "let home = tempfile::tempdir()?;";
      Act "std::fs::write(&selected, disabled)?;";
      Act "std::fs::write(&managed, \"\")?;";
      Check "for (contents, expected) in [(\"\", None), (disabled, Some(fal \
      se)), (\"\", None)] { std::fs::write(&managed, content..." ]

(* src/app/experimental_features_tests.rs:232 *)
let statusline_uses_the_startup_flag_until_restart () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let selected = AbsolutePathBuf::from_absolute_path(home.path() \
      .join(\"work.config.toml\"))?;";
      Act "std::fs::write(&selected, \"[features]\\ntui_extensions_status \
      line = true\\n\")?;";
      Act "std::fs::write(&managed, \"\")?;";
      Check "assert!(app.chat_widget.statusline_feature_enabled);";
      Check "assert_eq!( app.chat_widget.selected_statusline_provider(), So \
      me(&provider) );";
      Check "assert_eq!( app.chat_widget.selected_statusline_provider(), So \
      me(&provider) );";
      Check "assert!(!read_flag(&server).await?);" ]

(* ---- src/app/history_completion_tests.rs ---- *)

(* src/app/history_completion_tests.rs:42 *)
let split_turn_only_completes_on_the_page_with_its_last_item () =
  scenario
    [ Setup "let turns = vec![turn( \"turn\", TurnStatus::Completed, &[\"fi \
      rst\", \"second\", \"last\"], )];";
      Check "assert_eq!( group_turn_items(&payloads(&turns[0], &turns[0].it \
      ems[1..]), &turns), vec![(0..2, Some(&turns[0]))], );";
      Check "assert_eq!( group_turn_items(&payloads(&turns[0], &turns[0].it \
      ems[..1]), &turns), vec![(0..1, None)], );" ]

(* src/app/history_completion_tests.rs:59 *)
let multiple_turns_keep_item_groups_and_completion_order () =
  scenario
    [ Setup "let turns = vec![ turn(\"first\", TurnStatus::Completed, &[\"a \
      \", \"shared\"]), turn(\"second\", TurnStatus::Completed, ...";
      Setup "let items = turns .iter() .flat_map(|turn| payloads(turn, &tur \
      n.items)) .collect::<Vec<_>>();";
      Check "assert_eq!( group_turn_items(&items, &turns), vec![ (0..2, Som \
      e(&turns[0])), (2..3, Some(&turns[1])), (3..4, Som..." ]

(* src/app/history_completion_tests.rs:80 *)
let itemless_interruptions_keep_their_position_on_the_owning_page () =
  scenario
    [ Setup "let turns = [ turn(\"empty first\", TurnStatus::Interrupted, & \
      []), turn(\"failed\", TurnStatus::Failed, &[\"a\"]), tur...";
      Check "assert_eq!( group_turn_items(&payloads(&turns[1], &turns[1].it \
      ems), &turns), vec![ (0..0, Some(&turns[0])), (0.....";
      Check "assert_eq!( group_turn_items(&payloads(&turns[3], &turns[3].it \
      ems), &turns), vec![(0..1, Some(&turns[3]))], );" ]

(* ---- src/app/history_pagination_tests.rs ---- *)

(* src/app/history_pagination_tests.rs:39 *)
let overlapping_history_keeps_live_turn_state_and_newer_items () =
  scenario
    [ Setup "let mut current = vec![turn(\"shared\", TurnStatus::InProgress \
      , &[\"overlap\", \"live\"])];";
      Setup "let older = vec![ turn(\"old\", TurnStatus::Completed, &[\"fir \
      st\"]), turn(\"shared\", TurnStatus::Completed, &[\"befor...";
      Act "merge_older_turns(&mut current, older);";
      Check "assert_eq!( current, vec![ turn(\"old\", TurnStatus::Completed \
      , &[\"first\"]), turn( \"shared\", TurnStatus::InProgres..." ]

(* src/app/history_pagination_tests.rs:70 *)
let owned_paged_yank_only_copies_for_the_focused_thread () =
  scenario
    [ Act "use crate::clipboard_copy::worker::PasteSource;";
      Act "use crate::history_cell::PlainHistoryCell;";
      Setup "let mut app = make_test_app().await;";
      Setup "let mut server = Box::pin(crate::start_embedded_app_server_for \
      _picker(&app.config)).await?;";
      Check "for (id, expected) in [(other.thread_id, \"\"), (current, \"ol \
      d\\nnew\")] { let (target, overlay) = app.history_page_..." ]

(* src/app/history_pagination_tests.rs:120 *)
let fork_lineage_stays_before_repeated_older_history_pages () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.transcript_cells = vec![ Arc::new(ForkedThreadHistoryCell( \
       crate::history_cell::PlainHistoryCell::new(vec![\"...";
      Act "app.prepend_older_transcript_cells(vec![Arc::new(crate::histor \
      y_cell::PlainHistoryCell::new( vec![\"older history...";
      Setup "let rendered = app .transcript_cells .iter() .flat_map(|cell|  \
      cell.display_lines( 80)) .map(|line| { line.spans ...";
      Snapshot "insta::assert_snapshot!(rendered, @r###\" Thread forked from p \
      arent oldest history older history recent history \"..." ]

(* src/app/history_pagination_tests.rs:159 *)
let repeated_prompt_matching_removes_only_the_hidden_occurrence () =
  scenario
    [ Setup "let cells = vec![user_cell(\"repeat\"), user_cell(\"other\"),  \
      user_cell(\"repeat\")];";
      Setup "let persisted = vec![ (true, user_cell(\"repeat\")), (true, us \
      er_cell(\"repeat\")), (false, user_cell(\"other\")), (fa...";
      Check "assert_eq!(hidden_transcript_indices(&cells, persisted), vec![ \
      0],);" ]

(* src/app/history_pagination_tests.rs:171 *)
let resume_places_interruption_before_searches_split_across_pages () =
  scenario
    [ Setup "let (mut app, mut events, _) = crate::app::tests::make_test_ap \
      p_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(thread_id));";
      Act "canceled.items_view = TurnItemsView::NotLoaded;";
      Check "assert_eq!( rows, [ \"• Searched the web for canceled\", \"■ C \
      onversation interrupted - use /feedback if something ..." ]

(* src/app/history_pagination_tests.rs:231 *)
let generated_image_from_an_older_page_follows_its_answer () =
  scenario
    [ Setup "let (mut app, _, _) = crate::app::tests::make_test_app_with_ch \
      annels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(thread_id));";
      Act "app.local_settings.transcript_mode = crate::transcript_mode::T \
      ranscriptMode::Owned;";
      Check "for status in [TurnStatus::Completed, TurnStatus::Interrupted] \
       { let completed = status == TurnStatus::Completed..." ]

(* src/app/history_pagination_tests.rs:316 *)
let hidden_last_item_keeps_turn_groups_and_completion_boundaries () =
  scenario
    [ Setup "let computer = |id: &str| { serde_json::from_value(serde_json: \
      :json!({ \"type\": \"mcpToolCall\", \"id\": id, \"server\"...";
      Check "for status in [ TurnStatus::Completed, TurnStatus::Failed, Tur \
      nStatus::Interrupted, ] { let mut app = make_test_..." ]

(* src/app/history_pagination_tests.rs:421 *)
let browsing_waits_for_a_prompt_outside_the_initial_history_window () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "app.bind_thread_view(Some(thread_id));";
      Act "tui.set_owned_screen( true)?;";
      Check "assert!(app.backtrack.overlay_preview_active && app.browsing_n \
      eeds_history());";
      Check "assert!(app.browsing_needs_history());";
      Check "assert_eq!( ( app.backtrack.nth_user_message, crate::app_backt \
      rack::nth_user_position( &app.transcript_cells, ap...";
      Check "assert!(!app.browsing_needs_history());" ]

(* ---- src/app/history_ui_tests.rs ---- *)

(* src/app/history_ui_tests.rs:11 *)
let desktop_thread_opened_history_snapshot () =
  scenario
    [ Setup "let cell = history_cell::new_info_event( DESKTOP_THREAD_OPENED \
      _MESSAGE.to_string(), None, );";
      Snapshot "insta::assert_snapshot!(\"desktop_thread_opened_history\", ren \
      der_cell(&cell));" ]

(* src/app/history_ui_tests.rs:21 *)
let desktop_thread_open_error_history_snapshot () =
  scenario
    [ Setup "let cell = history_cell::new_error_event(desktop_thread_open_e \
      rror_message(\"launch failed\"));";
      Snapshot "insta::assert_snapshot!(\"desktop_thread_open_error_history\", \
       render_cell(&cell));" ]

(* src/app/history_ui_tests.rs:37 *)
let viewed_image_links_follow_workspace_locality () =
  scenario
    [ Setup "let dir = tempfile::tempdir()?;";
      Setup "let path = dir.path().join(\"frame.png\");";
      Act "image::RgbaImage::new(1, 1).save(&path)?;";
      Check "for (target, owner, linked) in [ (AppServerTarget::Embedded, N \
      one, false), (AppServerTarget::Embedded, Some(&own..." ]

(* src/app/history_ui_tests.rs:77 *)
let owned_clear_resets_navigation_and_retains_one_fresh_header () =
  scenario
    [ Setup "let (mut app, _rx, _op_rx) = make_test_app_with_channels().awa \
      it;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_owned_screen( true)?;";
      Act "app.insert_history_cell( &mut tui, Box::new(PlainHistoryCell:: \
      new(vec![\"old\".into()])), );";
      Check "assert_eq!(app.transcript_cells.len(), 1);";
      Check "assert_eq!( app.transcript_cells[0].display_lines( 80), app.cl \
      ear_ui_header_lines( 80), );";
      Check "assert_eq!( app.transcript_cells[0].raw_lines(), app.clear_ui_ \
      header_lines( 80), );";
      Check "assert!(app.transcript_view.is_following());" ]

(* ---- src/app/input.rs ---- *)

(* src/app/input.rs:1095 *)
let ownership_tests_decl =
  "mod ownership_tests; #[cfg(test)] mod tests { use super::super \
   ::test_support::make_test_app; #[tokio::test] async fn app_key \
   map_shortcuts_are_disabled_while_keymap_view_is_active() {"

(* src/app/input.rs:1102 *)
let app_keymap_shortcuts_are_disabled_while_keymap_view_is_active () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Check "assert!(app.app_keymap_shortcuts_available());";
      Setup "let keymap = app.keymap.clone();";
      Act "app.chat_widget.open_keymap_debug(&keymap);";
      Check "assert!(!app.app_keymap_shortcuts_available());" ]

(* ---- src/app/input_ownership_tests.rs ---- *)

(* src/app/input_ownership_tests.rs:7 *)
let selection_copy_cancels_a_pending_find_editor_chord () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_owned_screen( true)?;";
      Act "app.keymap = RuntimeKeymap::from_config(&serde_json::from_valu \
      e(serde_json::json!({ \"editor\": {\"move_line_start\"...";
      Check "for key in [ KeyEvent::new(KeyCode::Char('p'), KeyModifiers::C \
      ONTROL), KeyCode::Enter.into(), KeyCode::Esc.into(...";
      Check "assert_eq!( app.route_key_chord_event( &mut tui, KeyEvent::new \
      (KeyCode::Char('x'), KeyModifiers::CONTROL) ), Non...";
      Check "assert!(app.key_chord_matcher.is_pending());";
      Check "assert_eq!(app.route_key_chord_event(&mut tui, copy), Some(cop \
      y));" ]

(* src/app/input_ownership_tests.rs:59 *)
let keypress_inspector_distinguishes_ctrl_alt_c_from_ctrl_c () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "for (modifier, expected, cancel) in [ (KeyModifiers::ALT, \"ct \
      rl-alt-c\", 'c'), (KeyModifiers::SHIFT, \"ctrl-shift-..." ]

(* ---- src/app/loaded_threads.rs ---- *)

(* src/app/loaded_threads.rs:136 *)
let test_thread () =
  scenario
    [ Act "Thread { originator: None, environments: None, id: thread_id.t \
      o_string(), extra: None, session_id: thread_id.to_..." ]

(* src/app/loaded_threads.rs:175 *)
let thread_spawn_source () =
  scenario
    [ Act "serde_json::from_value(serde_json::json!({ \"subAgent\": { \"t \
      hread_spawn\": { \"parent_thread_id\": parent_thread_id...." ]

let all_scenarios =
  [ uninterrupted_dot_replies_keep_the_exchange_accessible ();
    hidden_dot_rows_stay_out_of_replies_and_read_targets ();
    opened_reply_stays_selected_after_scrolling_into_the_panel ();
    replies_composer_copies_a_dragged_selection_on_explicit_request ();
    editing_replies_in_a_short_terminal_hides_room_thumbnails ();
    sixel_geometry_changes_keep_dot_find_in_place_and_the_draft_intact ();
    replies_keep_quotes_to_earlier_replies_but_not_the_root ();
    consecutive_escape_returns_from_inline_replies_and_room_reader ();
    returning_from_replies_preserves_the_accepted_find_hit ();
    enter_on_the_original_in_replies_keeps_the_reader_and_hints ();
    ready_correction_waits_for_original_but_another_room_does_not ();
    has_blossom ();
    fresh_logo_returns_only_to_the_ordinary_composer ();
    non_startup_history_dismisses_logo_until_a_new_thread ();
    empty_state_animation_preserves_header_cursor_and_footer ();
    submitting_a_draft_dismisses_logo_even_after_clear ();
    empty_state_animation_survives_plain_transcript_clicks ();
    start_feature_server ();
    experimental_features_use_selected_server_profile_and_preserve_task_settings ();
    statusline_honors_server_requirements_over_conflicting_settings ();
    statusline_distinguishes_managed_config_from_an_identical_user_setting ();
    statusline_uses_the_startup_flag_until_restart ();
    split_turn_only_completes_on_the_page_with_its_last_item ();
    multiple_turns_keep_item_groups_and_completion_order ();
    itemless_interruptions_keep_their_position_on_the_owning_page ();
    overlapping_history_keeps_live_turn_state_and_newer_items ();
    owned_paged_yank_only_copies_for_the_focused_thread ();
    fork_lineage_stays_before_repeated_older_history_pages ();
    repeated_prompt_matching_removes_only_the_hidden_occurrence ();
    resume_places_interruption_before_searches_split_across_pages ();
    generated_image_from_an_older_page_follows_its_answer ();
    hidden_last_item_keeps_turn_groups_and_completion_boundaries ();
    browsing_waits_for_a_prompt_outside_the_initial_history_window ();
    desktop_thread_opened_history_snapshot ();
    desktop_thread_open_error_history_snapshot ();
    viewed_image_links_follow_workspace_locality ();
    owned_clear_resets_navigation_and_retains_one_fresh_header ();
    app_keymap_shortcuts_are_disabled_while_keymap_view_is_active ();
    selection_copy_cancels_a_pending_find_editor_chord ();
    keypress_inspector_distinguishes_ctrl_alt_c_from_ctrl_c ();
    test_thread ();
    thread_spawn_source () ]

(* ---- executable semantic pins ---- *)
let dots_reply_empty_history_input_pin =
  let module H = Codex_app_history_ui in
  H.desktop_thread_opened_message
  = "Opened this session in the Desktop app."
  && H.powershell_single_quoted_string "a'b" = "'a''b'"
  && H.desktop_thread_open_error_message "boom" <> ""
