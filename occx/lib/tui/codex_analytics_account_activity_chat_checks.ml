(* codex analytics account activity chat checks: body transcription.
   Upstream: analytics account-layout/plan, activity-chart palette/chart, chat-panel and chats tests
   at 52baeae (42 declarations), as ordered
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

(* ---- src/analytics/account_layout_tests.rs ---- *)

(* src/analytics/account_layout_tests.rs:10 *)
let account_layouts_show_reports_and_wrap_navigation () =
  scenario
    [ Act "for (kind, expected) in [ ( models::AccountKind::Consumer, \
          vec![ Section::Summary, Section::Usage, Section::Plan, \
          Section::Activity, Section::Plugins, Section::Skills, \
          Section::Chats, ], ), ( models::AccountKind::Enterprise, vec![ \
          Section::Summary, Section:..." ]

(* src/analytics/account_layout_tests.rs:52 *)
let changing_ranges_and_grouping_preserves_other_reports_and_focus () =
  scenario
    [ Setup "let server = test_support::server().await;";
      Setup "let (_home, _app_server, mut view) = \
            client::tests::connected_view(&server, \"plus\").await;";
      Act "test_support::settle(&mut view).await;";
      Act "view.section = Section::Usage;";
      Act "press(&mut view, KeyCode::Left);";
      Act "press(&mut view, KeyCode::Enter);";
      Act "press(&mut view, KeyCode::Char('r'));";
      Act "test_support::settle(&mut view).await;";
      Act "press(&mut view, KeyCode::Char('g'));";
      Act "test_support::settle(&mut view).await;";
      Check "assert_eq!( ( view.ranges, \
            view.sections.0.each_ref().map(|state| state.cursor), \
            view.sections[Section::Usage].detail, \
            view.sections[Section::Usage].group ), ([1, 0, 0], [28, 6, 6, \
            0, 6, 6, 6, 6], Some(28), 2) );";
      Setup "let context = ( view.ranges, \
            view.sections.0.each_ref().map(|state| state.cursor), \
            view.sections.0.each_ref().map(|state| state.detail), \
            view.sections.0.each_ref().map(|state| state.group), );";
      Act "screen(&mut view, /*width*/ 58, /*height*/ 25);";
      Check "assert_eq!( ( view.ranges, \
            view.sections.0.each_ref().map(|state| state.cursor), \
            view.sections.0.each_ref().map(|state| state.detail), \
            view.sections.0.each_ref().map(|state| state.group) ), context \
            );";
      Act "view.select_section(Section::Activity);";
      Act "press(&mut view, KeyCode::Char('r'));";
      Act "test_support::settle(&mut view).await;";
      Check "assert_eq!(view.ranges, [1, 1, 0]);";
      Check "assert_eq!( view.sections .0 .each_ref() .map(|state| \
            state.history.ready().map(|history| history.data.len())), \
            [Some(30), Some(7), None, None, Some(30), Some(7), None, None] \
            );";
      Setup "let server = test_support::server().await;";
      Setup "let (_business_home, _business_server, mut view) = \
            client::tests::connected_view(&server, \"business\").await;";
      Act "test_support::settle(&mut view).await;";
      Act "view.ranges = [1, 1, 0];";
      Act "view.load_report(Section::Usage);";
      Act "press(&mut view, KeyCode::Char('2'));";
      Act "press(&mut view, KeyCode::Char('r'));";
      Act "test_support::settle(&mut view).await;";
      Check "assert_eq!(view.ranges, [0, 1, 0]);";
      Check "assert_eq!( view.sections .0 .each_ref() .map(|state| \
            state.history.ready().map(|history| history.data.len())), \
            [Some(30), Some(7), Some(7), None, None, Some(7), None, None] \
            );" ]

(* src/analytics/account_layout_tests.rs:119 *)
let business_tokens_filter_models () =
  scenario
    [ Setup "let server = test_support::server().await;";
      Setup "let (_home, _app_server, mut view) = \
            client::tests::connected_view(&server, \"business\").await;";
      Act "test_support::settle(&mut view).await;";
      Act "view.end_date = fixture::END_DATE;";
      Act "fixture::seed_reports(&mut view);";
      Act "press(&mut view, KeyCode::Char('3'));";
      Setup "let all = screen(&mut view, /*width*/ 100, /*height*/ 30);";
      Check "assert!(all.contains(\"All models\") && all.contains(\"Cached \
            input\"));";
      Act "press(&mut view, KeyCode::Char('m'));";
      Act "test_support::settle(&mut view).await;";
      Check "assert_eq!( view.sections[Section::Usage] .history .ready() \
            .unwrap() .data .iter() .map(|day| day.total) .sum::<f64>(), \
            420.0 );";
      Act "fixture::seed_reports(&mut view);";
      Check "assert_eq!(view.token_model.as_deref(), Some(\"GPT-5.5\"));";
      Act "screen(&mut view, /*width*/ 100, /*height*/ 30);";
      Setup "let (_, target) = view .control_hits .iter() .find(|(control, \
            _)| *control == crate::analytics::controls::Control::Model) \
            .unwrap();";
      Act "view.handle_mouse(crossterm::event::MouseEvent { kind: \
          crossterm::event::MouseEventKind::Down(crossterm::event::MouseButton::Left), \
          column: target.x, row: target.y, modifiers: \
          KeyModifiers::NONE, });";
      Act "test_support::settle(&mut view).await;";
      Act "fixture::seed_reports(&mut view);";
      Check "assert_eq!(view.token_model, None);" ]

(* src/analytics/account_layout_tests.rs:161 *)
let account_pending_and_error_do_not_start_reports () =
  scenario
    [ Setup "let http = test_support::server().await;";
      Setup "let (login, _server, mut view) = \
            client::tests::connected_view(&http, \"plus\").await;";
      Act "login.send_modify(|auth| auth[\"authToken\"] = \
          serde_json::Value::Null);";
      Act "view.refresh();";
      Act "screen(&mut view, /*width*/ 80, /*height*/ 24);";
      Check "assert!( view.sections .0 .iter() .all(|state| \
            matches!(state.history, Load::Unavailable)) );";
      Act "test_support::settle(&mut view).await;";
      Snapshot "insta::assert_snapshot!(screen(&mut view, /*width*/ 80, \
               /*height*/ 10));";
      Check "assert!(http.received_requests().await.unwrap().is_empty());";
      Check "assert!( view.sections .0 .iter() .all(|state| \
            matches!(state.history, Load::Unavailable)) );" ]

(* src/analytics/account_layout_tests.rs:185 *)
let account_reports_request_only_eligible_endpoints_and_refresh () =
  scenario
    [ Act "for (plan, usage, activity) in [ ( \"plus\", \
          \"usage/daily-token-usage-breakdown\", \
          \"analytics/daily-workspace-usage-counts\", ), ( \"business\", \
          \"usage/daily-workspace-user-token-usage-breakdown\", \
          \"usage/daily-workspace-user-credit-usage\", ), ] { let server \
          = tes..." ]

(* src/analytics/account_layout_tests.rs:268 *)
let grouping_cycle_uses_current_server_capabilities () =
  scenario
    [ Setup "let server = test_support::server().await;";
      Setup "let (_home, _app_server, mut view) = \
            client::tests::connected_view(&server, \"plus\").await;";
      Act "view.section = Section::Usage;";
      Act "view.account = \
          Load::Ready(codex_protocol::account::PlanType::Plus);";
      Act "view.sections[Section::Usage].group = 3;";
      Act "view.start_reports();";
      Act "test_support::settle(&mut view).await;";
      Check "assert_eq!( (view.group_options(), \
            view.sections[Section::Usage].group), (&[0, 2][..], 0) );";
      Act "press(&mut view, KeyCode::Char('g'));";
      Check "assert_eq!(view.sections[Section::Usage].group, 2);";
      Act "press(&mut view, KeyCode::Char('g'));";
      Check "assert_eq!(view.sections[Section::Usage].group, 0);" ]

(* src/analytics/account_layout_tests.rs:287 *)
let ungrouped_sections_preserve_configured_g_jump_top () =
  scenario
    [ Setup "let mut config = TuiKeymap::default();";
      Act "config.list.jump_top = \
          Some(KeybindingsSpec::One(KeybindingSpec(\"g\".into())));";
      Setup "let keymap = \
            RuntimeKeymap::from_config(&config).expect(\"valid list \
            keymap\");";
      Setup "let mut view = fixture::view(models::AccountKind::Enterprise);";
      Act "view.keymap = keymap.list.clone();";
      Act "for section in [ Section::Chats, Section::Plugins, \
          Section::Skills, Section::Credits, ] { view.section = section; \
          press(&mut view, KeyCode::End); \
          assert!(view.sections[section].cursor > 0, \"{section:?}\"); \
          press(&mut view, KeyCode::Char('g')); assert_eq!(vie..." ]

(* src/analytics/account_layout_tests.rs:308 *)
let business_chats_display_only_supplied_dollars () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Enterprise);";
      Setup "let chats = match &mut view.chats { Load::Ready(chats) => \
            chats, _ => panic!(\"fixture chats\"), };";
      Act "for chat in &mut chats.rows { if let Some(usage) = &mut \
          chat.usage { usage.estimated_usage_usd_micros = None; } }";
      Act "press(&mut view, KeyCode::Char('6'));";
      Check "assert!(!screen(&mut view, /*width*/ 100, /*height*/ \
            30).contains(\"Est. $ spent\"));";
      Act "if let Load::Ready(chats) = &mut view.chats { chats.rows[0] \
          .usage .as_mut() .unwrap() .estimated_usage_usd_micros = \
          Some(123_450_000); }";
      Setup "let dollars = screen(&mut view, /*width*/ 100, /*height*/ 30);";
      Check "assert!(dollars.contains(\"$123.45\") && \
            dollars.contains(\"Est. $ spent\"));";
      Check "assert!(screen(&mut view, /*width*/ 42, /*height*/ \
            30).contains(\"$123.45\"));" ]

