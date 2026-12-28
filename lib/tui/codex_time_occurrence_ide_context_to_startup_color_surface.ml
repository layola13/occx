(* Time occurrence semantics surface: third embodied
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
   This chunk embodies occurrences 1,401..2,100
   (src/ide_context/ipc.rs:1137 Duration::from_millis
   .. tests/suite/startup_color_replay_tests.rs:171
   Instant::now; Duration 445, Instant 245,
   SystemTime 10; most frequent Instant::now 244,
   Duration::from_millis 230, Duration::from_secs
   158, Duration::ZERO 33) across 126 files, each
   entry carrying source, line, kind, head and
   trimmed source line, with the head ledger in
   codex_time_occurrence_census_registry.  Embodied
   2,100, residual 60 of 2,160; next occurrence
   tests/suite/startup_color_replay_tests.rs:191
   Duration::from_millis.  No cross-track sums; this
   ledger counts time branch occurrences only and
   says nothing about correctness, which the
   differential re-scan verifies.  ococ overlap
   registered only; no replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/ide_context/ipc.rs", 1137, "Duration", "from_millis", "UnixDeadlineStream::new(client, Instant::now() + Duration::from_millis(50));");
  ("src/ide_context/ipc.rs", 1138, "Instant", "now", "let start = Instant::now();");
  ("src/ide_context/ipc.rs", 1145, "Duration", "from_secs", "assert!(start.elapsed() < Duration::from_secs(2));");
  ("src/ide_context/windows_pipe.rs", 322, "Instant", "now", "let now = Instant::now();");
  ("src/ide_context/windows_pipe_tests.rs", 94, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 5);");
  ("src/ide_context/windows_pipe_tests.rs", 94, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 5);");
  ("src/keymap/chords.rs", 32, "Duration", "from_millis", "pub(crate) const CHORD_REVEAL_DELAY: Duration = Duration::from_millis(/*millis*/ 350);");
  ("src/keymap/chords.rs", 33, "Duration", "from_secs", "pub(crate) const KEY_CHORD_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 1);");
  ("src/keymap/chords.rs", 823, "Instant", "now", "started_at: Instant::now(),");
  ("src/keymap_setup/debug.rs", 24, "Duration", "from_secs", "const MISSING_KEY_HINT_DELAY: Duration = Duration::from_secs(3);");
  ("src/keymap_setup/debug.rs", 51, "Instant", "now", "opened_at: Instant::now(),");
  ("src/keymap_setup/debug.rs", 59, "Instant", "now", "self.lines_at(width, Instant::now())");
  ("src/keymap_setup/debug.rs", 138, "Instant", "now", "self.opened_at = Instant::now() - MISSING_KEY_HINT_DELAY;");
  ("src/keymap_setup/debug.rs", 198, "Instant", "now", ".and_then(|show_at| show_at.checked_duration_since(Instant::now()))");
  ("src/lib.rs", 314, "Duration", "from_millis", "const INTERACTIVE_OTEL_SHUTDOWN_TIMEOUT: Duration = Duration::from_millis(/*millis*/ 500);");
  ("src/lib.rs", 317, "Duration", "from_millis", "std::time::Duration::from_millis(50);");
  ("src/lib.rs", 2419, "Instant", "now", "let startup_prefetch_started_at = Instant::now();");
  ("src/lib_tests.rs", 1236, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 30), async {");
  ("src/lib_tests.rs", 1241, "Duration", "from_millis", "tokio::time::sleep(std::time::Duration::from_millis(/*millis*/ 10)).await;");
  ("src/managed_worktree_model_tests.rs", 56, "Duration", "from_secs", "let approvals = tokio::time::timeout(Duration::from_secs(/*secs*/ 30), async {");
  ("src/managed_worktree_model_tests.rs", 152, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 20), async {");
  ("src/managed_worktree_model_tests.rs", 166, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(/*millis*/ 20)).await;");
  ("src/managed_worktree_tools.rs", 227, "Duration", "from_secs", "|| operation.started.elapsed() < Duration::from_secs(3600)");
  ("src/managed_worktree_tools.rs", 244, "Instant", "now", "started: Instant::now(),");
  ("src/managed_worktree_tools_tests.rs", 120, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(20), async {");
  ("src/managed_worktree_tools_tests.rs", 211, "Duration", "from_secs", "let created = tokio::time::timeout(Duration::from_secs(20), async {");
  ("src/managed_worktree_tools_tests.rs", 223, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(20)).await;");
  ("src/managed_worktree_tools_tests.rs", 310, "Duration", "from_secs", "let result = tokio::time::timeout(Duration::from_secs(/*secs*/ 20), async {");
  ("src/managed_worktree_tools_tests.rs", 323, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(/*millis*/ 20)).await;");
  ("src/motion.rs", 44, "Duration", "from_millis", "pub(crate) const LOADING_FRAME_INTERVAL: Duration = Duration::from_millis(100);");
  ("src/motion.rs", 52, "Duration", "ZERO", "loading_glyph_with_delay(started_at, Duration::ZERO, mode, requester)");
  ("src/named_session_lookup_tests.rs", 361, "Duration", "seconds", "metadata.recency_at += chrono::Duration::seconds(index);");
  ("src/named_session_lookup_tests.rs", 362, "Duration", "seconds", "metadata.updated_at += chrono::Duration::seconds(index);");
  ("src/onboarding/auth/headless_chatgpt_login.rs", 101, "Duration", "from_millis", ".schedule_frame_in(std::time::Duration::from_millis(100));");
  ("src/onboarding/auth.rs", 490, "Instant", "now", "Instant::now(),");
  ("src/onboarding/auth.rs", 728, "Duration", "from_millis", ".schedule_frame_in(std::time::Duration::from_millis(100));");
  ("src/onboarding/bedrock.rs", 648, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 15),");
  ("src/oss_selection.rs", 385, "Duration", "from_secs", ".timeout(Duration::from_secs(2))");
  ("src/permission_discovery.rs", 159, "Duration", "from_secs", "let result = tokio::time::timeout(Duration::from_secs(10), request)");
  ("src/pets/ambient.rs", 39, "Duration", "from_secs", "const FAILED_LIFETIME: Duration = Duration::from_secs(60 * 60);");
  ("src/pets/ambient.rs", 40, "Duration", "from_secs", "const WAITING_LIFETIME: Duration = Duration::from_secs(24 * 60 * 60);");
  ("src/pets/ambient.rs", 41, "Duration", "from_secs", "const REVIEW_LIFETIME: Duration = Duration::from_secs(7 * 24 * 60 * 60);");
  ("src/pets/ambient.rs", 101, "Instant", "now", "updated_at: Instant::now(),");
  ("src/pets/ambient.rs", 178, "Instant", "now", "animation_started_at: Instant::now(),");
  ("src/pets/ambient.rs", 185, "Instant", "now", "self.animation_started_at = Instant::now();");
  ("src/pets/ambient.rs", 192, "Instant", "now", "self.animation_started_at = Instant::now();");
  ("src/pets/ambient.rs", 249, "Instant", "now", "let notification = self.visible_notification(Instant::now());");
  ("src/pets/ambient.rs", 306, "Instant", "now", ".visible_notification(Instant::now())");
  ("src/pets/ambient.rs", 461, "Duration", "from_nanos", "Duration::from_nanos(nanos.min(u128::from(u64::MAX)) as u64)");
  ("src/pets/ambient.rs", 497, "Instant", "now", "animation_started_at: Instant::now()");
  ("src/pets/ambient.rs", 498, "Duration", "from_millis", ".checked_sub(Duration::from_millis(/*millis*/ 15))");
  ("src/pets/ambient.rs", 510, "Duration", "from_millis", "duration: Duration::from_millis(/*millis*/ 10),");
  ("src/pets/ambient.rs", 514, "Duration", "from_millis", "duration: Duration::from_millis(/*millis*/ 10),");
  ("src/pets/ambient.rs", 541, "Duration", "from_secs", "let elapsed = Duration::from_secs(181);");
  ("src/pets/ambient.rs", 564, "Duration", "from_millis", "current_animation_frame(&animation, Duration::from_millis(/*millis*/ 15)),");
  ("src/pets/ambient.rs", 567, "Duration", "from_millis", "delay: Some(Duration::from_millis(/*millis*/ 5)),");
  ("src/pets/ambient.rs", 572, "Duration", "from_millis", "current_animation_frame(&animation, Duration::from_millis(/*millis*/ 10)),");
  ("src/pets/asset_pack.rs", 30, "Duration", "from_secs", "const PET_DOWNLOAD_TIMEOUT: Duration = Duration::from_secs(60);");
  ("src/pets/model.rs", 414, "Duration", "from_secs_f", "let duration = Duration::from_secs_f64(1.0 / fps);");
  ("src/pets/model.rs", 594, "Duration", "from_millis", "duration: Duration::from_millis(duration_ms),");
  ("src/pets/model.rs", 611, "Duration", "from_millis", "duration: Duration::from_millis(if column_index == frame_count - 1 {");
  ("src/reactive.rs", 23, "Duration", "from_secs", "const FRESH_FOR: Duration = Duration::from_secs(15);");
  ("src/reactive.rs", 142, "Duration", "from_secs", "let allowed = tokio::time::timeout(Duration::from_secs(2), validate());");
  ("src/reactive.rs", 157, "Duration", "from_secs", "_ = tokio::time::sleep(Duration::from_secs(1)) => false,");
  ("src/reactive.rs", 164, "Instant", "now", "error = monitor => publish(None, Some((Instant::now(), Err(error.to_owned())))),");
  ("src/reactive.rs", 190, "Instant", "now", "state.completed = Some((Instant::now(), result));");
  ("src/reactive_tests.rs", 50, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(1), send.closed())");
  ("src/reactive_tests.rs", 92, "Duration", "from_secs", "let timeout = Duration::from_secs(5);");
  ("src/recap/mod.rs", 131, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(300)).await;");
  ("src/recap/mod.rs", 139, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(3), check).await,");
  ("src/recap/mod.rs", 267, "Duration", "from_secs", ".show_footer_flash(hint.dim().into(), Duration::from_secs(5));");
  ("src/recap/player.rs", 128, "Instant", "now", "let mut next_update = Instant::now();");
  ("src/recap/player.rs", 130, "Instant", "now", "if Instant::now() >= next_update {");
  ("src/recap/player.rs", 132, "Instant", "now", "next_update = Instant::now() + Duration::from_secs(1);");
  ("src/recap/player.rs", 132, "Duration", "from_secs", "next_update = Instant::now() + Duration::from_secs(1);");
  ("src/recap/player.rs", 142, "Duration", "from_millis", "let samples = match tokio::time::timeout(Duration::from_millis(350), &mut score).await {");
  ("src/recap/player.rs", 159, "Instant", "now", "let mut start = Instant::now();");
  ("src/recap/player.rs", 160, "Duration", "from_millis", "let mut frames = tokio::time::interval(Duration::from_millis(100));");
  ("src/recap/player.rs", 178, "Instant", "now", "let waiting = Instant::now();");
  ("src/recap/player.rs", 229, "Instant", "now", "let mut start = Instant::now();");
  ("src/recap/player.rs", 247, "Instant", "now", "let waiting = Instant::now();");
  ("src/recap/player.rs", 249, "Duration", "from_millis", "_ = tokio::time::sleep(Duration::from_millis(15)) => {}");
  ("src/recap/player.rs", 269, "Instant", "now", "let finished = Instant::now();");
  ("src/recap/player.rs", 277, "Duration", "from_millis", "let mut frames = tokio::time::interval(Duration::from_millis(67));");
  ("src/recap/player.rs", 583, "Duration", "ZERO", "self.tui.schedule_screen_size_recheck(Duration::ZERO);");
  ("src/resume_picker/sources_tests.rs", 46, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(2), receiver.recv())");
  ("src/resume_picker/sources_tests.rs", 55, "Duration", "from_secs", "let request = tokio::time::timeout(std::time::Duration::from_secs(2), receiver.recv())");
  ("src/resume_picker.rs", 4320, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(10), commands.recv())");
  ("src/resume_picker.rs", 4607, "Duration", "from_secs", "let event = tokio::time::timeout(std::time::Duration::from_secs(10), bg_rx.recv())");
  ("src/resume_picker.rs", 4625, "Duration", "from_secs", "let event = tokio::time::timeout(std::time::Duration::from_secs(10), bg_rx.recv())");
  ("src/resume_picker.rs", 4926, "Duration", "seconds", "format_relative_time(reference, Some(reference - Duration::seconds(1))),");
  ("src/resume_picker.rs", 4939, "Duration", "minutes", "format_relative_time_long(reference, reference - Duration::minutes(20)),");
  ("src/resume_picker.rs", 4943, "Duration", "hours", "format_relative_time_long(reference, reference - Duration::hours(1)),");
  ("src/resume_picker.rs", 5254, "Duration", "minutes", "created_at: Some(now - Duration::minutes(16)),");
  ("src/resume_picker.rs", 5255, "Duration", "seconds", "updated_at: Some(now - Duration::seconds(42)),");
  ("src/resume_picker.rs", 5266, "Duration", "hours", "created_at: Some(now - Duration::hours(1)),");
  ("src/resume_picker.rs", 5267, "Duration", "minutes", "updated_at: Some(now - Duration::minutes(35)),");
  ("src/resume_picker.rs", 5278, "Duration", "hours", "created_at: Some(now - Duration::hours(2)),");
  ("src/resume_picker.rs", 5279, "Duration", "hours", "updated_at: Some(now - Duration::hours(2)),");
  ("src/resume_picker.rs", 7017, "Duration", "hours", "created_at: Some(now - Duration::hours(idx)),");
  ("src/resume_picker.rs", 7018, "Duration", "minutes", "updated_at: Some(now - Duration::minutes(idx * 5)),");
  ("src/resume_picker.rs", 7072, "Duration", "hours", "created_at: Some(now - Duration::hours(idx)),");
  ("src/resume_picker.rs", 7073, "Duration", "minutes", "updated_at: Some(now - Duration::minutes(idx * 5)),");
  ("src/resume_picker_transcript_preview_tests.rs", 398, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(10), async {");
  ("src/screen_reader.rs", 17, "Duration", "from_millis", "const DETECTION_TIMEOUT: Duration = Duration::from_millis(/*millis*/ 450);");
  ("src/screen_reader_tests.rs", 58, "Instant", "now", "let started = tokio::time::Instant::now();");
  ("src/screen_reader_tests.rs", 65, "Instant", "now", "assert_eq!(tokio::time::Instant::now() - started, DETECTION_TIMEOUT);");
  ("src/screen_reader_tests.rs", 148, "Instant", "now", "timer.pause_at(std::time::Instant::now());");
  ("src/security_setup.rs", 75, "Duration", "from_secs", "let result = tokio::time::timeout(Duration::from_secs(3), async {");
  ("src/session_archive_commands_tests.rs", 626, "Duration", "hours", "custom_metadata.recency_at += chrono::Duration::hours(/*hours*/ 1);");
  ("src/session_archive_commands_tests.rs", 627, "Duration", "hours", "custom_metadata.updated_at += chrono::Duration::hours(/*hours*/ 1);");
  ("src/session_lock/linux.rs", 121, "Duration", "from_secs", "match tokio::time::timeout(std::time::Duration::from_secs(3), setup).await {");
  ("src/session_lock.rs", 35, "Duration", "from_millis", "tokio::time::sleep(std::time::Duration::from_millis(250)).await;");
  ("src/session_logs/files.rs", 28, "Duration", "from_secs", "const HEARTBEAT: Duration = Duration::from_secs(3600);");
  ("src/session_logs/files.rs", 29, "Duration", "from_secs", "const RETENTION: Duration = Duration::from_secs(72 * 3600);");
  ("src/session_logs/files.rs", 118, "SystemTime", "now", "last_activity: SystemTime::now(),");
  ("src/session_logs/files.rs", 187, "SystemTime", "now", "let _ = cleanup(&dir, SystemTime::now());");
  ("src/session_logs/files.rs", 191, "SystemTime", "now", "Ok(line) => run.write(&dir, &line, SystemTime::now())?,");
  ("src/session_logs/files.rs", 192, "SystemTime", "now", "Err(mpsc::RecvTimeoutError::Timeout) => run.heartbeat(&dir, SystemTime::now())?,");
  ("src/session_logs/files.rs", 218, "Instant", "now", "let deadline = tokio::time::Instant::now() + Duration::from_secs(15);");
  ("src/session_logs/files.rs", 218, "Duration", "from_secs", "let deadline = tokio::time::Instant::now() + Duration::from_secs(15);");
  ("src/session_logs/files.rs", 227, "SystemTime", "now", "let now = SystemTime::now();");
  ("src/session_logs/files_tests.rs", 13, "SystemTime", "now", "let now = SystemTime::now();");
  ("src/session_logs/files_tests.rs", 43, "SystemTime", "now", "let now = SystemTime::now();");
  ("src/session_logs/files_tests.rs", 91, "SystemTime", "now", "run.write(&dir, line.as_bytes(), SystemTime::now())?;");
  ("src/session_logs/files_tests.rs", 92, "SystemTime", "now", "run.write(&dir, line.as_bytes(), SystemTime::now())?;");
  ("src/session_logs/files_tests.rs", 106, "SystemTime", "now", "stale.set_modified(SystemTime::now() - RETENTION - HEARTBEAT)?;");
  ("src/session_logs.rs", 89, "Duration", "from_millis", "let _ = self.finished.recv_timeout(Duration::from_millis(200));");
  ("src/shimmer.rs", 19, "Instant", "now", "let start = PROCESS_START.get_or_init(Instant::now);");
  ("src/sidebar_file/linux.rs", 29, "Duration", "from_secs", "pub(crate) const CHOOSER_TIMEOUT: Duration = Duration::from_secs(120);");
  ("src/sidebar_file/linux.rs", 224, "Duration", "from_secs", "let _ = tokio::time::timeout(Duration::from_secs(1), close).await;");
  ("src/sidebar_file/linux_tests.rs", 36, "Duration", "from_secs", "let _event = tokio::time::timeout(Duration::from_secs(2), changes.readable()).await??;");
  ("src/startup_draft.rs", 48, "Duration", "from_millis", "const STARTUP_PASTE_NEWLINE_TIMEOUT: Duration = Duration::from_millis(120);");
  ("src/startup_draft.rs", 477, "Instant", "from_std", ".map(Instant::from_std)");
  ("src/startup_draft.rs", 483, "Instant", "now", ".unwrap_or_else(Instant::now);");
  ("src/startup_draft_handoff.rs", 36, "Instant", "now", "let deadline = tokio::time::Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("src/startup_draft_handoff.rs", 36, "Duration", "from_secs", "let deadline = tokio::time::Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("src/startup_draft_handoff.rs", 44, "Instant", "now", "if tokio::time::Instant::now() >= deadline {");
  ("src/startup_draft_handoff.rs", 52, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(/*millis*/ 50)),");
  ("src/startup_draft_input.rs", 57, "Instant", "now", ".is_none_or(|deadline| Instant::now().into_std() <= deadline)");
  ("src/startup_draft_input.rs", 60, "Instant", "now", "self.pending_paste_newline = Some((Instant::now(), newlines));");
  ("src/startup_draft_input.rs", 123, "Instant", "now", ".has_startup_paste_window(Instant::now().into_std());");
  ("src/startup_draft_input.rs", 133, "Instant", "now", "self.pending_paste_newline = Some((Instant::now(), \"\\n\".to_string()));");
  ("src/startup_draft_submission_tests.rs", 108, "Duration", "from_millis", "tokio::time::advance(Duration::from_millis(80)).await;");
  ("src/startup_draft_submission_tests.rs", 114, "Duration", "from_millis", "tokio::time::advance(Duration::from_millis(50)).await;");
  ("src/startup_draft_tests.rs", 159, "Duration", "from_millis", "tokio::time::sleep(std::time::Duration::from_millis(/*millis*/ 70)).await;");
  ("src/startup_draft_tests.rs", 684, "Duration", "from_millis", "tokio::time::sleep(std::time::Duration::from_millis(/*millis*/ 10)).await;");
  ("src/startup_draft_tests.rs", 812, "Instant", "now", "pump.pending_paste_newline = Some((tokio::time::Instant::now(), \"\\n\".to_string()));");
  ("src/startup_draft_tests.rs", 899, "Instant", "now", "pump.pending_paste_newline = Some((tokio::time::Instant::now(), \"\\n\".to_string()));");
  ("src/startup_recovery_tests.rs", 84, "Duration", "from_millis", "tokio::time::advance(std::time::Duration::from_millis(100)).await;");
  ("src/status_indicator_widget/effects_tests.rs", 45, "Instant", "now", "let start = Instant::now() - Duration::from_secs(/*secs*/ 1);");
  ("src/status_indicator_widget/effects_tests.rs", 45, "Duration", "from_secs", "let start = Instant::now() - Duration::from_secs(/*secs*/ 1);");
  ("src/status_indicator_widget/effects_tests.rs", 62, "Duration", "from_millis", "row.prepare_frame(start + Duration::from_millis(ms));");
  ("src/status_indicator_widget/effects_tests.rs", 105, "Instant", "now", "let start = Instant::now() + Duration::from_secs(/*secs*/ 3600);");
  ("src/status_indicator_widget/effects_tests.rs", 105, "Duration", "from_secs", "let start = Instant::now() + Duration::from_secs(/*secs*/ 3600);");
  ("src/status_indicator_widget/timer.rs", 20, "Duration", "ZERO", "elapsed_running: Duration::ZERO,");
  ("src/status_indicator_widget/timer.rs", 21, "Instant", "now", "last_resume_at: Instant::now(),");
  ("src/status_indicator_widget/timer.rs", 41, "Duration", "from_nanos", "let fraction = Duration::from_nanos(u64::from(elapsed.subsec_nanos()));");
  ("src/status_indicator_widget/timer.rs", 42, "Duration", "from_secs", "Some(Duration::from_secs(1) - fraction)");
  ("src/status_indicator_widget/timer.rs", 47, "Instant", "now", "self.last_resume_at = Instant::now();");
  ("src/status_indicator_widget/timer.rs", 69, "Duration", "ZERO", "Duration::ZERO");
  ("src/status_indicator_widget/timer_tests.rs", 7, "Duration", "from_millis", "timer.pause_at(timer.last_resume_at + Duration::from_millis(250));");
  ("src/status_indicator_widget/timer_tests.rs", 8, "Duration", "from_secs", "let now = timer.last_resume_at + Duration::from_secs(10);");
  ("src/status_indicator_widget/timer_tests.rs", 11, "Duration", "from_millis", "timer.display_started_at = Some(now - Duration::from_millis(800));");
  ("src/status_indicator_widget/timer_tests.rs", 12, "Duration", "from_millis", "assert_eq!(timer.next_tick_delay(now), Some(Duration::from_millis(200)));");
  ("src/status_indicator_widget/timer_tests.rs", 16, "Duration", "from_millis", "assert_eq!(timer.next_tick_delay(now), Some(Duration::from_millis(750)));");
  ("src/status_indicator_widget/timer_tests.rs", 21, "Instant", "now", "let baseline = Instant::now();");
  ("src/status_indicator_widget/timer_tests.rs", 26, "Duration", "from_secs", "timer.pause_at(baseline + Duration::from_secs(5));");
  ("src/status_indicator_widget/timer_tests.rs", 27, "Duration", "from_secs", "timer.pause_at(baseline + Duration::from_secs(8));");
  ("src/status_indicator_widget/timer_tests.rs", 29, "Duration", "from_secs", "timer.elapsed_at(baseline + Duration::from_secs(10)),");
  ("src/status_indicator_widget/timer_tests.rs", 30, "Duration", "from_secs", "Duration::from_secs(5)");
  ("src/status_indicator_widget/timer_tests.rs", 32, "Duration", "from_secs", "timer.resume_at(baseline + Duration::from_secs(10));");
  ("src/status_indicator_widget/timer_tests.rs", 33, "Duration", "from_secs", "timer.resume_at(baseline + Duration::from_secs(12));");
  ("src/status_indicator_widget/timer_tests.rs", 35, "Duration", "from_secs", "timer.elapsed_at(baseline + Duration::from_secs(13)),");
  ("src/status_indicator_widget/timer_tests.rs", 36, "Duration", "from_secs", "Duration::from_secs(8)");
  ("src/status_indicator_widget/timer_tests.rs", 38, "Duration", "from_secs", "timer.reset(Duration::from_secs(24));");
  ("src/status_indicator_widget/timer_tests.rs", 41, "Duration", "from_secs", "Duration::from_secs(24)");
  ("src/status_indicator_widget/timer_tests.rs", 44, "Duration", "ZERO", "timer.reset(Duration::ZERO);");
  ("src/status_indicator_widget/timer_tests.rs", 46, "Duration", "from_secs", "timer.elapsed_at(timer.last_resume_at + Duration::from_secs(/*secs*/ 120)),");
  ("src/status_indicator_widget/timer_tests.rs", 47, "Duration", "ZERO", "Duration::ZERO");
  ("src/status_indicator_widget.rs", 52, "Duration", "from_millis", "const HEADING_INTERVAL: Duration = Duration::from_millis(/*millis*/ 3500);");
  ("src/status_indicator_widget.rs", 116, "Instant", "now", "header_started_at: Instant::now(),");
  ("src/status_indicator_widget.rs", 165, "Duration", "from_nanos", "sample.next_sample = Some(now + HEADING_INTERVAL - Duration::from_nanos(late));");
  ("src/status_indicator_widget.rs", 192, "Instant", "now", "self.header_started_at = Instant::now();");
  ("src/status_indicator_widget.rs", 314, "Instant", "now", "let now = row.prepared_at.unwrap_or_else(Instant::now);");
  ("src/status_indicator_widget.rs", 422, "Duration", "from_millis", "Some(Duration::from_millis(32))");
  ("src/status_indicator_widget.rs", 424, "Instant", "now", "self.timer.next_tick_delay(Instant::now())");
  ("src/status_indicator_widget.rs", 453, "Instant", "now", "let previous = Instant::now() - Duration::from_secs(/*secs*/ 1);");
  ("src/status_indicator_widget.rs", 453, "Duration", "from_secs", "let previous = Instant::now() - Duration::from_secs(/*secs*/ 1);");
  ("src/status_indicator_widget.rs", 488, "Instant", "now", "let after = Instant::now();");
  ("src/status_indicator_widget.rs", 494, "Duration", "from_millis", "let interval = Duration::from_millis(expected_ms);");
  ("src/status_indicator_widget.rs", 613, "Duration", "from_secs", "timer.pause_at(timer.last_resume_at + Duration::from_secs(1));");
  ("src/statusline_provider/discovery.rs", 20, "Duration", "from_secs", "const INVENTORY_HEAD_START: Duration = Duration::from_secs(2);");
  ("src/statusline_provider/discovery.rs", 37, "Instant", "now", "let start = Instant::now();");
  ("src/statusline_provider/discovery_tests.rs", 126, "Duration", "from_millis", "tokio::time::advance(Duration::from_millis(1500)).await;");
  ("src/statusline_provider/discovery_tests.rs", 151, "Instant", "now", "let start = Instant::now();");
  ("src/statusline_provider/discovery_tests.rs", 157, "Instant", "now", "assert_eq!(Instant::now() - start, INVENTORY_HEAD_START);");
  ("src/statusline_provider/discovery_tests.rs", 172, "Instant", "now", "assert_eq!(Instant::now() - start, INVENTORY_HEAD_START);");
  ("src/statusline_provider/discovery_tests.rs", 190, "Instant", "now", "let start = Instant::now();");
  ("src/statusline_provider/discovery_tests.rs", 219, "Instant", "now", "assert_eq!(Instant::now() - start, LOOKUP_TIMEOUT);");
  ("src/statusline_provider/discovery_tests.rs", 225, "Instant", "now", "let start = Instant::now();");
  ("src/statusline_provider/discovery_tests.rs", 228, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(1)).await;");
  ("src/statusline_provider/discovery_tests.rs", 229, "Instant", "now", "let selected_start = Instant::now();");
  ("src/statusline_provider/discovery_tests.rs", 246, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(2)).await;");
  ("src/statusline_provider/discovery_tests.rs", 254, "Instant", "now", "assert_eq!(Instant::now() - start, LOOKUP_TIMEOUT);");
  ("src/statusline_provider/discovery_tests.rs", 256, "Instant", "now", "assert_eq!(Instant::now() - selected_start, LOOKUP_TIMEOUT);");
  ("src/statusline_provider/discovery_tests.rs", 283, "Instant", "now", "let start = Instant::now();");
  ("src/statusline_provider/discovery_tests.rs", 291, "Instant", "now", "assert_eq!(Instant::now(), start);");
  ("src/statusline_provider.rs", 28, "Duration", "from_secs", "pub(crate) const LOOKUP_TIMEOUT: Duration = Duration::from_secs(5);");
  ("src/statusline_provider.rs", 117, "Instant", "now", "if Instant::now() >= deadline {");
  ("src/statusline_provider_tests.rs", 129, "Instant", "now", "Instant::now() + LOOKUP_TIMEOUT,");
  ("src/statusline_provider_tests.rs", 187, "Instant", "now", "Instant::now() + LOOKUP_TIMEOUT,");
  ("src/statusline_provider_tests.rs", 263, "Instant", "now", "Instant::now() + LOOKUP_TIMEOUT,");
  ("src/streaming/chunking.rs", 90, "Duration", "from_millis", "const ENTER_OLDEST_AGE: Duration = Duration::from_millis(120);");
  ("src/streaming/chunking.rs", 100, "Duration", "from_millis", "const EXIT_OLDEST_AGE: Duration = Duration::from_millis(40);");
  ("src/streaming/chunking.rs", 103, "Duration", "from_millis", "const EXIT_HOLD: Duration = Duration::from_millis(250);");
  ("src/streaming/chunking.rs", 108, "Duration", "from_millis", "const REENTER_CATCH_UP_HOLD: Duration = Duration::from_millis(250);");
  ("src/streaming/chunking.rs", 116, "Duration", "from_millis", "const SEVERE_OLDEST_AGE: Duration = Duration::from_millis(300);");
  ("src/streaming/chunking.rs", 304, "Duration", "from_millis", "oldest_age: Some(Duration::from_millis(oldest_age_ms)),");
  ("src/streaming/chunking.rs", 311, "Instant", "now", "let now = Instant::now();");
  ("src/streaming/chunking.rs", 322, "Instant", "now", "let now = Instant::now();");
  ("src/streaming/chunking.rs", 333, "Instant", "now", "let now = Instant::now();");
  ("src/streaming/chunking.rs", 344, "Instant", "now", "let now = Instant::now();");
  ("src/streaming/chunking.rs", 349, "Duration", "from_millis", "now + Duration::from_millis(5),");
  ("src/streaming/chunking.rs", 358, "Instant", "now", "let now = Instant::now();");
  ("src/streaming/chunking.rs", 367, "Instant", "now", "let t0 = Instant::now();");
  ("src/streaming/chunking.rs", 374, "Duration", "from_millis", "t0 + Duration::from_millis(200),");
  ("src/streaming/chunking.rs", 380, "Duration", "from_millis", "t0 + Duration::from_millis(460),");
  ("src/streaming/chunking.rs", 389, "Instant", "now", "let now = Instant::now();");
  ("src/streaming/chunking.rs", 398, "Duration", "from_millis", "now + Duration::from_millis(20),");
  ("src/streaming/chunking.rs", 407, "Instant", "now", "let t0 = Instant::now();");
  ("src/streaming/chunking.rs", 417, "Duration", "from_millis", "t0 + Duration::from_millis(20),");
  ("src/streaming/chunking.rs", 423, "Duration", "from_millis", "t0 + Duration::from_millis(120),");
  ("src/streaming/chunking.rs", 430, "Duration", "from_millis", "t0 + Duration::from_millis(320),");
  ("src/streaming/chunking.rs", 439, "Instant", "now", "let t0 = Instant::now();");
  ("src/streaming/chunking.rs", 447, "Duration", "from_millis", "t0 + Duration::from_millis(20),");
  ("src/streaming/chunking.rs", 452, "Duration", "from_millis", "t0 + Duration::from_millis(120),");
  ("src/streaming/controller.rs", 522, "Instant", "now", "let scan_start = Instant::now();");
  ("src/streaming/controller.rs", 569, "Instant", "now", "let render_start = Instant::now();");
  ("src/streaming/mod.rs", 100, "Instant", "now", "let now = Instant::now();");
  ("src/streaming/table_holdback.rs", 124, "Instant", "now", "let scan_start = Instant::now();");
  ("src/summary_shimmer.rs", 22, "Duration", "from_millis", "const START_DELAY: Duration = Duration::from_millis(/*millis*/ 600);");
  ("src/summary_shimmer_tests.rs", 37, "Duration", "ZERO", "let initial = summary_shimmer(text, Duration::ZERO, MotionMode::Animated);");
  ("src/summary_shimmer_tests.rs", 46, "Duration", "from_millis", "Duration::from_millis(/*millis*/ 1100),");
  ("src/summary_shimmer_tests.rs", 87, "Duration", "from_millis", "summary_shimmer(text, Duration::from_millis(ms), MotionMode::Animated);");
  ("src/summary_shimmer_tests.rs", 101, "Duration", "from_millis", "Duration::from_millis(ms),");
  ("src/summary_shimmer_tests.rs", 127, "Duration", "from_millis", "summary_shimmer(\"Working\", Duration::from_millis(ms), MotionMode::Animated);");
  ("src/summary_shimmer_tests.rs", 141, "Duration", "from_millis", "Duration::from_millis(/*millis*/ 1100),");
  ("src/summary_shimmer_tests.rs", 167, "Duration", "ZERO", "|| summary_shimmer(text, Duration::ZERO, MotionMode::Animated),");
  ("src/summary_shimmer_tests.rs", 177, "Duration", "from_secs", "summary_shimmer(text, Duration::from_secs(/*secs*/ 1), MotionMode::Reduced),");
  ("src/system_motion.rs", 53, "Duration", "from_millis", "tokio::time::timeout(std::time::Duration::from_millis(/*millis*/ 250), async {");
  ("src/system_sleep/linux.rs", 20, "Duration", "from_secs", "const CLEANUP_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 1);");
  ("src/system_sleep/linux.rs", 21, "Duration", "from_secs", "const INITIAL_RETRY: Duration = Duration::from_secs(/*secs*/ 1);");
  ("src/system_sleep/linux.rs", 22, "Duration", "from_secs", "const MAX_RETRY: Duration = Duration::from_secs(/*secs*/ 30);");
  ("src/system_sleep/linux.rs", 79, "Duration", "from_millis", "Duration::from_millis(/*millis*/ 250),");
  ("src/system_sleep/linux.rs", 91, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 3), call)");
  ("src/system_sleep/linux_tests.rs", 169, "Duration", "from_secs", "advance(Duration::from_secs(/*secs*/ 3)).await;");
  ("src/system_sleep/macos.rs", 72, "Instant", "now", "let now = Instant::now();");
  ("src/system_sleep/macos.rs", 76, "Duration", "from_nanos", "now.checked_sub(Duration::from_nanos(nanos.try_into().ok()?))");
  ("src/system_sleep/macos.rs", 82, "Instant", "now", "let received = Instant::now();");
  ("src/system_sleep/macos_tests.rs", 15, "Duration", "from_secs", "let previous = start - Duration::from_secs(/*secs*/ 1);");
  ("src/system_sleep/macos_tests.rs", 39, "Duration", "from_secs", "let stale = next - Duration::from_secs(/*secs*/ 1);");
  ("src/system_sleep.rs", 58, "Instant", "now", "let start = Instant::now();");
  ("src/system_sleep.rs", 81, "Instant", "now", "state.first.get_or_insert_with(Instant::now);");
  ("src/task_mentions.rs", 32, "Duration", "from_millis", "const SEARCH_DEBOUNCE: Duration = Duration::from_millis(/*millis*/ 100);");
  ("src/task_mentions.rs", 33, "Duration", "from_secs", "const SEARCH_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 10);");
  ("src/temporary_structured_request.rs", 30, "Duration", "from_secs", "const STRUCTURED_TURN_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 30);");
  ("src/temporary_structured_request_tests.rs", 142, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), async {");
  ("src/terminal_capabilities/keyboard_modes.rs", 151, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 1),");
  ("src/terminal_capabilities/keyboard_modes.rs", 160, "Instant", "now", "let deadline = std::time::Instant::now() + timeout;");
  ("src/terminal_capabilities/keyboard_modes.rs", 169, "Instant", "now", "while std::time::Instant::now() < deadline {");
  ("src/terminal_capabilities/keyboard_modes.rs", 173, "Duration", "from_millis", "std::thread::sleep(std::time::Duration::from_millis(/*millis*/ 10))");
  ("src/terminal_capabilities/keyboard_modes.rs", 189, "Instant", "now", "receiver.recv_timeout(deadline.saturating_duration_since(std::time::Instant::now()))");
  ("src/terminal_capabilities/terminal_probe/windows.rs", 104, "Instant", "now", "let deadline = Instant::now() + timeout;");
  ("src/terminal_capabilities/terminal_probe/windows.rs", 119, "Instant", "now", "let remaining = deadline.saturating_duration_since(Instant::now());");
  ("src/terminal_capabilities/terminal_probe/windows.rs", 152, "Instant", "now", "let remaining = deadline.saturating_duration_since(Instant::now());");
  ("src/terminal_capabilities/terminal_probe/windows.rs", 153, "Duration", "from_millis", "std::thread::sleep(remaining.min(Duration::from_millis(/*millis*/ 5)));");
  ("src/terminal_capabilities/terminal_probe.rs", 28, "Duration", "from_millis", "pub(crate) const DEFAULT_TIMEOUT: Duration = Duration::from_millis(/*millis*/ 250);");
  ("src/terminal_capabilities/terminal_probe.rs", 204, "Instant", "now", "if buffer.len() >= max_bytes || Instant::now() >= deadline {");
  ("src/terminal_capabilities/terminal_probe.rs", 209, "Duration", "ZERO", "if !self.poll_readable(Duration::ZERO)? {");
  ("src/terminal_capabilities/terminal_probe.rs", 245, "Instant", "now", "let deadline = Instant::now() + timeout;");
  ("src/terminal_capabilities/terminal_probe.rs", 248, "Instant", "now", ".saturating_duration_since(Instant::now())");
  ("src/terminal_capabilities/terminal_probe.rs", 264, "Instant", "now", "if Instant::now() >= deadline {");
  ("src/terminal_capabilities/terminal_probe.rs", 322, "Duration", "from_secs", "read_until(&mut tty, Duration::from_secs(/*secs*/ 2), |buffer| {");
  ("src/terminal_capabilities/terminal_probe.rs", 370, "Instant", "now", "let color_reply_deadline = Instant::now() + Duration::from_secs(/*secs*/ 2);");
  ("src/terminal_capabilities/terminal_probe.rs", 370, "Duration", "from_secs", "let color_reply_deadline = Instant::now() + Duration::from_secs(/*secs*/ 2);");
  ("src/terminal_capabilities/terminal_probe.rs", 391, "Instant", "now", "color_reply_deadline.saturating_duration_since(Instant::now()),");
  ("src/terminal_capabilities/terminal_probe.rs", 413, "Instant", "now", "let deadline = Instant::now() + timeout;");
  ("src/terminal_capabilities/terminal_probe.rs", 420, "Instant", "now", "let now = Instant::now();");
  ("src/terminal_capabilities/terminal_probe.rs", 438, "Instant", "now", "let deadline = Instant::now() + timeout;");
  ("src/terminal_capabilities/terminal_probe.rs", 457, "Instant", "now", "let now = Instant::now();");
  ("src/terminal_capabilities/terminal_probe.rs", 678, "Instant", "now", "tty.read_available(&mut buffer, Instant::now(), MAX_TERMINAL_PROBE_BYTES)");
  ("src/terminal_capabilities/terminal_probe.rs", 703, "Instant", "now", "Instant::now() + Duration::from_secs(/*secs*/ 1),");
  ("src/terminal_capabilities/terminal_probe.rs", 703, "Duration", "from_secs", "Instant::now() + Duration::from_secs(/*secs*/ 1),");
  ("src/terminal_capabilities/terminal_probe.rs", 857, "Duration", "ZERO", "Duration::ZERO,");
  ("src/terminal_capabilities/terminal_probe.rs", 882, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 1),");
  ("src/terminal_capabilities/tmux.rs", 18, "Duration", "from_secs", "const PROBE_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 1);");
  ("src/terminal_capabilities/tmux.rs", 87, "Instant", "now", "let deadline = Instant::now() + Duration::from_millis(/*millis*/ 100);");
  ("src/terminal_capabilities/tmux.rs", 87, "Duration", "from_millis", "let deadline = Instant::now() + Duration::from_millis(/*millis*/ 100);");
  ("src/terminal_capabilities/tmux.rs", 107, "Instant", "now", "let deadline = Instant::now() + PROBE_TIMEOUT;");
  ("src/terminal_capabilities/tmux.rs", 125, "Instant", "now", ".recv_timeout(deadline.saturating_duration_since(Instant::now()))");
  ("src/terminal_capabilities/tmux_tests.rs", 15, "Instant", "now", "Instant::now() + Duration::from_secs(/*secs*/ 5)");
  ("src/terminal_capabilities/tmux_tests.rs", 15, "Duration", "from_secs", "Instant::now() + Duration::from_secs(/*secs*/ 5)");
  ("src/terminal_capabilities/tmux_tests.rs", 29, "Instant", "now", "let started = Instant::now();");
  ("src/terminal_capabilities/tmux_tests.rs", 34, "Instant", "now", "Instant::now() + Duration::from_secs(/*secs*/ 1)");
  ("src/terminal_capabilities/tmux_tests.rs", 34, "Duration", "from_secs", "Instant::now() + Duration::from_secs(/*secs*/ 1)");
  ("src/terminal_capabilities/tmux_tests.rs", 38, "Duration", "from_secs", "assert!(started.elapsed() < Duration::from_secs(/*secs*/ 3));");
  ("src/terminal_capabilities/tmux_tests.rs", 62, "Instant", "now", "let started = Instant::now();");
  ("src/terminal_capabilities/tmux_tests.rs", 66, "Instant", "now", "Instant::now() + Duration::from_secs(/*secs*/ 5),");
  ("src/terminal_capabilities/tmux_tests.rs", 66, "Duration", "from_secs", "Instant::now() + Duration::from_secs(/*secs*/ 5),");
  ("src/terminal_capabilities/tmux_tests.rs", 78, "Duration", "from_secs", "assert!(started.elapsed() < Duration::from_secs(/*secs*/ 2));");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 39, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 5),");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 49, "Duration", "from_secs", "read_windows_vscode_detection_with_timeout(|| None, Duration::from_secs(/*secs*/ 5)),");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 57, "Instant", "now", "let started = Instant::now();");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 64, "Duration", "from_millis", "Duration::from_millis(/*millis*/ 100),");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 70, "Duration", "from_secs", "assert!(started.elapsed() < Duration::from_secs(/*secs*/ 2));");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 73, "Duration", "from_secs", ".recv_timeout(Duration::from_secs(/*secs*/ 5))");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 82, "Instant", "now", "let started = Instant::now();");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 87, "Duration", "from_secs", ".recv_timeout(Duration::from_secs(/*secs*/ 5))");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 93, "Duration", "from_millis", "Duration::from_millis(/*millis*/ 100),");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 100, "Duration", "from_secs", "assert!(started.elapsed() < Duration::from_secs(/*secs*/ 2));");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 103, "Duration", "from_secs", ".recv_timeout(Duration::from_secs(/*secs*/ 5))");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 109, "Instant", "now", "let started = Instant::now();");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 123, "Duration", "from_secs", "started.elapsed() < Duration::from_secs(/*secs*/ 5),");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 126, "Duration", "from_millis", "std::thread::sleep(Duration::from_millis(/*millis*/ 10));");
  ("src/text_selection.rs", 51, "Duration", "from_millis", "pub(crate) const MULTI_CLICK_INTERVAL: Duration = Duration::from_millis(/*millis*/ 400);");
  ("src/text_selection.rs", 58, "Instant", "now", "let now = Instant::now();");
  ("src/thread_transcript/tools.rs", 184, "Duration", "from_millis", "duration: Duration::from_millis(duration_ms.unwrap_or_default().max(/*other*/ 0) as u64),");
  ("src/thread_transcript/tools.rs", 252, "Duration", "from_millis", "duration: Duration::from_millis(duration_ms.unwrap_or_default().max(/*other*/ 0) as u64),");
  ("src/thread_transcript/tools_tests.rs", 109, "Duration", "ZERO", "assert_eq!((command.exit_code, command.duration), (1, Duration::ZERO));");
  ("src/tool_output_tests.rs", 157, "Duration", "ZERO", "Duration::ZERO,");
  ("src/tool_output_tests.rs", 201, "Duration", "ZERO", "Duration::ZERO,");
  ("src/tooltips.rs", 262, "Duration", "from_millis", ".timeout(Duration::from_millis(2000))");
  ("src/transcript_image/background.rs", 31, "Duration", "from_secs", ".is_some_and(|t| t.elapsed() < Duration::from_secs(/*secs*/ 5))");
  ("src/transcript_image/background.rs", 42, "Instant", "now", "self.denied_at = Some(Instant::now());");
  ("src/transcript_reflow.rs", 18, "Duration", "from_millis", "pub(crate) const TRANSCRIPT_REFLOW_DEBOUNCE: Duration = Duration::from_millis(75);");
  ("src/transcript_reflow.rs", 96, "Instant", "now", "let now = Instant::now();");
  ("src/transcript_reflow.rs", 110, "Instant", "now", "self.pending_until = Some(Instant::now());");
  ("src/transcript_reflow.rs", 115, "Instant", "now", "self.pending_until = Some(Instant::now() - Duration::from_millis(1));");
  ("src/transcript_reflow.rs", 115, "Duration", "from_millis", "self.pending_until = Some(Instant::now() - Duration::from_millis(1));");
  ("src/transcript_reflow.rs", 223, "Duration", "from_millis", "std::thread::sleep(Duration::from_millis(1));");
  ("src/transcript_reflow.rs", 236, "Instant", "now", "let before_reschedule = Instant::now();");
  ("src/transcript_view/composer_gap.rs", 71, "Instant", "now", ".then(|| Instant::now() + Duration::from_secs(/*secs*/ 5)),");
  ("src/transcript_view/composer_gap.rs", 71, "Duration", "from_secs", ".then(|| Instant::now() + Duration::from_secs(/*secs*/ 5)),");
  ("src/transcript_view/composer_gap_tests.rs", 32, "Instant", "now", "let later = Instant::now() + Duration::from_secs(/*secs*/ 10);");
  ("src/transcript_view/composer_gap_tests.rs", 32, "Duration", "from_secs", "let later = Instant::now() + Duration::from_secs(/*secs*/ 10);");
  ("src/transcript_view/composer_gap_tests.rs", 49, "Instant", "now", "view.render_composer_gap(Some(area), /*hint*/ None, &mut buffer, Instant::now());");
  ("src/transcript_view/composer_gap_tests.rs", 97, "Instant", "now", "assert!(view.composer_gap_has_content(width, /*hint*/ None, Instant::now()));");
  ("src/transcript_view/composer_gap_tests.rs", 105, "Instant", "now", "Instant::now()");
  ("src/transcript_view/composer_gap_tests.rs", 128, "Instant", "now", "assert!(view.composer_gap_has_content(area.width, /*hint*/ None, Instant::now()));");
  ("src/transcript_view/composer_gap_tests.rs", 129, "Instant", "now", "view.render_composer_gap(Some(area), /*hint*/ None, &mut buffer, Instant::now());");
  ("src/transcript_view/composer_gap_tests.rs", 133, "Instant", "now", "view.render_composer_gap(Some(area), /*hint*/ None, &mut buffer, Instant::now());");
  ("src/transcript_view/composer_gap_tests.rs", 136, "Instant", "now", "view.copy_feedback.as_mut().unwrap().expires_at = Some(Instant::now());");
  ("src/transcript_view/composer_gap_tests.rs", 139, "Instant", "now", "view.render_composer_gap(Some(area), /*hint*/ None, &mut buffer, Instant::now()),");
  ("src/transcript_view/composer_gap_tests.rs", 145, "Instant", "now", "assert!(!view.composer_gap_has_content(area.width, /*hint*/ None, Instant::now()));");
  ("src/transcript_view/composer_gap_tests.rs", 164, "Instant", "now", "view.render_composer_gap(Some(area), Some(&tip), &mut buffer, Instant::now());");
  ("src/transcript_view/composer_gap_tests.rs", 207, "Instant", "now", "view.render_composer_gap(Some(area), Some(&tip), &mut buffer, Instant::now());");
  ("src/transcript_view/composer_gap_tests.rs", 212, "Instant", "now", "Instant::now(),");
  ("src/transcript_view/composer_gap_tests.rs", 228, "Instant", "now", "view.render_composer_gap(Some(area), Some(&tip), &mut buffer, Instant::now());");
  ("src/transcript_view/composer_gap_tests.rs", 229, "Instant", "now", "view.render_composer_gap(next_area, Some(&tip), &mut buffer, Instant::now());");
  ("src/transcript_view/composer_gap_tests.rs", 232, "Instant", "now", "view.render_composer_gap(Some(area), Some(&tip), &mut buffer, Instant::now());");
  ("src/transcript_view/composer_gap_tests.rs", 234, "Instant", "now", "view.render_composer_gap(Some(area), Some(&tip), &mut buffer, Instant::now());");
  ("src/transcript_view/composer_gap_tests.rs", 236, "Instant", "now", "view.copy_feedback.as_mut().unwrap().expires_at = Some(Instant::now());");
  ("src/transcript_view/composer_gap_tests.rs", 237, "Instant", "now", "view.render_composer_gap(Some(area), Some(&tip), &mut buffer, Instant::now());");
  ("src/transcript_view/copy_mode_tests.rs", 386, "Instant", "now", "std::time::Instant::now(),");
  ("src/transcript_view/copy_on_select_tests.rs", 159, "Instant", "now", "*at = Instant::now();");
  ("src/transcript_view/history_scroll.rs", 13, "Duration", "from_millis", "const REVEAL_DURATION: Duration = Duration::from_millis(240);");
  ("src/transcript_view/history_scroll.rs", 88, "Instant", "now", "started: Instant::now(),");
  ("src/transcript_view/input_tests.rs", 158, "Instant", "now", "view.last_click.as_mut().unwrap().0 = std::time::Instant::now();");
  ("src/transcript_view/input_tests.rs", 695, "Instant", "now", "*at = std::time::Instant::now();");
  ("src/transcript_view/layout_tests.rs", 233, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 10), async {");
  ("src/transcript_view/layout_tests.rs", 337, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), rx.recv())");
  ("src/transcript_view/layout_tests.rs", 632, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), rx.recv())");
  ("src/transcript_view/layout_tests.rs", 660, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), rx.recv())");
  ("src/transcript_view/layout_tests.rs", 751, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), rx.recv())");
  ("src/transcript_view/right_click_copy_tests.rs", 71, "Instant", "now", "Instant::now(),");
  ("src/transcript_view/selection_tests.rs", 381, "Instant", "now", "view.last_click.as_mut().expect(\"first mouse down\").0 = Instant::now();");
  ("src/transcript_view/selection_tests.rs", 401, "Instant", "now", "view.last_click = Some((Instant::now(), column, row, clicks - 1));");
  ("src/transcript_view_tests.rs", 323, "Duration", "ZERO", "std::time::Duration::ZERO,");
  ("src/transcript_view_tests.rs", 424, "Duration", "from_secs", "std::time::Duration::from_secs(/*secs*/ 1),");
  ("src/transcript_view_tests.rs", 667, "Duration", "from_millis", "tokio::time::advance(std::time::Duration::from_millis(/*millis*/ 120)).await;");
  ("src/transcript_view_tests.rs", 672, "Duration", "from_millis", "tokio::time::advance(std::time::Duration::from_millis(/*millis*/ 120)).await;");
  ("src/transcript_view_tests.rs", 1745, "Duration", "ZERO", "std::time::Duration::ZERO,");
  ("src/transcript_view_tests.rs", 1816, "Duration", "ZERO", "std::time::Duration::ZERO,");
  ("src/transcript_view_tests.rs", 1901, "Duration", "ZERO", "std::time::Duration::ZERO,");
  ("src/transcript_view_tests.rs", 1954, "Duration", "ZERO", "std::time::Duration::ZERO,");
  ("src/transcript_view_tests.rs", 2020, "Duration", "ZERO", "result.complete(std::time::Duration::ZERO, Err(\"Offline\".into()));");
  ("src/transcript_view_tests.rs", 2054, "Duration", "ZERO", "std::time::Duration::ZERO,");
  ("src/transcript_view_tests.rs", 2319, "Duration", "ZERO", "std::time::Duration::ZERO,");
  ("src/tui/event_stream.rs", 284, "Duration", "from_secs", "Some(mut palette) => palette.handoff(std::time::Duration::from_secs(/*secs*/ 2)),");
  ("src/tui/event_stream.rs", 1035, "Duration", "from_millis", "let next = timeout(Duration::from_millis(/*millis*/ 100), stream.next())");
  ("src/tui/event_stream.rs", 1130, "Duration", "from_millis", "let event = timeout(Duration::from_millis(100), task)");
  ("src/tui/event_stream.rs", 1153, "Duration", "from_millis", "let event = timeout(Duration::from_millis(100), task)");
  ("src/tui/frame_rate_limiter.rs", 13, "Duration", "from_nanos", "pub(super) const MIN_FRAME_INTERVAL: Duration = Duration::from_nanos(8_333_334);");
  ("src/tui/frame_rate_limiter.rs", 46, "Instant", "now", "let t0 = Instant::now();");
  ("src/tui/frame_rate_limiter.rs", 53, "Instant", "now", "let t0 = Instant::now();");
  ("src/tui/frame_rate_limiter.rs", 59, "Duration", "from_millis", "let too_soon = t0 + Duration::from_millis(1);");
  ("src/tui/frame_requester.rs", 25, "Instant", "now", "tokio::time::Instant::now().into_std()");
  ("src/tui/frame_requester.rs", 55, "Duration", "ZERO", "self.schedule_frame_in(Duration::ZERO);");
  ("src/tui/frame_requester.rs", 102, "Duration", "from_secs", "const ONE_YEAR: Duration = Duration::from_secs(60 * 60 * 24 * 365);");
  ("src/tui/frame_requester.rs", 171, "Duration", "from_millis", "time::advance(Duration::from_millis(1)).await;");
  ("src/tui/frame_requester.rs", 176, "Duration", "from_millis", ".timeout(Duration::from_millis(50))");
  ("src/tui/frame_requester.rs", 182, "Duration", "from_millis", "let second = draw_rx.recv().timeout(Duration::from_millis(20)).await;");
  ("src/tui/frame_requester.rs", 192, "Duration", "from_secs", "time::advance(Duration::from_secs(1)).await;");
  ("src/tui/frame_requester.rs", 193, "Duration", "from_millis", "requester.schedule_frame_in(Duration::from_millis(50));");
  ("src/tui/frame_requester.rs", 196, "Duration", "from_millis", "time::advance(Duration::from_millis(30)).await;");
  ("src/tui/frame_requester.rs", 197, "Duration", "from_millis", "let early = draw_rx.recv().timeout(Duration::from_millis(10)).await;");
  ("src/tui/frame_requester.rs", 201, "Duration", "from_millis", "time::advance(Duration::from_millis(25)).await;");
  ("src/tui/frame_requester.rs", 204, "Duration", "from_millis", ".timeout(Duration::from_millis(50))");
  ("src/tui/frame_requester.rs", 210, "Duration", "from_millis", "let second = draw_rx.recv().timeout(Duration::from_millis(20)).await;");
  ("src/tui/frame_requester.rs", 225, "Duration", "from_millis", "time::advance(Duration::from_millis(1)).await;");
  ("src/tui/frame_requester.rs", 230, "Duration", "from_millis", ".timeout(Duration::from_millis(50))");
  ("src/tui/frame_requester.rs", 236, "Duration", "from_millis", "requester.schedule_frame_in(Duration::from_millis(50));");
  ("src/tui/frame_requester.rs", 237, "Duration", "from_millis", "let early = draw_rx.recv().timeout(Duration::from_millis(20)).await;");
  ("src/tui/frame_requester.rs", 241, "Duration", "from_millis", ".timeout(Duration::from_millis(50))");
  ("src/tui/frame_requester.rs", 253, "Duration", "from_millis", "requester.schedule_frame_in(Duration::from_millis(100));");
  ("src/tui/frame_requester.rs", 256, "Duration", "from_millis", "time::advance(Duration::from_millis(1)).await;");
  ("src/tui/frame_requester.rs", 260, "Duration", "from_millis", ".timeout(Duration::from_millis(50))");
  ("src/tui/frame_requester.rs", 266, "Duration", "from_millis", "let second = draw_rx.recv().timeout(Duration::from_millis(120)).await;");
  ("src/tui/frame_requester.rs", 276, "Duration", "from_millis", "time::advance(Duration::from_millis(1)).await;");
  ("src/tui/frame_requester.rs", 279, "Duration", "from_millis", ".timeout(Duration::from_millis(50))");
  ("src/tui/frame_requester.rs", 285, "Duration", "from_millis", "time::advance(Duration::from_millis(1)).await;");
  ("src/tui/frame_requester.rs", 286, "Duration", "from_millis", "let early = draw_rx.recv().timeout(Duration::from_millis(1)).await;");
  ("src/tui/frame_requester.rs", 295, "Duration", "from_millis", ".timeout(Duration::from_millis(50))");
  ("src/tui/frame_requester.rs", 310, "Duration", "from_millis", ".timeout(Duration::from_millis(50))");
  ("src/tui/frame_requester.rs", 318, "Duration", "from_millis", ".timeout(Duration::from_millis(1))");
  ("src/tui/frame_requester.rs", 325, "Duration", "from_millis", ".timeout(Duration::from_millis(50))");
  ("src/tui/frame_requester.rs", 337, "Duration", "from_millis", "time::advance(Duration::from_millis(1)).await;");
  ("src/tui/frame_requester.rs", 340, "Duration", "from_millis", ".timeout(Duration::from_millis(50))");
  ("src/tui/frame_requester.rs", 345, "Duration", "from_millis", "requester.schedule_frame_in(Duration::from_millis(1));");
  ("src/tui/frame_requester.rs", 348, "Duration", "from_millis", "let too_early = draw_rx.recv().timeout(Duration::from_millis(1)).await;");
  ("src/tui/frame_requester.rs", 357, "Duration", "from_millis", ".timeout(Duration::from_millis(50))");
  ("src/tui/frame_requester.rs", 369, "Duration", "from_millis", "time::advance(Duration::from_millis(1)).await;");
  ("src/tui/frame_requester.rs", 372, "Duration", "from_millis", ".timeout(Duration::from_millis(50))");
  ("src/tui/frame_requester.rs", 377, "Duration", "from_millis", "requester.schedule_frame_in(Duration::from_millis(50));");
  ("src/tui/frame_requester.rs", 379, "Duration", "from_millis", "time::advance(Duration::from_millis(48)).await;");
  ("src/tui/frame_requester.rs", 380, "Duration", "from_millis", "let early = draw_rx.recv().timeout(Duration::from_millis(1)).await;");
  ("src/tui/frame_requester.rs", 383, "Duration", "from_millis", "time::advance(Duration::from_millis(2)).await;");
  ("src/tui/frame_requester.rs", 386, "Duration", "from_millis", ".timeout(Duration::from_millis(50))");
  ("src/tui/frame_requester.rs", 398, "Duration", "from_millis", "requester.schedule_frame_in(Duration::from_millis(100));");
  ("src/tui/frame_requester.rs", 399, "Duration", "from_millis", "requester.schedule_frame_in(Duration::from_millis(20));");
  ("src/tui/frame_requester.rs", 400, "Duration", "from_millis", "requester.schedule_frame_in(Duration::from_millis(120));");
  ("src/tui/frame_requester.rs", 403, "Duration", "from_millis", "time::advance(Duration::from_millis(9)).await;");
  ("src/tui/frame_requester.rs", 404, "Duration", "from_millis", "let early = draw_rx.recv().timeout(Duration::from_millis(10)).await;");
  ("src/tui/frame_requester.rs", 408, "Duration", "from_millis", "time::advance(Duration::from_millis(20)).await;");
  ("src/tui/frame_requester.rs", 411, "Duration", "from_millis", ".timeout(Duration::from_millis(50))");
  ("src/tui/frame_requester.rs", 417, "Duration", "from_millis", "let second = draw_rx.recv().timeout(Duration::from_millis(120)).await;");
  ("src/tui/input_boundary.rs", 43, "Duration", "from_millis", "Duration::from_millis(/*millis*/ 100)");
  ("src/tui/input_boundary.rs", 45, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 1)");
  ("src/tui/input_boundary.rs", 47, "Instant", "now", "let deadline = Instant::now() + budget;");
  ("src/tui/input_boundary.rs", 49, "Instant", "now", "let remaining = deadline.saturating_duration_since(Instant::now());");
  ("src/tui/input_boundary.rs", 57, "Duration", "from_millis", "if crossterm::event::poll(remaining.min(Duration::from_millis(/*millis*/ 10)))? {");
  ("src/tui/input_boundary.rs", 78, "Duration", "ZERO", "if crossterm::event::poll(Duration::ZERO)? {");
  ("src/tui/job_control.rs", 279, "Duration", "from_millis", "std::thread::park_timeout(std::time::Duration::from_millis(1));");
  ("src/tui/job_control.rs", 328, "Duration", "from_millis", "std::thread::sleep(std::time::Duration::from_millis(50));");
  ("src/tui/screen_size.rs", 28, "Instant", "now", "let now = Instant::now();");
  ("src/tui/screen_size.rs", 69, "Instant", "now", "self.screen_size.pending_recheck_at = Some(Instant::now() + delay);");
  ("src/tui/screen_size_tests.rs", 46, "Duration", "ZERO", "tui.schedule_screen_size_recheck(Duration::ZERO);");
  ("src/tui/screen_size_tests.rs", 77, "Duration", "from_secs", "tui.schedule_screen_size_recheck(Duration::from_secs(1));");
  ("src/tui/screen_size_tests.rs", 83, "Instant", "now", "tui.screen_size.pending_recheck_at = Some(std::time::Instant::now());");
  ("src/tui/size_monitor.rs", 21, "Duration", "from_millis", "const CHECK_INTERVAL: Duration = Duration::from_millis(500);");
  ("src/tui/size_monitor.rs", 24, "Duration", "from_secs", "const MOUSE_CHECK_INTERVAL: Duration = Duration::from_secs(2);");
  ("src/tui/size_monitor.rs", 49, "Instant", "now", "let mut last_mouse_check = Instant::now();");
  ("src/tui/size_monitor.rs", 54, "Instant", "now", "last_mouse_check = Instant::now();");
  ("src/tui/size_monitor_tests.rs", 67, "Duration", "from_secs", ".recv_timeout(Duration::from_secs(5))");
  ("src/tui/size_monitor_tests.rs", 87, "Duration", "from_secs", "timeout(Duration::from_secs(2), self.queries.recv())");
  ("src/tui/size_monitor_tests.rs", 115, "Duration", "from_millis", "timeout(Duration::from_millis(100), stream.next())");
  ("src/tui/size_monitor_tests.rs", 125, "Duration", "from_millis", "CHECK_INTERVAL + Duration::from_millis(50),");
  ("src/tui/size_monitor_tests.rs", 132, "Duration", "from_secs", "let event = timeout(Duration::from_secs(2), stream.next())");
  ("src/tui/size_monitor_tests.rs", 175, "Duration", "from_secs", "timeout(Duration::from_secs(2), harness.draws.recv())");
  ("src/tui/size_monitor_tests.rs", 241, "Duration", "from_millis", "timeout(Duration::from_millis(100), harness.queries.recv())");
  ("src/tui/size_monitor_tests.rs", 249, "Duration", "from_secs", "timeout(Duration::from_secs(2), harness.draws.recv())");
  ("src/tui/size_monitor_tests.rs", 269, "Duration", "from_secs", "timeout(Duration::from_secs(2), harness.queries.recv())");
  ("src/tui/windows_console.rs", 338, "Duration", "from_millis", "let budget = Duration::from_millis(/*millis*/ 10);");
  ("src/tui/windows_console.rs", 345, "Instant", "now", "let start = std::time::Instant::now();");
  ("src/tui/windows_console.rs", 346, "Duration", "ZERO", "if crossterm::event::poll(Duration::ZERO)?");
  ("src/tui/windows_console.rs", 347, "Duration", "ZERO", "|| !crossterm::event::prepare_windows_input_handoff(Duration::ZERO)?");
  ("src/tui/windows_console.rs", 354, "Duration", "from_secs", "if !crossterm::event::prepare_windows_input_handoff(Duration::from_secs(/*secs*/ 1))? {");
  ("src/tui/windows_console_tests.rs", 243, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(/*secs*/ 2), async {");
  ("src/tui/windows_console_tests.rs", 360, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 2),");
  ("src/tui/windows_key_sequence.rs", 35, "Duration", "from_millis", "const SEQUENCE_TIMEOUT: Duration = Duration::from_millis(/*millis*/ 50);");
  ("src/tui/windows_key_sequence_tests.rs", 60, "Duration", "from_millis", "tokio::time::advance(Duration::from_millis(/*millis*/ 5)).await;");
  ("src/tui/windows_key_sequence_tests.rs", 118, "Duration", "from_millis", "tokio::time::advance(Duration::from_millis(/*millis*/ 40)).await;");
  ("src/tui/windows_key_sequence_tests.rs", 124, "Instant", "now", "let start = tokio::time::Instant::now();");
  ("src/tui/windows_key_sequence_tests.rs", 126, "Duration", "from_millis", "assert_eq!(start.elapsed(), Duration::from_millis(/*millis*/ 10));");
  ("src/tui/windows_startup_handoff_tests.rs", 17, "Duration", "from_millis", "let settle = tokio::time::sleep(Duration::from_millis(millis));");
  ("src/tui/windows_startup_handoff_tests.rs", 48, "Duration", "from_secs", "let timeout = Duration::from_secs(/*secs*/ 1);");
  ("src/tui/windows_startup_handoff_tests.rs", 103, "Duration", "from_secs", "crossterm::event::prepare_windows_input_handoff(Duration::from_secs(/*secs*/ 1)).unwrap()");
  ("src/tui/windows_startup_handoff_tests.rs", 134, "Duration", "from_secs", "tokio::time::advance(Duration::from_secs(/*secs*/ 31)),");
  ("src/tui/windows_startup_handoff_tests.rs", 165, "Duration", "from_secs", "crossterm::event::prepare_windows_input_handoff(Duration::from_secs(/*secs*/ 1)).unwrap()");
  ("src/tui.rs", 253, "Duration", "from_millis", "tokio::time::advance(std::time::Duration::from_millis(20)).await;");
  ("src/tui.rs", 256, "Duration", "from_millis", "tokio::time::timeout(std::time::Duration::from_millis(50), draw_rx.recv()).await,");
  ("src/tui.rs", 541, "Instant", "now", "let started_at = std::time::Instant::now();");
  ("src/tui.rs", 649, "Instant", "now", "let started_at = std::time::Instant::now();");
  ("src/tui.rs", 1120, "Duration", "ZERO", "self.schedule_screen_size_recheck(Duration::ZERO);");
  ("src/tui.rs", 1278, "Duration", "ZERO", "self.schedule_screen_size_recheck(Duration::ZERO);");
  ("src/tui_startup_tests.rs", 117, "Duration", "from_millis", "std::thread::sleep(Duration::from_millis(/*millis*/ 60));");
  ("src/tui_startup_tests.rs", 131, "Duration", "from_millis", "std::thread::sleep(Duration::from_millis(/*millis*/ 30));");
  ("src/tui_startup_tests.rs", 157, "Duration", "from_millis", "std::thread::sleep(Duration::from_millis(/*millis*/ 30));");
  ("src/tui_startup_tests.rs", 162, "Instant", "now", "let started_at = Instant::now();");
  ("src/tui_startup_tests.rs", 168, "Duration", "from_secs", "if started_at.elapsed() >= Duration::from_secs(/*secs*/ 5) {");
  ("src/tui_startup_tests.rs", 171, "Duration", "from_millis", "std::thread::sleep(Duration::from_millis(/*millis*/ 10));");
  ("src/tui_startup_tests.rs", 226, "Duration", "from_secs", "crossterm::event::poll(Duration::from_secs(/*secs*/ 1))");
  ("src/tui_startup_tests.rs", 245, "Duration", "ZERO", "if crossterm::event::poll(Duration::ZERO).expect(\"poll the canonical-mode EOF\") {");
  ("src/tui_startup_tests.rs", 251, "Duration", "from_secs", "assert!(crossterm::event::poll(Duration::from_secs(/*secs*/ 1)).expect(\"poll split arrow\"));");
  ("src/tui_startup_tests.rs", 262, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(/*millis*/ 10)).await;");
  ("src/tui_startup_tests.rs", 264, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(/*millis*/ 100)).await;");
  ("src/tui_startup_tests.rs", 277, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(/*millis*/ 10)).await;");
  ("src/tui_startup_tests.rs", 279, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(/*millis*/ 100)).await;");
  ("src/tui_startup_tests.rs", 302, "Instant", "now", "let escape_started_at = Instant::now();");
  ("src/tui_startup_tests.rs", 304, "Duration", "from_millis", "crossterm::event::poll(Duration::from_millis(/*millis*/ 250))");
  ("src/tui_startup_tests.rs", 311, "Duration", "from_millis", "assert!(escape_started_at.elapsed() < Duration::from_millis(/*millis*/ 250));");
  ("src/tui_startup_tests.rs", 321, "Duration", "from_millis", "Duration::from_millis(/*millis*/ 400),");
  ("src/tui_startup_tests.rs", 328, "Instant", "now", "let transition_deadline = Instant::now() + Duration::from_secs(/*secs*/ 1);");
  ("src/tui_startup_tests.rs", 328, "Duration", "from_secs", "let transition_deadline = Instant::now() + Duration::from_secs(/*secs*/ 1);");
  ("src/tui_startup_tests.rs", 334, "Instant", "now", "Instant::now() < transition_deadline,");
  ("src/tui_startup_tests.rs", 340, "Duration", "from_millis", "crossterm::event::poll(Duration::from_millis(/*millis*/ 100))");
  ("src/tui_startup_tests.rs", 416, "Duration", "from_millis", "!crossterm::event::poll(Duration::from_millis(/*millis*/ 50))");
  ("src/tui_startup_tests.rs", 429, "Duration", "from_millis", "!crossterm::event::poll(Duration::from_millis(/*millis*/ 50))");
  ("src/tui_startup_tests.rs", 436, "Duration", "from_secs", "assert!(crossterm::event::poll(Duration::from_secs(/*secs*/ 1)).expect(\"poll fresh key\"));");
  ("src/tui_startup_tests.rs", 452, "Duration", "from_millis", "!crossterm::event::poll(Duration::from_millis(/*millis*/ 50))");
  ("src/tui_startup_tests.rs", 464, "Duration", "from_millis", "!crossterm::event::poll(Duration::from_millis(/*millis*/ 50))");
  ("src/tui_startup_tests.rs", 480, "Duration", "from_millis", "!crossterm::event::poll(Duration::from_millis(/*millis*/ 50))");
  ("src/tui_startup_tests.rs", 500, "Instant", "now", "let started_at = Instant::now();");
  ("src/tui_startup_tests.rs", 514, "Duration", "from_secs", "started_at.elapsed() < Duration::from_secs(/*secs*/ 5),");
  ("src/tui_startup_tests.rs", 517, "Duration", "from_millis", "std::thread::sleep(Duration::from_millis(/*millis*/ 10));");
  ("src/tui_startup_tests.rs", 522, "Instant", "now", "let started_at = Instant::now();");
  ("src/tui_startup_tests.rs", 524, "Duration", "from_secs", "if started_at.elapsed() >= Duration::from_secs(/*secs*/ 5) {");
  ("src/tui_startup_tests.rs", 527, "Duration", "from_millis", "std::thread::sleep(Duration::from_millis(/*millis*/ 10));");
  ("src/updates.rs", 41, "Duration", "hours", "Some(info) => info.last_checked_at < Utc::now() - Duration::hours(20),");
  ("src/windows_sandbox.rs", 128, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(5), async {");
  ("src/workspace_command.rs", 67, "Duration", "from_secs", "timeout: Duration::from_secs(/*secs*/ 5),");
  ("src/workspace_messages.rs", 5, "Duration", "from_secs", "pub(crate) const WORKSPACE_HEADLINE_REFRESH_INTERVAL: Duration = Duration::from_secs(5 * 60);");
  ("tests/suite/daemon_compatibility.rs", 150, "Duration", "from_secs", "tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), server).await???;");
  ("tests/suite/daemon_compatibility.rs", 156, "Duration", "from_secs", "let listener = tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ 5), server)");
  ("tests/suite/directory_trust.rs", 214, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 5);");
  ("tests/suite/directory_trust.rs", 214, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 5);");
  ("tests/suite/directory_trust.rs", 216, "Instant", "now", "anyhow::ensure!(Instant::now() < deadline, \"missing trust status\");");
  ("tests/suite/directory_trust.rs", 217, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/directory_trust.rs", 223, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(/*millis*/ 200)).await;");
  ("tests/suite/directory_trust.rs", 225, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 100))?;");
  ("tests/suite/directory_trust.rs", 236, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(/*millis*/ 200)).await;");
  ("tests/suite/external_editor_tests.rs", 64, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 10);");
  ("tests/suite/external_editor_tests.rs", 64, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 10);");
  ("tests/suite/external_editor_tests.rs", 65, "Instant", "now", "while !editor.with_extension(\"sh.ready\").exists() && Instant::now() < deadline {");
  ("tests/suite/external_editor_tests.rs", 66, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/focus_palette.rs", 24, "Duration", "from_secs", "const STARTUP_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 30);");
  ("tests/suite/focus_palette.rs", 25, "Duration", "from_secs", "const FOCUS_INPUT_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 5);");
  ("tests/suite/focus_palette.rs", 54, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/focus_palette.rs", 57, "Instant", "now", "ensure!(Instant::now() < deadline, \"missing startup cursor query\");");
  ("tests/suite/focus_palette.rs", 58, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/focus_palette.rs", 71, "Instant", "now", "ensure!(Instant::now() < deadline, \"startup hung on blocking input\");");
  ("tests/suite/focus_palette.rs", 72, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/focus_palette.rs", 87, "Instant", "now", "let focus_started = Instant::now();");
  ("tests/suite/focus_palette.rs", 92, "Instant", "now", "let delayed_focus_started = Instant::now();");
  ("tests/suite/focus_palette.rs", 94, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 20))?;");
  ("tests/suite/focus_palette.rs", 105, "Duration", "from_secs", "let quiet_period = Duration::from_secs(/*secs*/ 1);");
  ("tests/suite/focus_palette.rs", 127, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/focus_palette.rs", 135, "Instant", "now", "ensure!(Instant::now() < deadline, \"startup output did not settle\");");
  ("tests/suite/focus_palette.rs", 147, "Instant", "now", "let focus_started = Instant::now();");
  ("tests/suite/focus_palette.rs", 238, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/focus_palette.rs", 239, "Instant", "now", "while Instant::now() < deadline {");
  ("tests/suite/focus_palette.rs", 240, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/focus_palette.rs", 269, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/focus_palette.rs", 270, "Instant", "now", "while !terminal.parser.screen().alternate_screen() && Instant::now() < deadline {");
  ("tests/suite/focus_palette.rs", 271, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/focus_palette.rs", 351, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/focus_palette.rs", 363, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/focus_palette.rs", 369, "Instant", "now", "Instant::now() < deadline,");
  ("tests/suite/focus_palette.rs", 374, "Duration", "ZERO", "terminal.read_output(Duration::ZERO)?;");
  ("tests/suite/focus_palette.rs", 563, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/focus_palette.rs", 564, "Instant", "now", "while Instant::now() < deadline {");
  ("tests/suite/focus_palette.rs", 565, "Duration", "from_millis", "self.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/focus_palette.rs", 594, "Duration", "from_millis", "self.read_output(Duration::from_millis(/*millis*/ 20))?;");
  ("tests/suite/focus_palette.rs", 688, "Instant", "now", "while Instant::now() < deadline {");
  ("tests/suite/focus_palette.rs", 689, "Duration", "from_millis", "self.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/focus_palette.rs", 695, "Duration", "ZERO", "self.read_output(Duration::ZERO)?;");
  ("tests/suite/focus_palette.rs", 710, "Instant", "now", "Instant::now() < deadline,");
  ("tests/suite/focus_palette.rs", 714, "Duration", "from_millis", "self.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/focus_palette.rs", 720, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/focus_palette.rs", 721, "Instant", "now", "while Instant::now() < deadline {");
  ("tests/suite/focus_palette.rs", 722, "Duration", "from_millis", "self.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/focus_palette.rs", 818, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/focus_palette.rs", 821, "Instant", "now", "Instant::now() < deadline,");
  ("tests/suite/focus_palette.rs", 826, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/focus_palette.rs", 838, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/focus_palette.rs", 843, "Duration", "ZERO", "terminal.read_output(Duration::ZERO)?;");
  ("tests/suite/focus_palette.rs", 879, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/focus_palette.rs", 882, "Instant", "now", "Instant::now() < deadline,");
  ("tests/suite/focus_palette.rs", 886, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/focus_palette.rs", 994, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/focus_palette.rs", 995, "Instant", "now", "while Instant::now() < deadline {");
  ("tests/suite/focus_palette.rs", 996, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/gov_cloud_guidance_tests.rs", 29, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/gov_cloud_guidance_tests.rs", 33, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/gov_cloud_guidance_tests.rs", 42, "Instant", "now", "ensure!(Instant::now() < deadline, \"{action} did not complete\");");
  ("tests/suite/job_control_tests.rs", 112, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 200))?;");
  ("tests/suite/job_control_tests.rs", 116, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/job_control_tests.rs", 119, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/job_control_tests.rs", 138, "Instant", "now", "Instant::now() < deadline,");
  ("tests/suite/live_palette_idle_escape_tests.rs", 26, "Instant", "now", "let query_started_at = Instant::now();");
  ("tests/suite/live_palette_idle_escape_tests.rs", 35, "Duration", "from_millis", "query_started_at.elapsed() < Duration::from_millis(/*millis*/ 1500),");
  ("tests/suite/live_palette_idle_escape_tests.rs", 40, "Instant", "now", "let deadline = Instant::now() + Duration::from_millis(/*millis*/ 250);");
  ("tests/suite/live_palette_idle_escape_tests.rs", 40, "Duration", "from_millis", "let deadline = Instant::now() + Duration::from_millis(/*millis*/ 250);");
  ("tests/suite/live_palette_idle_escape_tests.rs", 44, "Instant", "now", "Instant::now() < deadline,");
  ("tests/suite/live_palette_idle_escape_tests.rs", 48, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/live_palette_idle_escape_tests.rs", 58, "Duration", "from_millis", "query_started_at.elapsed() < Duration::from_millis(/*millis*/ 1800),");
  ("tests/suite/live_palette_idle_escape_tests.rs", 84, "Instant", "now", "let interrupts_started_at = Instant::now();");
  ("tests/suite/live_palette_idle_escape_tests.rs", 88, "Duration", "from_millis", "interrupts_started_at.elapsed() < Duration::from_millis(/*millis*/ 500),");
  ("tests/suite/live_palette_idle_escape_tests.rs", 92, "Instant", "now", "let deadline = Instant::now() + Duration::from_millis(/*millis*/ 250);");
  ("tests/suite/live_palette_idle_escape_tests.rs", 92, "Duration", "from_millis", "let deadline = Instant::now() + Duration::from_millis(/*millis*/ 250);");
  ("tests/suite/live_palette_idle_escape_tests.rs", 95, "Instant", "now", "ensure!(Instant::now() < deadline, \"live query delayed Ctrl+C\");");
  ("tests/suite/live_palette_idle_escape_tests.rs", 96, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/live_palette_idle_escape_tests.rs", 99, "Duration", "from_millis", "interrupts_started_at.elapsed() < Duration::from_millis(/*millis*/ 800),");
  ("tests/suite/live_palette_idle_escape_tests.rs", 106, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 1);");
  ("tests/suite/live_palette_idle_escape_tests.rs", 106, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 1);");
  ("tests/suite/live_palette_idle_escape_tests.rs", 109, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/live_palette_idle_escape_tests.rs", 110, "Instant", "now", "ensure!(Instant::now() < deadline, \"live query delayed Ctrl+D\");");
  ("tests/suite/live_palette_idle_escape_tests.rs", 115, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/live_palette_idle_escape_tests.rs", 123, "Instant", "now", "ensure!(Instant::now() < deadline, \"missing exit query after Ctrl+D\");");
  ("tests/suite/live_palette_idle_escape_tests.rs", 124, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/live_palette_idle_escape_tests.rs", 131, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 1);");
  ("tests/suite/live_palette_idle_escape_tests.rs", 131, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 1);");
  ("tests/suite/live_palette_idle_escape_tests.rs", 138, "Instant", "now", "ensure!(Instant::now() < deadline, \"Ctrl+D exit stalled after DA1\");");
  ("tests/suite/live_palette_idle_escape_tests.rs", 139, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/live_palette_tests.rs", 65, "Instant", "now", "let deadline = Instant::now() + FOCUS_INPUT_TIMEOUT;");
  ("tests/suite/live_palette_tests.rs", 69, "Instant", "now", "Instant::now() < deadline,");
  ("tests/suite/live_palette_tests.rs", 73, "Duration", "from_millis", "self.read_output(Duration::from_millis(/*millis*/ 10))?;");
  ("tests/suite/live_palette_tests.rs", 417, "Instant", "now", "terminal.wait_for_exit_query(b\"\\x1b[?30000$p\", Instant::now() + STARTUP_TIMEOUT)?;");
  ("tests/suite/live_palette_tests.rs", 420, "Instant", "now", "let deadline = Instant::now() + Duration::from_millis(/*millis*/ 1500);");
  ("tests/suite/live_palette_tests.rs", 420, "Duration", "from_millis", "let deadline = Instant::now() + Duration::from_millis(/*millis*/ 1500);");
  ("tests/suite/live_palette_tests.rs", 422, "Duration", "from_millis", "std::thread::sleep(Duration::from_millis(/*millis*/ 50));");
  ("tests/suite/live_palette_tests.rs", 426, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 10))?;");
  ("tests/suite/live_palette_tests.rs", 428, "Instant", "now", "Instant::now() < deadline,");
  ("tests/suite/oss_startup_tests.rs", 61, "Instant", "now", "let status = terminal.wait_for_exit(Instant::now() + STARTUP_TIMEOUT)?;");
  ("tests/suite/provider_defaults.rs", 252, "Instant", "now", "let deadline = std::time::Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("tests/suite/provider_defaults.rs", 252, "Duration", "from_secs", "let deadline = std::time::Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("tests/suite/provider_defaults.rs", 255, "Instant", "now", "std::time::Instant::now() < deadline,");
  ("tests/suite/provider_defaults.rs", 260, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/provider_defaults.rs", 267, "Instant", "now", "let deadline = std::time::Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("tests/suite/provider_defaults.rs", 267, "Duration", "from_secs", "let deadline = std::time::Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("tests/suite/provider_defaults.rs", 270, "Instant", "now", "std::time::Instant::now() < deadline,");
  ("tests/suite/provider_defaults.rs", 275, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/reconnect.rs", 239, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 60);");
  ("tests/suite/reconnect.rs", 239, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 60);");
  ("tests/suite/reconnect.rs", 240, "Instant", "now", "while !terminal.screen_contains(expected) && Instant::now() < deadline {");
  ("tests/suite/reconnect.rs", 241, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 20))?;");
  ("tests/suite/reconnect.rs", 262, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("tests/suite/reconnect.rs", 262, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("tests/suite/reconnect.rs", 265, "Instant", "now", "&& Instant::now() < deadline");
  ("tests/suite/reconnect.rs", 267, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 20))?;");
  ("tests/suite/reconnect.rs", 279, "Duration", "from_secs", "let submitted = tokio::time::timeout(Duration::from_secs(/*secs*/ 10), submitted_rx);");
  ("tests/suite/reconnect.rs", 284, "Duration", "from_millis", "_ = tokio::time::sleep(Duration::from_millis(/*millis*/ 20)) => {");
  ("tests/suite/reconnect.rs", 285, "Duration", "ZERO", "terminal.read_output(Duration::ZERO)?;");
  ("tests/suite/reconnect.rs", 292, "Duration", "from_secs", "let methods = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), server).await???;");
  ("tests/suite/resize_reflow.rs", 74, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 15),");
  ("tests/suite/resize_reflow.rs", 79, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 15),");
  ("tests/suite/resize_reflow.rs", 91, "Duration", "from_secs", "wait_for_capture_contains(&codex_pane, draft, Duration::from_secs(/*secs*/ 15))?;");
  ("tests/suite/resize_reflow.rs", 113, "Duration", "from_millis", "sleep(Duration::from_millis(/*millis*/ 250));");
  ("tests/suite/resize_reflow.rs", 117, "Duration", "from_millis", "sleep(Duration::from_millis(/*millis*/ 1_000));");
  ("tests/suite/resize_reflow.rs", 142, "Duration", "from_millis", "sleep(Duration::from_millis(/*millis*/ 500));");
  ("tests/suite/resize_reflow.rs", 238, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 15),");
  ("tests/suite/resize_reflow.rs", 243, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 15),");
  ("tests/suite/resize_reflow.rs", 255, "Duration", "from_secs", "wait_for_capture_contains(&codex_pane, draft, Duration::from_secs(/*secs*/ 15))?;");
  ("tests/suite/resize_reflow.rs", 277, "Duration", "from_millis", "sleep(Duration::from_millis(/*millis*/ 750));");
  ("tests/suite/resize_reflow.rs", 285, "Duration", "from_millis", "sleep(Duration::from_millis(/*millis*/ 1_000));");
  ("tests/suite/resize_reflow.rs", 364, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 15),");
  ("tests/suite/resize_reflow.rs", 396, "Duration", "from_secs", "wait_for_capture_contains(&codex_pane, &final_line, Duration::from_secs(/*secs*/ 15))?;");
  ("tests/suite/resize_reflow.rs", 411, "Duration", "from_millis", "sleep(Duration::from_millis(/*millis*/ 350));");
  ("tests/suite/resize_reflow.rs", 489, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 15),");
  ("tests/suite/resize_reflow.rs", 494, "Duration", "from_secs", "Duration::from_secs(/*secs*/ 15),");
  ("tests/suite/resize_reflow.rs", 506, "Duration", "from_secs", "wait_for_capture_contains(&codex_pane, draft, Duration::from_secs(/*secs*/ 15))?;");
  ("tests/suite/resize_reflow.rs", 529, "Duration", "from_millis", "sleep(Duration::from_millis(/*millis*/ 250));");
  ("tests/suite/resize_reflow.rs", 537, "Duration", "from_millis", "sleep(Duration::from_millis(/*millis*/ 500));");
  ("tests/suite/resize_reflow.rs", 656, "Instant", "now", "let deadline = Instant::now() + timeout;");
  ("tests/suite/resize_reflow.rs", 658, "Instant", "now", "while Instant::now() < deadline {");
  ("tests/suite/resize_reflow.rs", 663, "Duration", "from_millis", "sleep(Duration::from_millis(/*millis*/ 100));");
  ("tests/suite/screen_reader.rs", 20, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("tests/suite/screen_reader.rs", 20, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("tests/suite/screen_reader.rs", 34, "Instant", "now", "Instant::now() < deadline,");
  ("tests/suite/screen_reader.rs", 37, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/sixel_geometry_tests.rs", 72, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/sixel_geometry_tests.rs", 75, "Instant", "now", "Instant::now() < deadline,");
  ("tests/suite/sixel_geometry_tests.rs", 79, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 20))?;");
  ("tests/suite/startup_color_replay_tests.rs", 44, "Duration", "from_millis", "if query_age < Duration::from_millis(/*millis*/ 1500) {");
  ("tests/suite/startup_color_replay_tests.rs", 56, "Duration", "from_millis", "query_observed_at.elapsed() < Duration::from_millis(/*millis*/ 1500),");
  ("tests/suite/startup_color_replay_tests.rs", 60, "Instant", "now", "let escape_deadline = Instant::now() + Duration::from_millis(/*millis*/ 250);");
  ("tests/suite/startup_color_replay_tests.rs", 60, "Duration", "from_millis", "let escape_deadline = Instant::now() + Duration::from_millis(/*millis*/ 250);");
  ("tests/suite/startup_color_replay_tests.rs", 63, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/startup_color_replay_tests.rs", 65, "Instant", "now", "Instant::now() < escape_deadline,");
  ("tests/suite/startup_color_replay_tests.rs", 91, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/startup_color_replay_tests.rs", 94, "Instant", "now", "ensure!(Instant::now() < deadline, \"missing startup color query\");");
  ("tests/suite/startup_color_replay_tests.rs", 95, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/startup_color_replay_tests.rs", 97, "Instant", "now", "let query_observed_at = Instant::now();");
  ("tests/suite/startup_color_replay_tests.rs", 121, "Instant", "now", "ensure!(Instant::now() < deadline, \"missing live-palette mode query\");");
  ("tests/suite/startup_color_replay_tests.rs", 122, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/startup_color_replay_tests.rs", 165, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/startup_color_replay_tests.rs", 168, "Instant", "now", "ensure!(Instant::now() < deadline, \"missing startup color query\");");
  ("tests/suite/startup_color_replay_tests.rs", 169, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/startup_color_replay_tests.rs", 171, "Instant", "now", "let query_seen = Instant::now();");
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

(* Negative probes for the round eighty-five
   production fixes.  Upstream app/dots/images.rs
   line 232: caption ends text.trim().to_owned()
   (Rust str::trim, Unicode White_Space); the replica
   dot_caption used OCaml String.trim (ASCII only),
   so NBSP/ideographic-space padding survived in the
   caption.  Upstream status_indicator_widget/
   header.rs line 63: heading_text starts
   raw.trim() (same Unicode trim) before the bold
   strip; the replica status_header_of_reasoning
   used String.trim, so a Unicode-whitespace-padded
   bold heading was not recognised.  Both now use
   Codex_markdown_table_render.trim_whitespace. *)
let unicode_trim_fixes_pin =
  let nbsp = "\xc2\xa0" and ideo = "\xe3\x80\x80" in
  let module D =
    Codex_dots_images_account_links_sending_surface
  in
  D.dot_caption ~text:(nbsp ^ "hi" ^ ideo)
    ~placeholders:[]
  = "hi"
  && D.dot_caption ~text:(nbsp ^ ideo) ~placeholders:[]
     = ""
  && D.dot_caption ~text:(nbsp ^ "[img] hi" ^ ideo)
       ~placeholders:[ "[img]" ]
     = "hi"
  && D.dot_caption ~text:" hi " ~placeholders:[] = "hi"
  &&
  let module B = Codex_analytics_backtrack_panels in
  B.status_header_of_reasoning (nbsp ^ "**Plan** rest")
  = Some "Plan"
  && B.status_header_of_reasoning (ideo ^ "**Plan**")
     = Some "Plan"
  && B.status_header_of_reasoning "**Plan** rest"
     = Some "Plan"
  && B.status_header_of_reasoning (nbsp ^ "Plan") = None

let time_ide_context_startup_color_pin =
  List.length embodied_entries = 700
  && count_kind "Duration" = 445
  && count_kind "Instant" = 245
  && count_kind "SystemTime" = 10
  && List.length distinct_files = 126
  && count_head "Instant" "now" = 244
  && count_head "Duration" "from_millis" = 230
  && count_head "Duration" "from_secs" = 158
  && count_head "Duration" "ZERO" = 33
  && count_head "SystemTime" "now" = 10
  && (match embodied_entries with
      | (path, line, kind, head, _) :: _ ->
          path = "src/ide_context/ipc.rs" && line = 1137
          && kind = "Duration" && head = "from_millis"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, kind, head, _ ->
          path
          = "tests/suite/startup_color_replay_tests.rs"
          && line = 171 && kind = "Instant"
          && head = "now"
      | exception _ -> false)
  && unicode_trim_fixes_pin
