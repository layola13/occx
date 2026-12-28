(* Transcript search and markdown-copy checks: body transcription.
   Upstream: src/transcript_view/search_tests.rs 49, src/transcript_view/markdown_copy_tests.rs 31 at 52baeae
   (80 declarations), as ordered setup/act/check/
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


(* ---- src/transcript_view/search_tests.rs ---- *)


(* src/transcript_view/search_tests.rs:8: struct TestCell(String) *)
type test_cell = { payload : string }
let make_test_cell payload = { payload }

(* src/transcript_view/search_tests.rs:24 *)
let finish_scan () =
  scenario
    [ Setup "for _ in 0..512 {";
      Act "if !view.advance_search(cells) {";
      Check "panic!(\"search did not yield after bounded scanning \
       frames\")" ]

(* src/transcript_view/search_tests.rs:33 *)
let dot_message () =
  scenario
    [ Setup "let message = serde_json::from_value(serde_json::json!({";
      Act "\"id\": text, \"role\": \"user\", \"created_at\": \
       \"2026-10-26T16:00:00Z\", \"account_user_id\": \"dot\", \
       \"content\": {\"text\": text}";
      Act "quote: Some(crate::dot::irc::QuoteStyle::Link), \
       reply_label: None, reaction_status: None, message: \
       Arc::new(message), links: Vec::new(), viewer: \
       \"viewer\".into()," ]

(* src/transcript_view/search_tests.rs:56 *)
let entering_dot_messages_prefers_the_accepted_find_result () =
  scenario
    [ Setup "let mut cell = dot_message(\"first\")";
      Act "Arc::make_mut(&mut dot.message).content.attachments.push( \
       crate::dot::transport::Attachment::File {";
      Check "assert_eq!(view.search.match_anchor().unwrap().offset, 0)";
      Check "assert_eq!( view.search.match_anchor().unwrap().key, \
       EntryKey::cell(&cells[1]) )";
      Check "assert!(view.visible.iter().any(|row| row.index == 1))";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert!(matches!( \
       view.handle_key(KeyCode::Char('c').into(), &cells), \
       Some(ViewAction::Copy(copied)) if copied == text ))";
      Check "assert!(view.selection.is_some())" ]

(* src/transcript_view/search_tests.rs:143 *)
let accepted_dot_search_moves_focus_between_matching_messages () =
  scenario
    [ Setup "let cells = vec![dot_message(\"needle one\"), \
       dot_message(\"needle two\")]";
      Setup "let area = Rect::new(0, 0, 60, 12)";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Act "view.handle_key(KeyCode::Char('/').into(), &cells)";
      Act "view.paste_search(\"needle\")";
      Act "finish_scan(&mut view, &cells)";
      Check "assert!( \
       matches!(view.handle_key(KeyCode::Char('c').into(), \
       &cells), Some(ViewAction::Copy(text)) if text == expected) \
       )" ]

(* src/transcript_view/search_tests.rs:169 *)
let dot_focus_survives_shrinking_and_scrolling_a_mark_offscreen () =
  scenario
    [ Setup "let cells = vec![ dot_message(\"Alpha\"), \
       dot_message(\"Beta\"), dot_message(\"Gamma\"),";
      Setup "let wide = Rect::new(0, 0, 40, 8)";
      Act "view.render(wide, &mut Buffer::empty(wide), &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert!(matches!( \
       view.handle_key(KeyCode::Char('c').into(), &cells), \
       Some(ViewAction::Copy(text)) if text == \"Gamma\" ))";
      Check "assert!(!buf.content.iter().any(|cell| cell.symbol() == \
       \"›\"))";
      Check "assert!(matches!( \
       view.handle_key(KeyCode::Char('c').into(), &cells), \
       Some(ViewAction::Copy(text)) if text == \"A\" ))";
      Check "assert!(matches!( \
       view.handle_key(KeyCode::Char('c').into(), &cells), \
       Some(ViewAction::Copy(text)) if text == \"Alpha\" ))" ]

(* src/transcript_view/search_tests.rs:205 *)
let dot_beginning_waits_for_the_oldest_page_and_skips_the_room_header () =
  scenario
    [ Setup "let mut cells = vec![cell(\"Room\"), \
       dot_message(\"Recent\")]";
      Setup "let area = Rect::new(0, 0, 50, 8)";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Act "view.handle_key(key.into(), &cells)";
      Check "assert_eq!(view.history, \
       TranscriptHistoryState::LoadingBeginning)";
      Check "assert!(matches!( \
       view.handle_key(KeyCode::Char('c').into(), &cells), \
       Some(ViewAction::Copy(text)) if text == \"Recent\" ))";
      Check "assert!(matches!( \
       view.handle_key(KeyCode::Char('c').into(), &cells), \
       Some(ViewAction::Copy(text)) if text == \"Oldest\" ))" ]

(* src/transcript_view/search_tests.rs:236 *)
let dot_yank_uses_the_focused_message_even_with_unloaded_history () =
  scenario
    [ Setup "let cells = [ dot_message(\"before\"), \
       dot_message(\"one\\ntwo\\nthree\"), \
       dot_message(\"after\"),";
      Setup "for (motion, expected) in [('g', \"one\\ntwo\\n\"), ('G', \
       \"two\\nthree\")] {";
      Act "view.set_presentation(/*detailed*/ false, \
       HistoryRenderMode::Raw)";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "panic!(\"y{motion} should copy inside the focused \
       message\")";
      Check "assert_eq!(text, expected)";
      Check "assert_eq!(view.history, TranscriptHistoryState::Partial)" ]

(* src/transcript_view/search_tests.rs:264 *)
let dot_select_link_hint_keeps_message_actions () =
  scenario
    [ Setup "let cells = \
       [dot_message(\"[guide](https://example.org)\")]";
      Setup "let area = Rect::new(0, 0, 88, 6)";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Check "assert!(view.begin_select_mode(&cells))";
      Act "view.handle_key(KeyCode::Char('s').into(), &cells)";
      Snapshot "insta::assert_snapshot!(footer.text.to_string(), @\"y copy \
       line · h/l/w/b/e/0/$ copy text · j/k/g/G copy lines · esc \
       cancel\")";
      Snapshot "insta::assert_snapshot!(hints.join(\"\\n\"), @r\"";
      Check "assert!(matches!( view.handle_key(KeyCode::Enter.into(), \
       &cells), Some(ViewAction::OpenLink(url)) if url == \
       \"https://example.org\" ))" ]

(* src/transcript_view/search_tests.rs:289 *)
let dot_raw_mode_exposes_markdown_and_whole_copy_strips_controls () =
  scenario
    [ Setup "let cells = vec![dot_message( \
       \"\\x1b[31m[Read](https://example.org)\\x1b[0m\\ttext\\nnext\\x07\", \
       )]";
      Setup "let area = Rect::new(0, 0, 60, 6)";
      Act "view.set_presentation(/*detailed*/ false, \
       HistoryRenderMode::Raw)";
      Act "view.render(area, &mut buf, &cells)";
      Snapshot "insta::assert_snapshot!(rows.join(\"\\n\").trim_end(), \
       @r###\"";
      Check "assert!(view.begin_select_mode(&cells))";
      Check "assert!(matches!( \
       view.handle_key(KeyCode::Char('c').into(), &cells), \
       Some(ViewAction::Copy(text)) if text == \
       \"[Read](https://example.org)\\ttext\\nnext\"";
      Check "assert!( view.visible .iter() .any(|row| \
       row.layout.dot_frame.is_some()) )" ]

(* src/transcript_view/search_tests.rs:328 *)
let retained_dot_search_match_keeps_frame_after_resize () =
  scenario
    [ Setup "let mut shared = dot_message(\"Shared session\")";
      Act "Arc::make_mut(&mut dot.message).content.attachments.push( \
       crate::dot::transport::Attachment::Thread {";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Act "view.begin_search()";
      Act "view.paste_search(\"needle\")";
      Check "assert!(matches!(view.position, Position::Reading(anchor) \
       if anchor.index == 0))";
      Check "assert!(narrow.dot_frame.as_ref().unwrap().focus_rows.len() \
       > wide_body_rows)";
      Check "assert_eq!(narrow.text(), text)" ]

(* src/transcript_view/search_tests.rs:366 *)
let search_match_separates_user_prompts_only_while_visible () =
  scenario
    [ Act "fg: (235, 235, 235), bg: (18, 20, 30), }, || {";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Check "assert_eq!(view.search.current.as_ref().unwrap().anchor.index, \
       2)";
      Check "assert_eq!(view.search.current.as_ref().unwrap().anchor.index, \
       1)";
      Check "assert!(view.current_layout(&cells, /*index*/ \
       2).unwrap().separated)";
      Check "assert_eq!(view.search.current.as_ref().unwrap().anchor.index, \
       2)";
      Check "assert_ne!(background, ratatui::style::Color::Reset)";
      Snapshot "insta::assert_snapshot!(joined, @r\"" ]

(* src/transcript_view/search_tests.rs:447 *)
let partial_find_keeps_context_when_there_is_no_newer_match () =
  scenario
    [ Setup "let cells = vec![cell(\"context\"), cell(\"needle\")]";
      Setup "let (mut view, _) = tests::partial_chat(&cells, /*rows*/ \
       6)";
      Act "view.begin_search()";
      Act "view.paste_search(\"needle\")";
      Act "finish_scan(&mut view, &cells)";
      Snapshot "insta::assert_debug_snapshot!(tests::text(&found), \
       @r#\"\"\\n\\n\\ncontext\\n\\nneedle\"\"#)";
      Check "assert!(matches!(view.search.progress, \
       Progress::Exhausted))";
      Check "assert_eq!(tests::chat(&mut view, &cells, /*rows*/ 6), \
       found)" ]

(* src/transcript_view/search_tests.rs:464 *)
let find_keeps_context_and_allows_reading_without_losing_the_query () =
  scenario
    [ Setup "let cells = vec![ cell(\"earlier needle\"), \
       cell(\"explanation before the result\"), cell(\"needle in \
       the result\"), cell(\"explanation after the result\"), \
       cell(\"latest ...";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, \
       /*height*/ 6, )";
      Snapshot "insta::assert_snapshot!(\"find_context\", \
       format!(\"{found:?}\"))";
      Check "assert_eq!( (view.is_following(), \
       view.search.editor.text()), (true, \"needle\") )";
      Check "assert_ne!(scrolled, matched)";
      Check "assert_eq!(view.search.editor.text(), \"needle\")";
      Snapshot "insta::assert_snapshot!( view.footer(/*width*/ 80, \
       crate::motion::MotionMode::Reduced).unwrap().text.to_string(), \
       @\"Find · ctrl+p older · ctrl+n newer · esc latest\"";
      Check "assert_eq!( ( view.position, view.is_search_editing(), \
       view.has_active_interaction()" ]

