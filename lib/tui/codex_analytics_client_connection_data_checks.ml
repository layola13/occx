(* codex analytics client connection data checks: body transcription.
   Upstream: analytics client, compact, connection, consumer-refresh, dashboard, data and mouse tests
   at 52baeae (41 declarations), as ordered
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

(* ---- src/analytics/client_tests.rs ---- *)

(* src/analytics/client_tests.rs:17 *)
let testServer_decl =
  "pub(in crate::analytics) struct TestServer { pub(in \
      crate::analytics) status: watch::Sender<serde_json::Value>, \
      client: codex_app_server_client::RemoteAppServerClient, }"

(* src/analytics/client_tests.rs:32 *)
let report_requests () =
  scenario
    [ Act "server.received_requests().await.unwrap()" ]

(* src/analytics/client_tests.rs:37 *)
let analytics_rejects_account_and_user_changes_before_requests () =
  scenario
    [ Act "for (account, user) in [(\"account-b\", \"user-a\"), \
          (\"account-a\", \"user-b\")] { let server = \
          MockServer::start().await; let (home, live) = live(&server, \
          \"plus\").await; live.session().await.unwrap(); \
          sign_in(&home.status, account, user, \"plus\"); assert_eq!( \
          live..." ]

(* src/analytics/client_tests.rs:54 *)
let analytics_uses_current_server_credentials_and_retries_once_on_unauthorized () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Setup "let (login, live) = live(&server, \"plus\").await;";
      Act "live.session().await.unwrap();";
      Check "assert_eq!( live.account_label().as_deref(), \
            Some(\"analytics@example.test\") );";
      Act "login .status .send_modify(|auth| auth[\"authToken\"] = \
          json!(\"current-token\"));";
      Act "Mock::given(method(\"GET\")) .and(header(\"authorization\", \
          \"Bearer current-token\")) .and(header(\"chatgpt-account-id\", \
          \"account-a\")) .respond_with(ResponseTemplate::new(/*s*/ \
          401)) .expect(/*r*/ 1) .mount(&server) .await;";
      Act "Mock::given(method(\"GET\")) .and(header(\"authorization\", \
          \"Bearer recovered-access-token\")) \
          .and(header(\"chatgpt-account-id\", \"account-a\")) \
          .respond_with(ResponseTemplate::new(/*s*/ \
          200).set_body_json(json!({\"data\": []}))) .expect(/*r*/ 1) \
          .mount(&server) .aw...";
      Act "live.history(Report::Usage, /*days*/ 7, Grouping::Surface) \
          .await .unwrap();";
      Act "server.verify().await;" ]

(* src/analytics/client_tests.rs:86 *)
let analytics_retries_session_initialization_after_sign_in () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Setup "let (home, live) = live(&server, \"plus\").await;";
      Act "for (key, value) in [ (\"workspace\", json!(null)), \
          (\"authMethod\", json!(\"apikey\")), (\"authToken\", \
          json!(null)), (\"user\", json!(null)), ] { \
          sign_in(&home.status, \"account-a\", \"user-a\", \"plus\"); \
          home.status.send_modify(|auth| auth[key] = value); \
          assert!(live.s...";
      Act "sign_in(&home.status, \"account-a\", \"user-a\", \"plus\");";
      Check "assert_eq!(live.session().await.unwrap().kind, \
            AccountKind::Consumer);" ]

(* src/analytics/client_tests.rs:104 *)
let analytics_matches_app_account_routes_and_parameters () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Act "for (plan, report, grouping, endpoint, extra) in [ ( \"plus\", \
          Report::Usage, Grouping::Model, \
          \"usage/daily-token-usage-breakdown\", vec![(\"group_by\", \
          \"day\")], ), ( \"business\", Report::Usage, \
          Grouping::TokenType, \
          \"usage/daily-workspace-user-token-usage-breakdo..." ]

(* src/analytics/client_tests.rs:297 *)
let analytics_uses_api_response_for_usage_and_turns_availability () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Act "for report in [Report::Usage, Report::Messages] { for status \
          in [403, 404] { server.reset().await; let (_home, live) = \
          live(&server, \"business\").await; \
          Mock::given(method(\"GET\")) \
          .respond_with(ResponseTemplate::new(status)) .expect(/*r*/ 1) \
          .mount(&server) ..." ]

(* src/analytics/client_tests.rs:324 *)
let analytics_reuses_payload_for_grouping_and_rejects_account_changes () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Setup "let (home, live) = live(&server, \"team\").await;";
      Setup "let today = live.end_date.to_string();";
      Act "Mock::given(method(\"GET\")) .and(path( \
          \"/backend-api/wham/usage/daily-workspace-user-token-usage-breakdown\", \
          )) .respond_with( ResponseTemplate::new(/*s*/ \
          200).set_body_json(json!({\"data\": [{ \"date\": today, \
          \"product_surface_usage_values\": {}, \"premium_usage_...";
      Setup "let surface = live .history(Report::Credits, /*days*/ 7, \
            Grouping::Surface) .await .unwrap() .unwrap();";
      Setup "let model = live .history(Report::Credits, /*days*/ 7, \
            Grouping::Model) .await .unwrap() .unwrap();";
      Check "assert_eq!( ( surface.data.last().unwrap().total, \
            model.data.last().unwrap().total ), (12.5, 12.5) );";
      Act "sign_in(&home.status, \"account-a\", \"user-b\", \"team\");";
      Check "assert_eq!( live.history(Report::Credits, /*days*/ 7, \
            Grouping::Model) .await .unwrap_err(), \"Account changed. \
            Press R to refresh Analytics.\" );" ]

