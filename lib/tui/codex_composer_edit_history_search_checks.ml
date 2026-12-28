(* Composer edit-history/history-search checks: body transcription.
   Upstream: chat_composer edit_history declarations 22-47, embedded_input 4, footer_state 3, history_search 20
   at 52baeae (53 declarations), as ordered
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

(* ---- src/bottom_pane/chat_composer/edit_history_tests.rs ---- *)

(* src/bottom_pane/chat_composer/edit_history_tests.rs:610 *)
let undo_and_redo_restore_deleted_image_attachment () =
  scenario
    [ Setup "let mut composer = vim_composer(\"alpha \");";
      Act "composer.draft.textarea.set_cursor(\"alpha \".len());";
      Act "composer.attach_image(PathBuf::from(\"example.png\"));";
      Act "composer.draft.textarea.set_cursor(\"alpha \".len());";
      Setup "let before = composer.draft_snapshot();";
      Act "keys(&mut composer, \"RX\");";
      Act "ctrl_r(&mut composer);";
      Act "escape(&mut composer);";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::from(KeyCode::Backspace));";
      Check "assert_eq!( composer.draft_snapshot(), ComposerDraftSnapshot { \
      vim_normal_mode: false, ..before.clone() } );";
      Act "escape(&mut composer);";
      Act "composer.draft.textarea.set_cursor(\"alpha \".len());";
      Act "keys(&mut composer, \"x\");";
      Check "assert_eq!(composer.current_text(), \"alpha \");";
      Check "assert!(composer.local_image_paths().is_empty());";
      Act "keys(&mut composer, \"u\");";
      Check "assert_eq!(composer.draft_snapshot(), before);";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.current_text(), \"alpha \");";
      Check "assert!(composer.local_image_paths().is_empty());" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:640 *)
let vim_replace_yank_preserves_existing_image_and_recovers_atomically () =
  scenario
    [ Setup "let mut composer = vim_composer(\"\");";
      Act "keys(&mut composer, \"i\");";
      Act "composer.attach_image(PathBuf::from(\"killed.png\"));";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Char('u'), \
      KeyModifiers::CONTROL));";
      Act "composer.attach_image(PathBuf::from(\"existing.png\"));";
      Act "keys(&mut composer, \"abcdefghij\");";
      Setup "let before = (composer.current_text(), \
      composer.local_image_paths());";
      Act "escape(&mut composer);";
      Act "keys(&mut composer, \"0R\");";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), \
      KeyModifiers::CONTROL));";
      Act "composer.handle_key_event(KeyEvent::from(KeyCode::Backspace));";
      Check "assert_eq!( (composer.current_text(), \
      composer.local_image_paths()), before );" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:659 *)
let find_jump_and_search_navigation_never_snapshot_the_draft () =
  scenario
    [ Setup "let mut composer = vim_composer(\"alpha beta\\nalpha gamma\");";
      Check "for key in ['f', 'F', 'G', '/', '?', 'n', 'N'] { \
      composer.begin_vim_edit(KeyEvent::new(KeyCode::Char(key), \
      KeyModifiers::NONE)); assert!( \
      composer.edit_history.pending.is_none(), \"navigation binding \
      {key:?} snapshotted the draft\" ); }";
      Setup "let (code, modifiers) = composer .keymap .vim_normal .jump_top \
      .first() .expect(\"native jump-top chord\") .parts();";
      Act "composer.begin_vim_edit(KeyEvent::new(code, modifiers));";
      Check "assert!(composer.edit_history.pending.is_none());";
      Check "for command in [\"llwbh0$\", \"fb\", \"Fa\", \"G\", \
      \"/beta\\nnN\", \"?alpha\\n\"] { let text = \"alpha \
      beta\\nalpha gamma\"; let mut composer = vim_composer(text); \
      for key in command.chars() { keys(&mut composer, \
      &key.to_string()); assert!( composer.edi ...";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal) .redo \
      .clear();";
      Act "composer.set_keymap_bindings(&keymap);";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"alpha \
      archived\".to_owned()));";
      Act "ctrl_r(&mut composer);";
      Act "keys(&mut composer, \"alpha\");";
      Check "assert_eq!(composer.current_text(), \"alpha archived\");";
      Check "assert!(composer.edit_history.pending.is_none());";
      Check "assert!(composer.edit_history.undo.is_empty());";
      Act "escape(&mut composer);";
      Check "assert_eq!(composer.current_text(), \"alpha beta\\nalpha \
      gamma\");" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:709 *)