(* src/transcript_view/search_tests.rs:536 *)
let find_reduces_context_to_keep_a_tall_match_visible () =
  scenario
    [ Setup "let cells = vec![ cell(\"earlier\"), cell(\"one two three \
       four five\"), cell(\"later\"),";
      Setup "for height in [6, 5, 3] {";
      Act "view.begin_search()";
      Act "view.paste_search(\"one two three four five\")";
      Act "finish_scan(&mut view, &cells)";
      Act "view.render(area, &mut buffer, &cells)";
      Act "frames.push(format!(\"height {height}\\n{buffer:?}\"))";
      Snapshot "insta::assert_snapshot!(\"find_context_for_tall_matches\", \
       frames.join(\"\\n\"))" ]

(* src/transcript_view/search_tests.rs:560 *)
let selection_pauses_find_and_normalized_navigation_resumes_the_same_query () =
  scenario
    [ Setup "let cells = vec![cell(\"older needle\"), cell(\"newer \
       needle\")]";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 32, \
       /*height*/ 4, )";
      Check "assert_eq!(view.search.current.as_ref().unwrap().anchor.index, \
       1)";
      Check "assert!(!view.advance_search(&cells))";
      Check "assert_eq!(view.selected_text(&cells), selected)";
      Check "assert_eq!(view.search.current.as_ref().unwrap().anchor.index, \
       1)";
      Check "assert_eq!(view.search.current.as_ref().unwrap().anchor.index, \
       0)";
      Check "assert_eq!(view.search.current.as_ref().unwrap().anchor.index, \
       1)" ]

(* src/transcript_view/search_tests.rs:608 *)
let paging_away_from_a_live_match_does_not_restart_find () =
  scenario
    [ Setup "let cells = vec![cell(\"earlier context\")]";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 30, \
       /*height*/ 3, )";
      Check "assert!(view.held_reading.is_some())";
      Check "assert!(view.held_reading.is_none())";
      Check "assert_eq!( ( view.position, view.search.editor.text(), \
       view.search.is_reading()";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"earlier\"))";
      Check "assert!(view.selection.is_none())";
      Check "assert_eq!( \
       view.search.current.as_ref().unwrap().anchor.key, \
       EntryKey::Live )" ]

(* src/transcript_view/search_tests.rs:652 *)
let reading_without_a_match_searches_from_the_visible_entry_in_each_direction () =
  scenario
    [ Setup "let cells = vec![cell(\"older needle\"), \
       cell(\"context\"), cell(\"newer needle\")]";
      Setup "for (key, expected) in [('p', 0), ('n', 2)] {";
      Act "view.begin_search()";
      Act "view.paste_search(\"needle\")";
      Act "finish_scan(&mut view, &cells)";
      Act "view.handle_key(KeyCode::Enter.into(), &cells)";
      Act "view.restart_search()";
      Check "assert_eq!( view.search.current.as_ref().map(|found| \
       found.anchor.key), Some(EntryKey::cell(&cells[expected])) \
       )" ]

(* src/transcript_view/search_tests.rs:686 *)
let resizing_a_read_find_result_preserves_relative_navigation () =
  scenario
    [ Setup "let cells = vec![ cell(\"older explanation with needle in \
       a wrapped result\"), cell(\"newer explanation with needle \
       in a wrapped result\"),";
      Act "area: Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 30, \
       /*height*/ 3, ..TranscriptView::default()";
      Act "view.begin_search()";
      Act "view.paste_search(\"needle\")";
      Snapshot "insta::assert_snapshot!(\"find_context_after_resize\", \
       format!(\"{resized:?}\"))";
      Check "assert_eq!( view.search.current.as_ref().map(|found| \
       found.anchor.index), Some(1) )";
      Check "assert_eq!( view.search.current.as_ref().map(|found| \
       found.anchor.index), Some(expected) )";
      Check "assert_eq!( view.search.current.as_ref().map(|found| \
       found.anchor.index), Some(0) )" ]

(* src/transcript_view/search_tests.rs:738 *)
let reading_a_find_result_loads_older_context () =
  scenario
    [ Setup "let cells = vec![cell(\"needle\"), cell(\"latest \
       context\")]";
      Act "area: Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 30, \
       /*height*/ 3, history: TranscriptHistoryState::Partial, \
       ..TranscriptView::default()";
      Act "view.begin_search()";
      Act "view.paste_search(\"needle\")";
      Act "finish_scan(&mut view, &cells)";
      Check "assert!(view.needs_history(&cells))";
      Check "assert!(view.needs_history(&cells))";
      Check "assert_eq!(view.search.editor.text(), \"needle\")" ]

(* src/transcript_view/search_tests.rs:759 *)
let paging_below_a_live_find_result_resumes_current_output () =
  scenario
    [ Setup "let cells = vec![cell(\"earlier context\")]";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 30, \
       /*height*/ 3, )";
      Act "view.begin_search()";
      Act "view.paste_search(\"needle\")";
      Act "finish_scan(&mut view, &cells)";
      Act "view.handle_key(KeyCode::PageDown.into(), &cells)";
      Check "assert_eq!( ( view.is_following(), \
       view.held_reading.is_none(), view.search.editor.text()";
      Snapshot "insta::assert_snapshot!(crate::transcript_view::tests::text(&buffer), \
       @\"" ]

(* src/transcript_view/search_tests.rs:799 *)
let literal_search_preserves_unicode_source_offsets () =
  scenario
    [ Setup "let text = \"界 CAFÉ [x].* İ\"";
      Check "assert_eq!( [ find_literal(text, \"café\", \
       Direction::Newer), find_literal(text, \"[x].*\", \
       Direction::Older), find_literal(text, \"i\\u{307}\", \
       Direction::Newer),";
      Act "find_literal(text, \"missing\", Direction::Older), ], \
       [Some(4..9), Some(10..15), Some(16..18), None], )" ]

(* src/transcript_view/search_tests.rs:813 *)
let scanning_yields_and_finds_a_match_crossing_a_chunk_boundary () =
  scenario
    [ Setup "let text = format!( \"{}nEeDlE{}\", \
       \"a\".repeat(SCAN_BYTES - 2), \"z\".repeat(SCAN_BYTES * 2) \
       )";
      Act "area: Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
       /*height*/ 4, ..TranscriptView::default()";
      Act "view.begin_search()";
      Act "view.paste_search(\"needle\")";
      Check "assert!(view.advance_search(&cells))";
      Check "assert!(view.search.current.is_none())";
      Act "finish_scan(&mut view, &cells)";
      Check "assert_eq!( (found.anchor.offset, found.end), (SCAN_BYTES \
       - 2, SCAN_BYTES + 4) )" ]

(* src/transcript_view/search_tests.rs:844 *)
let short_history_entries_share_a_frame_without_starving_input () =
  scenario
    [ Setup "let mut cells = vec![cell(\"needle in the oldest \
       message\")]";
      Act "cells.extend((0..64).map(|index| cell(format!(\"newer \
       message {index}\"))))";
      Act "view.begin_search()";
      Act "view.paste_search(\"needle\")";
      Act "while view.advance_search(&cells) {";
      Check "assert!(frames < 16, \"short entries must not cost one \
       frame each\")";
      Check "assert!(frames > 1, \"large histories must still yield to \
       input\")";
      Check "assert_eq!( (found.anchor.index, \
       found.anchor.offset..found.end), (0, 0..6) )" ]

