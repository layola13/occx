(* codex streaming controller fence checks: body transcription.
   Upstream: streaming code_fence_render 5, code_fence 3, controller 52
   at 52baeae (60 declarations), as ordered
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

(* ---- src/streaming/code_fence_render_tests.rs ---- *)

(* src/streaming/code_fence_render_tests.rs:13 *)
let growing_code_fences_preserve_styles_unicode_links_and_blank_lines () =
  scenario
    [ Setup "let (_, render) = assert_rich_stream_matches_full_render( &[ \
      \"Before [link](https://example.com).\\n\\n```rust,no_run\\n\", \
      \"fn main() {\\n\", \" /* a multiline\\n\", \" comment */\\n\\n\", \
      \" println!(\\\"界 e\\u{301} https://example.com\\\");\\n\", \
      \"}\\n\", \"```\\n\\n~~~~python\\n\"...";
      Check "assert!(render.open_code_fence.is_none());";
      Snapshot "assert_debug_snapshot!(lines_to_plain_strings(&render.lines), \
      @r#\" [ \"Before link\", \"(https://example.com).\", \"\", \"fn \
      main() {\", \" /* a multiline\", \" comment */\", \"\", \" \
      println!(\\\"界 e\\u{301} https://example.com\\\");\", \"}\", \"\", \
      \"text = \\\"\\\"\\\"a multiline\", \"st..." ]

(* src/streaming/code_fence_render_tests.rs:49 *)
let long_open_fence_retains_its_rendered_prefix () =
  scenario
    [ Setup "let cwd = test_cwd();";
      Setup "let mut source = String::new();";
      Setup "let mut render = StreamingRender::new();";
      Act "append_rich_and_assert_matches_full( &mut render, &mut source, \
      \"```rust\\nfn main() {\\n\", Some(80), &cwd, );";
      Setup "let first_line = render.lines[0].line.spans[1].content.as_ptr();";
      Check "for index in 0..512 { append( &mut render, &mut source, \
      &format!(\" let value_{index} = {index};\\n\"), Some(80), &cwd, \
      HistoryRenderMode::Rich, ); \
      assert!(render.open_code_fence.is_some()); }";
      Check "assert_eq!(render.lines[0].line.spans[1].content.as_ptr(), \
      first_line);";
      Act "append_rich_and_assert_matches_full(&mut render, &mut source, \
      \"}\\n```\\n\", Some(80), &cwd);" ]

(* src/streaming/code_fence_render_tests.rs:77 *)
let ambiguous_and_normalized_fences_use_canonical_semantics () =
  scenario
    [ Setup "let streams: &[&[&str]] = &[ &[\"```rust\\n\", \"x\\n\", \"``\", \
      \"`\\n\"], &[\"```rust\\n\", \"x\\n\", \"```\\t\\n\", \
      \"after\\n\"], &[\"```rust\\n\", \"x\\n\", \" ```` \\n\", \
      \"after\\n\"], &[\"~~~rust\\n\", \"x\\n\", \"~~~\\u{a0}\\n\", \
      \"after\\n\"], &[\"```rust\\r\\n\", \"let value = 'é';\\r\\n\", \
      \"```\\r\\n\"],...";
      Check "for chunks in streams { \
      assert_rich_stream_matches_full_render(chunks, Some(40)); }";
      Check "for indent in 0..=3 { let closing = format!(\"{}~~~~~\\t\\n\", \" \
      \".repeat(indent)); assert_rich_stream_matches_full_render( \
      &[\"~~~~rust\\n\", \"x\\n\", &closing, \"after\\n\"], Some(40), ); \
      }" ]

(* src/streaming/code_fence_render_tests.rs:109 *)
let crossing_a_highlight_limit_removes_previously_highlighted_colors () =
  scenario
    [ Setup "let cwd = test_cwd();";
      Setup "let mut source = String::new();";
      Setup "let mut render = StreamingRender::new();";
      Check "for chunk in [ \"```rust\\nlet first = 1;\\n\".to_string(), \
      format!(\"{}\\n\", \"x\".repeat(MAX_HIGHLIGHT_LINE_BYTES + 1)), \
      \"let second = 2;\\n\".to_string(), \"```\\n\".to_string(), ] { \
      append_rich_and_assert_matches_full(&mut render, &mut source, \
      &chunk, Some(80), &cwd..." ]

(* src/streaming/code_fence_render_tests.rs:124 *)
let recomputing_after_resize_or_mode_change_drops_fence_state () =
  scenario
    [ Setup "let (mut source, mut render) = \
      assert_rich_stream_matches_full_render(&[\"```rust\\nfn first() \
      {}\\n\"], Some(80));";
      Check "assert!(render.open_code_fence.is_some());";
      Setup "let cwd = test_cwd();";
      Act "render.recompute( &source, Some(20), &cwd, \
      HistoryRenderMode::Rich, /*inline_visualization_context*/ None, );";
      Check "assert!(render.open_code_fence.is_none());";
      Act "append_rich_and_assert_matches_full( &mut render, &mut source, \
      \"fn second() {}\\n\", Some(20), &cwd, );";
      Check "assert!(render.open_code_fence.is_some());";
      Act "render.clear();";
      Check "assert!(render.open_code_fence.is_none());" ]

(* ---- src/streaming/code_fence_tests.rs ---- *)

(* src/streaming/code_fence_tests.rs:7 *)
let detects_only_source_preserving_open_fences () =
  scenario
    [ Check "for source in [ \"```rust,no_run\\nfn main() {}\\n\", \"~~~~python \
      title=demo\\nvalue = 1\\n\", \"```\\u{b}rust\\u{c}\\nfn main() \
      {}\\n\", \"```unknown-language\\ntext\\n\", ] { let fence = \
      OpenCodeFence::detect(source, source.len(), \
      syntax_theme_revision()).expect(source);...";
      Check "for source in [ \" ```rust\\ncode\\n\", \"```\\ncode\\n\", \
      \"```rust\\r\\ncode\\r\\n\", \"```rust\\n'\\0'\\n\", \
      \"```r&#117;st\\ncode\\n\", \"```rust\\\\,no_run\\ncode\\n\", \
      \"```rust\\npartial\", ] { assert!( OpenCodeFence::detect(source, \
      source.len(), syntax_theme_revision()).is_none(),...";
      Setup "let source = format!(\"```{}\\n\", \
      \"x\".repeat(MAX_HIGHLIGHT_LINE_BYTES + 1));";
      Check "assert!(OpenCodeFence::detect(&source, source.len(), \
      syntax_theme_revision()).is_none());" ]

(* src/streaming/code_fence_tests.rs:37 *)
let every_possible_closer_returns_to_the_canonical_parser () =
  scenario
    [ Setup "let opening = \"~~~~rust\\n\";";
      Check "assert!(!has_possible_closing_line( \"~~~\\n```\\n\", /*marker*/ \
      b'~', /*marker_len*/ 4 ));";
      Check "for line in [ \"~~~~\\n\", \" ~~~~~~ \\n\", \"~~~~\\t\\n\", \
      \"~~~~\\u{a0}\\n\", \"\\t~~~~\\n\", \" ~~~~\\n\", \"~~~~ trailing \
      text\\n\", ] { let source = format!(\"{opening}{line}\"); \
      assert!(OpenCodeFence::detect(&source, source.len(), \
      syntax_theme_revision()).is_none()); }" ]

(* src/streaming/code_fence_tests.rs:59 *)
let lazy_initialization_rejects_a_changed_theme () =
  scenario
    [ Setup "let source = \"```rust\\nfn first() {}\\n\";";
      Setup "let mut fence = OpenCodeFence::detect(source, source.len(), \
      syntax_theme_revision()).unwrap();";
      Act "fence.theme_revision = fence.theme_revision.wrapping_sub(1);";
      Setup "let appended = \"fn second() {}\\n\";";
      Check "assert!( fence .append(&format!(\"{source}{appended}\"), appended) \
      .is_none() );" ]

(* ---- src/streaming/controller.rs ---- *)

(* src/streaming/controller.rs:957 *)
let preview_tests_mod_decl =
  "mod preview_tests; #[cfg(test)] mod tests { use super::*; use \
      crate::terminal_hyperlinks::visible_lines; use \
      pretty_assertions::assert_eq; use std::path::PathBuf; fn \
      test_cwd() -"

(* src/streaming/controller.rs:966 *)
let test_cwd () =
  scenario
    [ Act "// These tests only need a stable absolute cwd; using temp_dir() \
      avoids baking Unix- or // Windows-specific root semantics into the \
      fixtures. std::env::temp_dir()" ]

(* src/streaming/controller.rs:976 *)
let plan_stream_controller () =
  scenario
    [ Act "PlanStreamController::new(width, &test_cwd(), \
      HistoryRenderMode::Rich)" ]

(* src/streaming/controller.rs:980 *)
let lines_to_plain_strings () =
  scenario
    [ Act "lines .iter() .map(|l| { l.spans .iter() .map(|s| \
      s.content.clone()) .collect::<Vec<_>>() .join(\"\") }) .collect()" ]

(* src/streaming/controller.rs:993 *)
let hyperlink_lines_to_plain_strings () =
  scenario
    [ Act "lines_to_plain_strings(&visible_lines(lines.to_vec()))" ]

(* src/streaming/controller.rs:997 *)
let collect_streamed_lines () =
  scenario
    [ Setup "let mut ctrl = stream_controller(width);";
      Setup "let mut lines = Vec::new();";
      Act "for d in deltas { ctrl.push(d); while let (Some(cell), idle) = \
      ctrl.on_commit_tick() { \
      lines.extend(cell.transcript_lines(u16::MAX)); if idle { break; } \
      } }";
      Act "if let (Some(cell), _source) = ctrl.finalize() { \
      lines.extend(cell.transcript_lines(u16::MAX)); }";
      Act "lines_to_plain_strings(&lines) .into_iter() .map(|s| \
      s.chars().skip(2).collect::<String>()) .collect()" ]

(* src/streaming/controller.rs:1019 *)
let queued_heading_is_emitted_once_after_incremental_append () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(80));";
      Check "assert!(ctrl.push(\"Paragraph.\\n\\n# Heading\\n\\n\"));";
      Act "ctrl.push(\"Next paragraph.\\n\");";
      Setup "let (cell, _) = ctrl.on_commit_tick_batch(usize::MAX);";
      Setup "let mut streamed = cell .into_iter() .flat_map(|cell| \
      cell.transcript_lines(u16::MAX)) .collect::<Vec<_>>();";
      Act "if let (Some(cell), _source) = ctrl.finalize() { \
      streamed.extend(cell.transcript_lines(u16::MAX)); }";
      Setup "let streamed = lines_to_plain_strings(&streamed);";
      Check "assert_eq!( streamed .iter() .filter(|line| line.contains(\"# \
      Heading\")) .count(), 1, \"expected the streamed heading to be \
      emitted once: {streamed:?}\", );" ]