let vim_replace_preserves_slash_completion_and_dispatch () =
  scenario
    [ Setup "let mut composer = vim_composer(\"\");";
      Act "keys(&mut composer, \"R/dif\");";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Check "assert_eq!(composer.current_text(), \"/diff \");";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_eq!(result, InputResult::Command(SlashCommand::Diff));" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:719 *)
let vim_replace_backspace_restores_characters_in_new_slash_element () =
  scenario
    [ Check "snapshot_composer_state_with_width( \
      \"vim_replace_slash_recovery\", 100, true, |composer| { \
      composer.set_disable_paste_burst( true); \
      composer.set_text_content(\"abcde tail\".into(), Vec::new(), \
      Vec::new()); composer.set_vim_enabled( true); c ..." ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:743 *)
let vim_replace_delete_backward_restores_characters_hidden_by_prompt_prefixes () =
  scenario
    [ Setup "let mut composer = vim_composer(\"ébc\");";
      Act "keys(&mut composer, \"R!\");";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('h'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!( (composer.current_text(), \
      composer.current_cursor()), (\"ébc\".to_owned(), 0) );" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:754 *)
let vim_editing_modes_use_the_same_large_and_image_paste_handling () =
  scenario
    [ Setup "let temporary = tempfile::tempdir().expect(\"create image \
      directory\");";
      Setup "let path = temporary.path().join(\"image.png\");";
      Act "image::RgbaImage::new( 1, 1) .save(&path) .expect(\"write \
      image\");";
      Check "for pasted in [ \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 1), \
      path.to_string_lossy().into_owned(), ] { let mut insert = \
      vim_composer(\"next\"); keys(&mut insert, \"i\"); \
      insert.handle_paste(pasted.clone()); let mut replace = \
      vim_composer(\"next ..." ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:786 *)
let vim_replace_paste_bursts_preserve_overwritten_text_and_repeat () =
  scenario
    [ Check "for pasted in [\"XYZ\", \"日\\u{3000}語\"] { let mut composer = \
      vim_composer(\"abcd\"); keys(&mut composer, \"R\"); \
      composer.set_disable_paste_burst( false); let now = \
      std::time::Instant::now(); for ch in pasted.chars() { let _ = \
      composer.handle_in ..." ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:805 *)
let vim_replace_completion_preserves_suffix () =
  scenario
    [ Check "snapshot_composer_state_with_width( \
      \"vim_replace_completion_suffix\", 100, true, |composer| { \
      composer.set_disable_paste_burst( true); for (text, cursor, \
      command, path) in [ (\"@ma next\", 3, \"R\", \"src/main.rs\"), \
      (\"abc next\", 0, \"R@ma\", \"ma ..." ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:837 *)
let external_editor_import_preserves_replace_backspace_recovery () =
  scenario
    [ Setup "let mut composer = vim_composer(\"old\");";
      Act "keys(&mut composer, \"RX\");";
      Act "composer.apply_external_edit(\"abc\".into());";
      Act "composer.draft.textarea.set_cursor( 1);";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::from(KeyCode::Backspace));";
      Check "assert_eq!(composer.current_text(), \"bc\");";
      Act "for code in [KeyCode::Char('X'), KeyCode::Backspace] { let _ = \
      composer.handle_key_event(KeyEvent::from(code)); }";
      Setup "let textarea = &composer.draft.textarea;";
      Check "assert_eq!( (textarea.text(), textarea.vim_mode_label()), \
      (\"bc\", Some(\"Replace\")) );" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:855 *)
let repeated_deletion_leaves_exposed_bang_literal () =
  scenario
    [ Setup "let mut composer = vim_composer(\"Yes! I agree.\");";
      Act "keys(&mut composer, \"x..\");";
      Setup "let literal = composer.snapshot_draft();";
      Act "keys(&mut composer, \"u\");";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.snapshot_draft(), literal);";
      Check "assert_eq!(composer.current_text(), \"! I agree.\");";
      Check "assert!(!composer.draft.is_bash_mode);";
      Act "keys(&mut composer, \"x\");";
      Check "assert_eq!(composer.current_text(), \" I agree.\");" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:869 *)
let cancelled_history_search_preserves_literal_bang_draft () =
  scenario
    [ Setup "let mut composer = vim_composer(\"x!echo hello\");";
      Act "composer.set_vim_enabled( false);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Delete, \
      KeyModifiers::NONE));";
      Setup "let literal = composer.snapshot_draft();";
      Act "ctrl_r(&mut composer);";
      Act "escape(&mut composer);";
      Check "assert_eq!(composer.snapshot_draft(), literal);";
      Check "assert_eq!( composer \
      .handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE)) .0, InputResult::Queued { text: \"!echo \
      hello\".to_owned(), text_elements: Vec::new(), action: \
      super::super::QueuedInputAction::Literal, pending_past ..." ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:891 *)
let editor_actions_insert_shell_prefixes () =
  scenario
    [ Setup "let mut composer = vim_composer(\"x!echo hi\");";
      Act "composer.set_vim_enabled( false);";
      Act "for (code, modifiers) in [ (KeyCode::Right, \
      KeyModifiers::NONE), (KeyCode::Char('k'), \
      KeyModifiers::CONTROL), (KeyCode::Backspace, \
      KeyModifiers::NONE), (KeyCode::Char('y'), \
      KeyModifiers::CONTROL), ] { \
      composer.handle_key_event(KeyEvent:: ...";
      Check "assert_eq!( (composer.current_text(), \
      composer.draft.is_bash_mode), (\"!echo hi\".to_owned(), true) \
      );";
      Check "for (commands, expected) in [(\"r!\", \"!xecho hi\"), \
      (\"lr!0.\", \"!!echo hi\")] { let mut composer = \
      vim_composer(\"xxecho hi\"); keys(&mut composer, commands); \
      assert_eq!( (composer.current_text(), \
      composer.draft.is_bash_mode), (expected.to_own ..." ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:918 *)
let ordinary_composer_undo_redo_restores_grouped_typing_and_paste () =
  scenario
    [ Check "snapshot_composer_state_with_width( \
      \"ordinary_composer_undo\", 60, true, |composer| { let undo = \
      KeyEvent::new(KeyCode::F(7), KeyModifiers::NONE); let redo = \
      KeyEvent::new(KeyCode::F(7), KeyModifiers::SHIFT); for ch in \
      ['d', 'r'] { compos ...";
      Setup "let (mut composer, _) = new_test_composer();";
      Act "composer.set_disable_paste_burst( true);";
      Setup "let original = \"a\".repeat(70);";
      Act "composer.set_text_content(original.clone(), Vec::new(), \
      Vec::new());";
      Act "composer.set_current_cursor(original.len());";
      Act "for _ in 0..65 { \
      composer.handle_key_event(KeyCode::Backspace.into()); }";
      Act "keys(&mut composer, \"x\");";
      Setup "let undo = KeyEvent::from(KeyCode::F(7));";
      Setup "let redo = KeyEvent::new(KeyCode::F(7), KeyModifiers::SHIFT);";
      Act "composer.handle_key_event(undo);";
      Check "assert_eq!(composer.current_text(), \"aaaaa\");";
      Act "composer.handle_key_event(undo);";
      Check "assert_eq!(composer.current_text(), original);";
      Act "composer.handle_key_event(redo);";
      Check "assert_eq!(composer.current_text(), \"aaaaa\");" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:973 *)
let detected_paste_is_separate_from_preceding_typing () =
  scenario
    [ Check "for (input, pasted) in [ (vec![KeyCode::Char('X'), \
      KeyCode::Char('Y')], \"XY\"), ( vec![KeyCode::Char('X'), \
      KeyCode::Enter, KeyCode::Char('Y')], \"X\\nY\", ), ( \
      vec![KeyCode::Char('X'), KeyCode::Tab, KeyCode::Char('Y')], \
      \"X\\tY\", ), ] { let (m ...";
      Act "use crossterm::event::MouseButton;";
      Act "use crossterm::event::MouseEvent;";
      Act "use crossterm::event::MouseEventKind;";
      Act "use ratatui::widgets::StatefulWidgetRef;";
      Setup "let (mut composer, _) = new_test_composer();";
      Act "composer.set_text_content(\"abcdef\".into(), Vec::new(), \
      Vec::new());";
      Setup "let area = ratatui::layout::Rect::new(0, 0, 40, 4);";
      Setup "let mut state = \
      super::super::super::textarea::TextAreaState::default();";
      Setup "let mut buffer = ratatui::buffer::Buffer::empty(area);";
      Act "(&composer.draft.textarea).render_ref(area, &mut buffer, &mut \
      state);";
      Act "for (kind, column) in [ \
      (MouseEventKind::Down(MouseButton::Left), 1), \
      (MouseEventKind::Drag(MouseButton::Left), 3), ] { \
      composer.draft.textarea.handle_mouse( MouseEvent { kind, \
      column, row: 0, modifiers: KeyModifiers::NONE, }, state, ); }";
      Setup "let before = composer.snapshot_draft();";
      Act "keys(&mut composer, \"日\\u{3000}語\");";
      Act "composer.handle_key_event(KeyCode::F(7).into());";
      Check "assert_eq!(composer.snapshot_draft(), before);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::F(7), \
      KeyModifiers::SHIFT));";
      Check "assert_eq!(composer.current_text(), \"a日\\u{3000}語def\");" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:1033 *)
let deferred_command_preserves_undo_until_consumed () =
  scenario
    [ Check "for command in [\"/review\", \"/fork\"] { let (mut composer, \
      _) = new_test_composer(); \
      composer.handle_paste(command.to_owned()); assert!(matches!( \
      composer.handle_key_event(KeyCode::Enter.into()).0, \
      InputResult::Command(_) )); composer.hand ..." ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:1047 *)
let disabling_ordinary_undo_discards_vim_redo_on_mode_change () =
  scenario
    [ Setup "let mut composer = vim_composer(\"abc\");";
      Act "composer.config.undo_enabled = false;";
      Act "keys(&mut composer, \"x\");";
      Act "keys(&mut composer, \"u\");";
      Act "composer.set_vim_enabled( false);";
      Act "keys(&mut composer, \"z\");";
      Setup "let answer = composer.current_text();";
      Act "composer.set_vim_enabled( true);";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.current_text(), answer);" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:1062 *)
let altgr_delete_word_is_an_undoable_deletion () =
  scenario
    [ Setup "let (mut composer, _) = new_test_composer();";
      Act "composer.set_disable_paste_burst( true);";
      Act "keys(&mut composer, \"hello world\");";
      Act "composer.handle_key_event(KeyEvent::new( KeyCode::Char('h'), \
      KeyModifiers::CONTROL | KeyModifiers::ALT, ));";
      Check "assert_eq!(composer.current_text(), \"hello \");";
      Act "composer.handle_key_event(KeyCode::F(7).into());";
      Check "assert_eq!(composer.current_text(), \"hello world\");" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:1076 *)
let vim_put_keeps_an_exposed_bang_literal_on_submission () =
  scenario
    [ Check "for commands in [\"xddp\", \"xddpu.\", \"xddP\", \"xddPu.\", \
      \"xDP\", \"xDPu.\"] { let mut composer = vim_composer(\"x!echo \
      hello\"); keys(&mut composer, commands); let (result, _) = \
      composer.handle_key_event(KeyCode::Enter.into()); assert_eq!( \
      result ..." ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:1095 *)
let linewise_put_fills_empty_composer_and_supports_undo_repeat () =
  scenario
    [ Setup "let mut composer = vim_composer(\"testing\");";
      Act "keys(&mut composer, \"ddp\");";
      Check "assert_eq!( (composer.current_text(), composer.cursor()), \
      (\"testing\".to_owned(), 0) );";
      Act "keys(&mut composer, \"u\");";
      Check "assert_eq!(composer.current_text(), \"\");";
      Act "keys(&mut composer, \".\");";
      Check "assert_eq!( (composer.current_text(), composer.cursor()), \
      (\"testing\".to_owned(), 0) );";
      Act "snapshot_composer_state_with_width( \
      \"vim_linewise_put_into_empty_composer\", 80, false, |target| \
      *target = composer, );" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:1118 *)
let vim_put_preserves_recalled_literal_slash () =
  scenario
    [ Check "for (text, command, literal) in [ (\"/quit\", \"ddp\", true), \
      (\"/quit\", \"ddp\", false), (\"/quit\", \"ddP\", true), \
      (\"/quit\", \"ddP\", false), (\"/quit\", \"0DP\", true), \
      (\"/quit\\nother\", \"ggddP\", true), ] { let mut composer = \
      vim_composer(\"\"); compose ..." ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:1143 *)
let paste_before_keeps_a_literal_slash_when_later_exposed () =
  scenario
    [ Setup "let mut composer = vim_composer(\"/quit\\nalpha\\nbeta\");";
      Act "composer.draft.textarea.literal_slash = Some(0);";
      Act "keys(&mut composer, \"dd\");";
      Act "composer.draft.textarea.set_cursor(\"alpha\\n\".len());";
      Act "keys(&mut composer, \"P\");";
      Check "assert_eq!(composer.current_text(), \"alpha\\n/quit\\nbeta\");";
      Act "composer.draft.textarea.set_cursor( 0);";
      Act "keys(&mut composer, \"dd\");";
      Check "assert_eq!(composer.current_text(), \"/quit\\nbeta\");";
      Check "assert!(!composer.slash_commands_enabled());" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:1157 *)
let expired_count_before_undo_preserves_redo_after_movement () =
  scenario
    [ Setup "let mut composer = vim_composer(\"abc\");";
      Act "keys(&mut composer, \"x2\");";
      Act "tokio::time::advance(std::time::Duration::from_secs(10)).await;";
      Act "keys(&mut composer, \"ul\");";
      Check "assert_eq!(composer.current_text(), \"abc\");";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.current_text(), \"bc\");" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:1168 *)
let shell_prefix_backspace_cancels_bare_count () =
  scenario
    [ Setup "let mut composer = vim_composer(\"echo hello world\");";
      Act "composer.draft.is_bash_mode = true;";
      Act "keys(&mut composer, \"2\");";
      Setup "let _ = composer.handle_key_event(KeyCode::Backspace.into());";
      Act "keys(&mut composer, \"dw\");";
      Check "assert_eq!(composer.current_text(), \"hello world\");" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:1178 *)
let explicit_paste_cancels_bare_count_and_keeps_undo_separate () =
  scenario
    [ Setup "let mut composer = vim_composer(\"abc\");";
      Act "keys(&mut composer, \"2\");";
      Act "composer.handle_paste(\"X\".into());";
      Act "keys(&mut composer, \"x\");";
      Check "assert_eq!(composer.current_text(), \"Xbc\");";
      Act "keys(&mut composer, \"u\");";
      Check "assert_eq!(composer.current_text(), \"Xabc\");";
      Act "keys(&mut composer, \"u\");";
      Check "assert_eq!(composer.current_text(), \"abc\");" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:1191 *)
let zero_bound_to_repeat_still_extends_decimal_counts () =
  scenario
    [ Setup "let mut composer = vim_composer(\"abcdefghijkl\");";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Setup "let normal = std::sync::Arc::make_mut(&mut keymap.vim_normal);";
      Act "normal.move_line_start = \
      vec![crate::key_hint::plain(KeyCode::Char('z'))];";
      Act "normal.repeat_last_change = \
      vec![crate::key_hint::plain(KeyCode::Char('0'))];";
      Act "composer.set_keymap_bindings(&keymap);";
      Act "keys(&mut composer, \"10x\");";
      Check "assert_eq!(composer.current_text(), \"kl\");";
      Act "keys(&mut composer, \"0\");";
      Check "assert_eq!(composer.current_text(), \"\");" ]

(* ---- src/bottom_pane/chat_composer/embedded_input_tests.rs ---- *)

(* src/bottom_pane/chat_composer/embedded_input_tests.rs:8 *)
let plain_text_composer_keeps_command_prefixes_literal () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.config = ChatComposerConfig::plain_text();";
      Act "composer.set_disable_paste_burst( true);";
      Act "composer.set_footer_hint_override(Some(Vec::new()));";
      Check "for (prefix, modifiers) in [ ('!', KeyModifiers::NONE), ('/', \
      KeyModifiers::NONE), ('?', KeyModifiers::NONE), ('?', \
      KeyModifiers::SHIFT), ] { \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char(prefix), \
      modifiers)); composer.handle_pas ..." ]

(* src/bottom_pane/chat_composer/embedded_input_tests.rs:32 *)
let buffered_typing_survives_vim_changes_and_cancellation () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.handle_key_event(KeyCode::Char('x').into());";
      Act "composer.set_vim_enabled( true);";
      Check "assert_eq!(composer.current_text(), \"x\");";
      Act "composer.set_vim_enabled( false);";
      Act "composer.handle_key_event(KeyCode::Char('y').into());";
      Check "assert_eq!(composer.clear_for_ctrl_c(), Some(\"xy\".into()));";
      Check "assert!(!composer.is_in_paste_burst());";
      Act "composer.handle_key_event(KeyCode::Up.into());";
      Check "assert_eq!(composer.current_text(), \"xy\");" ]