(* src/transcript_view/search_tests.rs:865 *)
let replacing_scanned_content_restarts_search_while_reading_another_entry () =
  scenario
    [ Setup "let retired = format!(\"retired needle{}\", \
       \"z\".repeat(SCAN_BYTES * 2))";
      Setup "let mut cells = vec![cell(\"reader stays here\"), \
       cell(retired)]";
      Act "view.begin_search()";
      Act "view.paste_search(\"needle\")";
      Check "assert!(view.advance_search(&cells))";
      Act "view.replace_range(&cells, 1..2, &replacement)";
      Check "assert_eq!(view.position, reading)";
      Check "assert_eq!( ( found.anchor.key, found.anchor.index, \
       found.anchor.offset..found.end" ]

(* src/transcript_view/search_tests.rs:897 *)
let search_resumes_in_prepended_history_without_rescanning_the_newer_entry () =
  scenario
    [ Setup "let newest = cell(\"newer messages\")";
      Act "view.begin_search()";
      Act "view.paste_search(\"needle\")";
      Act "finish_scan(&mut view, &cells)";
      Check "assert!(view.search.needs_history(view.history))";
      Check "assert!(!view.advance_search(&cells))";
      Check "assert_eq!( ( found.anchor.key, found.anchor.index, \
       found.anchor.offset, found.end";
      Check "assert!(!view.search.needs_history(view.history))" ]

(* src/transcript_view/search_tests.rs:928 *)
let empty_find_keeps_following_new_output_after_a_page_join () =
  scenario
    [ Setup "let mut cells = vec![cell(\"previous computer action\"), \
       cell(\"latest answer\")]";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, \
       /*height*/ 8, )";
      Act "view.begin_search()";
      Act "finish_scan(&mut view, &cells)";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Act "cells.insert(/*index*/ 0, cell(\"older computer action\"))";
      Check "assert_eq!( ( view.is_following(), \
       view.is_search_editing(), view.held_reading.is_none()";
      Snapshot "insta::assert_snapshot!( \
       \"empty_find_follows_output_after_page_join\", \
       format!(\"{buffer:?}\") )" ]

(* src/transcript_view/search_tests.rs:974 *)
let empty_find_preserves_reading_inside_a_joined_group () =
  scenario
    [ Setup "let mut cells = vec![cell(\"displayed computer action\"), \
       cell(\"latest answer\")]";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, \
       /*height*/ 4, )";
      Act "view.begin_search()";
      Act "finish_scan(&mut view, &cells)";
      Act "view.render(area, &mut before, &cells)";
      Act "cells.insert(/*index*/ 0, cell(\"older computer action\"))";
      Check "assert_eq!(after, before)";
      Check "assert_eq!(after, before)" ]

(* src/transcript_view/search_tests.rs:1012 *)
let previous_match_continues_through_regrouped_pages_without_revisiting_newer_hits () =
  scenario
    [ Setup "let middle = cell(\"needle middle\")";
      Setup "let newest = cell(\"needle newest\")";
      Act "view.begin_search()";
      Check "assert_eq!( \
       view.search.current.as_ref().unwrap().anchor.key, \
       EntryKey::cell(&middle) )";
      Check "assert!(view.search.needs_history(view.history))";
      Check "assert_eq!( ( \
       view.search.current.as_ref().unwrap().anchor.key, \
       view.search.needs_history(view.history)";
      Snapshot "insta::assert_snapshot!(view.search.status_line(/*width*/ \
       80, view.history).to_string(), @\"Searching earlier \
       history… · full transcript · esc cancel\")";
      Check "assert_eq!( hits, vec![ EntryKey::cell(&oldest), \
       EntryKey::cell(&middle), EntryKey::cell(&newest) )" ]

(* src/transcript_view/search_tests.rs:1083 *)
let previous_match_finds_the_prepended_part_of_a_regrouped_entry () =
  scenario
    [ Setup "let newest = cell(\"needle newest\")";
      Setup "let mut cells = vec![cell(\"newer group\"), \
       Arc::clone(&newest)]";
      Act "view.begin_search()";
      Check "assert!(view.search.needs_history(view.history))";
      Check "assert_eq!( \
       view.search.current.as_ref().unwrap().anchor.key, \
       EntryKey::cell(&older) )";
      Check "assert_eq!(view.visible[0].key, EntryKey::cell(&older))";
      Check "assert!(buffer[(0, \
       0)].modifier.contains(Modifier::REVERSED))";
      Check "assert_eq!( ( \
       view.search.current.as_ref().unwrap().anchor.key, \
       view.held_reading.is_none()" ]

(* src/transcript_view/search_tests.rs:1136 *)
let enter_preserves_the_initial_scan_and_each_older_page_until_the_first_match () =
  scenario
    [ Setup "let mut cells = vec![cell(\"recent text \
       \".repeat(SCAN_BYTES))]";
      Act "area: Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
       /*height*/ 4, history: TranscriptHistoryState::Partial, \
       ..TranscriptView::default()";
      Snapshot "insta::assert_snapshot!(view.search.status_line(/*width*/ \
       80, view.history).to_string(), @\"Searching… · full \
       transcript · esc cancel\")";
      Check "assert!(view.advance_search(&cells))";
      Check "panic!(\"initial scan should still have unread text\")";
      Check "panic!(\"confirmation must retain the scan cursor\")";
      Check "assert_eq!( (after.anchor, after.direction), \
       (before.anchor, Direction::Older) )";
      Check "assert!(Arc::ptr_eq( &layout, &view .search \
       .scanning_layout .as_ref() .expect(\"retained layout\") .1 \
       ))" ]

(* src/transcript_view/search_tests.rs:1218 *)
let search_scans_a_page_inserted_after_the_retained_session_header () =
  scenario
    [ Setup "let header: Arc<dyn HistoryCell> = \
       Arc::new(crate::history_cell::SessionHeaderHistoryCell::new( \
       \"test model\".to_string(), /*reasoning_effort*/ None, ...";
      Act "\"test\", ))";
      Act "view.begin_search()";
      Act "view.paste_search(\"needle\")";
      Check "assert!(view.search.needs_history(view.history))";
      Check "assert!(view.search.restore_saved_select())";
      Check "assert_eq!( ( found.anchor.key, found.anchor.index, \
       found.anchor.offset, found.end";
      Check "assert!(Arc::ptr_eq(&cells[0], &header))" ]

(* src/transcript_view/search_tests.rs:1271 *)
let search_resumes_from_the_text_in_a_page_with_a_relocated_image () =
  scenario
    [ Setup "let mut cells = vec![cell(\"answer\"), \
       cell(\"completion\")]";
      Act "area: Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
       /*height*/ 6, history: TranscriptHistoryState::Partial, \
       ..TranscriptView::default()";
      Act "view.begin_search()";
      Act "view.paste_search(\"needle\")";
      Act "finish_scan(&mut view, &cells)";
      Check "assert!(view.search.needs_history(view.history))";
      Act "cells.insert(/*index*/ 1, cell(\"Generated image\"))";
      Check "assert_eq!( \
       view.search.current.as_ref().unwrap().anchor.key, \
       EntryKey::cell(&match_cell) )" ]

(* src/transcript_view/search_tests.rs:1298 *)
let search_finds_the_first_older_entry_after_replaying_the_session_header () =
  scenario
    [ Act "Arc::new(crate::history_cell::SessionHeaderHistoryCell::new( \
       \"test model\".to_string(), /*reasoning_effort*/ None, \
       std::path::PathBuf::from(\"/project\"),";
      Act "\"test\", ))";
      Act "view.begin_search()";
      Act "view.paste_search(\"needle\")";
      Act "finish_scan(&mut view, &parked)";
      Check "assert!(view.needs_history(&replayed))";
      Check "assert!(Arc::ptr_eq( &view.snapshot().expect(\"held \
       reading\").cells[0], &parked[0] ))";
      Check "assert_eq!( view.search.current.as_ref().map(|found| \
       found.anchor.key), Some(EntryKey::cell(&oldest)), )" ]

