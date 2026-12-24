(* codex streaming render table checks: body transcription.
   Upstream: streaming controller_preview 16, inline_math 1, math 5, mermaid 3, mod 2, render 21, rendering_preferences 4, table_holdback 2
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

(* ---- src/streaming/controller_preview_tests.rs ---- *)

(* src/streaming/controller_preview_tests.rs:6 *)
let followup_preview_hides_prompts_until_complete () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let mut controller = StreamController::new(Some(40), &cwd, \
      HistoryRenderMode::Rich);";
      Act "controller.push(\"Before \");";
      Setup "let prefix = controller.current_tail_lines();";
      Act "controller.push(\":codex-followup[\");";
      Check "for character in r#\"Inspect `items[0]`]{prompt=\"Use \\\\\"}\\\" \
      and `ticks`\"\"#.chars() { \
      controller.push(&character.to_string()); \
      assert_eq!(controller.current_tail_lines(), prefix); }";
      Snapshot "insta::assert_debug_snapshot!(visible_lines(controller.current_tail_lines()), \
      @r#\" [ Line::from(\"Before\"), ] \"#);";
      Act "controller.push(\"} after.\");";
      Check "assert_eq!( controller.current_tail_lines(), render_source( \
      \"Before Inspect `items[0]` after.\", Some(40), &cwd, \
      HistoryRenderMode::Rich, /*inline_visualization_context*/ None ), \
      );";
      Setup "let mut controller = StreamController::new(Some(40), &cwd, \
      HistoryRenderMode::Rich);";
      Act "controller.push(\"Before \");";
      Setup "let prefix = controller.current_tail_lines();";
      Act "controller.push(&format!( \
      \":codex-followup[Long]{{prompt=\\\"{}\", \"界\".repeat(3000) ));";
      Act "controller.push(\"more prompt\");";
      Check "assert_eq!(controller.current_tail_lines(), prefix);";
      Act "controller.push(\"\\\"}\");";
      Snapshot "insta::assert_debug_snapshot!(visible_lines(controller.current_tail_lines()), \
      @r#\" [ Line::from(\"…\"), ] \"#);";
      Act "controller.push(\" after.\");";
      Check "assert_eq!( visible_lines(controller.current_tail_lines()), \
      vec![Line::from(\"…\"), Line::from(\"after.\")] );" ]

(* src/streaming/controller_preview_tests.rs:55 *)
let followup_preview_resumes_after_the_directive_leaves_the_window () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let mut controller = StreamController::new(Some(40), &cwd, \
      HistoryRenderMode::Rich);";
      Act "controller.push(\":codex-followup[First]{prompt=secret}\");";
      Setup "let prose = \"ordinary prose \".repeat(700);";
      Act "controller.push(&prose);";
      Act "controller.push(\":codex-followup[Second]{prompt=hidden} \
      after.\");";
      Setup "let rendered = visible_lines(controller.current_tail_lines());";
      Setup "let text = rendered .iter() .map(Line::to_string) \
      .collect::<Vec<_>>() .join(\" \");";
      Check "assert!(text.ends_with(\"Second after.\"), \"{text}\");";
      Check "assert!(!text.contains(\"prompt=\"), \"{text}\");";
      Check "assert_eq!(rendered.first(), Some(&Line::from(\"…\")));" ]

(* src/streaming/controller_preview_tests.rs:74 *)
let followup_preview_only_opens_quotes_at_value_boundaries () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Check "for attributes in [ \"prompt=don't\", \"prompt=foo='bar\", \
      \"prompt=don't other = \\\"quote } here\\\"\", \"prompt = 'quote } \
      here'other=don't\", ] { let mut controller = \
      StreamController::new(Some(40), &cwd, HistoryRenderMode::Rich); \
      controller.push(\"Before \"); let pr..." ]

(* src/streaming/controller_preview_tests.rs:100 *)
let followup_preview_handles_surrounding_unfinished_markdown () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let mut controller = StreamController::new(Some(40), &cwd, \
      HistoryRenderMode::Rich);";
      Act "controller.push(\"[unfinished \");";
      Setup "let prefix = controller.current_tail_lines();";
      Act "controller.push(\":codex-followup[Inspect]{prompt=\\\"secret\\\"\");";
      Check "assert_eq!(controller.current_tail_lines(), prefix);";
      Act "controller.push(\"}\");";
      Check "assert_eq!( visible_lines(controller.current_tail_lines()), \
      vec![Line::from(\"[unfinished Inspect\")] );";
      Check "for source in [ \":codex-followup[not a directive] continuing \
      text\", \":codex-followup[not a directive] `code`\", ] { let mut \
      controller = StreamController::new(Some(80), &cwd, \
      HistoryRenderMode::Rich); for character in source.chars() { \
      controller.push(&charac..." ]

(* src/streaming/controller_preview_tests.rs:135 *)
let unmatched_code_openers_do_not_expose_followup_prompts () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let mut controller = StreamController::new(Some(80), &cwd, \
      HistoryRenderMode::Rich);";
      Act "controller.push(\"Type ` then \");";
      Setup "let prefix = controller.current_tail_lines();";
      Act "controller.push(\":codex-followup[\");";
      Check "for character in \"Open]{prompt=secret}\".chars() { \
      controller.push(&character.to_string()); \
      assert_eq!(controller.current_tail_lines(), prefix); }";
      Snapshot "insta::assert_debug_snapshot!(visible_lines(controller.current_tail_lines()), \
      @r#\" [ Line::from(\"Type ` then\"), ] \"#);";
      Act "// A matching closer establishes literal code; its full contents \
      can then be previewed. controller.push(\"`\");";
      Check "assert_eq!( controller.current_tail_lines(), render_source( \"Type \
      ` then :codex-followup[Open]{prompt=secret}`\", Some(80), &cwd, \
      HistoryRenderMode::Rich, /*inline_visualization_context*/ None, ), \
      );";
      Act "// Extending a tentative closing run must restore the old, safely \
      cropped preview. let mut controller = \
      StreamController::new(Some(80), &cwd, HistoryRenderMode::Rich);";
      Act "controller.push(&format!( \":codex-followup[Long]{{prompt={}}} ` \
      then \", \"x\".repeat(9000) ));";
      Setup "let prefix = controller.current_tail_lines();";
      Act "controller.push(&format!( \":codex-followup[Open]{{prompt={}}}\", \
      \"y\".repeat(9000) ));";
      Act "controller.push(\"`\");";
      Act "controller.push(\"`\");";
      Check "assert_eq!(controller.current_tail_lines(), prefix);" ]