(* src/bottom_pane/chat_composer/embedded_input_tests.rs:46 *)
let paste_enter_retains_a_one_character_first_line () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.handle_key_event(KeyCode::Char('x').into());";
      Check "assert!(composer.handle_paste_enter(Instant::now()));";
      Check "assert_eq!(composer.clear_for_ctrl_c(), \
      Some(\"x\\n\".into()));" ]

(* src/bottom_pane/chat_composer/embedded_input_tests.rs:54 *)
let embedded_composer_shows_validation_error_without_losing_draft () =
  scenario
    [ Setup "let (mut composer, mut rx) = new_test_composer();";
      Act "composer.config = ChatComposerConfig::plain_text();";
      Act "composer.set_footer_hint_override(Some(vec![(\"enter\".into(), \
      \"submit\".into())]));";
      Act "composer.set_context_window_hidden( true);";
      Setup "let text = \"x\".repeat(MAX_USER_INPUT_TEXT_CHARS + 1);";
      Act "composer.handle_paste(text.clone());";
      Check "assert_eq!( \
      composer.handle_key_event(KeyCode::Enter.into()).0, \
      InputResult::None );";
      Check "assert_eq!(composer.current_text_with_pending(), text);";
      Check "assert!(matches!(rx.try_recv(), \
      Ok(AppEvent::InsertHistoryCell(_))));";
      Setup "let area = Rect::new( 0, 0, 80, 5, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "composer.render(area, &mut buffer);";
      Setup "let footer = (0..area.width) .map(|x| buffer[(x, area.bottom() \
      - 1)].symbol()) .collect::<String>();";
      Snapshot "insta::assert_snapshot!(footer.trim_end(), @\" Message too \
      long; limit 1048576 characters\");";
      Check "assert!(composer.footer_flash_delay().is_some());";
      Act "composer.footer.flash.as_mut().unwrap().expires_at = \
      Instant::now() - Duration::from_secs(1);";
      Check "assert_eq!(composer.footer_flash_delay(), None);" ]

