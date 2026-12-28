(* Request-user-input question checks: body transcription.
   Upstream: bottom_pane cluster (request_user_input/mod declarations 45-88, render_tests 2, tests/long_question_tests 12)
   at 52baeae (58 declarations), as ordered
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

(* ---- src/bottom_pane/request_user_input/mod.rs ---- *)

(* src/bottom_pane/request_user_input/mod.rs:2759 *)
let esc_in_options_mode_interrupts () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \"Pick \
      one\")]), tx, true, false, false, );";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Check "assert_eq!(overlay.done, true);";
      Act "expect_interrupt_only(&mut rx);" ]

(* src/bottom_pane/request_user_input/mod.rs:2776 *)
let esc_in_notes_mode_clears_notes_and_hides_ui () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \"Pick \
      one\")]), tx, true, false, false, );";
      Setup "let answer = overlay.current_answer_mut().expect(\"answer \
      missing\");";
      Act "answer.options_state.selected_idx = Some(0);";
      Act "answer.answer_committed = true;";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Setup "let answer = overlay.current_answer().expect(\"answer \
      missing\");";
      Check "assert_eq!(overlay.done, false);";
      Check "assert!(matches!(overlay.focus, Focus::Options));";
      Check "assert_eq!(overlay.notes_ui_visible(), false);";
      Check "assert_eq!(overlay.composer.current_text_with_pending(), \"\");";
      Check "assert_eq!(answer.draft.text, \"\");";
      Check "assert_eq!(answer.options_state.selected_idx, Some(0));";
      Check "assert_eq!(answer.answer_committed, false);";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/bottom_pane/request_user_input/mod.rs:2804 *)
let esc_in_notes_mode_with_text_clears_notes_and_hides_ui () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \"Pick \
      one\")]), tx, true, false, false, );";
      Setup "let answer = overlay.current_answer_mut().expect(\"answer \
      missing\");";
      Act "answer.options_state.selected_idx = Some(0);";
      Act "answer.answer_committed = true;";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('a')));";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Setup "let answer = overlay.current_answer().expect(\"answer \
      missing\");";
      Check "assert_eq!(overlay.done, false);";
      Check "assert!(matches!(overlay.focus, Focus::Options));";
      Check "assert_eq!(overlay.notes_ui_visible(), false);";
      Check "assert_eq!(overlay.composer.current_text_with_pending(), \"\");";
      Check "assert_eq!(answer.draft.text, \"\");";
      Check "assert_eq!(answer.options_state.selected_idx, Some(0));";
      Check "assert_eq!(answer.answer_committed, false);";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/bottom_pane/request_user_input/mod.rs:2833 *)
let esc_drops_committed_answers () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_with_options(\"q1\", \
      \"First\"), question_without_options(\"q2\", \"Second\"), ], ), tx, \
      true, false, false, );";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert!( rx.try_recv().is_err(), \"unexpected AppEvent \
      before interruption\" );";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Act "expect_interrupt_only(&mut rx);" ]

(* src/bottom_pane/request_user_input/mod.rs:2861 *)
let backspace_in_options_clears_selection () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \"Pick \
      one\")]), tx, true, false, false, );";
      Setup "let answer = overlay.current_answer_mut().expect(\"answer \
      missing\");";
      Act "answer.options_state.selected_idx = Some(1);";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Backspace));";
      Setup "let answer = overlay.current_answer().expect(\"answer \
      missing\");";
      Check "assert_eq!(answer.options_state.selected_idx, None);";
      Check "assert_eq!(overlay.notes_ui_visible(), false);";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/bottom_pane/request_user_input/mod.rs:2882 *)
let backspace_on_empty_notes_closes_notes_ui () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \"Pick \
      one\")]), tx, true, false, false, );";
      Setup "let answer = overlay.current_answer_mut().expect(\"answer \
      missing\");";
      Act "answer.options_state.selected_idx = Some(0);";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Check "assert!(matches!(overlay.focus, Focus::Notes));";
      Check "assert_eq!(overlay.notes_ui_visible(), true);";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Backspace));";
      Setup "let answer = overlay.current_answer().expect(\"answer \
      missing\");";
      Check "assert!(matches!(overlay.focus, Focus::Options));";
      Check "assert_eq!(overlay.notes_ui_visible(), false);";
      Check "assert_eq!(answer.options_state.selected_idx, Some(0));";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/bottom_pane/request_user_input/mod.rs:2908 *)
let tab_in_notes_clears_notes_and_hides_ui () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \"Pick \
      one\")]), tx, true, false, false, );";
      Setup "let answer = overlay.current_answer_mut().expect(\"answer \
      missing\");";
      Act "answer.options_state.selected_idx = Some(0);";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Act "overlay .composer .set_text_content(\"Some \
      notes\".to_string(), Vec::new(), Vec::new());";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Setup "let answer = overlay.current_answer().expect(\"answer \
      missing\");";
      Check "assert!(matches!(overlay.focus, Focus::Options));";
      Check "assert_eq!(overlay.notes_ui_visible(), false);";
      Check "assert_eq!(overlay.composer.current_text_with_pending(), \"\");";
      Check "assert_eq!(answer.draft.text, \"\");";
      Check "assert_eq!(answer.options_state.selected_idx, Some(0));";
      Check "assert!(rx.try_recv().is_err());" ]

(* src/bottom_pane/request_user_input/mod.rs:2937 *)
let skipped_option_questions_count_as_unanswered () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \"Pick \
      one\")]), tx, true, false, false, );";
      Check "assert_eq!(overlay.unanswered_count(), 1);" ]

(* src/bottom_pane/request_user_input/mod.rs:2951 *)
let highlighted_option_questions_are_unanswered () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \"Pick \
      one\")]), tx, true, false, false, );";
      Setup "let answer = overlay.current_answer_mut().expect(\"answer \
      missing\");";
      Act "answer.options_state.selected_idx = Some(0);";
      Check "assert_eq!(overlay.unanswered_count(), 1);" ]

(* src/bottom_pane/request_user_input/mod.rs:2967 *)
let freeform_requires_enter_with_text_to_mark_answered () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_without_options(\"q1\", \
      \"Notes\"), question_without_options(\"q2\", \"More\"), ], ), tx, \
      true, false, false, );";
      Act "overlay .composer .set_text_content(\"Draft\".to_string(), \
      Vec::new(), Vec::new());";
      Act "overlay.composer.move_cursor_to_end();";
      Check "assert_eq!(overlay.unanswered_count(), 2);";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_eq!(overlay.answers[0].answer_committed, true);";
      Check "assert_eq!(overlay.unanswered_count(), 1);" ]