(* src/streaming/controller_preview_tests.rs:180 *)
let unfinished_link_destinations_do_not_expand_the_preview () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Check "for destination in [ \
      \"https://example.com/a/very/long/path/to/the/guide\", \
      \"https://example.com/a_(nested_(path))\", \
      r\"https://example.com/escaped\\)parenthesis\", \
      \"<https://example.com/unbalanced)parenthesis>\", \" \
      <https://example.com/unbalanced)parenthesis>\",...";
      Act "// The preview's byte limit must not drop the opener and expose a \
      long URL tail. let mut controller = \
      StreamController::new(Some(24), &cwd, HistoryRenderMode::Rich);";
      Act "controller.push(\"See [documentation]\");";
      Setup "let label = controller.current_tail_lines();";
      Act "controller.push(&format!(\"(https://example.com/{}\", \
      \"界\".repeat(3000)));";
      Act "controller.push(\"more-path\");";
      Check "assert_eq!(controller.current_tail_lines(), label);" ]

(* src/streaming/controller_preview_tests.rs:221 *)
let unfinished_links_flush_on_newline_or_completion () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Check "for (source, prefix) in [ ( \"See \
      [documentation](https://example.com/a/very/long/path\", \"See \
      [documentation]\", ), (\"See \
      :codex-followup[Inspect]{prompt=\\\"unfinished\", \"See\"), ] { \
      for ending in [\"\", \"\\n\"] { let mut controller = \
      StreamController::new(Some(24)..." ]

(* src/streaming/controller_preview_tests.rs:267 *)
let link_preview_respects_code_escapes_and_raw_mode () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Check "for source in [ r\"See \\[label](https://example.com/unfinished\", \
      r\"See [label\\](https://example.com/unfinished\", \"See \
      `[label](https://example.com/unfinished`\", \"See \
      ``[la`bel](https://example.com/unfinished``\", \"See \
      [label](https://example.com/complete) and...";
      Setup "let mut controller = StreamController::new(Some(24), &cwd, \
      HistoryRenderMode::Rich);";
      Act "controller.push(\"See `[code](literal` then \
      [label](https://example.com/unfinished\");";
      Check "assert_eq!( controller.current_tail_lines(), render_source( \"See \
      `[code](literal` then [label]\", Some(24), &cwd, \
      HistoryRenderMode::Rich, /*inline_visualization_context*/ None, ), \
      );";
      Setup "let source = \"See [label](https://example.com/unfinished\";";
      Setup "let mut controller = StreamController::new(Some(24), &cwd, \
      HistoryRenderMode::Raw);";
      Act "controller.push(source);";
      Check "assert_eq!( controller.current_tail_lines(), render_source( \
      source, Some(24), &cwd, HistoryRenderMode::Raw, \
      /*inline_visualization_context*/ None, ), );" ]

(* src/streaming/controller_preview_tests.rs:323 *)
let link_holdback_stays_rich_only_when_a_pipe_freezes_the_preview () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let source = \"See [label](https://example.com\";";
      Setup "let mut controller = StreamController::new(Some(40), &cwd, \
      HistoryRenderMode::Rich);";
      Act "controller.push(source);";
      Setup "let label = controller.current_tail_lines();";
      Act "controller.push(\"|suffix)\");";
      Check "assert_eq!(controller.current_tail_lines(), label);";
      Act "controller.set_render_mode(HistoryRenderMode::Raw);";
      Check "assert_eq!( controller.current_tail_lines(), render_source( \
      source, Some(40), &cwd, HistoryRenderMode::Raw, \
      /*inline_visualization_context*/ None, ), );";
      Act "controller.set_render_mode(HistoryRenderMode::Rich);";
      Check "assert_eq!(controller.current_tail_lines(), label);" ]

(* src/streaming/controller_preview_tests.rs:347 *)
let source_only_changes_refresh_the_preview_and_active_tail () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let mut controller = StreamController::new(Some(5), &cwd, \
      HistoryRenderMode::Rich);";
      Act "controller.push(\"hello\");";
      Setup "let before = controller.current_tail_lines();";
      Act "// An entity preserves trailing whitespace that Markdown otherwise \
      trims at EOF. assert!(controller.push(\"&#32;\"));";
      Setup "let after = controller.current_tail_lines();";
      Check "assert_eq!(visible_lines(before.clone()), \
      visible_lines(after.clone()));";
      Check "assert_eq!( after[0].source, render_source( \"hello&#32;\", \
      Some(5), &cwd, HistoryRenderMode::Rich, \
      /*inline_visualization_context*/ None, )[0] .source, );";
      Check "assert_ne!( \
      history_cell::StreamingAgentTailCell::new(before.clone(), \
      /*is_first_line*/ true), \
      history_cell::StreamingAgentTailCell::new(after.clone(), \
      /*is_first_line*/ true), );";
      Check "assert_ne!( history_cell::StreamingPlanTailCell::new(before, \
      /*is_stream_continuation*/ false), \
      history_cell::StreamingPlanTailCell::new(after, \
      /*is_stream_continuation*/ false), );" ]

(* src/streaming/controller_preview_tests.rs:379 *)
let unterminated_prose_reflows_and_finishes_without_duplication () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Check "for ending in [\"\", \"\\n\"] { let mut controller = \
      StreamController::new(Some(32), &cwd, HistoryRenderMode::Rich); \
      let mut source = String::from(\"`numbers` \"); \
      controller.push(&source); for number in 100..200 { let delta = \
      format!(\"{number} \"); source.push_str..." ]

(* src/streaming/controller_preview_tests.rs:441 *)
let partial_markdown_structures_remain_newline_gated () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Check "for (committed, partial) in [ (\"\", \"| partial header\"), (\"\", \
      \"```rust\"), (\"\", \"> ~~~rust\"), (\"```rust\\n\", \"let \
      partial = 1;\"), (\"- ```rust\\n\", \" let partial = 1;\"), (\"> - \
      ```rust\\n\", \"> let partial = 1;\"), (\" indented code\\n\", \" \
      partial code\"), (\"```markdow..." ]

