(* Composer slash-argument, slash-input, snapshot and sparkle checks: body transcription.
   Upstream:
   src/bottom_pane/chat_composer/slash_argument_tests.rs (18),
   src/bottom_pane/chat_composer/slash_input.rs (20),
   src/bottom_pane/chat_composer/snapshot_tests.rs (5),
   src/bottom_pane/chat_composer/sparkle_tests.rs (19) at 52baeae
   (62 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   inputs, keys, widths, snapshot names and asserted
   text/styles follow upstream; executable semantic pins
   for the pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty shapes
   registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/bottom_pane/chat_composer/slash_argument_tests.rs ---- *)

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:12 *)
let slash_argument_completion_and_dismissal () =
  scenario
    [ Setup "let (mut composer, _rx) = \
      super::super::tests::new_test_composer();";
      Act "composer.set_disable_paste_burst(/*disabled*/ true);";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/raw\");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 4);";
      Act "composer.sync_popups();";
      Act "composer.handle_key_event(KeyCode::Tab.into());";
      Check "assert_eq!(composer.draft.textarea.text(), \"/raw \");";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::Argument(_)));";
      Setup "let mut terminal = Terminal::new(TestBackend::new(/*width*/ 8, \
      /*height*/ 2)).unwrap();";
      Act "terminal .draw(|frame| { let ActivePopup::Argument(popup) = \
      &composer.popups.active else { unreachable!() }; \
      popup.render_ref(frame.area(), frame.buffer_mut()); }) .unwrap();";
      Snapshot "insta::assert_snapshot!(\"slash_argument_popup\", \
      terminal.backend());";
      Act "composer.handle_key_event(KeyCode::Down.into());";
      Act "composer.handle_key_event(KeyCode::Tab.into());";
      Check "assert_eq!(composer.draft.textarea.text(), \"/raw off\");";
      Check "assert!(!composer.popup_active());";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/raw o\");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 6);";
      Act "composer.sync_popups();";
      Act "composer.handle_key_event(KeyCode::Esc.into());";
      Act "composer.sync_popups();";
      Check "assert!(!composer.popup_active());";
      Act "composer.handle_key_event(KeyCode::Char('n').into());";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::Argument(_)));" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:49 *)
let removing_the_recalled_slash_enables_the_exposed_command () =
  scenario
    [ Setup "let (mut composer, _rx) = \
      super::super::tests::new_test_composer();";
      Setup "let text = \"";
      Act "composer.set_text_content_with_command_prefix( text.into(), \
      Vec::new(), Vec::new(), Vec::new(), \
      CommandPrefixHandling::for_recall(text, /*literal*/ true), );";
      Act "composer.handle_key_event(KeyCode::Delete.into());";
      Act "composer.handle_key_event(KeyCode::End.into());";
      Check "assert_eq!( composer.handle_key_event(KeyCode::Enter.into()).0, \
      InputResult::CommandWithArgs(SlashCommand::Raw, \"off\".to_owned(), \
      Vec::new()) );" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:68 *)
let slash_argument_completion_preserves_tail_and_enter_submits_literal () =
  scenario
    [ Setup "let (mut composer, _rx) = \
      super::super::tests::new_test_composer();";
      Act "composer .draft .textarea .set_text_clearing_elements(\"/mcp loX \
      server\\nmore\");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 7);";
      Act "composer.sync_popups();";
      Act "composer.handle_key_event(KeyCode::Tab.into());";
      Check "assert_eq!(composer.draft.textarea.text(), \"/mcp login \
      server\\nmore\");";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/raw o\");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 6);";
      Act "composer.sync_popups();";
      Check "assert_eq!( composer.handle_key_event(KeyCode::Enter.into()).0, \
      InputResult::CommandWithArgs(SlashCommand::Raw, \"o\".to_owned(), \
      Vec::new()) );" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:89 *)
let slash_mcp_login_opens_before_names_arrive () =
  scenario
    [ Setup "let (mut composer, mut rx) = \
      super::super::tests::new_test_composer();";
      Act "composer.set_disable_paste_burst(/*disabled*/ true);";
      Act "for draft in [\"/mc\", \"/mcp\", \"/mcp \", \"/mcp l\", \"/mcp \
      login\"] { set_named_draft(&mut composer, draft, draft.len()); \
      assert!(composer.popup_active(), \"{draft}\"); }";
      Check "assert!(rx.try_recv().is_err());";
      Act "composer.set_task_running(/*running*/ true);";
      Setup "let tab = KeyCode::Tab.into();";
      Setup "let render = |composer: &ChatComposer| { let width = 40; let \
      mut terminal = Terminal::new(TestBackend::new(width, \
      composer.desired_height(width))).unwrap(); terminal .draw(|f| \
      composer.render(f.area(), f.buffer_mut())) .unwrap(); termina ... }";
      Act "composer.handle_key_event(KeyCode::Char(' ').into());";
      Setup "let AppEvent::FetchMcpServerNames { request_id, .. }";
      Act "= rx.try_recv().unwrap() else { panic!(\"expected server \
      lookup\"); }";
      Check "assert_eq!(composer.handle_key_event(tab).0, \
      InputResult::None);";
      Setup "let loading = render(&composer);";
      Act "for ch in \"sam\".chars() { \
      composer.handle_key_event(KeyCode::Char(ch).into()); }";
      Check "assert!(rx.try_recv().is_err());";
      Setup "let names = [\"other\", \"sample-db\", \
      \"sample-files\"].map(String::from);";
      Act "composer.on_mcp_server_names(request_id, Some(names.into()));";
      Act "composer.handle_key_event(KeyCode::Down.into());";
      Setup "let selected = render(&composer);";
      Check "assert_eq!(composer.handle_key_event(tab).0, \
      InputResult::None);";
      Check "assert_eq!(composer.current_text(), \"/mcp login \
      sample-files\");";
      Check "assert!(!composer.popup_active());";
      Setup "let draft = \"/mcp login samX\\nimportant\";";
      Act "set_named_draft(&mut composer, draft, \"/mcp login \
      samX\\n\".len());";
      Setup "let AppEvent::FetchMcpServerNames { request_id, .. }";
      Act "= rx.try_recv().unwrap() else { panic!(\"expected server \
      lookup\"); }";
      Act "composer.on_mcp_server_names(request_id, \
      Some(vec![\"sample-files\".into()]));";
      Check "assert_eq!(composer.handle_key_event(tab).0, \
      InputResult::None);";
      Check "assert_eq!(composer.current_text(), draft);";
      Act "set_named_draft(&mut composer, draft, \"/mcp login sam\".len());";
      Check "assert_eq!(composer.handle_key_event(tab).0, \
      InputResult::None);";
      Check "assert_eq!( composer.current_text(), \"/mcp login \
      sample-files\\nimportant\" );";
      Setup "let completed = render(&composer);";
      Snapshot "insta::assert_snapshot!( \"mcp_server_picker\", \
      format!(\"{loading}\\n{selected}\\n{completed}\") );" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:148 *)