(* ---- src/bottom_pane/chat_composer/footer_state_tests.rs ---- *)

(* src/bottom_pane/chat_composer/footer_state_tests.rs:62 *)
let retained_command_suggestions_yield_paint_and_cursor_to_find () =
  scenario
    [ Setup "let mut composer = composer();";
      Act "composer.draft.textarea.insert_str(\"/\");";
      Act "composer.sync_popups();";
      Setup "let original = render(&composer, None);";
      Setup "let footer = TranscriptFooter { text: vec![ Line::from(\"Find: \
      needle\"), Line::from(\"Enter next · Esc close\"), ] .into(), \
      cursor_column: Some(8), focus: TranscriptFocus::Keyboard, };";
      Setup "let options = \
      composer.resolve_render_options(ComposerRenderOptions { \
      footer: Some(&footer), command_popup_placement: \
      CommandPopupPlacement::Hidden, separate_status_line: true, \
      ..ComposerRenderOptions::default() });";
      Setup "let mut frames = Vec::new();";
      Check "for (width, height) in [(60, 8), (24, 8), (12, 3)] { let area \
      = Rect::new( 0, 0, width, height); let mut buffer = \
      Buffer::empty(area); composer.render_with_options(area, &mut \
      buffer, None, options); let cursor = composer.cursor_pos_with_ \
      ...";
      Snapshot "insta::assert_snapshot!( \
      \"find_hides_retained_command_suggestions\", \
      frames.join(\"\\n\\n\") );";
      Check "assert_eq!(render(&composer, None), original);" ]

