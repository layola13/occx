(* Test backend/support, text formatting, theme picker and thread colour/link checks: body transcription. Upstream:
   src/test_backend.rs (5),
   src/test_support.rs (14),
   src/text_formatting.rs (18),
   src/theme_picker.rs (13),
   src/theme_picker_model_tests.rs (1),
   src/thread_color_tests.rs (3),
   src/thread_links_tests.rs (2) at 52baeae
   (56 declarations), as ordered setup/act/check/snapshot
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

(* ---- src/test_backend.rs ---- *)

(* src/test_backend.rs:32 *)
let with_scrollback () =
  scenario
    [ Act "crossterm::style::force_color_output(true);";
      Act "Self { newline_writes: 0, crossterm_backend: \
      CrosstermBackend::new(vt100::Parser::new( height, width, \
      scrollback_len, )), }" ]

(* src/test_backend.rs:89 *)
let get_cursor_position () =
  scenario
    [ Act "Ok(self.vt100().screen().cursor_position().into())" ]

(* src/test_backend.rs:105 *)
let append_lines () =
  scenario
    [ Act "self.crossterm_backend.append_lines(line_count)" ]

(* src/test_backend.rs:129 *)
let scroll_region_up () =
  scenario
    [ Act "self.crossterm_backend.scroll_region_up(region, scroll_by)" ]

(* src/test_backend.rs:133 *)
let scroll_region_down () =
  scenario
    [ Act "self.crossterm_backend.scroll_region_down(region, scroll_by)" ]

(* ---- src/test_support.rs ---- *)

(* src/test_support.rs:15 *)
let hide_member_usage = "pub(crate) static HIDE_MEMBER_USAGE: ()"

(* src/test_support.rs:16 *)
let hide_usage_limit_warnings = "pub(crate) static HIDE_USAGE_LIMIT_WARNINGS: ()"

(* src/test_support.rs:19 *)
let test_model_presets = "pub(crate) static TEST_MODEL_PRESETS: LazyLock<Vec<ModelPreset>> = LazyLock::new(|| { let mut response = bundled_models_response() .unwrap_or_else(|err| panic!(\"bundled models.json should parse: {err}"

(* src/test_support.rs:28 *)
let provider_catalog () =
  scenario
    [ Setup "let mut catalog = bundled_models_response()?;";
      Act "catalog.models.truncate(1);";
      Setup "let model = &mut catalog.models[0];";
      Setup "model.slug = slug.into();";
      Setup "model.default_reasoning_level = \
      Some(codex_protocol::openai_models::ReasoningEffort::Medium);";
      Setup "model.supported_in_api = true;";
      Act "Ok(catalog)" ]

(* src/test_support.rs:40 *)
let command_auth_proxy = "name = 'Proxy'\ncapabilities.cyber_access_programs = true\nauth.command = 'proxy-token'\n"

(* src/test_support.rs:43 *)
let daybreak_programs = "pub(crate) static DAYBREAK_PROGRAMS: LazyLock<ModelAccessPrograms> = LazyLock::new(|| ModelAccessPrograms { daybreak_availability: Default::default(), has_unknown_cyber_programs: false, cyber: vec![ C"

(* src/test_support.rs:54 *)
let client_settings () =
  scenario
    [ Act "crate::local_settings::LocalSettings::from_layers( \
      &fixture.codex_home, &fixture.config_layer_stack, ) .expect(\"valid \
      client settings in test fixture\")" ]

(* src/test_support.rs:64 *)
let test_path_display () =
  scenario
    [ Act "test_path_buf(path).display().to_string()" ]

(* src/test_support.rs:68 *)
let session_source_cli () =
  scenario
    [ Act "from_app_server_wire(codex_app_server_protocol::SessionSource::Cli)" ]

(* src/test_support.rs:75 *)
let skill_scope_user () =
  scenario
    [ Act "from_app_server_wire(codex_app_server_protocol::SkillScope::User)" ]

(* src/test_support.rs:82 *)
let skill_scope_repo () =
  scenario
    [ Act "from_app_server_wire(codex_app_server_protocol::SkillScope::Repo)" ]

(* src/test_support.rs:89 *)
let from_app_server_wire () =
  scenario
    [ Act "serde_json::to_value(value) .and_then(serde_json::from_value) \
      .unwrap_or_else(|err| { panic!(\"app-server wire value should map to \
      legacy helper type: {err}\") })" ]

(* src/test_support.rs:102 *)
let local_image_uri () =
  scenario
    [ Setup "let uri = \
      codex_utils_path_uri::PathUri::from_host_native_path(path).unwrap();";
      Act "codex_utils_path_uri::EnvironmentPathUri::new(\"local\".into(), \
      uri).unwrap()" ]

(* src/test_support.rs:107 *)
let image_generation_cell () =
  scenario
    [ Setup "let item = serde_json::from_value(serde_json::json!({ \"id\": \
      id, \"status\": status, \"result\": \"\", \"revisedPrompt\": \
      revised_prompt, \"savedPath\": saved_path, \"savedPathUri\": \
      saved_path.as_ref().map(|p| local_image_uri(p.as_path())), })) \
      .unwrap();";
      Act "crate::history_cell::new_image_generation_call( item, \
      Some(codex_utils_path_uri::PathConvention::native()), )" ]

(* ---- src/text_formatting.rs ---- *)

(* src/text_formatting.rs:350 *)
let truncate_text_respects_the_grapheme_limit_and_leaves_room_for_ellipsis () =
  scenario
    [ Act "for (text, limit, expected) in [ (\"\", 5, \"\"), (\"Hello\", \
      0, \"\"), (\"Hello\", 1, \"H\"), (\"Hello\", 2, \"He\"), (\"Hello\", \
      3, \"...\"), (\"Hello\", 5, \"Hello\"), (\"Hi\", 10, \"Hi\"), \
      (\"Hello, world!\", 8, \"Hello...\"), ] { ... }" ]

(* src/text_formatting.rs:367 *)
let test_truncate_emoji () =
  scenario
    [ Setup "let text = \"👋🌍🚀✨💫\";";
      Setup "let truncated = truncate_text(text, /*max_graphemes*/ 3);";
      Check "assert_eq!(truncated, \"...\");";
      Setup "let truncated_longer = truncate_text(text, /*max_graphemes*/ \
      4);";
      Check "assert_eq!(truncated_longer, \"👋...\");" ]

(* src/text_formatting.rs:377 *)
let test_truncate_unicode_combining_characters () =
  scenario
    [ Setup "let text = \"é́ñ̃\";";
      Act "// Characters with combining marks let truncated = \
      truncate_text(text, /*max_graphemes*/ 2);";
      Check "assert_eq!(truncated, \"é́ñ̃\");" ]

(* src/text_formatting.rs:384 *)
let test_truncate_very_long_text () =
  scenario
    [ Setup "let text = \"a\".repeat(1000);";
      Setup "let truncated = truncate_text(&text, /*max_graphemes*/ 10);";
      Check "assert_eq!(truncated, \"aaaaaaa...\");";
      Check "assert_eq!(truncated.len(), 10);";
      Act "// 7 'a's + 3 dots" ]

(* src/text_formatting.rs:392 *)
let test_format_json_compact_simple_object () =
  scenario
    [ Setup "let json = r#\"{ \"name\": \"John\", \"age\": 30 }\"#;";
      Setup "let result = format_json_compact(json).unwrap();";
      Check "assert_eq!(result, r#\"{\"name\": \"John\", \"age\": 30}\"#);" ]

(* src/text_formatting.rs:399 *)
let test_format_json_compact_nested_object () =
  scenario
    [ Setup "let json = r#\"{ \"user\": { \"name\": \"John\", \"details\": \
      { \"age\": 30, \"city\": \"NYC\"} } }\"#;";
      Setup "let result = format_json_compact(json).unwrap();";
      Check "assert_eq!( result, r#\"{\"user\": {\"name\": \"John\", \
      \"details\": {\"age\": 30, \"city\": \"NYC\"}}}\"# );" ]

(* src/text_formatting.rs:409 *)
let test_center_truncate_doesnt_truncate_short_path () =
  scenario
    [ Setup "let sep = std::path::MAIN_SEPARATOR;";
      Setup "let path = format!(\"{sep}Users{sep}codex{sep}Public\");";
      Setup "let truncated = center_truncate_path(&path, /*max_width*/ \
      40);";
      Check "assert_eq!(truncated, path);" ]

(* src/text_formatting.rs:418 *)
let test_center_truncate_truncates_long_path () =
  scenario
    [ Setup "let sep = std::path::MAIN_SEPARATOR;";
      Setup "let path = \
      format!(\"~{sep}hello{sep}the{sep}fox{sep}is{sep}very{sep}fast\");";
      Setup "let truncated = center_truncate_path(&path, /*max_width*/ \
      24);";
      Check "assert_eq!( truncated, \
      format!(\"~{sep}hello{sep}the{sep}…{sep}very{sep}fast\") );" ]

(* src/text_formatting.rs:430 *)
let test_center_truncate_truncates_long_windows_path () =
  scenario
    [ Setup "let sep = std::path::MAIN_SEPARATOR;";
      Setup "let path = format!( \
      \"C:{sep}Users{sep}codex{sep}Projects{sep}super{sep}long{sep}windows{sep}path{sep}file.txt\");";
      Setup "let truncated = center_truncate_path(&path, /*max_width*/ \
      36);";
      Setup "let expected = \
      format!(\"C:{sep}Users{sep}codex{sep}…{sep}path{sep}file.txt\");";
      Check "assert_eq!(truncated, expected);" ]

(* src/text_formatting.rs:443 *)
let test_center_truncate_handles_long_segment () =
  scenario
    [ Setup "let sep = std::path::MAIN_SEPARATOR;";
      Setup "let path = \
      format!(\"~{sep}supercalifragilisticexpialidocious\");";
      Setup "let truncated = center_truncate_path(&path, /*max_width*/ \
      18);";
      Check "assert_eq!(truncated, format!(\"~{sep}…cexpialidocious\"));" ]

(* src/text_formatting.rs:452 *)
let test_format_json_compact_array () =
  scenario
    [ Setup "let json = r#\"[ 1, 2, { \"key\": \"value\"}, \"string\"]\"#;";
      Setup "let result = format_json_compact(json).unwrap();";
      Check "assert_eq!(result, r#\"[1, 2, {\"key\": \"value\"}, \
      \"string\"]\"#);" ]

(* src/text_formatting.rs:459 *)
let test_format_json_compact_already_compact () =
  scenario
    [ Setup "let json = r#\"{\"compact\":true}\"#;";
      Setup "let result = format_json_compact(json).unwrap();";
      Check "assert_eq!(result, r#\"{\"compact\": true}\"#);" ]

(* src/text_formatting.rs:466 *)
let test_format_json_compact_with_whitespace () =
  scenario
    [ Setup "let json = r#\"{ \"name\": \"John\", \"hobbies\": [ \
      \"reading\", \"coding\"] } \"#;";
      Setup "let result = format_json_compact(json).unwrap();";
      Check "assert_eq!( result, r#\"{\"name\": \"John\", \"hobbies\": \
      [\"reading\", \"coding\"]}\"# );" ]

(* src/text_formatting.rs:484 *)
let test_format_json_compact_invalid_json () =
  scenario
    [ Setup "let invalid_json = r#\"{\"invalid\": json syntax}\"#;";
      Setup "let result = format_json_compact(invalid_json);";
      Check "assert!(result.is_none());" ]

(* src/text_formatting.rs:491 *)
let test_format_json_compact_empty_object () =
  scenario
    [ Setup "let json = r#\"{}\"#;";
      Setup "let result = format_json_compact(json).unwrap();";
      Check "assert_eq!(result, \"{}\");" ]

(* src/text_formatting.rs:498 *)
let test_format_json_compact_empty_array () =
  scenario
    [ Setup "let json = r#\"[]\"#;";
      Setup "let result = format_json_compact(json).unwrap();";
      Check "assert_eq!(result, \"[]\");" ]

(* src/text_formatting.rs:505 *)
let test_format_json_compact_primitive_values () =
  scenario
    [ Check "assert_eq!(format_json_compact(\"42\").unwrap(), \"42\");";
      Check "assert_eq!(format_json_compact(\"true\").unwrap(), \"true\");";
      Check "assert_eq!(format_json_compact(\"false\").unwrap(), \
      \"false\");";
      Check "assert_eq!(format_json_compact(\"null\").unwrap(), \"null\");";
      Check "assert_eq!(format_json_compact(r#\"\"string\"\"#).unwrap(), \
      r#\"\"string\"\"#);" ]

(* src/text_formatting.rs:514 *)
let test_proper_join () =
  scenario
    [ Setup "let empty: Vec<String> = vec![];";
      Check "assert_eq!(proper_join(&empty), \"\");";
      Check "assert_eq!(proper_join(&[\"apple\"]), \"apple\");";
      Check "assert_eq!(proper_join(&[\"apple\", \"banana\"]), \"apple and \
      banana\");";
      Check "assert_eq!( proper_join(&[\"apple\", \"banana\", \
      \"cherry\"]), \"apple, banana and cherry\");";
      Check "assert_eq!( proper_join(&[\"apple\", \"banana\", \"cherry\", \
      \"date\"]), \"apple, banana, cherry and date\");" ]

(* ---- src/theme_picker.rs ---- *)

(* src/theme_picker.rs:418 *)
let render_buffer () =
  scenario
    [ Setup "let area = Rect::new(0, 0, width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "renderable.render(area, &mut buf);";
      Act "buf" ]

(* src/theme_picker.rs:443 *)
let preview_line_number () =
  scenario
    [ Setup "let trimmed = line.trim_start();";
      Setup "let digits_len = \
      trimmed.chars().take_while(char::is_ascii_digit).count();";
      Act "if digits_len == 0 { return None; }";
      Setup "let digits = &trimmed[..digits_len];";
      Act "if !trimmed[digits_len..].starts_with(' ') { return None; }";
      Act "digits.parse::<usize>().ok()" ]

(* src/theme_picker.rs:456 *)
let preview_line_marker () =
  scenario
    [ Setup "let trimmed = line.trim_start();";
      Setup "let digits_len = \
      trimmed.chars().take_while(char::is_ascii_digit).count();";
      Act "if digits_len == 0 { return None; }";
      Setup "let mut chars = trimmed[digits_len..].chars();";
      Act "if chars.next()? != ' ' { return None; }";
      Act "chars.next()" ]

(* src/theme_picker.rs:470 *)
let theme_picker_uses_half_width_with_stacked_fallback_preview () =
  scenario
    [ Setup "let params = build_theme_picker_params( /*current_name*/ \
      None, /*codex_home*/ None, /*terminal_width*/ None, );";
      Check "assert_eq!(params.side_content_width, \
      SideContentWidth::Half);";
      Check "assert_eq!(params.side_content_min_width, \
      WIDE_PREVIEW_MIN_WIDTH);";
      Check "assert!(params.stacked_side_content.is_some());" ]

(* src/theme_picker.rs:480 *)
let theme_picker_items_include_search_values_for_preview_mapping () =
  scenario
    [ Setup "let params = build_theme_picker_params( /*current_name*/ \
      None, /*codex_home*/ None, /*terminal_width*/ None, );";
      Check "assert!( params.items.iter().all(|item| \
      item.search_value.is_some()), \"theme picker preview mapping relies \
      on item search_value to stay aligned with final item order\");" ]

(* src/theme_picker.rs:491 *)
let wide_preview_renders_all_lines_with_vertical_center_and_left_inset () =
  scenario
    [ Setup "let lines = render_lines( &ThemePreviewWideRenderable, \
      /*width*/ 80, /*height*/ 20, );";
      Setup "let numbered_rows: Vec<usize> = lines .iter() .enumerate() \
      .filter_map(|(idx, line)| preview_line_number(line).map(|_| idx)) \
      .collect();";
      Setup "let total_preview_lines = WIDE_PREVIEW_ROWS.len();";
      Check "assert_eq!(numbered_rows.len(), total_preview_lines);";
      Setup "let first_row = *numbered_rows .first() .expect(\"expected at \
      least one preview row\");";
      Setup "let last_row = *numbered_rows .last() .expect(\"expected at \
      least one preview row\");";
      Check "assert!( first_row > 0, \"expected top padding before \
      centered preview\");";
      Check "assert!( last_row < 19, \"expected bottom padding after \
      centered preview\");";
      Setup "let first_line = &lines[first_row];";
      Check "assert!( first_line.starts_with(\"31 fn summarize\"), \
      \"expected wide preview to start after a 2-char inset\");";
      Setup "let markers: Vec<char> = lines .iter() .filter_map(|line| \
      preview_line_marker(line)) .collect();";
      Check "assert!( markers.contains(&'+'), \"expected wide preview to \
      include at least one addition line\");";
      Check "assert!( markers.contains(&'-'), \"expected wide preview to \
      include at least one removal line\");" ]

(* src/theme_picker.rs:541 *)
let narrow_preview_renders_single_add_and_single_remove_in_four_lines () =
  scenario
    [ Setup "let lines = render_lines( &ThemePreviewNarrowRenderable, \
      /*width*/ 80, /*height*/ 6, );";
      Setup "let numbered_lines: Vec<usize> = lines .iter() \
      .filter_map(|line| preview_line_number(line)) .collect();";
      Setup "let markers: Vec<char> = lines .iter() .filter_map(|line| \
      preview_line_marker(line)) .collect();";
      Check "assert_eq!(numbered_lines, vec![12, 13, 13, 14]);";
      Check "assert_eq!(markers.len(), 4);";
      Check "assert_eq!(markers.iter().filter(|&&m| m == '+').count(), 1);";
      Check "assert_eq!(markers.iter().filter(|&&m| m == '-').count(), 1);";
      Setup "let first_numbered = lines .iter() .find(|line| \
      preview_line_number(line).is_some()) .expect(\"expected at least one \
      rendered preview row\");";
      Check "assert!( first_numbered.starts_with(\"12 fn greet\"), \
      \"expected narrow preview line numbers to start at the left edge\");" ]

(* src/theme_picker.rs:571 *)
let subtitle_uses_tilde_path_when_codex_home_under_home_directory () =
  scenario
    [ Setup "let home = dirs::home_dir().expect(\"home directory should be \
      available\");";
      Setup "let codex_home = home.join(\".codex\");";
      Setup "let subtitle = theme_picker_subtitle(Some(&codex_home), \
      Some(200));";
      Check "assert!(subtitle.contains(\"~\"));";
      Check "assert!(subtitle.contains(\"directory\"));" ]

(* src/theme_picker.rs:582 *)
let subtitle_falls_back_when_tilde_path_subtitle_is_too_wide () =
  scenario
    [ Setup "let home = dirs::home_dir().expect(\"home directory should be \
      available\");";
      Setup "let long_segment = \"a\".repeat(120);";
      Setup "let codex_home = home.join(long_segment).join(\".codex\");";
      Setup "let subtitle = theme_picker_subtitle(Some(&codex_home), \
      Some(140));";
      Check "assert_eq!(subtitle, PREVIEW_FALLBACK_SUBTITLE);" ]

(* src/theme_picker.rs:593 *)
let subtitle_falls_back_to_preview_instructions_without_tilde_path () =
  scenario
    [ Setup "let subtitle = theme_picker_subtitle(/*codex_home*/ None, \
      /*terminal_width*/ None);";
      Check "assert_eq!(subtitle, PREVIEW_FALLBACK_SUBTITLE);" ]

(* src/theme_picker.rs:600 *)
let subtitle_falls_back_for_94_column_terminal_side_by_side_layout () =
  scenario
    [ Setup "let home = dirs::home_dir().expect(\"home directory should be \
      available\");";
      Setup "let codex_home = home.join(\".codex\");";
      Setup "let subtitle = theme_picker_subtitle(Some(&codex_home), \
      Some(94));";
      Check "assert_eq!(subtitle, PREVIEW_FALLBACK_SUBTITLE);" ]

(* src/theme_picker.rs:610 *)
let unavailable_configured_theme_falls_back_to_configured_or_default_selection () =
  scenario
    [ Setup "let configured_or_default_theme = \
      highlight::configured_theme_name();";
      Setup "let params = build_theme_picker_params( \
      Some(\"not-a-real-theme\"), /*codex_home*/ None, Some(120), );";
      Setup "let selected_idx = params .initial_selected_idx \
      .expect(\"expected selected index for active fallback theme\");";
      Setup "let selected_name = params.items[selected_idx] .search_value \
      .as_deref() .expect(\"expected search value to contain canonical \
      theme name\");";
      Check "assert_eq!(selected_name, configured_or_default_theme);" ]

(* src/theme_picker.rs:631 *)
let model_tests_module = "mod model_tests;"

(* ---- src/theme_picker_model_tests.rs ---- *)

(* src/theme_picker_model_tests.rs:9 *)
let model_theme_files_preview_select_and_restore () =
  scenario
    [ Act "if std::env::var_os(\"CODEX_MODEL_THEME_TEST_CHILD\").is_none() \
      { let output = \
      std::process::Command::new(std::env::current_exe().unwrap()) .args([ \
      \"--exact\", \
      \"theme_picker::model_tests::model_theme_files_preview_select_and_restore\", \
      \"--nocapture\", ]) .env(\"CODEX_MODEL_THEME_TEST_CHILD\", \"1\") // \
      Reproduce SSH forwardi...";
      Setup "let original = highlight::current_syntax_theme();";
      Setup "let (tx, mut rx) = tokio::sync::mpsc::unbounded_channel();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let mut snapshot = String::new();";
      Act "for name in [\"ada\", \"babbage\", \"curie\", \"cushman\", \
      \"dali\", \"davinci\"] { ... }";
      Snapshot "insta::assert_snapshot!(snapshot);" ]

(* ---- src/thread_color_tests.rs ---- *)

(* src/thread_color_tests.rs:10 *)
let assignments_reach_all_fourteen_default_accents () =
  scenario
    [ Setup "let themes = two_face::theme::extra();";
      Act "for name in [ EmbeddedThemeName::CatppuccinLatte, \
      EmbeddedThemeName::CatppuccinMocha, ] { ... }" ]

(* src/thread_color_tests.rs:26 *)
let theme_colors_are_preserved_without_a_replacement_palette () =
  scenario
    [ Setup "let foreground = ThemeColor { r: 120, g: 120, b: 120, a: 255, \
      };";
      Setup "let accent = ThemeColor { r: 121, ..foreground };";
      Setup "let mut theme = Theme::default();";
      Act "theme.settings.foreground = Some(foreground);";
      Act "theme.scopes = [foreground, accent, accent] .into_iter() \
      .map(|color| ThemeItem { scope: \"keyword\".parse().unwrap(), style: \
      StyleModifier { foreground: Some(color), ..StyleModifier::default() \
      }, }) .collect();";
      Act "theme.scopes.push(ThemeItem { scope: \
      \"invalid\".parse().unwrap(), style: StyleModifier { foreground: \
      Some(ThemeColor { r: 122, ..foreground }), background: Some(accent), \
      ..StyleModifier::default() }, });";
      Setup "let colors = theme_accents(&theme);";
      Check "assert_eq!(colors, \
      vec![convert_syntect_color(accent).unwrap()]);";
      Check "assert_eq!( color_for_id(ThreadId::from_u128(/*value*/ 1), \
      &colors), colors[0] );";
      Act "theme.scopes.clear();";
      Check "assert_eq!( color_for_id(ThreadId::from_u128(/*value*/ 1), \
      &theme_accents(&theme)), Color::Reset );" ]

(* src/thread_color_tests.rs:74 *)
let theme_revision_refreshes_the_cached_palette () =
  scenario
    [ Setup "let id = ThreadId::from_u128(/*value*/ 1);";
      Setup "let revision = syntax_theme_revision();";
      Act "PALETTE.set(Some((revision.wrapping_sub(1), Vec::new())));";
      Check "assert_eq!( thread_color(id), color_for_id(id, \
      &theme_accents(&current_syntax_theme())) );";
      Act "PALETTE.with_borrow(|cached| \
      assert_eq!(cached.as_ref().unwrap().0, revision));" ]

(* ---- src/thread_links_tests.rs ---- *)

(* src/thread_links_tests.rs:7 *)
let only_exact_thread_links_are_navigable () =
  scenario
    [ Check "assert_eq!( thread_id(&format!(\"codex://threads/{ID}\")), \
      ThreadId::from_string(ID).ok() );";
      Act "for destination in [ format!(\"https://threads/{ID}\"), \
      format!(\"codex://threads/{ID}/extra\"), \
      format!(\"codex://threads/{ID}?other=1\"), \
      format!(\"codex://threads/{ID}#fragment\"), \
      format!(\"codex://threads/\\u{7}{ID}\"), \
      \"codex://threads/not-a-thread\".to_string(), ] { ... }" ]

(* src/thread_links_tests.rs:25 *)
let thread_links_are_clickable_without_desktop_hyperlinks () =
  scenario
    [ Setup "use crate::terminal_hyperlinks::HyperlinkLine;";
      Setup "use ratatui::text::Line;";
      Setup "let destination = format!(\"codex://threads/{ID}\");";
      Setup "let mut line = HyperlinkLine::new(Line::default());";
      Act "line.push_span(\"Other thread\".into(), Some(&destination));";
      Check "assert_eq!(line.hyperlinks.len(), 1);";
      Setup "let link = &line.hyperlinks[0];";
      Check "assert_eq!( (link.interaction_destination(), \
      link.terminal_destination()), (Some(destination), None) );" ]

let all_scenarios =
  [ with_scrollback ();
    get_cursor_position ();
    append_lines ();
    scroll_region_up ();
    scroll_region_down ();
    provider_catalog ();
    client_settings ();
    test_path_display ();
    session_source_cli ();
    skill_scope_user ();
    skill_scope_repo ();
    from_app_server_wire ();
    local_image_uri ();
    image_generation_cell ();
    truncate_text_respects_the_grapheme_limit_and_leaves_room_for_ellipsis ();
    test_truncate_emoji ();
    test_truncate_unicode_combining_characters ();
    test_truncate_very_long_text ();
    test_format_json_compact_simple_object ();
    test_format_json_compact_nested_object ();
    test_center_truncate_doesnt_truncate_short_path ();
    test_center_truncate_truncates_long_path ();
    test_center_truncate_truncates_long_windows_path ();
    test_center_truncate_handles_long_segment ();
    test_format_json_compact_array ();
    test_format_json_compact_already_compact ();
    test_format_json_compact_with_whitespace ();
    test_format_json_compact_invalid_json ();
    test_format_json_compact_empty_object ();
    test_format_json_compact_empty_array ();
    test_format_json_compact_primitive_values ();
    test_proper_join ();
    render_buffer ();
    preview_line_number ();
    preview_line_marker ();
    theme_picker_uses_half_width_with_stacked_fallback_preview ();
    theme_picker_items_include_search_values_for_preview_mapping ();
    wide_preview_renders_all_lines_with_vertical_center_and_left_inset ();
    narrow_preview_renders_single_add_and_single_remove_in_four_lines ();
    subtitle_uses_tilde_path_when_codex_home_under_home_directory ();
    subtitle_falls_back_when_tilde_path_subtitle_is_too_wide ();
    subtitle_falls_back_to_preview_instructions_without_tilde_path ();
    subtitle_falls_back_for_94_column_terminal_side_by_side_layout ();
    unavailable_configured_theme_falls_back_to_configured_or_default_selection ();
    model_theme_files_preview_select_and_restore ();
    assignments_reach_all_fourteen_default_accents ();
    theme_colors_are_preserved_without_a_replacement_palette ();
    theme_revision_refreshes_the_cached_palette ();
    only_exact_thread_links_are_navigable ();
    thread_links_are_clickable_without_desktop_hyperlinks () ]

(* ---- executable semantic pins ---- *)
(* text_formatting.rs pure logic over the production
   bodies: grapheme truncation, JSON compacting, centre-
   truncated paths (incl. the long-single-segment case)
   and proper_join. *)
let text_formatting_pin =
  let module P = Codex_precision_table_text in
  P.truncate_text "Hello, world!" 8 = "Hello..."
  && P.truncate_text "Hello" 3 = "..."
  && P.truncate_text "Hello" 2 = "He"
  && P.truncate_text "Hello" 5 = "Hello"
  && P.format_json_compact "{ \"name\": \"John\", \"age\": 30 }"
     = Some "{\"name\": \"John\", \"age\": 30}"
  && P.format_json_compact "{\"invalid\": json syntax}" = None
  && P.format_json_compact "42" = Some "42"
  && P.center_truncate_path "~/hello/the/fox/is/very/fast" 24
     = "~/hello/the/\xe2\x80\xa6/very/fast"
  && P.center_truncate_path
       "~/supercalifragilisticexpialidocious" 18
     = "~/\xe2\x80\xa6cexpialidocious"
  && Codex_text.center_truncate_path
       "~/supercalifragilisticexpialidocious" 18
     = "~/\xe2\x80\xa6cexpialidocious"
  && P.proper_join [] = ""
  && P.proper_join [ "apple"; "banana" ] = "apple and banana"
  && P.proper_join [ "apple"; "banana"; "cherry" ]
     = "apple, banana and cherry"
