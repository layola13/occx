(* Chat-composer at-token, paste-burst and submit checks: body transcription.
   Upstream: src/bottom_pane/chat_composer.rs
   at 52baeae (51 declarations), as ordered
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

(* src/bottom_pane/chat_composer.rs:8111 *)
let test_current_at_token_basic_cases () =
  scenario
    [ Setup "let test_cases = vec![ (\"@hello\", 3, \
      Some(\"hello\".to_string()), \"Basic ASCII token\"), ( \
      \"@file.txt\", 4, Some(\"file.txt\".to_string()), \"ASCII with \
      extension\", ), ( \"hello @world test\", 8, \
      Some(\"world\".to_string()), \"ASCII token in middle\" ...";
      Check "for (input, cursor_pos, expected, description) in test_cases { \
      let mut textarea = TextArea::new(); textarea.insert_str(input); \
      textarea.set_cursor(cursor_pos); let result = \
      ChatComposer::current_at_token(&textarea); assert_eq!( result, e \
      ..." ]

(* src/bottom_pane/chat_composer.rs:8169 *)
let test_current_at_token_cursor_positions () =
  scenario
    [ Setup "let test_cases = vec![ (\"@test\", 0, Some(\"test\".to_string()), \
      \"Cursor at @\"), (\"@test\", 1, Some(\"test\".to_string()), \
      \"Cursor after @\"), (\"@test\", 5, Some(\"test\".to_string()), \
      \"Cursor at end\"), (\"@file1 @file2\", 0, \
      Some(\"file1\".to_string( ...";
      Check "for (input, cursor_pos, expected, description) in test_cases { \
      let mut textarea = TextArea::new(); textarea.insert_str(input); \
      textarea.set_cursor(cursor_pos); let result = \
      ChatComposer::current_at_token(&textarea); assert_eq!( result, e \
      ..." ]

(* src/bottom_pane/chat_composer.rs:8203 *)
let test_current_at_token_whitespace_boundaries () =
  scenario
    [ Setup "let test_cases = vec![ ( \"aaa@aaa\", 4, None, \"Connected @ \
      token - no completion by design\", ), ( \"aaa @aaa\", 5, \
      Some(\"aaa\".to_string()), \"@ token after space\", ), ( \"test \
      @file.txt\", 7, Some(\"file.txt\".to_string()), \"@ token after \
      space\" ...";
      Check "for (input, cursor_pos, expected, description) in test_cases { \
      let mut textarea = TextArea::new(); textarea.insert_str(input); \
      textarea.set_cursor(cursor_pos); let result = \
      ChatComposer::current_at_token(&textarea); assert_eq!( result, e \
      ..." ]

(* src/bottom_pane/chat_composer.rs:8260 *)
let test_current_at_token_tracks_tokens_with_second_at () =
  scenario
    [ Setup "let input = \"npx -y @kaeawc/auto-mobile@latest\";";
      Setup "let token_start = input.find(\"@kaeawc\").expect(\"scoped npm \
      package present\");";
      Setup "let version_at = input .rfind(\"@latest\") .expect(\"version \
      suffix present in scoped npm package\");";
      Setup "let test_cases = vec![ (token_start, \"Cursor at leading @\"), \
      (token_start + 8, \"Cursor inside scoped package name\"), \
      (version_at, \"Cursor at version @\"), (input.len(), \"Cursor at \
      end of token\"), ];";
      Check "for (cursor_pos, description) in test_cases { let mut textarea = \
      TextArea::new(); textarea.insert_str(input); \
      textarea.set_cursor(cursor_pos); let result = \
      ChatComposer::current_at_token(&textarea); assert_eq!( result, \
      Some(\"kaeawc/auto- ..." ]

(* src/bottom_pane/chat_composer.rs:8288 *)
let test_current_at_token_allows_file_queries_with_second_at () =
  scenario
    [ Setup "let input = \"@icons/icon@2x.png\";";
      Setup "let version_at = input .rfind(\"@2x\") .expect(\"second @ in file \
      token should be present\");";
      Setup "let test_cases = vec![ (0, \"Cursor at leading @\"), (8, \"Cursor \
      before second @\"), (version_at, \"Cursor at second @\"), \
      (input.len(), \"Cursor at end of token\"), ];";
      Check "for (cursor_pos, description) in test_cases { let mut textarea = \
      TextArea::new(); textarea.insert_str(input); \
      textarea.set_cursor(cursor_pos); let result = \
      ChatComposer::current_at_token(&textarea); assert!( \
      result.is_some(), \"Failed for ..." ]

(* src/bottom_pane/chat_composer.rs:8314 *)
let test_current_at_token_ignores_mid_word_at () =
  scenario
    [ Setup "let input = \"foo@bar\";";
      Setup "let at_pos = input.find('@').expect(\"@ present\");";
      Setup "let test_cases = vec![ (at_pos, \"Cursor at mid-word @\"), \
      (input.len(), \"Cursor at end of word containing @\"), ];";
      Check "for (cursor_pos, description) in test_cases { let mut textarea = \
      TextArea::new(); textarea.insert_str(input); \
      textarea.set_cursor(cursor_pos); let result = \
      ChatComposer::current_at_token(&textarea); assert_eq!( result, \
      None, \"Failed for  ..." ]

(* src/bottom_pane/chat_composer.rs:8336 *)
let set_text_content_rebinds_at_sigiled_mentions () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let mention_bindings = vec![MentionBinding { sigil: '@', mention: \
      \"figma\".to_string(), path: \
      \"/tmp/user/figma/SKILL.md\".to_string(), }];";
      Act "composer.set_text_content_with_mention_bindings( \"@figma \
      please\".to_string(), Vec::new(), Vec::new(), \
      mention_bindings.clone(), );";
      Check "assert_eq!(composer.mention_bindings(), mention_bindings);";
      Setup "let history = HistoryEntry::new( \"[@Sites](plugin://sites@local) \
      and [@Sites](plugin://plugins~Plugin_sites)\" .to_string(), );";
      Act "composer.set_text_content_with_mention_bindings( history.text, \
      history.text_elements, Vec::new(), \
      history.mention_bindings.clone(), );";
      Check "assert_eq!( composer.snapshot_mention_bindings_with_ranges(), \
      (history.mention_bindings, vec![0..6, 11..17]) );" ]

(* src/bottom_pane/chat_composer.rs:8378 *)
let set_text_content_rebinds_matching_sigil_only () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let mention_bindings = vec![MentionBinding { sigil: '$', mention: \
      \"figma\".to_string(), path: \"app://figma\".to_string(), }];";
      Act "composer.set_text_content_with_mention_bindings( \"@figma then \
      $figma\".to_string(), Vec::new(), Vec::new(), \
      mention_bindings.clone(), );";
      Setup "let bound_tokens = composer .current_mention_elements() \
      .into_iter() .map(|(_, sigil, mention)| (sigil, mention)) \
      .collect::<Vec<_>>();";
      Check "assert_eq!(bound_tokens, vec![('$', \"figma\".to_string())]);";
      Check "assert_eq!(composer.mention_bindings(), mention_bindings);" ]

(* src/bottom_pane/chat_composer.rs:8411 *)
let set_text_content_rebinds_both_sigil_forms () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let mention_bindings = vec![ MentionBinding { sigil: '@', \
      mention: \"figma\".to_string(), path: \
      \"plugin://figma@test\".to_string(), }, MentionBinding { sigil: \
      '$', mention: \"figma\".to_string(), path: \
      \"app://figma\".to_string(), }, ];";
      Act "composer.set_text_content_with_mention_bindings( \"@figma then \
      $figma\".to_string(), Vec::new(), Vec::new(), \
      mention_bindings.clone(), );";
      Setup "let bound_tokens = composer .current_mention_elements() \
      .into_iter() .map(|(_, sigil, mention)| (sigil, mention)) \
      .collect::<Vec<_>>();";
      Check "assert_eq!( bound_tokens, vec![('@', \"figma\".to_string()), \
      ('$', \"figma\".to_string())] );";
      Check "assert_eq!(composer.mention_bindings(), mention_bindings);" ]

(* src/bottom_pane/chat_composer.rs:8454 *)
let set_text_content_rebinds_at_mentions_after_email_substrings () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let text = \"foo@sample.com then @sample\".to_string();";
      Setup "let mention_start = text.rfind(\"@sample\").expect(\"expected \
      bound mention token\");";
      Setup "let mention_range = mention_start..mention_start + \
      \"@sample\".len();";
      Setup "let mention_bindings = vec![MentionBinding { sigil: '@', mention: \
      \"sample\".to_string(), path: \
      \"plugin://sample@test\".to_string(), }];";
      Act "composer.set_text_content_with_mention_bindings( text, Vec::new(), \
      Vec::new(), mention_bindings.clone(), );";
      Check "assert_eq!( composer .draft .textarea .text_element_snapshots() \
      .into_iter() .map(|snapshot| snapshot.range) .collect::<Vec<_>>(), \
      vec![mention_range] );";
      Check "assert_eq!(composer.mention_bindings(), mention_bindings);" ]

(* src/bottom_pane/chat_composer.rs:8495 *)
let set_text_content_rebinds_at_mentions_after_punctuation () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let text = \"Please ask (@sample)\".to_string();";
      Setup "let mention_start = text.find(\"@sample\").expect(\"expected \
      bound mention token\");";
      Setup "let mention_range = mention_start..mention_start + \
      \"@sample\".len();";
      Setup "let mention_bindings = vec![MentionBinding { sigil: '@', mention: \
      \"sample\".to_string(), path: \
      \"plugin://sample@test\".to_string(), }];";
      Act "composer.set_text_content_with_mention_bindings( text, Vec::new(), \
      Vec::new(), mention_bindings.clone(), );";
      Check "assert_eq!( composer .draft .textarea .text_element_snapshots() \
      .into_iter() .map(|snapshot| snapshot.range) .collect::<Vec<_>>(), \
      vec![mention_range] );";
      Check "assert_eq!(composer.mention_bindings(), mention_bindings);" ]

(* src/bottom_pane/chat_composer.rs:8535 *)
let bound_at_mentions_do_not_block_arrow_navigation () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content_with_mention_bindings( \"go @figma \
      now\".to_string(), Vec::new(), Vec::new(), vec![MentionBinding { \
      sigil: '@', mention: \"figma\".to_string(), path: \
      \"plugin://figma@debug\".to_string(), }], );";
      Act "composer.draft.textarea.set_cursor(\"go\".len());";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Right, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"go\".len() + 1);";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Right, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"go \
      @figma\".len());";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Left, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"go \".len());";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Left, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.cursor(), \"go\".len());";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));" ]

(* src/bottom_pane/chat_composer.rs:8580 *)
let restored_bound_at_mentions_do_not_open_mention_popup () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Check "for (text, move_cursor_to_end) in [ (\"@sample\".to_string(), \
      false), (\"Please ask @sample.\".to_string(), true), ] { let (tx, \
      _rx) = unbounded_channel::<AppEvent>(); let sender = \
      AppEventSender::new(tx); let mut composer = ChatComposer::ne ..." ]

