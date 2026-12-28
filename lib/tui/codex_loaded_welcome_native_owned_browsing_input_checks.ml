(* codex loaded welcome native owned browsing input checks: body transcription.
   Upstream: loaded threads, model welcome, native history, owned-transcript browsing/follow/input tests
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

(* ---- src/app/loaded_threads.rs ---- *)

(* src/app/loaded_threads.rs:195 *)
let finds_loaded_subagent_tree_for_primary_thread () =
  scenario
    [ Setup "let root_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000001\").expect(\"valid \
      thread\");";
      Setup "let child_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000002\").expect(\"valid \
      thread\");";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000003\").expect(\"valid \
      thread\");";
      Act "child_thread_id," ]

(* ---- src/app/model_welcome_tests.rs ---- *)

(* src/app/model_welcome_tests.rs:21 *)
let blossom_dots_arrive_before_the_star_stops () =
  scenario
    [ Setup "let screen = Rect::from(Size::new(/*width*/ 84, /*height*/ 31));";
      Setup "let mut blossom = EmptyStateAnimation::default();";
      Act "blossom.start_fresh();";
      Act "blossom.render_first_screen(screen, free, &mut previous, \
      draft, motion);";
      Check "assert_eq!(origin.bottom(), free.bottom());";
      Act "(frame, delay)" ]

(* src/app/model_welcome_tests.rs:75 *)
let settled_welcome_keeps_a_few_lights_moving_even_with_a_draft () =
  scenario
    [ Setup "let tick = Some(Duration::from_millis(200));";
      Setup "let day = Duration::from_secs(86_400);";
      Act "star::render(area, &mut buffer, entrance, sky_time, \
      source, model)";
      Act "(buffer, delay)";
      Check "assert_eq!(entrance.1, Some(Duration::from_millis(50)));";
      Check "assert_eq!((delay, later), (tick, tick));" ]

(* src/app/model_welcome_tests.rs:117 *)
let intro_retires_on_a_successor_or_at_midnight_pacific () =
  scenario
    [ Setup "let (astra, old) = examples();";
      Setup "let mut catalog = [astra.clone(), astra];";
      Act "catalog[1].model = \"gpt-99-test\".into();";
      Check "assert!(target::announced_model(&catalog).is_none());";
      Act "catalog[1].model_specialty = Some(\"test\".into());";
      Check "assert!(target::announced_model(&catalog).is_some());" ]

(* src/app/model_welcome_tests.rs:137 *)
let offers_respect_version_family_and_supported_efforts () =
  scenario
    [ Setup "let (mut target, older) = examples();";
      Setup "let choose = |source: &str| target::trial_effort(source, \
      Some(ReasoningEffort::High), &target);";
      Check "assert_eq!(choose(older), Some(ReasoningEffort::High));";
      Check "assert_eq!(choose(\"gpt-6-sol\"), Some(ReasoningEffort::Low));";
      Check "assert_eq!(choose(\"gpt-99-sol\"), None);";
      Act "target.supported_reasoning_efforts.clear();" ]

(* src/app/model_welcome_tests.rs:162 *)
let fresh_and_resumed_trials_only_accept_a_visible_action () =
  scenario
    [ Setup "let (mut app, events, _ops) = \
      crate::app::tests::make_test_app_with_channels().await;";
      Act "app.model_offers.now = Some(target::END - 1);";
      Setup "let (source, width) = (\"gpt-6-sol\", 80);";
      Act "app.config.model = Some(source.into());";
      Act "app.bind_test_backend(server.backend_id());";
      Snapshot "insta::assert_snapshot!(\"welcome_while_drafting\", \
      draft_welcome);" ]

(* src/app/model_welcome_tests.rs:483 *)
let launch_models () =
  scenario
    [ Setup "let (target, old) = examples();";
      Setup "let previous = |id: &str| ModelPreset {";
      Act "id: id.into(),";
      Act "model: id.into(),";
      Act "availability_nux: None," ]

(* src/app/model_welcome_tests.rs:496 *)
let new_threads_follow_access_and_preserve_deliberate_choices () =
  scenario
    [ Setup "let (mut app, _events, _ops) = \
      crate::app::tests::make_test_app_with_channels().await;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "app.bind_test_backend(server.backend_id());";
      Act "set_chatgpt_auth(&mut app.chat_widget);";
      Act "models[0].availability_nux = None;";
      Check "assert_eq!(choices.model.as_deref(), Some(model));" ]

(* src/app/model_welcome_tests.rs:605 *)
let restored_threads_preserve_effort_and_require_enterprise_opt_in () =
  scenario
    [ Setup "let pro = check_restored_thread(PlanType::Pro).await?;";
      Check "assert_eq!(check_restored_thread(PlanType::Business).await?, \
      pro);";
      Snapshot "insta::assert_snapshot!(pro.0, @\"• Upgraded this thread \
      to GPT-6.3 Astra. Use /model to change it.\");" ]

(* src/app/model_welcome_tests.rs:613 *)
let check_restored_thread () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = \
      crate::app::tests::make_test_app_with_channels().await;";
      Setup "let old = \"gpt-6.2-astra\";";
      Act "std::fs::write(&config_path, original)?;";
      Act "app.config.model = Some(old.into());";
      Act "app.bind_test_backend(server.backend_id());";
      Check "assert_eq!(app.chat_widget.current_model(), old);" ]