let slash_mcp_login_empty_and_stale_results_do_not_dismiss_or_reopen_picker () =
  scenario
    [ Setup "let tab = KeyCode::Tab.into();";
      Act "for names in [None, Some(vec![]), Some(vec![\"other\".into()])] { \
      let (mut composer, mut rx) = super::super::tests::new_test_composer(); \
      composer.set_task_running(/*running*/ true); let draft = \"\\n/mcp \
      login sam\"; set_named_draft(&mut comp ... }";
      Setup "let (mut composer, _rx) = \
      super::super::tests::new_test_composer();";
      Setup "let draft = \"/mcp verbose \";";
      Act "set_named_draft(&mut composer, draft, draft.len());";
      Check "assert_eq!( composer.handle_key_event(tab).0, \
      InputResult::CommandWithArgs(SlashCommand::Mcp, \"verbose\".into(), \
      Vec::new()) );" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:178 *)
let slash_mcp_login_scope_change_rejects_old_names_and_preserves_settings () =
  scenario
    [ Setup "let (mut composer, mut rx) = \
      super::super::tests::new_test_composer();";
      Setup "let empty = \"/mcp LOGIN --environment=env-b\";";
      Act "set_named_draft(&mut composer, empty, \"/mcp LOGIN \".len());";
      Setup "let mut request = || match rx.try_recv().unwrap() { \
      AppEvent::FetchMcpServerNames { request_id, environment_id, } if \
      environment_id.as_deref() == Some(\"env-b\") => request_id, _ => \
      panic!(\"expected scoped server lookup\"), }";
      Setup "let old = request();";
      Act "composer.invalidate_mcp_server_names();";
      Setup "let draft = \"/mcp LOGIN 'Team --ops' --environment=env-b\";";
      Act "set_named_draft(&mut composer, draft, \"/mcp LOGIN \
      'Team\".len());";
      Act "composer.on_mcp_server_names(old, Some(vec![\"Team \
      stale\".into()]));";
      Act "composer.handle_key_event(KeyCode::Tab.into());";
      Check "assert_eq!(composer.current_text(), draft);";
      Act "composer.on_mcp_server_names(request(), Some(vec![\"Team \
      notes\".into()]));";
      Act "composer.handle_key_event(KeyCode::Tab.into());";
      Check "assert_eq!(composer.current_text(), draft.replace(\"--ops\", \
      \"notes\"));";
      Setup "let draft = \"/mcp login --environment env-b -- -\";";
      Act "set_named_draft(&mut composer, draft, draft.len());";
      Act "composer.on_mcp_server_names(request(), \
      Some(vec![\"-sample\".into()]));";
      Act "composer.handle_key_event(KeyCode::Tab.into());";
      Check "assert_eq!(composer.current_text(), \
      format!(\"{draft}sample\"));";
      Setup "let draft = \"/mcp login Team\\nnotes --environment=env-b\";";
      Act "set_named_draft(&mut composer, draft, \"/mcp login \
      Team\\nn\".len());";
      Act "composer.on_mcp_server_names(request(), Some(vec![\"Team \
      notes\".into()]));";
      Check "assert_eq!( composer.handle_key_event(KeyCode::Tab.into()).0, \
      InputResult::None );";
      Check "assert_eq!(composer.current_text(), draft);";
      Setup "let draft = \"/mcp login srv --enX=dev\";";
      Act "set_named_draft(&mut composer, draft, draft.find('X').unwrap());";
      Act "composer.handle_key_event(KeyCode::Tab.into());";
      Check "assert_eq!(composer.current_text(), \"/mcp login srv \
      --environment=dev\");" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:219 *)
let slash_argument_popup_gives_modified_down_to_submit_binding () =
  scenario
    [ Setup "let (mut composer, _rx) = \
      super::super::tests::new_test_composer();";
      Setup "let submit = KeyEvent::new(KeyCode::Down, KeyModifiers::CONTROL \
      | KeyModifiers::ALT);";
      Act "composer.keymap.composer.submit = \
      vec![crate::key_hint::KeyBinding::from_event(submit)];";
      Act "composer .draft .textarea .set_text_clearing_elements(\"/raw \
      off\");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 8);";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::Argument(_)));";
      Check "assert_eq!( composer.handle_key_event(submit).0, \
      InputResult::CommandWithArgs(SlashCommand::Raw, \"off\".to_owned(), \
      Vec::new()) );" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:238 *)
let slash_argument_respects_catalog_and_unavailable_thread () =
  scenario
    [ Setup "let (mut composer, _rx) = \
      super::super::tests::new_test_composer();";
      Act "composer .draft .textarea .set_text_clearing_elements(\"/usage \
      \");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 7);";
      Act "composer.sync_popups();";
      Check "assert!(!composer.popup_active());";
      Act "composer.set_side_conversation_active(/*active*/ true);";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/mcp \");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 5);";
      Act "composer.sync_popups();";
      Check "assert!(!composer.popup_active());";
      Act "composer.set_side_conversation_active(/*active*/ false);";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/raw\");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 4);";
      Act "composer.sync_popups();";
      Setup "let mode = \
      super::super::reconnect::RestrictedInputMode::UnavailableThread;";
      Act "composer.handle_restricted_key(KeyCode::Tab.into(), mode);";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::Argument(_)));";
      Act "composer.sync_popups();";
      Act "composer.handle_restricted_key(KeyCode::Tab.into(), mode);";
      Check "assert_eq!(composer.draft.textarea.text(), \"/raw on\");" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:266 *)
let set_named_draft () =
  scenario
    [ Act "composer.draft.textarea.set_text_clearing_elements(text);";
      Act "composer.draft.textarea.set_cursor(/*pos*/ cursor);";
      Act "composer.sync_popups();" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:273 *)
