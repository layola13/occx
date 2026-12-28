(* codex markdown stream migration motion checks: body transcription.
   Upstream: markdown streaming, model migration and reduced-motion tests
   at 52baeae (38 declarations), as ordered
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

(* ---- src/markdown_stream.rs ---- *)

(* src/markdown_stream.rs:131 *)
let commit_complete_lines () =
  scenario
    [ Setup "let Some(commit_end) = self.buffer.rfind('\\n').map(|idx| idx  \
       + 1) else";
      Act "return Vec::new();";
      Act "if commit_end <= self.committed_source_len";
      Act "return Vec::new();";
      Setup "let source = self.buffer[..commit_end].to_string();";
      Setup "let mut rendered: Vec<Line<'static>> = Vec::new();";
      Act "markdown::append_markdown(&source, self.width, Some(self.cwd.a \
       s_path()), &mut rendered);" ]

(* src/markdown_stream.rs:166 *)
let finalize_and_drain () =
  scenario
    [ Setup "let mut source = self.buffer.clone();";
      Act "if source.is_empty()";
      Act "self.clear();";
      Act "return Vec::new();";
      Act "if !source.ends_with('\\n')";
      Act "source.push('\\n');";
      Act "tracing::debug!( raw_len = self.buffer.len(), source_len = sou \
       rce.len(), \"markdown finalize (raw length: {}, render..." ]

(* src/markdown_stream.rs:200 *)
let test_cwd () =
  scenario
    [ Act "std::env::temp_dir()" ]

(* src/markdown_stream.rs:207 *)
let simulate_stream_markdown_for_tests () =
  scenario
    [ Setup "let mut collector = MarkdownStreamCollector::new( None, &test_ \
       cwd());";
      Setup "let mut out = Vec::new();";
      Act "for d in deltas";
      Act "collector.push_delta(d);";
      Act "if d.contains('\\n')";
      Act "out.extend(collector.commit_complete_lines());";
      Act "if finalize" ]

(* src/markdown_stream.rs:233 *)
let no_commit_until_newline () =
  scenario
    [ Setup "let mut c = super::MarkdownStreamCollector::new( None, &super: \
       :test_cwd());";
      Act "c.push_delta(\"Hello, world\");";
      Setup "let out = c.commit_complete_lines();";
      Check "assert!(out.is_empty(), \"should not commit without newline\") \
       ;";
      Act "c.push_delta(\"!\\n\");";
      Setup "let out2 = c.commit_complete_lines();";
      Check "assert_eq!(out2.len(), 1, \"one completed line after newline\" \
       );" ]

(* src/markdown_stream.rs:244 *)
let finalize_commits_partial_line () =
  scenario
    [ Setup "let mut c = super::MarkdownStreamCollector::new( None, &super: \
       :test_cwd());";
      Act "c.push_delta(\"Line without newline\");";
      Setup "let out = c.finalize_and_drain();";
      Check "assert_eq!(out.len(), 1);" ]

(* src/markdown_stream.rs:252 *)
let e2e_stream_blockquote_simple_follows_theme () =
  scenario
    [ Setup "let out = super::simulate_stream_markdown_for_tests(&[\"> Hell \
       o\\n\"], true);";
      Check "assert_eq!(out.len(), 1);";
      Setup "let l = &out[0];";
      Check "assert_eq!( l.style.fg, foreground_style_for_scopes(&[\"markup \
       .quote\"]) .unwrap() .fg .map(|color| crate::style::rea..." ]

(* src/markdown_stream.rs:268 *)
let e2e_stream_blockquote_nested_follows_theme () =
  scenario
    [ Setup "let out = super::simulate_stream_markdown_for_tests( &[\"> Lev \
       el 1\\n>> Level 2\\n\"], true, );";
      Setup "let non_blank: Vec<_> = out .into_iter() .filter(|l| { let s = \
        l.to_string(); let t = s.trim(); !(t.is_empty() || t...";
      Check "assert_eq!(non_blank.len(), 2);";
      Setup "let expected_color = foreground_style_for_scopes(&[\"markup.qu \
       ote\"]) .unwrap() .fg .map(|color| crate::style::readab...";
      Check "assert_eq!( [non_blank[0].style.fg, non_blank[1].style.fg], [e \
       xpected_color; 2] );" ]

(* src/markdown_stream.rs:295 *)
let e2e_stream_blockquote_with_list_items_follows_theme () =
  scenario
    [ Setup "let out = super::simulate_stream_markdown_for_tests( &[\"> - i \
       tem 1\\n> - item 2\\n\"], true, );";
      Check "assert_eq!(out.len(), 2);";
      Setup "let expected_color = foreground_style_for_scopes(&[\"markup.qu \
       ote\"]) .unwrap() .fg .map(|color| crate::style::readab...";
      Check "assert_eq!([out[0].style.fg, out[1].style.fg], [expected_color \
       ; 2]);" ]

(* src/markdown_stream.rs:309 *)
let e2e_stream_nested_mixed_lists_ordered_marker_uses_terminal_palette () =
  scenario
    [ Setup "let md = [ \"1. First\\n\", \" - Second level\\n\", \" 1. Thir \
       d level (ordered)\\n\", \" - Fourth level (bullet)\\n\", \" -  \
       Fift...";
      Setup "let out = super::simulate_stream_markdown_for_tests(&md, true) \
       ;";
      Setup "let find_idx = out.iter().position(|l| { l.spans .iter() .map( \
       |s| s.content.clone()) .collect::<String>() .contains...";
      Setup "let idx = find_idx.expect(\"expected third-level ordered line \
       \");";
      Setup "let line = &out[idx];";
      Setup "let has_accent = line .spans .iter() .any(|s| s.style.fg == So \
       me(Color::LightBlue));";
      Check "assert!( has_accent, \"expected an ordered-list marker span wi \
       th LightBlue on: {line:?}\" );" ]

(* src/markdown_stream.rs:340 *)
let e2e_stream_blockquote_wrap_preserves_theme_style () =
  scenario
    [ Setup "let long = \"> This is a very long quoted line that should wra \
       p across multiple columns to verify style preservation.\";";
      Setup "let out = super::simulate_stream_markdown_for_tests(&[long, \" \
       \\n\"], true);";
      Setup "let wrapped = crate::wrapping::word_wrap_lines( out.iter(), cr \
       ate::wrapping::RtOptions::new( 24), );";
      Setup "let non_blank: Vec<_> = wrapped .into_iter() .filter(|l| !l.to \
       _string().trim().is_empty()) .collect();";
      Check "assert!( non_blank.len() >= 2, \"expected wrapped blockquote t \
       o span multiple lines\" );";
      Setup "let expected_color = foreground_style_for_scopes(&[\"markup.qu \
       ote\"]) .unwrap() .fg .map(|color| crate::style::readab...";
      Check "assert_eq!( l.spans[0].style.fg, expected_color, \"wrapped lin \
       e {i} should preserve the adapted quote style\" );" ]

(* src/markdown_stream.rs:370 *)
let heading_starts_on_new_line_when_following_paragraph () =
  scenario
    [ Setup "let mut c = super::MarkdownStreamCollector::new( None, &super: \
       :test_cwd());";
      Act "c.push_delta(\"Hello.\\n\");";
      Setup "let out1 = c.commit_complete_lines();";
      Check "assert_eq!( out1.len(), 1, \"first commit should contain only  \
       the paragraph line, got {}: {:?}\", out1.len(), s1 );";
      Check "assert_eq!( s2, vec![\"\", \"## Heading\"], \"expected a blank \
        separator then the heading line\" );";
      Check "assert_eq!(line_to_string(&out1[0]), \"Hello.\");";
      Check "assert_eq!(line_to_string(&out2[1]), \"## Heading\");" ]

(* src/markdown_stream.rs:425 *)
let heading_not_inlined_when_split_across_chunks () =
  scenario
    [ Setup "let mut c = super::MarkdownStreamCollector::new( None, &super: \
       :test_cwd());";
      Act "c.push_delta(\"Sounds good!\");";
      Check "assert!(c.commit_complete_lines().is_empty());";
      Act "c.push_delta(\"\\n## Adding Bird subcommand\");";
      Check "assert_eq!( s1, vec![\"Sounds good!\"], \"expected paragraph f \
       ollowed by blank separator before heading chunk\" );";
      Check "assert_eq!( s2, vec![\"\", \"## Adding Bird subcommand\"], \"e \
       xpected the heading line only on the final commit\" );";
      Check "assert_eq!( rendered_strings, vec![\"Hello.\"], \"unexpected m \
       arkdown lines: {rendered_strings:?}\" );" ]

(* src/markdown_stream.rs:498 *)
let lines_to_plain_strings () =
  scenario
    [ Act "lines .iter() .map(|l| { l.spans .iter() .map(|s| s.content.cl \
       one()) .collect::<Vec<_>>() .join(\"\") }) .collect()" ]

(* src/markdown_stream.rs:512 *)
let table_header_commits_without_holdback () =
  scenario
    [ Setup "let mut c = super::MarkdownStreamCollector::new( None, &super: \
       :test_cwd());";
      Act "c.push_delta(\"| A | B |\\n\");";
      Setup "let out1 = c.commit_complete_lines();";
      Setup "let out1_str = lines_to_plain_strings(&out1);";
      Check "assert_eq!(out1_str, vec![\"| A | B |\".to_string()]);";
      Check "assert!( !out_str.is_empty(), \"expected output to continue co \
       mmitting after delimiter: {out_str:?}\" );";
      Check "assert!( !out2.is_empty(), \"expected output to continue commi \
       tting after body row\" );" ]

(* src/markdown_stream.rs:539 *)
let pipe_text_without_table_prefix_is_not_delayed () =
  scenario
    [ Setup "let mut c = super::MarkdownStreamCollector::new( None, &super: \
       :test_cwd());";
      Act "c.push_delta(\"Escaped pipe in text: a | b | c\\n\");";
      Setup "let out = c.commit_complete_lines();";
      Setup "let out_str = lines_to_plain_strings(&out);";
      Check "assert_eq!(out_str, vec![\"Escaped pipe in text: a | b | c\".t \
       o_string()]);" ]

(* src/markdown_stream.rs:548 *)
let lists_and_fences_commit_without_duplication () =
  scenario
    [ Check "assert_streamed_equals_full(&[\"- a\\n- \", \"b\\n- c\\n\"]).a \
       wait;";
      Check "assert_streamed_equals_full(&[\"```\", \"\\nco\", \"de 1\\ncod \
       e 2\\n\", \"```\\n\"]).await;" ]

(* src/markdown_stream.rs:557 *)
let utf8_boundary_safety_and_wide_chars () =
  scenario
    [ Setup "let input = \"🙂🙂🙂\\n汉字漢字\\nA\\u{0003}0\\u{0304}\\n\";";
      Setup "let deltas = vec![ \"🙂\", \"🙂\", \"🙂\\n汉\", \"字漢\", \"字\\nA\", \
        \"\\u{0003}\", \"0\", \"\\u{0304}\", \"\\n\", ];";
      Setup "let streamed = simulate_stream_markdown_for_tests(&deltas, tru \
       e);";
      Setup "let streamed_str = lines_to_plain_strings(&streamed);";
      Setup "let mut rendered_all: Vec<ratatui::text::Line<'static>> = Vec: \
       :new();";
      Setup "let test_cwd = super::test_cwd();";
      Check "assert_eq!( streamed_str, rendered_all_str, \"utf8/wide-char s \
       treaming should equal full render without duplication ..." ]

(* src/markdown_stream.rs:592 *)
let e2e_stream_deep_nested_third_level_marker_uses_terminal_palette () =
  scenario
    [ Setup "let md = \"1. First\\n - Second level\\n 1. Third level (order \
       ed)\\n - Fourth level (bullet)\\n - Fifth level to test in...";
      Setup "let streamed = super::simulate_stream_markdown_for_tests(&[md] \
       , true);";
      Setup "let streamed_strs = lines_to_plain_strings(&streamed);";
      Setup "let target_suffix = \"1. Third level (ordered)\";";
      Check "assert!( !line.spans.is_empty(), \"expected non-empty spans fo \
       r the third-level line\" );";
      Check "assert_eq!( marker_span.style.fg, Some(Color::LightBlue), \"ex \
       pected LightBlue 3rd-level ordered marker, got {:?}\", ...";
      Check "assert_eq!( content_fg.flatten(), None, \"expected default col \
       or for 3rd-level content, got {content_fg:?}\" );" ]

(* src/markdown_stream.rs:641 *)
let empty_fenced_block_is_dropped_and_separator_preserved_before_heading () =
  scenario
    [ Setup "let deltas = vec![\"```bash\\n```\\n\", \"## Heading\\n\"];";
      Setup "let streamed = simulate_stream_markdown_for_tests(&deltas, tru \
       e);";
      Setup "let texts = lines_to_plain_strings(&streamed);";
      Check "assert!( texts.iter().all(|s| !s.contains(\"```\")), \"no fenc \
       e markers expected: {texts:?}\" );";
      Check "assert!( texts.iter().any(|s| s == \"## Heading\"), \"expected \
        heading line: {texts:?}\" );" ]

(* src/markdown_stream.rs:659 *)
let paragraph_then_empty_fence_then_heading_keeps_heading_on_new_line () =
  scenario
    [ Setup "let deltas = vec![\"Para.\\n\", \"```\\n```\\n\", \"## Title\\ \
       n\"];";
      Setup "let streamed = simulate_stream_markdown_for_tests(&deltas, tru \
       e);";
      Setup "let texts = lines_to_plain_strings(&streamed);";
      Setup "let para_idx = match texts.iter().position(|s| s == \"Para.\")";
      Act "Some(i) => i, None => panic!(\"para present\"),";
      Setup "let head_idx = match texts.iter().position(|s| s == \"## Title \
       \")";
      Check "assert!( head_idx > para_idx, \"heading should not merge with  \
       paragraph: {texts:?}\" );" ]

(* src/markdown_stream.rs:678 *)
let loose_list_with_split_dashes_matches_full_render () =
  scenario
    [ Setup "let deltas = vec![\"- item.\\n\\n\", \"-\"];";
      Setup "let streamed = simulate_stream_markdown_for_tests(&deltas, tru \
       e);";
      Setup "let streamed_strs = lines_to_plain_strings(&streamed);";
      Setup "let full: String = deltas.iter().copied().collect();";
      Setup "let mut rendered_all: Vec<ratatui::text::Line<'static>> = Vec: \
       :new();";
      Setup "let test_cwd = super::test_cwd();";
      Check "assert_eq!( streamed_strs, rendered_all_strs, \"streamed outpu \
       t should match full render without dangling '-' lines\" );" ]

(* src/markdown_stream.rs:704 *)
let loose_vs_tight_list_items_streaming_matches_full () =
  scenario
    [ Setup "let deltas = vec![ \"\\n\\n\", \"Loose\", \" vs\", \".\", \" t \
       ight\", \" list\", \" items\", \":\\n\", \"1\", \".\", \" Tigh \
       t\", \" item\", \"\\...";
      Setup "let streamed = simulate_stream_markdown_for_tests(&deltas, tru \
       e);";
      Setup "let streamed_strs = lines_to_plain_strings(&streamed);";
      Setup "let full: String = deltas.iter().copied().collect();";
      Setup "let mut rendered_all: Vec<ratatui::text::Line<'static>> = Vec: \
       :new();";
      Setup "let test_cwd = super::test_cwd();";
      Check "assert_eq!( streamed_strs, expected, \"expected exact rendered \
        lines for loose/tight section\" );" ]

(* src/markdown_stream.rs:811 *)
let assert_streamed_equals_full () =
  scenario
    [ Setup "let streamed = simulate_stream_markdown_for_tests(deltas, true \
       );";
      Setup "let streamed_strs = lines_to_plain_strings(&streamed);";
      Setup "let full: String = deltas.iter().copied().collect();";
      Setup "let mut rendered: Vec<ratatui::text::Line<'static>> = Vec::new \
       ();";
      Setup "let test_cwd = super::test_cwd();";
      Act "crate::markdown::append_markdown( &full, None, Some(test_cwd.a \
       s_path()), &mut rendered, );";
      Check "assert_eq!(streamed_strs, rendered_strs, \"full:\\n---\\n{full \
       }\\n---\");" ]

(* src/markdown_stream.rs:828 *)
let fuzz_class_bullet_duplication_variant_1 () =
  scenario
    [ Check "assert_streamed_equals_full(&[ \"aph.\\n- let one\\n- bull\",  \
       \"et two\\n\\n second paragraph \\n\", ]) .await;" ]

(* src/markdown_stream.rs:837 *)
let fuzz_class_bullet_duplication_variant_2 () =
  scenario
    [ Check "assert_streamed_equals_full(&[ \"- e\\n c\", \"e\\n- bullet tw \
       o\\n\\n second paragraph in bullet two\\n\", ]) .await;" ]

(* src/markdown_stream.rs:846 *)
let streaming_html_block_then_text_matches_full () =
  scenario
    [ Check "assert_streamed_equals_full(&[ \"HTML block:\\n\", \"<div>inli \
       ne block</div>\\n\", \"more stuff\\n\", ]) .await;" ]

(* src/markdown_stream.rs:856 *)
let table_like_lines_inside_fenced_code_are_not_held () =
  scenario
    [ Check "assert_streamed_equals_full(&[\"```\\n\", \"| a | b |\\n\", \" \
       ```\\n\"]).await;" ]

(* src/markdown_stream.rs:861 *)
let collector_source_chunks_round_trip_into_agent_fence_unwrapping () =
  scenario
    [ Setup "let deltas = [ \"```md\\n\", \"| A | B |\\n\", \"|---|---|\\n \
       \", \"| 1 | 2 |\\n\", \"```\\n\", ];";
      Setup "let mut collector = super::MarkdownStreamCollector::new( None, \
        &super::test_cwd());";
      Setup "let mut committed_source = String::new();";
      Act "for delta in deltas";
      Check "assert_eq!(collector.committed_source(), committed_source);";
      Check "assert!( rendered_strs.iter().any(|line| line.contains('━')),  \
       \"expected markdown-fenced table to render with a sepa...";
      Check "assert!( !rendered_strs.iter().any(|line| line.trim() == \"| A \
        | B |\"), \"did not expect raw table header after markd..." ]

(* src/markdown_stream.rs:899 *)
let finalizing_empty_collector_returns_empty_source () =
  scenario
    [ Setup "let mut collector = super::MarkdownStreamCollector::new( None, \
        &super::test_cwd());";
      Check "assert_eq!(collector.finalize_and_take_source(), String::new() \
       );" ]

(* ---- src/model_migration.rs ---- *)

(* src/model_migration.rs:426 *)
let prompt_snapshot () =
  scenario
    [ Setup "let width: u16 = 60;";
      Setup "let height: u16 = 28;";
      Setup "let backend = VT100Backend::new(width, height);";
      Setup "let mut terminal = Terminal::with_options(backend).expect(\"te \
       rminal\");";
      Act "terminal.set_viewport_area(Rect::new(0, 0, width, height));";
      Setup "let screen = ModelMigrationScreen::new( FrameRequester::test_d \
       ummy(), migration_copy_for_models( \"gpt-5.1-codex-min...";
      Snapshot "assert_snapshot!(\"model_migration_prompt\", terminal.backend( \
       ));" ]

(* src/model_migration.rs:460 *)
let prompt_snapshot_gpt5_family () =
  scenario
    [ Setup "let backend = VT100Backend::new( 65, 22);";
      Setup "let mut terminal = Terminal::with_options(backend).expect(\"te \
       rminal\");";
      Act "terminal.set_viewport_area(Rect::new(0, 0, 65, 22));";
      Setup "let screen = ModelMigrationScreen::new( FrameRequester::test_d \
       ummy(), migration_copy_for_models( \"gpt-5\", \"gpt-5.1\"...";
      Setup "let mut frame = terminal.get_frame();";
      Act "frame.render_widget_ref(&screen, frame.area());";
      Snapshot "assert_snapshot!(\"model_migration_prompt_gpt5_family\", termi \
       nal.backend());" ]

(* src/model_migration.rs:487 *)
let escape_key_accepts_prompt () =
  scenario
    [ Setup "let mut screen = ModelMigrationScreen::new( FrameRequester::te \
       st_dummy(), migration_copy_for_models( \"gpt-old\", \"gp...";
      Act "screen.handle_key(KeyEvent::new( KeyCode::Esc, crossterm::even \
       t::KeyModifiers::NONE, ));";
      Check "assert!(screen.is_done());";
      Check "assert!(matches!( screen.outcome(), super::ModelMigrationOutco \
       me::Accepted ));" ]

(* src/model_migration.rs:516 *)
let selecting_use_existing_model_rejects_upgrade () =
  scenario
    [ Setup "let mut screen = ModelMigrationScreen::new( FrameRequester::te \
       st_dummy(), migration_copy_for_models( \"gpt-old\", \"gp...";
      Act "screen.handle_key(KeyEvent::new( KeyCode::Down, crossterm::eve \
       nt::KeyModifiers::NONE, ));";
      Act "screen.handle_key(KeyEvent::new( KeyCode::Enter, crossterm::ev \
       ent::KeyModifiers::NONE, ));";
      Check "assert!(screen.is_done());";
      Check "assert!(matches!( screen.outcome(), super::ModelMigrationOutco \
       me::Rejected ));" ]

(* src/model_migration.rs:548 *)
let markdown_prompt_keeps_long_url_tail_visible_when_narrow () =
  scenario
    [ Setup "let long_url = \"https://example.test/api/v1/projects/alpha-te \
       am/releases/2026-02-17/builds/1234567890/artifacts/rep...";
      Setup "let screen = ModelMigrationScreen::new( FrameRequester::test_d \
       ummy(), ModelMigrationCopy { heading: Vec::new(), con...";
      Setup "let backend = VT100Backend::new( 40, 16);";
      Setup "let mut terminal = Terminal::with_options(backend).expect(\"te \
       rminal\");";
      Act "terminal.set_viewport_area(Rect::new(0, 0, 40, 16));";
      Setup "let mut frame = terminal.get_frame();";
      Check "assert!( rendered.contains(\"tail42\"), \"expected wrapped mar \
       kdown URL tail to remain visible, got:\\n{rendered}\" );" ]

(* src/model_migration.rs:578 *)
let migration_choice_and_hints_stay_visible_in_a_short_viewport () =
  scenario
    [ Setup "let mut screen = ModelMigrationScreen::new( FrameRequester::te \
       st_dummy(), migration_copy_for_models( \"gpt-old\", \"gp...";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::N \
       ONE));";
      Check "assert!(rendered.contains(\"› 2. Use existing model\"));";
      Check "assert!(rendered.contains(\"enter/esc confirm\"));";
      Check "assert!(!screen.is_done());";
      Snapshot "assert_snapshot!(format!(\"model_picker_selected_{width}x{heig \
       ht}\"), rendered);";
      Check "assert_eq!(screen.outcome(), super::ModelMigrationOutcome::Rej \
       ected);" ]

