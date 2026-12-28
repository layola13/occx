(* Composer queue/slash/completion checks: body transcription.
   Upstream: chat_composer.rs declarations 1-45 (queueing while task running, slash elementizing, file completion separators, paste placeholders, history navigation)
   at 52baeae (45 declarations), as ordered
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

(* ---- src/bottom_pane/chat_composer.rs ---- *)

(* src/bottom_pane/chat_composer.rs:9908 *)
let remapped_history_search_does_not_fall_back_to_ctrl_r () =
  scenario
    [ Act "use crate::key_hint;";
      Act "use crate::keymap::RuntimeKeymap;";
      Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "keymap.composer.history_search_previous = \
      vec![key_hint::plain(KeyCode::F(2))];";
      Act "composer.set_keymap_bindings(&keymap);";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Check "assert!(!composer.history_search_active());";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::F(2), \
      KeyModifiers::NONE));";
      Check "assert!(composer.history_search_active());" ]

(* src/bottom_pane/chat_composer.rs:9936 *)
let tab_queues_leading_space_slash_as_plain_text_while_task_running () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_task_running( true);";
      Act "composer .draft .textarea .set_text_clearing_elements(\" \
      /does-not-exist\");";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Tab, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Queued { text, action, .. } => { \
      assert_eq!(text, \"/does-not-exist\"); assert_eq!(action, \
      QueuedInputAction::Plain); } other => panic!(\"expected \
      leading-space slash input to queue, got {other:?}\"), }" ]

(* src/bottom_pane/chat_composer.rs:9969 *)
let tab_queues_bang_shell_prompts_while_task_running_without_execution () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Check "fn assert_queued_bang_input( input: &str, expected_text: &str, \
      expected_action: QueuedInputAction, ) { let (tx, mut rx) = \
      unbounded_channel::<AppEvent>(); let sender = \
      AppEventSender::new(tx); let mut composer = ChatComposer::new( \
      true, ...";
      Act "assert_queued_bang_input(\"!echo hi\", \"!echo hi\", \
      QueuedInputAction::RunShell);";
      Act "assert_queued_bang_input(\"!\", \"!\", \
      QueuedInputAction::RunShell);";
      Act "assert_queued_bang_input(\" !echo hi\", \"!echo hi\", \
      QueuedInputAction::Literal);" ]

(* src/bottom_pane/chat_composer.rs:9974 *)
let assert_queued_bang_input () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_task_running( true);";
      Act "composer.handle_paste(input.to_owned());";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Tab, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Queued { text, text_elements, \
      action, .. } => { assert_eq!(text, expected_text); \
      assert!(text_elements.is_empty()); assert_eq!(action, \
      expected_action); } other => panic!(\"expected bang shell \
      input to queue, g ...";
      Check "assert!(composer.draft.textarea.is_empty());";
      Check "assert!( rx.try_recv().is_err(), \"queueing should not show \
      shell help immediately\" );" ]

(* src/bottom_pane/chat_composer.rs:10020 *)
let slash_tab_completion_wins_over_queueing_while_task_running () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_task_running( true);";
      Setup "type_chars_humanlike(&mut composer, &['/', 'm', 'o']);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Tab, \
      KeyModifiers::NONE));";
      Check "assert_eq!(result, InputResult::None);";
      Check "assert_eq!(composer.draft.textarea.text(), \"/model \");";
      Check "assert_eq!( composer.draft.textarea.cursor(), \
      composer.draft.textarea.text().len() );" ]

(* src/bottom_pane/chat_composer.rs:10050 *)
let slash_key_completes_selected_slash_command_as_text () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "type_chars_humanlike(&mut composer, &['/', 'm']);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('/'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(result, InputResult::None);";
      Check "assert_eq!(composer.draft.textarea.text(), \"/model \");";
      Check "assert_eq!( composer.draft.textarea.cursor(), \
      composer.draft.textarea.text().len() );" ]

(* src/bottom_pane/chat_composer.rs:10079 *)
let slash_tab_then_enter_dispatches_builtin_command () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "type_chars_humanlike(&mut composer, &['/', 'd', 'i']);";
      Setup "let (_res, _redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Tab, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"/diff \");";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Command(cmd) => \
      assert_eq!(cmd.command(), \"diff\"), \
      InputResult::CommandWithArgs(_, _, _) => { panic!(\"expected \
      command dispatch without args for '/diff'\") } \
      InputResult::ServiceTierCommand(command) => { panic! ...";
      Check "assert!(composer.draft.textarea.is_empty());" ]

