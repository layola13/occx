(* Render highlight, highlight model/streaming and renderable checks: body transcription. Upstream:
   src/render/highlight.rs (52),
   src/render/highlight_model_tests.rs (1),
   src/render/highlight_streaming_tests.rs (4),
   src/render/renderable_tests.rs (6) at 52baeae
   (63 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   inputs, keys, widths, snapshot names and asserted
   text/styles follow upstream; executable semantic pins
   for the pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty shapes
   registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/render/highlight.rs ---- *)

(* src/render/highlight.rs:74 *)
let test_theme : string option ref = ref None

(* src/render/highlight.rs:75 *)
let test_theme_revision = ref 0

(* src/render/highlight.rs:818 *)
let active_theme_and_revision_are_isolated_between_test_threads () =
  scenario
    [ Setup "let original = (current_syntax_theme(), syntax_theme_revision());";
      Act "std::thread::spawn(|| set_syntax_theme(Theme::default())) .join() \
      .unwrap();";
      Check "assert_eq!((current_syntax_theme(), syntax_theme_revision()), \
      original);" ]

(* src/render/highlight.rs:826 *)
let write_minimal_tmtheme () =
  scenario
    [ Act "std::fs::write( path, r#\"<?xml version=\"1.0\" \
      encoding=\"UTF-8\"?> <!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST  \
      1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">  \
      <plist version=\"1.0\"><dict> <key>name</key><string>Test</string>  \
      <key>..." ]

(* src/render/highlight.rs:844 *)
let write_tmtheme_with_diff_backgrounds () =
  scenario
    [ Setup "let contents = format!( r#\"<?xml version=\"1.0\" \
      encoding=\"UTF-8\"?> <!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST  \
      1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">  \
      <plist version=\"1.0\"><dict> <key>name</key><string>Custom Diff  \
      Theme...";
      Act "std::fs::write(path, contents).unwrap();" ]

(* src/render/highlight.rs:895 *)
let unique_foreground_colors_for_theme () =
  scenario
    [ Setup "let theme = resolve_theme_by_name(theme_name, /*codex_home*/ None) \
      .unwrap_or_else(|| panic!(\"expected built-in theme {theme_name}  \
      to resolve\"));";
      Setup "let lines = highlight_to_line_spans_with_theme( \"fn main() { let \
      answer = 42; println!(\\\"hello\\\"); }\\n\", \"rust\", &theme,  \
      MAX_HIGHLIGHT_LINES, ) .expect(\"expected highlighted spans\");";
      Setup "let mut colors: Vec<String> = lines .iter() .flat_map(|line| \
      line.iter().filter_map(|span| span.style.fg)) .map(|fg|  \
      format!(\"{fg:?}\")) .collect();";
      Act "colors.sort();";
      Act "colors.dedup();";
      Act "colors" ]

(* src/render/highlight.rs:915 *)
let theme_item () =
  scenario
    [ Act "ThemeItem { scope: ScopeSelectors::from_str(scope).expect(\"scope \
      selector should parse\"), style: StyleModifier { background:  \
      background.map(|(r, g, b)| SyntectColor { r, g, b, a: 255 }),  \
      ..StyleModifier::default() }, }" ]

(* src/render/highlight.rs:925 *)
let theme_item_with_foreground () =
  scenario
    [ Act "ThemeItem { scope: ScopeSelectors::from_str(scope).expect(\"scope \
      selector should parse\"), style: StyleModifier { foreground:  \
      Some(SyntectColor { r: foreground.0, g: foreground.1, b:  \
      foreground.2, a: 255, }), ..StyleModifier::default() }, }" ]

(* src/render/highlight.rs:941 *)
let highlight_rust_has_keyword_style () =
  scenario
    [ Setup "let code = \"fn main() {}\";";
      Setup "let lines = highlight_code_to_lines(code, \"rust\");";
      Check "assert_eq!(reconstructed(&lines), code);";
      Setup "let fn_span = lines[0].spans.iter().find(|sp| sp.content.as_ref() \
      == \"fn\");";
      Check "assert!(fn_span.is_some(), \"expected a span containing 'fn'\");";
      Setup "let style = fn_span.map(|s| s.style).unwrap_or_default();";
      Check "assert!( style.fg.is_some() || style.add_modifier != \
      Modifier::empty(), \"expected fn keyword to have non-default  \
      style, got {style:?}\" );" ]

(* src/render/highlight.rs:957 *)
let highlight_unknown_lang_falls_back () =
  scenario
    [ Setup "let code = \"some random text\";";
      Setup "let lines = highlight_code_to_lines(code, \"xyzlang\");";
      Check "assert_eq!(reconstructed(&lines), code);";
      Act "for line in &lines { ... }" ]

(* src/render/highlight.rs:974 *)
let fallback_trailing_newline_no_phantom_line () =
  scenario
    [ Setup "let code = \"hello world\\n\";";
      Setup "let lines = highlight_code_to_lines(code, \"xyzlang\");";
      Check "assert_eq!( lines.len(), 1, \"trailing newline should not produce \
      phantom blank line, got {lines:?}\" );";
      Check "assert_eq!(reconstructed(&lines), \"hello world\");" ]

(* src/render/highlight.rs:989 *)
let highlight_empty_string () =
  scenario
    [ Setup "let lines = highlight_code_to_lines(\"\", \"rust\");";
      Check "assert_eq!(lines.len(), 1);";
      Check "assert_eq!(reconstructed(&lines), \"\");" ]

(* src/render/highlight.rs:996 *)
let highlight_bash_preserves_content () =
  scenario
    [ Setup "let args = \"hello world \".repeat(24);";
      Setup "let script = format!(\"echo \\\"{args}\\\" && ls -la | grep \
      foo\");";
      Setup "let lines = highlight_bash_to_lines(&script);";
      Check "assert_eq!(reconstructed(&lines), script);";
      Check "assert!( lines[0] .spans .iter() .any(|span| span.style != \
      Style::default()) );" ]

(* src/render/highlight.rs:1010 *)
let highlight_bash_preserves_plain_lines_for_long_tokens () =
  scenario
    [ Setup "let token = \"eHh4\".repeat(128);";
      Setup "let command = format!(\"printf '%s' '{token}' | base64 -d | git \
      apply --whitespace=nowarn\");";
      Setup "let script = format!(\"{command}\\n\\necho done\\n\");";
      Check "assert_eq!( highlight_bash_to_lines(&script), \
      vec![Line::from(command), Line::from(\"\"), Line::from(\"echo  \
      done\")] );" ]

(* src/render/highlight.rs:1021 *)
let highlight_crlf_strips_carriage_return () =
  scenario
    [ Setup "let code = \"fn main() {\\r\\n \
      println!(\\\"hi\\\");\\r\\n}\\r\\n\";";
      Setup "let lines = highlight_code_to_lines(code, \"rust\");";
      Act "for (i, line) in lines.iter().enumerate() { ... }" ]

(* src/render/highlight.rs:1039 *)
let style_conversion_correctness () =
  scenario
    [ Setup "let syn = SyntectStyle { foreground: syntect::highlighting::Color \
      { r: 255, g: 128, b: 0, a: 255, }, background:  \
      syntect::highlighting::Color { r: 0, g: 0, b: 0, a: 255, },  \
      font_style: FontStyle::BOLD | FontStyle::ITALIC, };";
      Setup "let rt = convert_style(syn);";
      Check "assert_eq!( rt.fg, Some(crate::terminal_palette::rgb_color((255, \
      128, 0))) );";
      Check "assert_eq!(rt.bg, None);";
      Check "assert!(rt.add_modifier.contains(Modifier::BOLD));";
      Check "assert!(!rt.add_modifier.contains(Modifier::ITALIC));";
      Check "assert!(!rt.add_modifier.contains(Modifier::UNDERLINED));" ]

(* src/render/highlight.rs:1069 *)
let convert_style_suppresses_underline () =
  scenario
    [ Setup "let syn = SyntectStyle { foreground: syntect::highlighting::Color \
      { r: 100, g: 200, b: 150, a: 255, }, background:  \
      syntect::highlighting::Color { r: 0, g: 0, b: 0, a: 0xFF, },  \
      font_style: FontStyle::UNDERLINE, };";
      Setup "let rt = convert_style(syn);";
      Check "assert!( !rt.add_modifier.contains(Modifier::UNDERLINED), \
      \"convert_style should suppress UNDERLINE from themes — \\ themes  \
      like Dracula use underline on type scopes which \\ looks wrong in  \
      terminal output\" );" ]

(* src/render/highlight.rs:1098 *)
let style_conversion_uses_ansi_named_color_when_alpha_is_zero_low_index () =
  scenario
    [ Setup "let syn = SyntectStyle { foreground: syntect::highlighting::Color \
      { r: 0x02, g: 0, b: 0, a: 0, }, background:  \
      syntect::highlighting::Color { r: 0, g: 0, b: 0, a: 0xFF, },  \
      font_style: FontStyle::empty(), };";
      Setup "let rt = convert_style(syn);";
      Check "assert_eq!(rt.fg, Some(RtColor::Green));" ]

(* src/render/highlight.rs:1119 *)
let style_conversion_uses_indexed_color_when_alpha_is_zero_high_index () =
  scenario
    [ Setup "let syn = SyntectStyle { foreground: syntect::highlighting::Color \
      { r: 0x9a, g: 0, b: 0, a: 0, }, background:  \
      syntect::highlighting::Color { r: 0, g: 0, b: 0, a: 0xFF, },  \
      font_style: FontStyle::empty(), };";
      Setup "let rt = convert_style(syn);";
      Check "assert_eq!( rt.fg, Some(crate::terminal_palette::indexed_color(/*i\
      ndex*/ 0x9a)) );" ]

(* src/render/highlight.rs:1143 *)
let style_conversion_uses_terminal_default_when_alpha_is_one () =
  scenario
    [ Setup "let syn = SyntectStyle { foreground: syntect::highlighting::Color \
      { r: 0, g: 0, b: 0, a: 1, }, background:  \
      syntect::highlighting::Color { r: 0, g: 0, b: 0, a: 0xFF, },  \
      font_style: FontStyle::empty(), };";
      Setup "let rt = convert_style(syn);";
      Check "assert_eq!(rt.fg, None);" ]

(* src/render/highlight.rs:1164 *)
let style_conversion_unexpected_alpha_falls_back_to_rgb () =
  scenario
    [ Setup "let syn = SyntectStyle { foreground: syntect::highlighting::Color \
      { r: 10, g: 20, b: 30, a: 0x80, }, background:  \
      syntect::highlighting::Color { r: 0, g: 0, b: 0, a: 0xFF, },  \
      font_style: FontStyle::empty(), };";
      Setup "let rt = convert_style(syn);";
      Check "assert_eq!( rt.fg, Some(crate::terminal_palette::rgb_color((10, \
      20, 30))) );" ]

(* src/render/highlight.rs:1188 *)
let ansi_palette_color_maps_ansi_white_to_gray () =
  scenario
    [ Check "assert_eq!(ansi_palette_color(/*index*/ 0x07), RtColor::Gray);" ]

(* src/render/highlight.rs:1193 *)
let ansi_family_themes_use_terminal_palette_colors_not_rgb () =
  scenario
    [ Act "for theme_name in [\"ansi\", \"base16\", \"base16-256\"] { ... }" ]

(* src/render/highlight.rs:1224 *)
let ansi_family_foreground_palette_snapshot () =
  scenario
    [ Setup "let mut out = String::new();";
      Act "for theme_name in [\"ansi\", \"base16\", \"base16-256\"] { ... }";
      Snapshot "assert_snapshot!(\"ansi_family_foreground_palette\", out);" ]

(* src/render/highlight.rs:1237 *)
let highlight_multiline_python () =
  scenario
    [ Setup "let code = \"def hello():\\n print(\\\"hi\\\")\\n return 42\";";
      Setup "let lines = highlight_code_to_lines(code, \"python\");";
      Check "assert_eq!(reconstructed(&lines), code);";
      Check "assert_eq!(lines.len(), 3);" ]

(* src/render/highlight.rs:1245 *)
let highlight_code_to_styled_spans_returns_none_for_unknown () =
  scenario
    [ Check "assert!(highlight_code_to_styled_spans(\"x\", \
      \"xyzlang\").is_none());" ]

(* src/render/highlight.rs:1250 *)
let highlight_code_prefix_preserves_multiline_styles () =
  scenario
    [ Setup "let code = \"/* comment\\r\\nstill a comment */\\r\\nlet x = 1;\";";
      Setup "let full = highlight_code_to_styled_spans(code, \
      \"rust\").expect(\"Rust highlighting\");";
      Setup "let preview = highlight_code_prefix(code, \"rust\", /*max_lines*/ \
      2).expect(\"Rust preview\");";
      Check "assert_eq!(preview, full[..2]);" ]

(* src/render/highlight.rs:1258 *)
let highlight_markdown_preserves_content () =
  scenario
    [ Setup "let code = \"```sh\\nprintf 'fenced within fenced\\\\n'\\n```\";";
      Setup "let lines = highlight_code_to_lines(code, \"markdown\");";
      Setup "let result = reconstructed(&lines);";
      Check "assert_eq!( result, code, \"markdown highlighting must preserve \
      content exactly\" );" ]

(* src/render/highlight.rs:1269 *)
let highlight_large_input_falls_back () =
  scenario
    [ Setup "let big = \"x\".repeat(MAX_HIGHLIGHT_BYTES + 1);";
      Setup "let result = highlight_code_to_styled_spans(&big, \"rust\");";
      Check "assert!(result.is_none(), \"oversized input should fall back to \
      None\");" ]

(* src/render/highlight.rs:1278 *)
let long_single_line_bash_skips_highlighting_and_preserves_text () =
  scenario
    [ Setup "let token = \"eHh4\".repeat(MAX_HIGHLIGHT_LINE_BYTES / 4 + 1);";
      Setup "let code = format!(\"printf %s {token} | base64 -d >/dev/null\");";
      Check "assert!(highlight_code_to_styled_spans(&code, \
      \"bash\").is_none());";
      Check "assert_eq!( highlight_code_to_lines(&code, \"bash\"), \
      vec![Line::from(code)] );" ]

(* src/render/highlight.rs:1290 *)
let highlight_many_lines_falls_back () =
  scenario
    [ Setup "let many_lines = \"let x = 1;\\n\".repeat(MAX_HIGHLIGHT_LINES + \
      1);";
      Setup "let result = highlight_code_to_styled_spans(&many_lines, \
      \"rust\");";
      Check "assert!(result.is_none(), \"too many lines should fall back to \
      None\");";
      Check "assert!(highlight_code_prefix(&many_lines, \"rust\", /*max_lines*/ \
      3).is_none());" ]

(* src/render/highlight.rs:1299 *)
let highlight_many_lines_no_trailing_newline_falls_back () =
  scenario
    [ Setup "let mut code = \"let x = 1;\\n\".repeat(MAX_HIGHLIGHT_LINES);";
      Act "code.push_str(\"let x = 1;\");";
      Check "assert_eq!(code.lines().count(), MAX_HIGHLIGHT_LINES + 1);";
      Setup "let result = highlight_code_to_styled_spans(&code, \"rust\");";
      Check "assert!( result.is_none(), \"MAX_HIGHLIGHT_LINES+1 lines without \
      trailing newline should fall back\" );" ]

(* src/render/highlight.rs:1314 *)
let find_syntax_resolves_languages_and_aliases () =
  scenario
    [ Setup "let languages = [ \"javascript\", \"typescript\", \"tsx\", \
      \"python\", \"ruby\", \"rust\", \"go\", \"c\", \"cpp\", \"yaml\",  \
      \"bash\", \"kotlin\", \"markdown\", \"sql\", \"lua\", \"zig\",  \
      \"swift\", \"java\", \"c#\", \"elixir\", \"haskell\", \"scala\",  \
      \"dart\", \"r\", \"perl\", \"php\",...";
      Act "for lang in languages { assert!( find_syntax(lang).is_some(), \
      \"find_syntax({lang:?}) returned None\" ); }";
      Setup "let extensions = [ \"rs\", \"py\", \"js\", \"ts\", \"rb\", \"go\", \
      \"sh\", \"md\", \"yml\", \"kt\", \"ex\", \"hs\", \"pl\", \"php\",  \
      \"css\", \"html\", \"cs\", ];";
      Act "for ext in extensions { assert!( find_syntax(ext).is_some(), \
      \"find_syntax({ext:?}) returned None\" ); }";
      Act "for alias in [ \"csharp\", \"c-sharp\", \"cu\", \"cuh\", \"cppm\", \
      \"CPPM\", \"cxxm\", \"CxXm\", \"ixx\", \"IXX\", \"golang\",  \
      \"python3\", \"shell\", ] { ... }" ]

(* src/render/highlight.rs:1380 *)
let diff_scope_backgrounds_prefer_markup_scope_then_diff_fallback () =
  scenario
    [ Setup "let theme = Theme { settings: ThemeSettings::default(), scopes: \
      vec![ theme_item(\"markup.inserted\", Some((10, 20, 30))),  \
      theme_item(\"diff.deleted\", Some((40, 50, 60))), ],  \
      ..Theme::default() };";
      Setup "let rgbs = diff_scope_backgrounds_for_theme(&theme);";
      Check "assert_eq!( rgbs, DiffScopeBackgrounds { inserted: \
      Some(DiffScopeBackground::Rgb((10, 20, 30))), deleted:  \
      Some(DiffScopeBackground::Rgb((40, 50, 60))), } );" ]

(* src/render/highlight.rs:1400 *)
let diff_scope_backgrounds_return_none_when_no_background_scope_matches () =
  scenario
    [ Setup "let theme = Theme { settings: ThemeSettings::default(), scopes: \
      vec![theme_item(\"constant.numeric\", Some((1, 2, 3)))],  \
      ..Theme::default() };";
      Setup "let rgbs = diff_scope_backgrounds_for_theme(&theme);";
      Check "assert_eq!( rgbs, DiffScopeBackgrounds { inserted: None, deleted: \
      None, } );" ]

(* src/render/highlight.rs:1417 *)
let foreground_style_for_scopes_reads_matching_theme_scope () =
  scenario
    [ Setup "let theme = Theme { settings: ThemeSettings::default(), scopes: \
      vec![theme_item_with_foreground(\"keyword\", (10, 20, 30))],  \
      ..Theme::default() };";
      Setup "let style = foreground_style_for_scopes_with_theme(&theme, \
      &[\"keyword\"]) .expect(\"expected keyword foreground style\");";
      Check "assert_eq!( style.fg, Some(crate::terminal_palette::rgb_color((10, \
      20, 30))) );" ]

(* src/render/highlight.rs:1434 *)
let foreground_style_for_scopes_uses_first_scope_with_foreground () =
  scenario
    [ Setup "let theme = Theme { settings: ThemeSettings::default(), scopes: \
      vec![theme_item_with_foreground(\"string\", (40, 50, 60))],  \
      ..Theme::default() };";
      Setup "let style = foreground_style_for_scopes_with_theme(&theme, \
      &[\"keyword\", \"string\"]) .expect(\"expected string foreground  \
      style\");";
      Check "assert_eq!( style.fg, Some(crate::terminal_palette::rgb_color((40, \
      50, 60))) );" ]

(* src/render/highlight.rs:1451 *)
let bundled_theme_can_provide_diff_scope_backgrounds () =
  scenario
    [ Setup "let theme = resolve_theme_by_name(\"github\", /*codex_home*/ None) \
      .expect(\"expected built-in GitHub theme to load\");";
      Setup "let rgbs = diff_scope_backgrounds_for_theme(&theme);";
      Check "assert!( rgbs.inserted.is_some() && rgbs.deleted.is_some(), \
      \"expected built-in theme to provide insert/delete backgrounds,  \
      got {rgbs:?}\" );" ]

(* src/render/highlight.rs:1462 *)
let custom_tmtheme_diff_scope_backgrounds_are_resolved () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let themes_dir = dir.path().join(\"themes\");";
      Act "std::fs::create_dir(&themes_dir).unwrap();";
      Act "write_tmtheme_with_diff_backgrounds( \
      &themes_dir.join(\"custom-diff.tmTheme\"), \"diff.inserted\",  \
      \"#102030\", \"markup.deleted\", \"#405060\", );";
      Setup "let theme = resolve_theme_by_name(\"custom-diff\", \
      Some(dir.path())) .expect(\"expected custom theme to resolve\");";
      Setup "let rgbs = diff_scope_backgrounds_for_theme(&theme);";
      Check "assert_eq!( rgbs, DiffScopeBackgrounds { inserted: \
      Some(DiffScopeBackground::Rgb((16, 32, 48))), deleted:  \
      Some(DiffScopeBackground::Rgb((64, 80, 96))), } );" ]

(* src/render/highlight.rs:1487 *)
let parse_theme_name_covers_all_variants () =
  scenario
    [ Setup "let known = [ (\"ansi\", EmbeddedThemeName::Ansi), (\"base16\", \
      EmbeddedThemeName::Base16), ( \"base16-eighties-dark\",  \
      EmbeddedThemeName::Base16EightiesDark, ), (\"base16-mocha-dark\",  \
      EmbeddedThemeName::Base16MochaDark), (\"base16-ocean-dark\",...";
      Act "for (kebab, expected) in &known { ... }" ]

(* src/render/highlight.rs:1547 *)
let parse_theme_name_returns_none_for_unknown () =
  scenario
    [ Check "assert_eq!(parse_theme_name(\"nonexistent-theme\"), None);";
      Check "assert_eq!(parse_theme_name(\"\"), None);" ]

(* src/render/highlight.rs:1553 *)
let load_custom_theme_from_tmtheme_file () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let themes_dir = dir.path().join(\"themes\");";
      Act "std::fs::create_dir(&themes_dir).unwrap();";
      Act "write_minimal_tmtheme(&themes_dir.join(\"test-custom.tmTheme\"));";
      Setup "let theme = load_custom_theme(\"test-custom\", dir.path());";
      Check "assert!(theme.is_some(), \"should load .tmTheme from themes \
      dir\");" ]

(* src/render/highlight.rs:1563 *)
let load_custom_theme_returns_none_for_missing () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Check "assert!(load_custom_theme(\"nonexistent\", dir.path()).is_none());" ]