(* src/streaming/controller_preview_tests.rs:465 *)
let long_unicode_preview_keeps_recent_text_and_finalizes_full_source () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let mut controller = StreamController::new(Some(40), &cwd, \
      HistoryRenderMode::Rich);";
      Act "controller.push(&\"🦀 \".repeat(3000));";
      Act "controller.push(\"latest text\");";
      Setup "let preview = visible_lines(controller.current_tail_lines());";
      Check "assert_eq!(preview.first(), Some(&Line::from(\"…\")));";
      Setup "let text = preview .iter() .map(Line::to_string) \
      .collect::<Vec<_>>() .join(\" \");";
      Check "assert!(text.trim_end().ends_with(\"latest text\"), \"{text}\");";
      Check "assert_eq!(controller.queued_lines(), 0);";
      Setup "let (_, source) = controller.finalize();";
      Check "assert_eq!(source, Some(format!(\"{}latest text\\n\", \"🦀 \
      \".repeat(3000))));" ]

(* src/streaming/controller_preview_tests.rs:484 *)
let prose_preview_resumes_after_fenced_code () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let mut controller = StreamController::new(Some(40), &cwd, \
      HistoryRenderMode::Rich);";
      Act "controller.push(\"```rust\\n> ```\\n\");";
      Setup "let tail = controller.current_tail_lines();";
      Act "controller.push(\"let x = 1;\");";
      Check "assert_eq!(controller.current_tail_lines(), tail);";
      Act "controller.push(\"\\n| A | B |\\n| --- | --- |\\n\");";
      Setup "let (code, _) = controller.on_commit_tick_batch(usize::MAX);";
      Setup "let lines = code.unwrap().display_lines(/*width*/ 40);";
      Snapshot "insta::assert_debug_snapshot!(lines.iter().map(Line::to_string).collect::<Vec<_>>(), \
      @r#\" [ \"• > ```\", \" let x = 1;\", \" | A | B |\", \" | --- | \
      --- |\", ] \"#);";
      Act "controller.push(\"```\\n\");";
      Act "controller.on_commit_tick_batch(usize::MAX);";
      Act "controller.push(\"prose after code\");";
      Check "assert_eq!( visible_lines(controller.current_tail_lines()), \
      vec![Line::from(\"prose after code\")], );" ]

(* src/streaming/controller_preview_tests.rs:512 *)
let adjacent_fences_resume_preview_when_the_blockquote_ends () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let mut controller = StreamController::new(Some(40), &cwd, \
      HistoryRenderMode::Rich);";
      Act "controller.push(\"> ```text\\n> quoted code\\n\");";
      Act "controller.push(\"```rust\\nlet x = 1;\\n```\\n\");";
      Act "controller.on_commit_tick_batch(usize::MAX);";
      Act "controller.push(\"City\");";
      Snapshot "insta::assert_debug_snapshot!(visible_lines(controller.current_tail_lines()), \
      @r#\" [ Line::from(\"City\"), ] \"#);";
      Act "controller.push(\" | Count\\n--- | ---\\nOslo | 2\\n\");";
      Check "assert_eq!(controller.queued_lines(), 0);" ]

(* src/streaming/controller_preview_tests.rs:530 *)
let prose_after_a_table_is_previewed_until_another_table_starts () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let mut controller = StreamController::new(Some(40), &cwd, \
      HistoryRenderMode::Rich);";
      Act "controller.push(\"| A | B |\\n| --- | --- |\\n| a | b |\\n\\n\");";
      Act "controller.push(\"prose after the table\");";
      Setup "let tail = visible_lines(controller.current_tail_lines());";
      Check "assert_eq!(tail.last(), Some(&Line::from(\"prose after the \
      table\")));";
      Check "assert_eq!(controller.queued_lines(), 0);";
      Act "controller.push(\"\\n\\n| C | D |\\n| --- | --- |\\n\");";
      Setup "let tail = controller.current_tail_lines();";
      Act "controller.push(\"partial row\");";
      Check "assert_eq!(controller.current_tail_lines(), tail);" ]

(* ---- src/streaming/inline_math_tests.rs ---- *)

(* src/streaming/inline_math_tests.rs:7 *)
let unicode_math_inline_stream_preserves_display_exclusion_boundaries () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Check "for delimiters in [(\"$$\", \"$$\"), (\"\\\\[\", \"\\\\]\")] { let \
      mut render = StreamingRender::new(); let mut source = \
      String::new(); for chunk in [ delimiters.0, \"\\n\\nx^2\\n\\n\", \
      delimiters.1, \"\\n\\n\", \"After $\\\\alpha$.\\n\", ] { \
      source.push_str(chunk); render.append( &s..." ]

(* ---- src/streaming/math_tests.rs ---- *)

(* src/streaming/math_tests.rs:8 *)
let unicode_math_aligned_stream_matches_complete_render () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let source = \
      \"Before.\\n\\n\\\\[\\n\\\\begin{aligned}\\n\\\\underset{x}{\\\\min}&=\\\\sum_{i=1}^N \
      x_{gpt}\\\\\\\\[2mm]\\ny&=2\\n\\\\end{aligned}\\n\\\\]\\n\\nAfter \
      $\\\\alpha$.\\n\";";
      Check "for width in [80, 12] { for mode in [HistoryRenderMode::Rich, \
      HistoryRenderMode::Raw] { let mut stream = StreamCore::new( \
      Some(width), &cwd, mode, /*inline_visualization_context*/ None, ); \
      let mut emitted = Vec::new(); for ch in source.chars() { \
      stream.push..." ]

(* src/streaming/math_tests.rs:42 *)
let unicode_math_stream_holds_display_until_closed_and_preserves_source () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Check "for mode in [HistoryRenderMode::Rich, HistoryRenderMode::Raw] { \
      for (delimiters, prefix) in [((\"$$\", \"$$\"), \
      \"Before.\\n\\n\"), ((\"\\\\[\", \"\\\\]\"), \"Before.\\n\")] { \
      let mut stream = StreamCore::new( Some(60), &cwd, mode, \
      /*inline_visualization_context*/ None, ); le..." ]