(* src/bottom_pane/chat_composer.rs:10123 *)
let slash_command_elementizes_on_space () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_collaboration_modes_enabled( true);";
      Setup "type_chars_humanlike(&mut composer, &['/', 'p', 'l', 'a', 'n', \
      ' ']);";
      Setup "let text = composer.draft.textarea.text().to_string();";
      Setup "let elements = composer.draft.textarea.text_elements();";
      Check "assert_eq!(text, \"/plan \");";
      Check "assert_eq!(elements.len(), 1);";
      Check "assert_eq!(elements[0].placeholder(&text), Some(\"/plan\"));" ]

(* src/bottom_pane/chat_composer.rs:10145 *)
let slash_command_elementizes_only_known_commands () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_collaboration_modes_enabled( true);";
      Setup "type_chars_humanlike(&mut composer, &['/', 'U', 's', 'e', 'r', \
      's', ' ']);";
      Setup "let text = composer.draft.textarea.text().to_string();";
      Setup "let elements = composer.draft.textarea.text_elements();";
      Check "assert_eq!(text, \"/Users \");";
      Check "assert!(elements.is_empty());" ]

(* src/bottom_pane/chat_composer.rs:10166 *)
let slash_command_element_removed_when_not_at_start () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "type_chars_humanlike(&mut composer, &['/', 'r', 'e', 'v', 'i', \
      'e', 'w', ' ']);";
      Setup "let text = composer.draft.textarea.text().to_string();";
      Setup "let elements = composer.draft.textarea.text_elements();";
      Check "assert_eq!(text, \"/review \");";
      Check "assert_eq!(elements.len(), 1);";
      Act "composer.draft.textarea.set_cursor( 0);";
      Setup "type_chars_humanlike(&mut composer, &['x']);";
      Setup "let text = composer.draft.textarea.text().to_string();";
      Setup "let elements = composer.draft.textarea.text_elements();";
      Check "assert_eq!(text, \"x/review \");";
      Check "assert!(elements.is_empty());" ]

(* src/bottom_pane/chat_composer.rs:10194 *)
let tab_submits_when_no_task_running () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "type_chars_humanlike(&mut composer, &['h', 'i']);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Tab, \
      KeyModifiers::NONE));";
      Check "assert!(matches!( result, InputResult::Submitted { ref text, \
      .. } if text == \"hi\" ));";
      Check "assert!(composer.draft.textarea.is_empty());" ]

(* src/bottom_pane/chat_composer.rs:10222 *)
let tab_does_not_submit_for_bang_shell_command () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_task_running( false);";
      Setup "type_chars_humanlike(&mut composer, &['!', 'l', 's']);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Tab, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::None));";
      Check "assert!( composer.current_text().starts_with(\"!ls\"), \
      \"expected Tab not to submit or clear a `!` command\" );" ]

(* src/bottom_pane/chat_composer.rs:10251 *)
let bang_commands_submit_literal_completion_tokens () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"available\")]));";
      Check "for command in [ \"!/diff\", \"!echo $env:HTTP_PROXY\", \
      \"!echo $avail\", \"!echo @file\", ] { \
      type_chars_humanlike(&mut composer, \
      &command.chars().collect::<Vec<_>>()); \
      assert!(!composer.popup_active(), \"{command}\"); let (result, \
      _) = composer. ..." ]

(* src/bottom_pane/chat_composer.rs:10276 *)
let slash_mention_dispatches_command_and_inserts_at () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "type_chars_humanlike(&mut composer, &['/', 'm', 'e', 'n', 't', \
      'i', 'o', 'n']);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Command(cmd) => { \
      assert_eq!(cmd.command(), \"mention\"); } \
      InputResult::CommandWithArgs(_, _, _) => { panic!(\"expected \
      command dispatch without args for '/mention'\") } \
      InputResult::ServiceTierCommand(command) = ...";
      Check "assert!( composer.draft.textarea.is_empty(), \"composer should \
      be cleared\" );";
      Act "composer.insert_str(\"@\");";
      Check "assert_eq!(composer.draft.textarea.text(), \"@\");" ]