(* src/transcript_view/search_tests.rs:1345 *)
let next_previous_highlight_and_cancel_share_the_transcript_position () =
  scenario
    [ Setup "let cells = vec![cell(\"Needle one\"), cell(\"Needle \
       two\")]";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 20, \
       /*height*/ 3, )";
      Check "assert_eq!( view.search.current.as_ref().map(|found| \
       found.anchor.index), Some(1) )";
      Check "assert_eq!( view.search.current.as_ref().map(|found| \
       found.anchor.index), Some(0) )";
      Check "assert_eq!( (0..10) .map(|column| buffer[(column, \
       1)].modifier.contains(Modifier::REVERSED)) \
       .collect::<Vec<_>>(), vec![ true, true, true, true, true, \
       true, false, ...";
      Snapshot "insta::assert_snapshot!(view.search.status_line(/*width*/ \
       80, view.history).to_string(), @\"enter accept · ⌃p older \
       · ⌃n newer · full transcript · esc cancel\")";
      Check "assert!(matches!(view.search.progress, Progress::Found))";
      Check "assert_eq!( ( view.position, view.search.is_active(), \
       view.search.editor.text()" ]

(* src/transcript_view/search_tests.rs:1403 *)
let legacy_search_shortcuts_navigate_in_both_directions_without_wrapping () =
  scenario
    [ Setup "let cells = vec![ cell(\"SHORT T0000 USER]\"), \
       cell(\"SHORT T0001 USER]\"), cell(\"SHORT T0002 USER]\"),";
      Act "view.begin_search()";
      Act "view.paste_search(\"USER]\")";
      Act "finish_scan(&mut view, &cells)";
      Act "view.handle_key( KeyEvent::new(KeyCode::Char(character), \
       KeyModifiers::CONTROL), &cells, )";
      Act "finish_scan(&mut view, &cells)";
      Check "assert_eq!( positions, vec![ (1, false), (0, false), (0, \
       true), (1, false), (2, false), (2, true) ], )";
      Snapshot "insta::assert_snapshot!(view.search.status_line(/*width*/ \
       80, view.history).to_string(), @\"No more matches · enter \
       accept · ⌃p older · ⌃n newer · esc cancel\")" ]

(* src/transcript_view/search_tests.rs:1443 *)
let find_expands_only_the_match_and_preserves_manual_disclosures () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = [\"unrelated\", \
       \"older needle\", \"newer needle\", \"manual\"] \
       .into_iter() .map(|name| {";
      Act "call_id: name.into(), command: vec![format!(\"echo \
       visible\\necho hidden {name}\")], parsed: Vec::new(), \
       output: Some(crate::exec_cell::CommandOutput::new(";
      Check "assert_eq!( (0..cells.len()) .map(|index| view \
       .layout(&cells, index) .unwrap() .text() \
       .contains(\"hidden\")) .collect::<Vec<_>>(), expected, )";
      Snapshot "insta::assert_snapshot!( \"find_selective_expansion\", \
       crate::transcript_view::tests::text(&buffer) )";
      Snapshot "insta::assert_snapshot!(hints.join(\"\\n\"), @\"";
      Check "assert!( view.layout(&cells, /*index*/ 0) .unwrap() \
       .text() .contains(\"hidden unrelated\") )";
      Check "assert_eq!(view.search.current.as_ref().unwrap().anchor.index, \
       2)";
      Check "assert!( view.footer(/*width*/ 80, \
       crate::motion::MotionMode::Reduced) .unwrap() .text \
       .to_string() .contains(\"enter collapse\") )" ]

(* src/transcript_view/search_tests.rs:1579 *)
let find_searches_hidden_live_content_and_collapses_it_when_leaving_the_match () =
  scenario
    [ Setup "let cells = vec![cell(\"older needle\")]";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 30, \
       /*height*/ 4, )";
      Act "view.begin_search()";
      Check "assert_eq!( view.layout(&cells, /*index*/ \
       1).unwrap().text(), \"hidden live needle\" )";
      Check "assert_eq!( view.layout(&cells, /*index*/ \
       1).unwrap().text(), \"hidden live needle\" )";
      Check "assert_eq!( view.layout(&cells, /*index*/ \
       1).unwrap().text(), \"hidden live needle\" )";
      Check "assert_eq!( view.layout(&cells, /*index*/ 1) .map(|layout| \
       layout.text().to_owned()) .as_deref(), compact )";
      Check "assert_eq!( view.layout(&cells, /*index*/ \
       1).unwrap().text(), \"updated live needle\" )" ]

(* src/transcript_view/search_tests.rs:1645 *)
let selected_hidden_live_match_keeps_its_revision_without_persisting_expansion () =
  scenario
    [ Setup "let cells = vec![cell(\"older needle\")]";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 32, \
       /*height*/ 6, )";
      Act "view.begin_search()";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(\"hidden live needle\") )";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       Some(\"hidden live needle\") )";
      Check "assert_eq!( view.layout(&cells, /*index*/ \
       1).unwrap().text(), \"hidden live needle\" )";
      Check "assert_eq!( view.layout(&cells, /*index*/ \
       1).unwrap().text(), \"updated compact live\" )";
      Check "assert_eq!( view.layout(&cells, /*index*/ \
       1).unwrap().text(), \"updated live needle\" )" ]

(* src/transcript_view/search_tests.rs:1720 *)
let find_reveals_hidden_command_output_and_restores_compact_presentation () =
  scenario
    [ Setup "let output = format!( \"{}hidden needle\\n{}\", \
       \"head\\n\".repeat(/*n*/ 20), \"tail\\n\".repeat(/*n*/ 20) \
       )";
      Act "call_id: \"command\".to_string(), command: \
       vec![\"echo\".to_string()], parsed: Vec::new(), output: \
       Some(crate::exec_cell::CommandOutput::new( /*exit_code*/ \
       0, output,";
      Check "assert!( !command .display_lines(/*width*/ 80) .iter() \
       .any(|line| line.to_string().contains(\"hidden needle\")) \
       )";
      Check "assert!(view.search.current.is_some())";
      Check "assert!(!view.is_detailed())";
      Check "assert!(!view.is_detailed())";
      Check "assert_eq!(reading, found)";
      Check "assert!(!view.is_search_editing())" ]

(* src/transcript_view/search_tests.rs:1792 *)
let search_preserves_both_presentation_positions () =
  scenario
    [ Setup "let cells = vec![ cell(\"old needle\"), cell(\"saved \
       detailed position\"), cell(\"saved compact position\"),";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 30, \
       /*height*/ 2, )";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Act "view.set_presentation(/*detailed*/ true, \
       HistoryRenderMode::Rich)";
      Check "assert_eq!((view.position, view.saved_position), \
       positions)";
      Check "assert_eq!(view.search.current.as_ref().unwrap().anchor.index, \
       0)";
      Check "assert_eq!((view.position, view.saved_position), \
       positions)";
      Check "assert_eq!( view.position," ]

(* src/transcript_view/search_tests.rs:1842 *)
let failed_history_waits_for_explicit_retry_and_empty_query_cancels_loading () =
  scenario
    [ Setup "let cells = vec![cell(\"nothing here\")]";
      Act "view.begin_search()";
      Check "assert!(!view.search.needs_history(view.history))";
      Check "assert!(!view.search.needs_history(view.history))";
      Check "assert_eq!( view.search .status_line(/*width*/ 32, \
       view.history) .to_string(), \"⌃p retry · esc cancel\", )";
      Check "assert_eq!(view.history, TranscriptHistoryState::Failed)";
      Check "assert!(view.search.needs_history(view.history))";
      Check "assert!(!view.advance_search(&cells))" ]

(* src/transcript_view/search_tests.rs:1883 *)
let live_scanning_restarts_when_its_source_changes () =
  scenario
    [ Act "area: Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
       /*height*/ 4, ..TranscriptView::default()";
      Act "view.begin_search()";
      Setup "let retired = format!(\"needle{}\", \
       \"z\".repeat(SCAN_BYTES * 2))";
      Act "view.paste_search(\"needle\")";
      Check "assert!(view.advance_search(&[]))";
      Act "finish_scan(&mut view, &[])";
      Setup "let found = view .search .current .as_ref() \
       .expect(\"current live source match\")";
      Check "assert_eq!(found.anchor.offset..found.end, 4..10)" ]

(* src/transcript_view/search_tests.rs:1914 *)
let live_match_stays_displayed_after_commit_and_a_fresh_query_searches_current_content () =
  scenario
    [ Setup "let mut cells = vec![cell(\"earlier needle\")]";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 30, \
       /*height*/ 3, )";
      Check "assert_eq!(view.visible[0].layout.text(), \"live needle\")";
      Check "assert_eq!( (found.anchor.key, \
       found.anchor.offset..found.end), (EntryKey::Live, 18..24) \
       )";
      Check "assert!(view.held_reading.is_some())";
      Check "assert_eq!(view.visible[0].layout.text(), \"live needle \
       again needle\")";
      Check "assert_eq!( (found.anchor.key, \
       found.anchor.offset..found.end), \
       (EntryKey::cell(&cells[1]), 35..41) )";
      Check "assert_eq!( (found.anchor.key, \
       found.anchor.offset..found.end), (EntryKey::Live, 8..14) )" ]