(* src/streaming/controller.rs:1043 *)
let collect_plan_streamed_lines () =
  scenario
    [ Setup "let mut ctrl = plan_stream_controller(width);";
      Setup "let mut lines = Vec::new();";
      Act "for d in deltas { ctrl.push(d); while let (Some(cell), idle) = \
      ctrl.on_commit_tick() { \
      lines.extend(cell.transcript_lines(u16::MAX)); if idle { break; } \
      } }";
      Act "if let (Some(cell), _source) = ctrl.finalize() { \
      lines.extend(cell.transcript_lines(u16::MAX)); }";
      Act "lines_to_plain_strings(&lines)" ]

(* src/streaming/controller.rs:1062 *)
let controller_set_width_rebuilds_queued_lines () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(120));";
      Setup "let delta = \"This is a long line that should wrap into multiple \
      rows when resized.\\n\";";
      Check "assert!(ctrl.push(delta));";
      Check "assert_eq!(ctrl.queued_lines(), 1);";
      Act "ctrl.set_width(Some(24));";
      Setup "let (cell, idle) = ctrl.on_commit_tick_batch(usize::MAX);";
      Setup "let rendered = lines_to_plain_strings( &cell .expect(\"expected \
      resized queued lines\") .transcript_lines(u16::MAX), );";
      Check "assert!(idle);";
      Check "assert!( rendered.len() > 1, \"expected resized content to occupy \
      multiple lines, got {rendered:?}\", );" ]

(* src/streaming/controller.rs:1084 *)
let controller_set_width_no_duplicate_after_emit () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(120));";
      Setup "let line = \"This is a long line that definitely wraps when the \
      terminal shrinks to 24 columns.\\n\";";
      Act "ctrl.push(line);";
      Setup "let (cell, _) = ctrl.on_commit_tick_batch(usize::MAX);";
      Check "assert!(cell.is_some(), \"expected emitted cell\");";
      Check "assert_eq!(ctrl.queued_lines(), 0);";
      Act "ctrl.set_width(Some(24));";
      Check "assert_eq!( ctrl.queued_lines(), 0, \"already-emitted content must \
      not be re-queued after resize\", );" ]

(* src/streaming/controller.rs:1103 *)
let controller_tick_batch_zero_is_noop () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(80));";
      Check "assert!(ctrl.push(\"line one\\n\"));";
      Check "assert_eq!(ctrl.queued_lines(), 1);";
      Setup "let (cell, idle) = ctrl.on_commit_tick_batch(/*max_lines*/ 0);";
      Check "assert!(cell.is_none(), \"batch size 0 should not emit lines\");";
      Check "assert!(!idle, \"batch size 0 should not drain queued lines\");";
      Check "assert_eq!( ctrl.queued_lines(), 1, \"queue depth should remain \
      unchanged\" );" ]

(* src/streaming/controller.rs:1119 *)
let controller_has_live_tail_reflects_tail_presence () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(80));";
      Check "assert!(!ctrl.has_live_tail());";
      Act "ctrl.core.render.lines = vec![Line::from(\"tail line\").into()];";
      Act "ctrl.core.enqueued_stable_len = 0;";
      Check "assert!(ctrl.has_live_tail());";
      Act "ctrl.core.enqueued_stable_len = 1;";
      Check "assert!(!ctrl.has_live_tail());" ]

(* src/streaming/controller.rs:1132 *)
let plan_controller_has_live_tail_reflects_tail_presence () =
  scenario
    [ Setup "let mut ctrl = plan_stream_controller(Some(80));";
      Check "assert!(!ctrl.has_live_tail());";
      Act "ctrl.core.render.lines = vec![Line::from(\"tail line\").into()];";
      Act "ctrl.core.enqueued_stable_len = 0;";
      Check "assert!(ctrl.has_live_tail());";
      Act "ctrl.core.enqueued_stable_len = 1;";
      Check "assert!(!ctrl.has_live_tail());" ]

