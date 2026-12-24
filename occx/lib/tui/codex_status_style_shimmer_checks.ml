(* Status indicator widget, statusline metrics/provider, style colours, summary shimmer, task mentions and temporary structured request checks: body transcription. Upstream:
   src/status_indicator_widget.rs (12),
   src/statusline_metrics_tests.rs (3),
   src/statusline_provider_tests.rs (5),
   src/style.rs (7),
   src/summary_shimmer_tests.rs (4),
   src/task_mentions_tests.rs (6),
   src/temporary_structured_request_tests.rs (9) at 52baeae
   (46 declarations), as ordered setup/act/check/snapshot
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

(* ---- src/status_indicator_widget.rs ---- *)

(* src/status_indicator_widget.rs:445 *)
let changed_summary_restarts_shimmer_but_repeated_summary_keeps_phase () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let mut row = StatusIndicatorWidget::new( \
      AppEventSender::new(tx), FrameRequester::test_dummy(), \
      /*animations_enabled*/ true, Default::default(), );";
      Setup "let previous = Instant::now() - Duration::from_secs(/*secs*/ \
      1);";
      Act "row.header_started_at = previous;";
      Act "row.update_header(\"Working\".to_owned());";
      Check "assert_eq!(row.header_started_at, previous);";
      Act "row.update_header(\"Mapping the app structure\".to_owned());";
      Check "assert!(row.header_started_at > previous);" ]

(* src/status_indicator_widget.rs:462 *)
let status_redraws_follow_animation_settings () =
  scenario
    [ Act "for (header, animations, progress, expected_ms) in [ \
      (\"Working\", false, true, None), (\"שלום עולם\", true, false, \
      Some(1_000)), (\"Checking lines ١٢-٣٤\", true, false, Some(1_000)), \
      (\"Working\", true, false, Some(32)), (\"שלום עולם\", true, true, \
      Some(32)), ] { ... }" ]

(* src/status_indicator_widget.rs:500 *)
let fmt_elapsed_compact_formats_seconds_minutes_hours () =
  scenario
    [ Check "assert_eq!(fmt_elapsed_compact(/*elapsed_secs*/ 0), \"0s\");";
      Check "assert_eq!(fmt_elapsed_compact(/*elapsed_secs*/ 1), \"1s\");";
      Check "assert_eq!(fmt_elapsed_compact(/*elapsed_secs*/ 59), \
      \"59s\");";
      Check "assert_eq!(fmt_elapsed_compact(/*elapsed_secs*/ 60), \"1m \
      00s\");";
      Check "assert_eq!(fmt_elapsed_compact(/*elapsed_secs*/ 61), \"1m \
      01s\");";
      Check "assert_eq!(fmt_elapsed_compact(3 * 60 + 5), \"3m 05s\");";
      Check "assert_eq!(fmt_elapsed_compact(59 * 60 + 59), \"59m 59s\");";
      Check "assert_eq!(fmt_elapsed_compact(/*elapsed_secs*/ 3600), \"1h \
      00m 00s\");";
      Check "assert_eq!(fmt_elapsed_compact(3600 + 60 + 1), \"1h 01m \
      01s\");";
      Check "assert_eq!(fmt_elapsed_compact(25 * 3600 + 2 * 60 + 3), \"25h \
      02m 03s\");" ]

(* src/status_indicator_widget.rs:514 *)
let renders_with_working_header () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let timer = StatusTimer::default();";
      Setup "let w = StatusIndicatorWidget::new( tx, \
      crate::tui::FrameRequester::test_dummy(), /*animations_enabled*/ \
      true, Default::default(), );";
      Act "// Render into a fixed-size test terminal and snapshot the \
      backend. let mut terminal = Terminal::new(TestBackend::new(80, \
      2)).expect(\"terminal\");";
      Act "terminal .draw(|f| w.with_timer(&timer).render(f.area(), \
      f.buffer_mut())) .expect(\"draw\");";
      Snapshot "insta::assert_snapshot!(terminal.backend());" ]

(* src/status_indicator_widget.rs:534 *)
let renders_truncated () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let timer = StatusTimer::default();";
      Setup "let w = StatusIndicatorWidget::new( tx, \
      crate::tui::FrameRequester::test_dummy(), /*animations_enabled*/ \
      true, Default::default(), );";
      Act "// Render into a fixed-size test terminal and snapshot the \
      backend. let mut terminal = Terminal::new(TestBackend::new(20, \
      2)).expect(\"terminal\");";
      Act "terminal .draw(|f| w.with_timer(&timer).render(f.area(), \
      f.buffer_mut())) .expect(\"draw\");";
      Snapshot "insta::assert_snapshot!(terminal.backend());" ]

(* src/status_indicator_widget.rs:554 *)
let compact_hint_keeps_the_entire_heading_when_it_just_fits () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let row = StatusIndicatorWidget::new( \
      AppEventSender::new(tx), FrameRequester::test_dummy(), \
      /*animations_enabled*/ false, Default::default(), );";
      Setup "let timer = StatusTimer::default();";
      Setup "let status = row.with_timer(&timer);";
      Setup "let rendered = |width| status.lines(width)[0].to_string();";
      Check "assert_eq!(rendered(/*width*/ 21), \"Working (esc to \
      stop)\");";
      Check "assert_eq!(rendered(/*width*/ 19), \"Working (esc: stop)\");";
      Check "assert_eq!(rendered(/*width*/ 11), \"(esc: stop)\");";
      Check "assert_eq!(rendered(/*width*/ 6), \"Worki…\");" ]

(* src/status_indicator_widget.rs:573 *)
let renders_wrapped_details_panama_two_lines () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut w = StatusIndicatorWidget::new( tx, \
      crate::tui::FrameRequester::test_dummy(), /*animations_enabled*/ \
      false, Default::default(), );";
      Act "w.update_details( Some(\"A man a plan a canal \
      panama\".to_string()), StatusDetailsCapitalization::CapitalizeFirst, \
      STATUS_DETAILS_DEFAULT_MAX_LINES, );";
      Act "w.set_interrupt_hint_visible(/*visible*/ false);";
      Act "// Freeze time-dependent rendering (elapsed + spinner) to keep \
      the snapshot stable. let mut timer = StatusTimer::default();";
      Act "timer.pause_at(timer.last_resume_at);";
      Act "// Prefix is 4 columns, so a width of 30 yields a content width \
      of 26: one column // short of fitting the whole phrase (27 cols), \
      forcing exactly one wrap without ellipsis. let mut terminal = \
      Terminal::new(TestBackend::new(30, 3)).expect(\"terminal\");";
      Act "terminal .draw(|f| w.with_timer(&timer).render(f.area(), \
      f.buffer_mut())) .expect(\"draw\");";
      Snapshot "insta::assert_snapshot!(terminal.backend());" ]