(* src/analytics/account_layout_tests.rs:334 *)
let unsupported_workspace_plans_hide_top_chats_and_skip_loading () =
  scenario
    [ Act "assert_top_chats_unavailable(&[ \"team\", \
          \"self_serve_business_prolite\", \
          \"self_serve_business_usage_based\", \"enterprise\", \
          \"ent26\", ]) .await;" ]

(* src/analytics/account_layout_tests.rs:346 *)
let education_plans_hide_top_chats_and_skip_loading () =
  scenario
    [ Act "assert_top_chats_unavailable(&[\"edu\", \"edu_plus\", \
          \"edu_pro\"]).await;" ]

(* src/analytics/account_layout_tests.rs:350 *)
let assert_top_chats_unavailable () =
  scenario
    [ Act "for &plan in plans { let server = \
          test_support::server().await; let (_home, _app_server, mut \
          view) = client::tests::connected_view(&server, plan).await; \
          test_support::settle(&mut view).await; assert_eq!( \
          view.visible_sections(), &[ Section::Summary, Section..." ]

(* src/analytics/account_layout_tests.rs:374 *)
let supported_workspace_plans_enable_top_chats () =
  scenario
    [ Act "for plan in [ \"business\", \"enterprise_cbp_usage_based\", \
          \"enterprise_cbp_automation\", ] { let server = \
          test_support::server().await; let (_home, _app_server, mut \
          view) = client::tests::connected_view(&server, plan).await; \
          test_support::settle(&mut view).awai..." ]

