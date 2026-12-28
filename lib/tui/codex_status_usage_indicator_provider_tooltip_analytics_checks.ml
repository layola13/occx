(* codex status usage indicator provider tooltip analytics checks: body transcription.
   Upstream: status thread-usage, status-indicator effects/timer, statusline-provider discovery/inventory, tooltip keybinding and root analytics tests
   at 52baeae (45 declarations), as ordered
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

(* ---- src/status/thread_usage_tests.rs ---- *)

(* src/status/thread_usage_tests.rs:9 *)
let thread_usage_breakdown_groups_aggregate_model_credit_percentages () =
  scenario
    [ Setup "let group = ThreadUsageBreakdownGroup { model: \
            Some(\"gpt-5.4\".to_string()), reasoning_effort: Some(\"high\".to_string()), \
            speed: Some(\"fast\".to_string()), estimated_usage_credits_micros: \
            30_000_000, net_new_input_tokens: Some(60), cached_input_tokens: Some(10), \
            input_tokens: Some(70), output_tokens: Some(20), total_to...";
      Setup "let groups = vec![ group.clone(), ThreadUsageBreakdownGroup { \
            reasoning_effort: Some(\"medium\".to_string()), speed: \
            Some(\"standard\".to_string()), estimated_usage_credits_micros: 10_000_000, \
            ..group.clone() }, ThreadUsageBreakdownGroup { model: \
            Some(\"gpt-5-mini\".to_string()), reasoning_effort: \
            Some(\"low\".to_string()),...";
      Check "assert_eq!( grouped_usage(&groups, BreakdownDimension::Model), \
            Some(\"GPT-5.4 80%, GPT-5 Mini 20%\".to_string()) );";
      Check "assert_eq!( grouped_usage(&groups, BreakdownDimension::Reasoning), \
            Some(\"Light 20%, Medium 20%, High 60%\".to_string()) );";
      Check "assert_eq!( grouped_usage(&groups, BreakdownDimension::Speed), Some(\"Fast \
            mode 60%, Standard 40%\".to_string()) );" ]

(* src/status/thread_usage_tests.rs:53 *)
let thread_usage_credit_formatting_rounds_to_one_decimal_place () =
  scenario
    [ Check "assert_eq!(format_credit_micros(/*micros*/ 0), \"0\");";
      Check "assert_eq!(format_credit_micros(/*micros*/ 400_000), \"0.4\");";
      Check "assert_eq!(format_credit_micros(/*micros*/ 5_200_000), \"5.2\");";
      Check "assert_eq!(format_credit_micros(/*micros*/ 5_240_000), \"5.2\");";
      Check "assert_eq!(format_credit_micros(/*micros*/ 5_250_000), \"5.3\");";
      Check "assert_eq!(format_credit_micros(/*micros*/ 46_000_000), \"46\");";
      Check "assert_eq!(format_credit_micros(/*micros*/ 1_240_000_000), \"1.2K\");";
      Check "assert_eq!(format_credit_micros(/*micros*/ 12_400_000_000), \"12.4K\");" ]

(* src/status/thread_usage_tests.rs:65 *)
let thread_usage_model_names_match_desktop_display_names () =
  scenario
    [ Check "assert_eq!(format_model_display_name(\"gpt-5.4\"), \"GPT-5.4\");";
      Check "assert_eq!(format_model_display_name(\"gpt-5-mini\"), \"GPT-5 Mini\");";
      Check "assert_eq!(format_model_display_name(\"gpt-5.6-sol\"), \"GPT-5.6 Sol\");";
      Check "assert_eq!(format_model_display_name(\"examplemodel\"), \"examplemodel\");" ]

(* ---- src/status_indicator_widget/effects_tests.rs ---- *)

(* src/status_indicator_widget/effects_tests.rs:9 *)
let render_heading_at () =
  scenario
    [ Act "with_test_default_colors( DefaultColors { fg: (240, 240, 240), bg: (16, 16, \
            16), }, || { self.prepare_frame(now); Line::from(self.header_spans(now, \
            /*columns*/ 80)).to_string() }, )" ]

(* src/status_indicator_widget/effects_tests.rs:24 *)
let hook_status_reflows_at_the_prepared_frame () =
  scenario
    [ Snapshot "with_test_default_colors( DefaultColors { fg: (240, 240, 240), bg: (16, \
            16, 16), }, || { let (tx, _rx) = tokio::sync::mpsc::unbounded_channel(); let \
            mut row = StatusIndicatorWidget::new( AppEventSender::new(tx), \
            FrameRequester::test_dummy(), /*animations_enabled*/ true, \
            codex_config::types::TuiEffects { progress: fa..." ]

(* src/status_indicator_widget/effects_tests.rs:79 *)
let shimmer_and_progress_are_independent_and_obey_master_switch () =
  scenario
    [ Snapshot "with_test_default_colors( DefaultColors { fg: (240, 240, 240), bg: (16, \
            16, 16), }, || { let mut snapshots = Vec::new(); for (animations, shimmer, \
            progress) in [ (true, false, false), (true, false, true), (true, true, \
            false), (false, true, true), ] { let (tx, _rx) = \
            tokio::sync::mpsc::unbounded_channel::<AppEvent>()..." ]

(* ---- src/status_indicator_widget/timer_tests.rs ---- *)

(* src/status_indicator_widget/timer_tests.rs:5 *)
let next_tick_tracks_the_displayed_clock_through_pauses_and_phase_overrides () =
  scenario
    [ Setup "let mut timer = StatusTimer::default();";
      Act "timer.pause_at(timer.last_resume_at + Duration::from_millis(250));";
      Setup "let now = timer.last_resume_at + Duration::from_secs(10);";
      Check "assert_eq!(timer.next_tick_delay(now), None);";
      Act "timer.display_started_at = Some(now - Duration::from_millis(800));";
      Check "assert_eq!(timer.next_tick_delay(now), Some(Duration::from_millis(200)));";
      Act "timer.display_started_at = None;";
      Act "timer.resume_at(now);";
      Check "assert_eq!(timer.next_tick_delay(now), Some(Duration::from_millis(750)));" ]

(* src/status_indicator_widget/timer_tests.rs:20 *)
let pauses_and_resumes_without_counting_wait_time () =
  scenario
    [ Setup "let baseline = Instant::now();";
      Setup "let mut timer = StatusTimer { last_resume_at: baseline, \
            ..StatusTimer::default() };";
      Act "timer.pause_at(baseline + Duration::from_secs(5));";
      Act "timer.pause_at(baseline + Duration::from_secs(8));";
      Check "assert_eq!( timer.elapsed_at(baseline + Duration::from_secs(10)), \
            Duration::from_secs(5) );";
      Act "timer.resume_at(baseline + Duration::from_secs(10));";
      Act "timer.resume_at(baseline + Duration::from_secs(12));";
      Check "assert_eq!( timer.elapsed_at(baseline + Duration::from_secs(13)), \
            Duration::from_secs(8) );";
      Act "timer.reset(Duration::from_secs(24));";
      Check "assert_eq!( timer.elapsed_at(timer.last_resume_at), Duration::from_secs(24) );";
      Act "timer.pause_at(timer.last_resume_at);";
      Act "timer.reset(Duration::ZERO);";
      Check "assert_eq!( timer.elapsed_at(timer.last_resume_at + \
            Duration::from_secs(/*secs*/ 120)), Duration::ZERO );" ]

(* ---- src/statusline_provider/discovery_tests.rs ---- *)

(* src/statusline_provider/discovery_tests.rs:26 *)
let call_decl =
  "enum Call<'a> { Page(Option<&'a str>), Global(&'a str), }"

(* src/statusline_provider/discovery_tests.rs:116 *)
let assert_uri () =
  scenario
    [ Check "assert_eq!(catalog(update), (server.into(), vec![uri.to_owned()]));" ]

(* src/statusline_provider/discovery_tests.rs:121 *)
let a_fast_inventory_publishes_each_server_without_named_probes () =
  scenario
    [ Setup "let (client, mut peer) = Peer::connect();";
      Setup "let known = [\"ready\", \"empty\", \
            \"failed\"].map(McpServerName::from).into();";
      Setup "let mut updates = refresh_statusline_providers(client, known);";
      Setup "let [first] = peer.expect([Page(None)]).await;";
      Act "tokio::time::advance(Duration::from_millis(1500)).await;";
      Setup "let mut failed = row(\"failed\", /*uri*/ None);";
      Act "failed[\"toolsError\"] = json!(\"offline\");";
      Act "reply_page( first, &[row(\"ready\", Some(URI)), row(\"empty\", /*uri*/ None), \
            failed], Some(\"next\"), );";
      Check "assert_uri(updates.next().await, \"ready\", URI);";
      Check "assert_eq!(catalog(updates.next().await), (\"empty\".into(), vec![]));";
      Check "assert!( matches!(updates.next().await, Some(Server(name, Err(Request(e)))) \
            if name.as_str() == \"failed\" && e.to_string() == \"offline\") );";
      Setup "let [last] = peer.expect([Page(Some(\"next\"))]).await;";
      Act "reply_page(last, &[], /*next*/ None);";
      Check "assert!(updates.next().await.is_none());" ]

(* src/statusline_provider/discovery_tests.rs:146 *)
let late_inventory_frees_probe_slots_and_keeps_discovering_servers () =
  scenario
    [ Setup "let (client, mut peer) = Peer::connect();";
      Setup "let known = [\"a\", \"b\", \"c\", \"d\", \"e\", \"queued\"] \
            .map(McpServerName::from) .into();";
      Setup "let start = Instant::now();";
      Setup "let mut updates = refresh_statusline_providers(client, known);";
      Setup "let [first] = peer.expect([Page(None)]).await;";
      Setup "let [a, b, c, d] = peer .expect([Global(\"a\"), Global(\"b\"), \
            Global(\"c\"), Global(\"d\")]) .await;";
      Check "assert_eq!(Instant::now() - start, INVENTORY_HEAD_START);";
      Check "assert!(matches!( peer.0.try_recv(), Err(mpsc::error::TryRecvError::Empty) ));";
      Act "reply_page( first, &[row(\"b\", Some(URI)), row(\"queued\", Some(URI))], \
            Some(\"next\"), );";
      Check "assert_uri(updates.next().await, \"b\", URI);";
      Check "assert_uri(updates.next().await, \"queued\", URI);";
      Setup "let [e, last] = peer.expect([Global(\"e\"), Page(Some(\"next\"))]).await;";
      Check "assert!(b.is_closed());";
      Check "assert_eq!(Instant::now() - start, INVENTORY_HEAD_START);";
      Act "for (name, probe) in [(\"a\", a), (\"c\", c), (\"d\", d), (\"e\", e)] { \
            reply_page(probe, &[row(name, Some(URI))], /*next*/ None); \
            assert_uri(updates.next().await, name, URI); }";
      Act "reply_page( last, &[row(\"e\", Some(\"ui://old/e\")), row(\"new-plugin\", \
            Some(URI))], /*next*/ None, );";
      Check "assert_uri(updates.next().await, \"new-plugin\", URI);";
      Check "assert!(updates.next().await.is_none());" ]

(* src/statusline_provider/discovery_tests.rs:187 *)
let a_late_page_preserves_completed_probes_and_unanswered_names_time_out () =
  scenario
    [ Setup "let (client, mut peer) = Peer::connect();";
      Setup "let known = [\"empty\", \"failed\", \"slow\"].map(McpServerName::from).into();";
      Setup "let start = Instant::now();";
      Setup "let mut updates = refresh_statusline_providers(client, known);";
      Setup "let [page, empty, failed, _slow] = peer .expect([ Page(None), \
            Global(\"empty\"), Global(\"failed\"), Global(\"slow\"), ]) .await;";
      Act "reply_page(empty, &[], /*next*/ None);";
      Check "assert_eq!(catalog(updates.next().await), (\"empty\".into(), vec![]));";
      Setup "let mut error = row(\"failed\", /*uri*/ None);";
      Act "error[\"toolsError\"] = json!(\"no catalog\");";
      Act "reply_page(failed, &[error], /*next*/ None);";
      Check "assert!( matches!(updates.next().await, Some(Server(name, Err(Request(e)))) \
            if name.as_str() == \"failed\" && e.to_string() == \"no catalog\") );";
      Act "reply_page( page, &[row(\"empty\", Some(URI)), row(\"failed\", Some(URI))], \
            /*next*/ None, );";
      Check "assert!( matches!(updates.next().await, Some(Server(name, Err(TimedOut))) \
            if name.as_str() == \"slow\") );";
      Check "assert!(updates.next().await.is_none());";
      Check "assert_eq!(Instant::now() - start, LOOKUP_TIMEOUT);" ]

(* src/statusline_provider/discovery_tests.rs:223 *)
let a_cold_picker_and_configured_provider_have_independent_deadlines () =
  scenario
    [ Setup "let (client, mut peer) = Peer::connect();";
      Setup "let start = Instant::now();";
      Setup "let mut picker = refresh_statusline_providers(client.clone(), Vec::new());";
      Setup "let [_inventory] = peer.expect([Page(None)]).await;";
      Act "tokio::time::advance(Duration::from_secs(1)).await;";
      Setup "let selected_start = Instant::now();";
      Setup "let selected = tokio::spawn(async move { let cwd = \
            PathUri::parse(\"file:///workspace\").unwrap(); let id = ProviderId { \
            server: \"weather\".into(), tool: \"footer\".into(), }; \
            ResolvedStatuslineProvider::lookup( &client, ThreadId::new(), &cwd, \
            ProviderSelection::Saved(&id), selected_start + LOOKUP_TIMEOUT, ) .await });";
      Setup "let config = peer.config(\"/workspace\").await;";
      Act "tokio::time::advance(Duration::from_secs(2)).await;";
      Act "reply(config, json!({\"config\":{},\"layers\":[]}));";
      Setup "let [_global] = peer.expect([Global(\"weather\")]).await;";
      Check "assert!(matches!( picker.next().await, Some(InventoryFailed(TimedOut)) ));";
      Check "assert!(picker.next().await.is_none());";
      Check "assert_eq!(Instant::now() - start, LOOKUP_TIMEOUT);";
      Check "assert!(matches!(selected.await.unwrap(), Err(TimedOut)));";
      Check "assert_eq!(Instant::now() - selected_start, LOOKUP_TIMEOUT);" ]

(* src/statusline_provider/discovery_tests.rs:260 *)
let closing_cancels_requests_and_reopening_reads_the_current_inventory () =
  scenario
    [ Setup "let (client, mut peer) = Peer::connect();";
      Setup "let mut first = refresh_statusline_providers(client.clone(), \
            vec![\"calendar\".into(), \"slow\".into()]);";
      Setup "let [mut inventory, calendar, mut probe] = peer .expect([Page(None), \
            Global(\"calendar\"), Global(\"slow\")]) .await;";
      Act "reply_page(calendar, &[row(\"calendar\", Some(URI))], /*next*/ None);";
      Check "assert_uri(first.next().await, \"calendar\", URI);";
      Act "drop(first);";
      Act "tokio::join!(inventory.closed(), probe.closed());";
      Setup "let mut reopened = refresh_statusline_providers(client, \
            vec![\"calendar\".into()]);";
      Setup "let [page] = peer.expect([Page(None)]).await;";
      Setup "let new_uri = \"ui://calendar/changed\";";
      Act "reply_page(page, &[row(\"calendar\", Some(new_uri))], /*next*/ None);";
      Check "assert_uri(reopened.next().await, \"calendar\", new_uri);";
      Check "assert!(reopened.next().await.is_none());" ]

(* src/statusline_provider/discovery_tests.rs:281 *)
let completed_inventory_probes_a_missing_cached_name_immediately () =
  scenario
    [ Setup "let (client, mut peer) = Peer::connect();";
      Setup "let start = Instant::now();";
      Setup "let mut updates = refresh_statusline_providers(client, \
            vec![\"removed\".into()]);";
      Setup "let [page] = peer.expect([Page(None)]).await;";
      Act "reply_page(page, &[], /*next*/ None);";
      Setup "let [removed] = peer.expect([Global(\"removed\")]).await;";
      Act "reply_page(removed, &[], /*next*/ None);";
      Check "assert_eq!(catalog(updates.next().await), (\"removed\".into(), vec![]));";
      Check "assert!(updates.next().await.is_none());";
      Check "assert_eq!(Instant::now(), start);" ]

(* src/statusline_provider/discovery_tests.rs:295 *)
let repeated_inventory_cursor_reports_failure_after_the_first_catalog () =
  scenario
    [ Setup "let (client, mut peer) = Peer::connect();";
      Setup "let mut updates = refresh_statusline_providers(client, Vec::new());";
      Setup "let [first] = peer.expect([Page(None)]).await;";
      Act "reply_page(first, &[row(\"plugin\", Some(URI))], Some(\"again\"));";
      Check "assert_uri(updates.next().await, \"plugin\", URI);";
      Setup "let [second] = peer.expect([Page(Some(\"again\"))]).await;";
      Act "reply_page( second, &[row(\"plugin\", Some(\"ui://different/footer\"))], \
            Some(\"again\"), );";
      Check "assert!( matches!(updates.next().await, \
            Some(InventoryFailed(Request(error))) if error.to_string() == \"MCP \
            inventory repeated a cursor\") );";
      Check "assert!(updates.next().await.is_none());" ]

(* ---- src/statusline_provider/inventory_tests.rs ---- *)

(* src/statusline_provider/inventory_tests.rs:20 *)
let global_inventory_ignores_the_startup_projects_overrides () =
  scenario
    [ Setup "let temp = tempfile::tempdir()?;";
      Setup "let home = temp.path().join(\"home\");";
      Setup "let project = temp.path().join(\"project\");";
      Act "std::fs::create_dir_all(&home)?;";
      Act "std::fs::create_dir_all(project.join(\".git\"))?;";
      Act "std::fs::write(project.join(\".git/HEAD\"), \"ref: refs/heads/main\\n\")?;";
      Act "std::fs::create_dir(project.join(\".codex\"))?;";
      Setup "let package = home.join(\"plugins/cache/local/daily/local\");";
      Act "std::fs::create_dir_all(package.join(\".codex-plugin\"))?;";
      Act "std::fs::write( package.join(\".codex-plugin/plugin.json\"), \
            r#\"{\"name\":\"daily\"}\"#, )?;";
      Setup "let missing = temp.path().join(\"missing-mcp-fixture\");";
      Act "std::fs::write( package.join(\".mcp.json\"), json!({\"mcpServers\":{ \
            \"implicit-calendar\":{\"command\":missing} }}) .to_string(), )?;";
      Setup "let command = toml::Value::String(missing.to_string_lossy().into_owned());";
      Setup "let replacement = toml::Value::String( temp.path() \
            .join(\"missing-project-fixture\") .to_string_lossy() .into_owned(), );";
      Setup "let trusted = toml::Value::String(project.to_string_lossy().into_owned());";
      Act "std::fs::write( home.join(\"config.toml\"), format!( r#\" \
            [projects.{trusted}] trust_level = \"trusted\" [features] plugins = true \
            remote_plugin = false [plugins.\"daily@local\"] enabled = true \
            [mcp_servers.calendar] command = {command} \"# ), )?;";
      Act "std::fs::write( project.join(\".codex/config.toml\"), format!( r#\" \
            [mcp_servers.calendar] command = {replacement} [mcp_servers.project_only] \
            command = {replacement} [mcp_servers.implicit-calendar] command = \
            {replacement} \"# ), )?;";
      Setup "let config = ConfigBuilder::default() .codex_home(home.clone()) \
            .harness_overrides(ConfigOverrides { cwd: Some(project.clone()), \
            ..Default::default() }) .build() .await?;";
      Check "assert!(config.mcp_servers.get().contains_key(\"project_only\"));";
      Setup "let session = Box::pin(crate::start_app_server_for_picker( \
            BackendId::new(), &config, &AppServerTarget::Embedded, \
            vec![(\"mcp_servers.cli-weather.command\".into(), command)], \
            LoaderOverrides::without_managed_config_for_tests(), \
            Arc::new(EnvironmentManager::default_for_tests()), )) .await?;";
      Setup "let client = session.request_handle();";
      Setup "let servers = global_pages(&client).try_concat().await?;";
      Setup "let daily = PluginId::parse(\"daily@local\")?;";
      Setup "let identities = servers .iter() .map(|s| (s.name.as_str(), \
            s.plugin_id.as_ref())) .collect::<Vec<_>>();";
      Check "assert_eq!( identities, [ (\"calendar\", None), (\"cli-weather\", None), \
            (\"implicit-calendar\", Some(&daily)) ] );";
      Act "session.shutdown().await?;";
      Act "Ok(())" ]

(* src/statusline_provider/inventory_tests.rs:117 *)
let global_pages_preserve_catalogs_and_skip_hosted_or_unidentified_transports () =
  scenario
    [ Setup "let (client, mut commands) = test_client();";
      Setup "let host = async { let tool = \
            json!({\"name\":\"forecast\",\"inputSchema\":{}}); let direct = \
            row(\"cli-weather\", vec![tool.clone()]); let mut plugin = row(\"planner\", \
            vec![tool]); plugin[\"pluginId\"] = json!(\"work@local\"); let mut hosted = \
            row(\"hosted\", vec![]); hosted[\"httpOrigin\"] = \
            json!(\"https://example.test\"); let mut ...";
      Setup "let (servers, ()) = tokio::join!(global_pages(&client).try_concat(), host);";
      Setup "let catalogs = servers? .into_iter() .map(|s| { ( s.name, s.plugin_id, \
            s.tools.map(|tools| tools.into_keys().collect::<Vec<_>>()), ) }) \
            .collect::<Vec<_>>();";
      Check "assert_eq!( catalogs, [ (\"cli-weather\".into(), None, \
            Ok(vec![\"forecast\".to_owned()])), ( \"planner\".into(), \
            Some(PluginId::parse(\"work@local\")?), Ok(vec![\"forecast\".to_owned()]) ), \
            (\"failed\".into(), None, Err(\"connection refused\".to_owned())), ] );";
      Act "Ok(())" ]

(* src/statusline_provider/inventory_tests.rs:172 *)
let targeted_inventory_rejects_another_server () =
  scenario
    [ Setup "let (client, mut commands) = test_client();";
      Setup "let name = \"calendar\".into();";
      Setup "let other = row(\"other\", vec![json!({\"name\":\"footer\",\"inputSchema\": \
            {}})]);";
      Setup "let (result, ()) = tokio::join!( server(&client, &name, /*thread*/ None), \
            reply( &mut commands, \"mcpServerStatus/list\", \
            json!({\"threadId\":null,\"serverName\":\"calendar\",\"connectorId\":null,\" \
            environmentId\":null, \"detail\":\"toolsAndAuthOnly\",\"cursor\":null,\"limi \
            t\":null}), json!({\"data\":[other],\"nextCursor\":null}), ) );";
      Check "assert_eq!( result.unwrap_err().to_string(), \"targeted MCP inventory did \
            not identify the requested server\" );" ]

(* ---- src/statusline_provider/test_support.rs ---- *)

(* src/statusline_provider/test_support.rs:16 *)
let requests_decl =
  "pub(super) type Requests = mpsc::Receiver<CloudCommand>;"

(* src/statusline_provider/test_support.rs:18 *)
let test_client () =
  scenario
    [ Setup "let (cloud, commands, _events) = CloudClient::channel(/*capacity*/ 8);";
      Act "(AppServerClient::Cloud(cloud).request_handle(), commands)" ]

(* ---- src/tooltips/keybinding_tests.rs ---- *)

(* src/tooltips/keybinding_tests.rs:9 *)
let configured_shortcut_tips_render_at_narrow_width () =
  scenario
    [ Setup "let config = serde_json::from_value(json!({ \"global\": { \"leader\": \
            \"f9\", \"open_agents\": \"f11\", \"open_transcript\": [\"ctrl-x t\", \
            \"f12\"], \"find_transcript\": \"ctrl-x f\", \"open_external_editor\": \
            \"ctrl-x e\", \"copy\": \"ctrl-x `\" }, \"composer\": { \
            \"history_search_previous\": \"ctrl-x r\", \"queue\": \"ctrl-x q\" }, \
            \"chat\": { \"open_pr...";
      Setup "let keymap = RuntimeKeymap::from_config(&config).unwrap();";
      Setup "let mut lines = Vec::new();";
      Act "for (label, keymap) in [(\"Default\", RuntimeKeymap::defaults()), \
            (\"Remapped\", keymap)] { lines.push(label.into()); for tip in TOOLTIPS \
            .iter() .filter(|tip| tip.contains(\"{key:\")) .filter_map(|template| \
            render_tooltip(template, Some(&keymap))) { crate::markdown::append_markdown( \
            &format!(\"**Tip:** {tip}\"), Some(40), ...";
      Act "lines.push(\"Other tips\".into());";
      Act "for template in RAW_TOOLTIPS .lines() .map(str::trim) .filter(|tip| \
            !tip.is_empty() && !tip.starts_with('#') && !tip.contains(\"{key:\")) { \
            crate::markdown::append_markdown( &format!(\"**Tip:** {template}\"), \
            Some(40), /*cwd*/ None, &mut lines, ); lines.push(\"\".into()); }";
      Snapshot "insta::assert_snapshot!( lines .iter() .map(|line| \
            format!(\"{line:?}\")) .collect::<Vec<_>>() .join(\"\\n\") );" ]

(* src/tooltips/keybinding_tests.rs:73 *)
let skips_unbound_or_invalid_placeholders () =
  scenario
    [ Setup "let config = serde_json::from_value(json!({ \"global\": { \"copy\": [], \
            \"leader\": [] } })).unwrap();";
      Setup "let keymap = RuntimeKeymap::from_config(&config).unwrap();";
      Check "for template in [ \"Press {key:global.copy} to copy.\", \"Press \
            {key:global.leader} to start a chord.\", \"Press \
            {key:global.open_transcript} or {key:global.copy}.\", \"Press \
            {key:global.missing}.\", \"Press {key:missing.copy}.\", \"Press \
            {key:copy}.\", \"Press {key:global.copy\", ] { \
            assert_eq!(render_tooltip(template, Some(&key...";
      Check "assert_eq!( render_tooltip(\"Press {key:global.copy}.\", /*keymap*/ None), \
            None );";
      Check "assert_eq!( render_tooltip(\"Use /copy to copy a response.\", /*keymap*/ \
            None), Some(\"Use /copy to copy a response.\".to_string()) );" ]

(* src/tooltips/keybinding_tests.rs:98 *)
let reasoning_tip_requires_both_bindings () =
  scenario
    [ Setup "let template = TOOLTIPS .iter() .find(|tip| \
            tip.contains(\"{key:chat.increase_reasoning_effort}\")) .unwrap();";
      Check "for action in [\"increase_reasoning_effort\", \
            \"decrease_reasoning_effort\"] { let config = serde_json::from_value(json!({ \
            \"chat\": { action: [] } })).unwrap(); let keymap = \
            RuntimeKeymap::from_config(&config).unwrap(); \
            assert_eq!(render_tooltip(template, Some(&keymap)), None); }" ]

(* src/tooltips/keybinding_tests.rs:111 *)
let subsequent_tips_reflect_remapped_bindings () =
  scenario
    [ Check "for (configured, label) in [ (json!(\"f12\"), Some(\"f12\")), \
            (json!([\"ctrl-x t\", \"f12\"]), Some(\"⌃x t\")), (json!([]), None), ] { let \
            config = serde_json::from_value(json!({ \"global\": { \"open_transcript\": \
            configured } })).unwrap(); let keymap = \
            RuntimeKeymap::from_config(&config).unwrap(); assert_eq!( \
            resolved_tooltips(S..." ]

(* ---- src/analytics_tests.rs ---- *)

(* src/analytics_tests.rs:14 *)
let account_layout_mod_decl =
  "#[path = \"analytics/account_layout_tests.rs\"] mod account_layout;"

(* src/analytics_tests.rs:20 *)
let consumer_refresh_mod_decl =
  "#[path = \"analytics/consumer_refresh_tests.rs\"] mod consumer_refresh;"

(* src/analytics_tests.rs:23 *)
let tools_panel_mod_decl =
  "#[path = \"analytics/tool_panel_tests.rs\"] mod tools_panel;"

(* src/analytics_tests.rs:26 *)
let terminal_styles_mod_decl =
  "#[path = \"analytics/styles_tests.rs\"] mod terminal_styles;"

(* src/analytics_tests.rs:48 *)
let analytics_exact_fit_content_has_no_scroll_hint () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Enterprise);";
      Act "view.section = Section::Chats;";
      Act "screen(&mut view, /*width*/ 120, /*height*/ 60);";
      Setup "let chrome_height = 60 - view.viewport_height;";
      Setup "let content_height = view .panel(Section::Chats, /*width*/ 116, \
            /*chart_height*/ 4) .lines .len();";
      Setup "let exact_height = (chrome_height + content_height) as u16;";
      Setup "let exact = screen(&mut view, /*width*/ 120, exact_height);";
      Check "assert!(!exact.contains(\"scroll\"));";
      Check "assert_eq!(view.viewport_height, content_height);" ]

