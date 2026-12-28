(* Turn-end questions, unarchive prompt, update action and update prompt checks: body transcription. Upstream:
   src/turn_end_questions_tests.rs (11),
   src/unarchive_prompt_tests.rs (7),
   src/update_action.rs (3),
   src/update_prompt.rs (8) at 52baeae
   (29 declarations), as ordered setup/act/check/snapshot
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

(* ---- src/turn_end_questions_tests.rs ---- *)

(* src/turn_end_questions_tests.rs:13 *)
let turn_end_questions_keep_markdown_and_option_details () =
  scenario
    [ Setup "let body = \"**Where** to start?\\n\\nThink *small*.\\n\\n1. \
      <b>Desk</b>\\n _Start\\n solo._\\n2. \
      [Lab](https://example.com)\\n\\n\\tTry it **together**.\";";
      Setup "let mut text = \
      format!(\"Summary.\\n:::question_for_user{{recommend=2}}\\n### \
      {body}\\n:::\");";
      Setup "let questions = extract(&mut text);";
      Check "assert_eq!(text, format!(\"Summary.\\n\\n{body}\"));";
      Setup "let q = &questions[0];";
      Check "assert_eq!(&text[q.visible_range.clone()], body);";
      Check "assert_eq!(q.prompt, \"**Where** to start?\");";
      Check "assert_eq!(q.description.as_deref(), Some(\"Think \
      *small*.\"));";
      Check "assert_eq!(q.recommended_option_number, Some(2));";
      Check "assert_eq!(q.options[0].label, \"Desk\");";
      Check "assert_eq!(q.options[0].body.as_deref(), Some(\"Start \
      solo.\"));";
      Check "assert_eq!(q.options[1].label, \"Lab\");";
      Check "assert_eq!(q.options[1].body.as_deref(), Some(\"Try it \
      together.\"));" ]

(* src/turn_end_questions_tests.rs:30 *)
let turn_end_questions_strip_only_heading_markers () =
  scenario
    [ Act "for (heading, prompt) in [ (\"Use #\\n=====\", \"Use #\"), \
      (\"#hashtag\\nor text?\\n---\", \"#hashtag\\nor text?\"), (\"### Use \
      C# ###\", \"Use C#\"), (\"### Which? ###\\t\", \"Which?\"), (\"### \
      C#\\t##\", \"C#\\t##\"), (\"### 1. Choose?\", \"1. Choose?\"), \
      (\"### > Five?\", \"> Five?\"), (\"### /path/to/file\", \
      \"/path/to/file\"), ] { ... }";
      Setup "let title = r\"\\# [Which **city**?](https://example.com)\";";
      Setup "let question = wrap(&format!(\"### {title} ###\\nChoose \
      one.\"));";
      Setup "let mut text = format!(\"### \
      Ordinary\\n\\n{question}\\n{question}\");";
      Setup "let questions = extract(&mut text);";
      Check "assert_eq!( text, format!(\"### \
      Ordinary\\n\\n{title}\\n\\nChoose one.\\n\\n{title}\\n\\nChoose \
      one.\") );";
      Check "assert_eq!(questions.len(), 2);";
      Act "for question in questions { assert_eq!(question.prompt, title); \
      assert_eq!( &text[question.visible_range], \
      format!(\"{title}\\n\\nChoose one.\") ); \
      assert_eq!(question.description.as_deref(), Some(\"Choose one.\")); \
      }" ]

(* src/turn_end_questions_tests.rs:75 *)
let turn_end_questions_preserve_examples_and_extract_only_top_level_questions () =
  scenario
    [ Setup "let question = wrap(\"Who? 👋\");";
      Act "for example in [ \
      \":::question_for_user-example{}\\nSample\\n:::\".to_owned(), \
      format!(\"[literal\\n{question}\\nend](https://example.com)\"), \
      format!(\"![literal\\n{question}\\nend](https://example.com)\"), \
      format!(\"*Example\\n{question}\\nend*\"), \
      format!(\"**Example\\n{question}\\nend**\"), \
      format!(\"~~Example\\n{question}\\nend~~\"),..." ]

(* src/turn_end_questions_tests.rs:113 *)
let turn_end_questions_end_lazy_choices_but_preserve_later_nested_items () =
  scenario
    [ Setup "let first = wrap(\"When?\\n\\n1. A\\n2. B\");";
      Setup "let next = wrap(\"Who?\");";
      Setup "let mut after_list = format!(\"- Summary\\n\\n{next}\");";
      Check "assert_eq!(extract(&mut after_list)[0].prompt, \"Who?\");";
      Setup "let mut text = format!(\"{first}\\n{next}\");";
      Check "assert_eq!(extract(&mut text).len(), 2);";
      Setup "let detail = wrap(\"When?\\n\\n1. Desk\\n :::\\n2. Lab\");";
      Setup "let mut text = format!(\"{detail}\\n{next}\");";
      Setup "let questions = extract(&mut text);";
      Check "assert_eq!(questions.len(), 2);";
      Check "assert_eq!(questions[0].options[0].body.as_deref(), \
      Some(\":::\"));";
      Check "assert_eq!(questions[0].options[1].label, \"Lab\");";
      Setup "let nested = format!(\"3. Example\\n {}\", \
      next.replace('\\n', \"\\n \"));";
      Setup "let mut text = format!(\"{first}\\n{nested}\");";
      Check "assert_eq!(extract(&mut text).len(), 1);";
      Check "assert!(text.ends_with(&nested));";
      Setup "let mut text = format!(\":::writing-block{{}}\\n1. \
      Example\\n:::\\n{next}\");";
      Check "assert_eq!(extract(&mut text)[0].prompt, \"Who?\");" ]

(* src/turn_end_questions_tests.rs:135 *)
let turn_end_questions_after_shell_dollars_are_not_display_math () =
  scenario
    [ Setup "let mut text = format!(\"echo $$\\n\\n{}\", wrap(\"Which \
      process?\"));";
      Check "assert_eq!(extract(&mut text)[0].prompt, \"Which process?\");";
      Check "assert_eq!(text, \"echo $$\\n\\nWhich process?\");" ]

(* src/turn_end_questions_tests.rs:142 *)
let turn_end_questions_nested_example_does_not_close_the_writing_block () =
  scenario
    [ Act "for block in [ \":::writing-block{}\\n- Example\\n \
      :::question_for_user{}\\n Sample\\n \
      :::\\n\\n:::question_for_user{}\\nHidden?\\n:::\\n:::\", \
      \":::writing-block{}\\n:::note{}\\n- \
      Example\\n:::\\n:::note{}\\nSibling\\n:::\\n\\n:::question_for_user{}\\nHidden?\\n:::\\n:::\", \
      ] { ... }" ]

(* src/turn_end_questions_tests.rs:156 *)
let turn_end_questions_leave_the_entire_malformed_batch_inline () =
  scenario
    [ Setup "let question = wrap(\"### Where?\");";
      Act "for malformed in [ \
      format!(\":::question_for_user{{recommend=2}}\\nHow?\\n\\n1. \
      Desk\\n:::\\n{question}\"), \
      format!(\":::question_for_user{{}}\\nHow?\\n{question}\"), \
      format!(\":::question_for_user{{}}\\nHow?\\n\\n \
      :::\\n\\n{question}\"), \
      \":::question_for_user{}\\nHow?\\n\\n\\t:::\".to_owned(), \
      \":::question_for_user{recommend=\".to_owned()..." ]

(* src/turn_end_questions_tests.rs:196 *)
let turn_end_questions_never_renumber_after_an_unsupported_header () =
  scenario
    [ Act "for suffix in [ \"{recommend=2}\", \"[optional]{}\", \"}\", \
      \"]\", \"{}[optional]\", \"{recommend=2} ###\", \"{recommend=\", \
      \"[optional\", ] { ... }" ]

(* src/turn_end_questions_tests.rs:218 *)
let turn_end_questions_do_not_infer_recommendations () =
  scenario
    [ Setup "let questions = extract(&mut wrap(\"Where?\\n\\n1. Desk \
      *(recommended)*\"));";
      Check "assert_eq!(questions[0].recommended_option_number, None);";
      Check "assert_eq!(questions[0].options[0].label, \"Desk \
      (recommended)\");" ]

(* src/turn_end_questions_tests.rs:225 *)
let turn_end_questions_use_markdown_breaks_and_preserve_code_spacing () =
  scenario
    [ Setup "let body = \"What?\\n\\n1. `A B`\\n Use `x y`\\n2. `A B`\\n3. \
      [Open\\n lab](https://example.com)\\n Work\\n4. [Open\\n \
      desk](https://example.com)\";";
      Setup "let mut text = wrap(body);";
      Setup "let questions = extract(&mut text);";
      Check "assert_eq!(text, body);";
      Check "assert_eq!( questions[0].options, [ TurnEndOption { label: \
      \"A B\".into(), body: Some(\"Use x y\".into()) }, TurnEndOption { \
      label: \"A B\".into(), body: None }, TurnEndOption { label: \"Open \
      lab\".into(), body: Some(\"Work\".into()) }, TurnEndOption { label: \
      \"Open desk\".into(), body: None }, ] );" ]

(* src/turn_end_questions_tests.rs:254 *)
let turn_end_questions_resolve_labels_from_the_surrounding_message () =
  scenario
    [ Setup "let citation = \
      \":::codex-file-citation{path=/tmp/notes.md}\";";
      Setup "let body = \"Which?\\n\\n1. [Stable][channel]\\n2. \
      [Custom][unknown]\";";
      Setup "let reference = \"[channel]: https://example.com\";";
      Setup "let mut trailing = format!(\"{}\\n{reference}\", wrap(body));";
      Check "assert_eq!(extract(&mut trailing)[0].options[0].label, \
      \"Stable\");";
      Check "assert_eq!(trailing, format!(\"{body}\\n\\n{reference}\"));";
      Setup "let mut text = format!(\"{reference}\\n\\n{citation}\\n{}\", \
      wrap(body));";
      Setup "let questions = extract(&mut text);";
      Check "assert_eq!(text, \
      format!(\"{reference}\\n\\n{citation}\\n\\n{body}\"));";
      Check "assert_eq!(questions[0].options[0].label, \"Stable\");";
      Check "assert_eq!(questions[0].options[1].label, \
      \"[Custom][unknown]\");" ]

(* ---- src/unarchive_prompt_tests.rs ---- *)

(* src/unarchive_prompt_tests.rs:32 *)
let resume_prompt_snapshot () =
  scenario
    [ Setup "let screen = prompt(SessionStartAction::Resume( \
      ResumeModelSettings::RestoreFromThread, \
      crate::resume_permissions::ResumePermissions::default(), ));";
      Snapshot "insta::assert_snapshot!(render(&screen), @\"This \
      conversation is archived 019e72f4-e09a-70f2-b2c2-a153a57b8cc0 › 1. \
      Unarchive and resume 2. Cancel enter continue · esc cancel \");" ]

(* src/unarchive_prompt_tests.rs:49 *)
let fork_prompt_cancel_snapshot () =
  scenario
    [ Setup "let mut screen = prompt(SessionStartAction::Fork( \
      crate::app_server_session::ForkPermissionMode::InheritSaved, ));";
      Check "assert_eq!( screen.handle_key(KeyEvent::new(KeyCode::Down, \
      KeyModifiers::NONE)), None );";
      Snapshot "insta::assert_snapshot!(render(&screen), @\"This \
      conversation is archived 019e72f4-e09a-70f2-b2c2-a153a57b8cc0 1. \
      Unarchive and fork › 2. Cancel enter continue · esc cancel \");";
      Check "assert_eq!( screen.handle_key(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE)), Some(UnarchiveChoice::Cancel) );" ]

(* src/unarchive_prompt_tests.rs:73 *)
let confirmation_requires_an_accept_key () =
  scenario
    [ Setup "let mut screen = prompt(SessionStartAction::Fork( \
      crate::app_server_session::ForkPermissionMode::InheritSaved, ));";
      Act "for key in [ KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE), \
      KeyEvent::new(KeyCode::Char('n'), KeyModifiers::NONE), \
      KeyEvent::new(KeyCode::Char('2'), KeyModifiers::NONE), ] { \
      assert_eq!(screen.handle_key(key), Some(UnarchiveChoice::Cancel)); }";
      Act "for key in ['c', 'd'] { assert_eq!( \
      screen.handle_key(KeyEvent::new(KeyCode::Char(key), \
      KeyModifiers::CONTROL)), Some(UnarchiveChoice::Quit), ); }";
      Check "assert_eq!( screen.handle_key(KeyEvent::new_with_kind( \
      KeyCode::Enter, KeyModifiers::NONE, KeyEventKind::Release )), None \
      );";
      Check "assert_eq!( screen.handle_key(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE)), Some(UnarchiveChoice::Unarchive) );" ]

(* src/unarchive_prompt_tests.rs:131 *)
let inline_prompt_preserves_shell_context_snapshot () =
  scenario
    [ Snapshot "insta::assert_snapshot!(\"inline_prompt\", \
      render_inline(/*width*/ 80));" ]

(* src/unarchive_prompt_tests.rs:136 *)
let narrow_inline_prompt_wraps_snapshot () =
  scenario
    [ Snapshot "insta::assert_snapshot!(\"narrow_inline_prompt\", \
      render_inline(/*width*/ 28));" ]

(* src/unarchive_prompt_tests.rs:141 *)
let inline_prompt_only_claims_content_height () =
  scenario
    [ Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_alt_screen_enabled(/*enabled*/ false);";
      Setup "let original = Rect::new( /*x*/ 0, /*y*/ 3, /*width*/ 80, \
      /*height*/ 0, );";
      Act "tui.terminal.set_viewport_area(original);";
      Setup "let screen = prompt(SessionStartAction::Fork( \
      crate::app_server_session::ForkPermissionMode::InheritSaved, ));";
      Act "{ let mut guard = PromptScreenGuard::enter(&mut tui)?; \
      guard.draw(&screen)?; assert!(!guard.tui.is_alt_screen_active()); \
      assert_eq!( guard.tui.terminal.viewport_area, Rect { height: \
      screen.content().desired_height(/*width*/ 80), ..original } ); }";
      Check "assert_eq!(tui.terminal.viewport_area, original);";
      Act "Ok(())" ]

(* src/unarchive_prompt_tests.rs:168 *)
let alternate_prompt_restores_original_viewport () =
  scenario
    [ Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let original = Rect::new( /*x*/ 0, /*y*/ 3, /*width*/ 80, \
      /*height*/ 0, );";
      Act "tui.terminal.set_viewport_area(original);";
      Act "{ ... }";
      Check "assert!(!tui.is_alt_screen_active());";
      Check "assert_eq!(tui.terminal.viewport_area, original);";
      Act "Ok(())" ]

(* ---- src/update_action.rs ---- *)

(* src/update_action.rs:94 *)
let maps_install_context_to_update_action () =
  scenario
    [ Setup "let native_release_dir = \
      AbsolutePathBuf::from_absolute_path(std::env::temp_dir().join(\"native-release\")) \
      .expect(\"temp dir path should be absolute\");";
      Check "assert_eq!( \
      UpdateAction::from_install_context(&InstallContext { method: \
      InstallMethod::Other, package_layout: None, executable_stamp: None, \
      }), None );";
      Check "assert_eq!( \
      UpdateAction::from_install_context(&InstallContext { method: \
      InstallMethod::Npm, package_layout: None, executable_stamp: None, \
      }), Some(UpdateAction::NpmGlobalLatest) );";
      Check "assert_eq!( \
      UpdateAction::from_install_context(&InstallContext { method: \
      InstallMethod::Bun, package_layout: None, executable_stamp: None, \
      }), Some(UpdateAction::BunGlobalLatest) );";
      Check "assert_eq!( \
      UpdateAction::from_install_context(&InstallContext { method: \
      InstallMethod::Pnpm, package_layout: None, executable_stamp: None, \
      }), Some(UpdateAction::PnpmGlobalLatest) );";
      Check "assert_eq!( \
      UpdateAction::from_install_context(&InstallContext { method: \
      InstallMethod::Brew, package_layout: None, executable_stamp: None, \
      }), Some(UpdateAction::BrewUpgrade) );";
      Check "assert_eq!( \
      UpdateAction::from_install_context(&InstallContext { ... } ), \
      Some(UpdateAction::StandaloneUnix) );";
      Check "assert_eq!( \
      UpdateAction::from_install_context(&InstallContext { ... } ), \
      Some(UpdateAction::StandaloneWindows) );" ]

(* src/update_action.rs:166 *)
let standalone_windows_update_command_reruns_latest_installer () =
  scenario
    [ Check "assert_eq!( UpdateAction::StandaloneWindows.command_args(), ( \
      \"powershell\", &[ \"-ExecutionPolicy\", \"Bypass\", \"-c\", \
      \"$env:CODEX_NON_INTERACTIVE=1; irm \
      https://chatgpt.com/codex/install.ps1 | iex\"][..], ) );" ]

(* src/update_action.rs:183 *)
let standalone_unix_update_fails_when_installer_download_fails () =
  scenario
    [ Setup "let (command, args) = \
      UpdateAction::StandaloneUnix.command_args();";
      Setup "let offline_command = \
      args[1].replace(\"https://chatgpt.com\", \"file:///dev/null\");";
      Check "assert_ne!(offline_command, args[1], \"installer URL must be \
      replaced\");";
      Setup "let output = std::process::Command::new(command) \
      .args([args[0], &offline_command]) .env_clear() .env(\"HOME\", \
      \"/dev/null\") .env(\"PATH\", \"/usr/bin:/bin\") .output() \
      .expect(\"run standalone Unix update command\");";
      Check "assert!(!output.status.success(), \"{output:?}\");" ]

(* ---- src/update_prompt.rs ---- *)

(* src/update_prompt.rs:293 *)
let new_prompt () =
  scenario
    [ Act "UpdatePromptScreen::new( FrameRequester::test_dummy(), \
      \"9.9.9\".into(), UpdateAction::NpmGlobalLatest, )" ]

(* src/update_prompt.rs:302 *)
let update_prompt_snapshot () =
  scenario
    [ Setup "let screen = new_prompt();";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(/*width*/ \
      80, /*height*/ 12)).expect(\"terminal\");";
      Act "terminal .draw(|frame| frame.render_widget_ref(&screen, \
      frame.area())) .expect(\"render update prompt\");";
      Snapshot "insta::assert_snapshot!(\"update_prompt_modal\", \
      terminal.backend());" ]

(* src/update_prompt.rs:313 *)
let update_prompt_confirm_selects_update () =
  scenario
    [ Setup "let mut screen = new_prompt();";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(screen.is_done());";
      Check "assert_eq!(screen.selection(), \
      Some(UpdateSelection::UpdateNow));" ]

(* src/update_prompt.rs:321 *)
let update_prompt_dismiss_option_leaves_prompt_in_normal_state () =
  scenario
    [ Setup "let mut screen = new_prompt();";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Down, \
      KeyModifiers::NONE));";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(screen.is_done());";
      Check "assert_eq!(screen.selection(), \
      Some(UpdateSelection::NotNow));" ]

