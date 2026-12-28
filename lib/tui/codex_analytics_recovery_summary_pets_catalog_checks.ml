(* codex analytics recovery summary pets catalog checks: body transcription.
   Upstream: analytics profile-identity, recovery, redesign, report-data, styles, summary, tasks, fixtures, tokens and tool-panel tests, pets ambient/asset-pack/catalog/frames tests
   at 52baeae (39 declarations), as ordered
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

(* ---- src/analytics/profile_identity_tests.rs ---- *)

(* src/analytics/profile_identity_tests.rs:6 *)
let profile_rejects_account_change_during_success_or_error_response () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Act "for status in [200, 404, 503] { server.reset().await; let \
          (home, live) = live(&server, \"plus\").await; let login = \
          home.status.clone(); Mock::given(method(\"GET\")) \
          .and(path(\"/backend-api/wham/profiles/me\")) \
          .and(header(\"chatgpt-account-id\", \"account-a\")) .re..." ]

(* ---- src/analytics/recovery_tests.rs ---- *)

(* src/analytics/recovery_tests.rs:6 *)
let report_controls_show_dates_and_update_time () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Business);";
      Act "view.section = Section::Usage;";
      Act "view.sections[Section::Usage].group = 6;";
      Act "fixture::seed_reports(&mut view);";
      Act "view.end_date = \"2027-01-02\".parse().unwrap();";
      Setup "let output = screen(&mut view, /*width*/ 40, /*height*/ 16);";
      Check "assert!(output.contains(\"12/27/2026–01/02/2027\"));";
      Check "assert!(output.contains(\"g Token type · m All models\"));";
      Check "assert!(output.contains(\"Updated · Sep 2 16:00 UTC\"));" ]

(* src/analytics/recovery_tests.rs:19 *)
let twelve_hour_metadata_keeps_utc_across_renderers () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Business);";
      Act "view.clock_format = \
          crate::clock_format::ClockFormat::TwelveHour;";
      Act "view.section = Section::Usage;";
      Setup "let controls = screen(&mut view, /*width*/ 40, /*height*/ 16);";
      Act "view.zoomed = false;";
      Act "view.tasks = Load::Ready(tasks::Chats { rows: vec![tasks::Chat \
          { title: \"Clock fixture\".into(), task: None, }], updated_at: \
          Some(\"2026-09-02T16:00:00Z\".parse().unwrap()), \
          ..tasks::Chats::default() });";
      Setup "let mut output = controls .lines() .filter(|line| \
            line.contains(\"Updated\")) .map(str::to_owned) \
            .collect::<Vec<_>>();";
      Act "for lines in [ view.history_lines(Section::Usage, /*width*/ \
          40, /*height*/ 16) .lines, view.help_lines(/*width*/ 40), \
          view.task_lines(/*width*/ 80).0, ] { output.extend( lines \
          .iter() .map(ToString::to_string) .filter(|line| \
          line.contains(\"Updated\") || line...";
      Snapshot "insta::assert_snapshot!(output.join(\"\\n\"));" ]

(* src/analytics/recovery_tests.rs:55 *)
let tall_reports_use_available_height_and_wide_reports_put_details_beside_plot () =
  scenario
    [ Snapshot "for (width, height) in [(80, 60), (180, 60)] { let mut view = \
               fixture::view(models::AccountKind::Business); view.section = \
               Section::Usage; let output = screen(&mut view, width, height); \
               let plot_rows = output.lines().filter(|line| \
               line.contains('█')).count(..." ]

(* ---- src/analytics/redesign_tests.rs ---- *)

(* src/analytics/redesign_tests.rs:6 *)
let reports_keep_tabs_fixed_and_expose_data_on_small_screens () =
  scenario
    [ Snapshot "for (width, height) in [(120, 36), (80, 24), (40, 16)] { let \
               mut view = fixture::view(models::AccountKind::Business); \
               view.section = Section::Usage; let tokens = screen(&mut view, \
               width, height); assert!(tokens.contains(\"tokens\")); \
               assert!(tokens.contains(\"..." ]