(* src/bottom_pane/chat_composer.rs:10326 *)
let slash_plan_args_preserve_text_elements () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_collaboration_modes_enabled( true);";
      Setup "type_chars_humanlike(&mut composer, &['/', 'p', 'l', 'a', 'n', \
      ' ']);";
      Setup "let placeholder = local_image_label_text( 1);";
      Act "composer.attach_image(PathBuf::from(\"/tmp/plan.png\"));";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::CommandWithArgs(cmd, args, \
      text_elements) => { assert_eq!(cmd.command(), \"plan\"); \
      assert_eq!(args, placeholder); assert_eq!(text_elements.len(), \
      1); assert_eq!( text_elements[0].placeholder(&args), \
      Some(placeh ..." ]

(* src/bottom_pane/chat_composer.rs:10364 *)
let file_completion_preserves_large_paste_placeholder_elements () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let large = \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 5);";
      Setup "let placeholder = format!(\"[Pasted Content {} chars]\", \
      large.chars().count());";
      Act "composer.handle_paste(large.clone());";
      Act "composer.insert_str(\" @ma\");";
      Act "composer.on_file_search_result( \"ma\".to_string(), \
      vec![FileMatch { score: 1, path: \
      PathBuf::from(\"src/main.rs\"), match_type: \
      codex_file_search::MatchType::File, root: \
      PathBuf::from(\"/tmp\"), indices: None, }], );";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Tab, \
      KeyModifiers::NONE));";
      Setup "let text = composer.draft.textarea.text().to_string();";
      Check "assert_eq!(text, format!(\"{placeholder} src/main.rs \"));";
      Setup "let elements = composer.draft.textarea.text_elements();";
      Check "assert_eq!(elements.len(), 1);";
      Check "assert_eq!(elements[0].placeholder(&text), \
      Some(placeholder.as_str()));";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Submitted { text, text_elements, } \
      => { assert_eq!(text, format!(\"{large} src/main.rs\")); \
      assert!(text_elements.is_empty()); } _ => panic!(\"expected \
      Submitted\"), }" ]

(* src/bottom_pane/chat_composer.rs:10419 *)
let complete_file () =
  scenario
    [ Act "composer.set_text_content(text.to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor(cursor);";
      Act "composer.sync_popups();";
      Setup "let root = selected_path .parent() .filter(|_| \
      selected_path.is_absolute()) \
      .map(std::path::Path::to_path_buf) .unwrap_or_else(|| \
      PathBuf::from(\"/tmp\"));";
      Act "composer.on_file_search_result( query.to_string(), \
      vec![FileMatch { score: 1, path: selected_path \
      .strip_prefix(&root) .unwrap_or(&selected_path) \
      .to_path_buf(), match_type: \
      codex_file_search::MatchType::File, root, indices: None, }], \
      );";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Tab, \
      KeyModifiers::NONE));" ]

(* src/bottom_pane/chat_composer.rs:10451 *)
let legacy_file_completion_ignores_shell_variable_to_the_right () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"available\")]));";
      Act "complete_file( &mut composer, \"@src $HOME\", \"@src \".len(), \
      \"src\", PathBuf::from(\"src/main.rs\"), );";
      Check "assert_eq!(composer.current_text(), \"src/main.rs $HOME\");" ]

(* src/bottom_pane/chat_composer.rs:10466 *)
let unified_popup_preserves_empty_at_before_existing_text () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_mentions_v2_enabled( true);";
      Act "composer.set_text_content(\"@ word\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"@\".len());";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::MentionV2(_)));" ]

(* src/bottom_pane/chat_composer.rs:10477 *)
let adjacent_file_completion_inserts_leading_separator () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "configure_bound_plugin_left_of_unbound_plugin(&mut composer);";
      Act "composer.insert_selected_file_path( \
      \"@sample\".len()..\"@sample@other\".len(), \"src/main.rs\", \
      \"/tmp/src/main.rs\".into(), );";
      Check "assert_eq!(composer.current_text(), \"@sample src/main.rs \");" ]

(* src/bottom_pane/chat_composer.rs:10490 *)
let adjacent_image_completion_inserts_leading_separator () =
  scenario
    [ Setup "let tmp = tempdir().expect(\"create TempDir\");";
      Setup "let image_path = tmp.path().join(\"image.png\");";
      Setup "let image: ImageBuffer<Rgba<u8>, Vec<u8>> = \
      ImageBuffer::from_fn(3, 2, |_x, _y| Rgba([1, 2, 3, 255]));";
      Act "image.save(&image_path).expect(\"write temp png\");";
      Setup "let (mut composer, _rx) = new_test_composer();";
      Act "configure_bound_plugin_left_of_unbound_plugin(&mut composer);";
      Act "composer.set_vim_enabled( true);";
      Setup "let before = composer.draft_snapshot();";
      Act "composer.insert_selected_file_path( \
      \"@sample\".len()..\"@sample@other\".len(), \"image.png\", \
      image_path.clone(), );";
      Check "assert_eq!(composer.current_text(), \"@sample [Image #1] \");";
      Check "assert_eq!(composer.local_image_paths(), vec![image_path]);";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('u'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft_snapshot(), before);" ]

(* src/bottom_pane/chat_composer.rs:10515 *)
let file_completion_preserves_separator_before_existing_suffix () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "complete_file( &mut composer, \"@ma next\", \"@ma\".len(), \
      \"ma\", PathBuf::from(\"src/main.rs\"), );";
      Act "composer.insert_str(\"foo\");";
      Check "assert_eq!(composer.current_text(), \"src/main.rs foo next\");" ]

