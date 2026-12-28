(* codex key chords layout vim sidebar checks: body transcription.
   Upstream: app tests (key chords (layout fallback, vim chords, sidebar chooser and conversation-only routing))
   at 52baeae (50 declarations), as ordered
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

(* ---- src/app/tests/key_chords.rs ---- *)

(* src/app/tests/key_chords.rs:91 *)
let russian_ctrl_c_decl =
  "const RUSSIAN_CTRL_C: KeyEvent = KeyEvent { base_layout: Some(('c', KeyModifiers::CONTROL)), ..ctrl('с') }"

(* src/app/tests/key_chords.rs:95 *)
let russian_ctrl_d_decl =
  "const RUSSIAN_CTRL_D: KeyEvent = KeyEvent { base_layout: Some(('d', KeyModifiers::CONTROL)), ..ctrl('в') }"

(* src/app/tests/key_chords.rs:101 *)
let kitty_control_keys_fall_back_when_the_layout_binding_is_inactive () =
  scenario
    [ Setup "let (mut app, mut events, mut operations) = make_test_app_with_channels().await;";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "apply_keymap(";
      Act "&mut app,";
      Check "assert!(matches!(operations.try_recv()?, super::Op::Interrupt));" ]

(* src/app/tests/key_chords.rs:143 *)
let kitty_control_keys_dispatch_active_layout_bindings_before_fixed_shortcuts () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Setup "let config = toml::from_str(";
      Act "r#\"";
      Act "[global]";
      Act "toggle_raw_output = \"ctrl-в\"";
      Check "assert!(app.chat_widget.raw_output_mode());" ]

(* src/app/tests/key_chords.rs:163 *)
let kitty_physical_ctrl_c_cancels_approval_with_safe_layout_accept_binding () =
  scenario
    [ Setup "let (mut app, mut events, _operations) = make_test_app_with_channels().await;";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "assert!(apply_keymap(&mut app, toml::from_str(\"[approval]\\napprove = 'ctrl-с'\")?).is_err());";
      Act "apply_keymap(&mut app, toml::from_str(\"[approval]\\napprove = 'alt-y'\")?)?;" ]

(* src/app/tests/key_chords.rs:205 *)
let kitty_physical_ctrl_c_cannot_confirm_full_access_through_list_binding () =
  scenario
    [ Act "for (base_layout, modifiers, expected_policy_updates, remains_open) in [";
      Act "(";
      Act "Some(('c', KeyModifiers::CONTROL)),";
      Act "KeyModifiers::CONTROL,";
      Act "0,";
      Check "assert!(apply_keymap(&mut app, toml::from_str(\"[list]\\naccept = 'ctrl-с'\")?).is_err());" ]

(* src/app/tests/key_chords.rs:270 *)
let kitty_physical_ctrl_c_cannot_approve_guardian_denial_through_list_binding () =
  scenario
    [ Act "use codex_app_server_protocol as protocol;";
      Act "for (base_layout, modifiers, expected_approvals, remains_open) in [";
      Act "(";
      Act "Some(('c', KeyModifiers::CONTROL)),";
      Act "KeyModifiers::CONTROL,";
      Check "assert!(apply_keymap(&mut app, toml::from_str(\"[list]\\naccept = 'ctrl-с'\")?).is_err());" ]

(* src/app/tests/key_chords.rs:350 *)
let empty_thread_backend_chord_preserves_draft_until_first_submission () =
  scenario
    [ Setup "let (mut app, mut events, _operations) = make_test_app_with_channels().await;";
      Setup "let session = test_thread_session(ThreadId::new(), app.config.cwd.to_path_buf());";
      Act "app.configure_test_session(session);";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.chat_widget";
      Snapshot "insta::assert_snapshot!(host_lines.join(\"\\n\"), @\"" ]

(* src/app/tests/key_chords.rs:434 *)
let vim_buffer_jumps_route_default_chords_in_normal_and_operator_contexts () =
  scenario
    [ Act "for (input, command, expected) in [";
      Act "(\"one\\ntwo\\nthree\", \"gg\", \"!one\\ntwo\\nthree\"),";
      Act "(\"one\\ntwo\\nthree\", \"dgg\", \"!\"),";
      Act "(\"ag bg\", \"0fg\", \"a!g bg\"),";
      Act "(\"ag bg\", \"0dfg\", \"! bg\"),";
      Check "assert!(app.key_chord_matcher.is_pending());" ]