(* src/analytics/client_tests.rs:372 *)
let token_model_filter_reuses_the_account_scoped_response () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Setup "let (_home, live) = live(&server, \"business\").await;";
      Setup "let today = live.end_date.to_string();";
      Act "Mock::given(method(\"GET\")) \
          .and(path(\"/backend-api/wham/usage/daily-workspace-user-token-usage-breakdown\")) \
          .respond_with(ResponseTemplate::new(/*s*/ \
          200).set_body_json(json!({\"data\":[{ \"date\":today, \
          \"product_surface_usage_values\": {}, \"groups\":[ \
          {\"dimensio...";
      Setup "let all = live .history(Report::Usage, /*days*/ 7, \
            Grouping::TokenType) .await .unwrap() .unwrap();";
      Setup "let alpha = live .filtered_history( Report::Usage, /*days*/ 7, \
            Grouping::TokenType, Some(\"alpha\"), ) .await .unwrap() \
            .unwrap();";
      Setup "let beta = live .filtered_history( Report::Usage, /*days*/ 7, \
            Grouping::TokenType, Some(\"beta\"), ) .await .unwrap() \
            .unwrap();";
      Check "assert_eq!( (all.data[0].total, alpha.data[0].total, \
            beta.data[0].total), (660.0, 60.0, 600.0) );";
      Check "assert_eq!( live.token_models(), vec![\"beta\".to_string(), \
            \"alpha\".to_string()] );";
      Check "assert_eq!(report_requests(&server).await.len(), 1);" ]

(* src/analytics/client_tests.rs:422 *)
let legacy_usage_falls_back_to_surface_for_attribution_only_groupings () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Setup "let (_home, live) = live(&server, \"plus\").await;";
      Setup "let today = live.end_date.to_string();";
      Act "Mock::given(method(\"GET\")) .respond_with( \
          ResponseTemplate::new(/*s*/ \
          200).set_body_json(json!({\"data\": [{ \"date\": today, \
          \"product_surface_usage_values\": {\"cli\": 12.5} }]})), ) \
          .expect(/*r*/ 1) .mount(&server) .await;";
      Setup "let surface = live .history(Report::Usage, /*days*/ 7, \
            Grouping::Surface) .await .unwrap();";
      Act "for grouping in [Grouping::Feature, Grouping::TaskStart] { let \
          history = live .history(Report::Usage, /*days*/ 7, grouping) \
          .await .unwrap(); assert_eq!((live.attributed_usage(), \
          history), (false, surface.clone())); }";
      Act "server.verify().await;" ]

(* src/analytics/client_tests.rs:450 *)
let invalid_ranges_fail_without_requesting_reports () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Setup "let (_home, live) = live(&server, \"plus\").await;";
      Act "for days in [0, u32::MAX] { assert_eq!( \
          live.history(Report::Usage, days, Grouping::Surface) .await \
          .unwrap_err(), \"Invalid analytics date range.\" ); }";
      Check "assert!(report_requests(&server).await.is_empty());" ]

(* src/analytics/client_tests.rs:465 *)
let unknown_plan_exposes_no_credit_breakdowns () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Setup "let (_home, live) = live(&server, \"unknown\").await;";
      Act "live.session().await.unwrap();";
      Check "assert!(live.credit_groups().is_empty());";
      Check "assert!( live.history(Report::Credits, /*days*/ 7, \
            Grouping::Surface) .await .is_err() );";
      Check "assert!(report_requests(&server).await.is_empty());" ]

(* src/analytics/client_tests.rs:479 *)
let in_flight_account_switch_retains_refresh_guidance () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Setup "let (home, live) = live(&server, \"plus\").await;";
      Setup "let login = home.status.clone();";
      Act "Mock::given(method(\"GET\")) .respond_with(move |_: \
          &wiremock::Request| { sign_in(&login, \"account-b\", \
          \"user-a\", \"plus\"); ResponseTemplate::new(/*s*/ \
          200).set_body_json(json!({\"data\": []})) }) .expect(/*r*/ 1) \
          .mount(&server) .await;";
      Check "assert_eq!( live.history(Report::Usage, /*days*/ 7, \
            Grouping::Surface) .await .unwrap_err(), \"Account changed. \
            Press R to refresh Analytics.\" );";
      Act "server.verify().await;" ]

(* src/analytics/client_tests.rs:501 *)
let missing_breakdowns_remain_unavailable () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Setup "let (_home, live) = live(&server, \"plus\").await;";
      Setup "let today = live.end_date.to_string();";
      Act "Mock::given(method(\"GET\")) .respond_with( \
          ResponseTemplate::new(/*s*/ 200).set_body_json( \
          json!({\"data\": [{\"date\": today, \
          \"product_surface_usage_values\": {}}]}), ), ) .expect(/*r*/ \
          1) .mount(&server) .await;";
      Check "assert_eq!( live.history(Report::Usage, /*days*/ 7, \
            Grouping::Model) .await, Ok(None) );";
      Act "server.verify().await;" ]

(* src/analytics/client_tests.rs:523 *)
let out_of_range_legacy_rows_do_not_disable_attribution () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Setup "let (_home, live) = live(&server, \"plus\").await;";
      Setup "let today = live.end_date.to_string();";
      Act "Mock::given(method(\"GET\")) .respond_with( \
          ResponseTemplate::new(/*s*/ \
          200).set_body_json(json!({\"data\": [ {\"date\": \
          \"2000-01-01\", \"product_surface_usage_values\": {}}, \
          {\"date\": today, \"product_surface_usage_values\": {}, \
          \"attribution\": [{\"thread_source\": \"user...";
      Setup "let history = live .history(Report::Usage, /*days*/ 7, \
            Grouping::Feature) .await .unwrap() .unwrap();";
      Check "assert_eq!( history.data, \
            vec![super::super::models::AccountAnalyticsDay { date: \
            live.end_date, total: 12.0, values: \
            vec![super::super::models::AccountAnalyticsValue { key: \
            \"user\".into(), label: \"Tasks\".into(), value: 12.0, }], }] \
            );";
      Check "assert!(live.attributed_usage());" ]