(* src/analytics/redesign_tests.rs:25 *)
let keyboard_tabs_and_help_preserve_report_reading_position () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Business);";
      Act "view.section = Section::Usage;";
      Act "view.sections[Section::Usage].detail = Some(6);";
      Act "screen(&mut view, /*width*/ 80, /*height*/ 16);";
      Act "press(&mut view, KeyCode::PageDown);";
      Act "screen(&mut view, /*width*/ 80, /*height*/ 16);";
      Setup "let offset = view.scroll_offset();";
      Act "press(&mut view, KeyCode::BackTab);";
      Check "assert_eq!(view.section, Section::Credits);";
      Act "screen(&mut view, /*width*/ 80, /*height*/ 16);";
      Act "press(&mut view, KeyCode::PageDown);";
      Act "screen(&mut view, /*width*/ 80, /*height*/ 16);";
      Act "press(&mut view, KeyCode::Tab);";
      Check "assert_eq!( ( view.section, view.scroll_offset(), \
            view.sections[Section::Usage].detail ), (Section::Usage, \
            offset, Some(6)) );";
      Act "view.handle_key(KeyEvent::new(KeyCode::Char('?'), \
          KeyModifiers::SHIFT));";
      Setup "let help = screen(&mut view, /*width*/ 40, /*height*/ 16);";
      Check "assert!(help.contains(\"Usage shortcuts\"));";
      Check "assert!(help.lines().nth_back(/*n*/ \
            1).unwrap().contains(\"scroll\"));";
      Check "assert!(!help.lines().last().unwrap().contains(\"tab \
            report\"));";
      Snapshot "insta::assert_snapshot!(\"narrow_help\", help);";
      Act "press(&mut view, KeyCode::PageDown);";
      Act "screen(&mut view, /*width*/ 40, /*height*/ 16);";
      Check "assert!(view.scroll_offset() > 0);";
      Act "press(&mut view, KeyCode::Esc);";
      Check "assert_eq!( (view.show_help, view.is_done, \
            view.scroll_offset()), (false, false, offset) );";
      Act "press(&mut view, KeyCode::Char('?'));";
      Check "assert_eq!(view.scroll_offset(), 0);";
      Act "press(&mut view, KeyCode::Char('?'));";
      Check "assert_eq!(view.scroll_offset(), offset);";
      Act "press(&mut view, KeyCode::Char('z'));";
      Act "screen(&mut view, /*width*/ 80, /*height*/ 16);";
      Setup "let dashboard_offset = view.scroll_offset();";
      Act "press(&mut view, KeyCode::Char('?'));";
      Act "press(&mut view, KeyCode::Esc);";
      Check "assert_eq!( (view.zoomed, view.scroll_offset()), (false, \
            dashboard_offset) );";
      Act "press(&mut view, KeyCode::Enter);";
      Act "screen(&mut view, /*width*/ 80, /*height*/ 16);";
      Check "assert_eq!( ( view.zoomed, view.scroll_offset(), \
            view.sections[Section::Usage].detail ), (true, offset, \
            Some(6)) );" ]

(* src/analytics/redesign_tests.rs:87 *)
let dashboard_navigation_scrolls_to_selected_card () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "press(&mut view, KeyCode::Char('z'));";
      Act "screen(&mut view, /*width*/ 80, /*height*/ 24);";
      Act "press(&mut view, KeyCode::Char('7'));";
      Setup "let output = screen(&mut view, /*width*/ 80, /*height*/ 24);";
      Check "assert!(view.scroll_offset() > 0);";
      Check "assert!( output .lines() .any(|line| line.contains('▸') && \
            line.contains(\"Chats\")) );" ]

(* ---- src/analytics/report_data_tests.rs ---- *)

(* src/analytics/report_data_tests.rs:5 *)
let typed_usage_preserves_missing_counts_and_supplied_zero () =
  scenario
    [ Setup "let input = backend::DailyProductSurfaceUsageResponse { data: \
            vec![backend::DailyProductSurfaceUsage { date: \
            \"2026-01-09\".into(), models: Some(vec![backend::ModelUsage { \
            model: \"example\".into(), credits: 1.5, \
            cached_text_input_tokens: Some(0), text_output_t...";
      Setup "let actual = \
            AnalyticsData::from(AnalyticsResponse::Usage(input));";
      Setup "let model = &actual.data[0].models.as_ref().unwrap()[0];";
      Check "assert_eq!( ( model.credits, model.uncached_text_input_tokens, \
            model.cached_text_input_tokens, model.text_output_tokens ), \
            (Some(1.5), None, Some(0.0), Some(42.0)) );" ]

(* src/analytics/report_data_tests.rs:34 *)
let typed_message_records_keep_independent_daily_remainders () =
  scenario
    [ Act "use super::super::models::*;";
      Setup "let date = \"2026-01-09\".parse().unwrap();";
      Setup "let row = backend::DailyWorkspaceUsageCount { date: \
            \"2026-01-09\".into(), totals: backend::WorkspaceUsageCount { \
            turns: 10, ..Default::default() }, clients: \
            vec![backend::ClientWorkspaceUsageCount { client_id: \
            \"CODEX_CLI\".into(), turns: 8, ..Default::default...";
      Setup "let response = \
            AnalyticsResponse::Messages(backend::DailyWorkspaceUsageCountResponse \
            { data: vec![row.clone(), row], ..Default::default() });";
      Check "assert_eq!( super::super::normalize::history( response.into(), \
            AccountAnalyticsReport::Messages, \
            AccountAnalyticsGrouping::Surface, date, date ) .unwrap(), \
            Some(AccountAnalyticsHistory { unit: \
            AccountAnalyticsUnit::Count, updated_at: None, data: \
            vec![Accoun..." ]