(* ---- src/app/native_history_tests.rs ---- *)

(* src/app/native_history_tests.rs:9 *)
let quota_warnings_are_emitted_once_and_survive_native_replay () =
  scenario
    [ Setup "for initial_replay in [false, true] {";
      Setup "let (mut app, mut events, _ops) = \
      crate::app::tests::make_test_app_with_channels().await;";
      Act "if initial_replay {";
      Act "app.begin_initial_history_replay_buffer();";
      Act "app.insert_history_cell(";
      Snapshot "insta::allow_duplicates! {" ]

(* src/app/native_history_tests.rs:49 *)
let mcp_tool_call_progress_stays_visible_above_the_active_command () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let size = Size::new(/*width*/ 80, /*height*/ 24);";
      Check "assert!(!tui.is_owned_screen());";
      Act "app.chat_widget.local_settings.tui.animations = false;";
      Act "history_cell::new_active_mcp_tool_call(";
      Snapshot "insta::assert_snapshot!(frame.trim_start().lines().take(4).collect::<Vec<_>>().join(\"\\n\"), \
      @\"" ]

(* src/app/native_history_tests.rs:104 *)
let settled_tool_precedes_queued_output_and_is_not_emitted_twice () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "id: \"lookup\".into(),";
      Act "namespace: None,";
      Act "tool: \"lookup\".into(),";
      Snapshot "insta::assert_snapshot!(&text[text.find(\"later output \
      4096\").unwrap()..], @\"" ]

(* ---- src/app/owned_transcript.rs ---- *)

(* src/app/owned_transcript.rs:1952 *)
let follow_tests_decl =
  "mod follow_tests;"

(* ---- src/app/owned_transcript_browsing_tests.rs ---- *)

(* src/app/owned_transcript_browsing_tests.rs:11 *)
let provider_error_escape_opens_resume_picker () =
  scenario
    [ Setup "for (owned, draft) in [";
      Act "(true, \"\"),";
      Act "(true, \"unsent draft\"),";
      Act "(false, \"\"),";
      Setup "let (mut app, mut events, _operations) = \
      make_test_app_with_channels().await;";
      Check "assert!(app.begin_transcript_selection());" ]

(* src/app/owned_transcript_browsing_tests.rs:88 *)
let escape_restores_reading_origin_after_details_navigation_and_resize () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells = vec![";
      Act "user_cell(\"first prompt\"),";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Check "assert_eq!(" ]