(* src/status_indicator_widget.rs:603 *)
let renders_without_spinner_when_animations_disabled () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let w = StatusIndicatorWidget::new( tx, \
      crate::tui::FrameRequester::test_dummy(), /*animations_enabled*/ \
      false, Default::default(), );";
      Setup "let mut timer = StatusTimer::default();";
      Act "timer.pause_at(timer.last_resume_at + Duration::from_secs(1));";
      Setup "let mut terminal = Terminal::new(TestBackend::new(80, \
      1)).expect(\"terminal\");";
      Act "terminal .draw(|f| w.with_timer(&timer).render(f.area(), \
      f.buffer_mut())) .expect(\"draw\");";
      Setup "let line = terminal.backend().buffer().content()[..80] \
      .iter() .map(ratatui::buffer::Cell::symbol) .collect::<String>();";
      Snapshot "insta::assert_snapshot!(line.trim_end(), @\"Working (1s • \
      esc to interrupt)\");" ]

(* src/status_indicator_widget.rs:628 *)
let renders_remapped_interrupt_hint () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut w = StatusIndicatorWidget::new( tx, \
      crate::tui::FrameRequester::test_dummy(), /*animations_enabled*/ \
      false, Default::default(), );";
      Act "w.set_interrupt_binding(Some(key_hint::plain(KeyCode::F(12)).into()));";
      Setup "let mut timer = StatusTimer::default();";
      Act "timer.pause_at(timer.last_resume_at);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(80, \
      1)).expect(\"terminal\");";
      Act "terminal .draw(|f| w.with_timer(&timer).render(f.area(), \
      f.buffer_mut())) .expect(\"draw\");";
      Snapshot "insta::assert_snapshot!(terminal.backend());" ]

(* src/status_indicator_widget.rs:649 *)
let hook_status_reflows_without_displacing_controls_or_details () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut w = StatusIndicatorWidget::new( \
      AppEventSender::new(tx), crate::tui::FrameRequester::test_dummy(), \
      /*animations_enabled*/ false, Default::default(), );";
      Setup "let mut timer = StatusTimer::default();";
      Act "timer.pause_at(timer.last_resume_at);";
      Act "w.update_hook_status_message(Some(\"checking 日本語 ｶﾞﾊﾟ \
      policy\".to_string()));";
      Act "w.update_details( Some(\"existing details\".to_string()), \
      StatusDetailsCapitalization::Preserve, \
      STATUS_DETAILS_DEFAULT_MAX_LINES, );";
      Act "for (background, snapshot) in [ (None, \
      \"hook_status_reflows_without_background_activity\"), ( Some(\"1 \
      background terminal running · /ps to view · /stop to close\"), \
      \"hook_status_reflows_with_background_activity\", ), ] { ... }" ]

(* src/status_indicator_widget.rs:696 *)
let details_overflow_adds_ellipsis () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut w = StatusIndicatorWidget::new( tx, \
      crate::tui::FrameRequester::test_dummy(), /*animations_enabled*/ \
      true, Default::default(), );";
      Act "w.update_details( Some(\"abcd abcd abcd abcd\".to_string()), \
      StatusDetailsCapitalization::CapitalizeFirst, \
      STATUS_DETAILS_DEFAULT_MAX_LINES, );";
      Setup "let lines = w.wrapped_details_lines(/*width*/ 6);";
      Check "assert_eq!(lines.len(), STATUS_DETAILS_DEFAULT_MAX_LINES);";
      Setup "let last = lines.last().expect(\"expected last details \
      line\");";
      Check "assert!( last.to_string().ends_with('…'), \"expected ellipsis \
      in last line: {last:?}\");";
      Act "w.update_details( Some(\"界\".repeat(20)), \
      StatusDetailsCapitalization::Preserve, \
      STATUS_DETAILS_DEFAULT_MAX_LINES, );";
      Setup "let lines = w.wrapped_details_lines(/*width*/ 10);";
      Check "assert!(lines.iter().all(|line| line_width(line) <= 10));";
      Snapshot "insta::assert_snapshot!( \
      lines.iter().map(ToString::to_string).collect::<Vec<_>>().join(\"\\n\"), \
      @r###\"└ 界界界 界界界 界界… \"### );" ]

(* src/status_indicator_widget.rs:737 *)
let details_args_can_disable_capitalization_and_limit_lines () =
  scenario
    [ Setup "let (tx_raw, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut w = StatusIndicatorWidget::new( tx, \
      crate::tui::FrameRequester::test_dummy(), /*animations_enabled*/ \
      true, Default::default(), );";
      Act "w.update_details( Some(\"cargo test -p codex-core and then \
      cargo test -p codex-tui\".to_string()), \
      StatusDetailsCapitalization::Preserve, /*max_lines*/ 1, );";
      Check "assert_eq!( w.details(), Some(\"cargo test -p codex-core and \
      then cargo test -p codex-tui\") );";
      Setup "let lines = w.wrapped_details_lines(/*width*/ 24);";
      Check "assert_eq!(lines.len(), 1);";
      Setup "let last = lines.last().expect(\"expected one details \
      line\");";
      Check "assert!( last.spans .last() .is_some_and(|span| \
      span.content.as_ref().contains('…')), \"expected one-line details to \
      be ellipsized, got {last:?}\");" ]

(* ---- src/statusline_metrics_tests.rs ---- *)

(* src/statusline_metrics_tests.rs:12 *)
type collector = { client : string }

let make_collector ~client =
  { client }