(* src/streaming/controller.rs:1145 *)
let controller_live_tail_keeps_uncommitted_table_cell_newline_gated () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(80));";
      Act "ctrl.push(\"| A | B |\\n\");";
      Act "ctrl.push(\"| --- | --- |\\n\");";
      Act "ctrl.push(\"| partial\");";
      Setup "let tail = \
      hyperlink_lines_to_plain_strings(&ctrl.current_tail_lines()).join(\"\\n\");";
      Check "assert!( !tail.contains(\"partial\"), \"expected live tail to \
      remain newline-gated: {tail:?}\", );" ]

(* src/streaming/controller.rs:1159 *)
let controller_live_tail_rerenders_table_tail_after_resize () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(96));";
      Act "ctrl.push(\"| # | Feature | Details | Link |\\n\");";
      Act "ctrl.push(\"| --- | --- | --- | --- |\\n\");";
      Act "ctrl.push( \"| 1 | RESIZE_REPRO_SENTINEL | long wrapped content \
      that should be reflowed | https://example.com/resize |\\n\", );";
      Check "for width in [48, 104, 56] { ctrl.set_width(Some(width)); let tail \
      = hyperlink_lines_to_plain_strings(&ctrl.current_tail_lines()); \
      let mut expected = Vec::new(); \
      crate::markdown::append_markdown_agent( \
      ctrl.core.state.collector.committed_source(), Some(widt..." ]

(* src/streaming/controller.rs:1187 *)
let controller_set_width_partial_drain_no_lost_lines () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(40));";
      Act "ctrl.push(\"AAAA BBBB CCCC DDDD EEEE FFFF GGGG HHHH IIII \
      JJJJ\\n\");";
      Act "ctrl.push(\"second line\\n\");";
      Setup "let (cell, idle) = ctrl.on_commit_tick();";
      Check "assert!(cell.is_some(), \"expected 1 emitted line\");";
      Check "assert!(!idle, \"queue should still have lines\");";
      Setup "let remaining_before = ctrl.queued_lines();";
      Check "assert!(remaining_before > 0, \"should have queued lines left\");";
      Act "ctrl.set_width(Some(20));";
      Setup "let (cell, source) = ctrl.finalize();";
      Setup "let final_lines = cell .map(|c| \
      lines_to_plain_strings(&c.transcript_lines(u16::MAX))) \
      .unwrap_or_default();";
      Check "assert!( final_lines.iter().any(|l| l.contains(\"second line\")), \
      \"un-emitted 'second line' was lost after resize; got: \
      {final_lines:?}\", );";
      Check "assert!(source.is_some(), \"expected source from finalize\");" ]

(* src/streaming/controller.rs:1213 *)
let controller_set_width_partial_drain_keeps_pending_queue () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(40));";
      Act "ctrl.push(\"AAAA BBBB CCCC DDDD EEEE FFFF GGGG HHHH IIII \
      JJJJ\\n\");";
      Act "ctrl.push(\"second line\\n\");";
      Setup "let (cell, idle) = ctrl.on_commit_tick();";
      Check "assert!(cell.is_some(), \"expected 1 emitted line\");";
      Check "assert!(!idle, \"queue should still have lines\");";
      Check "assert!(ctrl.queued_lines() > 0, \"expected pending queued \
      lines\");";
      Act "ctrl.set_width(Some(20));";
      Check "assert!( ctrl.queued_lines() > 0, \"resize must preserve pending \
      queued lines\" );";
      Setup "let mut drained = Vec::new();";
      Act "for _ in 0..64 { let (cell, is_idle) = ctrl.on_commit_tick(); if \
      let Some(cell) = cell { \
      drained.extend(lines_to_plain_strings(&cell.transcript_lines(u16::MAX))); \
      } if is_idle { break; } }";
      Check "assert!( drained.iter().any(|l| l.contains(\"second line\")), \
      \"pending lines should continue draining after resize; got \
      {drained:?}\", );" ]

(* src/streaming/controller.rs:1248 *)
let controller_set_width_preserves_in_flight_tail () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(80));";
      Act "ctrl.push(\"tail without newline\");";
      Act "ctrl.set_width(Some(24));";
      Setup "let (cell, _source) = ctrl.finalize();";
      Setup "let rendered = lines_to_plain_strings( &cell .expect(\"expected \
      finalized tail\") .transcript_lines(u16::MAX), );";
      Check "assert_eq!(rendered, vec![\"• tail without \
      newline\".to_string()]);" ]

(* src/streaming/controller.rs:1264 *)
let controller_set_width_preserves_table_tail_when_queue_is_empty () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(80));";
      Act "ctrl.push(\"intro line\\n\");";
      Setup "let (_cell, idle) = ctrl.on_commit_tick();";
      Check "assert!(idle, \"intro line should fully drain\");";
      Check "assert_eq!(ctrl.queued_lines(), 0, \"expected empty queue before \
      table\");";
      Act "ctrl.push(\"| A | B |\\n\");";
      Check "assert_eq!( ctrl.queued_lines(), 0, \"pending table header should \
      remain mutable tail, not queued\", );";
      Check "assert!(ctrl.has_live_tail(), \"expected live tail before \
      resize\");";
      Act "ctrl.set_width(Some(24));";
      Setup "let tail_after = \
      hyperlink_lines_to_plain_strings(&ctrl.current_tail_lines());";
      Check "assert!( !tail_after.is_empty(), \"resize must keep mutable tail \
      when queue is empty\", );";
      Setup "let joined = tail_after.join(\" \");";
      Check "assert!( joined.contains('A') && joined.contains('B'), \"expected \
      table header content to remain in tail after resize: \
      {tail_after:?}\", );" ]

(* src/streaming/controller.rs:1295 *)
let plan_controller_set_width_preserves_in_flight_tail () =
  scenario
    [ Setup "let mut ctrl = plan_stream_controller(Some(80));";
      Act "ctrl.push(\"1. Item without newline\");";
      Act "ctrl.set_width(Some(24));";
      Setup "let rendered = lines_to_plain_strings( &(ctrl .finalize() .0 \
      .expect(\"expected finalized tail\") .transcript_lines(u16::MAX)), \
      );";
      Check "assert!( rendered .iter() .any(|line| line.contains(\"Item without \
      newline\")), \"expected finalized plan content after resize, got \
      {rendered:?}\", );" ]

(* src/streaming/controller.rs:1317 *)
let plan_controller_holds_table_header_as_live_tail () =
  scenario
    [ Setup "let mut ctrl = plan_stream_controller(Some(80));";
      Check "assert!(ctrl.push(\"Intro\\n\"));";
      Setup "let (_cell, idle) = ctrl.on_commit_tick_batch(usize::MAX);";
      Check "assert!(idle, \"intro line should fully drain\");";
      Check "assert!(!ctrl.push(\"| Step | Owner |\\n\"));";
      Check "assert!( ctrl.has_live_tail(), \"expected plan table header to be \
      held\" );" ]