(* src/transcript_view/search_tests.rs:2041 *)
let leaving_a_regrouped_search_match_restarts_from_current_history () =
  scenario
    [ Setup "let retired = cell(\"retired needle\")";
      Setup "let mut cells = vec![ Arc::clone(&retired), \
       cell(\"trailing words \".repeat(/*n*/ 20)),";
      Check "assert_eq!( view.search.current.as_ref().expect(\"held \
       match\").anchor.key, EntryKey::cell(&retired) )";
      Check "assert!(view.held_reading.is_some())";
      Check "assert!(view.held_reading.is_none())";
      Check "assert!(view.search.current.is_none())";
      Check "assert_eq!( ( found.anchor.key, found.anchor.index, \
       found.anchor.offset..found.end, \
       (EntryKey::cell(&replacement), 1, 7..13), )";
      Check "assert_eq!(view.visible[1].key, \
       EntryKey::cell(&replacement))" ]

(* src/transcript_view/search_tests.rs:2098 *)
let refining_a_query_restores_the_reading_position_while_history_loads () =
  scenario
    [ Setup "let cells = vec![ cell(\"Earlier context\"), cell(\"Middle \
       context\"), cell(\"Last answer\"), cell(\"Fixture link\"),";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 30, \
       /*height*/ 6, )";
      Act "view.begin_search()";
      Act "view.render(area, &mut before, &cells)";
      Act "view.handle_search_key( KeyEvent::new(KeyCode::Char('F'), \
       KeyModifiers::NONE), &cells, )";
      Check "assert_eq!( \
       view.search.current.as_ref().unwrap().anchor.key, \
       EntryKey::cell(&cells[3]) )";
      Check "assert!(view.search.needs_history(view.history))";
      Check "assert_eq!(loading, before)" ]

(* src/transcript_view/search_tests.rs:2149 *)
let bounded_query_paste_keeps_the_suffix_and_whole_graphemes () =
  scenario
    [ Act "view.begin_search()";
      Act "view.paste_search(\"X\\r\\nY\\rZ\")";
      Check "assert_eq!(view.search.editor.text(), \"X\\nY\\nZ\")";
      Act "view.cancel_search()";
      Check "assert_eq!( (view.search.editor.text(), \
       view.search.query_truncated), (original.as_str(), true) )";
      Check "assert_eq!( (view.search.editor.text(), \
       view.search.query_truncated), (full.as_str(), true) )";
      Snapshot "insta::assert_snapshot!(view.search.status_line(/*width*/ \
       100, view.history).to_string(), @\"Searching… · full \
       transcript · esc cancel · query limited to 4 KiB\")";
      Check "assert_eq!(view.search.editor.text(), &full[..full.len() - \
       1])" ]

(* src/transcript_view/search_tests.rs:2177 *)
let query_projection_scrolls_the_existing_editor_and_tracks_its_caret () =
  scenario
    [ Act "view.begin_search()";
      Act "view.paste_search(\"abcdefghijklmno\")";
      Setup "let (end, end_cursor) = view.search_footer(/*width*/ \
       14).expect(\"query footer\")";
      Act "view.handle_search_key(KeyEvent::new(KeyCode::Home, \
       KeyModifiers::NONE), &[])";
      Setup "let (start, start_cursor) = view.search_footer(/*width*/ \
       14).expect(\"query footer\")";
      Check "assert_eq!( (end.to_string(), end_cursor, \
       start.to_string(), start_cursor), ( \"Find: ijklmno \
       \".to_string(), 13, \"Find: abcdefgh\".to_string(), 6 )" ]

(* src/transcript_view/search_tests.rs:2196 *)
let selection_keys_precede_find_and_typing_returns_to_query () =
  scenario
    [ Setup "let cells = vec![cell(\"needle\")]";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 20, \
       /*height*/ 3, )";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Act "view.begin_search()";
      Act "view.paste_search(\"needle\")";
      Check "assert!(matches!( view.handle_key( \
       KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL), \
       &cells";
      Check "assert!(view.is_search_editing())";
      Check "assert_eq!( (view.selection.is_none(), \
       view.search.editor.text()), (true, \"needlex\") )" ]

(* ---- src/transcript_view/markdown_copy_tests.rs ---- *)