(* src/analytics/account_layout_tests.rs:390 *)
let unknown_plan_keeps_summary_available_without_billing_reports () =
  scenario
    [ Setup "let server = test_support::server().await;";
      Act "wiremock::Mock::given(wiremock::matchers::method(\"GET\")) \
          .and(wiremock::matchers::path(\"/backend-api/wham/profiles/me\")) \
          .respond_with( wiremock::ResponseTemplate::new(/*s*/ 200) \
          .set_body_json(serde_json::json!({\"stats\":{\"lifetime_tokens\":12345}})), \
          ) .exp...";
      Setup "let (_home, _app_server, mut view) = \
            client::tests::connected_view(&server, \"future-plan\").await;";
      Act "test_support::settle(&mut view).await;";
      Check "assert_eq!(view.visible_sections(), &[Section::Summary]);";
      Check "assert_eq!( \
            view.profile.ready().unwrap().stats.tokens.lifetime_tokens, \
            Some(12345) );";
      Check "assert!( view.sections .0 .iter() .all(|section| \
            matches!(section.history, Load::Unavailable)) );";
      Setup "let paths = server .received_requests() .await .unwrap() \
            .into_iter() .filter(|request| \
            request.url.path().starts_with(\"/backend-api/wham/\")) \
            .map(|request| request.url.path().to_owned()) \
            .collect::<Vec<_>>();";
      Check "assert_eq!(paths, [\"/backend-api/wham/profiles/me\"]);" ]

(* src/analytics/account_layout_tests.rs:427 *)
let navigation_keeps_its_row_when_sections_change () =
  scenario
    [ Act "for width in [64, 120] { let mut view = \
          fixture::view(models::AccountKind::Consumer); let mut \
          positions = Vec::new(); for section in [ Section::Summary, \
          Section::Usage, Section::Chats, Section::Summary, ] { \
          view.section = section; let rendered = screen(&mut..." ]

(* src/analytics/account_layout_tests.rs:452 *)
let taller_report_reveals_more_legend_rows_and_keeps_timestamp_in_controls () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "view.section = Section::Usage;";
      Setup "let mut history = fixture::history(/*report*/ 0, /*range*/ 0, \
            /*group*/ 1);";
      Act "history.updated_at = Some(1_788_364_800);";
      Act "for day in &mut history.data { day.values = (0..10) \
          .map(|index| models::AccountAnalyticsValue { key: \
          format!(\"feature-{index}\"), label: format!(\"Feature {}\", \
          index + 1), value: day.total / 10.0, }) .collect(); }";
      Act "view.sections[Section::Usage].history = \
          data::Load::Ready(history);";
      Setup "let short = screen(&mut view, /*width*/ 120, /*height*/ 30);";
      Setup "let tall = screen(&mut view, /*width*/ 120, /*height*/ 60);";
      Check "assert!( tall.lines().filter(|line| \
            line.contains('●')).count() > short.lines().filter(|line| \
            line.contains('●')).count() );";
      Check "assert!( tall.lines() .take(usize::from(view.body_area.y)) \
            .any(|line| line.contains(\"Updated\")) );";
      Act "for width in [24, 40, 64] { let narrow = screen(&mut view, \
          width, /*height*/ 60); assert!(narrow.lines().nth(/*n*/ \
          3).unwrap().contains(\"7d/30d\")); }" ]

(* ---- src/analytics/account_plan_tests.rs ---- *)

(* src/analytics/account_plan_tests.rs:15 *)
let refresh_uses_server_plan_and_routes_with_unchanged_credentials () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Setup "let (server_login, client) = live(&server, \"team\").await;";
      Act "for endpoint in [ \
          \"/backend-api/wham/usage/daily-workspace-user-token-usage-breakdown\", \
          \"/backend-api/wham/usage/daily-workspace-user-credit-usage\", \
          ] { Mock::given(method(\"GET\")) .and(path(endpoint)) \
          .and(header(\"chatgpt-account-id\", \"account-a\")) \
          .respond...";
      Setup "let first = client .history(Report::Credits, /*days*/ 7, \
            Grouping::Surface) .await .unwrap();";
      Check "assert_eq!(client.session().await.unwrap().kind, \
            AccountKind::Business);";
      Check "assert_eq!( client .history(Report::Credits, /*days*/ 7, \
            Grouping::Surface) .await .unwrap(), first );";
      Act "server_login .status .send_modify(|auth| auth[\"plan\"] = \
          json!(\"enterprise\"));";
      Setup "let refreshed = Live::new(client.server.clone(), \
            client.http.clone(), client.end_date);";
      Act "refreshed .history(Report::Credits, /*days*/ 7, \
          Grouping::Surface) .await .unwrap();";
      Check "assert_eq!( refreshed.session().await.unwrap().kind, \
            AccountKind::Enterprise );";
      Act "server.verify().await;" ]

(* src/analytics/account_plan_tests.rs:61 *)
let failed_plan_discovery_can_retry_without_using_token_plan () =
  scenario
    [ Act "for plan in [json!(null), json!(42)] { let server = \
          MockServer::start().await; let (login, client) = live(&server, \
          \"plus\").await; login.status.send_modify(|auth| \
          auth[\"plan\"] = plan); assert_eq!( \
          client.session().await.err().unwrap(), \"Couldn't load \
          account..." ]

(* ---- src/analytics/activity_chart/palette_tests.rs ---- *)

