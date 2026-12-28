(* Completeness deepening round 13 (2026-12-24, tools
   line): test-layer semantic 1:1 bodies for
   core/unified_exec (69 occurrences).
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
let bodied_occurrences = 69
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)
module CoreSrcUnifiedExecAsyncWatcherTests = struct
  let streaming_output_harness () : scenario =
    { name = "streaming_output_harness";
      source = "core/src/unified_exec/async_watcher_tests.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "let";
        "spawn_from_driver";
        "cfg";
        "new";
        "from_spawned";
        "make_session_and_context_with_rx";
        "for_test";
        "to_string";
        "clone";
        "output_handles" ];
      steps = [] }
  let steer_does_not_resume_one_shot_timeout () : scenario =
    { name = "steer_does_not_resume_one_shot_timeout";
      source = "core/src/unified_exec/async_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "streaming_output_harness";
        "pause";
        "from_secs";
        "collect_one_shot_output";
        "subscribe";
        "now";
        "pin";
        "poll";
        "is_pending";
        "advance";
        "register_retained";
        "on_user_steer";
        "default";
        "timeout";
        "is_err";
        "has_exited";
        "send";
        "to_vec";
        "drop";
        "expect" ];
      steps = [ (Assert, "futures::poll!(&mut collect).is_pending()");
        (Assert, "futures::poll!(&mut collect).is_pending()");
        (Assert, "tokio::time::timeout(budget * 2, &mut collect) .await .is_err()");
        (Assert, "!process.has_exited()");
        (Expect, "command should still be running");
        (Assert_eq, "output.to_bytes(), b\"done\"");
        (Assert_eq, "process.exit_code(), Some(0)");
        (Assert, "resumed.elapsed() >= budget - spent");
        (Assert_eq, "process.exit_code(), Some(124)") ] }
  let completed_output_preserves_bytes_before_subscription () : scenario =
    { name = "completed_output_preserves_bytes_before_subscription";
      source = "core/src/unified_exec/async_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "streaming_output_harness";
        "output_handles";
        "notified";
        "pin";
        "as_mut";
        "enable";
        "send";
        "to_vec";
        "collect_output_until_deadline";
        "now";
        "to_bytes";
        "start_streaming_output";
        "allow";
        "clone";
        "into";
        "spawn";
        "exit_watcher";
        "to_string";
        "drop";
        "expect" ];
      steps = [ (Assert_eq, "model_output.to_bytes(), b\"early\\n\"");
        (Expect, "send exit");
        (Assert_eq, "(item.status, item.exit_code, item.aggregated_output), ( CommandExecutionStatus::Completed, Some(0), Some(expected_output) )") ] }
  let streaming_output_preserves_multibyte_characters_across_chunks () : scenario =
    { name = "streaming_output_preserves_multibyte_characters_across_chunks";
      source = "core/src/unified_exec/async_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "streaming_output_harness";
        "start_streaming_output";
        "output_drained_notify";
        "notified";
        "pin";
        "send";
        "expect";
        "drop";
        "recv";
        "to_string";
        "as_bytes";
        "to_vec";
        "lock";
        "to_bytes_with_omission_marker";
        "try_recv";
        "is_err" ];
      steps = [ (Expect, "send UTF-8 lead byte");
        (Expect, "send UTF-8 continuation byte");
        (Expect, "send exit");
        (Expect, "receive output delta");
        (Panic, "\"expected ExecCommandOutputDelta\"");
        (Assert_eq, "delta, ExecCommandOutputDeltaEvent { call_id: \"streaming-output-test\".to_string(), stream: ExecOutputStream::Stdout, chunk: \"é\".as_bytes().to_vec(), }");
        (Assert_eq, "output_buffer .lock() .await .transcript .to_bytes_with_omission_marker(), \"é\".as_bytes()");
        (Assert, "rx_event.try_recv().is_err()") ] }
  let streaming_output_finishes_on_close_without_waiting_for_grace () : scenario =
    { name = "streaming_output_finishes_on_close_without_waiting_for_grace";
      source = "core/src/unified_exec/async_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "streaming_output_harness";
        "start_streaming_output";
        "output_drained_notify";
        "notified";
        "pin";
        "pause";
        "now";
        "send";
        "expect";
        "spawn";
        "sleep";
        "from_millis";
        "to_vec";
        "saturating_duration_since";
        "resume";
        "lock";
        "to_bytes_with_omission_marker" ];
      steps = [ (Expect, "send exit");
        (Expect, "send late output");
        (Assert, "elapsed >= Duration::from_millis(50) && elapsed < TRAILING_OUTPUT_GRACE, \"output close should finish before the grace fallback: {elapsed:?}\"");
        (Assert_eq, "output_buffer .lock() .await .transcript .to_bytes_with_omission_marker(), b\"LATE-OUTPUT-MARKER\\xc3\"") ] }
  let streaming_output_keeps_grace_as_fallback_without_close () : scenario =
    { name = "streaming_output_keeps_grace_as_fallback_without_close";
      source = "core/src/unified_exec/async_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "streaming_output_harness";
        "start_streaming_output";
        "output_drained_notify";
        "notified";
        "pin";
        "pause";
        "now";
        "send";
        "expect";
        "cancellation_token";
        "cancelled";
        "saturating_duration_since";
        "resume";
        "from_millis";
        "lock";
        "to_bytes_with_omission_marker";
        "try_recv";
        "to_string";
        "is_err" ];
      steps = [ (Expect, "send UTF-8 lead byte");
        (Expect, "send exit");
        (Assert, "elapsed >= TRAILING_OUTPUT_GRACE && elapsed <= TRAILING_OUTPUT_GRACE + Duration::from_millis(10), \"missing output close should use the grace fallback: {elapsed:?}\"");
        (Assert_eq, "output_buffer .lock() .await .transcript .to_bytes_with_omission_marker(), vec![0xc3]");
        (Expect, "receive final output delta");
        (Panic, "\"expected ExecCommandOutputDelta\"");
        (Assert_eq, "delta, ExecCommandOutputDeltaEvent { call_id: \"streaming-output-test\".to_string(), stream: ExecOutputStream::Stdout, chunk: vec![0xc3], }");
        (Assert, "rx_event.try_recv().is_err()") ] }
  let exit_watcher_waits_for_late_network_denial_before_classifying_end () : scenario =
    { name = "exit_watcher_waits_for_late_network_denial_before_classifying_end";
      source = "core/src/unified_exec/async_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "streaming_output_harness";
        "get_mut";
        "expect";
        "to_string";
        "start_streaming_output";
        "pause";
        "clone";
        "let";
        "channel";
        "spawn";
        "sleep";
        "from_millis";
        "pin";
        "send";
        "fail_and_terminate";
        "allow";
        "into";
        "make_mut";
        "exit_watcher";
        "now" ];
      steps = [ (Expect, "unshared test process");
        (Expect, "arm late denial");
        (Expect, "late denial armed");
        (Expect, "unshared test step");
        (Expect, "send exit");
        (Expect, "command end event");
        (Panic, "\"expected ItemCompleted\"");
        (Panic, "\"expected CommandExecution\"");
        (Assert_eq, "( item.status, item.exit_code, item.aggregated_output.as_deref() ), ( CommandExecutionStatus::Failed, Some(-1), Some(\"LATE_DENIAL\") )");
        (Assert_eq, "item.executor_environment_id.as_deref(), Some(\"at-launch\")");
        (Assert, "elapsed >= Duration::from_millis(10) && elapsed < TRAILING_OUTPUT_GRACE, \"completion should wait for denial without falling back to the output grace: {elapsed:?}\"") ] }
  let utf8_boundary_preserves_complete_characters () : scenario =
    { name = "utf8_boundary_preserves_complete_characters";
      source = "core/src/unified_exec/async_watcher_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "utf8_boundary";
        "as_bytes";
        "len" ];
      steps = [ (Assert_eq, "utf8_boundary(b\"hello\"), 5");
        (Assert_eq, "utf8_boundary(&bytes[..3]), 2");
        (Assert_eq, "utf8_boundary(bytes), bytes.len()");
        (Assert_eq, "utf8_boundary(&bytes[..len]), 0");
        (Assert_eq, "utf8_boundary(&[0xf0, 0x9f, 0x98, 0x80, 0xc3]), 4") ] }
  let utf8_boundary_batches_malformed_output () : scenario =
    { name = "utf8_boundary_batches_malformed_output";
      source = "core/src/unified_exec/async_watcher_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "utf8_boundary" ];
      steps = [ (Assert_eq, "utf8_boundary(&[0xff, b'a', b'b']), 3");
        (Assert_eq, "utf8_boundary(&[0xff, 0xc3]), 1");
        (Assert_eq, "utf8_boundary(&[0xff, 0xc3, 0xa9]), 3");
        (Assert_eq, "utf8_boundary(&[0xe0, 0x80]), 2");
        (Assert_eq, "utf8_boundary(b\"a\\xffbbb\"), 5") ] }
  let streaming_output_bounds_invalid_bytes () : scenario =
    { name = "streaming_output_bounds_invalid_bytes";
      source = "core/src/unified_exec/async_watcher_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "make_session_and_context_with_rx";
        "new";
        "to_string";
        "push";
        "to_vec";
        "finish";
        "try_recv" ];
      steps = [ (Panic, "\"expected ExecCommandOutputDelta\"");
        (Assert_eq, "chunks, vec![ b\"\\xff\\xff\\xff\\xff\\xff\\xff\".to_vec(), b\"\\xf0\\x9f\\x98\\x80\\xff\\xff\\xff\".to_vec(), ]") ] }