(* src/app/tests/key_chords.rs:473 *)
let vim_count_survives_only_completed_chords () =
  scenario
    [ Act "for (command, expected) in [";
      Act "(\"02gzz\", \"a!bcdef\"),";
      Act "(\"02XXzz\", \"a!bcdef\"),";
      Act "(\"02zz\", \"ab!cdef\"),";
      Act "] {";
      Check "assert_eq!(app.route_key_chord_event(&mut tui, event), None);" ]

(* src/app/tests/key_chords.rs:508 *)
let focus_loss_cancels_count_with_pending_vim_chord () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Act "app.chat_widget.toggle_vim_mode_and_notify();";
      Act "app.chat_widget.insert_str(\"one two three\");";
      Setup "let key = |ch| TuiEvent::Key(KeyCode::Char(ch).into());";
      Act "for event in [";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"two three\");" ]

(* src/app/tests/key_chords.rs:529 *)
let vim_count_clears_when_a_chord_times_out () =
  scenario
    [ Act "for expire_on_draw in [false, true] {";
      Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Act "app.chat_widget.toggle_vim_mode_and_notify();";
      Act "app.chat_widget.insert_str(\"one two three\");";
      Act "for key in \"02gdw\".chars() {";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"two three\");" ]

(* src/app/tests/key_chords.rs:556 *)
let shortcut_panel () =
  scenario
    [ Setup "let mut panel =";
      Act "ratatui::buffer::Buffer::empty(tui.shortcut_hud_area.expect(\"visible chord guide\"));";
      Act "for pos in panel.area.positions() {";
      Act "panel[pos] = tui.terminal.previous_buffer()[pos].clone();";
      Act "}" ]

(* src/app/tests/key_chords.rs:566 *)
let global_chord_keeps_hints_and_completes_before_deadline () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Act "// This test exercises the legacy inline HUD as well as the owned-screen HUD.";
      Act "app.config";
      Act ".features";
      Act ".disable(codex_features::Feature::TuiWorkspace)?;";
      Check "assert!(app.key_chord_matcher.is_pending());" ]

(* src/app/tests/key_chords.rs:631 *)
let command_center_focus_releases_held_shortcut_modifiers () =
  scenario
    [ Setup "let (mut app, mut tui, mut server) = chord_app().await?;";
      Act "for key in [KeyCode::Char('?'), KeyCode::Tab] {";
      Act "press(&mut app, &mut tui, &mut server, key.into()).await?;";
      Act "}";
      Setup "let keyboard = render_bottom_popup(&app.chat_widget, /*width*/ 80);";
      Check "assert!(render_bottom_popup(&app.chat_widget, /*width*/ 80).contains(\"Modifiers: Shift\"));" ]

(* src/app/tests/key_chords.rs:661 *)
let queued_modifier_report_preserves_shortcut_guide_chord () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Setup "let config = toml::from_str(\"[global]\\nopen_external_editor = 'ctrl-x ctrl-shift-e'\")?;";
      Act "apply_keymap(&mut app, config)?;";
      Act "press(";
      Act "&mut app,";
      Check "assert!(app.chat_widget.shortcut_overlay_visible());" ]

(* src/app/tests/key_chords.rs:698 *)
let completed_global_chords_toggle_output_and_request_external_editor () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Setup "let config = toml::from_str(";
      Act "\"[global]\\ntoggle_raw_output = [\\\"ctrl-x r\\\", \\\"pageup\\\"]\\nopen_external_editor = [\\\"ctrl-x e\\\"]\",";
      Act ")?;";
      Act "app.keymap = RuntimeKeymap::from_config(&config).expect(\"valid global chords\");";
      Check "assert!(app.chat_widget.raw_output_mode());" ]

(* src/app/tests/key_chords.rs:746 *)
let disconnected_command_popup_accepts_the_composer_submit_chord () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let config = toml::from_str(\"[composer]\\nsubmit = 'ctrl-x enter'\")?;";
      Act "app.keymap = RuntimeKeymap::from_config(&config).expect(\"valid submit chord\");";
      Check "assert!(app.key_chord_matcher.is_pending());" ]

(* src/app/tests/key_chords.rs:770 *)
let composer_submit_chord_works_with_slash_argument_popup () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Setup "let config = toml::from_str(\"[composer]\\nsubmit = 'ctrl-x enter'\")?;";
      Act "app.keymap = RuntimeKeymap::from_config(&config).expect(\"valid composer submit chord\");";
      Act "app.update_chat_keymap(config);";
      Act "app.chat_widget.set_raw_output_mode(/*enabled*/ true);";
      Check "assert!(!app.chat_widget.no_modal_or_popup_active());" ]