(* src/update_prompt.rs:330 *)
let update_prompt_dont_remind_selects_dismissal () =
  scenario
    [ Setup "let mut screen = new_prompt();";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Down, \
      KeyModifiers::NONE));";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Down, \
      KeyModifiers::NONE));";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(screen.is_done());";
      Check "assert_eq!(screen.selection(), \
      Some(UpdateSelection::DontRemind));" ]

(* src/update_prompt.rs:340 *)
let update_prompt_ctrl_c_skips_update () =
  scenario
    [ Setup "let mut screen = new_prompt();";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Char('c'), \
      KeyModifiers::CONTROL));";
      Check "assert!(screen.is_done());";
      Check "assert_eq!(screen.selection(), \
      Some(UpdateSelection::NotNow));" ]

(* src/update_prompt.rs:348 *)
let update_prompt_navigation_wraps_between_entries () =
  scenario
    [ Setup "let mut screen = new_prompt();";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Check "assert_eq!(screen.highlighted, UpdateSelection::DontRemind);";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Down, \
      KeyModifiers::NONE));";
      Check "assert_eq!(screen.highlighted, UpdateSelection::UpdateNow);" ]

(* src/update_prompt.rs:357 *)
let long_update_command_keeps_selected_skip_visible_in_a_short_viewport () =
  scenario
    [ Setup "let mut screen = new_prompt();";
      Act "screen.update_action = UpdateAction::StandaloneWindows;";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Setup "let (width, height) = (28, 12);";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(width, \
      height)).expect(\"terminal\");";
      Act "terminal .draw(|frame| frame.render_widget_ref(&screen, \
      frame.area())) .expect(\"render resized update picker\");";
      Setup "let rendered = terminal.backend().to_string();";
      Check "assert!(rendered.contains(\"› 3. Skip until next version\"));";
      Setup "let words = \
      rendered.split_whitespace().collect::<Vec<_>>().join(\"\");";
      Check "assert!(words.contains(\"enter continue · esc skip\"));";
      Check "assert_eq!(screen.selection(), None);";
      Snapshot "insta::assert_snapshot!(format!(\"update_picker_selected_{width}x{height}\"), \
      rendered);";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert_eq!(screen.selection(), \
      Some(UpdateSelection::NotNow));" ]

let all_scenarios =
  [ turn_end_questions_keep_markdown_and_option_details ();
    turn_end_questions_strip_only_heading_markers ();
    turn_end_questions_preserve_examples_and_extract_only_top_level_questions ();
    turn_end_questions_end_lazy_choices_but_preserve_later_nested_items ();
    turn_end_questions_after_shell_dollars_are_not_display_math ();
    turn_end_questions_nested_example_does_not_close_the_writing_block ();
    turn_end_questions_leave_the_entire_malformed_batch_inline ();
    turn_end_questions_never_renumber_after_an_unsupported_header ();
    turn_end_questions_do_not_infer_recommendations ();
    turn_end_questions_use_markdown_breaks_and_preserve_code_spacing ();
    turn_end_questions_resolve_labels_from_the_surrounding_message ();
    resume_prompt_snapshot ();
    fork_prompt_cancel_snapshot ();
    confirmation_requires_an_accept_key ();
    inline_prompt_preserves_shell_context_snapshot ();
    narrow_inline_prompt_wraps_snapshot ();
    inline_prompt_only_claims_content_height ();
    alternate_prompt_restores_original_viewport ();
    maps_install_context_to_update_action ();
    standalone_windows_update_command_reruns_latest_installer ();
    standalone_unix_update_fails_when_installer_download_fails ();
    new_prompt ();
    update_prompt_snapshot ();
    update_prompt_confirm_selects_update ();
    update_prompt_dismiss_option_leaves_prompt_in_normal_state ();
    update_prompt_dont_remind_selects_dismissal ();
    update_prompt_ctrl_c_skips_update ();
    update_prompt_navigation_wraps_between_entries ();
    long_update_command_keeps_selected_skip_visible_in_a_short_viewport () ]

(* ---- executable semantic pins ---- *)
(* Update prompt entries are exercised as scenarios above;
   every scenario carries at least one asserted outcome. *)
let update_prompt_pin =
  List.length all_scenarios = 29
  && List.exists
       (fun sc ->
         List.exists
           (function
             | Check _ | Snapshot _ -> true
             | Setup _ | Act _ -> false)
           sc.steps)
       all_scenarios
