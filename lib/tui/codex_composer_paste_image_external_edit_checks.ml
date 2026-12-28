(* Composer paste/image/external-edit checks: body transcription.
   Upstream: chat_composer.rs declarations 46-87 (image reattach, large paste, placeholder renumbering, paste burst, slash history, external edit, remote images, disabled input)
   at 52baeae (42 declarations), as ordered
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

(* src/bottom_pane/chat_composer.rs:11318 *)
let set_text_content_reattaches_images_without_placeholder_metadata () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let placeholder = local_image_label_text( 1);";
      Setup "let text = format!(\"{placeholder} restored\");";
      Setup "let text_elements = vec![TextElement::new( \
      (0..placeholder.len()).into(), None, )];";
      Setup "let path = PathBuf::from(\"/tmp/image1.png\");";
      Act "composer.set_text_content(text, text_elements, \
      vec![path.clone()]);";
      Check "assert_eq!(composer.local_image_paths(), vec![path]);" ]

(* src/bottom_pane/chat_composer.rs:11343 *)
let large_paste_preserves_image_text_elements_on_submit () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let large_content = \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + \
      5);";
      Act "composer.handle_paste(large_content.clone());";
      Act "composer.handle_paste(\" \".into());";
      Setup "let path = PathBuf::from(\"/tmp/image_with_paste.png\");";
      Act "composer.attach_image(path.clone());";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Submitted { text, text_elements, } \
      => { let expected = format!(\"{large_content} [Image #1]\"); \
      assert_eq!(text, expected); assert_eq!(text_elements.len(), \
      1); assert_eq!(text_elements[0].placeholder(&text), Som ...";
      Setup "let imgs = composer.take_recent_submission_images();";
      Check "assert_eq!(vec![path], imgs);" ]

(* src/bottom_pane/chat_composer.rs:11386 *)
let large_paste_with_leading_whitespace_trims_and_shifts_elements () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let large_content = format!(\" {}\", \
      \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + 5));";
      Act "composer.handle_paste(large_content.clone());";
      Act "composer.handle_paste(\" \".into());";
      Setup "let path = PathBuf::from(\"/tmp/image_with_trim.png\");";
      Act "composer.attach_image(path.clone());";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Submitted { text, text_elements, } \
      => { let trimmed = large_content.trim().to_string(); \
      assert_eq!(text, format!(\"{trimmed} [Image #1]\")); \
      assert_eq!(text_elements.len(), 1); \
      assert_eq!(text_elements[0].placeh ...";
      Setup "let imgs = composer.take_recent_submission_images();";
      Check "assert_eq!(vec![path], imgs);" ]

(* src/bottom_pane/chat_composer.rs:11429 *)
let pasted_crlf_normalizes_newlines_for_elements () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let pasted = \"line1\\r\\nline2\\r\\n\".to_string();";
      Act "composer.handle_paste(pasted);";
      Act "composer.handle_paste(\" \".into());";
      Setup "let path = PathBuf::from(\"/tmp/image_crlf.png\");";
      Act "composer.attach_image(path.clone());";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Submitted { text, text_elements, } \
      => { assert_eq!(text, \"line1\\nline2\\n [Image #1]\"); \
      assert!(!text.contains('\\r')); \
      assert_eq!(text_elements.len(), 1); \
      assert_eq!(text_elements[0].placeholder(&text), Some(\"[ ...";
      Setup "let imgs = composer.take_recent_submission_images();";
      Check "assert_eq!(vec![path], imgs);" ]

(* src/bottom_pane/chat_composer.rs:11472 *)
let suppressed_submission_restores_pending_paste_payload () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer .draft .textarea \
      .set_text_clearing_elements(\"/unknown \");";
      Act "composer.draft.textarea.set_cursor(\"/unknown \".len());";
      Setup "let large_content = \"x\".repeat(LARGE_PASTE_CHAR_THRESHOLD + \
      5);";
      Act "composer.handle_paste(large_content.clone());";
      Setup "let placeholder = composer .draft .pending_pastes .first() \
      .expect(\"expected pending paste\") .0 .clone();";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(result, InputResult::None));";
      Check "assert_eq!(composer.draft.pending_pastes.len(), 1);";
      Check "assert_eq!( composer.draft.textarea.text(), format!(\"/unknown \
      {placeholder}\") );";
      Act "composer.draft.textarea.set_cursor( 0);";
      Act "composer.draft.textarea.insert_str(\" \");";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Submitted { text, text_elements, } \
      => { assert_eq!(text, format!(\"/unknown {large_content}\")); \
      assert!(text_elements.is_empty()); } _ => panic!(\"expected \
      Submitted\"), }";
      Check "assert!(composer.draft.pending_pastes.is_empty());" ]

(* src/bottom_pane/chat_composer.rs:11525 *)
let attach_image_without_text_submits_empty_text_and_images () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let path = PathBuf::from(\"/tmp/image2.png\");";
      Act "composer.attach_image(path.clone());";
      Setup "let (result, _) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::Submitted { text, text_elements, } \
      => { assert_eq!(text, \"[Image #1]\"); \
      assert_eq!(text_elements.len(), 1); \
      assert_eq!(text_elements[0].placeholder(&text), Some(\"[Image \
      #1]\")); assert_eq!( text_elements[0].byt ...";
      Setup "let imgs = composer.take_recent_submission_images();";
      Check "assert_eq!(imgs.len(), 1);";
      Check "assert_eq!(imgs[0], path);";
      Check "assert!(composer.attachments.local_images.is_empty());" ]

(* src/bottom_pane/chat_composer.rs:11564 *)
let duplicate_image_placeholders_get_suffix () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let path = PathBuf::from(\"/tmp/image_dup.png\");";
      Act "composer.attach_image(path.clone());";
      Act "composer.handle_paste(\" \".into());";
      Act "composer.attach_image(path);";
      Setup "let text = composer.draft.textarea.text().to_string();";
      Check "assert!(text.contains(\"[Image #1]\"));";
      Check "assert!(text.contains(\"[Image #2]\"));";
      Check "assert_eq!( composer.attachments.local_images[0].placeholder, \
      \"[Image #1]\" );";
      Check "assert_eq!( composer.attachments.local_images[1].placeholder, \
      \"[Image #2]\" );" ]

(* src/bottom_pane/chat_composer.rs:11593 *)
let image_placeholder_backspace_behaves_like_text_placeholder () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let path = PathBuf::from(\"/tmp/image3.png\");";
      Act "composer.attach_image(path.clone());";
      Setup "let placeholder = \
      composer.attachments.local_images[0].placeholder.clone();";
      Act "composer .draft .textarea .move_cursor_to_end_of_line( false);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Check "assert!(!composer.draft.textarea.text().contains(&placeholder));";
      Check "assert!(composer.attachments.local_images.is_empty());";
      Act "composer.attach_image(path);";
      Setup "let placeholder2 = \
      composer.attachments.local_images[0].placeholder.clone();";
      Check "if let Some(start_pos) = \
      composer.draft.textarea.text().find(&placeholder2) { let \
      mid_pos = start_pos + (placeholder2.len() / 2); \
      composer.draft.textarea.set_cursor(mid_pos); \
      composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, Ke \
      ..." ]

(* src/bottom_pane/chat_composer.rs:11632 *)
let backspace_with_multibyte_text_before_placeholder_does_not_panic () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let path = PathBuf::from(\"/tmp/image_multibyte.png\");";
      Act "composer.attach_image(path);";
      Act "composer.draft.textarea.insert_str(\"日本語\");";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.attachments.local_images.len(), 1);";
      Check "assert!(composer.draft.textarea.text().starts_with(\"[Image \
      #1]\"));" ]

(* src/bottom_pane/chat_composer.rs:11662 *)
let deleting_one_of_duplicate_image_placeholders_removes_one_entry () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let path1 = PathBuf::from(\"/tmp/image_dup1.png\");";
      Setup "let path2 = PathBuf::from(\"/tmp/image_dup2.png\");";
      Act "composer.attach_image(path1);";
      Act "composer.handle_paste(\" \".into());";
      Act "composer.attach_image(path2.clone());";
      Setup "let placeholder1 = \
      composer.attachments.local_images[0].placeholder.clone();";
      Setup "let placeholder2 = \
      composer.attachments.local_images[1].placeholder.clone();";
      Setup "let text = composer.draft.textarea.text().to_string();";
      Setup "let start1 = text.find(&placeholder1).expect(\"first \
      placeholder present\");";
      Setup "let end1 = start1 + placeholder1.len();";
      Act "composer.draft.textarea.set_cursor(end1);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Setup "let new_text = composer.draft.textarea.text().to_string();";
      Check "assert_eq!( 1, new_text.matches(&placeholder1).count(), \"one \
      placeholder remains after deletion\" );";
      Check "assert_eq!( 0, new_text.matches(&placeholder2).count(), \
      \"second placeholder was relabeled\" );";
      Check "assert_eq!( 1, new_text.matches(\"[Image #1]\").count(), \
      \"remaining placeholder relabeled to #1\" );";
      Check "assert_eq!( vec![LocalImageAttachment { path: path2, \
      placeholder: \"[Image #1]\".to_string() }], \
      composer.attachments.local_images, \"one image mapping \
      remains\" );" ]

(* src/bottom_pane/chat_composer.rs:11718 *)
let deleting_reordered_image_one_renumbers_text_in_place () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let path1 = PathBuf::from(\"/tmp/image_first.png\");";
      Setup "let path2 = PathBuf::from(\"/tmp/image_second.png\");";
      Setup "let placeholder1 = local_image_label_text( 1);";
      Setup "let placeholder2 = local_image_label_text( 2);";
      Setup "let text = format!(\"Test {placeholder2} test \
      {placeholder1}\");";
      Setup "let start2 = text.find(&placeholder2).expect(\"placeholder2 \
      present\");";
      Setup "let start1 = text.find(&placeholder1).expect(\"placeholder1 \
      present\");";
      Setup "let text_elements = vec![ TextElement::new( ByteRange { start: \
      start2, end: start2 + placeholder2.len(), }, \
      Some(placeholder2), ), TextElement::new( ByteRange { start: \
      start1, end: start1 + placeholder1.len(), }, \
      Some(placeholder1.clone( ...";
      Act "composer.set_text_content(text, text_elements, vec![path1, \
      path2.clone()]);";
      Setup "let end1 = start1 + placeholder1.len();";
      Act "composer.draft.textarea.set_cursor(end1);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Backspace, \
      KeyModifiers::NONE));";
      Check "assert_eq!( composer.draft.textarea.text(), format!(\"Test \
      {placeholder1} test \") );";
      Check "assert_eq!( vec![LocalImageAttachment { path: path2, \
      placeholder: placeholder1 }], \
      composer.attachments.local_images, \"attachment renumbered \
      after deletion\" );" ]

(* src/bottom_pane/chat_composer.rs:11781 *)
let deleting_first_text_element_renumbers_following_text_element () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let path1 = PathBuf::from(\"/tmp/image_first.png\");";
      Setup "let path2 = PathBuf::from(\"/tmp/image_second.png\");";
      Act "composer.attach_image(path1);";
      Act "composer.attach_image(path2.clone());";
      Check "assert_eq!(composer.draft.textarea.text(), \"[Image #1][Image \
      #2]\");";
      Check "assert_eq!(composer.attachments.local_images.len(), 2);";
      Act "composer.draft.textarea.set_cursor( 0);";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Delete, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.attachments.local_images.len(), 1);";
      Check "assert_eq!(composer.attachments.local_images[0].path, path2);";
      Check "assert_eq!( composer.attachments.local_images[0].placeholder, \
      \"[Image #1]\" );";
      Check "assert_eq!(composer.draft.textarea.text(), \"[Image #1]\");" ]

(* src/bottom_pane/chat_composer.rs:11820 *)
let slash_path_input_submits_without_command_error () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer .draft .textarea \
      .set_text_clearing_elements(\"/Users/example/project/src/main.rs\");";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Act "if let InputResult::Submitted { text, .. }";
      Check "= result { assert_eq!(text, \
      \"/Users/example/project/src/main.rs\"); } else { \
      panic!(\"expected Submitted\"); } \
      assert!(composer.draft.textarea.is_empty());";
      Check "match rx.try_recv() { Ok(event) => panic!(\"unexpected event: \
      {event:?}\"), \
      Err(tokio::sync::mpsc::error::TryRecvError::Empty) => {} \
      Err(err) => panic!(\"unexpected channel state: {err:?}\"), }" ]

(* src/bottom_pane/chat_composer.rs:11857 *)
let slash_with_leading_space_submits_as_text () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer .draft .textarea .set_text_clearing_elements(\" \
      /this-looks-like-a-command\");";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Act "if let InputResult::Submitted { text, .. }";
      Check "= result { assert_eq!(text, \"/this-looks-like-a-command\"); } \
      else { panic!(\"expected Submitted\"); } \
      assert!(composer.draft.textarea.is_empty());";
      Check "match rx.try_recv() { Ok(event) => panic!(\"unexpected event: \
      {event:?}\"), \
      Err(tokio::sync::mpsc::error::TryRecvError::Empty) => {} \
      Err(err) => panic!(\"unexpected channel state: {err:?}\"), }" ]

(* src/bottom_pane/chat_composer.rs:11894 *)
let shortcut_modified_input_does_not_enter_paste_bursts () =
  scenario
    [ Check "snapshot_composer_state( \
      \"shortcut_modified_space_is_not_rendered\", false, |composer| \
      { let now = Instant::now(); for input in [ \
      KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE), \
      KeyEvent::new(KeyCode::Char(' '), KeyModifiers::SUPER ...";
      Check "for modifiers in [ KeyModifiers::SUPER, KeyModifiers::SHIFT | \
      KeyModifiers::SUPER, KeyModifiers::HYPER, KeyModifiers::META, \
      ] { let (mut composer, _rx) = new_test_composer(); let now = \
      Instant::now(); composer .handle_input_basic_with_ti ..." ]

(* src/bottom_pane/chat_composer.rs:11940 *)
let plain_and_shift_spaces_insert_normally () =
  scenario
    [ Check "for modifiers in [KeyModifiers::NONE, KeyModifiers::SHIFT] { \
      let (mut composer, _rx) = new_test_composer(); let now = \
      Instant::now(); composer \
      .handle_input_basic_with_time(KeyEvent::new(KeyCode::Char(' \
      '), modifiers), now); assert!(comp ...";
      Check "snapshot_composer_state( \"plain_space_is_rendered\", false, \
      |composer| { let now = Instant::now(); for input in [ \
      KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE), \
      KeyEvent::new(KeyCode::Char(' '), KeyModifiers::NONE), \
      KeyEvent::new( ..." ]

(* src/bottom_pane/chat_composer.rs:11978 *)
let non_text_input_flushes_pending_paste_without_inserting_text () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Setup "let now = Instant::now();";
      Act "composer.handle_input_basic_with_time( \
      KeyEvent::new(KeyCode::Char('a'), KeyModifiers::NONE), now, );";
      Act "composer.handle_input_basic_with_time( \
      KeyEvent::new(KeyCode::Char('b'), KeyModifiers::NONE), now, );";
      Check "assert!(composer.is_in_paste_burst());";
      Check "assert_eq!(composer.draft.textarea.text(), \"\");";
      Act "composer.handle_input_basic_with_time( \
      KeyEvent::new(KeyCode::Char(' '), KeyModifiers::SUPER), now, \
      );";
      Check "assert_eq!(composer.draft.textarea.text(), \"ab\");";
      Check "assert!(!composer.is_in_paste_burst());";
      Check "assert!(!composer.handle_paste_burst_flush(now + \
      PasteBurst::recommended_flush_delay()));" ]

(* src/bottom_pane/chat_composer.rs:12005 *)
let platform_specific_altgr_input_remains_text () =
  scenario
    [ Check "for modifiers in [ KeyModifiers::CONTROL | KeyModifiers::ALT, \
      KeyModifiers::SHIFT | KeyModifiers::CONTROL | \
      KeyModifiers::ALT, ] { let (mut composer, _rx) = \
      new_test_composer(); let now = Instant::now(); composer \
      .handle_input_basic_with ..." ]

(* src/bottom_pane/chat_composer.rs:12035 *)
let pending_first_ascii_char_flushes_as_typed () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('h'), \
      KeyModifiers::NONE));";
      Check "assert!(composer.is_in_paste_burst());";
      Check "assert!(composer.draft.textarea.text().is_empty());";
      Act "std::thread::sleep(ChatComposer::recommended_paste_flush_delay());";
      Setup "let flushed = composer.flush_paste_burst_if_due();";
      Check "assert!(flushed, \"expected pending first char to flush\");";
      Check "assert_eq!(composer.draft.textarea.text(), \"h\");";
      Check "assert!(!composer.is_in_paste_burst());" ]

(* src/bottom_pane/chat_composer.rs:12064 *)
let burst_paste_fast_large_inserts_placeholder_on_flush () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let count = LARGE_PASTE_CHAR_THRESHOLD + 1;";
      Setup "let mut now = Instant::now();";
      Setup "let step = Duration::from_millis( 1);";
      Act "for _ in 0..count { let _ = \
      composer.handle_input_basic_with_time( \
      KeyEvent::new(KeyCode::Char('x'), KeyModifiers::NONE), now, ); \
      now += step; }";
      Check "assert!(composer.draft.textarea.text().is_empty());";
      Setup "let flush_time = now + \
      PasteBurst::recommended_active_flush_delay() + step;";
      Setup "let flushed = composer.handle_paste_burst_flush(flush_time);";
      Check "assert!(flushed, \"expected flush after stopping fast \
      input\");";
      Setup "let expected_placeholder = format!(\"[Pasted Content {count} \
      chars]\");";
      Check "assert_eq!(composer.draft.textarea.text(), \
      expected_placeholder);";
      Check "assert_eq!(composer.draft.pending_pastes.len(), 1);";
      Check "assert_eq!(composer.draft.pending_pastes[0].0, \
      expected_placeholder);";
      Check "assert_eq!(composer.draft.pending_pastes[0].1.len(), count);";
      Check "assert!(composer.draft.pending_pastes[0].1.chars().all(|c| c \
      == 'x'));" ]