(* src/bottom_pane/chat_composer.rs:8637 *)
let enter_submits_when_file_popup_has_no_selection () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let input = \"npx -y @kaeawc/auto-mobile@latest\";";
      Act "composer.draft.textarea.insert_str(input);";
      Act "composer.draft.textarea.set_cursor(input.len());";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, ActivePopup::File(_)));";
      Setup "let (result, consumed) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(consumed);";
      Check "match result { InputResult::Submitted { text, .. } => \
      assert_eq!(text, input), _ => panic!(\"expected Submitted\"), }" ]

(* src/bottom_pane/chat_composer.rs:8669 *)
let enter_submits_when_unified_mention_popup_has_no_selection () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_mentions_v2_enabled( true);";
      Setup "let input = \"npx -y @kaeawc/auto-mobile@latest\";";
      Act "composer.draft.textarea.insert_str(input);";
      Act "composer.draft.textarea.set_cursor(input.len());";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::MentionV2(_)));";
      Setup "let (result, consumed) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(consumed);";
      Check "match result { InputResult::Submitted { text, .. } => \
      assert_eq!(text, input), _ => panic!(\"expected Submitted\"), }" ]

(* src/bottom_pane/chat_composer.rs:8705 *)
let ascii_prefix_survives_non_ascii_followup () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('1'), \
      KeyModifiers::NONE));";
      Check "assert!(composer.is_in_paste_burst());";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('あ'), \
      KeyModifiers::NONE));";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Submitted { text, .. } => \
      assert_eq!(text, \"1あ\"), _ => panic!(\"expected Submitted\"), }" ]

