(* Time occurrence semantics surface: first embodied
   chunk of a new census opened round eighty-three,
   after the buffer-text occurrence census closed
   round eighty-two; kept as its own sequence and not
   spliced onto the closed inline-test, attribute,
   key-code, AppEvent, render-style, widget-layout or
   buffer-text curves.  This is the timing / animation /
   timeout surface those censuses explicitly excluded
   (they counted only their named heads): every textual
   occurrence matching regex
   (?<![A-Za-z0-9_])(Duration|Instant|SystemTime)::
   ([A-Za-z_]+) in .rs files under upstream
   codex-rs/tui (src + tests) at 52baeae, ordered by
   path components, then line, then column.
   Denominator 2,160 occurrences in 426 files across
   13 kind::head pairs (Duration 1,311, Instant 838,
   SystemTime 11).  Exclusions, by definition: all
   heads of the closed sequences above, method-chain
   time arithmetic without a named head (elapsed(),
   checked_add, saturating_sub and friends), chrono /
   time-crate types (DateTime, NaiveDate and friends),
   and values built without a named Duration/Instant/
   SystemTime head; textual matches inside comments or
   strings, qualified paths such as
   std::time::Duration::from_secs, chrono Duration
   heads (days/hours/minutes/seconds/weeks) and
   same-named local types count as occurrences because
   the caliber is textual.  Head names are the regex
   capture, so from_secs_f64 records as from_secs_f.
   This chunk embodies occurrences 1..700
   (src/activation_key_guard.rs:12 Duration::from_secs
   .. src/bottom_pane/chat_composer/sparkle_tests.rs:
   593 Instant::now; Duration 464, Instant 235,
   SystemTime 1; most frequent Duration::from_secs
   373, Instant::now 234, Duration::from_millis 56)
   across 174 files, each entry carrying source, line,
   kind, head and trimmed source line, with the head
   ledger in codex_time_occurrence_census_registry.
   Embodied 700, residual 1,460 of 2,160; next
   occurrence src/bottom_pane/chat_composer/
   sparkle_tests.rs:639 Instant::now.
   No cross-track sums; this ledger counts time branch
   occurrences only and says nothing about correctness,
   which the differential re-scan verifies.  ococ
   overlap registered only; no replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/activation_key_guard.rs", 12, "Duration", "from_secs", "const INITIAL_GUARD: Duration = Duration::from_secs(/*secs*/ 1);");
  ("src/activation_key_guard.rs", 13, "Duration", "from_secs", "const LEGACY_REPEAT_GUARD: Duration = Duration::from_secs(/*secs*/ 1);");
  ("src/activation_key_guard.rs", 46, "Duration", "from_millis", "block_until: now + Duration::from_millis(1_250),");
  ("src/activation_key_guard.rs", 67, "Instant", "now", "self.consume_at(key, kind, Instant::now())");
  ("src/activation_key_guard_tests.rs", 7, "Instant", "now", "let start = Instant::now();");
  ("src/activation_key_guard_tests.rs", 16, "Duration", "from_millis", "let repeat = start + Duration::from_millis(1_050);");
  ("src/activation_key_guard_tests.rs", 31, "Duration", "from_millis", "repeat + Duration::from_millis(1_001)");
  ("src/activation_key_guard_tests.rs", 40, "Duration", "from_millis", "start + Duration::from_millis(/*millis*/ elapsed),");
  ("src/activation_key_guard_tests.rs", 46, "Duration", "from_millis", "start + Duration::from_millis(/*millis*/ 2_301),");
  ("src/activation_key_guard_tests.rs", 51, "Duration", "from_secs", "let modal_visible = start + Duration::from_secs(/*secs*/ 5);");
  ("src/analytics/activity_chart.rs", 198, "Duration", "days", "let date = start + Duration::days((column * DAY_COUNT) as i64);");
  ("src/analytics/activity_chart.rs", 229, "Duration", "days", "let end = start + Duration::days(CELL_COUNT as i64);");
  ("src/analytics/activity_chart.rs", 244, "Duration", "days", ".get(&(start + Duration::days(offset as i64)))");
  ("src/analytics/activity_chart.rs", 309, "Duration", "days", "let week_start = today - Duration::days(i64::from(today.weekday().num_days_from_sunday()));");
  ("src/analytics/activity_chart.rs", 310, "Duration", "weeks", "week_start - Duration::weeks((WEEK_COUNT - 1) as i64)");
  ("src/analytics/activity_chart.rs", 314, "Duration", "days", "chart_start(today).checked_add_signed(Duration::days(index as i64))");
  ("src/analytics/chats.rs", 49, "Duration", "from_secs", "let threads = tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 60), roots(&handle))");
  ("src/analytics/chats.rs", 62, "Instant", "now", "let deadline = tokio::time::Instant::now() + std::time::Duration::from_secs(/*secs*/ 25);");
  ("src/analytics/chats.rs", 62, "Duration", "from_secs", "let deadline = tokio::time::Instant::now() + std::time::Duration::from_secs(/*secs*/ 25);");
  ("src/analytics/chats.rs", 74, "Instant", "now", "if tokio::time::Instant::now() >= deadline {");
  ("src/analytics/chats_tests.rs", 79, "Duration", "from_secs", "tokio::time::advance(std::time::Duration::from_secs(/*secs*/ 26)).await;");
  ("src/analytics/data.rs", 54, "Duration", "from_secs", "Self::start_with_timeout(future, frame, std::time::Duration::from_secs(/*secs*/ 30))");
  ("src/analytics/data_tests.rs", 50, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 1), frames.recv())");
  ("src/analytics/data_tests.rs", 86, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 90),");
  ("src/analytics/data_tests.rs", 89, "Duration", "from_secs", "tokio::time::advance(std::time::Duration::from_secs(/*secs*/ 31)).await;");
  ("src/analytics/data_tests.rs", 92, "Duration", "from_secs", "tokio::time::advance(std::time::Duration::from_secs(/*secs*/ 60)).await;");
  ("src/analytics/navigation_tests.rs", 80, "Duration", "hours", "chrono::Duration::hours(/*hours*/ 5)");
  ("src/analytics/navigation_tests.rs", 82, "Duration", "days", "chrono::Duration::days(/*days*/ 7)");
  ("src/analytics/plot_tests.rs", 476, "Duration", "days", "date: start + chrono::Duration::days(index),");
  ("src/analytics/plot_tests.rs", 505, "Duration", "days", "date: start + chrono::Duration::days(index),");
  ("src/analytics/sections.rs", 245, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 120),");
  ("src/analytics/sections.rs", 254, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 90),");
  ("src/analytics/tasks.rs", 50, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 60),");
  ("src/analytics/tasks.rs", 71, "Instant", "now", "let deadline = tokio::time::Instant::now() + std::time::Duration::from_secs(/*secs*/ 25);");
  ("src/analytics/tasks.rs", 71, "Duration", "from_secs", "let deadline = tokio::time::Instant::now() + std::time::Duration::from_secs(/*secs*/ 25);");
  ("src/analytics/tasks.rs", 115, "Instant", "now", "let deadline = tokio::time::Instant::now() + std::time::Duration::from_secs(/*secs*/ 25);");
  ("src/analytics/tasks.rs", 115, "Duration", "from_secs", "let deadline = tokio::time::Instant::now() + std::time::Duration::from_secs(/*secs*/ 25);");
  ("src/analytics/tasks_tests.rs", 47, "Duration", "from_secs", "tokio::time::advance(std::time::Duration::from_secs(/*secs*/ 31)).await;");
  ("src/analytics/test_support.rs", 60, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 10), async {");
  ("src/analytics/test_support.rs", 76, "Duration", "from_millis", "tokio::time::sleep(std::time::Duration::from_millis(/*millis*/ 5)).await;");
  ("src/app/account_status.rs", 38, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 30),");
  ("src/app/agent_center_tests.rs", 79, "Instant", "now", "started_at: std::time::Instant::now(),");
  ("src/app/agent_center_tests.rs", 133, "Instant", "now", "started_at: std::time::Instant::now(),");
  ("src/app/agent_center_tests.rs", 169, "Instant", "now", "started_at: std::time::Instant::now(),");
  ("src/app/agents_overview.rs", 49, "Duration", "from_secs", "pub(super) const CLOUD_ARCHIVE_LOGIN_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 8);");
  ("src/app/agents_overview.rs", 197, "Instant", "now", "preflight_by: tokio::time::Instant::now(),");
  ("src/app/agents_overview.rs", 376, "Instant", "now", "std::time::Instant::now(),");
  ("src/app/agents_overview_action_progress_tests.rs", 102, "Duration", "from_secs", "Duration::from_secs(5),");
  ("src/app/agents_overview_actions.rs", 497, "Instant", "now", "let verify_by = tokio::time::Instant::now() + CLOUD_ARCHIVE_LOGIN_TIMEOUT;");
  ("src/app/agents_overview_actions_tests.rs", 73, "Duration", "from_secs", "let completed = tokio::time::timeout(std::time::Duration::from_secs(15), async {");
  ("src/app/agents_overview_actions_tests.rs", 120, "Duration", "from_secs", "let wait = Duration::from_secs(/*secs*/ 5);");
  ("src/app/agents_overview_actions_tests.rs", 840, "Duration", "from_secs", "let wait = Duration::from_secs(/*secs*/ 5);");
  ("src/app/agents_overview_actions_tests.rs", 960, "Duration", "from_secs", "tokio::time::sleep(Duration::from_secs(/*secs*/ 6)).await;");
  ("src/app/agents_overview_actions_tests.rs", 965, "Instant", "now", "let deadline = tokio::time::Instant::now() + Duration::from_secs(/*secs*/ 5);");
  ("src/app/agents_overview_actions_tests.rs", 965, "Duration", "from_secs", "let deadline = tokio::time::Instant::now() + Duration::from_secs(/*secs*/ 5);");
  ("src/app/agents_overview_actions_tests.rs", 969, "Duration", "from_secs", "tokio::time::sleep(Duration::from_secs(/*secs*/ 8)).await;");
  ("src/app/agents_overview_actions_tests.rs", 1010, "Duration", "from_secs", "let wait = Duration::from_secs(/*secs*/ 1);");
  ("src/app/agents_overview_actions_tests.rs", 1037, "Instant", "now", "let now = tokio::time::Instant::now();");
  ("src/app/agents_overview_actions_tests.rs", 1083, "Duration", "from_secs", "let wait = Duration::from_secs(/*secs*/ 10);");
  ("src/app/agents_overview_actions_tests.rs", 1858, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 5),");
  ("src/app/agents_overview_discovery.rs", 666, "Instant", "now", "Some(tokio::time::Instant::now() + std::time::Duration::from_millis(180));");
  ("src/app/agents_overview_discovery.rs", 666, "Duration", "from_millis", "Some(tokio::time::Instant::now() + std::time::Duration::from_millis(180));");
  ("src/app/agents_overview_discovery.rs", 683, "Instant", "now", "&& deadline > tokio::time::Instant::now()");
  ("src/app/agents_overview_discovery_tests.rs", 56, "Duration", "from_secs", "Duration::from_secs(10),");
  ("src/app/agents_overview_discovery_tests.rs", 81, "Duration", "from_secs", "Duration::from_secs(10),");
  ("src/app/agents_overview_discovery_tests.rs", 110, "Duration", "from_secs", "Duration::from_secs(10),");
  ("src/app/agents_overview_discovery_tests.rs", 120, "Duration", "from_secs", "Duration::from_secs(10),");
  ("src/app/agents_overview_discovery_tests.rs", 672, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 10),");
  ("src/app/agents_overview_discovery_tests.rs", 711, "Duration", "from_secs", "let timeout = Duration::from_secs(/*secs*/ 10);");
  ("src/app/agents_overview_discovery_tests.rs", 819, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), async {");
  ("src/app/agents_overview_discovery_tests.rs", 891, "Duration", "from_secs", "let timeout = Duration::from_secs(/*secs*/ 10);");
  ("src/app/agents_overview_discovery_tests.rs", 958, "Duration", "from_secs", "let timeout = Duration::from_secs(/*secs*/ 10);");
  ("src/app/agents_overview_discovery_tests.rs", 1148, "Duration", "from_secs", "let list = tokio::time::timeout(Duration::from_secs(/*secs*/ 10), async {");
  ("src/app/agents_overview_discovery_tests.rs", 1215, "Duration", "from_secs", "let (handoff, ()) = tokio::time::timeout(Duration::from_secs(5), async {");
  ("src/app/agents_overview_discovery_tests.rs", 1329, "Duration", "from_secs", "let (switched, ()) = tokio::time::timeout(Duration::from_secs(/*secs*/ 10), async {");
  ("src/app/agents_overview_discovery_tests.rs", 1417, "Duration", "from_secs", "let timeout = Duration::from_secs(/*secs*/ 10);");
  ("src/app/agents_overview_discovery_tests.rs", 1574, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 10), async {");
  ("src/app/agents_overview_discovery_tests.rs", 1723, "Duration", "from_secs", "let timeout = Duration::from_secs(/*secs*/ 10);");
  ("src/app/agents_overview_discovery_tests.rs", 2671, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(10), rx.recv())");
  ("src/app/agents_overview_discovery_tests.rs", 2738, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), async {");
  ("src/app/agents_overview_discovery_tests.rs", 2794, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), commands.recv())");
  ("src/app/agents_overview_discovery_tests.rs", 2872, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), command.response.closed()).await?;");
  ("src/app/agents_overview_discovery_tests.rs", 3054, "Duration", "from_secs", "let timeout = Duration::from_secs(5);");
  ("src/app/agents_overview_loading.rs", 26, "Instant", "now", "started_at: Instant::now(),");
  ("src/app/agents_overview_pins.rs", 120, "Instant", "now", "let now = Instant::now();");
  ("src/app/agents_overview_pins.rs", 192, "Duration", "from_secs", "const RECHECK: Duration = Duration::from_secs(/*secs*/ 60);");
  ("src/app/agents_overview_pins.rs", 193, "Duration", "from_secs", "const RETRY: Duration = Duration::from_secs(/*secs*/ 10);");
  ("src/app/agents_overview_pins.rs", 194, "Instant", "now", "let now = Instant::now();");
  ("src/app/agents_overview_pins.rs", 195, "Duration", "from_secs", "let deadline = now + Duration::from_secs(/*secs*/ 2);");
  ("src/app/agents_overview_pins.rs", 213, "Instant", "now", ".take_while(|_| std::future::ready(Instant::now() < deadline))");
  ("src/app/agents_overview_pins_tests.rs", 167, "Instant", "now", "let start = Instant::now();");
  ("src/app/agents_overview_pins_tests.rs", 176, "Duration", "from_secs", "assert_eq!(start.elapsed(), Duration::from_secs(/*secs*/ 2));");
  ("src/app/agents_overview_pins_tests.rs", 180, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(/*secs*/ 8)).await;");
  ("src/app/agents_overview_pins_tests.rs", 202, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(delay)).await;");
  ("src/app/agents_overview_preload.rs", 73, "Duration", "from_secs", "Duration::from_secs(15),");
  ("src/app/agents_overview_tests.rs", 1501, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), async {");
  ("src/app/agents_overview_tests.rs", 1604, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), async {");
  ("src/app/agents_overview_tests.rs", 1645, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/agents_overview_tests.rs", 2411, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 10), async {");
  ("src/app/agents_overview_tests.rs", 3228, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 5),");
  ("src/app/agents_overview_tests.rs", 3245, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/agents_overview_tests.rs", 3271, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 5),");
  ("src/app/agents_overview_tests.rs", 3278, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/agents_overview_tests.rs", 3856, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/agents_overview_tests.rs", 3960, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 5),");
  ("src/app/agents_overview_tests.rs", 4029, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 5),");
  ("src/app/agents_overview_tests.rs", 4111, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 5),");
  ("src/app/agents_overview_tests.rs", 4159, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 5),");
  ("src/app/agents_overview_tests.rs", 4557, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 10), async {");
  ("src/app/agents_overview_threads.rs", 619, "Instant", "now", "state.initial_discovery_started_at = (!initialized).then(std::time::Instant::now);");
  ("src/app/agents_overview_usage.rs", 27, "Duration", "from_secs", "const REFRESH_INTERVAL: Duration = Duration::from_secs(/*secs*/ 60);");
  ("src/app/agents_overview_usage.rs", 124, "Instant", "now", "usage.fetched_at = Some(Instant::now());");
  ("src/app/app_server_events.rs", 433, "Instant", "now", "let deadline = tokio::time::Instant::now() + Duration::from_secs(/*secs*/ 5);");
  ("src/app/app_server_events.rs", 433, "Duration", "from_secs", "let deadline = tokio::time::Instant::now() + Duration::from_secs(/*secs*/ 5);");
  ("src/app/app_server_thread_ownership.rs", 20, "Duration", "from_secs", "let response = tokio::time::timeout(Duration::from_secs(/*secs*/ 1), async {");
  ("src/app/app_server_thread_ownership.rs", 21, "Duration", "from_millis", "let mut retry_delay = Duration::from_millis(50);");
  ("src/app/app_server_thread_ownership.rs", 40, "Duration", "from_secs", "retry_delay = retry_delay.saturating_mul(2).min(Duration::from_secs(1));");
  ("src/app/backend_registry.rs", 183, "Duration", "from_secs", "let limit = std::time::Duration::from_secs(15);");
  ("src/app/background_requests.rs", 42, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 65);");
  ("src/app/background_requests.rs", 44, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 15);");
  ("src/app/background_requests.rs", 46, "Duration", "from_millis", "std::time::Duration::from_millis(/*millis*/ 2000);");
  ("src/app/background_requests.rs", 424, "Duration", "from_secs", "let timeout = std::time::Duration::from_secs(/*secs*/ 60);");
  ("src/app/cloud_rows/selection.rs", 307, "Duration", "from_secs", "if let Ok(true) = tokio::time::timeout(Duration::from_secs(15), load).await {");
  ("src/app/cloud_rows/selection.rs", 378, "Instant", "now", "self.recap.seed_from_turns(&snapshot.turns, Instant::now());");
  ("src/app/cloud_rows.rs", 71, "Duration", "from_secs", "let retry = (self.retry * 2).clamp(Duration::from_secs(1), Duration::from_secs(30));");
  ("src/app/cloud_rows.rs", 71, "Duration", "from_secs", "let retry = (self.retry * 2).clamp(Duration::from_secs(1), Duration::from_secs(30));");
  ("src/app/cloud_rows.rs", 74, "Instant", "now", "self.retry_at = Some(Instant::now() + retry);");
  ("src/app/cloud_rows.rs", 399, "Instant", "now", "let now = Instant::now();");
  ("src/app/cloud_rows.rs", 610, "Duration", "ZERO", "Ok(Progress::Selected | Progress::Committed) => row.retry = Duration::ZERO,");
  ("src/app/cloud_switch_wait.rs", 235, "Instant", "from_std", ".map(tokio::time::Instant::from_std)");
  ("src/app/cloud_switch_wait.rs", 236, "Instant", "now", ".unwrap_or_else(tokio::time::Instant::now);");
  ("src/app/cloud_task_reads_tests.rs", 123, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/config_panel.rs", 70, "Duration", "from_secs", "let result = tokio::time::timeout(std::time::Duration::from_secs(5), async {");
  ("src/app/config_panel.rs", 281, "Duration", "from_secs", "tokio::time::sleep(std::time::Duration::from_secs(/*secs*/ 5)).await;");
  ("src/app/config_panel_tests.rs", 433, "Duration", "from_secs", "tokio::time::advance(std::time::Duration::from_secs(/*secs*/ 4)).await;");
  ("src/app/config_panel_tests.rs", 435, "Duration", "from_secs", "tokio::time::advance(std::time::Duration::from_secs(/*secs*/ 1)).await;");
  ("src/app/config_panel_tests.rs", 464, "Duration", "from_secs", "tokio::time::advance(std::time::Duration::from_secs(/*secs*/ 5)).await;");
  ("src/app/config_panel_tests.rs", 500, "Duration", "from_secs", "tokio::time::advance(std::time::Duration::from_secs(/*secs*/ 5)).await;");
  ("src/app/conversation_workspace.rs", 53, "Instant", "now", "Instant::now(),");
  ("src/app/conversation_workspace.rs", 191, "Instant", "now", "started_at: Instant::now(),");
  ("src/app/conversation_workspace.rs", 338, "Instant", "now", "Instant::now(),");
  ("src/app/conversation_workspace.rs", 430, "Instant", "now", "std::time::Instant::now(),");
  ("src/app/dots/directory_tests.rs", 22, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), async {");
  ("src/app/dots/directory_tests.rs", 704, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), rpc).await???;");
  ("src/app/dots/directory_tests.rs", 780, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(10), events.recv())");
  ("src/app/dots/links.rs", 12, "Duration", "from_secs", "const REFRESH_INTERVAL: Duration = Duration::from_secs(30);");
  ("src/app/dots/links.rs", 146, "Instant", "now", "let now = Instant::now();");
  ("src/app/dots/mod.rs", 287, "Instant", "now", "started_at: Instant::now(),");
  ("src/app/dots/mod.rs", 347, "Instant", "now", "cache.last_refresh = Some(Instant::now());");
  ("src/app/dots/reactions.rs", 162, "Instant", "now", "started: std::time::Instant::now(),");
  ("src/app/dots/reader_tests.rs", 59, "Instant", "now", "let last_refresh = Instant::now();");
  ("src/app/dots/reader_tests.rs", 64, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), events.recv())");
  ("src/app/dots/reader_tests.rs", 77, "Duration", "from_secs", "room.links.last_refresh = Some(last_refresh - Duration::from_secs(30));");
  ("src/app/dots/reader_tests.rs", 81, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), events.recv())");
  ("src/app/dots/reader_tests.rs", 337, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(10), async {");
  ("src/app/dots/reader_tests.rs", 464, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), async {");
  ("src/app/dots/reader_tests.rs", 1063, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), async {");
  ("src/app/dots/reader_tests.rs", 1650, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), rpc).await???;");
  ("src/app/dots/reader_tests.rs", 1678, "Instant", "now", "started_at: Instant::now(),");
  ("src/app/dots/reader_tests.rs", 1927, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(10), events.recv())");
  ("src/app/dots/reader_tests.rs", 2178, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(10), events.recv())");
  ("src/app/dots/reader_tests.rs", 2247, "Instant", "now", "started_at: Instant::now(),");
  ("src/app/dots/reader_tests.rs", 2278, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(10), events.recv())");
  ("src/app/dots/reader_tests.rs", 2506, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(10), events.recv())");
  ("src/app/dots/reader_tests.rs", 3171, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), events.recv())");
  ("src/app/dots/reader_tests.rs", 3381, "Duration", "from_secs", ") = tokio::time::timeout(Duration::from_secs(10), events.recv())");
  ("src/app/dots/reader_tests.rs", 3430, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(10), events.recv())");
  ("src/app/dots/reader_tests.rs", 3482, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), rpc).await???;");
  ("src/app/dots/replies.rs", 185, "Instant", "now", "Instant::now(),");
  ("src/app/dots/reply_tests.rs", 255, "Duration", "seconds", "widget.created_at += chrono::Duration::seconds(20);");
  ("src/app/dots/reply_tests.rs", 310, "Duration", "seconds", "upload.created_at += chrono::Duration::seconds(30);");
  ("src/app/dots/reply_tests.rs", 572, "Instant", "now", "std::time::Instant::now(),");
  ("src/app/dots/sync.rs", 16, "Duration", "from_secs", "const CONNECTED_REFRESH_INTERVAL: Duration = Duration::from_secs(60);");
  ("src/app/dots/sync.rs", 17, "Duration", "from_secs", "const ANNOUNCEMENT_TTL: Duration = Duration::from_secs(180);");
  ("src/app/dots/sync.rs", 322, "Duration", "from_secs", ".is_some_and(|at| at.elapsed() < Duration::from_secs(2))");
  ("src/app/dots/sync.rs", 331, "Instant", "now", "room.sync.last_edit = Some(Instant::now());");
  ("src/app/dots/sync.rs", 335, "Duration", "from_secs", "let _ = tokio::time::timeout(Duration::from_secs(5), client.typing(&key)).await;");
  ("src/app/dots/sync.rs", 370, "Duration", "from_secs", ".is_some_and(|at| at.elapsed() < Duration::from_secs(2))");
  ("src/app/dots/sync.rs", 396, "Instant", "now", "room.sync.last_ack = Some(Instant::now());");
  ("src/app/dots/sync.rs", 398, "Duration", "from_secs", "let ok = tokio::time::timeout(Duration::from_secs(8), client.mark_read(&key, at))");
  ("src/app/dots/sync.rs", 486, "Instant", "now", ".or_insert((message.created_at, Instant::now()));");
  ("src/app/dots/sync.rs", 561, "Instant", "now", "room.sync.last_snapshot = Some(Instant::now());");
  ("src/app/event_dispatch/legacy.rs", 131, "Instant", "now", "Instant::now(),");
  ("src/app/event_dispatch/legacy.rs", 275, "Instant", "now", "Instant::now(),");
  ("src/app/event_dispatch/legacy.rs", 586, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 10), async {");
  ("src/app/event_dispatch/legacy.rs", 626, "Instant", "now", "self.recap.reset_for_new_thread(Instant::now());");
  ("src/app/event_dispatch/legacy.rs", 627, "Instant", "now", "self.recap.seed_from_turns(&retained_turns, Instant::now());");
  ("src/app/event_dispatch.rs", 35, "Duration", "from_secs", "pub(super) const SHUTDOWN_FIRST_EXIT_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 2);");
  ("src/app/event_dispatch.rs", 593, "Instant", "now", "Instant::now(),");
  ("src/app/event_dispatch.rs", 802, "Instant", "now", "tokio::time::Instant::now() + COMMIT_ANIMATION_TICK,");
  ("src/app/event_dispatch.rs", 1663, "Duration", "from_secs", "let timeout = self.chat_widget.daybreak_refresh_pending.then_some(Duration::from_secs(/*secs*/ 5));");
  ("src/app/event_dispatch.rs", 1939, "Instant", "now", "crate::activation_key_guard::ActivationKeyGuard::for_task_action(key, std::time::Instant::now()),");
  ("src/app/event_dispatch.rs", 2317, "Instant", "now", ".should_generate(tokio::time::Instant::now().into_std())");
  ("src/app/event_dispatch.rs", 2714, "Duration", "from_secs", "let _ = tokio::time::timeout(Duration::from_secs(/*secs*/ 3), pending.closed()).await;");
  ("src/app/exit_summary.rs", 67, "Instant", "now", "let now = tokio::time::Instant::now();");
  ("src/app/experimental_features_tests.rs", 76, "Duration", "from_secs", "let result = tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 15), response_rx)");
  ("src/app/history_pagination.rs", 24, "Duration", "from_secs", "const SCROLLBACK_REFILL_MAX_WAIT: Duration = Duration::from_secs(5);");
  ("src/app/history_pagination.rs", 604, "Instant", "now", "Some(Instant::now() + SCROLLBACK_REFILL_MAX_WAIT);");
  ("src/app/model_welcome/launch.rs", 259, "Duration", "from_millis", "let timeout = super::Duration::from_millis(250);");
  ("src/app/model_welcome/star.rs", 173, "Duration", "from_secs_f", "let duration = Duration::from_secs_f64(seconds);");
  ("src/app/model_welcome/star.rs", 333, "Duration", "from_millis", "Some(time) if time < duration => Duration::from_millis(50).min(duration - time),");
  ("src/app/model_welcome/star.rs", 334, "Duration", "from_millis", "_ => Duration::from_millis(200),");
  ("src/app/model_welcome.rs", 229, "Instant", "now", "started: start.then(Instant::now).or_else(|| last?.0.started),");
  ("src/app/model_welcome_tests.rs", 35, "Duration", "from_secs_f", "let elapsed = Some(Duration::from_secs_f64(seconds));");
  ("src/app/model_welcome_tests.rs", 38, "Duration", "ZERO", "let delay = star::render(sky, &mut frame, elapsed, Duration::ZERO, source, model);");
  ("src/app/model_welcome_tests.rs", 71, "Duration", "from_millis", "assert_eq!(tick, Some(Duration::from_millis(200)));");
  ("src/app/model_welcome_tests.rs", 76, "Duration", "from_millis", "let tick = Some(Duration::from_millis(200));");
  ("src/app/model_welcome_tests.rs", 77, "Duration", "from_secs", "let day = Duration::from_secs(86_400);");
  ("src/app/model_welcome_tests.rs", 89, "Duration", "ZERO", "let entrance = paint(Some(Duration::ZERO), Duration::ZERO);");
  ("src/app/model_welcome_tests.rs", 89, "Duration", "ZERO", "let entrance = paint(Some(Duration::ZERO), Duration::ZERO);");
  ("src/app/model_welcome_tests.rs", 90, "Duration", "from_millis", "assert_eq!(entrance.1, Some(Duration::from_millis(50)));");
  ("src/app/model_welcome_tests.rs", 91, "Duration", "from_millis", "let (settled, delay) = paint(Some(Duration::from_millis(2400)), Duration::ZERO);");
  ("src/app/model_welcome_tests.rs", 91, "Duration", "ZERO", "let (settled, delay) = paint(Some(Duration::from_millis(2400)), Duration::ZERO);");
  ("src/app/model_welcome_tests.rs", 92, "Duration", "from_secs", "let (draft, later) = paint(/*entrance*/ None, day + Duration::from_secs(2));");
  ("src/app/native_history_tests.rs", 83, "Duration", "ZERO", "export.complete(Duration::ZERO, Err(\"cancelled\".into()));");
  ("src/app/native_history_tests.rs", 89, "Duration", "ZERO", "calls.complete(\"query\", Duration::ZERO, Err(\"cancelled\".into()));");
  ("src/app/native_history_tests.rs", 193, "Duration", "ZERO", "Duration::ZERO,");
  ("src/app/owned_transcript.rs", 960, "Instant", "now", "let now = Instant::now();");
  ("src/app/owned_transcript.rs", 1235, "Duration", "from_millis", "(animating || loading).then_some(Duration::from_millis(50)),");
  ("src/app/owned_transcript.rs", 1359, "Duration", "from_millis", "tick.then_some(Duration::from_millis(50)),");
  ("src/app/owned_transcript_input_tests.rs", 876, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(/*secs*/ 1)).await;");
  ("src/app/owned_transcript_input_tests.rs", 924, "Duration", "from_millis", "tokio::time::advance(Duration::from_millis(10)).await;");
  ("src/app/owned_transcript_input_tests.rs", 957, "Duration", "from_millis", "tokio::time::advance(Duration::from_millis(10)).await;");
  ("src/app/owned_transcript_input_tests.rs", 1021, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(/*secs*/ 1)).await;");
  ("src/app/pane_motion.rs", 9, "Duration", "from_millis", "const SLIDE_DURATION: Duration = Duration::from_millis(180);");
  ("src/app/pane_motion.rs", 24, "Instant", "now", "self.slide = Some((Instant::now(), self.fraction));");
  ("src/app/platform_actions.rs", 40, "Duration", "from_secs", "Duration::from_secs(5),");
  ("src/app/platform_actions.rs", 195, "Instant", "now", "self.windows_sandbox.setup_started_at = Some(Instant::now());");
  ("src/app/platform_actions.rs", 198, "Duration", "from_secs", "std::time::Duration::from_secs(15),");
  ("src/app/rate_limit_refresh.rs", 43, "Instant", "now", ".unwrap_or_else(Instant::now),");
  ("src/app/rate_limit_refresh.rs", 75, "Instant", "now", "self.last_requested_at = Some(Instant::now());");
  ("src/app/rate_limit_refresh.rs", 109, "Instant", "now", "self.last_requested_at = Some(Instant::now());");
  ("src/app/realtime_settings.rs", 11, "Duration", "from_secs", "const VOICE_SETTINGS_TIMEOUT: std::time::Duration = std::time::Duration::from_secs(15);");
  ("src/app/recap.rs", 36, "Duration", "from_secs", "pub(super) const RECAP_DELAY: Duration = Duration::from_secs(/*secs*/ 30 * 60);");
  ("src/app/recap.rs", 39, "Duration", "from_secs", "const RECAP_RETRY_DELAY: Duration = Duration::from_secs(/*secs*/ 30);");
  ("src/app/recap.rs", 310, "Instant", "now", ".should_generate(tokio::time::Instant::now().into_std()),");
  ("src/app/recap.rs", 493, "Instant", "now", "self.note_focus_lost(Instant::now());");
  ("src/app/recap.rs", 495, "Instant", "now", "let now = Instant::now();");
  ("src/app/recap_tests.rs", 326, "Instant", "now", "let now = Instant::now();");
  ("src/app/recap_tests.rs", 342, "Instant", "now", "let started = Instant::now();");
  ("src/app/recap_tests.rs", 353, "Duration", "from_secs", "assert!(!state.should_generate(focus_lost + RECAP_DELAY - Duration::from_secs(/*secs*/ 1)));");
  ("src/app/recap_tests.rs", 359, "Instant", "now", "let focus_lost = Instant::now();");
  ("src/app/recap_tests.rs", 367, "Duration", "from_secs", "let last_completed_turn_at = focus_lost + Duration::from_secs(/*secs*/ 30);");
  ("src/app/recap_tests.rs", 376, "Instant", "now", "let focus_lost = Instant::now();");
  ("src/app/recap_tests.rs", 393, "Instant", "now", "let focus_lost = Instant::now();");
  ("src/app/recap_tests.rs", 401, "Duration", "from_secs", "state.note_focus_lost(focus_lost + Duration::from_secs(/*secs*/ 30));");
  ("src/app/recap_tests.rs", 408, "Instant", "now", "let now = Instant::now();");
  ("src/app/recap_tests.rs", 424, "Instant", "now", "state.note_focus_lost(Instant::now());");
  ("src/app/recap_tests.rs", 485, "Instant", "now", "let now = Instant::now();");
  ("src/app/recap_tests.rs", 497, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(/*secs*/ 30 * 60 - 1)).await;");
  ("src/app/recap_tests.rs", 501, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(/*secs*/ 1)).await;");
  ("src/app/recap_tests.rs", 514, "Instant", "now", "let first_turn = Instant::now();");
  ("src/app/recap_tests.rs", 527, "Duration", "from_secs", "let elapsed = Duration::from_secs(/*secs*/ 1);");
  ("src/app/recap_tests.rs", 552, "Instant", "now", "let now = Instant::now();");
  ("src/app/recap_tests.rs", 598, "Instant", "now", "let now = Instant::now();");
  ("src/app/recap_tests.rs", 615, "Duration", "from_secs", "let fifth_turn = fourth_turn + Duration::from_secs(/*secs*/ 1);");
  ("src/app/recap_tests.rs", 623, "Instant", "now", "let now = Instant::now();");
  ("src/app/recap_tests.rs", 634, "Duration", "from_secs", "let replaced_at = now + Duration::from_secs(/*secs*/ 30);");
  ("src/app/recap_tests.rs", 644, "Instant", "now", "let now = Instant::now();");
  ("src/app/recap_tests.rs", 665, "Instant", "now", "let now = Instant::now();");
  ("src/app/recap_tests.rs", 1061, "Instant", "now", ".note_turn_finished(&TurnStatus::Completed, Instant::now());");
  ("src/app/recap_tests.rs", 1079, "Instant", "now", ".note_turn_finished(&TurnStatus::Failed, Instant::now());");
  ("src/app/reconnect/background.rs", 118, "Duration", "from_secs", "result = tokio::time::timeout(Duration::from_secs(/*secs*/ 10), attempt) => {");
  ("src/app/reconnect.rs", 78, "Instant", "now", "|| tokio::time::Instant::now() + Duration::from_secs(/*secs*/ 120);");
  ("src/app/reconnect.rs", 78, "Duration", "from_secs", "|| tokio::time::Instant::now() + Duration::from_secs(/*secs*/ 120);");
  ("src/app/reconnect.rs", 92, "Duration", "from_secs", "tokio::time::sleep(Duration::from_secs(delay)).await;");
  ("src/app/reconnect.rs", 467, "Instant", "now", "tokio::time::Instant::now() + Duration::from_secs(/*secs*/ 120),");
  ("src/app/reconnect.rs", 467, "Duration", "from_secs", "tokio::time::Instant::now() + Duration::from_secs(/*secs*/ 120),");
  ("src/app/reconnect.rs", 724, "Instant", "now", "self.recap.seed_from_turns(&snapshot.turns, Instant::now());");
  ("src/app/reconnect.rs", 747, "Instant", "now", "self.schedule_recap_check(id, Instant::now());");
  ("src/app/remote_control.rs", 18, "Duration", "from_secs", "const OPERATION_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 30);");
  ("src/app/resize_reflow.rs", 330, "Instant", "now", "} else if self.transcript_reflow.pending_is_due(Instant::now()) {");
  ("src/app/resize_reflow.rs", 423, "Instant", "now", "if Instant::now() < deadline || self.overlay.is_some() || !self.transcript_cells.is_empty()");
  ("src/app/resize_reflow.rs", 505, "Instant", "now", "let now = Instant::now();");
  ("src/app/resume_preparation.rs", 71, "Duration", "from_secs", "const CLOUD_REQUEST_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 15);");
  ("src/app/resume_preparation.rs", 81, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(/*millis*/ 500)).await;");
  ("src/app/resume_preparation.rs", 82, "Duration", "from_secs", "let mut delay = Duration::from_secs(/*secs*/ 5);");
  ("src/app/resume_preparation.rs", 99, "Duration", "from_secs", "delay = (delay * 2).min(Duration::from_secs(/*secs*/ 30));");
  ("src/app/resume_preparation.rs", 591, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(delay_ms)).await;");
  ("src/app/retained_reply_tests.rs", 169, "Duration", "from_secs", "timeout(Duration::from_secs(/*secs*/ 5), command_replies.recv()).await?,");
  ("src/app/retained_reply_tests.rs", 176, "Duration", "from_secs", "timeout(Duration::from_secs(/*secs*/ 5), patch_replies.recv()).await?,");
  ("src/app/retained_reply_tests.rs", 290, "Duration", "from_secs", "timeout(Duration::from_secs(/*secs*/ 5), replies.recv()).await?,");
  ("src/app/root_view.rs", 145, "Instant", "now", "parked_at: std::time::Instant::now(),");
  ("src/app/side.rs", 508, "Instant", "now", "Instant::now(),");
  ("src/app/side.rs", 982, "Instant", "now", "started: Instant::now(),");
  ("src/app/side_focus.rs", 107, "Instant", "now", "started: Instant::now(),");
  ("src/app/side_focus.rs", 277, "Instant", "now", "Instant::now(),");
  ("src/app/side_focus.rs", 533, "Instant", "now", "Instant::now(),");
  ("src/app/side_focus.rs", 550, "Instant", "now", "Instant::now(),");
  ("src/app/side_pane.rs", 311, "Instant", "now", "std::time::Instant::now(),");
  ("src/app/side_pane.rs", 593, "Instant", "now", "let now = std::time::Instant::now();");
  ("src/app/sidebar_agent_status_tests.rs", 521, "Duration", "from_secs", "let mut discovery = tokio::time::timeout(std::time::Duration::from_secs(5), async {");
  ("src/app/sidebar_agent_status_tests.rs", 704, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(5), async {");
  ("src/app/sidebar_close.rs", 227, "Instant", "now", "Instant::now(),");
  ("src/app/sidebar_document/cloud_tests.rs", 78, "Duration", "from_secs", "let timeout = std::time::Duration::from_secs(5);");
  ("src/app/sidebar_document/desktop_request.rs", 43, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(10);");
  ("src/app/sidebar_document/desktop_request.rs", 43, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(10);");
  ("src/app/sidebar_document/desktop_request.rs", 101, "Instant", "now", "tx.is_closed() || Instant::now() >= deadline");
  ("src/app/sidebar_document/desktop_request.rs", 161, "Duration", "from_secs", "let duration = Duration::from_secs(4);");
  ("src/app/sidebar_document/diff.rs", 117, "Instant", "now", "State::Loading(Instant::now(), /*position*/ None),");
  ("src/app/sidebar_document/path_actions.rs", 256, "Instant", "now", "expires_at: Instant::now() + Duration::from_secs(/*secs*/ 5),");
  ("src/app/sidebar_document/path_actions.rs", 256, "Duration", "from_secs", "expires_at: Instant::now() + Duration::from_secs(/*secs*/ 5),");
  ("src/app/sidebar_document/path_actions.rs", 361, "Instant", "now", "let now = Instant::now();");
  ("src/app/sidebar_document/path_actions_tests.rs", 16, "Instant", "now", "deadline: Instant::now(),");
  ("src/app/sidebar_document/path_actions_tests.rs", 30, "Instant", "now", "deadline: Instant::now(),");
  ("src/app/sidebar_document/path_actions_tests.rs", 58, "Instant", "now", "*expires_at = Instant::now();");
  ("src/app/sidebar_document/path_actions_tests.rs", 94, "Instant", "now", "deadline: Instant::now(),");
  ("src/app/sidebar_document/path_actions_tests.rs", 122, "Instant", "now", "deadline: Instant::now(),");
  ("src/app/sidebar_document/path_actions_tests.rs", 183, "Instant", "now", "deadline: Instant::now(),");
  ("src/app/sidebar_document/path_actions_tests.rs", 199, "Instant", "now", "deadline: Instant::now(),");
  ("src/app/sidebar_document/path_actions_tests.rs", 218, "Instant", "now", "expires_at: Instant::now() + Duration::from_secs(4),");
  ("src/app/sidebar_document/path_actions_tests.rs", 218, "Duration", "from_secs", "expires_at: Instant::now() + Duration::from_secs(4),");
  ("src/app/sidebar_document/watch.rs", 28, "Duration", "from_secs", "const FOLDER_TIMEOUT: Duration = Duration::from_secs(3);");
  ("src/app/sidebar_document/watch.rs", 317, "Instant", "now", "let deadline = Instant::now() + FOLDER_TIMEOUT;");
  ("src/app/sidebar_document/watch.rs", 401, "Duration", "from_secs", "_ = tokio::time::sleep(Duration::from_secs(3)), if poll || retry => {}");
  ("src/app/sidebar_document/watch.rs", 437, "Duration", "from_secs", "let (file, result) = tokio::time::timeout(Duration::from_secs(5), load())");
  ("src/app/sidebar_document/watch.rs", 460, "Duration", "from_secs", "_ = tokio::time::sleep(Duration::from_secs(3)) => {}");
  ("src/app/sidebar_document.rs", 239, "Instant", "now", "self.state = State::Loading(Instant::now(), /*position*/ None);");
  ("src/app/sidebar_document.rs", 572, "Instant", "now", "self.state = State::Loading(Instant::now(), /*position*/ None);");
  ("src/app/sidebar_document.rs", 758, "Duration", "from_millis", "frames.schedule_frame_in(std::time::Duration::from_millis(45));");
  ("src/app/sidebar_document.rs", 818, "Instant", "now", "let now = Instant::now();");
  ("src/app/sidebar_document.rs", 1177, "Instant", "now", "doc.state = State::Loading(Instant::now(), doc.position());");
  ("src/app/sidebar_document.rs", 1266, "Instant", "now", "State::Loading(Instant::now(), /*position*/ None),");
  ("src/app/sidebar_document.rs", 1291, "Instant", "now", "doc.state = State::Loading(Instant::now(), doc.position());");
  ("src/app/sidebar_document.rs", 1370, "Instant", "now", "doc.state = State::Loading(Instant::now(), /*position*/ None);");
  ("src/app/sidebar_document_tests.rs", 73, "Duration", "from_secs", "let event = tokio::time::timeout(std::time::Duration::from_secs(5), events.recv())");
  ("src/app/sidebar_document_tests.rs", 229, "Duration", "from_secs", "let event = tokio::time::timeout(std::time::Duration::from_secs(5), events.recv())");
  ("src/app/sidebar_document_tests.rs", 1223, "Instant", "now", "deadline: Instant::now(),");
  ("src/app/sidebar_document_tests.rs", 1236, "Instant", "now", "deadline: Instant::now(),");
  ("src/app/sidebar_document_tests.rs", 1274, "Duration", "from_secs", "let busy = tokio::time::timeout(std::time::Duration::from_secs(5), async {");
  ("src/app/sidebar_document_tests.rs", 1349, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(10), async {");
  ("src/app/sidebar_input_chooser.rs", 419, "Instant", "now", "Instant::now(),");
  ("src/app/sidebar_loading.rs", 272, "Instant", "now", "let started = Instant::now();");
  ("src/app/sidebar_open_in_codex_tests.rs", 454, "Duration", "from_secs", "std::time::Duration::from_secs(5),");
  ("src/app/sidebar_windows_preview_tests.rs", 67, "Instant", "now", "State::Loading(Instant::now(), /*position*/ None),");
  ("src/app/sidebar_windows_preview_tests.rs", 101, "Instant", "now", "State::Loading(Instant::now(), /*position*/ None),");
  ("src/app/sidebar_windows_preview_tests.rs", 113, "Duration", "from_secs", "}) = tokio::time::timeout(std::time::Duration::from_secs(10), events.recv()).await?");
  ("src/app/sidebar_windows_preview_tests.rs", 275, "Instant", "now", "let start = tokio::time::Instant::now();");
  ("src/app/sidebar_windows_preview_tests.rs", 278, "Duration", "from_secs", "assert_eq!(start.elapsed(), std::time::Duration::from_secs(5));");
  ("src/app/startup.rs", 366, "Instant", "now", ".protect_modal_from_held_activation_key(Instant::now());");
  ("src/app/startup.rs", 514, "Instant", "now", "let startup_started_at = Instant::now();");
  ("src/app/startup.rs", 588, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 2), read_config)");
  ("src/app/startup.rs", 905, "Instant", "now", "let thread_and_widget_started_at = Instant::now();");
  ("src/app/startup.rs", 1506, "Instant", "now", "app.recap.note_focus_lost(Instant::now());");
  ("src/app/startup.rs", 1535, "Instant", "now", "let initial_session_started_at = Instant::now();");
  ("src/app/startup.rs", 1633, "Instant", "now", "let event_stream_started_at = Instant::now();");
  ("src/app/startup.rs", 1634, "Duration", "ZERO", "tui.schedule_screen_size_recheck(Duration::ZERO);");
  ("src/app/startup.rs", 1672, "Duration", "from_secs", "let mut cloud_inventory_poll = tokio::time::interval(Duration::from_secs(/*secs*/ 10));");
  ("src/app/startup.rs", 1713, "Instant", "now", "let mut notice_poll_at = tokio::time::Instant::now() + Duration::from_secs(60);");
  ("src/app/startup.rs", 1713, "Duration", "from_secs", "let mut notice_poll_at = tokio::time::Instant::now() + Duration::from_secs(60);");
  ("src/app/startup.rs", 1987, "Instant", "now", "Some((size, Instant::now() + Duration::from_secs(/*secs*/ 15)));");
  ("src/app/startup.rs", 1987, "Duration", "from_secs", "Some((size, Instant::now() + Duration::from_secs(/*secs*/ 15)));");
  ("src/app/startup.rs", 2032, "Instant", "now", "notice_poll_at = tokio::time::Instant::now() + Duration::from_secs(60);");
  ("src/app/startup.rs", 2032, "Duration", "from_secs", "notice_poll_at = tokio::time::Instant::now() + Duration::from_secs(60);");
  ("src/app/startup.rs", 2257, "Instant", "now", "notice_poll_at = tokio::time::Instant::now();");
  ("src/app/startup.rs", 2424, "Instant", "now", "pending_resize = Some((actual, Instant::now() + Duration::from_secs(/*secs*/ 15)));");
  ("src/app/startup.rs", 2424, "Duration", "from_secs", "pending_resize = Some((actual, Instant::now() + Duration::from_secs(/*secs*/ 15)));");
  ("src/app/startup.rs", 2523, "Duration", "from_secs", "&& tokio::time::timeout(Duration::from_secs(3), app.cloud_title_shutdown.closed())");
  ("src/app/startup.rs", 2535, "Instant", "now", ".finish_pending_archives(tokio::time::Instant::now() + Duration::from_secs(/*secs*/ 5))");
  ("src/app/startup.rs", 2535, "Duration", "from_secs", ".finish_pending_archives(tokio::time::Instant::now() + Duration::from_secs(/*secs*/ 5))");
  ("src/app/statusline_picker.rs", 317, "Instant", "now", "Instant::now(),");
  ("src/app/terminal_resume.rs", 207, "Duration", "from_millis", "let mut delay = Duration::from_millis(100);");
  ("src/app/terminal_resume.rs", 225, "Duration", "from_secs", "delay = (delay * 2).min(Duration::from_secs(30));");
  ("src/app/tests/active_reconnect_tests.rs", 323, "Instant", "now", "let before_disconnect = Instant::now();");
  ("src/app/tests/active_reconnect_tests.rs", 329, "Instant", "now", "app.schedule_recap_check(id, Instant::now());");
  ("src/app/tests/active_reconnect_tests.rs", 471, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/tests/active_reconnect_tests.rs", 822, "Instant", "now", "let start = tokio::time::Instant::now();");
  ("src/app/tests/active_reconnect_tests.rs", 1015, "Duration", "from_secs", "tokio::time::sleep(Duration::from_secs(delay)).await;");
  ("src/app/tests/active_reconnect_tests.rs", 1033, "Instant", "now", "let start = tokio::time::Instant::now();");
  ("src/app/tests/active_reconnect_tests.rs", 1174, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 5),");
  ("src/app/tests/active_reconnect_tests.rs", 1215, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 5),");
  ("src/app/tests/agents_navigation_tests.rs", 906, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), rx.recv())");
  ("src/app/tests/archived_thread_tests.rs", 49, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), app_server.next_event())");
  ("src/app/tests/archived_thread_tests.rs", 118, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), app_server.next_event())");
  ("src/app/tests/backend_banner_recovery_tests.rs", 46, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 10), async {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 167, "Duration", "from_secs", ".poll_deadline(Duration::from_secs(/*secs*/ 60))");
  ("src/app/tests/backend_banner_recovery_tests.rs", 172, "Instant", "now", "let before = std::time::Instant::now();");
  ("src/app/tests/backend_banner_recovery_tests.rs", 174, "Instant", "now", "let after = std::time::Instant::now();");
  ("src/app/tests/backend_banner_recovery_tests.rs", 178, "Duration", "from_secs", "assert_eq!(interval, Duration::from_secs(seconds));");
  ("src/app/tests/backend_banner_recovery_tests.rs", 234, "Duration", "from_millis", ".set_delay(std::time::Duration::from_millis(/*millis*/ 100))");
  ("src/app/tests/backend_event_tests.rs", 332, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 5),");
  ("src/app/tests/backend_sessions_tests.rs", 61, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/tests/backend_sessions_tests.rs", 206, "Duration", "from_secs", "let retry = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/tests/backend_sessions_tests.rs", 379, "Instant", "now", "started: Instant::now(),");
  ("src/app/tests/backend_sessions_tests.rs", 602, "Duration", "from_secs", "Duration::from_secs(5),");
  ("src/app/tests/backend_sessions_tests.rs", 612, "Duration", "from_secs", "Duration::from_secs(5),");
  ("src/app/tests/backend_sessions_tests.rs", 628, "Duration", "from_secs", "Duration::from_secs(5),");
  ("src/app/tests/backend_sessions_tests.rs", 659, "Duration", "from_secs", "Duration::from_secs(5),");
  ("src/app/tests/backend_sessions_tests.rs", 696, "Duration", "from_secs", "Duration::from_secs(5),");
  ("src/app/tests/background_exit_tests.rs", 264, "Instant", "now", ".finish_pending_archives(tokio::time::Instant::now())");
  ("src/app/tests/background_exit_tests.rs", 320, "Instant", "now", "let now = tokio::time::Instant::now();");
  ("src/app/tests/background_exit_tests.rs", 586, "Duration", "from_secs", "let turn_id = time::timeout(Duration::from_secs(/*secs*/ 10), async {");
  ("src/app/tests/background_task_defaults_tests.rs", 1235, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(3), async {");
  ("src/app/tests/background_task_defaults_tests.rs", 1259, "Duration", "from_secs", "let result = tokio::time::timeout(Duration::from_secs(30), async {");
  ("src/app/tests/browsing_pagination_tests.rs", 80, "Duration", "from_secs", "let first_event = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), event_rx.recv())");
  ("src/app/tests/browsing_pagination_tests.rs", 129, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), event_rx.recv())");
  ("src/app/tests/cloud_rows_tests.rs", 100, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(15), open).await?");
  ("src/app/tests/cloud_rows_tests.rs", 106, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(15), open).await?");
  ("src/app/tests/cloud_rows_tests.rs", 112, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(15), open).await?");
  ("src/app/tests/cloud_rows_tests.rs", 118, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(15), open).await?");
  ("src/app/tests/cloud_rows_tests.rs", 124, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(15), open).await?");
  ("src/app/tests/cloud_rows_tests.rs", 130, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(15), open).await?");
  ("src/app/tests/cloud_rows_tests.rs", 136, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(15), open).await?");
  ("src/app/tests/command_auth_daybreak_tests.rs", 147, "Duration", "from_secs", "let checked = tokio::time::timeout(Duration::from_secs(/*secs*/ 10), async {");
  ("src/app/tests/config_toggles_tests.rs", 28, "Duration", "from_secs", "let event = timeout(Duration::from_secs(/*secs*/ 10), events.recv())");
  ("src/app/tests/config_toggles_tests.rs", 131, "Duration", "from_secs", "let request = timeout(Duration::from_secs(/*secs*/ 5), rx.recv())");
  ("src/app/tests/conversation_width_tests.rs", 64, "Duration", "ZERO", "std::time::Duration::ZERO,");
  ("src/app/tests/disconnect_tests.rs", 128, "Duration", "from_secs", "let history = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/tests/disconnect_tests.rs", 137, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(/*millis*/ 10)).await;");
  ("src/app/tests/disconnect_tests.rs", 476, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(/*secs*/ 119)).await;");
  ("src/app/tests/disconnect_tests.rs", 608, "Instant", "now", "ReconnectPresentation::Startup(tokio::time::Instant::now());");
  ("src/app/tests/key_chords.rs", 125, "Instant", "now", "std::time::Instant::now(),");
  ("src/app/tests/key_chords.rs", 617, "Duration", "from_millis", "tokio::time::advance(std::time::Duration::from_millis(/*millis*/ 650)).await;");
  ("src/app/tests/key_chords.rs", 779, "Instant", "now", "let before_prefix = std::time::Instant::now();");
  ("src/app/tests/key_chords.rs", 939, "Instant", "now", "std::time::Instant::now(),");
  ("src/app/tests/key_chords.rs", 2194, "Duration", "from_millis", "tokio::time::advance(std::time::Duration::from_millis(elapsed)).await;");
  ("src/app/tests/key_chords.rs", 2321, "Duration", "from_millis", "tokio::time::advance(std::time::Duration::from_millis(90)).await;");
  ("src/app/tests/key_chords.rs", 2341, "Instant", "now", "started: std::time::Instant::now(),");
  ("src/app/tests/model_catalog.rs", 120, "Duration", "from_secs", "let mut loaded = tokio::time::timeout(Duration::from_secs(/*secs*/ 10), async {");
  ("src/app/tests/model_defaults_tests.rs", 419, "Duration", "from_secs", "let (result, ()) = tokio::time::timeout(std::time::Duration::from_secs(5), async {");
  ("src/app/tests/model_defaults_tests.rs", 739, "Duration", "from_secs", "let (result, ()) = tokio::time::timeout(std::time::Duration::from_secs(5), async {");
  ("src/app/tests/model_defaults_tests.rs", 1136, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(30), default_switch)");
  ("src/app/tests/model_defaults_tests.rs", 1154, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(30), switch)");
  ("src/app/tests/model_defaults_tests.rs", 1187, "Duration", "from_secs", "assert!(tokio::time::timeout(std::time::Duration::from_secs(5), submit).await??);");
  ("src/app/tests/model_defaults_tests.rs", 1189, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(5), worker).await??;");
  ("src/app/tests/navigation_reconnect_tests.rs", 192, "Instant", "now", "app.windows_sandbox.setup_started_at = Some(Instant::now());");
  ("src/app/tests/navigation_reconnect_tests.rs", 412, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/tests/new_session_tests.rs", 352, "Duration", "ZERO", ".poll_deadline(std::time::Duration::ZERO)");
  ("src/app/tests/new_session_tests.rs", 2180, "Instant", "now", ".protect_modal_from_held_activation_key(Instant::now());");
  ("src/app/tests/new_session_tests.rs", 2291, "Duration", "from_secs", "let reply = tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/tests/new_session_tests.rs", 3405, "Duration", "from_millis", "tokio::time::sleep(std::time::Duration::from_millis(70)).await;");
  ("src/app/tests/new_session_tests.rs", 3409, "Duration", "from_millis", "tokio::time::sleep(std::time::Duration::from_millis(5)).await;");
  ("src/app/tests/new_session_tests.rs", 3410, "Instant", "now", "late_input_at.set(Some(std::time::Instant::now()));");
  ("src/app/tests/pagination_completion_tests.rs", 190, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), events.recv())");
  ("src/app/tests/pagination_completion_tests.rs", 405, "Duration", "from_secs", "let final_event = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), event_rx.recv())");
  ("src/app/tests/pagination_completion_tests.rs", 810, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(5), events.recv())");
  ("src/app/tests/pagination_completion_tests.rs", 830, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(5), events.recv())");
  ("src/app/tests/pagination_completion_tests.rs", 841, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(5), async {");
  ("src/app/tests/pagination_completion_tests.rs", 858, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(5), events.recv())");
  ("src/app/tests/patch_approval_tests.rs", 88, "Instant", "now", "app.drain_active_thread_events_until(tui, Instant::now() + Duration::from_secs(/*secs*/ 1))");
  ("src/app/tests/patch_approval_tests.rs", 88, "Duration", "from_secs", "app.drain_active_thread_events_until(tui, Instant::now() + Duration::from_secs(/*secs*/ 1))");
  ("src/app/tests/permission_selection_tests.rs", 233, "Duration", "from_secs", "let event = tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 2), events.recv())");
  ("src/app/tests/permission_selection_tests.rs", 256, "Duration", "from_secs", "let event = tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 2), events.recv())");
  ("src/app/tests/plugin_catalog.rs", 38, "Duration", "from_secs", "let refresh_result = tokio::time::timeout(Duration::from_secs(5), async {");
  ("src/app/tests/projectless_tests.rs", 211, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 30), async {");
  ("src/app/tests/projectless_tests.rs", 227, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(/*millis*/ 10)).await;");
  ("src/app/tests/rate_limits.rs", 190, "Duration", "days", "resets_at: (chrono::Local::now() + chrono::Duration::days(/*days*/ 1)).timestamp(),");
  ("src/app/tests/rate_limits.rs", 337, "Instant", "now", "assert!(app.rate_limit_poll_deadline().unwrap() <= std::time::Instant::now());");
  ("src/app/tests/rate_limits.rs", 416, "Instant", "now", "assert!(app.rate_limit_poll_deadline().unwrap() <= std::time::Instant::now());");
  ("src/app/tests/rate_limits.rs", 516, "Instant", "now", ".is_some_and(|deadline| deadline <= std::time::Instant::now()),");
  ("src/app/tests/realtime_handoff_e2e.rs", 195, "Duration", "from_secs", "let speech = timeout(Duration::from_secs(15), async {");
  ("src/app/tests/realtime_handoff_e2e.rs", 231, "Duration", "from_secs", "Duration::from_secs(5),");
  ("src/app/tests/realtime_handoff_e2e.rs", 304, "Duration", "from_secs", "timeout(Duration::from_secs(10), async {");
  ("src/app/tests/realtime_requests.rs", 130, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(10), async {");
  ("src/app/tests/realtime_requests.rs", 363, "Duration", "from_secs", "std::time::Duration::from_secs(10),");
  ("src/app/tests/realtime_requests.rs", 368, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(10), requests.recv())");
  ("src/app/tests/recap_generation_tests.rs", 49, "Instant", "now", "let ready_at = Instant::now();");
  ("src/app/tests/recap_generation_tests.rs", 146, "Duration", "from_secs", "let started_event = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), app_event_rx.recv())");
  ("src/app/tests/recap_generation_tests.rs", 153, "Duration", "from_secs", "let generated_event = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/tests/recap_generation_tests.rs", 260, "Duration", "from_secs", "let started_event = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), app_event_rx.recv())");
  ("src/app/tests/recap_generation_tests.rs", 320, "Duration", "from_secs", "let stale = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), app_event_rx.recv())");
  ("src/app/tests/recap_generation_tests.rs", 329, "Duration", "from_secs", "let next = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), app_event_rx.recv()).await?;");
  ("src/app/tests/recap_generation_tests.rs", 387, "Instant", "now", "app.schedule_recap_check(thread_id, Instant::now());");
  ("src/app/tests/recap_generation_tests.rs", 410, "Duration", "from_secs", "let started_event = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), app_event_rx.recv())");
  ("src/app/tests/recap_generation_tests.rs", 417, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/tests/recap_generation_tests.rs", 466, "Duration", "from_secs", "let started_event = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), app_event_rx.recv())");
  ("src/app/tests/resume_shutdown_tests.rs", 40, "Duration", "from_secs", "let closed = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/tests/resume_shutdown_tests.rs", 128, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 10),");
  ("src/app/tests/safety_buffering.rs", 127, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 5),");
  ("src/app/tests/safety_buffering.rs", 156, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 5),");
  ("src/app/tests/safety_buffering.rs", 255, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(5), server.next_event())");
  ("src/app/tests/safety_buffering.rs", 499, "Duration", "from_secs", "time::timeout(Duration::from_secs(/*secs*/ 5), request).await?;");
  ("src/app/tests/safety_buffering.rs", 536, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 5),");
  ("src/app/tests/safety_buffering.rs", 1293, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 5),");
  ("src/app/tests/safety_buffering.rs", 1414, "Duration", "from_secs", "let timeout = tokio::time::sleep(std::time::Duration::from_secs(/*secs*/ 5));");
  ("src/app/tests/saved_chat_loading_tests.rs", 51, "Duration", "from_secs", "let deadline = std::time::Duration::from_secs(/*secs*/ 5);");
  ("src/app/tests/security_setup_tests.rs", 68, "Duration", "from_secs", "let notice = tokio::time::timeout(Duration::from_secs(5), async {");
  ("src/app/tests/security_setup_tests.rs", 146, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(5), async {");
  ("src/app/tests/security_setup_tests.rs", 256, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(5), events.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 410, "Duration", "from_secs", "let command = tokio::time::timeout(Duration::from_secs(/*secs*/ 1), commands.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 424, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(/*secs*/ 1), events.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 954, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 16), &mut attempt.task).await??;");
  ("src/app/tests/session_lifecycle_requests.rs", 966, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(/*secs*/ 300)).await;");
  ("src/app/tests/session_lifecycle_requests.rs", 969, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 1), &mut attempt.task).await??;");
  ("src/app/tests/session_lifecycle_requests.rs", 1166, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(/*secs*/ 10)).await;");
  ("src/app/tests/session_lifecycle_requests.rs", 1228, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 1),");
  ("src/app/tests/session_lifecycle_requests.rs", 1602, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), commands.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 1791, "Duration", "from_secs", "let timeout = Duration::from_secs(/*secs*/ 5);");
  ("src/app/tests/session_lifecycle_requests.rs", 4110, "Instant", "now", "let outage_started = tokio::time::Instant::now();");
  ("src/app/tests/session_lifecycle_requests.rs", 4113, "Duration", "from_secs", "assert!(outage_started.elapsed() > Duration::from_secs(/*secs*/ 15));");
  ("src/app/tests/session_lifecycle_requests.rs", 5016, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(15), events.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 6294, "Duration", "from_secs", "let request = tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/tests/session_lifecycle_requests.rs", 6340, "Duration", "from_secs", "let params = tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/tests/session_lifecycle_requests.rs", 6479, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), events.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 6606, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), events.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 6974, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 5),");
  ("src/app/tests/session_lifecycle_requests.rs", 7318, "Duration", "from_secs", "_ = tokio::time::sleep(std::time::Duration::from_secs(/*secs*/ 5)) => {");
  ("src/app/tests/session_lifecycle_requests.rs", 7357, "Duration", "from_secs", "let registration = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), events.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 7535, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(5), completion)");
  ("src/app/tests/session_lifecycle_requests.rs", 7735, "Duration", "from_secs", "let event = tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), events.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 7767, "Duration", "from_secs", "let completed = tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/tests/session_lifecycle_requests.rs", 7797, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), events.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 7912, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), events.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 7962, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), events.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 8067, "Duration", "from_secs", "} = tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), events.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 8087, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), events.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 8130, "Duration", "from_secs", "let cancelled = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/tests/session_lifecycle_requests.rs", 8511, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(5), app_event_rx.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 8964, "Duration", "from_secs", "Duration::from_secs(10),");
  ("src/app/tests/session_lifecycle_requests.rs", 8991, "Instant", "now", ".expect(\"buffered page\") = Instant::now();");
  ("src/app/tests/session_lifecycle_requests.rs", 9310, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), rx.recv()).await?");
  ("src/app/tests/session_lifecycle_requests.rs", 9849, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(15), events.recv())");
  ("src/app/tests/session_lifecycle_requests.rs", 10070, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 5),");
  ("src/app/tests/session_lifecycle_requests.rs", 10156, "SystemTime", "now", "std::time::SystemTime::now() - std::time::Duration::from_secs(8 * 24 * 60 * 60),");
  ("src/app/tests/session_lifecycle_requests.rs", 10156, "Duration", "from_secs", "std::time::SystemTime::now() - std::time::Duration::from_secs(8 * 24 * 60 * 60),");
  ("src/app/tests/session_lifecycle_requests.rs", 10162, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(10), async {");
  ("src/app/tests/session_lifecycle_requests.rs", 10164, "Duration", "from_millis", "tokio::time::sleep(std::time::Duration::from_millis(50)).await;");
  ("src/app/tests/session_lifecycle_requests.rs", 10182, "Duration", "from_secs", "}) = tokio::time::timeout(std::time::Duration::from_secs(10), browser_rx.recv()).await?");
  ("src/app/tests/session_lifecycle_requests.rs", 10206, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 10),");
  ("src/app/tests/session_lifecycle_requests.rs", 11257, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(5), started_rx).await??;");
  ("src/app/tests/session_lifecycle_requests.rs", 11285, "Duration", "from_secs", "let mut completion = tokio::time::timeout(Duration::from_secs(5), async {");
  ("src/app/tests/session_lifecycle_requests.rs", 11392, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), events.recv())");
  ("src/app/tests/side_chat_policy_tests.rs", 232, "Duration", "from_secs", "let event = time::timeout(Duration::from_secs(/*secs*/ 5), events.recv())");
  ("src/app/tests/side_chat_policy_tests.rs", 317, "Duration", "from_secs", "time::timeout(Duration::from_secs(15), async {");
  ("src/app/tests/side_chat_policy_tests.rs", 462, "Duration", "from_secs", "let event = time::timeout(Duration::from_secs(5), events.recv())");
  ("src/app/tests/side_chat_policy_tests.rs", 889, "Duration", "from_secs", "Duration::from_secs(15),");
  ("src/app/tests/side_chat_policy_tests.rs", 924, "Duration", "from_secs", "time::timeout(Duration::from_secs(15), async {");
  ("src/app/tests/sidebar_file_path_tests.rs", 151, "Duration", "from_secs", "let event = tokio::time::timeout(Duration::from_secs(5), events.recv())");
  ("src/app/tests/startup.rs", 100, "Duration", "ZERO", "Duration::ZERO,");
  ("src/app/tests/startup.rs", 111, "Instant", "now", "app.windows_sandbox.setup_started_at = Some(Instant::now());");
  ("src/app/tests/startup.rs", 150, "Instant", "now", "app.windows_sandbox.setup_started_at = Some(Instant::now());");
  ("src/app/tests/startup.rs", 641, "Instant", "now", "draft.last_composer_activity_at = Some(Instant::now() - Duration::from_millis(/*millis*/ 950));");
  ("src/app/tests/startup.rs", 641, "Duration", "from_millis", "draft.last_composer_activity_at = Some(Instant::now() - Duration::from_millis(/*millis*/ 950));");
  ("src/app/tests/startup.rs", 673, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(/*millis*/ 1100)).await;");
  ("src/app/tests/startup.rs", 994, "Duration", "ZERO", "assert!(!crossterm::event::poll(std::time::Duration::ZERO)?);");
  ("src/app/tests/startup.rs", 1032, "Duration", "ZERO", "assert!(crossterm::event::poll(std::time::Duration::ZERO)?);");
  ("src/app/tests/startup.rs", 1035, "Duration", "ZERO", "assert!(!crossterm::event::poll(std::time::Duration::ZERO)?);");
  ("src/app/tests/startup.rs", 1055, "Duration", "ZERO", "assert!(!crossterm::event::poll(std::time::Duration::ZERO)?);");
  ("src/app/tests/startup_defaults_tests.rs", 62, "Duration", "ZERO", "Duration::ZERO,");
  ("src/app/tests/startup_defaults_tests.rs", 129, "Duration", "from_secs", "let grouping_header = tokio::time::timeout(Duration::from_secs(/*secs*/ 15), async {");
  ("src/app/tests/startup_defaults_tests.rs", 151, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(/*secs*/ 3)).await;");
  ("src/app/tests/startup_defaults_tests.rs", 168, "Duration", "from_secs", "command = tokio::time::timeout(Duration::from_secs(/*secs*/ 15), commands.recv()) => {");
  ("src/app/tests/startup_defaults_tests.rs", 265, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 15), async {");
  ("src/app/tests/startup_defaults_tests.rs", 275, "Duration", "from_millis", "() = tokio::time::sleep(Duration::from_millis(/*millis*/ 20)) => {}");
  ("src/app/tests/startup_defaults_tests.rs", 297, "Duration", "from_secs", "match tokio::time::timeout(Duration::from_secs(15), proxy).await? {");
  ("src/app/tests/startup_defaults_tests.rs", 329, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 15), async {");
  ("src/app/tests/startup_defaults_tests.rs", 339, "Duration", "from_millis", "() = tokio::time::sleep(Duration::from_millis(/*millis*/ 20)) => {}");
  ("src/app/tests/startup_defaults_tests.rs", 749, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/tests/stream_animation_tests.rs", 15, "Instant", "now", "let started_at = time::Instant::now();");
  ("src/app/tests/stream_animation_tests.rs", 33, "Instant", "now", "let next_tick = time::Instant::now() + COMMIT_ANIMATION_TICK;");
  ("src/app/tests/stream_animation_tests.rs", 34, "Duration", "from_millis", "time::advance(COMMIT_ANIMATION_TICK + Duration::from_millis(/*millis*/ 1)).await;");
  ("src/app/tests/stream_animation_tests.rs", 46, "Instant", "now", "let next_tick = time::Instant::now() + COMMIT_ANIMATION_TICK;");
  ("src/app/tests/stream_animation_tests.rs", 47, "Duration", "from_millis", "time::advance(COMMIT_ANIMATION_TICK + Duration::from_millis(/*millis*/ 1)).await;");
  ("src/app/tests/streaming_interleave_e2e.rs", 120, "Duration", "from_secs", "timeout(Duration::from_secs(/*secs*/ 15), async {");
  ("src/app/tests/transcript_composer.rs", 272, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 10), async {");
  ("src/app/tests/transcript_composer.rs", 289, "Duration", "from_millis", "tokio::time::sleep(std::time::Duration::from_millis(/*millis*/ 5)).await;");
  ("src/app/tests/user_verification_routes_tests.rs", 28, "Duration", "from_secs", "time::timeout(std::time::Duration::from_secs(/*secs*/ 1), async {");
  ("src/app/tests/view_routing_tests.rs", 172, "Duration", "from_secs", "root.parked_at -= std::time::Duration::from_secs(1);");
  ("src/app/tests/view_routing_tests.rs", 636, "Duration", "from_secs", "let command = timeout(Duration::from_secs(5), commands.recv())");
  ("src/app/tests/view_routing_tests.rs", 692, "Duration", "from_secs", "let event = timeout(Duration::from_secs(5), events.recv())");
  ("src/app/tests/view_routing_tests.rs", 700, "Duration", "from_secs", "Duration::from_secs(5),");
  ("src/app/tests/view_routing_tests.rs", 1015, "Duration", "from_secs", "let stale = tokio::time::timeout(Duration::from_secs(5), events.recv())");
  ("src/app/tests/view_routing_tests.rs", 1330, "Duration", "ZERO", "Duration::ZERO,");
  ("src/app/tests/voice_merge_tests.rs", 155, "Duration", "from_secs", "timeout(Duration::from_secs(65), async {");
  ("src/app/tests/voice_merge_tests.rs", 338, "Duration", "from_secs", "timeout(Duration::from_secs(30), async {");
  ("src/app/tests.rs", 515, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 2),");
  ("src/app/tests.rs", 1101, "Duration", "from_millis", "time::timeout(Duration::from_millis(50), dropped_rx)");
  ("src/app/tests.rs", 1124, "Duration", "from_secs", "let app_event = tokio::time::timeout(Duration::from_secs(1), app_event_rx.recv())");
  ("src/app/tests.rs", 1148, "Duration", "from_secs", "let app_event = tokio::time::timeout(Duration::from_secs(1), app_event_rx.recv())");
  ("src/app/tests.rs", 1197, "Instant", "now", "app.drain_active_thread_events_until(&mut tui, Instant::now())");
  ("src/app/tests.rs", 3001, "Duration", "from_secs", "let closed = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/app/tests.rs", 3371, "Duration", "from_secs", "time::timeout(Duration::from_secs(5), async {");
  ("src/app/tests.rs", 3885, "Duration", "from_secs", "let event = time::timeout(Duration::from_secs(/*secs*/ 5), server.next_event())");
  ("src/app/tests.rs", 3961, "Duration", "from_secs", "let event = time::timeout(Duration::from_secs(/*secs*/ 5), events.recv())");
  ("src/app/tests.rs", 3999, "Duration", "from_secs", "let event = time::timeout(Duration::from_secs(/*secs*/ 5), server.next_event())");
  ("src/app/tests.rs", 4170, "Duration", "from_secs", "let event = time::timeout(Duration::from_secs(5), app_event_rx.recv())");
  ("src/app/tests.rs", 4279, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 2),");
  ("src/app/tests.rs", 4599, "Duration", "ZERO", "for elapsed in [Duration::ZERO, Duration::from_millis(90)] {");
  ("src/app/tests.rs", 4599, "Duration", "from_millis", "for elapsed in [Duration::ZERO, Duration::from_millis(90)] {");
  ("src/app/tests.rs", 5388, "Duration", "from_secs", "let event = time::timeout(Duration::from_secs(5), app_event_rx.recv())");
  ("src/app/tests.rs", 5791, "Duration", "from_secs", "let event = time::timeout(Duration::from_secs(/*secs*/ 5), app_event_rx.recv())");
  ("src/app/thread_routing.rs", 21, "Duration", "from_secs", "const REALTIME_STOP_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 1);");
  ("src/app/thread_routing.rs", 1337, "Instant", "now", "let now = Instant::now();");
  ("src/app/thread_routing.rs", 1908, "Instant", "now", "let now = Instant::now();");
  ("src/app/thread_routing.rs", 1944, "Instant", "now", "let now = Instant::now();");
  ("src/app/thread_routing.rs", 2084, "Instant", "now", "let frame_deadline = Instant::now() + tui::TARGET_FRAME_INTERVAL;");
  ("src/app/thread_routing.rs", 2097, "Instant", "now", "if Instant::now() >= frame_deadline {");
  ("src/app/thread_routing.rs", 2413, "Instant", "now", ".observe(&notification, Instant::now());");
  ("src/app/thread_title.rs", 409, "Duration", "from_secs", "Duration::from_secs(5),");
  ("src/app/thread_title.rs", 428, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(delay_ms)).await;");
  ("src/app/thread_title_tests.rs", 365, "Duration", "from_secs", "template = template.set_delay(std::time::Duration::from_secs(/*secs*/ 60));");
  ("src/app/thread_title_tests.rs", 552, "Duration", "from_secs", "let event = tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 10), async {");
  ("src/app/thread_title_tests.rs", 558, "Duration", "from_millis", "tokio::time::sleep(std::time::Duration::from_millis(/*millis*/ 10)).await;");
  ("src/app/thread_views.rs", 494, "Instant", "now", "self.recap.reset_for_new_thread(std::time::Instant::now());");
  ("src/app/turn_tips.rs", 12, "Duration", "from_secs", "const WORKING_DELAY: Duration = Duration::from_secs(/*secs*/ 30);");
  ("src/app/turn_tips_tests.rs", 44, "Instant", "now", "let now = Instant::now();");
  ("src/app/turn_tips_tests.rs", 94, "Instant", "now", "let now = Instant::now();");
  ("src/app/turn_tips_tests.rs", 105, "Duration", "from_secs", "now + Duration::from_secs(elapsed),");
  ("src/app/turn_tips_tests.rs", 113, "Instant", "now", ".saturating_duration_since(Instant::now());");
  ("src/app/turn_tips_tests.rs", 114, "Duration", "from_secs", "assert!(remaining <= WORKING_DELAY - Duration::from_secs(elapsed));");
  ("src/app/turn_tips_tests.rs", 115, "Duration", "from_secs", "assert!(remaining > WORKING_DELAY - Duration::from_secs(elapsed + 1));");
  ("src/app/turn_tips_tests.rs", 235, "Instant", "now", "app.threads.turn_tips.current.as_mut().unwrap().started_at = Instant::now() - WORKING_DELAY;");
  ("src/app/turn_tips_tests.rs", 406, "Instant", "now", "app.turn_tip(width, Instant::now(), &tui.frame_requester())");
  ("src/app/turn_tips_tests.rs", 460, "Instant", "now", "app.threads.turn_tips.current.as_mut().unwrap().started_at = Instant::now() - WORKING_DELAY;");
  ("src/app/turn_tips_tests.rs", 625, "Instant", "now", "current.started_at = Instant::now() - WORKING_DELAY;");
  ("src/app/user_verification_tests.rs", 268, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 5),");
  ("src/app/user_verification_tests.rs", 288, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), event_rx.recv())");
  ("src/app/user_verification_tests.rs", 388, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), server).await???;");
  ("src/app/view_routing.rs", 89, "Instant", "now", ".note_turn_finished(&event.turn.status, Instant::now());");
  ("src/app.rs", 969, "Instant", "now", "Instant::now(),");
  ("src/app.rs", 1520, "Instant", "now", "let now = Instant::now();");
  ("src/app_backtrack.rs", 496, "Duration", "from_millis", ".schedule_frame_in(std::time::Duration::from_millis(50));");
  ("src/app_server_session/daybreak_api_key_compat.rs", 61, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 5),");
  ("src/app_server_session/external_agent_config_tests.rs", 106, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), session.next_event()).await?;");
  ("src/app_server_session/fs_preview_tests.rs", 292, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(5), read)");
  ("src/app_server_session/models.rs", 124, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 2),");
  ("src/app_server_session/models.rs", 225, "Duration", "from_secs", "Some(Duration::from_secs(/*secs*/ 5)),");
  ("src/app_server_session/models.rs", 462, "Instant", "now", "let mut deadline = timeout.map(|timeout| Instant::now() + timeout);");
  ("src/app_server_session/models.rs", 524, "Instant", "now", "deadline.get_or_insert_with(|| Instant::now() + Duration::from_secs(/*secs*/ 5));");
  ("src/app_server_session/models.rs", 524, "Duration", "from_secs", "deadline.get_or_insert_with(|| Instant::now() + Duration::from_secs(/*secs*/ 5));");
  ("src/app_server_session/models_tests.rs", 121, "Duration", "from_secs", "let event = tokio::time::timeout(std::time::Duration::from_secs(10), rx.recv()).await?;");
  ("src/app_server_session/models_tests.rs", 203, "Duration", "from_secs", "let budget = Duration::from_secs(/*secs*/ 5);");
  ("src/app_server_session/models_tests.rs", 204, "Duration", "from_secs", "let first_page_time = Duration::from_secs(/*secs*/ 3);");
  ("src/app_server_session/models_tests.rs", 205, "Instant", "now", "let start = Instant::now();");
  ("src/app_server_session/network_policy.rs", 104, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(5), request)");
  ("src/app_server_session/network_policy.rs", 112, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(250)).await;");
  ("src/app_server_session/network_policy_tests.rs", 46, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), reply(serde_json::Value::Null))");
  ("src/app_server_session/read_state.rs", 72, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(250)).await;");
  ("src/app_server_session/reasoning_defaults_tests.rs", 156, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 30), async {");
  ("src/app_server_session/reasoning_defaults_tests.rs", 297, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 30),");
  ("src/app_server_session/reasoning_defaults_tests.rs", 326, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 30),");
  ("src/app_server_session/rollout_history_tests.rs", 102, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(5), async {");
  ("src/app_server_session/statusline.rs", 98, "Duration", "from_secs", "match tokio::time::timeout(Duration::from_secs(/*secs*/ 2), read).await {");
  ("src/app_server_session/workspace_roots_tests.rs", 177, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 30), async {");
  ("src/app_server_session.rs", 1198, "Instant", "now", "let started_at = Instant::now();");
  ("src/app_server_session.rs", 1209, "Instant", "now", "let started_at = Instant::now();");
  ("src/app_server_session.rs", 1236, "Instant", "now", "let started_at = Instant::now();");
  ("src/app_server_session.rs", 1315, "Duration", "from_secs", "let result = tokio::time::timeout(Duration::from_secs(/*secs*/ 2), config).await;");
  ("src/bottom_pane/async_questions/state.rs", 131, "Duration", "from_secs", "Duration::from_secs(5),");
  ("src/bottom_pane/async_questions/state.rs", 187, "Duration", "from_secs", "Duration::from_secs(5),");
  ("src/bottom_pane/chat_composer/edit_history.rs", 212, "Duration", "from_millis", "last.elapsed() < Duration::from_millis(500) && cursor == self.current_cursor()");
  ("src/bottom_pane/chat_composer/edit_history.rs", 234, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/edit_history.rs", 242, "Duration", "from_secs", "now.duration_since(start) < Duration::from_secs(1)");
  ("src/bottom_pane/chat_composer/edit_history.rs", 243, "Duration", "from_millis", "&& now.duration_since(last) < Duration::from_millis(500)");
  ("src/bottom_pane/chat_composer/edit_history.rs", 396, "Instant", "now", "self.edit_history.backspace = (cursor < previous).then(|| (Instant::now(), cursor));");
  ("src/bottom_pane/chat_composer/edit_history.rs", 405, "Instant", "now", "(cursor > previous).then_some((start, Instant::now(), cursor, selection))");
  ("src/bottom_pane/chat_composer/edit_history.rs", 422, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 791, "Instant", "now", "let now = std::time::Instant::now();");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 929, "Instant", "now", "std::time::Instant::now() + PasteBurst::recommended_active_flush_delay(),");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 988, "Instant", "now", "std::time::Instant::now() + PasteBurst::recommended_active_flush_delay(),");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1160, "Duration", "from_secs", "tokio::time::advance(std::time::Duration::from_secs(10)).await;");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 49, "Instant", "now", "assert!(composer.handle_paste_enter(Instant::now()));");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 77, "Instant", "now", "composer.footer.flash.as_mut().unwrap().expires_at = Instant::now() - Duration::from_secs(1);");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 77, "Duration", "from_secs", "composer.footer.flash.as_mut().unwrap().expires_at = Instant::now() - Duration::from_secs(1);");
  ("src/bottom_pane/chat_composer/footer_state.rs", 208, "Instant", "now", "self.footer.quit_shortcut_expires_at = Instant::now()");
  ("src/bottom_pane/chat_composer/footer_state.rs", 210, "Instant", "now", ".or_else(|| Some(Instant::now()));");
  ("src/bottom_pane/chat_composer/footer_state.rs", 236, "Instant", "now", ".is_some_and(|expires_at| Instant::now() < expires_at)");
  ("src/bottom_pane/chat_composer/footer_state.rs", 454, "Instant", "now", ".and_then(|flash| flash.expires_at.checked_duration_since(Instant::now()))");
  ("src/bottom_pane/chat_composer/footer_state.rs", 520, "Instant", "now", ".is_some_and(|flash| Instant::now() < flash.expires_at)");
  ("src/bottom_pane/chat_composer/footer_state.rs", 524, "Instant", "now", "let expires_at = Instant::now()");
  ("src/bottom_pane/chat_composer/footer_state.rs", 526, "Instant", "now", ".unwrap_or_else(Instant::now);");
  ("src/bottom_pane/chat_composer/footer_state_tests.rs", 123, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 3),");
  ("src/bottom_pane/chat_composer/history_search.rs", 1226, "Instant", "now", "let mut now = Instant::now();");
  ("src/bottom_pane/chat_composer/history_search.rs", 1232, "Duration", "from_millis", "now += Duration::from_millis(1);");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 30, "Instant", "now", ".begin_with_retro_grabbed(\"\\nworld\".into(), Instant::now());");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 81, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 57, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(1)).await;");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 72, "Instant", "now", "let mut now = Instant::now();");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 86, "Duration", "from_millis", "now += Duration::from_millis(/*millis*/ 1);");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 123, "Instant", "now", "let mut now = Instant::now();");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 149, "Instant", "now", ".begin_with_retro_grabbed(\"review this\".to_string(), Instant::now());");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 169, "Instant", "now", "Instant::now() - Duration::from_secs(/*secs*/ 1),");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 169, "Duration", "from_secs", "Instant::now() - Duration::from_secs(/*secs*/ 1),");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 190, "Instant", "now", "composer.handle_input_basic_with_time(KeyEvent::from(KeyCode::Char('x')), Instant::now());");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 357, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 386, "Instant", "now", "let mut now = Instant::now();");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 387, "Duration", "from_millis", "let step = Duration::from_millis(/*millis*/ 1);");
  ("src/bottom_pane/chat_composer/reconnect.rs", 123, "Instant", "now", "let now = tokio::time::Instant::now().into_std();");
  ("src/bottom_pane/chat_composer/reconnect.rs", 144, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 3),");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 18, "Duration", "from_millis", "tokio::time::advance(Duration::from_millis(/*millis*/ 100)).await;");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 28, "Instant", "now", "tokio::time::Instant::now().into_std() + PasteBurst::recommended_flush_delay(),");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 72, "Instant", "now", "tokio::time::Instant::now().into_std() + PasteBurst::recommended_flush_delay(),");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 115, "Instant", "now", "let now = std::time::Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle.rs", 37, "Duration", "from_millis", "const FRAME_TICK: Duration = Duration::from_millis(/*millis*/ 150);");
  ("src/bottom_pane/chat_composer/sparkle.rs", 38, "Duration", "from_secs", "const IDLE_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 15);");
  ("src/bottom_pane/chat_composer/sparkle.rs", 39, "Duration", "from_secs", "const IDLE_FADE: Duration = Duration::from_secs(/*secs*/ 1);");
  ("src/bottom_pane/chat_composer/sparkle.rs", 346, "Instant", "now", "self.render_sparkle_at(area, textarea, cursor, Instant::now(), buf);");
  ("src/bottom_pane/chat_composer/sparkle.rs", 373, "Duration", "ZERO", "let elapsed = since.map_or(Duration::ZERO, |since| now.saturating_duration_since(since));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 116, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 125, "Duration", "from_secs", "let (later, _) = draw(&pane.composer, width, now + Duration::from_secs(/*secs*/ 2));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 178, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 190, "Duration", "from_millis", "now + Duration::from_millis(/*millis*/ 14_500),");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 229, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 258, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 374, "Instant", "now", "let started = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 375, "Duration", "from_secs", "let during = started + Duration::from_secs(/*secs*/ 4);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 461, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 531, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 576, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 593, "Instant", "now", "let now = Instant::now();");
  ]

let count_kind kind =
  List.fold_left
    (fun acc (_, _, k, _, _) ->
      if k = kind then acc + 1 else acc)
    0 embodied_entries

let count_head kind head =
  List.fold_left
    (fun acc (_, _, k, h, _) ->
      if k = kind && h = head then acc + 1 else acc)
    0 embodied_entries

let distinct_files =
  List.fold_left
    (fun acc (path, _, _, _, _) ->
      if List.mem path acc then acc else path :: acc)
    [] embodied_entries

(* Negative probes for the round eighty-three
   production fixes.  Upstream
   app_server_session/account.rs line 151:
   local_chatgpt_identity requires both ids non-blank
   after Rust str::trim (Unicode White_Space) and
   returns them untrimmed; the replica used OCaml
   String.trim (ASCII only), so an NBSP/ideographic-
   space-only user or workspace id was accepted as an
   identity.  Upstream app/agent_status_feed.rs line
   129: preview_lines filters wrapped activity lines
   with !line.trim().is_empty() (same Unicode trim);
   the replica filter used String.trim, so a Unicode-
   whitespace-only wrapped line survived as a preview
   line and could push real lines out of the last-3
   window.  Both now use
   Codex_markdown_table_render.trim_whitespace. *)
let unicode_trim_fixes_pin =
  let nbsp = "\xc2\xa0" and ideo = "\xe3\x80\x80" in
  let module P =
    Codex_picker_sidebar_buffer_threadopen_appinfo_account_surface
  in
  P.local_chatgpt_identity ~user:nbsp ~workspace:"w"
  = None
  && P.local_chatgpt_identity ~user:"u" ~workspace:ideo
     = None
  && P.local_chatgpt_identity ~user:(nbsp ^ "u" ^ ideo)
       ~workspace:" w "
     = Some (nbsp ^ "u" ^ ideo, " w ")
  &&
  let module A =
    Codex_palette_agent_status_remote_overview_surface
  in
  A.agent_status_display_lines
    ~wrap:(fun s -> [ s ])
    [ { A.astp_agent_path = "root/a";
        A.astp_activity =
          [ "one"; nbsp; ideo; "two"; "three"; "four" ] } ]
  = [ "/subagents"; "Sub-agents running"; "";
      "  \xe2\x80\xa2 `root/a`"; "    two";
      "    three"; "    four" ]

let time_activation_key_guard_sparkle_pin =
  List.length embodied_entries = 700
  && count_kind "Duration" = 464
  && count_kind "Instant" = 235
  && count_kind "SystemTime" = 1
  && List.length distinct_files = 174
  && count_head "Duration" "from_secs" = 373
  && count_head "Instant" "now" = 234
  && count_head "Duration" "from_millis" = 56
  && count_head "Duration" "ZERO" = 20
  && (match embodied_entries with
      | (path, line, kind, head, _) :: _ ->
          path = "src/activation_key_guard.rs"
          && line = 12 && kind = "Duration"
          && head = "from_secs"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, kind, head, _ ->
          path
          = "src/bottom_pane/chat_composer/sparkle_tests.rs"
          && line = 593 && kind = "Instant"
          && head = "now"
      | exception _ -> false)
  && unicode_trim_fixes_pin