(* src/analytics/client_tests.rs:558 *)
let invalid_reports_can_retry_without_recreating_the_session () =
  scenario
    [ Act "for plan in [\"plus\", \"business\"] { let server = \
          MockServer::start().await; let (_home, live) = live(&server, \
          plan).await; let requests = \
          Arc::new(std::sync::atomic::AtomicUsize::new(/*v*/ 0)); let \
          count = Arc::clone(&requests); Mock::given(method(\"GET\")) \
          .r..." ]

(* src/analytics/client_tests.rs:592 *)
let invalid_cached_breakdowns_are_evicted_before_retry () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Setup "let (_home, live) = live(&server, \"plus\").await;";
      Setup "let today = live.end_date.to_string();";
      Setup "let attempts = \
            Arc::new(std::sync::atomic::AtomicUsize::new(/*v*/ 0));";
      Setup "let count = Arc::clone(&attempts);";
      Act "Mock::given(method(\"GET\")) .respond_with(move |_: \
          &wiremock::Request| { let model = if count.fetch_add(/*val*/ \
          1, std::sync::atomic::Ordering::SeqCst) == 0 { \
          json!({\"model\": \"alpha\", \"credits\": -1}) } else { \
          json!({\"model\": \"alpha\", \"credits\": 12}) }; Respo...";
      Act "live.history(Report::Usage, /*days*/ 7, Grouping::Surface) \
          .await .unwrap();";
      Check "assert!( live.history(Report::Usage, /*days*/ 7, \
            Grouping::Model) .await .is_err() );";
      Check "assert!( live.history(Report::Usage, /*days*/ 7, \
            Grouping::Model) .await .unwrap() .is_some() );";
      Check "assert_eq!(attempts.load(std::sync::atomic::Ordering::SeqCst), \
            2);";
      Act "server.verify().await;" ]

(* src/analytics/client_tests.rs:630 *)
let connected_view () =
  scenario
    [ Setup "let (server, live) = live(server, plan).await;";
      Setup "let mut view = \
            crate::analytics::AnalyticsView::new(crate::keymap::RuntimeKeymap::default_list());";
      Act "view.open( live.server, \
          crate::tui::FrameRequester::test_dummy(), Vec::new(), \
          live.http, );";
      Act "(server.status, server.client, view)" ]

(* src/analytics/client_tests.rs:651 *)
let live_account_identity_is_visible_and_closing_aborts_pending_loads () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Setup "let (_home, live) = live(&server, \"plus\").await;";
      Act "live.session().await.unwrap();";
      Setup "let mut view = \
            crate::analytics::AnalyticsView::new(crate::keymap::RuntimeKeymap::default_list());";
      Act "view.live = Some(Arc::new(live));";
      Act "view.sections[Section::Usage].history = \
          super::super::data::Load::Error(\"Couldn't load usage. Press R \
          to retry.\".into());";
      Setup "let mut terminal = \
            ratatui::Terminal::new(ratatui::backend::TestBackend::new( \
            /*width*/ 100, /*height*/ 24, )) .unwrap();";
      Act "terminal .draw(|frame| view.render(frame.area(), \
          frame.buffer_mut())) .unwrap();";
      Snapshot "insta::assert_snapshot!(terminal.backend().to_string());";
      Setup "let (draw_tx, _) = \
            tokio::sync::broadcast::channel(/*capacity*/ 1);";
      Setup "let (cancelled_tx, cancelled_rx) = \
            tokio::sync::oneshot::channel::<()>();";
      Act "view.sections[Section::Usage].history = \
          super::super::data::Load::start( async move { let _cancelled = \
          cancelled_tx; std::future::pending().await }, \
          crate::tui::FrameRequester::new(draw_tx), );";
      Act "view.cancel_loads();";
      Check "assert!(cancelled_rx.await.is_err());" ]

(* src/analytics/client_tests.rs:682 *)
let plan_history_rejects_account_change_during_response () =
  scenario
    [ Setup "let server = MockServer::start().await;";
      Act "for status in [200, 404, 503] { server.reset().await; let \
          (home, live) = live(&server, \"plus\").await; let login = \
          home.status.clone(); Mock::given(method(\"GET\")) \
          .and(path(\"/backend-api/wham/usage/plan_limit_history\")) \
          .and(header(\"chatgpt-account-id\", \"acc..." ]

(* src/analytics/client_tests.rs:709 *)
let profile_identity_mod_decl =
  "mod profile_identity;"

(* ---- src/analytics/compact_tests.rs ---- *)

(* src/analytics/compact_tests.rs:5 *)
let report_headlines_and_axes_compact_large_values () =
  scenario
    [ Act "for (section, unit, total, headline) in [ ( Section::Usage, \
          models::AccountAnalyticsUnit::Tokens, 12_280_365_226.0, \
          \"12.3B tokens\", ), ( Section::Plugins, \
          models::AccountAnalyticsUnit::Count, 9_749.0, \"9.7K calls\", \
          ), ( Section::Skills, models::AccountAnaly..." ]

(* ---- src/analytics/connection_tests.rs ---- *)

(* src/analytics/connection_tests.rs:26 *)
let sign_in () =
  scenario
    [ Act "status.send_replace(json!({ \"authMethod\": \"chatgpt\", \
          \"authToken\": \"test-access-token\", \"user\": user, \
          \"workspace\": account, \"plan\": plan }));" ]