(* src/bottom_pane/chat_composer.rs:8736 *)
let non_ascii_char_inserts_immediately_without_burst_state () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('あ'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"あ\");";
      Check "assert!(!composer.is_in_paste_burst());" ]

(* src/bottom_pane/chat_composer.rs:8760 *)
let non_ascii_burst_buffers_enter_and_flushes_multiline () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer .draft .paste_burst \
      .begin_with_retro_grabbed(String::new(), Instant::now());";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('你'), \
      KeyModifiers::NONE));";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('好'), \
      KeyModifiers::NONE));";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('h'), \
      KeyModifiers::NONE));";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), \
      KeyModifiers::NONE));";
      Check "assert!(composer.draft.textarea.text().is_empty());";
      Setup "let _ = flush_after_paste_burst(&mut composer);";
      Check "assert_eq!(composer.draft.textarea.text(), \"你好\\nhi\");" ]

(* src/bottom_pane/chat_composer.rs:8794 *)
let non_ascii_burst_preserves_ideographic_space_and_ascii () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer .draft .paste_burst \
      .begin_with_retro_grabbed(String::new(), Instant::now());";
      Act "for ch in ['你', ' ', '好'] { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NONE)); } let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "for ch in ['h', 'i'] { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NONE)); } \
      assert!(composer.draft.textarea.text().is_empty());";
      Setup "let _ = flush_after_paste_burst(&mut composer);";
      Check "assert_eq!(composer.draft.textarea.text(), \"你 好\\nhi\");" ]