(* ---- src/analytics/styles_tests.rs ---- *)

(* src/analytics/styles_tests.rs:27 *)
let analytics_sections_adapt_to_terminal_colors () =
  scenario
    [ Act "for (theme, colors) in [ ( \"light\", DefaultColors { fg: (0, \
          0, 0), bg: (255, 255, 255), }, ), ( \"dark\", DefaultColors { \
          fg: (230, 230, 230), bg: (16, 16, 16), }, ), ] { \
          with_test_default_colors(colors, || { for kind in [ \
          models::AccountKind::Consumer, model..." ]

(* src/analytics/styles_tests.rs:131 *)
let chat_selection_keeps_a_highlighted_trailing_blank_after_wrapping () =
  scenario
    [ Check "with_test_default_colors( DefaultColors { fg: (30, 30, 30), \
            bg: (255, 255, 255), }, || { for kind in \
            [models::AccountKind::Business, models::AccountKind::Consumer] \
            { let mut view = fixture::view(kind); view.section = \
            Section::Chats; view.tasks = Load::Ready..." ]

(* ---- src/analytics/summary_tests.rs ---- *)

(* src/analytics/summary_tests.rs:20 *)
let summary_modes_reflow_and_keep_selection_across_tabs () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "view.profile = Load::Ready(profile());";
      Act "view.end_date = \"2026-09-09\".parse().unwrap();";
      Act "view.select_summary(Some(crate::analytics::TokenActivityView::Daily));";
      Snapshot "insta::assert_snapshot!( \"summary_daily_wide\", screen(&mut \
               view, /*width*/ 140, /*height*/ 44) );";
      Act "press(&mut view, KeyCode::Char('g'));";
      Check "assert_eq!(view.sections[Section::Summary].group, 1);";
      Check "assert!(view.profile.ready().is_some());";
      Act "press(&mut view, KeyCode::Tab);";
      Act "press(&mut view, KeyCode::BackTab);";
      Check "assert_eq!(view.sections[Section::Summary].group, 1);";
      Act "press(&mut view, KeyCode::Char('g'));";
      Snapshot "insta::assert_snapshot!( \"summary_cumulative_narrow\", \
               screen(&mut view, /*width*/ 64, /*height*/ 60) );";
      Act "for width in [1, 4, 28, 64] { let lines = \
          view.summary_lines(width); assert!(lines.iter().all(|line| \
          line.width() <= width)); }";
      Act "screen(&mut view, /*width*/ 64, /*height*/ 18);";
      Act "press(&mut view, KeyCode::End);";
      Act "screen(&mut view, /*width*/ 64, /*height*/ 18);";
      Check "assert!(view.scroll_offset() > 0);";
      Act "press(&mut view, KeyCode::Home);";
      Check "assert_eq!(view.scroll_offset(), 0);";
      Act "press(&mut view, KeyCode::Esc);";
      Check "assert!(view.is_done);" ]

(* src/analytics/summary_tests.rs:55 *)
let partial_summary_keeps_missing_values_and_zero () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Business);";
      Act "view.select_summary(/*view*/ None);";
      Act "view.profile = Load::Ready(serde_json::from_value(json!({ \
          \"metadata\":{\"stats_error\":\"sensitive upstream error\"}, \
          \"stats\":{\"lifetime_tokens\":0,\"fast_mode_usage_percentage\":0,\"total_threads\":0,\"top_invocations\":[]} \
          })).unwrap());";
      Setup "let rendered = screen(&mut view, /*width*/ 100, /*height*/ \
            40);";
      Check "assert!(!rendered.contains(\"sensitive upstream error\"));";
      Snapshot "insta::assert_snapshot!(\"summary_partial\", rendered);";
      Act "view.refresh();";
      Check "assert!(view.profile.ready().is_none());" ]

