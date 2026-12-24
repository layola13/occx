(* Completeness deepening round 13 (2026-12-24, tools
   line): test-layer semantic 1:1 bodies for
   file-search + file-watcher (51 occurrences).
   Non-test fn absent is 0 (round 12); this round opens
   the test layer.  Each upstream test/helper fn is a
   real binding returning its scenario: source, test/
   async/should_panic flags, subject calls in first-use
   order (capped at 20) and the ordered assertion steps
   with upstream argument text verbatim (whitespace
   outside string literals collapsed).  Host effects
   stay with the caller via [run]'s check callback. *)
type assertion_kind =
  | Assert | Assert_eq | Assert_ne | Assert_matches
  | Assert_snapshot | Expect | Panic
type scenario = {
  name : string; source : string; is_test : bool;
  is_async : bool; should_panic : bool;
  calls : string list;
  steps : (assertion_kind * string) list; }
let bodied_occurrences = 51
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)
module FileSearchSrcLibTests = struct
  let verify_score_is_none_for_non_match () : scenario =
    { name = "verify_score_is_none_for_non_match";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new";
        "create_pattern";
        "score" ];
      steps = [ (Assert_eq, "score, None") ] }
  let tie_breakers_sort_by_path_when_scores_equal () : scenario =
    { name = "tie_breakers_sort_by_path_when_scores_equal";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string";
        "sort_matches" ];
      steps = [ (Assert_eq, "matches, expected") ] }
  let matching_filenames_survive_the_path_result_limit () : scenario =
    { name = "matching_filenames_survive_the_path_result_limit";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "unwrap";
        "path";
        "join";
        "create_dir";
        "new";
        "create_dir_all";
        "run";
        "to_path_buf";
        "default";
        "search" ];
      steps = [ (Assert_eq, "hits[0].match_type, MatchType::Directory");
        (Assert_eq, "hits[1].path, filename");
        (Assert_eq, "search(\"VM\", 1)[0].path, filename");
        (Assert_eq, "search(\"src\", 1)[0].path, Path::new(\"src\")");
        (Assert_eq, "search(\"src\", 1)[0].path, source.join(\"src\")");
        (Assert_eq, "search(&format!(\"viewmodel{}\", std::path::MAIN_SEPARATOR), 1)[0].path, Path::new(\"viewmodel\").join(\"build.gradle.kts\")") ] }
  let highlights_use_scalar_offsets_for_basename_and_full_path_matches () : scenario =
    { name = "highlights_use_scalar_offsets_for_basename_and_full_path_matches";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new";
        "unwrap";
        "join";
        "create_dir";
        "path";
        "run";
        "to_path_buf";
        "default";
        "as_slice" ];
      steps = [ (Panic, "\"expected one match for {query}\"");
        (Assert_eq, "(&matched.path, &matched.indices), (&path, &Some(expected))") ] }
  let overlapping_roots_share_result_slots_by_path () : scenario =
    { name = "overlapping_roots_share_result_slots_by_path";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "unwrap";
        "path";
        "to_path_buf";
        "join";
        "create_dir";
        "clone";
        "map";
        "from";
        "run";
        "new";
        "default";
        "into_iter";
        "collect";
        "sort";
        "len" ];
      steps = [ (Assert_eq, "result.total_match_count, expected.len()");
        (Assert_eq, "paths, expected") ] }
  let file_name_from_path_uses_basename () : scenario =
    { name = "file_name_from_path_uses_basename";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "file_name_from_path" ];
      steps = [ (Assert_eq, "file_name_from_path(\"foo/bar.txt\"), \"bar.txt\"") ] }
  let file_name_from_path_falls_back_to_full_path () : scenario =
    { name = "file_name_from_path_falls_back_to_full_path";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "file_name_from_path" ];
      steps = [ (Assert_eq, "file_name_from_path(\"\"), \"\"") ] }
  let wait_for_updates_at_least () : scenario =
    { name = "wait_for_updates_at_least";
      source = "file-search/src/lib_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "wait_until";
        "len" ];
      steps = [] }
  let create_temp_tree () : scenario =
    { name = "create_temp_tree";
      source = "file-search/src/lib_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "unwrap";
        "path";
        "join" ];
      steps = [] }
  let session_scanned_file_count_is_monotonic_across_queries () : scenario =
    { name = "session_scanned_file_count_is_monotonic_across_queries";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "create_temp_tree";
        "new";
        "default";
        "create_session";
        "path";
        "to_path_buf";
        "clone";
        "expect";
        "update_query";
        "sleep";
        "from_millis";
        "snapshot";
        "wait_for_complete";
        "from_secs" ];
      steps = [ (Expect, "session");
        (Assert, "second_snapshot.scanned_file_count >= first_snapshot.scanned_file_count");
        (Assert, "completed_snapshot.scanned_file_count >= second_snapshot.scanned_file_count") ] }
  let session_streams_updates_before_walk_complete () : scenario =
    { name = "session_streams_updates_before_walk_complete";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "unwrap";
        "new";
        "default";
        "let";
        "unbounded";
        "clone";
        "match_paths";
        "send";
        "injector";
        "path";
        "to_path_buf";
        "spawn";
        "matcher_worker";
        "push";
        "from";
        "update_query";
        "wait_until";
        "from_secs";
        "iter" ];
      steps = [ (Assert, "reporter.wait_until( &reporter.updates, &reporter.update_cv, Duration::from_secs(5), |updates| updates.iter().any(|snapshot| { !snapshot.walk_complete && snapshot.query == \"file-0\" && snapshot .matches .iter() .any(|matched| matched.path == Path::new(\"file-0000.txt\")) }), )");
        (Assert, "reporter.wait_for_complete(Duration::from_secs(5))") ] }
  let session_accepts_query_updates_after_walk_complete () : scenario =
    { name = "session_accepts_query_updates_after_walk_complete";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "unwrap";
        "path";
        "join";
        "new";
        "default";
        "create_session";
        "to_path_buf";
        "clone";
        "expect";
        "update_query";
        "wait_for_complete";
        "from_secs";
        "updates";
        "len";
        "wait_for_updates_at_least";
        "last";
        "cloned";
        "iter";
        "any" ];
      steps = [ (Expect, "session");
        (Assert, "reporter.wait_for_complete(Duration::from_secs(5))");
        (Assert, "reporter.wait_for_updates_at_least(updates_before + 1, Duration::from_secs(5),)");
        (Expect, "update");
        (Assert, "last_update .matches .iter() .any(|file_match| file_match.path.to_string_lossy().contains(\"beta.txt\"))") ] }
  let session_emits_complete_when_query_changes_with_no_matches () : scenario =
    { name = "session_emits_complete_when_query_changes_with_no_matches";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "unwrap";
        "path";
        "join";
        "new";
        "default";
        "create_session";
        "to_path_buf";
        "clone";
        "expect";
        "update_query";
        "wait_for_complete";
        "from_secs";
        "snapshot";
        "clear";
        "updates";
        "is_empty" ];
      steps = [ (Expect, "session");
        (Assert, "reporter.wait_for_complete(Duration::from_secs(5))");
        (Assert_eq, "completed_snapshot.matches, Vec::new()");
        (Assert_eq, "completed_snapshot.total_match_count, 0");
        (Assert, "reporter.wait_for_complete(Duration::from_secs(5))");
        (Assert, "!reporter.updates().is_empty()") ] }
  let dropping_session_does_not_cancel_siblings_with_shared_cancel_flag () : scenario =
    { name = "dropping_session_does_not_cancel_siblings_with_shared_cancel_flag";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "create_temp_tree";
        "new";
        "default";
        "create_session";
        "path";
        "to_path_buf";
        "clone";
        "expect";
        "update_query";
        "sleep";
        "from_millis";
        "drop";
        "wait_for_complete";
        "from_secs" ];
      steps = [ (Expect, "session_a");
        (Expect, "session_b");
        (Assert_eq, "completed, true") ] }
  let session_emits_updates_when_query_changes () : scenario =
    { name = "session_emits_updates_when_query_changes";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "create_temp_tree";
        "new";
        "default";
        "create_session";
        "path";
        "to_path_buf";
        "clone";
        "expect";
        "update_query";
        "wait_for_complete";
        "from_secs";
        "clear";
        "updates";
        "len" ];
      steps = [ (Expect, "session");
        (Assert, "completed");
        (Assert, "completed");
        (Assert_eq, "updates.len(), 1") ] }
  let run_returns_matches_for_query () : scenario =
    { name = "run_returns_matches_for_query";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "create_temp_tree";
        "new";
        "unwrap";
        "run";
        "path";
        "to_path_buf";
        "expect";
        "is_empty";
        "len";
        "iter";
        "any";
        "to_string_lossy";
        "contains" ];
      steps = [ (Expect, "run ok");
        (Assert, "!results.matches.is_empty()");
        (Assert, "results.total_match_count >= results.matches.len()");
        (Assert, "results .matches .iter() .any(|m| m.path.to_string_lossy().contains(\"file-0000.txt\"))") ] }
  let run_returns_directory_matches_for_query () : scenario =
    { name = "run_returns_directory_matches_for_query";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "unwrap";
        "create_dir_all";
        "path";
        "join";
        "run";
        "to_path_buf";
        "new";
        "expect";
        "iter";
        "any" ];
      steps = [ (Expect, "run ok");
        (Assert, "results.matches.iter().any(|m| { m.path == std::path::Path::new(\"docs\").join(\"guides\") && m.match_type == MatchType::Directory })") ] }
  let run_classifies_followed_directory_symlink_as_directory () : scenario =
    { name = "run_classifies_followed_directory_symlink_as_directory";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "unwrap";
        "create_dir";
        "path";
        "join";
        "symlink";
        "run";
        "to_path_buf";
        "default";
        "expect";
        "iter";
        "any";
        "new" ];
      steps = [ (Expect, "run ok");
        (Assert, "results.matches.iter().any(|file_match| { file_match.path == Path::new(\"guides-link\") && file_match.match_type == MatchType::Directory })") ] }
  let cancellation_stops_an_active_walk_with_ignored_files () : scenario =
    { name = "cancellation_stops_an_active_walk_with_ignored_files";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "unwrap";
        "create_dir";
        "path";
        "join";
        "new";
        "to_path_buf";
        "clone";
        "default";
        "unbounded";
        "match_paths";
        "store";
        "injector";
        "walker_worker";
        "injected_items" ];
      steps = [ (Assert_eq, "injector.injected_items(), 1") ] }
  let cancel_exits_run () : scenario =
    { name = "cancel_exits_run";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "create_temp_tree";
        "new";
        "path";
        "to_path_buf";
        "default";
        "let";
        "channel";
        "spawn";
        "run";
        "send";
        "recv_timeout";
        "from_secs";
        "expect";
        "join";
        "unwrap" ];
      steps = [ (Expect, "run should exit after cancellation");
        (Expect, "run ok");
        (Assert_eq, "results.matches, Vec::new()");
        (Assert_eq, "results.total_match_count, 0") ] }
  let parent_gitignore_outside_repo_does_not_hide_repo_files () : scenario =
    { name = "parent_gitignore_outside_repo_does_not_hide_repo_files";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "unwrap";
        "path";
        "join";
        "create_dir_all";
        "run";
        "clone";
        "new";
        "expect";
        "iter";
        "any";
        "as_path" ];
      steps = [ (Expect, "run ok");
        (Assert, "respect_results .matches .iter() .any(|m| m.path.as_path() == Path::new(\"package.json\"))");
        (Expect, "run ok");
        (Assert, "nested_file_results .matches .iter() .any(|m| m.path.as_path() == Path::new(\".vscode/settings.json\"))") ] }
  let git_repo_still_respects_local_gitignore_when_enabled () : scenario =
    { name = "git_repo_still_respects_local_gitignore_when_enabled";
      source = "file-search/src/lib_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "unwrap";
        "path";
        "join";
        "create_dir_all";
        "run";
        "clone";
        "new";
        "expect";
        "iter";
        "any";
        "as_path" ];
      steps = [ (Expect, "run ok");
        (Assert, "package_results .matches .iter() .any(|m| m.path.as_path() == Path::new(\"package.json\"))");
        (Expect, "run ok");
        (Assert, "!ignored_results .matches .iter() .any(|m| m.path.as_path() == Path::new(\".vscode/extensions.json\"))");
        (Expect, "run ok");
        (Assert, "whitelisted_results .matches .iter() .any(|m| m.path.as_path() == Path::new(\".vscode/settings.json\"))") ] }