(* src/streaming/controller.rs:1331 *)
let controller_loose_vs_tight_with_commit_ticks_matches_full () =
  scenario
    [ Setup "let mut ctrl = stream_controller(/*width*/ None);";
      Setup "let mut lines = Vec::new();";
      Setup "let deltas = vec![ \"\\n\\n\", \"Loose\", \" vs\", \".\", \" \
      tight\", \" list\", \" items\", \":\\n\", \"1\", \".\", \" \
      Tight\", \" item\", \"\\n\", \"2\", \".\", \" Another\", \" \
      tight\", \" item\", \"\\n\\n\", \"1\", \".\", \" Loose\", \" \
      item\", \" with\", \" its\", \" own\", \" paragraph\", \
      \".\\n\\n\", \" \", \" This\"...";
      Act "for d in deltas.iter() { ctrl.push(d); while let (Some(cell), \
      idle) = ctrl.on_commit_tick() { \
      lines.extend(cell.transcript_lines(u16::MAX)); if idle { break; } \
      } }";
      Act "if let (Some(cell), _source) = ctrl.finalize() { \
      lines.extend(cell.transcript_lines(u16::MAX)); }";
      Setup "let streamed: Vec<_> = lines_to_plain_strings(&lines) .into_iter() \
      .map(|s| s.chars().skip(2).collect::<String>()) .collect();";
      Setup "let source: String = deltas.iter().copied().collect();";
      Setup "let mut rendered: Vec<ratatui::text::Line<'static>> = Vec::new();";
      Act "crate::markdown::append_markdown_agent(&source, /*width*/ None, \
      &mut rendered);";
      Setup "let rendered_strs = lines_to_plain_strings(&rendered);";
      Check "assert_eq!(streamed, rendered_strs);";
      Setup "let expected = vec![ \"Loose vs. tight list items:\".to_string(), \
      \"\".to_string(), \"1. Tight item\".to_string(), \"2. Another \
      tight item\".to_string(), \"3. Loose item with its own \
      paragraph.\".to_string(), \"\".to_string(), \" This paragraph \
      belongs to the same list...";
      Check "assert_eq!( streamed, expected, \"expected exact rendered lines \
      for loose/tight section\" );" ]

(* src/streaming/controller.rs:1450 *)
let controller_streamed_table_matches_full_render_widths () =
  scenario
    [ Setup "let deltas = vec![ \"| Key | Description |\\n\", \"| --- | --- \
      |\\n\", \"| -v | Enable very verbose logging output for debugging \
      |\\n\", \"\\n\", ];";
      Setup "let streamed = collect_streamed_lines(&deltas, Some(80));";
      Setup "let source: String = deltas.iter().copied().collect();";
      Setup "let mut rendered = Vec::new();";
      Act "crate::markdown::append_markdown_agent(&source, /*width*/ \
      Some(80), &mut rendered);";
      Setup "let expected = lines_to_plain_strings(&rendered);";
      Check "assert_eq!(streamed, expected);" ]

(* src/streaming/controller.rs:1469 *)
let controller_holds_blockquoted_table_tail_until_stable () =
  scenario
    [ Setup "let deltas = vec![ \"> | A | B |\\n\", \"> | --- | --- |\\n\", \"> \
      | longvalue | ok |\\n\", \"\\n\", ];";
      Setup "let streamed = collect_streamed_lines(&deltas, Some(80));";
      Setup "let source: String = deltas.iter().copied().collect();";
      Setup "let mut rendered = Vec::new();";
      Act "crate::markdown::append_markdown_agent(&source, /*width*/ \
      Some(80), &mut rendered);";
      Setup "let expected = lines_to_plain_strings(&rendered);";
      Check "assert_eq!(streamed, expected);" ]

(* src/streaming/controller.rs:1488 *)
let controller_keeps_pre_table_lines_queued_when_table_is_confirmed () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(80));";
      Act "ctrl.push(\"Intro line before table.\\n\");";
      Check "assert_eq!(ctrl.queued_lines(), 1);";
      Act "ctrl.push(\"| Key | Value |\\n\");";
      Act "ctrl.push(\"| --- | --- |\\n\");";
      Check "assert_eq!( ctrl.queued_lines(), 1, \"pre-table line should remain \
      queued after table confirmation\", );";
      Setup "let (cell, idle) = ctrl.on_commit_tick();";
      Setup "let committed = cell .map(|cell| \
      lines_to_plain_strings(&cell.transcript_lines(u16::MAX))) \
      .unwrap_or_default();";
      Check "assert!( committed .iter() .any(|line| line.contains(\"Intro line \
      before table.\")), \"expected pre-table line to commit \
      independently: {committed:?}\", );";
      Check "assert!(idle, \"only pre-table content should have been queued\");";
      Act "ctrl.push( \"| first | row |\\n\\nAfter table.\\n\\n| Next | Table \
      |\\n| --- | --- |\\n| second | row |\\n\", );";
      Setup "let (cell, idle) = ctrl.on_commit_tick_batch(usize::MAX);";
      Setup "let committed = cell.expect(\"completed table and prose should \
      enter scrollback\");";
      Check "assert!(idle);";
      Check "assert!(ctrl.has_live_tail(), \"the later table must stay \
      mutable\");";
      Snapshot "insta::assert_debug_snapshot!( \"completed_table_scrollback\", \
      lines_to_plain_strings(&committed.transcript_lines(u16::MAX)), );";
      Setup "let context = InlineVisualizationContext::new(&test_cwd(), \
      codex_protocol::ThreadId::new()) .expect(\"visualization \
      context\");";
      Snapshot "for (context, definition) in [ (None, \"[ref]: \
      https://example.com\\n\"), (Some(context), \"[ref]: \
      https://example.com\\n\"), (None, \"[ref]: https://example.com\"), \
      ] { let mut ctrl = \
      StreamController::new_with_inline_visualizations( Some(80), \
      &test_cwd(), History..." ]

(* src/streaming/controller.rs:1575 *)
let controller_set_width_during_confirmed_table_stream_matches_finalize_render () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(120));";
      Setup "let deltas = [ \"| Key | Description |\\n\", \"| --- | --- |\\n\", \
      \"| one | value that should wrap after resize |\\n\", ];";
      Act "for delta in deltas { ctrl.push(delta); }";
      Check "assert_eq!( ctrl.queued_lines(), 0, \"confirmed table should \
      remain mutable\" );";
      Act "ctrl.set_width(Some(32));";
      Setup "let (cell, source) = ctrl.finalize();";
      Setup "let source = source.expect(\"expected finalized source\");";
      Setup "let streamed = lines_to_plain_strings( &cell .expect(\"expected \
      finalized table\") .transcript_lines(u16::MAX), ) .into_iter() \
      .map(|line| line.chars().skip(2).collect::<String>()) \
      .collect::<Vec<_>>();";
      Setup "let mut rendered = Vec::new();";
      Act "crate::markdown::append_markdown_agent(&source, /*width*/ \
      Some(32), &mut rendered);";
      Setup "let expected = lines_to_plain_strings(&rendered);";
      Check "assert_eq!(streamed, expected);" ]