(* src/bottom_pane/request_user_input/mod.rs:2996 *)
let freeform_enter_with_empty_text_is_unanswered () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_without_options(\"q1\", \
      \"Notes\"), question_without_options(\"q2\", \"More\"), ], ), tx, \
      true, false, false, );";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_eq!(overlay.answers[0].answer_committed, false);";
      Check "assert_eq!(overlay.unanswered_count(), 2);" ]

(* src/bottom_pane/request_user_input/mod.rs:3019 *)
let freeform_shift_enter_inserts_newline_without_advancing () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_without_options(\"q1\", \
      \"Notes\"), question_without_options(\"q2\", \"More\"), ], ), tx, \
      true, true, false, );";
      Act "overlay .composer .set_text_content(\"Draft\".to_string(), \
      Vec::new(), Vec::new());";
      Act "overlay.composer.move_cursor_to_end();";
      Act "overlay.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::SHIFT));";
      Check "assert_eq!(overlay.current_index(), 0);";
      Check "assert_eq!(overlay.composer.current_text_with_pending(), \
      \"Draft\\n\");";
      Check "assert_eq!(overlay.answers[0].answer_committed, false);" ]

(* src/bottom_pane/request_user_input/mod.rs:3048 *)
let freeform_uses_configured_composer_submit_binding () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "keymap.composer.submit = \
      vec![crate::key_hint::ctrl(KeyCode::Char('j'))];";
      Setup "let mut overlay = RequestUserInputOverlay::new_with_keymap \
      ( request_event( \"turn-1\", vec![ question_without_options(\"q1\", \
      \"Notes\"), question_without_options(\"q2\", \"More\"), ], ), tx, \
      true, false, false, keymap, );";
      Act "overlay .composer .set_text_content(\"Draft\".to_string(), \
      Vec::new(), Vec::new());";
      Act "overlay.composer.move_cursor_to_end();";
      Act "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('j'), \
       KeyModifiers::CONTROL));";
      Check "assert_eq!(overlay.current_index(), 1);";
      Check "assert_eq!(overlay.answers[0].answer_committed, true);" ]

(* src/bottom_pane/request_user_input/mod.rs:3079 *)
let freeform_submit_binding_wins_over_question_navigation () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "keymap.composer.submit = \
      vec![crate::key_hint::ctrl(KeyCode::Char('n'))];";
      Setup "let mut overlay = RequestUserInputOverlay::new_with_keymap \
      ( request_event( \"turn-1\", vec![ question_without_options(\"q1\", \
      \"Notes\"), question_without_options(\"q2\", \"More\"), ], ), tx, \
      true, false, false, keymap, );";
      Act "overlay .composer .set_text_content(\"Draft\".to_string(), \
      Vec::new(), Vec::new());";
      Act "overlay.composer.move_cursor_to_end();";
      Act "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('n'), \
       KeyModifiers::CONTROL));";
      Check "assert_eq!(overlay.current_index(), 1);";
      Check "assert_eq!(overlay.answers[0].answer_committed, true);" ]

(* src/bottom_pane/request_user_input/mod.rs:3110 *)
let freeform_questions_submit_empty_when_empty () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_without_options(\"q1\", \
      \"Notes\")]), tx, true, false, false, );";
      Act "overlay.submit_answers();";
      Setup "let event = rx.try_recv().expect(\"expected AppEvent\");";
      Setup "let (_, _, response) = expect_user_input_answer(event);";
      Setup "let answer = response.answers.get(\"q1\").expect(\"answer \
      missing\");";
      Check "assert_eq!(answer.answers, Vec::<String>::new());" ]

(* src/bottom_pane/request_user_input/mod.rs:3129 *)
let freeform_draft_is_not_submitted_without_enter () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_without_options(\"q1\", \
      \"Notes\")]), tx, true, false, false, );";
      Act "overlay .composer .set_text_content(\"Draft \
      text\".to_string(), Vec::new(), Vec::new());";
      Act "overlay.composer.move_cursor_to_end();";
      Act "overlay.submit_answers();";
      Setup "let event = rx.try_recv().expect(\"expected AppEvent\");";
      Setup "let (_, _, response) = expect_user_input_answer(event);";
      Setup "let answer = response.answers.get(\"q1\").expect(\"answer \
      missing\");";
      Check "assert_eq!(answer.answers, Vec::<String>::new());" ]

(* src/bottom_pane/request_user_input/mod.rs:3152 *)
let freeform_commit_resets_when_draft_changes () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_without_options(\"q1\", \
      \"Notes\"), question_without_options(\"q2\", \"More\"), ], ), tx, \
      true, false, false, );";
      Act "overlay .composer .set_text_content(\"Committed\".to_string( \
      ), Vec::new(), Vec::new());";
      Act "overlay.composer.move_cursor_to_end();";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_eq!(overlay.answers[0].answer_committed, true);";
      Setup "let _ = rx.try_recv();";
      Act "overlay.move_question( false);";
      Act "overlay .composer .set_text_content(\"Edited\".to_string(), \
      Vec::new(), Vec::new());";
      Act "overlay.composer.move_cursor_to_end();";
      Act "overlay.move_question( true);";
      Check "assert_eq!(overlay.answers[0].answer_committed, false);";
      Act "overlay.submit_answers();";
      Setup "let event = rx.try_recv().expect(\"expected AppEvent\");";
      Setup "let (_, _, response) = expect_user_input_answer(event);";
      Setup "let answer = response.answers.get(\"q1\").expect(\"answer \
      missing\");";
      Check "assert_eq!(answer.answers, Vec::<String>::new());" ]

(* src/bottom_pane/request_user_input/mod.rs:3193 *)
let notes_are_captured_for_selected_option () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \"Pick \
      one\")]), tx, true, false, false, );";
      Act "{ let answer = overlay.current_answer_mut().expect(\"answer \
       missing\");";
      Act "answer.options_state.selected_idx = Some(1);";
      Act "} overlay.select_current_option( false);";
      Act "overlay .composer .set_text_content(\"Notes for option \
      2\".to_string(), Vec::new(), Vec::new());";
      Act "overlay.composer.move_cursor_to_end();";
      Setup "let draft = overlay.capture_composer_draft();";
      Act "if let Some(answer) = overlay.current_answer_mut() { \
      answer.draft = draft;";
      Act "answer.answer_committed = true;";
      Act "} overlay.submit_answers();";
      Setup "let event = rx.try_recv().expect(\"expected AppEvent\");";
      Setup "let (_, _, response) = expect_user_input_answer(event);";
      Setup "let answer = response.answers.get(\"q1\").expect(\"answer \
      missing\");";
      Check "assert_eq!( answer.answers, vec![ \"Option 2\".to_string(), \
      \"user_note: Notes for option 2\".to_string(), ] );" ]