let named_settings_complete_names_and_both_value_forms () =
  scenario
    [ Setup "let (mut composer, _rx) = \
      super::super::tests::new_test_composer();";
      Act "for (draft, expected) in [ ( \"/permissions p --reviewer=a\", \
      \"/permissions p --reviewer=auto_review\", ), ( \"/permissions p \
      --reviewer a\", \"/permissions p --reviewer auto_review\", ), \
      (\"/statusline model --no-c\", \"/statusline model --no-col ... }" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:298 *)
let named_setting_completion_preserves_tail_and_respects_shell_context () =
  scenario
    [ Setup "let (mut composer, _rx) = \
      super::super::tests::new_test_composer();";
      Setup "let draft = \"/mcp login --enX=\\\"foo bar\\\" srv\";";
      Act "set_named_draft(&mut composer, draft, \"/mcp login \
      --en\".len());";
      Act "composer.handle_key_event(KeyCode::Tab.into());";
      Check "assert_eq!( composer.draft.textarea.text(), \"/mcp login \
      --environment=\\\"foo bar\\\" srv\" );";
      Act "composer .model_speeds .insert(Some(\"other\".into()), \
      vec![\"Fast lane\".into()]);";
      Act "set_named_draft( &mut composer, \"/model --speed=f\\u{a0}x \
      --reasoning high other\", \"/model --speed=f\".len(), );";
      Act "composer.handle_key_event(KeyCode::Tab.into());";
      Check "assert_eq!( \
      shlex::split(composer.draft.textarea.text()).unwrap(), [ \"/model\", \
      \"--speed=Fast lane\", \"--reasoning\", \"high\", \"other\" ] );";
      Setup "let cursor = \"/model --spe\".len();";
      Act "set_named_draft(&mut composer, \"/model --spe --reasoning=high\", \
      cursor);";
      Act "for (draft, cursor) in [ (\"/model --spe --speed=flex\", cursor), \
      (\"/model --speed flex\", \"/model --speed \".len()), (\"/model \
      --speed= flex\", \"/model --speed=\".len()), (\"/model --speed # \
      comment\\nflex\", \"/model --speed \".len()), (\"/title -- ... }";
      Setup "let draft = \"/model --spe --rea\";";
      Act "set_named_draft(&mut composer, draft, cursor);";
      Act "composer.handle_key_event(KeyCode::Esc.into());";
      Act "set_named_draft(&mut composer, draft, /*cursor*/ draft.len());";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::Argument(_)));";
      Act "for draft in [ \"/raw\\no\", \"/model --speed=flex\\n--spe\", \
      \"/model -- --spe\", \"/model 'quoted --spe\", \"/model escaped\\\\ \
      --spe\", \"/model --speed=flex --speed=s\", \"/model --speed=flex \
      --speed s\", \"/statusline --colors --no-c\", \"/mcp verbose - ... }";
      Act "set_named_draft( &mut composer, \"/statusline -- model\", \
      \"/statusline --\".len(), );";
      Check "assert_eq!( composer.handle_key_event(KeyCode::Tab.into()).0, \
      InputResult::CommandWithArgs(SlashCommand::Statusline, \"-- \
      model\".to_owned(), Vec::new()) );" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:376 *)
let named_setting_popup_snapshot () =
  scenario
    [ Setup "let (mut composer, _rx) = \
      super::super::tests::new_test_composer();";
      Setup "let draft = \"/model --\";";
      Act "set_named_draft(&mut composer, draft, /*cursor*/ draft.len());";
      Setup "let mut terminal = Terminal::new(TestBackend::new(/*width*/ 16, \
      /*height*/ 2)).unwrap();";
      Act "terminal .draw(|frame| { let ActivePopup::Argument(popup) = \
      &composer.popups.active else { unreachable!() }; \
      popup.render_ref(frame.area(), frame.buffer_mut()); }) .unwrap();";
      Snapshot "insta::assert_snapshot!(\"named_setting_popup\", \
      terminal.backend());" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:393 *)
let slash_argument_acceptance_revalidates_the_draft () =
  scenario
    [ Setup "let (mut composer, _rx) = \
      super::super::tests::new_test_composer();";
      Act "composer.set_disable_paste_burst(/*disabled*/ true);";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/raw \");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 5);";
      Act "composer.sync_popups();";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/ide \");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 5);";
      Act "composer.handle_slash_argument_key(KeyCode::Tab.into());";
      Check "assert_eq!(composer.draft.textarea.text(), \"/ide \");";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/raw \");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 5);";
      Act "composer.sync_popups();";
      Setup "let mode = \
      super::super::reconnect::RestrictedInputMode::UnavailableThread;";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Enter.into(), mode), \
      InputResult::Command(SlashCommand::Raw) );";
      Act "composer.handle_restricted_key(KeyCode::Tab.into(), mode);";
      Check "assert_eq!(composer.draft.textarea.text(), \"\");";
      Check "assert!(!composer.popup_active());" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:420 *)
let slash_argument_revalidates_restricted_mode_before_acceptance_and_redraw () =
  scenario
    [ Setup "let (mut composer, _rx) = \
      super::super::tests::new_test_composer();";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/mcp \");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 5);";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::Argument(_)));";
      Setup "let mode = RestrictedInputMode::UnavailableThread;";
      Act "composer.handle_restricted_key(KeyCode::Tab.into(), mode);";
      Check "assert_eq!(composer.draft.textarea.text(), \"/mcp \");";
      Act "composer.sync_popups();";
      Check "assert!(!composer.popup_active());";
      Act "composer.handle_restricted_key(KeyCode::Tab.into(), mode);";
      Check "assert_eq!(composer.draft.textarea.text(), \"/mcp \");" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:437 *)
let slash_argument_respects_parent_owned_policy_before_acceptance () =
  scenario
    [ Setup "let (mut composer, _rx) = \
      super::super::tests::new_test_composer();";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/raw \");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 5);";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::Argument(_)));";
      Act "composer.set_parent_owned_thread();";
      Act "composer.sync_popups();";
      Check "assert!(!composer.popup_active());";
      Check "assert_eq!( composer.handle_key_event(KeyCode::Tab.into()).0, \
      InputResult::Command(SlashCommand::Raw) );";
      Check "assert_eq!(composer.draft.textarea.text(), \"\");" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:456 *)