(* src/streaming/controller.rs:1611 *)
let controller_does_not_hold_back_pipe_prose_without_table_delimiter () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(80));";
      Act "ctrl.push(\"status | owner | note\\n\");";
      Setup "let (_first_commit, first_idle) = ctrl.on_commit_tick();";
      Check "assert!(first_idle);";
      Act "ctrl.push(\"next line\\n\");";
      Setup "let (second_commit, _second_idle) = ctrl.on_commit_tick();";
      Check "assert!( second_commit.is_some(), \"expected prose lines to be \
      released once no table delimiter follows\" );" ]

(* src/streaming/controller.rs:1627 *)
let controller_does_not_stall_repeated_pipe_prose_paragraphs () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(80));";
      Act "ctrl.push(\"alpha | beta\\n\\n\");";
      Setup "let (_first_commit, first_idle) = ctrl.on_commit_tick();";
      Check "assert!(first_idle);";
      Act "ctrl.push(\"gamma | delta\\n\\n\");";
      Setup "let (second_commit, _second_idle) = ctrl.on_commit_tick();";
      Setup "let second_lines = second_commit .map(|cell| \
      lines_to_plain_strings(&cell.transcript_lines(u16::MAX))) \
      .unwrap_or_default();";
      Check "assert!( second_lines .iter() .any(|line| line.contains(\"alpha | \
      beta\")), \"expected the first pipe-prose paragraph to stream \
      before finalize; got {second_lines:?}\", );" ]

(* src/streaming/controller.rs:1649 *)
let controller_handles_table_immediately_after_heading () =
  scenario
    [ Setup "let deltas = vec![ \"### 1) Basic table\\n\", \"| Name | Role | \
      Status |\\n\", \"|---|---|---|\\n\", \"| Alice | Admin | Active \
      |\\n\", \"| Bob | Editor | Pending |\\n\", \"\\n\", ];";
      Setup "let streamed = collect_streamed_lines(&deltas, Some(100));";
      Setup "let source: String = deltas.iter().copied().collect();";
      Setup "let mut rendered = Vec::new();";
      Act "crate::markdown::append_markdown_agent(&source, /*width*/ \
      Some(100), &mut rendered);";
      Setup "let expected = lines_to_plain_strings(&rendered);";
      Check "assert_eq!(streamed, expected);" ]

(* src/streaming/controller.rs:1670 *)
let controller_renders_separators_for_multi_table_response_shape () =
  scenario
    [ Setup "let source = \"Absolutely. Here are several different Markdown \
      table patterns you can use for rendering tests.\\n\\n| Name | Role \
      | Location |\\n|-------|-----------|----------|\\n| Ava | Engineer \
      | NYC |\\n| Malik | Designer | Berlin |\\n| Priya | PM | Remote \
      |\\n...";
      Setup "let chunked = source .split_inclusive('\\n') \
      .map(ToString::to_string) .collect::<Vec<_>>();";
      Setup "let deltas = \
      chunked.iter().map(String::as_str).collect::<Vec<_>>();";
      Setup "let streamed = collect_streamed_lines(&deltas, Some(120));";
      Check "assert!( streamed.iter().any(|line| line.contains('━')), \
      \"expected table separator in streamed output: {streamed:?}\" );" ]

(* src/streaming/controller.rs:1692 *)
let controller_renders_separators_for_no_outer_pipes_table_shape () =
  scenario
    [ Setup "let source = \"### 1) Basic\\n\\n| Name | Role | Active \
      |\\n|---|---|---|\\n| Alice | Engineer | Yes |\\n| Bob | Designer \
      | No |\\n\\n### 2) No outer pipes\\n\\nCol A | Col B | Col C\\n--- \
      | --- | ---\\nx | y | z\\n10 | 20 | 30\\n\\n### 3) Another \
      table\\n\\n| Key | Value |...";
      Setup "let chunked = source .split_inclusive('\\n') \
      .map(ToString::to_string) .collect::<Vec<_>>();";
      Setup "let deltas = \
      chunked.iter().map(String::as_str).collect::<Vec<_>>();";
      Setup "let streamed = collect_streamed_lines(&deltas, Some(100));";
      Setup "let mut rendered = Vec::new();";
      Act "crate::markdown::append_markdown_agent(source, /*width*/ \
      Some(100), &mut rendered);";
      Setup "let expected = lines_to_plain_strings(&rendered);";
      Check "assert_eq!(streamed, expected);";
      Setup "let has_raw_no_outer_header = streamed .iter() .any(|line| \
      line.trim() == \"Col A | Col B | Col C\");";
      Check "assert!( !has_raw_no_outer_header, \"no-outer-pipes header should \
      not remain raw in final streamed output: {streamed:?}\" );";
      Check "assert!( streamed.iter().any(|line| line.contains('━')), \
      \"expected table separator in final streamed output: \
      {streamed:?}\" );" ]

(* src/streaming/controller.rs:1722 *)
let controller_stabilizes_first_no_outer_pipes_table_in_response () =
  scenario
    [ Setup "let deltas = vec![ \"### No outer pipes first\\n\\n\", \"Col A | \
      Col B | Col C\\n\", \"--- | --- | ---\\n\", \"x | y | z\\n\", \"10 \
      | 20 | 30\\n\", \"\\n\", \"After table paragraph.\\n\", ];";
      Setup "let streamed = collect_streamed_lines(&deltas, Some(100));";
      Setup "let source: String = deltas.iter().copied().collect();";
      Setup "let mut rendered = Vec::new();";
      Act "crate::markdown::append_markdown_agent(&source, /*width*/ \
      Some(100), &mut rendered);";
      Setup "let expected = lines_to_plain_strings(&rendered);";
      Check "assert_eq!(streamed, expected);";
      Check "assert!( streamed.iter().any(|line| line.contains('━')), \
      \"expected table separator for no-outer-pipes streaming: \
      {streamed:?}\" );";
      Check "assert!( !streamed .iter() .any(|line| line.trim() == \"Col A | \
      Col B | Col C\"), \"did not expect raw no-outer-pipes header in \
      final streamed output: {streamed:?}\" );" ]

(* src/streaming/controller.rs:1753 *)
let controller_stabilizes_two_column_no_outer_table_in_response () =
  scenario
    [ Setup "let deltas = vec![ \"A | B\\n\", \"--- | ---\\n\", \"left | \
      right\\n\", \"\\n\", \"After table paragraph.\\n\", ];";
      Setup "let streamed = collect_streamed_lines(&deltas, Some(80));";
      Setup "let source: String = deltas.iter().copied().collect();";
      Setup "let mut rendered = Vec::new();";
      Act "crate::markdown::append_markdown_agent(&source, /*width*/ \
      Some(80), &mut rendered);";
      Setup "let expected = lines_to_plain_strings(&rendered);";
      Check "assert_eq!(streamed, expected);";
      Check "assert!( streamed.iter().any(|line| line.contains('━')), \
      \"expected table separator for two-column no-outer table: \
      {streamed:?}\" );";
      Check "assert!( !streamed.iter().any(|line| line.trim() == \"A | B\"), \
      \"did not expect raw two-column no-outer header in final streamed \
      output: {streamed:?}\" );" ]

