(* codex analytics navigation plan plot checks: body transcription.
   Upstream: analytics navigation, normalize, plan and plot tests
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

(* ---- src/analytics/navigation_tests.rs ---- *)

(* src/analytics/navigation_tests.rs:23 *)
let vim_chart_navigation_matches_arrows_in_focused_and_dashboard_views () =
  scenario
    [ Act "for (kind, section) in [ (AccountKind::Consumer, \
          Section::Usage), (AccountKind::Consumer, Section::Activity), \
          (AccountKind::Consumer, Section::Plugins), \
          (AccountKind::Consumer, Section::Skills), \
          (AccountKind::Business, Section::Usage), \
          (AccountKind::Busines..." ]

(* src/analytics/navigation_tests.rs:64 *)
let vim_plan_navigation_preserves_independent_windows_and_collapses_old_details () =
  scenario
    [ Setup "let mut views = [ fixture::view(AccountKind::Consumer), \
            fixture::view(AccountKind::Consumer), ];";
      Act "for view in &mut views { let as_of = \"2026-09-02T12:00:00Z\" \
          .parse::<chrono::DateTime<chrono::Utc>>() .unwrap(); \
          view.plan.report = Load::Ready(plan::Report { as_of, \
          coverage_start: None, coverage_complete: true, approximate: \
          false, periods: std::array::fro...";
      Act "navigate( &mut views, &[ ('l', KeyCode::Right), ('j', \
          KeyCode::Down), ('k', KeyCode::Up), ('h', KeyCode::Left), \
          ('j', KeyCode::Down), ], /*size*/ (120, 30), );";
      Check "assert_eq!( ( views[0].plan.window, views[0].plan.cursor, \
            &views[0].plan.expanded ), (0, [1, 0], &[None, None]) );" ]

(* src/analytics/navigation_tests.rs:122 *)
let vim_summary_navigation_scrolls_like_arrows () =
  scenario
    [ Setup "let mut views = [ fixture::view(AccountKind::Consumer), \
            fixture::view(AccountKind::Consumer), ];";
      Act "for view in &mut views { view.section = Section::Summary; \
          view.profile = Load::Ready( serde_json::from_value(json!({ \
          \"stats\": {\"lifetime_tokens\": 123, \"daily_usage_buckets\": \
          [ {\"start_date\": \"2026-09-02\", \"tokens\": 123} ]} })) \
          .unwrap(), ); assert!(screen(v...";
      Act "navigate( &mut views, &[ ('h', KeyCode::Left), ('l', \
          KeyCode::Right), ('j', KeyCode::Down), ('j', KeyCode::Down), \
          ('k', KeyCode::Up), ], /*size*/ (64, 18), );";
      Check "assert_eq!(views[0].scroll_offset(), 1);" ]

(* src/analytics/navigation_tests.rs:154 *)
let vim_chat_navigation_expands_collapses_and_moves_like_arrows () =
  scenario
    [ Act "for kind in [AccountKind::Consumer, AccountKind::Business] { \
          let mut views = [fixture::view(kind), fixture::view(kind)]; \
          for view in &mut views { view.section = Section::Chats; if \
          kind == AccountKind::Consumer { view.tasks = \
          Load::Ready(tasks::Chats { rows:..." ]

(* src/analytics/navigation_tests.rs:203 *)
let configured_dashboard_accept_precedes_report_shortcuts () =
  scenario
    [ Act "for binding in [\"r\", \"g\", \"m\", \"R\", \"tab\", \"1\"] { \
          let mut config = TuiKeymap::default(); config.list.accept = \
          Some(KeybindingsSpec::One(KeybindingSpec(binding.into()))); \
          let mut view = fixture::view(AccountKind::Business); \
          view.keymap = RuntimeKeymap::from_..." ]

(* src/analytics/navigation_tests.rs:236 *)
let configured_question_mark_keeps_its_action_and_hides_help_hint () =
  scenario
    [ Act "for (binding, modifiers) in [(\"?\", KeyModifiers::NONE), \
          (\"shift-?\", KeyModifiers::SHIFT)] { let mut config = \
          TuiKeymap::default(); config.list.cancel = \
          Some(KeybindingsSpec::One(KeybindingSpec(binding.into()))); \
          let mut view = fixture::view(AccountKind::Con..." ]

(* src/analytics/navigation_tests.rs:260 *)
let configured_vim_keys_win_over_horizontal_aliases () =
  scenario
    [ Setup "let mut config = TuiKeymap::default();";
      Act "config.list.jump_top = Some(KeybindingsSpec::Many(vec![ \
          KeybindingSpec(\"h\".into()), KeybindingSpec(\"l\".into()), \
          ]));";
      Setup "let mut view = fixture::view(AccountKind::Consumer);";
      Act "view.keymap = \
          RuntimeKeymap::from_config(&config).unwrap().list.clone();";
      Act "for alias in ['h', 'l'] { view.sections[Section::Usage].cursor \
          = 3; press(&mut view, KeyCode::Char(alias)); \
          assert_eq!(view.sections[Section::Usage].cursor, 0); }" ]

(* src/analytics/navigation_tests.rs:276 *)
let vim_aliases_respect_removed_and_remapped_arrows () =
  scenario
    [ Setup "let mut config = TuiKeymap::default();";
      Act "config.list.move_left = \
          Some(KeybindingsSpec::Many(Vec::new()));";
      Act "config.list.move_right = \
          Some(KeybindingsSpec::Many(Vec::new()));";
      Act "config.list.move_up = \
          Some(KeybindingsSpec::One(KeybindingSpec(\"up\".into())));";
      Act "config.list.move_down = \
          Some(KeybindingsSpec::One(KeybindingSpec(\"down\".into())));";
      Setup "let mut view = fixture::view(AccountKind::Consumer);";
      Act "view.keymap = \
          RuntimeKeymap::from_config(&config).unwrap().list.clone();";
      Act "view.sections[Section::Usage].cursor = 3;";
      Act "for alias in ['h', 'j', 'k', 'l'] { press(&mut view, \
          KeyCode::Char(alias)); \
          assert_eq!(view.sections[Section::Usage].cursor, 3); }";
      Act "config.list.move_up = \
          Some(KeybindingsSpec::One(KeybindingSpec(\"right\".into())));";
      Act "config.list.move_down = \
          Some(KeybindingsSpec::One(KeybindingSpec(\"left\".into())));";
      Act "view.keymap = \
          RuntimeKeymap::from_config(&config).unwrap().list.clone();";
      Act "press(&mut view, KeyCode::Char('h'));";
      Check "assert_eq!(view.sections[Section::Usage].cursor, 4);";
      Act "press(&mut view, KeyCode::Char('l'));";
      Check "assert_eq!(view.sections[Section::Usage].cursor, 3);" ]

(* src/analytics/navigation_tests.rs:300 *)
let horizontal_aliases_ignore_modifiers_and_release_but_accept_repeat () =
  scenario
    [ Setup "let mut view = fixture::view(AccountKind::Consumer);";
      Act "view.sections[Section::Usage].cursor = 3;";
      Act "for alias in ['h', 'l'] { for modifiers in [ \
          KeyModifiers::ALT, KeyModifiers::SHIFT, KeyModifiers::CONTROL \
          | KeyModifiers::ALT, ] { \
          view.handle_key(KeyEvent::new(KeyCode::Char(alias), \
          modifiers)); assert_eq!(view.sections[Section::Usage].cursor, \
          3); } view....";
      Act "for (alias, cursor) in [('h', 2), ('l', 3)] { \
          view.handle_key(KeyEvent { kind: KeyEventKind::Repeat, \
          ..KeyEvent::new(KeyCode::Char(alias), KeyModifiers::NONE) }); \
          assert_eq!(view.sections[Section::Usage].cursor, cursor); }" ]

(* ---- src/analytics/normalize_tests.rs ---- *)

(* src/analytics/normalize_tests.rs:8 *)
let turn_start_includes_all_features_and_missing_attribution_is_unavailable () =
  scenario
    [ Setup "let date = NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ 1, \
            /*day*/ 9).unwrap();";
      Setup "let response = serde_json::from_value(json!({\"data\": \
            [{\"date\": \"2026-01-09\", \"attribution\": [ \
            {\"thread_source\": \"user\", \"turn_trigger\": \"composer\", \
            \"value\": 30}, {\"thread_source\": \"subagent\", \"value\": \
            70} ]}]})) .unwrap();";
      Check "assert_eq!( history(response, Report::Usage, \
            Grouping::TaskStart, date, date).unwrap(), \
            Some(AccountAnalyticsHistory { unit: \
            AccountAnalyticsUnit::RelativeUsage, updated_at: None, data: \
            vec![AccountAnalyticsDay { date: \
            \"2026-01-09\".parse().unwrap(), total: ...";
      Setup "let response = serde_json::from_value(json!({\"data\": \
            [{\"date\": \"2026-01-09\"}]})).unwrap();";
      Check "assert_eq!( history(response, Report::Usage, \
            Grouping::Feature, date, date).unwrap(), None );" ]

(* src/analytics/normalize_tests.rs:46 *)
let signed_credits_keep_daily_activity_when_the_period_nets_to_zero () =
  scenario
    [ Setup "let start = NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ \
            1, /*day*/ 8).unwrap();";
      Setup "let end = NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ 1, \
            /*day*/ 9).unwrap();";
      Setup "let response = serde_json::from_value(json!({\"data\": [ \
            {\"date\": \"2026-01-08\", \"product_surface\": \"cli\", \
            \"credit_amount\": 0.004}, {\"date\": \"2026-01-09\", \
            \"product_surface\": \"desktop_app\", \"credit_amount\": \
            -0.004} ]})) .unwrap();";
      Check "assert_eq!( history(response, Report::Credits, \
            Grouping::Surface, start, end).unwrap(), \
            Some(AccountAnalyticsHistory { unit: \
            AccountAnalyticsUnit::Credits, updated_at: None, data: [ \
            (\"2026-01-08\", 0.004, \"cli\", \"CLI\"), (\"2026-01-09\", \
            -0.004, \"desktop_app\", ..." ]

(* src/analytics/normalize_tests.rs:79 *)
let message_surfaces_include_both_desktop_clients_and_unmapped_counts () =
  scenario
    [ Setup "let date = NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ 1, \
            /*day*/ 9).unwrap();";
      Setup "let response = serde_json::from_value( json!({\"data\": \
            [{\"date\": \"2026-01-09\", \"totals\": {\"turns\": 10}, \
            \"clients\": [ {\"client_id\": \"CODEX_DESKTOP_APP\", \
            \"turns\": 2}, {\"client_id\": \"CODEX_WORK_DESKTOP\", \
            \"turns\": 3}, {\"client_id\": \"new_client\", \"turns\": 1} \
            ]}]}...";
      Check "assert_eq!( history(response, Report::Messages, \
            Grouping::Surface, date, date) .unwrap() .unwrap() .data, \
            vec![AccountAnalyticsDay { date: \
            \"2026-01-09\".parse().unwrap(), total: 10.0, values: vec![ \
            AccountAnalyticsValue { key: \"desktop_app\".to_string(), \
            labe..." ]

(* src/analytics/normalize_tests.rs:114 *)
let enterprise_credit_series_keep_labels_signed_values_and_freshness () =
  scenario
    [ Setup "let date = NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ 1, \
            /*day*/ 9).unwrap();";
      Setup "let response = serde_json::from_value(json!({ \"series\": \
            [{\"key\": \"medium\", \"label\": \"Medium\", \"total\": \
            12.5}, {\"key\": \"high\", \"label\": \"High\", \"total\": \
            -0.004}], \"data_freshness_ts\": \"2026-01-09T10:00:00Z\", \
            \"data\": [{\"date\": \"2026-01-09\", \"values\": {\"medium...";
      Check "assert_eq!( history(response, Report::Credits, \
            Grouping::Reasoning, date, date).unwrap(), \
            Some(AccountAnalyticsHistory { unit: \
            AccountAnalyticsUnit::Credits, updated_at: Some(1767952800), \
            data: vec![AccountAnalyticsDay { date, total: 12.496, values: \
            vec![ A..." ]

(* src/analytics/normalize_tests.rs:147 *)
let credit_timestamps_and_legacy_model_usage_follow_app_fallbacks () =
  scenario
    [ Setup "let date = NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ 1, \
            /*day*/ 9).unwrap();";
      Setup "let credits = serde_json::from_value(json!({\"data\": \
            [{\"date\": \"2026-01-09T05:00:00Z\", \"product_surface\": \
            \"cli\", \"credit_amount\": 12.5}]})).unwrap();";
      Setup "let usage = serde_json::from_value(json!({\"data\": \
            [{\"date\": \"2026-01-09\", \"models\": [{\"model\": \
            \"model-a\", \"credits\": 12.5}]}]})).unwrap();";
      Setup "let credits = history(credits, Report::Credits, \
            Grouping::Surface, date, date) .unwrap() .unwrap();";
      Setup "let usage = history(usage, Report::Usage, Grouping::Model, \
            date, date) .unwrap() .unwrap();";
      Check "assert_eq!( ( credits.data[0].total, usage.data[0].total, \
            usage.data[0].values[0].key.as_str() ), (12.5, 12.5, \
            \"model-a\") );" ]

(* src/analytics/normalize_tests.rs:168 *)
let count_reports_preserve_explicit_zero_and_omit_unreported_days () =
  scenario
    [ Setup "let start = NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ \
            1, /*day*/ 8).unwrap();";
      Setup "let end = NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ 1, \
            /*day*/ 10).unwrap();";
      Act "for (report, field) in [ (Report::Messages, \"totals\"), \
          (Report::Plugins, \"plugin_usage_overviews\"), \
          (Report::Skills, \"skill_usage_overviews\"), ] { let value = \
          if report == Report::Messages { json!({\"turns\": 0}) } else { \
          json!([]) }; let response = serde_jso..." ]

(* src/analytics/normalize_tests.rs:200 *)
let legacy_consumer_history_keeps_daily_products_and_models () =
  scenario
    [ Setup "let date = \"2026-09-01\".parse().unwrap();";
      Setup "let response: AnalyticsData = \
            serde_json::from_value(json!({\"units\":\"relative\", \
            \"data\":[{ \"date\":\"2026-09-01\", \
            \"product_surface_usage_values\":{\"work_desktop\":12,\"work_web\":8,\"cli\":30,\"desktop_app\":50}, \
            \"models\":[{\"model\":\"major\",\"credits\":98.5},{\"model\":\"on...";
      Act "for (grouping, expected) in [ ( Grouping::Surface, \
          vec![(\"codex\", \"Codex\", 80.0), (\"work\", \"Work\", \
          20.0)], ), ( Grouping::Model, vec![ (\"major\", \"major\", \
          98.5), (\"one-percent\", \"one-percent\", 1.0), (\"other\", \
          \"Other\", 0.5), ], ), ] { assert_eq!( history(resp...";
      Setup "let mut credits = response;";
      Act "credits.units = Some(\"credits\".into());";
      Setup "let model = history(credits, Report::Usage, Grouping::Model, \
            date, date) .unwrap() .unwrap();";
      Check "assert_eq!( (model.unit, model.data[0].values.len()), \
            (AccountAnalyticsUnit::Credits, 4) );" ]

(* src/analytics/normalize_tests.rs:253 *)
let complete_attribution_wins_consistently_and_incomplete_attribution_is_not_mixed () =
  scenario
    [ Setup "let date = \"2026-09-01\".parse().unwrap();";
      Setup "let response: AnalyticsData = \
            serde_json::from_value(json!({\"units\":\"credits\", \
            \"data\":[{ \"date\":\"2026-09-01\", \
            \"product_surface_usage_values\":{\"cli\":999}, \
            \"models\":[{\"model\":\"legacy\",\"credits\":999}], \
            \"attribution\":[ \
            {\"thread_source\":\"user\",\"turn_trigger\":\"co...";
      Act "for grouping in [ Grouping::Feature, Grouping::Model, \
          Grouping::Surface, Grouping::TaskStart, ] { let normalized = \
          history(response.clone(), Report::Usage, grouping, date, date) \
          .unwrap() .unwrap(); assert_eq!( ( normalized.unit, \
          normalized.data[0].total, n...";
      Setup "let incomplete = serde_json::from_value(json!({\"data\":[ \
            {\"date\":\"2026-09-01\", \"attribution\":[]}, \
            {\"date\":\"2026-09-02\"} ]})) .unwrap();";
      Check "assert_eq!( history( incomplete, Report::Usage, \
            Grouping::Feature, date, \"2026-09-02\".parse().unwrap() ) \
            .unwrap(), None );" ]

(* src/analytics/normalize_tests.rs:299 *)
let duplicate_message_dates_preserve_each_records_other_remainder () =
  scenario
    [ Setup "let date = NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ 1, \
            /*day*/ 9).unwrap();";
      Act "for grouping in [Grouping::Model, Grouping::Surface] { let \
          response = serde_json::from_value(json!({\"data\": [ \
          {\"date\": \"2026-01-09\", \"totals\": {\"turns\": 10}, \
          \"models\": [{\"model\": \"example\", \"turns\": 8}], \
          \"clients\": [{\"client_id\": \"CODEX_CLI\", \"turns\": \
          8}]},..." ]

(* src/analytics/normalize_tests.rs:338 *)
let unsupported_message_groupings_fail_even_without_records () =
  scenario
    [ Setup "let date = NaiveDate::from_ymd_opt(/*year*/ 2026, /*month*/ 1, \
            /*day*/ 9).unwrap();";
      Act "for grouping in [ Grouping::Feature, Grouping::TaskStart, \
          Grouping::Speed, Grouping::Reasoning, Grouping::TokenType, ] { \
          for data in [ json!([]), json!([{\"date\": \"2026-01-09\", \
          \"totals\": {\"turns\": 10}, \"clients\": []}]), ] { let \
          response = serde_json::from_va..." ]

(* ---- src/analytics/plan_tests.rs ---- *)

(* src/analytics/plan_tests.rs:33 *)
let resize_keeps_visible_weekly_selection_and_respects_manual_scroll () =
  scenario
    [ Setup "let mut history = response();";
      Act "for index in 0..12 { let mut period = \
          history.periods[0].clone(); period.id = \
          format!(\"five-{index}\"); history.periods.push(period); }";
      Setup "let mut view = fixture::view(AccountKind::Consumer);";
      Act "view.plan.report = \
          Load::Ready(Report::parse(history).unwrap().unwrap());";
      Act "view.plan.poll();";
      Act "view.section = Section::Plan;";
      Act "view.zoomed = false;";
      Act "view.plan.expanded[0] = Some(\"five\".into());";
      Setup "let dashboard = view.dashboard_lines(/*width*/ 120, /*height*/ \
            60).0;";
      Check "assert!( dashboard .iter() .any(|line| \
            line.to_string().contains(\"Weekly limits\")) );";
      Act "view.zoomed = true;";
      Act "view.plan.expanded[0] = None;";
      Setup "let render = |view: &mut AnalyticsView, width, height| { let \
            mut terminal = \
            ratatui::Terminal::new(ratatui::backend::TestBackend::new(width, \
            height)).unwrap(); terminal .draw(|frame| \
            view.render(frame.area(), frame.buffer_mut())) .unwrap(); \
            terminal.backend...";
      Act "render(&mut view, /*width*/ 80, /*height*/ 24);";
      Act "for code in [KeyCode::Char('z'), KeyCode::Right] { \
          view.handle_key(KeyEvent::new(code, KeyModifiers::NONE)); \
          render(&mut view, /*width*/ 80, /*height*/ 24); }";
      Act "view.handle_key(KeyEvent::new(KeyCode::Enter, \
          KeyModifiers::NONE));";
      Check "assert!(render(&mut view, /*width*/ 80, /*height*/ \
            24).contains(\"Sep 1 00:00 – Sep 8 00:00\"));";
      Act "render(&mut view, /*width*/ 120, /*height*/ 36);";
      Act "view.handle_key(KeyEvent::new(KeyCode::Char('?'), \
          KeyModifiers::NONE));";
      Act "render(&mut view, /*width*/ 40, /*height*/ 16);";
      Act "view.handle_key(KeyEvent::new(KeyCode::Esc, \
          KeyModifiers::NONE));";
      Setup "let narrow = render(&mut view, /*width*/ 40, /*height*/ 16);";
      Check "assert!(view.scroll_offset() > 0);";
      Check "assert!(narrow.contains(\"Sep 1 00:00 – Sep 8 00:00\"));";
      Check "assert!(narrow.contains(\"↑/↓ period · enter details\"));";
      Act "view.handle_key(KeyEvent::new(KeyCode::PageUp, \
          KeyModifiers::NONE));";
      Act "render(&mut view, /*width*/ 40, /*height*/ 16);";
      Setup "let reading_position = view.scroll_offset();";
      Check "assert!(!view.selection_visible);";
      Act "for code in [KeyCode::Char('z'), KeyCode::Enter] { \
          view.handle_key(KeyEvent::new(code, KeyModifiers::NONE)); \
          render(&mut view, /*width*/ 40, /*height*/ 16); }";
      Check "assert_eq!(view.scroll_offset(), reading_position);";
      Act "view.handle_key(KeyEvent::new(KeyCode::Char('?'), \
          KeyModifiers::NONE));";
      Act "render(&mut view, /*width*/ 50, /*height*/ 16);";
      Act "view.handle_key(KeyEvent::new(KeyCode::Esc, \
          KeyModifiers::NONE));";
      Act "render(&mut view, /*width*/ 50, /*height*/ 16);";
      Check "assert_eq!(view.scroll_offset(), reading_position);";
      Setup "let mut tui = \
            crate::tui::test_support::make_test_tui().unwrap();";
      Setup "let event = crate::tui::TuiEvent::Resize(ratatui::layout::Size \
            { width: 55, height: 16, });";
      Act "tui.screen_size_for_event(&event).unwrap();";
      Act "view.handle_event(&mut tui, event).unwrap();";
      Check "assert_eq!(view.scroll_offset(), reading_position);";
      Setup "let mut history = response();";
      Setup "let breakdown = &mut \
            history.periods[0].breakdowns.as_mut().unwrap()[1];";
      Act "breakdown.rows = vec![breakdown.rows[0].clone(); 20];";
      Act "view.plan.report = \
          Load::Ready(Report::parse(history).unwrap().unwrap());";
      Act "view.plan.poll();";
      Act "view.plan.window = 0;";
      Act "view.sections[Section::Plan].group = 1;";
      Act "view.plan.expanded[0] = Some(\"five\".into());";
      Act "view.follow_selection = true;";
      Act "render(&mut view, /*width*/ 58, /*height*/ 16);";
      Act "view.handle_key(KeyEvent::new(KeyCode::PageDown, \
          KeyModifiers::NONE));";
      Act "render(&mut view, /*width*/ 58, /*height*/ 16);";
      Setup "let reading_position = view.scroll_offset();";
      Check "assert!(reading_position > 0);";
      Act "render(&mut view, /*width*/ 60, /*height*/ 16);";
      Check "assert_eq!(view.scroll_offset(), reading_position);" ]

(* src/analytics/plan_tests.rs:119 *)
let period_navigation_preserves_unknowns_and_resets_on_new_snapshot () =
  scenario
    [ Setup "let mut view = fixture::view(AccountKind::Consumer);";
      Act "view.plan.report = \
          Load::Ready(Report::parse(response()).unwrap().unwrap());";
      Act "view.plan.poll();";
      Act "view.section = Section::Plan;";
      Act "view.handle_key(KeyEvent::new(KeyCode::Enter, \
          KeyModifiers::NONE));";
      Act "view.handle_key(KeyEvent::new(KeyCode::Right, \
          KeyModifiers::NONE));";
      Act "view.handle_key(KeyEvent::new(KeyCode::Enter, \
          KeyModifiers::NONE));";
      Check "assert_eq!( view.plan.expanded, [Some(\"five\".into()), \
            Some(\"weekly\".into())] );";
      Setup "let mut output = Vec::new();";
      Act "for width in [120, 58] { let mut terminal = \
          ratatui::Terminal::new(ratatui::backend::TestBackend::new( \
          width, /*height*/ 30, )) .unwrap(); terminal .draw(|frame| \
          view.render(frame.area(), frame.buffer_mut())) .unwrap(); \
          output.push(terminal.backend().to_str...";
      Snapshot "insta::assert_snapshot!(output.join(\"\\n\"));";
      Setup "let mut next = response();";
      Act "next.data_as_of = Some(\"2026-09-02T13:00:00Z\".into());";
      Act "view.plan.report = \
          Load::Ready(Report::parse(next).unwrap().unwrap());";
      Act "view.plan.poll();";
      Check "assert_eq!( (view.plan.cursor, view.plan.expanded), ([0, 0], \
            [None, None]) );" ]

(* src/analytics/plan_tests.rs:154 *)
let unavailable_empty_and_zero_history_are_distinct () =
  scenario
    [ Setup "let mut view = fixture::view(AccountKind::Consumer);";
      Act "view.section = Section::Plan;";
      Setup "let mut states = Vec::new();";
      Act "states.push( view.plan_lines(/*width*/ 100) .0 .iter() \
          .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\"), \
          );";
      Setup "let mut history = response();";
      Act "history.coverage_complete = true;";
      Act "history.periods.clear();";
      Act "view.plan.report = \
          Load::Ready(Report::parse(history).unwrap().unwrap());";
      Act "states.push( view.plan_lines(/*width*/ 100) .0 .iter() \
          .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\"), \
          );";
      Setup "let mut history = response();";
      Act "history.periods[0].used_basis_points = Some(0.0);";
      Act "view.plan.report = \
          Load::Ready(Report::parse(history).unwrap().unwrap());";
      Act "states.push( view.plan_lines(/*width*/ 100) .0 .iter() \
          .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\"), \
          );";
      Setup "let mut future = response();";
      Act "future.periods[0].starts_at = \"2026-09-02T13:00:00Z\".into();";
      Act "view.plan.report = \
          Load::Ready(Report::parse(future).unwrap().unwrap());";
      Act "states.push( view.plan_lines(/*width*/ 100) .0 .iter() \
          .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\"), \
          );";
      Setup "let snapshot = states.join(\"\\n\\n\");";
      Setup "let snapshot = snapshot .lines() .map(str::trim_end) \
            .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(snapshot);";
      Setup "let mut missing = response();";
      Act "missing.data_as_of = None;";
      Check "assert!(Report::parse(missing).unwrap().is_none());" ]

(* src/analytics/plan_tests.rs:213 *)
let unavailable_consumer_plan_does_not_block_other_reports () =
  scenario
    [ Act "use crate::analytics::client;";
      Act "use crate::analytics::test_support;";
      Act "use wiremock::Mock;";
      Act "use wiremock::ResponseTemplate;";
      Act "use wiremock::matchers::path;";
      Setup "let server = test_support::server().await;";
      Act "Mock::given(path(\"/backend-api/wham/usage/plan_limit_history\")) \
          .respond_with(ResponseTemplate::new(/*s*/ 404)) \
          .with_priority(/*p*/ 1) .expect(/*r*/ 1) .mount(&server) \
          .await;";
      Setup "let (_home, _server, mut view) = \
            client::tests::connected_view(&server, \"plus\").await;";
      Act "test_support::settle(&mut view).await;";
      Check "assert!(matches!(view.plan.report, Load::Unavailable));";
      Check "assert!(view.sections[Section::Usage].history.ready().is_some());";
      Check "assert!(view.visible_sections().contains(&Section::Plan));";
      Act "// Closing cancels the pending plan task along with the other \
          account-owned work. let (sender, receiver) = \
          tokio::sync::oneshot::channel::<()>();";
      Act "view.plan.report = Load::start( async move { let _sender = \
          sender; std::future::pending().await }, \
          crate::tui::FrameRequester::test_dummy(), );";
      Act "view.cancel_loads();";
      Check "assert!(receiver.await.is_err());";
      Act "server.verify().await;" ]

(* src/analytics/plan_tests.rs:246 *)
let plan_escape_collapses_details_before_closing () =
  scenario
    [ Setup "let mut view = fixture::view(AccountKind::Consumer);";
      Act "view.plan.report = \
          Load::Ready(Report::parse(response()).unwrap().unwrap());";
      Act "view.plan.poll();";
      Act "view.section = Section::Plan;";
      Act "view.handle_key(KeyEvent::new(KeyCode::Enter, \
          KeyModifiers::NONE));";
      Act "view.handle_key(KeyEvent::new(KeyCode::Esc, \
          KeyModifiers::NONE));";
      Check "assert!(!view.is_done);";
      Act "view.handle_key(KeyEvent::new(KeyCode::Esc, \
          KeyModifiers::NONE));";
      Check "assert!(view.is_done);" ]

(* src/analytics/plan_tests.rs:259 *)
let moving_period_selection_collapses_its_previous_details () =
  scenario
    [ Setup "let mut history = response();";
      Setup "let mut older = history.periods[0].clone();";
      Act "older.starts_at = \"2026-09-02T05:00:00Z\".into();";
      Act "older.ends_at = \"2026-09-02T10:00:00Z\".into();";
      Act "for index in 0..13 { older.id = \
          format!(\"older-five-{index}\"); \
          history.periods.push(older.clone()); }";
      Setup "let mut view = fixture::view(AccountKind::Consumer);";
      Act "view.plan.report = \
          Load::Ready(Report::parse(history).unwrap().unwrap());";
      Act "view.plan.poll();";
      Act "view.section = Section::Plan;";
      Act "view.handle_key(KeyEvent::new(KeyCode::Enter, \
          KeyModifiers::NONE));";
      Act "view.handle_key(KeyEvent::new(KeyCode::Down, \
          KeyModifiers::NONE));";
      Check "assert_eq!( (&view.plan.cursor, &view.plan.expanded), (&[1, \
            0], &[None, None]) );";
      Setup "let mut terminal = \
            ratatui::Terminal::new(ratatui::backend::TestBackend::new( \
            /*width*/ 80, /*height*/ 24, )) .unwrap();";
      Act "for code in [KeyCode::Right, KeyCode::Tab, KeyCode::BackTab] { \
          view.handle_key(KeyEvent::new(code, KeyModifiers::NONE)); \
          terminal .draw(|frame| view.render(frame.area(), \
          frame.buffer_mut())) .unwrap(); if view.section == \
          Section::Plan { assert!( terminal .b..." ]

(* src/analytics/plan_tests.rs:299 *)
let invalid_history_returns_safe_errors () =
  scenario
    [ Act "for invalid in 0..5 { let mut history = response(); match \
          invalid { 0 => history.periods[0].starts_at = \"private wire \
          value\".into(), 1 => history.periods[0].ends_at = \
          history.periods[0].starts_at.clone(), 2 => \
          history.periods.push(history.periods[0].clone()..." ]

(* src/analytics/plan_tests.rs:315 *)
let plan_clocks_follow_preference_and_keep_utc () =
  scenario
    [ Setup "let mut view = fixture::view(AccountKind::Consumer);";
      Act "view.clock_format = \
          crate::clock_format::ClockFormat::TwelveHour;";
      Act "view.section = Section::Plan;";
      Act "view.plan.report = \
          Load::Ready(Report::parse(response()).unwrap().unwrap());";
      Setup "let rendered = view .plan_lines(/*width*/ 80) .0 .iter() \
            .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(\"plan_clocks_twelve_hour\", \
               rendered);" ]

(* ---- src/analytics/plot_tests.rs ---- *)

(* src/analytics/plot_tests.rs:62 *)
let numeric_axes_use_readable_intervals () =
  scenario
    [ Act "use AccountAnalyticsUnit::Count;";
      Act "use AccountAnalyticsUnit::Credits;";
      Act "use AccountAnalyticsUnit::RelativeUsage;";
      Act "use AccountAnalyticsUnit::Tokens;";
      Setup "let cases = [ (82.0, Count, 100.0), (4_400.0, Credits, \
            5_000.0), (4_999.0, Credits, 5_000.0), (5_001.0, Credits, \
            6_000.0), (49.0, Count, 50.0), (1.0, Count, 2.0), (3.0, Count, \
            4.0), (1_337.0, Credits, 1_500.0), (0.07, Credits, 0.08), \
            (0.000004, Credits, 0.0...";
      Check "assert_eq!( cases.map(|(peak, unit, _)| axis_max(peak, unit)), \
            cases.map(|(_, _, expected)| expected) );" ]

(* src/analytics/plot_tests.rs:88 *)
let stacked_parts_keep_the_remainder_and_full_denominator () =
  scenario
    [ Setup "let values = vec![ value(\"a\", /*value*/ 4.0), value(\"b\", \
            /*value*/ 2.0), value(\"c\", /*value*/ 1.0), value(\"d\", \
            /*value*/ 6.0), value(\"e\", /*value*/ -1.0), ];";
      Setup "let categories = vec![values[1].clone(), values[0].clone(), \
            values[2].clone()];";
      Check "assert_eq!(parts(&values, &categories), [2.0, 4.0, 1.0, 5.0]);";
      Setup "let day = AccountAnalyticsDay { date: \
            \"2026-01-15\".parse().unwrap(), total: 20.0, values, };";
      Setup "let date = day.date;";
      Check "assert_eq!(peak(&[(date, Some(&day))], &categories), 20.0);";
      Setup "let refund = AccountAnalyticsDay { total: -1.0, values: \
            vec![value(\"a\", /*value*/ 4.0), value(\"b\", /*value*/ \
            -5.0)], ..day };";
      Check "assert_eq!(peak(&[(date, Some(&refund))], &categories), 9.0);" ]

(* src/analytics/plot_tests.rs:114 *)
let signed_chart_on_light_terminal () =
  scenario
    [ Act "signed_chart( \"light\", DefaultColors { fg: (0, 0, 0), bg: \
          (255, 255, 255), }, );" ]

(* src/analytics/plot_tests.rs:125 *)
let signed_chart_on_dark_terminal () =
  scenario
    [ Act "signed_chart( \"dark\", DefaultColors { fg: (230, 230, 230), \
          bg: (16, 16, 16), }, );" ]

(* src/analytics/plot_tests.rs:135 *)
let signed_chart () =
  scenario
    [ Setup "let history = AccountAnalyticsHistory { unit: \
            AccountAnalyticsUnit::Credits, updated_at: None, data: vec![ \
            AccountAnalyticsDay { date: \"2026-01-13\".parse().unwrap(), \
            total: 8.0, values: vec![value(\"a\", /*value*/ 10.0), \
            value(\"b\", /*value*/ -2.0)], }, Accoun...";
      Setup "let days = history .data .iter() .map(|day| (day.date, \
            Some(day))) .collect::<Vec<_>>();";
      Setup "let categories = categories(&history);";
      Snapshot "with_test_default_colors(colors, || { let rendered = chart( \
               &days, &categories, /*cursor*/ 1, /*width*/ 44, /*height*/ 4, \
               history.unit, ); assert_eq!(rendered.bands, 2); \
               insta::assert_snapshot!(format!(\"signed_chart_{theme}\"), \
               display(&rendered)); });" ]

(* src/analytics/plot_tests.rs:178 *)
let missing_zero_and_narrow_charts_keep_the_selection_visible () =
  scenario
    [ Setup "let zero = AccountAnalyticsDay { date: \
            \"2026-01-14\".parse().unwrap(), total: 0.0, values: \
            vec![value(\"a\", /*value*/ 0.0)], };";
      Setup "let used = AccountAnalyticsDay { date: \
            \"2026-01-15\".parse().unwrap(), total: 5.0, values: \
            vec![value(\"a\", /*value*/ 5.0)], };";
      Setup "let days = [ (\"2026-01-13\".parse().unwrap(), None), \
            (zero.date, Some(&zero)), (used.date, Some(&used)), ];";
      Snapshot "with_test_default_colors( DefaultColors { fg: (230, 230, 230), \
               bg: (16, 16, 16), }, || { let mut snapshots = Vec::new(); for \
               (width, cursor) in [(36, 0), (36, 1), (8, 2), (1, 2)] { let \
               rendered = chart( &days, &used.values, cursor, width, \
               /*height*/ 3, Acco..." ]

(* src/analytics/plot_tests.rs:243 *)
let zero_credit_history_uses_a_readable_scale () =
  scenario
    [ Setup "let history = crate::analytics::normalize::history( \
            serde_json::from_str(r#\"{\"data\":[]}\"#).unwrap(), \
            crate::analytics::models::AccountAnalyticsReport::Credits, \
            crate::analytics::models::AccountAnalyticsGrouping::Surface, \
            \"2026-01-09\".parse().unwrap(), \"2026...";
      Setup "let days = history .data .iter() .map(|day| (day.date, \
            Some(day))) .collect::<Vec<_>>();";
      Setup "let rendered = chart( &days, &[], /*cursor*/ 6, /*width*/ 44, \
            /*height*/ 4, history.unit, );";
      Check "assert_eq!(axis_max(peak(&days, &[]), history.unit), 1.0);";
      Snapshot "insta::assert_snapshot!(display(&rendered));" ]

(* src/analytics/plot_tests.rs:271 *)
let partial_cells_use_the_midpoint_and_descend_from_the_baseline () =
  scenario
    [ Setup "let categories = vec![value(\"a\", /*value*/ 0.8), \
            value(\"b\", /*value*/ 0.95)];";
      Setup "let mut snapshots = Vec::new();";
      Act "for sign in [1.0, -1.0] { let day = AccountAnalyticsDay { \
          date: \"2026-01-14\".parse().unwrap(), total: 1.75 * sign, \
          values: categories .iter() .map(|value| AccountAnalyticsValue \
          { value: value.value * sign, ..value.clone() }) .collect(), }; \
          let days = [ (day...";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* src/analytics/plot_tests.rs:313 *)
let oversized_axes_are_hidden_instead_of_truncated () =
  scenario
    [ Setup "let mut snapshots = Vec::new();";
      Act "for (width, total) in [ (8, 100_000_000.0), (30, \
          100_000_000.0), (35, 100_000_000.0), (44, 100_000_000.0), (30, \
          1e30), ] { let day = AccountAnalyticsDay { date: \
          \"2026-01-15\".parse().unwrap(), total, values: \
          vec![value(\"a\", total)], }; let days = [(day.date,...";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* src/analytics/plot_tests.rs:348 *)
let selected_callout_keeps_the_authoritative_daily_total () =
  scenario
    [ Setup "let day = AccountAnalyticsDay { date: \
            \"2026-01-15\".parse().unwrap(), total: 20.0, values: \
            vec![value(\"a\", /*value*/ 8.0), value(\"b\", /*value*/ \
            4.0)], };";
      Setup "let days = [(day.date, Some(&day))];";
      Setup "let rendered = chart( &days, &day.values, /*cursor*/ 0, \
            /*width*/ 44, /*height*/ 4, AccountAnalyticsUnit::Credits, );";
      Check "assert!(display(&rendered).contains(\"20.00\"));";
      Check "assert!(!display(&rendered).contains(\"12.00\"));";
      Snapshot "insta::assert_snapshot!(display(&rendered));" ]

(* src/analytics/plot_tests.rs:369 *)
let narrow_long_range_charts_never_truncate_dates () =
  scenario
    [ Setup "let start: NaiveDate = \"2026-01-01\".parse().unwrap();";
      Setup "let history = start .iter_days() .take(/*n*/ 30) .map(|date| \
            AccountAnalyticsDay { date, total: 1.0, values: \
            vec![value(\"a\", /*value*/ 1.0)], }) .collect::<Vec<_>>();";
      Setup "let days = history .iter() .map(|day| (day.date, Some(day))) \
            .collect::<Vec<_>>();";
      Setup "let mut snapshots = Vec::new();";
      Act "for (width, expected) in [(1, \"\"), (2, \"15\"), (5, \"15\"), \
          (6, \"Jan 15\")] { let rendered = chart( &days, \
          &history[0].values, /*cursor*/ 14, width, /*height*/ 3, \
          AccountAnalyticsUnit::Count, ); \
          assert_eq!(rendered.lines.last().unwrap().to_string().trim(), \
          expe...";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* src/analytics/plot_tests.rs:401 *)
let tiny_segments_keep_their_series_color_beside_a_large_day () =
  scenario
    [ Setup "let large = AccountAnalyticsDay { date: \
            \"2026-01-14\".parse().unwrap(), total: 100.0, values: \
            vec![value(\"a\", /*value*/ 100.0)], };";
      Setup "let mut snapshots = Vec::new();";
      Act "for sign in [1.0, -1.0] { let tiny = AccountAnalyticsDay { \
          date: \"2026-01-15\".parse().unwrap(), total: 0.01 * sign, \
          values: vec![value(\"a\", 0.01 * sign)], }; let days = \
          [(large.date, Some(&large)), (tiny.date, Some(&tiny))]; let \
          rendered = chart( &days, &la...";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* src/analytics/plot_tests.rs:442 *)
let duplicate_message_dates_render_the_full_other_remainder () =
  scenario
    [ Act "use crate::analytics::models::AccountAnalyticsGrouping;";
      Act "use crate::analytics::models::AccountAnalyticsReport;";
      Setup "let date = \"2026-01-15\".parse().unwrap();";
      Setup "let response = \
            serde_json::from_value(serde_json::json!({\"data\": [ \
            {\"date\": \"2026-01-15\", \"totals\": {\"turns\": 10}, \
            \"clients\": [{\"client_id\": \"CODEX_CLI\", \"turns\": 8}]}, \
            {\"date\": \"2026-01-15\", \"totals\": {\"turns\": 10}, \
            \"clients\": [{\"client_id\": \"CODEX_CLI\", \"...";
      Setup "let history = crate::analytics::normalize::history( response, \
            AccountAnalyticsReport::Messages, \
            AccountAnalyticsGrouping::Surface, date, date, ) .unwrap() \
            .unwrap();";
      Setup "let day = &history.data[0];";
      Setup "let rendered = chart( &[(date, Some(day))], &day.values, \
            /*cursor*/ 0, /*width*/ 44, /*height*/ 10, \
            AccountAnalyticsUnit::Count, );";
      Snapshot "insta::assert_snapshot!(display(&rendered));" ]

(* src/analytics/plot_tests.rs:472 *)
let seven_day_totals_render_without_selecting_each_bar () =
  scenario
    [ Setup "let start: NaiveDate = \"2026-01-01\".parse().unwrap();";
      Setup "let rows = (0..7) .map(|index| AccountAnalyticsDay { date: \
            start + chrono::Duration::days(index), total: 111.0 + index as \
            f64 * 100.0, values: vec![value(\"a\", 111.0 + index as f64 * \
            100.0)], }) .collect::<Vec<_>>();";
      Setup "let days = rows .iter() .map(|day| (day.date, Some(day))) \
            .collect::<Vec<_>>();";
      Setup "let rendered = chart( &days, &rows[0].values, /*cursor*/ 3, \
            /*width*/ 100, /*height*/ 8, AccountAnalyticsUnit::Count, );";
      Setup "let text = display(&rendered);";
      Act "for day in &rows { \
          assert!(text.contains(&day.total.to_string())); }";
      Snapshot "insta::assert_snapshot!(\"seven_day_totals\", text);" ]

(* src/analytics/plot_tests.rs:501 *)
let narrow_equal_height_totals_remain_separate_numbers () =
  scenario
    [ Setup "let start: NaiveDate = \"2026-01-01\".parse().unwrap();";
      Setup "let rows = (0..7) .map(|index| AccountAnalyticsDay { date: \
            start + chrono::Duration::days(index), total: 111.0, values: \
            vec![value(\"a\", /*value*/ 111.0)], }) .collect::<Vec<_>>();";
      Setup "let days = rows .iter() .map(|day| (day.date, Some(day))) \
            .collect::<Vec<_>>();";
      Setup "let mut screens = Vec::new();";
      Act "for width in [21, 28, 35] { let rendered = chart( &days, \
          &rows[0].values, /*cursor*/ 3, width, /*height*/ 4, \
          AccountAnalyticsUnit::Count, ); let text = rendered .lines \
          .iter() .map(|line| line.to_string().trim_end().to_owned()) \
          .collect::<Vec<_>>() .join(\"\\...";
      Snapshot "insta::assert_snapshot!(screens.join(\"\\n\\n\"));" ]

let all_scenarios =
  [ vim_chart_navigation_matches_arrows_in_focused_and_dashboard_views ();
    vim_plan_navigation_preserves_independent_windows_and_collapses_old_details ();
    vim_summary_navigation_scrolls_like_arrows ();
    vim_chat_navigation_expands_collapses_and_moves_like_arrows ();
    configured_dashboard_accept_precedes_report_shortcuts ();
    configured_question_mark_keeps_its_action_and_hides_help_hint ();
    configured_vim_keys_win_over_horizontal_aliases ();
    vim_aliases_respect_removed_and_remapped_arrows ();
    horizontal_aliases_ignore_modifiers_and_release_but_accept_repeat ();
    turn_start_includes_all_features_and_missing_attribution_is_unavailable ();
    signed_credits_keep_daily_activity_when_the_period_nets_to_zero ();
    message_surfaces_include_both_desktop_clients_and_unmapped_counts ();
    enterprise_credit_series_keep_labels_signed_values_and_freshness ();
    credit_timestamps_and_legacy_model_usage_follow_app_fallbacks ();
    count_reports_preserve_explicit_zero_and_omit_unreported_days ();
    legacy_consumer_history_keeps_daily_products_and_models ();
    complete_attribution_wins_consistently_and_incomplete_attribution_is_not_mixed ();
    duplicate_message_dates_preserve_each_records_other_remainder ();
    unsupported_message_groupings_fail_even_without_records ();
    resize_keeps_visible_weekly_selection_and_respects_manual_scroll ();
    period_navigation_preserves_unknowns_and_resets_on_new_snapshot ();
    unavailable_empty_and_zero_history_are_distinct ();
    unavailable_consumer_plan_does_not_block_other_reports ();
    plan_escape_collapses_details_before_closing ();
    moving_period_selection_collapses_its_previous_details ();
    invalid_history_returns_safe_errors ();
    plan_clocks_follow_preference_and_keep_utc ();
    numeric_axes_use_readable_intervals ();
    stacked_parts_keep_the_remainder_and_full_denominator ();
    signed_chart_on_light_terminal ();
    signed_chart_on_dark_terminal ();
    signed_chart ();
    missing_zero_and_narrow_charts_keep_the_selection_visible ();
    zero_credit_history_uses_a_readable_scale ();
    partial_cells_use_the_midpoint_and_descend_from_the_baseline ();
    oversized_axes_are_hidden_instead_of_truncated ();
    selected_callout_keeps_the_authoritative_daily_total ();
    narrow_long_range_charts_never_truncate_dates ();
    tiny_segments_keep_their_series_color_beside_a_large_day ();
    duplicate_message_dates_render_the_full_other_remainder ();
    seven_day_totals_render_without_selecting_each_bar ();
    narrow_equal_height_totals_remain_separate_numbers () ]

(* ---- executable semantic pins ---- *)
(* plot.rs axis_max readable intervals (upstream cases)
   and normalize.rs has_complete_attribution: in-range
   records need attribution, out-of-range do not, and an
   impossible calendar date is an error. *)
let analytics_navigation_plan_plot_pin =
  let module D = Codex_analytics_dashboard_plot_surface in
  let cases =
    [ (82.0, D.Unit_count, 100.0); (4400.0, D.Unit_credits, 5000.0);
      (4999.0, D.Unit_credits, 5000.0);
      (5001.0, D.Unit_credits, 6000.0); (49.0, D.Unit_count, 50.0);
      (1.0, D.Unit_count, 2.0); (3.0, D.Unit_count, 4.0);
      (1337.0, D.Unit_credits, 1500.0);
      (0.07, D.Unit_credits, 0.08);
      (82.0, D.Unit_relative_usage, 100.0);
      (1.0, D.Unit_tokens, 2.0); (0.0, D.Unit_count, 2.0);
      (0.0, D.Unit_credits, 1.0) ]
  in
  List.for_all
    (fun (peak, unit, expected) -> D.axis_max peak unit = expected)
    cases
  && (let record date attributed =
        { D.ar_date = date; D.ar_has_attribution = attributed }
      in
      D.has_complete_attribution
        [ record "2026-01-09" true ] "2026-01-09" "2026-01-09"
      = Ok true
      && D.has_complete_attribution
           [ record "2026-01-09" false ] "2026-01-09" "2026-01-09"
         = Ok false
      && D.has_complete_attribution
           [ record "2026-01-01" false ] "2026-01-09" "2026-01-09"
         = Ok true
      && D.has_complete_attribution
           [ record "2026-13-09" true ] "2026-01-09" "2026-01-09"
         = Error "Analytics returned an invalid date."
      && D.has_complete_attribution
           [ record "2026-02-30" true ] "2026-01-09" "2026-01-09"
         = Error "Analytics returned an invalid date."
      && D.has_complete_attribution
           [ record "2024-02-29" true ] "2024-02-29" "2024-02-29"
         = Ok true)
