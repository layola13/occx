(* codex diff gallery theme wrap checks: body transcription.
   Upstream: diff_render gallery/snapshot/theme/highlight/wrap tests
   at 52baeae (43 declarations), as ordered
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

(* ---- src/diff_render.rs ---- *)

(* src/diff_render.rs:1438 *)
let diff_gallery_changes () =
  scenario
    [ Setup "let mut changes: HashMap<PathBuf, FileChange> = HashMap::new();";
      Setup "let rust_original = \"fn greet(name: &str) {\\n println!(\\\"hello \
            \\\");\\n println!(\\\"bye\\\");\\n}\\n\";";
      Setup "let rust_modified = \"fn greet(name: &str) {\\n println!(\\\"hello \
             {name}\\\");\\n println!(\\\"emoji: 🚀✨ and CJK: 你好世界\\\");\\n}\\n \
            \";";
      Setup "let rust_patch = diffy::create_patch(rust_original, rust_modified) \
            .to_string();";
      Act "changes.insert( PathBuf::from(\"src/lib.rs\"), FileChange::Update  \
            { unified_diff: rust_patch, move_path: None, }, );";
      Setup "let py_original = \"def add(a, b):\\n\\treturn a + b\\n\\nprint(ad \
            d(1, 2))\\n\";";
      Setup "let py_modified = \"def add(a, b):\\n\\treturn a + b + 42\\n\\npri \
            nt(add(1, 2))\\n\";";
      Setup "let py_patch = diffy::create_patch(py_original, py_modified).to_st \
            ring();";
      Act "changes.insert( PathBuf::from(\"scripts/calc.txt\"), FileChange::U \
            pdate { unified_diff: py_patch, move_path: Some(PathBuf::from(\"sc \
            ripts/ca...";
      Act "changes.insert( PathBuf::from(\"assets/banner.txt\"), FileChange:: \
            Add { content: \"HEADER\\tVALUE\\nrocket\\t🚀\\ncity\\t東京\\n\".to_s \
            tring(), }, );";
      Act "changes.insert( PathBuf::from(\"examples/new_sample.rs\"), FileCha \
            nge::Add { content: \"pub fn greet(name: &str) {\\n println!(\\\"H \
            ello, {name...";
      Act "changes.insert( PathBuf::from(\"tmp/obsolete.log\"), FileChange::D \
            elete { content: \"old line 1\\nold line 2\\nold line 3\\n\".to_st \
            ring(), }, );";
      Act "changes.insert( PathBuf::from(\"legacy/old_script.py\"), FileChang \
            e::Delete { content: \"def legacy(x):\\n return x + 1\\nprint(lega \
            cy(3))\\n\"....";
      Act "changes" ]

(* src/diff_render.rs:1494 *)
let snapshot_diff_gallery () =
  scenario
    [ Setup "let lines = render_patch( &diff_gallery_changes(), &PathBuf::from( \
            \"/\"), usize::from(width), );";
      Act "snapshot_lines(name, lines, width, height);" ]

(* src/diff_render.rs:1504 *)
let display_path_prefers_cwd_without_git_repo () =
  scenario
    [ Setup "let cwd = if cfg!(windows) { PathBuf::from(r\"C:\\workspace\\codex \
            \") } else { PathBuf::from(\"/workspace/codex\") };";
      Setup "let path = cwd.join(\"tui\").join(\"example.png\");";
      Setup "let rendered = display_path_for(&path, &cwd);";
      Check "assert_eq!( rendered, PathBuf::from(\"tui\") .join(\"example.png\" \
            ) .display() .to_string() );" ]

(* src/diff_render.rs:1524 *)
let ui_snapshot_wrap_behavior_insert () =
  scenario
    [ Act "// Narrow width to force wrapping within our diff line rendering l \
            et long_line = \"this is a very long line that should wrap across  \
            multip...";
      Act "// Call the wrapping function directly so we can precisely control \
             the width let lines = push_wrapped_diff_line_with_style_context(  \
            /*lin...";
      Act "// Render into a small terminal to capture the visual layout snaps \
            hot_lines( \"wrap_behavior_insert\", lines, /*width*/ 90, /*height \
            */ 8, );" ]

(* src/diff_render.rs:1548 *)
let ui_snapshot_apply_update_block () =
  scenario
    [ Setup "let mut changes: HashMap<PathBuf, FileChange> = HashMap::new();";
      Setup "let original = \"line one\\nline two\\nline three\\n\";";
      Setup "let modified = \"line one\\nline two changed\\nline three\\n\";";
      Setup "let patch = diffy::create_patch(original, modified).to_string();";
      Act "changes.insert( PathBuf::from(\"example.txt\"), FileChange::Update \
             { unified_diff: patch, move_path: None, }, );";
      Setup "let lines = diff_summary_for_tests(&changes);";
      Act "snapshot_lines( \"apply_update_block\", lines, /*width*/ 80, /*hei \
            ght*/ 12, );" ]

(* src/diff_render.rs:1573 *)
let ui_snapshot_apply_update_with_rename_block () =
  scenario
    [ Setup "let mut changes: HashMap<PathBuf, FileChange> = HashMap::new();";
      Setup "let original = \"A\\nB\\nC\\n\";";
      Setup "let modified = \"A\\nB changed\\nC\\n\";";
      Setup "let patch = diffy::create_patch(original, modified).to_string();";
      Act "changes.insert( PathBuf::from(\"old_name.rs\"), FileChange::Update \
             { unified_diff: patch, move_path: Some(PathBuf::from(\"new_name.r \
            s\")), }, );";
      Setup "let lines = diff_summary_for_tests(&changes);";
      Act "snapshot_lines( \"apply_update_with_rename_block\", lines, /*width \
            */ 80, /*height*/ 12, );" ]

(* src/diff_render.rs:1598 *)
let ui_snapshot_apply_multiple_files_block () =
  scenario
    [ Act "// Two files: one update and one add, to exercise combined header  \
            and per-file rows let mut changes: HashMap<PathBuf, FileChange> =  \
            HashM...";
      Act "// File a.txt: single-line replacement (one delete, one insert) le \
            t patch_a = diffy::create_patch(\"one\\n\", \"one changed\\n\").to \
            _string();";
      Act "changes.insert( PathBuf::from(\"a.txt\"), FileChange::Update { uni \
            fied_diff: patch_a, move_path: None, }, );";
      Act "// File b.txt: newly added with one line changes.insert( PathBuf:: \
            from(\"b.txt\"), FileChange::Add { content: \"new\\n\".to_string() \
            , }, );";
      Setup "let lines = diff_summary_for_tests(&changes);";
      Act "snapshot_lines( \"apply_multiple_files_block\", lines, /*width*/ 8 \
            0, /*height*/ 14, );" ]

(* src/diff_render.rs:1631 *)
let ui_snapshot_apply_add_block () =
  scenario
    [ Setup "let mut changes: HashMap<PathBuf, FileChange> = HashMap::new();";
      Act "changes.insert( PathBuf::from(\"new_file.txt\"), FileChange::Add { \
             content: \"alpha\\nbeta\\n\".to_string(), }, );";
      Setup "let lines = diff_summary_for_tests(&changes);";
      Act "snapshot_lines( \"apply_add_block\", lines, /*width*/ 80, /*height \
            */ 10, );";
      Setup "let narrow = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_ \
            cols*/ 3);";
      Snapshot "assert_snapshot!(format!(\"{}\\n{}\", narrow[1], narrow[2]), @r\"  \
            1 +a l \");" ]

(* src/diff_render.rs:1657 *)
let ui_snapshot_apply_delete_block () =
  scenario
    [ Setup "let mut changes: HashMap<PathBuf, FileChange> = HashMap::new();";
      Act "changes.insert( PathBuf::from(\"tmp_delete_example.txt\"), FileCha \
            nge::Delete { content: \"first\\nsecond\\nthird\\n\".to_string(),  \
            }, );";
      Setup "let lines = diff_summary_for_tests(&changes);";
      Act "snapshot_lines( \"apply_delete_block\", lines, /*width*/ 80, /*hei \
            ght*/ 12, );" ]

(* src/diff_render.rs:1676 *)
let ui_snapshot_apply_update_block_wraps_long_lines () =
  scenario
    [ Act "// Create a patch with a long modified line to force wrapping let  \
            original = \"line 1\\nshort\\nline 3\\n\";";
      Setup "let modified = \"line 1\\nshort this_is_a_very_long_modified_line_ \
            that_should_wrap_across_multiple_terminal_columns_and_continue_eve \
            n_furth...";
      Setup "let patch = diffy::create_patch(original, modified).to_string();";
      Setup "let mut changes: HashMap<PathBuf, FileChange> = HashMap::new();";
      Act "changes.insert( PathBuf::from(\"long_example.txt\"), FileChange::U \
            pdate { unified_diff: patch, move_path: None, }, );";
      Setup "let lines = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_c \
            ols*/ 72);";
      Act "// Render with backend width wider than wrap width to avoid Paragr \
            aph auto-wrap. snapshot_lines( \"apply_update_block_wraps_long_lin \
            es\", l..." ]

(* src/diff_render.rs:1703 *)
let ui_snapshot_apply_update_block_wraps_long_lines_text () =
  scenario
    [ Act "// This mirrors the desired layout example: sign only on first ins \
            erted line, // subsequent wrapped pieces start aligned under the l \
            ine n...";
      Setup "let modified = \"1\\nadded long line which wraps and_if_there_is_a \
            _long_token_it_will_be_broken\\n3\\n4 context line which also wrap \
            s across\\n\";";
      Setup "let patch = diffy::create_patch(original, modified).to_string();";
      Setup "let mut changes: HashMap<PathBuf, FileChange> = HashMap::new();";
      Act "changes.insert( PathBuf::from(\"wrap_demo.txt\"), FileChange::Upda \
            te { unified_diff: patch, move_path: None, }, );";
      Setup "let lines = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_c \
            ols*/ 28);";
      Act "snapshot_lines_text(\"apply_update_block_wraps_long_lines_text\",  \
            &lines);" ]

(* src/diff_render.rs:1724 *)
let ui_snapshot_apply_update_block_line_numbers_three_digits_text () =
  scenario
    [ Setup "let original = (1..=110).map(|i| format!(\"line {i}\\n\")).collect \
            ::<String>();";
      Setup "let modified = (1..=110) .map(|i| { if i == 100 { format!(\"line { \
            i} changed\\n\") } else { format!(\"line {i}\\n\") } }) .collect:: \
            <String>();";
      Setup "let patch = diffy::create_patch(&original, &modified).to_string();";
      Setup "let mut changes: HashMap<PathBuf, FileChange> = HashMap::new();";
      Act "changes.insert( PathBuf::from(\"hundreds.txt\"), FileChange::Updat \
            e { unified_diff: patch, move_path: None, }, );";
      Setup "let lines = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_c \
            ols*/ 80);";
      Act "snapshot_lines_text(\"apply_update_block_line_numbers_three_digits \
            _text\", &lines);" ]

(* src/diff_render.rs:1751 *)
let ui_snapshot_apply_update_block_relativizes_path () =
  scenario
    [ Setup "let cwd = std::env::current_dir().unwrap_or_else(|_| PathBuf::from \
            (\"/\"));";
      Setup "let abs_old = cwd.join(\"abs_old.rs\");";
      Setup "let abs_new = cwd.join(\"abs_new.rs\");";
      Setup "let original = \"X\\nY\\n\";";
      Setup "let modified = \"X changed\\nY\\n\";";
      Setup "let patch = diffy::create_patch(original, modified).to_string();";
      Setup "let mut changes: HashMap<PathBuf, FileChange> = HashMap::new();";
      Act "changes.insert( abs_old, FileChange::Update { unified_diff: patch, \
             move_path: Some(abs_new), }, );";
      Setup "let lines = render_patch(&changes, &cwd, /*wrap_cols*/ 80);";
      Act "snapshot_lines( \"apply_update_block_relativizes_path\", lines, /* \
            width*/ 80, /*height*/ 10, );" ]

(* src/diff_render.rs:1780 *)
let ui_snapshot_syntax_highlighted_insert_wraps () =
  scenario
    [ Act "// A long Rust line that exceeds 80 cols with syntax highlighting  \
            should // wrap to multiple output lines rather than being clipped. \
             let ...";
      Setup "let syntax_spans = highlight_code_to_styled_spans(long_rust, \"rus \
            t\").expect(\"rust highlighting\");";
      Setup "let spans = &syntax_spans[0];";
      Setup "let lines = render_wrapped_diff_line( /*line_number*/ 1, DiffLineT \
            ype::Insert, long_rust, /*width*/ 80, line_number_width(/*max_line \
            _numb...";
      Check "assert!( lines.len() > 1, \"syntax-highlighted long line should wr \
            ap to multiple lines, got {}\", lines.len() );";
      Check "for line in &lines { let source = line.source.as_ref().expect(\"di \
            ff source\"); let restored = source.styled_range(source.range.clon \
            e()); l...";
      Act "snapshot_lines( \"syntax_highlighted_insert_wraps\", visible_lines \
            (lines), /*width*/ 90, /*height*/ 10, );" ]

(* src/diff_render.rs:1831 *)
let ui_snapshot_diff_gallery_80x24 () =
  scenario
    [ Act "snapshot_diff_gallery(\"diff_gallery_80x24\", /*width*/ 80, /*heig \
            ht*/ 24);" ]

(* src/diff_render.rs:1836 *)
let ui_snapshot_diff_gallery_94x35 () =
  scenario
    [ Act "snapshot_diff_gallery(\"diff_gallery_94x35\", /*width*/ 94, /*heig \
            ht*/ 35);" ]

(* src/diff_render.rs:1841 *)
let ui_snapshot_diff_gallery_120x40 () =
  scenario
    [ Act "snapshot_diff_gallery( \"diff_gallery_120x40\", /*width*/ 120, /*h \
            eight*/ 40, );" ]

(* src/diff_render.rs:1850 *)
let ui_snapshot_ansi16_insert_delete_no_background () =
  scenario
    [ Setup "let mut lines = push_wrapped_diff_line_with_style_context( /*line_ \
            number*/ 1, DiffLineType::Insert, \"added in ansi16 mode\", /*widt \
            h*/ 80,...";
      Act "lines.extend(push_wrapped_diff_line_with_style_context( /*line_num \
            ber*/ 2, DiffLineType::Delete, \"deleted in ansi16 mode\", /*width \
            */ 80, ...";
      Act "snapshot_lines( \"ansi16_insert_delete_no_background\", lines, /*w \
            idth*/ 40, /*height*/ 4, );" ]

(* src/diff_render.rs:1891 *)
let truecolor_dark_theme_uses_configured_backgrounds () =
  scenario
    [ Check "assert_eq!( style_line_bg_for( DiffLineType::Insert, fallback_diff \
            _backgrounds(DiffTheme::Dark, DiffColorLevel::TrueColor) ), Style: \
            :defa...";
      Check "assert_eq!( style_line_bg_for( DiffLineType::Delete, fallback_diff \
            _backgrounds(DiffTheme::Dark, DiffColorLevel::TrueColor) ), Style: \
            :defa...";
      Check "assert_eq!( style_gutter_for( DiffLineType::Insert, DiffTheme::Dar \
            k, DiffColorLevel::TrueColor ), style_gutter_dim() );";
      Check "assert_eq!( style_gutter_for( DiffLineType::Delete, DiffTheme::Dar \
            k, DiffColorLevel::TrueColor ), style_gutter_dim() );" ]

(* src/diff_render.rs:1925 *)
let ansi256_dark_theme_uses_distinct_add_and_delete_backgrounds () =
  scenario
    [ Check "assert_eq!( style_line_bg_for( DiffLineType::Insert, fallback_diff \
            _backgrounds(DiffTheme::Dark, DiffColorLevel::Ansi256) ), Style::d \
            efaul...";
      Check "assert_eq!( style_line_bg_for( DiffLineType::Delete, fallback_diff \
            _backgrounds(DiffTheme::Dark, DiffColorLevel::Ansi256) ), Style::d \
            efaul...";
      Check "assert_ne!( style_line_bg_for( DiffLineType::Insert, fallback_diff \
            _backgrounds(DiffTheme::Dark, DiffColorLevel::Ansi256) ), style_li \
            ne_bg..." ]

(* src/diff_render.rs:1954 *)
let theme_scope_backgrounds_override_truecolor_fallback_when_available () =
  scenario
    [ Setup "let backgrounds = resolve_diff_backgrounds_for( DiffTheme::Dark, D \
            iffColorLevel::TrueColor, DiffScopeBackgrounds { inserted: Some(Di \
            ffSco...";
      Check "assert_eq!( style_line_bg_for(DiffLineType::Insert, backgrounds),  \
            Style::default().bg(rgb_color((1, 2, 3))) );";
      Check "assert_eq!( style_line_bg_for(DiffLineType::Delete, backgrounds),  \
            Style::default().bg(rgb_color((4, 5, 6))) );" ]

(* src/diff_render.rs:1974 *)
let explicit_default_scope_disables_only_its_diff_fill () =
  scenario
    [ Check "for theme in [DiffTheme::Light, DiffTheme::Dark] { for color_level \
             in [ DiffColorLevel::TrueColor, DiffColorLevel::Ansi256, DiffColo \
            rLeve..." ]

(* src/diff_render.rs:2005 *)
let theme_scope_backgrounds_quantize_to_ansi256 () =
  scenario
    [ Setup "let backgrounds = resolve_diff_backgrounds_for( DiffTheme::Dark, D \
            iffColorLevel::Ansi256, DiffScopeBackgrounds { inserted: Some(Diff \
            Scope...";
      Check "assert_eq!( style_line_bg_for(DiffLineType::Insert, backgrounds),  \
            Style::default().bg(indexed_color(/*index*/ 22)) );";
      Check "assert_eq!( style_line_bg_for(DiffLineType::Delete, backgrounds),  \
            Style::default().bg(indexed_color(DARK_256_DEL_LINE_BG_IDX)) );" ]

(* src/diff_render.rs:2025 *)
let ui_snapshot_theme_scope_background_resolution () =
  scenario
    [ Setup "let backgrounds = resolve_diff_backgrounds_for( DiffTheme::Dark, D \
            iffColorLevel::TrueColor, DiffScopeBackgrounds { inserted: Some(Di \
            ffSco...";
      Setup "let snapshot = format!( \"insert={:?}\\ndelete={:?}\", style_line_ \
            bg_for(DiffLineType::Insert, backgrounds).bg, style_line_bg_for(Di \
            ffLineTy...";
      Snapshot "assert_snapshot!(\"theme_scope_background_resolution\", snapshot);" ]

(* src/diff_render.rs:2043 *)
let ansi16_disables_line_and_gutter_backgrounds () =
  scenario
    [ Check "assert_eq!( style_line_bg_for( DiffLineType::Insert, fallback_diff \
            _backgrounds(DiffTheme::Dark, DiffColorLevel::Ansi16) ), Style::de \
            fault...";
      Check "assert_eq!( style_line_bg_for( DiffLineType::Delete, fallback_diff \
            _backgrounds(DiffTheme::Light, DiffColorLevel::Ansi16) ), Style::d \
            efaul...";
      Check "assert_eq!( style_gutter_for( DiffLineType::Insert, DiffTheme::Lig \
            ht, DiffColorLevel::Ansi16 ), Style::default().fg(Color::Black) );";
      Check "assert_eq!( style_gutter_for( DiffLineType::Delete, DiffTheme::Lig \
            ht, DiffColorLevel::Ansi16 ), Style::default().fg(Color::Black) );";
      Setup "let themed_backgrounds = resolve_diff_backgrounds_for( DiffTheme:: \
            Light, DiffColorLevel::Ansi16, DiffScopeBackgrounds { inserted: So \
            me(Di...";
      Check "assert_eq!( style_line_bg_for(DiffLineType::Insert, themed_backgro \
            unds), Style::default() );";
      Check "assert_eq!( style_line_bg_for(DiffLineType::Delete, themed_backgro \
            unds), Style::default() );" ]

(* src/diff_render.rs:2093 *)
let light_truecolor_theme_uses_readable_gutter_and_line_backgrounds () =
  scenario
    [ Check "assert_eq!( style_line_bg_for( DiffLineType::Insert, fallback_diff \
            _backgrounds(DiffTheme::Light, DiffColorLevel::TrueColor) ), Style \
            ::def...";
      Check "assert_eq!( style_line_bg_for( DiffLineType::Delete, fallback_diff \
            _backgrounds(DiffTheme::Light, DiffColorLevel::TrueColor) ), Style \
            ::def...";
      Check "assert_eq!( style_gutter_for( DiffLineType::Insert, DiffTheme::Lig \
            ht, DiffColorLevel::TrueColor ), Style::default() .fg(rgb_color(LI \
            GHT_T...";
      Check "assert_eq!( style_gutter_for( DiffLineType::Delete, DiffTheme::Lig \
            ht, DiffColorLevel::TrueColor ), Style::default() .fg(rgb_color(LI \
            GHT_T..." ]

(* src/diff_render.rs:2131 *)
let light_theme_wrapped_lines_keep_number_gutter_contrast () =
  scenario
    [ Setup "let lines = push_wrapped_diff_line_with_style_context( /*line_numb \
            er*/ 12, DiffLineType::Insert, \"abcdefghij\", /*width*/ 8, line_n \
            umber_w...";
      Check "assert!( lines.len() > 1, \"expected wrapped output for gutter sty \
            le verification\" );";
      Check "assert_eq!( lines[0].spans[0].style, Style::default() .fg(rgb_colo \
            r(LIGHT_TC_GUTTER_FG_RGB)) .bg(rgb_color(LIGHT_TC_ADD_NUM_BG_RGB)) \
             );";
      Check "assert_eq!( lines[1].spans[0].style, Style::default() .fg(rgb_colo \
            r(LIGHT_TC_GUTTER_FG_RGB)) .bg(rgb_color(LIGHT_TC_ADD_NUM_BG_RGB)) \
             );";
      Check "assert_eq!(lines[0].style.bg, Some(rgb_color(LIGHT_TC_ADD_LINE_BG_ \
            RGB)));";
      Check "assert_eq!(lines[1].style.bg, Some(rgb_color(LIGHT_TC_ADD_LINE_BG_ \
            RGB)));" ]

(* src/diff_render.rs:2169 *)
let add_diff_uses_path_extension_for_highlighting () =
  scenario
    [ Check "crate::terminal_palette::with_test_default_colors( crate::terminal \
            _probe::DefaultColors { fg: (220, 220, 220), bg: (20, 20, 20), },  \
            || { ..." ]

(* src/diff_render.rs:2199 *)
let cpp_module_extensions_use_cpp_highlighting () =
  scenario
    [ Snapshot "crate::terminal_palette::with_test_default_colors( crate::terminal \
            _probe::DefaultColors { fg: (220, 220, 220), bg: (20, 20, 20), },  \
            || { ..." ]

(* src/diff_render.rs:2244 *)
let unknown_extension_falls_back_without_syntax_highlighting () =
  scenario
    [ Setup "let mut changes: HashMap<PathBuf, FileChange> = HashMap::new();";
      Act "changes.insert( PathBuf::from(\"math.unknown-extension\"), FileCha \
            nge::Add { content: \"export module math;\\nexport int value = 42; \
            \\n\".to_st...";
      Setup "let lines = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_c \
            ols*/ 80);";
      Check "assert!(lines.iter().all(|line| { line.spans .iter() .all(|span| ! \
            matches!(span.style.fg, Some(ratatui::style::Color::Rgb(..)))) })) \
            ;" ]

(* src/diff_render.rs:2262 *)
let delete_diff_uses_path_extension_for_highlighting () =
  scenario
    [ Check "crate::terminal_palette::with_test_default_colors( crate::terminal \
            _probe::DefaultColors { fg: (220, 220, 220), bg: (20, 20, 20), },  \
            || { ..." ]

(* src/diff_render.rs:2292 *)
let detect_lang_for_common_paths () =
  scenario
    [ Check "// Standard extensions are detected. assert!(detect_lang_for_path( \
            Path::new(\"foo.rs\")).is_some());";
      Check "assert!(detect_lang_for_path(Path::new(\"bar.py\")).is_some());";
      Check "assert!(detect_lang_for_path(Path::new(\"app.tsx\")).is_some());";
      Check "// Extensionless files return None. assert!(detect_lang_for_path(P \
            ath::new(\"Makefile\")).is_none());";
      Check "assert!(detect_lang_for_path(Path::new(\"randomfile\")).is_none()) \
            ;" ]

(* src/diff_render.rs:2304 *)
let wrap_styled_spans_single_line () =
  scenario
    [ Act "// Content that fits in one line should produce exactly one chunk. \
             let spans = vec![RtSpan::raw(\"short\")];";
      Setup "let result = wrap_styled_spans(&spans, /*max_cols*/ 80);";
      Check "assert_eq!(result.len(), 1);" ]

(* src/diff_render.rs:2312 *)
let wrap_styled_spans_splits_long_content () =
  scenario
    [ Act "// Content wider than max_cols should produce multiple chunks. let \
             long_text = \"a\".repeat(100);";
      Setup "let spans = vec![RtSpan::raw(long_text)];";
      Setup "let result = wrap_styled_spans(&spans, /*max_cols*/ 40);";
      Check "assert!( result.len() >= 3, \"100 chars at 40 cols should produce  \
            at least 3 lines, got {}\", result.len() );" ]

(* src/diff_render.rs:2325 *)
let wrap_styled_spans_flushes_at_span_boundary () =
  scenario
    [ Act "// When span A fills exactly to max_cols and span B follows, the l \
            ine // must be flushed before B starts. Otherwise B's first charac \
            ter l...";
      Setup "let style_b = Style::default().fg(Color::Blue);";
      Setup "let spans = vec![ RtSpan::styled(\"aaaa\", style_a), // 4 cols, fi \
            lls line exactly at max_cols=4 RtSpan::styled(\"bb\", style_b), // \
             should s...";
      Setup "let result = wrap_styled_spans(&spans, /*max_cols*/ 4);";
      Check "assert_eq!( result.len(), 2, \"span ending exactly at max_cols sho \
            uld flush before next span: {result:?}\" );";
      Act "// First line should only contain the 'a' span. let first_width: u \
            size = result[0].iter().map(|s| s.content.chars().count()).sum();";
      Check "assert!( first_width <= 4, \"first line should be at most 4 cols w \
            ide, got {first_width}\" );" ]

(* src/diff_render.rs:2350 *)
let wrap_styled_spans_preserves_styles () =
  scenario
    [ Act "// Verify that styles survive split boundaries. let style = Style: \
            :default().fg(Color::Green);";
      Setup "let text = \"x\".repeat(50);";
      Setup "let spans = vec![RtSpan::styled(text, style)];";
      Setup "let result = wrap_styled_spans(&spans, /*max_cols*/ 20);";
      Check "for chunk in &result { for span in chunk { assert_eq!(span.style,  \
            style, \"style should be preserved across wraps\"); } }" ]

(* src/diff_render.rs:2364 *)
let wrap_styled_spans_tabs_have_visible_width () =
  scenario
    [ Act "// A tab should count as TAB_WIDTH columns, not zero. // With max_ \
            cols=8, a tab (4 cols) + \"abcde\" (5 cols) = 9 cols → must wrap.  \
            let sty...";
      Setup "let spans = vec![RtSpan::styled(\"\\tabcde\", style)];";
      Setup "let result = wrap_styled_spans(&spans, /*max_cols*/ 8);";
      Check "assert_eq!( result, vec![ vec![RtSpan::styled(\" abcd\", style)],  \
            vec![RtSpan::styled(\"e\", style)], ] );" ]

(* src/diff_render.rs:2380 *)
let wrap_styled_spans_wraps_before_first_overflowing_char () =
  scenario
    [ Setup "let spans = vec![RtSpan::raw(\"abcd\\t界\")];";
      Setup "let result = wrap_styled_spans(&spans, /*max_cols*/ 5);";
      Setup "let line_text: Vec<String> = result .iter() .map(|line| { line.ite \
            r() .map(|span| span.content.as_ref()) .collect::<String>() }) .co \
            llect();";
      Check "assert_eq!(line_text, vec![\"abcd\", \" \", \"界\"]);";
      Setup "let line_width = |line: &[RtSpan<'static>]| -> usize { line.iter() \
             .flat_map(|span| span.content.chars()) .map(|ch| ch.width().unwra \
            p_or(...";
      Check "for line in &result { assert!( line_width(line) <= 5, \"wrapped li \
            ne exceeded width 5: {line:?}\" ); }" ]

(* src/diff_render.rs:2409 *)
let fallback_wrapping_uses_display_width_for_tabs_and_wide_chars () =
  scenario
    [ Setup "let width = 8;";
      Setup "let lines = push_wrapped_diff_line_with_style_context( /*line_numb \
            er*/ 1, DiffLineType::Insert, \"abcd\\t界🙂\", width, line_number_wi \
            dth(/*ma...";
      Check "assert!(lines.len() >= 2, \"expected wrapped output, got {lines:?} \
            \");";
      Check "for line in &lines { assert!( line_display_width(line) <= width,  \
            \"fallback wrapped line exceeded width {width}: {line:?}\" ); }" ]

(* src/diff_render.rs:2430 *)
let large_update_diff_skips_highlighting () =
  scenario
    [ Act "// Build a patch large enough to exceed MAX_HIGHLIGHT_LINES (10_00 \
            0). // Without the pre-check this would attempt 10k+ parser initia \
            lizat...";
      Setup "let patch = format!( \"--- a/huge.rs\\n+++ b/huge.rs\\n@@ -0,0 +1, \
            {line_count} @@\\n{}\", \"+let value = 1;\\n\".repeat(line_count)  \
            );";
      Setup "let mut changes: HashMap<PathBuf, FileChange> = HashMap::new();";
      Act "changes.insert( PathBuf::from(\"huge.rs\"), FileChange::Update { u \
            nified_diff: patch, move_path: None, }, );";
      Act "// Should complete quickly (no per-line parser init). If guardrail \
            s // are bypassed this would be extremely slow. let lines = render \
            _patc...";
      Check "// The diff rendered without timing out — the guardrails prevented \
             // thousands of per-line parser initializations. Verify we actual \
            ly //...";
      Check "// No span should contain an RGB foreground color (syntax themes / \
            / produce RGB; plain diff styles only use named Color variants). f \
            or li..." ]

(* src/diff_render.rs:2477 *)
let compact_changes_keep_relative_paths_and_exact_references () =
  scenario
    [ Setup "let mut change = FileUpdateChange { path: \"before/a.md\".into(),  \
            kind: PatchChangeKind::Add, path_uri: None, diff: String::new(), } \
            ;";
      Setup "let cwd = Path::new(\"/work\");";
      Check "assert_eq!(compact_change_label(&change, cwd), \"before/a.md\");";
      Check "for wire in [\"env://build/work/a.md\", \"env://local/work/%FF\"]  \
            { change.path_uri = Some(wire.to_owned().try_into().unwrap()); ass \
            ert_eq!(c..." ]

(* src/diff_render.rs:2493 *)
let rename_diff_uses_destination_extension_for_highlighting () =
  scenario
    [ Check "crate::terminal_palette::with_test_default_colors( crate::terminal \
            _probe::DefaultColors { fg: (220, 220, 220), bg: (20, 20, 20), },  \
            || { ..." ]

(* src/diff_render.rs:2531 *)
let update_diff_preserves_multiline_highlight_state_within_hunk () =
  scenario
    [ Check "crate::terminal_palette::with_test_default_colors( crate::terminal \
            _probe::DefaultColors { fg: (220, 220, 220), bg: (20, 20, 20), },  \
            || { ..." ]

let all_scenarios =
  [ diff_gallery_changes ();
    snapshot_diff_gallery ();
    display_path_prefers_cwd_without_git_repo ();
    ui_snapshot_wrap_behavior_insert ();
    ui_snapshot_apply_update_block ();
    ui_snapshot_apply_update_with_rename_block ();
    ui_snapshot_apply_multiple_files_block ();
    ui_snapshot_apply_add_block ();
    ui_snapshot_apply_delete_block ();
    ui_snapshot_apply_update_block_wraps_long_lines ();
    ui_snapshot_apply_update_block_wraps_long_lines_text ();
    ui_snapshot_apply_update_block_line_numbers_three_digits_text ();
    ui_snapshot_apply_update_block_relativizes_path ();
    ui_snapshot_syntax_highlighted_insert_wraps ();
    ui_snapshot_diff_gallery_80x24 ();
    ui_snapshot_diff_gallery_94x35 ();
    ui_snapshot_diff_gallery_120x40 ();
    ui_snapshot_ansi16_insert_delete_no_background ();
    truecolor_dark_theme_uses_configured_backgrounds ();
    ansi256_dark_theme_uses_distinct_add_and_delete_backgrounds ();
    theme_scope_backgrounds_override_truecolor_fallback_when_available ();
    explicit_default_scope_disables_only_its_diff_fill ();
    theme_scope_backgrounds_quantize_to_ansi256 ();
    ui_snapshot_theme_scope_background_resolution ();
    ansi16_disables_line_and_gutter_backgrounds ();
    light_truecolor_theme_uses_readable_gutter_and_line_backgrounds ();
    light_theme_wrapped_lines_keep_number_gutter_contrast ();
    add_diff_uses_path_extension_for_highlighting ();
    cpp_module_extensions_use_cpp_highlighting ();
    unknown_extension_falls_back_without_syntax_highlighting ();
    delete_diff_uses_path_extension_for_highlighting ();
    detect_lang_for_common_paths ();
    wrap_styled_spans_single_line ();
    wrap_styled_spans_splits_long_content ();
    wrap_styled_spans_flushes_at_span_boundary ();
    wrap_styled_spans_preserves_styles ();
    wrap_styled_spans_tabs_have_visible_width ();
    wrap_styled_spans_wraps_before_first_overflowing_char ();
    fallback_wrapping_uses_display_width_for_tabs_and_wide_chars ();
    large_update_diff_skips_highlighting ();
    compact_changes_keep_relative_paths_and_exact_references ();
    rename_diff_uses_destination_extension_for_highlighting ();
    update_diff_preserves_multiline_highlight_state_within_hunk () ]

(* ---- executable semantic pins ---- *)
(* diff language detection follows Path::extension,
   display path prefers the cwd-relative form, ANSI16
   styles are foreground-only, and hard wrapping counts
   tabs as four columns and wide chars as two without
   splitting UTF-8. *)
let diff_gallery_theme_wrap_pin =
  let module D = Codex_diff_render_surface in
  let line_texts lines =
    List.map
      (fun line -> String.concat "" (List.map (fun s -> s.D.text) line))
      lines
  in
  D.detect_lang_for_path "foo.rs" = Some "rs"
  && D.detect_lang_for_path "app.tsx" = Some "tsx"
  && D.detect_lang_for_path "Makefile" = None
  && D.detect_lang_for_path ".rs" = None
  && D.detect_lang_for_path "dir.name/file" = None
  && D.detect_lang_for_path "foo.rs/" = Some "rs"
  && D.detect_lang_for_path "foo." = Some ""
  && D.display_path_for "/workspace/codex/tui/example.png"
       "/workspace/codex"
     = "tui/example.png"
  && D.display_path_for "relative/path.png" "/workspace/codex"
     = "relative/path.png"
  && (D.fallback_diff_backgrounds D.Dark D.Ansi16).add = None
  && (D.fallback_diff_backgrounds D.Dark D.Ansi16).del = None
  && (let bg = D.fallback_diff_backgrounds D.Dark D.True_color in
      bg.add <> None && bg.del <> None && bg.add <> bg.del)
  && (let style =
        D.style_add D.Dark D.Ansi16
          (D.fallback_diff_backgrounds D.Dark D.Ansi16)
      in
      style.fg = Some Codex_highlight_theme_surface.Green
      && style.bg = None)
  && (let style =
        D.style_del D.Dark D.Ansi16
          (D.fallback_diff_backgrounds D.Dark D.Ansi16)
      in
      style.fg = Some Codex_highlight_theme_surface.Red
      && style.bg = None)
  && line_texts
       (D.wrap_styled_spans [ D.span_plain "\tabcde" ] 8)
     = [ "    abcd"; "e" ]
  && line_texts
       (D.wrap_styled_spans
          [ D.span_plain "abcd\t\xe7\x95\x8c" ] 5)
     = [ "abcd"; "    "; "\xe7\x95\x8c" ]
  && line_texts (D.wrap_styled_spans [ D.span_plain "short" ] 80)
     = [ "short" ]
  && D.line_number_width 0 = 1
  && D.line_number_width 999 = 3
  && D.line_number_width 1000 = 4