(* src/bottom_pane/chat_composer.rs:10530 *)
let file_completion_preserves_separator_before_sigiled_suffix () =
  scenario
    [ Check "for suffix in [\"@next\", \"$next\"] { let (mut composer, _rx) \
      = new_test_composer(); composer.set_text_content(format!(\"@ma \
      {suffix}\"), Vec::new(), Vec::new()); \
      composer.insert_selected_path(0..\"@ma\".len(), \
      \"src/main.rs\"); composer.insert_s ..." ]

(* src/bottom_pane/chat_composer.rs:10542 *)
let file_completion_inserts_separator_before_line_break () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "complete_file( &mut composer, \"@ma\\nnext\", \"@ma\".len(), \
      \"ma\", PathBuf::from(\"src/main.rs\"), );";
      Act "composer.insert_str(\"foo\");";
      Check "assert_eq!(composer.current_text(), \"src/main.rs \
      foo\\nnext\");" ]

(* src/bottom_pane/chat_composer.rs:10557 *)
let file_completion_for_sigil_path_does_not_reopen_popup () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "complete_file( &mut composer, \"@ma\\nnext\", \"@ma\".len(), \
      \"ma\", PathBuf::from(\"@scope/main.rs\"), );";
      Check "assert_eq!(composer.current_text(), \"@scope/main.rs \
      \\nnext\");";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));";
      Setup "let (result, consumed) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(consumed);";
      Check "match result { InputResult::Submitted { text, .. } => \
      assert_eq!(text, \"@scope/main.rs \\nnext\"), _ => \
      panic!(\"expected completed path to submit\"), }" ]

(* src/bottom_pane/chat_composer.rs:10580 *)
let file_completion_does_not_dismiss_identical_next_token () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "complete_file( &mut composer, \"@ma @scope/main.rs\", \
      \"@ma\".len(), \"ma\", PathBuf::from(\"@scope/main.rs\"), );";
      Act "composer.draft.textarea.set_cursor(\"@scope/main.rs \".len());";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::File(_)));" ]

(* src/bottom_pane/chat_composer.rs:10596 *)
let dismissed_file_popup_tracks_token_across_prefix_edits () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_text_content(\"@ma\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"@ma\".len());";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::File(_)));";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));";
      Act "composer.draft.textarea.set_cursor( 0);";
      Setup "type_chars_humanlike(&mut composer, &['!']);";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Check "assert!(!composer.popup_active());";
      Act "composer.insert_str(\" \");";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));";
      Check "for _ in 0..3 { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE)); assert!(matches!(composer.popups.active, \
      ActivePopup::None)); }" ]

(* src/bottom_pane/chat_composer.rs:10623 *)
let dismissed_file_popup_ignores_token_substrings_in_leading_paste () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_text_content(\"@ma\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"@ma\".len());";
      Act "composer.sync_popups();";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));";
      Act "composer.draft.textarea.set_cursor( 0);";
      Act "composer.handle_paste(\"email@ma.com \".to_string());";
      Check "assert_eq!(composer.current_text(), \"email@ma.com @ma\");";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));" ]