(* src/streaming/controller.rs:1780 *)
let controller_converts_no_outer_table_between_preboxed_sections () =
  scenario
    [ Setup "let source = \" ┌───────┬──────────┬────────┐\\n │ Name │ Role │ \
      Active │\\n ├───────┼──────────┼────────┤\\n │ Alice │ Engineer │ \
      Yes │\\n │ Bob │ Designer │ No │\\n │ Cara │ PM │ Yes │\\n \
      └───────┴──────────┴────────┘\\n\\n ### 3) No outer pipes\\n\\n \
      Col A | Col B...";
      Setup "let deltas = source .split_inclusive('\\n') \
      .map(ToString::to_string) .collect::<Vec<_>>();";
      Setup "let streamed = collect_streamed_lines( \
      &deltas.iter().map(String::as_str).collect::<Vec<_>>(), Some(100), \
      );";
      Setup "let has_raw_no_outer_header = streamed .iter() .any(|line| \
      line.trim() == \"Col A | Col B | Col C\");";
      Check "assert!( !has_raw_no_outer_header, \"no-outer table header \
      remained raw in streamed output: {streamed:?}\" );";
      Check "assert!( streamed .iter() .any(|line| line.contains(\" Col A Col B \
      Col C\")), \"expected converted no-outer table header in streamed \
      output: {streamed:?}\" );" ]

(* src/streaming/controller.rs:1808 *)
let controller_keeps_markdown_fenced_tables_mutable_until_finalize () =
  scenario
    [ Setup "let source = \"```md\\n| A | B |\\n|---|---|\\n| 1 | 2 \
      |\\n```\\n\";";
      Setup "let deltas = vec![ \"```md\\n\", \"| A | B |\\n\", \
      \"|---|---|\\n\", \"| 1 | 2 |\\n\", \"```\\n\", ];";
      Setup "let streamed = collect_streamed_lines(&deltas, Some(80));";
      Setup "let mut rendered = Vec::new();";
      Act "crate::markdown::append_markdown_agent(source, /*width*/ Some(80), \
      &mut rendered);";
      Setup "let expected = lines_to_plain_strings(&rendered);";
      Check "assert_eq!(streamed, expected);";
      Check "assert!( streamed.iter().any(|line| line.contains('━')), \
      \"expected table separator in streamed output: {streamed:?}\" );";
      Check "assert!( !streamed.iter().any(|line| line.trim() == \"| A | B \
      |\"), \"did not expect raw table header line after finalize: \
      {streamed:?}\" );" ]

(* src/streaming/controller.rs:1835 *)
let controller_keeps_markdown_fenced_no_outer_tables_mutable_until_finalize () =
  scenario
    [ Setup "let source = \"```md\\nCol A | Col B | Col C\\n--- | --- | ---\\nx \
      | y | z\\n10 | 20 | 30\\n```\\n\";";
      Setup "let deltas = vec![ \"```md\\n\", \"Col A | Col B | Col C\\n\", \
      \"--- | --- | ---\\n\", \"x | y | z\\n\", \"10 | 20 | 30\\n\", \
      \"```\\n\", ];";
      Setup "let streamed = collect_streamed_lines(&deltas, Some(100));";
      Setup "let mut rendered = Vec::new();";
      Act "crate::markdown::append_markdown_agent(source, /*width*/ \
      Some(100), &mut rendered);";
      Setup "let expected = lines_to_plain_strings(&rendered);";
      Check "assert_eq!(streamed, expected);";
      Check "assert!( streamed.iter().any(|line| line.contains('━')), \
      \"expected table separator in streamed output: {streamed:?}\" );";
      Check "assert!( !streamed .iter() .any(|line| line.trim() == \"Col A | \
      Col B | Col C\"), \"did not expect raw no-outer-pipes header line \
      after finalize: {streamed:?}\" );" ]

(* src/streaming/controller.rs:1866 *)
let controller_live_view_matches_render_during_interleaved_table_streaming () =
  scenario
    [ Setup "let source = \"Project updates are easier to scan when narrative \
      and structured data alternate.\\n\\n| Focus Area | Owner | \
      Priority | Status |\\n|---|---|---|---|\\n| Authentication cleanup \
      | Maya | High | 80% |\\n| CLI error messages | Jordan | Medium | \
      55% |\\n...";
      Setup "let width = Some(72usize);";
      Setup "let mut ctrl = stream_controller(width);";
      Setup "let mut emitted_lines: Vec<Line<'static>> = Vec::new();";
      Check "for delta in source.split_inclusive('\\n') { ctrl.push(delta); \
      loop { let (cell, idle) = ctrl.on_commit_tick(); if let Some(cell) \
      = cell { \
      emitted_lines.extend(cell.transcript_lines(u16::MAX).into_iter().map(|line| \
      { let plain: String = line .spans .iter() ....";
      Check "assert!( !ctrl.has_live_tail(), \"completed tables and prose \
      should enter scrollback before finalization\", );" ]

(* src/streaming/controller.rs:1916 *)
let finalized_stream_table_preserves_semantic_url_fragments () =
  scenario
    [ Setup "let destination = \
      \"https://example.com/a/very/long/path/to/a/table/artifact\";";
      Setup "let source = format!(\"| Item | URL |\\n| --- | --- |\\n| report | \
      {destination} |\\n\");";
      Setup "let mut ctrl = stream_controller(/*width*/ Some(32));";
      Act "ctrl.push(&source);";
      Setup "let (cell, _) = ctrl.finalize();";
      Setup "let lines = cell .expect(\"final stream table cell\") \
      .display_hyperlink_lines(/*width*/ 32);";
      Setup "let linked_rows = lines .iter() .filter(|line| \
      !line.hyperlinks.is_empty()) .collect::<Vec<_>>();";
      Check "assert!(linked_rows.len() > 1);";
      Check "assert!(linked_rows.iter().all(|line| { line.hyperlinks .iter() \
      .all(|link| link.destination == destination) }));" ]

(* src/streaming/controller.rs:1940 *)
let controller_keeps_non_markdown_fenced_tables_as_code () =
  scenario
    [ Setup "let source = \"```sh\\n| A | B |\\n|---|---|\\n| 1 | 2 \
      |\\n```\\n\";";
      Setup "let deltas = vec![ \"```sh\\n\", \"| A | B |\\n\", \
      \"|---|---|\\n\", \"| 1 | 2 |\\n\", \"```\\n\", ];";
      Setup "let streamed = collect_streamed_lines(&deltas, Some(80));";
      Setup "let mut rendered = Vec::new();";
      Act "crate::markdown::append_markdown_agent(source, /*width*/ Some(80), \
      &mut rendered);";
      Setup "let expected = lines_to_plain_strings(&rendered);";
      Check "assert_eq!(streamed, expected);";
      Check "assert!( streamed.iter().any(|line| line.trim() == \"| A | B |\"), \
      \"expected code-fenced pipe line to remain raw: {streamed:?}\" );";
      Check "assert!( !streamed .iter() .any(|line| line.contains('━') || \
      line.contains('─')), \"did not expect a table separator for \
      non-markdown fence: {streamed:?}\" );" ]

(* src/streaming/controller.rs:1969 *)
let plan_controller_streamed_table_matches_final_render () =
  scenario
    [ Setup "let deltas = vec![ \"## Build plan\\n\\n\", \"| Step | Owner \
      |\\n\", \"|---|---|\\n\", \"| Write tests | Agent |\\n\", \"| \
      Verify output | User |\\n\", \"\\n\", ];";
      Setup "let streamed = collect_plan_streamed_lines(&deltas, Some(80));";
      Setup "let source: String = deltas.iter().copied().collect();";
      Setup "let baseline = collect_plan_streamed_lines(&[source.as_str()], \
      Some(80));";
      Check "assert_eq!(streamed, baseline);";
      Check "assert!( streamed.iter().any(|line| line.contains('━')), \
      \"expected table separators in plan streamed output: \
      {streamed:?}\" );";
      Check "assert!( !streamed .iter() .any(|line| line.trim() == \"| Step | \
      Owner |\"), \"did not expect raw table header line in plan output: \
      {streamed:?}\" );" ]

