(* Completeness deepening round 14 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for
   code-mode-host integration (31 occurrences).
   Round 13 opened the test layer (2,366 absent fn
   occurrences remaining); this round bodies the next
   four smallest crates.  Each upstream test/helper fn
   is a real binding returning its scenario: source,
   test/async/should_panic flags, subject calls in
   first-use order (capped at 20) and the ordered
   assertion steps with upstream argument text verbatim
   (whitespace outside string literals collapsed).
   Host effects stay with the caller via [run]'s check
   callback. *)
type assertion_kind =
  | Assert | Assert_eq | Assert_ne | Assert_matches
  | Assert_snapshot | Expect | Panic
type scenario = {
  name : string; source : string; is_test : bool;
  is_async : bool; should_panic : bool;
  calls : string list;
  steps : (assertion_kind * string) list; }
let bodied_occurrences = 31
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)

module CodeModeHostSrcTransportTests = struct
  let grpc_listener_disables_nagle () : scenario =
    { name = "grpc_listener_disables_nagle";
      source = "code-mode-host/src/transport_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "parse"; "expect"; "bind_tcp_listener";
        "local_addr"; "connect"; "next";
        "nodelay" ];
      steps = [ (Expect, "gRPC test listener should have a valid bind address");
        (Expect, "gRPC test listener should bind");
        (Expect, "gRPC test listener should have a local address");
        (Expect, "gRPC test client should connect");
        (Expect, "gRPC test listener should accept a connection");
        (Expect, "gRPC test listener should return a valid socket");
        (Expect, "accepted gRPC socket should expose TCP_NODELAY");
        (Assert, "nodelay") ] }
  let parse_listen_url_accepts_stdio_transports () : scenario =
    { name = "parse_listen_url_accepts_stdio_transports";
      source = "code-mode-host/src/transport_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_listen_url"; "expect" ];
      steps = [ (Assert_eq, "parse_listen_url(\"stdio\").expect(\"stdio listen URL should parse\"), ListenTransport::GrpcStdio");
        (Expect, "stdio listen URL should parse");
        (Assert_eq, "parse_listen_url(\"stdio://\").expect(\"stdio URL should parse\"), ListenTransport::GrpcStdio");
        (Expect, "stdio URL should parse");
        (Assert_eq, "parse_listen_url(\"grpc+stdio://\").expect(\"gRPC stdio URL should parse\"), ListenTransport::GrpcStdio");
        (Expect, "gRPC stdio URL should parse") ] }
  let parse_listen_url_rejects_invalid_transports () : scenario =
    { name = "parse_listen_url_rejects_invalid_transports";
      source = "code-mode-host/src/transport_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_listen_url"; "expect_err"; "to_string";
        "contains" ];
      steps = [ (Assert, "invalid_address .to_string() .contains(\"expected `grpc://IP:PORT`\")");
        (Assert, "unsupported.to_string().contains(\"unsupported --listen URL\")") ] }
end
module CodeModeHostTestsCapacity = struct
  let assert_shared_capacity () : scenario =
    { name = "assert_shared_capacity";
      source = "code-mode-host/tests/capacity.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "new"; "push"; "create_session";
        "expect"; "len"; "to_string";
        "plain"; "execute"; "clone";
        "unwrap_or_else"; "initial_response"; "acquire_many";
        "forget"; "add_permits"; "wait";
        "shutdown" ];
      steps = [ (Expect, "create shared session");
        (Panic, "\"admit cell {index}: {error}\"");
        (Expect, "initial response");
        (Assert, "matches!(response, RuntimeResponse::Yielded { .. }), \"{response:?}\"");
        (Expect, "all callbacks started");
        (Expect, "unrelated work admitted");
        (Expect, "unrelated work completed");
        (Assert, "matches!( probe, RuntimeResponse::Result { error_text: None, .. } ), \"{probe:?}\"");
        (Expect, "collect callback results");
        (Panic, "\"expected completed cell: {result:?}\"");
        (Assert_eq, "(content_items, error_text), ( vec![FunctionCallOutputContentItem::InputText { text: calls_per_cell.to_string() }], None )");
        (Expect, "close shared session") ] }
  let stdio_shared_sessions_complete_thousands_of_callbacks () : scenario =
    { name = "stdio_shared_sessions_complete_thousands_of_callbacks";
      source = "code-mode-host/tests/capacity.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "with_host_program"; "cargo_bin"; "expect";
        "assert_shared_capacity" ];
      steps = [ (Expect, "host binary") ] }
  let grpc_shared_sessions_complete_thousands_of_callbacks () : scenario =
    { name = "grpc_shared_sessions_complete_thousands_of_callbacks";
      source = "code-mode-host/tests/capacity.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "expect"; "new";
        "assert_shared_capacity" ];
      steps = [ (Expect, "host") ] }
  let grpc_full_host_capacity () : scenario =
    { name = "grpc_full_host_capacity";
      source = "code-mode-host/tests/capacity.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "expect"; "new";
        "assert_shared_capacity" ];
      steps = [ (Expect, "host") ] }