let slash_argument_restricted_completion_retains_single_line_recovery_semantics () =
  scenario
    [ Setup "let (mut composer, _rx) = \
      super::super::tests::new_test_composer();";
      Act "composer .draft .textarea .set_text_clearing_elements(\"/raw \
      o\\nmore\");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 6);";
      Act "composer.sync_popups();";
      Act "composer.handle_restricted_key(KeyCode::Tab.into(), \
      RestrictedInputMode::UnavailableThread);";
      Act "composer.sync_popups();";
      Check "assert!(!composer.popup_active());";
      Check "assert_eq!(composer.draft.textarea.text(), \"/raw o\\nmore\");" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:471 *)
let parent_owned_unavailable_thread_retains_argument_recovery () =
  scenario
    [ Setup "let (mut composer, _rx) = \
      super::super::tests::new_test_composer();";
      Act "composer.set_parent_owned_thread();";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/raw \");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 5);";
      Act "composer.sync_popups();";
      Check "assert!(!composer.popup_active());";
      Setup "let mode = RestrictedInputMode::UnavailableThread;";
      Act "composer.handle_restricted_key(KeyCode::Null.into(), mode);";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::Argument(_)));";
      Act "composer.handle_restricted_key(KeyCode::Tab.into(), mode);";
      Check "assert_eq!(composer.draft.textarea.text(), \"/raw on\");";
      Check "assert_eq!( \
      composer.handle_restricted_key(KeyCode::Enter.into(), mode), \
      InputResult::CommandWithArgs(SlashCommand::Raw, \"on\".to_owned(), \
      Vec::new()) );" ]

(* src/bottom_pane/chat_composer/slash_argument_tests.rs:492 *)
let slash_tab_completion_moves_cursor_to_end () =
  scenario
    [ Setup "let (mut composer, _rx) = \
      super::super::tests::new_test_composer();";
      Act "super::super::tests::type_chars_humanlike(&mut composer, &['/', \
      'c']);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Tab, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"/compact \");";
      Check "assert_eq!( composer.draft.textarea.cursor(), \
      composer.draft.textarea.text().len() );" ]

(* ---- src/bottom_pane/chat_composer/slash_input.rs ---- *)

(* src/bottom_pane/chat_composer/slash_input.rs:791 *)
let test_composer () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Act "ChatComposer::new( /*has_input_focus*/ true, \
      AppEventSender::new(tx), /*enhanced_keys_supported*/ false, \"Ask \
      Codex to do anything\".to_string(), /*disable_paste_burst*/ false, )" ]

(* src/bottom_pane/chat_composer/slash_input.rs:808 *)
let composer_with_text_at_cursor () =
  scenario
    [ Setup "let mut composer = test_composer();";
      Act "composer.draft.textarea.set_text_clearing_elements(text);";
      Act "composer.draft.textarea.set_cursor(cursor);";
      Act "composer.sync_popups();";
      Act "composer" ]

(* src/bottom_pane/chat_composer/slash_input.rs:816 *)
let composer_with_draft_tail () =
  scenario
    [ Act "composer_with_text_at_cursor(&format!(\"{prefix}{draft}\"), \
      prefix.len())" ]

(* src/bottom_pane/chat_composer/slash_input.rs:821 *)
let shutdown_prefix_requires_completion_before_submission () =
  scenario
    [ Setup "let mut composer = composer_with_text_at_cursor(\"/q\", \
      \"/q\".len());";
      Check "assert_eq!(press(&mut composer, KeyCode::Enter), \
      InputResult::None);";
      Check "assert_eq!(composer.current_text(), \"/q\");";
      Check "assert_eq!(press(&mut composer, KeyCode::Tab), \
      InputResult::None);";
      Snapshot "insta::assert_snapshot!(format!(\"{:?}\", \
      composer.current_text()), @r#\"\"/quit \"\"#);";
      Check "assert_eq!( press(&mut composer, KeyCode::Tab), \
      InputResult::Command(SlashCommand::Quit) );" ]

(* src/bottom_pane/chat_composer/slash_input.rs:835 *)
let second_tab_queues_completed_shutdown_command_while_running () =
  scenario
    [ Setup "let mut composer = composer_with_text_at_cursor(\"/q\", \
      \"/q\".len());";
      Act "composer.set_task_running(/*running*/ true);";
      Check "assert_eq!(press(&mut composer, KeyCode::Enter), \
      InputResult::None);";
      Check "assert_eq!(composer.current_text(), \"/q\");";
      Check "assert_eq!(press(&mut composer, KeyCode::Tab), \
      InputResult::None);";
      Check "assert_eq!(composer.current_text(), \"/quit \");";
      Setup "let result = press(&mut composer, KeyCode::Tab);";
      Setup "let InputResult::Queued { text, action, .. }";
      Act "= result else { panic!(\"expected /quit to queue, got \
      {result:?}\"); }";
      Check "assert_eq!(text, \"/quit\");";
      Check "assert_eq!(action, QueuedInputAction::ParseSlash);";
      Check "assert!(composer.current_text().is_empty());" ]

(* src/bottom_pane/chat_composer/slash_input.rs:853 *)
let shutdown_completion_consumes_existing_trailing_space () =
  scenario
    [ Setup "let mut composer = composer_with_draft_tail(\"/q\", \" \");";
      Check "assert_eq!(press(&mut composer, KeyCode::Tab), \
      InputResult::None);";
      Check "assert_eq!(composer.current_text(), \"/quit \");";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"/quit \
      \".len());";
      Check "assert_eq!( press(&mut composer, KeyCode::Tab), \
      InputResult::Command(SlashCommand::Quit) );" ]

(* src/bottom_pane/chat_composer/slash_input.rs:865 *)
let tab_queues_exact_shutdown_before_trailing_space () =
  scenario
    [ Setup "let mut composer = composer_with_draft_tail(\"/quit\", \" \");";
      Act "composer.set_task_running(/*running*/ true);";
      Setup "let result = press(&mut composer, KeyCode::Tab);";
      Setup "let InputResult::Queued { text, action, .. }";
      Act "= result else { panic!(\"expected /quit to queue, got \
      {result:?}\"); }";
      Check "assert_eq!(text, \"/quit\");";
      Check "assert_eq!(action, QueuedInputAction::ParseSlash);" ]