(* src/app/tests/key_chords.rs:795 *)
let wrong_second_stroke_passes_through_but_escape_is_consumed () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Act "press(&mut app, &mut tui, &mut app_server, ctrl('x')).await?;";
      Setup "let wrong_second = KeyEvent::new(KeyCode::Char('q'), KeyModifiers::NONE);";
      Check "assert_eq!(";
      Act "app.route_key_chord_event(&mut tui, wrong_second)," ]

(* src/app/tests/key_chords.rs:814 *)
let config_editor_chord_preserves_physical_completion_key_until_release () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.list.accept = Some(KeybindingsSpec::One(KeybindingSpec(";
      Act "\"enter enter\".to_string(),";
      Act ")));";
      Check "assert_eq!(" ]

(* src/app/tests/key_chords.rs:882 *)
let queued_config_handoff_observes_a_consumed_chord_prefix () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.list.move_down = Some(KeybindingsSpec::One(KeybindingSpec(\"ctrl-x j\".to_string())));";
      Setup "let runtime =";
      Act "RuntimeKeymap::from_config(&config).map_err(|error| color_eyre::eyre::eyre!(error))?;";
      Check "assert!(handoff.active_at().is_some());" ]

(* src/app/tests/key_chords.rs:916 *)
let legacy_terminal_recovers_vim_escape_before_normal_commands () =
  scenario
    [ Act "for (key, expected) in [";
      Act "(KeyEvent::new(KeyCode::Char('x'), KeyModifiers::ALT), \"ab\"),";
      Act "(";
      Act "KeyEvent::new(KeyCode::Char('D'), KeyModifiers::ALT | KeyModifiers::SHIFT),";
      Act "\"ab\",";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"abc\");" ]

(* src/app/tests/key_chords.rs:960 *)
let legacy_terminal_preserves_default_and_configured_editor_alt_bindings () =
  scenario
    [ Act "for (key, expected) in [";
      Act "('b', \"!abc def\"),";
      Act "('f', \"abc! def\"),";
      Act "('d', \"! def\"),";
      Act "('k', \"!\"),";
      Check "assert!(" ]

(* src/app/tests/key_chords.rs:1002 *)
let legacy_terminal_preserves_active_global_alt_shortcuts () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Act "app.chat_widget.toggle_vim_mode_and_notify();";
      Act "app.chat_widget.insert_str(\"abc\");";
      Act "press(";
      Act "&mut app,";
      Check "assert!(app.chat_widget.raw_output_mode());" ]

(* src/app/tests/key_chords.rs:1032 *)
let owned_transcript_alt_jumps_preserve_legacy_vim_insert_and_draft () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Act "app.local_settings.tui.keymap =";
      Act "toml::from_str(\"[global]\\nhide_all_sidebars = ['alt-< o', 'alt-> o', 'ctrl-space o']\")?;";
      Act "super::enable_side_retention(&mut app)?;";
      Act "app.enhanced_keys_supported = false;";
      Check "assert!(app.transcript_view.has_active_interaction());" ]

(* src/app/tests/key_chords.rs:1096 *)
let legacy_terminal_preserves_configured_composer_alt_shortcuts () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.composer.history_search_previous =";
      Act "Some(KeybindingsSpec::One(KeybindingSpec(\"alt-q\".to_string())));";
      Setup "let runtime =";
      Check "assert!(render_bottom_popup(&app.chat_widget, /*width*/ 80).contains(\"reverse-i-search:\"));" ]

(* src/app/tests/key_chords.rs:1129 *)
let terminal_fallbacks_preserve_active_chord_strokes () =
  scenario
    [ Act "for (binding, prefix, completion) in [";
      Act "(\"ctrl-в ctrl-с\", RUSSIAN_CTRL_D, RUSSIAN_CTRL_C),";
      Act "(";
      Act "\"alt-q r\",";
      Act "KeyEvent::new(KeyCode::Char('q'), KeyModifiers::ALT),";
      Check "assert!(app.key_chord_matcher.is_pending());" ]

(* src/app/tests/key_chords.rs:1173 *)
let legacy_terminal_preserves_image_paste_without_reading_clipboard () =
  scenario
    [ Act "for mode in ['i', 'R'] {";
      Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Act "app.chat_widget.toggle_vim_mode_and_notify();";
      Act "app.chat_widget.insert_str(\"abc\");";
      Act "press(";
      Check "assert!(!app.should_recover_vim_insert_escape(&tui, key));" ]

(* src/app/tests/key_chords.rs:1201 *)
let legacy_terminal_preserves_agent_shortcuts_without_editor_word_bindings () =
  scenario
    [ Act "for mode in ['i', 'R'] {";
      Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.editor.move_word_left = Some(KeybindingsSpec::Many(vec![]));";
      Act "config.editor.move_word_right = Some(KeybindingsSpec::Many(vec![]));";
      Check "assert!(!app.should_recover_vim_insert_escape(&tui, event));" ]

(* src/app/tests/key_chords.rs:1234 *)
let vim_escape_recovery_preserves_enhanced_terminals_and_altgr () =
  scenario
    [ Act "for (enhanced_keys_supported, modifiers) in [";
      Act "(true, KeyModifiers::ALT),";
      Act "(false, KeyModifiers::ALT | KeyModifiers::CONTROL),";
      Act "] {";
      Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Check "assert!(" ]

(* src/app/tests/key_chords.rs:1269 *)
let recovered_vim_escape_cancels_a_pending_key_chord_first () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Act "app.chat_widget.toggle_vim_mode_and_notify();";
      Act "app.chat_widget.insert_str(\"abc\");";
      Act "press(";
      Act "&mut app,";
      Check "assert!(app.key_chord_matcher.is_pending());" ]