(* src/bottom_pane/chat_composer.rs:10643 *)
let test_multiple_pastes_submission () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let test_cases = [ (\"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + \
      3), true), (\" and \".to_string(), false), \
      (\"y\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 7), true), ];";
      Setup "let mut expected_text = String::new();";
      Setup "let mut expected_pending_count = 0;";
      Setup "let states: Vec<_> = test_cases .iter() .map(|(content, \
      is_large)| { composer.handle_paste(content.clone()); if \
      *is_large { let placeholder = format!(\"[Pasted Content {} \
      chars]\", content.chars().count()); \
      expected_text.push_str(&placehol ...";
      Check "assert_eq!( states, vec![ ( format!(\"[Pasted Content {} \
      chars]\", test_cases[0].0.chars().count()), 1 ), ( format!( \
      \"[Pasted Content {} chars] and \", \
      test_cases[0].0.chars().count() ), 1 ), ( format!( \"[Pasted \
      Content {} chars] and [Paste ...";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Act "if let InputResult::Submitted { text, .. }";
      Check "= result { assert_eq!(text, format!(\"{} and {}\", \
      test_cases[0].0, test_cases[2].0)); } else { panic!(\"expected \
      Submitted\"); }" ]

(* src/bottom_pane/chat_composer.rs:10722 *)
let test_placeholder_deletion () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let test_cases = [ (\"a\".repeat(LARGE_PASTE_CHAR_THRESHOLD + \
      5), true), (\" and \".to_string(), false), \
      (\"b\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 6), true), ];";
      Setup "let mut current_pos = 0;";
      Setup "let states: Vec<_> = test_cases .iter() .map(|(content, \
      is_large)| { composer.handle_paste(content.clone()); if \
      *is_large { let placeholder = format!(\"[Pasted Content {} \
      chars]\", content.chars().count()); current_pos += \
      placeholder.len() ...";
      Setup "let mut deletion_states = vec![];";
      Act "composer.draft.textarea.set_cursor(states[0].2);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Act "deletion_states.push(( \
      composer.draft.textarea.text().to_string(), \
      composer.draft.pending_pastes.len(), ));";
      Act "composer .draft .textarea \
      .set_cursor(composer.draft.textarea.text().len());";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Act "deletion_states.push(( \
      composer.draft.textarea.text().to_string(), \
      composer.draft.pending_pastes.len(), ));";
      Check "assert_eq!( deletion_states, vec![ (\" and [Pasted Content \
      1006 chars]\".to_string(), 1), (\" and \".to_string(), 0), ] \
      );" ]

(* src/bottom_pane/chat_composer.rs:10799 *)
let deleting_duplicate_length_pastes_removes_only_target () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let paste = \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 4);";
      Setup "let placeholder_base = format!(\"[Pasted Content {} chars]\", \
      paste.chars().count());";
      Setup "let placeholder_second = format!(\"{placeholder_base} #2\");";
      Act "composer.handle_paste(paste.clone());";
      Act "composer.handle_paste(paste.clone());";
      Check "assert_eq!( composer.draft.textarea.text(), \
      format!(\"{placeholder_base}{placeholder_second}\") );";
      Check "assert_eq!(composer.draft.pending_pastes.len(), 2);";
      Act "composer .draft .textarea \
      .set_cursor(composer.draft.textarea.text().len());";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), placeholder_base);";
      Check "assert_eq!(composer.draft.pending_pastes.len(), 1);";
      Check "assert_eq!(composer.draft.pending_pastes[0].0, \
      placeholder_base);";
      Check "assert_eq!(composer.draft.pending_pastes[0].1, paste);" ]

(* src/bottom_pane/chat_composer.rs:10841 *)
let large_paste_numbering_continues_with_same_length_placeholder () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let paste = \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 4);";
      Setup "let base = format!(\"[Pasted Content {} chars]\", \
      paste.chars().count());";
      Setup "let second = format!(\"{base} #2\");";
      Setup "let third = format!(\"{base} #3\");";
      Act "composer.handle_paste(paste.clone());";
      Act "composer.handle_paste(paste.clone());";
      Check "assert_eq!(composer.draft.textarea.text(), \
      format!(\"{base}{second}\"));";
      Act "composer.draft.textarea.set_cursor(base.len());";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), second);";
      Check "assert_eq!(composer.draft.pending_pastes.len(), 1);";
      Check "assert_eq!(composer.draft.pending_pastes[0].0, second);";
      Act "composer .draft .textarea \
      .set_cursor(composer.draft.textarea.text().len());";
      Act "composer.handle_paste(paste);";
      Check "assert_eq!(composer.draft.textarea.text(), \
      format!(\"{second}{third}\"));";
      Check "assert_eq!(composer.draft.pending_pastes.len(), 2);";
      Check "assert_eq!(composer.draft.pending_pastes[0].0, second);";
      Check "assert_eq!(composer.draft.pending_pastes[1].0, third);" ]