(* src/render/highlight.rs:1569 *)
let validate_theme_name_none_for_bundled () =
  scenario
    [ Check "assert!(validate_theme_name(Some(\"dracula\"), /*codex_home*/ \
      None).is_none());";
      Check "assert!(validate_theme_name(Some(\"nord\"), \
      Some(Path::new(\"/nonexistent\"))).is_none());" ]

(* src/render/highlight.rs:1576 *)
let validate_theme_name_none_when_no_override () =
  scenario
    [ Check "assert!(validate_theme_name(/*name*/ None, /*codex_home*/ \
      None).is_none());" ]

(* src/render/highlight.rs:1581 *)
let validate_theme_name_warns_for_missing_custom () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let warning = validate_theme_name(Some(\"my-fancy\"), \
      Some(dir.path()));";
      Check "assert!(warning.is_some(), \"should warn when theme file is \
      absent\");";
      Setup "let msg = warning.unwrap();";
      Check "assert!( msg.contains(\"my-fancy\"), \"warning should mention the \
      theme name\" );" ]

(* src/render/highlight.rs:1593 *)
let validate_theme_name_none_when_custom_file_is_valid () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let themes_dir = dir.path().join(\"themes\");";
      Act "std::fs::create_dir(&themes_dir).unwrap();";
      Act "write_minimal_tmtheme(&themes_dir.join(\"my-fancy.tmTheme\"));";
      Check "assert!( validate_theme_name(Some(\"my-fancy\"), \
      Some(dir.path())).is_none(), \"should not warn when custom  \
      .tmTheme file parses successfully\" );" ]

(* src/render/highlight.rs:1605 *)
let validate_theme_name_warns_when_custom_file_is_invalid () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let themes_dir = dir.path().join(\"themes\");";
      Act "std::fs::create_dir(&themes_dir).unwrap();";
      Act "std::fs::write(themes_dir.join(\"my-fancy.tmTheme\"), \
      \"placeholder\").unwrap();";
      Setup "let warning = validate_theme_name(Some(\"my-fancy\"), \
      Some(dir.path()));";
      Check "assert!( warning.is_some(), \"should warn when custom .tmTheme \
      exists but cannot be parsed\" );";
      Check "assert!( warning .as_deref() .is_some_and(|msg| \
      msg.contains(\"could not be loaded\")), \"warning should explain  \
      that the theme file is invalid\" );" ]

(* src/render/highlight.rs:1624 *)
let list_available_themes_excludes_invalid_custom_files () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let themes_dir = dir.path().join(\"themes\");";
      Act "std::fs::create_dir(&themes_dir).unwrap();";
      Act "write_minimal_tmtheme(&themes_dir.join(\"valid-custom.tmTheme\"));";
      Act "std::fs::write(themes_dir.join(\"broken-custom.tmTheme\"), \"not a \
      plist\").unwrap();";
      Setup "let entries = list_available_themes(Some(dir.path()));";
      Check "assert!( entries .iter() .any(|entry| entry.name == \
      \"valid-custom\" && entry.is_custom), \"expected valid custom  \
      theme to be listed\" );";
      Check "assert!( !entries .iter() .any(|entry| entry.name == \
      \"broken-custom\" && entry.is_custom), \"expected invalid custom  \
      theme to be excluded from list\" );" ]

(* src/render/highlight.rs:1648 *)
let list_available_themes_returns_stable_sorted_order () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let themes_dir = dir.path().join(\"themes\");";
      Act "std::fs::create_dir(&themes_dir).unwrap();";
      Act "write_minimal_tmtheme(&themes_dir.join(\"zzz-custom.tmTheme\"));";
      Act "write_minimal_tmtheme(&themes_dir.join(\"Aaa-custom.tmTheme\"));";
      Act "write_minimal_tmtheme(&themes_dir.join(\"mmm-custom.tmTheme\"));";
      Setup "let entries = list_available_themes(Some(dir.path()));";
      Setup "let actual: Vec<(bool, String)> = entries .iter() .map(|entry| \
      (entry.is_custom, entry.name.clone())) .collect();";
      Setup "let mut expected = actual.clone();";
      Act "expected.sort_by_cached_key(|entry| (entry.1.to_ascii_lowercase(), \
      entry.1.clone()));";
      Check "assert_eq!( actual, expected, \"theme entries should be stable and \
      sorted case-insensitively across built-in and custom themes\" );" ]

(* src/render/highlight.rs:1672 *)
let parse_theme_name_is_exhaustive () =
  scenario
    [ Act "use two_face::theme::EmbeddedLazyThemeSet;";
      Setup "let all_variants = EmbeddedLazyThemeSet::theme_names();";
      Check "assert_eq!( all_variants.len(), 32, \"two-face theme count changed \
      — update parse_theme_name\" );";
      Setup "let kebab_names = [ \"ansi\", \"base16\", \
      \"base16-eighties-dark\", \"base16-mocha-dark\",  \
      \"base16-ocean-dark\", \"base16-ocean-light\", \"base16-256\",  \
      \"catppuccin-frappe\", \"catppuccin-latte\",  \
      \"catppuccin-macchiato\", \"catppuccin-mocha\", \"coldark-col...";
      Setup "let mapped: Vec<EmbeddedThemeName> = kebab_names .iter() .map(|k| \
      parse_theme_name(k).unwrap_or_else(|| panic!(\"unmapped kebab  \
      name: {k}\"))) .collect();";
      Act "for variant in all_variants { ... }" ]

(* src/render/highlight.rs:1737 *)
let model_tests_module = "#[path = \"highlight_model_tests.rs\"] mod model_tests;"

(* ---- src/render/highlight_model_tests.rs ---- *)

(* src/render/highlight_model_tests.rs:7 *)
let model_theme_files_preserve_custom_precedence_and_invalid_file_warnings () =
  scenario
    [ Setup "let home = tempfile::tempdir().unwrap();";
      Act "std::fs::create_dir(home.path().join(\"themes\")).unwrap();";
      Setup "let path = custom_theme_path(\"ada\", home.path());";
      Act "std::fs::write(&path, model_themes::THEMES[1].1).unwrap();";
      Check "assert_eq!( resolve_theme_by_name(\"ada\", Some(home.path())), \
      resolve_theme_by_name(\"babbage\", /*codex_home*/ None) );";
      Setup "let entries = list_available_themes(Some(home.path()));";
      Setup "let entries = entries .iter() .filter(|entry| entry.name == \
      \"ada\") .collect::<Vec<_>>();";
      Check "assert_eq!(entries.len(), 1);";
      Check "assert!(entries[0].is_custom);";
      Check "assert_eq!(lowercase.is_custom, path.exists());";
      Check "assert!( entries .iter() .any(|entry| entry.name == \"Ada\" && \
      entry.is_custom) );";
      Check "assert!( validate_theme_name(Some(\"ada\"), Some(home.path())) \
      .unwrap() .contains(\"could not be loaded\") );";
      Check "assert!(resolve_theme_by_name(\"ada\", \
      Some(home.path())).is_none());";
      Check "assert_eq!( resolve_theme_with_override(Some(\"ada\"), \
      Some(home.path())), resolve_theme_with_override(/*name*/ None,  \
      Some(home.path())) );";
      Check "assert!( !list_available_themes(Some(home.path())) .iter() \
      .any(|entry| entry.name == \"ada\") );" ]

(* ---- src/render/highlight_streaming_tests.rs ---- *)

(* src/render/highlight_streaming_tests.rs:10 *)
let appended_lines_preserve_multiline_syntax_state () =
  scenario
    [ Setup "let first = \"fn main() {\\n /* comment\\n\";";
      Setup "let appended = \" continues */\\n println!(\\\"界 \
      e\\u{301}\\\");\\n}\\n\";";
      Setup "let code = format!(\"{first}{appended}\");";
      Setup "let highlighter = StreamingCodeHighlighter::new(first, \"rust\", \
      syntax_theme_revision()).unwrap();";
      Setup "let (_, lines) = highlighter.append(appended).unwrap();";
      Check "assert_eq!( lines, highlight_code_to_lines(&code, \"rust\") \
      .into_iter() .skip(first.lines().count()) .collect::<Vec<_>>(), );" ]

(* src/render/highlight_streaming_tests.rs:28 *)
let empty_and_unknown_language_fences_append () =
  scenario
    [ Act "for lang in [\"rust\", \"unknown-language\"] { ... }" ]

(* src/render/highlight_streaming_tests.rs:37 *)
let incomplete_lines_and_theme_changes_discard_state () =
  scenario
    [ Setup "let highlighter = StreamingCodeHighlighter::new(\"fn first() \
      {}\\n\", \"rust\", syntax_theme_revision()).unwrap();";
      Check "assert!(highlighter.append(\"fn partial()\").is_none());";
      Setup "let mut highlighter = StreamingCodeHighlighter::new(\"fn first() \
      {}\\n\", \"rust\", syntax_theme_revision()).unwrap();";
      Setup "let state = highlighter.state.as_mut().unwrap();";
      Act "state.theme_revision = state.theme_revision.wrapping_sub(1);";
      Check "assert!(highlighter.append(\"fn second() {}\\n\").is_none());" ]

(* src/render/highlight_streaming_tests.rs:50 *)
let crossing_each_highlighting_limit_requires_a_canonical_render () =
  scenario
    [ Setup "let cases = [ ( String::new(), format!(\"{}\\n\", \
      \"x\".repeat(MAX_HIGHLIGHT_LINE_BYTES + 1)), ),  \
      (\"x\\n\".repeat(MAX_HIGHLIGHT_LINES), \"x\\n\".to_string()), (  \
      format!(\"{}\\n\", \"x\".repeat(1023)).repeat(MAX_HIGHLIGHT_BYTES  \
      / 1024), \"x\\n\".to_string(...";
      Act "for (initial, appended) in cases { ... }" ]

(* ---- src/render/renderable_tests.rs ---- *)

(* src/render/renderable_tests.rs:5 *)
type height_renderable = {
  value : string;
}

let make_height_renderable ~value =
  { value }

(* src/render/renderable_tests.rs:8 *)
let with_height () =
  scenario
    [ Act "Self(height)" ]

(* src/render/renderable_tests.rs:22 *)
let flex_redistributes_space_unused_by_short_children () =
  scenario
    [ Setup "let mut flex = FlexRenderable::new();";
      Act "flex.push( /*flex*/ 1, RenderableItem::Owned(Box::new(HeightRender\
      able::with_height(/*height*/ 20))), );";
      Act "flex.push( /*flex*/ 1, RenderableItem::Owned(Box::new(HeightRender\
      able::with_height(/*height*/ 2))), );";
      Setup "let allocated = flex.allocate(Rect::new( /*x*/ 0, /*y*/ 0, \
      /*width*/ 80, /*height*/ 10, ));";
      Check "assert_eq!( allocated .into_iter() .map(|area| area.height) \
      .collect::<Vec<_>>(), vec![8, 2], );" ]

(* src/render/renderable_tests.rs:47 *)
let flex_reserves_non_flex_space_before_flexible_children () =
  scenario
    [ Setup "let mut flex = FlexRenderable::new();";
      Act "flex.push( /*flex*/ 1, RenderableItem::Owned(Box::new(HeightRender\
      able::with_height(/*height*/ 20))), );";
      Act "flex.push( /*flex*/ 0, RenderableItem::Owned(Box::new(HeightRender\
      able::with_height(/*height*/ 2))), );";
      Act "flex.push( /*flex*/ 1, RenderableItem::Owned(Box::new(HeightRender\
      able::with_height(/*height*/ 20))), );";
      Setup "let allocated = flex.allocate(Rect::new( /*x*/ 0, /*y*/ 0, \
      /*width*/ 80, /*height*/ 10, ));";
      Check "assert_eq!( allocated .into_iter() .map(|area| area.height) \
      .collect::<Vec<_>>(), vec![4, 2, 4], );" ]

(* src/render/renderable_tests.rs:76 *)
let flex_caches_child_height_across_frame_passes () =
  scenario
    [ Act "struct CountingRenderable<'a>(&'a Cell<usize>);";
      Act "impl Renderable for CountingRenderable<'_> { fn render(&self, \
      _area: Rect, _buf: &mut Buffer) {} fn desired_height(&self,  \
      _width: u16) -> u16 { self.0.set(self.0.get() + 1); 1 } fn  \
      cursor_pos(&self, area: Rect) -> Option<(u16, u16)> { So...";
      Setup "let renderable = CountingRenderable(&calls);";
      Setup "let mut flex = FlexRenderable::new();";
      Act "flex.push(/*flex*/ 1, RenderableItem::Borrowed(&renderable));";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, /*height*/ \
      10, );";
      Setup "let mut buf = Buffer::empty(area);";
      Check "assert_eq!(flex.desired_height(area.width), 1);";
      Act "flex.render(area, &mut buf);";
      Check "assert_eq!(flex.cursor_pos(area), Some((0, 0)));";
      Check "assert!(matches!( flex.cursor_style(area), \
      crossterm::cursor::SetCursorStyle::DefaultUserShape ));";
      Check "assert_eq!(calls.get(), 1);";
      Check "assert_eq!(flex.desired_height(/*width*/ 100), 1);";
      Check "assert_eq!(calls.get(), 2);" ]

