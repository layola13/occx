(* Transcript view and select-mode checks: body transcription.
   Upstream: src/transcript_view_tests.rs 54, src/transcript_view/select_mode_tests.rs 50 at 52baeae
   (104 declarations), as ordered setup/act/check/
   snapshot step scenarios over the history-cell and
   transcript bodies already transcribed in the history and
   transcript surfaces.  Inputs, widths, keys, snapshot
   names and asserted text/styles follow upstream.
   ococ overlap: mini/tui_message shapes registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }


(* ---- src/transcript_view_tests.rs ---- *)


(* src/transcript_view_tests.rs:17: struct TestCell { text: String, renders: Arc<AtomicUsize>, } *)
type test_cell = { text : string; renders : int ref }
let make_test_cell ~text ~renders = { text; renders }

(* src/transcript_view_tests.rs:78 *)
let document_scroll_indicators_use_visible_rows_without_laying_out_the_tail () =
  scenario
    [ Setup "let cells = vec![ \
       cell(\"first\\nsecond\\nthird\\nfourth\\nfifth\"), \
       Arc::new(TestCell {";
      Act "text: \"last line wraps across several rows\".into(), \
       renders: Arc::clone(&tail_renders), }) as Arc<dyn \
       HistoryCell>,";
      Act "view.paint_document_scroll_indicators(area, &mut buffer, \
       &cells)";
      Check "assert_eq!( [buffer[(11, 0)].symbol(), buffer[(11, \
       2)].symbol()], [\" \", \"↓\"] )";
      Check "assert_eq!(tail_renders.load(Ordering::Relaxed), 0)";
      Check "assert_eq!( [buffer[(11, 0)].symbol(), buffer[(11, \
       2)].symbol()], [\"↑\", \"↓\"] )";
      Check "assert_eq!(tail_renders.load(Ordering::Relaxed), 0)";
      Check "assert_eq!( [buffer[(11, 0)].symbol(), buffer[(11, \
       2)].symbol()], [\"↑\", \" \"] )" ]