end
module FileSearchSrcMatcherTests = struct
  let query_update_does_not_relabel_pending_matches () : scenario =
    { name = "query_update_does_not_relabel_pending_matches";
      source = "file-search/src/matcher_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "unwrap";
        "let";
        "unbounded";
        "clone";
        "new";
        "match_paths";
        "send";
        "injector";
        "push";
        "from";
        "tick";
        "recv_timeout";
        "from_secs";
        "path";
        "to_path_buf";
        "default";
        "start";
        "advance";
        "snapshot" ];
      steps = [ (Assert_eq, "initial.matches.len(), 2");
        (Assert_eq, "snapshot(&nucleo, \"bet\", &mut matcher), None");
        (Assert_eq, "snapshot(&nucleo, \"bet\", &mut matcher), Some(FileSearchSnapshot { query: \"bet\".to_string(), matches: vec![FileMatch { score: 65_536 + 84, path: PathBuf::from(\"beta.txt\"), match_type: MatchType::File, root: root.path().to_path_buf(), indices: Some(vec![0, 1, 2]), }], total_match_count: 1, scanned_file_count: 2, walk_complete: true, }),");
        (Assert, "partial .advance(&inner, &nucleo, \"bet\", &mut matcher, Duration::ZERO) .is_none()");
        (Assert_eq, "partial.advance(&inner, &nucleo, \"bet\", &mut matcher, Duration::from_secs(5)), snapshot(&nucleo, \"bet\", &mut matcher)") ] }