(* src/statusline_metrics_tests.rs:62 *)
let custom_resources_and_otlp_headers_suppress_builtin_reporting () =
  scenario
    [ Setup "let otel = OtelConfig::default();";
      Setup "let collector = Collector::new();";
      Act "for key in [ None, Some(\"OTEL_RESOURCE_ATTRIBUTES\"), \
      Some(\"OTEL_EXPORTER_OTLP_METRICS_HEADERS\"), \
      Some(\"OTEL_EXPORTER_OTLP_HEADERS\"), ] { ... }" ]

(* src/statusline_metrics_tests.rs:89 *)
let metrics_use_launch_settings_and_skip_custom_builtin_resources () =
  scenario
    [ Setup "let collector = Collector::new();";
      Setup "let mut otel = OtelConfig { environment: \"custom\".into(), \
      ..Default::default() };";
      Setup "let metrics = StatuslineMetrics::new( &otel, \
      /*analytics_enabled*/ None, Some(collector.client.clone()), \
      \"codex-tui\", );";
      Act "otel.environment = DEFAULT_OTEL_ENVIRONMENT.into();";
      Act "metrics.record(\"codex.statusline.picker_opened\", &[]);";
      Check "assert!(collector.snapshot().is_empty());";
      Setup "let restarted = StatuslineMetrics::with_env( &otel, \
      /*analytics_enabled*/ None, Some(collector.client.clone()), \
      \"codex-tui\", |_| None, );";
      Act "restarted.record(\"codex.statusline.picker_opened\", &[]);";
      Check "assert_eq!(collector.snapshot(), [\"picker_opened 1\"]);" ]

(* ---- src/statusline_provider_tests.rs ---- *)

(* src/statusline_provider_tests.rs:27 *)
let a_tool_contributes_exactly_one_valid_statusline_entry () =
  scenario
    [ Setup "let good = statusline(\"ui://demo/a%20b\");";
      Setup "let malformed = [ Value::Null, \
      json!({\"type\":\"statusline\"}), \
      json!({\"type\":\"statusline\",\"resourceUri\":12}), \
      statusline(\"https://example.test/footer\"), statusline(\"ui://[\"), \
      json!({\"type\":\"desktop\",\"resourceUri\":\"ui://demo/window\"}), \
      statusline(\"ui://demo/ba\\nd\"), statusline(\"ui://demo/%\"), ];";
      Act "for extra in &malformed { ... }";
      Act "for entries in [ json!(malformed), json!([good, good]), \
      json!([good, statusline(\"ui://demo/other\")]), json!({}), ] { let \
      row = server(row(\"demo\", vec![tool(\"status\", entries)])); \
      assert!(row.providers().unwrap().is_empty()); }" ]

(* src/statusline_provider_tests.rs:63 *)
let scoped_config () =
  scenario
    [ Act "reply( commands, \"config/read\", \
      json!({\"includeLayers\":true,\"excludeOrigins\":null,\"cwd\":cwd}), \
      json!({\"config\":{},\"layers\":layers}), ) .await;" ]

(* src/statusline_provider_tests.rs:85 *)
let picker_choice_reads_the_displayed_threads_uri_with_the_snapshot () =
  scenario
    [ Setup "let thread = ThreadId::new();";
      Setup "let cwd = PathUri::parse(\"file:///C:/workspace\")?;";
      Setup "let listing = |uri: &str| row(\"calendar\", \
      vec![tool(\"next\", json!([statusline(uri)]))]);";
      Setup "let known = server(listing(\"ui://calendar/global\")) \
      .providers()? .pop() .unwrap();";
      Setup "let snapshot = \
      json!({\"version\":1,\"thread\":{\"id\":thread.to_string()}});";
      Setup "let layers = [ json!( { ... } ), \
      json!({\"name\":{\"type\":\"project\"},\"config\":{\"mcp_servers\":{\"calendar\":{\"comman";
      Setup "let (client, mut requests) = test_client();";
      Setup "let host = async { ... } ;";
      Setup "let read = async { ... } ;";
      Setup "let (result, ()) = tokio::join!(read, host);";
      Act "result?;";
      Act "Ok(())" ]

(* src/statusline_provider_tests.rs:145 *)
let visible_project_registration_blocks_the_selected_provider () =
  scenario
    [ Setup "let cwd = PathUri::parse(\"file:///workspace/b\")?;";
      Act "for (owner, session, project) in [ ( None, json!( { ... } ), \
      json!({\"mcp_servers\":{\"calendar\":{\"command\":\"replacement\",\"args\":[\"from-proje";
      Act "Ok(())" ]

(* src/statusline_provider_tests.rs:196 *)
let selecting_a_plugin_requires_the_globally_advertised_tool_and_the_connected_owner () =
  scenario
    [ Setup "let (client, mut commands) = test_client();";
      Setup "let thread = ThreadId::new();";
      Setup "let named_plugin = |name| { let mut value = row( \
      \"calendar\", vec![tool(name, \
      json!([statusline(\"ui://calendar/status\")]))], ); \
      value[\"pluginId\"] = json!(\"daily@local\"); value };";
      Setup "let global = named_plugin(\"status\");";
      Setup "let mut replacement = global.clone();";
      Act "replacement[\"pluginId\"] = json!(\"project@local\");";
      Act "replacement[\"runtimeStatus\"] = json!(\"failed\");";
      Setup "let mut disconnected = global.clone();";
      Act "disconnected[\"runtimeStatus\"] = json!(\"failed\");";
      Setup "let mut list_failure = disconnected.clone();";
      Act "list_failure[\"toolsError\"] = json!(\"calendar catalog \
      failed\");";
      Setup "let mut unverified = global.clone();";
      Act "unverified.as_object_mut().unwrap().remove(\"httpOrigin\");";
      Setup "let unavailable = [ (named_plugin(\"other\"), None), \
      (global.clone(), Some(replacement)), (global.clone(), \
      Some(named_plugin(\"renamed\"))), (global.clone(), \
      Some(unverified)), ];";
      Setup "let rejected = unavailable.len();";
      Setup "let mut live = global.clone();";
      Act "live[\"tools\"][\"status\"][\"_meta\"][\"openai/ui\"][\"entrypoints\"] \
      = json!([statusline(\"ui://calendar/current\")]);";
      Setup "let worker = tokio::spawn(async move { ... } );";
      Setup "let cwd = PathUri::parse(\"file:///workspace/a\")?;";
      Setup "let id = ProviderId { server: \"calendar\".into(), tool: \
      \"status\".into(), };";
      Setup "let lookup = || { ResolvedStatuslineProvider::lookup( \
      &client, thread, &cwd, ProviderSelection::Saved(&id), Instant::now() \
      + LOOKUP_TIMEOUT, ) };";
      Act "for _ in 0..rejected { assert!(lookup().await?.is_none()); }";
      Act "for message in [\"is not connected\", \"calendar catalog \
      failed\"] { assert!( lookup() .await .is_err_and(|e| \
      e.to_string().contains(message)) ); }";
      Act "lookup().await?.unwrap().read(json!({\"version\":1})).await?;";
      Act "worker.await?;";
      Act "Ok(())" ]