end
module CoreSrcUnifiedExecModTests = struct
  let test_session_and_turn () : scenario =
    { name = "test_session_and_turn";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "let";
        "make_session_and_context";
        "new" ];
      steps = [] }
  let shell_env () : scenario =
    { name = "shell_env";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "vars";
        "collect" ];
      steps = [] }
  let test_exec_request () : scenario =
    { name = "test_exec_request";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "permission_profile";
        "new";
        "effective_workspace_roots";
        "iter";
        "map";
        "expect" ];
      steps = [ (Expect, "test workspace roots are host-native") ] }
  let exec_command_with_tty () : scenario =
    { name = "exec_command_with_tty";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "reserve_process_id";
        "allow";
        "as_ref";
        "map_or_else";
        "clone";
        "join";
        "to_string";
        "test_exec_request";
        "shell_env";
        "new";
        "open_session_with_prepared_exec_env";
        "default";
        "resolve_env";
        "expect";
        "environment";
        "check_for_early_sandbox_denial";
        "for_test";
        "now";
        "has_exited";
        "exit_code" ];
      steps = [ (Expect, "turn environment");
        (Expect, "turn environment") ] }
  let subscribe_wake () : scenario =
    { name = "subscribe_wake";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "subscribe" ];
      steps = [] }
  let blocking_terminate_unified_process () : scenario =
    { name = "blocking_terminate_unified_process";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "let";
        "channel";
        "new";
        "from_exec_server_started";
        "to_string";
        "into";
        "check_for_early_sandbox_denial" ];
      steps = [] }
  let unified_exec_persists_across_requests () : scenario =
    { name = "unified_exec_persists_across_requests";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "skip_if_sandbox";
        "let";
        "test_session_and_turn";
        "allow";
        "clone";
        "exec_command";
        "expect";
        "list_background_terminals";
        "to_string";
        "into";
        "write_stdin";
        "truncated_output";
        "contains";
        "terminate_background_terminal";
        "is_empty" ];
      steps = [ (Expect, "expected process_id");
        (Assert_eq, "session.list_background_terminals().await, vec![BackgroundTerminalInfo { item_id: \"call\".to_string(), process_id: process_id.to_string(), command: \"bash -i\".to_string(), cwd: cwd.into(), }]");
        (Assert, "out_2 .truncated_output(DEFAULT_MAX_OUTPUT_TOKENS) .contains(\"codex\"), \"expected environment variable output\"");
        (Assert, "session.terminate_background_terminal(process_id).await");
        (Assert, "!session.terminate_background_terminal(process_id).await");
        (Assert, "session.list_background_terminals().await.is_empty()") ] }
  let multi_unified_exec_sessions () : scenario =
    { name = "multi_unified_exec_sessions";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "skip_if_sandbox";
        "let";
        "test_session_and_turn";
        "exec_command";
        "expect";
        "write_stdin";
        "sleep";
        "from_secs";
        "is_none";
        "truncated_output";
        "contains" ];
      steps = [ (Expect, "expected process id");
        (Assert, "out_2.process_id.is_none(), \"short command should not report a process id if it exits quickly\"");
        (Assert, "!out_2 .truncated_output(DEFAULT_MAX_OUTPUT_TOKENS) .contains(\"codex\"), \"short command should run in a fresh shell\"");
        (Expect, "expected process id");
        (Assert, "out_3 .truncated_output(DEFAULT_MAX_OUTPUT_TOKENS) .contains(\"codex\"), \"session should preserve state\"") ] }
  let failed_launch_releases_only_its_own_id () : scenario =
    { name = "failed_launch_releases_only_its_own_id";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "skip_if_sandbox";
        "let";
        "make_session_and_context_with_rx";
        "lock";
        "default";
        "new";
        "clone";
        "for_test";
        "to_string";
        "resolve_env";
        "parse";
        "prepare";
        "reserve_process_id";
        "pin";
        "exec_command";
        "close_unified_exec_processes";
        "expect";
        "recv";
        "effective_approval_id";
        "drop" ];
      steps = [ (Expect, "running terminal");
        (Panic, "\"launch ended before approval: {result:?}\"");
        (Assert, "denied.to_string().contains(\"test denial\"), \"{denied}\"");
        (Assert_eq, "response.exit_code, Some(42)");
        (Assert_ne, "process_id, pending_id");
        (Assert, "store.try_reserve(pending_id).is_some()") ] }
  let unified_exec_timeouts () : scenario =
    { name = "unified_exec_timeouts";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "skip_if_sandbox";
        "let";
        "test_session_and_turn";
        "exec_command";
        "expect";
        "write_stdin";
        "as_str";
        "truncated_output";
        "contains";
        "sleep";
        "from_secs" ];
      steps = [ (Expect, "expected process id");
        (Assert, "!out_2 .truncated_output(DEFAULT_MAX_OUTPUT_TOKENS) .contains(TEST_VAR_VALUE), \"timeout too short should yield incomplete output\"");
        (Assert, "out_3 .truncated_output(DEFAULT_MAX_OUTPUT_TOKENS) .contains(TEST_VAR_VALUE), \"subsequent poll should retrieve output\"") ] }
  let unified_exec_pause_blocks_yield_timeout () : scenario =
    { name = "unified_exec_pause_blocks_yield_timeout";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "skip_if_sandbox";
        "let";
        "test_session_and_turn";
        "register";
        "spawn";
        "sleep";
        "from_secs";
        "drop";
        "now";
        "exec_command";
        "elapsed";
        "truncated_output";
        "contains";
        "is_none" ];
      steps = [ (Assert, "started.elapsed() >= Duration::from_secs(2), \"pause should block the unified exec yield timeout\"");
        (Assert, "response .truncated_output(DEFAULT_MAX_OUTPUT_TOKENS) .contains(\"unified-exec-done\"), \"exec_command should wait for output after the pause lifts\"");
        (Assert, "response.process_id.is_none(), \"completed command should not leave a background process\"") ] }
  let reusing_completed_process_returns_unknown_process () : scenario =
    { name = "reusing_completed_process_returns_unknown_process";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "skip_if_sandbox";
        "let";
        "test_session_and_turn";
        "exec_command";
        "expect";
        "timeout";
        "from_secs";
        "write_stdin";
        "is_some";
        "expect_err";
        "lock";
        "is_empty" ];
      steps = [ (Expect, "expected process id");
        (Assert_eq, "err_id, process_id, \"process id should match request\"");
        (Panic, "\"expected UnknownProcessId, got {other:?}\"");
        (Assert, "session .services .unified_exec_manager .process_store .lock() .await .processes .is_empty()") ] }
  let terminating_initial_exec_command_rechecks_initial_response_state () : scenario =
    { name = "terminating_initial_exec_command_rechecks_initial_response_state";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "test_session_and_turn";
        "reserve_process_id";
        "channel";
        "new";
        "blocking_terminate_unified_process";
        "clone";
        "allow";
        "lock";
        "insert";
        "to_string";
        "into";
        "for_launch";
        "resolve_env";
        "expect";
        "downgrade";
        "now";
        "spawn";
        "terminate_background_terminal";
        "timeout" ];
      steps = [ (Expect, "turn environment");
        (Expect, "terminate should start");
        (Expect, "terminate signal sender should stay open");
        (Expect, "process should remain stored until initial response returns");
        (Expect, "terminate should finish");
        (Expect, "terminate task should not panic");
        (Assert, "terminated");
        (Assert, "!manager .process_store .lock() .await .processes .contains_key(&process_id)") ] }
  let terminating_during_stdin_poll_returns_exited_response () : scenario =
    { name = "terminating_during_stdin_poll_returns_exited_response";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "test_session_and_turn";
        "reserve_process_id";
        "channel";
        "new";
        "blocking_terminate_unified_process";
        "clone";
        "allow";
        "now";
        "from_secs";
        "lock";
        "insert";
        "to_string";
        "into";
        "for_launch";
        "resolve_env";
        "expect";
        "downgrade";
        "spawn";
        "write_stdin" ];
      steps = [ (Expect, "turn environment");
        (Expect, "poll should clone process handles");
        (Assert, "!process.cancellation_token().is_cancelled()");
        (Expect, "poll should finish");
        (Expect, "poll task should not panic");
        (Assert_eq, "(output.process_id, output.event_call_id.as_str()), (None, \"call\")");
        (Assert_eq, "manager .process_store .lock() .await .processes .contains_key(&process_id), reuse_id") ] }
  let completed_local_commands_preserve_exit_code () : scenario =
    { name = "completed_local_commands_preserve_exit_code";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "make_session_and_context";
        "allow";
        "clone";
        "test_exec_request";
        "to_string";
        "shell_env";
        "cfg";
        "tempdir";
        "path";
        "join";
        "from_bytes";
        "set_permissions";
        "from_mode";
        "symlink";
        "to_string_lossy";
        "as_ref";
        "build_exec_request";
        "to_owned";
        "read_only" ];
      steps = [ (Assert, "tokio::time::timeout(Duration::from_secs(2), exit_signal.cancelled()) .await .is_ok(), \"process did not report exit within timeout\"");
        (Assert, "process.has_exited()");
        (Assert_eq, "process.exit_code(), Some(17)") ] }
  let unified_exec_uses_remote_exec_server_when_configured () : scenario =
    { name = "unified_exec_uses_remote_exec_server_when_configured";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "skip_if_sandbox";
        "skip_if_no_remote_env";
        "remote_test_env";
        "let";
        "make_session_and_context";
        "test_exec_request";
        "to_string";
        "cwd";
        "clone";
        "shell_env";
        "default";
        "open_session_with_prepared_exec_env";
        "environment";
        "sleep";
        "from_millis";
        "collect_output_until_deadline";
        "output_handles";
        "now";
        "to_bytes_with_omission_marker";
        "from_utf8_lossy" ];
      steps = [ (Assert, "String::from_utf8_lossy(&collected).contains(\"remote-unified-exec\")") ] }
  let stdin_approval_preserves_the_reviewed_terminal () : scenario =
    { name = "stdin_approval_preserves_the_reviewed_terminal";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "skip_if_sandbox";
        "let";
        "make_session_and_context_with_auth_and_config_and_rx";
        "from_api_key";
        "new";
        "enable";
        "unwrap";
        "allow_any";
        "lock";
        "default";
        "exec_command";
        "expect";
        "parse";
        "get_mut";
        "for_launch";
        "resolve_env";
        "to_string";
        "clone";
        "resolve_terminal";
        "timeout" ];
      steps = [ (Expect, "running terminal");
        (Expect, "turn environment");
        (Assert_eq, "original.environment_id, \"unselected-executor\"");
        (Assert, "matches!(denied, Err(UnifiedExecError::StdinApproval(ToolError::Rejected(reason))) if reason.contains(\"select it before retrying\"))");
        (Assert, "matches!( write_stdin(&session, &turn, process_id, input, /*yield_time_ms*/ 250).await, Err(UnifiedExecError::StdinApproval(ToolError::Rejected(reason))) if reason.contains(\"select it before retrying\") )");
        (Assert_eq, "( approval.call_id.as_str(), approval.approval_id.as_deref(), approval.cwd ), (\"call\", Some(\"write\"), cwd.clone().into())");
        (Assert, "original .process .interaction_lock() .try_lock_owned() .is_err()");
        (Assert, "matches!(result, Err(UnifiedExecError::StdinApproval(_)))");
        (Assert, "output.contains(\"received:accepted\"), \"{output}\"");
        (Assert, "!output.contains(\"received:rejected\"), \"{output}\"");
        (Assert, "matches!(result, Err(UnifiedExecError::UnknownProcessId { process_id: id }) if id == process_id)");
        (Assert, "original.process.interaction_lock().try_lock_owned().is_ok()");
        (Assert, "matches!(stale, Err(UnifiedExecError::UnknownProcessId { process_id: id }) if id == process_id)");
        (Assert, "session.terminate_background_terminal(process_id).await") ] }
  let stdin_approval_observes_strict_review_enabled_while_queued () : scenario =
    { name = "stdin_approval_observes_strict_review_enabled_while_queued";
      source = "core/src/unified_exec/mod_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "skip_if_sandbox";
        "let";
        "make_session_and_context_with_auth_and_config_and_rx";
        "from_api_key";
        "new";
        "enable";
        "unwrap";
        "exec_command";
        "expect";
        "resolve_terminal";
        "clone";
        "for_test";
        "to_string";
        "interaction_lock";
        "lock_owned";
        "pin";
        "write_stdin";
        "from_waker";
        "noop_waker_ref";
        "as_mut" ];
      steps = [ (Expect, "running terminal");
        (Assert, "queued.as_mut().poll(&mut task_context).is_pending()");
        (Assert, "matches!( queued.await, Err(UnifiedExecError::StdinApproval(ToolError::Rejected(reason))) if reason.contains(\"NUL byte\") )");
        (Assert, "session.terminate_background_terminal(process_id).await") ] }