(* src/analytics/activity_chart/palette_tests.rs:7 *)
let current_palette_uses_effective_terminal_color_level () =
  scenario
    [ Setup "let theme = \
            crate::render::highlight::resolve_theme_by_name(\"ada\", \
            /*codex_home*/ None).unwrap();";
      Act "crate::render::highlight::set_syntax_theme(theme);";
      Snapshot "crate::terminal_palette::with_test_default_colors( \
               crate::terminal_probe::DefaultColors { fg: (240, 240, 240), \
               bg: (0, 0, 0), }, || { let palette = \
               TokenActivityPalette::current(); assert!(palette.uses_color); \
               let legend = (0..5) .map(|level| { format!( \"{}..." ]

(* src/analytics/activity_chart/palette_tests.rs:35 *)
let truecolor_palette_blends_theme_accent_against_dark_background () =
  scenario
    [ Setup "let default_fg = Some((240, 240, 240));";
      Setup "let default_bg = Some((0, 0, 0));";
      Setup "let active_style = Style::default().fg(rgb_color((100, 200, \
            50))).bold();";
      Setup "let palette = TokenActivityPalette::from_parts( default_fg, \
            default_bg, StdoutColorLevel::TrueColor, active_style, );";
      Check "assert_eq!( palette.for_level(/*level*/ 0).fg, \
            Some(rgb_color((33, 33, 33))) );";
      Check "assert_eq!( palette.for_level(/*level*/ 1).fg, \
            Some(rgb_color((22, 44, 11))) );";
      Check "assert_eq!( palette.for_level(/*level*/ 4).fg, \
            Some(rgb_color((100, 200, 50))) );";
      Check "assert_eq!( palette.for_bar_level(/*level*/ 4).fg, \
            Some(rgb_color((78, 156, 39))) );";
      Check "assert!(palette.uses_color);" ]

(* src/analytics/activity_chart/palette_tests.rs:66 *)
let truecolor_palette_blends_empty_cell_for_light_background () =
  scenario
    [ Setup "let default_fg = Some((0, 0, 0));";
      Setup "let default_bg = Some((255, 255, 255));";
      Setup "let active_style = Style::default().fg(rgb_color((0, 95, \
            135))).bold();";
      Setup "let palette = TokenActivityPalette::from_parts( default_fg, \
            default_bg, StdoutColorLevel::TrueColor, active_style, );";
      Check "assert_eq!( palette.for_level(/*level*/ 0).fg, \
            Some(rgb_color((209, 209, 209))) );";
      Check "assert_eq!( palette.for_level(/*level*/ 4).fg, \
            Some(rgb_color((0, 95, 135))) );";
      Check "assert!(palette.uses_color);" ]

(* src/analytics/activity_chart/palette_tests.rs:89 *)
let ansi16_palette_uses_theme_accent_without_green_fallback () =
  scenario
    [ Setup "let default_fg = Some((240, 240, 240));";
      Setup "let default_bg = Some((0, 0, 0));";
      Setup "let active_style = Style::default().fg(Color::Magenta).bold();";
      Setup "let palette = TokenActivityPalette::from_parts( default_fg, \
            default_bg, StdoutColorLevel::Ansi16, active_style, );";
      Check "assert_eq!(palette.for_level(/*level*/ 0), \
            Style::default().dim());";
      Check "assert_eq!(palette.for_level(/*level*/ 1), active_style);";
      Check "assert_eq!(palette.for_bar_level(/*level*/ 4), active_style);";
      Check "assert!(!palette.uses_color);" ]

(* src/analytics/activity_chart/palette_tests.rs:107 *)
let non_rgb_theme_accent_remains_active_fallback () =
  scenario
    [ Setup "let default_fg = Some((240, 240, 240));";
      Setup "let default_bg = Some((0, 0, 0));";
      Setup "let active_style = Style::default().fg(Color::Cyan).bold();";
      Setup "let palette = TokenActivityPalette::from_parts( default_fg, \
            default_bg, StdoutColorLevel::TrueColor, active_style, );";
      Check "assert_eq!(palette.for_level(/*level*/ 1), active_style);";
      Check "assert!( palette .for_level(/*level*/ 1) .add_modifier \
            .contains(Modifier::BOLD) );";
      Check "assert!(!palette.uses_color);" ]

(* src/analytics/activity_chart/palette_tests.rs:129 *)
let missing_terminal_colors_use_theme_accent_fallback () =
  scenario
    [ Setup "let default_fg = None;";
      Setup "let default_bg = Some((0, 0, 0));";
      Setup "let active_style = Style::default().fg(Color::Blue).bold();";
      Setup "let palette = TokenActivityPalette::from_parts( default_fg, \
            default_bg, StdoutColorLevel::TrueColor, active_style, );";
      Check "assert_eq!(palette.for_level(/*level*/ 0), \
            Style::default().dim());";
      Check "assert_eq!(palette.for_level(/*level*/ 4), active_style);";
      Check "assert!(!palette.uses_color);" ]

(* ---- src/analytics/activity_chart_tests.rs ---- *)

(* src/analytics/activity_chart_tests.rs:7 *)
let graph_width () =
  scenario
    [ Act "if width == u16::MAX { return width; }";
      Act "(CHART_LEFT_WIDTH + shown_columns(width) * 2 - 1) as u16" ]