(* ---- src/style.rs ---- *)

(* src/style.rs:406 *)
let status_colors_preserve_light_terminal_themes () =
  scenario
    [ Act "for level in [StdoutColorLevel::TrueColor, \
      StdoutColorLevel::Ansi256] { ... }" ]

(* src/style.rs:434 *)
let status_colors_preserve_ansi16_and_no_color_fallbacks () =
  scenario
    [ Act "for (tone, light, dark) in [ (StatusTone::Success, \
      Color::Green, Color::Green), (StatusTone::Attention, Color::Reset, \
      Color::Yellow), (StatusTone::Failure, Color::Red, Color::Red), ] { \
      ... }" ]

(* src/style.rs:454 *)
let theme_accents_respect_terminal_color_depth () =
  scenario
    [ Setup "const CHILD: &str = \"CODEX_ACCENT_COLOR_TEST_CHILD\";";
      Setup "let Ok(level) = std::env::var(CHILD) else { ... } ;";
      Setup "let theme = \
      crate::render::highlight::resolve_theme_by_name(\"ada\", \
      /*codex_home*/ None).unwrap();";
      Act "crate::render::highlight::set_syntax_theme(theme);";
      Setup "let (expected_level, expected_foreground) = match \
      level.as_str() { ... } ;";
      Check "assert_eq!(effective_stdout_color_level(), expected_level);";
      Act "crate::terminal_palette::set_default_colors(/*colors*/ None);";
      Act "// Preserve configured theme accents when the terminal can \
      represent their palette. assert_eq!( accent_style(), \
      Style::default().fg(expected_foreground).bold() );";
      Check "assert_eq!( readable_color_on(rgb_color((95, 175, 255)), \
      /*background*/ None), expected_foreground, );";
      Act "// An explicit surface exercises the real child-process depth \
      without the truecolor // override used by widget palette fixtures. \
      assert_eq!( readable_color_on(rgb_color((95, 175, 255)), \
      Some(rgb_color((24, 24, 24)))), expected_foreground, );" ]

(* src/style.rs:455 *)
let child = "CODEX_ACCENT_COLOR_TEST_CHILD"

(* src/style.rs:509 *)
let table_separator_blends_toward_dark_background () =
  scenario
    [ Setup "let style = table_separator_style_for( Some((255, 255, 255)), \
      Some((0, 0, 0)), StdoutColorLevel::TrueColor, );";
      Check "assert_eq!(style.fg, Some(rgb_color((51, 51, 51))));" ]

(* src/style.rs:520 *)
let table_separator_blends_toward_light_background () =
  scenario
    [ Setup "let style = table_separator_style_for( Some((0, 0, 0)), \
      Some((255, 255, 255)), StdoutColorLevel::TrueColor, );";
      Check "assert_eq!(style.fg, Some(rgb_color((204, 204, 204))));" ]

(* src/style.rs:531 *)
let table_separator_dims_when_palette_aware_color_is_unavailable () =
  scenario
    [ Setup "let expected = Style::default().dim();";
      Check "assert_eq!( table_separator_style_for( Some((255, 255, 255)), \
      Some((0, 0, 0)), StdoutColorLevel::Ansi16, ), expected );";
      Check "assert_eq!( table_separator_style_for( /*terminal_fg*/ None, \
      Some((0, 0, 0)), StdoutColorLevel::TrueColor, ), expected );" ]

(* ---- src/summary_shimmer_tests.rs ---- *)

(* src/summary_shimmer_tests.rs:22 *)
let rtl_headers_remain_stable_during_the_sweep () =
  scenario
    [ Act "with_test_default_colors( DefaultColors { ... } , || { let mut \
      headers = Vec::new(); for text in [ \"שלום עולם\", \"Checking \
      שלום\"," ]

(* src/summary_shimmer_tests.rs:64 *)
let short_and_long_labels_sweep_smoothly_in_both_themes () =
  scenario
    [ Setup "let mut frames = Vec::new();";
      Act "for (theme, colors) in [ ( \"dark\", DefaultColors { ... } , ), \
      ( \"light\", DefaultColors { fg: (16, 16, 16), bg: (240, 240, 240), \
      }, ), ] {";
      Snapshot "insta::assert_snapshot!(frames.join(\"\\n\"));" ]

(* src/summary_shimmer_tests.rs:116 *)
let working_has_overlapping_highlights_without_frame_to_frame_flashes () =
  scenario
    [ Act "with_test_default_colors( DefaultColors { ... } , || { let mut \
      previous = Vec::new(); // Sample two sweeps and the intervening g" ]

(* src/summary_shimmer_tests.rs:160 *)
let sweep_preserves_combining_characters_and_emoji_clusters () =
  scenario
    [ Setup "let text = \"e\\u{301}👨‍👩‍👧‍👦界\";";
      Setup "let spans = with_test_default_colors( DefaultColors { fg: \
      (240, 240, 240), bg: (16, 16, 16), }, || summary_shimmer(text, \
      Duration::ZERO, MotionMode::Animated), );";
      Check "assert_eq!( spans .iter() .map(|span| span.content.as_ref()) \
      .collect::<Vec<_>>(), vec![\"e\\u{301}\", \"👨‍👩‍👧‍👦\", \"界\"] );";
      Check "assert_eq!( summary_shimmer(text, \
      Duration::from_secs(/*secs*/ 1), MotionMode::Reduced), \
      vec![Span::from(text.to_owned())] );" ]