(* src/bottom_pane/chat_composer.rs:12103 *)
let humanlike_typing_1000_chars_appears_live_no_placeholder () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let count = LARGE_PASTE_CHAR_THRESHOLD;";
      Setup "let mut now = Instant::now();";
      Setup "let step = ChatComposer::recommended_paste_flush_delay();";
      Act "for _ in 0..count { let _ = \
      composer.handle_input_basic_with_time( \
      KeyEvent::new(KeyCode::Char('z'), KeyModifiers::NONE), now, ); \
      now += step; let _ = composer.handle_paste_burst_flush(now); }";
      Check "assert_eq!(composer.draft.textarea.text(), \
      \"z\".repeat(count));";
      Check "assert!(composer.draft.pending_pastes.is_empty());" ]

(* src/bottom_pane/chat_composer.rs:12131 *)
let slash_popup_not_activated_for_slash_space_text_history_like_input () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Act "use tokio::sync::mpsc::unbounded_channel;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content(\"/ test\".to_string(), Vec::new(), \
      Vec::new());";
      Check "assert!( matches!(composer.popups.active, ActivePopup::None), \
      \"expected no slash popup for '/ test'\" );";
      Setup "let (result, _redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Check "assert_eq!(result, InputResult::None);" ]

(* src/bottom_pane/chat_composer.rs:12163 *)
let slash_popup_activated_for_bare_slash_and_valid_prefixes () =
  scenario
    [ Act "use tokio::sync::mpsc::unbounded_channel;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content(\"/\".to_string(), Vec::new(), \
      Vec::new());";
      Check "assert!( matches!(composer.popups.active, \
      ActivePopup::Command(_)), \"bare '/' should activate slash \
      popup\" );";
      Act "composer.set_text_content(\"/re\".to_string(), Vec::new(), \
      Vec::new());";
      Check "assert!( matches!(composer.popups.active, \
      ActivePopup::Command(_)), \"'/re' should activate slash popup \
      via prefix match\" );";
      Setup "let draft = \"/ſtatus\\nexample\";";
      Act "composer.set_text_content(String::new(), Vec::new(), \
      Vec::new());";
      Act "composer.handle_paste(draft.to_string());";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.cursor(), \
      \"/ſtatus\".len());";
      Act "composer.handle_key_event(KeyEvent::new(KeyCode::Down, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.draft.textarea.cursor(), draft.len());";
      Act "composer.set_text_content(\"/zzz\".to_string(), Vec::new(), \
      Vec::new());";
      Check "assert!( matches!(composer.popups.active, ActivePopup::None), \
      \"'/zzz' should not activate slash popup because it is not a \
      prefix of any built-in command\" );" ]