(* src/bottom_pane/request_user_input/mod.rs:3233 *)
let notes_submission_commits_selected_option () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_with_options(\"q1\", \
      \"Pick one\"), question_with_options(\"q2\", \"Pick two\"), ], ), tx, \
      true, false, false, );";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Act "overlay .composer .set_text_content(\"Notes\".to_string(), \
      Vec::new(), Vec::new());";
      Act "overlay.composer.move_cursor_to_end();";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert_eq!(overlay.current_index(), 1);";
      Setup "let answer = overlay.answers.first().expect(\"answer missing\");";
      Check "assert_eq!(answer.options_state.selected_idx, Some(1));";
      Check "assert!(answer.answer_committed);" ]

(* src/bottom_pane/request_user_input/mod.rs:3265 *)
let tab_and_enter_open_notes_for_other_option () =
  scenario
    [ Act "for key in [KeyCode::Tab, KeyCode::Enter] { let (tx, mut \
      rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", \
      vec![question_with_options_and_other(\"q1\", \"Pick one\")], ), tx, \
      true, false, false, );";
      Setup "let other_idx = overlay.options_len().saturating_sub(1);";
      Act "overlay .current_answer_mut() .expect(\"answer missing\") \
      .options_state .selected_idx = Some(other_idx);";
      Act "overlay.handle_key_event(KeyEvent::from(key));";
      Check "assert!(matches!(overlay.focus, Focus::Notes));";
      Check "assert!(overlay.notes_ui_visible());";
      Check "assert!(rx.try_recv().is_err());";
      Act "}" ]

(* src/bottom_pane/request_user_input/mod.rs:3294 *)
let is_other_adds_none_of_the_above_and_submits_it () =
  scenario
    [ Setup "let (tx, mut rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", \
      vec![question_with_options_and_other(\"q1\", \"Pick one\")], ), tx, \
      true, false, false, );";
      Setup "let rows = overlay.option_rows();";
      Setup "let other_row = rows.last().expect(\"expected \
      none-of-the-above row\");";
      Check "assert_eq!(other_row.name, \" 4. None of the above\");";
      Check "assert_eq!( other_row.description.as_deref(), \
      Some(OTHER_OPTION_DESCRIPTION) );";
      Setup "let other_idx = overlay.options_len().saturating_sub(1);";
      Act "{ let answer = overlay.current_answer_mut().expect(\"answer \
       missing\");";
      Act "answer.options_state.selected_idx = Some(other_idx);";
      Act "} overlay .composer .set_text_content(\"Custom \
      answer\".to_string(), Vec::new(), Vec::new());";
      Act "overlay.composer.move_cursor_to_end();";
      Setup "let draft = overlay.capture_composer_draft();";
      Act "if let Some(answer) = overlay.current_answer_mut() { \
      answer.draft = draft;";
      Act "answer.answer_committed = true;";
      Act "} overlay.submit_answers();";
      Setup "let event = rx.try_recv().expect(\"expected AppEvent\");";
      Setup "let (_, _, response) = expect_user_input_answer(event);";
      Setup "let answer = response.answers.get(\"q1\").expect(\"answer \
      missing\");";
      Check "assert_eq!( answer.answers, vec![ \
      OTHER_OPTION_LABEL.to_string(), \"user_note: Custom \
      answer\".to_string(), ] );" ]

(* src/bottom_pane/request_user_input/mod.rs:3345 *)
let large_paste_is_preserved_when_switching_questions () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_without_options(\"q1\", \
      \"First\"), question_without_options(\"q2\", \"Second\"), ], ), tx, \
      true, false, false, );";
      Setup "let large = \"x\".repeat(1_500);";
      Act "overlay.composer.handle_paste(large.clone());";
      Act "overlay.move_question( true);";
      Setup "let draft = &overlay.answers[0].draft;";
      Check "assert_eq!(draft.pending_pastes.len(), 1);";
      Check "assert_eq!(draft.pending_pastes[0].1, large);";
      Check "assert!(draft.text.contains(&draft.pending_pastes[0].0));";
      Check "assert_eq!(draft.text_with_pending(), large);" ]

(* src/bottom_pane/request_user_input/mod.rs:3373 *)
let pending_paste_placeholder_survives_submission_and_back_navigation () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_with_options(\"q1\", \
      \"First\"), question_with_options(\"q2\", \"Second\"), ], ), tx, \
      true, false, false, );";
      Setup "let large = \"x\".repeat(1_200);";
      Act "overlay.focus = Focus::Notes;";
      Act "overlay.ensure_selected_for_notes();";
      Act "overlay.composer.handle_paste(large.clone());";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Act "overlay.handle_key_event(KeyEvent::new(KeyCode::Char('p'), \
       KeyModifiers::CONTROL));";
      Setup "let draft = &overlay.answers[0].draft;";
      Check "assert_eq!(draft.pending_pastes.len(), 1);";
      Check "assert!(draft.text.contains(&draft.pending_pastes[0].0));";
      Check "assert_eq!(draft.text_with_pending(), large);" ]

(* src/bottom_pane/request_user_input/mod.rs:3404 *)
let request_user_input_options_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", \
      vec![question_with_options_and_other(\"q1\", \"Area\")], ), tx, \
      true, false, false, );";
      Setup "let area = Rect::new(0, 0, 120, 16);";
      Snapshot "insta::assert_snapshot!( \"request_user_input_options\", \
      render_snapshot(&overlay, area) );" ]

(* src/bottom_pane/request_user_input/mod.rs:3424 *)
let request_user_input_options_notes_visible_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \
      \"Area\")]), tx, true, false, false, );";
      Snapshot "{ let answer = overlay.current_answer_mut().expect(\"answer \
       missing\");";
      Act "answer.options_state.selected_idx = Some(0);";
      Act "} overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Setup "let area = Rect::new(0, 0, 120, 16);";
      Snapshot "insta::assert_snapshot!( \
      \"request_user_input_options_notes_visible\", \
      render_snapshot(&overlay, area) );" ]

(* src/bottom_pane/request_user_input/mod.rs:3447 *)
let request_user_input_tight_height_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \
      \"Area\")]), tx, true, false, false, );";
      Setup "let area = Rect::new(0, 0, 120, 10);";
      Snapshot "insta::assert_snapshot!( \
      \"request_user_input_tight_height\", render_snapshot(&overlay, \
      area) );" ]

(* src/bottom_pane/request_user_input/mod.rs:3464 *)
let layout_allocates_all_wrapped_options_when_space_allows () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", \
      vec![question_with_wrapped_options(\"q1\", \"Next Step\")], ), tx, \
      true, false, false, );";
      Setup "let width = 48u16;";
      Setup "let question_height = \
      overlay.wrapped_question(width).lines.len() as u16;";
      Setup "let options_height = overlay.options_required_height(width);";
      Setup "let extras = 1u16 .saturating_add(DESIRED_SPACERS_BETWEEN_ \
      SECTIONS) .saturating_add(overlay.footer_required_height(width)) \
      ;";
      Setup "let height = question_height \
      .saturating_add(options_height) .saturating_add(extras);";
      Setup "let sections = overlay.layout_sections(Rect::new(0, 0, \
      width, height));";
      Check "assert_eq!(sections.options_area.height, options_height);" ]

