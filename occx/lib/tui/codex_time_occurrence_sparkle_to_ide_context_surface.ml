(* Time occurrence semantics surface: second embodied
   chunk of the census opened round eighty-three,
   kept as its own sequence and not spliced onto the
   closed inline-test, attribute, key-code, AppEvent,
   render-style, widget-layout or buffer-text curves.
   Definition: every textual occurrence matching regex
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
   This chunk embodies occurrences 701..1,400
   (src/bottom_pane/chat_composer/sparkle_tests.rs:
   639 Instant::now .. src/ide_context/ipc.rs:1137
   Instant::now; Duration 369, Instant 331; most
   frequent Instant::now 331, Duration::from_secs
   179, Duration::from_millis 133, Duration::ZERO
   50) across 122 files, each entry carrying source,
   line, kind, head and trimmed source line, with the
   head ledger in codex_time_occurrence_census_
   registry.  Embodied 1,400, residual 760 of 2,160;
   next occurrence src/ide_context/ipc.rs:1137
   Duration::from_millis.  No cross-track sums; this
   ledger counts time branch occurrences only and
   says nothing about correctness, which the
   differential re-scan verifies.  ococ overlap
   registered only; no replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 639, "Instant", "now", "let started = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 640, "Duration", "from_secs", "let during = started + Duration::from_secs(/*secs*/ 4);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 703, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 704, "Duration", "from_secs", "let during = now + Duration::from_secs(/*secs*/ 4);");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 744, "Duration", "from_secs", ".handle_paste_burst_flush(now + Duration::from_secs(/*secs*/ 1));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 764, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 808, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 857, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 915, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 935, "Duration", "from_secs", ".handle_paste_burst_flush(now + Duration::from_secs(/*secs*/ 1));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 956, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 965, "Duration", "from_secs", ".handle_paste_burst_flush(now + Duration::from_secs(/*secs*/ 1));");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 994, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 1004, "Duration", "from_secs", "now + Duration::from_secs(/*secs*/ 5)");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 1019, "Duration", "from_secs", "now + Duration::from_secs(/*secs*/ 6)");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 1048, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 1061, "Duration", "from_secs", "now + IDLE_TIMEOUT + Duration::from_secs(/*secs*/ 1)");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 306, "Duration", "from_secs", "composer.show_footer_flash(\"Copied\".into(), Duration::from_secs(/*secs*/ 3));");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 646, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(/*secs*/ 10)).await;");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 957, "Instant", "now", "let now = std::time::Instant::now();");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1160, "Duration", "from_secs", "composer.show_footer_flash(\"Copied selection\".into(), Duration::from_secs(/*secs*/ 3));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 468, "Duration", "from_secs", "tokio::time::advance(std::time::Duration::from_secs(10)).await;");
  ("src/bottom_pane/chat_composer.rs", 1990, "Instant", "now", "self.handle_paste_burst_flush(tokio::time::Instant::now().into_std())");
  ("src/bottom_pane/chat_composer.rs", 2073, "Instant", "now", "self.handle_paste_burst_flush(tokio::time::Instant::now().into_std());");
  ("src/bottom_pane/chat_composer.rs", 2093, "Instant", "now", "self.handle_paste_burst_flush(tokio::time::Instant::now().into_std());");
  ("src/bottom_pane/chat_composer.rs", 2127, "Instant", "now", "if self.handle_paste_tab(key_event, tokio::time::Instant::now().into_std()) {");
  ("src/bottom_pane/chat_composer.rs", 3242, "Duration", "from_secs", "Duration::from_secs(5),");
  ("src/bottom_pane/chat_composer.rs", 3300, "Instant", "now", "self.handle_submission_with_time(should_queue, tokio::time::Instant::now().into_std());");
  ("src/bottom_pane/chat_composer.rs", 3800, "Instant", "now", "self.handle_input_basic_with_time(input, tokio::time::Instant::now().into_std())");
  ("src/bottom_pane/chat_composer.rs", 5269, "Duration", "from_secs", "composer.show_footer_flash(Line::from(\"FLASH\"), Duration::from_secs(10));");
  ("src/bottom_pane/chat_composer.rs", 5307, "Duration", "from_secs", "composer.show_footer_flash(Line::from(\"FLASH\"), Duration::from_secs(10));");
  ("src/bottom_pane/chat_composer.rs", 5309, "Instant", "now", "Instant::now() - Duration::from_secs(1);");
  ("src/bottom_pane/chat_composer.rs", 5309, "Duration", "from_secs", "Instant::now() - Duration::from_secs(1);");
  ("src/bottom_pane/chat_composer.rs", 6382, "Instant", "now", "Some(Instant::now() - std::time::Duration::from_secs(1));");
  ("src/bottom_pane/chat_composer.rs", 6382, "Duration", "from_secs", "Some(Instant::now() - std::time::Duration::from_secs(1));");
  ("src/bottom_pane/chat_composer.rs", 6889, "Instant", "now", ".begin_with_retro_grabbed(String::new(), Instant::now());");
  ("src/bottom_pane/chat_composer.rs", 8778, "Instant", "now", ".begin_with_retro_grabbed(String::new(), Instant::now());");
  ("src/bottom_pane/chat_composer.rs", 8812, "Instant", "now", ".begin_with_retro_grabbed(String::new(), Instant::now());");
  ("src/bottom_pane/chat_composer.rs", 8862, "Instant", "now", ".begin_with_retro_grabbed(String::new(), Instant::now());");
  ("src/bottom_pane/chat_composer.rs", 8891, "Instant", "now", "let mut now = Instant::now();");
  ("src/bottom_pane/chat_composer.rs", 8892, "Duration", "from_millis", "let step = Duration::from_millis(1);");
  ("src/bottom_pane/chat_composer.rs", 8946, "Instant", "now", "let mut now = Instant::now();");
  ("src/bottom_pane/chat_composer.rs", 8947, "Duration", "from_millis", "let step = Duration::from_millis(1);");
  ("src/bottom_pane/chat_composer.rs", 8996, "Instant", "now", ".begin_with_retro_grabbed(String::new(), Instant::now());");
  ("src/bottom_pane/chat_composer.rs", 9026, "Instant", "now", ".begin_with_retro_grabbed(String::new(), Instant::now());");
  ("src/bottom_pane/chat_composer.rs", 11899, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer.rs", 11923, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer.rs", 11943, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer.rs", 11959, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer.rs", 11980, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer.rs", 12011, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer.rs", 12076, "Instant", "now", "let mut now = Instant::now();");
  ("src/bottom_pane/chat_composer.rs", 12077, "Duration", "from_millis", "let step = Duration::from_millis(/*millis*/ 1);");
  ("src/bottom_pane/chat_composer.rs", 12115, "Instant", "now", "let mut now = Instant::now();");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 138, "Duration", "from_secs", ".show_flash(Line::from(\"saved\"), Duration::from_secs(/*secs*/ 1));");
  ("src/bottom_pane/chat_composer_enter_tests.rs", 26, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/chat_composer_enter_tests.rs", 36, "Duration", "from_millis", "let expired = composer.paste_handoff_deadline().unwrap() + Duration::from_millis(1);");
  ("src/bottom_pane/chat_composer_enter_tests.rs", 61, "Instant", "now", "let start = Instant::now();");
  ("src/bottom_pane/chat_composer_enter_tests.rs", 64, "Duration", "from_millis", "let painted = start + Duration::from_millis(20);");
  ("src/bottom_pane/chat_composer_enter_tests.rs", 75, "Duration", "from_secs", "painted + Duration::from_secs(1)");
  ("src/bottom_pane/chat_composer_enter_tests.rs", 96, "Instant", "now", "let typed_at = Instant::now() - Duration::from_secs(1);");
  ("src/bottom_pane/chat_composer_enter_tests.rs", 96, "Duration", "from_secs", "let typed_at = Instant::now() - Duration::from_secs(1);");
  ("src/bottom_pane/custom_prompt_view.rs", 231, "Instant", "now", "self.handle_key_event_at(key_event, Instant::now());");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 48, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 81, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 107, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 121, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 273, "Instant", "now", "view.handle_key_event_at(KeyEvent::from(KeyCode::Enter), Instant::now());");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 299, "Instant", "now", "view.handle_key_event_at(KeyEvent::from(KeyCode::Char('x')), Instant::now());");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 300, "Instant", "now", "view.handle_key_event_at(KeyEvent::from(KeyCode::Backspace), Instant::now());");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 331, "Instant", "now", "view.handle_key_event_at(KeyEvent::from(KeyCode::Left), Instant::now());");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 374, "Duration", "from_millis", "std::time::Duration::from_millis(ms as u64)");
  ("src/bottom_pane/effort_ignition.rs", 42, "Duration", "from_millis", "const CHARGE: Duration = Duration::from_millis(150);");
  ("src/bottom_pane/effort_ignition.rs", 44, "Duration", "from_millis", "pub(crate) const IGNITION_FRAME_TICK: Duration = Duration::from_millis(33);");
  ("src/bottom_pane/effort_ignition.rs", 89, "Duration", "from_millis", "Duration::from_millis(match tier {");
  ("src/bottom_pane/effort_ignition.rs", 230, "Instant", "now", "self.started_at.set(Some(Instant::now()));");
  ("src/bottom_pane/effort_ignition.rs", 231, "Duration", "ZERO", "Duration::ZERO");
  ("src/bottom_pane/effort_ignition_styles.rs", 18, "Duration", "from_millis", "const SPARK_START: Duration = Duration::from_millis(900);");
  ("src/bottom_pane/effort_ignition_styles.rs", 19, "Duration", "from_millis", "const SPARK_FRAME: Duration = Duration::from_millis(100);");
  ("src/bottom_pane/effort_ignition_tests.rs", 246, "Duration", "from_millis", "Duration::from_millis(millis),");
  ("src/bottom_pane/effort_ignition_tests.rs", 259, "Duration", "from_millis", "let start = Duration::from_millis(900);");
  ("src/bottom_pane/effort_ignition_tests.rs", 262, "Duration", "from_millis", ".map(|millis| spark_frame(Duration::from_millis(millis), start)),");
  ("src/bottom_pane/effort_ignition_tests.rs", 277, "Duration", "from_millis", "Duration::from_millis(millis),");
  ("src/bottom_pane/effort_ignition_tests.rs", 314, "Duration", "from_millis", "Duration::from_millis(millis),");
  ("src/bottom_pane/effort_ignition_tests.rs", 336, "Duration", "from_millis", "paint(tier, style, Duration::from_millis(millis), area, &mut buf);");
  ("src/bottom_pane/effort_status_line.rs", 34, "Duration", "from_millis", "const SCROLL_OUT: Duration = Duration::from_millis(620);");
  ("src/bottom_pane/effort_status_line.rs", 35, "Duration", "from_millis", "const LABEL_ASSEMBLE: Duration = Duration::from_millis(700);");
  ("src/bottom_pane/effort_status_line.rs", 36, "Duration", "from_millis", "const LABEL_HOLD: Duration = Duration::from_millis(360);");
  ("src/bottom_pane/effort_status_line.rs", 37, "Duration", "from_millis", "const LABEL_FADE_OUT: Duration = Duration::from_millis(340);");
  ("src/bottom_pane/effort_status_line.rs", 38, "Duration", "from_millis", "const STATUS_FADE_IN: Duration = Duration::from_millis(480);");
  ("src/bottom_pane/effort_status_line.rs", 45, "Duration", "from_millis", "pub(crate) const EFFORT_STATUS_LINE_FRAME_TICK: Duration = Duration::from_millis(33);");
  ("src/bottom_pane/effort_status_line.rs", 96, "Instant", "now", "self.phase.set(TransitionPhase::Running(Instant::now()));");
  ("src/bottom_pane/effort_status_line.rs", 97, "Duration", "ZERO", "Duration::ZERO");
  ("src/bottom_pane/effort_status_line_tests.rs", 44, "Duration", "ZERO", "Duration::ZERO,");
  ("src/bottom_pane/effort_status_line_tests.rs", 52, "Duration", "from_millis", "Duration::from_millis(300),");
  ("src/bottom_pane/effort_status_line_tests.rs", 77, "Duration", "from_millis", "Duration::from_millis(1500),");
  ("src/bottom_pane/effort_status_line_tests.rs", 85, "Duration", "from_millis", "Duration::from_millis(2200),");
  ("src/bottom_pane/effort_status_line_tests.rs", 104, "Duration", "ZERO", "Duration::ZERO,");
  ("src/bottom_pane/effort_status_line_tests.rs", 105, "Duration", "from_millis", "Duration::from_millis(300),");
  ("src/bottom_pane/effort_status_line_tests.rs", 106, "Duration", "from_millis", "Duration::from_millis(700),");
  ("src/bottom_pane/effort_status_line_tests.rs", 107, "Duration", "from_millis", "Duration::from_millis(1450),");
  ("src/bottom_pane/effort_status_line_tests.rs", 108, "Duration", "from_millis", "Duration::from_millis(2250),");
  ("src/bottom_pane/effort_status_line_tests.rs", 109, "Duration", "from_millis", "Duration::from_millis(2500),");
  ("src/bottom_pane/effort_status_line_tests.rs", 145, "Duration", "from_millis", "Duration::from_millis(elapsed_ms),");
  ("src/bottom_pane/effort_status_line_tests.rs", 227, "Duration", "from_millis", "Duration::from_millis(millis),");
  ("src/bottom_pane/experimental_features_view.rs", 331, "Duration", "from_millis", ".then(|| Duration::from_millis(/*millis*/ 100))");
  ("src/bottom_pane/experimental_features_view_tests.rs", 111, "Instant", "now", "assert!(view.pre_draw_tick(Instant::now()));");
  ("src/bottom_pane/experimental_features_view_tests.rs", 166, "Instant", "now", "view.pre_draw_tick(Instant::now());");
  ("src/bottom_pane/experimental_features_view_tests.rs", 191, "Instant", "now", "view.pre_draw_tick(Instant::now());");
  ("src/bottom_pane/experimental_features_view_tests.rs", 225, "Instant", "now", "assert!(view.pre_draw_tick(Instant::now()));");
  ("src/bottom_pane/feedback_note_view.rs", 191, "Instant", "now", "self.handle_key_event_at(key_event, Instant::now());");
  ("src/bottom_pane/feedback_note_view_tests.rs", 226, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/feedback_note_view_tests.rs", 235, "Duration", "from_millis", "now + Duration::from_millis(index as u64),");
  ("src/bottom_pane/feedback_note_view_tests.rs", 248, "Duration", "from_millis", "now + Duration::from_millis(200),");
  ("src/bottom_pane/mod.rs", 263, "Duration", "from_secs", "pub(crate) const QUIT_SHORTCUT_TIMEOUT: Duration = Duration::from_secs(1);");
  ("src/bottom_pane/mod.rs", 267, "Duration", "from_secs", "const PROMPT_TYPING_IDLE_DELAY: Duration = Duration::from_secs(1);");
  ("src/bottom_pane/mod.rs", 813, "Instant", "now", ".then(|| self.status_timer.elapsed_at(Instant::now()))");
  ("src/bottom_pane/mod.rs", 1044, "Instant", "now", "self.record_composer_activity_at(Instant::now());");
  ("src/bottom_pane/mod.rs", 1112, "Instant", "now", "Instant::now(),");
  ("src/bottom_pane/mod.rs", 1238, "Instant", "now", "self.record_composer_activity_at(Instant::now());");
  ("src/bottom_pane/mod.rs", 1282, "Instant", "now", "self.pre_draw_tick_at(Instant::now());");
  ("src/bottom_pane/mod.rs", 1598, "Duration", "ZERO", "self.status_timer.reset(Duration::ZERO);");
  ("src/bottom_pane/mod.rs", 2259, "Instant", "now", "self.record_composer_activity_at(Instant::now());");
  ("src/bottom_pane/mod.rs", 2333, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/mod.rs", 2369, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/mod.rs", 2556, "Instant", "now", "self.status_timer.pause_at(Instant::now());");
  ("src/bottom_pane/mod.rs", 2560, "Instant", "now", "self.status_timer.resume_at(Instant::now());");
  ("src/bottom_pane/mod.rs", 2588, "Instant", "now", "self.tick_delayed_question_at(Instant::now());");
  ("src/bottom_pane/mod.rs", 2636, "Instant", "now", ".prepare_typing_preview(tokio::time::Instant::now().into_std())");
  ("src/bottom_pane/mod.rs", 2641, "Instant", "now", ".finish_typing_preview(tokio::time::Instant::now().into_std());");
  ("src/bottom_pane/mod.rs", 2968, "Instant", "now", "view.flash = Some((line.clone(), Instant::now() + duration));");
  ("src/bottom_pane/mod.rs", 3354, "Instant", "now", "Instant::now(),");
  ("src/bottom_pane/mod.rs", 3369, "Instant", "now", "Instant::now(),");
  ("src/bottom_pane/mod.rs", 3612, "Instant", "now", "_ => pane.last_composer_activity_at = Some(Instant::now()),");
  ("src/bottom_pane/mod.rs", 3629, "Duration", "from_millis", "now + PROMPT_TYPING_IDLE_DELAY - Duration::from_millis(/*millis*/ 1),");
  ("src/bottom_pane/mod.rs", 3646, "Instant", "now", "let first_activity = Instant::now();");
  ("src/bottom_pane/mod.rs", 3650, "Duration", "from_millis", "let continued_activity = first_activity + Duration::from_millis(/*millis*/ 750);");
  ("src/bottom_pane/mod.rs", 3668, "Instant", "now", "pane.last_composer_activity_at = Some(Instant::now());");
  ("src/bottom_pane/mod.rs", 3681, "Instant", "now", "pane.pre_draw_tick_at(Instant::now() + PROMPT_TYPING_IDLE_DELAY);");
  ("src/bottom_pane/mod.rs", 3699, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/mod.rs", 3728, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/mod.rs", 3954, "Duration", "from_millis", "std::thread::sleep(Duration::from_millis(120));");
  ("src/bottom_pane/mod.rs", 4012, "Duration", "from_secs", "pane.reset_status_timer(Duration::from_secs(/*secs*/ 42));");
  ("src/bottom_pane/mod.rs", 4015, "Instant", "now", "let paused = pane.status_timer.elapsed_at(Instant::now());");
  ("src/bottom_pane/mod.rs", 4023, "Instant", "now", ".elapsed_at(Instant::now() + Duration::from_secs(/*secs*/ 10)),");
  ("src/bottom_pane/mod.rs", 4023, "Duration", "from_secs", ".elapsed_at(Instant::now() + Duration::from_secs(/*secs*/ 10)),");
  ("src/bottom_pane/mod.rs", 4029, "Instant", "now", ".elapsed_at(Instant::now() + Duration::from_secs(/*secs*/ 10))");
  ("src/bottom_pane/mod.rs", 4029, "Duration", "from_secs", ".elapsed_at(Instant::now() + Duration::from_secs(/*secs*/ 10))");
  ("src/bottom_pane/mod.rs", 4030, "Duration", "from_secs", ">= paused + Duration::from_secs(/*secs*/ 10)");
  ("src/bottom_pane/mod.rs", 4034, "Instant", "now", "assert!(pane.status_timer.elapsed_at(Instant::now()) < paused);");
  ("src/bottom_pane/mod.rs", 4046, "Duration", "ZERO", "pane.reset_status_timer(Duration::ZERO);");
  ("src/bottom_pane/mod.rs", 4048, "Instant", "now", "let later = Instant::now() + Duration::from_secs(/*secs*/ 120);");
  ("src/bottom_pane/mod.rs", 4048, "Duration", "from_secs", "let later = Instant::now() + Duration::from_secs(/*secs*/ 120);");
  ("src/bottom_pane/mod.rs", 4049, "Duration", "ZERO", "assert_eq!(pane.status_timer.elapsed_at(later), Duration::ZERO);");
  ("src/bottom_pane/mod.rs", 4055, "Instant", "now", ".elapsed_at(Instant::now() + Duration::from_secs(/*secs*/ 10))");
  ("src/bottom_pane/mod.rs", 4055, "Duration", "from_secs", ".elapsed_at(Instant::now() + Duration::from_secs(/*secs*/ 10))");
  ("src/bottom_pane/mod.rs", 4056, "Duration", "from_secs", ">= Duration::from_secs(/*secs*/ 10)");
  ("src/bottom_pane/mod.rs", 4581, "Instant", "now", "pane.status_timer.pause_at(Instant::now());");
  ("src/bottom_pane/mod.rs", 4582, "Duration", "ZERO", "pane.status_timer.reset(Duration::ZERO);");
  ("src/bottom_pane/paste_burst.rs", 161, "Duration", "from_millis", "const PASTE_ENTER_SUPPRESS_WINDOW: Duration = Duration::from_millis(120);");
  ("src/bottom_pane/paste_burst.rs", 164, "Duration", "from_millis", "const PASTE_BURST_CHAR_INTERVAL: Duration = Duration::from_millis(8);");
  ("src/bottom_pane/paste_burst.rs", 169, "Duration", "from_millis", "const PASTE_BURST_ACTIVE_IDLE_TIMEOUT: Duration = Duration::from_millis(8);");
  ("src/bottom_pane/paste_burst.rs", 171, "Duration", "from_millis", "const PASTE_BURST_ACTIVE_IDLE_TIMEOUT: Duration = Duration::from_millis(60);");
  ("src/bottom_pane/paste_burst.rs", 215, "Duration", "from_millis", "PASTE_BURST_CHAR_INTERVAL + Duration::from_millis(1)");
  ("src/bottom_pane/paste_burst.rs", 220, "Duration", "from_millis", "PASTE_BURST_ACTIVE_IDLE_TIMEOUT + Duration::from_millis(1)");
  ("src/bottom_pane/paste_burst.rs", 528, "Instant", "now", "let t0 = Instant::now();");
  ("src/bottom_pane/paste_burst.rs", 534, "Duration", "from_millis", "let t1 = t0 + PasteBurst::recommended_flush_delay() + Duration::from_millis(1);");
  ("src/bottom_pane/paste_burst.rs", 544, "Instant", "now", "let t0 = Instant::now();");
  ("src/bottom_pane/paste_burst.rs", 550, "Duration", "from_millis", "let t1 = t0 + Duration::from_millis(1);");
  ("src/bottom_pane/paste_burst.rs", 557, "Duration", "from_millis", "let t2 = t1 + PasteBurst::recommended_active_flush_delay() + Duration::from_millis(1);");
  ("src/bottom_pane/paste_burst.rs", 569, "Instant", "now", "let t0 = Instant::now();");
  ("src/bottom_pane/paste_burst.rs", 584, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/paste_burst.rs", 606, "Instant", "now", "let t0 = Instant::now();");
  ("src/bottom_pane/paste_burst.rs", 612, "Duration", "from_millis", "let t1 = t0 + Duration::from_millis(1);");
  ("src/bottom_pane/paste_burst.rs", 619, "Duration", "from_millis", "let t2 = t1 + PasteBurst::recommended_active_flush_delay() + Duration::from_millis(1);");
  ("src/bottom_pane/paste_burst.rs", 624, "Duration", "from_millis", "let t3 = t1 + PASTE_ENTER_SUPPRESS_WINDOW + Duration::from_millis(1);");
  ("src/bottom_pane/picker_usage.rs", 26, "Duration", "from_millis", "const LOCK_TIMEOUT: Duration = Duration::from_millis(100);");
  ("src/bottom_pane/picker_usage.rs", 27, "Duration", "from_millis", "const LOCK_RETRY_INTERVAL: Duration = Duration::from_millis(10);");
  ("src/bottom_pane/picker_usage.rs", 28, "Duration", "from_secs", "const FLUSH_TIMEOUT: Duration = Duration::from_secs(1);");
  ("src/bottom_pane/picker_usage.rs", 204, "Instant", "now", "let deadline = Instant::now() + LOCK_TIMEOUT;");
  ("src/bottom_pane/picker_usage.rs", 208, "Instant", "now", "Err(std::fs::TryLockError::WouldBlock) if Instant::now() < deadline => {");
  ("src/bottom_pane/request_user_input/mod.rs", 72, "Duration", "from_secs", "const AUTO_RESOLUTION_HIDDEN_GRACE: Duration = Duration::from_secs(/*secs*/ 60);");
  ("src/bottom_pane/request_user_input/mod.rs", 73, "Duration", "from_secs", "const AUTO_RESOLUTION_VISIBLE_COUNTDOWN: Duration = Duration::from_secs(/*secs*/ 60);");
  ("src/bottom_pane/request_user_input/mod.rs", 233, "Instant", "now", "request_started_at: Instant::now(),");
  ("src/bottom_pane/request_user_input/mod.rs", 318, "Duration", "from_secs", "Some(remaining.min(Duration::from_secs(/*secs*/ 1)))");
  ("src/bottom_pane/request_user_input/mod.rs", 320, "Duration", "ZERO", "AutoResolutionTiming::Due => Some(Duration::ZERO),");
  ("src/bottom_pane/request_user_input/mod.rs", 899, "Instant", "now", "self.submit_response(answers, Instant::now());");
  ("src/bottom_pane/request_user_input/mod.rs", 925, "Instant", "now", "self.advance_queue_or_complete_at(Instant::now());");
  ("src/bottom_pane/request_user_input/mod.rs", 1497, "Instant", "now", "self.auto_resolution_next_frame_delay_at(Instant::now())");
  ("src/bottom_pane/request_user_input/mod.rs", 1743, "Instant", "now", "render_snapshot_at(overlay, area, Instant::now())");
  ("src/bottom_pane/request_user_input/mod.rs", 1819, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/request_user_input/mod.rs", 1843, "Instant", "now", "let first_key = Instant::now() - Duration::from_millis(/*millis*/ 500);");
  ("src/bottom_pane/request_user_input/mod.rs", 1843, "Duration", "from_millis", "let first_key = Instant::now() - Duration::from_millis(/*millis*/ 500);");
  ("src/bottom_pane/request_user_input/mod.rs", 1846, "Duration", "from_secs", "pane.pre_draw_tick_at(first_key + Duration::from_secs(1));");
  ("src/bottom_pane/request_user_input/mod.rs", 1848, "Instant", "now", "let idle = Instant::now() + Duration::from_secs(1);");
  ("src/bottom_pane/request_user_input/mod.rs", 1848, "Duration", "from_secs", "let idle = Instant::now() + Duration::from_secs(1);");
  ("src/bottom_pane/request_user_input/mod.rs", 1873, "Instant", "now", "Instant::now() - AUTO_RESOLUTION_HIDDEN_GRACE - AUTO_RESOLUTION_VISIBLE_COUNTDOWN;");
  ("src/bottom_pane/request_user_input/mod.rs", 1895, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/request_user_input/mod.rs", 1930, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/request_user_input/mod.rs", 1952, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/request_user_input/mod.rs", 1992, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/request_user_input/mod.rs", 2021, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/request_user_input/mod.rs", 2048, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/request_user_input/mod.rs", 2079, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/request_user_input/mod.rs", 2317, "Instant", "now", "let first_key = Instant::now() - Duration::from_millis(/*millis*/ 500);");
  ("src/bottom_pane/request_user_input/mod.rs", 2317, "Duration", "from_millis", "let first_key = Instant::now() - Duration::from_millis(/*millis*/ 500);");
  ("src/bottom_pane/request_user_input/mod.rs", 2325, "Duration", "from_secs", "pane.pre_draw_tick_at(first_key + Duration::from_secs(1));");
  ("src/bottom_pane/request_user_input/mod.rs", 2333, "Duration", "from_secs", "pane.pre_draw_tick_at(last_key + Duration::from_secs(1));");
  ("src/bottom_pane/request_user_input/mod.rs", 2363, "Instant", "now", "let idle = Instant::now() + Duration::from_secs(2);");
  ("src/bottom_pane/request_user_input/mod.rs", 2363, "Duration", "from_secs", "let idle = Instant::now() + Duration::from_secs(2);");
  ("src/bottom_pane/request_user_input/render.rs", 102, "Instant", "now", "self.render_ui_at(area, buf, Instant::now());");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 151, "Instant", "now", "let now = Instant::now();");
  ("src/bottom_pane/startup.rs", 27, "Instant", "now", "self.record_composer_activity_at(Instant::now());");
  ("src/bottom_pane/textarea/mouse_tests.rs", 221, "Instant", "now", "t.last_click = Some((std::time::Instant::now(), 5, 0, clicks - 1));");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 140, "Duration", "from_secs", "tokio::time::advance(std::time::Duration::from_secs(9)).await;");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 142, "Duration", "from_secs", "tokio::time::advance(std::time::Duration::from_secs(9)).await;");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 144, "Duration", "from_secs", "tokio::time::advance(std::time::Duration::from_secs(1)).await;");
  ("src/bottom_pane/textarea/vim_counts.rs", 45, "Instant", "now", "Some(deadline) if Instant::now() >= deadline => 0,");
  ("src/bottom_pane/textarea/vim_counts.rs", 59, "Instant", "now", "self.expires = Some(Instant::now() + Duration::from_secs(10));");
  ("src/bottom_pane/textarea/vim_counts.rs", 59, "Duration", "from_secs", "self.expires = Some(Instant::now() + Duration::from_secs(10));");
  ("src/bottom_pane/textarea.rs", 4808, "Duration", "hours", "let pst_today_seed: u64 = (chrono::Utc::now() - chrono::Duration::hours(8))");
  ("src/bottom_pane/voice_strip.rs", 51, "Instant", "now", "started_at: Instant::now(),");
  ("src/bottom_pane/voice_strip.rs", 58, "Instant", "now", "self.started_at = Instant::now();");
  ("src/bottom_pane/warnings.rs", 22, "Instant", "now", "self.record_composer_activity_at(Instant::now());");
  ("src/bottom_pane/warnings_view_render.rs", 132, "Instant", "now", "&& std::time::Instant::now() < *expires_at");
  ("src/branch_summary.rs", 517, "Duration", "from_secs", ".timeout(Duration::from_secs(/*secs*/ 15))");
  ("src/chatwidget/clipboard.rs", 10, "Duration", "from_millis", "const IMAGE_PASTE_REPEAT_WINDOW: Duration = Duration::from_millis(/*millis*/ 250);");
  ("src/chatwidget/clipboard.rs", 134, "Instant", "now", "self.suppress_image_paste_until = Instant::now();");
  ("src/chatwidget/clipboard.rs", 138, "Instant", "now", "let now = Instant::now();");
  ("src/chatwidget/clipboard.rs", 166, "Instant", "now", "self.suppress_image_paste_until = Instant::now() + IMAGE_PASTE_REPEAT_WINDOW;");
  ("src/chatwidget/clipboard.rs", 182, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 3),");
  ("src/chatwidget/clipboard.rs", 192, "Duration", "from_secs", ".show_footer_flash(line, Duration::from_secs(/*secs*/ 3));");
  ("src/chatwidget/clipboard.rs", 219, "Duration", "from_secs", "let duration = Duration::from_secs(/*secs*/ 3);");
  ("src/chatwidget/clipboard.rs", 220, "Instant", "now", "let _ = feedback.send(Some((Instant::now() + duration, line.into())));");
  ("src/chatwidget/clipboard_tests.rs", 26, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("src/chatwidget/clipboard_tests.rs", 26, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("src/chatwidget/clipboard_tests.rs", 68, "Instant", "now", "let complete = pending(&mut chat, Instant::now() + Duration::from_secs(/*secs*/ 30));");
  ("src/chatwidget/clipboard_tests.rs", 68, "Duration", "from_secs", "let complete = pending(&mut chat, Instant::now() + Duration::from_secs(/*secs*/ 30));");
  ("src/chatwidget/clipboard_tests.rs", 83, "Instant", "now", "let complete = pending(&mut chat, Instant::now() + Duration::from_secs(/*secs*/ 30));");
  ("src/chatwidget/clipboard_tests.rs", 83, "Duration", "from_secs", "let complete = pending(&mut chat, Instant::now() + Duration::from_secs(/*secs*/ 30));");
  ("src/chatwidget/clipboard_tests.rs", 88, "Instant", "now", ".send(Progress::done(Ok(()), Instant::now()))");
  ("src/chatwidget/clipboard_tests.rs", 95, "Instant", "now", "let _complete = pending(&mut chat, Instant::now());");
  ("src/chatwidget/command_lifecycle.rs", 417, "Duration", "from_millis", "let duration = Duration::from_millis(duration_ms.unwrap_or_default().max(0) as u64);");
  ("src/chatwidget/compaction.rs", 26, "Instant", "now", "let now = Instant::now();");
  ("src/chatwidget/constructor.rs", 51, "Instant", "now", ".map_or_else(tokio::time::Instant::now, |i| i.started_at),");
  ("src/chatwidget/constructor.rs", 276, "Instant", "now", "suppress_image_paste_until: Instant::now(),");
  ("src/chatwidget/constructor.rs", 386, "Instant", "now", "terminal_title_animation_origin: Instant::now(),");
  ("src/chatwidget/goal_status.rs", 182, "Instant", "now", "let observed_at = Instant::now();");
  ("src/chatwidget/goal_status.rs", 187, "Duration", "from_secs", "observed_at + Duration::from_secs(60),");
  ("src/chatwidget/goal_status.rs", 188, "Duration", "from_secs", "Some(observed_at - Duration::from_secs(120)),");
  ("src/chatwidget/goal_status.rs", 198, "Instant", "now", "let observed_at = Instant::now();");
  ("src/chatwidget/goal_status.rs", 199, "Duration", "from_secs", "let active_turn_started_at = observed_at + Duration::from_secs(120);");
  ("src/chatwidget/goal_status.rs", 204, "Duration", "from_secs", "active_turn_started_at + Duration::from_secs(60),");
  ("src/chatwidget/hook_lifecycle.rs", 113, "Instant", "now", "let now = Instant::now();");
  ("src/chatwidget/hook_lifecycle.rs", 138, "Duration", "from_millis", ".schedule_frame_in(Duration::from_millis(50));");
  ("src/chatwidget/hook_lifecycle.rs", 148, "Instant", "now", "let delay = deadline.saturating_duration_since(Instant::now());");
  ("src/chatwidget/input_restore.rs", 1141, "Instant", "now", ".restore_running(restored_agent_turn_running, Instant::now());");
  ("src/chatwidget/input_restore.rs", 1227, "Instant", "now", ".restore_running(/*running*/ false, Instant::now());");
  ("src/chatwidget/input_restore.rs", 1241, "Instant", "now", ".restore_running(self.turn_lifecycle.agent_turn_running, Instant::now());");
  ("src/chatwidget/interaction.rs", 107, "Instant", "now", "self.bottom_pane.record_composer_activity_at(Instant::now());");
  ("src/chatwidget/interaction.rs", 141, "Instant", "now", "guard.resume_task_input(Instant::now());");
  ("src/chatwidget/interaction.rs", 217, "Instant", "now", "Instant::now(),");
  ("src/chatwidget/interaction.rs", 222, "Duration", "from_secs", "Duration::from_secs(3),");
  ("src/chatwidget/interaction.rs", 350, "Instant", "now", "Instant::now(),");
  ("src/chatwidget/interaction.rs", 573, "Duration", "ZERO", ".show_footer_flash(Line::default(), Duration::ZERO);");
  ("src/chatwidget/interaction.rs", 958, "Instant", "now", ".is_some_and(|expires_at| Instant::now() < expires_at)");
  ("src/chatwidget/interaction.rs", 967, "Instant", "now", "self.quit_shortcut_expires_at = Instant::now()");
  ("src/chatwidget/interaction.rs", 969, "Instant", "now", ".or_else(|| Some(Instant::now()));");
  ("src/chatwidget/pets_tests.rs", 44, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 5),");
  ("src/chatwidget/pets_tests.rs", 59, "Duration", "from_secs", "let event = tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), rx.recv())");
  ("src/chatwidget/plugin_catalog.rs", 69, "Duration", "from_secs", "const LOADING_ANIMATION_DELAY: Duration = Duration::from_secs(1);");
  ("src/chatwidget/plugin_catalog.rs", 70, "Duration", "from_millis", "const LOADING_ANIMATION_INTERVAL: Duration = Duration::from_millis(100);");
  ("src/chatwidget/plugin_catalog.rs", 277, "Instant", "now", "started_at: Instant::now(),");
  ("src/chatwidget/plugin_catalog.rs", 295, "Instant", "now", "let now = Instant::now();");
  ("src/chatwidget/protocol.rs", 854, "Duration", "from_millis", "Duration::from_millis(elapsed_ms as u64)");
  ("src/chatwidget/protocol.rs", 856, "Duration", "ZERO", "Duration::ZERO");
  ("src/chatwidget/quick_dials.rs", 605, "Instant", "now", "Instant::now(),");
  ("src/chatwidget/rate_limits.rs", 279, "Duration", "from_secs", "return std::time::Duration::from_secs(/*secs*/ 60);");
  ("src/chatwidget/rate_limits.rs", 302, "Duration", "from_secs", "std::time::Duration::from_secs(seconds)");
  ("src/chatwidget/rate_limits.rs", 434, "Instant", "now", "let now = Instant::now();");
  ("src/chatwidget/rate_limits.rs", 436, "Duration", "from_secs", "deadline: now + Duration::from_secs(/*secs*/ 5),");
  ("src/chatwidget/rate_limits.rs", 679, "Duration", "from_secs", ".request_redraw_in(remaining - Duration::from_secs(seconds - 1));");
  ("src/chatwidget/realtime/recording_controls.rs", 100, "Instant", "now", ".is_some_and(|deadline| deadline > Instant::now())");
  ("src/chatwidget/realtime/recording_controls.rs", 158, "Instant", "now", "self.refresh_realtime_audio_meters(Instant::now(), || {");
  ("src/chatwidget/realtime/recording_controls.rs", 261, "Instant", "now", ".is_some_and(|deadline| deadline > Instant::now())");
  ("src/chatwidget/realtime/recording_controls.rs", 268, "Instant", "now", ".is_some_and(|deadline| deadline > Instant::now())");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 147, "Instant", "now", "let now = std::time::Instant::now();");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 150, "Duration", "from_millis", "let sample_at = now + std::time::Duration::from_millis(elapsed_ms);");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 156, "Instant", "now", "let before_redraw = std::time::Instant::now();");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 157, "Duration", "from_millis", "chat.refresh_realtime_audio_meters(sample_at + std::time::Duration::from_millis(8), || {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 160, "Instant", "now", "let after_redraw = std::time::Instant::now();");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 161, "Duration", "from_millis", "let remaining = std::time::Duration::from_millis(92);");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 184, "Duration", "from_millis", "chat.refresh_realtime_audio_meters(now + std::time::Duration::from_millis(599), || {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 187, "Duration", "from_millis", "chat.refresh_realtime_audio_meters(now + std::time::Duration::from_millis(600), || {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 205, "Duration", "from_millis", "now + std::time::Duration::from_millis(elapsed_ms),");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 212, "Duration", "from_millis", "now + std::time::Duration::from_millis(900 + frame as u64 * 100),");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 231, "Instant", "now", "let now = std::time::Instant::now();");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 234, "Duration", "from_secs", "chat.refresh_realtime_audio_meters(now + std::time::Duration::from_secs(1), || (0, 0));");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 241, "Duration", "from_millis", "chat.refresh_realtime_audio_meters(now + std::time::Duration::from_millis(1001), || {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 339, "Instant", "now", "Some(std::time::Instant::now() + super::super::INTERRUPTION_ACKNOWLEDGMENT);");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 355, "Instant", "now", "Some(std::time::Instant::now() + super::super::SPEAKER_ACTIVITY_HOLD);");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 381, "Instant", "now", "Some(std::time::Instant::now() - super::super::INTERRUPTION_ACKNOWLEDGMENT);");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 383, "Instant", "now", "Some(std::time::Instant::now() - super::super::SPEAKER_ACTIVITY_HOLD);");
  ("src/chatwidget/realtime/session_metrics_tests.rs", 122, "Instant", "now", "chat.realtime_conversation.active_since = Some(Instant::now());");
  ("src/chatwidget/realtime/session_metrics_tests.rs", 192, "Duration", "from_secs", "chat.realtime_conversation.active_since = Some(observed - Duration::from_secs(2));");
  ("src/chatwidget/realtime/session_metrics_tests.rs", 236, "Duration", "from_secs", "chat.realtime_conversation.active_since = Some(first - Duration::from_secs(2));");
  ("src/chatwidget/realtime.rs", 68, "Duration", "from_secs", "const SLEEP_STOP_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 35);");
  ("src/chatwidget/realtime.rs", 69, "Duration", "from_millis", "const MICROPHONE_METER_INTERVAL: Duration = Duration::from_millis(100);");
  ("src/chatwidget/realtime.rs", 70, "Duration", "from_millis", "const SPEAKER_ACTIVITY_HOLD: Duration = Duration::from_millis(500);");
  ("src/chatwidget/realtime.rs", 71, "Duration", "from_millis", "const INTERRUPTION_ACKNOWLEDGMENT: Duration = Duration::from_millis(400);");
  ("src/chatwidget/realtime.rs", 1505, "Instant", "now", ".is_some_and(|deadline| deadline > Instant::now()));");
  ("src/chatwidget/realtime.rs", 1514, "Instant", "now", "Some(Instant::now() + INTERRUPTION_ACKNOWLEDGMENT);");
  ("src/chatwidget/realtime_split_flap.rs", 20, "Duration", "from_millis", "const FRAME_INTERVAL: Duration = Duration::from_millis(45);");
  ("src/chatwidget/realtime_split_flap.rs", 21, "Duration", "from_millis", "const ANIMATION_DURATION: Duration = Duration::from_millis(675);");
  ("src/chatwidget/realtime_split_flap.rs", 22, "Duration", "from_millis", "const TILE_SETTLE_DURATION: Duration = Duration::from_millis(180);");
  ("src/chatwidget/realtime_split_flap.rs", 23, "Duration", "from_millis", "const TILE_AFTERGLOW_DURATION: Duration = Duration::from_millis(135);");
  ("src/chatwidget/realtime_split_flap.rs", 61, "Instant", "now", "let now = Instant::now();");
  ("src/chatwidget/realtime_split_flap.rs", 108, "Duration", "from_millis", "tile_arrivals.push(start + Duration::from_millis(offset));");
  ("src/chatwidget/realtime_split_flap.rs", 124, "Duration", "ZERO", "if cell.is_animating(Duration::ZERO) {");
  ("src/chatwidget/realtime_split_flap_tests.rs", 44, "Duration", "from_millis", "Duration::from_millis(milliseconds),");
  ("src/chatwidget/realtime_split_flap_tests.rs", 97, "Duration", "ZERO", "let lines = cell.animate_lines(source_lines, /*width*/ 12, Duration::ZERO);");
  ("src/chatwidget/realtime_split_flap_tests.rs", 209, "Duration", "from_millis", "shifted.started_at - FRAME_INTERVAL + Duration::from_millis(/*millis*/ 8),");
  ("src/chatwidget/realtime_split_flap_tests.rs", 341, "Duration", "ZERO", "Duration::ZERO,");
  ("src/chatwidget/realtime_split_flap_tests.rs", 362, "Instant", "now", "cell.started_at = Instant::now() - ANIMATION_DURATION;");
  ("src/chatwidget/realtime_tests/transcripts.rs", 881, "Duration", "from_millis", "tokio::time::sleep(std::time::Duration::from_millis(/*millis*/ 750)).await;");
  ("src/chatwidget/realtime_tests/transcripts.rs", 890, "Duration", "from_millis", "tokio::time::sleep(std::time::Duration::from_millis(/*millis*/ 750)).await;");
  ("src/chatwidget/reconnect.rs", 153, "Instant", "now", ".set_status_timer_origin(Some(Instant::now()));");
  ("src/chatwidget/reconnect.rs", 232, "Instant", "now", "self.turn_lifecycle.restore_running(running, Instant::now());");
  ("src/chatwidget/reconnect.rs", 298, "Instant", "now", ".restore_running(/*running*/ false, Instant::now());");
  ("src/chatwidget/settings.rs", 804, "Instant", "now", "self.goal_status_indicator(Instant::now())");
  ("src/chatwidget/settings.rs", 817, "Instant", "now", "let goal_indicator = self.goal_status_indicator(Instant::now());");
  ("src/chatwidget/settings.rs", 843, "Duration", "from_secs", ".schedule_frame_in(Duration::from_secs(/*secs*/ 1));");
  ("src/chatwidget/settings.rs", 868, "Instant", "now", "self.current_goal_status = Some(GoalStatusState::new(goal, Instant::now()));");
  ("src/chatwidget/status_controls.rs", 394, "Instant", "now", "let now = Instant::now();");
  ("src/chatwidget/status_surfaces.rs", 37, "Duration", "from_millis", "pub(super) const TERMINAL_TITLE_SPINNER_INTERVAL: Duration = Duration::from_millis(100);");
  ("src/chatwidget/status_surfaces.rs", 40, "Duration", "from_secs", "const TERMINAL_TITLE_ACTION_REQUIRED_INTERVAL: Duration = Duration::from_secs(1);");
  ("src/chatwidget/status_surfaces.rs", 202, "Instant", "now", "self.request_status_line_workspace_headline_if_due(Instant::now());");
  ("src/chatwidget/status_surfaces.rs", 267, "Instant", "now", "let now = Instant::now();");
  ("src/chatwidget/status_surfaces.rs", 801, "Instant", "now", "let now = Instant::now();");
  ("src/chatwidget/status_view.rs", 204, "Instant", "now", ".filter(|(expiry, _)| *expiry > Instant::now())");
  ("src/chatwidget/status_view.rs", 241, "Instant", "now", ".checked_duration_since(Instant::now())");
  ("src/chatwidget/statusline_reader.rs", 37, "Duration", "from_millis", "const INPUT_DEBOUNCE: Duration = Duration::from_millis(/*millis*/ 300);");
  ("src/chatwidget/statusline_reader.rs", 38, "Duration", "from_secs", "const REFRESH_INTERVAL: Duration = Duration::from_secs(/*secs*/ 1);");
  ("src/chatwidget/statusline_reader.rs", 39, "Duration", "from_secs", "const READ_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 5);");
  ("src/chatwidget/statusline_reader.rs", 41, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 1),");
  ("src/chatwidget/statusline_reader.rs", 42, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 2),");
  ("src/chatwidget/statusline_reader.rs", 190, "Instant", "now", "changed_at: Instant::now(),");
  ("src/chatwidget/statusline_reader.rs", 294, "Instant", "now", "let deadline = Instant::now() + LOOKUP_TIMEOUT;");
  ("src/chatwidget/statusline_reader.rs", 312, "Instant", "now", "|| Instant::now() >= deadline");
  ("src/chatwidget/statusline_reader.rs", 331, "Instant", "now", "if Instant::now() >= due {");
  ("src/chatwidget/statusline_reader.rs", 341, "Instant", "now", "let started_at = Instant::now();");
  ("src/chatwidget/statusline_reader.rs", 348, "Instant", "now", "Ok(response) if Instant::now() < deadline => {");
  ("src/chatwidget/statusline_reader.rs", 358, "Instant", "now", "last_read = Some((input, Instant::now()));");
  ("src/chatwidget/statusline_reader.rs", 367, "Instant", "now", "let retry_at = Instant::now() + retry_delays.next().ok_or(issue)?;");
  ("src/chatwidget/statusline_reader_tests.rs", 355, "Duration", "from_millis", "tokio::time::advance(Duration::from_millis(millis)).await;");
  ("src/chatwidget/statusline_reader_tests.rs", 378, "Instant", "now", "let started = Instant::now();");
  ("src/chatwidget/statusline_reader_tests.rs", 387, "Duration", "ZERO", "assert_eq!(started.elapsed(), Duration::ZERO);");
  ("src/chatwidget/statusline_reader_tests.rs", 389, "Duration", "from_millis", "let read_latency = Duration::from_millis(/*millis*/ 1_200);");
  ("src/chatwidget/statusline_reader_tests.rs", 412, "Instant", "now", "let failed = Instant::now();");
  ("src/chatwidget/statusline_reader_tests.rs", 415, "Duration", "ZERO", "assert_eq!(failed.elapsed(), Duration::ZERO);");
  ("src/chatwidget/statusline_reader_tests.rs", 431, "Instant", "now", "let resolved = Instant::now();");
  ("src/chatwidget/statusline_reader_tests.rs", 433, "Duration", "ZERO", "assert_eq!(resolved.elapsed(), Duration::ZERO);");
  ("src/chatwidget/statusline_reader_tests.rs", 434, "Instant", "now", "let failed = Instant::now();");
  ("src/chatwidget/statusline_reader_tests.rs", 441, "Duration", "ZERO", "assert_eq!(failed.elapsed(), Duration::ZERO);");
  ("src/chatwidget/statusline_reader_tests.rs", 467, "Instant", "now", "let started = Instant::now();");
  ("src/chatwidget/statusline_reader_tests.rs", 471, "Duration", "ZERO", "assert_eq!(started.elapsed(), Duration::ZERO);");
  ("src/chatwidget/statusline_reader_tests.rs", 498, "Instant", "now", "let returned = Instant::now();");
  ("src/chatwidget/statusline_reader_tests.rs", 501, "Duration", "ZERO", "assert_eq!(returned.elapsed(), Duration::ZERO);");
  ("src/chatwidget/statusline_reader_tests.rs", 524, "Duration", "from_millis", "let mut late = std::pin::pin!(tokio::time::advance(Duration::from_millis(5_001)));");
  ("src/chatwidget/statusline_reader_tests.rs", 540, "Instant", "now", "let started = Instant::now();");
  ("src/chatwidget/statusline_reader_tests.rs", 549, "Duration", "from_secs", "assert_eq!(started.elapsed(), Duration::from_secs(6));");
  ("src/chatwidget/statusline_reader_tests.rs", 564, "Instant", "now", "let first = Instant::now();");
  ("src/chatwidget/statusline_reader_tests.rs", 576, "Instant", "now", "let started = Instant::now();");
  ("src/chatwidget/statusline_reader_tests.rs", 578, "Duration", "ZERO", "assert_eq!(started.elapsed(), Duration::ZERO);");
  ("src/chatwidget/statusline_reader_tests.rs", 582, "Duration", "from_secs", "assert_eq!(first.elapsed(), Duration::from_secs(18));");
  ("src/chatwidget/statusline_reader_tests.rs", 604, "Instant", "now", "let started = Instant::now();");
  ("src/chatwidget/statusline_reader_tests.rs", 609, "Duration", "from_secs", "assert_eq!(started.elapsed(), Duration::from_secs(5));");
  ("src/chatwidget/statusline_reader_tests.rs", 627, "Instant", "now", "let started = Instant::now();");
  ("src/chatwidget/streaming.rs", 825, "Instant", "now", "let now = Instant::now();");
  ("src/chatwidget/tests/app_server.rs", 850, "Instant", "now", "chat.terminal_title_value_for_item(TerminalTitleItem::CurrentDir, Instant::now()),");
  ("src/chatwidget/tests/compaction_tests.rs", 36, "Duration", "from_secs", ".reset_status_timer(Duration::from_secs(/*secs*/ 600));");
  ("src/chatwidget/tests/compaction_tests.rs", 44, "Instant", "now", "let started_at = Instant::now() - Duration::from_secs(/*secs*/ 83);");
  ("src/chatwidget/tests/compaction_tests.rs", 44, "Duration", "from_secs", "let started_at = Instant::now() - Duration::from_secs(/*secs*/ 83);");
  ("src/chatwidget/tests/compaction_tests.rs", 89, "Duration", "from_secs", "assert!(chat.bottom_pane.status_elapsed().unwrap() >= Duration::from_secs(/*secs*/ 600));");
  ("src/chatwidget/tests/compaction_tests.rs", 184, "Duration", "from_secs", ">= Duration::from_secs(/*secs*/ 12)");
  ("src/chatwidget/tests/composer_submission.rs", 1169, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(/*secs*/ 1)).await;");
  ("src/chatwidget/tests/composer_submission.rs", 4467, "Duration", "from_secs", ".reset_status_timer(std::time::Duration::from_secs(/*secs*/ 3600));");
  ("src/chatwidget/tests/exec_flow.rs", 961, "Duration", "from_secs", ".reset_status_timer(Duration::from_secs(/*secs*/ 125));");
  ("src/chatwidget/tests/history_replay.rs", 1120, "Duration", "from_secs", "let history_cell = tokio::time::timeout(std::time::Duration::from_secs(2), async {");
  ("src/chatwidget/tests/history_replay.rs", 1153, "Duration", "from_secs", "let history_cell = tokio::time::timeout(std::time::Duration::from_secs(2), async {");
  ("src/chatwidget/tests/history_replay.rs", 1239, "Duration", "from_secs", "let history_cell = tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 2), async {");
  ("src/chatwidget/tests/history_replay.rs", 1274, "Duration", "from_secs", "let history_cell = tokio::time::timeout(std::time::Duration::from_secs(2), async {");
  ("src/chatwidget/tests/history_replay.rs", 1314, "Duration", "from_secs", "let history_cell = tokio::time::timeout(std::time::Duration::from_secs(2), async {");
  ("src/chatwidget/tests/history_replay.rs", 2004, "Duration", "from_secs", ".reset_status_timer(std::time::Duration::from_secs(/*secs*/ 125));");
  ("src/chatwidget/tests/permissions.rs", 1208, "Duration", "from_secs", ".reset_status_timer(Duration::from_secs(/*secs*/ 125));");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 39, "Duration", "from_millis", "let frame = row.render_heading_at(start + Duration::from_millis(ms));");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 57, "Instant", "now", "let start = Instant::now();");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 84, "Instant", "now", "let start = Instant::now();");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 186, "Instant", "now", "timer.pause_at(std::time::Instant::now());");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 187, "Duration", "from_secs", "timer.reset(std::time::Duration::from_secs(/*secs*/ 42));");
  ("src/chatwidget/tests/slash_commands.rs", 1137, "Duration", "from_secs", ".reset_status_timer(Duration::from_secs(/*secs*/ 135));");
  ("src/chatwidget/tests/slash_commands.rs", 3305, "Instant", "now", "chat.suppress_image_paste_until = Instant::now() - Duration::from_secs(/*secs*/ 1);");
  ("src/chatwidget/tests/slash_commands.rs", 3305, "Duration", "from_secs", "chat.suppress_image_paste_until = Instant::now() - Duration::from_secs(/*secs*/ 1);");
  ("src/chatwidget/tests/slash_commands.rs", 3311, "Instant", "now", "chat.suppress_image_paste_until = Instant::now() + Duration::from_secs(/*secs*/ 1);");
  ("src/chatwidget/tests/slash_commands.rs", 3311, "Duration", "from_secs", "chat.suppress_image_paste_until = Instant::now() + Duration::from_secs(/*secs*/ 1);");
  ("src/chatwidget/tests/slash_commands.rs", 3318, "Instant", "now", "chat.suppress_image_paste_until = Instant::now() + Duration::from_secs(/*secs*/ 1);");
  ("src/chatwidget/tests/slash_commands.rs", 3318, "Duration", "from_secs", "chat.suppress_image_paste_until = Instant::now() + Duration::from_secs(/*secs*/ 1);");
  ("src/chatwidget/tests/startup_submission_tests.rs", 147, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), async {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 191, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(10), async {");
  ("src/chatwidget/tests/status_and_layout.rs", 933, "Duration", "from_secs", "let event = tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 30), rx.recv())");
  ("src/chatwidget/tests/status_and_layout.rs", 989, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 60)");
  ("src/chatwidget/tests/status_and_layout.rs", 1615, "Duration", "days", "resets_at: (chrono::Local::now() + chrono::Duration::days(/*days*/ 10)).timestamp(),");
  ("src/chatwidget/tests/status_and_layout.rs", 1630, "Duration", "days", "let resets_at = (chrono::Local::now() + chrono::Duration::days(/*days*/ 10)).timestamp();");
  ("src/chatwidget/tests/status_and_layout.rs", 1969, "Duration", "from_secs", "chat.tick_rate_limit_recovery_prompt(deadline - Duration::from_secs(/*secs*/ 1));");
  ("src/chatwidget/tests/status_and_layout.rs", 3249, "Instant", "now", "let now = Instant::now();");
  ("src/chatwidget/tests/status_and_layout.rs", 3251, "Duration", "from_secs", ".reset_status_timer(Duration::from_secs(/*secs*/ 49));");
  ("src/chatwidget/tests/status_and_layout.rs", 3318, "Instant", "now", "let now = Instant::now();");
  ("src/chatwidget/tests/status_and_layout.rs", 3719, "Duration", "from_secs", "let timeout = std::time::Duration::from_secs(1);");
  ("src/chatwidget/tests/status_and_layout.rs", 4795, "Instant", "now", "chat.status_line_workspace_headline_last_requested_at = Some(Instant::now());");
  ("src/chatwidget/tests/terminal_title.rs", 66, "Instant", "now", "let observed_at = Instant::now() - Duration::from_secs(/*secs*/ 90);");
  ("src/chatwidget/tests/terminal_title.rs", 66, "Duration", "from_secs", "let observed_at = Instant::now() - Duration::from_secs(/*secs*/ 90);");
  ("src/chatwidget/tests/terminal_title.rs", 117, "Instant", "now", "let before_refresh = Instant::now();");
  ("src/chatwidget/tests/terminal_title.rs", 119, "Duration", "from_millis", "let spinner_interval = std::time::Duration::from_millis(/*millis*/ 100);");
  ("src/chatwidget/tests/terminal_title.rs", 121, "Instant", "now", "(before_refresh + spinner_interval..=Instant::now() + spinner_interval)");
  ("src/chatwidget/tests/terminal_title.rs", 146, "Instant", "now", "let before_refresh = Instant::now();");
  ("src/chatwidget/tests/terminal_title.rs", 149, "Duration", "from_secs", "let blink_interval = std::time::Duration::from_secs(/*secs*/ 1);");
  ("src/chatwidget/tests/terminal_title.rs", 151, "Instant", "now", "(before_refresh + blink_interval..=Instant::now() + blink_interval).contains(");
  ("src/chatwidget/tests/terminal_title.rs", 247, "Instant", "now", "Instant::now() - std::time::Duration::from_millis(/*millis*/ 1500);");
  ("src/chatwidget/tests/terminal_title.rs", 247, "Duration", "from_millis", "Instant::now() - std::time::Duration::from_millis(/*millis*/ 1500);");
  ("src/chatwidget/tests/terminal_title.rs", 269, "Instant", "now", "chat.terminal_title_animation_origin = Instant::now() - std::time::Duration::from_millis(1500);");
  ("src/chatwidget/tests/terminal_title.rs", 269, "Duration", "from_millis", "chat.terminal_title_animation_origin = Instant::now() - std::time::Duration::from_millis(1500);");
  ("src/chatwidget/tests/terminal_title.rs", 336, "Instant", "now", "chat.terminal_title_value_for_item(item, Instant::now())");
  ("src/chatwidget/tests/terminal_title.rs", 353, "Instant", "now", "chat.terminal_title_value_for_item(TerminalTitleItem::ThreadName, Instant::now()),");
  ("src/chatwidget/thread_usage.rs", 23, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 15),");
  ("src/chatwidget/thread_usage.rs", 24, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 60),");
  ("src/chatwidget/thread_usage.rs", 25, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 120),");
  ("src/chatwidget/thread_usage.rs", 28, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 5),");
  ("src/chatwidget/thread_usage.rs", 29, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 15),");
  ("src/chatwidget/thread_usage.rs", 30, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 60),");
  ("src/chatwidget/thread_usage.rs", 124, "Instant", "now", "let now = Instant::now();");
  ("src/chatwidget/thread_usage.rs", 437, "Instant", "now", "self.thread_usage.settlement_refresh_due_at = Some(Instant::now() + delay);");
  ("src/chatwidget/thread_usage.rs", 453, "Instant", "now", "self.thread_usage.retry_due_at = Some(Instant::now() + delay);");
  ("src/chatwidget/thread_usage_tests.rs", 242, "Instant", "now", "chat.thread_usage.retry_due_at = Some(Instant::now());");
  ("src/chatwidget/thread_usage_tests.rs", 273, "Instant", "now", "chat.thread_usage.retry_due_at = Some(Instant::now());");
  ("src/chatwidget/thread_usage_tests.rs", 334, "Instant", "now", "chat.thread_usage.settlement_refresh_due_at = Some(Instant::now());");
  ("src/chatwidget/thread_usage_tests.rs", 654, "Instant", "now", "chat.thread_usage.settlement_refresh_due_at = Some(Instant::now());");
  ("src/chatwidget/thread_usage_tests.rs", 744, "Instant", "now", "chat.thread_usage.settlement_refresh_due_at = Some(Instant::now());");
  ("src/chatwidget/thread_usage_tests.rs", 871, "Duration", "from_secs", "assert!(rearmed.duration_since(retry_due_at) < Duration::from_secs(/*secs*/ 1));");
  ("src/chatwidget/thread_usage_tests.rs", 922, "Instant", "now", "chat.thread_usage.settlement_refresh_due_at = Some(Instant::now());");
  ("src/chatwidget/thread_usage_tests.rs", 996, "Duration", "from_secs", "assert!(rearmed.duration_since(settlement_due_at) < Duration::from_secs(/*secs*/ 1));");
  ("src/chatwidget/thread_usage_tests.rs", 1072, "Instant", "now", "chat.thread_usage.settlement_refresh_due_at = Some(Instant::now());");
  ("src/chatwidget/turn_lifecycle.rs", 200, "Instant", "now", "state.start(Instant::now());");
  ("src/chatwidget/turn_runtime.rs", 111, "Instant", "now", "self.turn_lifecycle.start(Instant::now());");
  ("src/chatwidget/turn_runtime.rs", 124, "Duration", "ZERO", "self.bottom_pane.reset_status_timer(Duration::ZERO);");
  ("src/chatwidget/turn_runtime.rs", 150, "Duration", "from_secs", "self.bottom_pane.reset_status_timer(Duration::from_secs(");
  ("src/chatwidget/usage_notice_tests.rs", 36, "Duration", "hours", "primary.resets_at = Some((now + chrono::Duration::hours(/*hours*/ 1)).timestamp());");
  ("src/chatwidget/usage_notice_tests.rs", 52, "Duration", "days", "resets_at: Some((now + chrono::Duration::days(/*days*/ 1)).timestamp()),");
  ("src/chatwidget/usage_notice_tests.rs", 89, "Duration", "days", "Some((now + chrono::Duration::days(/*days*/ 1)).timestamp()),");
  ("src/chatwidget/warnings.rs", 66, "Instant", "now", ".record_composer_activity_at(std::time::Instant::now());");
  ("src/chatwidget/windows_sandbox_prompts.rs", 301, "Duration", "ZERO", "self.bottom_pane.reset_status_timer(Duration::ZERO);");
  ("src/chatwidget.rs", 1311, "Instant", "now", "self.tick_rate_limit_recovery_prompt(Instant::now());");
  ("src/clipboard_copy/worker.rs", 22, "Duration", "from_secs", "const SETUP_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 5);");
  ("src/clipboard_copy/worker.rs", 53, "Instant", "now", "if setup.timed_out(Instant::now()) {");
  ("src/clipboard_copy/worker.rs", 73, "Instant", "now", "let timed_out = setup.timed_out(Instant::now());");
  ("src/clipboard_copy/worker.rs", 77, "Instant", "now", ".schedule_frame_in(deadline.saturating_duration_since(Instant::now()));");
  ("src/clipboard_copy/worker.rs", 238, "Instant", "now", "phase: Mutex::new(Setup::Pending(Instant::now() + SETUP_TIMEOUT)),");
  ("src/clipboard_copy/worker.rs", 300, "Instant", "now", "let deadline = Instant::now() + SETUP_TIMEOUT;");
  ("src/clipboard_copy/worker.rs", 352, "Instant", "now", "if Instant::now() >= deadline {");
  ("src/clipboard_copy/worker.rs", 486, "Instant", "now", "if !read.expired && Instant::now() >= read.deadline {");
  ("src/clipboard_copy/worker.rs", 515, "Instant", "now", "read.deadline.saturating_duration_since(Instant::now()),");
  ("src/clipboard_copy/worker.rs", 565, "Instant", "now", "let deadline = Instant::now() + Duration::from_millis(/*millis*/ 250);");
  ("src/clipboard_copy/worker.rs", 565, "Duration", "from_millis", "let deadline = Instant::now() + Duration::from_millis(/*millis*/ 250);");
  ("src/clipboard_copy/worker.rs", 569, "Instant", "now", ".recv_timeout(deadline.saturating_duration_since(Instant::now()))");
  ("src/clipboard_copy/worker_tests.rs", 30, "Instant", "now", "assert!(redraws.try_recv().expect(\"completion redraw\") <= Instant::now());");
  ("src/clipboard_copy/worker_tests.rs", 79, "Duration", "from_millis", "Duration::from_millis(/*millis*/ 1),");
  ("src/clipboard_copy/worker_tests.rs", 156, "Duration", "from_secs", ".recv_timeout(Duration::from_secs(/*secs*/ 5))");
  ("src/clipboard_copy/worker_tests.rs", 201, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), draw_rx.recv())");
  ("src/clipboard_copy/worker_tests.rs", 236, "Duration", "from_secs", ".recv_timeout(Duration::from_secs(/*secs*/ 5))");
  ("src/clipboard_copy/worker_tests.rs", 241, "Duration", "from_secs", ".recv_timeout(Duration::from_secs(/*secs*/ 5))");
  ("src/clipboard_copy/worker_tests.rs", 278, "Instant", "now", "*setup.phase.lock().unwrap() = Setup::Pending(Instant::now());");
  ("src/clipboard_copy/worker_tests.rs", 352, "Instant", "now", "phase: Mutex::new(Setup::Pending(Instant::now() + SETUP_TIMEOUT)),");
  ("src/clipboard_copy/worker_tests.rs", 362, "Instant", "now", ".timed_out(Instant::now() + SETUP_TIMEOUT)");
  ("src/clipboard_copy/worker_tests.rs", 605, "Instant", "now", "worker.pending_read.as_mut().unwrap().deadline = Instant::now();");
  ("src/clipboard_copy/worker_tests.rs", 618, "Instant", "now", "let deadline = Instant::now() + SETUP_TIMEOUT;");
  ("src/clipboard_copy/worker_tests.rs", 619, "Instant", "now", "while worker.is_busy() && Instant::now() < deadline {");
  ("src/clipboard_copy/worker_tests.rs", 627, "Instant", "now", "Instant::now(),");
  ("src/clipboard_copy/worker_tests.rs", 713, "Duration", "from_millis", "tokio::time::advance(Duration::from_millis(20)).await;");
  ("src/clipboard_copy/wsl.rs", 34, "Instant", "now", "deadline.min(Instant::now() + std::time::Duration::from_millis(/*millis*/ 200)),");
  ("src/clipboard_copy/wsl.rs", 34, "Duration", "from_millis", "deadline.min(Instant::now() + std::time::Duration::from_millis(/*millis*/ 200)),");
  ("src/clipboard_copy/wsl.rs", 72, "Instant", "now", "deadline.min(Instant::now() + std::time::Duration::from_secs(/*secs*/ 1)),");
  ("src/clipboard_copy/wsl.rs", 72, "Duration", "from_secs", "deadline.min(Instant::now() + std::time::Duration::from_secs(/*secs*/ 1)),");
  ("src/clipboard_copy/wsl.rs", 157, "Instant", "now", "let deadline = Instant::now() + std::time::Duration::from_secs(/*secs*/ 1);");
  ("src/clipboard_copy/wsl.rs", 157, "Duration", "from_secs", "let deadline = Instant::now() + std::time::Duration::from_secs(/*secs*/ 1);");
  ("src/clipboard_copy/wsl.rs", 172, "Instant", "now", ".checked_duration_since(Instant::now())");
  ("src/clipboard_copy/wsl.rs", 209, "Instant", "now", "if Instant::now() >= deadline {");
  ("src/clipboard_copy/wsl.rs", 223, "Instant", "now", "if Instant::now() >= deadline {");
  ("src/clipboard_copy/wsl_tests.rs", 39, "Instant", "now", "Instant::now() + Duration::from_secs(/*secs*/ 5),");
  ("src/clipboard_copy/wsl_tests.rs", 39, "Duration", "from_secs", "Instant::now() + Duration::from_secs(/*secs*/ 5),");
  ("src/clipboard_copy/wsl_tests.rs", 49, "Instant", "now", "Instant::now(),");
  ("src/clipboard_copy/wsl_tests.rs", 64, "Instant", "now", "Instant::now() + Duration::from_secs(/*secs*/ 5),");
  ("src/clipboard_copy/wsl_tests.rs", 64, "Duration", "from_secs", "Instant::now() + Duration::from_secs(/*secs*/ 5),");
  ("src/clipboard_copy/wsl_tests.rs", 72, "Instant", "now", "write_command(command, \"late\", Instant::now()).await,");
  ("src/clipboard_copy/wsl_tests.rs", 99, "Instant", "now", "let started = Instant::now();");
  ("src/clipboard_copy/wsl_tests.rs", 101, "Duration", "from_secs", "write_command(command, &text, started + Duration::from_secs(/*secs*/ 1)).await,");
  ("src/clipboard_copy/wsl_tests.rs", 105, "Duration", "from_secs", "started.elapsed() < Duration::from_secs(/*secs*/ 10),");
  ("src/clipboard_copy.rs", 105, "Instant", "now", "let wsl_deadline = std::time::Instant::now() + std::time::Duration::from_secs(/*secs*/ 5);");
  ("src/clipboard_copy.rs", 105, "Duration", "from_secs", "let wsl_deadline = std::time::Instant::now() + std::time::Duration::from_secs(/*secs*/ 5);");
  ("src/clipboard_paste/image_job.rs", 15, "Duration", "from_secs", "const TIMEOUT: Duration = Duration::from_secs(/*secs*/ 5);");
  ("src/clipboard_paste/image_job.rs", 34, "Instant", "now", "Ok(()) if Instant::now() >= deadline => Self::Done(Err(PasteImageError::TimedOut)),");
  ("src/clipboard_paste/image_job.rs", 60, "Instant", "now", "let deadline = Instant::now() + TIMEOUT;");
  ("src/clipboard_paste/image_job.rs", 69, "Instant", "now", "let active = || !cancel.is_cancelled() && Instant::now() < deadline;");
  ("src/clipboard_paste/image_job.rs", 99, "Duration", "from_millis", "let _ = done.recv_timeout(Duration::from_millis(/*millis*/ 250));");
  ("src/clipboard_paste/image_job.rs", 122, "Instant", "now", "if Instant::now() >= self.deadline {");
  ("src/clipboard_paste/image_job.rs", 125, "Instant", "now", "frames.schedule_frame_in(self.deadline.saturating_duration_since(Instant::now()));");
  ("src/clipboard_paste/text.rs", 31, "Instant", "now", "if Instant::now() >= deadline {");
  ("src/clipboard_paste/text.rs", 69, "Instant", "now", ".recv_timeout(deadline.saturating_duration_since(Instant::now()))");
  ("src/clipboard_paste/text.rs", 100, "Instant", "now", "if Instant::now() >= deadline {");
  ("src/clipboard_paste/text_tests.rs", 7, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 5);");
  ("src/clipboard_paste/text_tests.rs", 7, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 5);");
  ("src/clipboard_paste/text_tests.rs", 12, "Instant", "now", "assert!(validate(\"late\".into(), Instant::now()).is_err());");
  ("src/clipboard_paste/text_tests.rs", 32, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 5);");
  ("src/clipboard_paste/text_tests.rs", 32, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 5);");
  ("src/clipboard_paste/text_tests.rs", 51, "Instant", "now", "Instant::now() + Duration::from_millis(/*millis*/ 20)");
  ("src/clipboard_paste/text_tests.rs", 51, "Duration", "from_millis", "Instant::now() + Duration::from_millis(/*millis*/ 20)");
  ("src/clipboard_paste/wsl_image.rs", 16, "Instant", "now", "if Instant::now() >= deadline {");
  ("src/clipboard_paste/wsl_image_tests.rs", 17, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 2);");
  ("src/clipboard_paste/wsl_image_tests.rs", 17, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 2);");
  ("src/clipboard_paste/wsl_image_tests.rs", 48, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 5);");
  ("src/clipboard_paste/wsl_image_tests.rs", 48, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 5);");
  ("src/clipboard_paste.rs", 487, "Instant", "now", "Instant::now() + Duration::from_secs(/*secs*/ 1),");
  ("src/clipboard_paste.rs", 487, "Duration", "from_secs", "Instant::now() + Duration::from_secs(/*secs*/ 1),");
  ("src/collaboration_modes.rs", 72, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 2),");
  ("src/command_output.rs", 34, "Duration", "from_millis", "const POLL_INTERVAL: Duration = Duration::from_millis(/*millis*/ 10);");
  ("src/command_output.rs", 41, "Instant", "now", "if Instant::now() >= deadline {");
  ("src/command_output.rs", 48, "Instant", "now", "let remaining = deadline.saturating_duration_since(Instant::now());");
  ("src/config_panel/mod.rs", 122, "Instant", "now", "last_seen_at: Instant::now(),");
  ("src/config_panel/mod.rs", 128, "Instant", "now", "self.mark_activation_seen_at(Instant::now());");
  ("src/device_login.rs", 146, "Duration", "from_secs", "std::time::Duration::from_secs(1),");
  ("src/device_login_tests.rs", 57, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(2), async {");
  ("src/device_login_tests.rs", 68, "Duration", "from_secs", "std::time::Duration::from_secs(2),");
  ("src/device_login_tests.rs", 87, "Duration", "from_secs", "let event = tokio::time::timeout(std::time::Duration::from_secs(10), session.next_event())");
  ("src/dot/cell.rs", 70, "Duration", "from_millis", ".schedule_frame_in(Duration::from_millis(50 - (ms % 50) as u64));");
  ("src/dot/dot_tests.rs", 67, "Duration", "from_millis", "tokio::time::advance(Duration::from_millis(100)).await;");
  ("src/dot/dot_tests.rs", 77, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(6)).await;");
  ("src/dot/dot_tests.rs", 106, "Duration", "from_millis", "tokio::time::advance(Duration::from_millis(100)).await;");
  ("src/dot/dot_tests.rs", 370, "Instant", "now", "started: std::time::Instant::now(),");
  ("src/dot/dot_tests.rs", 431, "Instant", "now", "let deadline = tokio::time::Instant::now() + std::time::Duration::from_secs(5);");
  ("src/dot/dot_tests.rs", 431, "Duration", "from_secs", "let deadline = tokio::time::Instant::now() + std::time::Duration::from_secs(5);");
  ("src/dot/live.rs", 149, "Duration", "from_secs", "tokio::time::sleep(Duration::from_secs(5)).await;");
  ("src/dot/live.rs", 160, "Duration", "from_secs", "let mut retry = tokio::time::interval(Duration::from_secs(5));");
  ("src/dot/live.rs", 198, "Duration", "from_secs", "Duration::from_secs(12),");
  ("src/dot/live.rs", 206, "Duration", "from_secs", "let mut retry = tokio::time::interval(Duration::from_secs(5));");
  ("src/dot/live.rs", 218, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(8), client.presence(room)).await");
  ("src/dot/live.rs", 222, "Duration", "from_secs", "tokio::time::sleep(Duration::from_secs(30)).await;");
  ("src/dot/transport.rs", 480, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(1), self.current_auth())");
  ("src/dot/transport.rs", 561, "Duration", "from_secs", "self.json_with_timeout(request, std::time::Duration::from_secs(15))");
  ("src/dot/transport.rs", 698, "Duration", "from_secs", ".send_authenticated(request.timeout(std::time::Duration::from_secs(15)))");
  ("src/dot/typing.rs", 79, "Instant", "now", "until: Instant::now() + Duration::from_secs(seconds),");
  ("src/dot/typing.rs", 79, "Duration", "from_secs", "until: Instant::now() + Duration::from_secs(seconds),");
  ("src/dot/typing.rs", 113, "Instant", "now", ".filter(|active| active.until > Instant::now())");
  ("src/dot/upload.rs", 191, "Duration", "from_secs", "let timeout = Duration::from_secs(20);");
  ("src/dot/upload.rs", 201, "Duration", "from_secs", "tokio::time::sleep(Duration::from_secs(1)).await;");
  ("src/dot/upload.rs", 376, "Duration", "from_secs", "std::time::Duration::from_secs(180),");
  ("src/dynamic_tools.rs", 338, "Duration", "from_secs", "if let Ok(Ok(route)) = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), route).await {");
  ("src/dynamic_tools.rs", 356, "Duration", "from_secs", "let result = tokio::time::timeout(Duration::from_secs(/*secs*/ 30), call)");
  ("src/dynamic_tools.rs", 1007, "Instant", "now", "let deadline = Instant::now() + Duration::from_millis(timeout_ms);");
  ("src/dynamic_tools.rs", 1007, "Duration", "from_millis", "let deadline = Instant::now() + Duration::from_millis(timeout_ms);");
  ("src/dynamic_tools.rs", 1009, "Instant", "now", "Instant::now() + Duration::from_secs(/*secs*/ 5)");
  ("src/dynamic_tools.rs", 1009, "Duration", "from_secs", "Instant::now() + Duration::from_secs(/*secs*/ 5)");
  ("src/dynamic_tools.rs", 1026, "Instant", "now", "let now = Instant::now();");
  ("src/dynamic_tools.rs", 1274, "Instant", "now", "if wake.is_some() || polls.is_empty() || Instant::now() >= deadline {");
  ("src/dynamic_tools.rs", 1278, "Instant", "now", "|| (timeout_ms > 0 && Instant::now() >= deadline)),");
  ("src/dynamic_tools.rs", 1285, "Instant", "now", "let refresh_at = deadline.min(Instant::now() + Duration::from_secs(/*secs*/ 1));");
  ("src/dynamic_tools.rs", 1285, "Duration", "from_secs", "let refresh_at = deadline.min(Instant::now() + Duration::from_secs(/*secs*/ 1));");
  ("src/dynamic_tools.rs", 1293, "Instant", "now", "Err(_) if Instant::now() >= deadline => {");
  ("src/dynamic_tools.rs", 1630, "Duration", "from_secs", "let discovery_timeout = Duration::from_secs(/*secs*/ 5);");
  ("src/dynamic_tools_tests.rs", 186, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/dynamic_tools_tests.rs", 243, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 5), async {");
  ("src/dynamic_tools_tests.rs", 281, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 6),");
  ("src/dynamic_tools_tests.rs", 358, "Duration", "from_secs", "let (program, _pending) = tokio::time::timeout(Duration::from_secs(/*secs*/ 6), async {");
  ("src/dynamic_tools_tests.rs", 655, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 30), async {");
  ("src/empty_state_animation/sequence.rs", 5, "Duration", "from_millis", "pub(super) const STATIC_FADE: Duration = Duration::from_millis(/*millis*/ 400);");
  ("src/empty_state_animation/sequence.rs", 9, "Duration", "from_millis", "pub(super) const SPIN_DURATION: Duration = Duration::from_millis(/*millis*/ 10_800);");
  ("src/empty_state_animation.rs", 35, "Duration", "from_millis", "pub(crate) const FRAME_INTERVAL: Duration = Duration::from_millis(/*millis*/ 50);");
  ("src/empty_state_animation.rs", 82, "Duration", "ZERO", "self.spin_elapsed = Duration::ZERO;");
  ("src/empty_state_animation.rs", 84, "Duration", "ZERO", "self.fade_elapsed = Duration::ZERO;");
  ("src/empty_state_animation.rs", 123, "Duration", "from_secs_f", "Duration::from_secs_f64(SETTLED_BLOSSOM * sequence::LOOP_SECONDS);");
  ("src/empty_state_animation.rs", 152, "Instant", "now", "let now = Instant::now();");
  ("src/empty_state_animation.rs", 179, "Duration", "ZERO", "Duration::ZERO");
  ("src/empty_state_animation_tests.rs", 144, "Duration", "ZERO", "Duration::ZERO,");
  ("src/empty_state_animation_tests.rs", 278, "Instant", "now", "let start = Instant::now();");
  ("src/empty_state_animation_tests.rs", 280, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 2),");
  ("src/empty_state_animation_tests.rs", 324, "Duration", "from_secs", "settled_at + Duration::from_secs(/*secs*/ 60),");
  ("src/empty_state_animation_tests.rs", 335, "Duration", "from_secs", "settled_at + Duration::from_secs(/*secs*/ 61),");
  ("src/empty_state_animation_tests.rs", 347, "Duration", "from_secs", "settled_at + Duration::from_secs(/*secs*/ 61) + FRAME_INTERVAL,");
  ("src/empty_state_animation_tests.rs", 360, "Instant", "now", "let start = Instant::now();");
  ("src/empty_state_animation_tests.rs", 367, "Duration", "from_millis", "let visible = Duration::from_millis(/*millis*/ 150);");
  ("src/empty_state_animation_tests.rs", 372, "Duration", "from_secs", "let resumed = start + Duration::from_secs(/*secs*/ 3600);");
  ("src/empty_state_animation_tests.rs", 395, "Instant", "now", "let start = Instant::now();");
  ("src/empty_state_animation_tests.rs", 414, "Duration", "from_secs", "start + Duration::from_secs(/*secs*/ 20)");
  ("src/empty_state_animation_tests.rs", 419, "Duration", "from_secs", "let resumed = start + Duration::from_secs(/*secs*/ 40);");
  ("src/empty_state_animation_tests.rs", 449, "Instant", "now", "let start = Instant::now();");
  ("src/empty_state_animation_tests.rs", 496, "Duration", "from_secs", "start + Duration::from_secs(/*secs*/ 3600)");
  ("src/exec_cell/model.rs", 126, "Instant", "now", "start_time: Some(Instant::now()),");
  ("src/exec_cell/model.rs", 195, "Duration", "from_millis", ".unwrap_or_else(|| Duration::from_millis(0));");
  ("src/exec_cell/render.rs", 74, "Instant", "now", "start_time: Some(Instant::now()),");
  ("src/exec_cell/render.rs", 1275, "Instant", "now", "start_time: Some(Instant::now()),");
  ("src/exec_cell/transcript_tests.rs", 26, "Duration", "from_millis", "duration: Some(Duration::from_millis(/*millis*/ 5)),");
  ("src/experimental_features.rs", 97, "Duration", "from_secs", "result = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), discovery) => {");
  ("src/experimental_features.rs", 149, "Duration", "from_secs", "let response = tokio::time::timeout(Duration::from_secs(/*secs*/ 15), request_handle");
  ("src/experimental_features_tests.rs", 92, "Duration", "from_secs", "let result = tokio::time::timeout(Duration::from_secs(/*secs*/ 10), rx)");
  ("src/gateway_organization_notice.rs", 15, "Duration", "from_secs", "std::time::Duration::from_secs(/* secs */ 15),");
  ("src/get_git_diff.rs", 23, "Duration", "from_secs", "const DIFF_COMMAND_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 30);");
  ("src/get_git_diff.rs", 990, "Duration", "from_secs", "std::thread::sleep(Duration::from_secs(/*secs*/ 1));");
  ("src/get_git_diff.rs", 1061, "Duration", "from_secs", "std::thread::sleep(Duration::from_secs(/*secs*/ 1));");
  ("src/get_git_diff.rs", 1165, "Duration", "from_secs", "assert_eq!(command.timeout, Duration::from_secs(/*secs*/ 5));");
  ("src/history_cell/computer_activity_tests.rs", 41, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/computer_activity_tests.rs", 59, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/computer_activity_tests.rs", 71, "Duration", "ZERO", "cell.complete(call(\"1\", \"Opened Chrome\"), Duration::ZERO, result(\"ready\"));");
  ("src/history_cell/computer_activity_tests.rs", 92, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/computer_activity_tests.rs", 97, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/computer_activity_tests.rs", 102, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/computer_activity_tests.rs", 109, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/computer_activity_tests.rs", 114, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/computer_activity_tests.rs", 151, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/computer_activity_tests.rs", 154, "Duration", "ZERO", "cell.complete(call(\"2\", \"Reload page\"), Duration::ZERO, result(\"Loaded\"));");
  ("src/history_cell/computer_activity_tests.rs", 161, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/computer_activity_tests.rs", 185, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/hook_cell.rs", 35, "Duration", "from_millis", "const HOOK_RUN_REVEAL_DELAY: Duration = Duration::from_millis(300);");
  ("src/history_cell/hook_cell.rs", 41, "Duration", "from_millis", "const QUIET_HOOK_MIN_VISIBLE: Duration = Duration::from_millis(600);");
  ("src/history_cell/hook_cell.rs", 138, "Instant", "now", "self.running_status_summary_at(Instant::now())");
  ("src/history_cell/hook_cell.rs", 185, "Instant", "now", "let now = Instant::now();");
  ("src/history_cell/hook_cell.rs", 209, "Instant", "now", ".complete_quiet_success(Instant::now())");
  ("src/history_cell/hook_cell.rs", 264, "Instant", "now", "let now = Instant::now();");
  ("src/history_cell/hook_cell.rs", 272, "Instant", "now", "let now = Instant::now();");
  ("src/history_cell/hook_cell.rs", 369, "Instant", "now", "*removal_deadline = Instant::now();");
  ("src/history_cell/hook_cell.rs", 390, "Duration", "from_millis", ".checked_sub(QUIET_HOOK_MIN_VISIBLE + Duration::from_millis(100))");
  ("src/history_cell/hook_cell.rs", 648, "Instant", "now", "cell.advance_time(Instant::now());");
  ("src/history_cell/hook_cell.rs", 673, "Duration", "from_secs", "let threshold = start + Duration::from_secs(5);");
  ("src/history_cell/hook_cell.rs", 674, "Duration", "from_millis", "cell.advance_time(threshold - Duration::from_millis(1));");
  ("src/history_cell/hook_cell.rs", 676, "Duration", "from_millis", "insta::assert_snapshot!(summary(threshold - Duration::from_millis(1)), @\"Running hook\");");
  ("src/history_cell/mcp.rs", 107, "Instant", "now", "start_time: Instant::now(),");
  ("src/history_cell/mcp.rs", 668, "Instant", "now", "start_time: Instant::now(),");
  ("src/history_cell/mcp_tests.rs", 160, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/mcp_tests.rs", 216, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/mcp_tests.rs", 260, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/mcp_tests.rs", 318, "Duration", "ZERO", "cell.complete(Duration::ZERO, completion);");
  ("src/history_cell/mcp_tests.rs", 434, "Duration", "ZERO", "cell.complete(Duration::ZERO, Ok(tool_result.clone()));");
  ("src/history_cell/mcp_tests.rs", 515, "Duration", "ZERO", "cua_cell.complete(Duration::ZERO, Ok(tool_result));");
  ("src/history_cell/mcp_tests.rs", 566, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/mcp_tests.rs", 632, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/mcp_tests.rs", 661, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/notices.rs", 386, "Instant", "now", "start_time: Instant::now(),");
  ("src/history_cell/search.rs", 60, "Instant", "now", "start_time: Instant::now(),");
  ("src/history_cell/tests.rs", 443, "Duration", "from_millis", "cell.complete(Duration::from_millis(1), Ok(result));");
  ("src/history_cell/tests.rs", 486, "Duration", "from_millis", "Duration::from_millis(5),");
  ("src/history_cell/tests.rs", 1365, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/tests.rs", 1413, "Duration", "ZERO", "Duration::ZERO,");
  ("src/history_cell/tests.rs", 1489, "Duration", "from_millis", "cell.complete(Duration::from_millis(1420), Ok(result));");
  ("src/history_cell/tests.rs", 1522, "Duration", "from_millis", "cell.complete(Duration::from_millis(25), Ok(result));");
  ("src/history_cell/tests.rs", 1552, "Duration", "from_millis", "cell.complete(Duration::from_millis(25), Ok(result));");
  ("src/history_cell/tests.rs", 1581, "Duration", "from_millis", "cell.complete(Duration::from_millis(25), Ok(result));");
  ("src/history_cell/tests.rs", 1604, "Duration", "from_secs", "cell.complete(Duration::from_secs(2), Err(\"network timeout\".into()));");
  ("src/history_cell/tests.rs", 1645, "Duration", "from_millis", "cell.complete(Duration::from_millis(640), Ok(result));");
  ("src/history_cell/tests.rs", 1678, "Duration", "from_millis", "cell.complete(Duration::from_millis(1280), Ok(result));");
  ("src/history_cell/tests.rs", 1712, "Duration", "from_millis", "cell.complete(Duration::from_millis(320), Ok(result));");
  ("src/history_cell/tests.rs", 1849, "Instant", "now", "start_time: Some(Instant::now()),");
  ("src/history_cell/tests.rs", 1856, "Duration", "from_millis", "cell.complete_call(&call_id, CommandOutput::default(), Duration::from_millis(1));");
  ("src/history_cell/tests.rs", 1876, "Instant", "now", "start_time: Some(Instant::now()),");
  ("src/history_cell/tests.rs", 1883, "Duration", "from_millis", "cell.complete_call(\"c1\", CommandOutput::default(), Duration::from_millis(1));");
  ("src/history_cell/tests.rs", 1896, "Duration", "from_millis", "cell.complete_call(\"c2\", CommandOutput::default(), Duration::from_millis(1));");
  ("src/history_cell/tests.rs", 1909, "Duration", "from_millis", "cell.complete_call(\"c3\", CommandOutput::default(), Duration::from_millis(1));");
  ("src/history_cell/tests.rs", 1941, "Instant", "now", "start_time: Some(Instant::now()),");
  ("src/history_cell/tests.rs", 1947, "Duration", "from_millis", "cell.complete_call(\"c1\", CommandOutput::default(), Duration::from_millis(1));");
  ("src/history_cell/tests.rs", 1965, "Instant", "now", "start_time: Some(Instant::now()),");
  ("src/history_cell/tests.rs", 1972, "Duration", "from_millis", "cell.complete_call(&call_id, CommandOutput::default(), Duration::from_millis(1));");
  ("src/history_cell/tests.rs", 1991, "Instant", "now", "start_time: Some(Instant::now()),");
  ("src/history_cell/tests.rs", 1997, "Duration", "from_millis", "cell.complete_call(&call_id, CommandOutput::default(), Duration::from_millis(1));");
  ("src/history_cell/tests.rs", 2015, "Instant", "now", "start_time: Some(Instant::now()),");
  ("src/history_cell/tests.rs", 2021, "Duration", "from_millis", "cell.complete_call(&call_id, CommandOutput::default(), Duration::from_millis(1));");
  ("src/history_cell/tests.rs", 2038, "Instant", "now", "start_time: Some(Instant::now()),");
  ("src/history_cell/tests.rs", 2044, "Duration", "from_millis", "cell.complete_call(&call_id, CommandOutput::default(), Duration::from_millis(1));");
  ("src/history_cell/tests.rs", 2062, "Instant", "now", "start_time: Some(Instant::now()),");
  ("src/history_cell/tests.rs", 2068, "Duration", "from_millis", "cell.complete_call(&call_id, CommandOutput::default(), Duration::from_millis(1));");
  ("src/history_cell/tests.rs", 2086, "Instant", "now", "start_time: Some(Instant::now()),");
  ("src/history_cell/tests.rs", 2092, "Duration", "from_millis", "cell.complete_call(&call_id, CommandOutput::default(), Duration::from_millis(1));");
  ("src/history_cell/tests.rs", 2110, "Instant", "now", "start_time: Some(Instant::now()),");
  ("src/history_cell/tests.rs", 2123, "Duration", "from_millis", "Duration::from_millis(1),");
  ("src/history_cell/tests.rs", 2156, "Instant", "now", "start_time: Some(Instant::now()),");
  ("src/history_cell/tests.rs", 2167, "Duration", "from_millis", "Duration::from_millis(5),");
  ("src/ide_context/ipc.rs", 19, "Duration", "from_secs", "const IDE_CONTEXT_REQUEST_TIMEOUT: Duration = Duration::from_secs(5);");
  ("src/ide_context/ipc.rs", 146, "Instant", "now", "let deadline = Instant::now() + IDE_CONTEXT_REQUEST_TIMEOUT;");
  ("src/ide_context/ipc.rs", 209, "Instant", "now", "let deadline = Instant::now() + timeout;");
  ("src/ide_context/ipc.rs", 235, "Instant", "now", "Err(err) if Instant::now() >= deadline => {");
  ("src/ide_context/ipc.rs", 441, "Instant", "now", ".checked_duration_since(Instant::now())");
  ("src/ide_context/ipc.rs", 814, "Instant", "now", "if Instant::now() >= deadline {");
  ("src/ide_context/ipc.rs", 880, "Instant", "now", "Instant::now() + Duration::from_secs(1)");
  ("src/ide_context/ipc.rs", 880, "Duration", "from_secs", "Instant::now() + Duration::from_secs(1)");
  ("src/ide_context/ipc.rs", 1094, "Instant", "now", "Instant::now(),");
  ("src/ide_context/ipc.rs", 1137, "Instant", "now", "UnixDeadlineStream::new(client, Instant::now() + Duration::from_millis(50));");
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

(* Negative probes for the round eighty-four
   production fixes.  Upstream
   bottom_pane/chat_composer/reconnect.rs line 147:
   handle_draft_handoff_key confirms only when
   !draft.textarea.text().trim().is_empty() (Rust
   str::trim, Unicode White_Space) or attachments are
   present; the replica used OCaml String.trim (ASCII
   only), so an NBSP/ideographic-space-only draft
   confirmed a handoff submit.  Upstream
   chatwidget/realtime_split_flap.rs lines 152-166:
   animate_lines treats a line as blank when every
   span content trims empty (same Unicode trim), for
   both the final-line search and the skip; the
   replica used String.trim, so a Unicode-whitespace-
   only line was animated as content and counted as
   the final line.  Both now use
   Codex_markdown_table_render.trim_whitespace. *)
let unicode_trim_fixes_pin =
  let nbsp = "\xc2\xa0" and ideo = "\xe3\x80\x80" in
  let module C =
    Codex_composer_reconnect_mentions_surface
  in
  let key text attachments_empty : C.handoff_key =
    { C.kind_press_or_repeat = true;
      C.kind_press = true;
      C.is_enter_no_modifiers = false;
      C.wants_vim_search = false;
      C.vim_operator_pending = false;
      C.edit_history_handled = false;
      C.paste_tab_handled = false;
      C.submit_pressed = true;
      C.queue_pressed = false;
      C.history_search_active = false;
      C.is_bang_shell = false;
      C.pending_image_guarded = false;
      C.text = text;
      C.attachments_empty = attachments_empty;
      C.slash_enabled = false }
  in
  fst
    (C.handle_draft_handoff_key (key nbsp true)
       ~allow_submit:true ~append_separator:false)
  = false
  && fst
       (C.handle_draft_handoff_key (key ideo true)
          ~allow_submit:true ~append_separator:false)
     = false
  && fst
       (C.handle_draft_handoff_key
          (key (nbsp ^ "x" ^ ideo) true)
          ~allow_submit:true ~append_separator:false)
     = true
  && fst
       (C.handle_draft_handoff_key (key nbsp false)
          ~allow_submit:true ~append_separator:false)
     = true
  &&
  let module R = Codex_realtime_exec_mentions_surface in
  let cell : R.split_flap_transcript_cell =
    { R.role = "user";
      R.target = "";
      R.visible_target = "";
      R.flap_sample = [ 65; 66 ];
      R.tile_arrivals_ms = [ 0 ];
      R.started_at_ms = 0;
      R.phase_started_at_ms = 0;
      R.motion_mode = R.Animated }
  in
  fst (R.animate_lines cell [ nbsp; ideo ] 10 0)
  = [ [ { R.text = nbsp; R.fg = "gray" } ];
      [ { R.text = ideo; R.fg = "gray" } ] ]
  && (match
        fst (R.animate_lines cell [ nbsp ^ "a" ] 2 0)
      with
      | [ spans ] -> List.length spans = 3
      | _ -> false)

let time_sparkle_ide_context_pin =
  List.length embodied_entries = 700
  && count_kind "Duration" = 369
  && count_kind "Instant" = 331
  && count_kind "SystemTime" = 0
  && List.length distinct_files = 122
  && count_head "Instant" "now" = 331
  && count_head "Duration" "from_secs" = 179
  && count_head "Duration" "from_millis" = 133
  && count_head "Duration" "ZERO" = 50
  && (match embodied_entries with
      | (path, line, kind, head, _) :: _ ->
          path
          = "src/bottom_pane/chat_composer/sparkle_tests.rs"
          && line = 639 && kind = "Instant"
          && head = "now"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, kind, head, _ ->
          path = "src/ide_context/ipc.rs" && line = 1137
          && kind = "Instant" && head = "now"
      | exception _ -> false)
  && unicode_trim_fixes_pin