end
module CoreSrcUnifiedExecOneshotTests = struct
  let dropping_a_published_one_shot_uses_normal_termination () : scenario =
    { name = "dropping_a_published_one_shot_uses_normal_termination";
      source = "core/src/unified_exec/oneshot_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "remote_process_with_cleanup";
        "new";
        "from_secs";
        "publish_process";
        "drop";
        "into_inner";
        "expect";
        "recv" ];
      steps = [ (Expect, "one-shot should own the process");
        (Assert_eq, "observed.recv().await, Some(Cleanup::Terminate)");
        (Assert_eq, "observed.recv().await, None") ] }
end
module CoreSrcUnifiedExecProcessManagerTests = struct
  let unified_exec_env_injects_defaults () : scenario =
    { name = "unified_exec_env_injects_defaults";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "apply_unified_exec_env";
        "new";
        "from";
        "to_string" ];
      steps = [ (Assert_eq, "env, expected") ] }
  let unified_exec_env_overrides_existing_values () : scenario =
    { name = "unified_exec_env_overrides_existing_values";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new";
        "insert";
        "to_string";
        "apply_unified_exec_env";
        "get" ];
      steps = [ (Assert_eq, "env.get(\"NO_COLOR\"), Some(&\"1\".to_string())");
        (Assert_eq, "env.get(\"PATH\"), Some(&\"/usr/bin\".to_string())") ] }
  let deterministic_process_ids_are_not_reused_after_release () : scenario =
    { name = "deterministic_process_ids_are_not_reused_after_release";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "default";
        "reserve_process_id" ];
      steps = [ (Assert_eq, "(first, second), (1000, 1001)") ] }
  let deterministic_process_ids_are_not_reused_after_removal () : scenario =
    { name = "deterministic_process_ids_are_not_reused_after_removal";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "remote_terminal";
        "lock";
        "try_reserve";
        "is_none";
        "release_process";
        "reserve_process_id" ];
      steps = [ (Assert, "manager .process_store .lock() .await .try_reserve(first) .is_none()");
        (Assert_eq, "(first, second), (1000, 1001)") ] }
  let env_overlay_for_exec_server_keeps_runtime_changes_only () : scenario =
    { name = "env_overlay_for_exec_server_keeps_runtime_changes_only";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from";
        "to_string";
        "env_overlay_for_exec_server" ];
      steps = [ (Assert_eq, "env_overlay_for_exec_server(&request_env, &local_policy_env), HashMap::from([ (\"PATH\".to_string(), \"/sandbox-path\".to_string()), (\"CODEX_THREAD_ID\".to_string(), \"thread-1\".to_string()), ( CODEX_VERSION_ENV_VAR.to_string(), \"client-version\".to_string() ), ( CODEX_PERMISSION_PROFILE_ENV_VAR.to_string(), \"current-profile\".to_string(), ), ( codex_apply_patch::CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS_ENV_VAR.to_string(), \"1\".to_string(), ), ( \"CODEX_SANDBOX_NETWORK_DISABLED\".to_string(), \"1\".to_string() ), ])") ] }
  let exec_env_policy_excludes_non_inheritable_and_runtime_variables () : scenario =
    { name = "exec_env_policy_excludes_non_inheritable_and_runtime_variables";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from";
        "to_string";
        "default";
        "exec_env_policy_from_shell_policy";
        "new" ];
      steps = [ (Assert_eq, "exec_env_policy_from_shell_policy(&policy), codex_exec_server::ExecEnvPolicy { inherit: policy.inherit, ignore_default_excludes: policy.ignore_default_excludes, exclude: vec![ CODEX_PERMISSION_PROFILE_ENV_VAR.to_string(), CODEX_VERSION_ENV_VAR.to_string(), codex_apply_patch::CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS_ENV_VAR.to_string(), PLUGIN_METRICS_OUTPUT_ENV_VAR.to_string(), ], r#set: HashMap::from([(\"KEEP\".to_string(), \"value\".to_string())]), include_only: Vec::new(), }") ] }
  let exec_server_params_use_path_uri_and_env_policy_overlay_contract () : scenario =
    { name = "exec_server_params_use_path_uri_and_env_policy_overlay_contract";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "parse";
        "expect";
        "default";
        "to_string";
        "new";
        "clone";
        "from";
        "from_sandbox_exec_request";
        "exec_server_params_for_request";
        "params_for_request";
        "as_str";
        "is_some";
        "remove";
        "from_permission_profile";
        "sandbox_policy_cwd";
        "as_ref";
        "map";
        "requests_transparent_tcp";
        "cfg";
        "and_then" ];
      steps = [ (Expect, "policy cwd");
        (Expect, "command cwd");
        (Expect, "exec request");
        (Assert_ne, "params.process_id, params_for_request(&request).process_id");
        (Assert_eq, "params.metadata, None");
        (Assert, "params.enforce_managed_network");
        (Assert_eq, "params.managed_network, Some(ManagedNetworkSandboxContext { transparent_tcp: false, ..managed_network })");
        (Assert, "params.env_policy.is_some()");
        (Assert_eq, "params.env, HashMap::from([ (\"PATH\".to_string(), \"/sandbox-path\".to_string()), (\"CODEX_THREAD_ID\".to_string(), \"thread-1\".to_string()), ( \"HTTP_PROXY\".to_string(), \"http://127.0.0.1:43123\".to_string(), ), (\"CODEX_NETWORK_PROXY_ACTIVE\".to_string(), \"1\".to_string(),), ])");
        (Assert_eq, "params_for_request(&request).env, snapshot_env");
        (Assert_eq, "first.cwd, command_cwd");
        (Assert_eq, "first.sandbox.as_ref().map(|sandbox| &sandbox.cwd), Some(&policy_cwd)");
        (Assert_eq, "first.requests_transparent_tcp(), cfg!(target_os = \"linux\")");
        (Assert_eq, "first .sandbox .as_ref() .and_then(|sandbox| sandbox.windows_sandbox_proxy_settings_mode), Some(codex_sandboxing::WindowsSandboxProxySettingsMode::Preserve)");
        (Assert, "first.process_id.as_str().starts_with(\"123-\")");
        (Assert, "second.process_id.as_str().starts_with(\"123-\")");
        (Assert_ne, "first.process_id, second.process_id");
        (Assert, "params_for_request(&request).requests_transparent_tcp()");
        (Assert, "proxy.enabled");
        (Assert, "!proxy.transparent_tcp") ] }
  let initial_exec_yield_time_uses_windows_floor () : scenario =
    { name = "initial_exec_yield_time_uses_windows_floor";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "clamp_yield_time" ];
      steps = [ (Assert_eq, "clamp_yield_time(/*yield_time_ms*/ 1_000), crate::unified_exec::WINDOWS_INITIAL_EXEC_YIELD_TIME_FLOOR_MS");
        (Assert_eq, "clamp_yield_time(/*yield_time_ms*/ 2_000), crate::unified_exec::WINDOWS_INITIAL_EXEC_YIELD_TIME_FLOOR_MS");
        (Assert_eq, "clamp_yield_time(/*yield_time_ms*/ 5_000), crate::unified_exec::WINDOWS_INITIAL_EXEC_YIELD_TIME_FLOOR_MS");
        (Assert_eq, "clamp_yield_time(/*yield_time_ms*/ 10_000), 10_000");
        (Assert_eq, "clamp_yield_time(/*yield_time_ms*/ above_max_yield_time_ms), crate::unified_exec::MAX_YIELD_TIME_MS") ] }
  let initial_exec_yield_time_has_no_platform_floor () : scenario =
    { name = "initial_exec_yield_time_has_no_platform_floor";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "clamp_yield_time" ];
      steps = [ (Assert_eq, "clamp_yield_time(/*yield_time_ms*/ 1_000), 1_000");
        (Assert_eq, "clamp_yield_time(/*yield_time_ms*/ 1), crate::unified_exec::MIN_YIELD_TIME_MS") ] }
  let output_collection_stays_bounded_across_repeated_drains () : scenario =
    { name = "output_collection_stays_bounded_across_repeated_drains";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "default";
        "collect_output_until_deadline";
        "now";
        "from_secs";
        "pin";
        "lock";
        "push_chunk";
        "notify_waiters";
        "poll";
        "as_mut";
        "is_pending";
        "total_bytes";
        "cancel" ];
      steps = [ (Assert, "futures::poll!(collect.as_mut()).is_pending()");
        (Assert_eq, "output.output_buffer.lock().await.pending.total_bytes(), 0");
        (Assert, "futures::poll!(collect.as_mut()).is_pending()");
        (Assert_eq, "collect.await, expected");
        (Assert_eq, "output.output_buffer.lock().await.transcript, expected") ] }
  let output_collection_preserves_omissions_from_drained_buffer () : scenario =
    { name = "output_collection_preserves_omissions_from_drained_buffer";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "default";
        "push_chunk";
        "new";
        "cancel";
        "collect_output_until_deadline";
        "now";
        "from_secs" ];
      steps = [ (Assert_eq, "collected, expected") ] }
  let network_denial_fallback_message_names_sandbox_network_proxy () : scenario =
    { name = "network_denial_fallback_message_names_sandbox_network_proxy";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "network_denial_message" ];
      steps = [ (Assert_eq, "message, \"Network access was denied by the Codex sandbox network proxy.\"") ] }
  let late_network_denial_grace_observes_cancellation_after_exit () : scenario =
    { name = "late_network_denial_grace_observes_cancellation_after_exit";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "make_session_and_context";
        "new";
        "make_mut";
        "resolve_env";
        "expect";
        "clone";
        "create_for_tests";
        "into";
        "to_string";
        "config_mut";
        "legacy";
        "workspace_write";
        "environment_policy_from_config";
        "default";
        "from_ready";
        "begin_network_approval";
        "plain";
        "cwd";
        "permission_profile" ];
      steps = [ (Expect, "default environment");
        (Expect, "remote environment");
        (Expect, "build network proxy");
        (Expect, "network approval");
        (Expect, "remote policy callback");
        (Assert, "futures::poll!(&mut finish).is_pending()");
        (Assert, "futures::poll!(&mut finish).is_pending()");
        (Expect, "blocked request must describe the denied host");
        (Assert_eq, "finish.await, Err(expected)");
        (Assert_eq, "futures::poll!(&mut finish), std::task::Poll::Ready(Ok(()))") ] }
  let remote_terminal () : scenario =
    { name = "remote_terminal";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "let";
        "make_session_and_context_with_rx";
        "new";
        "clone";
        "for_test";
        "to_string";
        "resolve_env";
        "expect";
        "remote_process_with_cleanup";
        "reserve_process_id";
        "start_streaming_output";
        "handoff_to_exit_watcher";
        "lock";
        "cwd";
        "for_launch";
        "now";
        "output_handles";
        "resolve_terminal";
        "unwrap" ];
      steps = [ (Expect, "default environment") ] }
  let accepted_terminal_input_starts_the_output_window_immediately () : scenario =
    { name = "accepted_terminal_input_starts_the_output_window_immediately";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "remote_terminal";
        "pin";
        "write_stdin";
        "model_info";
        "into";
        "now";
        "poll";
        "is_pending";
        "output_handles";
        "lock";
        "push_chunk";
        "notify_waiters";
        "unwrap";
        "elapsed";
        "from";
        "release_process" ];
      steps = [ (Assert, "futures::poll!(&mut write).is_pending()");
        (Assert, "futures::poll!(&mut write).is_pending()");
        (Assert_eq, "started.elapsed(), response.wall_time");
        (Assert_eq, "response.raw_output, CapturedStream::from(\"reply\")");
        (Assert_eq, "response.process_id, Some(terminal.process_id)") ] }
  let cancelled_write_after_remote_exit_preserves_output_and_normal_cleanup () : scenario =
    { name = "cancelled_write_after_remote_exit_preserves_output_and_normal_cleanup";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "remote_terminal";
        "matches";
        "output_handles";
        "lock";
        "push_chunk";
        "model_info";
        "into";
        "cancel";
        "write_stdin";
        "request";
        "unwrap";
        "from";
        "release_process";
        "drop";
        "recv" ];
      steps = [ (Assert, "matches!( process.write(b\"input\").await, Err(UnifiedExecError::WriteToStdin) )");
        (Assert, "matches!(write, Err(UnifiedExecError::Cancelled)), \"{write:?}\"");
        (Assert_eq, "poll.raw_output, CapturedStream::from(\"final output\")");
        (Assert_eq, "observed.recv().await, Some(Cleanup::Terminate)");
        (Assert_eq, "observed.recv().await, None") ] }
  let failed_initial_end_for_unstored_process_uses_fallback_output () : scenario =
    { name = "failed_initial_end_for_unstored_process_uses_fallback_output";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "make_session_and_context_with_rx";
        "new";
        "clone";
        "for_test";
        "to_string";
        "resolve_env";
        "expect";
        "parse";
        "prepare";
        "reserve_process_id";
        "default";
        "lock";
        "push_chunk";
        "remote_process";
        "emit_failed_initial_exec_end_if_unstored";
        "from_millis";
        "timeout";
        "from_secs";
        "recv" ];
      steps = [ (Expect, "default environment");
        (Expect, "parse command");
        (Expect, "prepare command");
        (Expect, "timed out waiting for failed command execution item");
        (Expect, "event channel closed");
        (Panic, "\"expected ItemCompleted event\"");
        (Panic, "\"expected CommandExecution item\"");
        (Assert_eq, "item.id, \"call-unified-denied\"");
        (Assert_eq, "item.executor_environment_id.as_deref(), Some(\"executor\")");
        (Assert_eq, "item.sandbox_type, Some(codex_protocol::sandbox::SandboxType::WindowsMxc)");
        (Assert_eq, "item.status, codex_protocol::items::CommandExecutionStatus::Failed");
        (Assert_eq, "item.exit_code, Some(-1)");
        (Assert_eq, "item.process_id, Some(request.reservation.id.to_string())");
        (Assert_eq, "item.aggregated_output.as_deref(), Some(\"PRE_DENIAL_MARKER\\nNetwork access denied\")") ] }
  let pruning_prefers_exited_processes_outside_recently_used () : scenario =
    { name = "pruning_prefers_exited_processes_outside_recently_used";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "now";
        "from_secs";
        "process_id_to_prune_from_meta" ];
      steps = [ (Assert_eq, "candidate, Some(2)") ] }
  let pruning_falls_back_to_lru_when_no_exited () : scenario =
    { name = "pruning_falls_back_to_lru_when_no_exited";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "now";
        "from_secs";
        "process_id_to_prune_from_meta" ];
      steps = [ (Assert_eq, "candidate, Some(1)") ] }
  let pruning_protects_recent_processes_even_if_exited () : scenario =
    { name = "pruning_protects_recent_processes_even_if_exited";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "now";
        "from_secs";
        "process_id_to_prune_from_meta" ];
      steps = [ (Assert_eq, "candidate, Some(1)") ] }
  let pruning_does_not_evict_live_process_while_exited_process_is_finalizing () : scenario =
    { name = "pruning_does_not_evict_live_process_while_exited_process_is_finalizing";
      source = "core/src/unified_exec/process_manager_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "make_session_and_context";
        "new";
        "remote_process";
        "terminate_confirmed";
        "expect";
        "interaction_lock";
        "lock_owned";
        "now";
        "parse";
        "default";
        "try_from";
        "insert";
        "clone";
        "to_string";
        "for_launch";
        "resolve_env";
        "from_secs";
        "prune_processes_if_needed";
        "map" ];
      steps = [ (Expect, "exited process should terminate");
        (Expect, "test cwd should be valid");
        (Expect, "process cap should fit in i32");
        (Expect, "turn environment");
        (Assert_eq, "(pruned.map(|entry| entry.process_id), store.processes.len()), (None, MAX_UNIFIED_EXEC_PROCESSES)") ] }