(* src/analytics/summary_tests.rs:70 *)
let summary_loads_once_per_open_and_does_not_block_other_reports () =
  scenario
    [ Act "use wiremock::Mock;";
      Act "use wiremock::ResponseTemplate;";
      Act "use wiremock::matchers::header;";
      Act "use wiremock::matchers::method;";
      Act "use wiremock::matchers::path;";
      Setup "let server = test_support::server().await;";
      Setup "let requests = \
            std::sync::Arc::new(std::sync::atomic::AtomicUsize::new(/*v*/ \
            0));";
      Setup "let count = std::sync::Arc::clone(&requests);";
      Act "Mock::given(method(\"GET\")) \
          .and(path(\"/backend-api/wham/profiles/me\")) \
          .and(header(\"chatgpt-account-id\", \"account-a\")) \
          .respond_with(move |_: &wiremock::Request| { if \
          count.fetch_add(/*val*/ 1, \
          std::sync::atomic::Ordering::SeqCst) == 0 { \
          ResponseTemplate::n...";
      Setup "let (_home, _app_server, mut view) = \
            client::tests::connected_view(&server, \"plus\").await;";
      Act "test_support::settle(&mut view).await;";
      Check "assert_eq!(view.section, Section::Summary);";
      Check "assert!(matches!(view.profile, Load::Error(_)));";
      Check "assert!(view.sections[Section::Usage].history.ready().is_some());";
      Act "press(&mut view, KeyCode::Char('g'));";
      Act "press(&mut view, KeyCode::Tab);";
      Act "test_support::settle(&mut view).await;";
      Check "assert!(view.sections[Section::Usage].history.ready().is_some());";
      Act "press(&mut view, KeyCode::BackTab);";
      Act "test_support::settle(&mut view).await;";
      Check "assert_eq!(requests.load(std::sync::atomic::Ordering::SeqCst), \
            1);";
      Setup "let (config, handle, frame) = \
            view.connection.as_ref().unwrap().clone();";
      Act "view.cancel_loads();";
      Act "view.open(handle, frame, Vec::new(), config);";
      Act "test_support::settle(&mut view).await;";
      Check "assert_eq!( \
            view.profile.ready().unwrap().stats.tokens.lifetime_tokens, \
            Some(123) );";
      Check "assert_eq!(view.sections[Section::Summary].group, 1);";
      Act "view.cancel_loads();";
      Check "assert!(matches!(view.profile, Load::Unavailable));" ]

(* src/analytics/summary_tests.rs:119 *)
let closing_summary_aborts_its_pending_profile () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Setup "let (cancelled_tx, cancelled_rx) = \
            tokio::sync::oneshot::channel::<()>();";
      Act "view.profile = Load::start( async move { let _cancelled = \
          cancelled_tx; std::future::pending().await }, \
          crate::tui::FrameRequester::test_dummy(), );";
      Act "view.cancel_loads();";
      Check "assert!(cancelled_rx.await.is_err());" ]

(* src/analytics/summary_tests.rs:134 *)
let summary_scroll_hints_follow_overflow_and_grouping_wraps () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "view.profile = Load::Ready(profile());";
      Act "view.select_summary(Some(crate::analytics::TokenActivityView::Daily));";
      Check "assert!(!screen(&mut view, /*width*/ 140, /*height*/ \
            60).contains(\"scroll\"));";
      Check "assert!(screen(&mut view, /*width*/ 80, /*height*/ \
            18).contains(\"scroll\"));";
      Setup "let mut groups = Vec::new();";
      Act "for _ in 0..4 { \
          groups.push(view.sections[Section::Summary].group); press(&mut \
          view, KeyCode::Char('g')); }";
      Check "assert_eq!(groups, vec![0, 1, 2, 0]);";
      Check "assert!(!screen(&mut view, /*width*/ 140, /*height*/ \
            60).contains(\"scroll\"));" ]

(* ---- src/analytics/tasks_tests.rs ---- *)

(* src/analytics/tasks_tests.rs:14 *)
let consumer_roots_include_paginated_archived_descendants_and_keep_missing_usage () =
  scenario
    [ Act "for (unsupported, status, switch_account) in [ (false, 200, \
          false), (true, 200, false), (false, 404, false), (false, 503, \
          false), (false, 200, true), ] { use \
          codex_app_server_client::RemoteAppServerClient; use \
          codex_app_server_client::RemoteAppServerConnect..." ]

(* ---- src/analytics/test_fixtures.rs ---- *)

(* src/analytics/test_fixtures.rs:5 *)
let end_date_const =
  "pub(super) const END_DATE: chrono::NaiveDate = match \
      chrono::NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ 9, \
      /*day*/ 2) { Some(date) => date, None => panic!(\"invalid test \
      date\"), }"

(* src/analytics/test_fixtures.rs:11 *)
let tool_daily_const =
  "pub(super) const TOOL_DAILY: [[u32; 7]; 2] = [[34, 23, 29, 26, \
      22, 23, 29], [8, 6, 9, 8, 7, 5, 11]];"

(* src/analytics/test_fixtures.rs:13 *)
let groups_const =
  "pub(super) const GROUPS: &[(&str, [&str; 4], [u32; 4])] = &[ ( \
      \"Surface\", [\"Desktop app\", \"CLI\", \"IDE extension\", \
      \"Web\"], [35, 36, 17, 12], ), ( \"Feature\", [\"Tasks\", \
      \"Code review\", \"Images\", \"Other\"], [65, 15, 12, 8], ), ( \
      \"Model\", [\"GPT-5.6-Sol\", \"GPT-5.6-..."