(* src/analytics/activity_chart_tests.rs:15 *)
let duplicate_dates_sum_and_negative_values_clamp () =
  scenario
    [ Setup "let today = NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ \
            5, /*day*/ 29).expect(\"valid date\");";
      Setup "let buckets = vec![ AccountTokenUsageDailyBucket { start_date: \
            \"2026-05-29\".to_string(), tokens: 10, }, \
            AccountTokenUsageDailyBucket { start_date: \
            \"2026-05-29\".to_string(), tokens: 5, }, \
            AccountTokenUsageDailyBucket { start_date: \
            \"2026-05-28\".to_string(), t...";
      Setup "let values = daily_values(&buckets, today);";
      Check "assert_eq!(values.iter().sum::<i64>(), 15);" ]

(* src/analytics/activity_chart_tests.rs:39 *)
let bar_levels_fill_from_bottom () =
  scenario
    [ Setup "let levels = bar_levels(&[0, 10]);";
      Check "assert_eq!(&levels[..DAY_COUNT], &[0; DAY_COUNT]);";
      Check "assert_eq!(&levels[DAY_COUNT..], &[4; DAY_COUNT]);" ]

(* src/analytics/activity_chart_tests.rs:47 *)
let token_activity_view_aliases_parse () =
  scenario
    [ Check "assert_eq!(TokenActivityView::parse(\"\"), \
            Some(TokenActivityView::Daily));";
      Check "assert_eq!( TokenActivityView::parse(\"day\"), \
            Some(TokenActivityView::Daily) );";
      Check "assert_eq!( TokenActivityView::parse(\"week\"), \
            Some(TokenActivityView::Weekly) );";
      Check "assert_eq!( TokenActivityView::parse(\"cumulative\"), \
            Some(TokenActivityView::Cumulative) );";
      Check "assert_eq!(TokenActivityView::parse(\"year\"), None);" ]

(* src/analytics/activity_chart_tests.rs:65 *)
let daily_graph_snapshot_uses_distinct_empty_and_active_cells () =
  scenario
    [ Setup "let today = NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ \
            5, /*day*/ 29).expect(\"valid date\");";
      Setup "let buckets = vec![ AccountTokenUsageDailyBucket { start_date: \
            \"2026-05-25\".to_string(), tokens: 1, }, \
            AccountTokenUsageDailyBucket { start_date: \
            \"2026-05-29\".to_string(), tokens: 4, }, ];";
      Setup "let rendered = chart_lines(TokenActivityView::Daily, &buckets, \
            today, /*width*/ 22) .into_iter() .map(|line| \
            line.to_string().trim_end().to_string()) .collect::<Vec<_>>() \
            .join(\"\\n\");";
      Snapshot "assert_snapshot!(rendered, @r\" Apr May Su □ □ □ □ □ □ □ □ □ \
               Mo □ □ □ □ □ □ □ □ ■ Tu □ □ □ □ □ □ □ □ □ We □ □ □ □ □ □ □ □ □ \
               Th □ □ □ □ □ □ □ □ □ Fr □ □ □ □ □ □ □ □ ■ Sa □ □ □ □ □ □ □ □ \
               Less □ ■ ■ ■ ■ More \");" ]

(* src/analytics/activity_chart_tests.rs:100 *)
let daily_graph_snapshot_stays_left_aligned_in_wide_terminal () =
  scenario
    [ Check "assert_eq!(graph_width(/*width*/ 160), 107);";
      Check "assert_eq!(graph_width(/*width*/ u16::MAX), u16::MAX);";
      Setup "let today = NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ \
            5, /*day*/ 29).expect(\"valid date\");";
      Setup "let lines = chart_lines(TokenActivityView::Daily, &[], today, \
            /*width*/ 160);";
      Setup "let rendered = [&lines[0], &lines[1], \
            lines.last().expect(\"legend line\")] .into_iter() .map(|line| \
            line.to_string().trim_end().to_string()) .collect::<Vec<_>>() \
            .join(\"\\n\");";
      Snapshot "assert_snapshot!(rendered, @\" Jun Jul Aug Sep Oct Nov Dec Jan \
               Feb Mar Apr May Su □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ \
               □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ □ \
               Less □ ■ ■ ■ ■ More \");" ]

(* src/analytics/activity_chart_tests.rs:121 *)
let weekly_graph_snapshot_renders_bar_chart_and_caption () =
  scenario
    [ Setup "let today = NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ \
            5, /*day*/ 29).expect(\"valid date\");";
      Setup "let buckets = vec![ AccountTokenUsageDailyBucket { start_date: \
            \"2026-05-11\".to_string(), tokens: 3, }, \
            AccountTokenUsageDailyBucket { start_date: \
            \"2026-05-18\".to_string(), tokens: 6, }, \
            AccountTokenUsageDailyBucket { start_date: \
            \"2026-05-25\".to_string(), to...";
      Setup "let rendered = chart_lines( TokenActivityView::Weekly, \
            &buckets, today, /*width*/ 22, ) .into_iter() .map(|line| \
            line.to_string().trim_end().to_string()) .collect::<Vec<_>>() \
            .join(\"\\n\");";
      Snapshot "assert_snapshot!(rendered, @\" Apr May max █ █ █ █ █ █ █ █ █ █ \
               █ █ 0 █ █ █ Each column = 1 week · tallest 9 \");" ]

(* src/analytics/activity_chart_tests.rs:165 *)
let cumulative_graph_snapshot_renders_running_total_bar_chart_and_caption () =
  scenario
    [ Setup "let today = NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ \
            5, /*day*/ 29).expect(\"valid date\");";
      Setup "let buckets = vec![ AccountTokenUsageDailyBucket { start_date: \
            \"2026-05-11\".to_string(), tokens: 3, }, \
            AccountTokenUsageDailyBucket { start_date: \
            \"2026-05-18\".to_string(), tokens: 6, }, \
            AccountTokenUsageDailyBucket { start_date: \
            \"2026-05-25\".to_string(), to...";
      Setup "let rendered = chart_lines( TokenActivityView::Cumulative, \
            &buckets, today, /*width*/ 22, ) .into_iter() .map(|line| \
            line.to_string().trim_end().to_string()) .collect::<Vec<_>>() \
            .join(\"\\n\");";
      Snapshot "assert_snapshot!(rendered, @\" Apr May max █ █ █ █ █ █ █ █ █ █ \
               0 █ █ █ Running total · top 18 \");" ]