end
module CoreSrcUnifiedExecProcessTests = struct
  let subscribe_wake () : scenario =
    { name = "subscribe_wake";
      source = "core/src/unified_exec/process_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "subscribe" ];
      steps = [] }
  let dropping_remote_start_during_exit_grace_abandons_it_once () : scenario =
    { name = "dropping_remote_start_during_exit_grace_abandons_it_once";
      source = "core/src/unified_exec/process_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "remote_start";
        "from_exec_server_started";
        "pin";
        "check_for_early_sandbox_denial";
        "poll";
        "is_pending";
        "drop";
        "recv" ];
      steps = [ (Assert, "futures::poll!(&mut starting).is_pending()");
        (Assert_eq, "observed.recv().await, Some(Cleanup::AbandonStart)");
        (Assert_eq, "observed.recv().await, None") ] }
  let dropping_explicitly_abandoned_remote_start_does_not_clean_up_twice () : scenario =
    { name = "dropping_explicitly_abandoned_remote_start_does_not_clean_up_twice";
      source = "core/src/unified_exec/process_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "remote_process_with_cleanup";
        "abandon_start";
        "try_recv";
        "drop";
        "recv" ];
      steps = [ (Assert_eq, "observed.try_recv(), Ok(Cleanup::AbandonStart)");
        (Assert_eq, "observed.recv().await, None") ] }
  let remote_write_unknown_process_marks_process_exited () : scenario =
    { name = "remote_write_unknown_process_marks_process_exited";
      source = "core/src/unified_exec/process_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "remote_process";
        "expect_err";
        "matches";
        "has_exited" ];
      steps = [ (Assert, "matches!(err, UnifiedExecError::WriteToStdin)");
        (Assert, "process.has_exited()") ] }
  let remote_write_closed_stdin_marks_process_exited () : scenario =
    { name = "remote_write_closed_stdin_marks_process_exited";
      source = "core/src/unified_exec/process_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "remote_process";
        "expect_err";
        "matches";
        "has_exited" ];
      steps = [ (Assert, "matches!(err, UnifiedExecError::WriteToStdin)");
        (Assert, "process.has_exited()") ] }
  let fail_and_terminate_preserves_failure_message () : scenario =
    { name = "fail_and_terminate_preserves_failure_message";
      source = "core/src/unified_exec/process_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "remote_process";
        "fail_and_terminate";
        "to_string";
        "matches";
        "terminate_confirmed";
        "expect";
        "has_exited";
        "exit_code";
        "failure_message" ];
      steps = [ (Assert, "matches!( process.write(b\"hello\").await, Err(UnifiedExecError::WriteToStdin) )");
        (Expect, "terminate should succeed");
        (Assert_eq, "( process.has_exited(), process.exit_code(), process.failure_message() ), (true, None, Some(\"network denied\".to_string()))") ] }
  let remote_lifecycle_updates_preserve_recovered_exit_state () : scenario =
    { name = "remote_lifecycle_updates_preserve_recovered_exit_state";
      source = "core/src/unified_exec/process_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "channel";
        "from_exec_server_started";
        "new";
        "to_string";
        "into";
        "from";
        "unbounded_channel";
        "check_for_early_sandbox_denial";
        "expect";
        "output_handles";
        "cancel";
        "matches";
        "cancelled";
        "fail_and_terminate";
        "terminate_confirmed";
        "has_exited";
        "exit_code";
        "failure_message";
        "check_for_sandbox_denial_with_text" ];
      steps = [ (Expect, "remote process should start");
        (Assert, "matches!( process.write(b\"hello\").await, Err(UnifiedExecError::WriteToStdin) )");
        (Assert, "matches!( process.write(b\"hello\").await, Err(UnifiedExecError::WriteToStdin) )");
        (Expect, "terminate should succeed");
        (Assert_eq, "( process.has_exited(), process.exit_code(), process.failure_message() ), (true, Some(exit_code), Some(\"network denied\".to_string()))");
        (Assert, "matches!( process .check_for_sandbox_denial_with_text(\"unrelated output\") .await, Err(UnifiedExecError::SandboxDenied { .. }) )") ] }
  let remote_terminate_confirmed_updates_state_on_success_only () : scenario =
    { name = "remote_terminate_confirmed_updates_state_on_success_only";
      source = "core/src/unified_exec/process_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "remote_process";
        "to_string";
        "terminate_confirmed";
        "expect_err";
        "matches";
        "has_exited";
        "expect" ];
      steps = [ (Assert, "matches!(err, UnifiedExecError::ProcessFailed { .. })");
        (Assert, "!process.has_exited()");
        (Expect, "terminate should succeed");
        (Assert, "process.has_exited()") ] }
  let remote_process_preserves_executor_sandbox_type () : scenario =
    { name = "remote_process_preserves_executor_sandbox_type";
      source = "core/src/unified_exec/process_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "remote_process";
        "sandbox_type" ];
      steps = [ (Assert_eq, "process.sandbox_type(), sandbox_type") ] }
  let closed_output_is_classified_without_waiting_for_more_output () : scenario =
    { name = "closed_output_is_classified_without_waiting_for_more_output";
      source = "core/src/unified_exec/process_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "remote_process";
        "output_handles";
        "lock";
        "push_chunk";
        "terminate_confirmed";
        "expect";
        "cancelled";
        "now";
        "check_for_sandbox_denial";
        "elapsed";
        "matches" ];
      steps = [ (Expect, "terminate");
        (Assert_eq, "start.elapsed(), std::time::Duration::ZERO");
        (Expect, "unsandboxed failure is not a sandbox denial");
        (Assert, "matches!( result, Err(UnifiedExecError::SandboxDenied { .. }) )") ] }
  let output_closing_during_denial_check_wakes_without_timeout () : scenario =
    { name = "output_closing_during_denial_check_wakes_without_timeout";
      source = "core/src/unified_exec/process_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "remote_process";
        "output_handles";
        "lock";
        "push_chunk";
        "check_for_sandbox_denial";
        "pin";
        "now";
        "poll";
        "as_mut";
        "is_pending";
        "terminate_confirmed";
        "expect";
        "elapsed";
        "matches" ];
      steps = [ (Assert, "futures::poll!(check.as_mut()).is_pending()");
        (Expect, "terminate");
        (Assert_eq, "start.elapsed(), std::time::Duration::ZERO");
        (Expect, "unsandboxed failure is not a sandbox denial");
        (Assert, "matches!( result, Err(UnifiedExecError::SandboxDenied { .. }) )") ] }
  let open_output_preserves_denial_context_timeout () : scenario =
    { name = "open_output_preserves_denial_context_timeout";
      source = "core/src/unified_exec/process_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "remote_process";
        "now";
        "check_for_sandbox_denial";
        "expect";
        "elapsed";
        "from_millis" ];
      steps = [ (Expect, "running process is not a sandbox denial");
        (Assert_eq, "start.elapsed(), std::time::Duration::from_millis(20)") ] }