(* src/bottom_pane/chat_composer.rs:8831 *)
let non_ascii_burst_buffers_large_multiline_mixed_ascii_and_unicode () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Act "const LARGE_MIXED_PAYLOAD: &str = \"天地玄黄 宇宙洪荒\\n\\ 日月盈昃 辰宿列张\\n\\ \
      寒来暑往 秋收冬藏\\n\\ \\n\\ 你好世界 编码测试\\n\\ 汉字处理 UTF-8\\n\\ 终端显示 正确无误\\n\\ \
      \\n\\ 风吹竹林 月照大江\\n\\ 白云千载 青山依旧\\n\\ 程序员 与 Unicode 同行\";";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer .draft .paste_burst \
      .begin_with_retro_grabbed(String::new(), Instant::now());";
      Check "for ch in LARGE_MIXED_PAYLOAD.chars() { let code = if ch == '\\n' \
      { KeyCode::Enter } else { KeyCode::Char(ch) }; let _ = \
      composer.handle_key_event(KeyEvent::new(code, \
      KeyModifiers::NONE)); } \
      assert!(composer.draft.textarea.text().is_empty ...";
      Setup "let _ = flush_after_paste_burst(&mut composer);";
      Check "assert_eq!(composer.draft.textarea.text(), LARGE_MIXED_PAYLOAD);" ]

(* src/bottom_pane/chat_composer.rs:8836 *)
let large_mixed_payload_const = "const LARGE_MIXED_PAYLOAD: &str = \"天地玄黄 宇宙洪荒\\n\\ 日月盈昃 辰宿列张\\n\\ 寒来暑往 秋收冬藏\\n\\ \\n\\ 你好世界 编码测试\\n\\ 汉字处理 UTF-8\\n\\ 终端显示 正确无误\\n\\ \\n\\ 风吹竹林 月照大江\\n\\ 白云千载 青山依旧\\n\\ 程序员 与 Unicode 同行\";"

(* src/bottom_pane/chat_composer.rs:8881 *)
let ascii_burst_treats_enter_as_newline_even_when_parent_owned () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Check "for parent_owned in [false, true] { let (mut composer, _rx) = \
      new_test_composer(); if parent_owned { \
      composer.set_parent_owned_thread(); } let mut now = \
      Instant::now(); let step = Duration::from_millis(1); let _ = \
      composer.handle_input_b ..." ]

(* src/bottom_pane/chat_composer.rs:8931 *)
let queued_submission_flushes_ascii_burst_instead_of_inserting_newline () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let mut now = Instant::now();";
      Setup "let step = Duration::from_millis(1);";
      Check "for ch in ['h', 'i'] { let _ = \
      composer.handle_input_basic_with_time( \
      KeyEvent::new(KeyCode::Char(ch), KeyModifiers::NONE), now, ); now \
      += step; } assert!(composer.is_in_paste_burst());";
      Setup "let (result, _) = composer.handle_submission_with_time( true, \
      now);";
      Check "assert_eq!( result, InputResult::Queued { text: \
      \"hi\".to_string(), text_elements: Vec::new(), action: \
      QueuedInputAction::Plain, pending_pastes: Vec::new(), } );";
      Check "assert!(composer.draft.textarea.text().is_empty());";
      Check "assert!(!composer.is_in_paste_burst());" ]

(* src/bottom_pane/chat_composer.rs:8975 *)
let slash_context_enter_ignores_paste_burst_enter_suppression () =
  scenario
    [ Act "use crate::slash_command::SlashCommand;";
      Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/diff\");";
      Act "composer.draft.textarea.set_cursor(\"/diff\".len());";
      Act "composer .draft .paste_burst \
      .begin_with_retro_grabbed(String::new(), Instant::now());";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, \
      InputResult::Command(SlashCommand::Diff)));" ]

(* src/bottom_pane/chat_composer.rs:9006 *)
let non_char_key_flushes_active_burst_before_input () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer .draft .paste_burst \
      .begin_with_retro_grabbed(String::new(), Instant::now());";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('h'), \
      KeyModifiers::NONE));";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('i'), \
      KeyModifiers::NONE));";
      Check "assert!(composer.draft.textarea.text().is_empty());";
      Check "assert!(composer.is_in_paste_burst());";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Left, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"hi\");";
      Check "assert_eq!(composer.draft.textarea.cursor(), 1);";
      Check "assert!(!composer.is_in_paste_burst());" ]

(* src/bottom_pane/chat_composer.rs:9042 *)
let disable_paste_burst_flushes_pending_first_char_and_inserts_immediately () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('a'), \
      KeyModifiers::NONE));";
      Check "assert!(composer.is_in_paste_burst());";
      Check "assert!(composer.draft.textarea.text().is_empty());";
      Act "composer.set_disable_paste_burst( true);";
      Check "assert_eq!(composer.draft.textarea.text(), \"a\");";
      Check "assert!(!composer.is_in_paste_burst());";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('b'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.text(), \"ab\");";
      Check "assert!(!composer.is_in_paste_burst());" ]

(* src/bottom_pane/chat_composer.rs:9075 *)
let handle_paste_small_inserts_text () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let sanitized = \"_count_rows\\tindent\\ntwo\";";
      Setup "let needs_redraw = \
      composer.handle_paste(\"_count_r\\x1b[13;2:3uows\\tindent\\n\\0two\\u{7f}\".to_string());";
      Check "assert!(needs_redraw);";
      Check "assert_eq!(composer.draft.textarea.text(), sanitized);";
      Check "assert!(composer.draft.pending_pastes.is_empty());";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Submitted { text, .. } => \
      assert_eq!(text, sanitized), _ => panic!(\"expected Submitted\"), \
      }" ]

