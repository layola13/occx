(* codex transcript view layout footer checks: body transcription.
   Upstream: transcript_view footer 12, layout 15, markdown_element_copy 7, mutations 12, prompt_header 5, prompt_style 3
   at 52baeae (54 declarations), as ordered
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

(* ---- src/transcript_view/footer_tests.rs ---- *)

(* src/transcript_view/footer_tests.rs:17 *)
let selection_at_bottom_restores_footer_without_resuming_following () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(PlainHistoryCell::new(vec![ \"one\".into(), \
      \"two\".into(), \"three\".into(), \"four\".into(), \"needle \
      final\".into(), ]))];";
      Setup "let mut observations = Vec::new();";
      Check "for history in [ TranscriptHistoryState::Partial, \
      TranscriptHistoryState::Complete, ] { let mut view = \
      TranscriptView { history, ..TranscriptView::default() }; let \
      initial = render(&mut view, &cells); \
      assert!(view.tail_visible); assert!(...";
      Snapshot "insta::assert_snapshot!(observations.join(\"\\n\"), @\" \
      Partial, selected at bottom: ⌃c copy · enter copy & follow · \
      esc clear Partial, clicked away: <composer hints> Partial, \
      scrolled down at bottom: <composer hints> Partial, selected \
      above..." ]

(* src/transcript_view/footer_tests.rs:126 *)
let selection_hints_follow_selected_text_instead_of_mouse_down () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(PlainHistoryCell::new(vec![\"é \
      selection\".into()]))];";
      Setup "let mut snapshots = Vec::new();";
      Snapshot "for searching in [false, true] { let mut view = \
      TranscriptView::default(); render(&mut view, &cells); if \
      searching { view.begin_search(); } for (label, kind, column) \
      in [ (\"mouse down\", MouseEventKind::Down(MouseButton::Left), \
      0), (\"one ...";
      Setup "let joined = snapshots.join(\"\\n\\n\");";
      Setup "let snapshot = joined .lines() .map(str::trim_end) \
      .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(\"selection_hint_threshold\", \
      snapshot);" ]

(* src/transcript_view/footer_tests.rs:173 *)
let loading_preserves_selected_content_and_copy_action () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(PlainHistoryCell::new(vec![ \"selected \
      words\".into(), ]))];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells);";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 0, \
      /*clicks*/ 3);";
      Act "view.end_drag();";
      Setup "let before = render(&mut view, &cells);";
      Setup "let position = view.position;";
      Snapshot "for state in [ TranscriptHistoryState::LoadingOlder, \
      TranscriptHistoryState::LoadingBeginning, ] { view.history = \
      state; let footer = view .footer(/*width*/ 80, \
      MotionMode::Reduced) .expect(\"loading selection footer\"); \
      assert_eq!( (foote...";
      Act "view.history = TranscriptHistoryState::Complete;";
      Setup "let footer = view .footer(/*width*/ 80, MotionMode::Reduced) \
      .expect(\"selection footer after loading\");";
      Snapshot "insta::assert_snapshot!(footer.text.to_string(), @\"⌃c copy · \
      enter copy & follow · esc clear\");";
      Check "assert_eq!( view.selected_text(&cells), Some(\"selected \
      words\".to_string()) );";
      Act "view.history = TranscriptHistoryState::Failed;";
      Check "assert_eq!( view.footer(/*width*/ 120, MotionMode::Reduced) \
      .unwrap() .text .to_string(), format!( \"⌃c copy · enter copy \
      & follow · esc clear · Retry: {}\", \
      JumpTarget::Beginning.hint_label(), ), );";
      Snapshot "insta::assert_snapshot!(view.footer(/*width*/ 38, \
      MotionMode::Reduced).unwrap().text.to_string(), @\"enter copy \
      & follow · esc clear\");" ]

(* src/transcript_view/footer_tests.rs:236 *)
let loading_and_failure_preserve_search_query_and_caret () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(PlainHistoryCell::new(vec![ \"visible \
      history\".into(), ]))];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells);";
      Act "view.history = TranscriptHistoryState::Partial;";
      Act "view.begin_search();";
      Act "view.paste_search(\"missing needle\");";
      Check "assert!(!view.advance_search(&cells));";
      Check "assert!(view.needs_history(&cells));";
      Setup "let mut hints = Vec::new();";
      Check "for width in [32, 12] { let editor = \
      view.search_footer(width).expect(\"search editor\"); for state \
      in [ TranscriptHistoryState::LoadingOlder, \
      TranscriptHistoryState::LoadingBeginning, \
      TranscriptHistoryState::Failed, ] { view.history = sta...";
      Snapshot "insta::assert_snapshot!(hints.join(\"\\n\"));";
      Act "view.history = TranscriptHistoryState::Complete;";
      Check "assert!(!view.advance_search(&cells));";
      Act "view.handle_key(KeyCode::Esc.into(), &cells);";
      Check "assert!(!view.has_active_interaction());";
      Act "view.handle_key( KeyEvent::new(KeyCode::Char('c'), \
      KeyModifiers::CONTROL), &cells, );";
      Check "assert!(!view.is_search_editing());";
      Check "assert!(!view.is_detailed());";
      Check "assert!(view.footer(/*width*/ 32, \
      MotionMode::Reduced).is_none());" ]

(* src/transcript_view/footer_tests.rs:286 *)
let reading_a_find_result_shows_history_loading_and_failure () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(PlainHistoryCell::new(vec![ \"visible \
      needle\".into(), ]))];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells);";
      Act "view.begin_search();";
      Act "view.paste_search(\"needle\");";
      Check "assert!(!view.advance_search(&cells));";
      Act "view.handle_key(KeyCode::Enter.into(), &cells);";
      Setup "let mut hints = Vec::new();";
      Check "for history in [ TranscriptHistoryState::LoadingOlder, \
      TranscriptHistoryState::Failed, \
      TranscriptHistoryState::Complete, ] { view.history = history; \
      let footer = view.footer(/*width*/ 80, \
      MotionMode::Reduced).unwrap(); assert_eq!( (foote...";
      Snapshot "insta::assert_snapshot!(hints.join(\"\\n\"), @\" ↑ Loading \
      earlier messages… · esc latest Retry history: ⌥</⌃home. esc \
      latest Find · ctrl+p older · ctrl+n newer · esc latest \");" ]

(* src/transcript_view/footer_tests.rs:319 *)
let loading_completion_restores_unseen_activity_and_failure_stops_motion () =
  scenario
    [ Setup "let mut cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(PlainHistoryCell::new(vec![ \"one\".into(), \
      \"two\".into(), \"three\".into(), \"four\".into(), ]))];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells);";
      Act "view.scroll(&cells, /*rows*/ -1);";
      Act "cells.push(Arc::new(PlainHistoryCell::new(vec![\"new \
      output\".into()])));";
      Act "render(&mut view, &cells);";
      Setup "let before = view .footer(/*width*/ 80, MotionMode::Reduced) \
      .expect(\"unseen activity footer\") .text;";
      Act "view.history = TranscriptHistoryState::LoadingOlder;";
      Setup "let loading = view .footer(/*width*/ 80, MotionMode::Reduced) \
      .expect(\"loading footer\");";
      Check "assert_eq!(loading.text.lines[0].spans[0], \"↑ \
      \".fg(accent_color()));";
      Snapshot "insta::assert_snapshot!(loading.text.to_string(), @\"↑ Loading \
      earlier messages… · New activity · esc latest\");";
      Act "view.history = TranscriptHistoryState::Failed;";
      Check "assert!(!view.is_loading_history());";
      Setup "let failed = view .footer(/*width*/ 80, MotionMode::Reduced) \
      .expect(\"failed history footer\");";
      Snapshot "insta::assert_snapshot!(failed.text.to_string(), @\"New \
      activity · Retry history: ⌥</⌃home. esc latest\");";
      Act "view.history = TranscriptHistoryState::Complete;";
      Check "assert!(!view.is_loading_history());";
      Check "assert_eq!( view.footer(/*width*/ 80, MotionMode::Reduced) \
      .expect(\"restored unseen activity footer\") .text, before, );";
      Act "view.jump_to_latest();";
      Check "assert!(view.footer(/*width*/ 80, \
      MotionMode::Reduced).is_none());" ]

(* src/transcript_view/footer_tests.rs:360 *)
let passive_footer_keeps_jump_actions_in_one_row () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(PlainHistoryCell::new(vec![ \"retained \
      history\".into(), ]))];";
      Setup "let mut snapshots = Vec::new();";
      Snapshot "for width in [26, 38, 78] { for history in [ \
      TranscriptHistoryState::LoadingOlder, \
      TranscriptHistoryState::LoadingBeginning, \
      TranscriptHistoryState::Failed, \
      TranscriptHistoryState::Complete, ] { let mut view = \
      TranscriptView::default(); ...";
      Snapshot "insta::assert_snapshot!(\"compact_navigation_hints\", \
      snapshots.join(\"\\n\"));" ]

(* src/transcript_view/footer_tests.rs:388 *)
let narrow_selection_and_search_keep_complete_exit_hints () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(PlainHistoryCell::new(vec![ \"selected \
      words\".into(), ]))];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells);";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 0, \
      /*clicks*/ 3);";
      Act "view.end_drag();";
      Setup "let mut snapshots = Vec::new();";
      Snapshot "for searching in [false, true] { if searching { \
      view.end_selection(&cells); view.begin_search(); \
      view.paste_search(\"selected\"); view.advance_search(&cells); \
      } for width in [12, 20, 32, 80] { let footer = \
      view.footer(width, MotionMode::Re...";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\"));" ]

(* src/transcript_view/footer_tests.rs:416 *)
let activity_cell_decl =
  "struct ActivityCell { expanded_renders }"

(* src/transcript_view/footer_tests.rs:445 *)
let patch_disclosure_preserves_manual_scrolling () =
  scenario
    [ Setup "let cells: Vec<Arc<dyn HistoryCell>> = vec![ \
      Arc::new(PlainHistoryCell::new(vec![\"older output\".into(); \
      20])), Arc::new(ActivityCell::default()), \
      Arc::new(PlainHistoryCell::new(vec![\"tail\".into()])), ];";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 32, \
      /*height*/ 10, );";
      Check "for scroll_before_click in [false, true] { let mut view = \
      TranscriptView::default(); let mut buf = Buffer::empty(area); \
      view.render(area, &mut buf, &cells); if scroll_before_click { \
      view.scroll(&cells, /*rows*/ -1); view.render(area, &mu..." ]

(* src/transcript_view/footer_tests.rs:489 *)
let activity_focus_keeps_controls_without_passive_hints () =
  scenario
    [ Setup "let mut cells: Vec<Arc<dyn HistoryCell>> = Vec::new();";
      Setup "let cell = Arc::new(ActivityCell::default());";
      Setup "let mut view = TranscriptView::default();";
      Setup "let render_live = |view: &mut TranscriptView| { let expanded = \
      view.sync_live_activity(&cells, cell.activity_ids()); \
      view.sync_live_activity_tail(/*width*/ 32, /*key*/ None, \
      expanded, |width| { Some(ActivityTranscriptLines { activity: \
      if...";
      Setup "let collapsed = render_live(&mut view);";
      Setup "let mut hints = vec![format!(\"collapsed\\n{collapsed:?}\")];";
      Act "for width in [20, 32, 80] { hints.push(format!( \"{width} \
      columns: {}\", view.footer(width, \
      MotionMode::Reduced).map_or_else( || \"<composer \
      hints>\".to_owned(), |footer| footer.text.to_string() ), )); }";
      Act "view.handle_key(KeyEvent::new(KeyCode::F(4), \
      KeyModifiers::NONE), &cells);";
      Check "assert!(view.is_activity_focused());";
      Act "hints.push(format!(\"focused\\n{:?}\", render_live(&mut \
      view)));";
      Check "for width in [20, 32, 80] { let footer = view.footer(width, \
      MotionMode::Reduced).unwrap(); assert_eq!(footer.focus, \
      TranscriptFocus::Keyboard); hints.push(format!(\"focused, \
      {width} columns: {}\", footer.text)); }";
      Act "view.handle_key(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE), &cells);";
      Check "assert!(view.disclosure.is_expanded(&[\"sample-activity\".to_owned()]));";
      Setup "let expanded = render_live(&mut view);";
      Act "hints.push(format!(\"expanded\\n{expanded:?}\"));";
      Setup "let footer = view.footer(/*width*/ 80, \
      MotionMode::Reduced).unwrap();";
      Check "assert_eq!(render(&mut view, &cells), expanded);";
      Check "assert!(cell.expanded_renders.swap(/*val*/ 0, \
      Ordering::Relaxed) > 0);";
      Check "assert_eq!(cell.expanded_renders.load(Ordering::Relaxed), 0);";
      Check "assert!(!view.is_activity_focused());";
      Snapshot "insta::assert_snapshot!(hints.join(\"\\n\"));" ]

(* src/transcript_view/footer_tests.rs:571 *)
let transcript_footer_keys_remain_distinct_from_prose_and_query_text () =
  scenario
    [ Act "use ratatui::widgets::Paragraph;";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(ActivityCell::default())];";
      Setup "let mut view = TranscriptView::default();";
      Act "render(&mut view, &cells);";
      Act "view.begin_search();";
      Act "view.paste_search(\"Activity\");";
      Act "view.advance_search(&cells);";
      Setup "let footer = view.footer(/*width*/ 80, \
      MotionMode::Reduced).unwrap();";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
      footer.text.height() as u16, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "Paragraph::new(footer.text).render(area, &mut buffer);";
      Snapshot "insta::assert_snapshot!(format!(\"{buffer:?}\"));" ]

(* ---- src/transcript_view/layout_tests.rs ---- *)

(* src/transcript_view/layout_tests.rs:10 *)
let set_dot_test_size () =
  scenario
    [ Act "self.cache.dot_test_size = Some(size);" ]

(* src/transcript_view/layout_tests.rs:42 *)
let layouts_refresh_for_width_animation_geometry_and_mutable_frames () =
  scenario
    [ Check "for mutable in [false, true] { let cell = Arc::new(Cell { \
      mutable, ..Cell::default() }); let history = cell.clone() as \
      Arc<dyn HistoryCell>; let mut cache = LayoutCache::default(); \
      let get = |cache: &mut LayoutCache, width| { cache.get( ..." ]

(* src/transcript_view/layout_tests.rs:130 *)
let recent_entries_are_reused_and_old_entries_are_evicted () =
  scenario
    [ Setup "let cells: Vec<_> = (0..100).map(|_| \
      Arc::new(Cell::default())).collect();";
      Setup "let mut cache = LayoutCache::default();";
      Act "cache.begin_frame(/*viewport_height*/ 88, /*cell_size*/ None);";
      Act "for cell in &cells { let history = cell.clone() as Arc<dyn \
      HistoryCell>; cache.get( &history, /*width*/ 20, \
      CellPresentation { bidi_layout: false, summarized: false, \
      separated: false, shares_prompt_background: false, \
      turn_tip_space: fals...";
      Act "cache.begin_frame(/*viewport_height*/ 24, /*cell_size*/ None);";
      Act "for index in [99, 98, 0] { let history = cells[index].clone() \
      as Arc<dyn HistoryCell>; cache.get( &history, /*width*/ 20, \
      CellPresentation { bidi_layout: false, summarized: false, \
      separated: false, shares_prompt_background: false, turn_t...";
      Check "assert_eq!( [99, 98, 0].map(|index| \
      cells[index].renders.load(Ordering::Relaxed)), [1, 1, 2] );" ]

(* src/transcript_view/layout_tests.rs:190 *)
let local_markdown_images_appear_at_their_labels_in_compact_replies () =
  scenario
    [ Act "use crate::history_cell::AgentMarkdownCell;";
      Act "use crate::pets::ImageProtocol;";
      Act "use crate::transcript_view::tests::text;";
      Act "use crate::tui::FrameRequester;";
      Act "use crossterm::event::KeyModifiers;";
      Act "use crossterm::event::MouseButton;";
      Act "use crossterm::event::MouseEvent;";
      Act "use crossterm::event::MouseEventKind;";
      Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let path = dir.path().join(\"toolbar final.png\");";
      Act "image::RgbaImage::new(/*width*/ 1, /*height*/ 1) .save(&path) \
      .unwrap();";
      Act "std::fs::copy(&path, \
      dir.path().join(\"trailing.png\")).unwrap();";
      Setup "let markdown = format!( \"![Installed \
      toolbar](<{}>)![](trailing.png)\\n\\n\\ Before \
      ![two\\nlines][toolbar] after.\\n\\n\\ - \
      ![](toolbar%20final.png) caption\\n\\n\\ \
      ![remote](https://example.com/t.png) and \
      ![missing](missing.png).\\n\\n\\ Final ![tr...";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(AgentMarkdownCell::new(markdown, dir.path()))];";
      Setup "let area = Rect::new( /*x*/ 3, /*y*/ 4, /*width*/ 48, \
      /*height*/ 32, );";
      Setup "let mut buf = Buffer::empty(area);";
      Check "assert!(text(&buf).contains(\"Installed toolbar\"));";
      Check "assert_eq!(layout.text(), original.text());";
      Check "assert_eq!(search.row_count(), original.row_count());";
      Check "assert_eq!(images::regions(&search).count(), 0);";
      Check "assert!(search.has_markdown_images);";
      Check "assert_eq!(images::regions(&layout.rewrap(/*width*/ \
      1)).count(), 0);" ]

(* src/transcript_view/layout_tests.rs:296 *)
let inspected_photo_requires_its_own_local_workspace_even_with_a_cached_namesake () =
  scenario
    [ Act "use crate::history_cell::new_view_image_tool_call;";
      Act "use crate::pets::ImageProtocol;";
      Act "use codex_utils_path_uri::LegacyAppPathString;";
      Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let photo = dir.path().join(\"photo.jpg\");";
      Act "image::RgbImage::new(16, 16).save(&photo).unwrap();";
      Setup "let (frames, mut rx) = \
      crate::tui::FrameRequester::test_channel();";
      Setup "let area = Rect::new(0, 0, 48, 12);";
      Setup "let mut buf = Buffer::empty(area);";
      Setup "let mut view = TranscriptView { detailed: true, \
      image_protocol: Some(ImageProtocol::Kitty), \
      ..Default::default() };";
      Check "// Two threads on the same daemon inspect the same path on \
      different executors. for (local, expected) in [(true, 1), \
      (false, 0)] { let cells: [Arc<dyn HistoryCell>; 1] = \
      [Arc::new(new_view_image_tool_call( \"view-call\".into(), \
      LegacyAppPa..." ]

(* src/transcript_view/layout_tests.rs:329 *)
let retained_sixel_layouts_follow_cell_size_during_selection_and_find () =
  scenario
    [ Act "use crate::pets::ImageProtocol;";
      Act "use crate::test_support::image_generation_cell;";
      Act "use codex_utils_absolute_path::AbsolutePathBuf;";
      Act "async fn load_preview(view: &mut TranscriptView) { let \
      (frames, mut rx) = crate::tui::FrameRequester::test_channel(); \
      view.request_visible_images(&frames, async { true }); \
      tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ \
      5), ...";
      Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let path = dir.path().join(\"generated.png\");";
      Act "image::RgbImage::new(80, 60).save(&path).unwrap();";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(image_generation_cell( \"call\".into(), \
      \"completed\", Some(\"A preview\".into()), \
      Some(AbsolutePathBuf::try_from(path).unwrap()), ))];";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
      /*height*/ 20, );";
      Setup "let mut buf = Buffer::empty(area);";
      Snapshot "for (find, measured) in [(false, true), (true, true), (false, \
      false), (true, false)] { let mut view = TranscriptView { \
      image_protocol: Some(ImageProtocol::Sixel), cell_size: \
      measured.then_some((10, 20)), ..TranscriptView::default() }; \
      if..." ]

(* src/transcript_view/layout_tests.rs:334 *)
let load_preview_measured () =
  scenario
    [ Setup "let (frames, mut rx) = \
      crate::tui::FrameRequester::test_channel();";
      Act "view.request_visible_images(&frames, async { true });";
      Act "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ \
      5), rx.recv()) .await .expect(\"image should become loadable \
      with measured dimensions\") .unwrap();" ]

(* src/transcript_view/layout_tests.rs:397 *)
let fullscreen_image_previews_follow_layout_without_entering_text_surfaces () =
  scenario
    [ Act "use crate::history_cell::new_view_image_tool_call;";
      Act "use crate::pets::ImageProtocol;";
      Act "use crate::test_support::image_generation_cell;";
      Act "use codex_utils_absolute_path::AbsolutePathBuf;";
      Act "use codex_utils_path_uri::LegacyAppPathString;";
      Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let path = dir.path().join(\"artifact.png\");";
      Act "image::RgbaImage::from_pixel(480, 160, image::Rgba([255, 0, 0, \
      255])) .save(&path) .unwrap();";
      Act "// The square needs 36 MiB at full resolution, above the \
      preview budget. let square_path = \
      dir.path().join(\"generated.jpg\");";
      Act "image::RgbImage::new(3584, 3584).save(&square_path).unwrap();";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = vec![ \
      Arc::new(new_view_image_tool_call( \"view-call\".to_string(), \
      LegacyAppPathString::from_path(&path), \
      Some(&crate::test_support::local_image_uri(&path)), )), \
      Arc::new( crate::history_cell::AgentM...";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 140, \
      /*height*/ 40, );";
      Setup "let frame = |buf: &Buffer| { let uri = \
      url::Url::from_file_path(&path).unwrap().to_string(); \
      crate::transcript_view::tests::text(buf) .replace(&uri, \
      \"file:///workspace/artifact.png\") \
      .replace(path.to_str().unwrap(), \"/workspace/artifact....";
      Setup "let mut view = TranscriptView::default();";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf, &cells);";
      Check "assert_eq!(collapsed_areas.len(), 1);";
      Check "assert!( collapsed.find(\"Here is the image.\").unwrap() < \
      collapsed.find(\"Generated image\").unwrap() );";
      Check "assert_eq!(collapsed_areas[0].x, area.x + 2);";
      Check "assert!(collapsed_areas[0].height > 6);";
      Check "// Find may request full text, but only manual expansion may \
      reveal inspected pixels. assert!( view.entry_layout(&cells, \
      /*index*/ 0, /*full_content*/ true) .unwrap() .image \
      .is_none() );";
      Check "// An inspected image only appears after its existing activity \
      control is expanded. assert!(view.toggle_disclosure_at(&cells, \
      /*column*/ 4, /*row*/ 1));" ]

(* src/transcript_view/layout_tests.rs:566 *)
let closed_find_keeps_expanded_tool_text_when_sixel_geometry_changes () =
  scenario
    [ Act "use crate::pets::ImageProtocol;";
      Act "use crate::test_support::image_generation_cell;";
      Act "use codex_utils_absolute_path::AbsolutePathBuf;";
      Act "use crossterm::event::KeyCode;";
      Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let path = dir.path().join(\"generated.png\");";
      Act "image::RgbImage::new(80, 60).save(&path).unwrap();";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(image_generation_cell( \"call\".into(), \
      \"completed\", Some(\"geometry needle\".into()), \
      Some(AbsolutePathBuf::try_from(path).unwrap()), ))];";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
      /*height*/ 20, );";
      Setup "let mut buf = Buffer::empty(area);";
      Snapshot "for keep_selecting in [true, false] { let mut view = \
      TranscriptView { image_protocol: Some(ImageProtocol::Sixel), \
      cell_size: Some((10, 20)), ..TranscriptView::default() }; \
      view.render(area, &mut buf, &cells); \
      assert!(view.begin_select_mo..." ]

(* src/transcript_view/layout_tests.rs:651 *)
let retained_kitty_images_follow_cell_size_during_and_after_selection () =
  scenario
    [ Act "use crate::pets::ImageProtocol;";
      Act "use crate::test_support::image_generation_cell;";
      Act "use codex_utils_absolute_path::AbsolutePathBuf;";
      Act "use crossterm::event::KeyCode;";
      Act "async fn load_preview(view: &mut TranscriptView) { let \
      (frames, mut rx) = crate::tui::FrameRequester::test_channel(); \
      view.request_visible_images(&frames, async { true }); \
      tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ \
      5), ...";
      Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let path = dir.path().join(\"generated.png\");";
      Act "image::RgbImage::new(80, 96).save(&path).unwrap();";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(image_generation_cell( \"call\".into(), \
      \"completed\", Some(\"geometry needle\".into()), \
      Some(AbsolutePathBuf::try_from(path).unwrap()), ))];";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
      /*height*/ 20, );";
      Setup "let mut buf = Buffer::empty(area);";
      Check "for protocol in [ImageProtocol::Kitty, \
      ImageProtocol::KittyLocalFile] { let mut view = TranscriptView \
      { image_protocol: Some(protocol), cell_size: Some((8, 16)), \
      ..TranscriptView::default() }; view.render(area, &mut buf, \
      &cells); load_pr..." ]

(* src/transcript_view/layout_tests.rs:657 *)
let load_preview_kitty_frame () =
  scenario
    [ Setup "let (frames, mut rx) = \
      crate::tui::FrameRequester::test_channel();";
      Act "view.request_visible_images(&frames, async { true });";
      Act "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ \
      5), rx.recv()) .await .expect(\"retained Kitty image should \
      load at the frame dimensions\") .unwrap();" ]

(* src/transcript_view/layout_tests.rs:733 *)
let retained_tool_images_refit_after_width_changes () =
  scenario
    [ Act "check_retained_tool_image_refresh(/*replace_file*/ \
      false).await;" ]

(* src/transcript_view/layout_tests.rs:738 *)
let retained_tool_images_reload_after_file_changes () =
  scenario
    [ Act "check_retained_tool_image_refresh(/*replace_file*/ \
      true).await;" ]

(* src/transcript_view/layout_tests.rs:742 *)
let check_retained_tool_image_refresh () =
  scenario
    [ Act "use crate::pets::ImageProtocol;";
      Act "use crate::test_support::image_generation_cell;";
      Act "use codex_utils_absolute_path::AbsolutePathBuf;";
      Act "use crossterm::event::KeyCode;";
      Act "async fn load_preview(view: &mut TranscriptView) { let \
      (frames, mut rx) = crate::tui::FrameRequester::test_channel(); \
      view.request_visible_images(&frames, async { true }); \
      tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ \
      5), ...";
      Check "for protocol in [ ImageProtocol::Sixel, ImageProtocol::Kitty, \
      ImageProtocol::KittyLocalFile, ] { for state in [\"find\", \
      \"selection\", \"reading\"] { let dir = \
      tempfile::tempdir().unwrap(); let path = \
      dir.path().join(\"generated.png\"); image::..." ]

(* src/transcript_view/layout_tests.rs:748 *)
let load_preview_tool_preview () =
  scenario
    [ Setup "let (frames, mut rx) = \
      crate::tui::FrameRequester::test_channel();";
      Act "view.request_visible_images(&frames, async { true });";
      Act "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ \
      5), rx.recv()) .await .expect(\"retained tool preview should \
      load\") .unwrap();" ]

(* ---- src/transcript_view/markdown_element_copy_tests.rs ---- *)

(* src/transcript_view/markdown_element_copy_tests.rs:7 *)
let supported_elements_preserve_structure_at_narrow_and_wide_widths () =
  scenario
    [ Setup "let samples = [ \"# One\\n\\n## Two\\n\\n### Three\\n\\n#### \
      Four\\n\\n##### Five\\n\\n###### Six\", \"Setext \
      heading\\n===\\n\\nSubheading\\n---\", \"**strong** _emphasis_ \
      ~~deleted~~ and `inline_code` with ``a`b``.\", \"Escaped \
      \\\\*stars\\\\*, &amp; entity, c...";
      Check "for source in samples { for width in [18, 100] { let layout = \
      markdown_layout(source, width); let copied = payload(&layout, \
      0..layout.text().len()).0; assert_eq!( \
      crate::clipboard_html::render_markdown(&copied), \
      crate::clipboard_html::re..." ]

(* src/transcript_view/markdown_element_copy_tests.rs:35 *)
let transformed_content_copies_visible_text_without_active_html_or_images () =
  scenario
    [ Check "for (source, expected) in [ (\"Soft break\\nsame paragraph.\", \
      \"Soft break\\nsame paragraph.\"), \
      (\"[**local**](/repo/file.rs)\", \"**local** \
      (repo/file.rs)\"), ( \"[label][reference]\\n\\n[reference]: \
      https://example.com\", \"[label (https://example...." ]

(* src/transcript_view/markdown_element_copy_tests.rs:60 *)
let math_and_mermaid_copy_the_visible_rendering () =
  scenario
    [ Check "for source in [ \"Inline $\\\\alpha_1$ and \\\\(x^{2}\\\\).\", \
      \"\\\\[\\n\\\\frac{a}{b}\\n\\\\]\", \"```mermaid\\nflowchart \
      LR\\nA[Start] --> B[Finish]\\n```\", ] { let layout = \
      markdown_layout(source, /*width*/ 80); let (copied, format) = \
      payload(&layout, 0....." ]

(* src/transcript_view/markdown_element_copy_tests.rs:78 *)
let blockquote_selection_copies_only_selected_content () =
  scenario
    [ Setup "let mut copies = Vec::new();";
      Check "for (source, selected) in [ (\"> quoted text\", \"quoted \
      text\"), (\"> quoted text\", \"quoted\"), (\"> quoted text\", \
      \"text\"), (\"> first line\\n> second line\", \"first \
      line\\nsecond line\"), ( \"> first paragraph\\n>\\n> second \
      paragraph\", \"first paragr...";
      Snapshot "insta::assert_snapshot!(copies.join(\"\\n\"), @r#\" > quoted \
      text Selected \"quoted text\" -> (\"quoted text\", PlainText) \
      > quoted text Selected \"quoted\" -> (\"quoted\", PlainText) > \
      quoted text Selected \"text\" -> (\"text\", PlainText) \"#);" ]

(* src/transcript_view/markdown_element_copy_tests.rs:133 *)
let quoted_tables_reconstruct_wrapped_cell_values () =
  scenario
    [ Setup "let table = \"| Path |\\n|---|\\n| \
      `/long/path/to/a/file/with_a_long_name.rs` |\";";
      Check "for prefix in [\"> \", \"> > \"] { let source = table .lines() \
      .map(|line| format!(\"{prefix}{line}\")) .collect::<Vec<_>>() \
      .join(\"\\n\"); for width in [18, 80] { let layout = \
      markdown_layout(&source, width); let copied = payload(&layout, \
      0..la..." ]

(* src/transcript_view/markdown_element_copy_tests.rs:163 *)
let quoted_task_lists_preserve_checkbox_states () =
  scenario
    [ Snapshot "for (source, expected) in [ ( \"> - [x] Tests passed\\n> - [ ] \
      Deploy\", \"- [x] Tests passed\\n- [ ] Deploy\", ), ( \"> > 1. \
      [ ] Tests passed\\n> > 2. [x] Deploy\", \"1. [ ] Tests \
      passed\\n2. [x] Deploy\", ), (\"> - [x] \\n> - ordinary\", \"- \
      [x]\\n- or..." ]

(* src/transcript_view/markdown_element_copy_tests.rs:193 *)
let mouse_selected_blockquote_copies_without_markers () =
  scenario
    [ Act "use crossterm::event::KeyModifiers;";
      Act "use crossterm::event::MouseButton;";
      Act "use crossterm::event::MouseEvent;";
      Act "use crossterm::event::MouseEventKind;";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(AgentMarkdownCell::new( \"> quoted \
      text\".into(), Path::new(\"/\"), ))];";
      Setup "let mut view = TranscriptView::default();";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 32, \
      /*height*/ 10, );";
      Act "view.render(area, &mut Buffer::empty(area), &cells);";
      Act "for (kind, column) in [ \
      (MouseEventKind::Down(MouseButton::Left), 0), \
      (MouseEventKind::Drag(MouseButton::Left), 31), ] { \
      view.handle_mouse( MouseEvent { kind, column, row: 0, \
      modifiers: KeyModifiers::NONE, }, &cells, ); }";
      Setup "let plain = view.selected_text(&cells).unwrap();";
      Check "view.copy_selected_text_with( &cells, &plain, \
      /*clear_selection*/ true, |text, format| { assert_eq!((text, \
      format), (\"quoted text\", CopyFormat::PlainText)); \
      Ok(crate::clipboard_copy::CopyStatus::Confirmed) }, ) \
      .unwrap();" ]

(* ---- src/transcript_view/mutations_tests.rs ---- *)

(* src/transcript_view/mutations_tests.rs:35 *)
let page_join_holds_the_reading_revision_until_navigation_reaches_a_surviving_cell () =
  scenario
    [ Setup "let mut cells = vec![cell(\"one\\ntwo\\nthree\\nfour\"), \
      cell(\"tail\\nlast\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "view.jump_to_entry(&cells, /*index*/ 0);";
      Act "render(&mut view, &cells, /*width*/ 20);";
      Act "view.scroll(&cells, /*rows*/ 1);";
      Setup "let before = render(&mut view, &cells, /*width*/ 20);";
      Act "cells.splice(0..0, [cell(\"ancient\"), cell(\"older \
      group\")]);";
      Act "view.history_loaded(&cells, 0..2);";
      Setup "let replacement = cell(\"merged summary\\nchanged preview\");";
      Act "view.replace_group(&cells, 1..3, &replacement);";
      Act "cells.splice(1..3, [replacement]);";
      Act "cells.push(cell(\"new output\"));";
      Check "assert_eq!(render(&mut view, &cells, /*width*/ 20), before);";
      Act "view.scroll(&cells, /*rows*/ 1);";
      Check "assert!(view.held_reading.is_some());";
      Setup "let Position::Reading(anchor) = view.position else { \
      panic!(\"reading the held group\"); };";
      Check "assert_eq!(anchor.offset, \"one\\ntwo\\n\".len());";
      Check "assert_eq!(view.position, Position::Reading(anchor));";
      Snapshot "assert!(view.snapshot().is_none());";
      Check "assert_eq!( view.position, Position::Reading(Anchor { key: \
      EntryKey::cell(&cells[0]), index: 0, offset: 0, row_bias: 0, \
      }) );";
      Check "assert_eq!(latest, render(&mut fresh, &cells, /*width*/ 20));" ]

(* src/transcript_view/mutations_tests.rs:78 *)
let page_join_keeps_selection_and_clearing_it_retains_the_reading_position () =
  scenario
    [ Setup "let mut cells = vec![cell(\"one\\ntwo\\nthree\\nfour\"), \
      cell(\"tail\\nlast\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "view.jump_to_entry(&cells, /*index*/ 0);";
      Act "render(&mut view, &cells, /*width*/ 20);";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 1, \
      /*clicks*/ 3);";
      Act "view.end_drag();";
      Setup "let before = render(&mut view, &cells, /*width*/ 20);";
      Setup "let selected = view.selected_text(&cells);";
      Check "assert_eq!(selected, Some(\"two\\n\".to_owned()));";
      Act "cells.splice(0..0, [cell(\"ancient\"), cell(\"older \
      group\")]);";
      Act "view.history_loaded(&cells, 0..2);";
      Setup "let replacement = cell(\"merged summary\\nchanged preview\");";
      Act "view.replace_group(&cells, 1..3, &replacement);";
      Act "cells.splice(1..3, [replacement]);";
      Check "assert_eq!(render(&mut view, &cells, /*width*/ 20), before);";
      Act "cells.insert(/*index*/ 0, cell(\"earliest page\"));";
      Check "assert_eq!(view.selected_text(&cells), selected);";
      Check "assert!(view.selection.is_none());";
      Check "assert!(view.held_reading.is_some());";
      Check "assert!(view.held_reading.is_some());";
      Snapshot "assert!(view.snapshot().is_none());" ]

(* src/transcript_view/mutations_tests.rs:110 *)
let page_join_merges_unseen_groups_while_an_unrelated_selection_is_held () =
  scenario
    [ Setup "let mut cells = vec![cell(\"newer group\"), \
      cell(\"tail\\nlast\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "view.jump_to_entry(&cells, /*index*/ 1);";
      Act "render(&mut view, &cells, /*width*/ 20);";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 1, \
      /*clicks*/ 3);";
      Act "view.end_drag();";
      Setup "let before = render(&mut view, &cells, /*width*/ 20);";
      Setup "let selected = view.selected_text(&cells);";
      Check "assert_eq!(selected, Some(\"last\".to_owned()));";
      Act "cells.insert(/*index*/ 0, cell(\"older group\"));";
      Act "view.history_loaded(&cells, 0..1);";
      Setup "let replacement = cell(\"merged summary\\nchanged preview\");";
      Act "view.replace_group(&cells, 0..2, &replacement);";
      Act "cells.splice(0..2, [replacement]);";
      Check "assert_eq!(render(&mut view, &cells, /*width*/ 20), before);";
      Check "assert_eq!(view.selected_text(&cells), selected);";
      Act "view.scroll(&cells, /*rows*/ -100);";
      Setup "let buffer = render(&mut view, &cells, /*width*/ 20);";
      Setup "let lines = buffer .content .chunks(/*chunk_size*/ 20) \
      .map(|row| { row.iter() .map(ratatui::buffer::Cell::symbol) \
      .collect::<String>() .trim_end() .to_owned() }) \
      .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(lines, @\" merged summary changed \
      preview \");";
      Check "assert_eq!(view.selected_text(&cells), selected);" ]

(* src/transcript_view/mutations_tests.rs:151 *)
let page_join_keeps_groups_scrolled_into_view_after_selecting_elsewhere () =
  scenario
    [ Setup "let mut cells = vec![ cell(\"before\"), cell(\"older group\"), \
      cell(\"newer group\"), cell(\"tail\\nlast\"), ];";
      Setup "let mut view = TranscriptView::default();";
      Act "view.jump_to_entry(&cells, /*index*/ 3);";
      Act "render(&mut view, &cells, /*width*/ 20);";
      Act "view.begin_selection(&cells, /*column*/ 0, /*row*/ 1, \
      /*clicks*/ 3);";
      Act "view.end_drag();";
      Act "view.scroll(&cells, /*rows*/ -100);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 20, \
      /*height*/ 8, );";
      Setup "let mut before = Buffer::empty(area);";
      Act "view.render(area, &mut before, &cells);";
      Setup "let position = view.position;";
      Setup "let replacement = cell(\"merged summary\\nchanged preview\");";
      Act "view.replace_group(&cells, 1..3, &replacement);";
      Act "cells.splice(1..3, [replacement]);";
      Setup "let mut after = Buffer::empty(area);";
      Act "view.render(area, &mut after, &cells);";
      Check "assert_eq!(after, before);";
      Check "assert_eq!(view.position, position);";
      Check "assert_eq!(view.selected_text(&cells), \
      Some(\"last\".to_owned()));" ]

(* src/transcript_view/mutations_tests.rs:183 *)
let scrolling_forward_out_of_a_replaced_group_resolves_the_surviving_cell_index () =
  scenario
    [ Setup "let mut cells = vec![cell(\"one\\ntwo\"), \
      cell(\"tail\\na\\nb\\nc\\nd\\ne\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "view.jump_to_entry(&cells, /*index*/ 0);";
      Act "render(&mut view, &cells, /*width*/ 20);";
      Act "cells.insert(/*index*/ 0, cell(\"older group\"));";
      Act "view.history_loaded(&cells, 0..1);";
      Setup "let replacement = cell(\"merged summary\");";
      Act "view.replace_group(&cells, 0..2, &replacement);";
      Act "cells.splice(0..2, [replacement]);";
      Act "view.scroll(&cells, /*rows*/ 3);";
      Snapshot "assert!(view.snapshot().is_none());";
      Check "assert_eq!( view.position, Position::Reading(Anchor { key: \
      EntryKey::cell(&cells[1]), index: 1, offset: 0, row_bias: 0, \
      }) );" ]

(* src/transcript_view/mutations_tests.rs:208 *)
let page_join_does_not_hold_latest_or_a_reader_outside_the_replaced_group () =
  scenario
    [ Setup "let mut cells = vec![cell(\"before\"), cell(\"group\"), \
      cell(\"tail\\nlast\")];";
      Setup "let mut latest = TranscriptView::default();";
      Setup "let mut reader = TranscriptView::default();";
      Act "reader.jump_to_entry(&cells, /*index*/ 0);";
      Setup "let position = reader.position;";
      Setup "let replacement = cell(\"changed group\");";
      Act "latest.replace_group(&cells, 1..2, &replacement);";
      Act "reader.replace_group(&cells, 1..2, &replacement);";
      Act "cells.splice(1..2, [replacement]);";
      Check "assert!(latest.is_following());";
      Snapshot "assert!(latest.snapshot().is_none());";
      Snapshot "assert!(reader.snapshot().is_none());";
      Check "assert_eq!(reader.position, position);" ]

(* src/transcript_view/mutations_tests.rs:226 *)
let regrouping_the_tail_for_older_pages_does_not_report_new_activity () =
  scenario
    [ Setup "let mut cells = vec![cell(\"one\\ntwo\\nthree\\nfour\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "view.jump_to_entry(&cells, /*index*/ 0);";
      Act "render(&mut view, &cells, /*width*/ 20);";
      Check "for older in [\"older group\", \"earliest group\"] { \
      cells.insert(/*index*/ 0, cell(older)); \
      view.history_loaded(&cells, 0..1); let replacement = \
      cell(\"merged summary\"); view.replace_group(&cells, 0..2, \
      &replacement); cells.splice(0..2, [rep...";
      Act "cells.push(cell(\"new output\"));";
      Act "render(&mut view, &cells, /*width*/ 20);";
      Check "assert!(view.unseen_activity);" ]

(* src/transcript_view/mutations_tests.rs:248 *)
let regrouping_preserves_new_activity_that_has_not_yet_been_drawn () =
  scenario
    [ Setup "let mut cells = vec![cell(\"one\\ntwo\\nthree\\nfour\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "view.jump_to_entry(&cells, /*index*/ 0);";
      Act "render(&mut view, &cells, /*width*/ 20);";
      Act "cells.push(cell(\"new output\"));";
      Setup "let replacement = cell(\"merged summary\");";
      Act "view.replace_group(&cells, 0..2, &replacement);";
      Act "cells.splice(0..2, [replacement]);";
      Act "render(&mut view, &cells, /*width*/ 20);";
      Check "assert!(view.unseen_activity);" ]

(* src/transcript_view/mutations_tests.rs:263 *)
let absorbing_older_history_keeps_live_readers_and_selections_on_their_displayed_revision () =
  scenario
    [ Snapshot "for selecting in [false, true] { let mut cells = \
      vec![cell(\"header\")]; let mut view = \
      TranscriptView::default(); live( &mut view, /*revision*/ 1, \
      \"zero\\none\\ntwo\\nthree\\nfour\\nfive\", ); render(&mut \
      view, &cells, /*width*/ 20); view.scrol..." ]

(* src/transcript_view/mutations_tests.rs:309 *)
let absorbing_a_read_canonical_tail_holds_it_until_navigation_leaves () =
  scenario
    [ Setup "let mut cells = vec![cell(\"header\")];";
      Setup "let mut view = TranscriptView::default();";
      Act "live(&mut view, /*revision*/ 1, \"current live tail\");";
      Act "render(&mut view, &cells, /*width*/ 20);";
      Act "cells.push(cell(\"older one\\nolder two\\nolder three\"));";
      Act "view.history_loaded(&cells, 1..2);";
      Act "view.jump_to_entry(&cells, /*index*/ 1);";
      Setup "let before = render(&mut view, &cells, /*width*/ 20);";
      Act "view.absorb_tail_into_live( &cells, /*previous_revision*/ 1, \
      /*hydrated_revision*/ 2, );";
      Act "cells.pop();";
      Act "live( &mut view, /*revision*/ 2, \"hydrated group\\ncurrent \
      preview\", );";
      Check "assert_eq!(render(&mut view, &cells, /*width*/ 20), before);";
      Check "assert!(!view.unseen_activity);";
      Act "view.scroll(&cells, /*rows*/ -100);";
      Snapshot "assert!(view.snapshot().is_none());" ]

(* src/transcript_view/mutations_tests.rs:335 *)
let absorbing_older_history_excludes_only_the_hydration_revision_from_new_activity () =
  scenario
    [ Check "for (previous_revision, hydrated_revision, next_revision, \
      expected_unseen) in [(1, 2, 2, false), (2, 3, 3, true), (1, 2, \
      3, true)] { let mut cells = vec![cell(\"header\")]; let mut \
      view = TranscriptView::default(); live(&mut view, /*revisi..." ]

(* src/transcript_view/mutations_tests.rs:360 *)
let folding_a_reasoning_only_page_retains_its_find_and_copy_revision () =
  scenario
    [ Act "use crate::thread_transcript::RawReasoningVisibility;";
      Act "use crate::thread_transcript::fold_trailing_activity_details;";
      Act "use \
      crate::thread_transcript::thread_items_to_transcript_cells;";
      Act "use codex_app_server_protocol::ThreadItemPayload;";
      Act "use codex_app_server_protocol::Turn;";
      Act "use codex_app_server_protocol::TurnItemsView;";
      Act "use codex_app_server_protocol::TurnStatus;";
      Setup "let call = serde_json::from_value(serde_json::json!({ \
      \"type\": \"mcpToolCall\", \"id\": \"call\", \"server\": \
      \"cua_repl\", \"tool\": \"js\", \"status\": \"completed\", \
      \"arguments\": {\"title\": \"Inspect\"}, \"result\": \
      {\"content\": [{\"type\": \"text\", \"text\": \"ret...";
      Setup "let reasoning = ThreadItemPayload::Reasoning { id: \
      \"reasoning\".to_owned(), summary: vec![\"retained needle text \
      with exact spacing\".to_owned()], content: Vec::new(), };";
      Setup "let current = Turn { id: \"turn\".to_owned(), client_turn_id: \
      None, root_turn_id: None, items: vec![call, \
      ThreadItem::untimed(reasoning)], items_view: \
      TurnItemsView::Full, status: TurnStatus::Completed, error: \
      None, started_at: None, compl...";
      Setup "let project = |items: \
      &[codex_app_server_protocol::ThreadItem]| { \
      thread_items_to_transcript_cells( /*thread_id*/ None, \
      &codex_utils_absolute_path::AbsolutePathBuf::current_dir().unwrap(), \
      items.iter().map(|entry| entry.payload.clone()),...";
      Check "for selecting in [false, true] { let mut cells = \
      project(&current.items[1..]); let mut view = \
      TranscriptView::default(); view.set_presentation(/*detailed*/ \
      true, HistoryRenderMode::Rich); view.jump_to_entry(&cells, \
      /*index*/ 0); render(&..." ]

(* ---- src/transcript_view/prompt_header_tests.rs ---- *)

(* src/transcript_view/prompt_header_tests.rs:28 *)
let prompt_header_tracks_reading_and_yields_to_visible_prompts_and_short_screens () =
  scenario
    [ Setup "let mut cells = vec![ user(\"First question\"), \
      cell(\"one\\ntwo\\nthree\\nfour\\nfive\"), user(\"Second \
      café\\nquestion\"), user(\"\\u{0007}\"), \
      cell(\"six\\nseven\\neight\\nnine\\nten\"), ];";
      Setup "let mut view = TranscriptView::default();";
      Setup "let mut snapshots = Vec::new();";
      Act "snapshots.push(format!( \"Latest\\n{}\", text(&render( &mut \
      view, &cells, /*width*/ 30, /*height*/ 5 )) ));";
      Check "assert_eq!(view.area.y, 1);";
      Act "view.jump_to_entry(&cells, /*index*/ 1);";
      Act "snapshots.push(format!( \"Earlier answer\\n{}\", text(&render( \
      &mut view, &cells, /*width*/ 30, /*height*/ 5 )) ));";
      Check "assert_eq!(view.visible[0].index, 1);";
      Act "cells.insert(/*index*/ 0, user(\"Prepend history\"));";
      Act "view.history_loaded(&cells, 0..1);";
      Act "snapshots.push(format!( \"After prepend\\n{}\", text(&render( \
      &mut view, &cells, /*width*/ 30, /*height*/ 5 )) ));";
      Check "assert!(matches!( view.handle_mouse( MouseEvent { kind: \
      MouseEventKind::Down(MouseButton::Left), column: 0, row: 0, \
      modifiers: KeyModifiers::NONE, }, &cells, ), \
      Some(ViewAction::Changed) ));";
      Act "snapshots.push(format!( \"Prompt visible\\n{}\", text(&render( \
      &mut view, &cells, /*width*/ 30, /*height*/ 5 )) ));";
      Check "assert_eq!(view.area.y, 0);";
      Act "view.jump_to_latest();";
      Act "snapshots.push(format!( \"Short screen\\n{}\", text(&render( \
      &mut view, &cells, /*width*/ 30, /*height*/ 3 )) ));";
      Check "assert_eq!(view.area.y, 0);";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* src/transcript_view/prompt_header_tests.rs:92 *)
let header_sanitizes_controls_and_truncates_by_display_width () =
  scenario
    [ Setup "let cells = vec![user(\"\\x1b[31m界 café\\r\\nnext question\"), \
      cell(\"answer\")];";
      Setup "let (line, _) = line( &cells, /*first*/ 1, /*width*/ 18, \
      /*detailed*/ false, ) .unwrap();";
      Check "assert!(line.width() <= 18);";
      Snapshot "insta::assert_snapshot!(line.to_string());" ]

(* src/transcript_view/prompt_header_tests.rs:103 *)
let pinned_prompt_matches_the_original_prompt_style () =
  scenario
    [ Check "for prompt in [ new_user_prompt(\"keep going\".into(), \
      Vec::new(), Vec::new(), Vec::new()), \
      new_spoken_user_prompt(\"keep going\".into()), ] { let width = \
      30; let mut expected = Buffer::empty(Rect::new( /*x*/ 0, /*y*/ \
      0, width, /*height*/ 3,..." ]

(* src/transcript_view/prompt_header_tests.rs:133 *)
let mouse_selection_preserves_header_reservation_at_turn_boundaries () =
  scenario
    [ Setup "let cells = vec![ user(\"First question\"), cell(\"first \
      answer\"), user(\"Second question\"), cell(\"done 10:16 AM\"), \
      ];";
      Check "for width in [40, 15] { for height in [6, 7, 8] { for drag in \
      [false, true] { let mut view = TranscriptView::default(); let \
      before = render(&mut view, &cells, width, height); let down = \
      MouseEvent { kind: MouseEventKind::Down(MouseButton..." ]

(* src/transcript_view/prompt_header_tests.rs:215 *)
let paused_header_reservation_survives_copy_until_scroll_or_resize () =
  scenario
    [ Setup "let cells = vec![ user(\"First question\"), cell(\"first \
      answer\"), user(\"Second question\"), cell(\"done 10:16 AM\"), \
      ];";
      Setup "let mut view = TranscriptView::default();";
      Setup "let before = render(&mut view, &cells, /*width*/ 40, \
      /*height*/ 7);";
      Check "assert!(view.begin_select_mode(&cells));";
      Act "view.scroll(&cells, /*rows*/ 100);";
      Act "render(&mut view, &cells, /*width*/ 40, /*height*/ 7);";
      Check "for _ in 0..7 { if view.selection.as_ref().unwrap().start.key \
      == EntryKey::cell(&cells[1]) { break; } assert!(matches!( \
      view.handle_key(KeyEvent::new(KeyCode::Up, \
      KeyModifiers::NONE), &cells), Some(ViewAction::Changed) )); \
      assert_eq!( te...";
      Check "assert_eq!( view.selection.as_ref().unwrap().start.key, \
      EntryKey::cell(&cells[1]) );";
      Check "assert_eq!(view.position, Position::Latest);";
      Check "for scroll in [false, true] { let mut view = \
      TranscriptView::default(); let before = render(&mut view, \
      &cells, /*width*/ 40, /*height*/ 7); \
      view.begin_selection(&cells, /*column*/ 0, /*row*/ 6, \
      /*clicks*/ 2); assert_eq!( text(&render( &m..." ]

(* ---- src/transcript_view/prompt_style_tests.rs ---- *)

(* src/transcript_view/prompt_style_tests.rs:18 *)
let visible_rows_fill_inherited_styles_without_painting_outside_the_viewport () =
  scenario
    [ Setup "let style = Style::default().green().on_dark_gray().italic();";
      Setup "let layout = TextLayout::new( vec![ \
      HyperlinkLine::from(\"offscreen\"), \
      HyperlinkLine::new(Line::from(\"\").style(style)), \
      HyperlinkLine::new(Line::from(vec![\"A\".bold(), \
      \"界\".cyan()]).style(style)), \
      HyperlinkLine::new(Line::from(\"\").style(sty...";
      Setup "let outer = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 13, \
      /*height*/ 6, );";
      Setup "let viewport = Rect::new( /*x*/ 2, /*y*/ 1, /*width*/ 9, \
      /*height*/ 4, );";
      Setup "let mut actual = Buffer::empty(outer);";
      Act "layout.render(viewport, &mut actual, /*start_row*/ 1);";
      Setup "let mut expected = Buffer::empty(outer);";
      Act "expected.set_style( Rect::new( /*x*/ 2, /*y*/ 1, /*width*/ 9, \
      /*height*/ 3, ), style, );";
      Act "expected[(2, 2)].set_symbol(\"A\").set_style(style.bold());";
      Act "expected[(3, 2)].set_symbol(\"界\").set_style(style.cyan());";
      Check "assert_eq!(actual, expected);" ]

(* src/transcript_view/prompt_style_tests.rs:51 *)
let prompt_margin_and_blank_background_survive_resize_without_changing_copy () =
  scenario
    [ Setup "let message = \
      \"1234567890123456789012345678901234567890123456789012345678\\n\\n \
      界e\\u{301}👩‍💻 trailing\";";
      Setup "let cell = new_user_prompt(message.into(), Vec::new(), \
      Vec::new(), Vec::new());";
      Setup "let prompt_lines = |width| { \
      crate::terminal_palette::with_test_default_colors(/*colors*/ \
      None, || { cell.display_hyperlink_lines(width) }) };";
      Setup "let initial_lines = prompt_lines(/*width*/ 60);";
      Setup "let style = initial_lines[0].line.style;";
      Setup "let mut layout = TextLayout::new(initial_lines, /*width*/ 60);";
      Setup "let expected_copy = format!(\"\\n{message}\\n\");";
      Snapshot "for (name, width) in [ (\"prompt_margin_wide\", 60), \
      (\"prompt_margin_narrow\", 20), (\"prompt_margin_restored\", \
      60), ] { layout = layout.rewrap(width); let fresh_lines = \
      prompt_lines(width); let area = Rect::new( /*x*/ 0, /*y*/ 0, \
      width, fre...";
      Check "// The last source character on the first body row precedes \
      the reserved column. assert_eq!( ( layout.position_at(/*row*/ \
      1, /*column*/ 58), layout.position_at(/*row*/ 1, /*column*/ \
      59), layout.position_at(/*row*/ 2, /*column*/ 2), ), (5..." ]

(* src/transcript_view/prompt_style_tests.rs:111 *)
let reserved_margin_uses_the_same_alignment_for_painting_and_selection () =
  scenario
    [ Setup "let style = Style::default().on_dark_gray();";
      Setup "let mut line = \
      HyperlinkLine::new(Line::from(\"ab\").right_aligned().style(style));";
      Setup "let mut source = LogicalLineSource::from_line(&line.line);";
      Act "source.right_reserve = 2;";
      Act "line.source = Some(source);";
      Setup "let layout = TextLayout::new(vec![line], /*width*/ 8);";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 8, \
      /*height*/ 1, );";
      Setup "let mut actual = Buffer::empty(area);";
      Act "layout.render(area, &mut actual, /*start_row*/ 0);";
      Act "layout.highlight(0..2, area, &mut actual, /*start_row*/ 0);";
      Setup "let mut expected = Buffer::empty(area);";
      Act "expected.set_style(area, style);";
      Act "expected.set_string(/*x*/ 4, /*y*/ 0, \"ab\", \
      style.reversed());";
      Check "assert_eq!(actual, expected);";
      Check "assert_eq!( (0..8) .map(|column| layout.position_at(/*row*/ 0, \
      column)) .collect::<Vec<_>>(), vec![0, 0, 0, 0, 0, 1, 2, 2], \
      );" ]

let all_scenarios =
  [ selection_at_bottom_restores_footer_without_resuming_following ();
    selection_hints_follow_selected_text_instead_of_mouse_down ();
    loading_preserves_selected_content_and_copy_action ();
    loading_and_failure_preserve_search_query_and_caret ();
    reading_a_find_result_shows_history_loading_and_failure ();
    loading_completion_restores_unseen_activity_and_failure_stops_motion ();
    passive_footer_keeps_jump_actions_in_one_row ();
    narrow_selection_and_search_keep_complete_exit_hints ();
    patch_disclosure_preserves_manual_scrolling ();
    activity_focus_keeps_controls_without_passive_hints ();
    transcript_footer_keys_remain_distinct_from_prose_and_query_text ();
    set_dot_test_size ();
    layouts_refresh_for_width_animation_geometry_and_mutable_frames ();
    recent_entries_are_reused_and_old_entries_are_evicted ();
    local_markdown_images_appear_at_their_labels_in_compact_replies ();
    inspected_photo_requires_its_own_local_workspace_even_with_a_cached_namesake ();
    retained_sixel_layouts_follow_cell_size_during_selection_and_find ();
    load_preview_measured ();
    fullscreen_image_previews_follow_layout_without_entering_text_surfaces ();
    closed_find_keeps_expanded_tool_text_when_sixel_geometry_changes ();
    retained_kitty_images_follow_cell_size_during_and_after_selection ();
    load_preview_kitty_frame ();
    retained_tool_images_refit_after_width_changes ();
    retained_tool_images_reload_after_file_changes ();
    check_retained_tool_image_refresh ();
    load_preview_tool_preview ();
    supported_elements_preserve_structure_at_narrow_and_wide_widths ();
    transformed_content_copies_visible_text_without_active_html_or_images ();
    math_and_mermaid_copy_the_visible_rendering ();
    blockquote_selection_copies_only_selected_content ();
    quoted_tables_reconstruct_wrapped_cell_values ();
    quoted_task_lists_preserve_checkbox_states ();
    mouse_selected_blockquote_copies_without_markers ();
    page_join_holds_the_reading_revision_until_navigation_reaches_a_surviving_cell ();
    page_join_keeps_selection_and_clearing_it_retains_the_reading_position ();
    page_join_merges_unseen_groups_while_an_unrelated_selection_is_held ();
    page_join_keeps_groups_scrolled_into_view_after_selecting_elsewhere ();
    scrolling_forward_out_of_a_replaced_group_resolves_the_surviving_cell_index ();
    page_join_does_not_hold_latest_or_a_reader_outside_the_replaced_group ();
    regrouping_the_tail_for_older_pages_does_not_report_new_activity ();
    regrouping_preserves_new_activity_that_has_not_yet_been_drawn ();
    absorbing_older_history_keeps_live_readers_and_selections_on_their_displayed_revision ();
    absorbing_a_read_canonical_tail_holds_it_until_navigation_leaves ();
    absorbing_older_history_excludes_only_the_hydration_revision_from_new_activity ();
    folding_a_reasoning_only_page_retains_its_find_and_copy_revision ();
    prompt_header_tracks_reading_and_yields_to_visible_prompts_and_short_screens ();
    header_sanitizes_controls_and_truncates_by_display_width ();
    pinned_prompt_matches_the_original_prompt_style ();
    mouse_selection_preserves_header_reservation_at_turn_boundaries ();
    paused_header_reservation_survives_copy_until_scroll_or_resize ();
    visible_rows_fill_inherited_styles_without_painting_outside_the_viewport ();
    prompt_margin_and_blank_background_survive_resize_without_changing_copy ();
    reserved_margin_uses_the_same_alignment_for_painting_and_selection () ]

(* ---- executable semantic pins ---- *)
let transcript_layout_footer_pin =
  let module A = Codex_analytics_agent_panels in
  A.next_tab_stop 0 = 8 && A.next_tab_stop 7 = 8
  && A.next_tab_stop 8 = 16 && A.expand_tabs "a\tb" = "a       b"