(* src/bottom_pane/chat_composer.rs:12208 *)
let bare_slash_command_can_be_recalled_after_recording_pending_history () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content(\"/diff\".to_string(), Vec::new(), \
      Vec::new());";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!(result, InputResult::Command(SlashCommand::Diff));";
      Act "composer.record_pending_slash_command_history();";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Check "assert_eq!(result, InputResult::None);";
      Check "assert_eq!(composer.current_text(), \"/diff\");" ]

(* src/bottom_pane/chat_composer.rs:12233 *)
let popup_selected_slash_command_records_canonical_command_history () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content(\"/di\".to_string(), Vec::new(), \
      Vec::new());";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!(result, InputResult::Command(SlashCommand::Diff));";
      Act "composer.record_pending_slash_command_history();";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Check "assert_eq!(result, InputResult::None);";
      Check "assert_eq!(composer.current_text(), \"/diff\");" ]

(* src/bottom_pane/chat_composer.rs:12258 *)
let inline_slash_command_can_be_recalled_after_recording_pending_history () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_collaboration_modes_enabled( true);";
      Act "composer.set_text_content(\"/plan investigate \
      this\".to_string(), Vec::new(), Vec::new());";
      Act "composer.popups.active = ActivePopup::None;";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "match result { InputResult::CommandWithArgs(cmd, args, \
      text_elements) => { assert_eq!(cmd, SlashCommand::Plan); \
      assert_eq!(args, \"investigate this\"); \
      assert!(text_elements.is_empty()); } other => \
      panic!(\"expected inline /plan command, go ...";
      Act "composer.record_pending_slash_command_history();";
      Setup "let (result, _needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Check "assert_eq!(result, InputResult::None);";
      Check "assert_eq!(composer.current_text(), \"/plan investigate \
      this\");" ]