(* src/analytics/activity_chart_tests.rs:209 *)
let year_window_ignores_other_dates_and_saturates_extreme_totals () =
  scenario
    [ Setup "let today: NaiveDate = \"2026-09-09\".parse().unwrap();";
      Setup "let buckets = [ (\"2025-01-01\", 100), (\"2026-09-10\", 100), \
            (\"invalid\", 100), (\"2026-09-08\", i64::MAX), \
            (\"2026-09-08\", i64::MAX), (\"2026-09-09\", i64::MAX), ] \
            .map(|(date, tokens)| AccountTokenUsageDailyBucket { \
            start_date: date.into(), tokens, });";
      Setup "let values = daily_values(&buckets, today);";
      Setup "let mut expected = vec![0; CELL_COUNT];";
      Setup "let index = (today - chart_start(today)).num_days() as usize;";
      Act "expected[index - 1] = i64::MAX;";
      Act "expected[index] = i64::MAX;";
      Check "assert_eq!(values, expected);";
      Act "for view in [ TokenActivityView::Daily, \
          TokenActivityView::Weekly, TokenActivityView::Cumulative, ] { \
          let levels = levels_for_view(&values, view); \
          assert!(levels.iter().all(|level| *level <= 4)); \
          assert!(levels.contains(&4)); assert!(!chart_lines(view, \
          &buc..." ]

(* ---- src/analytics/chat_panel_tests.rs ---- *)

(* src/analytics/chat_panel_tests.rs:7 *)
let chats_range_controls_and_visible_rows () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Enterprise);";
      Setup "let mut chats = fixture::chats();";
      Setup "let usage = chats.rows[0].usage.clone();";
      Act "chats.rows = (1..=30) .map(|index| chats::Chat { title: \
          format!(\"Chat {index:02}\"), usage: usage.clone(), }) \
          .collect();";
      Act "view.chats = Load::Ready(chats);";
      Act "press(&mut view, KeyCode::Char('6'));";
      Setup "let before = ( view.ranges, \
            view.sections.0.each_ref().map(|state| state.cursor), \
            view.sections.0.each_ref().map(|state| state.detail), );";
      Act "press(&mut view, KeyCode::Char('r'));";
      Check "assert_eq!( ( view.ranges, \
            view.sections.0.each_ref().map(|state| state.cursor), \
            view.sections.0.each_ref().map(|state| state.detail) ), before \
            );";
      Act "for key in [KeyCode::Home, KeyCode::End, KeyCode::Enter] { \
          press(&mut view, key); let output = screen(&mut view, \
          /*width*/ 110, /*height*/ 24); \
          assert!(!output.contains(\"7d\") && !output.contains(\"r \
          7/30d\")); let visible = (1..=30) .filter(|index| \
          output.con...";
      Act "press(&mut view, KeyCode::Char('r'));";
      Check "assert_eq!(view.ranges, [0; 3]);";
      Act "press(&mut view, KeyCode::Char('2'));";
      Act "press(&mut view, KeyCode::Char('r'));";
      Check "assert_eq!(view.ranges[view.range_group(Section::Credits) as \
            usize], 1);";
      Check "assert!(screen(&mut view, /*width*/ 110, /*height*/ \
            24).contains(\"r 7d/30d\"));" ]

(* src/analytics/chat_panel_tests.rs:55 *)
let chats_breakdown_ranks_nonzero_groups_and_reflows () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Enterprise);";
      Setup "let mut chats = fixture::chats();";
      Setup "let usage = chats.rows[0].usage.as_mut().unwrap();";
      Setup "let seed = usage.groups[0].clone();";
      Act "usage.groups = [ (\"Zero model\", 0), (\"Small model\", \
          215_610_920), (\"Top model\", 19_134_430_635), (\"Refund \
          model\", -4), ] .map( |(model, credits)| \
          codex_backend_client::ThreadUsageBreakdownGroup { model: \
          Some(model.into()), speed: (credits != 19_134_430_635)...";
      Act "usage.estimated_usage_credits_micros = usage .groups .iter() \
          .map(|group| group.estimated_usage_credits_micros) .sum();";
      Act "view.chats = Load::Ready(chats);";
      Act "press(&mut view, KeyCode::Char('6'));";
      Act "press(&mut view, KeyCode::Enter);";
      Setup "let mut screens = Vec::new();";
      Act "for width in [110, 58] { view.follow_selection = true; let \
          output = screen(&mut view, width, /*height*/ 32); \
          assert!(output.find(\"Top model\").unwrap() < \
          output.find(\"Small model\").unwrap()); \
          assert!(output.find(\"Small model\").unwrap() < \
          output.find(\"Refund ...";
      Act "press(&mut view, KeyCode::Char('a'));";
      Setup "let expanded = screen(&mut view, /*width*/ 110, /*height*/ \
            32);";
      Check "assert!(expanded.contains(\"Zero model\") && \
            expanded.contains(\"a hide zeros\"));";
      Act "screens.push(expanded);";
      Act "press(&mut view, KeyCode::Char('a'));";
      Check "assert!(!view.show_zero_credit_groups);";
      Setup "let wide = view.chat_lines(/*width*/ 220).0;";
      Check "// The content stays within 96 columns, plus one highlighted \
            trailing blank. assert!(wide.iter().all(|line| line.width() <= \
            97));";
      Snapshot "insta::assert_snapshot!(screens.join(\"\\n\"));" ]