(* src/bottom_pane/request_user_input/mod.rs:3492 *)
let desired_height_keeps_spacers_and_preferred_options_visible () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", \
      vec![question_with_wrapped_options(\"q1\", \"Next Step\")], ), tx, \
      true, false, false, );";
      Setup "let width = 110u16;";
      Setup "let height = overlay.desired_height(width);";
      Setup "let content_area = menu_surface_inset(Rect::new(0, 0, \
      width, height));";
      Setup "let sections = overlay.layout_sections(content_area);";
      Setup "let preferred = overlay.options_required_height(content_ar \
      ea.width);";
      Check "assert_eq!(sections.options_area.height, preferred);";
      Setup "let question_bottom = sections.question_area.y + \
      sections.question_area.height;";
      Setup "let options_bottom = sections.options_area.y + \
      sections.options_area.height;";
      Setup "let spacer_after_question = \
      sections.options_area.y.saturating_sub(question_bottom);";
      Setup "let spacer_after_options = \
      sections.notes_area.y.saturating_sub(options_bottom);";
      Check "assert_eq!(spacer_after_question, 1);";
      Check "assert_eq!(spacer_after_options, 1);" ]

(* src/bottom_pane/request_user_input/mod.rs:3521 *)
let footer_wraps_tips_without_splitting_individual_tips () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_with_options(\"q1\", \
      \"Pick one\"), question_with_options(\"q2\", \"Pick two\"), ], ), tx, \
      true, false, false, );";
      Setup "let answer = overlay.current_answer_mut().expect(\"answer \
      missing\");";
      Act "answer.options_state.selected_idx = Some(0);";
      Setup "let width = 36u16;";
      Setup "let lines = overlay.footer_tip_lines(width);";
      Check "assert!(lines.len() > 1);";
      Setup "let separator_width = UnicodeWidthStr::width(TIP_SEPARATOR);";
      Act "for tips in lines { let used = \
      tips.iter().enumerate().fold(0usize, |acc, (idx, tip)| { let \
      tip_width = tip.width().min(width as usize); let extra = if idx \
      == 0 { tip_width } else { \
      separator_width.saturating_add(tip_width) }; acc.satura ...";
      Check "assert!(used <= width as usize);";
      Act "}" ]

(* src/bottom_pane/request_user_input/mod.rs:3558 *)
let request_user_input_wrapped_options_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", \
      vec![question_with_wrapped_options(\"q1\", \"Next Step\")], ), tx, \
      true, false, false, );";
      Snapshot "{ let answer = overlay.current_answer_mut().expect(\"answer \
       missing\");";
      Act "answer.options_state.selected_idx = Some(0);";
      Act "} let width = 110u16;";
      Setup "let question_height = \
      overlay.wrapped_question(width).lines.len() as u16;";
      Setup "let options_height = overlay.options_required_height(width);";
      Setup "let height = 1u16 .saturating_add(question_height) \
      .saturating_add(options_height) .saturating_add(8);";
      Setup "let area = Rect::new(0, 0, width, height);";
      Snapshot "insta::assert_snapshot!( \
      \"request_user_input_wrapped_options\", render_snapshot(&overlay, \
      area) );" ]

(* src/bottom_pane/request_user_input/mod.rs:3591 *)
let request_user_input_long_option_text_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", \
      vec![question_with_very_long_option_text(\"q1\", \"Status\")], ), \
      tx, true, false, false, );";
      Setup "let area = Rect::new(0, 0, 120, 18);";
      Snapshot "insta::assert_snapshot!( \
      \"request_user_input_long_option_text\", \
      render_snapshot(&overlay, area) );" ]

(* src/bottom_pane/request_user_input/mod.rs:3611 *)
let selected_long_wrapped_option_stays_visible () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", \
      vec![question_with_long_scroll_options(\"q1\", \"Scroll\")], ), tx, \
      true, false, false, );";
      Setup "let answer = overlay.current_answer_mut().expect(\"answer \
      missing\");";
      Act "answer.options_state.selected_idx = Some(2);";
      Setup "let rendered = render_snapshot(&overlay, Rect::new(0, 0, \
      80, 20));";
      Check "assert!( rendered.contains(\"› 3. Use Detailed Hint C\"), \
      \"expected selected option to be visible in \
      viewport\\n{rendered}\" );" ]

(* src/bottom_pane/request_user_input/mod.rs:3634 *)
let request_user_input_footer_wrap_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_with_options(\"q1\", \
      \"Pick one\"), question_with_options(\"q2\", \"Pick two\"), ], ), tx, \
      true, false, false, );";
      Setup "let answer = overlay.current_answer_mut().expect(\"answer \
      missing\");";
      Act "answer.options_state.selected_idx = Some(1);";
      Setup "let width = 52u16;";
      Setup "let height = overlay.desired_height(width);";
      Setup "let area = Rect::new(0, 0, width, height);";
      Snapshot "insta::assert_snapshot!( \
      \"request_user_input_footer_wrap\", render_snapshot(&overlay, \
      area) );" ]