(* src/analytics_tests.rs:65 *)
let analytics_narrow_charts_and_small_terminals_keep_valid_cursors () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Check "for section in [Section::Usage, Section::Activity, Section::Plugins] { \
            view.select_section(section); press(&mut view, KeyCode::Char('r')); \
            fixture::seed_reports(&mut view); press(&mut view, KeyCode::Home); for _ in \
            0..30 { screen(&mut view, /*width*/ 28, /*height*/ 12); press(&mut view, \
            KeyCode::Right); } assert_eq!...";
      Act "for _ in 0..2 { for width in [1, 4, 32, 107, 108] { screen(&mut view, width, \
            /*height*/ 1); } }";
      Setup "let empty = ratatui::layout::Rect::default();";
      Act "view.render(empty, &mut ratatui::buffer::Buffer::empty(empty));" ]

(* src/analytics_tests.rs:88 *)
let analytics_credits_grouping_preserves_selected_day_and_total () =
  scenario
    [ Setup "let server = test_support::server().await;";
      Setup "let (_home, _app_server, mut view) = client::tests::connected_view(&server, \
            \"business\").await;";
      Act "test_support::settle(&mut view).await;";
      Act "press(&mut view, KeyCode::Char('2'));";
      Act "test_support::settle(&mut view).await;";
      Act "press(&mut view, KeyCode::Left);";
      Setup "let before = view.sections[Section::Credits] .history .ready() .unwrap() \
            .data .iter() .map(|day| day.total) .collect::<Vec<_>>();";
      Check "for group in [2, 4, 5, 0] { press(&mut view, KeyCode::Char('g')); \
            test_support::settle(&mut view).await; assert_eq!( ( \
            view.sections[Section::Credits].group, \
            view.sections[Section::Credits].cursor ), (group, 5) ); assert_eq!( \
            view.sections[Section::Credits] .history .ready() .unwrap() .data .iter() \
            .map(|day| day.to..." ]