(* src/streaming/controller.rs:1997 *)
let finalized_plan_stream_preserves_semantic_url_fragments () =
  scenario
    [ Snapshot "crate::terminal_palette::with_test_default_colors( \
      crate::terminal_probe::DefaultColors { fg: (30, 30, 30), bg: (255, \
      255, 255), }, || { let destination = \
      \"https://example.com/a/very/long/path/to/a/table/artifact\"; let \
      source = format!( \"# Plan\\n\\n> Quote\\n..." ]

(* src/streaming/controller.rs:2036 *)
let plan_controller_streamed_markdown_fenced_table_matches_final_render () =
  scenario
    [ Setup "let deltas = vec![ \"## Build plan\\n\\n\", \"```md\\n\", \"| Step \
      | Owner |\\n\", \"|---|---|\\n\", \"| Write tests | Agent |\\n\", \
      \"| Verify output | User |\\n\", \"```\\n\", \"\\n\", ];";
      Setup "let streamed = collect_plan_streamed_lines(&deltas, Some(80));";
      Setup "let source: String = deltas.iter().copied().collect();";
      Setup "let baseline = collect_plan_streamed_lines(&[source.as_str()], \
      Some(80));";
      Check "assert_eq!(streamed, baseline);";
      Check "assert!( streamed.iter().any(|line| line.contains('━')), \
      \"expected table separators in fenced plan output: {streamed:?}\" \
      );";
      Check "assert!( !streamed .iter() .any(|line| line.trim() == \"| Step | \
      Owner |\"), \"did not expect raw table header line in fenced plan \
      output: {streamed:?}\" );" ]

(* src/streaming/controller.rs:2066 *)
let table_holdback_state_detects_header_plus_delimiter () =
  scenario
    [ Setup "let source = \"| Key | Description |\\n| --- | --- |\\n\";";
      Check "assert!(matches!( table_holdback_state(source), \
      TableHoldbackState::Confirmed { .. } ));" ]

(* src/streaming/controller.rs:2075 *)
let table_holdback_state_detects_single_column_header_plus_delimiter () =
  scenario
    [ Setup "let source = \"| Only |\\n| --- |\\n\";";
      Check "assert!(matches!( table_holdback_state(source), \
      TableHoldbackState::Confirmed { .. } ));" ]

(* src/streaming/controller.rs:2084 *)
let table_holdback_state_ignores_table_like_lines_inside_unclosed_long_fence () =
  scenario
    [ Setup "let source = \"````sh\\n```cmd\\n| Key | Description |\\n| --- | \
      --- |\\n````\\n\";";
      Check "assert!( matches!(table_holdback_state(source), \
      TableHoldbackState::None), \"table holdback should ignore pipe \
      lines inside an open non-markdown fence\", );" ]

(* src/streaming/controller.rs:2093 *)
let table_holdback_state_treats_indented_fence_text_as_plain_content () =
  scenario
    [ Check "for prefix in [\" ```sh\\n\", \"\\t```sh\\n\"] { let source = \
      format!(\"{prefix}| Key | Description |\\n| --- | --- |\\n\"); \
      assert_eq!( table_holdback_state(&source), \
      TableHoldbackState::Confirmed { table_start: prefix.len() } ); }" ]

(* src/streaming/controller.rs:2106 *)
let table_holdback_state_ignores_table_like_lines_inside_blockquoted_other_fence () =
  scenario
    [ Setup "let source = \"> ```sh\\n> | Key | Value |\\n> | --- | --- |\\n> \
      ```\\n\";";
      Check "assert!( matches!(table_holdback_state(source), \
      TableHoldbackState::None), \"table holdback should ignore pipe \
      lines inside non-markdown blockquoted fences\", );" ]

(* src/streaming/controller.rs:2115 *)
let incremental_holdback_matches_stateless_scan_per_chunk () =
  scenario
    [ Setup "let chunks = [ \"status | owner\\n\", \"\\n\", \"> ```sh\\n\", \"> \
      | A | B |\\n\", \"> | --- | --- |\\n\", \"> ```\\n\", \"> | Key | \
      Value |\\n\", \"> | --- | --- |\\n\", ];";
      Setup "let mut scanner = TableHoldbackScanner::new();";
      Setup "let mut source = String::new();";
      Check "for chunk in chunks { source.push_str(chunk); \
      scanner.scan(&source, /*completed_source_len*/ 0); assert_eq!( \
      scanner.state(), table_holdback_state(&source), \"scanner mismatch \
      after chunk: {chunk:?}\\nsource:\\n{source}\", ); }" ]

(* src/streaming/controller.rs:2141 *)
let incremental_holdback_detects_header_delimiter_across_chunk_boundary () =
  scenario
    [ Setup "let mut scanner = TableHoldbackScanner::new();";
      Act "scanner.scan(\"| A | B |\\n\", /*completed_source_len*/ 0);";
      Check "assert_eq!( scanner.state(), TableHoldbackState::PendingHeader { \
      header_start: 0 } );";
      Act "scanner.scan( \"| A | B |\\n| --- | --- |\\n\", \
      /*completed_source_len*/ 0, );";
      Check "assert_eq!( scanner.state(), TableHoldbackState::Confirmed { \
      table_start: 0 } );" ]

(* src/streaming/controller.rs:2159 *)
let controller_set_width_after_first_line_emit_does_not_requeue_first_line () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(120));";
      Act "ctrl.push( \"FIRSTTOKEN contains enough words to wrap once the \
      width is reduced dramatically.\\n\", );";
      Act "ctrl.push(\"second line remains pending\\n\");";
      Setup "let (first_emit, _) = ctrl.on_commit_tick();";
      Check "assert!(first_emit.is_some(), \"expected first line emission\");";
      Act "ctrl.set_width(Some(20));";
      Setup "let (cell, _source) = ctrl.finalize();";
      Setup "let remaining = cell .map(|cell| \
      lines_to_plain_strings(&cell.transcript_lines(u16::MAX))) \
      .unwrap_or_default() .into_iter() .map(|line| \
      line.chars().skip(2).collect::<String>()) .collect::<Vec<_>>();";
      Check "assert!( !remaining.iter().any(|line| \
      line.contains(\"FIRSTTOKEN\")), \"first line should not be \
      re-queued after resize: {remaining:?}\", );";
      Check "assert!( remaining.iter().any(|line| line.contains(\"second \
      line\")), \"expected pending second line after resize: \
      {remaining:?}\", );" ]