(* src/bottom_pane/request_user_input/mod.rs:3662 *)
let request_user_input_scroll_options_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ToolRequestUserInputQuestion { \
      id: \"q1\".to_string(), header: \"Next Step\".to_string(), \
      question: \"What would you like to do next?\".to_string(), \
      is_other: false, ...";
      Snapshot "{ let answer = overlay.current_answer_mut().expect(\"answer \
       missing\");";
      Act "answer.options_state.selected_idx = Some(3);";
      Act "} let area = Rect::new(0, 0, 120, 12);";
      Snapshot "insta::assert_snapshot!( \
      \"request_user_input_scrolling_options\", \
      render_snapshot(&overlay, area) );" ]

(* src/bottom_pane/request_user_input/mod.rs:3714 *)
let request_user_input_hidden_options_footer_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ToolRequestUserInputQuestion { \
      id: \"q1\".to_string(), header: \"Next Step\".to_string(), \
      question: \"What would you like to do next?\".to_string(), \
      is_other: false, ...";
      Snapshot "{ let answer = overlay.current_answer_mut().expect(\"answer \
       missing\");";
      Act "answer.options_state.selected_idx = Some(3);";
      Act "} let area = Rect::new(0, 0, 80, 10);";
      Snapshot "insta::assert_snapshot!( \
      \"request_user_input_hidden_options_footer\", \
      render_snapshot(&overlay, area) );" ]

(* src/bottom_pane/request_user_input/mod.rs:3766 *)
let wrapped_question_preserves_the_complete_url_destination () =
  scenario
    [ Setup "let url = \"https://github.com/openai/codex/pull/12345?diff \
      =split\";";
      Setup "let (tx, _rx) = test_sender();";
      Setup "let mut question = question_without_options(\"q1\", \
      \"Release\");";
      Act "question.question = format!(\"Review the release\\n\\nReview \
      {url} before choosing.\");";
      Setup "let overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question]), tx, true, false, \
      false, );";
      Setup "let area = Rect::new(0, 0, 40, 18);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "overlay.render(area, &mut buf);";
      Setup "let linked = buf .content .iter() .filter(|cell| \
      cell.symbol().contains(\"\\x1b]8;;\")) .map(|cell| { \
      assert!(cell.symbol().starts_with(&format!(\"\\x1b]8;;{url}\\x07\")) \
      ); crate::terminal_hyperlinks::strip_osc8(cell.symbol()) }) \
      .collect::<Str ...";
      Check "assert_eq!(linked, url);";
      Setup "let visible = buf .content .chunks(40) .map(|row| { \
      row.iter() .map(|cell| \
      crate::terminal_hyperlinks::strip_osc8(cell.symbol())) \
      .collect::<String>() .trim_end() .to_owned() }) \
      .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(\"request_user_input_wrapped_url\", \
      visible);" ]

(* src/bottom_pane/request_user_input/mod.rs:3807 *)
let request_user_input_freeform_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_without_options(\"q1\", \
      \"Goal\")]), tx, true, false, false, );";
      Setup "let area = Rect::new(0, 0, 120, 10);";
      Snapshot "insta::assert_snapshot!( \"request_user_input_freeform\", \
      render_snapshot(&overlay, area) );" ]

(* src/bottom_pane/request_user_input/mod.rs:3824 *)
let request_user_input_freeform_chord_only_submit_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.composer.submit = \
      Some(KeybindingsSpec::One(KeybindingSpec( \"ctrl-x \
      enter\".to_string(), )));";
      Setup "let keymap = RuntimeKeymap::from_config(&config).expect(\"v \
      alid submit chord\");";
      Setup "let overlay = RequestUserInputOverlay::new_with_keymap( \
      request_event(\"turn-1\", vec![question_without_options(\"q1\", \
      \"Goal\")]), tx, true, false, false, keymap, );";
      Setup "let area = Rect::new( 0, 0, 120, 10, );";
      Setup "let snapshot = render_snapshot(&overlay, area) .lines() \
      .map(str::trim_end) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(snapshot, @\" Question 1/1 (1 \
      unanswered) Share details. › Type your answer (optional) ⌃x \
      enter to submit answer | esc to interrupt \");" ]

(* src/bottom_pane/request_user_input/mod.rs:3862 *)
let request_user_input_freeform_remapped_submit_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "keymap.composer.submit = \
      vec![crate::key_hint::ctrl(KeyCode::Char('j'))];";
      Setup "let overlay = RequestUserInputOverlay::new_with_keymap( \
      request_event(\"turn-1\", vec![question_without_options(\"q1\", \
      \"Goal\")]), tx, true, false, false, keymap, );";
      Setup "let area = Rect::new(0, 0, 120, 10);";
      Snapshot "insta::assert_snapshot!( \
      \"request_user_input_freeform_remapped_submit\", \
      render_snapshot(&overlay, area) );" ]

(* src/bottom_pane/request_user_input/mod.rs:3882 *)
let request_user_input_freeform_remapped_interrupt_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "keymap.chat.interrupt_turn = \
      vec![crate::key_hint::plain(KeyCode::F(12))];";
      Setup "let overlay = RequestUserInputOverlay::new_with_keymap( \
      request_event(\"turn-1\", vec![question_without_options(\"q1\", \
      \"Goal\")]), tx, true, false, false, keymap, );";
      Setup "let area = Rect::new(0, 0, 120, 10);";
      Snapshot "insta::assert_snapshot!( \
      \"request_user_input_freeform_remapped_interrupt\", \
      render_snapshot(&overlay, area) );" ]

(* src/bottom_pane/request_user_input/mod.rs:3902 *)
let request_user_input_multi_question_first_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_with_options(\"q1\", \
      \"Area\"), question_without_options(\"q2\", \"Goal\"), ], ), tx, \
      true, false, false, );";
      Setup "let area = Rect::new(0, 0, 120, 15);";
      Snapshot "insta::assert_snapshot!( \
      \"request_user_input_multi_question_first\", \
      render_snapshot(&overlay, area) );" ]

(* src/bottom_pane/request_user_input/mod.rs:3925 *)
let request_user_input_multi_question_last_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_with_options(\"q1\", \
      \"Area\"), question_without_options(\"q2\", \"Goal\"), ], ), tx, \
      true, false, false, );";
      Act "overlay.move_question( true);";
      Setup "let area = Rect::new(0, 0, 120, 12);";
      Snapshot "insta::assert_snapshot!( \
      \"request_user_input_multi_question_last\", \
      render_snapshot(&overlay, area) );" ]

(* src/bottom_pane/request_user_input/mod.rs:3949 *)
let request_user_input_unanswered_confirmation_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event( \"turn-1\", vec![ question_with_options(\"q1\", \
      \"Area\"), question_without_options(\"q2\", \"Goal\"), ], ), tx, \
      true, false, false, );";
      Act "overlay.open_unanswered_confirmation();";
      Setup "let area = Rect::new(0, 0, 80, 12);";
      Snapshot "insta::assert_snapshot!( \
      \"request_user_input_unanswered_confirmation\", \
      render_snapshot(&overlay, area) );" ]