(* src/transcript_view_tests.rs:126 *)
let consecutive_user_prompts_share_one_background_block () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = vec![ \
       prompt(\"First steering message\"), prompt(\"Second \
       steering message\"), Arc::new(AgentMessageCell::new( \
       vec![\"Assistant ...";
      Act "/*is_first_line*/ true, )), \
       Arc::new(new_spoken_user_prompt(String::new())), \
       Arc::new(new_user_prompt( \" \".into(), \
       vec![TextElement::new((0..3).into(), Some(\" ...";
      Setup "let buffer = render(&mut view, &cells, /*width*/ 32, \
       /*height*/ 12)";
      Snapshot "insta::assert_snapshot!( \
       \"consecutive_user_prompts_share_one_background_block\", \
       format!(\"{buffer:?}\") )" ]

(* src/transcript_view_tests.rs:164 *)
let prompt_adjacency_uses_cached_retained_presentations () =
  scenario
    [ Setup "let renders = Arc::new(AtomicUsize::new(0))";
      Act "text: \"response\".into(), renders: Arc::clone(&renders), \
       }), prompt(\"steering\"),";
      Check "assert_eq!(renders.load(Ordering::Relaxed), 1)" ]

(* src/transcript_view_tests.rs:182 *)
let joined_prompt_preserves_source_offsets_across_rewrap () =
  scenario
    [ Setup "let cells = vec![prompt(\"older\"), \
       prompt(\"one\\n\\ntwo\")]";
      Setup "let unjoined = [Arc::clone(&cells[1])]";
      Setup "let source = view .current_layout(&unjoined, /*index*/ 0) \
       .unwrap() .text() .to_owned()";
      Setup "let joined = view.current_layout(&cells, /*index*/ \
       1).unwrap()";
      Check "assert_eq!( (joined.text(), joined.rewrap(/*width*/ \
       8).text()), (source.as_str(), source.as_str()) )" ]

(* src/transcript_view_tests.rs:200 *)
let detailed_only_reasoning_separates_user_prompts () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = vec![ \
       prompt(\"first\"), Arc::new(ReasoningSummaryCell::new( \
       \"Reasoning\".into(), \"visible detail\".into(), \
       Path::new(\".\"),";
      Act "/*transcript_only*/ true, )), prompt(\"second\"),";
      Check "assert!( detailed .current_layout(&cells, /*index*/ 2) \
       .unwrap() .separated )";
      Check "assert!( !compact .entry_layout(&cells, /*index*/ 2, \
       /*full_content*/ true) .unwrap() .separated )" ]

(* src/transcript_view_tests.rs:235 *)
let page_keys_follow_pager_scroll_bindings () =
  scenario
    [ Setup "let cells = [cell( (1..=30) .map(|row| format!(\"row \
       {row}\\n\")) .collect::<String>(), )]";
      Setup "for (label, pager, rows) in [ (\"default\", \
       serde_json::json!({}), 7), ( \"half page\", \
       serde_json::json!({";
      Check "assert_eq!( view.handle_key(KeyCode::PageUp.into(), \
       &cells).is_some(), rows != 0 )";
      Check "assert_eq!( scrolled, render(&mut expected, &cells, \
       /*width*/ 20, /*height*/ 8) )";
      Check "assert_eq!( view.handle_key(KeyCode::PageDown.into(), \
       &cells).is_some(), rows != 0 )";
      Check "assert_eq!( render(&mut view, &cells, /*width*/ 20, \
       /*height*/ 8), pre_scroll )";
      Check "assert!(view.handle_key(key, &cells).is_none())";
      Snapshot "insta::assert_snapshot!( \
       \"page_keys_follow_pager_scroll_bindings\", \
       frames.join(\"\\n\\n\") )" ]

(* src/transcript_view_tests.rs:306 *)
let terminal_output_disclosure_follows_live_history_and_keymap () =
  scenario
    [ Setup "let mut cell = new_active_exec_command( \
       \"output-test\".into(), vec![\"echo\".into()], Vec::new(), \
       CommandExecutionSource::Agent, /*interaction_input*/ None,";
      Setup "let live = text(&render( &mut view, &[], /*width*/ 72, \
       /*height*/ 6, ))";
      Setup "let committed = text(&render( &mut view, &cells, /*width*/ \
       72, /*height*/ 6, ))";
      Check "assert_eq!(live, committed)";
      Check "assert!(live.contains(&format!(\"+ 5 lines{hint}\")))";
      Check "note: Check where the hint is visible, so the copy/search \
       exclusion cannot pass vacuously.";
      Check "assert!( !view .layout(&cells, /*index*/ 0) .unwrap() \
       .text() .contains(hint) )";
      Check "assert_eq!( text(&render( &mut view, &cells, /*width*/ 72, \
       /*height*/ 6, )), live.replace(hint, expected), )" ]

(* src/transcript_view_tests.rs:385 *)
let terminal_output_disclosure_counts_only_revealable_lines () =
  scenario
    [ Setup "for (name, command, output, width, streamed) in [ (\"three \
       visible\", \"echo\", \"a\\nb\\nc\\n\".to_owned(), 64, \
       false), (\"one hidden\", \"echo\", \
       \"a\\nb\\nc\\nd\\n\".to_owned(), 64, ...";
      Act "( \"clipped line\", \"echo\", \
       \"abcdefghijklmnopqrstuvwxyz\\n\".to_owned(), 20, false, \
       (\"command only\", \"echo a\\necho b\", String::new(), 64, \
       false), ( \"storage truncated\",";
      Setup "let mut cell = new_active_exec_command( \
       \"output-test\".into(), vec![\"sh\".into(), \"-c\".into(), \
       command.into()], Vec::new(), \
       CommandExecutionSource::Agent,";
      Setup "let cells: [Arc<dyn HistoryCell>; 1] = [Arc::new(cell)]";
      Act "frames.push(format!( \"{name}\\n{}\", text(&render( &mut \
       TranscriptView::default(), &cells, width, /*height*/ 6, )) \
       .trim_end() ))";
      Snapshot "insta::assert_snapshot!(frames.join(\"\\n\\n\"))" ]

(* src/transcript_view_tests.rs:443 *)
let startup_warning_keeps_first_visible_header_in_place () =
  scenario
    [ Setup "let header: Arc<dyn HistoryCell> = \
       Arc::new(crate::history_cell::SessionHeaderHistoryCell::new( \
       \"gpt-test\".into(), /*reasoning_effort*/ None, ...";
      Act "\"test\", ))";
      Setup "let before = render(&mut view, &cells, /*width*/ 80, \
       /*height*/ 24)";
      Act "cells.push(Arc::new(crate::history_cell::StartupWarningsCell::new(vec! \
       [ \"Skill manifest is invalid.\".into(), ])) as Arc<dyn \
       HistoryCell>)";
      Check "assert_eq!( render(&mut view, &cells, /*width*/ 80, \
       /*height*/ 24), before )";
      Act "cells.insert(/*index*/ 0, header)";
      Check "assert_eq!( render(&mut view, &cells, /*width*/ 80, \
       /*height*/ 24), before )";
      Check "assert_eq!(crate::history_cell::warning_count(&cells), 1)" ]

(* src/transcript_view_tests.rs:474 *)
let hidden_initial_entries_do_not_add_a_separator_but_visible_entries_do () =
  scenario
    [ Setup "let cells = vec![cell(\"\"), cell(\"\"), cell(\"First\"), \
       cell(\"\"), cell(\"Second\")]";
      Act "view.sync_live_tail( /*width*/ 20, /*key*/ None, |_| \
       Some(vec![HyperlinkLine::from(\"Live\")]), )";
      Setup "let frame = render(&mut view, &cells, /*width*/ 20, \
       /*height*/ 5)";
      Snapshot "insta::assert_snapshot!(text(&frame), @\"";
      Act "view.scroll(&cells, /*rows*/ -100)";
      Check "assert_eq!(render(&mut view, &cells, /*width*/ 20, \
       /*height*/ 5), frame)" ]

(* src/transcript_view_tests.rs:502 *)
let partial_chat () =
  scenario
    [ Setup "let mut view = TranscriptView {";
      Act "history: TranscriptHistoryState::Partial, \
       ..TranscriptView::default()";
      Setup "let frame = chat(&mut view, cells, rows)" ]

(* src/transcript_view_tests.rs:512 *)
let partial_history_fills_upward_above_the_live_tail () =
  scenario
    [ Setup "let mut cells = vec![cell(\"\"), cell(\"Recent\")]";
      Act "view.sync_live_tail(/*width*/ 20, /*key*/ None, \
       tail(\"Live\"))";
      Check "assert!(view.remaining_area().is_empty())";
      Snapshot "insta::assert_debug_snapshot!(text(&partial), \
       @r#\"\"\\n\\n\\nRecent\\n\\nLive\"\"#)";
      Check "assert_eq!(chat(&mut view, &cells, /*rows*/ 6), partial)";
      Check "assert_eq!(text(&loading), \
       \"\\nEarlier\\n\\nRecent\\n\\nLive\")";
      Check "assert_eq!(text(&loading), \
       \"Earlier\\n\\nRecent\\n\\nNew\\n\")";
      Check "assert_eq!(chat(&mut view, &cells, /*rows*/ 6), loading)" ]

(* src/transcript_view_tests.rs:541 *)
let partial_history_removes_hidden_prompts_while_paused () =
  scenario
    [ Setup "let mut cells = vec![cell(\"context\"), \
       prompt(\"internal\"), cell(\"reply\")]";
      Setup "let (mut view, before) = partial_chat(&cells, /*rows*/ 10)";
      Check "assert!(text(&before).contains(\"internal\"))";
      Act "view.scroll(&cells, /*rows*/ -1)";
      Act "view.restart_search()";
      Act "cells.insert(/*index*/ 0, cell(\"Earlier\"))";
      Check "assert!(!view.is_following())";
      Snapshot "insta::assert_debug_snapshot!(text(&frame), \
       @r#\"\"\\n\\n\\n\\n\\nEarlier\\n\\ncontext\\n\\nreply\"\"#)" ]

(* src/transcript_view_tests.rs:558 *)
let reading_survives_prepend_and_new_output_then_returns_to_latest () =
  scenario
    [ Setup "let mut cells = vec![cell(\"older\\nline two\"), \
       cell(\"current\\nlast line\")]";
      Act "render(&mut view, &cells, /*width*/ 20, /*height*/ 3)";
      Act "view.scroll(&cells, /*rows*/ -2)";
      Setup "let before = text(&render( &mut view, &cells, /*width*/ \
       20, /*height*/ 3, ))";
      Act "cells.insert(/*index*/ 0, cell(\"loaded from history\"))";
      Act "cells.push(cell(\"new output\"))";
      Check "assert_eq!( text(&render( &mut view, &cells, /*width*/ 20, \
       /*height*/ 3 )), before )";
      Snapshot "insta::assert_snapshot!(text(&render(&mut view, &cells, \
       /*width*/ 20, /*height*/ 3)), @\"" ]

(* src/transcript_view_tests.rs:583 *)
let prepending_history_updates_pagination_position_before_the_next_frame () =
  scenario
    [ Setup "let mut cells = vec![cell(\"current first\"), \
       cell(\"current last\")]";
      Act "view.jump_to_entry(&cells, /*index*/ 0)";
      Check "assert!(view.near_start(&cells))";
      Setup "let earlier = (0..100) .map(|index| cell(format!(\"earlier \
       {index}\"))) .collect::<Vec<_>>()";
      Check "assert!(!view.needs_history(&cells))";
      Check "panic!(\"reading anchor\")";
      Check "assert_eq!( (anchor.key, anchor.index), \
       (EntryKey::cell(&cells[100]), 100) )" ]

(* src/transcript_view_tests.rs:606 *)
let scrolling_into_a_pending_page_holds_the_first_message_then_reveals_older_rows () =
  scenario
    [ Setup "let lineage = \
       crate::history_cell::ForkedThreadHistoryCell( \
       crate::history_cell::PlainHistoryCell::new(vec![\"Forked \
       thread\".into()]), )";
      Setup "let current = \
       cell(\"Current\\nNext\\nThird\\nFourth\\nFifth\\nLast\")";
      Check "assert_eq!( text(&compact), \"Loading earlier \
       messages…\\nCurrent\\nNext\\nThird\" )";
      Snapshot "insta::assert_snapshot!(waiting, @\"";
      Check "assert!(dim((0, 0)) && dim((5, 1)) && !dim((0, 3)))";
      Check "assert_eq!(draw(&mut view, &cells), waiting)";
      Check "assert_eq!(draw(&mut view, &cells), \
       \"\\n\\n\\nCurrent\\nNext\\nThird\")";
      Check "assert!(view.advance_history_scroll(&cells))" ]

(* src/transcript_view_tests.rs:682 *)
let prefetch_and_interrupting_a_wait_preserve_the_reading_anchor () =
  scenario
    [ Setup "for action in [\"prefetch\", \"scroll down\", \"select\"] \
       {";
      Setup "let mut cells = vec![cell(\"Alpha\\nB\\nC\\nD\\nE\\nF\")]";
      Act "view.scroll(&cells, if action == \"prefetch\" { -1 } else \
       { -3 })";
      Act "if action == \"scroll down\" {";
      Check "assert!(text(&waiting).contains(\"Loading…\"))";
      Check "assert_eq!(chat(&mut view, &cells, /*rows*/ 3), waiting)";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"Alpha\"))";
      Check "assert_eq!(after, before)" ]

(* src/transcript_view_tests.rs:712 *)
let beginning_wait_keeps_live_content_through_new_output_prepend_and_resize () =
  scenario
    [ Setup "let mut cells = vec![cell(\"previous answer\")]";
      Setup "let live = cell(\"live zero\\nlive one\\nlive two\\nlive \
       three\")";
      Setup "let before = render(&mut view, &cells, /*width*/ 20, \
       /*height*/ 2)";
      Act "cells.insert(/*index*/ 0, cell(\"older page\"))";
      Check "assert_eq!( render(&mut view, &cells, /*width*/ 20, \
       /*height*/ 2), before )";
      Act "render(&mut view, &cells, /*width*/ 12, /*height*/ 3)";
      Check "assert_eq!( (view.position, view.history), (reading, \
       TranscriptHistoryState::LoadingBeginning) )";
      Check "assert_eq!( render(&mut view, &cells, /*width*/ 20, \
       /*height*/ 2), before )" ]

(* src/transcript_view_tests.rs:749 *)
let transcript_interaction_cancels_pending_beginning_without_losing_received_history () =
  scenario
    [ Setup "for key in [ None, Some(KeyEvent::new(KeyCode::PageUp, \
       KeyModifiers::NONE)), Some(KeyEvent::new(KeyCode::F(3), \
       KeyModifiers::NONE)), ...";
      Setup "let mut cells = (0..20) .map(|index| cell(format!(\"line \
       {index}\"))) .collect::<Vec<_>>()";
      Act "render(&mut view, &cells, /*width*/ 24, /*height*/ 3)";
      Act "Some(key) if key.code == KeyCode::F(3) => \
       view.begin_search(), Some(key) => {";
      Act "view.handle_key(key, &cells)";
      Act "view.handle_mouse( MouseEvent {";
      Check "assert_eq!(view.history, \
       TranscriptHistoryState::LoadingOlder)";
      Check "assert_eq!( render(&mut view, &cells, /*width*/ 24, \
       /*height*/ 3), before )" ]

(* src/transcript_view_tests.rs:795 *)
let returning_to_latest_cancels_beginning_intent_while_retaining_the_loaded_page () =
  scenario
    [ Setup "let mut cells = vec![cell(\"newest answer\\nlast line\")]";
      Act "render(&mut view, &cells, /*width*/ 20, /*height*/ 2)";
      Act "view.handle_key(beginning, &cells)";
      Check "assert_eq!(view.history, \
       TranscriptHistoryState::LoadingBeginning)";
      Check "assert_eq!( (view.history, view.position), \
       (TranscriptHistoryState::LoadingOlder, Position::Latest), \
       )";
      Check "assert!(!view.needs_history(&cells))";
      Snapshot "insta::assert_snapshot!(text(&render(&mut view, &cells, \
       /*width*/ 20, /*height*/ 2)), @\"";
      Check "assert_eq!(view.history, \
       TranscriptHistoryState::LoadingBeginning)" ]

(* src/transcript_view_tests.rs:846 *)
let transcript_jumps_leave_typing_and_effort_shortcuts_to_the_composer () =
  scenario
    [ Setup "let cells = vec![cell(\"current answer\")]";
      Check "assert!(view.handle_key(key, &cells).is_none(), \
       \"{key:?}\")";
      Check "assert_eq!(view.position, Position::Latest)" ]

(* src/transcript_view_tests.rs:871 *)
let scrolling_to_latest_cancels_beginning_and_keeps_selection_when_the_final_page_arrives () =
  scenario
    [ Setup "for select in [false, true] {";
      Setup "let mut cells = vec![cell(\"older entry\"), cell(\"latest \
       answer\")]";
      Act "view.handle_key(KeyEvent::new(KeyCode::Home, \
       KeyModifiers::CONTROL), &cells)";
      Act "render(&mut view, &cells, /*width*/ 20, /*height*/ 2)";
      Act "if select {";
      Check "assert_eq!( (view.history, view.position, \
       view.selected_text(&cells)), ( \
       TranscriptHistoryState::LoadingOlder, Position::Latest, \
       selected.clone() )";
      Check "assert_eq!( (view.position, view.selected_text(&cells)), \
       (Position::Latest, selected), )";
      Check "assert!( text(&render( &mut view, &cells, /*width*/ 20, \
       /*height*/ 2 )) .contains(\"latest answer\") )" ]

(* src/transcript_view_tests.rs:925 *)
let single_row_scrolling_crosses_an_entry_separator_in_both_directions () =
  scenario
    [ Setup "let cells = vec![cell(\"first\"), cell(\"second\")]";
      Act "render(&mut view, &cells, /*width*/ 20, /*height*/ 1)";
      Setup "for rows in [-1, -1, 1, 1] {";
      Act "view.scroll(&cells, rows)";
      Act "frames.push(text(&render( &mut view, &cells, /*width*/ 20, \
       /*height*/ 1, )))";
      Check "assert_eq!(frames, [\"\", \"first\", \"\", \"second\"])" ]

(* src/transcript_view_tests.rs:940 *)
let selecting_within_an_edge_row_does_not_start_selection_autoscroll () =
  scenario
    [ Setup "let cells = vec![cell( (0..40) .map(|row| format!(\"row \
       {row:02}\\n\")) .collect::<String>(), )]";
      Setup "for edge in [0, 5] {";
      Check "assert!(!view.tick_selection(&cells))";
      Check "assert_eq!( render(&mut view, &cells, /*width*/ 20, \
       /*height*/ 6), before )";
      Check "assert_eq!(text(&selected), text(&before))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"row\"))";
      Check "assert!(!view.tick_selection(&cells))";
      Check "assert_eq!( render(&mut view, &cells, /*width*/ 20, \
       /*height*/ 6), selected )" ]

(* src/transcript_view_tests.rs:1028 *)
let wheel_scrolling_pauses_selection_autoscroll_until_the_next_drag () =
  scenario
    [ Setup "let cells = vec![cell( (0..40) .map(|row| format!(\"row \
       {row:02}\\n\")) .collect::<String>(), )]";
      Setup "for (kind, edge) in [ (MouseEventKind::ScrollUp, 0), \
       (MouseEventKind::ScrollDown, 5), ] {";
      Check "assert!(!view.tick_selection(&cells))";
      Check "assert!(view.tick_selection(&cells))";
      Check "assert!(!view.tick_selection(&cells))";
      Check "assert_eq!(render(&mut view, &cells, /*width*/ 20, \
       /*height*/ 6), after)";
      Check "assert_eq!(view.selected_text(&cells), selected)";
      Check "assert!(view.tick_selection(&cells))" ]

(* src/transcript_view_tests.rs:1096 *)
let only_visible_history_is_laid_out_and_repeated_frames_reuse_it () =
  scenario
    [ Setup "let renders = Arc::new(AtomicUsize::new(/*v*/ 0))";
      Setup "let mut cells = (0..10_000) .map(|index| {";
      Check "assert!( initial <= 12, \"laid out {initial} history \
       entries for a 20-row viewport\" )";
      Check "assert_eq!(renders.load(Ordering::Relaxed), initial)";
      Check "assert_eq!(renders.load(Ordering::Relaxed), initial)";
      Check "assert!(!view.needs_history(&cells))";
      Check "assert!(!view.needs_history(&cells))";
      Check "assert_eq!(renders.load(Ordering::Relaxed), warmed)" ]

(* src/transcript_view_tests.rs:1140 *)
let selection_copies_source_across_wraps_and_survives_prepend () =
  scenario
    [ Setup "let mut cells = vec![cell(\"alpha beta gamma delta\")]";
      Act "render(&mut view, &cells, /*width*/ 10, /*height*/ 5)";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 0, \
       /*clicks*/ 1)";
      Act "view.extend_selection(/*column*/ 5, /*row*/ 2)";
      Check "assert_eq!( view.selected_text(&cells), Some(\"alpha beta \
       gamma delta\".to_string()) )";
      Act "cells.insert(/*index*/ 0, cell(\"earlier page\"))";
      Act "render(&mut view, &cells, /*width*/ 20, /*height*/ 5)";
      Check "assert_eq!( view.selected_text(&cells), Some(\"alpha beta \
       gamma delta\".to_string()) )" ]

(* src/transcript_view_tests.rs:1159 *)
let resize_keeps_the_logical_reading_anchor () =
  scenario
    [ Setup "let mut cells = vec![cell( \"alpha beta gamma delta \
       epsilon zeta eta theta iota kappa lambda\", )]";
      Act "render(&mut view, &cells, /*width*/ 10, /*height*/ 2)";
      Check "panic!(\"reading anchor\")";
      Check "assert_eq!(view.position, Position::Reading(anchor))";
      Check "assert_eq!( text(&render( &mut view, &cells, /*width*/ 20, \
       /*height*/ 2 )), \"final answer\\n\" )";
      Check "assert!(!view.is_following())";
      Check "assert!(!view.unseen_activity)";
      Check "assert!(parked_screen(&mut view, &cells, /*active*/ \
       None).contains(\"new output\"))" ]

(* src/transcript_view_tests.rs:1189 *)
let zero_sized_viewport_is_safe_and_empty_history_accepts_navigation () =
  scenario
    [ Act "render(&mut view, &[], /*width*/ 0, /*height*/ 0)";
      Act "view.scroll(&[], /*rows*/ -10)";
      Act "view.scroll(&[], /*rows*/ 10)";
      Check "assert_eq!(view.selected_text(&[]), None)" ]

(* src/transcript_view_tests.rs:1198: struct MutableHistoryCell { version: Arc<AtomicUsize>, renders: Arc<AtomicUsize>, } *)
type mutable_history_cell = { version : int ref; renders : int ref }
let make_mutable_history_cell ~version ~renders = { version; renders }

(* src/transcript_view_tests.rs:1222 *)
let cached_mutable_history_prevents_reusing_painted_geometry () =
  scenario
    [ Act "version: Arc::new(AtomicUsize::new(/*v*/ 1)), renders: \
       Arc::default(),";
      Setup "let cells = vec![mutable, cell(\"static tail\")]";
      Act "render(&mut view, &cells, /*width*/ 24, /*height*/ 16)";
      Check "assert!(!view.can_scroll_without_refresh(&cells, \
       /*live_key*/ None))";
      Setup "let cells = vec![cell(\"static tail\")]";
      Act "render(&mut view, &cells, /*width*/ 24, /*height*/ 16)";
      Check "assert!(view.can_scroll_without_refresh(&cells, \
       /*live_key*/ None))" ]

(* src/transcript_view_tests.rs:1239 *)
let mutable_history_formats_once_per_frame_and_refreshes_the_next_frame () =
  scenario
    [ Setup "let version = Arc::new(AtomicUsize::new(/*v*/ 1))";
      Setup "let renders = Arc::new(AtomicUsize::new(/*v*/ 0))";
      Check "assert_eq!(renders.load(Ordering::Relaxed), 1)";
      Check "assert_eq!(renders.load(Ordering::Relaxed), 2)";
      Check "assert!(text(&first).contains(\"version 1 row 3\"))";
      Snapshot "insta::assert_snapshot!(text(&second), @\"";
      Check "assert!(!view.advance_search(&cells))";
      Check "assert_eq!( text(&render( &mut view, &cells, /*width*/ 24, \
       /*height*/ 5 )), matched )" ]

(* src/transcript_view_tests.rs:1289 *)
let selected_latest_content_keeps_new_activity_visible () =
  scenario
    [ Setup "let mut cells = vec![cell(\"selected\")]";
      Act "render(&mut view, &cells, /*width*/ 24, /*height*/ 3)";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 0, \
       /*clicks*/ 3)";
      Act "view.scroll(&cells, /*rows*/ 10)";
      Act "cells.push(cell(\"new output\"))";
      Act "render(&mut view, &cells, /*width*/ 24, /*height*/ 3)";
      Check "assert!(!view.is_following())";
      Snapshot "insta::assert_snapshot!(view.status_line_with_navigation(\"Enter/Ctrl+ \
       C copy · Esc clear selection\", \
       crate::motion::MotionMode::Reduced).to_string(), @\"New \
       activity · ..." ]