(* src/analytics/connection_tests.rs:38 *)
let test_server () =
  scenario
    [ Setup "let (login, status) = watch::channel(Value::Null);";
      Act "sign_in(&login, \"account-a\", \"user-a\", plan);";
      Setup "let listener = \
            TcpListener::bind(\"127.0.0.1:0\").await.unwrap();";
      Setup "let address = listener.local_addr().unwrap();";
      Check "tokio::spawn(async move { let (stream, _) = \
            listener.accept().await.unwrap(); let mut socket = \
            tokio_tungstenite::accept_async(stream).await.unwrap(); let \
            initialize = read(&mut socket).await; \
            assert_eq!(initialize[\"method\"], \"initialize\"); socket \
            .send(Mes...";
      Setup "let client = \
            RemoteAppServerClient::connect(RemoteAppServerConnectArgs { \
            required_human_approval: true, endpoint: \
            RemoteAppServerEndpoint::WebSocket { websocket_url: \
            format!(\"ws://{address}\"), auth_token: None, }, client_name: \
            \"analytics-test\".into(), clien...";
      Act "(login, client)" ]

(* src/analytics/connection_tests.rs:123 *)
let connected_reports_share_an_account_and_recover_profile_errors () =
  scenario
    [ Act "use crate::analytics::data::Load;";
      Act "use crate::analytics::sections::Section;";
      Setup "let http = crate::analytics::test_support::server().await;";
      Setup "let failed_profile = Mock::given(method(\"GET\")) \
            .and(wiremock::matchers::path(\"/backend-api/wham/profiles/me\")) \
            .and(header(\"chatgpt-account-id\", \"account-a\")) \
            .respond_with(ResponseTemplate::new(/*s*/ 503)) .expect(/*r*/ \
            1) .mount_as_scoped(&http) .await;";
      Setup "let (login, _server, mut view) = connected_view(&http, \
            \"enterprise\").await;";
      Act "crate::analytics::test_support::settle(&mut view).await;";
      Check "assert_eq!( view.visible_sections(), &[ Section::Summary, \
            Section::Credits, Section::Usage, Section::Plugins, \
            Section::Skills, ] );";
      Check "assert!(matches!(view.profile, Load::Error(_)));";
      Act "for section in view.visible_sections() { if \
          section.report().is_some() { \
          assert!(view.sections[*section].history.ready().is_some()); } \
          }";
      Act "drop(failed_profile);";
      Setup "let profile = json!({ \"profile\":{\"display_name\":\"Local \
            account\",\"username\":\"local-user\"}, \
            \"stats\":{\"lifetime_tokens\":12345,\"peak_daily_tokens\":12345, \
            \"daily_usage_buckets\":[{\"start_date\":\"2026-09-09\",\"tokens\":12345}]} \
            });";
      Act "Mock::given(method(\"GET\")) \
          .and(wiremock::matchers::path(\"/backend-api/wham/profiles/me\")) \
          .and(header(\"chatgpt-account-id\", \"account-a\")) \
          .respond_with(ResponseTemplate::new(/*s*/ \
          200).set_body_json(profile.clone())) .expect(/*r*/ 1) \
          .mount(&http) .await;";
      Act "view.refresh();";
      Act "crate::analytics::test_support::settle(&mut view).await;";
      Check "assert_eq!( view.profile.ready(), \
            Some(&serde_json::from_value(profile).unwrap()) );";
      Act "for request in http.received_requests().await.unwrap() { \
          assert_eq!( \
          request.headers.get(\"chatgpt-account-id\").unwrap(), \
          \"account-a\" ); }";
      Act "sign_in(&login, \"account-b\", \"user-b\", \"enterprise\");";
      Check "assert!( view.live .as_ref() .unwrap() .history( \
            super::Report::Usage, /*days*/ 7, super::Grouping::Surface ) \
            .await .is_err() );";
      Act "view.poll_reports();";
      Check "assert!(matches!(view.account, Load::Loading(_)));";
      Check "assert!(matches!(view.profile, Load::Unavailable));";
      Check "assert!( view.sections .0 .iter() .all(|section| \
            matches!(section.history, Load::Unavailable)) );";
      Act "crate::analytics::test_support::settle(&mut view).await;";
      Check "assert_eq!( view.account.ready(), \
            Some(&codex_protocol::account::PlanType::Enterprise) );";
      Act "for section in view.visible_sections() { if \
          section.report().is_some() { \
          assert!(view.sections[*section].history.ready().is_some()); } \
          }";
      Act "http.verify().await;";
      Act "view.cancel_loads();" ]

(* src/analytics/connection_tests.rs:216 *)
let account_lookup_failure_recovers_on_refresh_with_the_server_plan () =
  scenario
    [ Act "use crate::analytics::data::Load;";
      Act "use crate::analytics::sections::Section;";
      Setup "let http = crate::analytics::test_support::server().await;";
      Setup "let (login, _server, mut view) = connected_view(&http, \
            \"plus\").await;";
      Act "login.send_modify(|auth| auth[\"usageAccount\"] = \
          json!(\"other-workspace\"));";
      Act "view.refresh();";
      Act "crate::analytics::test_support::settle(&mut view).await;";
      Check "assert!(matches!(view.account, Load::Error(_)));";
      Check "assert!(http.received_requests().await.unwrap().is_empty());";
      Act "sign_in(&login, \"account-a\", \"user-a\", \"enterprise\");";
      Act "Mock::given(method(\"GET\")) \
          .and(wiremock::matchers::path(\"/backend-api/wham/profiles/me\")) \
          .respond_with(ResponseTemplate::new(/*s*/ \
          200).set_body_json(json!({\"stats\": {}}))) .mount(&http) \
          .await;";
      Act "view.handle_key(crossterm::event::KeyEvent::new( \
          crossterm::event::KeyCode::Char('R'), \
          crossterm::event::KeyModifiers::NONE, ));";
      Act "crate::analytics::test_support::settle(&mut view).await;";
      Check "assert_eq!( view.visible_sections(), &[ Section::Summary, \
            Section::Credits, Section::Usage, Section::Plugins, \
            Section::Skills, ] );";
      Check "assert_eq!( view.account.ready(), \
            Some(&codex_protocol::account::PlanType::Enterprise) );";
      Act "for section in view.visible_sections() { if \
          section.report().is_some() { \
          assert!(view.sections[*section].history.ready().is_some()); } \
          }";
      Act "http.verify().await;";
      Act "view.cancel_loads();" ]