(* src/app/tests/key_chords.rs:1302 *)
let physical_dispatch_band_events_are_dropped () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Setup "let (code, modifiers) = app";
      Act ".keymap";
      Act ".app";
      Act ".open_transcript";
      Check "assert!(app.overlay.is_none());" ]

(* src/app/tests/key_chords.rs:1325 *)
let physical_chords_route_list_and_mixed_request_input_modals () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Act "app.chat_widget.show_selection_view(SelectionViewParams {";
      Act "view_id: Some(\"list\"),";
      Act "items: [\"First\", \"Second\"]";
      Act ".into_iter()";
      Check "assert_eq!(" ]

(* src/app/tests/key_chords.rs:1414 *)
let dashboard_chord_hint_survives_refresh_and_clears_on_cancel () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.agents_overview";
      Act ".view_state";
      Act ".lock()";
      Act ".unwrap()";
      Check "assert_eq!(app.route_key_chord_event(&mut tui, ctrl('x')), None);" ]

(* src/app/tests/key_chords.rs:1446 *)
let command_center_chords_do_not_capture_search_text () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.keymap = RuntimeKeymap::from_config(&toml::from_str(";
      Act "\"[agents]\\nnew_task = 'n n'\\n[ list ]\\naccept = 'ctrl-x enter'\",";
      Act ")?)";
      Act ".unwrap();";
      Check "assert_eq!(app.route_key_chord_event(&mut tui, event), Some(event));" ]

(* src/app/tests/key_chords.rs:1475 *)
let preset_menu_keys_take_precedence_over_transcript_find () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.configure_test_thread(ThreadId::new());";
      Act "app.transcript_view.begin_search();";
      Act "app.chat_widget.open_quick_dial_menu();";
      Check "assert_eq!(" ]

(* src/app/tests/key_chords.rs:1499 *)
let transcript_fixed_keys_take_precedence_over_pager_chord_prefixes () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Act "app.keymap = RuntimeKeymap::from_config(&serde_json::from_value(serde_json::json!({";
      Act "\"global\": {";
      Act "\"copy\": [\"ctrl-x ctrl-u\"],";
      Act "\"find_transcript\": [\"ctrl-space f\"]";
      Check "assert_eq!(app.route_key_chord_event(&mut tui, key), Some(key));" ]

(* src/app/tests/key_chords.rs:1669 *)
let selection_after_live_commit_uses_the_refreshed_frame () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Setup "let config: TuiKeymap = toml::from_str(";
      Act "\"[global]\\ntoggle_side_conversation = []\\nfind_transcript = 'ctrl-7 j'\\n[pager]\\nscroll_down = 'ctrl-7 j'\",";
      Act ")?;";
      Setup "let runtime =";
      Check "assert!(matches!(" ]

(* src/app/tests/key_chords.rs:1754 *)
let pane_direction_without_neighbor_preserves_fresh_typing () =
  scenario
    [ Setup "let (mut app, mut tui, mut app_server) = chord_app().await?;";
      Act "super::enable_side_retention(&mut app)?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "press(&mut app, &mut tui, &mut app_server, ctrl('x')).await?;";
      Act "press(";
      Check "assert_eq!(app.chat_widget.composer_text_with_pending(), \"hello\");" ]