(* ---- src/task_mentions_tests.rs ---- *)

(* src/task_mentions_tests.rs:18 *)
let remote_task_search_uses_indexed_title_listing () =
  scenario
    [ Setup "use codex_app_server_client::RemoteAppServerClient;";
      Setup "use codex_app_server_client::RemoteAppServerConnectArgs;";
      Setup "use codex_app_server_client::RemoteAppServerEndpoint;";
      Setup "let listener = \
      tokio::net::TcpListener::bind(\"127.0.0.1:0\").await.unwrap();";
      Setup "let websocket_url = format!(\"ws://{}\", \
      listener.local_addr().unwrap());";
      Setup "let (stalled_tx, stalled_rx) = \
      tokio::sync::oneshot::channel();";
      Setup "let (workspace, local_workspace) = \
      tokio::sync::watch::channel(Some(\"team\"));";
      Setup "let rpc = tokio::spawn(async move { let (stream, _) = \
      listener.accept().await.unwrap(); let mut socket = \
      tokio_tungstenite::accept_async(stream).await.unwrap(); let mut \
      filtered_count = 0; let mut stalled_tx = Some(stalled_tx); while let \
      Some(Ok(Message::Text(text))) = socket.next().await { let request: \
      serde_json::...";
      Setup "let remote = \
      RemoteAppServerClient::connect(RemoteAppServerConnectArgs { ... } ) \
      .await .unwrap();";
      Setup "let (tx, mut events) = \
      tokio::sync::mpsc::unbounded_channel();";
      Setup "let current = ThreadId::from_u128(/*value*/ 1);";
      Setup "let mut search = TaskSearch { verify_login: Some(|caller, _| \
      { Box::pin(local_login_matches(caller, Some((\"user\", \"team\")))) \
      }), ..Default::default() };";
      Setup "let handle = \
      AppServerRequestHandle::Remote(remote.request_handle());";
      Setup "let (client, mut commands, _events) = \
      CloudClient::channel(/*capacity*/ 1);";
      Setup "let owner = std::sync::Arc::new(());";
      Setup "let epoch = std::sync::Arc::downgrade(&owner);";
      Setup "let cloud = AppServerClient::Cloud(client);";
      Act "search.spawn( vec![handle.clone(), cloud.request_handle()], \
      epoch.clone(), \"needle\".into(), current, std::env::temp_dir(), \
      AppEventSender::new(tx.clone()), );";
      Act "// Hold Cloud's reply until local matches have reached the \
      composer. let pending = tokio::time::timeout(SEARCH_TIMEOUT, \
      commands.recv()) .await .unwrap() .unwrap();";
      Setup "let event = tokio::time::timeout(SEARCH_TIMEOUT, \
      events.recv()) .await .unwrap() .unwrap();";
      Setup "let AppEvent::TaskSearchResult { query, matches, .. }";
      Act "= event else { panic!(\"expected task search results\"); };";
      Check "assert_eq!(query, \"needle\");";
      Check "assert_eq!(matches.len(), MAX_SEARCH_RESULTS as usize + 1);";
      Setup "let expected = TaskMention { thread_id: \"task-123\".into(), \
      title: \"needle title\".into(), label_style: \
      ThreadLabelStyle::Plain, cwd: \
      std::env::temp_dir().to_string_lossy().into_owned(), };";
      Check "assert_eq!(matches.last(), Some(&expected));";
      Setup "let target = ThreadId::new();";
      Setup "let row = |id| { json!({ \"id\": id, \"sessionId\": id, \
      \"preview\": \"\", \"name\": \"Cloud needle\", \"ephemeral\": false, \
      \"modelProvider\": \"openai\", \"createdAt\": 0, \"updatedAt\": 0, \
      \"status\": {\"type\": \"notLoaded\"}, \"cwd\": \
      std::env::temp_dir(), \"cliVersion\": \"test\", \"source\": \"cli\", \
      \"turns\": [] }) };";
      Act "pending .response .send(Ok(Ok(json!({ \"data\": [row(current), \
      row(target)], \"nextCursor\": null })))) .unwrap();";
      Setup "let Some(AppEvent::TaskSearchResult { matches, cloud_epoch, \
      .. }) = events.recv().await else { panic!(\"expected Cloud \
      matches\"); };";
      Check "assert!(cloud_epoch.unwrap().ptr_eq(&epoch));";
      Check "assert!( matches!(matches.as_slice(), [task] if \
      task.thread_id == target.to_string() && task.label_style == \
      ThreadLabelStyle::Cloud) );";
      Check "assert!(!format!(\"{matches:?}\").contains(\"Cloud \
      needle\"));";
      Act "// The local server can switch users or workspaces without \
      changing the saved login. assert!(local_login_matches(&handle, \
      Some((\"user\", \"team\"))).await);";
      Check "assert!(!local_login_matches(&handle, /*viewer*/ \
      None).await);";
      Check "assert!(!local_login_matches(&handle, Some((\"other\", \
      \"team\"))).await);";
      Act "workspace.send(Some(\"other\")).unwrap();";
      Check "assert!(!local_login_matches(&handle, Some((\"user\", \
      \"team\"))).await);";
      Act "workspace.send(/*value*/ None).unwrap();";
      Check "assert!(!local_login_matches(&handle, Some((\"user\", \
      \"team\"))).await);";
      Act "search.spawn( vec![handle], epoch, \"needle\".into(), current, \
      std::env::temp_dir(), AppEventSender::new(tx), );";
      Act "stalled_rx.await.unwrap();";
      Act "// The two lookups share a deadline. The server has seen the \
      title lookup, // but the recent page can still be in flight. This \
      round trip on the same // WebSocket ensures the client has received \
      the earlier reply. let round_trip = \
      remote.request_typed::<ThreadListResponse>(ClientRequest::ThreadList \
      { request_id: Req...";
      Act "tokio::time::timeout(SEARCH_TIMEOUT, round_trip) .await \
      .expect(\"recent page round trip timed out\") .unwrap();";
      Act "tokio::time::pause();";
      Act "tokio::time::advance(SEARCH_TIMEOUT).await;";
      Setup "let event = events.recv().await.unwrap();";
      Act "tokio::time::resume();";
      Check "assert!( matches!(event, AppEvent::TaskSearchResult { \
      matches, .. } if matches == vec![expected]) );";
      Act "rpc.abort();";
      Setup "let _ = remote.shutdown().await;" ]