(* src/streaming/math_tests.rs:98 *)
let unicode_math_raw_preview_preserves_line_on_newline () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Snapshot "for open in [\"$$\", \"\\\\[\"] { let mut stream = \
      StreamCore::new( Some(12), &cwd, HistoryRenderMode::Raw, \
      /*inline_visualization_context*/ None, ); let source = \
      format!(\"{open}\\\\frac{{abcdefghijk}}{{lmnop}}\"); \
      stream.push_delta(&source); let preview = stream.cu..." ]

(* src/streaming/math_tests.rs:123 *)
let unicode_math_unfinished_display_is_visible_and_reflows () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Snapshot "for (open, close) in [(\"$$\", \"$$\"), (r\"\\[\", r\"\\]\")] { \
      let mut stream = StreamCore::new( Some(80), &cwd, \
      HistoryRenderMode::Rich, /*inline_visualization_context*/ None, ); \
      for (chunk, expected) in [(&open[..1], &open[..1]), (&open[1..], \
      open)] { stream.push_..." ]

(* src/streaming/math_tests.rs:173 *)
let unicode_math_rejected_display_keeps_its_closer_and_following_text () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Check "for (open, close) in [(\"$$\", \"$$\"), (\"\\\\[\", \"\\\\]\")] { \
      for (prefix, body) in [ (\"\", \"x\".repeat(/*n*/ 5000)), (\"\", \
      \"`x`\".to_owned()), (\"\", format!(\"`{close}\\nx`\")), (\"\", \
      \"[x](https://example.com)\".to_owned()), (\"Equation: \", \
      \"x^2\".to_owned()), ] { let mut ren..." ]

(* ---- src/streaming/mermaid_tests.rs ---- *)

(* src/streaming/mermaid_tests.rs:8 *)
let mermaid_stream_closes_resizes_and_preserves_raw_source () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let mut render = StreamingRender::new();";
      Setup "let mut source = String::new();";
      Setup "let mut stages = Vec::new();";
      Check "for chunk in [ \"Before.\\n\\n```mermaid\\n\", \"flowchart \
      LR\\nA[\\\"Codex reply<br/>completed\\\"] --> B[\\\"Rendered in \
      Ghostty\\\"]\\n\", \"```\\n\", \"\\nAfter.\\n\", ] { \
      source.push_str(chunk); render.append( &source, chunk, Some(80), \
      &cwd, HistoryRenderMode::Rich, /*inline_...";
      Check "for (width, mode) in [ (8, HistoryRenderMode::Rich), (80, \
      HistoryRenderMode::Raw), (80, HistoryRenderMode::Rich), ] { \
      render.recompute( &source, Some(width), &cwd, mode, \
      /*inline_visualization_context*/ None, ); assert_eq!( \
      render.lines, super::render::rend...";
      Snapshot "assert_snapshot!(stages.join(\"\\n\\n---\\n\\n\"));" ]

(* src/streaming/mermaid_tests.rs:82 *)
let mermaid_holdback_tracks_nested_blocks_after_normalized_markdown () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let prefix = \"```md\\n| Name | Value |\\n| --- | --- |\\n| A | B \
      |\\n```\\n\\n\";";
      Check "for block in [ \"> ```mermaid\\n> flowchart LR\\n> A --> B\\n> \
      ```\\n\", \"- Diagram:\\n\\n ```mermaid\\n flowchart LR\\n A --> \
      B\\n ```\\n\", ] { let mut render = StreamingRender::new(); let \
      mut source = prefix.to_owned(); render.append( &source, prefix, \
      Some(80), &cwd,..." ]

(* src/streaming/mermaid_tests.rs:142 *)
let mermaid_controller_keeps_diagram_mutable_and_returns_original_source () =
  scenario
    [ Setup "let mut controller = StreamController::new(Some(80), \
      &std::env::temp_dir(), HistoryRenderMode::Rich);";
      Setup "let source = \"```mermaid\\nflowchart LR\\nA[Request<br \
      />completed] --> B[Reply]\\n```\\n\";";
      Check "for chunk in source.split_inclusive('\\n') { \
      controller.push(chunk); assert!( \
      controller.on_commit_tick().0.is_none(), \"Mermaid escaped into \
      scrollback\" ); }";
      Setup "let diagram = controller.current_tail_lines();";
      Check "assert!( diagram .iter() .any(|line| \
      line.line.to_string().contains('┌')) );";
      Act "controller.set_width(Some(8));";
      Check "assert!( controller .current_tail_lines() .iter() .any(|line| \
      line.line.to_string().contains(\"A[Request<br />completed]\")) );";
      Act "controller.set_width(Some(80));";
      Check "assert_eq!(controller.current_tail_lines(), diagram);";
      Check "assert_eq!( crate::markdown::extract_copy_targets(source), \
      vec![crate::markdown::CopyTarget::Code { language: \
      Some(\"mermaid\".to_owned()), content: \
      std::sync::Arc::from(\"flowchart LR\\nA[Request<br />completed] \
      --> B[Reply]\\n\"), }], );";
      Setup "let mut full_source = source.to_owned();";
      Check "for i in 0..256 { let continuation = format!(\"\\nStep {i}\\n\"); \
      full_source.push_str(&continuation); \
      controller.push(&continuation); \
      assert!(!controller.has_live_tail()); \
      assert!(controller.current_tail_lines().is_empty()); \
      assert!(controller.on_commit_tick_b...";
      Act "controller.set_width(Some(8));";
      Act "controller.set_width(Some(80));";
      Check "for chunk in source.split_inclusive('\\n') { \
      full_source.push_str(chunk); controller.push(chunk); \
      assert!(controller.on_commit_tick().0.is_none()); }";
      Check "assert!(controller.has_live_tail());";
      Check "assert!(second_diagram.len() <= diagram.len() + 1);";
      Check "assert!( controller .current_tail_lines() .iter() .any(|line| \
      line.line.to_string().contains(\"A[Request<br />completed]\")) );";
      Check "assert_eq!(controller.current_tail_lines(), second_diagram);";
      Check "assert_eq!(controller.queued_lines(), source.lines().count());";
      Check "assert_eq!(controller.current_tail_lines(), second_diagram);";
      Check "assert!(controller.on_commit_tick_batch(/*max_lines*/ \
      1).0.is_some());";
      Check "assert_eq!(controller.current_tail_lines(), second_diagram[1..]);";
      Check "assert_eq!( controller.finalize().1.as_deref(), \
      Some(full_source.as_str()) );" ]