(* src/bottom_pane/chat_composer/slash_input.rs:877 *)
let shutdown_tab_completes_explicit_selection () =
  scenario
    [ Setup "let mut composer = composer_with_text_at_cursor(\"/q\", \
      \"/q\".len());";
      Check "assert_eq!(press(&mut composer, KeyCode::Down), \
      InputResult::None);";
      Check "assert_eq!(press(&mut composer, KeyCode::Tab), \
      InputResult::None);";
      Check "assert_eq!(composer.current_text(), \"/quit \");";
      Check "assert_eq!( press(&mut composer, KeyCode::Enter), \
      InputResult::Command(SlashCommand::Quit) );" ]

(* src/bottom_pane/chat_composer/slash_input.rs:889 *)
let shutdown_tab_preserves_text_after_the_cursor () =
  scenario
    [ Setup "let mut composer = composer_with_draft_tail(\"/q\", \" \
      draft\\nsecond line\");";
      Check "assert_eq!(press(&mut composer, KeyCode::Tab), \
      InputResult::None);";
      Check "assert_eq!(composer.current_text(), \"/quit draft\\nsecond \
      line\");";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"/quit\".len());";
      Check "assert_eq!(press(&mut composer, KeyCode::Enter), \
      InputResult::None);";
      Check "assert_eq!(composer.current_text(), \"/quit draft\\nsecond \
      line\");";
      Setup "let mut composer = composer_with_text_at_cursor(\"/question\", \
      \"/q\".len());";
      Check "assert_eq!(press(&mut composer, KeyCode::Tab), \
      InputResult::None);";
      Check "assert_eq!(composer.current_text(), \"/question\");" ]

(* src/bottom_pane/chat_composer/slash_input.rs:903 *)
let unavailable_side_conversation_command_still_opens_popup () =
  scenario
    [ Setup "let mut composer = test_composer();";
      Act "composer.set_side_conversation_active(/*active*/ true);";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/comp\");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 5);";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::Command(_)));" ]

(* src/bottom_pane/chat_composer/slash_input.rs:914 *)
let side_conversation_tab_completes_available_match_after_unavailable_rows () =
  scenario
    [ Setup "let mut composer = test_composer();";
      Act "composer.set_side_conversation_active(/*active*/ true);";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/a\");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 2);";
      Act "composer.sync_popups();";
      Check "assert_eq!(press(&mut composer, KeyCode::Tab), \
      InputResult::None);";
      Check "assert_eq!(composer.draft.textarea.text(), \"/archive \");" ]

(* src/bottom_pane/chat_composer/slash_input.rs:926 *)
let side_conversation_tab_does_not_queue_unavailable_match_while_task_running () =
  scenario
    [ Setup "let mut composer = test_composer();";
      Act "composer.set_side_conversation_active(/*active*/ true);";
      Act "composer.set_task_running(/*running*/ true);";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/comp\");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 5);";
      Act "composer.sync_popups();";
      Check "assert_eq!(press(&mut composer, KeyCode::Tab), \
      InputResult::None);";
      Check "assert_eq!(composer.draft.textarea.text(), \"/comp\");" ]

(* src/bottom_pane/chat_composer/slash_input.rs:939 *)
let side_conversation_tab_queues_exact_available_match_while_task_running () =
  scenario
    [ Setup "let mut composer = test_composer();";
      Act "composer.set_side_conversation_active(/*active*/ true);";
      Act "composer.set_task_running(/*running*/ true);";
      Act "composer .draft .textarea \
      .set_text_clearing_elements(\"/agents\");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 7);";
      Act "composer.sync_popups();";
      Check "assert_eq!( press(&mut composer, KeyCode::Tab), \
      InputResult::Queued { text: \"/agents\".to_string(), text_elements: \
      Vec::new(), action: QueuedInputAction::ParseSlash, pending_pastes: \
      Vec::new(), } );";
      Check "assert!(composer.draft.textarea.is_empty());" ]

(* src/bottom_pane/chat_composer/slash_input.rs:963 *)
let side_conversation_slash_is_inserted_after_unavailable_match () =
  scenario
    [ Setup "let mut composer = test_composer();";
      Act "composer.set_side_conversation_active(/*active*/ true);";
      Act "composer.set_disable_paste_burst(/*disabled*/ true);";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/new\");";
      Act "composer.draft.textarea.set_cursor(/*pos*/ 4);";
      Act "composer.sync_popups();";
      Check "assert_eq!(press(&mut composer, KeyCode::Char('/')), \
      InputResult::None);";
      Check "assert_eq!(composer.draft.textarea.text(), \"/new/\");" ]

(* src/bottom_pane/chat_composer/slash_input.rs:976 *)
let esc_dismisses_slash_popup_while_idle () =
  scenario
    [ Setup "let mut composer = composer_with_text_at_cursor(\"/rev\", \
      \"/rev\".len());";
      Check "assert!(composer.popup_active());";
      Check "assert_eq!(press(&mut composer, KeyCode::Esc), \
      InputResult::None);";
      Check "assert!(!composer.popup_active());";
      Check "assert_eq!(composer.draft.textarea.text(), \"/rev\");" ]

(* src/bottom_pane/chat_composer/slash_input.rs:987 *)
let slash_completion_preserves_existing_draft_tail_for_inline_arg_commands () =
  scenario
    [ Setup "let draft = \"view the diff\";";
      Setup "let expected_text = \"/review view the diff\";";
      Setup "let mut composer = composer_with_draft_tail(\"/re\", draft);";
      Check "assert_eq!(press(&mut composer, KeyCode::Tab), \
      InputResult::None);";
      Check "assert_eq!(composer.draft.textarea.text(), expected_text);";
      Check "assert_eq!(composer.draft.textarea.cursor(), \
      expected_text.len());";
      Setup "let mut composer = composer_with_draft_tail(\"/re\", draft);";
      Check "assert_eq!( press(&mut composer, KeyCode::Enter), \
      InputResult::CommandWithArgs(SlashCommand::Review, draft.to_string(), \
      Vec::new()) );";
      Check "assert_eq!(composer.draft.textarea.text(), expected_text);" ]

(* src/bottom_pane/chat_composer/slash_input.rs:1005 *)
let persistent_menu_selection_dispatches_existing_goal_controls () =
  scenario
    [ Act "for (text, cursor) in [(\"/goal pause\", 0), (\"/goal pause\", \
      3), (\"/GOAL pause\", 5)] { let mut composer = \
      composer_with_text_at_cursor(text, cursor); \
      composer.set_goal_command_enabled(/*enabled*/ true); \
      composer.set_persistent_command_desc ... }" ]