(* src/task_mentions_tests.rs:230 *)
let cloud_task_search_keeps_the_title_query_local () =
  scenario
    [ Setup "let (client, mut commands, _events) = \
      CloudClient::channel(/*capacity*/ 1);";
      Setup "let (tx, mut events) = \
      tokio::sync::mpsc::unbounded_channel();";
      Setup "let mut search = TaskSearch::default();";
      Setup "let cloud = AppServerClient::Cloud(client);";
      Setup "let run = |search: &mut TaskSearch| { search.spawn( \
      vec![cloud.request_handle()], std::sync::Weak::new(), \
      \"needle\".into(), ThreadId::new(), std::env::temp_dir(), \
      AppEventSender::new(tx.clone()), ) };";
      Act "// A channel client has no saved login. It cannot list even the \
      recent page. run(&mut search);";
      Setup "let page = tokio::time::timeout(SEARCH_TIMEOUT, \
      events.recv()) .await .unwrap();";
      Check "assert!(matches!(page, Some(AppEvent::TaskSearchResult { \
      matches, .. }) if matches.is_empty()));";
      Check "assert!(commands.try_recv().is_err());";
      Act "search.verify_login = Some(|_, _| Box::pin(async { true }));";
      Act "run(&mut search);";
      Setup "let command = tokio::time::timeout(SEARCH_TIMEOUT, \
      commands.recv()) .await .expect(\"task search request timed out\") \
      .expect(\"task search request channel closed\");";
      Setup "let CloudOperation::Request(request) = command.operation else \
      { panic!(\"expected a Cloud request\"); };";
      Setup "let ClientRequest::ThreadList { params, .. }";
      Act "= *request else { panic!(\"expected thread/list\"); };";
      Check "assert_eq!( (params.originators, params.search_term), ( \
      Some(vec![ \"codex_cloud\".to_string(), \
      \"codex_work_cca\".to_string() ]), None ) );";
      Act "command .response .send(Ok(Ok(json!({\"data\": [], \
      \"nextCursor\": null})))) .unwrap();";
      Setup "let event = tokio::time::timeout(SEARCH_TIMEOUT, \
      events.recv()) .await .expect(\"task search results timed out\");";
      Check "assert!(matches!( event, Some(AppEvent::TaskSearchResult { \
      matches, .. }) if matches.is_empty() ));" ]

(* src/task_mentions_tests.rs:288 *)
let task_mention_history_round_trips_multiword_and_escaped_titles () =
  scenario
    [ Setup "let pasted = format!(\"[@pasted](thread://cloud/{})\", \
      ThreadId::new());";
      Setup "let history = \
      decode_history_mentions_with_at_mentions(&pasted, \
      /*at_mentions_enabled*/ true);";
      Check "assert!(history.mentions.is_empty());";
      Check "assert_eq!(history.text, pasted);";
      Setup "let title = \"Fix ]( parser \\\\ safely\";";
      Setup "let text = format!(\"Inspect x@{title} next\");";
      Setup "let mention = LinkedMention { sigil: '@', mention: \
      title.to_string(), path: \"thread://task-123\".to_string(), };";
      Setup "let encoded = encode_history_mentions_at_elements( &text, \
      std::slice::from_ref(&mention), &[TextElement::new( (\"Inspect \
      x\".len()..\"Inspect x@\".len() + title.len()).into(), \
      /*placeholder*/ None, )], \
      crate::mention_codec::HistoryMentionMode::Standard, );";
      Check "assert_eq!( encoded, \"Inspect x[@Fix \\\\]\\\\( parser \
      \\\\\\\\ safely](thread://task-123) next\");";
      Setup "let decoded = \
      decode_history_mentions_with_at_mentions(&encoded, \
      /*at_mentions_enabled*/ true);";
      Check "assert_eq!(decoded.text, text);";
      Check "assert_eq!(decoded.mentions, vec![mention]);";
      Check "assert!( crate::mention_codec::parse_at_mention_link( \
      &format!( \"[@{}](thread://task-123)\", \
      \"x\".repeat(MAX_TASK_TITLE_CHARS + 1) ), /*start*/ 0, ) .is_none() \
      );";
      Act "for path in [\"thread://\", \"thread://../settings\", \
      \"thread://task?target\"] { assert_eq!(valid_thread_path(path), \
      None); }";
      Check "assert!(valid_thread_path(&format!(\"thread://{}\", \
      \"x\".repeat(65))).is_none());";
      Setup "let malformed = \"[@é](thread://task-123)\";";
      Act "for end in [3, malformed.len() + 1] { assert_eq!( \
      decode_mention_links( malformed, \
      vec![TextElement::new((0..end).into(), /*placeholder*/ None)], ), \
      (malformed.to_string(), Vec::new()) ); }";
      Setup "let literal = \"[@actual](thread://task-456)\";";
      Check "assert_eq!( decode_mention_links( &format!(\"{literal} \
      {literal}\"), vec![ TextElement::new((0..literal.len()).into(), \
      /*placeholder*/ None), TextElement::new( (literal.len() + \
      1..literal.len() * 2 + 1).into(), Some(\"@actual\".to_string()), ), \
      ], ) .0, format!(\"{literal} @actual\") );" ]