(* src/bottom_pane/chat_composer/footer_state_tests.rs:110 *)
let copying_from_find_preserves_the_query_above_selection_feedback () =
  scenario
    [ Setup "let mut composer = composer();";
      Setup "let footer = TranscriptFooter { text: vec![ Line::from(\"Find: \
      needle\"), Line::from(\"Ctrl+C copy · Esc clear selection\"), \
      ] .into(), cursor_column: None, focus: \
      TranscriptFocus::Keyboard, };";
      Act "composer.show_footer_flash( \"Copied selection to \
      clipboard\".into(), Duration::from_secs( 3), );";
      Setup "let (buffer, cursor) = render(&composer, Some(&footer));";
      Check "assert_eq!(cursor, None);";
      Setup "let output = text(&buffer);";
      Check "assert!(output.contains(\"Find: needle\"));";
      Check "assert!(output.contains(\"Copied selection to clipboard\"));";
      Snapshot "insta::assert_snapshot!(\"transcript_find_copy_footer\", \
      output);" ]

(* src/bottom_pane/chat_composer/footer_state_tests.rs:134 *)
let interactive_query_keeps_focus_over_underlying_hints_but_empty_override_wins () =
  scenario
    [ Setup "let mut composer = composer();";
      Setup "let footer = TranscriptFooter { text: vec![ Line::from(\"Find: \
      needle\"), Line::from(\"Enter next · Esc close\"), ] .into(), \
      cursor_column: Some(12), focus: TranscriptFocus::Keyboard, };";
      Setup "let expected = render(&composer, Some(&footer));";
      Act "composer.set_footer_hint_override(Some(vec![(\"ctrl+c\".to_string(), \"quit\".to_string())]));";
      Check "assert_eq!(render(&composer, Some(&footer)), expected);";
      Act "composer.set_footer_hint_override(Some(Vec::new()));";
      Check "assert_eq!( render(&composer, Some(&footer)), \
      render(&composer, None) );" ]

(* ---- src/bottom_pane/chat_composer/history_search.rs ---- *)

(* src/bottom_pane/chat_composer/history_search.rs:571 *)
let vim_normal_j_k_navigate_history_at_history_boundaries () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "type_chars_humanlike(&mut composer, &['f', 'i', 'r', 's', \
      't']);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::Submitted { .. }));";
      Setup "type_chars_humanlike(&mut composer, &['s', 'e', 'c', 'o', 'n', \
      'd']);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::Submitted { .. }));";
      Act "composer.set_vim_enabled( true);";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"second\");";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"second\".len() \
      - 1);";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"first\");";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"first\".len() - \
      1);";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('j'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"second\");";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"second\".len() \
      - 1);";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('j'), \
      KeyModifiers::NONE));";
      Check "assert!(composer.draft.textarea.is_empty());";
      Check "assert_eq!( composer.draft.textarea.cursor(), \
      composer.draft.textarea.text().len() );" ]

(* src/bottom_pane/chat_composer/history_search.rs:619 *)
let remapped_vim_normal_history_navigation_does_not_fall_back_to_j_k () =
  scenario
    [ Act "use crate::key_hint;";
      Act "use crate::keymap::RuntimeKeymap;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "type_chars_humanlike(&mut composer, &['f', 'i', 'r', 's', \
      't']);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::Submitted { .. }));";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal).move_up = \
      vec![key_hint::plain(KeyCode::F(2))];";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal).move_down = \
      vec![key_hint::plain(KeyCode::F(3))];";
      Act "composer.set_keymap_bindings(&keymap);";
      Act "composer.set_vim_enabled( true);";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), \
      KeyModifiers::NONE));";
      Check "assert!(composer.draft.textarea.is_empty());";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::F(2), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"first\");";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::F(3), \
      KeyModifiers::NONE));";
      Check "assert!(composer.draft.textarea.is_empty());" ]