(* src/bottom_pane/chat_composer/slash_input.rs:1018 *)
let persistent_menu_selection_keeps_the_draft_for_the_next_turn () =
  scenario
    [ Act "for (text, cursor, command) in [ (\"/pers/clear\", 5, \
      SlashCommand::Persistent), (\"/go /clear\", 3, SlashCommand::Goal), \
      (\"/goal /clear\", 3, SlashCommand::Goal), (\"/GOAL /clear\", 3, \
      SlashCommand::Goal), (\"/persistent /clear\", 5, SlashComman ... }" ]

(* src/bottom_pane/chat_composer/slash_input.rs:1047 *)
let slash_completion_does_not_preserve_existing_draft_tail_for_other_commands () =
  scenario
    [ Setup "let mut composer = composer_with_draft_tail( \"/sta\", \
      \"preserve this draft only for opted-in slash commands\", );";
      Check "assert_eq!(press(&mut composer, KeyCode::Tab), \
      InputResult::None);";
      Check "assert_eq!(composer.draft.textarea.text(), \"/status \");";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"/status \
      \".len());" ]

(* src/bottom_pane/chat_composer/slash_input.rs:1059 *)
let slash_completion_does_not_turn_command_suffix_into_args () =
  scenario
    [ Setup "let mut composer = composer_with_text_at_cursor(\"/review\", \
      \"/re\".len());";
      Check "assert_eq!(press(&mut composer, KeyCode::Tab), \
      InputResult::None);";
      Check "assert_eq!(composer.draft.textarea.text(), \"/review \");";
      Setup "let mut composer = composer_with_text_at_cursor(\"/review\", \
      \"/re\".len());";
      Check "assert_eq!( press(&mut composer, KeyCode::Enter), \
      InputResult::Command(SlashCommand::Review) );";
      Check "assert_eq!(composer.draft.textarea.text(), \"/review \");" ]

(* ---- src/bottom_pane/chat_composer/snapshot_tests.rs ---- *)

(* src/bottom_pane/chat_composer/snapshot_tests.rs:21 *)
let painted_draft_preserves_text_cursor_and_element_styles () =
  scenario
    [ Setup "use crate::terminal_palette::with_test_default_colors;";
      Setup "use crate::terminal_probe::DefaultColors;";
      Setup "use ratatui::style::Color;";
      Act "for colors in [ DefaultColors { fg: (30, 30, 30), bg: (255, 255, \
      255), }, DefaultColors { fg: (238, 238, 238), bg: (16, 16, 16), }, ] { \
      with_test_default_colors(colors, || { let (mut composer, _rx) = \
      new_test_composer(); composer.insert_ ... }" ]

(* src/bottom_pane/chat_composer/snapshot_tests.rs:81 *)
let typing_preview_matches_settled_row_and_cursor_without_changing_draft () =
  scenario
    [ Setup "let paint = |composer: &super::ChatComposer, width| { let area \
      = Rect::new( /*x*/ 0, /*y*/ 0, width, composer.desired_height(width), \
      ); let mut buf = Buffer::empty(area); composer.render(area, &mut buf); \
      (buf, composer.cursor_pos(area)) }";
      Act "for (text, cursor, width, expected_preview) in [ (\"ab cd\", 2, \
      20, true), (\"https: (\"https: (\"https: (\"ab https: ( \"first \
      line\\nalpha beta gamma 界\", \"first line\\nalpha beta gamma \
      界\".len(), 15, true, ), (\"abcdefg\", 7, 11, false), (\"abad \", ... \
      }" ]

(* src/bottom_pane/chat_composer/snapshot_tests.rs:133 *)
let plugin_mention_uses_display_name_for_opaque_id () =
  scenario
    [ Act "snapshot_composer_state_with_width( \
      \"plugin_mention_uses_display_name_for_opaque_id\", /*width*/ 100, \
      /*enhanced_keys_supported*/ false, |composer| { let plugin_name = \
      \"app-6a6b12e06c5c8191ac5d5252fa5f92c8\"; \
      composer.set_mentions_v2_enabl ... }" ]