(* src/task_mentions_tests.rs:361 *)
let task_reference_context_deduplicates_and_merges_with_ide_context () =
  scenario
    [ Setup "let title = \"Review the migration\";";
      Setup "let visible = format!(\"Compare plain @{title} with plugin \
      @{title} and selected @{title}x\");";
      Setup "let binding = MentionBinding { sigil: '@', mention: \
      title.to_string(), path: \"thread://task-123\".to_string(), };";
      Setup "let ide = format!(\"# IDE: @{title}\\n\");";
      Setup "let text = format!(\"{ide}{REQUEST_HEADING}\\n{visible}\");";
      Setup "let plugin_start = text.find(\"plugin @\").expect(\"plugin \
      mention\") + \"plugin \".len();";
      Setup "let selected_start = \
      text.rfind(&format!(\"@{title}\")).expect(\"selected task\");";
      Setup "let mut items = vec![UserInput::Text { text, text_elements: \
      [plugin_start, selected_start] .into_iter() .map(|start| { \
      codex_app_server_protocol::TextElement::new( ByteRange { start, end: \
      start + title.len() + 1, }, Some(format!(\"@{title}\")), ) }) \
      .collect(), }];";
      Act "apply_task_references( &mut items, &[ MentionBinding { sigil: \
      '@', mention: title.to_string(), path: \
      \"plugin://sample@test\".to_string(), }, binding.clone(), binding, \
      ], /*current_thread_id*/ None, Some(ide.len()), );";
      Setup "let [UserInput::Text { text, .. }] = items.as_slice() else { \
      panic!(\"expected text with deduplicated task references\"); };";
      Check "assert!(text.starts_with(\"# IDE: @Review the migration\\n## \
      Referenced chats\"));";
      Check "assert_eq!(text.matches(\"## My request for \
      Codex:\").count(), 1);";
      Check "assert_eq!(text.matches(\"\\\"threadId\\\":\\\"task-123\\\"\").count(), \
      1);";
      Check "assert!(text.contains(\"MUST call `read_thread`\"));";
      Check "assert!(text.ends_with( \"Compare plain @Review the migration \
      with plugin @Review the migration and selected [@Review the \
      migration](thread://task-123)x\"));";
      Act "for id_len in [36, 64] { ... }" ]

(* src/task_mentions_tests.rs:441 *)
let task_reference_before_a_pasted_heading_keeps_its_cloud_selection () =
  scenario
    [ Setup "let target = ThreadId::new();";
      Setup "let binding = MentionBinding { sigil: '@', mention: \
      \"Plan\".into(), path: format!(\"thread://cloud/{target}\"), };";
      Act "for ide in [None, Some(\"IDE includes ## My request for \
      Codex:\\nλ\")] { ... }" ]

(* src/task_mentions_tests.rs:478 *)
let task_reference_heading_inside_selected_title_is_not_a_context_boundary () =
  scenario
    [ Setup "let title = format!(\"Review {REQUEST_HEADING} carefully\");";
      Setup "let mut items = vec![UserInput::Text { text: \
      format!(\"@{title}\"), text_elements: \
      vec![codex_app_server_protocol::TextElement::new( ByteRange { start: \
      0, end: title.len() + 1, }, /*placeholder*/ None, )], }];";
      Act "apply_task_references( &mut items, &[MentionBinding { sigil: \
      '@', mention: title.clone(), path: \
      \"thread://task-123\".to_string(), }], /*current_thread_id*/ None, \
      /*ide_heading*/ None, );";
      Setup "let [UserInput::Text { text, .. }] = items.as_slice() else { \
      panic!(\"expected text with a task reference\"); };";
      Check "assert!(text.starts_with(\"## Referenced chats with \
      Codex:\"));";
      Check "assert!(text.ends_with(&format!(\"[@{title}](thread://task-123)\")));" ]

(* ---- src/temporary_structured_request_tests.rs ---- *)

(* src/temporary_structured_request_tests.rs:26 *)
let agent_message_notification () =
  scenario
    [ Act "ServerNotification::ItemCompleted(ItemCompletedNotification::new( \
      \"thread-1\".to_string(), turn_id.to_string(), \
      ThreadItemPayload::AgentMessage { ... } , /*started_at_ms*/ None, \
      /*completed_at_ms*/ 0, ))" ]

(* src/temporary_structured_request_tests.rs:46 *)
let turn_completed_notification () =
  scenario
    [ Act "ServerNotification::TurnCompleted(TurnCompletedNotification { \
      ... } )" ]

(* src/temporary_structured_request_tests.rs:65 *)
let managed_workspace_default_respects_read_only_availability () =
  scenario
    [ Act "for (kind, read_only_allowed, policies, expected_approval) in [ \
      ( TemporaryThreadKind::Recap, true, r#\"\"on-request\"\"#, \
      AskForApproval::OnRequest, ), ( TemporaryThreadKind::Recap, false, \
      r#\"\"on-request\"\"#, AskForApproval::OnRequest, ), ( \
      TemporaryThreadKind::Title, true, r#\"\"on-request\", \"never\"\"#, \
      AskForApproval::Ne...";
      Act "Ok(())" ]

(* src/temporary_structured_request_tests.rs:191 *)
let preserves_custom_permissions_and_disables_required_mcp_servers () =
  scenario
    [ Setup "let (chat_widget, _, _, _) = \
      crate::chatwidget::tests::make_chatwidget_manual_with_sender().await;";
      Setup "let mut config = chat_widget.config_ref().clone();";
      Setup "let codex_home = tempdir()?;";
      Setup "let denied_path = codex_home.path().join(\"denied\");";
      Setup "let denied_key = \
      toml::Value::String(denied_path.display().to_string());";
      Act "std::fs::write( codex_home.path().join(\"config.toml\"), \
      format!( \"default_permissions = \\\"title-restricted\\\"\\n\\n\\ \
      [permissions.title-restricted.filesystem]\\n\\ \\\":root\\\"= \
      \\\"read\\\"\\n\\ {denied_key} = \\\"deny\\\"\\n\\n\\ \
      [mcp_servers.forbidden]\\n\\ command = \
      \\\"codex-auto-title-missing-mcp\\\"\\n\\ required = true\\n\"), )?;";
      Act "config.codex_home = codex_home.path().to_path_buf().abs();";
      Act "config.sqlite = \
      codex_state::SqliteConfig::new_for_testing(codex_home.path().to_path_buf().abs());";
      Setup "let app_server = \
      crate::start_embedded_app_server_for_picker(&config).await?;";
      Setup "let response = start_temporary_thread( \
      &app_server.request_handle(), TemporaryStructuredThreadOptions { ... \
      } , ) .await?;";
      Check "assert_eq!( ( \
      response.active_permission_profile.map(|profile| profile.id), \
      response.model_provider, response.thread.ephemeral, \
      response.thread.thread_source, ), ( \
      Some(\"title-restricted\".to_string()), config.model_provider_id, \
      true, Some(ThreadSource::Feature(\"system\".to_string())), ) );";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/temporary_structured_request_tests.rs:248 *)