(* src/app/owned_transcript_browsing_tests.rs:166 *)
let browsing_search_and_selection_consume_escape_before_mode_exit () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells = vec![user_cell(\"first prompt\"), \
      user_cell(\"second prompt\")];";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Check "assert_eq!(" ]

(* src/app/owned_transcript_browsing_tests.rs:221 *)
let browsing_footer_adapts_to_width () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells = vec![user_cell(\"first prompt\"), \
      user_cell(\"second prompt\")];";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Snapshot "insta::assert_snapshot!(\"browsing_footer\", \
      snapshots.join(\"\\n\\n\"));" ]

(* src/app/owned_transcript_browsing_tests.rs:284 *)
let inline_browsing_is_compact_and_escape_restores_the_existing_overlay () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells = vec![user_cell(\"first prompt\"), \
      user_cell(\"second prompt\")];";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "app.open_transcript_overlay(&mut tui);";
      Check "panic!(\"overlay must remain open\")" ]

(* src/app/owned_transcript_browsing_tests.rs:321 *)
let browsing_details_use_the_remapped_chord_without_cancelling_preview () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells = vec![";
      Act "user_cell(\"first prompt\"),";
      Setup "let config = toml::from_str(";
      Check "app.keymap = \
      RuntimeKeymap::from_config(&config).expect(\"valid \
      transcript chord\");" ]

(* src/app/owned_transcript_browsing_tests.rs:430 *)
let browsing_requires_fresh_escape_presses_and_ignores_confirmation_repeats () =
  scenario
    [ Setup "let (mut app, mut events, _operations) = \
      make_test_app_with_channels().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells = vec![user_cell(\"first prompt\"), \
      user_cell(\"second prompt\")];";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Check "assert!(!app.backtrack.overlay_preview_active);" ]

(* src/app/owned_transcript_browsing_tests.rs:553 *)
let browsing_arrows_and_vim_keys_navigate_without_editing_the_draft () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "attach_thread(&mut app, ThreadId::new());";
      Act "app.transcript_cells = vec![";
      Act "user_cell(\"first prompt\"),";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "assert!(app.handle_owned_backtrack_event(&mut tui, \
      &TuiEvent::Key(code.into()))?);" ]

(* ---- src/app/owned_transcript_follow_tests.rs ---- *)

(* src/app/owned_transcript_follow_tests.rs:11 *)
let follow_control_click_preserves_draft_caret_and_composer_geometry () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Act "app.local_settings.tui.animations = false;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.chat_widget";
      Snapshot "insta::assert_snapshot!(" ]

(* ---- src/app/owned_transcript_input_tests.rs ---- *)

(* src/app/owned_transcript_input_tests.rs:67 *)
let configured_ctrl_space_submit_wins_over_transcript_selection () =
  scenario
    [ Setup "for running in [false, true] {";
      Setup "let (mut app, mut events, mut operations) = \
      make_test_app_with_channels().await;";
      Act "attach_thread(&mut app, thread_id);";
      Act "if running {";
      Act "app.chat_widget.handle_server_notification(";
      Check "app.keymap = \
      RuntimeKeymap::from_config(&config).expect(\"valid \
      composer bindings\");" ]

(* src/app/owned_transcript_input_tests.rs:137 *)
let markdown_shortcut_respects_remapped_find_and_explicit_chords () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "tui.terminal.resize(size)?;";
      Act "serde_json::json!({\"pager\": {\"find\": \"m\"}}),";
      Check "app.keymap = \
      RuntimeKeymap::from_config(&config).expect(\"valid \
      Markdown shortcuts\");" ]