(* src/bottom_pane/request_user_input/mod.rs:3975 *)
let options_scroll_while_editing_notes () =
  scenario
    [ Setup "let (tx, _rx) = test_sender();";
      Setup "let mut overlay = RequestUserInputOverlay::new( \
      request_event(\"turn-1\", vec![question_with_options(\"q1\", \"Pick \
      one\")]), tx, true, false, false, );";
      Act "overlay.select_current_option( false);";
      Act "overlay.focus = Focus::Notes;";
      Act "overlay .composer .set_text_content(\"Notes\".to_string(), \
      Vec::new(), Vec::new());";
      Act "overlay.composer.move_cursor_to_end();";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Setup "let answer = overlay.current_answer().expect(\"answer \
      missing\");";
      Check "assert_eq!(answer.options_state.selected_idx, Some(1));";
      Check "assert!(!answer.answer_committed);" ]

(* ---- src/bottom_pane/request_user_input/render_tests.rs ---- *)

(* src/bottom_pane/request_user_input/render_tests.rs:12 *)
let halfwidth_sound_marks_are_truncated_at_a_grapheme_boundary () =
  scenario
    [ Setup "let line = Line::from(\"abｶﾞ tail\");";
      Check "assert_eq!( truncate_line_word_boundary_with_ellipsis(line \
      , 4), Line::from(vec![Span::raw(\"ab\"), Span::raw(\"…\")]) );" ]

(* src/bottom_pane/request_user_input/render_tests.rs:22 *)
let halfwidth_sound_marks_are_truncated_and_rendered_at_a_grapheme_boundary () =
  scenario
    [ Setup "let lines = [ Line::from(vec![\"ab\".bold(), \"ｶﾞ\".cyan(), \" \
      tail\".dim()]), Line::from(vec![\"xy\".bold(), \"ﾊﾟ\".magenta(), \" \
      tail\".dim()]), ] .map(|line| \
      truncate_line_word_boundary_with_ellipsis(line, 5));";
      Setup "let area = Rect::new(0, 0, 5, 2);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "Paragraph::new(lines.to_vec()).render(area, &mut buf);";
      Snapshot "insta::assert_snapshot!( \
      \"request_user_input_halfwidth_sound_marks_truncation\", \
      format!(\"{buf:?}\\n{lines:#?}\") );" ]

(* ---- src/bottom_pane/request_user_input/tests/long_question_tests.rs ---- *)

(* src/bottom_pane/request_user_input/tests/long_question_tests.rs:48 *)
let screen_text () =
  scenario
    [ Act "render_snapshot(overlay, area) .lines() \
      .map(str::trim_end) .collect::<Vec<_>>() .join(\"\\n\")" ]

(* src/bottom_pane/request_user_input/tests/long_question_tests.rs:57 *)
let long_question_can_be_read_and_answered_in_a_short_terminal () =
  scenario
    [ Act "for mut overlay in [ freeform( 80, \
      RuntimeKeymap::defaults()), choices( 80), ] { let has_options = \
      overlay.has_options();";
      Setup "let area = terminal(&overlay);";
      Check "assert!(area.height < 30);";
      Act "if has_options { overlay.handle_key_event(KeyEvent::from(K \
      eyCode::Tab));";
      Act "} let snapshot = screen_text(&overlay, area);";
      Snapshot "if has_options { insta::assert_snapshot!(snapshot, @\" \
      Question 1/1 (1 unanswered) · page 1/14 (⌥pgup/⌥pgdn) + \
      proposed line 01 + proposed line 02 + proposed line 03 + \
      proposed line 04 + proposed line 05 + proposed line 06 › 1. \
      Option 1 F ...";
      Snapshot "} else { insta::assert_snapshot!(snapshot, @\" Question \
      1/1 (1 unanswered) · page 1/10 (⌥pgup/⌥pgdn) + proposed line 01 \
      + proposed line 02 + proposed line 03 + proposed line 04 + \
      proposed line 05 + proposed line 06 + proposed line 07 + pr ...";
      Act "} overlay.handle_key_event(KeyEvent::from(KeyCode::Char('y')));";
      Check "assert!(overlay.cursor_pos(area).is_some());";
      Setup "let mut screen = render_snapshot(&overlay, area);";
      Act "while !screen.contains(\"proposed line 80\") { \
      overlay.handle_key_event(alt(KeyCode::PageDown));";
      Setup "let next = render_snapshot(&overlay, area);";
      Check "assert_ne!(screen, next);";
      Act "screen = next;";
      Act "} assert!(screen.contains(\"enter to submit answer\"));";
      Act "overlay.handle_key_event(alt(KeyCode::PageUp));";
      Check "assert!(!render_snapshot(&overlay, \
      area).contains(\"proposed line 80\"));";
      Check "assert_eq!(overlay.composer.current_text(), \"y\");";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert!(overlay.done);";
      Act "}" ]

(* src/bottom_pane/request_user_input/tests/long_question_tests.rs:125 *)
let narrow_question_keeps_page_count_and_paging_hint () =
  scenario
    [ Setup "let mut overlay = freeform( 80, RuntimeKeymap::defaults());";
      Setup "let width = 40;";
      Setup "let area = Rect::new(0, 0, width, \
      overlay.desired_height(width));";
      Act "render_snapshot(&overlay, area);";
      Act "overlay.handle_key_event(alt(KeyCode::PageDown));";
      Snapshot "insta::assert_snapshot!(screen_text(&overlay, area), @\" \
      page 2/10 · Q1/1 + proposed line 09 + proposed line 10 + \
      proposed line 11 + proposed line 12 + proposed line 13 + \
      proposed line 14 + proposed line 15 + proposed line 16 › Type \
      your ...";
      Act "overlay.request.is_blocking = false;";
      Setup "let now = Instant::now();";
      Act "overlay.request_started_at = now - AUTO_RESOLUTION_HIDDEN_GRACE;";
      Setup "let screen = render_snapshot_at(&overlay, area, now);";
      Check "assert!(screen.contains(\"page 2/10 · auto-resolves in 1m \
      00s\"));";
      Check "assert!(screen.contains(\"⌥pgup/⌥pgdn to page\"));" ]