(* src/bottom_pane/chat_composer/snapshot_tests.rs:161 *)
let shortcut_footer_displays_configured_chords () =
  scenario
    [ Setup "use codex_config::types::KeybindingSpec;";
      Setup "use codex_config::types::KeybindingsSpec;";
      Setup "use codex_config::types::TuiKeymap;";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.global.open_external_editor = \
      Some(KeybindingsSpec::One(KeybindingSpec( \"ctrl-g \
      ctrl-g\".to_string(), )));";
      Act "config.editor.insert_newline = \
      Some(KeybindingsSpec::One(KeybindingSpec( \"ctrl-x \
      enter\".to_string(), )));";
      Setup "let keymap = RuntimeKeymap::from_config(&config).expect(\"valid \
      composer chords\");";
      Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_keymap_bindings(&keymap);";
      Act "composer.footer.mode = \
      FooterMode::ShortcutOverlay(Default::default());";
      Setup "let hints = composer.footer_props().key_hints;";
      Check "assert_eq!( hints.external_editor, Some(ShortcutHint::Chord { \
      prefix: key_hint::ctrl(KeyCode::Char('g')), completion: \
      key_hint::ctrl(KeyCode::Char('g')), }) );";
      Check "assert_eq!( hints.insert_newline, Some(ShortcutHint::Chord { \
      prefix: key_hint::ctrl(KeyCode::Char('x')), completion: \
      key_hint::plain(KeyCode::Enter), }) );";
      Act "snapshot_composer_state_with_width( \
      \"footer_mode_configured_key_chords\", /*width*/ 100, \
      /*enhanced_keys_supported*/ false, |composer| { \
      composer.set_keymap_bindings(&keymap); composer.footer.mode = \
      FooterMode::ShortcutOverlay(Default::de ... }" ]

(* src/bottom_pane/chat_composer/snapshot_tests.rs:206 *)
let draft_and_voice_composer_snapshots () =
  scenario
    [ Setup "use crate::bottom_pane::voice_strip::VoiceStripPhase;";
      Setup "use crate::bottom_pane::voice_strip::VoiceStripState;";
      Setup "use crate::tui::FrameRequester;";
      Act "crate::terminal_palette::with_test_default_colors( \
      crate::terminal_probe::DefaultColors { fg: (230, 216, 255), bg: (36, \
      27, 53), }, || { for voice_active in [false, true] { let (mut \
      composer, _rx) = new_test_composer(); if voice_active { ... }" ]

(* ---- src/bottom_pane/chat_composer/sparkle_tests.rs ---- *)

(* src/bottom_pane/chat_composer/sparkle_tests.rs:114 *)
let sparkle_matches_the_original_starfield_and_protects_the_placeholder_and_cursor () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); let mut snapshots = \
      Vec::new(); for width in [40, 80] { let mut pane = pane(); let (plain, \
      _) = draw(&pane.composer, width, now); let cursor = \
      pane.composer.cursor_pos(plain.area); pane.mark_fresh_t ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:176 *)
let sparkle_fades_without_adding_dots_and_finishes_by_fifteen_seconds () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); let mut pane = pane(); \
      pane.mark_fresh_task_for_sparkle(\"astra\", &enabled()); \
      draw(&pane.composer, /*width*/ 80, now); let (last, _) = draw( \
      &pane.composer, /*width*/ 80, now + IDLE_TIMEOUT - IDLE_F ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:227 *)
let the_first_buffered_character_and_empty_escape_clear_visible_stars () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); for input in [ \
      KeyCode::Char('x'), KeyCode::Char('?'), KeyCode::Esc, KeyCode::Left, ] \
      { let mut pane = pane(); \
      pane.composer.set_disable_paste_burst(/*disabled*/ false); \
      pane.mark_fresh_task_for_spa ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:256 *)
let shortcut_help_preserves_an_unused_sparkle_but_literal_question_marks_do_not () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); let mut snapshots = \
      Vec::new(); for (scenario, input) in [ ( \"unmodified\", \
      KeyEvent::new(KeyCode::Char('?'), KeyModifiers::NONE), ), ( \
      \"shifted\", KeyEvent::new(KeyCode::Char('?'), KeyModifiers::SHIF ... \
      }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:372 *)
let shortcut_help_hides_visible_sparkles_without_restarting_their_deadline () =
  scenario
    [ Act "palette(|| { let started = Instant::now(); let during = started + \
      Duration::from_secs(/*secs*/ 4); let expired = started + IDLE_TIMEOUT; \
      let mut snapshots = Vec::new(); for (scenario, input) in [ ( \
      \"unmodified\", KeyEvent::new(KeyCode::Ch ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:459 *)
let disconnected_sparkle_edits_are_tracked_between_renders () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); let mut snapshots = \
      Vec::new(); for model in [\"gpt-6-astra\", \"gpt-5.5\"] { for \
      (scenario, input, draft) in [ (\"ordinary\", \"x\", \
      SparkleDraft::Dismissed), (\"offline question mark\", \"?\", \
      SparkleDraft::D ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:529 *)
let a_fresh_astra_response_waits_for_the_pending_command_to_leave () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); for completion in \
      [\"submit\", \"erase\", \"draft\"] { let mut pane = pane(); \
      type_text(&mut pane, \"/status\"); \
      pane.mark_fresh_task_for_sparkle(\"astra\", &enabled()); let pending = \
      draw(&pane.composer, /*w ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:574 *)
let an_attachment_ends_the_sparkle_even_after_the_composer_is_cleared () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); let mut pane = pane(); \
      pane.mark_fresh_task_for_sparkle(\"astra\", &enabled()); \
      assert!(!dots(&draw(&pane.composer, /*width*/ 80, now).0).is_empty()); \
      pane.attach_images([crate::test_support::test_pat ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:591 *)
let history_search_acceptance_and_cancellation_update_sparkles_before_rendering () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); let mut snapshots = \
      Vec::new(); for (entry, query) in [(\"git status\", \"git\"), \
      (\"/status\", \"status\")] { for completion in [\"accept\", \
      \"escape\", \"control-c\"] { let mut pane = pane(); pane.mark_fresh_ta \
      ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:637 *)
let canceled_history_search_restores_visible_stars_only_before_the_original_deadline () =
  scenario
    [ Act "palette(|| { let started = Instant::now(); let during = started + \
      Duration::from_secs(/*secs*/ 4); let expired = started + IDLE_TIMEOUT; \
      let mut snapshots = Vec::new(); for (cancel, expires_while_open) in [ \
      (\"escape\", false), (\"control-c ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:701 *)
let history_search_preserves_a_held_sparkle_command_without_reclassifying_it () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); let during = now + \
      Duration::from_secs(/*secs*/ 4); let mut snapshots = Vec::new(); for \
      model in [\"gpt-6-astra\", \"gpt-5.5\"] { for cancel in [\"escape\", \
      \"control-c\"] { let mut pane = pane(); pane.comp ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:762 *)
let cancelling_history_search_preserves_a_typed_command_despite_attachment_previews () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); let mut pane = pane(); \
      pane.mark_fresh_task_for_sparkle(\"gpt-5.5\", &enabled()); \
      type_text(&mut pane, \"/status\"); let mut entry = \
      HistoryEntry::new(\"history attachment\".into()); \
      entry.local_image_pat ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:791 *)
let fresh_draft_replacement_ends_search_and_dismisses_sparkles () =
  scenario
    [ Setup "let mut pane = pane();";
      Act "pane.mark_fresh_task_for_sparkle(\"gpt-5.5\", &enabled());";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));";
      Check "assert!(pane.composer.history_search_active());";
      Act "pane.composer .set_text_content(\"external draft\".into(), \
      Vec::new(), Vec::new());";
      Check "assert!(!pane.composer.history_search_active());";
      Check "assert_eq!(pane.composer.sparkle.draft.get(), \
      SparkleDraft::Dismissed);";
      Act "key(&mut pane, KeyCode::Esc);";
      Check "assert_eq!(pane.composer.current_text(), \"external draft\");";
      Check "assert_eq!(pane.composer.sparkle.draft.get(), \
      SparkleDraft::Dismissed);" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:806 *)
let arbitrary_commands_preserve_a_never_used_fresh_opportunity () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); for (completion, vim) in \
      [(false, false), (true, false), (false, true), (true, true)] { let mut \
      pane = pane(); pane.set_vim_enabled(vim); \
      pane.mark_fresh_task_for_sparkle(\"gpt-5.5\", &enabled()); ass ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:855 *)
let canceled_commands_remain_eligible_but_inserted_content_and_ordinary_paste_do_not () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); let mut provisional = \
      pane(); type_text(&mut provisional, \"x\"); key(&mut provisional, \
      KeyCode::Backspace); let snapshot = \
      provisional.composer.draft_snapshot(); \
      assert!(snapshot.text.is_empty()); le ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:913 *)
let review_regression_canceling_a_held_slash_restores_sparkle_command_tracking () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); let mut snapshots = \
      Vec::new(); for model in [\"gpt-6-astra\", \"gpt-5.5\"] { let mut pane \
      = pane(); pane.composer.set_disable_paste_burst(/*disabled*/ false); \
      pane.mark_fresh_task_for_sparkle(model, &e ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:954 *)
let buffered_commands_and_read_only_inline_arguments_preserve_eligibility () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); let mut buffered = pane(); \
      buffered .composer .set_disable_paste_burst(/*disabled*/ false); \
      buffered.mark_fresh_task_for_sparkle(\"gpt-5.5\", &enabled()); \
      type_text(&mut buffered, \"/status\"); buffered ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:992 *)
let commands_hide_a_started_sparkle_without_restarting_its_deadline () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); let mut pane = pane(); \
      pane.mark_fresh_task_for_sparkle(\"astra\", &enabled()); \
      assert!(!dots(&draw(&pane.composer, /*width*/ 80, now).0).is_empty()); \
      type_text(&mut pane, \"/status\"); assert!( dots( & ... }" ]

(* src/bottom_pane/chat_composer/sparkle_tests.rs:1046 *)
let focus_startup_work_and_configuration_do_not_extend_a_started_deadline () =
  scenario
    [ Act "palette(|| { let now = Instant::now(); let mut pane = pane(); \
      pane.mark_fresh_task_for_sparkle(\"astra\", &enabled()); \
      pane.composer.set_task_running(/*running*/ true); \
      assert!(dots(&draw(&pane.composer, /*width*/ 80, now).0).is_empty()); \
      ... }" ]

let all_scenarios =
  [ slash_argument_completion_and_dismissal ();
    removing_the_recalled_slash_enables_the_exposed_command ();
    slash_argument_completion_preserves_tail_and_enter_submits_literal ();
    slash_mcp_login_opens_before_names_arrive ();
    slash_mcp_login_empty_and_stale_results_do_not_dismiss_or_reopen_picker ();
    slash_mcp_login_scope_change_rejects_old_names_and_preserves_settings ();
    slash_argument_popup_gives_modified_down_to_submit_binding ();
    slash_argument_respects_catalog_and_unavailable_thread ();
    set_named_draft ();
    named_settings_complete_names_and_both_value_forms ();
    named_setting_completion_preserves_tail_and_respects_shell_context ();
    named_setting_popup_snapshot ();
    slash_argument_acceptance_revalidates_the_draft ();
    slash_argument_revalidates_restricted_mode_before_acceptance_and_redraw ();
    slash_argument_respects_parent_owned_policy_before_acceptance ();
    slash_argument_restricted_completion_retains_single_line_recovery_semantics ();
    parent_owned_unavailable_thread_retains_argument_recovery ();
    slash_tab_completion_moves_cursor_to_end ();
    test_composer ();
    composer_with_text_at_cursor ();
    composer_with_draft_tail ();
    shutdown_prefix_requires_completion_before_submission ();
    second_tab_queues_completed_shutdown_command_while_running ();
    shutdown_completion_consumes_existing_trailing_space ();
    tab_queues_exact_shutdown_before_trailing_space ();
    shutdown_tab_completes_explicit_selection ();
    shutdown_tab_preserves_text_after_the_cursor ();
    unavailable_side_conversation_command_still_opens_popup ();
    side_conversation_tab_completes_available_match_after_unavailable_rows ();
    side_conversation_tab_does_not_queue_unavailable_match_while_task_running ();
    side_conversation_tab_queues_exact_available_match_while_task_running ();
    side_conversation_slash_is_inserted_after_unavailable_match ();
    esc_dismisses_slash_popup_while_idle ();
    slash_completion_preserves_existing_draft_tail_for_inline_arg_commands ();
    persistent_menu_selection_dispatches_existing_goal_controls ();
    persistent_menu_selection_keeps_the_draft_for_the_next_turn ();
    slash_completion_does_not_preserve_existing_draft_tail_for_other_commands ();
    slash_completion_does_not_turn_command_suffix_into_args ();
    painted_draft_preserves_text_cursor_and_element_styles ();
    typing_preview_matches_settled_row_and_cursor_without_changing_draft ();
    plugin_mention_uses_display_name_for_opaque_id ();
    shortcut_footer_displays_configured_chords ();
    draft_and_voice_composer_snapshots ();
    sparkle_matches_the_original_starfield_and_protects_the_placeholder_and_cursor ();
    sparkle_fades_without_adding_dots_and_finishes_by_fifteen_seconds ();
    the_first_buffered_character_and_empty_escape_clear_visible_stars ();
    shortcut_help_preserves_an_unused_sparkle_but_literal_question_marks_do_not ();
    shortcut_help_hides_visible_sparkles_without_restarting_their_deadline ();
    disconnected_sparkle_edits_are_tracked_between_renders ();
    a_fresh_astra_response_waits_for_the_pending_command_to_leave ();
    an_attachment_ends_the_sparkle_even_after_the_composer_is_cleared ();
    history_search_acceptance_and_cancellation_update_sparkles_before_rendering ();
    canceled_history_search_restores_visible_stars_only_before_the_original_deadline ();
    history_search_preserves_a_held_sparkle_command_without_reclassifying_it ();
    cancelling_history_search_preserves_a_typed_command_despite_attachment_previews ();
    fresh_draft_replacement_ends_search_and_dismisses_sparkles ();
    arbitrary_commands_preserve_a_never_used_fresh_opportunity ();
    canceled_commands_remain_eligible_but_inserted_content_and_ordinary_paste_do_not ();
    review_regression_canceling_a_held_slash_restores_sparkle_command_tracking ();
    buffered_commands_and_read_only_inline_arguments_preserve_eligibility ();
    commands_hide_a_started_sparkle_without_restarting_its_deadline ();
    focus_startup_work_and_configuration_do_not_extend_a_started_deadline () ]

(* ---- executable semantic pins ---- *)
let slash_sparkle_pin =
  List.length all_scenarios = 62
  && List.exists
       (fun sc ->
         List.exists
           (function
             | Check _ | Snapshot _ -> true
             | Setup _ | Act _ -> false)
           sc.steps)
       all_scenarios