(* src/bottom_pane/chat_composer.rs:12292 *)
let apply_external_edit_rebuilds_text_and_attachments () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let placeholder = local_image_label_text( 1);";
      Act "composer.draft.textarea.insert_element(&placeholder);";
      Act "composer .attachments .local_images .push(LocalImageAttachment \
      { placeholder: placeholder.clone(), path: \
      PathBuf::from(\"img.png\"), });";
      Act "composer .draft .pending_pastes \
      .push((\"[Pasted]\".to_string(), \"data\".to_string()));";
      Act "composer.apply_external_edit(format!(\"Edited {placeholder} \
      text\"));";
      Check "assert_eq!( composer.current_text(), format!(\"Edited \
      {placeholder} text\") );";
      Check "assert!(composer.draft.pending_pastes.is_empty());";
      Check "assert_eq!(composer.attachments.local_images.len(), 1);";
      Check "assert_eq!( composer.attachments.local_images[0].placeholder, \
      placeholder );";
      Check "assert_eq!( composer.draft.textarea.cursor(), \
      composer.current_text().len() );" ]

(* src/bottom_pane/chat_composer.rs:12336 *)
let apply_external_edit_absorbs_bash_prefix_without_duplication () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content(\"!git status\".to_string(), \
      Vec::new(), Vec::new());";
      Act "composer.apply_external_edit(\"!git status\".to_string());";
      Check "assert!(composer.draft.is_bash_mode);";
      Check "assert_eq!(composer.draft.textarea.text(), \"git status\");";
      Check "assert_eq!(composer.current_text(), \"!git status\");" ]