(* src/analytics_tests.rs:128 *)
let analytics_loading_errors_and_empty_reports_stay_independent () =
  scenario
    [ Setup "let mut view = AnalyticsView::new(RuntimeKeymap::default_list());";
      Setup "let (send, receive) = tokio::sync::oneshot::channel();";
      Act "view.sections[Section::Usage].history = Load::start( async move { \
            receive.await.unwrap() }, FrameRequester::test_dummy(), );";
      Act "view.sections[Section::Credits].history = Load::Error(\"Couldn't load \
            credits. Press R to retry.\".into());";
      Setup "let mut empty = fixture::history(/*report*/ 2, /*range*/ 0, /*group*/ 2);";
      Act "empty.data.clear();";
      Act "view.sections[Section::Activity].history = Load::Ready(empty);";
      Setup "let panels = [ Section::Usage, Section::Plugins, Section::Credits, \
            Section::Activity, ] .into_iter() .map(|section| { view.panel(section, \
            /*width*/ 54, /*chart_height*/ 2) .lines .into_iter() .map(|line| \
            line.to_string()) .collect::<Vec<_>>() .join(\"\\n\") }) \
            .collect::<Vec<_>>() .join(\"\\n\\n\");";
      Snapshot "insta::assert_snapshot!(panels);";
      Act "// Refresh drops pending work before a stale result can populate the retained \
            view. view.refresh();";
      Act "tokio::task::yield_now().await;";
      Check "assert!(send.is_closed());";
      Check "assert!(matches!( view.sections[Section::Usage].history, Load::Unavailable ));" ]