(* src/bottom_pane/chat_composer.rs:10886 *)
let large_paste_numbering_reuses_after_all_deleted () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let paste = \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 4);";
      Setup "let base = format!(\"[Pasted Content {} chars]\", \
      paste.chars().count());";
      Act "composer.handle_paste(paste.clone());";
      Check "assert_eq!(composer.draft.textarea.text(), base);";
      Check "assert_eq!(composer.draft.pending_pastes.len(), 1);";
      Act "composer .draft .textarea \
      .set_cursor(composer.draft.textarea.text().len());";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Check "assert!(composer.draft.textarea.text().is_empty());";
      Check "assert!(composer.draft.pending_pastes.is_empty());";
      Act "composer.handle_paste(paste);";
      Check "assert_eq!(composer.draft.textarea.text(), base);";
      Check "assert_eq!(composer.draft.pending_pastes.len(), 1);";
      Check "assert_eq!(composer.draft.pending_pastes[0].0, base);" ]

(* src/bottom_pane/chat_composer.rs:10923 *)
let test_partial_placeholder_deletion () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let test_cases = [ 5, 0, ];";
      Setup "let paste = \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 4);";
      Setup "let placeholder = format!(\"[Pasted Content {} chars]\", \
      paste.chars().count());";
      Setup "let states: Vec<_> = test_cases .into_iter() \
      .map(|pos_from_end| { composer.handle_paste(paste.clone()); \
      composer .draft .textarea .set_cursor(placeholder.len() - \
      pos_from_end); \
      composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, \
      ...";
      Check "assert_eq!( states, vec![ (false, 0), (false, 0), ] );" ]

(* src/bottom_pane/chat_composer.rs:10976 *)
let attach_image_and_submit_includes_local_image_paths () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let path = PathBuf::from(\"/tmp/image1.png\");";
      Act "composer.attach_image(path.clone());";
      Act "composer.handle_paste(\" hi\".into());";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Submitted { text, text_elements, } \
      => { assert_eq!(text, \"[Image #1] hi\"); \
      assert_eq!(text_elements.len(), 1); \
      assert_eq!(text_elements[0].placeholder(&text), Some(\"[Image \
      #1]\")); assert_eq!( text_elements[0]. ...";
      Setup "let imgs = composer.take_recent_submission_images();";
      Check "assert_eq!(vec![path], imgs);" ]

(* src/bottom_pane/chat_composer.rs:11014 *)
let submit_captures_recent_mention_bindings_before_clearing_textarea () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let mention_bindings = vec![MentionBinding { sigil: '$', \
      mention: \"figma\".to_string(), path: \
      \"/tmp/user/figma/SKILL.md\".to_string(), }];";
      Act "composer.set_text_content_with_mention_bindings( \"$figma \
      please\".to_string(), Vec::new(), Vec::new(), \
      mention_bindings.clone(), );";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::Submitted { .. }));";
      Check "assert_eq!( \
      composer.take_recent_submission_mention_bindings(), \
      mention_bindings );";
      Check "assert!(composer.take_mention_bindings().is_empty());" ]

(* src/bottom_pane/chat_composer.rs:11048 *)
let history_navigation_restores_remote_and_local_image_attachments () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let remote_image_url = \
      Arc::from(\"https://example.com/remote.png\");";
      Act "composer.set_remote_image_urls(vec![Arc::clone(&remote_image_url)]);";
      Setup "let path = PathBuf::from(\"/tmp/image1.png\");";
      Act "composer.attach_image(path.clone());";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::Submitted { .. }));";
      Setup "let _ = composer.take_remote_image_urls();";
      Act "composer.set_text_content(String::new(), Vec::new(), \
      Vec::new());";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Setup "let text = composer.current_text();";
      Check "assert_eq!(text, \"[Image #2]\");";
      Setup "let text_elements = composer.text_elements();";
      Check "assert_eq!(text_elements.len(), 1);";
      Check "assert_eq!(text_elements[0].placeholder(&text), Some(\"[Image \
      #2]\"));";
      Check "assert_eq!(composer.local_image_paths(), vec![path]);";
      Check "assert_eq!(composer.remote_image_urls(), \
      vec![remote_image_url]);" ]