(* src/render/renderable_tests.rs:77 *)
type counting_renderable = {
  value : string;
}

let make_counting_renderable ~value =
  { value }

(* ---- executable semantic pins ---- *)
(* render/highlight.rs test statics start empty / revision 0;
   renderable height/cursor shapes from renderable_tests. *)
let highlight_test_statics_pin =
  !test_theme = None && !test_theme_revision = 0
  && model_tests_module
     = "#[path = \"highlight_model_tests.rs\"] mod model_tests;"

let renderable_shape_pin =
  (make_height_renderable ~value:"4").value = "4"
  && (make_counting_renderable ~value:"counter").value = "counter"

let all_scenarios =
  [ active_theme_and_revision_are_isolated_between_test_threads ();
    write_minimal_tmtheme ();
    write_tmtheme_with_diff_backgrounds ();
    unique_foreground_colors_for_theme ();
    theme_item ();
    theme_item_with_foreground ();
    highlight_rust_has_keyword_style ();
    highlight_unknown_lang_falls_back ();
    fallback_trailing_newline_no_phantom_line ();
    highlight_empty_string ();
    highlight_bash_preserves_content ();
    highlight_bash_preserves_plain_lines_for_long_tokens ();
    highlight_crlf_strips_carriage_return ();
    style_conversion_correctness ();
    convert_style_suppresses_underline ();
    style_conversion_uses_ansi_named_color_when_alpha_is_zero_low_index ();
    style_conversion_uses_indexed_color_when_alpha_is_zero_high_index ();
    style_conversion_uses_terminal_default_when_alpha_is_one ();
    style_conversion_unexpected_alpha_falls_back_to_rgb ();
    ansi_palette_color_maps_ansi_white_to_gray ();
    ansi_family_themes_use_terminal_palette_colors_not_rgb ();
    ansi_family_foreground_palette_snapshot ();
    highlight_multiline_python ();
    highlight_code_to_styled_spans_returns_none_for_unknown ();
    highlight_code_prefix_preserves_multiline_styles ();
    highlight_markdown_preserves_content ();
    highlight_large_input_falls_back ();
    long_single_line_bash_skips_highlighting_and_preserves_text ();
    highlight_many_lines_falls_back ();
    highlight_many_lines_no_trailing_newline_falls_back ();
    find_syntax_resolves_languages_and_aliases ();
    diff_scope_backgrounds_prefer_markup_scope_then_diff_fallback ();
    diff_scope_backgrounds_return_none_when_no_background_scope_matches ();
    foreground_style_for_scopes_reads_matching_theme_scope ();
    foreground_style_for_scopes_uses_first_scope_with_foreground ();
    bundled_theme_can_provide_diff_scope_backgrounds ();
    custom_tmtheme_diff_scope_backgrounds_are_resolved ();
    parse_theme_name_covers_all_variants ();
    parse_theme_name_returns_none_for_unknown ();
    load_custom_theme_from_tmtheme_file ();
    load_custom_theme_returns_none_for_missing ();
    validate_theme_name_none_for_bundled ();
    validate_theme_name_none_when_no_override ();
    validate_theme_name_warns_for_missing_custom ();
    validate_theme_name_none_when_custom_file_is_valid ();
    validate_theme_name_warns_when_custom_file_is_invalid ();
    list_available_themes_excludes_invalid_custom_files ();
    list_available_themes_returns_stable_sorted_order ();
    parse_theme_name_is_exhaustive ();
    model_theme_files_preserve_custom_precedence_and_invalid_file_warnings ();
    appended_lines_preserve_multiline_syntax_state ();
    empty_and_unknown_language_fences_append ();
    incomplete_lines_and_theme_changes_discard_state ();
    crossing_each_highlighting_limit_requires_a_canonical_render ();
    with_height ();
    flex_redistributes_space_unused_by_short_children ();
    flex_reserves_non_flex_space_before_flexible_children ();
    flex_caches_child_height_across_frame_passes () ]