(* src/analytics/test_fixtures.rs:224 *)
let seed_reports () =
  scenario
    [ Act "use super::data::Load;";
      Act "view.clock_format = \
          crate::clock_format::ClockFormat::TwentyFourHour;";
      Act "if view.business() { view.chats = Load::Ready(chats()); }";
      Act "for section in view.visible_sections() { if let Some(report) = \
          section.report() { let range = \
          view.ranges[view.range_group(*section) as usize]; let group = \
          view.sections[*section].group; view.sections[*section].history \
          = Load::Ready(if *section == Section::..." ]

(* ---- src/analytics/tokens_tests.rs ---- *)

(* src/analytics/tokens_tests.rs:8 *)
let tokens_use_text_components_and_keep_daily_totals_across_groupings () =
  scenario
    [ Setup "let response: AnalyticsData = \
            serde_json::from_value(json!({\"units\":\"credits\", \
            \"data\":[{ \"date\":\"2026-09-01\", \
            \"groups\":[{\"dimensions\":{\"model\":\"gpt-5\"}, \
            \"uncached_text_input_tokens\":10, \
            \"cached_text_input_tokens\":80, \"text_output_tokens\":10}] \
            }]})).unwrap();";
      Setup "let date = \"2026-09-01\".parse().unwrap();";
      Setup "let by_type = history( response.clone(), \
            AccountAnalyticsGrouping::TokenType, date, date, ) .unwrap();";
      Setup "let by_model = history(response, \
            AccountAnalyticsGrouping::Model, date, date).unwrap();";
      Check "assert_eq!( (by_type.unit, by_type.data[0].total, \
            by_model.data[0].total), (AccountAnalyticsUnit::Tokens, 100.0, \
            100.0) );";
      Check "assert_eq!( by_type.data[0] .values .iter() .map(|v| \
            (v.label.as_str(), v.value)) .collect::<Vec<_>>(), vec![ \
            (\"Cached input\", 80.0), (\"Output\", 10.0), (\"Uncached \
            input\", 10.0) ] );" ]

(* src/analytics/tokens_tests.rs:40 *)
let token_model_filter_retains_components_and_freshness () =
  scenario
    [ Setup "let date = \"2026-09-01\".parse().unwrap();";
      Setup "let response: AnalyticsData = \
            serde_json::from_value(json!({\"data_freshness_ts\":\"2026-09-02T00:00:00Z\", \
            \"data\":[{ \"date\":\"2026-09-01\", \"groups\":[ \
            {\"dimensions\":{\"model\":\"alpha\"}, \
            \"uncached_text_input_tokens\":10,\"cached_text_input_tokens\":20,\"text_output_tok...";
      Setup "let selected = filtered_history( response.clone(), \
            AccountAnalyticsGrouping::TokenType, date, date, \
            Some(\"alpha\"), ) .unwrap();";
      Setup "let expected = \
            history(serde_json::from_value(json!({\"data_freshness_ts\":\"2026-09-02T00:00:00Z\", \
            \"data\":[{ \"date\":\"2026-09-01\", \
            \"models\":[{\"model\":\"alpha\", \
            \"uncached_text_input_tokens\":10,\"cached_text_input_tokens\":20,\"text_output_tokens\":30}] \
            }]})).unwrap(...";
      Check "assert_eq!(selected, expected);";
      Check "assert_eq!( history(response, \
            AccountAnalyticsGrouping::TokenType, date, date) .unwrap() \
            .data[0] .total, 660.0 );" ]

(* src/analytics/tokens_tests.rs:70 *)
let model_totals_use_reported_total_and_missing_components_remain_unavailable () =
  scenario
    [ Setup "let date = \"2026-09-01\".parse().unwrap();";
      Setup "let response: AnalyticsData = \
            serde_json::from_value(json!({\"data\":[{\"date\":\"2026-09-01\", \
            \"models\":[{\"model\":\"alpha\", \
            \"text_total_tokens\":123}]}]})).unwrap();";
      Check "assert_eq!( history( response.clone(), \
            AccountAnalyticsGrouping::Model, date, date ) .unwrap() .data, \
            vec![AccountAnalyticsDay { date: \
            \"2026-09-01\".parse().unwrap(), total: 123.0, values: \
            vec![AccountAnalyticsValue { key: \"alpha\".into(), label: \
            \"alpha\".into...";
      Check "assert_eq!( history(response, \
            AccountAnalyticsGrouping::TokenType, date, date).unwrap_err(), \
            \"Token counts were not reported.\" );" ]