(* ---- src/motion.rs ---- *)

(* src/motion.rs:125 *)
let reduced_motion_activity_indicator_uses_explicit_fallback () =
  scenario
    [ Check "assert_eq!( activity_indicator( None, MotionMode::Reduced, Red \
       ucedMotionIndicator::Hidden, ), None );";
      Check "assert_eq!( activity_indicator( None, MotionMode::Reduced, Red \
       ucedMotionIndicator::StaticBullet, ), Some(\"•\".dim()) );" ]

(* src/motion.rs:145 *)
let reduced_motion_shimmer_text_is_plain_text () =
  scenario
    [ Check "assert_eq!( shimmer_text(\"Loading\", MotionMode::Reduced), ve \
       c![\"Loading\".into()] );";
      Check "assert_eq!( shimmer_text(\"\", MotionMode::Reduced), Vec::<Spa \
       n<'static>>::new() );" ]

let all_scenarios =
  [ commit_complete_lines ();
    finalize_and_drain ();
    test_cwd ();
    simulate_stream_markdown_for_tests ();
    no_commit_until_newline ();
    finalize_commits_partial_line ();
    e2e_stream_blockquote_simple_follows_theme ();
    e2e_stream_blockquote_nested_follows_theme ();
    e2e_stream_blockquote_with_list_items_follows_theme ();
    e2e_stream_nested_mixed_lists_ordered_marker_uses_terminal_palette ();
    e2e_stream_blockquote_wrap_preserves_theme_style ();
    heading_starts_on_new_line_when_following_paragraph ();
    heading_not_inlined_when_split_across_chunks ();
    lines_to_plain_strings ();
    table_header_commits_without_holdback ();
    pipe_text_without_table_prefix_is_not_delayed ();
    lists_and_fences_commit_without_duplication ();
    utf8_boundary_safety_and_wide_chars ();
    e2e_stream_deep_nested_third_level_marker_uses_terminal_palette ();
    empty_fenced_block_is_dropped_and_separator_preserved_before_heading ();
    paragraph_then_empty_fence_then_heading_keeps_heading_on_new_line ();
    loose_list_with_split_dashes_matches_full_render ();
    loose_vs_tight_list_items_streaming_matches_full ();
    assert_streamed_equals_full ();
    fuzz_class_bullet_duplication_variant_1 ();
    fuzz_class_bullet_duplication_variant_2 ();
    streaming_html_block_then_text_matches_full ();
    table_like_lines_inside_fenced_code_are_not_held ();
    collector_source_chunks_round_trip_into_agent_fence_unwrapping ();
    finalizing_empty_collector_returns_empty_source ();
    prompt_snapshot ();
    prompt_snapshot_gpt5_family ();
    escape_key_accepts_prompt ();
    selecting_use_existing_model_rejects_upgrade ();
    markdown_prompt_keeps_long_url_tail_visible_when_narrow ();
    migration_choice_and_hints_stay_visible_in_a_short_viewport ();
    reduced_motion_activity_indicator_uses_explicit_fallback ();
    reduced_motion_shimmer_text_is_plain_text () ]