(* src/analytics_tests.rs:169 *)
let analytics_preserves_full_denominators_and_signed_small_credits () =
  scenario
    [ Act "use crate::analytics::models::AccountAnalyticsDay;";
      Act "use crate::analytics::models::AccountAnalyticsValue;";
      Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Setup "let mut history = fixture::history(/*report*/ 0, /*range*/ 0, /*group*/ 3);";
      Act "history.data = vec![AccountAnalyticsDay { date: \
            \"2026-09-02\".parse().unwrap(), total: 100.0, values: \
            vec![AccountAnalyticsValue { key: \"goal\".into(), label: \"Goals\".into(), \
            value: 30.0, }], }];";
      Act "view.sections[Section::Usage].history = Load::Ready(history.clone());";
      Act "view.sections[Section::Usage].group = 3;";
      Act "view.sections[Section::Usage].cursor = 6;";
      Setup "let task = view .panel(Section::Usage, /*width*/ 54, /*chart_height*/ 2) \
            .lines;";
      Check "assert!( task.iter() .any(|line| line.to_string().contains(\"Goals\") && \
            line.to_string().contains(\"30.0%\")) );";
      Check "assert!( task.iter() .any(|line| line.to_string() == \"Sep 2 · 100 usage \
            units\") );";
      Act "history.unit = crate::analytics::models::AccountAnalyticsUnit::Credits;";
      Act "history.data[0].total = -0.000004;";
      Act "history.data[0].values[0].value = -0.000004;";
      Act "history.data[0].values[0].label = \"CLI\".into();";
      Act "view.sections[Section::Credits].history = Load::Ready(history);";
      Act "view.sections[Section::Credits].cursor = 6;";
      Setup "let credits = view .panel(Section::Credits, /*width*/ 54, /*chart_height*/ \
            2) .lines;";
      Snapshot "insta::assert_snapshot!( task.into_iter() .chain(credits) .map(|line| \
            line.to_string()) .collect::<Vec<_>>() .join(\"\\n\") );" ]