(* src/analytics/tokens_tests.rs:99 *)
let explicit_zero_model_total_is_reported_without_components () =
  scenario
    [ Setup "let date = \"2026-09-01\".parse().unwrap();";
      Setup "let response: AnalyticsData = serde_json::from_value(json!({ \
            \"data\": [{\"date\": \"2026-09-01\", \"models\": [ \
            {\"model\": \"idle\", \"text_total_tokens\": 0}, {\"model\": \
            \"active\", \"text_total_tokens\": 0, \"text_output_tokens\": \
            5} ]}] })) .unwrap();";
      Check "assert_eq!( history(response, AccountAnalyticsGrouping::Model, \
            date, date).unwrap(), AccountAnalyticsHistory { unit: \
            AccountAnalyticsUnit::Tokens, updated_at: None, data: \
            vec![AccountAnalyticsDay { date: \
            \"2026-09-01\".parse().unwrap(), total: 5.0, values: ve..." ]

(* ---- src/analytics/tool_panel_tests.rs ---- *)

(* src/analytics/tool_panel_tests.rs:8 *)
let analytics_tools_reflow_and_keep_independent_days () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "view.select_section(Section::Plugins);";
      Setup "let wide = screen(&mut view, /*width*/ 140, /*height*/ 48);";
      Check "assert!(wide.contains(\"186 calls\"));";
      Act "view.select_section(Section::Skills);";
      Act "press(&mut view, KeyCode::Left);";
      Act "press(&mut view, KeyCode::Enter);";
      Check "assert_eq!( ( view.sections[Section::Plugins].cursor, \
            view.sections[Section::Skills].cursor, \
            view.sections[Section::Skills].detail ), (6, 5, Some(5)) );";
      Setup "let narrow = screen(&mut view, /*width*/ 58, /*height*/ 32);";
      Check "assert!(narrow.contains(\"Sep 1 · 5 uses\"));";
      Act "press(&mut view, KeyCode::Char('r'));";
      Check "assert_eq!( ( view.sections[Section::Plugins].cursor, \
            view.sections[Section::Skills].cursor, view.ranges ), (29, 28, \
            [0, 0, 1]) );";
      Act "press(&mut view, KeyCode::Char('r'));";
      Check "assert_eq!( ( view.sections[Section::Plugins].cursor, \
            view.sections[Section::Skills].cursor, \
            view.sections[Section::Skills].detail ), (6, 5, Some(5)) );" ]

(* src/analytics/tool_panel_tests.rs:47 *)
let analytics_tools_handle_empty_days_and_independent_failures () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Setup "let mut history = fixture::history(/*report*/ 4, /*range*/ 0, \
            /*group*/ 0);";
      Act "history.data[6].total = 0.0;";
      Act "for value in &mut history.data[6].values { value.value = 0.0; \
          }";
      Act "history.data.remove(/*index*/ 5);";
      Act "view.sections[Section::Skills].history = Load::Ready(history);";
      Act "view.select_section(Section::Skills);";
      Setup "let empty = screen(&mut view, /*width*/ 140, /*height*/ 44);";
      Check "assert!(empty.contains(\"No uses reported for Sep 2.\"));";
      Check "assert!(!empty.contains(\"details\"));";
      Act "press(&mut view, KeyCode::Enter);";
      Check "assert_eq!(view.sections[Section::Skills].detail, None);";
      Act "press(&mut view, KeyCode::Left);";
      Setup "let missing = screen(&mut view, /*width*/ 140, /*height*/ 44);";
      Check "assert!(missing.contains(\"Data not reported for Sep 1.\"));";
      Check "assert_eq!( empty.lines().position(|line| line.contains('▲')), \
            missing.lines().position(|line| line.contains('▲')), );";
      Act "view.sections[Section::Skills].history = Load::Error(\"Skills \
          could not be loaded. Press R to retry.\".into());";
      Setup "let partial = screen(&mut view, /*width*/ 140, /*height*/ 44);";
      Check "assert!(partial.contains(\"Skills could not be loaded\"));";
      Act "view.select_section(Section::Plugins);";
      Check "assert!(screen(&mut view, /*width*/ 140, /*height*/ \
            44).contains(\"186 calls\"));" ]

(* src/analytics/tool_panel_tests.rs:78 *)
let analytics_tool_names_preserve_acronyms_and_distinct_namespaces () =
  scenario
    [ Setup "let labels = [ \"Pr Reviewer\", \"Slack Cli\", \"Squatch: \
            Squatch\", \"Openai Docs\", \"User Writing: Writing Style\", \
            ];";
      Check "assert_eq!( labels.map(tool_panel::tool_name), [ \"PR \
            Reviewer\", \"Slack CLI\", \"Squatch\", \"OpenAI Docs\", \
            \"User Writing: Writing Style\" ] .map(str::to_owned), );" ]

(* ---- src/pets/ambient.rs ---- *)