(* src/bottom_pane/chat_composer/history_search.rs:657 *)
let vim_normal_j_k_fall_back_to_multiline_cursor_movement () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer .draft .textarea \
      .set_text_clearing_elements(\"one\\ntwo\");";
      Act "composer.draft.textarea.set_cursor( 0);";
      Act "composer.set_vim_enabled( true);";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('j'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.cursor(), \
      \"one\\n\".len());";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.cursor(), 0);" ]

(* src/bottom_pane/chat_composer/history_search.rs:682 *)
let vim_normal_operator_motion_does_not_navigate_history () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "type_chars_humanlike(&mut composer, &['f', 'i', 'r', 's', \
      't']);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::Submitted { .. }));";
      Setup "type_chars_humanlike(&mut composer, &['s', 'e', 'c', 'o', 'n', \
      'd']);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::Submitted { .. }));";
      Act "composer.set_vim_enabled( true);";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"second\");";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('d'), \
      KeyModifiers::NONE));";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), \
      KeyModifiers::NONE));";
      Check "assert!(composer.draft.textarea.is_empty());";
      Check "assert_eq!(composer.current_text(), \"\");" ]

(* src/bottom_pane/chat_composer/history_search.rs:715 *)
let history_search_opens_without_previewing_latest_entry () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"remembered \
      command\".to_string()));";
      Act "composer.set_text_content(String::new(), Vec::new(), \
      Vec::new());";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Check "assert!(composer.history_search_active());";
      Check "assert!(composer.draft.textarea.is_empty());";
      Check "assert_eq!(composer.footer_mode(), FooterMode::HistorySearch);" ]

(* src/bottom_pane/chat_composer/history_search.rs:738 *)
let unavailable_history_search_restores_idle_draft () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content(\"draft\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.begin_history_search();";
      Act "composer.apply_history_search_result(HistorySearchResult::Pending);";
      Act "composer.apply_history_search_result(HistorySearchResult::Unavailable);";
      Check "assert_eq!(composer.draft.textarea.text(), \"draft\");";
      Check "assert!( composer .history_search .as_ref() \
      .is_some_and(|search| matches!(search.status, \
      HistorySearchStatus::Idle)) );" ]

(* src/bottom_pane/chat_composer/history_search.rs:764 *)
let history_search_match_ranges_are_case_insensitive () =
  scenario
    [ Check "assert_eq!( ChatComposer::case_insensitive_match_ranges( \"git \
      status git\", \"GIT\", 0 ), vec![0..3, 11..14] );";
      Check "assert_eq!( ChatComposer::case_insensitive_match_ranges(\"aİ \
      i\", \"i\", 0), vec![1..3, 4..5] );";
      Check "assert!( ChatComposer::case_insensitive_match_ranges(\"git\", \
      \"\", 0).is_empty() );" ]

(* src/bottom_pane/chat_composer/history_search.rs:783 *)
let history_search_match_ranges_preserve_unicode_boundaries () =
  scenario
    [ Check "for (text, query, expected) in [ (\"İİ\", \"i\", vec![0..2, \
      2..4]), (\"İİ\", \"\\u{307}\", vec![0..2, 2..4]), (\"İİİ\", \
      \"\\u{307}i\", vec![0..4, 2..6]), (\"éÉ é\", \"É\", vec![0..2, \
      2..4, 5..7]), ( \"a\\u{301}\\u{301}b\\u{301}\\u{301}\", \
      \"\\u{301}\", vec![0..5, ..." ]

(* src/bottom_pane/chat_composer/history_search.rs:807 *)
let history_search_accepts_matching_entry () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"git \
      status\".to_string()));";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"cargo \
      test\".to_string()));";
      Act "composer.set_text_content(\"draft\".to_string(), Vec::new(), \
      Vec::new());";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Check "assert!(composer.history_search_active());";
      Check "assert_eq!(composer.draft.textarea.text(), \"draft\");";
      Act "for ch in ['g', 'i', 't'] { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NONE)); }";
      Check "assert_eq!(composer.draft.textarea.text(), \"git status\");";
      Check "assert_eq!(composer.footer_mode(), FooterMode::HistorySearch);";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(!composer.history_search_active());";
      Check "assert_eq!(composer.draft.textarea.text(), \"git status\");";
      Check "assert_eq!( composer.draft.textarea.cursor(), \
      composer.draft.textarea.text().len() );" ]

(* src/bottom_pane/chat_composer/history_search.rs:845 *)
let vim_normal_history_search_preview_places_cursor_on_last_char () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"git \
      status\".to_string()));";
      Act "composer.set_vim_enabled( true);";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal) .redo \
      .clear();";
      Act "composer.set_keymap_bindings(&keymap);";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Act "for ch in ['g', 'i', 't'] { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NONE)); }";
      Check "assert_eq!(composer.draft.textarea.text(), \"git status\");";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"git \
      status\".len() - 1);";
      Check "assert_eq!(composer.footer_mode(), FooterMode::HistorySearch);" ]