(* src/transcript_view_tests.rs:1302 *)
let live_reader_survives_commit_new_tail_resize_and_selection_then_rejoins_latest () =
  scenario
    [ Setup "let mut cells = vec![cell(\"before\")]";
      Setup "let original = cell(\"live zero\\nlive one\\nlive \
       two\\nlive three\\nlive four\\nlive five\")";
      Check "assert_eq!( text(&render( &mut view, &cells, /*width*/ 20, \
       /*height*/ 2 )), before )";
      Check "assert_eq!( text(&render( &mut view, &cells, /*width*/ 20, \
       /*height*/ 2 )), before )";
      Check "assert_eq!(view.position, reading)";
      Check "assert!( view.status_line_with_navigation(\"\", \
       crate::motion::MotionMode::Reduced) .to_string() \
       .contains(\"New activity\") )";
      Check "assert_eq!(view.selected_text(&cells), Some(\"live \
       two\\n\".to_string()))";
      Check "assert!(!view.advance_search(&cells))" ]

(* src/transcript_view_tests.rs:1361 *)
let scrolling_out_of_held_live_content_releases_its_revision () =
  scenario
    [ Setup "let mut cells = vec![cell(\"before\")]";
      Setup "let original = \
       cell(\"zero\\none\\ntwo\\nthree\\nfour\\nfive\")";
      Act "render(&mut view, &cells, /*width*/ 20, /*height*/ 2)";
      Act "view.scroll(&cells, /*rows*/ -2)";
      Check "assert!(view.held_reading.is_some())";
      Check "assert!(view.held_reading.is_none())";
      Check "assert!(view.is_following())";
      Check "assert!( text(&render( &mut view, &cells, /*width*/ 20, \
       /*height*/ 2 )) .contains(\"five\") )" ]

(* src/transcript_view_tests.rs:1386 *)
let repeated_resize_preserves_plain_and_markdown_passages_before_the_next_draw () =
  scenario
    [ Setup "let passage = (0..40) .map(|index| \
       format!(\"café{index:02}\")) .collect::<Vec<_>>() .join(\" \
       \")";
      Setup "let entries = [ cell(passage.clone()), \
       Arc::new(crate::history_cell::AgentMarkdownCell::new( \
       passage, std::path::Path::new(\"/workspace\"), )) as \
       Arc<dyn HistoryCell>,";
      Act "render(&mut view, &cells, /*width*/ 18, /*height*/ 3)";
      Check "assert_eq!(view.position, before_resize)";
      Check "assert!(wide.contains(first_word))";
      Check "assert!(text(&narrow).contains(first_word))";
      Check "assert_eq!( render(&mut view, &cells, /*width*/ 18, \
       /*height*/ 3), original )";
      Check "assert!(!view.is_following())" ]

(* src/transcript_view_tests.rs:1427 *)
let resizing_repeated_lines_keeps_the_same_occurrence () =
  scenario
    [ Setup "let duplicate = \"alpha beta gamma delta\"";
      Setup "let mut cells = vec![cell(format!( \
       \"{duplicate}\\n{duplicate}\\nsecond occurrence \
       ends\\ntrailing one\\ntrailing two\\ntrailing three\" ))]";
      Act "render(&mut view, &cells, /*width*/ 12, /*height*/ 2)";
      Act "view.scroll(&cells, /*rows*/ 3)";
      Act "cells.insert(/*index*/ 0, cell(\"older report\"))";
      Act "view.replace_group(&cells, 0..2, &replacement)";
      Snapshot "insta::assert_snapshot!(text(&wide), @\"";
      Snapshot "insta::assert_snapshot!(text(&narrow), @\"" ]

(* src/transcript_view_tests.rs:1460 *)
let resize_uses_the_passage_from_the_current_live_or_replaced_entry () =
  scenario
    [ Setup "for entry_kind in [\"live\", \"replaced\"] {";
      Setup "let initial = (0..40) .map(|index| \
       format!(\"old{index:02}\")) .collect::<Vec<_>>() .join(\" \
       \")";
      Act "cells.push(cell(initial))";
      Act "render(&mut view, &cells, /*width*/ 18, /*height*/ 3)";
      Act "view.scroll(&cells, /*rows*/ -5)";
      Setup "let current = render(&mut view, &cells, /*width*/ 18, \
       /*height*/ 3)";
      Check "assert!(text(&wide).contains(first_word), \
       \"{entry_kind}\")";
      Check "assert_eq!( render(&mut view, &cells, /*width*/ 18, \
       /*height*/ 3), current, \"{entry_kind}\" )" ]

(* src/transcript_view_tests.rs:1520 *)
let history_prefetch_counts_rows_in_preceding_entries () =
  scenario
    [ Setup "for preceding_rows in [1, 100] {";
      Setup "let cells = vec![ cell( (0..preceding_rows) .map(|row| \
       format!(\"older {row}\\n\")) .collect::<String>(), \
       cell(\"current first\\ncurrent last\"),";
      Act "render(&mut view, &cells, /*width*/ 24, /*height*/ 4)";
      Check "assert_eq!(view.near_start(&cells), preceding_rows == 1)";
      Check "assert_eq!(view.near_start(&cells), preceding_rows == 1)";
      Check "assert!(view.near_start(&cells))" ]