(* src/pets/ambient.rs:528 *)
let notification_labels_match_codex_app_vocabulary () =
  scenario
    [ Check "assert_eq!(PetNotificationKind::Running.label(), \"Running\");";
      Check "assert_eq!(PetNotificationKind::Waiting.label(), \"Needs \
            input\");";
      Check "assert_eq!(PetNotificationKind::Review.label(), \"Ready\");";
      Check "assert_eq!(PetNotificationKind::Failed.label(), \"Blocked\");" ]

(* src/pets/ambient.rs:536 *)
let active_pet_tracks_keep_playing_but_ready_settles_into_idle () =
  scenario
    [ Setup "let mut pet = test_ambient_pet( FrameRequester::test_dummy(), \
            /*animations_enabled*/ true, );";
      Setup "let elapsed = Duration::from_secs(181);";
      Act "for (kind, row) in [ (PetNotificationKind::Running, 7), \
          (PetNotificationKind::Waiting, 6), \
          (PetNotificationKind::Failed, 5), \
          (PetNotificationKind::Review, 0), ] { \
          pet.sync_notification(Some(kind)); let started = \
          pet.animation_started_at; pet.sync_notificati..." ]

(* src/pets/ambient.rs:560 *)
let animation_frame_uses_per_frame_duration () =
  scenario
    [ Setup "let mut animation = test_animation();";
      Check "assert_eq!( current_animation_frame(&animation, \
            Duration::from_millis(/*millis*/ 15)), Some(AnimationFrameTick \
            { sprite_index: 1, delay: \
            Some(Duration::from_millis(/*millis*/ 5)), }) );";
      Act "animation.loop_start = Some(1);";
      Check "assert_eq!( current_animation_frame(&animation, \
            Duration::from_millis(/*millis*/ 10)), Some(AnimationFrameTick \
            { sprite_index: 1, delay: None, }) );" ]

(* src/pets/ambient.rs:581 *)
let reduced_motion_uses_stable_first_frame_and_schedules_no_follow_up () =
  scenario
    [ Setup "let pet = test_ambient_pet( FrameRequester::test_dummy(), \
            /*animations_enabled*/ false, );";
      Check "assert_eq!(pet.current_frame_path(), \
            Some(PathBuf::from(\"frame-0.png\")));";
      Check "assert_eq!(pet.next_frame_delay(), None);" ]

(* ---- src/pets/asset_pack.rs ---- *)

(* src/pets/asset_pack.rs:182 *)
let write_test_pack () =
  scenario
    [ Setup "let assets_dir = pack_dir(codex_home).join(\"assets\");";
      Act "fs::create_dir_all(&assets_dir).unwrap();";
      Act "for pet in catalog::BUILTIN_PETS { let path = \
          assets_dir.join(pet.spritesheet_file); \
          catalog::write_test_spritesheet(&path); }" ]

(* src/pets/asset_pack.rs:197 *)
let builtin_pet_url_uses_public_cdn_path () =
  scenario
    [ Setup "let pet = catalog::builtin_pet(\"dewey\").unwrap();";
      Setup "let url = builtin_pet_url(pet).unwrap();";
      Check "assert_eq!( url, \
            \"https://persistent.oaistatic.com/codex/pets/v1/dewey-spritesheet-v4.webp\" \
            );" ]

(* src/pets/asset_pack.rs:209 *)
let oversized_download_chunk_is_rejected () =
  scenario
    [ Setup "let url = \"https://example.com/pet.webp\";";
      Setup "let mut bytes = Vec::new();";
      Act "append_download_chunk(&mut bytes, b\"1234\", /*max_bytes*/ 8, \
          url).unwrap();";
      Setup "let error = append_download_chunk(&mut bytes, b\"56789\", \
            /*max_bytes*/ 8, url) .expect_err(\"chunk should exceed the \
            download limit\");";
      Check "assert_eq!( error.to_string(), \"pet asset download from \
            https://example.com/pet.webp exceeded 8 bytes\" );";
      Check "assert_eq!(bytes, b\"1234\");" ]

(* src/pets/asset_pack.rs:225 *)
let write_test_pack_installs_all_builtins () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Act "write_test_pack(dir.path());";
      Act "for pet in catalog::BUILTIN_PETS { let path = \
          builtin_spritesheet_path(dir.path(), pet.spritesheet_file); \
          assert!(path.is_file()); \
          validate_cached_spritesheet(&path).unwrap(); }" ]

(* ---- src/pets/catalog.rs ---- *)

(* src/pets/catalog.rs:81 *)
let write_test_spritesheet () =
  scenario
    [ Act "static TEST_SPRITESHEET: LazyLock<Vec<u8>> = LazyLock::new(|| \
          { let image = image::RgbaImage::new(SPRITESHEET_WIDTH, \
          SPRITESHEET_HEIGHT); let mut bytes = Vec::new(); \
          image::DynamicImage::ImageRgba8(image) .write_to(&mut \
          Cursor::new(&mut bytes), image::Image...";
      Act "fs::write(path, TEST_SPRITESHEET.as_slice()).unwrap();" ]