(* src/analytics_tests.rs:216 *)
let analytics_credit_display_retains_integer_precision () =
  scenario
    [ Check "assert_eq!( [753.71, 411.12, 47.4, 0.0, 1_212.224, -0.004, \
            -0.000004].map(data::credit_amount), [ \"753.71\", \"411.12\", \"47.40\", \
            \"0.00\", \"1,212.22\", \"-0.004\", \"-0.000004\" ] .map(str::to_string) );";
      Check "assert_eq!( [0, -4, 999_999_999, 19_350_041_555, i64::MIN, \
            i64::MAX].map(data::credits), [ \"0.00\", \"-0.000004\", \"1,000.00\", \
            \"19,350.04\", \"-9,223,372,036,854.78\", \"9,223,372,036,854.78\" ] \
            .map(str::to_string) );";
      Check "assert_eq!( [ 12_746.441206, -1_000.125, 999.999, 0.0, -0.000004, 0.009, \
            7.5 ] .map(data::amount), [ \"12,746.44\", \"-1,000.12\", \"1,000\", \"0\", \
            \"-0.000004\", \"0.009\", \"7.5\" ] .map(str::to_string) );" ]

(* src/analytics_tests.rs:267 *)
let analytics_dates_distinguish_zero_missing_and_exact_details () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Enterprise);";
      Setup "let mut history = fixture::history(/*report*/ 1, /*range*/ 0, /*group*/ 0);";
      Act "history.data[1].total = 12_746.441206;";
      Act "history.data[1].values[0].value = 12_746.441206;";
      Act "history.data[1].values.truncate(/*len*/ 1);";
      Act "history.data.remove(/*index*/ 2);";
      Act "view.sections[Section::Credits].history = Load::Ready(history.clone());";
      Act "press(&mut view, KeyCode::Char('2'));";
      Act "press(&mut view, KeyCode::Home);";
      Setup "let mut screens = Vec::new();";
      Act "for keys in [ vec![], vec![KeyCode::Right, KeyCode::Enter], \
            vec![KeyCode::Right], ] { for key in keys { press(&mut view, key); } \
            screens.push( view.panel(Section::Credits, /*width*/ 54, /*chart_height*/ 3) \
            .lines .into_iter() .map(|line| line.to_string()) .collect::<Vec<_>>() \
            .join(\"\\n\"), ); }";
      Check "assert!(screens[0].contains(\"No activity (0)\"));";
      Check "assert!(screens[1].contains(\"12746.441206 credits\"));";
      Check "assert!(screens[2].contains(\"Aug 29 · Not reported\"));";
      Act "for day in &mut history.data { day.total = 0.0; day.values.clear(); }";
      Act "view.sections[Section::Credits].history = Load::Ready(history.clone());";
      Act "screens.push( view.panel(Section::Credits, /*width*/ 54, /*chart_height*/ 3) \
            .lines .into_iter() .map(|line| line.to_string()) .collect::<Vec<_>>() \
            .join(\"\\n\"), );";
      Act "history.data.clear();";
      Act "view.sections[Section::Credits].history = Load::Ready(history);";
      Act "screens.push( view.panel(Section::Credits, /*width*/ 54, /*chart_height*/ 3) \
            .lines .into_iter() .map(|line| line.to_string()) .collect::<Vec<_>>() \
            .join(\"\\n\"), );";
      Snapshot "insta::assert_snapshot!(screens.join(\"\\n\\n\"));" ]