(* src/bottom_pane/chat_composer.rs:12356 *)
let apply_external_edit_can_leave_bash_mode () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content(\"!git status\".to_string(), \
      Vec::new(), Vec::new());";
      Act "composer.apply_external_edit(\"git status\".to_string());";
      Check "assert!(!composer.draft.is_bash_mode);";
      Check "assert_eq!(composer.draft.textarea.text(), \"git status\");";
      Check "assert_eq!(composer.current_text(), \"git status\");" ]

(* src/bottom_pane/chat_composer.rs:12376 *)
let apply_external_edit_can_enter_bash_mode () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content(\"git status\".to_string(), \
      Vec::new(), Vec::new());";
      Act "composer.apply_external_edit(\"!git status\".to_string());";
      Check "assert!(composer.draft.is_bash_mode);";
      Check "assert_eq!(composer.draft.textarea.text(), \"git status\");";
      Check "assert_eq!(composer.current_text(), \"!git status\");" ]

(* src/bottom_pane/chat_composer.rs:12396 *)
let apply_external_edit_drops_missing_attachments () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let placeholder = local_image_label_text( 1);";
      Act "composer.draft.textarea.insert_element(&placeholder);";
      Act "composer .attachments .local_images .push(LocalImageAttachment \
      { placeholder: placeholder.clone(), path: \
      PathBuf::from(\"img.png\"), });";
      Act "composer.apply_external_edit(\"No images here\".to_string());";
      Check "assert_eq!(composer.current_text(), \"No images \
      here\".to_string());";
      Check "assert!(composer.attachments.local_images.is_empty());" ]

