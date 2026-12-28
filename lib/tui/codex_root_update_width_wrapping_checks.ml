(* Root update-version, width and wrapping checks: body transcription. Upstream:
   src/update_versions.rs (11),
   src/updates_cache_tests.rs (1),
   src/user_prompt_tests.rs (1),
   src/width.rs (5),
   src/windows_sandbox_tests.rs (1),
   src/workspace_messages_tests.rs (2),
   src/worktree_startup_tests.rs (4),
   src/wrapping.rs (49),
   src/wrapping_reuse_tests.rs (2) at 52baeae
   (76 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   update version comparison/cache, user prompt, unicode width,
   Windows sandbox, workspace messages, worktree startup and line
   wrapping incl. reuse tests.
   Inputs, keys, widths, snapshot names and asserted
   text/styles follow upstream.
   ococ overlap: mini/tui_input/tui_dialog shapes
   registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/update_versions.rs ---- *)

(* src/update_versions.rs:78 *)
let search_mcp_requires_a_compatible_daemon () =
  scenario
    [ Act "for (client, server, expected) in [ (\"0.9.0\", Some(\"0.9.0\"), \
       true), (\"0.9.0\", Some(\"0.10.0\"), true), (\"0.10.0\", \
       Some(\"0.9.0\"), false), (\"0.10.0\", Some(\"0.10...." ]

(* src/update_versions.rs:98 *)
let extracts_version_from_latest_tag () =
  scenario
    [ Check "assert_eq!( extract_version_from_latest_tag(\"rust-v1.5.0\").ex\
       pect(\"failed to parse version\"), \"1.5.0\" );" ]

(* src/update_versions.rs:106 *)
let latest_tag_without_prefix_is_invalid () =
  scenario
    [ Check "assert!(extract_version_from_latest_tag(\"v1.5.0\").is_err());" ]

(* src/update_versions.rs:111 *)
let prerelease_version_is_not_considered_newer () =
  scenario
    [ Check "assert_eq!(is_newer(\"0.11.0-beta.1\", \"0.11.0\"), None);";
      Check "assert_eq!(is_newer(\"1.0.0-rc.1\", \"1.0.0\"), None);" ]

(* src/update_versions.rs:117 *)
let plain_semver_comparisons_work () =
  scenario
    [ Check "assert_eq!(is_newer(\"0.11.1\", \"0.11.0\"), Some(true));";
      Check "assert_eq!(is_newer(\"0.11.0\", \"0.11.1\"), Some(false));";
      Check "assert_eq!(is_newer(\"1.0.0\", \"0.9.9\"), Some(true));";
      Check "assert_eq!(is_newer(\"0.9.9\", \"1.0.0\"), Some(false));" ]

(* src/update_versions.rs:125 *)
let source_build_version_is_not_checked () =
  scenario
    [ Check "assert!(is_source_build_version(\"0.0.0\"));";
      Check "assert!(!is_source_build_version(\"0.1.0\"));" ]

(* src/update_versions.rs:131 *)
let whitespace_is_ignored () =
  scenario
    [ Check "assert_eq!(parse_version(\" 1.2.3 \\n\"), Some((1, 2, 3)));";
      Check "assert_eq!(is_newer(\" 1.2.3 \", \"1.2.2\"), Some(true));" ]

(* src/update_versions.rs:137 *)
let stable_clients_only_warn_for_older_releases () =
  scenario
    [ Act "for (client, server, expected) in [ (\"0.152.1\", \"0.152.0\", \
       Some(ServerVersionNoticeKind::Older)), (\"0.153.0\", \"0.152.1\", \
       Some(ServerVersionNoticeKind::Older)..." ]

(* src/update_versions.rs:163 *)
let prerelease_clients_compare_within_the_same_release_line () =
  scenario
    [ Act "for (newer, older) in [ (\"0.155.0-alpha.23\", \
       \"0.155.0-alpha.22\"), (\"0.155.0-alpha.24\", \
       \"0.155.0-alpha.23\"), (\"0.153.0-alpha.10\", \"0.153.0-alpha.9\"), \
       (\"0.153...." ]

(* src/update_versions.rs:183 *)
let prerelease_clients_on_other_release_lines_and_local_clients_warn_for_mismatches () =
  scenario
    [ Act "for (client, server) in [ (\"0.155.0-alpha.23\", \"0.156.0\"), \
       (\"0.155.0-alpha.12\", \"0.154.0\"), (\"0.0.0\", \"0.153.0\"), \
       (\"0.0.0\", \"0.153.0-alpha.10\"), (\"0.153.0+de..." ]

(* src/update_versions.rs:201 *)
let unknown_or_malformed_versions_do_not_produce_notices () =
  scenario
    [ Act "for version in [ \"unknown\", \"dev\", \"0.0.0.0\", \"0.153\", \
       \"0.153.0.1\", \" 0.153.0\", \"+0.153.0\", \"0.0153.0\", \
       \"0.153.0-alpha.01\", \"0.153.0-alpha..1\", ] { ... }" ]

(* ---- src/updates_cache_tests.rs ---- *)

(* src/updates_cache_tests.rs:6 *)
let dismiss_version_creates_cache_file_when_missing () =
  scenario
    [ Setup "let codex_home = tempdir().expect(\"temp codex home\");";
      Setup "let version_file = version_filepath(codex_home.path());";
      Act "dismiss_version(codex_home.path(), \"999.0.0\") .await \
       .expect(\"dismiss version\");";
      Setup "let info = read_version_info(&version_file).expect(\"read \
       version info\");";
      Check "assert_eq!(info.last_checked_at, DateTime::<Utc>::UNIX_EPOCH);";
      Check "assert_eq!( ( info.latest_version.as_str(), \
       info.dismissed_version.as_deref() ), (\"999.0.0\", \
       Some(\"999.0.0\")) );" ]

(* ---- src/user_prompt_tests.rs ---- *)

(* src/user_prompt_tests.rs:5 *)
let extract_prompt_request_returns_text_after_last_delimiter () =
  scenario
    [ Setup "let message = \"# Context\\n## My request for \
       Codex:\\nFirst\\n## My request for Codex:\\n Second\\n\";";
      Check "assert_eq!( extract_prompt_request_with_offset(message), \
       (\"Second\", message.find(\"Second\").expect(\"request offset\")) );" ]

(* ---- src/width.rs ---- *)

(* src/width.rs:141 *)
let display_width_matches_ratatui_halfwidth_sound_marks_without_overflow () =
  scenario
    [ Check "assert_eq!(display_width(\"ｶﾞﾊﾟ\"), 4);";
      Check "assert_eq!(display_width(\"ｶﾞﾞ\"), 3);";
      Check "assert_eq!(display_width(\"界ﾞ\"), 3);";
      Setup "let text = \"a\".repeat(65_536);";
      Check "assert_eq!(display_width(&text), 65_536);";
      Check "assert_eq!(line_width(&Line::from(text)), 65_536);" ]

(* src/width.rs:152 *)
let ambiguous_width_counts_the_extra_cells_and_native_history_wrap_gaps () =
  scenario
    [ Setup "let mode = AmbiguousWidth::Wide;";
      Check "assert_eq!(mode.measure(\"①←Ⅰαé\"), 10);";
      Setup "let controls = \"a１あｶﾞe\\u{301}─█👩‍💻\";";
      Check "assert_eq!(mode.measure(controls), display_width(controls));";
      Setup "let line = Line::from(\"ab①①\");";
      Check "assert_eq!(physical_row_count(&line, /*wrap_width*/ 3, mode), \
       3);";
      Check "assert_eq!( physical_row_count(&line, /*wrap_width*/ 3, \
       AmbiguousWidth::Narrow), 2 );" ]

(* src/width.rs:166 *)
let narrow_characters_in_a_cluster_can_straddle_the_right_edge () =
  scenario
    [ Act "for cluster in [\"ｶﾞ\", \"क्ष\"] { ... }" ]

(* src/width.rs:177 *)
let usable_content_width_returns_none_when_reserved_exhausts_width () =
  scenario
    [ Check "assert_eq!( usable_content_width(/*total_width*/ 0, \
       /*reserved_cols*/ 0), None );";
      Check "assert_eq!( usable_content_width(/*total_width*/ 2, \
       /*reserved_cols*/ 2), None );";
      Check "assert_eq!( usable_content_width(/*total_width*/ 3, \
       /*reserved_cols*/ 4), None );";
      Check "assert_eq!( usable_content_width(/*total_width*/ 5, \
       /*reserved_cols*/ 4), Some(1) );" ]

(* src/width.rs:197 *)
let usable_content_width_u16_matches_usize_variant () =
  scenario
    [ Check "assert_eq!( usable_content_width_u16(/*total_width*/ 2, \
       /*reserved_cols*/ 2), None );";
      Check "assert_eq!( usable_content_width_u16(/*total_width*/ 5, \
       /*reserved_cols*/ 4), Some(1) );" ]

(* ---- src/windows_sandbox_tests.rs ---- *)

(* src/windows_sandbox_tests.rs:8 *)
let windows_sandbox_server_policy_controls_setup_choices () =
  scenario
    [ Act "for (configured, allowed, mode, expected) in [ ( \
       Some(\"unelevated\"), serde_json::Value::Null, Some(Unelevated), \
       (true, true, false, true), ), ( Some(\"uneleva...";
      Act "for (key, mode) in [ (\"elevated_windows_sandbox\", Elevated), \
       (\"experimental_windows_sandbox\", Unelevated), \
       (\"enable_experimental_windows_sandbox\", Unelevated...";
      Setup "let unknown = WindowsSandboxConfig::default();";
      Check "assert!(!unknown.allows(Elevated));";
      Check "assert!(!unknown.allows(Unelevated));" ]

(* ---- src/workspace_messages_tests.rs ---- *)

(* src/workspace_messages_tests.rs:6 *)
let workspace_headline_from_response_uses_first_non_empty_headline () =
  scenario
    [ Setup "let response = GetWorkspaceMessagesResponse { gateway: None, \
       feature_enabled: true, messages: vec![ WorkspaceMessage { \
       message_id: \"archived-headline\".to_str...";
      Check "assert_eq!( workspace_headline_from_response(response), \
       WorkspaceHeadlineFetchResult::Available(Some(\"Workspace \
       headline\".to_string())) );" ]

(* src/workspace_messages_tests.rs:49 *)
let workspace_headline_from_response_reports_feature_disabled () =
  scenario
    [ Setup "let response = GetWorkspaceMessagesResponse { gateway: None, \
       feature_enabled: false, messages: Vec::new(), };";
      Check "assert_eq!( workspace_headline_from_response(response), \
       WorkspaceHeadlineFetchResult::FeatureDisabled );" ]

(* ---- src/worktree_startup_tests.rs ---- *)

(* src/worktree_startup_tests.rs:7 *)
let recovery_message_names_checkout_and_safe_manual_action () =
  scenario
    [ Setup "let recovery = StartupRecovery { root: \
       PathBuf::from(\"checkout with spaces\"), finished: \
       AtomicBool::new(true), };";
      Snapshot "insta::assert_snapshot!(recovery.message(), @r#\" Startup \
       did not finish binding a thread to this worktree: \"checkout with \
       spaces\" The checkout was kept. Insp..." ]

(* src/worktree_startup_tests.rs:22 *)
let explicit_remote_worktree_rejection_is_snapshotted () =
  scenario
    [ Setup "let cli = Cli::parse_from([\"codex\", \"--worktree\"]);";
      Setup "let endpoint = RemoteAppServerEndpoint::UnixSocket { \
       socket_path: AbsolutePathBuf::relative_to_current_dir(\"remote.sock\
       \")?, };";
      Setup "let error = crate::startup_orchestration::run_main_inner( cli, \
       Arg0DispatchPaths::default(), LoaderOverrides::default(), \
       Some(endpoint), std::future::ready(O...";
      Snapshot "insta::assert_snapshot!(error.to_string(), @\"`--worktree` \
       is only supported for local sessions\");";
      Act "Ok(())" ]

(* src/worktree_startup_tests.rs:41 *)
let latest_directory_uses_turn_context_and_preserves_fallback () =
  scenario
    [ Setup "let dir = tempfile::tempdir()?;";
      Setup "let fallback = dir.path().join(\"old\");";
      Setup "let latest = dir.path().join(\"latest\");";
      Setup "let path = dir.path().join(\"rollout.jsonl\");";
      Setup "let turn = serde_json::json!({ \"timestamp\": \
       \"2026-09-04T00:00:00Z\", \"type\": \"turn_context\", \"payload\": \
       { \"cwd\": latest, \"approval_policy\": \"never\", \"sandbox_...";
      Act "std::fs::write(&path, format!(\"{turn}\\n\"))?;";
      Check "assert_eq!( latest_thread_cwd(Some(path.clone()), \
       fallback.clone()).await, latest );";
      Act "std::fs::write(&path, \"\")?;";
      Check "assert_eq!( latest_thread_cwd(Some(path), \
       fallback.clone()).await, fallback );";
      Check "assert_eq!( latest_thread_cwd(/*path*/ None, \
       fallback.clone()).await, fallback );";
      Act "Ok(())" ]

(* src/worktree_startup_tests.rs:70 *)
let refreshed_bundle_rechecks_source_during_config_reload () =
  scenario
    [ Setup "let dir = tempfile::tempdir()?;";
      Setup "let source = dir.path().join(\"source\");";
      Setup "let nested = source.join(\".codex\");";
      Setup "let destination = dir.path().join(\"checkout\");";
      Act "for path in [&nested, &destination] { ... }";
      Act "#[cfg(unix)] let source_cwd = { let alias = \
       dir.path().join(\"alias\"); std::os::unix::fs::symlink(&nested, \
       &alias)?; alias };";
      Act "#[cfg(not(unix))] let source_cwd = nested.clone();";
      Act "std::fs::create_dir(source.join(\".git\"))?;";
      Act "std::fs::write(source.join(\".git/HEAD\"), \"ref: \
       refs/heads/main\\n\")?;";
      Setup "let mut loader_overrides = \
       LoaderOverrides::without_managed_config_for_tests();";
      Act "loader_overrides.ignore_user_config = true;";
      Setup "let manager = codex_worktree::WorktreeManager::new(codex_worktr\
       ee::WorktreeSettings::for_cli( dir.path(), /*desktop*/ None, )?);" ]

(* ---- src/wrapping.rs ---- *)

(* src/wrapping.rs:1498 *)
let reuse_tests_module =
  "#[path = \"wrapping_reuse_tests.rs\"] mod reuse_tests;"

(* src/wrapping.rs:1509 *)
let concat_line () =
  scenario
    [ Act "line.spans .iter() .map(|s| s.content.as_ref()) \
       .collect::<String>()" ]

(* src/wrapping.rs:1517 *)
let trivial_unstyled_no_indents_wide_width () =
  scenario
    [ Setup "let line = Line::from(\"hello\");";
      Setup "let out = word_wrap_line(&line, /*width_or_options*/ 10);";
      Check "assert_eq!(out.len(), 1);";
      Check "assert_eq!(concat_line(&out[0]), \"hello\");" ]

(* src/wrapping.rs:1525 *)
let narrow_wrap_ranges_preserve_compound_graphemes () =
  scenario
    [ Check "assert_eq!( wrap_ranges_trim(\"👩‍💻e\\u{301}x\", \
       /*width_or_options*/ 2), vec![0..11, 11..15], );";
      Act "for text in [\"\\u { ... }";
      Check "assert_eq!( wrap_ranges( \"\\u{301}\\u{302}\", \
       /*width_or_options*/ 2, AmbiguousWidth::Narrow ), vec![0..5], );" ]

(* src/wrapping.rs:1547 *)
let simple_unstyled_wrap_narrow_width () =
  scenario
    [ Setup "let line = Line::from(\"hello world\");";
      Setup "let out = word_wrap_line(&line, /*width_or_options*/ 5);";
      Check "assert_eq!(out.len(), 2);";
      Check "assert_eq!(concat_line(&out[0]), \"hello\");";
      Check "assert_eq!(concat_line(&out[1]), \"world\");" ]

(* src/wrapping.rs:1556 *)
let simple_styled_wrap_preserves_styles () =
  scenario
    [ Setup "let line = Line::from(vec![\"hello \".red(), \"world\".into()]);";
      Setup "let out = word_wrap_line(&line, /*width_or_options*/ 6);";
      Check "assert_eq!(out.len(), 2);";
      Check "assert_eq!(concat_line(&out[0]), \"hello\");";
      Check "assert_eq!(out[0].spans.len(), 1);";
      Check "assert_eq!(out[0].spans[0].style.fg, Some(Color::Red));";
      Check "assert_eq!(concat_line(&out[1]), \"world\");";
      Check "assert_eq!(out[1].spans.len(), 1);";
      Check "assert_eq!(out[1].spans[0].style.fg, None);" ]

(* src/wrapping.rs:1571 *)
let with_initial_and_subsequent_indents () =
  scenario
    [ Setup "let opts = RtOptions::new(/*width*/ 8) \
       .initial_indent(Line::from(\"- \")) \
       .subsequent_indent(Line::from(\" \"));";
      Setup "let line = Line::from(\"hello world foo\");";
      Setup "let out = word_wrap_line(&line, opts);";
      Check "assert!(concat_line(&out[0]).starts_with(\"- \"));";
      Check "assert!(concat_line(&out[1]).starts_with(\" \"));";
      Check "assert!(concat_line(&out[2]).starts_with(\" \"));";
      Check "assert_eq!(concat_line(&out[0]), \"- hello\");";
      Check "assert_eq!(concat_line(&out[1]), \" world\");";
      Check "assert_eq!(concat_line(&out[2]), \" foo\");" ]

(* src/wrapping.rs:1588 *)
let empty_initial_indent_subsequent_spaces () =
  scenario
    [ Setup "let opts = RtOptions::new(/*width*/ 8) \
       .initial_indent(Line::from(\"\")) .subsequent_indent(Line::from(\" \
       \"));";
      Setup "let line = Line::from(\"hello world foobar\");";
      Setup "let out = word_wrap_line(&line, opts);";
      Check "assert!(concat_line(&out[0]).starts_with(\"hello\"));";
      Act "for l in &out[1..] { ... }" ]

(* src/wrapping.rs:1601 *)
let empty_input_yields_single_empty_line () =
  scenario
    [ Setup "let line = Line::from(\"\");";
      Setup "let out = word_wrap_line(&line, /*width_or_options*/ 10);";
      Check "assert_eq!(out.len(), 1);";
      Check "assert_eq!(concat_line(&out[0]), \"\");" ]

(* src/wrapping.rs:1617 *)
let multiple_spaces_between_words_dont_start_next_line_with_spaces () =
  scenario
    [ Setup "let line = Line::from(\"hello world\");";
      Setup "let out = word_wrap_line(&line, /*width_or_options*/ 8);";
      Check "assert_eq!(out.len(), 2);";
      Check "assert_eq!(concat_line(&out[0]), \"hello\");";
      Check "assert_eq!(concat_line(&out[1]), \"world\");" ]

(* src/wrapping.rs:1626 *)
let break_words_false_allows_overflow_for_long_word () =
  scenario
    [ Setup "let opts = RtOptions::new(/*width*/ \
       5).break_words(/*break_words*/ false);";
      Setup "let line = Line::from(\"supercalifragilistic\");";
      Setup "let out = word_wrap_line(&line, opts);";
      Check "assert_eq!(out.len(), 1);";
      Check "assert_eq!(concat_line(&out[0]), \"supercalifragilistic\");" ]

(* src/wrapping.rs:1635 *)
let hyphen_splitter_breaks_at_hyphen () =
  scenario
    [ Setup "let line = Line::from(\"hello-world\");";
      Setup "let out = word_wrap_line(&line, /*width_or_options*/ 7);";
      Check "assert_eq!(out.len(), 2);";
      Check "assert_eq!(concat_line(&out[0]), \"hello-\");";
      Check "assert_eq!(concat_line(&out[1]), \"world\");" ]

(* src/wrapping.rs:1644 *)
let indent_consumes_width_leaving_one_char_space () =
  scenario
    [ Setup "let opts = RtOptions::new(/*width*/ 4) \
       .initial_indent(Line::from(\">>>>\")) \
       .subsequent_indent(Line::from(\"--\"));";
      Setup "let line = Line::from(\"hello\");";
      Setup "let out = word_wrap_line(&line, opts);";
      Check "assert_eq!(out.len(), 3);";
      Check "assert_eq!(concat_line(&out[0]), \">>>>h\");";
      Check "assert_eq!(concat_line(&out[1]), \"--el\");";
      Check "assert_eq!(concat_line(&out[2]), \"--lo\");" ]

(* src/wrapping.rs:1657 *)
let wide_unicode_wraps_by_display_width () =
  scenario
    [ Setup "let line = Line::from(\"😀😀😀\");";
      Setup "let out = word_wrap_line(&line, /*width_or_options*/ 4);";
      Check "assert_eq!(out.len(), 2);";
      Check "assert_eq!(concat_line(&out[0]), \"😀😀\");";
      Check "assert_eq!(concat_line(&out[1]), \"😀\");" ]

(* src/wrapping.rs:1666 *)
let styled_split_within_span_preserves_style () =
  scenario
    [ Act "use ratatui::style::Stylize;";
      Setup "let line = Line::from(vec![\"abcd\".red()]);";
      Setup "let out = word_wrap_line(&line, /*width_or_options*/ 2);";
      Check "assert_eq!(out.len(), 2);";
      Check "assert_eq!(out[0].spans.len(), 1);";
      Check "assert_eq!(out[1].spans.len(), 1);";
      Check "assert_eq!(out[0].spans[0].style.fg, Some(Color::Red));";
      Check "assert_eq!(out[1].spans[0].style.fg, Some(Color::Red));";
      Check "assert_eq!(concat_line(&out[0]), \"ab\");";
      Check "assert_eq!(concat_line(&out[1]), \"cd\");" ]

(* src/wrapping.rs:1680 *)
let wrap_lines_applies_initial_indent_only_once () =
  scenario
    [ Setup "let opts = RtOptions::new(/*width*/ 8) \
       .initial_indent(Line::from(\"- \")) \
       .subsequent_indent(Line::from(\" \"));";
      Setup "let lines = vec![Line::from(\"hello world\"), Line::from(\"foo \
       bar baz\")];";
      Setup "let out = word_wrap_lines(lines, opts);";
      Setup "let rendered: Vec<String> = \
       out.iter().map(concat_line).collect();";
      Check "assert!(rendered[0].starts_with(\"- \"));";
      Act "for r in rendered.iter().skip(1) { ... }" ]

(* src/wrapping.rs:1698 *)
let wrap_lines_without_indents_is_concat_of_single_wraps () =
  scenario
    [ Setup "let lines = vec![Line::from(\"hello\"), Line::from(\"world!\")];";
      Setup "let out = word_wrap_lines(lines, /*width_or_options*/ 10);";
      Setup "let rendered: Vec<String> = \
       out.iter().map(concat_line).collect();";
      Check "assert_eq!(rendered, vec![\"hello\", \"world!\"]);" ]

(* src/wrapping.rs:1706 *)
let wrap_lines_accepts_borrowed_iterators () =
  scenario
    [ Setup "let lines = [Line::from(\"hello world\"), Line::from(\"foo bar \
       baz\")];";
      Setup "let out = word_wrap_lines(lines, /*width_or_options*/ 10);";
      Setup "let rendered: Vec<String> = \
       out.iter().map(concat_line).collect();";
      Check "assert_eq!(rendered, vec![\"hello\", \"world\", \"foo bar\", \
       \"baz\"]);" ]

(* src/wrapping.rs:1714 *)
let wrap_lines_accepts_str_slices () =
  scenario
    [ Setup "let lines = [\"hello world\", \"goodnight moon\"];";
      Setup "let out = word_wrap_lines(lines, /*width_or_options*/ 12);";
      Setup "let rendered: Vec<String> = \
       out.iter().map(concat_line).collect();";
      Check "assert_eq!(rendered, vec![\"hello world\", \"goodnight\", \
       \"moon\"]);" ]

(* src/wrapping.rs:1722 *)
let line_height_counts_double_width_emoji () =
  scenario
    [ Setup "let line = \"😀😀😀\".into();";
      Check "assert_eq!(word_wrap_line(&line, /*width_or_options*/ \
       4).len(), 2);";
      Check "assert_eq!(word_wrap_line(&line, /*width_or_options*/ \
       2).len(), 3);";
      Check "assert_eq!(word_wrap_line(&line, /*width_or_options*/ \
       6).len(), 1);" ]

(* src/wrapping.rs:1730 *)
let word_wrap_does_not_split_words_simple_english () =
  scenario
    [ Setup "let sample = \"Years passed, and Willowmere thrived in peace \
       and friendship. Mira’s herb garden flourished with both ordinary \
       and enchanted plants, and travel...";
      Setup "let line = Line::from(sample);";
      Setup "let lines = [line];";
      Setup "let wrapped = word_wrap_lines(&lines, /*width_or_options*/ 40);";
      Setup "let joined: String = \
       wrapped.iter().map(ToString::to_string).join(\"\\n\");";
      Check "assert_eq!( joined, r#\"Years passed, and Willowmere thrived \
       in peace and friendship. Mira’s herb garden flourished with both \
       ordinary and enchanted plants, a..." ]

(* src/wrapping.rs:1749 *)
let ascii_space_separator_with_no_hyphenation_keeps_url_intact () =
  scenario
    [ Setup "let line = Line::from( \
       \"http://example.com/long-url-with-dashes-wider-than-terminal-window\
       /blah-blah-blah-text/more-gibberish-text\", );";
      Setup "let opts = RtOptions::new(/*width*/ 24) \
       .word_separator(textwrap::WordSeparator::AsciiSpace) \
       .word_splitter(textwrap::WordSplitter::NoHyphenation) .break_wor...";
      Setup "let out = word_wrap_line(&line, opts);";
      Check "assert_eq!(out.len(), 1);";
      Check "assert_eq!( concat_line(&out[0]), \
       \"http://example.com/long-url-with-dashes-wider-than-terminal-window\
       /blah-blah-blah-text/more-gibberish-text\" );" ]

(* src/wrapping.rs:1768 *)
let text_contains_url_like_matches_expected_tokens () =
  scenario
    [ Setup "let positives = [ \"https://example.com/a/b\", \
       \"ftp://host/path\", \"www.example.com/path?x=1\", \
       \"example.test/path#frag\", \"localhost:3000/api\", \
       \"127.0.0.1:8080/h...";
      Act "for text in positives { ... }" ]

(* src/wrapping.rs:1788 *)
let text_contains_url_like_rejects_non_urls () =
  scenario
    [ Setup "let negatives = [ \"src/main.rs\", \"foo/bar\", \"key:value\", \
       \"just-some-text-with-dashes\", \"hello.world\", ];";
      Act "for text in negatives { ... }" ]

(* src/wrapping.rs:1806 *)
let line_contains_url_like_checks_across_spans () =
  scenario
    [ Setup "let line = Line::from(vec![ \"see \".into(), \
       \"https://example.com/a/very/long/path\".cyan(), \" for \
       details\".into(), ]);";
      Check "assert!(line_contains_url_like(&line));" ]

(* src/wrapping.rs:1817 *)
let line_has_mixed_url_and_non_url_tokens_detects_prose_plus_url () =
  scenario
    [ Setup "let line = Line::from(\"see https://example.com/path for \
       details\");";
      Check "assert!(line_has_mixed_url_and_non_url_tokens(&line));" ]

(* src/wrapping.rs:1823 *)
let line_has_mixed_url_and_non_url_tokens_ignores_pipe_prefix () =
  scenario
    [ Setup "let line = Line::from(vec![\" │ \".into(), \
       \"https://example.com/path\".into()]);";
      Check "assert!(!line_has_mixed_url_and_non_url_tokens(&line));" ]

(* src/wrapping.rs:1829 *)
let line_has_mixed_url_and_non_url_tokens_ignores_ordered_list_marker () =
  scenario
    [ Setup "let line = Line::from(\"1. https://example.com/path\");";
      Check "assert!(!line_has_mixed_url_and_non_url_tokens(&line));" ]

(* src/wrapping.rs:1835 *)
let text_contains_url_like_accepts_custom_scheme_with_separator () =
  scenario
    [ Check "assert!(text_contains_url_like(\"myapp://open/some/path\"));" ]

(* src/wrapping.rs:1840 *)
let text_contains_url_like_rejects_invalid_ports () =
  scenario
    [ Check "assert!(!text_contains_url_like(\"localhost:99999/path\"));";
      Check "assert!(!text_contains_url_like(\"example.com:abc/path\"));" ]

(* src/wrapping.rs:1846 *)
let adaptive_wrap_line_keeps_long_url_like_token_intact () =
  scenario
    [ Setup "let line = Line::from(\"example.test/a-very-long-path-with-many\
       -segments-and-query?x=1&y=2\");";
      Setup "let out = adaptive_wrap_line(&line, RtOptions::new(/*width*/ \
       20));";
      Check "assert_eq!(out.len(), 1);";
      Check "assert_eq!( concat_line(&out[0]), \
       \"example.test/a-very-long-path-with-many-segments-and-query?x=1&y=2\
       \" );" ]

(* src/wrapping.rs:1857 *)
let adaptive_wrap_line_preserves_default_behavior_for_non_url_tokens () =
  scenario
    [ Setup "let line = Line::from(\"a_very_long_token_without_spaces_to_for\
       ce_wrapping\");";
      Setup "let out = adaptive_wrap_line(&line, RtOptions::new(/*width*/ \
       20));";
      Check "assert!( out.len() > 1, \"expected non-url token to wrap with \
       default options\" );" ]

(* src/wrapping.rs:1867 *)
let adaptive_wrap_line_mixed_line_keeps_regular_words_intact () =
  scenario
    [ Setup "let line = Line::from( \"see https://example.com/path and keep \
       strikethrough intact while wrapping prose\", );";
      Setup "let out = adaptive_wrap_line(&line, RtOptions::new(/*width*/ \
       36));";
      Setup "let joined = out.iter().map(concat_line).join(\"\\n\");";
      Check "assert_eq!( joined, \"see https://example.com/path and\\nkeep \
       strikethrough intact while\\nwrapping prose\" );" ]

(* src/wrapping.rs:1881 *)
let adaptive_wrap_line_keeps_url_split_across_styled_spans_intact () =
  scenario
    [ Setup "let line = Line::from(vec![ \"see \".red(), \
       \"https://exa\".cyan(), \"mple.com/path\".magenta(), \" \
       now\".green(), ]);";
      Setup "let out = adaptive_wrap_line(&line, RtOptions::new(/*width*/ \
       10));";
      Check "assert_eq!( out, vec![ Line::from(\"see\".red()), \
       Line::from(vec![\"https://exa\".cyan(), \
       \"mple.com/path\".magenta()]), Line::from(\"now\".green()), ] );" ]

(* src/wrapping.rs:1901 *)
let adaptive_wrap_line_mixed_line_wraps_long_non_url_token () =
  scenario
    [ Setup "let long_non_url = \"a_very_long_token_without_spaces_to_force_\
       wrapping\";";
      Setup "let line = Line::from(format!(\"see https://ex.com \
       {long_non_url}\"));";
      Setup "let out = adaptive_wrap_line(&line, RtOptions::new(/*width*/ \
       24));";
      Check "assert!( out.iter() .any(|line| \
       concat_line(line).contains(\"https://ex.com\")), \"expected URL \
       token to remain present, got: {out:?}\" );";
      Check "assert!( !out.iter() .any(|line| \
       concat_line(line).contains(long_non_url)), \"expected long non-url \
       token to wrap on mixed lines, got: {out:?}\" );" ]

(* src/wrapping.rs:1919 *)
let adaptive_wrap_line_mixed_line_counts_leading_spaces_before_first_word () =
  scenario
    [ Setup "let line = Line::from(\" abcdefgh https://x.co\");";
      Setup "let out = adaptive_wrap_line( &line, RtOptions::new(/*width*/ \
       10).subsequent_indent(\" \".into()), );";
      Setup "let rendered = out.iter().map(concat_line).collect_vec();";
      Check "assert_eq!( rendered[..2], [\" abcd\".to_string(), \" \
       efgh\".to_string()] );" ]

(* src/wrapping.rs:1934 *)
let adaptive_wrap_line_mixed_line_resplits_long_token_for_continuation_width () =
  scenario
    [ Setup "let line = Line::from(\"abcdefghijklmnopqrst https://x.co\");";
      Setup "let out = adaptive_wrap_line( &line, RtOptions::new(/*width*/ \
       10).subsequent_indent(\" \".into()), );";
      Setup "let rendered = out.iter().map(concat_line).collect_vec();";
      Check "assert_eq!( rendered[..3], [ \"abcdefghij\".to_string(), \" \
       klmnop\".to_string(), \" qrst\".to_string(), ] );" ]

(* src/wrapping.rs:1953 *)
let adaptive_wrap_line_mixed_url_counts_halfwidth_sound_marks () =
  scenario
    [ Setup "let line = Line::from(\"ｶﾞﾊﾟtail https://x.co\");";
      Setup "let out = adaptive_wrap_line(&line, RtOptions::new(/*width*/ \
       4));";
      Setup "let rendered = out.iter().map(concat_line).collect_vec();";
      Check "assert_eq!(rendered, [\"ｶﾞﾊﾟ\", \"tail\", \"https://x.co\"]);" ]

(* src/wrapping.rs:1962 *)
let adaptive_wrap_line_mixed_url_makes_progress_for_an_indivisible_grapheme () =
  scenario
    [ Setup "let line = Line::from(\"ｶﾞ https://x.co\");";
      Setup "let out = adaptive_wrap_line(&line, RtOptions::new(/*width*/ \
       1));";
      Setup "let rendered = out.iter().map(concat_line).collect_vec();";
      Check "assert_eq!(rendered, [\"ｶﾞ\", \"https://x.co\"]);" ]

(* src/wrapping.rs:1971 *)
let map_owned_wrapped_line_to_range_recovers_on_non_prefix_mismatch () =
  scenario
    [ Setup "let range = map_owned_wrapped_line_to_range(\"hello world\", \
       /*cursor*/ 0, \"helloX\", \"\");";
      Check "assert_eq!(range, 0..5);" ]

(* src/wrapping.rs:1979 *)
let borrowed_slice_range_rejects_slices_outside_source_text () =
  scenario
    [ Setup "let text = \"test message\";";
      Setup "let external = String::from(\"test\");";
      Check "assert_eq!(borrowed_slice_range(text, &external), None);";
      Setup "let fallback = map_owned_wrapped_line_to_range(text, \
       /*cursor*/ 0, &external, \"\");";
      Check "assert_eq!(fallback, 0..4);" ]

(* src/wrapping.rs:1990 *)
let map_owned_wrapped_line_to_range_indent_coincides_with_source () =
  scenario
    [ Setup "let text = \"- item one and some more words\";";
      Setup "let range = map_owned_wrapped_line_to_range(text, /*cursor*/ \
       0, \"- - item one\", \"- \");";
      Check "assert_eq!(range, 0..10);" ]

(* src/wrapping.rs:2008 *)
let wrap_ranges_indent_prefix_coincides_with_source_char () =
  scenario
    [ Setup "let text = \"- first item is long enough to wrap around\";";
      Setup "let opts = || { textwrap::Options::new(16) .initial_indent(\"- \
       \") .subsequent_indent(\"- \") };";
      Setup "let ranges = wrap_ranges(text, opts(), AmbiguousWidth::Narrow);";
      Check "assert!(!ranges.is_empty());";
      Setup "let mut rebuilt = String::new();";
      Setup "let mut cursor = 0usize;";
      Act "for range in ranges { ... }";
      Check "assert_eq!(rebuilt, text);" ]

(* src/wrapping.rs:2034 *)
let wrap_ranges_count_halfwidth_sound_marks_without_changing_byte_offsets () =
  scenario
    [ Act "for (text, width, expected) in [ (\"abｶﾞc\", 4, &[\"abｶﾞ\", \
       \"c\"][..]), (\"abｶﾞc\", 3, &[\"ab\", \"ｶﾞc\"][..]), (\"ﾞab\", 2, \
       &[\"ﾞa\", \"b\"][..]), (\"a ﾞb\", 2, &[\"a\", \"ﾞb\"][....";
      Act "for (text, emoji, sound_mark) in [(\"a👨‍👩 ﾞ\", \"👨‍👩\", \"ﾞ\"), \
       (\"a👍🏻 ﾟ\", \"👍🏻\", \"ﾟ\")] { ... }";
      Act "for grapheme in [\"ｶﾞﾞ\", \"界ﾞ\"] { ... }" ]

(* src/wrapping.rs:2081 *)
let wrap_ranges_preserve_crlf_source_boundaries_without_splitting_graphemes () =
  scenario
    [ Act "for prefix in [\"ｶﾞ\", \"ﾊﾟ\"] { ... }" ]

(* src/wrapping.rs:2112 *)
let map_owned_wrapped_line_to_range_repro_overconsumes_repeated_prefix_patterns () =
  scenario
    [ Setup "let text = \"- - foo\";";
      Setup "let opts = textwrap::Options::new(3) .initial_indent(\"- \") \
       .subsequent_indent(\"- \") \
       .word_separator(textwrap::WordSeparator::AsciiSpace) \
       .break_words(false);";
      Setup "let wrapped = textwrap::wrap(text, opts);";
      Setup "let Some(line) = wrapped.first() else { panic!(\"expected at \
       least one wrapped line\"); };";
      Setup "let mapped = map_owned_wrapped_line_to_range(text, /*cursor*/ \
       0, line.as_ref(), \"- \");";
      Setup "let expected_len = line .as_ref() .strip_prefix(\"- \") \
       .unwrap_or(line.as_ref()) .len();";
      Setup "let mapped_len = mapped.end.saturating_sub(mapped.start);";
      Check "assert!( mapped_len <= expected_len, \"overconsumed source: \
       text={text:?} line={line:?} mapped={mapped:?} \
       expected_len={expected_len}\" );" ]

(* src/wrapping.rs:2138 *)
let wrap_ranges_recovers_with_non_space_indents () =
  scenario
    [ Setup "let text = \"The quick brown fox jumps over the lazy dog\";";
      Setup "let wrapped = textwrap::wrap( text, textwrap::Options::new(12) \
       .initial_indent(\"* \") .subsequent_indent(\" \"), );";
      Check "assert!( wrapped .iter() .any(|line| matches!(line, \
       std::borrow::Cow::Owned(_))), \"expected textwrap to produce owned \
       lines with synthetic indent prefixes\" );";
      Setup "let ranges = wrap_ranges( text, textwrap::Options::new(12) \
       .initial_indent(\"* \") .subsequent_indent(\" \"), \
       AmbiguousWidth::Narrow, );";
      Check "assert!(!ranges.is_empty());";
      Setup "let mut rebuilt = String::new();";
      Setup "let mut cursor = 0usize;";
      Act "for range in ranges { ... }";
      Check "assert_eq!(rebuilt, text);" ]

(* src/wrapping.rs:2179 *)
let wrap_ranges_trim_handles_owned_lines_with_penalty_char () =
  scenario
    [ Act "fn split_every_char(word: &str) -> Vec<usize> { \
       word.char_indices().skip(1).map(|(idx, _)| idx).collect() } let \
       text = \"a_very_long_token_without_spaces\";";
      Setup "let opts = Options::new(8) \
       .word_separator(textwrap::WordSeparator::AsciiSpace) \
       .word_splitter(textwrap::WordSplitter::Custom(split_every_char)) \
       .break_words...";
      Setup "let ranges = wrap_ranges_trim(text, opts);";
      Setup "let rebuilt = ranges .iter() .map(|range| \
       &text[range.clone()]) .collect::<String>();";
      Check "assert_eq!(rebuilt, text);";
      Check "assert!(ranges.len() > 1, \"expected wrapped ranges, got: \
       {ranges:?}\");" ]

(* src/wrapping.rs:2180 *)
let split_every_char () =
  scenario
    [ Act "word.char_indices().skip(1).map(|(idx, _)| idx).collect()" ]

(* ---- src/wrapping_reuse_tests.rs ---- *)

(* src/wrapping_reuse_tests.rs:8 *)
let custom_word_separator_reprocesses_the_remainder () =
  scenario
    [ Setup "let separator = WordSeparator::Custom(|text| { let Some(space) \
       = text.find(' ') else { return \
       Box::new(std::iter::once(Word::from(text))); }; Box::new([Word:...";
      Setup "let line = Line::from(\"one two three\");";
      Setup "let rows = word_wrap_line_with_source(&line, \
       RtOptions::new(/*width*/ 5).word_separator(separator)) .into_iter() \
       .map(|row| (row.line, row.range)) .collect::...";
      Check "assert_eq!( rows, vec![ (Line::from(\"one\"), 0..3), \
       (Line::from(\"two\"), 4..7), (Line::from(\"three\"), 8..13), ] );" ]

(* src/wrapping_reuse_tests.rs:32 *)
let first_fit_reuse_preserves_styled_rows_and_source_ranges () =
  scenario
    [ Setup "let generic_first_fit = \
       textwrap::WrapAlgorithm::Custom(|words, widths| { \
       textwrap::WrapAlgorithm::FirstFit.wrap(words, widths) });";
      Act "for (text, width, initial, subsequent, break_words, separator) \
       in [ (\"\", 0, \"\", \"\", true, WordSeparator::AsciiSpace), ( \
       \"hello world\", 0, \"> \", \" \", true, Wo..." ]

let all_scenarios =
  [ search_mcp_requires_a_compatible_daemon ();
    extracts_version_from_latest_tag ();
    latest_tag_without_prefix_is_invalid ();
    prerelease_version_is_not_considered_newer ();
    plain_semver_comparisons_work ();
    source_build_version_is_not_checked ();
    whitespace_is_ignored ();
    stable_clients_only_warn_for_older_releases ();
    prerelease_clients_compare_within_the_same_release_line ();
    prerelease_clients_on_other_release_lines_and_local_clients_warn_for_mismatches ();
    unknown_or_malformed_versions_do_not_produce_notices ();
    dismiss_version_creates_cache_file_when_missing ();
    extract_prompt_request_returns_text_after_last_delimiter ();
    display_width_matches_ratatui_halfwidth_sound_marks_without_overflow ();
    ambiguous_width_counts_the_extra_cells_and_native_history_wrap_gaps ();
    narrow_characters_in_a_cluster_can_straddle_the_right_edge ();
    usable_content_width_returns_none_when_reserved_exhausts_width ();
    usable_content_width_u16_matches_usize_variant ();
    windows_sandbox_server_policy_controls_setup_choices ();
    workspace_headline_from_response_uses_first_non_empty_headline ();
    workspace_headline_from_response_reports_feature_disabled ();
    recovery_message_names_checkout_and_safe_manual_action ();
    explicit_remote_worktree_rejection_is_snapshotted ();
    latest_directory_uses_turn_context_and_preserves_fallback ();
    refreshed_bundle_rechecks_source_during_config_reload ();
    concat_line ();
    trivial_unstyled_no_indents_wide_width ();
    narrow_wrap_ranges_preserve_compound_graphemes ();
    simple_unstyled_wrap_narrow_width ();
    simple_styled_wrap_preserves_styles ();
    with_initial_and_subsequent_indents ();
    empty_initial_indent_subsequent_spaces ();
    empty_input_yields_single_empty_line ();
    multiple_spaces_between_words_dont_start_next_line_with_spaces ();
    break_words_false_allows_overflow_for_long_word ();
    hyphen_splitter_breaks_at_hyphen ();
    indent_consumes_width_leaving_one_char_space ();
    wide_unicode_wraps_by_display_width ();
    styled_split_within_span_preserves_style ();
    wrap_lines_applies_initial_indent_only_once ();
    wrap_lines_without_indents_is_concat_of_single_wraps ();
    wrap_lines_accepts_borrowed_iterators ();
    wrap_lines_accepts_str_slices ();
    line_height_counts_double_width_emoji ();
    word_wrap_does_not_split_words_simple_english ();
    ascii_space_separator_with_no_hyphenation_keeps_url_intact ();
    text_contains_url_like_matches_expected_tokens ();
    text_contains_url_like_rejects_non_urls ();
    line_contains_url_like_checks_across_spans ();
    line_has_mixed_url_and_non_url_tokens_detects_prose_plus_url ();
    line_has_mixed_url_and_non_url_tokens_ignores_pipe_prefix ();
    line_has_mixed_url_and_non_url_tokens_ignores_ordered_list_marker ();
    text_contains_url_like_accepts_custom_scheme_with_separator ();
    text_contains_url_like_rejects_invalid_ports ();
    adaptive_wrap_line_keeps_long_url_like_token_intact ();
    adaptive_wrap_line_preserves_default_behavior_for_non_url_tokens ();
    adaptive_wrap_line_mixed_line_keeps_regular_words_intact ();
    adaptive_wrap_line_keeps_url_split_across_styled_spans_intact ();
    adaptive_wrap_line_mixed_line_wraps_long_non_url_token ();
    adaptive_wrap_line_mixed_line_counts_leading_spaces_before_first_word ();
    adaptive_wrap_line_mixed_line_resplits_long_token_for_continuation_width ();
    adaptive_wrap_line_mixed_url_counts_halfwidth_sound_marks ();
    adaptive_wrap_line_mixed_url_makes_progress_for_an_indivisible_grapheme ();
    map_owned_wrapped_line_to_range_recovers_on_non_prefix_mismatch ();
    borrowed_slice_range_rejects_slices_outside_source_text ();
    map_owned_wrapped_line_to_range_indent_coincides_with_source ();
    wrap_ranges_indent_prefix_coincides_with_source_char ();
    wrap_ranges_count_halfwidth_sound_marks_without_changing_byte_offsets ();
    wrap_ranges_preserve_crlf_source_boundaries_without_splitting_graphemes ();
    map_owned_wrapped_line_to_range_repro_overconsumes_repeated_prefix_patterns ();
    wrap_ranges_recovers_with_non_space_indents ();
    wrap_ranges_trim_handles_owned_lines_with_penalty_char ();
    split_every_char ();
    custom_word_separator_reprocesses_the_remainder ();
    first_fit_reuse_preserves_styled_rows_and_source_ranges () ]