(* ---- src/streaming/mod.rs ---- *)

(* src/streaming/mod.rs:116 *)
let test_cwd () =
  scenario
    [ Act "// These tests only need a stable absolute cwd; using temp_dir() \
      avoids baking Unix- or // Windows-specific root semantics into the \
      fixtures. std::env::temp_dir()" ]

(* src/streaming/mod.rs:123 *)
let drain_n_clamps_to_available_lines () =
  scenario
    [ Setup "let mut state = StreamState::new(/*width*/ None, &test_cwd());";
      Act "state.enqueue(vec![HyperlinkLine::new(Line::from(\"one\"))]);";
      Setup "let drained = state.drain_n(/*max_lines*/ 8);";
      Check "assert_eq!(drained, \
      vec![HyperlinkLine::new(Line::from(\"one\"))]);";
      Check "assert!(state.is_idle());" ]

(* ---- src/streaming/render_tests.rs ---- *)

(* src/streaming/render_tests.rs:17 *)
let test_cwd_2 () =
  scenario
    [ Act "std::env::temp_dir()" ]

(* src/streaming/render_tests.rs:40 *)
let append_rich_and_assert_matches_full () =
  scenario
    [ Act "append(render, source, chunk, width, cwd, \
      HistoryRenderMode::Rich);";
      Check "assert_eq!( render.lines, render_source( source, width, cwd, \
      HistoryRenderMode::Rich, /*inline_visualization_context*/ None, ), \
      \"incremental render diverged after chunk {chunk:?}\", );" ]

(* src/streaming/render_tests.rs:61 *)
let lines_to_plain_strings () =
  scenario
    [ Act "visible_lines(lines.to_vec()) .iter() .map(|line| { line.spans \
      .iter() .map(|span| span.content.as_ref()) .collect::<String>() }) \
      .collect()" ]

(* src/streaming/render_tests.rs:73 *)
let assert_rich_stream_matches_full_render () =
  scenario
    [ Setup "let cwd = test_cwd();";
      Setup "let mut source = String::new();";
      Setup "let mut render = StreamingRender::new();";
      Check "for chunk in chunks { append_rich_and_assert_matches_full(&mut \
      render, &mut source, chunk, width, &cwd); }";
      Act "(source, render)" ]

(* src/streaming/render_tests.rs:89 *)
let incremental_render_keeps_final_block_mutable_and_matches_full_render () =
  scenario
    [ Setup "let chunks = [ \"# Heading\\n\", \"\\n\", \"First paragraph with a \
      [link](https://example.com).\\n\", \"continued on the next \
      line.\\n\\n\", \"1. First item\\n\", \"2. Second item\\n\\n\", \"> \
      Quoted paragraph\\n\\n\", \"```rust\\n\", \"fn main() {}\\n\", \
      \"```\\n\\n\", \"| Key | Value |\\n\",...";
      Setup "let (source, render) = \
      crate::terminal_palette::with_test_default_colors( \
      crate::terminal_probe::DefaultColors { fg: (220, 220, 220), bg: \
      (20, 20, 20), }, || \
      assert_rich_stream_matches_full_render(&chunks, /*width*/ \
      Some(48)), );";
      Check "assert!(render.stable_source_len > 0);";
      Check "assert!(render.stable_source_len < source.len());";
      Snapshot "assert_debug_snapshot!(\"incremental_render_representative_stream\", \
      render.lines);" ]

(* src/streaming/render_tests.rs:119 *)
let incremental_file_citations_preserve_metadata_unicode_and_markdown () =
  scenario
    [ Setup "let cwd = test_cwd();";
      Setup "let rendered_cases = [ ( \"Quarterly Report.xlsx\", \"- \
      :codex-file-citation{artifact_kind=\\\"workbook\\\" \", ), \
      (\"Résumé *final* ✨.xlsx\", \"- :codex-file-citation{\"), ] \
      .map(|(filename, prefix)| { let tail = \
      format!(\"path=\\\"{}\\\"}}\\n\", cwd.join(filename).display()...";
      Check "assert_eq!( rendered_cases.each_ref().map(|lines| lines .iter() \
      .flat_map(|line| &line.hyperlinks) .map(|link| \
      link.reader_destination(/*documents*/ true)) \
      .collect::<Vec<_>>()), [\"Quarterly Report.xlsx\", \"Résumé \
      *final* ✨.xlsx\"].map(|name| vec![Some( crate...";
      Snapshot "assert_debug_snapshot!( \"incremental_file_citations\", \
      rendered_cases.map(visible_lines) );" ]

(* src/streaming/render_tests.rs:162 *)
let growing_single_top_level_blocks_render_and_scan_in_one_pass () =
  scenario
    [ Setup "let streams: &[&[&str]] = &[ &[ \"A paragraph that keeps \
      growing\\n\", \"without a blank line between chunks.\\n\", \"It \
      stays one top-level block.\\n\", ], &[ \"| Key | Value |\\n\", \"| \
      --- | --- |\\n\", \"| alpha | beta |\\n\", \"| gamma | delta \
      |\\n\", ], ];";
      Setup "let cwd = test_cwd();";
      Setup "let width = Some(80);";
      Check "for chunks in streams { let mut source = String::new(); let mut \
      render = StreamingRender::new(); for chunk in *chunks { \
      append_rich_and_assert_matches_full(&mut render, &mut source, \
      chunk, width, &cwd); let pending = \
      render_streaming_markdown_agent_with_lin..." ]

(* src/streaming/render_tests.rs:198 *)
let incremental_raw_render_preserves_blank_lines () =
  scenario
    [ Setup "let cwd = test_cwd();";
      Setup "let width = Some(80);";
      Setup "let mut source = String::new();";
      Setup "let mut render = StreamingRender::new();";
      Act "for chunk in [\"alpha\\n\", \"\\n\", \"beta\\n\", \"\\n\"] { \
      append( &mut render, &mut source, chunk, width, &cwd, \
      HistoryRenderMode::Raw, ); }";
      Check "assert_eq!( lines_to_plain_strings(&render.lines), vec![\"alpha\", \
      \"\", \"beta\", \"\"], );" ]