end
module CodeModeHostTestsSettled = struct
  let assert_partial_results () : scenario =
    { name = "assert_partial_results";
      source = "code-mode-host/tests/settled.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "new"; "default"; "create_session";
        "expect"; "execute"; "to_string";
        "plain"; "clone"; "initial_response";
        "extend"; "into_iter"; "map";
        "len"; "wait"; "notify_one";
        "code_mode_host_duration"; "result_buffered_for"; "shutdown" ];
      steps = [ (Expect, "create session");
        (Expect, "start cell");
        (Expect, "initial response");
        (Panic, "\"cell completed before the slow tool was released: {response:?}\"");
        (Panic, "\"unexpected output: {item:?}\"");
        (Expect, "JSON output");
        (Expect, "wait for partial results");
        (Panic, "\"cell disappeared while the slow tool was pending\"");
        (Assert_eq, "partial, [ json!({\"index\": 1, \"status\": \"fulfilled\", \"value\": \"fast\"}), json!({\"index\": 2, \"status\": \"rejected\", \"reason\": \"failed\"}), ]");
        (Expect, "wait for completion");
        (Assert_eq, "completed, WaitOutcome::LiveCell(RuntimeResponse::Result { code_mode_host_duration: completed.code_mode_host_duration(), cell_id, content_items: vec![FunctionCallOutputContentItem::InputText { text: json!({\"index\": 0, \"status\": \"fulfilled\", \"value\": \"slow\"}).to_string(), }], result_buffered_for: completed .result_buffered_for() .expect(\"completed result includes buffering duration\"), error_text: None, })");
        (Expect, "completed result includes buffering duration");
        (Expect, "shutdown session") ] }
  let settled_results_stream_over_stdio () : scenario =
    { name = "settled_results_stream_over_stdio";
      source = "code-mode-host/tests/settled.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "with_host_program"; "cargo_bin"; "expect";
        "timeout"; "from_secs"; "assert_partial_results" ];
      steps = [ (Expect, "host binary");
        (Expect, "settlement streaming timed out") ] }
  let settled_results_stream_over_grpc () : scenario =
    { name = "settled_results_stream_over_grpc";
      source = "code-mode-host/tests/settled.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "expect"; "new";
        "timeout"; "from_secs"; "assert_partial_results" ];
      steps = [ (Expect, "start gRPC host");
        (Expect, "settlement streaming timed out") ] }