(* src/bottom_pane/chat_composer.rs:11082 *)
let history_navigation_restores_remote_only_submissions () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let remote_image_urls = vec![ \
      Arc::from(\"https://example.com/one.png\"), \
      Arc::from(\"https://example.com/two.png\"), ];";
      Act "composer.set_remote_image_urls(remote_image_urls.clone());";
      Setup "let (submitted_text, submitted_elements) = composer \
      .prepare_submission_text( true) .expect(\"remote-only \
      submission should be prepared\");";
      Check "assert_eq!(submitted_text, \"\");";
      Check "assert!(submitted_elements.is_empty());";
      Setup "let _ = composer.take_remote_image_urls();";
      Act "composer.set_text_content(String::new(), Vec::new(), \
      Vec::new());";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.current_text(), \"\");";
      Check "assert!(composer.text_elements().is_empty());";
      Check "assert_eq!(composer.remote_image_urls(), remote_image_urls);" ]

(* src/bottom_pane/chat_composer.rs:11114 *)
let history_navigation_leaves_cursor_at_end_of_line () =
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
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"second\");";
      Check "assert_eq!( composer.draft.textarea.cursor(), \
      composer.draft.textarea.text().len() );";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"first\");";
      Check "assert_eq!( composer.draft.textarea.cursor(), \
      composer.draft.textarea.text().len() );";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Down, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"second\");";
      Check "assert_eq!( composer.draft.textarea.cursor(), \
      composer.draft.textarea.text().len() );";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Down, \
      KeyModifiers::NONE));";
      Check "assert!(composer.draft.textarea.is_empty());";
      Check "assert_eq!( composer.draft.textarea.cursor(), \
      composer.draft.textarea.text().len() );" ]

(* src/bottom_pane/chat_composer.rs:11169 *)
let vim_normal_operator_pending_consumes_submit_key () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content(\"hello\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.set_vim_enabled( true);";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('d'), \
      KeyModifiers::NONE));";
      Check "assert!(composer.draft.textarea.is_vim_operator_pending());";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::None));";
      Check "assert_eq!(composer.draft.textarea.text(), \"hello\");";
      Check "assert_eq!(composer.vim_mode_indicator_span(), \
      Some(\"NORMAL\".magenta()));";
      Check "assert!(!composer.draft.textarea.is_vim_operator_pending());" ]

(* src/bottom_pane/chat_composer.rs:11195 *)
let remapped_editor_history_navigation_does_not_fall_back_to_up () =
  scenario
    [ Act "assert_remapped_history_navigation( false, KeyCode::F(24));" ]

(* src/bottom_pane/chat_composer.rs:11200 *)
let remapping_in_vim_normal_mode_preserves_mode_and_history_navigation () =
  scenario
    [ Act "assert_remapped_history_navigation( true, KeyCode::F(23));" ]

(* src/bottom_pane/chat_composer.rs:11204 *)
let assert_remapped_history_navigation () =
  scenario
    [ Act "use crate::keymap::RuntimeKeymap;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut pane = crate::bottom_pane::tests::test_pane(sender);";
      Setup "let before = pane.keymap.clone();";
      Setup "let composer = &mut pane.composer;";
      Check "assert!(std::ptr::eq(&*before, &*composer.keymap));";
      Check "assert!(std::ptr::eq(&*before, \
      &*composer.draft.textarea.keymap));";
      Setup "type_chars_humanlike(composer, &['f', 'i', 'r', 's', 't']);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::Submitted { .. }));";
      Setup "type_chars_humanlike(composer, &['d', 'r', 'a', 'f', 't']);";
      Act "composer.set_vim_enabled(vim_enabled);";
      Check "assert_eq!(composer.draft.textarea.is_vim_normal_mode(), \
      vim_enabled);";
      Setup "let cursor = composer.draft.textarea.cursor();";
      Setup "let config = \
      toml::from_str(\"[editor]\\nmove_up='f24'\\n[vim_normal]\\nmove_up='f23'\\n\").unwrap();";
      Setup "let keymap = \
      RuntimeKeymap::from_config(&config).expect(\"valid custom \
      editor and Vim keys\");";
      Act "pane.set_keymap_bindings(&keymap);";
      Check "assert!(std::ptr::eq(&*keymap, &*pane.keymap));";
      Setup "let composer = &mut pane.composer;";
      Check "assert!(std::ptr::eq(&*keymap, &*composer.keymap));";
      Check "assert!(std::ptr::eq(&*keymap, \
      &*composer.draft.textarea.keymap));";
      Check "assert!(!std::ptr::eq(&*before, &*pane.keymap));";
      Check "assert!(before.editor.move_up.is_pressed(KeyCode::Up.into()));";
      Check "assert_eq!(composer.draft.textarea.is_vim_normal_mode(), \
      vim_enabled);";
      Check "assert_eq!(composer.draft.textarea.cursor(), cursor);";
      Check "assert_eq!(composer.draft.textarea.text(), \"draft\");";
      Act "composer.draft.textarea.set_text_clearing_elements(\"\");";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Check "assert!(composer.draft.textarea.is_empty());";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(history_up, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"first\");" ]

(* src/bottom_pane/chat_composer.rs:11247 *)
let history_navigation_from_start_of_bang_command_recalls_older_entry () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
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
      Setup "type_chars_humanlike(&mut composer, &['!', 'g', 'i', 't']);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::Submitted { .. }));";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.current_text(), \"!git\");";
      Act "composer.draft.textarea.set_cursor( 0);";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.current_text(), \"first\");" ]