(* src/analytics/chat_panel_tests.rs:109 *)
let chats_long_title_keeps_detail_indent_and_counts_missing_estimates () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Enterprise);";
      Setup "let mut chats = fixture::chats();";
      Act "chats.rows[0].title = \"Create a comprehensive list of areas \
          to investigate across the runtime and describe how each area \
          affects performance in a long conversation\".into();";
      Act "chats.rows[1].usage = None;";
      Act "chats.rows[2].usage = None;";
      Act "view.chats = Load::Ready(chats);";
      Act "press(&mut view, KeyCode::Char('6'));";
      Act "press(&mut view, KeyCode::Enter);";
      Setup "let output = screen(&mut view, /*width*/ 110, /*height*/ 30);";
      Check "assert!(output.contains(\"2 chat estimates unavailable\"));";
      Snapshot "insta::assert_snapshot!(output);" ]

(* src/analytics/chat_panel_tests.rs:124 *)
let unavailable_chats_do_not_open_invisible_details () =
  scenario
    [ Act "for key in [KeyCode::Enter, KeyCode::Right] { for state in \
          0..5 { let mut view = \
          fixture::view(models::AccountKind::Enterprise); view.section = \
          Section::Chats; view.chats = match state { 0 => \
          Load::Unavailable, 1 => Load::Error(\"Temporary \
          failure\".into()), ..." ]

(* src/analytics/chat_panel_tests.rs:150 *)
let unavailable_chat_titles_are_hidden_in_panel_and_overview () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Enterprise);";
      Act "view.section = Section::Chats;";
      Act "view.chats = Load::Ready(chats::Chats { rows: vec![chats::Chat \
          { title: \"Another workspace's private title\".into(), usage: \
          None, }], });";
      Act "view.follow_selection = true;";
      Setup "let output = screen(&mut view, /*width*/ 110, /*height*/ 28);";
      Check "assert!(!output.contains(\"Another workspace's private \
            title\"));";
      Check "assert!(output.contains(\"Chat usage unavailable\"));" ]

(* src/analytics/chat_panel_tests.rs:167 *)
let moving_chat_selection_collapses_details_before_they_leave_the_viewport () =
  scenario
    [ Act "for (start, key) in [ (0, KeyCode::Down), (1, KeyCode::Up), \
          (0, KeyCode::End), (2, KeyCode::Home), ] { let mut view = \
          fixture::view(models::AccountKind::Enterprise); view.section = \
          Section::Chats; view.sections[Section::Chats].cursor = start; \
          press(&mut vie..." ]

(* src/analytics/chat_panel_tests.rs:187 *)
let chat_help_and_zero_credit_action_follow_account_and_detail_state () =
  scenario
    [ Act "for kind in [models::AccountKind::Consumer, \
          models::AccountKind::Business] { let mut view = \
          fixture::view(kind); fixture::seed_reports(&mut view); \
          view.section = Section::Chats; \
          view.sections[Section::Chats].detail = Some(0); let help = \
          view .help_lines(/*w..." ]

(* ---- src/analytics/chats_tests.rs ---- *)

(* src/analytics/chats_tests.rs:14 *)
let incomplete_chat_batches_retain_available_estimates_without_inventing_zeroes () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Setup "let (_home, live) = live(&server, \
            \"enterprise_cbp_usage_based\").await;";
      Act "Mock::given(method(\"POST\")).and(path(\"/backend-api/wham/usage/thread_usage/query\")) \
          .respond_with(|request: &wiremock::Request| { let body: \
          serde_json::Value = request.body_json().unwrap(); let ids = \
          body[\"thread_ids\"].as_array().unwrap(); if ids.len() > 1 ...";
      Setup "let session = live.session().await.unwrap();";
      Check "assert_eq!( estimates(session, &[\"available\", \
            \"incomplete\", \"missing\"]) .await .unwrap(), \
            vec![ThreadUsage { thread_id: \"available\".into(), \
            estimated_usage_credits_micros: 1250000, \
            estimated_usage_usd_micros: None, native_usage_usd_micros: \
            None, groups: Vec..." ]

(* src/analytics/chats_tests.rs:46 *)
let indexed_chat_listing_restarts_on_database_error_and_keeps_estimate_budget () =
  scenario
    [ Act "use codex_app_server_client::RemoteAppServerClient;";
      Act "use codex_app_server_client::RemoteAppServerConnectArgs;";
      Act "use codex_app_server_client::RemoteAppServerEndpoint;";
      Act "use futures::SinkExt;";
      Act "use futures::StreamExt;";
      Act "use tokio_tungstenite::tungstenite::Message;";
      Setup "let server = MockServer::start().await;";
      Setup "let (_home, live) = live(&server, \
            \"enterprise_cbp_usage_based\").await;";
      Setup "let listener = \
            tokio::net::TcpListener::bind(\"127.0.0.1:0\").await.unwrap();";
      Setup "let websocket_url = format!(\"ws://{}\", \
            listener.local_addr().unwrap());";
      Setup "let rpc = tokio::spawn(async move { let (stream, _) = \
            listener.accept().await.unwrap(); let mut socket = \
            tokio_tungstenite::accept_async(stream).await.unwrap(); let \
            mut pages = Vec::new(); while let \
            Some(Ok(Message::Text(text))) = socket.next().await { let ...";
      Setup "let remote = \
            RemoteAppServerClient::connect(RemoteAppServerConnectArgs { \
            required_human_approval: true, endpoint: \
            RemoteAppServerEndpoint::WebSocket { websocket_url, \
            auth_token: None, }, client_name: \"analytics-test\".into(), \
            client_version: \"test\".into(), e...";
      Check "Mock::given(method(\"POST\")).and(path(\"/backend-api/wham/usage/thread_usage/query\")) \
            .respond_with(|request: &wiremock::Request| { let body: \
            serde_json::Value = request.body_json().unwrap(); let ids = \
            body[\"thread_ids\"].as_array().unwrap(); assert!(ids.len()...";
      Setup "let chats = read( \
            AppServerRequestHandle::Remote(remote.request_handle()), \
            Arc::new(live), ) .await .unwrap() .unwrap();";
      Check "assert!(chats.rows.iter().all(|chat| chat.title != \"Chat \
            101\"));";
      Check "assert_eq!( ( chats.rows.len(), chats.rows[0].title.as_str(), \
            chats.rows.last().unwrap().title.as_str(), \
            chats.rows.last().unwrap().usage.clone() ), (101, \"Chat \
            100\", \"Chat 35\", None) );";
      Check "assert_eq!( rpc.await.unwrap(), vec![ json!([null, 100, true, \
            []]), json!([\"next\", 100, true, []]), json!([null, 100, \
            false, []]), json!([\"next\", 100, false, []]) ] );" ]