(* ---- src/analytics/consumer_refresh_tests.rs ---- *)

(* src/analytics/consumer_refresh_tests.rs:9 *)
let consumer_chats_keep_missing_rows_and_only_offer_known_metrics () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "view.section = Section::Chats;";
      Act "view.tasks = Load::Ready(Chats { rows: vec![ Chat { title: \
          \"Private title from another account\".into(), task: None }, \
          Chat { title: \"Unverified backend row\".into(), task: \
          Some(serde_json::from_value(json!({ \
          \"thread_id\":\"unavailable\", \"data_status\":\"unavaila...";
      Check "assert_eq!(view.task_metrics(), vec![2]);";
      Check "assert_eq!( view.task_rows() .iter() .map(|row| \
            row.title.as_str()) .collect::<Vec<_>>(), vec![ \"Refunded \
            task\", \"Private title from another account\", \"Unverified \
            backend row\" ] );";
      Act "press(&mut view, KeyCode::Down);";
      Act "press(&mut view, KeyCode::Enter);";
      Check "assert_eq!(view.sections[Section::Chats].detail, None);";
      Setup "let hidden = screen(&mut view, /*width*/ 90, /*height*/ 30);";
      Check "assert!(!hidden.contains(\"Private title\") && \
            !hidden.contains(\"Unverified backend row\"));";
      Act "press(&mut view, KeyCode::Up);";
      Act "press(&mut view, KeyCode::Enter);";
      Check "assert!(screen(&mut view, /*width*/ 90, /*height*/ \
            30).contains(\"-0.000004\"));";
      Setup "let chats = match &mut view.tasks { Load::Ready(chats) => \
            chats, _ => unreachable!(), };";
      Act "chats.rows[2] .task .as_mut() .unwrap() .amounts \
          .five_hour_limit_percent = Some(0.0);";
      Act "chats.rows[2] .task .as_mut() .unwrap() .amounts \
          .weekly_limit_percent = Some(125.0);";
      Act "chats.rows.push(Chat { title: \"Plan-covered task\".into(), \
          task: Some(serde_json::from_value(json!({ \
          \"thread_id\":\"plan\", \"data_status\":\"available\", \
          \"usage_source\":\"included_plan\", \
          \"weekly_limit_percent\":12.1,\"five_hour_limit_percent\":null,\"balance_usage_cred...";
      Act "for (raw, expected) in [ (\"0E-10\", \"0.00\"), \
          (\"0.0000000000\", \"0.00\"), (\"-0e+10\", \"0.00\"), \
          (\"1e-1000\", \"1e-1000\"), (\"-1e-1000\", \"-1e-1000\"), \
          (\"1e1000\", \"1e1000\"), (\"12.3\", \"12.30\"), \
          (\"12.3400000000\", \"12.34\"), (\"12.346\", \"12.35\"), \
          (\"2.675\", \"2.68\"), (\"-2.675...";
      Check "assert_eq!(view.task_metrics(), vec![0, 1, 2]);";
      Snapshot "insta::assert_snapshot!( \"consumer_chat_all_metrics\", \
               screen(&mut view, /*width*/ 110, /*height*/ 30) );";
      Act "press(&mut view, KeyCode::Char('s'));";
      Check "assert_eq!(view.task_metric(), 1);" ]

(* src/analytics/consumer_refresh_tests.rs:109 *)
let consumer_chats_show_all_rows_and_collapse_details_before_closing () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "view.section = Section::Chats;";
      Act "view.tasks = Load::Ready(Chats { rows: (0..6).map(|index| Chat \
          { title: format!(\"Task {index}\"), task: \
          Some(serde_json::from_value(json!({ \
          \"thread_id\":format!(\"task-{index}\"), \
          \"data_status\":\"available\", \"usage_source\":\"credits\", \
          \"balance_usage_credits\":inde...";
      Act "screen(&mut view, /*width*/ 120, /*height*/ 42);";
      Act "press(&mut view, KeyCode::End);";
      Act "press(&mut view, KeyCode::Enter);";
      Check "assert_eq!(view.sections[Section::Chats].detail, Some(5));";
      Setup "let content = view .task_lines(/*width*/ 70) .0 .iter() \
            .map(|line| line.to_string().trim_end().to_owned()) \
            .collect::<Vec<_>>() .join(\"\\n\");";
      Check "assert!(content.contains(\"Task 5\") && \
            content.contains(\"Task 0\"));";
      Act "press(&mut view, KeyCode::Esc);";
      Check "assert!(!view.is_done);";
      Act "press(&mut view, KeyCode::Esc);";
      Check "assert!(view.is_done);" ]

(* ---- src/analytics/dashboard_tests.rs ---- *)