(* src/bottom_pane/chat_composer.rs:9106 *)
let empty_enter_returns_none () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Check "assert!(composer.draft.textarea.text().is_empty());";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Act "match result { InputResult::None => {} other => panic!(\"expected \
      None for empty enter, got: {other:?}\"), }" ]

(* src/bottom_pane/chat_composer.rs:9135 *)
let handle_paste_large_uses_placeholder_and_replaces_on_submit () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let large = \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 10);";
      Setup "let needs_redraw = composer.handle_paste(large.clone());";
      Check "assert!(needs_redraw);";
      Setup "let placeholder = format!(\"[Pasted Content {} chars]\", \
      large.chars().count());";
      Check "assert_eq!(composer.draft.textarea.text(), placeholder);";
      Check "assert_eq!(composer.draft.pending_pastes.len(), 1);";
      Check "assert_eq!(composer.draft.pending_pastes[0].0, placeholder);";
      Check "assert_eq!(composer.draft.pending_pastes[0].1, large);";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Submitted { text, .. } => \
      assert_eq!(text, large), _ => panic!(\"expected Submitted\"), } \
      assert!(composer.draft.pending_pastes.is_empty());" ]

(* src/bottom_pane/chat_composer.rs:9169 *)
let submit_at_character_limit_succeeds () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_steer_enabled(true);";
      Setup "let input = \"x\".repeat(MAX_USER_INPUT_TEXT_CHARS);";
      Act "composer.draft.textarea.set_text_clearing_elements(&input);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!( result, InputResult::Submitted { text, .. } if \
      text == input ));" ]

(* src/bottom_pane/chat_composer.rs:9197 *)
let oversized_submit_reports_error_and_restores_draft () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_steer_enabled(true);";
      Setup "let input = \"x\".repeat(MAX_USER_INPUT_TEXT_CHARS + 1);";
      Act "composer.draft.textarea.set_text_clearing_elements(&input);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!(InputResult::None, result);";
      Check "assert_eq!(composer.draft.textarea.text(), input);";
      Setup "let mut found_error = false;";
      Check "while let Ok(event) = rx.try_recv() { if let \
      AppEvent::InsertHistoryCell(cell) = event { let message = cell \
      .display_lines( 80) .into_iter() .map(|line| line.to_string()) \
      .collect::<Vec<_>>() .join(\"\\n\"); \
      assert!(message.contains(&user_i ..." ]

(* src/bottom_pane/chat_composer.rs:9239 *)
let oversized_queued_submission_reports_error_and_restores_draft () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_steer_enabled(false);";
      Setup "let input = \"x\".repeat(MAX_USER_INPUT_TEXT_CHARS + 1);";
      Act "composer.draft.textarea.set_text_clearing_elements(&input);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!(InputResult::None, result);";
      Check "assert_eq!(composer.draft.textarea.text(), input);";
      Setup "let mut found_error = false;";
      Check "while let Ok(event) = rx.try_recv() { if let \
      AppEvent::InsertHistoryCell(cell) = event { let message = cell \
      .display_lines( 80) .into_iter() .map(|line| line.to_string()) \
      .collect::<Vec<_>>() .join(\"\\n\"); \
      assert!(message.contains(&user_i ..." ]

(* src/bottom_pane/chat_composer.rs:9283 *)
let edit_clears_pending_paste () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let large = \"y\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 1);";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.handle_paste(large);";
      Check "assert_eq!(composer.draft.pending_pastes.len(), 1);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Check "assert!(composer.draft.pending_pastes.is_empty());" ]

(* src/bottom_pane/chat_composer.rs:9308 *)
let ui_snapshots () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Act "use ratatui::Terminal;";
      Act "use ratatui::backend::TestBackend;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut terminal = match Terminal::new(TestBackend::new(100, 10)) \
      { Ok(t) => t, Err(e) => panic!(\"Failed to create terminal: \
      {e}\"), };";
      Setup "let test_cases = vec![ (\"empty\", None), (\"small\", \
      Some(\"short\".to_string())), (\"large\", \
      Some(\"z\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 5))), \
      (\"multiple_pastes\", None), (\"backspace_after_pastes\", None), \
      ];";
      Check "for (name, input) in test_cases { let mut composer = \
      ChatComposer::new( true, sender.clone(), false, \"Ask Codex to do \
      anything\".to_string(), false, ); if let Some(text) = input { \
      composer.handle_paste(text); } else if name == \"multiple_p ..." ]