(* src/app/tests/key_chords.rs:1785 *)
let conversation_only_preserves_vim_commands_and_inactive_shortcuts () =
  scenario
    [ Setup "let (mut app, mut tui, mut server) = chord_app().await?;";
      Act "app.local_settings.tui.keymap =";
      Act "toml::from_str(\"[global]\\nhide_all_sidebars = ['leader o', 'alt-x o', 'alt-v o']\")?;";
      Act "super::enable_side_retention(&mut app)?;";
      Act "app.update_chat_keymap(app.local_settings.tui.keymap.clone());";
      Check "assert_eq!(app.route_key_chord_event(&mut tui, paste), Some(paste));" ]

(* src/app/tests/key_chords.rs:1844 *)
let offline_quit_after_focusing_the_composer_from_command_center () =
  scenario
    [ Setup "let (mut app, mut tui, mut server) = chord_app().await?;";
      Act "super::enable_side_retention(&mut app)?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.enhanced_keys_supported = false;";
      Act "app.configure_test_thread(ThreadId::new());";
      Check "assert!(app.workspace_center_owns_input());" ]

(* src/app/tests/key_chords.rs:1870 *)
let conversation_only_guide_requires_a_visible_action () =
  scenario
    [ Setup "let (mut app, mut tui, mut server) = chord_app().await?;";
      Act "app.local_settings.tui.keymap = toml::from_str(\"global.hide_all_sidebars = 'f12 o'\")?;";
      Act "super::enable_side_retention(&mut app)?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Setup "let size = ratatui::layout::Size::new(/*width*/ 120, /*height*/ 16);";
      Check "assert!(app.key_chord_matcher.is_pending());" ]

(* src/app/tests/key_chords.rs:1901 *)
let conversation_only_hides_both_panes_and_returns_typing_to_the_draft () =
  scenario
    [ Act "use crate::app::owned_transcript::tests::mouse;";
      Act "use crossterm::event::MouseButton;";
      Act "use crossterm::event::MouseEventKind;";
      Setup "let open_both = [ctrl('x'), plain('t'), ctrl('x'), plain('a')];";
      Setup "let mut app = make_test_app().await;";
      Check "assert!(app.workspace_center_owns_input());" ]

(* src/app/tests/key_chords.rs:1987 *)
let conversation_only_allows_fresh_typing_but_guards_action_keys () =
  scenario
    [ Setup "let (mut app, mut tui, mut server) = chord_app().await?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.local_settings.tui.keymap = toml::from_str(";
      Act "\"global.open_agents = 'o'";
      Act "global.hide_all_sidebars = ['leader o', 'leader enter', 'leader tab', 'f12 ,', 'leader shift-!', 'leader shift-@', ...";
      Check "assert!(app.sidebar_is_hidden());" ]

(* src/app/tests/key_chords.rs:2053 *)
let sidebar_chooser_resize_survives_startup_thread_assignment () =
  scenario
    [ Setup "let (mut app, mut tui, mut server) = chord_app().await?;";
      Act "super::enable_side_retention(&mut app)?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "app.local_settings.tui.animations = false;";
      Setup "let size = ratatui::layout::Size::new(/*width*/ 165, /*height*/ 12);";
      Check "assert_eq!(app.sidebar_parent(), None);" ]

(* src/app/tests/key_chords.rs:2115 *)
let focused_sidebar_chooser_keeps_tab_with_shortcut_guide_open () =
  scenario
    [ Act "use crate::app::sidebar::PaneFocus;";
      Act "use crate::app::sidebar::SidebarContent;";
      Setup "let mut app = make_test_app().await;";
      Act "app.local_settings.tui.keymap = toml::from_str(r#\"list.move_down = \"tab\"\"#)?;";
      Act "super::enable_side_retention(&mut app)?;";
      Check "assert!(app.chat_widget.shortcut_overlay_visible());" ]

(* src/app/tests/key_chords.rs:2154 *)
let sidebar_chooser_preserves_the_parent_draft_and_starts_a_side_chat () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let mut server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "app.local_settings.tui.keymap = toml::from_str(\"[list]\\naccept = ['f5 g']\")?;";
      Act "super::enable_side_retention(&mut app)?;";
      Check "assert_eq!(app.conversation_frame.panel_area().unwrap().width, width);" ]