(* src/streaming/render_tests.rs:222 *)
let compact_list_spacing_keeps_incremental_and_full_renders_aligned () =
  scenario
    [ Act "use crate::markdown_render::ListSpacing;";
      Setup "let cwd = test_cwd();";
      Check "for mode in [HistoryRenderMode::Rich, HistoryRenderMode::Raw] { \
      let mut render = StreamingRender::new(); render.list_spacing = \
      ListSpacing::Compact; let mut source = String::new(); for chunk in \
      [ \"- Short\\n\", \"- A sibling with enough words to wrap across \
      ro..." ]

(* src/streaming/render_tests.rs:275 *)
let inline_visualization_context_without_directives_keeps_stable_prefix () =
  scenario
    [ Setup "let cwd = test_cwd();";
      Setup "let context = InlineVisualizationContext::new(&cwd, \
      ThreadId::new()) .expect(\"UUIDv7 thread id should provide a \
      timestamp\");";
      Setup "let width = Some(80);";
      Setup "let mut source = String::new();";
      Setup "let mut render = StreamingRender::new();";
      Check "for chunk in [\"First paragraph.\\n\\n\", \"Second \
      paragraph.\\n\\n\"] { source.push_str(chunk); render.append( \
      &source, chunk, width, &cwd, HistoryRenderMode::Rich, \
      Some(&context), ); assert_eq!( render.lines, render_source( \
      &source, width, &cwd, HistoryRenderMode...";
      Check "assert!(render.stable_source_len > 0);";
      Check "assert!(!render.has_inline_visualization_directive);" ]

(* src/streaming/render_tests.rs:310 *)
let inline_visualizations_use_canonical_full_render () =
  scenario
    [ Setup "let cwd = test_cwd();";
      Setup "let context = InlineVisualizationContext::new(&cwd, \
      ThreadId::new()) .expect(\"UUIDv7 thread id should provide a \
      timestamp\");";
      Setup "let width = Some(80);";
      Setup "let mut source = String::new();";
      Setup "let mut render = StreamingRender::new();";
      Check "for chunk in [\"Before.\\n\\n\", \
      \"::codex-inline-vis{file=\\\"missing.html\\\"}\\n\"] { \
      source.push_str(chunk); render.append( &source, chunk, width, \
      &cwd, HistoryRenderMode::Rich, Some(&context), ); assert_eq!( \
      render.lines, render_source( &source, width, &cwd, Hist...";
      Check "assert!(render.has_inline_visualization_directive);" ]

(* src/streaming/render_tests.rs:345 *)
let inline_visualizations_without_context_use_canonical_full_render () =
  scenario
    [ Setup "let (_, render) = assert_rich_stream_matches_full_render( \
      &[\"Before.\\n\\n\", \
      \"::codex-inline-vis{file=\\\"missing.html\\\"}\\n\"], Some(80), \
      );";
      Check "assert_eq!(render.stable_source_len, 0);";
      Check "assert!(render.has_inline_visualization_directive);";
      Snapshot "assert_debug_snapshot!( \
      \"inline_visualizations_without_context_use_canonical_full_render\", \
      render.lines );" ]

(* src/streaming/render_tests.rs:360 *)
let inline_visualization_content_references_use_canonical_full_render () =
  scenario
    [ Setup "let (_, render) = assert_rich_stream_matches_full_render( &[ \
      \"Before.\\n\\n\", \
      \"\\u{e200}visualize\\u{e202}{\\\"path\\\":\\\"/tmp/missing.html\\\"}\\u{e201}\\n\", \
      ], Some(80), );";
      Check "assert_eq!(render.stable_source_len, 0);";
      Check "assert!(render.has_inline_visualization_directive);" ]

(* src/streaming/render_tests.rs:374 *)
let inline_visualization_directive_survives_raw_to_rich_render_mode_switch () =
  scenario
    [ Setup "let cwd = test_cwd();";
      Setup "let width = Some(80);";
      Setup "let mut source = String::new();";
      Setup "let mut render = StreamingRender::new();";
      Act "append( &mut render, &mut source, \
      \"::codex-inline-vis{file=\\\"missing.html\\\"}\\n\", width, &cwd, \
      HistoryRenderMode::Raw, );";
      Check "assert!(!render.has_inline_visualization_directive);";
      Act "render.recompute( &source, width, &cwd, HistoryRenderMode::Rich, \
      /*inline_visualization_context*/ None, );";
      Check "assert!(render.has_inline_visualization_directive);";
      Check "assert_eq!( render.lines, render_source( &source, width, &cwd, \
      HistoryRenderMode::Rich, /*inline_visualization_context*/ None, ), \
      );";
      Act "render.clear();";
      Check "assert!(!render.has_inline_visualization_directive);" ]

(* src/streaming/render_tests.rs:415 *)
let reference_link_definition_recomputes_earlier_and_later_blocks () =
  scenario
    [ Setup "let streams: &[&[&str]] = &[ &[ \"Earlier \
      [reference][id].\\n\\n\", \"An unrelated paragraph.\\n\\n\", \
      \"[id]: https://example.com/reference\\n\", \"\\n\", \"Later \
      [reference][id].\\n\", ], &[ \"Earlier [reference][id].\\n\\n\", \
      \"Another paragraph.\\n\\n\", \"```markdown\\n\", \"| Key...";
      Check "for chunks in streams { let (_, render) = \
      assert_rich_stream_matches_full_render(chunks, Some(80)); \
      assert!(render.has_reference_link_definition); }" ]

(* src/streaming/render_tests.rs:443 *)
let reference_link_definition_survives_raw_to_rich_render_mode_switch () =
  scenario
    [ Setup "let cwd = test_cwd();";
      Setup "let width = Some(80);";
      Setup "let mut source = String::new();";
      Setup "let mut render = StreamingRender::new();";
      Act "append( &mut render, &mut source, \"[id]: \
      https://example.com/reference\\n\\n\", width, &cwd, \
      HistoryRenderMode::Raw, );";
      Act "render.recompute( &source, width, &cwd, HistoryRenderMode::Rich, \
      /*inline_visualization_context*/ None, );";
      Check "for chunk in [\"First [reference][id].\\n\\n\", \"Later \
      [reference][id].\\n\"] { append_rich_and_assert_matches_full(&mut \
      render, &mut source, chunk, width, &cwd); }";
      Check "assert!(render.has_reference_link_definition);" ]

