(* Composer agents/blockquote/completion/edit-history checks: body transcription.
   Upstream: chat_composer agents_navigation 12, blockquote_paste 7, completion_target 13, edit_history declarations 1-21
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

(* ---- src/bottom_pane/chat_composer/agents_navigation_tests.rs ---- *)

(* src/bottom_pane/chat_composer/agents_navigation_tests.rs:12 *)
let parent_owned_thread_allows_local_commands () =
  scenario
    [ Check "for (command, expected) in [ (\"/agents\", \
      SlashCommand::Agents), (\"/subagents\", \
      SlashCommand::MultiAgents), (\"/side\", SlashCommand::Side), \
      (\"/btw\", SlashCommand::Btw), (\"/diff \", \
      SlashCommand::Diff), (\"/daemon\", SlashCommand::Daemon), (\"/ \
      ...";
      Check "for (command, args) in [ (SlashCommand::Title, \"model\"), \
      (SlashCommand::Statusline, \"model --no-colors\"), \
      (SlashCommand::Rc, \"invalid\"), ] { let (mut composer, _rx) = \
      new_test_composer(); composer.set_parent_owned_thread(); let \
      name = co ..." ]

(* src/bottom_pane/chat_composer/agents_navigation_tests.rs:52 *)
let parent_owned_thread_allows_safe_command_selected_from_prefix () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_parent_owned_thread();";
      Setup "type_chars_humanlike(&mut composer, &['/', 'a', 'g']);";
      Setup "let result = composer \
      .handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE)) .0;";
      Check "assert_eq!(result, \
      InputResult::Command(SlashCommand::Agents));" ]

(* src/bottom_pane/chat_composer/agents_navigation_tests.rs:65 *)
let left_navigates_only_from_an_empty_prompt () =
  scenario
    [ Setup "let (mut composer, mut events) = new_test_composer();";
      Act "composer.command_center_enabled = true;";
      Act "composer.insert_str(\"ab\");";
      Act "composer.handle_key_event(KeyCode::Left.into());";
      Act "composer.insert_str(\"!\");";
      Check "assert_eq!(composer.current_text(), \"a!b\");";
      Check "assert!(events.try_recv().is_err());";
      Act "composer.clear_for_ctrl_c();";
      Act "for kind in [KeyEventKind::Repeat, KeyEventKind::Release] { \
      composer.handle_key_event(KeyEvent::new_with_kind( \
      KeyCode::Left, KeyModifiers::NONE, kind, )); }";
      Check "assert!(events.try_recv().is_err());";
      Act "composer.handle_key_event(KeyCode::Left.into());";
      Check "assert_matches!( events.try_recv(), \
      Ok(AppEvent::OpenAgentsOverviewFromKey(_)) );" ]

(* src/bottom_pane/chat_composer/agents_navigation_tests.rs:91 *)
let left_respects_attachments_pastes_and_other_input_surfaces () =
  scenario
    [ Setup "let setups: [fn(&mut ChatComposer); 4] = [ |composer| \
      composer.config = ChatComposerConfig::plain_text(), |composer| \
      composer.set_remote_image_urls(vec![\"https://example.com/image.png\".into()]), |composer| { composer.handle_key_event(Key ...";
      Check "for setup in setups { let (mut composer, mut events) = \
      new_test_composer(); composer.command_center_enabled = true; \
      setup(&mut composer); \
      composer.handle_key_event(KeyCode::Left.into()); assert!( \
      !std::iter::from_fn(|| events.try_recv(). ..." ]

(* src/bottom_pane/chat_composer/agents_navigation_tests.rs:115 *)
let agents_navigation_hint_snapshots () =
  scenario
    [ Act "for name in [ \"agents_navigation_enabled\", \
      \"agents_navigation_help\", \"agents_navigation_status\", \
      \"agents_navigation_vim\", ] { \
      snapshot_composer_state_with_width( name, 80, false, \
      |composer| { composer.command_center_enabled = true; match ..." ]

(* src/bottom_pane/chat_composer/agents_navigation_tests.rs:147 *)
let left_respects_editor_and_edit_history_remaps () =
  scenario
    [ Act "use codex_config::types::KeybindingSpec;";
      Act "use codex_config::types::KeybindingsSpec;";
      Act "use codex_config::types::TuiKeymap;";
      Check "for vim in [false, true] { let (mut composer, mut events) = \
      new_test_composer(); composer.command_center_enabled = true; \
      composer.insert_str(\"previous\"); \
      composer.handle_key_event(KeyCode::Enter.into()); let mut \
      config = TuiKeymap::defau ..." ]

(* src/bottom_pane/chat_composer/agents_navigation_tests.rs:182 *)
let text_entry_keeps_ctrl_b_in_the_editor () =
  scenario
    [ Check "for vim in [false, true] { let (mut composer, mut events) = \
      new_test_composer(); composer.command_center_enabled = true; \
      composer.set_vim_enabled(vim); composer.resume_text_entry(); \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char(' ..." ]

(* src/bottom_pane/chat_composer/agents_navigation_tests.rs:194 *)
let vim_h_opens_agents_only_from_empty_normal_mode () =
  scenario
    [ Check "for key in [KeyCode::Left, KeyCode::Char('h')] { let (mut \
      composer, mut events) = new_test_composer(); \
      composer.command_center_enabled = true; \
      composer.set_vim_enabled( true); \
      composer.handle_key_event(key.into()); assert_matches!( event \
      ...";
      Setup "let setups: [fn(&mut ChatComposer); 5] = [ |composer| \
      composer.resume_text_entry(), |composer| \
      composer.insert_str(\"draft\"), |composer| \
      composer.command_center_enabled = false, |composer| { \
      composer.handle_key_event(KeyCode::Char('d').in ...";
      Check "for setup in setups { let (mut composer, mut events) = \
      new_test_composer(); composer.command_center_enabled = true; \
      composer.set_vim_enabled( true); setup(&mut composer); \
      composer.handle_key_event(KeyCode::Char('h').into()); \
      assert!(even ..." ]