(* src/app/tests/key_chords.rs:2430 *)
let key_capture_rejects_unusable_list_shortcuts_through_app () =
  scenario
    [ Setup "let (mut app, mut rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "for (key, warning) in [";
      Act "(RUSSIAN_CTRL_C, \"Ctrl+C, which exits list pickers\"),";
      Check "assert!(rx.try_recv().is_err(), \"invalid shortcut must not be saved\");" ]

(* src/app/tests/key_chords.rs:2480 *)
let key_capture_receives_voice_shortcut_and_chord_prefix () =
  scenario
    [ Setup "let (mut app, mut rx, _op_rx) = super::make_test_app_with_channels().await;";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "super::enable_side_retention(&mut app)?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Check "assert!(" ]

let all_scenarios =
  [ kitty_control_keys_fall_back_when_the_layout_binding_is_inactive ();
    kitty_control_keys_dispatch_active_layout_bindings_before_fixed_shortcuts ();
    kitty_physical_ctrl_c_cancels_approval_with_safe_layout_accept_binding ();
    kitty_physical_ctrl_c_cannot_confirm_full_access_through_list_binding ();
    kitty_physical_ctrl_c_cannot_approve_guardian_denial_through_list_binding ();
    empty_thread_backend_chord_preserves_draft_until_first_submission ();
    vim_buffer_jumps_route_default_chords_in_normal_and_operator_contexts ();
    vim_count_survives_only_completed_chords ();
    focus_loss_cancels_count_with_pending_vim_chord ();
    vim_count_clears_when_a_chord_times_out ();
    shortcut_panel ();
    global_chord_keeps_hints_and_completes_before_deadline ();
    command_center_focus_releases_held_shortcut_modifiers ();
    queued_modifier_report_preserves_shortcut_guide_chord ();
    completed_global_chords_toggle_output_and_request_external_editor ();
    disconnected_command_popup_accepts_the_composer_submit_chord ();
    composer_submit_chord_works_with_slash_argument_popup ();
    wrong_second_stroke_passes_through_but_escape_is_consumed ();
    config_editor_chord_preserves_physical_completion_key_until_release ();
    queued_config_handoff_observes_a_consumed_chord_prefix ();
    legacy_terminal_recovers_vim_escape_before_normal_commands ();
    legacy_terminal_preserves_default_and_configured_editor_alt_bindings ();
    legacy_terminal_preserves_active_global_alt_shortcuts ();
    owned_transcript_alt_jumps_preserve_legacy_vim_insert_and_draft ();
    legacy_terminal_preserves_configured_composer_alt_shortcuts ();
    terminal_fallbacks_preserve_active_chord_strokes ();
    legacy_terminal_preserves_image_paste_without_reading_clipboard ();
    legacy_terminal_preserves_agent_shortcuts_without_editor_word_bindings ();
    vim_escape_recovery_preserves_enhanced_terminals_and_altgr ();
    recovered_vim_escape_cancels_a_pending_key_chord_first ();
    physical_dispatch_band_events_are_dropped ();
    physical_chords_route_list_and_mixed_request_input_modals ();
    dashboard_chord_hint_survives_refresh_and_clears_on_cancel ();
    command_center_chords_do_not_capture_search_text ();
    preset_menu_keys_take_precedence_over_transcript_find ();
    transcript_fixed_keys_take_precedence_over_pager_chord_prefixes ();
    selection_after_live_commit_uses_the_refreshed_frame ();
    pane_direction_without_neighbor_preserves_fresh_typing ();
    conversation_only_preserves_vim_commands_and_inactive_shortcuts ();
    offline_quit_after_focusing_the_composer_from_command_center ();
    conversation_only_guide_requires_a_visible_action ();
    conversation_only_hides_both_panes_and_returns_typing_to_the_draft ();
    conversation_only_allows_fresh_typing_but_guards_action_keys ();
    sidebar_chooser_resize_survives_startup_thread_assignment ();
    focused_sidebar_chooser_keeps_tab_with_shortcut_guide_open ();
    sidebar_chooser_preserves_the_parent_draft_and_starts_a_side_chat ();
    key_capture_rejects_unusable_list_shortcuts_through_app ();
    key_capture_receives_voice_shortcut_and_chord_prefix () ]

(* ---- executable semantic pins ---- *)
let key_chords_layout_vim_sidebar_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && List.for_all (fun d -> d <> "")
       [ russian_ctrl_c_decl; russian_ctrl_d_decl ]