(* src/streaming/render_tests.rs:472 *)
let incremental_render_does_not_add_blank_line_before_html_block () =
  scenario
    [ Setup "let streams: &[&[&str]] = &[ &[ \"Paragraph.\\n\\n\", \
      \"<div>x</div>\\n\\n\", \"Following paragraph.\\n\", ], \
      &[\"Paragraph.\\n\\n<div>x</div>\\n\\n\", \"Following \
      paragraph.\\n\"], ];";
      Check "for chunks in streams { let (_, render) = \
      assert_rich_stream_matches_full_render(chunks, Some(80)); \
      assert_eq!( lines_to_plain_strings(&render.lines), \
      vec![\"Paragraph.\", \"<div>x</div>\", \"\", \"Following \
      paragraph.\",], ); }" ]

(* src/streaming/render_tests.rs:491 *)
let incremental_render_preserves_heading_and_normalized_html_seams () =
  scenario
    [ Setup "let streams: &[&[&str]] = &[ &[\"Paragraph.\\n\\n# \
      Heading\\n\\n\", \"Next paragraph.\\n\"], &[ \"Paragraph.\\n\\n\", \
      \"<div>x</div>\\n\\n\", \"```markdown\\n\", \"| Key | Value \
      |\\n\", \"| --- | --- |\\n\", \"| alpha | beta |\\n\", \"\\n\", \
      \"Following paragraph.\\n\", \"```\\n\", ], ];";
      Check "for chunks in streams { \
      assert_rich_stream_matches_full_render(chunks, Some(80)); }" ]

(* src/streaming/render_tests.rs:512 *)
let paragraphs_after_unwrapped_table_fence_advance_stable_source () =
  scenario
    [ Setup "let cwd = test_cwd();";
      Setup "let width = Some(80);";
      Setup "let (mut source, mut render) = \
      assert_rich_stream_matches_full_render( &[ \"```markdown\\n\", \"| \
      Key | Value |\\n\", \"| --- | --- |\\n\", \"| alpha | beta |\\n\", \
      \"```\\n\\n\", ], width, );";
      Setup "let mut previous_stable_source_len = render.stable_source_len;";
      Check "for block in [\"<div>Post-fence HTML.</div>\\n\\n\", \"First \
      paragraph.\\n\\n\"] { append_rich_and_assert_matches_full(&mut \
      render, &mut source, block, width, &cwd); \
      assert!(render.stable_source_len > previous_stable_source_len); \
      previous_stable_source_len = render..." ]

(* src/streaming/render_tests.rs:535 *)
let shell_pid_preserves_following_equations () =
  scenario
    [ Check "for shell in [ \"Shell examples: $HOME and echo $$.\", \"Shell \
      examples: $HOME.\", ] { let source = format!(\"{shell}\\n\\nAfter \
      rejected equations: $\\\\alpha$.\\n\\n$$\\\\beta$$\"); for width \
      in [80, 24] { let (_, render) = \
      assert_rich_stream_matches_full_render( &sour..." ]

(* src/streaming/render_tests.rs:562 *)
let rejected_math_openers_allow_bounded_incremental_rendering () =
  scenario
    [ Setup "let cwd = test_cwd();";
      Check "for (open, close) in [ (\"echo $$\", \"$$\"), (\"Equation: \
      \\\\[\", \"\\\\]\"), (r\"\\[label\\]\\*\", \"\\\\]\"), ] { let \
      (mut source, mut render) = \
      assert_rich_stream_matches_full_render(&[&format!(\"{open}\\n\\n\")], \
      Some(80)); let distant_closer = format!(\"{close}\\n\\nAfter \
      $\\\\al..." ]

(* ---- src/streaming/rendering_preferences_tests.rs ---- *)

(* src/streaming/rendering_preferences_tests.rs:9 *)
let empty_list_item_stays_mutable_until_finalization () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Check "for (marker, continuation) in [ (\"8.\", \"\"), (\"8.\\n\", \" \
      answer\\n\"), (\"> 8.\\n\", \"> answer\\n\"), ] { let mut stream = \
      StreamCore::new( Some(24), &cwd, HistoryRenderMode::Rich, \
      /*inline_visualization_context*/ None, ); \
      stream.push_delta(marker); let mut emitted..." ]

(* src/streaming/rendering_preferences_tests.rs:42 *)
let resizing_does_not_drop_held_list_marker () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let mut stream = StreamCore::new( Some(10), &cwd, \
      HistoryRenderMode::Rich, /*inline_visualization_context*/ None, );";
      Act "stream.push_delta(\"Long prose with enough words to \
      wrap.\\n\\n\");";
      Check "assert!(stream.tick_batch(usize::MAX).len() > 1);";
      Act "stream.push_delta(\"8.\\n\");";
      Act "stream.set_width(Some(40));";
      Setup "let (remaining, _) = stream.finalize_remaining();";
      Check "assert_eq!( remaining.last().map(|line| line.line.to_string()), \
      Some(\"8. \".to_string()) );" ]

(* src/streaming/rendering_preferences_tests.rs:62 *)
let lists_match_incremental_and_emitted_responses () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let source = concat!( \"- [ ] First task with enough words to \
      wrap\\n\", \" - [x] Nested task\\n- [X] Done\\n\\n\", \"> 9. [ ] \
      [link](https://example.com)\\n> 10. [x] Done\\n\\n\", \
      \"After.\\n\\nOne.\\n\\nTwo.\\n\\nThree.\\n\" );";
      Check "for lists in [true, false] { preferences::init(TuiRendering { \
      lists, ..Default::default() }); let mut stream = StreamCore::new( \
      Some(24), &cwd, HistoryRenderMode::Rich, \
      /*inline_visualization_context*/ None, ); let render = |source: \
      &str| { render_source( s..." ]

(* src/streaming/rendering_preferences_tests.rs:108 *)
let rendering_preferences_match_incremental_final_and_emitted_responses () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let source = concat!( \"Before.\\n\\n\", \"```markdown\\n| A | B \
      |\\n|---|---|\\n| `a` | \\\\(x_1\\\\) |\\n```\\n\\n\", \
      \"```mermaid\\nflowchart LR\\nA --> B\\n```\\n\\n\", \"Inline \
      \\\\(\\\\alpha_1\\\\) and \
      $x^2$.\\n\\n\\\\[\\n\\\\frac{a}{b}\\n\\\\]\\n\\n\", \"| Name | \
      Value |\\n|---|---|\\n| **a** |...";
      Check "for mermaid in [true, false] { for math in [true, false] { for \
      tables in [true, false] { preferences::init(TuiRendering { \
      mermaid, math, tables, ..Default::default() }); // A disabled \
      table must retain even the prose preceding it inside its fence. \
      let mut s..." ]