(* src/analytics/dashboard_tests.rs:9 *)
let dashboard_focus_uses_marker_and_default_foreground_title () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "view.zoomed = false;";
      Act "for section in [Section::Usage, Section::Activity] { \
          view.section = section; let (lines, _) = \
          view.dashboard_lines(/*width*/ 140, /*height*/ 56); let title \
          = lines .iter() .find(|line| line.spans.iter().any(|span| \
          span.content == \"▸\")) .unwrap(); let marker..." ]

(* src/analytics/dashboard_tests.rs:33 *)
let dashboard_cards_align_and_keep_stable_summary_heights () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "press(&mut view, KeyCode::Char('z'));";
      Setup "let wide = screen(&mut view, /*width*/ 144, /*height*/ 64);";
      Check "assert!(!wide.contains(\"Coverage from\"));";
      Setup "let before = view.dashboard_lines(/*width*/ 140, /*height*/ \
            56);";
      Act "press(&mut view, KeyCode::Left);";
      Act "view.sections[Section::Plugins].history = Load::Error(\"Access \
          denied for this report.\".into());";
      Setup "let after = view.dashboard_lines(/*width*/ 140, /*height*/ \
            56);";
      Check "assert_eq!((before.0.len(), before.1), (after.0.len(), \
            after.1));";
      Setup "let edges = |lines: &[ratatui::text::Line<'_>]| { lines \
            .iter() .enumerate() .filter(|(_, line)| \
            line.to_string().starts_with(['╭', '╰'])) .map(|(index, _)| \
            index) .collect::<Vec<_>>() };";
      Check "assert_eq!(edges(&before.0), edges(&after.0));";
      Act "for width in [1, 4, 40, 100, 140] { assert!( \
          view.dashboard_lines(width, /*height*/ 56) .0 .iter() \
          .all(|line| line.width() <= width) ); }";
      Setup "let narrow = screen(&mut view, /*width*/ 72, /*height*/ 48);";
      Check "assert!(narrow.contains(\"1 Overview\"));";
      Setup "let context = ( view.section, \
            view.sections.0.each_ref().map(|state| state.cursor), \
            view.sections.0.each_ref().map(|state| state.group), );";
      Act "press(&mut view, KeyCode::Enter);";
      Check "assert!(view.zoomed);";
      Check "assert_eq!( context, ( view.section, \
            view.sections.0.each_ref().map(|state| state.cursor), \
            view.sections.0.each_ref().map(|state| state.group) ) );";
      Snapshot "insta::assert_snapshot!(format!(\"{wide}\\n{narrow}\"));" ]

(* src/analytics/dashboard_tests.rs:81 *)
let overview_closes_on_escape_with_retained_day_details () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "press(&mut view, KeyCode::Enter);";
      Check "assert_eq!(view.sections[Section::Usage].detail, Some(6));";
      Act "press(&mut view, KeyCode::Char('z'));";
      Check "assert!(!view.zoomed);";
      Act "press(&mut view, KeyCode::Esc);";
      Check "assert!(view.is_done);" ]

(* ---- src/analytics/data_tests.rs ---- *)

(* src/analytics/data_tests.rs:7 *)
let completed_loads_publish_data_unavailability_and_errors () =
  scenario
    [ Act "for (result, expected) in [ (Ok(Some(7)), (Some(7), None)), \
          (Ok(None), (None, Some(\"No history has been reported.\"))), ( \
          Err(\"temporary failure\".to_string()), (None, \
          Some(\"temporary failure\")), ), ] { let mut load = \
          Load::start(async move { result }, FrameR..." ]

(* src/analytics/data_tests.rs:27 *)
let replacing_a_pending_load_cancels_its_request () =
  scenario
    [ Setup "let (cancelled_tx, cancelled_rx) = oneshot::channel::<()>();";
      Setup "let load = Load::<()>::start( async move { let _cancelled = \
            cancelled_tx; std::future::pending().await }, \
            FrameRequester::test_dummy(), );";
      Act "tokio::task::yield_now().await;";
      Act "drop(load);";
      Check "assert!(cancelled_rx.await.is_err());" ]

(* src/analytics/data_tests.rs:42 *)
let panicking_loads_request_a_frame_and_report_interruption () =
  scenario
    [ Setup "let (draw, mut frames) = \
            tokio::sync::broadcast::channel(/*capacity*/ 1);";
      Setup "let frame = FrameRequester::new(draw);";
      Setup "let mut load = Load::<()>::start(async { panic!(\"report task \
            failed\") }, frame.clone());";
      Setup "let Load::Loading(pending) = &mut load else { unreachable!() \
            };";
      Setup "let _ = (&mut pending.task).await;";
      Act "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ \
          1), frames.recv()) .await .unwrap() .unwrap();";
      Act "load.poll();";
      Check "assert_eq!( load.message(), Some(\"Request interrupted. Press \
            R to retry.\") );" ]

(* src/analytics/data_tests.rs:62 *)
let rpc_errors_do_not_expose_server_diagnostics () =
  scenario
    [ Setup "let error = codex_app_server_client::TypedRequestError::Server \
            { method: \"thread/list\".into(), source: \
            codex_app_server_protocol::JSONRPCErrorError { code: -32603, \
            message: \"Failed opening /private/workspace: \
            token=secret\".into(), data: Some(serde_json::jso...";
      Check "assert_eq!( super::error(error), \"Couldn't load analytics. \
            Press R to retry.\" );" ]