end
module FileWatcherSrcFileWatcherTests = struct
  let notify_event () : scenario =
    { name = "notify_event";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "new";
        "add_path" ];
      steps = [] }
  let staging_exclusion_preserves_the_live_side_of_a_rename () : scenario =
    { name = "staging_exclusion_preserves_the_live_side_of_a_rename";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "unwrap";
        "path";
        "join";
        "new";
        "noop";
        "let";
        "add_subscriber_excluding";
        "clone";
        "add_subscriber";
        "register_path";
        "to_owned";
        "send_paths_for_test";
        "drop";
        "recv" ];
      steps = [ (Assert_eq, "rx.recv().await.unwrap().paths, vec![live.clone()]");
        (Assert_eq, "all.recv().await.unwrap().paths, vec![staged.clone(), live.clone()]") ] }
  let staging_events_do_not_notify_or_move_unrelated_watches () : scenario =
    { name = "staging_events_do_not_notify_or_move_unrelated_watches";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "unwrap";
        "path";
        "canonicalize";
        "join";
        "create_dir";
        "new";
        "noop";
        "let";
        "add_subscriber_excluding";
        "register_path";
        "clone";
        "send_paths_for_test";
        "watch_counts_for_test";
        "is_none";
        "drop";
        "recv" ];
      steps = [ (Assert, "watcher.watch_counts_for_test(&skills).is_none()");
        (Assert_eq, "rx.recv().await, None") ] }
  let throttled_receiver_coalesces_within_interval () : scenario =
    { name = "throttled_receiver_coalesces_within_interval";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "watch_channel";
        "new";
        "add_changed_paths";
        "path";
        "timeout";
        "from_secs";
        "recv";
        "expect";
        "is_err" ];
      steps = [ (Expect, "first emit timeout");
        (Assert_eq, "first, Some(FileWatcherEvent { paths: vec![path(\"a\")], })");
        (Assert_eq, "blocked.is_err(), true");
        (Expect, "second emit timeout");
        (Assert_eq, "second, Some(FileWatcherEvent { paths: vec![path(\"b\"), path(\"c\")], })") ] }
  let throttled_receiver_flushes_pending_on_shutdown () : scenario =
    { name = "throttled_receiver_flushes_pending_on_shutdown";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "watch_channel";
        "new";
        "add_changed_paths";
        "path";
        "timeout";
        "from_secs";
        "recv";
        "expect";
        "drop" ];
      steps = [ (Expect, "first emit timeout");
        (Assert_eq, "first, Some(FileWatcherEvent { paths: vec![path(\"a\")], })");
        (Expect, "shutdown flush timeout");
        (Assert_eq, "second, Some(FileWatcherEvent { paths: vec![path(\"b\")], })");
        (Expect, "closed recv timeout");
        (Assert_eq, "closed, None") ] }
  let debounced_receiver_coalesces_each_event_batch () : scenario =
    { name = "debounced_receiver_coalesces_each_event_batch";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "watch_channel";
        "new";
        "add_changed_paths";
        "path";
        "timeout";
        "recv";
        "expect";
        "is_err" ];
      steps = [ (Expect, "first emit timeout");
        (Assert_eq, "first, Some(FileWatcherEvent { paths: vec![path(\"a\")], })");
        (Assert_eq, "blocked.is_err(), true");
        (Expect, "second emit timeout");
        (Assert_eq, "second, Some(FileWatcherEvent { paths: vec![path(\"c\"), path(\"d\")], })") ] }
  let debounced_receiver_flushes_pending_on_shutdown () : scenario =
    { name = "debounced_receiver_flushes_pending_on_shutdown";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "watch_channel";
        "new";
        "add_changed_paths";
        "path";
        "drop";
        "timeout";
        "from_secs";
        "recv";
        "expect" ];
      steps = [ (Expect, "shutdown flush timeout");
        (Assert_eq, "flushed, Some(FileWatcherEvent { paths: vec![path(\"a\")], })");
        (Expect, "closed recv timeout");
        (Assert_eq, "closed, None") ] }
  let is_mutating_event_filters_non_mutating_event_kinds () : scenario =
    { name = "is_mutating_event_filters_non_mutating_event_kinds";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_mutating_event";
        "notify_event";
        "path" ];
      steps = [ (Assert_eq, "is_mutating_event(&notify_event( EventKind::Create(CreateKind::Any), vec![path(\"/tmp/created\")] )), true");
        (Assert_eq, "is_mutating_event(&notify_event( EventKind::Modify(ModifyKind::Any), vec![path(\"/tmp/modified\")] )), true");
        (Assert_eq, "is_mutating_event(&notify_event( EventKind::Access(AccessKind::Open(AccessMode::Any)), vec![path(\"/tmp/accessed\")] )), false") ] }
  let register_dedupes_by_path_and_scope () : scenario =
    { name = "register_dedupes_by_path_and_scope";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "create_dir";
        "new";
        "noop";
        "let";
        "add_subscriber";
        "register_path";
        "clone";
        "watch_counts_for_test" ];
      steps = [ (Expect, "temp dir");
        (Expect, "create skills dir");
        (Expect, "create other skills dir");
        (Assert_eq, "watcher.watch_counts_for_test(&skills), Some((2, 1))");
        (Assert_eq, "watcher.watch_counts_for_test(&other_skills), Some((0, 1))") ] }
  let watch_registration_drop_unregisters_paths () : scenario =
    { name = "watch_registration_drop_unregisters_paths";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "create_dir";
        "new";
        "noop";
        "let";
        "add_subscriber";
        "register_path";
        "clone";
        "drop";
        "watch_counts_for_test" ];
      steps = [ (Expect, "temp dir");
        (Expect, "create skills dir");
        (Assert_eq, "watcher.watch_counts_for_test(&skills), None") ] }
  let subscriber_drop_unregisters_paths () : scenario =
    { name = "subscriber_drop_unregisters_paths";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "create_dir";
        "new";
        "noop";
        "let";
        "add_subscriber";
        "register_path";
        "clone";
        "watch_counts_for_test";
        "drop" ];
      steps = [ (Expect, "temp dir");
        (Expect, "create skills dir");
        (Assert_eq, "watcher.watch_counts_for_test(&skills), None") ] }
  let missing_path_registers_nearest_existing_parent () : scenario =
    { name = "missing_path_registers_nearest_existing_parent";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "new";
        "noop";
        "let";
        "add_subscriber";
        "register_path";
        "clone";
        "watch_counts_for_test";
        "drop" ];
      steps = [ (Expect, "temp dir");
        (Assert_eq, "watcher.watch_counts_for_test(temp_dir.path()), Some((1, 0))");
        (Assert_eq, "watcher.watch_counts_for_test(&missing_file), None");
        (Assert_eq, "watcher.watch_counts_for_test(temp_dir.path()), None") ] }
  let deeply_missing_path_registers_nearest_existing_directory_ancestor () : scenario =
    { name = "deeply_missing_path_registers_nearest_existing_directory_ancestor";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "new";
        "noop";
        "let";
        "add_subscriber";
        "register_path";
        "watch_counts_for_test" ];
      steps = [ (Expect, "temp dir");
        (Expect, "write refs file");
        (Assert_eq, "watcher.watch_counts_for_test(temp_dir.path()), Some((1, 0))") ] }
  let receiver_closes_when_subscriber_drops () : scenario =
    { name = "receiver_closes_when_subscriber_drops";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "noop";
        "let";
        "add_subscriber";
        "drop";
        "timeout";
        "from_secs";
        "recv";
        "expect" ];
      steps = [ (Expect, "closed recv timeout");
        (Assert_eq, "closed, None") ] }
  let recursive_registration_downgrades_to_non_recursive_after_drop () : scenario =
    { name = "recursive_registration_downgrades_to_non_recursive_after_drop";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "create_dir";
        "new";
        "let";
        "add_subscriber";
        "register_path";
        "clone";
        "as_ref";
        "lock";
        "get";
        "drop" ];
      steps = [ (Expect, "temp dir");
        (Expect, "create root");
        (Expect, "watcher");
        (Expect, "watcher inner");
        (Expect, "inner lock");
        (Assert_eq, "inner.watched_paths.get(&root), Some(&RecursiveMode::Recursive)");
        (Expect, "watcher inner");
        (Expect, "inner lock");
        (Assert_eq, "inner.watched_paths.get(&root), Some(&RecursiveMode::NonRecursive)") ] }
  let native_watcher_reports_changes_after_unwatch_and_rewatch () : scenario =
    { name = "native_watcher_reports_changes_after_unwatch_and_rewatch";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "new";
        "let";
        "add_subscriber";
        "path";
        "join";
        "create_dir";
        "register_path";
        "clone";
        "registration_succeeded";
        "timeout";
        "from_secs";
        "recv";
        "drop" ];
      steps = [ (Expect, "temp dir");
        (Expect, "watcher");
        (Expect, "create watched directory");
        (Assert, "registration.registration_succeeded()");
        (Expect, "write watched file");
        (Expect, "native watch event timeout");
        (Assert_eq, "event, Some(FileWatcherEvent { paths: vec![changed_path] })") ] }
  let unregister_holds_state_lock_until_unwatch_finishes () : scenario =
    { name = "unregister_holds_state_lock_until_unwatch_finishes";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "create_dir";
        "new";
        "let";
        "add_subscriber";
        "register_path";
        "clone";
        "as_ref";
        "lock";
        "spawn";
        "drop";
        "any";
        "try_write";
        "is_err";
        "sleep";
        "from_millis";
        "watch_counts_for_test" ];
      steps = [ (Expect, "temp dir");
        (Expect, "create root");
        (Expect, "watcher");
        (Expect, "watcher inner");
        (Expect, "inner lock");
        (Assert_eq, "state_lock_observed, true");
        (Expect, "unregister join");
        (Expect, "register join");
        (Assert_eq, "watcher.watch_counts_for_test(&root), Some((1, 0))");
        (Expect, "watcher inner");
        (Expect, "inner lock");
        (Assert_eq, "inner.watched_paths.get(&root), Some(&RecursiveMode::NonRecursive)") ] }
  let matching_subscribers_are_notified () : scenario =
    { name = "matching_subscribers_are_notified";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "noop";
        "let";
        "add_subscriber";
        "register_path";
        "path";
        "send_paths_for_test";
        "timeout";
        "from_secs";
        "recv";
        "expect";
        "is_err" ];
      steps = [ (Expect, "skills change timeout");
        (Expect, "skills change");
        (Assert_eq, "skills_event, FileWatcherEvent { paths: vec![path(\"/tmp/skills/rust/SKILL.md\")], }");
        (Assert_eq, "plugins_event.is_err(), true") ] }
  let non_recursive_watch_ignores_grandchildren () : scenario =
    { name = "non_recursive_watch_ignores_grandchildren";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "noop";
        "let";
        "add_subscriber";
        "register_path";
        "path";
        "send_paths_for_test";
        "timeout";
        "recv";
        "is_err" ];
      steps = [ (Assert_eq, "event.is_err(), true") ] }
  let ancestor_events_notify_child_watches () : scenario =
    { name = "ancestor_events_notify_child_watches";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "create_dir";
        "new";
        "noop";
        "let";
        "add_subscriber";
        "register_path";
        "send_paths_for_test";
        "clone";
        "timeout";
        "from_secs";
        "recv" ];
      steps = [ (Expect, "temp dir");
        (Expect, "create skills dir");
        (Expect, "create rust dir");
        (Expect, "write skill file");
        (Expect, "ancestor event timeout");
        (Expect, "ancestor event");
        (Assert_eq, "event, FileWatcherEvent { paths: vec![skills_dir], }") ] }
  let missing_file_watch_reports_requested_path_when_parent_changes () : scenario =
    { name = "missing_file_watch_reports_requested_path_when_parent_changes";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "new";
        "noop";
        "let";
        "add_subscriber";
        "register_path";
        "clone";
        "send_paths_for_test";
        "timeout";
        "recv";
        "is_err";
        "into";
        "from_secs" ];
      steps = [ (Expect, "temp dir");
        (Assert_eq, "sibling_event.is_err(), true");
        (Expect, "write missing file");
        (Expect, "missing file change timeout");
        (Expect, "missing file change");
        (Assert_eq, "event, FileWatcherEvent { paths: vec![missing_file], }") ] }
  let missing_file_watch_reports_requested_path_when_parent_delete_event_arrives () : scenario =
    { name = "missing_file_watch_reports_requested_path_when_parent_delete_event_arrives";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "new";
        "noop";
        "let";
        "add_subscriber";
        "register_path";
        "clone";
        "send_paths_for_test";
        "into";
        "timeout";
        "from_secs";
        "recv";
        "remove_file" ];
      steps = [ (Expect, "temp dir");
        (Expect, "write missing file");
        (Expect, "created event timeout");
        (Expect, "created event");
        (Assert_eq, "created, FileWatcherEvent { paths: vec![missing_file.clone()], }");
        (Expect, "remove missing file");
        (Expect, "deleted event timeout");
        (Expect, "deleted event");
        (Assert_eq, "deleted, FileWatcherEvent { paths: vec![missing_file], }") ] }
  let missing_directory_watch_moves_to_created_directory_for_child_events () : scenario =
    { name = "missing_directory_watch_moves_to_created_directory_for_child_events";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "new";
        "noop";
        "let";
        "add_subscriber";
        "register_path";
        "clone";
        "watch_counts_for_test";
        "create_dir";
        "send_paths_for_test";
        "into";
        "timeout";
        "from_secs";
        "recv" ];
      steps = [ (Expect, "temp dir");
        (Assert_eq, "watcher.watch_counts_for_test(temp_dir.path()), Some((1, 0))");
        (Assert_eq, "watcher.watch_counts_for_test(&skills_dir), None");
        (Expect, "create skills dir");
        (Expect, "created dir event timeout");
        (Expect, "created dir event");
        (Assert_eq, "created, FileWatcherEvent { paths: vec![skills_dir.clone()], }");
        (Assert_eq, "watcher.watch_counts_for_test(temp_dir.path()), None");
        (Assert_eq, "watcher.watch_counts_for_test(&skills_dir), Some((1, 0))");
        (Expect, "write skill file");
        (Expect, "changed child event timeout");
        (Expect, "changed child event");
        (Assert_eq, "changed_child, FileWatcherEvent { paths: vec![skill_file], }") ] }
  let spawn_event_loop_filters_non_mutating_events () : scenario =
    { name = "spawn_event_loop_filters_non_mutating_events";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "noop";
        "let";
        "add_subscriber";
        "register_path";
        "path";
        "unbounded_channel";
        "spawn_event_loop_for_test";
        "send";
        "notify_event";
        "expect";
        "timeout";
        "recv";
        "is_err";
        "from_secs" ];
      steps = [ (Expect, "send access event");
        (Assert_eq, "blocked.is_err(), true");
        (Expect, "send create event");
        (Expect, "create event timeout");
        (Expect, "create event");
        (Assert_eq, "event, FileWatcherEvent { paths: vec![path(\"/tmp/skills/SKILL.md\")], }") ] }
  let dropping_live_watcher_releases_inner_watcher () : scenario =
    { name = "dropping_live_watcher_releases_inner_watcher";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "downgrade";
        "as_ref";
        "drop";
        "upgrade";
        "is_none" ];
      steps = [ (Expect, "watcher");
        (Expect, "watcher inner");
        (Assert_eq, "weak_inner.upgrade().is_none(), true") ] }
  let registration_reports_success_for_new_and_shared_watches () : scenario =
    { name = "registration_reports_success_for_new_and_shared_watches";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "new";
        "let";
        "add_subscriber";
        "path";
        "to_path_buf";
        "join";
        "register_path";
        "clone";
        "registration_succeeded";
        "drop";
        "watch_counts_for_test" ];
      steps = [ (Assert, "first.registration_succeeded(), \"new watch for {path:?}\"");
        (Assert, "shared.registration_succeeded(), \"shared watch for {path:?}\"");
        (Assert_eq, "watcher.watch_counts_for_test(directory.path()), Some((1, 0))");
        (Assert_eq, "watcher.watch_counts_for_test(directory.path()), None") ] }
  let registration_reports_missing_os_watches () : scenario =
    { name = "registration_reports_missing_os_watches";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "path";
        "canonicalize";
        "join";
        "create_dir";
        "new";
        "let";
        "add_subscriber";
        "clone";
        "iter";
        "map";
        "register_paths";
        "registration_succeeded";
        "register_path";
        "as_ref";
        "ok_or";
        "lock";
        "map_err";
        "from";
        "drop" ];
      steps = [ (Assert, "!watcher.register_paths(subscriber.id, &registrations)");
        (Assert, "!repeated.registration_succeeded()");
        (Assert, "successful.registration_succeeded()");
        (Assert_eq, "inner.watched_paths, HashMap::from([(watched.clone(), RecursiveMode::Recursive)])");
        (Assert_eq, "watcher.watch_counts_for_test(&missing), None");
        (Assert_eq, "watcher.watch_counts_for_test(&watched), None") ] }
  let noop_registration_reports_failure () : scenario =
    { name = "noop_registration_reports_failure";
      source = "file-watcher/src/file_watcher_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "new";
        "noop";
        "let";
        "add_subscriber";
        "register_path";
        "path";
        "to_path_buf";
        "registration_succeeded";
        "drop";
        "watch_counts_for_test" ];
      steps = [ (Assert, "!registration.registration_succeeded()");
        (Assert_eq, "watcher.watch_counts_for_test(directory.path()), None") ] }