(* src/app/owned_transcript_input_tests.rs:199 *)
let default_page_up_still_scrolls_the_transcript () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.transcript_cells = vec![Arc::new(PlainHistoryCell::new(";
      Act "(0..30).map(|row| format!(\"row {row}\").into()).collect(),";
      Check "assert!(!app.transcript_view.is_following());" ]

(* src/app/owned_transcript_input_tests.rs:239 *)
let complete_plan_turn () =
  scenario
    [ Act "app.chat_widget";
      Setup "let mask = \
      crate::collaboration_modes::plan_mask(app.model_catalog.as_ref()).unwrap();";
      Act "app.chat_widget.set_collaboration_mask(mask);";
      Setup "let thread_id = ThreadId::new().to_string();";
      Act "id: \"plan-turn\".into(),";
      Check "assert!(app.chat_widget.has_active_modal());" ]

(* src/app/owned_transcript_input_tests.rs:288 *)
let pointer_event () =
  scenario
    [ Act "TuiEvent::Mouse(MouseEvent {";
      Act "kind,";
      Act "column," ]

(* src/app/owned_transcript_input_tests.rs:298 *)
let plan_menu_allows_transcript_wheel_scrolling_and_keeps_keyboard_ownership () =
  scenario
    [ Setup "for close in [KeyCode::Esc, KeyCode::Enter] {";
      Setup "let (mut app, mut events, _operations) = \
      make_test_app_with_channels().await;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "complete_plan_turn(&mut app);";
      Act "while let Ok(event) = events.try_recv() {";
      Snapshot "insta::assert_snapshot!(\"plan_prompt_scrolled\", scrolled);" ]

(* src/app/owned_transcript_input_tests.rs:397 *)
let plan_menu_allows_transcript_selection_and_copy_but_respects_popup_bounds () =
  scenario
    [ Setup "let (mut app, mut events, _operations) = \
      make_test_app_with_channels().await;";
      Act "app.local_settings.tui.copy_on_select = \
      codex_config::types::CopyOnSelect::Never;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "complete_plan_turn(&mut app);";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/owned_transcript_input_tests.rs:513 *)
let empty_enter_returns_to_latest_with_contextual_hints () =
  scenario
    [ Setup "let (mut app, mut events, mut operations) = \
      make_test_app_with_channels().await;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Check "app.keymap = \
      RuntimeKeymap::from_config(&config).expect(\"valid default \
      bindings\");";
      Act "app.local_settings.tui.keymap = config.clone();";
      Act "app.update_chat_keymap(config);" ]

(* src/app/owned_transcript_input_tests.rs:613 *)
let submitting_a_draft_from_history_queues_once_and_follows_immediately () =
  scenario
    [ Setup "let (mut app, mut events, _operations) = \
      make_test_app_with_channels().await;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.transcript_cells = vec![Arc::new(PlainHistoryCell::new(";
      Act "(0..30).map(|row| format!(\"row {row}\").into()).collect(),";
      Check "assert_eq!(follows, 1);" ]

(* src/app/owned_transcript_input_tests.rs:654 *)
let enter_preserves_search_backtrack_and_modal_ownership_while_scrolled () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.transcript_cells = vec![Arc::new(PlainHistoryCell::new(";
      Act "(0..30).map(|row| format!(\"row {row}\").into()).collect(),";
      Check "assert!(app.handle_owned_transcript_event(&mut tui, &mut \
      server, &enter)?);" ]

(* src/app/owned_transcript_input_tests.rs:746 *)
let escape_returns_to_latest_without_changing_the_composer_draft () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.chat_widget";
      Act "app.transcript_cells = vec![Arc::new(PlainHistoryCell::new(";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/owned_transcript_input_tests.rs:818 *)
let raw_multiline_paste_defers_rendering_and_submits_once () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.local_settings.tui.animations = false;";
      Act "app.transcript_cells = \
      vec![Arc::new(PlainHistoryCell::new(vec![\"Before \
      paste\".into()]))];";
      Snapshot "insta::assert_snapshot!(line, @\"› D\");" ]

(* src/app/owned_transcript_input_tests.rs:901 *)
let slash_popup_paints_pending_text_and_selection_together () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "tokio::time::pause();";
      Act "app.handle_tui_event(&mut tui, &mut server, \
      TuiEvent::Paste(\"/s\".into()))";
      Check "assert!(before.contains(\"› /skills \"), \"{before}\");" ]

(* src/app/owned_transcript_input_tests.rs:939 *)
let external_editor_waits_for_pending_character_before_handoff () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tokio::time::pause();";
      Act "app.handle_tui_event(";
      Act "&mut tui,";
      Check "assert_eq!(" ]

(* src/app/owned_transcript_input_tests.rs:971 *)
let accepted_find_defers_paste_rendering_but_keeps_enter () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.local_settings.tui.animations = false;";
      Act "app.transcript_cells = vec![Arc::new(PlainHistoryCell::new(vec![";
      Check "assert!(!app.transcript_view.is_search_editing());" ]

(* src/app/owned_transcript_input_tests.rs:1035 *)
let composer_paste_releases_selection_and_retains_normal_cursor_movement () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let mut app_server = \
      Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.chat_widget.apply_external_edit(\"draft \".to_string());";
      Act "select_transcript(&mut app, &mut tui, &mut app_server, \
      detailed).await?;";
      Check "assert_eq!(" ]

(* src/app/owned_transcript_input_tests.rs:1083 *)
let modified_arrows_and_editor_chords_resume_composer_movement () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let config = serde_json::from_value(serde_json::json!({";
      Act "\"editor\": {\"move_line_start\": [\"home\", \"ctrl-a\", \
      \"ctrl-shift-left\", \"ctrl-x h\"]}";
      Check "app.keymap = \
      RuntimeKeymap::from_config(&config).expect(\"valid editor \
      bindings\");";
      Act "app.update_chat_keymap(config);";
      Act "tui.set_owned_screen(/*owned*/ true)?;" ]

let all_scenarios =
  [ finds_loaded_subagent_tree_for_primary_thread ();
    blossom_dots_arrive_before_the_star_stops ();
    settled_welcome_keeps_a_few_lights_moving_even_with_a_draft ();
    intro_retires_on_a_successor_or_at_midnight_pacific ();
    offers_respect_version_family_and_supported_efforts ();
    fresh_and_resumed_trials_only_accept_a_visible_action ();
    launch_models ();
    new_threads_follow_access_and_preserve_deliberate_choices ();
    restored_threads_preserve_effort_and_require_enterprise_opt_in ();
    check_restored_thread ();
    quota_warnings_are_emitted_once_and_survive_native_replay ();
    mcp_tool_call_progress_stays_visible_above_the_active_command ();
    settled_tool_precedes_queued_output_and_is_not_emitted_twice ();
    provider_error_escape_opens_resume_picker ();
    escape_restores_reading_origin_after_details_navigation_and_resize ();
    browsing_search_and_selection_consume_escape_before_mode_exit ();
    browsing_footer_adapts_to_width ();
    inline_browsing_is_compact_and_escape_restores_the_existing_overlay ();
    browsing_details_use_the_remapped_chord_without_cancelling_preview ();
    browsing_requires_fresh_escape_presses_and_ignores_confirmation_repeats ();
    browsing_arrows_and_vim_keys_navigate_without_editing_the_draft ();
    follow_control_click_preserves_draft_caret_and_composer_geometry ();
    configured_ctrl_space_submit_wins_over_transcript_selection ();
    markdown_shortcut_respects_remapped_find_and_explicit_chords ();
    default_page_up_still_scrolls_the_transcript ();
    complete_plan_turn ();
    pointer_event ();
    plan_menu_allows_transcript_wheel_scrolling_and_keeps_keyboard_ownership ();
    plan_menu_allows_transcript_selection_and_copy_but_respects_popup_bounds ();
    empty_enter_returns_to_latest_with_contextual_hints ();
    submitting_a_draft_from_history_queues_once_and_follows_immediately ();
    enter_preserves_search_backtrack_and_modal_ownership_while_scrolled ();
    escape_returns_to_latest_without_changing_the_composer_draft ();
    raw_multiline_paste_defers_rendering_and_submits_once ();
    slash_popup_paints_pending_text_and_selection_together ();
    external_editor_waits_for_pending_character_before_handoff ();
    accepted_find_defers_paste_rendering_but_keeps_enter ();
    composer_paste_releases_selection_and_retains_normal_cursor_movement ();
    modified_arrows_and_editor_chords_resume_composer_movement () ]

(* ---- executable semantic pins ---- *)
let loaded_welcome_native_owned_browsing_input_pin =
  let module R =
    Codex_reactions_loaded_realtime_reconnect_safety_path_surface
  in
  R.find_loaded_subagent_threads ~root:"root"
    [ ("root", None); ("child", Some "root");
      ("grandchild", Some "child"); ("other", Some "elsewhere") ]
  = [ "child"; "grandchild" ]
  && Codex_analytics_agent_panels.sol_model = "gpt-6.2-sol"