(* src/analytics/data_tests.rs:78 *)
let extended_chat_load_budget_still_times_out_and_can_be_cancelled () =
  scenario
    [ Setup "let (cancelled_tx, cancelled_rx) = oneshot::channel::<()>();";
      Setup "let mut load = Load::<()>::start_with_timeout( async move { \
            let _cancelled = cancelled_tx; std::future::pending().await }, \
            FrameRequester::test_dummy(), \
            std::time::Duration::from_secs(/*secs*/ 90), );";
      Act "tokio::task::yield_now().await;";
      Act "tokio::time::advance(std::time::Duration::from_secs(/*secs*/ \
          31)).await;";
      Act "load.poll();";
      Check "assert!(matches!(load, Load::Loading(_)));";
      Act "tokio::time::advance(std::time::Duration::from_secs(/*secs*/ \
          60)).await;";
      Check "assert!(cancelled_rx.await.is_err());";
      Act "load.poll();";
      Check "assert_eq!(load.message(), Some(\"Request timed out. Press R \
            to retry.\"));" ]

(* src/analytics/data_tests.rs:99 *)
let compact_counts_round_promote_units_and_preserve_small_adjustments () =
  scenario
    [ Setup "let values = [ 0.0, 959.0, 1_000.0, 9_749.0, 2_901.0, \
            12_280_365_226.0, 142_300_000_000.0, 999_999.0, 999_999_999.0, \
            -1_250.0, -0.000004, 1_200_000_000_000.0, ];";
      Check "assert_eq!( values.map(compact_amount), [ \"0\", \"959\", \
            \"1K\", \"9.7K\", \"2.9K\", \"12.3B\", \"142.3B\", \"1M\", \
            \"1B\", \"-1.3K\", \"-0.000004\", \"1.2T\" ] \
            .map(str::to_string) );" ]

(* ---- src/analytics/mouse_tests.rs ---- *)

(* src/analytics/mouse_tests.rs:14 *)
let mouse_at () =
  scenario
    [ Act "view.handle_mouse(MouseEvent { kind, column: area.x, row: \
          area.y, modifiers: KeyModifiers::NONE, });" ]

(* src/analytics/mouse_tests.rs:24 *)
let mouse_routing_keeps_clipped_tabs_and_refresh_targets_account_scoped () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "screen(&mut view, /*width*/ 100, /*height*/ 24);";
      Setup "let plugins = |view: &AnalyticsView| { view.tab_hits .iter() \
            .find(|(section, _)| *section == Section::Plugins) .unwrap() \
            .1 };";
      Setup "let tab = plugins(&view);";
      Setup "let mut tui = \
            crate::tui::test_support::make_test_tui().unwrap();";
      Act "view.handle_event( &mut tui, TuiEvent::Mouse(MouseEvent { \
          kind: MouseEventKind::Down(MouseButton::Left), column: tab.x, \
          row: tab.y, modifiers: KeyModifiers::NONE, }), ) .unwrap();";
      Check "assert_eq!(view.section, Section::Plugins);";
      Act "screen(&mut view, /*width*/ 20, /*height*/ 12);";
      Setup "let tab = plugins(&view);";
      Act "mouse_at(&mut view, MouseEventKind::Down(MouseButton::Left), \
          tab);";
      Check "assert_eq!(view.section, Section::Plugins);";
      Act "screen(&mut view, /*width*/ 20, /*height*/ 12);";
      Setup "let (_, chevron) = view.tab_hits[0];";
      Act "mouse_at(&mut view, MouseEventKind::Down(MouseButton::Left), \
          chevron);";
      Check "assert_eq!(view.section, Section::Activity);";
      Act "screen(&mut view, /*width*/ 100, /*height*/ 24);";
      Setup "let targets = view.control_hits.clone();";
      Check "assert!(!targets.is_empty());";
      Setup "let before = (view.section, view.ranges);";
      Act "press(&mut view, KeyCode::Char('R'));";
      Act "for (_, rect) in targets { mouse_at(&mut view, \
          MouseEventKind::Down(MouseButton::Left), rect); }";
      Check "assert_eq!((view.section, view.ranges), before);";
      Check "assert!(matches!(view.account, Load::Unavailable));" ]

(* src/analytics/mouse_tests.rs:69 *)
let clipped_controls_ignore_remapped_keys_and_obsolete_frames () =
  scenario
    [ Setup "let mut config = TuiKeymap::default();";
      Act "config.list.cancel = \
          Some(KeybindingsSpec::One(KeybindingSpec(\"r\".into())));";
      Act "config.list.accept = Some(KeybindingsSpec::Many(Vec::new()));";
      Act "config.list.move_left = \
          Some(KeybindingsSpec::Many(Vec::new()));";
      Act "config.list.move_right = \
          Some(KeybindingsSpec::Many(Vec::new()));";
      Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "view.keymap = \
          RuntimeKeymap::from_config(&config).unwrap().list.clone();";
      Act "screen(&mut view, /*width*/ 100, /*height*/ 24);";
      Setup "let (_, range) = *view .control_hits .iter() .find(|(control, \
            _)| *control == Control::Range) .unwrap();";
      Act "mouse_at(&mut view, MouseEventKind::Down(MouseButton::Left), \
          range);";
      Check "assert_eq!( ( view.ranges[view.range_group(Section::Usage) as \
            usize], view.is_done ), (1, false) );";
      Act "press(&mut view, KeyCode::Char('z'));";
      Act "screen(&mut view, /*width*/ 100, /*height*/ 24);";
      Setup "let (_, dashboard) = *view .control_hits .iter() \
            .find(|(control, _)| *control == Control::Dashboard) \
            .unwrap();";
      Act "mouse_at( &mut view, MouseEventKind::Down(MouseButton::Left), \
          dashboard, );";
      Check "assert!(view.zoomed);";
      Act "view.select_section(Section::Plan);";
      Act "view.plan.cursor = [2, 4];";
      Setup "let retained = view.plan.cursor;";
      Act "for width in [58, 14] { view.plan.window = 0; screen(&mut \
          view, width, /*height*/ 20); let (_, hit) = *view \
          .control_hits .iter() .find(|(control, _)| *control == \
          Control::PlanWindow) .unwrap(); mouse_at( &mut view, \
          MouseEventKind::Down(MouseButton::Left), ..." ]