end
module CoreSrcUnifiedExecStdinApprovalTests = struct
  let reduced_permissions_require_review () : scenario =
    { name = "reduced_permissions_require_review";
      source = "core/src/unified_exec/stdin_approval_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "terminal_permissions";
        "read_only";
        "review_requirement";
        "approval_reason" ];
      steps = [ (Assert_eq, "permissions.review_requirement(&current.policy, &baseline), Ok(expected)");
        (Assert_snapshot, "\"reduced_permissions\", permissions.approval_reason(expected)?") ] }
  let proxy_bypass_requires_review_even_when_permissions_match () : scenario =
    { name = "proxy_bypass_requires_review_even_when_permissions_match";
      source = "core/src/unified_exec/stdin_approval_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "terminal_permissions";
        "review_requirement";
        "approval_reason" ];
      steps = [ (Assert_eq, "permissions.review_requirement(&permissions.policy, &baseline), Ok(expected)");
        (Assert_snapshot, "\"proxy_bypass\", permissions.approval_reason(expected)?") ] }
  let denied_reads_reject_file_system_changes_but_only_review_network_changes () : scenario =
    { name = "denied_reads_reject_file_system_changes_but_only_review_network_changes";
      source = "core/src/unified_exec/stdin_approval_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "read_only";
        "push";
        "new";
        "into";
        "from_runtime_permissions";
        "terminal_permissions";
        "review_requirement" ];
      steps = [ (Assert_eq, "permissions.review_requirement(&current.policy, &baseline), Err( \"this terminal cannot enforce the current denied-read restrictions; start a new terminal\" )");
        (Assert_eq, "permissions.review_requirement(&current.policy, &baseline), Ok(SandboxPermissions::RequireEscalated)") ] }
  let captured_network_changes_require_review () : scenario =
    { name = "captured_network_changes_require_review";
      source = "core/src/unified_exec/stdin_approval_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "make_session_and_context";
        "resolve_env";
        "expect";
        "clone";
        "config_mut";
        "legacy";
        "read_only";
        "default";
        "make_mut";
        "from_config_and_constraints";
        "permission_profile";
        "for_launch";
        "capture";
        "review_requirement";
        "approval_reason";
        "environment_policy_from_config" ];
      steps = [ (Expect, "environment");
        (Assert_eq, "permissions.review_requirement(&current, environment.permission_profile()), Ok(expected)");
        (Assert_snapshot, "\"network_mode\", permissions.approval_reason(expected)?");
        (Assert_eq, "permissions.review_requirement(&current, environment.permission_profile()), Ok(SandboxPermissions::RequireEscalated)") ] }
  let internal_grants_do_not_require_review_or_hide_agent_grants () : scenario =
    { name = "internal_grants_do_not_require_review_or_hide_agent_grants";
      source = "core/src/unified_exec/stdin_approval_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "make_session_and_context";
        "resolve_env";
        "expect";
        "clone";
        "config_mut";
        "legacy";
        "read_only";
        "from_value";
        "json";
        "join";
        "for_launch";
        "as_ref";
        "review_requirement";
        "permission_profile";
        "is_none";
        "approval_reason" ];
      steps = [ (Expect, "environment");
        (Assert_eq, "permissions.review_requirement(&permissions.policy, environment.permission_profile()), Ok(expected)");
        (Assert_snapshot, "\"internal_grant\", permissions.approval_reason(expected)?");
        (Assert_eq, "bypassed.review_requirement(&bypassed.policy, environment.permission_profile()), Ok(SandboxPermissions::RequireEscalated)") ] }
  let readable_snapshot_does_not_require_stdin_approval () : scenario =
    { name = "readable_snapshot_does_not_require_stdin_approval";
      source = "core/src/unified_exec/stdin_approval_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "make_session_and_context";
        "resolve_env";
        "expect";
        "clone";
        "config_mut";
        "legacy";
        "read_only";
        "join";
        "snapshot_read_permissions";
        "permission_profile_with_workspace_roots";
        "cwd";
        "for_launch";
        "as_ref";
        "review_requirement";
        "permission_profile" ];
      steps = [ (Expect, "environment");
        (Assert_eq, "grant, None");
        (Assert_eq, "permissions.review_requirement(&permissions.policy, environment.permission_profile()), Ok(SandboxPermissions::UseDefault)") ] }
  let enabling_windows_sandbox_respects_the_launch_backend () : scenario =
    { name = "enabling_windows_sandbox_respects_the_launch_backend";
      source = "core/src/unified_exec/stdin_approval_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "make_session_and_context";
        "resolve_env";
        "expect";
        "clone";
        "parse";
        "config_mut";
        "legacy";
        "read_only";
        "windows_sandbox_selection_for_turn_metadata";
        "for_launch";
        "capture";
        "review_requirement";
        "permission_profile" ];
      steps = [ (Expect, "environment");
        (Assert_eq, "environment.windows_sandbox_selection_for_turn_metadata(), if sandbox_type == SandboxType::WindowsMxc { codex_file_system::WindowsSandboxSelection::Mxc } else { codex_file_system::WindowsSandboxSelection::Disabled }");
        (Assert_eq, "permissions.review_requirement(&current, environment.permission_profile()), Ok(SandboxPermissions::UseDefault)");
        (Assert_eq, "permissions.review_requirement(&current, environment.permission_profile()), Ok(expected)") ] }