end
module CodeModeHostTestsStdio = struct
  let slow_tool_cancelled () : scenario =
    { name = "slow_tool_cancelled";
      source = "code-mode-host/tests/stdio.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "get"; "expect"; "cancelled" ];
      steps = [ (Expect, "slow tool has started") ] }
  let execute_to_terminal () : scenario =
    { name = "execute_to_terminal";
      source = "code-mode-host/tests/stdio.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "execute"; "clone"; "expect";
        "initial_response"; "wait" ];
      steps = [ (Expect, "start execution");
        (Expect, "initial response");
        (Expect, "wait for terminal response") ] }
  let next_callback_event () : scenario =
    { name = "next_callback_event";
      source = "code-mode-host/tests/stdio.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "timeout"; "from_secs"; "recv";
        "expect" ];
      steps = [ (Expect, "callback event timeout");
        (Expect, "callback event stream closed") ] }
  let interrupt_yields_observations_without_stopping_the_cell () : scenario =
    { name = "interrupt_yields_observations_without_stopping_the_cell";
      source = "code-mode-host/tests/stdio.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "with_host_program"; "cargo_bin"; "expect";
        "create_session"; "let"; "new";
        "execute_request"; "to_string"; "plain";
        "execute"; "clone"; "next_callback_event";
        "cancel"; "timeout"; "from_secs";
        "initial_response"; "wait"; "add_permits";
        "shutdown" ];
      steps = [ (Expect, "host binary");
        (Expect, "create session");
        (Expect, "start execution");
        (Assert_eq, "next_callback_event(&mut events).await, CallbackEvent::Started(\"block\".to_string())");
        (Expect, "yield initial observation");
        (Expect, "initial response");
        (Assert, "matches!(initial, RuntimeResponse::Yielded { .. })");
        (Expect, "yield wait observation");
        (Expect, "wait response");
        (Assert, "matches!( response, WaitOutcome::LiveCell(RuntimeResponse::Yielded { .. }) )");
        (Expect, "cell completes");
        (Expect, "completion response");
        (Assert, "matches!( response, WaitOutcome::LiveCell(RuntimeResponse::Result { error_text: None, .. }) )");
        (Expect, "shutdown session") ] }
  let session_execution_limits_are_isolated_on_a_shared_process_host () : scenario =
    { name = "session_execution_limits_are_isolated_on_a_shared_process_host";
      source = "code-mode-host/tests/stdio.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "with_host_program"; "cargo_bin";
        "expect"; "create_session_with_limits"; "timeout";
        "from_secs"; "execute"; "execute_request";
        "default"; "code_mode_host_duration"; "cell_id";
        "wait"; "terminate"; "into";
        "shutdown" ];
      steps = [ (Expect, "host binary");
        (Expect, "create limited session");
        (Expect, "create independently limited session");
        (Expect, "session limit should bound the default execution wait");
        (Assert_eq, "response, RuntimeResponse::Yielded { code_mode_host_duration: response.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: Vec::new(), }");
        (Expect, "session limit should bound explicit waits");
        (Expect, "wait for yielded cell");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: Vec::new(), })");
        (Expect, "terminate cell");
        (Expect, "shutdown limited session");
        (Expect, "shutdown independent session") ] }
  let remote_session_persists_values_forwards_delegates_and_controls_cells () : scenario =
    { name = "remote_session_persists_values_forwards_delegates_and_controls_cells";
      source = "code-mode-host/tests/stdio.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "with_host_program"; "cargo_bin"; "expect";
        "new"; "default"; "create_session";
        "execute"; "execute_request"; "code_mode_host_duration";
        "cell_id"; "shutdown"; "clone";
        "to_string"; "plain"; "lock";
        "wait"; "terminate"; "into" ];
      steps = [ (Expect, "host binary");
        (Expect, "create remote session");
        (Assert_eq, "actual, RuntimeResponse::Result { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: Vec::new(), result_buffered_for: Duration::ZERO, error_text: None, }");
        (Expect, "shutdown before reload");
        (Expect, "create replacement session");
        (Assert_eq, "actual, RuntimeResponse::Result { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"g2:1\"), content_items: Vec::new(), result_buffered_for: Duration::ZERO, error_text: None, }");
        (Assert_eq, "actual, RuntimeResponse::Result { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"g2:2\"), content_items: vec![ FunctionCallOutputContentItem::InputText { text: r#\"{\"name\":\"echo\",\"description\":\"Echo tool guidance\",\"signature\":\"echo(args: { value: string }): Promise<unknown>;\"}\"#.to_string(), }, FunctionCallOutputContentItem::InputText { text: \"output\".to_string(), }, ], result_buffered_for: Duration::ZERO, error_text: None, }");
        (Assert_eq, "*delegate.invocations.lock().expect(\"invocations lock\"), vec![CodeModeNestedToolCall { cell_id: cell_id(\"g2:2\"), runtime_tool_call_id: \"tool-1\".to_string(), tool_name: ToolName::plain(\"echo\"), tool_kind: CodeModeToolKind::Function, input: Some(json!({ \"value\": \"persisted\" })), }]");
        (Expect, "invocations lock");
        (Assert_eq, "*delegate.notifications.lock().expect(\"notifications lock\"), vec![(\"call-2\".to_string(), cell_id(\"g2:2\"), \"notice\".to_string())]");
        (Expect, "notifications lock");
        (Assert_eq, "actual, RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"g2:3\"), content_items: Vec::new(), }");
        (Expect, "wait for cell");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"g2:3\"), content_items: Vec::new(), })");
        (Expect, "terminate cell");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Terminated { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"g2:3\"), content_items: Vec::new(), })");
        (Expect, "shutdown remote session");
        (Assert_eq, "*delegate.closed_cells.lock().expect(\"closed cells lock\"), vec![cell_id(\"g2:2\"), cell_id(\"g2:3\")]");
        (Expect, "closed cells lock");
        (Assert_eq, "*first_delegate .closed_cells .lock() .expect(\"closed cells lock\"), vec![cell_id(\"g2:1\")]");
        (Expect, "closed cells lock") ] }
  let dropping_long_wait_releases_observer_before_next_wait () : scenario =
    { name = "dropping_long_wait_releases_observer_before_next_wait";
      source = "code-mode-host/tests/stdio.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "with_host_program"; "cargo_bin"; "expect";
        "create_session"; "execute_request"; "execute";
        "new"; "default"; "clone";
        "initial_response"; "code_mode_host_duration"; "spawn";
        "wait"; "sleep"; "from_millis";
        "abort"; "timeout"; "from_secs";
        "terminate"; "into" ];
      steps = [ (Expect, "host binary");
        (Expect, "create remote session");
        (Expect, "start execution");
        (Expect, "initial response");
        (Assert_eq, "actual, RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: running_cell_id.clone(), content_items: Vec::new(), }");
        (Expect, "second wait timeout");
        (Expect, "second wait");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: running_cell_id.clone(), content_items: Vec::new(), })");
        (Expect, "terminate cell");
        (Expect, "shutdown remote session") ] }
  let unawaited_slow_tool_is_cancelled_after_parallel_tools_complete () : scenario =
    { name = "unawaited_slow_tool_is_cancelled_after_parallel_tools_complete";
      source = "code-mode-host/tests/stdio.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "with_host_program"; "cargo_bin"; "expect";
        "let"; "new"; "create_session";
        "execute_request"; "into_iter"; "map";
        "to_string"; "plain"; "collect";
        "execute"; "clone"; "initial_response";
        "code_mode_host_duration"; "spawn"; "wait";
        "next_callback_event"; "sort_by" ];
      steps = [ (Expect, "host binary");
        (Expect, "create remote session");
        (Expect, "start execution");
        (Expect, "initial response");
        (Assert_eq, "actual, RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: running_cell_id.clone(), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"hello world\".to_string(), }], }");
        (Assert_eq, "parallel_tools, vec![ CallbackEvent::Started(\"tool_call_a\".to_string()), CallbackEvent::Started(\"tool_call_b\".to_string()), ]");
        (Assert_eq, "next_callback_event(&mut events_rx).await, CallbackEvent::Started(\"tool_call_slow\".to_string())");
        (Assert_eq, "next_callback_event(&mut events_rx).await, CallbackEvent::CellClosed(running_cell_id.clone())");
        (Expect, "wait task");
        (Expect, "wait for terminal response");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Result { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: running_cell_id, content_items: vec![FunctionCallOutputContentItem::InputText { text: \"hello\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, })");
        (Expect, "shutdown remote session") ] }
  let oversized_execute_request_does_not_close_the_shared_host () : scenario =
    { name = "oversized_execute_request_does_not_close_the_shared_host";
      source = "code-mode-host/tests/stdio.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "with_host_program"; "cargo_bin"; "expect";
        "create_session"; "execute"; "execute_request";
        "repeat"; "new"; "default";
        "err"; "contains"; "code_mode_host_duration";
        "cell_id"; "to_string"; "shutdown" ];
      steps = [ (Expect, "host binary");
        (Expect, "create remote session");
        (Expect, "oversized execute should fail");
        (Assert, "error.contains(\"exceeds the gRPC message limit\"), \"unexpected error: {error}\"");
        (Assert_eq, "actual, RuntimeResponse::Result { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"still alive\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }");
        (Expect, "shutdown remote session") ] }
  let oversized_delegate_payloads_fail_only_the_tool_call () : scenario =
    { name = "oversized_delegate_payloads_fail_only_the_tool_call";
      source = "code-mode-host/tests/stdio.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "with_host_program"; "cargo_bin"; "expect";
        "create_session"; "to_string"; "plain";
        "new"; "execute_request"; "tool";
        "execute_to_terminal"; "code_mode_host_duration"; "cell_id";
        "execute"; "shutdown" ];
      steps = [ (Expect, "host binary");
        (Expect, "create remote session");
        (Assert_eq, "actual, RuntimeResponse::Result { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"argument rejected\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }");
        (Assert_eq, "actual, RuntimeResponse::Result { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"2\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"result rejected\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }");
        (Assert_eq, "actual, RuntimeResponse::Result { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"3\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"still alive\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }");
        (Expect, "shutdown remote session") ] }
  let oversized_initial_response_does_not_close_the_shared_host () : scenario =
    { name = "oversized_initial_response_does_not_close_the_shared_host";
      source = "code-mode-host/tests/stdio.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "with_host_program"; "cargo_bin"; "expect";
        "create_session"; "execute"; "execute_request";
        "new"; "default"; "initial_response";
        "expect_err"; "contains"; "code_mode_host_duration";
        "cell_id"; "repeat"; "shutdown";
        "create_session_with_options"; "starts_with"; "ends_with";
        "len"; "last" ];
      steps = [ (Expect, "host binary");
        (Expect, "create remote session");
        (Expect, "start oversized response");
        (Assert, "error.contains(\"message length too large\"), \"unexpected error: {error}\"");
        (Assert_eq, "actual, RuntimeResponse::Result { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"2\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"x\".repeat(2 * 1024 * 1024), }], result_buffered_for: Duration::ZERO, error_text: None, }");
        (Expect, "shutdown remote session");
        (Expect, "open server-truncated session");
        (Panic, "\"expected completed error within the gRPC message limit\"");
        (Assert, "error.starts_with(\"begin:\") && error.ends_with(\":end\")");
        (Assert, "error.len() > 20 && error.len() <= 64 * 1024");
        (Assert, "matches!(content_items.last(), Some(FunctionCallOutputContentItem::InputText { text }) if text.ends_with(\":end\"))");
        (Expect, "shutdown remote session") ] }
  let child_process_loss_cleans_up_and_rebuilds_the_shared_host () : scenario =
    { name = "child_process_loss_cleans_up_and_rebuilds_the_shared_host";
      source = "code-mode-host/tests/stdio.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "cargo_bin"; "expect"; "tempdir";
        "path"; "join"; "write_executable";
        "display"; "metadata"; "permissions";
        "set_mode"; "set_permissions"; "with_host_program";
        "let"; "new"; "default";
        "create_session"; "execute_request"; "to_string";
        "plain"; "execute" ];
      steps = [ (Expect, "host binary");
        (Expect, "create host proxy directory");
        (Expect, "write host proxy");
        (Expect, "host proxy metadata");
        (Expect, "make host proxy executable");
        (Expect, "create first remote session");
        (Expect, "create second remote session");
        (Expect, "start first cell");
        (Expect, "first initial response");
        (Assert_eq, "actual, RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_a.clone(), content_items: Vec::new(), }");
        (Assert_eq, "next_callback_event(&mut events_a).await, CallbackEvent::Started(\"tool_call_slow\".to_string())");
        (Expect, "start second cell");
        (Expect, "second initial response");
        (Assert_eq, "actual, RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_b.clone(), content_items: Vec::new(), }");
        (Expect, "host pid timeout");
        (Expect, "kill host process");
        (Assert, "kill_status.success()");
        (Assert, "tokio::time::timeout(Duration::from_secs(5), wait_a) .await .expect(\"first wait failure timeout\") .expect(\"first wait task\") .is_err()");
        (Expect, "first wait failure timeout");
        (Expect, "first wait task");
        (Assert, "tokio::time::timeout(Duration::from_secs(5), wait_b) .await .expect(\"second wait failure timeout\") .expect(\"second wait task\") .is_err()");
        (Expect, "second wait failure timeout");
        (Expect, "second wait task");
        (Assert_eq, "next_callback_event(&mut events_a).await, CallbackEvent::CellClosed(cell_a)");
        (Expect, "closed cells lock");
        (Expect, "unrelated session cleanup timeout");
        (Expect, "report the lost session");
        (Assert, "reset.contains(\"Stored values and running cells were lost\"), \"{reset}\"");
        (Assert_eq, "actual, RuntimeResponse::Result { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"g3:1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"replacement\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }");
        (Assert, "stale_error.contains(\"stale code-mode host generation\")");
        (Expect, "failed session shutdown timeout");
        (Expect, "shutdown failed session");
        (Expect, "unrelated session shutdown timeout");
        (Expect, "shutdown replacement session");
        (Assert, "matches!( events_a.try_recv(), Err(mpsc::error::TryRecvError::Empty) )") ] }