(* src/analytics_tests.rs:325 *)
let analytics_model_labels_and_tool_remainders_are_unambiguous () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "view.model_names .insert(\"GPT-5.6-Sol\".into(), \"Friendly model\".into());";
      Setup "let mut tools = fixture::history(/*report*/ 4, /*range*/ 0, /*group*/ 0);";
      Act "for day in &mut tools.data { day.values[1].label = \"Other\".into(); }";
      Act "view.sections[Section::Skills].history = Load::Ready(tools);";
      Act "view.select_section(Section::Activity);";
      Setup "let overview = screen(&mut view, /*width*/ 140, /*height*/ 64);";
      Check "assert!(overview.contains(\"Friendly model\"));";
      Check "assert!(overview.contains(\"Skills\"));";
      Act "view.select_section(Section::Skills);";
      Act "press(&mut view, KeyCode::Enter);";
      Setup "let skills = screen(&mut view, /*width*/ 100, /*height*/ 32);";
      Check "assert!(skills.contains(\"Other\"));" ]

(* src/analytics_tests.rs:345 *)
let analytics_maximized_refunds_leave_room_for_both_bands () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Enterprise);";
      Setup "let mut history = fixture::history(/*report*/ 1, /*range*/ 0, /*group*/ 0);";
      Act "history.data[6].total = -0.000004;";
      Act "history.data[6].values = vec![crate::analytics::models::AccountAnalyticsValue \
            { key: \"CLI\".into(), label: \"CLI\".into(), value: -0.000004, }];";
      Act "view.sections[Section::Credits].history = Load::Ready(history);";
      Act "press(&mut view, KeyCode::Char('2'));";
      Setup "let output = screen(&mut view, /*width*/ 100, /*height*/ 32);";
      Check "assert!(output.contains(\"Sep 2 · -0.000004 credits\"));";
      Check "assert!( output .lines() .any(|line| line.contains(\"● CLI\") && \
            line.contains(\"-0.000004\")) );";
      Snapshot "insta::assert_snapshot!(output);" ]