(* src/pets/catalog.rs:82 *)
let test_spritesheet_static =
  "static TEST_SPRITESHEET: LazyLock<Vec<u8>> = LazyLock::new(|| \
      { let image = image::RgbaImage::new(SPRITESHEET_WIDTH, \
      SPRITESHEET_HEIGHT); let mut bytes = Vec::new(); \
      image::DynamicImage::ImageRgba8(image) .write_to(&mut \
      Cursor::new(&mut bytes), image::Image..."

(* ---- src/pets/frames.rs ---- *)

(* src/pets/frames.rs:83 *)
let prepare_png_frames_slices_spritesheet_without_external_command () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let spritesheet_path = dir.path().join(\"spritesheet.png\");";
      Setup "let spritesheet: ImageBuffer<Rgba<u8>, Vec<u8>> = \
            ImageBuffer::from_fn(2, 1, |x, _| { if x == 0 { Rgba([255, 0, \
            0, 255]) } else { Rgba([0, 255, 0, 255]) } });";
      Act "spritesheet.save(&spritesheet_path).unwrap();";
      Setup "let frames = prepare_png_frames( &Pet { id: \
            \"tiny\".to_string(), display_name: \"Tiny\".to_string(), \
            description: String::new(), spritesheet_path, frame_width: 1, \
            frame_height: 1, columns: 2, rows: 1, frame_count: 2, \
            animations: HashMap::new(), }, &dir.path()....";
      Check "assert_eq!(frames.len(), 2);";
      Check "assert!(frames[0].exists());";
      Check "assert!(frames[1].exists());" ]

let all_scenarios =
  [ profile_rejects_account_change_during_success_or_error_response ();
    report_controls_show_dates_and_update_time ();
    twelve_hour_metadata_keeps_utc_across_renderers ();
    tall_reports_use_available_height_and_wide_reports_put_details_beside_plot ();
    reports_keep_tabs_fixed_and_expose_data_on_small_screens ();
    keyboard_tabs_and_help_preserve_report_reading_position ();
    dashboard_navigation_scrolls_to_selected_card ();
    typed_usage_preserves_missing_counts_and_supplied_zero ();
    typed_message_records_keep_independent_daily_remainders ();
    analytics_sections_adapt_to_terminal_colors ();
    chat_selection_keeps_a_highlighted_trailing_blank_after_wrapping ();
    summary_modes_reflow_and_keep_selection_across_tabs ();
    partial_summary_keeps_missing_values_and_zero ();
    summary_loads_once_per_open_and_does_not_block_other_reports ();
    closing_summary_aborts_its_pending_profile ();
    summary_scroll_hints_follow_overflow_and_grouping_wraps ();
    consumer_roots_include_paginated_archived_descendants_and_keep_missing_usage ();
    seed_reports ();
    tokens_use_text_components_and_keep_daily_totals_across_groupings ();
    token_model_filter_retains_components_and_freshness ();
    model_totals_use_reported_total_and_missing_components_remain_unavailable ();
    explicit_zero_model_total_is_reported_without_components ();
    analytics_tools_reflow_and_keep_independent_days ();
    analytics_tools_handle_empty_days_and_independent_failures ();
    analytics_tool_names_preserve_acronyms_and_distinct_namespaces ();
    notification_labels_match_codex_app_vocabulary ();
    active_pet_tracks_keep_playing_but_ready_settles_into_idle ();
    animation_frame_uses_per_frame_duration ();
    reduced_motion_uses_stable_first_frame_and_schedules_no_follow_up ();
    write_test_pack ();
    builtin_pet_url_uses_public_cdn_path ();
    oversized_download_chunk_is_rejected ();
    write_test_pack_installs_all_builtins ();
    write_test_spritesheet ();
    prepare_png_frames_slices_spritesheet_without_external_command () ]

(* ---- executable semantic pins ---- *)
(* summary count grouping (u64 domain) and the pets
   catalog spritesheet geometry: 192x208 frames in an
   8x9 sheet, builtin lookup by id. *)
let analytics_recovery_summary_pets_catalog_pin =
  let module S = Codex_analytics_dashboard_summary_surface in
  let module P = Codex_pets_catalog_preview_protocol_surface in
  S.count_value None = "\226\128\148"
  && S.count_value (Some 0) = "0"
  && S.count_value (Some 1234567) = "1,234,567"
  && P.default_frame_width = 192 && P.default_frame_height = 208
  && P.spritesheet_width = 1536 && P.spritesheet_height = 1872
  && P.builtin_pet "no-such-pet" = None
  && List.length P.builtin_pets > 0