(* src/bottom_pane/chat_composer.rs:12424 *)
let apply_external_edit_renumbers_image_placeholders () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let first_path = PathBuf::from(\"img1.png\");";
      Setup "let second_path = PathBuf::from(\"img2.png\");";
      Act "composer.attach_image(first_path);";
      Act "composer.attach_image(second_path.clone());";
      Setup "let placeholder2 = local_image_label_text( 2);";
      Act "composer.apply_external_edit(format!(\"Keep \
      {placeholder2}\"));";
      Setup "let placeholder1 = local_image_label_text( 1);";
      Check "assert_eq!(composer.current_text(), format!(\"Keep \
      {placeholder1}\"));";
      Check "assert_eq!(composer.attachments.local_images.len(), 1);";
      Check "assert_eq!( composer.attachments.local_images[0].placeholder, \
      placeholder1 );";
      Check "assert_eq!(composer.local_image_paths(), vec![second_path]);";
      Check "assert_eq!( composer.draft.textarea.element_payloads(), \
      vec![placeholder1] );" ]

(* src/bottom_pane/chat_composer.rs:12458 *)
let current_text_with_pending_expands_placeholders () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let placeholder = \"[Pasted Content 5 chars]\".to_string();";
      Act "composer.draft.textarea.insert_element(&placeholder);";
      Act "composer .draft .pending_pastes .push((placeholder.clone(), \
      \"hello\".to_string()));";
      Check "assert_eq!( composer.current_text_with_pending(), \
      \"hello\".to_string(), \"placeholder should expand to actual \
      text\" );" ]

(* src/bottom_pane/chat_composer.rs:12484 *)
let current_text_with_pending_expands_overlapping_placeholders () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let first_paste = \"a\".repeat(LARGE_PASTE_CHAR_THRESHOLD + \
      4);";
      Setup "let second_paste = \"b\".repeat(LARGE_PASTE_CHAR_THRESHOLD + \
      4);";
      Setup "let base = format!(\"[Pasted Content {} chars]\", \
      first_paste.chars().count());";
      Setup "let second = format!(\"{base} #2\");";
      Act "composer.handle_paste(first_paste.clone());";
      Act "composer.handle_paste(second_paste.clone());";
      Check "assert_eq!(composer.current_text(), \
      format!(\"{base}{second}\"));";
      Check "assert_eq!( composer.current_text_with_pending(), \
      format!(\"{first_paste}{second_paste}\") );" ]