(* src/analytics/mouse_tests.rs:149 *)
let wheel_scrolls_only_the_painted_body_within_its_bounds () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "view.follow_selection = false;";
      Act "screen(&mut view, /*width*/ 58, /*height*/ 12);";
      Check "assert!(view.max_scroll > 3);";
      Setup "let body = view.body_area;";
      Setup "let tab = view.tab_hits[0].1;";
      Act "mouse_at(&mut view, MouseEventKind::ScrollDown, tab);";
      Check "assert_eq!(view.scroll_offset(), 0);";
      Act "mouse_at(&mut view, MouseEventKind::ScrollDown, body);";
      Check "assert_eq!(view.scroll_offset(), 3);";
      Act "*view.scroll_offset_mut() = view.max_scroll;";
      Act "mouse_at(&mut view, MouseEventKind::ScrollDown, body);";
      Check "assert_eq!(view.scroll_offset(), view.max_scroll);";
      Act "mouse_at(&mut view, MouseEventKind::ScrollUp, body);";
      Check "assert_eq!(view.scroll_offset(), view.max_scroll - 3);";
      Check "assert!(!view.follow_selection);";
      Setup "let reading = view.scroll_offset();";
      Act "press(&mut view, KeyCode::Char('?'));";
      Act "mouse_at(&mut view, MouseEventKind::ScrollDown, body);";
      Check "assert_eq!(view.scroll_offset(), 0);";
      Act "screen(&mut view, /*width*/ 58, /*height*/ 12);";
      Setup "let help_body = view.body_area;";
      Act "mouse_at(&mut view, MouseEventKind::ScrollDown, help_body);";
      Check "assert_eq!(view.scroll_offset(), 3);";
      Act "press(&mut view, KeyCode::Esc);";
      Check "assert_eq!(view.scroll_offset(), reading);" ]

let all_scenarios =
  [ report_requests ();
    analytics_rejects_account_and_user_changes_before_requests ();
    analytics_uses_current_server_credentials_and_retries_once_on_unauthorized ();
    analytics_retries_session_initialization_after_sign_in ();
    analytics_matches_app_account_routes_and_parameters ();
    analytics_uses_api_response_for_usage_and_turns_availability ();
    analytics_reuses_payload_for_grouping_and_rejects_account_changes ();
    token_model_filter_reuses_the_account_scoped_response ();
    legacy_usage_falls_back_to_surface_for_attribution_only_groupings ();
    invalid_ranges_fail_without_requesting_reports ();
    unknown_plan_exposes_no_credit_breakdowns ();
    in_flight_account_switch_retains_refresh_guidance ();
    missing_breakdowns_remain_unavailable ();
    out_of_range_legacy_rows_do_not_disable_attribution ();
    invalid_reports_can_retry_without_recreating_the_session ();
    invalid_cached_breakdowns_are_evicted_before_retry ();
    connected_view ();
    live_account_identity_is_visible_and_closing_aborts_pending_loads ();
    plan_history_rejects_account_change_during_response ();
    report_headlines_and_axes_compact_large_values ();
    sign_in ();
    test_server ();
    connected_reports_share_an_account_and_recover_profile_errors ();
    account_lookup_failure_recovers_on_refresh_with_the_server_plan ();
    consumer_chats_keep_missing_rows_and_only_offer_known_metrics ();
    consumer_chats_show_all_rows_and_collapse_details_before_closing ();
    dashboard_focus_uses_marker_and_default_foreground_title ();
    dashboard_cards_align_and_keep_stable_summary_heights ();
    overview_closes_on_escape_with_retained_day_details ();
    completed_loads_publish_data_unavailability_and_errors ();
    replacing_a_pending_load_cancels_its_request ();
    panicking_loads_request_a_frame_and_report_interruption ();
    rpc_errors_do_not_expose_server_diagnostics ();
    extended_chat_load_budget_still_times_out_and_can_be_cancelled ();
    compact_counts_round_promote_units_and_preserve_small_adjustments ();
    mouse_at ();
    mouse_routing_keeps_clipped_tabs_and_refresh_targets_account_scoped ();
    clipped_controls_ignore_remapped_keys_and_obsolete_frames ();
    wheel_scrolls_only_the_painted_body_within_its_bounds () ]

(* ---- executable semantic pins ---- *)
(* sections/client rules: 7/30-day ranges with the 23-day
   cursor shift, chats timeouts by account kind, cursor
   clamping, and the consumer usage-group clamp. *)
let analytics_client_connection_data_pin =
  let module C = Codex_analytics_report_sections_client_surface in
  C.section_range_days 0 = 7
  && C.section_range_days 1 = 30
  && C.change_range_cursor ~range:1 ~cursor:2 = 25
  && C.change_range_cursor ~range:0 ~cursor:2 = 0
  && C.chats_timeout_seconds ~business:true = 90
  && C.chats_timeout_seconds ~business:false = 120
  && C.clamp_chats_cursor ~cursor:9 ~rows:3 = 2
  && C.clamp_chats_cursor ~cursor:9 ~rows:0 = 0
  && C.clamp_usage_group ~business:false
       ~consumer_attribution:false ~group:1
     = 0
  && C.clamp_usage_group ~business:false
       ~consumer_attribution:false ~group:2
     = 2
  && C.usage_group_choices ~business:true = [ 6; 2 ]