let returns_latest_matching_assistant_message () =
  scenario
    [ Setup "let (sender, receiver) = unbounded_channel();";
      Act "sender .send(agent_message_notification(\"other-turn\", \
      \"ignore me\")) .expect(\"send unrelated assistant message\");";
      Act "sender .send(turn_completed_notification( \"other-turn\", \
      TurnStatus::Completed, )) .expect(\"send unrelated completion\");";
      Act "sender .send(agent_message_notification(\"turn-1\", \"first\")) \
      .expect(\"send first assistant message\");";
      Act "sender .send(agent_message_notification(\"turn-1\", \"final\")) \
      .expect(\"send final assistant message\");";
      Act "sender .send(turn_completed_notification(\"turn-1\", \
      TurnStatus::Completed)) .expect(\"send matching completion\");";
      Setup "let response = collect_structured_response(receiver, \
      \"turn-1\") .await .expect(\"collect structured response\");";
      Check "assert_eq!(response, \"final\");" ]

(* src/temporary_structured_request_tests.rs:277 *)
let rejects_failed_turn () =
  scenario
    [ Setup "let (sender, receiver) = unbounded_channel();";
      Act "sender .send(turn_completed_notification(\"turn-1\", \
      TurnStatus::Failed)) .expect(\"send failed completion\");";
      Setup "let error = collect_structured_response(receiver, \"turn-1\") \
      .await .expect_err(\"failed turn should not produce a response\");";
      Check "assert_eq!( error.to_string(), \"temporary structured turn \
      ended with status Failed\");" ]

(* src/temporary_structured_request_tests.rs:294 *)
let rejects_completion_without_assistant_message () =
  scenario
    [ Setup "let (sender, receiver) = unbounded_channel();";
      Act "sender .send(turn_completed_notification(\"turn-1\", \
      TurnStatus::Completed)) .expect(\"send completion\");";
      Setup "let error = collect_structured_response(receiver, \"turn-1\") \
      .await .expect_err(\"completion without assistant message should \
      fail\");";
      Check "assert_eq!( error.to_string(), \"temporary structured turn \
      completed without a response\");" ]

(* src/temporary_structured_request_tests.rs:311 *)
let rejects_closed_notification_channel () =
  scenario
    [ Setup "let (sender, receiver) = unbounded_channel();";
      Act "drop(sender);";
      Setup "let error = collect_structured_response(receiver, \"turn-1\") \
      .await .expect_err(\"closed notification channel should fail\");";
      Check "assert_eq!( error.to_string(), \"temporary structured turn \
      notification channel closed\");" ]

(* src/temporary_structured_request_tests.rs:326 *)
let rejects_oversized_assistant_message () =
  scenario
    [ Setup "let (sender, receiver) = unbounded_channel();";
      Setup "let oversized = \"x\".repeat(STRUCTURED_RESPONSE_MAX_BYTES + \
      1);";
      Act "sender .send(agent_message_notification(\"turn-1\", \
      &oversized)) .expect(\"send oversized assistant message\");";
      Act "sender .send(turn_completed_notification(\"turn-1\", \
      TurnStatus::Completed)) .expect(\"send matching completion\");";
      Setup "let error = collect_structured_response(receiver, \"turn-1\") \
      .await .expect_err(\"oversized assistant message should be \
      rejected\");";
      Check "assert_eq!( error.to_string(), \"temporary structured \
      response exceeds 8192 bytes\");" ]

let all_scenarios =
  [ changed_summary_restarts_shimmer_but_repeated_summary_keeps_phase ();
    status_redraws_follow_animation_settings ();
    fmt_elapsed_compact_formats_seconds_minutes_hours ();
    renders_with_working_header ();
    renders_truncated ();
    compact_hint_keeps_the_entire_heading_when_it_just_fits ();
    renders_wrapped_details_panama_two_lines ();
    renders_without_spinner_when_animations_disabled ();
    renders_remapped_interrupt_hint ();
    hook_status_reflows_without_displacing_controls_or_details ();
    details_overflow_adds_ellipsis ();
    details_args_can_disable_capitalization_and_limit_lines ();
    custom_resources_and_otlp_headers_suppress_builtin_reporting ();
    metrics_use_launch_settings_and_skip_custom_builtin_resources ();
    a_tool_contributes_exactly_one_valid_statusline_entry ();
    scoped_config ();
    picker_choice_reads_the_displayed_threads_uri_with_the_snapshot ();
    visible_project_registration_blocks_the_selected_provider ();
    selecting_a_plugin_requires_the_globally_advertised_tool_and_the_connected_owner ();
    status_colors_preserve_light_terminal_themes ();
    status_colors_preserve_ansi16_and_no_color_fallbacks ();
    theme_accents_respect_terminal_color_depth ();
    table_separator_blends_toward_dark_background ();
    table_separator_blends_toward_light_background ();
    table_separator_dims_when_palette_aware_color_is_unavailable ();
    rtl_headers_remain_stable_during_the_sweep ();
    short_and_long_labels_sweep_smoothly_in_both_themes ();
    working_has_overlapping_highlights_without_frame_to_frame_flashes ();
    sweep_preserves_combining_characters_and_emoji_clusters ();
    remote_task_search_uses_indexed_title_listing ();
    cloud_task_search_keeps_the_title_query_local ();
    task_mention_history_round_trips_multiword_and_escaped_titles ();
    task_reference_context_deduplicates_and_merges_with_ide_context ();
    task_reference_before_a_pasted_heading_keeps_its_cloud_selection ();
    task_reference_heading_inside_selected_title_is_not_a_context_boundary ();
    agent_message_notification ();
    turn_completed_notification ();
    managed_workspace_default_respects_read_only_availability ();
    preserves_custom_permissions_and_disables_required_mcp_servers ();
    returns_latest_matching_assistant_message ();
    rejects_failed_turn ();
    rejects_completion_without_assistant_message ();
    rejects_closed_notification_channel ();
    rejects_oversized_assistant_message () ]

(* ---- executable semantic pins ---- *)
(* statusline metrics Collector shape + style CHILD marker. *)
let status_style_pin =
  (make_collector ~client:"metrics").client = "metrics"
  && child = "CODEX_ACCENT_COLOR_TEST_CHILD"