(* src/bottom_pane/chat_composer.rs:9371 *)
let image_placeholder_snapshots () =
  scenario
    [ Act "snapshot_composer_state( \"image_placeholder_single\", false, \
      |composer| { let (mut previous, _rx) = new_test_composer(); \
      previous.attach_image(PathBuf::from(\"/tmp/image1.png\")); \
      previous.handle_key_event(KeyEvent::new(KeyCode::Char('u'),  ...";
      Act "snapshot_composer_state( \"image_placeholder_multiple\", false, \
      |composer| { composer.attach_images([ \
      PathBuf::from(\"/tmp/image1.png\"), \
      PathBuf::from(\"/tmp/image2.png\"), ]); }, );" ]

(* src/bottom_pane/chat_composer.rs:9397 *)
let remote_image_rows_snapshots () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Act "snapshot_composer_state( \"remote_image_rows\", false, |composer| { \
      composer.set_remote_image_urls(vec![ \
      Arc::from(\"https://example.com/one.png\"), \
      Arc::from(\"https://example.com/two.png\"), ]); \
      composer.set_text_content(\"describe these\".to_ ...";
      Act "snapshot_composer_state( \"remote_image_rows_after_delete_first\", \
      false, |composer| { composer.set_remote_image_urls(vec![ \
      Arc::from(\"https://example.com/one.png\"), \
      Arc::from(\"https://example.com/two.png\"), ]); \
      composer.set_text_content(\" ..." ]

(* src/bottom_pane/chat_composer.rs:9433 *)
let slash_popup_model_clipping_snapshot () =
  scenario
    [ Act "use ratatui::Terminal;";
      Act "use ratatui::backend::TestBackend;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "type_chars_humanlike(&mut composer, &['/', 'm', 'o']);";
      Setup "let mut terminal = Terminal::new(TestBackend::new( 60, \
      3)).expect(\"create terminal\");";
      Check "terminal .draw(|f| { composer.render(f.area(), f.buffer_mut()); \
      assert_eq!(composer.cursor_pos(f.area()), Some((5, 1))); }) \
      .expect(\"draw composer\");";
      Check "insta::assert_snapshot!(\"slash_popup_mo_clipped\", \
      terminal.backend());" ]

(* src/bottom_pane/chat_composer.rs:9465 *)
let slash_popup_selects_first_matching_command () =
  scenario
    [ Act "use super::super::command_popup::CommandItem;";
      Check "for (input, expected) in [ (\"/mo\", \"model\"), (\"/res\", \
      \"resume\"), (\"/ar\", \"archive\"), (\"/pet\", \"pets\"), \
      (\"/bt\", \"btw\"), (\"/si\", \"side\"), ] { let (tx, _rx) = \
      unbounded_channel::<AppEvent>(); let sender = \
      AppEventSender::new(tx); let mut co ..." ]

(* src/bottom_pane/chat_composer.rs:9501 *)
let service_tier_slash_command_dispatches_from_catalog_name () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_service_tier_commands_enabled( true);";
      Act "composer.set_model_commands( None, vec![ServiceTierCommand { id: \
      \"priority\".to_string(), name: \"fast\".to_string(), description: \
      \"Fastest inference with increased plan usage\".to_string(), }], \
      Default::default(), );";
      Act "type_chars_humanlike(&mut composer, &['/', 'f', 'a', 's', 't']);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!( result, \
      InputResult::ServiceTierCommand(ServiceTierCommand { id: \
      \"priority\".to_string(), name: \"fast\".to_string(), description: \
      \"Fastest inference with increased plan usage\".to_string(), }) );" ]

(* src/bottom_pane/chat_composer.rs:9537 *)
let dynamic_slash_command_becomes_editable_and_is_not_exported () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_voice_command_enabled( true);";
      Act "type_chars_humanlike(&mut composer, &['/', 'v', 'o', 'i', 'c', 'e', \
      ' ']);";
      Check "assert_eq!(composer.draft.textarea.text_elements().len(), 1);";
      Act "composer.set_voice_command_enabled( false);";
      Check "assert_eq!(composer.current_text(), \"/voice \");";
      Check "assert!(composer.draft.textarea.text_elements().is_empty());";
      Check "assert!(composer.text_elements().is_empty());" ]

(* src/bottom_pane/chat_composer.rs:9550 *)
let flush_after_paste_burst () =
  scenario
    [ Act "std::thread::sleep(PasteBurst::recommended_active_flush_delay());";
      Act "composer.flush_paste_burst_if_due()" ]

(* src/bottom_pane/chat_composer.rs:9556 *)
let type_chars_humanlike () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyEventKind;";
      Act "use crossterm::event::KeyModifiers;";
      Act "for &ch in chars { let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char(ch), \
      KeyModifiers::NONE)); \
      std::thread::sleep(ChatComposer::recommended_paste_flush_delay()); \
      let _ = composer.flush_paste_burst_if_due(); if ch == ' ' { le ..." ]