end
let all_scenarios : scenario list =
  [ CoreSrcUnifiedExecAsyncWatcherTests.streaming_output_harness ();
    CoreSrcUnifiedExecAsyncWatcherTests.steer_does_not_resume_one_shot_timeout ();
    CoreSrcUnifiedExecAsyncWatcherTests.completed_output_preserves_bytes_before_subscription ();
    CoreSrcUnifiedExecAsyncWatcherTests.streaming_output_preserves_multibyte_characters_across_chunks ();
    CoreSrcUnifiedExecAsyncWatcherTests.streaming_output_finishes_on_close_without_waiting_for_grace ();
    CoreSrcUnifiedExecAsyncWatcherTests.streaming_output_keeps_grace_as_fallback_without_close ();
    CoreSrcUnifiedExecAsyncWatcherTests.exit_watcher_waits_for_late_network_denial_before_classifying_end ();
    CoreSrcUnifiedExecAsyncWatcherTests.utf8_boundary_preserves_complete_characters ();
    CoreSrcUnifiedExecAsyncWatcherTests.utf8_boundary_batches_malformed_output ();
    CoreSrcUnifiedExecAsyncWatcherTests.streaming_output_bounds_invalid_bytes ();
    CoreSrcUnifiedExecModTests.test_session_and_turn ();
    CoreSrcUnifiedExecModTests.shell_env ();
    CoreSrcUnifiedExecModTests.test_exec_request ();
    CoreSrcUnifiedExecModTests.exec_command_with_tty ();
    CoreSrcUnifiedExecModTests.subscribe_wake ();
    CoreSrcUnifiedExecModTests.blocking_terminate_unified_process ();
    CoreSrcUnifiedExecModTests.unified_exec_persists_across_requests ();
    CoreSrcUnifiedExecModTests.multi_unified_exec_sessions ();
    CoreSrcUnifiedExecModTests.failed_launch_releases_only_its_own_id ();
    CoreSrcUnifiedExecModTests.unified_exec_timeouts ();
    CoreSrcUnifiedExecModTests.unified_exec_pause_blocks_yield_timeout ();
    CoreSrcUnifiedExecModTests.reusing_completed_process_returns_unknown_process ();
    CoreSrcUnifiedExecModTests.terminating_initial_exec_command_rechecks_initial_response_state ();
    CoreSrcUnifiedExecModTests.terminating_during_stdin_poll_returns_exited_response ();
    CoreSrcUnifiedExecModTests.completed_local_commands_preserve_exit_code ();
    CoreSrcUnifiedExecModTests.unified_exec_uses_remote_exec_server_when_configured ();
    CoreSrcUnifiedExecModTests.stdin_approval_preserves_the_reviewed_terminal ();
    CoreSrcUnifiedExecModTests.stdin_approval_observes_strict_review_enabled_while_queued ();
    CoreSrcUnifiedExecOneshotTests.dropping_a_published_one_shot_uses_normal_termination ();
    CoreSrcUnifiedExecProcessManagerTests.unified_exec_env_injects_defaults ();
    CoreSrcUnifiedExecProcessManagerTests.unified_exec_env_overrides_existing_values ();
    CoreSrcUnifiedExecProcessManagerTests.deterministic_process_ids_are_not_reused_after_release ();
    CoreSrcUnifiedExecProcessManagerTests.deterministic_process_ids_are_not_reused_after_removal ();
    CoreSrcUnifiedExecProcessManagerTests.env_overlay_for_exec_server_keeps_runtime_changes_only ();
    CoreSrcUnifiedExecProcessManagerTests.exec_env_policy_excludes_non_inheritable_and_runtime_variables ();
    CoreSrcUnifiedExecProcessManagerTests.exec_server_params_use_path_uri_and_env_policy_overlay_contract ();
    CoreSrcUnifiedExecProcessManagerTests.initial_exec_yield_time_uses_windows_floor ();
    CoreSrcUnifiedExecProcessManagerTests.initial_exec_yield_time_has_no_platform_floor ();
    CoreSrcUnifiedExecProcessManagerTests.output_collection_stays_bounded_across_repeated_drains ();
    CoreSrcUnifiedExecProcessManagerTests.output_collection_preserves_omissions_from_drained_buffer ();
    CoreSrcUnifiedExecProcessManagerTests.network_denial_fallback_message_names_sandbox_network_proxy ();
    CoreSrcUnifiedExecProcessManagerTests.late_network_denial_grace_observes_cancellation_after_exit ();
    CoreSrcUnifiedExecProcessManagerTests.remote_terminal ();
    CoreSrcUnifiedExecProcessManagerTests.accepted_terminal_input_starts_the_output_window_immediately ();
    CoreSrcUnifiedExecProcessManagerTests.cancelled_write_after_remote_exit_preserves_output_and_normal_cleanup ();
    CoreSrcUnifiedExecProcessManagerTests.failed_initial_end_for_unstored_process_uses_fallback_output ();
    CoreSrcUnifiedExecProcessManagerTests.pruning_prefers_exited_processes_outside_recently_used ();
    CoreSrcUnifiedExecProcessManagerTests.pruning_falls_back_to_lru_when_no_exited ();
    CoreSrcUnifiedExecProcessManagerTests.pruning_protects_recent_processes_even_if_exited ();
    CoreSrcUnifiedExecProcessManagerTests.pruning_does_not_evict_live_process_while_exited_process_is_finalizing ();
    CoreSrcUnifiedExecProcessTests.subscribe_wake ();
    CoreSrcUnifiedExecProcessTests.dropping_remote_start_during_exit_grace_abandons_it_once ();
    CoreSrcUnifiedExecProcessTests.dropping_explicitly_abandoned_remote_start_does_not_clean_up_twice ();
    CoreSrcUnifiedExecProcessTests.remote_write_unknown_process_marks_process_exited ();
    CoreSrcUnifiedExecProcessTests.remote_write_closed_stdin_marks_process_exited ();
    CoreSrcUnifiedExecProcessTests.fail_and_terminate_preserves_failure_message ();
    CoreSrcUnifiedExecProcessTests.remote_lifecycle_updates_preserve_recovered_exit_state ();
    CoreSrcUnifiedExecProcessTests.remote_terminate_confirmed_updates_state_on_success_only ();
    CoreSrcUnifiedExecProcessTests.remote_process_preserves_executor_sandbox_type ();
    CoreSrcUnifiedExecProcessTests.closed_output_is_classified_without_waiting_for_more_output ();
    CoreSrcUnifiedExecProcessTests.output_closing_during_denial_check_wakes_without_timeout ();
    CoreSrcUnifiedExecProcessTests.open_output_preserves_denial_context_timeout ();
    CoreSrcUnifiedExecStdinApprovalTests.reduced_permissions_require_review ();
    CoreSrcUnifiedExecStdinApprovalTests.proxy_bypass_requires_review_even_when_permissions_match ();
    CoreSrcUnifiedExecStdinApprovalTests.denied_reads_reject_file_system_changes_but_only_review_network_changes ();
    CoreSrcUnifiedExecStdinApprovalTests.captured_network_changes_require_review ();
    CoreSrcUnifiedExecStdinApprovalTests.internal_grants_do_not_require_review_or_hide_agent_grants ();
    CoreSrcUnifiedExecStdinApprovalTests.readable_snapshot_does_not_require_stdin_approval ();
    CoreSrcUnifiedExecStdinApprovalTests.enabling_windows_sandbox_respects_the_launch_backend () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