(* src/bottom_pane/chat_composer/history_search.rs:876 *)
let history_search_stays_on_single_match_at_boundaries () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.history.record_local_submission(HistoryEntry::new( \
      \"Find and fix a bug in @filename\".to_string(), ));";
      Act "composer.set_text_content(\"draft\".to_string(), Vec::new(), \
      Vec::new());";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Act "for ch in ['b', 'u', 'g'] { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NONE)); }";
      Check "assert_eq!( composer.draft.textarea.text(), \"Find and fix a \
      bug in @filename\" );";
      Act "for _ in 0..3 { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL)); }";
      Check "assert_eq!( composer.draft.textarea.text(), \"Find and fix a \
      bug in @filename\" );";
      Check "assert!( composer .history_search .as_ref() \
      .is_some_and(|search| matches!(search.status, \
      HistorySearchStatus::Match)) );";
      Act "for _ in 0..3 { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Down, \
      KeyModifiers::NONE)); }";
      Check "assert_eq!( composer.draft.textarea.text(), \"Find and fix a \
      bug in @filename\" );";
      Check "assert!( composer .history_search .as_ref() \
      .is_some_and(|search| matches!(search.status, \
      HistorySearchStatus::Match)) );" ]

(* src/bottom_pane/chat_composer/history_search.rs:931 *)
let history_search_footer_action_hints_are_emphasized () =
  scenario
    [ Check "crate::terminal_palette::with_test_default_colors( \
      crate::terminal_probe::DefaultColors { fg: (240, 240, 240), \
      bg: (24, 24, 24), }, || { let (tx, _rx) = \
      unbounded_channel::<AppEvent>(); let sender = \
      AppEventSender::new(tx); let mut compo ..." ]

(* src/bottom_pane/chat_composer/history_search.rs:1008 *)
let history_search_highlights_matches_until_accepted () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, true, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"cargo \
      test\".to_string()));";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"git \
      status\".to_string()));";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Act "for ch in ['g', 'i', 't'] { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NONE)); }";
      Setup "let area = Rect::new(0, 0, 60, 8);";
      Setup "let textarea_rect = composer .layout_with_options(area, \
      Default::default()) .textarea;";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render(area, &mut buf);";
      Setup "let x = textarea_rect.x;";
      Setup "let y = textarea_rect.y;";
      Check "assert_eq!(buf[(x, y)].symbol(), \"g\");";
      Check "for offset in 0..3 { let modifier = buf[(x + offset, \
      y)].style().add_modifier; \
      assert!(modifier.contains(Modifier::REVERSED)); \
      assert!(modifier.contains(Modifier::BOLD)); }";
      Check "assert!( !buf[(x + 3, y)] .style() .add_modifier \
      .contains(Modifier::REVERSED) );";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Setup "let accepted_textarea_rect = composer \
      .layout_with_options(area, Default::default()) .textarea;";
      Setup "let mut accepted_buf = Buffer::empty(area);";
      Act "composer.render(area, &mut accepted_buf);";
      Check "for offset in 0..3 { let modifier = accepted_buf \
      [(accepted_textarea_rect.x + offset, \
      accepted_textarea_rect.y)] .style() .add_modifier; \
      assert!(!modifier.contains(Modifier::REVERSED)); \
      assert!(!modifier.contains(Modifier::BOLD)); }";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"!git \
      status\".to_string()));";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Act "for ch in ['!', 'g', 'i', 't'] { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NONE)); }";
      Check "assert_eq!(composer.current_text(), \"!git status\");";
      Check "assert_eq!(composer.history_search_highlight_ranges(), \
      vec![0..3]);";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"!🏽echo\".to_string()));";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('!'), \
      KeyModifiers::NONE));";
      Check "assert!(composer.history_search_highlight_ranges().is_empty());";
      Setup "let mut prompt_buf = Buffer::empty(area);";
      Act "composer.render(area, &mut prompt_buf);";
      Setup "let prompt_highlighted = prompt_buf[(x, y)] .style() \
      .add_modifier .contains(Modifier::REVERSED);";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"a\\u{301}\".to_string()));";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('\\u{301}'), KeyModifiers::NONE));";
      Setup "let mut buf = Buffer::empty(area);";
      Act "composer.render(area, &mut buf);";
      Setup "let cell = &buf[(x, y)];";
      Setup "let modifiers = cell.style().add_modifier;";
      Snapshot "insta::assert_snapshot!( format!( \"prompt-only match \
      highlights body: {prompt_highlighted}\\n{}: bold={}, \
      reversed={}\", cell.symbol(), \
      modifiers.contains(Modifier::BOLD), \
      modifiers.contains(Modifier::REVERSED) ), @\" prompt-only \
      match high ..." ]

(* src/bottom_pane/chat_composer/history_search.rs:1116 *)
let history_search_esc_restores_original_draft () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"remembered \
      command\".to_string()));";
      Act "composer.set_text_content(\"draft\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor( 2);";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!(composer.draft.textarea.text(), \"draft\");";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"remembered \
      command\");";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(!composer.history_search_active());";
      Check "assert_eq!(composer.draft.textarea.text(), \"draft\");";
      Check "assert_eq!(composer.draft.textarea.cursor(), 2);" ]

(* src/bottom_pane/chat_composer/history_search.rs:1144 *)
let history_search_ctrl_c_restores_original_draft () =
  scenario
    [ Check "fn composer_with_search_preview() -> ChatComposer { let (tx, \
      _rx) = unbounded_channel::<AppEvent>(); let sender = \
      AppEventSender::new(tx); let mut composer = ChatComposer::new( \
      true, sender, false, \"Ask Codex to do anything\".to_string(), \
      ...";
      Check "for cancel_key in [ KeyEvent::new(KeyCode::Char('c'), \
      KeyModifiers::CONTROL), \
      KeyEvent::new(KeyCode::Char('\\u{0003}'), KeyModifiers::NONE), \
      ] { let mut composer = composer_with_search_preview(); let _ = \
      composer.handle_key_event(cancel_k ..." ]

(* src/bottom_pane/chat_composer/history_search.rs:1145 *)
let composer_with_search_preview () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"remembered \
      command\".to_string()));";
      Act "composer.set_text_content(\"draft\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor( 2);";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"remembered \
      command\");";
      Act "composer" ]

(* src/bottom_pane/chat_composer/history_search.rs:1184 *)
let history_search_flushes_pending_first_char_before_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('h'), \
      KeyModifiers::NONE));";
      Check "assert!(composer.is_in_paste_burst());";
      Check "assert_eq!(composer.draft.textarea.text(), \"\");";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Check "assert!(composer.history_search_active());";
      Check "assert!(!composer.is_in_paste_burst());";
      Check "assert_eq!(composer.draft.textarea.text(), \"h\");";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(!composer.history_search_active());";
      Check "assert_eq!(composer.draft.textarea.text(), \"h\");" ]

(* src/bottom_pane/chat_composer/history_search.rs:1212 *)
let history_search_flushes_buffered_paste_before_snapshot () =
  scenario
    [ Act "use std::time::Duration;";
      Act "use std::time::Instant;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let mut now = Instant::now();";
      Act "for ch in ['p', 'a', 's', 't', 'e'] { let _ = \
      composer.handle_input_basic_with_time( \
      KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE), now, ); \
      now += Duration::from_millis(1); }";
      Check "assert!(composer.is_in_paste_burst());";
      Check "assert_eq!(composer.draft.textarea.text(), \"\");";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Check "assert!(composer.history_search_active());";
      Check "assert!(!composer.is_in_paste_burst());";
      Check "assert_eq!(composer.draft.textarea.text(), \"paste\");";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(!composer.history_search_active());";
      Check "assert_eq!(composer.draft.textarea.text(), \"paste\");" ]