(* src/transcript_view_tests.rs:1541 *)
let user_prompt_has_a_background_without_a_terminal_palette () =
  scenario
    [ Setup "let message = \"First steering message\"";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
       vec![Arc::new(new_user_prompt( message.into(), \
       vec![TextElement::new((0..5).into(), \
       Some(\"First\".into()))], ...";
      Setup "let buffer = render(&mut view, &cells, /*width*/ 32, \
       /*height*/ 8)";
      Snapshot "insta::assert_snapshot!( \
       \"user_prompt_has_a_background_without_a_terminal_palette\", \
       format!(\"{buffer:?}\") )" ]

(* src/transcript_view_tests.rs:1567 *)
let spoken_prompt_selection_keeps_its_surface_contrast () =
  scenario
    [ Setup "for (colors, foreground, background) in [ (None, (238, \
       238, 238), (68, 68, 68)), ( \
       Some(crate::terminal_probe::DefaultColors {";
      Act "fg: (30, 30, 30), bg: (255, 255, 255), }), (30, 30, 30), \
       (249, 249, 249), ( \
       Some(crate::terminal_probe::DefaultColors {";
      Setup "let before = render(&mut view, &cells, /*width*/ 20, \
       /*height*/ 5)";
      Act "view.begin_selection(&cells, /*column*/ 2, first, \
       /*clicks*/ 1)";
      Act "view.extend_selection(/*column*/ 2, second)";
      Setup "let selected = render(&mut view, &cells, /*width*/ 20, \
       /*height*/ 5)";
      Setup "let newline = &selected[(5, first)]";
      Check "assert_eq!( ( view.selected_text(&cells).as_deref(), \
       selected[(0, first)].fg, newline.fg, newline.bg, \
       newline.modifier.contains(Modifier::REVERSED), (" ]

(* src/transcript_view_tests.rs:1635 *)
let parked_screen () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, \
       /*height*/ 8, )";
      Setup "let mut buf = Buffer::empty(area)";
      Act "view.render_passive(area, &mut buf, cells, /*inset*/ 0)" ]

(* src/transcript_view_tests.rs:1656 *)
let turn_screen () =
  scenario
    [ Act "text(&render(view, cells, /*width*/ 52, /*height*/ 22))" ]

(* src/transcript_view_tests.rs:1661 *)
let tool_disclosure_hides_output () =
  scenario
    [ Setup "let image = crate::test_support::image_generation_cell( \
       \"image\".into(), \"failed\", Some(\"private \
       prompt\".into()), /*saved_path*/ None, )";
      Act "view.handle_key(KeyCode::F(4).into(), cells)";
      Act "view.handle_key(KeyCode::Enter.into(), cells)";
      Snapshot "insta::assert_snapshot!(format!(\"{collapsed}\\n{expanded}\"), \
       @r\"" ]

(* src/transcript_view_tests.rs:1681 *)
let assistant_message () =
  scenario
    [ Act "Arc::new( crate::history_cell::AgentMarkdownCell::new( \
       text.into(), \
       &crate::test_support::test_path_buf(\"/repo\"), ) \
       .with_phase(phase), )" ]

(* src/transcript_view_tests.rs:1695 *)
let collapsing_tool_group_refills_viewport () =
  scenario
    [ Setup "let mut cells = vec![ prompt(\"Check the field notes\"), \
       cell(\"Opened the field notes\\nChecking dates and \
       locations\\nChecking names and totals\"),";
      Setup "for id in 1..=6 {";
      Check "assert!(expanded.contains(\"▾ 6 tool calls\"), \
       \"{expanded}\")";
      Check "assert_eq!(collapsed, initial)";
      Check "assert!(view.is_activity_focused())";
      Check "assert!(!view.is_following())";
      Check "assert_eq!(screen(&mut view), collapsed)";
      Snapshot "insta::assert_snapshot!(collapsed)" ]

(* src/transcript_view_tests.rs:1731 *)
let hidden_reasoning_keeps_the_next_command_in_the_same_tool_group () =
  scenario
    [ Setup "let [mut first, mut next] = [\"lint\", \"test\"].map(|id| \
       {";
      Act "crate::exec_cell::new_active_exec_command( id.into(), \
       vec![\"just\".into(), id.into()], Vec::new(), \
       codex_app_server_protocol::CommandExecutionSource::Agent,";
      Snapshot "insta::assert_snapshot!(screen, @\" ▸ 2 tool calls · \
       Running just test\")";
      Check "assert!(view.toggle_disclosure_at(cells, /*column*/ 4, \
       /*row*/ 0))";
      Snapshot "insta::assert_snapshot!(format!(\"{list}\\n{first}\"), \
       @r\"";
      Check "assert!(view.toggle_disclosure_at(cells, /*column*/ 6, \
       /*row*/ 5))";
      Check "assert!( both.contains(\"lint passed\") && \
       both.contains(\"running tests\"), \"{both}\" )";
      Check "assert!(view.unseen_activity)" ]

(* src/transcript_view_tests.rs:1887 *)
let hiding_a_read_match_preserves_an_open_command () =
  scenario
    [ Setup "let cells = [(\"cat notes\", \"needle\"), (\"just test\", \
       \"tests passed\")].map(|(id, output)| {";
      Act "command.complete_call( id, \
       crate::exec_cell::CommandOutput::new(/*exit_code*/ 0, \
       output.into()), std::time::Duration::ZERO, )";
      Act "view.handle_key(key.into(), &cells)";
      Setup "let opened = turn_screen(&mut view, &cells)";
      Check "assert!(opened.contains(\"tests passed\"), \"{opened}\")";
      Act "view.begin_search()";
      Check "assert!(view.toggle_disclosure_at(&cells, /*column*/ 4, \
       row))";
      Check "assert_eq!(turn_screen(&mut view, &cells), opened)" ]

(* src/transcript_view_tests.rs:1927 *)
let late_command_completion_keeps_tool_groups_independent () =
  scenario
    [ Act "crate::exec_cell::new_active_exec_command( \
       \"background\".into(), vec![\"check\".into()], Vec::new(), \
       CommandExecutionSource::Agent, /*interaction_input*/ None,";
      Check "assert!(view.toggle_disclosure_at(&cells, /*column*/ 4, \
       /*row*/ 0))";
      Check "assert!( live_result.contains(\"▾ Running check\") && \
       live_result.contains(\"▸ Ran check\"), \"{live_result}\" )";
      Snapshot "insta::assert_snapshot!(independent, @r\"";
      Check "assert!(view.toggle_disclosure_at(&cells, /*column*/ 4, \
       row))";
      Check "assert!( both.contains(\"▾ Running check\") && \
       both.contains(\"▾ Ran check\\n$ check\\nall checks \
       passed\"), \"{both}\" )";
      Check "assert_eq!( parked_screen(&mut view, &cells, /*active*/ \
       None), independent )";
      Check "assert!(view.toggle_disclosure_at(&cells, /*column*/ 4, \
       /*row*/ 0))" ]

(* src/transcript_view_tests.rs:1997 *)
let late_tool_result_stays_independent_across_turns () =
  scenario
    [ Act "crate::history_cell::new_active_mcp_tool_call( \
       \"lookup\".into(), crate::history_cell::McpInvocation {";
      Act "environment_id: None, server: \"docs\".into(), tool: \
       \"search\".into(), arguments: None, }, \
       /*animations_enabled*/ false, )";
      Setup "let mut cells = vec![prompt(\"Start a lookup\"), \
       Arc::new(tool())]";
      Act "view.handle_key(KeyCode::F(4).into(), &cells)";
      Act "view.handle_key(KeyCode::Enter.into(), &cells)";
      Act "cells.push(prompt(\"Continue\"))";
      Act "cells.push(Arc::new(result))";
      Check "assert!( screen.contains(\"▾ Calling\") && \
       screen.contains(\"▸ Failed\"), \"{screen}\" )" ]

(* src/transcript_view_tests.rs:2032 *)
let tool_groups_expand_independently_inside_a_completed_turn () =
  scenario
    [ Setup "let mut cells = vec![ prompt(\"Check why the service \
       writes a diagnostic to stderr each time it starts.\"), \
       assistant_message(\"Checking stderr.\", Some(Commentary)),";
      Check "assert!(turn_screen(&mut view, &cells).contains(\"Checking \
       stderr.\"))";
      Snapshot "insta::assert_snapshot!(turn_screen(&mut view, \
       &cells).trim(), @r\"";
      Check "assert!(turn_screen(&mut paged, split).contains(\"Checking \
       stderr.\"))";
      Snapshot "insta::assert_snapshot!(turn_screen(&mut paged, \
       split).trim(), @r\"";
      Check "assert!(paged.begin_select_mode(split))";
      Check "assert!(!paged.needs_history(split))";
      Check "assert!(paged.needs_history(split))" ]

(* src/transcript_view_tests.rs:2173 *)
let legacy_progress_stays_visible_until_a_final_answer () =
  scenario
    [ Act "Arc::new(crate::history_cell::new_web_search_call( \
       id.into(), query.into(), \
       codex_app_server_protocol::WebSearchAction::Other, ))";
      Setup "let mut cells = vec![ prompt(\"Check the fixture\"), \
       assistant_message(\"Intermediate progress\", /*phase*/ \
       None),";
      Check "assert!(view.is_activity_focused())";
      Check "assert!(!view.is_activity_focused())";
      Check "assert!( matches!(view.position, Position::Reading(anchor) \
       if anchor.key == EntryKey::cell(cells.last().unwrap())) )";
      Snapshot "insta::assert_snapshot!(active.trim(), @r\"";
      Check "assert!(turn_screen(&mut view, &cells).contains(\"⌕ 2 tool \
       calls · Searched the web for docs\"))";
      Check "assert!( turn_screen(&mut view, &cells) .contains(\" \
       Searched the web for fixture\\n Searched the web for \
       docs\") )" ]

(* src/transcript_view_tests.rs:2266 *)
let live_search_group_keeps_its_summary_in_the_parked_pane () =
  scenario
    [ Setup "let search = |query: &str| [\"rg\", \"-l\", query, \
       \"src\"].map(str::to_owned).to_vec()";
      Setup "let first_call = search(\"TODO\")";
      Check "assert!(command.add_call( \"second\".into(), \
       second_call.clone(), parse_command(&second_call), \
       CommandExecutionSource::Agent, /*interaction_input*/ None";
      Check "assert!(view.unseen_activity)";
      Check "assert!(!view.current_tail_is_visible(&[]))";
      Check "assert!( parked_screen(&mut focused, &[], \
       Some(&command)).contains(\"Searching for FIXME in src\") )";
      Check "assert_eq!(parked_screen(&mut focused, &[], \
       Some(&command)), grouped)";
      Check "assert!(view.toggle_disclosure_at(&[], /*column*/ 4, \
       /*row*/ 0))" ]

(* ---- src/transcript_view/select_mode_tests.rs ---- *)


(* src/transcript_view/select_mode_tests.rs:38 *)
let select_enter_opens_an_offscreen_link_before_redraw () =
  scenario
    [ Setup "let cells: [Arc<dyn HistoryCell>; 2] = [ \
       Arc::new(AgentMarkdownCell::new( \
       \"[guide](https://example.org)\".into(), \
       std::path::Path::new(\"/\"), )), cell(&[\"more text\"; \
       8]),";
      Act "render(&mut view, &cells)";
      Check "assert!(view.visible.iter().all(|row| row.index == 1))";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert!(matches!( view.handle_key(KeyCode::Enter.into(), \
       &cells), Some(ViewAction::OpenLink(url)) if url == \
       \"https://example.org\" ))";
      Check "assert!(view.is_select_mode())" ]

(* src/transcript_view/select_mode_tests.rs:59 *)
let entry_starts_on_the_last_selectable_visible_line () =
  scenario
    [ Setup "for (cells, expected) in [ (vec![cell(&[\"top\"]), \
       cell(&[\"bottom\"])], \"b\"), (vec![cell(&[\"text\"]), \
       cell(&[\"\"])], \"t\"), (vec![cell(&[\"abc\", \"\", \"\", \
       \"\", \"\", \"\", \"\"])], \"c\"),";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(expected))";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"h\"))";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert!(matches!(view.position, Position::Reading(_)))" ]

(* src/transcript_view/select_mode_tests.rs:94 *)
let character_motion_crosses_line_and_entry_boundaries_without_invisible_stops () =
  scenario
    [ Setup "let cells = vec![cell(&[\"a\", \"\"]), cell(&[\"\"]), \
       cell(&[\"\", \"b\"])]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"a\"))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"b\"))";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"a\"))";
      Check "assert!(view.begin_select_mode(&cells))" ]

(* src/transcript_view/select_mode_tests.rs:194 *)
let count_applies_to_one_select_motion_with_or_without_a_mark () =
  scenario
    [ Setup "let cells = vec![ cell(&[\"a\"]), \
       Arc::new(crate::history_cell::new_patch_apply_failure(\"error\".into() \
       )), cell(&[\"b\", \"c\", \"d\", \"e\", \"f\"]), \
       cell(&[\"g\", \"h\", \"i\", \"j\", ...";
      Setup "for (keys, expected) in [ (\"4kv\", \"h\"), (\"4kkV3j\", \
       \"g\\nh\\ni\\nj\\n\"), (\"10kv\", \"c\"), (\"2kv3$\", \
       \"j\\nk\\nlast two phrases\"), (\"g4$v\", \"b\"), // Skip \
       the disclosure control ...";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Setup "let selected = view.selected_text(&cells)";
      Check "assert_eq!(selected.as_deref(), Some(expected), \
       \"{keys}\")" ]

(* src/transcript_view/select_mode_tests.rs:230 *)
let vertical_motion_keeps_the_preferred_display_column () =
  scenario
    [ Setup "let cells = vec![cell(&[\"abcdef\", \"x\", \"abcdef\"])]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Setup "for _ in 0..3 {";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"d\"))" ]

(* src/transcript_view/select_mode_tests.rs:245 *)
let enter_without_a_mark_exits_but_enter_with_a_mark_copies_and_follows () =
  scenario
    [ Setup "let cells = vec![cell(&[\"copy me\"])]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert!(matches!( view.handle_key(KeyCode::Enter.into(), \
       &cells), Some(ViewAction::ExitSelectMode) ))";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert!(matches!( view.handle_key( \
       KeyEvent::new_with_kind(KeyCode::Char('v'), \
       KeyModifiers::NONE, KeyEventKind::Repeat,), &cells, \
       Some(ViewAction::Changed)";
      Check "assert!(matches!( view.handle_key(KeyCode::Enter.into(), \
       &cells), Some(ViewAction::CopyAndFollow(text)) if text == \
       \"c\" ))" ]

(* src/transcript_view/select_mode_tests.rs:271 *)
let word_motion_crosses_entries_and_word_end_selects_the_destination_word () =
  scenario
    [ Setup "let cells = vec![cell(&[\"alpha\"]), cell(&[\"beta \
       gamma\"])]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"beta\"))" ]

(* src/transcript_view/select_mode_tests.rs:287 *)
let reverse_line_selection_copies_complete_lines_in_document_order () =
  scenario
    [ Setup "let cells = vec![cell(&[\"first\", \"second\", \
       \"third\"])]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"second\\nthird\"))";
      Check "assert!(matches!( \
       view.handle_key(KeyCode::Char('Y').into(), &cells), \
       Some(ViewAction::Copy(text)) if text == \"second\\nthird\" \
       ))" ]

(* src/transcript_view/select_mode_tests.rs:306 *)
let visual_yank_lines_expands_both_ends_of_the_displayed_revision () =
  scenario
    [ Setup "let cells = vec![ cell(&[\"skip\", \"first line\"]), \
       cell(&[\"second line\", \"skip\"]),";
      Setup "let updated = vec![cell(&[\"replaced\"])]";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(\"line\\nsecond l\") )";
      Check "panic!(\"Y should copy the lines touched by the mark\")";
      Check "assert_eq!(text, \"first line\\nsecond line\\n\")";
      Check "assert_eq!(payload, text)";
      Check "assert_eq!(view.selected_text(&updated), Some(text))" ]

(* src/transcript_view/select_mode_tests.rs:363 *)
let yank_at_a_caret_uses_logical_lines_and_leaves_the_caret_in_place () =
  scenario
    [ Setup "let line = \"alpha beta gamma delta epsilon zeta eta \
       theta\"";
      Setup "let cells = vec![ cell(&[\"first\"]), cell(&[]), \
       cell(&[\"before\", line, \"after\"]), cell(&[]), \
       cell(&[\"last\"]),";
      Setup "let mut view = select_at_match(&cells, /*width*/ 16, \
       \"zeta\")";
      Setup "let cursor = view.selection.as_ref().unwrap().end";
      Setup "let Some(ViewAction::Copy(text)) = \
       view.handle_key(KeyCode::Char(last).into(), &cells)";
      Check "panic!(\"{keys} should copy\")";
      Check "assert_eq!(text, expected, \"{keys}\")";
      Check "assert_eq!( (view.selection.as_ref().unwrap().end, \
       view.position), (cursor, position), \"{keys}\" )" ]

(* src/transcript_view/select_mode_tests.rs:427 *)
let yank_rows_count_adjacent_blank_lines_within_and_between_entries () =
  scenario
    [ Setup "for (left, right, start, motion, expected) in [ \
       (vec![\"alpha\", \"\"], vec![\"beta\"], \"alpha\", 'j', \
       \"alpha\\n\"), (vec![\"alpha\"], vec![\"\", \"beta\"], \
       \"alpha\", 'j', \"alpha\\n\\n\"),";
      Act "(vec![\"alpha\", \"\"], vec![\"beta\"], \"beta\", 'k', \
       \"\\nbeta\"), ] {";
      Setup "let mut view = select_at_match(&cells, /*width*/ 32, \
       start)";
      Setup "let Some(ViewAction::Copy(text)) = \
       view.handle_key(KeyCode::Char(motion).into(), &cells)";
      Check "panic!(\"y{motion} should copy the adjacent logical \
       line\")";
      Check "assert_eq!(text, expected, \"{left:?} {right:?} \
       y{motion}\")" ]

(* src/transcript_view/select_mode_tests.rs:445 *)
let empty_yank_preserves_an_unmarked_caret_for_yy () =
  scenario
    [ Setup "let cells = [cell(&[\"abc\", \"\", \"z\"])]";
      Setup "let mut view = select_at_match(&cells, /*width*/ 32, \
       \"abc\")";
      Check "assert!(matches!( \
       view.handle_key(KeyCode::Char('y').into(), &cells), \
       Some(ViewAction::Copy(text)) if text == \"\\n\" ))" ]

(* src/transcript_view/select_mode_tests.rs:459 *)
let yank_respects_a_configured_mark_markdown_binding () =
  scenario
    [ Setup "let cells: [Arc<dyn HistoryCell>; 1] = \
       [Arc::new(AgentMarkdownCell::new( \"- copy me\".into(), \
       std::path::Path::new(\"/\"), ))]";
      Setup "let mut view = select_at_match(&cells, /*width*/ 32, \
       \"copy\")";
      Setup "let config = \
       serde_json::from_value(serde_json::json!({\"pager\": \
       {\"mark_markdown\": \"shift-y\"}})).unwrap()";
      Act "view.set_keymap_bindings(&crate::keymap::RuntimeKeymap::from_config(&c \
       onfig).unwrap())";
      Check "assert!(view.marked_block().is_some())" ]

(* src/transcript_view/select_mode_tests.rs:473 *)
let pending_yank_waits_for_a_press_and_escape_only_cancels_the_operator () =
  scenario
    [ Setup "let cells = vec![cell(&[\"hello\"])]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Setup "for key in \"2y3\".chars() {";
      Check "assert!(matches!( view.handle_key(key, &cells), None | \
       Some(ViewAction::Changed) ))";
      Setup "let footer = view .footer_with_navigation(/*width*/ 80, \
       crate::motion::MotionMode::Reduced, \"\") .unwrap()";
      Snapshot "insta::assert_snapshot!(footer.text.to_string(), @\"y copy \
       line · h/l/w/b/e/0/$ copy text · j/k/g/G copy lines · esc \
       cancel\")";
      Check "assert!(matches!( \
       view.handle_key(KeyCode::Char('y').into(), &cells), \
       Some(ViewAction::Copy(text)) if text == \"e\" ))" ]

(* src/transcript_view/select_mode_tests.rs:502 *)
let logical_line_end_handles_empty_lines_and_shifted_dollar () =
  scenario
    [ Setup "let cells = vec![cell(&[\"abc\", \"\", \"z\"])]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert!(matches!( view.handle_key( \
       KeyEvent::new(KeyCode::Char('$'), KeyModifiers::SHIFT), \
       &cells, Some(ViewAction::Changed) ))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"c\"))";
      Check "assert_eq!(view.selected_text(&cells), None)";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))" ]

(* src/transcript_view/select_mode_tests.rs:534 *)
let configured_pager_page_motion_moves_the_select_cursor () =
  scenario
    [ Setup "let cells = vec![Arc::new(PlainHistoryCell::new( \
       (0..12).map(|row| format!(\"line \
       {row}\").into()).collect(), )) as Arc<dyn HistoryCell>]";
      Act "\"global\": {\"select_transcript\": \"5\"}, \"pager\": \
       {\"page_down\": \"4\", \"page_up\": \"0\", \"close\": \
       \"2\", \"close_transcript\": \"3\"}";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert!(view.select_mode.is_some_and(|mode| \
       mode.mark.is_some()))";
      Check "assert_eq!( layout .row_for_offset(cursor.offset) \
       .saturating_add_signed(cursor.row_bias.saturating_neg()), \
       5 )";
      Snapshot "insta::assert_snapshot!(super::super::tests::text(&buffer), \
       @\"";
      Check "assert_eq!( super::super::tests::text(&shrunk), \"line \
       2\\nline 3\\nline 4\\nline 5\\nline 6\" )";
      Check "assert_eq!(view.position, saved_position)" ]

(* src/transcript_view/select_mode_tests.rs:654 *)
let transcript_end_character_selection_includes_the_last_grapheme () =
  scenario
    [ Setup "let cells = vec![cell(&[\"start\"]), cell(&[\"tail🙂\"])]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"🙂\"))" ]

(* src/transcript_view/select_mode_tests.rs:666 *)
let swapping_the_active_end_preserves_text_and_moves_the_shrinking_endpoint () =
  scenario
    [ Setup "let cells = vec![cell(&[\"abcdef\"])]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"a\"))";
      Setup "for _ in 0..3 {";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"abcd\"))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"bcd\"))" ]

(* src/transcript_view/select_mode_tests.rs:685 *)
let confirmed_copy_keeps_the_select_mode_caret_on_the_active_grapheme () =
  scenario
    [ Setup "let cells = vec![cell(&[\"abc\"])]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "panic!(\"copy key should copy the marked range\")";
      Check "assert_eq!(text, \"ab\")";
      Check "assert_eq!( view.copy_selected_text_with( &cells, &text, \
       /*clear_selection*/ true, |_, _| { \
       Ok(CopyStatus::Confirmed) }";
      Check "assert!(view.select_mode.is_some())";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"b\"))" ]

(* src/transcript_view/select_mode_tests.rs:711 *)
let find_accepts_at_the_match_and_cancel_restores_the_saved_selection () =
  scenario
    [ Setup "let mut cells = vec![cell(&[\"alpha beta gamma\"])]";
      Setup "for _ in 0..6 {";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert!(view.paste_search(\"gamma\"))";
      Check "assert!(view.paste_search(\"distant\"))";
      Check "assert_eq!(view.position, accepted_position)";
      Check "assert_eq!( view.select_mode .expect(\"select mode\") \
       .cursor(view.selection.as_ref().expect(\"selection\")), \
       accepted_cursor )";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"ga\"))" ]

(* src/transcript_view/select_mode_tests.rs:822 *)
let accepted_find_repeats_into_the_select_cursor () =
  scenario
    [ Setup "let cells = vec![cell(&[\"needle first needle second\"])]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert!(view.paste_search(\"needle\"))";
      Check "assert_eq!( view.select_mode .expect(\"select mode\") \
       .cursor(view.selection.as_ref().expect(\"selection\")) \
       .offset, 13 )";
      Check "assert_eq!( view.select_mode .expect(\"select mode\") \
       .cursor(view.selection.as_ref().expect(\"selection\")) \
       .offset, 13 )";
      Check "assert_eq!( view.select_mode .expect(\"select mode\") \
       .cursor(view.selection.as_ref().expect(\"selection\")) \
       .offset, 14 )";
      Check "assert_eq!( view.select_mode .expect(\"select mode\") \
       .cursor(view.selection.as_ref().expect(\"selection\")) \
       .offset, 0 )" ]

(* src/transcript_view/select_mode_tests.rs:889 *)
let accepted_find_pins_an_expanded_match_before_select_mode_exits () =
  scenario
    [ Setup "let output = format!( \"{}hidden needle\\n{}\", \
       \"head\\n\".repeat(/*n*/ 20), \"tail\\n\".repeat(/*n*/ 20) \
       )";
      Act "call_id: \"command\".to_string(), command: \
       vec![\"echo\".to_string()], parsed: Vec::new(), output: \
       Some(crate::exec_cell::CommandOutput::new( /*exit_code*/ \
       0, output,";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert!(view.paste_search(\"needle\"))";
      Check "assert!( view.visible .iter() .any(|visible| visible.index \
       == index && visible.row == row) )";
      Check "assert_eq!( view.selection .as_ref() \
       .expect(\"selection\") .snapshot .pinned .get(&anchor.key) \
       .expect(\"expanded origin pinned\") .text(), expanded )";
      Check "assert!(matches!( \
       view.handle_key(KeyCode::Char('q').into(), &cells), \
       Some(ViewAction::ExitSelectMode) ))";
      Check "assert_eq!( view.held_reading .as_ref() .expect(\"paused \
       snapshot\") .pinned .get(&anchor.key) .expect(\"expanded \
       match pinned\") .text(), expanded )" ]

(* src/transcript_view/select_mode_tests.rs:970 *)
let yank_to_beginning_loads_history_without_moving_the_caret () =
  scenario
    [ Setup "let mut cells = vec![cell(&[\"newer\", \"after\"])]";
      Setup "let mut view = select_at_match(&cells, /*width*/ 32, \
       \"newer\")";
      Check "assert_eq!(view.history, \
       TranscriptHistoryState::LoadingBeginning)";
      Snapshot "insta::assert_snapshot!(footer.text.to_string(), \
       @\"Loading older lines to copy · esc cancel\")";
      Check "assert_eq!(view.selected_text(&cells), None)";
      Check "panic!(\"yg should copy once after paging\")";
      Check "assert_eq!(text, \"oldest\\nolder\\nnewer\\n\")";
      Check "assert_eq!((end.key, end.offset), (start.key, \
       start.offset))" ]

(* src/transcript_view/select_mode_tests.rs:998 *)
let beginning_motion_finishes_at_the_first_grapheme_after_paging () =
  scenario
    [ Setup "let mut cells = vec![cell(&[\"newer\"])]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert_eq!(view.history, \
       TranscriptHistoryState::LoadingBeginning)";
      Act "cells.insert(/*index*/ 0, cell(&[\"older\"]))";
      Act "view.finish_jump_to_beginning(&cells)";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"o\"))" ]

(* src/transcript_view/select_mode_tests.rs:1018 *)
let shift_click_extends_from_the_keyboard_marks_fixed_anchor () =
  scenario
    [ Setup "let cells = vec![cell(&[\"abcdef\"])]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"cde\"))";
      Act "view.handle_mouse( MouseEvent {";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"abc\"))" ]

(* src/transcript_view/select_mode_tests.rs:1045 *)
let existing_mouse_selection_keeps_its_word_or_line_unit () =
  scenario
    [ Setup "let word_cells = vec![cell(&[\"alpha beta\"])]";
      Act "render(&mut word_view, &word_cells)";
      Act "word_view.begin_selection( &word_cells, /*column*/ 1, \
       /*row*/ 0, /*clicks*/ 2, )";
      Check "assert!(word_view.begin_select_mode(&word_cells))";
      Check "assert_eq!( \
       word_view.selected_text(&word_cells).as_deref(), \
       Some(&\"alpha\"[..4]) )";
      Act "render(&mut line_view, &line_cells)";
      Check "assert!(line_view.begin_select_mode(&line_cells))";
      Check "assert_eq!( \
       line_view.selected_text(&line_cells).as_deref(), \
       Some(\"first\\nsecond\") )" ]

(* src/transcript_view/select_mode_tests.rs:1080 *)
let passive_mouse_events_do_not_reanchor_a_reverse_line_mark () =
  scenario
    [ Setup "let cells = vec![cell(&[\"first\", \"second\", \
       \"third\"])]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Act "view.handle_mouse( MouseEvent {";
      Act "view.handle_mouse( MouseEvent {";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"second\\n\"))" ]

(* src/transcript_view/select_mode_tests.rs:1116 *)
let select_mode_renders_cursor_and_scannable_footer_hints () =
  scenario
    [ Setup "let cells = vec![cell(&[\"alpha beta\", \"gamma\"])]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Setup "let buffer = render(&mut view, &cells)";
      Act "view.footer_with_navigation( width, \
       crate::motion::MotionMode::Reduced, /*latest_navigation*/ \
       \"\", ) .expect(\"select footer\")";
      Act "Paragraph::new(footer.text).render(area, &mut \
       footer_buffer)";
      Check "assert!(view.paste_search(\"beta\"))";
      Snapshot "insta::assert_snapshot!(format!( \"{buffer:?}\\nunmarked \
       wide: {}\\nunmarked:\\n{footer_buffer:?}\\nunmarked \
       narrow: {}\\nmarked:\\n{marked_buffer:?}\\nmarked wide: \
       ..." ]

(* src/transcript_view/select_mode_tests.rs:1189 *)
let select_at_match () =
  scenario
    [ Act "crate::transcript_view::tests::render(&mut view, cells, \
       width, /*height*/ 32)";
      Check "assert!(view.begin_select_mode(cells))";
      Check "assert!(view.paste_search(query))";
      Act "while view.advance_search(cells) {}" ]

(* src/transcript_view/select_mode_tests.rs:1205 *)
let linked_table_cell_shows_both_shortcuts_when_they_fit () =
  scenario
    [ Setup "let cells: [Arc<dyn HistoryCell>; 1] = \
       [Arc::new(AgentMarkdownCell::new( \"| Name | Link \
       |\\n|---|---|\\n| Manual | [guide](https://example.org) \
       |\".into(),";
      Act "std::path::Path::new(\"/\"), ))]";
      Setup "let mut view = select_at_match(&cells, /*width*/ 40, \
       \"guide\")";
      Act "view.set_keymap_bindings(&crate::keymap::RuntimeKeymap::from_config(&c \
       onfig).unwrap())";
      Snapshot "insta::assert_snapshot!(hints.join(\"\\n\"), @r\"";
      Act "arrows/hjkl move · v mark text · V mark lines · z mark \
       cell · / find · enter open link · q close";
      Act "z mark cell · enter open link";
      Act "enter open link" ]

(* src/transcript_view/select_mode_tests.rs:1228 *)
let keyboard_table_mark_selects_cells_and_swaps_rectangle_corners () =
  scenario
    [ Setup "let cells: [Arc<dyn HistoryCell>; 1] = \
       [Arc::new(AgentMarkdownCell::new( \"| Left | Right \
       |\\n|---|---|\\n| alpha | Beta |\\n| Gamma | delta \
       |\".into(), ...";
      Setup "let mut view = select_at_match(&cells, /*width*/ 32, \
       \"Beta\")";
      Check "assert_eq!(view.selected_text(&cells), marked_cell)";
      Check "assert!(matches!( \
       view.handle_key(KeyCode::Char('y').into(), &cells), \
       Some(ViewAction::Copy(text)) if text == rectangle ))";
      Snapshot "insta::assert_snapshot!(format!(\"{before}\\n{highlight}\\n{}\", \
       footer(&view)))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(rectangle))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"Gamma\"))";
      Check "assert_eq!(view.selected_text(&cells), None)" ]

(* src/transcript_view/select_mode_tests.rs:1292 *)
let keyboard_table_header_rectangle_excludes_record_values () =
  scenario
    [ Setup "let cells = [Arc::new(AgentMarkdownCell::new( \"| Left | \
       Right |\\n|---|---|\\n| alpha | Beta |\".into(), \
       std::path::Path::new(\"/\"), )) as Arc<dyn HistoryCell>]";
      Setup "for width in [10, 32] {";
      Setup "let mut view = select_at_match(&cells, width, \"Left\")";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(\"| Left | Right |\\n|---|---|\"), \"width {width}\", \
       )" ]

(* src/transcript_view/select_mode_tests.rs:1310 *)
let shift_click_extends_from_the_fixed_in_cell_text_anchor () =
  scenario
    [ Setup "let cells = [Arc::new(AgentMarkdownCell::new( \"| Text | \
       Other |\\n|---|---|\\n| abcde | 1 |\".into(), \
       std::path::Path::new(\"/\"), )) as Arc<dyn HistoryCell>]";
      Setup "for (motion, target, expected) in [(KeyCode::Left, \"e\", \
       \"bcd\"), (KeyCode::Right, \"a\", \"ab\")] {";
      Setup "let mut view = select_at_match(&cells, /*width*/ 32, \
       \"bcd\")";
      Setup "let buffer = crate::transcript_view::tests::render( &mut \
       view, &cells, /*width*/ 32, /*height*/ 12, )";
      Act "view.handle_selection_mouse( MouseEvent {";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(expected))" ]

(* src/transcript_view/select_mode_tests.rs:1344 *)
let in_cell_word_motion_projects_boundaries_past_escaped_pipes () =
  scenario
    [ Setup "for (header, query, motion, expected) in [ (r\"A\\|界語\", \
       \"語\", 'b', \"界語\"), (r\"A\\|alpha\", \"alpha\", 'e', \
       \"alpha\"), ] {";
      Setup "let cells = [Arc::new(AgentMarkdownCell::new( format!(\"| \
       {header} | B |\\n|---|---|\"), \
       std::path::Path::new(\"/\"), )) as Arc<dyn HistoryCell>]";
      Setup "let mut view = select_at_match(&cells, /*width*/ 8, query)";
      Check "assert!(matches!( \
       view.handle_key(KeyCode::Char('y').into(), &cells), \
       Some(ViewAction::Copy(text)) if text == expected ))" ]

(* src/transcript_view/select_mode_tests.rs:1365 *)
let shift_click_replaces_the_cell_mark_at_the_same_endpoint () =
  scenario
    [ Setup "let cells = [Arc::new(AgentMarkdownCell::new( \"| Left | \
       Right |\\n|---|---|\\n| alpha | Beta |\\n| Gamma | delta \
       |\".into(), std::path::Path::new(\"/\"), )) as Arc<dyn ...";
      Setup "let mut view = select_at_match(&cells, /*width*/ 32, \
       \"Beta\")";
      Act "crate::transcript_view::tests::render(&mut view, &cells, \
       /*width*/ 32, /*height*/ 12)";
      Setup "let selection = view.selection.as_ref().unwrap()";
      Setup "let bounds = (selection.start, selection.end)";
      Setup "let column = line .layout \
       .column_for_offset_on_row(line.row, bounds.1.offset)";
      Check "assert_eq!((selection.start, selection.end), bounds)";
      Check "assert!(view.table_mark().is_none())" ]

(* src/transcript_view/select_mode_tests.rs:1404 *)
let keyboard_cell_word_motion_crosses_a_wrapped_identifier () =
  scenario
    [ Setup "let cells = [Arc::new(AgentMarkdownCell::new( \"| Name | \
       Value |\\n|---|---|\\n| abcdefghijklmnop next | 1 \
       |\".into(), std::path::Path::new(\"/\"), )) as Arc<dyn \
       HistoryCell>]";
      Setup "let mut view = select_at_match(&cells, /*width*/ 12, \
       \"abcd\")";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(\"abcdefghijklmnop\") )";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(\"abcdefghijklmnop n\") )" ]

(* src/transcript_view/select_mode_tests.rs:1426 *)
let keyboard_table_motion_skips_record_labels_and_reaches_empty_cells () =
  scenario
    [ Setup "let cells: [Arc<dyn HistoryCell>; 1] = \
       [Arc::new(AgentMarkdownCell::new( \"| Left | Right \
       |\\n|---|---|\\n| alpha | Beta |\\n| Gamma | |\\n| omega | \
       delta |\".into(),";
      Act "std::path::Path::new(\"/\"), ))]";
      Setup "for width in [32, 10] {";
      Setup "let mut view = select_at_match(&cells, width, \"Beta\")";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(\"| | |\\n|---|---|\\n| | Beta |\\n| | |\\n| | delta \
       |\"), \"width {width}\" )";
      Check "assert_eq!(view.selected_text(&cells), None)";
      Check "assert!( view.selected_text(&cells) .is_some_and(|text| \
       text.contains(\"Beta\")) )";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"Beta\"))" ]

(* src/transcript_view/select_mode_tests.rs:1462 *)
let keyboard_cell_text_crosses_wraps_without_selecting_neighbors () =
  scenario
    [ Setup "let cells: [Arc<dyn HistoryCell>; 1] = \
       [Arc::new(AgentMarkdownCell::new( \"| Description | Size \
       |\\n|---|---|\\n| alpha **界 beta gamma delta** omega | 123 \
       |\\n| following ...";
      Act "std::path::Path::new(\"/\"), ))]";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"界\"))";
      Check "assert!( \
       view.selected_text(&cells).unwrap().starts_with(\"界 \
       beta\"), \"width {width}\" )";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), Some(\"界 \
       b\"))";
      Check "assert!(matches!( \
       view.handle_key(KeyCode::Char('y').into(), &cells), \
       Some(ViewAction::Copy(copy)) if copy == text ))";
      Check "assert_eq!( (text, format), ( \"界 beta gamma delta \
       omega\", \
       crate::clipboard_copy::CopyFormat::MarkdownSelection( \
       \"**界 beta gamma delta** omega\".into() )";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(\"alpha 界 beta gamma delta omega\"), \"width \
       {width}\" )" ]

(* src/transcript_view/select_mode_tests.rs:1517 *)
let marked_markdown_at () =
  scenario
    [ Check "fn marked_markdown_at( markdown: &str, width: u16, query: \
       &str, ) -> (TranscriptView, [Arc<dyn HistoryCell>" ]

(* src/transcript_view/select_mode_tests.rs:1532 *)
let markdown_mark_copies_wrapped_siblings_from_the_displayed_revision () =
  scenario
    [ Setup "let (mut view, cells) = marked_markdown_at( \"## Release \
       notes\\n\\nRead the **界 changes** before \
       updating.\\n\\nRead the **界 changes** before updating.\", \
       /*width*/ 20,";
      Act "\"Release\", )";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(\"## Release notes\") )";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(pair))";
      Snapshot "insta::assert_snapshot!(format!(\"{}\\n{}\", \
       selected.trim_end(), hints.join(\"\\n\")))";
      Check "panic!(\"expected copy\")";
      Check "assert_eq!( (text, format), ( section.as_str(), \
       crate::clipboard_copy::CopyFormat::Markdown ) )";
      Check "assert_eq!(view.selected_text(&updated).as_deref(), \
       Some(pair))" ]

(* src/transcript_view/select_mode_tests.rs:1603 *)
let markdown_mark_expands_and_moves_between_sections () =
  scenario
    [ Setup "let macos = \"### macOS\\n\\nOpen the **disk \
       image**.\\n\\nDrag the app.\"";
      Setup "let linux = \"### Linux\\n\\nUnpack the \
       archive.\\n\\n***\"";
      Setup "let platforms = format!(\"{macos}\\n\\n{linux}\")";
      Setup "let install = format!(\"## Install\\n\\n{platforms}\")";
      Setup "let (mut view, cells) = marked_markdown_at( \
       &format!(\"{install}\\n\\n## Usage\"), /*width*/ 32, \
       \"macOS\", )";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"### macOS\"))";
      Setup "for (key, expected) in [ (KeyCode::Right, \"Open the \
       **disk image**.\"), (KeyCode::Left, \"### macOS\"), \
       (KeyCode::Tab, macos), (KeyCode::Char('l'), linux),";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(expected), \"{key:?}\" )" ]

(* src/transcript_view/select_mode_tests.rs:1639 *)
let markdown_sections_respect_heading_rank_and_parser_containers () =
  scenario
    [ Setup "let (mut view, cells) = marked_markdown_at( \"# \
       Guide\\n\\n> Intro\\n> -----\\n>\\n> #### Example\\n>\\n> \
       ```sh\\n> # a comment\\n> ```\\n\\nOutside the \
       quote.\\n\\n# Usage\",";
      Act "/*width*/ 40, \"Example\", )";
      Setup "for (key, expected) in [ (KeyCode::Tab, \"#### \
       Example\\n\\n```sh\\n# a comment\\n```\"), ( KeyCode::Tab, \
       \"## Intro\\n\\n#### Example\\n\\n```sh\\n# a \
       comment\\n```\",";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(expected), \"{key:?}\" )" ]

(* src/transcript_view/select_mode_tests.rs:1664 *)
let markdown_mark_expands_nested_items_and_recovers_original_sibling_range () =
  scenario
    [ Setup "let (mut view, cells) = marked_markdown_at( \"- First\\n- \
       Parent\\n - **Nested**\\n - Second\\n - Third\\n- Last\", \
       /*width*/ 32, \"Nested\", )";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), Some(\"- \
       **Nested**\"))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(pair))";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(expected), \"{key:?}\" )";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(\"- **Nested**\\n- Second\\n- Third\") )";
      Snapshot "insta::assert_snapshot!(\"markdown_list_footer\", \
       hints.join(\"\\n\"))";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(\"- Parent\\n - **Nested**\\n - Second\\n - Third\") \
       )";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(pair))" ]

(* src/transcript_view/select_mode_tests.rs:1730 *)
let markdown_mark_copies_code_with_language_and_only_selected_quote_levels () =
  scenario
    [ Setup "let (mut view, cells) = marked_markdown_at( \"> > \
       ```rust\\n> > let example = 1;\\n> >\\n> > example\\n> > \
       ```\", /*width*/ 16, \"example\", )";
      Setup "let code = \"```rust\\nlet example = \
       1;\\n\\nexample\\n```\"";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(code))";
      Act "view.handle_key(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::ALT), &cells)";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(\"> ```rust\\n> let example = 1;\\n> \\n> example\\n> \
       ```\") )";
      Act "view.handle_key(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::ALT), &cells)";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(code))" ]

(* src/transcript_view/select_mode_tests.rs:1748 *)
let markdown_mark_copies_empty_items_at_the_edges_of_a_list () =
  scenario
    [ Setup "let (mut view, cells) = marked_markdown_at(\"- [ ] \\n- \
       [x] Done\\n- [ ] \", /*width*/ 32, \"Done\")";
      Check "press(&mut view, &cells, KeyCode::Tab); // Paragraph to \
       item. press(&mut view, &cells, KeyCode::Tab); // Item to \
       list. assert_eq!( view.selected_text(&cells).as_deref(),";
      Setup "let buffer = render(&mut view, &cells)";
      Snapshot "insta::assert_snapshot!(highlighted.join(\"\\n\"), @\"";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), Some(\"- \
       [ ] \"))" ]

(* src/transcript_view/select_mode_tests.rs:1782 *)
let markdown_mark_can_start_on_a_list_with_no_item_text () =
  scenario
    [ Setup "let cells: [Arc<dyn HistoryCell>; 1] = \
       [Arc::new(AgentMarkdownCell::new( \"- [ ] \\n- [x] \
       \".into(), std::path::Path::new(\"/\"), ))]";
      Act "render(&mut view, &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), Some(\"- \
       [x] \"))";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(\"- [ ] \\n- [x] \") )" ]

(* src/transcript_view/select_mode_tests.rs:1800 *)
let markdown_mark_fences_rendered_mermaid_as_plain_code () =
  scenario
    [ Setup "let (mut view, cells) = marked_markdown_at( \
       \"```mermaid\\nflowchart LR\\nA[Start] --> \
       B[Finish]\\n```\", /*width*/ 80, \"Finish\", )";
      Setup "let text = view.selected_text(&cells).unwrap()";
      Setup "let body = text .strip_prefix(\"```\\n\") .and_then(|text| \
       text.strip_suffix(\"\\n```\")) .unwrap()";
      Check "assert!(body.contains(\"Start\") && \
       body.contains(\"Finish\"))";
      Check "assert!(!body.contains(\"flowchart LR\"))" ]

(* src/transcript_view/select_mode_tests.rs:1816 *)
let markdown_mark_can_round_trip_from_rectangle_to_table () =
  scenario
    [ Setup "let table = \"| Left | Right |\\n|---|---|\\n| alpha | \
       **Beta** |\\n| Gamma | delta |\"";
      Setup "for width in [10, 32] {";
      Setup "let (mut view, cells) = marked_markdown_at(table, width, \
       \"Beta\")";
      Setup "let rectangle = view.selected_text(&cells).unwrap()";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(table))";
      Check "assert_eq!(view.selected_text(&cells), Some(rectangle))" ]

(* src/transcript_view/select_mode_tests.rs:1830 *)
let markdown_mark_copies_the_visible_task_label_and_only_the_selected_container () =
  scenario
    [ Setup "let (mut view, cells) = marked_markdown_at( \"- [x] \
       :codex-followup[Check **status**]{prompt=\\\"hidden \
       instruction\\\"}\\n\\n Read the logs.\\n\\n- [ ] Retry\",";
      Act "/*width*/ 24, \"status\", )";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(\"Check **status**\") )";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(\"- [x] Check **status**\\n\\n Read the logs.\") )" ]

(* src/transcript_view/select_mode_tests.rs:1848 *)
let markdown_mark_expands_the_live_table_at_the_revision_seen_before_the_next_delta () =
  scenario
    [ Setup "let mut stream = \
       crate::streaming::controller::StreamController::new( \
       /*width*/ Some(32), std::path::Path::new(\"/\"), \
       crate::history_cell::HistoryRenderMode::Rich,";
      Act "stream.push(\"| Left | Right |\\n|---|---|\\n| alpha | \
       **Beta** |\\n\")";
      Act "render(&mut view, &[])";
      Check "assert!(view.begin_select_mode(&[]))";
      Act "stream.push(\"| newer | delta |\\n\")";
      Act "render(&mut view, &[])";
      Check "assert_eq!( view.selected_text(&[]).as_deref(), Some(\"| \
       Left | Right |\\n|---|---|\\n| alpha | **Beta** |\") )" ]

let all_scenarios =
  [ document_scroll_indicators_use_visible_rows_without_laying_out_the_tail ();
    consecutive_user_prompts_share_one_background_block ();
    prompt_adjacency_uses_cached_retained_presentations ();
    joined_prompt_preserves_source_offsets_across_rewrap ();
    detailed_only_reasoning_separates_user_prompts ();
    page_keys_follow_pager_scroll_bindings ();
    terminal_output_disclosure_follows_live_history_and_keymap ();
    terminal_output_disclosure_counts_only_revealable_lines ();
    startup_warning_keeps_first_visible_header_in_place ();
    hidden_initial_entries_do_not_add_a_separator_but_visible_entries_do ();
    partial_chat ();
    partial_history_fills_upward_above_the_live_tail ();
    partial_history_removes_hidden_prompts_while_paused ();
    reading_survives_prepend_and_new_output_then_returns_to_latest ();
    prepending_history_updates_pagination_position_before_the_next_frame ();
    scrolling_into_a_pending_page_holds_the_first_message_then_reveals_older_rows ();
    prefetch_and_interrupting_a_wait_preserve_the_reading_anchor ();
    beginning_wait_keeps_live_content_through_new_output_prepend_and_resize ();
    transcript_interaction_cancels_pending_beginning_without_losing_received_history ();
    returning_to_latest_cancels_beginning_intent_while_retaining_the_loaded_page ();
    transcript_jumps_leave_typing_and_effort_shortcuts_to_the_composer ();
    scrolling_to_latest_cancels_beginning_and_keeps_selection_when_the_final_page_arrives ();
    single_row_scrolling_crosses_an_entry_separator_in_both_directions ();
    selecting_within_an_edge_row_does_not_start_selection_autoscroll ();
    wheel_scrolling_pauses_selection_autoscroll_until_the_next_drag ();
    only_visible_history_is_laid_out_and_repeated_frames_reuse_it ();
    selection_copies_source_across_wraps_and_survives_prepend ();
    resize_keeps_the_logical_reading_anchor ();
    zero_sized_viewport_is_safe_and_empty_history_accepts_navigation ();
    cached_mutable_history_prevents_reusing_painted_geometry ();
    mutable_history_formats_once_per_frame_and_refreshes_the_next_frame ();
    selected_latest_content_keeps_new_activity_visible ();
    live_reader_survives_commit_new_tail_resize_and_selection_then_rejoins_latest ();
    scrolling_out_of_held_live_content_releases_its_revision ();
    repeated_resize_preserves_plain_and_markdown_passages_before_the_next_draw ();
    resizing_repeated_lines_keeps_the_same_occurrence ();
    resize_uses_the_passage_from_the_current_live_or_replaced_entry ();
    history_prefetch_counts_rows_in_preceding_entries ();
    user_prompt_has_a_background_without_a_terminal_palette ();
    spoken_prompt_selection_keeps_its_surface_contrast ();
    parked_screen ();
    turn_screen ();
    tool_disclosure_hides_output ();
    assistant_message ();
    collapsing_tool_group_refills_viewport ();
    hidden_reasoning_keeps_the_next_command_in_the_same_tool_group ();
    hiding_a_read_match_preserves_an_open_command ();
    late_command_completion_keeps_tool_groups_independent ();
    late_tool_result_stays_independent_across_turns ();
    tool_groups_expand_independently_inside_a_completed_turn ();
    legacy_progress_stays_visible_until_a_final_answer ();
    live_search_group_keeps_its_summary_in_the_parked_pane ();
    select_enter_opens_an_offscreen_link_before_redraw ();
    entry_starts_on_the_last_selectable_visible_line ();
    character_motion_crosses_line_and_entry_boundaries_without_invisible_stops ();
    count_applies_to_one_select_motion_with_or_without_a_mark ();
    vertical_motion_keeps_the_preferred_display_column ();
    enter_without_a_mark_exits_but_enter_with_a_mark_copies_and_follows ();
    word_motion_crosses_entries_and_word_end_selects_the_destination_word ();
    reverse_line_selection_copies_complete_lines_in_document_order ();
    visual_yank_lines_expands_both_ends_of_the_displayed_revision ();
    yank_at_a_caret_uses_logical_lines_and_leaves_the_caret_in_place ();
    yank_rows_count_adjacent_blank_lines_within_and_between_entries ();
    empty_yank_preserves_an_unmarked_caret_for_yy ();
    yank_respects_a_configured_mark_markdown_binding ();
    pending_yank_waits_for_a_press_and_escape_only_cancels_the_operator ();
    logical_line_end_handles_empty_lines_and_shifted_dollar ();
    configured_pager_page_motion_moves_the_select_cursor ();
    transcript_end_character_selection_includes_the_last_grapheme ();
    swapping_the_active_end_preserves_text_and_moves_the_shrinking_endpoint ();
    confirmed_copy_keeps_the_select_mode_caret_on_the_active_grapheme ();
    find_accepts_at_the_match_and_cancel_restores_the_saved_selection ();
    accepted_find_repeats_into_the_select_cursor ();
    accepted_find_pins_an_expanded_match_before_select_mode_exits ();
    yank_to_beginning_loads_history_without_moving_the_caret ();
    beginning_motion_finishes_at_the_first_grapheme_after_paging ();
    shift_click_extends_from_the_keyboard_marks_fixed_anchor ();
    existing_mouse_selection_keeps_its_word_or_line_unit ();
    passive_mouse_events_do_not_reanchor_a_reverse_line_mark ();
    select_mode_renders_cursor_and_scannable_footer_hints ();
    select_at_match ();
    linked_table_cell_shows_both_shortcuts_when_they_fit ();
    keyboard_table_mark_selects_cells_and_swaps_rectangle_corners ();
    keyboard_table_header_rectangle_excludes_record_values ();
    shift_click_extends_from_the_fixed_in_cell_text_anchor ();
    in_cell_word_motion_projects_boundaries_past_escaped_pipes ();
    shift_click_replaces_the_cell_mark_at_the_same_endpoint ();
    keyboard_cell_word_motion_crosses_a_wrapped_identifier ();
    keyboard_table_motion_skips_record_labels_and_reaches_empty_cells ();
    keyboard_cell_text_crosses_wraps_without_selecting_neighbors ();
    marked_markdown_at ();
    markdown_mark_copies_wrapped_siblings_from_the_displayed_revision ();
    markdown_mark_expands_and_moves_between_sections ();
    markdown_sections_respect_heading_rank_and_parser_containers ();
    markdown_mark_expands_nested_items_and_recovers_original_sibling_range ();
    markdown_mark_copies_code_with_language_and_only_selected_quote_levels ();
    markdown_mark_copies_empty_items_at_the_edges_of_a_list ();
    markdown_mark_can_start_on_a_list_with_no_item_text ();
    markdown_mark_fences_rendered_mermaid_as_plain_code ();
    markdown_mark_can_round_trip_from_rectangle_to_table ();
    markdown_mark_copies_the_visible_task_label_and_only_the_selected_container ();
    markdown_mark_expands_the_live_table_at_the_revision_seen_before_the_next_delta () ]