(* src/bottom_pane/chat_composer.rs:9576 *)
let slash_init_dispatches_command_and_does_not_submit_literal_text () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "type_chars_humanlike(&mut composer, &['/', 'i', 'n', 'i', 't']);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Command(cmd) => { \
      assert_eq!(cmd.command(), \"init\"); } \
      InputResult::CommandWithArgs(_, _, _) => { panic!(\"expected \
      command dispatch without args for '/init'\") } \
      InputResult::ServiceTierCommand(command) => { pa ..." ]

(* src/bottom_pane/chat_composer.rs:9624 *)
let kill_buffer_preserves_image_after_submit () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_steer_enabled(true);";
      Act "composer.draft.textarea.insert_str(\"restore me \");";
      Setup "let image_path = PathBuf::from(\"/tmp/killed-image.png\");";
      Act "composer.attach_image(image_path.clone());";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('u'), \
      KeyModifiers::CONTROL));";
      Check "assert!(composer.draft.textarea.is_empty());";
      Act "composer.draft.textarea.insert_str(\"hello\");";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::Submitted { .. }));";
      Check "assert!(composer.draft.textarea.is_empty());";
      Setup "let other_image_path = PathBuf::from(\"/tmp/other-image.png\");";
      Act "composer.attach_image(other_image_path.clone());";
      Act "composer.handle_paste(\" \".into());";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), \
      KeyModifiers::CONTROL));";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!( result, InputResult::Submitted { text: \"[Image #1] \
      restore me [Image #2]\".into(), text_elements: vec![ \
      TextElement::new((0..10).into(), Some(\"[Image #1]\".into())), \
      TextElement::new((22..32).into(), Some(\"[Image #2]\".into())), \
      ...";
      Check "assert_eq!( composer.take_recent_submission_images(), \
      vec![other_image_path, image_path] );" ]

(* src/bottom_pane/chat_composer.rs:9677 *)
let kill_buffer_persists_after_slash_command_dispatch () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.draft.textarea.insert_str(\"restore me\");";
      Act "composer.draft.textarea.set_cursor( 0);";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('k'), \
      KeyModifiers::CONTROL));";
      Check "assert!(composer.draft.textarea.is_empty());";
      Act "composer.draft.textarea.insert_str(\"/diff\");";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Command(cmd) => { \
      assert_eq!(cmd.command(), \"diff\"); } _ => panic!(\"expected \
      Command result for '/diff'\"), } \
      assert!(composer.draft.textarea.is_empty());";
      Setup "let (_result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('y'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!(composer.draft.textarea.text(), \"restore me\");" ]

(* src/bottom_pane/chat_composer.rs:9715 *)
let slash_command_disabled_while_task_running_keeps_text () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_task_running( true);";
      Act "composer.draft.textarea.set_text_clearing_elements(\"/cd\");";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!(InputResult::None, result);";
      Check "assert_eq!(\"/cd\", composer.draft.textarea.text());";
      Setup "let mut found_error = false;";
      Check "while let Ok(event) = rx.try_recv() { if let \
      AppEvent::InsertHistoryCell(cell) = event { let message = cell \
      .display_lines( 80) .into_iter() .map(|line| line.to_string()) \
      .collect::<Vec<_>>() .join(\"\\n\"); \
      assert!(message.contains(\"disabl ..." ]

(* src/bottom_pane/chat_composer.rs:9756 *)
let enter_queues_when_queue_submissions_is_enabled () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_queue_submissions( true);";
      Act "composer .draft .textarea .set_text_clearing_elements(\"queued \
      before session\");";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!( result, InputResult::Queued { text: \"queued before \
      session\".to_string(), text_elements: Vec::new(), action: \
      QueuedInputAction::Plain, pending_pastes: Vec::new(), } );" ]

(* src/bottom_pane/chat_composer.rs:9791 *)
let tab_queues_slash_led_prompts_while_task_running_without_validation () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Check "fn assert_queued_slash(input: &str) { let (tx, mut rx) = \
      unbounded_channel::<AppEvent>(); let sender = \
      AppEventSender::new(tx); let mut composer = ChatComposer::new( \
      true, sender, false, \"Ask Codex to do anything\".to_string(), \
      false, );  ...";
      Check "assert_queued_slash(\"/review check regressions\");";
      Check "assert_queued_slash(\"/fast\");";
      Check "assert_queued_slash(\"/does-not-exist\");" ]

(* src/bottom_pane/chat_composer.rs:9796 *)
let assert_queued_slash () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_task_running( true);";
      Act "composer.draft.textarea.set_text_clearing_elements(input);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Tab, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Queued { text, text_elements, action, \
      .. } => { assert_eq!(text, input); \
      assert!(text_elements.is_empty()); assert_eq!(action, \
      QueuedInputAction::ParseSlash); } other => panic!(\"expected \
      slash-led input to que ...";
      Check "assert!( rx.try_recv().is_err(), \"queueing should not report \
      slash errors\" );" ]