(* ---- executable semantic pins ---- *)
(* Reduced motion: activity indicator follows the
   explicit Hidden/StaticBullet fallback, shimmer text
   is plain (empty stays empty), the loading glyph is
   static with no frame scheduling, and animations
   enabled maps to Animated. *)
let markdown_stream_migration_motion_pin =
  let module M =
    Codex_empty_migration_keyhint_motion_collaboration_surface
  in
  M.from_animations_enabled true = M.Animated
  && M.from_animations_enabled false = M.Reduced
  && M.activity_indicator ~mode:M.Reduced
       ~reduced_indicator:M.Hidden ~elapsed_ms:0
       ~true_color:false
     = None
  && M.activity_indicator ~mode:M.Reduced
       ~reduced_indicator:M.Static_bullet ~elapsed_ms:0
       ~true_color:false
     = Some ("\xe2\x80\xa2", "dim")
  && M.shimmer_text ~text:"Loading" ~mode:M.Reduced
       ~contains_rtl_or_arabic_number:false
     = [ ("Loading", "plain") ]
  && M.shimmer_text ~text:"" ~mode:M.Reduced
       ~contains_rtl_or_arabic_number:false
     = []
  && M.loading_glyph_with_delay ~mode:M.Reduced
       ~elapsed_ms:5000 ~delay_ms:0
     = ("\xe2\x97\x8c", None)
  && M.loading_frame_interval_ms = 100