end
let all_scenarios : scenario list =
  [ FileSearchSrcLibTests.verify_score_is_none_for_non_match ();
    FileSearchSrcLibTests.tie_breakers_sort_by_path_when_scores_equal ();
    FileSearchSrcLibTests.matching_filenames_survive_the_path_result_limit ();
    FileSearchSrcLibTests.highlights_use_scalar_offsets_for_basename_and_full_path_matches ();
    FileSearchSrcLibTests.overlapping_roots_share_result_slots_by_path ();
    FileSearchSrcLibTests.file_name_from_path_uses_basename ();
    FileSearchSrcLibTests.file_name_from_path_falls_back_to_full_path ();
    FileSearchSrcLibTests.wait_for_updates_at_least ();
    FileSearchSrcLibTests.create_temp_tree ();
    FileSearchSrcLibTests.session_scanned_file_count_is_monotonic_across_queries ();
    FileSearchSrcLibTests.session_streams_updates_before_walk_complete ();
    FileSearchSrcLibTests.session_accepts_query_updates_after_walk_complete ();
    FileSearchSrcLibTests.session_emits_complete_when_query_changes_with_no_matches ();
    FileSearchSrcLibTests.dropping_session_does_not_cancel_siblings_with_shared_cancel_flag ();
    FileSearchSrcLibTests.session_emits_updates_when_query_changes ();
    FileSearchSrcLibTests.run_returns_matches_for_query ();
    FileSearchSrcLibTests.run_returns_directory_matches_for_query ();
    FileSearchSrcLibTests.run_classifies_followed_directory_symlink_as_directory ();
    FileSearchSrcLibTests.cancellation_stops_an_active_walk_with_ignored_files ();
    FileSearchSrcLibTests.cancel_exits_run ();
    FileSearchSrcLibTests.parent_gitignore_outside_repo_does_not_hide_repo_files ();
    FileSearchSrcLibTests.git_repo_still_respects_local_gitignore_when_enabled ();
    FileSearchSrcMatcherTests.query_update_does_not_relabel_pending_matches ();
    FileWatcherSrcFileWatcherTests.notify_event ();
    FileWatcherSrcFileWatcherTests.staging_exclusion_preserves_the_live_side_of_a_rename ();
    FileWatcherSrcFileWatcherTests.staging_events_do_not_notify_or_move_unrelated_watches ();
    FileWatcherSrcFileWatcherTests.throttled_receiver_coalesces_within_interval ();
    FileWatcherSrcFileWatcherTests.throttled_receiver_flushes_pending_on_shutdown ();
    FileWatcherSrcFileWatcherTests.debounced_receiver_coalesces_each_event_batch ();
    FileWatcherSrcFileWatcherTests.debounced_receiver_flushes_pending_on_shutdown ();
    FileWatcherSrcFileWatcherTests.is_mutating_event_filters_non_mutating_event_kinds ();
    FileWatcherSrcFileWatcherTests.register_dedupes_by_path_and_scope ();
    FileWatcherSrcFileWatcherTests.watch_registration_drop_unregisters_paths ();
    FileWatcherSrcFileWatcherTests.subscriber_drop_unregisters_paths ();
    FileWatcherSrcFileWatcherTests.missing_path_registers_nearest_existing_parent ();
    FileWatcherSrcFileWatcherTests.deeply_missing_path_registers_nearest_existing_directory_ancestor ();
    FileWatcherSrcFileWatcherTests.receiver_closes_when_subscriber_drops ();
    FileWatcherSrcFileWatcherTests.recursive_registration_downgrades_to_non_recursive_after_drop ();
    FileWatcherSrcFileWatcherTests.native_watcher_reports_changes_after_unwatch_and_rewatch ();
    FileWatcherSrcFileWatcherTests.unregister_holds_state_lock_until_unwatch_finishes ();
    FileWatcherSrcFileWatcherTests.matching_subscribers_are_notified ();
    FileWatcherSrcFileWatcherTests.non_recursive_watch_ignores_grandchildren ();
    FileWatcherSrcFileWatcherTests.ancestor_events_notify_child_watches ();
    FileWatcherSrcFileWatcherTests.missing_file_watch_reports_requested_path_when_parent_changes ();
    FileWatcherSrcFileWatcherTests.missing_file_watch_reports_requested_path_when_parent_delete_event_arrives ();
    FileWatcherSrcFileWatcherTests.missing_directory_watch_moves_to_created_directory_for_child_events ();
    FileWatcherSrcFileWatcherTests.spawn_event_loop_filters_non_mutating_events ();
    FileWatcherSrcFileWatcherTests.dropping_live_watcher_releases_inner_watcher ();
    FileWatcherSrcFileWatcherTests.registration_reports_success_for_new_and_shared_watches ();
    FileWatcherSrcFileWatcherTests.registration_reports_missing_os_watches ();
    FileWatcherSrcFileWatcherTests.noop_registration_reports_failure () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