(* src/streaming/controller.rs:2189 *)
let controller_set_width_partial_wrapped_emit_preserves_remaining_content () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(20));";
      Act "ctrl.push(\"The quick brown fox jumps over the lazy dog near the \
      riverbank.\\n\");";
      Act "ctrl.push(\"tail line\\n\");";
      Setup "let (first_emit, idle) = ctrl.on_commit_tick();";
      Check "assert!(first_emit.is_some(), \"expected first wrapped line \
      emission\");";
      Check "assert!(!idle, \"expected remaining queued content after one \
      tick\");";
      Check "assert!( ctrl.queued_lines() > 0, \"expected non-empty queue \
      before resize\" );";
      Act "ctrl.set_width(Some(120));";
      Setup "let (cell, _source) = ctrl.finalize();";
      Setup "let remaining = cell .map(|c| \
      lines_to_plain_strings(&c.transcript_lines(u16::MAX))) \
      .unwrap_or_default() .into_iter() .map(|line| \
      line.chars().skip(2).collect::<String>()) .collect::<Vec<_>>();";
      Check "assert!( remaining.iter().any(|line| line.contains(\"tail \
      line\")), \"un-emitted content should remain after resize remap: \
      {remaining:?}\", );" ]

(* src/streaming/controller.rs:2218 *)
let controller_set_width_partial_wrapped_emit_keeps_wrapped_remainder () =
  scenario
    [ Setup "let mut ctrl = stream_controller(Some(18));";
      Act "ctrl.push(\"alpha beta gamma delta epsilon zeta eta theta iota \
      kappa lambda mu\\n\");";
      Setup "let (first_emit, idle) = ctrl.on_commit_tick();";
      Check "assert!(first_emit.is_some(), \"expected first wrapped line \
      emission\");";
      Check "assert!(!idle, \"expected remaining wrapped content after one \
      tick\");";
      Check "assert!( ctrl.queued_lines() > 0, \"expected queued wrapped \
      remainder before resize\" );";
      Act "ctrl.set_width(Some(80));";
      Setup "let (cell, _source) = ctrl.finalize();";
      Setup "let remaining = cell .map(|c| \
      lines_to_plain_strings(&c.transcript_lines(u16::MAX))) \
      .unwrap_or_default();";
      Setup "let joined = remaining.join(\" \");";
      Check "assert!( joined.contains(\"kappa\") || joined.contains(\"lambda\") \
      || joined.contains(\"mu\"), \"wrapped remainder from partially \
      emitted source line was lost after resize: {remaining:?}\", );" ]

let all_scenarios =
  [ growing_code_fences_preserve_styles_unicode_links_and_blank_lines ();
    long_open_fence_retains_its_rendered_prefix ();
    ambiguous_and_normalized_fences_use_canonical_semantics ();
    crossing_a_highlight_limit_removes_previously_highlighted_colors ();
    recomputing_after_resize_or_mode_change_drops_fence_state ();
    detects_only_source_preserving_open_fences ();
    every_possible_closer_returns_to_the_canonical_parser ();
    lazy_initialization_rejects_a_changed_theme ();
    test_cwd ();
    plan_stream_controller ();
    lines_to_plain_strings ();
    hyperlink_lines_to_plain_strings ();
    collect_streamed_lines ();
    queued_heading_is_emitted_once_after_incremental_append ();
    collect_plan_streamed_lines ();
    controller_set_width_rebuilds_queued_lines ();
    controller_set_width_no_duplicate_after_emit ();
    controller_tick_batch_zero_is_noop ();
    controller_has_live_tail_reflects_tail_presence ();
    plan_controller_has_live_tail_reflects_tail_presence ();
    controller_live_tail_keeps_uncommitted_table_cell_newline_gated ();
    controller_live_tail_rerenders_table_tail_after_resize ();
    controller_set_width_partial_drain_no_lost_lines ();
    controller_set_width_partial_drain_keeps_pending_queue ();
    controller_set_width_preserves_in_flight_tail ();
    controller_set_width_preserves_table_tail_when_queue_is_empty ();
    plan_controller_set_width_preserves_in_flight_tail ();
    plan_controller_holds_table_header_as_live_tail ();
    controller_loose_vs_tight_with_commit_ticks_matches_full ();
    controller_streamed_table_matches_full_render_widths ();
    controller_holds_blockquoted_table_tail_until_stable ();
    controller_keeps_pre_table_lines_queued_when_table_is_confirmed ();
    controller_set_width_during_confirmed_table_stream_matches_finalize_render ();
    controller_does_not_hold_back_pipe_prose_without_table_delimiter ();
    controller_does_not_stall_repeated_pipe_prose_paragraphs ();
    controller_handles_table_immediately_after_heading ();
    controller_renders_separators_for_multi_table_response_shape ();
    controller_renders_separators_for_no_outer_pipes_table_shape ();
    controller_stabilizes_first_no_outer_pipes_table_in_response ();
    controller_stabilizes_two_column_no_outer_table_in_response ();
    controller_converts_no_outer_table_between_preboxed_sections ();
    controller_keeps_markdown_fenced_tables_mutable_until_finalize ();
    controller_keeps_markdown_fenced_no_outer_tables_mutable_until_finalize ();
    controller_live_view_matches_render_during_interleaved_table_streaming ();
    finalized_stream_table_preserves_semantic_url_fragments ();
    controller_keeps_non_markdown_fenced_tables_as_code ();
    plan_controller_streamed_table_matches_final_render ();
    finalized_plan_stream_preserves_semantic_url_fragments ();
    plan_controller_streamed_markdown_fenced_table_matches_final_render ();
    table_holdback_state_detects_header_plus_delimiter ();
    table_holdback_state_detects_single_column_header_plus_delimiter ();
    table_holdback_state_ignores_table_like_lines_inside_unclosed_long_fence ();
    table_holdback_state_treats_indented_fence_text_as_plain_content ();
    table_holdback_state_ignores_table_like_lines_inside_blockquoted_other_fence ();
    incremental_holdback_matches_stateless_scan_per_chunk ();
    incremental_holdback_detects_header_delimiter_across_chunk_boundary ();
    controller_set_width_after_first_line_emit_does_not_requeue_first_line ();
    controller_set_width_partial_wrapped_emit_preserves_remaining_content ();
    controller_set_width_partial_wrapped_emit_keeps_wrapped_remainder () ]

(* ---- executable semantic pins ---- *)
(* Table holdback fence rules (controller.rs
   table_holdback tests): header+delimiter confirms,
   single-column confirms, long-fence content is ignored,
   indented fence text is plain content, blockquoted
   other-fence content is ignored, and a lone header
   (the last non-blank line) pends. *)
let streaming_controller_fence_pin =
  let module H = Codex_streaming_chunking_holdback in
  H.table_holdback_state "| Key | Description |\n| --- | --- |\n"
  = H.Confirmed_table
  && H.table_holdback_state "| Only |\n| --- |\n"
     = H.Confirmed_table
  && H.table_holdback_state
       "````sh\n```cmd\n| Key | Description |\n| --- | --- |\n````\n"
     = H.No_table
  && H.table_holdback_state
       "    ```sh\n| Key | Description |\n| --- | --- |\n"
     = H.Confirmed_table
  && H.table_holdback_state
       "\t```sh\n| Key | Description |\n| --- | --- |\n"
     = H.Confirmed_table
  && H.table_holdback_state
       "> ```sh\n> | Key | Value |\n> | --- | --- |\n> ```\n"
     = H.No_table
  && H.table_holdback_state "| Key | Description |\n"
     = H.Pending_header
  && H.table_holdback_state "status | owner\n\n"
     = H.Pending_header
  && H.table_holdback_state "plain prose\n" = H.No_table