end
module CodeModeHostTestsUiPluginWire = struct
  let child_initializes_invokes_and_closes_an_isolate () : scenario =
    { name = "child_initializes_invokes_and_closes_an_isolate";
      source = "code-mode-host/tests/ui_plugin_wire.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "cargo_bin"; "spawn"; "new";
        "repeat"; "send"; "receive";
        "close" ];
      steps = [ (Assert_eq, "receive(&mut child).await?, (7, expected)") ] }
  let promise_errors_close_the_isolate_in_both_return_modes () : scenario =
    { name = "promise_errors_close_the_isolate_in_both_return_modes";
      source = "code-mode-host/tests/ui_plugin_wire.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "cargo_bin"; "spawn"; "new";
        "send"; "receive"; "let";
        "as_str"; "is_some_and"; "contains";
        "close" ];
      steps = [ (Assert_eq, "receive(&mut child).await?, (instance, json!({\"type\": \"initialized\"}))");
        (Assert_eq, "(id, error[\"type\"].as_str(), error[\"code\"].as_str()), (instance, Some(\"error\"), Some(code))");
        (Assert, "error[\"scriptError\"][\"message\"] .as_str() .is_some_and(|diagnostic| diagnostic.contains(\"tracked failure\"))");
        (Assert_eq, "receive(&mut child).await?, (instance, json!({\"type\": \"closed\"}))") ] }
  let cancellation_closes_an_isolate_with_pending_work () : scenario =
    { name = "cancellation_closes_an_isolate_with_pending_work";
      source = "code-mode-host/tests/ui_plugin_wire.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "cargo_bin"; "spawn"; "new";
        "send"; "receive"; "close" ];
      steps = [ (Assert_eq, "receive(&mut child).await?, (1, json!({\"type\": \"initialized\"}))");
        (Assert_eq, "receive(&mut child).await?, (1, json!({\"type\": \"pending\", \"id\": 0}))");
        (Assert_eq, "receive(&mut child).await?, (1, json!({\"type\": \"closed\"}))") ] }
  let sync_dispatch_settles_pending_invocations () : scenario =
    { name = "sync_dispatch_settles_pending_invocations";
      source = "code-mode-host/tests/ui_plugin_wire.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "cargo_bin"; "spawn"; "new";
        "send"; "receive"; "let";
        "as_u64"; "unwrap"; "push";
        "sort_unstable"; "close" ];
      steps = [ (Assert_eq, "receive(&mut child).await?, (1, json!({\"type\": \"initialized\"}))");
        (Assert_eq, "receive(&mut child).await?, (1, json!({\"type\": \"pending\", \"id\": id}))");
        (Assert_eq, "receive(&mut child).await?, ( 1, json!({\"type\": \"reply\", \"id\": sync_id, \"value\": \"finished\"}) )");
        (Assert_eq, "(instance, reply), (1, json!({\"type\": \"reply\", \"id\": id, \"value\": \"done\"}))");
        (Assert_eq, "resolved, (0..sync_id).collect::<Vec<_>>()") ] }
  let syntax_and_execution_failures_preserve_bounded_script_errors () : scenario =
    { name = "syntax_and_execution_failures_preserve_bounded_script_errors";
      source = "code-mode-host/tests/ui_plugin_wire.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "cargo_bin"; "spawn"; "new";
        "send"; "let"; "receive";
        "is_number"; "as_str"; "unwrap";
        "contains"; "len"; "close" ];
      steps = [ (Assert_eq, "id, 1");
        (Assert_eq, "error[\"code\"], \"invalid_program\"");
        (Assert_eq, "error[\"scriptError\"][\"line\"], 1");
        (Assert, "error[\"scriptError\"][\"column\"].is_number()");
        (Assert_eq, "error[\"scriptError\"][\"truncated\"], false");
        (Assert_eq, "receive(&mut child).await?, (1, json!({\"type\": \"closed\"}))");
        (Assert_eq, "receive(&mut child).await?, (2, json!({\"type\": \"initialized\"}))");
        (Assert_eq, "id, 2");
        (Assert, "message.contains(\"Error: xxx\\u{001b}[31m\")");
        (Assert, "message.len() <= MAX_SCRIPT_ERROR_BYTES");
        (Assert_eq, "error[\"scriptError\"][\"truncated\"], true");
        (Assert_eq, "receive(&mut child).await?, (2, json!({\"type\": \"closed\"}))") ] }
  let loading_restrictions_close_the_isolate () : scenario =
    { name = "loading_restrictions_close_the_isolate";
      source = "code-mode-host/tests/ui_plugin_wire.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "cargo_bin"; "spawn"; "new";
        "in"; "zip"; "send";
        "let"; "receive"; "with_context";
        "as_str"; "is_some_and"; "contains";
        "close"; "from_utf8_lossy" ];
      steps = [ (Assert_eq, "(id, error[\"type\"].as_str(), error[\"code\"].as_str()), (instance, Some(\"error\"), Some(code)), \"{source}\"");
        (Assert, "error[\"scriptError\"][\"message\"] .as_str() .is_some_and(|message| message.contains(diagnostic)), \"{source}: {error}\"");
        (Assert_eq, "receive(&mut child).await?, (instance, json!({\"type\": \"closed\"})), \"{source}\"") ] }
  let isolate_failures_do_not_affect_healthy_peers () : scenario =
    { name = "isolate_failures_do_not_affect_healthy_peers";
      source = "code-mode-host/tests/ui_plugin_wire.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "cargo_bin"; "spawn"; "new";
        "send"; "receive"; "let";
        "as_str"; "unwrap"; "contains";
        "close" ];
      steps = [ (Assert_eq, "receive(&mut child).await?, (instance, json!({\"type\": \"initialized\"}))");
        (Assert_eq, "receive(&mut child).await?, ( instance, json!({\"type\": \"reply\", \"id\": 0, \"value\": expected}) )");
        (Assert_eq, "id, REJECTING");
        (Assert_eq, "error[\"code\"], \"execution_failed\"");
        (Assert, "error[\"scriptError\"][\"message\"] .as_str() .unwrap() .contains(\"detached failure\")");
        (Assert_eq, "receive(&mut child).await?, (REJECTING, json!({\"type\": \"closed\"}))");
        (Assert_eq, "receive(&mut child).await?, (LOOPING, json!({\"type\": \"initialized\"}))");
        (Assert_eq, "receive(&mut child).await?, ( LOOPING, json!({\"type\": \"error\", \"code\": \"execution_timed_out\", \"scriptError\": null}) )");
        (Assert_eq, "receive(&mut child).await?, (LOOPING, json!({\"type\": \"closed\"}))");
        (Assert_eq, "receive(&mut child).await?, (HEALTHY, json!({\"type\": \"reply\", \"id\": 0, \"value\": \"3\"}))") ] }
  let closed_instance_can_be_replaced_at_capacity () : scenario =
    { name = "closed_instance_can_be_replaced_at_capacity";
      source = "code-mode-host/tests/ui_plugin_wire.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "cargo_bin"; "spawn"; "new";
        "send"; "clone"; "receive";
        "close" ];
      steps = [ (Assert_eq, "receive(&mut child).await?, (instance, json!({\"type\":\"initialized\"}))");
        (Assert_eq, "receive(&mut child).await?, (0, json!({\"type\":\"closed\"}))");
        (Assert_eq, "receive(&mut child).await?, (limit, json!({\"type\":\"initialized\"}))") ] }