(* src/bottom_pane/request_user_input/tests/long_question_tests.rs:159 *)
let paging_yields_to_custom_submit_and_displays_the_fallback () =
  scenario
    [ Setup "let mut keymap = RuntimeKeymap::defaults();";
      Setup "let submit = alt(KeyCode::PageDown);";
      Act "keymap.composer.submit = vec![KeyBinding::from_event(submit)];";
      Setup "let mut overlay = freeform( 80, keymap);";
      Setup "let area = terminal(&overlay);";
      Setup "let screen = render_snapshot(&overlay, area);";
      Check "assert!(screen.contains(\"⌃pgup/⌃pgdn\"));";
      Check "assert!(screen.contains(\"⌥pgdn to submit answer\"));";
      Act "overlay.handle_key_event(KeyEvent::new(KeyCode::PageDown, \
      KeyModifiers::CONTROL));";
      Check "assert!(render_snapshot(&overlay, area).contains(\"page \
      2/10\"));";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Char('y')));";
      Act "overlay.handle_key_event(submit);";
      Check "assert!(overlay.done);" ]

(* src/bottom_pane/request_user_input/tests/long_question_tests.rs:176 *)
let resizing_keeps_the_first_visible_line_and_uses_the_new_page_size () =
  scenario
    [ Setup "let mut overlay = freeform( 80, RuntimeKeymap::defaults());";
      Setup "let mut area = terminal(&overlay);";
      Act "render_snapshot(&overlay, area);";
      Setup "let next = alt(KeyCode::PageDown);";
      Act "for _ in 0..4 { overlay.handle_key_event(next);";
      Act "} assert!(render_snapshot(&overlay, \
      area).contains(\"proposed line 33\"));";
      Act "area.height -= 4;";
      Setup "let screen = render_snapshot(&overlay, area);";
      Check "assert!(screen.contains(\"page 9/20\"));";
      Check "assert!(screen.contains(\"proposed line 33\"));";
      Act "overlay.handle_key_event(next);";
      Check "assert!(render_snapshot(&overlay, \
      area).contains(\"proposed line 37\"));";
      Act "area.height += 4;";
      Check "assert!(render_snapshot(&overlay, \
      area).contains(\"proposed line 37\"));";
      Act "overlay.handle_key_event(next);";
      Check "assert!(render_snapshot(&overlay, \
      area).contains(\"proposed line 41\"));" ]

(* src/bottom_pane/request_user_input/tests/long_question_tests.rs:198 *)
let opening_notes_keeps_the_first_visible_line () =
  scenario
    [ Setup "let mut overlay = choices( 80);";
      Setup "let area = terminal(&overlay);";
      Act "render_snapshot(&overlay, area);";
      Act "overlay.handle_key_event(alt(KeyCode::PageDown));";
      Act "overlay.handle_key_event(alt(KeyCode::PageDown));";
      Check "assert!(render_snapshot(&overlay, \
      area).contains(\"proposed line 17\"));";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Setup "let screen = render_snapshot(&overlay, area);";
      Check "assert!(screen.contains(\"Add notes\"));";
      Check "assert!(screen.contains(\"proposed line 17\"));";
      Check "assert!(!screen.contains(\"proposed line 16\"));" ]

(* src/bottom_pane/request_user_input/tests/long_question_tests.rs:213 *)
let eight_lines_fit_with_options_and_notes_at_desired_height () =
  scenario
    [ Setup "let mut overlay = choices( 8);";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Setup "let area = terminal(&overlay);";
      Setup "let screen = render_snapshot(&overlay, area);";
      Check "assert!(screen.contains(\"proposed line 08\"));";
      Check "assert!(screen.contains(\"Add notes\"));";
      Check "assert!(!screen.contains(\"page 1/\"));" ]

(* src/bottom_pane/request_user_input/tests/long_question_tests.rs:224 *)
let short_terminal_keeps_typed_notes_and_cursor_visible () =
  scenario
    [ Setup "let mut overlay = choices( 80);";
      Setup "let area = Rect::new(0, 0, 40, 11);";
      Act "overlay.handle_key_event(KeyEvent::from(KeyCode::Tab));";
      Act "for ch in \"Keep the tests\".chars() { \
      overlay.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));";
      Act "} let screen = render_snapshot(&overlay, area);";
      Setup "let (x, y) = overlay.cursor_pos(area).expect(\"notes cursor\");";
      Setup "let row = screen.lines().nth(usize::from(y)).expect(\"visib \
      le row\");";
      Setup "let before_cursor: String = \
      row.chars().take(usize::from(x)).collect();";
      Check "assert!(before_cursor.ends_with(\"Keep the tests\"));";
      Check "assert!(screen.contains(\"Option 1\"));";
      Check "assert!(screen.contains(\"page 1/80\"));" ]

(* src/bottom_pane/request_user_input/tests/long_question_tests.rs:241 *)
let rewrapping_keeps_the_same_source_text_at_the_top () =
  scenario
    [ Setup "let mut overlay = freeform( 1, RuntimeKeymap::defaults());";
      Setup "let paragraph = (0..240) .map(|i| format!(\"word{i:03}\")) \
      .collect::<Vec<_>>() .join(\" \");";
      Act "overlay.request.questions[0].question = \
      format!(\"Intro\\n{paragraph}\");";
      Setup "let mut area = terminal(&overlay);";
      Act "render_snapshot(&overlay, area);";
      Act "overlay.handle_key_event(alt(KeyCode::PageDown));";
      Setup "let first_row = |area| { let screen = \
      render_snapshot(&overlay, area);";
      Setup "let row = screen .lines() .find(|row| \
      row.contains(\"word\")) .expect(\"first row\");";
      Act "row.trim().to_owned() };";
      Setup "let original = first_row(area);";
      Setup "let word = original.split_whitespace().next().expect(\"firs \
      t word\");";
      Act "for width in [40, 113, 54, 86] { area.width = width;";
      Check "assert!(first_row(area).contains(word));";
      Act "} assert_eq!(first_row(area), original);" ]

(* src/bottom_pane/request_user_input/tests/long_question_tests.rs:268 *)
let occupied_page_up_keymap () =
  scenario
    [ Setup "let mut keymap = RuntimeKeymap::defaults();";
      Setup "let modifiers = [ KeyModifiers::ALT, \
      KeyModifiers::CONTROL, KeyModifiers::ALT | KeyModifiers::SHIFT, \
      KeyModifiers::CONTROL | KeyModifiers::SHIFT, \
      KeyModifiers::CONTROL | KeyModifiers::ALT, ];";
      Act "keymap .list .page_up .extend(modifiers.map(|m| \
      KeyBinding::new(KeyCode::PageUp, m)));";
      Act "keymap" ]