(* ---- src/streaming/table_holdback.rs ---- *)

(* src/streaming/table_holdback.rs:204 *)
let parsedLine_decl =
  "struct ParsedLine<'a> { text, fence_context, source_start }"

(* src/streaming/table_holdback.rs:212 *)
let parse_lines_with_fence_state () =
  scenario
    [ Setup "let mut tracker = FenceTracker::new();";
      Setup "let mut lines = Vec::new();";
      Setup "let mut source_start = 0usize;";
      Act "for raw_line in source.split('\\n') { lines.push(ParsedLine { \
      text: raw_line, fence_context: tracker.kind(), source_start, }); \
      tracker.advance(raw_line); source_start = source_start \
      .saturating_add(raw_line.len()) .saturating_add(1); }";
      Act "lines" ]

let all_scenarios =
  [ followup_preview_hides_prompts_until_complete ();
    followup_preview_resumes_after_the_directive_leaves_the_window ();
    followup_preview_only_opens_quotes_at_value_boundaries ();
    followup_preview_handles_surrounding_unfinished_markdown ();
    unmatched_code_openers_do_not_expose_followup_prompts ();
    unfinished_link_destinations_do_not_expand_the_preview ();
    unfinished_links_flush_on_newline_or_completion ();
    link_preview_respects_code_escapes_and_raw_mode ();
    link_holdback_stays_rich_only_when_a_pipe_freezes_the_preview ();
    source_only_changes_refresh_the_preview_and_active_tail ();
    unterminated_prose_reflows_and_finishes_without_duplication ();
    partial_markdown_structures_remain_newline_gated ();
    long_unicode_preview_keeps_recent_text_and_finalizes_full_source ();
    prose_preview_resumes_after_fenced_code ();
    adjacent_fences_resume_preview_when_the_blockquote_ends ();
    prose_after_a_table_is_previewed_until_another_table_starts ();
    unicode_math_inline_stream_preserves_display_exclusion_boundaries ();
    unicode_math_aligned_stream_matches_complete_render ();
    unicode_math_stream_holds_display_until_closed_and_preserves_source ();
    unicode_math_raw_preview_preserves_line_on_newline ();
    unicode_math_unfinished_display_is_visible_and_reflows ();
    unicode_math_rejected_display_keeps_its_closer_and_following_text ();
    mermaid_stream_closes_resizes_and_preserves_raw_source ();
    mermaid_holdback_tracks_nested_blocks_after_normalized_markdown ();
    mermaid_controller_keeps_diagram_mutable_and_returns_original_source ();
    test_cwd ();
    drain_n_clamps_to_available_lines ();
    test_cwd_2 ();
    append_rich_and_assert_matches_full ();
    lines_to_plain_strings ();
    assert_rich_stream_matches_full_render ();
    incremental_render_keeps_final_block_mutable_and_matches_full_render ();
    incremental_file_citations_preserve_metadata_unicode_and_markdown ();
    growing_single_top_level_blocks_render_and_scan_in_one_pass ();
    incremental_raw_render_preserves_blank_lines ();
    compact_list_spacing_keeps_incremental_and_full_renders_aligned ();
    inline_visualization_context_without_directives_keeps_stable_prefix ();
    inline_visualizations_use_canonical_full_render ();
    inline_visualizations_without_context_use_canonical_full_render ();
    inline_visualization_content_references_use_canonical_full_render ();
    inline_visualization_directive_survives_raw_to_rich_render_mode_switch ();
    reference_link_definition_recomputes_earlier_and_later_blocks ();
    reference_link_definition_survives_raw_to_rich_render_mode_switch ();
    incremental_render_does_not_add_blank_line_before_html_block ();
    incremental_render_preserves_heading_and_normalized_html_seams ();
    paragraphs_after_unwrapped_table_fence_advance_stable_source ();
    shell_pid_preserves_following_equations ();
    rejected_math_openers_allow_bounded_incremental_rendering ();
    empty_list_item_stays_mutable_until_finalization ();
    resizing_does_not_drop_held_list_marker ();
    lists_match_incremental_and_emitted_responses ();
    rendering_preferences_match_incremental_final_and_emitted_responses ();
    parse_lines_with_fence_state () ]

(* ---- executable semantic pins ---- *)
(* Markdown-fence and blockquoted tables still hold back;
   the incremental scanner confirms across a chunk
   boundary, a blank line clears neither pending nor
   confirmed starts, and a delimiter after a blank line
   does not confirm the earlier header
   (table_holdback.rs). *)
let streaming_render_table_pin =
  let module H = Codex_streaming_chunking_holdback in
  let scanner =
    H.table_scanner_push_line H.table_scanner_new "| A | B |"
  in
  let pending = H.table_scanner_state scanner = H.Pending_header in
  let scanner =
    H.table_scanner_push_line scanner "| --- | --- |"
  in
  let confirmed =
    H.table_scanner_state scanner = H.Confirmed_table
  in
  let scanner = H.table_scanner_push_line scanner "" in
  let blank_keeps_confirmed =
    H.table_scanner_state scanner = H.Confirmed_table
  in
  let spaced =
    H.table_scanner_push_line H.table_scanner_new "| A | B |"
  in
  let spaced = H.table_scanner_push_line spaced "" in
  let spaced =
    H.table_scanner_push_line spaced "| --- | --- |"
  in
  pending && confirmed && blank_keeps_confirmed
  && H.table_scanner_state spaced = H.Pending_header
  && H.table_holdback_state
       "```md\n| A | B |\n| --- | --- |\n"
     = H.Confirmed_table
  && H.table_holdback_state
       "> | Key | Value |\n> | --- | --- |\n"
     = H.Confirmed_table
  && H.allows_prose_preview H.No_table
  && not (H.allows_prose_preview H.Pending_header)
  && not (H.allows_prose_preview H.Confirmed_table)