end
module CodeModeHostTestsUiSandbox = struct
  let plugin_arguments_are_parsed_before_startup () : scenario =
    { name = "plugin_arguments_are_parsed_before_startup";
      source = "code-mode-host/tests/ui_sandbox.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "cargo_bin"; "background_command"; "args";
        "output"; "success"; "from_utf8";
        "contains"; "is_empty" ];
      steps = [ (Assert, "output.status.success()");
        (Assert, "String::from_utf8(output.stdout)?.contains(\"Usage:\")");
        (Assert, "!output.status.success()");
        (Assert, "output.stdout.is_empty()");
        (Assert, "String::from_utf8(output.stderr)?.contains(\"error:\")") ] }
end
let all_scenarios : scenario list =
  [ CodeModeHostSrcTransportTests.grpc_listener_disables_nagle ();
    CodeModeHostSrcTransportTests.parse_listen_url_accepts_stdio_transports ();
    CodeModeHostSrcTransportTests.parse_listen_url_rejects_invalid_transports ();
    CodeModeHostTestsCapacity.assert_shared_capacity ();
    CodeModeHostTestsCapacity.stdio_shared_sessions_complete_thousands_of_callbacks ();
    CodeModeHostTestsCapacity.grpc_shared_sessions_complete_thousands_of_callbacks ();
    CodeModeHostTestsCapacity.grpc_full_host_capacity ();
    CodeModeHostTestsSettled.assert_partial_results ();
    CodeModeHostTestsSettled.settled_results_stream_over_stdio ();
    CodeModeHostTestsSettled.settled_results_stream_over_grpc ();
    CodeModeHostTestsStdio.slow_tool_cancelled ();
    CodeModeHostTestsStdio.execute_to_terminal ();
    CodeModeHostTestsStdio.next_callback_event ();
    CodeModeHostTestsStdio.interrupt_yields_observations_without_stopping_the_cell ();
    CodeModeHostTestsStdio.session_execution_limits_are_isolated_on_a_shared_process_host ();
    CodeModeHostTestsStdio.remote_session_persists_values_forwards_delegates_and_controls_cells ();
    CodeModeHostTestsStdio.dropping_long_wait_releases_observer_before_next_wait ();
    CodeModeHostTestsStdio.unawaited_slow_tool_is_cancelled_after_parallel_tools_complete ();
    CodeModeHostTestsStdio.oversized_execute_request_does_not_close_the_shared_host ();
    CodeModeHostTestsStdio.oversized_delegate_payloads_fail_only_the_tool_call ();
    CodeModeHostTestsStdio.oversized_initial_response_does_not_close_the_shared_host ();
    CodeModeHostTestsStdio.child_process_loss_cleans_up_and_rebuilds_the_shared_host ();
    CodeModeHostTestsUiPluginWire.child_initializes_invokes_and_closes_an_isolate ();
    CodeModeHostTestsUiPluginWire.promise_errors_close_the_isolate_in_both_return_modes ();
    CodeModeHostTestsUiPluginWire.cancellation_closes_an_isolate_with_pending_work ();
    CodeModeHostTestsUiPluginWire.sync_dispatch_settles_pending_invocations ();
    CodeModeHostTestsUiPluginWire.syntax_and_execution_failures_preserve_bounded_script_errors ();
    CodeModeHostTestsUiPluginWire.loading_restrictions_close_the_isolate ();
    CodeModeHostTestsUiPluginWire.isolate_failures_do_not_affect_healthy_peers ();
    CodeModeHostTestsUiPluginWire.closed_instance_can_be_replaced_at_capacity ();
    CodeModeHostTestsUiSandbox.plugin_arguments_are_parsed_before_startup () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