(* src/bottom_pane/request_user_input/tests/long_question_tests.rs:285 *)
let occupied_page_up_variants_use_home_and_end_or_independent_keys () =
  scenario
    [ Setup "let mut keymap = occupied_page_up_keymap();";
      Act "for down in [KeyCode::End, KeyCode::PageDown] { if down \
      == KeyCode::PageDown { \
      keymap.list.jump_bottom.push(alt_binding(KeyCode::End));";
      Act "} let mut overlay = freeform( 80, keymap.clone());";
      Setup "let area = terminal(&overlay);";
      Setup "let up = alt(KeyCode::Home);";
      Setup "let next = alt(down);";
      Setup "let home = alt_binding(KeyCode::Home).display_label();";
      Setup "let hint = format!(\"{home}/{}\", \
      alt_binding(down).display_label());";
      Check "assert!(render_snapshot(&overlay, area).contains(&hint));";
      Act "overlay.handle_key_event(next);";
      Check "assert!(render_snapshot(&overlay, area).contains(\"page \
      2/10\"));";
      Act "overlay.handle_key_event(up);";
      Check "assert!(render_snapshot(&overlay, area).contains(\"page \
      1/10\"));";
      Act "}" ]

(* src/bottom_pane/request_user_input/tests/long_question_tests.rs:306 *)
let one_available_direction_can_cycle_through_the_whole_question () =
  scenario
    [ Setup "let mut keymap = occupied_page_up_keymap();";
      Act "keymap.list.jump_top.push(alt_binding(KeyCode::Home));";
      Setup "let mut overlay = freeform( 10, keymap);";
      Setup "let area = terminal(&overlay);";
      Setup "let next = alt(KeyCode::PageDown);";
      Check "assert!(render_snapshot(&overlay, area).contains(\"page \
      1/2 (⌥pgdn)\"));";
      Act "overlay.handle_key_event(next);";
      Check "assert!(render_snapshot(&overlay, \
      area).contains(\"proposed line 10\"));";
      Act "overlay.handle_key_event(next);";
      Check "assert!(render_snapshot(&overlay, \
      area).contains(\"proposed line 01\"));" ]

let all_scenarios =
  [ esc_in_options_mode_interrupts ();
    esc_in_notes_mode_clears_notes_and_hides_ui ();
    esc_in_notes_mode_with_text_clears_notes_and_hides_ui ();
    esc_drops_committed_answers ();
    backspace_in_options_clears_selection ();
    backspace_on_empty_notes_closes_notes_ui ();
    tab_in_notes_clears_notes_and_hides_ui ();
    skipped_option_questions_count_as_unanswered ();
    highlighted_option_questions_are_unanswered ();
    freeform_requires_enter_with_text_to_mark_answered ();
    freeform_enter_with_empty_text_is_unanswered ();
    freeform_shift_enter_inserts_newline_without_advancing ();
    freeform_uses_configured_composer_submit_binding ();
    freeform_submit_binding_wins_over_question_navigation ();
    freeform_questions_submit_empty_when_empty ();
    freeform_draft_is_not_submitted_without_enter ();
    freeform_commit_resets_when_draft_changes ();
    notes_are_captured_for_selected_option ();
    notes_submission_commits_selected_option ();
    tab_and_enter_open_notes_for_other_option ();
    is_other_adds_none_of_the_above_and_submits_it ();
    large_paste_is_preserved_when_switching_questions ();
    pending_paste_placeholder_survives_submission_and_back_navigation ();
    request_user_input_options_snapshot ();
    request_user_input_options_notes_visible_snapshot ();
    request_user_input_tight_height_snapshot ();
    layout_allocates_all_wrapped_options_when_space_allows ();
    desired_height_keeps_spacers_and_preferred_options_visible ();
    footer_wraps_tips_without_splitting_individual_tips ();
    request_user_input_wrapped_options_snapshot ();
    request_user_input_long_option_text_snapshot ();
    selected_long_wrapped_option_stays_visible ();
    request_user_input_footer_wrap_snapshot ();
    request_user_input_scroll_options_snapshot ();
    request_user_input_hidden_options_footer_snapshot ();
    wrapped_question_preserves_the_complete_url_destination ();
    request_user_input_freeform_snapshot ();
    request_user_input_freeform_chord_only_submit_snapshot ();
    request_user_input_freeform_remapped_submit_snapshot ();
    request_user_input_freeform_remapped_interrupt_snapshot ();
    request_user_input_multi_question_first_snapshot ();
    request_user_input_multi_question_last_snapshot ();
    request_user_input_unanswered_confirmation_snapshot ();
    options_scroll_while_editing_notes ();
    halfwidth_sound_marks_are_truncated_at_a_grapheme_boundary ();
    halfwidth_sound_marks_are_truncated_and_rendered_at_a_grapheme_boundary ();
    screen_text ();
    long_question_can_be_read_and_answered_in_a_short_terminal ();
    narrow_question_keeps_page_count_and_paging_hint ();
    paging_yields_to_custom_submit_and_displays_the_fallback ();
    resizing_keeps_the_first_visible_line_and_uses_the_new_page_size ();
    opening_notes_keeps_the_first_visible_line ();
    eight_lines_fit_with_options_and_notes_at_desired_height ();
    short_terminal_keeps_typed_notes_and_cursor_visible ();
    rewrapping_keeps_the_same_source_text_at_the_top ();
    occupied_page_up_keymap ();
    occupied_page_up_variants_use_home_and_end_or_independent_keys ();
    one_available_direction_can_cycle_through_the_whole_question () ]

(* ---- executable semantic pins ---- *)
(* Long-question placeholder/tip surface plus the
   elicitation approval values sharing this pane. *)
let request_user_input_question_pin =
  let module R = Codex_bottom_pane_request_input in
  R.notes_placeholder = "Add notes"
  && R.answer_placeholder = "Type your answer (optional)"
  && R.select_option_placeholder
     = "Select an option to add notes"
  && R.notes_placeholder_for ~has_options:true
       ~selected_option:true
     = R.notes_placeholder
  && R.submit_tip_label ~question_count:2
       ~is_last_question:true
     = "to submit all"
  && R.approval_field_id = "__approval"
  && R.approval_values
     = [ "accept"; "accept_session"; "accept_always";
         "decline"; "cancel" ]
  && R.decline_form_key = "F6"
  && R.elicitation_min_overlay_height = 8