(* src/analytics_tests.rs:367 *)
let analytics_day_navigation_keeps_geometry_and_legend () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Enterprise);";
      Setup "let mut history = fixture::history(/*report*/ 1, /*range*/ 0, /*group*/ 0);";
      Act "history.data[1].values.truncate(/*len*/ 1);";
      Act "history.data[1].total = history.data[1].values[0].value;";
      Act "history.data.remove(/*index*/ 2);";
      Act "view.sections[Section::Credits].history = Load::Ready(history);";
      Act "press(&mut view, KeyCode::Char('2'));";
      Check "for width in [58, 160] { let mut terminal = \
            Terminal::new(TestBackend::new(width, /*height*/ 38)).unwrap(); for expanded \
            in [false, true] { press(&mut view, KeyCode::Home); if expanded { press(&mut \
            view, KeyCode::Enter); } let mut previous = None; for _ in 0..7 { terminal \
            .draw(|frame| view.render(frame.area(), fram..." ]

(* src/analytics_tests.rs:419 *)
let analytics_series_rank_by_range_and_keep_calendar_ticks_stable () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "screen(&mut view, /*width*/ 100, /*height*/ 38);";
      Act "press(&mut view, KeyCode::Char('r'));";
      Setup "let mut history = fixture::history(/*report*/ 0, /*range*/ 1, /*group*/ 2);";
      Act "for day in &mut history.data { day.values[3].value += 500.0; day.total += \
            500.0; }";
      Act "view.sections[Section::Usage].history = Load::Ready(history.clone());";
      Act "screen(&mut view, /*width*/ 100, /*height*/ 38);";
      Setup "let legend = view .history_lines(Section::Usage, /*width*/ 96, /*height*/ \
            10) .lines .into_iter() .filter(|line| line.spans.first().is_some_and(|span| \
            span.content == \"● \")) .take(/*n*/ 3) .map(|line| \
            (line.spans[1].content.to_string(), line.spans[0].style.fg)) \
            .collect::<Vec<_>>();";
      Check "assert_eq!( legend, [\"Other\", \"GPT-5.6-Sol\", \"GPT-5.6-Terra\"] \
            .into_iter() .zip(styles::series_colors()) .map(|(label, color)| \
            (label.to_string(), Some(color))) .collect::<Vec<_>>() );";
      Setup "let series = render::categories(&history);";
      Act "history.data[8].total = 0.4;";
      Act "for value in &mut history.data[8].values { value.value = 0.1; }";
      Setup "let days = history .data .iter() .map(|day| (day.date, Some(day))) \
            .collect::<Vec<_>>();";
      Setup "let mut ticks = None;";
      Check "for cursor in [0, 7, 8, 25, 29] { let chart = plot::chart( &days, &series, \
            cursor, /*width*/ 96, /*height*/ 10, history.unit, ); let labels = \
            chart.lines.last().unwrap().to_string(); if let Some(ticks) = &ticks { \
            assert_eq!(&labels, ticks); } ticks = Some(labels); assert_eq!( chart .lines \
            .iter() .filter(|line| line...";
      Setup "let crowded = plot::chart( &days, &series, /*cursor*/ 8, /*width*/ 54, \
            /*height*/ 10, history.unit, ) .lines .iter() .map(ToString::to_string) \
            .collect::<Vec<_>>() .join(\"\\n\");";
      Check "assert!(crowded.contains('┊'));";
      Check "assert!(crowded.contains(\"0.4\"));";
      Snapshot "insta::assert_snapshot!(crowded);" ]

(* src/analytics_tests.rs:499 *)
let analytics_usage_ranks_its_own_models_after_turns_load () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Act "screen(&mut view, /*width*/ 100, /*height*/ 38);";
      Act "press(&mut view, KeyCode::Char('g'));";
      Act "press(&mut view, KeyCode::Down);";
      Act "press(&mut view, KeyCode::Enter);";
      Setup "let mut history = fixture::history(/*report*/ 0, /*range*/ 0, /*group*/ 2);";
      Act "for day in &mut history.data { for label in [\"Model E\", \"Model F\"] { \
            day.values .push(crate::analytics::models::AccountAnalyticsValue { key: \
            label.into(), label: label.into(), value: 0.0, }); } for value in &mut \
            day.values { value.key = format!(\"remote-{}\", value.key); value.label = \
            format!(\"Remote {}\", value.label)...";
      Act "history.data[6].total = 100.0;";
      Act "for (value, amount) in history.data[6] .values .iter_mut() .zip([91.1, 0.0, \
            6.8, 2.1, 0.0, 0.0]) { value.value = amount; }";
      Act "view.sections[Section::Usage].history = Load::Ready(history);";
      Check "for _ in 0..7 { screen(&mut view, /*width*/ 100, /*height*/ 38); let \
            expected = if view.sections[Section::Usage].cursor == 6 { [ (\"Remote \
            GPT-5.6-Sol\", 0), (\"Remote GPT-5.5\", 2), (\"Remote Other\", 3), ] } else \
            { [ (\"Remote GPT-5.6-Sol\", 0), (\"Remote GPT-5.6-Terra\", 1), (\"Remote \
            GPT-5.5\", 2), ] } .into_iter() .map(|(l..." ]

(* src/analytics_tests.rs:562 *)
let analytics_empty_turns_keep_geometry_and_disable_details () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Consumer);";
      Setup "let mut history = fixture::history(/*report*/ 2, /*range*/ 0, /*group*/ 2);";
      Act "history.data[5].total = 0.0;";
      Act "for value in &mut history.data[5].values { value.value = 0.0; }";
      Act "history.data.remove(/*index*/ 6);";
      Act "view.sections[Section::Activity].history = Load::Ready(history);";
      Act "view.select_section(Section::Activity);";
      Check "for width in [58, 100] { view.sections[Section::Activity].cursor = 4; let \
            populated = screen(&mut view, width, /*height*/ 38); \
            assert!(populated.contains(\"reported messages\")); \
            assert!(populated.contains(\"details\")); let marker_row = \
            populated.lines().position(|line| line.contains('▲')); for cursor in [5, 6] \
            { view...." ]