(* src/bottom_pane/chat_composer/agents_navigation_tests.rs:226 *)
let vim_horizontal_agents_navigation_respects_remaps () =
  scenario
    [ Setup "let (mut composer, mut events) = new_test_composer();";
      Act "composer.command_center_enabled = true;";
      Act "composer.set_vim_enabled( true);";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.vim_normal.move_left = \
      Some(KeybindingsSpec::One(KeybindingSpec(\"left\".into())));";
      Act "config.vim_normal.move_right = \
      Some(KeybindingsSpec::One(KeybindingSpec(\"right\".into())));";
      Act "composer.set_keymap_bindings(&RuntimeKeymap::from_config(&config).unwrap());";
      Act "composer.handle_key_event(KeyCode::Char('h').into());";
      Check "assert!(events.try_recv().is_err());";
      Act "composer.handle_key_event(KeyCode::Left.into());";
      Check "assert_matches!( events.try_recv(), \
      Ok(AppEvent::OpenAgentsOverviewFromKey(_)) );" ]

(* src/bottom_pane/chat_composer/agents_navigation_tests.rs:244 *)
let vim_navigation_yields_to_shell_entry () =
  scenario
    [ Setup "let (mut composer, _events) = new_test_composer();";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.vim_normal.move_left = \
      Some(KeybindingsSpec::One(KeybindingSpec(\"!\".into())));";
      Act "composer.set_keymap_bindings(&RuntimeKeymap::from_config(&config).unwrap());";
      Act "composer.command_center_enabled = true;";
      Act "composer.set_vim_enabled( true);";
      Act "composer.config.shell_commands_enabled = true;";
      Act "composer.handle_key_event(KeyCode::Char('!').into());";
      Check "assert!(composer.draft.is_bash_mode);" ]

(* src/bottom_pane/chat_composer/agents_navigation_tests.rs:257 *)
let vim_h_preserves_configured_composer_shortcut () =
  scenario
    [ Setup "let (mut composer, mut events) = new_test_composer();";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.composer.toggle_shortcuts = \
      Some(KeybindingsSpec::One(KeybindingSpec(\"h\".into())));";
      Act "composer.set_keymap_bindings(&RuntimeKeymap::from_config(&config).unwrap());";
      Act "composer.command_center_enabled = true;";
      Act "composer.set_vim_enabled( true);";
      Act "composer.handle_key_event(KeyCode::Char('h').into());";
      Check "assert!(composer.shortcut_overlay_visible());";
      Check "assert!(events.try_recv().is_err());" ]

(* src/bottom_pane/chat_composer/agents_navigation_tests.rs:270 *)
let read_only_vim_navigation_preserves_arrow_and_motion_remaps () =
  scenario
    [ Check "for (editor_left, vim_left, expected) in [ (\"left\", \"h\", \
      [true, true]), (\"ctrl-b\", \"h\", [false, true]), (\"left\", \
      \"left\", [true, false]), (\"left\", \"f6\", [true, false]), ] \
      { let (mut composer, _events) = new_test_composer(); let mut \
      config ..." ]

(* ---- src/bottom_pane/chat_composer/blockquote_paste_tests.rs ---- *)

(* src/bottom_pane/chat_composer/blockquote_paste_tests.rs:9 *)
let blockquote_paste_continues_current_line_prefix () =
  scenario
    [ Check "for (draft, pasted, expected) in [ (\"> \", \
      \"first\\nsecond\", \"> first\\n> second\\n\\n\"), (\"> \", \
      \"first\\n\", \"> first\\n\\n\"), (\"> first\", \"\\n\", \"> \
      first\\n\"), (\"> first\", \"\\n\\t\", \"> first\\n\\t\"), \
      (\"intro\\n> \", \"α\\r\\n\\r\\nβ\\r\", \"intro\\n> α\\n> \\n> \
      β ..." ]

(* src/bottom_pane/chat_composer/blockquote_paste_tests.rs:41 *)
let blockquote_paste_uses_cursor_line_and_preserves_suffix () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.insert_str(\"intro\\n> suffix\\nend\");";
      Act "composer.draft.textarea.set_cursor(\"intro\\n> \".len());";
      Act "composer.handle_paste(\"first\\nsecond\".to_string());";
      Check "assert_eq!( composer.draft.textarea.text(), \"intro\\n> \
      first\\n> second\\n\\nsuffix\\nend\" );";
      Act "composer.insert_str(\"next \");";
      Check "assert_eq!( composer.current_text(), \"intro\\n> first\\n> \
      second\\n\\nnext suffix\\nend\" );" ]

(* src/bottom_pane/chat_composer/blockquote_paste_tests.rs:58 *)
let blockquote_paste_large_expands_quoted_text_on_submit () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.insert_str(\"> \");";
      Setup "let first = \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD);";
      Act "composer.handle_paste(format!(\"{first}\\nsecond\"));";
      Setup "let quoted = format!(\"{first}\\n> second\");";
      Setup "let placeholder = format!(\"[Pasted Content {} chars]\", \
      quoted.chars().count());";
      Check "assert_eq!( composer.draft.textarea.text(), format!(\"> \
      {placeholder}\\n\\n\") );";
      Check "assert_eq!( composer.draft.pending_pastes, vec![(placeholder, \
      quoted.clone())] );";
      Act "composer.insert_str(\"Next block\");";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "let InputResult::Submitted { text, .. } = result else { \
      panic!(\"expected Submitted\"); };";
      Check "assert_eq!(text, format!(\"> {quoted}\\n\\nNext block\"));" ]

(* src/bottom_pane/chat_composer/blockquote_paste_tests.rs:82 *)
let blockquote_paste_rendered () =
  scenario
    [ Act "snapshot_composer_state_with_width( \"blockquote_paste\", 60, \
      false, |composer| { composer.insert_str(\"Please explain:\\n> \
      \"); composer.handle_paste(\"first line\\n\\nlast \
      line\\n\".to_string()); composer.insert_str(\"Next block\"); \
      }, );" ]

(* src/bottom_pane/chat_composer/blockquote_paste_tests.rs:96 *)
let blockquote_paste_replacing_selected_prefix_stays_literal () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.insert_str(\"> selected\");";
      Setup "let area = Rect::new( 0, 0, 80, 10, );";
      Act "composer.render(area, &mut Buffer::empty(area));";
      Setup "let (x, y) = composer.cursor_pos(area).unwrap();";
      Check "for (kind, column) in [ ( \
      MouseEventKind::Down(crossterm::event::MouseButton::Left), x - \
      10, ), \
      (MouseEventKind::Drag(crossterm::event::MouseButton::Left), \
      x), ] { let event = MouseEvent { kind, column, row: y, \
      modifiers: KeyModifiers::N ...";
      Act "composer.handle_paste(\"first\\nsecond\".to_string());";
      Check "assert_eq!(composer.current_text(), \"first\\nsecond\");" ]

(* src/bottom_pane/chat_composer/blockquote_paste_tests.rs:126 *)
let blockquote_paste_embedded_answer_starts_next_block () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.config = ChatComposerConfig::plain_text();";
      Act "composer.insert_str(\"> \");";
      Act "composer.handle_paste(\"first\\nsecond\".to_string());";
      Act "composer.insert_str(\"Next block\");";
      Check "assert_eq!(composer.current_text(), \"> first\\n> \
      second\\n\\nNext block\");" ]

(* src/bottom_pane/chat_composer/blockquote_paste_tests.rs:136 *)
let blockquote_paste_embedded_answer_rendered () =
  scenario
    [ Act "snapshot_composer_state_with_width( \
      \"blockquote_paste_embedded_answer\", 60, false, |composer| { \
      composer.config = ChatComposerConfig::plain_text(); \
      composer.insert_str(\"> \"); composer.handle_paste(\"first \
      line\\n\\nlast line\".to_string()); ..." ]

(* ---- src/bottom_pane/chat_composer/completion_target_tests.rs ---- *)

(* src/bottom_pane/chat_composer/completion_target_tests.rs:6 *)
let current_prefixed_token_affinity_does_not_cross_line_break () =
  scenario
    [ Check "for (text, prefix, allow_empty) in [ (\"@file\\n continue\", \
      '@', false), (\"continue \\n@file\", '@', false), (\"$skill\\n \
      continue\", '$', true), (\"continue \\n$skill\", '$', true), ] \
      { let mut textarea = TextArea::new(); textarea.insert_str(text \
      ..." ]

(* src/bottom_pane/chat_composer/completion_target_tests.rs:25 *)
let current_prefixed_token_affinity_does_not_cross_separator_before_plain_text () =
  scenario
    [ Check "for (text, prefix, allow_empty) in [(\"@old word\", '@', \
      false), (\"$old word\", '$', true)] { let mut textarea = \
      TextArea::new(); textarea.insert_str(text); \
      textarea.set_cursor(text.find(\" \").expect(\"separator \
      present\") + 1); assert_eq!( cu ..." ]

(* src/bottom_pane/chat_composer/completion_target_tests.rs:39 *)
let current_prefixed_token_prefers_right_after_adjacent_target () =
  scenario
    [ Setup "let bound = \"@bound\";";
      Setup "let left = \"@bound@old\";";
      Setup "let text = \"@bound@old @new\";";
      Setup "let right_start = left.len() + 2;";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(text);";
      Act "textarea.add_element_range(0..bound.len());";
      Act "textarea.set_cursor(left.len());";
      Check "assert_eq!( current_prefixed_token_range(&textarea, '@', \
      false), Some((right_start..text.len(), \"new\".to_string())) \
      );" ]

(* src/bottom_pane/chat_composer/completion_target_tests.rs:56 *)
let current_prefixed_token_prefers_right_at_token_start () =
  scenario
    [ Setup "let text = \"$old $new\";";
      Setup "let right_start = \"$old \".len();";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(text);";
      Act "textarea.set_cursor(right_start);";
      Check "assert_eq!( current_prefixed_token_range(&textarea, '$', \
      true), Some((right_start..text.len(), \"new\".to_string())) );" ]

(* src/bottom_pane/chat_composer/completion_target_tests.rs:70 *)
let current_prefixed_token_falls_back_from_bound_at_token_on_right () =
  scenario
    [ Setup "let text = \"@left @bound\";";
      Setup "let bound_start = text.find(\"@bound\").expect(\"bound \
      mention\");";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(text);";
      Act "textarea.add_element_range(bound_start..text.len());";
      Act "textarea.set_cursor(\"@left \".len());";
      Check "assert_eq!( current_prefixed_token_range(&textarea, '@', \
      true), Some((0..\"@left\".len(), \"left\".to_string())) );" ]

(* src/bottom_pane/chat_composer/completion_target_tests.rs:85 *)
let current_prefixed_token_falls_back_from_bound_dollar_suffix_on_right () =
  scenario
    [ Check "for suffix in [\"/path\", \".config\"] { let text = \
      format!(\"$left $bound{suffix}\"); let bound_start = \
      text.find(\"$bound\").expect(\"bound skill mention\"); let \
      bound_end = bound_start + \"$bound\".len(); let mut textarea = \
      TextArea::new(); texta ..." ]

(* src/bottom_pane/chat_composer/completion_target_tests.rs:103 *)
let current_prefixed_token_targets_later_segment_between_bound_elements () =
  scenario
    [ Setup "let text = \"$bound1$one$bound2$two$bound3\";";
      Setup "let bound2_start = text.find(\"$bound2\").expect(\"second \
      bound mention\");";
      Setup "let two_start = text.find(\"$two\").expect(\"later plaintext \
      target\");";
      Setup "let bound3_start = text.find(\"$bound3\").expect(\"third bound \
      mention\");";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(text);";
      Act "textarea.add_element_range(0..\"$bound1\".len());";
      Act "textarea.add_element_range(bound2_start..two_start);";
      Act "textarea.add_element_range(bound3_start..text.len());";
      Act "textarea.set_cursor(two_start + \"$t\".len());";
      Check "assert_eq!( current_prefixed_token_range(&textarea, '$', \
      true), Some((two_start..bound3_start, \"two\".to_string())) );" ]

(* src/bottom_pane/chat_composer/completion_target_tests.rs:122 *)
let current_prefixed_token_bounds_right_candidate_before_bound_element () =
  scenario
    [ Setup "let text = \"continue @other@bound\";";
      Setup "let other_start = text.find(\"@other\").expect(\"editable \
      mention\");";
      Setup "let bound_start = text.find(\"@bound\").expect(\"bound \
      mention\");";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(text);";
      Act "textarea.add_element_range(bound_start..text.len());";
      Act "textarea.set_cursor(other_start);";
      Check "assert_eq!( current_prefixed_token_range(&textarea, '@', \
      false), Some((other_start..bound_start, \
      \"other\".to_string())) );" ]

(* src/bottom_pane/chat_composer/completion_target_tests.rs:138 *)
let current_prefixed_token_stops_before_overlapping_element () =
  scenario
    [ Setup "let editable = \"$other\";";
      Setup "let placeholder = \"[Pasted Content 1001 chars]\";";
      Setup "let text = format!(\"{editable}{placeholder}\");";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(&text);";
      Act "textarea.add_element_range(editable.len()..text.len());";
      Act "textarea.set_cursor(editable.len());";
      Check "assert_eq!( current_prefixed_token_range(&textarea, '$', \
      true), Some((0..editable.len(), \"other\".to_string())) );" ]

(* src/bottom_pane/chat_composer/completion_target_tests.rs:154 *)
let current_prefixed_token_stops_at_trailing_space_before_line_break () =
  scenario
    [ Setup "let text = \"$figma \\nnext\";";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(text);";
      Act "textarea.set_cursor(\"$figma \".len());";
      Check "assert_eq!( current_prefixed_token_range(&textarea, '$', \
      true), None );" ]

(* src/bottom_pane/chat_composer/completion_target_tests.rs:167 *)
let current_prefixed_token_keeps_nested_dollar_prefix_in_same_token () =
  scenario
    [ Setup "let text = \"$HOME/$USER\";";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(text);";
      Act "textarea.set_cursor(text.find(\"$USER\").expect(\"nested \
      prefix present\"));";
      Check "assert_eq!( current_prefixed_token_range(&textarea, '$', \
      true), Some((0..text.len(), \"HOME/$USER\".to_string())) );" ]

(* src/bottom_pane/chat_composer/completion_target_tests.rs:180 *)
let typed_qualified_suffix_preserves_bound_plain_mention () =
  scenario
    [ Setup "let bound = \"$google-calendar\";";
      Setup "let text = \"$google-calendar:availability\";";
      Setup "let mut textarea = TextArea::new();";
      Act "textarea.insert_str(text);";
      Act "textarea.add_element_range(0..bound.len());";
      Act "textarea.set_cursor(text.len());";
      Setup "let (range, token) = current_prefixed_token_range(&textarea, \
      '$', true) .expect(\"dollar token should be present\");";
      Check "assert_eq!((range.clone(), token.as_str()), (0..text.len(), \
      &text[1..]));";
      Check "assert!(!prefixed_token_range_is_editable( &textarea, '$', \
      &range, &token, ));" ]

(* src/bottom_pane/chat_composer/completion_target_tests.rs:199 *)
let dollar_query_classifies_shell_and_skill_syntax () =
  scenario
    [ Check "assert!(!dollar_query_is_completable(\"{CODEX_HOME}/config.toml\"));";
      Check "assert!(!dollar_query_is_completable(\"(pwd)\"));";
      Check "assert!(dollar_query_is_completable(\"home:search\"));";
      Check "assert!(dollar_query_is_completable(\"home\"));";
      Check "assert!(!dollar_query_is_completable(\"HOME\"));";
      Check "for query in [\"0\", \"1\", \"12\", \"-\", \"_\"] { \
      assert!(!dollar_query_is_completable(query)); assert_eq!( \
      dollar_query_kind(query), \
      DollarQueryKind::DefiniteShellParameter ); }";
      Check "for query in [\"1_suffix\", \"1foo\", \"-x\"] { \
      assert!(!dollar_query_is_completable(query)); assert_eq!( \
      dollar_query_kind(query), \
      DollarQueryKind::AmbiguousShellParameter ); }" ]

(* ---- src/bottom_pane/chat_composer/edit_history_tests.rs ---- *)

(* src/bottom_pane/chat_composer/edit_history_tests.rs:25 *)
let vim_composer () =
  scenario
    [ Setup "let (mut composer, _receiver) = new_test_composer();";
      Act "composer.set_disable_paste_burst( true);";
      Act "composer.set_text_content(text.to_owned(), Vec::new(), \
      Vec::new());";
      Act "composer.set_vim_enabled( true);";
      Act "composer.draft.textarea.set_cursor( 0);";
      Act "composer" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:49 *)
let ctrl_r () =
  scenario
    [ Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::CONTROL));" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:54 *)
let only_a_shell_prefix_cancels_an_implicit_paste () =
  scenario
    [ Check "for (text, motion, command) in [(\"find!\", \"f!\", \"0i!\"), \
      (\"\", \"\", \"!\")] { let mut composer = vim_composer(text); \
      let cancel = tokio_util::sync::CancellationToken::new(); \
      composer.reserve_image_paste(cancel.clone(), true); keys(&mut \
      compos ..." ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:67 *)
let undo_and_redo_group_complete_vim_edits () =
  scenario
    [ Check "for (original, command, edited) in [ (\"one two\", \"cwX\", \
      \"X two\"), (\"abc\", \"iXYZ\", \"XYZabc\"), (\"\", \
      \"i/review\", \"/review\"), (\"one two\", \"c/two\\nX\", \
      \"Xtwo\"), (\"one two\", \"d/two\\n\", \"two\"), (\"abc-def\", \
      \"df-\", \"def\"), (\"abc-def\", \"cf-X\", \"Xde ..." ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:101 *)
let recovered_answers_undo_as_one_vim_edit () =
  scenario
    [ Check "for answer in [ \"answer\".to_owned(), \
      \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 1), ] { let mut \
      composer = vim_composer(\"abc\"); keys(&mut composer, \"iX\"); \
      escape(&mut composer); let before = composer.draft_snapshot(); \
      composer.append_recove ...";
      Check "for command in [\"!echo\", \"/diff\"] { let mut composer = \
      vim_composer(command); let before = composer.draft_snapshot(); \
      composer.append_recovered_drafts(\"answer\"); \
      assert_eq!(composer.current_text(), \
      format!(\"\\\\{command}\\n\\nanswer\")); keys ...";
      Setup "let mut composer = vim_composer(\"echo\");";
      Act "composer.draft.is_bash_mode = true;";
      Setup "let before = composer.draft_snapshot();";
      Act "composer.append_recovered_drafts(\"answer\");";
      Check "assert_eq!(composer.current_text(), \
      \"\\\\!echo\\n\\nanswer\");";
      Act "keys(&mut composer, \"u\");";
      Check "assert_eq!(composer.draft_snapshot(), before);";
      Act "snapshot_composer_state_with_width( \
      \"recovered_answer_cancels_vim_search\", 40, false, |composer| \
      { composer.set_disable_paste_burst( true); \
      composer.set_text_content(\"existing draft\".into(), \
      Vec::new(), Vec::new()); composer.set_vim_enab ..." ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:211 *)
let undo_preserves_repeat_and_pending_operator_bindings () =
  scenario
    [ Setup "let mut composer = vim_composer(\"alpha beta gamma\");";
      Act "keys(&mut composer, \"dw.u\");";
      Check "assert_eq!(composer.current_text(), \"beta gamma\");";
      Act "keys(&mut composer, \"u.\");";
      Check "assert_eq!(composer.current_text(), \"beta gamma\");";
      Setup "let mut composer = vim_composer(\"one two\");";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "keymap.vim_operator.motion_word_forward = \
      vec![crate::key_hint::plain(KeyCode::Char('u'))];";
      Act "composer.set_keymap_bindings(&keymap);";
      Act "keys(&mut composer, \"duu\");";
      Check "assert_eq!(composer.current_text(), \"one two\");" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:227 *)
let undo_and_redo_preserve_confirmed_vim_search () =
  scenario
    [ Setup "let mut composer = vim_composer(\"alpha beta alpha\");";
      Act "keys(&mut composer, \"/alpha\\n0xun\");";
      Check "assert_eq!( (composer.current_text(), composer.cursor()), \
      (\"alpha beta alpha\".to_owned(), 11) );";
      Act "keys(&mut composer, \"0\");";
      Act "composer.handle_paste(\"Z\".to_owned());";
      Act "keys(&mut composer, \"n\");";
      Check "assert_eq!( (composer.current_text(), composer.cursor()), \
      (\"Zalpha beta alpha\".to_owned(), 12) );";
      Act "keys(&mut composer, \"u\");";
      Act "ctrl_r(&mut composer);";
      Act "keys(&mut composer, \"n\");";
      Check "assert_eq!( (composer.current_text(), composer.cursor()), \
      (\"Zalpha beta alpha\".to_owned(), 1) );" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:252 *)
let externally_canceled_search_operator_finishes_the_undo_transaction () =
  scenario
    [ Setup "let mut composer = vim_composer(\"abc\");";
      Act "keys(&mut composer, \"xd/\");";
      Check "assert!(composer.cancel_vim_search());";
      Act "keys(&mut composer, \"uxu\");";
      Check "assert_eq!(composer.current_text(), \"abc\");";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.current_text(), \"bc\");" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:263 *)
let normal_mode_explicit_paste_is_its_own_edit_and_replaces_stale_redo () =
  scenario
    [ Setup "let mut composer = vim_composer(\"abc\");";
      Act "keys(&mut composer, \"x\");";
      Act "composer.handle_paste(\"Z\".to_owned());";
      Check "assert_eq!(composer.current_text(), \"Zbc\");";
      Act "keys(&mut composer, \"u\");";
      Check "assert_eq!(composer.current_text(), \"bc\");";
      Act "keys(&mut composer, \"u\");";
      Check "assert_eq!(composer.current_text(), \"abc\");";
      Act "composer.handle_paste(\"Z\".to_owned());";
      Check "assert_eq!(composer.current_text(), \"Zabc\");";
      Check "assert!(composer.edit_history.redo.is_empty());";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.current_text(), \"Zabc\");";
      Check "assert!(!composer.history_search_active());";
      Act "keys(&mut composer, \"u\");";
      Check "assert_eq!(composer.current_text(), \"abc\");";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.current_text(), \"Zabc\");" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:286 *)
let normal_mode_direct_insert_and_image_attachment_are_undoable () =
  scenario
    [ Setup "let mut composer = vim_composer(\"abc\");";
      Act "keys(&mut composer, \"xu\");";
      Act "composer.insert_str(\"Z\");";
      Check "assert_eq!(composer.current_text(), \"Zabc\");";
      Check "assert!(composer.edit_history.redo.is_empty());";
      Act "keys(&mut composer, \"u\");";
      Check "assert_eq!(composer.current_text(), \"abc\");";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.current_text(), \"Zabc\");";
      Act "keys(&mut composer, \"u\");";
      Setup "let path = PathBuf::from(\"example.png\");";
      Act "composer.attach_image(path.clone());";
      Setup "let with_image = composer.draft_snapshot();";
      Check "assert_eq!(composer.local_image_paths(), vec![path]);";
      Check "assert!(composer.edit_history.redo.is_empty());";
      Act "keys(&mut composer, \"u\");";
      Check "assert_eq!(composer.current_text(), \"abc\");";
      Check "assert!(composer.local_image_paths().is_empty());";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.draft_snapshot(), with_image);";
      Act "keys(&mut composer, \"u\\nABC\");";
      Check "assert_eq!(composer.current_text(), \"ABC\");";
      Act "escape(&mut composer);";
      Act "keys(&mut composer, \"u\");";
      Check "assert!(composer.is_empty());";
      Act "keys(&mut composer, \"u\");";
      Check "assert!(composer.is_empty());" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:318 *)
let deleting_a_selected_remote_image_is_one_undoable_vim_edit () =
  scenario
    [ Check "for key in [KeyCode::Delete, KeyCode::Backspace] { let mut \
      composer = vim_composer(\"abc\"); let url = \
      Arc::from(\"https://example.com/remote.png\"); \
      composer.set_remote_image_urls(vec![Arc::clone(&url)]); \
      keys(&mut composer, \"xu\"); assert_e ..." ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:340 *)
let direct_edits_join_the_active_vim_insert_transaction () =
  scenario
    [ Setup "let mut composer = vim_composer(\"abc\");";
      Act "composer.enable_vim_in_insert_mode();";
      Act "composer.handle_paste(\"ABC\".to_owned());";
      Act "composer.attach_image(PathBuf::from(\"example.png\"));";
      Act "keys(&mut composer, \"D\");";
      Act "escape(&mut composer);";
      Setup "let edited = composer.draft_snapshot();";
      Check "assert_eq!(composer.edit_history.undo.len(), 1);";
      Act "keys(&mut composer, \"u\");";
      Check "assert_eq!(composer.current_text(), \"abc\");";
      Check "assert!(composer.local_image_paths().is_empty());";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.draft_snapshot(), edited);" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:357 *)
let vim_search_query_paste_does_not_invalidate_draft_redo () =
  scenario
    [ Setup "let mut composer = vim_composer(\"alpha beta alpha\");";
      Act "keys(&mut composer, \"xu/\");";
      Act "composer.handle_paste(\"beta\".to_owned());";
      Check "assert_eq!(composer.current_text(), \"alpha beta alpha\");";
      Check "assert_eq!( \
      composer.draft.textarea.vim_query().unwrap().editor.text(), \
      \"beta\" );";
      Check "assert!(composer.edit_history.pending.is_none());";
      Act "escape(&mut composer);";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.current_text(), \"lpha beta alpha\");" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:374 *)
let vim_redo_keeps_its_binding_when_history_is_empty () =
  scenario
    [ Setup "let mut composer = vim_composer(\"abc\");";
      Setup "let before = composer.draft_snapshot();";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.draft_snapshot(), before);";
      Check "assert!(!composer.history_search_active());";
      Act "keys(&mut composer, \"xu\");";
      Check "assert_eq!(composer.current_text(), \"abc\");";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.current_text(), \"bc\");";
      Check "assert!(!composer.history_search_active());";
      Setup "let after = composer.draft_snapshot();";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.draft_snapshot(), after);";
      Check "assert!(composer.draft.textarea.is_vim_normal_mode());";
      Check "assert!(!composer.history_search_active());";
      Act "super::super::tests::snapshot_composer_state_with_width( \
      \"vim_empty_redo_stays_normal\", 60, true, |target| *target = \
      composer, );";
      Setup "let original = \"a\".repeat(super::MAX_UNDO_BYTES / 2 + 1);";
      Setup "let mut composer = vim_composer(&original);";
      Act "keys(&mut composer, \"xu\");";
      Check "for command in [\"d\", \"i\"] { keys(&mut composer, command); \
      escape(&mut composer); \
      assert_eq!(composer.edit_history.redo.len(), 1); }";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.current_text(), original[1..]);";
      Check "assert!(!composer.history_search_active());";
      Act "keys(&mut composer, \"uiZ\");";
      Act "escape(&mut composer);";
      Check "assert!(composer.edit_history.redo.is_empty());";
      Act "keys(&mut composer, \"x\");";
      Check "assert_eq!(composer.edit_history.undo.len(), 1);";
      Act "keys(&mut composer, \"u\");";
      Check "assert_eq!(composer.current_text(), format!(\"Z{original}\"));" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:419 *)
let ctrl_r_searches_history_in_insert_and_non_vim_modes () =
  scenario
    [ Setup "let mut composer = vim_composer(\"draft\");";
      Act "keys(&mut composer, \"i\");";
      Act "ctrl_r(&mut composer);";
      Check "assert!(composer.history_search_active());";
      Act "escape(&mut composer);";
      Check "assert_eq!(composer.draft.textarea.vim_mode_label(), \
      Some(\"Insert\"));";
      Act "composer.set_vim_enabled( false);";
      Act "ctrl_r(&mut composer);";
      Check "assert!(composer.history_search_active());" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:433 *)
let removing_the_shell_prefix_is_its_own_undoable_edit () =
  scenario
    [ Setup "let mut composer = vim_composer(\"\");";
      Act "keys(&mut composer, \"!foo\");";
      Act "escape(&mut composer);";
      Act "keys(&mut composer, \"0\");";
      Setup "let before = composer.draft_snapshot();";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.current_text(), \"foo\");";
      Act "keys(&mut composer, \"u\");";
      Check "assert_eq!(composer.draft_snapshot(), before);" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:446 *)
let canceled_reverse_history_preview_preserves_vim_undo_and_repeat () =
  scenario
    [ Setup "let mut composer = vim_composer(\"alpha beta alpha\");";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal) .redo \
      .clear();";
      Act "composer.set_keymap_bindings(&keymap);";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"archived \
      prompt\".to_owned()));";
      Act "keys(&mut composer, \"/alpha\\n0x\");";
      Act "ctrl_r(&mut composer);";
      Act "keys(&mut composer, \"archive\");";
      Check "assert_eq!(composer.current_text(), \"archived prompt\");";
      Act "escape(&mut composer);";
      Check "assert_eq!(composer.current_text(), \"lpha beta alpha\");";
      Act "keys(&mut composer, \"u\");";
      Check "assert_eq!(composer.current_text(), \"alpha beta alpha\");";
      Act "keys(&mut composer, \".\");";
      Check "assert_eq!(composer.current_text(), \"lpha beta alpha\");";
      Act "keys(&mut composer, \"n\");";
      Check "assert_eq!(composer.cursor(), 10);" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:471 *)
let canceled_history_preview_preserves_active_vim_commands () =
  scenario
    [ Check "for query in [\"\", \"archive\", \"missing\"] { for (command, \
      edited) in [ (\"iX\", \"XYalpha beta\"), (\"cwX\", \"XY \
      beta\"), (\"RX\", \"XYpha beta\"), ] { let mut composer = \
      vim_composer(\"alpha beta\"); composer .history \
      .record_local_submission(HistoryE ..." ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:501 *)
let accepted_reverse_history_preview_starts_a_fresh_vim_edit_history () =
  scenario
    [ Setup "let mut composer = vim_composer(\"abc\");";
      Act "composer .history \
      .record_local_submission(HistoryEntry::new(\"archived \
      prompt\".to_owned()));";
      Act "keys(&mut composer, \"xiX\");";
      Act "ctrl_r(&mut composer);";
      Act "keys(&mut composer, \"archive\\n\");";
      Check "assert_eq!(composer.current_text(), \"archived prompt\");";
      Check "assert!(!composer.history_search_active());";
      Act "escape(&mut composer);";
      Act "keys(&mut composer, \"u.\");";
      Check "assert_eq!(composer.current_text(), \"archived prompt\");" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:517 *)
let undo_and_redo_use_configured_bindings_and_support_unbinding () =
  scenario
    [ Setup "let mut composer = vim_composer(\"abc\");";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal).undo = \
      vec![crate::key_hint::plain(KeyCode::Char('z'))];";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal).redo = \
      vec![crate::key_hint::plain(KeyCode::Char('v'))];";
      Act "composer.set_keymap_bindings(&keymap);";
      Act "keys(&mut composer, \"xu\");";
      Check "assert_eq!(composer.current_text(), \"bc\");";
      Act "keys(&mut composer, \"z\");";
      Check "assert_eq!(composer.current_text(), \"abc\");";
      Act "keys(&mut composer, \"v\");";
      Check "assert_eq!(composer.current_text(), \"bc\");";
      Act "keys(&mut composer, \"z\");";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal) .undo \
      .clear();";
      Act "std::sync::Arc::make_mut(&mut keymap.vim_normal) .redo \
      .clear();";
      Act "composer.set_keymap_bindings(&keymap);";
      Act "keys(&mut composer, \"xzv\");";
      Check "assert_eq!(composer.current_text(), \"bc\");";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.composer.history_search_previous = \
      Some(KeybindingsSpec::One(KeybindingSpec(\"u\".to_owned())));";
      Act "composer.set_keymap_bindings(&RuntimeKeymap::from_config(&config).unwrap());";
      Act "keys(&mut composer, \"u\");";
      Check "assert!(composer.history_search_active());";
      Act "escape(&mut composer);";
      Act "config.vim_normal.undo = \
      Some(KeybindingsSpec::One(KeybindingSpec(\"u\".to_owned())));";
      Act "composer.set_keymap_bindings(&RuntimeKeymap::from_config(&config).unwrap());";
      Act "keys(&mut composer, \"u\");";
      Check "assert!(!composer.history_search_active());";
      Setup "let mut composer = vim_composer(\"abc\");";
      Act "keys(&mut composer, \"xu\");";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.composer.history_search_previous = \
      Some(KeybindingsSpec::One(KeybindingSpec(\"ctrl-r\".to_owned())));";
      Act "composer.set_keymap_bindings(&RuntimeKeymap::from_config(&config).unwrap());";
      Act "ctrl_r(&mut composer);";
      Check "assert!(composer.history_search_active());";
      Act "escape(&mut composer);";
      Act "config.vim_normal.redo = \
      Some(KeybindingsSpec::One(KeybindingSpec(\"ctrl-r\".to_owned())));";
      Act "composer.set_keymap_bindings(&RuntimeKeymap::from_config(&config).unwrap());";
      Act "ctrl_r(&mut composer);";
      Check "assert!(!composer.history_search_active());";
      Check "assert_eq!(composer.current_text(), \"bc\");";
      Act "ctrl_r(&mut composer);";
      Check "assert!(!composer.history_search_active());";
      Setup "let mut composer = vim_composer(\"abc\");";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.composer.submit = \
      Some(KeybindingsSpec::One(KeybindingSpec(\"u\".to_owned())));";
      Act "composer.set_keymap_bindings(&RuntimeKeymap::from_config(&config).unwrap());";
      Check "assert_eq!( composer \
      .handle_key_event(KeyEvent::new(KeyCode::Char('u'), \
      KeyModifiers::NONE)) .0, InputResult::Submitted { text: \
      \"abc\".to_owned(), text_elements: Vec::new() } );" ]

(* src/bottom_pane/chat_composer/edit_history_tests.rs:587 *)
let undo_and_redo_restore_deleted_large_paste_payload () =
  scenario
    [ Setup "let mut composer = vim_composer(\"alpha \");";
      Act "composer.draft.textarea.set_cursor(\"alpha \".len());";
      Act "keys(&mut composer, \"i\");";
      Setup "let pasted = \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 1);";
      Act "composer.handle_paste(pasted.clone());";
      Act "escape(&mut composer);";
      Setup "let before = composer.draft_snapshot();";
      Act "keys(&mut composer, \"x\");";
      Check "assert_eq!(composer.current_text(), \"alpha \");";
      Check "assert!(composer.draft.pending_pastes.is_empty());";
      Act "keys(&mut composer, \"u\");";
      Check "assert_eq!(composer.draft_snapshot(), before);";
      Check "assert_eq!( composer.current_text_with_pending(), \
      format!(\"alpha {pasted}\") );";
      Act "ctrl_r(&mut composer);";
      Check "assert_eq!(composer.current_text(), \"alpha \");";
      Check "assert!(composer.draft.pending_pastes.is_empty());" ]

let all_scenarios =
  [ parent_owned_thread_allows_local_commands ();
    parent_owned_thread_allows_safe_command_selected_from_prefix ();
    left_navigates_only_from_an_empty_prompt ();
    left_respects_attachments_pastes_and_other_input_surfaces ();
    agents_navigation_hint_snapshots ();
    left_respects_editor_and_edit_history_remaps ();
    text_entry_keeps_ctrl_b_in_the_editor ();
    vim_h_opens_agents_only_from_empty_normal_mode ();
    vim_horizontal_agents_navigation_respects_remaps ();
    vim_navigation_yields_to_shell_entry ();
    vim_h_preserves_configured_composer_shortcut ();
    read_only_vim_navigation_preserves_arrow_and_motion_remaps ();
    blockquote_paste_continues_current_line_prefix ();
    blockquote_paste_uses_cursor_line_and_preserves_suffix ();
    blockquote_paste_large_expands_quoted_text_on_submit ();
    blockquote_paste_rendered ();
    blockquote_paste_replacing_selected_prefix_stays_literal ();
    blockquote_paste_embedded_answer_starts_next_block ();
    blockquote_paste_embedded_answer_rendered ();
    current_prefixed_token_affinity_does_not_cross_line_break ();
    current_prefixed_token_affinity_does_not_cross_separator_before_plain_text ();
    current_prefixed_token_prefers_right_after_adjacent_target ();
    current_prefixed_token_prefers_right_at_token_start ();
    current_prefixed_token_falls_back_from_bound_at_token_on_right ();
    current_prefixed_token_falls_back_from_bound_dollar_suffix_on_right ();
    current_prefixed_token_targets_later_segment_between_bound_elements ();
    current_prefixed_token_bounds_right_candidate_before_bound_element ();
    current_prefixed_token_stops_before_overlapping_element ();
    current_prefixed_token_stops_at_trailing_space_before_line_break ();
    current_prefixed_token_keeps_nested_dollar_prefix_in_same_token ();
    typed_qualified_suffix_preserves_bound_plain_mention ();
    dollar_query_classifies_shell_and_skill_syntax ();
    vim_composer ();
    ctrl_r ();
    only_a_shell_prefix_cancels_an_implicit_paste ();
    undo_and_redo_group_complete_vim_edits ();
    recovered_answers_undo_as_one_vim_edit ();
    undo_preserves_repeat_and_pending_operator_bindings ();
    undo_and_redo_preserve_confirmed_vim_search ();
    externally_canceled_search_operator_finishes_the_undo_transaction ();
    normal_mode_explicit_paste_is_its_own_edit_and_replaces_stale_redo ();
    normal_mode_direct_insert_and_image_attachment_are_undoable ();
    deleting_a_selected_remote_image_is_one_undoable_vim_edit ();
    direct_edits_join_the_active_vim_insert_transaction ();
    vim_search_query_paste_does_not_invalidate_draft_redo ();
    vim_redo_keeps_its_binding_when_history_is_empty ();
    ctrl_r_searches_history_in_insert_and_non_vim_modes ();
    removing_the_shell_prefix_is_its_own_undoable_edit ();
    canceled_reverse_history_preview_preserves_vim_undo_and_repeat ();
    canceled_history_preview_preserves_active_vim_commands ();
    accepted_reverse_history_preview_starts_a_fresh_vim_edit_history ();
    undo_and_redo_use_configured_bindings_and_support_unbinding ();
    undo_and_redo_restore_deleted_large_paste_payload () ]

(* ---- executable semantic pins ---- *)
(* Blockquote paste continuation and dollar-query
   classification (blockquote_paste_tests.rs,
   completion_target_tests.rs): quoted multiline paste
   gains "> " after every newline with one trailing
   newline stripped; shell parameters are not
   completable, lowercase/colon names are. *)
let composer_agents_blockquote_pin =
  let module T = Codex_composer_completion_paste in
  T.blockquote_paste_transform ~enabled:true ~is_shell:false
    ~current_line:"> quoted" "one\ntwo\n"
  = Some "one\n> two"
  && T.blockquote_paste_transform ~enabled:true
       ~is_shell:false ~current_line:"plain" "one\ntwo"
     = None
  && not (T.dollar_query_is_completable "{CODEX_HOME}/config.toml")
  && not (T.dollar_query_is_completable "(pwd)")
  && T.dollar_query_is_completable "home:search"
  && T.dollar_query_is_completable "home"
  && not (T.dollar_query_is_completable "HOME")
  && List.for_all
       (fun q ->
         T.dollar_query_kind q = T.Definite_shell_parameter)
       [ "0"; "1"; "12"; "-"; "_" ]
  && List.for_all
       (fun q ->
         T.dollar_query_kind q = T.Ambiguous_shell_parameter)
       [ "1_suffix"; "1foo"; "-x" ]
