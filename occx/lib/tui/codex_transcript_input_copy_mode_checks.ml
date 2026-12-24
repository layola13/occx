(* Transcript input and copy-mode checks: body transcription.
   Upstream: src/transcript_view/input_tests.rs 25, src/transcript_view/copy_mode_tests.rs 21 at 52baeae
   (46 declarations), as ordered setup/act/check/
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


(* ---- src/transcript_view/input_tests.rs ---- *)


(* src/transcript_view/input_tests.rs:11 *)
let mouse_scroll_speed_scales_rows_and_accumulates_fractional_movement () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
       vec![Arc::new(PlainHistoryCell::new( (1..=24).map(|row| \
       format!(\"row {row:02}\").into()).collect(), ))]";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 12, \
       /*height*/ 4, )";
      Act "view.mouse_scroll_speed = speed";
      Act "view.render(area, &mut buffer, &cells)";
      Act "view.scroll(&cells, /*rows*/ -8)";
      Act "view.render(area, &mut buffer, &cells)";
      Check "assert_eq!(view.start(&cells), (index, row))";
      Snapshot "insta::assert_snapshot!(frames.join(\"\\n\\n\"))" ]

(* src/transcript_view/input_tests.rs:60 *)
let decimal_mouse_scroll_speeds_preserve_whole_rows () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
       vec![Arc::new(PlainHistoryCell::new( (1..=120) .map(|row| \
       format!(\"row {row:03}\").into()) .collect(), ))]";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 12, \
       /*height*/ 4, )";
      Act "mouse_scroll_speed: speed, ..TranscriptView::default()";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Act "view.scroll(&cells, /*rows*/ -40)";
      Act "view.handle_mouse(mouse(kind, /*column*/ 1, /*row*/ 1), \
       &cells)";
      Check "assert_eq!( view.start(&cells), (index, \
       start_row.saturating_add_signed(rows)) )";
      Check "assert_eq!(view.start(&cells), (index, row))" ]

(* src/transcript_view/input_tests.rs:98 *)
let fractional_mouse_scroll_does_not_pause_following_until_a_row_moves () =
  scenario
    [ Setup "let (mut view, cells) = transcript( \
       \"one\\n\\ntwo\\n\\nthree\\n\\nfour\\n\\nfive\\n\\nsix\", \
       /*width*/ 12, )";
      Act "view.mouse_scroll_speed = 0.5";
      Act "view.handle_mouse( mouse(MouseEventKind::ScrollUp, \
       /*column*/ 4, /*row*/ 1), &cells, )";
      Check "assert!(view.is_following())";
      Act "view.handle_mouse( mouse(MouseEventKind::ScrollUp, \
       /*column*/ 4, /*row*/ 1), &cells, )";
      Check "assert!(!view.is_following())" ]

(* src/transcript_view/input_tests.rs:137 *)
let an_older_page_between_clicks_keeps_the_last_reply_under_the_pointer () =
  scenario
    [ Setup "for (page, prefetch) in [(\"1\\n2\", true), \
       (\"1\\n2\\n3\\n4\\n5\\n6\\n7\\n8\", false)] {";
      Setup "let mut cells = vec![tests::cell(\"Alpha\\nBeta\")]";
      Act "view.scroll(&cells, /*rows*/ -1)";
      Setup "let click = |kind| mouse(kind, /*column*/ 1, /*row*/ 5)";
      Setup "let press = click(MouseEventKind::Down(MouseButton::Left))";
      Act "view.handle_mouse(press, &cells)";
      Check "assert_eq!(view.needs_history(&cells), prefetch)";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"Beta\"))" ]

(* src/transcript_view/input_tests.rs:165 *)
let partial_history_selection_tracks_the_painted_rows () =
  scenario
    [ Setup "for (height, resized) in [(2, 3), (6, 7), (6, 5), (6, 0)] \
       {";
      Setup "let mut cells = vec![tests::cell(\"First\\nSecond\")]";
      Act "view.copy_on_select = true";
      Check "assert!(view.handle_mouse(event, &cells).is_none())";
      Act "cells.push(tests::cell(\"Arriving\"))";
      Check "assert!(pressed.content.starts_with(&frame.content))";
      Check "assert_eq!(tests::chat(&mut view, &cells, resized), \
       selected)";
      Check "assert!(matches!(action, Some(ViewAction::CopyOnSelect(s)) \
       if s == \"First\"))" ]

(* src/transcript_view/input_tests.rs:196 *)
let partial_history_multiline_drag_survives_height_changes () =
  scenario
    [ Setup "let cells = \
       vec![tests::cell(\"First\\nSecond\\nThird\\nFourth\")]";
      Setup "let (mut view, _) = tests::partial_chat(&cells, /*rows*/ \
       8)";
      Act "view.copy_on_select = true";
      Act "view.handle_mouse(mouse(down, /*column*/ 0, /*row*/ 4), \
       &cells)";
      Setup "let drag = MouseEventKind::Drag(MouseButton::Left)";
      Setup "let mut event = mouse(drag, /*column*/ 6, /*row*/ 5)";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"First\\nSecond\"))";
      Check "assert!(matches!(action, Some(ViewAction::CopyOnSelect(s)) \
       if s == \"First\\nSecond\"))" ]

(* src/transcript_view/input_tests.rs:215 *)
let partial_history_selection_includes_pages_loaded_before_and_after_press () =
  scenario
    [ Setup "for rows in [2, 6] {";
      Setup "let mut cells = vec![tests::cell(\"Recent\")]";
      Act "cells.insert(/*index*/ 0, tests::cell(\"Middle\"))";
      Act "view.history_page_loaded(&cells, 0..1, /*inserted_images*/ \
       None)";
      Act "view.handle_mouse(mouse(down, /*column*/ 6, rows - 1), \
       &cells)";
      Act "cells.insert(/*index*/ 0, tests::cell(\"Oldest\"))";
      Act "view.history_page_loaded(&cells, 0..1, /*inserted_images*/ \
       None)";
      Check "assert_eq!(copied.as_deref(), \
       Some(\"Oldest\\nMiddle\\nRecent\"))" ]

(* src/transcript_view/input_tests.rs:238 *)
let hover_links_match_wrapped_click_targets_and_refresh_after_scrolling () =
  scenario
    [ Setup "let (mut view, cells) = transcript( \"before [wide 界 \
       wrapped label](https://example.com) \
       after\\n\\nplain\\n\\nmore\\n\\nlast\", /*width*/ 12, )";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Check "assert!(!targets.is_empty())";
      Check "assert!(targets.iter().any(|(_, row, _)| *row != \
       targets[0].1))";
      Check "assert_eq!(hovered, linked_cells)";
      Check "Some(ViewAction::OpenLink(url)) => Some(url), _ => None, \
       assert_eq!(actual.as_ref(), Some(url))";
      Check "assert_eq!(view.link_at(area.x - 1, area.y), None)";
      Check "assert_eq!(view.link_at(area.right(), area.y), None)" ]

(* src/transcript_view/input_tests.rs:292 *)
let hovering_a_streamed_link_after_resize_includes_already_emitted_rows () =
  scenario
    [ Act "preferences::set_document_links(preferences::DocumentLinks::Local)";
      Setup "let mut stream = \
       crate::streaming::controller::StreamController::new( \
       /*width*/ Some(12), std::path::Path::new(\"/\"), \
       HistoryRenderMode::Rich, )";
      Act "stream.push(\"[x][id]\\n\\n[first part second \
       part](./guide.md)\\n\\n[again](./guide.md)\\n\")";
      Act "stream.push(\"\\n[id]: ./guide.md\\n\")";
      Act "stream.set_width(Some(13))";
      Setup "let buf = tests::render(&mut view, &cells, /*width*/ 15, \
       /*height*/ 8)";
      Check "assert_eq!(areas, hover(\"f\"))";
      Snapshot "insta::assert_snapshot!(highlighted, @\"first partsecond \
       part\")" ]

(* src/transcript_view/input_tests.rs:331 *)
let hovering_a_wrapped_link_only_highlights_that_occurrence () =
  scenario
    [ Setup "let url = \"https://example.com/docs\"";
      Setup "let label = format!(\"[first **link** wraps over two \
       rows]({url})\")";
      Setup "for text in [ format!(\"{url}\\n\\n{url}\"), \
       format!(\"שלום {url} סוף\\n\\nשלום {url} סוף\"), \
       format!(\"{label}\\n\\n{label}\"), format!(\"| URL |\\n| \
       --- |\\n| {url} |\\n| {url} |\"),";
      Setup "let (mut view, cells) = transcript(&text, /*width*/ 20)";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Check "assert!(first[0].y < first.last().unwrap().y)";
      Check "assert!(second[0].y < second.last().unwrap().y)";
      Check "assert_eq!(hovered, links)" ]

(* src/transcript_view/input_tests.rs:364 *)
let highlighted_text () =
  scenario
    [ Setup "let render = || view.render(view.area, &mut buf, cells)";
      Act "text.push_str(cell.symbol())";
      Act "text.push_str(&format!(\"[{}]\", cell.symbol()))" ]

(* src/transcript_view/input_tests.rs:381 *)
let select_cursor_stands_out_on_only_the_current_wrapped_link () =
  scenario
    [ Setup "let url = \"https://example.com/notes\"";
      Setup "let (mut view, cells) = transcript(&format!(\"See \
       {url}\\n\\n{url}\"), /*width*/ 16)";
      Check "assert!(view.begin_select_mode(&cells))";
      Act "view.handle_key(key.into(), &cells)";
      Act "frames.push(highlighted_text(&mut view, &cells))";
      Snapshot "insta::assert_snapshot!(frames.join(\" | \"), \
       @\"https://exampl[e].com/notes | \
       https://example[.]com/notes | h[t]tps://example.com/notes \
       | t | ..." ]

(* src/transcript_view/input_tests.rs:396 *)
let select_enter_opens_the_keyboard_cursor_link_unless_text_is_marked () =
  scenario
    [ Setup "let (mut view, cells) = transcript( \
       \"[first](https://example.com/one) [wide 界 wrapped \
       label](https://example.com/two)\", /*width*/ 14, )";
      Check "assert!(view.begin_select_mode(&cells))";
      Act "view.handle_key(KeyCode::Char('g').into(), &cells)";
      Act "view.handle_key(KeyCode::Char('e').into(), &cells)";
      Snapshot "insta::assert_snapshot!(footer.text.to_string(), @\"enter \
       open link · q close\")";
      Check "assert!(matches!( view.handle_key(KeyCode::Enter.into(), \
       &cells), Some(ViewAction::OpenLink(url)) if url == \
       \"https://example.com/one\" ))";
      Check "assert!(view.is_select_mode())";
      Check "assert!(matches!( view.handle_key(KeyCode::Enter.into(), \
       &cells), Some(ViewAction::CopyAndFollow(text)) if text == \
       \"t\" ))" ]

(* src/transcript_view/input_tests.rs:430 *)
let agent_activity_underlines_the_full_wrapped_label () =
  scenario
    [ Act "id: \"spawn\".into(), kind: SubAgentActivityKind::Started, \
       agent_thread_id: \
       codex_protocol::ThreadId::new().to_string(), agent_path: \
       ...";
      Act "model: None, reasoning_effort: None, }, ) .expect(\"agent \
       activity\")";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 22, \
       /*height*/ 5, )";
      Act "view.render(area, &mut buffer, &cells)";
      Snapshot "insta::assert_snapshot!(picture)";
      Check "assert!(view.begin_select_mode(&cells))";
      Snapshot "insta::assert_snapshot!(highlighted_text(&mut view, \
       &cells), \
       @\"`/root/reviewer/verify_the_sidebar_lay[o]ut`\")" ]

(* src/transcript_view/input_tests.rs:481 *)
let terminal_file_links_resolve_visible_document_labels_without_reading_files () =
  scenario
    [ Act "use crate::custom_terminal::osc8_hyperlink_parts";
      Act "preferences::set_document_links(preferences::DocumentLinks::Local)";
      Act "view.render(view.area, &mut buf, &cells)";
      Check "assert_eq!( \
       crate::terminal_hyperlinks::strip_osc8(&tests::text(&buf)), \
       original )";
      Act "label.push_str(symbol)";
      Act "links.push((symbol.to_string(), url))";
      Snapshot "insta::assert_snapshot!(summary, @\"";
      Check "assert_eq!(first, \
       Some((\"file://build-host/Draft%20%231.html\", \"R\")))" ]

(* src/transcript_view/input_tests.rs:546 *)
let transcript_file_clicks_use_the_target_and_keep_source_locations_in_the_reader () =
  scenario
    [ Act "preferences::set_document_links(preferences::DocumentLinks::Local)";
      Setup "let (mut view, cells) = transcript( \
       \"[README.md](./Q4%20Report.HTM) [Source](./index.html#L3) \
       [Code](lib.rs) \\";
      Act "view.render(view.area, &mut Buffer::empty(view.area), \
       &cells)";
      Act "view.handle_mouse( \
       mouse(MouseEventKind::Down(MouseButton::Left), area.x, \
       area.y), &cells, )";
      Setup "let Some(ViewAction::OpenDocument(link)) = \
       view.handle_mouse( \
       mouse(MouseEventKind::Up(MouseButton::Left), area.x, \
       area.y), &cells, ) else {";
      Check "panic!(\"expected a document at {area:?}\")";
      Act "line.push_str(&format!(\" ({} without graphics)\", \
       destination(false)))";
      Snapshot "insta::assert_snapshot!(actions.join(\"\\n\"), @\" ./Q4 \
       Report.HTM → OpenBrowser ./index.html → Sidebar" ]

(* src/transcript_view/input_tests.rs:608 *)
let workspace_file_links_show_the_title_with_subtle_hover_and_open_the_same_location () =
  scenario
    [ Act "preferences::set_document_links(preferences::DocumentLinks::Local)";
      Setup "let (mut view, cells) = transcript( \
       \"[Guide](./guide.md#L3C2) and [](./guide.md#L3C2)\", \
       /*width*/ 32, )";
      Check "assert_eq!( targets, vec![ (\"Guide\".to_string(), \
       \"./guide.md\"), (\"./guide.md:3:2\".to_string(), \
       \"./guide.md\") )";
      Check "panic!(\"{name} click should open a document\")";
      Check "assert_eq!( link, FileLink {";
      Snapshot "insta::assert_snapshot!(observations.join(\"\\n\"), @\"";
      Check "assert!(view.begin_select_mode(&cells))";
      Snapshot "insta::assert_snapshot!(highlighted_text(&mut view, \
       &cells), @\"[G]uide\")" ]

(* src/transcript_view/input_tests.rs:689 *)
let shift_click_extends_a_double_clicked_word_in_both_directions () =
  scenario
    [ Setup "let (mut view, cells) = transcript(\"alpha beta gamma\", \
       /*width*/ 24)";
      Setup "for _ in 0..2 {";
      Act "if let Some((at, ..)) = &mut view.last_click {";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"beta\"))";
      Check "assert!(matches!(action, Some(ViewAction::Changed)))";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(expected))";
      Check "assert_eq!(view.selected_text(&cells), None)";
      Snapshot "insta::assert_snapshot!(frames.join(\"\\n\\n\"))" ]

(* src/transcript_view/input_tests.rs:738 *)
let shift_click_preserves_selection_units_and_allows_dragging () =
  scenario
    [ Setup "for (clicks, expected) in [(1, \"beta gam\"), (3, \"alpha \
       beta gamma\")] {";
      Setup "let (mut view, cells) = transcript(\"alpha beta gamma\", \
       /*width*/ 24)";
      Act "view.begin_selection(&cells, /*column*/ 10, /*row*/ 1, \
       clicks)";
      Act "view.handle_mouse( mouse( \
       MouseEventKind::Drag(MouseButton::Left), /*column*/ 14, \
       /*row*/ 1, &cells, )";
      Act "view.handle_mouse( mouse( \
       MouseEventKind::Up(MouseButton::Left), /*column*/ 14, \
       /*row*/ 1, &cells, )";
      Act "view.handle_mouse( MouseEvent {";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(expected))" ]

(* src/transcript_view/input_tests.rs:781 *)
let ordinary_click_opens_bare_and_markdown_links_on_release () =
  scenario
    [ Setup "for (markdown, destination) in [ \
       (\"https://example.com/docs\", \
       \"https://example.com/docs\"), ( \
       \"[docs](https://example.com/docs)\", \
       \"https://example.com/docs\",";
      Act "( \"[other \
       thread](codex://threads/019e60fc-0518-7c21-9596-980fe97225ba)\", \
       \"codex://threads/019e60fc-0518-7c21-9596-980fe97225ba\", \
       ] {";
      Check "assert!(matches!( view.handle_mouse(down, &cells), \
       Some(ViewAction::Changed) ))";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Setup "let Some(ViewAction::OpenLink(url)) = \
       view.handle_mouse(up, &cells) else {";
      Check "panic!(\"click should open {markdown}\")";
      Check "assert_eq!( ( url.as_str(), view.selected_text(&cells), \
       view.is_following()";
      Check "assert!(view.handle_mouse(up, &cells).is_none())" ]

(* src/transcript_view/input_tests.rs:828 *)
let selection_mouse_does_not_open_links () =
  scenario
    [ Setup "let (mut view, cells) = \
       transcript(\"[docs](https://example.com/docs)\", /*width*/ \
       60)";
      Act "modifiers, ..mouse( \
       MouseEventKind::Down(MouseButton::Left), /*column*/ 4, \
       /*row*/ 1, )";
      Check "assert!(matches!( view.handle_selection_mouse(down, \
       &cells, /*patch_approval*/ None), \
       Some(ViewAction::Changed) ))";
      Act "view.render(area, &mut Buffer::empty(area), &cells)";
      Check "assert!(matches!( view.handle_selection_mouse( MouseEvent \
       {";
      Check "assert_eq!(view.selected_text(&cells), None)" ]

(* src/transcript_view/input_tests.rs:861 *)
let dragging_a_link_selects_text_and_never_opens_it () =
  scenario
    [ Setup "let (mut view, cells) = transcript( \
       \"[documentation](https://example.com/docs)\", /*width*/ \
       60, )";
      Act "view.handle_mouse( mouse( \
       MouseEventKind::Down(MouseButton::Left), /*column*/ 4, \
       /*row*/ 1, &cells, )";
      Act "view.handle_mouse( mouse( \
       MouseEventKind::Drag(MouseButton::Left), /*column*/ 7, \
       /*row*/ 1, &cells, )";
      Check "assert_eq!(view.selected_text(&cells).as_deref(), \
       Some(\"doc\"))";
      Setup "let column = if return_to_origin { 4 } else { 7 }";
      Setup "let action = view.handle_mouse( mouse( \
       MouseEventKind::Up(MouseButton::Left), column, /*row*/ 1, \
       &cells, )";
      Check "assert!(matches!(action, Some(ViewAction::Changed)))";
      Check "assert_eq!( view.selected_text(&cells).as_deref(), \
       (!return_to_origin).then_some(\"doc\") )" ]

(* src/transcript_view/input_tests.rs:902 *)
let scrolling_or_releasing_elsewhere_cancels_link_activation () =
  scenario
    [ Setup "for interruption in [ mouse(MouseEventKind::ScrollUp, \
       /*column*/ 4, /*row*/ 1), mouse( \
       MouseEventKind::ScrollDown, /*column*/ 4, /*row*/ 1, \
       mouse( ...";
      Act "/*column*/ 5, /*row*/ 1, mouse( \
       MouseEventKind::Up(MouseButton::Left), /*column*/ 0, \
       /*row*/ 0, ] {";
      Setup "let (mut view, cells) = \
       transcript(\"[docs](https://example.com/docs)\", /*width*/ \
       60)";
      Act "view.handle_mouse( mouse( \
       MouseEventKind::Down(MouseButton::Left), /*column*/ 4, \
       /*row*/ 1, &cells, )";
      Check "assert!(!matches!( view.handle_mouse(interruption, \
       &cells), Some(ViewAction::OpenLink(_)) ))";
      Check "assert!(!matches!( view.handle_mouse( mouse( \
       MouseEventKind::Up(MouseButton::Left), /*column*/ 4, \
       /*row*/ 1" ]

(* src/transcript_view/input_tests.rs:949 *)
let modified_clicks_still_open_immediately () =
  scenario
    [ Setup "let (mut view, cells) = \
       transcript(\"[docs](https://example.com/docs)\", /*width*/ \
       60)";
      Act "modifiers, ..mouse( \
       MouseEventKind::Down(MouseButton::Left), /*column*/ 4, \
       /*row*/ 1, )";
      Setup "let Some(ViewAction::OpenLink(url)) = \
       view.handle_mouse(event, &cells) else {";
      Check "panic!(\"modified click should open link\")";
      Check "assert_eq!(url, \"https://example.com/docs\")";
      Check "assert!(view.selection.is_none())" ]

(* src/transcript_view/input_tests.rs:969 *)
let file_ranges_open_from_wrapped_prose_and_table_fragments () =
  scenario
    [ Act "preferences::set_document_links(preferences::DocumentLinks::Local)";
      Setup "let left = \"src/app/(auth)/search_results.tsx:42-44\"";
      Check "assert_eq!(selected, Some(index))";
      Check "assert_eq!(view.document_link(&cells, index).as_ref(), \
       Some(&link))";
      Check "assert_eq!(focused, hit, \"focus at {x},{y} for {path} at \
       width {width}\")";
      Check "assert!(matches!(view.handle_mouse(release, &cells), \
       Some(ViewAction::OpenDocument(file)) if file == expected))";
      Check "assert!(hit_rows[index].len() >= 2, \"expected wrapped \
       {path}\")";
      Check "assert_eq!(selected, Some(index))" ]

(* ---- src/transcript_view/copy_mode_tests.rs ---- *)


(* src/transcript_view/copy_mode_tests.rs:28 *)
let navigate_copy_resize_and_exit () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = vec![ \
       Arc::new(AgentMarkdownCell::new( \"Old \
       answer\\n\\n```\\nold code\\n```\".into(), \
       Path::new(\"/\"), )), ...";
      Act "\"User text\\n\\n> user quote\\n\\n```\\nuser \
       code\\n```\".into(), Vec::new(), Vec::new(), Vec::new(), \
       )), Arc::new(crate::history_cell::new_proposed_plan( \
       \"Latest ...";
      Check "assert_eq!( payload(&mut view, &cells), \"Latest \
       **plan**\\n\\n> assistant quote\\n\\n```rust\\nassistant \
       code\\n```\" )";
      Check "assert_eq!(payload(&mut view, &cells), expected)";
      Check "assert!( buffer .content .iter() .any(|cell| \
       cell.modifier.contains(ratatui::style::Modifier::REVERSED)) \
       )";
      Snapshot "insta::assert_snapshot!(text(&buffer), @\"";
      Snapshot "insta::assert_snapshot!( \
       view.footer_with_navigation(/*width*/ 50, \
       crate::motion::MotionMode::Reduced, \"\") .unwrap() .text \
       .to_string(), @\"";
      Check "assert_eq!(payload(&mut view, &cells), \"assistant \
       code\\n\")" ]

(* src/transcript_view/copy_mode_tests.rs:131 *)
let copy_reveals_offscreen_block_with_context () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
       vec![Arc::new(AgentMarkdownCell::new( \
       format!(\"{}\\n```sh\\nlast code\\n```\", \
       \"line\\n\".repeat(/*n*/ 20)), Path::new(\"/\"),";
      Act "render(&mut view, &cells, /*width*/ 50, /*height*/ 5)";
      Act "view.scroll(&cells, /*rows*/ -5)";
      Act "render(&mut view, &cells, /*width*/ 50, /*height*/ 5)";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Act "render(&mut view, &cells, /*width*/ 50, /*height*/ 5)";
      Act "view.move_copy_target(&cells, KeyCode::Up)";
      Snapshot "insta::assert_snapshot!(text(&after), @\"" ]

(* src/transcript_view/copy_mode_tests.rs:153 *)
let user_messages_support_vim_navigation_without_an_assistant_response () =
  scenario
    [ Setup "let messages = [\"First **user** message\", \"\\nPlain \
       prompt with wrapping\\n\\n\"]";
      Act "render(&mut view, &cells, /*width*/ 50, /*height*/ 8)";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Check "assert_eq!(payload(&mut view, &cells), messages[1])";
      Act "view.handle_key(KeyEvent::new(code, modifiers), &cells)";
      Act "render(&mut view, &cells, /*width*/ 18, /*height*/ 8)";
      Check "assert_eq!(payload(&mut view, &cells), expected)";
      Snapshot "insta::assert_snapshot!( \
       view.footer_with_navigation(/*width*/ 60, \
       crate::motion::MotionMode::Reduced, \"\") \
       .unwrap().text.to_string(), @\"" ]

(* src/transcript_view/copy_mode_tests.rs:192 *)
let marker_only_prompt_is_a_copy_target () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = vec![ \
       Arc::new(crate::history_cell::new_user_prompt( \
       \"8.\".into(), Vec::new(), Vec::new(), Vec::new(), )), ...";
      Act "render(&mut view, &cells, /*width*/ 50, /*height*/ 8)";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Act "view.handle_key(KeyEvent::new(KeyCode::Up, \
       KeyModifiers::NONE), &cells)";
      Snapshot "insta::assert_snapshot!( \
       view.footer_with_navigation(/*width*/ 50, \
       crate::motion::MotionMode::Reduced, \"\") \
       .unwrap().text.to_string(), @\"";
      Act "↑/↓/j/k select · g/G ends · enter copy · esc close";
      Check "panic!(\"expected a copy action\")";
      Check "assert_eq!(text, \"8.\")" ]

(* src/transcript_view/copy_mode_tests.rs:231 *)
let copy_highlight_fills_a_block_across_blank_and_wrapped_rows () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
       vec![Arc::new(AgentMarkdownCell::new( \
       \"Before\\n\\n```text\\nlonger \
       line\\n\\nx\\n```\\n\\nAfter\".into(), Path::new(\"/\"),";
      Act "render(&mut view, &cells, /*width*/ 16, /*height*/ 12)";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Act "view.move_copy_target(&cells, KeyCode::Up)";
      Setup "let mut snapshots = Vec::new()";
      Act "snapshots.push(rows.join(\"\\n\"))";
      Check "assert_eq!(payload(&mut view, &cells), \"longer \
       line\\n\\nx\\n\")";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n---\\n\"))" ]

(* src/transcript_view/copy_mode_tests.rs:269 *)
let whole_user_turn_highlight_includes_bottom_padding () =
  scenario
    [ Setup "let selected = ratatui::buffer::Cell::default() \
       .set_style(crate::style::selection_style()) .style()";
      Setup "let mut snapshots = Vec::new()";
      Act "render(&mut view, &cells, width, height)";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Setup "let buffer = render(&mut view, &cells, width, height)";
      Act "snapshots.push(rows.join(\"\\n\"))";
      Check "assert_eq!(payload(&mut view, &cells), message)";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n---\\n\"))" ]

(* src/transcript_view/copy_mode_tests.rs:309 *)
let rendered_mermaid_copies_source () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
       vec![Arc::new(AgentMarkdownCell::new( \"```mermaid\\ngraph \
       LR\\nA --> B\\n```\".into(), Path::new(\"/\"), ))]";
      Setup "let buffer = render(&mut view, &cells, /*width*/ 50, \
       /*height*/ 8)";
      Check "assert!(!text(&buffer).contains(\"graph LR\"))";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Act "view.move_copy_target(&cells, KeyCode::Up)";
      Check "assert_eq!(payload(&mut view, &cells), \"graph LR\\nA --> \
       B\\n\")" ]

(* src/transcript_view/copy_mode_tests.rs:323 *)
let copy_source_survives_raw_rich_rendering_and_whitespace_normalization () =
  scenario
    [ Setup "let source = \"Before\\r\\n\\r\\n echo \
       x\\r\\n\\r\\n```sh\\r\\necho x \\r\\n \
       \\r\\n```\\r\\n\\r\\n> **quote**\\r\\n\"";
      Setup "let displayed = \
       crate::git_action_directives::parse_assistant_markdown(source, \
       Path::new(\"/\")) .visible_markdown";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = vec![Arc::new( \
       AgentMarkdownCell::new(displayed.clone(), \
       Path::new(\"/\")) .with_copy_source(Some(source.into())),";
      Act "view.set_presentation(/*detailed*/ false, mode)";
      Act "render(&mut view, &cells, /*width*/ 50, /*height*/ 20)";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Check "assert_eq!(payload(&mut view, &cells), \
       \"**quote**\\r\\n\")";
      Check "assert_eq!(payload(&mut view, &cells), \"echo x \\r\\n \
       \\r\\n\")" ]

(* src/transcript_view/copy_mode_tests.rs:348 *)
let copy_completion_keeps_payload_count_and_follow_intent () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
       vec![Arc::new(AgentMarkdownCell::new( \"**bold**\".into(), \
       Path::new(\"/\"), ))]";
      Setup "for result in [CopyStatus::Confirmed, \
       CopyStatus::Pending(7)] {";
      Act "render(&mut view, &cells, /*width*/ 40, /*height*/ 5)";
      Check "assert_eq!(view.copy_feedback.as_ref().unwrap().characters, \
       8)";
      Check "assert_eq!( view.finish_copy( &cells, &(7, \
       Ok(CopyStatus::Confirmed)), /*current*/ true";
      Check "assert!(view.is_following())";
      Snapshot "insta::assert_snapshot!(text(&buffer).trim(), @\"Copied 8 \
       chars to host clipboard\")";
      Check "assert_eq!(view.copy_feedback.as_ref().unwrap().characters, \
       8)" ]

(* src/transcript_view/copy_mode_tests.rs:396 *)
let find_and_shift_click_release_copy_payload () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
       vec![Arc::new(AgentMarkdownCell::new( \"**bold** \
       needle\".into(), Path::new(\"/\"), ))]";
      Act "view.set_presentation(detailed, \
       crate::history_cell::HistoryRenderMode::Rich)";
      Act "render(&mut view, &cells, /*width*/ 40, /*height*/ 5)";
      Check "assert!(view.copy_mode.is_none())";
      Check "assert!(view.paste_search(\"needle\"))";
      Check "assert!( view.footer_with_navigation(/*width*/ 80, \
       crate::motion::MotionMode::Reduced, \"\") .unwrap() .text \
       .to_string() .contains(\"needle\") )";
      Check "assert!(view.copy_mode.is_none())";
      Check "assert_eq!(payload(&mut view, &cells), \"bold\")" ]

(* src/transcript_view/copy_mode_tests.rs:434 *)
let empty_copy_releases_input_guard () =
  scenario
    [ Setup "let guard = \
       Arc::new(crate::copy_input_guard::CopyInputGuard( \
       crate::app_event_sender::AppEventSender::new(tx), ))";
      Check "assert!(!view.begin_copy_mode(&[], Some(guard)))";
      Check "assert!(weak.upgrade().is_none())";
      Check "assert!(matches!( rx.try_recv(), \
       Ok(crate::app_event::AppEvent::TranscriptCopyClosed) ))" ]

(* src/transcript_view/copy_mode_tests.rs:450 *)
let copy_input_guard_is_released_on_all_selector_exits () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
       vec![Arc::new(AgentMarkdownCell::new( \"response\".into(), \
       Path::new(\"/\"), ))]";
      Setup "for exit in [\"escape\", \"find\", \"mouse\", \
       \"confirmed\", \"presentation\"] {";
      Setup "let guard = \
       Arc::new(crate::copy_input_guard::CopyInputGuard( \
       crate::app_event_sender::AppEventSender::new(tx), ))";
      Act "render(&mut view, &cells, /*width*/ 40, /*height*/ 5)";
      Act "view.begin_copy_mode(&cells, Some(guard))";
      Check "assert!(weak.upgrade().is_some())";
      Check "assert!(weak.upgrade().is_none(), \"{exit}\")";
      Check "assert!(matches!( rx.try_recv(), \
       Ok(crate::app_event::AppEvent::TranscriptCopyClosed) ))" ]

(* src/transcript_view/copy_mode_tests.rs:497 *)
let user_code_blocks_preserve_original_line_endings () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
       vec![Arc::new(crate::history_cell::new_user_prompt( \
       \"```sh\\r\\necho user \\r\\n```\\r\\n\".into(), \
       Vec::new(), Vec::new(),";
      Act "view.set_presentation(detailed, mode)";
      Act "render(&mut view, &cells, /*width*/ 40, /*height*/ 10)";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Check "assert_eq!( payload(&mut view, &cells), \"echo user \
       \\r\\n\", \"{detailed} {mode:?}\" )" ]

(* src/transcript_view/copy_mode_tests.rs:522 *)
let copying_a_disabled_fenced_table_uses_the_original_body () =
  scenario
    [ Setup "let body = \"| Name | Value |\\r\\n|---|---|\\r\\n| alpha \
       | beta | \\r\\n\"";
      Setup "let buffer = render(&mut view, &cells, /*width*/ 50, \
       /*height*/ 18)";
      Check "assert!(text(&buffer).contains(\"```md\"))";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Check "assert_eq!(payload(&mut view, &cells), \"echo \
       done\\r\\n\")";
      Check "assert_eq!(payload(&mut view, &cells), body)";
      Check "assert_eq!(payload(&mut view, &cells), bare)";
      Check "assert_eq!(payload(&mut view, &cells), \
       message.replace('\\r', \"\"))" ]

(* src/transcript_view/copy_mode_tests.rs:555 *)
let copying_the_whole_typed_prompt_preserves_markdown_source () =
  scenario
    [ Setup "let message = \"**Try this**\\n\\n> Quoted \
       *text*\\n\\n```sh\\nprintf 'hello' \\n```\\n\"";
      Act "render(&mut view, &cells, /*width*/ 40, /*height*/ 10)";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Check "assert_eq!(payload(&mut view, &cells), \"printf 'hello' \
       \\n\")";
      Act "view.move_copy_target(&cells, KeyCode::Up)";
      Check "assert_eq!(payload(&mut view, &cells), \"> Quoted \
       *text*\\n\")";
      Act "view.move_copy_target(&cells, KeyCode::Up)";
      Check "assert_eq!(payload(&mut view, &cells), message)" ]

(* src/transcript_view/copy_mode_tests.rs:574 *)
let latest_partial_response_owns_its_payload () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = vec![ \
       Arc::new(AgentMarkdownCell::new( \"Previous completed \
       answer\".into(), Path::new(\"/\"), )), \
       Arc::new(AgentMarkdownCell::new(";
      Act "\"Interrupted **partial** answer\".into(), \
       Path::new(\"/\"), )),";
      Act "render(&mut view, &cells, /*width*/ 60, /*height*/ 12)";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Check "assert_eq!(payload(&mut view, &cells), \"Interrupted \
       **partial** answer\")" ]

(* src/transcript_view/copy_mode_tests.rs:592 *)
let source_targets_survive_quotes_lists_and_rendered_tables () =
  scenario
    [ Setup "for (source, expected) in [ ( \"> ```sh\\n> echo first\\n> \
       ```\\n\\n> later **prose**\\n\", vec![ \"later \
       **prose**\\n\", \"echo first\\n\", \"```sh\\necho \
       first\\n```\\n\",";
      Act "], ( \"- ```mermaid\\n graph LR\\n A --> B\\n ```\\n\", \
       vec![\"graph LR\\nA --> B\\n\"], ( \"> first \
       ::git-push{cwd=\\\"/repo\\\"}\\r\\n\\r\\n> second\\r\\n\", \
       vec![\"first \\r\\n\", ...";
      Act "view.set_presentation(/*detailed*/ false, mode)";
      Act "render(&mut view, &cells, /*width*/ 60, /*height*/ 20)";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Act "view.move_copy_target(&cells, KeyCode::Up)";
      Act "actual.push(payload(&mut view, &cells))";
      Check "assert_eq!(actual, expected, \"{mode:?}: {source}\")" ]

(* src/transcript_view/copy_mode_tests.rs:645 *)
let rendered_fenced_table_has_a_block_highlight () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
       vec![Arc::new(AgentMarkdownCell::new( \
       \"Before\\n\\n```md\\n| A | B |\\n| --- | --- |\\n| x | y \
       |\\n```\\n\\nAfter\".into(),";
      Act "Path::new(\"/\"), ))]";
      Act "render(&mut view, &cells, /*width*/ 30, /*height*/ 10)";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Act "view.move_copy_target(&cells, KeyCode::Up)";
      Setup "let buffer = render(&mut view, &cells, /*width*/ 30, \
       /*height*/ 10)";
      Setup "let style = ratatui::buffer::Cell::default() \
       .set_style(crate::style::selection_style()) .style()";
      Snapshot "insta::assert_snapshot!(rows)" ]

(* src/transcript_view/copy_mode_tests.rs:681 *)
let copy_navigation_leaves_context_and_preserves_the_center_band () =
  scenario
    [ Setup "let context = (0..12) .map(|i| format!(\"Context \
       {i}\\n\\n\")) .collect::<String>()";
      Setup "let source = format!( \"{context}```sh\\nfirst \
       target\\n```\\n\\n{context}```sh\\nsecond \
       target\\n```\\n\\n{context}\" )";
      Act "render(&mut view, &cells, /*width*/ 50, /*height*/ 16)";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Act "view.move_copy_target(&cells, key)";
      Check "assert_eq!(selected_rows, vec![expected_row])";
      Check "assert_eq!( text(&render( &mut view, &cells, /*width*/ 50, \
       /*height*/ 16 )), before )";
      Snapshot "insta::assert_snapshot!(text(&buffer))" ]

(* src/transcript_view/copy_mode_tests.rs:725 *)
let copy_resize_keeps_whole_user_padding_inside_context () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = vec![ \
       user(\"Earlier prompt\"), Arc::new(AgentMarkdownCell::new( \
       \"Earlier context\\n\\n\".repeat(12), Path::new(\"/\"),";
      Act ")), user(\"One\\nTwo\\nThree\\nFour\\nFive\\nSix\"), \
       Arc::new(AgentMarkdownCell::new( \"Later \
       context\\n\\n\".repeat(12), Path::new(\"/\"), )),";
      Act "render(&mut view, &cells, /*width*/ 50, /*height*/ 20)";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Act "view.select_copy_range(&cells, /*index*/ 2, 0..len)";
      Check "assert!(!rows.is_empty())";
      Check "assert!( rows[0] > 0 && *rows.last().unwrap() < 9, \
       \"selected rows: {rows:?}\" )";
      Snapshot "insta::assert_snapshot!(text(&buffer))" ]

(* src/transcript_view/copy_mode_tests.rs:776 *)
let copy_navigation_keeps_bottom_context_when_prompt_header_appears () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = vec![ \
       Arc::new(crate::history_cell::new_user_prompt( \"First \
       prompt\".into(), Vec::new(), Vec::new(), Vec::new(),";
      Act ")), Arc::new(AgentMarkdownCell::new( format!( \
       \"{}\\n```sh\\necho target\\n```\\n\\nLater context\", \
       \"Earlier context\\n\\n\".repeat(/*n*/ 12)";
      Act "render(&mut view, &cells, /*width*/ 50, /*height*/ 7)";
      Act "view.begin_copy_mode(&cells, /*guard*/ None)";
      Act "view.move_copy_target(&cells, KeyCode::Home)";
      Act "render(&mut view, &cells, /*width*/ 50, /*height*/ 7)";
      Check "assert_eq!( rows.lines().position(|line| \
       line.contains(\"echo target\")), Some(5) )";
      Check "assert_eq!( text(&render( &mut view, &cells, /*width*/ 50, \
       /*height*/ 7 )), rows )" ]

let all_scenarios =
  [ mouse_scroll_speed_scales_rows_and_accumulates_fractional_movement ();
    decimal_mouse_scroll_speeds_preserve_whole_rows ();
    fractional_mouse_scroll_does_not_pause_following_until_a_row_moves ();
    an_older_page_between_clicks_keeps_the_last_reply_under_the_pointer ();
    partial_history_selection_tracks_the_painted_rows ();
    partial_history_multiline_drag_survives_height_changes ();
    partial_history_selection_includes_pages_loaded_before_and_after_press ();
    hover_links_match_wrapped_click_targets_and_refresh_after_scrolling ();
    hovering_a_streamed_link_after_resize_includes_already_emitted_rows ();
    hovering_a_wrapped_link_only_highlights_that_occurrence ();
    highlighted_text ();
    select_cursor_stands_out_on_only_the_current_wrapped_link ();
    select_enter_opens_the_keyboard_cursor_link_unless_text_is_marked ();
    agent_activity_underlines_the_full_wrapped_label ();
    terminal_file_links_resolve_visible_document_labels_without_reading_files ();
    transcript_file_clicks_use_the_target_and_keep_source_locations_in_the_reader ();
    workspace_file_links_show_the_title_with_subtle_hover_and_open_the_same_location ();
    shift_click_extends_a_double_clicked_word_in_both_directions ();
    shift_click_preserves_selection_units_and_allows_dragging ();
    ordinary_click_opens_bare_and_markdown_links_on_release ();
    selection_mouse_does_not_open_links ();
    dragging_a_link_selects_text_and_never_opens_it ();
    scrolling_or_releasing_elsewhere_cancels_link_activation ();
    modified_clicks_still_open_immediately ();
    file_ranges_open_from_wrapped_prose_and_table_fragments ();
    navigate_copy_resize_and_exit ();
    copy_reveals_offscreen_block_with_context ();
    user_messages_support_vim_navigation_without_an_assistant_response ();
    marker_only_prompt_is_a_copy_target ();
    copy_highlight_fills_a_block_across_blank_and_wrapped_rows ();
    whole_user_turn_highlight_includes_bottom_padding ();
    rendered_mermaid_copies_source ();
    copy_source_survives_raw_rich_rendering_and_whitespace_normalization ();
    copy_completion_keeps_payload_count_and_follow_intent ();
    find_and_shift_click_release_copy_payload ();
    empty_copy_releases_input_guard ();
    copy_input_guard_is_released_on_all_selector_exits ();
    user_code_blocks_preserve_original_line_endings ();
    copying_a_disabled_fenced_table_uses_the_original_body ();
    copying_the_whole_typed_prompt_preserves_markdown_source ();
    latest_partial_response_owns_its_payload ();
    source_targets_survive_quotes_lists_and_rendered_tables ();
    rendered_fenced_table_has_a_block_highlight ();
    copy_navigation_leaves_context_and_preserves_the_center_band ();
    copy_resize_keeps_whole_user_padding_inside_context ();
    copy_navigation_keeps_bottom_context_when_prompt_header_appears () ]