(* src/analytics/chats_tests.rs:188 *)
let unavailable_chat_batches_bound_requests_during_an_outage () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Setup "let (_home, live) = live(&server, \
            \"enterprise_cbp_usage_based\").await;";
      Act "Mock::given(method(\"POST\")) \
          .respond_with(ResponseTemplate::new(/*s*/ 503)) .expect(/*r*/ \
          15) .mount(&server) .await;";
      Setup "let ids = (0..100).map(|i| \
            format!(\"chat-{i}\")).collect::<Vec<_>>();";
      Setup "let ids = ids.iter().map(String::as_str).collect::<Vec<_>>();";
      Check "assert_eq!( estimates(live.session().await.unwrap(), &ids) \
            .await .unwrap(), Vec::<ThreadUsage>::new() );" ]

let all_scenarios =
  [ account_layouts_show_reports_and_wrap_navigation ();
    changing_ranges_and_grouping_preserves_other_reports_and_focus ();
    business_tokens_filter_models ();
    account_pending_and_error_do_not_start_reports ();
    account_reports_request_only_eligible_endpoints_and_refresh ();
    grouping_cycle_uses_current_server_capabilities ();
    ungrouped_sections_preserve_configured_g_jump_top ();
    business_chats_display_only_supplied_dollars ();
    unsupported_workspace_plans_hide_top_chats_and_skip_loading ();
    education_plans_hide_top_chats_and_skip_loading ();
    assert_top_chats_unavailable ();
    supported_workspace_plans_enable_top_chats ();
    unknown_plan_keeps_summary_available_without_billing_reports ();
    navigation_keeps_its_row_when_sections_change ();
    taller_report_reveals_more_legend_rows_and_keeps_timestamp_in_controls ();
    refresh_uses_server_plan_and_routes_with_unchanged_credentials ();
    failed_plan_discovery_can_retry_without_using_token_plan ();
    current_palette_uses_effective_terminal_color_level ();
    truecolor_palette_blends_theme_accent_against_dark_background ();
    truecolor_palette_blends_empty_cell_for_light_background ();
    ansi16_palette_uses_theme_accent_without_green_fallback ();
    non_rgb_theme_accent_remains_active_fallback ();
    missing_terminal_colors_use_theme_accent_fallback ();
    graph_width ();
    duplicate_dates_sum_and_negative_values_clamp ();
    bar_levels_fill_from_bottom ();
    token_activity_view_aliases_parse ();
    daily_graph_snapshot_uses_distinct_empty_and_active_cells ();
    daily_graph_snapshot_stays_left_aligned_in_wide_terminal ();
    weekly_graph_snapshot_renders_bar_chart_and_caption ();
    cumulative_graph_snapshot_renders_running_total_bar_chart_and_caption ();
    year_window_ignores_other_dates_and_saturates_extreme_totals ();
    chats_range_controls_and_visible_rows ();
    chats_breakdown_ranks_nonzero_groups_and_reflows ();
    chats_long_title_keeps_detail_indent_and_counts_missing_estimates ();
    unavailable_chats_do_not_open_invisible_details ();
    unavailable_chat_titles_are_hidden_in_panel_and_overview ();
    moving_chat_selection_collapses_details_before_they_leave_the_viewport ();
    chat_help_and_zero_credit_action_follow_account_and_detail_state ();
    incomplete_chat_batches_retain_available_estimates_without_inventing_zeroes ();
    indexed_chat_listing_restarts_on_database_error_and_keeps_estimate_budget ();
    unavailable_chat_batches_bound_requests_during_an_outage () ]

(* ---- executable semantic pins ---- *)
(* activity chart geometry and label normalization:
   52x7 cells, shown columns reserve the 4-wide axis, and
   only a leading work_ prefix is stripped. *)
let analytics_account_activity_chat_pin =
  let module A = Codex_analytics_agent_panels in
  A.activity_cell_count = 364
  && A.weekday_labels = [ "Su"; "Mo"; "Tu"; "We"; "Th"; "Fr"; "Sa" ]
  && A.activity_shown_columns 56 = 52
  && A.activity_shown_columns 2 = 0
  && A.normalize_label "work_desktop" = "desktop"
  && A.normalize_label "work_" = "work_"
  && A.normalize_label "desktop" = "desktop"
  && A.token_activity_view_label A.View_cumulative = "Cumulative"