(* src/analytics_tests.rs:614 *)
let chats_table_mod_decl =
  "#[path = \"analytics/chat_panel_tests.rs\"] mod chats_table;"

(* src/analytics_tests.rs:617 *)
let analytics_details_reflow_and_keep_focus () =
  scenario
    [ Setup "let mut view = fixture::view(models::AccountKind::Enterprise);";
      Act "view.chats = Load::Ready(fixture::chats());";
      Act "press(&mut view, KeyCode::Char('6'));";
      Act "press(&mut view, KeyCode::Enter);";
      Act "screen(&mut view, /*width*/ 120, /*height*/ 42);";
      Act "view.follow_selection = true;";
      Setup "let narrow = screen(&mut view, /*width*/ 58, /*height*/ 20);";
      Check "assert!(narrow.contains(\"Q3 planning analysis\") && \
            narrow.contains(\"GPT-5.6-Sol\"));";
      Setup "let before = ( view.section, view.sections.0.each_ref().map(|state| \
            state.cursor), view.sections.0.each_ref().map(|state| state.detail), );";
      Act "press(&mut view, KeyCode::PageDown);";
      Act "screen(&mut view, /*width*/ 58, /*height*/ 20);";
      Check "assert_eq!( ( view.section, view.sections.0.each_ref().map(|state| \
            state.cursor), view.sections.0.each_ref().map(|state| state.detail) ), \
            before );";
      Act "press(&mut view, KeyCode::Tab);";
      Act "press(&mut view, KeyCode::Char('6'));";
      Check "assert_eq!( ( view.section, view.sections.0.each_ref().map(|state| \
            state.cursor), view.sections.0.each_ref().map(|state| state.detail) ), \
            before );";
      Act "press(&mut view, KeyCode::Esc);";
      Check "assert_eq!( ( view.is_done, view.sections.0.each_ref().map(|state| \
            state.detail) ), (false, [None; 8]) );";
      Act "press(&mut view, KeyCode::Esc);";
      Check "assert!(view.is_done);" ]

let all_scenarios =
  [ thread_usage_breakdown_groups_aggregate_model_credit_percentages ();
    thread_usage_credit_formatting_rounds_to_one_decimal_place ();
    thread_usage_model_names_match_desktop_display_names ();
    render_heading_at ();
    hook_status_reflows_at_the_prepared_frame ();
    shimmer_and_progress_are_independent_and_obey_master_switch ();
    next_tick_tracks_the_displayed_clock_through_pauses_and_phase_overrides ();
    pauses_and_resumes_without_counting_wait_time ();
    assert_uri ();
    a_fast_inventory_publishes_each_server_without_named_probes ();
    late_inventory_frees_probe_slots_and_keeps_discovering_servers ();
    a_late_page_preserves_completed_probes_and_unanswered_names_time_out ();
    a_cold_picker_and_configured_provider_have_independent_deadlines ();
    closing_cancels_requests_and_reopening_reads_the_current_inventory ();
    completed_inventory_probes_a_missing_cached_name_immediately ();
    repeated_inventory_cursor_reports_failure_after_the_first_catalog ();
    global_inventory_ignores_the_startup_projects_overrides ();
    global_pages_preserve_catalogs_and_skip_hosted_or_unidentified_transports ();
    targeted_inventory_rejects_another_server ();
    test_client ();
    configured_shortcut_tips_render_at_narrow_width ();
    skips_unbound_or_invalid_placeholders ();
    reasoning_tip_requires_both_bindings ();
    subsequent_tips_reflect_remapped_bindings ();
    analytics_exact_fit_content_has_no_scroll_hint ();
    analytics_narrow_charts_and_small_terminals_keep_valid_cursors ();
    analytics_credits_grouping_preserves_selected_day_and_total ();
    analytics_loading_errors_and_empty_reports_stay_independent ();
    analytics_preserves_full_denominators_and_signed_small_credits ();
    analytics_credit_display_retains_integer_precision ();
    analytics_dates_distinguish_zero_missing_and_exact_details ();
    analytics_model_labels_and_tool_remainders_are_unambiguous ();
    analytics_maximized_refunds_leave_room_for_both_bands ();
    analytics_day_navigation_keeps_geometry_and_legend ();
    analytics_series_rank_by_range_and_keep_calendar_ticks_stable ();
    analytics_usage_ranks_its_own_models_after_turns_load ();
    analytics_empty_turns_keep_geometry_and_disable_details ();
    analytics_details_reflow_and_keep_focus () ]

(* ---- executable semantic pins ---- *)
(* thread-usage grouping percentages and credit rounding,
   status-indicator elapsed wording, tooltip placeholder
   skipping for unbound actions. *)
let status_usage_indicator_provider_tooltip_analytics_pin =
  let module U = Codex_thread_usage_session_recovery_surface in
  let module C = Codex_status_card in
  let group model reasoning speed credits =
    { U.model = Some model; U.reasoning_effort = Some reasoning;
      U.speed = Some speed; U.credits_micros = credits;
      U.input_tokens = None; U.cached_input_tokens = None;
      U.output_tokens = None }
  in
  let groups =
    [ group "gpt-5.4" "high" "fast" 30_000_000;
      group "gpt-5.4" "medium" "standard" 10_000_000;
      group "gpt-5-mini" "low" "standard" 10_000_000 ]
  in
  U.grouped_usage groups U.Dim_reasoning
    ~format_model:(fun m -> m)
  = Some "Light 20%, Medium 20%, High 60%"
  && U.grouped_usage groups U.Dim_speed ~format_model:(fun m -> m)
     = Some "Fast mode 60%, Standard 40%"
  && C.format_credit_micros 0 = "0"
  && C.format_credit_micros 400_000 = "0.4"
  && C.format_credit_micros 5_250_000 = "5.3"
  && C.format_credit_micros 46_000_000 = "46"
  && C.format_credit_micros 1_240_000_000 = "1.2K"
  && C.format_estimated_usd_micros 50 = Some "~$0.000050"
  && C.format_estimated_usd_micros (-1) = None
  && Codex_status_indicator_surface.fmt_elapsed_compact 65
     = "1m 05s"
  && Codex_tooltip_pool.render_template "plain tip"
     = Some "plain tip"
