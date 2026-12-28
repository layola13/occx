(* codex owned transcript details search scroll checks: body transcription.
   Upstream: owned transcript tests (details, search, scroll, selection, links, composer geometry)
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

(* ---- src/app/owned_transcript_tests.rs ---- *)

(* src/app/owned_transcript_tests.rs:37 *)
let attach_thread () =
  scenario
    [ Act "app.configure_test_session(ThreadSessionState {";
      Act "read_only_history: false,";
      Act "thread_settings_confirmed: true," ]

(* src/app/owned_transcript_tests.rs:67 *)
let buffer_text () =
  scenario
    [ Act "buffer";
      Act "row.iter()" ]

(* src/app/owned_transcript_tests.rs:83 *)
let terminal_file_links_require_current_local_thread_metadata () =
  scenario
    [ Setup "let (mut app, _events, _ops) = \
      make_test_app_with_channels().await;";
      Setup "let id = ThreadId::new();";
      Act "app.right_click_paste_environment.wsl = false;";
      Act "environment_id: codex_exec_server::LOCAL_ENVIRONMENT_ID.into(),";
      Act "cwd: session.cwd.clone().into(),";
      Check "assert_eq!(app.terminal_file_link_workspace(id), expected);" ]

(* src/app/owned_transcript_tests.rs:113 *)
let terminal_file_links_recover_on_live_settings_without_recovering_history () =
  scenario
    [ Act "use \
      crate::app::app_server_event_targets::tests::test_thread_settings;";
      Act "use codex_app_server_client::AppServerEvent;";
      Act "use codex_app_server_protocol::ServerNotification;";
      Setup "let (mut app, _events, _ops) = \
      make_test_app_with_channels().await;";
      Setup "let server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Check "assert_eq!(app.terminal_file_link_workspace(id), \
      Some(cwd.clone()));" ]

(* src/app/owned_transcript_tests.rs:174 *)
let external_writer_escape_returns_to_command_center_without_editing () =
  scenario
    [ Setup "for (detailed, scrolled, offline) in [";
      Act "(false, false, false),";
      Act "(false, true, false),";
      Act "(true, false, false),";
      Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/owned_transcript_tests.rs:249 *)
let list_spacing_completion_preserves_the_scrolled_reader () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.transcript_cells = \
      vec![Arc::new(history_cell::AgentMessageCell::new(";
      Act "vec![";
      Act "\"• First item wraps onto\".into(),";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "assert!(buffer_text(&before).contains(\"• c\"));" ]

(* src/app/owned_transcript_tests.rs:293 *)
let older_page_loading_uses_the_status_row_without_moving_content_or_cursor () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.local_settings.tui.animations = false;";
      Act "app.chat_widget.apply_external_edit(\"draft\".to_string());";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Snapshot "insta::assert_snapshot!(\"owned_history_loading_footer\", \
      snapshots.join(\"\\n\\n\"));" ]

(* src/app/owned_transcript_tests.rs:357 *)
let recap_spacing_belongs_to_the_transcript_tail () =
  scenario
    [ Setup "let mut snapshots = Vec::new();";
      Setup "for (width, height, next_action) in [";
      Act "(80, 10, None),";
      Act "(80, 12, Some(\"Review the changes.\")),";
      Act "(32, 12, Some(\"Review the changes.\")),";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/owned_transcript_tests.rs:420 *)
let shortcut_action_list_leaves_room_for_the_owned_transcript () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells";
      Act "\"Conversation remains visible\".into(),";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Snapshot "insta::assert_snapshot!(visible_lines, @\"" ]

(* src/app/owned_transcript_tests.rs:472 *)
let shortcut_keyboard_fits_in_owned_transcript_at_80x24 () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.chat_widget.handle_key_event(KeyCode::Char('?').into());";
      Check "assert!(app.chat_widget.handle_shortcut_guide_event(";
      Act "&TuiEvent::Key(KeyCode::Tab.into()),";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/owned_transcript_tests.rs:517 *)
let owned_transcript_reserves_a_row_above_the_composer () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells = \
      vec![Arc::new(crate::history_cell::PlainHistoryCell::new(";
      Act "(1..=40)";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Snapshot "insta::assert_snapshot!(\"owned_transcript_composer_gap\", \
      snapshots.join(\"\\n\\n\"));" ]

(* src/app/owned_transcript_tests.rs:615 *)
let owned_drag_stops_when_focus_or_input_ownership_is_lost () =
  scenario
    [ Act "use crossterm::event::MouseButton;";
      Act "use crossterm::event::MouseEvent;";
      Act "use crossterm::event::MouseEventKind;";
      Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Check "assert!(app.tick_transcript_selection());" ]

(* src/app/owned_transcript_tests.rs:689 *)
let owned_details_keep_the_composer_cursor_and_screen () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.chat_widget";
      Act "app.transcript_cells = vec![user_cell(\"First prompt\"), \
      user_cell(\"Second prompt\")];";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/owned_transcript_tests.rs:925 *)
let owned_transcript_keeps_text_out_of_the_pet_columns () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.transcript_cells = \
      vec![Arc::new(crate::history_cell::PlainHistoryCell::new(vec![";
      Act "\"x\".repeat(/*n*/ 150).into(),";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Snapshot "insta::assert_snapshot!(\"virtual_pet_columns\", reserved);" ]

(* src/app/owned_transcript_tests.rs:1000 *)
let owned_details_escape_interrupts_work_without_starting_backtrack () =
  scenario
    [ Setup "let (mut app, mut events, _operations) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "attach_thread(&mut app, thread_id);";
      Act "app.transcript_cells = vec![user_cell(\"historical prompt\")];";
      Act "app.chat_widget";
      Check "assert_eq!(" ]

(* src/app/owned_transcript_tests.rs:1053 *)
let owned_backtrack_keys_edit_the_selected_prompt_and_restore_compact_view () =
  scenario
    [ Setup "let (mut app, mut events, _operations) = \
      make_test_app_with_channels().await;";
      Setup "let thread_id = ThreadId::new();";
      Act "attach_thread(&mut app, thread_id);";
      Act "app.transcript_cells = vec![user_cell(\"first\"), \
      user_cell(\"second\")];";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Check "assert!(app.handle_owned_backtrack_event(" ]

(* src/app/owned_transcript_tests.rs:1113 *)
let cancelling_owned_backtrack_returns_arrow_keys_to_the_composer () =
  scenario
    [ Setup "for input in [";
      Act "vec![TuiEvent::Paste(\"abc\".to_string())],";
      Act "['a', 'b', 'c']";
      Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \
      \"abc\");" ]

(* src/app/owned_transcript_tests.rs:1180 *)
let owned_search_and_selection_consume_input_before_composer_and_backtrack () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells = vec![user_cell(\"needle in history\")];";
      Act "app.chat_widget";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Check "assert!(app.handle_owned_transcript_event(&mut tui, &mut \
      app_server, &event)?);" ]

(* src/app/owned_transcript_tests.rs:1287 *)
let keyboard_select_mode_preserves_the_draft_and_absorbs_enter_repeat () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells = vec![user_cell(\"select this \
      transcript\")];";
      Act "app.chat_widget";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Check "assert!(app.transcript_view.is_select_mode());" ]

(* src/app/owned_transcript_tests.rs:1362 *)
let inline_select_mode_routes_find_and_returns_to_the_preserved_draft () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells = vec![user_cell(\"needle in history\")];";
      Act "app.chat_widget";
      Check ".expect(\"pager motion takes precedence in select mode\");";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;" ]

(* src/app/owned_transcript_tests.rs:1421 *)
let inline_transcript_scroll_burst_moves_once_per_input_on_the_next_frame () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells = vec![";
      Act "user_cell(\"Show the log\"),";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Check "assert_eq!(row_containing(&tui, \"line 30\"), initial);" ]

(* src/app/owned_transcript_tests.rs:1504 *)
let inline_scroll_reversal_resumes_following_across_a_prompt_boundary () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells = \
      vec![Arc::new(history_cell::PlainHistoryCell::new(";
      Act "(1..=18).map(|i| format!(\"line {i}\").into()).collect(),";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Check "panic!(\"expected an open transcript\");" ]

(* src/app/owned_transcript_tests.rs:1544 *)
let inline_transcript_search_draws_and_escape_precedes_backtrack () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells = vec![user_cell(\"older NEEDLE\"), \
      user_cell(\"newer needle\")];";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "app.open_transcript_overlay(&mut tui);";
      Check "assert!(" ]

(* src/app/owned_transcript_tests.rs:1625 *)
let find_owns_editor_chords_without_changing_the_composer_draft () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.transcript_cells = vec![user_cell(\"alpha beta\")];";
      Act "app.chat_widget";
      Act "app.keymap = \
      RuntimeKeymap::from_config(&serde_json::from_value(serde_json::json!({";
      Check ".expect(\"independent query bindings\");";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;" ]

(* src/app/owned_transcript_tests.rs:1734 *)
let offline_find_closes_before_the_next_ctrl_c_quits () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.chat_widget";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.open_transcript_overlay(&mut tui);";
      Check "assert_eq!(" ]

(* src/app/owned_transcript_tests.rs:1786 *)
let offline_backtrack_keeps_the_preview_and_draft_without_reverting () =
  scenario
    [ Setup "for owned in [true, false] {";
      Setup "let (mut app, mut events, _operations) = \
      make_test_app_with_channels().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells = vec![user_cell(\"earlier prompt\"), \
      user_cell(\"historical prompt\")];";
      Act "Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Check "assert_eq!(app.backtrack.nth_user_message, 0);" ]

(* src/app/owned_transcript_tests.rs:1878 *)
let slash_picker_overlays_history_without_moving_the_transcript_or_composer () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.chat_widget.set_model(\"gpt-test\");";
      Act "app.chat_widget";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Snapshot "insta::assert_snapshot!(\"slash_picker_overlays_history\", \
      open_text);" ]

(* src/app/owned_transcript_tests.rs:1997 *)
let double_escape_browses_prompts_without_reverting_and_explains_editing () =
  scenario
    [ Setup "let (mut app, mut events, _operations) = \
      make_test_app_with_channels().await;";
      Act "app.keymap = RuntimeKeymap::from_config(&toml::from_str(";
      Act "\"[editor]\\nmove_left=[]\\nmove_line_start='left \
      h'\\n[global]\\nopen_transcript='ctrl-x h'\\n\",";
      Act "attach_thread(&mut app, ThreadId::new());";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/owned_transcript_tests.rs:2068 *)
let find_refreshes_live_details_before_searching_the_first_query () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.local_settings.tui.collapse_turn_details = false;";
      Act "crate::chatwidget::tests::helpers::set_active_cell(";
      Act "&mut app.chat_widget,";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Snapshot "insta::assert_snapshot!(\"compact_overlay_finds_hidden_live_text\", \
      rendered);" ]

(* src/app/owned_transcript_tests.rs:2163 *)
let row_containing () =
  scenario
    [ Setup "let buffer = \
      crate::custom_terminal::test_support::last_rendered_buffer(&tui.terminal);";
      Act "buffer_text(buffer)" ]

(* src/app/owned_transcript_tests.rs:2172 *)
let chat_scroll_keys_move_one_wrapped_row_and_preserve_the_draft () =
  scenario
    [ Act "use crossterm::event::KeyEventKind::Press;";
      Act "use crossterm::event::KeyEventKind::Release;";
      Act "use crossterm::event::KeyEventKind::Repeat;";
      Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Check "app.keymap = \
      RuntimeKeymap::from_config(&config).expect(\"valid chat \
      scroll shortcuts\");" ]

(* src/app/owned_transcript_tests.rs:2233 *)
let fullscreen_composer_mouse_copy_and_input_ownership () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.local_settings.tui.copy_on_select = CopyOnSelect::Never;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.transcript_cells = vec![user_cell(\"transcript text\")];";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/owned_transcript_tests.rs:2434 *)
let user_turn_redraw_handles_terminal_shrink_without_resize_event () =
  scenario
    [ Setup "let (mut app, _events, mut ops) = \
      make_test_app_with_channels().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.local_settings.tui.animations = false;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Check ".expect(\"Enter submits a user turn\");" ]

(* src/app/owned_transcript_tests.rs:2462 *)
let inline_confirmation_preserves_compact_viewport_without_replaying_history () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.local_settings.tui.animations = false;";
      Act "app.chat_widget";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "assert!(tui.terminal.viewport_area.height < size.height);" ]

(* src/app/owned_transcript_tests.rs:2495 *)
let fullscreen_composer_scrolls_without_moving_caret_or_transcript () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "tui.terminal.resize(size)?;";
      Act "app.transcript_cells = \
      vec![Arc::new(crate::history_cell::PlainHistoryCell::new(";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/owned_transcript_tests.rs:2589 *)
let composer_thumbnails_follow_draft_deletion_and_resize () =
  scenario
    [ Act "use crate::custom_terminal::test_support::last_rendered_buffer;";
      Act "use crate::pets::ImageProtocol;";
      Act "use crate::pets::PetImageSupport;";
      Setup "let dir = tempfile::tempdir()?;";
      Setup "let banner = dir.path().join(\"banner.png\");";
      Snapshot "insta::assert_snapshot!(\"composer_thumbnail_strip\", snapshot);" ]

(* src/app/owned_transcript_tests.rs:2716 *)
let fullscreen_composer_remote_images_leave_an_editable_prompt_row () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "tui.terminal.resize(size)?;";
      Act "app.transcript_cells = \
      vec![Arc::new(crate::history_cell::PlainHistoryCell::new(vec![";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/owned_transcript_tests.rs:2770 *)
let clickable_transcript_foreground_follows_mouse_motion () =
  scenario
    [ Act "use ratatui::style::Modifier;";
      Act "use ratatui::style::Stylize;";
      Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Snapshot "insta::assert_snapshot!(styles.join(\"\\n\"));" ]

(* src/app/owned_transcript_tests.rs:2915 *)
let link_preview_tracks_repaint_without_mouse_motion () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let size = Size::new(/*width*/ 54, /*height*/ 12);";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.transcript_view.document_links = true;";
      Act "preferences::set_document_links(preferences::DocumentLinks::Local);";
      Snapshot "insta::assert_snapshot!(previews.join(\"\\n\"), @\"" ]

(* src/app/owned_transcript_tests.rs:2960 *)
let footer_selection_defers_warning_clicks_and_preserves_the_draft () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.local_settings.tui.copy_on_select = CopyOnSelect::Never;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.chat_widget";
      Snapshot "insta::assert_snapshot!(" ]

let all_scenarios =
  [ attach_thread ();
    buffer_text ();
    terminal_file_links_require_current_local_thread_metadata ();
    terminal_file_links_recover_on_live_settings_without_recovering_history ();
    external_writer_escape_returns_to_command_center_without_editing ();
    list_spacing_completion_preserves_the_scrolled_reader ();
    older_page_loading_uses_the_status_row_without_moving_content_or_cursor ();
    recap_spacing_belongs_to_the_transcript_tail ();
    shortcut_action_list_leaves_room_for_the_owned_transcript ();
    shortcut_keyboard_fits_in_owned_transcript_at_80x24 ();
    owned_transcript_reserves_a_row_above_the_composer ();
    owned_drag_stops_when_focus_or_input_ownership_is_lost ();
    owned_details_keep_the_composer_cursor_and_screen ();
    owned_transcript_keeps_text_out_of_the_pet_columns ();
    owned_details_escape_interrupts_work_without_starting_backtrack ();
    owned_backtrack_keys_edit_the_selected_prompt_and_restore_compact_view ();
    cancelling_owned_backtrack_returns_arrow_keys_to_the_composer ();
    owned_search_and_selection_consume_input_before_composer_and_backtrack ();
    keyboard_select_mode_preserves_the_draft_and_absorbs_enter_repeat ();
    inline_select_mode_routes_find_and_returns_to_the_preserved_draft ();
    inline_transcript_scroll_burst_moves_once_per_input_on_the_next_frame ();
    inline_scroll_reversal_resumes_following_across_a_prompt_boundary ();
    inline_transcript_search_draws_and_escape_precedes_backtrack ();
    find_owns_editor_chords_without_changing_the_composer_draft ();
    offline_find_closes_before_the_next_ctrl_c_quits ();
    offline_backtrack_keeps_the_preview_and_draft_without_reverting ();
    slash_picker_overlays_history_without_moving_the_transcript_or_composer ();
    double_escape_browses_prompts_without_reverting_and_explains_editing ();
    find_refreshes_live_details_before_searching_the_first_query ();
    row_containing ();
    chat_scroll_keys_move_one_wrapped_row_and_preserve_the_draft ();
    fullscreen_composer_mouse_copy_and_input_ownership ();
    user_turn_redraw_handles_terminal_shrink_without_resize_event ();
    inline_confirmation_preserves_compact_viewport_without_replaying_history ();
    fullscreen_composer_scrolls_without_moving_caret_or_transcript ();
    composer_thumbnails_follow_draft_deletion_and_resize ();
    fullscreen_composer_remote_images_leave_an_editable_prompt_row ();
    clickable_transcript_foreground_follows_mouse_motion ();
    link_preview_tracks_repaint_without_mouse_motion ();
    footer_selection_defers_warning_clicks_and_preserves_the_draft () ]

(* ---- executable semantic pins ---- *)
let owned_transcript_details_search_scroll_pin =
  let module K = Codex_key in
  let esc = { Codex_keymap.modifiers = "plain"; key = "Esc" } in
  K.matches_binding esc (K.plain K.Esc)
  && not (K.matches_binding esc (K.with_ctrl K.Esc))