(* src/bottom_pane/chat_composer.rs:11283 *)
let vim_normal_history_navigation_from_start_of_bang_command_recalls_older_entry () =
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
      Setup "type_chars_humanlike(&mut composer, &['!', 'g', 'i', 't']);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::Submitted { .. }));";
      Act "composer.set_vim_enabled( true);";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.current_text(), \"!git\");";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"git\".len() - \
      1);";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.current_text(), \"first\");";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"first\".len() - \
      1);" ]

let all_scenarios =
  [ remapped_history_search_does_not_fall_back_to_ctrl_r ();
    tab_queues_leading_space_slash_as_plain_text_while_task_running ();
    tab_queues_bang_shell_prompts_while_task_running_without_execution ();
    assert_queued_bang_input ();
    slash_tab_completion_wins_over_queueing_while_task_running ();
    slash_key_completes_selected_slash_command_as_text ();
    slash_tab_then_enter_dispatches_builtin_command ();
    slash_command_elementizes_on_space ();
    slash_command_elementizes_only_known_commands ();
    slash_command_element_removed_when_not_at_start ();
    tab_submits_when_no_task_running ();
    tab_does_not_submit_for_bang_shell_command ();
    bang_commands_submit_literal_completion_tokens ();
    slash_mention_dispatches_command_and_inserts_at ();
    slash_plan_args_preserve_text_elements ();
    file_completion_preserves_large_paste_placeholder_elements ();
    complete_file ();
    legacy_file_completion_ignores_shell_variable_to_the_right ();
    unified_popup_preserves_empty_at_before_existing_text ();
    adjacent_file_completion_inserts_leading_separator ();
    adjacent_image_completion_inserts_leading_separator ();
    file_completion_preserves_separator_before_existing_suffix ();
    file_completion_preserves_separator_before_sigiled_suffix ();
    file_completion_inserts_separator_before_line_break ();
    file_completion_for_sigil_path_does_not_reopen_popup ();
    file_completion_does_not_dismiss_identical_next_token ();
    dismissed_file_popup_tracks_token_across_prefix_edits ();
    dismissed_file_popup_ignores_token_substrings_in_leading_paste ();
    test_multiple_pastes_submission ();
    test_placeholder_deletion ();
    deleting_duplicate_length_pastes_removes_only_target ();
    large_paste_numbering_continues_with_same_length_placeholder ();
    large_paste_numbering_reuses_after_all_deleted ();
    test_partial_placeholder_deletion ();
    attach_image_and_submit_includes_local_image_paths ();
    submit_captures_recent_mention_bindings_before_clearing_textarea ();
    history_navigation_restores_remote_and_local_image_attachments ();
    history_navigation_restores_remote_only_submissions ();
    history_navigation_leaves_cursor_at_end_of_line ();
    vim_normal_operator_pending_consumes_submit_key ();
    remapped_editor_history_navigation_does_not_fall_back_to_up ();
    remapping_in_vim_normal_mode_preserves_mode_and_history_navigation ();
    assert_remapped_history_navigation ();
    history_navigation_from_start_of_bang_command_recalls_older_entry ();
    vim_normal_history_navigation_from_start_of_bang_command_recalls_older_entry () ]

(* ---- executable semantic pins ---- *)
(* Slash queueing/parsing (chat_composer.rs queue and
   slash tests): review/plan queue during a task, a
   leading-space slash is plain text, bare slash with
   args parses name plus trimmed args. *)
let composer_queue_slash_pin =
  let module S = Codex_slash in
  (match S.of_string "review" with
   | Some c -> S.queues_during_task c
   | None -> false)
  && (match S.of_string "plan" with
      | Some c -> S.queues_during_task c
      | None -> false)
  && S.parse_input " /review" = S.Not_a_command
  && (match S.parse_input "/plan ship it" with
      | S.With_args (c, args) -> c.S.command = "plan" && args = "ship it"
      | _ -> false)
  && (match S.parse_input "/definitely-not-a-command" with
      | S.Unknown name -> name = "definitely-not-a-command"
      | _ -> false)