(* src/bottom_pane/chat_composer.rs:12511 *)
let apply_external_edit_limits_duplicates_to_occurrences () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Setup "let placeholder = local_image_label_text( 1);";
      Act "composer.draft.textarea.insert_element(&placeholder);";
      Act "composer .attachments .local_images .push(LocalImageAttachment \
      { placeholder: placeholder.clone(), path: \
      PathBuf::from(\"img.png\"), });";
      Act "composer.apply_external_edit(format!(\"{placeholder} extra \
      {placeholder}\"));";
      Check "assert_eq!( composer.current_text(), format!(\"{placeholder} \
      extra {placeholder}\") );";
      Check "assert_eq!(composer.attachments.local_images.len(), 1);" ]

(* src/bottom_pane/chat_composer.rs:12542 *)
let remote_images_do_not_modify_textarea_text_or_elements () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_remote_image_urls(vec![ \
      Arc::from(\"https://example.com/one.png\"), \
      Arc::from(\"https://example.com/two.png\"), ]);";
      Check "assert_eq!(composer.current_text(), \"\");";
      Check "assert_eq!(composer.text_elements(), \
      Vec::<TextElement>::new());" ]

(* src/bottom_pane/chat_composer.rs:12563 *)
let attach_image_after_remote_prefix_uses_offset_label () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_remote_image_urls(vec![ \
      Arc::from(\"https://example.com/one.png\"), \
      Arc::from(\"https://example.com/two.png\"), ]);";
      Act "composer.attach_image(PathBuf::from(\"/tmp/local.png\"));";
      Check "assert_eq!( composer.attachments.local_images[0].placeholder, \
      \"[Image #3]\" );";
      Check "assert_eq!(composer.current_text(), \"[Image #3]\");" ]

(* src/bottom_pane/chat_composer.rs:12588 *)
let prepare_submission_keeps_remote_offset_local_placeholder_numbering () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_remote_image_urls(vec![Arc::from(\"https://example.com/one.png\")]);";
      Setup "let base_text = \"[Image #2] hello\".to_string();";
      Setup "let base_elements = vec![TextElement::new( (0..\"[Image \
      #2]\".len()).into(), Some(\"[Image #2]\".to_string()), )];";
      Act "composer.set_text_content( base_text, base_elements, \
      vec![PathBuf::from(\"/tmp/local.png\")], );";
      Setup "let (submitted_text, submitted_elements) = composer \
      .prepare_submission_text( true) .expect(\"remote+local \
      submission should be generated\");";
      Check "assert_eq!(submitted_text, \"[Image #2] hello\");";
      Check "assert_eq!( submitted_elements, vec![TextElement::new( \
      (0..\"[Image #2]\".len()).into(), Some(\"[Image \
      #2]\".to_string()) )] );" ]

(* src/bottom_pane/chat_composer.rs:12625 *)
let prepare_submission_with_only_remote_images_returns_empty_text () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_remote_image_urls(vec![Arc::from(\"https://example.com/one.png\")]);";
      Setup "let (submitted_text, submitted_elements) = composer \
      .prepare_submission_text( true) .expect(\"remote-only \
      submission should be generated\");";
      Check "assert_eq!(submitted_text, \"\");";
      Check "assert!(submitted_elements.is_empty());" ]

(* src/bottom_pane/chat_composer.rs:12645 *)
let delete_selected_remote_image_relabels_local_placeholders () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_remote_image_urls(vec![ \
      Arc::from(\"https://example.com/one.png\"), \
      Arc::from(\"https://example.com/two.png\"), ]);";
      Act "composer.attach_image(PathBuf::from(\"/tmp/local.png\"));";
      Act "composer.draft.textarea.set_cursor( 0);";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Delete, \
      KeyModifiers::NONE));";
      Check "assert_eq!( composer.remote_image_urls(), \
      vec![Arc::<str>::from(\"https://example.com/one.png\")] );";
      Check "assert_eq!(composer.current_text(), \"[Image #2]\");";
      Check "assert_eq!( composer.attachments.local_images[0].placeholder, \
      \"[Image #2]\" );";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE));";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Delete, \
      KeyModifiers::NONE));";
      Check "assert!(composer.remote_image_urls().is_empty());";
      Check "assert_eq!(composer.current_text(), \"[Image #1]\");";
      Check "assert_eq!( composer.attachments.local_images[0].placeholder, \
      \"[Image #1]\" );" ]

(* src/bottom_pane/chat_composer.rs:12686 *)
let input_disabled_ignores_keypresses_and_hides_cursor () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content(\"hello\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.set_input_enabled( false, Some(\"Input disabled for \
      test.\".to_string()), );";
      Setup "let (result, needs_redraw) = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('x'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(result, InputResult::None);";
      Check "assert!(!needs_redraw);";
      Check "assert_eq!(composer.current_text(), \"hello\");";
      Setup "let area = Rect { x: 0, y: 0, width: 40, height: 5, };";
      Check "assert_eq!(composer.cursor_pos(area), None);" ]

(* src/bottom_pane/chat_composer.rs:12724 *)
let shutdown_in_progress_disables_input_and_uses_hint_without_footer () =
  scenario
    [ Act "use ratatui::Terminal;";
      Act "use ratatui::backend::TestBackend;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \
      \"Ask Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content(\"hello\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.show_shutdown_in_progress();";
      Check "assert!(!composer.input_enabled());";
      Check "assert_eq!(composer.current_text(), \"hello\");";
      Check "assert_eq!(composer.custom_footer_height(), Some(0));";
      Setup "let area = Rect { x: 0, y: 0, width: 40, height: 5, };";
      Check "assert_eq!(composer.cursor_pos(area), None);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(40, \
      5)).expect(\"terminal\");";
      Act "terminal .draw(|f| composer.render(f.area(), f.buffer_mut())) \
      .unwrap();";
      Snapshot "insta::assert_snapshot!(\"shutdown_in_progress\", \
      terminal.backend());" ]

let all_scenarios =
  [ set_text_content_reattaches_images_without_placeholder_metadata ();
    large_paste_preserves_image_text_elements_on_submit ();
    large_paste_with_leading_whitespace_trims_and_shifts_elements ();
    pasted_crlf_normalizes_newlines_for_elements ();
    suppressed_submission_restores_pending_paste_payload ();
    attach_image_without_text_submits_empty_text_and_images ();
    duplicate_image_placeholders_get_suffix ();
    image_placeholder_backspace_behaves_like_text_placeholder ();
    backspace_with_multibyte_text_before_placeholder_does_not_panic ();
    deleting_one_of_duplicate_image_placeholders_removes_one_entry ();
    deleting_reordered_image_one_renumbers_text_in_place ();
    deleting_first_text_element_renumbers_following_text_element ();
    slash_path_input_submits_without_command_error ();
    slash_with_leading_space_submits_as_text ();
    shortcut_modified_input_does_not_enter_paste_bursts ();
    plain_and_shift_spaces_insert_normally ();
    non_text_input_flushes_pending_paste_without_inserting_text ();
    platform_specific_altgr_input_remains_text ();
    pending_first_ascii_char_flushes_as_typed ();
    burst_paste_fast_large_inserts_placeholder_on_flush ();
    humanlike_typing_1000_chars_appears_live_no_placeholder ();
    slash_popup_not_activated_for_slash_space_text_history_like_input ();
    slash_popup_activated_for_bare_slash_and_valid_prefixes ();
    bare_slash_command_can_be_recalled_after_recording_pending_history ();
    popup_selected_slash_command_records_canonical_command_history ();
    inline_slash_command_can_be_recalled_after_recording_pending_history ();
    apply_external_edit_rebuilds_text_and_attachments ();
    apply_external_edit_absorbs_bash_prefix_without_duplication ();
    apply_external_edit_can_leave_bash_mode ();
    apply_external_edit_can_enter_bash_mode ();
    apply_external_edit_drops_missing_attachments ();
    apply_external_edit_renumbers_image_placeholders ();
    current_text_with_pending_expands_placeholders ();
    current_text_with_pending_expands_overlapping_placeholders ();
    apply_external_edit_limits_duplicates_to_occurrences ();
    remote_images_do_not_modify_textarea_text_or_elements ();
    attach_image_after_remote_prefix_uses_offset_label ();
    prepare_submission_keeps_remote_offset_local_placeholder_numbering ();
    prepare_submission_with_only_remote_images_returns_empty_text ();
    delete_selected_remote_image_relabels_local_placeholders ();
    input_disabled_ignores_keypresses_and_hides_cursor ();
    shutdown_in_progress_disables_input_and_uses_hint_without_footer () ]

(* ---- executable semantic pins ---- *)
(* Large-paste placeholder numbering and CRLF
   normalization (chat_composer.rs paste/image tests):
   same-length placeholders suffix from #2, numbering
   reuses the base after all are deleted, pasted CRLF
   and lone CR both become LF. *)
let composer_paste_image_pin =
  let module T = Codex_composer_completion_paste in
  T.next_large_paste_placeholder ~pending_labels:[] 1500
  = "[Pasted Content 1500 chars]"
  && T.next_large_paste_placeholder
       ~pending_labels:[ "[Pasted Content 1500 chars]" ] 1500
     = "[Pasted Content 1500 chars] #2"
  && T.next_large_paste_placeholder
       ~pending_labels:
         [ "[Pasted Content 1500 chars]";
           "[Pasted Content 1500 chars] #2" ]
       1500
     = "[Pasted Content 1500 chars] #3"
  && T.normalize_paste_newlines "a\r\nb\rc" = "a\nb\nc"
  && T.classify_paste ~history_search:false ~vim_query:false
       ~image_paste_enabled:true 1001
     = T.Paste_large_collapsed ""
  && T.classify_paste ~history_search:false ~vim_query:false
       ~image_paste_enabled:true 1000
     = T.Paste_image_candidate