(* src/transcript_view/markdown_copy_tests.rs:19 *)
let selected_markdown_preserves_lists_and_inline_code () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
       vec![Arc::new(AgentMarkdownCell::new( \"- setting \
       `closeRequested_`,\\n- removing the tailer from \
       `tailers_`,\\n- clearing ...";
      Act "Path::new(\"/\"), ))]";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Act "view.handle_mouse( MouseEvent {";
      Act "view.handle_mouse( MouseEvent {";
      Check "panic!(\"expected rich selection\")";
      Snapshot "insta::assert_snapshot!(text)";
      Snapshot "insta::assert_snapshot!( \"selected_list_html\", \
       crate::clipboard_html::render_markdown(&source) )" ]

(* src/transcript_view/markdown_copy_tests.rs:72 *)
let markdown_layout () =
  scenario
    [ Setup "let cell = AgentMarkdownCell::new(markdown.into(), \
       Path::new(\"/\"))";
      Act "TextLayout::new( cell.retained_hyperlink_lines(width, \
       /*detailed*/ false), width, )" ]

(* src/transcript_view/markdown_copy_tests.rs:87 *)
let partial_markup_is_balanced_and_preserves_selected_characters () =
  scenario
    [ Setup "for (source, selected, expected) in [ (\"**hello \
       café界**\", \"café界\", \"**café界**\"), (\"before * first \
       *\", \"first\", \"first\"), (\"before **hello world** \
       after\", \" world\", ...";
      Act "( \"**strong *nested* text**\", \"strong nested text\", \
       \"**strong _nested_ text**\", ( r\"escaped \
       \\![label](https://example.com)\", \"escaped !label\", \
       r\"escaped ...";
      Setup "let layout = markdown_layout(source, /*width*/ 80)";
      Setup "let start = layout.text().find(selected).expect(source)";
      Check "assert_eq!( payload(&layout, start..start + \
       selected.len()), (expected.into(), CopyFormat::Markdown), \
       \"{source}\" )" ]

(* src/transcript_view/markdown_copy_tests.rs:135 *)
let inline_code_selection_copies_only_selected_content () =
  scenario
    [ Setup "for (source, selected) in [ (\"before `something` after\", \
       \"something\"), (\"before `something` after\", \"some\"), \
       (\"- # Reading\\n `gauge` value\", \"aug\"), (\"before ...";
      Act "(\"before `closeRequested_` after\", \"Requested\"), \
       (\"before ``a`b`` after\", \"a`\"), (\"- **`café界_*`**\", \
       \"café界_*\"), (\"before ` leading and trailing ` after\", \
       \" leading\"),";
      Setup "let start = layout.text().find(selected).expect(source)";
      Setup "let copied = payload(&layout, start..start + \
       selected.len())";
      Check "assert_eq!(copied, (selected.into(), \
       CopyFormat::PlainText), \"{source}\")";
      Check "assert_eq!( payload(&layout.rewrap(/*width*/ 12), \
       start..start + selected.len()), copied )";
      Act "copies.push(format!(\"{source}\\nSelected {selected:?} → \
       {copied:?}\"))";
      Snapshot "insta::assert_snapshot!(copies.join(\"\\n\"))" ]

(* src/transcript_view/markdown_copy_tests.rs:179 *)
let mixed_file_targets_preserve_markdown_escaping () =
  scenario
    [ Setup "for (source, expected) in [ (\"before [+](/+) after\", \
       \"before + after\"), (\"before [number](</1.)>) after\", \
       \"before number (1.)) after\"), ( \"| File |\\n|---|\\n| \
       ...";
      Act "\"| File |\\n|---|\\n| `foo_bar!` (repo/foo\\\\_bar\\\\!) \
       |\", ] {";
      Setup "let layout = markdown_layout(source, /*width*/ 80)";
      Check "assert_eq!( payload(&layout, 0..layout.text().len()), \
       (expected.into(), CopyFormat::Markdown), \"{source}\" )" ]

(* src/transcript_view/markdown_copy_tests.rs:198 *)
let inline_boundaries_preserve_selected_text_and_formatting () =
  scenario
    [ Setup "for (source, selected, expected_html) in [ ( \"_a \
       **b**_**c**\", \"a bc\", \"<p><em>a</em> \
       <strong><em>b</em>c</strong></p>\\n\", ( \"_a \
       **b**_**c**\", \"bc\", ...";
      Act "( \"*a **b***[**c**](/repo)\", \"a bc\", \"<p><em>a</em> \
       <strong><em>b</em>c</strong></p>\\n\", \
       (\"_*a*_[_b_](/repo)\", \"ab\", \
       \"<p><em>ab</em></p>\\n\"), ( \"*[a ...";
      Setup "let start = layout.text().find(selected).expect(source)";
      Setup "let (copied, format) = payload(&layout, start..start + \
       selected.len())";
      Check "assert_eq!(format, CopyFormat::Markdown)";
      Check "assert_eq!(html, expected_html, \"{source:?} => \
       {copied:?}\")";
      Act "copies.push(format!( \"{source}\\nSelected: \
       {selected:?}\\nMarkdown: {copied}\\n{html}\" ))";
      Snapshot "insta::assert_snapshot!(copies.join(\"\\n\"))" ]

(* src/transcript_view/markdown_copy_tests.rs:263 *)
let lists_keep_nesting_and_paragraphs_without_sibling_spacers () =
  scenario
    [ Setup "let source = \"3. first item long enough to wrap\\n4. \
       second item\\n - nested `code`\\n\\n another paragraph\\n \
       - next nested\\n5. final item\\n\\nOutside.\\n\\n- # \
       Reading\\n ...";
      Setup "for width in [24, 80] {";
      Setup "let copied = payload(&layout, 0..layout.text().len()).0";
      Check "assert_eq!( payload(&layout.rewrap(/*width*/ 14), \
       0..layout.text().len()).0, copied )";
      Act "copies.push(copied)";
      Check "assert_eq!(copies[0], copies[1])";
      Snapshot "insta::assert_snapshot!(copies[0])" ]

(* src/transcript_view/markdown_copy_tests.rs:280 *)
let code_only_is_literal_and_mixed_code_has_safe_fences () =
  scenario
    [ Setup "let layout = markdown_layout( \"Prose\\n\\n````text\\n \
       *literal* <tag>\\n```\\n````\\n\\nAfter\", /*width*/ 80, )";
      Setup "let selected = \" *literal* <tag>\\n```\"";
      Setup "let start = layout.text().find(selected).unwrap()";
      Check "assert_eq!( payload(&layout, start..start + \
       selected.len()), (selected.into(), CopyFormat::PlainText) \
       )";
      Setup "let (copy, format) = payload(&layout, \
       0..layout.text().len())";
      Check "assert_eq!(format, CopyFormat::Markdown)";
      Check "assert!(copy.contains(\"````\\n *literal* \
       <tag>\\n```\\n````\"))";
      Snapshot "insta::assert_snapshot!(crate::clipboard_html::render_markdown(&copy))" ]

(* src/transcript_view/markdown_copy_tests.rs:298 *)
let mixed_plain_output_remains_literal_in_html () =
  scenario
    [ Setup "let layout = markdown_layout(\"**Answer**\", /*width*/ 40)";
      Setup "let literal = \"*log* <tag>\\n- not a list\"";
      Act "layout.copy_lines(0..layout.text().len(), \"\", &[], &mut \
       lines)";
      Act "output.copy_lines(0..output.text().len(), \"\\n\", &[], \
       &mut lines)";
      Setup "let (copy, format) = \
       crate::markdown_copy::selection(&lines, \"unused\", \
       /*rectangle_rows*/ None)";
      Check "assert_eq!(format, CopyFormat::Markdown)";
      Check "assert_eq!( crate::clipboard_html::render_markdown(&copy), \
       \"<p><strong>Answer</strong></p>\\n<pre><code>*log* \
       &lt;tag&gt;\\n- not a list\\n</code></pre>\\n\"";
      Check "assert_eq!( payload(&output, 0..output.text().len()), \
       (literal.into(), CopyFormat::PlainText) )" ]

(* src/transcript_view/markdown_copy_tests.rs:321 *)
let reply_rows () =
  scenario
    [ Setup "let reply = \
       crate::async_question_reply::AsyncQuestionReply {";
      Act "question_item_id: \"ask\".into(), question: \
       question.into(), answer: answer.into(), \
       crate::history_cell::new_user_prompt(answer.into(), \
       vec![], vec![], vec![])";
      Act ".with_async_replies(vec![reply], Path::new(\"/\")) \
       .display_hyperlink_lines(width)" ]

(* src/transcript_view/markdown_copy_tests.rs:333 *)
let reply_answer_distinguishes_whitespace_from_nonprinting_markdown () =
  scenario
    [ Setup "let definition = \"[docs]: https://example.test\"";
      Setup "for (answer, expected) in [ (\" \\t\\n \", vec![\"\", \"↪ \
       Re: Why?\", \"\"]), ( definition, vec![\"\", \"↪ Re: \
       Why?\", \"\", \" [docs]: https://example.test\", \"\"], ] \
       {";
      Setup "let rows: Vec<_> = reply_rows(\"Why?\", answer, /*width*/ \
       60) .into_iter() .map(|row| row.line.to_string()) \
       .collect()";
      Check "assert_eq!(rows, expected)" ]

(* src/transcript_view/markdown_copy_tests.rs:351 *)
let reply_caption_clips_on_overflow_and_copies_with_its_markdown_answer () =
  scenario
    [ Setup "for (width, clipped) in [(17, false), (12, true)] {";
      Setup "let rows = reply_rows( \"https://example.test\", \
       \"12345678901234567890\\n\\n**Tail**\", width, )";
      Check "let last = &rows[2]; // The cell starts with one padding \
       row and two caption rows. \
       assert_eq!(last.line.to_string().ends_with('…'), clipped)";
      Check "assert_eq!( last.hyperlinks.last().unwrap().columns.end, \
       last.width() - usize::from(clipped) )";
      Check "assert!(tail.style.add_modifier.contains(Modifier::BOLD))";
      Check "assert_eq!(markdown.contains('…'), clipped)";
      Check "assert_eq!(markdown.matches(\"Re: \").count(), 1, \
       \"{markdown}\")";
      Check "assert!( markdown.contains(\"12345678901234567890\") && \
       markdown.contains(\"**Tail**\"), \"{markdown}\" )" ]

(* src/transcript_view/markdown_copy_tests.rs:383 *)
let full_reply_caption_preserves_links_and_partial_selections () =
  scenario
    [ Setup "let width = 44";
      Setup "for prefix in [\"\", \"> \", \"- > \"] {";
      Setup "let question = format!(\"{prefix}Read the [setup \
       guide](https://example.test/setup)?\")";
      Check "assert!( layout .text() .trim_start() \
       .starts_with(first.trim_start_matches(\"↪ \").trim_end()), \
       \"{}\", layout.text() )";
      Setup "let (copy, _) = payload(&layout, 0..layout.text().len())";
      Check "assert!( copy.trim_start() .starts_with(&format!(\"Re: \
       {prefix}Read the [setup guide\")), \"{copy}\" )";
      Check "assert!(copy.contains(\"](<https://example.test/setup>)?\"), \
       \"{copy}\")";
      Check "assert_eq!( payload(&layout, start..start + 5), \
       payload(&question_layout, original..original + 5), \
       \"{prefix}\" )" ]

(* src/transcript_view/markdown_copy_tests.rs:417 *)
let mixed_user_prose_preserves_literal_text_without_code_fences () =
  scenario
    [ Setup "let prompt = \" Explain *literal*\\nnext <tag>\"";
      Setup "let element = \"*literal*\"";
      Check "assert_eq!( payload(&user, 0..user.text().len()), \
       (user.text().into(), CopyFormat::PlainText) )";
      Act "layout.copy_lines(0..layout.text().len(), \"\\n\\n\", &[], \
       &mut lines)";
      Setup "let (text, format) = \
       crate::markdown_copy::selection(&lines, \"unused\", \
       /*rectangle_rows*/ None)";
      Check "assert_eq!(format, CopyFormat::Markdown)";
      Act "copies.push(crate::clipboard_html::render_markdown(&text))";
      Snapshot "insta::assert_snapshot!(copies.join(\"\\n---\\n\"))" ]

(* src/transcript_view/markdown_copy_tests.rs:456 *)
let copied_selection_keeps_its_revision_and_format_across_resize () =
  scenario
    [ Act "use crate::clipboard_copy::CopyStatus";
      Setup "let cell: Arc<dyn HistoryCell> = \
       Arc::new(AgentMarkdownCell::new( \"before `selected` \
       after\".into(), Path::new(\"/\"), ))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"selected\"))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"selected\"))";
      Check "assert_eq!((text, format), (\"selected\", \
       CopyFormat::PlainText))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"selected\"))";
      Check "assert_eq!( view.finish_copy( &cells, &(1, \
       Ok(CopyStatus::Confirmed)), /*current*/ true";
      Check "assert_eq!(view.has_selection_range(), !clear_selection)" ]

(* src/transcript_view/markdown_copy_tests.rs:505 *)
let literal_punctuation_is_not_reinterpreted_and_selected_breaks_survive () =
  scenario
    [ Setup "for (source, expected_html) in [ (\"&amp;amp;\", \
       \"<p>&amp;amp;</p>\\n\"), (r\"1\\) literal\", \"<p>1) \
       literal</p>\\n\"), (\"foo\\n\\\\=\\\\=\\\\=\", \
       \"<p>foo\\n===</p>\\n\"),";
      Setup "let layout = markdown_layout(source, /*width*/ 80)";
      Setup "let copy = payload(&layout, 0..layout.text().len()).0";
      Check "assert_eq!(crate::clipboard_html::render_markdown(&copy), \
       expected_html)";
      Setup "let layout = markdown_layout(\"first\\n\\nsecond\", \
       /*width*/ 80)";
      Check "assert_eq!(payload(&layout, 5..layout.text().len()).0, \
       \"\\n\\nsecond\")" ]

(* src/transcript_view/markdown_copy_tests.rs:520 *)
let explicit_hard_breaks_survive_only_when_selected () =
  scenario
    [ Setup "let layout = markdown_layout(\"first \\nsecond\", \
       /*width*/ 80)";
      Check "assert_eq!(payload(&layout, 0..5).0, \"first\")";
      Check "assert_eq!(payload(&layout, 0..6).0, \"first \\n\")";
      Check "assert_eq!( \
       crate::clipboard_html::render_markdown(&payload(&layout, \
       0..layout.text().len()).0), \"<p>first<br \
       />\\nsecond</p>\\n\" )" ]

(* src/transcript_view/markdown_copy_tests.rs:531 *)
let task_lists_and_transformed_tables_keep_their_meaning () =
  scenario
    [ Setup "for source in [\"- [x] done\\n- [ ] next\", \"1. [x] \
       done\\n2. [ ] next\"] {";
      Setup "let layout = markdown_layout(source, /*width*/ 80)";
      Act "layout.copy_lines(0..layout.text().len(), \"\", &[], &mut \
       lines)";
      Check "assert_eq!(payload(&layout, 0..layout.text().len()).0, \
       source)";
      Check "assert_eq!( \
       crate::markdown_copy::literal_selection(&lines, \
       \"unused\", /*rectangle_rows*/ None), source )";
      Setup "let layout = markdown_layout( \"Prose\\n\\n| A | B |\\n| - \
       | - |\\n| x | y |\", /*width*/ 80, )";
      Setup "let copied = payload(&layout, 0..layout.text().len()).0";
      Check "assert!(html.contains(\"<table>\"), \"{copied}\\n{html}\")" ]

(* src/transcript_view/markdown_copy_tests.rs:552 *)
let link_entities_are_not_decoded_twice () =
  scenario
    [ Setup "let layout = markdown_layout( \
       \"[label](https://example.com/?x=&amp;amp;)\", /*width*/ \
       80, )";
      Setup "let copy = payload(&layout, 0..5).0";
      Check "assert_eq!( crate::clipboard_html::render_markdown(&copy), \
       \"<p><a \
       href=\\\"https://example.com/?x=&amp;amp;\\\">label</a></p>\\n\" \
       )" ]

(* src/transcript_view/markdown_copy_tests.rs:565 *)
let selected_local_link_keeps_one_visible_destination () =
  scenario
    [ Setup "let layout = markdown_layout(\"Open \
       [**label**](/repo/file.rs).\", /*width*/ 80)";
      Setup "let copied = payload(&layout, 0..layout.text().len()).0";
      Check "assert_eq!(copied, \"Open **label** (repo/file.rs).\")";
      Check "assert_eq!( \
       crate::clipboard_html::render_markdown(&copied), \"<p>Open \
       <strong>label</strong> (repo/file.rs).</p>\\n\" )" ]

(* src/transcript_view/markdown_copy_tests.rs:576 *)
let complete_rules_keep_structure_and_partial_rules_keep_selected_text () =
  scenario
    [ Setup "for (source, partial) in [ \
       (\"Before\\n\\n---\\n\\nAfter\", \"—\"), (\"Before\\n\\n> \
       ---\\n\\nAfter\", \"—\"), ] {";
      Setup "let layout = markdown_layout(source, /*width*/ 80)";
      Setup "let copied = payload(&layout, 0..layout.text().len()).0";
      Act "copies.push(format!( \"{copied}\\n{}\", \
       crate::clipboard_html::render_markdown(&copied) ))";
      Check "assert_eq!(payload(&layout, start..start + \"—\".len()).0, \
       partial)";
      Snapshot "insta::assert_snapshot!(copies.join(\"\\n---\\n\"))" ]

(* src/transcript_view/markdown_copy_tests.rs:595 *)
let table_spillover_keeps_prose_outside_the_literal_table () =
  scenario
    [ Setup "let layout = markdown_layout( \"**Before**\\n\\n| A | B \
       |\\n| --- | --- |\\n| one | two |\\nHTML \
       block:\\n<div>Prose after the table.</div>\\n\\nAfter\", \
       /*width*/ 80,";
      Setup "let copied = payload(&layout, 0..layout.text().len()).0";
      Snapshot "insta::assert_snapshot!(format!( \"{copied}\\n{}\", \
       crate::clipboard_html::render_markdown(&copied) ))" ]

(* src/transcript_view/markdown_copy_tests.rs:608 *)
let partial_prose_keeps_leading_whitespace_outside_code_blocks () =
  scenario
    [ Setup "for source in [ \"prefix suffix\", \"prefix\\tsuffix\", \
       \"**prefix suffix**\", \"> prefix suffix\", ] {";
      Setup "let layout = markdown_layout(source, /*width*/ 80)";
      Setup "let start = layout.text().find(\"prefix\").unwrap() + \
       \"prefix\".len()";
      Act "copies.push(format!(\"{copied}\\n{format:?}\"))";
      Act "copies.push(format!( \"{copied}\\n{}\", \
       crate::clipboard_html::render_markdown(&copied) ))";
      Snapshot "insta::assert_snapshot!(copies.join(\"\\n---\\n\"))" ]

(* src/transcript_view/markdown_copy_tests.rs:632 *)
let nested_tables_keep_their_copy_containers () =
  scenario
    [ Setup "for source in [ \"Before\\n\\n> | A | B |\\n> | --- | --- \
       |\\n> | one | two |\", \"Before\\n\\n- intro\\n\\n | A | B \
       |\\n | --- | --- |\\n | one | two |\", ] {";
      Setup "let layout = markdown_layout(source, /*width*/ 80)";
      Setup "let copied = payload(&layout, 0..layout.text().len()).0";
      Act "copies.push(format!( \"{copied}\\n{}\", \
       crate::clipboard_html::render_markdown(&copied) ))";
      Snapshot "insta::assert_snapshot!(copies.join(\"\\n---\\n\"))" ]

(* src/transcript_view/markdown_copy_tests.rs:649 *)
let selected_hard_breaks_survive_surrounding_blocks () =
  scenario
    [ Setup "let source = \"First paragraph.\\n\\nSecond paragraph with \
       a hard break: \\nnext line.\\n\\n> quoted **words** \\n> \
       next quote line\\n\\nFinal paragraph.\"";
      Setup "let mut stream = \
       crate::streaming::controller::StreamController::new( \
       Some(78), Path::new(\"/\"), \
       crate::history_cell::HistoryRenderMode::Rich, )";
      Act "stream.push(chunk)";
      Act "cells.push(cell.into())";
      Act "cells.push(cell.into())";
      Check "panic!(\"expected rich selection\")";
      Check "assert_eq!(text, \"First paragraph.\\n\\nSecond paragraph \
       with a hard break:\\nnext line.\\n\\n> quoted words\\n> \
       next quote line\\n\\nFinal paragraph.\")";
      Check "assert_eq!( \
       crate::clipboard_html::render_markdown(&source), \
       \"<p>First paragraph.</p>\\n<p>Second paragraph with a \
       hard break:<br />\\nnext ..." ]

(* src/transcript_view/markdown_copy_tests.rs:688 *)
let selected_open_code_fence_keeps_streamed_rows_in_one_block () =
  scenario
    [ Setup "let mut stream = \
       crate::streaming::controller::StreamController::new( \
       /*width*/ Some(78), Path::new(\"/\"), \
       crate::history_cell::HistoryRenderMode::Rich,";
      Setup "for chunk in [\"Prose\\n\\n```rust\\nlet a = 1;\\n\", \
       \"let b = 2;\\n\"] {";
      Act "stream.push(chunk)";
      Act "cells.push(cell.into())";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Check "panic!(\"expected rich selection\")";
      Check "assert_eq!(text, \"Prose\\n\\nlet a = 1;\\nlet b = 2;\")";
      Snapshot "insta::assert_snapshot!(crate::clipboard_html::render_markdown(&source \
       ), @r#\"" ]

(* src/transcript_view/markdown_copy_tests.rs:731 *)
let cross_cell_selection_keeps_boundary_breaks () =
  scenario
    [ Setup "let first = markdown_layout(\"first\", /*width*/ 40)";
      Setup "let second = markdown_layout(\"**second**\", /*width*/ 40)";
      Act "first.copy_lines(left, \"\", &[], &mut lines)";
      Act "second.copy_lines(right, \"\\n\", &[], &mut lines)";
      Check "assert_eq!( crate::markdown_copy::selection(&lines, \
       \"unused\", /*rectangle_rows*/ None).0, expected )";
      Act "first.copy_lines(0..first.text().len(), \"\", &[], &mut \
       lines)";
      Act "rule.copy_lines(0..rule.text().len(), \"\\n\", &[], &mut \
       lines)";
      Check "assert_eq!( \
       crate::clipboard_html::render_markdown(&copied), \
       \"<p>first</p>\\n<hr />\\n\" )" ]

(* src/transcript_view/markdown_copy_tests.rs:755 *)
let adjacent_top_level_code_blocks_keep_blank_lines_and_boundaries () =
  scenario
    [ Setup "let layout = markdown_layout( \
       \"Prose\\n\\n```\\none\\n\\ninside\\n```\\n\\n```\\ntwo\\n```\", \
       /*width*/ 80, )";
      Setup "let copied = payload(&layout, 0..layout.text().len()).0";
      Snapshot "insta::assert_snapshot!(format!( \
       \"Markdown:\\n{copied}\\n\\nHTML:\\n{}\", \
       crate::clipboard_html::render_markdown(&copied) ))" ]

(* src/transcript_view/markdown_copy_tests.rs:768 *)
let adjacent_code_containers_remain_separate () =
  scenario
    [ Setup "for (source, expected_html) in [ ( \"Prose\\n\\n> ```\\n> \
       quoted\\n> ```\\n\\n```\\nunquoted\\n```\", ...";
      Act "( \"Prose\\n\\n- ```\\n one\\n ```\\n- ```\\n two\\n \
       ```\", \
       \"<p>Prose</p>\\n<ul>\\n<li>\\n<pre><code>one\\n</code></pre>\\n</li>\ \
       \n<li>\\n<pre><code>two\\n</code></pre>\\n</li>\\n</ul>\\n\",";
      Setup "let layout = markdown_layout(source, /*width*/ 80)";
      Setup "let copied = payload(&layout, 0..layout.text().len()).0";
      Check "assert_eq!( \
       crate::clipboard_html::render_markdown(&copied), \
       expected_html, \"{copied}\" )" ]

(* src/transcript_view/markdown_copy_tests.rs:794 *)
let selected_list_and_code_containers_keep_their_structure () =
  scenario
    [ Setup "for (source, start, end, expected) in [ ( \"- parent\\n - \
       nested `code`\", \"nested\", \"code\", \"- nested \
       `code`\", ( \"1. first\\n2. **second**\", \"irst\", \
       \"second\",";
      Act "\"1. irst\\n2. **second**\", ( \"10. first\\n\\n second \
       paragraph\\n11. next\", \"first\", \"next\", \"10. \
       first\\n\\n second paragraph\\n11. next\", ( \"1. \
       intro\\n\\n more words\\n2. next\",";
      Setup "let layout = markdown_layout(source, /*width*/ 80)";
      Check "assert_eq!( (copied.as_str(), format), \
       (&layout.text()[start..end], CopyFormat::PlainText) )";
      Check "assert_eq!( \
       crate::clipboard_html::render_markdown(&copied), \
       crate::clipboard_html::render_markdown(expected), \
       \"{copied:?} from {source:?}\" )" ]

(* src/transcript_view/markdown_copy_tests.rs:895 *)
let file_ranges_keep_hidden_destinations_when_copying_markdown () =
  scenario
    [ Act "preferences::set_document_links(preferences::DocumentLinks::Local)";
      Setup "for dest in [\"./src/search.ts#L42-L44\", \
       \"./src/search.ts:42:5-44:10\"] {";
      Setup "let link = format!(\"[src/search.ts:42-44](<{dest}>)\")";
      Setup "for source in [&link, &format!(\"| Location |\\n|---|\\n| \
       {link} |\")] {";
      Setup "for width in [12, 80] {";
      Setup "let (copied, _) = payload(&layout, 0..layout.text().len())";
      Check "assert_eq!(copied.matches(&link).count(), 1, \"{copied}\")";
      Check "assert!(!layout.text().contains(dest))" ]

let all_scenarios =
  [ finish_scan ();
    dot_message ();
    entering_dot_messages_prefers_the_accepted_find_result ();
    accepted_dot_search_moves_focus_between_matching_messages ();
    dot_focus_survives_shrinking_and_scrolling_a_mark_offscreen ();
    dot_beginning_waits_for_the_oldest_page_and_skips_the_room_header ();
    dot_yank_uses_the_focused_message_even_with_unloaded_history ();
    dot_select_link_hint_keeps_message_actions ();
    dot_raw_mode_exposes_markdown_and_whole_copy_strips_controls ();
    retained_dot_search_match_keeps_frame_after_resize ();
    search_match_separates_user_prompts_only_while_visible ();
    partial_find_keeps_context_when_there_is_no_newer_match ();
    find_keeps_context_and_allows_reading_without_losing_the_query ();
    find_reduces_context_to_keep_a_tall_match_visible ();
    selection_pauses_find_and_normalized_navigation_resumes_the_same_query ();
    paging_away_from_a_live_match_does_not_restart_find ();
    reading_without_a_match_searches_from_the_visible_entry_in_each_direction ();
    resizing_a_read_find_result_preserves_relative_navigation ();
    reading_a_find_result_loads_older_context ();
    paging_below_a_live_find_result_resumes_current_output ();
    literal_search_preserves_unicode_source_offsets ();
    scanning_yields_and_finds_a_match_crossing_a_chunk_boundary ();
    short_history_entries_share_a_frame_without_starving_input ();
    replacing_scanned_content_restarts_search_while_reading_another_entry ();
    search_resumes_in_prepended_history_without_rescanning_the_newer_entry ();
    empty_find_keeps_following_new_output_after_a_page_join ();
    empty_find_preserves_reading_inside_a_joined_group ();
    previous_match_continues_through_regrouped_pages_without_revisiting_newer_hits ();
    previous_match_finds_the_prepended_part_of_a_regrouped_entry ();
    enter_preserves_the_initial_scan_and_each_older_page_until_the_first_match ();
    search_scans_a_page_inserted_after_the_retained_session_header ();
    search_resumes_from_the_text_in_a_page_with_a_relocated_image ();
    search_finds_the_first_older_entry_after_replaying_the_session_header ();
    next_previous_highlight_and_cancel_share_the_transcript_position ();
    legacy_search_shortcuts_navigate_in_both_directions_without_wrapping ();
    find_expands_only_the_match_and_preserves_manual_disclosures ();
    find_searches_hidden_live_content_and_collapses_it_when_leaving_the_match ();
    selected_hidden_live_match_keeps_its_revision_without_persisting_expansion ();
    find_reveals_hidden_command_output_and_restores_compact_presentation ();
    search_preserves_both_presentation_positions ();
    failed_history_waits_for_explicit_retry_and_empty_query_cancels_loading ();
    live_scanning_restarts_when_its_source_changes ();
    live_match_stays_displayed_after_commit_and_a_fresh_query_searches_current_content ();
    leaving_a_regrouped_search_match_restarts_from_current_history ();
    refining_a_query_restores_the_reading_position_while_history_loads ();
    bounded_query_paste_keeps_the_suffix_and_whole_graphemes ();
    query_projection_scrolls_the_existing_editor_and_tracks_its_caret ();
    selection_keys_precede_find_and_typing_returns_to_query ();
    selected_markdown_preserves_lists_and_inline_code ();
    markdown_layout ();
    partial_markup_is_balanced_and_preserves_selected_characters ();
    inline_code_selection_copies_only_selected_content ();
    mixed_file_targets_preserve_markdown_escaping ();
    inline_boundaries_preserve_selected_text_and_formatting ();
    lists_keep_nesting_and_paragraphs_without_sibling_spacers ();
    code_only_is_literal_and_mixed_code_has_safe_fences ();
    mixed_plain_output_remains_literal_in_html ();
    reply_rows ();
    reply_answer_distinguishes_whitespace_from_nonprinting_markdown ();
    reply_caption_clips_on_overflow_and_copies_with_its_markdown_answer ();
    full_reply_caption_preserves_links_and_partial_selections ();
    mixed_user_prose_preserves_literal_text_without_code_fences ();
    copied_selection_keeps_its_revision_and_format_across_resize ();
    literal_punctuation_is_not_reinterpreted_and_selected_breaks_survive ();
    explicit_hard_breaks_survive_only_when_selected ();
    task_lists_and_transformed_tables_keep_their_meaning ();
    link_entities_are_not_decoded_twice ();
    selected_local_link_keeps_one_visible_destination ();
    complete_rules_keep_structure_and_partial_rules_keep_selected_text ();
    table_spillover_keeps_prose_outside_the_literal_table ();
    partial_prose_keeps_leading_whitespace_outside_code_blocks ();
    nested_tables_keep_their_copy_containers ();
    selected_hard_breaks_survive_surrounding_blocks ();
    selected_open_code_fence_keeps_streamed_rows_in_one_block ();
    cross_cell_selection_keeps_boundary_breaks ();
    adjacent_top_level_code_blocks_keep_blank_lines_and_boundaries ();
    adjacent_code_containers_remain_separate ();
    selected_list_and_code_containers_keep_their_structure ();
    file_ranges_keep_hidden_destinations_when_copying_markdown () ]