(* src/bottom_pane/chat_composer.rs:9839 *)
let remapped_submit_does_not_fall_back_to_enter () =
  scenario
    [ Act "use crate::key_hint;";
      Act "use crate::keymap::RuntimeKeymap;";
      Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer .draft .textarea .set_text_clearing_elements(\"explain the \
      change\");";
      Act "composer .draft .textarea \
      .set_cursor(composer.draft.textarea.text().len());";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "keymap.composer.submit = vec![key_hint::ctrl(KeyCode::Char('j'))];";
      Act "composer.set_keymap_bindings(&keymap);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!(InputResult::None, result);";
      Check "assert_eq!(\"explain the change\\n\", \
      composer.draft.textarea.text());" ]

(* src/bottom_pane/chat_composer.rs:9875 *)
let remapped_queue_does_not_fall_back_to_tab () =
  scenario
    [ Act "use crate::key_hint;";
      Act "use crate::keymap::RuntimeKeymap;";
      Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_task_running( true);";
      Act "composer .draft .textarea .set_text_clearing_elements(\"queue \
      me\");";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "keymap.composer.queue = vec![key_hint::ctrl(KeyCode::Char('q'))];";
      Act "composer.set_keymap_bindings(&keymap);";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Tab, \
      KeyModifiers::NONE));";
      Check "assert_eq!(InputResult::None, result);";
      Check "assert_eq!(\"queue me\", composer.draft.textarea.text());" ]

let all_scenarios =
  [ test_current_at_token_basic_cases ();
    test_current_at_token_cursor_positions ();
    test_current_at_token_whitespace_boundaries ();
    test_current_at_token_tracks_tokens_with_second_at ();
    test_current_at_token_allows_file_queries_with_second_at ();
    test_current_at_token_ignores_mid_word_at ();
    set_text_content_rebinds_at_sigiled_mentions ();
    set_text_content_rebinds_matching_sigil_only ();
    set_text_content_rebinds_both_sigil_forms ();
    set_text_content_rebinds_at_mentions_after_email_substrings ();
    set_text_content_rebinds_at_mentions_after_punctuation ();
    bound_at_mentions_do_not_block_arrow_navigation ();
    restored_bound_at_mentions_do_not_open_mention_popup ();
    enter_submits_when_file_popup_has_no_selection ();
    enter_submits_when_unified_mention_popup_has_no_selection ();
    ascii_prefix_survives_non_ascii_followup ();
    non_ascii_char_inserts_immediately_without_burst_state ();
    non_ascii_burst_buffers_enter_and_flushes_multiline ();
    non_ascii_burst_preserves_ideographic_space_and_ascii ();
    non_ascii_burst_buffers_large_multiline_mixed_ascii_and_unicode ();
    ascii_burst_treats_enter_as_newline_even_when_parent_owned ();
    queued_submission_flushes_ascii_burst_instead_of_inserting_newline ();
    slash_context_enter_ignores_paste_burst_enter_suppression ();
    non_char_key_flushes_active_burst_before_input ();
    disable_paste_burst_flushes_pending_first_char_and_inserts_immediately ();
    handle_paste_small_inserts_text ();
    empty_enter_returns_none ();
    handle_paste_large_uses_placeholder_and_replaces_on_submit ();
    submit_at_character_limit_succeeds ();
    oversized_submit_reports_error_and_restores_draft ();
    oversized_queued_submission_reports_error_and_restores_draft ();
    edit_clears_pending_paste ();
    ui_snapshots ();
    image_placeholder_snapshots ();
    remote_image_rows_snapshots ();
    slash_popup_model_clipping_snapshot ();
    slash_popup_selects_first_matching_command ();
    service_tier_slash_command_dispatches_from_catalog_name ();
    dynamic_slash_command_becomes_editable_and_is_not_exported ();
    flush_after_paste_burst ();
    type_chars_humanlike ();
    slash_init_dispatches_command_and_does_not_submit_literal_text ();
    kill_buffer_preserves_image_after_submit ();
    kill_buffer_persists_after_slash_command_dispatch ();
    slash_command_disabled_while_task_running_keeps_text ();
    enter_queues_when_queue_submissions_is_enabled ();
    tab_queues_slash_led_prompts_while_task_running_without_validation ();
    assert_queued_slash ();
    remapped_submit_does_not_fall_back_to_enter ();
    remapped_queue_does_not_fall_back_to_tab () ]

(* ---- executable semantic pins ---- *)
(* current_at_token semantics (chat_composer.rs):
   bare @ is Some "", mid-word @ is None, second @ in a
   scoped/file token stays in the query, full-width
   space is a boundary. *)
let composer_at_token_pin =
  let module T = Codex_composer_completion_paste in
  let token text cursor =
    Option.map snd
      (T.current_prefixed_token_range ~text ~elements:[] ~cursor
         '@' false ())
  in
  token "@" 1 = Some ""
  && token "@hello" 3 = Some "hello"
  && token "foo@bar" 7 = None
  && token "@ hello" 2 = None
  && token "npx -y @kaeawc/auto-mobile@latest" 33
     = Some "kaeawc/auto-mobile@latest"
  && token "@icons/icon@2x.png" 18 <> None
  && token "" 0 = None