(* src/bottom_pane/chat_composer/history_search.rs:1250 *)
let history_search_esc_resets_normal_history_navigation () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"oldest matching \
      entry\".to_string()));";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"newest \
      entry\".to_string()));";
      Act "composer.set_text_content(String::new(), Vec::new(), \
      Vec::new());";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Act "for ch in ['m', 'a', 't', 'c', 'h'] { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NONE)); }";
      Check "assert_eq!(composer.draft.textarea.text(), \"oldest matching \
      entry\");";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(!composer.history_search_active());";
      Check "assert!(composer.draft.textarea.is_empty());";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"newest entry\");" ]

(* src/bottom_pane/chat_composer/history_search.rs:1283 *)
let history_search_no_match_restores_preview_but_keeps_search_open () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"git \
      status\".to_string()));";
      Act "composer.set_text_content(\"draft\".to_string(), Vec::new(), \
      Vec::new());";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Act "for ch in ['z', 'z', 'z'] { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NONE)); }";
      Check "assert!(composer.history_search_active());";
      Check "assert_eq!(composer.draft.textarea.text(), \"draft\");";
      Check "assert_eq!(composer.footer_mode(), FooterMode::HistorySearch);" ]

let all_scenarios =
  [ undo_and_redo_restore_deleted_image_attachment ();
    vim_replace_yank_preserves_existing_image_and_recovers_atomically ();
    find_jump_and_search_navigation_never_snapshot_the_draft ();
    vim_replace_preserves_slash_completion_and_dispatch ();
    vim_replace_backspace_restores_characters_in_new_slash_element ();
    vim_replace_delete_backward_restores_characters_hidden_by_prompt_prefixes ();
    vim_editing_modes_use_the_same_large_and_image_paste_handling ();
    vim_replace_paste_bursts_preserve_overwritten_text_and_repeat ();
    vim_replace_completion_preserves_suffix ();
    external_editor_import_preserves_replace_backspace_recovery ();
    repeated_deletion_leaves_exposed_bang_literal ();
    cancelled_history_search_preserves_literal_bang_draft ();
    editor_actions_insert_shell_prefixes ();
    ordinary_composer_undo_redo_restores_grouped_typing_and_paste ();
    detected_paste_is_separate_from_preceding_typing ();
    deferred_command_preserves_undo_until_consumed ();
    disabling_ordinary_undo_discards_vim_redo_on_mode_change ();
    altgr_delete_word_is_an_undoable_deletion ();
    vim_put_keeps_an_exposed_bang_literal_on_submission ();
    linewise_put_fills_empty_composer_and_supports_undo_repeat ();
    vim_put_preserves_recalled_literal_slash ();
    paste_before_keeps_a_literal_slash_when_later_exposed ();
    expired_count_before_undo_preserves_redo_after_movement ();
    shell_prefix_backspace_cancels_bare_count ();
    explicit_paste_cancels_bare_count_and_keeps_undo_separate ();
    zero_bound_to_repeat_still_extends_decimal_counts ();
    plain_text_composer_keeps_command_prefixes_literal ();
    buffered_typing_survives_vim_changes_and_cancellation ();
    paste_enter_retains_a_one_character_first_line ();
    embedded_composer_shows_validation_error_without_losing_draft ();
    retained_command_suggestions_yield_paint_and_cursor_to_find ();
    copying_from_find_preserves_the_query_above_selection_feedback ();
    interactive_query_keeps_focus_over_underlying_hints_but_empty_override_wins ();
    vim_normal_j_k_navigate_history_at_history_boundaries ();
    remapped_vim_normal_history_navigation_does_not_fall_back_to_j_k ();
    vim_normal_j_k_fall_back_to_multiline_cursor_movement ();
    vim_normal_operator_motion_does_not_navigate_history ();
    history_search_opens_without_previewing_latest_entry ();
    unavailable_history_search_restores_idle_draft ();
    history_search_match_ranges_are_case_insensitive ();
    history_search_match_ranges_preserve_unicode_boundaries ();
    history_search_accepts_matching_entry ();
    vim_normal_history_search_preview_places_cursor_on_last_char ();
    history_search_stays_on_single_match_at_boundaries ();
    history_search_footer_action_hints_are_emphasized ();
    history_search_highlights_matches_until_accepted ();
    history_search_esc_restores_original_draft ();
    history_search_ctrl_c_restores_original_draft ();
    composer_with_search_preview ();
    history_search_flushes_pending_first_char_before_snapshot ();
    history_search_flushes_buffered_paste_before_snapshot ();
    history_search_esc_resets_normal_history_navigation ();
    history_search_no_match_restores_preview_but_keeps_search_open () ]

(* ---- executable semantic pins ---- *)
(* History-search match ranges (history_search.rs):
   case-insensitive, grapheme-bounded, non-overlapping,
   empty query matches nothing; prefix_len keeps the
   shell prompt grapheme separate. *)
let composer_edit_history_search_pin =
  let module H = Codex_composer_history_recall in
  H.case_insensitive_match_ranges "git status git" "GIT" 0
  = [ (0, 3); (11, 14) ]
  && H.case_insensitive_match_ranges "a\xc4\xb0 i" "i" 0
     = [ (1, 3); (4, 5) ]
  && H.case_insensitive_match_ranges "git" "" 0 = []
  && H.case_insensitive_match_ranges "aaaaa" "aa" 0
     = [ (0, 2); (2, 4) ]
  && H.case_insensitive_match_ranges "" "x" 0 = []
  && H.case_insensitive_match_ranges "abc" "z" 0 = []
